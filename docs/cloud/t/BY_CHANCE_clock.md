# Suites that go red by chance: part `clock`

Work in hand (WIP): rows marked "to come" have not been played after the cure.

| suite, row | how often red, where seen | cause, and how it was shown | G, T or C | cure | runs after the cure | for others |
|---|---|---|---|---|---|---|
| test_settlement_planner, cost | 463, 547, 596 ms of 400 on full boxes, 218 to 239 alone (RES_1230_132037_worldgen_gt4) | a clock on a shared box, the worst world of eight decides | C | the reads of the ground and the spots tried are counted; ms printed | to come | not done on any WORLDGEN branch |
| test_yard_animals GREET | 3 of 9 (RES_1230_idle_z-r29-full_gt13) | the dog walks as it is facing: it left the clear line in an arc, by where the first frames on the real clock had put it (by reading, probe to come) | T | the guest comes from where the dog looks | to come | |
| test_defeat_frame DF3 | 102 to 127 ms of 100 with games beside it, 69 alone | a clock | C | minutes of the Chronicle and saves in one frame are counted | to come | DF6 on claude/prod-perf-wake counts what the wake still owes: keep both |
| test_defeat_frame DF1b | RES_1229_235501_weapons-round2b_gt6 | a watchman's last word, by real seconds | T | e4a023a99a, in the base | to come | |
| test_sleep_frame SF1, SF1b | about every second run | the weather of hours that pass at one go | G | 92cf6851d0 on claude/prod-perf-wake, NOT in the base; no second cure written | not run | join it |
| test_fix_defeat DW1 | about every second run | by day the pack hunts nobody; he came at dusk | T | 8c6b775f26, in the base | to come | |
| test_riding_growers RG1, RG2 | RES_1229_153950_perf-horse_gt8 | what grew at once hung on the speed and cores of the box | T | the kinds are held in the making while they are counted; planted row in every run | to come | |
| test_tpose_detector, planted "thrown as before" | once at cde09a0dbf | the plant's arms reached the limit only just | T | 8e1d793f65, in the base: 112 of 112 bite, 12 to 20 ticks where 3 are asked (probe, 14 moments of 8 people) | to come | |
| test_another_ground | RES_1230_120238_slopes-another-1_gt13 | bodies still in the making at the load are set down at the other journey's spot | G | another lane's: fe47c37e1a (also 606c77ebc3); none written here | not run | |
| test_country_parties CP1 | RES_1229_222413_lead-core_gt8 | three frames of physics can pass in one go before any node's turn: old rows beside today's Chronicle (by reading) | T | waits until the roads have been read | to come | |
| test_road_life_journey RJ5 | RES_1229_222005_perf-road_gt6 | a party that came into being in plain sight was held back for one frame only, then counted as known | G | it waits until he looks away; row RL14b in test_road_life_model | to come | |
| test_road_life_journey RJ20 | clock | two seconds of the wall for what the game's clock does | T | waits by the road's own time | to come | |
| test_sk_finesse FIN9 | RES_1229_222413_lead-core_gt8 | open: he did not get into the saddle | open | the row says why, and he is let finish a blow first | to come | a whistled horse can stop 4.6 m short and stay "called", or give up at 128 m (probe, 2 of 5 and 1 of 5) |
