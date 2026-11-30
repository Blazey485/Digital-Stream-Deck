#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>
#import <ApplicationServices/ApplicationServices.h>
#import <CoreGraphics/CGWindow.h>
#import <unistd.h>
#import <QuartzCore/QuartzCore.h>

// Native MacSide control panel. The Python server and all project files live
// inside this app bundle under Resources/MacSide. User state lives in
// ~/Library/Application Support/MacSide/state so updates never erase it.

static NSString *const MacSideMacThemeDefaultsKey = @"MacSideTheme";
static NSString *const MacSidePhoneThemeDefaultsKey = @"MacSidePhoneTheme";
static NSString *const MacSideSafeNetworksKey = @"MacSideSafeNetworks";
static NSString *const MacSideAutoStartSafeWiFiKey = @"MacSideAutoStartSafeWiFi";
static NSString *const MacSideAutomationGrantedKey = @"MacSideAutomationGranted";
static NSString *const MacSideLocationGrantedKey = @"MacSideLocationGranted";
// Rows tagged with this identifier switch to a vertical layout at narrow widths.
static NSString *const MacSideWrappableRowIdentifier = @"MacSideWrappableRow";
static NSArray<NSString *> *MacSideThemeOrder;
static NSDictionary<NSString *, NSDictionary *> *MacSideThemes;
static NSMutableDictionary<NSString *, NSImage *> *MacSideSwatchCache;

// Buttons and pickers show a pointing hand on hover so it is obvious they are
// clickable, including the borderless theme cards.
@interface MacSideButton : NSButton
@end

@implementation MacSideButton
// Let the first click on an inactive window both activate it and press the
// control instead of being swallowed as a focus-only click.
- (BOOL)acceptsFirstMouse:(NSEvent *)event {
    (void)event;
    return YES;
}

- (void)resetCursorRects {
    [super resetCursorRects];
    if (self.isEnabled) {
        [self addCursorRect:self.bounds cursor:[NSCursor pointingHandCursor]];
    }
}

- (void)setEnabled:(BOOL)enabled {
    [super setEnabled:enabled];
    [self resetCursorRects];
}

// Button labels should always be white on the dark control backgrounds,
// regardless of accent tinting or the current appearance.
- (void)setTitle:(NSString *)title {
    [super setTitle:title ?: @""];
    [self refreshWhiteTitle];
}

- (void)setFont:(NSFont *)font {
    [super setFont:font];
    [self refreshWhiteTitle];
}

- (void)refreshWhiteTitle {
    NSString *title = [super title] ?: @"";
    NSFont *font = [super font] ?: [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
    NSAttributedString *attributed = [[NSAttributedString alloc] initWithString:title attributes:@{
        NSForegroundColorAttributeName: [NSColor whiteColor],
        NSFontAttributeName: font
    }];
    [super setAttributedTitle:attributed];
}
@end

@interface MacSidePopUpButton : NSPopUpButton
@end

@implementation MacSidePopUpButton
- (BOOL)acceptsFirstMouse:(NSEvent *)event {
    (void)event;
    return YES;
}

- (void)resetCursorRects {
    [super resetCursorRects];
    if (self.isEnabled) {
        [self addCursorRect:self.bounds cursor:[NSCursor pointingHandCursor]];
    }
}
@end

@interface MacSideAppDelegate : NSObject <NSApplicationDelegate, NSWindowDelegate, NSTableViewDataSource, NSTableViewDelegate>

@property (nonatomic, strong) NSWindow *window;
@property (nonatomic, strong) NSTabView *tabs;
@property (nonatomic) BOOL layoutIsNarrow;
@property (nonatomic) BOOL clampingWindowFrame;

@property (nonatomic, strong) NSTextField *headerStatus;
@property (nonatomic, strong) NSTextField *portField;
@property (nonatomic, strong) NSButton *startButton;
@property (nonatomic, strong) NSButton *stopButton;

@property (nonatomic, strong) NSTextField *serverStatus;
@property (nonatomic, strong) NSTextField *setupURLField;
@property (nonatomic, strong) NSTextField *tokenField;
@property (nonatomic, strong) NSButton *revealButton;
@property (nonatomic, strong) NSImageView *qrView;
@property (nonatomic, strong) NSTextView *logView;

@property (nonatomic, strong) NSTableView *deviceTable;
@property (nonatomic, strong) NSButton *approveDeviceButton;
@property (nonatomic, strong) NSButton *removeDeviceButton;
@property (nonatomic, strong) NSTextField *deviceStatus;
@property (nonatomic, strong) NSArray *devices;
@property (nonatomic, strong) NSDictionary *selectedDevice;

@property (nonatomic, strong) NSTextField *currentVersionLabel;
@property (nonatomic, strong) NSTextField *latestVersionLabel;
@property (nonatomic, strong) NSTextView *updateLogView;
@property (nonatomic, strong) NSTextView *permissionLogView;
@property (nonatomic, strong) NSStackView *permissionButtons;
@property (nonatomic, strong) NSArray<NSString *> *permissionFlowSteps;
@property (nonatomic) NSInteger permissionFlowIndex;
@property (nonatomic, strong) NSTimer *permissionWaitTimer;
@property (nonatomic, copy) NSString *permissionWaitKind;
@property (nonatomic) NSInteger permissionWaitCount;
@property (nonatomic, strong) NSTimer *permissionStatusTimer;
@property (nonatomic, strong) NSDictionary<NSString *, NSNumber *> *lastPermissionStates;
@property (nonatomic, strong) NSButton *installUpdateButton;
@property (nonatomic, strong) NSButton *autoUpdateButton;

@property (nonatomic, strong) NSTextView *guideTextView;
@property (nonatomic, strong) NSView *guideView;
@property (nonatomic, strong) NSTabViewItem *guideReturnTabItem;

@property (nonatomic, strong) NSView *noticeView;
@property (nonatomic, strong) NSTextField *noticeTitle;
@property (nonatomic, strong) NSTextField *noticeMessage;

@property (nonatomic, strong) NSStackView *topBar;
@property (nonatomic, strong) NSArray<NSButton *> *macThemeButtons;
@property (nonatomic, strong) NSArray<NSButton *> *phoneThemeButtons;
@property (nonatomic, strong) NSTextField *themeStatus;

@property (nonatomic, strong) NSTextField *currentSSIDLabel;
@property (nonatomic, strong) NSTextField *popoverSSIDLabel;
@property (nonatomic, strong) NSPopUpButton *safeNetworksPopup;
@property (nonatomic, strong) NSPopUpButton *popoverSafeNetworksPopup;
@property (nonatomic, strong) NSButton *autoStartSafeWiFiButton;
@property (nonatomic, strong) NSButton *popoverAutoStartSafeWiFiButton;
@property (nonatomic, strong) NSTextField *safeWiFiStatus;
@property (nonatomic, strong) NSTextField *popoverSafeWiFiStatus;
@property (nonatomic, strong) NSStackView *popoverWiFiBox;
@property (nonatomic, copy) NSString *currentSSID;
@property (nonatomic, copy) NSString *lastConnectionURL;
@property (nonatomic, copy) NSString *manualStopSSID;
@property (nonatomic, strong) NSTimer *wifiTimer;
@property (nonatomic) BOOL wifiRefreshInFlight;

@property (nonatomic, strong) NSStatusItem *statusItem;
@property (nonatomic, strong) NSPopover *popover;
@property (nonatomic, strong) NSViewController *popoverController;
@property (nonatomic, strong) NSView *popoverRootView;
@property (nonatomic, strong) NSTextField *popoverStatus;
@property (nonatomic, strong) NSTextField *popoverURLField;

@property (nonatomic, strong) NSButton *popoverStartButton;
@property (nonatomic, strong) NSButton *popoverStopButton;

@property (nonatomic, strong) id eventMonitor;
@property (nonatomic, strong) NSTask *serverTask;
@property (nonatomic, strong) NSPipe *serverPipe;
@property (nonatomic, assign) BOOL tokenVisible;
@property (nonatomic, assign) BOOL autoInstallAfterCheck;
@property (nonatomic, copy) NSString *currentHost;
@property (nonatomic, copy) NSString *currentPort;

@end

@implementation MacSideAppDelegate

+ (void)initialize {
    if (self != [MacSideAppDelegate class]) {
        return;
    }
    MacSideThemeOrder = @[
        @"standard", @"oled", @"contrast", @"ocean", @"sunset", @"forest"
    ];
    MacSideThemes = @{
        @"standard": @{
            @"label": @"Standard", @"dark": @YES,
            @"bg": @"#111820", @"surface": @"#151d27", @"control": @"#1d2835",
            @"accent": @"#6ee7b7", @"text": @"#e9f0f8", @"muted": @"#94a8bd",
            @"line": @"#3b5675"
        },
        @"oled": @{
            @"label": @"OLED", @"dark": @YES,
            @"bg": @"#000000", @"surface": @"#050505", @"control": @"#141414",
            @"accent": @"#66ffc2", @"text": @"#f2fff9", @"muted": @"#8aa398",
            @"line": @"#3a5148"
        },
        @"contrast": @{
            @"label": @"Contrast", @"dark": @YES,
            @"bg": @"#000000", @"surface": @"#050505", @"control": @"#1a1a00",
            @"accent": @"#ffff4d", @"text": @"#ffffff", @"muted": @"#e6e6e6",
            @"line": @"#777700"
        },
        @"ocean": @{
            @"label": @"Ocean", @"dark": @YES,
            @"bg": @"#07111c", @"surface": @"#0b1b2a", @"control": @"#12304a",
            @"accent": @"#55c9ff", @"text": @"#e7f6ff", @"muted": @"#8fb7d4",
            @"line": @"#2f5c82"
        },
        @"sunset": @{
            @"label": @"Sunset", @"dark": @YES,
            @"bg": @"#1a0d13", @"surface": @"#25121b", @"control": @"#43212f",
            @"accent": @"#ffa46b", @"text": @"#fff0e8", @"muted": @"#d9a9b2",
            @"line": @"#77485c"
        },
        @"forest": @{
            @"label": @"Forest", @"dark": @YES,
            @"bg": @"#08150f", @"surface": @"#0d1f16", @"control": @"#163523",
            @"accent": @"#8ee58f", @"text": @"#eaffea", @"muted": @"#9fcaab",
            @"line": @"#376849"
        }
    };
    MacSideSwatchCache = [NSMutableDictionary dictionary];
}

- (void)applyPendingAppUpdate {
    NSString *marker = [[self statePath] stringByAppendingPathComponent:@"update/app-update.json"];
    NSData *data = [NSData dataWithContentsOfFile:marker];
    if (!data) {
        return;
    }
    NSDictionary *info = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    NSString *newBundle = info[@"bundle"];
    if (!newBundle || ![[NSFileManager defaultManager] fileExistsAtPath:newBundle]) {
        return;
    }
    NSString *swap = [[self runtimePath] stringByAppendingPathComponent:@"scripts/app-swap.sh"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:swap]) {
        return;
    }
    [self runCommand:@"/bin/zsh" arguments:@[swap, [[NSBundle mainBundle] bundlePath], newBundle, [self statePath]]];
    exit(0);
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    (void)notification;
    [self applyPendingAppUpdate];
    [self buildMenu];
    [self installQuitShortcut];
    [self applyAppIcon];
    [self buildWindow];
    [self buildStatusBar];
    self.lastPermissionStates = @{};
    [self refreshPermissionCheckmarks];
    [self startPermissionStatusPolling];
    [self checkAutomationPermissionOnce];
    [self applyMacTheme];
    [self refreshConnectionInfo];
    [self reloadDevices];
    [self updateVersionLabel];
    [self updateButtons];
    [self startWiFiMonitor];

    if ([[NSUserDefaults standardUserDefaults] boolForKey:@"MacSideAutoUpdate"]) {
        [self performSelector:@selector(autoUpdate) withObject:nil afterDelay:1.5];
    }
}

- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
    (void)sender;
    // Do not let the Wi-Fi watcher restart the server while we are quitting.
    self.manualStopSSID = self.currentSSID;
    [self.wifiTimer invalidate];
    self.wifiTimer = nil;
    [self stopServer];
    return NSTerminateNow;
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    (void)notification;
    [self.wifiTimer invalidate];
    self.wifiTimer = nil;
    [self stopServer];
}

// MacSide is a menu bar app: closing the optional window must not quit it.
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    (void)sender;
    return NO;
}

- (void)buildMenu {
    NSMenu *mainMenu = [[NSMenu alloc] init];

    NSMenuItem *appItem = [[NSMenuItem alloc] initWithTitle:@"MacSide" action:nil keyEquivalent:@""];
    NSMenu *appMenu = [[NSMenu alloc] initWithTitle:@"MacSide"];
    NSMenuItem *about = [[NSMenuItem alloc] initWithTitle:@"About MacSide"
                                                   action:@selector(orderFrontStandardAboutPanel:)
                                            keyEquivalent:@""];
    about.target = NSApp;
    [appMenu addItem:about];
    [appMenu addItem:[NSMenuItem separatorItem]];
    NSMenuItem *hide = [[NSMenuItem alloc] initWithTitle:@"Hide MacSide"
                                                  action:@selector(hide:)
                                           keyEquivalent:@"h"];
    hide.target = NSApp;
    [appMenu addItem:hide];
    NSMenuItem *hideOthers = [[NSMenuItem alloc] initWithTitle:@"Hide Others"
                                                        action:@selector(hideOtherApplications:)
                                                 keyEquivalent:@"h"];
    hideOthers.keyEquivalentModifierMask = NSEventModifierFlagOption | NSEventModifierFlagCommand;
    hideOthers.target = NSApp;
    [appMenu addItem:hideOthers];
    NSMenuItem *showAll = [[NSMenuItem alloc] initWithTitle:@"Show All"
                                                     action:@selector(unhideAllApplications:)
                                              keyEquivalent:@""];
    showAll.target = NSApp;
    [appMenu addItem:showAll];
    [appMenu addItem:[NSMenuItem separatorItem]];
    NSMenuItem *quit = [[NSMenuItem alloc] initWithTitle:@"Quit MacSide"
                                                  action:@selector(terminate:)
                                           keyEquivalent:@"q"];
    quit.target = NSApp;
    [appMenu addItem:quit];
    appItem.submenu = appMenu;
    [mainMenu addItem:appItem];

    NSMenuItem *editItem = [[NSMenuItem alloc] initWithTitle:@"Edit" action:nil keyEquivalent:@""];
    NSMenu *editMenu = [[NSMenu alloc] initWithTitle:@"Edit"];
    [editMenu addItemWithTitle:@"Undo" action:@selector(undo:) keyEquivalent:@"z"];
    [editMenu addItemWithTitle:@"Redo" action:@selector(redo:) keyEquivalent:@"Z"];
    [editMenu addItem:[NSMenuItem separatorItem]];
    [editMenu addItemWithTitle:@"Cut" action:@selector(cut:) keyEquivalent:@"x"];
    [editMenu addItemWithTitle:@"Copy" action:@selector(copy:) keyEquivalent:@"c"];
    [editMenu addItemWithTitle:@"Paste" action:@selector(paste:) keyEquivalent:@"v"];
    [editMenu addItemWithTitle:@"Select All" action:@selector(selectAll:) keyEquivalent:@"a"];
    editItem.submenu = editMenu;
    [mainMenu addItem:editItem];

    NSMenuItem *permissionsItem = [[NSMenuItem alloc] initWithTitle:@"Permissions" action:nil keyEquivalent:@""];
    NSMenu *permissionsMenu = [[NSMenu alloc] initWithTitle:@"Permissions"];
    NSMenuItem *requestPermissions = [[NSMenuItem alloc] initWithTitle:@"Request all permissions"
                                                                action:@selector(requestAllPermissions)
                                                         keyEquivalent:@""];
    requestPermissions.target = self;
    [permissionsMenu addItem:requestPermissions];
    NSMenuItem *resetPermissions = [[NSMenuItem alloc] initWithTitle:@"Reset prompts & start over"
                                                              action:@selector(resetPermissionPrompts)
                                                       keyEquivalent:@""];
    resetPermissions.target = self;
    [permissionsMenu addItem:resetPermissions];
    NSMenuItem *openPrivacy = [[NSMenuItem alloc] initWithTitle:@"Open Privacy & Security settings"
                                                         action:@selector(openPrivacySettings)
                                                  keyEquivalent:@""];
    openPrivacy.target = self;
    [permissionsMenu addItem:openPrivacy];
    permissionsItem.submenu = permissionsMenu;
    [mainMenu addItem:permissionsItem];

    NSMenuItem *windowItem = [[NSMenuItem alloc] initWithTitle:@"Window" action:nil keyEquivalent:@""];
    NSMenu *windowMenu = [[NSMenu alloc] initWithTitle:@"Window"];
    [windowMenu addItemWithTitle:@"Minimize" action:@selector(performMiniaturize:) keyEquivalent:@"m"];
    [windowMenu addItemWithTitle:@"Zoom" action:@selector(performZoom:) keyEquivalent:@""];
    windowItem.submenu = windowMenu;
    [mainMenu addItem:windowItem];

    [NSApp setMainMenu:mainMenu];
    [NSApp setWindowsMenu:windowMenu];
}

