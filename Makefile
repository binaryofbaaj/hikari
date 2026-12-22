SWIFTC ?= xcrun swiftc
PREFIX ?= $(HOME)/.local
export MACOSX_DEPLOYMENT_TARGET = 13.0
COMMON = -swift-version 5 -O -parse-as-library -module-cache-path .build/module-cache
SOURCES := $(wildcard Sources/*.swift)

.build/hikari: $(SOURCES) Makefile
	@mkdir -p .build
	$(SWIFTC) -target $(shell uname -m)-apple-macosx$(MACOSX_DEPLOYMENT_TARGET) $(COMMON) $(SOURCES) -o $@

# One binary for Apple Silicon and Intel Macs, packaged as the installer expects.
.PHONY: dist install uninstall
dist: $(SOURCES) Makefile
	@mkdir -p .build/universal
	$(SWIFTC) -target arm64-apple-macosx$(MACOSX_DEPLOYMENT_TARGET) $(COMMON) $(SOURCES) -o .build/universal/hikari-arm64
	$(SWIFTC) -target x86_64-apple-macosx$(MACOSX_DEPLOYMENT_TARGET) $(COMMON) $(SOURCES) -o .build/universal/hikari-x86_64
	lipo -create .build/universal/hikari-arm64 .build/universal/hikari-x86_64 -output .build/universal/hikari
	codesign --force --sign - .build/universal/hikari
	@rm -rf dist && mkdir -p dist/hikari/bin && cp .build/universal/hikari dist/hikari/bin/
	tar -czf dist/hikari-macos.tar.gz -C dist hikari
	@shasum -a 256 dist/hikari-macos.tar.gz

install: .build/hikari
	mkdir -p "$(PREFIX)/bin"
	cp .build/hikari "$(PREFIX)/bin/hikari"
	@echo "Installed: $(PREFIX)/bin/hikari"

uninstall:
	rm -f "$(PREFIX)/bin/hikari"
