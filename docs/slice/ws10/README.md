# WS10 (cloud lane `ws10`): overhaul leftovers, headless items

Branch `claude/cloud-ws10`, merged with `claude/overhaul-integration` at `633f181` (contains `799aa17`).
Other WS10 items belong to other lanes: G24/G29/G30/SR-07/SR-36, the telegraph, the bandit wind-up and the
hit sparks to `overhaul-polish`; LIFE-04 and the `receive_hit` / outlaw-kit Q10 test to `overhaul-ai`.

## What was built

### 1. `test_rig`, `test_swing_contact`, `test_village`: green, and in the core list
| Test | Was | Cause | Fix | Now |
|---|---|---|---|---|
| `actors/player/tests/test_rig.gd` | 174 checks, 6 failed (`turn_in_place` x2, `directional` x4) | Godot 4.8-beta5 headless reports the root Window as 0x0 after the first frame. With the project's `canvas_items` stretch the final transform is singular (`det == 0`), and `push_input` scales every mouse motion's `relative` to (0, 0). The controller never saw the test's mouse. `ValleyHud._ready` already has the same guard | Test harness: `_unstretch_headless_root()` turns stretch off, but only on a 0x0 headless root. No game code changed and no check weakened | 174 / 0 |
| `rig/tests/test_swing_contact.gd` | 30 checks, 6 failed | (a) **Code.** A heavy right cut's swept radius shell (8 cm) grazed the target's hanging forearm one sub-step before the blade itself met the hips. The blow landed on the arm 6.4 cm from it, outside the 0.05 m gate, at every distance from 1.10 m to 1.25 m. (b) **Outdated geometry.** The negative control expected the legacy one-tick sweep to miss by >= 0.20 m at a single distance. That number dates from the 2.2 m hero with 1.9 m smooth weapons. Gear README:11-13 makes the hero rig scale 1.0 (1.625 m) with voxel weapons (Dane axe reach 1.3 m against 1.9 m), so a tick moves the tip about two thirds as far, and the one-tick overshoot depends on where in the tick contact falls (0.04 to 0.42 m across distances) | (a) `RigActor._blade_contact` (`rig_actor.gd`) refines every hurtbox the sweep overlapped and lands where the blade's own segment touches first. If the shell only grazes, it follows the arc on while the shell stays on the body. (b) The positive gate (<= 0.05 m, frozen pose) is now checked at all 7 distances from 0.95 to 1.25 m, not just one, so it is stricter. The negative control is the worst legacy error over the same band and must be >= 0.10 m (twice the gate). Worst cases now: 0.42, 0.34, 0.13, 0.17 and 0.15 m | 30 / 0 |
| `actors/player/tests/test_village.gd` | 1 failed ("walks 5 m" timed out) | The v2 village spawns the hero facing the house's open door (`rig_village.gd:114`). The straight walk from there passes the door front, and after 4.6 m it hits a 2x2-voxel post at voxel (189, 180). The test's own comment says the walk is +x to dummy 0's patrol corner (196, 214), which is still that corner in v2 | The test points the camera down its documented walk before walking. Same 5 m in under 400 frames | 10 / 0 (5 m in 2.18 s) |

All three are deterministic: the same results in 2 to 3 runs, with and without `--fixed-fps 60`. They are registered in
the core list (`tools/ci/run_godot_headless_ci.ps1`).

### 2. `OVERHAUL_PROBE_DIR` leak (polish README:88)
`tools/overhaul_checks/tests/conftest.py` adds an autouse fixture that unsets `OVERHAUL_PROBE_DIR`,
`OVERHAUL_CHECKS_STRICT`, `OVERHAUL_CHECKS_REQUIRE_PROBES` and `OVERHAUL_CHECKS_REPORT_ONLY` for every tool test.
**Overlap:** `overhaul-polish` (`9dea3ea`) fixed the same leak separately, with a fixture in `test_run_checks.py` that
unsets `OVERHAUL_PROBE_DIR` only. The two don't conflict (different files) and do the same thing for that variable. Mine also
covers the strict and require-probes switches. Before the fix, `OVERHAUL_CHECKS_STRICT=1 OVERHAUL_CHECKS_REQUIRE_PROBES=1`
with a probe dir made 3 tool tests fail; that part is not covered by polish's fix. Merge both, or keep mine only.

### 3. Camera lens inside drawn meshes: the tool works again; the count is not driven to 0
- `actors/player/tests/camera_sweep.gd` **could not run on this head.** It called `LivingValley._refresh_camera_probe_exclude`,
  which AI round two deleted (ai/README:95), and died before its first station. It now calls that function only if it exists.
