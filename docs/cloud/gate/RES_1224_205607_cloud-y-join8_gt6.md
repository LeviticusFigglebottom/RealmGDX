# Result 1224_205607_cloud-y-join8_gt6 (complete, by GT6)
- branch: claude/cloud-y-join8 @ 2d5f2a34; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_wild_scenic_stand, test_wild_scenic_lands, test_wild_places_journey, 20:59 UTC. **What is not named here is free.**

**test_wild_scenic_stand, 81 of 91.** No SCRIPT ERROR, never through the floor. The first eleven places or more are fine; two things begin together at `horse_poles` (d8) and hold for the four last places, `horse_poles`, `sky_drum`, `scarecrow_wedding`, `hay_cathedral`:
- **ST3: E does not put him into the saddle any more** ("up false");
- **ST5: F9 is not obeyed.** (Corrected 23:05 UTC: I had written that a load loses the list `used`. It does not. The test empties that list itself before F9, and in these four cases the log has "Journey saved." and never "Journey restored.", so no load took place.) F5, walking and the acts by day and night go on working.
Besides: ST4 `chamois_stair` by night, 2.9 m short with no prompt; ST8 seven forms no horse gets up to.
**The four places alone: 25 of 25 green** (row "only_the_last_four"), so it is not the places. In the long run something happens between `echo_saw` (d8 17:33, green) and `horse_poles` (d8 18:02) after which the mount and F9 stay dead to the end, over four places and two days. Just before it the log has a standstill of 6348 ms at d8 18:02 and the word "You feel ready to grow: 1 focus."; at 18:06 a card is still named as the open panel. **A player would meet this too, after some 25 minutes: a key for loading that does nothing.** Look for a state (a panel, a hold) that is entered there and never left. `living_valley.gd:3911-3923` refuses F9 while a page is open ("Close this first"), which would fit a page left open; that is read from the code, not tried.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_scenic_stand | 2d5f2a34 | **FAIL** rc=1 | 1916 | 4.7 | 0 |
| test_wild_scenic_lands | 2d5f2a34 | pass | 141 | 2.6 | 0 |
| test_wild_places_journey | 2d5f2a34 | pass | 337 | 4.1 | 0 |
| test_wild_scenic_stand (only_the_last_four) | 2d5f2a34 | pass | 532 | 4.3 | 0 |

**test_wild_scenic_stand** @ 2d5f2a34 (rc=1, 1916 s)
```
FAIL ST4 chamois_stair by night  [23:00, 2.9 m short, '', 0 lights]
FAIL ST3 horse_poles in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 horse_poles after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2001, \"safe_passage\": 2004 }", "used": "[\"sc:acorn_bank|deposit\", \"sc:answering_hollow|call\", \"sc:bell_field|ring\", \"sc:chamois_stair|sit\", \"sc:dew_mirror|drink\", \"sc:down_moon|lime\", \"sc:echo_saw|stop\", \"sc:horse_poles|tie\", \"sc:hour_graves|wait\", 
FAIL ST3 sky_drum in the saddle  [up false, rode to 2.9 m, down true, '']
FAIL ST5 sky_drum after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2001, \"safe_passage\": 2004, \"storm_sense\": 2006 }", "used": "[\"sc:sky_drum|question\", \"wc:sc:horse_poles:372_356|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2
FAIL ST3 scarecrow_wedding in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 scarecrow_wedding after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2001, \"safe_passage\": 2004, \"storm_sense\": 2006, \"fair_meeting\": 2006 }", "used": "[\"sc:scarecrow_wedding|toast\", \"wc:sc:sky_drum:197_440|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"cl
FAIL ST3 hay_cathedral in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 hay_cathedral after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2001, \"safe_passage\": 2004, \"storm_sense\": 2006, \"fair_meeting\": 2006 }", "used": "[\"sc:hay_cathedral|fork\", \"wc:sc:scarecrow_wedding:-356_-60|reveal\"]", "place": "{ \"tended_until\": 2012 }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ance
FAIL ST8 a horse gets up to three in four at the least  [["bell_field", "chamois_stair", "letter_trees", "rose_window", "tuning_field", "acorn_bank", "echo_saw"]]
PASS ST6 no SCRIPT ERROR; never through the floor  [0 [] falls 0]
```
