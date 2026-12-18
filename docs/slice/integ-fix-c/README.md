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

**Second round, on integration `e5dcbf03`.** P4-06 failed again, 9/10 with `unranged=2`: first look round two
(`b84273c2`) added two MultiMeshes with no range, `VoxelOverworld/VoxelDressing/ValleyFires` (668 flame cubes, one
valley-wide set whose box is centred on the origin) and `VoxelOverworld/FallsRocks` (9 wet boulders at the falls).
Fix in `game/world/grammar/voxel_overworld.gd` (the valley landscape, PC-owned; two lines, see "Ready to merge"):
`ValleyFires` gets `FIRES_RANGE_M` = 400 m (past the 512 m basin's far corner, ~362 m from the origin, so no flame
drops anywhere in the valley; the set goes only from the barrow, 1.4 km off), `FallsRocks` gets 170 m, the range of
the falls mist beside it. After: **10/10**, `unranged=0`.

**Third round, on integration `0df08346`.** After merging it, P4-06 failed again, 9/10 with `unranged=1`; an
uncommitted printing copy named it: `ValleySmallDungeon/DungeonBestiary/Occupants_giant_spider` (2 instances). The
creatures merge (`5c7e1292`) made the barrow spider a `CreatureCrowd` of the animal kit (`game/creatures/`, itself a
MultiMeshInstance3D), built in `DungeonBestiary._build_visuals` without a range. Fix at that call site (cloud code; the
PC-owned `creature_crowd.gd` is not touched): the crowd gets the same `draw_range` as the other occupant sets. After:
**10/10**, `unranged=0`, exit 0. The skeleton and goblin sets are still baked `OccupantBody` MultiMeshes and keep
their range from round one; `LairMatter` keeps its range too.

For the creatures lane (not acted on): every `CreatureCrowd` is made without a visibility range (valley herds, yard
animals, mules, rats, bats, beasts). P4-06 does not see them because it builds `ValleyWorld` alone and a crowd is
hidden until it draws an animal; each crowd keeps a tight `custom_aabb`, so it is culled cheaply anyway. If the
"every drawn MultiMesh has a range" rule is meant for them too, the place is `CreatureCrowd.make`.

## Item 3: c-verify F1, `test_combat_sys` "valley telegraphs = combat_enemies.json x 60"

**Already fixed on integration; nothing to do.** On the `187b7e51` merge `--only test_combat_sys` passes 1/1, the check
reading `ok valley telegraphs = combat_enemies.json x 60 (14 rows) []`. The fix is `5d9ec967` (P3 combat-feel, "CombatSys
telegraph rows follow combat_enemies.json": `data/combat/combat_systems.json` rows recomputed from the P3 wind-up tuning
that `0cb14bfc` had made), reached integration in `0e1e62cb`, so every head from `0e1e62cb` on is clean and `3dd7b6eb`
(older) still shows the failure. The source of truth was the one the test names (combat_enemies.json x 60), and the PC
lane chose it. The "known, not yours" note on `test_combat_sys` in COMMON.md can be dropped for heads >= `0e1e62cb`.

## Item 4: a camped cart answered the interact key on the village green