- (void)resetPermissionPrompts {
    NSString *bundleId = [[NSBundle mainBundle] bundleIdentifier] ?: @"local.macside.app";
    for (NSString *service in @[@"ScreenCapture", @"Accessibility"]) {
        [self runCommand:@"/usr/bin/tccutil" arguments:@[@"reset", service, bundleId]];
    }
    [self setPermissionLog:[NSString stringWithFormat:
        @"Reset macOS prompts for %@. Starting the permission sequence again.\n", bundleId]];
    [self requestAllPermissions];
}

- (void)requestAllPermissions {
    [self setPermissionLog:@"Permission setup starts now. Approve each macOS prompt, then press Continue to move to the next one.\n"];
    self.permissionFlowSteps = @[@"screenRecording", @"accessibility", @"automation", @"bluetooth", @"location"];
    self.permissionFlowIndex = 0;
    [self showNextPermissionPrompt];
}

- (void)requestScreenRecordingPermission {
    [self beginPermissionFlowForKind:@"screenRecording"];
}

- (void)requestAccessibilityPermission {
    [self beginPermissionFlowForKind:@"accessibility"];
}

- (void)requestAutomationPermission {
    [self beginPermissionFlowForKind:@"automation"];
}

- (void)requestBluetoothPermission {
    [self beginPermissionFlowForKind:@"bluetooth"];
}

- (void)openLocationSettings {
    [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices"]];
}

- (void)beginPermissionFlowForKind:(NSString *)kind {
    self.permissionFlowSteps = @[kind];
    self.permissionFlowIndex = 0;
    [self showNextPermissionPrompt];
}

- (NSString *)permissionKindForTag:(NSInteger)tag {
    NSArray<NSString *> *kinds = @[@"screenRecording", @"accessibility", @"automation", @"bluetooth", @"location"];
    return (tag >= 0 && tag < (NSInteger)kinds.count) ? kinds[(NSUInteger)tag] : nil;
}

- (NSString *)permissionBaseTitleForKind:(NSString *)kind {
    if ([kind isEqualToString:@"screenRecording"]) return @"Screen Recording";
    if ([kind isEqualToString:@"accessibility"]) return @"Accessibility";
    if ([kind isEqualToString:@"automation"]) return @"Automation";
    if ([kind isEqualToString:@"bluetooth"]) return @"Bluetooth";
    if ([kind isEqualToString:@"location"]) return @"Location Services";
    return @"Permission";
}

- (NSString *)permissionTitleForKind:(NSString *)kind {
    if ([kind isEqualToString:@"screenRecording"]) return @"Screen Recording";
    if ([kind isEqualToString:@"accessibility"]) return @"Accessibility";
    if ([kind isEqualToString:@"automation"]) return @"Automation";
    if ([kind isEqualToString:@"bluetooth"]) return @"Bluetooth";
    if ([kind isEqualToString:@"location"]) return @"Location Services";
    return @"Permission";
}

- (NSString *)permissionMessageForKind:(NSString *)kind {
    if ([kind isEqualToString:@"screenRecording"])
        return @"Lets the Screenshot button capture your screen. macOS will show its own prompt when you press Continue.";
    if ([kind isEqualToString:@"accessibility"])
        return @"Needed for Lock, Brightness, Sleep, and keyboard shortcuts. macOS will show its own Accessibility prompt when you press Continue.";
    if ([kind isEqualToString:@"automation"])
        return @"Needed to control System Events. Approve the automation prompt, or enable MacSide in Privacy & Security > Automation.";
    if ([kind isEqualToString:@"bluetooth"])
        return @"Needed by the Bluetooth toggle helper (blueutil). No macOS prompt appears; install blueutil via Homebrew if missing.";
    if ([kind isEqualToString:@"location"])
        return @"Needed for Wi-Fi name detection on newer macOS versions. Enable MacSide in Privacy & Security > Location Services.";
    return @"Approve this permission for MacSide.";
}

- (NSString *)permissionSettingsURLForKind:(NSString *)kind {
    if ([kind isEqualToString:@"screenRecording"])
        return @"x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture";
    if ([kind isEqualToString:@"accessibility"])
        return @"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility";
    if ([kind isEqualToString:@"automation"])
        return @"x-apple.systempreferences:com.apple.preference.security?Privacy_Automation";
    if ([kind isEqualToString:@"bluetooth"])
        return @"x-apple.systempreferences:com.apple.preference.security?Privacy_Bluetooth";
    if ([kind isEqualToString:@"location"])
        return @"x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices";
    return @"x-apple.systempreferences:com.apple.preference.security";
}

- (void)showNextPermissionPrompt {
    if (!self.permissionFlowSteps.count || self.permissionFlowIndex >= (NSInteger)self.permissionFlowSteps.count) {
        self.permissionFlowSteps = nil;
        [self appendPermissionLog:@"Permission setup finished.\n"];
        [self refreshPermissionCheckmarks];
        return;
    }

    NSString *kind = self.permissionFlowSteps[(NSUInteger)self.permissionFlowIndex];
    NSString *name = [self permissionTitleForKind:kind];
    if ([self permissionGrantedForKind:kind]) {
        [self appendPermissionLog:[NSString stringWithFormat:@"%@ already granted.\n", name]];
        [self advancePermissionFlow];
        return;
    }

    NSString *title = [NSString stringWithFormat:@"%@ (%ld of %ld)",
        name, (long)(self.permissionFlowIndex + 1), (long)self.permissionFlowSteps.count];
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = title;
    alert.informativeText = [self permissionMessageForKind:kind];
    [alert addButtonWithTitle:@"Continue"];
    [alert addButtonWithTitle:@"Skip"];
    NSModalResponse response = [self runModalAlert:alert];
    if (response == NSAlertFirstButtonReturn) {
        [self appendPermissionLog:[NSString stringWithFormat:@"Requesting %@...\n", name]];
        [self triggerPermissionForKind:kind];
        [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:[self permissionSettingsURLForKind:kind]]];
        if ([kind isEqualToString:@"screenRecording"] ||
            [kind isEqualToString:@"accessibility"] ||
            [kind isEqualToString:@"automation"]) {
            [self waitForPermissionKind:kind];
            return;
        }
    } else {
        [self appendPermissionLog:[NSString stringWithFormat:@"Skipped %@.\n", name]];
    }
    [self advancePermissionFlow];
}

- (void)advancePermissionFlow {
    self.permissionFlowIndex += 1;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [weakSelf showNextPermissionPrompt];
    });
}

- (void)waitForPermissionKind:(NSString *)kind {
    [self.permissionWaitTimer invalidate];
    self.permissionWaitKind = kind;
    self.permissionWaitCount = 0;
    __weak typeof(self) weakSelf = self;
    self.permissionWaitTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                               repeats:YES
                                                                 block:^(NSTimer *timer) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) {
            [timer invalidate];
            return;
        }
        [strongSelf checkPermissionWait:timer];
    }];
}

- (void)checkPermissionWait:(NSTimer *)timer {
    NSString *kind = self.permissionWaitKind ?: @"";
    self.permissionWaitCount += 1;
    if ([self permissionGrantedForKind:kind]) {
        [timer invalidate];
        self.permissionWaitTimer = nil;
        [self appendPermissionLog:[NSString stringWithFormat:@"%@ granted.\n", [self permissionTitleForKind:kind]]];
        [self refreshPermissionCheckmarks];
        [self advancePermissionFlow];
        return;
    }
    if (self.permissionWaitCount < 15) {
        return;
    }

    [timer invalidate];
    self.permissionWaitTimer = nil;
    NSString *name = [self permissionTitleForKind:kind];
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = [NSString stringWithFormat:@"%@ not granted", name];
    alert.informativeText = [NSString stringWithFormat:
        @"macOS is still showing %@ as off. Enable it in Privacy & Security, then try again, or skip this permission.", name];
    [alert addButtonWithTitle:@"Try again"];
    [alert addButtonWithTitle:@"Skip"];
    NSModalResponse response = [self runModalAlert:alert];
    if (response == NSAlertFirstButtonReturn) {
        [self triggerPermissionForKind:kind];
        [self waitForPermissionKind:kind];
    } else {
        [self appendPermissionLog:[NSString stringWithFormat:@"Skipped %@.\n", name]];
        [self advancePermissionFlow];
    }
}

- (void)checkAutomationPermissionOnce {
    [self runCommandAsync:@"/usr/bin/osascript" arguments:@[@"-e", @"tell application \"System Events\" to get name of first application process"]
               completion:^(NSString *output, NSInteger status) {
        (void)output;
        [[NSUserDefaults standardUserDefaults] setBool:(status == 0) forKey:MacSideAutomationGrantedKey];
        dispatch_async(dispatch_get_main_queue(), ^{
            [self refreshPermissionCheckmarks];
        });
    }];
}

- (void)startPermissionStatusPolling {
    [self.permissionStatusTimer invalidate];
    __weak typeof(self) weakSelf = self;
    self.permissionStatusTimer = [NSTimer scheduledTimerWithTimeInterval:2.0
                                                                  repeats:YES
                                                                    block:^(NSTimer *timer) {
        (void)timer;
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf || !strongSelf.window.isVisible) {
            return;
        }
        [strongSelf refreshPermissionCheckmarks];
    }];
}

- (void)triggerPermissionForKind:(NSString *)kind {
    if ([kind isEqualToString:@"screenRecording"]) {
        CGRequestScreenCaptureAccess();
    } else if ([kind isEqualToString:@"accessibility"]) {
        NSDictionary *options = @{(__bridge id)kAXTrustedCheckOptionPrompt: @YES};
        AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)options);
    } else if ([kind isEqualToString:@"automation"]) {
        [self runCommandAsync:@"/usr/bin/osascript" arguments:@[@"-e", @"tell application \"System Events\" to get name of first application process"]
                   completion:^(NSString *output, NSInteger status) {
            (void)output;
            [[NSUserDefaults standardUserDefaults] setBool:(status == 0) forKey:MacSideAutomationGrantedKey];
        }];
    } else if ([kind isEqualToString:@"location"]) {
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:MacSideLocationGrantedKey];
    }
}

- (BOOL)permissionGrantedForKind:(NSString *)kind {
    if ([kind isEqualToString:@"screenRecording"]) {
        return CGPreflightScreenCaptureAccess();
    }
    if ([kind isEqualToString:@"accessibility"]) {
        return AXIsProcessTrustedWithOptions(NULL);
    }
    if ([kind isEqualToString:@"automation"]) {
        return [[NSUserDefaults standardUserDefaults] boolForKey:MacSideAutomationGrantedKey];
    }
    if ([kind isEqualToString:@"bluetooth"]) {
        for (NSString *path in @[@"/opt/homebrew/bin/blueutil", @"/usr/local/bin/blueutil"]) {
            if ([[NSFileManager defaultManager] isExecutableFileAtPath:path]) {
                NSTask *task = [[NSTask alloc] init];
                task.launchPath = path;
                task.arguments = @[@"--power"];
                task.standardOutput = [NSPipe pipe];
                task.standardError = [NSPipe pipe];
                @try { [task launch]; [task waitUntilExit]; } @catch (NSException *exception) { return NO; }
                return task.terminationStatus == 0;
            }
        }
        return NO;
    }
    if ([kind isEqualToString:@"location"]) {
        return [[NSUserDefaults standardUserDefaults] boolForKey:MacSideLocationGrantedKey];
    }
    return NO;
}

- (void)openPrivacySettings {
    NSArray<NSString *> *urls = @[
        @"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility",
        @"x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture",
        @"x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility"
    ];
    for (NSString *value in urls) {
        NSURL *url = [NSURL URLWithString:value];
        if (url && [[NSWorkspace sharedWorkspace] openURL:url]) {
            return;
        }
    }
    [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security"]];
}

- (void)applyAppIcon {
    NSString *resource = [[NSBundle mainBundle] resourcePath] ?: @"";
    NSArray *candidates = @[
        [resource stringByAppendingPathComponent:@"MacSide.icns"],
        [resource stringByAppendingPathComponent:@"MacSide/core/Logo.png"]
    ];
    for (NSString *path in candidates) {
        if (![[NSFileManager defaultManager] fileExistsAtPath:path]) {
            continue;
        }
        NSImage *image = [[NSImage alloc] initWithContentsOfFile:path];
        if (image) {
            [NSApp setApplicationIconImage:image];
            return;
        }
    }
}

#pragma mark - Menu bar

// LSUIElement apps do not always show a main menu, so keep ⌘Q working when the
// optional window is focused as well as from the menu bar popover.
- (void)installQuitShortcut {
    self.eventMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown
        handler:^NSEvent *(NSEvent *event) {
            BOOL command = (event.modifierFlags & NSEventModifierFlagCommand) != 0;
            NSString *key = [event charactersIgnoringModifiers];
            if (command && [key isEqualToString:@"q"]) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [NSApp terminate:nil];
                });
                return nil;
            }
            return event;
        }];
}

- (NSImage *)statusItemImage {
    NSString *resource = [[NSBundle mainBundle] resourcePath] ?: @"";
    NSArray *candidates = @[
        [resource stringByAppendingPathComponent:@"MacSide.icns"],
        [resource stringByAppendingPathComponent:@"MacSide/core/Logo.png"]
    ];
    for (NSString *path in candidates) {
        if (![[NSFileManager defaultManager] fileExistsAtPath:path]) {
            continue;
        }
        NSImage *image = [[NSImage alloc] initWithContentsOfFile:path];
        if (image) {
            // Keep the real MacSide colors. A template image flattens the
            // whole logo into a white square in the menu bar.
            image.size = NSMakeSize(20, 20);
            [image setTemplate:NO];
            return image;
        }
    }
    NSImage *fallback = [NSImage imageNamed:NSImageNameApplicationIcon];
    fallback.size = NSMakeSize(20, 20);
    [fallback setTemplate:NO];
    return fallback;
}

- (void)buildStatusBar {
    self.statusItem = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];
    NSStatusBarButton *button = self.statusItem.button;
    button.image = [self statusItemImage];
    button.toolTip = @"MacSide — click for controls";
    [button setAccessibilityLabel:@"MacSide"];
    [button setAccessibilityHelp:@"Show MacSide controls"];
    button.target = self;
    button.action = @selector(togglePopover:);

    NSViewController *controller = [[NSViewController alloc] init];
    controller.view = [self popoverView];
    self.popoverController = controller;

    self.popover = [[NSPopover alloc] init];
    self.popover.contentViewController = controller;
    self.popover.behavior = NSPopoverBehaviorTransient;
    self.popover.contentSize = NSMakeSize(320, 450);
}

- (void)togglePopover:(id)sender {
    (void)sender;
    if (self.popover.isShown) {
        [self.popover close];
        return;
    }
    [self refreshConnectionInfo];
    NSButton *button = self.statusItem.button;
    [self.popover showRelativeToRect:button.bounds ofView:button preferredEdge:NSRectEdgeMinY];
}

- (void)openControlCenter {
    [self.popover close];
    // An accessory app's windows do not reliably become key, so the first click
    // gets swallowed just to focus them. While the optional control center is
    // open, act like a normal app so every click reaches the control.
    //
    // Utilities such as notification/island overlays can sit above normal
    // windows and intercept both clicks and hover. Put the control center above
    // them while it is open so every control stays reachable.
    self.window.level = NSStatusWindowLevel + 5;
    [self refreshPermissionCheckmarks];
    [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
    [self.window makeKeyAndOrderFront:nil];
    [self.window makeKeyWindow];
    [NSApp activateIgnoringOtherApps:YES];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [NSApp activateIgnoringOtherApps:YES];
        [weakSelf.window makeKeyAndOrderFront:nil];
    });
}

