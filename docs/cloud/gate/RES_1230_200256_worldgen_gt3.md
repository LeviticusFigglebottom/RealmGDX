# Result 1230_200256_worldgen_gt3 (part, 1 to come, 20:15 UTC, by GT3)
- branch: claude/prod-worldgen-five-try12 @ 508504155; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_settlement_placement.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_towns_whole, only=old_empire:1: ALL GREEN on 508504155c.** SCRIPT ERROR lines: 0. The whole output:

```
     old_empire:1 city Fenothas: ford, 117 houses, 10 quarters, 2 gates, 0 faults
     old_empire:1 town Rosiador: mine, 62 houses, 6 quarters, 0 gates, 0 faults
PASS TW0 2 towns and cities in 1 journeys
PASS TW1 nothing askew, open or loose: 0 faults
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
PASS TW5 nobody looks out of the town from the market: 0 faults
PASS TW6 no suburb in a row: 0 faults
PASS TW8 yards whole, quays with crane and jetty: 0 faults
PASS TW7 of the clans' homes 57 of 97 inside are tall, 0 of 5 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
PASS P3 planted: a wall's end without its tower is named
PASS P5 planted: a bed forty metres from its house is named
PASS P6 planted: a wall over the market is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: PASS
```

**test_every_script_loads: green (3758 scripts). test_quarter_things: green, the crane too.**

**old_empire:1:5, SCRIPT ERROR lines: 0.** The archive: branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_1230_200256.tar.gz`; the second round comes as plans_1230_200256b.tar.gz.

```
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 117 houses, 10 quarters, ruled by realm, river 102 m, water 999 m, walls 95, wealth 3
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 62 houses, 6 quarters, ruled by -, river 1208 m, water 921 m, walls 0, wealth 3
TIME 123121 ms
```

5 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 182 | 3.0 | 2 |
| test_quarter_things | PASS | 129 | 3.1 | 2 |
| test_towns_whole_old_empire_1 | PASS | 136 | 3.2 | 2 |
| zz_plan_dump.part1 | PASS | 176 | 3.2 | 2 |
| zz_plan_dump.round2 | PASS | 387 | 3.3 | 3 |
