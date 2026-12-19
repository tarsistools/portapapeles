#import "PBAppDelegate.h"
#import "PBCommon.h"
#import "PBStore.h"
#import "PBMonitor.h"
#import "PBHotKey.h"
#import "PBPanelController.h"
#import "PBPreferencesController.h"
#import "PBAboutController.h"
#import "PBSystem.h"
#import <Sparkle/Sparkle.h>

@interface PBAppDelegate ()

@property (nonatomic, strong) PBStore *store;
@property (nonatomic, strong) PBMonitor *monitor;
@property (nonatomic, strong) PBPanelController *panelController;
@property (nonatomic, strong) PBPreferencesController *preferences;
@property (nonatomic, strong) PBAboutController *aboutController;
@property (nonatomic, strong) SPUStandardUpdaterController *updaterController;
@property (nonatomic, strong) PBHotKeyManager *hotKeyManager;
@property (nonatomic, strong) NSStatusItem *statusItem;
@property (nonatomic, strong, nullable) id<NSObject> activityToken;
@property (nonatomic) BOOL didWarnAccessibility;

@end

@implementation PBAppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    [self buildMainMenu];

    self.activityToken = [[NSProcessInfo processInfo]
        beginActivityWithOptions:NSActivityUserInitiatedAllowingIdleSystemSleep
                          reason:@"Vigilar el portapapeles"];

    self.store = [PBStore new];
    [self.store load];

    self.panelController = [[PBPanelController alloc] initWithStore:self.store];
    __weak typeof(self) weakSelf = self;
    self.panelController.onPaste = ^(PBItem *item, BOOL plainText) {
        [weakSelf pasteItem:item plainText:plainText];
    };
    self.panelController.onOpenPreferences = ^{
        [weakSelf openPreferences];
    };

    self.preferences = [[PBPreferencesController alloc] initWithStore:self.store];
    self.preferences.onHotKeyChange = ^BOOL(UInt32 keyCode, UInt32 modifiers, NSString *display) {
        BOOL accepted = [weakSelf.hotKeyManager registerKeyCode:keyCode modifiers:modifiers];
        if (!accepted) {
            [weakSelf.hotKeyManager registerKeyCode:PBSettings.shared.hotKeyCode
                                          modifiers:PBSettings.shared.hotKeyModifiers];
        } else {
            weakSelf.statusItem.button.toolTip =
                [NSString stringWithFormat:@"Portapapeles · %@", display];
        }
        return accepted;
    };

    self.monitor = [[PBMonitor alloc] initWithStore:self.store];
    [self.monitor start];

    self.updaterController = [[SPUStandardUpdaterController alloc] initWithStartingUpdater:YES
                                                                         updaterDelegate:nil
                                                                      userDriverDelegate:nil];

    self.aboutController = [PBAboutController new];
    self.aboutController.onCopyDiagnostics = ^{
        [weakSelf.monitor noteExternalWrite];
    };
    self.aboutController.onCheckForUpdates = ^{
        [weakSelf checkForUpdates:nil];
    };

    self.store.onChange = ^{
        [weakSelf.panelController reload];
        [weakSelf.preferences refreshIfVisible];
    };

    [self setupStatusItem];

    self.hotKeyManager = [PBHotKeyManager new];
    self.hotKeyManager.onPressed = ^{
        [weakSelf.panelController toggle];
    };
    BOOL registered = [self.hotKeyManager registerKeyCode:PBSettings.shared.hotKeyCode
                                               modifiers:PBSettings.shared.hotKeyModifiers];
    if (!registered) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [weakSelf warnHotKeyRegistration];
        });
    }

    if ([[[NSProcessInfo processInfo] arguments] containsObject:@"--show-history"]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [weakSelf.panelController show];
        });
    } else {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [weakSelf maybePromptAccessibility];
        });
    }
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    [self.monitor stop];
    [self.hotKeyManager unregister];
    [self.store saveNow];
    if (self.activityToken) {
        [[NSProcessInfo processInfo] endActivity:self.activityToken];
        self.activityToken = nil;
    }
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    return NO;
}

#pragma mark - Barra de menús

