# Result 0101_idle_sk-after-sweep_gt3 (FINAL, 13:28 UTC, by GT3)
- branch: claude/cloud-sk-after @ 070e4a28f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL for GT3, 2 January, 12:00 UTC: 559 suites, 482 GREEN at the first verdict; every red is explained below.**

## In short (GT3's part; each is told whole further down)

**New in the batch after (red on 070e4a28fa, green on 66d7fd8655 or not in it; before the next join, please):**
1. **CRASH**, Y: PlaceMoment touches freed things and folk, place_moment.gd:374 and :515; the engine aborts when a land is laid anew under a moment (every_place_stands_b, _c), a script error when a save on other ground is opened (another_ground). **Mended by GT4, seen green by GT3 on 2 January: `claude/cloud-gt4-night-cures` 2ec527d7ec; the three suites pass with no SCRIPT ERROR (RES_0102_idle_gt4-night-cures_gt3.md). It is to be joined.**
2. DG, K: a raid on the player's hamlet never ends (dg_alive_raid_e2e, twice).
3. INTERFACE: with the pad seven places of clothes and the chronicle's pages are out of reach in the hub (every_place_page, twice); the hub's tabs jump on the map (hub_window_rule).
4. PEOPLE: the townsman's line about a prophet or driven beasts is empty (living_den); a servant's first goal is somebody else's matter (household_service HS01).
5. W: at the lines before his own besieged town the card says Ulodor, not Belorgard (country_war).
6. QUESTS: may Juta speak unasked in the beggar's first morning? Two instructions meet (own_life_beggar).
7. WORLDGEN: a smith_stock in the middle of a forge yard (quarters); number 5 has it right.
8. Y: words between stars in the moments' lines may not be spoken or captioned (said_gestures).
9. Developer's switch only: save and leave after a trip (continue_there).

**Mends that are not in the tip (Z):** NATURE's field walls where their collision is, 2e5b5608d5 (field_wall); ROOMS' d139848cf4 of 29 December (rooms_kinds_1, _2).

**In preview 2b too (red on 66d7fd8655 as well), a player can meet it:**
- WEAPONS: with the javelin drawn, level or upwards, his own body covers the target, since f86e951499 (aim_clear).
- DUNGEONS: a skeleton on the brink does nothing to him in the water, since bb2f7dfaf9 (barrow_no_standstill); or the test picks another skeleton.
- W, CT: a few doors give "Trade with ..." and not the house's own card (town_near_places).
- SK: nobody speaks of his rotted hand face to face (sk_magic_marks). X, T: Vespera never joins (life_friends). QUESTS: one of two hints of the first line is not told (orientation_card_moves_on).
- WORLDGEN, SLOPES: the land's warmth is 1.8 C off the planner's table (fauna_life, the same five rows).
- ROOMS, QUESTS: can a saved journey that still has the old Flagon go in by its door? (martas_room)

**Red on the tip, in suites that 66d7fd8655 does not have:** INTERFACE: over a fallen man the keys stand on his own things (body_and_chest_pages). W: after a day on the walls the journal does not say that the town holds (siege_newcomer, twice).

**To do at the batch's end:** bake the shipped caches (all miss on this tip); raise the count of settings to 50 in three tests (m6_integrated, l10n_string_table, config_validator_and_calendar_hud); raise the mods' limit of 1024 files (data_packs).

**Everything else that is red** is a test older than the game, a clock on these machines, or known from before, each with its reason below.

---

**Idle work of GT3, behind every request: 350 suites of the CI list on the batch-after tip 070e4a28fa, those without a row in any timed RES page first, then those last run between 22 and 25 December.** Reds are looked at one by one; what is known or a clock under load is said so here.

**test_aim_sound RED, 17 of 19:** AS6, a second 'changed' within ten seconds is heard, where it should not be. The test counts frames (120 and 120) and the sound counts seconds; on a slow machine beside another job those frames last longer than ten seconds. **With --fixed-fps 60 it is GREEN, 19 of 19: the clock, no fault.** Its row in the CI list would do well with that flag.

**test_mud_heard RED, 16 of 17, by one step:** MD1, "others near him tread mud": in four seconds 7 common steps are heard where the row wants 8 (heavy 7 of 4, pulls 14 of 6). It drives its own clock, so it is not the machine. It was all green when it was written (5241b9b752: 21 of 21). For AU: has the pace of a walker, or the cap on sounds at one time, changed?

**test_body_and_chest_pages RED in BP2 alone, 19 of 20, for INTERFACE:** over a fallen outlaw the keys (focus as the page opens, then at most three times right) come to 'Plain tunic'. That is no thing of the dead man's: BP1 lists what lies there and no tunic is in it, so the focus stands among the player's OWN things. The key then takes nothing from the body; all ten things are left. By the mouse all is well (BP3). Either the way right from the money now leads over to his own side, or the page opens there. Not run on an older commit.

**test_pack_whole_e2e RED in PW3 alone (30 of 31), as GT3 reads it the row and not the game:** the prompt at the mouth does name the kind, "An old peat cutting; a den, ...", with a capital, for it begins a line; the row looks for SiteSize.kind_name's a_name with `contains`, which minds the capital. To compare both in small letters would do.

**test_w_road_post_pays RED in RPp alone, its planted fault:** RP1 to RP3, the rows about the game, are green. With the cure taken out the ten days in Free Cities clear 44.7 a day against 26.4, which is less far apart than the row wants. So the game is well; the plant no longer bites hard enough. For W.

