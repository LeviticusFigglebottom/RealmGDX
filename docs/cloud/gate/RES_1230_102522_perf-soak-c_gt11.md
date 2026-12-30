# Result 1230_102522_perf-soak-c_gt11 (final, 10:58 UTC, by GT11)
- branch: claude/prod-perf-soakdiag-c @ 1b7c3688; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 10:28 UTC: test_valley_soak.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_valley_soak | 1b7c3688 | **FAIL** rc=1 | 183 | 4.5 | 0 | 2 | 0 |
| test_valley_soak (again, alone) | 1b7c3688 | **FAIL** rc=1 | 145 | 4.5 | 0 | 2 | 0 |

**test_valley_soak** @ 1b7c3688 (rc=1, 183 s)
```
  [FAIL] [SOAK-02] The run includes a fight: bandits and wolves attack and the hero swings back -- in_combat=94 s enemy_windups=20 by=3 enemies hero_swings=41 enemy_blows={ "hit": 4, "blocked": 1 }
  [FAIL] [SOAK-06] Residents walked their routines and the AI drew at most 60 meshes -- walking_samples=197 peak_drawn_meshes=63
```

**test_valley_soak (again, alone)** @ 1b7c3688 (rc=1, 145 s)
```
  [FAIL] [SOAK-02] The run includes a fight: bandits and wolves attack and the hero swings back -- in_combat=90 s enemy_windups=25 by=3 enemies hero_swings=37 enemy_blows={ "hit": 6, "blocked": 1, "dodged": 1 }
  [FAIL] [SOAK-06] Residents walked their routines and the AI drew at most 60 meshes -- walking_samples=229 peak_drawn_meshes=63
```
