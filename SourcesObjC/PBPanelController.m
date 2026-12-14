#import "PBPanelController.h"
#import "PBStore.h"
#import <Carbon/Carbon.h>
#import <ApplicationServices/ApplicationServices.h>

static NSRect PBFocusedCaretRect(pid_t pid) {
    if (pid <= 0 || !AXIsProcessTrusted()) return NSZeroRect;

    AXUIElementRef application = AXUIElementCreateApplication(pid);
    if (!application) return NSZeroRect;
    AXUIElementSetMessagingTimeout(application, 0.25);

    NSRect result = NSZeroRect;
    CFTypeRef focusedValue = NULL;
    AXError focusedError = AXUIElementCopyAttributeValue(application,
                                                        kAXFocusedUIElementAttribute,
                                                        &focusedValue);
    if (focusedError == kAXErrorSuccess && focusedValue) {
        AXUIElementRef element = (AXUIElementRef)focusedValue;
        CFTypeRef rangeValue = NULL;
        AXError rangeError = AXUIElementCopyAttributeValue(element,
                                                          kAXSelectedTextRangeAttribute,
                                                          &rangeValue);
        if (rangeError == kAXErrorSuccess && rangeValue) {
            CFRange range;
            if (AXValueGetValue((AXValueRef)rangeValue, kAXValueCFRangeType, &range)
                && range.location >= 0 && range.length >= 0) {
                AXValueRef rangeAX = AXValueCreate(kAXValueCFRangeType, &range);
                if (rangeAX) {
                    CFTypeRef boundsValue = NULL;
                    AXError boundsError = AXUIElementCopyParameterizedAttributeValue(
                        element,
                        kAXBoundsForRangeParameterizedAttribute,
                        rangeAX,
                        &boundsValue
                    );
                    if (boundsError == kAXErrorSuccess && boundsValue) {
                        CGRect rect;
                        if (AXValueGetValue((AXValueRef)boundsValue, kAXValueCGRectType, &rect)
                            && (rect.size.width > 0 || rect.size.height > 0)) {
                            result = rect;
                        }
                        CFRelease(boundsValue);
                    }
                    CFRelease(rangeAX);
                }
            }
            CFRelease(rangeValue);
        }
        CFRelease(focusedValue);
    }
    CFRelease(application);
    return result;
}

#pragma mark - Panel

@interface PBPanel : NSPanel
@end

@implementation PBPanel
- (BOOL)canBecomeKeyWindow { return YES; }
- (BOOL)canBecomeMainWindow { return NO; }
@end

#pragma mark - Fila

@interface PBRowView : NSTableCellView
- (void)configureWithItem:(PBItem *)item image:(nullable NSImage *)image;
- (void)setRowSelected:(BOOL)selected;
@end

@interface PBRowView ()
@property (nonatomic, strong) NSView *iconContainer;
@property (nonatomic, strong) NSImageView *iconView;
@property (nonatomic, strong) NSTextField *titleLabel;
@property (nonatomic, strong) NSTextField *subtitleLabel;
@property (nonatomic, strong) NSImageView *pinView;
@property (nonatomic) BOOL rowSelected;
@end

@implementation PBRowView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        self.identifier = @"PBRow";
        [self buildUI];
    }
    return self;
}

