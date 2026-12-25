# Result 1225_063239_country-map9_gt4 (final)
- branch: claude/prod-ui-country-map; run on d49463a6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 12 pass, 5 not green; SCRIPT ERROR 0

GT9 has test_quest_where to test_story_play_past; all the others run here.

**test_map_old_save, 18 of 19: the test's own reading, not the map. Proven.** MO4 reads the save with `bytes.get_string_from_ascii()`, and that ends at the first zero byte: the header `RLMSAVE\0` has one at place 7, so of 3,444,851 bytes seven letters are left and `"map_knowledge":` is never found. Cut out first (`bytes.slice(1718381, 1721516)`) the same text parses, 757 cells seen, no `fog_window`: the old save does hold a map of the first grid. Cure: put another byte for each zero before the reading, or find the place in the bytes. MO1 to MO3 are green for all three saves. **Run with that cure in a trial copy (not pushed): MO4 is green whole,** all 757 cells where they were, 42 lost when the map is laid one cell aside (the plant), roads, marks, notes and pins there, and the page draws all of it. So the old save's map is safe.

**test_map_truth, 40 of 42. The Flagon's row (MT3, red on b29f773c and 1a506f24, where the suite ended there) is green now; the two reds stand behind it and nobody has seen them on the country's map before.** By reading, not traced:
- **MT11, the share he has seen:** 1 of the hundred, right for one look about him in the open country. `map_screen.gd:1355` says the words `seen_little` (no number) when it is 1 or less; the test asks for "1%" in the label. The test's: for 1 expect `seen_little`.
- **MT4, lines from a sign to its name:** in small sheets only (560x380, 420x640, 842x540) Belorgard's line runs over other signs (among them "Down the Meadow Road"), and once that road's own line runs through the name Gwyniford. That is `chart_canvas.gd`'s own last resort: for a name that must stand (`must`: town, goal, dungeon) it takes `second`, a free spot whose line does cross something, when all others are full. The test allows none. So either the row lets `must` names have it, or the canvas looks farther, or drops a lesser sign there. 89 names lie over nothing and are cut nowhere.

**test_place_book, 25 of 26: PB5, the pin came back, only the ground under it was not finished yet.** Before and after the quick load all is alike but the pin's height: 24.736 before, 24.251 after, at the same (463, 11). A pin is kept with no height (`mk.pin(slot, Vector3(x, 0, z))`); `Goal.pin` asks the ground for it each time, and 60 frames after a load the page there is, by all signs, not built, so the rougher number of the country's plan answers. In the two rows after it (the journey by card, the defeat) the height is 24.73569 again, the same as at first, and both are green. Nothing is lost for the player. The test's: compare the pin's x and z, or wait until the ground there is live. Green on 0acb6255.

**test_player_words, 10 of 11: PW1, the storm eel's page has nothing under "Carries"** (`bestiary:storm_eel`), one thin page of 929. The creatures', not the map's, and known: a59ff9ec4 gives the words, and with it the suite is green on batch 9 as it stands now (8f74893d3, GT5). It goes when the branch takes the newer batch 9.

**test_free_goal, the new one: green** (356 s, 5.3 GB, no script error).

**test_map_country: 42 of 42 rows green, and then the game did not close.** It printed its PASS at 07:54:15 and was still there at 08:02, asleep; I ended it. Read with gdb before that (the engine has no symbols, so by the locks): the main thread is out of its loop, in the engine's own ending, and waits on the lock of the worker pool; all four workers sleep idle in the same pool, and nobody is left to wake it. That is a deadlock at the exit, not slow work. In a player's game it would be a window that is gone and a process that stays. Whether it repeats is being asked now; the cause is not known. It may be the engine's or a task left lying in the pool when the test quits right after loads that stop map sheets half way (CM14).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_z_first_hour | - | PASS | 340 | 4.4 | 0 | 1414 | d49463a6 |
| test_map_old_save | - | RED (exit 1) | 357 | 4.5 | 0 | 4242 | d49463a6 |
| l10n_runtime_leak_audit | - | PASS | 63 | 2.9 | 0 | - | d49463a6 |
| test_map_truth | - | RED (exit 1) | 389 | 4.4 | 0 | 2828 | d49463a6 |
| test_place_book | - | RED (exit 1) | 378 | 4.4 | 0 | 1414 | d49463a6 |
| test_map_rim | - | PASS | 55 | 2.9 | 0 | - | d49463a6 |
| test_compass_goal | - | PASS | 172 | 4.2 | 0 | 1414 | d49463a6 |
| test_player_screens | --fixed-fps 30 | PASS | 55 | 3.0 | 0 | - | d49463a6 |
| test_player_words | - | RED (exit 1) | 164 | 4.1 | 0 | 1416 | d49463a6 |
| test_free_goal, once more | - | PASS | 356 | 5.3 | 0 | 1415 | d49463a6 |
| t_map_quit none | - | PASS | 202 | 4.1 | 0 | 1414 | d49463a6 |
| t_map_quit sheets | - | PASS | 224 | 4.6 | 0 | 1414 | d49463a6 |
| t_map_quit loads | - | PASS | 233 | 4.6 | 0 | 1414 | d49463a6 |
| t_map_quit mid | - | PASS | 181 | 4.2 | 0 | 1414 | d49463a6 |
| t_map_quit open | - | PASS | 181 | 4.1 | 0 | 1414 | d49463a6 |
| t_map_quit end_ear | - | PASS | 257 | 4.4 | 0 | 1414 | d49463a6 |
| t_map_quit end | - | TIME LIMIT | 421 | 4.4 | 0 | - | d49463a6 |

