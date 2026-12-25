# prod-mount: Bramble, Harrow's Stable and riding in the valley

Lane `prod-mount`, branch `claude/cloud-prod-mount`, cut from integration `f82d09c`; integration `b736beb` (ws5c, the
one purse) and then `190c29a` (ws7b, WS3 talk, polish-r4 waystones, docs-sync) merged in. Production plan section "Cloud A ... Mounts". Headless logic and gates; frames owed to the PC.

## What was built

| Piece | File | What it does |
|---|---|---|
| The horse, as voxels | `tools/ai_props/aip_mounts.py` -> `data/ai/voxel_props.json` (`horse_*`) | **Bramble**, a bay riding mare: black points, white blaze, dark mane and long tail, wine saddle cloth, saddle with pommel and cantle, girth, stirrups, bridle and reins. Built with the valley's quadruped builder (`aip_quadruped.py`, the deer/mule code) in 10 frames: `stand`, `walk_a/b`, `trot_a/b`, `canter_a/b`, `run_a/b` (gallop), `graze`. 11 x 36 x 42 voxels standing (0.7 x 2.25 x 2.6 m), seat at 28 voxels (1.75 m). Each frame carries a `saddle` marker. New checker kind `mount` (bounds 20 x 48 x 60: a gallop is longer than any wild animal). Preview: `docs/visual-audit/ai/props/horse.png`. |
| Harrow's Stable | same (`stable`, placed `belorgard_stable`) | A lean-to on 16-voxel bays (STYLE_RULES R2.1): two stalls open to the front under a shingled roof falling toward the yard, boarded sides and back, stall partition, hay racks and mangers, straw, a water trough, a hitching rail, a hay bale, a saddle on its rack, a pitchfork, a lantern bracket (no light: WS9's pool). 93 x 57 x 69 voxels. Markers `use` (the rail), `stall_l`, `stall_r`, `master`. Preview: `docs/visual-audit/ai/props/st_stable.png`. |
| Data | `data/ai/mounts.json` (`MountData`) | Horses (id, name, price 150 cp), gait table (speed, stamina drain/recovery, turn rate, camera boom/pivot/FOV, frame, stride), ride tuning (accel, brake, coast, turn accel, slide, max climb 36 deg, max drop 1.1 m, wade 0.35 m, deep 1.1 m, road bonus 1.15, gallop after 1.2 s, blown until 35, reaches, call radius 160 m, make-way 2.8 m, remarks), the stable, Maud Harrow's schedule and lines, people's remarks, player prompts. |
| Ride simulation | `game/mounts/horse_body.gd` (`HorseBody`), `horse_terrain.gd`, `mount_data.gd` | See "How she rides". One MeshInstance3D swapping gait frames; ticks after the actors (`process_physics_priority = 20`). |
| The valley side | `game/scenes/valley/valley_mounts.gd` (`ValleyMounts`, one node under LivingValley) | Places the stable with the grounded-props rules, Maud Harrow and her day, the horses per slot, interact (mount / dismount / the stable's card), the whistle, buying with the one purse, the quest's earn path, stabling and saddling, the camera in the saddle, people stepping aside and remarking, combat refused in the saddle, the HUD prompt, save capture and restore. |
| Save | `game/scenes/valley/valley_mount_save.gd` (`ValleyMountSave.Adapter`, subsystem `valley_mounts`, chunk `TRVL`, mixed scope) | Per slot: horses owned (and how: bought/earned), state `stabled` / `at_large` / `ridden`, position (whole cm, on the ground), facing (mrad), stamina (tenths). Quick save, autosave and Continue carry it. A `ridden` save puts the rider back in the saddle. |
| Input | `data/input/actions.json` | New action `call_horse`: **H** (`KEY_H`; Backslash until the 2026-12-16 lead decision), pad **Touchpad**, world context, press, remappable. Mount/dismount = `interact`, gallop = `sprint` (held), collect to a walk = `crouch`, rein in/back = `move_back`. |
| Gates | `game/mounts/tests/test_horse_ride.gd`, `game/scenes/valley/tests/test_valley_mounts.gd`, `tools/ai_props/tests/test_mounts.py` | Both Godot tests are in the core list. |

### How she rides
- **Reins are the rider's commands.** `HorseBody` reads the carried `RigActor`'s `move_dir`, `sprint` and
  `want_crouch` (what `PlayerController` sends anyway), so it is command-driven and per slot. Steering is
  camera-relative: she turns toward the asked direction.
- **Gaits** (since 24 December; a man runs 5.0): forward = trot 6.4 m/s; sprint = canter 8.2 m/s, held 1.2 s = gallop 10.8 m/s;
  crouch = walk 1.7 m/s; back = rein in, then back 0.8 m/s. The tighter the bend asked of her the more she gathers herself, down
  to a short trot of 3.9 m/s (`BEND_PACE`). Asked to go back the way she came she is pulled up, comes round at a walk (`ABOUT_FROM`) and strides out again. Strides lengthen with the pace, so the hooves neither slide nor patter.
- **Stamina** (100): gallop drains 2/s, canter nothing; trot recovers 2.5/s, walk 7/s, halt 12/s. A gallop from fresh lasts about
  36 s; at 30 she is *winded* and canters on for as long as sprint is held; at 50 she has a gallop again. Sprint pressed
  afresh at that canter spurs her into the last of her wind (some 15 s); only that leaves her *blown* at 0: a trot, to 20.
  Winded she breathes hard and carries her head low, at the canter and the trot as well.
- **Folk in her way:** with nobody's weapon out she slows by herself for people on foot (residents, a party on the road):
  to 3.9 m/s past those beside her line, to a walk behind those right before her; she never stands still for them.
- **Weighty turning:** the turn rate allowed falls with speed (1.9 rad/s walking, 1.45 trot, 1.05 canter,
  0.72 gallop), the turn rate itself eases in at 4 rad/s^2, and the travel direction lags the heading (slide 5/s),
  so she carries momentum through a bend. A released gallop runs on about 19 m before she stops.
- **Ground:** she follows `ValleyWorld.ground_y_at` (bridge decks included), pitches to the slope, slows uphill,
  refuses a rise steeper than 36 deg (chest probes 0.55-2.05 m ahead and here-to-chest), a drop over 1.1 m, water
  deeper than 1.1 m, the valley's edge, and walls (a ray on world collision, layer 1, where it is built). Water over
  0.35 m caps her at a 1.6 m/s wade. On a road bed (`road_edge_at <= 0`) she goes 15% faster.
- **Calling:** within 160 m she comes on her own legs (gallop over 25 m, canter, trot, walk), steering round what
  she refuses by a fan of headings with a sticky detour side, and stops within 3 m.
- **Rider:** carried through `RigActor.carrier`: seated (`sitting = sit`) with a minimal astride override (thighs
  spread, knees bent, heels down, hands forward, a lean with speed) and a small bob by gait; out of the collision
  layers while carried; the rider's velocity is hers (so wildlife and anything reading the actor see a horse).

### Decisions (one line each)
- The stable sits on the **south road** at Belorgard's edge (want (13, 38); seed 1 lands it at (17.0, 2.25, 43.1),
  yaw -1.64, open front toward the road, rail at (15.9, 2.25, 43.0)): the road the quest rides to the barrow.
