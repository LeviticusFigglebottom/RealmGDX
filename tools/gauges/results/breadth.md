# Gauge: breadth

**Again on d972e8f90c (30 December, evening, six presets at seed 1; tables in `breadth_d972e8f90c.md`): the same world.** Of 26 kinds of thing counted, three cells moved: in the Old Empire five kinds of event are in reach where it was two and one quarrel where it was none; in the Dark Age one shop is out of reach. Still 7 of 11 peoples, every city and capital, 62 of 68 written spells and 52 of 88 kinds of place stand in none of the six countries (each country holds 38 to 47 kinds). What follows is of the morning, on 2d2800f270.

Measured on `claude/cloud-z-r29` 2d2800f270, 30 December 2026: six presets at seed 1 and the Old Empire at seeds 1 to 4, nine worlds, 30 days each, begun as a new player's journey (the near country, the Flagon's own hall). Headless Linux: nothing here is about looks. The run of 23 December (533491564, 28 worlds, the country off and on) is in this file's history.

    python3 tools/gauges/breadth.py --seeds 1-4   this table: 40 minutes with one Godot (a world is four to six minutes while the shipped caches are stale)
    python3 tools/gauges/breadth.py --quick       six presets
    python3 tools/gauges/breadth.py --wide        the wide country beside it
    python3 tools/gauges/breadth.py --self-test   the planted faults

## Against 23 December (the country was off then)
| In reach of a player | 23 December | now |
| --- | --- | --- |
| notices of a month about a town he can go to | 0 or 1 of 15 to 85 | **15 to 17 of 15 to 20 in five presets; 8 of 30 in Daggerfall Classic** |
| kinds of dungeon, of 28 | 1 | 7 to 15 in one world |
| great lords, of 29 | 0 | 6 to 15 |
| kinds of foe, of 108 | 5 or 6 | 30 to 63 |
| places of interest, of 88 kinds | 10 or 11 | 38 to 47 |
| kinds of shop, of 49 | 7 | 11 to 28 |
| peoples, of 11 | 1 | 2 or 3 |
| pairs of presets that are one world under another name | 3 of 15 | none |
| difference between two presets, in what he lives in and does | 20 % | 40 % (two seeds of one preset: 32 %) |

## What stands out
1. **His town still sees little of the world.** Of the things that happen in a month, caravans and feasts come to his own town and hardly anything else: besides them none in four of six worlds, the Dark Age one, Shattered Provinces four (S11).
2. **Seven of eleven peoples stand in none of the nine countries,** and no city or capital does.
3. **Daggerfall Classic shows him 21 notices about towns he cannot go to,** the Dark Age 5, the other four none.
4. **Presets differ by where one can go, not by where one lives:** at one seed the land and the people of his own town are the same in all six.
5. The great lines are offered one every second day in the same order in four of six worlds.

## Two cells the probe had wrong, mended after the run
It said that no key casts a spell of his own: it wrote the spell without learning the school, paying the ink or standing at a table, as the game has asked since 24 December. Mended and tried in one world: written, chosen, cast by the cast key; the planted fault `no_writing` turns it red. It did not know the loom and the wheel. **Crimes: it tries six by hand; the other nine are not measured here.** Killing was played by QA, poaching, picking locks and forbidden casting have suites of their own.

How to read it:
- "In reach" means: with the player's body set down beside the thing, the interact key picks it. Whether he can walk there is not measured. Foes and road encounters are what stands or can be drawn on the roads; offices and rank verbs are what the hall grants once the harness has given him the standing.
- A board quest is in reach when it is among the five the board's card shows and its town is one he can go to.
- The difference between two worlds is 0% when they are equal and 100% when nothing is shared; the total is the plain mean of the rows. Under 15% in what he lives in and does counts as "the same world under another name". That line is ours.

Breadth: 6 presets at seed 1, old_empire at seeds 1-4, 30 days each.

## 1. How many kinds
Each cell: present in the world / in reach as shipped.

