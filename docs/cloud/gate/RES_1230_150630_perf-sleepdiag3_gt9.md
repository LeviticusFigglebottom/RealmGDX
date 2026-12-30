# Result 1230_150630_perf-sleepdiag3_gt9 (complete, by GT9)
- branch: claude/prod-perf-sleepdiag-3 @ 5345f03d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 15:08 UTC: test_sleep_diag.** What is not named here is free.

- **Run once (355 s; test_ai_round_three beside it for a part of the time). 17 lines hold SLEEPDIAG; all stand below, whole.** What differs in the long pairs, read letter by letter:
  - **"call", frame 10, and "card", frame 17, both at minute 2878980: one and the same change.** In `lives` the list `spare` goes from `["marta_quillfeather"]` to `["marta_quillfeather","edyth_barrow"]` (28993 to 29008 letters). It comes some frames AFTER the waking, on both ways, only not at the same frame.
  - **"card", frame 1: a resident is added** who is there already on the way of the call: `72057594037927957`, adult, merchant, key `kin_720575940379280...` (28270 to 28993 letters).
  - The people's sums are the same on both ways at the first two ticks, after frame 1 and frame 17 of the card (1589093461, 2525396239), and at the end (tick 2879640: 526870023). So by reading nothing is lost: the two ways do the same things some frames apart, and a sum taken in between differs.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_sleep_diag | 5345f03d | **FAIL** rc=1 | 355 | 4.7 | 0 |

**test_sleep_diag** @ 5345f03d (rc=1, 355 s)
```
FAIL SLEEPDIAG wake call tick 2876100 people 4031403465
FAIL SLEEPDIAG wake call tick 2877540 people 2475217323
FAIL SLEEPDIAG wake call tick 2878980 people 1589093461
FAIL SLEEPDIAG   frame 10, 2878980 minute, 1589093461 -> 2525396239, len 28993 -> 29008, at 6593 of tables 9289:
FAIL SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.0,"garrison":76
FAIL SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather","edyth_barrow"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.
FAIL SLEEPDIAG wake call tick 2879640 people 526870023
FAIL SLEEPDIAG wake card tick 2876100 people 4031403465
FAIL SLEEPDIAG wake card tick 2877540 people 2475217323
FAIL SLEEPDIAG wake card tick 2878980 people 3108726225
FAIL SLEEPDIAG   frame 1, 2878980 minute, 3108726225 -> 1589093461, len 28270 -> 28993, at 3056 of tables 9274:
FAIL SLEEPDIAG      "scars":0,"soot":false}},"seat":"","skills":{"athletics":25.0,"blade":35.0,"heavy":20.0,"speech":5.0,"unarmed":15.0},"table":""},"72057594037927956":{"age_band":"adult","home":792633534417207300,"job":"guard","key":"night_watch","look":"","seat":"","table":""}},"handled":{},"meta":{"lives":{"babies":[],"base":{"baker":{"age_band":"adult","home":"cottage_s","key":"baker","name":"Goodwife Berta Lowe","sex":"f","speaker":"Goodwife Berta Lowe"},"children_0":{"
FAIL SLEEPDIAG      "scars":0,"soot":false}},"seat":"","skills":{"athletics":25.0,"blade":35.0,"heavy":20.0,"speech":5.0,"unarmed":15.0},"table":""},"72057594037927956":{"age_band":"adult","home":792633534417207300,"job":"guard","key":"night_watch","look":"","seat":"","table":""},"72057594037927957":{"age_band":"adult","home":792633534417207297,"job":"merchant","key":"kin_72057594037928001","look":"","seat":"","table":""}},"handled":{},"meta":{"lives":{"babies":[],"base":{"ba
FAIL SLEEPDIAG   frame 17, 2878980 minute, 1589093461 -> 2525396239, len 28993 -> 29008, at 6593 of tables 9289:
FAIL SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.0,"garrison":76
FAIL SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather","edyth_barrow"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.
FAIL SLEEPDIAG wake card tick 2879640 people 526870023
```

test_sleep_diag @ 5345f03d, lines asked for:
```
FAIL SLEEPDIAG wake call tick 2876100 people 4031403465
FAIL SLEEPDIAG wake call tick 2877540 people 2475217323
FAIL SLEEPDIAG wake call tick 2878980 people 1589093461
FAIL SLEEPDIAG   frame 10, 2878980 minute, 1589093461 -> 2525396239, len 28993 -> 29008, at 6593 of tables 9289:
FAIL SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.0,"garrison":76
FAIL SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather","edyth_barrow"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.
FAIL SLEEPDIAG wake call tick 2879640 people 526870023
FAIL SLEEPDIAG wake card tick 2876100 people 4031403465
FAIL SLEEPDIAG wake card tick 2877540 people 2475217323
FAIL SLEEPDIAG wake card tick 2878980 people 3108726225
FAIL SLEEPDIAG   frame 1, 2878980 minute, 3108726225 -> 1589093461, len 28270 -> 28993, at 3056 of tables 9274:
FAIL SLEEPDIAG      "scars":0,"soot":false}},"seat":"","skills":{"athletics":25.0,"blade":35.0,"heavy":20.0,"speech":5.0,"unarmed":15.0},"table":""},"72057594037927956":{"age_band":"adult","home":792633534417207300,"job":"guard","key":"night_watch","look":"","seat":"","table":""}},"handled":{},"meta":{"lives":{"babies":[],"base":{"baker":{"age_band":"adult","home":"cottage_s","key":"baker","name":"Goodwife Berta Lowe","sex":"f","speaker":"Goodwife Berta Lowe"},"children_0":{"
FAIL SLEEPDIAG      "scars":0,"soot":false}},"seat":"","skills":{"athletics":25.0,"blade":35.0,"heavy":20.0,"speech":5.0,"unarmed":15.0},"table":""},"72057594037927956":{"age_band":"adult","home":792633534417207300,"job":"guard","key":"night_watch","look":"","seat":"","table":""},"72057594037927957":{"age_band":"adult","home":792633534417207297,"job":"merchant","key":"kin_72057594037928001","look":"","seat":"","table":""}},"handled":{},"meta":{"lives":{"babies":[],"base":{"ba
FAIL SLEEPDIAG   frame 17, 2878980 minute, 1589093461 -> 2525396239, len 28993 -> 29008, at 6593 of tables 9289:
FAIL SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.0,"garrison":76
FAIL SLEEPDIAG      000,"town":869199999},"elders":{},"empty":{},"expect":[],"funerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather","edyth_barrow"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.
FAIL SLEEPDIAG wake card tick 2879640 people 526870023
```
