# Result 1230_145732_perf-sleepdiag2_gt13 (finished, 15:37 UTC, by GT13)
- branch: claude/prod-perf-sleepdiag-2 @ bef6eeb867; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 14:58 UTC: test_sleep_diag, test_sleep_diag run 2.** What is not named here is free.
- **2 pass, 0 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0

**Run 1, all 14 lines with SLEEPDIAG, whole:**
```
SLEEPDIAG wake call tick 2876100 people 4031403465
SLEEPDIAG wake call tick 2877540 people 2475217323
SLEEPDIAG wake call tick 2878980 people 1589093461
SLEEPDIAG   frame 19, 2878980 minute, 1589093461 -> 2525396239, len 28993 -> 29008, at 6593 of tables 9289:
SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.0,"garrison":76
SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather","edyth_barrow"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.
SLEEPDIAG wake call tick 2879640 people 526870023
SLEEPDIAG wake card tick 2876100 people 4031403465
SLEEPDIAG wake card tick 2877540 people 2475217323
SLEEPDIAG wake card tick 2878980 people 1589093461
SLEEPDIAG   frame 11, 2878980 minute, 1589093461 -> 2525396239, len 28993 -> 29008, at 6593 of tables 9289:
SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.0,"garrison":76
SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather","edyth_barrow"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.
SLEEPDIAG wake card tick 2879640 people 526870023
```

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_sleep_diag | bef6eeb867 | PASS | 335 | 4.6 | 1 | 0 |
| test_sleep_diag run 2 | bef6eeb867 | PASS | 307 | 4.6 | 1 | 0 |