- (void)setupStatusItem {
    self.statusItem = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    NSStatusBarButton *button = self.statusItem.button;
    if (!button) return;

    button.image = PBSymbol(@"doc.on.clipboard", 16, NSFontWeightRegular);
    button.toolTip = [NSString stringWithFormat:@"Portapapeles · %@", PBSettings.shared.hotKeyDisplayText];
    button.target = self;
    button.action = @selector(statusItemClicked:);
    [button sendActionOn:(NSEventMaskLeftMouseUp | NSEventMaskRightMouseUp)];
}

- (void)statusItemClicked:(id)sender {
    NSEvent *event = NSApp.currentEvent;
    if (event.type == NSEventTypeRightMouseUp ||
        (event.modifierFlags & NSEventModifierFlagControl)) {
        [self showStatusMenu];
    } else {
        [self.panelController toggle];
    }
}

- (void)showStatusMenu {
    NSMenu *menu = [self buildStatusMenu];
    self.statusItem.menu = menu;
    [self.statusItem.button performClick:nil];
    self.statusItem.menu = nil;
}

- (NSMenu *)buildStatusMenu {
    NSMenu *menu = [NSMenu new];

    NSMenuItem *open = [[NSMenuItem alloc] initWithTitle:@"Abrir historial"
                                                  action:@selector(menuOpenHistory:)
                                           keyEquivalent:@""];
    open.target = self;
    open.image = PBSymbol(@"doc.on.clipboard", 13, NSFontWeightRegular);
    [menu addItem:open];

    NSMenuItem *shortcut = [[NSMenuItem alloc] initWithTitle:
        [NSString stringWithFormat:@"Atajo: %@", PBSettings.shared.hotKeyDisplayText]
                                                      action:nil
                                               keyEquivalent:@""];
    shortcut.enabled = NO;
    [menu addItem:shortcut];

    [menu addItem:NSMenuItem.separatorItem];

    NSMenuItem *prefs = [[NSMenuItem alloc] initWithTitle:@"Preferencias…"
                                                   action:@selector(menuOpenPreferences:)
                                            keyEquivalent:@","];
    prefs.target = self;
    [menu addItem:prefs];

    NSMenuItem *launch = [[NSMenuItem alloc] initWithTitle:@"Iniciar al iniciar sesión"
                                                    action:@selector(menuToggleLaunch:)
                                             keyEquivalent:@""];
    launch.target = self;
    launch.state = PBLoginItemIsEnabled() ? NSControlStateValueOn : NSControlStateValueOff;
    [menu addItem:launch];

    [menu addItem:NSMenuItem.separatorItem];

    NSMenuItem *clear = [[NSMenuItem alloc] initWithTitle:@"Vaciar historial…"
                                                   action:@selector(menuClearHistory:)
                                            keyEquivalent:@""];
    clear.target = self;
    [menu addItem:clear];

    [menu addItem:NSMenuItem.separatorItem];

    NSMenuItem *updates = [[NSMenuItem alloc] initWithTitle:@"Buscar actualizaciones…"
                                                     action:@selector(checkForUpdates:)
                                              keyEquivalent:@""];
    updates.target = self;
    [menu addItem:updates];

    NSMenuItem *about = [[NSMenuItem alloc] initWithTitle:@"Acerca de Portapapeles…"
                                                   action:@selector(menuAbout:)
                                            keyEquivalent:@""];
    about.target = self;
    [menu addItem:about];

    NSMenuItem *quit = [[NSMenuItem alloc] initWithTitle:@"Salir de Portapapeles"
                                                  action:@selector(terminate:)
                                           keyEquivalent:@"q"];
    [menu addItem:quit];

    return menu;
}