- (void)windowWillClose:(NSNotification *)notification {
    (void)notification;
    // Back to a menu bar agent once the optional window is gone.
    self.window.level = NSNormalWindowLevel;
    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
}

- (void)quitApp {
    [NSApp terminate:nil];
}

- (void)quitAndReopen {
    NSString *appPath = [[NSBundle mainBundle] bundlePath];
    pid_t pid = getpid();
    NSString *quoted = [@"'" stringByAppendingString:[appPath stringByReplacingOccurrencesOfString:@"'" withString:@"'\\''"]];
    quoted = [quoted stringByAppendingString:@"'"];
    NSString *script = [NSString stringWithFormat:
        @"while kill -0 %d 2>/dev/null; do /bin/sleep 0.1; done; "
        @"/bin/sleep 0.2; /usr/bin/open %@ >/dev/null 2>&1",
        (int)pid, quoted];
    NSTask *relaunch = [[NSTask alloc] init];
    relaunch.launchPath = @"/bin/zsh";
    relaunch.arguments = @[@"-c", script];
    relaunch.environment = [[NSProcessInfo processInfo] environment];
    @try {
        [relaunch launch];
    } @catch (NSException *exception) {
        [self showAlert:@"Could not reopen" message:[exception reason] ?: @"Relaunch failed."];
        return;
    }
    [NSApp terminate:nil];
}

- (NSView *)popoverView {
    NSView *view = [[NSView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    [view.widthAnchor constraintEqualToConstant:320].active = YES;

    self.popoverRootView = view;

    NSTextField *title = [self label:@"MacSide" size:16 bold:YES];
    self.popoverStatus = [self label:@"Stopped" size:11 bold:NO];
    self.popoverStartButton = [self button:@"Start" action:@selector(startServer)];
    self.popoverStopButton = [self button:@"Stop" action:@selector(stopServer)];
    NSStackView *serverRow = [NSStackView stackViewWithViews:@[self.popoverStartButton, self.popoverStopButton]];
    serverRow.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    serverRow.distribution = NSStackViewDistributionFillEqually;
    serverRow.spacing = 8;

    NSTextField *wifiTitle = [self label:@"Safe Wi-Fi · auto-start" size:12 bold:YES];
    self.popoverSSIDLabel = [self label:@"Wi-Fi: none" size:11 bold:NO];
    self.popoverSafeNetworksPopup = [[MacSidePopUpButton alloc] init];
    self.popoverSafeNetworksPopup.translatesAutoresizingMaskIntoConstraints = NO;
    self.popoverSafeNetworksPopup.font = [NSFont systemFontOfSize:11];
    [self.popoverSafeNetworksPopup addItemsWithTitles:@[@"No networks marked safe"]];
    NSButton *markSafe = [self button:@"Mark current safe" action:@selector(markCurrentNetworkSafe)];
    NSButton *forgetSafe = [self button:@"Forget" action:@selector(removeSelectedSafeNetwork)];
    markSafe.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    forgetSafe.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    NSStackView *wifiButtons = [NSStackView stackViewWithViews:@[markSafe, forgetSafe]];
    wifiButtons.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    wifiButtons.distribution = NSStackViewDistributionFillEqually;
    wifiButtons.spacing = 6;
    self.popoverAutoStartSafeWiFiButton = [self button:@"Auto-start on safe Wi-Fi" action:@selector(toggleAutoStartSafeWiFi:)];
    self.popoverAutoStartSafeWiFiButton.buttonType = NSButtonTypeSwitch;
    self.popoverAutoStartSafeWiFiButton.font = [NSFont systemFontOfSize:11];
    self.popoverSafeWiFiStatus = [self label:@"" size:10 bold:NO];
    self.popoverSafeWiFiStatus.textColor = [NSColor secondaryLabelColor];
    NSStackView *wifi = [NSStackView stackViewWithViews:@[
        wifiTitle, self.popoverSSIDLabel, self.popoverSafeNetworksPopup,
        wifiButtons, self.popoverAutoStartSafeWiFiButton, self.popoverSafeWiFiStatus
    ]];
    wifi.translatesAutoresizingMaskIntoConstraints = NO;
    wifi.orientation = NSUserInterfaceLayoutOrientationVertical;
    wifi.spacing = 6;
    wifi.wantsLayer = YES;
    wifi.layer.backgroundColor = NSColor.clearColor.CGColor;
    self.popoverWiFiBox = wifi;

    self.popoverURLField = [self field:@""];
    self.popoverURLField.font = [NSFont systemFontOfSize:10];
    self.popoverURLField.cell.lineBreakMode = NSLineBreakByTruncatingMiddle;
    NSButton *copyURL = [self button:@"Copy URL" action:@selector(copySetupURL)];
    NSButton *openURL = [self button:@"Open" action:@selector(openPanel)];
    NSStackView *urlRow = [NSStackView stackViewWithViews:@[self.popoverURLField, copyURL, openURL]];
    urlRow.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    urlRow.alignment = NSLayoutAttributeCenterY;
    urlRow.spacing = 6;

    // Do not show a QR in the quick menu-bar popover; pairing stays an
    // intentional step in the control center. Approved devices remain logged
    // in and do not need to rescan every time the popover opens.
    NSButton *openWindow = [self button:@"Open control center" action:@selector(openControlCenter)];
    NSButton *quit = [self button:@"Quit MacSide" action:@selector(quitApp)];
    NSStackView *actions = [NSStackView stackViewWithViews:@[openWindow, quit]];
    actions.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    actions.distribution = NSStackViewDistributionFillEqually;
    actions.spacing = 8;

    NSStackView *stack = [NSStackView stackViewWithViews:@[title, self.popoverStatus, serverRow, wifi, urlRow, actions]];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.spacing = 10;
    [view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:view.topAnchor constant:14],
        [stack.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:14],
        [stack.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-14],
        [stack.bottomAnchor constraintEqualToAnchor:view.bottomAnchor constant:-14]
    ]];
    return view;
}

#pragma mark - Paths and process helpers

- (NSString *)runtimePath {
    NSString *resource = [[NSBundle mainBundle] resourcePath] ?: NSHomeDirectory();
    NSString *path = [resource stringByAppendingPathComponent:@"MacSide"];
    if ([[NSFileManager defaultManager] fileExistsAtPath:[path stringByAppendingPathComponent:@"core/server.py"]]) {
        return path;
    }
    // Convenience for running the .m file from a local build directory.
    NSString *source = [[NSBundle mainBundle] bundlePath];
    NSString *parent = [[source stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
    return parent;
}

- (NSString *)supportPath {
    NSString *base = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/MacSide"];
    [[NSFileManager defaultManager] createDirectoryAtPath:base
                              withIntermediateDirectories:YES
                                               attributes:@{NSFilePosixPermissions: @0700}
                                                    error:nil];
    [self chmodPath:base mode:0700];
    return base;
}

- (NSString *)statePath {
    NSString *path = [[self supportPath] stringByAppendingPathComponent:@"state"];
    NSFileManager *files = [NSFileManager defaultManager];
    [files createDirectoryAtPath:path
        withIntermediateDirectories:YES
                         attributes:@{NSFilePosixPermissions: @0700}
                              error:nil];
    [self chmodPath:path mode:0700];

    // First launch after upgrading from the folder-based starter: import the
    // old token and device approvals instead of forcing every phone to pair
    // again. Never overwrite state that already exists.
    BOOL hasToken = [files fileExistsAtPath:[path stringByAppendingPathComponent:@"token"]];
    BOOL hasDevices = [files fileExistsAtPath:[path stringByAppendingPathComponent:@"devices.json"]];
    if (!hasToken && !hasDevices) {
        NSString *bundleParent = [[[NSBundle mainBundle] bundlePath] stringByDeletingLastPathComponent];
        NSArray *candidates = @[
            [[self runtimePath] stringByAppendingPathComponent:@".state"],
            [bundleParent stringByAppendingPathComponent:@".state"],
            [[bundleParent stringByDeletingLastPathComponent] stringByAppendingPathComponent:@".state"]
        ];
        for (NSString *legacy in candidates) {
            if (![files fileExistsAtPath:[legacy stringByAppendingPathComponent:@"token"]]) {
                continue;
            }
            for (NSString *name in @[@"token", @"devices.json", @"layout.json", @"allow_terminal"]) {
                NSString *source = [legacy stringByAppendingPathComponent:name];
                NSString *destination = [path stringByAppendingPathComponent:name];
                if ([files fileExistsAtPath:source] && ![files fileExistsAtPath:destination]) {
                    [files copyItemAtPath:source toPath:destination error:nil];
                    [self chmodPath:destination mode:0600];
                }
            }
            break;
        }
    }
    return path;
}

- (void)chmodPath:(NSString *)path mode:(mode_t)mode {
    NSDictionary *attrs = @{NSFilePosixPermissions: @(mode)};
    [[NSFileManager defaultManager] setAttributes:attrs ofItemAtPath:path error:nil];
}

- (NSDictionary *)appEnvironment {
    NSMutableDictionary *env = [[[NSProcessInfo processInfo] environment] mutableCopy];
    env[@"MACSIDE_STATE_DIR"] = [self statePath];
    return env;
}

- (NSString *)trim:(NSString *)value {
    if (!value) {
        return @"";
    }
    return [value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (NSString *)runCommand:(NSString *)launchPath arguments:(NSArray<NSString *> *)arguments {
    return [self runCommand:launchPath arguments:arguments environment:[self appEnvironment]];
}

- (NSString *)runCommand:(NSString *)launchPath arguments:(NSArray<NSString *> *)arguments environment:(NSDictionary *)environment {
    NSTask *task = [[NSTask alloc] init];
    [task setLaunchPath:launchPath];
    [task setArguments:arguments];
    [task setEnvironment:environment];
    NSPipe *pipe = [NSPipe pipe];
    [task setStandardOutput:pipe];
    [task setStandardError:pipe];

    @try {
        [task launch];
    } @catch (NSException *exception) {
        return @"";
    }
    NSData *data = [[pipe fileHandleForReading] readDataToEndOfFile];
    [task waitUntilExit];
    return [self trim:[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @""];
}

- (void)runCommandAsync:(NSString *)launchPath
              arguments:(NSArray<NSString *> *)arguments
             completion:(void (^)(NSString *output, NSInteger status))completion {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSTask *task = [[NSTask alloc] init];
        [task setLaunchPath:launchPath];
        [task setArguments:arguments];
        [task setEnvironment:[self appEnvironment]];
        NSPipe *pipe = [NSPipe pipe];
        [task setStandardOutput:pipe];
        [task setStandardError:pipe];
        NSMutableData *output = [NSMutableData data];
        pipe.fileHandleForReading.readabilityHandler = ^(NSFileHandle *handle) {
            NSData *chunk = [handle availableData];
            if (chunk.length) {
                [output appendData:chunk];
            }
        };
        [task setTerminationHandler:^(NSTask *finished) {
            pipe.fileHandleForReading.readabilityHandler = nil;
            NSString *text = [[NSString alloc] initWithData:output encoding:NSUTF8StringEncoding] ?: @"";
            NSInteger status = [finished terminationStatus];
            dispatch_async(dispatch_get_main_queue(), ^{
                completion([self trim:text], status);
            });
        }];
        @try {
            [task launch];
        } @catch (NSException *exception) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion([NSString stringWithFormat:@"Could not run %@", launchPath], 1);
            });
        }
    });
}

#pragma mark - Safe Wi-Fi

- (NSString *)wifiScriptPath {
    return [[self runtimePath] stringByAppendingPathComponent:@"scripts/wifi-ssid.sh"];
}

- (NSArray<NSString *> *)safeNetworks {
    NSArray *saved = [[NSUserDefaults standardUserDefaults] stringArrayForKey:MacSideSafeNetworksKey] ?: @[];
    NSMutableArray *clean = [NSMutableArray array];
    for (NSString *name in saved) {
        NSString *trimmed = [self trim:name];
        if (trimmed.length && ![clean containsObject:trimmed]) {
            [clean addObject:trimmed];
        }
    }
    return clean;
}

- (void)saveSafeNetworks:(NSArray<NSString *> *)networks {
    [[NSUserDefaults standardUserDefaults] setObject:networks ?: @[] forKey:MacSideSafeNetworksKey];
}

- (BOOL)autoStartOnSafeWiFi {
    return [[NSUserDefaults standardUserDefaults] boolForKey:MacSideAutoStartSafeWiFiKey];
}

- (NSString *)safeWiFiSummary {
    if (!self.currentSSID.length) {
        return @"Not connected to Wi-Fi.";
    }
    BOOL safe = [[self safeNetworks] containsObject:self.currentSSID];
    if (!safe) {
        return [NSString stringWithFormat:@"%@ is not marked safe.", self.currentSSID];
    }
    if (![self autoStartOnSafeWiFi]) {
        return [NSString stringWithFormat:@"%@ is safe · auto-start is off.", self.currentSSID];
    }
    if ([self.currentSSID isEqualToString:self.manualStopSSID]) {
        return [NSString stringWithFormat:@"%@ is safe · you stopped it manually. Leave and rejoin to auto-start again.", self.currentSSID];
    }
    return [NSString stringWithFormat:@"%@ is safe · server auto-starts on this network.", self.currentSSID];
}

- (NSString *)selectedSafeNetwork:(NSPopUpButton *)popup {
    NSString *title = [self trim:popup.titleOfSelectedItem];
    return [[self safeNetworks] containsObject:title] ? title : nil;
}

- (void)refreshSafeNetworkUI {
    NSArray *safe = [self safeNetworks];
    NSMutableArray *options = [safe mutableCopy];
    if (self.currentSSID.length && ![options containsObject:self.currentSSID]) {
        [options insertObject:self.currentSSID atIndex:0];
    }
    if (!options.count) {
        [options addObject:@"No networks marked safe"];
    }
    for (NSPopUpButton *popup in @[self.safeNetworksPopup, self.popoverSafeNetworksPopup]) {
        if (!popup) {
            continue;
        }
        NSString *selected = [self trim:popup.titleOfSelectedItem];
        [popup removeAllItems];
        [popup addItemsWithTitles:options];
        if ([options containsObject:selected]) {
            [popup selectItemWithTitle:selected];
        } else if (self.currentSSID.length) {
            [popup selectItemWithTitle:self.currentSSID];
        }
    }
    NSString *summary = [self safeWiFiSummary];
    self.safeWiFiStatus.stringValue = summary;
    self.popoverSafeWiFiStatus.stringValue = summary;
    self.currentSSIDLabel.stringValue = self.currentSSID.length
        ? [NSString stringWithFormat:@"Current Wi-Fi: %@", self.currentSSID]
        : @"Current Wi-Fi: none";
    self.popoverSSIDLabel.stringValue = self.currentSSID.length
        ? [NSString stringWithFormat:@"Wi-Fi: %@", self.currentSSID]
        : @"Wi-Fi: none";
    NSControlStateValue state = [self autoStartOnSafeWiFi] ? NSControlStateValueOn : NSControlStateValueOff;
    self.autoStartSafeWiFiButton.state = state;
    self.popoverAutoStartSafeWiFiButton.state = state;
}

- (void)toggleAutoStartSafeWiFi:(NSButton *)sender {
    (void)sender;
    BOOL enabled = ![self autoStartOnSafeWiFi];
    [[NSUserDefaults standardUserDefaults] setBool:enabled forKey:MacSideAutoStartSafeWiFiKey];
    [self refreshSafeNetworkUI];
    if (enabled) {
        [self maybeAutoStartServer];
    }
}

- (void)markCurrentNetworkSafe {
    if (!self.currentSSID.length) {
        [self showAlert:@"No Wi-Fi network" message:@"Connect to a Wi-Fi network first, then mark it safe."];
        return;
    }
    NSMutableArray *safe = [[self safeNetworks] mutableCopy];
    if (![safe containsObject:self.currentSSID]) {
        [safe addObject:self.currentSSID];
        [self saveSafeNetworks:safe];
    }
    [self refreshSafeNetworkUI];
    // Select the network just added so the next Forget targets it.
    [self.safeNetworksPopup selectItemWithTitle:self.currentSSID];
    [self.popoverSafeNetworksPopup selectItemWithTitle:self.currentSSID];
    [self maybeAutoStartServer];
}

