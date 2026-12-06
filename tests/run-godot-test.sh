#!/bin/sh
# Linux / Steam Deck Desktop Mode. Give tests a throwaway save directory.
set -eu
project_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
test_data=$(mktemp -d)
trap 'rm -rf -- "$test_data"' EXIT
XDG_DATA_HOME="$test_data" AFTER_CLASS_GODOT_TEST=1 sh "$project_dir/tools/run-godot.sh" \
    --headless --path "$project_dir/game" --fixed-fps 60 -- --agent-qa
