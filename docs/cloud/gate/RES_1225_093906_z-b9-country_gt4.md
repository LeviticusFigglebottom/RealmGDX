# Result 1225_093906_z-b9-country_gt4 (final)
- branch: claude/cloud-z-batch9; run on c9cbc260; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 6 pass, 1 not green; SCRIPT ERROR 0

**test_valley_mounts, 111 of 112: the known row, the cost of a ridden tick** (123.5 us for 100, one job beside it; e6a20152c alone on this box this morning: 124.0). Batch 9's own, no worse than before.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ride_pose | - | PASS | 48 | 3.0 | 0 | - | c9cbc260 |
| test_place_materials | - | PASS | 197 | 3.1 | 0 | - | c9cbc260 |
| test_valley_mounts | - | RED (exit 1) | 281 | 4.4 | 0 | 2829 | c9cbc260 |
| test_country_kept | - | PASS | 654 | 4.7 | 0 | 16969 | c9cbc260 |
| test_we_horse_e2e | - | PASS | 328 | 4.5 | 0 | 1415 | c9cbc260 |
| test_life_companions | - | PASS | 358 | 4.6 | 0 | 1414 | c9cbc260 |
| test_n_hunt_e2e | --fixed-fps 60 | PASS | 309 | 4.5 | 0 | 1415 | c9cbc260 |

test_valley_mounts, the failing lines:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 123.5 us, idle 6.5 us, live average 244.3 us
SUMMARY 111/112
```
