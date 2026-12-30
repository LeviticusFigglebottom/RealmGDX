# Result 1230_sp-whole_gt9 (part, 35 to come, by GT9)
- branch: claude/lead-r29-build @ e7710a3f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 35 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**SP's part 4 of 6, taken by GT9, 18:06 UTC, on e7710a3ffb (d972e8f90c with baked caches). Every request goes before it; it runs when nothing else waits here, in SP's order.**

- **test_town_dead: skipped, stands on two pages for d972e8f90c already, and they differ.** Green on RES_1230_idle_z-r29-tip-d972e8f9_gt10; red twice (TD5 both times, TD6) on RES_1230_142719_people_gt4, there with the same rows on 48c5fc5382, the join before. So it comes and goes and is not a clean green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_barrow_traps_e2e [--fixed-fps 60] | e7710a3f | **FAIL** rc=1 | 396 | 5.1 | 0 |

**test_db_barrow_traps_e2e [--fixed-fps 60]** @ e7710a3f (rc=1, 396 s)
```
  [FAIL] TE2 the stone he throws tears the web and brings a spider down on it; he is unhurt, and told of it within five seconds -- 1 of 2 hang, 100 health, told after 320 frames
SUMMARY: 16/17 PASS, 1 FAIL
```
