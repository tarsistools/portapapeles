#import "PBSystem.h"
#import <ServiceManagement/ServiceManagement.h>
#import <ApplicationServices/ApplicationServices.h>

#pragma mark - Inicio al arrancar

static NSString *const PBAgentLabel = @"com.local.portapapeles.launcher";

static NSURL *PBAgentURL(void) {
    return [[[NSFileManager defaultManager] homeDirectoryForCurrentUser]
        URLByAppendingPathComponent:@"Library/LaunchAgents/com.local.portapapeles.launcher.plist"];
}

static void PBRemoveAgent(void) {
    [[NSFileManager defaultManager] removeItemAtURL:PBAgentURL() error:NULL];
}

static NSError *PBInstallAgent(void) {
    NSDictionary *plist = @{
        @"Label": PBAgentLabel,
        @"ProgramArguments": @[@"/usr/bin/open", @"-a", [NSBundle mainBundle].bundlePath],
        @"RunAtLoad": @YES,
        @"ProcessType": @"Interactive"
    };
    NSData *data = [NSPropertyListSerialization dataWithPropertyList:plist
                                                              format:NSPropertyListXMLFormat_v1_0
                                                             options:0
                                                               error:NULL];
    if (!data) {
        return [NSError errorWithDomain:@"Portapapeles" code:1
                               userInfo:@{NSLocalizedDescriptionKey: @"No se pudo crear el archivo de inicio automático."}];
    }

    NSURL *url = PBAgentURL();
    [[NSFileManager defaultManager] createDirectoryAtURL:url.URLByDeletingLastPathComponent
                             withIntermediateDirectories:YES
                                              attributes:nil
                                                   error:NULL];
    NSError *writeError = nil;
    if (![data writeToURL:url options:NSDataWritingAtomic error:&writeError]) {
        return writeError;
    }
    return nil;
}

BOOL PBLoginItemIsEnabled(void) {
    if (@available(macOS 13.0, *)) {
        SMAppServiceStatus status = SMAppService.mainAppService.status;
        if (status == SMAppServiceStatusEnabled || status == SMAppServiceStatusRequiresApproval) return YES;
    }
    return [[NSFileManager defaultManager] fileExistsAtPath:PBAgentURL().path];
}

NSError *PBLoginItemSetEnabled(BOOL enabled) {
    if (enabled) {
        if (@available(macOS 13.0, *)) {
            NSError *error = nil;
            if ([SMAppService.mainAppService registerAndReturnError:&error]) {
                PBRemoveAgent();
                return nil;
            }
            // Si el sistema no lo permite, se usa un LaunchAgent.
        }
        return PBInstallAgent();
    }

    if (@available(macOS 13.0, *)) {
        [SMAppService.mainAppService unregisterAndReturnError:NULL];
    }
    PBRemoveAgent();
    return nil;
}

#pragma mark - Accesibilidad y pegado

BOOL PBAccessibilityTrusted(void) {
    return AXIsProcessTrusted();
}

void PBPromptAccessibility(void) {
    NSDictionary *options = @{(__bridge NSString *)kAXTrustedCheckOptionPrompt: @YES};
    AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)options);
}

