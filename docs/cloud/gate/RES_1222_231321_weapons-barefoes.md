# Result 1222_231321_weapons-barefoes (part, 23:18 UTC)
- branch: claude/fix-bare-foes @ d2b392cd, its parent 1c3be55e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

- `test_ws8b_projectiles` does not exist; the nearest, `test_ws8b_ranged_spells`, was run.

every_foe_REPAIRED, every line from "foes:" on:
```
foes: ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman", "wolf_alpha", "wolf_stalker", "wolf_runner", "stag_hart", "stag_buck", "stag_yearling"]
    bandit_skirmisher bolt try 1: hp 85.0 -> 58.8, state chase, he (-41.81471, 20.5, 166.3778), me (-42.0, 20.5002, 169.0), met { "position": (-41.93444, 21.36693, 164.354), "normal": (0.182096, 0.0, 0.983281), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1012890866774>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0180244445801, "shooter_id": 1001, "element": "fire", "dir": (0.040638, -0.114981, -0.992536) }
    bandit_cleaver bolt try 1: hp 130.0 -> 105.9, state chase, he (-34.96667, 20.5, 173.9927), me (-34.19786, 20.7502, 176.8034), met { "position": (-34.42113, 21.42463, 173.1703), "normal": (0.562994, 0.0, 0.826461), "collider": HitBody_bandit_cleaver:<StaticBody3D#1015407449301>, "damage": 29.2, "armor_pierce": 0.3, "impact_material": "metal", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.025203704834, "shooter_id": 1001, "element": "fire", "dir": (-0.016156, -0.211734, -0.977194) }
```

every_foe_PARENT, every line from "foes:" on:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
```

measure_flora_shots:
```
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_projectile_aim | PASS | 4 | 0.3 |  |
| test_ws8b_ranged_spells | PASS | 24 | 0.7 |  |

To come: every_foe_PARENT, every_foe_REPAIRED, measure_flora_shots, test_overhaul_p6b_live_combat, test_yard_lessons_near
