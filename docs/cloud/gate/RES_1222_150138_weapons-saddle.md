# Result 1222_150138_weapons-saddle
- branch: claude/prod-weapons-saddle @ 4581162b44b251b6d0ef69372526a5ec2acf5fc6; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 4 jobs on 4 cores; answered by GT3

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_n_water_e2e | PASS 60/60 | 277 | row |
| test_saddle_fight | PASS 114 checks, 0 failed | 31 | direct |
| test_valley_mounts | 99/100: only PERF, timing, no verdict | 244 | row; ridden 100.5 us (bar 100), idle 5.9 us, live average 224.4 us, with 4 jobs on 4 cores |
| test_ride_pose | PASS 37/37 | 5 | row |

- test_valley_mounts PERF is the known load-sensitive budget (GT2 saw it on trial-stage3 cores too; it passed 100/100 on prod-motion-sheathe 51363695 here an hour ago under 3-4 jobs). Judge it on the PC.
- SCRIPT ERROR: 0 in every suite; orphans: none reported.
