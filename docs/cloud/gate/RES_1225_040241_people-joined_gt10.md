# Result 1225_040241_people-joined_gt10 (complete, by GT10)
- branch: claude/prod-people-places @ 6c50e647; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 04:04 UTC: test_shipped_cache, test_figures, test_skirts, test_in_stocks, test_town_council_hall, test_court_day.** What is not named here is free.

**test_shipped_cache, 10 of 15. The houses' mark is whole again:** it is 7bee50edcc07ab48 out of 57 scripts (on 092281ee it was empty, 1106 scripts), it moves with every builder and with nothing else (SC11, SC10's own copy: grown once, then kept). So the fault of 1224_223320 is cured.
**The five reds are one thing, the missing bake:** SC04, SC05, SC07, SC09, SC10 all say the shipped inn and the 17 houses are of other builders (MARK and HOUSES are still "none"). `tools/ci/shipped_cache_check.sh --write` writes both marks and bakes; once, on the joined tree.

test_skirts, 112 of 113: the same single row as in RES_1225_040241_people-joined_gt6.md, which has the cause: the planted fault, 5 mm where more than 6 are wanted, because the cloth gives the thigh more room now. Every real row is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_shipped_cache | 6c50e647 | **FAIL** rc=1 | 52 | 2.7 | 0 |
| test_figures | 6c50e647 | pass | 42 | 2.6 | 0 |
| test_skirts | 6c50e647 | **FAIL** rc=1 | 142 | 2.6 | 0 |
| test_in_stocks | 6c50e647 | pass | 42 | 2.6 | 0 |
| test_town_council_hall | 6c50e647 | pass | 215 | 4.1 | 0 |
| test_court_day | 6c50e647 | pass | 144 | 4.4 | 0 |

**test_shipped_cache** @ 6c50e647 (rc=1, 52 s)
```
  [FAIL] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn= other= field= off=
  [FAIL] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before= mod= back=, data key f99a4584 -> bfe3cae1
  [FAIL] [SC09] the inn that ships is of this generator -- mark none, the scripts say 7aab7e7fe7f0d36b, file ''; STALE, rebake with tools/ci/shipped_cache_check.sh --write
  [FAIL] [SC10] the houses that ship are of these builders -- mark none, the scripts say 7bee50edcc07ab48, 0 houses, 17 of other builders; STALE, rebake with tools/ci/shipped_cache_check.sh --write
  [FAIL] [SC07] the shipped inn is what its building scripts make today -- dungeon_ab74f99122d8620956980e2c.bin, built in 8.3 s; STALE: the game shows the old level. Rebake with tools/ci/shipped_cache_check.sh --write
```

**test_skirts** @ 6c50e647 (rc=1, 142 s)
```
    x planted, thighs a fifth wider are caught (5 mm)
SKIRTS: 113 checks, 1 failed
```
