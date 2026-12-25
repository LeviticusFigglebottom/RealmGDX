# Polish: UI and first-person/combat presentation

Branch `claude/overhaul-polish`, cut from integration `c147d69`. `before/` is the merged integration build
(`realm_claude/integ3_view`, the images the polish brief judged), `after/` is this branch. Every image is a
real-game frame (no staged showcase scene), reduced to a 256-colour PNG with `tools/ui_art/quantize_shots.py`,
and every one was opened at full size and judged against the tone line: whimsical, but not cartoony; serious
and dark fantasy in some places, beautiful and regal in others.

Sources: `game/tools/visual_audit/capture_contact_sheet.gd -- only=01,02,03,06,11 extras=ui`,
`game/tools/visual_audit/ui_owed_shots.gd` (the `walk_*` images; new), `game/tools/visual_audit/fp_combat_frames.gd`
(the `fp_combat_*` images; new), `game/scenes/menu/tools/capture_title_screens.gd` (title draw calls).

## Round three, cloud finish (2026-12-16; merged integration `799aa17`)

The PC lead handed the headless half of round three to a cloud lane (Linux, Godot 4.8-beta5 headless, a 4-core
machine shared with six other agents). Nothing below was rendered; frames are listed under "Owed to the PC".

### Review of the paused work (commits `c6216f5`..`99dbcca`)

The WIP commit itself held only this README and the r3 images; the code was in the five commits before it. Kept
as built: the telegraph marker, quick sparks, banner yielding in a fight, the overhead wind-up, the pad labels,
the G29/G30 test changes. Found and fixed:

1. **Hub crest over real data.** `HubPage.empty_state` showed the page's art and guidance on the *first empty
   line* of a pane, so a Character overview with perks but no faction would have put the crest and "Fight live
   foes..." between the perks and the honours. Once ws7 binds real ledgers that is the common case. Now the art
   and guidance show only while the pane is bare (section headings, rules and empty lines only:
   `HubPage.pane_is_bare`), and the pane is looked at again once the page has finished filling (deferred
   re-settle), so a crest put up for a heading-plus-empty-line goes when a real line follows.
   `set_empty_art` had been inserted between `page_ground`'s doc comment and `page_ground`; moved.
2. **Empty lines in player words.** Bullet glyphs and form-speak gone from the four pages: e.g. "● Roads & gates
   open — no active embargoes or sieges." is now "The roads and gates stand open; no town lies under siege or
   embargo."; "✓ Clean writ — ..." is "Your writ is clean: no bounty stands against you in any jurisdiction.";
   the Crime docket's "Past Trials Settled: 0" is "No trial of yours has yet been settled." (the count stays
   when there are past trials). The bounty and disguise tabs' empty lists are designed empty states.
   `game/ui/strings/en_ui.json` `empty.*` kept in step.
3. **The bandit wind-up across the face was the backhand, not the overhead.** A headless survey of every
   wind-up a valley bandit plays (`valley_combat_encounters._attack_spec`: "strike" alternates right and left,
   "combo_second" is the left backhand, "overhead_chop" is the overhead) found the overhead clean both before
   and after the WIP change, and `blade_left_wind` laying the forearm across the lower face from the front and
   both front three-quarters (held pose and 45 of 50 blend frames). Its fist is lowered 6.0 -> 4.2 voxels
   (cocked under the chin): 0 views and 0 blend frames now. Gated gear clearance is unchanged (right and
   overhead scenarios); a one-off probe of the left swing per kit shows no pair newly past 1 voxel (the
   gripping forearm 0.63 -> 0.78, kite shield on the hand 0.11 -> 0.18).
   Also found, not changed (not a bandit pose; the heavy family): `heavy_overhead_wind` crosses the face from
   the fighter's left three-quarter; `heavy_left_wind` holds the fists before the face. For the AI/feel track.
