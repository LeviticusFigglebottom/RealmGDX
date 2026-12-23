# Result 1223_141409_weapons-slopes6 (final, 15:12 UTC, by GT8)
- branch: claude/prod-slopes-keep@f81463df; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_another_ground | 1 | 365 | 0 | 1 |
| test_every_place_stands | 0 | 1477 | 0 | 1 |
| test_every_place_stands_b | 0 | 1600 | 0 | 1 |
| test_every_place_stands_c | 124 | 1800 | 0 | 0 |
| test_n_water_e2e | 1 | 370 | 0 | 2 |
| test_out_of_the_water | 4 | 1121 | 0 | 1 |
| test_valley_ground | 1 | 168 | 0 | 0 |
| test_valley_mounts | 1 | 327 | 0 | 2 |

**test_another_ground** (rc=1, 365 s)
```
FAIL and the same when it is opened inside another journey: 317 differ
SUMMARY 1 FAILED
(tail)
     /ValleySellswords~1/SellswordCamp~1/Tent~1/Solid~1/CollisionShape3D~33:here  <null>, by itself (21.92311, 3.375, 31.08378)
     /ValleySellswords~1/SellswordCamp~1/Tent~1/Solid~1/CollisionShape3D~34:here  <null>, by itself (22.14318, 3.4375, 31.34786)
     /ValleySellswords~1/SellswordCamp~1/Tent~1/Solid~1/CollisionShape3D~35:here  <null>, by itself (22.09516, 3.4375, 31.38787)
     /ValleySellswords~1/SellswordCamp~1/Tent~1/Solid~1/CollisionShape3D~36:here  <null>, by itself (24.12375, 2.9375, 31.03977)
ok   planted: the stable where the other ground had it is found
SUMMARY 1 FAILED
WARNING: 610 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_every_place_stands** (rc=0, 1477 s)
```
SUMMARY PASS
```

**test_every_place_stands_b** (rc=0, 1600 s)
```
SUMMARY PASS
```

**test_every_place_stands_c** (rc=124, 1800 s)
```
FAIL home land 987654321 of ground 2: no finder gives up ["ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway"]
(tail)
ok   home land 987654321 of ground 2: each on the ground, none floats []
ok   home land 987654321 of ground 2: the ferry's landing at (-56.67, -1.0, 27.99), by the jetty and the water
ok   home land 2000000011 of ground 2: the travel places and the lord's stand on it within 5 s
ok   home land 2000000011 of ground 2: no finder gives up []
ok   home land 2000000011 of ground 2: 21 things of the lists stand, 4 plots and the stable []
ok   home land 2000000011 of ground 2: each on the ground, none floats []
ok   home land 2000000011 of ground 2: the ferry's landing at (-56.67, -1.0, 27.99), by the jetty and the water
ok   home land 1 of ground 1: the travel places and the lord's stand on it within 5 s
```

**test_n_water_e2e** (rc=1, 370 s)
```
  [FAIL] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- {  }
  [FAIL] SADDLE :: its point is in him when it strikes -- inf m from his body
  [FAIL] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 100.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.088, "speed_mps": 1.95, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 38.7, "horse_stamina": 96.1 } lance=0.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.1, "horse_stamina": 96.2 } lance=0.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.251, "speed_mps": 1.95, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 44.7, "horse_stamina": 96.2 } lance=0.0
N_WATER_E2E_SUMMARY: passed=54 failed=6
```

**test_out_of_the_water** (rc=4, 1121 s)
```
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 1 places, 0 at most
  [FAIL] OW5 :: in plate at 5, 4 at most
  [FAIL] OW6 :: in plate at 1, 0 at most
  [FAIL] OW2 :: 54 places in plate, 1 hold him, the longest 60.0 s, 41 leaps
```

**test_valley_ground** (rc=1, 168 s)
```
  [FAIL] no 0.25 m stair drawn across a road bed (road_ledges=1)
VALLEY_GROUND_SUMMARY: passed=15 failed=1 total=16
(tail)
  [PASS] every chute has the upper river, two ledges and the pool (0 columns off)
  [PASS] two rock ribs split the falls (44 cells), each over half a metre proud of the sheet (0 low)
  [PASS] spray-wet rock round the falls (726 1 m samples)
