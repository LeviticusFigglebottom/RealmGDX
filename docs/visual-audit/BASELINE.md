# Visual audit baseline

**Template, not yet filled.** Phase 0 of the overhaul fills every blank in this file on the PC, before any change to
game code. Nothing below has been rendered or measured yet, except the headless check results marked as such.

- Commit measured: `________` (fill in `git rev-parse --short HEAD`)
- Machine and GPU: ________
- Renderer: Forward+ (Vulkan), as the game ships
- Date: ________

## 1. How to fill this file

1. Write `tools/visual_audit/capture_contact_sheet.gd` (Phase 0). It drives the real scenes to fixed camera poses and
   saves one PNG per shot, part and resolution, using the file names that
   `python3 tools/visual_audit/contact_sheet.py list` prints. The shot list, scenes, framing and criteria are in
   `tools/visual_audit/shots.json`; its `res://` paths are relative to the Godot project in `game/`. If the capture
   script has to live inside the project to run (beside `game/tools/capture.gd`), keep it there and have it read
   `../tools/visual_audit/shots.json`. Do not use the staged `capture_*_showcase.gd` scenes as evidence.
2. Save the baseline captures to `docs/visual-audit/baseline/`.
3. Check the folder: `python3 tools/visual_audit/contact_sheet.py check docs/visual-audit/baseline`. It fails on a
   missing file, a wrong size or a file that is not a PNG, and warns about likely-blank or identical captures.
4. Build the sheet to look at:
   `python3 tools/visual_audit/contact_sheet.py sheet docs/visual-audit/baseline --out /tmp/baseline_sheet.html`.
5. Paste the table from
   `python3 tools/visual_audit/contact_sheet.py table docs/visual-audit/baseline --link-prefix baseline/`
   into section 3, then mark each shot pass or fail and say why in a few words.
6. Run the PR #30 checks and fill section 4, then measure section 5 and walk the surfaces in section 6.

For the final report, capture the same list again to `docs/visual-audit/after/` and build the before-and-after sheet
with `--before docs/visual-audit/baseline`.

## 2. What actually plays

Start from the title screen with a new journey, as a player would. One line per route.

| Route | Reaches it from a clean start? | How, and what breaks |
|---|---|---|
| Title → New Journey → Living Valley | | |
| Valley → Belorgard square | | |
| Valley → Sunken Flagon interior | | |
| Valley → outer highroad, bridge and mill | | |
| Valley → Deepwood, shrine and watchtower | | |
| Hamlet scene (`hamlet_demo.tscn`) | | |
| Inn scene (`inn_evening.tscn`) | | |
| A combat encounter (bandit or wolf) | | |
| Each player screen (journal, inventory, character, crafting, map, codex) | | |
| Save, quit to title, load that save | | |

## 3. Contact sheet

Paste the generated table here. Result is pass or fail against the shot's own criteria, judged by eye on the image.

| Shot | What it must show | Gates | 1920×1080 | 2560×1080 | Result | Notes |
|---|---|---|---|---|---|---|
| 01 Title screen | | | | | | |
| 02 Pause menu and settings | | | | | | |
| 03 HUD with a live bark caption | | | | | | |
| 04 Hero turnaround | | | | | | |
| 05 Sword and shield, idle and block | | | | | | |
| 06 Two-handed and ranged poses | | | | | | |
| 07 Belorgard square | | | | | | |
| 08 Cottage and Sunken Flagon close-up | | | | | | |
| 09 Highroad, stone bridge and watermill | | | | | | |
| 10 Deepwood, shrine and ruined watchtower | | | | | | |
| 11 Live combat encounter | | | | | | |
| 12 Safe frame and performance | | | | | | |

Shots 02 and 03 also have a 1280×720 capture; note any clipping there in the Notes column.

## 4. Automated checks (PR #30)

Headless results on `fb3428b`, from PR #30's description, are filled in. Re-run on the commit above and replace them;
the three probe checks need Godot on the PC.

| Check | Result | Numbers |
|---|---|---|
| `rig_scale` | FAIL (headless, fb3428b) | player rig at 1.26, 1.36, 1.26 in `living_valley.gd` |
| `road_vignettes` | FAIL (headless, fb3428b) | 6 of 6 roads fail; longest bare stretch 167 m |
| `ui_layout` | FAIL (headless, fb3428b) | 11 full-screen menu panels |
| `gear_clearance` | not run (needs probe) | |
| `ground_confetti` | not run (needs probe) | |
| `perf_budget` | not run (needs probe) | |

## 5. Performance

Measure with the perf overlay on, 60 s per row, orbiting and moving. Budget: 350 draw calls or fewer, 60 to 120 FPS.

| Scene and view | Resolution | FPS min / avg | Frame time p95 (ms) | Draw calls | Notes |
|---|---|---|---|---|---|
| Valley, Belorgard square, third person | 1920×1080 | | | | |
| Valley, Belorgard square, third person | 2560×1080 | | | | |
| Valley, highroad at speed | 1920×1080 | | | | |
| Valley, Deepwood | 1920×1080 | | | | |
| Combat encounter | 1920×1080 | | | | |
| Title screen | 1920×1080 | | | | |

## 6. Surface list

Numbering from `docs/UI_GODOT_AUDIT_SPEC.md` §1.1. Mark whether a player reaches each one in live play today, how,
and the capture that shows it (a shot above or an extra file in `baseline/`).

| # | Surface | Reached in live play? | How | Capture | Notes |
|---|---|---|---|---|---|
| S01 | Main menu (title) | | | | |
| S02 | New Journey wizard | | | | |
| S03 | Load Journey | | | | |
| S04 | Settings (title and in game) | | | | |
| S05 | Pause menu | | | | |
| S06 | Gameplay HUD | | | | |
| S07 | Captions and bark subtitles | | | | |
| S08 | Notice toasts and arrival digest | | | | |
| S09 | Dialogue panel | | | | |
| S10 | Journal | | | | |
| S11 | Inventory and equipment | | | | |
| S12 | Character and progression | | | | |
| S13 | Crafting | | | | |
| S14 | Market and shop | | | | |
| S15 | World and local map | | | | |
| S16 | Chronicle viewer | | | | |
| S17 | World codex | | | | |
| S18 | Waypost travel | | | | |
| S19 | Dark-place override | | | | |
| S20 | Onboarding hints | | | | |
| S21 | Companions and property | | | | |
| S22 | Banking and council | | | | |
| S23 | Crime and standing | | | | |
| S24 | Calendar HUD, season ribbon, atlas status pill | | | | |
| S25 | Notice board | | | | |
| S26 | Activity-station modal | | | | |
| S27 | Road-encounter modal | | | | |
| S28 | Wilderness-site modal | | | | |
| S29 | World-space text | | | | |
| S30 | Main-menu extras | | | | |
| S31 | Developer surfaces | | | | |
| S32 | Scene-local copies (hamlet, inn, dungeon) | | | | |
