.DEFAULT_GOAL := help
.DELETE_ON_ERROR:

PYTHON ?= python3
# Steam's embedded browser can already be listening on 8080 on Steam Deck.
PORT ?= 8000

PROJECT := $(CURDIR)/game
GODOT_LAUNCHER := sh tools/run-godot.sh
WEB_DIR := build/godot
WEB_FILES := $(addprefix $(WEB_DIR)/,index.html index.js index.wasm index.pck index.png \
             index.icon.png index.apple-touch-icon.png index.audio.worklet.js index.audio.position.worklet.js)
GODOT_INPUTS := tools/run-godot.sh game/export_presets.cfg game/project.godot \
                $(shell find game -path game/.godot -prune -o -type f -print | sort)
PAGES_DIR := build/pages
RELEASE_DIR := build/release
LINUX_ZIP := $(RELEASE_DIR)/after-class-linux-x86_64.zip
WINDOWS_ZIP := $(RELEASE_DIR)/after-class-windows-x86_64.zip
MACOS_ZIP := $(RELEASE_DIR)/after-class-macos-universal.zip
DESKTOP_INPUTS := $(GODOT_INPUTS) tools/desktop_notices.py LICENSE dist/GODOT_LICENSE.txt dist/GODOT_COPYRIGHT.txt
PICKER_DIR := build/launcher
PICKER := $(PICKER_DIR)/after-class-picker
PICKER_INPUTS := $(shell find launcher/ui -path launcher/ui/.godot -prune -o -type f -print)

HOST_OS := $(shell uname -s)
HOST_ARCH := $(shell uname -m)
ifeq ($(HOST_OS):$(HOST_ARCH),Linux:x86_64)
RUN_ZIP := $(LINUX_ZIP)
RUN_EXE := after-class-linux-x86_64
STEAM_PLATFORM := linux
else ifeq ($(HOST_OS),Darwin)
RUN_ZIP := $(MACOS_ZIP)
RUN_EXE := After Class.app/Contents/MacOS/After Class
else ifneq ($(filter MINGW% MSYS% CYGWIN%,$(HOST_OS)),)
RUN_ZIP := $(WINDOWS_ZIP)
RUN_EXE := after-class-windows-x86_64.exe
STEAM_PLATFORM := windows
endif

STEAM_ARGS = --exe "build/steam/$(STEAM_PLATFORM)/$(RUN_EXE)" \
             --steam-root "$(STEAM_ROOT)" --steam-user-id "$(STEAM_USER_ID)"

.PHONY: help run run-desktop editor web wasm serve-web site serve-site pages release-assets desktop assets import \
        steam-add steam-remove test test-godot test-pages test-web-audio test-web-touch test-matrix test-steam \
        linux launcher-package test-launcher

help:
	@printf '%s\n' \
	  'make run          Play natively without opening the editor' \
	  'make run-desktop  Build if needed and play the packaged desktop release' \
	  'make steam-add    Build if needed and add After Class to Steam on Deck or Windows' \
	  'make steam-remove Remove the Steam shortcut without removing the build or saves' \
	  'make editor       Open the Godot editor' \
	  'make web          Export Godot to WebAssembly in build/godot/ (alias: wasm)' \
	  'make serve-web    Build and serve the WebAssembly export' \
	  'make site         Build and stage the publishable site' \
	  'make serve-site   Build and preview the publishable site' \
	  'make pages        Stage the self-contained GitHub Pages site in build/pages/' \
	  'make test-pages   Build and smoke-test the staged site under /school-game/' \
	  'make test-web-audio  Check music playback in the staged site using Chromium' \
	  'make test-web-touch  Play the Web export with two fingers at three phone sizes' \
	  'make release-assets  Smoke-test the site and write Web and source ZIPs' \
	  'make desktop      Export Linux, Windows and macOS ZIPs to build/release/' \
	  'make linux        Export only the native Linux game used for Deck playtests' \
	  'make launcher-package  Build the standalone Steam Deck launcher and installer ZIP' \
	  'make test-launcher  Exercise launch, install, update and offline behavior' \
	  'make assets       Rebuild the HD pixel art and original soundtrack' \
	  'make test         Run the headless Godot playthrough and media checks' \
	  'make test-matrix  Run every classroom with keyboard, touch and gamepad' \
	  'make test-godot   Run the headless Godot playthrough' \
	  'make test-steam   Test Steam shortcuts without touching your Steam library' \
	  '' \
	  'Overrides: GODOT=/path/to/godot PYTHON=python3 PORT=8001' \
	  'Startup options: make run-desktop ARGS="--fullscreen --no-sound"'

run: import
	$(GODOT_LAUNCHER) --path "$(PROJECT)" -- $(ARGS)

run-desktop: $(RUN_ZIP)
ifeq ($(RUN_ZIP),)
	@printf '%s\n' 'No desktop package for $(HOST_OS) $(HOST_ARCH).' >&2; exit 1
else
	@set -eu; \
	stage=$$(mktemp -d "$(abspath $(RELEASE_DIR)/..)/desktop-run.XXXXXX"); \
	trap 'rm -rf -- "$$stage"' EXIT; \
	unzip -q "$(RUN_ZIP)" -d "$$stage"; \
	"$$stage/$(RUN_EXE)" $(GODOT_ARGS) -- $(ARGS)
