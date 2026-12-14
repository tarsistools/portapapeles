#import "PBHotKey.h"
#import <Carbon/Carbon.h>

static const OSType PBHotKeySignature = 0x50425354; // 'PBST'

#pragma mark - Atajo global

@interface PBHotKeyManager ()
@property (nonatomic) EventHotKeyRef hotKeyRef;
@property (nonatomic) EventHandlerRef handlerRef;
@end

static OSStatus PBHotKeyEventHandler(EventHandlerCallRef nextHandler, EventRef event, void *userData) {
    EventHotKeyID hotKeyID;
    OSStatus status = GetEventParameter(event, kEventParamDirectObject, typeEventHotKeyID,
                                        NULL, sizeof(hotKeyID), NULL, &hotKeyID);
    if (status != noErr || hotKeyID.signature != PBHotKeySignature) {
        return eventNotHandledErr;
    }

    PBHotKeyManager *manager = (__bridge PBHotKeyManager *)userData;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (manager.onPressed) manager.onPressed();
    });
    return noErr;
}

@implementation PBHotKeyManager

- (instancetype)init {
    self = [super init];
    if (self) {
        EventTypeSpec spec = {kEventClassKeyboard, kEventHotKeyPressed};
        InstallEventHandler(GetApplicationEventTarget(), PBHotKeyEventHandler, 1, &spec,
                            (__bridge void *)self, &_handlerRef);
    }
    return self;
}

- (void)dealloc {
    [self unregister];
    if (_handlerRef) RemoveEventHandler(_handlerRef);
}

- (BOOL)registerKeyCode:(UInt32)keyCode modifiers:(UInt32)modifiers {
    [self unregister];
    EventHotKeyID hotKeyID = {.signature = PBHotKeySignature, .id = 1};
    OSStatus status = RegisterEventHotKey(keyCode, modifiers, hotKeyID,
                                          GetApplicationEventTarget(), 0, &_hotKeyRef);
    return status == noErr;
}

- (void)unregister {
    if (_hotKeyRef) {
        UnregisterEventHotKey(_hotKeyRef);
        _hotKeyRef = NULL;
    }
}

@end

#pragma mark - Nombres de teclas

NSString *PBKeyDisplayName(unsigned short keyCode) {
    switch (keyCode) {
        case kVK_ANSI_A: return @"A";
        case kVK_ANSI_B: return @"B";
        case kVK_ANSI_C: return @"C";
        case kVK_ANSI_D: return @"D";
        case kVK_ANSI_E: return @"E";
        case kVK_ANSI_F: return @"F";
        case kVK_ANSI_G: return @"G";
        case kVK_ANSI_H: return @"H";
        case kVK_ANSI_I: return @"I";
        case kVK_ANSI_J: return @"J";
        case kVK_ANSI_K: return @"K";
        case kVK_ANSI_L: return @"L";
        case kVK_ANSI_M: return @"M";
        case kVK_ANSI_N: return @"N";
        case kVK_ANSI_O: return @"O";
        case kVK_ANSI_P: return @"P";
        case kVK_ANSI_Q: return @"Q";
        case kVK_ANSI_R: return @"R";
        case kVK_ANSI_S: return @"S";
        case kVK_ANSI_T: return @"T";
        case kVK_ANSI_U: return @"U";
        case kVK_ANSI_V: return @"V";
        case kVK_ANSI_W: return @"W";
        case kVK_ANSI_X: return @"X";
        case kVK_ANSI_Y: return @"Y";
        case kVK_ANSI_Z: return @"Z";
        case kVK_ANSI_0: return @"0";
        case kVK_ANSI_1: return @"1";
        case kVK_ANSI_2: return @"2";
        case kVK_ANSI_3: return @"3";
        case kVK_ANSI_4: return @"4";
        case kVK_ANSI_5: return @"5";
        case kVK_ANSI_6: return @"6";
        case kVK_ANSI_7: return @"7";
        case kVK_ANSI_8: return @"8";
        case kVK_ANSI_9: return @"9";
        case kVK_ANSI_Minus: return @"-";
        case kVK_ANSI_Equal: return @"=";
        case kVK_ANSI_LeftBracket: return @"[";
        case kVK_ANSI_RightBracket: return @"]";
        case kVK_ANSI_Backslash: return @"\\";
        case kVK_ANSI_Semicolon: return @";";
        case kVK_ANSI_Quote: return @"'";
        case kVK_ANSI_Comma: return @",";
        case kVK_ANSI_Period: return @".";
        case kVK_ANSI_Slash: return @"/";
        case kVK_ANSI_Grave: return @"`";
        case kVK_Space: return @"Espacio";
        case kVK_Tab: return @"Tab";
        case kVK_Return: return @"↩";
        case kVK_ANSI_KeypadEnter: return @"⌤";
        case kVK_Escape: return @"⎋";
        case kVK_Delete: return @"⌫";
        case kVK_ForwardDelete: return @"⌦";
        case kVK_LeftArrow: return @"←";
        case kVK_RightArrow: return @"→";
        case kVK_UpArrow: return @"↑";
        case kVK_DownArrow: return @"↓";
        case kVK_Home: return @"↖";
        case kVK_End: return @"↘";
        case kVK_PageUp: return @"⇞";
        case kVK_PageDown: return @"⇟";
        case kVK_F1: return @"F1";
        case kVK_F2: return @"F2";
        case kVK_F3: return @"F3";
        case kVK_F4: return @"F4";
        case kVK_F5: return @"F5";
        case kVK_F6: return @"F6";
        case kVK_F7: return @"F7";
        case kVK_F8: return @"F8";
        case kVK_F9: return @"F9";
        case kVK_F10: return @"F10";
        case kVK_F11: return @"F11";
        case kVK_F12: return @"F12";
        case kVK_F13: return @"F13";
        case kVK_F14: return @"F14";
        case kVK_F15: return @"F15";
        case kVK_F16: return @"F16";
        case kVK_F17: return @"F17";
        case kVK_F18: return @"F18";
        case kVK_F19: return @"F19";
        case kVK_F20: return @"F20";
        default: return nil;
    }
}