- (void)buildUI {
    self.iconContainer = [NSView new];
    self.iconContainer.translatesAutoresizingMaskIntoConstraints = NO;
    self.iconContainer.wantsLayer = YES;
    self.iconContainer.layer.cornerRadius = 7;
    self.iconContainer.layer.masksToBounds = YES;
    [self addSubview:self.iconContainer];

    self.iconView = [NSImageView new];
    self.iconView.translatesAutoresizingMaskIntoConstraints = NO;
    self.iconView.imageScaling = NSImageScaleProportionallyUpOrDown;
    self.iconView.imageAlignment = NSImageAlignCenter;
    [self.iconContainer addSubview:self.iconView];

    self.titleLabel = [NSTextField labelWithString:@""];
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.titleLabel.font = [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
    self.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    self.titleLabel.maximumNumberOfLines = 1;
    self.titleLabel.cell.truncatesLastVisibleLine = YES;
    [self addSubview:self.titleLabel];

    self.subtitleLabel = [NSTextField labelWithString:@""];
    self.subtitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.subtitleLabel.font = [NSFont systemFontOfSize:11];
    self.subtitleLabel.textColor = NSColor.secondaryLabelColor;
    self.subtitleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    self.subtitleLabel.maximumNumberOfLines = 1;
    [self addSubview:self.subtitleLabel];

    self.pinView = [NSImageView new];
    self.pinView.translatesAutoresizingMaskIntoConstraints = NO;
    self.pinView.image = PBSymbol(@"pin.fill", 9, NSFontWeightSemibold);
    self.pinView.contentTintColor = NSColor.tertiaryLabelColor;
    [self addSubview:self.pinView];

    [NSLayoutConstraint activateConstraints:@[
        [self.iconContainer.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:9],
        [self.iconContainer.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [self.iconContainer.widthAnchor constraintEqualToConstant:38],
        [self.iconContainer.heightAnchor constraintEqualToConstant:38],

        [self.iconView.leadingAnchor constraintEqualToAnchor:self.iconContainer.leadingAnchor constant:6],
        [self.iconView.trailingAnchor constraintEqualToAnchor:self.iconContainer.trailingAnchor constant:-6],
        [self.iconView.topAnchor constraintEqualToAnchor:self.iconContainer.topAnchor constant:6],
        [self.iconView.bottomAnchor constraintEqualToAnchor:self.iconContainer.bottomAnchor constant:-6],

        [self.titleLabel.leadingAnchor constraintEqualToAnchor:self.iconContainer.trailingAnchor constant:10],
        [self.titleLabel.trailingAnchor constraintEqualToAnchor:self.pinView.leadingAnchor constant:-6],
        [self.titleLabel.topAnchor constraintEqualToAnchor:self.topAnchor constant:10],

        [self.subtitleLabel.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],
        [self.subtitleLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-10],
        [self.subtitleLabel.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:3],

        [self.pinView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-10],
        [self.pinView.centerYAnchor constraintEqualToAnchor:self.titleLabel.centerYAnchor],
        [self.pinView.widthAnchor constraintEqualToConstant:12],
        [self.pinView.heightAnchor constraintEqualToConstant:12]
    ]];

    [self updateColors];
}

- (void)configureWithItem:(PBItem *)item image:(NSImage *)image {
    NSString *preview = item.preview;
    if (preview.length > 220) {
        NSRange safeRange = [preview rangeOfComposedCharacterSequencesForRange:NSMakeRange(0, 220)];
        preview = [preview substringWithRange:safeRange];
    }
    self.titleLabel.stringValue = preview;
    self.subtitleLabel.stringValue = item.detailText;
    self.pinView.hidden = !item.pinned;

    if (item.kind == PBItemKindImage && image) {
        self.iconView.image = image;
        self.iconView.contentTintColor = nil;
    } else {
        NSString *name = @"text.alignleft";
        if (item.kind == PBItemKindFiles) name = @"doc.on.doc";
        if (item.kind == PBItemKindImage) name = @"photo";
        self.iconView.image = PBSymbol(name, 17, NSFontWeightRegular);
        self.iconView.contentTintColor = NSColor.secondaryLabelColor;
    }
    [self updateColors];
}

- (void)setRowSelected:(BOOL)selected {
    _rowSelected = selected;
    [self updateColors];
}

- (void)updateColors {
    BOOL selected = self.rowSelected;
    self.titleLabel.textColor = selected ? NSColor.whiteColor : NSColor.labelColor;
    self.subtitleLabel.textColor = selected
        ? [NSColor.whiteColor colorWithAlphaComponent:0.78]
        : NSColor.secondaryLabelColor;
    self.pinView.contentTintColor = selected
        ? [NSColor.whiteColor colorWithAlphaComponent:0.8]
        : NSColor.tertiaryLabelColor;
    if (self.iconView.image.template) {
        self.iconView.contentTintColor = selected ? NSColor.whiteColor : NSColor.secondaryLabelColor;
    }
    self.iconContainer.layer.backgroundColor = selected
        ? [NSColor.whiteColor colorWithAlphaComponent:0.18].CGColor
        : [NSColor.quaternaryLabelColor colorWithAlphaComponent:0.35].CGColor;
}

@end

#pragma mark - Fila de tabla

@interface PBTableRowView : NSTableRowView
@end

@implementation PBTableRowView

- (void)setSelected:(BOOL)selected {
    [super setSelected:selected];
    [self syncCells];
}

- (BOOL)isEmphasized {
    return YES;
}

- (void)didAddSubview:(NSView *)subview {
    [super didAddSubview:subview];
    [self syncCells];
}

- (void)syncCells {
    for (NSView *view in self.subviews) {
        if ([view isKindOfClass:[PBRowView class]]) {
            [(PBRowView *)view setRowSelected:self.selected];
        }
    }
}

- (void)drawSelectionInRect:(NSRect)dirtyRect {
    if (!self.selected) return;
    NSRect rect = NSInsetRect(self.bounds, 6, 2);
    NSBezierPath *path = [NSBezierPath bezierPathWithRoundedRect:rect xRadius:8 yRadius:8];
    [NSColor.controlAccentColor setFill];
    [path fill];
}

@end

#pragma mark - Controlador del panel

@interface PBPanelController () <NSTableViewDataSource, NSTableViewDelegate, NSSearchFieldDelegate, NSMenuDelegate>

@property (nonatomic, strong) PBStore *store;
@property (nonatomic, strong) PBPanel *panel;
@property (nonatomic, strong) NSVisualEffectView *effectView;
@property (nonatomic, strong) NSSearchField *searchField;
@property (nonatomic, strong) NSTableView *tableView;
@property (nonatomic, strong) NSScrollView *scrollView;
@property (nonatomic, strong) NSTextField *emptyLabel;
@property (nonatomic, strong) NSMutableArray<PBItem *> *filteredItems;
@property (nonatomic, strong, nullable) id keyMonitor;
@property (nonatomic, strong, nullable) id resignObserver;
@property (nonatomic, strong, nullable) id workspaceObserver;
@property (nonatomic, strong, nullable) NSRunningApplication *previousApp;
@property (nonatomic, strong, nullable) NSRunningApplication *lastExternalApp;
@property (nonatomic, strong, nullable) PBItem *contextItem;
@property (nonatomic, strong) NSMenuItem *plainPasteItem;
@property (nonatomic, strong) NSMenuItem *pinItem;
@property (nonatomic) BOOL visible;
@property (nonatomic) BOOL menuOpen;

@end

@implementation PBPanelController

- (instancetype)initWithStore:(PBStore *)store {
    self = [super init];
    if (self) {
        _store = store;
        _filteredItems = [NSMutableArray array];
        NSRunningApplication *frontmost = NSWorkspace.sharedWorkspace.frontmostApplication;
        if (frontmost && frontmost.processIdentifier != getpid()) {
            _lastExternalApp = frontmost;
        }
        _panel = [[PBPanel alloc] initWithContentRect:NSMakeRect(0, 0, 360, 520)
                                           styleMask:(NSWindowStyleMaskBorderless |
                                                      NSWindowStyleMaskNonactivatingPanel)
                                             backing:NSBackingStoreBuffered
                                               defer:NO];
        _panel.opaque = NO;
        _panel.backgroundColor = NSColor.clearColor;
        _panel.hasShadow = YES;
        _panel.level = NSFloatingWindowLevel;
        _panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces |
                                    NSWindowCollectionBehaviorFullScreenAuxiliary;
        _panel.hidesOnDeactivate = NO;
        _panel.releasedWhenClosed = NO;
        _panel.animationBehavior = NSWindowAnimationBehaviorNone;

        [self buildUI];
        [self installKeyMonitor];

        __weak typeof(self) weakSelf = self;
        _resignObserver = [[NSNotificationCenter defaultCenter]
            addObserverForName:NSApplicationDidResignActiveNotification
                        object:nil
                         queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
            if (weakSelf.visible) [weakSelf hideReturningFocus:NO];
        }];

        _workspaceObserver = [[[NSWorkspace sharedWorkspace] notificationCenter]
            addObserverForName:NSWorkspaceDidActivateApplicationNotification
                        object:nil
                         queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
            NSRunningApplication *app = note.userInfo[NSWorkspaceApplicationKey];
            if (app && app.processIdentifier != getpid()) {
                weakSelf.lastExternalApp = app;
            }
        }];
    }
    return self;
}

