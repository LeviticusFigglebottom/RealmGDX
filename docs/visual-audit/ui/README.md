# UI track: evidence and gates

Branch `claude/overhaul-ui`, on integration `30aea9c` (camera, gear, AI). Measured on 2026-12-15, Godot 4.8-beta5,
Windows, AMD Radeon RX 9070 XT, Forward+.

**Read this first.** The track was finished in two sittings. The images and the windowed layout probe are from the
first one (12:29 to 13:20). The second one was headless only, because the PC was in use: it reviewed the paused
work, fixed what was left, and re-ran every gate that runs without a window. So:

- every headless gate below was run on the final code, at low priority, one process at a time;
- the images show the code as it was when they were taken (title 13:06, the rest 13:14 to 13:20), and three things changed after them (listed under
  [Windowed runs owed](#windowed-runs-owed));
- three long CI runs were not repeated on the final code, by instruction (listed under
  [Long runs owed](#long-runs-owed)), and their last results are given with the time they were taken.

## What was built

- **Kit** (`game/ui/kit/`): four realm materials as texture art (menu gilt, manuscript, forge iron, HUD iron), a
  nine-slice, `UiWindow` (title, tabs, scroll, footer, scrim, docking) and `UiMetrics` (900-unit canvas, 32-unit
  safe margin, text floors, layer table). 111 textures, all written by `tools/ui_art/gen_ui_art.py`.
- **Title stage:** the Belorgard village green as a live backdrop, meshed from a baked crop of the real hamlet, with
  a camera pose that is checked against the voxels before it is used. Nav column of five buttons; Continue is
  hidden when there is no save; Co-op and Credits are text links; developer entries are inside Realm Tools.
- **New Journey:** two steps (your realm, where you begin) and an Advanced window with two tabs. World Rules shows
  29 common rules with names and one-line descriptions written for a player; the other 246 and the dotted keys are
  behind a filter and an "Expert: show rule keys" switch.
- **One settings window** for the title and the pause menu: five tabs, rows built from the pref schema, key
  bindings, a live text-size preview.
- **Pause:** a gilt arch column beside the world, and a cold-iron variant of the same arch for dark places.
- **HUD:** compass, vitals, four weapon slots, context prompt, region banner, toasts, crosshair and lock-on plate, all
  inside the safe frame. The region banner reads the hour from the atmosphere rig (`get_time_of_day_label()`).
- **Captions:** one line in a pill, a named speaker on the same line for every spoken source (from the caller, else
  from the cue, else "A voice"), long lines shown in parts.
- **Ten hub pages in one window**, codex, atlas and notice board as windows. The notice board was rebuilt on the kit
  (writs on the left, the open writ on the right).
- **One interaction card** for stations, road encounters, wilderness sites and the waystone (S26 to S28). The
  waystone opens its card; the codex opens only from the card's "Read more in the codex".
- **Worldline** is a developer view on `debug_worldline` (F8), read only with `--dev-shortcuts`.
- **Camera adapter:** `AimHudAdapter` draws nothing now. It forwards crosshair, lock marker and target plate to
  `ValleyHUD`; its own drawing was removed.
- **13 culture skins** on texture art, one frame per style group.

### Done in the second sitting

| Change | Files |
|---|---|
| Labels and descriptions for the five camera prefs integration added; `camera.fov_deg` now reads "First-Person Field of View. 55 to 110 degrees"; metre values stepped under 1 m show decimals ("0.05 m") instead of rounding to "0 m" | `game/ui/settings_window.gd` |
| Codex chapter tabs no longer cut their counts off ("III. Beasts (20"): with ten tabs in a row the count is in the tooltip | `game/ui/codex/world_codex_screen.gd` |
| Text under 12 units raised to 12: realm signpost (11 places, some at 9), season almanac (2), language pill, chronicle book and worldline (1 each) | `game/ui/realm_travel_signpost.gd`, `hud/calendar_season_hud.gd`, `l10n_runtime_bridge.gd`, `chronicle_book.gd`, `worldline_view.gd` |
| Title backdrop: draw calls counted from what is built and held at or under 350 by turning shadow casters off, farthest first | `game/scenes/menu/title_backdrop.gd` |
| New headless suite: safe zone, text size, upright text, caption rules and the backdrop bound, at three canvas widths | `game/ui/tests/test_ui_safe_zone.gd` |
| Valley INPUT test rewritten to the decided keys (it failed on integration too) | `game/scenes/valley/tests/test_valley_polish.gd` |
| "35 Prefs" in the menu showcase now reads the store's count | `game/scenes/menu/tests/capture_main_menu.gd` |

The first-sitting work was parse-checked before anything else: all 78 changed scripts load headless with no error.

Nothing replaced was kept behind a switch. The old six-step wizard, the two separate settings UIs, the full-screen
codex and the three scene-built modal panels were deleted in the commits that replaced them.

## The images

`before/` is the baseline at `4dcd033`. `after/` is this branch in the first sitting. A file with the same name in both folders
is the same screen. All images are 256-colour PNGs made with `tools/ui_art/quantize_shots.py` (median cut, no
dithering); they show layout, type and contrast, not exact colour (skies band).

| Files | What | Captured with |
|---|---|---|
| `01`, `02a`-`02f`, `03`, `12` | Contact-sheet shots: title, pause column, the five settings tabs, HUD with a caption, safe zone | `game/tools/visual_audit/capture_contact_sheet.gd -- only=01,02,03,12 extras=ui` |
| `x10_hub_*` | The ten hub pages | same run |
| `x20`-`x26` | Codex, notice board, atlas, waystone card, station card, road-encounter card, wilderness-site card | same run |
| `x30_pause_dark_place` | Pause in a dark place (after only) | pause menu with `set_dark_place(true)`, at night on the green |
| `x71`-`x75` | Title and its sub-screens at 1920x1080 | `game/scenes/menu/tools/capture_title_screens.gd` |
| `t06`, `t12`, `t13`, `w*` | Empty load screen, Realm Tools, pseudo-localised title, and the title sub-screens at 2560x1080 (after only) | same tool |

Resolutions: 1920x1080 and 2560x1080 for every contact-sheet shot, and 1280x720 as well for `02*` and `03`, which is
what the sheet asks. The extras are 1920x1080.

Pairs that changed shape: the old six-step New Journey is now two steps and an Advanced window, so
`x73_new_journey_step1` is "Your realm", `step4` is "Where you begin", `step2` is Advanced > World Rules and `step3`
is Advanced > History. Seven baseline images with no screen to pair with were removed (old theme step, duplicate
steps, title codex, first frame after Continue).

`02f_pause_settings_accessibility` has no baseline: the old settings had no such tab.

## Judgement against the art direction

"Whimsical, but not cartoony; serious and dark fantasy in some places, beautiful and regal in others."

Every image in `after/` was opened in the first sitting. In the second, 17 were opened again and judged: title,
both journey steps, Advanced rules at two widths, load cards, pause settings at 720p, dark pause, HUD caption, safe
zone at 21:9, codex, notice board, inventory, and the four cards.

- **Regal:** title, New Journey, Load, Settings, Credits, Co-op, pause. Oxblood leather, gilt frame, small caps. This
  reads as intended at all three resolutions.
- **Dark fantasy:** station, road-encounter, wilderness-site and waystone cards, Arms & Standing, Forge and Anvil,
  Satchel and Belt (riveted iron, ember accent), and the cold-iron pause arch in dark places.
- **Whimsical, not cartoony:** the manuscript pages (journal, chronicle, map, notice board, codex, atlas) with a
  painted vine border and wax seals. No rounded toy shapes, no outlines, no saturated primaries.

Where it falls short:

- **Codex tabs** are cut off in `x20_codex` ("III. BEASTS (20", "VIII. CRAFTS (1", "X. ALMANAC (1"). Fixed in code
  after the shot; the image still shows the fault.
- **Codex content** still reads like a tool: "I. ARCH", "M9", "VOXEL FOOTPRINT 144x156x128 vox". The window, type
  sizes and contrast are fixed; the words are not.
- **Title tagline** sits over a roof in `01_title` and is the hardest line on the screen to read.
- **Atlas** has a navy astronomy strip and coloured pin buttons that belong to no material in the kit.
- **Empty hub pages** (companions, council, crime, an empty satchel) are large blank panels with one line of text.
- **Market slate** is a near-black panel inside a parchment page; the two materials meet without a frame.
- **Road-encounter card** shows four facts and four choices, so its fact list scrolls inside the card at 1080p.
- **Credits** names repository paths and file names (the text is `CREDITS.md`, outside this track).
- **Safe-zone shot `12`** shows the developer performance panel on purpose; it is not player UI.
- **Dark pause** was shot by forcing the dark variant in the village at night, not in a dungeon.

## Gates

"Final" means run headless on the final code. "13:xx" means run in the first sitting and not repeated.

| Gate | Result | Number | When |
|---|---|---|---|
| Parse of every changed script (`--check-only`) | pass | 78 of 78 | final |
| `ui/tests/test_ui_skin.gd` | pass | 362/362 | final |
| `ui/tests/test_ui_safe_zone.gd` | pass | 382/382 | final |
| Safe zone, headless, canvases 1600x900, 2133x900, 1440x900 | pass | 0 of 2367 drawn rects within 25 units of an edge (25 units = 20 px at 1280x720), over 24 surfaces per canvas; 6 HUD clusters per canvas inside | final |
| Text size on those surfaces | pass | smallest 13 units = 15.6 px at 1080p, over 1746 texts (floor 12 units = 14.4 px) | final |
| No font size or font floor under 12 units in UI scripts | pass | 0 in 53 scripts, 305 font-size lines (in `test_ui_safe_zone.gd`) | final |
| All text upright | pass | 0 rotated, same walk; 0 in the static scan | final |
| Caption | pass | one line at all three widths; pill 37.0 units = 44.4 px at 1080p (limit 48); "Merchant: Fine goods, fair weight."; a line with no speaker takes the cue's name ("Guard: Move along.") | final |
| Title backdrop draw calls, by construction | pass | bound 88 (limit 350): 28 mesh surfaces, 28 cast through 2 sun splits, + meadow, 2 hill rings, sky | final |
| Title frame draw calls, measured | pass | 91 at 1920x1080 (430 with 64-voxel chunks, before they were merged to 256) | 13:06, windowed |
| `ui_layout` static scan | pass | 0 rotated text, 0 full-rect surfaces outside the allow list, 0 unbounded autowrap labels, 58 files | final |
| WCAG 4.5:1, skins | pass | 13 skins, in `test_ui_skin.gd` | final |
| WCAG 4.5:1, kit | pass | 220 text/background pairs over 4 materials, worst 4.93:1, in `test_ui_skin.gd` | final |
| `tools/ui_art/gen_ui_art.py --check` | pass | 111 textures, 0 differ from the generator | final |
| `ui_layout` probe, runtime findings | **fail as shipped: 232** | 0 after the two probe fixes below, over 2283 visible rects in 76 runs | 13:09, windowed |
| Safe-zone walk at 1280x720, 1920x1080, 2560x1080, 3840x2160 (valley screens) | pass with the probe fixes | 0 rects within 20 px of an edge | 13:13, windowed |
| Minimum text size, 19 valley screens | pass | 12 canvas units = 14.4 px at 1080p (525 texts) | 13:13, windowed |

The measured title frame (91) is three calls over the counted bound (88): the bound counts scene geometry, the
frame counter also counts what the renderer adds on its own. Both are far under 350.

### What the headless safe-zone suite covers, and what it does not

It builds each surface inside a viewport of the canvas size, because a headless root window has no size to stretch
from. Covered: title, both journey steps, Advanced (rules, history), Load, title Settings (five tabs), Credits,
Co-op, Realm Tools, pause column (gilt and dark), pause Settings (five tabs), HUD with prompt, banner, toast,
crosshair and lock plate, a caption, and the interaction card with four facts and four choices.

Not covered: the hub pages, codex, atlas and notice board, which need the valley loaded. Those were walked by the
windowed probe at 16:9 and 21:9 only; nothing walks them at 16:10. Text drawn by hand on a canvas (the map, the
notice-board clue web, the HUD's own bars) is checked by cluster rect, not glyph by glyph.

### The layout probe (first sitting, windowed)

`game/tests/overhaul_checks/ui_layout_probe.gd` sets the window to the target's aspect ratio at a size that fits the
monitor and scales every rect to the target's pixels (the project stretches `canvas_items` / `keep_height`, so layout
depends only on aspect). 3840x2160 is therefore the 16:9 layout scaled, not a native 4K window. It opens 19 screens
at each of 4 resolutions: HUD, pause, ten hub pages, and through the scene's probe hook the codex, atlas, notice
board, station, road encounter, wilderness site and waystone.

As shipped the check reports 232 runtime findings. None is a visible fault:

- **218** are rows of a scrolled list that lie below their ScrollContainer (codex index and entry text, notice-board
  writs). The probe records a control's full rect and does not clip it to the scroll area, so rows that are not drawn
  are reported as "within 20 px of the edge".
- **14** are rounding. The probe snaps rects to 0.1 px and the check flags any sibling overlap above 4 px2, so two
  stacked labels 1075 px wide that touch are "overlap by 107 px2", and a window inside its scrim is flagged when
  rounding makes the overlap a hair smaller than the window.

With a copy of the probe that clips to scroll areas, and an overlap test that ignores strips under 0.5 px, the same
build gives **0 findings**. The probe and the check belong to another track; both fixes are requested in the UI
requests file (items 15 and 16). Until they land, `overhaul_checks_ci.sh` fails on this gate when given the probe
output.

### What the measurements do not cover

- Kit contrast is computed from each material's ink and the fill colour of the art behind it. The `hud_iron` wash is
  see-through, so text on it also depends on the world behind; cards no longer use it.
- Disabled and placeholder text is below 4.5:1 by design and is listed as exempt in the skin suite.
- Long theme and preset names were checked by eye in `x73_new_journey_step1` and `w02`: the longest today
  ("Shattered Provinces", "Daggerfall Classic") fit on one line with room. No test measures them.

## Tests changed to the new design

No test was deleted. These assertions described the old design and were rewritten:

| Test | Was | Now |
|---|---|---|
| `tests/test_unified_playable_audit.gd` MENU_UX | Continue always shown, quick-entry buttons on the title | Continue hidden without a save, Credits as a text link, quick entries inside Realm Tools |
| `tests/wave8_hud_wiring/test_wave8_hud_perf_l10n.gd` W8D-19 | World preview card, full-screen panel margins | Nav column inside the stage by 26 px or more, no preview card, window margin 26 px or more |
| `tests/wave7_valley/test_wave7_valley_stations.gd` W7-05 | Waystone opens the codex | Waystone opens its card; the codex opens from the card's choice |
| `tests/wave5/test_playable_wave5_integrated.gd`, `tests/grand_audit/test_grand_full_game_e2e.gd` | same | Press the card's choice before checking the codex |
| `tests/wave8_encounters/test_wave8_valley_encounters.gd` W8-06, W8-20, W8-28 | Waystone codex; four action buttons; panel size in fixed pixels | Waystone card; three choices; card size scaled to the viewport |
| `tests/wave9_wilderness/test_wave9_wilderness_sites.gd` W9-06, W9-27, W9-30 | Waystone codex; fixed pixels; quick-switcher tabs | Waystone card; scaled size; opening another site replaces what the one card shows |
| `scenes/valley/tests/test_valley_polish.gd` INPUT | Shift+W and F8 open the worldline, B the chronicle book, F1 burns the granary | W, Shift+W, B and a player's F8 open nothing; F8 opens the worldline only with `--dev-shortcuts`; the book opens through the scene's action; F1 and a player's F2 burn nothing, F2 with the flag does |
| `audio/soundscape/tests/test_soundscape_integrated.gd` | Three sound captions on screen at once | One shown, one waiting; the earlier line is let run out |
| `audio/tests/test_world_audio_bridge.gd`, `people/retinue/tests/test_companion_retinue_integrated.gd`, `scenes/dungeon/puzzles/tests/test_dungeon_puzzles_integrated.gd` | Caption text compared without the speaker; several lines at once | The one-line caption with its speaker; a second line waits |
| `polish/accessibility_verifier.gd` (used by the M14 suite) | Subtitle and bark both on screen | One on screen and one waiting counts as both delivered |

## Suites

Headless, one process per suite. "Base" is `4dcd033`. "Integration" is `30aea9c`, the commit merged into this
branch. Base and integration columns are from the first sitting. A dash means not run there.

### Run on the final code

| Suite | Base | Integration | This branch |
|---|---|---|---|
| `ui/tests/test_ui_skin.gd` | 304/304 | - | 362/362 |
| `ui/tests/test_ui_safe_zone.gd` | new | new | 382/382 |
| `ui/tests/test_calendar_and_console.gd` | 106/106 | - | 106/106 |
| `tests/config_calendar/test_config_validator_and_calendar_hud.gd` | - | - | 28/28 |
| `ui/tests/test_ten_screens_host.gd` | 19/19 | - | 19/19 |
| `ui/screens/tests/test_extra_screens.gd` | 27/27 | - | 27/27 |
| `ui/screens/tests/test_player_screens.gd` | 34/34 | - | 34/34 |
| `ui/codex/tests/test_world_codex_integrated.gd` | 22/22 | - | 22/22 |
| `tests/wave10_codex_guide/test_wave10_codex_and_guide.gd` | - | - | 28/28 |
| `tests/wave9_realm_travel/test_wave9_realm_travel.gd` | - | - | 36/36 |
| `tests/wave7_l10n/test_l10n_runtime_bridge.gd` | - | - | 32/32 |
| `tests/l10n/test_l10n_string_table.gd` | 28/28 | - | 28/28 |
| `scenes/menu/tests/test_m6_integrated.gd` | pass (19322 checks) | - | pass (17358 checks) |
| `scenes/inn/tests/test_ui_reskin.gd` | pass | - | 35/35 |
| `tests/test_overhaul_p1_ui_detox.gd` | 20/20 | - | 20/20 |
| `tests/test_phase_r0_ui_triage.gd` | 8/8 | - | 8/8 |
| `tests/wave8_hud_wiring/test_wave8_hud_perf_l10n.gd` | 27/32 | - | 32/32 |
| `tests/wave7_valley/test_wave7_valley_stations.gd` | 36/36 | - | 36/36 |
| `tests/wave8_encounters/test_wave8_valley_encounters.gd` | 36/36 | - | 36/36 |
| `tests/wave9_wilderness/test_wave9_wilderness_sites.gd` | 38/38 | - | 38/38 |
| `scenes/valley/tests/test_valley_polish.gd` | 21/21 | 20/21 | 21/21 |
| `scenes/valley/tests/test_overhaul_p6b_live_combat.gd` | 10/10 | 10/10 | 10/10 |
| `actors/player/tests/test_mouse_capture_modals.gd` | - | pass | 19/19 |
| `quests/emergent/tests/test_emergent_contracts_integrated.gd` | 26/26 | - | 26/26 |
| `audio/soundscape/tests/test_soundscape_integrated.gd` | 77/77 | - | 77/77 |
| `audio/tests/test_world_audio_bridge.gd` | 82/82 | - | 83/83 |
| `people/retinue/tests/test_companion_retinue_integrated.gd` | 37/37 | - | 37/37 |
| `scenes/dungeon/puzzles/tests/test_dungeon_puzzles_integrated.gd` | - | - | 46/46 |
| `combat/feel/tests/test_combat_feel_integrated.gd` | 49/49 | - | 49/49 |
| `tests/test_live_play_fixes_a.gd` | 5/5 | **4/5** | **4/5**, same check as integration |
| `polish/tests/test_m14_ship_quality.gd` | 234/234 | **227/234** | **230/234**, four of integration's seven |

The two that fail are not UI changes:

- `test_live_play_fixes_a` LFA-01 expects the old camera defaults; it fails the same way on integration.
- `test_m14_ship_quality` fails four `a11y.gamepad_*` checks: actions the camera track added
  (`toggle_view`, `lock_on_switch_left/right`, `weapon_slot_1..4`) and six `open_*` actions have no gamepad binding
  in `data/input/actions.json`. Integration fails the same four, plus three timing checks that passed here.

`test_m6_integrated` counts fewer checks than base (17358 against 19322); 0 failed in both. Why the count fell was
not looked into. It asserts 35 prefs on this branch; integration `ac7b49f` changed it to 40 with the five new rows.

### Lints, on the final code

| Lint | Result |
|---|---|
| `tools/input_lint/input_lint.py` | 122 actions, 0 schema errors; 4 raw-key matches, all in `spikes/hamlet` (none in `game/`) |
| `tools/input_lint/mouse_capture_lint.py check` | 0 errors |
| `tools/input_lint/shortcut_clash_lint.py check` | 0 errors, 0 warnings |
| `tools/determinism_lint/raw_rng_lint.py check` | 0 errors, 0 uses |
| `actors/player/tests/lint_player_singleton.gd` | 211 files, 0 hits |
| `tools/ui_skin_lint/ui_skin_lint.py --strict` | 13 skins, 0 errors, 0 warnings |
| `tools/save_audit/save_audit.py --check docs/SAVES.md` | OK, 364 entry points mapped |
| `tools/fork_drift/fork_drift.py --no-git --check docs/FORK_DRIFT.md` | fresh |

## Windowed runs owed

**Done on `claude/overhaul-polish` (2026-12-15):** all six runs below were made with
`game/tools/visual_audit/ui_owed_shots.gd` and the contact sheet; results and images in
`docs/visual-audit/polish/README.md` (layout probe 0 findings over 2392 rects at four sizes; title 91 draw calls).

Nothing below was run in the second sitting: no Godot window was allowed. Each needs the render lock.

1. **Layout probe**, all four resolutions (1280x720, 1920x1080, 2560x1080, 3840x2160), 19 screens each:
   `godot --path game --script res://tests/overhaul_checks/ui_layout_probe.gd -- out=<dir>/ui_layout.json`, then
   `OVERHAUL_PROBE_DIR=<dir> bash tools/ci/overhaul_checks_ci.sh`. Last run 13:09, before the second sitting's
   edits. Expect 232 findings as shipped (0 real) until requests 15 and 16 land, then 0.
2. **Four-resolution walk by eye**, same four sizes, each of: title, journey step 1 and 2, Advanced rules and
   history, Load, Settings (five tabs), pause, HUD with a caption, ten hub pages, codex, atlas, notice board, the
   four cards. 3840x2160 has never been shot natively; the probe only scales the 16:9 layout.
3. **Re-shoot, because the code changed after the image:**
   - `x20_codex_1920x1080`: tabs without counts (the image shows three cut-off tabs).
   - `02b_pause_settings_graphics` at 1280x720, 1920x1080, 2560x1080 and `x74_title_settings_graphics`,
     `w09_settings_display`: the row now reads "First-Person Field of View". After integration `ac7b49f` is merged
     the Camera section gains four rows (third-person FOV, shoulder offset, distance, target lock) and Gameplay
     gains Aim Assist: shoot `02b` and `02e` then, and check the Display tab still scrolls cleanly at 720p.
   - `01_title_1920x1080`, `01_title_2560x1080`: same picture expected; re-measure draw calls
     (`capture_title_screens.gd` prints them; 91 before, bound 88 plus renderer overhead).
   Command: `capture_contact_sheet.gd -- out=<dir> only=01,02 extras=ui`, and
   `res://scenes/menu/tools/capture_title_screens.gd -- out=<dir>`; then `tools/ui_art/quantize_shots.py`.
4. **Never shot, text was raised from 9-11 to 12 units:** the realm travel signpost (open one at a waypost: route
   badges, "you are here", the visited log and the footer were the small ones), the season almanac's omen and month
   lines, the language pill. Check nothing is cut off or wrapped.
5. **Dark pause in a real dark place:** enter the dungeon and pause; the arch should be the cold-iron one without
   `set_dark_place` being forced. `x30` was shot by forcing it.
6. **Worldline with the developer flag:** run the valley with `-- --dev-shortcuts`, press F8, shoot the window;
   without the flag F8 should do nothing.

## Long runs owed

Skipped on the final code by instruction (the PC was in use). Last results, on the paused work:

| Run | Last result | When | Note |
|---|---|---|---|
| `bash tools/ci/data_tools_ci.sh` | 50/50 gates passed, 113 s | 13:48 | includes input lint, raw RNG lint, save audit, UI skins |
| `bash tools/ci/overhaul_checks_ci.sh` | exit 0: 65/65 tool tests; `ui_layout` static part clean, runtime part NEEDS_PC; `rig_scale` PASS; `road_vignettes` FAIL (world track: 5 of 6 roads); three checks NEEDS_PC | final | not owed; listed here for completeness |
| `powershell -File tools/ci/run_godot_headless_ci.ps1 -Profile core` | not run in either sitting | - | owed in full |
| `tests/test_unified_playable_audit.gd` | 28/28 (base 27/28) | 13:12 | MENU_UX rewritten |
| `tests/slice_release/test_playable_slice_release.gd` | 34/36 (base 32/36) | 13:19 | SR-07 and SR-36 fail on base too |
| `tests/test_playable_wave2_wiring.gd` | pass (base 1 fail) | 13:21 | |
| `tests/test_playable_wave3_wiring.gd` | pass | 13:22 | |
| `tests/wave4/test_playable_wave4_wiring.gd` | 26/29, same as base | 13:22 | |
| `tests/wave5/test_playable_wave5_integrated.gd` | 25/36, same as base | 13:24 | |
| `scenes/tests/test_launcher.gd` | pass | 13:25 | |
| `scenes/tests/test_playable_world_wiring.gd` | 20/24, same as base | 13:45 | |
| `tests/test_unified_m9_m14_playable.gd` | 28/32, same as base (integration 27/32) | 13:46 | |
| `tests/grand_audit/test_grand_full_game_e2e.gd` | 41/44 (integration 40/44) | 13:52 | G24, G29, G30 failed, all three on integration too; the G29 (waystone) assertion was being rewritten when the work was paused and has not been run since |

## Still open

- Requests 15 and 16 (probe clipping, overlap rounding) decide whether the `ui_layout` gate is green in CI.
- The five camera pref rows are labelled but not on this branch; they arrive with integration `ac7b49f`.
- Codex wording, the atlas strip, empty hub pages and the market slate, as listed under the judgement.
- Hub pages for character, companions, council and crime have no ledger bound in the live valley (request 6).
