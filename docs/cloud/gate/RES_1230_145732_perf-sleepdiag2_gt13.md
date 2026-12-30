# Result 1230_145732_perf-sleepdiag2_gt13 (finished, 15:37 UTC, by GT13)
- branch: claude/prod-perf-sleepdiag-2 @ bef6eeb867; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 14:58 UTC: test_sleep_diag, test_sleep_diag run 2.** What is not named here is free.
- **2 pass, 0 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0

**What the two runs say (the lines are whole below):** two things are written into the people's store late after the wake of tick 2878980.
- **In both runs, both ways of waking:** `lives.spare` goes from ["marta_quillfeather"] to ["marta_quillfeather", "edyth_barrow"] some frames late, and at another frame each time: 19 and 11 in run 1, 13 and 8 in run 2.
- **Only in run 2, waking by the card:** a person comes in one frame late: 72057594037927957, age_band adult, job merchant, key kin_72057594037928001. At the wake itself the sum is 3108726225 (28270 long), one frame later 1589093461 (28993), the sum all the other three wakes have at once.
- At the next wake, tick 2879640, all four are the same again: 526870023. So nothing is lost, it is only late; whoever compares in the first frames after a wake sees now one, now the other.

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
**Run 2, all 17 lines with SLEEPDIAG, whole:**
```
SLEEPDIAG wake call tick 2876100 people 4031403465
SLEEPDIAG wake call tick 2877540 people 2475217323
SLEEPDIAG wake call tick 2878980 people 1589093461
SLEEPDIAG   frame 13, 2878980 minute, 1589093461 -> 2525396239, len 28993 -> 29008, at 6593 of tables 9289:
SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.0,"garrison":76
SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather","edyth_barrow"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.
SLEEPDIAG wake call tick 2879640 people 526870023
SLEEPDIAG wake card tick 2876100 people 4031403465
SLEEPDIAG wake card tick 2877540 people 2475217323
SLEEPDIAG wake card tick 2878980 people 3108726225
SLEEPDIAG   frame 1, 2878980 minute, 3108726225 -> 1589093461, len 28270 -> 28993, at 3056 of tables 9274:
SLEEPDIAG      "scars":0,"soot":false}},"seat":"","skills":{"athletics":25.0,"blade":35.0,"heavy":20.0,"speech":5.0,"unarmed":15.0},"table":""},"72057594037927956":{"age_band":"adult","home":792633534417207300,"job":"guard","key":"night_watch","look":"","seat":"","table":""}},"handled":{},"meta":{"lives":{"babies":[],"base":{"baker":{"age_band":"adult","home":"cottage_s","key":"baker","name":"Goodwife Berta Lowe","sex":"f","speaker":"Goodwife Berta Lowe"},"children_0":{"
SLEEPDIAG      "scars":0,"soot":false}},"seat":"","skills":{"athletics":25.0,"blade":35.0,"heavy":20.0,"speech":5.0,"unarmed":15.0},"table":""},"72057594037927956":{"age_band":"adult","home":792633534417207300,"job":"guard","key":"night_watch","look":"","seat":"","table":""},"72057594037927957":{"age_band":"adult","home":792633534417207297,"job":"merchant","key":"kin_72057594037928001","look":"","seat":"","table":""}},"handled":{},"meta":{"lives":{"babies":[],"base":{"ba
SLEEPDIAG   frame 8, 2878980 minute, 1589093461 -> 2525396239, len 28993 -> 29008, at 6593 of tables 9289:
SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.0,"garrison":76
SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather","edyth_barrow"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.
SLEEPDIAG wake card tick 2879640 people 526870023
```

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_sleep_diag | bef6eeb867 | PASS | 335 | 4.6 | 1 | 0 |
| test_sleep_diag run 2 | bef6eeb867 | PASS | 307 | 4.6 | 1 | 0 |
