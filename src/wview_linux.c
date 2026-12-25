// Linux WebKitGTK backend for wview (requires libwebkit2gtk-4.1-dev)
#include <gtk/gtk.h>
#include <webkit2/webkit2.h>
#include <stdio.h>
#include <string.h>

int main(int argc, char *argv[]) {
    if (argc >= 2 && (strcmp(argv[1], "-h") == 0 || strcmp(argv[1], "--help") == 0)) {
        printf("wview 0.1.0 - Ultra-light native WebView shell (Linux WebKitGTK)\n\n");
        printf("Usage:\n  wview [file.html] [--title \"Window Title\"]\n");
        return 0;
    }
    if (argc >= 2 && (strcmp(argv[1], "-v") == 0 || strcmp(argv[1], "--version") == 0)) {
        printf("wview 0.1.0\n");
        return 0;
    }
    gtk_init(&argc, &argv);
    GtkWidget *win = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_default_size(GTK_WINDOW(win), 820, 620);
    gtk_window_set_title(GTK_WINDOW(win), "wview");
    g_signal_connect(win, "destroy", G_CALLBACK(gtk_main_quit), NULL);
    WebKitWebView *web = WEBKIT_WEB_VIEW(webkit_web_view_new());
    gtk_container_add(GTK_CONTAINER(win), GTK_WIDGET(web));
    if (argc >= 2 && argv[1][0] != '-') {
        char uri[1024];
        snprintf(uri, sizeof(uri), "file://%s", argv[1]);
        webkit_web_view_load_uri(web, uri);
    } else {
        webkit_web_view_load_html(web, "<h1>wview (Linux WebKitGTK)</h1>", NULL);
    }
    gtk_widget_show_all(win);
    gtk_main();
    return 0;
}
