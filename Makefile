.DEFAULT_GOAL := help
.DELETE_ON_ERROR:

PYTHON ?= python3
NODE ?= node
# Steam's embedded browser can already be listening on 8080 on Steam Deck.
PORT ?= 8000

PROJECT := $(CURDIR)/game
GODOT_LAUNCHER := sh tools/run-godot.sh
WEB_DIR := build/godot
WEB_FILES := $(addprefix $(WEB_DIR)/,index.html index.js index.wasm index.pck)
GODOT_INPUTS := tools/run-godot.sh game/export_presets.cfg game/project.godot \
                $(wildcard game/*.tscn game/*.gd game/art/*.png game/art/*.import game/audio/*.ogg game/audio/*.import game/qa/*.gd)
PAGES_DIR := build/pages
RELEASE_DIR := build/release
LINUX_ZIP := $(RELEASE_DIR)/after-class-linux-x86_64.zip
WINDOWS_ZIP := $(RELEASE_DIR)/after-class-windows-x86_64.zip
MACOS_ZIP := $(RELEASE_DIR)/after-class-macos-universal.zip
DESKTOP_INPUTS := $(GODOT_INPUTS) tools/desktop_notices.py LICENSE dist/GODOT_LICENSE.txt dist/GODOT_COPYRIGHT.txt

HOST_OS := $(shell uname -s)
HOST_ARCH := $(shell uname -m)
ifeq ($(HOST_OS):$(HOST_ARCH),Linux:x86_64)
RUN_ZIP := $(LINUX_ZIP)
RUN_EXE := after-class-linux-x86_64
else ifeq ($(HOST_OS),Darwin)
RUN_ZIP := $(MACOS_ZIP)
RUN_EXE := After Class.app/Contents/MacOS/After Class
else ifneq ($(filter MINGW% MSYS% CYGWIN%,$(HOST_OS)),)
RUN_ZIP := $(WINDOWS_ZIP)
RUN_EXE := after-class-windows-x86_64.exe
endif

.PHONY: help run run-desktop editor web wasm serve-web serve-arcade site serve-site pages release-assets desktop assets \
        test test-arcade test-matrix test-audio test-godot test-pages

help:
	@printf '%s\n' \
	  'make run          Play natively without opening the editor' \
	  'make run-desktop  Build if needed and play the packaged desktop release' \
	  'make editor       Open the Godot editor' \
	  'make web          Export Godot to WebAssembly in build/godot/ (alias: wasm)' \
	  'make serve-web    Build and serve the WebAssembly export' \
	  'make serve-arcade Serve the lightweight Canvas game' \
	  'make site         Build the hosted Godot pack and reusable source ZIP' \
	  'make serve-site   Build and preview the publishable site in dist/' \
	  'make pages        Stage the self-contained GitHub Pages site in build/pages/' \
	  'make test-pages   Build and smoke-test the staged site under /school-game/' \
	  'make release-assets  Smoke-test the site and write Web and source ZIPs' \
	  'make desktop      Export Linux, Windows and macOS ZIPs to build/release/' \
	  'make assets       Rebuild the HD pixel art and original soundtrack' \
	  'make test         Run the Canvas matrix, media checks, and Godot playthrough' \
	  'make test-arcade  Run the quick Canvas playthrough' \
	  'make test-matrix  Run all Canvas classroom × input combinations' \
	  'make test-audio   Test sound playback wiring and shared media' \
	  'make test-godot   Run the headless Godot playthrough' \
	  '' \
	  'Overrides: GODOT=/path/to/godot NODE=/path/to/node PYTHON=python3 PORT=8001' \
	  'Startup options: make run-desktop ARGS="--fullscreen --no-sound"'

run:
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

editor:
	$(GODOT_LAUNCHER) --editor --path "$(PROJECT)"

wasm: web

web: $(WEB_FILES)

$(WEB_FILES) &: Makefile $(GODOT_INPUTS)
	mkdir -p "$(WEB_DIR)"
	$(GODOT_LAUNCHER) --headless --path "$(PROJECT)" --export-release Web "$(CURDIR)/$(WEB_DIR)/index.html"

serve-web: web
	@printf '%s\n' 'Open http://127.0.0.1:$(PORT)/ in your browser.'
	"$(PYTHON)" -m http.server "$(PORT)" --bind 127.0.0.1 --directory "$(WEB_DIR)"

serve-arcade:
	@printf '%s\n' 'Open http://127.0.0.1:$(PORT)/ in your browser.'
	"$(PYTHON)" -m http.server "$(PORT)" --bind 127.0.0.1 --directory dist/play

site:
	"$(PYTHON)" tools/pack-godot.py
	"$(PYTHON)" tools/package_source.py

serve-site: site
	@printf '%s\n' 'Open http://127.0.0.1:$(PORT)/ in your browser.'
	"$(PYTHON)" -m http.server "$(PORT)" --bind 127.0.0.1 --directory dist

pages: web
	"$(PYTHON)" tools/package_source.py
	rm -rf "$(PAGES_DIR)"
	mkdir -p "$(PAGES_DIR)/godot" "$(PAGES_DIR)/play"
	cp dist/index.html dist/after-class-source.zip dist/GODOT_LICENSE.txt dist/GODOT_COPYRIGHT.txt LICENSE "$(PAGES_DIR)/"
	cp -R "$(WEB_DIR)/." "$(PAGES_DIR)/godot/"
	cp -R dist/play/. "$(PAGES_DIR)/play/"

test-pages: pages
	"$(PYTHON)" tests/test-pages.py "$(PAGES_DIR)"

release-assets: test-pages
	mkdir -p "$(RELEASE_DIR)"
	cp "$(PAGES_DIR)/after-class-source.zip" "$(RELEASE_DIR)/"
	cd "$(PAGES_DIR)" && "$(PYTHON)" -m zipfile -c ../release/after-class-web.zip index.html godot play after-class-source.zip LICENSE GODOT_LICENSE.txt GODOT_COPYRIGHT.txt

desktop:
	$(MAKE) --no-print-directory "$(LINUX_ZIP)"
	$(MAKE) --no-print-directory "$(WINDOWS_ZIP)"
	$(MAKE) --no-print-directory "$(MACOS_ZIP)"

$(LINUX_ZIP): DESKTOP_PRESET := Linux
$(WINDOWS_ZIP): DESKTOP_PRESET := Windows Desktop
$(MACOS_ZIP): DESKTOP_PRESET := macOS

# Godot's desktop ZIP exports share a temporary staging directory for the project.
$(LINUX_ZIP) $(WINDOWS_ZIP) $(MACOS_ZIP): $(DESKTOP_INPUTS)
	mkdir -p "$(@D)"
	rm -f "$@"
	$(GODOT_LAUNCHER) --headless --path "$(PROJECT)" --export-release "$(DESKTOP_PRESET)" "$(abspath $@)"
	"$(PYTHON)" tools/desktop_notices.py "$@"

assets:
	"$(PYTHON)" tools/draw_art.py
	"$(PYTHON)" tools/draw_people.py
	"$(PYTHON)" tools/make_audio.py

test: test-matrix test-audio test-godot

test-arcade:
	"$(NODE)" tests/playthrough.mjs

test-matrix:
	"$(NODE)" tests/playthrough.mjs --matrix

test-audio:
	"$(NODE)" tests/audio.mjs

test-godot:
	sh tests/run-godot-test.sh
