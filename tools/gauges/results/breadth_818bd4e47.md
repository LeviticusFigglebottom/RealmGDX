# Gauge: breadth, counted again on 818bd4e47

Measured 23 December 2026 on `claude/one` 818bd4e47 by `python3 tools/gauges/breadth.py --quick`: six presets, seed 1, country off, one Godot at a time, about ten minutes. How to read it, the ten seeds and the country switched on: `breadth.md` (533491564, not measured again).

**Against 533491564 and 022f03905 nothing went down, and nothing in reach went up.** The great gains of this tree (war, quarrels, families, all played by QA) are ways to act, and this table counts kinds of things.

**Two faults of the gauge itself, found and mended on the way:**
- It looked for the Barrow at the green in the village; the way down is the archway on the hill since fc69e230c. It said that no dungeon at all was in reach.
- It committed each crime once. Since X's repair every deed has its own throw for being seen, so a crime could be missed by chance (desecration, in two presets). It tries six times now.

Breadth: 6 presets at seed 1, old_empire at seeds 1-1, 30 days each.

## 1. How many kinds
Each cell: present in the world / in reach as shipped (country off).

| Kind of thing | declared | old_empire | dark_age | free_cities | frontier_colonies | shattered_provinces | daggerfall_classic |
| --- | --- | --- | --- | --- | --- | --- | --- |
| board quests | 14 | 11 / 1 | 12 / 1 | 11 / 0 | 12 / 0 | 12 / 1 | 12 / 0 |
| great quest lines | 7 | 7 / 7 | 7 / 7 | 7 / 7 | 6 / 6 | 7 / 7 | 7 / 7 |
| quarrels and needs | 14 | 3 / 1 | 2 / 1 | 1 / 0 | 1 / 0 | 4 / 1 | 6 / 0 |
| world events | 104 | 7 / 3 | 5 / 2 | 4 / 0 | 6 / 1 | 13 / 2 | 15 / 0 |
| news told | - | 6 / 6 | 3 / 3 | 3 / 3 | 2 / 2 | 6 / 6 | 6 / 6 |
| dungeon kinds | 25 | 10 / 1 | 11 / 1 | 9 / 1 | 13 / 1 | 12 / 1 | 15 / 1 |
| dungeon sizes | 4 | 3 / 1 | 3 / 1 | 3 / 1 | 3 / 1 | 3 / 1 | 4 / 1 |
| bosses | 26 | 9 / 0 | 10 / 0 | 8 / 0 | 12 / 0 | 11 / 0 | 14 / 0 |
| foes | 107 | 28 / 5 | 30 / 6 | 29 / 6 | 34 / 6 | 30 / 5 | 31 / 6 |
| villains | 5 | 3 / 2 | 3 / 1 | 3 / 2 | 3 / 1 | 3 / 2 | 3 / 1 |
| settlement kinds | 7 | 4 / 1 | 3 / 1 | 4 / 1 | 3 / 1 | 4 / 1 | 4 / 1 |
| peoples | 11 | 3 / 1 | 3 / 1 | 3 / 1 | 3 / 1 | 3 / 1 | 3 / 1 |
| governments | 6 | 1 / 1 | 1 / 1 | 2 / 1 | 1 / 0 | 1 / 1 | 1 / 1 |
| ranks | 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 |
| rank verbs | 8 | 8 / 8 | 8 / 8 | 8 / 8 | 8 / 8 | 8 / 8 | 8 / 8 |
| offices held by others | 7 | 5 / 3 | 5 / 5 | 5 / 5 | 5 / 3 | 5 / 5 | 5 / 5 |
| crimes | 14 | 14 / 5 | 14 / 5 | 14 / 5 | 14 / 5 | 14 / 5 | 14 / 5 |
| shops and trades | 49 | 7 / 7 | 7 / 7 | 7 / 7 | 7 / 7 | 7 / 7 | 7 / 7 |
| crafts | 3 | 3 / 3 | 3 / 3 | 3 / 3 | 3 / 3 | 3 / 3 | 3 / 3 |
| land work | 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 |
| written spells | 68 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 | 6 / 6 |
| spells of his own making | 49 | 49 / 0 | 49 / 0 | 49 / 0 | 49 / 0 | 49 / 0 | 49 / 0 |
| places of interest | 88 | 10 / 10 | 11 / 11 | 11 / 11 | 11 / 11 | 10 / 10 | 10 / 10 |
| road encounters | 13 | 10 / 10 | 11 / 11 | 10 / 10 | 10 / 10 | 11 / 11 | 11 / 11 |

