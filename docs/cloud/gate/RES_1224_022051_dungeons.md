# Result 1224_022051_dungeons (final, 02:43 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@cc177d31; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| byhand_widows_light | 0 | 223 | 0 | 0 |
| op_lint | 0 | 111 | 0 | 0 |
| test_valley_site_dungeon_mount | 1 | 234 | 1 | 1 |

**byhand_widows_light** (rc=0, 223 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**op_lint** (rc=0, 111 s)
```
78 passed in 21.66s
```

**test_valley_site_dungeon_mount** (rc=1, 234 s)
```
  [PASS] SM14 the level behind the stair was built ahead of him; going down took 2 ms on the main thread
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Dictionary')
  FAIL  only 17 of 22 rows ran: a script error stopped it
SUMMARY: 17/18 PASS, 1 FAIL
```

**test_valley_site_dungeon_mount, SM15: the script error is the test's.** Its loop over the ways out keeps the LAST link that has a target. In this place that is K03, the way out after the boss, which leads from level 0 to level 0 (traced: K01 and K02 go to level 1, K03 to 0). So `next` is the level he stands on, prefetch has nothing to build, and `_pending[...][0]` is not there. In a local copy that takes only links to another level, SM15 passes ("same plan: kept true"): the game's new rule in `prefetch` is right. 6b6113f8 mends SM15 in the test; it runs as 1224_023844.

**For the lane, SM14 tests nothing in this place, on this commit, on d19d4c80 and on 6b6113f8:** by the same loop "the level behind the stair" is the one he is on, always ready, and going down is 2 ms of nothing. In the copy with a link to level 1 SM14 is RED: "going down took 47 ms". Which of its conditions fails is being traced; the answer comes here.

