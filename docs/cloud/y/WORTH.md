# What each kind of place gives him (cloud Y, 25 December)

The lead's order: a newcomer rides up without a quest; what draws him in, what can he do with his hands, what does he carry away,
what is different when he comes again after a week and after a load, does the next town speak of it. 5 of 88 kinds have run so far.

**How a cell is proved.** `game/tests/wild/test_place_worth.gd` on `claude/cloud-y-worth`: a New Journey (seed 5) with the country on; each
kind's card is opened with E at its spot and every row of it is pressed, by day and, where day refuses, after dark; the difference in pack,
purse, health, blessings and map is read; the next day he talks with E to people of the nearest town until one speaks of it (six at the
most); six days on he opens the card again, and once more after F5 and F9 with the marks wiped in between. Before any act the same card and the
same town must say nothing of him (the planted check, WO6).

**What is not his own doing in the run.** He is set down 30 m from the place and beside the people in the town; the days are passed by code;
he is given the coppers an act costs; the night's hunters are off. A kind marked * does not lie in this journey: another place of the same
country wears its body, so its first column is measured at that place, not where it would lie.

**The first column** is reckoned over the bare land from a rider's eye, every ten metres of road; woods and houses are not counted, so a
place in a wood is seen less than it says. No picture was made: nothing here is GPU-verified.

Not run yet: windmill, standing_stones, fairy_ring, wayshrine, giant_tree, wishing_well, beehive_garden, toll_bridge, troll_bridge, ruined_tower, abandoned_mine, cave_mouth, bandit_camp, woodcutters_camp, charcoal_burners_clearing, monster_lair, shepherd_hut, hot_spring, lighthouse, smugglers_cove, shipwreck, fishing_weir, salt_pans, peat_cuttings, chalk_figure, mammoth_graveyard, ice_shrine, frozen_ship, ice_cave, cliff_dwellings, natural_arch, slot_canyon, fossil_bed, dragon_skeleton, kurgan, nomad_camp, termite_cathedral, waterhole, buried_city, mirage_pool, mirage_shrine, caravanserai, sulfur_vent, lava_tube, obsidian_quarry, glass_garden, mushroom_hollow, spore_shrine, geode_grotto, resonance_spire, skyshard_isle, inverted_waterfall, sinkhole, sunken_temple, overgrown_ziggurat, drowned_village, stilt_village_ruin, floodgate, haunted_manor, leper_colony, gallows_hill, gibbet_cage, hanging_tree, plague_pit, crypt, barrow, battlefield, execution_block, ossuary, mausoleum_row, necromancer_tower, witch_hut, sacrificial_altar, bog_body_site, wreckers_light, pirate_gibbets, bone_pit, plague_village, blight_heart, giant_grave, wolf_den, hunting_lodge, sand_swallowed_caravan. The four dens (wolf_den, monster_lair, bone_pit, termite_cathedral) have no such card and get a run of their own.

## What was empty, and what cured it

| cell | how empty | cure, from what the game has |
|---|---|---|
| draws him in | on seeds 5, 2 and 11, 26 of 115 places showed nothing from any road: the farther ones, and low ones in folds of the land | the trodden way that a near place has: now every place to 850 m has one, from the spot of a road where it climbs least (69 of 70 on seeds 1 and 5; one peat cutting lies too far from any road) |
| a week later | the card was the same as on the first day, whatever he had done | `data/surfacing/place_word.json`: a line for the last thing he did, from the sixth day |
| the next town | nobody spoke of any of the 88 | the same file: the nearest town speaks of it the day after, once, one line a day; others within 1.5 km after four days |
| the next town | once he had been in another town the game took that town for the one at the middle of the valley: news, sites and hearsay were laid to the wrong town | `ValleyPlaces.home_sid`; WO8 asks it in each run |

## The table

| kind | what draws him in from the road | what his hands do there | what he carries away | a week later, and after a load | what the next town says | run |
|---|---|---|---|---|---|---|
| hermit_cottage | a trodden way, 589 m | gift, split; asks: talk, news | 1 places on his map, blessing hermit_advice, health | There is a second stool by the door. It was not there before. (and looks other than at first) | That was your bread the hermit had. He asked the baker who makes it. He has not asked anybody anything since the old king. _(the 3rd he spoke to)_ | whole |
| waterfall_grotto* | a trodden way, 6 m, itself, 11 m high, along 1120 m of road | ritual, rest, ledge; asks: look | health, blessing clear_head, 1 places on his map | The shells on the ledge have closed up since, and shifted one hand further in. (and looks other than at first) | You had your arm behind the falls, up to the shoulder. The mussels there are older than the mill. My uncle lost a ring to them, and he says they looked pleased. _(the first he spoke to)_ | whole |
| hillfort | a trodden way, 13 m, itself, 11 m high, along 1960 m of road | search, view; asks: read | blessing far_sight, 1 places on his map | Rain has opened the ditch a little where you dug. Another edge of rust shows, and it is only a nail. (and looks other than at first) | You were in the ditch at the hillfort. My father ploughed up a helmet by there, and he ploughed it straight back in. With a word, he said. He never told us the word. _(the 2nd he spoke to)_ | whole |
| oracle_cave | a smoke, seen along 1830 m of road, itself, 10 m high, along 1460 m of road | gift, name; asks: talk, news | 1 places on his map, blessing true_answer | She says your question back to you before you have your breath. It is not quite the one you asked. (and looks other than at first) | The one in the cave has been asked about you by three people since. She told all three the same thing. None of them will tell me what. _(the first he spoke to)_ | whole |
| tor* | a trodden way, 12 m, itself, 10 m high, along 3420 m of road | ritual, rest; asks: look | health, blessing far_sight, 1 places on his map | Sheep have had your place since, and have left it warm. (and looks other than at first) | You lay behind the tor out of the wind. The sheep go there. They came home looking put out. _(the first he spoke to)_ | whole |