4. **SR-07 / SR-36** (`tests/slice_release/test_playable_slice_release.gd`). SR-07 asked for the retired pause
   menu (a 2-column `PauseActionGrid`, an "850+" Codex button, an "O Codex · T Almanac · Esc Pause" footer).
   The UI overhaul built spec S05 (one gilt column; the codex is reached from the journal, S17) and the detox
   test now forbids "850+ Entries" on the pause menu. SR-07 now checks S05: one column and no grid, all six
   canonical actions by name in order (Resume first and primary), the place and date over them, and a foot
   line that names the bound pause key. SR-08..10 (fit at 900/720/720 x1.5) unchanged. SR-36 failed only
   because `_failed != 0`; its digest key `pause_grid_columns` became `pause_column_actions` (no golden value
   is compared).
5. **G29/G30** (already changed in the WIP; reviewed): G29 runs with `show_legacy_kiosk_props: true`, as the
   wave 7-9 station tests do since `77ace92`. This is a configuration of the launch, not a weaker assertion,
   but it means **in the default game the waystones cannot be used**: the lead must decide whether waystones
   come back into the world (world track, `living_valley.action_context_interact`). G30 forces the ambient
   season card on for its checks and tests "clear of the vitals cluster" in place of the old `x > 500` slot.
6. **`OVERHAUL_PROBE_DIR` leak** (WS10): `tools/overhaul_checks/tests/test_run_checks.py` unsets it with an
   autouse fixture; with it exported the suite was 64/65, now 65/65.

### New headless gates (all three in the core list, `run_godot_headless_ci.ps1`)

- `ui/tests/test_hub_empty_states.gd` (36): the four pages unbound at 1920x1080 in the hub: art with a texture,
  guidance >= 40 characters, player words (no glyphs, no "slot"/"bound"/"null"/underscores), contrast of the
  guidance and the line on the pane's real ground (nine-slice ground sampled): Character 7.12, Companions 5.87,
  Council 7.59, Crime 7.59 : 1; guidance at the 14 du floor; art inside the detail pane; one crest per pane. Then
  the rule on built panes (no crest under a real line; crest goes when a real line follows) and a Character page
  with a proven blade: 4 tabs hold data, 0 crests over data.
- `rig/tests/test_windup_pose_face.gd` (28): blade overhead, right and left wind-ups, villager body and the
  soldier kit, 22 cameras (11 yaws x standing eye and third-person boom, those that see the face): no point of
  the forearm or fist meshes projects inside the face and in front of it, held or on any blend frame; the
  overhead fist is over the shoulder and beside the head. With the old backhand it fails (held: 6 views; blend:
  45/50 frames).
- `combat/vfx/tests/test_combat_feedback_vfx.gd` (+3, 27): the telegraph is not a disc from 0, 45 and 90 degrees:
  every arc segment on a band at the arc's radius (+-0.75 voxel), open below by 187 degrees centred straight
  down, the middle (inside 0.6 r) 5 % filled (the chevron), and every part flat to the lens (+-0.5 voxel).

### Gates (cloud, after merging `799aa17`)

| Gate | Result |
|---|---|
| `test_hub_empty_states.gd` | PASS 36/36 |
| `test_windup_pose_face.gd` | PASS 28/28 |
| `test_combat_feedback_vfx.gd` | PASS 27/27 |
| `test_hub_window_rule.gd` | PASS 32/32 |
| `ui/screens_m7/tests/test_m7_screens.gd` | PASS 28/28 |
| `rig/tests/test_swing_contact.gd` | 6 failed, the same 6 as before this track (heavy right/overhead contact and negative controls); no blade-left check fails |
| Gear clearance, gated scenarios, 4 kits | PASS: deepest bare 0.9, soldier 0.9, knight 1.0, traveller 0.9 |
| `bash tools/ci/overhaul_checks_ci.sh` | exit 0; 65/65 tool tests (also 65/65 with `OVERHAUL_PROBE_DIR` set, gear_clearance PASS); `ui_layout` static 0/0/0 over 59 files, runtime part NEEDS_PC |
| `bash tools/ci/data_tools_ci.sh` | 54/55; the one failure is `fork_drift doc check`, expected (the lead regenerates FORK_DRIFT.md at merge) |
| `input_lint.py --strict-raw` | 0 raw-key matches |
| `test_playable_slice_release.gd` | SR-01..SR-31 PASS, 0 FAIL (SR-07..SR-10 pass on the new contract); the run never reached SR-32..36: OOM-killed at 2.5-3.2 GB RSS on all 4 attempts (shared 16 GB, no swap, 6-8 other Godot processes). Owed in full on the PC |
| `test_grand_full_game_e2e.gd` | 43/44, orphan delta 0. G24, G29, G30 PASS. G35 FAIL: it pins 122 input actions and integration `799aa17` (ws4 Chronicle Book and Worldline keys) has 124 in `data/input/actions.json`; not this lane's change, for the ws4 owner or the lead |

