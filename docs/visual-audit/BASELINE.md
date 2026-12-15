# Visual audit baseline

Filled on the PC in Phase 0 of the overhaul, before any change to game code. Every claim below comes from the running
game: a real Forward+ window, the real scenes, the game's own camera.

- Commit measured: `6fac1e0`
- Machine and GPU: Aaron's PC, AMD Radeon RX 9070 XT (Vulkan), 3440×1440 monitor
- Renderer: Forward+ (Vulkan), as the game ships
- Date: 2026-12-15
- Graphics preset: **High** for the sheet and the performance rows. A new journey starts on **Medium**.

## 1. How this was made

| What | Script | Output |
|---|---|---|
| The 12 shots (56 PNGs) and 36 extra surface shots | `game/tools/visual_audit/capture_contact_sheet.gd` (`extras=1`) | `baseline/`, `baseline/extra/` |
| The player route and the 30-second performance paths | `game/tools/visual_audit/route_perf.gd` (through `launcher.tscn`, with its own saves and prefs folders) | `baseline/route.json`, `baseline/perf.json`, `baseline/extra/x7*.png` |
| What the draw-call counter counts | `game/tools/visual_audit/draw_call_calibration.gd` | `baseline/draw_call_calibration.json` |
| The six automated gates | `tools/overhaul_checks/run_probes.sh` (report only) | `baseline/overhaul_checks_summary.md` |

`python -I -B tools/visual_audit/contact_sheet.py check docs/visual-audit/baseline` passes (56 of 56). The PNGs are
reduced to a 256-colour palette to keep the repository small; sizes are exact.

Three things about the captures that a reader should know:

1. **The valley's clock does not run.** A new journey starts at hour 0 (the Chronicle tick) and stays there: the
   weather is only re-applied on events, and the tick does not advance while you walk. The game as played is a foggy
   midnight (`extra/x00_first_frame_as_played`, `extra/x70_new_journey_first_frame`), and the location banner says
   "Starlit Night" at any hour. The shots name a time of day, so the capture script hands the game's own
   `AtmosphereRig` the same weather snapshot with the hour replaced. Nothing else is staged.
2. **Shot 03's caption is pushed, not spoken.** No valley NPC said the merchant line on its own in the capture window,
   so the script calls `CaptionStrip.push_caption` with the brief's text, as the UI probe does.
3. **Shot 10 cannot be framed as the brief describes.** The wayside shrine is on the east highroad; the watchtower is
   180 m to the south-west. The capture is the Deepwood trail.

## 2. What actually plays

Driven through `res://scenes/launcher.tscn` by calling the functions the menu buttons call (`baseline/route.json`).

| Route | Reaches it from a clean start? | How, and what breaks |
|---|---|---|
| Title → New Journey → Living Valley | Yes | The wizard's last button (`launch_new_world`) lands in the valley at the Belorgard crossroads, at midnight, on the Medium preset. The wizard itself is six dense full-screen pages (`extra/x73_*`). |
| Valley → Belorgard square | Yes | You spawn in it. |
| Valley → Sunken Flagon interior | **No** | The tavern in the valley is a shell. The interior is only in the separate inn scene. |
| Valley → outer highroad, bridge and mill | Yes | Walkable. The bridge and mill are 66 m and 102 m west of the crossroads. |
| Valley → Deepwood, shrine and watchtower | Yes | Walkable; three separate places (see note 3 above). |
| Hamlet scene (`hamlet_demo.tscn`) | Yes, by realm travel | Loads, at **5 FPS** (9,504 draw calls, 52 M triangles). Its HUD is a developer status line. |
| Inn scene (`inn_evening.tscn`) | Yes, by realm travel | Loads, 69 FPS average, 38 FPS 1% low, 2,535 draw calls. A controls help block covers the lower right. |
| A combat encounter (bandit or wolf) | Yes | Bandits engage at the watchtower camp. Once an enemy arrow has been freed, `valley_combat_encounters.gd:1365` raises "Trying to cast a freed object" **every tick** (8,177 times in one capture run). |
| Each player screen (journal, inventory, character, crafting, map, codex) | Yes | All ten hub screens, the codex, the atlas and the notice board open. All are full-screen (`extra/x10_*`, `x20`–`x22`). |
| Save, quit to title, load that save | Yes | Quick save, return to title, Continue: the hero is back at the saved spot. |

