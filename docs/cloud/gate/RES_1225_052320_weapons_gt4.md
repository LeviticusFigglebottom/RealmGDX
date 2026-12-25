# Result 1225_052320_weapons_gt4 (final)
- branch: claude/prod-weapons-cloak; run on c8f3f310; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_cloak_falls | --fixed-fps 60 | RED (exit 1) | 107 | 2.5 | 0 | - | c8f3f310 |

test_cloak_falls, the failing lines:
```
  [FAIL] CF6 hem 1.6, planted, only the ankle looked at: 0.0 cm
  [FAIL] CF6 hem 0.0, planted, only the ankle looked at: 0.0 cm
```
