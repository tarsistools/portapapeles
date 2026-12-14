#import <Cocoa/Cocoa.h>

@class PBStore;

NS_ASSUME_NONNULL_BEGIN

@interface PBPreferencesController : NSObject

@property (nonatomic, copy, nullable) BOOL (^onHotKeyChange)(UInt32 keyCode, UInt32 modifiers, NSString *display);

- (instancetype)initWithStore:(PBStore *)store;
- (void)show;
- (void)refreshIfVisible;

@end

NS_ASSUME_NONNULL_END
