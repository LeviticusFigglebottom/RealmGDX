# Weapons lane (claude/prod-weapons)

## The convention: how every held thing is built and held

Code: the header of `game/rig/gear/voxel_gear.gd`. Nothing else may turn a weapon: no pose, scene or animation adds a rotation to an item.

**Item space** (every weapon, shield, bow, staff and quiver that `VoxelGear` builds):

| Axis | Weapon | Shield | Bow | Staff |
|---|---|---|---|---|
| origin | the middle of the rear hand's grip | strap point on the back (buckler: the grip bar) | the grip | the grip |
| +Y | pommel to tip | top edge | upper limb | head |
| +Z | leading edge | outward face | where it shoots; the string is on -Z | front |
| +X = Y x Z | flat of the blade | across | thickness | |

A loose arrow flies along +Z, like the bow that shoots it. Markers (`Base`, `Tip`, `GripL`, `ShieldCenter`, `StringNock`) are in item space: `GripL` is on +Y.

**Socket frames** (set once on the socket nodes by `VoxelRig` and `ViewModel`, so an item is added with no rotation):

| Socket | Item +Y goes to | Item +Z goes to |
|---|---|---|
| `weapon_r`, `weapon_l` (`GRIP_FRAME`) | hand bone +z, the thumb side | hand bone -y, out over the knuckles |
| `shield_l` (`FOREARM_FRAME`) | forearm bone +z, the thumb side | forearm bone +x, away from the body |

The palm frame follows: a fist at the socket closes round the item's Y axis, knuckles toward +Z, thumb toward +Y.
A buckler in the left fist therefore faces what the fist punches at, not the fighter's side.

**Scale.** The forms are drawn at life size and exported 1.12 times larger (`scale` in `data/combat/voxel_gear_forms.json`).

## What changed

- **Every weapon and shield is redrawn as faceted geometry** (concept sheet: `concept.png`): bevelled blades with a fuller or ridge, hafts with grain and wear, wrapped grips, a curved bow with a real string, shields with a rim, boss and painted face. Grips are 2.6 to 3.8 cm thick before scale; the old ones were 6 to 12 cm.
- **Forms, not voxels, are the source.** `data/combat/voxel_gear_forms.json` describes the shapes; `tools/gear_grids/gear_grids.py export` writes `voxel_gear_volumes.json`. Never edit the second by hand.
- **One convention for all held gear** (above). The old per-item turns and the bow's 9.4 cm offset are gone.
- **All gear is 12 % larger**, after the owner's review.
- **Metal mirrors the sky** (`rig_voxel.gdshader`, `metal_mirror` and `metal_polish`). This reaches mail, plate and buckles too.
- **An archer wears a quiver** on the right hip.
- **First-person sleeves run off the screen** (`SLEEVE_LONG` in `view_model.gd`): the sculpted arms had lost the second sleeve the coarse arms had, and whole loose arms hung in view in the two-handed blows.

## Tools

