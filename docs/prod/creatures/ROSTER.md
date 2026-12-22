# The monsters: who is met, and where

Written by `tools/creatures/roster_doc.py` from the data; do not edit by hand.

Before this work (2026-12-21), of 107 species a player met **3** in a moving body of their own (wolf, giant spider, skeleton), **2** as a stiff
one-pose voxel figure, and **48 were fought without being seen**: the site dungeons fielded them by name and nothing drew them
(`DungeonBestiary._build_visuals` skipped any species its six-entry rig builder did not know). The other **54** were in no
live place at all, because nothing read the biomes' `monsters[]` rows.

Now each has a figure of its own with twelve clips. The open country holds lairs of the biome's own rows (`game/ai/wild_monsters.gd`,
region on), and the dungeons draw what they field. A look in bold is the leader's.

## Beast

| Species | Stands | Before | Looks now | In the open country | In dungeons |
| --- | --- | --- | --- | --- | --- |
| Wolf `wolf` |  | its own (creature kit) | timber, dark, tawny | birch hills; deepwood; mixed forest; pine upland; steppe; taiga; tundra | bandits lair; goblins lair; beasts guard; great beast guard |
| Carrion Hound `carrion_hound` | 1.1 m | **fought unseen**: site dungeons fielded it, nothing drew it | black, brindle, mangy | warscar | great beast guard |
| Dire Boar `dire_boar` | 1.7 m | nothing: never fielded | black, rust, hoary | temperate meadow; mixed forest; deepwood | - |
| Cave Bear `cave_bear` | 1.4 m | **fought unseen**: site dungeons fielded it, nothing drew it | brown, black, **grizzled** | pine upland | beasts guard; beasts boss |
| Lion `lion` | 1.3 m | nothing: never fielded | **maned**, lioness, blackmane | savanna | - |
| Were-Jaguar `were_jaguar` | 1.4 m | nothing: never fielded | spotted, black | jungle | - |
| Werewolf `werewolf` | 2.2 m | nothing: never fielded | grey, black, russet | deepwood | - |
| Crocodile `crocodile` | 0.6 m | **fought unseen**: site dungeons fielded it, nothing drew it | river, old | river delta | beasts guard |
| Swamp Crocodile `swamp_croc` | 0.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | mud, weed | mangrove | great beast boss |
| Giant Serpent `giant_serpent` | 2.0 m | **fought unseen**: site dungeons fielded it, nothing drew it | emerald, mud | jungle | beasts guard; beasts boss; great beast boss |
| Lake Pike `pike_monster` | 1.4 m | nothing: never fielded | green, grey | lakeland (in deep water: not yet met) | - |
| Sea Serpent `sea_serpent` | 3.7 m | nothing: never fielded | deep, swell | coastal cliffs (in deep water: not yet met) | - |
| Sand Wyrm `sand_wyrm` | 4.0 m | **fought unseen**: site dungeons fielded it, nothing drew it | dune, red | desert dunes | great beast boss |
| Giant Termite `giant_termite` | 0.4 m | nothing: never fielded | soldier, worker, **king** | savanna | - |
| Blossom Wasp `wasp_queen` | 1.7 m | nothing: never fielded | gold, crimson, petal | blossom vale | - |
| Bat Swarm `bat_swarm` | 1.9 m | **fought unseen**: site dungeons fielded it, nothing drew it | brown, black, pale | karst | vermin guard; beasts lair; great beast lair |
| Crow Murder `crow_murder` | 2.6 m | nothing: never fielded | black, hooded, ragged | temperate meadow; warscar; highland moor | - |
| Giant Rat `giant_rat` | 0.3 m | **fought unseen**: site dungeons fielded it, nothing drew it | brown, plague, pale | - | grave robbers lair; smugglers lair; goblins lair; vermin guard; vermin lair; great beast lair |
| Rat King `rat_king` | 0.4 m | **fought unseen**: site dungeons fielded it, nothing drew it | brown, **crowned**, plague | - | vermin boss |
| Gloom Moth `gloom_moth` | 1.9 m | nothing: never fielded | ash, plum, bark | deepwood | - |
| Giant Leech `giant_leech` | 0.3 m | **fought unseen**: site dungeons fielded it, nothing drew it | black, fed | fen | drowned lair |
| Giant Spider `giant_spider` |  | its own (creature kit) | barrow | underdeep; witchwood | beasts guard; beasts lair |
| Griffin `griffin` | 1.9 m | nothing: never fielded | white, golden, storm | alpine; pine upland | - |
| Harpy `harpy` | 1.6 m | nothing: never fielded | brown, carrion, grey | coastal cliffs | - |
| Roc `roc` | 7.2 m | nothing: never fielded | brown, ruffed | skyshard reach | - |
| Thunderbird `thunderbird` | 4.3 m | nothing: never fielded | storm, dusk | redrock canyon | - |
| Basilisk `basilisk` | 1.0 m | **fought unseen**: site dungeons fielded it, nothing drew it | slate, sandstone | badlands | great beast boss |
| Yeti `yeti` | 2.6 m | **fought unseen**: site dungeons fielded it, nothing drew it | snow, ivory, storm | alpine; glacier | beasts guard; great beast boss |

