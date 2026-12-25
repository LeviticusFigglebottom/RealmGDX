<!-- integration-map:milestone-facts:begin -->
| Spike | Milestone | New classes | Shared modules it carries (copies of game/) | Native libs | Command clashes | class_name clashes | Save formats | Per-slot methods |
|---|---|---:|---|---|---|---|---|---:|
| `spikes/perf` | M0 | 0 | actors (1), actors/critters (8), audio (1), rendering (13), scenes (1), world (28) | realm_voxel@dc51dbcbb2b5 | none | 34 (see clashes table) | user-file:user://dungeon_cache.bin (scenes/dungeon/dungeon.gd) | 0 |
| `spikes/chronicle_view` | M1 | 0 | none | chronicle@a44979759d8b | none | none | none | 0 |
| `spikes/world` | M1 | 0 | actors (1), actors/critters (8), audio (1), rendering (13), scenes (1), world (28) | realm_voxel@cb9f6ae4b7ce | none | 34 (see clashes table) | user-file:user://dungeon_cache.bin (scenes/dungeon/dungeon.gd), user-file:user://walk.json (scenes/walk/walk.gd) | 0 |
| `spikes/rig` | M2 | 0 | actors (1), actors/critters (8), actors/player (3), audio (1), combat (5), rendering (13), rig (8), scenes (1), world (33) | realm_voxel@1e1b176e6ec5 | none | 53 (see clashes table) | user-file:user://dungeon_cache.bin (scenes/dungeon/dungeon.gd); 3 to_dict/from_dict | 0 |
| `spikes/cottages` | M3 | 3 | world (10) | realm_voxel@2719b496aca7 | none | 11 (see clashes table) | none; 1 to_dict/from_dict | 0 |
| `spikes/hamlet` | M3 | 4 | actors (1), actors/critters (8), actors/player (5), combat (10), core/commands (5), matter (8), nav (1), people (16), rig (8), scenes (3), world (48) | chronicle@16d3371834e6, realm_voxel@58e8c6466afd | none | 68 (see clashes table) | binary-delta (BlameTable), binary-delta (PersonStore), binary-delta (RigActor); 5 to_dict/from_dict | 10 |
| `spikes/nav` | M3 | 0 | nav (1), world (33) | realm_voxel@56a521c5ed90 | none | 24 (see clashes table) | none; 3 to_dict/from_dict | 0 |
| `spikes/stream` | M3 | 1 | world (2) | realm_voxel@56a521c5ed90 | none | `BiomeLoader`, `VoxelPalette` | none | 0 |
| `spikes/villagers` | M3 | 1 | actors (1), combat (1), people (5), rig (4), world (10) | realm_voxel@2719b496aca7 | none | 19 (see clashes table) | none; 1 to_dict/from_dict | 0 |
| `spikes/m4_dungeon` | M4 | 0 | actors/player (1), combat (9), core/commands (5), rendering (2), rig (6), scenes (1), surfaces (4), world (19) | realm_voxel@2719b496aca7 | `swim` | 37 (see clashes table) | binary-delta (RigActor); 3 to_dict/from_dict | 18 |
| `spikes/m4_quests` | M4 | 1 | core (2), quests (3), ui (2) | chronicle@157772d4c41b | none | `ChronicleBook`, `ChronicleFormat`, `DataRoot`, `PlayerQuestLog`, `QuestData`, `QuestDirector`, `WorldlineView` | json-snapshot (ValleySave), rlmsave (ValleySave), tag:realm-m4-player-quest-log (PlayerQuestLog), tag:realm-m4-quest-director (QuestDirector); 2 to_dict/from_dict | 12 |
| `spikes/m4_structures` | M4 | 0 | world (21) | realm_voxel@2719b496aca7 | none | 14 (see clashes table) | none; 2 to_dict/from_dict | 0 |
| `spikes/m5_bestiary` | M5 | 0 | monsters (6) | realm_voxel@2719b496aca7 | none | `LairSim`, `MonsterAI`, `MonsterData`, `MonsterPalette`, `MonsterRigBuilder`, `SimReactor` | none; 2 to_dict/from_dict | 4 |
| `spikes/m5_crafting` | M5 | 1 | crafting (5) | none (pure GDScript) | `add_container`, `add_loot_hoard`, `assay_material`, `brew_potion`, `cook_dish`, `corrode_item`, `equip_item`, `forge_item`, `name_item`, `observe_npc_craft`, `record_slay`, `remove_from_container`, `repair_item`, `save_pattern`, `set_discovery_mode`, `store_in_container`, `transfer_item`, `unequip_item`, `wear_item` | `CraftProfile`, `CraftingData`, `ItemLedger`, `ItemModel`, `LootRoller` | json-snapshot (ItemLedger); 1 to_dict/from_dict | 4 |
| `spikes/m5_dungeons` | M5 | 0 | core/commands (5), rendering (1), rig (2), scenes (1), world (20) | realm_voxel@2719b496aca7 | `swim` | 24 (see clashes table) | json-snapshot (DungeonMechanics); 3 to_dict/from_dict | 12 |
| `spikes/m5_quests_director` | M5 | 3 | quests (3) | chronicle@157772d4c41b | none | `M5BeatEngine`, `M5QuestCatalog`, `SituationDensityDirector` | json-snapshot (SituationDensityDirector), tag:realm-m5-beat-engine (M5BeatEngine), tag:realm-m5-density-director (SituationDensityDirector); 2 to_dict/from_dict | 6 |
| `spikes/m5_stealth_gather` | M5 | 1 | gather (4), stealth (2) | realm_voxel@2719b496aca7 | none | `DigMine`, `ForageHunt`, `PickpocketSim`, `SgData`, `SgSession`, `StealthSim` | json-snapshot (SgSession); 4 to_dict/from_dict | 20 |
| `spikes/m5_structures` | M5 | 0 | world (22) | realm_voxel@2719b496aca7 | none | 14 (see clashes table) | none; 2 to_dict/from_dict | 0 |
| `spikes/m6_new_game` | M6 | 2 | scenes (3) | chronicle@157772d4c41b | none | `M6DataRoot`, `M6SchemaConfig`, `M6SpawnPicker`, `M6WatchMode` | tag:realm-config (M6SchemaConfig) | 2 |
| `spikes/m6_notables_v2` | M6 | 2 | people (2) | chronicle@157772d4c41b | none | `M6DataRoot`, `NotablesV2Sim`, `PoliticalActions` | json-snapshot (NotablesV2Sim), json-snapshot (PoliticalActions); 2 to_dict/from_dict | 11 |
| `spikes/m7_craft_crime` | M7 | 2 | crime (6) | none (pure GDScript) | none | `CcData`, `CcSession`, `DisguiseSim`, `M7DataRoot`, `SimpleCraftSim`, `TrialSim`, `UnderworldSim` | json-snapshot (CcSession); 4 to_dict/from_dict | 32 |
| `spikes/m7_progression` | M7 | 7 | none | none (pure GDScript) | none | `M7DataRoot` | json-snapshot (M7ProgressionWorld); 4 to_dict/from_dict | 30 |
| `spikes/m8_scale_travel` | M8 | 2 | travel (6) | chronicle@157772d4c41b, realm_voxel@56a521c5ed90 | none | `M8EconomySiege`, `M8Session`, `RegionSchedules`, `TravelSim`, `WarbandBattle`, `WorldSilhouettes` | json-snapshot (M8Session); 6 to_dict/from_dict | 24 |
<!-- integration-map:milestone-facts:end -->

<!-- integration-map:clashes:begin -->
**Command names** (same name defined in two projects with a different shape or owner, or near-duplicate names that will confuse a single CommandOps registry):