- (void)buildMainMenu {
    NSMenu *mainMenu = [NSMenu new];

    NSMenuItem *appItem = [NSMenuItem new];
    [mainMenu addItem:appItem];
    NSMenu *appMenu = [NSMenu new];

    NSMenuItem *about = [[NSMenuItem alloc] initWithTitle:@"Acerca de Portapapeles…"
                                                   action:@selector(menuAbout:)
                                            keyEquivalent:@""];
    about.target = self;
    [appMenu addItem:about];

    NSMenuItem *updates = [[NSMenuItem alloc] initWithTitle:@"Buscar actualizaciones…"
                                                     action:@selector(checkForUpdates:)
                                              keyEquivalent:@""];
    updates.target = self;
    [appMenu addItem:updates];
    [appMenu addItem:NSMenuItem.separatorItem];

    NSMenuItem *prefs = [[NSMenuItem alloc] initWithTitle:@"Preferencias…"
                                                   action:@selector(menuOpenPreferences:)
                                            keyEquivalent:@","];
    prefs.target = self;
    [appMenu addItem:prefs];
    [appMenu addItem:NSMenuItem.separatorItem];

    NSMenuItem *quit = [[NSMenuItem alloc] initWithTitle:@"Salir de Portapapeles"
                                                  action:@selector(terminate:)
                                           keyEquivalent:@"q"];
    [appMenu addItem:quit];
    appItem.submenu = appMenu;

    NSMenuItem *editItem = [NSMenuItem new];
    [mainMenu addItem:editItem];
    NSMenu *editMenu = [[NSMenu alloc] initWithTitle:@"Edición"];
    [editMenu addItemWithTitle:@"Deshacer" action:@selector(undo:) keyEquivalent:@"z"];
    [editMenu addItemWithTitle:@"Rehacer" action:@selector(redo:) keyEquivalent:@"Z"];
    [editMenu addItem:NSMenuItem.separatorItem];
    [editMenu addItemWithTitle:@"Cortar" action:@selector(cut:) keyEquivalent:@"x"];
    [editMenu addItemWithTitle:@"Copiar" action:@selector(copy:) keyEquivalent:@"c"];
    [editMenu addItemWithTitle:@"Pegar" action:@selector(paste:) keyEquivalent:@"v"];
    [editMenu addItemWithTitle:@"Seleccionar todo" action:@selector(selectAll:) keyEquivalent:@"a"];
    editItem.submenu = editMenu;

    NSApp.mainMenu = mainMenu;
}

#pragma mark - Acciones del menú

- (void)menuOpenHistory:(id)sender {
    if (!self.panelController.visible) [self.panelController show];
}

- (void)menuOpenPreferences:(id)sender {
    [self openPreferences];
}

- (void)menuToggleLaunch:(id)sender {
    NSError *error = PBLoginItemSetEnabled(!PBLoginItemIsEnabled());
    if (error) {
        [self showAlertWithTitle:@"No se pudo cambiar el inicio automático"
                         message:error.localizedDescription ?: @"Error desconocido"];
    }
}

- (void)menuClearHistory:(id)sender {
    NSAlert *alert = [NSAlert new];
    alert.messageText = @"¿Vaciar el historial?";
    alert.informativeText = @"Elige si quieres conservar los elementos fijados.";
    alert.alertStyle = NSAlertStyleWarning;
    [alert addButtonWithTitle:@"Conservar fijados"];
    [alert addButtonWithTitle:@"Vaciar todo"];
    [alert addButtonWithTitle:@"Cancelar"];
    [NSApp activateIgnoringOtherApps:YES];

    NSModalResponse response = [alert runModal];
    if (response == NSAlertFirstButtonReturn) {
        [self.store clearKeepingPinned:YES];
    } else if (response == NSAlertSecondButtonReturn) {
        [self.store clearKeepingPinned:NO];
    }
}

- (void)menuAbout:(id)sender {
    [self.aboutController show];
}

- (void)checkForUpdates:(id)sender {
    [self.updaterController checkForUpdates:sender];
}

#pragma mark - Flujo de pegado

- (void)openPreferences {
    [self.panelController hideForPreferences];
    [self.preferences show];
}

