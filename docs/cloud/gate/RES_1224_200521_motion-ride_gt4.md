# Result 1224_200521_motion-ride_gt4 (final)
- branch: claude/prod-motion-ride; run on 59508262, 8945d9a0, da4f449c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 4 not green; SCRIPT ERROR 0

**test_creatures: not this branch. `shard_wraith` is stale on claude/pc-country-ground da4f449c too, the same row alone (894 of 895): it wants `tools/creatures/bake_creatures.gd` once, by whoever changed its data.**

**test_n_water_e2e: 53 of 60; six of the seven reds are the branch's.** On claude/pc-country-ground 8945d9a0 (147930b4b, this branch's parent, is in it) it is 59 of 60: only the arming sword's steel is red there too (0.36 m from his body; 0.42 here).
- The couched lance does not come: in the charge she peaks at 12.2 m/s, but the blow is a plain swing at 0.0 m/s that strikes nobody, its point 2.75 m from him.
- Riding by, the three strikes hit, but at 1.7 to 1.95 m/s, hardly a walk; the row wants more.
By the code (not tried): the new gaits of data/ai/mounts.json and the shortened wind-up (`fsm.haste` in saddle_fight.gd) are what changed on this way.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_creatures | - | RED (exit 1) | 51 | 0.3 | 0 | - | 59508262 |
| test_every_script_loads | - | PASS | 142 | 2.5 | 0 | - | 59508262 |
| creatures_on_pc-country-ground | - | RED (exit 1) | 97 | 2.4 | 0 | - | da4f449c |
| test_we_horse_e2e | - | PASS | 231 | 3.7 | 0 | 300 | 59508262 |
| test_n_water_e2e | - | RED (exit 1) | 352 | 4.0 | 0 | 900 | 59508262 |
| n_water_e2e_on_8945d9a0 | - | RED (exit 1) | 354 | 3.8 | 0 | 900 | 8945d9a0 |

test_creatures, the failing lines:
```
  [FAIL] BAKED :: every creature is baked from its present data - 127 baked, stale ["shard_wraith"] (run tools/creatures/bake_creatures.gd)
SUMMARY 894/895
```

creatures_on_pc-country-ground, the failing lines:
```
  [FAIL] BAKED :: every creature is baked from its present data - 127 baked, stale ["shard_wraith"] (run tools/creatures/bake_creatures.gd)
SUMMARY 894/895
```

test_n_water_e2e, the failing lines:
```
  [FAIL] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.0, "speed_mps": 0.0, "weapon_id": "wpn.polearm.spear", "hit": false, "target_id": "", "damage": 0.0, "horse_stamina": 97.6 }
  [FAIL] SADDLE :: its point is in him when it strikes -- 2.75 m from his body
  [FAIL] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 100.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.088, "speed_mps": 1.95, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 33.9, "horse_stamina": 96.2 } lance=0.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 36.3, "horse_stamina": 96.2 } lance=0.0
  [FAIL] SADDLE :: and the steel is in him -- 0.42 m from his body
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.251, "speed_mps": 1.95, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.5, "horse_stamina": 96.2 } lance=0.0
N_WATER_E2E_SUMMARY: passed=53 failed=7
```

n_water_e2e_on_8945d9a0, the failing lines:
```
  [FAIL] SADDLE :: and the steel is in him -- 0.36 m from his body
N_WATER_E2E_SUMMARY: passed=59 failed=1
```
