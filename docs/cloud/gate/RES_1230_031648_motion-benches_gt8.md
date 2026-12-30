# Result 1230_031648_motion-benches_gt8 (final, 30 December 03:59 UTC, by GT8)
- branch: claude/prod-motion-benches@7e6f5e05; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

Taken whole by GT8, 03:18 UTC.

**test_sit_by_key, SK5 red: the benches out in the town are offered but the key does not seat him.** The row whole:
```
FAIL SK5 benches in the town: ["from 1.1 and 0.55 m down: [\"-0.00 ValleyTerrainCollision\", \"-0.00 ValleyTerrainCollision\"]; he: sitting \'\', yielded false, floor true, holder \'\', about [{ \"id\": \"forge_bench\", \"x\": 19.285888671875, \"z\": 11.6326665878296, \"yaw\": -2.35, \"held\": false }] forge_bench NOT", "from 1.1 and 0.55 m down: [\"-0.00 ValleyTerrainCollision\", \"-0.00 ValleyTerrainCollision\"]; he: sitting \'\', yielded false, floor true, holder \'\', about [{ \"id\": \"market_bench_0\", \"x\": -10.1999998092651, \"z\": -23.6000003814697, \"yaw\": 1.5707963267949, \"held\": false }] market_bench_0 NOT", "from 1.1 and 0.55 m down: [\"-0.00 ValleyTerrainCollision\", \"-0.00 ValleyTerrainCollision\"]; he: sitting \'\', yielded false, floor true, holder \'\', about [{ \"id\": \"market_bench_1\", \"x\": -10.1999998092651, \"z\": -19.7999992370605, \"yaw\": 1.5707963267949, \"held\": false }] market_bench_1 NOT", "from 1.1 and 0.55 m down: [\"-0.00 ValleyTerrainCollision\", \"-0.00 ValleyTerrainCollision\"]; he: sitting \'\', yielded false, floor true, holder \'\', about [{ \"id\": \"market_bench_2\", \"x\": -7.0, \"z\": -17.3999996185303, \"yaw\": 3.14159265358979, \"held\": false }] market_bench_2 NOT"]
```

**test_sit_in_inns: 1 of 4.** In both village inns he gets up from some places jammed ("up false, jammed true": Belabrook place 1; Evebrook 3, 4, 5), one offers no sit prompt (Evebrook 6). SI2 in Belabrook is red with an empty list and three guests: by its words nothing is wrong there, the row may ask for more guests.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 112 | 0 | 0 |
| test_settled_line | PASS | 0 | 131 | 0 | 0 |
| test_sit_by_key | **FAIL** | 1 | 505 | 0 | 0 |
| test_sit_in_inns | **FAIL** | 1 | 244 | 0 | 0 |
| test_take_seat | PASS | 0 | 192 | 0 | 0 |
| test_take_seat_e2e | PASS | 0 | 184 | 0 | 1 |
| test_town_tables_live | PASS | 0 | 614 | 0 | 1 |
| test_ui_strings | PASS | 0 | 59 | 0 | 0 |

**test_every_script_loads** (rc=0, 112 s)
```
```

**test_settled_line** (rc=0, 131 s)
```
=== test_keys_come_back, flagon, alone 1 of 2: 15 passed, 0 failed ===
```

