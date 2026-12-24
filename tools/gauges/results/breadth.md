# Gauge: breadth

Measured 2026-12-23 on `claude/one` 533491564 (branch `claude/cloud-sp-breadth` adds only the gauge). Headless Linux: nothing here is about looks.

    python3 tools/gauges/breadth.py              the whole table: about 45 minutes with one Godot (30 worlds; a boot is 30-70 s, thirty days 6-25 s)
    python3 tools/gauges/breadth.py --quick      six presets, country off: about 6 minutes
    python3 tools/gauges/breadth.py --self-test  the planted faults: about 5 minutes

How to read it:
- "In reach" means: with the player's body set down beside the thing, the interact key picks it. Whether he can walk there is not measured. Foes and road encounters are what stands or can be drawn on the roads; offices and rank verbs are what the hall grants once the harness has given him the standing.
- A board quest is in reach when it is among the five the board's card shows and its town is one he can go to.
- Crimes: "present" = the town notices it when it is done in the square at noon; "in reach" = a verb of the walked game commits it.
- The difference between two worlds is 0% when they are equal and 100% when nothing is shared; the total is the plain mean of the rows. Under 15% in what he lives in and does counts as "the same world under another name". That line is ours: read the percentages, not only the word.
- The great lines are offered to a player who turns each down. All presets use seed 1.
- "The land he walks" is the ground of the home valley. With the country off it is one hand-made place on purpose (`valley_session.gd:70`, `HOME_LAND`).

Breadth: 6 presets at seed 1, old_empire at seeds 1-10, 30 days each.

## 1. How many kinds
Each cell: present in the world / in reach as shipped (country off) / in reach with REALM_REGION=1.

