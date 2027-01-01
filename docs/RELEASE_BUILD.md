# RealmGDX — Windows Standalone Release Build & Smoke-Launch Guide

This guide covers playing RealmGDX directly from the editor, auditing release packaging readiness, running the deterministic headless smoke suite, and building a standalone Windows (`x86_64`) distribution package.

> **Correction note (2026-12-16, WS11 docs lane, branch `claude/cloud-ws11-docs` off `claude/overhaul-integration` `528b684`).**
> Sections 5, 6 and 7 below are kept as history and now carry dated corrections. In short: the release-template
> GDExtension DLLs exist (section 4 note); the valley's waystones, stations, road encounters and wilderness sites
> are hidden and not playable (section 7); the `GOLD_60FPS` certification in section 6 is superseded by the windowed
> measurements in `docs/visual-audit/BASELINE.md` section 5; and the `79` actions / `35` prefs printed by the
> `e59f8cf` build (section 5) are not what the current code requires (`122` / `40`, section 1). Section 0 is the one
> definition of the vertical slice that later work gates against. Evidence for every correction:
> `docs/slice/ws11-docs/README.md` and `VERTICAL_SLICE_PLAN.md` table (b) (the cloud lead's planning pass, 2026-12-15).
>
> **Update (2026-12-16, lane docs-sync, integration `f82d09c`).** WS1, WS2, WS4, WS5 (+ws5b), WS6, WS7, WS8 (+ws8b), WS10, the
> props lane, the valley-crash fix and WS9 round one are merged. Section 0.4's gate statuses, the section 1 and 4 counts
> and the section 7 correction now describe that head: `--check-boot` prints `input=124/124 prefs=40` (WS4 added
> `open_chronicle_book` and `open_worldline`). Evidence per line: `docs/slice/docs-sync/README.md`.

---

## 0. Vertical slice definition (adopted 2026-12-15; written down 2026-12-16)

No earlier doc defined "vertical slice". This section is the definition; gate against it, not against the "CLOSED"
ledgers in `docs/GAPS.md` and `docs/BACKLOG.md` (those mean *a headless suite exists*, not *a player can do it*).

### 0.1 Working definition

An exported release EXE, built with release DLLs, that passes the 7/7 exported-EXE smoke, the flow probe
(section 4) and the 12-shot live contact sheet. In it, a player goes launcher → title → New Journey with a preset
and background → the Living Valley. There they get the OPENING first 10 minutes, can talk, fight, cast, commit and
witness a deed, take and resolve a quest, trade, and reach the inn, the hamlet and a dungeon that holds monsters.
Within 1–3 sessions they see the consequence of a deed in prices, dialogue, the map and the voxels. All of it runs
within budget, and Continue restores it.

**Status counts only what a player reaches through the live flow.** A showcase script, a headless test, the developer
console, a `--dev-shortcuts` key or a hidden node is *partial* at best.

### 0.2 The three layers (all binding)

| Layer | What it is | Source |
|---|---|---|
| **A1 Production build** | Windows x86_64 standalone, Forward+ (Vulkan), preset "Windows Desktop" (`game/export_presets.cfg` `[preset.0]`), entry `res://scenes/launcher.tscn`. Steps: `verify_release_readiness.py --strict` → headless smoke twice with a bit-identical digest (section 3) → `build_windows_release.ps1 -Mode release -StrictReleaseDll -SmokeTest -FlowProbe -Zip` (section 4) → exported-EXE smoke 7/7 plus the flow probe. Last gate of the overhaul: the 12-shot live Forward+ sheet, then packaging and the EXE smoke sign-off (`docs/CLAUDE_VISUAL_AUDIT_BRIEF.md:171`). No UI, rig, weapon, shader, lighting or world change is merged or packaged on headless tests alone (`BRIEF:144`). | this file; `BRIEF:144`, `:171` |
| **A2 Content** | The valley is the spine (decision below). Linked places: Belorgard Hamlet, the Sunken Flagon, the Sunken Vault, plus Hollowbone Barrow under the valley. Unified shell: title, New Journey, Continue and Load, the hub, settings with remappable input, credits. The premise proof is GAME_PLAN M4 "The Living Valley / The Village Remembers" (`docs/GAME_PLAN.md:754-763`): one deed (kill the bandit captain, deliver grain, burn the granary) and its consequence in prices, dialogue, the map and the voxels within 1–3 sessions. Inherited M2 gates: topic dialogue, Flame/Tide/Storm on MatterSim with cause attribution, crime → witness → rumour → guard (`GAME_PLAN.md:726-740`). The first 10 minutes (`docs/OPENING.md:5-11`, `:46-59`, scene half `:76-86`). | `GAME_PLAN.md`, `OPENING.md` |
| **A3 Quality bars** | The 12-shot sheet (`BRIEF:146-159`, baseline `docs/visual-audit/BASELINE.md:55-70`). Invariants (`BRIEF:42-47`): no player singletons, no raw keys, no raw RNG, **≤ 350 draw calls and 60–120 FPS at 1080p**, text contrast ≥ 4.5:1, 0 orphan nodes. The six overhaul checks (`tools/overhaul_checks/README.md`): rig_scale, gear_clearance, ground_confetti, road_vignettes, perf_budget, ui_layout. World gates W1–W13 (`docs/VOXEL_WORLD_OVERHAUL_SPEC.md:778-797`). | `BRIEF`, `BASELINE.md` |

Out of this release: human translations, storefront and signing, WAN multiplayer, co-op play (`docs/GAPS.md` §7.3,
`docs/BACKLOG.md` last section, `GAME_PLAN.md:925`).

### 0.3 Lead decisions (2026-12-15; the owner delegated these calls to the lead)

1. **The valley is the spine.** The Sunken Flagon (inn scene) is an interior entered through the Belorgard tavern
   door; the dungeon is entered through its portal; both share the valley's session state.
2. **The F7 waypost stays, as fast travel.** The hamlet stays a second-settlement destination until valley hamlets exist.
3. **A new journey starts at 18:00** on the OPENING start date, and Chronicle ticks follow the sky clock.
4. **Debug tools are gated on `OS.is_debug_build()`** (Realm Tools on the title, the developer console, deed and
   time-skip shortcuts). A release player cannot reach deeds or time skips through a console.
5. **The 512 m basin plus the linked scenes is this slice's valley.** GAME_PLAN M4's 2 × 2 km with 3–5 hamlets
   (`GAME_PLAN.md:755`) is the **next milestone and is never claimed done**. ⚠ **Owner call:** this narrows M4's
   stated scope; the owner has not yet confirmed it.
6. **Counts come from `--check-boot`.** Docs quote the action and preference counts that `--check-boot` prints on the
   merged head (section 1), never older numbers.
7. **The windowed BASELINE numbers are authoritative** for performance; the wave-7 certification (section 6) is retired
   until it is redone with the windowed perf probe.
8. **The hidden valley landmarks** (waystones, stations, road encounters, wilderness sites) are not advertised until
   they are re-hosted on grounded voxel props. *(2026-12-16, docs-sync: 12 of the 18 are re-hosted and reachable on
   `f82d09c`: WS7 put 4 on props that already stood (forge, campfire, shrine, quarry) and the props lane built 8 new
   grounded props, `test_grounded_props` 54/54, `test_ws7_economy` Q5 12/12; the salt caravan is replaced by WS7's live
   caravan Parties. The 5 waystones are still hidden. `show_legacy_kiosk_props` stays `false`.)*

### 0.4 Slice gates

Each gate is a rendered frame through `launcher.tscn`, a headless test, or both (both for anything on screen).
**Rule (plan, `BRIEF:144`): a gate whose evidence is headless only is not done until its frame is taken.** "Headless
met; frames owed" therefore still means open. Status on integration `f82d09c` (2026-12-16, lane docs-sync; test
names and numbers from the merged lane READMEs under `docs/slice/*/README.md` and `docs/visual-audit/slice-ws1|2/`).
The first status column is the 2026-12-16 WS11 reading on `528b684`, kept as the record.

