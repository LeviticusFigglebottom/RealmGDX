# Result 0101_132555_dungeons-moments4_gt3 (FINAL, 15:38 UTC, by GT3)
- branch: claude/prod-dungeons-lords @ 3f15a77ef; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL, 15:40 UTC.** GREEN: loads, db_posts, loot_rules, loot_ten, bosses_unit, the graves played (21 of 21). RED: site_moments MO4, the gallery GG3/GG4, the water WG1/WP1/WG2, site_deal SD2/SD6/SP1. No script error in any. The table of places stands at the end.

**Taken by GT3, the whole list, on 3f15a77efc: test_every_script_loads test_site_moments test_site_moments_played__kinds_graves test_site_moments_played__kinds_gallery test_site_moments_played__kinds_water test_db_posts test_db_loot_rules test_db_loot_ten test_site_deal test_db_bosses_unit places_table.**

**No SCRIPT ERROR in the loads, test_db_posts (both green) and test_site_moments.**

**test_site_moments RED in MO4 alone (6 of 7):** "an older country has none; what is dealt goes through a save". The row joins two things and does not print which failed. GT3 reads it so, not proved by a run: `kept` compares `JSON.stringify(JSON.parse_string(JSON.stringify(m)))` with `JSON.stringify(m)`. JSON knows no whole numbers, so each int of `m` comes back a float and is written `1.0` instead of `1`; with one int in the moment the two can never be alike. Then it is the row, unless the game itself compares these numbers by type after a load. Two rows instead of one would tell it from the older country.

**The gallery played (kinds=gallery), no SCRIPT ERROR, 11 of 17, RED in GG3 and GG4, each in all three ways (behind, walk, strike), by one and the same thing: THE RUBBLE DOES NOT STOP HIM.** The rows want his body to stay before it (`stuck` below -RUN/2), and it reads 36, which GP1 gives as the whole way through ("36 of 36"). So he walks through the fallen roof, before the save and after it. The rest of both rows holds as far as it is printed: a way round is found (40 to 42 m) and the way out is open (101 to 236 cells). Green: the sign is read, the roof groans 2.2 to 2.9 s and comes down, he stands beside it alive, and a strike brings it down where it does not fall by itself.
```
[FAIL] GG3 behind: he does not pass (36), the way round is 42 m, and the way out is open -- round 137, out 101
[FAIL] GG4 behind: loaded, it lies there -- 36
[FAIL] GG3 walk: he does not pass (36), the way round is 41 m, and the way out is open -- round 140, out 236
[FAIL] GG4 walk: loaded, it lies there -- 36
[FAIL] GG3 strike: he does not pass (36), the way round is 40 m, and the way out is open -- round 133, out 133
[FAIL] GG4 strike: loaded, it lies there -- 36
```

**The water played (kinds=water), no SCRIPT ERROR, 7 of 13. Three things, as GT3 reads the rows:**
1. **The gift can be taken from the floor, without the water** (WP1 wheel, plate): he stands 2.0 m under the ledge, and the row can only be red because the key already offers to take it there. The prompt reaches through the height.
2. **The water does not carry him up** (WG2 wheel, plate): the water stands at 2.0 m, he is still 1.70 m under the ledge, and takes the gift from there.
3. **The sign is not read** at the wheel and at the low water (WG1: `false`); at the plate it is. What the thing says it does is right in all three.
```
  [FAIL] WG1 wheel: the sign is read, and the thing says what it does -- false | [@interact] Turn the wheel. (The dark line on the walls says how high the water will stand.) | 0.0
  [FAIL] WP1 wheel: without the water he does not get up there -- 2.0 under it
  [FAIL] WG2 wheel: the water carries him up, and he is on the ledge -- 1.70 under it, water 2.0, [@interact] Take The Tide-Warden's Blade
  [FAIL] WP1 plate: without the water he does not get up there -- 2.0 under it
  [FAIL] WG2 plate: the water carries him up, and he is on the ledge -- 1.70 under it, water 2.0, [@interact] Take The Long Eel-Spear
  [FAIL] WG1 low: the sign is read, and the thing says what it does -- false | [@interact] Turn the wheel and let the water out. (What lies on the bottom will lie dry.) | 2.0
SUMMARY: 7/13 PASS, 6 FAIL
```

**The graves played (kinds=graves): GREEN, 21 of 21.** test_db_loot_rules, test_db_loot_ten GREEN.

