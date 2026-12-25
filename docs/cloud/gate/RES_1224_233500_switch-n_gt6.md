# Result 1224_233500_switch-n_gt6 (complete, by GT6)
- branch: claude/cloud-t-switch @ d7bfed25; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **37 pass, 6 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 46

taken by GT6, 23:30 UTC, begun at once: the first twelve, test_n_land_e2e to test_n_tavern_e2e. The rest follows here by dozens; **whoever is free may take from the bottom, test_n_month_e2e upward: name them in your RES.**

From 00:08 UTC on what had not begun runs on claude/pc-country-on 4d04747b (the column "commit" says which). REALM_REGION is unset, so the open country is on. A row marked (country_off) is the same suite on the same sha with REALM_REGION=0.

23:50 UTC, begun as slots come free: test_n_fix_barrel_dog, test_n_weave_e2e, test_n_healer_e2e, test_n_time_e2e, test_n_siege_look_e2e, test_n_cards_e2e, test_n_rv_words_e2e, test_n_rv_plots_e2e, test_n_band_e2e, test_n_audit2_e2e, test_n_fights_e2e, test_n_wading_e2e, test_n_week_e2e

## Whose the reds are
- **test_n_hunt_e2e: THE SWITCH'S** (3 of 6 red with the country on, all green with it off): HU02, HU03, HU04. What the player does works in both: the deer falls, is found and dressed, meat and hide are packed.
  **Likely cause, by reading, no trial: with the country on the test shoots at another kind of herd.** The two deer have the numbers 2^40+96 and +97, and such numbers `wildlife_herds.gd:468` (`add_crossing`) gives only to a herd that trots across the road; with it off they are 127456 and 127457, deer of the valley's own woods. A crossing herd moves and is let go again, so "one less in the count", "hurt it still runs in the list" and "it does not stand there again after a load" are asked of beasts that were never meant to stay. There are fewer beasts about, too: 46 at the first shot against 121, 72 after the load against 114. So first the test should pick a deer of the woods; then it will show whether the game has a fault. What a player should feel: **about half as much game near the town with the country on.**
- **test_n_water_e2e: not the switch's.** The same single row is red with the country off: SADDLE, "and the steel is in him" (0.40 m from his body, 0.30 allowed). It is next6's own fault (b8ece370: 0.46 m, 1224_183201).