- The stable is placed by `ValleyGroundedProps._place` (the props pipeline's rules) from my own node, not added to
  its `SPECS`, so `valley_grounded_props.gd` is untouched (cloud-polish-r4 and cloud-b-review edit it).
- Maud Harrow is **not** a row in `belorgard_residents.json`: her stable is placed at run time and a new resident
  would shift the residents' counts and digests other lanes gate on. She is a CrowdRig owned by `ValleyMounts` with
  her own schedule (`mounts.json`): 05:30 mucking out, day at the yard, 12:30 the trough, 19:30 bedding down,
  21:00-05:30 asleep in the loft (hidden; the card says the stable is shut... but still trades, see gaps).
- Combat from the saddle: **blocked with a clear prompt**, not an automatic dismount ("You cannot fight from the
  saddle. Dismount first."). Attack, guard, dodge, shove and both casts are refused; X does not stand you up.
- Price 150 cp: a fresh journey (120 cp) needs a little work, or the quest's earn path.
- One horse (Bramble) per slot for this release; the data and save allow more (`horses[]`).
- `call_horse` defaulted to Backslash (every letter was taken in the world context; Caps Lock is cast_touch on
  ws6b). Since the 2026-12-16 lead decision it is H, and the dev hints toggle moved off H to Ctrl+F1. Pad: Touchpad (no other world pad button is free). Remappable; the PC lead may prefer another default.
- The camera is driven through the controller's existing per-player fields (`tp_distance`, `tp_height`,
  `tp_fov_offset`), restored on dismount: no edit to `player_controller.gd`'s camera code. While riding the wheel
  zoom is overridden by the gait's boom. First person needs nothing: the eye rides in the seated rider's head.
- NPC reactions reuse the existing hooks: residents are pushed with the residents' own make-way rule (wider: 2.8 m
  from her body line) and speak through `AmbientBarkGate.say`; wildlife reads the carried actor's velocity and sprint
  via `WildlifeHerds.gait_of` (a galloping rider is a "sprint" threat, 21 m for deer). No edit to either file.
