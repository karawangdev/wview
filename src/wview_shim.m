#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

@interface WViewShimDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, strong) NSWindow *window;
@property (nonatomic, strong) NSString *titleText;
@property (nonatomic, strong) NSString *htmlPath;
@end

@implementation WViewShimDelegate
- (void)applicationDidFinishLaunching:(NSNotification *)n {
    NSRect frame = NSMakeRect(0, 0, 820, 620);
    self.window = [[NSWindow alloc] initWithContentRect:frame
                                              styleMask:(NSWindowStyleMaskTitled |
                                                         NSWindowStyleMaskClosable |
                                                         NSWindowStyleMaskResizable)
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];
    [self.window setTitle:self.titleText ?: @"wview (driven by Wang)"];
    WKWebView *web = [[WKWebView alloc] initWithFrame:frame];
    NSString *html = self.htmlPath
        ? [NSString stringWithContentsOfFile:self.htmlPath encoding:NSUTF8StringEncoding error:nil]
        : nil;
    if (!html) html = @"<h1 style='font-family:system-ui;padding:2rem'>Hello from Wang + wview!</h1>";
    [web loadHTMLString:html baseURL:nil];
    [self.window setContentView:web];
    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
}
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender { return YES; }
@end

long long wview_open(const char *title, const char *html_path) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        WViewShimDelegate *d = [[WViewShimDelegate alloc] init];
        d.titleText = title ? [NSString stringWithUTF8String:title] : @"wview";
        d.htmlPath = html_path ? [NSString stringWithUTF8String:html_path] : nil;
        [NSApp setDelegate:d];
        [NSApp run];
    }
    return 0;
}
