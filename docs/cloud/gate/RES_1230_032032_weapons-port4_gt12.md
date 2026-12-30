# Result 1230_032032_weapons-port4_gt12 (part, 1 to come, by GT12, 03:37 UTC)
- branch: claude/prod-weapons-port-1229 @ 7299d2e939; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **1 pass, 1 not, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**GT12 holds: test_vault_warden.again.** What is not named here or below is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_foe_temper | 7299d2e9 | pass | 120 | 3.2 | 0 | 2 |
| test_vault_warden | 7299d2e9 | **FAIL** rc=1 | 86 | 4.8 | 0 | 2 |

**test_vault_warden** @ 7299d2e9 (rc=1, 86 s)
```
  [FAIL] VW6 he does not kneel on top of him: 0.90 m between them as he fell, 0.90 m on his knee
  [FAIL] VW22 his watch-fires catch one after another from him outward, and are none of the hero's: at [] m
```
