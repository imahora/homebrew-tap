//
//  IMHOptionsSheet.m
//  imahora screen saver
//
//  Copyright 2026 imahora.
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

#import "IMHOptionsSheet.h"

static BOOL IsImahoraHost(NSString *host) {
  host = host.lowercaseString;
  return [host isEqualToString:@"imahora.com"] || [host hasSuffix:@".imahora.com"];
}

@implementation IMHOptionsSheet {
  NSUserDefaults *_prefs;
  NSWindow *_window;
  NSTextField *_place;
  NSPopUpButton *_clock;
  NSTextField *_status;
  NSButton *_ok;
}

+ (NSDictionary *)placeFromQueryItems:(NSArray<NSURLQueryItem *> *)items {
  NSMutableDictionary *place = [NSMutableDictionary dictionary];
  for (NSURLQueryItem *item in items) {
    if ([@[ @"lat", @"lon", @"name", @"tz", @"lang" ] containsObject:item.name] && item.value.length) {
      place[item.name] = [item.value substringToIndex:MIN(item.value.length, (NSUInteger)80)];
    }
  }
  double lat = [place[@"lat"] doubleValue], lon = [place[@"lon"] doubleValue];
  BOOL valid = place[@"lat"] && place[@"lon"] && fabs(lat) <= 90 && fabs(lon) <= 180 &&
               [[NSScanner scannerWithString:place[@"lat"]] scanDouble:NULL] &&
               [[NSScanner scannerWithString:place[@"lon"]] scanDouble:NULL];
  return valid ? place : nil;
}

+ (NSDictionary *)placeFromPageHTML:(NSString *)html {
  if (!html.length) return nil;
  NSRegularExpression *iframe =
      [NSRegularExpression regularExpressionWithPattern:@"<iframe[^>]*\\ssrc=\"([^\"]*)\"" options:NSRegularExpressionCaseInsensitive error:nil];
  NSTextCheckingResult *match = [iframe firstMatchInString:html options:0 range:NSMakeRange(0, html.length)];
  if (!match) return nil;
  NSString *src = [[html substringWithRange:[match rangeAtIndex:1]] stringByReplacingOccurrencesOfString:@"&amp;" withString:@"&"];
  NSURLComponents *components = [NSURLComponents componentsWithString:src];
  return components ? [self placeFromQueryItems:components.queryItems] : nil;
}

- (instancetype)initWithPrefs:(NSUserDefaults *)prefs {
  self = [super init];
  if (self) {
    _prefs = prefs;
    [self build];
  }
  return self;
}

- (NSWindow *)window {
  return _window;
}

#pragma mark - Layout

- (NSTextField *)label:(NSString *)text frame:(NSRect)frame size:(CGFloat)size {
  NSTextField *label = [NSTextField wrappingLabelWithString:text];
  label.frame = frame;
  label.font = [NSFont systemFontOfSize:size];
  return label;
}

- (void)build {
  _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 520, 262)
                                        styleMask:NSWindowStyleMaskTitled
                                          backing:NSBackingStoreBuffered
                                            defer:NO];
  NSView *view = _window.contentView;

  NSTextField *title = [self label:@"imahora" frame:NSMakeRect(20, 222, 480, 22) size:15];
  title.font = [NSFont boldSystemFontOfSize:15];
  [view addSubview:title];

  [view addSubview:[self label:@"Place" frame:NSMakeRect(20, 189, 74, 18) size:13]];
  _place = [[NSTextField alloc] initWithFrame:NSMakeRect(100, 186, 400, 24)];
  _place.placeholderString = @"Where you are (from your internet connection)";
  _place.stringValue = [self savedPlaceAddress];
  [view addSubview:_place];

  NSTextField *help = [self label:@"To show another place, choose it on imahora.com and paste the address from your "
                                  @"browser here. City pages such as imahora.com/italy/rome/ work too."
                            frame:NSMakeRect(100, 138, 400, 42)
                             size:11];
  help.textColor = NSColor.secondaryLabelColor;
  [view addSubview:help];

  [view addSubview:[self label:@"Clock" frame:NSMakeRect(20, 104, 74, 18) size:13]];
  _clock = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(97, 98, 180, 28) pullsDown:NO];
  [_clock addItemsWithTitles:@[ @"Automatic", @"24-hour", @"12-hour" ]];
  NSString *clock = [_prefs stringForKey:@"clock"];
  [_clock selectItemAtIndex:[clock isEqualToString:@"24"] ? 1 : [clock isEqualToString:@"12"] ? 2 : 0];
  [view addSubview:_clock];

  _status = [self label:@"" frame:NSMakeRect(20, 58, 480, 32) size:11];
  _status.textColor = NSColor.systemRedColor;
  [view addSubview:_status];

  NSTextField *credit = [self label:@"Based on WebViewScreenSaver · Apache License 2.0" frame:NSMakeRect(20, 24, 290, 16) size:10];
  credit.textColor = NSColor.tertiaryLabelColor;
  [view addSubview:credit];

  NSButton *cancel = [NSButton buttonWithTitle:@"Cancel" target:self action:@selector(cancel:)];
  cancel.frame = NSMakeRect(318, 16, 90, 32);
  cancel.keyEquivalent = @"\e";
  [view addSubview:cancel];

  _ok = [NSButton buttonWithTitle:@"OK" target:self action:@selector(ok:)];
  _ok.frame = NSMakeRect(412, 16, 90, 32);
  _ok.keyEquivalent = @"\r";
  [view addSubview:_ok];
}

