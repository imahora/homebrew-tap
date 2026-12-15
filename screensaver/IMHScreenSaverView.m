//
//  IMHScreenSaverView.m
//  imahora screen saver
//
//  Derived from WebViewScreenSaverView.m of WebViewScreenSaver 2.5
//  (https://github.com/liquidx/webviewscreensaver), Copyright 2015 Alastair Tse and contributors.
//  Modified by imahora in December 2026 (see NOTICE):
//  - one fixed address (imahora.com) built from two options instead of a list of URLs;
//  - options sheet built in code (IMHOptionsSheet) instead of ConfigureSheet.xib;
//  - class and notification names prefixed, so it can be installed next to WebViewScreenSaver;
//  - the navigation decision handler is called once (the original called it twice for new windows);
//  - a failed load is retried every minute (a Mac that wakes up offline);
//  - macOS 26 black screen (WebViewScreenSaver issue #97): the full-screen saver is no longer torn down when the
//    System Settings preview stops (on macOS 26 that happens just as the saver starts), the web view follows the
//    size of the saver view, and the private background setter is called only if it exists;
//  - file logger removed.
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//  http://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//

#import "IMHScreenSaverView.h"
#import "IMHOptionsSheet.h"
#import "IMHWebViewPrivate.h"

// ScreenSaverDefaults module name, also the bundle identifier.
static NSString *const kModuleName = @"com.imahora.screensaver";

static NSNotificationName const IMHOptionsDismissed = @"com.imahora.screensaver.options.dismissed";

static NSTimeInterval const kRetrySeconds = 60;

// Only these parameters of a place link reach the page.
static NSArray<NSString *> *PlaceKeys(void) { return @[ @"lat", @"lon", @"name", @"tz", @"lang" ]; }

static NSString *Encode(NSString *s) {
  NSMutableCharacterSet *allowed = [NSCharacterSet.URLQueryAllowedCharacterSet mutableCopy];
  [allowed removeCharactersInString:@"&=+#?"];
  return [s stringByAddingPercentEncodingWithAllowedCharacters:allowed];
}

@interface IMHScreenSaverView () <IMHOptionsSheetDelegate, WKUIDelegate, WKNavigationDelegate>
@end

@implementation IMHScreenSaverView {
  NSUserDefaults *_prefs;
  WKWebView *_webView;
  IMHOptionsSheet *_options;
  NSTimer *_retryTimer;
}

+ (BOOL)performGammaFade {
  return NO;
}

+ (NSURL *)addressWithPrefs:(NSUserDefaults *)prefs {
  NSDictionary *info = [NSBundle bundleForClass:self].infoDictionary;
  NSString *base = info[@"IMHAddress"] ?: @"https://imahora.com/";
  NSMutableArray<NSString *> *query = [NSMutableArray array];

  NSDictionary *place = [prefs dictionaryForKey:@"place"];
  for (NSString *key in PlaceKeys()) {
    id value = place[key];
    if ([value isKindOfClass:NSString.class] && [value length]) {
      [query addObject:[NSString stringWithFormat:@"%@=%@", key, Encode(value)]];
    }
  }
  NSString *clock = [prefs stringForKey:@"clock"];  // "12", "24", or nothing for automatic
  if ([clock isEqualToString:@"12"] || [clock isEqualToString:@"24"]) {
    [query addObject:[@"clock=" stringByAppendingString:clock]];
  }
  NSString *test = [prefs stringForKey:@"testQuery"];  // tests only, e.g. "notrack"
  if (test.length) [query addObject:Encode(test)];
  NSString *source = info[@"IMHSource"];
  if (source.length) [query addObject:source];

  return [NSURL URLWithString:query.count ? [NSString stringWithFormat:@"%@?%@", base, [query componentsJoinedByString:@"&"]] : base];
}

// Called by System Settings and the screen saver engine.
- (instancetype)initWithFrame:(NSRect)frame isPreview:(BOOL)isPreview {
  return [self initWithFrame:frame
                   isPreview:isPreview
                  prefsStore:[ScreenSaverDefaults defaultsForModuleWithName:kModuleName]];
}

- (instancetype)initWithFrame:(NSRect)frame isPreview:(BOOL)isPreview prefsStore:(NSUserDefaults *)prefs {
  self = [super initWithFrame:frame isPreview:isPreview];
  if (self) {
    _prefs = prefs;
    [self setAutoresizesSubviews:YES];

    // Simplified preview: a picture of the sky, no web view (as in WebViewScreenSaver).
    if (isPreview) {
      NSBundle *bundle = [NSBundle bundleForClass:self.class];
      NSImageView *picture = [NSImageView imageViewWithImage:[bundle imageForResource:@"preview"]];
      picture.imageScaling = NSImageScaleProportionallyUpOrDown;
      picture.frame = self.bounds;
      picture.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
      [self addSubview:picture];
    }
  }
  return self;
}

- (WKWebView *)webView {
  return _webView;
}

- (void)teardown {
  [NSDistributedNotificationCenter.defaultCenter removeObserver:self];
  [_retryTimer invalidate];
  _retryTimer = nil;
  [_webView stopLoading];
  [_webView removeFromSuperview];
  _webView = nil;
}

#pragma mark - Options

- (BOOL)hasConfigureSheet {
  return YES;
}

- (NSWindow *)configureSheet {
  _options = [[IMHOptionsSheet alloc] initWithPrefs:_prefs];
  _options.delegate = self;
  return _options.window;
}

