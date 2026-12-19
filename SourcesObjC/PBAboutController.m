#import "PBAboutController.h"
#import "PBSystem.h"

@interface PBAboutController () <NSWindowDelegate>
@property (nonatomic, strong, nullable) NSPanel *panel;
@end

@implementation PBAboutController

- (void)show {
    if (self.panel) {
        [NSApp activateIgnoringOtherApps:YES];
        [self.panel center];
        [self.panel makeKeyAndOrderFront:nil];
        return;
    }

    NSPanel *panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 330, 338)
                                               styleMask:(NSWindowStyleMaskTitled |
                                                          NSWindowStyleMaskClosable)
                                                 backing:NSBackingStoreBuffered
                                                   defer:NO];
    panel.title = @"Acerca de Portapapeles";
    panel.releasedWhenClosed = NO;
    panel.delegate = self;
    panel.hidesOnDeactivate = NO;
    panel.contentView = [self buildContent];

    self.panel = panel;
    [NSApp activateIgnoringOtherApps:YES];
    [panel center];
    [panel makeKeyAndOrderFront:nil];
}

- (void)windowWillClose:(NSNotification *)notification {
    if (notification.object == self.panel) {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            weakSelf.panel = nil;
        });
    }
}

#pragma mark - Interfaz

- (NSView *)buildContent {
    NSView *content = [NSView new];
    NSStackView *stack = [NSStackView stackViewWithViews:@[]];
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeCenterX;
    stack.spacing = 3;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-16],
        [stack.topAnchor constraintGreaterThanOrEqualToAnchor:content.topAnchor constant:12],
        [stack.bottomAnchor constraintLessThanOrEqualToAnchor:content.bottomAnchor constant:-12],
        [stack.centerYAnchor constraintEqualToAnchor:content.centerYAnchor]
    ]];

    NSImageView *iconView = [NSImageView new];
    iconView.translatesAutoresizingMaskIntoConstraints = NO;
    NSImage *icon = NSApp.applicationIconImage;
    if (!icon) {
        NSString *iconPath = [[NSBundle mainBundle] pathForResource:@"AppIcon" ofType:@"icns"];
        if (iconPath) icon = [[NSImage alloc] initWithContentsOfFile:iconPath];
    }
    iconView.image = icon;
    iconView.imageScaling = NSImageScaleProportionallyUpOrDown;
    [stack addArrangedSubview:iconView];
    [NSLayoutConstraint activateConstraints:@[
        [iconView.widthAnchor constraintEqualToConstant:64],
        [iconView.heightAnchor constraintEqualToConstant:64]
    ]];

    NSTextField *title = [NSTextField labelWithString:@"Portapapeles"];
    title.font = [NSFont systemFontOfSize:17 weight:NSFontWeightBold];
    title.alignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:title];

    NSDictionary *info = NSBundle.mainBundle.infoDictionary ?: @{};
    NSString *version = info[@"CFBundleShortVersionString"] ?: @"?";
    NSString *build = info[@"CFBundleVersion"] ?: @"?";
    NSTextField *versionLabel = [NSTextField labelWithString:
        [NSString stringWithFormat:@"Versión %@ (Build %@)", version, build]];
    versionLabel.font = [NSFont systemFontOfSize:10.5];
    versionLabel.textColor = NSColor.secondaryLabelColor;
    versionLabel.alignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:versionLabel];

    NSTextField *description = [NSTextField wrappingLabelWithString:
        @"Historial rápido del portapapeles y pegado directo para macOS."];
    description.font = [NSFont systemFontOfSize:11.5];
    description.alignment = NSTextAlignmentCenter;
    description.maximumNumberOfLines = 0;
    [stack addArrangedSubview:description];
    [description.widthAnchor constraintEqualToAnchor:stack.widthAnchor].active = YES;

    NSTextField *author = [NSTextField labelWithString:@"Desarrollado por Tarsis Tools"];
    author.font = [NSFont systemFontOfSize:11.5];
    author.textColor = NSColor.secondaryLabelColor;
    author.alignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:author];

    NSTextField *privacy = [NSTextField wrappingLabelWithString:
        @"100 % local · Tus copias nunca salen de este Mac."];
    privacy.font = [NSFont systemFontOfSize:10.5];
    privacy.textColor = NSColor.secondaryLabelColor;
    privacy.alignment = NSTextAlignmentCenter;
    privacy.maximumNumberOfLines = 0;
    [stack addArrangedSubview:privacy];
    [privacy.widthAnchor constraintEqualToAnchor:stack.widthAnchor].active = YES;

    NSButton *website = [self linkButtonWithTitle:@"Web de Tarsis Tools"
                                           action:@selector(openWebsite:)];
    [stack addArrangedSubview:website];
    [website.widthAnchor constraintEqualToAnchor:stack.widthAnchor].active = YES;

    NSButton *repository = [self linkButtonWithTitle:@"Repositorio en GitHub"
                                              action:@selector(openRepository:)];
    [stack addArrangedSubview:repository];
    [repository.widthAnchor constraintEqualToAnchor:stack.widthAnchor].active = YES;

    NSButton *issues = [self linkButtonWithTitle:@"Reportar un problema"
                                         action:@selector(openIssues:)];
    [stack addArrangedSubview:issues];
    [issues.widthAnchor constraintEqualToAnchor:stack.widthAnchor].active = YES;

    NSButton *updates = [NSButton buttonWithTitle:@"Buscar actualizaciones…"
                                           target:self
                                           action:@selector(checkForUpdates:)];
    updates.bezelStyle = NSBezelStyleRounded;
    updates.controlSize = NSControlSizeSmall;
    updates.font = [NSFont systemFontOfSize:11];
    [stack addArrangedSubview:updates];

    NSButton *diagnostics = [NSButton buttonWithTitle:@"Copiar info de diagnóstico"
                                               target:self
                                               action:@selector(copyDiagnostics:)];
    diagnostics.bezelStyle = NSBezelStyleRounded;
    diagnostics.controlSize = NSControlSizeSmall;
    diagnostics.font = [NSFont systemFontOfSize:11];
    [stack addArrangedSubview:diagnostics];

    NSTextField *footer = [NSTextField labelWithString:
        @"© 2026 Tarsis Tools. Todos los derechos reservados."];
    footer.font = [NSFont systemFontOfSize:9];
    footer.textColor = NSColor.tertiaryLabelColor;
    footer.alignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:footer];
    [footer.widthAnchor constraintEqualToAnchor:stack.widthAnchor].active = YES;

    [stack setCustomSpacing:6 afterView:iconView];
    [stack setCustomSpacing:4 afterView:versionLabel];
    [stack setCustomSpacing:6 afterView:description];
    [stack setCustomSpacing:4 afterView:author];
    [stack setCustomSpacing:7 afterView:privacy];
    [stack setCustomSpacing:1 afterView:website];
    [stack setCustomSpacing:1 afterView:repository];
    [stack setCustomSpacing:7 afterView:issues];
    [stack setCustomSpacing:5 afterView:updates];
    [stack setCustomSpacing:5 afterView:diagnostics];

    return content;
}

