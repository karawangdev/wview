#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>
#if __has_include("embedded_html.h")
#import "embedded_html.h"
#endif

@interface WViewAppDelegate : NSObject <NSApplicationDelegate, WKScriptMessageHandler>
@property (nonatomic, strong) NSWindow *window;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) NSString *htmlPath;
@property (nonatomic, strong) NSString *titleText;
@property (nonatomic, strong) NSString *allowCaps;
@property (nonatomic, strong) NSString *backendPath;
@property (nonatomic, strong) NSTask *backendTask;
@property (nonatomic, strong) NSPipe *backendIn;
@property (nonatomic, strong) NSPipe *backendOut;
@end

@implementation WViewAppDelegate
- (BOOL)hasCap:(NSString *)cap {
    if (!self.allowCaps || self.allowCaps.length == 0) return YES;
    NSArray *parts = [self.allowCaps componentsSeparatedByString:@","];
    return [parts containsObject:cap];
}
- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message {
    if (![message.name isEqualToString:@"wview"] || ![message.body isKindOfClass:[NSDictionary class]]) return;
    NSDictionary *msg = (NSDictionary *)message.body;
    NSString *cid = [msg[@"id"] isKindOfClass:[NSString class]] ? msg[@"id"] : @"";
    NSString *cmd = [msg[@"cmd"] isKindOfClass:[NSString class]] ? msg[@"cmd"] : @"";
    NSString *arg = msg[@"arg"] ? [NSString stringWithFormat:@"%@", msg[@"arg"]] : @"";

    NSString *resp = nil;
    if ([cmd isEqualToString:@"ping"]) resp = @"pong";
    else if ([cmd isEqualToString:@"version"]) resp = @"wview 0.1.0";
    else if ([cmd isEqualToString:@"echo"]) resp = arg;
    else if ([cmd isEqualToString:@"clipboard_copy"]) {
        NSPasteboard *pb = [NSPasteboard generalPasteboard];
        [pb clearContents];
        [pb setString:arg forType:NSPasteboardTypeString];
        resp = @"ok";
    } else if ([cmd isEqualToString:@"clipboard_read"]) {
        NSString *s = [[NSPasteboard generalPasteboard] stringForType:NSPasteboardTypeString];
        resp = s ?: @"";
    } else if ([cmd isEqualToString:@"set_title"]) {
        [self.window setTitle:arg ?: @"wview"];
        resp = @"ok";
    } else if ([cmd isEqualToString:@"notify"]) {
        NSString *safeMsg = [arg stringByReplacingOccurrencesOfString:@"\"" withString:@"\\\""];
        NSString *script = [NSString stringWithFormat:@"display notification \"%@\" with title \"wview\"", safeMsg];
        NSTask *task = [[NSTask alloc] init];
        task.launchPath = @"/usr/bin/osascript";
        task.arguments = @[@"-e", script];
        @try { [task launch]; resp = @"ok"; } @catch (NSException *e) { resp = @"error"; }
    } else if ([cmd isEqualToString:@"open_url"]) {
        if (![self hasCap:@"net"]) {
            resp = @"denied:net";
        } else {
            NSURL *u = [NSURL URLWithString:arg];
            if (u) [[NSWorkspace sharedWorkspace] openURL:u];
            resp = u ? @"ok" : @"invalid_url";
        }
    } else if ([cmd isEqualToString:@"sys_info"]) {
        NSProcessInfo *pi = [NSProcessInfo processInfo];
        double ramGB = (double)pi.physicalMemory / (1024.0 * 1024.0 * 1024.0);
        resp = [NSString stringWithFormat:@"%lu cores · %.1f GB RAM · %@",
                (unsigned long)pi.processorCount, ramGB, pi.operatingSystemVersionString];
    } else if ([cmd isEqualToString:@"dialog_open"]) {
        if (![self hasCap:@"dialog"]) { resp = @"denied:dialog"; } else {
        NSOpenPanel *panel = [NSOpenPanel openPanel];
        [panel setCanChooseFiles:YES];
        [panel setCanChooseDirectories:NO];
        [panel setAllowsMultipleSelection:NO];
        resp = ([panel runModal] == NSModalResponseOK && panel.URL) ? panel.URL.path : @"";
        }
    } else if ([cmd isEqualToString:@"dialog_dir"]) {
        if (![self hasCap:@"dialog"]) { resp = @"denied:dialog"; } else {
        NSOpenPanel *panel = [NSOpenPanel openPanel];
        [panel setCanChooseFiles:NO];
        [panel setCanChooseDirectories:YES];
        [panel setAllowsMultipleSelection:NO];
        resp = ([panel runModal] == NSModalResponseOK && panel.URL) ? panel.URL.path : @"";
        }
    } else if ([cmd isEqualToString:@"dialog_save"]) {
        if (![self hasCap:@"dialog"]) { resp = @"denied:dialog"; } else {
        NSSavePanel *panel = [NSSavePanel savePanel];
        if (arg.length > 0) [panel setNameFieldStringValue:arg];
        resp = ([panel runModal] == NSModalResponseOK && panel.URL) ? panel.URL.path : @"";
        }
    } else if ([cmd isEqualToString:@"fs_read"]) {
        if (![self hasCap:@"fs"]) { resp = @"denied:fs"; } else {
        NSError *err = nil;
        NSString *content = [NSString stringWithContentsOfFile:arg encoding:NSUTF8StringEncoding error:&err];
        resp = content ?: [NSString stringWithFormat:@"error:%@", err.localizedDescription ?: @"read_failed"];
        }
    } else if ([cmd isEqualToString:@"fs_write"]) {
        if (![self hasCap:@"fs"]) { resp = @"denied:fs"; } else {
        NSRange sep = [arg rangeOfString:@"\n"];
        if (sep.location == NSNotFound) {
            resp = @"error:expected path\\ncontent";
        } else {
            NSString *fpath = [arg substringToIndex:sep.location];
            NSString *fbody = [arg substringFromIndex:sep.location + 1];
            NSError *err = nil;
            BOOL ok = [fbody writeToFile:fpath atomically:YES encoding:NSUTF8StringEncoding error:&err];
            resp = ok ? @"ok" : [NSString stringWithFormat:@"error:%@", err.localizedDescription ?: @"write_failed"];
        }
        }
    } else {
        NSString *line = [NSString stringWithFormat:@"{\"id\":\"%@\",\"cmd\":\"%@\",\"arg\":\"%@\"}\n", cid, cmd, arg];
        if (self.backendIn) {
            NSData *d = [line dataUsingEncoding:NSUTF8StringEncoding];
            @try { [[self.backendIn fileHandleForWriting] writeData:d]; } @catch (NSException *e) {}
            resp = @"forwarded";
        } else {
            fputs([line UTF8String], stdout);
            fflush(stdout);
            resp = [NSString stringWithFormat:@"unhandled:%@", cmd];
        }
    }

    NSString *safeResp = [[[[resp stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"]
                                 stringByReplacingOccurrencesOfString:@"'" withString:@"\\'"]
                                stringByReplacingOccurrencesOfString:@"\n" withString:@"\\n"]
                               stringByReplacingOccurrencesOfString:@"\r" withString:@"\\r"];
    NSString *js = [NSString stringWithFormat:@"window.__wview_resolve && window.__wview_resolve('%@','%@');", cid, safeResp];
    [self.webView evaluateJavaScript:js completionHandler:nil];
}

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

    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    WKUserContentController *ucc = [[WKUserContentController alloc] init];
    [ucc addScriptMessageHandler:self name:@"wview"];
    NSString *bridgeJS =
        @"window.__wview_pending={};window.__wview_listeners={};"
         "window.__wview_resolve=function(id,val){const r=window.__wview_pending[id];if(r){delete window.__wview_pending[id];r(val);}};"
         "window.__wview_emit=function(ev,val){(window.__wview_listeners[ev]||[]).forEach(fn=>fn(val));};"
         "window.wview={"
         "on:function(ev,fn){(window.__wview_listeners[ev]=window.__wview_listeners[ev]||[]).push(fn);},"
         "invoke:function(cmd,arg){return new Promise(function(resolve){"
         "const id=String(Date.now())+'_'+Math.random().toString(36).slice(2);"
         "window.__wview_pending[id]=resolve;"
         "window.webkit.messageHandlers.wview.postMessage({id:id,cmd:cmd,arg:arg===undefined?'':arg});"
         "});}};";
    WKUserScript *script = [[WKUserScript alloc] initWithSource:bridgeJS
                                                  injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                               forMainFrameOnly:YES];
    [ucc addUserScript:script];
    cfg.userContentController = ucc;

    self.webView = [[WKWebView alloc] initWithFrame:frame configuration:cfg];

    NSString *html = nil;
    if (self.htmlPath) {
        html = [NSString stringWithContentsOfFile:self.htmlPath encoding:NSUTF8StringEncoding error:nil];
    }
    if (!html) {
#ifdef WVIEW_EMBEDDED_HTML_H
        html = [NSString stringWithUTF8String:WVIEW_EMBEDDED_HTML];
#else
        html = @"<!doctype html><html><body style='font-family:system-ui;background:#0f172a;color:#e2e8f0;padding:2rem'><h1>wview</h1><p>Ultra-light native WebView shell for KarawangDev.</p></body></html>";
#endif
    }
    NSURL *baseURL = self.htmlPath ? [NSURL fileURLWithPath:[self.htmlPath stringByDeletingLastPathComponent]] : nil;
    [self.webView loadHTMLString:html baseURL:baseURL];
    [self.window setContentView:self.webView];
    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];

    if (self.backendPath && self.backendPath.length > 0) {
        self.backendIn = [NSPipe pipe];
        self.backendOut = [NSPipe pipe];
        self.backendTask = [[NSTask alloc] init];
        self.backendTask.launchPath = self.backendPath;
        self.backendTask.standardInput = self.backendIn;
        self.backendTask.standardOutput = self.backendOut;
        __weak typeof(self) weakSelf = self;
        self.backendOut.fileHandleForReading.readabilityHandler = ^(NSFileHandle *fh) {
            NSData *data = fh.availableData;
            if (data.length == 0) return;
            NSString *txt = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            if (!txt) return;
            NSString *esc = [[[[txt stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"]
                                    stringByReplacingOccurrencesOfString:@"'" withString:@"\\'"]
                                   stringByReplacingOccurrencesOfString:@"\n" withString:@"\\n"]
                                  stringByReplacingOccurrencesOfString:@"\r" withString:@"\\r"];
            dispatch_async(dispatch_get_main_queue(), ^{
                NSString *js = [NSString stringWithFormat:@"window.__wview_emit && window.__wview_emit('message','%@');", esc];
                [weakSelf.webView evaluateJavaScript:js completionHandler:nil];
            });
        };
        @try { [self.backendTask launch]; } @catch (NSException *e) {
            fprintf(stderr, "wview: failed to launch backend %s\n", [self.backendPath UTF8String]);
        }
    }
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    if (self.backendTask && self.backendTask.isRunning) {
        [self.backendTask terminate];
    }
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    return YES;
}
@end

int main(int argc, const char *argv[]) {
    if (argc >= 2 && (strcmp(argv[1], "-h") == 0 || strcmp(argv[1], "--help") == 0)) {
        printf("wview 0.1.0 - Ultra-light native WebView shell\n\n");
        printf("Usage:\n");
        printf("  wview [file.html] [--title \"Window Title\"] [--backend <bin>] [--allow fs,dialog,net]\n");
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
            } else if (strcmp(argv[i], "--backend") == 0 && i + 1 < argc) {
                delegate.backendPath = [NSString stringWithUTF8String:argv[++i]];
            } else if (strcmp(argv[i], "--allow") == 0 && i + 1 < argc) {
                delegate.allowCaps = [NSString stringWithUTF8String:argv[++i]];
            } else if (argv[i][0] != '-') {
                delegate.htmlPath = [NSString stringWithUTF8String:argv[i]];
            }
        }
        [NSApp setDelegate:delegate];
        [NSApp run];
    }
    return 0;
}
