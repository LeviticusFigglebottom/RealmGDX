# Lane polish-r4 (cloud): waystones on standing stones, heavy wind-ups off the face

Branch `claude/cloud-polish-r4`, from integration `3ed944b`, with `claude/cloud-props` merged in (`0e1f082`, then
`c92e0fa`) because the waystones are built on its prop pipeline, then integration `d654cf3` and `f82d09c`. Headless only (Linux, Godot 4.8-beta5); nothing
below was rendered. Frames are listed under "Frames owed".

## 1. The five waystones, back in the default game

In the default game (`show_legacy_kiosk_props: false`) the five ValleyPillarHub waystones could not be used:
`77ace92` hid the kiosk poles and their interact. Q5 says keep the mechanic and re-host it on a grounded voxel prop.
Each waystone is now a **standing stone by a road out of the village**, and the interact key works there.

- **The stones** (`tools/ai_props/aip_waystones.py` -> `data/ai/voxel_props.json`, the props lane's pipeline and
  checker): a tapering slab 1.75 to 2.19 m tall (28 to 35 voxels), modelled on the reference stone circle
  (`region_structures.gd _stones`). It has painterly stone tones in broad patches (J1: darker jitter only, about 7 %),
  moss rising from the foot and thicker on the shaded back, a moss cap and lichen up high, and packing stones at the
  foot. Its road face carries a waymark cut one voxel deep and picked out in old paint, with a cut line over it (J3):
  - Guild: the anvil, in ochre. A cast horseshoe is propped at the foot.
  - Abbey (cathedral): the arch, in woad. A burnt-down candle stub sits at the foot.
  - Wayfarers: the compass star, in verdigris. A coil of cord lies at the foot.
  - Assize: the scales, in madder. Tithe pennies are stacked on a flat stone.
  - Physick: the cup, in sage. A wilting posy lies at the foot.

  The things at the foot are "evidence of someone just here". There is no glow, so no light anchor is needed. Each
  stone is ONE model placed whole (`placed` table), stance `ground`, kind `station`, with a `use` marker on the
  ground 0.625 m before the face. Preview: `docs/visual-audit/ai/props/waystones.png`.
- **Placement** (`game/scenes/valley/valley_waystone_stones.gd`, `ValleyWaystoneStones extends
  ValleyGroundedProps`): the props lane's rules are reused unchanged (`_gather_keepouts`, `_place`, `_blocked`,
  `_record`, `_make_node`). They are deterministic, level ground, the lowest ground under the footprint, clear of
  roads, water, buildings, residents' places, patrol legs, combat grounds and trees. On top of those rules each
  stone:
  - also needs the walkable ground (`ValleyWorld.ground_y_at`) to agree with the voxel ground within 0.1 m at the
    stone and before its face;
  - keeps 6 m from every WS7 re-host anchor, every props-lane prop and every campfire;
  - keeps 10 m from the tavern door, the smithy yard, the dungeon portal, the WS5 notice board and the market
    cross, and 12 m from the granary. Without this the assize stone landed 2.5 m from the notice board and took its
    key (`test_valley_deeds_live` failed 3 checks; it passes now).

  Each stone stands on the verge, its cut face turned to the road. Seed 1, as placed:

  | Waystone (hub id) | Stone | Origin (x, y, z), yaw | By |
  |---|---|---|---|
  | `grand_guild_post` | `waystone_guild` (anvil) | (16.00, 3.25, 6.00), -176 deg | the road to the smithy, 11.7 m from it |
  | `civic_cathedral_board` | `waystone_cathedral` (arch) | (-99.78, 1.50, 14.57), 51 deg | the watermill road, 11.6 m from the mill |
  | `admiralty_wayfarer_post` | `waystone_wayfarer` (star) | (-53.11, 2.00, 0.55), 2 deg | the east end of the stone bridge road |
  | `assize_exchequer_pillar` | `waystone_assize` (scales) | (4.78, 3.25, -11.54), -89 deg | the road south of the crossroads toward the market |
  | `apothecary_physick_post` | `waystone_physick` (cup) | (100.00, 4.75, 13.00), 132 deg | the farm road, 13 m from the barn |
- **The hub's records move onto the stones** (`ValleyPillarHub.set_waystone_ground`). `world_pos` is the stone's
  ground origin, `grounded` and `on_stone` are true, and `kiosk_pos` keeps where the kiosk stood. Anything that asks
  the hub where a waystone is (the grand audit, wave 5) therefore finds the stone.