-- (d) field determinism
field_digest=c2808792468e6465
  [PASS] a fresh build equals the first (cached or not) cell for cell (c2808792468e6465 / c2808792468e6465)
  [PASS] seed 2 gives a different field
VALLEY_GROUND_SUMMARY: passed=15 failed=1 total=16
```

**test_valley_mounts** (rc=1, 327 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 159.4 us, idle 4.2 us, live average 209.2 us
SUMMARY 111/112
(tail)
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
  [PASS] SAVE :: Continue: the horse byte-exact (owned, at large, position, stamina) — {"horses":[{"how":"bought","id":"bramble","pos_cm":[1174,225,5265],"stamina_x10":634,"state":"at_large","yaw_mrad":1234}],"schema_version":1} vs {"horses":[{"how":"bought","id":"bramble","pos_cm":[1174,225,5265],"
  [PASS] SAVE :: Continue: she stands where she was left, owned and at large — { "owned": true, "horse_id": "bramble", "name": "Bramble", "state": "at_large", "pos": (11.74, 2.25, 52.65), "stamina": 65.4 }
  [PASS] SAVE :: a quick save with her stabled loads back stabled —  { "owned": true, "horse_id": "bramble", "name": "Bramble", "state": "stabled", "pos": (18.79514, 2.25, 44.56967), "stamina": 67.0 }
  [PASS] ORPHANS :: no orphan nodes after both valleys are freed — orphans=0
SUMMARY 111/112
WARNING: 244 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_valley_ground: 1 of 16 red, "no 0.25 m stair drawn across a road bed (road_ledges=1)".** The base 5bd352fb is green (16 of 16, 1223_141505, run beside it on this box), so it comes from after the first batch.
The step:`    LEDGE west_bridge_mill at (-55.8, 5.5) 4->0` (road, x and z in metres, heights in 0.25 m steps).

**test_n_water_e2e: 54 green, 6 red, all SADDLE:** no lance is couched, and the blows from the saddle land as plain swings (lance=0.0). GT7 found the same six on 9f1d60db6 (batch 2; RES_1223_132446). With 5bd352fb green, as the lane says, the change lies between those two commits and is not the keeping of old ground.

**test_another_ground: 1 red,** "and the same when it is opened inside another journey: 317 differ" (the test prints the first of them): the sellswords' camp (`ValleySellswords/SellswordCamp`, with its tent and bodies) is not there at all when the journey is opened from within another one, and `FlagonDoor/FlagonLamp` has its light at (-23.0, 7.3, -17.0) where by itself it stands at 0, 0, 0. The other check, that the places are the same at every opening, is green.

**test_valley_mounts: 111 of 112.** The stable's rail is mended (STABLE green); left is PERF, ridden 159 us against 100, a clock on a loaded box: no verdict.

**test_out_of_the_water: 4 red.** OW2, the one a player feels: of 54 places in plate, one holds him for 60 s through 41 leaps. OW5 (in plate 5 places, 4 allowed), OW6 (a low ledge and no further: 1 place in cloth, 1 in plate, 0 allowed). On the base 5bd352fb none of these is red there; it has one of its own, OW4 (RES_1223_124307, by another runner). Places as the test names them:
```
     LOW LEDGE (-73.7, -163.2) to (-73.5, -162.5), 0 kg, dry after ten seconds but no further that way: at (-72.73, -1.17, -159.58), 0.43 over the water
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 1 places, 0 at most
     LOW LEDGE (-73.7, -163.2) to (-73.5, -162.5), 45 kg, dry after ten seconds but no further that way: at (-73.54, -1.14, -159.47), 0.46 over the water
  [FAIL] OW5 :: in plate at 5, 4 at most
  [FAIL] OW6 :: in plate at 1, 0 at most
     LOW LEDGE (-131.6, 240.6) to (-130.1, 240.6), 0 kg, dry after ten seconds but no further that way: at (-130.39, -1.24, 240.6), 0.36 over the water
  [FAIL] OW2 :: 54 places in plate, 1 hold him, the longest 60.0 s, 41 leaps
```

test_every_place_stands and _b: green.

**test_every_place_stands_c: red at one seed of the ones done:** home land 987654321 of ground 2: "ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway". It still runs.
It was cut at 1800 s with that one red; the same suite is asked again on dc2e9abb (1223_150748). test_out_of_the_water and test_another_ground run on dc2e9abb in 1223_150720.