| Kind of thing | declared | old_empire | dark_age | free_cities | frontier_colonies | shattered_provinces | daggerfall_classic |
| --- | --- | --- | --- | --- | --- | --- | --- |
| board quests | 14 | 5 / 5 | 6 / 5 | 5 / 5 | 4 / 4 | 6 / 6 | 5 / 4 |
| great quest lines | 12 | 8 / 7 | 8 / 7 | 8 / 8 | 7 / 6 | 8 / 7 | 7 / 7 |
| quarrels and needs | 14 | 4 / 0 | 3 / 1 | 1 / 0 | 2 / 0 | 4 / 2 | 6 / 0 |
| world events | 113 | 7 / 2 | 7 / 3 | 6 / 2 | 8 / 2 | 13 / 6 | 18 / 2 |
| news told | - | 3 / 3 | 4 / 4 | 3 / 3 | 2 / 2 | 5 / 5 | 4 / 4 |
| dungeon kinds | 28 | 17 / 11 | 20 / 13 | 13 / 7 | 19 / 12 | 18 / 11 | 21 / 15 |
| dungeon sizes | 4 | 2 / 2 | 4 / 4 | 3 / 3 | 3 / 2 | 4 / 3 | 4 / 3 |
| bosses | 29 | 17 / 11 | 20 / 13 | 12 / 6 | 19 / 12 | 18 / 11 | 21 / 15 |
| foes | 108 | 58 / 51 | 59 / 48 | 39 / 30 | 60 / 52 | 55 / 48 | 69 / 63 |
| villains | 7 | 3 / 3 | 2 / 1 | 3 / 3 | 3 / 2 | 3 / 2 | 3 / 2 |
| settlement kinds | 7 | 4 / 4 | 3 / 2 | 4 / 3 | 3 / 2 | 4 / 3 | 4 / 3 |
| peoples | 11 | 2 / 2 | 3 / 3 | 3 / 3 | 2 / 2 | 2 / 2 | 3 / 3 |
| governments | 6 | 2 / 1 | 3 / 1 | 2 / 1 | 1 / 0 | 2 / 1 | 3 / 1 |
| ranks | 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 |
| rank verbs | 10 | 10 / 10 | 10 / 10 | 10 / 10 | 10 / 10 | 10 / 10 | 10 / 10 |
| offices held by others | 7 | 5 / 5 | 5 / 5 | 5 / 5 | 5 / 3 | 5 / 5 | 5 / 5 |
| crimes | 15 | 15 / 6 | 15 / 5 | 15 / 6 | 15 / 6 | 15 / 6 | 15 / 6 |
| shops and trades | 49 | 25 / 25 | 11 / 11 | 27 / 27 | 27 / 27 | 25 / 25 | 28 / 28 |
| crafts | 5 | 5 / 5 | 5 / 5 | 5 / 5 | 5 / 5 | 5 / 5 | 5 / 5 |  (mended probe)
| land work | 9 | 9 / 9 | 9 / 9 | 9 / 9 | 9 / 9 | 9 / 9 | 9 / 9 |
| written spells | 68 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 |
| spells of his own making | 49 | 49 / 49 | 49 / 49 | 49 / 49 | 49 / 49 | 49 / 49 | 49 / 49 |  (the cells as the mended probe has them)
| places of interest | 88 | 44 / 44 | 45 / 45 | 38 / 38 | 44 / 44 | 47 / 47 | 46 / 46 |
| road encounters | 16 | 8 / 8 | 10 / 10 | 12 / 12 | 9 / 9 | 10 / 10 | 15 / 15 |

## 2. Which kinds are missing (all runs together)

