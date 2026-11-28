#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

// Tiny universal launcher for PhoneSide.app.
//
// The real logic stays in PhoneSideLauncher.sh (a resource inside the bundle).
// Using a compiled main executable lets the app be Developer ID signed and
// notarized; Apple's notary service does not accept shell scripts as code.

static void ShowAlert(NSString *message)
{
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:@"PhoneSide could not start"];
    [alert setInformativeText:message];
    [alert addButtonWithTitle:@"OK"];
    [alert runModal];
}

int main(int argc, const char *argv[])
{
    @autoreleasepool {
        NSBundle *bundle = [NSBundle mainBundle];
        NSString *script = [[bundle resourcePath]
            stringByAppendingPathComponent:@"PhoneSideLauncher.sh"];
        NSFileManager *files = [NSFileManager defaultManager];

        if (![files fileExistsAtPath:script]) {
            ShowAlert([NSString stringWithFormat:@"Missing launcher script: %@", script]);
            return 1;
        }

        NSTask *task = [[NSTask alloc] init];
        [task setLaunchPath:@"/bin/zsh"];
        [task setArguments:@[ script ]];

        @try {
            [task launch];
        } @catch (NSException *error) {
            ShowAlert([error reason] ?: @"Could not run /bin/zsh.");
            return 1;
        }

        [task waitUntilExit];
        return [task terminationStatus];
    }
}
