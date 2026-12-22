# Result 1222_230120_weapons-foes (part 1, 23:04 UTC: dbg_p6b; test_every_foe_hurts is running)
- branch: claude/wip-foe-hurts @ 3fcde7e3; Godot 4.8-beta5 Linux headless, own XDG_DATA_HOME
- **The merge that turned P6B-08 red is claude/prod-home-land bf8dbfa4 (f40ab503).** 2d56f5a5 before it is green, that branch alone and everything after it is red (table in RES_1222_225055_weapons-p6b.md). It changed the ground: Belorgard now always stands on `HOME_LAND` seed 1, no longer on the journey's seed, so the wolves of the test stand on other land.
- **P6B-08 is no foe who cannot be hurt.** The bolt never gets to the wolf: `DBG hit` is `Flora_2_3` (a plant's or rock's collider, `impact_material` stone) at (114.0, 9.38, 147.86), 0.14 m in front of the muzzle (114.0, 9.4, 148.0). The wolf stands 6 m away at z 142. The test teleports the hero to `wolf + (0, 0.2, 6)`, and on the new home land something solid stands right there. Repair in the test: pick a free place with a clear line; a player who stood behind a rock would see the same.

## dbg_p6b: the DBG lines
```
DBG shot (114.0, 9.4, 148.0) aim (114.0, 8.655855, 142.4122) wolf2 (114.0, 8.0, 142.0) him (114.0, 8.2, 148.0) fsm 0 quick false press -1 swing 0 ray { "origin": (114.0, 11.05521, 151.7556), "forward": (0.000001, -0.248727, -0.968574), "from_camera": true }
DBG hit { "position": (114.0, 9.381543, 147.8586), "normal": (0.075498, 0.0, 0.997146), "collider": Flora_2_3:<StaticBody3D#1393280688840>, "damage": 37.6, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0024833679199, "shooter_id": 1001, "element": "fire", "dir": (0.000003, -0.129689, -0.991555) } solve { "muzzle": (114.0, 9.4, 148.0), "velocity": (0.000092, -4.390545, -33.71532), "aim_point": (114.0, 8.655855, 142.4122), "aim_hit": true, "soft_locked": false, "on_body": true }
DBG rows { "id": "wolf_stalker", "display_name": "Deepwood Stalker", "kind": "wolf", "armor_type": "hide", "armor_dr": 0.05, "hp": 46.0, "max_hp": 46.0, "alive": true, "state": "howl", "pos": (114.0, 8.0, 142.0), "hits_taken": 0, "last_damage": 0.0, "spar_active": false, "height": 0.9, "target_slot": -1, "present": true }
  [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
PHASE6B_LIVE_COMBAT_SUMMARY: passed=9 failed=1 total=10
```
