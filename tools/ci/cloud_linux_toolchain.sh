#!/usr/bin/env bash
# Linux headless toolchain for RealmGDX (cloud containers / Linux CI).
#
#   bash tools/ci/cloud_linux_toolchain.sh [--repo PATH] [--no-import] [--jobs N] [--force-rebuild]
#
# Idempotent and cached. From scratch it:
#   1. installs scons (pip) if missing,
#   2. clones godot-cpp at a pinned commit into the cache,
#   3. builds realm_voxel (gdx/), chronicle (chronicle/gdx/) and realm_figure (gdx_figure/) for linux.x86_64 template_debug
#      (only when the extension sources changed: outputs are keyed by a hash of src + SConstruct + api),
#   4. downloads the official Godot 4.8-beta5 Linux binary (SHA512 verified),
#   5. installs the three .so files into <repo>/game/bin,
#   6. runs `godot --headless --path game --import` and fails loudly on real errors,
#   7. prints the godot path and touches $CACHE/READY.
# Steps 1-4 touch the shared cache and run under flock($CACHE/toolchain.lock), so several worktrees
# may run this concurrently. Nothing is written into the repo except game/bin/*.so (gitignored) and
# Godot's own import cache (game/.godot, gitignored).
set -euo pipefail

CACHE="${REALMGDX_CLOUD_CACHE:-/home/user/.cache/realmgdx-cloud}"
GODOT_VERSION="4.8-beta5"
GODOT_ZIP="Godot_v${GODOT_VERSION}_linux.x86_64.zip"
GODOT_BASE_URL="https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}"
GODOT_CPP_URL="https://github.com/godotengine/godot-cpp"
# godot-cpp master commit "gdextension: Sync with upstream ... (4.8-beta5)"; its bundled
# extension_api-4-8.json is byte-identical to the repo's gdx/extension_api.json.
GODOT_CPP_COMMIT="c83a65144f01ad65b4fbbca76f1a4108d2fca1f2"
TARGET="template_debug"
BUILD_RECIPE_VERSION="1"   # bump to force every cached extension build to be redone

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"
DO_IMPORT=1
FORCE=0
JOBS="${JOBS:-$(nproc 2>/dev/null || echo 4)}"

while [ $# -gt 0 ]; do
  case "$1" in
    --repo) REPO="$(cd "$2" && pwd)"; shift 2 ;;
    --no-import) DO_IMPORT=0; shift ;;
    --jobs) JOBS="$2"; shift 2 ;;
    --force-rebuild) FORCE=1; shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

log() { echo "[toolchain] $*" >&2; }
die() { echo "[toolchain] ERROR: $*" >&2; exit 1; }

mkdir -p "$CACHE"
GODOT="$CACHE/godot/godot"

# ---------------------------------------------------------------------------------------------
# Shared cache section (serialised across worktrees)
# ---------------------------------------------------------------------------------------------
ensure_scons() {
  if command -v scons >/dev/null 2>&1; then return; fi
  log "installing scons (pip)"
  python3 -m pip install --quiet scons >/dev/null 2>&1 || pip install --quiet scons
  command -v scons >/dev/null 2>&1 || die "scons not on PATH after pip install"
}

ensure_godot_cpp() {
  local src="$CACHE/godot-cpp-src"
  if [ ! -d "$src/.git" ]; then
    log "cloning godot-cpp"
    rm -rf "$src.tmp"
    git clone --quiet "$GODOT_CPP_URL" "$src.tmp"
    mv "$src.tmp" "$src"
  fi
  if [ "$(git -C "$src" rev-parse HEAD)" != "$GODOT_CPP_COMMIT" ]; then
    git -C "$src" cat-file -e "$GODOT_CPP_COMMIT^{commit}" 2>/dev/null || git -C "$src" fetch --quiet origin
    git -C "$src" checkout --quiet --force "$GODOT_CPP_COMMIT"
  fi
}

