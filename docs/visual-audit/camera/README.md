# Camera and combat track: what changed, and the gates

Branch `claude/overhaul-camera`, cut from `claude/overhaul-integration` at `4dcd033`. Godot 4.8-beta5, Forward+,
AMD Radeon RX 9070 XT, 1920x1080. Every image in `after/` was opened and looked at; what each shows, and what is
still wrong in it, is written under "The frames". `before/` holds the Phase 0 baseline frames of the same shots.

The decisions behind the numbers are in `docs/COMBAT_CONTROLS_AUDIT_SPEC.md`, section 0.

## What changed

**Camera** (`game/actors/player/player_controller.gd`). The third-person rig is new: centred behind the hero, pivot
1.40 m, boom 4.0 m (wheel 2.0 to 4.5), default pitch -0.24 rad, a 0.10 rad look-above tilt, vertical FOV 52. A sphere
(0.20 m) is cast back from the pivot on world collision only; pull-in is instant, letting out waits 0.25 s and eases
at 4 m/s; a second small sphere keeps the lens itself out of walls; under a 0.9 m boom the hero's head, chest and
arms hide; the lens stays 0.40 m above the ground under it. Four sub-profiles (explore, locked, aim, tight) blend at rate 12. The numbers are multiplied by the rig's
height scale, so the valley's stretched hero (1.36) is framed like a scale-1.0 one. The valley's own camera overrides
(`tp_height 1.62`, `tp_distance 2.65`, `tp_shoulder 0.46`) are deleted. First person on V is unchanged in placement;
its FOV is its own pref. The shoulder offset is `set_shoulder_offset()` / pref `camera.tp_shoulder_offset_m`
(clamped to 0.40 m; the pref row is requested from the lead).

**Lock-on** (`lock_on_targeter.gd`, `lock_on_encounter_adapter.gd`). Mouse 3 / right-stick click. Acquire within 15 m
and 35 degrees with line of sight, score = degrees + 2 x metres; switch with a 120 px flick or `,` `.`; break past
20 m, after 1.5 s without line of sight, or when the target dies (then the nearest within 8 m). Locked, the camera
sits 0.50 rad to one side of the hero-target line so both fighters are in frame, the hero faces the target and
strafes, and the HUD shows the target's name and health. With nothing to lock, the press recentres the camera.

**Combat** (`combat_profiles.gd`, `action_fsm.gd`, `rig_actor.gd`, `vitals.gd`, `living_valley.gd` combat functions).
One FSM, tuned per weapon and per view from `data/combat/profiles.json`: windup, active and recovery frames, stamina,
poise, cancel windows, hyper armour, parry window, dodge i-frames and distance, hit-stop. The resolver is a GDScript
port of `tools/combat_profiles/profiles.py` and equals `docs/combat-profiles/resolved.json` for all 24 rows. NPC
windups are floored at `telegraph_min_ms` (400). In the valley: the parry window and hit-stop come from the table;
hit-stop freezes both sides and no longer stalls the whole combat tick; dodge i-frames stop damage; blocking costs
stamina; the 1 HP floor is gone (0 HP = down, up again after 2.5 s at 40%); a melee swing needs reach, a 120 degree
arc and no wall in between; 1-4 are weapon slots and nothing else.

**Aiming** (`aim_solver.gd`, `ranged_arrow_projectile.gd`). The aim point is what the camera's centre ray hits; the
arrow or bolt leaves the bow hand on the ballistic arc through that point; flight is integrated in closed form.
Holding a drawn bow no longer releases it. A crosshair shows in first person and whenever a ranged weapon is out.

**Feedback VFX** (`game/combat/vfx/combat_feedback_vfx.gd`). Enemy wind-up telegraph (a ring of 12 cubes closing on
the enemy and an 8-cube bar over its head that fills, amber or red, white at the end), block spark, parry spark, hit
cubes plus a white flash on the target, guard break. Two MultiMeshes, no particles, no RNG, capped.

**Input.** `game/actors/player/mouse_capture_owner.gd` is the only writer of `Input.mouse_mode`: 45 writes in 14
files became `MouseCaptureOwner.hold(...)` / `.gameplay(...)` calls. Every action a scene used to add to the InputMap
by itself is a row in `data/input/actions.json` (79 to 122 actions); the valley's F1 and F5 no longer shadow Help and
Quick Save; the valley's developer deeds need `--dev-shortcuts`.

