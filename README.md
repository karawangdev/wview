<p align="center">
  <img src="assets/wview-logo.svg?v=2" width="430" alt="wview — KarawangDev" />
</p>

# wview

Ultra-light native WebView shell for the **KarawangDev** ecosystem (Wang & Kara).

No Chromium bundle. No Node.js. No Cargo. Uses the OS native WebView (`WKWebView` on macOS) so desktop apps and digital twins stay around **`~51 KB`** on disk and compile in **~1.2 seconds**.

## Architecture

```text
[HTML/CSS/JS] ── window.wview.invoke(cmd, arg) ──▶ [wview (WKWebView)] ──▶ [Native / Wang Backend]
                                               ◀── Promise resolve(val) ──
```

- Built-in handlers: `ping` → `pong`, `version` → `wview 0.1.0`, `echo` → echoes `arg`.
- Any other command is emitted to `stdout` as line-delimited JSON (`{"id":"...","cmd":"...","arg":"..."}`) so a Wang or CLI backend can consume it directly.

## Status
- **v0.1.0** — macOS (`WKWebView` + `Cocoa`) shell with JS ↔ native Promise bridge (`examples/bridge_demo.html`).
- **Roadmap:**
  - Single-binary embedded HTML/CSS/JS assets
  - Backend-to-JS event push (for live sensor streams)
  - OS native APIs (file picker, tray icon, clipboard, notifications)
  - Linux (`WebKitGTK`) and Windows (`WebView2`) backends

## Quick Start

```bash
make
make test
./wview examples/bridge_demo.html --title "wview Bridge Demo"
```

Or open a **Kara Digital Twin**:

```bash
karac emit-twin greenhouse.kr > twin.html
./wview twin.html --title "Kara Digital Twin"
```

## Benchmarks (Apple Silicon macOS)

![wview benchmarks](assets/benchmarks.svg)

Measured head-to-head on this Apple Silicon Mac running the exact same [`examples/greenhouse_app.html`](examples/greenhouse_app.html):

| Metric | `wview` | Tauri v2 | Electron |
| :--- | :--- | :--- | :--- |
| **Disk binary / dist** | **`67 KB`** (`0.067 MB`) | `6.00 MB` (`6,294,568 B`, `89×`) | `259 MB` (`3,865×`) |
| **Clean build / setup** | **`1.27 s`** | `57.3 s` (377 crates) + `17.3 s` link | `23 s` (`npm` + download) |
| **Main process live RSS** | **`71.0 MB`** (`72,736 KB`) | `78.7 MB` (`80,608 KB`) | `95.4 MB` |
| **Runtime dependency** | OS `Cocoa` + `WebKit` | OS `WebKit` + Rust runtime | Bundled Chromium + Node.js |

> **Honest note:** `wview` and Tauri both spawn macOS `WebKit` helper processes (`WebContent` + `GPU`) while rendering. Winning on binary size and build speed does not yet mean production parity — cross-platform (`WebKitGTK`, `WebView2`), event push, tray/menu/notifications, IPC permissions, and hot-reload remain on the roadmap.

## License
MIT