| Kind of thing | never present in any run | present, never in reach (as shipped) | in reach only in the wide country |
| --- | --- | --- | --- |
| board quests | 8: answer_heresy, break_deadlock, break_siege, clear_threat, fight_fire, seize_opportunity, shape_succession, unmask_plot | - | - |
| great quest lines | - | 4: beams, count, drum, petition | - |
| quarrels and needs | 8: ambition_blocked, fire, heresy, lost_item, opportunity, plot_forming, siege, succession | 3: debt, feud, missing_person | - |
| world events | 89: alliance call, ambition fulfilled, ambition thwarted, annexed, bounty posted, brawl, building burned, building converted, burial, capital moved, colony founded, colony joined, contest won, crafted, debug nudge, deed, drought, duel, election, era began, era ended, execution, execution scheduled, exile, expulsion, faction dissolved, feast sickness, fell in battle, fire contained, fire fought, fire started, firebreak cut, flood, founded, guild schism, harvest, household came, household left, inheritance, injector started ... | 17: army disbanded, army raised, battle, birth, death, debt collected, debt forgiven, famine, feud escalated, married, missing presumed dead, monster raid, price shock, promoted, reconciled, relief, threat escalated | - |
| dungeon kinds | 4: dragon_roost, sewer, siege_tunnel, ziggurat | 1: vault_library | - |
| dungeon sizes | - | - | - |
| bosses | 5: day_keeper, rat_king, roost_dragon, sapper_captain, vault_warden | 1: obsidian_warden | - |
| foes | 29: black_dog, bog_hag, bone_dragon, canyon_wyvern, chalk_giant, crocodile, djinn, harpy, hearth_drake, hyena_spirit, kelpie, kraken_spawn, magma_wyrm, marsh_kelpie, mimic, pike_monster, pirates, rat_king, river_drake, roc, sea_serpent, siren, skeleton_host, storm_eel, swamp_croc, thunderbird, vine_horror, were_jaguar, wind_elemental | 2: lion, obsidian_golem | - |
| villains | 1: outlaw_lord | 1: cult_leader | - |
| settlement kinds | 3: capital, city, metropolis | - | - |
| peoples | 7: canopy_kin, fenfolk, forgefolk, goblin_warren, hedgefolk, steppe_riders, wellfolk | - | - |
| governments | - | 4: chiefdom, colony, free_city, theocracy | - |
| ranks | - | - | - |
| rank verbs | - | - | - |
| offices held by others | 2: official, soldier | - | - |
| crimes | - | not tried by the gauge, 9: Bribe, Desecrate, IllegalCasting, Kill, LockPicked, Plant, Poach, Poison, Threaten | - |
| shops and trades | 16: academy, armourer, bank, barracks, bowyer, cooper, gatehouse, library, lighthouse, mill, money_changer, noble_house, saltworks, shipyard, slum_lodging, theatre | - | - |
| crafts | - (mended probe) | - | - |
| land work | - | - | - |
| written spells | 62: arc_spray, bless_water, blight_breath, brine_lash, call_spring, chain_lightning, charm, clear_air, consecrate, crackle_skin, desecrate, dread, drench, ember_wisp, fire_rune, fireball, flame_gout, flood_rune, forge_breath, frost_mote, frost_seal, frost_touch, gravel_spray, ground_crawler, gust, hearth_aura, heat_metal, holy_sigil, hush, ice_dart, ice_wall, lava_crust, procession, profane_fire_bolt, purge, rain_mantle, raise_remains, rime_path, rot_bolt, rot_moat ... | - | - |
| spells of his own making | - | - (mended probe) | - |
| places of interest | 48: barrow, blight_heart, bone_pit, buried_city, chalk_figure, cliff_dwellings, crypt, dragon_skeleton, drowned_village, execution_block, fishing_weir, floodgate, fossil_bed, geode_grotto, glass_garden, haunted_manor, hot_spring, ice_cave, inverted_waterfall, lava_tube, leper_colony, lighthouse, mausoleum_row, mirage_pool, mirage_shrine, monster_lair, natural_arch, necromancer_tower, obsidian_quarry, ossuary, overgrown_ziggurat, pirate_gibbets, plague_village, salt_pans, sand_swallowed_caravan, shepherd_hut, shipwreck, sinkhole, skyshard_isle, slot_canyon ... | - | - |
| road encounters | 1: looters | - | - |

## 3. World events

| | old_empire | dark_age | free_cities | frontier_colonies | shattered_provinces | daggerfall_classic |
| --- | --- | --- | --- | --- | --- | --- |
| famine, at arrival | 0 | 1 | 0 | 0 | 1 | 2 |
| fire, at arrival | 0 | 0 | 0 | 0 | 0 | 0 |
| ruined town, at arrival | 0 | 0 | 0 | 0 | 0 | 0 |
| siege, at arrival | 0 | 0 | 0 | 0 | 0 | 1 |
| unrest over half, at arrival | 0 | 2 | 0 | 1 | 1 | 8 |
| war, at arrival | 0 | 0 | 0 | 0 | 1 | 1 |
| caravan delayed, in 30 days (in his town) | 70 (17) | 30 (5) | 17 (9) | 23 (6) | 75 (9) | 165 (5) |
| feast, in 30 days (in his town) | 40 (4) | 17 (4) | 14 (4) | 28 (4) | 46 (2) | 84 (5) |
| situation closed, in 30 days (in his town) | 5 (0) | 5 (1) | 2 (0) | 4 (0) | 9 (4) | 39 (0) |
| situation opened, in 30 days (in his town) | 4 (0) | 4 (0) | 2 (0) | 3 (0) | 8 (4) | 36 (0) |
| relief, in 30 days (in his town) | 0 (0) | 10 (0) | 0 (0) | 0 (0) | 4 (0) | 24 (0) |
| threat escalated, in 30 days (in his town) | 0 (0) | 2 (0) | 0 (0) | 0 (0) | 0 (0) | 11 (0) |
| caravan lost, in 30 days (in his town) | 1 (0) | 0 (0) | 2 (0) | 1 (0) | 2 (1) | 6 (0) |
| feud escalated, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 11 (0) |
| caravan recovered, in 30 days (in his town) | 0 (0) | 0 (0) | 2 (0) | 1 (0) | 1 (1) | 6 (0) |
| monster raid, in 30 days (in his town) | 0 (0) | 2 (0) | 0 (0) | 0 (0) | 0 (0) | 3 (0) |
| reconciled, in 30 days (in his town) | 1 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 3 (0) |
| site cleared, in 30 days (in his town) | 1 (0) | 0 (0) | 0 (0) | 0 (0) | 2 (0) | 0 (0) |
| famine, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 3 (0) |
| death, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 1 (0) | 0 (0) | 1 (0) |
| promoted, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 1 (0) | 0 (0) | 1 (0) |
| army raised, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 2 (0) | 0 (0) |
| army disbanded, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 2 (0) | 0 (0) |
| debt collected, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 2 (0) |
| birth, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) | 0 (0) |
| battle, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) | 0 (0) |
| missing presumed dead, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) | 0 (0) |
| price shock, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) |
| married, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) |
| debt forgiven, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) |
| told to him in 30 days | CaravanArrived 22, CaravanRoad 16, TaxCollector 5 | CaravanArrived 20, CaravanRoad 5, TaxCollector 5, Refugees 1 | CaravanArrived 37, CaravanRoad 10, TaxCollector 5 | CaravanArrived 20, CaravanRoad 6 | CaravanArrived 37, CaravanRoad 10, TaxCollector 5, Refugees 1, Toll 1 | CaravanArrived 39, CaravanRoad 5, TaxCollector 5, Refugees 4 |