**Old code.** The old spring arm, the valley's camera overrides, `_VALLEY_SHORTCUT_SPECS`, the per-scene
`InputMap.add_action` blocks and every direct cursor write are deleted, not switched off (the lints fail on their
return). `ActionFSM` keeps its clip-timed path for actors that have no profile bound (the test arena, the hamlet and
inn scenes): that is a fallback for other scenes, not a leftover switch.

## Gates

| Gate | Result | Number | How |
|---|---|---|---|
| Mouse-capture lint, empty baseline | pass | 0 writes outside the owner (was 45 in 14 files); baseline `{}` | `python -I -B tools/input_lint/mouse_capture_lint.py check` |
| Shortcut-clash lint, empty baseline | pass | 0 hidden actions, 0 clashes (was 43 and 16); baseline `{}` | `python -I -B tools/input_lint/shortcut_clash_lint.py check` |
| `input_lint --strict-raw` | pass | 122 actions, 0 schema errors, 0 raw keys in 658 files of `game/` (4 remain in `spikes/hamlet/`, as before this branch) | `python -I -B tools/input_lint/input_lint.py --data data/input/actions.json --scan game --strict-raw` |
| `framing.py check` | pass | 0 errors, 0 warnings (hero head top 45.4% up the frame, feet 6.2%, crosshair above the head) | `python -I -B tools/camera_framing/framing.py check` |
| Camera sweep, collision | pass | 0 of 66,937 frames (windowed) and 0 of 67,061 (headless) with world collision between the hero's head and the lens or a near-plane corner; 18 stations (walls, doorways, tavern door, palisade, trunks, bridge), 783 hero spots, shortest boom 0.12 m | `godot --path game --script res://actors/player/tests/camera_sweep.gd -- out=<json>` |
| Camera sweep, visual meshes | **fail** | 526 of 66,937 frames (0.79%) with the lens inside a drawn mesh, 15,264 meshes indexed; 0 frames behind collision in the same run. In all 526 no collider touches the lens: the mesh is drawn where nothing collides (list below). `camera_sweep_windowed.json` | same script in a window (the valley builds no meshes headless) |
| Projectiles within 1 voxel at 10 m and 30 m | pass | worst miss 0.0003 m at 10 m and 0.0003 m at 30 m (gate 0.0625 m); 450 shots: first person, third person at shoulder -0.40 / 0 / +0.40 and the 0.55 aim shoulder, 5 pitches, 3 yaws, bow at 28 and 58 m/s, staff bolt | `res://combat/tests/test_projectile_aim.gd` (14 checks) |
| Enemy telegraphs 0.40 s or longer | pass | shortest NPC windup through the FSM 0.400 s (11 melee archetypes); shortest valley encounter windup 0.44 s (5 rows); the telegraph VFX shows for all 25 frames of a 0.40 s windup | `res://combat/tests/test_combat_profiles.gd` (41 checks), `res://combat/vfx/tests/test_combat_feedback_vfx.gd` (14) |
| FSM equals `resolved.json` | pass | 24 of 24 archetype/view rows; light swings play the table's frames within 1 frame (16 cases) | `test_combat_profiles.gd` |
| Cursor after every modal | pass | 19 checks: 13 valley modals opened and closed, two stacked, alt-tab, leaving the scene | `res://actors/player/tests/test_mouse_capture_modals.gd` |
| Lock-on, camera defaults, cursor owner | pass | 51 checks | `res://actors/player/tests/test_camera_lock_mouse.gd` |
| After captures 03, 07, 11a, 11b, first person | saved and looked at | 5 frames, see below | `capture_contact_sheet.gd -- only=03,07,11 res=1920x1080` |

Other suites run on this branch: `test_overhaul_p6b_live_combat` 10/10, `test_live_play_fixes_a` 5/5 (LFA-01
rewritten for the new camera), `test_input_and_prefs_wiring` 28/28, `test_two_players` 19/19, `test_swing_contact`
30/30, `test_figures` 95/95, `test_combat_rules` 55/55, `test_overhaul_p6a_weapons` 32/32, `test_overhaul_p5_locomotion` 19/19, `lint_player_singleton`
clean, `raw_rng_lint` clean. CI results and what is not green are under "What fails".