## 3. Contact sheet

Result is pass or fail against the shot's own criteria, judged by eye on the image. **0 of 12 pass.**

| Shot | What it must show | Gates | 1920×1080 | 2560×1080 | Result | Notes |
|---|---|---|---|---|---|---|
| 01 Title screen | Live voxel diorama behind the menu, 5 or fewer main buttons, no test or developer items, no checkerboard backdrop, margins at least 20 px. | ui_layout, UI_GODOT_AUDIT_SPEC 3.7 | [01](baseline/01_title_1920x1080.png) | [01](baseline/01_title_2560x1080.png) | FAIL | The backdrop is broken: the camera sits inside a ground slab, so a grey plane and a black wedge cut across the frame; smooth cone trees and a flat-shaded hut, not voxel craft. Five buttons, no developer items, margins fine. |
| 02 Pause menu and settings | Pause is a column, not a full-screen panel. Settings is a centred window. Every tab legible and nothing clipped from 720p to 2560x1080. | ui_layout, UI_GODOT_AUDIT_SPEC 3.7 | [02a](baseline/02a_pause_column_1920x1080.png) [02b](baseline/02b_pause_settings_graphics_1920x1080.png) [02c](baseline/02c_pause_settings_audio_1920x1080.png) [02d](baseline/02d_pause_settings_controls_1920x1080.png) [02e](baseline/02e_pause_settings_gameplay_1920x1080.png) | [02a](baseline/02a_pause_column_2560x1080.png) [02b](baseline/02b_pause_settings_graphics_2560x1080.png) [02c](baseline/02c_pause_settings_audio_2560x1080.png) [02d](baseline/02d_pause_settings_controls_2560x1080.png) [02e](baseline/02e_pause_settings_gameplay_2560x1080.png) | FAIL | Pause is a clean centred column (pass). Settings is one small panel with six rows and no tabs, so b to e are the same image; controls and gameplay settings do not exist in game. Text is about 9 px tall at 1080p. The title-screen settings (extra/x74_*) is a different, full-screen UI. |
| 03 HUD with a live bark caption | Caption is a one-line pill at the bottom centre, 48 px tall or less. Vitals and weapon slots at the bottom left with no clipping. Compass and prompts inside the safe frame. | ui_layout, UI_GODOT_AUDIT_SPEC 3.3, UI_GODOT_AUDIT_SPEC 3.6 | [03](baseline/03_hud_caption_1920x1080.png) | [03](baseline/03_hud_caption_2560x1080.png) | FAIL | Caption is one line and 46 px tall (pass) but shows the role id "merchant" and sits on a 910 px wide bar. HUD text is about 9 px tall and unreadable; compass is a grey slab. The hero fills the middle third of the frame and hides what he faces. |
| 04 Hero turnaround | One voxel body with voxel armour, uniform voxel scale, no smooth Craft_* pieces, feet on the ground. | rig_scale, gear_clearance, VOXEL_GEAR_SPEC 3 | [04a](baseline/04a_turnaround_front_1920x1080.png) [04b](baseline/04b_turnaround_back_1920x1080.png) [04c](baseline/04c_turnaround_left_1920x1080.png) [04d](baseline/04d_turnaround_right_1920x1080.png) | [04a](baseline/04a_turnaround_front_2560x1080.png) [04b](baseline/04b_turnaround_back_2560x1080.png) [04c](baseline/04c_turnaround_left_2560x1080.png) [04d](baseline/04d_turnaround_right_2560x1080.png) | FAIL | Blocky voxel head, hands and legs under a smooth green surcoat, smooth blue-grey pauldrons, belt and helm visor. Idle holds the sword straight up over the head. Body stretched 1.26 / 1.36 / 1.26. |
| 05 Sword and shield, idle and block | Shield strap sits on the forearm. No weapon or shield passing through the arm or torso. | gear_clearance, VOXEL_GEAR_SPEC 4 | [05a](baseline/05a_sword_shield_idle_1920x1080.png) [05b](baseline/05b_sword_shield_block_1920x1080.png) | [05a](baseline/05a_sword_shield_idle_2560x1080.png) [05b](baseline/05b_sword_shield_block_2560x1080.png) | FAIL | Smooth-shaded shield and thin smooth sword on a voxel arm; shield edge passes through the upper arm and torso in idle; in block the sword crosses the face. |
| 06 Two-handed and ranged poses | Same voxel scale and materials on every weapon, both hands on the grip, bow draw and staff cast lined up. | gear_clearance, rig_scale, VOXEL_GEAR_SPEC 4 | [06a](baseline/06a_poses_dane_axe_1920x1080.png) [06b](baseline/06b_poses_warhammer_1920x1080.png) [06c](baseline/06c_poses_spear_1920x1080.png) [06d](baseline/06d_poses_bow_1920x1080.png) [06e](baseline/06e_poses_staff_1920x1080.png) | [06a](baseline/06a_poses_dane_axe_2560x1080.png) [06b](baseline/06b_poses_warhammer_2560x1080.png) [06c](baseline/06c_poses_spear_2560x1080.png) [06d](baseline/06d_poses_bow_2560x1080.png) [06e](baseline/06e_poses_staff_2560x1080.png) | FAIL | Every kit stands in the same arm-up pose; the axe, hammer and spear heads are above the frame or hidden behind the head; bow shows no draw and the staff no cast. Weapons are thin smooth meshes. |
| 07 Belorgard square | Villagers walking, sitting and working on their schedules. No glowing kiosk poles or floating signs. | ground_confetti, AI_BEHAVIOR_AUDIT_SPEC, VOXEL_WORLD_OVERHAUL_SPEC 5 | [07](baseline/07_belorgard_square_1920x1080.png) | [07](baseline/07_belorgard_square_2560x1080.png) | FAIL | Readable square with a few villagers standing, but buildings are flat-textured boxes on a smooth green heightfield with low-poly smooth trees. No one sits or works. The hero blocks the centre. |
| 08 Cottage and Sunken Flagon close-up | Timber, plaster, thatch and stone read clearly, crisp rooflines, warm windows, no single 1/16 m cubes scattered on the ground. | ground_confetti, VOXEL_WORLD_OVERHAUL_SPEC | [08](baseline/08_cottage_flagon_1920x1080.png) | [08](baseline/08_cottage_flagon_2560x1080.png) | FAIL | Flat plaster-and-beam texture on box walls, no frame-first timber depth, bare smooth lawn right up to the walls. No confetti (the valley has no ground voxels at all). |
| 09 Highroad, stone bridge and watermill | Something along the road every 45 to 75 m (walls, hedges, milestones, the bridge, travellers). No bare flat lawn. | road_vignettes, VOXEL_WORLD_OVERHAUL_SPEC 5.1 | [09](baseline/09_highroad_bridge_mill_1920x1080.png) | [09](baseline/09_highroad_bridge_mill_2560x1080.png) | FAIL | Bridge is visible; no mill in view, no walls, hedges or milestones along the road; smooth river sheet. A dark post fills the left edge because the camera sits against it. |
| 10 Deepwood, shrine and ruined watchtower | Layered tree canopies, stepped cliffs and trails, clean distance haze. | ground_confetti, VOXEL_WORLD_OVERHAUL_SPEC | [10](baseline/10_deepwood_shrine_tower_1920x1080.png) | [10](baseline/10_deepwood_shrine_tower_2560x1080.png) | FAIL | Bare dirt track through smooth grass with scattered low-poly trees. The shrine is on the east highroad and the watchtower 180 m away, so the frame the brief asks for does not exist in this world. |
| 11 Live combat encounter | Readable wind-up, swing arc that matches the voxel style, block and parry sparks, a target bar that comes and goes, fair camera framing. | COMBAT_CONTROLS_AUDIT_SPEC 4 | [11a](baseline/11a_combat_windup_1920x1080.png) [11b](baseline/11b_combat_block_spark_1920x1080.png) | [11a](baseline/11a_combat_windup_2560x1080.png) [11b](baseline/11b_combat_block_spark_2560x1080.png) | FAIL | A bandit was in wind-up 4 m ahead when 11a was taken, and he cannot be seen: the hero covers the centre of the frame. No target bar, no telegraph, no spark in 11b. The camp is a palisade of smooth stakes on a lawn. |
| 12 Safe frame and performance | Every HUD cluster 20 px or more from the edge. 350 draw calls or fewer. 60 to 120 FPS while orbiting and moving (record the numbers in BASELINE.md). | ui_layout, perf_budget | [12](baseline/12_safe_zone_perf_1920x1080.png) | [12](baseline/12_safe_zone_perf_2560x1080.png) | FAIL | HUD clusters are inside the frame, but 458 draw calls at this pose and up to 1,315 on the path (budget 350). Frame rate is fine: 132 FPS average, 91 FPS 1% low. |