| Kind of thing | declared | old_empire | dark_age | free_cities | frontier_colonies | shattered_provinces | daggerfall_classic |
| --- | --- | --- | --- | --- | --- | --- | --- |
| board quests | 14 | 11 / 1 / 1 | 12 / 1 / 1 | 12 / 0 / 2 | 12 / 0 / 0 | 11 / 1 / 1 | 12 / 0 / 0 |
| great quest lines | 7 | 7 / 7 / 7 | 7 / 7 / 7 | 7 / 7 / 7 | 6 / 6 / 6 | 7 / 7 / 7 | 7 / 7 / 7 |
| quarrels and needs | 14 | 3 / 1 / 2 | 2 / 1 / 1 | 1 / 0 / 0 | 1 / 0 / 0 | 4 / 1 / 1 | 6 / 0 / 1 |
| world events | 104 | 7 / 3 / 3 | 5 / 2 / 2 | 4 / 0 / 1 | 6 / 1 / 1 | 13 / 2 / 4 | 15 / 0 / 2 |
| news told | - | 6 / 6 / 6 | 3 / 3 / 3 | 3 / 3 / 3 | 2 / 2 / 2 | 6 / 6 / 6 | 6 / 6 / 6 |
| dungeon kinds | 25 | 10 / 1 / 4 | 11 / 1 / 4 | 9 / 1 / 4 | 11 / 1 / 4 | 12 / 1 / 4 | 15 / 1 / 4 |
| dungeon sizes | 4 | 3 / 1 / 1 | 3 / 1 / 1 | 3 / 1 / 1 | 3 / 1 / 1 | 3 / 1 / 1 | 4 / 1 / 1 |
| bosses | 23 | 10 / 0 / 3 | 10 / 0 / 3 | 9 / 0 / 3 | 10 / 0 / 3 | 9 / 0 / 3 | 10 / 0 / 3 |
| foes | 107 | 28 / 5 / 25 | 28 / 6 / 25 | 28 / 6 / 25 | 29 / 6 / 25 | 27 / 5 / 25 | 28 / 6 / 25 |
| villains | 5 | 3 / 2 / 2 | 3 / 1 / 1 | 3 / 2 / 2 | 3 / 1 / 1 | 3 / 2 / 2 | 3 / 1 / 1 |
| settlement kinds | 7 | 4 / 1 / 3 | 3 / 1 / 3 | 4 / 1 / 2 | 3 / 1 / 2 | 4 / 1 / 3 | 4 / 1 / 3 |
| peoples | 11 | 3 / 1 / 2 | 3 / 1 / 3 | 3 / 1 / 2 | 3 / 1 / 2 | 3 / 1 / 2 | 3 / 1 / 3 |
| governments | 6 | 1 / 1 / 1 | 1 / 1 / 1 | 2 / 1 / 1 | 1 / 0 / 0 | 1 / 1 / 1 | 1 / 1 / 1 |
| ranks | 6 | 6 / 6 / 6 | 6 / 6 / 6 | 6 / 6 / 6 | 6 / 6 / 6 | 6 / 6 / 6 | 6 / 6 / 6 |
| rank verbs | 8 | 8 / 8 / 8 | 8 / 8 / 8 | 8 / 8 / 8 | 8 / 8 / 8 | 8 / 8 / 8 | 8 / 8 / 8 |
| offices held by others | 7 | 5 / 3 / 3 | 5 / 5 / 5 | 5 / 5 / 5 | 5 / 3 / 3 | 5 / 5 / 5 | 5 / 5 / 5 |
| crimes | 14 | 14 / 5 / 6 | 14 / 5 / 5 | 14 / 5 / 5 | 14 / 5 / 5 | 14 / 5 / 6 | 14 / 5 / 6 |
| shops and trades | 37 | 7 / 7 / 14 | 7 / 7 / 8 | 7 / 7 / 8 | 7 / 7 / 10 | 7 / 7 / 14 | 7 / 7 / 12 |
| crafts | 3 | 3 / 3 / 3 | 3 / 3 / 3 | 3 / 3 / 3 | 3 / 3 / 3 | 3 / 3 / 3 | 3 / 3 / 3 |
| land work | 6 | 6 / 6 / 6 | 6 / 6 / 6 | 6 / 6 / 6 | 6 / 6 / 6 | 6 / 6 / 6 | 6 / 6 / 6 |
| written spells | 68 | 6 / 6 / 6 | 6 / 6 / 6 | 6 / 6 / 6 | 6 / 6 / 6 | 6 / 6 / 6 | 6 / 6 / 6 |
| spells of his own making | 49 | 49 / 0 / 0 | 49 / 0 / 0 | 49 / 0 / 0 | 49 / 0 / 0 | 49 / 0 / 0 | 49 / 0 / 0 |
| places of interest | 88 | 10 / 10 / 24 | 11 / 11 / 25 | 11 / 11 / 28 | 10 / 10 / 25 | 11 / 11 / 26 | 10 / 10 / 26 |
| road encounters | 13 | 10 / 10 / 10 | 11 / 11 / 11 | 10 / 10 / 10 | 10 / 10 / 10 | 11 / 11 / 12 | 11 / 11 / 11 |

## 2. Which kinds are missing (all runs together)

