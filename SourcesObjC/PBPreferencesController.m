#import "PBPreferencesController.h"
#import "PBCommon.h"
#import "PBStore.h"
#import "PBHotKey.h"
#import "PBSystem.h"
#import <Carbon/Carbon.h>

@interface PBPreferencesController ()

@property (nonatomic, strong) PBStore *store;
@property (nonatomic, strong, nullable) NSWindow *window;
@property (nonatomic, strong) PBHotKeyRecorderView *recorder;
@property (nonatomic, strong) NSButton *launchCheckbox;
@property (nonatomic, strong) NSButton *autoPasteCheckbox;
@property (nonatomic, strong) NSPopUpButton *maxItemsPopup;
@property (nonatomic, strong) NSTextField *countLabel;
@property (nonatomic, strong) NSTextField *accessibilityLabel;
@property (nonatomic, strong) NSTextField *accessibilityDot;
@property (nonatomic, strong) NSButton *accessibilityButton;
@property (nonatomic, strong, nullable) id keyObserver;

@end

@implementation PBPreferencesController

- (instancetype)initWithStore:(PBStore *)store {
    self = [super init];
    if (self) {
        _store = store;

        __weak typeof(self) weakSelf = self;
        _recorder = [[PBHotKeyRecorderView alloc] initWithFrame:NSZeroRect];
        _recorder.onChange = ^BOOL(UInt32 keyCode, UInt32 modifiers, NSString *display) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) return NO;
            BOOL (^handler)(UInt32, UInt32, NSString *) = strongSelf.onHotKeyChange;
            if (handler && !handler(keyCode, modifiers, display)) {
                [strongSelf showErrorWithTitle:@"No se pudo registrar ese atajo"
                                        message:@"Puede que ya esté en uso por el sistema u otra app. Prueba con otra combinación."];
                return NO;
            }
            PBSettings.shared.hotKeyCode = keyCode;
            PBSettings.shared.hotKeyModifiers = modifiers;
            PBSettings.shared.hotKeyDisplayText = display;
            return YES;
        };

        _keyObserver = [[NSNotificationCenter defaultCenter]
            addObserverForName:NSWindowDidBecomeKeyNotification
                        object:nil
                         queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *notification) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (strongSelf && notification.object == strongSelf->_window) {
                [strongSelf refresh];
            }
        }];
    }
    return self;
}

- (void)dealloc {
    if (self.keyObserver) [[NSNotificationCenter defaultCenter] removeObserver:self.keyObserver];
}

#pragma mark - Ventana

- (void)show {
    if (!self.window) self.window = [self buildWindow];
    [self refresh];
    [NSApp activateIgnoringOtherApps:YES];
    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
    [self.window makeFirstResponder:nil];
}

- (void)refreshIfVisible {
    if (self.window.isVisible) [self refresh];
}

