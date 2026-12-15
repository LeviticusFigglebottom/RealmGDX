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
  # Headless startup health check (DataRoot, Chronicle, realm_voxel, 122 actions, 35 prefs, MainMenu)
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

### One-Click Build, Smoke-Test & Zip

```powershell
# Stage dist/windows/ with RealmGDX.exe, RealmGDX.pck, native DLLs, data/,
# HOW_TO_PLAY.txt, PLAY_REALMGDX.bat, CREDITS.md & MANIFEST.sha256
powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1

# Stage + run real exported-EXE post-export smoke verification (-SmokeTest)
powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1 -SmokeTest

# Full release pipeline: stage, verify SHA-256, run exported-EXE smoke tests, and build .zip
powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1 -SmokeTest -Zip
```

### Staged Package Layout

```text
dist/windows/
├── PLAY_REALMGDX.bat                              (one-click launcher; passes optional CLI args cleanly)
├── HOW_TO_PLAY.txt                                (player-facing Waves 5–10 quick-start, controls & console guide)
├── RealmGDX.exe
├── RealmGDX.pck
├── chronicle.windows.template_debug.x86_64.dll
├── realm_voxel.windows.template_debug.x86_64.dll  (or template_release when compiled)
├── CREDITS.md
├── MANIFEST.sha256                                (SHA-256 checksums for every staged file)
└── data/
    ├── config/
    ├── cultures/
    ├── input/
    ├── l10n/
    ├── magic/
    ├── surfacing/
    └── themes/
```

Players can double-click `PLAY_REALMGDX.bat` (or `RealmGDX.exe` directly), or launch straight into a specific playable realm from PowerShell / Command Prompt:

```powershell
.\dist\windows\PLAY_REALMGDX.bat --scene valley
.\dist\windows\PLAY_REALMGDX.bat --scene hamlet
.\dist\windows\PLAY_REALMGDX.bat --scene inn
.\dist\windows\PLAY_REALMGDX.bat --scene dungeon
.\dist\windows\PLAY_REALMGDX.bat --continue
```

> **Note on `realm_voxel` release DLL:** `game/realm_voxel.gdextension` maps `windows.release.x86_64` to `res://bin/realm_voxel.windows.template_release.x86_64.dll`, whereas `game/bin/` ships `template_debug` DLLs out of the box. When `template_release` is not yet built on disk, `build_windows_release.ps1` warns and automatically stages using `--export-debug` so both checked-in native DLLs load cleanly at runtime. To force a pure release export once `gdx/` is compiled with `target=template_release`, pass `-Mode release -StrictReleaseDll`.

### Verifying a Staged Package (Post-Export Smoke Suite)

Run the standalone exported-EXE smoke verifier directly against `dist/windows/` (or any custom `-StageDir`), or invoke it automatically during packaging via `build_windows_release.ps1 -SmokeTest`:

```powershell
powershell -ExecutionPolicy Bypass -File tools/release_pkg/test_exported_exe_smoke.ps1 -StageDir dist\windows
```

What `test_exported_exe_smoke.ps1` verifies directly against the exported `RealmGDX.exe` + `RealmGDX.pck` (prints a structured PASS/FAIL summary table and exits `0` only on full PASS):
1. **Staged artifacts & PE headers:** `RealmGDX.exe`, `RealmGDX.pck`, `chronicle*.dll`, `realm_voxel*.dll`, `HOW_TO_PLAY.txt`, `PLAY_REALMGDX.bat`, `MANIFEST.sha256`, and sibling `data/` (including `data/l10n/ui_en.json`).
2. **Full SHA-256 manifest audit:** verifies every single entry in `MANIFEST.sha256` on disk (including `HOW_TO_PLAY.txt` and `PLAY_REALMGDX.bat`).
3. **Exported-EXE `--check-boot`:** launches `RealmGDX.exe --headless -- --check-boot` and verifies exit `0`, staged sibling `DataRoot`, native `Chronicle` + `realm_voxel` GDExtensions, `122/122` InputMap actions, `35` client preferences, live `MainMenu`, and all 4 playable worlds (`valley`, `hamlet`, `inn`, `dungeon`).
4. **4-Scene headless `.pck` smoke probes:** launches `RealmGDX.exe --headless --quit-after 120 -- --scene <valley|inn|hamlet|dungeon>` with timeout protection and verifies clean exit `0` and **zero fatal GDScript / engine errors**.

