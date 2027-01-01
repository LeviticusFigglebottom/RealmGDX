# Result 0101_idle_z-2b_gt10 (part, 18 to come, by GT10)
- branch: claude/cloud-z-p4-2b @ c8fdc7b2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **31 suites green, 0 red at the first run, 18 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 14

Not asked for: the queue is empty, and STATUS_Z (section 5) says that 2b's tip has had few suites. These are the suites of its section 2, step 3, on the tip as it stands, without the arrows, then those last run before DB, the sword and PERF came in. db_after_reach, practice_arms and first_evening_keys are Z's own on this tip and are not run again.
**Taken by GT10, 15:57 UTC: test_every_script_loads, test_reach_evening, test_talk_menu, test_leaving_early, test_first_page, test_launcher, test_item_loop, test_worn_tools, test_arms_worn, test_hand_grip, test_spear_stands, test_viewmodel_coverage, test_weapon_fit, test_yard_lessons_near, test_prop_solids.** What is not named here is free.
**Taken by GT10, 15:57 UTC: test_one_truth, test_talk_stays, test_first_evening_hall, test_orientation_line, test_errands_walked, test_talk_scenes, test_place_word, test_first_evening, test_journey_experiences, test_your_place, test_takeover_anyone, test_take_over_anyone, test_config_menu_offer.** What is not named here is free.
**Taken by GT10, 16:45 UTC: probe_reach -- --seed=11 --place=town, probe_reach -- --seed=23 --place=town, probe_reach -- --seed=42 --place=town, probe_reach -- --seed=77 --place=town, probe_reach -- --seed=4242 --place=town.** What is not named here is free.
**Taken by GT10, 16:45 UTC: test_evening_by_mouse, test_bed_at_the_bar, test_compass_goal, test_orientation_live, test_followups, test_z_first_hour, test_sk_house_burns, test_db_bosses_e2e, test_foe_ford, test_trade_window, test_stall_window, test_map_country, test_mouse_business, test_n_evening_e2e, test_killing_in_the_hall, test_town_services_gate.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | c8fdc7b2 | pass | 148 | 3.7 | 0 |
| test_reach_evening | c8fdc7b2 | pass | 534 | 6.0 | 0 |
| test_talk_menu | c8fdc7b2 | pass | 528 | 6.4 | 0 |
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
| test_evening_by_mouse | c8fdc7b2 | pass | 385 | 5.7 | 0 |
| test_bed_at_the_bar | c8fdc7b2 | pass | 138 | 4.6 | 0 |
| test_compass_goal | c8fdc7b2 | pass | 163 | 5.0 | 0 |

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