| Command | Problem | Where |
|---|---|---|
| `add_container` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `add_loot_hoard` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `assay_material` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `brew_potion` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `cook_dish` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `corrode_item` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `equip_item` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `forge_item` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `name_item` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `observe_npc_craft` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `record_slay` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `remove_from_container` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `repair_item` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `save_pattern` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `set_discovery_mode` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `store_in_container` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `swim` | same name: owned by different modules | game (register, BUBBLE); spikes/m4_dungeon (builtin, BUBBLE); spikes/m4_dungeon (register, BUBBLE); spikes/m5_dungeons (builtin, BUBBLE) |
| `transfer_item` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `unequip_item` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `wear_item` | same name: different argument shape, different route (SIM/local) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `cast_council_vote` | overlaps cast: 'cast_council_vote' (game) looks like 'cast' (game, spikes/hamlet, spikes/m4_dungeon, spikes/m5_dungeons) | game (register, SIM) |
| `culinary_cook_dish` | overlaps cook_dish: 'culinary_cook_dish' (game) looks like 'cook_dish' (game, spikes/m5_crafting) | game (dispatch, local) |
| `disguise_equip` | overlaps equip: 'disguise_equip' (game) looks like 'equip' (game, spikes/hamlet, spikes/m4_dungeon, spikes/m5_dungeons) | game (register, SIM) |
| `equip_item` | overlaps equip: 'equip_item' (game, spikes/m5_crafting) looks like 'equip' (game, spikes/hamlet, spikes/m4_dungeon, spikes/m5_dungeons) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `fence_sell` | overlaps sell: 'fence_sell' (game) looks like 'sell' (game, spikes/hamlet, spikes/m4_dungeon, spikes/m5_dungeons) | game (register, SIM) |
| `market_buy` | overlaps buy: 'market_buy' (spikes/m4_dungeon) looks like 'buy' (game, spikes/hamlet, spikes/m4_dungeon, spikes/m5_dungeons) | spikes/m4_dungeon (register-list, SIM) |
| `market_sell` | overlaps sell: 'market_sell' (spikes/m4_dungeon) looks like 'sell' (game, spikes/hamlet, spikes/m4_dungeon, spikes/m5_dungeons) | spikes/m4_dungeon (register-list, SIM) |
| `mining_shore_and_equip` | overlaps equip: 'mining_shore_and_equip' (game) looks like 'equip' (game, spikes/hamlet, spikes/m4_dungeon, spikes/m5_dungeons) | game (dispatch, local) |
| `observe_npc_craft` | overlaps craft: 'observe_npc_craft' (game, spikes/m5_crafting) looks like 'craft' (game, spikes/hamlet, spikes/m4_dungeon, spikes/m5_dungeons) | game (dispatch, local); game (register, SIM); spikes/m5_crafting (dispatch, local) |
| `pay_fine` | overlaps pay: 'pay_fine' (spikes/m4_dungeon) looks like 'pay' (game, spikes/hamlet, spikes/m4_dungeon, spikes/m5_dungeons) | spikes/m4_dungeon (register-list, SIM) |
| `sleep_rest` | overlaps rest: 'sleep_rest' (spikes/m4_dungeon) looks like 'rest' (game, spikes/hamlet, spikes/m4_dungeon, spikes/m5_dungeons) | spikes/m4_dungeon (register-list, SIM) |

**class_names defined differently in two or more projects** (Godot allows one global class per name, so each needs one canonical copy before the merge):

`*` marks a project whose copy differs from game/'s.