## Aberration

| Species | Stands | Before | Looks now | In the open country | In dungeons |
| --- | --- | --- | --- | --- | --- |
| Kraken Spawn `kraken_spawn` | 2.4 m | nothing: never fielded | violet, brick, pale | archipelago (in deep water: not yet met) | - |
| Blight Hound `blight_hound` | 1.3 m | nothing: never fielded | ash, raw | blighted land | - |
| Naga `naga` | 2.4 m | **fought unseen**: site dungeons fielded it, nothing drew it | jade, sunset, ivory | oasis | cult boss; drowned boss |
| Ettercap `ettercap` | 1.6 m | **fought unseen**: site dungeons fielded it, nothing drew it | violet, brown, bone | deepwood | beasts guard |
| Ooze `ooze` | 1.2 m | **fought unseen**: site dungeons fielded it, nothing drew it | green, amber, tar | underdeep | vermin lair |
| Rot Hulk `rot_hulk` | 2.5 m | nothing: never fielded | brown, green, white | fungal forest | - |
| Vine Horror `vine_horror` | 1.6 m | nothing: never fielded | green, blood | jungle | - |
| Shrieker `shrieker` | 1.3 m | nothing: never fielded | pale, bruised | fungal forest | - |
| Mimic `mimic` | 0.9 m | nothing: never fielded | oak, painted, gilt | - | - |

## Goblinoid

| Species | Stands | Before | Looks now | In the open country | In dungeons |
| --- | --- | --- | --- | --- | --- |
| Hedge Goblin `hedge_goblin` | 0.9 m | **fought unseen**: site dungeons fielded it, nothing drew it | tinker, gardener, pedlar, scrumper | temperate meadow | goblins guard |
| Goblin `goblin_tribe` | 1.1 m | a stiff voxel figure, one pose, one look | scavenger, cutter, torchbearer, **chief** | underdeep | goblins guard; goblins boss |

## Giant

| Species | Stands | Before | Looks now | In the open country | In dungeons |
| --- | --- | --- | --- | --- | --- |
| Hill Troll `hill_troll` | 2.4 m | **fought unseen**: site dungeons fielded it, nothing drew it | mossy, **keeper**, bare | pine upland | great beast boss |
| Cave Troll `cave_troll` | 1.9 m | **fought unseen**: site dungeons fielded it, nothing drew it | pale, slate, shackled | karst | goblins boss; great beast boss |
| Stone Giant `stone_giant` | 6.1 m | nothing: never fielded | menhir, thrower, **elder** | alpine | - |
| Frost Giant `frost_giant` | 6.4 m | nothing: never fielded | reaver, **chieftain**, young | tundra | - |
| Chalk Giant `chalk_giant` | 6.9 m | nothing: never fielded | scoured, overgrown | chalk downs | - |

## Dragon

| Species | Stands | Before | Looks now | In the open country | In dungeons |
| --- | --- | --- | --- | --- | --- |
| Canyon Wyvern `canyon_wyvern` | 12.3 m | nothing: never fielded | red, dust, black | redrock canyon | - |
| Salamander Drake `salamander_drake` | 11.3 m | **fought unseen**: site dungeons fielded it, nothing drew it | slag, ember | ashlands | elementals lair; elementals boss |
| River Drake `river_drake` | 9.3 m | nothing: never fielded | green, trout | river delta | - |
| Prism Drake `prism_drake` | 10.4 m | nothing: never fielded | rose, ice, violet | crystal barrens | - |
| Frost Wyrm `frost_wyrm` | 5.9 m | **fought unseen**: site dungeons fielded it, nothing drew it | glacier, black_ice | glacier | great beast boss |
| Magma Wyrm `magma_wyrm` | 5.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | black, rust | obsidian fields | elementals boss; great beast boss |
| Hearth Drake `hearth_drake` | 0.5 m | nothing (a voxel rig existed, fielded nowhere) | brick, soot, copper | - | - |

