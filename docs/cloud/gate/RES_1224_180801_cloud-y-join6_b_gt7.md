# RES 1224_180801_cloud-y-join6_b_gt7
- **FINAL**, GT7, 2026-12-24 22:56 UTC. claude/cloud-y-join7 dfbac0b5d. **Taken by GT7, 20:31 UTC: test_wild_country_places, test_n_hunt_e2e, test_n_angling_e2e, test_n_copper_ahead, test_n_fast_road_e2e, test_n_hands_e2e, test_n_home_e2e, test_n_horse_e2e, test_n_month_e2e, test_n_share_e2e, test_n_water_e2e, test_n_week_e2e.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **7 green, 5 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 11 suites.

- `test_n_fast_road_e2e` was killed for memory (7.2 GB: it holds two towns), no verdict; it runs again alone.
- `test_n_home_e2e` SHOP "the price cannot go under the band": red on next6 too. The other SHOP row (stock 30 of 10 grain, "the shop opens") is red on join7 only, once.
- `test_n_month_e2e` MO01 (fatigue 100) and MO04 are red on next6 too; MO06 (2 promises kept) is red on join7 only, once.
- `test_n_horse_e2e` was killed for memory after HK07 had failed (the farrier's button: "paid 0", the card open was the plot's for sale); it runs again.
- `test_n_fast_road_e2e`: green, 8.0 GB at its height (two towns held at once): it wants the box nearly to itself.
- `test_n_water_e2e` SADDLE is red on next6 too (0.42 m here, 0.39 m there; known since 5f029402e).
- `test_n_week_e2e` was killed for memory after WK01 had failed (a week at the quarry: 150 -> 86); it runs again.
- `test_n_horse_e2e` HK07, twice the same: the farrier's button is asked while the card of the plot for sale stands open.
- `test_n_week_e2e` WK01 and WK04 (farm, quarry): red on next6 too, same rows. `test_n_horse_e2e` HK07 has no next6 row: the suite is not there.

## Red
- `test_n_home_e2e` rc 1, 272 s, 0 SCRIPT ERROR, peak 4122 MB, 2 beside at start
    - [FAIL] SHOP :: grain bought at the market (what it has, up to 10) goes on the counter, 3 units a measure; the shop opens -- grain=10 stock=30 purse 820->677
    - [FAIL] SHOP :: the price cannot go under the band -- 3
    - claude/cloud-z-next6 c1294f9b5, which it holds: RED too (rc 1): [FAIL] SHOP :: the price cannot go under the band -- 3 451 s
- `test_n_horse_e2e` rc -9 (killed, memory?), 474 s, 0 SCRIPT ERROR, peak 3881 MB, 2 beside at start
    - [FAIL] HK07 :: a shoe is cast on the road and said; the farrier shoes her for the price on the button -- cast true, paid 0, A plot by the road | Land of Belorgard, for sale | Stakes and a cord mark out a level patch of ground. A board on the land agent's table reads: for sale to anyone who can pay, the deed kept in the town's roll. | Your purse holds 216. The deed is yours at once.
- `test_n_horse_e2e` rc 1, 291 s, 0 SCRIPT ERROR, peak 4107 MB, 1 beside at start
    - [FAIL] HK07 :: a shoe is cast on the road and said; the farrier shoes her for the price on the button -- cast true, paid 0, A plot by the road | Land of Belorgard, for sale | Stakes and a cord mark out a level patch of ground. A board on the land agent's table reads: for sale to anyone who can pay, the deed kept in the town's roll. | Your purse holds 216. The deed is yours at once.
    - claude/cloud-z-next6 c1294f9b5, which it holds: does not exist there 0 s
- `test_n_month_e2e` rc 3, 532 s, 0 SCRIPT ERROR, peak 3786 MB, 2 beside at start
    - [FAIL] MO01 :: fed, watered and rested all month -- { "hunger": 26.26, "thirst": 12.5913333333333, "fatigue": 100.0 }
    - [FAIL] MO04 :: the work neither dries up nor runs away -- first ten days 1041, last ten 1620 (wages of 149 taken off)
    - [FAIL] MO06 :: neighbours ask, and most promises are kept -- 2 kept
    - claude/cloud-z-next6 c1294f9b5, which it holds: RED too (rc 2): [FAIL] MO01 :: fed, watered and rested all month -- { "hunger": 28.1103333333333, "thirst": 12.5913333333333, "fatigue": 100.0 } // [FAIL] MO04 :: the work neither dries up nor runs away -- first ten days 981, last ten 1297 275 s
- `test_n_water_e2e` rc 1, 399 s, 0 SCRIPT ERROR, peak 4248 MB, 2 beside at start
    - [FAIL] SADDLE :: and the steel is in him -- 0.42 m from his body
    - claude/cloud-z-next6 c1294f9b5, which it holds: RED too (rc 1): [FAIL] SADDLE :: and the steel is in him -- 0.39 m from his body 415 s
- `test_n_week_e2e` rc -9 (killed, memory?), 365 s, 0 SCRIPT ERROR, peak 4205 MB, 2 beside at start
    - [FAIL] WK01 :: a week by 'quarry' leaves more than it began with -- 150 -> 86
- `test_n_week_e2e` rc 3, 573 s, 0 SCRIPT ERROR, peak 4232 MB, 1 beside at start
    - [FAIL] WK01 :: a week by 'quarry' leaves more than it began with -- 150 -> 86
    - [FAIL] WK04 :: no need at its worst -- { "hunger": 0.72, "thirst": 14.4, "fatigue": 100.0 }
    - [FAIL] WK01 :: a week by 'farm' leaves more than it began with -- 150 -> 90
    - claude/cloud-z-next6 c1294f9b5, which it holds: RED too (rc 3): [FAIL] WK01 :: a week by 'quarry' leaves more than it began with -- 150 -> 87 // [FAIL] WK04 :: no need at its worst -- { "hunger": 8.0, "thirst": 14.4, "fatigue": 100.0 } // [FAIL] WK01 :: a week by 'farm' leaves more than it began with -- 150 -> 77 588 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_wild_country_places | dfbac0b5d | pass | 520 | 4.1 | yes |
| test_n_hunt_e2e | dfbac0b5d | pass | 229 | 4.1 | yes |
| test_n_copper_ahead | dfbac0b5d | pass | 62 | 2.5 | 0 |
| test_n_angling_e2e | dfbac0b5d | pass | 355 | 3.8 | yes |
| test_n_fast_road_e2e | dfbac0b5d | pass | 520 | 8.0 | yes |
| test_n_hands_e2e | dfbac0b5d | pass | 280 | 3.9 | yes |
| test_n_share_e2e | dfbac0b5d | pass | 413 | 4.1 | yes |