(GT9 has 60 of this sweep from its far end, RES_0101_idle_sk-after-sweep_gt9; those are out of GT3's list.)

**test_puzzle_sounds RED in PS3 alone, 4 of 5, for AU:** of the 23 sounds of puzzle_hands.json the one for `wrong` asks for `impact_stone`, and the row does not find it made. `game/audio/sfx/impact_stone.ogg` is in the tree, and people_sounds.json has a row of that name.
**Why:** the row's `_unmade` gives its bank moment_sounds and deed_sounds only, and impact_stone stands in people_sounds.json. So the row is short of a manifest; in the game the sound is there as long as people_sounds is loaded.

**test_curfew_country RED in CC3 and CC1, 2 of 4; as GT3 reads it one cause, and it is the plant:** CC3 plants a stale door, so that the watchman should give up; he comes all the same after 33 s and his card opens. That card is still open when CC1 begins ("after 0 s", with the right answers: fine, bribe, go, run), so no first word is told in CC1's turn. The watch itself does come, and CC2 (he pays, nobody asks again) is green. For X: the plant no longer bites, and CC1 wants the card shut before it starts.

**test_siege_asked ends green, but with 8 SCRIPT ERRORs, for W:** `Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'` at realm_battle.gd:218 (person_of), from siege_command.gd:57 (side), valley_siege.gd:496. The `Chron` is the test's own stand-in for the Chronicle and has no `players()`; siege_command asks for it. The game's Chronicle is not concerned.

**test_siege_newcomer RED in SN4 alone (7 of 8 rows), for W:** after a day on the walls the journal still says "Help Belorgard hold out: man the walls, ..." where "Belorgard holds for today" is wanted. The row also wants the card's `defend` to have been pressed and a battle to have begun, and does not print which of the three failed. **Run once more: the same, so not by chance.**

(test_mornings_upstairs and test_pleas_beside were killed once by the full memory of GT3's machine and run again; that says nothing of the suites.)

**test_field_wall RED, 2 of 4, and for Z the cause: the tip holds the OLDER wall.** On 2e5b5608 the suite is green, and that commit has three things this tip has not: the wall stands round the middle of its cell, where its body is, and not half a metre beside it (`v[i] -= mid`); its stone is warmed (`_warm`: "cold grey ... stood there black"); and the test's own two rows are mended (walls told apart by colour too, the planted fault really turned). The tip has the first WIP (b2b31b7ae2) of field_wall.gd and its test. So not a new fault, but a commit the join has not taken over.

**test_db_lord_fall throws SCRIPT ERRORs, one for each lord, for DUNGEONS: the test is older than the game.** `Invalid access of index '1' on a base object of type: 'Array'` at test_db_lord_fall.gd:214, which reads `h.deeds.boss_slain[1]`. Since 61ceec9f3d ("A lord's fall is told once") the list holds the journal's entry alone when the fall is told on the lord's own card (site_dungeon_story.gd:531), so the page is at [0] there. The rest of LF6 is not reached for these lords, whatever the suite's verdict says.
It had 22 such errors when it was killed at 535 s: it had grown to 8.9 GB, lord by lord, beside one other job. Each `_falls` that breaks off leaves its field standing, which would explain the growth. Not run again until the line is mended.

**19:05 UTC: a second row of 364 suites joins the list, those last run on 29 December.** GT9, GT5 and whoever else helps: take from the far end, as before, and name them in your page.

**test_fauna_ecology_integrated RED in F2.1 alone (25 of 26), the row is old:** it wants exactly 37 biomes, the game has 40 by now and all 40 are valid. Red before, too (75c42e4c).

**test_botany_herbalism_integrated RED in B2.1 alone (24 of 25): the same old count, 37 biomes wanted, 40 there, all valid.** Red before (75c42e4c, 86ae5988).

**test_fauna_life RED in five rows (1975 green), for whoever keeps the land's plan (WORLDGEN, SLOPES); it was green on every page before:**
- frozen and warm: RegionWarmth is up to **1.801 C** off the planner's own table, 0.2 is allowed. The test's own remark says 2.6 m of ground make a tenth of a degree, so somewhere the ground is now some 45 m higher or lower than when the planner drew up its table: something moves the land after that by much more than the hamlets did.
- "this frozen region is one that was given a savanna (else choose another seed for this row)" and the planted fault after it: seed 4's frozen country has no such land any more. The test asks for another seed there, as it says itself.
- highland_cattle drinks at the edge, not in it: one herd stands in the water or too far from it.

**test_every_place_stands_c CRASHES THE GAME (the engine aborts, signal 11), for Y, please first: a place's moment holds things the land has already freed.** Before the crash three SCRIPT ERRORs of the same kind; the crash's own GDScript backtrace ends at place_moment.gd:515, `folks.clear()` in `again()`, called on a freed object.
- `Trying to assign invalid previously freed instance` at place_moment.gd:374 (`gone`, `var n: Node3D = _things[name]`), from again:512, place_moments.gd:186 (_look), :160 (tick), valley_places.gd:1372.
- `Nonexistent function 'clear' in base 'previously freed'` at place_moment.gd:515 (`folks.clear()` in `again`), the same way in.

It comes when the home's land is laid anew under a place with a moment: the land takes the moment's things and its folk with it, and the next `_look` asks `again()` to clear them away. `again` breaks off there, and the moment is not set down anew. An `is_instance_valid` before both would cure the error; whether the moment then comes back is the row to watch. In play this wants a land laid anew while a moment stands, so GT3 cannot say how often it is met.

**The crash comes every time (19:41 UTC):** test_every_place_stands_b run again crashed at the same line after 221 s (signal 11, place_moment.gd:515), beside one other job; _c had crashed before and throws the same errors again in its second run. **Preview 2b (claude/cloud-z-p4-2b) has no place_moment.gd, so it is not concerned; the batch after is.**

**test_country_rim RED and throwing SCRIPT ERRORs (`shape` of a null instance, in the test's own _firm, line 186), known since batch 11's time:** red in the same way, 12 errors, on 75c42e4c and 86ae5988, green on c41e50f6. The neighbouring pages have no or few points to compare with, and the built mesh is "from built" each time. Nothing of this tip's. It has been without an owner for a while; for whoever keeps Belorgard's rim.

**test_town_near_places RED in NPb2 (18 of 19), for W and CT, and it is a player's matter:** in Evebrook five of 43 doors do not open their own card. At the ale hall, the counting house, the company's hall, a town house and a smithy the key says `[@interact] Trade with <somebody>` instead. So a trading keeper (kind "settlement_service") stands nearer to him than the door, and the key is his. It was green on fed5ee5cd (27 December) and before.
**The same picture as test_town_every_house on number 5** (RES_0101_133944_worldgen-k2-p4_gt3: two doors in Draamere, four in Yrestead), so that red is not number 5's own. Since 27 December every place that trades has got its goods and keepers at stalls (6b0a29aea2, 30aaab5835, 142cfb434f); which of them it is GT3 has not run down. 
**21:24 UTC: the named head 66d7fd8655, which preview 2b is built on, HAS IT TOO:** 18 of 19, NPc2 in Fenothas, two of 47 doors (`The Sign of the Shears`, `The Bright Shaving`), the same words. So the three commits named above are not the cause, or not all of it: none of them is in 66d7fd8655. It came between 27 December (fed5ee5cd, green) and that head.

**test_camp_mod_e2e RED in K4, three rows, one cause (26 of 29), for W and the second theme:** the shore asks 13 blades today, the hero gets 4 for his hides, flint and poles, and the rows of the barter are shut after that ("barter:7 (shut)"), so he cannot buy the string of shells. Green on 6cde80064. What the ring gives for his things, or what it asks, has moved; a player of that theme could not finish that errand on that day.

**test_bare_foes_aim RED in nine rows of the staff's spell (24 of 33), old, known, and the TEST's own** (RES_1229_181704_weapons_gt3): a body hit by the spell burns on, which is the health lost "behind the wall", and a caster whose Will is spent casts nothing. The arrows are green. The test still waits for its cure: put the fire out and fill the Will between the shots.

**test_living_den RED in LD09 alone (12 of 13), for PR and PEOPLE:** "a townsman tells of each": asked for the news of a prophet, of beasts driven from their ground and of a nameless shock, the grammar's `rumour.body` gives an EMPTY line for all three. Both events do come in the Chronicle (the other LD09 row is green). The planted row beside it is green only because the lines are empty. Green on 63154ca6c and 6cde8006. Whether a townsman in play then says nothing, or something else in its place, this row does not tell. **On the named head 66d7fd8655 the suite is GREEN, 13 of 13** ("they follow a prophet here now ...", "beasts have come down on belorgard ..."): preview 2b does not have it, the batch after brought it. The two lines still stand in town.json; what changed between the two beside them is dialogue_context.gd (Ctx.fact, Ctx.speaker with the ambitions) and rumour.json.

**test_own_story_frontier RED, and it is the test's WALKER, not the story (for whoever keeps game/tests/stories/story_play_lib.gd):** he sleeps at the Flagon and then does not get out of the upstairs room of the new hall: "STILL UPSTAIRS at (-28.05, 6.76, -19.77)", "WALK stuck". On the tip it happened twice in the first run (OS10 red, he was not there to be spoken to), ten times in the second (OS02 and OS03 red; GT3 stopped it at 54 minutes); on the named head 66d7fd8655 he was stuck ten times as well (OS02, OS03, OS09 red). So the three runs are red in different rows. A player does get out: test_mornings_upstairs, by W, is GREEN on this tip (GT3, 18:28 UTC). _provinces and _dark do not fall into it and are green. The errands' walker had the same fault; its cure would do here. test_living_den is run on the named head too.

**test_creator_journey RED in CJ04 alone (27 of 28), on this tip and on the named head 66d7fd8655 alike:** "the tie has a partner in the settlement". He has one, Marta Quillfeather, to whom he owes 120 coppers, but as a person of the home town she comes with `partner_key` "marta_quillfeather", `source` "own_town" and `partner_id` 0, and the row asks for an id other than 0. So most likely the row is older than that change. For whoever keeps the openings, one look beside it: story_engine.gd:821, story_cast.gd:296 and town_kin.gd:150 still go by `partner_id`, which is 0 for such a partner.

**test_country_war RED in five rows on 070e4a28fa, GREEN 15 of 15 on 66d7fd8655, for W.** The cause is another war, not a broken siege: the Chronicle's library is newer on the tip, and there the player's HOME is besieged as well (Ulodor in the history, Belorgard to the player; on 66d7fd8655 it was not). The test takes the first siege lines it finds (`lines[0]`), which now are the home's, and measures them from the middle of the map, for the home stands in no hamlet's row (CW1, CW7p). CW5: that siege is still on after 60 days.
**One thing in it is a player's matter: at the siege lines before his own town the card says "40 men of the Kingdom of Zanaeholt lie before Ulodor"**, the history's name, where the same siege's news and journal say Belorgard (test_siege_newcomer). And a day's digging there is paid but not seen in the bank (CW2).

**test_cards_keep_their_word RED in CK4 alone (34 of 35), on this tip and on 66d7fd8655 alike:** the hour in the Flagon's kitchen. No minute goes by and nothing is paid, which is what the row sees when the inn's card never opened: the test walks up to the Flagon's door and presses, and behind that door there is now the hall. Another page (the bar's card in the hall) has `act:wash_pots` on it, so the work is there. GT3 takes it for the test's way to the card, not proved. For CT.

**test_continue_there RED in CT4 (two rows) on this tip, GREEN on 66d7fd8655.** CT4 is the trip to the next village with the DEVELOPER's switch: after it "Save and leave" does not bring him to the title, and after Continue he stands in the right place but the keys do nothing. Without the switch (CT3: save, leave, continue) all is green, so a player does not meet it. **Run once more, alone: the same two rows.** "keys false" after Continue, and an Esc that brings no pause menu, look like a card or page that is up in the other village on arrival and takes the keys; not seen which.

**2 January, 00:28 UTC: the third row, 436 suites last run on 30 and 31 December**, without those any page of this tip or of 2b names already. Helpers from the far end, as before.

**test_dg_alive_raid_e2e RED in LOST and WON (four rows) on 070e4a28fa, GREEN 13 of 13 on 66d7fd8655, for DG and the killing lane (K): a raid on the player's hamlet does not come to its end.**
- LOST: left alone, two of the three robbers come to the store, and after 150 s the raid is still on ("... are coming off the road at Thornwick" is still the last word).
- WON: one of three turns on him; the others are struck down, and still the raid is not over, so the stolen food (368) is not put back, nothing is written down and nothing told.
Both look like one robber who never arrives and never leaves, and the raid waits for him. **Run once more on the tip: the same rows, so not by chance.**

**test_settlement_placement RED in two rows on this tip AND on 66d7fd8655, so not the batch after's, for WORLDGEN/CT:** the two faults are
- seed 1, hamlet_1 (hearthfolk, a city): the gate's floor lies 0.12 m off its road at (-59, -700);
- seed 2, hamlet_1 (forgefolk, a town): 4 stalls on the square, 6 are the least for a town;

and the planted well in the middle of the way is no longer caught. It was red on be583258bb before.

**test_settlement_actors: 40 of 41, RED for 2 SCRIPT ERRORs, for N/CT:** `Cannot call method 'get' on a null value` at wild_encounters.gd:1605 (now_min), from TownLife.today, settlement_talk.gd:290 (_decorate, the matter at a grave). The suite talks without a living valley (the host is null), and `TownLife.today(host)` is asked now at every opening. In the game there is a host. One guard in now_min, or a host in the test.

**test_said_gestures RED in SG1, for Y:** in the lines of the moments `*...*` stands for stress or for what is scratched on a thing: `*Odo, if he comes.*`, `*bring bread.*` (sunken_temple, the lead slip), `*nearly*` and `*there*` (geode_grotto, obsidian_quarry, giant_tree). In this game a star means a GESTURE, which is never captioned and which the mouth does not say. In what somebody says aloud ("She died, I was *there*. She's in the yard.", "And not *there*.") the word may go missing; GT3 has not looked at it on the screen. Other marks for these, or plain words.

**test_playtest3_wave2 RED in one row of B1 (16 of 17), on this tip and on 66d7fd8655, for PEOPLE/K:** after a killing in the taproom there are 7 witnesses, nobody sits on calmly, he is an outlaw, but only ONE is in flight or in the fight at that instant. Green on 7a1860f5 and 0e608064 (29 December). Whether the others stand, or go a moment later as Rusk does since 861c5690eb (fetched by somebody who saw it), the row does not tell; it looks at the instant.

**test_prop_collision RED in four rows (41 of 45): OLD**, the same four as on 86ae5988 and 6cde8006 (an earlier page has them, too): 18 grounded props where the test counts 16, and the hunters' trailhead and the tracking blind do not open from 1.5 m beyond their use point.

**test_sk_magic_marks RED in MK11 alone (14 of 15), on this tip and on 66d7fd8655, for SK:** all the numbers of the row are right (trusted less with a rotted hand, 75 of 460 greetings speak of it, the light moves the devout); what fails is the face-to-face part: in 14 meetings over seven days, by the key, NOBODY mentions the hand ("by the interact key: ."). Either the remark has lost its place in the opening to the newer first words (who speaks first, one matter a visit), or the meetings met nobody who would say it. Green on ff682185.

**test_l10n_string_table RED in G05 alone (27 of 28), for Z/INTERFACE: a count to raise.** The game has 50 settings on this tip, the row wants exactly 49; none is missing words. The join brought one setting more than the test knows.

**test_region_safety RED in one clock row of R1 (89 of 90):** after a teleport into the country the loading card came up 747 ms into the hold, 380 to 700 are wanted. Run again with the machine for itself: came up 889 ms into the 9910 ms hold. On the named head 66d7fd8655: 767 ms into a hold of 7020, red as well, so not the batch after's. A number for the owner's machine; he is held and set down on live ground as he should be.

**test_m6_integrated RED in three rows (21343 green): the same count as test_l10n_string_table's G05:** 50 settings instead of 49, 44 a player's own instead of 43, 50 widgets instead of 49. To be raised with it.

**test_db_pool_exit RED in its planted row PP1 alone: OLD**, red on 86ae59887d, 6cde800646 and 5148b121 as well. Every pool can be left (PX1 to PX3 green); only the old fault, put back on purpose, holds him no longer.

**test_db_trophy RED in TR9 pillar_troll alone (59 of 60), for DUNGEONS: the row is older than a851b12249** ("What a lord said alive is taken back when he falls"). The line that the tusk is left IS taken back when he takes it, as the row wants; but the list now holds the troll's three sentences of the fight as well, which that commit takes back too, and the row allows exactly one. It should look for the line about the tusk, not for a list of one.

**test_rooms_kinds_1 RED in four rows of 80 (mine_head 1; hold_store 1, 2, 3): OLD, and for ROOMS and Z: the mend is not in the tip.** The same four rows, word for word, on 6cde8006, 5a69baf9 and f0ab6fae; GREEN on d139848cf4 (29 December, "Rooms: no lamp lower than 2.1 m where one walks; the keep's table by the fire ..."), and that commit is not an ancestor of 070e4a28fa.

**test_rooms_kinds_2:** its red is the known one, see its line below; green on d405dc5f and 6b9ea102, like kinds_1 a mend that is not here.

**test_country_rumours RED in KR1, its first step, on this tip and on 66d7fd8655, and as GT3 reads it the test's:** the talk with Marta does open on each of the 14 days (the line "no talk with her" never comes), but `_ask` presses only a button `topic:rumours` on the first page, and since PEOPLE's menu her questions stand behind `menu:more`. So nothing is asked and nothing heard. test_rumours_journey, which follows a rumour too, was GREEN on a base with the new menu (RES_0101_095507). The cure is one more press, as for the teachers (TL2, TL6). Until then the rest of KR, the way out to the place, is played by nobody.

**test_barrow_road RED in five rows (10 of 15), a measure of how hard the first barrow is, red on other pages for days; the numbers on 070e4a28fa, seeds 11 to 13, for DUNGEONS:**

| bot | came before the lord | slew him | falls in 3 journeys | falls to a blow nobody told of |
|---|---|---|---|---|
| novice | 3 of 3 | 0 (each gave up after five falls) | 15 | not asked |
| careful | 3 of 3 | 2 | 8 (at most one is wanted) | 0 |
| steady | 3 of 3 | 1 | 8 (at most one is wanted) | 0 |

The novice's way back takes 10 to 46 s; BR4's red is the last fall alone, after which nobody goes back (-1).

**test_config_live_wave7b_gameplay_rules RED in one check of 33, for QUESTS/INTERFACE:** the journal's card of the opening line should say more with the hints on `full` than on `light` (`detailed_hints`, `objective_detail`). Since ea5f3dfbf1 (31 December, "Wilkin's Wagon" in place of The Road In) JournalChronicleModel.orientation_card() has neither: `off` still leaves the aim out, but `full` and `light` are the same there. Either the card gets its longer words, or the row goes with the old opening.

**test_dg_bodies_b RED in BB6 three times (drowned_village, bandit_camp, smugglers_cove): the clock, no verdict.** The triangles are in their budget, the making takes 2690, 3146 and 2735 ms where 2500 are allowed, beside two other suites. Other pages have the same row red for the same reason with other bodies each time. Not repeated alone; the owner's machine can tell.

**test_barrow_no_standstill RED in ST2b (8 of 9), on this tip and on 66d7fd8655 to the last figure, so not by chance, and in preview 2b; for DUNGEONS and whoever keeps the foes' brains:** the player stands in the barrow's water at (8180.4, 0.8, -2.9), a skeleton 1.7 m off on the brink 0.7 m above him. In 12 s it begins no blow and does not come down. So there is a place in the first barrow where a player can stand before a foe that does nothing. It was green when the repair was made (38659a5670, 22 December).

**Where it came in, by seven runs: bb2f7dfaf9 (31 December, "the halls and the king's barrow, by DB's join on batch 11", c5925e6c21).** On ee23551d31, the commit before it, the same skeleton at the same spot strikes after 0.1 s; on the join not at all in 12 s. The join brought 30 December's new barrow. Two readings, neither proved: the foes' way of striking down at somebody in the water changed; or the test takes the last skeleton of the barrow's list, and that one is another now (a king's man, say, who lies still until his lord is up). The second would be the test's.

**test_household_service RED, for PR and PEOPLE. Both runs broke off after the second row (SCRIPT ERROR in the test, line 161: the day's work is empty) and GT3 stopped them; HS03 and on are not played.**
- **HS02, on this tip and on 66d7fd8655:** a guard of a household asks his superior, Torwald Reed, for the day's work, and gets Goodman Tull's matter with the capital instead ("Hear what Goodman Tull has to say, on the green ..."); no work is written down. The test presses an answer by its number in the whole list (21 and 22 answers), and the menu shows only some of them, so it may well have pressed another one. GT3 has not seen which. If he was really asked for work, a player in service gets none.
- **HS01, on this tip alone:** the goal on the screen is "Thora of Coramund wants a word with you." where on 66d7fd8655 it is "Ask Torwald Reed for the day's work." Somebody else's matter now takes the first goal of a journey in service.

**test_onward_villages RED in VW2.a and VW2.b (24 of 26), for Y/WILD; a journey to other villages with the DEVELOPER's switch.** Nobody of the home town is met there ("met []"), so what the row is named for holds. It also wants as many people to stand in the village as at home, and no mount's prompt there; one of these two no longer holds, and the row does not print which. On 66d7fd8655 the same two rows are red, so the batch after did not bring it.

**test_creatures RED in 16 rows of 1531, all from seven creatures, for CREATURES:** bone_coyote, charcoal_outlaws, dust_devil, giant_scorpion, harpy_flock, satyr_band, vrykolakas. Each fails BUILD and MIRROR (something in the middle stands 0.6 to 27 voxels off centre), none is baked from its present data (BAKED, `tools/creatures/bake_creatures.gd`), and a pot of the charcoal burners hangs 257 mm in the ground at rest. The other 201 kinds are in order. No bake of these seven is in the tree. wilds.json's `since` names all seven for country 6, a number no journey has yet, so a player should not meet those.

**test_biome_fauna RED in one row, for NATURE/WE, most likely the row:** "a squirrel herd bolts 4.4 m from a sprinting viewer", more than 5 m is wanted. The test takes the first herd on the ground it meets, and that is squirrels now; they do run, on good ground, but not as far as a deer. Either the bound goes by the kind, or the test asks for a larger beast.

**2 January, 05:28 UTC: the fourth and last row, 304 suites that ran on other branches on 1 January but on no page of this tip or of 2b.** With it the whole CI list has been on 070e4a28fa or 2b once. Helpers from the far end, as before.

**test_another_ground GREEN but with a SCRIPT ERROR, for Y: the freed things of a moment once more, by a second way in.** `Trying to assign invalid previously freed instance` at place_moment.gd:374 (`gone`), this time from place_moments.gd:353 (`drop`) and :183 (_look), not from `again`. It comes where a journey is opened inside another one whose home lies on other ground. So the cure belongs into `gone` itself (and before `folks.clear()`), not only into `again`; and this way in, one save opened while another is played, is a player's. See test_every_place_stands_b and _c: there the same thing ends in a crash.

**test_country_parties RED, in two different ways, for U/W:**
- On this tip CP1 and CP2: in ten days only 2 of the Chronicle's parties are under way in the country, 1 of them between two of its towns, none of it told wrongly; so there is nobody to ride up to, and the rest is not played. In this tip's history the home town is under siege beside two others (test_country_war); GT3 takes the empty roads to be that, not proved.
- On 66d7fd8655 CP1 alone: 3 parties, two of them told the wrong way round ("Belorgard" to "Belunford" for Belunford to Belorgard). That one is known and turns from run to run; CP2 to CP5 green there.

**test_own_life_beggar RED in OU2 alone (6 of 7), for QUESTS/PEOPLE: two words of 31 December and 1 January meet.** The row wants that nobody calls to him and no talk opens by itself where he stands by Marta, Ser Aldric or Maud. None of the three calls. But Juta, from the next step, opens the talk of the beggar's first morning ("It's only me, Juta. I have the next step down. ..."), which 166bd05b0b brought "by the lead's word". The text reads as it should. So either the row leaves out his own people, or that talk waits until the player is asked; the row was made after the owner's word of 31 December, so whoever decides should know both. On 66d7fd8655, without that first morning, the suite is GREEN.

**test_life_friends RED in FA4 and CR12 (8 of 10), on this tip and on 66d7fd8655 alike, for X/T; whether game or test is open:** the thief among his friends, Vespera, never stands beside him ("no body of comp_vespera yet", eight times), so nobody approves of the theft; the SCRIPT ERROR (line 339) is the test asking for a wish of somebody who is not there. Another page shows why she may not come: a newcomer is refused with "Vespera has not taken your measure yet: hear her out.", so she has to be heard before she can be asked along, and this test asks at once. But that rule is of 22 December (04ead4dae2) and the suite was green on 24 December, so something after that keeps her away. Lyra's half of FA4, who objects, is right.

**test_orientation_card_moves_on RED in OM6 alone (4 of 5), on this tip and on 66d7fd8655 alike, for QUESTS:** four facts of the first line are set at once (heard, yes, gorm, tally). Two cards are wanted, one after the other, for `para.gorm` and `para.tally`; only ONE comes: "Wilkin is not here. They sent him down Hollowbone Barrow on a rope, two nights ago." That is the second. The FIRST is not told: "Gorm Ironhand is dead. There is a wagon at the back of the camp." Either a newer word takes the place of one that still waits, or this one is left out on purpose since he sees it himself; then the row wants one card. Green on a676663a and ce061826 (31 December).

**test_every_place_page RED in three of 393 on 070e4a28fa, GREEN 393 of 393 on 66d7fd8655, for INTERFACE: with the pad some things in the valley's hub cannot be reached, at the ordinary size (text 1.00, 1600 x 900):**
- hub / inventory: seven places of the worn clothes are reached by no press of the d-pad: head, coat, cloak, shirt, legs, armour, charm (InventorySplit/WornColumn/WornRow/Places0);
- hub / chronicle: the rows 6 to 11 of the left folio and both buttons that turn it, "< Back" and "On >";
- at text 1.75 on 914 x 514, hub / journal: the page opens with the focus nowhere.
The same pages at the inn and in the vault are green. **Run once more on the tip: inventory and chronicle red again, so not by chance.**

**test_mouse_every_page_inn and _hamlet RED in two rows each (75 of 77, 73 of 75), the inn on 66d7fd8655 alike, for INTERFACE: the test's words.** "a click on 'nothing' puts it away (not there)", at a patron's and at a villager's talk: `way_out` (tests/ui/mouse_reach_audit.gd:349) looks for a button with Close, Leave, Farewell, Resume, Back, Done or Later, and the new menu says "I'll go.", "I'll leave you in peace." and "Goodbye.". The row with the id `farewell` is there in all three. Ask for the id, or add the words. All other pages of the inn and the hamlet can be worked with the mouse.

**test_martas_room RED by a SCRIPT ERROR on this tip and on 66d7fd8655 alike, for QUESTS/ROOMS:** the only suite that still sets `RoomsSwitch.new_journeys = OLD`, the Flagon as a room behind its door. At seven in the evening he presses the key at that door and is still outside when the test stops waiting (line 76: the world is the valley, no inn came); MR6, before it, is green, the rest is not played. Green on cfab5336f (31 December), red since 76dd2bb5 and 7c55e52c. New journeys have the hall, so a new player does not meet it. **Open, and worth one look: whether somebody whose saved journey still has the old Flagon can go in by its door.** If no journey has it any more, the suite can go. (Another page, on 7250ded8, has the same: the suite is about the old room, which wants `FD.as_before()`.)

**test_input_prompt_words RED in IW1, IW3, IW4, IW5 (5 of 9): known, one cause, the test's** (another page has it on f20781d5): the new hall's doorway stands open, so no prompt comes up at the Flagon's door, and the four rows read that one. The signs, the toast and the codex show the bound key and the pad's buttons rightly in the same run. Another thing with a prompt would do.

**test_defeat_frame RED in DF1b alone (20 of 21), for T: the row that goes by chance, two more things in it that go by seconds of play.** The two saves it compares differ in (1) PLYR/0/notice_feed, `shown_ms` of one notice, by 4 ms, and (2) LAIR/255/wild_places, where one run has heard a tale of the millpond's reeds (`mo_tale`) and the other not. 68c093228a took out what a passer-by told him; these two want the same. Nothing of the defeat itself differs.

**test_mouse_every_page (the valley) RED in four rows (493 of 497), on this tip and on 66d7fd8655 alike, for INTERFACE: the test's words again.** Two are the talk's "Goodbye." (see _inn and _hamlet). The other two are the start choice: since Wilkin's Wagon it is a card to read with ONE plaque (valley_orientation.gd:1651) whose words `way_out` does not know, and once it has been read it is not offered a second time, so at text 1.75 "it opens" fails. Everything else in the valley can be worked with the mouse, at both sizes.

**test_hub_window_rule RED in four rows (54 of 58) on 070e4a28fa, GREEN on 66d7fd8655, for INTERFACE:** the tabs jump when he turns to the map, at all four sizes: page turner at (162, 72) instead of (312, 100), the other at (1165, 36) instead of (865, 36). 9dd98b1cd8 (30 December) had set them still. Red already on f1b8d51e5d ("the book's head in one row of seven words"), which is in this tip and not in 66d7fd8655. GT3 would look there for the pad's lost places as well (test_every_place_page: inventory, chronicle); that link is a guess.

**test_cloak_falls RED in CF7 twice (the walk: the cloth slants 16.9 degrees): known and ACCEPTED**, the lane's own commit 420af9494a says so: "the walk's slant is red and was seen and accepted, the line stands".

**test_first_looks RED:** FL1, which SK's own request (0101_135755) lists as known on this sha.

**test_m7_structures_integrated RED in M6 alone: old and known** (culture=hearthfolk mapped=fjordfolk; see RES_0101_120821_weapons-all-p4_gt3).

**test_place_bodies_walk RED in four rows (639 of 643):** three are the frozen ship's, known, for Y (he does not get in by her way; the same figures on c608a1ef and 662c16fb). **The fourth, PW6 fishing_weir, for NATURE and Y, is on other pages too** (c667554d, "2.3 m short, no words on the key"): where the land falls away he comes up to the weir's place for `act:help` only as far as (0.0, -0.5, 7.2). NATURE's own 5502918e24 ("WIP the weir: no earth is worn where the land falls away", on claude/prod-nature-join) is not in this tip.

**test_msaa_told RED in MS2 by its list alone, known, for PERF/INTERFACE:** the list `OWN` (test_msaa_told.gd:9) has three views of their own and the tree has a fourth, res://ui/items/thing_stage.gd, the little stage on which a thing is shown (explained on an earlier page, for 5bcb882d). One name to add.

**test_overhaul_p2_perf_and_viewmodel RED in one row (165 of 166): old, on every branch:** dll.realm_voxel_bin_mirror_identical, the committed copy of the Windows library in game_bin is older than the one in game/bin.

**test_quarters RED in one row, for WORLDGEN/CT:** seed 1, hamlet_5, quarter q0: in the middle of a `forge_yard` stands a `smith_stock` and not the forge yard's own thing. GREEN on 66d7fd8655, and for GT3 on fdab99e197, number 5 of yesterday: the batch after brought it, and number 5 has it right.

**test_place_bodies RED in PB2 twice (929 of 931): the clock, no verdict,** as on other pages: plague_village 2550 ms, cliff_dwellings 2608 and 4522 ms to be made where 2500 are allowed, beside two other suites. The sizes are within their bounds.

**test_site_presets RED in P6a: known** (made_bearers_fire_1 stands in a barrow it does not fit; red on 5c687ddab0 as well, RES_0101_131224_dungeons-truth-alone2_gt3).

**test_night_in_the_hall RED in one row of NH1 (19 of 20), for T: the row is older than the long days.** The card's "until dusk" brings 20:00 where the row wants 18:00. Since 188f75d23b ("field, well, bells and the wait card by the sun"), which 66d7fd8655 has not, the card's dusk is that of the season (valley_rest.gd:75, `dusk_minute()`). All the nights are green: a bed at the bar, mended at seven, down the stair and out at the door by W.

**test_bow_on_his_back RED in BB1 and BB2: old, the same two rows and figures as on fab4e31a** (the shortbow with a crossbow on his back: 4.7 degrees off the shot, 6.2 elsewhere; upper_arm_r), for WEAPONS/MOTION.

**test_n_fights_e2e (53 minutes, whole) 26 of 27, RED in the first row of PARLEY alone, which has stood so on other pages** and turns with the seed (the part crag by itself is green): on the path up, the camp's men do not see him ("0 roused"). All that follows is right: the chief's card by E, nobody strikes him while it is open, the camp keeps to its camp after. For N, if the seeing is meant to hold on every seed.

**test_country_plants RED in two rows, known since batch 11, for NATURE/WILDS:** only in a journey saved on 24 December. The newer place `country_pack_earths` is laid where that journey's plants already stand: seed 1 a young beech and rocks (the same two, to the decimetre, as on fab4e31a8e), and on seed 2 six plants round (27.6, -432.9) in the same way. New journeys on both seeds are clean.

**test_ai_round_three RED in its clock row R3-PERF-02 alone: p95 6.227 ms, 4 is asked.** A number: the cloud's machines never hold it, on the base either (RES_0101_112558_weapons-waster2-p4_gt3).

**test_config_validator_and_calendar_hud RED in G01 alone (27 of 28): the count of settings once more** (50 in all, 44 a player's own; this row still wants 47 and 41, line 85, so it was missed the last times too), with test_m6_integrated and test_l10n_string_table the third test to raise.

**test_data_packs RED in five rows (568 of 573), two causes, for Z and PERF:**
- four rows, `identity.blank_pack_*`: **the game has outgrown a limit of the mods.** data/packs/registries.json:6 allows a pack 1024 data files; the game has 1185 open ones now, so the test's pack that lies over all of them is refused ("more than 1024 data files"). On 66d7fd8655 it is so too, with 1047 files. No mod of ordinary size meets it. Raise the limit, or let the test lay fewer.
- `cache.no_pack_still_hits_the_shipped_files`: for the default inn no shipped cache is found (inn=''), so that room would be built anew where it is asked for. This one is the batch after's: on 66d7fd8655 it is green (569 of 573). The name of every shipped cache (17 craft, and dungeon, field, terrain) holds the key of the generators' data (shipped_cache: file_name), so on this tip ALL of them miss, and everything is made anew at the first start. They are always baked on a batch's last head (9826e72a17 for the one before), so this is the reminder and not a fault: **bake them before the next preview.**

**test_aim_clear RED in four rows (47 of 51) on this tip AND on 66d7fd8655, so in preview 2b, for WEAPONS/MOTION:** with the javelin drawn at somebody 15 m off, level or 15 degrees up, his own body stands before the target, at full draw (AC1) and in 41 of 41 looks until the throw is there (AC2); the crosshair itself is right (0.0 degrees). Downwards it is clear. Green on 32988dd258 (30 December). **Where it came in, by nine runs over the 192 commits between: f86e951499 (30 December, "Batch 11: CREATURES' beasts", 3a7d33c097).** On 700c24c30f, the commit before it, the javelin is clear in every direction. That join brought the lens for big foes and with it HeroFraming ("the whole man with ground under his feet, his head about the middle"), which player_controller.gd:2132 leaves out only where the profile is `aim`. Read, not proved: if the drawn javelin does not count as `aim` there, the new framing lifts him into the line to his mark.

**test_backlog_pois_integrated RED in P9 alone (36 of 37): old,** red on 86ae5988, 75c42e4c and 32988dd2 as well: the lint for var_to_bytes finds it in a test script of the same folder, test_dg_bodies_steep.gd:49.

500 pass, 108 not; SCRIPT ERROR lines 58; leaks at exit: test_ai_round_three, test_aim_clear, test_aim_clear.on_66d7fd8655, test_arrival_truth, test_bank_and_collector, test_biome_fauna, test_bodies_one_a_look, test_border_walk, test_border_walk_1, test_border_walk_3.again, test_bout_and_guard, test_bow_on_his_back, test_collector_absent, test_config_live_wave7b_gameplay_rules, test_config_live_wave7b_gameplay_rules.on_66d7fd8655, test_country_companion, test_country_elders, test_country_fight, test_country_horse, test_country_kept, test_country_night, test_country_rim, test_country_spell, test_country_war, test_country_war.on_66d7fd8655, test_country_year, test_crime_seen, test_curfew_country, test_days_pass, test_db_loot_reach, test_db_posts_e2e, test_db_save_worst, test_dg_alive_raid_e2e, test_dg_alive_raid_e2e.on_66d7fd8655, test_dg_alive_raid_e2e.once_more, test_enlist_fell, test_errand_met, test_every_card, test_every_place_page, test_every_place_page.on_66d7fd8655, test_fix_forge, test_free_cities, test_gauge_depth, test_getting_on, test_grounded_props, test_kin_greets, test_land_horn, test_land_kin, test_land_live, test_land_traces, test_life_companion_falls, test_life_companions, test_life_factions, test_life_friends, test_life_friends.on_66d7fd8655, test_life_house_outside, test_life_lock_purse, test_life_skills, test_living_den, test_living_den.on_66d7fd8655, test_m6_integrated, test_magic_on_the_fallen, test_mornings_upstairs.again, test_mouse_every_page.on_66d7fd8655, test_n_country_family_e2e, test_n_fights_e2e, test_n_fix_barrel_dog, test_n_heirs_e2e, test_n_home_inside_e2e, test_n_home_pen_e2e, test_n_own_bar, test_near_miss, test_orientation_card_moves_on.on_66d7fd8655, test_own_life_beggar, test_own_life_beggar.on_66d7fd8655, test_own_story, test_own_story_dark, test_own_story_frontier, test_own_story_frontier.on_66d7fd8655, test_own_story_provinces, test_pages_after_load, test_place_book, test_pleas_beside.again, test_pleas_play_2, test_pledge_live, test_prop_collision, test_q6_morning_errand, test_quick_save_behind_play, test_realm_news_e2e, test_region_ride, test_region_safety, test_region_safety.alone, test_region_safety.on_66d7fd8655, test_siege_newcomer, test_siege_newcomer.once_more, test_sit_in_inns, test_sk_acts, test_sk_acts_rules, test_sk_magic_hallowed, test_sk_magic_marks.on_66d7fd8655, test_sk_magic_saves, test_sk_magic_temper_live, test_stop_and_ask_once, test_text_fit_largest, test_town_near_places, test_town_near_places.on_66d7fd8655, test_town_sights_walk_dark, test_w_coin_ends_live, test_w_day_enough_live, test_we_saddle_quiet, test_world_key_receivers, test_world_key_receivers_below, test_world_key_receivers_saddle

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| lint_player_singleton | PASS | 2 | 0 | 1 |
| test_actor_fade_and_stick | PASS | 55 | 3.6 | 2 |
| test_ai_round_three | **red** | 256 | 5.1 | 1 |
| test_aim_clear | **red** | 351 | 5.2 | 1 |
| test_aim_clear.on_66d7fd8655 | **red** | 304 | 5.0 | 1 |
| test_aim_sound | **red** | 206 | 5.0 | 1 |
| test_aim_sound.fixed_fps_60 | PASS | 160 | 4.9 | 1 |
| test_aldric_sweep | PASS | 204 | 4.9 | 1 |
| test_all_31_models_multi_theme_and_l10n | PASS | 63 | 3.7 | 1 |
| test_alpine_hospice_integrated | PASS | 88 | 3.7 | 2 |
| test_amber_coral_integrated | PASS | 70 | 3.7 | 1 |
| test_ambitions | PASS | 95 | 3.6 | 2 |
| test_anim_events | PASS | 59 | 3.7 | 2 |
| test_another_ground | PASS | 267 | 5.4 | 1 |
| test_arcane_academy_integrated | PASS | 73 | 3.7 | 1 |
| test_archaeology_integrated | PASS | 69 | 3.6 | 2 |
| test_archery_militia_integrated | PASS | 75 | 3.7 | 2 |
| test_arm_clear | PASS | 63 | 3.7 | 2 |
| test_arrival_card.again | PASS | 48 | 3.6 | 1 |
| test_arrival_truth | PASS | 317 | 5.5 | 1 |
| test_arrival_view | PASS | 326 | 6.7 | 0 |
| test_astronomy_omens_integrated | PASS | 76 | 3.7 | 2 |
| test_atlas_sheet | PASS | 57 | 3.5 | 2 |
| test_attribution | PASS | 64 | 3.6 | 2 |
| test_audio_bank | PASS | 58 | 3.7 | 1 |
| test_audio_buses | PASS | 70 | 3.6 | 1 |
| test_audio_pack_146 | PASS | 52 | 3.7 | 1 |
| test_audit11_fixes | PASS | 54 | 3.5 | 1 |
| test_backlog_pois_integrated | **red** | 129 | 3.7 | 1 |
| test_balance_telemetry | PASS | 2 | 0 | 1 |
| test_band_view_asks | PASS | 61 | 3.6 | 1 |
| test_bandit_captain_notice | PASS | 53 | 3.6 | 2 |
| test_bank_and_collector | PASS | 1062 | 5.6 | 1 |
| test_bare_foes_aim | **red** | 242 | 4.8 | 2 |
| test_barrow_by_world | PASS | 79 | 4.0 | 2 |
| test_barrow_end | PASS | 179 | 5.1 | 1 |
| test_barrow_halls | PASS | 396 | 4.2 | 1 |
| test_barrow_keeps_him | PASS | 461 | 4.8 | 1 |
| test_barrow_mouth | PASS | 259 | 5.2 | 1 |
| test_barrow_no_standstill | **red** | 137 | 4.8 | 1 |
| test_barrow_no_standstill.on_66d7fd8655 | **red** | 129 | 4.5 | 1 |
| test_barrow_no_standstill.once_more | **red** | 143 | 4.9 | 1 |
| test_barrow_pieces | PASS | 73 | 3.8 | 2 |
| test_barrow_road | **red** | 1798 | 4.5 | 1 |
| test_barrow_ways_round | PASS | 312 | 4.0 | 2 |
| test_beast_hunt | PASS | 143 | 4.4 | 2 |
| test_beast_lairs | PASS | 67 | 3.6 | 2 |
| test_beast_places | PASS | 92 | 3.6 | 2 |
| test_beast_tracks | PASS | 51 | 3.6 | 2 |
| test_beast_warns | PASS | 56 | 3.6 | 1 |
| test_bestiary_integrated | PASS | 67 | 3.6 | 2 |
| test_biome_fauna | **red** | 181 | 4.6 | 1 |
| test_biome_looks | PASS | 130 | 3.7 | 2 |
| test_blood | PASS | 50 | 3.6 | 1 |
| test_bodies_one_a_look | PASS | 72 | 3.7 | 1 |
| test_body_and_chest_pages | **red** | 159 | 4.8 | 1 |
| test_body_rules | PASS | 63 | 3.6 | 1 |
| test_boles | PASS | 55 | 3.6 | 1 |
| test_book_head | PASS | 199 | 4.9 | 1 |
| test_border_walk | PASS | 844 | 5.9 | 1 |
| test_border_walk_1 | PASS | 335 | 5.5 | 1 |
| test_border_walk_3.again | PASS | 304 | 5.6 | 1 |
| test_boss_encounters_integrated | PASS | 75 | 3.6 | 2 |
| test_boss_signs | PASS | 46 | 3.5 | 2 |
| test_botanical_orangeries_integrated | PASS | 72 | 3.7 | 2 |
| test_botany_herbalism_integrated | **red** | 68 | 3.7 | 2 |
| test_bout_and_guard | PASS | 229 | 5.2 | 1 |
| test_bow_draw | PASS | 79 | 4.0 | 1 |
| test_bow_draw_pose | PASS | 45 | 3.5 | 2 |
| test_bow_in_play | PASS | 257 | 4.9 | 1 |
| test_bow_on_his_back | **red** | 263 | 5.2 | 1 |
| test_brawl_cost | PASS | 84 | 5.7 | 1 |
| test_bubble_npc_ai_integrated | PASS | 49 | 3.6 | 2 |
| test_built_waters | PASS | 56 | 3.7 | 1 |
| test_buon_fresco_integrated | PASS | 87 | 3.7 | 2 |
| test_cadastral_domesday_integrated | PASS | 70 | 3.7 | 2 |
| test_calendar_and_console | PASS | 46 | 3.6 | 1 |
| test_camera_lock_mouse | PASS | 49 | 3.6 | 2 |
| test_camp_e2e | PASS | 474 | 4.7 | 2 |
| test_camp_ground | PASS | 262 | 6.2 | 1 |
| test_camp_mod_e2e | **red** | 337 | 4.3 | 2 |
| test_camp_no_trap | PASS | 386 | 4.5 | 1 |
| test_camp_pay_e2e | PASS | 405 | 4.4 | 1 |
| test_camp_wild_e2e | PASS | 382 | 4.6 | 1 |
| test_campcraft_hearth_integrated | PASS | 57 | 3.6 | 2 |
| test_canal_locks_integrated | PASS | 91 | 3.7 | 2 |
| test_canopy_fade | PASS | 50 | 3.5 | 2 |
| test_caption_places | PASS | 48 | 3.7 | 1 |
| test_caravans_integrated | PASS | 81 | 3.7 | 1 |
| test_caravanserai_integrated | PASS | 81 | 3.7 | 2 |
| test_card_first_focus | PASS | 49 | 3.6 | 1 |
| test_card_numbers | PASS | 52 | 3.6 | 1 |
| test_card_to_read | PASS | 50 | 3.6 | 1 |
| test_cards_keep_their_word | **red** | 239 | 5.2 | 1 |
| test_cards_keep_their_word.on_66d7fd8655 | **red** | 205 | 4.9 | 1 |
| test_cartography_integrated | PASS | 75 | 3.6 | 1 |
| test_cathedral_megaproject_integrated | PASS | 85 | 3.7 | 2 |
| test_cave_plants | PASS | 54 | 3.6 | 2 |
| test_ceramics_majolica_integrated | PASS | 84 | 3.7 | 2 |
| test_chandlers_perfumery_integrated | PASS | 79 | 3.7 | 2 |
| test_character_creator | PASS | 171 | 6.1 | 1 |
| test_chivalric_orders_integrated | PASS | 75 | 3.7 | 1 |
| test_chronicle_sites_and_poi_events | PASS | 2 | 0 | 1 |
| test_climb_out | PASS | 277 | 3.7 | 2 |
| test_cloak_falls | **red** | 68 | 3.7 | 2 |
| test_cloak_statures | PASS | 101 | 3.8 | 2 |
| test_closed_in_the_valley | PASS | 492 | 8.1 | 1 |
| test_collector_absent | PASS | 678 | 5.5 | 1 |
| test_collision_stream_alone | PASS | 55 | 3.6 | 1 |
| test_colour_not_alone | PASS | 47 | 3.6 | 1 |
| test_combat_blow_order | PASS | 150 | 4.8 | 1 |
| test_combat_brains | PASS | 70 | 3.6 | 1 |
| test_combat_feedback_vfx | PASS | 2 | 0 | 1 |
| test_combat_feel_integrated | PASS | 47 | 3.6 | 2 |
| test_combat_impact_feel | PASS | 48 | 3.7 | 1 |
| test_combat_live_rules | PASS | 194 | 4.8 | 1 |
| test_combat_profiles | PASS | 53 | 3.6 | 2 |
| test_combat_rules | PASS | 49 | 3.6 | 1 |
| test_combat_sys | PASS | 48 | 3.6 | 1 |
| test_commands | PASS | 2 | 0 | 1 |
| test_common_rules | PASS | 50 | 3.6 | 2 |
| test_common_things_walk | PASS | 101 | 3.8 | 1 |
| test_companion_pose | PASS | 57 | 3.6 | 2 |
| test_companion_retinue_integrated | PASS | 48 | 3.6 | 2 |
| test_config_chronicle_reach | PASS | 124 | 3.7 | 2 |
| test_config_live_combat | PASS | 63 | 3.6 | 2 |
| test_config_live_combat_valley | PASS | 56 | 3.6 | 1 |
| test_config_live_fire | PASS | 58 | 3.7 | 1 |
| test_config_live_magic | PASS | 102 | 3.7 | 2 |
| test_config_live_phase_b_reach | PASS | 48 | 3.5 | 1 |
| test_config_live_quests | PASS | 67 | 3.6 | 2 |
| test_config_live_road_sims | PASS | 58 | 3.6 | 1 |
| test_config_live_wave12_rng_salts | PASS | 61 | 3.5 | 1 |
| test_config_live_wave6_reach | PASS | 55 | 3.6 | 2 |
| test_config_live_wave7a_world_systems | PASS | 63 | 3.7 | 2 |
| test_config_live_wave7b_gameplay_rules | **red** | 54 | 3.6 | 2 |
| test_config_live_wave7b_gameplay_rules.on_66d7fd8655 | **red** | 49 | 3.5 | 2 |
| test_config_live_wilds | PASS | 202 | 5.1 | 1 |
| test_config_region_reach | PASS | 483 | 4.8 | 1 |
| test_config_seed_worlds | PASS | 51 | 3.6 | 2 |
| test_config_validator_and_calendar_hud | **red** | 62 | 3.6 | 1 |
| test_continue_there | **red** | 498 | 5.6 | 1 |
| test_continue_there.on_66d7fd8655 | PASS | 404 | 5.5 | 1 |
| test_continue_there.once_more | **red** | 439 | 5.6 | 0 |
| test_controls_remap_page | PASS | 119 | 3.7 | 1 |
| test_coop_net_integrated | PASS | 58 | 3.6 | 1 |
| test_core_init_counts | PASS | 66 | 3.6 | 1 |
| test_counter_deal | PASS | 50 | 3.6 | 1 |
| test_country_ahead | PASS | 198 | 3.8 | 0 |
| test_country_biomes | PASS | 2 | 0 | 2 |
| test_country_companion | PASS | 316 | 5.4 | 1 |
| test_country_elders | PASS | 329 | 5.2 | 1 |
| test_country_fight | PASS | 370 | 5.2 | 1 |
| test_country_holds | PASS | 587 | 8.4 | 1 |
| test_country_horse | PASS | 385 | 5.3 | 1 |
| test_country_kept | PASS | 634 | 5.4 | 1 |
| test_country_night | PASS | 356 | 5.3 | 1 |
| test_country_parties | **red** | 155 | 4.8 | 1 |
| test_country_parties.on_66d7fd8655 | **red** | 128 | 5.0 | 1 |
| test_country_plants | **red** | 1489 | 6.2 | 1 |
| test_country_rim | **red** | 307 | 5.2 | 1 |
| test_country_rumours | **red** | 158 | 4.8 | 1 |
| test_country_rumours.on_66d7fd8655 | **red** | 141 | 4.7 | 1 |
| test_country_settings | PASS | 316 | 3.8 | 2 |
| test_country_spell | PASS | 321 | 5.4 | 1 |
| test_country_war | **red** | 182 | 4.9 | 1 |
| test_country_war.on_66d7fd8655 | PASS | 152 | 4.8 | 1 |
| test_country_year | PASS | 694 | 5.4 | 1 |
| test_cover | PASS | 132 | 3.6 | 1 |
| test_coverage | PASS | 65 | 3.6 | 2 |
| test_craft_cache_roundtrip | PASS | 95 | 3.9 | 2 |
| test_craft_guilds_integrated | PASS | 69 | 3.7 | 2 |
| test_crafting_integrated | PASS | 48 | 3.6 | 2 |
| test_creator_journey | **red** | 50 | 3.6 | 1 |
| test_creator_journey.on_66d7fd8655 | **red** | 52 | 3.5 | 1 |
| test_creator_pregens | PASS | 53 | 3.4 | 2 |
| test_creator_rules | PASS | 48 | 3.4 | 2 |
| test_creature_model_turns | PASS | 59 | 3.7 | 1 |
| test_creature_voices | PASS | 133 | 4.7 | 1 |
| test_creatures | **red** | 299 | 3.7 | 1 |
| test_crime_chain | PASS | 57 | 3.6 | 2 |
| test_crime_seen | PASS | 286 | 5.0 | 1 |
| test_crowd_leaves | PASS | 107 | 3.6 | 1 |
| test_crown_kept | PASS | 103 | 3.6 | 1 |
| test_ct_bodies | PASS | 272 | 3.7 | 2 |
| test_culinary_integrated | PASS | 67 | 3.7 | 2 |
| test_culture_forms | PASS | 146 | 3.6 | 1 |
| test_culture_halls | PASS | 165 | 3.7 | 2 |
| test_culture_order | PASS | 49 | 3.6 | 2 |
| test_curfew_country | **red** | 392 | 5.6 | 1 |
| test_data_packs | **red** | 257 | 3.8 | 1 |
| test_data_packs.on_66d7fd8655 | **red** | 254 | 3.7 | 1 |
| test_days_pass | PASS | 47 | 3.7 | 1 |
| test_db_archer | PASS | 119 | 4.0 | 1 |
| test_db_barrow_king | PASS | 190 | 4.2 | 1 |
| test_db_barrow_traps | PASS | 178 | 4.1 | 1 |
| test_db_boss_bodies | PASS | 75 | 3.7 | 2 |
| test_db_bosses_unit | PASS | 62 | 3.6 | 2 |
| test_db_bots | PASS | 1211 | 4.5 | 1 |
| test_db_by_the_door | PASS | 168 | 4.5 | 1 |
| test_db_first_room | PASS | 1012 | 4.8 | 1 |
| test_db_history | PASS | 66 | 3.6 | 2 |
| test_db_judge_live | PASS | 61 | 3.9 | 2 |
| test_db_kinds | PASS | 420 | 3.6 | 1 |
| test_db_loot_reach | PASS | 340 | 6.7 | 1 |
| test_db_loot_roller | PASS | 47 | 3.6 | 1 |
| test_db_loot_ten | PASS | 106 | 3.6 | 2 |
| test_db_lord_event | PASS | 723 | 4.2 | 1 |
| test_db_lord_fall | **killed (memory?)** | 535 | 8.9 | 1 |
| test_db_lord_roost | PASS | 249 | 4.7 | 1 |
| test_db_lord_ship | PASS | 141 | 4.4 | 1 |
| test_db_lord_sluice | PASS | 193 | 4.2 | 2 |
| test_db_lord_sounds | PASS | 88 | 4.0 | 1 |
| test_db_lord_tide | PASS | 56 | 3.6 | 1 |
| test_db_lords_owe | PASS | 966 | 4.2 | 1 |
| test_db_low_foes | PASS | 72 | 3.6 | 1 |
| test_db_own | PASS | 229 | 5.2 | 1 |
| test_db_pool_exit | **red** | 62 | 3.6 | 1 |
| test_db_posts | PASS | 823 | 4.5 | 1 |
| test_db_posts_e2e | PASS | 320 | 5.4 | 1 |
| test_db_purse | PASS | 72 | 3.6 | 2 |
| test_db_riddle_reach.again | PASS | 4322 | 4.3 | 1 |
| test_db_save_worst | PASS | 597 | 6.7 | 1 |
| test_db_secret_search | PASS | 98 | 4.0 | 2 |
| test_db_senses | PASS | 130 | 3.8 | 1 |
| test_db_trophy | **red** | 270 | 4.2 | 1 |
| test_dead_in_quests | PASS | 161 | 4.9 | 2 |
| test_dead_teachers | PASS | 134 | 4.8 | 1 |
| test_deed_sounds | PASS | 56 | 3.6 | 1 |
| test_defeat_frame | **red** | 285 | 5.4 | 1 |
| test_defeat_order | PASS | 2 | 0 | 2 |
| test_delve_settings | PASS | 59 | 3.6 | 2 |
| test_dg_alive_fire_e2e | PASS | 786 | 5.8 | 1 |
| test_dg_alive_raid_e2e | **red** | 345 | 5.7 | 1 |
| test_dg_alive_raid_e2e.on_66d7fd8655 | PASS | 259 | 5.6 | 1 |
| test_dg_alive_raid_e2e.once_more | **red** | 283 | 5.7 | 1 |
| test_dg_bodies_a | PASS | 307 | 3.8 | 1 |
| test_dg_bodies_b | **red** | 736 | 3.8 | 2 |
| test_dg_cellar_e2e | PASS | 252 | 5.4 | 1 |
| test_dg_hamlet_unit | PASS | 61 | 3.6 | 1 |
| test_dg_ways_ground_e2e | PASS | 453 | 5.4 | 1 |
| test_directional_hud | PASS | 154 | 4.9 | 1 |
| test_distilleries_integrated | PASS | 68 | 3.7 | 2 |
| test_doll_rests | PASS | 69 | 3.6 | 1 |
| test_door_burn | PASS | 118 | 3.6 | 1 |
| test_door_in_a_fight | PASS | 150 | 5.1 | 1 |
| test_dry_after_water | PASS | 153 | 4.9 | 1 |
| test_dungeon_puzzles_integrated | PASS | 62 | 3.6 | 2 |
| test_dungeon_watch | PASS | 676 | 4.8 | 1 |
| test_dynamic_quests | PASS | 2 | 0 | 2 |
| test_election_campaign_sim | PASS | 2 | 0 | 2 |
| test_emergent_contracts_integrated | PASS | 69 | 3.6 | 1 |
| test_enlist_fell | PASS | 374 | 5.5 | 1 |
| test_errand_met | PASS | 272 | 5.5 | 1 |
| test_errands_wait | PASS | 288 | 5.1 | 1 |
| test_every_card | PASS | 614 | 5.4 | 1 |
| test_every_place_page | **red** | 285 | 5.2 | 1 |
| test_every_place_page.on_66d7fd8655 | PASS | 276 | 5.1 | 1 |
| test_every_place_page.once_more | **red** | 315 | 5.4 | 1 |
| test_every_place_page_inn | PASS | 166 | 5.8 | 1 |
| test_every_place_page_vault | PASS | 181 | 6.0 | 1 |
| test_every_place_stands_b.again | **red** | 221 | 5.0 | 0 |
| test_every_place_stands_c | **red** | 270 | 5.2 | 2 |
| test_every_place_stands_c.again | **red** | 281 | 5.2 | 1 |
| test_extended_panel_models | PASS | 56 | 3.7 | 1 |
| test_extra_screens | PASS | 53 | 3.6 | 1 |
| test_falls_voice | PASS | 56 | 3.6 | 1 |
| test_far_water | PASS | 196 | 3.6 | 1 |
| test_far_words | PASS | 205 | 3.5 | 2 |
| test_fauna_ecology_integrated | **red** | 62 | 3.6 | 2 |
| test_fauna_life | **red** | 206 | 4.4 | 2 |
| test_fauna_life.on_66d7fd8655 | **red** | 114 | 4.0 | 0 |
| test_feelings | PASS | 46 | 3.6 | 2 |
| test_festivals_integrated | PASS | 80 | 3.7 | 2 |
| test_field_wall | **red** | 56 | 3.6 | 1 |
| test_fight_by_keys | PASS | 84 | 5.8 | 1 |
| test_figure_bones | PASS | 49 | 3.6 | 2 |
| test_figure_sculpt | PASS | 59 | 3.6 | 2 |
| test_figures | PASS | 48 | 3.6 | 2 |
| test_finished_houses | PASS | 85 | 4.0 | 2 |
| test_first_calls | PASS | 66 | 4.5 | 2 |
| test_first_half | PASS | 955 | 5.7 | 1 |
| test_first_looks | **red** | 48 | 3.6 | 2 |
| test_fix_companions | PASS | 256 | 5.1 | 1 |
| test_fix_forge | PASS | 186 | 4.9 | 1 |
| test_fix_lessons | PASS | 248 | 5.1 | 1 |
| test_flagon_look | PASS | 63 | 3.9 | 1 |
| test_flagon_own_hall | PASS | 170 | 4.8 | 1 |
| test_flagon_upper | PASS | 69 | 3.9 | 2 |
| test_forestry_glassworks_integrated | PASS | 69 | 3.7 | 1 |
| test_fp_ribbon | PASS | 64 | 3.6 | 2 |
| test_free_cities | PASS | 462 | 5.7 | 1 |
| test_full_production_slice_skeleton_e2e | PASS | 62 | 3.8 | 1 |
| test_full_world_integration | PASS | 86 | 3.7 | 2 |
| test_gate_roads_clear | PASS | 289 | 3.6 | 2 |
| test_gauge_depth | PASS | 265 | 5.2 | 2 |
| test_gear_between_ticks | PASS | 73 | 3.8 | 1 |
| test_getting_on | PASS | 185 | 5.2 | 1 |
| test_goal_plate | PASS | 54 | 3.6 | 1 |
| test_goldsmith_lapidary_integrated | PASS | 83 | 3.7 | 2 |
| test_grand_tournament_integrated | PASS | 98 | 3.7 | 2 |
| test_grounded_props | PASS | 187 | 4.9 | 1 |
| test_guard_held | PASS | 48 | 3.6 | 1 |
| test_guided_road_laws | PASS | 46 | 3.6 | 2 |
| test_hamlet_ever | PASS | 298 | 5.3 | 1 |
| test_hamlet_gifts | PASS | 271 | 5.4 | 1 |
| test_hamlet_hours | PASS | 215 | 3.6 | 2 |
| test_hamlet_integration | PASS | 279 | 6.1 | 1 |
| test_hamlet_place_name | PASS | 201 | 5.0 | 2 |
| test_hand_bars | PASS | 2 | 0 | 2 |
| test_headgear | PASS | 107 | 3.6 | 2 |
| test_heard_gauge | PASS | 53 | 3.6 | 1 |
| test_heraldry_atlas_integrated | PASS | 66 | 3.6 | 2 |
| test_hero_framing | PASS | 2 | 0 | 2 |
| test_hero_look | PASS | 57 | 3.6 | 2 |
| test_home_land_climate | PASS | 285 | 5.2 | 1 |
| test_home_roads_ridden | PASS | 90 | 4.4 | 2 |
| test_homes_enter | PASS | 143 | 4.9 | 1 |
| test_horology_bells_integrated | PASS | 74 | 3.7 | 2 |
| test_horse_ride | PASS | 54 | 3.5 | 2 |
| test_horse_river | PASS | 148 | 4.9 | 1 |
| test_horsemanship_stables_integrated | PASS | 55 | 3.6 | 1 |
| test_house_entries | PASS | 261 | 4.4 | 0 |
| test_house_room | PASS | 653 | 3.6 | 2 |
| test_household_service | **red** | 183 | 4.9 | 1 |
| test_household_service.on_66d7fd8655 | **red** | 136 | 4.8 | 1 |
| test_houses_ahead | PASS | 367 | 5.0 | 1 |
| test_howe_rumour | PASS | 53 | 3.6 | 2 |
| test_hub_window_rule | **red** | 51 | 3.6 | 1 |
| test_hub_window_rule.on_66d7fd8655 | PASS | 49 | 3.4 | 1 |
| test_hydropower_mills_integrated | PASS | 67 | 3.7 | 2 |
| test_inn_interact_pick | PASS | 78 | 5.2 | 1 |
| test_inn_key_as_told.again | PASS | 340 | 5.9 | 1 |
| test_input_prompt_words | **red** | 135 | 4.9 | 1 |
| test_interior_kits_integrated | PASS | 80 | 3.6 | 2 |
| test_journey_card | PASS | 221 | 5.2 | 2 |
| test_keys_owner | PASS | 187 | 6.0 | 1 |
| test_kin_greets | PASS | 280 | 5.3 | 1 |
| test_kin_greets_3 | PASS | 348 | 5.2 | 1 |
| test_kin_greets_4 | PASS | 304 | 5.3 | 1 |
| test_kin_greets_5 | PASS | 372 | 5.2 | 2 |
| test_knobs | PASS | 267 | 6.0 | 2 |
| test_l10n_string_table | **red** | 56 | 3.6 | 2 |
| test_ladder_in_play | PASS | 193 | 5.1 | 2 |
| test_land_dead | PASS | 66 | 3.5 | 2 |
| test_land_horn | PASS | 463 | 5.5 | 2 |
| test_land_kin | PASS | 301 | 5.2 | 1 |
| test_land_live | PASS | 210 | 5.3 | 1 |
| test_land_traces | PASS | 357 | 5.4 | 1 |
| test_landmarks_dry | PASS | 127 | 4.3 | 1 |
| test_last_procession | PASS | 86 | 4.0 | 1 |
| test_leap_out | PASS | 144 | 3.6 | 1 |
| test_life_companion_falls | PASS | 359 | 5.4 | 1 |
| test_life_companions | PASS | 290 | 5.1 | 1 |
| test_life_factions | PASS | 1272 | 5.5 | 1 |
| test_life_friends | **red** | 282 | 5.1 | 1 |
| test_life_friends.on_66d7fd8655 | **red** | 253 | 5.1 | 1 |
| test_life_house_outside | PASS | 170 | 4.9 | 1 |
| test_life_lock_purse | PASS | 389 | 5.2 | 1 |
| test_life_permadeath | PASS | 780 | 6.3 | 1 |
| test_life_skills | PASS | 252 | 5.2 | 1 |
| test_living_den | **red** | 314 | 5.1 | 1 |
| test_living_den.on_66d7fd8655 | PASS | 289 | 5.1 | 1 |
| test_lock_sight | PASS | 539 | 4.2 | 1 |
| test_look_choices | PASS | 151 | 4.8 | 1 |
| test_loot_by_hand | PASS | 166 | 4.7 | 1 |
| test_lord_bodies | PASS | 72 | 3.7 | 1 |
| test_lost_people | PASS | 59 | 3.6 | 2 |
| test_m10_prehistoric_session_e2e | PASS | 63 | 3.7 | 1 |
| test_m12_craft_civic_integrated | PASS | 409 | 3.7 | 2 |
| test_m12_grand_sacred_integrated | PASS | 333 | 3.7 | 2 |
| test_m12_landplan_integrated | PASS | 84 | 3.7 | 2 |
| test_m13_depth_integrated | PASS | 49 | 3.6 | 1 |
| test_m2_ux_and_knobs | PASS | 205 | 6.0 | 1 |
| test_m4_structures_in_game | PASS | 146 | 3.6 | 1 |
| test_m4_surfaces_and_dungeon | PASS | 137 | 4.0 | 2 |
| test_m6_integrated | **red** | 75 | 3.6 | 1 |
| test_m7_craft_crime_integrated | PASS | 51 | 3.6 | 1 |
| test_m7_structures_integrated | **red** | 327 | 3.7 | 2 |
| test_m8_city_structures_integrated | PASS | 324 | 3.7 | 2 |
| test_m8_town_structures_integrated | PASS | 320 | 3.6 | 2 |
| test_magic_on_the_fallen | PASS | 271 | 5.0 | 1 |
| test_map_quarters | PASS | 52 | 3.6 | 2 |
| test_mare_by_key | PASS | 394 | 5.2 | 1 |
| test_martas_room | **red** | 208 | 4.9 | 1 |
| test_martas_room.on_66d7fd8655 | **red** | 196 | 5.1 | 1 |
| test_merchant_shop | PASS | 241 | 5.1 | 1 |
| test_missing_woman | PASS | 201 | 5.0 | 1 |
| test_mod_pack_multi_layer_stress | PASS | 2 | 0 | 1 |
| test_mornings_upstairs.again | PASS | 359 | 5.5 | 1 |
| test_mount_saved_e2e | PASS | 287 | 5.1 | 1 |
| test_mouse_every_page | **red** | 608 | 5.3 | 1 |
| test_mouse_every_page.on_66d7fd8655 | **red** | 644 | 5.1 | 1 |
| test_mouse_every_page_hamlet | **red** | 285 | 8.3 | 1 |
| test_mouse_every_page_inn | **red** | 181 | 6.3 | 1 |
| test_mouse_every_page_inn.on_66d7fd8655 | **red** | 165 | 5.6 | 1 |
| test_mouse_every_page_vault | PASS | 158 | 5.9 | 1 |
| test_mouth_room | PASS | 230 | 3.7 | 1 |
| test_msaa_told | **red** | 47 | 3.6 | 2 |
| test_mud_heard | **red** | 50 | 3.6 | 1 |
| test_n_country_family_e2e | PASS | 451 | 5.3 | 1 |
| test_n_estate_home_e2e | PASS | 213 | 5.1 | 1 |
| test_n_fights_e2e | **red** | 3198 | 6.1 | 1 |
| test_n_fix_barrel_dog | PASS | 217 | 4.9 | 1 |
| test_n_hall_board | PASS | 52 | 3.7 | 1 |
| test_n_heirs | PASS | 64 | 3.6 | 1 |
| test_n_heirs_e2e | PASS | 445 | 5.1 | 1 |
| test_n_home_inside_e2e | PASS | 350 | 5.5 | 1 |
| test_n_home_pen_e2e | PASS | 354 | 5.0 | 1 |
| test_n_horse_unit | PASS | 47 | 3.6 | 1 |
| test_n_household_page | PASS | 207 | 4.8 | 1 |
| test_n_own_bar | PASS | 306 | 5.4 | 1 |
| test_near_miss | PASS | 241 | 5.0 | 1 |
| test_news_asked_for | PASS | 135 | 4.8 | 1 |
| test_news_has_words | PASS | 58 | 3.6 | 1 |
| test_next_day | PASS | 45 | 3.6 | 2 |
| test_night_in_the_hall | **red** | 254 | 5.5 | 1 |
| test_noise_seams | PASS | 2 | 0 | 1 |
| test_npc_kits | PASS | 49 | 3.6 | 2 |
| test_old_ground | PASS | 335 | 3.7 | 1 |
| test_one_event_one_notice | PASS | 141 | 4.8 | 1 |
| test_onward_villages | **red** | 510 | 5.5 | 1 |
| test_onward_villages.on_66d7fd8655 | **red** | 461 | 5.5 | 1 |
| test_opening_g32_scene_gate | PASS | 123 | 6.0 | 1 |
| test_orientation_card_moves_on | **red** | 237 | 5.1 | 1 |
| test_orientation_card_moves_on.on_66d7fd8655 | **red** | 210 | 5.1 | 1 |
| test_over_the_way | PASS | 156 | 3.7 | 2 |
| test_overhaul_p2_perf_and_viewmodel | **red** | 57 | 3.6 | 2 |
| test_overhaul_p6a_weapons | PASS | 49 | 3.6 | 2 |
| test_own_life_beggar | **red** | 192 | 5.0 | 1 |
| test_own_life_beggar.on_66d7fd8655 | PASS | 181 | 5.1 | 1 |
| test_own_story | PASS | 521 | 5.8 | 1 |
| test_own_story_dark | PASS | 451 | 5.7 | 1 |
| test_own_story_frontier | **red** | 992 | 5.5 | 1 |
| test_own_story_frontier.on_66d7fd8655 | **red** | 2784 | 5.2 | 1 |
| test_own_story_frontier.once_more | **red** | 3263 | 5.4 | 1 |
| test_own_story_provinces | PASS | 557 | 5.8 | 1 |
| test_pack_refs | PASS | 74 | 3.7 | 1 |
| test_pack_whole_e2e | **red** | 323 | 5.4 | 1 |
| test_pad_layout_routes | PASS | 52 | 3.6 | 2 |
| test_pages_after_load | PASS | 225 | 5.7 | 1 |
| test_people_voice | PASS | 59 | 3.7 | 2 |
| test_place_bodies | **red** | 1561 | 4.2 | 2 |
| test_place_bodies_walk | **red** | 725 | 3.7 | 2 |
| test_place_book | PASS | 246 | 5.3 | 2 |
| test_place_great_forms | PASS | 99 | 3.7 | 1 |
| test_place_greens | PASS | 84 | 3.7 | 2 |
| test_place_moments_data | PASS | 52 | 3.6 | 2 |
| test_place_shortcuts | PASS | 151 | 4.9 | 1 |
| test_place_sod | PASS | 221 | 3.7 | 2 |
| test_places_apart | PASS | 192 | 3.7 | 2 |
| test_plant_bodies | PASS | 845 | 3.6 | 2 |
| test_plants_in_place | PASS | 375 | 4.9 | 2 |
| test_playable_world_wiring | PASS | 238 | 6.0 | 1 |
| test_player_screens | PASS | 62 | 3.6 | 2 |
| test_playtest3_owner_route | PASS | 84 | 5.6 | 1 |
| test_playtest3_wave1 | PASS | 86 | 5.6 | 1 |
| test_playtest3_wave2 | **red** | 96 | 6.9 | 1 |
| test_playtest3_wave2.on_66d7fd8655 | **red** | 85 | 6.6 | 1 |
| test_plea_stories | PASS | 74 | 3.6 | 1 |
| test_pleas_beside.again | PASS | 179 | 4.8 | 1 |
| test_pleas_loaded | PASS | 206 | 5.3 | 1 |
| test_pleas_play_2 | PASS | 428 | 5.9 | 1 |
| test_pledge_live | PASS | 559 | 5.6 | 1 |
| test_post_feet | PASS | 259 | 3.6 | 2 |
| test_preset_rules_by_rule | PASS | 139 | 3.7 | 2 |
| test_preset_rules_reach | PASS | 75 | 3.6 | 2 |
| test_projectile_aim | PASS | 50 | 3.6 | 2 |
| test_prop_collision | **red** | 144 | 5.0 | 1 |
| test_puzzle_sounds | **red** | 426 | 4.3 | 1 |
| test_q10_yard_spell | PASS | 54 | 3.6 | 1 |
| test_q11_law_on_the_road | PASS | 54 | 3.6 | 1 |
| test_q13_round_and_debt | PASS | 77 | 3.7 | 1 |
| test_q6_morning_errand | PASS | 214 | 5.2 | 1 |
| test_quarter_edge_places | PASS | 406 | 3.7 | 1 |
| test_quarter_things | PASS | 99 | 3.6 | 2 |
| test_quarter_things_walk | PASS | 113 | 3.8 | 1 |
| test_quarters | **red** | 234 | 3.7 | 2 |
| test_quarters.on_66d7fd8655 | PASS | 207 | 3.6 | 2 |
| test_quest_pages | PASS | 49 | 3.6 | 2 |
| test_quick_save_behind_play | PASS | 664 | 9.8 | 1 |
| test_realm_news | PASS | 51 | 3.6 | 1 |
| test_realm_news_e2e | PASS | 285 | 5.1 | 1 |
| test_region_callers | PASS | 201 | 4.6 | 2 |
| test_region_far | PASS | 362 | 6.3 | 1 |
| test_region_ride | PASS | 241 | 5.1 | 1 |
| test_region_safety | **red** | 507 | 5.5 | 1 |
| test_region_safety.alone | **red** | 440 | 5.4 | 0 |
| test_region_safety.on_66d7fd8655 | **red** | 420 | 5.2 | 1 |
| test_ride_smooth | PASS | 53 | 3.7 | 2 |
| test_riding_growers | PASS | 251 | 4.4 | 1 |
| test_rig | PASS | 65 | 3.6 | 2 |
| test_river_fall | PASS | 181 | 4.5 | 2 |
| test_road_dead | PASS | 62 | 3.6 | 2 |
| test_roadside | PASS | 194 | 4.4 | 1 |
| test_rooms_kinds_1 | **red** | 201 | 3.6 | 1 |
| test_rooms_kinds_2 | **red** | 201 | 3.7 | 1 |
| test_royal_apiaries_integrated | PASS | 69 | 3.7 | 1 |
| test_saddle_fight | PASS | 63 | 3.6 | 2 |
| test_said_gestures | **red** | 51 | 3.6 | 2 |
| test_said_gestures.on_66d7fd8655 | PASS | 52 | 3.5 | 1 |
| test_score_in_inn | PASS | 80 | 5.4 | 1 |
| test_score_in_vault | PASS | 70 | 5.1 | 1 |
| test_screen_jargon_scrub | PASS | 47 | 3.6 | 2 |
| test_seated_arms | PASS | 97 | 3.8 | 1 |
| test_settlement_actors | **red** | 109 | 4.0 | 2 |
| test_settlement_dress | PASS | 143 | 3.6 | 2 |
| test_settlement_looks | PASS | 109 | 3.6 | 1 |
| test_settlement_people | PASS | 110 | 3.6 | 2 |
| test_settlement_placement | **red** | 171 | 3.6 | 2 |
| test_settlement_placement.on_66d7fd8655 | **red** | 154 | 3.5 | 1 |
| test_settlement_planner | PASS | 339 | 3.6 | 2 |
| test_settlement_tiers | PASS | 410 | 3.7 | 2 |
| test_shots_and_shrubs | PASS | 146 | 4.7 | 1 |
| test_shots_fly_through | PASS | 133 | 4.4 | 1 |
| test_shoulder_attach | PASS | 80 | 3.7 | 2 |
| test_shut_leaf | PASS | 369 | 4.1 | 2 |
| test_siege_asked | PASS | 48 | 3.6 | 1 |
| test_siege_newcomer | **red** | 341 | 5.3 | 1 |
| test_siege_newcomer.once_more | **red** | 325 | 5.4 | 1 |
| test_siege_ruins_stand | PASS | 53 | 3.6 | 1 |
| test_sit_in_inns | PASS | 394 | 5.5 | 1 |
| test_site_composer | PASS | 293 | 4.0 | 2 |
| test_site_kept | PASS | 2376 | 4.3 | 1 |
| test_site_ladders | PASS | 154 | 4.1 | 1 |
| test_site_late_ways | PASS | 211 | 5.2 | 1 |
| test_site_made | PASS | 76 | 3.6 | 2 |
| test_site_presets | **red** | 341 | 4.8 | 2 |
| test_site_readings | PASS | 172 | 4.9 | 2 |
| test_site_way_out | PASS | 202 | 4.0 | 2 |
| test_sk_acts | PASS | 299 | 5.2 | 1 |
| test_sk_acts_keys | PASS | 90 | 3.4 | 1 |
| test_sk_acts_rules | PASS | 67 | 3.7 | 1 |
| test_sk_climb | PASS | 171 | 3.4 | 1 |
| test_sk_grit_keys | PASS | 52 | 3.4 | 1 |
| test_sk_magic_hallowed | PASS | 282 | 4.8 | 1 |
| test_sk_magic_marks | **red** | 467 | 5.5 | 1 |
| test_sk_magic_marks.on_66d7fd8655 | **red** | 562 | 5.5 | 1 |
| test_sk_magic_saves | PASS | 706 | 5.5 | 1 |
| test_sk_magic_temper | PASS | 68 | 3.6 | 1 |
| test_sk_magic_temper_live | PASS | 473 | 5.6 | 1 |
| test_sk_might_keys | PASS | 48 | 3.4 | 2 |
| test_sk_now | PASS | 58 | 3.6 | 1 |
| test_sk_river_keys | PASS | 65 | 3.5 | 1 |
| test_sk_teachers | PASS | 61 | 3.4 | 2 |
| test_slain_stay_down | PASS | 50 | 3.5 | 1 |
| test_snow_cover | PASS | 64 | 3.6 | 1 |
| test_soles | PASS | 51 | 3.5 | 2 |
| test_staples | PASS | 49 | 3.6 | 1 |
| test_steampunk_theme_pack | PASS | 88 | 3.6 | 1 |
| test_step_room | PASS | 65 | 3.7 | 1 |
| test_stop_and_ask_once | PASS | 534 | 5.4 | 1 |
| test_story_anchor_reach | PASS | 1042 | 5.4 | 1 |
| test_story_hours | PASS | 46 | 3.6 | 2 |
| test_story_lines | PASS | 48 | 3.6 | 2 |
| test_story_wishes | PASS | 244 | 5.1 | 1 |
| test_styles_agree | PASS | 52 | 3.6 | 2 |
| test_swing_contact | PASS | 65 | 3.6 | 1 |
| test_swing_cost | PASS | 144 | 3.6 | 2 |
| test_take_over_servant | PASS | 148 | 4.9 | 1 |
| test_take_seat | PASS | 217 | 3.7 | 2 |
| test_take_seat_e2e | PASS | 237 | 5.2 | 1 |
| test_talk_after_a_farewell | PASS | 51 | 3.6 | 2 |
| test_talk_face_hamlet | PASS | 165 | 4.9 | 1 |
| test_talk_room | PASS | 47 | 3.6 | 2 |
| test_text_fit_largest | PASS | 103 | 3.7 | 2 |
| test_throne_words | PASS | 49 | 3.6 | 1 |
| test_throw_clear | PASS | 109 | 3.7 | 2 |
| test_title_as_seen | PASS | 226 | 5.5 | 1 |
| test_toast_whole | PASS | 48 | 3.6 | 2 |
| test_told_sounds | PASS | 53 | 3.7 | 1 |
| test_town_at_peace | PASS | 198 | 4.9 | 1 |
| test_town_fronts | PASS | 118 | 3.6 | 1 |
| test_town_holdings | PASS | 62 | 3.6 | 1 |
| test_town_kinds1 | PASS | 58 | 3.6 | 1 |
| test_town_near_places | **red** | 1372 | 5.9 | 1 |
| test_town_near_places.on_66d7fd8655 | **red** | 1247 | 6.0 | 1 |
| test_town_riot_home | PASS | 344 | 5.3 | 1 |
| test_town_sights_walk_dark | PASS | 322 | 5.6 | 1 |
| test_town_year | PASS | 52 | 3.6 | 1 |
| test_tpose_detector | PASS | 132 | 5.4 | 1 |
| test_tree_switch | PASS | 64 | 3.6 | 1 |
| test_turns_end_where | PASS | 123 | 4.0 | 1 |
| test_turns_round | PASS | 56 | 3.6 | 2 |
| test_two_players | PASS | 51 | 3.6 | 1 |
| test_ui_reskin | PASS | 85 | 5.6 | 1 |
| test_vault_cold | PASS | 72 | 5.1 | 1 |
| test_vault_fight.again | PASS | 86 | 5.5 | 1 |
| test_vault_fire | PASS | 79 | 5.2 | 1 |
| test_vault_hero.again | PASS | 81 | 5.1 | 1 |
| test_vault_interior_cut | PASS | 78 | 4.9 | 1 |
| test_vault_journey | PASS | 353 | 6.6 | 1 |
| test_vault_key_as_told | PASS | 204 | 5.7 | 1 |
| test_view_heave | PASS | 64 | 3.7 | 2 |
| test_voxel_siege_integrated | PASS | 94 | 3.7 | 1 |
| test_w_coin_ends_live | PASS | 218 | 5.1 | 1 |
| test_w_day_enough_live | PASS | 888 | 5.8 | 1 |
| test_w_one_price | PASS | 57 | 3.6 | 1 |
| test_w_road_post_pays | **red** | 341 | 3.8 | 1 |
| test_water | PASS | 137 | 4.4 | 1 |
| test_wave10_inn_tales | PASS | 80 | 5.3 | 1 |
| test_we_beast_fear | PASS | 73 | 3.7 | 0 |
| test_we_front | PASS | 53 | 3.7 | 1 |
| test_we_saddle_quiet | PASS | 233 | 5.0 | 1 |
| test_world_key_receivers | PASS | 344 | 5.6 | 1 |
| test_world_key_receivers_below | PASS | 390 | 5.0 | 1 |
| test_world_key_receivers_saddle | PASS | 326 | 5.5 | 1 |
| test_ws3_arrest_in_talk | PASS | 149 | 4.8 | 1 |

test_ai_round_three:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21116, "mean": 3.789, "p50": 3.608, "p95": 6.227, "p99": 7.326, "max": 27.27 } with_build={ "n": 34, "mean": 12.841, "p50": 12.223, "p95": 18.094, "p99": 22.832, "max": 22.832 } residents={ "n": 21150, "mean": 1.852, "p50": 1.637, "p95": 4.
```

test_aim_clear:
```
  [FAIL] AC1 javelin, 15 m off, 0 degrees up, at full draw: his body before it; the crosshair is 0.0 degrees off it
  [FAIL] AC2 javelin, 15 m off, 0 degrees up, until the shot is there: his body before it, in 41 of 41 looks
  [FAIL] AC1 javelin, 15 m off, 15 degrees up, at full draw: his body before it; the crosshair is 0.0 degrees off it
  [FAIL] AC2 javelin, 15 m off, 15 degrees up, until the shot is there: his body before it, in 41 of 41 looks
```

test_aim_clear.on_66d7fd8655:
```
  [FAIL] AC1 javelin, 15 m off, 0 degrees up, at full draw: his body before it; the crosshair is 0.0 degrees off it
  [FAIL] AC2 javelin, 15 m off, 0 degrees up, until the shot is there: his body before it, in 41 of 41 looks
  [FAIL] AC1 javelin, 15 m off, 15 degrees up, at full draw: his body before it; the crosshair is 0.0 degrees off it
  [FAIL] AC2 javelin, 15 m off, 15 degrees up, until the shot is there: his body before it, in 41 of 41 looks
```

test_aim_sound:
```
  [FAIL] AS6 a second one within ten seconds: [["aim_changed", "aim_changed", true, "disk"]]
  [FAIL] AS6 changed without his doing: [["aim_changed", "aim_changed", true, "disk"], ["aim_changed", "aim_changed", true, "disk"]]
```

test_another_ground:
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
```

test_backlog_pois_integrated:
```
  [FAIL] P9 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes across 133 scripts — var_to_bytes:test_dg_bodies_steep.gd:49
=== BACKLOG POIS GATE SUMMARY: 36 passed, 1 failed (82576 ms) -> FAIL ===
```

test_bare_foes_aim:
```
  [FAIL] BF2 tp, spell, assist on: behind the wall he is neither picked up nor hurt (hp 990)
  [FAIL] BF3 tp, spell, assist on: behind the hero's back he is neither picked up nor hurt (hp 993)
  [FAIL] BF2 tp, spell, assist off: behind the wall he is neither picked up nor hurt (hp 993)
  [FAIL] BF3 tp, spell, assist off: behind the hero's back he is neither picked up nor hurt (hp 995)
  [FAIL] BF4 tp, spell, assist off: a dead Skeleton in the way does not catch his shot (hp 1000)
  [FAIL] BF2 fp, spell, assist on: behind the wall he is neither picked up nor hurt (hp 993)
  [FAIL] BF3 fp, spell, assist on: behind the hero's back he is neither picked up nor hurt (hp 993)
  [FAIL] BF1 fp, spell, assist off: one step before a wall he is hurt: { "1 m": false, "2 m": false, "4 m": false }
  [FAIL] BF4 fp, spell, assist off: a dead Skeleton in the way does not catch his shot (hp 1000)
SUMMARY: 24/33 PASS, 9 FAIL
```

test_barrow_no_standstill:
```
  [FAIL] [ST2b] he in the water at (8180.4, 0.8, -2.9), a skeleton on the brink: its first blow begun after 12.0 s (12: none), it at (8178.9, 1.5, -3.1), 1.7 m off
```

test_barrow_no_standstill.on_66d7fd8655:
```
  [FAIL] [ST2b] he in the water at (8180.4, 0.8, -2.9), a skeleton on the brink: its first blow begun after 12.0 s (12: none), it at (8178.9, 1.5, -3.1), 1.7 m off
```

test_barrow_no_standstill.once_more:
```
  [FAIL] [ST2b] he in the water at (8180.4, 0.8, -2.9), a skeleton on the brink: its first blow begun after 12.0 s (12: none), it at (8178.9, 1.5, -3.1), 1.7 m off
```

test_barrow_road:
```
  [FAIL] BR4 novice, seed 11: seconds back to where he fell [46, 10, 10, 10, -1]
  [FAIL] BR4 novice, seed 12: seconds back to where he fell [36, 36, 46, 46, -1]
  [FAIL] BR4 novice, seed 13: seconds back to where he fell [36, 46, 10, 10, -1]
  [FAIL] BR2 careful: 8 falls in 3 journeys
  [FAIL] BR2 steady: 8 falls in 3 journeys
SUMMARY: 10/15 PASS, 5 FAIL
```

test_biome_fauna:
```
FAIL a squirrel herd bolts 4.4 m from a sprinting viewer, every member to good ground
BIOME FAUNA: 1 FAILED
```

test_body_and_chest_pages:
```
  FAIL: BP2 'Plain tunic' is taken, and nothing else: ["Bandit Loot", "Bandit Loot", "Bandit Loot", "Bandit Loot", "Flask of small beer", "Roll of bandages", "iron arming sword", "iron brass knuckles", "linen hood", "round shield"] are left
```

test_botany_herbalism_integrated:
```
  [FAIL] B2.1: All 37/37 canonical biomes mapped cleanly with integer weights summing to 10000 bps — biomes=40 valid=40/37
=== BOTANY HERBALISM GATE SUMMARY: 24 passed, 1 failed (10319 ms) -> FAIL ===
```

test_bow_on_his_back:
```
  [FAIL] BB1 the shortbow lies at most 4.7 degrees off the shot (with the crossbow hung on him)
  [FAIL] BB2 the shortbow: he stands as with nothing hung on him, at most 6.2 degrees elsewhere (upper_arm_r, with the crossbow)
```

test_camp_mod_e2e:
```
CHECK FAIL K4: hides, flint and poles bring the 13 blades the shore asks today [4.0, []]
CHECK FAIL K4: blades for a string of shells [{ "ok": false, "at": "choice barter:7", "ids": ["barter:0 (shut)", "barter:1 (shut)", "barter:2", "barter:3 (shut)", "barter:4 (shut)", "barter:7 (shut)"] }, "[@interact] Barter with Ama Two-Rivers", (-25.58439, 2.509076, 31.40198)]
CHECK FAIL K4: the pack's good is in the player's hands 
TEST camp_mod_e2e FAIL (29 checks, 3 failed)
```

test_cards_keep_their_word:
```
FAIL CK4 The Sunken Flagon: an hour in the kitchen takes an hour, pays four coppers, once a day  [0 min, purse 40 -> 40, skills {  }, pack as it was]
```

test_cards_keep_their_word.on_66d7fd8655:
```
FAIL CK4 The Sunken Flagon: an hour in the kitchen takes an hour, pays four coppers, once a day  [0 min, purse 40 -> 40, skills {  }, pack as it was]
```

test_cloak_falls:
```
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
```

test_config_live_wave7b_gameplay_rules:
```
CHECK FAIL JournalChronicleModel.orientation_card() suppresses guidance in 'off' and expands metadata in 'full' [1, 2, <null>]
TEST config_live_wave7b_gameplay_rules FAIL (33 checks, 1 failed)
```

test_config_live_wave7b_gameplay_rules.on_66d7fd8655:
```
CHECK FAIL JournalChronicleModel.orientation_card() suppresses guidance in 'off' and expands metadata in 'full' [1, 2, <null>]
TEST config_live_wave7b_gameplay_rules FAIL (33 checks, 1 failed)
```

test_config_validator_and_calendar_hud:
```
[FAIL] G01: Live schema.json & client_prefs.json loaded cleanly via DataRoot (world_knobs=339 client_prefs=50 (per_player=44 host=6) biomes=40)
```

test_continue_there:
```
  [FAIL] CT4 Save and leave
  [FAIL] CT4 Continue: he wakes in that village, where he stood, and free to walk -- village 1, wanted 1, 0.0 m from where he stood, keys false
CONTINUE THERE: 2 FAILED
```

test_continue_there.once_more:
```
  [FAIL] CT4 Save and leave
  [FAIL] CT4 Continue: he wakes in that village, where he stood, and free to walk -- village 1, wanted 1, 0.0 m from where he stood, keys false
CONTINUE THERE: 2 FAILED
```

test_country_parties:
```
FAIL CP1 the Chronicle's own parties travel this country, whence and whither as it says  [2, 1 of them between two of its towns; wrong []]
FAIL CP2 a party with a crossroads before it by day  [none in 10 days]
```

test_country_parties.on_66d7fd8655:
```
FAIL CP1 the Chronicle's own parties travel this country, whence and whither as it says  [3, 2 of them between two of its towns; wrong [[432345564227567621, "Belorgard", "Belunford", "Belunford", "Belorgard"], [432345564227567622, "Belorgard", "Belunford", "Belunford", "Belorgard"]]]
```

test_country_plants:
```
FAIL seed 1, the journey of 24 December: no plant stands in a road, before a door or a mouth, on a place or on what is his
FAIL seed 2, the journey of 24 December: no plant stands in a road, before a door or a mouth, on a place or on what is his
COUNTRY PLANTS done, FAILS 2
```

test_country_rim:
```
FAIL planted: the shipped mesh taken whole lies off the floor, by 2 cm and more at 2 of 46 points
FAIL country 1, shipped: from built, as it should be
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
FAIL country 1, written: from built, as it should be
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
FAIL country 1, read: from user, as it should be
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
FAIL country 1: the page beyond (-1, 0) draws the same edge, 0 points, most 0.0000 m at -256.0 along it
FAIL country 1: the page beyond (1, 0) draws the same edge, 9 points, most 0.0000 m at -256.0 along it
FAIL country 1: the page beyond (0, -1) draws the same edge, 9 points, most 0.0000 m at -256.0 along it
FAIL country 1: the page beyond (0, 1) draws the same edge, 11 points, most 0.0000 m at -256.0 along it
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
FAIL country 1 again, shipped: from user, as it should be
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
FAIL country 1 again, written: from built, as it should be
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
FAIL country 1 again, read: from user, as it should be
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
FAIL country 11, shipped: from built, as it should be
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
FAIL country 11, written: from built, as it should be
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
FAIL country 11, read: from user, as it should be
```

test_country_rumours:
```
FAIL KR1 she tells of a place out in the country  [0 heard]
```

test_country_rumours.on_66d7fd8655:
```
FAIL KR1 she tells of a place out in the country  [0 heard]
```

test_country_war:
```
FAIL CW1 their front away from its walls  [260 m from its middle]
FAIL CW2 the words and the card say whose men, how many and before which town  [[@interact] Go up to the siege lines | ["ask", "help", "news", "leave"] | The besiegers' lines / Leave / A ditch, a bank of earth and wicker, and beyond it the shut gate of the town. Nobody here has washed in a week. / Who is here / men digging, and men watching the wall / Your purse / 130 / 40 men of the Kingdom of Za
FAIL CW2 a day's digging is paid, and seen in the bank  [purse 130 -> 138, outcome { "ok": true, "text": "You dig till the light goes yellow. An arrow comes over, tired, and scores your sleeve. 8 copper.", "refused": "", "choice": "help", "poi": "siege_lines", "set": {  }, "cost_cp": 0, "pay_cp": 8, "minutes": 0, "heal": 0.0, "hurt": 0.05, "item": "", "count": 1, "boon": "", "boon]
FAIL CW7p planted: laid out from Belorgard's board it would not
FAIL CW5 the siege lifted, the lines are gone, body and all  [60 days on, besieged true; ["war:siege_lines:216172782113783833", "war:siege_lines:216172782113783847", "war:siege_lines:216172782113783854", "war:border_post:216172782113783841-216172782113783847", "war:border_post:216172782113783841-216172782113783854"]]
```

test_creator_journey:
```
CHECK FAIL CJ04 the tie has a partner in the settlement Marta Quillfeather
TEST creator_journey FAIL (28 checks, 1 failed)
```

test_creator_journey.on_66d7fd8655:
```
CHECK FAIL CJ04 the tie has a partner in the settlement Marta Quillfeather
TEST creator_journey FAIL (28 checks, 1 failed)
```

test_creatures:
```
  [FAIL] BUILD :: bone_coyote builds - 4892 triangles, 31 bones, atlas 256, 13 clips, 1.11 m high
  [FAIL] MIRROR :: bone_coyote: left and right are one shape reflected - 67 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 1.2000 voxels
  [FAIL] BUILD :: charcoal_outlaws builds - 12908 triangles, 21 bones, atlas 576, 12 clips, 1.93 m high
  [FAIL] MIRROR :: charcoal_outlaws: left and right are one shape reflected - 17 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 1.6184 voxels
  [FAIL] FLOOR :: charcoal_outlaws: no part of it is in the ground - lowest -257.1 mm ["rest: pot1 257 mm"]
  [FAIL] BUILD :: dust_devil builds - 13060 triangles, 18 bones, atlas 576, 13 clips, 3.61 m high
  [FAIL] MIRROR :: dust_devil: left and right are one shape reflected - 3 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 27.2585 voxels
  [FAIL] BUILD :: giant_scorpion builds - 44492 triangles, 50 bones, atlas 608, 13 clips, 1.14 m high
  [FAIL] MIRROR :: giant_scorpion: left and right are one shape reflected - 117 pairs, worst vertex 0.00000, joint 1.07703, middle parts off centre 9.8968 voxels
  [FAIL] BUILD :: harpy_flock builds - 5060 triangles, 33 bones, atlas 576, 14 clips, 1.54 m high
  [FAIL] MIRROR :: harpy_flock: left and right are one shape reflected - 60 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 6.9626 voxels
  [FAIL] BUILD :: satyr_band builds - 10560 triangles, 24 bones, atlas 384, 12 clips, 1.81 m high
  [FAIL] MIRROR :: satyr_band: left and right are one shape reflected - 84 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 0.5819 voxels
  [FAIL] BUILD :: vrykolakas builds - 7404 triangles, 19 bones, atlas 480, 16 clips, 1.70 m high
  [FAIL] MIRROR :: vrykolakas: left and right are one shape reflected - 34 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 8.4116 voxels
  [FAIL] BAKED :: every creature is baked from its present data - 208 kinds, stale ["bone_coyote", "charcoal_outlaws", "dust_devil", "giant_scorpion", "harpy_flock", "satyr_band", "vrykolakas"] (run tools/creatures/bake_creatures.gd)
```

test_curfew_country:
```
FAIL CC3 PLANTED: measured from where he was last seen, he gives up at his door  [33 s, ]
FAIL CC1 the town's own watch comes to him, with a word first  [after 0 s, , ["who", "reason", "fine", "bribe", "go", "run"] | ["Two people from Draidor are on the road to Beloias. They have had trouble there, and are glad of anyone who listens."]]
CURFEW COUNTRY: 2 FAILED
```

test_data_packs:
```
FAIL [identity.blank_pack_covers_open_files]: count=1185
FAIL [identity.blank_pack_is_layered]
FAIL [identity.blank_pack_goes_through_the_merge]: 0 of 1185
FAIL [identity.blank_pack_reports_nothing]: events=1
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='c86477c7'
```

test_data_packs.on_66d7fd8655:
```
FAIL [identity.blank_pack_covers_open_files]: count=1047
FAIL [identity.blank_pack_is_layered]
FAIL [identity.blank_pack_goes_through_the_merge]: 0 of 1047
FAIL [identity.blank_pack_reports_nothing]: events=1
```

test_db_lord_fall:
```
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
```

test_db_pool_exit:
```
  [FAIL] [PP1] planted: as it was, the cove's pool holds him (he rose to 0.03 under a rim at 0)
SUMMARY: 3/4 PASS, 1 FAIL
```

test_db_trophy:
```
  [FAIL] TR9 pillar_troll: taken at once, and nobody is told any more that it is left: [["Something huge stirs on a bed of bones and sniffs the air. It is the cave troll, and it has smelled you.", true], ["The cave troll roars and puts its shoulder into a pillar. The roof cracks.", true], ["Half-blind with rage, the cave troll pounds the walls and the roof comes down all round.", true], ["One thin
```

test_defeat_frame:
```
FAIL DF1b and the same save, section by section  [LAIR/255/wild_places, PLYR/0/notice_feed  LAIR/255/wild_places: 0,"n":10.0,"paused_until":-1,"resettle_day":-1}},"places":{"millpond_reeds":{"mo_tale":0}, / 0,"n":10.0,"paused_until":-1,"resettle_day":-1}},"places":{"wc:gallows_hill:-319_-597":{}, | PLYR/0/notice_feed: eq":3,"settlement_id":216172782113783847,"shown_ms":2875863011,"text":"The timbe
```

test_dg_alive_raid_e2e:
```
  [FAIL] LOST :: left alone they come to the store and are gone with it; the Chronicle's word stands (holds false, with the fault false) -- 2 of 3 at the store, 0 times in a wall; 'Robbers, 3 of them, are coming off the road at Thornwick.'
  [FAIL] WON :: beaten off, what they had taken is in the Chronicle's store again (holds false, with the fault true) -- 290, then 290; they had taken 368
  [FAIL] WON :: it is written there and told him in words (holds false, with the fault true) -- Osley Reeve is dead, and lies under a cloak behind the houses of Thornwick. Whoever has a spade can do what is left to do.
  [FAIL] WON :: and only once (holds false, with the fault true)
```

test_dg_alive_raid_e2e.once_more:
```
  [FAIL] LOST :: left alone they come to the store and are gone with it; the Chronicle's word stands (holds false, with the fault false) -- 2 of 3 at the store, 0 times in a wall; 'Robbers, 3 of them, are coming off the road at Thornwick.'
  [FAIL] WON :: beaten off, what they had taken is in the Chronicle's store again (holds false, with the fault true) -- 290, then 290; they had taken 368
  [FAIL] WON :: it is written there and told him in words (holds false, with the fault true) -- Osley Reeve is dead, and lies under a cloak behind the houses of Thornwick. Whoever has a spade can do what is left to do.
  [FAIL] WON :: and only once (holds false, with the fault true)
```

test_dg_bodies_b:
```
  [FAIL] [BB6] drowned_village: in its budget (near, far, walls, ms)  -- [108936.0, 10695.0, 12762.0, 2689.77] [["5/lakeland/abandoned", [90339, 9181, 10282, 2586.388], 29], ["5/river_delta/occupied", [100719, 9294, 10466, 2658.324], 31], ["5/mangrove/ruined", [97503, 9402, 12460, 2542.255], 27], ["5/salt_marsh/abandoned", [108936, 10695, 12762, 2689.77], 28], ["8/lakeland/occupied", [81450, 8378,
  [FAIL] [BB6] bandit_camp: in its budget (near, far, walls, ms)  -- [64848.0, 7428.0, 19242.0, 3146.27] [["5/redrock_canyon/ruined", [46340, 5082, 19082, 2868.746], 27], ["8/highland_moor/ruined", [54928, 5724, 16715, 2960.569], 31], ["23/mixed_forest/ruined", [60520, 6318, 17283, 3115.801], 30], ["23/highland_moor/occupied", [41896, 4896, 18580, 2532.735], 29], ["23/redrock_canyon/abandoned", [4
  [FAIL] [BB6] smugglers_cove: in its budget (near, far, walls, ms)  -- [51634.0, 5028.0, 20200.0, 2735.042] [["5/coastal_cliffs/occupied", [38590, 3658, 18790, 2551.564], 24], ["5/archipelago/abandoned", [41296, 3722, 20200, 2562.775], 25], ["5/salt_marsh/ruined", [51634, 4594, 17164, 2692.949], 22], ["8/coastal_cliffs/abandoned", [38572, 3690, 19044, 2656.951], 23], ["8/archipelago/ruined", [398
```

test_every_place_page:
```
  FAIL: 1.00 1600x900 valley / the hub / inventory: 41 things on it, all reached by the d-pad MISSED Window/Stands/ColumnScroll/Column/Content/PageGround/PageColumn/PageScroll/ScreenStack/InventoryScreen/InventoryFrame/InventoryColumn/InventorySplit/WornColumn/WornRow/Places0/Socket_slot_legs '', Window/Stands/ColumnScroll/Column/Content/PageGround/PageColumn/PageScroll/ScreenStack/InventoryScreen
  FAIL: 1.00 1600x900 valley / the hub / chronicle: 27 things on it, all reached by the d-pad MISSED Window/Stands/ColumnScroll/Column/Content/PageGround/PageColumn/PageScroll/ScreenStack/ChronicleViewerScreen/ChronicleFrame/ChronicleColumn/ChronicleSpread/LeftFolio/PaginationRow/NextFolioBtn 'On >', Window/Stands/ColumnScroll/Column/Content/PageGround/PageColumn/PageScroll/ScreenStack/ChronicleVi
  FAIL: 1.75 914x514 valley / the hub / journal: the focus is on it (nowhere)
```

test_every_place_page.once_more:
```
  FAIL: 1.00 1600x900 valley / the hub / inventory: 41 things on it, all reached by the d-pad MISSED Window/Stands/ColumnScroll/Column/Content/PageGround/PageColumn/PageScroll/ScreenStack/InventoryScreen/InventoryFrame/InventoryColumn/InventorySplit/WornColumn/WornRow/Places0/Socket_slot_legs '', Window/Stands/ColumnScroll/Column/Content/PageGround/PageColumn/PageScroll/ScreenStack/InventoryScreen
  FAIL: 1.00 1600x900 valley / the hub / chronicle: 26 things on it, all reached by the d-pad MISSED Window/Stands/ColumnScroll/Column/Content/PageGround/PageColumn/PageScroll/ScreenStack/ChronicleViewerScreen/ChronicleFrame/ChronicleColumn/ChronicleSpread/LeftFolio/PaginationRow/NextFolioBtn 'On >', Window/Stands/ColumnScroll/Column/Content/PageGround/PageColumn/PageScroll/ScreenStack/ChronicleVi
  FAIL: 1.75 914x514 valley / the hub / journal: the focus is on it (nowhere)
```

test_every_place_stands_b.again:
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
```

test_every_place_stands_c:
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
SCRIPT ERROR: Invalid call. Nonexistent function 'clear' in base 'previously freed'.
SCRIPT ERROR: Trying to assign invalid previously freed instance.
```

test_every_place_stands_c.again:
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
SCRIPT ERROR: Invalid call. Nonexistent function 'clear' in base 'previously freed'.
SCRIPT ERROR: Trying to assign invalid previously freed instance.
```

test_fauna_ecology_integrated:
```
  [FAIL] F2.1: All 37/37 canonical biomes yield valid species tables summing to 10000 bps — biomes=40 valid=40/37
=== FAUNA ECOLOGY GATE SUMMARY: 25 passed, 1 failed (7971 ms) -> FAIL ===
```

test_fauna_life:
```
FAIL highland_cattle drinks at the edge, not in it
FAIL frozen: the warmth is the planner's own, 1.801 C off at most
FAIL this frozen region is one that was given a savanna (else choose another seed for this row)
FAIL planted: beasts that do not ask are found on ground too cold for them (0 herds)
FAIL warm: the warmth is the planner's own, 1.801 C off at most
FAUNA LIFE: FAILED (1975 passed, 5 failed)
```

test_fauna_life.on_66d7fd8655:
```
FAIL highland_cattle drinks at the edge, not in it
FAIL frozen: the warmth is the planner's own, 1.801 C off at most
FAIL this frozen region is one that was given a savanna (else choose another seed for this row)
FAIL planted: beasts that do not ask are found on ground too cold for them (0 herds)
FAIL warm: the warmth is the planner's own, 1.801 C off at most
FAUNA LIFE: FAILED (1975 passed, 5 failed)
```

test_field_wall:
```
FAIL FW3 each its own wall, and the same again  [16 walls]
FAIL FW1 planted: a wall turned inside out is caught
```

test_first_looks:
```
FAIL FL1: 249 files draw: 41 on the list, 200 in the account; nobody knows of: ["res://shaders/nature_spindrift.gdshader", "res://shaders/poi_fall.gdshader", "res://world/pois/bodies/poi_green.gd", "res://world/pois/bodies/poi_water.gd", "res://world/wild/places/trodden_way.gdshader", "res://world/wilds/grave_dress.gd", "res://world/wilds/wild_smoke.gd", "res://world/wilds/wild_smoke.gdshader"]
FIRST LOOKS 1 FAILED
```

test_household_service:
```
CHECK FAIL HS01 the card and the goal name who gives him work ["Torwald Reed", "Maud of Nororias"]
CHECK FAIL HS02 his superior gives the day's work [21, "Goodman Tull asked the capital to let us off the stone, and the answer is to bring it in by the third day. You\'ll have walked past it on the board. Hear what Goodman Tull has to say, on the green. You\'ve three days, and then it\'s too late. "]
SCRIPT ERROR: Invalid access to property or key 'step' on a base object of type 'Dictionary'.
```

test_household_service.on_66d7fd8655:
```
CHECK FAIL HS02 his superior gives the day's work [22, "Goodman Tull asked the capital to let us off the stone, and the answer is to bring it in by the third day. There\'s work up on the board that nobody has taken. Hear what Goodman Tull has to say, on the green. It can\'t wait longer than three days. "]
SCRIPT ERROR: Invalid access to property or key 'step' on a base object of type 'Dictionary'.
```

test_hub_window_rule:
```
  [FAIL] 1280x720: the tabs do not jump when he turns to the map ([P: (162.0, 72.0), S: (1165.0, 36.0)], on the others [P: (312.0, 100.0), S: (865.0, 36.0)])
  [FAIL] 1920x1080: the tabs do not jump when he turns to the map ([P: (162.0, 72.0), S: (1165.0, 36.0)], on the others [P: (312.0, 100.0), S: (865.0, 36.0)])
  [FAIL] 2560x1080: the tabs do not jump when he turns to the map ([P: (429.0, 72.0), S: (1165.0, 36.0)], on the others [P: (579.0, 100.0), S: (865.0, 36.0)])
  [FAIL] 1440x900: the tabs do not jump when he turns to the map ([P: (134.0, 72.0), S: (1061.0, 36.0)], on the others [P: (232.0, 100.0), S: (865.0, 36.0)])
```

test_input_prompt_words:
```
FAIL IW1 the door's prompt is written as the action; its cap reads the bound key  [text='' cap='' words='']
FAIL IW3 after a rebind the prompt already up, the live sign and the next toast read G  [cap='' sign='Archery Butts | [G] Shoot' toast='[G] to knock again | [E] to knock at the Flagon']
FAIL IW4 after a pad press the prompt's cap, the live sign and the codex read the pad's buttons  [cap='' sign='Archery Butts | [X] Shoot' codex='Press [Back + L-Stick] or approach the lantern-lit']
FAIL IW5 a key press turns every prompt back to keys  [cap='' sign='Archery Butts | [G] Shoot']
```

test_l10n_string_table:
```
FAIL [G05_all_49_client_prefs_covered] — prefs=50/49 groups=9/9 missing=[]
```

test_life_friends:
```
FAIL FA4 one theft: one objects aloud, the other approves; both cards say it  [{ "res_lyra_fenwick#0": 22, "comp_vespera": -999 } -> { "res_lyra_fenwick#0": 5, "comp_vespera": -999 } | Warden Lyra Fenwick: "I'm on leave, not blind." |  | Your theft: they think 17 worse of you | ]
SCRIPT ERROR: Invalid access to property or key 'cid' on a base object of type 'Dictionary'.
FAIL CR12 zero script errors and zero orphan nodes  [errors=1 orphans=0 res://tests/life/test_life_friends.gd:339 _live: Invalid access to property or key 'cid' on a base object of type 'Dictionary'. ]
```

test_life_friends.on_66d7fd8655:
```
FAIL FA4 one theft: one objects aloud, the other approves; both cards say it  [{ "res_lyra_fenwick#0": 22, "comp_vespera": -999 } -> { "res_lyra_fenwick#0": 5, "comp_vespera": -999 } | Warden Lyra Fenwick: "I've put men in the lock-up for that." |  | Your theft: they think 17 worse of you | ]
SCRIPT ERROR: Invalid access to property or key 'cid' on a base object of type 'Dictionary'.
FAIL CR12 zero script errors and zero orphan nodes  [errors=1 orphans=0 res://tests/life/test_life_friends.gd:339 _live: Invalid access to property or key 'cid' on a base object of type 'Dictionary'. ]
```

test_living_den:
```
CHECK FAIL LD09 a townsman tells of each { &"prophet": "", &"monster_migration": "", &"chronicle": "" }
TEST living_den FAIL (13 checks, 1 failed)
```

test_m6_integrated:
```
FAIL [prefs_49_total]: got 50
FAIL [prefs_43_per_player]: got 44
FAIL [menu_settings_all_49_widgets]: got 50
PASSED=21343 FAILED=3
```

test_m7_structures_integrated:
```
  [FAIL] M6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level) — culture=hearthfolk mapped=fjordfolk seeds=987654/123456
=== M7 STRUCTURES INTEGRATED SUMMARY: 115 passed, 1 failed (279904 ms) -> FAIL ===
```

test_martas_room:
```
SCRIPT ERROR: Invalid access to property or key 'panel' on a base object of type 'Node3D (LivingValley)'.
```

test_martas_room.on_66d7fd8655:
```
SCRIPT ERROR: Invalid access to property or key 'panel' on a base object of type 'Node3D (LivingValley)'.
```

test_mouse_every_page:
```
  FAIL: 1.00 1600x900 valley / a talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.00 1600x900 valley / the start choice: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / a talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / the start choice: it opens
```

test_mouse_every_page.on_66d7fd8655:
```
  FAIL: 1.00 1600x900 valley / a talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.00 1600x900 valley / the start choice: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / a talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / the start choice: it opens
```

test_mouse_every_page_hamlet:
```
  FAIL: 1.00 1600x900 hamlet / a villager's talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 hamlet / a villager's talk: a click on 'nothing' puts it away (not there)
```

test_mouse_every_page_inn:
```
  FAIL: 1.00 1600x900 inn / a patron's talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 inn / a patron's talk: a click on 'nothing' puts it away (not there)
```

test_mouse_every_page_inn.on_66d7fd8655:
```
  FAIL: 1.00 1600x900 inn / a patron's talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 inn / a patron's talk: a click on 'nothing' puts it away (not there)
```

test_msaa_told:
```
FAIL MS2 of 1873 scripts these set a view's samples, and no other: ["res://polish/graphics_quality.gd", "res://scenes/menu/creator/hero_preview.gd", "res://scenes/menu/title_backdrop.gd", "res://ui/items/thing_stage.gd"]
```

test_mud_heard:
```
  [FAIL] MD1 others near him tread mud and are held by it, a guard heavily: { "pe_step_mud_common": 7, "pe_step_mud_heavy": 7, "pe_pull_mud": 14, "pe_gear_mail": 3 }
```

test_n_fights_e2e:
```
  [FAIL] PARLEY :: on the path up the camp's men see him (they come) -- 0 roused
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

test_night_in_the_hall:
```
FAIL NH1 the common room until dusk -- [1200, "20:00"]
```

test_onward_villages:
```
FAIL VW2.a nobody of the home town stands there or is on the HUD  [met [] | there: Robin Weaver, Lettwyn Marshwell, Joan Fairweather, Bess Featherstone, Tamric Tamricson, Dot Goodenough | 92 prompts | 'Zanigard']
FAIL VW2.b nobody of the home town stands there or is on the HUD  [met [] | there: Piema van Oudwold, Anneke Wobma, Sjoukje Baustra, Lysbet Fokstra, Hidmer Hidstra, Yttke ter Rietwold | 77 prompts | 'Uloholt']
PASS VW10 no SCRIPT ERROR  [[]]
```

test_onward_villages.on_66d7fd8655:
```
FAIL VW2.a nobody of the home town stands there or is on the HUD  [met [] | there: Robin Weaver, Lettwyn Marshwell, Joan Fairweather, Bess Featherstone, Tamric Tamricson, Dot Goodenough | 92 prompts | 'Zanigard']
FAIL VW2.b nobody of the home town stands there or is on the HUD  [met [] | there: Piema van Oudwold, Anneke Wobma, Sjoukje Baustra, Lysbet Fokstra, Hidmer Hidstra, Yttke ter Rietwold | 77 prompts | 'Uloholt']
PASS VW10 no SCRIPT ERROR  [[]]
```

test_orientation_card_moves_on:
```
  FAIL OM6 what nobody has said to him is told once, one after the other, and goes by itself; his own word is not told back  [1, 807, ["Wilkin is not here. They sent him down Hollowbone Barrow on a rope, two nights ago."]]
ORIENTATION MOVES ON: FAIL (5 checks, 1 failed)
```

test_orientation_card_moves_on.on_66d7fd8655:
```
  FAIL OM6 what nobody has said to him is told once, one after the other, and goes by itself; his own word is not told back  [1, 1156, ["Wilkin is not here. They sent him down Hollowbone Barrow on a rope, two nights ago."]]
ORIENTATION MOVES ON: FAIL (5 checks, 1 failed)
```

test_overhaul_p2_perf_and_viewmodel:
```
FAIL [dll.realm_voxel_bin_mirror_identical]
```

test_own_life_beggar:
```
CHECK FAIL OU2 nobody of the first line calls to him { "marta_quillfeather opens": [{ "who": -1057090827, "text": "It\'s only me, Juta. I have the next step down.", "kind": "scene" }, { "who": -1057090827, "text": "You\'ve 10 coppers, the coat you\'re in, and this step till they open.", "kind": "scene" }, { "who": -1057090827, "text": "Nobody here would cross the street to kick you.", "kind": "sce
TEST take_over_anyone FAIL (7 checks, 1 failed)
```

test_own_story_frontier:
```
CHECK FAIL OS10 the day after somebody comes because of it { "ok": false, "ending": "wall", "waits": "waiting", "day": 14598, "ended": 14597, "want": "\"I\'ve slept,\" says Isolde of Fenawyn, like somebody who has to report it. \"I\'d forgotten what comes afterwards. One has ", "said": "", "again": "" }
CHECK ok   OS07 0 SCRIPT ERROR []
TEST own_story frontier_colonies FAIL (10 checks, 1 failed)
```

test_own_story_frontier.on_66d7fd8655:
```
CHECK FAIL OS02 played by keys to a public end [["b1:board", "b1:wall", "b2:hear", "b3:more", "b4:crooked", "b5:clock", "b6:clock"], "alone", 4, true, [{ "due": true, "step": 20, "stage": "pin only", "goal": "Find a bed for the night at the Sunken Flagon.", "prompt": "", "pins": ["The Sunken Flagon", "Leofric of Kelarmar, tomorrow (Twelve Beams)"], "compass_goal": false, "missing": "the goal line 
CHECK FAIL OS03 it is to be seen in the town, and the square says how it ended ["", "", true]
CHECK FAIL OS09 who is waited for after dark has a reason for the curfew [[{ "id": "light", "text": "Hold up your light", "enabled": false, "hint": "You carry no light" }, { "id": "home", "text": "Say you are going in", "enabled": true, "hint": "Be under a roof within the hour" }, { "id": "pay", "text": "Pay the fine (6 copper)", "enabled": true, "hint": "And no more is said tonight" }, { "id": "w
CHECK ok   OS07 0 SCRIPT ERROR []
TEST own_story frontier_colonies FAIL (9 checks, 3 failed)
```

test_own_story_frontier.once_more:
```
CHECK FAIL OS02 played by keys to a public end [["b1:board", "b1:wall", "b2:hear", "b3:more", "b4:crooked", "b5:clock", "b6:clock"], "alone", 4, true, [{ "due": true, "step": 24, "stage": "iter 6", "goal": "Twelve Beams: tell Emeric of Pellenmere which way to cut the beams, at the timber by the south road, day or night.", "prompt": "[@interact] Look at the bed", "pins": ["The Sunken Flagon", "Emer
CHECK FAIL OS03 it is to be seen in the town, and the square says how it ended ["", "", true]
```

test_pack_whole_e2e:
```
CHECK FAIL PW3 the prompt names the place and its kind: [@interact] Go down into The Black Diggings of Sawyer / Well within your strength. / Droppings and a reek of nests. / An old peat cutting; a den, three chambers past the mouth: a few minutes' work 
TEST pack_whole_play FAIL (31 checks, 1 failed)
CHECK FAIL part play, a start of its own with the mod on: ends with 1 after 322 s 
TEST pack_whole_e2e FAIL (1 checks, 1 failed)
```

test_place_bodies:
```
FAIL PB2 plague_village: grows within its bounds  [seed 0: near 91975, far 9913, walls 11361, 2550 ms]
FAIL PB2 cliff_dwellings: grows within its bounds  [seed 0: near 59936, far 7646, walls 19974, 2608 ms, seed 1: near 61496, far 8166, walls 19124, 4522 ms]
```

test_place_bodies_walk:
```
FAIL PW6 fishing_weir up to it where the land falls away  [act:help, stopped at (0.0, -0.5, 7.2)]
FAIL PW6 frozen_ship up to it where the land falls away  [act:search, stopped at (0.4, 1.6, -0.3)]
FAIL PW3 frozen_ship 112 in by its way and out again  [in, at (0.0, 0.7, 0.9), wanted (0.0, 0.9, -1.3)]
FAIL PW7 frozen_ship 112 in by its way when all is done that can be done there  [at (0.0, 0.7, 0.9), wanted (0.0, 0.9, -1.3)]
```

test_playtest3_wave2:
```
  [FAIL] B1 :: taproom killing alerts the room (>=4 witnesses, patrons flee/engage, 0 calm seated bystanders) — witnesses=7 reacting=1 calm_seated=0 outlaw=true
SUMMARY: 16/17 PASS, 1 FAIL
```

test_playtest3_wave2.on_66d7fd8655:
```
  [FAIL] B1 :: taproom killing alerts the room (>=4 witnesses, patrons flee/engage, 0 calm seated bystanders) — witnesses=7 reacting=1 calm_seated=0 outlaw=true
SUMMARY: 16/17 PASS, 1 FAIL
```

test_prop_collision:
```
  [FAIL] SHAPE :: 16 grounded props to check (10 placed, the raided cart, 5 waystone stones) — found 18
  [FAIL] REACH :: hunters_trailhead opens from 1.5 m beyond its use point, a spot 1.38 m clear of every prop box — open=false nearest=hunters_trailhead
  [FAIL] REACH :: wildlife_tracking_blind opens from 1.5 m beyond its use point, a spot 1.25 m clear of every prop box — open=false nearest=wildlife_tracking_blind
  [FAIL] REACH :: every mechanic on a grounded prop still opens (17 of them) — 15/17
```

test_puzzle_sounds:
```
  [FAIL] PS3 all 23 sounds have a file ["wrong: impact_stone"]
```

test_quarters:
```
FAIL seed 1 hamlet_5: no fault ["hamlet_5 quarter q0 forge_yard: its middle is a smith_stock, not its forge_yard"]
QUARTERS: 1 FAILED
```

test_region_safety:
```
FAIL R1 the loading card came up 747 ms into the 6612 ms hold and is gone once he is set down
REGION SAFETY: FAILED (89 passed, 1 failed)
```

test_region_safety.alone:
```
FAIL R1 the loading card came up 889 ms into the 9910 ms hold and is gone once he is set down
REGION SAFETY: FAILED (89 passed, 1 failed)
```

test_region_safety.on_66d7fd8655:
```
FAIL R1 the loading card came up 767 ms into the 7020 ms hold and is gone once he is set down
REGION SAFETY: FAILED (89 passed, 1 failed)
```

test_rooms_kinds_1:
```
  [FAIL] ROOM mine_head            1   open 24 taken 17% uses 2 pieces 4 | mend 1 | loose 3 moved [] left ["bed"] # mend: 1 of 3 sets left out: mend it by hand
  [FAIL] ROOM hold_store           1 P open 52 taken 21% uses 2 pieces 8 | clip 2 | loose 0 moved [] left [] # clip: small_sack in the building 10 at (38, 23, 102); small_sack in the building 10 at (108, 23, 102)
  [FAIL] ROOM hold_store           2 P open 52 taken 21% uses 2 pieces 8 | clip 2 | loose 0 moved [] left [] # clip: small_sack in the building 10 at (38, 23, 102); small_sack in the building 10 at (108, 23, 102)
  [FAIL] ROOM hold_store           3 P open 52 taken 21% uses 2 pieces 8 | clip 2 | loose 0 moved [] left [] # clip: small_sack in the building 10 at (38, 23, 102); small_sack in the building 10 at (108, 23, 102)
```

test_rooms_kinds_2:
```
  [FAIL] ROOM trading_post         1 P open 28 taken 30% uses 2 pieces 12 | way 1 | loose 1 moved [["barrel",[0,2]]] left [] # way: shop_counter_merchant 12
```

test_said_gestures:
```
FAIL: SG1 every gesture in the data has a row  (59 gestures in 434 files, without: ["*Odo, if he comes.*", "*bring bread.*", "*nearly*", "*there*"])
```

test_settlement_actors:
```
SCRIPT ERROR: Cannot call method 'get' on a null value.
SCRIPT ERROR: Cannot call method 'get' on a null value.
FAIL the whole suite without one script error (2) res://world/wild/wild_encounters.gd:1605 WildEncounters.now_min Cannot call method 'get' on a null value. 
FAILED (1)
```

test_settlement_placement:
```
FAIL nothing loose, nothing askew: 2 faults { "way": 1, "hamlet_1": 1 }
FAIL a well in the middle of the way is caught
SUMMARY 2 FAILED
```

test_settlement_placement.on_66d7fd8655:
```
FAIL nothing loose, nothing askew: 2 faults { "way": 1, "hamlet_1": 1 }
FAIL a well in the middle of the way is caught
SUMMARY 2 FAILED
```

test_siege_asked:
```
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
```

test_siege_newcomer:
```
FAIL [SN4] a day on the walls: done for today, and come again  (Help Belorgard hold out: man the walls, fetch grain or buy a truce, at the siege lines.)
```

test_siege_newcomer.once_more:
```
FAIL [SN4] a day on the walls: done for today, and come again  (Help Belorgard hold out: man the walls, fetch grain or buy a truce, at the siege lines.)
```

test_site_presets:
```
  [FAIL] [P6a] eight real regions: at most one of each a world, only where it fits, the same twice, the region's own digest untouched -- ["world 1: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 2: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 3: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 4: made_bearers_fire_
SUMMARY: 90/91 PASS, 1 FAIL, 293.4 s
```

test_sk_magic_marks:
```
FAIL MK11 a rotted hand is spoken of and trusted less, a light on him moves the devout  [by the interact key: . 460 greetings: 0 speak of a clean hand, 75 of a grey one, 19 of the light; charm in all -152, rotted -612, lit -98]
```

test_sk_magic_marks.on_66d7fd8655:
```
FAIL MK11 a rotted hand is spoken of and trusted less, a light on him moves the devout  [by the interact key: . 460 greetings: 0 speak of a clean hand, 75 of a grey one, 19 of the light; charm in all -136, rotted -596, lit -82]
```

test_town_near_places:
```
FAIL NPb2 Evebrook: each of 43 doors opens its own card  [["\'The Ale Hall of Evebrook\' said \'[@interact] Trade with Hrafnvard Svartung\', card \'What sells where\'", "\'Orvald\'s Counting House\' said \'[@interact] Trade with Orvald Eyvung\', card \'The Painted Mare\'", "\'The Hall of the Worshipful Company\' said \'[@interact] Trade with Una Svartung\', card \'The Sign of the Hop Pole\'", "\'T
```

test_town_near_places.on_66d7fd8655:
```
FAIL NPc2 Fenothas: each of 47 doors opens its own card  [["\'The Sign of the Shears\' said \'[@interact] Trade with Morith Balbane\', card \'The Drawn String\'", "\'The Bright Shaving\' said \'[@interact] Trade with Collan Duneck\', card \'The Smoking Clamps\'"]]
```

test_w_road_post_pays:
```
  [FAIL] [RPp] planted: the home knows nothing of its neighbours  -- [{ "clear": 44.7, "best": 252, "days": [252, 29, 112, 38, 32, 0, 106, 99, -8, -23] }, "cured", { "clear": 26.4, "best": 109, "days": [79, 109, 10, 53, 30, 20, 52, 56, 24, 21] }]
```

test_home_land_climate, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

ok   temperate: the meadow it was made in
ok   frozen: each of its lands comes: { "taiga": 200 }
ok   frozen: taiga is a land without a coast
ok   taiga is known
ok   cold: each of its lands comes: { "birch_hills": 93, "highland_moor": 107 }
ok   cold: highland_moor is a land without a coast
ok   highland_moor is known
ok   cold: birch_hills is a land without a coast
ok   birch_hills is known
ok   warm: each of its lands comes: { "laurel_forest": 93, "olive_terraces": 107 }
ok   warm: olive_terraces is a land without a coast
ok   olive_terraces is known
ok   warm: laurel_forest is a land without a coast
ok   laurel_forest is known
ok   hot: each of its lands comes: { "cactus_scrub": 93, "savanna": 107 }
ok   hot: savanna is a land without a coast
ok   savanna is known
ok   hot: cactus_scrub is a land without a coast
ok   cactus_scrub is known
ok   a word that is no land is the meadow
ok   every world's word is a land the basin can wear: { "daggerfall_classic": "steppe", "dark_age": "", "free_cities": "", "frontier_colonies": "deepwood", "old_empire": "", "shattered_provinces": "highland_moor" }
ok   daggerfall_classic begins in steppe
ok   daggerfall_classic: a climate the player chose goes before it
ok   frontier_colonies begins in deepwood
ok   frontier_colonies: a climate the player chose goes before it
ok   shattered_provinces begins in highland_moor
ok   shattered_provinces: a climate the player chose goes before it
ok   deepwood is a land, without a coast
ok   highland_moor is a land, without a coast
ok   steppe is a land, without a coast
ok   taiga is a land, without a coast
ok   birch_hills is a land, without a coast
ok   olive_terraces is a land, without a coast
ok   laurel_forest is a land, without a coast
ok   savanna is a land, without a coast
ok   cactus_scrub is a land, without a coast
ok   deepwood wears what there is
ok   highland_moor wears what there is
ok   taiga wears what there is
ok   olive_terraces wears what there is
ok   laurel_forest wears what there is
ok   savanna wears what there is
ok   cactus_scrub wears what there is
ok   steppe wears what there is
ok   a temperate journey: no other land
ok   a hot journey of seed 7: savanna
ok   the valley was built in it
ok   the same ground and the same 35 houses
ok   it is taken along to other scenes
ERROR: Condition "ret.is_empty()" is true. Returning: ret
   at: raw_to_base64 (core/core_bind.cpp:1364)
   GDScript backtrace (most recent call first):
       [0] to_dict (res://world/mapknow/map_knowledge.gd:512)
       [1] _read_part (res://core/game_session.gd:613)
       [2] _collect_game_plan (res://core/game_session.gd:649)
       [3] take_for_save (res://core/game_session.gd:916)
       [4] save_to_file (res://core/game_session.gd:901)
       [5] save_valley (res://scenes/valley/valley_session.gd:3357)
       [6] action_quick_save (res://scenes/valley/living_valley.gd:4578)
       [7] _run (res://tests/saves/test_home_land_climate.gd:87)
       [8] open (res://tests/saves/home_land_lib.gd:18)
ok   it is saved
ok   the mountains round a frozen valley are drawn as its land, not as bare numbers
ok   a frozen journey: the mill's bay is ice (584 boxes)
ok   it bears where the water stands still (1260 places) and nowhere on the river (9221); wrong in 0
ok   loaded: savanna again
WARNING: DungeonBarrowSave: barrow state is for another barrow (layout 85647cfd1836); the barrow starts fresh
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] attach (res://world/dungeons/dungeon_barrow_save.gd:98)
         [1] bind (res://world/dungeons/dungeon_barrow_save.gd:58)
         [2] _build_embedded_dungeon (res://scenes/valley/valley_world.gd:2351)
         [3] build_valley (res://scenes/valley/valley_world.gd:533)
         [4] _ready (res://scenes/valley/living_valley.gd:668)
         [5] open (res://tests/saves/home_land_lib.gd:15)
         [6] _run (res://tests/saves/test_home_land_climate.gd:133)
         [7] close (res://tests/saves/home_land_lib.gd:24)
ok   a journey from before the word keeps its meadow, whatever the menu's rules say
SUMMARY PASS
```

test_site_ladders, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.752, 0.0, -0.729492), move_dir (1.0, 0.0, 0.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA2 level 0: takes it true, reaches its end true, the key there leads to level 1, and out again true
   he stands at (0.06377, 0.0, 1.700012) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.008047, 0.158203, 0.762146), move_dir (0.070905, 0.0, 0.997483); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA3 level 1: takes it true, reaches its end true, the key there leads to level 0
  [PASS] LA4 dropped a metre before it he stands at (0.000195, 0.0, 1.0) (up, aside, out), stays there true, takes it after true
   he stands at (2.750196, 0.0, -0.900024) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.750196, -0.00293, -0.434326), move_dir (0.000379, 0.0, 1.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA5 level 1: takes it true, reaches its end true, the key there leads to level 0, and out again true
   he stands at (0.000195, 0.0, 1.700195) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.009334, 0.136658, 0.772461), move_dir (-0.998272, 0.0, 0.058756); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA6 level 0: takes it true, reaches its end true, the key there leads to level 1
  [PASS] LA7 the shafts' rungs are heard as iron: { &"rung_iron": 56 }
SUMMARY test_site_ladders: 7 passed, 0 failed
```