Shots 02 and 03 at 1280×720: the layout is the same as at 1080p (one 16:9 layout), so nothing clips, but the
9 px HUD and settings text becomes 6 px.

What the sheet shows, in short:

- **The valley is not the game the hamlet, inn and dungeon scenes are.** Those three scenes (`extra/x77_scene_*`) are
  dense, warm voxel craft: bunting, market stalls, timber frames with depth, lit interiors. The valley is flat-textured
  boxes on a smooth green heightfield with low-poly trees (`07`–`10`, `extra/x40_*`, `extra/x50_*`). The east highroad
  from 130 m to 220 m is paving, lawn and four trees.
- **The hero is two art styles** (`04`–`06`): voxel head, hands and legs; smooth surcoat, pauldrons, belt, shield and
  weapons. Every weapon idles in the same sword-overhead pose.
- **The camera puts the hero in the way.** He is centred and close, and covers the middle third of every third-person
  frame, including the enemy he is fighting (`11a`).
- **Menus are full-screen pages of 9 px text** (`extra/x10_*`, `x20`–`x22`, `x72`–`x74`). The pause column is the one
  surface that already has the right shape.
- **The waterfall is a white sheet** (`extra/x40_landmark_waterfall_cascade`), and walking to the watermill puts the
  hero waist-deep in the pond (`extra/x40_landmark_watermill`).

