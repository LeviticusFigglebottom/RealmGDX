# Result 1224_214914_chart-survey_gt10 (complete, by GT10)
- branch: claude/prod-ui-chart-survey @ 5469db97; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 5

2 name(s) not on the branch, not run.

**Taken by GT10, 22:18 UTC: test_every_script_loads, test_map_truth, test_map_old_save, test_map_knowledge, test_valley_rumours, test_whole_notices, test_player_screens, test_hud_layout, test_ui_skin, test_sk_lore.** What is not named here is free.

**test_map_knowledge and test_valley_rumours are on no branch: these are the names of the scripts map_knowledge.gd and valley_rumours.gd, there is no suite so called** (1224_220750_country-map asks for the same two). In their place GT10 runs test_rumours_model and test_rumours_journey, which use them and are not in the list; test_map_truth, test_map_old_save and test_compass_goal, which are in it, use map_knowledge.gd too.

**test_whole_notices, one row of ten, the same in both runs, and no notice is cut:** WN1 at text size 1.0 has 3 lines and shows 3. It is red for the other half of its condition, `lbl.get_line_count() > 3`: the long notice fits into three lines here. Either the notice's field has become wider or the sample must be longer (or Linux's font sets it narrower; not compared with the PC). At size 1.5 the row is green.

**test_rumours_journey, 11 of 12: RJ7 is an old red of the trunk** (818bd4e4 has it too, word for word: the signpost names two roads, three are wanted) and not this lane's. It is green on newer trees (41145e8b, 6062716f, 1a506f24), so it goes with the next merge.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 5469db97 | pass | 151 | 2.1 | 0 |
| test_map_truth | 5469db97 | pass | 263 | 3.4 | 0 |
| test_map_old_save | 5469db97 | pass | 131 | 3.3 | 0 |
| test_map_knowledge | 5469db97 | **NOT RUN** | 0 |  | 0 |
| test_valley_rumours | 5469db97 | **NOT RUN** | 0 |  | 0 |
| test_whole_notices | 5469db97 | **FAIL** rc=1 | 42 | 2.1 | 0 |
| test_player_screens [--fixed-fps 30] | 5469db97 | pass | 46 | 2.2 | 0 |
| test_hud_layout | 5469db97 | pass | 42 | 2.2 | 0 |
| test_ui_skin | 5469db97 | pass | 4 | 0.2 | 0 |
| test_sk_lore | 5469db97 | pass | 263 | 3.6 | 0 |
| test_rumours_model | 5469db97 | pass | 2 | 0.0 | 0 |
| test_rumours_journey | 5469db97 | **FAIL** rc=1 | 261 | 3.5 | 0 |
| test_whole_notices (again) | 5469db97 | **FAIL** rc=1 | 38 | 2.1 | 0 |

**test_map_knowledge** @ 5469db97 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_valley_rumours** @ 5469db97 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_whole_notices** @ 5469db97 (rc=1, 42 s)
```
CHECK FAIL WN1 1.0: every word of a long notice [3, 3]
TEST whole_notices FAIL (10 checks, 1 failed)
```

**test_rumours_journey** @ 5469db97 (rc=1, 261 s)
```
FAIL RJ7 reading the signpost puts its roads and their places on the map  [[@interact] Read the signpost | posts 2 | roads ["deepwood_glade_trail", "south_watchtower_switchback"] | marks 3]
```

**test_whole_notices (again)** @ 5469db97 (rc=1, 38 s)
```
CHECK FAIL WN1 1.0: every word of a long notice [3, 3]
TEST whole_notices FAIL (10 checks, 1 failed)
```