## Undead

| Species | Stands | Before | Looks now | In the open country | In dungeons |
| --- | --- | --- | --- | --- | --- |
| Skeleton `skeleton` |  | its own (creature kit) | ragged, mailed | underdeep | restless dead guard |
| Risen Host `skeleton_host` |  | nothing: never fielded | ragged, mailed | necropolis plain | - |
| Ghoul `ghoul` | 1.4 m | **fought unseen**: site dungeons fielded it, nothing drew it | bare, shrouded, bloated | badlands; blighted land; witchwood | restless dead lair; cult lair |
| Ash Ghoul `ash_ghoul` | 1.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | cast, crusted | ashlands | elementals guard |
| Bog Body `bog_body` | 1.6 m | **fought unseen**: site dungeons fielded it, nothing drew it | hanged, staked, capped | fen | drowned guard |
| Drowned Dead `drowned_dead` | 1.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | sailor, netted, **captain** | coastal cliffs; karst; lakeland; mangrove; salt marsh | drowned guard |
| Mummy `mummy` | 1.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | servant, priest, **king** | desert dunes | restless dead guard |
| Mammoth Revenant `mammoth_revenant` | 3.0 m | nothing: never fielded | russet, rime | tundra | - |
| Barrow-Wight `barrow_wight` | 1.9 m | **fought unseen**: site dungeons fielded it, nothing drew it | **king**, champion, thane | chalk downs; necropolis plain; temperate meadow | restless dead guard; restless dead boss |
| Draugr `draugr` | 1.8 m | **fought unseen**: site dungeons fielded it, nothing drew it | reaver, **jarl**, huscarl | birch hills | restless dead guard; restless dead boss |
| Ice Wight `ice_wight` | 1.8 m | **fought unseen**: site dungeons fielded it, nothing drew it | spined, hooded | glacier | restless dead guard |
| Kurgan Guardian `kurgan_guardian` | 2.3 m | **fought unseen**: site dungeons fielded it, nothing drew it | grey, red, mossed | steppe | restless dead guard |
| Revenant Soldier `revenant_soldier` | 1.7 m | nothing: never fielded | pikeman, swordsman, standard, **serjeant** | warscar | - |
| Lich `lich` | 2.1 m | **fought unseen**: site dungeons fielded it, nothing drew it | violet, black, bone | necropolis plain | restless dead boss; cult boss |
| Plague Lord `plague_lord` | 2.0 m | nothing: never fielded | **mitred**, bare | blighted land | - |
| Bone Dragon `bone_dragon` | 13.3 m | nothing: never fielded | ivory, iron | badlands | - |

## Spirit

| Species | Stands | Before | Looks now | In the open country | In dungeons |
| --- | --- | --- | --- | --- | --- |
| Black Dog `black_dog` | 1.7 m | nothing: never fielded | coal, smoke | chalk downs; temperate meadow | - |
| Moor Hound `moor_hound` | 1.4 m | **fought unseen**: site dungeons fielded it, nothing drew it | mist, peat | highland moor | bandits lair |
| Laughing Spirit `hyena_spirit` | 1.4 m | nothing: never fielded | dusk, pale | savanna | - |
| Wendigo `wendigo` | 3.7 m | nothing: never fielded | ash, frost, blood | taiga | - |
| Restless Ghost `restless_ghost` | 1.8 m | a stiff voxel figure, one pose, one look | shift, hooded, soldier, warm | - | restless dead lair; cult lair |
| Echo `echo_spirit` | 2.3 m | nothing: never fielded | rose, azure | crystal barrens | - |
| Shard Wraith `shard_wraith` | 2.2 m | nothing: never fielded | obsidian, smoked, blood | obsidian fields | - |
| Will-o'-the-Wisp `will_o_wisp` | 2.0 m | nothing: never fielded | marsh, corpse, rose | fen | - |
| Arcane Wisp `arcane_wisp` | 1.6 m | **fought unseen**: site dungeons fielded it, nothing drew it | violet, blue, gold | skyshard reach | constructs guard; constructs lair |
| Djinn `djinn` | 3.6 m | nothing: never fielded | storm, brass, dusk | desert dunes; oasis | - |
| River Spirit `flood_spirit` | 3.8 m | **fought unseen**: site dungeons fielded it, nothing drew it | spate, clear, melt | river delta | drowned boss |

## Fey