UInt32 PBCarbonModifiersFromFlags(NSEventModifierFlags flags) {
    UInt32 modifiers = 0;
    if (flags & NSEventModifierFlagCommand) modifiers |= (UInt32)cmdKey;
    if (flags & NSEventModifierFlagOption) modifiers |= (UInt32)optionKey;
    if (flags & NSEventModifierFlagControl) modifiers |= (UInt32)controlKey;
    if (flags & NSEventModifierFlagShift) modifiers |= (UInt32)shiftKey;
    return modifiers;
}

NSString *PBHotKeyDisplay(unsigned short keyCode, NSEventModifierFlags flags) {
    NSMutableString *text = [NSMutableString string];
    if (flags & NSEventModifierFlagControl) [text appendString:@"⌃"];
    if (flags & NSEventModifierFlagOption) [text appendString:@"⌥"];
    if (flags & NSEventModifierFlagShift) [text appendString:@"⇧"];
    if (flags & NSEventModifierFlagCommand) [text appendString:@"⌘"];
    [text appendString:PBKeyDisplayName(keyCode) ?: @"?"];
    return text;
}

#pragma mark - Campo capturador

@interface PBHotKeyRecorderView ()
@property (nonatomic) BOOL recording;
@end

@implementation PBHotKeyRecorderView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        _displayText = @"⌘⇧V";
    }
    return self;
}

- (BOOL)acceptsFirstResponder {
    return YES;
}

- (BOOL)canBecomeKeyView {
    return YES;
}

- (void)mouseDown:(NSEvent *)event {
    [self.window makeFirstResponder:self];
}

- (BOOL)becomeFirstResponder {
    self.recording = YES;
    [self setNeedsDisplay:YES];
    return YES;
}

- (BOOL)resignFirstResponder {
    self.recording = NO;
    [self setNeedsDisplay:YES];
    return YES;
}

- (void)keyDown:(NSEvent *)event {
    if (!self.recording) {
        [super keyDown:event];
        return;
    }

    if (event.keyCode == kVK_Escape) {
        [self.window makeFirstResponder:nil];
        return;
    }

    if (event.keyCode == kVK_Delete || event.keyCode == kVK_ForwardDelete) {
        [self applyKeyCode:kVK_ANSI_V
                  modifiers:(UInt32)cmdKey | (UInt32)shiftKey
                    display:PBHotKeyDisplay(kVK_ANSI_V,
                                            NSEventModifierFlagCommand | NSEventModifierFlagShift)];
        return;
    }

    NSEventModifierFlags flags = event.modifierFlags &
        (NSEventModifierFlagCommand | NSEventModifierFlagOption |
         NSEventModifierFlagControl | NSEventModifierFlagShift);

    if (event.keyCode == kVK_Tab && !(flags & (NSEventModifierFlagShift))) {
        [self.window makeFirstResponder:nil];
        return;
    }

    if (!(flags & (NSEventModifierFlagCommand | NSEventModifierFlagOption | NSEventModifierFlagControl))) {
        NSBeep();
        return;
    }
    if (!PBKeyDisplayName(event.keyCode)) {
        NSBeep();
        return;
    }

    [self applyKeyCode:event.keyCode
              modifiers:PBCarbonModifiersFromFlags(flags)
                display:PBHotKeyDisplay(event.keyCode, flags)];
}

- (void)applyKeyCode:(UInt32)keyCode modifiers:(UInt32)modifiers display:(NSString *)display {
    if (self.onChange && !self.onChange(keyCode, modifiers, display)) {
        NSBeep();
        self.recording = NO;
        [self.window makeFirstResponder:nil];
        [self setNeedsDisplay:YES];
        return;
    }

    self.keyCode = keyCode;
    self.carbonModifiers = modifiers;
    self.displayText = display;
    self.recording = NO;
    [self.window makeFirstResponder:nil];
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect {
    NSRect rect = NSInsetRect(self.bounds, 0.5, 0.5);
    NSBezierPath *path = [NSBezierPath bezierPathWithRoundedRect:rect xRadius:6 yRadius:6];

    if (self.recording) {
        [[NSColor.controlAccentColor colorWithAlphaComponent:0.12] setFill];
    } else {
        [NSColor.textBackgroundColor setFill];
    }
    [path fill];

    if (self.recording) {
        [NSColor.controlAccentColor setStroke];
    } else {
        [NSColor.separatorColor setStroke];
    }
    path.lineWidth = self.recording ? 2.0 : 1.0;
    [path stroke];

    NSString *text = self.recording ? @"Escribe el atajo…" : (self.displayText ?: @"⌘⇧V");
    NSDictionary<NSAttributedStringKey, id> *attributes = @{
        NSFontAttributeName: [NSFont systemFontOfSize:13
                                               weight:self.recording ? NSFontWeightRegular : NSFontWeightMedium],
        NSForegroundColorAttributeName: self.recording ? NSColor.controlAccentColor : NSColor.labelColor
    };
    NSSize size = [text sizeWithAttributes:attributes];
    NSPoint origin = NSMakePoint((NSWidth(self.bounds) - size.width) / 2.0,
                                 (NSHeight(self.bounds) - size.height) / 2.0);
    [text drawAtPoint:origin withAttributes:attributes];
}

@end