| Kind of thing | never present in any run | present, never in reach (country off) | in reach only with the country on |
| --- | --- | --- | --- |
| board quests | 2: fight_fire, seize_opportunity | 7: answer_heresy, break_deadlock, break_siege, end_feud, recover_heirloom, settle_debt, shape_succession | 6: answer_heresy, break_deadlock, break_siege, end_feud, recover_heirloom, shape_succession |
| great quest lines | - | - | - |
| quarrels and needs | 8: ambition_blocked, fire, heresy, lost_item, opportunity, plot_forming, siege, succession | 2: debt, feud | 1: feud |
| world events | 76: alliance call, ambition fulfilled, ambition thwarted, annexed, bounty posted, brawl, building burned, building converted, burial, capital moved, colony founded, colony joined, contest won, crafted, debug nudge, deed, drought, duel, election, era began, era ended, execution, execution scheduled, exile, expulsion, faction dissolved, feast, feast sickness, fell in battle, firebreak cut, flood, founded, guild schism, harvest, inheritance, injector started, judgement, licence issued, licence revoked, marriage pact ... | 21: army disbanded, army raised, battle, birth, caravan lost, death, debt collected, debt forgiven, famine, feud escalated, fire contained, fire fought, fire started, married, missing presumed dead, promoted, rebuilt, reconciled, revolt, settlement captured, site cleared | 8: army raised, feud escalated, fire contained, fire fought, fire started, rebuilt, reconciled, site cleared |
| dungeon kinds | 6: cult_shrine, dragon_roost, flooded_depth, lava_depth, sewer, sunken_temple | 18: beast_nest, catacomb, cave, crypt, delve_hold, fey_hollow, haunted_manor, ice_cavern, insect_hive, lair, mine, oubliette, ruin_hideout, siege_tunnel, smugglers_cove, spire, vault_library, warren | 8: catacomb, cave, delve_hold, haunted_manor, mine, oubliette, ruin_hideout, spire |
| dungeon sizes | - | 3: deep_delve, delve, den | 2: delve, den |
| bosses | 8: cult_hierophant, ember_wyrm, hive_queen, rime_wight, roost_dragon, sapper_captain, smuggler_queen, thorn_queen | 15: bandit_captain, barrow_king, basilisk, bog_hag, bone_lich, deep_serpent, den_mother, flood_spirit, gaoler, goblin_warchief, grey_lady, naga_oracle, obsidian_warden, pillar_troll, rat_king | 12: bandit_captain, barrow_king, bog_hag, bone_lich, deep_serpent, den_mother, gaoler, goblin_warchief, grey_lady, obsidian_warden, pillar_troll, rat_king |
| foes | 53: ash_ghoul, blight_hound, bog_hag, bone_dragon, canyon_wyvern, centaur_band, chalk_giant, crocodile, djinn, fire_elemental, frost_giant, frost_wyrm, giant_termite, grave_robbers, harpy, hearth_drake, hyena_spirit, ice_wight, kelpie, kraken_spawn, lion, magma_wyrm, mammoth_revenant, marsh_kelpie, mimic, myconid, pike_monster, pirates, pixie_swarm, plague_lord, prism_drake, river_drake, roc, rot_hulk, salamander_drake, sand_wyrm, sea_serpent, shard_wraith, shrieker, siren ... | 48: arcane_wisp, barrow_wight, basilisk, bat_swarm, black_dog, bog_body, carrion_hound, cave_bear, cave_troll, crow_murder, crystal_golem, deserters, dire_boar, draugr, drowned_dead, echo_spirit, ettercap, flood_spirit, ghoul, giant_leech, giant_rat, giant_serpent, gloom_moth, green_man, griffin, hag, hedge_goblin, hill_troll, huldra, kurgan_guardian, leshy, lich, moor_hound, mummy, naga, nixie, obsidian_golem, ooze, raiders, rat_king ... | 39: arcane_wisp, barrow_wight, bat_swarm, black_dog, cave_bear, cave_troll, crow_murder, crystal_golem, deserters, dire_boar, draugr, echo_spirit, ettercap, ghoul, giant_rat, giant_serpent, gloom_moth, green_man, griffin, hag, hedge_goblin, huldra, kurgan_guardian, leshy, lich, moor_hound, mummy, obsidian_golem, ooze, raiders, rat_king, redcap, restless_ghost, revenant_soldier, scarecrow_thing, serpent_cult, tyrant_guard, werewolf, woodwose |
| villains | - | 2: cult_leader, usurper | - |
| settlement kinds | 3: capital, city, metropolis | 2: farmstead, hamlet | 2: farmstead, hamlet |
| peoples | 6: canopy_kin, forgefolk, goblin_warren, hedgefolk, steppe_riders, wellfolk | 4: clanfolk, fenfolk, fjordfolk, imperial | 4: clanfolk, fenfolk, fjordfolk, imperial |
| governments | 2: chiefdom, council | 3: colony, free_city, theocracy | - |
| ranks | - | - | - |
| rank verbs | - | - | - |
| offices held by others | 2: official, soldier | - | - |
| crimes | - | 9: Bribe, Desecrate, Kill, LockPicked, Pickpocket, Plant, Poach, Poison, Threaten | 1: Pickpocket |
| shops and trades | 13: academy, arena, armourer, bathhouse, bowyer, gaming_house, gatehouse, money_changer, noble_house, pawnbroker, shipyard, slum_lodging, theatre | 17: alchemist, apothecary, bank, barracks, brewery, cookshop, courthouse, gaol, guildhall, hospital, library, market_hall, tailor, tavern, town_hall, warehouse, wharf | 17: alchemist, apothecary, bank, barracks, brewery, cookshop, courthouse, gaol, guildhall, hospital, library, market_hall, tailor, tavern, town_hall, warehouse, wharf |
| crafts | - | - | - |
| land work | - | - | - |
| written spells | 62: arc_spray, bless_water, blight_breath, brine_lash, call_spring, chain_lightning, charm, clear_air, consecrate, crackle_skin, desecrate, dread, drench, ember_wisp, fire_rune, fireball, flame_gout, flood_rune, forge_breath, frost_mote, frost_seal, frost_touch, gravel_spray, ground_crawler, gust, hearth_aura, heat_metal, holy_sigil, hush, ice_dart, ice_wall, lava_crust, procession, profane_fire_bolt, purge, rain_mantle, raise_remains, rime_path, rot_bolt, rot_moat ... | - | - |
| spells of his own making | - | all 49 (he can write them, no key casts them) | - |
| places of interest | 56: beehive_garden, blight_heart, bone_pit, buried_city, caravanserai, chalk_figure, cliff_dwellings, dragon_skeleton, drowned_village, execution_block, floodgate, fossil_bed, frozen_ship, geode_grotto, giant_grave, glass_garden, ice_cave, ice_shrine, inverted_waterfall, kurgan, lava_tube, leper_colony, lighthouse, mammoth_graveyard, mausoleum_row, mirage_pool, mirage_shrine, monster_lair, mushroom_hollow, natural_arch, necromancer_tower, nomad_camp, obsidian_quarry, oracle_cave, ossuary, overgrown_ziggurat, pirate_gibbets, plague_village, resonance_spire, salt_pans ... | 6: bog_body_site, haunted_manor, hunting_lodge, peat_cuttings, ruined_tower, site:farmstead | 6: bog_body_site, haunted_manor, hunting_lodge, peat_cuttings, ruined_tower, site:farmstead |
| road encounters | - | - | - |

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
| posted on the board in 30 days, country off | 37 | 30 | 16 | 15 | 33 | 85 |
| of these, posted by the beat engine (m5), country off | 13 | 14 | 14 | 14 | 13 | 15 |
| of these, about a town he can go to | 1 | 1 | 0 | 0 | 1 | 0 |
| shown to him about a town he cannot go to | 31 | 26 | 16 | 15 | 27 | 66 |
| posted on the board in 30 days, country on | 37 | 30 | 16 | 15 | 33 | 85 |
| of these, posted by the beat engine (m5), country on | 13 | 14 | 14 | 14 | 13 | 15 |
| of these, about a town he can go to | 3 | 1 | 2 | 0 | 8 | 0 |
| shown to him about a town he cannot go to | 29 | 26 | 14 | 15 | 20 | 66 |
| day each great line is offered (he declines each) | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 | past 0, war 2, below 4, guilds 6, faith 8, wild 10 | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 | past 0, crown 2, war 4, below 6, guilds 8, faith 10, wild 12 |