| class_name | Versions | Projects |
|---|---:|---|
| `ActionFSM` | 2 | game, hamlet, m4_dungeon, rig*, villagers |
| `BedroomKit` | 4 | cottages*, game, hamlet*, m4_dungeon*, m4_structures*, m5_dungeons*, m5_structures*, nav, perf, rig, world |
| `BiomeLoader` | 2 | game, stream* |
| `BuildingPlan` | 4 | cottages*, game, hamlet*, m4_structures*, m5_structures*, nav, rig |
| `CcData` | 2 | game, m7_craft_crime* |
| `CcSession` | 2 | game, m7_craft_crime* |
| `CharacterKit` | 2 | game, hamlet, m4_dungeon, m5_dungeons, nav, perf*, rig, villagers, world* |
| `ChronicleBook` | 2 | game, m4_quests* |
| `ChronicleFormat` | 2 | game, m4_quests* |
| `CombatData` | 2 | game, hamlet, m4_dungeon* |
| `CombatInput` | 2 | game, hamlet, rig* |
| `CommandOps` | 2 | game, hamlet, m4_dungeon*, m5_dungeons* |
| `CottageAdapter` | 2 | game, hamlet* |
| `CottageBuilder` | 5 | cottages*, game, hamlet*, m4_structures*, m5_structures*, nav, perf*, rig, world* |
| `CottageCondition` | 3 | cottages*, game, hamlet* |
| `CottageGrammar` | 3 | cottages*, game, hamlet* |
| `CottageInterior` | 4 | cottages*, game, hamlet*, m4_structures*, m5_structures*, nav, rig |
| `CraftProfile` | 2 | game, m5_crafting* |
| `CraftingData` | 2 | game, m5_crafting* |
| `Crawlers` | 3 | game, hamlet*, perf*, rig*, world* |
| `CultureDress` | 3 | game, hamlet*, villagers* |
| `DataRoot` | 2 | game, m4_quests* |
| `DigMine` | 2 | game, m5_stealth_gather* |
| `DisguiseSim` | 2 | game, m7_craft_crime* |
| `Drips` | 2 | game, perf*, rig*, world* |
| `DungeonAudio` | 2 | game, perf*, rig*, world* |
| `DungeonBuilder` | 4 | game, hamlet, m4_dungeon*, m4_structures, m5_dungeons*, m5_structures, nav, perf*, rig, world* |
| `DungeonDoor` | 2 | game, hamlet*, m4_dungeon*, m5_dungeons*, perf*, rig*, world* |
| `DungeonGrammar` | 2 | game, m4_dungeon* |
| `DungeonInn` | 3 | game, hamlet, m4_structures*, m5_structures*, nav, perf*, rig, world* |
| `DungeonKit` | 5 | cottages*, game, hamlet*, m4_dungeon*, m4_structures*, m5_dungeons*, m5_structures*, nav, perf, rig, world |
| `DungeonMechanics` | 2 | game, m5_dungeons* |
| `DungeonPlan` | 3 | game, hamlet, m4_dungeon*, m4_structures, m5_dungeons*, m5_structures, nav, rig |
| `DungeonWalkability` | 2 | game, m4_dungeon* |
| `FeatureOverlay` | 2 | game, perf*, rig*, world* |
| `FireResponse` | 2 | game, hamlet* |
| `Flora` | 3 | game, hamlet*, m4_structures, m5_structures, nav, perf*, rig, world* |
| `Flyers` | 3 | game, hamlet*, perf*, rig*, world* |
| `ForageHunt` | 2 | game, m5_stealth_gather* |
| `GameCommand` | 2 | game, hamlet*, m4_dungeon*, m5_dungeons* |
| `GoblinPriestBuilder` | 2 | game, hamlet, m4_dungeon, m5_dungeons, nav, perf*, rig, villagers, world* |
| `GrammarAdapter` | 2 | game, hamlet* |
| `HamletDemo` | 2 | game, hamlet* |
| `HamletNav` | 2 | game, hamlet* |
| `HamletPauseMenu` | 2 | game, hamlet* |
| `HamletRealizer` | 2 | game, hamlet* |
| `HamletResidents` | 2 | game, hamlet* |
| `HamletStamper` | 2 | game, hamlet* |
| `HamletWorld` | 2 | game, hamlet* |
| `HitSweeper` | 2 | game, hamlet, m4_dungeon, rig* |
| `Hurtbox` | 2 | game, hamlet, m4_dungeon, rig* |
| `InnkeeperBuilder` | 2 | game, hamlet, m4_dungeon, m5_dungeons, nav, perf*, rig, villagers, world* |
| `InteriorHost` | 5 | cottages*, game, hamlet*, m4_dungeon, m4_structures*, m5_structures*, nav, rig |
| `ItemLedger` | 2 | game, m5_crafting* |
| `ItemModel` | 2 | game, m5_crafting* |
| `LairSim` | 2 | game, m5_bestiary* |
| `LightPool` | 2 | game, m4_dungeon*, perf*, rig*, world* |
| `LightningFX` | 2 | game, perf*, rig*, world* |
| `LootRoller` | 2 | game, m5_crafting* |
| `M4BiomeData` | 3 | game, m4_structures*, m5_structures* |
| `M4StructureBuilder` | 2 | game, m4_structures* |
| `M5BeatEngine` | 2 | game, m5_quests_director* |
| `M5QuestCatalog` | 2 | game, m5_quests_director* |
| `M5StructureBuilder` | 2 | game, m5_structures* |
| `M6DataRoot` | 2 | m6_new_game, m6_notables_v2 |
| `M6SchemaConfig` | 2 | game, m6_new_game* |
| `M6SpawnPicker` | 2 | game, m6_new_game* |
| `M6WatchMode` | 2 | game, m6_new_game* |
| `M7DataRoot` | 2 | m7_craft_crime, m7_progression |
| `M8EconomySiege` | 2 | game, m8_scale_travel* |
| `M8Session` | 2 | game, m8_scale_travel* |
| `Masonry` | 3 | cottages*, game, hamlet*, m4_dungeon*, m4_structures, m5_dungeons*, m5_structures, nav*, perf*, rig*, world* |
| `MaterialAudio` | 2 | game, m4_dungeon* |
| `MatterRegistry` | 2 | game, hamlet* |
| `MatterView` | 2 | game, hamlet* |
| `MissionDungeonBuilder` | 2 | game, m5_dungeons* |
| `MissionGraph` | 2 | game, m5_dungeons* |
| `MissionLint` | 2 | game, m5_dungeons* |
| `MonsterAI` | 2 | game, m5_bestiary* |
| `MonsterData` | 2 | game, m5_bestiary* |
| `MonsterPalette` | 2 | game, m5_bestiary* |
| `MonsterRigBuilder` | 2 | game, m5_bestiary* |
| `NeedsSim` | 2 | game, m4_dungeon* |
| `NotablesV2Sim` | 2 | game, m6_notables_v2* |
| `NpcAssembler` | 3 | game, hamlet*, villagers* |
| `NpcDummy` | 2 | game, hamlet, rig* |
| `PatronBuilder` | 2 | game, hamlet, m4_dungeon, m5_dungeons, nav, perf*, rig, villagers, world* |
| `PickpocketSim` | 2 | game, m5_stealth_gather* |
| `PlanRng` | 3 | cottages, hamlet, villagers |
| `PlayerController` | 3 | game, hamlet*, rig* |
| `PlayerQuestLog` | 2 | game, m4_quests* |
| `PoliticalActions` | 2 | game, m6_notables_v2* |
| `PrisonerBuilder` | 2 | game, hamlet, m4_dungeon, m5_dungeons, nav, perf*, rig, villagers, world* |
| `QuestData` | 2 | game, m4_quests* |
| `QuestDirector` | 2 | game, m4_quests* |
| `RatPack` | 3 | game, hamlet*, perf*, rig*, world* |
| `RegionBuilder` | 2 | game, hamlet, nav, perf*, rig, world* |
| `RegionSchedules` | 2 | game, m8_scale_travel* |
| `RegionStructures` | 2 | game, hamlet, nav, perf*, rig, world* |
| `RigActor` | 4 | game, hamlet*, m4_dungeon*, rig* |
| `RigAnimator` | 4 | game, hamlet*, m4_dungeon*, rig*, villagers* |
| `RigArena` | 2 (different file names) | game, hamlet, rig* |
| `RigParts` | 3 | game, hamlet*, m4_dungeon*, m5_dungeons*, rig*, villagers* |
| `RigStyleDefaults` | 3 | game, hamlet, m4_dungeon*, rig* |
| `RigWorld` | 3 | game, hamlet, m4_dungeon*, rig* |
| `SgData` | 2 | game, m5_stealth_gather* |
| `SgSession` | 2 | game, m5_stealth_gather* |
| `SimReactor` | 2 | game, m5_bestiary* |
| `SimpleCraftSim` | 2 | game, m7_craft_crime* |
| `SiteSource` | 2 | game, hamlet* |
| `SituationDensityDirector` | 2 | game, m5_quests_director* |
| `SkeletonBuilder` | 2 | game, hamlet, m4_dungeon, m5_dungeons, nav, perf*, rig, villagers, world* |
| `SliceBuilder` | 2 | game, hamlet, nav, perf*, rig, world* |
| `Spiders` | 3 | game, hamlet*, perf*, rig*, world* |
| `StealthSim` | 2 | game, m5_stealth_gather* |
| `SwimController` | 2 | game, m4_dungeon* |
| `TraderBuilder` | 2 | game, hamlet, m4_dungeon, m5_dungeons, nav, perf*, rig, villagers, world* |
| `TravelSim` | 2 | game, m8_scale_travel* |
| `TrialSim` | 2 | game, m7_craft_crime* |
| `UnderworldSim` | 2 | game, m7_craft_crime* |
| `ValleySurfaces` | 2 | game, m4_dungeon* |
| `ViewModel` | 2 | game, hamlet*, rig* |
| `VillagerBodyBuilder` | 2 | game, hamlet, villagers* |
| `VillagerBuilder` | 2 | game, hamlet, m4_dungeon, m5_dungeons, nav, perf*, rig, villagers, world* |
| `VillagerPalette` | 2 | game, hamlet*, villagers* |
| `VoxelFlame` | 2 | game, perf*, rig*, world* |
| `VoxelNpc` | 3 | game, hamlet*, perf*, rig*, villagers*, world* |
| `VoxelPalette` | 8 | cottages*, game, hamlet*, m4_dungeon*, m4_structures*, m5_dungeons*, m5_structures*, nav*, perf*, rig*, stream*, villagers*, world* |
| `VoxelRig` | 2 | game, hamlet, m4_dungeon, m5_dungeons, rig*, villagers |
| `WarbandBattle` | 2 | game, m8_scale_travel* |
| `WaterRipples` | 2 | game, perf*, rig*, world* |
| `WaterStyle` | 2 | game, m4_dungeon*, m5_dungeons*, perf, rig, world |
| `WeaponKit` | 3 | game, hamlet*, m4_dungeon*, rig* |
| `Weather` | 3 | game, hamlet*, nav*, perf*, rig*, world* |
| `WorldSilhouettes` | 2 | game, m8_scale_travel* |
| `WorldlineView` | 2 | game, m4_quests* |

Identical copies (no conflict, just delete the spare copies): 56 class_names: `ActorHost`, `AirFX`, `Atmosphere`, `BlameTable`, `BuildingState`, `CombatDeeds`, `CombatRules`, `CommandBus`, `CommandSource`, `CottageShowcase`, `CrimeWitness`, `CritterModels`, `CritterRig`, `CritterWorld`, `Critters`, `DeedJudge`, `DefeatRules`, `DoorBuilder`, `DungeonChapel`, `DungeonLife`, `DungeonPrison`, `DungeonShop`, `DungeonUndercroft`, `HamletNpcActor`, `HamletPalette`, `HamletPlanAdapter`, `HamletSchedule`, `InnLayout`, `InnPresenter`, `InnRooms`, `InnSeed`, `M4Ops`, `M5DarkBuilders`, `M5Ops`, `MatterActors`, `MatterDeeds`, `MatterRegion`, `MatterWatch`, `NavHelpers`, `NpcLook`, `Opening`, `PeopleData`, `PeopleEnums`, `PeopleRng`, `PeopleSim`, `PersonStore`, `PlayerSlots`, `RainFX`, `RenderFeatures`, `RigStyle`, `RigVillage`, `SurfaceConditions`, `Underwater`, `VillagerRosters`, `Vitals`, `WaterBodies`.

**Shared core copies** (one canonical copy each; JOB-029 reports the drift in detail):

| Module | Copies | Distinct versions | In game/ |
|---|---:|---:|---|
| data_root | 13 | 13 | yes |
| rng | 14 | 13 | yes |
| command_bus | 4 | 1 | yes |
| command_ops | 4 | 2 | yes |
| game_command | 4 | 2 | yes |
| command_source | 4 | 1 | yes |
| player_slots | 4 | 1 | yes |
| voxel_palette | 13 | 8 | yes |
<!-- integration-map:clashes:end -->

