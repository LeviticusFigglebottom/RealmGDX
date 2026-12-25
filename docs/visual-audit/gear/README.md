# Gear track: visual audit

Branch `claude/overhaul-gear`. Every image here is a frame of the real game (`living_valley.tscn`, High preset,
Forward+), taken with `game/tools/visual_audit/capture_contact_sheet.gd`. Design and as-built detail:
`docs/VOXEL_GEAR_SPEC.md` (revision 2).

## What changed

- **The hero is one art style.** The 12 smooth `Craft_*` overlay meshes are gone. Clothing and armour are voxels on
  the body's own 1/16 m grid (`game/rig/gear/gear_layers.gd`): three kits, traveller, soldier (default) and knight.
- **The hero is the villagers' size.** The `Vector3(1.26, 1.36, 1.26)` stretch is deleted; rig scale is 1.0 and he
  stands 1.625 m, like everyone else.
- **Weapons and shields are voxels.** 12 weapons, 3 shields and the arrow are sculpted as grids in
  `data/combat/voxel_gear_forms.json (since 2026-12-16; ASCII grids before)` and built by `game/rig/gear/voxel_gear.gd`. The smooth smithy in
  `weapon_mesh_factory.gd` is deleted.
- **Nothing clips.** Stances and swings are authored as fist targets and solved by IK each frame
  (`rig_pose_kit.gd`, `rig_stances.gd`): one-handed low guard, shield strapped to the forearm clear of the torso,
  both fists on a two-handed haft, a visible bow draw and staff cast.
- **One draw per character.** Each rig bakes into one rigidly skinned mesh on one shared material
  (`rig_bake.gd`, `rig_voxel.gdshader`); a held item is one more. Villagers and bandits got this too.
- **The old path is deleted, not switched off.** There was a `legacy_gear` switch while the gate was failing; it and
  everything behind it were removed in `c64ee24` (about 1,800 lines from `rig_parts.gd`, `weapon_mesh_factory.gd`,
  `rig_animator.gd`, `rig_style_defaults.gd`, `living_valley.gd`). Four empty `RigParts` craft functions and the
  loft helpers the arrow's flight effects use remain for callers in other tracks' files (`requests/gear.md`).

## Gates

| Gate | Baseline | Now | Result |
|---|---|---|---|
| `rig_scale` | hero 1.26 / 1.36 / 1.26 | 0 non-uniform character scales | PASS |
| `gear_clearance`: pairs past 1 voxel | 28 (deepest 4.0 voxels) | 0 (deepest 1.0 voxels; 2,025 rows, 15 items, 9 scenarios) | PASS |
| `gear_clearance`: shield against torso | present | 0 | PASS |
| `gear_clearance`: smooth meshes | 15 | 0 | PASS |
| `gear_clearance`: `Craft_*` overlays | 12 | 0 | PASS |
| Hero visible meshes | 29 | 2 (the second is the first-person hide layer) | measured |
| Hero draw calls, sun shadows on | 165 | 20 | measured |
| Hero draw calls, sun shadows off | 33 | 4 | measured |
| Valley at spawn, High | 624 | 255 (budget 350) | measured |
| Valley at spawn, hero hidden | 459 | 235 | measured |

Draw calls are from `game/tools/visual_audit/draw_call_calibration.gd` at 1080p High. The clearance margin is
exactly the 1.0 voxel limit, so any pose change needs a probe run.

Tests: `test_overhaul_p5_locomotion` 19/19, `test_overhaul_p6a_weapons` 32/32 (digest stable over two runs),
`test_overhaul_p6b_live_combat` 10/10, `gear_grids` 35/35. `test_rig` has the same 6 failures as the base commit
(the two tests that inject mouse motion headless); the 11 others this work first caused are fixed.

CI: `overhaul_checks_ci.sh` passes (65 tests). `run_godot_headless_ci.ps1 -Profile core` is 15 of 16 and
`data_tools_ci.sh` has 4 failing steps; all of those are in Phase 0 tool scripts and fail the same way on the base
commit: `mouse_capture_lint` flags the cursor write in `_save` of `capture_contact_sheet.gd` and `route_perf.gd`,
and `save_audit` wants `docs/SAVES.md` rows for the four `tools/visual_audit` scripts that write files.

## Images

`before/` is the baseline's shots 04, 05 and 06 (copied from `docs/visual-audit/baseline/`). `after/` holds the same
shots retaken, and the turnarounds. All are 256-colour palette PNGs. Each was opened and looked at.