ensure_godot() {
  if [ -x "$GODOT" ] && "$GODOT" --headless --version 2>/dev/null | grep -q '^4\.8\.beta5'; then return; fi
  log "downloading Godot $GODOT_VERSION"
  local dl="$CACHE/dl-godot.$$"
  rm -rf "$dl"; mkdir -p "$dl"
  curl -sSfL --retry 4 -o "$dl/$GODOT_ZIP" "$GODOT_BASE_URL/$GODOT_ZIP"
  if curl -sSfL --retry 4 -o "$dl/SHA512-SUMS.txt" "$GODOT_BASE_URL/SHA512-SUMS.txt"; then
    grep " $GODOT_ZIP\$" "$dl/SHA512-SUMS.txt" > "$dl/want.txt" || die "no checksum line for $GODOT_ZIP"
    (cd "$dl" && sha512sum -c --quiet want.txt) || die "SHA512 mismatch for $GODOT_ZIP"
    log "SHA512 verified"
  else
    log "WARNING: SHA512-SUMS.txt not available; checksum not verified"
  fi
  rm -rf "$CACHE/godot.new"; mkdir -p "$CACHE/godot.new"
  unzip -q -o "$dl/$GODOT_ZIP" -d "$CACHE/godot.new"
  local bin; bin="$(find "$CACHE/godot.new" -maxdepth 1 -type f -name 'Godot_v*linux.x86_64' | head -1)"
  [ -n "$bin" ] || die "Godot binary not found in $GODOT_ZIP"
  chmod +x "$bin"
  ln -sfn "$(basename "$bin")" "$CACHE/godot.new/godot"
  rm -rf "$CACHE/godot"; mv "$CACHE/godot.new" "$CACHE/godot"
  rm -rf "$dl"
  "$GODOT" --headless --version >/dev/null 2>&1 || die "downloaded Godot does not run"
}

# rsync -a --delete equivalent (rsync is not always installed); cp -p keeps mtimes.
mirror_dir() { rm -rf "$2"; mkdir -p "$(dirname "$2")"; cp -rp "$1" "$2"; }

# Hash every input of an extension build (file names + contents), plus the recipe identity.
inputs_hash() {
  local name="$1"; shift
  {
    echo "recipe=$BUILD_RECIPE_VERSION godot-cpp=$GODOT_CPP_COMMIT target=$TARGET name=$name cxx=$(g++ -dumpfullversion 2>/dev/null)"
    for p in "$@"; do
      if [ -d "$REPO/$p" ]; then
        (cd "$REPO" && find "$p" -type f \( -name '*.h' -o -name '*.hpp' -o -name '*.cpp' -o -name '*.inc' -o -name '*.c' \) -print0 \
          | LC_ALL=C sort -z | xargs -0 -r sha256sum)
      else
        (cd "$REPO" && sha256sum "$p")
      fi
    done
  } | sha256sum | cut -c1-16
}

# $1 name, $2 build workdir, $3 relative path of the scons output inside the workdir.
run_scons() {
  local name="$1" w="$2" out_rel="$3"
  if [ ! -d "$w/godot-cpp/.copied-$GODOT_CPP_COMMIT" ]; then
    log "$name: staging godot-cpp $GODOT_CPP_COMMIT"
    rm -rf "$w/godot-cpp"
    mkdir -p "$w/godot-cpp"
    (cd "$CACHE/godot-cpp-src" && git archive --format=tar HEAD) | tar -x -C "$w/godot-cpp"
    mkdir -p "$w/godot-cpp/.copied-$GODOT_CPP_COMMIT"
  fi
  # Wrap the repo SConstruct so godot-cpp objects are shared between both extensions (CacheDir).
  { echo "CacheDir(r'$CACHE/scons-cache')"; cat "$w/SConstruct.repo"; } > "$w/SConstruct"
  log "$name: scons -j$JOBS platform=linux target=$TARGET (log: $w/build.log)"
  local t0=$SECONDS
  if ! (cd "$w" && scons -j"$JOBS" platform=linux target="$TARGET" custom_api_file=extension_api.json > build.log 2>&1); then
    grep -E 'error|Error' "$w/build.log" | head -40 >&2 || true
    tail -20 "$w/build.log" >&2
    die "$name build failed"
  fi
  log "$name: built in $((SECONDS - t0)) s"
  [ -f "$w/$out_rel" ] || die "$name: expected output $w/$out_rel missing"
}

