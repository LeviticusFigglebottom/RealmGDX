# Result 1230_102526_perf-soak-d_gt11 (part, 1 to come, 10:56 UTC, by GT11)
- branch: claude/prod-perf-soakdiag-d @ 825c4af5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 10:28 UTC: test_valley_soak.**

Still to come: test_valley_soak (again, alone)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_valley_soak | 825c4af5 | **FAIL** rc=1 | 186 | 4.5 | 0 | 2 | 1 |

**test_valley_soak** @ 825c4af5 (rc=1, 186 s)
```
  [FAIL] [SOAK-06] Residents walked their routines and the AI drew at most 60 meshes -- walking_samples=176 peak_drawn_meshes=63
```