## The frames

`after/` (256-colour PNG, 1920x1080):

- `03_hud_caption_1920x1080.png`: village lane, third person. The hero is centred, feet at about 5% of the frame height and helmet top at about 46%, so the lane, the stalls and the house ahead are all visible over him (baseline: he covered the middle third). The compass strip at the top is blank and the HUD text bottom left is very small: UI track.
- `07_belorgard_square_1920x1080.png`: the square. Same framing; both villagers and the far houses are visible past the hero. The interact prompt sits over his feet (UI track placement).
- `11a_combat_windup_1920x1080.png`: locked on the Crag Skirmisher during his wind-up. Hero right of centre, bandit left of him, both whole; the amber ring of cubes around the bandit and the bar over his head (2 of 8 lit) are the telegraph; the brass diamond is the lock marker; the bar at the top names the target, says LOCKED and shows his health. Wrong: a second bandit stands between the camera and the fight and his head fills the bottom edge (no actor fade yet); the telegraph amber reads pale yellow against grass; a location banner is fading under the target bar.
- `11b_combat_block_spark_1920x1080.png`: the same fight 3 frames after a blocked blow. The block spark is the pale cubes at the hero's helmet, between him and the bandit. Wrong: it is small (two cubes clear of the helmet at this moment), and the second bandit covers the hero's legs. In the baseline nothing was drawn for a block.
- `11c_first_person_windup_1920x1080.png`: first person (V), same enemy winding up: ring, bar (1 of 8 lit), crosshair on his head, the hero's sword in the view. Wrong: the view-model blade crosses the lower middle of the frame as a thin white line (edge-on, Gear track poses), and the bandit stands behind a crate.

## What fails, and what is not finished

**Gate not met**

- **Camera inside drawn geometry: 526 frames of 66,937 in the windowed sweep.** The camera never ends up behind
  collision (0 frames) but the valley draws solid things that have no collider, or a smaller one, and a camera
  that probes collision cannot see them. Frames by merged mesh: `ValleyArch_roof_slate` 146,
  `ValleyArch_cobble_stone` 132, `ValleyArch_dressed_ashlar` 126, `ValleyArch_weathered_ruin_stone` 61,
  `ValleyArch_oak_timber` 27, `ValleyArch_dark_beam` 10, `TreeCanopies_Spruce` 7, `ValleyArch_plaster_cream` 4,
  `ValleyEmissive_ember_glow` 4, `Granary_dressed_ashlar` 3, `TreeTrunks_Oak` 2, `TreeTrunks_Spruce` 2,
  `ValleyArch_banner_crimson` 2. By station: stone bridge 171, smithy 103, village well 73, bandit patrol 38,
  standing stones 35, palisade 23, tavern 16, tavern door 14; tree trunks 4 in all. Colliders are requested from
  the World track (request 20). The lens is now lifted 0.40 m above the ground under it, which took paving from
  211 frames to 132.
- The headless sweep passes with 0 of 67,061 but proves collision only: headless the valley builds no meshes.

**Seen in the frames and not fixed**

- Other fighters are not faded when they stand between the camera and the hero (11a, 11b). Spec 2.4, not built.
- The block spark is drawn and placed where the camera can see it, but it is small at 4 m.
- The title backdrop camera (baseline `01_title`) is not mine to move; requested from the World track. No after
  frame for it.

**Not built**

- Per-weapon-family rig and view-model poses (`view_model.gd` is unchanged apart from the cursor).
- Gamepad right-stick flick to switch targets (mouse flick and `,` `.` work).
- Pref rows for shoulder offset, third-person FOV and first-person FOV: the controller reads them if present,
  the rows are requested from the lead.
