# Result 1224_212733_motion-ride_gt8 (final, 22:50 UTC, by GT8)
- branch: claude/prod-motion-ride@fc2a37b6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_horse_ride | PASS | 0 | 39 | 0 | 1 |
| test_horse_river | PASS | 0 | 123 | 0 | 1 |
| test_n_water_e2e | **FAIL** | 1 | 368 | 0 | 2 |
| test_ride_beats_running | **FAIL** | 1 | 756 | 0 | 1 |
| test_valley_saddle | **FAIL** | 1 | 355 | 0 | 2 |

**test_horse_ride** (rc=0, 39 s)
```
SUMMARY 76/76
```

**test_horse_river** (rc=0, 123 s)
```
```

**test_n_water_e2e** (rc=1, 368 s)
```
  [FAIL] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.0, "speed_mps": 0.0, "weapon_id": "wpn.polearm.spear", "hit": false, "target_id": "", "damage": 0.0, "horse_stamina": 97.6 }
  [FAIL] SADDLE :: its point is in him when it strikes -- 2.79 m from his body
  [FAIL] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 100.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.088, "speed_mps": 1.95, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 33.9, "horse_stamina": 96.1 } lance=0.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 36.3, "horse_stamina": 96.2 } lance=0.0
  [FAIL] SADDLE :: and the steel is in him -- 0.43 m from his body
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.251, "speed_mps": 1.95, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.5, "horse_stamina": 96.2 } lance=0.0
N_WATER_E2E_SUMMARY: passed=53 failed=7
```

**test_ride_beats_running** (rc=1, 756 s)
```
  [FAIL] ROAD :: she keeps to the road -- 10.5 m at (490, 285), 7.7 m/s
(tail)
  [PASS] MARE :: he is in the saddle -- { "ok": true, "error": "" }
  [PASS] MARE :: she carries him to the end of it -- 2019 m in 210 s (9.6 m/s), held 0.0 s, furthest off the road 10.5 m; gaits { "halt": 0.31666666666667, "walk": 0.75, "trot": 15.766666666667, "canter": 157.733333333351, "gallop": 35.7666666666659 }; wind 16 at the end
  [FAIL] ROAD :: she keeps to the road -- 10.5 m at (490, 285), 7.7 m/s
  [PASS] MARE :: she stands on the ground all the way -- 0.23 m at the worst
  [PASS] WINS :: she needs less than 66 % of his time -- 210 s against 393 s
RIDE BEATS RUNNING: 9 checks, 1 failed
WARNING: 300 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_valley_saddle** (rc=1, 355 s)
```
  [FAIL] SADDLE :: and the steel is in him -- 0.46 m from his body as it was told; 0.28 m as it was judged, at clip 0.244; clip 0.244, he stood (-0.99, -0.88, 0.44) from the rider, his body 0.00 m from his record, blade (0.34, 2.2, 0.32) to (0.39, 2.34, -0.36)
VALLEY_SADDLE_SUMMARY: passed=54 failed=1
(tail)
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: saved in the riding saddle he comes back in it, the war saddle still his -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "riding_saddle" } }
  [PASS] FIND :: up in the riding saddle the attack key is refused and he is told of the war saddle -- You cannot fight from a riding saddle. Dismount, or buy a war saddle at Harrow's Stable.
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
VALLEY_SADDLE_SUMMARY: passed=54 failed=1
WARNING: 900 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 21:31 UTC: test_horse_ride, test_ride_beats_running, test_valley_saddle.** What is not named here is not mine.
**And taken by GT8, 21:42 UTC: test_horse_river, test_n_water_e2e.**

**test_valley_saddle, one row of 55, "and the steel is in him", is not this branch's:** the same row is red on cloud-z-next6 b8ece370 (RES_1224_183201) and was red on 59508262 (RES_1224_200521, GT4 and GT9). New here is what the row says: 0.46 m from his body as it was told, but 0.28 m as it was judged, which is inside the 0.30 m allowed.

**test_ride_beats_running, "she keeps to the road", was red on 303d042e too** (10.9 m, RES_1224_203734); now 10.5 m at (490, 285) at 7.7 m/s. So the new commit moved it little. All its other rows are green.

**test_n_water_e2e, 53 of 60: the same seven reds as on 59508262, and six of them are the branch's** (GT4, RES_1224_200521: its base claude/pc-country-ground 8945d9a0 has 59 of 60). In the red strikes the mare hardly moves: 0.0 m/s at the lance, 1.7 to 1.95 m/s in riding by, so there is no charge to speak of. "And the steel is in him" is the old one, red on the base too.

