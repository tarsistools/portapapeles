#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT BOOL PBLoginItemIsEnabled(void);
FOUNDATION_EXPORT NSError * _Nullable PBLoginItemSetEnabled(BOOL enabled);

FOUNDATION_EXPORT BOOL PBAccessibilityTrusted(void);
FOUNDATION_EXPORT void PBPromptAccessibility(void);
FOUNDATION_EXPORT void PBOpenAccessibilitySettings(void);
FOUNDATION_EXPORT void PBResetAccessibilityPermission(void);
FOUNDATION_EXPORT void PBPostCommandV(void);

FOUNDATION_EXPORT void PBShowToast(NSString *message);

NS_ASSUME_NONNULL_END