- (NSWindow *)buildWindow {
    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 520, 600)
                                                   styleMask:(NSWindowStyleMaskTitled |
                                                              NSWindowStyleMaskClosable |
                                                              NSWindowStyleMaskMiniaturizable)
                                                     backing:NSBackingStoreBuffered
                                                       defer:NO];
    window.title = @"Preferencias de Portapapeles";
    window.releasedWhenClosed = NO;

    NSView *content = [NSView new];
    window.contentView = content;

    NSStackView *stack = [NSStackView stackViewWithViews:@[]];
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.spacing = 10;
    stack.edgeInsets = NSEdgeInsetsMake(20, 20, 20, 20);
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:content.topAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:content.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:content.trailingAnchor]
    ]];

    void (^add)(NSView *) = ^(NSView *view) {
        view.translatesAutoresizingMaskIntoConstraints = NO;
        [stack addArrangedSubview:view];
    };
    void (^addFull)(NSView *) = ^(NSView *view) {
        view.translatesAutoresizingMaskIntoConstraints = NO;
        [stack addArrangedSubview:view];
        [view.widthAnchor constraintEqualToAnchor:stack.widthAnchor constant:-40].active = YES;
    };

    // Atajo de teclado
    add([self sectionLabel:@"ATAJO DE TECLADO"]);

    self.recorder.frame = NSMakeRect(0, 0, 150, 30);
    [self.recorder.widthAnchor constraintEqualToConstant:150].active = YES;
    [self.recorder.heightAnchor constraintEqualToConstant:30].active = YES;

    NSButton *resetButton = [NSButton buttonWithTitle:@"Restablecer"
                                               target:self
                                               action:@selector(resetHotKey:)];
    resetButton.bezelStyle = NSBezelStyleRounded;
    resetButton.controlSize = NSControlSizeSmall;

    addFull([self horizontalStack:@[self.recorder, resetButton, [self spacer]] spacing:8]);
    addFull([self hintLabel:@"Haz clic en el campo y pulsa la combinación deseada (por ejemplo ⌘⇧V). También puedes abrir el historial desde el icono de la barra de menús."]);

    addFull([self separator]);

    // Comportamiento
    add([self sectionLabel:@"COMPORTAMIENTO"]);

    self.launchCheckbox = [NSButton checkboxWithTitle:@"Iniciar Portapapeles al iniciar sesión"
                                               target:self
                                               action:@selector(launchAtLoginToggled:)];
    add(self.launchCheckbox);

    self.autoPasteCheckbox = [NSButton checkboxWithTitle:@"Pegar automáticamente al elegir un elemento"
                                                  target:self
                                                  action:@selector(autoPasteToggled:)];
    add(self.autoPasteCheckbox);

    NSTextField *limitLabel = [NSTextField labelWithString:@"Guardar los últimos"];
    limitLabel.font = [NSFont systemFontOfSize:13];

    self.maxItemsPopup = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    for (NSNumber *value in @[@20, @50, @100, @200, @500]) {
        [self.maxItemsPopup addItemWithTitle:value.stringValue];
        self.maxItemsPopup.lastItem.tag = value.integerValue;
    }
    self.maxItemsPopup.target = self;
    self.maxItemsPopup.action = @selector(maxItemsChanged:);
    self.maxItemsPopup.controlSize = NSControlSizeSmall;

    NSTextField *limitSuffix = [NSTextField labelWithString:@"elementos"];
    limitSuffix.font = [NSFont systemFontOfSize:13];

    addFull([self horizontalStack:@[limitLabel, self.maxItemsPopup, limitSuffix, [self spacer]] spacing:8]);

    addFull([self separator]);

    // Historial
    add([self sectionLabel:@"HISTORIAL"]);

    self.countLabel = [NSTextField labelWithString:@""];
    self.countLabel.font = [NSFont systemFontOfSize:13];
    addFull(self.countLabel);

    NSButton *clearButton = [NSButton buttonWithTitle:@"Vaciar historial…"
                                               target:self
                                               action:@selector(clearHistory:)];
    clearButton.bezelStyle = NSBezelStyleRounded;
    add(clearButton);

    addFull([self separator]);

    // Permisos
    add([self sectionLabel:@"PERMISOS"]);

    self.accessibilityDot = [NSTextField labelWithString:@"●"];
    self.accessibilityDot.font = [NSFont systemFontOfSize:12];
    [self.accessibilityDot.widthAnchor constraintEqualToConstant:12].active = YES;

    self.accessibilityLabel = [NSTextField labelWithString:@""];
    self.accessibilityLabel.font = [NSFont systemFontOfSize:13];
    self.accessibilityLabel.lineBreakMode = NSLineBreakByTruncatingTail;

    self.accessibilityButton = [NSButton buttonWithTitle:@"Abrir Ajustes…"
                                                  target:self
                                                  action:@selector(openAccessibilitySettings:)];
    self.accessibilityButton.bezelStyle = NSBezelStyleRounded;
    self.accessibilityButton.controlSize = NSControlSizeSmall;

    NSButton *resetAccessButton = [NSButton buttonWithTitle:@"Restablecer…"
                                                     target:self
                                                     action:@selector(resetAccessibility:)];
    resetAccessButton.bezelStyle = NSBezelStyleRounded;
    resetAccessButton.controlSize = NSControlSizeSmall;
    resetAccessButton.toolTip = @"Elimina la autorización antigua de Accesibilidad para volver a concederla";

    addFull([self horizontalStack:@[self.accessibilityDot, self.accessibilityLabel,
                                    [self spacer], self.accessibilityButton,
                                    resetAccessButton] spacing:6]);
    addFull([self hintLabel:@"macOS exige este permiso para enviar ⌘V a la app activa. Si no lo concedes, el elemento se copia y puedes pegar manualmente. Si ya estaba autorizado y macOS lo vuelve a pedir, pulsa Restablecer… y concede el permiso de nuevo."]);

    addFull([self separator]);

    NSString *version = [NSBundle mainBundle].infoDictionary[@"CFBundleShortVersionString"] ?: @"1.0";
    NSTextField *footer = [NSTextField labelWithString:
        [NSString stringWithFormat:@"Portapapeles %@ · Grabación local, sin conexión a internet", version]];
    footer.font = [NSFont systemFontOfSize:10.5];
    footer.textColor = NSColor.tertiaryLabelColor;
    addFull(footer);

    [stack layoutSubtreeIfNeeded];
    NSSize fitting = stack.fittingSize;
    [window setContentSize:NSMakeSize(520, MAX(fitting.height, 420))];
    window.minSize = NSMakeSize(480, 380);

    return window;
}

