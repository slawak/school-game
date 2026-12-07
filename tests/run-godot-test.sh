#!/bin/sh
# Linux / Steam Deck Desktop Mode. Give tests a throwaway save directory.
set -eu
project_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
test_data=$(mktemp -d)
trap 'rm -rf -- "$test_data"' EXIT
log="$test_data/playthrough.log"
status=0
XDG_DATA_HOME="$test_data" AFTER_CLASS_GODOT_TEST=1 sh "$project_dir/tools/run-godot.sh" \
    --headless --path "$project_dir/game" --fixed-fps 60 --quit-after 90000 -- --agent-qa "$@" >"$log" 2>&1 || status=$?
cat "$log"
if [ "$status" -ne 0 ] || ! grep -Fxq 'PASS all' "$log" || grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then
    exit 1
fi


# The playthrough deliberately disables normal saves. Exercise real loading/reset
# separately in the isolated user directory, once in the mixed-input run.
if [ "$#" -eq 0 ]; then
    status=0
    XDG_DATA_HOME="$test_data" AFTER_CLASS_GODOT_TEST=1 sh "$project_dir/tools/run-godot.sh" \
        --headless --path "$project_dir/game" --script res://qa/saved_campaign.gd \
        --quit-after 120 -- --isolated-save-fixture >"$log" 2>&1 || status=$?
    cat "$log"
    if [ "$status" -ne 0 ] || ! grep -Fq 'PASS isolated legacy saves' "$log" || grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then
        exit 1
    fi

    status=0
    XDG_DATA_HOME="$test_data" AFTER_CLASS_GODOT_TEST=1 sh "$project_dir/tools/run-godot.sh" \
        --headless --path "$project_dir/game" --fixed-fps 60 --quit-after 3500 \
        --script res://qa/boss_drills.gd >"$log" 2>&1 || status=$?
    cat "$log"
    if [ "$status" -ne 0 ] || ! grep -Fq 'PASS four distinct boss hazards' "$log" || grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then
        exit 1
    fi
fi
