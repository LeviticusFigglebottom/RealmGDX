# integ-fix-c: `test_overhaul_p6b_live_combat` P6B-08 and P6B-09 (cloud C)

Lane branch `claude/cloud-c-integ-fix`, cut from `origin/claude/overhaul-integration` at `aed76ba5` (one docs-only
commit, `docs/STYLE_RULES.md`, on top of `0e1e62cb`). Linux headless, Godot 4.8-beta5, cached cloud toolchain.

## Linux reproduces the PC exactly

`run_godot_headless_ci.sh --profile full --only test_overhaul_p6b_live_combat` on `aed76ba5` (the test is in the
`full` table, not `core`, so `--only` alone selects nothing): **8/10, exit 1**, the same two failures as the PC:

```
[FAIL] [P6B-08] ... wolf1_hp 58.0->58.0 wolf2_hp 46.0->46.0 stag_state=fleeing
[FAIL] [P6B-09] ... districts=["Belorgard Village", "West River Bend & Watermill", "Watchtower Crag & Sunken Barrow"] banner_vis=false refreshes=18->19->19 skips=5
```

A copy of the test with diagnostic prints (not committed) gave the values quoted below.

## P6B-08: the bow arrow and the staff bolt do not hurt the wolves

**What it asserts.** From 8 m behind `wolf_alpha` the Recurve Bow fires (`action_fire_recurve_bow`) and the arrow
lodges and takes HP off the wolf; from 6 m behind `wolf_stalker` the Spell Staff bolt (`action_cast_spell_bolt`)
takes HP off it; a sprinting player 12 m from `stag_hart` makes it flee.

**Observed.** Stag flees (fine). Both wolves keep full HP. The arrow's `last_hit_info`:

```
wolf_p=(98, 6, 130) player=(98, 6.2, 138) muzzle=(98, 7.52, 137.45) aim_point=(0.03, 3.83, -8.72)
hit_pos=(97.2, 7.88, 136.25) collider=.../ValleyTerrain/VoxelOverworld/FloraCollision/Flora_2_3 flight=0.032 s
```

The bolt: the same `aim_point=(0.03, 3.83, -8.72)`, the same `Flora_2_3` collider, 3.3 m from the muzzle. A direct
`register_projectile_hit` at the wolf's chest does damage it (57/58), so the encounter side is sound.

**Root cause: a stale test, not a game bug.** Since `b203cbb8` (2026-12-15, "Camera and combat: centred
third-person rig ...") a shot goes where the camera looks: `LivingValley._solve_shot`
(`game/scenes/valley/living_valley.gd:2902`) takes its ray from `_player_aim_ray` -> `PlayerController.aim_ray()`
(`game/actors/player/player_controller.gd:440`), which is the camera's position and facing. The test still aims the
old way, by setting `player_actor.face_yaw` / `aim_pitch`, and it teleports the hero and fires in the same frame, so
the controller never re-places the camera: the camera is still where the boot left it, near the valley origin, and
every shot is aimed at about (0, 3.8, -8.7), 170 m away, across the hero's own spot. (`face_yaw` only places the
muzzle.) In the live game the controller moves the camera every frame (`_process` -> `update_camera`), so the aim is
right there.

For a while the test still passed by accident: a shot that touched nothing in 40 steps fell through to the test's
"direct ballistic impact proof" (`lodge_at` on the wolf). The voxel overworld's tree-trunk colliders
(`VoxelOverworld/FloraCollision`, world track `6eb8c239`, made cheap and always on in P1 perf `ce2cb5da`) now stand
next to the wolves' patrol spots, so the misaimed shot hits a trunk 1.5 m (arrow) and 3.3 m (bolt) from the muzzle,
`step_ballistic` returns true, the fallback is skipped, and nothing hits the wolf.

**Fix (test only).** Aim the way the game aims: point the player camera at the wolf's chest and snap it there
(`PlayerController.update_camera(0.0)`) before each shot. The check itself is unchanged.

## P6B-09: the district banner does not show

