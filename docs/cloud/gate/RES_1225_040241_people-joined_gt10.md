# Result 1225_040241_people-joined_gt10 (part, 5 to come, by GT10)
- branch: claude/prod-people-places @ 6c50e647; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 5 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 04:04 UTC: test_shipped_cache, test_figures, test_skirts, test_in_stocks, test_town_council_hall, test_court_day.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_shipped_cache | 6c50e647 | **FAIL** rc=1 | 52 | 2.7 | 0 |

**test_shipped_cache** @ 6c50e647 (rc=1, 52 s)
```
  [FAIL] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn= other= field= off=
  [FAIL] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before= mod= back=, data key f99a4584 -> bfe3cae1
  [FAIL] [SC09] the inn that ships is of this generator -- mark none, the scripts say 7aab7e7fe7f0d36b, file ''; STALE, rebake with tools/ci/shipped_cache_check.sh --write
  [FAIL] [SC10] the houses that ship are of these builders -- mark none, the scripts say 7bee50edcc07ab48, 0 houses, 17 of other builders; STALE, rebake with tools/ci/shipped_cache_check.sh --write
  [FAIL] [SC07] the shipped inn is what its building scripts make today -- dungeon_ab74f99122d8620956980e2c.bin, built in 8.3 s; STALE: the game shows the old level. Rebake with tools/ci/shipped_cache_check.sh --write
```
