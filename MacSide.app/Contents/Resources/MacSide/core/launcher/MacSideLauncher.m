// Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
// SPDX-License-Identifier: MIT
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

// Tiny universal launcher for MacSide.app.
//
// The real logic stays in MacSideLauncher.sh (a resource inside the bundle).
// Using a compiled main executable lets the app be Developer ID signed and
// notarized; Apple's notary service does not accept shell scripts as code.

static void ShowAlert(NSString *message)
{
    // The launcher is an accessory-less helper: make sure the alert is owned
    // by an active app instead of sitting unfocused behind the user's windows.
    [NSApp activateIgnoringOtherApps:YES];
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:@"MacSide could not start"];
    [alert setInformativeText:message];
    [alert addButtonWithTitle:@"OK"];
    [alert runModal];
}

int main(int argc, const char *argv[])
{
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        [app activateIgnoringOtherApps:YES];
        NSBundle *bundle = [NSBundle mainBundle];
        NSString *script = [[bundle resourcePath]
            stringByAppendingPathComponent:@"MacSideLauncher.sh"];
        NSFileManager *files = [NSFileManager defaultManager];

        if (![files fileExistsAtPath:script]) {
            ShowAlert([NSString stringWithFormat:@"Missing launcher script: %@", script]);
            return 1;
        }

        NSTask *task = [[NSTask alloc] init];
        [task setLaunchPath:@"/bin/zsh"];
        [task setArguments:@[ script ]];
        NSPipe *output = [NSPipe pipe];
        [task setStandardOutput:output];
        [task setStandardError:output];

        @try {
            [task launch];
        } @catch (NSException *error) {
            ShowAlert([error reason] ?: @"Could not run /bin/zsh.");
            return 1;
        }

        NSData *data = [[output fileHandleForReading] readDataToEndOfFile];
        [task waitUntilExit];
        NSInteger status = [task terminationStatus];
        if (status != 0) {
            NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
            NSArray<NSString *> *lines = [text componentsSeparatedByCharactersInSet:
                [NSCharacterSet newlineCharacterSet]];
            NSMutableArray *clean = [NSMutableArray array];
            for (NSString *line in lines) {
                NSString *trimmed = [line stringByTrimmingCharactersInSet:
                    [NSCharacterSet whitespaceAndNewlineCharacterSet]];
                if (trimmed.length) {
                    [clean addObject:trimmed];
                }
            }
            NSArray *last = [clean subarrayWithRange:NSMakeRange(
                clean.count > 3 ? clean.count - 3 : 0,
                clean.count > 3 ? 3 : clean.count)];
            NSString *detail = last.count ? [last componentsJoinedByString:@"\n"] : @"The launcher script exited without output.";
            NSLog(@"MacSide launcher failed (%ld): %@", (long)status, detail);
            ShowAlert(detail);
        }
        return (int)status;
    }
}
