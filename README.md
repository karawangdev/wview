# wview

Ultra-light native WebView shell for the **KarawangDev** ecosystem (Wang & Kara).

No Chromium bundle. No Node.js. No Cargo. Uses the OS native WebView (`WKWebView` on macOS) so desktop apps and digital twins stay around **`~50 KB`** and compile in under 1 second.

## Status
- **v0.1.0** — macOS (`WKWebView` + `Cocoa`) working shell (`wview [file.html] [--title "..."]`).
- Planned: bidirectional JSON JS ↔ Wang bridge, Linux (`WebKitGTK`), Windows (`WebView2`).

## Quick Start

```bash
make
make test
./wview path/to/index.html --title "Kara Digital Twin"
```

## Benchmarks (Apple Silicon macOS)
- Binary size (stripped): **`~50 KB`**
- Compile time: **`< 1s`**
- Runtime dependencies: OS `Cocoa` + `WebKit` only

## License
MIT