## 4. Automated checks (PR #30)

Run on `6fac1e0` with all five probes (`baseline/overhaul_checks_summary.md`). All six fail.

| Check | Result | Numbers |
|---|---|---|
| `rig_scale` | FAIL | player rig at 1.26, 1.36, 1.26 in `living_valley.gd:1241` |
| `road_vignettes` | FAIL | 5 of 6 roads fail; longest bare stretch 167 m (limit 75); 12 roadside scenes over 1,004 m of road (14 needed) |
| `ui_layout` | FAIL | 11 full-screen surfaces outside the allow list; 230 runtime findings; 0 rotated text |
| `gear_clearance` | FAIL | 28 item and bone pairs clip past the limit, deepest 4.0 voxels (warhammer into the head); 15 smooth meshes; 12 `Craft_*` overlays |
| `ground_confetti` | FAIL | hamlet 16,215 single voxels; region 1,457; the valley is a heightfield, so it has none and also has no voxel ground |
| `perf_budget` | FAIL | worst 9,281 draw calls and 4.8 FPS 1% low (the hamlet scene; the probe window was 1600×900) |

## 5. Performance

1920×1080 unless noted, High preset, vsync off, 30 seconds per row on a fixed scripted path (`baseline/perf.json`).
Budget: 350 draw calls or fewer, 60 FPS 1% lows.