| Species | Stands | Before | Looks now | In the open country | In dungeons |
| --- | --- | --- | --- | --- | --- |
| Pixie `pixie_swarm` | 1.6 m | nothing: never fielded | rose, blue, gold, leaf | blossom vale | - |
| Redcap `redcap` | 1.0 m | nothing: never fielded | pike, bill, bare | blossom vale; highland moor | - |
| Huldra `huldra` | 1.7 m | nothing: never fielded | fair, copper, dark | birch hills | - |
| Leshy `leshy` | 3.4 m | nothing: never fielded | summer, autumn, birch, winter | taiga; mixed forest | - |
| Green Man `green_man` | 4.2 m | nothing: never fielded | oak, blossom, autumn | deepwood | - |
| Woodwose `woodwose` | 1.9 m | nothing: never fielded | moss, russet, white | mixed forest | - |
| Myconid `myconid` | 2.0 m | nothing: never fielded | violet, amber, ghost, scarlet | fungal forest | - |
| Hag `hag` | 1.4 m | **fought unseen**: site dungeons fielded it, nothing drew it | hooded, **antlered**, bare | fen; witchwood | cult boss |
| Bog Hag `bog_hag` | 1.4 m | nothing: never fielded | weeded, **crowned** | mangrove | - |
| Nixie `nixie` | 1.6 m | **fought unseen**: site dungeons fielded it, nothing drew it | weed, moonlit, dark | lakeland | drowned lair |
| Kelpie `kelpie` | 2.4 m | nothing: never fielded | loch, peat | highland moor | - |
| Marsh Kelpie `marsh_kelpie` | 1.8 m | nothing: never fielded | salt, dun | salt marsh | - |
| Siren `siren` | 1.6 m | nothing: never fielded | white, petrel, gold | archipelago | - |

## Elemental

| Species | Stands | Before | Looks now | In the open country | In dungeons |
| --- | --- | --- | --- | --- | --- |
| Fire Elemental `fire_elemental` | 2.8 m | **fought unseen**: site dungeons fielded it, nothing drew it | orange, white, witch | ashlands | elementals guard |
| Wind Elemental `wind_elemental` | 2.8 m | nothing: never fielded | clear, dust, storm, autumn | skyshard reach | - |

## Construct

| Species | Stands | Before | Looks now | In the open country | In dungeons |
| --- | --- | --- | --- | --- | --- |
| Crystal Golem `crystal_golem` | 2.6 m | **fought unseen**: site dungeons fielded it, nothing drew it | amethyst, citrine, ice | crystal barrens | constructs guard; constructs boss |
| Obsidian Golem `obsidian_golem` | 2.8 m | **fought unseen**: site dungeons fielded it, nothing drew it | black, mahogany, snowflake | obsidian fields | constructs boss |
| Scarecrow Thing `scarecrow_thing` | 1.7 m | nothing: never fielded | brown, black, pumpkin | witchwood | - |

## Humanoid

| Species | Stands | Before | Looks now | In the open country | In dungeons |
| --- | --- | --- | --- | --- | --- |
| Bandit `bandit` | 1.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | footpad, cutter, poacher, highwayman, **baron** | highland moor; mixed forest; redrock canyon | grave robbers guard; grave robbers boss; bandits guard; bandits boss |
| Tyrant's Guard `tyrant_guard` | 1.8 m | nothing: never fielded | halberdier, shieldman, serjeant, **tyrant** | anywhere (rare) | - |
| Deserter `deserters` | 1.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | pikeman, swordsman, axeman, **captain** | warscar | bandits guard |
| Grave Robber `grave_robbers` | 1.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | digger, boy, prybar, **leader** | necropolis plain | grave robbers guard |
| Raider `raiders` | 1.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | veiled, lancer, bareheaded, **chief** | desert dunes; oasis | bandits guard |
| Pirate `pirates` | 1.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | rigger, mate, harpooner, **captain** | archipelago; mangrove | bandits guard |
| Smuggler `smugglers` | 1.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | boatman, carrier, lookout, **leader** | salt marsh | bandits guard; smugglers guard; smugglers boss |
| Wrecker `wreckers` | 1.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | gaffer, coatman, billwoman, **keeper** | coastal cliffs | smugglers guard |
| Serpent Cultist `serpent_cult` | 1.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | knife, guard, asp, **leader** | jungle | cult guard |
| Bone Cultist `bone_cult` | 1.7 m | **fought unseen**: site dungeons fielded it, nothing drew it | reaper, digger, novice, **leader** | - | cult guard |
| Centaur `centaur_band` | 2.2 m | nothing: never fielded | bay, captain, dun, **chief** | steppe | - |