## 5. How different two worlds are

| Share that changes between two worlds (mean over pairs) | six presets, country off | 10 seeds, country off | six presets, country on | 10 seeds, country on |
| --- | --- | --- | --- | --- |
| the land he walks | 0% | 0% | 0% | 100% |
| the people of his town | 0% | 0% | 0% | 0% |
| his town (people, size, rule) | 38% | 18% | 38% | 18% |
| towns he can go to | 0% | 0% | 89% | 95% |
| shops | 0% | 0% | 43% | 50% |
| places of interest | 18% | 60% | 15% | 27% |
| dungeons to go into | 0% | 0% | 0% | 55% |
| foes | 9% | 9% | 0% | 45% |
| road encounters | 12% | 17% | 14% | 16% |
| villains, by kind | 37% | 35% | 37% | 35% |
| great lines, first day | 0% | 0% | 0% | 0% |
| first day's offers, by kind | 76% | 72% | 76% | 72% |
| quarrels of his town | 33% | 0% | 33% | 0% |
| prices | 35% | 50% | 35% | 50% |
| wars, sieges, famines at arrival | 40% | 42% | 40% | 42% |
| name: realm and ruler | 33% | 100% | 33% | 100% |
| name: villains' names | 87% | 100% | 87% | 100% |
| name: first day's offers, by title | 89% | 93% | 89% | 93% |
| name: who brings the first story | 60% | 100% | 60% | 100% |
| **ALL THAT HE LIVES IN AND DOES** | **20%** | **20%** | **28%** | **40%** |
| **ALL THE NAMES** | **67%** | **98%** | **67%** | **98%** |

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

