# Result 1230_022305_perf-clock_gt11b (whole, 06:48 UTC, by GT11's second session)
- branch: claude/prod-perf-r29c @ 7c2fe4a9fa; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **6 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

taken but for five: test_we_sickness_journey, test_we_country_e2e, test_villains_journey, test_we_snow_seen and test_life_law_country are GT9's (RES_1230_022305_perf-clock_gt9.md).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_story_fight_fall | 7c2fe4a9fa | pass | 33 | 3.1 | 0 | 0 | 2 |
| test_weather_carry | 7c2fe4a9fa | pass | 33 | 3.1 | 0 | 0 | 2 |
| test_every_script_loads | 7c2fe4a9fa | pass | 112 | 3.2 | 0 | 0 | 2 |
| test_dg_alive_walls_e2e | 7c2fe4a9fa | pass | 143 | 5.2 | 0 | 2 | 1 |
| test_play_clock | 7c2fe4a9fa | pass | 40 | 3.2 | 0 | 0 | 1 |
| test_pleas_chronicle | 7c2fe4a9fa | RED | 260 | 4.6 | 0 | 1 | 2 |
| test_pleas_live | 7c2fe4a9fa | pass | 216 | 4.7 | 0 | 0 | 2 |
| test_pleas_play | 7c2fe4a9fa | RED | 176 | 4.5 | 0 | 0 | 1 |
| test_pleas_play (run 2, beside 1) | 7c2fe4a9fa | RED | 160 | 4.6 | 0 | 0 | 1 |

### test_pleas_chronicle, run 1: RED (exit 2)
```
FAIL PC1 debt: never opened here --
FAIL PC3 ["debt"]: a week later --
PASS PL9 0 SCRIPT ERROR -- []
--- last lines
PASS PL9 0 SCRIPT ERROR -- []
PLEAS LIVE: 10/12 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### test_pleas_play, run 1: RED (exit 4)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 2, "stage": "it 0", "goal": "In Answer to Yours: Goodman Tull, the green.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser
FAIL PP3 F5 and F9 in the middle --
FAIL PP4 a week later --
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) --
--- last lines
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
PLEAS PLAY: 3/7 passed
```

### test_pleas_play, run 2: RED (exit 4)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 2, "stage": "it 0", "goal": "In Answer to Yours: Goodman Tull, the green.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser
FAIL PP3 F5 and F9 in the middle --
FAIL PP4 a week later --
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) --
--- last lines
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
PLEAS PLAY: 3/7 passed
```

test_pleas_chronicle PC1 and PC3 ("debt"): old, not this branch's: in this world's 700 days nobody opens a debt plea. The same two rows on 6cde8006 and on 274d7ccf (hub). Not repeated.

test_pleas_play: old and the test's own (GT10, RES_1229_222413_lead-core_gt10, row 735): it follows the first notice on the board, which is now a story's and no plea. The people of cloud-mq-wishes-r29 have a cure, 68da2988 ("take a plea from the board, not the first notice of any kind").
