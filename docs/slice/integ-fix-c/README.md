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

## Status

Diagnosis pushed first; fix, first-bad-commit search and gate numbers follow below.
