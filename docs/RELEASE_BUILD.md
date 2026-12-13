# RealmGDX — Windows Standalone Release Build & Smoke-Launch Guide

This guide covers playing RealmGDX directly from the editor, auditing release packaging readiness, running the deterministic headless smoke suite, and building a standalone Windows (`x86_64`) distribution package.

---

## 1. Quick Play (`F5`) & CLI Launch

`game/project.godot` sets `run/main_scene="res://scenes/launcher.tscn"` (`RealmLauncher`), which boots straight into the unified `MainMenu` with access to **Living Valley**, **Hamlet**, **Sunken Flagon Inn**, **Sunken Vault Dungeon**, Co-op Lobby, World Codex, Settings, and Credits.

- **Godot Editor:** Open `game/project.godot` in Godot 4.8 (Forward+) and press **`F5`**.
- **Direct CLI launch:**
  ```powershell
  $GODOT = "$env:USERPROFILE\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe"
  & $GODOT --path game
  ```
- **Direct world boot or fast boot diagnostics:**
  ```powershell
  # Headless startup health check (DataRoot, Chronicle, realm_voxel, 79 actions, 35 prefs, MainMenu)
  & $GODOT --headless --path game res://scenes/launcher.tscn -- --check-boot

  # Jump straight into a specific playable scene (valley | hamlet | inn | dungeon | menu)
  & $GODOT --path game res://scenes/launcher.tscn -- --scene valley
  ```

---

## 2. Pre-Export Packaging Readiness Audit

Run the deterministic Python verifier before any export or release tag:

```powershell
python tools/release_pkg/verify_release_readiness.py --root . --strict
```

Optional structured reports:

```powershell
python tools/release_pkg/verify_release_readiness.py --root . --strict `
    --json dist/release_readiness.json --out dist/release_readiness.md
```

What `--strict` validates (exit `0` on pass, `1` on any error):
- `game/project.godot` (`config_version=5`, valid `run/main_scene`)
- `game/export_presets.cfg` (`"Windows Desktop"` `x86_64`, `exclude_filter` strips `*/tests/*`, `*/tools/*`, `*.uid`, `*.import` while keeping runtime `.gd`, `.tscn`, `.tres`, `.gdextension`, `.dll`, `.json`, `.ttf`/`.otf`, `.mp3`/`.wav`, and `include_filter` includes `*.json`)
- Native C++ GDExtension descriptors (`game/chronicle.gdextension`, `game/realm_voxel.gdextension`) and Windows `x86_64` PE (`.dll`) binaries under `game/bin/`
- All 7 playable scenes (`launcher`, `menu`, `valley`, `hamlet`, `inn`, `dungeon`, `slice`) and their `ext_resource` script paths
- Required `data/` JSON files (`config/schema.json`, `config/client_prefs.json`, `input/actions.json`, `surfacing/channels.json`, `magic/materials.json`, `themes/fantasy/ui/*.json`, `cultures/**/*.json`)
- Zero hardcoded absolute/personal filesystem paths or leaked secrets/credentials

Run the packager unit test suite:

```powershell
python -m pytest -q tools/release_pkg/tests
```

---

## 3. Headless Boot-to-Valley Smoke Suite (24 Gates)

Verify the live runtime boot path, native C++ `Chronicle` + `realm_voxel` GDExtensions, `DataRoot`, `UiSkin` (13/13 skins), Format-3 `.rlmsav` round-trip & tamper rejection, all 7 playable scenes, and `0`-orphan teardown:

```powershell
& $GODOT --headless --path game -s res://tests/release_smoke/test_release_readiness.gd
```

Run twice consecutively and confirm `failed=0` and bit-identical `RELEASE_SMOKE_DIGEST=<sha256>`.

To regenerate the `1600x900` Forward+ Vulkan MSAA 4× launch-readiness visual card (run **without** `--headless`):

```powershell
& $GODOT --fixed-fps 30 --resolution 1600x900 --path game -s res://tests/release_smoke/capture_release_smoke_card.gd
```

Output image: `game/tests/release_smoke/results/release_readiness_card.png`.

---

## 4. Building a Standalone Windows Distribution (`dist/windows/` & `.zip`)

### Prerequisites
- **Godot 4.8** (`windows` console binary via `-GodotExe` or `$env:GODOT_EXE`)
- **Godot 4.8 Export Templates** installed in `%APPDATA%\Godot\export_templates\4.8.beta5\` (matching your exact Godot version).
  - Install via **Godot Editor → Editor → Manage Export Templates → Download and Install**, or extract the official `.tpz` archive's `templates/` contents into `%APPDATA%\Godot\export_templates\<version>\`.
  - If templates are missing, `build_windows_release.ps1` detects this cleanly and prints exact installation commands.

### One-Click Build & Zip

```powershell
# Stage dist/windows/ with RealmGDX.exe, RealmGDX.pck, native DLLs, data/, CREDITS.md & MANIFEST.sha256
powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1

# Also create dist/RealmGDX-windows-x86_64.zip
powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1 -Zip
```

### Staged Package Layout

```text
dist/windows/
├── RealmGDX.exe
├── RealmGDX.pck
├── chronicle.windows.template_debug.x86_64.dll
├── realm_voxel.windows.template_debug.x86_64.dll   (or template_release when compiled)
├── CREDITS.md
├── MANIFEST.sha256
└── data/
    ├── config/
    ├── cultures/
    ├── input/
    ├── magic/
    ├── surfacing/
    └── themes/
```

> **Note on `realm_voxel` release DLL:** `game/realm_voxel.gdextension` maps `windows.release.x86_64` to `res://bin/realm_voxel.windows.template_release.x86_64.dll`, whereas `game/bin/` ships `template_debug` DLLs out of the box. When `template_release` is not yet built on disk, `build_windows_release.ps1` warns and automatically stages using `--export-debug` so both checked-in native DLLs load cleanly at runtime. To force a pure release export once `gdx/` is compiled with `target=template_release`, pass `-Mode release -StrictReleaseDll`.

### Verifying a Staged Package

```powershell
# Confirm standalone EXE boots with sibling data/ and native DLLs
.\dist\windows\RealmGDX.exe --headless -- --check-boot
```