- (void)dealloc {
    if (self.keyMonitor) [NSEvent removeMonitor:self.keyMonitor];
    if (self.resignObserver) [[NSNotificationCenter defaultCenter] removeObserver:self.resignObserver];
    if (self.workspaceObserver) {
        [[[NSWorkspace sharedWorkspace] notificationCenter] removeObserver:self.workspaceObserver];
    }
}

- (NSRunningApplication *)previousApplication {
    return self.previousApp;
}

#pragma mark - Interfaz

- (void)buildUI {
    NSVisualEffectView *effect = [NSVisualEffectView new];
    effect.material = NSVisualEffectMaterialPopover;
    effect.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    effect.state = NSVisualEffectStateActive;
    effect.wantsLayer = YES;
    effect.layer.cornerRadius = 12;
    effect.layer.masksToBounds = YES;
    self.effectView = effect;
    self.panel.contentView = effect;

    self.searchField = [NSSearchField new];
    self.searchField.translatesAutoresizingMaskIntoConstraints = NO;
    self.searchField.placeholderString = @"Buscar en el portapapeles…";
    self.searchField.font = [NSFont systemFontOfSize:13];
    self.searchField.sendsSearchStringImmediately = YES;
    self.searchField.delegate = self;
    self.searchField.focusRingType = NSFocusRingTypeNone;
    [effect addSubview:self.searchField];

    NSBox *headerSeparator = [NSBox new];
    headerSeparator.boxType = NSBoxSeparator;
    headerSeparator.translatesAutoresizingMaskIntoConstraints = NO;
    [effect addSubview:headerSeparator];

    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"item"];
    column.resizingMask = NSTableColumnAutoresizingMask;
    column.width = 344;

    self.tableView = [NSTableView new];
    [self.tableView addTableColumn:column];
    self.tableView.headerView = nil;
    self.tableView.rowHeight = 56;
    self.tableView.intercellSpacing = NSMakeSize(0, 0);
    self.tableView.backgroundColor = NSColor.clearColor;
    self.tableView.selectionHighlightStyle = NSTableViewSelectionHighlightStyleRegular;
    self.tableView.allowsMultipleSelection = NO;
    self.tableView.allowsEmptySelection = YES;
    self.tableView.columnAutoresizingStyle = NSTableViewUniformColumnAutoresizingStyle;
    self.tableView.style = NSTableViewStylePlain;
    self.tableView.delegate = self;
    self.tableView.dataSource = self;
    self.tableView.target = self;
    self.tableView.action = @selector(rowClicked:);
    self.tableView.menu = [self makeContextMenu];
    self.tableView.frame = NSMakeRect(0, 0, 360, 0);
    self.tableView.autoresizingMask = NSViewWidthSizable;

    self.scrollView = [NSScrollView new];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.scrollView.hasVerticalScroller = YES;
    self.scrollView.autohidesScrollers = YES;
    self.scrollView.drawsBackground = NO;
    self.scrollView.documentView = self.tableView;
    [effect addSubview:self.scrollView];

    self.emptyLabel = [NSTextField labelWithString:@"Aún no hay nada copiado"];
    self.emptyLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.emptyLabel.font = [NSFont systemFontOfSize:12];
    self.emptyLabel.textColor = NSColor.tertiaryLabelColor;
    self.emptyLabel.alignment = NSTextAlignmentCenter;
    self.emptyLabel.hidden = YES;
    [effect addSubview:self.emptyLabel];

    NSBox *footerSeparator = [NSBox new];
    footerSeparator.boxType = NSBoxSeparator;
    footerSeparator.translatesAutoresizingMaskIntoConstraints = NO;
    [effect addSubview:footerSeparator];

    NSTextField *footerLabel = [NSTextField labelWithString:@"↑↓ navegar · ↵ pegar · esc cerrar"];
    footerLabel.translatesAutoresizingMaskIntoConstraints = NO;
    footerLabel.font = [NSFont systemFontOfSize:10.5];
    footerLabel.textColor = NSColor.tertiaryLabelColor;
    [effect addSubview:footerLabel];

    NSButton *gear = [NSButton buttonWithImage:PBSymbol(@"gearshape", 13, NSFontWeightRegular)
                                        target:self
                                        action:@selector(openPreferencesPressed:)];
    gear.translatesAutoresizingMaskIntoConstraints = NO;
    gear.bordered = NO;
    gear.contentTintColor = NSColor.secondaryLabelColor;
    gear.toolTip = @"Preferencias";
    [effect addSubview:gear];

    [NSLayoutConstraint activateConstraints:@[
        [self.searchField.topAnchor constraintEqualToAnchor:effect.topAnchor constant:10],
        [self.searchField.leadingAnchor constraintEqualToAnchor:effect.leadingAnchor constant:10],
        [self.searchField.trailingAnchor constraintEqualToAnchor:effect.trailingAnchor constant:-10],
        [self.searchField.heightAnchor constraintEqualToConstant:26],

        [headerSeparator.topAnchor constraintEqualToAnchor:self.searchField.bottomAnchor constant:10],
        [headerSeparator.leadingAnchor constraintEqualToAnchor:effect.leadingAnchor],
        [headerSeparator.trailingAnchor constraintEqualToAnchor:effect.trailingAnchor],
        [headerSeparator.heightAnchor constraintEqualToConstant:1],

        [self.scrollView.topAnchor constraintEqualToAnchor:headerSeparator.bottomAnchor constant:2],
        [self.scrollView.leadingAnchor constraintEqualToAnchor:effect.leadingAnchor],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:effect.trailingAnchor],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:footerSeparator.topAnchor],

        [footerSeparator.leadingAnchor constraintEqualToAnchor:effect.leadingAnchor],
        [footerSeparator.trailingAnchor constraintEqualToAnchor:effect.trailingAnchor],
        [footerSeparator.bottomAnchor constraintEqualToAnchor:effect.bottomAnchor constant:-31],
        [footerSeparator.heightAnchor constraintEqualToConstant:1],

        [footerLabel.leadingAnchor constraintEqualToAnchor:effect.leadingAnchor constant:12],
        [footerLabel.centerYAnchor constraintEqualToAnchor:effect.bottomAnchor constant:-15],

        [gear.trailingAnchor constraintEqualToAnchor:effect.trailingAnchor constant:-8],
        [gear.centerYAnchor constraintEqualToAnchor:footerLabel.centerYAnchor],
        [gear.widthAnchor constraintEqualToConstant:22],
        [gear.heightAnchor constraintEqualToConstant:22],

        [self.emptyLabel.centerXAnchor constraintEqualToAnchor:self.scrollView.centerXAnchor],
        [self.emptyLabel.topAnchor constraintEqualToAnchor:self.scrollView.topAnchor constant:70],
        [self.emptyLabel.widthAnchor constraintEqualToAnchor:self.scrollView.widthAnchor constant:-40]
    ]];
}