Seeds of old_empire, country off: 5 of 45 pairs are the same world, by content or by all but the names.
- seed 1 and seed 3: the same world under another name (what he lives in and does 13% different, names 100%)
- seed 3 and seed 4: the same world under another name (what he lives in and does 13% different, names 100%)
- seed 3 and seed 8: the same world under another name (what he lives in and does 13% different, names 100%)
- seed 5 and seed 8: the same world under another name (what he lives in and does 10% different, names 100%)
- seed 8 and seed 9: the same world under another name (what he lives in and does 13% different, names 100%)

The other 40 pairs differ by 16% to 28% in what he lives in and does (median 21%).

Presets, country on: 0 of 15 pairs are the same world, by content or by all but the names.

Different:
- old_empire and dark_age: different (what he lives in and does 33% different, names 75%)
- old_empire and free_cities: different (what he lives in and does 28% different, names 70%)
- old_empire and frontier_colonies: different (what he lives in and does 30% different, names 100%)
- old_empire and shattered_provinces: different (what he lives in and does 20% different, names 57%)
- old_empire and daggerfall_classic: different (what he lives in and does 23% different, names 70%)
- dark_age and free_cities: different (what he lives in and does 33% different, names 45%)
- dark_age and frontier_colonies: different (what he lives in and does 31% different, names 95%)
- dark_age and shattered_provinces: different (what he lives in and does 34% different, names 43%)
- dark_age and daggerfall_classic: different (what he lives in and does 24% different, names 47%)
- free_cities and frontier_colonies: different (what he lives in and does 22% different, names 70%)
- free_cities and shattered_provinces: different (what he lives in and does 32% different, names 45%)
- free_cities and daggerfall_classic: different (what he lives in and does 24% different, names 50%)
- frontier_colonies and shattered_provinces: different (what he lives in and does 35% different, names 100%)
- frontier_colonies and daggerfall_classic: different (what he lives in and does 25% different, names 100%)
- shattered_provinces and daggerfall_classic: different (what he lives in and does 24% different, names 42%)

Seeds of old_empire, country on: 0 of 45 pairs are the same world, by content or by all but the names.

The other 45 pairs differ by 32% to 51% in what he lives in and does (median 41%).

FAULTS:
- bosses: present, nothing in reach (country off)
- spells of his own making: present, nothing in reach (country off)
- spells of his own making: present, nothing in reach (country on)
- 8 pairs of worlds are the same under another name

## 7. The planted faults (`--self-test`)

```
planted no_dungeons: the gauge names dungeon kinds: NOTHING PRESENT; dungeon sizes: NOTHING PRESENT
PASS [no_dungeons is named, the whole world is not]
planted no_shops: the gauge names shops and trades: NOTHING PRESENT
PASS [no_shops is named, the whole world is not]
planted twin: 1 of 1 pairs are the same world, by content or by all but the names.
- seed 1 and seed 'other': THE SAME WORLD (what he lives in and does 0% different, names 0%)
PASS [two seeds that are one are named]
control: 0 of 1 pairs are the same world, by content or by all but the names.

Different:
- old_empire and dark_age: different (what he lives in and does 25% different, names 75%)
PASS [two worlds with other content are not called one]
```
