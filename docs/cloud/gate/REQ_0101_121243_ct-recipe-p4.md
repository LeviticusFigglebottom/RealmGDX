# Request 0101_121243_ct-recipe-p4
- lane: ct-recipe (instead of 0101_040419_ct-recipe, whose commit is old: please drop that one)
- branch: claude/cloud-ct-recipe
- commit: 6d65e696e57f354a53d69333c2ee149aa212c59c
- base: claude/prod-worldgen-five 7ed3198aef; what is red, please also there
- suites: test_every_script_loads test_house_fill test_house_recipe test_house_recipe_live test_house_use_live test_keepers test_keepers_live test_own_rooms test_two_rooms test_homes_inside test_town_every_house test_place_works test_town_duties test_town_model test_house_trades test_towns_whole test_town_forms test_settlement_people test_settlement_doors test_settlement_tiers test_town_variants test_small_village test_town_sizes test_settlement_planner test_town_trade_rooms test_hamlet_hours test_town_towns_journey test_n_village_day
- why: the lead's word of 1 January, the recipe goes in with number 5 and waits for these. test_house_fill may run as part=0 of=3, part=1 of=3, part=2 of=3.