#pragma mark - Refresco

- (void)refresh {
    PBSettings *settings = PBSettings.shared;
    self.recorder.keyCode = settings.hotKeyCode;
    self.recorder.carbonModifiers = settings.hotKeyModifiers;
    self.recorder.displayText = settings.hotKeyDisplayText;

    self.launchCheckbox.state = PBLoginItemIsEnabled() ? NSControlStateValueOn : NSControlStateValueOff;
    self.autoPasteCheckbox.state = settings.autoPaste ? NSControlStateValueOn : NSControlStateValueOff;

    NSInteger limit = settings.maxItems;
    if (![self.maxItemsPopup selectItemWithTag:limit]) {
        [self.maxItemsPopup addItemWithTitle:[NSString stringWithFormat:@"%ld", (long)limit]];
        self.maxItemsPopup.lastItem.tag = limit;
        [self.maxItemsPopup selectItemWithTag:limit];
    }

    NSInteger pinned = 0;
    for (PBItem *item in self.store.items) {
        if (item.pinned) pinned++;
    }
    NSInteger total = (NSInteger)self.store.items.count;
    self.countLabel.stringValue = total == 0
        ? @"No hay elementos guardados."
        : [NSString stringWithFormat:@"%ld elementos guardados · %ld fijados", (long)total, (long)pinned];

    BOOL trusted = PBAccessibilityTrusted();
    self.accessibilityDot.textColor = trusted ? NSColor.systemGreenColor : NSColor.systemOrangeColor;
    self.accessibilityLabel.stringValue = trusted
        ? @"Permiso de Accesibilidad concedido"
        : @"Permiso de Accesibilidad pendiente";
    self.accessibilityButton.title = trusted ? @"Abrir Ajustes…" : @"Conceder permiso…";
}

#pragma mark - Acciones

- (void)resetHotKey:(id)sender {
    UInt32 modifiers = (UInt32)cmdKey | (UInt32)shiftKey;
    NSString *display = PBHotKeyDisplay(kVK_ANSI_V,
                                        NSEventModifierFlagCommand | NSEventModifierFlagShift);
    if (self.onHotKeyChange && !self.onHotKeyChange(kVK_ANSI_V, modifiers, display)) {
        [self showErrorWithTitle:@"No se pudo registrar el atajo"
                         message:@"Prueba con otra combinación."];
        return;
    }
    PBSettings.shared.hotKeyCode = kVK_ANSI_V;
    PBSettings.shared.hotKeyModifiers = modifiers;
    PBSettings.shared.hotKeyDisplayText = display;
    [self refresh];
}

- (void)launchAtLoginToggled:(id)sender {
    BOOL wants = self.launchCheckbox.state == NSControlStateValueOn;
    NSError *error = PBLoginItemSetEnabled(wants);
    if (error) {
        self.launchCheckbox.state = wants ? NSControlStateValueOff : NSControlStateValueOn;
        [self showErrorWithTitle:@"No se pudo cambiar el inicio automático"
                         message:error.localizedDescription ?: @"Error desconocido"];
    }
    [self refresh];
}

- (void)autoPasteToggled:(id)sender {
    PBSettings.shared.autoPaste = self.autoPasteCheckbox.state == NSControlStateValueOn;
}

