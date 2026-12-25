# Result 1225_100221_motion-join9b_gt6 (complete, by GT6)
- branch: claude/prod-motion-ride @ 43c53166; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6, 10:03 UTC: test_place_bodies_stand on every sixth kind (13 of 77), so that all sorts of ground are ridden to: hot_spring, standing_stones, spore_shrine, mirage_shrine, fishing_weir, waterhole, witch_hut, plague_village, pirate_gibbets, mausoleum_row, bandit_camp, dragon_skeleton, bone_pit. The other kinds are free: `REALM_REGION=1 Y_BODIES=fairy_ring,wayshrine,ice_shrine,wishing_well,waterfall_grotto,giant_tree,natural_arch,tor,slot_canyon,chalk_figure,glass_garden,resonance_spire,skyshard_isle,inverted_waterfall,mirage_pool,sulfur_vent,windmill,caravanserai,floodgate,salt_pans,charcoal_burners_clearing,woodcutters_camp,beehive_garden,peat_cuttings,obsidian_quarry,toll_bridge,troll_bridge,lighthouse,shepherd_hut,hermit_cottage,hunting_lodge,nomad_camp,mushroom_hollow,oracle_cave,leper_colony,haunted_manor,gallows_hill,gibbet_cage,hanging_tree,execution_block,kurgan,hillfort,ruined_tower,battlefield,plague_pit,giant_grave,bog_body_site,cliff_dwellings,shipwreck,drowned_village,frozen_ship,stilt_village_ruin,sand_swallowed_caravan,smugglers_cove,wreckers_light,termite_cathedral,wolf_den,mammoth_graveyard,fossil_bed,monster_lair,war_camp,siege_lines,border_post,site:camp_ground`

**test_place_bodies_stand, the 13 kinds: RED with 4 rows, none of them a mounted one.** BS9 13 of 13 and BS11 13 of 13 green; 113 rows pass in all. The four reds are BS3 (an act on foot at its own thing): fishing_weir help, waterhole help, plague_village take and lay. In each the figure stops 1.9 to 11.1 m short of the thing, so the key there says the place's own words or nothing.

**On c667554d, the three kinds alone (566 s): fishing_weir help is red there too (2.3 m short, no words on the key), so that one is not motion's. waterhole help and plague_village take and lay are GREEN there.** That does not yet make them motion's: the branch played them as three of thirteen kinds, on another day of the journey, the base as three alone.