## 2. Which kinds are missing (all runs together)

| Kind of thing | never present in any run | present, never in reach (country off) | in reach only with the country on |
| --- | --- | --- | --- |
| board quests | 2: fight_fire, seize_opportunity | 10: answer_heresy, break_deadlock, break_siege, clear_threat, end_feud, find_missing, recover_heirloom, settle_debt, shape_succession, unmask_plot | - |
| great quest lines | - | - | - |
| quarrels and needs | 8: ambition_blocked, fire, heresy, lost_item, opportunity, plot_forming, siege, succession | 4: debt, feud, missing_person, threat | - |
| world events | 84: alliance call, ambition fulfilled, ambition thwarted, annexed, birth, bounty posted, brawl, building burned, building converted, burial, capital moved, colony founded, colony joined, contest won, crafted, debug nudge, deed, drought, duel, election, era began, era ended, execution, execution scheduled, exile, expulsion, faction dissolved, feast, feast sickness, fell in battle, fire contained, fire fought, fire started, firebreak cut, flood, founded, guild schism, harvest, inheritance, injector started ... | 17: army disbanded, army raised, battle, caravan lost, caravan recovered, death, debt collected, debt forgiven, famine, feud escalated, married, missing presumed dead, promoted, reconciled, settlement captured, site cleared, threat escalated | - |
| dungeon kinds | 8: cult_shrine, dragon_roost, flooded_depth, ice_cavern, lava_depth, sewer, smugglers_cove, sunken_temple | 16: beast_nest, catacomb, cave, crypt, delve_hold, fey_hollow, haunted_manor, insect_hive, lair, mine, oubliette, ruin_hideout, siege_tunnel, spire, vault_library, warren | - |
| dungeon sizes | - | 3: deep_delve, delve, den | - |
| bosses | 10: barrow_king, bog_hag, ember_wyrm, flood_spirit, naga_oracle, rat_king, rime_wight, roost_dragon, smuggler_queen, vault_warden | 16: bandit_captain, basilisk, bone_lich, cult_hierophant, deep_serpent, den_mother, forge_thrall, gaoler, goblin_warchief, grey_lady, hive_queen, house_founder, obsidian_warden, pillar_troll, sapper_captain, thorn_queen | - |
| foes | 67: arcane_wisp, ash_ghoul, barrow_wight, black_dog, blight_hound, bog_hag, bone_dragon, canyon_wyvern, centaur_band, chalk_giant, crocodile, crow_murder, djinn, draugr, fire_elemental, flood_spirit, frost_giant, frost_wyrm, giant_termite, gloom_moth, grave_robbers, griffin, hag, harpy, hearth_drake, hyena_spirit, ice_wight, kelpie, kraken_spawn, kurgan_guardian, magma_wyrm, mammoth_revenant, marsh_kelpie, mimic, mummy, myconid, naga, ooze, pike_monster, pirates ... | 34: basilisk, bat_swarm, bog_body, carrion_hound, cave_bear, cave_troll, crystal_golem, deserters, dire_boar, drowned_dead, echo_spirit, ettercap, ghoul, giant_leech, giant_rat, giant_serpent, green_man, hedge_goblin, hill_troll, huldra, leshy, lich, lion, moor_hound, nixie, obsidian_golem, raiders, restless_ghost, revenant_soldier, sand_wyrm, serpent_cult, tyrant_guard, wasp_queen, werewolf | - |
| villains | 1: outlaw_lord | 2: cult_leader, usurper | - |
| settlement kinds | 3: capital, city, metropolis | 2: farmstead, hamlet | - |
| peoples | 8: canopy_kin, clanfolk, forgefolk, goblin_warren, hedgefolk, imperial, steppe_riders, wellfolk | 2: fenfolk, fjordfolk | - |
| governments | 3: chiefdom, council, theocracy | 2: colony, free_city | - |
| ranks | - | - | - |
| rank verbs | - | - | - |
| offices held by others | 2: official, soldier | - | - |
| crimes | - | 9: Bribe, Desecrate, Kill, LockPicked, Pickpocket, Plant, Poach, Poison, Threaten | - |
| shops and trades | 42: academy, alchemist, apothecary, arena, armourer, bank, barracks, bathhouse, bowyer, brewery, charcoal_burner, churchyard, cookshop, cooper, courthouse, gaming_house, gaol, gatehouse, glassblower, goldsmith, guildhall, hospital, library, lighthouse, market_hall, mill, money_changer, noble_house, pawnbroker, potter, quarry, saltworks, sawmill, shipyard, slum_lodging, tailor, tannery, tavern, theatre, town_hall ... | - | - |
| crafts | - | - | - |
| land work | - | - | - |
| written spells | 62: arc_spray, bless_water, blight_breath, brine_lash, call_spring, chain_lightning, charm, clear_air, consecrate, crackle_skin, desecrate, dread, drench, ember_wisp, fire_rune, fireball, flame_gout, flood_rune, forge_breath, frost_mote, frost_seal, frost_touch, gravel_spray, ground_crawler, gust, hearth_aura, heat_metal, holy_sigil, hush, ice_dart, ice_wall, lava_crust, procession, profane_fire_bolt, purge, rain_mantle, raise_remains, rime_path, rot_bolt, rot_moat ... | - | - |
| spells of his own making | - | all 49 (he can write them, no key casts them) | - |
| places of interest | 75: abandoned_mine, barrow, beehive_garden, blight_heart, bog_body_site, bone_pit, buried_city, caravanserai, chalk_figure, charcoal_burners_clearing, cliff_dwellings, dragon_skeleton, drowned_village, execution_block, fishing_weir, floodgate, fossil_bed, frozen_ship, geode_grotto, giant_grave, giant_tree, gibbet_cage, glass_garden, hanging_tree, haunted_manor, hillfort, hot_spring, hunting_lodge, ice_cave, ice_shrine, inverted_waterfall, kurgan, lava_tube, leper_colony, lighthouse, mammoth_graveyard, mausoleum_row, mirage_pool, mirage_shrine, monster_lair ... | - | - |
| road encounters | 1: deserters | - | - |