| Shot | Before | After |
|---|---|---|
| 04 turnaround, 4 sides | [front](before/04a_turnaround_front_1920x1080.png) | [front](after/04a_turnaround_front_1920x1080.png) [back](after/04b_turnaround_back_1920x1080.png) [left](after/04c_turnaround_left_1920x1080.png) [right](after/04d_turnaround_right_1920x1080.png) |
| 05 sword and shield | [idle](before/05a_sword_shield_idle_1920x1080.png) [block](before/05b_sword_shield_block_1920x1080.png) | [idle](after/05a_sword_shield_idle_1920x1080.png) [block](after/05b_sword_shield_block_1920x1080.png) |
| 06 two-handed, bow, staff | [axe](before/06a_poses_dane_axe_1920x1080.png) [hammer](before/06b_poses_warhammer_1920x1080.png) [spear](before/06c_poses_spear_1920x1080.png) [bow](before/06d_poses_bow_1920x1080.png) [staff](before/06e_poses_staff_1920x1080.png) | [axe](after/06a_poses_dane_axe_1920x1080.png) [hammer](after/06b_poses_warhammer_1920x1080.png) [spear](after/06c_poses_spear_1920x1080.png) [bow](after/06d_poses_bow_1920x1080.png) [staff](after/06e_poses_staff_1920x1080.png) |

The 2560×1080 versions sit beside each.

Turnaround sheets, eight views 45° apart on one 1920×1080 image (`turn=` mode of the capture script):

- Hero, soldier kit, in each weapon kit:
  [arming sword + heater](after/turn_hero_arming_sword_heater_shield_1920x1080.png),
  [falchion + buckler](after/turn_hero_falchion_buckler_1920x1080.png),
  [battle axe + kite](after/turn_hero_battle_axe_kite_shield_1920x1080.png),
  [mace](after/turn_hero_flanged_mace_1920x1080.png),
  [dagger](after/turn_hero_rondel_dagger_1920x1080.png),
  [longsword](after/turn_hero_bastard_longsword_1920x1080.png),
  [Dane axe](after/turn_hero_great_dane_axe_1920x1080.png),
  [lucerne hammer](after/turn_hero_lucerne_warhammer_1920x1080.png),
  [spear](after/turn_hero_ash_spear_1920x1080.png),
  [halberd](after/turn_hero_halberd_1920x1080.png),
  [bow](after/turn_hero_recurve_bow_1920x1080.png),
  [staff](after/turn_hero_spell_staff_1920x1080.png).
- Hero in the other armour kits: [knight](after/turn_hero_knight_arming_sword_heater_shield_1920x1080.png),
  [traveller](after/turn_hero_traveller_arming_sword_heater_shield_1920x1080.png).
- [Villager](after/turn_villager_1920x1080.png), [patron](after/turn_patron_1920x1080.png),
  [bandit](after/turn_bandit_1920x1080.png).

How the sheets were taken: the hero stands in the Belorgard square where shots 04 to 06 stand, and the camera
orbits at 3.1 m. For the hero sheets, any other character within 7 m is hidden for that frame, because villagers
walk between the lens and the hero at that range; nothing else in the scene is changed. The villager and bandit
sheets orbit a live character who keeps walking. The patron is the inn-kit figure stood in the valley for the
sheet; patrons do not live there.

## What still fails or is not done

- **The knight's plate is too busy.** Each plate voxel picks one of four steel shades, which reads as speckle, not
  as plates. It needs a shade ramp by row with a dark edge line.
- **Valley villagers, bandits and the patron wear no `GearLayers` kit.** They are voxel, single-draw and carry
  voxel weapons, but their clothes come from `NpcAssembler` / `VillagerBodyBuilder`, which are not Gear files.
- **Reach is shorter than combat was tuned for.** The Dane axe reaches about 1.3 m where the old mesh reached
  1.9 m, and a heavy hit knocks the target 0.7 m back, out of reach of the next one. Knockback, enemy attack range
  and any lunge are the Combat track's to re-tune (`requests/gear.md`).
- **The third-person camera is still set for the 2.2 m hero.** He is small in shot 04. Camera track.
- **Shot 06 shows the bow held, not drawn.** The draw (string hand to the jaw, arrow nocked) is in the probe's
  `bow_draw` scenario and works in play; the capture script's shot 06 does not hold the attack button.
  - **Correction (2026-12-16, lane docs-sync): stale.** The bow draws. The feel pass added shots `06f` (draw 1.00)
    and `06g` (in play), and WS10 locked the pose with a headless gate, `game/rig/tests/test_bow_draw_pose.gd`
    (8/0, core list): at full draw the nock sits 0.417 m from the bow hand (gate >= 0.30), the string hand is
    +0.038 m above its shoulder, the shot line follows the hero's facing (dot 0.78), and the rest pose fails as the
    negative control (`docs/slice/ws10/README.md` §4). Shot 06f/06g must still show the draw in the next sheet.
- **Not measured:** first-person view-model coverage (spec line G-9), and figure palette counts (G-7).
- **Not built:** distance tiers for crowds, and the data-driven NPC armour layers of spec §3.2 to §3.4.
- Villagers walk through the edges of several 05 and 06 shots (large at the right edge of 06b); that is the live
  square, and the hero is unobstructed in each.