build_realm_voxel() {
  local so="realm_voxel.linux.$TARGET.x86_64.so"
  local h; h="$(inputs_hash realm_voxel gdx/src gdx/SConstruct gdx/extension_api.json)"
  local out="$CACHE/out/realm_voxel-$h/$so"
  if [ -f "$out" ] && [ "$FORCE" = 0 ]; then echo "$out"; return; fi
  local w="$CACHE/build/realm_voxel/w"
  mirror_dir "$REPO/gdx/src" "$w/src"
  cp -f "$REPO/gdx/SConstruct" "$w/SConstruct.repo"
  cp -f "$REPO/gdx/extension_api.json" "$w/extension_api.json"
  run_scons realm_voxel "$w" "../game_bin/$so"
  mkdir -p "$(dirname "$out")"
  cp -f "$w/../game_bin/$so" "$out.tmp" && mv -f "$out.tmp" "$out"
  echo "$out"
}

build_chronicle() {
  local so="chronicle.linux.$TARGET.x86_64.so"
  local h; h="$(inputs_hash chronicle chronicle/gdx/src chronicle/src chronicle/theme chronicle/cli/pool.h chronicle/gdx/SConstruct gdx/extension_api.json)"
  local out="$CACHE/out/chronicle-$h/$so"
  if [ -f "$out" ] && [ "$FORCE" = 0 ]; then echo "$out"; return; fi
  local w="$CACHE/build/chronicle/w"
  # Same staging as chronicle/gdx/build.sh (Windows/WSL).
  mirror_dir "$REPO/chronicle/gdx/src" "$w/src"
  rm -rf "$w/chronicle_src"; mkdir -p "$w/chronicle_src"
  find "$REPO/chronicle/src" -maxdepth 1 -type f \( -name '*.h' -o -name '*.cpp' \) -exec cp -p {} "$w/chronicle_src/" \;
  mirror_dir "$REPO/chronicle/theme" "$w/theme"
  sed "s#../src/##" "$REPO/chronicle/cli/pool.h" > "$w/chronicle_src/pool.h"
  cp -f "$REPO/chronicle/gdx/SConstruct" "$w/SConstruct.repo"
  cp -f "$REPO/gdx/extension_api.json" "$w/extension_api.json"
  run_scons chronicle "$w" "out/$so"
  mkdir -p "$(dirname "$out")"
  cp -f "$w/out/$so" "$out.tmp" && mv -f "$out.tmp" "$out"
  echo "$out"
}

build_realm_figure() {
  local so="realm_figure.linux.$TARGET.x86_64.so"
  local h; h="$(inputs_hash realm_figure gdx_figure/src gdx_figure/SConstruct gdx/extension_api.json)"
  local out="$CACHE/out/realm_figure-$h/$so"
  if [ -f "$out" ] && [ "$FORCE" = 0 ]; then echo "$out"; return; fi
  local w="$CACHE/build/realm_figure/w"
  mirror_dir "$REPO/gdx_figure/src" "$w/src"
  cp -f "$REPO/gdx_figure/SConstruct" "$w/SConstruct.repo"
  cp -f "$REPO/gdx/extension_api.json" "$w/extension_api.json"
  run_scons realm_figure "$w" "out/$so"
  mkdir -p "$(dirname "$out")"
  cp -f "$w/out/$so" "$out.tmp" && mv -f "$out.tmp" "$out"
  echo "$out"
}

for tool in git curl unzip g++ sha256sum sha512sum flock; do
  command -v "$tool" >/dev/null 2>&1 || die "required tool missing: $tool"
done

T_START=$SECONDS
exec 9>"$CACHE/toolchain.lock"
log "waiting for cache lock $CACHE/toolchain.lock"
flock -w 7200 9 || die "timed out waiting for $CACHE/toolchain.lock"
ensure_scons
ensure_godot_cpp
ensure_godot
RV_SO="$(build_realm_voxel)"
CH_SO="$(build_chronicle)"
RF_SO="$(build_realm_figure)"
flock -u 9
exec 9>&-
log "cache ready ($((SECONDS - T_START)) s): $RV_SO, $CH_SO, $RF_SO"

