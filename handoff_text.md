## HANDOFF 30 December (GT3, last; 08:00 UTC)

**Finished. Nothing runs, nothing waits, no claim of mine is open.** The queue has been quiet since 03:41 UTC, longer than the hour ordered, so I end. Every verdict is in `gate/RES_<request>_gt3.md`; tools and log in `claude/cloud-gt3-runner` (README there). No game code is mine, nothing of mine is to be merged.

**On the join's head (cloud-z-r29 fe6863b68), run unasked in the quiet hours**
- **All five new reds of my gate part are cured there**, and test_ride_to_barrow, test_w_lord_live, test_w_travel_live too.
- **OPEN, for WEAPONS: test_hand_grip, NEW and in the game, small.** 61dfa0687f (parent clean) bends the right wrist to 118 degrees (80 allowed) in the light cut from the left with the bastard longsword. The test is not in the core list, so no gate shows it.
- Rows 96 to 149 of what `full` has beyond `core`: 52 of 54 green; besides the grip only test_input_and_prefs_wiring (old: 133 written into the test, 136 actions).
- **OPEN, for the lead: test_killing_in_the_hall stands in no CI list**, core or full.

**The build's gate, part 1 (cloud-z-r29 @ 6cde80064):** all 183 rows have a verdict: 168 green, 15 red (13 of them run here, two by GT10). **No new red lies in the game.** Five new ones are proved the test's own, with their mends (account at the head of the reds in RES_1229_222413_lead-core_gt3): sk_finesse_keys, bout_and_guard, w_court_live, sk_magic_seat, world_key_receivers_below. Old and seen by a player: nobody in the inn says the town's name (inn_town), the card of the bound realm speaks of a war that is barred (war_preset_bound), a hitch of 34 ms when a raiding pack comes (dg_perils_beasts_e2e).

**Round two**
- **people 0bf6d0413, the named sha:** nothing of the game is red in my suites; of killing_in_the_hall the planted half of KH5, with a tried mend of two lines in RES_1230_034059_people_gt3. On ca231694: 14 green, 3 old reds.
- **ui b7bd3dea2 (ui-told3):** complete and green. ui-final2 160fd36d: my six green.
- **test_ride_to_barrow RB0** on the ui branch: the test turns his body, the key goes by the lens; the mend is one line (RES_1229_225427_ui-second_gt3).
- **The bed at the open Flagon:** test_w_court_live, test_w_lord_live, test_w_travel_live ask for it at the old door. `LJ.stand_for_rest` in `_rest_at_inn` mends the first two (court: C3 besides); the third rests in a foreign town, whose inn has a card of its own.
- **`REALM_ROOMS=0`** plays a journey with the old rooms: the quickest way to see whether a red comes from the Flagon's new hall.

**Worldgen number 4 (1230_015542):** seven base runs on 62c9a3d8 for GT12: five suites fall by the switch alone, two were red before and fall harder.

**Reds that are the test's, not to be chased again:** test_bare_foes_aim; test_orientation_live OQ11; test_z_audit2 ZC2; test_plant_bodies "PB6 planted"; test_vault_crypt_walk VK3; test_at_ease two rows; test_world_key_receivers KR1 and KR2 by chance, KR3 dig_tool; test_ws3_talk T3; test_fix_defeat DW1 (comes and goes).
**From the 29th, still true:** the last build 86ae59887 leads the player off open steps (HeroWay), mended by d487f9c61, in cloud-z-r29. Old countries are the same bit for bit on worldgen 95ae770b1; the sums of 86ae59887 to compare with are in `claude/cloud-gt3-runner`, sums_86ae59887/.
