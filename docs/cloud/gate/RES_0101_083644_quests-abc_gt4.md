# Result 0101_083644_quests-abc_gt4 (FINAL)
- branch: claude/prod-quests-p4; run on a3292b54, e871b9b6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

**test_free_goal on e871b9b6: 27 of 33, the six red rows are GL0, known and not yours:** who chooses the open world is taken for guided for his first 60 minutes (`ValleyHamlets.guided`, valley_hamlets.gd:344 to 349), so the villages' words and their point on the compass are silent. Mended in MQ's 6c2de967aa (green there, planted HO1), which is in claude/cloud-mq-p4c and not in e871b9b6, a3292b54da or cloud-z-p4.

**Proven: the build's sha a3292b54da with only `valley_hamlets.gd` of MQ's 6c2de967aa: the whole suite is green, 33 of 33** ("Halorholt, north-west of here: there's iron in the trees there, and it didn't grow. Ask on the board, or go and see."), and the compass has its point. So that one function can be taken by itself.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_free_goal | - | RED (exit 6) | 345 | 6.4 | 0 | 2 | e871b9b6 |
| test_compass_goal | - | PASS | 136 | 4.7 | 0 | - | e871b9b6 |
| test_valley_matters | - | PASS | 218 | 4.8 | 0 | - | e871b9b6 |
| test_free_goal (the build's sha a3292b54 with only valley_hamlets.gd of 6c2de967) | - | PASS | 384 | 6.4 | 0 | 2 | a3292b54 |

test_free_goal, the failing lines:
```
FAIL GL0 at (8.0, 12.0) the villages' own words stand  [["", "Find work in town: the notice board by the market cross, or ask at the Flagon."]]
FAIL GL0 and the compass is theirs  [[(-16.0, 0.0, -10.8125), (inf, inf, inf)]]
FAIL GL0 at (-48.0, -348.0) the villages' own words stand  [["", "Quenuven lies north of here. Ask there for work."]]
FAIL GL0 and the compass is theirs  [[(-80.0, 21.76198, -580.0), (inf, inf, inf)]]
FAIL GL0 at (-80.0, -580.0) the villages' own words stand  [["", "Quenuven has work for willing hands, at The Lantern and Rope: Ask for an odd job (an hour\'s carrying)."]]
FAIL GL0 and the compass is theirs  [[(-79.63432, 23.75, -592.4124), (inf, inf, inf)]]
```
