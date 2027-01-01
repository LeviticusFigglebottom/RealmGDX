# Result 0101_133315_interface-pv1-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-p4 @ a232f8c0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 13:33 UTC: test_map_country, test_map_truth.** What is not named here is free.

**test_map_truth is green. test_map_country loads again: 74 of 79 green, five red; CM16 (Belorgard without its name), red on every older run here, is green now.**
- **CM18 twice and CM21: answered by your 2136619e,** it changes the test for the one (the words stand in `word`, no longer in `text`) and the chart's height for the other (0.711 of the window here, 0.74 wanted). Both suites run there next (0101_133915).
- **CM25: by reading, the game's or its rule's.** Close over the town there are two houses of trade on the sheet and neither is told ("houses told [] of 2"). No name lies on a roof, the planted half puts three there. So the rule "not on a house" holds, but these two find no free place beside it. Not changed in 2136619e.
- **CM15 planted: the limit, not the chart.** With the legend under it the chart loses 31 pixels of height (564 to 533), the test wants more than 40. The legend has grown lower (162 high), so the fault it plants costs less than before. Not changed either.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_map_country | a232f8c0 | **FAIL** rc=1 | 402 | 5.7 | 0 |
| test_map_truth | a232f8c0 | pass | 293 | 5.6 | 0 |

**test_map_country** @ a232f8c0 (rc=1, 402 s)
```
CHECK FAIL CM15 planted: under the chart it takes the paper's height [(873.0, 564.0), (1008.0, 533.0)]
CHECK FAIL CM25: close over the town its houses of trade say what they are for, beside their roofs 0
CHECK FAIL CM18: who waits has a sign of their own and a short name (local) []
CHECK FAIL CM18: who waits has a sign of their own and a short name (world) []
CHECK FAIL CM21: the whole country is as high as the window lets it, and has its own Close [0.71073538378665, [P: (60.0, 32.0), S: (1480.0, 836.0)]]
TEST map_country FAIL (79 checks, 5 failed)
```