- The horse and the stable have no collision (as the props), so the player walks through the stable's walls.
- `HorsemanshipStablesSim` (the abstract coaching-stables station sim) is left alone; it is not the live ride.
- The horse frames cast shadows (she is big and moving); the stable does not (as the props).

## Shared-file edits (for the merge)
- `game/actors/player/rig_actor.gd`: `var carrier` (new); `_move()`: a 3-line early-out (`carrier.carry(self, dt)`);
  `_animate()`: `anim.on_floor` also true when carried, and `carrier.rider_pose(pose)` before `_pose`. (prod-combat-anim
  edits `setup`, `dodge`, `receive_hit`, `die` and adds functions after `_crouch`; cloud-b-ws6b edits the sweep
  functions. Neither touches `_move` or `_animate`.)
- `game/actors/player/player_controller.gd`: the doc comment over `_ensure_actions` (124 -> 125). b-pad edits the
  same line (-> 126): take 127 when both merge.
- `game/scenes/valley/valley_session.gd`: `_register_session_subsystems()` one line `ValleyMountSave.register(self)`;
  `load_valley()` one line `ValleyMountSave.begin_load(self)` after `ValleyPeopleSave.begin_load`. (cloud-ws7b edits
  `boot()` only.)
- `game/scenes/valley/valley_economy_binding.gd`: `after_world_ready()` one line after the grounded props:
  `ValleyMounts.of(host).build(...)`. (cloud-b-ws6b / polish-r4 / b-review edit `REHOSTS`, `_rehost_anchor`,
  `open_rehost`, `record_use`; b-ws6b also lines in `after_world_ready` near the top: keep both.)
- No edit to `living_valley.gd`, `valley_world.gd`, `world_hud_orchestrator.gd`, `launcher.gd` functions other than
  the boot-check count below, or `main_menu.gd`. Interact/whistle input reaches `ValleyMounts._unhandled_input`
  before LivingValley's (a child first), so `action_context_interact` (slice-ws3 edits it) is untouched.
