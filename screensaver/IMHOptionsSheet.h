//
//  IMHOptionsSheet.h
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

#import <Cocoa/Cocoa.h>

@class IMHOptionsSheet;

@protocol IMHOptionsSheetDelegate <NSObject>
- (void)optionsSheetDidFinish:(IMHOptionsSheet *)sheet;
@end

// The Options… sheet, built in code (no XIB, so it builds with the Command Line Tools alone).
// Two settings: the place (an imahora.com address) and the clock (automatic, 24-hour, 12-hour).
@interface IMHOptionsSheet : NSObject

@property(nonatomic, weak) id<IMHOptionsSheetDelegate> delegate;
@property(nonatomic, readonly) NSWindow *window;

- (instancetype)initWithPrefs:(NSUserDefaults *)prefs;

// The place carried by an imahora.com address (lat, lon and optionally name, tz, lang), or nil.
+ (NSDictionary *)placeFromQueryItems:(NSArray<NSURLQueryItem *> *)items;
// The place of a city page, read from the address of its sky (iframe), or nil.
+ (NSDictionary *)placeFromPageHTML:(NSString *)html;

@end
