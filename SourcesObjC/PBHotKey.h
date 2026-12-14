#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@interface PBHotKeyManager : NSObject

@property (nonatomic, copy, nullable) void (^onPressed)(void);

- (BOOL)registerKeyCode:(UInt32)keyCode modifiers:(UInt32)modifiers;
- (void)unregister;

@end

FOUNDATION_EXPORT NSString * _Nullable PBKeyDisplayName(unsigned short keyCode);
FOUNDATION_EXPORT UInt32 PBCarbonModifiersFromFlags(NSEventModifierFlags flags);
FOUNDATION_EXPORT NSString *PBHotKeyDisplay(unsigned short keyCode, NSEventModifierFlags flags);

/// Campo para capturar una combinación de teclas.
@interface PBHotKeyRecorderView : NSView

@property (nonatomic) UInt32 keyCode;
@property (nonatomic) UInt32 carbonModifiers;
@property (nonatomic, copy) NSString *displayText;
@property (nonatomic, copy, nullable) BOOL (^onChange)(UInt32 keyCode, UInt32 modifiers, NSString *display);

@end

NS_ASSUME_NONNULL_END