## 3. World events

| | old_empire | dark_age | free_cities | frontier_colonies | shattered_provinces | daggerfall_classic |
| --- | --- | --- | --- | --- | --- | --- |
| famine, at arrival | 11 | 4 | 0 | 0 | 9 | 23 |
| fire, at arrival | 0 | 0 | 0 | 0 | 0 | 0 |
| ruined town, at arrival | 0 | 0 | 0 | 0 | 0 | 0 |
| siege, at arrival | 0 | 0 | 0 | 0 | 3 | 0 |
| unrest over half, at arrival | 13 | 6 | 0 | 0 | 10 | 23 |
| war, at arrival | 0 | 0 | 0 | 0 | 3 | 0 |
| caravan delayed, in 30 days (in his town) | 33 (1) | 12 (2) | 13 (0) | 10 (1) | 36 (0) | 87 (0) |
| situation opened, in 30 days (in his town) | 23 (1) | 12 (0) | 2 (0) | 1 (0) | 15 (1) | 59 (0) |
| situation closed, in 30 days (in his town) | 18 (1) | 13 (1) | 2 (0) | 1 (0) | 14 (1) | 58 (0) |
| caravan lost, in 30 days (in his town) | 2 (0) | 1 (0) | 2 (0) | 0 (0) | 1 (0) | 1 (0) |
| threat escalated, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 7 (0) |
| caravan recovered, in 30 days (in his town) | 1 (0) | 1 (0) | 0 (0) | 0 (0) | 1 (0) | 2 (0) |
| missing presumed dead, in 30 days (in his town) | 1 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) | 2 (0) |
| site cleared, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) | 3 (0) |
| death, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 1 (0) | 1 (0) | 1 (0) |
| promoted, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 1 (0) | 1 (0) | 1 (0) |
| reconciled, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 1 (0) | 0 (0) | 2 (0) |
| army disbanded, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 3 (0) | 0 (0) |
| army raised, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 2 (0) | 0 (0) |
| battle, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 2 (0) | 0 (0) |
| debt forgiven, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 2 (0) |
| famine, in 30 days (in his town) | 1 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) |
| settlement captured, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) | 0 (0) |
| debt collected, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) |
| feud escalated, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) |
| married, in 30 days (in his town) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) |
| told to him in 30 days | CaravanArrived 24, TaxCollector 10, CaravanRoad 3, Refugees 3, SpellDiscovered 2, Toll 1 | CaravanArrived 29, TaxCollector 10, CaravanRoad 5 | CaravanArrived 47, TaxCollector 10, CaravanRoad 5 | CaravanArrived 28, CaravanRoad 2 | CaravanArrived 11, TaxCollector 10, Refugees 6, SpellDiscovered 5, CaravanRoad 3, Toll 1 | CaravanArrived 34, TaxCollector 10, Refugees 3, SpellDiscovered 2, CaravanRoad 1, Toll 1 |