**The bug (real, in play).** `RoadTraffic.tick` (`game/ai/road_traffic.gd`) only places a group that is moving
(`g.moving = g.moving_rank < share`, the hour's moving share). A camped group is neither placed nor drawn, so its
`pos` stays where it last rolled, or `Vector3.ZERO` (the origin, on the village green) if it has camped since the
valley loaded. `ValleyCaravanParties.nearest` took every cart in the roster, so pressing interact within 6 m of the
origin, or of the spot where a now-camped cart stopped, opened "A Caravan on the Road" for a cart that is not there.
The card then holds the modal and blocks the next interacts.

**Fix.** `ValleyCaravanParties.nearest` (`game/scenes/valley/valley_caravan_parties.gd`) takes a cart only when the
roster says it is moving, or it is a raided cart's wreck. The first version (`c4360253`) skipped every cart that is
not moving, which also made a wreck by the verge unmeetable (`ValleyGroundedProps.fix_roster` sets the wreck's
`moving` false) and would have broken `test_grounded_props` "the caravan card opens at the wreck". So `fix_roster`
(`game/scenes/valley/valley_grounded_props.gd`) now also marks the entry `wreck: true`, and `nearest` lets that in.

**Checks (new, `test_ws7_economy` CARAV, core list).** A camped cart at the origin does not answer on the green; a
wreck by the verge (not moving, `wreck`) does; in the live valley no camped cart answers the key at the spot it was
left. The lead's session (`e570ec09`) made the wreck entry go through the live `ValleyGroundedProps.fix_roster`
and proved both halves: without the `nearest()` filter the camped-cart check fails (`nearest=105`, 56/57); without the
`fix_roster` marker the wreck check fails (`nearest=0`, 56/57); with both 57/57. The live-valley check is a
guard: at the boot time it runs no cart is camped (`camped carts=0`), so the fake-roster check is the one that proves
the fix. `test_grounded_props` (wreck card at the wreck) passes.

**Relation to cloud E's fix (`d7f8ebc2`, in integration from `2bfeb8f8`).** E's fix takes a cart or re-hosted prop
only when it is nearer than the nearest legacy kiosk; it only acts when legacy kiosks are on (the default game has
them off). The cart fix acts on which carts exist at all, kiosks on or off. They do not conflict and both are kept.
Rechecked on `0df08346`: E's `try_interact(pos, within_m)` is the only caller of `nearest()`, nothing in E's triage or
in later integration commits filters camped carts, and `RoadTraffic` still leaves a camped group's `pos` unplaced, so
the fix is still needed and nothing of it was dropped.

## Notes for cloud E / PC lead (not acted on here)

Dropped from this lane at 11:34 UTC; E's triage (`docs/cloud/triage/OLDER_SUITES.md`, merged in `2bfeb8f8`) covers
`test_live_play_fixes_b`, `test_followups`, `test_m2_fixes`, wave7 and wave8. Only what this lane saw that E's
record does not say:

- `test_live_play_fixes_b` ARCH counts `ValleyWorld.get_draw_call_estimate()`, which headless counts nodes (every
  MeshInstance3D surface and non-empty MultiMesh in the whole valley, dungeon included), not what a camera draws.
  It was already failing (dc=466) on `71177b49`, before the world track round two merged.
- wave7/wave8: see item 4 for the camped-cart part of the cause.

## Decisions

- Keep the cart fix (PC lead 11:37 UTC), narrowed so a wreck still answers; prove it with CARAV checks in
  `test_ws7_economy`, which is in the core list, rather than a new suite.
- Commit trailers from this session use the harness attribution (`Claude Opus 5.5`) the session was given; the
  lane rules' `Claude Fable 5.2` line was used on one merge commit (`749bbcfe`).

## Hand-over (fifth session, integration `0df08346`)

Branch `claude/cloud-c-integ-fix`, merged `origin/claude/overhaul-integration` `0df08346` in `d5e60a97` (clean
merge, no conflicts); P4-06 third round in `5277498c`. Against `0df08346` the branch changes 7 files: the README, two
tests, and four game scripts (below).

| Fix | Suite | Before | After |
|---|---|---|---|
| P6B-08 / P6B-09 (test aimed with a camera the controller never moved; banner tour started mid-fight) | `test_overhaul_p6b_live_combat` (full profile) | 8/10 (P6B-08, P6B-09) | 11/11 with the new live-aim gate P6B-08L, exit 0, on the `0df08346` merge |
| P4-06 unranged MultiMeshes (barrow occupants and lair matter; valley fires and falls rocks; barrow spider crowd) | `test_overhaul_p4_valley_world` (no CI table; run directly) | 9/10, `unranged=1` on the `0df08346` merge (`Occupants_giant_spider`); earlier rounds `unranged=4` and `unranged=2` | 10/10, `unranged=0`, exit 0 |
| Camped cart answering interact on the village green | `test_ws7_economy` CARAV (core list) | 56/57 with the `nearest()` filter taken out (`nearest=105`); 56/57 without the `fix_roster` wreck marker (lead, `e570ec09`) | 57/57 on the `0df08346` merge |

P6B-08L is the check that the test fix hides no aiming fault: with the controller placing the camera as in play, the
arrow (8 m) and bolt (6 m) are stepped onto the wolves' own hit bodies (`off=0.00deg`, no fallback `lodge_at`, no
FloraCollision on the lens or muzzle line).