**test_site_deal RED in SD2, SD6 and SP1 (6 of 9), whole:**
```
  [FAIL] SD2 6 places have a lord of their own dealt, and he stands there -- []
  [FAIL] SD6 22 great rooms are built as they were dealt, and told -- [[1, "site_1", "blight", { &"room": "L0R02", &"purpose": "buried_house", &"of": "blight", &"why": "" }, "blight_buried_house", "ok", "buried_house", "It smells sweet in here, like "], [1, "site_4", "haunted_manor", { &"room": "L0R02", &"purpose": "ballroom", &"of": "haunted_manor", &"why": "" }, "manor_ballroom", "ok", "ballroom", "You smell rose water, and unde"], [1, "site_5", "blight", { &"room": "L0R04", &"purpose": "mass_grave", &"of": "catacomb", &"why": "The first who died of it were buried all together, and it grew out of that grave." }, "catacomb_saint_crypt", "under", "mass_grave", "They buried so many here at on"], [1, "site_9", "sunken_temple", { &"room": "L2R02", &"purpose": "mirror_pool", &"of": "sunken_temple", &"why": "" }, "shared_mess_hall", "ok", "mirror_pool", "It smells like a wet whetstone"], [1, "site_10", "dragon_roost", { &"room": "L0R02", &"purpose": "burnt_army
  [FAIL] SP1 planted: nothing is dealt, and SD1 is red -- []
SUMMARY: 6 PASS, 3 FAIL
```
SP1 is the planted fault: with nothing dealt SD1 stays green all the same, so today SD1 would not notice. Not run on an older commit.

**places_table on 3f15a77efc, six worlds, seeds 1 and 2: 469 places, 8 pairs told alike. The table and the list, whole:**

| world, seed | places | kinds | lords | most of one kind | most of one lord | pairs of a kind | alike |
|---|---|---|---|---|---|---|---|
| old_empire 1 | 36 | 20 | 22 | mine 6 | bone_lich 3 | 31 | 0 |
| old_empire 2 | 40 | 21 | 24 | mine 5 | bone_lich 3 | 35 | 0 |
| shattered_provinces 1 | 38 | 19 | 23 | barrow 8 | bone_lich 5 | 47 | 2 |
| shattered_provinces 2 | 40 | 21 | 25 | mine 5 | bandit_captain 3 | 35 | 1 |
| frontier_colonies 1 | 40 | 18 | 23 | barrow 7 | bog_hag 4 | 51 | 0 |
| frontier_colonies 2 | 35 | 18 | 19 | cult_shrine 6 | naga_oracle 3 | 39 | 2 |
| free_cities 1 | 40 | 19 | 23 | barrow 4 | ember_wyrm 3 | 31 | 1 |
| free_cities 2 | 40 | 22 | 25 | barrow 4 | thorn_queen 3 | 26 | 0 |
| dark_age 1 | 40 | 15 | 19 | ice_cavern 8 | bone_lich 4 | 78 | 1 |
| dark_age 2 | 40 | 16 | 20 | barrow 7 | den_mother 5 | 62 | 0 |
| daggerfall_classic 1 | 40 | 20 | 23 | barrow 9 | barrow_king 4 | 59 | 1 |
| daggerfall_classic 2 | 40 | 20 | 22 | cult_shrine 5 | bone_lich 3 | 38 | 0 |

What pairs of a kind share: {'lord': 163, 'ending': 163, 'moment': 82, 'rooms': 62, 'layout': 59, 'mouth': 58, 'great room': 50, 'thing of its own': 39, 'locks': 26}

Alike (5 of 9 or more):
- shattered_provinces 2: mine site_32 and site_34: lord, ending, layout, rooms, mouth, locks
- frontier_colonies 2: blight site_3 and site_22: lord, ending, layout, rooms, mouth, locks
- shattered_provinces 1: ice_cavern site_7 and site_34: moment, layout, rooms, great room, mouth
- shattered_provinces 1: barrow site_35 and site_36: lord, ending, layout, rooms, locks
- frontier_colonies 2: mine site_27 and site_32: lord, ending, layout, rooms, mouth
- free_cities 1: lava_depth site_1 and site_18: lord, ending, rooms, mouth, locks
- dark_age 1: ice_cavern site_15 and site_20: moment, layout, rooms, great room, mouth
- daggerfall_classic 1: haunted_manor site_9 and site_23: lord, ending, layout, mouth, locks