- (void)pasteItem:(PBItem *)item plainText:(BOOL)plainText {
    NSRunningApplication *target = self.panelController.previousApplication;
    BOOL copied = [self.store copyItemToPasteboard:item plainText:plainText];
    [self.monitor noteExternalWrite];

    if (!copied) {
        [self showAlertWithTitle:@"No se pudo copiar el elemento"
                         message:@"Puede que el archivo original ya no exista."];
        return;
    }

    if (!PBSettings.shared.autoPaste) {
        [target activateWithOptions:(NSApplicationActivateAllWindows | NSApplicationActivateIgnoringOtherApps)];
        PBShowToast(@"Copiado. Pulsa ⌘V para pegar.");
        return;
    }

    if (!PBAccessibilityTrusted()) {
        if (!self.didWarnAccessibility) {
            self.didWarnAccessibility = YES;
            NSAlert *alert = [NSAlert new];
            alert.messageText = @"Falta el permiso de Accesibilidad";
            alert.informativeText = @"El elemento se ha copiado, pero macOS impide pegar automáticamente. Puedes pegar con ⌘V o conceder el permiso en Ajustes del Sistema.\n\nSi ya lo habías autorizado, usa Preferencias → Permisos → Restablecer permiso… para eliminar la entrada antigua y autorizar esta versión.";
            [alert addButtonWithTitle:@"Abrir Ajustes"];
            [alert addButtonWithTitle:@"Ahora no"];
            [NSApp activateIgnoringOtherApps:YES];
            if ([alert runModal] == NSAlertFirstButtonReturn) {
                PBPromptAccessibility();
                PBOpenAccessibilitySettings();
            }
        } else {
            PBShowToast(@"Copiado. Concede Accesibilidad para pegar automáticamente.");
        }
        [target activateWithOptions:(NSApplicationActivateAllWindows | NSApplicationActivateIgnoringOtherApps)];
        return;
    }

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [self activateAndPasteToApplication:target];
    });
}

- (void)activateAndPasteToApplication:(NSRunningApplication *)target {
    if (!target || target.processIdentifier == getpid()) {
        PBShowToast(@"Copiado. Pulsa ⌘V para pegar.");
        return;
    }

    [target activateWithOptions:(NSApplicationActivateAllWindows | NSApplicationActivateIgnoringOtherApps)];

    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:1.0];
    [self attemptPasteToApplication:target deadline:deadline];
}

- (void)attemptPasteToApplication:(NSRunningApplication *)target deadline:(NSDate *)deadline {
    NSRunningApplication *frontmost = NSWorkspace.sharedWorkspace.frontmostApplication;
    if (frontmost && frontmost.processIdentifier == target.processIdentifier) {
        PBPostCommandV();
        return;
    }

    if ([deadline timeIntervalSinceNow] > 0) {
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.02 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [weakSelf attemptPasteToApplication:target deadline:deadline];
        });
    } else {
        PBShowToast(@"Copiado. Pulsa ⌘V en la app de destino.");
    }
}

#pragma mark - Avisos y permisos

- (void)maybePromptAccessibility {
    PBSettings *settings = PBSettings.shared;
    if (!settings.autoPaste || PBAccessibilityTrusted() || settings.didPromptAccessibility) return;
    settings.didPromptAccessibility = YES;

    NSAlert *alert = [NSAlert new];
    alert.messageText = @"Permite pegar automáticamente";
    alert.informativeText = @"Portapapeles necesita el permiso de Accesibilidad para pegar el elemento elegido en la app que estés usando.\n\nActívalo en Ajustes del Sistema → Privacidad y seguridad → Accesibilidad.\n\nSi ya aparece autorizado y macOS lo vuelve a pedir, usa Preferencias → Permisos → Restablecer permiso… para limpiar la autorización antigua.";
    [alert addButtonWithTitle:@"Abrir Ajustes"];
    [alert addButtonWithTitle:@"Más tarde"];
    [NSApp activateIgnoringOtherApps:YES];
    if ([alert runModal] == NSAlertFirstButtonReturn) {
        PBPromptAccessibility();
        PBOpenAccessibilitySettings();
    }
}

- (void)warnHotKeyRegistration {
    NSAlert *alert = [NSAlert new];
    alert.messageText = [NSString stringWithFormat:@"No se pudo registrar el atajo %@",
                         PBSettings.shared.hotKeyDisplayText];
    alert.informativeText = @"Puede que esté en uso por el sistema u otra app. Puedes abrir el historial desde el icono de la barra de menús y elegir otro atajo en Preferencias.";
    [alert addButtonWithTitle:@"Abrir Preferencias"];
    [alert addButtonWithTitle:@"Ahora no"];
    [NSApp activateIgnoringOtherApps:YES];
    if ([alert runModal] == NSAlertFirstButtonReturn) {
        [self openPreferences];
    }
}

- (void)showAlertWithTitle:(NSString *)title message:(NSString *)message {
    NSAlert *alert = [NSAlert new];
    alert.messageText = title;
    alert.informativeText = message;
    [alert addButtonWithTitle:@"Aceptar"];
    [NSApp activateIgnoringOtherApps:YES];
    [alert runModal];
}

@end