<!-- integration-map:spike-map:begin -->
| Project | Milestone | Step | Role |
|---|---|---|---|
| `game` | target | TODO | integration target |
| `spikes/perf` | M0 | TODO | TODO |
| `spikes/chronicle_view` | M1 | TODO | TODO |
| `spikes/world` | M1 | TODO | TODO |
| `spikes/rig` | M2 | TODO | TODO |
| `spikes/cottages` | M3 | TODO | TODO |
| `spikes/hamlet` | M3 | TODO | TODO |
| `spikes/nav` | M3 | TODO | TODO |
| `spikes/stream` | M3 | TODO | TODO |
| `spikes/villagers` | M3 | TODO | TODO |
| `spikes/m4_dungeon` | M4 | TODO | TODO |
| `spikes/m4_quests` | M4 | TODO | TODO |
| `spikes/m4_structures` | M4 | TODO | TODO |
| `spikes/m5_bestiary` | M5 | TODO | TODO |
| `spikes/m5_crafting` | M5 | TODO | TODO |
| `spikes/m5_dungeons` | M5 | TODO | TODO |
| `spikes/m5_quests_director` | M5 | TODO | TODO |
| `spikes/m5_stealth_gather` | M5 | TODO | TODO |
| `spikes/m5_structures` | M5 | TODO | TODO |
| `spikes/m6_new_game` | M6 | TODO | TODO |
| `spikes/m6_notables_v2` | M6 | TODO | TODO |
| `spikes/m7_craft_crime` | M7 | TODO | TODO |
| `spikes/m7_progression` | M7 | TODO | TODO |
| `spikes/m8_scale_travel` | M8 | TODO | TODO |
<!-- integration-map:spike-map:end -->

