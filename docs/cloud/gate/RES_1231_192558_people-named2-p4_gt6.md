# Result 1231_192558_people-named2-p4_gt6 (complete, by GT6)
- branch: claude/prod-people-p4-menu @ 5ac03a81; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 5; leak or orphan lines: 1

taken by GT6: suites test_talk_named, test_look_choices, test_talk_scenes, 19:27 UTC. **What is not named here is free.**

**test_look_choices does not compile on 5ac03a81, nor can it on 6b746f89 (the same file):** line 68, `var two := v.world.residents.agents.filter(...)` has no type to infer. Cure: `var two: Array = ...`. With that one word changed in my own tree (nothing pushed) it runs now: the row "line 68 mended".

**test_talk_named stops on 5ac03a81:** SCRIPT ERROR at line 206, `v.world.residents` does not exist on that ValleyWorld; the test then waits for ever, so I stopped it after 17 minutes (rc -15). Before that TN6 and TN7 were green. The lane has mended that line in 55730f5f, and look_choices' line 68 as well; talk_named and talk_scenes run there now.

test_talk_scenes goes to the newer 4904c836 (1231_200857_people-p4tip).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_named | 5ac03a81 | **FAIL** rc=-15 | 1065 | 5.7 | 1 |
| test_look_choices | 5ac03a81 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_look_choices (line_68_mended) | 5ac03a81 | pass | 187 | 4.8 | 3 |
| test_talk_named | 55730f5f | pass | 417 | 5.6 | 0 |

**test_talk_named** @ 5ac03a81 (rc=-15, 1065 s)
```
SCRIPT ERROR: Invalid access to property or key 'residents' on a base object of type 'Node3D (ValleyWorld)'.
```

**test_look_choices** @ 5ac03a81 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "two" variable because the value doesn't have a set type.
```