- **Interact** goes through the props lane's binding, as the cloud lead asked. `ValleyEconomyBinding.REHOSTS` has
  five rows of kind `"waystone"` with anchor `"waystone:<hub id>"` (the stone), and `open_rehost` calls
  `action_interact_waystone(id, false)`. The interaction card opens; its choice opens the codex at the waystone's
  chapter. The notice goes to the NoticeFeed and codex pages are discovered, per player slot. Reach is
  `REHOST_RADIUS_M` (2.6 m). **`living_valley.gd` is not changed by this lane** (the first commit added a one-line
  hook in `action_context_interact`; the second removed it again in favour of the re-host binding).
- **Legacy mode is unchanged:** with `show_legacy_kiosk_props: true` no stones are raised. The records stay on the
  kiosks and the old kiosk interact path works as before.
- **Collision:** one box per stone (see 1b).
- **Draw calls:** each stone is one `AiVoxelModels.merged` mesh with one surface and no shadow (the props lane's
  convention), so one draw call each and **+5 draw calls** for the five stones. Built only with visuals (not
  headless).

## 1b. Grounded props are solid (added scope, PC lead)

All 14 grounded props have collision:
- the props lane's 8 placed props;
- its raided-cart wreck (made when a caravan is plundered, freed with the wreck);
- the 5 waystone stones.

Each prop has exactly one `StaticBody3D` holding one `BoxShape3D`, sized to the prop's voxel bounds:
`ValleyGroundedProps.bounds_of`, the union of its parts' model boxes, height included. The box is on the world layer
(1), the one the actors collide with. It is built headless too, independent of visuals. The code is
`ValleyGroundedProps._make_body`, called from `build`, `_add_wreck` and `ValleyWaystoneStones.build`, and freed in
`_drop_wreck` and `clear`.

Props with an open interior or spread-out pieces get **compound collision** (`ValleyGroundedProps.COMPOUND_PROPS`):
- `sparring_ring`: 49 boxes;
- `road_patrol` (barrier, lantern pole, banner): 28 boxes.

The boxes come from `boxes_of`. It takes the prop's standing voxels (everything above the one-voxel ground layer the
prop lays on the terrain, which stays walkable) in columns of 6 x 6 voxels, and puts one box over each column, down
to the ground. That gives a post, a run of rope or rail, or the pell. Every other prop keeps its single box. Ser
Aldric's yard (lane prod-quest) can now walk into the ring through its opening.



The polish round three probe (`rig/tests/test_windup_pose_face.gd`: 22 cameras, held pose and every blend frame) now
also covers `heavy overhead` and `heavy left`. A heavy weapon is held on a haft, so on the heavy cases **both**
forearms and fists are looked at, not only the right ones. Each fighter first settles in its family's guard (40
frames), as a fighter does before it swings, so the blend that is checked runs from guard to wind-up. The one-handed
cases still look at the weapon arm only.

The cause was the forward (left) hand, not only the right forearm:

- **`heavy_2h` ready**, the guard every heavy swing starts from, already had the forward hand before the chin. With
  the old values it crossed the lower face in 8 of 20 views, so every frame of every heavy wind-up blend crossed
  (51/51).
- **`heavy_overhead_wind`** held the fist before the chest at mid-line with the haft rising in front of the face:
  10 views held.
- **`heavy_left_wind`** held the forward hand before the chin from the fighter's left: 5 views held.

Fixed (`game/rig/rig_stances.gd`; values found by a headless search over candidate poses, then checked against gear
clearance):

| Pose | Was | Now |
|---|---|---|
| `heavy_2h` ready, right arm | fist (-3.6, 2.8, 5.4), fwd (0.80, 0.58, 0.15) | fist (-3.6, **1.2**, 5.4), fwd (0.93, 0.33, 0.155): the guard is held low, with the haft at a shallow slope across the body |
| `heavy_left_wind` | fist (-3.2, 4.4, 5.4), fwd (0.80, 0.60, 0.05) | fist (-2.2, **3.0**, 5.4), fwd (0.968, 0.242, 0.06): cocked low, like the blade backhand fix |
| `heavy_overhead_wind` | fist (-0.6, 3.6, 5.0), fwd (0.22, 0.90, 0.38) | fist (**-7.4, 4.0, 2.6**), fwd (0.0, 0.976, 0.217): the rear fist is out at the right shoulder and the haft upright beside the head (PR2) |

Torso, hips and head turns are unchanged. In the overhead case the probe's "fist is up over the shoulder" check
stays for one-handed swings. Two-handed, the rear fist stays at shoulder height, because the forward hand must
reach the haft with these short arms (for every candidate tried, the fist settled within 0.07 m of the shoulder).
For heavy, the probe checks that the fist is at the shoulder (within 0.1 m) and beside the head, not before the face.

