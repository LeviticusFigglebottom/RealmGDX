# Result 1223_141409_weapons-slopes6 (part, 7 to come, 14:25 UTC, by GT8)
- branch: claude/prod-slopes-keep@f81463df; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_valley_ground | 1 | 168 | 0 | 0 |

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

**test_valley_ground: 1 of 16 red, "no 0.25 m stair drawn across a road bed (road_ledges=1)".** The base 5bd352fb is green (16 of 16, 1223_141505, run beside it on this box), so it comes from after the first batch.
The step:`    LEDGE west_bridge_mill at (-55.8, 5.5) 4->0` (road, x and z in metres, heights in 0.25 m steps).


