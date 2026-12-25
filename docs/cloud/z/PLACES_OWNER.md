# What batch 8 would do to the places of a journey begun on the owner's build

Asked by the lead, 25 December. Old: `claude/pc-country-on` 0e1889845. New: `claude/cloud-z-batch8` 1c814e3ba. Near country, Old Empire, seeds 1 to 3.
Both trees were given **the same settlements, home, land and seed** (taken from a journey begun on the old one), as a journey keeps them in `region_lay`. So every difference below is the code's and the data's, not the Chronicle's.

**In one line: the towns stand where they stood; of 116 wild places not one does, and the numbers the save knows them by mean other places.**

- A journey of the near country keeps the settlements and their facts, **not the plan and not the list of places**. Both are made anew at every load.
- Same kind on the same spot: 0 of 38, 0 of 41, 0 of 37. Most kinds are still in the country, 10 m to 2.3 km from where they were; 17 places are gone, 9 are new.
- The mouths, set pieces, farmsteads and posts of the design move as well (lists below), and the ground with them at some 25 of 961 points asked, by up to 20.7 m (seed 3).
- **The cause, measured sha by sha on seed 1:**

| Tree | same kind on the same spot | the design's sites | ground |
|---|---|---|---|
| batch 4 8989e9f99 (Y's 58 bodies) | **30 of 38**; 4 moved 12 to 36 m, 4 scenic ones not found under their number | all the same | the same |
| batch 6 just before DB's mouths (9c3bdcd64: X, WE, FC, N) | 30 of 38, the same eight | all the same | the same |
| **batch 6 with DB's twelve mouths (2dd347071)** | **0 of 38** | **21 gone, 30 new** | moved at 27 points, most 3.3 m |
| batch 7 2e92facd4 | 0 of 38 | 21 gone, 30 new | 27 points |

So one change does nearly all of it: the twelve mouths, which take their ground before everything else. The bodies' search for room (`_give_room`) does the small rest.
- Not compared: houses inside the towns, nature's set pieces, dens, the wide country, and the valley's own places at home.

How to run it again: `places_list.gd.txt` beside this page, copied into `game/` as a script: `-- out=FILE [rows_in=FILE] seeds=1,2,3`. On 0e1889845 take out the two `warm()` lines.

## Seed 1
- hamlets the same: True. Ground on a 60 m grid: 27 of 961 points differ by more than 5 cm, most 3.31 m
- sites of the design (houses, mouths, set pieces): 66 -> 75; gone ['farmstead_429_-143', 'poi_bandit_camp_256_-330', 'poi_battlefield_217_-446', 'poi_border_post_790_390', 'poi_hermit_hut_-298_-751', 'poi_hermit_hut_-433_172', 'poi_hunting_lodge_920_530', 'poi_mass_grave_-700_462', 'poi_mine_entrance_-178_-410', 'poi_monster_nest_-293_1004', 'poi_outlying_farm_366_-306', 'poi_pilgrim_cairn_-728_290', 'poi_roadside_shrine_199_-551', 'poi_shipwreck_287_-558', 'poi_standing_stones_-587_133', 'poi_standing_stones_455_-510', 'poi_watchtower_396_-410', 'poi_waystation_-182_-615', 'poi_wizards_ruin_611_969', 'poi_woodcutter_camp_-369_-398', 'settlement_hamlet_1_g-1_-3']; new ['entrance_site_10', 'entrance_site_11', 'entrance_site_12', 'entrance_site_4', 'entrance_site_5', 'entrance_site_6', 'entrance_site_7', 'entrance_site_8', 'entrance_site_9', 'farmstead_423_-136', 'poi_bandit_camp_744_-338', 'poi_battlefield_426_-363', 'poi_border_post_826_422', 'poi_hermit_hut_-33_788', 'poi_hermit_hut_750_29', 'poi_hunting_lodge_791_-44', 'poi_mass_grave_243_-879', 'poi_mine_entrance_703_250', 'poi_monster_nest_29_328', 'poi_outlying_farm_-397_-661', 'poi_pilgrim_cairn_-439_-4', 'poi_roadside_shrine_-412_-180', 'poi_shipwreck_69_-573', 'poi_standing_stones_382_-295', 'poi_standing_stones_712_-82', 'poi_watchtower_865_292', 'poi_waystation_-564_83', 'poi_wizards_ruin_-501_635', 'poi_woodcutter_camp_283_-579', 'settlement_hamlet_1_g1_-2']; moved [('entrance_site_1', 17.4), ('entrance_site_2', 7.1), ('entrance_site_3', 24.1)]
- places: 38 -> 35. **Same kind on the same spot: 0.** Same kind elsewhere: 31. Kind gone: 7. Kind new: 4
- ids that still mean the same kind: 0 of 38
  - site:farmstead (461, -144) -> (454, -136), 10 m
  - hanging_tree (247, -454) -> (317, -418), 79 m
  - charcoal_burners_clearing (-384, -328) -> (177, -535), 598 m
  - standing_stones (833, -177) -> (806, -341), 166 m
  - fairy_ring (648, 227) -> (-860, -25), 1528 m
  - bandit_camp (-732, 95) -> (-780, 161), 81 m
  - woodcutters_camp (-454, -507) -> (-396, -309), 206 m
  - hermit_cottage (-518, -824) -> (-931, -517), 515 m
  - waterfall_grotto (903, -942) -> (-446, 893), 2277 m
  - giant_grave (-920, -341) -> (910, -929), 1922 m
  - mushroom_hollow (894, 67) -> (930, 113), 58 m
  - oracle_cave (-937, 692) -> (-922, 919), 227 m
  - hunting_lodge (-476, 529) -> (-485, 30), 499 m
  - witch_hut (547, 532) -> (663, -416), 955 m
  - giant_tree (836, 444) -> (875, 434), 41 m
  - sc:bell_field (-602, -934) -> (951, -197), 1720 m
  - sc:chamois_stair (956, -183) -> (955, -668), 485 m
  - sc:drowned_light (727, -105) -> (617, -144), 116 m
  - sc:moss_king (736, -337) -> (767, -194), 147 m
  - sc:flowering_boots (483, 52) -> (464, 25), 34 m
  - sc:butter_hole (220, -599) -> (125, -850), 268 m
  - sc:lace_lady (838, 312) -> (952, 570), 283 m
  - sc:post_office (951, 699) -> (951, 315), 384 m
  - sc:eleven_shirts (449, -586) -> (-925, -181), 1432 m
  - sc:two_crofts (-89, -902) -> (460, -514), 672 m
  - sc:needle_bridge (-130, 334) -> (224, 338), 354 m
  - sc:basket_shop (193, 330) -> (298, 605), 295 m
  - sc:stump_school (-413, -182) -> (-353, -47), 147 m
  - sc:borrowed_axe (-596, 33) -> (-450, -129), 218 m
  - sc:gourd_council (-311, -709) -> (-204, -615), 143 m
  - sc:crooked_house (-702, -282) -> (-796, -186), 134 m
  - gone: haunted_manor (494, -347)
  - gone: sacrificial_altar (-15, -773)
  - gone: bog_body_site (541, -880)
  - gone: hillfort (933, -334)
  - gone: ruined_tower (-38, 500)
  - gone: crypt (578, 893)
  - gone: sc:scarecrow_wedding (42, 349)
  - new: gibbet_cage (-10, -782)
  - new: gallows_hill (-473, -874)
  - new: wayshrine (956, -448)
  - new: spore_shrine (920, 938)
## Seed 2
- hamlets the same: True. Ground on a 60 m grid: 25 of 961 points differ by more than 5 cm, most 2.66 m
- sites of the design (houses, mouths, set pieces): 61 -> 70; gone ['farmstead_653_13', 'poi_bandit_camp_-734_-224', 'poi_battlefield_-362_-121', 'poi_border_post_390_-20', 'poi_hermit_hut_-373_-790', 'poi_hermit_hut_997_796', 'poi_hunting_lodge_427_92', 'poi_mass_grave_782_271', 'poi_mine_entrance_-401_240', 'poi_monster_nest_-841_-728', 'poi_outlying_farm_-351_97', 'poi_pilgrim_cairn_-323_-41', 'poi_pilgrim_cairn_570_36', 'poi_roadside_shrine_-572_-92', 'poi_standing_stones_830_383', 'poi_watchtower_-719_245', 'poi_waystation_-643_-48', 'poi_wizards_ruin_-432_497', 'poi_woodcutter_camp_-427_-227']; new ['entrance_site_10', 'entrance_site_11', 'entrance_site_12', 'entrance_site_4', 'entrance_site_5', 'entrance_site_6', 'entrance_site_7', 'entrance_site_8', 'entrance_site_9', 'farmstead_606_128', 'poi_bandit_camp_-370_-160', 'poi_battlefield_672_-105', 'poi_border_post_379_-20', 'poi_hermit_hut_496_386', 'poi_hermit_hut_73_823', 'poi_hunting_lodge_-550_464', 'poi_mass_grave_-394_135', 'poi_mine_entrance_739_-590', 'poi_monster_nest_577_-332', 'poi_outlying_farm_-651_-93', 'poi_pilgrim_cairn_-514_-193', 'poi_pilgrim_cairn_361_-157', 'poi_roadside_shrine_-1047_-94', 'poi_standing_stones_-145_-664', 'poi_watchtower_-772_-468', 'poi_waystation_-438_-291', 'poi_wizards_ruin_-152_-474', 'poi_woodcutter_camp_686_207']; moved [('entrance_site_1', 19.8), ('entrance_site_2', 21.3), ('entrance_site_3', 19.8)]
- places: 41 -> 38. **Same kind on the same spot: 0.** Same kind elsewhere: 35. Kind gone: 6. Kind new: 3
- ids that still mean the same kind: 0 of 41
  - site:farmstead (653, 46) -> (606, 95), 68 m
  - hanging_tree (-389, -362) -> (481, 1), 943 m
  - bandit_camp (-375, 68) -> (545, 489), 1012 m
  - peat_cuttings (841, 212) -> (370, -883), 1191 m
  - hermit_cottage (-519, 317) -> (-195, -478), 858 m
  - tor (-157, -631) -> (902, 397), 1477 m
  - hillfort (-932, -847) -> (-938, -905), 59 m
  - standing_stones (489, -934) -> (39, -886), 452 m
  - waterfall_grotto (-903, -594) -> (-699, 217), 836 m
  - giant_tree (-859, -113) -> (-555, -547), 530 m
  - gallows_hill (846, -92) -> (942, 44), 166 m
  - mushroom_hollow (-943, 559) -> (-834, 62), 508 m
  - hunting_lodge (476, 494) -> (403, 926), 437 m
  - bog_body_site (873, 381) -> (776, 185), 219 m
  - witch_hut (-867, 900) -> (520, -473), 1951 m
  - oracle_cave (-529, 932) -> (-459, 102), 833 m
  - charcoal_burners_clearing (408, 853) -> (-60, 953), 479 m
  - sc:drowned_light (-822, -319) -> (-638, -331), 184 m
  - sc:moss_king (-665, -435) -> (-708, -201), 238 m
  - sc:flowering_boots (-285, -459) -> (-389, -519), 120 m
  - sc:butter_hole (-325, -740) -> (-539, -705), 218 m
  - sc:lace_lady (-749, 158) -> (-642, 588), 443 m
  - sc:post_office (-747, 350) -> (-713, 28), 323 m
  - sc:eleven_shirts (931, 87) -> (934, -90), 176 m
  - sc:two_crofts (710, 184) -> (802, -21), 225 m
  - sc:needle_bridge (185, 313) -> (-610, 462), 808 m
  - sc:basket_shop (-326, -72) -> (-950, -669), 864 m
  - sc:stump_school (423, -37) -> (360, -82), 77 m
  - sc:borrowed_axe (337, 96) -> (350, 43), 55 m
  - sc:acorn_bank (829, -330) -> (952, -710), 400 m
  - sc:echo_saw (674, -376) -> (-820, -797), 1552 m
  - sc:scarecrow_wedding (-569, -953) -> (-713, -957), 145 m
  - sc:hay_cathedral (-714, -959) -> (-608, -943), 107 m
  - sc:gourd_council (706, -129) -> (646, 249), 383 m
  - sc:crooked_house (757, 542) -> (769, 576), 36 m
  - gone: woodcutters_camp (403, -204)
  - gone: plague_pit (-381, -957)
  - gone: barrow (-129, -954)
  - gone: haunted_manor (500, -474)
  - gone: ruined_tower (39, 520)
  - gone: crypt (-72, 896)
  - new: fairy_ring (-632, -77)
  - new: spore_shrine (-749, 437)
  - new: wayshrine (-624, -858)
## Seed 3
- hamlets the same: True. Ground on a 60 m grid: 25 of 961 points differ by more than 5 cm, most 20.72 m
- sites of the design (houses, mouths, set pieces): 80 -> 92; gone ['farmstead_624_160', 'poi_bandit_camp_-398_675', 'poi_battlefield_683_424', 'poi_border_post_-1000_20', 'poi_hermit_hut_75_559', 'poi_hunting_lodge_208_-580', 'poi_mass_grave_-721_-125', 'poi_mine_entrance_-945_-183', 'poi_mine_entrance_539_37', 'poi_monster_nest_-465_-220', 'poi_outlying_farm_786_306', 'poi_pilgrim_cairn_0_462', 'poi_roadside_shrine_-655_-92', 'poi_standing_stones_392_31', 'poi_watchtower_929_-81', 'poi_waystation_705_318', 'poi_wizards_ruin_-111_755', 'poi_woodcutter_camp_129_364', 'settlement_hamlet_1_g-1_-3', 'settlement_hamlet_1_g2_-3']; new ['entrance_site_10', 'entrance_site_11', 'entrance_site_12', 'entrance_site_4', 'entrance_site_5', 'entrance_site_6', 'entrance_site_7', 'entrance_site_8', 'entrance_site_9', 'farmstead_670_145', 'poi_bandit_camp_723_145', 'poi_battlefield_-626_361', 'poi_border_post_-1005_22', 'poi_hermit_hut_-231_572', 'poi_hunting_lodge_355_73', 'poi_mass_grave_-613_460', 'poi_mine_entrance_395_-952', 'poi_mine_entrance_757_-338', 'poi_monster_nest_-365_-827', 'poi_outlying_farm_-514_-28', 'poi_pilgrim_cairn_289_454', 'poi_roadside_shrine_-827_5', 'poi_standing_stones_29_-761', 'poi_watchtower_-656_714', 'poi_waystation_615_422', 'poi_wizards_ruin_711_537', 'poi_woodcutter_camp_-371_679', 'settlement_hamlet_1_g-4_-1', 'settlement_hamlet_1_g0_2', 'settlement_hamlet_1_g1_2', 'settlement_hamlet_1_g2_-1', 'settlement_hamlet_1_g2_0']; moved [('entrance_site_1', 13.0), ('entrance_site_2', 13.0), ('entrance_site_3', 7.6), ('settlement_hamlet_1_g-1_-1', 2.9), ('settlement_hamlet_1_g-1_-2', 4.3), ('settlement_hamlet_1_g-1_0', 2.7), ('settlement_hamlet_1_g-1_1', 6.0), ('settlement_hamlet_1_g-2_-1', 6.4), ('settlement_hamlet_1_g-2_-2', 5.1), ('settlement_hamlet_1_g-2_-3', 29.0), ('settlement_hamlet_1_g-2_0', 4.0), ('settlement_hamlet_1_g-2_1', 6.1), ('settlement_hamlet_1_g-2_2', 11.0), ('settlement_hamlet_1_g-3_-1', 4.6), ('settlement_hamlet_1_g-3_-2', 1.1), ('settlement_hamlet_1_g-3_-3', 10.6), ('settlement_hamlet_1_g-3_0', 17.9), ('settlement_hamlet_1_g0_-1', 2.9), ('settlement_hamlet_1_g0_-2', 4.5), ('settlement_hamlet_1_g0_0', 2.2), ('settlement_hamlet_1_g0_1', 6.3), ('settlement_hamlet_1_g1_-1', 8.5), ('settlement_hamlet_1_g1_-2', 6.5), ('settlement_hamlet_1_g1_0', 2.1), ('settlement_hamlet_1_g1_1', 8.8), ('settlement_hamlet_1_g3_-1', 9.8), ('settlement_hamlet_1_g3_0', 10.0)]
- places: 37 -> 35. **Same kind on the same spot: 0.** Same kind elsewhere: 33. Kind gone: 4. Kind new: 2
- ids that still mean the same kind: 0 of 37
  - site:farmstead (643, 160) -> (649, 145), 16 m
  - kurgan (314, -320) -> (187, -452), 183 m
  - standing_stones (-865, -236) -> (-866, -138), 98 m
  - hanging_tree (-551, -90) -> (-78, -900), 938 m
  - peat_cuttings (-854, 82) -> (-904, -940), 1024 m
  - nomad_camp (955, -6) -> (535, 696), 819 m
  - gallows_hill (-40, 370) -> (-423, 297), 389 m
  - hermit_cottage (338, 584) -> (24, -459), 1090 m
  - waterfall_grotto (203, -630) -> (-356, 899), 1627 m
  - tor (-596, -904) -> (-814, 112), 1038 m
  - hillfort (401, -858) -> (401, -160), 698 m
  - wayshrine (876, -890) -> (840, -591), 300 m
  - bog_body_site (-825, -527) -> (-605, -922), 451 m
  - battlefield (833, 570) -> (620, 342), 313 m
  - oracle_cave (-506, 877) -> (13, 932), 522 m
  - windmill (72, 896) -> (-1, 394), 507 m
  - caravanserai (629, 935) -> (823, 458), 515 m
  - sc:bell_field (823, -228) -> (554, -773), 608 m
  - sc:chamois_stair (740, -325) -> (713, -452), 130 m
  - sc:answering_hollow (413, 373) -> (284, -786), 1166 m
  - sc:letter_trees (613, 576) -> (200, -668), 1310 m
  - sc:eleven_shirts (-927, 276) -> (-958, 485), 211 m
  - sc:two_crofts (-951, -443) -> (-730, -167), 354 m
  - sc:needle_bridge (-64, 586) -> (-659, 540), 596 m
  - sc:basket_shop (-515, 557) -> (-832, 613), 321 m
  - sc:stump_school (-689, -98) -> (-432, -24), 268 m
  - sc:borrowed_axe (-722, 32) -> (-430, 104), 301 m
  - sc:acorn_bank (-930, -120) -> (-946, 25), 145 m
  - sc:echo_saw (50, -414) -> (239, -922), 541 m
  - sc:horse_poles (179, -414) -> (767, 320), 941 m
  - sc:sky_drum (590, 354) -> (609, 463), 111 m
  - sc:scarecrow_wedding (160, 429) -> (-239, 397), 400 m
  - sc:hay_cathedral (-185, 456) -> (351, 9), 698 m
  - gone: gibbet_cage (-493, 417)
  - gone: barrow (-43, -941)
  - gone: giant_grave (551, -503)
  - gone: crypt (-851, 612)
  - new: charcoal_burners_clearing (-434, -226)
  - new: bandit_camp (-556, -72)
