# Result 1222_104047_motionroads
- branch: claude/prod-motion-roads @ d9dfbfdff0dd46002396a6ec01013c1cc7962c67; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3 jobs + a niced measurement on 4 cores

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_road_life_model | PASS | 6 | |
| test_walk_round_live | PASS | 149 | CAMP struck fixed |
| test_creatures | **FAIL 892/893** | 67 | direct; BAKED shard_wraith: inherited from overhaul-integration ae62fb98 (fixed on prod-creatures-2) |
| test_m_warband_live | PASS 40/40 | 100 | direct |
| test_road_life_journey | **FAIL** RJ17, RJ18p | 378 | new since d4070c4a (23/23 there) |
| test_wayside_journey | PASS | 514 | |
| test_hamlet_resident_lod | PASS | 160 | |
| test_valley_life | PASS 17/17 (2 rows) | 240 | |
| test_walk_smooth | PASS | 522 | |
| data_tools | **FAIL 74/76** | 594 | mod_lint parity fixture stale |

```
test_road_life_journey  FAIL RJ17 threatened, the pedlar drop a little and flee; the road is the more dangerous for it  [danger 1.00]
                        FAIL RJ18p planted fault: a fleeing party cannot be made to talk
data_tools              mod_lint parity fixture --check: expected.json is stale: run python3 tools/mod_lint/tests/gen_expected.py
```
- road_life_journey: 23/23 at d4070c4a (RES_1222_092722_motionroads); between them came a2683a19 (merge of fix-prop-solids-2 = cc0a5df6 "Nobody is left behind by WalkRound; a foe is not shaken off by a tent") and d9dfbfdf. The pedlars no longer flee when threatened (RJ18p, its planted fault, depends on RJ17's flight).
- mod_lint: the same stale expected.json as claude/fix-prop-solids cc0a5df6 (new watch call-outs); regenerate there and merge.

- SCRIPT ERROR: 0; engine orphans: none reported
