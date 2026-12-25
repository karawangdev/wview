#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

typedef const char *(*WViewWangCallback)(const char *cmd, const char *arg);
static WViewWangCallback g_wang_cb = NULL;

void wview_set_handler(WViewWangCallback cb) {
    g_wang_cb = cb;
}

@interface WViewShimDelegate : NSObject <NSApplicationDelegate, WKScriptMessageHandler>
@property (nonatomic, strong) NSWindow *window;
@property (nonatomic, strong) WKWebView *web;
@property (nonatomic, strong) NSString *titleText;
@property (nonatomic, strong) NSString *htmlPath;
@end

@implementation WViewShimDelegate
- (void)userContentController:(WKUserContentController *)uc
      didReceiveScriptMessage:(WKScriptMessage *)msg {
    if (![msg.name isEqualToString:@"wview"] || ![msg.body isKindOfClass:[NSDictionary class]]) return;
    NSDictionary *d = (NSDictionary *)msg.body;
    NSString *cmd = [d[@"cmd"] isKindOfClass:[NSString class]] ? d[@"cmd"] : @"";
    NSString *arg = [d[@"arg"] isKindOfClass:[NSString class]] ? d[@"arg"] : @"";
    NSString *reqId = [d[@"id"] isKindOfClass:[NSString class]] ? d[@"id"] : @"";

    NSString *resp = @"";
    if ([cmd isEqualToString:@"ping"]) {
        resp = @"pong";
    } else if ([cmd isEqualToString:@"version"]) {
        resp = @"wview 0.1.0 (wang-shim)";
    } else if (g_wang_cb) {
        const char *r = g_wang_cb([cmd UTF8String], [arg UTF8String]);
        resp = r ? [NSString stringWithUTF8String:r] : @"";
    }

    NSString *safe = [[[[resp stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"]
                              stringByReplacingOccurrencesOfString:@"\"" withString:@"\\\""]
                              stringByReplacingOccurrencesOfString:@"\n" withString:@"\\n"]
                              stringByReplacingOccurrencesOfString:@"\r" withString:@"\\r"];
    NSString *js = [NSString stringWithFormat:@"window.wview._resolve(\"%@\",\"%@\")", reqId, safe];
    [self.web evaluateJavaScript:js completionHandler:nil];
}

- (void)applicationDidFinishLaunching:(NSNotification *)n {
    (void)n;
    NSRect frame = NSMakeRect(0, 0, 820, 620);
    self.window = [[NSWindow alloc] initWithContentRect:frame
                                              styleMask:(NSWindowStyleMaskTitled |
                                                         NSWindowStyleMaskClosable |
                                                         NSWindowStyleMaskResizable)
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];
    [self.window setTitle:self.titleText ?: @"wview (driven by Wang)"];

    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    [cfg.userContentController addScriptMessageHandler:self name:@"wview"];
    NSString *bridge = @"window.wview={"
                       "_id:0,_cb:{},"
                       "_resolve(id,v){const f=this._cb[id];if(f){delete this._cb[id];f(v);}},"
                       "call(cmd,arg=''){return new Promise(r=>{const id=String(++this._id);this._cb[id]=r;"
                       "window.webkit.messageHandlers.wview.postMessage({id,cmd,arg:String(arg)});});}"
                       "};";
    WKUserScript *us = [[WKUserScript alloc] initWithSource:bridge
                                              injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                           forMainFrameOnly:YES];
    [cfg.userContentController addUserScript:us];

    self.web = [[WKWebView alloc] initWithFrame:frame configuration:cfg];
    NSString *html = self.htmlPath
        ? [NSString stringWithContentsOfFile:self.htmlPath encoding:NSUTF8StringEncoding error:nil]
        : nil;
    if (!html) html = @"<h1 style='font-family:system-ui;padding:2rem'>Hello from Wang + wview!</h1>";
    [self.web loadHTMLString:html baseURL:nil];
    [self.window setContentView:self.web];
    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
}
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender { (void)sender; return YES; }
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
