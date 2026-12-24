# Result 1224_193459_cloud-n-next6_gt5 (partial, 22:15 UTC, by GT5; 6 of 15)
- taken by GT5, 2026-12-24 20:44 UTC
- branch: claude/cloud-n-join7 @ 4496ec14; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_home_land | PASS | 2437 | 4.3 | 0 | 1 |
| test_z_belorgard_fit | **red** (exit 1) | 2414 | 3.8 | 0 | 1 |
| test_out_of_the_water | PASS | 1202 | 3.8 | 0 | 1 |
| test_ws7_economy | PASS | 411 | 4.1 | 0 | 2 |
| test_life_law | PASS | 791 | 3.9 | 0 | 2 |
| test_valley_mounts | **red** (exit 5) | 655 | 4.1 | 0 | 2 |

Still to come: test_valley_mounts_again, test_story_anchor_reach, test_we_roads_e2e, test_we_ice_e2e, test_household_service, test_life_companions, test_save_released_formats, test_town_life_journey, test_inn_hour

### test_z_belorgard_fit: failing lines
```
FAIL FIT1 no two systems share one spot (< 1.0 m)  [rehost:prop:weavers_loom ~ villains:board: 0.99 m]
```

### test_valley_mounts: failing lines
```
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"wall": 676 }
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 100.0
  [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.00, fov +0.0
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 333.2 us, idle 20.2 us, live average 346.5 us
```

## Notes
- test_z_belorgard_fit: one row, FIT1: the weavers' loom and the villains' board stand 0.99 m from each other, 1.0 m is asked. Not seen in any other tree that ran it today (green on 3144d7e6, dfbac0b5, 5a70508b).
- To the same row: dfbac0b5 (cloud-y-join7) has your base c1294f9b5 in it and is green, so it comes with N's or W's work. game/quests/emergent/notice_board_view.gd is among the files that changed; not looked into further.