| # | Gate | Evidence it needs | Status on `528b684` | Status on `f82d09c` (evidence) |
|---|---|---|---|---|
| S1 | Exported EXE built with `-Mode release -StrictReleaseDll` from the merged head | `dist/windows` rebuilt; release DLLs in `game/bin` | open (DLLs exist; package from 2026-12-13 is stale) | **met (PC, 2026-12-16).** The PC lead built the Windows release from integration `f82d09c` with the release DLLs (§5, verified record) |
| S2 | Exported-EXE smoke 7/7 and `-FlowProbe` PASS (0 fatal, ERROR lines ≤ threshold) | `test_exported_exe_smoke.ps1 -FlowProbe` output | open (probe added 2026-12-16; not yet run on the PC) | **met (PC, 2026-12-16).** Exported-EXE smoke 8/8 and flow probe 8/8 PASS on Windows, release build from `f82d09c` (§5). Headless twin in the editor build: `test_release_flow_probe` 12/12. The smoke's boot check expects `input=124/124` on `f82d09c`, `input=126/126` after b-pad |
| S3 | 12/12 shots pass by eye on one commit | `docs/visual-audit/OVERHAUL_REPORT.md` | open (baseline 0/12) | **open, frames owed** (no after-sheet at one commit yet) |
| S4 | 6/6 overhaul checks PASS (`run_probes.sh --strict --require-probes`) | probe summary | open | **open: 2/6 static PASS, 4 NEEDS_PC.** `bash tools/ci/overhaul_checks_ci.sh` on this head: rig_scale PASS, road_vignettes PASS (0/6 roads fail, longest bare 52 m, 28 vignettes); gear_clearance, ground_confetti, perf_budget, ui_layout runtime need the PC probes |
| S5 | `verify_release_readiness.py --strict`; headless core list green | CI output | open on the merged head | see `docs/slice/docs-sync/README.md` "Gates" for the core-list run on this lane's head (docs/test-only changes on `f82d09c`) |
| S6 | New Journey uses the wizard's settlement, background and world; starts at 18:00 | WS1 tests + first frame | open | **headless met; frames owed.** `test_journey_continuity` 18/18 (JC01-JC07 settlement, background, OPENING tie; JC08-JC10 18:00, 2 days before the holiday; JC11-JC16 valley → inn → valley keeps seed and Chronicle hash). Frames: shot 01 and the first frame after New Journey (slice-ws1 README "Frames owed") |
| S7 | Talk in the valley and the hamlet; the OPENING first 10 minutes from New Journey | WS2/WS3 tests + frames | open | **open.** First 10 minutes: headless met, frames owed (`test_first_ten_minutes` 9/9 from New Journey through the Flagon door, two-run hash equal; `test_flagon_door` 12/12; 5 frames in slice-ws2 README). Talk in the valley and the hamlet: ~~not merged~~ *2026-12-16 (lane talk-face, integration `190c29a`): WS3 merged (`e4388e9`); **headless met, frames owed**.* `test_ws3_talk` 19/19 (quirk tics tell residents apart, Marta's tie line first, Rowan's hook into the journal, a second-hand deed line naming its source, the hamlet's own people, real bark names, 0 orphans), `test_ws3_dialogue_s09` 8/8 (S09 panel at 4 resolutions and 2 text sizes, keys and pad), `test_ws3_valley_talk_live` 11/11 (E in the real valley opens the panel; E with nothing in reach does nothing), `test_ws3_hamlet_talk_live` 5/5; talk-face: the resident stops, turns to face the player, holds, and walks on afterwards, `test_talk_face_valley` 15/15, `test_talk_face_hamlet` 14/14 (per player slot). Frames owed: 7 in `docs/visual-audit/slice-ws3/README.md` and 10 in `docs/slice/talk-face/README.md` (a resident turning to face the player, holding, resuming) |
| S8 | Living clock: the Chronicle advances with the sky clock | WS4 test | open | **headless met; frames owed.** `test_living_clock` 21/21 (+2880 ticks over 2 walked days, 8/8 prices moved, determinism), `test_living_clock_valley` 11/11. Owed: route_perf day-rollover row (no frame over 33 ms), F11 Chronicle book, F8 Worldline, first frame at 18:00 (ws4 README) |
| S9 | The M4 proof: one deed's consequence in prices, dialogue, map and voxels | WS5 test + frames | open | **headless met through the live session API; partial for a player; frames owed.** `test_m4_proof` 21/21, `test_m4_proof_live_clock` 6/6, `test_valley_deeds_live` 16/16, `test_valley_crime_chain` 28/28, `test_valley_quest_board` 24/24; the burnt granary is drawn in the live town mesh (ws5b `CraftCellPatch`). The **dialogue** consequence is in `ValleyDeeds.opener`; *2026-12-16 (talk-face, `190c29a`): with WS3 merged a player reaches it by talking to a resident: `test_ws3_talk` T4, the granary burned, the next evening Marta's second-hand line names Rowan as her source (19/19); headless met, frame owed: slice-ws3 frame 6 (`ws3_6_second_hand.png`).* Frames: granary before/after, journal, proclamation, next day (ws5 README) |
| S10 | Flame, Tide and Storm on MatterSim in the valley, with attribution | WS6 test + frames | open | **headless met for cottages; partial; frames owed.** `test_valley_spell_matter` 24/24, `test_valley_spell_deed` 10/10 (Chronicle `DEED_BURN_BUILDING` with the player as cause), `test_valley_fire_crew` 5/5. ~~Open on this head: the touch spell is not bound in the valley; the spell → witness sink (`ValleySpellCaster.deed_sink`) is not bound; the cottage is drawn twice while a site is live (all three on `claude/cloud-ws6b`)~~ *2026-12-21 (Stage 3 C4, `claude/duet-stage3`): all three are closed on the integration head (ws6b merged 2026-12-16): the touch spell is bound in the valley on `cast_touch` (Caps Lock / D-pad up; moved off H, which toggles the hints), `deed_sink` is the valley's deed presenter (`LivingValley._bind_spells_ws6b`), and `ValleySiteDraw` hides the town's cottage while its MatterSim site is live. Checked live by `test_valley_s10_spell_wiring` 5/5 (new), with `test_valley_spell_matter`, `test_valley_spell_deed`, `test_valley_fire_crew`, `test_valley_m9_spell_composer_backend`, `test_valley_spell_hud`, `test_valley_site_draw`; headless met, frames still owed.* Frames: fire spread, bucket response, perf during a cast |
| S11 | Market, inventory, crafting bound; save restores position, loadout, ledger | WS7 tests + frames | open | **headless met; frames owed.** `test_ws7_economy` 54/54 (10/10 hub pages with data, one purse, skills and loot, caravans meet/escort/raid, Q5 12/12, save → Continue byte-exact), `test_grounded_props` 54/54. Frames: hub x10, market, caravan, 4 + 8 props (ws7 and props READMEs) |
| S12 | A dungeon with monsters (spawn count > 0, reachability) | WS8 test + frame | open | **headless met; frames owed.** `test_ws8_dungeon_occupants` 11/11 (W1 0 reachability violations; 6 occupants of 3 species; 6 draws), `test_ws8_valley_dungeon_combat` 6/6 (8 occupants in the live valley, lock-on, blows through `receive_hit`, loot); ws8b: `test_ws8b_ranged_spells` 8/8 (arrows and bolts hit occupants), `test_ws8b_barrow_save` 11/11 (the faction in the save), `test_ws8b_species_hooks` 10/10 (skeleton rises unless smashed or burnt; spider drop and silk spit), `test_ws8b_valley_barrow` 5/5 (full profile). Frames: shot-11-style barrow combat, each species, barrow draw calls (ws8 and ws8b READMEs) |
| S13 | ≤ 350 draw calls and ≥ 60 FPS 1% low at 1080p High in valley, hamlet, inn, dungeon; cold load ≤ 30 s | `perf_probe.gd` PASS | open (hamlet 5 FPS, BASELINE:116) | **open; only the windowed probe can close it.** WS9 round one is a headless census proxy: start-view estimate hamlet 6998 → 881, inn 3007 → 1233, dungeon 3172 → 859 (calibrated against BASELINE, still roughly 640-1200 windowed, over 350). The valley-load segfault is fixed (valley-crash lane). `perf_probe.gd` per scene owed |
| S14 | Release build exposes no Realm Tools node and no console | WS1 test on a release export | open | **headless met; release-export check owed.** `test_release_dev_gate` 10/10 (`DevGate` forced off: 0 Realm Tools nodes, `` ` `` opens nothing). Owed: shot 01 and `` ` `` in the valley on a `--export-release` build |

Not claimed: GAME_PLAN M4's 2 × 2 km with 3-5 hamlets (Q11, §0.3 item 5) stays the next milestone and an **owner call**.

---

## 1. Quick Play (`F5`) & CLI Launch

`game/project.godot` sets `run/main_scene="res://scenes/first_page.tscn"`, a light page with the game's name that is seen at once and reads `res://scenes/launcher.tscn` (`RealmLauncher`) on a worker; the launcher boots straight into the unified `MainMenu` with access to **Living Valley**, **Hamlet**, **Sunken Flagon Inn**, **Sunken Vault Dungeon**, Co-op Lobby, World Codex, Settings, and Credits.

- **Godot Editor:** Open `game/project.godot` in Godot 4.8 (Forward+) and press **`F5`**.
- **Direct CLI launch:**
  ```powershell
  $GODOT = "$env:USERPROFILE\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe"
  & $GODOT --path game
  ```
- **Direct world boot or fast boot diagnostics:**
  ```powershell
  # Headless startup health check (DataRoot, Chronicle, realm_voxel, 126 actions, 45 prefs, MainMenu).
  # 2026-12-16 (docs-sync f82d09c, then b-pad): PASS needs exactly 126 InputMap actions and as many prefs as the data holds (45)
  # (game/scenes/launcher.gd `_check_boot`), and data/input/actions.json has 126 actions (122 before WS4 added
  # open_chronicle_book and open_worldline, 124 before b-pad added menu_scroll_up / menu_scroll_down) and
  # data/config/client_prefs.json 45 prefs (39 per player, 6 host; camera.fp_weapon_distance, gameplay.always_on_guard and
  # gameplay.guard_linger_s joined the 40). Expected line: "REALM_LAUNCHER_BOOT_CHECK PASS ...
  # input=126/126 prefs=45 menu=ok ...". Re-confirm with the exported EXE on the merged head (exe_check_boot in section 4).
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
├── HOW_TO_PLAY.txt                                (player guide: journey, places, default keys, saving; rewritten 2026-12-16)
├── RealmGDX.exe
├── RealmGDX.pck
├── chronicle.windows.template_debug.x86_64.dll
├── chronicle.windows.template_release.x86_64.dll
├── realm_voxel.windows.template_debug.x86_64.dll
├── realm_voxel.windows.template_release.x86_64.dll  (every *.dll in game/bin is staged; the export mode picks which loads)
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

> **Correction (2026-12-16): the release DLLs exist.** `game/bin/chronicle.windows.template_release.x86_64.dll` and
> `game/bin/realm_voxel.windows.template_release.x86_64.dll` were compiled and committed in `91ebd51` (2026-12-13), and
> no file under `gdx/`, `chronicle/src` or `game/bin` has changed since, so they match the source.
> `game/realm_voxel.gdextension:8` and `game/chronicle.gdextension:8` map `windows.release.x86_64` to them. Build the
> release with `-Mode release -StrictReleaseDll`; the `--export-debug` fallback below only applies to a checkout
> without them. The note below is kept as written on 2026-12-13.
>
> **Note on `realm_voxel` release DLL:** `game/realm_voxel.gdextension` maps `windows.release.x86_64` to `res://bin/realm_voxel.windows.template_release.x86_64.dll`, whereas `game/bin/` ships `template_debug` DLLs out of the box. When `template_release` is not yet built on disk, `build_windows_release.ps1` warns and automatically stages using `--export-debug` so both checked-in native DLLs load cleanly at runtime. To force a pure release export once `gdx/` is compiled with `target=template_release`, pass `-Mode release -StrictReleaseDll`.

### Verifying a Staged Package (Post-Export Smoke Suite)

Run the standalone exported-EXE smoke verifier directly against `dist/windows/` (or any custom `-StageDir`), or invoke it automatically during packaging via `build_windows_release.ps1 -SmokeTest`:

```powershell
powershell -ExecutionPolicy Bypass -File tools/release_pkg/test_exported_exe_smoke.ps1 -StageDir dist\windows
```

What `test_exported_exe_smoke.ps1` verifies directly against the exported `RealmGDX.exe` + `RealmGDX.pck` (prints a structured PASS/FAIL summary table and exits `0` only on full PASS):
1. **Staged artifacts & PE headers:** `RealmGDX.exe`, `RealmGDX.pck`, `chronicle*.dll`, `realm_voxel*.dll`, `HOW_TO_PLAY.txt`, `PLAY_REALMGDX.bat`, `MANIFEST.sha256`, and sibling `data/` (including `data/l10n/ui_en.json`).
2. **Full SHA-256 manifest audit:** verifies every single entry in `MANIFEST.sha256` on disk (including `HOW_TO_PLAY.txt` and `PLAY_REALMGDX.bat`).
3. **Exported-EXE `--check-boot`:** launches `RealmGDX.exe --headless -- --check-boot` and verifies exit `0`, staged sibling `DataRoot`, native `Chronicle` + `realm_voxel` GDExtensions, `126/126` InputMap actions (124 before b-pad), `40` client preferences, live `MainMenu`, and all 4 playable worlds (`valley`, `hamlet`, `inn`, `dungeon`).
4. **4-Scene headless `.pck` smoke probes:** launches `RealmGDX.exe --headless --quit-after 120 -- --scene <valley|inn|hamlet|dungeon>` with timeout protection and verifies clean exit `0` and **zero fatal GDScript / engine errors**.

#### Flow probe (`-FlowProbe`, added 2026-12-16)

The seven checks above boot each scene directly with `--scene` and never walk the player's path (plan R4). The
optional flow probe does: it runs the exported EXE with the user argument `--flow-probe`, and the shipped script
`game/scenes/release_flow_probe.gd` (attached by `RealmLauncher._ready` only when that argument is present; it builds
no UI and reads no input) calls what the buttons call:

title → New Journey (`MainMenu.launch_new_world`) → the Living Valley is ready → Save Journey
(`LivingValley.action_quick_save`) → Return to Title → Continue (`MainMenu.trigger_continue`) → the valley is ready
again → Return to Title → quit.

It prints one `REALM_FLOW_PROBE step=<id> status=PASS|FAIL ...` line per step and a final
`REALM_FLOW_PROBE_RESULT PASS|FAIL steps=<n>/8 failed_step=<id|none>`. The smoke script then counts the whole log,
every line and every repeat:

- **fatal lines** (`SCRIPT ERROR`, `Parse Error`, `FATAL`, `CRASH`, `Assertion failed`, `Failed to load resource`,
  `Cannot load`): must be **0**;
- **ERROR lines** (`ERROR:`, `SCRIPT ERROR:`, `USER ERROR:`, `USER SCRIPT ERROR:` headers): must be
  **≤ `-FlowProbeMaxErrors`, default 0**. Raise it only with a written reason in the release notes;
- the check is `flow_probe`, the 8th row of the summary. Saves and prefs go to fresh scratch folders.

```powershell
# Headless (default) and in a real Forward+ window; run both on the PC
powershell -ExecutionPolicy Bypass -File tools/release_pkg/test_exported_exe_smoke.ps1 -StageDir dist\windows -FlowProbe
powershell -ExecutionPolicy Bypass -File tools/release_pkg/test_exported_exe_smoke.ps1 -StageDir dist\windows -FlowProbe -FlowProbeWindowed
# Or as part of the build
powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1 -Mode release -StrictReleaseDll -SmokeTest -FlowProbe -Zip
```

The same walk runs headless in the editor build as `game/tests/release_smoke/test_release_flow_probe.gd` (core list).

Quick manual boot-check command:

```powershell
# Confirm standalone EXE boots with sibling data/ and native DLLs
.\dist\windows\RealmGDX.exe --headless -- --check-boot
```

---

## 5. Verified standalone Windows release build

### 5.0 Verified record: integration `f82d09c`, release build (2026-12-16)

The PC lead built the Windows release from integration `f82d09c` (the slice lanes WS1, WS2, WS4, WS5/5b, WS6, WS7,
WS8/8b, WS10, props, valley-crash and WS9 round one, plus the mouse-capture fix) as a **release** build
with the release-template DLLs (section 4's release build), and ran the exported-EXE smoke with the flow probe on it
on Windows (reported by the PC lead through the cloud lead, 2026-12-16):

| Check | Result |
|---|---|
| Exported-EXE smoke (`test_exported_exe_smoke.ps1 -FlowProbe`) | **8/8 PASS** (the 7 checks of section 4, with `--check-boot` at `input=124/124 prefs=40`, plus `flow_probe`) |
| Flow probe (title → New Journey → valley → Save Journey → Return to Title → Continue → valley → title) | **8/8 steps PASS** |

This replaces the "owed" state of the flow probe (gates S1 and S2 in section 0.4). The record below (`e59f8cf`) is
kept as history. Still owed for the release sign-off: the 12-shot after-sheet (S3), the PC overhaul probes (S4) and
the windowed perf probe (S13).

### 5.1 Historical record: Wave 1–10 build (`e59f8cf`)

> **Historical record (corrected 2026-12-16).** This build is from `main` `e59f8cf`, before the overhaul, and from the
> same code on which `docs/visual-audit/BASELINE.md` found 0 of 12 shots passing (`BASELINE.md:55`). `dist/windows` and
> the zip from it are stale and must be rebuilt from the merged head with `-Mode release -StrictReleaseDll` (gate S1).
> It staged the `template_debug` DLLs. The `79/79` actions and `35` prefs it printed are what that older code had; the
> current `--check-boot` requires and prints `124` and `40` (section 1; confirmed headless on `f82d09c`, 2026-12-16). The 7/7 smoke booted
> each scene with `--scene` and never walked title → New Journey → valley (see the flow probe in section 4).

The standalone Windows (`x86_64`) package has been built, hashed, zipped, and live smoke-verified end-to-end on `main` commit `e59f8cf`:

```powershell
powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1 -Zip -SmokeTest
```

#### Verified Package & Artifact Specifications

| Artifact / Check | Verified Result (`e59f8cf`) |
|---|---|
| **Staged Distribution (`dist/windows/`)** | `257` staged files, **`257/257` SHA-256** hashes verified against `MANIFEST.sha256` |
| **Standalone Executable & Pack** | `RealmGDX.exe` (`93.2 MB`, Windows `x86_64` PE) + `RealmGDX.pck` (`37.5 MB`) |
| **Portable Distribution Archive** | `RealmGDX-windows-x86_64.zip` (`71.11 MB`) |
| **Native C++ GDExtensions** | Both `chronicle` (`chronicle.windows.template_debug.x86_64.dll`) and `realm_voxel` (`realm_voxel.windows.template_debug.x86_64.dll`) staged & loaded |
| **Player Kit & Launchers** | `HOW_TO_PLAY.txt` (updated through Waves 5–10), `PLAY_REALMGDX.bat` one-click launcher, `CREDITS.md`, sibling `data/` |
| **Data/Tooling CI Suite** | `tools/ci/data_tools_ci.sh` — **`27/27` PASS** (including `release_pkg` pytest & `verify_release_readiness.py --strict`) |

#### Exported-EXE Smoke Matrix (`7/7` PASS)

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

> **Superseded (2026-12-16).** The `GOLD_60FPS` grades below do not hold in a real window. The windowed
> measurements in `docs/visual-audit/BASELINE.md` §5 (1920×1080, High, vsync off, 30 s per row, commit `6fac1e0`) are
> authoritative (lead decision 7):
>
> | Scene | FPS min / 1% low / avg | Draw calls p50 / max | Source |
> |---|---|---|---|
> | Belorgard Hamlet (start) | 4.3 / 4.3 / 5.1 | 9,438 / 9,504 | `BASELINE.md:116` |
> | Sunken Flagon (start) | 33.7 / 37.8 / 69.4 | 2,503 / 2,535 | `BASELINE.md:117` |
> | Sunken Vault (start) | 28.8 / 61.7 / 80.6 | 2,376 / 2,402 | `BASELINE.md:118` |
> | Valley, Belorgard square (3rd person) | 75.0 / 90.7 / 132.4 | 678 / 1,315 | `BASELINE.md:111` |
>
> Every row is over the 350 draw-call budget, and the hamlet is a twelfth of the 60 FPS floor. The certification is
> retired until WS9 redoes it with the windowed perf probe (`tests/overhaul_checks/perf_probe.gd`, gate S13). The
> table below is kept as the 2026-12-13 record.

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

> **Update 2026-12-16 (lane docs-sync), integration `f82d09c`.** The first correction below described `528b684`. On
> `f82d09c`, after the slice lanes merged:
>
> - **Living Valley landmarks:** 12 of the 18 are reachable again on grounded voxel props (WS7 + the props lane; §0.3
>   item 8): the 6 stations, the 4 wilderness sites, the road patrol and the minstrel. The salt-merchant caravan is
>   replaced by live caravan Parties on the road (meet, trade, escort, raid; `test_ws7_economy` CARAV). The 5
>   waystones stay hidden. With nothing in reach, `E` still buys one grain (`living_valley.gd` `action_context_interact`;
>   WS3 removes it). *2026-12-16 (talk-face, `190c29a`): removed by WS3; with nothing in reach `E` does nothing
>   (`test_ws3_valley_talk_live` L1).*
> - **Valley keys:** `F11` Chronicle book and `F8` Your Worldline are player keys (WS4). `F2`–`F4`, `F6`, `F10` and
>   the developer Worldline need `--dev-shortcuts` **and** a debug build (WS1 `DevGate`, WS4).
> - **The valley now has** Flame/Tide/Storm bolts on MatterSim with a staff (`G`; `5`/`6`/`7` choose; the touch spell
>   `H` is still Flagon-only), deeds with witnesses, rumours and the watch, the notice board, the granary and stall
>   cards (WS5), bound Market/Inventory/Crafting/Character/Companions/Council/Standing pages, saved position, loadout
>   and ledger (WS7), the Sunken Flagon entered through its door with the OPENING tie (WS2), and three occupant
>   species in Hollowbone Barrow with combat ticking there (WS8). **Talk with valley residents is not merged** (WS3).
>   *2026-12-16 (talk-face, `190c29a`): WS3 merged: `E` in front of a valley or hamlet resident opens the S09 talk
>   panel, and the resident stops and turns to the player while it is open (talk-face).*
> - **Shell:** the World Codex, the `EN`/`PSEUDO` toggle and Watch History First are on Realm Tools, which a release
>   build no longer constructs (WS1, `test_release_dev_gate` 10/10); the developer console is off in release builds.
>   The counts are `124` actions and `40` prefs (section 1).
> - The player guide (`tools/release_pkg/HOW_TO_PLAY.txt`) was re-synced to this head the same day.
>
> **Corrected 2026-12-16: this matrix over-states what a player can reach.** What is true on
> `claude/overhaul-integration` `528b684`:
>
> - **Living Valley: the 18 landmarks are hidden.** `show_legacy_kiosk_props` defaults to `false`
>   (`game/scenes/valley/living_valley.gd:56`); the waystones, the 6 stations, the 3 road encounters and the 4
>   wilderness sites are built but invisible (`:404`, `:410`, `:416`, `:422`) and `E` only reaches them when that flag
>   is on (`:2091`). They are **not playable** (lead decision 8). What `E` does reach: the training yard (Ser Aldric's
>   spar, the weapon rack), bandit loot, the dungeon portal, the tavern door (rent a room and rest), the smithy yard
>   (day labour), and otherwise buys one grain (`:2066-2155`).
> - **Valley keys:** quick save is `F5` and quick load `F9` (`data/input/actions.json`; `living_valley.gd:2303-2306`).
>   `B` is now "Toggle Combat Style", not the Chronicle Book (ValleyHUD's ChronicleBook has no caller, plan R19). The
>   Worldline (`F8`), deed keys (`F2`–`F4`), dungeon toggle (`F6`) and hamlet cycle (`F10`) work only with
>   `--dev-shortcuts` (`living_valley.gd:42`, `:2262`, `:2293-2301`); the dungeon portal is entered with `E`.
> - **Talk, Flame/Tide/Storm magic and the crime and witness chain are in the inn scene only**; the valley's `G` is a
>   generic bolt with a staff in hand (plan R13, R15, R16).
> - **Market, Inventory and Crafting** open in the valley with no item ledger bound (plan R20, R21).
> - **Sunken Vault Dungeon:** combat does not tick in Hollowbone Barrow and no monsters live there (plan R25).
> - **Shell:** the World Codex, the `EN`/`PSEUDO` locale toggle and Watch History First are on the developer-only
>   Realm Tools panel (`game/scenes/menu/main_menu.gd:1624-1632`, `:1707`, `:1719`), not on the player's title. The
>   developer console is on in live play (`game/ui/world_hud_orchestrator.gd:79`) until WS1 gates it. The action and
>   preference counts are `122` and `40` (section 1), not `79` and `35`.
> - **Performance:** see the section 6 correction.
>
> The player guide (`tools/release_pkg/HOW_TO_PLAY.txt`) was rewritten on 2026-12-16 to list only what is reachable.
> The table below is the 2026-12-13 record.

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
