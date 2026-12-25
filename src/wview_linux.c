// Linux WebKitGTK backend for wview (requires libwebkit2gtk-4.1-dev libgtk-3-dev)
#include <gtk/gtk.h>
#include <webkit2/webkit2.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static WebKitWebView *g_web = NULL;
static GtkWindow *g_win = NULL;

static void wview_reply(const char *id, const char *val) {
    if (!g_web || !id) return;
    gchar *js = g_strdup_printf("window.__wview_resolve && window.__wview_resolve('%s','%s');", id, val ? val : "");
    webkit_web_view_run_javascript(g_web, js, NULL, NULL, NULL);
    g_free(js);
}

static void on_wview_msg(WebKitUserContentManager *mgr, WebKitJavascriptResult *res, gpointer data) {
    (void)mgr; (void)data;
    JSCValue *val = webkit_javascript_result_get_js_value(res);
    if (!val || !jsc_value_is_object(val)) return;

    JSCValue *jid = jsc_value_object_get_property(val, "id");
    JSCValue *jcmd = jsc_value_object_get_property(val, "cmd");
    JSCValue *jarg = jsc_value_object_get_property(val, "arg");
    gchar *id = jsc_value_to_string(jid);
    gchar *cmd = jsc_value_to_string(jcmd);
    gchar *arg = jarg ? jsc_value_to_string(jarg) : g_strdup("");

    if (g_strcmp0(cmd, "ping") == 0) wview_reply(id, "pong");
    else if (g_strcmp0(cmd, "version") == 0) wview_reply(id, "wview 0.1.0");
    else if (g_strcmp0(cmd, "echo") == 0) wview_reply(id, arg);
    else if (g_strcmp0(cmd, "set_title") == 0) {
        if (g_win) gtk_window_set_title(g_win, arg);
        wview_reply(id, "ok");
    } else if (g_strcmp0(cmd, "clipboard_copy") == 0) {
        GtkClipboard *cb = gtk_clipboard_get(GDK_SELECTION_CLIPBOARD);
        gtk_clipboard_set_text(cb, arg, -1);
        wview_reply(id, "ok");
    } else if (g_strcmp0(cmd, "clipboard_read") == 0) {
        GtkClipboard *cb = gtk_clipboard_get(GDK_SELECTION_CLIPBOARD);
        gchar *txt = gtk_clipboard_wait_for_text(cb);
        wview_reply(id, txt ? txt : "");
        g_free(txt);
    } else if (g_strcmp0(cmd, "open_url") == 0) {
        g_app_info_launch_default_for_uri(arg, NULL, NULL);
        wview_reply(id, "ok");
    } else {
        printf("{\"id\":\"%s\",\"cmd\":\"%s\",\"arg\":\"%s\"}\n", id ? id : "", cmd ? cmd : "", arg ? arg : "");
        fflush(stdout);
        wview_reply(id, "forwarded");
    }

    g_free(id); g_free(cmd); g_free(arg);
    g_object_unref(jid); g_object_unref(jcmd);
    if (jarg) g_object_unref(jarg);
}

int main(int argc, char *argv[]) {
    if (argc >= 2 && (strcmp(argv[1], "-h") == 0 || strcmp(argv[1], "--help") == 0)) {
        printf("wview 0.1.0 - Ultra-light native WebView shell (Linux WebKitGTK)\n\n");
        printf("Usage:\n  wview [file.html] [--title \"Window Title\"] [--backend <bin>] [--allow fs,dialog,net]\n");
        return 0;
    }
    if (argc >= 2 && (strcmp(argv[1], "-v") == 0 || strcmp(argv[1], "--version") == 0)) {
        printf("wview 0.1.0\n");
        return 0;
    }

    const char *title = "wview";
    const char *html_path = NULL;
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--title") == 0 && i + 1 < argc) title = argv[++i];
        else if ((strcmp(argv[i], "--backend") == 0 || strcmp(argv[i], "--allow") == 0) && i + 1 < argc) i++;
        else if (!html_path && argv[i][0] != '-') html_path = argv[i];
    }

    gtk_init(&argc, &argv);
    GtkWidget *win = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    g_win = GTK_WINDOW(win);
    gtk_window_set_default_size(GTK_WINDOW(win), 820, 620);
    gtk_window_set_title(GTK_WINDOW(win), title);
    g_signal_connect(win, "destroy", G_CALLBACK(gtk_main_quit), NULL);

    WebKitUserContentManager *ucm = webkit_user_content_manager_new();
    webkit_user_content_manager_register_script_message_handler(ucm, "wview");
    g_signal_connect(ucm, "script-message-received::wview", G_CALLBACK(on_wview_msg), NULL);
    const char *bridge_js =
        "window.__wview_pending={};window.__wview_listeners={};"
        "window.__wview_resolve=function(id,val){const r=window.__wview_pending[id];if(r){delete window.__wview_pending[id];r(val);}};"
        "window.__wview_emit=function(ev,val){(window.__wview_listeners[ev]||[]).forEach(fn=>fn(val));};"
        "window.wview={on:function(ev,fn){(window.__wview_listeners[ev]=window.__wview_listeners[ev]||[]).push(fn);},"
        "invoke:function(cmd,arg){return new Promise(function(resolve){"
        "const id=String(Date.now())+'_'+Math.random().toString(36).slice(2);"
        "window.__wview_pending[id]=resolve;"
        "window.webkit.messageHandlers.wview.postMessage({id:id,cmd:cmd,arg:arg===undefined?'':arg});"
        "});}};";
    WebKitUserScript *script = webkit_user_script_new(
        bridge_js, WEBKIT_USER_CONTENT_INJECT_TOP_FRAME, WEBKIT_USER_SCRIPT_INJECT_AT_DOCUMENT_START, NULL, NULL);
    webkit_user_content_manager_add_script(ucm, script);

    WebKitWebView *web = WEBKIT_WEB_VIEW(webkit_web_view_new_with_user_content_manager(ucm));
    g_web = web;
    gtk_container_add(GTK_CONTAINER(win), GTK_WIDGET(web));
    if (html_path) {
        char uri[1024];
        snprintf(uri, sizeof(uri), "file://%s", html_path);
        webkit_web_view_load_uri(web, uri);
    } else {
        webkit_web_view_load_html(web, "<h1>wview (Linux WebKitGTK)</h1>", NULL);
    }
    gtk_widget_show_all(win);
    gtk_main();
    return 0;
}