- (void)removeSelectedSafeNetwork {
    NSString *name = [self selectedSafeNetwork:self.safeNetworksPopup] ?: [self selectedSafeNetwork:self.popoverSafeNetworksPopup];
    if (!name) {
        return;
    }
    NSMutableArray *safe = [[self safeNetworks] mutableCopy];
    [safe removeObject:name];
    [self saveSafeNetworks:safe];
    self.manualStopSSID = nil;
    [self refreshSafeNetworkUI];
}

- (void)startWiFiMonitor {
    [self refreshWiFiState];
    __weak typeof(self) weakSelf = self;
    self.wifiTimer = [NSTimer scheduledTimerWithTimeInterval:10.0
                                                    repeats:YES
                                                      block:^(NSTimer *timer) {
        (void)timer;
        [weakSelf refreshWiFiState];
    }];
}

- (void)refreshWiFiState {
    NSString *script = [self wifiScriptPath];
    if (self.wifiRefreshInFlight || ![[NSFileManager defaultManager] fileExistsAtPath:script]) {
        return;
    }
    self.wifiRefreshInFlight = YES;
    __weak typeof(self) weakSelf = self;
    [self runCommandAsync:@"/bin/zsh" arguments:@[script] completion:^(NSString *output, NSInteger status) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) {
            return;
        }
        strongSelf.wifiRefreshInFlight = NO;
        if (status != 0) {
            return;
        }
        NSString *firstLine = [[output componentsSeparatedByString:@"\n"] firstObject] ?: @"";
        [strongSelf handleWiFiSSID:[strongSelf trim:firstLine]];
    }];
}

- (void)handleWiFiSSID:(NSString *)ssid {
    NSString *previous = self.currentSSID;
    self.currentSSID = ssid.length ? ssid : nil;
    if (![previous isEqualToString:self.currentSSID]) {
        // Leaving and rejoining a network re-arms auto-start after a manual stop.
        self.manualStopSSID = nil;
    }
    [self refreshSafeNetworkUI];
    [self maybeAutoStartServer];
}

- (void)maybeAutoStartServer {
    if (![self autoStartOnSafeWiFi] || self.serverTask || ![self validPort:[self currentPortValue]]) {
        return;
    }
    NSString *ssid = self.currentSSID;
    if (!ssid.length || ![[self safeNetworks] containsObject:ssid]) {
        return;
    }
    if ([ssid isEqualToString:self.manualStopSSID]) {
        return;
    }
    [self startServer];
}

#pragma mark - Token, URL, and QR

- (NSString *)tokenFromFile {
    NSString *path = [[self statePath] stringByAppendingPathComponent:@"token"];
    NSString *token = [self trim:[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil]];
    return token.length ? token : nil;
}

- (NSString *)token {
    NSString *token = [self tokenFromFile];
    if (token) {
        return token;
    }
    NSString *script = [[self runtimePath] stringByAppendingPathComponent:@"scripts/app-server.sh"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:script]) {
        return nil;
    }
    [self runCommand:@"/bin/zsh" arguments:@[script, @"--print-token"]];
    return [self tokenFromFile];
}

- (NSString *)lanIP {
    NSString *script = [[self runtimePath] stringByAppendingPathComponent:@"scripts/lan-ip.sh"];
    NSString *output = [self runCommand:@"/bin/zsh" arguments:@[script]];
    for (NSString *line in [output componentsSeparatedByString:@"\n"]) {
        NSString *clean = [self trim:line];
        if ([clean rangeOfString:@"."].location != NSNotFound &&
            [clean rangeOfString:@"No LAN IP"].location == NSNotFound) {
            return clean;
        }
    }
    return @"127.0.0.1";
}

- (NSString *)currentPortValue {
    NSString *port = [self trim:self.portField.stringValue];
    return port.length ? port : @"47829";
}

- (void)refreshConnectionInfo {
    NSString *token = [self token];
    if (!token) {
        [self updateServerStatus:@"Could not read or create the master token."];
        return;
    }
    NSString *host = [self lanIP];
    NSString *port = [self currentPortValue];
    self.currentHost = host;
    self.currentPort = port;
    NSString *url = [NSString stringWithFormat:@"http://%@:%@/#t=%@", host, port, token];
    BOOL connectionChanged = ![url isEqualToString:self.lastConnectionURL];
    if (connectionChanged) {
        self.setupURLField.stringValue = url;
        self.popoverURLField.stringValue = url;
        self.qrView.image = [self qrImageForString:url];
        self.lastConnectionURL = url;
    }
    [self updateTokenDisplay];

    NSString *running = self.serverTask ? @"Running" : @"Stopped";
    if ([host isEqualToString:@"127.0.0.1"]) {
        [self updateServerStatus:[NSString stringWithFormat:@"%@ · token ready · no LAN IP found, phone cannot connect", running]];
    } else {
        [self updateServerStatus:[NSString stringWithFormat:@"%@ · token ready · LAN %@:%@", running, host, port]];
    }
}

- (NSImage *)qrImageForString:(NSString *)value {
    NSData *data = [value dataUsingEncoding:NSUTF8StringEncoding];
    CIFilter *filter = [CIFilter filterWithName:@"CIQRCodeGenerator"];
    if (!filter || !data) {
        return nil;
    }
    [filter setValue:data forKey:@"inputMessage"];
    [filter setValue:@"M" forKey:@"inputCorrectionLevel"];
    CIImage *image = filter.outputImage;
    if (!image) {
        return nil;
    }
    CIImage *scaled = [image imageByApplyingTransform:CGAffineTransformMakeScale(8.0, 8.0)];
    NSCIImageRep *rep = [NSCIImageRep imageRepWithCIImage:scaled];
    NSImage *result = [[NSImage alloc] initWithSize:rep.size];
    [result addRepresentation:rep];
    return result;
}

- (void)updateTokenDisplay {
    NSString *token = [self token];
    if (!token) {
        self.tokenField.stringValue = @"Unavailable";
        return;
    }
    if (self.tokenVisible) {
        self.tokenField.stringValue = token;
        self.revealButton.title = @"Hide";
    } else {
        self.tokenField.stringValue = @"•••••••••••••••••••• (master token)";
        self.revealButton.title = @"Reveal";
    }
}

// Explicit confirmation step before a destructive token rotation.
- (void)requestTokenRotation {
    BOOL confirmed = [self confirm:@"Change QR code & master token?"
                           message:@"This creates a new master token and QR code. Every paired phone must scan the new QR code again. The server restarts if it is running."
                                ok:@"Change token"];
    if (confirmed) {
        [self rotateToken];
    }
}

- (void)rotateToken {
    NSString *script = [[self runtimePath] stringByAppendingPathComponent:@"scripts/app-server.sh"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:script]) {
        [self showAlert:@"Could not change token" message:@"The MacSide runtime is missing from this app bundle."];
        return;
    }

    NSString *oldToken = [self tokenFromFile];
    BOOL wasRunning = self.serverTask != nil;
    if (wasRunning) {
        // Rotation is not a manual stop, so do not suppress Wi-Fi auto-start.
        [self stopServer];
        self.manualStopSSID = nil;
    }

    // --new-token writes a fresh token; --print-token exits without starting a server.
    [self runCommand:@"/bin/zsh" arguments:@[script, @"--new-token", @"--print-token"]];
    NSString *newToken = [self tokenFromFile];
    if (!newToken.length || [newToken isEqualToString:oldToken]) {
        [self showAlert:@"Could not change token" message:@"The master token was not updated. Nothing was changed."];
        if (wasRunning) {
            [self performSelector:@selector(startServer) withObject:nil afterDelay:1.0];
        }
        return;
    }

    // Force a fresh setup URL and QR image even when host and port are unchanged.
    self.lastConnectionURL = @"";
    self.tokenVisible = NO;
    [self refreshConnectionInfo];
    [self appendTextView:self.logView string:@"Master token and QR code changed. Paired phones must scan the new QR code.\n"];
    if (wasRunning) {
        [self performSelector:@selector(startServer) withObject:nil afterDelay:1.0];
    }
}

#pragma mark - Server control

- (BOOL)validPort:(NSString *)port {
    NSInteger value = [port integerValue];
    return value >= 1 && value <= 65535 && [port rangeOfString:@"^[0-9]+$" options:NSRegularExpressionSearch].location != NSNotFound;
}

- (void)startServer {
    if (self.serverTask) {
        return;
    }
    NSString *port = [self currentPortValue];
    if (![self validPort:port]) {
        [self showAlert:@"Invalid port" message:@"Use a port number from 1 to 65535."];
        return;
    }
    NSString *script = [[self runtimePath] stringByAppendingPathComponent:@"scripts/app-server.sh"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:script]) {
        [self showAlert:@"Missing bundled files" message:@"The MacSide runtime is missing from this app bundle."];
        return;
    }
    [self token];

    NSTask *task = [[NSTask alloc] init];
    [task setLaunchPath:@"/bin/zsh"];
    [task setArguments:@[script, @"--port", port]];
    [task setEnvironment:[self appEnvironment]];
    NSPipe *pipe = [NSPipe pipe];
    [task setStandardOutput:pipe];
    [task setStandardError:pipe];

    __weak typeof(self) weakSelf = self;
    __block NSMutableString *taskOutput = [NSMutableString string];
    pipe.fileHandleForReading.readabilityHandler = ^(NSFileHandle *handle) {
        NSData *data = [handle availableData];
        if (!data.length) {
            return;
        }
        NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
        @synchronized(taskOutput) {
            [taskOutput appendString:text];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf appendTextView:weakSelf.logView string:text];
        });
    };
    [task setTerminationHandler:^(NSTask *finished) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            // A replacement server can already be running after a token rotation.
            // Ignore the stale notification so it does not clear the new task.
            if (strongSelf.serverTask && strongSelf.serverTask != finished) {
                return;
            }
            strongSelf.serverPipe.fileHandleForReading.readabilityHandler = nil;
            strongSelf.serverPipe = nil;
            strongSelf.serverTask = nil;
            [strongSelf appendTextView:strongSelf.logView string:@"\nMacSide server stopped.\n"];
            [strongSelf updateButtons];
            [strongSelf refreshConnectionInfo];

            NSString *output = nil;
            @synchronized(taskOutput) {
                output = [taskOutput copy];
            }
            BOOL portInUse = [output rangeOfString:@"already in use" options:NSCaseInsensitiveSearch].location != NSNotFound;
            if (portInUse) {
                NSString *message = [NSString stringWithFormat:
                    @"Port %@ is already in use. Stop the other server or use a different port.", port];
                [strongSelf appendTextView:strongSelf.logView string:[@"\n" stringByAppendingString:message]];
                [strongSelf updateServerStatus:message];
                [strongSelf showAlert:@"Port in use" message:message];
            }
        });
    }];

    @try {
        [task launch];
    } @catch (NSException *exception) {
        [self showAlert:@"Could not start MacSide" message:[exception reason] ?: @"Unknown error."];
        return;
    }
    self.serverTask = task;
    self.serverPipe = pipe;
    [self appendTextView:self.logView string:@"Starting MacSide server...\n"];
    [self.headerStatus setStringValue:@"Starting..."];
    [self updateButtons];
    [self performSelector:@selector(refreshConnectionInfo) withObject:nil afterDelay:1.0];
    [self performSelector:@selector(reloadDevices) withObject:nil afterDelay:1.5];
}

- (void)stopServer {
    if (!self.serverTask) {
        return;
    }
    // A manual stop wins over auto-start until the Wi-Fi network changes.
    self.manualStopSSID = self.currentSSID;
    self.serverPipe.fileHandleForReading.readabilityHandler = nil;
    NSTask *task = self.serverTask;
    self.serverTask = nil;
    self.serverPipe = nil;
    if (task.isRunning) {
        [task terminate];
    }
    [self.headerStatus setStringValue:@"Stopped"];
    [self updateButtons];
    [self refreshConnectionInfo];
}

- (void)updateButtons {
    BOOL running = self.serverTask != nil;
    self.startButton.enabled = !running;
    self.stopButton.enabled = running;
    self.popoverStartButton.enabled = !running;
    self.popoverStopButton.enabled = running;
}

#pragma mark - Devices

- (NSString *)maskedSecret:(NSString *)secret {
    if (secret.length < 8) {
        return secret ?: @"";
    }
    return [NSString stringWithFormat:@"%@...%@", [secret substringToIndex:4], [secret substringFromIndex:secret.length - 4]];
}

- (NSMutableDictionary *)readDevicesFile {
    NSString *path = [[self statePath] stringByAppendingPathComponent:@"devices.json"];
    NSData *data = [NSData dataWithContentsOfFile:path];
    NSMutableDictionary *result = [@{@"pending": [NSMutableDictionary dictionary],
                                     @"approved": [NSMutableDictionary dictionary]} mutableCopy];
    if (!data) {
        return result;
    }
    NSDictionary *loaded = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:nil];
    if (![loaded isKindOfClass:[NSDictionary class]]) {
        return result;
    }
    for (NSString *bucket in @[@"pending", @"approved"]) {
        NSDictionary *values = loaded[bucket];
        if ([values isKindOfClass:[NSDictionary class]]) {
            result[bucket] = [values mutableCopy];
        }
    }
    return result;
}

- (void)writeDevicesFile:(NSDictionary *)data {
    NSString *path = [[self statePath] stringByAppendingPathComponent:@"devices.json"];
    NSData *json = [NSJSONSerialization dataWithJSONObject:data
                                                   options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys
                                                     error:nil];
    [json writeToFile:path atomically:YES];
    [self chmodPath:path mode:0600];
}

- (void)reloadDevices {
    NSDictionary *data = [self readDevicesFile];
    NSMutableArray *rows = [NSMutableArray array];
    for (NSString *bucket in @[@"approved", @"pending"]) {
        NSDictionary *entries = data[bucket];
        for (NSString *secret in entries) {
            NSDictionary *entry = entries[secret];
            NSString *name = entry[@"name"] ?: @"Unnamed device";
            NSInteger at = [entry[@"at"] integerValue];
            [rows addObject:@{
                @"secret": secret,
                @"masked": [self maskedSecret:secret],
                @"name": name,
                @"at": @(at),
                @"status": [bucket isEqualToString:@"approved"] ? @"Trusted" : @"Pending"
            }];
        }
    }
    self.devices = [rows sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        NSString *sa = a[@"status"];
        NSString *sb = b[@"status"];
        if (![sa isEqualToString:sb]) {
            return [sa isEqualToString:@"Trusted"] ? NSOrderedAscending : NSOrderedDescending;
        }
        return [a[@"name"] compare:b[@"name"] options:NSCaseInsensitiveSearch];
    }];
    [self.deviceTable reloadData];
    self.selectedDevice = nil;
    [self updateDeviceButtons];
}

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView {
    (void)tableView;
    return (NSInteger)self.devices.count;
}

- (id)tableView:(NSTableView *)tableView objectValueForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    (void)tableView;
    if (row < 0 || row >= (NSInteger)self.devices.count) {
        return @"";
    }
    NSDictionary *item = self.devices[(NSUInteger)row];
    NSString *key = tableColumn.identifier;
    if ([key isEqualToString:@"status"]) {
        return item[@"status"];
    }
    if ([key isEqualToString:@"name"]) {
        return item[@"name"];
    }
    if ([key isEqualToString:@"device"]) {
        return item[@"masked"];
    }
    if ([key isEqualToString:@"added"]) {
        NSInteger stamp = [item[@"at"] integerValue];
        if (stamp <= 0) {
            return @"-";
        }
        NSDate *date = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)stamp];
        NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
        formatter.dateStyle = NSDateFormatterMediumStyle;
        formatter.timeStyle = NSDateFormatterShortStyle;
        return [formatter stringFromDate:date];
    }
    return @"";
}

- (void)tableViewSelectionDidChange:(NSNotification *)notification {
    if (notification.object != self.deviceTable) {
        return;
    }
    NSInteger row = self.deviceTable.selectedRow;
    self.selectedDevice = (row >= 0 && row < (NSInteger)self.devices.count) ? self.devices[(NSUInteger)row] : nil;
    [self updateDeviceButtons];
}

- (void)updateDeviceButtons {
    BOOL hasDevice = self.selectedDevice != nil;
    self.removeDeviceButton.enabled = hasDevice;
    BOOL pending = hasDevice && [self.selectedDevice[@"status"] isEqualToString:@"Pending"];
    self.approveDeviceButton.enabled = pending;
    self.approveDeviceButton.title = @"Approve device";
}

