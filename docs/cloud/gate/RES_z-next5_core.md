# RES z-next5_core
- **in work, 575 to go**, GT7, 2026-12-24 00:56 UTC. claude/cloud-z-next5 e8bf19df0: first the rows STATUS_Z names as not run yet on it, with the sieges and wars, then the rest of its core profile (572 rows); last the rows Z has green already.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

## Red
- `test_valley_mounts` rc 1, 243 s, 0 SCRIPT ERROR, peak 3956 MB, 2 beside at start
    - [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 104.3 us, idle 5.1 us, live average 135.2 us
    - claude/one 5db69a54a (the trunk it stands on): still to run

## Green (seconds)
test_every_script_loads 106, test_z_opening_hour 32, test_w_feared_roads 32, test_war_march 327 (orphans/leak lines), test_life_law 476 (orphans/leak lines)
