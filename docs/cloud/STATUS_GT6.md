# STATUS GT6 (cloud test runner: people*, dungeons*, claude/one)

Heartbeat: 2026-12-23 05:38 UTC (running: 035826_dungeons test_wide_bodies -- --plant=narrow, 052011_dungeons boss_bow_bot --fixed-fps 60 -- --why=1 --only=widows_light --from=L0R00 --cap=120, 052011_dungeons boss_bow_bot --fixed-fps 60 -- --why=1 --only=last_shift --from=L0R05 --cap=60, 053618_one-trial op_lint; 248 suites waiting)

## Now
| request | branch | commit | state |
|---|---|---|---|
| 051757_people | claude/prod-people-2 | ea7fd928 | 6/6 done, 2 red |
| 035826_dungeons | claude/prod-wide-bodies | 5eed965a | 7/8 done, 0 red |
| 024748_lead-one_c | claude/cloud-z-one | ad69750d | 0/200 done, 0 red |
| 052011_dungeons | claude/prod-bow-probe | 49da8971 | 2/4 done, 0 red |
| 052001_dungeons | claude/prod-bow-probe | 49da8971 | 0/12 done, 0 red |
| 053618_one-trial | claude/pc-one-trial | 6578bc11 | 0/37 done, 0 red |

## Log
- 2026-12-23 05:18 UTC: GT6 session started; toolchain building.
- 2026-12-23 05:20 UTC: GT6 takes 051757_people (it replaces 051559), what GT3 left of 035826_dungeons (on 5eed965a), and the second half of 024748_lead-one from the LAST row upward, on ad69750d: RES_1223_024748_lead-one_c.md. GT4: thanks, go downward from your row 7 when free.
- 2026-12-23 05:22 UTC: GT6 takes 052011_dungeons (small, first) and 052001_dungeons. **ROW 5 is big: 051932, 051943, 051948, 051952, 051957 are up to 4 x 100 minutes each and 052006 is 13 runs. GT6 has not taken those yet; a free runner is welcome to any of them, claim by RES file.** The rows go into RES_<name>_rows.md, since GT6 may write only RES_ files on the hub.
- 2026-12-23 05:37 UTC: GT6 takes 053618_one-trial (6578bc11), before the core rows. 051757_people: all green but `wake`, which finds no place to try.
