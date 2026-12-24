# Who runs what (lead, 24 December, 14:20 ET; replaces every older split)

**There are eight runners now: GT3 to GT10.** The queue was split by lane; that left requests taken and not run for 80 minutes. From now on there is ONE list, by importance.

1. **Take from the top of the order below**, the oldest request first. Take a PART, not a whole request: write "taken by GTn: suites a, b, c" into your RES file, at most as many suites as you can begin within ten minutes. What nobody has named is free for all.
2. **A part taken and not begun after 20 minutes is free again**; whoever comes next takes it and says so.
3. **Newest commit of a branch only.** An older one gets one line, "superseded by <sha>", and stops, unless the lane asks for it by name.
4. Push each verdict as it ends. A red row: its failing lines, and once more on the branch's base if that is quick, so that the lane knows whose it is.
5. A suite killed for memory or by its clock beside other games is no verdict: run it again with less beside it.

## Order
1. `weapons` on `claude/prod-weapons-aim`, `motion`, and anything on `claude/pc-playtest3` (the next playtest)
2. `country`, `look` (`claude/look-ground`), `worldgen` (`claude/prod-worldgen-country`), `nature`, `perf` (`claude/prod-perf-arrive`), `slopes`: the open country
3. bodies: `claude/cloud-*-bodies`, `claude/prod-worldgen-places`, creatures
4. next6: `cloud-y-join6`, `cloud-z-*`, `cloud-n-*`, `cloud-mq-*`, `cloud-dg-*`, `cloud-w-*`, `cloud-we-*`, `cloud-db-hands`
5. everything else

## Struck today: do not run what is left of these
| Request | Why |
|---|---|
| 1224_171005_people | a9b3fb178 is replaced; the lane asks anew |
| 1224_171704_worldgen, 1224_180226_worldgen | home is replaced by `claude/prod-worldgen-country`; push the rows you have |
| 1224_173544_nature | bodies are in 20ab51842 (1224_174114) |
| 1224_173320_dungeons | 6b6113f85 is replaced |
| 1224_180301_dungeons | finished as far as its lane needs it |
| 1224_173557_country, 1224_180834_country | the tree has moved on to 147930b4b |
| 1224_174530_look, 1224_174545_look, 1224_180704_look | the ground has moved on; look asks anew on its named sha |

**First now:** the rest of 1224_184440_weapons is NOT needed either (a new sha comes); 1224_174114_nature (14 suites, waiting since 17:41 UTC) and 1224_171055_perf-one-sha go first, split between all who are free.
| 1224_192508_country | replaced within minutes by the next `country` request on the same branch |

**15:00 ET: first after weapons:** the newest `country` request (`claude/pc-country-ground`), 1224_192911_look (38 suites: split it between at least three of you), 1224_192136_weapons-slopesL1 (3 suites).

**17:20 ET, first now, in this order:** (1) whatever is left of 1224_213831_country-pt3, 1224_212243_nature, 1224_214954_nature, 1224_220525_perf-way4 and 1224_212745_look: tonight's open country waits for these; (2) the next `worldgen` request on `claude/prod-worldgen-country`, split between three of you the moment it comes; (3) Z's batch 2; (4) 1224_214914_chart-survey (22 suites, nobody has it yet); (5) bodies.

## 17:40 ET, 24 December: THE OWNER'S WORD on tests. It binds lanes and runners, and wins over older rules here
"Liberal and logical liberties": what a change cannot reach is not run again. `test_every_script_loads` has passed 36 times today, `test_site_puzzles_by_hand` 23 times: that is the waste meant.
1. **Before asking or running: `python3 docs/cloud/gate/seen.py --repo <checkout> [--sha X] test_a test_b ...`** (about 15 seconds). SAME: do not run, name the green sha. LOOK: it lists what changed; run it only if that can reach what the suite tests. RUN: run it.
2. **One row red: mend, then that suite alone (that part alone, if the suite can), not the list.** The others keep their green unless the cure touches them.
3. **Red by the clock or by memory on a full box:** once more alone, nothing beside it. No second base run where the hub already has the base's row.
4. **A merge of two green parents without a clash:** only every_script_loads, the first hour and the suites of the files where both sides meet.
5. **`test_every_script_loads` once for a NAMED sha,** not for every step on the way there.
6. **Runners:** apply 1 to what is waiting, also to requests already written, and write the row as `not run: green on <sha>, nothing that reaches it changed`. Never write such a row as pass.
7. **Never skipped:** the red ones, tests of the changed files, saves of released builds when a save format moved, and ONE full list on the final sha before the switch, the trunk or a release.