- (NSMenu *)makeContextMenu {
    NSMenu *menu = [NSMenu new];
    menu.delegate = self;

    NSMenuItem *paste = [[NSMenuItem alloc] initWithTitle:@"Pegar"
                                                   action:@selector(contextPaste:)
                                            keyEquivalent:@""];
    paste.target = self;
    [menu addItem:paste];

    self.plainPasteItem = [[NSMenuItem alloc] initWithTitle:@"Pegar como texto sin formato"
                                                     action:@selector(contextPlainPaste:)
                                              keyEquivalent:@""];
    self.plainPasteItem.target = self;
    [menu addItem:self.plainPasteItem];

    [menu addItem:NSMenuItem.separatorItem];

    self.pinItem = [[NSMenuItem alloc] initWithTitle:@"Fijar"
                                              action:@selector(contextTogglePin:)
                                       keyEquivalent:@""];
    self.pinItem.target = self;
    [menu addItem:self.pinItem];

    NSMenuItem *remove = [[NSMenuItem alloc] initWithTitle:@"Eliminar"
                                                    action:@selector(contextDelete:)
                                             keyEquivalent:@""];
    remove.target = self;
    [menu addItem:remove];

    return menu;
}

#pragma mark - Mostrar y ocultar

- (void)toggle {
    if (self.visible) {
        [self hideReturningFocus:YES];
    } else {
        [self show];
    }
}