endif

ifeq ($(STEAM_PLATFORM),)
steam-add steam-remove:
	@printf '%s\n' 'Steam shortcuts are supported on Linux x86-64 (Steam Deck) and Windows (MSYS2).' >&2; exit 1
else
steam-add: $(RUN_ZIP)
	"$(PYTHON)" tools/steam_shortcut.py add $(STEAM_ARGS) --archive "$(RUN_ZIP)"

steam-remove:
	"$(PYTHON)" tools/steam_shortcut.py remove $(STEAM_ARGS)
endif

editor:
	$(GODOT_LAUNCHER) --editor --path "$(PROJECT)"

wasm: web

web: $(WEB_FILES)

$(WEB_FILES) &: Makefile $(GODOT_INPUTS) | import
	mkdir -p "$(WEB_DIR)"
	$(GODOT_LAUNCHER) --headless --path "$(PROJECT)" --export-release Web "$(CURDIR)/$(WEB_DIR)/index.html"

serve-web: web
	@printf '%s\n' 'Open http://127.0.0.1:$(PORT)/ in your browser.'
	"$(PYTHON)" -m http.server "$(PORT)" --bind 127.0.0.1 --directory "$(WEB_DIR)"

import:
	$(GODOT_LAUNCHER) --headless --path "$(PROJECT)" --editor --import

site: pages

serve-site: pages
	@printf '%s\n' 'Open http://127.0.0.1:$(PORT)/ in your browser.'
	"$(PYTHON)" -m http.server "$(PORT)" --bind 127.0.0.1 --directory "$(PAGES_DIR)"

pages: web
	"$(PYTHON)" tools/package_source.py
	rm -rf "$(PAGES_DIR)"
	mkdir -p "$(PAGES_DIR)/godot"
	cp dist/index.html dist/after-class-source.zip dist/GODOT_LICENSE.txt dist/GODOT_COPYRIGHT.txt LICENSE "$(PAGES_DIR)/"
	cp -R "$(WEB_DIR)/." "$(PAGES_DIR)/godot/"

test-pages: pages
	"$(PYTHON)" tests/test-pages.py "$(PAGES_DIR)"

test-web-audio: pages
	"$(PYTHON)" tests/test-web-audio.py "$(PAGES_DIR)"

test-web-touch: pages
	"$(PYTHON)" tests/test-web-touch.py "$(PAGES_DIR)"

test-steam:
	"$(PYTHON)" tests/test-steam.py

test-launcher: test-steam
	"$(PYTHON)" tests/test-launcher-service.py
	"$(PYTHON)" tests/test-launcher-handoff.py
	"$(PYTHON)" tests/test-launcher-ui.py

release-assets: test-pages
	mkdir -p "$(RELEASE_DIR)"
	cp "$(PAGES_DIR)/after-class-source.zip" "$(RELEASE_DIR)/"
	cd "$(PAGES_DIR)" && "$(PYTHON)" -m zipfile -c ../release/after-class-web.zip index.html godot after-class-source.zip LICENSE GODOT_LICENSE.txt GODOT_COPYRIGHT.txt

linux: $(LINUX_ZIP)

launcher-package: $(PICKER) $(PICKER).pck
	"$(PYTHON)" tools/package_launcher.py

$(PICKER) $(PICKER).pck &: $(PICKER_INPUTS) tools/run-godot.sh
	mkdir -p "$(PICKER_DIR)"
	$(GODOT_LAUNCHER) --headless --path launcher/ui --editor --import
	$(GODOT_LAUNCHER) --headless --path launcher/ui --export-release Linux "$(abspath $(PICKER))"

desktop:
	$(MAKE) --no-print-directory "$(LINUX_ZIP)"
	$(MAKE) --no-print-directory "$(WINDOWS_ZIP)"
	$(MAKE) --no-print-directory "$(MACOS_ZIP)"

$(LINUX_ZIP): DESKTOP_PRESET := Linux
$(WINDOWS_ZIP): DESKTOP_PRESET := Windows Desktop
$(MACOS_ZIP): DESKTOP_PRESET := macOS

# Godot's desktop ZIP exports share a temporary staging directory for the project.
$(LINUX_ZIP) $(WINDOWS_ZIP) $(MACOS_ZIP): $(DESKTOP_INPUTS) | import
	@set -eu; \
	mkdir -p "$(@D)"; \
	stage=$$(mktemp -d "$(abspath $(@D))/.desktop-export.XXXXXX"); \
	trap 'rm -rf -- "$$stage"' EXIT; \
	$(GODOT_LAUNCHER) --headless --path "$(PROJECT)" --export-release "$(DESKTOP_PRESET)" "$$stage/$(@F)"; \
	"$(PYTHON)" tools/desktop_notices.py "$$stage/$(@F)"; \
	mv -f -- "$$stage/$(@F)" "$@"

assets:
	"$(PYTHON)" tools/draw_art.py
	"$(PYTHON)" tools/draw_people.py
	"$(PYTHON)" tools/draw_icon.py
	"$(PYTHON)" tools/make_audio.py


test: test-godot

test-godot: import
	sh tests/run-godot-test.sh

test-matrix: import
	sh tests/run-godot-test.sh --qa-keyboard
	sh tests/run-godot-test.sh --qa-touch
	sh tests/run-godot-test.sh --qa-gamepad
