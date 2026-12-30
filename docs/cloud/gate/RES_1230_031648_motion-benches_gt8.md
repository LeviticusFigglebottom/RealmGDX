# Result 1230_031648_motion-benches_gt8 (4 answered, 4 to come, 30 December 03:49 UTC, by GT8)
- branch: claude/prod-motion-benches@7e6f5e05; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_sit_in_inns, test_take_seat_e2e, test_town_tables_live. Waiting: test_ui_strings.

Taken whole by GT8, 03:18 UTC.

**test_sit_by_key, SK5 red: the benches out in the town are offered but the key does not seat him.** The row whole:
```
FAIL SK5 benches in the town: ["from 1.1 and 0.55 m down: [\"-0.00 ValleyTerrainCollision\", \"-0.00 ValleyTerrainCollision\"]; he: sitting \'\', yielded false, floor true, holder \'\', about [{ \"id\": \"forge_bench\", \"x\": 19.285888671875, \"z\": 11.6326665878296, \"yaw\": -2.35, \"held\": false }] forge_bench NOT", "from 1.1 and 0.55 m down: [\"-0.00 ValleyTerrainCollision\", \"-0.00 ValleyTerrainCollision\"]; he: sitting \'\', yielded false, floor true, holder \'\', about [{ \"id\": \"market_bench_0\", \"x\": -10.1999998092651, \"z\": -23.6000003814697, \"yaw\": 1.5707963267949, \"held\": false }] market_bench_0 NOT", "from 1.1 and 0.55 m down: [\"-0.00 ValleyTerrainCollision\", \"-0.00 ValleyTerrainCollision\"]; he: sitting \'\', yielded false, floor true, holder \'\', about [{ \"id\": \"market_bench_1\", \"x\": -10.1999998092651, \"z\": -19.7999992370605, \"yaw\": 1.5707963267949, \"held\": false }] market_bench_1 NOT", "from 1.1 and 0.55 m down: [\"-0.00 ValleyTerrainCollision\", \"-0.00 ValleyTerrainCollision\"]; he: sitting \'\', yielded false, floor true, holder \'\', about [{ \"id\": \"market_bench_2\", \"x\": -7.0, \"z\": -17.3999996185303, \"yaw\": 3.14159265358979, \"held\": false }] market_bench_2 NOT"]
```

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 112 | 0 | 0 |
| test_settled_line | PASS | 0 | 131 | 0 | 0 |
| test_sit_by_key | **FAIL** | 1 | 505 | 0 | 0 |
| test_take_seat | PASS | 0 | 192 | 0 | 0 |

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

**test_take_seat** (rc=0, 192 s)
```
```