Quick manual boot-check command:

```powershell
# Confirm standalone EXE boots with sibling data/ and native DLLs
.\dist\windows\RealmGDX.exe --headless -- --check-boot
```

---

## 5. Verified Wave 1–10 Standalone Windows Release Build (`e59f8cf`)

The standalone Windows (`x86_64`) package has been built, hashed, zipped, and live smoke-verified end-to-end on `main` commit `e59f8cf`:

```powershell
powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1 -Zip -SmokeTest
```

### Verified Package & Artifact Specifications

| Artifact / Check | Verified Result (`e59f8cf`) |
|---|---|
| **Staged Distribution (`dist/windows/`)** | `257` staged files, **`257/257` SHA-256** hashes verified against `MANIFEST.sha256` |
| **Standalone Executable & Pack** | `RealmGDX.exe` (`93.2 MB`, Windows `x86_64` PE) + `RealmGDX.pck` (`37.5 MB`) |
| **Portable Distribution Archive** | `RealmGDX-windows-x86_64.zip` (`71.11 MB`) |
| **Native C++ GDExtensions** | Both `chronicle` (`chronicle.windows.template_debug.x86_64.dll`) and `realm_voxel` (`realm_voxel.windows.template_debug.x86_64.dll`) staged & loaded |
| **Player Kit & Launchers** | `HOW_TO_PLAY.txt` (updated through Waves 5–10), `PLAY_REALMGDX.bat` one-click launcher, `CREDITS.md`, sibling `data/` |
| **Data/Tooling CI Suite** | `tools/ci/data_tools_ci.sh` — **`27/27` PASS** (including `release_pkg` pytest & `verify_release_readiness.py --strict`) |

### Exported-EXE Smoke Matrix (`7/7` PASS)

All `7` live checks in `tools/release_pkg/test_exported_exe_smoke.ps1` passed directly against the exported `RealmGDX.exe` + `RealmGDX.pck` with **`0` fatal errors across all 4 realms**:

1. **`staged_files` — PASS:** All `257` staged files, Windows PE headers (`RealmGDX.exe`, `chronicle*.dll`, `realm_voxel*.dll`), `RealmGDX.pck`, `HOW_TO_PLAY.txt`, `PLAY_REALMGDX.bat`, `MANIFEST.sha256`, and sibling `data/` present and valid.
2. **`manifest_sha256` — PASS:** `257/257` SHA-256 checksums match `MANIFEST.sha256`.
3. **`exe_check_boot` — PASS:** `RealmGDX.exe --headless -- --check-boot` exited `0`, confirming sibling `DataRoot`, native `Chronicle` + `realm_voxel`, **`79/79` InputMap actions**, **`35` client preferences**, live `MainMenu`, and **`4/4` playable worlds**.
4. **`scene_valley` — PASS:** Exported-EXE boot into **The Living Valley** exited `0` with `0` fatal errors.
5. **`scene_inn` — PASS:** Exported-EXE boot into **The Sunken Flagon Inn** exited `0` with `0` fatal errors.
6. **`scene_hamlet` — PASS:** Exported-EXE boot into **Belorgard Hamlet** exited `0` with `0` fatal errors.
7. **`scene_dungeon` — PASS:** Exported-EXE boot into **Sunken Vault Dungeon** exited `0` with `0` fatal errors.

---

## 6. Wave 7 4-Realm 60 FPS Min-Spec Forward+ Vulkan Certification (`c4e5aec`)

