# Result 0101_115630_worldgen-d1-p4_gt4 (FINAL)
- branch: claude/prod-worldgen-five-try48-p4; run on 37c18128; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**37c18128: every script loads, and the four worlds (dark_age:3, shattered_provinces:4, free_cities:2, old_empire:3) have no fault in any row, TW1 to TW21.** The gap of 14.9 m at Zanodor and the 15.5 m at Ashebrook are gone.
One row is red, a case made by hand (a 4 m road at thirty degrees through a straight wall): **P24, a road through the wall at a slant** (12.0 m, then 8.8). No town of these four shows it.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 208 | 3.6 | 0 | - | 37c18128 |
| test_towns_whole, four worlds | only=dark_age:3,shattered_provinces:4,free_cities:2,old_empire:3 | RED (exit 1) | 421 | 3.8 | 0 | - | 37c18128 |

test_towns_whole, four worlds, the failing lines:
```
FAIL P24 a road through the wall at a slant: the wall goes on beside it until it stands square across (12.0 m, then 8.8)  [[{ "gate": false, "pos": (-10.0, 0.0), "dir": (0.0, 1.0), "sx": 1.0 }, { "gate": false, "pos": (-4.267949, 1.0), "dir": (-0.5, 0.866025), "sx": 0.5 }, { "gate": false, "pos": (10.0, 0.0), "dir": (0.0, 1.0), "sx": 1.0 }, { "gate": false, "pos": (0.0, 80.0), "dir": (0.0, -1.0), "sx": 1.0 }]]
```

test_towns_whole, four worlds, the lines asked for:
```
     dark_age:3 city Zanodor: harbour, 197 houses, 15 quarters, 5 gates, 0 faults
       its wall met { "cut_road": 3, "wall_road": 1 }
     dark_age:3 town Yrestead: mill, 67 houses, 5 quarters, 2 gates, 0 faults
     shattered_provinces:4 town Bramarmund: crossroads, 60 houses, 6 quarters, 3 gates, 0 faults
     shattered_provinces:4 city Ashebrook: harbour, 163 houses, 13 quarters, 4 gates, 0 faults
       its wall met { "cut_road": 2, "wall_road": 1 }
     free_cities:2 city Halilmere: shrine, 276 houses, 14 quarters, 5 gates, 0 faults
     free_cities:2 town Caelenmere: mine, 88 houses, 6 quarters, 3 gates, 0 faults
     old_empire:3 town Ulobrook: mill, 59 houses, 5 quarters, 0 gates, 0 faults
     old_empire:3 city Ulormund: shrine, 192 houses, 14 quarters, 4 gates, 0 faults
PASS TW1 nothing askew, open or loose: 0 faults
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
PASS TW5 nobody looks out of the town from the market: 0 faults
PASS TW6 no suburb in a row: 0 faults
PASS TW8 yards whole, quays with crane and jetty: 0 faults
PASS TW9 somebody makes whatever stands there: 0 faults
PASS TW10 no hole in a yard: 0 faults
PASS TW11 no scraps of the old wall: 0 faults
PASS TW12 no pool by a house, quays paved to the bank: 0 faults
PASS TW13 one gate before a fork: 0 faults
PASS TW14 a town's ground is told as drained: 0 faults
PASS TW15 the gardens are dug in beds: 0 faults
PASS TW16 a quay slopes to its bank without a stair: 0 faults
PASS TW17 a castle stands over its town, and a horse walks up to it: 0 faults
PASS TW18 who comes by the road sees the town over the grass: 0 faults
PASS TW19 the old wall has no hole but where a street goes through: 0 faults
PASS TW20 the watch has its yard: 0 faults
PASS TW21 no two places of one name with the hand-written ones: 0 faults
FAIL P24 a road through the wall at a slant: the wall goes on beside it until it stands square across (12.0 m, then 8.8)  [[{ "gate": false, "pos": (-10.0, 0.0), "dir": (0.0, 1.0), "sx": 1.0 }, { "gate": false, "pos": (-4.267949, 1.0), "dir": (-0.5, 0.866025), "sx": 0.5 }, { "gate": false, "pos": (10.0, 0.0), "dir": (0.0, 1.0), "sx": 1.0 }, { "gate": false, "pos": (0.0, 80.0), "dir": (0.0, -1.0), "sx": 1.0 }]]
test_towns_whole: FAIL (1)
```
