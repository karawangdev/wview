PREFIX ?= $(HOME)/.local/bin

.PHONY: all build install test clean

all: build

build:
	clang -O2 -fobjc-arc src/wview_macos.m -framework Cocoa -framework WebKit -o wview
	strip wview

install: build
	mkdir -p $(PREFIX)
	cp wview $(PREFIX)/wview

test: build
	./wview --version | grep -q "wview 0.1.0"
	./wview --help | grep -q "Usage:"
	@echo "PASS: wview smoke test"

clean:
	rm -f wview
