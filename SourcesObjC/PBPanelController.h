#import "PBCommon.h"

@class PBStore, PBItem;

NS_ASSUME_NONNULL_BEGIN

@interface PBPanelController : NSObject

@property (nonatomic, copy, nullable) void (^onPaste)(PBItem *item, BOOL plainText);
@property (nonatomic, copy, nullable) void (^onOpenPreferences)(void);
@property (nonatomic, readonly, nullable) NSRunningApplication *previousApplication;
@property (nonatomic, readonly, getter=isVisible) BOOL visible;

- (instancetype)initWithStore:(PBStore *)store;
- (void)toggle;
- (void)show;
- (void)hideReturningFocus:(BOOL)returnFocus;
- (void)hideForPreferences;
- (void)reload;

@end

NS_ASSUME_NONNULL_END