- The lens-in-mesh test (test B) built a whole `TriangleMesh` for each merged mesh. The town's craft mesh `Craft_64` alone
  used more than 500 MB. Meshes longer than 24 m are now cut to the faces within 20 m of the station being swept. The
  inside test is three rays (up, sideways, down) that must each leave through a back face within 4 m.
- **Self-check:** at least half of 40 points on tree-trunk axes must read as inside, or the run fails, so a run that
  measures nothing cannot pass.
- **Headless:** the valley builds no meshes headless, so the sweep runs in two processes. Phase one records each frame's lens
  to `<out>.lenses.json`. `phase2=<file>` builds the same world's meshes with no collision and tests the recorded lenses.
  Phase one passes: 3 stations (quick), 5,989 frames, 0 behind collision.
- **Not finished, and why:**
  - **Out of memory.** This cloud box is a 14.3 GB memory cgroup shared by about 7 agents. Phase two (about 3.2 to 4.1 GB
    resident) was killed by the out-of-memory killer in 6 attempts, as were other lanes' Godot processes in the same
    minutes (`dmesg`).
  - **Possibly not the same world.** Phase two's voxel hash did not match phase one's (`d8c60d74…`). It builds with no
    session (seed, settlement, biome and culture are passed), so the session's structure state is probably missing.
    The run reports that and fails rather than trust its count.
  - **No fix yet.** With no trusted count, no colliders were added: there is no list of which meshes the lens enters on
    this head (the camera README's `ValleyArch_*` names come from an older world build).
  - **The windowed run is the measurement to trust.** It is single-process, with the meshes already built and the self-check on.

### 4. Bow draw pose and hanging sparks
- **Bow:** the draw itself was fixed earlier. The feel pass added shots `06f` (FSM draw 1.00) and `06g` (in play), and I
  looked at `feel/after/06f`: bow arm out, string drawn back, arrow nocked. gear/README:102 is stale. A new headless gate
  locks the pose in: `rig/tests/test_bow_draw_pose.gd`.
  - At full draw, the nock sits 0.417 m from the bow hand (gate >= 0.30).
  - The string hand is +0.038 m above its shoulder.
  - The shot line points where the hero faces (dot product 0.78).
  - The full-draw frame shows and the arrow is visible.
  - Negative control: the rest pose (0.133 m, -0.134 m) fails.
- **Sparks:** not done here. `overhaul-polish` `c6216f5` already rewrote the hit burst in `combat_feedback_vfx.gd`
  (`HIT_LIFE_S = 0.16`, cubes gone in 0.16 s) and tests it in `test_combat_feedback_vfx.gd`.

### 5. NPC and inn-patron kits
- `GearLayers.CIVIL_KITS` has five kits of working dress, painted over the culture's own clothes:
  - `working`: hide boots and a leather belt.
  - `aproned`: a linen apron for bakers, innkeepers, traders, healers and craftsfolk.
  - `smith`: a leather apron from chest to knee, bracers and boots.
  - `robed`: soft shoes and a cord, for clerics, scribes, officials and singers.
  - `child`: shoes and a cord. A child is never put in armour.
- The kits only repaint the body's own voxels. Nothing is added, so nothing can clip and each figure stays one baked mesh on
  the shared material.
- `npc_kit_for` gives these kits to everyone who does not carry arms. Guards keep `watch`/`sergeant`, outlaws `outlaw`.
- Patrons: `RigParts.patron` calls `GearLayers.dress_parts` (shoes and a belt on the figure's part volumes).
  `PatronBuilder` output, the golden, is untouched.
- Gate: `rig/tests/test_npc_kits.gd`.
  - All 19 Belorgard residents are dressed. Kits: aproned 8, watch 4, robed 3, child 2, smith 1, working 1.
  - All 12 patrons are dressed: 150 to 196 voxels painted each, voxel count unchanged.
  - Working dress adds 0 voxels; one skin per resident on one material.
  - The role table holds, and builds are deterministic.
- Draw calls: kits add 0 meshes and 0 materials, so the 47 / 55 AI-character draw calls (ai/README) don't change.
- `test_figures` compares the patron split with the builder before the kit: it checks palette ids, and the kit repaints on
  purpose.

## Decisions (one line each)
- `test_rig`: fix the headless root in the harness, not the controller. The engine quirk is headless-only, and the game's
  own guard (ValleyHud) already treats it that way.
- Swing contact: the blade's own touch beats an earlier shell graze on the same target. This is a combat behaviour change:
  a heavy cut aimed down the centre line no longer "hits the arm" because the axe head brushed a hanging hand.
- Swing negative control: 2x the gate, worst case over the reach band. The 0.20 m single-distance number described the 2.2 m hero.
- `test_village`: walk the documented +x line. I did not move the post or the spawn facing (RigVillage v2 world content).
- Civilian kits repaint only, so no new clipping risk and the hero `gear_clearance` stays as is. Civilian kits borrow the
  villagers' existing ramps, so the palette budget doesn't change.
- Patrons get one kit (`working`). Their recipes carry no role.
- Sweep phase two builds a session-less world and checks the voxel hash; it doesn't fake a pass when the hash differs.

## Edits to shared files
- `game/actors/player/rig_actor.gd`: new `_blade_contact()`; `_sweep_substeps()` picks the contact through it (one block).
  No other lane changes this file.
- `game/rig/rig_parts.gd`, `patron()`: optional `dressed := true` parameter and the `GearLayers.dress_parts` call.
- `game/people/villagers/npc_assembler.gd`, `build_rig_desc()`: splits on `gear.tags` instead of `gear`; stores `rd.gear_painted`.
- `tools/ci/run_godot_headless_ci.ps1`: 6 core rows added (test_rig, test_swing_contact, test_village, test_bow_draw_pose,
  test_npc_kits, test_figures); the merge conflict with integration was resolved by keeping both blocks.
- I did not edit `living_valley.gd`, `valley_world.gd`, `world_hud_orchestrator.gd`, `launcher.gd`, `main_menu.gd`,
  `rig_stances.gd` or `docs/FORK_DRIFT.md`.

## Gates (at the merge commit, Linux headless, Godot 4.8-beta5)
| Gate | Command | Result |
|---|---|---|
| Core headless list | `bash tools/ci/run_godot_headless_ci.sh -q` | 46/47 in the full run. The one failure, `test_journey_continuity`, was exit 137: killed by the shared cgroup's out-of-memory killer, not a test failure. Re-run alone: `--only test_journey_continuity` 1/1 PASS (305 s). So 47/47 |
| The three tests | same, rows `test_rig` / `test_swing_contact` / `test_village` | 174/0, 30/0, 10/0 |
| New tests | `test_bow_draw_pose`, `test_npc_kits`, `test_figures` | 8/0, 8/0, 95/0 |
| data_tools_ci | `bash tools/ci/data_tools_ci.sh` | 55/55 (FORK_DRIFT check passed too) |
| overhaul_checks_ci without the variable | `bash tools/ci/overhaul_checks_ci.sh` | 65/65, OK |
| overhaul_checks_ci with `OVERHAUL_PROBE_DIR` | `OVERHAUL_PROBE_DIR=<dir with a fresh gear_clearance.json> bash tools/ci/overhaul_checks_ci.sh` | 65/65 (was 64/65); gear_clearance PASS, 0 pairs, deepest 0.9 voxels |
| Tool tests with probes + strict + require-probes | `pytest tools/overhaul_checks/tests` with all three set | 65/65 (was 62/65) |
| Also run | `test_two_players` 19/0, `test_combat_profiles` 41/0, `test_resident_schedules` 13/0, `test_combat_brains` 17/0, `input_lint --strict-raw` 0 raw keys | pass |
| `tools/golden.gd` | needs oracle dumps that are not on this box | 27 "no oracle dump", which is the environment, not this branch. The patron goldens hash `PatronBuilder`, which I did not change |

## Owed to the PC (frames and windowed runs)
1. **Shots 04, 05, 06 (a-h) and 11, by eye:** `capture_contact_sheet.gd -- only=04,05,06,11 res=1920x1080`.
   - 06f/06g must still show the bow drawn.
   - 11a-c: a heavy right cut freezes on the hips/torso, not beside the hand.
2. **Lens sweep, windowed:** `godot --path game --script res://actors/player/tests/camera_sweep.gd -- out=<json>`.
   - Expect the self-check line "found inside" for at least 20 of 40.
   - Then report the frames inside a visual mesh and the mesh names.
   - Spot frames: for the first 3 `examples` rows, put the hero and camera at the listed `hero`/`cam`/yaw/pitch and save
     the frame. It must show whether the lens is inside geometry.
   - Colliders for the meshes it names (or a camera-only layer) are then for the World track / the next WS10 pass.
3. **NPC kits, frames:**
   - Valley square at 12:00, day 727 (the market peak; `capture_ai.gd`, the `market` shots): the stall keepers in linen aprons, belts and shoes.
   - Forge at 09:30 (`forge_0930_smith_at_the_anvil`): the smith in a leather apron and bracers.
   - The inn at 19:00: patrons with dark shoes and belts. `capture_contact_sheet.gd` patron turnaround (`turn_patron`).
   - The culture's colours must still read, nothing must speckle, and the tone must stay worn.
   - Also measure character draw calls at the market peak: they should be unchanged (47 / 55).
