# Result 1223_145435_weapons-slopesMC (part, 6 to come, by GT6)
- branch: claude/prod-slopes-keep @ e8a77e75; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 6 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**test_shipped_cache: SC04, SC05, SC07 red for one reason, the shipped inn is stale** (dungeon_152559f9...bin is not what its scripts make today; `tools/ci/shipped_cache_check.sh --write`, then commit). The terrain and the field (SC01, SC02, SC06) are right. The same suite runs on claude/pc-one-batch5 6db56d50, merged in just before.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_readers | e8a77e75 | pass | 124 | 3.0 | 0 |
| test_region_callers | e8a77e75 | pass | 129 | 3.1 | 0 |
| test_shipped_cache | e8a77e75 | **FAIL** rc=1 | 52 | 2.3 | 0 |

**test_shipped_cache** @ e8a77e75 (rc=1, 52 s)
```
  [FAIL] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn= other= field= off=
  [FAIL] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before= mod= back=, data key 27b0b2e2 -> a26a3277
  [FAIL] [SC07] the shipped inn is what its building scripts make today -- dungeon_152559f9542b98b6d2abfa35.bin, built in 13.3 s; STALE: the game shows the old level. Rebake with tools/ci/shipped_cache_check.sh --write
```
