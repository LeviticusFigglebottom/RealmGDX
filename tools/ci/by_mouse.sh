#!/usr/bin/env bash
# A play-through of the town driver (game/tests/townlife/town_drive.gd) with every row of a card pressed by real mouse
# events, in a window of 1600x900 on a display of its own (software, nothing drawn: this proves the pointer, not the look).
#   bash tools/ci/by_mouse.sh res://tests/life/test_life_home_country.gd [-- args]
# GODOT names the binary; XDG_DATA_HOME is a fresh one unless set.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
GODOT="${GODOT:-${REALMGDX_CLOUD_CACHE:-/home/user/.cache/realmgdx-cloud}/godot/godot}"
s="$1"; shift
export XDG_DATA_HOME="${XDG_DATA_HOME:-$(mktemp -d)}" MOUSE=1
exec xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path game --audio-driver Dummy --rendering-driver opengl3 --rendering-method gl_compatibility --fixed-fps 60 --script "$s" "$@"
