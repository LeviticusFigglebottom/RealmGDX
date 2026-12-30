# Result 1230_093111_creatures_gt6 (complete, by GT6)
- branch: claude/prod-creatures-fight @ fa7b3938; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 1

taken by GT6: suites test_db_trophy, test_db_lord_event, test_wolves_wary, test_creature_voices, test_lord_bodies, test_every_script_loads, 09:32 UTC. **What is not named here is free.**

- **test_db_lord_event LE21** ("at the last of his health he does not run; planted with a beast's heart he does": [false, false]) is a new row of this lane: the join before it (72b32358) does not have it. The wish holds, he does not run; the planted beast does not run either, so the plant is not seen.

- **test_lord_bodies** is a new suite of this lane (not on the join before it). WOUND: no place found for "boss_cult_hierophant strike 2", "boss_goblin_warchief strike 4", "boss_obsidian_warden stand 2"; and one SCRIPT ERROR of the test itself, test_lord_bodies.gd:708: index 15 out of bounds.
- **test_wolves_wary WW6 is new on this branch:** red twice of twice on fa7b3938 with the same words (followed for 250 m the wolf does not go off at all: longest 0 m, 0 looks back), green on the join before it, 72b32358. The other rows of the suite are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_trophy | fa7b3938 | pass | 221 | 4.1 | 0 |
| test_db_lord_event | fa7b3938 | **FAIL** rc=1 | 570 | 3.9 | 0 |
| test_wolves_wary | fa7b3938 | **FAIL** rc=1 | 134 | 4.6 | 0 |
| test_creature_voices | fa7b3938 | pass | 141 | 4.5 | 0 |
| test_lord_bodies | fa7b3938 | **FAIL** rc=1 | 68 | 3.4 | 1 |
| test_every_script_loads | fa7b3938 | pass | 128 | 3.2 | 0 |
| test_wolves_wary (the_join_before_it) | 72b32358 | pass | 151 | 4.8 | 0 |
| test_wolves_wary (again) | fa7b3938 | **FAIL** rc=1 | 139 | 4.6 | 0 |

**test_db_lord_event** @ fa7b3938 (rc=1, 570 s)
```
  [FAIL] LE21 at the last of his health he does not run; planted with a beast's heart he does -- [false, false]
SUMMARY: 41/42 PASS, 1 FAIL
```

**test_wolves_wary** @ fa7b3938 (rc=1, 134 s)
```
FAIL WW6 followed for 250 m it goes off in stretches and looks back, and stays about its den  [longest 0 m, 0 looks back, growls in 0 steps, at most 0 m from the den, never nearer than 0.0 m]
```

**test_lord_bodies** @ fa7b3938 (rc=1, 68 s)
```
  [FAIL] WOUND :: a blow from any side finds its place on the body (396 blows) - lost ["boss_cult_hierophant strike 2", "boss_goblin_warchief strike 4", "boss_obsidian_warden stand 2"]
SCRIPT ERROR: Out of bounds get index '15' (on base: 'Array')
SUMMARY 371 passed, 1 failed
```

**test_wolves_wary (again)** @ fa7b3938 (rc=1, 139 s)
```
FAIL WW6 followed for 250 m it goes off in stretches and looks back, and stays about its den  [longest 0 m, 0 looks back, growls in 0 steps, at most 0 m from the den, never nearer than 0.0 m]
```
