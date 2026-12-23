# Result 1223_124338_weapons-batch4b (final)
- branch: claude/pc-one-batch4 @ cef96a0f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 5 pass, 3 red; SCRIPT ERROR 0

**test_db_boss_duels: only DD1, the known old red:** ["barrow_king/dodge:fell boss 32%", "house_founder/guard:fell boss 4%", "grey_lady/dodge:fell boss 6%", "grey_lady/guard:fell boss 11%"]
On 6578bc11 five fights were lost (1223_095739_netflask).

**test_n_water_e2e 54 of 60: the six SADDLE rows are not batch 4's.** GT5 has the same six red on 9f1d60db, batch 2 (RES_1223_114855_motionbase). The charge row says "run-up 0.0 m", so no lance is couched; riding by, the swing hits (38 to 45 damage) and only the last part of the rows (`lance`) is missing.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_boss_duels | - | RED (exit 1) | 560 | 4.2 | 0 | - | cef96a0f |
| test_db_low_foes | - | PASS | 79 | 2.0 | 0 | - | cef96a0f |
| test_db_low_foes_2 | - | PASS | 75 | 2.0 | 0 | - | cef96a0f |
| test_db_bosses_e2e | - | PASS | 229 | 4.7 | 0 | 122 | cef96a0f |
| test_saddle_fight | --fixed-fps 60 | PASS | 32 | 0.3 | 0 | - | cef96a0f |
| test_n_water_e2e | - | RED (exit 1) | 322 | 3.6 | 0 | 366 | cef96a0f |
| test_strike_window | --fixed-fps 60 | PASS | 305 | 3.0 | 0 | 122 | cef96a0f |
| test_valley_saddle | - | RED (exit 1) | 259 | 3.5 | 0 | 366 | cef96a0f |

test_db_boss_duels, the failing lines:
```
  [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/dodge:fell boss 32%", "house_founder/guard:fell boss 4%", "grey_lady/dodge:fell boss 6%", "grey_lady/guard:fell boss 11%"]
SUMMARY: 5/6 PASS, 1 FAIL
```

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

test_valley_saddle, the failing lines:
```
  [FAIL] FIND :: up in the riding saddle the attack key is refused and he is told of the war saddle
VALLEY_SADDLE_SUMMARY: passed=54 failed=1
```