- (void)optionsSheetDidFinish:(IMHOptionsSheet *)sheet {
  [[NSApplication sharedApplication] endSheet:sheet.window];
  _options = nil;
  [self postNotification:IMHOptionsDismissed];
}

#pragma mark - Notifications

- (void)postNotification:(NSString *)name {
  [NSDistributedNotificationCenter.defaultCenter postNotificationName:name object:nil userInfo:nil deliverImmediately:YES];
}

- (void)subscribeForNotifications {
  NSDistributedNotificationCenter *center = NSDistributedNotificationCenter.defaultCenter;
  [center addObserver:self selector:@selector(screensaverWillStop:) name:@"com.apple.screensaver.willstop" object:nil];
  [center addObserver:self selector:@selector(otherInstanceDone:) name:IMHOptionsDismissed object:nil];
}

// macOS 26 keeps several instances alive: when the options close, the full-screen ones left behind go.
// (WebViewScreenSaver also tore them down when the preview stopped; on macOS 26 the preview stops just as the real
// saver starts, which left a black screen. The preview here never has a web view, so there is nothing to stop.)
- (void)otherInstanceDone:(NSNotification *)notification {
  [self teardown];
}

// Inspired by https://github.com/JohnCoates/Aerial/commit/8c78e7cc4f77f4417371966ae7666125d87496d1 (as in WebViewScreenSaver)
- (void)screensaverWillStop:(NSNotification *)notification {
  if (@available(macOS 14.0, *)) {
    [self teardown];
  }
}

#pragma mark - ScreenSaverView

- (void)startAnimation {
  [super startAnimation];
  if (self.isPreview || _webView) return;

  WKWebViewConfiguration *configuration = [[WKWebViewConfiguration alloc] init];
  WKPreferences *preferences = [[WKPreferences alloc] init];
  preferences.javaScriptCanOpenWindowsAutomatically = NO;
  configuration.preferences = preferences;

  _webView = [[WKWebView alloc] initWithFrame:self.bounds configuration:configuration];
  _webView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _webView.UIDelegate = self;
  _webView.navigationDelegate = self;
  _webView.layer.backgroundColor = [NSColor colorWithCalibratedWhite:0.04 alpha:1.0].CGColor;
  // no white flash while the page loads: internal setter, used only where it still exists
  if ([_webView respondsToSelector:NSSelectorFromString(@"_setDrawsTransparentBackground:")]) {
    [_webView setValue:@(YES) forKey:@"drawsTransparentBackground"];
  }
  // Since Sonoma the engine's view hierarchy occludes the web view, which would pause animations and JavaScript.
  [_webView imh_setWindowOcclusionDetectionEnabled:NO];
  [self addSubview:_webView];

  [self load];
  [self subscribeForNotifications];
}

- (void)stopAnimation {
  [super stopAnimation];
  [self teardown];
}

// On macOS 26 the saver view can get its final size after startAnimation: the web view follows it (otherwise it
// stays a small square in a corner).
- (void)setFrameSize:(NSSize)size {
  [super setFrameSize:size];
  _webView.frame = self.bounds;
}

- (void)layout {
  [super layout];
  _webView.frame = self.bounds;
}

- (void)animateOneFrame {
  [super animateOneFrame];
}

- (void)load {
  [_retryTimer invalidate];
  _retryTimer = nil;
  [_webView loadRequest:[NSURLRequest requestWithURL:[self.class addressWithPrefs:_prefs]]];
}

- (void)retryLater {
  if (!_webView || _retryTimer) return;
  _retryTimer = [NSTimer scheduledTimerWithTimeInterval:kRetrySeconds
                                                 target:self
                                               selector:@selector(load)
                                               userInfo:nil
                                                repeats:NO];
}

#pragma mark - Focus (no keyboard or mouse reaches the page)

- (NSView *)hitTest:(NSPoint)point {
  return self;
}

- (BOOL)acceptsFirstResponder {
  return NO;
}

- (BOOL)resignFirstResponder {
  return NO;
}

#pragma mark - WKNavigationDelegate

- (void)webView:(WKWebView *)webView
    decidePolicyForNavigationAction:(WKNavigationAction *)action
                    decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
  // No new windows, and the main frame never leaves imahora.com.
  NSString *host = action.request.URL.host.lowercaseString;
  BOOL ours = [host isEqualToString:@"imahora.com"] || [host hasSuffix:@".imahora.com"];
  if (action.targetFrame == nil || (action.targetFrame.isMainFrame && !ours)) {
    decisionHandler(WKNavigationActionPolicyCancel);
    return;
  }
  decisionHandler(WKNavigationActionPolicyAllow);
}

// A navigation we cancelled ourselves (policy) or that was replaced is not a failure.
static BOOL IsRealFailure(NSError *error) {
  if ([error.domain isEqualToString:NSURLErrorDomain] && error.code == NSURLErrorCancelled) return NO;
  if ([error.domain isEqualToString:@"WebKitErrorDomain"] && error.code == 102) return NO;  // interrupted by policy change
  return YES;
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
  if (IsRealFailure(error)) [self retryLater];
}

- (void)webView:(WKWebView *)webView didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error {
  if (IsRealFailure(error)) [self retryLater];
}

- (void)webViewWebContentProcessDidTerminate:(WKWebView *)webView {
  [self retryLater];
}

@end
