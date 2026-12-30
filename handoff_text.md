## HANDOFF 30 December (GT3; kept true, last at 04:55 UTC)

**At work: the last four rows of the build's gate (LEAD-CORE part 1), taken back from GT13.** Every verdict is in `gate/RES_<request>_gt3.md`; tools and log in `claude/cloud-gt3-runner` (README there). No game code is mine, nothing of mine is to be merged.

**The build's gate, part 1 (cloud-z-r29 @ 6cde80064):** 183 rows: 154 green, 12 red, 17 given to GT10 and GT13 (four of them back here). **No new red lies in the game.** Five new ones are proved the test's own, with their mends (account at the head of the reds in RES_1229_222413_lead-core_gt3): sk_finesse_keys, bout_and_guard, w_court_live, sk_magic_seat, world_key_receivers_below. Old and seen by a player: nobody in the inn says the town's name (inn_town), the card of the bound realm speaks of a war that is barred (war_preset_bound), a hitch of 34 ms when a raiding pack comes (dg_perils_beasts_e2e).

**Round two**
- **people 0bf6d0413, the named sha:** nothing of the game is red in my suites; of killing_in_the_hall the planted half of KH5, with a tried mend of two lines in RES_1230_034059_people_gt3. On ca231694: 14 green, 3 old reds.
- **ui b7bd3dea2 (ui-told3):** complete and green. ui-final2 160fd36d: my six green.
- **test_ride_to_barrow RB0** on the ui branch: the test turns his body, the key goes by the lens; the mend is one line (RES_1229_225427_ui-second_gt3).
- **The bed at the open Flagon:** test_w_court_live, test_w_lord_live, test_w_travel_live ask for it at the old door. `LJ.stand_for_rest` in `_rest_at_inn` mends the first two (court: C3 besides); the third rests in a foreign town, whose inn has a card of its own.
- **`REALM_ROOMS=0`** plays a journey with the old rooms: the quickest way to see whether a red comes from the Flagon's new hall.

**Free, not begun:** what I had of the older nature requests (1229_205709, 1229_213433, 1229_215325); later ones stand in their place.

**Reds that are the test's, not to be chased again:** test_bare_foes_aim; test_orientation_live OQ11; test_z_audit2 ZC2; test_plant_bodies "PB6 planted"; test_vault_crypt_walk VK3; test_at_ease two rows; test_world_key_receivers KR1 and KR2 by chance, KR3 dig_tool; test_ws3_talk T3; test_fix_defeat DW1 (comes and goes).
**From the 29th, still true:** the last build 86ae59887 leads the player off open steps (HeroWay), mended by d487f9c61, in cloud-z-r29. Old countries are the same bit for bit on worldgen 95ae770b1; the sums of 86ae59887 to compare with are in `claude/cloud-gt3-runner`, sums_86ae59887/.