- (void)show {
    if (self.visible) return;
    NSRunningApplication *frontmost = NSWorkspace.sharedWorkspace.frontmostApplication;
    if (frontmost && frontmost.processIdentifier != getpid()) {
        self.previousApp = frontmost;
    } else if (self.lastExternalApp) {
        self.previousApp = self.lastExternalApp;
    } else {
        self.previousApp = frontmost;
    }

    self.searchField.stringValue = @"";
    [self refreshFilterKeepingSelection:NO];
    [self positionPanel];

    [NSApp activateIgnoringOtherApps:YES];
    self.panel.alphaValue = 0;
    [self.panel makeKeyAndOrderFront:nil];
    [self.panel makeFirstResponder:self.searchField];
    self.visible = YES;

    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
        context.duration = 0.1;
        [[self.panel animator] setAlphaValue:1.0];
    } completionHandler:nil];

}

- (void)hideReturningFocus:(BOOL)returnFocus {
    if (!self.visible) return;
    self.visible = NO;
    [self.panel orderOut:nil];

    NSRunningApplication *app = self.previousApp;
    if (returnFocus && app && app.processIdentifier != getpid()) {
        [app activateWithOptions:NSApplicationActivateIgnoringOtherApps];
    }
}

- (void)hideForPreferences {
    [self hideReturningFocus:NO];
}

