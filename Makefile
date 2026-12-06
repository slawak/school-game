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
WEB_INPUTS := Makefile tools/run-godot.sh game/export_presets.cfg game/project.godot \
              $(wildcard game/*.tscn game/*.gd game/art/*.png game/art/*.import game/qa/*.gd)

.PHONY: help run editor web wasm serve-web serve-arcade site serve-site test test-arcade test-matrix test-godot

help:
	@printf '%s\n' \
	  'make run          Play natively without opening the editor' \
	  'make editor       Open the Godot editor' \
	  'make web          Export Godot to WebAssembly in build/godot/ (alias: wasm)' \
	  'make serve-web    Build and serve the WebAssembly export' \
	  'make serve-arcade Serve the lightweight Canvas game' \
	  'make site         Build the hosted Godot pack and reusable source ZIP' \
	  'make serve-site   Build and preview the publishable site in dist/' \
	  'make test         Run the full Canvas matrix and headless Godot playthrough' \
	  'make test-arcade  Run the quick Canvas playthrough' \
	  'make test-matrix  Run all Canvas classroom × input combinations' \
	  'make test-godot   Run the headless Godot playthrough' \
	  '' \
	  'Overrides: GODOT=/path/to/godot NODE=/path/to/node PYTHON=python3 PORT=8001'

run:
	$(GODOT_LAUNCHER) --path "$(PROJECT)"

editor:
	$(GODOT_LAUNCHER) --editor --path "$(PROJECT)"

wasm: web

web: $(WEB_FILES)

$(WEB_FILES) &: $(WEB_INPUTS)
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

test: test-matrix test-godot

test-arcade:
	"$(NODE)" tests/playthrough.mjs

test-matrix:
	"$(NODE)" tests/playthrough.mjs --matrix

test-godot:
	sh tests/run-godot-test.sh