test_map_old_save, the failing lines:
```
CHECK FAIL MO4: the old save holds a map of the first grid 
```

test_map_truth, the failing lines:
```
CHECK FAIL MT4: none of the 32 lines from a sign to its name runs through another name or sign, and none of a small place is long ["Belorgard over the sign of  (560.0, 380.0)", "Belorgard over the sign of  (420.0, 640.0)", "Belorgard over the sign of  (842.0, 540.0)", "Belorgard over the sign of Down the Meadow Road (842.0, 540.0)", "Down the Meadow Road through Gwyniford (560.0, 380.0)", "Belorgard over the sign of  (560.0, 380.0)"]
CHECK FAIL MT11: the share he has seen is said 1
```

test_place_book, the failing lines:
```
CHECK FAIL PB5: the quick save brings all of it back [["heard", "seen", "been", "hint", (462.7907, 10.72097), (463.0, 24.73569, 11.0), 1, true], ["heard", "seen", "been", "hint", (462.7907, 10.72097), (463.0, 24.2507, 11.0), 1, true]]
```

test_player_words, the failing lines:
```
  [FAIL] [PW1] every page of the codex in plain words -- 929 entries, 12 about the program left out, 0 words, 1 thin
```

t_map_quit none, the lines asked for:
```
TRIAL booted, mode none
TRIAL quits
```

t_map_quit sheets, the lines asked for:
```
TRIAL booted, mode sheets
TRIAL load valley true
TRIAL stopped true
TRIAL load country true
TRIAL stopped true
TRIAL load land:768:600:600 true
TRIAL stopped true
TRIAL quits
```

t_map_quit loads, the lines asked for:
```
TRIAL booted, mode loads
TRIAL load valley true
TRIAL load country true
TRIAL load land:768:600:600 true
TRIAL quits
```

t_map_quit mid, the lines asked for:
```
TRIAL booted, mode mid
TRIAL quits, sheet ready false samples 1601
```

t_map_quit open, the lines asked for:
```
TRIAL booted, mode open
TRIAL quits, the open map's sheet ready false samples 1492 task -1
```

t_map_quit end_ear, the lines asked for:
```
TRIAL booted, mode end_ear
TRIAL quits
```

t_map_quit end, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Gwyniford" at (-120, -640): timber, street round timber_yard, 70 buildings, fenfolk, pine_upland
region settlement hamlet_2 "Yrumund" at (-520, -240): grain, ring round green, 62 buildings, fenfolk, steppe
region settlement hamlet_3 "Torunholt" at (500, 20): cloth, strand round fold, 24 buildings, imperial, chalk_downs
TRIAL booted, mode end
region settlement hamlet_1 "Gwyniford" at (-120, -640): timber, street round timber_yard, 70 buildings, fenfolk, pine_upland
region settlement hamlet_2 "Yrumund" at (-520, -240): grain, ring round green, 62 buildings, fenfolk, steppe
region settlement hamlet_3 "Torunholt" at (500, 20): cloth, strand round fold, 24 buildings, imperial, chalk_downs
TRIAL quits
```

t_map_quit end, the lines asked for:
```
TRIAL booted, mode end
TRIAL quits
```
