// Windows WebView2 skeleton for wview (requires WebView2 SDK on Windows).
#include <stdio.h>
#include <string.h>

int main(int argc, char *argv[]) {
    if (argc >= 2 && (strcmp(argv[1], "-h") == 0 || strcmp(argv[1], "--help") == 0)) {
        printf("wview 0.1.0 - Ultra-light native WebView shell (Windows WebView2 skeleton)\n");
        printf("Usage:\n  wview [file.html] [--title \"Window Title\"] [--backend <bin>] [--allow fs,dialog,net]\n");
        return 0;
    }
    if (argc >= 2 && (strcmp(argv[1], "-v") == 0 || strcmp(argv[1], "--version") == 0)) {
        printf("wview 0.1.0\n");
        return 0;
    }
    fprintf(stderr, "wview: Windows WebView2 runtime not yet linked in this build.\n");
    return 1;
}