- (void)apiPost:(NSString *)path body:(NSDictionary *)body completion:(void (^)(NSDictionary *json))completion {
    NSString *token = [self token];
    NSString *host = self.currentHost ?: [self lanIP];
    NSString *port = self.currentPort ?: [self currentPortValue];
    NSString *urlString = [NSString stringWithFormat:@"http://%@:%@%@", host, port, path];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urlString]];
    request.HTTPMethod = @"POST";
    [request setValue:[NSString stringWithFormat:@"Bearer %@", token ?: @""] forHTTPHeaderField:@"Authorization"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    request.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            NSMutableDictionary *result = [NSMutableDictionary dictionary];
            if (error) {
                result[@"ok"] = @NO;
                result[@"message"] = error.localizedDescription ?: @"Network error.";
            } else {
                NSInteger status = [(NSHTTPURLResponse *)response statusCode];
                NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data ?: [NSData data] options:0 error:nil];
                if (status >= 200 && status < 300 && [json isKindOfClass:[NSDictionary class]]) {
                    result[@"ok"] = @YES;
                    result[@"message"] = json[@"message"] ?: @"Done.";
                } else {
                    result[@"ok"] = @NO;
                    result[@"message"] = json[@"message"] ?: [NSString stringWithFormat:@"Server returned %ld.", (long)status];
                }
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(result);
            });
        }];
    [task resume];
}

- (void)approveSelectedDevice {
    if (!self.selectedDevice) {
        return;
    }
    NSString *secret = self.selectedDevice[@"secret"];
    if (self.serverTask) {
        [self apiPost:@"/pair/approve" body:@{@"secret": secret, @"name": self.selectedDevice[@"name"]}
           completion:^(NSDictionary *json) {
               [self updateDeviceStatus:[json[@"ok"] boolValue] ? @"Device approved." : (json[@"message"] ?: @"Could not approve device.")];
               [self reloadDevices];
           }];
        return;
    }
    NSMutableDictionary *data = [self readDevicesFile];
    NSMutableDictionary *pending = data[@"pending"];
    NSMutableDictionary *approved = data[@"approved"];
    NSDictionary *entry = pending[secret];
    if (entry) {
        approved[secret] = entry;
        [pending removeObjectForKey:secret];
        [self writeDevicesFile:data];
        [self updateDeviceStatus:@"Device approved."];
        [self reloadDevices];
    } else {
        [self updateDeviceStatus:@"Pending request no longer exists."];
    }
}

- (void)removeSelectedDevice {
    if (!self.selectedDevice) {
        return;
    }
    BOOL pending = [self.selectedDevice[@"status"] isEqualToString:@"Pending"];
    NSString *message = pending
        ? @"Deny this device's pending access request?"
        : @"Remove this device's access? It will need to pair again.";
    if (![self confirm:@"Remove device" message:message ok:@"Remove"]) {
        return;
    }
    NSString *secret = self.selectedDevice[@"secret"];
    NSString *path = pending ? @"/pair/deny" : @"/pair/revoke";

    if (self.serverTask) {
        [self apiPost:path body:@{@"secret": secret}
           completion:^(NSDictionary *json) {
               [self updateDeviceStatus:[json[@"ok"] boolValue] ? @"Device access removed." : (json[@"message"] ?: @"Could not remove device.")];
               [self reloadDevices];
           }];
        return;
    }
    NSMutableDictionary *data = [self readDevicesFile];
    NSMutableDictionary *bucket = data[pending ? @"pending" : @"approved"];
    if (bucket[secret]) {
        [bucket removeObjectForKey:secret];
        [self writeDevicesFile:data];
        [self updateDeviceStatus:@"Device access removed."];
        [self reloadDevices];
    } else {
        [self updateDeviceStatus:@"Device no longer exists."];
    }
}

#pragma mark - Updates and helpers

- (void)updateVersionLabel {
    NSString *version = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"?";
    self.currentVersionLabel.stringValue = [NSString stringWithFormat:@"Installed version: %@", version];
}

- (NSDictionary *)jsonFromOutput:(NSString *)output {
    NSData *data = [output dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data ?: [NSData data] options:0 error:nil];
    return [json isKindOfClass:[NSDictionary class]] ? json : @{};
}

- (void)autoUpdate {
    [self runUpdateCheckWithAutoInstall:YES];
}

- (void)checkForUpdates {
    [self runUpdateCheckWithAutoInstall:NO];
}

- (void)runUpdateCheckWithAutoInstall:(BOOL)autoInstall {
    self.autoInstallAfterCheck = autoInstall;
    [self setUpdateLog:@"Checking GitHub for updates...\n"];
    NSString *script = [[self runtimePath] stringByAppendingPathComponent:@"scripts/app-update.sh"];
    [self runCommandAsync:@"/bin/zsh" arguments:@[script, @"check"]
               completion:^(NSString *output, NSInteger status) {
                   (void)status;
                   NSDictionary *json = [self jsonFromOutput:output];
                   BOOL ok = [json[@"ok"] boolValue];
                   BOOL available = [json[@"available"] boolValue];
                   NSString *message = json[@"message"] ?: @"Update check failed.";
                   [self appendUpdateLog:[NSString stringWithFormat:@"%@\n", message]];
                   if (json[@"latest"]) {
                       self.latestVersionLabel.stringValue = [NSString stringWithFormat:@"Latest version: %@", json[@"latest"]];
                   }
                   if (ok && available && self.autoInstallAfterCheck) {
                       [self installUpdateWithConfirmation:NO];
                   } else {
                       self.installUpdateButton.enabled = ok && available;
                   }
               }];
}

- (void)installUpdateButtonPressed {
    [self installUpdateWithConfirmation:YES];
}

- (void)installUpdateWithConfirmation:(BOOL)confirm {
    if (confirm && ![self confirm:@"Install update" message:@"Download and install the newest MacSide app and runtime? Your devices and tokens stay on this Mac." ok:@"Install"]) {
        return;
    }
    BOOL wasRunning = self.serverTask != nil;
    [self setUpdateLog:@"Downloading and installing update...\n"];
    NSString *script = [[self runtimePath] stringByAppendingPathComponent:@"scripts/app-update.sh"];
    [self runCommandAsync:@"/bin/zsh" arguments:@[script, @"install"]
               completion:^(NSString *output, NSInteger status) {
                   (void)status;
                   NSDictionary *json = [self jsonFromOutput:output];
                   BOOL ok = [json[@"ok"] boolValue];
                   NSString *message = json[@"message"] ?: @"Update failed.";
                   [self appendUpdateLog:[NSString stringWithFormat:@"%@\n", message]];
                   if (!ok) {
                       return;
                   }
                   if (json[@"version"]) {
                       self.currentVersionLabel.stringValue = [NSString stringWithFormat:@"Installed version: %@", json[@"version"]];
                   }
                   self.installUpdateButton.enabled = NO;
                   if (wasRunning) {
                       [self stopServer];
                       [self performSelector:@selector(startServer) withObject:nil afterDelay:1.0];
                   }
                   [self showAlert:@"Update installed" message:@"MacSide files were updated. The server was restarted if it was running; the app shell finishes updating on the next launch."];
               }];
}

