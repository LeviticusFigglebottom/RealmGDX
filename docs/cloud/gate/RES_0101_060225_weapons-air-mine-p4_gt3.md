# Result 0101_060225_weapons-air-mine-p4_gt3 (FINAL, 06:18 UTC, by GT3)
- branch: claude/prod-weapons-p4 @ 91dfe244f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**superseded: probe_board_air plays in 0101_061007_weapons-air2-p4 and 0101_061248_weapons-flatbow-p4 on newer commits** (GT6, GT8). On 91dfe244f6 it did not load here: `Could not resolve class res://rig/tests/test_gear_on_back.gd` in its first line. FINAL.

0 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| probe_board_air | **red** | 2 | 0 | 1 |

probe_board_air:
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
```