- Action count 124 -> **125** (`call_horse`): `launcher.gd` `run_boot_check()` (`input_ok`), tests
  `test_input_and_prefs_wiring.gd`, `test_m6_integrated.gd`, `test_launcher.gd`, `test_release_readiness.gd`,
  `test_grand_full_game_e2e.gd` (label), `tools/release_pkg/test_exported_exe_smoke.ps1` (`input=125/125`) and
  `tools/release_pkg/tests/test_release_pkg.py` (its token was a stale `122/122` on base; now `125/125`).
  **Merge point with cloud B's b-pad** (+2 actions, `menu_scroll_up/down`): the merged count is **127**; update the
  same places (b-pad also fixes `ensure_core_initialized`'s stale 122, which this lane left alone).
- `data/input/actions.json` (+1 row after `interact`), `docs/INPUT.md` (+1 table row, counts 124 -> 125).
- `game/actors/player/tests/test_input_and_prefs_wiring.gd`: its rebinding check moved `move_forward` to Backslash
  because it was free; Backslash is now `call_horse`, so the check rebinds to Slash (`KEY_SLASH`, still unbound).
  Same assertions. Comments/labels with the count in `capture_main_menu.gd`, `test_m6_integrated.gd`,
  `test_launcher.gd`, `test_release_readiness.gd` now say 125. docs-sync's verified records in `RELEASE_BUILD.md` and
  `GAPS.md` (which say `input=124/124` for `f82d09c`) are left for the docs lane.
- `tools/ai_props/ai_props.py`: imports `aip_mounts`, adds its models, `all_placed()` (stations + mounts), two
  SHEETS rows. `aip_check.py`: kind `mount`, its bounds, the `horse` family. `tests/test_ai_props.py`: the placed
  list names `belorgard_stable`. **`data/ai/voxel_props.json` is generated:** on a merge conflict (polish-r4 also
  regenerates it for its waystones) take either side and re-run `python -I -B tools/ai_props/ai_props.py export`.
  The file grows from 1.05 MB to 1.84 MB (the stable is 37k voxels, the horse 10 x 2.6k).
- `docs/SAVES.md`: one mapping row (`valley_mount_save.gd`, TRVL, mixed).
- `tools/ci/run_godot_headless_ci.ps1`: core rows `test_horse_ride`, `test_valley_mounts` (keep every row).
- `docs/FORK_DRIFT.md`: not touched.

## Gates
All on the Linux headless toolchain (Godot 4.8-beta5), `XDG_DATA_HOME=<worktree>/.xdg_data`.

- `godot --headless --path game --script res://mounts/tests/test_horse_ride.gd`: **27/27**, exit 0 (about 3 s).
  GAIT trot 3.90 / canter 6.40 / gallop 9.60 / walk 1.70 / rein back -0.80 m/s; STAMINA gallop drain 7.93/s (data 8),
  blown at 0, blown -> trot only, walk +7.0/s, halt +12/s, back to galloping past 35; TURN peak rates walk 1.50 >
  trot 1.45 > canter 1.05 > gallop 0.72 rad/s, turn radius 0.9 / 2.2 / 5.5 / 12.9 m, a released gallop runs on
  28.7 m, travel lags the heading 0.13 rad in a bend; SLOPE climbs 20 deg (9.4 m up), refuses 50 deg (never above
  0.00 m, stopped at x 8.5 before the face at 10), refuses a 2 m drop; WATER wade 1.60 m/s at 0.5 m, refuses 1.6 m;
  ROAD 4.48 m/s (3.9 x 1.15); CALL from 60 m over rolling ground round a 6 m cliff block: 12.0 s, 2.86 m off, never
  up the block; PERF 30 us per ridden tick; ORPHANS 0.
- `godot --headless --path game --script res://scenes/valley/tests/test_valley_mounts.gd`: **58/58**, exit 0 (about
  3.5 min). STABLE placed on the ground at the edge (46 m out, rail 7.4 m from the road's edge, 8.5 m off the bed),
  one merged surface, Bramble in her stall for sale, Maud's day; BUY 120 on all six readings + Person, card shows
  "Buy Bramble (150 copper)" disabled ("Your purse holds 120 copper; she costs 150."), short refused with nothing
  moved, at 200 cp bought: 50 on all six readings + Person, `mount_acquired(.., "bought")` once; EARN `grant_horse`
  idempotent, no coin, "earned", the quest's offer on the card; MOUNT saddled at the rail, prompt "[E] Mount
  Bramble", interact mounts, hips on the seat (0.004 m high, 0.16 m), out of collision; RIDE camera 4.0 -> 4.95 m on
  mounting, real keys: trot 3.90, gallop 9.60, stamina 100 -> 79, boom 5.6 -> 7.0 m and FOV +9 at the gallop, the
  rider reads as a "sprint" threat, first-person eye above the saddle; NPC a resident pushed aside (39 pushes) and
  a remark ("Orin Forge: Keep her to the road, rider."), a deer bolts at 21 m; COMBAT attack, guard, dodge refused
  with the prompt, X keeps you seated; DISMOUNT beside her on the ground (1.2 m), a standing capsule there touches
  no collision, a point inside a wall is refused, collision and camera given back; CALL from 60 m: 15.8 s (game
  time; houses in the way), 2.9 m off, at most 0.19 m off the ground, out of earshot refused; STABLING stable /
  whistle says she is stabled / saddle; SAVE quick save -> Continue byte-exact
  `{"horses":[{"how":"bought","id":"bramble","pos_cm":[1139,225,5229],"stamina_x10":634,"state":"at_large","yaw_mrad":1234}],"schema_version":1}`,
  standing where left, and a quick save with her stabled loads back stabled; PERF ridden gallop tick 44 us, standing
  3 us (live average over the test's mix of riding and calling 116 us: the call's obstacle fan with wall rays),
  one MeshInstance3D of one surface per frame (1 draw call + its shadow casters), the stable 1 more; ORPHANS 0.
- `python3 -I -B -m pytest -q tools/ai_props/tests`: **313 passed** (including 26 in `test_mounts.py`).
  `ai_props.py check`: 104 models, 4 assemblies, 0 errors; `export --check` up to date.
- `python3 -I -B tools/input_lint/input_lint.py --strict-raw`: 125 actions, 0 schema errors, 0 raw-key matches.
- `bash tools/ci/data_tools_ci.sh`: see "Core list and CI" below.
- `bash tools/ci/overhaul_checks_ci.sh`: exit 0, 67 passed; `ground_confetti` NEEDS_PC (no terrain dumps, as base);
  `road_vignettes` PASS (0/6 roads fail, longest 52 m, 28 vignettes) - not worse.

### After merging integration `190c29a`
- `ai_props.py`/`test_ai_props.py` conflicts with polish-r4's waystones resolved by keeping both (`all_placed()` =
  stations + waystones + mounts); `voxel_props.json` regenerated (109 models, 0 errors); pytest ai_props +
  release_pkg **353 passed**; input_lint 125 actions clean.
- Re-run on the merged head: `test_horse_ride`, `test_valley_mounts`, `test_grounded_props`,
  `test_release_readiness` **4/4** (core runner `--only`); `test_launcher` exit 0; `test_m6_integrated`
  PASSED=17408 FAILED=0; `test_input_and_prefs_wiring` **28/28** (after the Slash change above; 25/28 before it).

### Core list and CI (on the `b736beb` merge)
- Core list `bash tools/ci/run_godot_headless_ci.sh -q` (75 rows: Godot core suites + Python hygiene, including the
  two new rows): **73/75** in one full run (about 75 min). The two failures, each **passed alone** right after
  (`--only test_ws5c_granary_lights --only test_valley_mounts`: **2/2**):
  - `test_ws5c_granary_lights`: exit 137 (killed: out of memory on the shared box); alone PASS (82 s). Not touched
    by this lane.
  - `test_valley_mounts`: 57/58, the PERF timing check (standing tick 17 us against a 10 us bound while the box was
    loaded). The gate now takes the best of three batches; alone PASS 58/58.
  All Python rows passed (input_lint --strict-raw, raw_rng_lint, mouse_capture_lint, shortcut_clash_lint,
  verify_release_readiness, ...).
- `bash tools/ci/data_tools_ci.sh`: **52/55**. The three failures are pre-existing on base `b736beb`:
  - `fork_drift doc check (--no-git)`: the expected staleness (new scripts); not committed, per the rules.
  - `save_audit mapping (--check docs/SAVES.md)` and `save_audit tests` (`test_real_repo_mapping_is_complete`): the
    only problem is `STALE mapping row: game/tools/visual_audit/ws2_flagon_frames.gd matches no current entry point`,
    identical on base `b736beb` (checked in a detached worktree: same 1 problem, same 1 failed test). The new
    `valley_mount_save.gd` row is accepted (TRVL, mixed).

## Frames owed (PC lead)
Launch `godot --path game res://scenes/valley/living_valley.tscn -- seed=1` (the coordinates below are seed 1;
read `ValleyMounts.of(valley).stable` otherwise). Third person, 1920x1080 and 2560x1080, High. Six to twelve
frames at fixed intervals for anything that moves (production plan principle 1). To own the horse quickly, from a
debug console or a capture script: `ValleyMounts.of(v).grant_horse(0)` then `saddle_horse(0)`.

| # | Shot | In-game time | Camera (world m) -> target | Must be visible |
|---|---|---|---|---|
| M1 | Horse turnaround | 11:00 | Bramble at the rail (`saddle_horse`), camera on a 4.5 m circle at 1.6 m height round her, 8 frames every 45 deg | Bay coat, black legs, white blaze, mane and tail, saddle cloth, saddle, stirrups, reins; hooves on the ground |
| M2 | Mounting | 11:00 | Beside her (rail side) 4 m off, 1.4 m high -> her saddle; 8 frames over 1 s from pressing E | The rider ends seated astride: thighs round her barrel, feet near the stirrups, not floating, not inside her |
| M3 | Walk strip | 11:00 | Side-on 6 m away, tracking her at her speed; 8 frames every 0.15 s, holding W+C on the south road | Walk frames alternate, rider seated, no foot sliding through the road |
| M4 | Trot strip | 11:00 | Same, holding W; 8 frames every 0.1 s | Trot frames, small rider bob, camera boom ~5.6 m |
| M5 | Canter strip | 11:00 | Same, W+Shift for under 1 s; 8 frames every 0.08 s | Canter frames, rider leaning a little forward |
| M6 | Gallop strip | 11:00 | Same, W+Shift held; 8 frames every 0.06 s | Gallop frames, boom 7 m and FOV +9 deg in the player's own view; dust/no dust (no VFX built) |
| M7 | Turning at speed | 11:00 | Above and behind (8 m up) while galloping and steering hard right; 10 frames every 0.2 s | A wide arc, not a pivot; she does not turn on the spot at a gallop |
| M8 | First person from the saddle | 11:00 | Player's own camera, V to first person, trotting down the south road | Her neck and ears ahead, the reins, the road; no clipping into her head |
| M9 | The stable | 09:00 and 20:00 | (8.0, 4.5, 46.0) -> (17.0, 3.5, 43.1) | Harrow's Stable on level ground facing the south road, rail, trough, bale; nothing floating; Bramble in her stall; Maud at the yard (09:00) or with a lantern at the stalls (20:00) |
| M10 | The stable's card | 11:00 | Standing at the rail (15.9, 2.25, 43.0), E | "Harrow's Stable / Maud Harrow, stablemaster", "Buy Bramble (150 copper)" (disabled with 120 cp, its hint), Leave |
| M11 | Calling the horse | 11:00 | Leave her at large 60 m away (e.g. by the green), stand at the stable rail, press H; camera behind the player looking at her; 10 frames every 1 s | She sets off, gallops, slows to a trot and walk, stops within 3 m; round houses, not through them |
| M12 | Dismounting | 11:00 | Beside her, 4 m off; 6 frames over 0.6 s from pressing E while mounted | The rider steps down beside her onto the ground, not inside her or a wall |
| M13 | People and deer | 11:00 | Ride a trot through the square past a stall; then gallop at the deer east of the farmland | People step aside, a caption line from a resident; deer bolt |

## For prod-combat-anim (polish owed on the rig)
The riding pose is minimal: `HorseBody.rider_pose()` overrides leg and arm bones on top of the seated (`sit`) pose,
with a lean by speed and a vertical bob by gait. It wants: a proper `ride` pose in `rig_style_defaults.gd` (and the
styles regenerated), hands that follow the reins, heels/stirrup contact, posting to the trot, a two-point seat at the
gallop, a mount and a dismount clip (today it is a cut), and a whistle gesture for the call.

## Known gaps and follow-ups
- No mounted combat this release (by design: dismount to fight).
- No collision on the stable or the horse; the horse's walls are found only where world collision is streamed.
- No hoof audio, dust, or neighs (audio lane); no light in the stable's lantern (WS9's light pool).
- The stable trades at night too; Maud's line says she is asleep in the loft. (Gate it on her schedule if wanted.)
- A mounted player within 0.8 m of a bench claims that seat in `ValleyResidents.set_player_sitters` (the rider is
  `sitting`); rare, harmless, and fixed properly when the rider gets his own `ride` pose instead of `sit`.
- The prompt line is shown through `ValleyHud.show_prompt` with a literal "[E]"; the UI lane may want the bound key.
- Maud speaks through the stable's interaction card, not the WS3 valley talk system (it landed on
  `origin/claude/slice-ws3` `fb6ef67` after this lane's card was built); giving her a talk topic set is a follow-up.
- prod-quest's `OrientationMountStub` (their branch) is deleted when this merges (their MOUNT_HOOKS.md merge point).