## 4. Quests

| | old_empire | dark_age | free_cities | frontier_colonies | shattered_provinces | daggerfall_classic |
| --- | --- | --- | --- | --- | --- | --- |
| posted on the board in 30 days, as shipped | 17 | 20 | 16 | 15 | 17 | 30 |
| of these, posted by the beat engine (m5), as shipped | 6 | 6 | 6 | 5 | 6 | 5 |
| of these, about a town he can go to | 17 | 15 | 16 | 15 | 17 | 8 |
| shown to him about a town he cannot go to | 0 | 5 | 0 | 0 | 0 | 21 |
| day each great line is offered (he declines each) | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 | halls 0, past 2, crown 4, war 6, below 8, guilds 10, faith 12, wild 14 | past 0, war 2, below 4, guilds 6, faith 8, wild 10 | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 |

## 5. How different two worlds are

| Share that changes between two worlds (mean over pairs) | six presets, as shipped | 4 seeds, as shipped |
| --- | --- | --- |
| the land he walks | 0% | 100% |
| the people of his town | 0% | 7% |
| his town (people, size, rule) | 50% | 25% |
| towns he can go to | 84% | 92% |
| shops | 40% | 36% |
| places of interest | 49% | 43% |
| dungeons to go into | 53% | 53% |
| foes | 45% | 40% |
| road encounters | 27% | 7% |
| villains, by kind | 55% | 0% |
| great lines, first day | 33% | 0% |
| first day's offers, by kind | 46% | 33% |
| quarrels of his town | 33% | 0% |
| prices | 53% | 45% |
| wars, sieges, famines at arrival | 39% | 0% |
| name: realm and ruler | 100% | 100% |
| name: villains' names | 100% | 100% |
| name: first day's offers, by title | 89% | 73% |
| name: who brings the first story | 100% | 100% |
| **ALL THAT HE LIVES IN AND DOES** | **40%** | **32%** |
| **ALL THE NAMES** | **97%** | **93%** |

## 6. The same world under another name

Presets, as shipped: 0 of 15 pairs are the same world, by content or by all but the names.

Different:
- old_empire and dark_age: different (what he lives in and does 45% different, names 96%)
- old_empire and free_cities: different (what he lives in and does 45% different, names 100%)
- old_empire and frontier_colonies: different (what he lives in and does 28% different, names 85%)
- old_empire and shattered_provinces: different (what he lives in and does 29% different, names 97%)
- old_empire and daggerfall_classic: different (what he lives in and does 30% different, names 97%)
- dark_age and free_cities: different (what he lives in and does 59% different, names 96%)
- dark_age and frontier_colonies: different (what he lives in and does 38% different, names 96%)
- dark_age and shattered_provinces: different (what he lives in and does 41% different, names 100%)
- dark_age and daggerfall_classic: different (what he lives in and does 44% different, names 100%)
- free_cities and frontier_colonies: different (what he lives in and does 50% different, names 100%)
- free_cities and shattered_provinces: different (what he lives in and does 50% different, names 100%)
- free_cities and daggerfall_classic: different (what he lives in and does 49% different, names 100%)
- frontier_colonies and shattered_provinces: different (what he lives in and does 28% different, names 97%)
- frontier_colonies and daggerfall_classic: different (what he lives in and does 36% different, names 97%)
- shattered_provinces and daggerfall_classic: different (what he lives in and does 34% different, names 97%)

Seeds of old_empire, as shipped: 0 of 6 pairs are the same world, by content or by all but the names.

Different:
- seed 1 and seed 2: different (what he lives in and does 35% different, names 96%)
- seed 1 and seed 3: different (what he lives in and does 33% different, names 92%)
- seed 1 and seed 4: different (what he lives in and does 26% different, names 92%)
- seed 2 and seed 3: different (what he lives in and does 37% different, names 92%)
- seed 2 and seed 4: different (what he lives in and does 32% different, names 96%)
- seed 3 and seed 4: different (what he lives in and does 29% different, names 92%)
