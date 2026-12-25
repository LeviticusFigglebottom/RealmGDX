# Result 1225_002850_motion-water_gt4 (final)
- branch: claude/prod-motion-water; run on ed302068; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 6 pass, 2 not green; SCRIPT ERROR 0

**test_n_water_e2e, 57 of 65: all eight reds are this branch's.** On the country (d7bfed25, on and off) and on the living waters f134390f only one row is red there, "the steel is in him", which is green here.
- **DROWN (2 rows, new with this branch):** held under for 25 s he is not beaten: 78.8 health left, so choking costs about 20 in that time or begins late. With nobody drowned Osric Wade has nobody to pull out, hence the second row. Either his breath has become longer (then the test's 25 s are too few) or the choking too mild.
- **SADDLE (6 rows): the couched lance is lost again,** with the numbers of motion-ride's 59508262 (a plain swing, 0.0 m/s, 2.82 m from him; riding by he strikes at under 2 m/s). GT5 had the suite wholly green on 67e29b01, and that commit is in this branch: so it went with one of the merges after it (pc-country-pt3 f389ba79 807587be, ladders e955d4b2, step ed302068). Not bisected.

**test_slip_out: nobody gets through (SO1, SO3 green); the red row is the plant.** SO2 wants men to come through at every kind of thing when the way is not asked for; at the slope none does any more, since the step itself now refuses ground too steep to stand on (d910abd4a, merged in ed302068). The plant needs the slope taken out, or that refusal switched off with it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_anim_events | - | PASS | 37 | 2.5 | 0 | - | ed302068 |
| test_n_water_e2e | - | RED (exit 1) | 304 | 4.0 | 0 | 4242 | ed302068 |
| test_n_water_rules | - | PASS | 64 | 3.9 | 0 | 1414 | ed302068 |
| test_dodge_feet | - | PASS | 64 | 2.5 | 0 | - | ed302068 |
| test_at_ease | --fixed-fps 60 | PASS | 185 | 2.6 | 0 | - | ed302068 |
| test_slip_out | --fixed-fps 60 | RED (exit 1) | 262 | 2.5 | 0 | - | ed302068 |
| test_ride_pose | - | PASS | 39 | 2.5 | 0 | - | ed302068 |
| test_shoulder_closed | - | PASS | 402 | 2.7 | 0 | - | ed302068 |

test_n_water_e2e, the failing lines:
```
  [FAIL] DROWN :: held under past his breath the water beats him: down, not dead -- after 25.0 s, hp 78.8
  [FAIL] DROWN :: Osric Wade had him out: he wakes by the post, three hours on, for the price it says --  | 0 of 524, 45 min, (-66.96191, -0.881498, 41.61753)
  [FAIL] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.0, "speed_mps": 0.0, "weapon_id": "wpn.polearm.spear", "hit": false, "target_id": "", "damage": 0.0, "horse_stamina": 97.6 }
  [FAIL] SADDLE :: its point is in him when it strikes -- 2.82 m from his body
  [FAIL] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 100.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.088, "speed_mps": 1.95, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 33.9, "horse_stamina": 96.2 } lance=0.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 36.3, "horse_stamina": 96.2 } lance=0.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.249, "speed_mps": 1.92, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.4, "horse_stamina": 96.2 } lance=0.0
N_WATER_E2E_SUMMARY: passed=57 failed=8
```

test_slip_out, the failing lines:
```
FAIL SO2 planted: with the way not asked for 19 are through, some at every kind of thing; not at: ["slope"]
```