Live Forward+ Vulkan (`MSAA 4×`, `1920x1080`) frame-time certification and sequential headless 4-realm round-trip teardown verification (`game/tests/wave7_perf/test_wave7_perf_certification.gd` **`32/32` PASS**, bit-identical `PERF_CERT_DIGEST`; certification card at `game/tests/wave7_perf/results/wave7_perf_certification_card.png`):

| Playable Realm | CLI Flag | Forward+ Vulkan MSAA 4× | Median Frame Time (`p50`) | Min-Spec Grade | Orphan Node Delta |
|---|---|---:|---:|---|---:|
| **The Living Valley** | `--scene valley` | `247 FPS` | `4.02 ms` | `GOLD_60FPS` | `0` |
| **Belorgard Hamlet** | `--scene hamlet` | `138 FPS` | `7.26 ms` | `GOLD_60FPS` | `0` |
| **The Sunken Flagon Inn** | `--scene inn` | `141 FPS` | `7.09 ms` | `GOLD_60FPS` | `0` |
| **Sunken Vault Dungeon** | `--scene dungeon` | `135 FPS` | `7.40 ms` | `GOLD_60FPS` | `0` |

- **Sequential Realm-Swap Memory Reclamation:** **`84.8%`** peak headless memory reclamation across sequential 4-realm swaps (`valley → hamlet → inn → dungeon → valley`), **`0` leaked orphan nodes** on every realm transition, and exact `Ambience` audio bus FX restoration.
- **Re-run commands:**
  ```powershell
  # Headless 32-gate certification suite (run twice for bit-identical PERF_CERT_DIGEST)
  & $GODOT --headless --fixed-fps 60 --path game -s res://tests/wave7_perf/test_wave7_perf_certification.gd

  # Windowed Forward+ Vulkan MSAA 4x certification card capture
  & $GODOT --resolution 1920x1080 --path game -s res://tests/wave7_perf/tools/capture_perf_certification_card.gd
  ```

---

## 7. Playable Content Matrix (Waves 1–10 Standalone Release)