00:08 UTC, begun as slots come free: test_n_battle_rest_e2e, test_n_waking_e2e, test_n_fast_road_e2e, test_n_away_markets, test_n_share_unit, test_n_share_e2e, test_n_mixed_week_e2e, test_n_orders_e2e, test_n_bread_eases_e2e, test_n_hands_e2e, test_n_upland_unit, test_n_upland_e2e, test_n_month_e2e
- **test_n_band_e2e: THE SWITCH'S, and most likely the test's alone.** One row of PLACES: 33 of 51 places are "not cleared" with the country on, none of 18 with it off. All 33 are the open country's own (`wc:...`, `wc:sc:...`, `country_...`); the valley's 18 are fine in both. The test compares every place with `v.world.place_clearings` (line 336), which holds the valley's clearings only. Whether the country clears the trees round its own places, this row does not tell; test_wild_scenic_stand ST1 and test_place_bodies_stand BS1 ("no tree through it") ask that, and they are green. The cure for the test: leave ids of the country out here.
- Green with the country on, 22 of the first 25 suites: among them test_n_family_e2e (red on next6 last night, birth and heir too), test_n_week_e2e, test_n_home_e2e.
- **Memory, for T, perf and the lead: test_n_fast_road_e2e is green and peaks at 8.5 GB** (it was killed once at 6.9 GB with two games beside). The others of this list stay between 2.6 and 5.4 GB. It fits T's 8.1 GB from the hamlet to the inn: at a fast journey two worlds seem to stand at once for a moment. That is by the peak alone, the moment itself is not measured. **The switch brings little of it: GT7 measured 8.0 GB for this suite on join7 dfbac0b5, where the country was off by default.**
- **test_n_fights_e2e: CUT at 1800 s, THE SWITCH'S by way of the test; no fault of the game seen.** After BOOT it looks for two toll-takers by walking up and down the *longest* road (`_find_toll_takers`, `best_len`). With the country on that is a country road, far longer than any of the valley's, and in 29 minutes nobody waited there. On next6, without the country, the whole suite took 27 minutes and only one row of CAMP was red (1224_011500), so it is not run again with REALM_REGION=0. Cure for the test: choose among the valley's own roads, or cap the length. **Open question for the game:** do toll-takers wait on the country's roads at all? This run met none. The parley and the camp need no road; they run by themselves (row "only_crag").
- **test_n_upland_unit NAME: THE SWITCH'S; in the played journey nothing of it is to be seen.** With it off the town the Chronicle calls Uloholt bears the signpost's name, Halungard; with it on it stays "Uloholt". The suite boots a bare ValleySession, without a valley, so whatever gives the towns of the country their names when the world is built has not run there. The same story walked, test_n_upland_e2e, is green with the country on. By reading; ask whether anything else in the game reads a town's name from a session before its world stands (the title's journey card, a letter, a price list).
- **test_n_fights_e2e, the part that needs no road (row "only_crag"), is green:** the parley at the lookout and the outlaws' camp, all ten rows, the CAMP rows too that were red on next6.
- **test_n_mixed_week_e2e and test_n_upland_e2e are green** (2012 s and 587 s; upland peaks at 7.7 GB).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_land_e2e | d7bfed25 | pass | 219 | 4.3 | 0 |
| test_n_angling_e2e [--fixed-fps 60] | d7bfed25 | pass | 309 | 4.2 | 0 |
| test_n_hunt_e2e [--fixed-fps 60] | d7bfed25 | **FAIL** rc=3 | 197 | 4.3 | 0 |
| test_n_needs_e2e | d7bfed25 | pass | 243 | 4.2 | 0 |
| test_n_cold_e2e [--fixed-fps 60] | d7bfed25 | pass | 396 | 4.0 | 0 |
| test_n_home_e2e | d7bfed25 | pass | 213 | 4.9 | 0 |
| test_n_home_inside_e2e [--fixed-fps 60] | d7bfed25 | pass | 348 | 4.7 | 0 |
| test_n_water_rules | d7bfed25 | pass | 100 | 4.1 | 0 |
| test_n_water_e2e | d7bfed25 | **FAIL** rc=1 | 388 | 4.6 | 0 |
| test_n_family_unit | d7bfed25 | pass | 108 | 3.7 | 0 |
| test_n_family_e2e | d7bfed25 | pass | 490 | 5.4 | 0 |
| test_n_tavern_e2e [--fixed-fps 60] | d7bfed25 | pass | 269 | 4.4 | 0 |
| test_n_hunt_e2e (country_off) [--fixed-fps 60] | d7bfed25 | pass | 147 | 4.2 | 0 |
| test_n_water_e2e (country_off) | d7bfed25 | **FAIL** rc=1 | 309 | 4.3 | 0 |
| test_n_fix_barrel_dog | d7bfed25 | pass | 169 | 3.9 | 0 |
| test_n_weave_e2e | d7bfed25 | pass | 359 | 5.3 | 0 |
| test_n_healer_e2e | d7bfed25 | pass | 153 | 4.0 | 0 |
| test_n_time_e2e | d7bfed25 | pass | 245 | 4.1 | 0 |
| test_n_siege_look_e2e | d7bfed25 | pass | 131 | 4.2 | 0 |
| test_n_cards_e2e | d7bfed25 | pass | 157 | 3.9 | 0 |
| test_n_rv_words_e2e | d7bfed25 | pass | 422 | 4.0 | 0 |
| test_n_rv_plots_e2e | d7bfed25 | pass | 257 | 4.5 | 0 |
| test_n_band_e2e | d7bfed25 | **FAIL** rc=1 | 319 | 4.0 | 0 |
| test_n_audit2_e2e | 4d04747b | pass | 197 | 4.0 | 0 |
| test_n_fights_e2e | 4d04747b | **CUT at 1801 s** | 1801 | 4.6 | 0 |
| test_n_wading_e2e | 4d04747b | pass | 108 | 3.9 | 0 |
| test_n_week_e2e | 4d04747b | pass | 558 | 4.5 | 0 |
| test_n_band_e2e (country_off) | d7bfed25 | pass | 327 | 4.0 | 0 |
| test_n_battle_rest_e2e | 4d04747b | pass | 133 | 3.9 | 0 |
| test_n_waking_e2e | 4d04747b | pass | 357 | 4.3 | 0 |
| test_n_fast_road_e2e | 4d04747b | pass | 413 | 8.5 | 0 |
| test_n_away_markets | 4d04747b | pass | 38 | 2.6 | 0 |
| test_n_share_unit | 4d04747b | pass | 54 | 2.6 | 0 |
| test_n_share_e2e | 4d04747b | pass | 373 | 4.3 | 0 |
| test_n_mixed_week_e2e [--fixed-fps 60] | 4d04747b | pass | 2012 | 4.6 | 0 |
| test_n_orders_e2e [--fixed-fps 60] | 4d04747b | pass | 161 | 4.2 | 0 |
| test_n_bread_eases_e2e [--fixed-fps 60] | 4d04747b | pass | 155 | 4.1 | 0 |
| test_n_hands_e2e [--fixed-fps 60] | 4d04747b | pass | 217 | 4.2 | 0 |
| test_n_upland_unit | 4d04747b | **FAIL** rc=1 | 86 | 2.8 | 0 |
| test_n_upland_e2e [--fixed-fps 60] | 4d04747b | pass | 587 | 7.7 | 0 |
| test_n_month_e2e [--fixed-fps 60] | 4d04747b | pass | 409 | 4.7 | 0 |
| test_n_fights_e2e (only_crag) | 4d04747b | pass | 203 | 4.1 | 0 |
| test_n_upland_unit (country_off) | 4d04747b | pass | 100 | 2.8 | 0 |