- `game/rig/tests/test_weapon_fit.gd`: every weapon and shield in idle, walk, guard, draw and every swing, third and first person. Run with `--fixed-fps 60`; `only=`, `view=3p|1p`, `out=<json>`. It checks grip to palm (2 cm), edge to motion (25 degrees, at the fastest live frame and again where the cut meets somebody in front), thrust line, shield facing, bow aim, staff head up, ground, crossing a shield, and wrist bend (80 degrees, a limit this lane chose and combat-anim's poses meet).
- `game/tools/visual_audit/weapon_sheet.gd`: the owner's sheets. Columns idle, guard, wind-up, contact, follow-through; rows front, side, first person. `out=`, `only=`, `dir=`, `heavy=1`; `strip=1` shows one blow frame by frame; `overview=1` writes the owner's two pictures with every item, two-handers also from his left side.
- The gear clearance gate no longer rejects slanted faces (the old rule wanted axis-aligned boxes, which the art direction ended): `soft_share` is 0 and a cap of 3,000 triangles replaced it. Its clipping limits did not change.

## Gates, on this branch (2026-12-17, with integration 3e2e735d and combat-anim 23e54e92 merged)

| Gate | Result |
|---|---|
| `test_fp_ribbon` | 191 checks, 0 failed |
| `test_viewmodel_coverage` (sculpted hands) | 315 checks, 0 failed, worst 19.9 % |
| `test_weapon_fit` | 786 checks, 1 failed: third person, the bow's string hand 6.0 cm from the nock (limit 4), combat-anim's pose |
| `test_hand_grip` | 765 checks, 99 failed, all third-person wrists in the blows (combat-anim's poses); first person passes |
| `test_arm_clear` (combat-anim's) | 604 checks, 4 failed: the longsword's overhead, left forearm 1.95 voxels into the chest (limit 1.6) |
| `test_release_readiness`, `test_launcher`, `test_l10n_string_table` | 24/24, pass, pass (pref counts read from the data) |
| `test_combat_rules`, `test_projectile_aim`, `test_overhaul_p6a_weapons` | 55/55, 14/14, pass |
| `gear_grids.py check`, pytest of `tools/gear_grids` and `tools/client_prefs` | 17 items 0 errors, 42 passed |
| `test_rig` | 174 checks, 0 failed |
| `test_grand_full_game_e2e` | 44/44 |
| `test_overhaul_p5_locomotion`, `p2_perf_and_viewmodel`, `p6b_live_combat` | pass; 165/166 (the DLL mirror of this worktree); 8/10 (P6B-08 and P6B-09, the same two as on integration) |
| `tools/ci/data_tools_ci.sh` | 53 steps pass, 2 fail: save_audit, two entry points of `game/tools/perf` not in `docs/SAVES.md` (perf's) |

**Hit reach.** `reach_m` is the farthest the tip gets in the cuts, within 30 degrees of the aim; `thrust_reach_m` is the same for the thrusts, which lunge 14 to 50 cm further (lead's rulings). Both are measured by `measure_weapon_reach.gd`, side reach is printed apart, and P07 compares cuts with cuts and thrusts with thrusts. The staff's blows are pushes, so its hit cone is 30 degrees (was 70). The game code does not read `thrust_reach_m` yet; that is combat-feel's.

## Frames (`frames/`, all of 2026-12-17 on the tree with combat-anim 19f79c35 merged)

- `sheets/<item>.jpg`: one per weapon and shield. Columns idle, guard, wind-up, contact, follow-through; rows front, right side, first person. The bow's columns are idle, nock, half draw, full draw and after the loose.
- `fp_one_handed.jpg`, `fp_two_handed.jpg`, `fp_shields.jpg`: first person only, eight moments each (relaxed, at rest, walk, guard, wind-up, contact, follow-through, sprint).
- `fp_hammer_overhead.jpg`: the war hammer's light and heavy overhead, every second frame of a 30 fps film.
- `fp_draw.jpg`, `fp_change_weapon.jpg`: drawing a sword and a haft; one weapon put away and the next drawn.
- `fp_arrow_from_bow.jpg`, `tp_arrow_from_bow.jpg`: the arrow leaves the bow in both views.
- `fp_distance_setting.jpg`, `fp_distance_far.jpg`: the setting's row at 0 % and 100 %, and hold, cut and guard at its far end.

## Known faults in the sheets

- **Two-handers, wind-up of the right cut: the left upper arm runs through the chest** and the forearm comes out at the breastbone, all five weapons. `test_shoulder_attach` does not see it (it measures the shoulder joint only). The upright carry at rest has the same fault. Combat-anim has both; the owner's pictures wait for them. The two-handers' sheets here show the wind-up fault.
- The hero stands with a polearm level, ready, whenever he is armed; the upright carry shows on people who are not alert and on him only while he sprints (combat-anim's README, round four). In first person the level hold shows a small head, edge on.

## First person (owner's direction of 2026-12-17: handled as in Skyrim)

The weapons lane owns first person: where things are held, how they are swung, the hands. Third person is combat-anim's.

- **Holds and swings are written as they are seen**, in `game/rig/rig_view_stances.gd` (`ViewStances`): the fist and the weapon's end as fractions of the view, per kit (one hand, shield, dagger, two hands, polearm, staff, bow). `GUARDS` and `ITEM_SWINGS` hold what one weapon does differently (short hafts on guard; the war hammer's overhead comes down from the right). `ViewModel` (`game/rig/view_model.gd`) samples them on the body's own clock, so the moment of contact and the reach are the body's.
- **Rules the rows follow.** Nothing covers the middle at rest. A weapon with one working side turns it away from the player (`AWAY`) and leads with it in a cut. A cut can be followed at 30 frames a second: the end of the wind-up brings the blade into the corner of the view, the follow-through stays in view, the return runs along the bottom with the hand first. An empty off hand is not shown in a blow. The war hammer lands light blows with the hammer (the item's +Z) and heavy ones with the beak.
- **Hands** are `HandMesh` (`game/rig/figure/hand_mesh.gd`), the same sculpted hands the body has; headless runs switch sculpted figures off, so a test that judges first person must set `FigureModel.enabled = true` (the three below do). The forearm leaves the hand's line by no more than `ViewModel.WRIST_MAX`.
- **The swing ribbon** (`weapon_trail_vfx.gd`) is laid out through `ViewModel.seen_at` while its `lens` is set: the hands are drawn with a field of view of their own, so a world effect on the blade has to be moved to where the blade is seen.
- **The arrow** is drawn leaving the bow (`RangedArrowProjectile.show_from`) and joins its true path within 6 m; the shot itself is still solved from the chest.
- **Changing weapons:** the one in hand goes back to the hip or the back (`SHEATHE_T`), then the next is drawn (`DRAW_T`).
- **The setting** `camera.fp_weapon_distance` (0 to 1) sets the hands back from the eye; its far end is `data/combat/view_framing.json`, which a pack may change.
- **The spear** leads its simple chain with the thrust in both views (`RigActor._chain_family`).

Checks, each of which has been shown a planted fault and caught it:

| Test | What it judges |
|---|---|
| `game/rig/tests/test_viewmodel_coverage.gd` | share of the screen at rest, relaxed and on guard; the clear circle; the aim point; that the sculpted hands are in |
| `game/rig/tests/test_hand_grip.gd` | handle in the fist; wrists every tick, first person (75 degrees at rest, 80 in a blow) and third |
| `game/rig/tests/test_weapon_fit.gd` | grip, edge to motion, guard, bow, in both views |
| `game/rig/tests/test_fp_ribbon.gd` | the ribbon on the drawn blade (2 cm); the war hammer's faces; the spear's first simple blow |

Films and sheets: `game/tools/visual_audit/fp_film.gd` (`only=`, `view=tp`, `extras=1` for the weapon change and the setting, `shots=0` hides what was shot) and `weapon_sheet.gd` with `eyes=1`.
