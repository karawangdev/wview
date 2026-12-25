// Windows WebView2 host for wview with IPC command dispatcher (requires WebView2 SDK to link UI).
#include <stdio.h>
#include <string.h>

static int g_allow_fs = 0;
static int g_allow_dialog = 0;
static int g_allow_net = 0;

static void parse_allow(const char *list) {
    if (!list) return;
    if (strstr(list, "fs")) g_allow_fs = 1;
    if (strstr(list, "dialog")) g_allow_dialog = 1;
    if (strstr(list, "net")) g_allow_net = 1;
}

// Dispatches core wview IPC commands into a caller-supplied buffer.
int wview_dispatch_ipc(const char *cmd, const char *arg, char *out, size_t out_sz) {
    if (!cmd || !out || out_sz == 0) return -1;
    out[0] = '\0';
    if (strcmp(cmd, "ping") == 0) {
        snprintf(out, out_sz, "pong");
        return 0;
    }
    if (strcmp(cmd, "version") == 0) {
        snprintf(out, out_sz, "wview 0.1.0 (windows-webview2)");
        return 0;
    }
    if (strcmp(cmd, "echo") == 0) {
        snprintf(out, out_sz, "%s", arg ? arg : "");
        return 0;
    }
    if (strcmp(cmd, "sys_info") == 0) {
        snprintf(out, out_sz, "{\"os\":\"windows\",\"runtime\":\"webview2\"}");
        return 0;
    }
    if (strcmp(cmd, "fs_read") == 0 || strcmp(cmd, "fs_write") == 0) {
        if (!g_allow_fs) { snprintf(out, out_sz, "error:permission_denied:fs"); return 1; }
    }
    if (strcmp(cmd, "dialog_open") == 0 || strcmp(cmd, "dialog_dir") == 0 || strcmp(cmd, "dialog_save") == 0) {
        if (!g_allow_dialog) { snprintf(out, out_sz, "error:permission_denied:dialog"); return 1; }
    }
    if (strcmp(cmd, "open_url") == 0) {
        if (!g_allow_net) { snprintf(out, out_sz, "error:permission_denied:net"); return 1; }
    }
    snprintf(out, out_sz, "error:unsupported:%s", cmd);
    return 1;
}

int main(int argc, char *argv[]) {
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "-h") == 0 || strcmp(argv[i], "--help") == 0) {
            printf("wview 0.1.0 - Ultra-light native WebView shell (Windows WebView2)\n");
            printf("Usage:\n  wview [file.html] [--title \"Window Title\"] [--backend <bin>] [--allow fs,dialog,net]\n");
            return 0;
        }
        if (strcmp(argv[i], "-v") == 0 || strcmp(argv[i], "--version") == 0) {
            printf("wview 0.1.0\n");
            return 0;
        }
        if (strcmp(argv[i], "--allow") == 0 && i + 1 < argc) {
            parse_allow(argv[++i]);
        }
    }
    fprintf(stderr, "wview: Windows WebView2 runtime not yet linked in this build.\n");
    return 1;
}