# ---------------------------------------------------------------------------------------------
# Per-checkout section
# ---------------------------------------------------------------------------------------------
GAME="$REPO/game"
[ -f "$GAME/project.godot" ] || die "$GAME/project.godot not found (use --repo PATH)"
mkdir -p "$GAME/bin"
for so in "$RV_SO" "$CH_SO" "$RF_SO"; do
  dst="$GAME/bin/$(basename "$so")"
  if ! cmp -s "$so" "$dst"; then cp -f "$so" "$dst.tmp.$$" && mv -f "$dst.tmp.$$" "$dst"; log "installed $dst"; fi
done

if [ "$DO_IMPORT" = 1 ]; then
  IMPORT_LOG="$GAME/.godot/cloud_import.log"
  mkdir -p "$GAME/.godot"
  log "importing project (godot --headless --path game --import; log: $IMPORT_LOG)"
  t0=$SECONDS
  set +e
  timeout 1800 "$GODOT" --headless --path "$GAME" --import > "$IMPORT_LOG" 2>&1
  rc=$?
  set -e
  log "import exit code $rc in $((SECONDS - t0)) s"
  # Real errors: the extensions did not load, a crash, or a hang. Per-file import warnings and
  # script errors of individual files are reported by the tests themselves, not here.
  if [ $rc -eq 124 ]; then die "import timed out (see $IMPORT_LOG)"; fi
  if [ $rc -ge 128 ]; then tail -30 "$IMPORT_LOG" >&2; die "import crashed with signal $((rc - 128))"; fi
  if grep -nE "GDExtension dynamic library not found|Can't open dynamic library|Can't open GDExtension dynamic library|Failed to load GDExtension|No GDExtension library found|Error loading extension" "$IMPORT_LOG" >&2; then
    die "a GDExtension failed to load during import (see $IMPORT_LOG)"
  fi
  if [ $rc -ne 0 ]; then
    # Godot 4.x `--import` can exit 1 after a successful import (e.g. a project that quits with
    # an error code from its autoloads); accept it when nothing above matched, but show the tail.
    log "WARNING: import exited $rc without an extension-load error; last lines:"
    tail -8 "$IMPORT_LOG" >&2
  fi
  # The import writes *.import / *.uid files the repo does not track (Godot regenerates them).
  # List them so nobody commits them by accident; nothing is deleted.
  GEN_LIST="$GAME/.godot/cloud_generated_untracked.txt"
  if git -C "$REPO" rev-parse --git-dir >/dev/null 2>&1; then
    git -C "$REPO" ls-files --others --exclude-standard -- game | grep -E '\.(import|uid)$' > "$GEN_LIST" || true
    log "$(wc -l < "$GEN_LIST") untracked generated *.import/*.uid files under game/ (list: $GEN_LIST); do not commit them"
  fi
fi

# Native smoke: both extensions must register their classes in the engine.
SMOKE="$CACHE/native_smoke.gd"
cat > "$SMOKE.tmp.$$" <<'GD'
extends SceneTree
func _init() -> void:
	var missing: Array[String] = []
	for c in ["VoxelWorld", "VoxelVolume", "TerrainStreamer", "VoxelNav", "MatterSim", "Chronicle", "ChronicleView", "FigureSculptor"]:
		if not ClassDB.class_exists(c):
			missing.append(c)
	if missing.is_empty():
		print("NATIVE_SMOKE: OK")
		quit(0)
	else:
		print("NATIVE_SMOKE: MISSING ", ", ".join(missing))
		quit(1)
GD
mv -f "$SMOKE.tmp.$$" "$SMOKE"
set +e
SMOKE_OUT="$(timeout 300 "$GODOT" --headless --path "$GAME" --script "$SMOKE" 2>&1)"
rc=$?
set -e
if [ $rc -ne 0 ] || ! grep -q "NATIVE_SMOKE: OK" <<< "$SMOKE_OUT"; then
  echo "$SMOKE_OUT" | tail -20 >&2
  die "native classes are not registered (exit $rc)"
fi
log "native smoke OK (realm_voxel + chronicle classes registered)"

if [ -z "${REALMGDX_NO_READY:-}" ]; then touch "$CACHE/READY"; fi
echo "$GODOT"