**test_n_hunt_e2e [--fixed-fps 60]** @ d7bfed25 (rc=3, 197 s)
```
  [FAIL] HU02 :: a grazing deer hit once falls, and E dresses it -- 46 beasts; You dress the deer and pack 2 of meat and the hide. Nobody saw. By the Crown's Greenwood it was Cedric of Selibrook's game all the same.
  [FAIL] HU03 :: a deer hit on the run goes on, and falls some way off, where it is found -- 13 m off; You dress the deer and pack 2 of meat and the hide. Nobody saw. By the Crown's Greenwood it was Cedric of Selibrook's game all the same.
  [FAIL] HU04 :: killed, they do not stand there again after a load; their days over, they do -- ["1099511627872", "1099511627873"] of 72 beasts
```

**test_n_water_e2e** @ d7bfed25 (rc=1, 388 s)
```
  [FAIL] SADDLE :: and the steel is in him -- 0.40 m from his body
```

**test_n_water_e2e (country_off)** @ d7bfed25 (rc=1, 309 s)
```
  [FAIL] SADDLE :: and the steel is in him -- 0.34 m from his body
```

**test_n_band_e2e** @ d7bfed25 (rc=1, 319 s)
```
  [FAIL] PLACES :: every place, nest and ground stands where the world cleared for it (51) -- not cleared: ["wc:farmstead:359_-33", "wc:nomad_camp:38_-405", "wc:hanging_tree:-864_343", "wc:tor:334_-513", "wc:barrow:628_174", "wc:hermit_cottage:-624_-571", "wc:fishing_weir:-73_-897", "wc:caravanserai:-515_-40", "wc:sacrificial_altar:947_-53", "wc:gallows_hill:-551_522", "wc:plague_pit:33_490", "wc:mushroom_hollow:826_543", "wc:gibbet_cage:-523_931", "wc:oracle_cave:390_865", "wc:sc:drowned_light:309_99", "wc:sc:moss_king:724_-380", "wc:sc:lace_lady:955_102", "wc:sc:post_office:853_290", "wc:sc:
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

**test_n_fights_e2e** @ 4d04747b (rc=-9, 1801 s)
```
... last lines:
    TOAST [1228.3] The birds have gone to ground, and the cloud piles up. Thunder by noon.
    TOAST [1231.8] The moth roost is close: gloom moths about. Go closer to watch from cover, fight or drive them off.
    TOAST [1245.0] The wind has dropped and the far hills are going grey. Fog soon.
    TOAST [1364.3] The wind has dropped and the far hills are going grey. Fog by noon.
    TOAST [1400.2] You are warm again.
    TOAST [1423.1] The birds fly high again. It will clear by noon.
    TOAST [1439.8] The birds fly high again. It will clear by afternoon.
    TOAST [1590.4] The birds fly high again. It will clear by evening.
    TOAST [1622.7] A grey curtain of rain hangs over the karst spires ahead.
    TOAST [1710.0] White fog lies over the temperate meadow ahead.
    TOAST [1720.6] The wind has dropped and the far hills are going grey. Fog soon.
    TOAST [1740.2] Swallows hunt low over the grass. Rain by evening.
```

**test_n_upland_unit** @ 4d04747b (rc=1, 86 s)
```
  [FAIL] NAME :: the carts' town and the signpost's bear it in a real roster, and the Chronicle's own words are told so -- Uloholt is Uloholt
```