Found, not changed: looking at the left arm on **one-handed** swings too, `blade_overhead_wind` has the off-hand
forearm over the face from the fighter's left front (+15 to +75 degrees, standing eye). That arm is the empty
guard hand, not the sword arm. It is for the feel track.

## Decisions (one line each)

- Waystones only in the default game; legacy kiosk mode keeps its kiosks (two bodies for one record would confuse
  `world_pos`).
- Five spots by the roads out of the village, each beside the place its lore belongs to (smithy, mill, bridge, market
  cross, farm). They are not on the village green: that was the old crossroads, where the kiosks stood on the
  carriageway.
- One model per stone (not an assembly), so each stone is one merged mesh and placed whole.
- No shadow, like the props lane's props. One draw call each; shadows would add one per cascade.
- No proximity prompt: WS7 re-hosted props have none either, and `valley_hud.gd` is not this lane's file.
- Interact goes through `REHOSTS`, not a `living_valley` hook (the cloud lead's instruction, 2026-12-16).
- The heavy guard was changed as well as the two wind-ups. The gate asks for every blend frame clean, and the blend
  starts from the guard.
- The face check covers both arms only for two-handed (heavy) swings. One-handed it stays on the sword arm, as it was.

## Edits to shared files (by function)

- `game/scenes/valley/living_valley.gd`: **none** (net; see above).
- `game/scenes/valley/valley_economy_binding.gd` (WS7, props lane):
  - `REHOSTS`: five waystone rows appended.
  - `_rehost_anchor`: a `"waystone:"` branch, `ValleyWaystoneStones.stone_of`.
  - `open_rehost`: a `"waystone"` match arm.

  No open branch touches this file.
- `game/scenes/valley/valley_pillar_hub.gd`:
  - `build_waystones`: a `kiosk_pos` field, and one line at the end, `ValleyWaystoneStones.mount(...)`.
  - New: `set_waystone_ground`.
- `game/scenes/valley/valley_grounded_props.gd` (props lane), for collision:
  - New: `bounds_of`, `_make_body`.
  - `build`: one line, a body per placed prop.
  - `_add_wreck`: one line.
  - `_drop_wreck`: frees the body too.
- `game/rig/rig_stances.gd`: `STANCES.heavy_2h.ready`, `ATTACKS.heavy_left_wind` and `ATTACKS.heavy_overhead_wind`,
  with comments.
- `tools/ai_props/ai_props.py` (props lane):
  - `import aip_waystones`, plus one `SHEETS` row.
  - `build_all`, `all_assemblies`: one line each.
  - New: `all_placed`, used in `export_doc`.
- `tools/ai_props/tests/test_ai_props.py`: `WAYSTONES` list. `test_every_grounded_prop_is_placed_from_known_models`
  now expects `PLACED | WAYSTONES`. Two new tests: the stone is placed whole and stands at human scale; its mark
  is cut into the road face, open to the air, at eye height or above.
- `data/ai/voxel_props.json`: regenerated (5 new models and 5 `placed` rows).
- `game/tests/grand_audit/test_grand_full_game_e2e.gd`: in `_run_pillar_5_post_wave4_and_rpg_pillars`, the G29
  launch no longer passes `show_legacy_kiosk_props` (back to the default game, as before `4e3de1d`). G29 also
  requires every waystone `on_stone`, not in legacy mode, and within 0.1 m of the walkable ground. This makes the
  test stricter.
- `game/tests/test_live_play_fixes_a.gd`: LFA-04 tests the **old kiosk spot** (`kiosk_pos`) for "no hidden kiosk
  hijacks [E]". The waystone now answers from its own stone, which is not hidden.
- `game/rig/tests/test_windup_pose_face.gd`:
  - `CASES` gains heavy overhead and heavy left.
  - `ARM_BONES_1H` / `ARM_BONES_2H`.
  - The guard settle goes from 3 to 40 frames.
  - The overhead fist check is per family.
  - Hits are reported per bone.
- `tools/ci/run_godot_headless_ci.ps1`: two rows at the end, `test_waystone_stones` and `test_prop_collision`.
  Merge conflicts with integration's new rows (ws5b, slice-ws2, ws9) were resolved by keeping every row.
- Not touched: `docs/FORK_DRIFT.md`, `valley_hud.gd`, `world_hud_orchestrator.gd`, `launcher.gd`, `main_menu.gd`.

## Gates (Linux headless, branch head)

| Gate | Command | Result |
|---|---|---|
| Grand e2e (alone) | `godot --headless --path game --script res://tests/grand_audit/test_grand_full_game_e2e.gd` | **44/44**, orphan delta 0, both before and after the integration merges. **G29 PASS in the default game:** `waystones=5 grounded=true interact=true s1_clean=true` |
| Waystone stones (new, core list) | `res://scenes/valley/tests/test_waystone_stones.gd` | **37/37**: DATA 5, GROUND 6, CLEAR 11, HUB 1, OPEN 6, DEAD 1 (old kiosk spots answer nothing), DRAW 2 (5 meshes, 5 surfaces, 0 shadow casters; deterministic), KIOSK 1, LEGACY 2, ORPHANS 0 |
| Wind-up face probe | `res://rig/tests/test_windup_pose_face.gd` | **48/48** (was 28, on 3 cases). With the old heavy poses the new cases fail: overhead held 10 views and 51/51 blend frames; left held 5 views and 51/51 frames |
| Gear clearance, gated scenarios, 4 kits | `gear_clearance_probe.gd` (+`kit=`), then `gear_clearance.py` | **PASS**, deepest bare 0.9, soldier 0.9, knight 1.0, traveller 0.9 (the same as before) |
| Gear clearance, heavy left swing (one-off probe, `heavy_swing` driven left) | as above | PASS for every kit, deepest 1.0 (as before). **No pair newly past 1 voxel** in either probe. Worst new: `bastard_longsword` heavy overhead into torso -0.46 -> -0.95 voxels |
| Swing contact | `res://rig/tests/test_swing_contact.gd` | 6 failed, the same 6 as before the change (negative controls) |
| Grounded props (props lane) | `res://scenes/valley/tests/test_grounded_props.gd` | 54/54 |
| WS7 economy | `res://scenes/valley/tests/test_ws7_economy.gd` | 54/54 (Q5: every REHOSTS row, waystones included, has its prop and opens) |
| Live play fixes A | `res://tests/test_live_play_fixes_a.gd` | 5/5 |
| ai_props | `pytest tools/ai_props/tests`, `ai_props.py check`, `export --check` | 284 passed; 98 models, 0 errors; up to date |
| data_tools_ci | `bash tools/ci/data_tools_ci.sh` | Before the last integration merge: 54/55; the one failure was `fork_drift doc check`, which is expected (not committed). On the final head: 51/55. The 3 new failures (`save_audit tests`, `save_audit mapping`, `release_pkg tests`: `test_real_repo_mapping_is_complete` and `test_exported_exe_smoke_script_exists_and_clean`) fail identically on a clean checkout of integration `f82d09c`, so they come from integration, not this lane |
| overhaul_checks_ci | `bash tools/ci/overhaul_checks_ci.sh` | exit 0; 65/65 tool tests (67/67 on the final head). With probe data (terrain dump plus the gear probe above), see the note below this table |
| input lint | `input_lint.py --strict-raw` | 124 actions, 0 raw-key matches |
| raw RNG lint | `raw_rng_lint.py check` | 0 errors |
| Prop collision (new, core list) | `res://scenes/valley/tests/test_prop_collision.gd` | **35/35**. SHAPE 15: the 12 solid props have one box each, matching their voxel bounds (0.000 m off). The 2 compound props have every box inside their bounds, all standing voxels covered (1507 and 1333) and the ring's middle clear. RING 3: the player walks in through the ring's opening to 0.27 m from its middle; walking from the middle at a post, the player is stopped 0.35 m short of it (1.53 m from the middle); with the ring's boxes off, the same walk leaves the ring. WALK 2: walking at the guild stone the player closes 2.28 m and stops 0.28 m from its box; with the box off, the same walk goes 2.7 m past it. REACH 14: all 13 mechanics open from 1.5 m beyond their use points, 0.55 to 1.69 m clear of every box. ORPHANS 1 |
| Core headless list | `bash tools/ci/run_godot_headless_ci.sh` | see "Core list" below |

overhaul_checks_ci with probe data:
- `gear_clearance` PASS.
- `ground_confetti` FAIL: hamlet 16215 singles, region 1457 singles, valley 0/0/0.
- This lane changes no terrain code (stones are meshes, not terrain voxels), so ground_confetti is not worse.

### Core list

`bash tools/ci/run_godot_headless_ci.sh --timeout 1800` on the final head (after merging integration
`f82d09c`, toolchain re-run):
- **71/73** in the full run. The two failures were `test_flagon_door` and `test_ws9_census_hamlet`, both exit 137
  (OOM-killed on the shared 16 GB box).
- Each passed on a rerun alone (`--only`): `test_flagon_door` in 156 s, `test_ws9_census_hamlet` in 204 s.
- `test_first_ten_minutes` passed (439 s; an earlier run was OOM-killed).
- All 5 Python checks PASS.
- So **73/73 green**.

This lane's rows: `test_windup_pose_face` 48/48, `test_waystone_stones` 37/37, `test_prop_collision` 32/32.
Integration's own rows that touch this work: `test_grounded_props` 54/54, `test_ws7_economy` 54/54,
`test_valley_deeds_live` PASS, `test_swing_contact` PASS (ws10's version), `test_rig` PASS.

Grand e2e on the final head (run alone): **44/44**, orphan delta 0, G29 PASS in the default game.

## Frames owed (PC)

All are in the Living Valley, seed 1, default game (no legacy switch), at 12:00. Each stone is in frame with its cut
face lit and its foot on the turf; no kiosk pole is anywhere in shot.

| Shot | Camera (x, y, z) | Target | Must be visible |
|---|---|---|---|
| W1 guild | (14.5, 4.8, 1.6) | (16.0, 4.3, 6.0) | the anvil mark in ochre, the horseshoe at the foot, the smithy road behind |
| W2 abbey | (-95.5, 3.1, 16.5) | (-99.8, 2.6, 14.6) | the arch in woad, the candle stub, the watermill road |
| W3 wayfarers | (-51.8, 3.6, 5.0) | (-53.1, 3.1, 0.6) | the star in verdigris, the coil of cord, the bridge road |
| W4 assize | (0.3, 4.9, -10.3) | (4.8, 4.4, -11.5) | the scales in madder, the pennies on their flat stone, the market road |
| W5 physick | (102.5, 6.3, 9.1) | (100.0, 5.8, 13.0) | the cup in sage, the posy, the farm road |
| W1c..W5c cards | stand on each stone's use point (0.6 m before the face), press interact | n/a | the waystone's interaction card (title, motto, "Read more in the codex"), then the codex at its chapter after the choice |
| H1 heavy guard | `rig_capture.gd -- poses`, heavy (great axe), ready, front three-quarter (both sides) | n/a | the haft low across the body, the forward hand under the chin |
| H2 heavy overhead wind-up | same, `windup = [&"heavy", &"overhead"]`, front three-quarter both sides | n/a | the rear fist out at the right shoulder, the haft upright beside the head, the face clear |
| H3 heavy backhand wind-up | same, `windup = [&"heavy", &"left"]`, front three-quarter both sides | n/a | cocked low across the body, both hands below the chin, the face clear |

For the lead's eye: whether a 2 m stone with no shadow sits well on the turf at noon. The ground patch at its foot is
the contact; shadows would cost one draw call per cascade per stone. Also check the longsword's pommel against the
torso on the heavy overhead wind-up (-0.95 voxels at worst, inside the 1-voxel gate).

## Merge notes

- Merge `claude/cloud-props` first (this branch contains `c92e0fa`), then this branch.
- If props changes `data/ai/voxel_props.json` again, regenerate with `python -I -B tools/ai_props/ai_props.py export`
  after merging. The file is generated, so do not resolve it by hand.
- `ValleyWaystoneStones` subclasses `ValleyGroundedProps` and calls its private placement helpers. A props-lane
  rename of `_place`, `_fit`, `_blocked`, `_gather_keepouts`, `_make_node` or `_keep` must be applied here too.
- Guide: `tools/release_pkg/HOW_TO_PLAY.txt` gains three lines on the waystones, under "The roads and the wild":
  what they are, press E to read the record, and what it tells you goes into your Codex.
  - W10C-24 now **requires** "Waystones" and "standing stones" in the guide; it used to require their absence. The
    other hidden landmarks are still forbidden.
  - `test_release_pkg.py` drops "Waystones" from `GUIDE_FORBIDDEN` and requires "Waystones", "standing stones"
    and "Codex".
  - wave10 suite 28/28. release_pkg pytest 19/20; the one failure (`test_exported_exe_smoke_script_exists_and_clean`,
    `input=122/122`) is pre-existing on integration f82d09c.
  - `docs/RELEASE_BUILD.md` rule 8 ("not advertised until re-hosted") is now met for the waystones. The doc was
    not edited; it is ws11's.
- The FORK_DRIFT staleness in data_tools_ci is expected.
