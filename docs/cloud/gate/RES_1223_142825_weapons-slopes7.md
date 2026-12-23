# Result 1223_142825_weapons-slopes7 (final)
- branch: claude/prod-slopes-keep @ f81463df; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 1 red; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_n_water_e2e | - | RED (exit 1) | 359 | 3.3 | 0 | 366 | f81463df |

test_n_water_e2e, the failing lines:
```
  [FAIL] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- {  }
  [FAIL] SADDLE :: its point is in him when it strikes -- inf m from his body
  [FAIL] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 100.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.088, "speed_mps": 1.95, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 38.7, "horse_stamina": 96.1 } lance=0.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.1, "horse_stamina": 96.2 } lance=0.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.251, "speed_mps": 1.95, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 44.7, "horse_stamina": 96.3 } lance=0.0
N_WATER_E2E_SUMMARY: passed=54 failed=6
```