- (void)reload {
    if (!self.visible) return;
    [self refreshFilterKeepingSelection:YES];
}

- (NSScreen *)screenContainingPoint:(NSPoint)point {
    for (NSScreen *screen in [NSScreen screens]) {
        if (NSMouseInRect(point, screen.frame, NO)) return screen;
    }
    return nil;
}

- (void)positionPanel {
    NSPoint mouse = [NSEvent mouseLocation];
    NSScreen *mouseScreen = [self screenContainingPoint:mouse];
    if (!mouseScreen) mouseScreen = [NSScreen mainScreen] ?: [NSScreen screens].firstObject;
    if (!mouseScreen) return;

    NSScreen *mainScreen = nil;
    for (NSScreen *candidate in [NSScreen screens]) {
        if (NSEqualPoints(candidate.frame.origin, NSZeroPoint)) {
            mainScreen = candidate;
            break;
        }
    }
    if (!mainScreen) mainScreen = [NSScreen screens].firstObject;
    CGFloat mainHeight = mainScreen ? NSHeight(mainScreen.frame) : 0;

    // El panel aparece junto al punto de inserción de la app en la que estabas.
    // Si esa app no expone el caret, se usa la posición del puntero.
    NSRect caretRect = NSZeroRect;
    if (self.previousApp && self.previousApp.processIdentifier != getpid()) {
        caretRect = PBFocusedCaretRect(self.previousApp.processIdentifier);
    }

    NSScreen *screen = mouseScreen;
    if (!NSIsEmptyRect(caretRect) && mainHeight > 0) {
        NSPoint caretPoint = NSMakePoint(NSMidX(caretRect), mainHeight - NSMidY(caretRect));
        NSScreen *caretScreen = [self screenContainingPoint:caretPoint];
        if (caretScreen) {
            screen = caretScreen;
        } else {
            caretRect = NSZeroRect;
        }
    }

    NSRect visibleFrame = screen.visibleFrame;
    CGFloat width = 360;
    CGFloat height = MIN(520, MAX(320, NSHeight(visibleFrame) - 80));
    CGFloat margin = 8;

    CGFloat x;
    CGFloat y;

    if (!NSIsEmptyRect(caretRect) && mainScreen) {
        CGFloat caretLeft = NSMinX(caretRect);
        CGFloat caretTop = mainHeight - NSMinY(caretRect);
        CGFloat caretBottom = mainHeight - NSMaxY(caretRect);

        x = caretLeft;
        y = caretBottom - 8 - height;
        if (y < NSMinY(visibleFrame) + margin) {
            y = caretTop + 8;
        }
    } else {
        x = mouse.x + 12;
        y = mouse.y - height - 12;
        if (y < NSMinY(visibleFrame) + margin) {
            y = mouse.y + 12;
        }
    }

    if (x + width > NSMaxX(visibleFrame) - margin) {
        x = NSMaxX(visibleFrame) - width - margin;
    }
    x = MAX(NSMinX(visibleFrame) + margin, MIN(x, NSMaxX(visibleFrame) - width - margin));
    y = MAX(NSMinY(visibleFrame) + margin, MIN(y, NSMaxY(visibleFrame) - height - margin));

    [self.panel setFrame:NSMakeRect(x, y, width, height) display:YES];
}