### Collisions and merge notes

- `living_valley._tick_combat_feedback` is edited here (WIP: `set_telegraph` gets the body; colour-vision mode
  line) and by ws8-dungeon (its first line, `_melee_foes()`); disjoint hunks, `799aa17` merged cleanly.
- `valley_hud.gd`: `_sync_ambient_visibility` and `tick_hud_effects` (banner yields in combat); ws4's hunks are
  other functions; merged cleanly.
- Character/Companions/Council/Crime screens: only `STRINGS`, one `set_empty_art` line in `_ensure_ui` and the
  Crime render functions' empty branches. ws7 had pushed nothing to these files when checked; its data binding
  should not touch these lines. The empty states are the fallback: the crest and guidance step aside on any pane
  that holds data.
- `run_godot_headless_ci.ps1`: three rows added after `test_hub_window_rule`.
- No change to FORK_DRIFT.md (taken from integration at the merge, per the lead).

### Owed to the PC

- **Shots 04-06 and 11** (contact sheet: `capture_contact_sheet.gd -- only=04,05,06,11`), by eye.
- **Hub pages, new journey** (1920x1080, `ui_owed_shots.gd` hub walk): Character, Companions, Council, Crime;
  expect the page's art over the flourish, the empty line, and the guidance line under it; and one page with a
  bound ledger (e.g. Character after a fight) showing no crest.
- **Bandit backhand**: `rig_capture.gd -- poses` with a `blade_left_windup` setup (`windup = [&"blade", &"left"]`)
  from the front three-quarter: the forearm under the chin, the face clear. And a bandit camp fight
  (`ai/tools/capture_ai.gd only=combat`) at a strike/combo_second wind-up.
- The earlier round-three owed list stands (20 clean first-person frames with the new marker; `ui_layout` probe
  at four sizes after the empty-state change; overhead pose re-shoot; strike frame with the upright glint; a
  colour-vision-mode frame).

## Round three (integration `528b684`)

Partway through, the owner took the PC: from then on no windowed Godot (the lead holds the render lock).
Everything below that needs a window is listed under "Owed (windowed)". Headless runs were made at
BelowNormal priority, one at a time.

### What changed

