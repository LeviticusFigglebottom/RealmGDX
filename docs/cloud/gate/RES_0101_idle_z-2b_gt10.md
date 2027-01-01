# Result 0101_idle_z-2b_gt10 (FINAL, complete, by GT10)
- branch: claude/cloud-z-p4-2b @ c8fdc7b2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **44 suites green, 6 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 21

1 name(s) not on the commit asked, not run.

Not asked for: the queue is empty, and STATUS_Z (section 5) says that 2b's tip has had few suites. These are the suites of its section 2, step 3, on the tip as it stands, without the arrows, then those last run before DB, the sword and PERF came in. db_after_reach, practice_arms and first_evening_keys are Z's own on this tip and are not run again.
**Taken by GT10, 15:57 UTC: test_every_script_loads, test_reach_evening, test_talk_menu, test_leaving_early, test_first_page, test_launcher, test_item_loop, test_worn_tools, test_arms_worn, test_hand_grip, test_spear_stands, test_viewmodel_coverage, test_weapon_fit, test_yard_lessons_near, test_prop_solids.** What is not named here is free.
**Taken by GT10, 15:57 UTC: test_one_truth, test_talk_stays, test_first_evening_hall, test_orientation_line, test_errands_walked, test_talk_scenes, test_place_word, test_first_evening, test_journey_experiences, test_your_place, test_takeover_anyone, test_take_over_anyone, test_config_menu_offer.** What is not named here is free.
**Taken by GT10, 16:45 UTC: probe_reach -- --seed=11 --place=town, probe_reach -- --seed=23 --place=town, probe_reach -- --seed=42 --place=town, probe_reach -- --seed=77 --place=town, probe_reach -- --seed=4242 --place=town.** What is not named here is free.
**Taken by GT10, 16:45 UTC: test_evening_by_mouse, test_bed_at_the_bar, test_compass_goal, test_orientation_live, test_followups, test_z_first_hour, test_sk_house_burns, test_db_bosses_e2e, test_foe_ford, test_trade_window, test_stall_window, test_map_country, test_mouse_business, test_n_evening_e2e, test_killing_in_the_hall, test_town_services_gate.** What is not named here is free.

STATUS_Z asks whether PERF's cure stays in 2b. What I saw of it on PERF's own commit 24006903 (the run on this tip is below when it is through):
**test_leaving_early, its first run on Linux: LE3 and LE6 red, the other five rows green.**
- **Measured (LE3, the pool full):** exit code 134 in both of the suite's tries. `child=pool` alone, by hand: aborted once, still standing after 60 s twice and after 45 s once (the main thread at a full core). In the run that aborted it says `WORKERS_END waited 3201 ms, not all came`.
- **My reading, not proved:** four cores give the pool one low-priority thread (workers_end.gd: 30 % of the threads, at least one). The test's 40 low tasks of 40 to 99 ms each are then about 2.8 s of work one after another, and the one that waits for another comes on top: more than LONGEST_MS, 3000. So not all come; in a test `may_end` is false, so the program goes the engine's own way out with work still in the queue, and that way aborts or hangs, as the head of workers_end.gd says it may. In the game itself `may_end` is true and the program ends itself at that point.
- **So for a player with few cores:** what the net could not wait out in 3 s is cut off, not waited for. Whether that is well for what else is in work (the save row, LE5, is green) is the lane's to say.
- LE6: the slowest was gone after 10745 ms, the limit is ten seconds; by the clock, with another game beside it.

The probe_reach rows are walks, no verdict: their lines are printed whole below.
**test_leaving_early on this tip: the same two rows red as on PERF's commit** (LE3 twice 134; LE6: 13963 ms, and that is LE1, the program left while the inn is built behind the card; the limit is ten seconds). Another game ran beside it on four cores.
test_stall_window: no such suite on this commit.
**test_mouse_business MB7 (farewell by a click ends the talk) is red twice here,** and was green on f0f850e798, b5a531f561, b135b75da3 and 1653ab8980 today. It runs once on the named head 66d7fd8655, to say whether 2b did it.
**test_mouse_business MB7 is not 2b's: the same row is red on the named head 66d7fd8655.** The test looks for a button "Farewell" in the talk it opens and finds none ("not there"); the four greens of today are on branches without PEOPLE's newest menu, so the word on the button, or the row, has changed with it. For PEOPLE or INTERFACE: does the talk of the first evening still have a way out by a click?
test_leaving_early, the repeat: LE3 red again, LE6 green (so LE6 is the clock).
test_town_services_gate runs a seed at a time: whole, it outgrew the memory after 25 minutes (31 rows green by then, one red: Evorias, seed 5, witness, 1 of 2 said so).
**test_map_country CM16 and CM13 are red on the named head 66d7fd8655 too:** not 2b's.
**For Z, PEOPLE and the lead: a fault of the NAMED HEAD 66d7fd8655, gone on 2b's tip.** test_town_services_gate, seed 5: the same seven rows red twice on the head; on c8fdc7b2dc that seed is green twice but for one row (Evorias, witness). In Uliamund (gaol, court, houses for sale) and Evorias (healer, watch, stable) the prompt at the door is the right one, and after E, four times, the door's own card does not stand; the card's rows are "evening:counter, sleep, chest, leave". The test does not tell whether that is a wrong card that opened or one left from before. E is a real key press; the walk to the door is not (the test sets the body along a straight line), so nobody has yet met it by feet. The town tests' tools are the same on both shas, so what cures it is in 2b's game files; which change, I have not looked for.
**STOPPED, 1 January, on the owner's word.** Not run on c8fdc7b2dc: test_town_services_gate seeds 7 and 8; seed 6 was ended in its first town's rows (8 green, none red).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | c8fdc7b2 | pass | 148 | 3.7 | 0 |
| test_reach_evening | c8fdc7b2 | pass | 534 | 6.0 | 0 |
| test_talk_menu | c8fdc7b2 | pass | 528 | 6.4 | 0 |
| test_leaving_early | c8fdc7b2 | **FAIL** rc=1 | 767 | 10.0 | 0 |
| test_first_page | c8fdc7b2 | pass | 158 | 3.9 | 0 |
| test_launcher [--fixed-fps 60] | c8fdc7b2 | pass | 233 | 7.4 | 0 |
| test_item_loop | c8fdc7b2 | pass | 50 | 3.7 | 0 |
| test_worn_tools | c8fdc7b2 | pass | 56 | 3.7 | 0 |
| test_arms_worn [--fixed-fps 60] | c8fdc7b2 | pass | 52 | 3.7 | 0 |
| test_hand_grip [--fixed-fps 60] | c8fdc7b2 | pass | 68 | 3.8 | 0 |
| test_spear_stands [--fixed-fps 60] | c8fdc7b2 | pass | 48 | 3.7 | 0 |
| test_viewmodel_coverage | c8fdc7b2 | pass | 56 | 3.7 | 0 |
| test_weapon_fit [--fixed-fps 60] | c8fdc7b2 | pass | 62 | 3.8 | 0 |
| test_yard_lessons_near [--fixed-fps 60] | c8fdc7b2 | pass | 319 | 5.0 | 0 |
| test_prop_solids | c8fdc7b2 | pass | 50 | 3.7 | 0 |
| test_one_truth | c8fdc7b2 | pass | 213 | 4.9 | 0 |
| test_talk_stays | c8fdc7b2 | pass | 383 | 6.1 | 0 |
| test_first_evening_hall | c8fdc7b2 | pass | 436 | 5.7 | 0 |
| test_orientation_line | c8fdc7b2 | pass | 54 | 3.4 | 0 |
| test_errands_walked | c8fdc7b2 | pass | 472 | 5.5 | 0 |
| test_talk_scenes | c8fdc7b2 | pass | 211 | 6.9 | 0 |
| test_place_word | c8fdc7b2 | pass | 52 | 3.7 | 0 |
| test_first_evening | c8fdc7b2 | pass | 261 | 5.5 | 0 |
| test_journey_experiences | c8fdc7b2 | pass | 221 | 5.4 | 0 |
| test_your_place | c8fdc7b2 | pass | 291 | 5.6 | 0 |
| test_takeover_anyone | c8fdc7b2 | pass | 72 | 3.7 | 0 |
| test_take_over_anyone | c8fdc7b2 | pass | 317 | 5.4 | 0 |
| test_config_menu_offer | c8fdc7b2 | pass | 70 | 3.7 | 0 |
| probe_reach -- --seed=11 --place=town | c8fdc7b2 | pass | 592 | 6.1 | 0 |
| probe_reach -- --seed=23 --place=town | c8fdc7b2 | pass | 881 | 6.3 | 0 |
| probe_reach -- --seed=42 --place=town | c8fdc7b2 | pass | 654 | 6.2 | 0 |
| probe_reach -- --seed=77 --place=town | c8fdc7b2 | pass | 960 | 6.7 | 0 |
| probe_reach -- --seed=4242 --place=town | c8fdc7b2 | pass | 879 | 6.6 | 0 |
| test_evening_by_mouse | c8fdc7b2 | pass | 385 | 5.7 | 0 |
| test_bed_at_the_bar | c8fdc7b2 | pass | 138 | 4.6 | 0 |
| test_compass_goal | c8fdc7b2 | pass | 163 | 5.0 | 0 |
| test_orientation_live | c8fdc7b2 | pass | 361 | 5.4 | 0 |
| test_followups [--fixed-fps 60] | c8fdc7b2 | pass | 74 | 5.6 | 0 |
| test_z_first_hour | c8fdc7b2 | pass | 225 | 5.3 | 0 |
| test_sk_house_burns | c8fdc7b2 | pass | 289 | 5.3 | 0 |
| test_db_bosses_e2e | c8fdc7b2 | pass | 231 | 5.9 | 0 |
| test_foe_ford | c8fdc7b2 | pass | 48 | 3.6 | 0 |
| test_trade_window | c8fdc7b2 | pass | 68 | 3.7 | 0 |
| test_stall_window | c8fdc7b2 | **NOT RUN** | 0 |  | 0 |
| test_map_country | c8fdc7b2 | **FAIL** rc=1 | 468 | 5.7 | 0 |
| test_mouse_business | c8fdc7b2 | **FAIL** rc=1 | 213 | 5.0 | 0 |
| test_n_evening_e2e | c8fdc7b2 | pass | 532 | 6.0 | 0 |
| test_killing_in_the_hall | c8fdc7b2 | pass | 1259 | 5.6 | 0 |
| test_leaving_early (once more) | c8fdc7b2 | **FAIL** rc=1 | 670 | 9.6 | 0 |
| test_mouse_business (once more) | c8fdc7b2 | **FAIL** rc=1 | 211 | 5.0 | 0 |
| test_mouse_business (base) | 66d7fd86 | **FAIL** rc=1 | 191 | 4.9 | 0 |
| test_map_country (once more) | c8fdc7b2 | **FAIL** rc=1 | 401 | 5.7 | 0 |
| test_map_country (base) | 66d7fd86 | **FAIL** rc=1 | 381 | 5.7 | 0 |
| test_town_services_gate (seed5_base) | 66d7fd86 | **FAIL** rc=1 | 899 | 6.2 | 0 |
| test_town_services_gate (seed5) | c8fdc7b2 | **FAIL** rc=1 | 1017 | 6.2 | 0 |
| test_town_services_gate (seed5_base_again) | 66d7fd86 | **FAIL** rc=1 | 839 | 6.2 | 0 |

**test_leaving_early** @ c8fdc7b2 (rc=1, 767 s)
```
FAIL LE3: left with the pool full: exit code 134, 3361 ms after it was told
FAIL LE3: left with the pool full: exit code 134, 3386 ms after it was told
FAIL LE6: the slowest was gone after 13963 ms
```

probe_reach -- --seed=11 --place=town @ c8fdc7b2, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
PAGE step [4, true, ["hub Belorgard (Village)", "hamlet_1 Halafell (Town)", "hamlet_2 Belunford (Village)", "hamlet_3 Beliawyn (Village)"]]
HOME-WORD at the page: ["Belorgard"] in "Belorgard"
HOME-WORD at the page: ["Sunken Flagon"] in "The Sunken Flagon"
HOME-WORD at the page: ["Marta"] in "The inn on the square. Marta keeps the fire, the beds and the news."
HOME-WORD at the page: ["Belorgard"] in "A newcomer to Belorgard"
HOME-WORD at the page: ["Belorgard"] in "Step into the life of someone in Belorgard: their household, standing and history become yours."
HOME-WORD at the page: ["Belorgard"] in "Beginning in Belorgard as a newcomer"
PAGE offers ["Place_hub", "Place_hamlet_1", "Place_hamlet_2", "Place_hamlet_3"]
PAGE button ["hamlet_1", true]
PAGE chosen hamlet_1
HOME-WORD at the page, chosen: ["Belorgard"] in "Only in Belorgard can you step into the life of someone who already lives there."
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 64 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (500, 440): timber, street round timber_yard, 31 buildings, fenfolk, pine_upland
region settlement hamlet_3 "Beliawyn" at (-340, 540): grain, green round green, 30 buildings, fenfolk, temperate_meadow
ValleyWorld arrival: Actor1001 held at (260.00, 24.55, -560.00) until the ground there is live
journey start.place hamlet_1 -> (260.0, 24.55, -560.0), player at (260.0, 24.55, -560.0)
ValleyWorld arrival: Actor1001 set down at (260.00, 24.55, -560.00) after 4.7 s
ARRIVAL ["chosen", "Halafell", "town", "he stands 57 m from its middle, 617 m from Belorgard\'s"]
HOME-WORD at arrival: ["Belorgard"] in "Talk to Runa Hollis, family on the move bound for Belorgard"
  SCREEN War
  SCREEN days old: 1 battles won, 0 lost. Our host in the field is 309 men strong, …
  SCREEN Steel arming sword
  SCREEN Talk to Runa Hollis, family on the move bound for Belorgard
  SCREEN Halafell has work for willing hands, at Rintje's Sundries: Ask for an odd job (an hour's carrying).
  SCREEN theirs 0.
FIRST LINE ["waiting", "", "goal", "Halafell has work for willing hands, at Rintje\'s Sundries: Ask for an odd job (an hour\'s carrying).", "hour 15.2"]
PEOPLE [true, 181]
HUD in the middle ["Halafell has work for willing hands, at Rintje\'s Sundries: Ask for an odd job (an hour\'s carrying).", ""]
REACH shop ["inn", "The Weary Boot", "15.3 h", "prompt", "[@interact] Take a room at The Weary Boot", "card", ["beds", "buy", "sell", "act:hearth_tales", "act:haunted_chamber", "act:wash_pots", "act:lift_purse", "about:town", "own:buy:s216172782113783831:inn", "own:lease:s216172782113783831:inn", "school:ask", "service:bed", "leave"], "\"The muster took half the rooms. Officers don\'t pay, you know.\""]
  wares ["buy:hot_supper", "buy:mulled_cup", "buy:hot_bath", "buy:road_bundle", "buy:spiced_wine", "buy:punt_mooring", "buy:eel_stew", "back"]
REACH shop ["smith", "The Bellows and Tongs", "15.4 h", "prompt", "[@interact] Trade with Klaaven van Lisdam", "card", ["wares", "buy:tools_weapons", "buy:iron", "haggle", "talk", "steal", "leave"], ""]
REACH shop ["apothecary", "Marke\'s Physic", "15.5 h", "prompt", "[@interact] Consult Marke\'s Physic", "card", ["talk", "buy", "sell", "act:diagnosis", "act:guess_the_jar", "act:gather_for_keeper", "act:palm_vial", "about:town", "own:buy:s216172782113783831:apothecary", "own:lease:s216172782113783831:apothecary", "service:bench", "service:healer", "leave"], "\"The army surgeons bought my yarrow. Come back next week.\""]
  wares ["buy:broth_tincture", "buy:silverleaf", "buy:sleep_draught", "buy:theriac", "buy:silk_bandage", "buy:bog_myrtle", "back"]
REACH shop ["temple", "The Dyke Chapel", "15.6 h", "prompt", "[@interact] Enter The Dyke Chapel", "card", ["talk", "buy", "sell", "act:pray", "act:cast_lots", "act:ring_bell", "act:vigil", "act:alms", "act:pride_bell_touch", "act:rob_box", "about:town", "own:buy:s216172782113783831:temple", "own:lease:s216172782113783831:temple", "school:ask", "leave"], "\"We bless the swords and we bury the men who carried them. Both, every week.\""]
  wares ["buy:votive_candle", "buy:prayer_token", "buy:holy_water", "buy:willow_tonic", "buy:dole_loaf", "buy:silver_icon", "buy:relic_touch", "buy:vigil_candle", "back"]
REACH shop ["guard_tower", "Douwrt\'s Tower", "15.6 h", "prompt", "[@interact] Climb Douwrt\'s Tower", "card", ["talk", "buy", "sell", "act:night_watch", "act:climb_view", "act:spot_contest", "act:pinch_horn", "about:town", "own:buy:s216172782113783831:guard_tower", "own:lease:s216172782113783831:guard_tower", "service:watch", "leave"], "\"Double watch. Banners on the ridge two days ago, and the brazier\'s kept hot.\""]
  wares ["buy:brazier_coals", "buy:watchmans_tea", "buy:signal_horn", "buy:spyglass_hire", "buy:old_spyglass", "back"]
REACH shop ["gaol", "The Halafell Clink", "15.7 h", "prompt", "[@interact] Visit The Halafell Clink", "card", ["talk", "beds", "buy", "sell", "act:prisoner_secret", "act:pay_bail", "act:night_shift", "act:break_out", "about:town", "own:buy:s216172782113783831:gaol", "own:lease:s216172782113783831:gaol", "leave"], "\"Prisoners of war in the long cell. Don\'t talk to the tall one.\""]
  wares ["buy:prison_gruel", "buy:confiscated_knife", "buy:manacles", "buy:visitors_wine", "back"]
REACH shop ["courthouse", "The Halafell Assize", "15.8 h", "prompt", "[@interact] Enter The Halafell Assize", "card", ["buy", "sell", "act:bet_verdict", "act:juror", "act:plead_case", "act:doctor_rolls", "about:town", "own:buy:s216172782113783831:courthouse", "own:lease:s216172782113783831:courthouse", "leave"], "\"Deserters and spies. The gallery is full and the rope is new.\""]
  wares ["buy:sealed_copy", "buy:writ_of_debt", "buy:gallery_pie", "buy:notarised_deed", "buy:lawyers_brief", "back"]
REACH shop ["general_shop", "Rintje\'s Sundries", "15.8 h", "prompt", "[@interact] Shop at Rintje\'s Sundries", "card", ["talk", "buy", "sell", "act:haggle", "act:gossip", "act:odd_job", "act:lift", "about:town", "own:buy:s216172782113783831:general_shop", "own:lease:s216172782113783831:general_shop", "pledge:open", "service:wheel", "service:buyer", "leave"], "\"Everyone wants rope and oil this month. I wonder why.\""]
  wares ["buy:trail_bread", "buy:lamp_oil", "buy:rope", "buy:grain_sack", "buy:cloth_bolt", "buy:spice_twist", "buy:peat_bricks", "back"]
REACH shop ["stable", "The Hay and Halter", "15.9 h", "prompt", "[@interact] Visit The Hay and Halter", "card", ["talk", "buy", "sell", "act:race_bet", "act:ride_the_unbroken", "act:muck_out", "act:steal_tack", "about:town", "own:buy:s216172782113783831:stable", "own:lease:s216172782113783831:stable", "leave"], "\"Requisitioned, every one with four legs. I\'m feeding the lame ones.\""]
  wares ["buy:oat_feed", "buy:groom_full", "buy:stall_night", "buy:new_shoes", "buy:saddle_oil", "buy:barding_polish", "buy:punt_hire", "back"]
REACH shop ["bank", "Klaake\'s Counting House", "16.0 h", "prompt", "[@interact] Do business at Klaake\'s Counting House", "card", ["buy", "sell", "act:count_takings", "act:venture", "act:debtors_board", "act:crack_vault", "about:town", "bank:account", "bank:credit", "bank:note", "own:buy:s216172782113783831:bank", "own:lease:s216172782113783831:bank", "school:ask", "leave"], "\"The guards are doubled and the rates are up. Wars are expensive for everyone.\""]
  wares ["buy:money_belt", "buy:wax_seal", "buy:lockbox", "back"]
REACH shop ["town_hall", "The Dyke Hall of Halafell", "16.1 h", "prompt", "[@interact] Enter The Dyke Hall of Halafell", "card", ["buy", "sell", "act:petition", "act:pay_taxes", "act:read_notices", "act:council_lottery", "act:forge_licence", "about:town", "own:buy:s216172782113783831:town_hall", "own:lease:s216172782113783831:town_hall", "own:found:s216172782113783831", "school:ask", "service:hall", "leave"], "\"War levy notices on the board. Every household pays or sends a son.\""]
  wares ["buy:market_licence", "buy:town_charter_copy", "buy:burgess_seal", "buy:freedom_of_town", "back"]
REACH shop ["tavern", "The Hog in Armour", "16.1 h", "prompt", "[@interact] Drink at The Hog in Armour", "card", ["talk", "buy", "sell", "act:knucklebones", "act:arm_wrestle", "act:sing_for_supper", "act:skim_till", "about:town", "matter:tell:s216172782113783831", "own:buy:s216172782113783831:tavern", "own:lease:s216172782113783831:tavern", "school:ask", "service:table", "service:barrel", "leave"], "\"The recruiting sergeant buys rounds by the bar. Don\'t take his shilling.\""]
  wares ["buy:brown_ale", "buy:strong_ale", "buy:meat_pie", "buy:small_beer", "buy:fine_wine", "buy:game_pie", "buy:eel_pie", "back"]
REACH shop ["guildhall", "Pier Hall", "16.2 h", "prompt", "[@interact] Enter Pier Hall", "card", ["buy", "sell", "act:join", "act:dues", "act:feast", "act:apprentice_task", "act:masterpiece", "act:outside_trade", "act:strongbox", "about:town", "service:buyer", "own:buy:s216172782113783831:guildhall", "own:lease:s216172782113783831:guildhall", "school:ask", "leave"], "This is the hall of the fishmongers and cooks. Their shops here: Wieke\'s Pot, Douwmer\'s Wharf and Harrt\'s Pans.\n\n\"The crown has ordered swords and wagons. Every journeyman is working double.\""]
  wares ["buy:guild_cloth", "buy:guild_tools", "buy:guild_ale", "buy:trade_badge", "buy:task_book", "buy:fine_wool", "buy:guild_silver", "back"]
REACH shop ["bakery", "The Warm Loaf", "16.3 h", "prompt", "[@interact] The Warm Loaf (shut: opens at 04:00)", "card", ["act:coin_in_cake", "act:dawn_shift", "act:baking_contest", "act:break_in", "about:town", "own:buy:s216172782113783831:bakery", "own:lease:s216172782113783831:bakery", "leave"], "The door is barred. The Warm Loaf opens at 04:00."]
REACH shop ["cookshop", "Wieke\'s Pot", "16.4 h", "prompt", "[@interact] Eat at Wieke\'s Pot", "card", ["talk", "buy", "sell", "act:pie_eating", "act:mystery_stew", "act:turn_the_spit", "act:snatch_pie", "about:town", "own:buy:s216172782113783831:cookshop", "own:lease:s216172782113783831:cookshop", "service:kitchen", "leave"], "\"Soldiers eat first and pay last. You\'re next after them.\""]
  wares ["buy:pottage", "buy:sausage_stick", "buy:pie_porter", "buy:roast_plate", "buy:pigeon_pie", "buy:eel_jelly", "back"]
REACH shop ["tailor", "The Cut and Thread", "16.4 h", "prompt", "[@interact] Be measured at The Cut and Thread", "card", ["talk", "buy", "sell", "act:dress_for_the_hall", "act:needle_race", "act:pattern_book", "act:lift_cloak", "about:town", "own:buy:s216172782113783831:tailor", "own:lease:s216172782113783831:tailor", "service:loom", "leave"], "\"Livery for the muster, a hundred coats by Friday. Your mending can wait.\""]
  wares ["buy:wool_cloak", "buy:mend_clothes", "buy:stout_boots", "buy:plain_bolt", "buy:silk_gown", "buy:fur_mantle", "buy:tarred_coat", "buy:waders", "back"]
REACH shop ["warehouse", "The Halafell Staple", "16.6 h", "prompt", "[@interact] Enter The Halafell Staple", "card", ["talk", "buy", "sell", "act:day_labour", "act:rent_corner", "act:crate_auction", "act:pilfer_bay", "about:town", "own:buy:s216172782113783831:warehouse", "own:lease:s216172782113783831:warehouse", "leave"], "\"The army bought every bolt of cloth and every bar of iron. Twice the price, cash.\""]
  wares ["buy:bulk_grain", "buy:bulk_timber", "buy:bulk_stone", "buy:storage_corner", "buy:bulk_tools", "buy:bulk_luxury", "back"]
REACH shop ["wharf", "Douwmer\'s Wharf", "16.6 h", "prompt", "[@interact] Walk out on Douwmer\'s Wharf", "card", ["talk", "buy", "sell", "act:haul_cargo", "act:fish_pier", "act:boat_race", "act:nick_cargo", "about:town", "hamlet:settlement_hamlet_1_p45", "own:buy:s216172782113783831:wharf", "own:lease:s216172782113783831:wharf", "saved_for:see:boat", "saved_for:see:oilskin", "service:ferry", "leave"], "A half model of a boat hangs on the wall with eight notches cut in its keel. Seven have a mark beside them.\n\nA yellow coat hangs out of the wind and drips linseed oil into a dish. A cat is watching th"]
  wares ["buy:fresh_fish", "buy:fish_basket", "buy:ferry_token", "buy:tarred_rope", "buy:oysters", "buy:cabin_passage", "buy:eel_trap_catch", "back"]
REACH shop ["alchemist", "The Philosopher\'s Alembic", "16.8 h", "prompt", "[@interact] Enter The Philosopher\'s Alembic", "card", ["talk", "buy", "sell", "act:rent_bench", "act:test_elixir", "act:transmutation", "act:pocket_vial", "about:town", "own:buy:s216172782113783831:alchemist", "own:lease:s216172782113783831:alchemist", "leave"], "\"The general wants a powder that goes bang. I have one. Stand back.\""]
  wares ["buy:vigour_elixir", "buy:red_tincture", "buy:cats_eye", "buy:universal_purge", "buy:quicksilver", "buy:golden_draught", "buy:phoenix_ash", "back"]
REACH shop ["money_changer", "Yvain the Changer", "16.8 h", "prompt", "[@interact] Change money at Yvain the Changer", "card", ["talk", "buy", "sell", "act:weigh", "act:coin_tray", "act:rate_talk", "act:assay_purse", "act:pass_clipped", "act:pyx_wager", "act:palm", "about:town", "bank:fx", "own:buy:s216172782113783831:money_changer", "own:lease:s216172782113783831:money_changer", "leave"], "\"Everyone is turning coin into something that fits in a boot.\""]
  wares ["buy:plate_cup", "buy:touchstone", "buy:coin_balance", "buy:gem_chip", "back"]
REACH shop ["library", "The House of Quills", "16.9 h", "prompt", "[@interact] Read at The House of Quills", "card", ["talk", "buy", "sell", "act:study_history", "act:stacks", "act:copy_work", "act:debate", "act:print_run", "act:bind_manuscript", "act:underground_press", "act:slip_book", "about:town", "own:buy:s216172782113783831:library", "own:lease:s216172782113783831:library", "school:ask", "leave"], "\"The captains come for maps. I give them maps. I do not give them the good maps.\""]
  wares ["buy:almanac", "buy:paper_ink", "buy:reading_hour", "buy:broadside", "buy:herbal", "buy:illuminated_hours", "back"]