- (void)toggleAutoUpdate {
    BOOL enabled = self.autoUpdateButton.state == NSControlStateValueOn;
    [[NSUserDefaults standardUserDefaults] setBool:enabled forKey:@"MacSideAutoUpdate"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    if (enabled) {
        [self autoUpdate];
    }
}

- (NSString *)shellQuote:(NSString *)value {
    NSString *escaped = [value stringByReplacingOccurrencesOfString:@"'" withString:@"'\\''"];
    return [NSString stringWithFormat:@"'%@'", escaped];
}

- (NSString *)loginShellCommandPrefix {
    NSString *path = [[[NSProcessInfo processInfo] environment] objectForKey:@"PATH"] ?: @"";
    NSString *brewPaths = @"/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/local/sbin:/usr/bin:/bin:/usr/sbin:/sbin";
    return [NSString stringWithFormat:@"export PATH=%@:%@;", brewPaths, path];
}

- (NSString *)helperCommandPrefix {
    return [NSString stringWithFormat:@"export PATH=/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/local/sbin:/usr/bin:/bin:/usr/sbin:/sbin;"];
}

// The Helpers tab only exposes two actions: install and uninstall addons.
// Their progress and results stay inside the window as a notice card.
- (void)installAddons {
    [self showInAppNoticeTitle:@"Installing addons…"
                       message:@"Homebrew is checking the bundled Brewfile."];
    NSString *script = [[self runtimePath] stringByAppendingPathComponent:@"scripts/install-helpers.sh"];
    NSString *command = [NSString stringWithFormat:@"%@ /bin/zsh %@ 2>&1",
        [self helperCommandPrefix], [self shellQuote:script]];
    [self runCommandAsync:@"/bin/zsh" arguments:@[@"-c", command]
               completion:^(NSString *output, NSInteger status) {
                    (void)output;
                    [self showInAppNoticeTitle:status == 0 ? @"Addons installed" : @"Addon install failed"
                                       message:status == 0
                                           ? @"The optional addons are ready."
                                           : @"Homebrew or the bundled Brewfile could not be used."];
                }];
}

- (void)uninstallAddons {
    [self showInAppNoticeTitle:@"Uninstalling addons…"
                       message:@"Removing MacSide's optional Homebrew packages."];
    NSString *command = [NSString stringWithFormat:
        @"%@ if ! command -v brew >/dev/null 2>&1; then "
        @"echo 'Homebrew is not installed.'; exit 1; fi; "
        @"for pkg in blueutil switchaudio-osx qrencode; do "
        @"if brew list --formula \"$pkg\" >/dev/null 2>&1; then "
        @"brew uninstall --ignore-dependencies \"$pkg\" || exit 1; "
        @"fi; done; echo 'MacSide addons uninstalled.'",
        [self helperCommandPrefix]];
    [self runCommandAsync:@"/bin/zsh" arguments:@[@"-c", command]
               completion:^(NSString *output, NSInteger status) {
                    (void)output;
                    [self showInAppNoticeTitle:status == 0 ? @"Addons uninstalled" : @"Addon uninstall failed"
                                       message:status == 0
                                           ? @"The optional addons were removed."
                                           : @"Homebrew could not remove the addons."];
                }];
}




#pragma mark - UI helpers

- (NSTextField *)label:(NSString *)text size:(CGFloat)size bold:(BOOL)bold {
    NSTextField *label = [[NSTextField alloc] init];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.stringValue = text;
    label.bordered = NO;
    label.drawsBackground = NO;
    label.editable = NO;
    label.selectable = YES;
    label.lineBreakMode = NSLineBreakByWordWrapping;
    // Keep long explanations wrapping inside the 500 px control center.
    label.preferredMaxLayoutWidth = 380;
    label.font = [NSFont systemFontOfSize:size weight:bold ? NSFontWeightSemibold : NSFontWeightRegular];
    return label;
}

- (NSTextField *)field:(NSString *)text {
    NSTextField *field = [[NSTextField alloc] init];
    field.translatesAutoresizingMaskIntoConstraints = NO;
    field.stringValue = text;
    field.editable = NO;
    field.selectable = YES;
    field.font = [NSFont systemFontOfSize:13];
    return field;
}

- (NSButton *)button:(NSString *)title action:(SEL)action {
    NSButton *button = [[MacSideButton alloc] init];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.title = title;
    button.bezelStyle = NSBezelStyleRounded;
    button.target = self;
    button.action = action;
    button.font = [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
    return button;
}

// Destructive actions use a red push button so they stand out from normal controls.
- (NSButton *)redButton:(NSString *)title action:(SEL)action {
    NSButton *button = [self button:title action:action];
    if (@available(macOS 11.0, *)) {
        button.bezelColor = [NSColor systemRedColor];
    }
    return button;
}

// In-app notice card. It replaces system popups for helper results so nothing
// appears outside the control center window.
- (void)ensureInAppNotice {
    if (self.noticeView || !self.window) {
        return;
    }
    NSView *card = [[NSView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.wantsLayer = YES;
    card.layer.cornerRadius = 10;
    card.layer.borderWidth = 1;

    NSTextField *title = [self label:@"" size:14 bold:YES];
    NSTextField *message = [self label:@"" size:12 bold:NO];
    message.preferredMaxLayoutWidth = 340;
    NSButton *ok = [self button:@"OK" action:@selector(dismissInAppNotice)];
    [ok setKeyEquivalent:@"\r"];

    [card addSubview:title];
    [card addSubview:message];
    [card addSubview:ok];
    [NSLayoutConstraint activateConstraints:@[
        [title.topAnchor constraintEqualToAnchor:card.topAnchor constant:14],
        [title.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [title.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16],
        [message.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:6],
        [message.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [message.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16],
        [ok.topAnchor constraintEqualToAnchor:message.bottomAnchor constant:12],
        [ok.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16],
        [ok.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-14],
        [ok.widthAnchor constraintEqualToConstant:64]
    ]];

    NSView *content = self.window.contentView;
    [content addSubview:card];
    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:content.centerXAnchor],
        [card.widthAnchor constraintLessThanOrEqualToAnchor:content.widthAnchor constant:-40],
        [card.widthAnchor constraintGreaterThanOrEqualToConstant:280],
        [card.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-64]
    ]];
    card.hidden = YES;

    self.noticeView = card;
    self.noticeTitle = title;
    self.noticeMessage = message;
    NSDictionary *palette = MacSideThemes[[self savedMacTheme]] ?: MacSideThemes[@"standard"];
    [self applyNoticeTheme:palette];
}

- (void)applyNoticeTheme:(NSDictionary *)palette {
    if (!self.noticeView) {
        return;
    }
    self.noticeView.layer.backgroundColor = [self themeCGColor:@"control" palette:palette];
    self.noticeView.layer.borderColor = [self themeCGColor:@"line" palette:palette];
    self.noticeTitle.textColor = [self themeColor:@"text" palette:palette];
    self.noticeMessage.textColor = [self themeColor:@"muted" palette:palette];
}

- (void)showInAppNoticeTitle:(NSString *)title message:(NSString *)message {
    [self ensureInAppNotice];
    if (!self.noticeView) {
        return;
    }
    self.noticeTitle.stringValue = title ?: @"";
    self.noticeMessage.stringValue = message ?: @"";
    // Bring the card in front of tab content and the guide overlay.
    [self.noticeView.superview addSubview:self.noticeView];
    self.noticeView.hidden = NO;
}

- (void)dismissInAppNotice {
    self.noticeView.hidden = YES;
}

- (NSTextView *)textView:(NSString *)text editable:(BOOL)editable {
    NSTextView *view = [[NSTextView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    view.editable = editable;
    view.selectable = YES;
    view.font = [NSFont monospacedSystemFontOfSize:12 weight:NSFontWeightRegular];
    view.string = text ?: @"";
    // Long command lines must wrap instead of forcing the window wider.
    view.textContainer.widthTracksTextView = YES;
    return view;
}

- (NSScrollView *)scrollForTextView:(NSTextView *)textView {
    NSScrollView *scroll = [[NSScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.hasVerticalScroller = YES;
    scroll.hasHorizontalScroller = NO;
    scroll.horizontalScrollElasticity = NSScrollElasticityNone;
    scroll.borderType = NSBezelBorder;
    scroll.documentView = textView;
    return scroll;
}

// Horizontal rows collapse into a vertical list when the window is narrow.
- (void)markWrappableRow:(NSStackView *)stack {
    stack.identifier = MacSideWrappableRowIdentifier;
}

// Wrapping labels must not impose their unwrapped width on the tab.
- (void)constrainLabelsToContentWidth:(NSView *)view content:(NSView *)content {
    for (NSView *child in view.subviews) {
        if ([child isKindOfClass:[NSTextField class]]) {
            [child.widthAnchor constraintLessThanOrEqualToAnchor:content.widthAnchor constant:-32].active = YES;
        }
        [self constrainLabelsToContentWidth:child content:content];
    }
}

// Tab content scrolls instead of compressing labels when the window is short.
- (NSScrollView *)scrollableTabView:(NSView *)content {
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [self constrainLabelsToContentWidth:content content:content];
    NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, 460, 360)];
    scroll.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    scroll.hasVerticalScroller = YES;
    scroll.drawsBackground = NO;
    scroll.documentView = content;
    [content.widthAnchor constraintEqualToAnchor:scroll.widthAnchor].active = YES;
    [content.heightAnchor constraintGreaterThanOrEqualToAnchor:scroll.heightAnchor].active = YES;
    return scroll;
}

- (void)appendTextView:(NSTextView *)view string:(NSString *)string {
    if (!view || !string) {
        return;
    }
    [[view textStorage] appendAttributedString:[[NSAttributedString alloc] initWithString:string]];
    [view scrollToEndOfDocument:nil];
}

- (void)setTextView:(NSTextView *)view string:(NSString *)string {
    if (!view) {
        return;
    }
    view.string = string ?: @"";
    [view scrollToEndOfDocument:nil];
}

- (void)setPermissionLog:(NSString *)string {
    [self setTextView:self.permissionLogView string:string];
}

- (void)appendPermissionLog:(NSString *)string {
    [self appendTextView:self.permissionLogView string:string];
}

- (void)refreshPermissionCheckmarks {
    NSMutableDictionary<NSString *, NSNumber *> *states = [NSMutableDictionary dictionary];
    NSMutableArray<NSString *> *changes = [NSMutableArray array];

    for (NSView *child in self.permissionButtons.arrangedSubviews) {
        if (![child isKindOfClass:[NSButton class]]) {
            continue;
        }
        NSButton *button = (NSButton *)child;
        NSString *kind = [self permissionKindForTag:button.tag];
        if (!kind.length) {
            continue;
        }
        BOOL granted = [self permissionGrantedForKind:kind];
        states[kind] = @(granted);
        button.title = [NSString stringWithFormat:@"%@ %@",
            [self permissionBaseTitleForKind:kind], granted ? @"✅" : @"❌"];
        NSNumber *previous = self.lastPermissionStates[kind];
        if (!previous || previous.boolValue != granted) {
            [changes addObject:[NSString stringWithFormat:@"%@: %@\n",
                [self permissionBaseTitleForKind:kind], granted ? @"granted ✅" : @"not granted ❌"]];
        }
    }

    self.lastPermissionStates = states;
    if (changes.count) {
        [self appendPermissionLog:[changes componentsJoinedByString:@""]];
    }
}

- (void)setUpdateLog:(NSString *)string {
    [self setTextView:self.updateLogView string:string];
}

- (void)appendUpdateLog:(NSString *)string {
    [self appendTextView:self.updateLogView string:string];
}

- (void)updateServerStatus:(NSString *)string {
    self.serverStatus.stringValue = string;
    self.headerStatus.stringValue = string;
    self.popoverStatus.stringValue = string;
}

- (void)updateDeviceStatus:(NSString *)string {
    self.deviceStatus.stringValue = string;
}

- (BOOL)confirm:(NSString *)title message:(NSString *)message ok:(NSString *)ok {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = title;
    alert.informativeText = message;
    [alert addButtonWithTitle:ok];
    [alert addButtonWithTitle:@"Cancel"];
    return [self runModalAlert:alert] == NSAlertFirstButtonReturn;
}

- (NSModalResponse)runModalAlert:(NSAlert *)alert {
    // Let NSAlert run its own modal lifecycle so OK/Cancel reliably stop modal.
    // Keep it above the control center; do not manually reorder/orderBack it.
    NSWindow *alertWindow = alert.window;
    alertWindow.level = NSStatusWindowLevel + 6;
    alertWindow.collectionBehavior = NSWindowCollectionBehaviorMoveToActiveSpace;
    [NSApp activateIgnoringOtherApps:YES];
    [alertWindow makeKeyAndOrderFront:nil];
    return [alert runModal];
}

- (void)showAlert:(NSString *)title message:(NSString *)message {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = title;
    alert.informativeText = message;
    [alert addButtonWithTitle:@"OK"];
    [self runModalAlert:alert];
}

#pragma mark - Guide

- (NSAttributedString *)guideAttributedString {
    NSMutableAttributedString *text = [[NSMutableAttributedString alloc] init];
    NSDictionary *titleStyle = @{
        NSFontAttributeName: [NSFont systemFontOfSize:20 weight:NSFontWeightBold],
        NSForegroundColorAttributeName: [NSColor labelColor]
    };
    NSDictionary *headingStyle = @{
        NSFontAttributeName: [NSFont systemFontOfSize:14 weight:NSFontWeightSemibold],
        NSForegroundColorAttributeName: [NSColor labelColor]
    };
    NSDictionary *bodyStyle = @{
        NSFontAttributeName: [NSFont systemFontOfSize:13],
        NSForegroundColorAttributeName: [NSColor secondaryLabelColor]
    };
    [text appendAttributedString:[[NSAttributedString alloc] initWithString:@"MacSide quick guide\n\n" attributes:titleStyle]];

    NSArray *sections = @[
        @{@"h": @"1. Start the server",
          @"b": @"Click the MacSide icon in the menu bar and open the control center. Set a port (default 47829) and press Start. The Server tab shows live status and output. If you only want it on trusted networks, use Auto-start on safe Wi-Fi instead."},
        @{@"h": @"2. Pair your phone",
          @"b": @"Join the same trusted Wi-Fi on both devices. Open the setup URL or scan the QR code in the Server tab with the phone camera. The QR link carries the master token, so the phone stores it automatically. Approve the new device in the Devices tab if it does not appear as approved already."},
        @{@"h": @"3. Master token and QR",
          @"b": @"The master token is hidden by default. Use Reveal to see it or Copy token to copy it. Change QR & master token generates a new token and QR code, restarts a running server, and requires every phone to scan the new QR code. Keep the token private."},
        @{@"h": @"4. Permissions",
          @"b": @"Use the Permissions tab to grant Screen Recording, Accessibility, Automation, Bluetooth, and Location one at a time. macOS prompts can appear behind the control center window — if you do not see a prompt, move the window aside and look behind it. Live checkmarks show what is granted."},
        @{@"h": @"5. Optional addons",
          @"b": @"Addons add Bluetooth switching, audio output switching, and QR in the terminal. In the Helpers tab, Install addons installs them from the bundled Brewfile and Uninstall addons removes them. Homebrew is required."},
        @{@"h": @"6. Safe Wi-Fi auto-start",
          @"b": @"In the Wi-Fi tab, mark your trusted networks safe and enable Auto-start on safe Wi-Fi. The server starts when you join a safe network. A manual Stop is respected until the network changes."},
        @{@"h": @"7. Themes and updates",
          @"b": @"Themes changes this Mac app's colors and the default color for phones that have not picked one. Updates shows the current and latest version, with an optional automatic update setting."},
        @{@"h": @"8. Stay safe",
          @"b": @"Use MacSide only on a trusted LAN. Terminal commands require the master token and their text is never logged. Quit & reopen cleanly restarts the app if a change needs a fresh start."}
    ];
    for (NSDictionary *section in sections) {
        [text appendAttributedString:[[NSAttributedString alloc] initWithString:[section[@"h"] stringByAppendingString:@"\n"] attributes:headingStyle]];
        [text appendAttributedString:[[NSAttributedString alloc] initWithString:[section[@"b"] stringByAppendingString:@"\n\n"] attributes:bodyStyle]];
    }
    return text;
}

// The guide is an in-app overlay, not a tab, so it has no tab-bar button.
// The bottom Guide button toggles it and returns to the previous tab.
- (void)showGuideTab {
    [self openControlCenter];
    [self dismissInAppNotice];
    if (!self.guideView) {
        self.guideView = [self guideTabView];
        self.guideView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        [self.tabs addSubview:self.guideView];
        self.guideView.hidden = YES;
        NSDictionary *palette = MacSideThemes[[self savedMacTheme]] ?: MacSideThemes[@"standard"];
        self.guideView.wantsLayer = YES;
        self.guideView.layer.backgroundColor = [self themeCGColor:@"surface" palette:palette];
        [self applyThemeToView:self.guideView palette:palette];
        [self.guideTextView.textStorage setAttributedString:[self guideAttributedString]];
    }
    NSRect bounds = self.tabs.bounds;
    self.guideView.frame = NSMakeRect(10, 33,
                                      MAX(1.0, NSWidth(bounds) - 20.0),
                                      MAX(1.0, NSHeight(bounds) - 43.0));
    if (!self.guideView.hidden) {
        self.guideView.hidden = YES;
        if (self.guideReturnTabItem) {
            [self.tabs selectTabViewItem:self.guideReturnTabItem];
        }
        return;
    }
    self.guideReturnTabItem = self.tabs.selectedTabViewItem;
    self.guideView.hidden = NO;
}

- (void)copyString:(NSString *)value {
    NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
    [pasteboard clearContents];
    [pasteboard setString:value ?: @"" forType:NSPasteboardTypeString];
}

- (void)copySetupURL {
    [self copyString:self.setupURLField.stringValue];
}

- (void)copyToken {
    [self copyString:[self token]];
}

- (void)toggleToken {
    self.tokenVisible = !self.tokenVisible;
    [self updateTokenDisplay];
}

- (void)openPanel {
    NSURL *url = [NSURL URLWithString:self.setupURLField.stringValue];
    if (url) {
        [[NSWorkspace sharedWorkspace] openURL:url];
    }
}

#pragma mark - Themes

- (NSColor *)colorWithHex:(NSString *)hex {
    NSString *clean = [[hex stringByReplacingOccurrencesOfString:@"#" withString:@""] uppercaseString];
    if (clean.length != 6) {
        return [NSColor controlBackgroundColor];
    }
    unsigned value = 0;
    [[NSScanner scannerWithString:clean] scanHexInt:&value];
    return [NSColor colorWithCalibratedRed:((value >> 16) & 0xFF) / 255.0
                                     green:((value >> 8) & 0xFF) / 255.0
                                      blue:(value & 0xFF) / 255.0
                                     alpha:1.0];
}

- (NSColor *)themeColor:(NSString *)key palette:(NSDictionary *)palette {
    NSString *hex = palette[key];
    return hex ? [self colorWithHex:hex] : [NSColor controlBackgroundColor];
}

- (CGColorRef)themeCGColor:(NSString *)key palette:(NSDictionary *)palette {
    NSColor *color = [[self themeColor:key palette:palette] colorUsingColorSpace:[NSColorSpace deviceRGBColorSpace]];
    return color ? color.CGColor : [NSColor controlBackgroundColor].CGColor;
}

- (NSString *)savedMacTheme {
    NSString *name = [[NSUserDefaults standardUserDefaults] stringForKey:MacSideMacThemeDefaultsKey];
    return [MacSideThemeOrder containsObject:name] ? name : @"standard";
}

- (NSString *)phoneThemeFromFile {
    NSString *path = [[self statePath] stringByAppendingPathComponent:@"ui.json"];
    NSData *data = [NSData dataWithContentsOfFile:path];
    NSDictionary *json = data
        ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil]
        : nil;
    NSString *name = [json isKindOfClass:[NSDictionary class]] ? json[@"phone_theme"] : nil;
    if (![MacSideThemeOrder containsObject:name]) {
        name = [[NSUserDefaults standardUserDefaults] stringForKey:MacSidePhoneThemeDefaultsKey];
    }
    return [MacSideThemeOrder containsObject:name] ? name : @"standard";
}

- (void)savePhoneTheme:(NSString *)name {
    if (![MacSideThemeOrder containsObject:name]) {
        return;
    }
    NSString *path = [[self statePath] stringByAppendingPathComponent:@"ui.json"];
    NSDictionary *json = @{@"phone_theme": name};
    NSData *data = [NSJSONSerialization dataWithJSONObject:json
                                                   options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys
                                                     error:nil];
    [data writeToFile:path atomically:YES];
    [self chmodPath:path mode:0600];
    [[NSUserDefaults standardUserDefaults] setObject:name forKey:MacSidePhoneThemeDefaultsKey];
}

// Walk every tab, including the ones that are not currently selected.
- (void)applyWrappableOrientation:(BOOL)vertical inView:(NSView *)view {
    for (NSView *child in view.subviews) {
        if ([child isKindOfClass:[NSStackView class]] &&
            [child.identifier isEqualToString:MacSideWrappableRowIdentifier]) {
            NSStackView *stack = (NSStackView *)child;
            stack.orientation = vertical ? NSUserInterfaceLayoutOrientationVertical
                                         : NSUserInterfaceLayoutOrientationHorizontal;
            stack.alignment = vertical ? NSLayoutAttributeLeading : NSLayoutAttributeCenterY;
            stack.distribution = NSStackViewDistributionFill;
            stack.spacing = 8;
        }
        [self applyWrappableOrientation:vertical inView:child];
    }
}

- (void)updateResponsiveLayout {
    if (!self.window || !self.tabs) {
        return;
    }
    // Stack rows at every supported width; the content area is at most 460 px.
    // Using maxSize avoids a circular dependency on the window's intrinsic width.
    BOOL narrow = self.window.maxSize.width <= 500.0;
    [self applyWrappableOrientation:narrow inView:self.window.contentView];
    for (NSTabViewItem *item in self.tabs.tabViewItems) {
        [self applyWrappableOrientation:narrow inView:item.view];
    }
    self.layoutIsNarrow = narrow;
}

// Resizing near a screen edge must not push the window off to the right where
// it disappears from view.
- (NSSize)windowWillResize:(NSWindow *)sender toSize:(NSSize)frameSize {
    if (sender != self.window) {
        return frameSize;
    }
    NSRect visible = (sender.screen ?: [NSScreen mainScreen]).visibleFrame;
    NSRect frame = sender.frame;
    NSSize size = frameSize;
    size.width = MIN(size.width, NSMaxX(visible) - NSMinX(frame) - 8.0);
    size.height = MIN(size.height, NSMaxY(visible) - NSMinY(frame) - 8.0);
    size.width = MAX(size.width, sender.minSize.width);
    size.height = MAX(size.height, sender.minSize.height);
    return size;
}

- (void)keepWindowOnScreen {
    if (self.clampingWindowFrame || !self.window) {
        return;
    }
    NSRect frame = self.window.frame;
    NSRect visible = (self.window.screen ?: [NSScreen mainScreen]).visibleFrame;
    NSRect adjusted = frame;
    if (NSMinX(adjusted) < NSMinX(visible) + 8.0) {
        adjusted.origin.x = NSMinX(visible) + 8.0;
    }
    if (NSMaxX(adjusted) > NSMaxX(visible) - 8.0) {
        adjusted.origin.x = NSMaxX(visible) - 8.0 - NSWidth(adjusted);
    }
    if (NSMinY(adjusted) < NSMinY(visible) + 8.0) {
        adjusted.origin.y = NSMinY(visible) + 8.0;
    }
    if (NSMaxY(adjusted) > NSMaxY(visible) - 8.0) {
        adjusted.origin.y = NSMaxY(visible) - 8.0 - NSHeight(adjusted);
    }
    if (!NSEqualRects(adjusted, frame)) {
        self.clampingWindowFrame = YES;
        [self.window setFrame:adjusted display:YES];
        self.clampingWindowFrame = NO;
    }
}

- (void)windowDidResize:(NSNotification *)notification {
    if (notification.object == self.window) {
        [self updateResponsiveLayout];
        [self keepWindowOnScreen];
    }
}

- (void)windowDidMove:(NSNotification *)notification {
    if (notification.object == self.window) {
        [self keepWindowOnScreen];
    }
}

- (void)applyThemeToView:(NSView *)view palette:(NSDictionary *)palette {
    NSColor *control = [self themeColor:@"control" palette:palette];
    NSColor *text = [self themeColor:@"text" palette:palette];
    NSColor *line = [self themeColor:@"line" palette:palette];

    for (NSView *child in view.subviews) {
        if ([child isKindOfClass:[NSButton class]]) {
            NSButton *button = (NSButton *)child;
            button.bezelColor = control;
            button.contentTintColor = [NSColor whiteColor];
        } else if ([child isKindOfClass:[NSTextField class]]) {
            NSTextField *field = (NSTextField *)child;
            field.textColor = text;
            field.drawsBackground = field.editable;
            if (field.editable) {
                field.backgroundColor = control;
            }
        } else if ([child isKindOfClass:[NSTextView class]]) {
            NSTextView *textView = (NSTextView *)child;
            textView.drawsBackground = YES;
            textView.backgroundColor = control;
            textView.textColor = text;
            textView.insertionPointColor = text;
        } else if ([child isKindOfClass:[NSScrollView class]]) {
            NSScrollView *scroll = (NSScrollView *)child;
            scroll.drawsBackground = YES;
            scroll.backgroundColor = control;
            scroll.wantsLayer = YES;
            scroll.layer.backgroundColor = [self themeCGColor:@"control" palette:palette];
        } else if ([child isKindOfClass:[NSTableView class]]) {
            NSTableView *table = (NSTableView *)child;
            table.backgroundColor = control;
            table.gridColor = line;
        }
        [self applyThemeToView:child palette:palette];
    }
}

- (void)applyMacTheme {
    NSString *name = [self savedMacTheme];
    NSDictionary *palette = MacSideThemes[name] ?: MacSideThemes[@"standard"];
    BOOL dark = [palette[@"dark"] boolValue];
    NSString *appearanceName = dark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua;

    // Reassigning an identical appearance makes AppKit redraw the whole view
    // tree. All six presets are dark, so only change it when it really differs.
    if (![self.window.appearance.name isEqualToString:appearanceName]) {
        NSAppearance *appearance = [NSAppearance appearanceNamed:appearanceName];
        self.window.appearance = appearance;
        self.popoverRootView.appearance = appearance;
    }
    self.window.backgroundColor = [self themeColor:@"bg" palette:palette];

    NSView *content = self.window.contentView;
    content.wantsLayer = YES;
    content.layer.backgroundColor = [self themeCGColor:@"bg" palette:palette];
    self.tabs.wantsLayer = YES;
    self.tabs.layer.backgroundColor = [self themeCGColor:@"bg" palette:palette];

    for (NSTabViewItem *item in self.tabs.tabViewItems) {
        NSView *root = item.view;
        root.wantsLayer = YES;
        root.layer.backgroundColor = [self themeCGColor:@"surface" palette:palette];
        [self applyThemeToView:root palette:palette];
    }
    if (self.guideView) {
        self.guideView.wantsLayer = YES;
        self.guideView.layer.backgroundColor = [self themeCGColor:@"surface" palette:palette];
        [self applyThemeToView:self.guideView palette:palette];
    }
    [self applyNoticeTheme:palette];
    // Theme application sets a flat text color; restore the guide's heading styles.
    if (self.guideTextView) {
        [self.guideTextView.textStorage setAttributedString:[self guideAttributedString]];
    }
    if (self.topBar) {
        [self applyThemeToView:self.topBar palette:palette];
    }
    if (self.popoverRootView) {
        // The popover is not inside self.window, so it needs its own palette
        // background. Its appearance is set above only when it changes.
        self.popoverRootView.wantsLayer = YES;
        self.popoverRootView.layer.backgroundColor = [self themeCGColor:@"bg" palette:palette];
        [self applyThemeToView:self.popoverRootView palette:palette];
        NSColor *muted = [self themeColor:@"muted" palette:palette];
        self.popoverStatus.textColor = muted;
        self.popoverSafeWiFiStatus.textColor = muted;
        if (self.popoverWiFiBox) {
            self.popoverWiFiBox.layer.backgroundColor = [self themeCGColor:@"surface" palette:palette];
        }
    }
    self.headerStatus.textColor = [self themeColor:@"muted" palette:palette];
    self.deviceStatus.textColor = [self themeColor:@"muted" palette:palette];
    [self refreshThemeButtons];
    [self updateThemeStatus];
}

// A small "window preview" so each card shows the whole palette, not just one
// color. The selected card gets an accent frame and a check badge.
- (NSImage *)swatchImageForTheme:(NSString *)name selected:(BOOL)selected {
    NSString *cacheKey = [NSString stringWithFormat:@"%@|%@", name, selected ? @"on" : @"off"];
    NSImage *cached = MacSideSwatchCache[cacheKey];
    if (cached) {
        return cached;
    }
    NSDictionary *palette = MacSideThemes[name] ?: MacSideThemes[@"standard"];
    NSColor *background = [self themeColor:@"bg" palette:palette];
    NSColor *surface = [self themeColor:@"surface" palette:palette];
    NSColor *control = [self themeColor:@"control" palette:palette];
    NSColor *accent = [self themeColor:@"accent" palette:palette];
    NSColor *text = [self themeColor:@"text" palette:palette];
    NSColor *muted = [self themeColor:@"muted" palette:palette];
    NSColor *line = [self themeColor:@"line" palette:palette];
    NSSize size = NSMakeSize(64, 32);
    NSImage *image = [NSImage imageWithSize:size flipped:YES drawingHandler:^BOOL(NSRect rect) {
        NSBezierPath *outer = [NSBezierPath bezierPathWithRoundedRect:rect xRadius:5 yRadius:5];
        [background setFill];
        [outer fill];

        [NSGraphicsContext saveGraphicsState];
        [outer addClip];
        CGFloat header = rect.size.height * 0.28;
        [control setFill];
        NSRectFill(NSMakeRect(rect.origin.x, rect.origin.y, rect.size.width, header));
        [accent setFill];
        NSRectFill(NSMakeRect(rect.origin.x + 5, rect.origin.y + 4, 12, 3));
        [surface setFill];
        NSRectFill(NSMakeRect(rect.origin.x + 6, rect.origin.y + header + 4,
                              rect.size.width - 12, 9));
        [text setFill];
        NSRectFill(NSMakeRect(rect.origin.x + 9, rect.origin.y + header + 6,
                              (rect.size.width - 18) * 0.62, 2));
        [muted setFill];
        NSRectFill(NSMakeRect(rect.origin.x + 9, rect.origin.y + header + 10,
                              (rect.size.width - 18) * 0.45, 2));
        [NSGraphicsContext restoreGraphicsState];

        [line setStroke];
        outer.lineWidth = 1;
        [outer stroke];

        if (selected) {
            [accent setStroke];
            outer.lineWidth = 2;
            [outer stroke];
            NSRect badge = NSMakeRect(NSMaxX(rect) - 15, NSMinY(rect) + 3, 11, 11);
            [accent setFill];
            [[NSBezierPath bezierPathWithOvalInRect:badge] fill];
            NSBezierPath *check = [NSBezierPath bezierPath];
            [check moveToPoint:NSMakePoint(NSMinX(badge) + 3, NSMidY(badge))];
            [check lineToPoint:NSMakePoint(NSMinX(badge) + 5, NSMaxY(badge) - 3)];
            [check lineToPoint:NSMakePoint(NSMaxX(badge) - 3, NSMinY(badge) + 3)];
            [background setStroke];
            check.lineWidth = 2;
            check.lineCapStyle = NSLineCapStyleRound;
            [check stroke];
        }
        return YES;
    }];
    MacSideSwatchCache[cacheKey] = image;
    return image;
}

- (NSButton *)themeButtonForTheme:(NSString *)name action:(SEL)action {
    NSButton *button = [[MacSideButton alloc] init];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.bezelStyle = NSBezelStyleRounded;
    button.target = self;
    button.action = action;
    button.font = [NSFont systemFontOfSize:10 weight:NSFontWeightMedium];
    button.tag = (NSInteger)[MacSideThemeOrder indexOfObject:name];
    NSString *label = MacSideThemes[name][@"label"] ?: name;
    button.title = label;
    button.toolTip = [NSString stringWithFormat:@"%@ — preview the colors on this card", label];
    // Momentary buttons always send their action on every click. Selection is
    // shown by the preview frame and check badge, not by button state.
    [button setButtonType:NSButtonTypeMomentaryPushIn];
    button.image = [self swatchImageForTheme:name selected:NO];
    button.imagePosition = NSImageAbove;
    button.imageScaling = NSImageScaleProportionallyUpOrDown;
    button.bordered = NO;
    button.accessibilityLabel = [NSString stringWithFormat:@"%@ theme", label];
    // Compact cards fit a 3-column grid without scrolling.
    [button.widthAnchor constraintGreaterThanOrEqualToConstant:72].active = YES;
    [button.heightAnchor constraintEqualToConstant:48].active = YES;
    [button resetCursorRects];
    return button;
}

// Six themes fit a 3 x 2 grid; no scrolling is needed in either section.
- (NSGridView *)themeGridForButtons:(NSArray<NSButton *> *)buttons {
    NSMutableArray *rows = [NSMutableArray array];
    NSMutableArray *row = [NSMutableArray array];
    for (NSButton *button in buttons) {
        [row addObject:button];
        if (row.count == 3) {
            [rows addObject:[row copy]];
            [row removeAllObjects];
        }
    }
    if (row.count) {
        while (row.count < 3) {
            [row addObject:[[NSView alloc] init]];
        }
        [rows addObject:[row copy]];
    }

    NSGridView *grid = [NSGridView gridViewWithViews:rows];
    grid.translatesAutoresizingMaskIntoConstraints = NO;
    grid.columnSpacing = 6;
    grid.rowSpacing = 6;
    grid.xPlacement = NSGridCellPlacementFill;
    grid.yPlacement = NSGridCellPlacementFill;
    return grid;
}

- (void)chooseMacTheme:(NSButton *)sender {
    NSString *name = (sender.tag >= 0 && sender.tag < (NSInteger)MacSideThemeOrder.count)
        ? MacSideThemeOrder[(NSUInteger)sender.tag] : @"standard";
    [[NSUserDefaults standardUserDefaults] setObject:name forKey:MacSideMacThemeDefaultsKey];
    [self applyMacTheme];
}

- (void)choosePhoneTheme:(NSButton *)sender {
    NSString *name = (sender.tag >= 0 && sender.tag < (NSInteger)MacSideThemeOrder.count)
        ? MacSideThemeOrder[(NSUInteger)sender.tag] : @"standard";
    [self savePhoneTheme:name];
    [self refreshThemeButtons];
    [self updateThemeStatus];
}

- (void)refreshThemeButtons {
    NSString *mac = [self savedMacTheme];
    NSString *phone = [self phoneThemeFromFile];
    for (NSButton *button in self.macThemeButtons) {
        NSString *name = MacSideThemeOrder[button.tag];
        BOOL selected = [name isEqualToString:mac];
        button.state = selected ? NSControlStateValueOn : NSControlStateValueOff;
        button.image = [self swatchImageForTheme:name selected:selected];
    }
    for (NSButton *button in self.phoneThemeButtons) {
        NSString *name = MacSideThemeOrder[button.tag];
        BOOL selected = [name isEqualToString:phone];
        button.state = selected ? NSControlStateValueOn : NSControlStateValueOff;
        button.image = [self swatchImageForTheme:name selected:selected];
    }
}

- (void)updateThemeStatus {
    if (!self.themeStatus) {
        return;
    }
    NSString *mac = MacSideThemes[[self savedMacTheme]][@"label"] ?: @"Standard";
    NSString *phone = MacSideThemes[[self phoneThemeFromFile]][@"label"] ?: @"Standard";
    self.themeStatus.stringValue = [NSString stringWithFormat:
        @"Mac: %@ · New phones: %@. Phones that already picked a color keep theirs.", mac, phone];
}

#pragma mark - Window construction

- (void)buildWindow {
    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(80, 80, 500, 550)
                                                   styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable
                                                     backing:NSBackingStoreBuffered
                                                       defer:NO];
    window.title = @"MacSide";
    // Width stays at 500 px; only the height grows by the requested 50 px.
    window.minSize = NSMakeSize(500, 360);
    window.maxSize = NSMakeSize(500, 550);
    window.acceptsMouseMovedEvents = YES;
    window.delegate = self;
    self.window = window;

    NSView *content = window.contentView;
    NSTextField *title = [self label:@"MacSide" size:24 bold:YES];
    self.headerStatus = [self label:@"Stopped" size:12 bold:NO];
    self.headerStatus.textColor = [NSColor secondaryLabelColor];
    NSStackView *heading = [NSStackView stackViewWithViews:@[title, self.headerStatus]];
    heading.translatesAutoresizingMaskIntoConstraints = NO;
    heading.orientation = NSUserInterfaceLayoutOrientationVertical;
    heading.alignment = NSLayoutAttributeLeading;
    heading.spacing = 2;

    NSTextField *portLabel = [self label:@"Port" size:12 bold:NO];
    self.portField = [[NSTextField alloc] init];
    self.portField.translatesAutoresizingMaskIntoConstraints = NO;
    self.portField.stringValue = @"47829";
    self.portField.font = [NSFont systemFontOfSize:13];
    [self.portField.widthAnchor constraintEqualToConstant:70].active = YES;
    self.startButton = [self button:@"Start" action:@selector(startServer)];
    self.stopButton = [self button:@"Stop" action:@selector(stopServer)];
    NSButton *refreshButton = [self button:@"Refresh devices" action:@selector(reloadDevices)];
    NSStackView *controls = [NSStackView stackViewWithViews:@[portLabel, self.portField, self.startButton, self.stopButton, refreshButton]];
    controls.translatesAutoresizingMaskIntoConstraints = NO;
    controls.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    controls.alignment = NSLayoutAttributeCenterY;
    controls.spacing = 8;

    // Keep the header stacked: its two horizontal groups need ~670 px, which
    // is wider than the window's 500 px limit and forced text to overlap.
    NSStackView *top = [NSStackView stackViewWithViews:@[heading, controls]];
    top.translatesAutoresizingMaskIntoConstraints = NO;
    top.orientation = NSUserInterfaceLayoutOrientationVertical;
    top.alignment = NSLayoutAttributeLeading;
    top.distribution = NSStackViewDistributionFill;
    top.spacing = 6;
    self.topBar = top;

    self.tabs = [[NSTabView alloc] init];
    self.tabs.translatesAutoresizingMaskIntoConstraints = NO;
    // Tab labels must not force the window wider than 500 px.
    [self.tabs setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow
                                           forOrientation:NSLayoutConstraintOrientationHorizontal];
    [self addTab:@"Server" view:[self serverTabView]];
    [self addTab:@"Devices" view:[self devicesTabView]];
    [self addTab:@"Updates" view:[self updatesTabView]];
    [self addTab:@"Helpers" view:[self helpersTabView]];
    [self addTab:@"Permissions" view:[self permissionsTabView]];
    [self addTab:@"Themes" view:[self themesTabView]];
    [self addTab:@"Wi-Fi" view:[self wifiTabView]];

    NSButton *guide = [self button:@"Guide" action:@selector(showGuideTab)];
    NSButton *reopen = [self button:@"Quit & reopen" action:@selector(quitAndReopen)];
    NSStackView *bottom = [NSStackView stackViewWithViews:@[guide, reopen]];
    bottom.translatesAutoresizingMaskIntoConstraints = NO;
    bottom.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    bottom.distribution = NSStackViewDistributionFillEqually;
    bottom.spacing = 8;
    [content addSubview:top];
    [content addSubview:self.tabs];
    [content addSubview:bottom];
    [NSLayoutConstraint activateConstraints:@[
        [top.topAnchor constraintEqualToAnchor:content.topAnchor constant:16],
        [top.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [top.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],
        [self.tabs.topAnchor constraintEqualToAnchor:top.bottomAnchor constant:14],
        [self.tabs.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [self.tabs.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],
        [self.tabs.bottomAnchor constraintEqualToAnchor:bottom.topAnchor constant:-12],
        [bottom.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [bottom.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],
        [bottom.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-14]
    ]];

    self.autoUpdateButton.state = [[NSUserDefaults standardUserDefaults] boolForKey:@"MacSideAutoUpdate"] ? NSControlStateValueOn : NSControlStateValueOff;
    [self updateResponsiveLayout];
    [self keepWindowOnScreen];
}

- (void)addTab:(NSString *)title view:(NSView *)view {
    NSTabViewItem *item = [[NSTabViewItem alloc] initWithIdentifier:title];
    item.label = title;
    item.view = view;
    [self.tabs addTabViewItem:item];
}

- (NSView *)serverTabView {
    NSView *view = [[NSView alloc] init];

    self.serverStatus = [self label:@"Preparing token..." size:13 bold:NO];
    NSTextField *urlLabel = [self label:@"Setup URL" size:12 bold:YES];
    self.setupURLField = [self field:@""];
    NSButton *copyURL = [self button:@"Copy URL" action:@selector(copySetupURL)];
    NSButton *open = [self button:@"Open" action:@selector(openPanel)];
    NSStackView *urlRow = [NSStackView stackViewWithViews:@[urlLabel, self.setupURLField, copyURL, open]];
    urlRow.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    urlRow.alignment = NSLayoutAttributeCenterY;
    urlRow.spacing = 8;
    [self markWrappableRow:urlRow];
    [urlLabel.widthAnchor constraintEqualToConstant:72].active = YES;

    NSTextField *tokenLabel = [self label:@"Master token" size:12 bold:YES];
    self.tokenField = [self field:@""];
    self.revealButton = [self button:@"Reveal" action:@selector(toggleToken)];
    NSButton *copyToken = [self button:@"Copy token" action:@selector(copyToken)];
    NSStackView *tokenRow = [NSStackView stackViewWithViews:@[tokenLabel, self.tokenField, self.revealButton, copyToken]];
    tokenRow.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    tokenRow.alignment = NSLayoutAttributeCenterY;
    tokenRow.spacing = 8;
    [self markWrappableRow:tokenRow];
    [tokenLabel.widthAnchor constraintEqualToConstant:72].active = YES;

    NSButton *rotate = [self redButton:@"Change QR & master token" action:@selector(requestTokenRotation)];
    NSStackView *rotateRow = [NSStackView stackViewWithViews:@[rotate]];
    rotateRow.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    rotateRow.alignment = NSLayoutAttributeLeading;

    self.qrView = [[NSImageView alloc] init];
    self.qrView.translatesAutoresizingMaskIntoConstraints = NO;
    self.qrView.imageScaling = NSImageScaleProportionallyUpOrDown;
    [self.qrView.widthAnchor constraintEqualToConstant:160].active = YES;
    [self.qrView.heightAnchor constraintEqualToConstant:160].active = YES;

    NSTextField *qrNote = [self label:@"Scan with the phone camera. Keep this on a trusted Wi-Fi only." size:12 bold:NO];
    qrNote.textColor = [NSColor secondaryLabelColor];
    NSStackView *qrColumn = [NSStackView stackViewWithViews:@[self.qrView, qrNote]];
    qrColumn.orientation = NSUserInterfaceLayoutOrientationVertical;
    qrColumn.alignment = NSLayoutAttributeCenterX;
    qrColumn.spacing = 8;

    NSTextField *logLabel = [self label:@"Server output" size:12 bold:YES];
    self.logView = [self textView:@"" editable:NO];
    NSScrollView *logScroll = [self scrollForTextView:self.logView];
    [logScroll.heightAnchor constraintGreaterThanOrEqualToConstant:110].active = YES;

    NSStackView *stack = [NSStackView stackViewWithViews:@[self.serverStatus, urlRow, tokenRow, rotateRow, qrColumn, logLabel, logScroll]];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.spacing = 8;
    [view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:view.topAnchor constant:12],
        [stack.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-16],
        [stack.bottomAnchor constraintEqualToAnchor:view.bottomAnchor constant:-12]
    ]];
    return [self scrollableTabView:view];
}

- (NSView *)devicesTabView {
    NSView *view = [[NSView alloc] init];

    NSTextField *intro = [self label:@"Devices with approved access can control this Mac. Pending requests wait here." size:13 bold:NO];
    self.approveDeviceButton = [self button:@"Approve device" action:@selector(approveSelectedDevice)];
    self.removeDeviceButton = [self button:@"Remove device" action:@selector(removeSelectedDevice)];
    NSButton *refresh = [self button:@"Refresh" action:@selector(reloadDevices)];
    NSStackView *buttons = [NSStackView stackViewWithViews:@[refresh, self.approveDeviceButton, self.removeDeviceButton]];
    buttons.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    buttons.spacing = 8;
    [self markWrappableRow:buttons];

    self.deviceTable = [[NSTableView alloc] init];
    self.deviceTable.translatesAutoresizingMaskIntoConstraints = NO;
    self.deviceTable.rowHeight = 28;
    // Alternating system row colors do not follow the selected palette.
    self.deviceTable.usesAlternatingRowBackgroundColors = NO;
    self.deviceTable.dataSource = self;
    self.deviceTable.delegate = self;
    for (NSString *identifier in @[@"status", @"name", @"device", @"added"]) {
        NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:identifier];
        column.title = [identifier capitalizedString];
        NSDictionary<NSString *, NSNumber *> *widths = @{
            @"status": @80, @"name": @160, @"device": @110, @"added": @90
        };
        column.width = widths[identifier].unsignedIntegerValue;
        [self.deviceTable addTableColumn:column];
    }
    NSScrollView *tableScroll = [[NSScrollView alloc] init];
    tableScroll.translatesAutoresizingMaskIntoConstraints = NO;
    tableScroll.hasVerticalScroller = YES;
    tableScroll.hasHorizontalScroller = YES;
    tableScroll.borderType = NSBezelBorder;
    tableScroll.documentView = self.deviceTable;
    [tableScroll.heightAnchor constraintGreaterThanOrEqualToConstant:280].active = YES;

    self.deviceStatus = [self label:@"" size:12 bold:NO];
    self.deviceStatus.textColor = [NSColor secondaryLabelColor];

    NSStackView *stack = [NSStackView stackViewWithViews:@[intro, buttons, tableScroll, self.deviceStatus]];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.spacing = 12;
    [view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:view.topAnchor constant:16],
        [stack.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-16],
        [stack.bottomAnchor constraintEqualToAnchor:view.bottomAnchor constant:-16]
    ]];
    return [self scrollableTabView:view];
}

- (NSView *)updatesTabView {
    NSView *view = [[NSView alloc] init];

    self.currentVersionLabel = [self label:@"Installed version: ?" size:14 bold:YES];
    self.latestVersionLabel = [self label:@"Latest version: not checked" size:13 bold:NO];
    NSButton *check = [self button:@"Check for updates" action:@selector(checkForUpdates)];
    self.installUpdateButton = [self button:@"Install update" action:@selector(installUpdateButtonPressed)];
    self.installUpdateButton.enabled = NO;
    self.autoUpdateButton = [[MacSideButton alloc] init];
    self.autoUpdateButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.autoUpdateButton.title = @"Update automatically when MacSide opens";
    self.autoUpdateButton.buttonType = NSButtonTypeSwitch;
    self.autoUpdateButton.target = self;
    self.autoUpdateButton.action = @selector(toggleAutoUpdate);

    NSStackView *buttons = [NSStackView stackViewWithViews:@[check, self.installUpdateButton, self.autoUpdateButton]];
    buttons.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    buttons.spacing = 12;
    [self markWrappableRow:buttons];

    NSTextField *logLabel = [self label:@"Update log" size:12 bold:YES];
    self.updateLogView = [self textView:@"" editable:NO];
    NSScrollView *logScroll = [self scrollForTextView:self.updateLogView];
    [logScroll.heightAnchor constraintGreaterThanOrEqualToConstant:260].active = YES;

    NSStackView *stack = [NSStackView stackViewWithViews:@[self.currentVersionLabel, self.latestVersionLabel, buttons, logLabel, logScroll]];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.spacing = 12;
    [view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:view.topAnchor constant:16],
        [stack.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-16],
        [stack.bottomAnchor constraintEqualToAnchor:view.bottomAnchor constant:-16]
    ]];
    return [self scrollableTabView:view];
}