- Enemy blows still resolve inside `valley_combat_encounters.gd`, not through `RigActor.receive_hit`; the valley
  applies i-frames, block stamina and hit-stop around them.
  - **Correction (2026-12-16, lane docs-sync; PC lead decision on plan Q10): stale.** This described the code before
    AI round two. overhaul-ai settled Q10 on the merged head: every valley enemy blow on the hero lands through
    `RigActor.receive_hit` (21 of 21 non-dodged blows in 40 s at the bandit camp arrive as the hero's own
    `RigActor.hit_taken`, his guard answers, and `living_valley.gd` never calls the old `try_player_block_or_parry`),
    `game/ai/tests/test_ai_round_three.gd` R3-Q10-02 (suite 9/9, core list; `docs/visual-audit/ai/README.md` round
    three, row 9). WS8's barrow occupants use the same path (`test_ws8_dungeon_occupants` W4).

**Failing tests that fail the same way without this branch's changes** (checked by putting the six changed
controller/combat scripts back to `4dcd033` and re-running)

- `game/actors/player/tests/test_village.gd`: "player walks 5 m across the village" (1 failed).
- `game/actors/player/tests/test_rig.gd`: `turn_in_place` and `directional`, 6 of 172 checks (headless `push_input` motion has zero
  `relative`).
- `tools/ci/data_tools_ci.sh`: 48 of 50. The two failures are `save_audit`: four lead tools in
  `game/tools/visual_audit/` (`capture_contact_sheet.gd::_finish`, `draw_call_calibration.gd`,
  `dump_valley_info.gd`, `route_perf.gd`) are not mapped in `docs/SAVES.md`.

**CI**

- `powershell -File tools/ci/run_godot_headless_ci.ps1 -Profile core`: 16 of 16 steps pass (265.8 s).
- `bash tools/ci/overhaul_checks_ci.sh`: exit 0, report-only; its FAIL rows (`rig_scale`, `road_vignettes`,
  `ui_layout`) belong to the Gear, World and UI tracks.
- `bash tools/ci/data_tools_ci.sh`: 48 of 50, see above.

**Tests changed, none deleted**

- `tests/test_live_play_fixes_a.gd` LFA-01: asked for the old close over-shoulder rig (boom under 3.0, shoulder
  0.40 or more); now asks for the centred rig.
- `actors/player/tests/test_input_and_prefs_wiring.gd`: rebinding test used `U`, now Crime; uses `\`.
- `actors/player/tests/test_rig.gd` `tp_camera_actors`: the camera ignores actors by design; expectation inverted.
- `actors/player/tests/test_overhaul_p5_locomotion.gd` P5-06E: allows for the 0.25 s recovery delay.
- Action count 79 to 122 in `launcher.gd`, the release smoke test and four test files.

## Requests to other tracks

`C:\Users\<user>\AppData\Local\Temp\realm_claude\requests\camera.md`, 21 items: pref rows and two defaults (lead);
the HUD crosshair and lock calls are already forwarded through `AimHudAdapter` (UI); hit bodies off layer 1,
lock-on candidates, enemy blows through the hero's defence (AI); hero scale 1.0 and per-family rig poses (Gear);
colliders for anything the windowed sweep lists, and the title backdrop camera (World).

## Measurements that disagree with the specs

- Spec 2.1 said pivot 1.40, boom 3.8, pitch -0.16 puts the crosshair "just above the head line". `framing.py`
  computes the head top at 56% of the frame height, on the crosshair. Built: 4.0 m, -0.24, tilt 0.10 (45%).
- Spec 2.3's interior cap (2.4 m boom under a ceiling) still puts the boom through 2.5, 3.0 and 3.5 m ceilings
  below pitch -0.36, -0.60 and -0.88 rad (`framing.py`). Dropped in favour of the probe.
- Spec 7.1 counted 93 actions after the cleanup. The repo had 43 hidden registrations, not 7: the table is 122.
- Spec 1.1 frames a scale-1.0 hero; the valley's hero is stretched to 1.36 (head top 2.21 m). The camera now
  scales with it; the first capture pass without that showed the head top at 62% of the frame.
- The AI spec's encounter bodies are "layer 5"; in the build `HitBody_*` are on layers 1 and 5 (value 17), which
  blocked the camera probe at the training yard and the bandit camp (248 bad frames in the first sweep, all on
  fighter bodies, none on world geometry).
- `valley_combat_encounters.gd` puts the block spark at the hero's own chest centre (`player_pos + 1.25 m`), where
  the hero hides it from a camera behind him; the new spark is placed at shoulder height, up to 0.9 m toward the attacker.