- (void)maxItemsChanged:(id)sender {
    NSInteger value = self.maxItemsPopup.selectedItem.tag;
    if (value <= 0) return;
    PBSettings.shared.maxItems = value;
    [self.store enforceLimit];
    [self refresh];
}

- (void)clearHistory:(id)sender {
    if (!self.window) return;

    NSAlert *alert = [NSAlert new];
    alert.messageText = @"¿Vaciar el historial?";
    alert.informativeText = @"Elige si quieres conservar los elementos fijados.";
    alert.alertStyle = NSAlertStyleWarning;
    [alert addButtonWithTitle:@"Conservar fijados"];
    [alert addButtonWithTitle:@"Vaciar todo"];
    [alert addButtonWithTitle:@"Cancelar"];

    __weak typeof(self) weakSelf = self;
    [alert beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse response) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        if (response == NSAlertFirstButtonReturn) {
            [strongSelf.store clearKeepingPinned:YES];
        } else if (response == NSAlertSecondButtonReturn) {
            [strongSelf.store clearKeepingPinned:NO];
        }
        [strongSelf refresh];
    }];
}

- (void)openAccessibilitySettings:(id)sender {
    PBPromptAccessibility();
    PBOpenAccessibilitySettings();
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [weakSelf refresh];
    });
}

- (void)resetAccessibility:(id)sender {
    NSAlert *alert = [NSAlert new];
    alert.messageText = @"¿Restablecer el permiso de Accesibilidad?";
    alert.informativeText = @"Se eliminará la autorización actual de Portapapeles y tendrás que concederla de nuevo en Ajustes del Sistema.\n\nÚsalo si macOS sigue pidiendo el permiso aunque ya esté autorizado.";
    alert.alertStyle = NSAlertStyleWarning;
    [alert addButtonWithTitle:@"Cancelar"];
    [alert addButtonWithTitle:@"Restablecer"];

    __weak typeof(self) weakSelf = self;
    if (self.window.isVisible) {
        [alert beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse response) {
            if (response != NSAlertSecondButtonReturn) return;
            PBResetAccessibilityPermission();
            [weakSelf refresh];
            PBPromptAccessibility();
            PBOpenAccessibilitySettings();
        }];
    }
}

#pragma mark - Utilidades

- (void)showErrorWithTitle:(NSString *)title message:(NSString *)message {
    NSAlert *alert = [NSAlert new];
    alert.messageText = title;
    alert.informativeText = message;
    alert.alertStyle = NSAlertStyleWarning;
    [alert addButtonWithTitle:@"Aceptar"];

    if (self.window.isVisible) {
        [alert beginSheetModalForWindow:self.window completionHandler:nil];
    } else {
        [alert runModal];
    }
}

- (NSTextField *)sectionLabel:(NSString *)text {
    NSTextField *label = [NSTextField labelWithString:text];
    label.font = [NSFont systemFontOfSize:10.5 weight:NSFontWeightSemibold];
    label.textColor = NSColor.tertiaryLabelColor;
    return label;
}

- (NSTextField *)hintLabel:(NSString *)text {
    NSTextField *label = [NSTextField wrappingLabelWithString:text];
    label.font = [NSFont systemFontOfSize:11];
    label.textColor = NSColor.secondaryLabelColor;
    label.maximumNumberOfLines = 0;
    return label;
}

- (NSBox *)separator {
    NSBox *box = [NSBox new];
    box.boxType = NSBoxSeparator;
    return box;
}

- (NSStackView *)horizontalStack:(NSArray<NSView *> *)views spacing:(CGFloat)spacing {
    NSStackView *stack = [NSStackView stackViewWithViews:views];
    stack.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    stack.alignment = NSLayoutAttributeCenterY;
    stack.spacing = spacing;
    return stack;
}

- (NSView *)spacer {
    NSView *view = [NSView new];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    [view.widthAnchor constraintGreaterThanOrEqualToConstant:8].active = YES;
    [view setContentHuggingPriority:NSLayoutPriorityDefaultLow
                     forOrientation:NSLayoutConstraintOrientationHorizontal];
    [view setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow
                                   forOrientation:NSLayoutConstraintOrientationHorizontal];
    return view;
}

@end