**Shared / PC-owned files edited** (all function-scoped):
- `game/world/grammar/voxel_overworld.gd` (valley landscape, PC-owned): `_build_fires` (range `FIRES_RANGE_M` 400 m,
  new const) and `_build_falls_rocks` (170 m).
- `game/world/dungeons/dungeon_bestiary.gd` (WS8 cloud code): `_build_visuals` only.
- `game/scenes/valley/valley_caravan_parties.gd`: `nearest()` only. `game/scenes/valley/valley_grounded_props.gd`:
  `fix_roster()` one line (`wreck: true`).
- Tests: `game/scenes/valley/tests/test_overhaul_p6b_live_combat.gd`, `game/scenes/valley/tests/test_ws7_economy.gd`.
- Not edited: `living_valley.gd`, `game/creatures/`, `game/actors/`, `game/combat/`, the HUD.

**Frames owed:** none to the owner from this lane; the changes are a visibility range on sets that stay drawn within
the valley (fires 400 m from the basin's centre, falls rocks 170 m) and within the barrow, a test-only aim change and
an interact filter. A PC look at the falls from beyond 170 m (rocks should fade with the mist) would confirm round two.

**Shipped caches:** `shipped_cache_check.sh` not run: nothing here changes what the field, crafts or dungeon generate
(visibility ranges are node properties set after generation; no cached data or CONTENT_VERSION input changed).

### Gates on the `0df08346` merge

- `data_tools_ci.sh`: 55/55 passed.
- `overhaul_checks_ci.sh`: exit 0 (pytest 68 passed; rig_scale and road_vignettes PASS; gear_clearance, ground_confetti,
  perf_budget, ui_layout NEEDS_PC as everywhere on Linux).
- Core list: restarted at 19:20 UTC (the first run shared its log folder with another lane's run and its results
  could not be told apart; discarded).

## Hand-over (seventh session, integration `07954815`)

Branch `claude/cloud-c-integ-fix`; merged `abe8c832` (`9184171f`, clean) and then `07954815` (`d9b9cdf6`, clean).
All gates below ran on the `07954815` merge (`d9b9cdf6` plus this README), Linux headless, Godot 4.8-beta5, the
lane's own rebuilt Chronicle/voxel/figure libraries (toolchain rerun after the knob commit).

### Commits of this session

| Commit | What it fixes |
|---|---|
| `c730698a` | `start.place` knob, ONE commit: appended last in `data/config/schema.json` `knobs` (`start_place = 275`), enum `hub, hamlet_1..hamlet_4`, default `hub`, tier hidden, **scope `player`**; `knob_ids.h` (gen_knob_ids.py) and `docs/CONFIG_SCHEMA.md` (config_docs.py) regenerated; test_m6_integrated 275 -> 276 (dynamic knob 276th -> 277th). No Windows DLL. |
| `ee64fa8e` | Chronicle `why()` "kind 24": core cure in `chronicle/theme/theme.cpp`, check `m4_regressions [5]`. |
| `8d0b7476` | `static func region_on() -> bool` on ValleyWorld, test `test_valley_region_on`. |

**Why scope `player`.** As a world-scope knob (the default) `start.place` entered the Chronicle's KNOB chunk, and
**all six Chronicle goldens moved at year 0** (e.g. old_empire y0 `0xf7f3...968b` -> `0x96bb...1b85`). No sim system
reads where a journey starts, and in multiplayer it is each player's own choice, so it is `player` scope, like
`camera.default` and `combat.style`; the 6 goldens are then unchanged. GameSession passes player-scope overrides
through `config_overrides` as before, so `ValleyWorld.start_place()` reads it unchanged. The planner also accepts
`any` (`SettlementPlanner.start_record`); the enum does not offer it, as the INBOX spec says (add it later
append-only if wanted). Neither `claude/cloud-c-config` (`36ddb8bd`) nor `claude/cloud-c-region` (`982ed7e6`) has
`start.place` in its schema, so there is no duplicate.

**`why()` writes "kind 24": cause and cure.** `Chronicle::why` (chronicle_gd.cpp) prints `theme::describe` for every
event of the chain; `describe` had no case for four kinds the simulation emits, EK_FOUNDED (1), EK_ARMY_RAISED (24),
EK_ARMY_DISBANDED (25) and EK_OFFICE_GRANTED (28), so they fell to `default: "EVENT     kind %u"`. (26,
EK_CAPITAL_MOVED, already had a sentence.) An army raised is the cause of most war events, so "kind 24" turned up
in why chains. Cure in the core: sentences for those four and for the secret plot kinds 9, 10, 29 that a chain can
reach. Presentation only (no hash, save or digest reads describe): 6/6 goldens unchanged. New check
`m4_regressions [5]`: 40 years of old_empire, shattered_provinces, dark_age (29,439 events): before 492 unworded
(kinds 1, 28, 24, 25), after 0. `ChronicleFormat.UNWORDED_EVENTS` (GDScript) stays as the fallback for an older DLL.

**`region_on()`.** Wraps the switch `build_valley` already read (`REALM_REGION == "1"`), and `build_valley` now asks
it (same answer). `JourneyPlaces.region_on()` already forwards to it when it exists; the test checks both agree
for `1`, `0` and empty.

**Camped-cart fix vs the scenes merge.** The scenes lane's picker (`action_context_interact` candidates,
living_valley.gd ~2441) still takes caravans from `ValleyCaravanParties.nearest`, so a camped cart at the origin
would again be a candidate. Kept. Failing-then-passing on the `07954815` merge: with the `nearest()` filter taken
out `test_ws7_economy` 56/57 (`camped cart ... nearest=105`); with it 57/57.