| Scene and path | Resolution | FPS min / 1% low / avg | Frame ms p50 / p95 / max | Draw calls p50 / max | Notes |
|---|---|---|---|---|---|
| Title screen | 1920×1080 | 61.1 / 101.4 / 269.6 | 4.79 / 7.12 / 16.4 | 64 / 64 | 183,246 triangles at peak |
| Valley, Belorgard square, third person (walk a circle, camera orbits) | 1920×1080 | 75.0 / 90.7 / 132.4 | 7.60 / 9.12 / 13.3 | 678 / 1315 | 14,279,169 triangles at peak |
| Valley, Belorgard square, third person (walk a circle, camera orbits) | 2560×1080 | 49.8 / 81.1 / 131.3 | 7.62 / 9.33 / 20.1 | 832 / 1434 | 21,291,594 triangles at peak |
| Valley, east highroad at speed (crossroads to the east edge, 8 m/s) | 1920×1080 | 8.5 / 69.7 / 133.9 | 7.38 / 9.42 / 117.0 | 243 / 640 | 14,108,253 triangles at peak |
| Valley, Deepwood trail end to end | 1920×1080 | 77.4 / 90.7 / 136.0 | 7.36 / 8.99 / 12.9 | 222 / 305 | 7,091,109 triangles at peak |
| Combat encounter (bandit camp, blocking, camera orbits) | 1920×1080 | 57.6 / 85.4 / 131.6 | 7.64 / 9.09 / 17.4 | 409 / 1006 | 6,518,369 triangles at peak |
| Hamlet scene, standing where it starts | 1920×1080 | 4.3 / 4.3 / 5.1 | 195.45 / 214.31 / 232.7 | 9438 / 9504 | 52,151,070 triangles at peak |
| Inn scene, standing where it starts | 1920×1080 | 33.7 / 37.8 / 69.4 | 14.27 / 16.47 / 29.7 | 2503 / 2535 | 23,953,308 triangles at peak |
| Dungeon scene, standing where it starts | 1920×1080 | 28.8 / 61.7 / 80.6 | 12.36 / 13.39 / 34.8 | 2376 / 2402 | 25,555,522 triangles at peak |

- **Frame rate in the valley is fine** (70 to 91 FPS 1% lows); the highroad row has one 117 ms hitch.
- **Draw calls are not**: 222 to 832 at the median and up to 1,434 at the worst frame, against 350.
- **The hamlet scene runs at 5 FPS** and the inn at 38 FPS 1% low. Their look is the target; their build is not.

### What the draw-call counter counts (calibration)

`baseline/draw_call_calibration.json`, Forward+ with the depth prepass on:

| Scene | Draw calls |
|---|---|
| 100 boxes, each its own material, no light | 100 |
| the same with an unshadowed sun | 100 |
| the same with a shadowed sun, 1 split | 200 |
| the same with a shadowed sun, 4 splits | 452 |
| 100 boxes sharing one mesh and one material | 1 |
| Valley at spawn, High | 624 |
| Valley at spawn, hero hidden | 459 (the hero costs 165) |
| Valley at spawn, sun shadow off | 135 |
| Valley at spawn, sun shadow off and hero hidden | 102 (the hero costs 33) |

So: **the depth prepass does not double the count; every shadow cascade a mesh falls in adds a call.** On High the
sun has four splits, and a caster costs up to five calls per mesh, not the 1.5 the budget calculator assumes
(`tools/ai_budget`). Shadows are 489 of the 624 calls at spawn, and the hero alone is 29 visible meshes and 165 calls.
Identical meshes with one material collapse to one call. The valley's own `get_total_draw_call_estimate()` says 234
where the renderer says 624. The 350 budget therefore needs three things together: single-mesh rigs, far fewer and
larger world meshes, and a shadow setup that does not put every caster in every cascade.