**test_sit_by_key** (rc=1, 505 s)
```
FAIL SK5 benches in the town: ["from 1.1 and 0.55 m down: [\"-0.00 ValleyTerrainCollision\", \"-0.00 ValleyTerrainCollision\"]; he: sitting \'\', yielded false, floor true, holder \'\', about [{ \"id\": \"forge_bench\", \"x\": 19.285888671875, \"z\": 11.6326665878296, \"yaw\": -2.35, \"held\": false }] forge_bench NOT", "from 1.1 and 0.55 m down: [\"-0.00 ValleyTerrainCollision\", \"-0.00 ValleyTerrainCollision\"]; he: sitting \'\', yielded false, floor true, holder \'\', about [{ \"id\": \"market_bench_0\", \"x\": -10.1999998092651, \"z\": -23.6000003814697, \"yaw\": 1.5707963267949, \"held\": false }] market_bench_0 NOT", "from 1.1 and 0.55 m down: [\"-0.00 ValleyTerrainCollision\", \"-0.00 ValleyTerrainCollision\"]; he: sitting \'\', yielded false, floor true, holder \'\', about [{ \"id\": \"market_bench_1\", \"x\": -10.1999998092651, \"z\": -19.7999992370605, \"yaw\": 1.5707963267949
SIT BY KEY: 1 FAILED
(tail)
      up from the ground: ''
FAIL SK5 benches in the town: ["from 1.1 and 0.55 m down: [\"-0.00 ValleyTerrainCollision\", \"-0.00 ValleyTerrainCollision\"]; he: sitting \'\', yielded false, floor true, holder \'\', about [{ \"id\": \"forge_bench\", \"x\": 19.285888671875, \"z\": 11.6326665878296, \"yaw\": -2.35, \"held\": false
ok   SK2 14 guests sit in the hall; offered in a lap: []
ok   SK2 half a minute among them on 'table_0': the nearest who stays somewhere is 1.25 m off
ok   SK6 planted: '', he sits 'sit_ground' on the floor
SIT BY KEY: 1 FAILED
```

**test_sit_in_inns** (rc=1, 244 s)
```
  [FAIL] SI1 :: Belabrook: sat at 2 of 4 places, no room beside 0 -- 1: on true, 0.00 off, up false, jammed true, '[@interact] Speak with Piers Mossworth   [@sit] Sit down'; 2: on false, 0.59 off, up true, jammed false, '[@interact] Ask Piers Mossworth for a bed   [@sit] Sit down'
  [FAIL] SI2 :: Belabrook: 3 guests sit, none is sat on; the nearest to him 1.54 m -- []
  [FAIL] SI1 :: Evebrook: sat at 3 of 8 places, no room beside 0 -- 3: on true, 0.00 off, up false, jammed true, '[@sit] Sit down'; 4: on true, 0.00 off, up false, jammed true, '[@sit] Sit down'; 5: on true, 0.00 off, up false, jammed true, '[@sit] Sit down'; 6: '' [{ "id": "inn:6", "x": -187.9375, "z": -618.0625, "yaw": 0.0, "held": false, "h": 0.375 }]; 7: on false, 0.92 off, up false, jammed true, '[@sit] Sit down'
N_EVENING_E2E_SUMMARY: passed=1 failed=3
(tail)
  [FAIL] SI2 :: Belabrook: 3 guests sit, none is sat on; the nearest to him 1.54 m -- []
ValleyWorld arrival: Actor1001 held at (-180.00, 34.10, -600.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-180.00, 34.10, -600.00) after 2.8 s
  [FAIL] SI1 :: Evebrook: sat at 3 of 8 places, no room beside 0 -- 3: on true, 0.00 off, up false, jammed true, '[@sit] Sit down'; 4: on true, 0.00 off, up false, jammed true, '[@sit] Sit down'; 5: on true, 0.00 off, up false, jammed true, '[@sit] Sit down'; 6: '' [{ "id": "inn:6", "x": -187.9375, 
  [PASS] SI2 :: Evebrook: 7 guests sit, none is sat on; the nearest to him 0.73 m -- []
N_EVENING_E2E_SUMMARY: passed=1 failed=3
```

**test_take_seat** (rc=0, 192 s)
```
```

**test_take_seat_e2e** (rc=0, 184 s)
```
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
N_WATER_E2E_SUMMARY: passed=10 failed=0
```

**test_town_tables_live** (rc=0, 614 s)
```
SUMMARY 5/5
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
```

**test_ui_strings** (rc=0, 59 s)
```
UI_STRINGS_TESTS: passed=172 failed=0 master_digest=40479e9c059beb9a50057036433ffd7f4441d553730d8ef156eb6c403066ff83
```
