#!/bin/bash
# Shipped caches (game/core/shipped_cache.gd): the voxel field, its terrain meshes, craft prefabs and inn volume of the default New
# Journey, baked once and packed into the game so a new player does not wait for them.
#   bash tools/ci/shipped_cache_check.sh           rebake into a scratch folder; fail if any byte differs from
#                                                  game/shipped_cache (the shipped caches are stale)
#   bash tools/ci/shipped_cache_check.sh --write   rebake into game/shipped_cache (after a wanted world change;
#                                                  bump CONTENT_VERSION in shipped_cache.gd when the content moved)
# Each bake runs in a fresh user folder, so no user:// cache is read. Needs $GODOT (gdrun.sh sets it) or godot.
# On the Windows PC run it through gdrun with GDRUN_KEEP_APPDATA=1 so the fresh APPDATA reaches Godot.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT_BIN="${GODOT:-godot}"
SHIP="$ROOT/game/shipped_cache"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/shipped_cache.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
OUT="$WORK/out"
[ "${1:-}" = "--write" ] && OUT="$SHIP"
mkdir -p "$WORK/user" "$OUT"

to_native() {  # Godot on Windows wants a Windows path in the environment
  if command -v cygpath > /dev/null 2>&1; then cygpath -m "$1"; else echo "$1"; fi
}

if [ "${1:-}" = "--write" ]; then
  # the room's generator first: its mark is part of the inn file's name (game/world/room_mark.gd)
  APPDATA="$(to_native "$WORK/user")" XDG_DATA_HOME="$WORK/user" \
    "$GODOT_BIN" --headless --path "$ROOT/game" --script res://tools/perf/mark_room.gd 2>&1 | grep -E "ROOM MARK|ERROR"
  [ "${PIPESTATUS[0]}" -eq 0 ] || { echo "shipped_cache_check: the room's mark could not be written"; exit 1; }
fi

APPDATA="$(to_native "$WORK/user")" XDG_DATA_HOME="$WORK/user" \
  REALM_BAKE_SHIPPED="$(to_native "$OUT")" REALM_NO_FIELD_CACHE="" \
  "$GODOT_BIN" --headless --path "$ROOT/game" --script res://tools/perf/bake_shipped_cache.gd 2>&1 | grep -E "BAKE|ERROR|SCRIPT ERROR" | head -40
rc=${PIPESTATUS[0]}
if [ "$rc" -ne 0 ]; then
  echo "shipped_cache_check: bake failed (exit $rc)"
  exit 1
fi
if [ "${1:-}" = "--write" ]; then
  echo "shipped_cache_check: wrote $(ls "$SHIP"/*.bin | wc -l) files, $(du -ck "$SHIP"/*.bin | tail -1 | cut -f1) KiB to game/shipped_cache"
  exit 0
fi
PY="${PYTHON:-python3}"
command -v "$PY" > /dev/null 2>&1 || PY=python
"$PY" - "$SHIP/manifest.json" "$OUT/manifest.json" <<'EOF'
import json, sys
want = json.load(open(sys.argv[1], encoding="utf-8"))
got = json.load(open(sys.argv[2], encoding="utf-8"))
bad = []
if want.get("content_version") != got.get("content_version"):
    bad.append("content_version %s shipped, %s in code" % (want.get("content_version"), got.get("content_version")))
wf, gf = want.get("files", {}), got.get("files", {})
for n in sorted(set(wf) | set(gf)):
    if n not in gf:
        bad.append("%s shipped but no longer made" % n)
    elif n not in wf:
        bad.append("%s made but not shipped" % n)
    elif wf[n]["sha256"] != gf[n]["sha256"]:
        bad.append("%s differs" % n)
print("shipped_cache_check: %d files, %d bytes shipped" % (len(wf), want.get("bytes", 0)))
if bad:
    print("shipped_cache_check: STALE -- rebake with tools/ci/shipped_cache_check.sh --write")
    for b in bad[:30]:
        print("  " + b)
    sys.exit(1)
print("shipped_cache_check: PASS (rebaked bytes equal the shipped ones)")
EOF