### Gates on `d9b9cdf6` (integration `07954815` merged)

| Gate | Result |
|---|---|
| test_overhaul_p6b_live_combat | 11/11 (10 + P6B-08L, `off=0.00/0.01deg`, no fallback), exit 0 |
| test_overhaul_p4_valley_world | 10/10, P4-06 `unranged=0`, exit 0 |
| test_ws7_economy (cart CARAV) | 57/57 (56/57 without the filter) |
| test_bandit_captain_notice | 8/8, exit 0 |
| test_step0_core | 509/509 |
| test_m6_integrated (276 knobs) | PASSED=17996 FAILED=0 |
| test_valley_region_on (new) | 7/7 |
| test_valley_interact_pick, test_settlement_start, test_grounded_props | 10/10, PASS, 54/54 |
| Chronicle goldens (Linux CLI, `tests/goldens.sh`) | 6/6 OK |
| chronicle m4_regressions | ALL PASS (incl. [5]) |
| data_tools_ci.sh | 55/55 |
| overhaul_checks_ci.sh | exit 0, pytest 69 passed; rig_scale, road_vignettes PASS; 4 NEEDS_PC as everywhere |

Linux Chronicle library: rebuilt from this branch by `cloud_linux_toolchain.sh` (schema + theme change in it) and
used by the Godot suites above. Windows DLL: not built, not committed (the lead builds it from `c730698a`/`ee64fa8e`).

**Shared / PC-owned files edited this session:** `game/scenes/valley/valley_world.gd` (PC): new `region_on()` and the
one `want_region` line in `build_valley`. `data/config/schema.json`, `chronicle/src/knob_ids.h`,
`chronicle/theme/theme.cpp` (`describe` only), `docs/CONFIG_SCHEMA.md`, `game/scenes/menu/schema_config.gd`
(comment count), `game/scenes/menu/tests/test_m6_integrated.gd`, `chronicle/tests/m4_regressions.cpp`.

**Frames owed:** none (no visual change).

**Not done:** the INBOX 01:14 StringName determinism scan was not in this session's brief.

## Hand-over addendum (integration `eaaf71f4`)