1. **Wind-up telegraph redesigned** (`game/combat/vfx/combat_feedback_vfx.gd`, call site in
   `living_valley._tick_combat_feedback`). The ember ring round the shoulder and the over-head plaque are gone.
   One marker, the same in first and third person, every part a camera-facing bar on a soot backing:
   - a thin arc of 9 notched segments over the head, cold iron at first, lighting in pairs from both ends to
     its crown as the windup runs (5 steps), so the time left is the dark gap;
   - a chevron under the crown pointing at the striker; a heavy blow has two chevrons and a thicker arc
     (shape, not only colour, tells light from heavy);
   - a glint at the weapon (a beast's jaws): a small pip from the start, a four-point upright glint on the last
     15 % of the windup, when the whole marker turns white ("now"). Hidden inside 0.95 m of the lens.
   - colours: amber / red; with `accessibility.colour_blind_cues` set to anything but off, Okabe-Ito sky blue
     / vermillion. The cream strike colour no longer forms a disc: there is no ring.
   Decision: the marker is over the head, not at the feet or the chest, in both views; in first person the
   glint at the blade carries the tell when the head is out of frame.
2. **Hit sparks** no longer hang: 3 cubes thrown at 3.4 m/s with no hang time, gone in 0.16 s (was 0.28 s
   with a 0.05 s hang). **Region banner** stays down while the hero is in combat, so it never sits over a
   first-person wind-up marker (`valley_hud.gd`).
3. **Overhead wind-up pose** (`rig_stances.gd`, `blade_overhead_wind`): the fist is a voxel further out and
   back (-8.2, 10.4, 1.6 from -7.2, 10.2, 2.2), the blade points up and back, the head turns 18 degrees away
   from the fist (was 10). Bandits and the hero share it. Clearance stays inside 1 voxel for every kit.
   Variants that raised the fist behind the head put the pommel through the spaulder on the blend from guard
   (1.2 to 1.4 voxels); this one is the highest that passes.
4. **Hub empty states**: `HubPage.set_empty_art(pane, art, guide)`; the first empty state in a pane so marked
   shows the page's art over its flourish and a line of guidance under its line. Character: the hearth crest;
   Companions: a laurel pair; Council: the medallion; Crime: the wax seal. The Crime docket's
   "● No pending summons..." is now a designed empty state in player words.
5. **Grand audit G29/G30** (cause found, test updated; see below): 44/44.
6. **Requests closed**: input binder labels for Share, Home, paddles 1-4 and touchpad (polish request 2,
   now used by the defaults); `lock_on_encounter_adapter.gd` deleted (camera request 1; the deletion landed in
   the telegraph commit `c6216f5`).

### G29 and G30: causes

- **G29** (waystone `interact` false): `77ace92` (live-play fix, "kiosk poles") put the waystone, station,
  road-encounter and wilderness-site interact inside `if show_legacy_kiosk_props:` (default false) in
  `living_valley.action_context_interact`. The wave 7-9 station tests were given `show_legacy_kiosk_props: true`
  at the time; the grand audit was not. The audit launch now passes the switch. **For the lead:** in the default
  game the five waystones are invisible and cannot be used; their lore is reachable only from the codex. If
  waystones should be in the world, the world track needs a visible form for them and the interact moved out
  of the legacy switch.
- **G30** (season card overlap and pause/photo hiding): the HUD detox (`92365f3`) hides the ambient season card
  while walking (`force_ambient_season_hud`, default false), so it never re-showed after pause or photo mode;
  and the UI overhaul (`7e526b8`) moved it to the centre column, failing the old `x > 500` check. G30 now turns
  the switch on for its checks (and back off) and tests "clear of the vitals cluster" instead.

### Gates at the final commit (round three)

| Gate | Result | Number |
|---|---|---|
| `test_grand_full_game_e2e.gd` | PASS | 44/44, orphan delta 0 (was 42/44: G29, G30) |
| `test_combat_feedback_vfx.gd` | PASS | 24/24 (new: arc lights 6 of 9 at half, heavy adds a chevron, colour-vision palette, hit cubes gone in 0.16 s) |
| Gear clearance per kit (headless probe + `gear_clearance.py`) | PASS | 0 pairs past 1 voxel; deepest bare 0.9, soldier 0.9, knight 1.0, traveller 0.9 |
| `test_ui_skin.gd` / `test_ui_safe_zone.gd` | PASS | 362/362, 382/382 |
| `test_m14_ship_quality.gd` | PASS | 234/234 |
| `test_live_play_fixes_a.gd` | PASS | 5/5 |
| `test_hub_window_rule.gd` | PASS | 32/32 |
| `rig/tests/test_swing_contact.gd` | 6 failed (unchanged) | same 6 as on `c147d69` before this track |
| `data_tools_ci.sh`, `overhaul_checks_ci.sh`, core headless CI | see below | |

### Owed (windowed; the owner has the PC)

- 20 clean first-person combat frames with the new marker (`fp_combat_frames.gd`, bandit camp). The round-two
  run (89/96 clean, longest clean run 47) was with the old plaque; the new marker has no part nearer the eye
  than 0.95 m (glint hidden inside it, arc over the head), so the audit's telegraph rule should hold, unmeasured.
- `ui_layout` probe at four resolutions (round two: 0 findings) after the hub empty-state change.
- Re-shoots: hub Character/Companions/Council/Crime empty states; the overhead wind-up pose
  (`rig_capture.gd poses`, before is `before/r3_pose_blade_overhead_windup.png`); third-person strike frame with
  the upright glint (the after image `r3_combat_bandit_camp_midfight_2` still shows the first version's X
  glint, changed to an upright four-point glint after it was taken); a colour-vision-mode frame.

### Images (round three)

`before/` is the AI track's capture of `528b684`; `after/` is `ai/tools/capture_ai.gd only=combat` on this
branch, taken before the windowed stop: `r3_combat_bandit_windup_light_slash` (light wind-up: one amber arc
and chevron over the head, nothing on the body), `r3_combat_wolves_flank_and_lunge_windup` (the same over a
wolf, glint pip at the jaws), `r3_combat_bandit_camp_midfight_2` (the strike frame: white arc, glint at the
blade). Before only: `r3_combat_bandit_camp_midfight_1` (the forearm across the face) and
`r3_pose_blade_overhead_windup` (empty-yard pose).

# Round two

## What changed

1. **One hub window** (`hub_page.gd`, `player_screens_host.gd`, the ten pages). One forge-iron frame, one rect,
   centred, about 70 % of the screen with the world dimmed, on all ten tabs. The subtitle line is always
   reserved so the tab row never moves. Inside, a page ground follows the page: the culture's panel for market,
   council and crime, a manuscript page for written pages, bare iron for forge pages. Empty lists and detail
   panes show a designed empty state (one flourish rule, a centred line in player words), 41 call sites.
   Decision: the market's price list stays a dark recess, because it is the iron frame's own recess art and a
   chalk slate is what a market posts; it no longer mixes a second window material.
2. **Codex, notice board, atlas** open in the same frame and rect, manuscript page inside; text floor raised to
   14 units (16.8 px at 1080p) for these lists of names.
3. **HUD**: compass 480x42 units on a hud-iron wash, cardinals 20/15 units, N in gilt, thicker ticks; weapon
   label 18 units; banner and target plate moved down to clear the taller compass.
4. **First person (11c)**: the flat tan/brown rectangles were 3-voxel burst cubes 1.1 to 2.2 m from the lens,
   unshaded, whose stepped fade turned gold to flat brown; the row of orange cubes and the block above the enemy
   were the telegraph's ring and bar between the eye and the enemy. Burst cubes are now at most one voxel per
   0.9 m of distance and cool to ember instead of dimming; the telegraph is a soot plaque over the head (track,
   whole-voxel fill, notch) and, near the eye, flat ember tiles on the ground round the feet
   (`game/combat/vfx/combat_feedback_vfx.gd`).
5. **Poses**: the staff at rest and ready is upright at the right side, butt on the ground; the hand chokes up the
   haft (`gear_ik.z`, clamped by the item's `grip_slide_vox`; since 2026-12-17 the rig works it out from `butt_m`). The one-hand swings no longer pass the pommel
   through the right upper arm: `blade_right_end` falls through to low left and `blade_overhead_wind` lifts the
   fist 1.2 voxels ahead of the shoulder (`game/rig/rig_stances.gd`, found by a grid search over the clearance
   probe).
6. **Gamepad**: `toggle_view` on Share, weapon slots on back paddles 1-4, `map_select_site` on R3; hub pages,
   waypost travel and lock-on switching go through bound actions (`data/input/actions.json`). LFA-01 follows the
   decided hero scale and camera defaults.
7. **Owed windowed runs** (UI track README): layout probe at four sizes, the by-eye walk, the re-shoots, the
   signpost, almanac, language toggle, dark pause in the real dungeon, worldline with and without
   `--dev-shortcuts`. Two faults found and fixed: the pseudo-locale labels of two Realm Tools buttons were cut
   (they now wrap, `main_menu.gd`), and the worldline report ran off the bottom of the screen (it now scrolls in
   its window, `valley_hud.gd`). The live game has no separate language pill: the locale switch is the Realm
   Tools button, shot in English and pseudo.
8. **UI art**: `gen_ui_art.py --check` compares pixels (zlib/Pillow on this PC compress the same pixels to other
   bytes); the determinism test does the same.
9. Layout probe: rects clipped to scroll ancestors, touching edges and near-total containment are not findings
   (UI requests 15 and 16).

## Gates at the final commit

| Gate | Result | Number |
|---|---|---|
| `ui_layout` probe, four resolutions (windowed) | PASS | 0 findings; 76 runs (19 screens x 1280x720, 1920x1080, 2560x1080, 3840x2160), 2392 visible rects; static part 0/0/0 over 58 files |
| Hub window rect identical, ten tabs (`ui/tests/test_hub_window_rule.gd`) | PASS | 32/32 (four canvas shapes x ten tabs: window, header, tab row, page ground identical; 64-71 % cover; scrim) |
| 20 clean first-person combat frames (`fp_combat_frames.gd`, bandit camp, 4 bursts x 24 consecutive frames) | PASS | 96 frames, 89 clean, longest clean run 47 |
| Gear clearance per kit (`gear_clearance_probe.gd` + `gear_clearance.py`) | PASS | 0 pairs past 1 voxel; deepest: bare 0.9, soldier 0.9, knight 1.0, traveller 0.9 |
| `test_ui_skin.gd` | PASS | 362/362 (kit contrast worst 5.10:1) |
| `test_ui_safe_zone.gd` | PASS | 382/382 |
| `test_m14_ship_quality.gd` | PASS | 234/234 |
| `test_live_play_fixes_a.gd` | PASS | 5/5 |
| `test_combat_feedback_vfx.gd` | PASS | 19/19 |
| `test_combat_rules.gd`, `test_combat_profiles.gd` | PASS | 55/55, 41/41 |
| `bash tools/ci/data_tools_ci.sh` | PASS | 52/52 |
| `bash tools/ci/overhaul_checks_ci.sh` | PASS (exit 0) | 65/65 tool tests; with the probe output: gear_clearance PASS, ui_layout PASS |
| `run_godot_headless_ci.ps1 -Profile core` | PASS | 18/18 |
| `gen_ui_art.py --check` | PASS | 123 textures, 0 differ |
| Title frame draw calls (`capture_title_screens.gd`, 1920x1080) | PASS | 91 (bound 88 plus renderer overhead; 7.56 ms) |

The four-resolution walk: 3840x2160 does not fit this monitor, so it is rendered in a 2560x1440 window (same
aspect; the project stretches `canvas_items` / `keep_height`, so the layout is identical) and scaled up to
3840x2160 when saved. The other three sizes are native windows.

## The first-person frames that were not clean (7 of 96)

- b1 f16, f19-f23: an enemy arrow in flight 0.98 to 1.22 m from the lens. A real projectile coming at the
  player, on screen for six frames; not a stray mesh.
- b1 f19: one burst cube 6.3 cm at 0.80 m, 6.5 % of the screen height (limit 6.5 %): on the line.
- b3 f23: an enemy's weapon trail ribbon 1.48 m from the lens during its swing.

## Still open / not done

- Valley draw calls with the UI open are 426 to 591 at 1080p (HUD alone 465); the budget is 350. The windows add
  little; the world is the rest (request 7 in `realm_claude/requests/polish.md`).
- `rig/tests/test_swing_contact.gd` 6 failed and `actors/player/tests/test_rig.gd` 6 failed: the same checks fail
  on `c147d69` without this branch (heavy right/overhead contact and negative controls; directional mouse swings).
- `overhaul_checks_ci.sh` with `OVERHAUL_PROBE_DIR` set fails two of its own tool tests: the variable leaks into
  `test_run_checks.py` (request 6). Without it, 65/65.
- `ground_confetti` FAIL and `perf_budget` NEEDS_PC belong to the world track.
- In first person the telegraph plaque can sit under the region banner when the banner happens to be showing
  (seen once in 96 frames); both are readable, and the banner fades.
- The Crime page's docket pane shows a bullet line instead of the designed empty state; the Character, Companions,
  Council and Crime pages are still empty in a new journey (no ledgers bound for the slot; UI request 6).
- Hit sparks from fights near the player can hang as red cubes for up to 0.3 s in a still frame (11c after).

## Images

`before/` and `after/` pairs (same name): `01_title`, `02b`/`02e` pause settings, `03_hud_caption`,
`06e_poses_staff`, `11c_first_person_windup`, ten `x10_hub_*`, `x20_codex`, `x21_notice_board`, `x22_atlas`,
`x25_road_encounter`. After only: `06h_poses_staff_side`, `02b` at 1280x720, `fp_combat_*` (two of the 96
audit frames), and the `walk_*` owed shots (HUD, pause, hub and codex at four sizes; signpost; almanac; dark pause
in the dungeon; Realm Tools in pseudo; worldline with and without the developer flag).