#pragma mark - Datos

- (void)refreshFilterKeepingSelection:(BOOL)keepSelection {
    NSInteger previousCount = (NSInteger)self.filteredItems.count;
    NSString *selectedID = nil;
    NSInteger previousRow = self.tableView.selectedRow;
    if (keepSelection && previousCount > 0 && previousRow >= 0 && previousRow < previousCount) {
        selectedID = self.filteredItems[previousRow].itemID;
    }

    NSArray<PBItem *> *result = [self.store filteredWithQuery:self.searchField.stringValue];
    self.filteredItems = [NSMutableArray arrayWithArray:result];
    [self.tableView reloadData];
    self.emptyLabel.hidden = self.filteredItems.count > 0;

    NSInteger rowToSelect = -1;
    if (selectedID) {
        for (NSUInteger index = 0; index < self.filteredItems.count; index++) {
            if ([self.filteredItems[index].itemID isEqualToString:selectedID]) {
                rowToSelect = (NSInteger)index;
                break;
            }
        }
    }
    if (rowToSelect < 0 && self.filteredItems.count > 0) rowToSelect = 0;

    if (rowToSelect >= 0) {
        [self.tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:rowToSelect]
                   byExtendingSelection:NO];
        [self.tableView scrollRowToVisible:rowToSelect];
    } else {
        [self.tableView deselectAll:nil];
    }
    [self updateSelectionColors];
}

- (void)updateSelectionColors {
    NSInteger selectedRow = self.tableView.selectedRow;
    for (NSInteger row = 0; row < (NSInteger)self.filteredItems.count; row++) {
        PBRowView *cell = (PBRowView *)[self.tableView viewAtColumn:0 row:row makeIfNecessary:NO];
        if ([cell isKindOfClass:[PBRowView class]]) {
            [cell setRowSelected:(row == selectedRow)];
        }
    }
}

- (void)moveSelectionBy:(NSInteger)delta {
    if (!self.filteredItems.count) return;
    NSInteger row = self.tableView.selectedRow;
    if (row < 0) row = delta > 0 ? -1 : 0;
    NSInteger next = MAX(0, MIN((NSInteger)self.filteredItems.count - 1, row + delta));
    [self.tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:next] byExtendingSelection:NO];
    [self.tableView scrollRowToVisible:next];
    [self updateSelectionColors];
}

- (void)pasteSelected {
    NSInteger row = self.tableView.selectedRow;
    if (row < 0 || row >= (NSInteger)self.filteredItems.count) return;
    PBItem *item = self.filteredItems[row];
    [self hideReturningFocus:NO];
    if (self.onPaste) self.onPaste(item, NO);
}

- (void)deleteSelected {
    NSInteger row = self.tableView.selectedRow;
    if (row < 0 || row >= (NSInteger)self.filteredItems.count) return;
    [self.store deleteItem:self.filteredItems[row].itemID];
}

- (void)togglePinSelected {
    NSInteger row = self.tableView.selectedRow;
    if (row < 0 || row >= (NSInteger)self.filteredItems.count) return;
    [self.store togglePin:self.filteredItems[row].itemID];
}

#pragma mark - Acciones

- (void)rowClicked:(id)sender {
    if (!self.visible) return;
    NSInteger row = self.tableView.clickedRow >= 0 ? self.tableView.clickedRow : self.tableView.selectedRow;
    if (row < 0 || row >= (NSInteger)self.filteredItems.count) return;
    [self.tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
    [self pasteSelected];
}

- (void)openPreferencesPressed:(id)sender {
    [self hideReturningFocus:NO];
    if (self.onOpenPreferences) self.onOpenPreferences();
}

- (void)contextPaste:(id)sender {
    PBItem *item = self.contextItem;
    if (!item) return;
    [self hideReturningFocus:NO];
    if (self.onPaste) self.onPaste(item, NO);
}

- (void)contextPlainPaste:(id)sender {
    PBItem *item = self.contextItem;
    if (!item) return;
    [self hideReturningFocus:NO];
    if (self.onPaste) self.onPaste(item, YES);
}

- (void)contextTogglePin:(id)sender {
    if (self.contextItem) [self.store togglePin:self.contextItem.itemID];
}

- (void)contextDelete:(id)sender {
    if (self.contextItem) [self.store deleteItem:self.contextItem.itemID];
}

#pragma mark - Teclado

- (void)installKeyMonitor {
    __weak typeof(self) weakSelf = self;
    self.keyMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown
                                                            handler:^NSEvent * _Nullable(NSEvent *event) {
        if (!weakSelf.visible || weakSelf.menuOpen) return event;
        return [weakSelf handleKeyEvent:event] ? nil : event;
    }];
}