## 6. Surface list

Numbering from `docs/UI_GODOT_AUDIT_SPEC.md` §1.1. "Capture" is a file in `baseline/` or `baseline/extra/`.

| # | Surface | Reached in live play? | How | Capture | Notes |
|---|---|---|---|---|---|
| S01 | Main menu (title) | Yes | launcher | `01_title`, `x71` | broken backdrop |
| S02 | New Journey wizard | Yes | title | `x72_title_new_game`, `x73_*` | six full-screen pages; 275 raw world knobs on one of them |
| S03 | Load Journey | Yes | title | `x72_title_load_game` | full-screen, empty-state text only |
| S04 | Settings (title and in game) | Yes | title; pause | `x74_*`, `02b` | two different UIs; in game has 6 rows and no tabs |
| S05 | Pause menu | Yes | Esc | `02a` | right shape already |
| S06 | Gameplay HUD | Yes | always | `03`, `12` | 9 px text, grey compass slab, no crosshair or lock-on marker |
| S07 | Captions and bark subtitles | Yes | ambient lines | `03`, `x00` | one line; shows role ids |
| S08 | Notice toasts and arrival digest | Yes | on arrival and on waystone | `x23_waystone` | two stacked dark boxes at the right edge |
| S09 | Dialogue panel | Inn scene only | talk | `x77_scene_inn` | not mounted in the valley |
| S10 | Journal | Yes | hub | `x10_hub_journal` | full-screen |
| S11 | Inventory and equipment | Yes | hub | `x10_hub_inventory` | full-screen, empty |
| S12 | Character and progression | Yes | hub | `x10_hub_character` | full-screen, "No character progression ledger is bound for this slot" |
| S13 | Crafting | Yes | hub | `x10_hub_crafting` | full-screen |
| S14 | Market and shop | Yes | hub | `x10_hub_market` | full-screen |
| S15 | World and local map | Yes | hub; atlas | `x10_hub_map`, `x22_atlas` | two map surfaces |
| S16 | Chronicle viewer | Yes | hub | `x10_hub_chronicle` | full-screen |
| S17 | World codex | Yes | waystone; title | `x20_codex`, `x72_title_codex` | full-screen |
| S18 | Waypost travel | Yes | realm travel | not captured as a panel | travel itself works (`route.json`) |
| S19 | Dark-place override | Yes | dungeon scene | `x77_scene_dungeon` | skin switch |
| S20 | Onboarding hints | No | suppressed on a clean start | – | |
| S21 | Companions and property | Yes | hub | `x10_hub_companions` | full-screen, empty |
| S22 | Banking and council | Yes | hub | `x10_hub_council` | full-screen, empty |
| S23 | Crime and standing | Yes | hub | `x10_hub_crime` | full-screen, empty |
| S24 | Calendar HUD, season ribbon, atlas status pill | No | hidden by default | – | |
| S25 | Notice board | Yes | board | `x21_notice_board` | full-screen, three dense columns |
| S26 | Activity-station modal | Yes | E at a station | not captured (`smithy` is not a station id) | prompt "[E] Work at the Smithy" shows in `07` |
| S27 | Road-encounter modal | Yes | E at an encounter | `x25_road_encounter` | right-side card, the better shape |
| S28 | Wilderness-site modal | Yes | E at a site | `x26_wilderness_site` | right-side card |
| S29 | World-space text | Yes | signs | `x70`, `x77_scene_hamlet` | large floating sign boards |
| S30 | Main-menu extras | Yes | title | `x72_title_coop`, `x72_title_credits` | co-op lobby shows sync hashes; credits is the raw markdown file |
| S31 | Developer surfaces | Yes | perf HUD | `12` | |
| S32 | Scene-local copies (hamlet, inn, dungeon) | Yes | those scenes | `x77_scene_*` | each scene has its own HUD |