- (NSButton *)linkButtonWithTitle:(NSString *)title action:(SEL)action {
    NSButton *button = [NSButton buttonWithTitle:title target:self action:action];
    button.bordered = NO;
    button.bezelStyle = NSBezelStyleInline;
    button.alignment = NSTextAlignmentCenter;
    button.focusRingType = NSFocusRingTypeNone;
    NSAttributedString *attributedTitle = [[NSAttributedString alloc] initWithString:title attributes:@{
        NSFontAttributeName: [NSFont systemFontOfSize:11.5],
        NSForegroundColorAttributeName: NSColor.linkColor,
        NSUnderlineStyleAttributeName: @(NSUnderlineStyleSingle)
    }];
    button.attributedTitle = attributedTitle;
    return button;
}

#pragma mark - Acciones

- (void)openWebsite:(id)sender {
    [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:@"https://tarsis-tools-web.tarsistools.workers.dev/es"]];
}

- (void)checkForUpdates:(id)sender {
    if (self.onCheckForUpdates) {
        self.onCheckForUpdates();
    }
}

- (void)openRepository:(id)sender {
    [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:@"https://github.com/tarsistools/portapapeles"]];
}

- (void)openIssues:(id)sender {
    [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:@"https://github.com/tarsistools/portapapeles/issues"]];
}

- (void)copyDiagnostics:(id)sender {
    NSDictionary *info = NSBundle.mainBundle.infoDictionary ?: @{};
    NSString *version = info[@"CFBundleShortVersionString"] ?: @"?";
    NSString *build = info[@"CFBundleVersion"] ?: @"?";

    NSOperatingSystemVersion os = NSProcessInfo.processInfo.operatingSystemVersion;
    NSString *macOS = [NSString stringWithFormat:@"macOS %ld.%ld.%ld",
                       (long)os.majorVersion, (long)os.minorVersion, (long)os.patchVersion];

#if defined(__arm64__)
    NSString *architecture = @"arm64";
#elif defined(__x86_64__)
    NSString *architecture = @"x86_64";
#else
    NSString *architecture = @"desconocida";
#endif

    NSString *accessibility = PBAccessibilityTrusted() ? @"concedida" : @"pendiente";
    NSString *line = [NSString stringWithFormat:
        @"Portapapeles %@ (Build %@) · %@ · %@ · Accesibilidad: %@",
        version, build, macOS, architecture, accessibility];

    NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
    [pasteboard clearContents];
    [pasteboard setString:line forType:NSPasteboardTypeString];

    if (self.onCopyDiagnostics) {
        self.onCopyDiagnostics();
    }
    PBShowToast(@"Info de diagnóstico copiada.");
}

@end