| kind | places | lords | great rooms | things of their own | mouths | ways out | rewards of the lord |
|---|---|---|---|---|---|---|---|
| barrow | 62 | barrow_king 28, bone_lich 21, den_mother 13 | horse_burial 26, ship_burial 16, - 12, processional 10, ancestor_court 6, collapsed_gallery 3 (+2) | 9 | barrow_mound 62 | bar 35, none 15, hoist 12 | 6 |
| beast_nest | 14 | deep_serpent 6, den_mother 5, pillar_troll 3 | killing_ring 16, bone_field 2, collapsed_gallery 2, mushroom_court 1 | 4 | nest_hole 14 | climb 8, none 6 | 2 |
| blight | 22 | blight_source 19, bog_hag 2, cult_hierophant 1 | buried_house 20, mass_grave 7, rat_court 1 | 6 | blight_crater 22 | none 14, tunnel 8 | 6 |
| catacomb | 11 | cult_hierophant 9, barrow_king 2 | bone_chapel 10, mass_grave 3, ritual_circle 1, waterfall 1, underground_lake 1 | 6 | bone_chapel 7, manor_steps 4 | well 8, none 3 | 3 |
| cave | 13 | deep_serpent 8, pillar_troll 3, goblin_warchief 2 | underground_lake 14, chasm 7, smugglers_dock 2 | 7 | cave_mouth 13 | climb 10, none 2, barred 1 | 3 |
| crypt | 25 | house_founder 21, grey_lady 3, bone_lich 1 | ancestor_court 24, processional_way 4, bone_chapel 2, yard 1, ballroom 1 | 7 | mausoleum_door 16, manor_steps 6, buried_street 2, bone_chapel 1 | hoist 10, bar 8, none 7 | 6 |
| cult_shrine | 45 | naga_oracle 21, bog_hag 11, bone_lich 7, cult_hierophant 6 | sacrifice_pit 35, ritual_circle 12, bone_chapel 5, processional_cloister 3, flooded_sump 2, waterfall 1 (+1) | 8 | altar_ring 45 | bar 30, none 15 | 7 |
| delve_hold | 14 | forge_thrall 14 | great_forge 13, chasm_bridge 2 | 2 | mine_adit 12, body 2 | lift 13, none 1 | 7 |
| dragon_roost | 12 | roost_dragon 12 | burnt_army 14, ransom_cell 2, yard 1 | 4 | roost_ledge 10, sink_pit 1, lava_tube_mouth 1 | descent 12 | 4 |
| fey_hollow | 14 | thorn_queen 14 | midnight_banquet 14, ballroom 1 | 4 | root_door 11, sink_pit 3 | ring 10, none 3, barred 1 | 6 |
| flooded_depth | 5 | flood_spirit 5 | waterfall 6, drowned_village 1 | 3 | sink_pit 5 | river 3, none 2 | 3 |
| geode | 14 | singing_drake 14 | standing_crystal 20 | 5 | geode_mouth 14 | none 8, climb 6 | 5 |
| haunted_manor | 11 | grey_lady 11 | ballroom 7, long_gallery 6, reading_dome 5, feast_hall 1 | 6 | manor_steps 11 | none 6, bar 5 | 6 |
| ice_cavern | 39 | rime_wight 20, obsidian_warden 11, den_mother 8 | ice_bound_ship 44, chasm 10, bone_field 8 | 7 | ice_mouth 39 | slide 24, none 13, barred 2 | 2 |
| insect_hive | 7 | hive_queen 7 | great_comb 8, buried_house 1, yard 1 | 3 | hive_mound 6, sink_pit 1 | none 4, breach 3 | 4 |
| lair | 12 | basilisk 9, pillar_troll 2, deep_serpent 1 | bone_field 9, killing_ring 2, slave_pen 1, chasm 1, feast_hall 1 | 6 | lair_mouth 12 | none 7, tunnel 5 | 2 |
| lava_depth | 3 | ember_wyrm 3 | lava_fall 2, ancient_forge 1, burnt_army 1 | 3 | lava_tube_mouth 3 | none 2, updraft 1 | 6 |
| mine | 60 | bandit_captain 24, goblin_warchief 21, pillar_troll 15 | flooded_sump 43, collapsed_gallery 23, slave_pen 13, chasm 9, standing_crystal 5, underground_lake 2 (+1) | 8 | mine_adit 60 | lift 39, none 21 | 3 |
| oubliette | 9 | gaoler 8, rat_king 1 | gallows_yard 11, rat_court 1, underground_lake 1 | 5 | tower_door 5, manor_steps 4 | tunnel 5, none 4 | 3 |
| ruin_hideout | 6 | bandit_captain 5, cult_hierophant 1 | ransom_cell 6, feast_hall 2, yard 1 | 4 | tower_door 4, manor_steps 2 | tunnel 4, none 2 | 3 |
| smugglers_cove | 13 | smuggler_queen 13 | wreck_berth 13 | 2 | sink_pit 7, sea_cave_mouth 6 | boat 11, none 2 | 3 |
| spire | 21 | bone_lich 9, obsidian_warden 9, cult_hierophant 3 | orrery_hall 20, ritual_circle 10, reading_dome 1 | 8 | black_tower 13, tower_door 8 | none 13, descent 8 | 8 |
| sunken_temple | 18 | bog_hag 11, deep_serpent 4, flood_spirit 3 | mirror_pool 14, colonnade 14, inner_sanctum 1, drowned_village 1 | 9 | temple_steps 16, buried_street 1, sink_pit 1 | water 12, none 6 | 6 |
| vault_library | 3 | obsidian_warden 3 | reading_dome 5 | 2 | tower_door 3 | none 2, lift 1 | 4 |
| warren | 10 | rat_king 7, goblin_warchief 3 | mushroom_court 12, underground_lake 1 | 5 | warren_hole 10 | tunnel 6, none 3, barred 1 | 3 |
| ziggurat | 6 | day_keeper 5, naga_oracle 1 | star_shaft 6, great_stair 3, colonnade 1, bone_field 1 | 3 | ziggurat_door 6 | shaft 6 | 6 |

