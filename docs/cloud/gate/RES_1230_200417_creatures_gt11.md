# Result 1230_200417_creatures_gt11 (final, 20:27 UTC, by GT11)
- branch: claude/prod-creatures-queen @ 5b45e3f8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **3 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 20:06 UTC: test_every_script_loads, test_person_acts, test_person_foe, test_db_lord_sluice.** What is not named here is free.

- test_person_foe PF8, twice the same: at 0.90 of the throw ("hook 0.90") the hook stands at (0, 0.45, 2.6), where it stuck, and the row wants its end in the fist. The other six moments are right. Everything else green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | 5b45e3f8 | pass | 144 | 3.1 | 0 | 0 | 2 |
| test_person_acts [--fixed-fps 60] | 5b45e3f8 | pass | 37 | 3.1 | 0 | 0 | 2 |
| test_person_foe | 5b45e3f8 | **FAIL** rc=1 | 65 | 3.2 | 0 | 0 | 2 |
| test_person_foe (again) | 5b45e3f8 | **FAIL** rc=1 | 63 | 3.2 | 0 | 0 | 2 |
| test_db_lord_sluice | 5b45e3f8 | pass | 243 | 3.5 | 0 | 0 | 1 |

**test_person_foe** @ 5b45e3f8 (rc=1, 65 s)
```
FAIL: PF8 the queen's chain and rope hang from her fists  (["hook 0.90: not in the fist"] { "chain 0.10": (0.268906, 0.02, -1.404818), "chain 0.55": (0.201063, 0.037085, 3.083673), "hook 0.20": (-0.700397, 1.538846, -0.41661), "hook 0.90": (0.0, 0.45, 2.6), "hook_stuck 0.50": (0.0, 0.45, 2.6), "swings_over 0.10": (-0.050581, 0.591077, 0.486182), "swings_over 0.90": (0.057929, 0.406701, 0.454437) })
SUMMARY: 12/13 PASS, 1 FAIL
```

**test_person_foe (again)** @ 5b45e3f8 (rc=1, 63 s)
```
FAIL: PF8 the queen's chain and rope hang from her fists  (["hook 0.90: not in the fist"] { "chain 0.10": (0.268906, 0.02, -1.404818), "chain 0.55": (0.201063, 0.037085, 3.083673), "hook 0.20": (-0.700397, 1.538846, -0.41661), "hook 0.90": (0.0, 0.45, 2.6), "hook_stuck 0.50": (0.0, 0.45, 2.6), "swings_over 0.10": (-0.050581, 0.591077, 0.486182), "swings_over 0.90": (0.057929, 0.406701, 0.454437) })
SUMMARY: 12/13 PASS, 1 FAIL
```