- (NSView *)helpersTabView {
    NSView *view = [[NSView alloc] init];

    NSButton *install = [self button:@"Install addons" action:@selector(installAddons)];
    NSButton *uninstall = [self button:@"Uninstall addons" action:@selector(uninstallAddons)];
    NSStackView *stack = [NSStackView stackViewWithViews:@[install, uninstall]];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.spacing = 12;
    [view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:view.topAnchor constant:20],
        [stack.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-16]
    ]];
    return view;
}

- (NSView *)permissionsTabView {
    NSView *view = [[NSView alloc] init];

    NSTextField *intro = [self label:@"Approve only what you want MacSide to use. macOS requires you to click Allow; apps cannot grant permissions to themselves." size:13 bold:NO];
    NSTextField *disclaimer = [self label:@"Disclaimer: macOS permission popups can appear behind this window. If no prompt shows up, move the control center aside and look behind it before clicking again." size:12 bold:NO];
    disclaimer.textColor = [NSColor systemOrangeColor];
    NSMutableArray<NSButton *> *buttons = [NSMutableArray array];
    [buttons addObject:[self button:@"Request all permissions" action:@selector(requestAllPermissions)]];
    [buttons addObject:[self button:@"Reset prompts & start over" action:@selector(resetPermissionPrompts)]];
    [buttons addObject:[self button:@"Screen Recording" action:@selector(requestScreenRecordingPermission)]];
    [buttons addObject:[self button:@"Accessibility" action:@selector(requestAccessibilityPermission)]];
    [buttons addObject:[self button:@"Automation" action:@selector(requestAutomationPermission)]];
    [buttons addObject:[self button:@"Bluetooth" action:@selector(requestBluetoothPermission)]];
    [buttons addObject:[self button:@"Location Services" action:@selector(openLocationSettings)]];
    [buttons addObject:[self button:@"Open Privacy & Security" action:@selector(openPrivacySettings)]];
    NSArray<NSString *> *permissionKinds = @[@"screenRecording", @"accessibility", @"automation", @"bluetooth", @"location"];
    for (NSUInteger i = 0; i < permissionKinds.count && i + 2 < buttons.count; i++) {
        buttons[i + 2].tag = (NSInteger)i;
    }

    self.permissionButtons = [NSStackView stackViewWithViews:buttons];
    self.permissionButtons.translatesAutoresizingMaskIntoConstraints = NO;
    self.permissionButtons.orientation = NSUserInterfaceLayoutOrientationVertical;
    self.permissionButtons.alignment = NSLayoutAttributeLeading;
    self.permissionButtons.spacing = 8;

    NSTextField *logLabel = [self label:@"Permission output" size:12 bold:YES];
    self.permissionLogView = [self textView:@"Choose one permission at a time, or request all. Approve macOS prompts.\n" editable:NO];
    self.permissionLogView.editable = NO;
    NSScrollView *logScroll = [self scrollForTextView:self.permissionLogView];
    [logScroll.heightAnchor constraintGreaterThanOrEqualToConstant:150].active = YES;

    NSStackView *stack = [NSStackView stackViewWithViews:@[intro, disclaimer, self.permissionButtons, logLabel, logScroll]];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.spacing = 8;
    [view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:view.topAnchor constant:12],
        [stack.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-16],
        [stack.bottomAnchor constraintEqualToAnchor:view.bottomAnchor constant:-12],
        [self.permissionButtons.widthAnchor constraintLessThanOrEqualToAnchor:stack.widthAnchor]
    ]];
    return [self scrollableTabView:view];
}