REACH shop ["cooper", "The Bung and Stave", "17.0 h", "prompt", "[@interact] Step into The Bung and Stave", "card", ["talk", "buy", "sell", "act:raise_cask", "act:barrel_ride", "act:sound_the_row", "act:roll_away", "about:town", "own:buy:s216172782113783831:cooper", "own:lease:s216172782113783831:cooper", "leave"], "\"Biscuit barrels. I dream of biscuit barrels.\""]
  wares ["buy:ale_cask", "buy:wash_tub", "buy:bucket", "buy:tight_box", "buy:wine_tun", "back"]
REACH shop ["mill", "The Turning House", "17.1 h", "prompt", "[@interact] Go into The Turning House", "card", ["talk", "buy", "sell", "act:weigh_miller", "act:dress_stone", "act:sack_race", "act:sweep_floor", "about:town", "own:buy:s216172782113783831:mill", "own:lease:s216172782113783831:mill", "leave"], "\"The army\'s quartermaster has first call. And second.\""]
  wares ["buy:flour_sack", "buy:bran_meal", "buy:griddle_cake", "buy:stone_chip", "buy:white_flour", "back"]
REACH shop ["barracks", "The Halafell Watch House", "17.2 h", "prompt", "[@interact] Enter The Halafell Watch House", "card", ["talk", "buy", "sell", "act:drill", "act:arm_wrestle", "act:sparring", "act:lift_from_stores", "about:town", "own:buy:s216172782113783831:barracks", "own:lease:s216172782113783831:barracks", "school:ask", "leave"], "\"The lord\'s recruiting! A silver on signing and three meals a day. Step up!\""]
  wares ["buy:mess_stew", "buy:padded_jack", "buy:whetstone", "buy:iron_rations", "buy:mail_shirt", "buy:officers_brandy", "back"]
REACH shop ["saltworks", "Harrt\'s Pans", "17.3 h", "prompt", "[@interact] Go into Harrt\'s Pans", "card", ["talk", "buy", "sell", "act:rake_pans", "act:taste_brine", "act:salt_ring", "act:fill_pockets", "about:town", "own:buy:s216172782113783831:saltworks", "own:lease:s216172782113783831:saltworks", "leave"], "\"The army eats out of barrels, and barrels eat salt.\""]
  wares ["buy:salt_bag", "buy:salt_pork", "buy:white_salt", "buy:brine_egg", "buy:rose_salt", "back"]
