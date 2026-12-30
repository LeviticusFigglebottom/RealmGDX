# Result 1230_130213_slopes-solve_gt3 (final, 13:39 UTC, by GT3)
- branch: claude/prod-slopes-solve @ 987811f90; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_falls_solve does not load on 987811f903:** it names `RockBody` without the line the others have, `const RockBody := preload("res://world/nature/rock_body.gd")`. `zz_gt3_falls_solve` is the tool with that one line added (my tree only, nothing pushed); its LIST lines follow here.

The tool's own lines ("verdict": "PASS", "sec": 377):
```
FAIL-NOTE round 0 at 298116 ms: 7 held [(-69.5, 11.24955, -174.75), (-68.0, 10.8526, -173.0), (-67.0, 12.13498, -173.0), (-66.5, 11.22138, -171.5), (-65.75, 11.31356, -170.75), (-98.75, 7.304958, -167.25), (-67.0, 2.086241, -164.5)]
LIST [(-69.0, 11.21, -174.5, 0.55), (-95.0, 14.41, -177.5, 0.55), (-95.5, 13.92, -176.5, 0.55), (-67.0, 11.98, -173.0, 0.55), (-66.75, 11.62, -172.25, 0.55), (-101.5, 12.69, -169.5, 0.55), (-98.5, 7.81, -168.0, 0.55), (-98.75, 7.15, -167.25, 0.55), (-93.5, 0.0, -167.0, 0.55), (-95.5, -0.38, -165.75, 0.55), (-95.5, -0.71, -165.25, 0.55), (-66.5, 2.38, -163.75, 0.55), (-69.5, 11.25, -174.75, 0.55), (-68.0, 10.85, -173.0, 0.55), (-67.0, 12.13, -173.0, 0.55), (-66.5, 11.22, -171.5, 0.55), (-65.75, 11.31, -170.75, 0.55), (-98.75, 7.3, -167.25, 0.55), (-67.0, 2.09, -164.5, 0.55)]
FAIL-NOTE round 1 at 373256 ms: 0 held []
LIST [(-69.0, 11.21, -174.5, 0.55), (-95.0, 14.41, -177.5, 0.55), (-95.5, 13.92, -176.5, 0.55), (-67.0, 11.98, -173.0, 0.55), (-66.75, 11.62, -172.25, 0.55), (-101.5, 12.69, -169.5, 0.55), (-98.5, 7.81, -168.0, 0.55), (-98.75, 7.15, -167.25, 0.55), (-93.5, 0.0, -167.0, 0.55), (-95.5, -0.38, -165.75, 0.55), (-95.5, -0.71, -165.25, 0.55), (-66.5, 2.38, -163.75, 0.55), (-69.5, 11.25, -174.75, 0.55), (-68.0, 10.85, -173.0, 0.55), (-67.0, 12.13, -173.0, 0.55), (-66.5, 11.22, -171.5, 0.55), (-65.75, 11.31, -170.75, 0.55), (-98.75, 7.3, -167.25, 0.55), (-67.0, 2.09, -164.5, 0.55)]
test_falls_solve: PASS
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```


1 pass, 1 not; SCRIPT ERROR lines 2; leaks at exit: zz_gt3_falls_solve

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_falls_solve | **red** | 2 | 0 | 2 |
| zz_gt3_falls_solve | PASS | 377 | 5.0 | 1 |

test_falls_solve:
```
SCRIPT ERROR: Parse Error: Identifier "RockBody" not declared in the current scope.
SCRIPT ERROR: Parse Error: Cannot infer the type of "buf" variable because the value doesn't have a set type.
```