### Cross-Realm Systems & Unified Shell
- **`F7` Seamless Cross-Realm Fast-Travel Waypost (`open_travel`):** Grounded 4-arm 3D `RealmTravelWaypost3D` signpost in every realm plus top-center `WAYPOST [F7]` pill opening the Carriage Route Overlay (2–7 league distances, per-slot Journey Itinerary Log, automatic Hearthfolk parchment vs Dark-Stone crypt `UiSkin` switching).
- **`F3` / `F12` Live `PerfTelemetryHud` (`debug_render_overlay`):** Obsidian-and-gold live FPS, `p50`/`p95`/`p99` `$i64` microsecond sparkline, min-spec `GOLD_60FPS` budget grade, memory MB, and orphan monitor (also via DevConsole `perf on|off|toggle|status`; auto-suppressed during Photo Mode & blocking modals).
- **Live `EN` ↔ `PSEUDO +35%` `L10nRuntimeBridge`:** Instant per-slot locale hot-swap from the `MainMenu` toggle or DevConsole `l10n` commands (`375` canonical keys, `19` ICU plurals, `0` clipping across all `13` `UiSkin` variants at `1280x720` and `1920x1080`).
- **Illustrated World Codex (`O`):** **`916` live entries** across **`10` canonical chapters** (`0` duplicates), searchable across all Wave 1–10 systems, biomes, crafts, and playable landmarks.
- **Developer Console (`` ` `` / `~`):** **`79` live registered simulation subsystems** across 6 domains with Tab autocomplete and command history (`pillars`, `pillar <id>`, `perf`, `l10n`, `codex`, `calendar`, `audio_audit`, `config_audit`, `weather`, `photo`, `skin`).
- **Unified `MainMenu` & Core Platform:** 5-step Chronicle New Game Wizard (`3` themes, `6` world presets, `275` validated world rules, live causal `why()` map), Format-3 `.rlmsav` Continue/Load with tamper quarantine, `10`-Screen Realm Hub, `2`-peer deterministic lockstep Co-op Lobby preview, `35` per-slot Settings prefs, `79` remappable InputMap actions, `146/146` stereo `44.1 kHz` MP3 audio cues, 4-Season Lunar Almanac, and M14 Photo Mode.

### Linked Playable Realms (`4/4`)

| Realm | CLI Launch | Shipped Playable Highlights (Waves 1–10) |
|---|---|---|
| **1. The Living Valley** | `--scene valley` | **`18` grounded landmarks:** `5` Guild & Civic Waystones (Wave 5); `6` Interactive RPG Stations (Sparring Ring, Traveller's Campfire & Cauldron, Guild Practice Strongbox & Tripwire Frame, Coaching Stables & Farrier Anvil, Sworn Retinue Banner & Map-Table, Woodland Hunter's Spoor Post — Wave 7); `3` Roadside Encounters (Salt-Merchant Caravan, pacing Hearthguard Road Patrol, Wandering Ballad Minstrel — Wave 8A); `4` Wilderness Exploration Sites (Moonwort Herbalist Glade, Elder Moss Standing-Stone Wayshrine, Stag-Hollow G-33 Spoor Blind, Old Quarry Ore Outcrop — Wave 9C); plus 4-Arm `F7` Waypost, `F4` Valley Dungeon Portal, Chronicle Book (`B`), Worldline View (`F8`), and `.rlmsav` Quick Save/Load (`F6`/`F9`). |
| **2. Belorgard Hamlet** | `--scene hamlet` | **`6` village & seasonal fair activities:** `4` Grounded Village Stations (Notice Board & Rumour Contracts, Smithy Anvil & Whetstone Bench, Canopied Market Stall & Grain Slate, Courtyard Brazier Hearth & Hitching Post — Wave 7); `2` Seasonal Fair Events (pacing Belorgard Town Crier & Proclamation Bell with decrees/rumours/Harvest Charity Box, and Belorgard Archery Butts 3-arrow wind-ballistics shoot with Marksman Ribbons — Wave 9A) plus patrolling Courtyard Goose & Village Hound beneath fair bunting, NPC daily schedules, Control vs Year-20 Fire history toggle (`F5`), and 4-Arm `F7` Waypost. |
| **3. The Sunken Flagon Inn** | `--scene inn` | **`6` hearthside activities:** Taproom Kettle & Mead Cask, Knucklebones & Hazard `2d6` Dice Table, Tavern Bounty Post (Wave 8C); Travelling Peddler's Pack, Hearth Skald's Harp, Flagon Guest-Book & Wayfarer Chest (Wave 10B); plus G-32 Opening Arrival, nine regular patrons with traits/memory/barks/topic dialogue (`E`), directional melee & MatterSim elemental magic (`Flame`/`Tide`/`Storm`), firefighting water butt, full crime & witness chain, and 4-Arm `F7` Waypost. |
| **4. Sunken Vault Dungeon** | `--scene dungeon` | **Full subterranean delve crawl:** Live 3D Reliquary 5-Chamber Puzzle Altar & Dark-Stone overlay (3-Ring Rune Dial, Counterweight Balance Arch, Brass Sluice Valve & Steam Grate, Sacred Lantern & Bronze Mirror Beam, Acoustic Bell Flagstones → 4-relic Chronicle Reliquary Coffer — Wave 7); `4` Ignitable Sunken Braziers (`+15%` sightline each), `3` Disarmable Pressure-Plate Vault Traps (Bronze Dart, Venom Needle, Spring-Latch), and telegraphed G-33 **Vault Warden Duel** (Wave 8B); Subterranean Delve Sanctuaries — Alchemist's Alembic Bench, Sanctified Restorative Font, and Carved Crypt Lore Lectern (`4` tablets — Wave 10A); plus Walk/Free-Fly toggle, hinged doors, vaulted acoustics, `FallNet` (`0` falls), and Dark-Stone 4-Arm `F7` Waypost. |
