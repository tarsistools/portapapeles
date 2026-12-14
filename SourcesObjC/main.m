#import <Cocoa/Cocoa.h>
#import "PBAppDelegate.h"

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *application = [NSApplication sharedApplication];
        PBAppDelegate *delegate = [PBAppDelegate new];
        application.delegate = delegate;
        [application setActivationPolicy:NSApplicationActivationPolicyAccessory];
        [application run];
        (void)delegate;
    }
    return 0;
}