- (NSString *)savedPlaceAddress {
  NSDictionary *place = [_prefs dictionaryForKey:@"place"];
  if (!place[@"lat"] || !place[@"lon"]) return @"";
  NSURLComponents *components = [NSURLComponents componentsWithString:@"https://imahora.com/"];
  NSMutableArray *items = [NSMutableArray array];
  for (NSString *key in @[ @"lat", @"lon", @"name", @"tz", @"lang" ]) {
    if (place[key]) [items addObject:[NSURLQueryItem queryItemWithName:key value:place[key]]];
  }
  components.queryItems = items;
  return components.string ?: @"";
}

#pragma mark - Actions

- (void)cancel:(id)sender {
  [self.delegate optionsSheetDidFinish:self];
}

- (void)ok:(id)sender {
  NSInteger clock = _clock.indexOfSelectedItem;
  if (clock == 1) [_prefs setObject:@"24" forKey:@"clock"];
  else if (clock == 2) [_prefs setObject:@"12" forKey:@"clock"];
  else [_prefs removeObjectForKey:@"clock"];

  NSString *text = [_place.stringValue stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
  if (!text.length) {
    [_prefs removeObjectForKey:@"place"];
    [self finish];
    return;
  }
  if (![text containsString:@"://"]) text = [@"https://" stringByAppendingString:text];
  NSURLComponents *components = [NSURLComponents componentsWithString:text];
  if (!components || !IsImahoraHost(components.host)) {
    _status.textColor = NSColor.systemRedColor;
    _status.stringValue = @"This is not an imahora.com address.";
    return;
  }
  NSDictionary *place = [self.class placeFromQueryItems:components.queryItems];
  if (place) {
    [self savePlace:place];
    return;
  }

  // A city page: the place is in the address of its sky.
  components.scheme = @"https";
  _status.textColor = NSColor.secondaryLabelColor;
  _status.stringValue = @"Looking up the place…";
  _ok.enabled = NO;
  NSURLSessionConfiguration *configuration = NSURLSessionConfiguration.ephemeralSessionConfiguration;
  configuration.timeoutIntervalForRequest = 10;
  NSURLSession *session = [NSURLSession sessionWithConfiguration:configuration];
  [[session dataTaskWithURL:components.URL
          completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            NSString *html = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : nil;
            BOOL fromUs = IsImahoraHost(response.URL.host);
            NSDictionary *found = fromUs ? [self.class placeFromPageHTML:html] : nil;
            dispatch_async(dispatch_get_main_queue(), ^{
              self->_ok.enabled = YES;
              if (found) {
                [self savePlace:found];
              } else {
                self->_status.textColor = NSColor.systemRedColor;
                self->_status.stringValue = error ? @"imahora.com could not be reached. Check the connection and try again."
                                                  : @"No place found at this address. Choose the place on imahora.com and copy the address again.";
              }
            });
          }] resume];
  [session finishTasksAndInvalidate];
}

- (void)savePlace:(NSDictionary *)place {
  [_prefs setObject:place forKey:@"place"];
  [self finish];
}

- (void)finish {
  [_prefs synchronize];
  [self.delegate optionsSheetDidFinish:self];
}

@end