- `7094e32e` merges `eaaf71f4`. One conflict, the header of `test_m6_integrated.gd`: kept both (43 client prefs,
  37 per player, from integration; 276 knobs from `start.place`). The assertions merged by themselves.
- `79fb4214`: on that merge P4-06 failed again, 9/10 with `unranged=2`, `DungeonBestiary/Occupants_skeleton_mailed`
  and `Occupants_skeleton_ragged` (the per-look skeleton crowds). They now get the barrow's `draw_range` in
  `_build_visuals`, the same fix as the spider crowd in round three: 10/10, `unranged=0`.
  `test_config_validator_and_calendar_hud` G01 still expected 40 prefs (34 per player) on integration; it now
  expects 43 (37), the same line `claude/cloud-c-config` has, so the two merge cleanly. 27/28 -> 28/28.
- Trial merge of `claude/cloud-c-config` `2288e7da` on top (scratch worktree, not pushed): two conflicts.
  `data/config/schema.json`, end of `knobs`: config adds `reach`/`reach_waits_on` to `rng.salt.plr` where
  `start.place` is appended. Fix: keep config's lines and then `start.place`, plus `"reach": "pending"` and a
  `reach_waits_on` (config gives every knob a `reach`). `test_m6_integrated.gd` at two widget-count checks: take
  config's `offered_keys()` form (a hidden knob is not offered). After that, `gen_knob_ids.py` leaves `knob_ids.h`
  as it is, `config_docs.py` gives the auto-merged `CONFIG_SCHEMA.md` again, and `data_tools_ci.sh` passes 57/57.

Gates on `79fb4214` (integration `eaaf71f4` merged, toolchain rerun): test_m6_integrated PASSED=18034 FAILED=0;
test_config_validator_and_calendar_hud 28/28; test_overhaul_p6b_live_combat 11/11; test_overhaul_p4_valley_world 10/10;
test_ws7_economy 57/57; test_bandit_captain_notice 8/8; test_step0_core 509/509; test_valley_region_on and
test_settlement_start PASS; Chronicle goldens 6/6 OK and m4_regressions ALL PASS (Linux); data_tools_ci.sh 55/55.
Further shared file edited: `game/world/dungeons/dungeon_bestiary.gd` (`_build_visuals`, one line).

## Hand-over addendum 2 (integration `6453f306`)

- `42091d2e` merges `6453f306`. The worldgen lane added the knob `world.generator` there, which keeps id 275 (ids
  are append-only, and it reached integration first); **`start.place` is now id 276**, 277 knobs. Resolved
  `schema.json` as world.generator then start.place; `knob_ids.h` and `CONFIG_SCHEMA.md` regenerated;
  test_m6_integrated 277 knobs and the dynamic knob 278th; `schema_config.gd` comment and `test_live_play_fixes_b`'s banned
  "N knobs" token follow. **The Windows DLL must be built from this head**, not from `c730698a` (id 275 there).
- Trial merge of `claude/cloud-c-config` `56ebff07` (it now includes `6453f306`) on top, not pushed: the same two
  conflicts and the same fix as above (`world.generator` gets config's `"reach": "chronicle"`, then `start.place` with
  `"reach": "pending"`; test_m6_integrated takes config's `offered_keys()` checks). After that `knob_ids.h` regenerates
  unchanged and data_tools_ci.sh passes 57/57.

Gates on `42091d2e` (toolchain rerun, Linux Chronicle rebuilt from it): test_m6_integrated PASSED=18034 FAILED=0;
test_config_validator_and_calendar_hud 28/28; test_overhaul_p6b_live_combat 11/11; test_overhaul_p4_valley_world 10/10;
test_ws7_economy 57/57; test_bandit_captain_notice 8/8; test_step0_core 509/509; test_valley_region_on and
test_settlement_start PASS; Chronicle goldens 6/6 OK (integration's new values, e.g. old_empire y50 `0x837ddf0e8b906382`);
m4_regressions ALL PASS (B5 unworded=0); data_tools_ci.sh 55/55; overhaul_checks_ci.sh exit 0 (pytest 69).
