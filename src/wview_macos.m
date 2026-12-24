#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

@interface WViewAppDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, strong) NSWindow *window;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) NSString *htmlPath;
@property (nonatomic, strong) NSString *titleText;
@end

@implementation WViewAppDelegate
- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    NSRect frame = NSMakeRect(0, 0, 820, 620);
    self.window = [[NSWindow alloc] initWithContentRect:frame
                                              styleMask:(NSWindowStyleMaskTitled |
                                                         NSWindowStyleMaskClosable |
                                                         NSWindowStyleMaskMiniaturizable |
                                                         NSWindowStyleMaskResizable)
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];
    [self.window setTitle:self.titleText ?: @"wview"];
    self.webView = [[WKWebView alloc] initWithFrame:frame];

    NSString *html = nil;
    if (self.htmlPath) {
        html = [NSString stringWithContentsOfFile:self.htmlPath encoding:NSUTF8StringEncoding error:nil];
    }
    if (!html) {
        html = @"<!doctype html><html><body style='font-family:system-ui;background:#0f172a;color:#e2e8f0;padding:2rem'><h1>wview</h1><p>Ultra-light native WebView shell for KarawangDev.</p></body></html>";
    }
    NSURL *baseURL = self.htmlPath ? [NSURL fileURLWithPath:[self.htmlPath stringByDeletingLastPathComponent]] : nil;
    [self.webView loadHTMLString:html baseURL:baseURL];
    [self.window setContentView:self.webView];
    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    return YES;
}
@end

int main(int argc, const char *argv[]) {
    if (argc >= 2 && (strcmp(argv[1], "-h") == 0 || strcmp(argv[1], "--help") == 0)) {
        printf("wview 0.1.0 - Ultra-light native WebView shell\n\n");
        printf("Usage:\n");
        printf("  wview [file.html] [--title \"Window Title\"]\n");
        return 0;
    }
    if (argc >= 2 && (strcmp(argv[1], "-v") == 0 || strcmp(argv[1], "--version") == 0)) {
        printf("wview 0.1.0\n");
        return 0;
    }

    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        WViewAppDelegate *delegate = [[WViewAppDelegate alloc] init];
        for (int i = 1; i < argc; i++) {
            if (strcmp(argv[i], "--title") == 0 && i + 1 < argc) {
                delegate.titleText = [NSString stringWithUTF8String:argv[++i]];
            } else if (argv[i][0] != '-') {
                delegate.htmlPath = [NSString stringWithUTF8String:argv[i]];
            }
        }
        [NSApp setDelegate:delegate];
        [NSApp run];
    }
    return 0;
}
