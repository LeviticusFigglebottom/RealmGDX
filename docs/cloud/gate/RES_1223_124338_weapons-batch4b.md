# Result 1223_124338_weapons-batch4b (final)
- branch: claude/pc-one-batch4 @ cef96a0f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 5 pass, 5 red; SCRIPT ERROR 0

**test_db_boss_duels: only DD1, the known old red:** ["barrow_king/dodge:fell boss 32%", "house_founder/guard:fell boss 4%", "grey_lady/dodge:fell boss 6%", "grey_lady/guard:fell boss 11%"]
On 6578bc11 five fights were lost (1223_095739_netflask).

**test_n_water_e2e 54 of 60: the six SADDLE rows are not batch 4's.** GT5 has the same six red on 9f1d60db, batch 2 (RES_1223_114855_motionbase). The charge row says "run-up 0.0 m", so no lance is couched; riding by, the swing hits (38 to 45 damage) and only the last part of the rows (`lance`) is missing.

**test_valley_saddle 54 of 55, red in 3 of 3 runs:** `[FAIL] FIND :: up in the riding saddle the attack key is refused and he is told of the war saddle` (the text he was told is empty; the row does not say which of its four conditions failed). Green 3 of 3 on e47f8c91. **He never gets into the saddle** (a copy of the test that prints it): after the save is loaded he stands 1.30 m from the horse, presses the key four times, `is_mounted` stays false, so nothing is refused and nothing told. **The key goes to the stable's counter, not to her:** at that place `_own_interact_target` answers `{ "kind": "card", "distance_m": 0.94 }`, the prompt is "[@interact] Harrow's Stable", while she could be mounted (`can_mount` ok) from 1.30 m. The nearer of the two wins, so each press opens or closes the card. The test puts him 1.3 m to one side of her, and there the rail is nearer than she is. On e47f8c91, without the natural slopes, the same row is green 3 of 3; the lane of the slopes speaks of "the stable's rail by its road" in f81463df (claude/prod-slopes-keep), so it may be mended there. For a player: standing between the rail and his horse he gets the shop. Its lines "(on foot: ...)", no "(missed: ...)":
```
    (on foot: 1.22 m off, took 21.70 of 900; { "hit": true, "skill_reach_add_m": 0.12, "reach_m": 1.67, "arc_deg": 140.0, "lunge_m": 0.38876867294312, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "foot_man_87", "contact_gap_m": -0.08622048050165, "contact_clip_t": 0.28127777)
    (on foot: 1.19 m off, took 21.70 of 900; { "hit": true, "skill_reach_add_m": 0.12, "reach_m": 1.67, "arc_deg": 140.0, "lunge_m": 0.3888053894043, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "foot_man_4451", "contact_gap_m": -0.08804535120726, "contact_clip_t": 0.2812777)
    (on foot: 1.15 m off, took 26.50 of 900; { "hit": true, "skill_reach_add_m": 0.12, "reach_m": 1.67, "arc_deg": 140.0, "lunge_m": 0.38866424560547, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "foot_man_4713", "contact_gap_m": -0.08355019241571, "contact_clip_t": 0.281277)
```

**Six things are still not placed in Belorgard's valley on batch 4** ("no clear ground", every valley log of aaf29368 and cef96a0f; none on batch 1): ferry_landing, waystone_cathedral, waystone_wayfarer, waystone_physick, flagon_kitchen, wandering_minstrel. See RES_1223_113127_lead-batch3a.md: they went with the natural slopes.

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
| test_valley_saddle_2 | - | RED (exit 1) | 288 | 3.6 | 0 | 366 | cef96a0f |
| test_valley_saddle_3 | - | RED (exit 1) | 276 | 3.8 | 0 | 366 | cef96a0f |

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

test_valley_saddle_2, the failing lines:
```
  [FAIL] FIND :: up in the riding saddle the attack key is refused and he is told of the war saddle
VALLEY_SADDLE_SUMMARY: passed=54 failed=1
```

test_valley_saddle_3, the failing lines:
```
  [FAIL] FIND :: up in the riding saddle the attack key is refused and he is told of the war saddle
VALLEY_SADDLE_SUMMARY: passed=54 failed=1
```