<!-- integration-map:class-map:begin -->
| class_name | Target | Newest spike copy | Also in | Status |
|---|---|---|---|---|
| `ActionFSM` | `game/combat/action_fsm.gd` | `spikes/m4_dungeon/combat/action_fsm.gd` | hamlet, rig, villagers | in game; 1 drifted spike copy |
| `ActorHost` | `game/actors/player/actor_host.gd` | `spikes/hamlet/actors/player/actor_host.gd` | - | in game; spike copies identical |
| `AirFX` | `game/rendering/air_fx.gd` | `spikes/rig/rendering/air_fx.gd` | perf, world | in game; spike copies identical |
| `Atmosphere` | `game/rendering/atmosphere.gd` | `spikes/rig/rendering/atmosphere.gd` | perf, world | in game; spike copies identical |
| `BedroomKit` | `game/world/bedroom_kit.gd` | `spikes/m5_dungeons/world/bedroom_kit.gd` | cottages, hamlet, m4_dungeon, m4_structures, m5_structures, nav, perf, rig, world | in game; 6 drifted spike copies |
| `BiomeLoader` | `game/world/streaming/biome_loader.gd` | `spikes/stream/world/biome_loader.gd` | - | in game; 1 drifted spike copy |
| `BlameTable` | `game/matter/blame_table.gd` | `spikes/hamlet/matter/blame_table.gd` | - | in game; spike copies identical |
| `BuildingPlan` | `game/world/plans/building_plan.gd` | `spikes/m5_structures/world/plans/building_plan.gd` | cottages, hamlet, m4_structures, nav, rig | in game; 4 drifted spike copies |
| `BuildingState` | `game/world/hamlet/building_state.gd` | `spikes/hamlet/hamlet/building_state.gd` | - | in game; spike copies identical |
| `CcData` | `game/crime/cc_data.gd` | `spikes/m7_craft_crime/core/cc_data.gd` | - | in game; 1 drifted spike copy |
| `CcRng` | `game/core/rng.gd` | `spikes/m7_craft_crime/core/cc_rng.gd` | - | new |
| `CcSession` | `game/crime/cc_session.gd` | `spikes/m7_craft_crime/core/cc_session.gd` | - | in game; 1 drifted spike copy |
| `CharacterKit` | `game/world/character_kit.gd` | `spikes/m5_dungeons/world/character_kit.gd` | hamlet, m4_dungeon, nav, perf, rig, villagers, world | in game; 2 drifted spike copies |
| `ChronicleBook` | `game/ui/chronicle_book.gd` | `spikes/m4_quests/ui/chronicle_book.gd` | - | in game; 1 drifted spike copy |
| `ChronicleFormat` | `game/core/chronicle_format.gd` | `spikes/m4_quests/core/chronicle_format.gd` | - | in game; 1 drifted spike copy |
| `CombatData` | `game/combat/combat_data.gd` | `spikes/m4_dungeon/combat/combat_data.gd` | hamlet | in game; 1 drifted spike copy |
| `CombatDeeds` | `game/combat/combat_deeds.gd` | `spikes/m4_dungeon/combat/combat_deeds.gd` | hamlet | in game; spike copies identical |
| `CombatInput` | `game/combat/combat_input.gd` | `spikes/hamlet/combat/combat_input.gd` | rig | in game; 1 drifted spike copy |
| `CombatRules` | `game/combat/combat_rules.gd` | `spikes/m4_dungeon/combat/combat_rules.gd` | hamlet | in game; spike copies identical |
| `CommandBus` | `game/core/commands/command_bus.gd` | `spikes/m5_dungeons/core/commands/command_bus.gd` | hamlet, m4_dungeon | in game; spike copies identical |
| `CommandOps` | `game/core/commands/command_ops.gd` | `spikes/m5_dungeons/core/commands/command_ops.gd` | hamlet, m4_dungeon | in game; 2 drifted spike copies |
| `CommandSource` | `game/core/commands/command_source.gd` | `spikes/m5_dungeons/core/commands/command_source.gd` | hamlet, m4_dungeon | in game; spike copies identical |
| `CottageAdapter` | `game/world/hamlet/cottage_adapter.gd` | `spikes/hamlet/hamlet/cottage_adapter.gd` | - | in game; 1 drifted spike copy |
| `CottageBuilder` | `game/world/cottage_builder.gd` | `spikes/m5_structures/world/cottage_builder.gd` | cottages, hamlet, m4_structures, nav, perf, rig, world | in game; 6 drifted spike copies |
| `CottageCondition` | `game/world/grammar/cottage_condition.gd` | `spikes/hamlet/grammar/cottage_condition.gd` | cottages | in game; 2 drifted spike copies |
| `CottageGrammar` | `game/world/grammar/cottage_grammar.gd` | `spikes/hamlet/grammar/cottage_grammar.gd` | cottages | in game; 2 drifted spike copies |
| `CottageInterior` | `game/world/cottage_interior.gd` | `spikes/m5_structures/world/cottage_interior.gd` | cottages, hamlet, m4_structures, nav, rig | in game; 4 drifted spike copies |
| `CottageShowcase` | stays a test project | `spikes/hamlet/grammar/showcase_24.gd` | cottages | new; 2 copies, 1 versions |
| `CraftProfile` | `game/crafting/craft_profile.gd` | `spikes/m5_crafting/crafting/craft_profile.gd` | - | in game; 1 drifted spike copy |
| `CraftRng` | `game/core/rng.gd` | `spikes/m5_crafting/crafting/craft_rng.gd` | - | new |
| `CraftingData` | `game/crafting/crafting_data.gd` | `spikes/m5_crafting/crafting/crafting_data.gd` | - | in game; 1 drifted spike copy |
| `Crawlers` | `game/actors/critters/crawlers.gd` | `spikes/hamlet/actors/critters/crawlers.gd` | perf, rig, world | in game; 1 drifted spike copy |
| `CrimeWitness` | `game/people/crime_witness.gd` | `spikes/hamlet/people/crime_witness.gd` | - | in game; spike copies identical |
| `CritterModels` | `game/actors/critters/critter_models.gd` | `spikes/hamlet/actors/critters/critter_models.gd` | perf, rig, world | in game; spike copies identical |
| `CritterRig` | `game/actors/critters/critter_rig.gd` | `spikes/hamlet/actors/critters/critter_rig.gd` | perf, rig, world | in game; spike copies identical |
| `CritterWorld` | `game/actors/critters/critter_world.gd` | `spikes/hamlet/actors/critters/critter_world.gd` | perf, rig, world | in game; spike copies identical |
| `Critters` | `game/actors/critters/critters.gd` | `spikes/hamlet/actors/critters/critters.gd` | perf, rig, world | in game; spike copies identical |
| `CultureDress` | `game/people/villagers/culture_dress.gd` | `spikes/hamlet/villagers/culture_dress.gd` | villagers | in game; 2 drifted spike copies |
| `DataRoot` | `game/core/data_root.gd` | `spikes/m4_quests/core/data_root.gd` | - | in game; 1 drifted spike copy |
| `DeedJudge` | `game/people/deed_judge.gd` | `spikes/hamlet/people/deed_judge.gd` | - | in game; spike copies identical |
| `DefeatRules` | `game/combat/defeat_rules.gd` | `spikes/m4_dungeon/combat/defeat_rules.gd` | hamlet | in game; spike copies identical |
| `DigMine` | `game/gather/dig_mine.gd` | `spikes/m5_stealth_gather/gather/dig_mine.gd` | - | in game; 1 drifted spike copy |
| `DisguiseSim` | `game/crime/disguise_sim.gd` | `spikes/m7_craft_crime/crime/disguise_sim.gd` | - | in game; 1 drifted spike copy |
| `DoorBuilder` | `game/world/door_builder.gd` | `spikes/m5_dungeons/world/door_builder.gd` | hamlet, m4_dungeon, nav, perf, rig, world | in game; spike copies identical |
| `Drips` | `game/rendering/drips.gd` | `spikes/rig/rendering/drips.gd` | perf, world | in game; spike copies identical |
| `DungeonAudio` | `game/audio/dungeon_audio.gd` | `spikes/rig/audio/dungeon_audio.gd` | perf, world | in game; spike copies identical |
| `DungeonBuilder` | `game/world/dungeon_builder.gd` | `spikes/m5_dungeons/world/dungeon_builder.gd` | hamlet, m4_dungeon, m4_structures, m5_structures, nav, perf, rig, world | in game; 4 drifted spike copies |
| `DungeonChapel` | `game/world/dungeon_chapel.gd` | `spikes/m5_structures/world/dungeon_chapel.gd` | hamlet, m4_structures, nav, perf, rig, world | in game; spike copies identical |
| `DungeonDoor` | `game/scenes/dungeon/dungeon_door.gd` | `spikes/m5_dungeons/world/dungeon_door.gd` | hamlet, m4_dungeon, perf, rig, world | in game; spike copies identical |
| `DungeonGrammar` | `game/world/dungeons/dungeon_grammar.gd` | `spikes/m4_dungeon/dungeon/dungeon_grammar.gd` | - | in game; 1 drifted spike copy |
| `DungeonInn` | `game/world/dungeon_inn.gd` | `spikes/m5_structures/world/dungeon_inn.gd` | hamlet, m4_structures, nav, perf, rig, world | in game; 4 drifted spike copies |
| `DungeonKit` | `game/world/dungeon_kit.gd` | `spikes/m5_dungeons/world/dungeon_kit.gd` | cottages, hamlet, m4_dungeon, m4_structures, m5_structures, nav, perf, rig, world | in game; 6 drifted spike copies |
| `DungeonLife` | `game/world/dungeon_life.gd` | `spikes/m5_structures/world/dungeon_life.gd` | hamlet, m4_structures, nav, perf, rig, world | in game; spike copies identical |
| `DungeonMechanics` | `game/world/dungeons/dungeon_mechanics.gd` | `spikes/m5_dungeons/dungeons/dungeon_mechanics.gd` | - | in game; 1 drifted spike copy |
| `DungeonPlan` | `game/world/plans/dungeon_plan.gd` | `spikes/m5_dungeons/world/plans/dungeon_plan.gd` | hamlet, m4_dungeon, m4_structures, m5_structures, nav, rig | in game; 2 drifted spike copies |
| `DungeonPrison` | `game/world/dungeon_prison.gd` | `spikes/m5_structures/world/dungeon_prison.gd` | hamlet, m4_structures, nav, perf, rig, world | in game; spike copies identical |
| `DungeonShop` | `game/world/dungeon_shop.gd` | `spikes/m5_structures/world/dungeon_shop.gd` | hamlet, m4_structures, nav, perf, rig, world | in game; spike copies identical |
| `DungeonUndercroft` | `game/world/dungeon_undercroft.gd` | `spikes/m5_structures/world/dungeon_undercroft.gd` | hamlet, m4_structures, nav, perf, rig, world | in game; spike copies identical |
| `DungeonWalkability` | `game/world/dungeons/dungeon_walkability.gd` | `spikes/m4_dungeon/dungeon/dungeon_walkability.gd` | - | in game; 1 drifted spike copy |
| `FeatureOverlay` | `game/rendering/feature_overlay.gd` | `spikes/rig/rendering/feature_overlay.gd` | perf, world | in game; 3 drifted spike copies |
| `FireResponse` | `game/matter/fire_response.gd` | `spikes/hamlet/matter/fire_response.gd` | - | in game; 1 drifted spike copy |
| `Flora` | `game/world/flora.gd` | `spikes/m5_structures/world/flora.gd` | hamlet, m4_structures, nav, perf, rig, world | in game; 3 drifted spike copies |
| `Flyers` | `game/actors/critters/flyers.gd` | `spikes/hamlet/actors/critters/flyers.gd` | perf, rig, world | in game; 1 drifted spike copy |
| `ForageHunt` | `game/gather/forage_hunt.gd` | `spikes/m5_stealth_gather/gather/forage_hunt.gd` | - | in game; 1 drifted spike copy |
| `GameCommand` | `game/core/commands/game_command.gd` | `spikes/m5_dungeons/core/commands/game_command.gd` | hamlet, m4_dungeon | in game; 3 drifted spike copies |
| `GoblinPriestBuilder` | `game/world/goblin_priest_builder.gd` | `spikes/m5_dungeons/world/goblin_priest_builder.gd` | hamlet, m4_dungeon, nav, perf, rig, villagers, world | in game; 2 drifted spike copies |
| `GrammarAdapter` | `game/world/hamlet/grammar_adapter.gd` | `spikes/hamlet/hamlet/grammar_adapter.gd` | - | in game; 1 drifted spike copy |
| `HamletDataRoot` | `game/core/data_root.gd` | `spikes/hamlet/core/hamlet_data_root.gd` | - | new |
| `HamletDemo` | `game/scenes/hamlet/hamlet_demo.gd` | `spikes/hamlet/scenes/hamlet_demo.gd` | - | in game; 1 drifted spike copy |
| `HamletNav` | `game/world/hamlet/hamlet_nav.gd` | `spikes/hamlet/hamlet/hamlet_nav.gd` | - | in game; 1 drifted spike copy |
| `HamletNpcActor` | `game/world/hamlet/hamlet_npc_actor.gd` | `spikes/hamlet/hamlet/hamlet_npc_actor.gd` | - | in game; spike copies identical |
| `HamletPalette` | `game/world/hamlet/hamlet_palette.gd` | `spikes/hamlet/hamlet/hamlet_palette.gd` | - | in game; spike copies identical |
| `HamletPauseMenu` | `game/scenes/hamlet/hamlet_pause_menu.gd` | `spikes/hamlet/scenes/hamlet_pause_menu.gd` | - | in game; 1 drifted spike copy |
| `HamletPlanAdapter` | `game/world/hamlet/plan_adapter.gd` | `spikes/hamlet/hamlet/plan_adapter.gd` | - | in game; spike copies identical |
| `HamletRealizer` | `game/world/hamlet/hamlet_realizer.gd` | `spikes/hamlet/hamlet/hamlet_realizer.gd` | - | in game; 1 drifted spike copy |
| `HamletResidents` | `game/world/hamlet/hamlet_residents.gd` | `spikes/hamlet/hamlet/hamlet_residents.gd` | - | in game; 1 drifted spike copy |
| `HamletSchedule` | `game/world/hamlet/hamlet_schedule.gd` | `spikes/hamlet/hamlet/hamlet_schedule.gd` | - | in game; spike copies identical |
| `HamletStamper` | `game/world/hamlet/hamlet_stamper.gd` | `spikes/hamlet/hamlet/hamlet_stamper.gd` | - | in game; 1 drifted spike copy |
| `HamletWorld` | `game/world/hamlet/hamlet_world.gd` | `spikes/hamlet/hamlet/hamlet_world.gd` | - | in game; 1 drifted spike copy |
| `HitSweeper` | `game/combat/hit_sweeper.gd` | `spikes/m4_dungeon/combat/hit_sweeper.gd` | hamlet, rig | in game; 1 drifted spike copy |
| `Hurtbox` | `game/combat/hurtbox.gd` | `spikes/m4_dungeon/combat/hurtbox.gd` | hamlet, rig | in game; 1 drifted spike copy |
| `InnLayout` | `game/people/inn_layout.gd` | `spikes/hamlet/people/inn_layout.gd` | - | in game; spike copies identical |
| `InnPresenter` | `game/people/inn_presenter.gd` | `spikes/hamlet/people/inn_presenter.gd` | - | in game; spike copies identical |
| `InnRooms` | `game/world/inn_rooms.gd` | `spikes/m5_structures/world/inn_rooms.gd` | hamlet, m4_structures, nav, perf, rig, world | in game; spike copies identical |
| `InnSeed` | `game/people/inn_seed.gd` | `spikes/hamlet/people/inn_seed.gd` | - | in game; spike copies identical |
| `InnkeeperBuilder` | `game/world/innkeeper_builder.gd` | `spikes/m5_dungeons/world/innkeeper_builder.gd` | hamlet, m4_dungeon, nav, perf, rig, villagers, world | in game; 2 drifted spike copies |
| `InteriorHost` | `game/world/interior_host.gd` | `spikes/m5_structures/world/interior_host.gd` | cottages, hamlet, m4_dungeon, m4_structures, nav, rig | in game; 4 drifted spike copies |
| `ItemLedger` | `game/crafting/item_ledger.gd` | `spikes/m5_crafting/crafting/item_ledger.gd` | - | in game; 1 drifted spike copy |
| `ItemModel` | `game/crafting/item_model.gd` | `spikes/m5_crafting/crafting/item_model.gd` | - | in game; 1 drifted spike copy |
| `KitHost` | `game/world/dungeon_builder.gd` | `spikes/cottages/world/kit_host.gd` | - | new |
| `LairSim` | `game/monsters/lair_sim.gd` | `spikes/m5_bestiary/bestiary/lair_sim.gd` | - | in game; 1 drifted spike copy |
| `LightPool` | `game/rendering/light_pool.gd` | `spikes/m4_dungeon/rendering/light_pool.gd` | perf, rig, world | in game; spike copies identical |
| `LightningFX` | `game/rendering/weather/lightning_fx.gd` | `spikes/rig/rendering/weather/lightning_fx.gd` | perf, world | in game; spike copies identical |
| `LootRoller` | `game/crafting/loot_roller.gd` | `spikes/m5_crafting/crafting/loot_roller.gd` | - | in game; 1 drifted spike copy |
| `M4BiomeData` | `game/world/structures/m4_biome_data.gd` | `spikes/m5_structures/builders/m4_biome_data.gd` | m4_structures | in game; 2 drifted spike copies |
| `M4Ops` | `game/world/structures/m4_ops.gd` | `spikes/m4_structures/ops/m4_ops.gd` | - | in game; spike copies identical |
| `M4StructureBuilder` | `game/world/structures/m4_structure_builder.gd` | `spikes/m4_structures/builders/m4_structure_builder.gd` | - | in game; 1 drifted spike copy |
| `M5BeatEngine` | `game/quests/m5_beat_engine.gd` | `spikes/m5_quests_director/quests/m5_beat_engine.gd` | - | in game; 1 drifted spike copy |
| `M5DarkBuilders` | `game/world/structures/m5_dark_builders.gd` | `spikes/m5_structures/builders/m5_dark_builders.gd` | - | in game; spike copies identical |
| `M5DataRoot` | `game/core/data_root.gd` | `spikes/m5_quests_director/core/data_root.gd` | - | new |
| `M5Ops` | `game/world/structures/m5_ops.gd` | `spikes/m5_structures/ops/m5_ops.gd` | - | in game; spike copies identical |
| `M5QuestCatalog` | `game/quests/m5_quest_catalog.gd` | `spikes/m5_quests_director/quests/m5_quest_catalog.gd` | - | in game; 1 drifted spike copy |
| `M5QuestRng` | `game/core/rng.gd` | `spikes/m5_quests_director/core/quest_rng.gd` | - | new |
| `M5StructureBuilder` | `game/world/structures/m5_structure_builder.gd` | `spikes/m5_structures/builders/m5_structure_builder.gd` | - | in game; 1 drifted spike copy |
| `M5TextFormat` | `game/core/text_format.gd` | `spikes/m5_quests_director/core/text_format.gd` | - | new |
| `M6ChronicleFormat` | `game/core/chronicle_format.gd` | `spikes/m6_new_game/core/chronicle_format.gd` | - | new |
| `M6DataRoot` | `game/core/data_root.gd` | `spikes/m6_new_game/core/data_root.gd` | m6_notables_v2 | new; 2 copies, 2 versions |
| `M6NotablesRng` | `game/core/rng.gd` | `spikes/m6_notables_v2/core/notables_rng.gd` | - | new |
| `M6SchemaConfig` | `game/scenes/menu/schema_config.gd` | `spikes/m6_new_game/new_game/schema_config.gd` | - | in game; 1 drifted spike copy |
| `M6SpawnPicker` | `game/scenes/menu/spawn_picker.gd` | `spikes/m6_new_game/new_game/spawn_picker.gd` | - | in game; 1 drifted spike copy |
| `M6WatchMode` | `game/scenes/menu/watch_mode.gd` | `spikes/m6_new_game/new_game/watch_mode.gd` | - | in game; 1 drifted spike copy |
| `M7CompanionParty` | `game/progression/companion_party.gd` | `spikes/m7_progression/progression/companion_party.gd` | - | new |
| `M7DataRoot` | `game/core/data_root.gd` | `spikes/m7_craft_crime/core/data_root.gd` | m7_progression | new; 2 copies, 2 versions |
| `M7FactionLedger` | `game/progression/faction_ledger.gd` | `spikes/m7_progression/progression/faction_ledger.gd` | - | new |
| `M7ProgressionWorld` | `game/progression/progression_world.gd` | `spikes/m7_progression/progression/progression_world.gd` | - | new |
| `M7PropertyDeeds` | `game/progression/property_deeds.gd` | `spikes/m7_progression/progression/property_deeds.gd` | - | new |
| `M7Rng` | `game/core/rng.gd` | `spikes/m7_progression/core/progression_rng.gd` | - | new |
| `M7WeaponSkills` | `game/progression/weapon_skills.gd` | `spikes/m7_progression/progression/weapon_skills.gd` | - | new |
| `M8DataRoot` | `game/core/data_root.gd` | `spikes/m8_scale_travel/core/data_root.gd` | - | new |
| `M8EconomySiege` | `game/travel/m8_economy_siege.gd` | `spikes/m8_scale_travel/civic/m8_economy_siege.gd` | - | in game; 1 drifted spike copy |
| `M8Rng` | `game/core/rng.gd` | `spikes/m8_scale_travel/core/m8_rng.gd` | - | new |
| `M8Session` | `game/travel/m8_session.gd` | `spikes/m8_scale_travel/core/m8_session.gd` | - | in game; 1 drifted spike copy |
| `Masonry` | `game/world/masonry.gd` | `spikes/m5_dungeons/world/masonry.gd` | cottages, hamlet, m4_dungeon, m4_structures, m5_structures, nav, perf, rig, world | in game; 8 drifted spike copies |
| `MaterialAudio` | `game/surfaces/material_audio.gd` | `spikes/m4_dungeon/surfaces/material_audio.gd` | - | in game; 1 drifted spike copy |
| `MatterActors` | `game/matter/matter_actors.gd` | `spikes/hamlet/matter/matter_actors.gd` | - | in game; spike copies identical |
| `MatterDeeds` | `game/matter/matter_deeds.gd` | `spikes/hamlet/matter/matter_deeds.gd` | - | in game; spike copies identical |
| `MatterRegion` | `game/matter/matter_region.gd` | `spikes/hamlet/matter/matter_region.gd` | - | in game; spike copies identical |
| `MatterRegistry` | `game/matter/matter_registry.gd` | `spikes/hamlet/matter/matter_registry.gd` | - | in game; 1 drifted spike copy |
| `MatterView` | `game/matter/matter_view.gd` | `spikes/hamlet/matter/matter_view.gd` | - | in game; 1 drifted spike copy |
| `MatterWatch` | `game/matter/matter_watch.gd` | `spikes/hamlet/matter/matter_watch.gd` | - | in game; spike copies identical |
| `MissionDungeonBuilder` | `game/world/dungeons/mission_dungeon_builder.gd` | `spikes/m5_dungeons/dungeons/mission_dungeon_builder.gd` | - | in game; 1 drifted spike copy |
| `MissionGraph` | `game/world/dungeons/mission_graph.gd` | `spikes/m5_dungeons/dungeons/mission_graph.gd` | - | in game; 1 drifted spike copy |
| `MissionLint` | `game/world/dungeons/mission_lint.gd` | `spikes/m5_dungeons/dungeons/mission_lint.gd` | - | in game; 1 drifted spike copy |
| `MonsterAI` | `game/monsters/monster_ai.gd` | `spikes/m5_bestiary/bestiary/monster_ai.gd` | - | in game; 1 drifted spike copy |
| `MonsterData` | `game/monsters/monster_data.gd` | `spikes/m5_bestiary/bestiary/monster_data.gd` | - | in game; 1 drifted spike copy |
| `MonsterPalette` | `game/monsters/monster_palette.gd` | `spikes/m5_bestiary/bestiary/monster_palette.gd` | - | in game; 1 drifted spike copy |
| `MonsterRigBuilder` | `game/monsters/monster_rig_builder.gd` | `spikes/m5_bestiary/bestiary/monster_rig_builder.gd` | - | in game; 1 drifted spike copy |
| `NavHelpers` | `game/nav/nav_helpers.gd` | `spikes/hamlet/nav/nav_helpers.gd` | nav | in game; spike copies identical |
| `NeedsSim` | `game/surfaces/needs_sim.gd` | `spikes/m4_dungeon/surfaces/needs_sim.gd` | - | in game; 1 drifted spike copy |
| `NotablesV2Sim` | `game/people/notables/notables_v2_sim.gd` | `spikes/m6_notables_v2/notables/notables_v2_sim.gd` | - | in game; 1 drifted spike copy |
| `NpcAssembler` | `game/people/villagers/npc_assembler.gd` | `spikes/hamlet/villagers/npc_assembler.gd` | villagers | in game; 2 drifted spike copies |
| `NpcDummy` | `game/actors/player/npc_dummy.gd` | `spikes/hamlet/actors/player/npc_dummy.gd` | rig | in game; 1 drifted spike copy |
| `NpcLook` | `game/world/plans/npc_look.gd` | `spikes/m5_dungeons/world/plans/npc_look.gd` | hamlet, m4_dungeon, nav, rig, villagers | in game; spike copies identical |
| `Opening` | `game/people/opening.gd` | `spikes/hamlet/people/opening.gd` | - | in game; spike copies identical |
| `PatronBuilder` | `game/world/patron_builder.gd` | `spikes/m5_dungeons/world/patron_builder.gd` | hamlet, m4_dungeon, nav, perf, rig, villagers, world | in game; 2 drifted spike copies |
| `PeopleData` | `game/people/people_data.gd` | `spikes/hamlet/people/people_data.gd` | - | in game; spike copies identical |
| `PeopleEnums` | `game/people/people_enums.gd` | `spikes/hamlet/people/people_enums.gd` | - | in game; spike copies identical |
| `PeopleRng` | `game/people/people_rng.gd` | `spikes/hamlet/people/people_rng.gd` | - | in game; spike copies identical |
| `PeopleSim` | `game/people/people_sim.gd` | `spikes/hamlet/people/people_sim.gd` | - | in game; spike copies identical |
| `PersonStore` | `game/people/person_store.gd` | `spikes/hamlet/people/person_store.gd` | - | in game; spike copies identical |
| `PickpocketSim` | `game/stealth/pickpocket.gd` | `spikes/m5_stealth_gather/stealth/pickpocket.gd` | - | in game; 1 drifted spike copy |
| `PlanRng` | `game/core/rng.gd` | `spikes/hamlet/grammar/plan_rng.gd` | cottages, villagers | new; 3 copies, 3 versions |
| `PlayerController` | `game/actors/player/player_controller.gd` | `spikes/hamlet/actors/player/player_controller.gd` | rig | in game; 2 drifted spike copies |
| `PlayerQuestLog` | `game/quests/player_quest_log.gd` | `spikes/m4_quests/quests/player_quest_log.gd` | - | in game; 1 drifted spike copy |
| `PlayerSlots` | `game/core/commands/player_slots.gd` | `spikes/m5_dungeons/core/commands/player_slots.gd` | hamlet, m4_dungeon | in game; spike copies identical |
| `PoliticalActions` | `game/people/notables/political_actions.gd` | `spikes/m6_notables_v2/notables/political_actions.gd` | - | in game; 1 drifted spike copy |
| `PrisonerBuilder` | `game/world/prisoner_builder.gd` | `spikes/m5_dungeons/world/prisoner_builder.gd` | hamlet, m4_dungeon, nav, perf, rig, villagers, world | in game; 2 drifted spike copies |
| `QuestData` | `game/quests/quest_data.gd` | `spikes/m4_quests/quests/quest_data.gd` | - | in game; 1 drifted spike copy |
| `QuestDirector` | `game/quests/quest_director.gd` | `spikes/m4_quests/quests/quest_director.gd` | - | in game; 1 drifted spike copy |
| `RainFX` | `game/rendering/weather/rain_fx.gd` | `spikes/rig/rendering/weather/rain_fx.gd` | perf, world | in game; spike copies identical |
| `RatPack` | `game/actors/critters/rat_pack.gd` | `spikes/hamlet/actors/critters/rat_pack.gd` | perf, rig, world | in game; 1 drifted spike copy |
| `RegionBuilder` | `game/world/region_builder.gd` | `spikes/hamlet/world/region_builder.gd` | nav, perf, rig, world | in game; 2 drifted spike copies |
| `RegionSchedules` | `game/travel/region_schedules.gd` | `spikes/m8_scale_travel/scale/region_schedules.gd` | - | in game; 1 drifted spike copy |
| `RegionStructures` | `game/world/region_structures.gd` | `spikes/hamlet/world/region_structures.gd` | nav, perf, rig, world | in game; 2 drifted spike copies |
| `RenderFeatures` | `game/rendering/render_features.gd` | `spikes/rig/rendering/render_features.gd` | perf, world | in game; spike copies identical |
| `RigActor` | `game/actors/player/rig_actor.gd` | `spikes/m4_dungeon/actors/rig_actor.gd` | hamlet, rig | in game; 3 drifted spike copies |
| `RigAnimator` | `game/rig/rig_animator.gd` | `spikes/m4_dungeon/rig/rig_animator.gd` | hamlet, rig, villagers | in game; 2 drifted spike copies |
| `RigArena` | `game/rig/rig_arena.gd` | `spikes/hamlet/rig/rig_arena.gd` | rig | in game; 1 drifted spike copy |
| `RigParts` | `game/rig/rig_parts.gd` | `spikes/m5_dungeons/rig/rig_parts.gd` | hamlet, m4_dungeon, rig, villagers | in game; 1 drifted spike copy |
| `RigStyle` | `game/rig/rig_style.gd` | `spikes/m4_dungeon/rig/rig_style.gd` | hamlet, rig, villagers | in game; spike copies identical |
| `RigStyleDefaults` | `game/rig/rig_style_defaults.gd` | `spikes/m4_dungeon/rig/rig_style_defaults.gd` | hamlet, rig | in game; 2 drifted spike copies |
| `RigVillage` | `game/actors/player/rig_village.gd` | `spikes/hamlet/actors/player/rig_village.gd` | - | in game; spike copies identical |
| `RigWorld` | `game/rig/rig_world.gd` | `spikes/m4_dungeon/rig/rig_world.gd` | hamlet, rig | in game; 2 drifted spike copies |
| `SgData` | `game/gather/sg_data.gd` | `spikes/m5_stealth_gather/core/sg_data.gd` | - | in game; 1 drifted spike copy |
| `SgRng` | `game/core/rng.gd` | `spikes/m5_stealth_gather/core/sg_rng.gd` | - | new |
| `SgSession` | `game/gather/sg_session.gd` | `spikes/m5_stealth_gather/core/sg_session.gd` | - | in game; 1 drifted spike copy |
| `SimReactor` | `game/monsters/sim_reactor.gd` | `spikes/m5_bestiary/bestiary/sim_reactor.gd` | - | in game; 1 drifted spike copy |
| `SimpleCraftSim` | `game/crime/simple_craft_sim.gd` | `spikes/m7_craft_crime/craft/simple_craft_sim.gd` | - | in game; 1 drifted spike copy |
| `SiteSource` | `game/world/hamlet/site_source.gd` | `spikes/hamlet/hamlet/site_source.gd` | - | in game; 1 drifted spike copy |
| `SituationDensityDirector` | `game/quests/density_director.gd` | `spikes/m5_quests_director/quests/density_director.gd` | - | in game; 1 drifted spike copy |
| `SkeletonBuilder` | `game/world/skeleton_builder.gd` | `spikes/m5_dungeons/world/skeleton_builder.gd` | hamlet, m4_dungeon, nav, perf, rig, villagers, world | in game; 2 drifted spike copies |
| `SliceBuilder` | `game/world/slice_builder.gd` | `spikes/hamlet/world/slice_builder.gd` | nav, perf, rig, world | in game; 2 drifted spike copies |
| `Spiders` | `game/actors/critters/spiders.gd` | `spikes/hamlet/actors/critters/spiders.gd` | perf, rig, world | in game; 1 drifted spike copy |
| `StealthSim` | `game/stealth/stealth_sim.gd` | `spikes/m5_stealth_gather/stealth/stealth_sim.gd` | - | in game; 1 drifted spike copy |
| `StreamWalker` | stays a test project | `spikes/stream/actors/walker.gd` | - | new |
| `SurfaceConditions` | `game/world/surface_conditions.gd` | `spikes/hamlet/world/surface_conditions.gd` | nav, perf, rig, world | in game; spike copies identical |
| `SwimController` | `game/surfaces/swim_controller.gd` | `spikes/m4_dungeon/surfaces/swim_controller.gd` | - | in game; 1 drifted spike copy |
| `TraderBuilder` | `game/world/trader_builder.gd` | `spikes/m5_dungeons/world/trader_builder.gd` | hamlet, m4_dungeon, nav, perf, rig, villagers, world | in game; 2 drifted spike copies |
| `TravelSim` | `game/travel/travel_sim.gd` | `spikes/m8_scale_travel/travel/travel_sim.gd` | - | in game; 1 drifted spike copy |
| `TrialSim` | `game/crime/trial_sim.gd` | `spikes/m7_craft_crime/crime/trial_sim.gd` | - | in game; 1 drifted spike copy |
| `Underwater` | `game/rendering/water/underwater.gd` | `spikes/rig/rendering/water/underwater.gd` | perf, world | in game; spike copies identical |
| `UnderworldSim` | `game/crime/underworld_sim.gd` | `spikes/m7_craft_crime/crime/underworld_sim.gd` | - | in game; 1 drifted spike copy |
| `ValleySave` | `game/core/save_game.gd` | `spikes/m4_quests/core/valley_save.gd` | - | new |
| `ValleySurfaces` | `game/surfaces/valley_surfaces.gd` | `spikes/m4_dungeon/surfaces/valley_surfaces.gd` | - | in game; 1 drifted spike copy |
| `ViewModel` | `game/rig/view_model.gd` | `spikes/hamlet/rig/view_model.gd` | rig | in game; spike copies identical |
| `VillagerBodyBuilder` | `game/people/villagers/villager_body_builder.gd` | `spikes/hamlet/villagers/villager_body_builder.gd` | villagers | in game; 1 drifted spike copy |
| `VillagerBuilder` | `game/world/villager_builder.gd` | `spikes/m5_dungeons/world/villager_builder.gd` | hamlet, m4_dungeon, nav, perf, rig, villagers, world | in game; 2 drifted spike copies |
| `VillagerPalette` | `game/people/villagers/villager_palette.gd` | `spikes/hamlet/villagers/villager_palette.gd` | villagers | in game; 2 drifted spike copies |
| `VillagerRng` | `game/core/rng.gd` | `spikes/hamlet/villagers/villager_rng.gd` | - | new |
| `VillagerRosters` | `game/people/villagers/rosters.gd` | `spikes/hamlet/villagers/rosters.gd` | villagers | in game; spike copies identical |
| `Vitals` | `game/combat/vitals.gd` | `spikes/m4_dungeon/combat/vitals.gd` | hamlet | in game; spike copies identical |
| `VoxelFlame` | `game/rendering/voxel_flame.gd` | `spikes/rig/rendering/voxel_flame.gd` | perf, world | in game; spike copies identical |
| `VoxelNpc` | `game/actors/voxel_npc.gd` | `spikes/hamlet/actors/voxel_npc.gd` | perf, rig, villagers, world | in game; 1 drifted spike copy |
| `VoxelPalette` | `game/world/voxel_palette.gd` | `spikes/m5_dungeons/world/voxel_palette.gd` | cottages, hamlet, m4_dungeon, m4_structures, m5_structures, nav, perf, rig, stream, villagers, world | in game; 12 drifted spike copies |
| `VoxelRig` | `game/rig/voxel_rig.gd` | `spikes/m5_dungeons/rig/voxel_rig.gd` | hamlet, m4_dungeon, rig, villagers | in game; 1 drifted spike copy |
| `WarbandBattle` | `game/travel/warband_battle.gd` | `spikes/m8_scale_travel/battle/warband_battle.gd` | - | in game; 1 drifted spike copy |
| `WaterBodies` | `game/rendering/water/water_bodies.gd` | `spikes/rig/rendering/water/water_bodies.gd` | perf, world | in game; spike copies identical |
| `WaterRipples` | `game/rendering/water/water_ripples.gd` | `spikes/rig/rendering/water/water_ripples.gd` | perf, world | in game; 3 drifted spike copies |
| `WaterStyle` | `game/rendering/water_style.gd` | `spikes/m5_dungeons/rendering/water_style.gd` | m4_dungeon, perf, rig, world | in game; 2 drifted spike copies |
| `WeaponKit` | `game/combat/weapon_kit.gd` | `spikes/m4_dungeon/combat/weapon_kit.gd` | hamlet, rig | in game; 1 drifted spike copy |
| `Weather` | `game/world/weather.gd` | `spikes/hamlet/world/weather.gd` | nav, perf, rig, world | in game; 1 drifted spike copy |
| `WorldSilhouettes` | `game/travel/world_silhouettes.gd` | `spikes/m8_scale_travel/scale/world_silhouettes.gd` | - | in game; 1 drifted spike copy |
| `WorldlineView` | `game/ui/worldline_view.gd` | `spikes/m4_quests/ui/worldline_view.gd` | - | in game; 1 drifted spike copy |
<!-- integration-map:class-map:end -->