## 4. Quests

| | old_empire | dark_age | free_cities | frontier_colonies | shattered_provinces | daggerfall_classic |
| --- | --- | --- | --- | --- | --- | --- |
| posted on the board in 30 days, country off | 37 | 30 | 16 | 15 | 35 | 84 |
| of these, posted by the beat engine (m5), country off | 13 | 14 | 14 | 14 | 15 | 14 |
| of these, about a town he can go to | 1 | 1 | 0 | 0 | 1 | 0 |
| shown to him about a town he cannot go to | 31 | 26 | 16 | 15 | 27 | 66 |
| day each great line is offered (he declines each) | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 | past 0, war 2, below 4, guilds 6, faith 8, wild 10 | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 |

## 5. How different two worlds are

| Share that changes between two worlds (mean over pairs) | six presets, country off |
| --- | --- |
| the land he walks | 0% |
| the people of his town | 0% |
| his town (people, size, rule) | 38% |
| towns he can go to | 0% |
| shops | 0% |
| places of interest | 18% |
| dungeons to go into | 0% |
| foes | 9% |
| road encounters | 12% |
| villains, by kind | 37% |
| great lines, first day | 0% |
| first day's offers, by kind | 76% |
| quarrels of his town | 33% |
| prices | 35% |
| wars, sieges, famines at arrival | 40% |
| name: realm and ruler | 33% |
| name: villains' names | 87% |
| name: first day's offers, by title | 89% |
| name: who brings the first story | 60% |
| **ALL THAT HE LIVES IN AND DOES** | **20%** |
| **ALL THE NAMES** | **67%** |

## 6. The same world under another name

Presets, country off: 3 of 15 pairs are the same world, by content or by all but the names.
- old_empire and shattered_provinces: the same world under another name (what he lives in and does 11% different, names 57%)
- old_empire and daggerfall_classic: the same world under another name (what he lives in and does 15% different, names 70%)
- free_cities and frontier_colonies: the same world under another name (what he lives in and does 13% different, names 70%)

Different:
- old_empire and dark_age: different (what he lives in and does 25% different, names 75%)
- old_empire and free_cities: different (what he lives in and does 19% different, names 70%)
- old_empire and frontier_colonies: different (what he lives in and does 23% different, names 100%)
- dark_age and free_cities: different (what he lives in and does 27% different, names 45%)
- dark_age and frontier_colonies: different (what he lives in and does 24% different, names 95%)
- dark_age and shattered_provinces: different (what he lives in and does 25% different, names 43%)
- dark_age and daggerfall_classic: different (what he lives in and does 17% different, names 47%)
- free_cities and shattered_provinces: different (what he lives in and does 23% different, names 45%)
- free_cities and daggerfall_classic: different (what he lives in and does 16% different, names 50%)
- frontier_colonies and shattered_provinces: different (what he lives in and does 26% different, names 100%)
- frontier_colonies and daggerfall_classic: different (what he lives in and does 18% different, names 100%)
- shattered_provinces and daggerfall_classic: different (what he lives in and does 15% different, names 42%)

FAULTS:
- bosses: present, nothing in reach (country off)
- spells of his own making: present, nothing in reach (country off)
- 3 pairs of worlds are the same under another name