REACH talk ["settlement_hamlet_1_p3", "worker", ["The war is a long way off, they say, and it takes one of ours every week. Tjerk ter Grauwdam at The Hog in Armour would be glad of a stranger\'s ear."], ["hamlet:ask:hamlet_1=Ask about the cut nets", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "farewell=Farewell."]]
REACH talk ["settlement_hamlet_1_p8", "worker", ["We don\'t bite. Well, the geese do.", "It\'s the war. Isolde keeps a bag by the door. We don\'t talk about the bag."], ["hamlet:ask:hamlet_1=Ask about the cut nets", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "farewell=Farewell."]]
REACH talk ["settlement_hamlet_1_p22", "worker", ["There was light in the howe every night since spring. Now it\'s gone out, and I don\'t like that any better.", "They want a hand at Klaake\'s Counting House. Klaake wants two hands, and no talking."], ["hamlet:ask:hamlet_1=Ask about the cut nets", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "school:ask=I hear you know something worth learning.", "farewell=Farewell."]]
REACH talk ["settlement_hamlet_1_p31", "merchant", ["\"Nets rot. I\'m old, I sleep badly and I saw nobody.\" It comes too quickly, like something learnt by heart. \"Go and look at the hills. Look at anything. There\'s nothing to see by the granite tor.\""], ["topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "farewell=Farewell."]]
REACH bed card ["[@interact] Take a room at The Weary Boot", ["talk", "evening:sit", "beds", "buy", "sell", "act:hearth_tales", "act:haunted_chamber", "act:wash_pots", "act:lift_purse", "about:town", "own:buy:s216172782113783831:inn", "own:lease:s216172782113783831:inn", "school:ask", "service:bed", "leave"], "18.6 h"]
  beds ["buy:private_room", "buy:groom_loft", "buy:feather_suite", "back"]
REACH slept ["746 minutes", "7.0 h", (229.8996, 24.2502, -607.3033)]
FIRST LINE next morning ["waiting", "", "By the granite tor, south of here: see what Wynn would rather nobody saw, day or night."]
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 64 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (500, 440): timber, street round timber_yard, 31 buildings, fenfolk, pine_upland
region settlement hamlet_3 "Beliawyn" at (-340, 540): grain, green round green, 30 buildings, fenfolk, temperate_meadow
ValleyWorld arrival: @CharacterBody3D@10074 held at (229.90, 24.30, -607.30) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@10074 set down at (229.90, 24.30, -607.30) after 4.6 s
REACH save and load [true, true, "0.0 m off"]
REACH waited 12.0 h
REACH at ["inn", "buy", true, "card", ["buy:hot_supper", "buy:mulled_cup", "buy:hot_bath", "buy:road_bundle", "buy:spiced_wine", "buy:punt_mooring", "buy:eel_stew", "back"], ""]
REACH at ["inn", "buy:hot_supper", true, "card", ["buy:hot_supper", "buy:mulled_cup", "buy:hot_bath", "buy:road_bundle", "buy:spiced_wine", "buy:punt_mooring", "buy:eel_stew", "back"], "You buy a hot supper of stew, bread and gravy for 15 coppers."]
REACH meal ["purse", 113, 98]
REACH at ["inn", "about:town", true, "card", ["board:find", "board:trade", "back"], "Halafell is known for its cracked bell, and for its alchemist\'s smoke.\n\nHalafell lacks little. But iron and nails? That has to come from elsewhere, and you pay for the road.\n\nThey\'ve a cheese in Belunford that\'s older than their mayor, and has more sense.\n\nIn Beliawyn they all eat off one loaf. I\'d "]
HOME-WORD at inn about:town: ["Belorgard"] in "Halafell is known for its cracked bell, and for its alchemist's smoke. /  / Halafell lacks little. But iron and nails? That has to come from elsewhere, and you pay for the road. /  / They've a cheese in Belunford that's older th"
REACH lesson ["temple", ["ask", "leave"], true]
REACH at ["apothecary", "service:healer", true, "card", ["leave"], "\"The army surgeons bought my yarrow. Come back next week.\""]
REACH at ["town_hall", "act:read_notices", true, "card", ["buy", "sell", "act:petition", "act:pay_taxes", "act:read_notices", "act:council_lottery", "act:forge_licence", "about:town", "own:buy:s216172782113783831:town_hall", "own:lease:s216172782113783831:town_hall", "own:found:s216172782113783831", "school:ask", "service:hall", "leave"], "Between a lost goat and a new tax on chimneys, a notice that catches your eye. You hear things: they pay like lords at the windmill. Half a mile south along the farm lane, by Pellaemund.\n\n\"War levy notices on the board. Every household pays or sends a son.\""]
HOME-WORD at town_hall act:read_notices: ["Belorgard"] in "Between a lost goat and a new tax on chimneys, a notice that catches your eye. You hear things: they pay like lords at the windmill. Half a mile south along the farm lane, by Belorgard. /  / "War levy notices on the board. E"
REACH at ["guard_tower", "service:watch", true, "card", ["talk", "buy", "sell", "act:night_watch", "act:climb_view", "act:spot_contest", "act:pinch_horn", "about:town", "own:buy:s216172782113783831:guard_tower", "own:lease:s216172782113783831:guard_tower", "service:watch", "leave"], "Douwrt ter Moerdam looks through the roll and shuts it. \"Nothing here in your name.\"\n\n\"Double watch. Banners on the ridge two days ago, and the brazier\'s kept hot.\""]
HOME-WORD at page open_map: ["Belorgard"] in "Halafell. 630 paces north of Belorgard."
REACH page [&"open_map", 37, "Local Survey | Q / E  Pages | Chronicle Book | Worldline | Realm Ledger | World Codex | Journal | Inventory | Map | Market | Crafting | Chronicle | Realm > | Chart | Near | Whole country | Hide notes | Last quarter moon, fog. | You | Your quest | Not yet seen | Drag to move, wheel for closer. [H] back to you. | Where you stand | Halafell. 630 paces north of Belorgard. | 390 paces south of you. | The weather closes in: you can see for 80 paces. | Nothing new | You have seen 3% of the country. 1 place by hearsay only. | Mark this spot | A town. The granary there has burnt. | Temperate Meadow · Hearthfolk · 1,772 souls | Word from the road | ! Conflict: Hear ye! The Empire of Osuric has been at war with the Republic of Caelilwick these 46 days, since Day 1 of Reapmoon, Year 100. The Republic of Caelilwick holds 2 towns and 817 souls; the Empire of Osuric holds 34 and 14,563. | Travel here | The roads are deep in mud: 5.5 hours, where 5.0 would do in dry weather. | Set my pin | Charted places"]
REACH page [&"open_journal", 18, "Things Owed · 1 open, 1 settled | Active (1) | Settled (1) | Rumours & Notices (32) | Places (0) | HINTS | Full | Light | None | Active situations | ★ Halafell: Nets in the grass · 16d (CALM) | ◆ In hand · calm · 16 days left · ★ pinned | Local Word · Halafell · Accepted 17 Ciderfall, Year 100 | What you know | Objective: By the granite tor, south of here: see what Wynn would rather nobody saw, day or night. | • Something is wrong in Halafell. | Unpin | Show on map"]
HOME-WORD at page open_inventory: ["Belorgard"] in "Made by Hob Carter of Belorgard, year 91"
REACH page [&"open_inventory", 29, "Satchel and Belt | 98 coppers, carrying 16.0 of 40 kg | All | Weapons | Armour | Provisions | Belongings | Load 16.0 / 40 kg | Turns cuts 28%, points 23%, blows 25% | In the pack | Quick bar | One-handed weapon, fine work | Damage | 24 | Reach | 0.9 m | Blows a minute | 103 | Bites armour | 10% | Turns a blow | 75% | Weight | 1.1 kg | Made by Hob Carter of Belorgard, year 91 | Charcoal forge, water-quenched, straw-tempered, 2 folds | Put away | Off quick bar | Lay down"]
REACH page [&"open_character", 68, "1 perk earned | Character | Companions | Council | Crime | < Journey | Overview | Growth | Skills | Factions | Honours | To spend: 0 attribute, 0 focus | Might   3 of 10 | Blades   25 of 115 | Heavy Weapons   0 of 85 | Polearms   0 of 85 | Finesse   2 of 10 | Short Blades   0 of 65 | Bows and Throwing   0 of 65 | Riding   10 of 95 | Grit   3 of 10 | Brawling   5 of 85 | Athletics   20 of 115 | Smithing   5 of 85 | Wits   2 of 10 | Roguery   0 of 65 | Scouting   4 of 65 | Tactics   0 of 65 | Engineering   0 of 65 | Presence   2 of 10 | Charm   0 of 65 | Leadership   0 of 65 | Trade   0 of 65 | Lore   2 of 10 | Medicine   0 of 65 | Stewardship   5 of 65 | Elements   0 of 65 | Mysteries   0 of 65 | You grew up on a farm at the end of a lane, and drove cattle on the old roads when you were young. | You sold your sword to whoever paid, and learned to fight with sword and shield. | You came here to keep a vow you made at a graveside. | Few people in Halafell know you yet. | To the Empire of Osuric you are an outsider. | How you are | You are whole. | Health: 100 of 100 | Stamina: 100 of 100 | What you are good at | Blades: you know the work (level 25) | Athletics: you have made a start ("]
REACH horse ["a stable", "The Hay and Halter", "horses within 60 m of it", 0, "owned", false]
REACH law before [0, "the Empire of Osuric"]
REACH at ["smith", "act:pinch_tools", true, "card", ["talk", "about:town", "own:buy:s216172782113783831:smith", "own:lease:s216172782113783831:smith", "leave"], "Klaaven van Lisdam catches you at it! A hand like a vice and a face like the forge. \"Put. It. Back.\"\n\nCoin first today. You know why.\n\nKlaaven van Lisdam will not serve you after what you did."]
REACH law after [22, "By the granite tor, south of here: see what Wynn would rather nobody saw, day or night."]
REACH dungeons ["Abandoned Mine 243 m", "Barrow 454 m", "Sacrificial Altar 623 m", "Blight Heart 733 m"]
ValleyWorld arrival: a plant stands at (249.64, 26.35, -709.32); set down beside it at (250.39, 26.30, -709.32)
ValleyWorld arrival: a plant stands at (249.67, 26.35, -709.43); set down beside it at (250.42, 26.30, -709.43)
ValleyWorld arrival: a plant stands at (249.71, 26.35, -709.54); set down beside it at (250.36, 26.30, -709.16)
ValleyWorld arrival: a plant stands at (249.75, 26.35, -709.65); set down beside it at (250.40, 26.30, -709.27)
ValleyWorld arrival: a plant stands at (249.79, 26.35, -709.76); set down beside it at (250.44, 26.30, -709.38)
ValleyWorld arrival: a plant stands at (249.83, 26.35, -709.87); set down beside it at (250.48, 26.30, -709.49)
ValleyWorld arrival: a plant stands at (249.86, 26.35, -709.98); set down beside it at (250.24, 26.30, -709.33)
ValleyWorld arrival: a plant stands at (249.90, 26.35, -710.09); set down beside it at (250.28, 26.30, -709.44)
ValleyWorld arrival: a plant stands at (249.94, 26.35, -710.20); set down beside it at (251.24, 26.30, -709.45)
ValleyWorld arrival: a plant stands at (249.98, 26.35, -710.31); set down beside it at (249.60, 26.30, -710.96)
ValleyWorld arrival: a plant stands at (250.02, 26.35, -710.42); set down beside it at (249.64, 26.30, -711.07)
ValleyWorld arrival: a plant stands at (250.05, 26.35, -710.53); set down beside it at (249.68, 26.30, -711.18)
ValleyWorld arrival: a plant stands at (250.09, 26.35, -710.64); set down beside it at (249.44, 26.30, -711.01)
ValleyWorld arrival: a plant stands at (250.13, 26.35, -710.75); set down beside it at (249.48, 26.30, -711.12)
ValleyWorld arrival: a plant stands at (250.17, 26.35, -710.86); set down beside it at (249.52, 26.30, -711.23)
ValleyWorld arrival: a plant stands at (250.21, 26.35, -710.97); set down beside it at (249.46, 26.30, -710.97)
REACH at the mouth ["[@interact] Go down into Halafell Adits\nA fair match for you.\nA tattered banner on a pole and the ash of a watch-fire.\nAn old mine; a delve, three levels down: an hour and more", "By the granite tor, south of here: see what Wynn would rather nobody saw, day or night."]
REACH below [true, "[@interact] Climb back up", (8206.781, 1.500977, 3079.406)]
ValleyWorld arrival: @CharacterBody3D@10074 held at (292.06, 34.55, -832.50) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@10074 set down at (292.06, 34.55, -832.50) after 0.8 s
REACH back above [true, "1 m from the mouth", "By the granite tor, south of here: see what Wynn would rather nobody saw, day or night."]
ValleyWorld arrival: a plant stands at (254.53, 26.32, -711.40); set down beside it at (253.88, 26.30, -711.78)
ValleyWorld arrival: a plant stands at (254.49, 26.32, -711.29); set down beside it at (253.85, 26.30, -711.67)
ValleyWorld arrival: a plant stands at (254.46, 26.32, -711.18); set down beside it at (253.81, 26.30, -711.56)
ValleyWorld arrival: a plant stands at (254.43, 26.33, -711.07); set down beside it at (253.78, 26.30, -711.44)
ValleyWorld arrival: a plant stands at (254.39, 26.33, -710.96); set down beside it at (254.02, 26.30, -711.61)
ValleyWorld arrival: a plant stands at (254.36, 26.33, -710.85); set down beside it at (254.73, 26.25, -710.20)
ValleyWorld arrival: a plant stands at (254.32, 26.33, -710.74); set down beside it at (254.70, 26.25, -710.09)
ValleyWorld arrival: a plant stands at (254.29, 26.33, -710.62); set down beside it at (254.94, 26.24, -710.25)
ValleyWorld arrival: a plant stands at (254.25, 26.33, -710.51); set down beside it at (254.90, 26.24, -710.14)
ValleyWorld arrival: a plant stands at (254.22, 26.34, -710.40); set down beside it at (254.87, 26.24, -710.03)
ValleyWorld arrival: a plant stands at (254.18, 26.34, -710.29); set down beside it at (254.83, 26.24, -709.91)
REACH at the end ["By the granite tor, south of here: see what Wynn would rather nobody saw, day or night.", "14.0 h", "waiting"]
FOUND [["the page", ["Belorgard"]], "Belorgard"]
FOUND [["the page", ["Sunken Flagon"]], "The Sunken Flagon"]
FOUND [["the page", ["Marta"]], "The inn on the square. Marta keeps the fire, the beds and the news."]
FOUND [["the page", ["Belorgard"]], "A newcomer to Belorgard"]
FOUND [["the page", ["Belorgard"]], "Step into the life of someone in Belorgard: their household, standing and history become yours."]
FOUND [["the page", ["Belorgard"]], "Beginning in Belorgard as a newcomer"]
FOUND [["the page, chosen", ["Belorgard"]], "Only in Belorgard can you step into the life of someone who already lives there."]
FOUND [["arrival", ["Belorgard"]], "Talk to Runa Hollis, family on the move bound for Belorgard"]
FOUND [["inn about:town", ["Belorgard"]], "Halafell is known for its cracked bell, and for its alchemist\'s smoke.\n\nHalafell lacks little. But iron and nails? That has to come from elsewhere, and you pay for the road.\n\nThey\'ve a cheese in Belunford that\'s older than their mayor, and has more sense.\n\nIn Beliawyn they all eat off one loaf. I\'d like to know who washes the knife.\n\nA stranger in Halafell gets a seat by the fire and a question or two.\n\nOnly here: Knock on it\n\n\"If it\'s the Empire of Osuric you want a word with, Odo of Selothas sits in Belorgard, half a mile to the south. Wipe your boots first.\"\n\nMarket day is in 3 days. The folk of Belunford and Beliawyn come in for it, and go home before the lamps are lit.\n\nThe nets? That\'s Douwmer\'s to tell, at the water. And don\'t trouble Wynn with it. Wynn takes things to heart. Even Yvain of Kelifell has asked, and got no further.\n\nSomething is wrong in Halafell just now. Tjerk ter Grauwdam at The Hog in Armour could tell you.\n\nIf you want to learn something: Wiebke van Aaldam for the sword, the axe and the spear, Eelrt Douwinga for the mysteries, Sjouktje Marsma for keeping accounts and leading, Tetje van Aaldam for the old battles and reading the land, Tjerk ter Grauwdam for talking people round, Klaake ter Aalwerd for bargaining, Pier ter Aalwerd for building.\n\nMaster Ysmay, who teaches Frost and Earth
FOUND [["town_hall act:read_notices", ["Belorgard"]], "Between a lost goat and a new tax on chimneys, a notice that catches your eye. You hear things: they pay like lords at the windmill. Half a mile south along the farm lane, by Belorgard.\n\n\"War levy notices on the board. Every household pays or sends a son.\""]
FOUND [["page open_map", ["Belorgard"]], "Halafell. 630 paces north of Belorgard."]
FOUND [["page open_inventory", ["Belorgard"]], "Made by Hob Carter of Belorgard, year 91"]
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

probe_reach -- --seed=23 --place=town @ c8fdc7b2, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
PAGE step [4, true, ["hub Belorgard (Village)", "hamlet_1 Galafell (Village)", "hamlet_2 Ithormere (City)", "hamlet_3 Yreholt (Village)"]]
HOME-WORD at the page: ["Belorgard"] in "Belorgard"
HOME-WORD at the page: ["Sunken Flagon"] in "The Sunken Flagon"
HOME-WORD at the page: ["Marta"] in "The inn on the square. Marta keeps the fire, the beds and the news."
HOME-WORD at the page: ["Belorgard"] in "A newcomer to Belorgard"
HOME-WORD at the page: ["Belorgard"] in "Step into the life of someone in Belorgard: their household, standing and history become yours."
HOME-WORD at the page: ["Aldric"] in "Aldric of Rosarfell"
HOME-WORD at the page: ["Maud"] in "Maud of Torunmere"
HOME-WORD at the page: ["Aldric"] in "Aldric of Corarford"
HOME-WORD at the page: ["Belorgard"] in "Beginning in Belorgard as a newcomer"
PAGE offers ["Place_hub", "Place_hamlet_1", "Place_hamlet_2", "Place_hamlet_3"]
PAGE button ["hamlet_2", true]
PAGE chosen hamlet_2
HOME-WORD at the page, chosen: ["Belorgard"] in "Only in Belorgard can you step into the life of someone who already lives there."
WARNING: roadside: no verge for the fingerpost at junction_11
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _signposts (res://world/roadside/region_roadside.gd:645)
         [1] setup (res://world/roadside/region_roadside.gd:68)
         [2] prepare (res://world/region/region_pager.gd:374)
         [3] build_valley (res://scenes/valley/valley_world.gd:366)
         [4] _ready (res://scenes/valley/living_valley.gd:667)
         [5] start_world_from_config (res://scenes/launcher.gd:1346)
         [6] _start_and_prewarm (res://scenes/launcher.gd:747)
         [7] _veiled (res://scenes/launcher.gd:1088)
         [8] _on_menu_start_world (res://scenes/launcher.gd:725)
         [9] launch_new_world (res://scenes/menu/main_menu.gd:1281)
         [10] _begin_journey (res://scenes/menu/main_menu.gd:2380)
         [11] <anonymous lambda> (res://scenes/menu/main_menu.gd:2375)
         [12] _begin (res://tests/z/probe_reach.gd:96)
         [13] frames (res://tests/townlife/town_drive.gd:35)
region settlement hamlet_1 "Galafell" at (-380, -480): cloth, ring round fold, 30 buildings, fjordfolk, steppe
region settlement hamlet_2 "Ithormere" at (-600, 60): stone, street round shrine_close, 125 buildings, fjordfolk, badlands
region settlement hamlet_3 "Yreholt" at (-20, -800): timber, green round timber_yard, 30 buildings, fjordfolk, birch_hills
ValleyWorld arrival: Actor1001 held at (-547.50, 16.80, 112.50) until the ground there is live
journey start.place hamlet_2 -> (-547.5, 16.8, 112.5), player at (-547.5, 16.8, 112.5)
ValleyWorld arrival: Actor1001 set down at (-547.50, 16.80, 112.50) after 4.6 s
ARRIVAL ["chosen", "Ithormere", "city", "he stands 74 m from its middle, 559 m from Belorgard\'s"]
  SCREEN Steel arming sword
  SCREEN Ithormere has work for willing hands, at The Mortar and Pestle: Gather simples for the apothecary.
FIRST LINE ["waiting", "", "goal", "Ithormere has work for willing hands, at The Mortar and Pestle: Gather simples for the apothecary.", "hour 15.2"]
PEOPLE [true, 419]
HUD in the middle ["Ithormere has work for willing hands, at The Mortar and Pestle: Gather simples for the apothecary.", ""]
REACH shop ["inn", "The Guest Benches", "15.4 h", "prompt", "[@interact] Take a room at The Guest Benches", "card", ["talk", "beds", "buy", "sell", "act:hearth_tales", "act:haunted_chamber", "act:wash_pots", "act:lift_purse", "about:town", "matter:tell:s216172782113783815", "own:buy:s216172782113783815:inn", "own:lease:s216172782113783815:inn", "service:bed", "leave"], "\"Door\'s barred at dusk. Knock three times and say your name.\""]
  wares ["buy:hot_supper", "buy:mulled_cup", "buy:stall_night", "buy:road_bundle", "buy:spiced_wine", "buy:smoke_sauna", "back"]
REACH shop ["smith", "Daghild the Smith", "15.5 h", "prompt", "[@interact] Visit Daghild the Smith", "card", ["talk", "buy", "sell", "act:strike_for_smith", "act:horseshoe_toss", "act:temper_test", "act:pinch_tools", "about:town", "own:buy:s216172782113783815:smith", "own:lease:s216172782113783815:smith", "school:ask", "saved_for:see:boots", "service:forge", "leave"], "A pair of boots stands on the sill with the soles turned out. There are more nails in them than in the door.\n\n\"I\'ve a hammer and a big lad. Buy what you came for.\""]
  wares ["buy:knife", "buy:iron_bar", "buy:sharpen", "buy:steeled_blade", "buy:gate_hinges", "buy:clench_rivets", "buy:shipwright_axe", "back"]
REACH shop ["apothecary", "The Mortar and Pestle", "15.6 h", "prompt", "[@interact] Consult The Mortar and Pestle", "card", ["talk", "buy", "sell", "act:diagnosis", "act:guess_the_jar", "act:gather_for_keeper", "act:palm_vial", "about:town", "own:buy:s216172782113783815:apothecary", "own:lease:s216172782113783815:apothecary", "service:bench", "leave"], "\"I patch up both sides. Don\'t make me choose.\""]
  wares ["buy:willow_tonic", "buy:broth_tincture", "buy:yarrow_poultice", "buy:silverleaf", "buy:sleep_draught", "buy:theriac", "buy:silk_bandage", "buy:cod_liver_oil", "back"]
REACH shop ["temple", "The House of the Dragon Heads", "15.8 h", "prompt", "[@interact] Enter The House of the Dragon Heads", "card", ["buy", "sell", "act:pray", "act:cast_lots", "act:ring_bell", "act:vigil", "act:alms", "act:rob_box", "about:town", "own:buy:s216172782113783815:temple", "own:lease:s216172782113783815:temple", "school:ask", "leave"], "\"Sanctuary holds in this house, whoever is shouting in the square.\""]
  wares ["buy:prayer_token", "buy:holy_water", "buy:willow_tonic", "buy:dole_loaf", "buy:silver_icon", "buy:relic_touch", "buy:barrow_porridge", "back"]
REACH shop ["guard_tower", "Yrborg\'s Tower", "15.9 h", "prompt", "[@interact] Climb Yrborg\'s Tower", "card", ["talk", "buy", "sell", "act:night_watch", "act:climb_view", "act:spot_contest", "act:pinch_horn", "about:town", "own:buy:s216172782113783815:guard_tower", "own:lease:s216172782113783815:guard_tower", "service:watch", "leave"], "\"I\'m counting torches in the lanes for the sergeant. Too many tonight.\""]
  wares ["buy:brazier_coals", "buy:watchmans_tea", "buy:signal_horn", "buy:spyglass_hire", "buy:old_spyglass", "buy:whale_oil", "back"]
REACH shop ["gaol", "The Stone Jug", "16.0 h", "prompt", "[@interact] Visit The Stone Jug", "card", ["talk", "beds", "buy", "sell", "act:prisoner_secret", "act:pay_bail", "act:night_shift", "act:break_out", "about:town", "own:buy:s216172782113783815:gaol", "own:lease:s216172782113783815:gaol", "leave"], "\"Every cell full since the riots. The magistrate\'s working nights.\""]
  wares ["buy:prison_gruel", "buy:confiscated_knife", "buy:manacles", "buy:visitors_wine", "buy:thrall_collar", "back"]
REACH shop ["courthouse", "The Hall of Pleas", "16.1 h", "prompt", "[@interact] The Hall of Pleas (shut: opens at 10:00)", "card", ["act:bet_verdict", "act:juror", "act:plead_case", "act:break_in", "about:town", "own:buy:s216172782113783815:courthouse", "own:lease:s216172782113783815:courthouse", "leave"], "The door is barred. The Hall of Pleas opens at 10:00."]
REACH shop ["general_shop", "Eydrun\'s Sundries", "16.1 h", "prompt", "[@interact] Eydrun\'s Sundries (shut: opens at 09:00)", "card", ["act:haggle", "act:gossip", "act:odd_job", "act:break_in", "about:town", "own:buy:s216172782113783815:general_shop", "own:lease:s216172782113783815:general_shop", "leave"], "The door is barred. Eydrun\'s Sundries opens at 09:00."]
REACH shop ["stable", "The Painted Mare", "16.2 h", "prompt", "[@interact] Visit The Painted Mare", "card", ["buy", "sell", "act:race_bet", "act:ride_the_unbroken", "act:muck_out", "act:steal_tack", "about:town", "own:buy:s216172782113783815:stable", "own:lease:s216172782113783815:stable", "school:ask", "leave"], "\"Gate\'s locked at dark. Anyone after the horses meets the dogs.\""]
HOME-WORD at stable The Painted Mare: ["Maud"] in "livery stable · Maud of Torenric · open"
HOME-WORD at stable The Painted Mare: ["Maud"] in "Maud of Torenric"
HOME-WORD at stable The Painted Mare: ["Maud"] in "Hard times: Maud of Torenric would part with it cheaply."
HOME-WORD at stable The Painted Mare: ["Maud"] in "Maud of Torenric keeps the walls, you keep the takings. 4 weeks paid now, then 73 a week out of the till."
HOME-WORD at stable The Painted Mare: ["Maud"] in "Ask Maud of Torenric to teach you"
  wares ["buy:oat_feed", "buy:groom_full", "buy:stall_night", "buy:new_shoes", "buy:saddle_oil", "buy:barding_polish", "buy:turf_byre", "back"]
REACH shop ["bank", "Ragnkel and Sons, Bankers", "16.3 h", "prompt", "[@interact] Ragnkel and Sons, Bankers (shut: opens at 10:00)", "card", ["act:count_takings", "act:venture", "act:debtors_board", "act:crack_vault", "about:town", "own:buy:s216172782113783815:bank", "own:lease:s216172782113783815:bank", "school:ask", "leave"], "The door is barred. Ragnkel and Sons, Bankers opens at 10:00."]
REACH shop ["bathhouse", "Una\'s Steam House", "16.3 h", "prompt", "[@interact] Una\'s Steam House (shut: opens at 07:00)", "card", ["act:steam_room", "act:cold_plunge", "act:wrestle", "act:full_round", "act:skip_warm", "act:stoke", "act:break_in", "about:town", "own:buy:s216172782113783815:bathhouse", "own:lease:s216172782113783815:bathhouse", "school:ask", "leave"], "The door is barred. Una\'s Steam House opens at 07:00."]
REACH shop ["library", "The Ithormere Library", "16.4 h", "prompt", "[@interact] The Ithormere Library (shut: opens at 10:00)", "card", ["act:study_history", "act:stacks", "act:copy_work", "act:debate", "act:print_run", "act:bind_manuscript", "act:underground_press", "act:break_in", "about:town", "own:buy:s216172782113783815:library", "own:lease:s216172782113783815:library", "school:ask", "leave"], "The door is barred. The Ithormere Library opens at 10:00."]
REACH shop ["arena", "Grim\'s Ring", "16.5 h", "prompt", "[@interact] Go into Grim\'s Ring", "card", ["talk", "buy", "sell", "act:card", "act:fight", "act:board", "act:cheer", "act:side_bet", "act:pens", "act:tilt_helm", "act:tilt_shield", "act:bohurt", "act:ballad", "act:cutpurse", "about:town", "own:buy:s216172782113783815:arena", "own:lease:s216172782113783815:arena", "leave"], "\"Short bills and the gates watched. A crowd\'s a riot waiting.\""]
  wares ["buy:roast_nuts", "buy:meat_skewer", "buy:stand_ale", "buy:favour_ribbon", "buy:cushion", "buy:roll_of_arms", "buy:honey_figs", "back"]
REACH shop ["barracks", "Brynrid\'s Barracks", "16.6 h", "prompt", "[@interact] Enter Brynrid\'s Barracks", "card", ["buy", "sell", "act:drill", "act:arm_wrestle", "act:sparring", "act:lift_from_stores", "about:town", "own:buy:s216172782113783815:barracks", "own:lease:s216172782113783815:barracks", "school:ask", "leave"], "\"Curfew at dusk, by the lord\'s order. We\'re patrolling in fours tonight.\""]
  wares ["buy:mess_stew", "buy:padded_jack", "buy:whetstone", "buy:iron_rations", "buy:mail_shirt", "buy:officers_brandy", "buy:bearded_axe", "back"]
REACH shop ["tavern", "Ingia\'s Alehouse", "16.8 h", "prompt", "[@interact] Drink at Ingia\'s Alehouse", "card", ["talk", "buy", "sell", "act:knucklebones", "act:arm_wrestle", "act:sing_for_supper", "act:pride_table_carve", "act:skim_till", "about:town", "own:buy:s216172782113783815:tavern", "own:lease:s216172782113783815:tavern", "school:ask", "service:table", "service:barrel", "leave"], "\"Talk quiet. Half this room is somebody\'s ear.\""]
  wares ["buy:strong_ale", "buy:meat_pie", "buy:small_beer", "buy:fine_wine", "buy:game_pie", "buy:skald_mead", "buy:herring_rye", "back"]
REACH shop ["cookshop", "Eyddis\'s Cookhouse", "17.0 h", "prompt", "[@interact] Eyddis\'s Cookhouse (shut: opens at 07:00)", "card", ["act:pie_eating", "act:mystery_stew", "act:turn_the_spit", "act:break_in", "about:town", "own:buy:s216172782113783815:cookshop", "own:lease:s216172782113783815:cookshop", "leave"], "The door is barred. Eyddis\'s Cookhouse opens at 07:00."]
REACH shop ["tailor", "The Turned Coat", "17.2 h", "prompt", "[@interact] The Turned Coat (shut: opens at 10:00)", "card", ["act:dress_for_the_hall", "act:needle_race", "act:pattern_book", "act:break_in", "about:town", "own:buy:s216172782113783815:tailor", "own:lease:s216172782113783815:tailor", "leave"], "The door is barred. The Turned Coat opens at 10:00."]
REACH shop ["guildhall", "Eyvulf Hall", "17.3 h", "prompt", "[@interact] Eyvulf Hall (shut: opens at 09:00)", "card", ["act:join", "act:dues", "act:feast", "act:apprentice_task", "act:masterpiece", "act:outside_trade", "act:break_in", "about:town", "own:buy:s216172782113783815:guildhall", "own:lease:s216172782113783815:guildhall", "school:ask", "leave"], "This is the hall of the masons and potters. Their shops here: Steinkel\'s Face, The Cracked Jug, Grimir\'s Wheel and The Bell and Wedge.\n\nThe door is barred. Eyvulf Hall opens at 09:00."]
ValleyWorld arrival: a plant stands at (-487.87, 22.00, 118.15); set down beside it at (-487.12, 21.12, 118.15)
ValleyWorld arrival: a plant stands at (-487.77, 21.81, 118.22); set down beside it at (-488.52, 22.33, 118.22)
ValleyWorld arrival: a plant stands at (-487.19, 20.71, 118.60); set down beside it at (-487.19, 21.46, 117.85)
ValleyWorld arrival: a plant stands at (-487.09, 20.55, 118.67); set down beside it at (-487.47, 20.02, 119.32)
ValleyWorld arrival: a plant stands at (-486.99, 20.39, 118.73); set down beside it at (-486.34, 19.41, 119.11)
ValleyWorld arrival: a plant stands at (-486.90, 20.23, 118.80); set down beside it at (-486.90, 19.37, 119.55)
ValleyWorld arrival: a plant stands at (-486.80, 20.07, 118.86); set down beside it at (-486.80, 19.24, 119.61)
ValleyWorld arrival: a plant stands at (-486.70, 19.92, 118.93); set down beside it at (-486.05, 19.02, 119.30)
ValleyWorld arrival: a plant stands at (-486.60, 19.78, 118.99); set down beside it at (-485.95, 18.92, 119.36)
ValleyWorld arrival: a plant stands at (-486.51, 19.64, 119.05); set down beside it at (-485.76, 19.05, 119.05)
ValleyWorld arrival: a plant stands at (-486.21, 19.24, 119.25); set down beside it at (-485.46, 18.78, 119.25)
ValleyWorld arrival: a plant stands at (-486.12, 19.11, 119.31); set down beside it at (-485.37, 18.70, 119.31)
REACH shop ["warehouse", "Asborg and Sons, Factors", "17.6 h", "prompt", "[@interact] Asborg and Sons, Factors (shut: opens at 07:00)", "card", ["act:day_labour", "act:rent_corner", "act:crate_auction", "act:break_in", "about:town", "own:buy:s216172782113783815:warehouse", "own:lease:s216172782113783815:warehouse", "leave"], "The door is barred. Asborg and Sons, Factors opens at 07:00."]
ValleyWorld arrival: a plant stands at (-496.49, 20.92, 122.68); set down beside it at (-495.74, 20.62, 122.68)
ValleyWorld arrival: a plant stands at (-496.59, 21.01, 122.64); set down beside it at (-495.84, 20.70, 122.64)
ValleyWorld arrival: a plant stands at (-496.70, 21.10, 122.60); set down beside it at (-495.95, 20.77, 122.60)
ValleyWorld arrival: a plant stands at (-496.81, 21.19, 122.55); set down beside it at (-496.16, 20.51, 122.93)
ValleyWorld arrival: a plant stands at (-496.92, 21.28, 122.51); set down beside it at (-496.27, 20.59, 122.88)
ValleyWorld arrival: a plant stands at (-497.03, 21.37, 122.46); set down beside it at (-496.38, 20.67, 122.84)
ValleyWorld arrival: a plant stands at (-497.13, 21.46, 122.42); set down beside it at (-496.48, 20.76, 122.79)
REACH shop ["shipyard", "Leifir\'s Slip", "18.0 h", "prompt", "[@interact] Leifir\'s Slip (shut: opens at 07:00)", "card", ["act:launch_hull", "act:commission_model", "act:caulk_seams", "act:break_in", "about:town", "own:buy:s216172782113783815:shipyard", "own:lease:s216172782113783815:shipyard", "leave"], "The door is barred. Leifir\'s Slip opens at 07:00."]
REACH shop ["noble_house", "Hela Court", "18.1 h", "prompt", "[@interact] Hela Court (shut: opens at 10:00)", "card", ["act:audience", "act:dinner", "act:petition", "act:break_in", "about:town", "own:buy:s216172782113783815:noble_house", "own:lease:s216172782113783815:noble_house", "leave"], "The door is barred. Hela Court opens at 10:00."]
REACH shop ["hospital", "The House of Mercy", "18.4 h", "prompt", "[@interact] Visit The House of Mercy", "card", ["talk", "beds", "buy", "sell", "act:dress_wounds", "act:physician", "act:ward_work", "act:assist_surgery", "act:theriac", "act:nostrum", "act:fumigate", "act:lift_draught", "about:town", "own:buy:s216172782113783815:hospital", "own:lease:s216172782113783815:hospital", "school:ask", "leave"], "\"Cracked heads from the square. Both sides. We sew them all.\""]
  wares ["buy:willow_tonic", "buy:yarrow_poultice", "buy:linen_bandage", "buy:vinegar_sponge", "buy:purge", "buy:hearth_broth", "back"]
REACH shop ["academy", "The Academy of Ithormere", "18.6 h", "prompt", "[@interact] The Academy of Ithormere (shut: opens at 09:00)", "card", ["act:fencing", "act:disputation", "act:master_lesson", "act:matriculate", "act:examination", "act:ward_circle", "act:break_in", "about:town", "own:buy:s216172782113783815:academy", "own:lease:s216172782113783815:academy", "school:ask", "leave"], "The door is barred. The Academy of Ithormere opens at 09:00."]
REACH shop ["town_hall", "The Long Hall", "18.8 h", "prompt", "[@interact] The Long Hall (shut: opens at 10:00)", "card", ["act:petition", "act:pay_taxes", "act:read_notices", "act:council_lottery", "act:break_in", "about:town", "own:buy:s216172782113783815:town_hall", "own:lease:s216172782113783815:town_hall", "own:found:s216172782113783815", "school:ask", "leave"], "The door is barred. The Long Hall opens at 10:00."]
REACH shop ["alchemist", "Ragni, Artist of Fire", "18.9 h", "prompt", "[@interact] Ragni, Artist of Fire (shut: opens at 12:00)", "card", ["act:rent_bench", "act:test_elixir", "act:transmutation", "act:break_in", "about:town", "own:buy:s216172782113783815:alchemist", "own:lease:s216172782113783815:alchemist", "leave"], "The door is barred. Ragni, Artist of Fire opens at 12:00."]
REACH shop ["armourer", "The Sign of the Gauntlet", "19.1 h", "prompt", "[@interact] The Sign of the Gauntlet (shut: opens at 09:00)", "card", ["talk", "act:proof_test", "act:pell_bout", "act:rivet_rings", "act:break_in", "about:town", "own:buy:s216172782113783815:armourer", "own:lease:s216172782113783815:armourer", "leave"], "The door is barred. The Sign of the Gauntlet opens at 09:00."]
REACH shop ["money_changer", "Ulf\'s Scales", "19.2 h", "prompt", "[@interact] Ulf\'s Scales (shut: opens at 09:00)", "card", ["act:weigh", "act:coin_tray", "act:rate_talk", "act:assay_purse", "act:pass_clipped", "act:pyx_wager", "act:break_in", "about:town", "own:buy:s216172782113783815:money_changer", "own:lease:s216172782113783815:money_changer", "leave"], "The door is barred. Ulf\'s Scales opens at 09:00."]
REACH shop ["pawnbroker", "Uncle Maud\'s", "19.3 h", "prompt", "[@interact] Uncle Maud\'s (shut: opens at 10:00)", "card", ["act:mystery_box", "act:ticket_raffle", "act:spot_the_fake", "act:break_in", "about:town", "own:buy:s216172782113783815:pawnbroker", "own:lease:s216172782113783815:pawnbroker", "leave"], "The door is barred. Uncle Maud\'s opens at 10:00."]
HOME-WORD at pawnbroker Uncle Maud's: ["Maud"] in "Uncle Maud's"
HOME-WORD at pawnbroker Uncle Maud's: ["Maud"] in "pawnbroker · Maud of Evorfell · shut"
HOME-WORD at pawnbroker Uncle Maud's: ["Maud"] in "The door is barred. Uncle Maud's opens at 10:00."
HOME-WORD at pawnbroker Uncle Maud's: ["Maud"] in "Maud of Evorfell"
HOME-WORD at pawnbroker Uncle Maud's: ["Maud"] in "Hard times: Maud of Evorfell would part with it cheaply."
HOME-WORD at pawnbroker Uncle Maud's: ["Maud"] in "Maud of Evorfell keeps the walls, you keep the takings. 4 weeks paid now, then 117 a week out of the till."
REACH shop ["market_hall", "The Staple Hall", "19.4 h", "prompt", "[@interact] The Staple Hall (shut: opens at 08:00)", "card", ["talk", "act:noon_auction", "act:weigh_contest", "act:porter_work", "act:bid_rival", "act:sealed_bid", "act:grain_forward", "act:break_in", "about:town", "own:buy:s216172782113783815:market_hall", "own:lease:s216172782113783815:market_hall", "leave"], "The door is barred. The Staple Hall opens at 08:00."]
REACH shop ["wharf", "Hamon\'s Wharf", "19.5 h", "prompt", "[@interact] Hamon\'s Wharf (shut: opens at 07:00)", "card", ["act:haul_cargo", "act:fish_pier", "act:boat_race", "act:break_in", "about:town", "own:buy:s216172782113783815:wharf", "own:lease:s216172782113783815:wharf", "service:ferry", "leave"], "The door is barred. Hamon\'s Wharf opens at 07:00."]
REACH shop ["slum_lodging", "The Low Rooms", "19.8 h", "prompt", "[@interact] Lodge at The Low Rooms", "card", ["talk", "beds", "buy", "sell", "act:cheap_bed", "act:knucklebones", "act:gutter_talk", "act:day_labour", "act:rifle_sleeper", "about:town", "own:buy:s216172782113783815:slum_lodging", "own:lease:s216172782113783815:slum_lodging", "leave"], "\"Cheap, and no questions,\" says the keeper. \"Count your change, and count your fingers.\"\n\n\"The gangs are fighting over the street. Stay in after dark, and pay me for staying in.\""]
  wares ["buy:pottage", "buy:rag_blanket", "buy:hot_brick", "buy:gin_tot", "buy:fish_stew", "back"]
REACH shop ["brewery", "The Barley Mow", "20.0 h", "prompt", "[@interact] The Barley Mow (shut: opens at 09:00)", "card", ["act:tasting_flight", "act:barrel_roll", "act:turn_the_mash", "act:brew_cask", "act:lay_down", "act:feast_pour", "act:break_in", "about:town", "own:buy:s216172782113783815:brewery", "own:lease:s216172782113783815:brewery", "leave"], "The door is barred. The Barley Mow opens at 09:00."]
REACH shop ["quarry", "Steinkel\'s Face", "20.1 h", "prompt", "[@interact] Steinkel\'s Face (shut: opens at 09:00)", "card", ["act:ring_the_wedge", "act:find_flaw", "act:lift_stone", "act:break_in", "about:town", "hamlet:settlement_hamlet_2_p84", "own:buy:s216172782113783815:quarry", "own:lease:s216172782113783815:quarry", "leave"], "The door is barred. Steinkel\'s Face opens at 09:00."]
REACH shop ["cooper", "The Round House", "20.2 h", "prompt", "[@interact] The Round House (shut: opens at 09:00)", "card", ["act:raise_cask", "act:barrel_ride", "act:sound_the_row", "act:break_in", "about:town", "own:buy:s216172782113783815:cooper", "own:lease:s216172782113783815:cooper", "leave"], "The door is barred. The Round House opens at 09:00."]
REACH shop ["potter", "The Cracked Jug", "20.2 h", "prompt", "[@interact] The Cracked Jug (shut: opens at 09:00)", "card", ["act:throw_pot", "act:open_kiln", "act:tread_clay", "act:break_in", "about:town", "own:buy:s216172782113783815:potter", "own:lease:s216172782113783815:potter", "leave"], "The door is barred. The Cracked Jug opens at 09:00."]
ValleyWorld arrival: a plant stands at (-497.61, 21.36, 122.66); set down beside it at (-496.96, 20.66, 123.04)
ValleyWorld arrival: a plant stands at (-497.52, 21.25, 122.73); set down beside it at (-496.87, 20.56, 123.11)
ValleyWorld arrival: a plant stands at (-497.43, 21.13, 122.80); set down beside it at (-496.68, 20.82, 122.80)
ValleyWorld arrival: a plant stands at (-497.33, 21.02, 122.87); set down beside it at (-496.58, 20.71, 122.87)
ValleyWorld arrival: a plant stands at (-497.24, 20.91, 122.94); set down beside it at (-496.49, 20.60, 122.94)
REACH shop ["tannery", "The Oak Bark Yard", "20.7 h", "prompt", "[@interact] The Oak Bark Yard (shut: opens at 09:00)", "card", ["act:scrape_hide", "act:pit_wager", "act:judge_hide", "act:break_in", "about:town", "own:buy:s216172782113783815:tannery", "own:lease:s216172782113783815:tannery", "leave"], "The door is barred. The Oak Bark Yard opens at 09:00."]
REACH shop ["glassblower", "The Long Breath", "21.0 h", "prompt", "[@interact] The Long Breath (shut: opens at 09:00)", "card", ["act:blow_bubble", "act:stoke_shift", "act:break_drop", "act:break_in", "about:town", "own:buy:s216172782113783815:glassblower", "own:lease:s216172782113783815:glassblower", "leave"], "The door is barred. The Long Breath opens at 09:00."]
REACH shop ["goldsmith", "Astborg\'s Loupe", "21.2 h", "prompt", "[@interact] Astborg\'s Loupe (shut: opens at 09:00)", "card", ["act:true_or_gilt", "act:sweep_shop", "act:set_stone", "act:break_in", "about:town", "own:buy:s216172782113783815:goldsmith", "own:lease:s216172782113783815:goldsmith", "leave"], "The door is barred. Astborg\'s Loupe opens at 09:00."]
REACH talk ["settlement_hamlet_2_p12", "commoner", ["You\'ve the look of somebody with a long story. I\'ve a short break.", "I\'ve no quarrel with anybody. That\'s getting to be a dangerous thing to say."], ["hamlet:ask:hamlet_2=Ask about the stones by the door", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "farewell=Farewell."]]
REACH talk ["settlement_hamlet_2_p38", "artisan", ["We have a table with everybody\'s name in it here. When somebody dies, we run a finger over the name. Some of them are hardly there any more."], ["hamlet:ask:hamlet_2=Ask about the stones by the door", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "farewell=Farewell."]]
REACH talk ["settlement_hamlet_2_p49", "worker", ["They say Ithormere Ossuary is a catacomb, a hold, and a fair fight for one who knows a blade.", "I\'d eat before the road. The Guest Benches will see to you."], ["hamlet:ask:hamlet_2=Ask about the stones by the door", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "farewell=Farewell."]]
REACH talk ["settlement_hamlet_2_p50", "worker", ["Nobody asks the hedge-witch for her paper any more. She says she never had one.", "I\'d go to Galafell tomorrow if I had the boots. It\'s only north, on the road."], ["hamlet:ask:hamlet_2=Ask about the stones by the door", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "school:ask=I hear you know something worth learning.", "farewell=Farewell."]]
REACH bed card ["[@interact] Take a room at The Guest Benches", ["talk", "evening:sit", "beds", "buy", "sell", "act:hearth_tales", "act:haunted_chamber", "act:wash_pots", "act:lift_purse", "about:town", "matter:tell:s216172782113783815", "own:buy:s216172782113783815:inn", "own:lease:s216172782113783815:inn", "service:bed", "leave"], "21.6 h"]
  beds ["buy:private_room", "buy:groom_loft", "buy:feather_suite", "buy:longfire_bench", "back"]
REACH slept ["561 minutes", "7.0 h", (-616.279, 16.502, 62.08545)]
FIRST LINE next morning ["waiting", "", "Ithormere: Steinkel walks round a heap of stone and won\'t touch it. Go and ask."]
WARNING: roadside: no verge for the fingerpost at junction_11
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _signposts (res://world/roadside/region_roadside.gd:645)
         [1] setup (res://world/roadside/region_roadside.gd:68)
         [2] prepare (res://world/region/region_pager.gd:374)
         [3] build_valley (res://scenes/valley/valley_world.gd:366)
         [4] _rebuild_world_for_hamlet (res://scenes/valley/living_valley.gd:3567)
         [5] action_quick_load (res://scenes/valley/living_valley.gd:4574)
         [6] _town (res://tests/z/probe_reach.gd:248)
         [7] frames (res://tests/townlife/town_drive.gd:35)
region settlement hamlet_1 "Galafell" at (-380, -480): cloth, ring round fold, 30 buildings, fjordfolk, steppe
region settlement hamlet_2 "Ithormere" at (-600, 60): stone, street round shrine_close, 125 buildings, fjordfolk, badlands
region settlement hamlet_3 "Yreholt" at (-20, -800): timber, green round timber_yard, 30 buildings, fjordfolk, birch_hills
ValleyWorld arrival: @CharacterBody3D@11129 held at (-616.28, 16.55, 62.08) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@11129 set down at (-616.28, 16.55, 62.08) after 6.9 s
REACH save and load [true, true, "0.0 m off"]
REACH waited 12.0 h
REACH at ["inn", "buy", true, "card", ["buy:hot_supper", "buy:mulled_cup", "buy:stall_night", "buy:road_bundle", "buy:spiced_wine", "buy:smoke_sauna", "back"], ""]
REACH at ["inn", "buy:hot_supper", true, "card", ["buy:hot_supper", "buy:mulled_cup", "buy:stall_night", "buy:road_bundle", "buy:spiced_wine", "buy:smoke_sauna", "back"], "You buy a hot supper of stew, bread and gravy for 12 coppers."]
REACH meal ["purse", 120, 108]
REACH at ["inn", "about:town", true, "card", ["board:find", "board:trade", "back"], "Ithormere is known for a table with everybody\'s name in it, and for its alchemist\'s smoke.\n\nThere is no bakery in Ithormere: folk go to Yreholt for that.\n\nThat red of Galafell\'s is beetles. Ask them. See if they look at you.\n\nLost something? Then go to Yreholt and tell a stone. It\'ll be under your b"]
HOME-WORD at inn about:town: ["Maud"] in "Ithormere is known for a table with everybody's name in it, and for its alchemist's smoke. /  / There is no bakery in Ithormere: folk go to Yreholt for that. /  / That red of Galafell's is beetles. Ask them. See if they look at "
REACH lesson ["smith", ["act:strike_for_smith", "act:horseshoe_toss", "act:temper_test", "act:break_in", "about:town", "own:buy:s216172782113783815:smith", "own:lease:s216172782113783815:smith", "school:ask", "leave"], true]
REACH at ["apothecary", "no \'service:healer\' on the card", ["talk", "buy", "sell", "act:diagnosis", "act:guess_the_jar", "act:gather_for_keeper", "act:palm_vial", "about:town", "own:buy:s216172782113783815:apothecary", "own:lease:s216172782113783815:apothecary", "service:bench", "leave"]]
REACH at ["town_hall", "act:read_notices", true, "card", ["act:petition", "act:pay_taxes", "act:read_notices", "act:council_lottery", "act:break_in", "about:town", "own:buy:s216172782113783815:town_hall", "own:lease:s216172782113783815:town_hall", "own:found:s216172782113783815", "school:ask", "leave"], "Between a lost goat and a new tax on chimneys, a notice that catches your eye. You hear things: a great pack lairs at the boar wallow in the alders, big as horses. A good walk east, off the road, by Belarmere.\n\nThe door is barred: it is the day of rest, and Dagrid Svenling keeps it. The Long Hall op"]
HOME-WORD at town_hall act:read_notices: ["Belorgard"] in "Between a lost goat and a new tax on chimneys, a notice that catches your eye. You hear things: a great pack lairs at the boar wallow in the alders, big as horses. A good walk east, off the road, by Belorgard. /  / The door "
REACH at ["guard_tower", "service:watch", true, "card", ["talk", "buy", "sell", "act:night_watch", "act:climb_view", "act:spot_contest", "act:pinch_horn", "about:town", "own:buy:s216172782113783815:guard_tower", "own:lease:s216172782113783815:guard_tower", "service:watch", "leave"], "Yrborg Ingung looks through the roll and shuts it. \"Nothing here in your name.\"\n\n\"I\'m counting torches in the lanes for the sergeant. Too many tonight.\""]
HOME-WORD at page open_map: ["Belorgard"] in "Ithormere. 600 paces west of Belorgard."
REACH page [&"open_map", 33, "Local Survey | Close | Q / E  Pages | Chronicle Book | Worldline | Realm Ledger | World Codex | Journal | Inventory | Map | Market | Crafting | Chronicle | Realm > | Chart | Near | Whole country | Hide notes | Last quarter moon, a clear sky. | You | Town | Drag to move, wheel for closer. [H] back to you. | Where you stand | Ithormere. 600 paces west of Belorgard. | You can see for 110 paces from here. | Nothing new | You have seen 3% of the country. 1 place by hearsay only. | Mark this spot | A town. They go hungry there. | Temperate Meadow · Hearthfolk · 2,095 souls | Travel here | Set my pin | Charted places"]
REACH page [&"open_journal", 12, "Things Owed · 0 open, 1 settled | Active (1) | Settled (1) | Rumours & Notices (20) | Places (0) | HINTS | Full | Light | None | Active situations | You are Astrid Fellwalker, and you come up the road to Ithormere with the afternoon half gone. Nobody here has heard of you, and nobody is waiting. | The inn lets its beds from dusk. Ask at any door that stands open: somebody will have work, or know who does."]
HOME-WORD at page open_inventory: ["Belorgard"] in "Made by Maren Salt-Smither of Belorgard, year 100"
REACH page [&"open_inventory", 29, "Satchel and Belt | 108 coppers, carrying 16.0 of 40 kg | All | Weapons | Armour | Provisions | Belongings | Load 16.0 / 40 kg | Turns cuts 28%, points 23%, blows 25% | In the pack | Quick bar | One-handed weapon, fine work | Damage | 24 | Reach | 0.9 m | Blows a minute | 103 | Bites armour | 10% | Turns a blow | 75% | Weight | 1.1 kg | Made by Maren Salt-Smither of Belorgard, year 100 | Charcoal forge, water-quenched, straw-tempered, 2 folds | Put away | Off quick bar | Lay down"]
REACH page [&"open_character", 68, "1 perk earned | Character | Companions | Council | Crime | < Journey | Overview | Growth | Skills | Factions | Honours | To spend: 0 attribute, 0 focus | Might   3 of 10 | Blades   25 of 115 | Heavy Weapons   0 of 85 | Polearms   0 of 85 | Finesse   2 of 10 | Short Blades   0 of 65 | Bows and Throwing   0 of 65 | Riding   10 of 95 | Grit   3 of 10 | Brawling   5 of 85 | Athletics   20 of 115 | Smithing   5 of 85 | Wits   2 of 10 | Roguery   0 of 65 | Scouting   5 of 65 | Tactics   0 of 65 | Engineering   0 of 65 | Presence   2 of 10 | Charm   0 of 65 | Leadership   0 of 65 | Trade   0 of 65 | Lore   2 of 10 | Medicine   0 of 65 | Stewardship   5 of 65 | Elements   0 of 65 | Mysteries   0 of 65 | You grew up on a farm at the end of a lane, and drove cattle on the old roads when you were young. | You sold your sword to whoever paid, and learned to fight with sword and shield. | You came here to keep a vow you made at a graveside. | Few people in Ithormere know you yet. | To the Empire of Uloholt you are an outsider. | How you are | You are whole. | Health: 100 of 100 | Stamina: 100 of 100 | What you are good at | Blades: you know the work (level 25) | Athletics: you have made a start"]
REACH horse ["a stable", "The Painted Mare", "horses within 60 m of it", 0, "owned", false]
REACH law before [0, "the Empire of Uloholt"]
REACH at ["smith", "no \'act:pinch_tools\' on the card", ["act:strike_for_smith", "act:horseshoe_toss", "act:temper_test", "act:break_in", "about:town", "own:buy:s216172782113783815:smith", "own:lease:s216172782113783815:smith", "school:ask", "leave"]]
REACH law after [0, "Ithormere: Steinkel walks round a heap of stone and won\'t touch it. Go and ask."]
REACH dungeons ["Ruined Tower 270 m", "Ossuary 287 m", "Sacrificial Altar 316 m", "Necromancer\'s Tower 316 m"]
ValleyWorld arrival: a plant stands at (-706.63, 16.51, 100.69); set down beside it at (-705.88, 16.46, 100.69)
ValleyWorld arrival: a plant stands at (-706.74, 16.51, 100.72); set down beside it at (-705.99, 16.46, 100.72)
ValleyWorld arrival: a plant stands at (-706.85, 16.51, 100.76); set down beside it at (-706.10, 16.46, 100.76)
ValleyWorld arrival: a plant stands at (-706.96, 16.50, 100.79); set down beside it at (-706.21, 16.45, 100.79)
ValleyWorld arrival: a plant stands at (-707.07, 16.50, 100.82); set down beside it at (-706.32, 16.45, 100.82)
ValleyWorld arrival: a plant stands at (-707.19, 16.50, 100.86); set down beside it at (-706.44, 16.45, 100.86)
ValleyWorld arrival: a plant stands at (-707.30, 16.49, 100.89); set down beside it at (-706.55, 16.44, 100.89)
ValleyWorld arrival: a plant stands at (-707.41, 16.49, 100.92); set down beside it at (-706.76, 16.41, 101.30)
ValleyWorld arrival: a plant stands at (-707.52, 16.49, 100.95); set down beside it at (-707.15, 16.38, 101.60)
ValleyWorld arrival: a plant stands at (-707.63, 16.48, 100.99); set down beside it at (-707.26, 16.38, 101.64)
ValleyWorld arrival: a plant stands at (-707.74, 16.48, 101.02); set down beside it at (-707.37, 16.38, 101.67)
ValleyWorld arrival: a plant stands at (-707.86, 16.48, 101.05); set down beside it at (-707.48, 16.37, 101.70)
ValleyWorld arrival: a plant stands at (-729.12, 17.08, 107.31); set down beside it at (-728.37, 17.01, 107.31)
ValleyWorld arrival: a plant stands at (-729.23, 17.08, 107.34); set down beside it at (-728.48, 17.01, 107.34)
ValleyWorld arrival: a plant stands at (-729.34, 17.08, 107.37); set down beside it at (-728.59, 17.01, 107.37)
ValleyWorld arrival: a plant stands at (-729.45, 17.09, 107.40); set down beside it at (-728.70, 17.02, 107.40)
ValleyWorld arrival: a plant stands at (-729.56, 17.09, 107.44); set down beside it at (-728.81, 17.02, 107.44)
ValleyWorld arrival: a plant stands at (-729.68, 17.09, 107.47); set down beside it at (-730.32, 17.07, 107.85)
ValleyWorld arrival: a plant stands at (-729.79, 17.10, 107.50); set down beside it at (-730.16, 17.06, 108.15)
ValleyWorld arrival: a plant stands at (-729.90, 17.10, 107.54); set down beside it at (-730.55, 17.08, 107.91)
ValleyWorld arrival: a plant stands at (-730.01, 17.10, 107.57); set down beside it at (-730.66, 17.09, 107.94)
ValleyWorld arrival: a plant stands at (-730.12, 17.11, 107.60); set down beside it at (-730.77, 17.10, 107.98)
REACH at the mouth ["[@interact] Go down into Ithormere Tower\nWell within your strength.\nA tattered banner on a pole and the ash of a watch-fire.\nA ruined hideout; a hold, one level down: under the half hour", "Yreholt, north-east by the road: there\'s iron in the trees there, and it didn\'t grow."]
FIRST_LOOKS { "kinds": 17, "doll_frames": 0, "make_ms": 117, "ms": 117 }
REACH below [true, "[@interact] Climb back up", (8177.781, 1.500977, 4636.531)]
ValleyWorld arrival: @CharacterBody3D@11129 held at (-856.00, 32.80, 144.62) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@11129 set down at (-856.00, 32.80, 144.62) after 3.4 s
REACH back above [true, "1 m from the mouth", "Yreholt, north-east by the road: there\'s iron in the trees there, and it didn\'t grow."]
REACH at the end ["Ithormere: Steinkel walks round a heap of stone and won\'t touch it. Go and ask.", "13.8 h", "waiting"]
FOUND [["the page", ["Belorgard"]], "Belorgard"]
FOUND [["the page", ["Sunken Flagon"]], "The Sunken Flagon"]
FOUND [["the page", ["Marta"]], "The inn on the square. Marta keeps the fire, the beds and the news."]
FOUND [["the page", ["Belorgard"]], "A newcomer to Belorgard"]
FOUND [["the page", ["Belorgard"]], "Step into the life of someone in Belorgard: their household, standing and history become yours."]
FOUND [["the page", ["Aldric"]], "Aldric of Rosarfell"]
FOUND [["the page", ["Maud"]], "Maud of Torunmere"]
FOUND [["the page", ["Aldric"]], "Aldric of Corarford"]
FOUND [["the page", ["Belorgard"]], "Beginning in Belorgard as a newcomer"]
FOUND [["the page, chosen", ["Belorgard"]], "Only in Belorgard can you step into the life of someone who already lives there."]
FOUND [["stable The Painted Mare", ["Maud"]], "livery stable · Maud of Torenric · open"]
FOUND [["stable The Painted Mare", ["Maud"]], "Maud of Torenric"]
FOUND [["stable The Painted Mare", ["Maud"]], "Hard times: Maud of Torenric would part with it cheaply."]
FOUND [["stable The Painted Mare", ["Maud"]], "Maud of Torenric keeps the walls, you keep the takings. 4 weeks paid now, then 73 a week out of the till."]
FOUND [["stable The Painted Mare", ["Maud"]], "Ask Maud of Torenric to teach you"]
FOUND [["pawnbroker Uncle Maud\'s", ["Maud"]], "Uncle Maud\'s"]
FOUND [["pawnbroker Uncle Maud\'s", ["Maud"]], "pawnbroker · Maud of Evorfell · shut"]
FOUND [["pawnbroker Uncle Maud\'s", ["Maud"]], "The door is barred. Uncle Maud\'s opens at 10:00."]
FOUND [["pawnbroker Uncle Maud\'s", ["Maud"]], "Maud of Evorfell"]
FOUND [["pawnbroker Uncle Maud\'s", ["Maud"]], "Hard times: Maud of Evorfell would part with it cheaply."]
FOUND [["pawnbroker Uncle Maud\'s", ["Maud"]], "Maud of Evorfell keeps the walls, you keep the takings. 4 weeks paid now, then 117 a week out of the till."]
FOUND [["inn about:town", ["Maud"]], "Ithormere is known for a table with everybody\'s name in it, and for its alchemist\'s smoke.\n\nThere is no bakery in Ithormere: folk go to Yreholt for that.\n\nThat red of Galafell\'s is beetles. Ask them. See if they look at you.\n\nLost something? Then go to Yreholt and tell a stone. It\'ll be under your bed.\n\nStrangers in Ithormere get watched until they\'ve paid for something.\n\nOnly here: Carve your name into it\n\n\"You wanted a city? You are in one. Ithormere does not get any bigger if you ask twice.\"\n\nMarket day is in 4 days. The folk of Galafell and Yreholt come in for it, and go home before the lamps are lit.\n\nIt came this morning. The driver from Galafell tipped it out and left without a word. Steinkel cut that stone. Groa hauled it. Even Maud of Torenric has asked, and got no further.\n\nSomething is wrong in Ithormere just now. Vigkel Hakung at The Guest Benches could tell you.\n\nIf you want to learn something: Brynrid Haugung for the sword, the axe and the spear, Aslaug Hrafnung for the elements, Hakstein Elging for the mysteries, Una Halling for wrestling and running, Ingia Leifling for talking people round, Yrsa Ragnling for the old battles and reading the land, Ragnkel Asking for bargaining, Dagrid Svenling for keeping accounts and leading, Eyvulf Hakung for building, Daghild Kalding for the forge, Yrsa Skegling for hea
FOUND [["town_hall act:read_notices", ["Belorgard"]], "Between a lost goat and a new tax on chimneys, a notice that catches your eye. You hear things: a great pack lairs at the boar wallow in the alders, big as horses. A good walk east, off the road, by Belorgard.\n\nThe door is barred: it is the day of rest, and Dagrid Svenling keeps it. The Long Hall opens again tomorrow at 10:00."]
FOUND [["page open_map", ["Belorgard"]], "Ithormere. 600 paces west of Belorgard."]
FOUND [["page open_inventory", ["Belorgard"]], "Made by Maren Salt-Smither of Belorgard, year 100"]
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

probe_reach -- --seed=42 --place=town @ c8fdc7b2, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
PAGE step [4, true, ["hub Belorgard (Village)", "hamlet_1 Rosunwyn (Hamlet)", "hamlet_2 Corawick (Village)", "hamlet_3 Zanigard (Village)"]]
HOME-WORD at the page: ["Belorgard"] in "Belorgard"
HOME-WORD at the page: ["Aldric"] in "It answers to the Empire of Fenumund, under Aldric of Lorarfell."
HOME-WORD at the page: ["Sunken Flagon"] in "The Sunken Flagon"
HOME-WORD at the page: ["Marta"] in "The inn on the square. Marta keeps the fire, the beds and the news."
HOME-WORD at the page: ["Belorgard"] in "A newcomer to Belorgard"
HOME-WORD at the page: ["Belorgard"] in "Step into the life of someone in Belorgard: their household, standing and history become yours."
HOME-WORD at the page: ["Maud"] in "Maud of Pelluholt"
HOME-WORD at the page: ["Belorgard"] in "Beginning in Belorgard as a newcomer"
PAGE offers ["Place_hub", "Place_hamlet_1", "Place_hamlet_2", "Place_hamlet_3"]
PAGE button ["hamlet_2", true]
PAGE chosen hamlet_2
HOME-WORD at the page, chosen: ["Belorgard"] in "Only in Belorgard can you step into the life of someone who already lives there."
region settlement hamlet_1 "Rosunwyn" at (-220, -580): timber, green round timber_yard, 9 buildings, hearthfolk, birch_hills
region settlement hamlet_2 "Corawick" at (-560, 180): iron, street round forge_yard, 28 buildings, hearthfolk, fen
region settlement hamlet_3 "Zanigard" at (140, 600): fish, cross round well_square, 29 buildings, hearthfolk, temperate_meadow
ValleyWorld arrival: Actor1001 held at (-556.00, 15.80, 168.00) until the ground there is live
journey start.place hamlet_2 -> (-556.0, 15.8, 168.0), player at (-556.0, 15.8, 168.0)
ValleyWorld arrival: Actor1001 set down at (-556.00, 15.80, 168.00) after 17.5 s
ARRIVAL ["chosen", "Corawick", "village", "he stands 13 m from its middle, 581 m from Belorgard\'s"]
  SCREEN Steel arming sword
  SCREEN Visit Radwald the Smith
  SCREEN Corawick has work for willing hands, at Dagna's Goods: Ask for an odd job (an hour's carrying).
FIRST LINE ["waiting", "", "goal", "Corawick has work for willing hands, at Dagna\'s Goods: Ask for an odd job (an hour\'s carrying).", "hour 15.3"]
PEOPLE [true, 79]
HUD in the middle ["Corawick has work for willing hands, at Dagna\'s Goods: Ask for an odd job (an hour\'s carrying).", ""]
REACH shop ["general_shop", "Dagna\'s Goods", "15.4 h", "prompt", "[@interact] Shop at Dagna\'s Goods", "card", ["buy", "sell", "act:haggle", "act:gossip", "act:odd_job", "act:lift", "about:town", "own:buy:s216172782113783827:general_shop", "own:lease:s216172782113783827:general_shop", "pledge:open", "rhythm:market:s216172782113783827:general_shop", "service:loom", "service:wheel", "service:buyer", "leave"], "\"Everyone wants rope and oil this month. I wonder why.\""]
  wares ["buy:trail_bread", "buy:lamp_oil", "buy:rope", "buy:grain_sack", "buy:cloth_bolt", "buy:spice_twist", "buy:cheese_wedge", "back"]
REACH shop ["smith", "Radwald the Smith", "15.4 h", "prompt", "[@interact] Visit Radwald the Smith", "card", ["buy", "sell", "act:strike_for_smith", "act:horseshoe_toss", "act:temper_test", "act:pride_chain_link", "act:pinch_tools", "about:town", "hamlet:settlement_hamlet_2_p3", "own:buy:s216172782113783827:smith", "own:lease:s216172782113783827:smith", "school:ask", "saved_for:see:steel", "service:forge", "leave"], "On two pegs over Radwald Hedgeford\'s fire hangs a sword with nothing on it at all, no gilt and no name.\n\n\"The lord\'s steward wants every blade in town. Prices are his doing, not mine.\""]
  wares ["buy:knife", "buy:hand_axe", "buy:iron_bar", "buy:sharpen", "buy:steeled_blade", "buy:gate_hinges", "buy:door_horseshoe", "buy:billhook", "back"]
REACH shop ["temple", "The Bell Chapel", "15.5 h", "prompt", "[@interact] Enter The Bell Chapel", "card", ["buy", "sell", "act:pray", "act:cast_lots", "act:ring_bell", "act:vigil", "act:alms", "act:rob_box", "about:town", "own:buy:s216172782113783827:temple", "own:lease:s216172782113783827:temple", "school:ask", "leave"], "\"We bless the swords and we bury the men who carried them. Both, every week.\""]
  wares ["buy:votive_candle", "buy:prayer_token", "buy:holy_water", "buy:willow_tonic", "buy:dole_loaf", "buy:silver_icon", "buy:relic_touch", "buy:corn_dolly", "back"]
REACH shop ["guard_tower", "The Crow\'s Perch", "15.5 h", "prompt", "[@interact] Climb The Crow\'s Perch", "card", ["talk", "buy", "sell", "act:night_watch", "act:climb_view", "act:spot_contest", "act:pinch_horn", "about:town", "own:buy:s216172782113783827:guard_tower", "own:lease:s216172782113783827:guard_tower", "service:watch", "leave"], "\"Double watch. Banners on the ridge two days ago, and the brazier\'s kept hot.\""]
  wares ["buy:brazier_coals", "buy:watchmans_tea", "buy:signal_horn", "buy:spyglass_hire", "buy:old_spyglass", "back"]
REACH shop ["inn", "The Perkin Arms", "15.5 h", "prompt", "[@interact] Take a room at The Perkin Arms", "card", ["talk", "beds", "buy", "sell", "act:hearth_tales", "act:haunted_chamber", "act:wash_pots", "act:lift_purse", "about:town", "own:buy:s216172782113783827:inn", "own:lease:s216172782113783827:inn", "service:kitchen", "service:ferry", "service:bed", "leave"], "\"The muster took half the rooms. Officers don\'t pay, you know.\""]
  wares ["buy:hot_supper", "buy:mulled_cup", "buy:hot_bath", "buy:stall_night", "buy:road_bundle", "buy:spiced_wine", "buy:harvest_supper", "back"]
REACH shop ["stable", "Lambert\'s Livery", "15.6 h", "prompt", "[@interact] Visit Lambert\'s Livery", "card", ["talk", "buy", "sell", "act:race_bet", "act:ride_the_unbroken", "act:muck_out", "act:steal_tack", "about:town", "own:buy:s216172782113783827:stable", "own:lease:s216172782113783827:stable", "leave"], "\"Requisitioned, every one with four legs. I\'m feeding the lame ones.\""]
  wares ["buy:oat_feed", "buy:groom_full", "buy:stall_night", "buy:new_shoes", "buy:saddle_oil", "buy:barding_polish", "buy:carrot_bunch", "back"]
REACH shop ["apothecary", "Yvain, Apothecary", "15.6 h", "prompt", "[@interact] Consult Yvain, Apothecary", "card", ["buy", "sell", "act:diagnosis", "act:guess_the_jar", "act:gather_for_keeper", "act:palm_vial", "about:town", "own:buy:s216172782113783827:apothecary", "own:lease:s216172782113783827:apothecary", "service:bench", "service:healer", "leave"], "\"The army surgeons bought my yarrow. Come back next week.\""]
  wares ["buy:willow_tonic", "buy:broth_tincture", "buy:silverleaf", "buy:sleep_draught", "buy:theriac", "buy:silk_bandage", "buy:chamomile_twist", "back"]
REACH shop ["tavern", "Harkin\'s Alehouse", "15.7 h", "prompt", "[@interact] Drink at Harkin\'s Alehouse", "card", ["buy", "sell", "act:knucklebones", "act:arm_wrestle", "act:sing_for_supper", "act:skim_till", "about:town", "matter:tell:s216172782113783827", "own:buy:s216172782113783827:tavern", "own:lease:s216172782113783827:tavern", "service:table", "service:barrel", "leave"], "\"The recruiting sergeant buys rounds by the bar. Don\'t take his shilling.\""]
  wares ["buy:brown_ale", "buy:strong_ale", "buy:meat_pie", "buy:small_beer", "buy:fine_wine", "buy:game_pie", "buy:rough_cider", "buy:ploughmans", "back"]
REACH shop ["town_hall", "Gwenett\'s Hall", "15.7 h", "prompt", "[@interact] Gwenett\'s Hall (shut: opens at 10:00)", "card", ["talk", "act:petition", "act:pay_taxes", "act:read_notices", "act:council_lottery", "act:break_in", "about:town", "own:buy:s216172782113783827:town_hall", "own:lease:s216172782113783827:town_hall", "own:found:s216172782113783827", "leave"], "The door is barred. Gwenett\'s Hall opens at 10:00."]
REACH shop ["brewery", "Merith and Daughters, Brewers", "15.8 h", "prompt", "[@interact] Merith and Daughters, Brewers (shut: opens at 09:00)", "card", ["talk", "act:tasting_flight", "act:barrel_roll", "act:turn_the_mash", "act:brew_cask", "act:lay_down", "act:feast_pour", "act:break_in", "about:town", "own:buy:s216172782113783827:brewery", "own:lease:s216172782113783827:brewery", "leave"], "The door is barred. Merith and Daughters, Brewers opens at 09:00."]
REACH shop ["noble_house", "The Old Harric Place", "15.8 h", "prompt", "[@interact] The Old Harric Place (shut: opens at 10:00)", "card", ["talk", "act:audience", "act:dinner", "act:petition", "act:break_in", "about:town", "own:buy:s216172782113783827:noble_house", "own:lease:s216172782113783827:noble_house", "leave"], "The door is barred. The Old Harric Place opens at 10:00."]
ValleyWorld arrival: a plant stands at (-262.92, 21.33, 70.37); set down beside it at (-262.17, 21.30, 70.37)
ValleyWorld arrival: a plant stands at (-262.81, 21.33, 70.34); set down beside it at (-262.06, 21.30, 70.34)
ValleyWorld arrival: a plant stands at (-262.70, 21.33, 70.31); set down beside it at (-261.95, 21.30, 70.31)
ValleyWorld arrival: a plant stands at (-262.58, 21.34, 70.28); set down beside it at (-261.83, 21.30, 70.28)
ValleyWorld arrival: a plant stands at (-262.47, 21.34, 70.25); set down beside it at (-261.72, 21.30, 70.25)
ValleyWorld arrival: a plant stands at (-262.36, 21.34, 70.22); set down beside it at (-261.61, 21.30, 70.22)
ValleyWorld arrival: a plant stands at (-262.25, 21.34, 70.19); set down beside it at (-261.50, 21.30, 70.19)
ValleyWorld arrival: a plant stands at (-262.13, 21.35, 70.16); set down beside it at (-261.38, 21.30, 70.16)
ValleyWorld arrival: a plant stands at (-301.93, 16.32, 97.32); set down beside it at (-301.18, 16.40, 97.32)
ValleyWorld arrival: a plant stands at (-302.04, 16.30, 97.36); set down beside it at (-301.29, 16.38, 97.36)
ValleyWorld arrival: a plant stands at (-302.15, 16.28, 97.39); set down beside it at (-301.40, 16.36, 97.39)
ValleyWorld arrival: a plant stands at (-302.26, 16.26, 97.43); set down beside it at (-301.51, 16.35, 97.43)
ValleyWorld arrival: a plant stands at (-302.37, 16.24, 97.46); set down beside it at (-301.62, 16.33, 97.46)
ValleyWorld arrival: a plant stands at (-302.48, 16.22, 97.50); set down beside it at (-301.73, 16.31, 97.50)
ValleyWorld arrival: a plant stands at (-302.60, 16.20, 97.54); set down beside it at (-301.85, 16.29, 97.54)
ValleyWorld arrival: a plant stands at (-302.71, 16.18, 97.57); set down beside it at (-302.06, 16.26, 97.95)
ValleyWorld arrival: a plant stands at (-302.82, 16.16, 97.61); set down beside it at (-302.17, 16.24, 97.98)
ValleyWorld arrival: a plant stands at (-302.93, 16.14, 97.64); set down beside it at (-302.28, 16.22, 98.02)
ValleyWorld arrival: a plant stands at (-303.04, 16.12, 97.68); set down beside it at (-302.39, 16.20, 98.05)
ValleyWorld arrival: a plant stands at (-303.15, 16.10, 97.71); set down beside it at (-302.50, 16.17, 98.09)
ValleyWorld arrival: a plant stands at (-319.58, 12.76, 103.02); set down beside it at (-318.83, 12.86, 103.02)
ValleyWorld arrival: a plant stands at (-319.69, 12.74, 103.05); set down beside it at (-318.94, 12.84, 103.05)
ValleyWorld arrival: a plant stands at (-319.80, 12.71, 103.09); set down beside it at (-319.05, 12.82, 103.09)
ValleyWorld arrival: a plant stands at (-343.79, 7.85, 110.82); set down beside it at (-343.04, 7.95, 110.82)
ValleyWorld arrival: a plant stands at (-343.90, 7.83, 110.86); set down beside it at (-343.15, 7.93, 110.86)
ValleyWorld arrival: a plant stands at (-344.01, 7.81, 110.89); set down beside it at (-343.26, 7.91, 110.89)
ValleyWorld arrival: a plant stands at (-344.12, 7.78, 110.93); set down beside it at (-343.37, 7.88, 110.93)
ValleyWorld arrival: a plant stands at (-344.23, 7.76, 110.97); set down beside it at (-343.48, 7.86, 110.97)
ValleyWorld arrival: a plant stands at (-344.34, 7.73, 111.00); set down beside it at (-344.99, 7.53, 110.63)
ValleyWorld arrival: a plant stands at (-344.45, 7.71, 111.04); set down beside it at (-345.20, 7.48, 111.04)
ValleyWorld arrival: a plant stands at (-344.56, 7.68, 111.07); set down beside it at (-345.21, 7.49, 111.45)
ValleyWorld arrival: a plant stands at (-344.68, 7.65, 111.11); set down beside it at (-345.33, 7.46, 111.48)
ValleyWorld arrival: a plant stands at (-344.79, 7.63, 111.15); set down beside it at (-345.16, 7.51, 111.79)
ValleyWorld arrival: a plant stands at (-344.90, 7.61, 111.18); set down beside it at (-345.27, 7.48, 111.83)
ValleyWorld arrival: a plant stands at (-345.01, 7.58, 111.22); set down beside it at (-345.01, 7.54, 111.97)
ValleyWorld arrival: a plant stands at (-345.12, 7.56, 111.25); set down beside it at (-345.12, 7.52, 112.00)
ValleyWorld arrival: a plant stands at (-408.07, 1.46, 131.56); set down beside it at (-407.32, 1.36, 131.56)
ValleyWorld arrival: a plant stands at (-408.19, 1.47, 131.60); set down beside it at (-407.44, 1.36, 131.60)
ValleyWorld arrival: a plant stands at (-408.30, 1.47, 131.63); set down beside it at (-407.55, 1.37, 131.63)
ValleyWorld arrival: a plant stands at (-408.41, 1.48, 131.67); set down beside it at (-407.66, 1.37, 131.67)
ValleyWorld arrival: a plant stands at (-408.52, 1.49, 131.70); set down beside it at (-407.77, 1.38, 131.70)
ValleyWorld arrival: a plant stands at (-408.63, 1.49, 131.74); set down beside it at (-409.38, 1.50, 131.74)
ValleyWorld arrival: a plant stands at (-408.74, 1.50, 131.77); set down beside it at (-409.39, 1.49, 132.15)
ValleyWorld arrival: a plant stands at (-408.85, 1.51, 131.81); set down beside it at (-409.23, 1.46, 132.46)
ValleyWorld arrival: a plant stands at (-408.96, 1.52, 131.85); set down beside it at (-409.34, 1.47, 132.50)
ValleyWorld arrival: a plant stands at (-409.07, 1.52, 131.88); set down beside it at (-409.07, 1.44, 132.63)
ValleyWorld arrival: a plant stands at (-409.19, 1.53, 131.92); set down beside it at (-409.19, 1.45, 132.67)
ValleyWorld arrival: a plant stands at (-409.30, 1.54, 131.95); set down beside it at (-409.30, 1.45, 132.70)
ValleyWorld arrival: a plant stands at (-499.90, 8.30, 161.18); set down beside it at (-499.15, 8.20, 161.18)
ValleyWorld arrival: a plant stands at (-500.01, 8.31, 161.21); set down beside it at (-499.26, 8.20, 161.21)
ValleyWorld arrival: a plant stands at (-500.12, 8.32, 161.25); set down beside it at (-499.37, 8.21, 161.25)
ValleyWorld arrival: a plant stands at (-500.23, 8.33, 161.29); set down beside it at (-499.48, 8.22, 161.29)
REACH bed card ["[@interact] Take a room at The Perkin Arms", ["talk", "evening:sit", "beds", "buy", "sell", "act:hearth_tales", "act:haunted_chamber", "act:wash_pots", "act:lift_purse", "about:town", "own:buy:s216172782113783827:inn", "own:lease:s216172782113783827:inn", "service:kitchen", "service:ferry", "service:bed", "leave"], "18.1 h"]
  beds ["buy:private_room", "buy:groom_loft", "buy:feather_suite", "back"]
REACH slept ["776 minutes", "7.0 h", (-577.5089, 15.5002, 186.2119)]
HOME-WORD at after the night: ["Belorgard"] in "The stone caravan from Corawick to Belorgard is held up near Belorgard by brigands: 2 days late."
FIRST LINE next morning ["waiting", "", "Corawick: Radwald is asleep on both feet, with a hammer in one hand. Go and ask."]
region settlement hamlet_1 "Rosunwyn" at (-220, -580): timber, green round timber_yard, 9 buildings, hearthfolk, birch_hills
region settlement hamlet_2 "Corawick" at (-560, 180): iron, street round forge_yard, 28 buildings, hearthfolk, fen
region settlement hamlet_3 "Zanigard" at (140, 600): fish, cross round well_square, 29 buildings, hearthfolk, temperate_meadow
ValleyWorld arrival: @CharacterBody3D@13003 held at (-577.51, 15.55, 186.21) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@13003 set down at (-577.51, 15.55, 186.21) after 4.5 s
REACH save and load [true, true, "0.0 m off"]
REACH waited 12.0 h
REACH at ["inn", "buy", true, "card", ["buy:hot_supper", "buy:mulled_cup", "buy:hot_bath", "buy:stall_night", "buy:road_bundle", "buy:spiced_wine", "buy:harvest_supper", "back"], ""]
REACH at ["inn", "buy:hot_supper", true, "card", ["buy:hot_supper", "buy:mulled_cup", "buy:hot_bath", "buy:stall_night", "buy:road_bundle", "buy:spiced_wine", "buy:harvest_supper", "back"], "You buy a hot supper of stew, bread and gravy for 15 coppers."]
REACH meal ["purse", 113, 98]
REACH at ["inn", "about:town", true, "card", ["board:find", "board:trade", "back"], "Corawick is known for the chain every smith adds a link to, and for its ale.\n\nThere is no bakery in Corawick, nor anywhere close.\n\nLost something? Then go to Zanigard and tell a stone. It\'ll be under your bed.\n\nThey\'ve a cheese in Rosunwyn that\'s older than their mayor, and has more sense.\n\nA strang"]
REACH lesson ["smith", ["act:strike_for_smith", "act:horseshoe_toss", "act:temper_test", "act:pride_chain_link", "act:break_in", "about:town", "hamlet:settlement_hamlet_2_p3", "own:buy:s216172782113783827:smith", "own:lease:s216172782113783827:smith", "school:ask", "leave"], true]
REACH at ["apothecary", "service:healer", true, "card", ["leave"], "\"The army surgeons bought my yarrow. Come back next week.\""]
REACH at ["town_hall", "act:read_notices", true, "card", ["act:petition", "act:pay_taxes", "act:read_notices", "act:council_lottery", "act:break_in", "about:town", "own:buy:s216172782113783827:town_hall", "own:lease:s216172782113783827:town_hall", "own:found:s216172782113783827", "leave"], "Between a lost goat and a new tax on chimneys, a notice that catches your eye. You hear things: the dead walk at the gibbet cage every night. A good walk north-east along the road to Belorgard.\n\nThe door is barred: it is the day of rest, and Gwenett Hedgeford keeps it. Gwenett\'s Hall opens again tom"]
HOME-WORD at town_hall act:read_notices: ["Belorgard"] in "Between a lost goat and a new tax on chimneys, a notice that catches your eye. You hear things: the dead walk at the gibbet cage every night. A good walk north-east along the road to Belorgard. /  / The door is barred: it is"
REACH at ["guard_tower", "service:watch", true, "card", ["buy", "sell", "act:night_watch", "act:climb_view", "act:spot_contest", "act:pinch_horn", "about:town", "own:buy:s216172782113783827:guard_tower", "own:lease:s216172782113783827:guard_tower", "service:watch", "leave"], "Lettly Harbertson looks through the roll and shuts it. \"Nothing here in your name.\"\n\n\"Double watch. Banners on the ridge two days ago, and the brazier\'s kept hot.\""]
REACH page [&"open_map", 35, "Local Survey | Close | Q / E  Pages | Chronicle Book | Worldline | Realm Ledger | World Codex | Journal | Inventory | Map | Market | Crafting | Chronicle | Realm > | Chart | Near | Whole country | Hide notes | Last quarter moon, rain. | You | Town | Drag to move, wheel for closer. [H] back to you. | Where you stand | Corawick. 190 paces south-west of The gibbet cage. | The weather closes in: you can see for 80 paces. | Nothing new | You have seen 3% of the country. | Mark this spot | A town. There is trouble there. | Temperate Meadow · Hearthfolk · 6,186 souls | Word from the road | ! Conflict: Hear ye! The Empire of Fenumund has been at war with the Free City of Varilstead these 46 days, since Day 1 of Reapmoon, Year 100. The Free City of Varilstead holds 1 towns and 1,675 souls; the Empire of Fenumund holds 33 and 26,912. | Travel here | Set my pin | Charted places"]
REACH page [&"open_journal", 12, "Things Owed · 0 open, 1 settled | Active (1) | Settled (1) | Rumours & Notices (26) | Places (0) | HINTS | Full | Light | None | Active situations | You are Gareth Wainwright, and you come up the road to Corawick with the afternoon half gone. Nobody here has heard of you, and nobody is waiting. | The inn lets its beds from dusk. Ask at any door that stands open: somebody will have work, or know who does."]
HOME-WORD at page open_inventory: ["Belorgard"] in "Made by Sigrid Coal-Browed of Belorgard, year 97"
REACH page [&"open_inventory", 29, "Satchel and Belt | 98 coppers, carrying 16.0 of 40 kg | All | Weapons | Armour | Provisions | Belongings | Load 16.0 / 40 kg | Turns cuts 28%, points 23%, blows 25% | In the pack | Quick bar | One-handed weapon, fine work | Damage | 24 | Reach | 0.9 m | Blows a minute | 103 | Bites armour | 10% | Turns a blow | 75% | Weight | 1.1 kg | Made by Sigrid Coal-Browed of Belorgard, year 97 | Charcoal forge, water-quenched, straw-tempered, 2 folds | Put away | Off quick bar | Lay down"]
REACH page [&"open_character", 70, "Gareth Wainwright | 1 perk earned | Character | Companions | Council | Crime | < Journey | Overview | Growth | Skills | Factions | Honours | To spend: 0 attribute, 0 focus | Might   3 of 10 | Blades   25 of 115 | Heavy Weapons   0 of 85 | Polearms   0 of 85 | Finesse   2 of 10 | Short Blades   0 of 65 | Bows and Throwing   0 of 65 | Riding   10 of 95 | Grit   3 of 10 | Brawling   5 of 85 | Athletics   20 of 115 | Smithing   5 of 85 | Wits   2 of 10 | Roguery   0 of 65 | Scouting   9 of 65 | Tactics   0 of 65 | Engineering   0 of 65 | Presence   2 of 10 | Charm   0 of 65 | Leadership   0 of 65 | Trade   0 of 65 | Lore   2 of 10 | Medicine   0 of 65 | Stewardship   5 of 65 | Elements   0 of 65 | Mysteries   0 of 65 | You grew up on a farm at the end of a lane, and drove cattle on the old roads when you were young. | You sold your sword to whoever paid, and learned to fight with sword and shield. | You came here to keep a vow you made at a graveside. | Few people in Corawick know you yet. | To the Empire of Fenumund you are an outsider. | How you are | You are whole. | You are soaked. | Health: 100 of 100 | Stamina: 100 of 100 | What you are good at | Blades: you know the work (level "]
REACH horse ["a stable", "Lambert\'s Livery", "horses within 60 m of it", 0, "owned", false]
REACH law before [0, "the Empire of Fenumund"]
REACH at ["smith", "no \'act:pinch_tools\' on the card", ["act:strike_for_smith", "act:horseshoe_toss", "act:temper_test", "act:pride_chain_link", "act:break_in", "about:town", "hamlet:settlement_hamlet_2_p3", "own:buy:s216172782113783827:smith", "own:lease:s216172782113783827:smith", "school:ask", "leave"]]
REACH law after [0, "Corawick: Radwald is asleep on both feet, with a hammer in one hand. Go and ask."]
REACH dungeons ["Blight Heart 308 m", "Haunted Manor 421 m", "Sinkhole 457 m", "Sinkhole 742 m"]
ValleyWorld arrival: a plant stands at (-695.15, 23.19, 256.58); set down beside it at (-694.40, 23.08, 256.58)
ValleyWorld arrival: a plant stands at (-695.25, 23.20, 256.64); set down beside it at (-694.50, 23.09, 256.64)
ValleyWorld arrival: a plant stands at (-718.63, 24.88, 270.94); set down beside it at (-717.88, 24.69, 270.94)
ValleyWorld arrival: a plant stands at (-718.73, 24.90, 271.00); set down beside it at (-717.98, 24.70, 271.00)
ValleyWorld arrival: a plant stands at (-718.83, 24.93, 271.06); set down beside it at (-718.08, 24.72, 271.06)
ValleyWorld arrival: a plant stands at (-718.93, 24.95, 271.12); set down beside it at (-718.18, 24.74, 271.12)
ValleyWorld arrival: a plant stands at (-719.03, 24.97, 271.18); set down beside it at (-718.28, 24.76, 271.18)
ValleyWorld arrival: a plant stands at (-719.13, 24.99, 271.25); set down beside it at (-718.38, 24.78, 271.25)
ValleyWorld arrival: a plant stands at (-719.23, 25.01, 271.31); set down beside it at (-718.48, 24.80, 271.31)
ValleyWorld arrival: a plant stands at (-719.33, 25.03, 271.37); set down beside it at (-718.58, 24.82, 271.37)
ValleyWorld arrival: a plant stands at (-719.43, 25.05, 271.43); set down beside it at (-718.78, 24.86, 271.80)
ValleyWorld arrival: a plant stands at (-719.53, 25.08, 271.49); set down beside it at (-718.88, 24.88, 271.86)
ValleyWorld arrival: a plant stands at (-719.63, 25.10, 271.55); set down beside it at (-718.98, 24.91, 271.93)
ValleyWorld arrival: a plant stands at (-719.73, 25.12, 271.61); set down beside it at (-719.08, 24.93, 271.99)
ValleyWorld arrival: a plant stands at (-719.83, 25.14, 271.67); set down beside it at (-719.08, 24.93, 271.67)
ValleyWorld arrival: a plant stands at (-719.93, 25.17, 271.73); set down beside it at (-719.18, 24.95, 271.73)
ValleyWorld arrival: a plant stands at (-720.03, 25.19, 271.79); set down beside it at (-719.28, 24.97, 271.79)
ValleyWorld arrival: a plant stands at (-803.71, 34.20, 322.98); set down beside it at (-802.96, 33.99, 322.98)
ValleyWorld arrival: a plant stands at (-803.81, 34.22, 323.04); set down beside it at (-803.06, 34.01, 323.04)
ValleyWorld arrival: a plant stands at (-803.91, 34.23, 323.10); set down beside it at (-803.16, 34.03, 323.10)
ValleyWorld arrival: a plant stands at (-804.01, 34.25, 323.16); set down beside it at (-803.26, 34.04, 323.16)
ValleyWorld arrival: a plant stands at (-804.10, 34.27, 323.22); set down beside it at (-803.35, 34.06, 323.22)
ValleyWorld arrival: a plant stands at (-804.20, 34.28, 323.28); set down beside it at (-804.58, 34.26, 323.93)
ValleyWorld arrival: a plant stands at (-804.30, 34.30, 323.34); set down beside it at (-804.68, 34.27, 323.99)
ValleyWorld arrival: a plant stands at (-804.40, 34.31, 323.40); set down beside it at (-804.78, 34.29, 324.05)
ValleyWorld arrival: a plant stands at (-804.50, 34.33, 323.46); set down beside it at (-804.50, 34.22, 324.21)
ValleyWorld arrival: a plant stands at (-804.60, 34.34, 323.52); set down beside it at (-804.60, 34.23, 324.27)
REACH at the mouth ["[@interact] Go down into The Unhallowed Hollow of Stileside\nA fair match for you.\nTracks in the dirt going in, none coming out.\nA blight heart; a hold, one level down: under the half hour", "Zanigard, east by the road: somebody cuts the nets there, every night."]
FIRST_LOOKS { "kinds": 17, "doll_frames": 0, "make_ms": 189, "ms": 189 }
REACH below [true, "[@interact] Climb back up", (8184.656, 2.500977, 1046.156)]
ValleyWorld arrival: @CharacterBody3D@13003 held at (-825.00, 36.55, 336.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@13003 set down at (-825.00, 36.55, 336.00) after 2.5 s
REACH back above [true, "1 m from the mouth", "Zanigard, east by the road: somebody cuts the nets there, every night."]
ValleyWorld arrival: a plant stands at (-804.49, 34.29, 323.93); set down beside it at (-804.12, 34.10, 324.58)
ValleyWorld arrival: a plant stands at (-804.39, 34.27, 323.87); set down beside it at (-804.02, 34.09, 324.52)
ValleyWorld arrival: a plant stands at (-804.29, 34.26, 323.81); set down beside it at (-803.92, 34.07, 324.46)
ValleyWorld arrival: a plant stands at (-804.19, 34.24, 323.75); set down beside it at (-803.82, 34.06, 324.40)
ValleyWorld arrival: a plant stands at (-804.09, 34.23, 323.69); set down beside it at (-803.44, 34.01, 324.07)
ValleyWorld arrival: a plant stands at (-803.99, 34.21, 323.63); set down beside it at (-803.24, 34.00, 323.63)
ValleyWorld arrival: a plant stands at (-803.89, 34.19, 323.57); set down beside it at (-803.14, 33.98, 323.57)
ValleyWorld arrival: a plant stands at (-803.79, 34.18, 323.51); set down beside it at (-803.04, 33.97, 323.51)
ValleyWorld arrival: a plant stands at (-803.69, 34.16, 323.45); set down beside it at (-802.94, 33.95, 323.45)
ValleyWorld arrival: a plant stands at (-803.59, 34.14, 323.39); set down beside it at (-802.84, 33.93, 323.39)
ValleyWorld arrival: a plant stands at (-803.49, 34.13, 323.34); set down beside it at (-802.74, 33.92, 323.34)
ValleyWorld arrival: a plant stands at (-779.86, 29.78, 309.43); set down beside it at (-779.49, 29.61, 310.08)
ValleyWorld arrival: a plant stands at (-779.76, 29.76, 309.37); set down beside it at (-779.39, 29.58, 310.02)
ValleyWorld arrival: a plant stands at (-779.66, 29.75, 309.31); set down beside it at (-779.29, 29.56, 309.96)
ValleyWorld arrival: a plant stands at (-779.56, 29.73, 309.25); set down beside it at (-779.56, 29.62, 310.00)
ValleyWorld arrival: a plant stands at (-779.46, 29.71, 309.19); set down beside it at (-779.46, 29.61, 309.94)
ValleyWorld arrival: a plant stands at (-779.36, 29.69, 309.13); set down beside it at (-778.61, 29.48, 309.13)
ValleyWorld arrival: a plant stands at (-779.26, 29.68, 309.07); set down beside it at (-778.51, 29.47, 309.07)
ValleyWorld arrival: a plant stands at (-779.16, 29.66, 309.01); set down beside it at (-778.41, 29.45, 309.01)
ValleyWorld arrival: a plant stands at (-779.06, 29.64, 308.95); set down beside it at (-778.31, 29.44, 308.95)
ValleyWorld arrival: a plant stands at (-778.96, 29.63, 308.90); set down beside it at (-778.21, 29.42, 308.90)
ValleyWorld arrival: a plant stands at (-778.86, 29.61, 308.84); set down beside it at (-778.11, 29.41, 308.84)
ValleyWorld arrival: a plant stands at (-774.53, 29.05, 306.29); set down beside it at (-773.88, 28.92, 306.67)
ValleyWorld arrival: a plant stands at (-774.43, 29.04, 306.23); set down beside it at (-773.78, 28.91, 306.61)
ValleyWorld arrival: a plant stands at (-774.33, 29.03, 306.17); set down beside it at (-773.68, 28.90, 306.55)
ValleyWorld arrival: a plant stands at (-774.23, 29.02, 306.11); set down beside it at (-773.58, 28.89, 306.49)
ValleyWorld arrival: a plant stands at (-774.13, 29.01, 306.05); set down beside it at (-773.48, 28.87, 306.43)
ValleyWorld arrival: a plant stands at (-774.03, 29.00, 306.00); set down beside it at (-773.38, 28.86, 306.37)
ValleyWorld arrival: a plant stands at (-773.93, 28.99, 305.94); set down beside it at (-773.18, 28.84, 305.94)
ValleyWorld arrival: a plant stands at (-773.83, 28.98, 305.88); set down beside it at (-773.08, 28.83, 305.88)
ValleyWorld arrival: a plant stands at (-773.73, 28.97, 305.82); set down beside it at (-772.98, 28.81, 305.82)
ValleyWorld arrival: a plant stands at (-773.63, 28.96, 305.76); set down beside it at (-772.88, 28.80, 305.76)
ValleyWorld arrival: a plant stands at (-773.53, 28.94, 305.70); set down beside it at (-772.78, 28.79, 305.70)
ValleyWorld arrival: a plant stands at (-773.43, 28.93, 305.64); set down beside it at (-772.68, 28.78, 305.64)
ValleyWorld arrival: a plant stands at (-773.33, 28.92, 305.58); set down beside it at (-772.58, 28.77, 305.58)
ValleyWorld arrival: a plant stands at (-734.62, 26.17, 282.80); set down beside it at (-733.87, 26.04, 282.80)
ValleyWorld arrival: a plant stands at (-734.52, 26.16, 282.74); set down beside it at (-733.77, 26.02, 282.74)
ValleyWorld arrival: a plant stands at (-734.42, 26.15, 282.68); set down beside it at (-733.67, 26.01, 282.68)
ValleyWorld arrival: a plant stands at (-734.32, 26.14, 282.62); set down beside it at (-733.57, 26.00, 282.62)
ValleyWorld arrival: a plant stands at (-734.22, 26.12, 282.56); set down beside it at (-733.47, 25.98, 282.56)
ValleyWorld arrival: a plant stands at (-734.12, 26.11, 282.50); set down beside it at (-733.37, 25.97, 282.50)
ValleyWorld arrival: a plant stands at (-734.02, 26.10, 282.44); set down beside it at (-733.27, 25.95, 282.44)
ValleyWorld arrival: a plant stands at (-733.92, 26.08, 282.38); set down beside it at (-733.17, 25.94, 282.38)
ValleyWorld arrival: a plant stands at (-698.63, 23.37, 261.61); set down beside it at (-698.26, 23.32, 262.26)
ValleyWorld arrival: a plant stands at (-698.53, 23.37, 261.55); set down beside it at (-698.16, 23.31, 262.20)
ValleyWorld arrival: a plant stands at (-698.43, 23.37, 261.49); set down beside it at (-698.06, 23.31, 262.14)
ValleyWorld arrival: a plant stands at (-698.33, 23.37, 261.43); set down beside it at (-697.96, 23.31, 262.08)
ValleyWorld arrival: a plant stands at (-698.23, 23.36, 261.37); set down beside it at (-698.23, 23.31, 262.12)
ValleyWorld arrival: a plant stands at (-698.13, 23.36, 261.31); set down beside it at (-697.75, 23.31, 261.96)
ValleyWorld arrival: a plant stands at (-698.03, 23.36, 261.25); set down beside it at (-697.65, 23.31, 261.90)
ValleyWorld arrival: a plant stands at (-697.93, 23.35, 261.20); set down beside it at (-697.55, 23.31, 261.85)
ValleyWorld arrival: a plant stands at (-697.83, 23.35, 261.14); set down beside it at (-697.08, 23.29, 261.14)
ValleyWorld arrival: a plant stands at (-697.73, 23.35, 261.08); set down beside it at (-696.98, 23.29, 261.08)
ValleyWorld arrival: a plant stands at (-697.63, 23.35, 261.02); set down beside it at (-696.88, 23.28, 261.02)
ValleyWorld arrival: a plant stands at (-697.53, 23.34, 260.96); set down beside it at (-696.78, 23.28, 260.96)
ValleyWorld arrival: a plant stands at (-697.43, 23.34, 260.90); set down beside it at (-696.68, 23.27, 260.90)
ValleyWorld arrival: a plant stands at (-632.38, 20.51, 222.61); set down beside it at (-631.73, 20.40, 222.99)
ValleyWorld arrival: a plant stands at (-632.28, 20.51, 222.55); set down beside it at (-631.63, 20.40, 222.93)
ValleyWorld arrival: a plant stands at (-632.18, 20.51, 222.49); set down beside it at (-631.53, 20.39, 222.87)
ValleyWorld arrival: a plant stands at (-632.08, 20.51, 222.43); set down beside it at (-631.33, 20.41, 222.43)
ValleyWorld arrival: a plant stands at (-631.98, 20.51, 222.37); set down beside it at (-631.23, 20.41, 222.37)
ValleyWorld arrival: a plant stands at (-631.88, 20.51, 222.31); set down beside it at (-631.13, 20.40, 222.31)
ValleyWorld arrival: a plant stands at (-631.78, 20.50, 222.25); set down beside it at (-631.03, 20.40, 222.25)
ValleyWorld arrival: a plant stands at (-631.68, 20.50, 222.20); set down beside it at (-630.93, 20.40, 222.20)
ValleyWorld arrival: a plant stands at (-631.58, 20.50, 222.14); set down beside it at (-630.83, 20.40, 222.14)
ValleyWorld arrival: a plant stands at (-626.65, 20.39, 219.24); set down beside it at (-625.90, 20.30, 219.24)
ValleyWorld arrival: a plant stands at (-626.55, 20.38, 219.18); set down beside it at (-625.80, 20.30, 219.18)
ValleyWorld arrival: a plant stands at (-626.45, 20.38, 219.12); set down beside it at (-625.70, 20.29, 219.12)
REACH at the end ["Corawick: Radwald is asleep on both feet, with a hammer in one hand. Go and ask.", "13.9 h", "waiting"]
FOUND [["the page", ["Belorgard"]], "Belorgard"]
FOUND [["the page", ["Aldric"]], "It answers to the Empire of Fenumund, under Aldric of Lorarfell."]
FOUND [["the page", ["Sunken Flagon"]], "The Sunken Flagon"]
FOUND [["the page", ["Marta"]], "The inn on the square. Marta keeps the fire, the beds and the news."]
FOUND [["the page", ["Belorgard"]], "A newcomer to Belorgard"]
FOUND [["the page", ["Belorgard"]], "Step into the life of someone in Belorgard: their household, standing and history become yours."]
FOUND [["the page", ["Maud"]], "Maud of Pelluholt"]
FOUND [["the page", ["Belorgard"]], "Beginning in Belorgard as a newcomer"]
FOUND [["the page, chosen", ["Belorgard"]], "Only in Belorgard can you step into the life of someone who already lives there."]
FOUND [["after the night", ["Belorgard"]], "The stone caravan from Corawick to Belorgard is held up near Belorgard by brigands: 2 days late."]
FOUND [["town_hall act:read_notices", ["Belorgard"]], "Between a lost goat and a new tax on chimneys, a notice that catches your eye. You hear things: the dead walk at the gibbet cage every night. A good walk north-east along the road to Belorgard.\n\nThe door is barred: it is the day of rest, and Gwenett Hedgeford keeps it. Gwenett\'s Hall opens again tomorrow at 10:00."]
FOUND [["page open_inventory", ["Belorgard"]], "Made by Sigrid Coal-Browed of Belorgard, year 97"]
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

probe_reach -- --seed=77 --place=town @ c8fdc7b2, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
PAGE step [4, true, ["hub Belorgard (Village)", "hamlet_1 Draorwick (City)", "hamlet_2 Pellarias (Village)", "hamlet_3 Eviholt (Town)"]]
HOME-WORD at the page: ["Belorgard"] in "Belorgard"
HOME-WORD at the page: ["Sunken Flagon"] in "The Sunken Flagon"
HOME-WORD at the page: ["Marta"] in "The inn on the square. Marta keeps the fire, the beds and the news."
HOME-WORD at the page: ["Belorgard"] in "A newcomer to Belorgard"
HOME-WORD at the page: ["Belorgard"] in "Step into the life of someone in Belorgard: their household, standing and history become yours."
HOME-WORD at the page: ["Belorgard"] in "Beginning in Belorgard as a newcomer"
PAGE offers ["Place_hub", "Place_hamlet_1", "Place_hamlet_2", "Place_hamlet_3"]
PAGE button ["hamlet_1", true]
PAGE chosen hamlet_1
HOME-WORD at the page, chosen: ["Belorgard"] in "Only in Belorgard can you step into the life of someone who already lives there."
region settlement hamlet_1 "Draorwick" at (280, -520): timber, street round timber_yard, 118 buildings, hearthfolk, pine_upland
region settlement hamlet_2 "Pellarias" at (80, 660): grain, green round green, 28 buildings, hearthfolk, blossom_vale
region settlement hamlet_3 "Eviholt" at (500, 340): cloth, cross round fold, 71 buildings, hearthfolk, mixed_forest
ValleyWorld arrival: Actor1001 held at (330.00, 37.80, -470.00) until the ground there is live
journey start.place hamlet_1 -> (330.0, 37.8, -470.0), player at (330.0, 37.8, -470.0)
WARNING: ValleyHorseDealings: no ground for own_factor's rail near [-31.0, -15.0]
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/we/valley_horse_dealings.gd:139)
         [1] build (res://scenes/valley/valley_mounts.gd:201)
         [2] after_world_ready (res://scenes/valley/valley_economy_binding.gd:415)
         [3] _ready (res://scenes/valley/living_valley.gd:749)
         [4] start_world_from_config (res://scenes/launcher.gd:1346)
         [5] _start_and_prewarm (res://scenes/launcher.gd:747)
         [6] _veiled (res://scenes/launcher.gd:1088)
         [7] _on_menu_start_world (res://scenes/launcher.gd:725)
         [8] launch_new_world (res://scenes/menu/main_menu.gd:1281)
         [9] _begin_journey (res://scenes/menu/main_menu.gd:2380)
         [10] <anonymous lambda> (res://scenes/menu/main_menu.gd:2375)
         [11] _begin (res://tests/z/probe_reach.gd:96)
         [12] frames (res://tests/townlife/town_drive.gd:35)
ARRIVAL ["chosen", "Draorwick", "city", "he stands 71 m from its middle, 574 m from Belorgard\'s"]
  SCREEN Steel arming sword
  SCREEN Talk to Elfa Harwalds
  SCREEN Draorwick has work for willing hands, at Kat's Physic: Gather simples for the apothecary.
ValleyWorld arrival: Actor1001 set down at (330.00, 37.80, -470.00) after 40.0 s
  SCREEN Talk to Elfric Goodbody
  SCREEN Talk to Eada Elderworth
  SCREEN Talk to Ethilda Sawyer
FIRST LINE ["waiting", "", "goal", "Draorwick has work for willing hands, at Kat\'s Physic: Gather simples for the apothecary.", "hour 15.7"]
PEOPLE [true, 403]
HUD in the middle ["Draorwick has work for willing hands, at Kat\'s Physic: Gather simples for the apothecary.", "[@interact] Talk to Ysolly Osmundson"]
REACH shop ["general_shop", "The Wide Shelf", "15.9 h", "prompt", "[@interact] The Wide Shelf (shut: it is the day of rest)", "card", ["act:haggle", "act:gossip", "act:odd_job", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Frey of Morilthas keeps it. The Wide Shelf opens again tomorrow at 07:00."]
REACH shop ["inn", "The Crossed Keys", "16.0 h", "prompt", "[@interact] Take a room at The Crossed Keys", "card", ["beds", "buy", "sell", "act:hearth_tales", "act:haunted_chamber", "act:wash_pots", "act:lift_purse", "about:town", "service:ferry", "service:bed", "leave"], "\"Come in out of the weather, love. Supper\'s on, the beds are aired, and there\'s singing later whether you like it or not.\""]
  wares ["buy:hot_supper", "buy:mulled_cup", "buy:hot_bath", "buy:stall_night", "buy:road_bundle", "buy:spiced_wine", "buy:harvest_supper", "back"]
REACH shop ["smith", "The Black Shop", "16.1 h", "prompt", "[@interact] The Black Shop (shut: it is the day of rest)", "card", ["act:strike_for_smith", "act:horseshoe_toss", "act:temper_test", "act:break_in", "about:town", "own:buy:s216172782113783828:smith", "own:lease:s216172782113783828:smith", "school:ask", "leave"], "The door is barred: it is the day of rest, and Merett Dyer keeps it. The Black Shop opens again tomorrow at 06:00."]
REACH shop ["apothecary", "Kat\'s Physic", "16.1 h", "prompt", "[@interact] Consult Kat\'s Physic", "card", ["talk", "buy", "sell", "act:diagnosis", "act:guess_the_jar", "act:gather_for_keeper", "act:palm_vial", "about:town", "own:buy:s216172782113783828:apothecary", "own:lease:s216172782113783828:apothecary", "service:bench", "leave"], "\"Feverfew for the head, chamomile for the nerves, and a sit-down for the both of us.\""]
  wares ["buy:willow_tonic", "buy:broth_tincture", "buy:yarrow_poultice", "buy:silverleaf", "buy:sleep_draught", "buy:theriac", "buy:silk_bandage", "buy:chamomile_twist", "back"]
REACH shop ["guard_tower", "The Long Watch", "16.2 h", "prompt", "[@interact] Climb The Long Watch", "card", ["talk", "buy", "sell", "act:night_watch", "act:climb_view", "act:spot_contest", "act:pride_shot_push", "act:pinch_horn", "about:town", "service:watch", "leave"], "\"Hue and cry starts here. One blow on the horn and the hundred comes running.\""]
  wares ["buy:brazier_coals", "buy:watchmans_tea", "buy:signal_horn", "buy:spyglass_hire", "buy:old_spyglass", "back"]
REACH shop ["gaol", "Tedley\'s Lockhouse", "16.3 h", "prompt", "[@interact] Visit Tedley\'s Lockhouse", "card", ["talk", "beds", "buy", "sell", "act:prisoner_secret", "act:pay_bail", "act:night_shift", "act:break_out", "about:town", "leave"], "\"Mind the stocks on your way in. Mind the stocks on your way out.\""]
  wares ["buy:prison_gruel", "buy:confiscated_knife", "buy:manacles", "buy:visitors_wine", "back"]
REACH shop ["courthouse", "The Hall of Pleas", "16.3 h", "prompt", "[@interact] The Hall of Pleas (shut: it is the day of rest)", "card", ["act:bet_verdict", "act:juror", "act:plead_case", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Wenna Tedwickson keeps it. The Hall of Pleas opens again tomorrow at 09:00."]
REACH shop ["temple", "The Bell Chapel", "16.5 h", "prompt", "[@interact] Enter The Bell Chapel", "card", ["talk", "buy", "sell", "act:pray", "act:cast_lots", "act:ring_bell", "act:vigil", "act:alms", "act:rob_box", "about:town", "school:ask", "leave"], "\"The Hearth Mother keeps the fire lit. Leave a little bread for her, and take a little for yourself.\""]
  wares ["buy:votive_candle", "buy:prayer_token", "buy:holy_water", "buy:willow_tonic", "buy:dole_loaf", "buy:silver_icon", "buy:relic_touch", "buy:corn_dolly", "back"]
ValleyWorld arrival: Actor1001 held at (202.71, 36.60, -594.28) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (202.71, 36.60, -594.28) after 15.1 s
REACH shop ["stable", "The Painted Mare", "16.9 h", "prompt", "[@interact] Visit The Painted Mare", "card", ["talk", "buy", "sell", "act:race_bet", "act:ride_the_unbroken", "act:muck_out", "act:steal_tack", "about:town", "school:ask", "leave"], "\"Lovely old thing, isn\'t she? Carrots are a copper, and she\'ll love you for it.\""]
  wares ["buy:oat_feed", "buy:groom_full", "buy:stall_night", "buy:new_shoes", "buy:saddle_oil", "buy:barding_polish", "buy:carrot_bunch", "back"]
REACH shop ["bank", "Edmund\'s Counting House", "17.1 h", "prompt", "[@interact] Edmund\'s Counting House (shut: it is the day of rest)", "card", ["act:count_takings", "act:venture", "act:debtors_board", "act:crack_vault", "about:town", "school:ask", "leave"], "The door is barred: it is the day of rest, and Edmund Tedwickson keeps it. Edmund\'s Counting House opens again tomorrow at 09:00."]
REACH shop ["bathhouse", "The Draorwick Baths", "17.2 h", "prompt", "[@interact] The Draorwick Baths (shut: opens at 06:00)", "card", ["act:steam_room", "act:cold_plunge", "act:wrestle", "act:full_round", "act:skip_warm", "act:stoke", "act:break_in", "about:town", "school:ask", "leave"], "The door is barred. The Draorwick Baths opens at 06:00."]
REACH shop ["gaming_house", "The Last Throw", "17.3 h", "prompt", "[@interact] The Last Throw (shut: opens at 18:00)", "card", ["talk", "act:hazard", "act:three_crowns", "act:long_pot", "act:watch_table", "act:break_in", "about:town", "leave"], "The door is barred. The Last Throw opens at 18:00."]
REACH shop ["library", "The Draorwick Library", "17.5 h", "prompt", "[@interact] Read at The Draorwick Library", "card", ["talk", "buy", "sell", "act:study_history", "act:stacks", "act:copy_work", "act:debate", "act:print_run", "act:bind_manuscript", "act:underground_press", "act:slip_book", "about:town", "school:ask", "leave"], "\"Hands clean? Then you may touch the books. Quietly.\""]
  wares ["buy:almanac", "buy:paper_ink", "buy:copied_map", "buy:reading_hour", "buy:broadside", "buy:herbal", "buy:illuminated_hours", "back"]
REACH shop ["theatre", "The Rose and Mask", "17.7 h", "prompt", "[@interact] See a play at The Rose and Mask", "card", ["talk", "buy", "sell", "act:watch_play", "act:heckle", "act:join_extra", "act:audition", "act:lampoon", "act:open_yard", "act:work_pit", "about:town", "leave"], "\"Tonight: a tragedy with a happy ending. The author\'s dead, so no complaints.\""]
  wares ["buy:pit_ticket", "buy:gallery_seat", "buy:roast_nuts", "buy:playbill", "buy:ballad_sheet", "buy:lords_box", "buy:sweet_wine", "back"]
REACH shop ["barracks", "The Spear and Shield", "17.8 h", "prompt", "[@interact] Enter The Spear and Shield", "card", ["talk", "buy", "sell", "act:drill", "act:arm_wrestle", "act:sparring", "act:lift_from_stores", "about:town", "school:ask", "leave"], "The keeper looks at your boots before he looks at you. In this quarter that is an answer.\n\n\"Halt. State your business. Quartermaster\'s to the left, drill yard straight on.\""]
  wares ["buy:mess_stew", "buy:surplus_spear", "buy:padded_jack", "buy:whetstone", "buy:iron_rations", "buy:mail_shirt", "buy:officers_brandy", "back"]
REACH shop ["tavern", "The Hog in Armour", "17.9 h", "prompt", "[@interact] Drink at The Hog in Armour", "card", ["talk", "buy", "sell", "act:knucklebones", "act:arm_wrestle", "act:sing_for_supper", "act:skim_till", "about:town", "school:ask", "service:table", "service:barrel", "leave"], "\"Cider\'s from the orchard and the pickle\'s my mum\'s. The fiddler starts after his third.\""]
  wares ["buy:brown_ale", "buy:strong_ale", "buy:meat_pie", "buy:small_beer", "buy:fine_wine", "buy:game_pie", "buy:rough_cider", "buy:ploughmans", "back"]
REACH shop ["cookshop", "The Ladle", "18.0 h", "prompt", "[@interact] Eat at The Ladle", "card", ["talk", "buy", "sell", "act:pie_eating", "act:mystery_stew", "act:turn_the_spit", "act:snatch_pie", "about:town", "service:kitchen", "leave"], "The keeper looks at your boots before he looks at you. In this quarter that is an answer.\n\n\"Bacon\'s on. Bubble and squeak, a big plate, and gravy if you ask nicely.\""]
  wares ["buy:pottage", "buy:sausage_stick", "buy:pie_porter", "buy:roast_plate", "buy:pigeon_pie", "buy:bubble_squeak", "back"]
REACH shop ["bowyer", "The Sign of the Broad Arrow", "18.2 h", "prompt", "[@interact] The Sign of the Broad Arrow (shut: it is the day of rest)", "card", ["act:popinjay", "act:clout_match", "act:fletch_arrows", "act:break_in", "about:town", "school:ask", "leave"], "The door is barred: it is the day of rest, and Elfmund Edberts keeps it. The Sign of the Broad Arrow opens again tomorrow at 07:00."]
REACH shop ["tailor", "Kat, Tailor and Draper", "18.3 h", "prompt", "[@interact] Kat, Tailor and Draper (shut: it is the day of rest)", "card", ["act:dress_for_the_hall", "act:needle_race", "act:pattern_book", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Kat Fairweather keeps it. Kat, Tailor and Draper opens again tomorrow at 08:00."]
REACH shop ["brewery", "The Malt Shovel", "18.3 h", "prompt", "[@interact] Visit The Malt Shovel", "card", ["talk", "buy", "sell", "act:tasting_flight", "act:barrel_roll", "act:turn_the_mash", "act:brew_cask", "act:lay_down", "act:feast_pour", "act:roll_away_cask", "about:town", "leave"], "\"Every barrel marked with my sign. If it\'s sour, I\'ll know who did it.\""]
  wares ["buy:ale_jug", "buy:stout_firkin", "buy:small_beer_cask", "buy:brewers_yeast", "buy:malt_sack", "buy:seasoned_ale", "buy:barley_wine", "back"]
REACH shop ["pawnbroker", "Uncle Frey\'s", "18.4 h", "prompt", "[@interact] Uncle Frey\'s (shut: it is the day of rest)", "card", ["act:mystery_box", "act:ticket_raffle", "act:spot_the_fake", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Frey of Itharford keeps it. Uncle Frey\'s opens again tomorrow at 09:00."]
REACH shop ["market_hall", "The Cloth Hall", "18.5 h", "prompt", "[@interact] The Cloth Hall (shut: it is the day of rest)", "card", ["act:noon_auction", "act:weigh_contest", "act:porter_work", "act:bid_rival", "act:sealed_bid", "act:grain_forward", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Hal Simleys keeps it. The Cloth Hall opens again tomorrow at 06:00."]
REACH shop ["guildhall", "The Hall of the Worshipful Company", "18.6 h", "prompt", "[@interact] The Hall of the Worshipful Company (shut: it is the day of rest)", "card", ["act:join", "act:dues", "act:feast", "act:apprentice_task", "act:masterpiece", "act:outside_trade", "act:break_in", "about:town", "school:ask", "leave"], "This is the hall of the carpenters and coopers. Their shops here: The Sign of the Broad Arrow, The Long Blade, The Smoking Clamps and Hettie\'s Barrels.\n\nThe door is barred: it is the day of rest, and "]
REACH shop ["warehouse", "The Tally House", "18.8 h", "prompt", "[@interact] The Tally House (shut: it is the day of rest)", "card", ["act:day_labour", "act:rent_corner", "act:crate_auction", "act:break_in", "about:town", "own:buy:s216172782113783828:warehouse", "own:lease:s216172782113783828:warehouse", "leave"], "The door is barred: it is the day of rest, and Simard Tedwickson keeps it. The Tally House opens again tomorrow at 06:00."]
REACH shop ["noble_house", "The Halard Town House", "19.1 h", "prompt", "[@interact] The Halard Town House (shut: opens at 09:00)", "card", ["act:audience", "act:dinner", "act:petition", "act:break_in", "about:town", "leave"], "The door is barred. The Halard Town House opens at 09:00."]
REACH shop ["town_hall", "The Guildhall of Draorwick", "19.3 h", "prompt", "[@interact] The Guildhall of Draorwick (shut: it is the day of rest)", "card", ["act:petition", "act:pay_taxes", "act:read_notices", "act:council_lottery", "act:break_in", "about:town", "own:found:s216172782113783828", "school:ask", "leave"], "The door is barred: it is the day of rest, and Radwald Baker keeps it. The Guildhall of Draorwick opens again tomorrow at 09:00."]
REACH shop ["bakery", "Fulk\'s Ovens", "19.4 h", "prompt", "[@interact] Fulk\'s Ovens (shut: opens at 04:00)", "card", ["talk", "act:coin_in_cake", "act:dawn_shift", "act:baking_contest", "act:break_in", "about:town", "leave"], "The door is barred. Fulk\'s Ovens opens at 04:00."]
REACH shop ["money_changer", "Mab the Changer", "19.5 h", "prompt", "[@interact] Mab the Changer (shut: it is the day of rest)", "card", ["act:weigh", "act:coin_tray", "act:rate_talk", "act:assay_purse", "act:pass_clipped", "act:pyx_wager", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Mab Pottage keeps it. Mab the Changer opens again tomorrow at 08:00."]
REACH shop ["slum_lodging", "The Leaning House", "19.6 h", "prompt", "[@interact] Lodge at The Leaning House", "card", ["talk", "beds", "buy", "sell", "act:cheap_bed", "act:knucklebones", "act:gutter_talk", "act:day_labour", "act:rifle_sleeper", "about:town", "own:buy:s216172782113783828:slum_lodging", "own:lease:s216172782113783828:slum_lodging", "leave"], "\"Cheap, and no questions,\" says the keeper. \"Count your change, and count your fingers.\"\n\n\"Copper for the rope, three for straw, six for a room with a door. Pay first.\""]
  wares ["buy:pottage", "buy:small_beer", "buy:rag_blanket", "buy:hot_brick", "buy:gin_tot", "back"]
REACH shop ["hospital", "The Long Ward", "19.9 h", "prompt", "[@interact] Visit The Long Ward", "card", ["talk", "beds", "buy", "sell", "act:dress_wounds", "act:physician", "act:ward_work", "act:assist_surgery", "act:theriac", "act:nostrum", "act:fumigate", "act:lift_draught", "about:town", "school:ask", "leave"], "\"The physician is on her rounds. I\'m the matron. I\'m the one you want.\""]
  wares ["buy:willow_tonic", "buy:yarrow_poultice", "buy:silverleaf_draught", "buy:linen_bandage", "buy:vinegar_sponge", "buy:purge", "back"]
REACH shop ["sawmill", "The Long Blade", "20.2 h", "prompt", "[@interact] The Long Blade (shut: opens at 06:00)", "card", ["act:bottom_man", "act:log_roll", "act:read_grain", "act:break_in", "about:town", "leave"], "The door is barred. The Long Blade opens at 06:00."]
REACH shop ["charcoal_burner", "The Smoking Clamps", "20.2 h", "prompt", "[@interact] Go up to The Smoking Clamps", "card", ["talk", "buy", "sell", "act:watch_clamp", "act:ember_walk", "act:smoke_tales", "act:lift_coal", "about:town", "leave"], "\"Smoke\'s blue. Blue\'s good. White\'s water, and black\'s ruin.\""]
  wares ["buy:coal_sack", "buy:smith_coal", "buy:smoked_hare", "buy:drawing_stick", "buy:vine_coal", "back"]
REACH shop ["glassblower", "The Long Breath", "20.6 h", "prompt", "[@interact] The Long Breath (shut: opens at 07:00)", "card", ["act:blow_bubble", "act:stoke_shift", "act:break_drop", "act:break_in", "about:town", "leave"], "The door is barred. The Long Breath opens at 07:00."]
REACH shop ["alchemist", "Radwick, Artist of Fire", "20.6 h", "prompt", "[@interact] Radwick, Artist of Fire (shut: opens at 10:00)", "card", ["act:rent_bench", "act:test_elixir", "act:transmutation", "act:break_in", "about:town", "leave"], "The door is barred. Radwick, Artist of Fire opens at 10:00."]
REACH shop ["cooper", "Hettie\'s Barrels", "20.7 h", "prompt", "[@interact] Hettie\'s Barrels (shut: opens at 07:00)", "card", ["act:raise_cask", "act:barrel_ride", "act:sound_the_row", "act:break_in", "about:town", "own:buy:s216172782113783828:cooper", "own:lease:s216172782113783828:cooper", "leave"], "The door is barred. Hettie\'s Barrels opens at 07:00."]
REACH shop ["goldsmith", "Gil\'s Loupe", "20.9 h", "prompt", "[@interact] Gil\'s Loupe (shut: opens at 09:00)", "card", ["act:true_or_gilt", "act:sweep_shop", "act:set_stone", "act:break_in", "about:town", "own:buy:s216172782113783828:goldsmith", "own:lease:s216172782113783828:goldsmith", "leave"], "The door is barred. Gil\'s Loupe opens at 09:00."]
REACH talk ["settlement_hamlet_1_p18", "guard", ["We\'re known for a wall that held. Eleven weeks they sat out there. My people ate the dog, and then said sorry to the basket."], ["hamlet:ask:hamlet_1=Ask about the saw that hangs still", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "school:ask=I hear you know something worth learning.", "farewell=Farewell."]]
REACH talk ["settlement_hamlet_1_p31", "worker", ["There was light in the howe every night since spring. Now it\'s gone out, and I don\'t like that any better.", "Have you seen the bank of acorns? East of here, a short walk. Take bread. Leave some there."], ["hamlet:ask:hamlet_1=Ask about the saw that hangs still", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "farewell=Farewell."]]
REACH talk ["settlement_hamlet_1_p45", "woodcutter", ["They lit him down the shaft, the smallest bearer first.", "There was a fire here fifteen years ago. I\'m told I\'d only have been in the way."], ["hamlet:ask:hamlet_1=Ask about the saw that hangs still", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "farewell=Farewell."]]
REACH talk ["settlement_hamlet_1_p62", "worker", ["We don\'t bite. Well, the geese do.", "I sold a mule in Eviholt once. South, by the road. They still talk of the mule."], ["hamlet:ask:hamlet_1=Ask about the saw that hangs still", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "school:ask=I hear you know something worth learning.", "farewell=Farewell."]]
REACH bed card ["[@interact] Take a room at The Crossed Keys", ["beds", "evening:sit", "buy", "sell", "act:hearth_tales", "act:haunted_chamber", "act:wash_pots", "act:lift_purse", "about:town", "service:ferry", "service:bed", "leave"], "21.3 h"]
  beds ["buy:private_room", "buy:groom_loft", "buy:feather_suite", "back"]
REACH slept ["582 minutes", "7.0 h", (269.1721, 37.502, -513.0756)]
FIRST LINE next morning ["waiting", "", "Draorwick: Kit stands beside a saw that isn\'t going. Go and ask."]
region settlement hamlet_1 "Draorwick" at (280, -520): timber, street round timber_yard, 118 buildings, hearthfolk, pine_upland
region settlement hamlet_2 "Pellarias" at (80, 660): grain, green round green, 28 buildings, hearthfolk, blossom_vale
region settlement hamlet_3 "Eviholt" at (500, 340): cloth, cross round fold, 71 buildings, hearthfolk, mixed_forest
ValleyWorld arrival: @CharacterBody3D@12286 held at (269.17, 37.55, -513.08) until the ground there is live
WARNING: ValleyHorseDealings: no ground for own_factor's rail near [-31.0, -15.0]
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/we/valley_horse_dealings.gd:139)
         [1] build (res://scenes/valley/valley_mounts.gd:201)
         [2] after_world_ready (res://scenes/valley/valley_economy_binding.gd:415)
         [3] action_quick_load (res://scenes/valley/living_valley.gd:4580)
         [4] _town (res://tests/z/probe_reach.gd:248)
         [5] frames (res://tests/townlife/town_drive.gd:35)
ValleyWorld arrival: @CharacterBody3D@12286 set down at (269.17, 37.55, -513.08) after 6.2 s
REACH save and load [true, true, "0.0 m off"]
REACH waited 12.0 h
REACH at ["inn", "buy", true, "card", ["buy:hot_supper", "buy:mulled_cup", "buy:hot_bath", "buy:stall_night", "buy:road_bundle", "buy:spiced_wine", "buy:harvest_supper", "back"], ""]
REACH at ["inn", "buy:hot_supper", true, "card", ["buy:hot_supper", "buy:mulled_cup", "buy:hot_bath", "buy:stall_night", "buy:road_bundle", "buy:spiced_wine", "buy:harvest_supper", "back"], "You buy a hot supper of stew, bread and gravy for 11 coppers."]
REACH meal ["purse", 121, 110]
REACH at ["inn", "about:town", true, "card", ["board:find", "board:trade", "back"], "Draorwick is known for a wall that held, and for its alchemist\'s smoke.\n\nDraorwick lacks little. But bread and grain? That has to come from elsewhere, and you pay for the road.\n\nNever ask in Eviholt what the bench was about. I missed a whole harvest that way.\n\nHoney from Pellarias is good. It\'s all "]
REACH lesson ["smith", ["ask", "leave"], true]
REACH at ["apothecary", "no \'service:healer\' on the card", ["talk", "buy", "sell", "act:diagnosis", "act:guess_the_jar", "act:gather_for_keeper", "act:palm_vial", "about:town", "own:buy:s216172782113783828:apothecary", "own:lease:s216172782113783828:apothecary", "service:bench", "leave"]]
REACH at ["town_hall", "act:read_notices", true, "card", ["buy", "sell", "act:petition", "act:pay_taxes", "act:read_notices", "act:council_lottery", "act:forge_licence", "about:town", "own:found:s216172782113783828", "school:ask", "service:hall", "leave"], "Between a lost goat and a new tax on chimneys, a notice that catches your eye. They say the dead walk at the windmill every night. Half a mile south along the east highroad, by Fenilias.\n\n\"Moot\'s at noon. Hundred-court after. Bring your tithing-man.\""]
HOME-WORD at town_hall act:read_notices: ["Belorgard"] in "Between a lost goat and a new tax on chimneys, a notice that catches your eye. They say the dead walk at the windmill every night. Half a mile south along the east highroad, by Belorgard. /  / "Moot's at noon. Hundred-court "
REACH at ["guard_tower", "service:watch", true, "card", ["talk", "buy", "sell", "act:night_watch", "act:climb_view", "act:spot_contest", "act:pride_shot_push", "act:pinch_horn", "about:town", "service:watch", "leave"], "Robin Dyer looks through the roll and shuts it. \"Nothing here in your name.\"\n\n\"Hue and cry starts here. One blow on the horn and the hundred comes running.\""]
HOME-WORD at page open_map: ["Belorgard"] in "Draorwick. 610 paces north-east of Belorgard."
REACH page [&"open_map", 35, "Local Survey | Close | Q / E  Pages | Chronicle Book | Worldline | Realm Ledger | World Codex | Journal | Inventory | Map | Market | Crafting | Chronicle | Realm > | Chart | Near | Whole country | Hide notes | Last quarter moon, an overcast sky. | You | Not yet seen | Drag to move, wheel for closer. [H] back to you. | Where you stand | Draorwick. 610 paces north-east of Belorgard. | You can see for 210 paces from here. | Nothing new | You have seen 8% of the country. 1 place by hearsay only. | Mark this spot | A quiet town. | Temperate Meadow · Hearthfolk · 5,085 souls | Word from the road | The roads are quiet; no word from this place. | Travel here | Set my pin | Charted places"]
REACH page [&"open_journal", 12, "Things Owed · 0 open, 1 settled | Active (1) | Settled (1) | Rumours & Notices (18) | Places (0) | HINTS | Full | Light | None | Active situations | You are Maren Wainwright, and you come up the road to Draorwick with the afternoon half gone. Nobody here has heard of you, and nobody is waiting. | The inn lets its beds from dusk. Ask at any door that stands open: somebody will have work, or know who does."]
HOME-WORD at page open_inventory: ["Belorgard"] in "Made by Torsten Hammer-Born of Belorgard, year 98"
REACH page [&"open_inventory", 29, "Satchel and Belt | 110 coppers, carrying 16.0 of 40 kg | All | Weapons | Armour | Provisions | Belongings | Load 16.0 / 40 kg | Turns cuts 28%, points 23%, blows 25% | In the pack | Quick bar | One-handed weapon, fine work | Damage | 24 | Reach | 0.9 m | Blows a minute | 103 | Bites armour | 10% | Turns a blow | 75% | Weight | 1.1 kg | Made by Torsten Hammer-Born of Belorgard, year 98 | Charcoal forge, water-quenched, straw-tempered, 2 folds | Put away | Off quick bar | Lay down"]
REACH page [&"open_character", 68, "1 perk earned | Character | Companions | Council | Crime | < Journey | Overview | Growth | Skills | Factions | Honours | To spend: 0 attribute, 0 focus | Might   3 of 10 | Blades   25 of 115 | Heavy Weapons   0 of 85 | Polearms   0 of 85 | Finesse   2 of 10 | Short Blades   0 of 65 | Bows and Throwing   0 of 65 | Riding   10 of 95 | Grit   3 of 10 | Brawling   5 of 85 | Athletics   20 of 115 | Smithing   5 of 85 | Wits   2 of 10 | Roguery   0 of 65 | Scouting   7 of 65 | Tactics   0 of 65 | Engineering   0 of 65 | Presence   2 of 10 | Charm   0 of 65 | Leadership   0 of 65 | Trade   0 of 65 | Lore   2 of 10 | Medicine   0 of 65 | Stewardship   5 of 65 | Elements   0 of 65 | Mysteries   0 of 65 | You grew up on a farm at the end of a lane, and drove cattle on the old roads when you were young. | You sold your sword to whoever paid, and learned to fight with sword and shield. | You came here to keep a vow you made at a graveside. | Few people in Draorwick know you yet. | To the Empire of Ashunmar you are an outsider. | How you are | You are whole. | Health: 100 of 100 | Stamina: 100 of 100 | What you are good at | Blades: you know the work (level 25) | Athletics: you have made a star"]
REACH horse ["a stable", "The Painted Mare", "horses within 60 m of it", 0, "owned", false]
REACH law before [0, "the Empire of Ashunmar"]
REACH at ["smith", "act:pinch_tools", true, "card", ["talk", "buy", "sell", "act:strike_for_smith", "act:horseshoe_toss", "act:temper_test", "act:pinch_tools", "about:town", "own:buy:s216172782113783828:smith", "own:lease:s216172782113783828:smith", "school:ask", "service:forge", "leave"], "Under the coat and out the gate. Still warm.\n\nCoin first today. You know why.\n\n\"Ploughshares Monday, horseshoes Tuesday, anything else when the kettle\'s on.\""]
REACH law after [22, "Draorwick: Kit stands beside a saw that isn\'t going. Go and ask."]
REACH dungeons ["Sunken Temple 256 m", "Barrow 352 m", "Abandoned Mine 422 m", "Abandoned Mine 586 m"]
ValleyWorld arrival: a plant stands at (198.32, 37.21, -481.97); set down beside it at (199.07, 37.22, -481.97)
ValleyWorld arrival: a plant stands at (198.22, 37.20, -481.91); set down beside it at (198.97, 37.21, -481.91)
ValleyWorld arrival: a plant stands at (198.13, 37.19, -481.84); set down beside it at (198.88, 37.20, -481.84)
ValleyWorld arrival: a plant stands at (198.03, 37.18, -481.77); set down beside it at (198.78, 37.19, -481.77)
ValleyWorld arrival: a plant stands at (197.94, 37.17, -481.70); set down beside it at (198.69, 37.18, -481.70)
ValleyWorld arrival: a plant stands at (197.84, 37.16, -481.64); set down beside it at (197.84, 37.09, -480.89)
ValleyWorld arrival: a plant stands at (197.75, 37.16, -481.57); set down beside it at (197.75, 37.08, -480.82)
ValleyWorld arrival: a plant stands at (197.65, 37.15, -481.50); set down beside it at (198.03, 37.10, -480.85)
ValleyWorld arrival: a plant stands at (197.56, 37.14, -481.43); set down beside it at (197.93, 37.09, -480.78)
ValleyWorld arrival: a plant stands at (197.46, 37.13, -481.37); set down beside it at (197.84, 37.08, -480.72)
ValleyWorld arrival: a plant stands at (144.70, 32.65, -443.83); set down beside it at (145.45, 32.66, -443.83)
ValleyWorld arrival: a plant stands at (144.61, 32.65, -443.77); set down beside it at (145.36, 32.65, -443.77)
ValleyWorld arrival: a plant stands at (144.51, 32.64, -443.70); set down beside it at (145.26, 32.65, -443.70)
ValleyWorld arrival: a plant stands at (144.42, 32.63, -443.63); set down beside it at (145.17, 32.64, -443.63)
ValleyWorld arrival: a plant stands at (144.32, 32.62, -443.56); set down beside it at (145.07, 32.63, -443.56)
ValleyWorld arrival: a plant stands at (144.23, 32.62, -443.50); set down beside it at (144.60, 32.60, -442.85)
ValleyWorld arrival: a plant stands at (144.13, 32.61, -443.43); set down beside it at (144.51, 32.59, -442.78)
ValleyWorld arrival: a plant stands at (141.95, 32.50, -441.87); set down beside it at (142.70, 32.49, -441.87)
ValleyWorld arrival: a plant stands at (141.85, 32.50, -441.81); set down beside it at (142.60, 32.49, -441.81)
ValleyWorld arrival: a plant stands at (141.76, 32.49, -441.74); set down beside it at (142.51, 32.48, -441.74)
ValleyWorld arrival: a plant stands at (141.66, 32.48, -441.67); set down beside it at (142.41, 32.48, -441.67)
ValleyWorld arrival: a plant stands at (141.57, 32.48, -441.60); set down beside it at (142.32, 32.48, -441.60)
ValleyWorld arrival: a plant stands at (141.47, 32.47, -441.53); set down beside it at (142.22, 32.47, -441.53)
ValleyWorld arrival: a plant stands at (141.38, 32.47, -441.47); set down beside it at (142.13, 32.47, -441.47)
ValleyWorld arrival: a plant stands at (141.28, 32.46, -441.40); set down beside it at (142.03, 32.47, -441.40)
ValleyWorld arrival: a plant stands at (141.19, 32.45, -441.33); set down beside it at (141.94, 32.46, -441.33)
ValleyWorld arrival: a plant stands at (141.09, 32.45, -441.26); set down beside it at (141.84, 32.46, -441.26)
ValleyWorld arrival: a plant stands at (141.00, 32.44, -441.20); set down beside it at (141.75, 32.45, -441.20)
ValleyWorld arrival: a plant stands at (140.90, 32.43, -441.13); set down beside it at (142.40, 32.49, -441.13)
ValleyWorld arrival: a plant stands at (140.81, 32.43, -441.06); set down beside it at (142.31, 32.49, -441.06)
ValleyWorld arrival: a plant stands at (140.71, 32.42, -440.99); set down beside it at (142.21, 32.48, -440.99)
ValleyWorld arrival: a plant stands at (140.62, 32.41, -440.93); set down beside it at (142.12, 32.48, -440.93)
ValleyWorld arrival: a plant stands at (140.52, 32.41, -440.86); set down beside it at (142.02, 32.48, -440.86)
ValleyWorld arrival: a plant stands at (140.43, 32.40, -440.79); set down beside it at (140.05, 32.33, -440.14)
ValleyWorld arrival: a plant stands at (140.33, 32.39, -440.72); set down beside it at (140.33, 32.35, -439.97)
ValleyWorld arrival: a plant stands at (140.24, 32.39, -440.66); set down beside it at (140.24, 32.35, -439.91)
ValleyWorld arrival: a plant stands at (140.14, 32.38, -440.59); set down beside it at (140.52, 32.37, -439.94)
ValleyWorld arrival: a plant stands at (140.05, 32.37, -440.52); set down beside it at (140.42, 32.36, -439.87)
ValleyWorld arrival: a plant stands at (139.95, 32.37, -440.45); set down beside it at (140.33, 32.36, -439.80)
ValleyWorld arrival: a plant stands at (139.86, 32.36, -440.39); set down beside it at (140.23, 32.35, -439.74)
REACH at the mouth ["[@interact] Go down into The Hallowed Fane of Draorwick\nA fair match for you.\nChalk signs daubed over the lintel.\nA sunken temple; a delve, three levels down: an hour and more", "Pellarias, south by the road: they\'ve barred their granary, and nobody says why."]
FIRST_LOOKS { "kinds": 17, "doll_frames": 0, "make_ms": 125, "ms": 125 }
REACH below [true, "[@interact] Climb back up", (8184.656, 2.499951, 4637.531)]
ValleyWorld arrival: @CharacterBody3D@12286 held at (62.00, 27.80, -385.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12286 set down at (62.00, 27.80, -385.00) after 1.8 s
REACH back above [true, "1 m from the mouth", "Pellarias, south by the road: they\'ve barred their granary, and nobody says why."]
ValleyWorld arrival: a plant stands at (74.60, 28.70, -392.80); set down beside it at (75.25, 28.72, -392.43)
ValleyWorld arrival: a plant stands at (74.70, 28.71, -392.86); set down beside it at (75.45, 28.72, -392.86)
ValleyWorld arrival: a plant stands at (74.79, 28.71, -392.92); set down beside it at (75.54, 28.73, -392.92)
ValleyWorld arrival: a plant stands at (74.89, 28.72, -392.98); set down beside it at (75.64, 28.74, -392.98)
ValleyWorld arrival: a plant stands at (74.99, 28.73, -393.05); set down beside it at (75.74, 28.75, -393.05)
ValleyWorld arrival: a plant stands at (75.09, 28.73, -393.11); set down beside it at (75.84, 28.75, -393.11)
ValleyWorld arrival: a plant stands at (75.19, 28.74, -393.17); set down beside it at (75.94, 28.76, -393.17)
ValleyWorld arrival: a plant stands at (75.29, 28.75, -393.23); set down beside it at (76.04, 28.77, -393.23)
ValleyWorld arrival: a plant stands at (75.39, 28.75, -393.29); set down beside it at (76.14, 28.77, -393.29)
ValleyWorld arrival: a plant stands at (101.77, 30.67, -409.63); set down beside it at (102.42, 30.68, -409.25)
ValleyWorld arrival: a plant stands at (101.87, 30.68, -409.69); set down beside it at (102.52, 30.69, -409.32)
ValleyWorld arrival: a plant stands at (101.97, 30.69, -409.75); set down beside it at (102.62, 30.70, -409.38)
ValleyWorld arrival: a plant stands at (102.07, 30.70, -409.81); set down beside it at (102.82, 30.71, -409.81)
ValleyWorld arrival: a plant stands at (102.17, 30.70, -409.87); set down beside it at (102.92, 30.72, -409.87)
ValleyWorld arrival: a plant stands at (102.27, 30.71, -409.94); set down beside it at (103.02, 30.72, -409.94)
ValleyWorld arrival: a plant stands at (102.37, 30.72, -410.00); set down beside it at (103.12, 30.73, -410.00)
ValleyWorld arrival: a plant stands at (102.47, 30.72, -410.06); set down beside it at (103.22, 30.74, -410.06)
ValleyWorld arrival: a plant stands at (102.57, 30.73, -410.12); set down beside it at (103.32, 30.75, -410.12)
ValleyWorld arrival: a plant stands at (102.66, 30.74, -410.18); set down beside it at (103.41, 30.75, -410.18)
ValleyWorld arrival: a plant stands at (102.76, 30.75, -410.24); set down beside it at (103.51, 30.76, -410.24)
ValleyWorld arrival: a plant stands at (140.15, 32.53, -433.40); set down beside it at (140.53, 32.51, -432.75)
ValleyWorld arrival: a plant stands at (140.25, 32.54, -433.46); set down beside it at (140.63, 32.52, -432.81)
ValleyWorld arrival: a plant stands at (140.35, 32.54, -433.52); set down beside it at (140.35, 32.50, -432.77)
ValleyWorld arrival: a plant stands at (140.45, 32.55, -433.58); set down beside it at (140.45, 32.51, -432.83)
ValleyWorld arrival: a plant stands at (140.55, 32.56, -433.64); set down beside it at (140.18, 32.48, -432.99)
ValleyWorld arrival: a plant stands at (140.65, 32.56, -433.71); set down beside it at (140.00, 32.47, -433.33)
ValleyWorld arrival: a plant stands at (140.75, 32.57, -433.77); set down beside it at (141.50, 32.58, -433.77)
ValleyWorld arrival: a plant stands at (140.85, 32.58, -433.83); set down beside it at (141.60, 32.58, -433.83)
ValleyWorld arrival: a plant stands at (140.95, 32.58, -433.89); set down beside it at (141.70, 32.59, -433.89)
ValleyWorld arrival: a plant stands at (141.05, 32.59, -433.95); set down beside it at (141.80, 32.59, -433.95)
ValleyWorld arrival: a plant stands at (141.15, 32.60, -434.01); set down beside it at (141.90, 32.60, -434.01)
ValleyWorld arrival: a plant stands at (150.37, 33.09, -439.72); set down beside it at (151.12, 33.08, -439.72)
ValleyWorld arrival: a plant stands at (150.47, 33.09, -439.79); set down beside it at (151.22, 33.08, -439.79)
ValleyWorld arrival: a plant stands at (150.57, 33.09, -439.85); set down beside it at (151.32, 33.08, -439.85)
ValleyWorld arrival: a plant stands at (150.67, 33.10, -439.91); set down beside it at (151.42, 33.09, -439.91)
ValleyWorld arrival: a plant stands at (150.77, 33.10, -439.97); set down beside it at (151.52, 33.09, -439.97)
ValleyWorld arrival: a plant stands at (150.87, 33.11, -440.03); set down beside it at (151.62, 33.10, -440.03)
ValleyWorld arrival: a plant stands at (150.97, 33.11, -440.09); set down beside it at (151.72, 33.10, -440.09)
ValleyWorld arrival: a plant stands at (159.00, 33.53, -445.07); set down beside it at (159.75, 33.54, -445.07)
ValleyWorld arrival: a plant stands at (159.10, 33.53, -445.13); set down beside it at (159.85, 33.54, -445.13)
ValleyWorld arrival: a plant stands at (159.20, 33.54, -445.19); set down beside it at (159.95, 33.55, -445.19)
ValleyWorld arrival: a plant stands at (165.25, 33.92, -448.94); set down beside it at (166.00, 33.94, -448.94)
ValleyWorld arrival: a plant stands at (165.35, 33.93, -449.00); set down beside it at (166.10, 33.95, -449.00)
ValleyWorld arrival: a plant stands at (165.45, 33.93, -449.06); set down beside it at (166.20, 33.96, -449.06)
ValleyWorld arrival: a plant stands at (165.55, 33.94, -449.12); set down beside it at (166.30, 33.97, -449.12)
ValleyWorld arrival: a plant stands at (165.64, 33.95, -449.18); set down beside it at (166.39, 33.98, -449.18)
ValleyWorld arrival: a plant stands at (165.74, 33.96, -449.24); set down beside it at (166.49, 33.99, -449.24)
ValleyWorld arrival: a plant stands at (165.84, 33.97, -449.31); set down beside it at (166.59, 34.01, -449.31)
ValleyWorld arrival: a plant stands at (165.94, 33.98, -449.37); set down beside it at (166.69, 34.02, -449.37)
ValleyWorld arrival: a plant stands at (166.04, 33.99, -449.43); set down beside it at (166.79, 34.03, -449.43)
REACH at the end ["Draorwick: Kit stands beside a saw that isn\'t going. Go and ask.", "14.2 h", "waiting"]
FOUND [["the page", ["Belorgard"]], "Belorgard"]
FOUND [["the page", ["Sunken Flagon"]], "The Sunken Flagon"]
FOUND [["the page", ["Marta"]], "The inn on the square. Marta keeps the fire, the beds and the news."]
FOUND [["the page", ["Belorgard"]], "A newcomer to Belorgard"]
FOUND [["the page", ["Belorgard"]], "Step into the life of someone in Belorgard: their household, standing and history become yours."]
FOUND [["the page", ["Belorgard"]], "Beginning in Belorgard as a newcomer"]
FOUND [["the page, chosen", ["Belorgard"]], "Only in Belorgard can you step into the life of someone who already lives there."]
FOUND [["town_hall act:read_notices", ["Belorgard"]], "Between a lost goat and a new tax on chimneys, a notice that catches your eye. They say the dead walk at the windmill every night. Half a mile south along the east highroad, by Belorgard.\n\n\"Moot\'s at noon. Hundred-court after. Bring your tithing-man.\""]
FOUND [["page open_map", ["Belorgard"]], "Draorwick. 610 paces north-east of Belorgard."]
FOUND [["page open_inventory", ["Belorgard"]], "Made by Torsten Hammer-Born of Belorgard, year 98"]
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

probe_reach -- --seed=4242 --place=town @ c8fdc7b2, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
PAGE step [4, true, ["hub Belorgard (Village)", "hamlet_1 Ulenmar (Town)", "hamlet_2 Galufell (Town)", "hamlet_3 Yrilstead (Hamlet)"]]
HOME-WORD at the page: ["Belorgard"] in "Belorgard"
HOME-WORD at the page: ["Sunken Flagon"] in "The Sunken Flagon"
HOME-WORD at the page: ["Marta"] in "The inn on the square. Marta keeps the fire, the beds and the news."
HOME-WORD at the page: ["Belorgard"] in "A newcomer to Belorgard"
HOME-WORD at the page: ["Belorgard"] in "Step into the life of someone in Belorgard: their household, standing and history become yours."
HOME-WORD at the page: ["Maud"] in "Maud of Rosiaric"
HOME-WORD at the page: ["Belorgard"] in "Beginning in Belorgard as a newcomer"
PAGE offers ["Place_hub", "Place_hamlet_1", "Place_hamlet_2", "Place_hamlet_3"]
PAGE button ["hamlet_1", true]
PAGE chosen hamlet_1
HOME-WORD at the page, chosen: ["Belorgard"] in "Only in Belorgard can you step into the life of someone who already lives there."
region settlement hamlet_1 "Ulenmar" at (-600, -80): grain, green round green, 77 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "Galufell" at (-400, -540): timber, street round timber_yard, 67 buildings, hearthfolk, pine_upland
region settlement hamlet_3 "Yrilstead" at (60, -680): fish, strand round well_square, 13 buildings, hearthfolk, lakeland
ValleyWorld arrival: Actor1001 held at (-647.00, 33.80, -37.50) until the ground there is live
journey start.place hamlet_1 -> (-647.0, 33.8, -37.5), player at (-647.0, 33.8, -37.5)
ValleyWorld arrival: Actor1001 set down at (-647.00, 33.80, -37.50) after 5.1 s
ARRIVAL ["chosen", "Ulenmar", "town", "he stands 63 m from its middle, 648 m from Belorgard\'s"]
  SCREEN Steel arming sword
  SCREEN Ulenmar has work for willing hands, at Radwin's Physic: Gather simples for the apothecary.
  SCREEN Talk to Hawise Fenn, track reader bound for Galufell
FIRST LINE ["waiting", "", "goal", "Ulenmar has work for willing hands, at Radwin\'s Physic: Gather simples for the apothecary.", "hour 15.3"]
ValleyWorld arrival: Actor1001 held at (-633.09, 33.60, -50.08) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-633.09, 33.60, -50.08) after 28.2 s
PEOPLE [true, 257]
HUD in the middle ["Ulenmar has work for willing hands, at Radwin\'s Physic: Gather simples for the apothecary.", "[@interact] Talk to Wat Applewell"]
REACH shop ["general_shop", "Katla\'s Sundries", "15.9 h", "prompt", "[@interact] Katla\'s Sundries (shut: it is the day of rest)", "card", ["talk", "act:haggle", "act:gossip", "act:odd_job", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Katla of Noriford keeps it. Katla\'s Sundries opens again tomorrow at 07:00."]
REACH shop ["inn", "The Weary Boot", "16.0 h", "prompt", "[@interact] Take a room at The Weary Boot", "card", ["beds", "buy", "sell", "act:hearth_tales", "act:haunted_chamber", "act:wash_pots", "act:lift_purse", "about:town", "school:ask", "service:bed", "leave"], "\"Come in out of the weather, love. Supper\'s on, the beds are aired, and there\'s singing later whether you like it or not.\""]
  wares ["buy:hot_supper", "buy:mulled_cup", "buy:hot_bath", "buy:stall_night", "buy:road_bundle", "buy:spiced_wine", "buy:harvest_supper", "back"]
REACH shop ["smith", "Pru\'s Forge", "16.1 h", "prompt", "[@interact] Pru\'s Forge (shut: it is the day of rest)", "card", ["act:strike_for_smith", "act:horseshoe_toss", "act:temper_test", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Pru Thatcher keeps it. Pru\'s Forge opens again tomorrow at 06:00."]
REACH shop ["apothecary", "Radwin\'s Physic", "16.2 h", "prompt", "[@interact] Consult Radwin\'s Physic", "card", ["talk", "buy", "sell", "act:diagnosis", "act:guess_the_jar", "act:gather_for_keeper", "act:palm_vial", "about:town", "service:bench", "leave"], "\"Feverfew for the head, chamomile for the nerves, and a sit-down for the both of us.\""]
  wares ["buy:willow_tonic", "buy:broth_tincture", "buy:yarrow_poultice", "buy:silverleaf", "buy:sleep_draught", "buy:theriac", "buy:silk_bandage", "buy:chamomile_twist", "back"]
REACH shop ["guard_tower", "The Long Watch", "16.2 h", "prompt", "[@interact] Climb The Long Watch", "card", ["talk", "buy", "sell", "act:night_watch", "act:climb_view", "act:spot_contest", "act:pride_shot_push", "act:pinch_horn", "about:town", "own:buy:s216172782113783814:guard_tower", "own:lease:s216172782113783814:guard_tower", "service:watch", "leave"], "\"Hue and cry starts here. One blow on the horn and the hundred comes running.\""]
  wares ["buy:brazier_coals", "buy:watchmans_tea", "buy:signal_horn", "buy:spyglass_hire", "buy:old_spyglass", "back"]
REACH shop ["gaol", "The Stone Jug", "16.2 h", "prompt", "[@interact] Visit The Stone Jug", "card", ["talk", "beds", "buy", "sell", "act:prisoner_secret", "act:pay_bail", "act:night_shift", "act:break_out", "about:town", "leave"], "\"Mind the stocks on your way in. Mind the stocks on your way out.\""]
  wares ["buy:prison_gruel", "buy:confiscated_knife", "buy:manacles", "buy:visitors_wine", "back"]
REACH shop ["courthouse", "The Ulenmar Court of Pie-Powder", "16.3 h", "prompt", "[@interact] The Ulenmar Court of Pie-Powder (shut: it is the day of rest)", "card", ["act:bet_verdict", "act:juror", "act:plead_case", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Aldric Branwicks keeps it. The Ulenmar Court of Pie-Powder opens again tomorrow at 09:00."]
REACH shop ["temple", "The House of the Hearth-Mother", "16.4 h", "prompt", "[@interact] Enter The House of the Hearth-Mother", "card", ["buy", "sell", "act:pray", "act:cast_lots", "act:ring_bell", "act:vigil", "act:alms", "act:rob_box", "about:town", "school:ask", "leave"], "\"The Hearth Mother keeps the fire lit. Leave a little bread for her, and take a little for yourself.\""]
  wares ["buy:votive_candle", "buy:prayer_token", "buy:holy_water", "buy:willow_tonic", "buy:dole_loaf", "buy:silver_icon", "buy:relic_touch", "buy:corn_dolly", "back"]
REACH shop ["stable", "Adett\'s Livery", "16.6 h", "prompt", "[@interact] Visit Adett\'s Livery", "card", ["talk", "buy", "sell", "act:race_bet", "act:ride_the_unbroken", "act:muck_out", "act:steal_tack", "about:town", "own:buy:s216172782113783814:stable", "own:lease:s216172782113783814:stable", "school:ask", "saved_for:see:saddle", "leave"], "Astride a rail sits a saddle, plain as a bench, and polished by somebody who loves it.\n\n\"Lovely old thing, isn\'t she? Carrots are a copper, and she\'ll love you for it.\""]
  wares ["buy:oat_feed", "buy:groom_full", "buy:stall_night", "buy:new_shoes", "buy:saddle_oil", "buy:barding_polish", "buy:carrot_bunch", "back"]
REACH shop ["bank", "The House of Godric", "16.7 h", "prompt", "[@interact] The House of Godric (shut: it is the day of rest)", "card", ["act:count_takings", "act:venture", "act:debtors_board", "act:crack_vault", "about:town", "school:ask", "leave"], "The door is barred: it is the day of rest, and Godric Watwaldson keeps it. The House of Godric opens again tomorrow at 09:00."]
REACH shop ["bathhouse", "The Copper Tub", "16.8 h", "prompt", "[@interact] The Copper Tub (shut: opens at 06:00)", "card", ["act:steam_room", "act:cold_plunge", "act:wrestle", "act:full_round", "act:skip_warm", "act:stoke", "act:break_in", "about:town", "own:buy:s216172782113783814:bathhouse", "own:lease:s216172782113783814:bathhouse", "school:ask", "leave"], "The door is barred. The Copper Tub opens at 06:00."]
REACH shop ["town_hall", "The Ulenmar Moot Hall", "16.9 h", "prompt", "[@interact] The Ulenmar Moot Hall (shut: it is the day of rest)", "card", ["act:petition", "act:pay_taxes", "act:read_notices", "act:council_lottery", "act:break_in", "about:town", "own:found:s216172782113783814", "school:ask", "leave"], "The door is barred: it is the day of rest, and Hob Tedricson keeps it. The Ulenmar Moot Hall opens again tomorrow at 09:00."]
REACH shop ["tailor", "The Turned Coat", "17.0 h", "prompt", "[@interact] The Turned Coat (shut: it is the day of rest)", "card", ["act:dress_for_the_hall", "act:needle_race", "act:pattern_book", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Dot Butterfield keeps it. The Turned Coat opens again tomorrow at 08:00."]
REACH shop ["pawnbroker", "The Last Resort", "17.2 h", "prompt", "[@interact] The Last Resort (shut: it is the day of rest)", "card", ["act:mystery_box", "act:ticket_raffle", "act:spot_the_fake", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Aldric of Asharfell keeps it. The Last Resort opens again tomorrow at 09:00."]
REACH shop ["cookshop", "Eaden\'s Pot", "17.4 h", "prompt", "[@interact] Eat at Eaden\'s Pot", "card", ["talk", "buy", "sell", "act:pie_eating", "act:mystery_stew", "act:turn_the_spit", "act:snatch_pie", "about:town", "service:kitchen", "leave"], "\"Bacon\'s on. Bubble and squeak, a big plate, and gravy if you ask nicely.\""]
  wares ["buy:pottage", "buy:sausage_stick", "buy:pie_porter", "buy:roast_plate", "buy:pigeon_pie", "buy:bubble_squeak", "back"]
REACH shop ["warehouse", "Beten\'s Warehouse", "17.6 h", "prompt", "[@interact] Beten\'s Warehouse (shut: it is the day of rest)", "card", ["act:day_labour", "act:rent_corner", "act:crate_auction", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Beten Thatcher keeps it. Beten\'s Warehouse opens again tomorrow at 06:00."]
REACH shop ["tavern", "The Drowned Rat", "17.7 h", "prompt", "[@interact] Drink at The Drowned Rat", "card", ["talk", "buy", "sell", "act:knucklebones", "act:arm_wrestle", "act:sing_for_supper", "act:skim_till", "about:town", "school:ask", "service:table", "service:barrel", "leave"], "\"Cider\'s from the orchard and the pickle\'s my mum\'s. The fiddler starts after his third.\""]
  wares ["buy:brown_ale", "buy:strong_ale", "buy:meat_pie", "buy:small_beer", "buy:fine_wine", "buy:game_pie", "buy:rough_cider", "buy:ploughmans", "back"]
REACH shop ["bakery", "The Golden Crust", "17.7 h", "prompt", "[@interact] The Golden Crust (shut: opens at 04:00)", "card", ["act:coin_in_cake", "act:dawn_shift", "act:baking_contest", "act:break_in", "about:town", "leave"], "The door is barred. The Golden Crust opens at 04:00."]
REACH shop ["slum_lodging", "The Penny Roost", "17.9 h", "prompt", "[@interact] Lodge at The Penny Roost", "card", ["talk", "beds", "buy", "sell", "act:cheap_bed", "act:knucklebones", "act:gutter_talk", "act:day_labour", "act:rifle_sleeper", "about:town", "leave"], "\"Keep your boots on. Keep your purse inside your shirt. Sleep well.\""]
  wares ["buy:pottage", "buy:small_beer", "buy:rag_blanket", "buy:hot_brick", "buy:gin_tot", "back"]
REACH shop ["guildhall", "The Hall of the Seven Trades", "18.1 h", "prompt", "[@interact] The Hall of the Seven Trades (shut: it is the day of rest)", "card", ["act:join", "act:dues", "act:feast", "act:apprentice_task", "act:masterpiece", "act:outside_trade", "act:break_in", "about:town", "leave"], "This is the hall of the bakers and brewers. Their shops here: The Golden Crust, The Malt Shovel, The Long Sail and Mara\'s Mill.\n\nThe door is barred: it is the day of rest, and Mabbilda Thornbank keeps"]
REACH shop ["hospital", "The Hospice of the Open Hand", "18.2 h", "prompt", "[@interact] Visit The Hospice of the Open Hand", "card", ["talk", "beds", "buy", "sell", "act:dress_wounds", "act:physician", "act:ward_work", "act:assist_surgery", "act:theriac", "act:nostrum", "act:fumigate", "act:lift_draught", "about:town", "leave"], "\"Wipe your feet. If you\'re bleeding, sit there; if you\'re dying, lie there.\""]
  wares ["buy:willow_tonic", "buy:yarrow_poultice", "buy:silverleaf_draught", "buy:linen_bandage", "buy:vinegar_sponge", "buy:purge", "back"]
REACH shop ["market_hall", "The Staple Hall", "18.4 h", "prompt", "[@interact] The Staple Hall (shut: it is the day of rest)", "card", ["act:noon_auction", "act:weigh_contest", "act:porter_work", "act:bid_rival", "act:sealed_bid", "act:grain_forward", "act:break_in", "about:town", "leave"], "The door is barred: it is the day of rest, and Lamkin Hayward keeps it. The Staple Hall opens again tomorrow at 06:00."]
REACH shop ["churchyard", "The Long Rest", "18.5 h", "prompt", "[@interact] Go in at the gate of The Long Rest", "card", ["talk", "buy", "act:tend_stones", "act:night_wager", "act:sextons_tale", "act:rob_grave", "about:town", "leave"], "\"You\'re early,\" says the sexton, and laughs until it is a cough."]
  wares ["buy:grave_candle", "buy:yew_sprig", "buy:ash_bread", "buy:wax_taper", "back"]
REACH shop ["brewery", "The Malt Shovel", "18.6 h", "prompt", "[@interact] Visit The Malt Shovel", "card", ["talk", "buy", "sell", "act:tasting_flight", "act:barrel_roll", "act:turn_the_mash", "act:brew_cask", "act:lay_down", "act:feast_pour", "act:roll_away_cask", "about:town", "hamlet:settlement_hamlet_1_p44", "leave"], "\"Every barrel marked with my sign. If it\'s sour, I\'ll know who did it.\""]
  wares ["buy:ale_jug", "buy:stout_firkin", "buy:small_beer_cask", "buy:brewers_yeast", "buy:malt_sack", "buy:seasoned_ale", "buy:barley_wine", "back"]
REACH shop ["alchemist", "The Philosopher\'s Alembic", "18.9 h", "prompt", "[@interact] Enter The Philosopher\'s Alembic", "card", ["talk", "buy", "sell", "act:rent_bench", "act:test_elixir", "act:transmutation", "act:pocket_vial", "about:town", "own:buy:s216172782113783814:alchemist", "own:lease:s216172782113783814:alchemist", "leave"], "\"Close the door — draughts ruin the calcination.\""]
  wares ["buy:vigour_elixir", "buy:red_tincture", "buy:cats_eye", "buy:universal_purge", "buy:quicksilver", "buy:golden_draught", "buy:phoenix_ash", "back"]
REACH shop ["library", "The House of Quills", "18.9 h", "prompt", "[@interact] Read at The House of Quills", "card", ["talk", "buy", "sell", "act:study_history", "act:stacks", "act:copy_work", "act:debate", "act:print_run", "act:bind_manuscript", "act:underground_press", "act:slip_book", "about:town", "leave"], "\"Looking for something particular, or just looking?\""]
  wares ["buy:almanac", "buy:paper_ink", "buy:copied_map", "buy:reading_hour", "buy:broadside", "buy:herbal", "buy:illuminated_hours", "back"]
REACH shop ["barracks", "Harwin\'s Barracks", "18.9 h", "prompt", "[@interact] Enter Harwin\'s Barracks", "card", ["talk", "buy", "sell", "act:drill", "act:arm_wrestle", "act:sparring", "act:lift_from_stores", "about:town", "school:ask", "leave"], "\"Halt. State your business. Quartermaster\'s to the left, drill yard straight on.\""]
  wares ["buy:mess_stew", "buy:surplus_spear", "buy:padded_jack", "buy:whetstone", "buy:iron_rations", "buy:mail_shirt", "buy:officers_brandy", "back"]
REACH shop ["mill", "The Long Sail", "19.1 h", "prompt", "[@interact] The Long Sail (shut: opens at 06:00)", "card", ["act:weigh_miller", "act:dress_stone", "act:sack_race", "act:break_in", "about:town", "own:buy:s216172782113783814:mill", "own:lease:s216172782113783814:mill", "leave"], "The door is barred. The Long Sail opens at 06:00."]
REACH talk ["settlement_hamlet_1_p1", "commoner", ["We don\'t bite. Well, the geese do.", "We\'re known for a wall that held. We could take it out. Then it\'d be a hole. Now it\'s a wall that held."], ["hamlet:ask:hamlet_1=Ask about the barred granary", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "farewell=Farewell."]]
REACH talk ["settlement_hamlet_1_p31", "priest", ["They count themselves at night in that house near Ulenmar. My brother heard them get to the end and start again, slower, as if they had missed somebody.", "Stand under something, for pity\'s sake. The Copper Tub has a deep doorway."], ["hamlet:ask:hamlet_1=Ask about the barred granary", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "school:ask=I hear you know something worth learning.", "farewell=Farewell."]]
REACH talk ["settlement_hamlet_1_p37", "scholar", ["Can you read? Good. What does that say, there, in the corner?", "In my father\'s day there was no bread to be had. I still put a crust in my pocket."], ["hamlet:ask:hamlet_1=Ask about the barred granary", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "topic:prices=How\'s trade?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "farewell=Farewell."]]
REACH talk ["settlement_hamlet_1_p42", "noble", ["You may come closer. Not so close.", "Go round by the wayside shrine if you\'re heading north-east. It\'s longer, but you\'ll have seen it."], ["hamlet:ask:hamlet_1=Ask about the barred granary", "topic:rumours=Heard any rumours?", "topic:people=Tell me about someone.", "topic:self=Tell me about yourself.", "topic:smalltalk=Small talk.", "weather:ask=What will the weather do?", "attitude:charm=(Charm)", "attitude:bribe=(Bribe)", "attitude:threaten=(Threaten)", "farewell=Farewell."]]
REACH bed card ["[@interact] Take a room at The Weary Boot", ["talk", "evening:sit", "beds", "buy", "sell", "act:hearth_tales", "act:haunted_chamber", "act:wash_pots", "act:lift_purse", "about:town", "school:ask", "service:bed", "leave"], "19.4 h"]
  beds ["buy:private_room", "buy:groom_loft", "buy:feather_suite", "back"]
REACH slept ["697 minutes", "7.0 h", (-588.4439, 33.50019, -109.2801)]
HOME-WORD at after the night: ["Belorgard"] in "The meat & fish caravan from Ulenmar to Belorgard is held up near Belorgard by mud on the road: 1 day late."
FIRST LINE next morning ["waiting", "", "Ulenmar: Eadisse keeps looking from the barred granary to you, and back. Go and ask."]
region settlement hamlet_1 "Ulenmar" at (-600, -80): grain, green round green, 77 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "Galufell" at (-400, -540): timber, street round timber_yard, 67 buildings, hearthfolk, pine_upland
region settlement hamlet_3 "Yrilstead" at (60, -680): fish, strand round well_square, 13 buildings, hearthfolk, lakeland
ValleyWorld arrival: @CharacterBody3D@12655 held at (-588.44, 33.55, -109.28) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12655 set down at (-588.44, 33.55, -109.28) after 8.8 s
REACH save and load [true, true, "0.0 m off"]
REACH waited 12.0 h
REACH at ["inn", "buy", true, "card", ["buy:hot_supper", "buy:mulled_cup", "buy:hot_bath", "buy:stall_night", "buy:road_bundle", "buy:spiced_wine", "buy:harvest_supper", "back"], ""]
REACH at ["inn", "buy:hot_supper", true, "card", ["buy:hot_supper", "buy:mulled_cup", "buy:hot_bath", "buy:stall_night", "buy:road_bundle", "buy:spiced_wine", "buy:harvest_supper", "back"], "You buy a hot supper of stew, bread and gravy for 11 coppers."]
REACH meal ["purse", 121, 110]
REACH at ["inn", "about:town", true, "card", ["board:find", "board:trade", "back"], "Ulenmar is known for a wall that held, and for its alchemist\'s smoke.\n\nUlenmar lacks little. But good timber? That has to come from elsewhere, and you pay for the road.\n\nNever ask in Galufell what the bench was about. I missed a whole harvest that way.\n\nI won\'t say a good word for Yrilstead, but I\'d"]
ValleyWorld arrival: @CharacterBody3D@12655 held at (-633.60, 33.60, -78.41) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12655 set down at (-633.60, 33.60, -78.41) after 0.4 s
REACH lesson ["temple", ["ask", "leave"], true]
REACH at ["apothecary", "no \'service:healer\' on the card", ["talk", "buy", "sell", "act:diagnosis", "act:guess_the_jar", "act:gather_for_keeper", "act:palm_vial", "about:town", "service:bench", "leave"]]
REACH at ["town_hall", "act:read_notices", true, "card", ["buy", "sell", "act:petition", "act:pay_taxes", "act:read_notices", "act:council_lottery", "act:forge_licence", "about:town", "own:found:s216172782113783814", "school:ask", "service:hall", "leave"], "Between a lost goat and a new tax on chimneys, a notice that catches your eye. They say outlaws hold the bandit camp. Half a mile south-east along the watchtower road, by Bramaewyn.\n\n\"Moot\'s at noon. Hundred-court after. Bring your tithing-man.\""]
HOME-WORD at town_hall act:read_notices: ["Belorgard"] in "Between a lost goat and a new tax on chimneys, a notice that catches your eye. They say outlaws hold the bandit camp. Half a mile south-east along the watchtower road, by Belorgard. /  / "Moot's at noon. Hundred-court after."
REACH at ["guard_tower", "service:watch", true, "card", ["talk", "buy", "sell", "act:night_watch", "act:climb_view", "act:spot_contest", "act:pride_shot_push", "act:pinch_horn", "about:town", "own:buy:s216172782113783814:guard_tower", "own:lease:s216172782113783814:guard_tower", "service:watch", "leave"], "Bess Honeysett looks through the roll and shuts it. \"Nothing here in your name.\"\n\n\"Hue and cry starts here. One blow on the horn and the hundred comes running.\""]
REACH page [&"open_map", 36, "Local Survey | Close | Q / E  Pages | Chronicle Book | Worldline | Realm Ledger | World Codex | Journal | Inventory | Map | Market | Crafting | Chronicle | Realm > | Chart | Near | Whole country | Hide notes | Last quarter moon, an overcast sky. | You | Not yet seen | Drag to move, wheel for closer. [H] back to you. | Where you stand | Ulenmar. 520 paces south-west of Galufell. | You can see for 190 paces from here. | Nothing new | You have seen 5% of the country. 1 place by hearsay only. | Mark this spot | A quiet town. | Temperate Meadow · Hearthfolk · 6,564 souls | Word from the road | The roads are quiet; no word from this place. | Travel here | The roads are deep in mud: 5.0 hours, where 4.5 would do in dry weather. | Set my pin | Charted places"]
REACH page [&"open_journal", 12, "Things Owed · 0 open, 1 settled | Active (1) | Settled (1) | Rumours & Notices (25) | Places (0) | HINTS | Full | Light | None | Active situations | You are Osric Thatcher, and you come up the road to Ulenmar with the afternoon half gone. Nobody here has heard of you, and nobody is waiting. | The inn lets its beds from dusk. Ask at any door that stands open: somebody will have work, or know who does."]
HOME-WORD at page open_inventory: ["Belorgard"] in "Made by Ysolde Marl of Belorgard, year 91"
REACH page [&"open_inventory", 29, "Satchel and Belt | 110 coppers, carrying 16.0 of 40 kg | All | Weapons | Armour | Provisions | Belongings | Load 16.0 / 40 kg | Turns cuts 28%, points 23%, blows 25% | In the pack | Quick bar | One-handed weapon, fine work | Damage | 24 | Reach | 0.9 m | Blows a minute | 103 | Bites armour | 10% | Turns a blow | 75% | Weight | 1.1 kg | Made by Ysolde Marl of Belorgard, year 91 | Charcoal forge, water-quenched, straw-tempered, 2 folds | Put away | Off quick bar | Lay down"]
REACH page [&"open_character", 68, "1 perk earned | Character | Companions | Council | Crime | < Journey | Overview | Growth | Skills | Factions | Honours | To spend: 0 attribute, 0 focus | Might   3 of 10 | Blades   25 of 115 | Heavy Weapons   0 of 85 | Polearms   0 of 85 | Finesse   2 of 10 | Short Blades   0 of 65 | Bows and Throwing   0 of 65 | Riding   10 of 95 | Grit   3 of 10 | Brawling   5 of 85 | Athletics   20 of 115 | Smithing   5 of 85 | Wits   2 of 10 | Roguery   0 of 65 | Scouting   5 of 65 | Tactics   0 of 65 | Engineering   0 of 65 | Presence   2 of 10 | Charm   0 of 65 | Leadership   0 of 65 | Trade   0 of 65 | Lore   2 of 10 | Medicine   0 of 65 | Stewardship   5 of 65 | Elements   0 of 65 | Mysteries   0 of 65 | You grew up on a farm at the end of a lane, and drove cattle on the old roads when you were young. | You sold your sword to whoever paid, and learned to fight with sword and shield. | You came here to keep a vow you made at a graveside. | Few people in Ulenmar know you yet. | To the Empire of Ulilmund you are an outsider. | How you are | You are whole. | Health: 100 of 100 | Stamina: 100 of 100 | What you are good at | Blades: you know the work (level 25) | Athletics: you have made a start "]
REACH horse ["a stable", "Adett\'s Livery", "horses within 60 m of it", 0, "owned", false]
REACH law before [0, "the Empire of Ulilmund"]
REACH at ["smith", "act:pinch_tools", true, "card", ["talk", "about:town", "leave"], "Pru Thatcher catches you at it! A hand like a vice and a face like the forge. \"Put. It. Back.\"\n\nTake what you\'re buying and nothing else. I\'m counting.\n\nPru Thatcher will not serve you after what you did."]
REACH law after [22, "Ulenmar: Eadisse keeps looking from the barred granary to you, and back. Go and ask."]
REACH dungeons ["Sacrificial Altar 261 m", "Crypt 265 m", "Cave Mouth 292 m", "Haunted Manor 483 m"]
ValleyWorld arrival: a plant stands at (-509.63, 33.13, -41.79); set down beside it at (-508.88, 33.00, -41.79)
ValleyWorld arrival: a plant stands at (-509.52, 33.12, -41.76); set down beside it at (-508.77, 32.99, -41.76)
ValleyWorld arrival: a plant stands at (-372.68, 18.20, -1.50); set down beside it at (-372.31, 18.06, -0.85)
ValleyWorld arrival: a plant stands at (-372.57, 18.18, -1.46); set down beside it at (-372.20, 18.05, -0.82)
ValleyWorld arrival: a plant stands at (-372.46, 18.17, -1.43); set down beside it at (-372.09, 18.03, -0.78)
ValleyWorld arrival: a plant stands at (-372.35, 18.15, -1.40); set down beside it at (-371.97, 18.02, -0.75)
ValleyWorld arrival: a plant stands at (-372.24, 18.14, -1.37); set down beside it at (-371.86, 18.01, -0.72)
ValleyWorld arrival: a plant stands at (-372.13, 18.13, -1.33); set down beside it at (-371.48, 17.99, -0.96)
ValleyWorld arrival: a plant stands at (-372.01, 18.11, -1.30); set down beside it at (-371.36, 17.98, -0.93)
ValleyWorld arrival: a plant stands at (-371.90, 18.10, -1.27); set down beside it at (-371.15, 17.98, -1.27)
ValleyWorld arrival: a plant stands at (-371.79, 18.08, -1.23); set down beside it at (-371.04, 17.96, -1.23)
ValleyWorld arrival: a plant stands at (-371.68, 18.07, -1.20); set down beside it at (-370.93, 17.95, -1.20)
ValleyWorld arrival: a plant stands at (-371.57, 18.06, -1.17); set down beside it at (-370.82, 17.94, -1.17)
ValleyWorld arrival: a plant stands at (-371.45, 18.05, -1.14); set down beside it at (-370.70, 17.93, -1.14)
REACH at the mouth ["[@interact] Go down into The Shrine of Saint Ruurd\nA fair match for you.\nChalk signs daubed over the lintel.\nA cult shrine; a delve, three levels down: an hour and more", "Galufell, north by the road: there\'s iron in the trees there, and it didn\'t grow."]
FIRST_LOOKS { "kinds": 17, "doll_frames": 0, "make_ms": 197, "ms": 197 }
REACH below [true, "[@interact] Climb back up", (8184.781, 2.500977, 5646.531)]
ValleyWorld arrival: @CharacterBody3D@12655 held at (-354.00, 16.30, 4.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12655 set down at (-354.00, 16.30, 4.00) after 0.7 s
REACH back above [true, "1 m from the mouth", "Galufell, north by the road: there\'s iron in the trees there, and it didn\'t grow."]
ValleyWorld arrival: a plant stands at (-371.44, 18.09, -1.95); set down beside it at (-370.69, 17.97, -1.95)
ValleyWorld arrival: a plant stands at (-371.55, 18.11, -1.99); set down beside it at (-370.80, 17.98, -1.99)
ValleyWorld arrival: a plant stands at (-371.66, 18.12, -2.03); set down beside it at (-370.91, 17.99, -2.03)
ValleyWorld arrival: a plant stands at (-371.77, 18.13, -2.07); set down beside it at (-371.02, 18.01, -2.07)
ValleyWorld arrival: a plant stands at (-371.88, 18.15, -2.10); set down beside it at (-371.13, 18.02, -2.10)
ValleyWorld arrival: a plant stands at (-371.99, 18.16, -2.14); set down beside it at (-371.24, 18.03, -2.14)
ValleyWorld arrival: a plant stands at (-372.10, 18.17, -2.18); set down beside it at (-371.35, 18.05, -2.18)
ValleyWorld arrival: a plant stands at (-372.21, 18.19, -2.22); set down beside it at (-371.46, 18.06, -2.22)
ValleyWorld arrival: a plant stands at (-372.32, 18.20, -2.26); set down beside it at (-371.57, 18.07, -2.26)
ValleyWorld arrival: a plant stands at (-501.22, 32.35, -46.27); set down beside it at (-500.47, 32.24, -46.27)
ValleyWorld arrival: a plant stands at (-501.34, 32.36, -46.31); set down beside it at (-500.59, 32.25, -46.31)
ValleyWorld arrival: a plant stands at (-501.45, 32.36, -46.35); set down beside it at (-500.70, 32.26, -46.35)
ValleyWorld arrival: a plant stands at (-501.56, 32.37, -46.38); set down beside it at (-500.81, 32.27, -46.38)
ValleyWorld arrival: a plant stands at (-501.67, 32.38, -46.42); set down beside it at (-500.92, 32.28, -46.42)
ValleyWorld arrival: a plant stands at (-501.78, 32.39, -46.46); set down beside it at (-501.03, 32.28, -46.46)
ValleyWorld arrival: a plant stands at (-501.89, 32.40, -46.50); set down beside it at (-501.24, 32.30, -46.12)
ValleyWorld arrival: a plant stands at (-502.00, 32.41, -46.54); set down beside it at (-501.62, 32.32, -45.89)
ValleyWorld arrival: a plant stands at (-502.11, 32.42, -46.57); set down beside it at (-501.73, 32.33, -45.92)
ValleyWorld arrival: a plant stands at (-502.22, 32.43, -46.61); set down beside it at (-501.84, 32.34, -45.96)
ValleyWorld arrival: a plant stands at (-502.33, 32.44, -46.65); set down beside it at (-501.95, 32.35, -46.00)
ValleyWorld arrival: a plant stands at (-511.93, 33.24, -49.93); set down beside it at (-511.18, 33.14, -49.93)
ValleyWorld arrival: a plant stands at (-512.04, 33.25, -49.97); set down beside it at (-511.29, 33.15, -49.97)
ValleyWorld arrival: a plant stands at (-512.15, 33.26, -50.00); set down beside it at (-511.40, 33.15, -50.00)
ValleyWorld arrival: a plant stands at (-512.26, 33.26, -50.04); set down beside it at (-511.51, 33.16, -50.04)
ValleyWorld arrival: a plant stands at (-512.37, 33.27, -50.08); set down beside it at (-511.62, 33.17, -50.08)
ValleyWorld arrival: a plant stands at (-512.48, 33.28, -50.12); set down beside it at (-511.83, 33.19, -49.74)
ValleyWorld arrival: a plant stands at (-512.59, 33.28, -50.15); set down beside it at (-511.94, 33.20, -49.78)
ValleyWorld arrival: a plant stands at (-512.70, 33.29, -50.19); set down beside it at (-512.33, 33.22, -49.54)
ValleyWorld arrival: a plant stands at (-512.81, 33.30, -50.23); set down beside it at (-512.44, 33.23, -49.58)
REACH at the end ["Ulenmar: Eadisse keeps looking from the barred granary to you, and back. Go and ask.", "14.5 h", "waiting"]
FOUND [["the page", ["Belorgard"]], "Belorgard"]
FOUND [["the page", ["Sunken Flagon"]], "The Sunken Flagon"]
FOUND [["the page", ["Marta"]], "The inn on the square. Marta keeps the fire, the beds and the news."]
FOUND [["the page", ["Belorgard"]], "A newcomer to Belorgard"]
FOUND [["the page", ["Belorgard"]], "Step into the life of someone in Belorgard: their household, standing and history become yours."]
FOUND [["the page", ["Maud"]], "Maud of Rosiaric"]
FOUND [["the page", ["Belorgard"]], "Beginning in Belorgard as a newcomer"]
FOUND [["the page, chosen", ["Belorgard"]], "Only in Belorgard can you step into the life of someone who already lives there."]
FOUND [["after the night", ["Belorgard"]], "The meat & fish caravan from Ulenmar to Belorgard is held up near Belorgard by mud on the road: 1 day late."]
FOUND [["town_hall act:read_notices", ["Belorgard"]], "Between a lost goat and a new tax on chimneys, a notice that catches your eye. They say outlaws hold the bandit camp. Half a mile south-east along the watchtower road, by Belorgard.\n\n\"Moot\'s at noon. Hundred-court after. Bring your tithing-man.\""]
FOUND [["page open_inventory", ["Belorgard"]], "Made by Ysolde Marl of Belorgard, year 91"]
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_stall_window** @ c8fdc7b2 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_map_country** @ c8fdc7b2 (rc=1, 468 s)
```
CHECK FAIL CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]]
CHECK FAIL CM16: on the smallest frame 16 moved; planted: names placed by what he knows alone go about 20 times 
CHECK FAIL CM13: the town is told in words, with the quest that leads there Where you stand Belorgard. 20 paces north-west of The Smithy. Your quest A Bed for the Night 40 paces north-west of you. Find a bed for the night at the Sunken Flagon. You can see for 60 paces from here. You have seen little of the country yet. Mark this spot Belorgard A quiet town. Your quest leads here: A Bed for the Night. Temperate Meadow · Hearthfolk · 3,020 souls · you are here Word from the road The roads are quiet; no word from this place. Charted places
TEST map_country FAIL (73 checks, 3 failed)
```

**test_mouse_business** @ c8fdc7b2 (rc=1, 213 s)
```
  FAIL: MB7 farewell by a click ends the talk not there
```

**test_leaving_early (once more)** @ c8fdc7b2 (rc=1, 670 s)
```
FAIL LE3: left with the pool full: exit code 134, 3335 ms after it was told
FAIL LE3: left with the pool full: exit code 134, 3351 ms after it was told
```

**test_mouse_business (once more)** @ c8fdc7b2 (rc=1, 211 s)
```
  FAIL: MB7 farewell by a click ends the talk not there
```

**test_mouse_business (base)** @ 66d7fd86 (rc=1, 191 s)
```
  FAIL: MB7 farewell by a click ends the talk not there
```

**test_map_country (once more)** @ c8fdc7b2 (rc=1, 401 s)
```
CHECK FAIL CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]]
CHECK FAIL CM16: on the smallest frame 16 moved; planted: names placed by what he knows alone go about 20 times 
CHECK FAIL CM13: the column stands at the beginning of the chosen place, at both text sizes and written anew [[true, 0], [true, 0], [true, 461], [true, 461]]
CHECK FAIL CM13: the town is told in words, with the quest that leads there Where you stand Belorgard. 20 paces north-west of The Smithy. Your quest A Bed for the Night 40 paces north-west of you. Find a bed for the night at the Sunken Flagon. You can see for 60 paces from here. You have seen little of the country yet. Mark this spot Belorgard A quiet town. Your quest leads here: A Bed for the Night. Temperate Meadow · Hearthfolk · 3,020 souls · you are here Word from the road The roads are quiet; no word from this place. Charted places
TEST map_country FAIL (73 checks, 4 failed)
```

**test_map_country (base)** @ 66d7fd86 (rc=1, 381 s)
```
CHECK FAIL CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]]
CHECK FAIL CM16: on the smallest frame 16 moved; planted: names placed by what he knows alone go about 20 times 
CHECK FAIL CM13: the town is told in words, with the quest that leads there Where you stand Belorgard. 20 paces north-west of The Smithy. Your quest A Bed for the Night 40 paces north-west of you. Find a bed for the night at the Sunken Flagon. You can see for 60 paces from here. You have seen little of the country yet. Mark this spot Belorgard A quiet town. Your quest leads here: A Bed for the Night. Temperate Meadow · Hearthfolk · 3,020 souls · you are here Word from the road The roads are quiet; no word from this place. Charted places
TEST map_country FAIL (73 checks, 3 failed)
```

**test_town_services_gate (seed5_base)** @ 66d7fd86 (rc=1, 899 s)
```
FAIL Uliamund (fjordfolk, town, seed 5, settlement_hamlet_2): gaol  [no card at the door of The Debtors' Hole prompt '[@interact] Visit The Debtors' Hole', cards ["evening:counter", "sleep", "chest", "leave"]]
FAIL Uliamund (fjordfolk, town, seed 5, settlement_hamlet_2): court  [no card at the door of Grimar's Bench prompt '[@interact] Enter Grimar's Bench', cards ["evening:counter", "sleep", "chest", "leave"]]
FAIL Uliamund (fjordfolk, town, seed 5, settlement_hamlet_2): homes  [2 of them Hauging House '[@interact] For sale: Hauging House, 380 coppers' ["evening:counter", "sleep", "chest", "leave"]]
FAIL Uliamund (fjordfolk, town, seed 5, settlement_hamlet_2): witness  [nothing to steal in sight of anybody ]
FAIL Evorias (imperial, village, seed 5, settlement_hamlet_3): healer  [no card at the door of The Mortar and Pestle prompt '[@interact] Consult The Mortar and Pestle', cards ["evening:counter", "sleep", "chest", "leave"]]
FAIL Evorias (imperial, village, seed 5, settlement_hamlet_3): watch  [no card at the door of The Crow's Perch prompt '[@interact] Climb The Crow's Perch', cards ["evening:counter", "sleep", "chest", "leave"]]
FAIL Evorias (imperial, village, seed 5, settlement_hamlet_3): stable  [no card at the door of Faustus's Stables prompt '[@interact] Visit Faustus's Stables', cards ["evening:counter", "sleep", "chest", "leave"]]
SERVICES GATE: 7 FAILED
```

**test_town_services_gate (seed5)** @ c8fdc7b2 (rc=1, 1017 s)
```
FAIL Evorias (imperial, village, seed 5, settlement_hamlet_3): witness  [2 saw it, 1 said so ["settlement_hamlet_3_p1: You took what was not yours, in broad view. I have eyes, and so has the watch."]46]
SERVICES GATE: 1 FAILED
```

**test_town_services_gate (seed5_base_again)** @ 66d7fd86 (rc=1, 839 s)
```
FAIL Uliamund (fjordfolk, town, seed 5, settlement_hamlet_2): gaol  [no card at the door of The Debtors' Hole prompt '[@interact] Visit The Debtors' Hole', cards ["evening:counter", "sleep", "chest", "leave"]]
FAIL Uliamund (fjordfolk, town, seed 5, settlement_hamlet_2): court  [no card at the door of Grimar's Bench prompt '[@interact] Enter Grimar's Bench', cards ["evening:counter", "sleep", "chest", "leave"]]
FAIL Uliamund (fjordfolk, town, seed 5, settlement_hamlet_2): homes  [2 of them Hauging House '[@interact] For sale: Hauging House, 380 coppers' ["evening:counter", "sleep", "chest", "leave"]]
FAIL Uliamund (fjordfolk, town, seed 5, settlement_hamlet_2): witness  [nothing to steal in sight of anybody ]
FAIL Evorias (imperial, village, seed 5, settlement_hamlet_3): healer  [no card at the door of The Mortar and Pestle prompt '[@interact] Consult The Mortar and Pestle', cards ["evening:counter", "sleep", "chest", "leave"]]
FAIL Evorias (imperial, village, seed 5, settlement_hamlet_3): watch  [no card at the door of The Crow's Perch prompt '[@interact] Climb The Crow's Perch', cards ["evening:counter", "sleep", "chest", "leave"]]
FAIL Evorias (imperial, village, seed 5, settlement_hamlet_3): stable  [no card at the door of Faustus's Stables prompt '[@interact] Visit Faustus's Stables', cards ["evening:counter", "sleep", "chest", "leave"]]
SERVICES GATE: 7 FAILED
```