**Like for like (the same three kinds alone, 43c53166, 564 s): the same as c667554d, row for row: 28 green and the one red, fishing_weir help, 2.3 m short on both. NONE OF THE FOUR REDS IS MOTION'S.**
- fishing_weir help is a red of the place (or of the test's walk to it) on both commits: for Y, whose bodies they are.
- waterhole help and plague_village take and lay are red only when they come sixth to eighth in a long game of thirteen kinds, and green when three kinds are played. The row is touched by what went before (another day, weather, cards of the earlier places); which of these, was not looked for. It asks for no motion cure.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies_stand (every_sixth_kind) | 43c53166 | **FAIL** rc=1 | 1988 | 5.7 | 0 |
| test_place_bodies_stand (three_red_kinds_on_base) | c667554d | **FAIL** rc=1 | 566 | 5.3 | 0 |
| test_place_bodies_stand (same_three_kinds_on_branch) | 43c53166 | **FAIL** rc=1 | 564 | 5.4 | 0 |

**test_place_bodies_stand (every_sixth_kind)** @ 43c53166 (rc=1, 1988 s)
```
FAIL BS3 fishing_weir help done at the thing, and seen  [11.1 m short, '[@interact] Check the fishing weir' (his words: 'Lend a hand for a few hours (5 copper)') | The bell rings once, and the air goes clear as glass. (Mirage sight: you know where to look: places near are on your map.) From what you learnt you mark the boar wallow in the alders on your map. / after dark: The bell rings once, and the air goes clear as glass. (Mirage sight: you know where to look: places near are on your map.) From what you learnt you mark the boar wallow in the alders on your map. | changed false]
FAIL BS3 waterhole help done at the thing, and seen  [1.9 m short, '' (his words: 'Lend a hand for a few hours (0 copper)') | You pay and stow the string of fish. / after dark: You pay and stow the string of fish. | changed false]
FAIL BS3 plague_village take done at the thing, and seen  [6.1 m short, '[@interact] Walk into the sealed village' (his words: 'Take what is left') | "Not that one. Not that one either, if you like your eyes." At the end she ties a bundle of witch herbs for you with red thread. / after dark: "Not that one. Not that one either, if you like your eyes." At the end she ties a bundle of witch herbs for you with red thread. | changed false]
FAIL BS3 plague_village lay done at the thing, and seen  [11.1 m short, '[@interact] Walk into the sealed village' (his words: 'Lay the dead to rest (1 copper for a candle)') | "Not that one. Not that one either, if you like your eyes." At the end she ties a bundle of witch herbs for you with red thread. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 73, "dropped": 68, "make_ms_max": 5001.923, "set_ms_max": 160.225, "faces": 63018 }]
```

test_place_bodies_stand (every_sixth_kind) @ 43c53166, lines asked for:
```
PASS BS11 hot_spring at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the hot spring' -> '[@interact] Dismount at the hot spring', 0.0 m/s]
PASS BS9 hot_spring from the saddle he reads where he is  ['[@interact] Dismount at the hot spring']
PASS BS11 standing_stones at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the standing stones' -> '[@interact] Dismount at the standing stones', 0.0 m/s]
PASS BS9 standing_stones from the saddle he reads where he is  ['[@interact] Dismount at the standing stones']
PASS BS11 spore_shrine at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the spore shrine' -> '[@interact] Dismount at the spore shrine', 0.0 m/s]
PASS BS9 spore_shrine from the saddle he reads where he is  ['[@interact] Dismount at the spore shrine']
PASS BS11 mirage_shrine at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the mirage shrine' -> '[@interact] Dismount at the mirage shrine', 0.0 m/s]
PASS BS9 mirage_shrine from the saddle he reads where he is  ['[@interact] Dismount at the mirage shrine']
FAIL BS3 fishing_weir help done at the thing, and seen  [11.1 m short, '[@interact] Check the fishing weir' (his words: 'Lend a hand for a few hours (5 copper)') | The bell rings once, and the air goes clear as glass. (Mirage sight: you know where to look: places near are on your map.) From what you learnt you mark the boar wallow in the alders on your map. / after dark: The bell rings once, and the air goes clear as glass. (Mirage sight: you know where to look: places near are on your map.) From what you learnt you mark the boar wallow in the alders on your map. | changed false]
PASS BS11 fishing_weir at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the fishing weir' -> '[@interact] Dismount at the fishing weir', 0.0 m/s]
PASS BS9 fishing_weir from the saddle he reads where he is  ['[@interact] Dismount at the fishing weir']
    TOAST [d6 11:00] Belorgard's fever has passed. Those who had it are up and about again.
FAIL BS3 waterhole help done at the thing, and seen  [1.9 m short, '' (his words: 'Lend a hand for a few hours (0 copper)') | You pay and stow the string of fish. / after dark: You pay and stow the string of fish. | changed false]
PASS BS11 waterhole at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the waterhole' -> '[@interact] Dismount at the waterhole', 0.0 m/s]
PASS BS9 waterhole from the saddle he reads where he is  ['[@interact] Dismount at the waterhole']
PASS BS11 witch_hut at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the witch's hut' -> '[@interact] Dismount at the witch's hut', 0.0 m/s]
PASS BS9 witch_hut from the saddle he reads where he is  ['[@interact] Dismount at the witch's hut']
FAIL BS3 plague_village take done at the thing, and seen  [6.1 m short, '[@interact] Walk into the sealed village' (his words: 'Take what is left') | "Not that one. Not that one either, if you like your eyes." At the end she ties a bundle of witch herbs for you with red thread. / after dark: "Not that one. Not that one either, if you like your eyes." At the end she ties a bundle of witch herbs for you with red thread. | changed false]
FAIL BS3 plague_village lay done at the thing, and seen  [11.1 m short, '[@interact] Walk into the sealed village' (his words: 'Lay the dead to rest (1 copper for a candle)') | "Not that one. Not that one either, if you like your eyes." At the end she ties a bundle of witch herbs for you with red thread. | changed false]
PASS BS11 plague_village at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the plague village' -> '[@interact] Dismount at the plague village', 0.0 m/s]
PASS BS9 plague_village from the saddle he reads where he is  ['[@interact] Dismount at the plague village']
PASS BS11 pirate_gibbets at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the pirate gibbets' -> '[@interact] Dismount at the pirate gibbets', 0.0 m/s]
PASS BS9 pirate_gibbets from the saddle he reads where he is  ['[@interact] Dismount at the pirate gibbets']
PASS BS11 mausoleum_row at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the mausoleum row' -> '[@interact] Dismount at the mausoleum row', 0.0 m/s]
PASS BS9 mausoleum_row from the saddle he reads where he is  ['[@interact] Dismount at the mausoleum row']
PASS BS11 bandit_camp at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the bandit camp' -> '[@interact] Dismount at the bandit camp', 0.0 m/s]
PASS BS9 bandit_camp from the saddle he reads where he is  ['[@interact] Dismount at the bandit camp']
PASS BS11 dragon_skeleton at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the dragon's bones' -> '[@interact] Dismount at the dragon's bones', 0.0 m/s]
PASS BS9 dragon_skeleton from the saddle he reads where he is  ['[@interact] Dismount at the dragon's bones']
PASS BS11 bone_pit at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the bone pit' -> '[@interact] Dismount at the bone pit', 0.0 m/s]
PASS BS9 bone_pit from the saddle he reads where he is  ['[@interact] Dismount at the bone pit']
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 73, "dropped": 68, "make_ms_max": 5001.923, "set_ms_max": 160.225, "faces": 63018 }]
test_place_bodies_stand: 113/117 passed
```

**test_place_bodies_stand (three_red_kinds_on_base)** @ c667554d (rc=1, 566 s)
```
FAIL BS3 fishing_weir help done at the thing, and seen  [2.3 m short, '' (his words: 'Lend a hand for a few hours (5 copper)') |  / after dark:  | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 29, "dropped": 19, "make_ms_max": 4779.113, "set_ms_max": 98.732, "faces": 46386 }]
```

test_place_bodies_stand (three_red_kinds_on_base) @ c667554d, lines asked for:
```
FAIL BS3 fishing_weir help done at the thing, and seen  [2.3 m short, '' (his words: 'Lend a hand for a few hours (5 copper)') |  / after dark:  | changed false]
PASS BS11 fishing_weir at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the fishing weir' -> '[@interact] Dismount at the fishing weir', 0.0 m/s]
PASS BS9 fishing_weir from the saddle he reads where he is  ['[@interact] Dismount at the fishing weir']
PASS BS11 waterhole at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the waterhole' -> '[@interact] Dismount at the waterhole', 0.0 m/s]
PASS BS9 waterhole from the saddle he reads where he is  ['[@interact] Dismount at the waterhole']
PASS BS11 plague_village at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the plague village' -> '[@interact] Dismount at the plague village', 0.0 m/s]
PASS BS9 plague_village from the saddle he reads where he is  ['[@interact] Dismount at the plague village']
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 29, "dropped": 19, "make_ms_max": 4779.113, "set_ms_max": 98.732, "faces": 46386 }]
test_place_bodies_stand: 28/29 passed
```

**test_place_bodies_stand (same_three_kinds_on_branch)** @ 43c53166 (rc=1, 564 s)
```
FAIL BS3 fishing_weir help done at the thing, and seen  [2.3 m short, '' (his words: 'Lend a hand for a few hours (5 copper)') |  / after dark:  | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 29, "dropped": 19, "make_ms_max": 6277.398, "set_ms_max": 84.799, "faces": 46386 }]
```

test_place_bodies_stand (same_three_kinds_on_branch) @ 43c53166, lines asked for:
```
FAIL BS3 fishing_weir help done at the thing, and seen  [2.3 m short, '' (his words: 'Lend a hand for a few hours (5 copper)') |  / after dark:  | changed false]
PASS BS11 fishing_weir at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the fishing weir' -> '[@interact] Dismount at the fishing weir', 0.0 m/s]
PASS BS9 fishing_weir from the saddle he reads where he is  ['[@interact] Dismount at the fishing weir']
PASS BS11 waterhole at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the waterhole' -> '[@interact] Dismount at the waterhole', 0.0 m/s]
PASS BS9 waterhole from the saddle he reads where he is  ['[@interact] Dismount at the waterhole']
PASS BS11 plague_village at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the plague village' -> '[@interact] Dismount at the plague village', 0.0 m/s]
PASS BS9 plague_village from the saddle he reads where he is  ['[@interact] Dismount at the plague village']
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 29, "dropped": 19, "make_ms_max": 6277.398, "set_ms_max": 84.799, "faces": 46386 }]
test_place_bodies_stand: 28/29 passed
```