void PBOpenAccessibilitySettings(void) {
    NSURL *url = [NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"];
    if (url) [NSWorkspace.sharedWorkspace openURL:url];
}

void PBResetAccessibilityPermission(void) {
    // Solo afecta al permiso de Accesibilidad de esta app.
    NSTask *task = [NSTask new];
    task.executableURL = [NSURL fileURLWithPath:@"/usr/bin/tccutil"];
    NSString *bundleID = [NSBundle mainBundle].bundleIdentifier ?: @"com.local.portapapeles";
    task.arguments = @[@"reset", @"Accessibility", bundleID];
    NSError *error = nil;
    if ([task launchAndReturnError:&error]) {
        [task waitUntilExit];
    } else {
        NSLog(@"[Portapapeles] No se pudo restablecer el permiso: %@", error);
    }
}

void PBPostCommandV(void) {
    if (!AXIsProcessTrusted()) return;

    CGEventSourceRef source = CGEventSourceCreate(kCGEventSourceStateCombinedSessionState);
    CGEventRef keyDown = CGEventCreateKeyboardEvent(source, (CGKeyCode)9, true);
    CGEventRef keyUp = CGEventCreateKeyboardEvent(source, (CGKeyCode)9, false);
    if (keyDown) CGEventSetFlags(keyDown, kCGEventFlagMaskCommand);
    if (keyUp) CGEventSetFlags(keyUp, kCGEventFlagMaskCommand);

    if (keyDown) CGEventPost(kCGHIDEventTap, keyDown);
    usleep(15000);
    if (keyUp) CGEventPost(kCGHIDEventTap, keyUp);

    if (keyDown) CFRelease(keyDown);
    if (keyUp) CFRelease(keyUp);
    if (source) CFRelease(source);
}

#pragma mark - Aviso flotante

@interface PBToast : NSObject
@property (nonatomic, strong, nullable) NSPanel *panel;
@property (nonatomic, copy, nullable) dispatch_block_t hideBlock;
+ (instancetype)shared;
- (void)show:(NSString *)message;
@end

@implementation PBToast

+ (PBToast *)shared {
    static PBToast *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [PBToast new];
    });
    return shared;
}

- (void)show:(NSString *)message {
    if (self.hideBlock) dispatch_block_cancel(self.hideBlock);
    [self.panel orderOut:nil];
    self.panel = nil;

    NSFont *font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium];
    CGFloat padding = 16;
    CGFloat textWidth = [message sizeWithAttributes:@{NSFontAttributeName: font}].width;
    CGFloat width = MIN(MAX(textWidth + padding * 2, 220), 560);
    CGFloat height = 38;

    NSPanel *panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, width, height)
                                               styleMask:(NSWindowStyleMaskBorderless |
                                                          NSWindowStyleMaskNonactivatingPanel)
                                                 backing:NSBackingStoreBuffered
                                                   defer:NO];
    panel.level = NSStatusWindowLevel;
    panel.opaque = NO;
    panel.backgroundColor = NSColor.clearColor;
    panel.hasShadow = YES;
    panel.ignoresMouseEvents = YES;
    panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces |
                               NSWindowCollectionBehaviorFullScreenAuxiliary;
    panel.animationBehavior = NSWindowAnimationBehaviorNone;

    NSVisualEffectView *effect = [[NSVisualEffectView alloc] initWithFrame:NSMakeRect(0, 0, width, height)];
    effect.material = NSVisualEffectMaterialHUDWindow;
    effect.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    effect.state = NSVisualEffectStateActive;
    effect.wantsLayer = YES;
    effect.layer.cornerRadius = 10;
    effect.layer.masksToBounds = YES;

    NSTextField *label = [NSTextField labelWithString:message];
    label.font = font;
    label.textColor = NSColor.whiteColor;
    label.alignment = NSTextAlignmentCenter;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    label.frame = NSMakeRect(padding, (height - 17) / 2, width - padding * 2, 17);
    [effect addSubview:label];

    panel.contentView = effect;

    NSScreen *screen = [NSScreen mainScreen] ?: [NSScreen screens].firstObject;
    if (screen) {
        NSRect visibleFrame = screen.visibleFrame;
        [panel setFrameOrigin:NSMakePoint(NSMidX(visibleFrame) - width / 2,
                                          NSMaxY(visibleFrame) - height - 60)];
    }

    [panel orderFrontRegardless];
    self.panel = panel;

    __weak NSPanel *weakPanel = panel;
    self.hideBlock = dispatch_block_create(0, ^{
        [weakPanel orderOut:nil];
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.9 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), self.hideBlock);
}

@end

void PBShowToast(NSString *message) {
    [[PBToast shared] show:message];
}