7 pass, 4 not; SCRIPT ERROR lines 0; leaks at exit: test_site_moments_played_kinds_gallery, test_site_moments_played_kinds_graves, test_site_moments_played_kinds_water

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| places_table | PASS | 1042 | 3.8 | 1 |
| test_db_bosses_unit | PASS | 77 | 3.5 | 1 |
| test_db_loot_rules | PASS | 51 | 3.5 | 1 |
| test_db_loot_ten | PASS | 112 | 3.3 | 1 |
| test_db_posts | PASS | 819 | 4.5 | 2 |
| test_every_script_loads | PASS | 155 | 3.5 | 2 |
| test_site_deal | **red** | 69 | 3.4 | 1 |
| test_site_moments | **red** | 161 | 4.2 | 2 |
| test_site_moments_played_kinds_gallery | **red** | 471 | 5.5 | 2 |
| test_site_moments_played_kinds_graves | PASS | 618 | 5.4 | 1 |
| test_site_moments_played_kinds_water | **red** | 500 | 5.4 | 2 |

test_site_deal:
```
  [FAIL] SD2 6 places have a lord of their own dealt, and he stands there -- []
  [FAIL] SD6 22 great rooms are built as they were dealt, and told -- [[1, "site_1", "blight", { &"room": "L0R02", &"purpose": "buried_house", &"of": "blight", &"why": "" }, "blight_buried_house", "ok", "buried_house", "It smells sweet in here, like "], [1, "site_4", "haunted_manor", { &"room": "L0R02", &"purpose": "ballroom", &"of": "haunted_manor", &"why": "" }, "manor_ballroom", "ok", "ballroom
  [FAIL] SP1 planted: nothing is dealt, and SD1 is red -- []
SUMMARY: 6 PASS, 3 FAIL
```

test_site_moments:
```
  [FAIL] MO4 an older country has none; what is dealt goes through a save
SUMMARY: 6/7 PASS, 1 FAIL
```

test_site_moments_played_kinds_gallery:
```
  [FAIL] GG3 behind: he does not pass (36), the way round is 42 m, and the way out is open -- round 137, out 101
  [FAIL] GG4 behind: loaded, it lies there -- 36
  [FAIL] GG3 walk: he does not pass (36), the way round is 41 m, and the way out is open -- round 140, out 236
  [FAIL] GG4 walk: loaded, it lies there -- 36
  [FAIL] GG3 strike: he does not pass (36), the way round is 40 m, and the way out is open -- round 133, out 133
  [FAIL] GG4 strike: loaded, it lies there -- 36
SUMMARY: 11/17 PASS, 6 FAIL
```

test_site_moments_played_kinds_water:
```
  [FAIL] WG1 wheel: the sign is read, and the thing says what it does -- false | [@interact] Turn the wheel. (The dark line on the walls says how high the water will stand.) | 0.0
  [FAIL] WP1 wheel: without the water he does not get up there -- 2.0 under it
  [FAIL] WG2 wheel: the water carries him up, and he is on the ledge -- 1.70 under it, water 2.0, [@interact] Take The Tide-Warden's Blade
  [FAIL] WP1 plate: without the water he does not get up there -- 2.0 under it
  [FAIL] WG2 plate: the water carries him up, and he is on the ledge -- 1.70 under it, water 2.0, [@interact] Take The Long Eel-Spear
  [FAIL] WG1 low: the sign is read, and the thing says what it does -- false | [@interact] Turn the wheel and let the water out. (What lies on the bottom will lie dry.) | 2.0
SUMMARY: 7/13 PASS, 6 FAIL
```
