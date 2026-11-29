#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>

// Native MacSide control panel. The Python server and all project files live
// inside this app bundle under Resources/MacSide. User state lives in
// ~/Library/Application Support/MacSide/state so updates never erase it.

@interface MacSideAppDelegate : NSObject <NSApplicationDelegate, NSTableViewDataSource, NSTableViewDelegate>

@property (nonatomic, strong) NSWindow *window;
@property (nonatomic, strong) NSTabView *tabs;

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
@property (nonatomic, strong) NSButton *installUpdateButton;
@property (nonatomic, strong) NSButton *autoUpdateButton;

@property (nonatomic, strong) NSTextView *brewCommandsView;
@property (nonatomic, strong) NSTextView *brewLogView;

@property (nonatomic, strong) NSTask *serverTask;
@property (nonatomic, strong) NSPipe *serverPipe;
@property (nonatomic, assign) BOOL tokenVisible;
@property (nonatomic, assign) BOOL autoInstallAfterCheck;
@property (nonatomic, copy) NSString *currentHost;
@property (nonatomic, copy) NSString *currentPort;

@end

@implementation MacSideAppDelegate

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
    [self buildWindow];
    [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
    [self refreshConnectionInfo];
    [self reloadDevices];
    [self updateVersionLabel];
    [self updateButtons];

    if ([[NSUserDefaults standardUserDefaults] boolForKey:@"MacSideAutoUpdate"]) {
        [self performSelector:@selector(autoUpdate) withObject:nil afterDelay:1.5];
    }
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    (void)notification;
    [self stopServer];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    (void)sender;
    return YES;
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
    self.setupURLField.stringValue = url;
    [self updateTokenDisplay];
    self.qrView.image = [self qrImageForString:url];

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
    pipe.fileHandleForReading.readabilityHandler = ^(NSFileHandle *handle) {
        NSData *data = [handle availableData];
        if (!data.length) {
            return;
        }
        NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf appendTextView:weakSelf.logView string:text];
        });
    };
    [task setTerminationHandler:^(NSTask *finished) {
        (void)finished;
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            strongSelf.serverPipe.fileHandleForReading.readabilityHandler = nil;
            strongSelf.serverPipe = nil;
            strongSelf.serverTask = nil;
            [strongSelf appendTextView:strongSelf.logView string:@"\nMacSide server stopped.\n"];
            [strongSelf updateButtons];
            [strongSelf refreshConnectionInfo];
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
    self.startButton.enabled = self.serverTask ? NO : YES;
    self.stopButton.enabled = self.serverTask ? YES : NO;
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

- (void)checkHelpers {
    NSString *brewfile = [[self runtimePath] stringByAppendingPathComponent:@"Brewfile"];
    NSString *command = [NSString stringWithFormat:
        @"if ! command -v brew >/dev/null 2>&1; then "
        @"echo 'Homebrew is not installed.'; "
        @"echo 'Install it with:'; "
        @"echo '/bin/bash -c \"$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\"'; "
        @"exit 1; fi; brew bundle check --file %@",
        [self shellQuote:brewfile]];
    [self setBrewLog:@"Checking optional helpers...\n"];
    [self runCommandAsync:@"/bin/zsh" arguments:@[@"-c", command]
               completion:^(NSString *output, NSInteger status) {
                   NSString *head = status == 0 ? @"Optional helpers are installed.\n" : @"Some optional helpers are missing.\n";
                   [self setBrewLog:[head stringByAppendingString:output]];
               }];
}

- (void)installHelpers {
    NSString *script = [[self runtimePath] stringByAppendingPathComponent:@"scripts/install-helpers.sh"];
    [self setBrewLog:@"Installing optional helpers from Brewfile...\n"];
    [self runCommandAsync:@"/bin/zsh" arguments:@[script]
               completion:^(NSString *output, NSInteger status) {
                   NSString *head = status == 0 ? @"Helper install finished.\n" : @"Helper install reported a problem.\n";
                   [self setBrewLog:[head stringByAppendingString:output]];
               }];
}

- (void)copyBrewCommand {
    NSString *command = @"brew install blueutil switchaudio-osx qrencode";
    NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
    [pasteboard clearContents];
    [pasteboard setString:command forType:NSPasteboardTypeString];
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
    NSButton *button = [[NSButton alloc] init];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.title = title;
    button.bezelStyle = NSBezelStyleRounded;
    button.target = self;
    button.action = action;
    button.font = [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
    return button;
}

- (NSTextView *)textView:(NSString *)text editable:(BOOL)editable {
    NSTextView *view = [[NSTextView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    view.editable = editable;
    view.selectable = YES;
    view.font = [NSFont monospacedSystemFontOfSize:12 weight:NSFontWeightRegular];
    view.string = text ?: @"";
    return view;
}

- (NSScrollView *)scrollForTextView:(NSTextView *)textView {
    NSScrollView *scroll = [[NSScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.hasVerticalScroller = YES;
    scroll.borderType = NSBezelBorder;
    scroll.documentView = textView;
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

- (void)setUpdateLog:(NSString *)string {
    [self setTextView:self.updateLogView string:string];
}

- (void)appendUpdateLog:(NSString *)string {
    [self appendTextView:self.updateLogView string:string];
}

- (void)setBrewLog:(NSString *)string {
    [self setTextView:self.brewLogView string:string];
}

- (void)updateServerStatus:(NSString *)string {
    self.serverStatus.stringValue = string;
    self.headerStatus.stringValue = string;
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
    return [alert runModal] == NSAlertFirstButtonReturn;
}

- (void)showAlert:(NSString *)title message:(NSString *)message {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = title;
    alert.informativeText = message;
    [alert addButtonWithTitle:@"OK"];
    [alert runModal];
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

#pragma mark - Window construction

- (void)buildWindow {
    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(80, 80, 940, 720)
                                                   styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable
                                                     backing:NSBackingStoreBuffered
                                                       defer:NO];
    window.title = @"MacSide";
    window.minSize = NSMakeSize(780, 580);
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

    NSStackView *top = [NSStackView stackViewWithViews:@[heading, controls]];
    top.translatesAutoresizingMaskIntoConstraints = NO;
    top.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    top.alignment = NSLayoutAttributeCenterY;
    top.distribution = NSStackViewDistributionFill;

    self.tabs = [[NSTabView alloc] init];
    self.tabs.translatesAutoresizingMaskIntoConstraints = NO;
    [self addTab:@"Server" view:[self serverTabView]];
    [self addTab:@"Devices" view:[self devicesTabView]];
    [self addTab:@"Updates" view:[self updatesTabView]];
    [self addTab:@"Helpers" view:[self helpersTabView]];

    [content addSubview:top];
    [content addSubview:self.tabs];
    [NSLayoutConstraint activateConstraints:@[
        [top.topAnchor constraintEqualToAnchor:content.topAnchor constant:16],
        [top.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [top.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],
        [self.tabs.topAnchor constraintEqualToAnchor:top.bottomAnchor constant:14],
        [self.tabs.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [self.tabs.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],
        [self.tabs.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-20]
    ]];

    self.autoUpdateButton.state = [[NSUserDefaults standardUserDefaults] boolForKey:@"MacSideAutoUpdate"] ? NSControlStateValueOn : NSControlStateValueOff;
}

- (void)addTab:(NSString *)title view:(NSView *)view {
    NSTabViewItem *item = [[NSTabViewItem alloc] initWithIdentifier:title];
    item.label = title;
    item.view = view;
    [self.tabs addTabViewItem:item];
}

- (NSView *)serverTabView {
    NSView *view = [[NSView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;

    self.serverStatus = [self label:@"Preparing token..." size:13 bold:NO];
    NSTextField *urlLabel = [self label:@"Setup URL" size:12 bold:YES];
    self.setupURLField = [self field:@""];
    NSButton *copyURL = [self button:@"Copy URL" action:@selector(copySetupURL)];
    NSButton *open = [self button:@"Open" action:@selector(openPanel)];
    NSStackView *urlRow = [NSStackView stackViewWithViews:@[urlLabel, self.setupURLField, copyURL, open]];
    urlRow.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    urlRow.alignment = NSLayoutAttributeCenterY;
    urlRow.spacing = 8;
    [urlLabel.widthAnchor constraintEqualToConstant:72].active = YES;

    NSTextField *tokenLabel = [self label:@"Master token" size:12 bold:YES];
    self.tokenField = [self field:@""];
    self.revealButton = [self button:@"Reveal" action:@selector(toggleToken)];
    NSButton *copyToken = [self button:@"Copy token" action:@selector(copyToken)];
    NSStackView *tokenRow = [NSStackView stackViewWithViews:@[tokenLabel, self.tokenField, self.revealButton, copyToken]];
    tokenRow.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    tokenRow.alignment = NSLayoutAttributeCenterY;
    tokenRow.spacing = 8;
    [tokenLabel.widthAnchor constraintEqualToConstant:72].active = YES;

    self.qrView = [[NSImageView alloc] init];
    self.qrView.translatesAutoresizingMaskIntoConstraints = NO;
    self.qrView.imageScaling = NSImageScaleProportionallyUpOrDown;
    [self.qrView.widthAnchor constraintEqualToConstant:210].active = YES;
    [self.qrView.heightAnchor constraintEqualToConstant:210].active = YES;

    NSTextField *qrNote = [self label:@"Scan with the phone camera. Keep this on a trusted Wi-Fi only." size:12 bold:NO];
    qrNote.textColor = [NSColor secondaryLabelColor];
    NSStackView *qrColumn = [NSStackView stackViewWithViews:@[self.qrView, qrNote]];
    qrColumn.orientation = NSUserInterfaceLayoutOrientationVertical;
    qrColumn.alignment = NSLayoutAttributeCenterX;
    qrColumn.spacing = 8;

    NSTextField *logLabel = [self label:@"Server output" size:12 bold:YES];
    self.logView = [self textView:@"" editable:NO];
    NSScrollView *logScroll = [self scrollForTextView:self.logView];
    [logScroll.heightAnchor constraintGreaterThanOrEqualToConstant:170].active = YES;

    NSStackView *stack = [NSStackView stackViewWithViews:@[self.serverStatus, urlRow, tokenRow, qrColumn, logLabel, logScroll]];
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
    return view;
}

- (NSView *)devicesTabView {
    NSView *view = [[NSView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;

    NSTextField *intro = [self label:@"Devices with approved access can control this Mac. Pending requests wait here." size:13 bold:NO];
    self.approveDeviceButton = [self button:@"Approve device" action:@selector(approveSelectedDevice)];
    self.removeDeviceButton = [self button:@"Remove device" action:@selector(removeSelectedDevice)];
    NSButton *refresh = [self button:@"Refresh" action:@selector(reloadDevices)];
    NSStackView *buttons = [NSStackView stackViewWithViews:@[refresh, self.approveDeviceButton, self.removeDeviceButton]];
    buttons.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    buttons.spacing = 8;

    self.deviceTable = [[NSTableView alloc] init];
    self.deviceTable.translatesAutoresizingMaskIntoConstraints = NO;
    self.deviceTable.rowHeight = 28;
    self.deviceTable.usesAlternatingRowBackgroundColors = YES;
    self.deviceTable.dataSource = self;
    self.deviceTable.delegate = self;
    for (NSString *identifier in @[@"status", @"name", @"device", @"added"]) {
        NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:identifier];
        column.title = [identifier capitalizedString];
        column.width = [identifier isEqualToString:@"name"] ? 240 : 140;
        [self.deviceTable addTableColumn:column];
    }
    NSScrollView *tableScroll = [[NSScrollView alloc] init];
    tableScroll.translatesAutoresizingMaskIntoConstraints = NO;
    tableScroll.hasVerticalScroller = YES;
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
    return view;
}

- (NSView *)updatesTabView {
    NSView *view = [[NSView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;

    self.currentVersionLabel = [self label:@"Installed version: ?" size:14 bold:YES];
    self.latestVersionLabel = [self label:@"Latest version: not checked" size:13 bold:NO];
    NSButton *check = [self button:@"Check for updates" action:@selector(checkForUpdates)];
    self.installUpdateButton = [self button:@"Install update" action:@selector(installUpdateButtonPressed)];
    self.installUpdateButton.enabled = NO;
    self.autoUpdateButton = [[NSButton alloc] init];
    self.autoUpdateButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.autoUpdateButton.title = @"Update automatically when MacSide opens";
    self.autoUpdateButton.buttonType = NSButtonTypeSwitch;
    self.autoUpdateButton.target = self;
    self.autoUpdateButton.action = @selector(toggleAutoUpdate);

    NSStackView *buttons = [NSStackView stackViewWithViews:@[check, self.installUpdateButton, self.autoUpdateButton]];
    buttons.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    buttons.spacing = 12;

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
    return view;
}

- (NSView *)helpersTabView {
    NSView *view = [[NSView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;

    NSTextField *intro = [self label:@"Optional helpers add Bluetooth switching, audio output switching, and QR in the terminal." size:13 bold:NO];
    NSTextField *commandLabel = [self label:@"Install commands" size:12 bold:YES];
    NSString *brewfile = [[self runtimePath] stringByAppendingPathComponent:@"Brewfile"];
    NSString *commands = [NSString stringWithFormat:
        @"brew install blueutil switchaudio-osx qrencode\nbrew bundle --file %@\n\nHomebrew (if needed):\n/bin/bash -c \"$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\"",
        brewfile];
    self.brewCommandsView = [self textView:commands editable:NO];
    NSScrollView *commandScroll = [self scrollForTextView:self.brewCommandsView];
    [commandScroll.heightAnchor constraintEqualToConstant:120].active = YES;

    NSButton *check = [self button:@"Check helpers" action:@selector(checkHelpers)];
    NSButton *install = [self button:@"Install helpers" action:@selector(installHelpers)];
    NSButton *copy = [self button:@"Copy brew command" action:@selector(copyBrewCommand)];
    NSStackView *buttons = [NSStackView stackViewWithViews:@[check, install, copy]];
    buttons.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    buttons.spacing = 8;

    NSTextField *logLabel = [self label:@"Helper output" size:12 bold:YES];
    self.brewLogView = [self textView:@"" editable:NO];
    NSScrollView *logScroll = [self scrollForTextView:self.brewLogView];
    [logScroll.heightAnchor constraintGreaterThanOrEqualToConstant:220].active = YES;

    NSStackView *stack = [NSStackView stackViewWithViews:@[intro, commandLabel, commandScroll, buttons, logLabel, logScroll]];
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
    return view;
}

@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        MacSideAppDelegate *delegate = [[MacSideAppDelegate alloc] init];
        app.delegate = delegate;
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        [app run];
        return 0;
    }
}