- (NSView *)themesTabView {
    NSView *view = [[NSView alloc] init];

    NSTextField *intro = [self label:@"Pick a theme card for this Mac app and for phones that have not chosen yet." size:12 bold:NO];

    NSTextField *macTitle = [self label:@"Mac window colors" size:13 bold:YES];
    NSTextField *macNote = [self label:@"Highlighted card is active (this app only)." size:11 bold:NO];
    macNote.textColor = [NSColor secondaryLabelColor];
    NSMutableArray *macButtons = [NSMutableArray array];
    for (NSString *name in MacSideThemeOrder) {
        [macButtons addObject:[self themeButtonForTheme:name action:@selector(chooseMacTheme:)]];
    }
    self.macThemeButtons = macButtons;
    NSGridView *macGrid = [self themeGridForButtons:macButtons];

    NSTextField *phoneTitle = [self label:@"Phone color for new phones" size:13 bold:YES];
    NSTextField *phoneNote = [self label:@"Default for phones with no saved color." size:11 bold:NO];
    phoneNote.textColor = [NSColor secondaryLabelColor];
    NSMutableArray *phoneButtons = [NSMutableArray array];
    for (NSString *name in MacSideThemeOrder) {
        [phoneButtons addObject:[self themeButtonForTheme:name action:@selector(choosePhoneTheme:)]];
    }
    self.phoneThemeButtons = phoneButtons;
    NSGridView *phoneGrid = [self themeGridForButtons:phoneButtons];

    self.themeStatus = [self label:@"" size:11 bold:NO];
    self.themeStatus.textColor = [NSColor secondaryLabelColor];

    NSStackView *stack = [NSStackView stackViewWithViews:@[
        intro, macTitle, macNote, macGrid, phoneTitle, phoneNote, phoneGrid, self.themeStatus
    ]];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.spacing = 6;
    [view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:view.topAnchor constant:12],
        [stack.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-16],
        [stack.bottomAnchor constraintEqualToAnchor:view.bottomAnchor constant:-12],
        [macGrid.widthAnchor constraintLessThanOrEqualToAnchor:stack.widthAnchor],
        [phoneGrid.widthAnchor constraintLessThanOrEqualToAnchor:stack.widthAnchor]
    ]];
    return view;
}

- (NSView *)wifiTabView {
    NSView *view = [[NSView alloc] init];

    NSTextField *intro = [self label:@"Mark the Wi-Fi networks you trust. When this Mac joins one, MacSide starts the server automatically." size:13 bold:NO];
    self.currentSSIDLabel = [self label:@"Current Wi-Fi: none" size:14 bold:YES];

    self.safeNetworksPopup = [[MacSidePopUpButton alloc] init];
    self.safeNetworksPopup.translatesAutoresizingMaskIntoConstraints = NO;
    [self.safeNetworksPopup addItemsWithTitles:@[@"No networks marked safe"]];
    [self.safeNetworksPopup.widthAnchor constraintGreaterThanOrEqualToConstant:240].active = YES;

    NSButton *mark = [self button:@"Mark current network safe" action:@selector(markCurrentNetworkSafe)];
    NSButton *forget = [self button:@"Forget selected network" action:@selector(removeSelectedSafeNetwork)];
    NSButton *refresh = [self button:@"Refresh Wi-Fi" action:@selector(refreshWiFiState)];
    NSStackView *buttons = [NSStackView stackViewWithViews:@[mark, forget, refresh]];
    buttons.translatesAutoresizingMaskIntoConstraints = NO;
    buttons.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    buttons.spacing = 8;
    [self markWrappableRow:buttons];

    self.autoStartSafeWiFiButton = [self button:@"Auto-start the server on safe Wi-Fi" action:@selector(toggleAutoStartSafeWiFi:)];
    self.autoStartSafeWiFiButton.buttonType = NSButtonTypeSwitch;
    self.safeWiFiStatus = [self label:@"" size:12 bold:NO];
    NSTextField *note = [self label:@"If you press Stop, the server stays stopped until you leave and rejoin that network." size:11 bold:NO];
    note.textColor = [NSColor secondaryLabelColor];

    NSStackView *stack = [NSStackView stackViewWithViews:@[
        intro, self.currentSSIDLabel, self.safeNetworksPopup, buttons,
        self.autoStartSafeWiFiButton, self.safeWiFiStatus, note
    ]];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.spacing = 12;
    [view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:view.topAnchor constant:16],
        [stack.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-16],
        [buttons.widthAnchor constraintEqualToAnchor:stack.widthAnchor]
    ]];
    return [self scrollableTabView:view];
}

- (NSView *)guideTabView {
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 460, 360)];

    NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:view.bounds];
    scroll.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    scroll.hasVerticalScroller = YES;
    scroll.drawsBackground = NO;

    NSTextView *text = [[NSTextView alloc] initWithFrame:NSMakeRect(0, 0, 460, 360)];
    text.autoresizingMask = NSViewWidthSizable;
    text.editable = NO;
    text.selectable = YES;
    text.font = [NSFont systemFontOfSize:13];
    text.textContainerInset = NSMakeSize(8, 8);
    [text.textStorage setAttributedString:[self guideAttributedString]];
    self.guideTextView = text;
    scroll.documentView = text;
    [view addSubview:scroll];
    return view;
}

@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];

        // Spotlight can ask for another `open -n` while MacSide is already a
        // menu bar agent. Do not create a second status item; just activate the
        // existing instance and leave this short-lived duplicate.
        NSString *bundleIdentifier = [[NSBundle mainBundle] bundleIdentifier] ?: @"local.macside.app";
        NSRunningApplication *current = [NSRunningApplication currentApplication];
        NSArray<NSRunningApplication *> *running = [NSRunningApplication runningApplicationsWithBundleIdentifier:bundleIdentifier];
        for (NSRunningApplication *other in running) {
            if (other.processIdentifier == current.processIdentifier || other.isTerminated) {
                continue;
            }
            if (![other.bundleIdentifier isEqualToString:bundleIdentifier]) {
                continue;
            }
            [other activateWithOptions:NSApplicationActivateIgnoringOtherApps];
            return 0;
        }

        MacSideAppDelegate *delegate = [[MacSideAppDelegate alloc] init];
        app.delegate = delegate;
        // A menu bar agent: no Dock tile and no window until it is opened.
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        [app run];
        return 0;
    }
}