- (BOOL)handleKeyEvent:(NSEvent *)event {
    NSEventModifierFlags flags = event.modifierFlags & NSEventModifierFlagDeviceIndependentFlagsMask;

    switch (event.keyCode) {
        case kVK_Escape:
            [self hideReturningFocus:YES];
            return YES;
        case kVK_DownArrow:
            [self moveSelectionBy:1];
            return YES;
        case kVK_UpArrow:
            [self moveSelectionBy:-1];
            return YES;
        case kVK_Return:
        case kVK_ANSI_KeypadEnter:
            [self pasteSelected];
            return YES;
        case kVK_Delete:
            if ((flags & NSEventModifierFlagCommand) && self.searchField.stringValue.length == 0) {
                [self deleteSelected];
                return YES;
            }
            break;
        default:
            break;
    }

    if (flags & NSEventModifierFlagCommand) {
        NSString *characters = event.charactersIgnoringModifiers;
        if (characters.length == 1) {
            NSInteger number = characters.integerValue;
            if (number >= 1 && number <= 9) {
                NSInteger index = number - 1;
                if (index < (NSInteger)self.filteredItems.count) {
                    [self.tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:index]
                               byExtendingSelection:NO];
                    [self pasteSelected];
                }
                return YES;
            }
            if ([characters.lowercaseString isEqualToString:@"p"]) {
                [self togglePinSelected];
                return YES;
            }
        }
    }

    return NO;
}

#pragma mark - Tabla

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView {
    return (NSInteger)self.filteredItems.count;
}

- (NSView *)tableView:(NSTableView *)tableView viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    if (row < 0 || row >= (NSInteger)self.filteredItems.count) return nil;
    PBItem *item = self.filteredItems[row];
    PBRowView *cell = (PBRowView *)[tableView makeViewWithIdentifier:@"PBRow" owner:self];
    if (!cell) cell = [[PBRowView alloc] initWithFrame:NSMakeRect(0, 0, NSWidth(tableView.bounds), 56)];
    [cell configureWithItem:item image:[self.store imageForItem:item]];
    [cell setRowSelected:(row == tableView.selectedRow)];
    return cell;
}

- (NSTableRowView *)tableView:(NSTableView *)tableView rowViewForRow:(NSInteger)row {
    return [PBTableRowView new];
}

- (void)tableViewSelectionDidChange:(NSNotification *)notification {
    [self updateSelectionColors];
}

#pragma mark - Búsqueda y menú contextual

- (void)controlTextDidChange:(NSNotification *)obj {
    if (!self.visible) return;
    [self refreshFilterKeepingSelection:NO];
}

- (void)menuWillOpen:(NSMenu *)menu {
    self.menuOpen = YES;
    NSInteger row = self.tableView.clickedRow >= 0 ? self.tableView.clickedRow : self.tableView.selectedRow;
    if (row < 0 || row >= (NSInteger)self.filteredItems.count) {
        self.contextItem = nil;
        for (NSMenuItem *item in menu.itemArray) item.enabled = NO;
        return;
    }
    for (NSMenuItem *item in menu.itemArray) item.enabled = YES;
    PBItem *item = self.filteredItems[row];
    self.contextItem = item;
    self.plainPasteItem.enabled = item.kind == PBItemKindText;
    self.pinItem.title = item.pinned ? @"Desfijar" : @"Fijar";
}

- (void)menuDidClose:(NSMenu *)menu {
    self.menuOpen = NO;
    self.contextItem = nil;
}

@end
