# Result 0101_121009_PEOPLE-cast4_gt5 (partial, 12:18 UTC, by GT5; 1 of 4)
- taken by GT5, 2027-01-01 12:15 UTC
- branch: claude/prod-people-cast @ 9add78b0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_home_cast | **red** (exit 1) | 56 | 3.6 | 0 | 0 |

Still to come: test_talk_menu, test_life_regard, test_every_script_loads

### test_home_cast: failing lines
```
  [FAIL] HC3 imperial 1: 37 people, no name of the preset's, no two alike -- [[], 37]
  [FAIL] HC3 imperial 7: 36 people, no name of the preset's, no two alike -- [[], 36]
  [FAIL] HC3 imperial 4242: 38 people, no name of the preset's, no two alike -- [[], 38]
TEST home_cast FAIL (121 of 124)
```
