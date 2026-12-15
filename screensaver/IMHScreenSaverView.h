//
//  IMHScreenSaverView.h
//  imahora screen saver
//
//  Derived from WebViewScreenSaverView.h of WebViewScreenSaver 2.5
//  (https://github.com/liquidx/webviewscreensaver), Copyright 2015 Alastair Tse and contributors.
//  Modified by imahora in December 2026 (see NOTICE): one fixed address, options built in code,
//  class names prefixed so it can live next to WebViewScreenSaver.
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

#import <Foundation/Foundation.h>
#import <ScreenSaver/ScreenSaver.h>
#import <WebKit/WebKit.h>

// Shows https://imahora.com full screen: the exact time over the live sky.
@interface IMHScreenSaverView : ScreenSaverView

// Address the screen saver loads, built from the saved options (place link, clock).
+ (NSURL *)addressWithPrefs:(NSUserDefaults *)prefs;

// prefs: tests pass their own store; the system uses ScreenSaverDefaults.
- (instancetype)initWithFrame:(NSRect)frame isPreview:(BOOL)isPreview prefsStore:(NSUserDefaults *)prefs;

// The web view while animating (tests take snapshots from it).
@property(nonatomic, readonly) WKWebView *webView;

@end
