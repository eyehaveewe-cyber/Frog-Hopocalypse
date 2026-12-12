#!/usr/bin/env bash
# Run each campaign test against its own empty profile. Never use a player's saves.
set -eu
project="$(cd "$(dirname "$0")/../game" && pwd)"
test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT
for test in mixed_bill mixed_crossing_routes mixed_tile_routes mixed_city_routes sideshow penny_pitch background_focus one_game level_rules prior_profile city_journey_progression; do
    mkdir "$test_root/$test"
    XDG_DATA_HOME="$test_root/$test" "${GODOT_BIN:-godot}" --headless --fixed-fps 60 --path "$project" --script "res://tests/$test.gd"
done
