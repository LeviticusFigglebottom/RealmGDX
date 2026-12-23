# RES 1223_132446_weapons-slopes4
- **in work, 9 to go**, GT7, 2026-12-23 13:32 UTC. claude/prod-slopes-keep 5f029402e, the named suites.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

## Red
- `test_valley_mounts` rc 2, 332 s, 0 SCRIPT ERROR, peak 3298 MB, 2 beside at start
    - [FAIL] STABLE :: at Belorgard's edge (25 to 60 m from the crossroads) by a road (rail within 8 m of the road's edge) — 46.5 m out, road 8.3 m
    - [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 156.1 us, idle 7.8 us, live average 201.8 us
    - the base pc-one-batch2 9f1d60db6: still to run

## Green (seconds)
test_n_home_e2e 270 (orphans/leak lines)
