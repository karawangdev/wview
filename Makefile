PREFIX ?= $(HOME)/.local/bin
APP_NAME ?= WView
HTML ?= examples/bridge_demo.html

.PHONY: all build embed bundle install test clean

all: build

build:
	clang -O2 -fobjc-arc src/wview_macos.m -framework Cocoa -framework WebKit -o wview
	strip wview

embed:
	python3 scripts/embed.py $(HTML) src/embedded_html.h
	$(MAKE) build

bundle: embed
	mkdir -p $(APP_NAME).app/Contents/MacOS $(APP_NAME).app/Contents/Resources
	cp wview $(APP_NAME).app/Contents/MacOS/$(APP_NAME)
	if [ -f assets/wview.icns ]; then cp assets/wview.icns $(APP_NAME).app/Contents/Resources/app.icns; fi
	printf '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0"><dict><key>CFBundleExecutable</key><string>%s</string><key>CFBundleIconFile</key><string>app.icns</string><key>CFBundleIdentifier</key><string>dev.karawang.wview</string><key>CFBundleName</key><string>%s</string><key>CFBundleVersion</key><string>0.1.0</string></dict></plist>\n' "$(APP_NAME)" "$(APP_NAME)" > $(APP_NAME).app/Contents/Info.plist
	@echo "Built bundle: $(APP_NAME).app"

install: build
	mkdir -p $(PREFIX)
	cp wview $(PREFIX)/wview

test: build
	./wview --version | grep -q "wview 0.1.0"
	./wview --help | grep -q "Usage:"
	@echo "PASS: wview smoke test"

clean:
	rm -rf wview src/embedded_html.h $(APP_NAME).app