**What it asserts.** Three teleports (village centre, stone bridge, watchtower crag) each followed by
`_sync_district_banner(false)` give three different district names, the ValleyHUD location banner is visible, and
the dirty-flag HUD refreshes once then skips five identical calls.

**Observed.** Districts and dirty-flag part pass. `banner_vis=false`; the HUD state at that moment:

```
banner node visible=false modulate.a=1.0 _location_timer=3.5 _target_locked=false _target_timer=0.0
_vitals_in_combat=true overlay_open=false suppressed=false
```

**Root cause: a stale test expectation against an intended HUD rule.** `c6216f56` (2026-12-15, "Wind-up
telegraph: ... banner yields in a fight") made the banner stay down while the player is in combat:
`ValleyHUD._sync_ambient_visibility` (`game/scenes/valley/valley_hud.gd:310`) and `tick_hud_effects` both add
`and not _vitals_in_combat` ("In a fight the place name is not news, and it would sit over the wind-up marker of
the enemy in front of a first-person eye"). The test reaches P6B-09 straight out of P6B-07 (the bandit camp is
alerted, `_alert_bandit_camp`) with no time passing, so the encounters still report a fight
(`ValleyCombatEncounters.is_player_in_combat`, `valley_combat_encounters.gd:3004`) and the HUD's vitals say
in-combat. In the game the leash ends that fight once the player is far from the camp (bandit leash 40 m from home,
wolf pack 35 m from the den), and the next HUD refresh lets the banner through.

**Fix (test only).** Before the district tour, let the fight end the way the game ends it: tick the encounters with
the player at the village centre until `is_player_in_combat` is false (bounded), refresh the HUD vitals, and record
in the gate that the player is out of combat. The banner assertion itself is unchanged.

## Item 1 result: fixed in the test, no aiming fault in play

Branch merged `origin/claude/overhaul-integration` `187b7e51` first (clean merge). Before the fix, on the merge:
`--profile full --only test_overhaul_p6b_live_combat` **8/10** (P6B-08, P6B-09 as above).

**P6B-08 fix.** The test now aims as a player does: after the teleport it holds the view on the wolf's chest
(`_look_at_target`): for 20 frames the controller runs as in play (`PlayerController._process` ->
`update_camera(delta)` places the camera), and each frame the test only nudges `cam_yaw` / `cam_pitch` by the angle
between the crosshair (the lens's own facing) and the chest, which is what mouse look does. No aim point is handed to
the shot; `_solve_shot` takes it from `aim_ray()` as in play. The P6B-08 assertion is unchanged.

A first try that set `cam_pitch` to the lens-to-chest angle missed by 5.7 degrees: the third-person lens is tilted
by the profile's `look_above` (`cam.rotation.x`, `update_camera` step 8) and the shoulder offset, so the crosshair is
not `cam_pitch`. That shot went over the wolf and lodged in `FloraCollision/Flora_2_2` 24 m out, behind the wolf, i.e.
a tree only stopped an arrow that had already missed. With the crosshair itself on the chest the error is 0.00 deg.

**Live-path check (new gate P6B-08L, the PC lead's question).** Same two shots, held to the live path: the
projectile's own step hits (no fallback `lodge_at`), the collider it struck carries that wolf's `combat_target_id`,
and neither the lens-to-chest ray nor the muzzle-to-chest ray meets a FloraCollision body:

```
[PASS] [P6B-08L] ... arrow{stepped=true hit=wolf_alpha by=HitBody_wolf_alpha at=7.07m lens_first=wolf_alpha off=0.00deg muzzle_first=wolf_alpha}
                     bolt{stepped=true hit=wolf_stalker by=HitBody_wolf_stalker at=5.04m lens_first=wolf_stalker off=0.00deg muzzle_first=wolf_stalker}
[PASS] [P6B-08] ... wolf1_hp 58.0->0.7 wolf2_hp 46.0->0.7 stag_state=fleeing
```

So at 8 m (bow) and 6 m (staff) with the controller placing the camera normally, the shot lands on the wolf, and the
flora colliders are not in a clear line of sight. Conclusion: no real aiming fault; the old test aimed with a camera
the controller had never moved.

**P6B-09 fix (confirmed cause).** At the start of section 9 the hero is still in a fight (`in_fight=true`: the wolves
just shot plus the bandit camp). The test now first asserts the rule from `c6216f56`: teleport to the village centre
mid-fight, refresh the HUD, force the district banner: the banner stays down (`banner_in_fight=false`). Then frames
pass at the village centre until the encounters' own leash ends the fight (bounded at 600 frames; it takes about
190-210), the HUD refreshes, and the original district tour runs. The original assertions (three different districts,
banner visible, one refresh then five skips) are unchanged and now also require `in_fight`, `not banner_in_fight` and
`out_of_fight`:

```
[PASS] [P6B-09] ... banner_vis=true refreshes=22->23->23 skips=5 in_fight=true banner_in_fight=false out_of_fight=true after 207 frames
```

After: **11/11** (10 original gates + P6B-08L), exit 0. Files edited: `game/scenes/valley/tests/test_overhaul_p6b_live_combat.gd` only
(test-side; no game or PC-owned file).

## Item 2: `test_overhaul_p4_valley_world` P4-06, four unranged MultiMeshes

The suite is in neither the core nor the full table, so it was run directly
(`godot-slot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_overhaul_p4_valley_world.gd`)
with an uncommitted copy that prints each unranged MultiMeshInstance3D.

**The four nodes** (identical on `3dd7b6eb` and on the `187b7e51` merge, both 9/10):

```
ValleySmallDungeon/DungeonBestiary/LairMatter            (210 matter cells: silk, straw, flame, ash)
ValleySmallDungeon/DungeonBestiary/Occupants_skeleton    (3)
ValleySmallDungeon/DungeonBestiary/Occupants_goblin_tribe (3)
ValleySmallDungeon/DungeonBestiary/Occupants_giant_spider (2)
```

**Yes, it fails on `3dd7b6eb` too.** First bad commit: `fece9801` (integration merge of cloud WS8, "Hollowbone Barrow
occupants"), 9/10 with unranged=3 (the three species; `LairMatter` holds no instances yet there, so it is not
counted). Its first parent `2182571c` is 10/10 (unranged=0). Cause: P4-06's rule "every drawn MultiMesh behind a
visibility range" came with the world track (`6eb8c239`), the barrow faction (`cfcce9d8`, `DungeonBestiary._build_visuals`)
was written on a branch without it, and the two met in `fece9801`. Not creature models: the occupant rigs are
`MonsterRigBuilder` meshes drawn by `game/world/dungeons/dungeon_bestiary.gd` (WS8, cloud code), not
`game/actors/critters/`.

**Fix (real, small).** `DungeonBestiary._build_visuals` now gives the three species sets and `LairMatter` a
`visibility_range_end` of the barrow's whole diagonal (`_bounds_hi - _bounds_lo`, at least 2 x `LEASH_M`) + 8 m, so
nothing drops out from any spot inside the barrow, and from the valley (the barrow sits 1.4 km off,
`DUNGEON_WORLD_OFFSET`) the sets are skipped before culling, as the overworld's flora/cover/water sets are.

**Evidence.** Before: 9/10 (`unranged=4`). After: **10/10**, `unranged=0`, exit 0.

**Files edited:** `game/world/dungeons/dungeon_bestiary.gd` (`_build_visuals` only; not a PC-owned path).

## Item 3: c-verify F1, `test_combat_sys` "valley telegraphs = combat_enemies.json x 60"

**Already fixed on integration; nothing to do.** On the `187b7e51` merge `--only test_combat_sys` passes 1/1, the check
reading `ok valley telegraphs = combat_enemies.json x 60 (14 rows) []`. The fix is `5d9ec967` (P3 combat-feel, "CombatSys
telegraph rows follow combat_enemies.json": `data/combat/combat_systems.json` rows recomputed from the P3 wind-up tuning
that `0cb14bfc` had made), reached integration in `0e1e62cb`, so every head from `0e1e62cb` on is clean and `3dd7b6eb`
(older) still shows the failure. The source of truth was the one the test names (combat_enemies.json x 60), and the PC
lane chose it. The "known, not yours" note on `test_combat_sys` in COMMON.md can be dropped for heads >= `0e1e62cb`.

## Triage of four suites (INBOX 07:13), WIP

All runs below are on the branch after merging integration `7470334e` (commit `0b`-merge on this branch), run alone
through `godot-slot --headless --fixed-fps 60`. None of the four is in the core/full tables except
`test_live_play_fixes_b` (full).

### `test_live_play_fixes_b` ARCH (9/10)

`[FAIL][ARCH] ... <= 180 draw calls (dc=570, structures=36, floating=0, beam_verts=0, ashlar_verts=0, pbr_windows=false)`

- What it counts: `ValleyWorld.get_draw_call_estimate()`, every visible MeshInstance3D surface plus every non-empty
  MultiMesh in the whole valley world (terrain, flora, water, town, dungeon), not the architecture alone. Headless, it
  counts nodes, not what a camera draws (no frustum, no visibility ranges), so it is not a rendered draw-call figure.
- Limit set in `f63ff389` (2026-12-13, "half-timber village") together with the beam/ashlar/window checks on the
  `ValleyArch_dark_beam`, `ValleyArch_dressed_ashlar`, `ValleyEmissive_window_glow` meshes.
- Those meshes are gone: `6eb8c239` (world track round two, "valley_landscape_builder.gd 1956 lines out") removed the
  `commit_to(arch_root, "ValleyArch"...)` / `"ValleyEmissive"` batches; the village is voxel craft chunks now. So
  beam_verts=0, ashlar_verts=0, pbr_windows=false are not regressions, the feature the check measured was replaced.
- Count history (same test, same seed): 71177b49 (integration just before the world track round two merge `b0a34e48`)
  dc=466 with the old meshes still present (beam 3704 < 8000, ashlar 2496 < 4000): already failing there. Runs on
  30aea9c2 / 486ee48e / f63ff389 to pin when dc first passed 180 are in progress.
- The scene budget this check guarded is now held by `test_overhaul_p4_valley_world` P4-06 (<= 120 mesh surfaces,
  <= 560 MultiMeshes all behind visibility ranges; 100 + 469 = the 570 here) and by route_perf's 350 draw calls at the
  worst rendered frame.

### `test_wave7_valley_stations` W7-05, W7-06 (+ script error at line 250)

The test boots with `show_legacy_kiosk_props: true` already (so "kiosks off by default" is not the cause here). At
W7-05 the hero stands 1 m from the guild waystone kiosk, nothing is open (no modal, no overlay, no card), `interact`
is dispatched; afterwards a hub modal IS open but it is not the waystone card (`card=false`, receipt empty). The
modal left open then swallows W7-06's interact (`ast.get_action_button(0)` is null -> the script error). Suspect:
`ValleyEconomyBinding.try_interact` (WS7/Q5 re-hosts, polish-r4 waystone stones), which runs before the legacy-kiosk
branch of `action_context_interact`; diagnosis run in progress.

### `test_wave8_valley_encounters` W8-06, W8-36 (34/36)

W8-06 is the same interact regression (sparring ring kiosk and guild waystone with legacy kiosks on); W8-36 is only
the roll-up "0 failures" gate. Same cause as wave7, fix together.

### `test_m2_fixes` (1 failing check)

`x a player dropped 4 times on seated Brannoc's head slid off onto the world every time (... 4; highest over the
floor under its centre 16 voxels: a bench, a table)`. Each drop ends `on a body false, on the floor true, over a
world surface false`, 16 voxels (1 m) over the floor: the hero stands on something that physics treats as floor
but that is not on collision layer 1 (the test's `_on_world` rays use mask 1). Diagnosis run (what the collider
is, its layer) in progress.

## Status

Items 1 to 3 done; triage WIP; gates below.
