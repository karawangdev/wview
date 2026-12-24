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

Measured live opening `examples/bridge_demo.html`:

| Metric | Value |
| :--- | :--- |
| Binary size (stripped) | **`51.0 KB`** |
| Clean compile time | **`1.24 s`** |
| Main `wview` process RSS | **`71.3 MB`** |
| Total live RSS (incl. WebKit helpers) | **`~129.6 MB`** |

> **Honest limitation:** Because `wview` uses the OS `WKWebView`, live RAM includes macOS WebKit helper processes (`WebContent` + `GPU`). It is far smaller on disk and faster to compile than Electron/Tauri, though not as low-RAM as a pure GPU/native toolkit without WebKit.

## License
MIT
