# LATER: what was seen and not touched

Kept by QA on the lead's order (`SLICE_PLAN.md` sections 4.6 and 5). **A list, not a judgement:** each row is what a lane wrote in its own STATUS file, or QA found, and nobody has written that it was done.
First made 2026-12-23, 01:38 UTC, from every STATUS file at hub commit `e18e3eee9`, read whole by three readers; QA sampled about a dozen rows against their sources, not all.

Struck since: L-114, L-052 (2026-12-23, 03:10 UTC; the table's counts are those of the first day).

**How to use it**
- **Lanes:** done, or no longer true? Say so in your STATUS with the row's id ("L-123 done, sha"); QA strikes it. Do not edit here. New things seen and not touched go into your STATUS as before.
- **Ids stay.** A struck row keeps its number; new rows get new numbers.
- **Source:** lane letter and line at `e18e3eee9` (`W:120` is `STATUS_W.md` line 120; `A` is `STATUS.md`). `git show e18e3eee9:docs/cloud/STATUS_W.md | sed -n 120p`. A question mark behind an owner is the reader's guess.
- Work a lane has in hand is not here, nor what each lane asks to have photographed, beyond one row a lane.

| # | Slice row | Faults | Unfinished | Not proved | Decisions | Open |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Worlds | 1 | 2 | 1 | 3 | 7 |
| 2 | The open country | 9 | 3 | 3 | 5 | 20 |
| 3 | Biomes and scenic places | 4 | 5 | 7 | 2 | 18 |
| 4 | Settlements and cultures | 7 | 14 | 2 | 1 | 24 |
| 5 | Dungeons | 8 | 10 | 9 | 5 | 32 |
| 6 | Bosses | 1 | 2 | 0 | 0 | 3 |
| 7 | Combat and movement | 10 | 5 | 4 | 1 | 20 |
| 8 | Quests | 2 | 2 | 3 | 3 | 10 |
| 9 | Politics and war | 4 | 7 | 5 | 3 | 19 |
| 10 | Economy | 8 | 11 | 0 | 7 | 26 |
| 11 | A life | 11 | 20 | 4 | 8 | 43 |
| 12 | Drawn in | 5 | 2 | 2 | 1 | 10 |
| 13 | A world that evolves | 5 | 2 | 0 | 4 | 11 |
| 14 | Modular | 0 | 12 | 0 | 2 | 14 |
| 15 | Sound, screens, saves, speed | 32 | 8 | 9 | 6 | 55 |
| - | Tooling, tests, repository | 31 | 11 | 22 | 1 | 65 |
| | **All** | 138 | 116 | 71 | 52 | **377** |

Another 112 may be closed already: last section.


## 1. Worlds

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-001 | Roads on the v2 world map run in right-angle steps (grid A*) | worldgen | fault | V:15 |
| L-002 | start.place is not in data/config/schema.json, so New Journey cannot start at a settlement although JourneyPlaces and SettlementPlanner.start_record support it | cloud C | unfinished | F:114; F:169; F:225 |
| L-003 | Twelve look settings are read by nothing (storeys_max, clutter, flora_density, age_bias, variety, style_spread, helmet_vision and five more). | look, worldgen? | unfinished | DUET:14 |
| L-004 | The v2 map pictures (docs/prod/worldgen/pics/v2_map_*) wait for the PC's judgement | PC | not proved | V:15 |
| L-005 | The default world.generator is untouched: making v2 the default is still the lead's switch | lead | decision | V:22; V:1 |
| L-006 | history.epoch_years: left at its default (100) a journey still opens on the 5-year prologue; honouring 100 moves every digest and adds about 1 s. | lead | decision | C:70, C:315, C:486 |
| L-007 | Should world.generator be offered in the advanced menu before its v2 pictures are approved? | lead | decision | C:486 |

## 2. The open country

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-008 | Scenes beside the road can change in the player's view at the edge of a two-hour spell (WAYSIDE.md limits) | U | fault | U:228; U:251 |
| L-009 | The pager holds a block with sites until every site prefab of the valley has grown (about 60 s after load); the first ride may meet a building still growing; per-site readiness asked | cloud D | fault | F:60; F:116; F:125 |
| L-010 | test_living_valley_integrated V5 (walkability tour) fails on the base: the tour visited 1 of 7 places, 28/29. | worldgen? | fault | A:281, D:95 |
| L-011 | In split screen the arrival card covers every view and swallows input while one local player waits for ground. | worldgen (D) | fault | D:213 |
| L-012 | On a bench behind a shoulder of the mountains the unseen wall crosses walkable ground. | worldgen (D) | fault | D:359 |
| L-013 | North of Belorgard's border the river stands above ground beside it at 2 of 19,600 places, by 0.12 m at worst. | worldgen (D) | fault | D:487, D:360 |
| L-014 | Site and far jobs share the one low-priority worker thread with block jobs on 4-thread machines (up to 0.7 s queueing). | worldgen (D) | fault | D:647 |
| L-015 | At (640, 30) the live ground lies 1.6 m below the design height, so a body released there drops 1.6 m. | worldgen (D) | fault | D:647 |
| L-016 | test_ride_roads red in every seed: east_farmland_lane meets VoxelDressing/CraftCollision_37 at (108.4, 17.6), and site entrances' collision stands on roads. | motion, worldgen | fault | GT3:42 |
| L-017 | Coastal sailing (coastal_voyage.gd) is headless only: the valley has no coast or harbour; it waits for the world lanes. | worldgen, N | unfinished | N:247; N:299 |
| L-018 | Grass tufts along the terrace lips as instances were not built; a 3-voxel drape stands in for them. | nature? | unfinished | D:487 |
| L-019 | One far mesh per page was not built; one_ground was judged enough without it. | worldgen (D) | unfinished | D:610 |
| L-020 | With the country on, test_w_travel_live is 19/22: the arrival hold in far hamlets never gets ready headless; needs a real run. | lead (PC), W | not proved | W:351-352 |
| L-021 | The raised far rim makes the ring's south end about 80 m higher, 2 km off; whether it reads as mountains or as a wall was not judged. | lead (PC) | not proved | D:591, D:594 |
| L-022 | Depth precision and draw calls at the 4.2 km far plane were not checked. | lead (PC) | not proved | D:488 |
| L-023 | The region is off by default (only REALM_REGION=1 turns it on, no menu switch); no site dungeon, kind, boss or loot is reachable from New Journey until claude/prod-look-default-on lands | lead / PC | decision | DB:222; DB:37; S:45 |
| L-024 | Left to the PC: REALM_FAR_TREES_256 for Belorgard, undergrowth as instances, the far ground's tints and 2.5 m sink, and far trees past 480 m. | lead (PC) | decision | D:264 |
| L-025 | Should the 1 m terraces up to the unseen wall be climbable at all? The wall still stops the player. | lead (PC) | decision | D:598 |
| L-026 | With the region on, Belorgard's upper channel carries water where the approved village has a dry bed; the PC was asked to allow it. | lead (PC) | decision | D:352 |
| L-027 | The country beyond the valley is off by default (REALM_REGION=1); with it 19 more New Journey settings change the walked world. | lead | decision | DUET:14, DUET:69, C:313 |

## 3. Biomes and scenic places

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-028 | All looks together (towns, tolls, carts included) come every 72-104 s at a walk and 51-68 s at a sprint, denser than the owner's aim | Y | fault | Y:17; Y:65 |
| L-029 | One alpine border post floats 0.42 m off the ground at one end | L | fault | L:25; L:19 |
| L-030 | The road-watch checkpoint's lantern casts no light. | WS9 (light pool) | fault | A:441 |
| L-031 | test_nature N9: 489 tree crowns collide below 2.9 m on prod-nature a305a120 (green at a215626b). | nature | fault | GT2:32 |
| L-032 | No owls or bats: WildlifeHerds has no bodies for them | creatures? | unfinished | U:229 |
| L-033 | Beasts and ghosts in encounters and country dens have no bodies: card fights by odds, blocked on a beast spawner outside the PC's combat file | PC monsters lane, then Y | unfinished | Y:56; Y:121; Y:145 |
| L-034 | Bodies wanted: wolf, dire_boar, cave_bear, hedge_goblin, giant_spider, moor_hound, gloom_moth, black_dog, barrow_wight, red_deer, elk, roe_deer, werewolf, draugr, rabbit, wildfowl, crow_murder, carrion_hound | PC monsters (creatures) | unfinished | Y:62; Y:113; Y:143 |
| L-035 | The region has no coast, so shipwrecks stand only on lake shores | worldgen | unfinished | L:25; L:19 |
| L-036 | Map tints for olive_terraces #a3a05a, laurel_forest #2f6a3a, cactus_scrub #cdb487 are to go into biome_tints.json | worldgen | unfinished | L:117 |
| L-037 | Lane U's PC photo lists (WAR, CROWNS, TRAFFIC, WAYSIDE, RUMOURS.md) and its look specs per party, scene and animal are still owed; no frames taken | PC | not proved | U:55; U:107; U:221; U:222 |
| L-038 | The ten nature kinds' acts (WC6) are SKIP until claude/prod-nature is in cloud-z-all; then test_wild_country_places with fine flora and a new density count on three seeds | Y | not proved | Y:38; Y:54; Y:200 |
| L-039 | WC3 (a country place hidden by a rise, live) is a SKIP: no such spot on the walked routes of seeds 11, 13 and 5 | Y | not proved | Y:38; Y:200 |
| L-040 | Lane Y's PC photo lists (PLACES, ENCOUNTERS, VILLAINS, COUNTRY.md) are all owed; no frames at all were taken | PC | not proved | Y:40; Y:60 |
| L-041 | A country journey over months (winter, famine, resettling of dens) was never played, only pure tests | Y | not proved | Y:57 |
| L-042 | GPU cost of the biome looks and draw calls of the merged biome branch were never measured on the PC | PC | not proved | L:82; L:13 |
| L-043 | Lane L's PC camera places (biome looks, flora, landforms, 40 POI places, roadside) are owed; all frames so far are llvmpipe, the look is still the PC's to judge | PC | not proved | L:11; L:15; L:49; L:79 |
| L-044 | Wet cold uplands (-2..8 C, rain 1.0, from 300 m; 6% of wet-world land) fit no biome; widening highland_moor would fix it but it is in both default plans | PC | decision | L:116 |
| L-045 | ground_confetti still finds 1,457 lone voxels in the region dump (RegionBuilder) and flora.gd root-flare tips; lead to allow the edit, make it report-only or drop the region from the gate | lead | decision | G:28; G:36; I:40 |

## 4. Settlements and cultures

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-046 | TownNav knows no house at about (29 to 40, 11 to 21) in the merged country, so its routes lead into it. | Z | fault | MQ:146 |
| L-047 | HamletPeople._expand fails ('String to Array') on name rules written as one string (goblin_warren, imperial, wellfolk, hearthfolk); SettlementPeople only works round the top-level ones | owner of HamletPeople | fault | F:71 |
| L-048 | Inside a settlement the game still says Belorgard (cloud D's places fix awaited) | cloud D | fault | F:226 |
| L-049 | Three of 12 raised towns and cities hold under three quarters of their tier's least homes (21-23 of 32 on rough deepwood); test_settlement_tiers 15/17 | F | fault | F:261 |
| L-050 | Raised towns are not reliably denser at the heart (second failing check of test_settlement_tiers): converging lanes crowd out the inner frontage | F | fault | F:262 |
| L-051 | Two imperial cottages three wide leave under 0.9 m to the double bed (test_house_room). | worldgen | fault | GT3:41 |
| L-052 | ~~settlement_crowd.gd: _link and the join grid append to a copy, so the townsfolk's street net has no edges.~~ **Done, e2dfe0e2e, with `copy_write_lint`** | people, Z | fault | STATUS_QA |
| L-053 | Four kinds of building still have no keeper or purpose: gallows, gibbet, scaffold, aqueduct. | CT | unfinished | CT:15 |
| L-054 | No country in the ten seeds scanned has three peoples; of 16 v2 seeds only few_large gave two towns and a village of different cultures (three settlements a region). | worldgen? | unfinished | CT:15; CT:146-147 |
| L-055 | The rules panel refuses culture.count 10: it supports 2 to 8. | worldgen, T? | unfinished | CT:147 |
| L-056 | The ten joined kinds (money changer, guildhall, market hall, hospital, academy, library, theatre, arena, bathhouse, brewery) exist only with the country on, in a city. | CT | unfinished | CT:198 |
| L-057 | What a house needs from the planner is listed in TOWNS.md section 5: true door heights (door y is about 10 m off), counters, signs, yards, quays, benches, a well piece. | worldgen (PC) | unfinished | CT:151-152; CT:144 |
| L-058 | The towns outside the valley are still Belorgard renamed (AUDIT_2 #2), so a host's march is time passing at the muster field and not a walk elsewhere; U is named for the trip card | Z / lead / U | unfinished | U:150; U:172; U:174 |
| L-059 | Arriving in an outlying town is not told to the player | not Y's; Z / worldgen? | unfinished | Y:190 |
| L-060 | Settlement people have no work props and no barks yet | F | unfinished | F:96 |
| L-061 | Settlement inn interiors need the inn lane's door contract (SETTLEMENTS.md 16 c), and step 7's list of missing interiors was never reported done | inn lane / F | unfinished | F:227; F:173; F:152 |
| L-062 | Classic worlds have no towns at all unless a plan hamlet has tier 2+, so F's town layer is not met in play and has no frames | F / worldgen? | unfinished | F:272 |
| L-063 | S's interior blueprints for houses are only data and a validator; the hook that builds them is a proposal (INTERIORS.md section 8) | PC / CT? | unfinished | S:22 |
| L-064 | claude/project-thread-izc7iu 4d8c51cd (hamlet ground cover in clumps, voxel_palette.pick index clamp) waits for merge after a look at hamlet green and gardens on the PC | lead / PC | unfinished | G:10; G:35 |
| L-065 | Weeds on cleared plots (hamlet_realizer.gd) were not put into clumps | G | unfinished | G:36 |
| L-066 | The road patrol pair and the minstrel himself were left as rigs for the AI track; only their props stand. | people? | unfinished | A:442 |
| L-067 | Draw calls in a settlement: calculated worst 198 of 350, the PC measured 400-500 on an older head; the gap is unexplained and animals are not counted | PC (perf) | not proved | F:222 |
| L-068 | Lane P's PC looks are owed: Tobble's inn seat in the first inn frame, the granary queue, the quarrel pairs on the square, the crowd before the ruin | PC | not proved | P:8; P:10; P:28 |
| L-069 | The farmstead's gateway is an open gap between two posts; whether it gets a gate piece was left to the PC. | lead (PC) | decision | D:191 |

## 5. Dungeons

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-070 | test_db_after_reach AR6 was red 3 of 3 runs, also on z-step34: after a cleared site turns "haunted", the second descent does not end below. Look at the second SiteDescent.go. | DB, Z | fault | T:126 |
| L-071 | Branch claude/cloud-s-interiors is held out: three data gates are red there (datalint 510 U201 on dungeon blueprint props, dungeon_blueprints B01, mod_lint cover of 19 files). | S | fault | CT:174; CT:221-222; CT:231-232 |
| L-072 | Foes still walk through shut doors in site dungeons; DB waits for claude/fix-foes-come on trial, then must replay the kinds it changes | PC dungeons / DB | fault | DB:191; DB:83; DB:111 |
| L-073 | Entering a site dungeon level that was not prefetched costs a 1 to 3 s build on the main thread. | dungeons | fault | DUET:17, DUET:10 |
| L-074 | Reliquary checks 4B, 4C and 6D are red on prod-dungeon-ends b4118e88 and were red before it. | dungeons | fault | GT3:142 |
| L-075 | One of 13 real-time barrow runs ended in a loop of 28 downs (tree B, 210336_weapons-barrow). | weapons, dungeons | fault | GT4:60 |
| L-076 | test_ws8_dungeon_occupants W3 waits 40 frames, but the spider's new warning needs 51 since abf0a0a5: raise the test's loop to 80. | dungeons | fault | GT4:96 |
| L-077 | The barrow's foes do not come to a player who stands in sight (fix-foes-come is on trial-s4b, not on Z's batch). | Z | fault | AUDIT_4 #4 |
| L-078 | The Vault keeps no save: on leaving there is only Leave or Stay, and F5/F9 there are not covered. | MQ | unfinished | MQ:108-109 |
| L-079 | Life-after sites need their looks made: a guarded mouth, a resettled mine, a looted barrow, a haunted crypt (AFTER.md, 'looks to make') | PC dungeons? | unfinished | DB:212 |
| L-080 | Playing every dungeon kind by keys from door to door (small and large, hero of the level and three below, PLAY.md one row a run) is not begun | DB | unfinished | DB:76; DB:186 |
| L-081 | No e2e proves the way out after the boss, and some dungeon choices are only words with no use point (judge steps 4-5) | DB | unfinished | DB:85 |
| L-082 | About 55 new props named by the 177 new room blueprints are still to be made | PC | unfinished | DB:256 |
| L-083 | The 12 new site entrance pieces are not mounted in the world: the region's mouths are still RegionSites prefabs | PC region | unfinished | DB:264 |
| L-084 | Mine entrances do not use the landforms' cave mouths yet | L | unfinished | L:25 |
| L-085 | Set pieces dropped because they fit no generated room: burial ship, chasm edge, headframe; skiff, dock basin, orrery, spiral stair and telescope were shrunk | S | unfinished | S:31 |
| L-086 | Puzzle verbs other than look and force have no puzzle panel (API is ready: ValleySiteDungeons.use_s_point) | PC UI | unfinished | S:50 |
| L-087 | The 'look' block (form, material, light) for the dungeon prop vocabulary was named next and never reported done | S | unfinished | S:70 |
| L-088 | The Esc proof entered the Vault by the travel call, not by clicking "Depart for Vault". | T | not proved | T:9 |
| L-089 | Lane DB's PC photo lists (KINDS, BOSSES, LOOT, DIFFICULTY, AFTER.md) are all still owed, plus the new 'heavy' telegraph colour for strokes no guard holds; nothing of DB was seen on a GPU | PC | not proved | DB:38; DB:206; DB:188 |
| L-090 | The measured bot run over 25 kinds x 4 sizes x 3 skills x 4 settings is not complete (deep delves outstanding); earlier boss numbers in BOTS.md are not valid because bots never stepped the boss fight | DB | not proved | DB:73; DB:181; DB:239 |
| L-091 | Lane K's GPU frames of site dungeon rooms (site_dungeon_viewer.gd --shots) are owed | PC | not proved | K:11 |
| L-092 | Lane S's PC looks (banner lines, clue toasts) are owed | PC | not proved | S:21 |
| L-093 | At the dungeons' origin x = 8192 a float steps 0.98 mm: nobody has seen whether a first-person weapon shimmers there; 2048 is the way back. | lead (PC) | not proved | D:84 |
| L-094 | Water in site dungeons is checked only on a laid basin: seed 1 cuts no pool into a mounted level. | dungeons | not proved | DUET:10 |
| L-095 | test_site_dungeon_play: two kinds of dungeon had still not been played through on prod-roost 66a0541c. | dungeons | not proved | GT3:64, GT:22 |
| L-096 | The Vault, under B2's hole: the test's walker finds no way out of the 408 cells (VW2, VW3 on 9b16c359); whether a player climbs out is open. | dungeons | not proved | GT3:60, GT3:172 |
| L-097 | Below ground E takes the player out from anywhere when nothing is in reach (it now says so); should it need nearness to the stair? | lead | decision | T:16 |
| L-098 | POIs crypt and smugglers_cove are not tagged dungeon_entry, so those kinds get no mouth from them; tagging moves pinned region digests | PC region | decision | DB:265 |
| L-099 | Deep delves need dungeon.depth 5-6 while the default is [1, 3], so a default journey has none | DB / PC region? | decision | DB:266 |
| L-100 | Rule B04 (8 x 8 m clear square in a fight room) is stricter than the PC's 8 m disc (B11), leaving 9 m fight rooms almost bare; S would drop B04 on the lead's word | lead / PC | decision | S:25 |
| L-101 | Six rooms were made non-fight by judgement (flood causeway, lava magma bridge, flood overlook, basalt ledge, lair nest, shared cistern); for the lead to confirm | lead | decision | S:29 |

## 6. Bosses

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-102 | The ledger's 'tactics' card (ledger_specs.gd engage/strike over BossEncounterSim) lets a boss be fought a second time; proposal to drop the two verbs | PC UI | fault | DB:58; DB:271 |
| L-103 | Two pairs of dungeon kinds share one boss: crypt and spire both bone_lich, delve_hold and warren both goblin_warchief; own bosses wanted | DB | unfinished | DB:57; DB:85 |
| L-104 | Bodies missing for DB's kinds: a true dragon, kobold-like servants, a hive worker, a gaoler, the household ghost lady, animated books | PC monsters (creatures) | unfinished | DB:263 |

## 7. Combat and movement

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-105 | test_valley_saddle on the join: a cut on foot misses now and then, only 2 of 4 runs green; in an earlier run the planted heavier cut never started. | W, weapons? | fault | W:15; W:10 |
| L-106 | Wolves can rob a beaten hero (the victor kind "environment"). | combat? (not X) | fault | X:199; X:203 |
| L-107 | Any open card still pauses the enemies, also in the middle of a fight: a player can pause a fight by opening a card. | N | fault | N:110 |
| L-108 | QA's PT3 is red: the bout goes on when the hero is down. | lead (PC) | fault | MQ:121 |
| L-109 | A shield on the arm changes nothing in RigActor.receive_hit: only the weapon's block_eff counts | combat (weapons) | fault | DB:190 |
| L-110 | On QA's explorer route the W key stuck on terrain 5 times (the walk fallback had to carry the body on) | QA / PC? | fault | Y:167 |
| L-111 | test_walk_smooth red for horse@144 on cloud-ct-work 7e1c3003. | motion | fault | GT:29 |
| L-112 | Every heavy arm wins 10 of 10 fights, on the base too (212235_weapons-axebase). | weapons | fault | GT3:147 |
| L-113 | A caster in a pack of loose foes is staggered and gets no spell off in five tries (EF4, EF5 on fix-bare-foes 47e62627). | weapons, creatures? | fault | GT4:8, GT4:78 |
| L-114 | ~~A horse ridden or whistled into the river below the millpond, (-58, 20), never comes out; the rider cannot get down at some spots. Also on trial-s4b 7e57eec6b.~~ **Done, 0ae4f9763; QA rode her out on `cloud-z-one` 471e85e2f** | Z, mounts lane (PC) | fault | AUDIT_4 #1 |
| L-115 | Perk verbs and the riposte window in combat are not built. | X, SK? | unfinished | X:178-179 |
| L-116 | The setting combat.destruction was demoted because nothing breaks voxels live in the valley. | T | unfinished | T:94; T:110 |
| L-117 | The writing table for magic has no desk model and the alley's pages no bundle. | lead (PC) | unfinished | SK:37; SK:250-251 |
| L-118 | The duel encounter has no yield rule | Y | unfinished | Y:123 |
| L-119 | A horse left standing in the country is not held for live ground when a save is loaded. | worldgen (D) | unfinished | D:93 |
| L-120 | The marksman's arrow is probably stepped twice a tick and so flies at twice its 34 m/s; read in the code, not measured, not touched. | Z, combat | not proved | SK:35; SK:255-257 |
| L-121 | The camera's lens-in-mesh count (camera_sweep.gd, phase two) was never finished: killed for memory six times; then the meshes it names need colliders. | lead (PC) | not proved | A:409 |
| L-122 | The 1.8 m reach at which the cast key turns from bolt to touch was not judged by feel in first or third person. | lead (PC) | not proved | DUET:19 |
| L-123 | 002530_weapons-shrubs was green but for the EF_STAGS measurement (stags against cuts); the later runs' result is not told here. | weapons, creatures | not proved | GT4:86, GT4:89 |
| L-124 | Striking townsfolk does nothing: residents would have to be melee targets, with an Assault or Wound deed and a reaction (QA round 2 #7). | the owner decides, then X | decision | X:195; X:198; X:203 |

## 8. Quests

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-125 | The quest director holds 8,243 quests in "A Land at War", 83 percent of its save: worth a look. | MQ?, quest director's owner | fault | MQ:55; MQ:12 |
| L-126 | Practice lock, spoor, scent, census and farrier cards speak in pins, degrees and kilojoules. | X (voice) | fault | AUDIT_4 #8 |
| L-127 | The great lines have no pronouns per cast member: the writing avoids he and she. | MQ | unfinished | MQ:245-246 |
| L-128 | Every fight in a great line is a bandit's body and brain. | MQ | unfinished | MQ:250 |
| L-129 | "Anyone need a hand?" at the innkeeper was never asked by keys: it is proved through the talk API only. | MQ | not proved | MQ:176; MQ:188 |
| L-130 | The prehistoric words of the seven great lines were not walked in a real prehistoric New Journey. | MQ, T? | not proved | MQ:178 |
| L-131 | test_dynamic_quests.gd was never run in Godot, so the dynamic quest scripts (claude/project-thread-b7r9qy f3696304) count as unrun | PC / lead | not proved | QUESTS:27; QUESTS:36 |
| L-132 | The goal line keeps the guided road's errand through a whole great line; a story meeting that is due should win it. | Z | decision | MQ:146; MQ:184 |
| L-133 | The dynamic quest groundwork is called by nothing: lead to decide on wiring QuestDirector.sync, M5BeatEngine and the board (DYNAMIC_QUESTS.md 3) and the data proposals (section 5) | lead | decision | QUESTS:13; QUESTS:37 |
| L-134 | The fire glow over the granary's ash stays as long as granary_burned is true; whether it fades after a night was left to the lead. | lead | decision | A:691 |

## 9. Politics and war

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-135 | The war band's order keys only shout: the companion's own record keeps the old order and his card shows the wrong one. | X | fault | T:124 |
| L-136 | Rule a Realm's three crowns do not differ on every seed: seed 3 has no middling crown, seed 5 hardly one (72 vs 71), and 'outweighed by several' cannot happen in The Old Empire | U | fault | U:14 |
| L-137 | test_p5_rank_manor_scene: the manor card's facts do not show the estate's treasury and raid risk. | U? | fault | GT2:29, GT3:43 |
| L-138 | The march moves the Chronicle and not the sky; the inn and the rest key sell hours in mid-battle. | U, N | fault | AUDIT_4 #7 |
| L-139 | Paying war-band wages out of the realm's treasury needs a Chronicle debit op; not done. | W, R? | unfinished | W:265 |
| L-140 | The four answers at a siege banner cannot lift or win the Chronicle's own siege: there is no op for it in sys_politics.cpp. | R | unfinished | W:308-309; W:366-367 |
| L-141 | The start town is rarely besieged in 300-year soaks (3 worlds), so a siege is met only by travelling to one. | W | unfinished | W:309-310 |
| L-142 | A town's mood cannot be moved by the court's verdicts without a Chronicle op in sys_politics.cpp. | R | unfinished | W:325-326; W:367 |
| L-143 | The faction motions declare_truce and charter_guild have no effect, and fund_watch puts no watch bodies in the world. | X, U? | unfinished | X:179-180 |
| L-144 | The watchmen of a besieged Belorgard are stand-ins, and in a peaceful New Journey the debug "siege" borrows any realm's host. | N | unfinished | N:115 |
| L-145 | The decree 'build wall' raises the wall level but adds no BR_WALL row; needs sites.cpp | PC worldgen | unfinished | M:26 |
| L-146 | The siege camp has 292k vertices; if that is heavy on the GPU a coarser camp for the distance has to be made. | W, perf? | not proved | W:150 |
| L-147 | The town-wide "besieged" state was joined to TownMarks only with a temporary copy; to be checked again on the merge once claude/prod-burnt lands. | N, dungeons | not proved | N:144-145 |
| L-148 | The return, fall and wounding of levied named residents were checked headless only | M | not proved | M:28 |
| L-149 | Lane M's 'frames owed' (market, heralds, collector, war band, map table, manor, battle, deeds) stand unticked in its Now table | PC | not proved | M:9; M:19 |
| L-150 | The war council page 'Plots against the ruler' needs a GPU look, and lane R's list of seven suites (plots.sh, run_m1.sh, test_plot_live ...) needs a Windows run | PC | not proved | R:8; R:10 |
| L-151 | Neighbours seldom attack a beset crown by themselves (1 of 5 Old Empire seeds in two years); lead to decide on a new rule or a higher politics.live_war_boost for that start | lead | decision | U:63 |
| L-152 | live_cadence.gd ENABLED_BY_DEFAULT is false: factions decide monthly (15 real hours), so new wars never start in play without the switch; tuned on old_empire only | PC lead | decision | M:17; M:41; M:29 |
| L-153 | No soak probe ever ended in a coup (about 22 of 60 strikes crushed, 9 betrayed); a standing-2 lord cannot take a cohesive realm; balance call | PC lead | decision | R:16; R:8 |

## 10. Economy

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-154 | A trader who leaves Belorgard after eight finds the luxury keeper gone from Wilimere before noon, and nothing tells him so beforehand. | W | fault | W:36; W:175 |
| L-155 | Caravans with empty cargo lists travel the roads, so an escort's market line has nothing to name for them (not W's data). | worldgen, R? | fault | W:364-365 |
| L-156 | Town bounty (ValleyCausalRipples.on_site_dungeon_event 3B) pays 150 cp a boss + 100 a clear at every tier, about a manor's price over ten dungeons; its owner should scale it by tier | owner of ValleyCausalRipples | fault | DB:54; DB:86 |
| L-157 | test_w_travel_live fails T4 (road never met over 11 legs) and T5 (counting house card), 12/18, also on plain cloud-z-all | W | fault | U:52; Y:83 |
| L-158 | Soak band S6e fails: Belorgard is a tier-0 hamlet of 93 with no caravans; grain at the price floor and 7 goods at the ceiling all year | Chronicle economy (W?) | fault | P:9; P:28; P:26 |
| L-159 | test_crafting_integrated C1 (light_damage of the worked examples) is red on trial-s4b b0ed0215; core does not run it. | W, weapons? | fault | GT4:54 |
| L-160 | Grain bought at 3, the granary burnt, the grain sold at 36 to 25, the fine of 300 paid: +1087 copper in 22 minutes. | W, X | fault | AUDIT_4 #2 |
| L-161 | The road patrol pays into slot_rec["coin_cp"], the farrier takes silver nobody has: neither touches the one purse. | Z? | fault | AUDIT_4 #5 |
| L-162 | Hunted game and mined ore reach the one ledger only through the purse (causal ripples), without a source mark. | W | unfinished | W:36; W:81 |
| L-163 | Exotic forges exist only on the panel: in the world they need site tags. | W | unfinished | W:303 |
| L-164 | The buyers of crafted goods are roles, not residents. | W | unfinished | W:303 |
| L-165 | Chronicle prices do not move when the player sells crafted goods; that would need a change in chronicle/. | W, R? | unfinished | W:304 |
| L-166 | Mining does not feed the forge. | W, N? | unfinished | W:304-305 |
| L-167 | What the player sells of his land's goods does not reach the Chronicle's economy (the discount stays on the valley's side). | N | unfinished | N:213-214 |
| L-168 | Eggs and milk sell as the one animal-food good. | N | unfinished | N:215 |
| L-169 | Relics and curios have no buyer (ItemTrade.refuses), and the loot economy has no 'gear sold' band yet | Items lane / DB | unfinished | DB:55; DB:86 |
| L-170 | The bridge toll is not charged on map travel | M | unfinished | M:42 |
| L-171 | The caravan card's text needs a look. | W? | unfinished | A:290 |
| L-172 | A session has one market: with several local players active_settlement_id and the prices follow only the host's local slot. | W? | unfinished | D:224 |
| L-173 | Barter and stalls take stolen stacks of the same id (honest first); whether a barter keeper should refuse stolen goods is not decided. | W | decision | W:85 |
| L-174 | The market goods of ValleySurfaces and the ItemLedger are kept as two stores mirrored by ValleyPurse, not merged into one. | W | decision | W:99 |
| L-175 | Balance change to be checked: a caravan raid's odds now face the guards standing with the cart (at most 3) and roll per meeting. | lead (PC) | decision | W:350-351 |
| L-176 | All the land's work together earns 317 a day until Belorgard's first 2000 copper is spent; a smaller first purse would bound it sooner but bind W's traders too. | lead | decision | N:39 |
| L-177 | Two glut systems in one town: N's land buyer writes the town's price_mult, W's craft buyers read it and add a glut of their own. | N, W | decision | Z:192; Z:217 |
| L-178 | Realm taxes are only about 2%, so estate tax is small, and the war surcharge applies only when the policy is not exposed | PC lead | decision | M:38 |
| L-179 | A Merchant's Life has no trade while the roads are shut. | W, lead | decision | AUDIT_4 #9 |

## 11. A life

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-180 | The K sheet's promote button still skips the hall's dues. | PC lane (game/ui) | fault | X:180 |
| L-181 | A defeat whose outcome is a debt takes nothing when the purse is empty. | not X's | fault | X:199 |
| L-182 | Under Ironman with an heir, the robbery lands 0.2 s before the heir succeeds. | not X's | fault | X:199 |
| L-183 | In old saves, fines posted before the crime repair join the one wanted record only when they are paid. | X | fault | X:198 |
| L-184 | The homestead's house voxels appear about 2 s late after a building stage or a load. | N | fault | N:239 |
| L-185 | A following pet is hard to reach (it waits 2.2 m ahead, the reach is 1.8 m): it needs a heel or sit command. | N, Z | fault | N:325-327; N:354 |
| L-186 | The keys for steal and companion_order do nothing in the walked valley, by key or pad; only card choices exist. | X | fault | T:49; T:91; T:116; T:123 |
| L-187 | Tobble's inn seat is only 4.08 m from Harl against CrimeWitness.HEAR_RANGE 4 m; a small move of the seat makes Harl 'hear' thefts again | P? | fault | P:20 |
| L-188 | test_life_law LW19 and LW21 red on cloud-ct-work 7e1c3003. | CT, N | fault | GT:29 |
| L-189 | The five town houses' jobs, a night watch and a vigil among them, take no time. | CT | fault | AUDIT_4 #3 |
| L-190 | One click on "Stand a night watch" at the road patrol: 0 minutes, standing 0 to 51; the house reads 51, the hall 60. | Z, X | fault | AUDIT_4 #5 |
| L-191 | Residents commit no crimes of their own, so the court's docket holds only the watch's charges. | W | unfinished | W:324-325 |
| L-192 | The royal assize and the trial sims are not bound to the walked court. | W | unfinished | W:325 |
| L-193 | Gaol as a court verdict has no body or place in the world. | W | unfinished | W:325 |
| L-194 | What a household is owed when its house burns is not built; it waits for claude/prod-burnt (TownMarks, valley_fire_alarm.gd). | X | unfinished | X:25; X:50 |
| L-195 | The follow-ups listed in docs/cloud/x/law.md are not begun. | X | unfinished | X:25 |
| L-196 | The drill-master has no body. | X | unfinished | X:179 |
| L-197 | Inheritance: record_notable_death has no live caller. | X | unfinished | X:181 |
| L-198 | Not built: escaping the lock-up, laundering, the heist sim, more defences at the assize. | X | unfinished | X:181-182 |
| L-199 | The assize and the lock-up have no voxel structures of their own. | X, worldgen? | unfinished | X:182 |
| L-200 | Mining and hunting are card actions, not the voxel dig and stalking sims. | N | unfinished | N:214 |
| L-201 | The homestead's interior cannot be walked: the door is only a point to press, so the spouse waits on the doorstep at night. | N, worldgen? | unfinished | N:239; N:279; N:301 |
| L-202 | Hiring staff for the player's own shop is not offered. | N | unfinished | N:240 |
| L-203 | The rower uses the riding pose. | motion? | unfinished | N:251; N:301 |
| L-204 | Boats are hired at a post, not from a resident boatwright. | N | unfinished | N:252 |
| L-205 | Pets, the dice table and the performer's barrel are plain boxes. | N, PC | unfinished | N:261; N:301 |
| L-206 | The player's children have no bodies. | N, people? | unfinished | N:262; N:301 |
| L-207 | Nothing in the walked world puts a garb (disguise) on, so the Law page's repaired disguise lines are never met. | CT reports; X? | unfinished | CT:29 |
| L-208 | The K sheet still shows WeaponSkills' cards (0-100) instead of the skill trees: it should draw SkillTreeModel and let points be spent by buttons. | lead (PC) | unfinished | SK:115; SK:121; SK:237 |
| L-209 | Teachers and books for the fourteen non-weapon skills are API only (lesson, retrain, read_book): no person or place offers them; engineering first. | SK | unfinished | SK:123; SK:238 |
| L-210 | No births or deaths in the walked town: a fixed cast of 15 (P6 design gap) | open for others; N or X? | unfinished | P:9; P:28 |
| L-211 | A companion's death in a real fight, and a companion walking out at "broken", are wired but were never staged end to end. | X | not proved | X:180-181; X:189 |
| L-212 | The hooded fence's body behind the Flagon (19:00-05:00, x-28 z-29) was not built headless; whether it renders is unknown. | lead (PC) | not proved | X:160 |
| L-213 | The skill curves come from a model run, not from 30 days in the walked valley; xp_per_hour in bots.json is an assumption to be measured (leadership first). | SK | not proved | SK:106; SK:127 |
| L-214 | Many of the 400 perks are proved only at their consumer (keys tests), not live; listed per attribute in docs/cloud/sk/reach. | SK | not proved | SK:107 |
| L-215 | The defeat's card pauses the whole tree while the hours pass, which matters for cooperative play. | X, lead? | decision | X:22 |
| L-216 | Default of player.needs is wet_cold ("light"), not off: keep it? | lead | decision | N:140; N:224; N:302 |
| L-217 | With permadeath on, a fall without an heir still lets the player get up, though the setting says death ends the character. | lead | decision | N:140; N:259; N:303 |
| L-218 | Town house (X) and homestead (N) stay two systems with two furnishing models, and X's cottage is not a family home. | X, N | decision | Z:192 |
| L-219 | Standing with the guild and the learned now comes from roles only, since the old houses are hidden. | CT leaves it to its owner | decision | CT:188 |
| L-220 | Smithing is counted twice: proposal that the skill tree becomes its one level, read by StationCraft.skill_of and TradeSkills. | the owner, W, X | decision | SK:125; SK:239-240 |
| L-221 | CompanionParty's hard cap of 4 blocks a perk that raises the number of companions. | X? | decision | SK:240-241 |
| L-222 | Four kinds of deed to a building are on offer, one of them on the assize waystone (Pellaemund Stead). | X, N, W | decision | AUDIT_4 #10 |

## 12. Drawn in

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-223 | U's road_life says "bound for Uloholt" twice. | U | fault | X:88; X:131 |
| L-224 | The words "[E] Look over the stall" appear at the war-council table's old station spot. | W | fault | N:116 |
| L-225 | A townsman (gap G11 in PLAY.md) can stand on the inn's spot and take the E meant for the rest. | MQ reports; N, X? | fault | MQ:183; MQ:272 |
| L-226 | The traveller reply 'bound for Uloholt' repeats itself, and the caravan's 'meet' from QA audit 1 is not repaired; neither is in Y's code | X or P | fault | Y:156; Y:166 |
| L-227 | The wading 'Drink' prompt beats every other prompt, so anything set down in water cannot be used; repaired for the road party only (_dry_spot) | W / N | fault | Y:183; Y:180 |
| L-228 | No key unfolds the first day's card once it is folded in a fight; the step in full is only in the journal (J). | MQ | unfinished | MQ:112 |
| L-229 | 24 notices in 21 hours name no quarrel and no side to a first-timer. | MQ | unfinished | AUDIT_4 #6 |
| L-230 | The long play's check S10 was not judged: its scripted player never talks to residents. | Z, P | not proved | Z:198 |
| L-231 | test_flagon_night_counts opens Marta's talks by program, not by walking to her. | MQ | not proved | MQ:66 |
| L-232 | Should DialogueService.attitude_score's fixed speech of 30 read the charm level? | the owner, Y? | decision | SK:239 |

## 13. A world that evolves

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-233 | The 300-year soak is 5 of 6 presets on each map: classic frontier_colonies (effective realms, seeds 6 and 10) and v2 dark_age (butterfly band) miss their bands. | Z, PR? | fault | Z:174; Z:199-200 |
| L-234 | Neighbouring settlement ids draw close numbers on the raw RealmRng entity; CT mixed its own draws, the generator was left alone. | owner of RealmRng | fault | CT:218-219 |
| L-235 | Chronicle lairs have occupant "" in old_empire, so sect sanctums and raider holds are not told apart | R / worldgen? | fault | Y:139 |
| L-236 | The Chronicle never rebuilds a burnt standalone barn or granary (sites.cpp:523-555) | PC worldgen | fault | M:32 |
| L-237 | frontier_colonies on v2 is the preset closest to convergence (effective realms 1.21, top share 0.90 in one seed at year 100) | V, now PR / worldgen? | fault | V:14 |
| L-238 | The death of the crag captain has no effect on prices or voxels within a session | M | unfinished | M:32 |
| L-239 | The Chronicle does not say which dwelling burned, so the crowd before the ruin always stands at cottage_s | Chronicle? | unfinished | P:8 |
| L-240 | Keep the feared-realm peace rule (160c803b, sys_politics.cpp) or not: without it classic is 6 of 6, but v2 has a real runaway (one realm at 0.81). | the owner, lead | decision | Z:174; Z:200 |
| L-241 | 'One rose (realm)' meets the 25-50% target in only dark_age and shattered_provinces (8/3/10/6/3/2 of 10 per preset); the owner must say what the target means under the new measure | owner | decision | R:7; R:18; R:20 |
| L-242 | An Old Empire without the strong court (2 worlds in 3) now breaks in its first decade; the owner must say whether that is wanted | owner | decision | R:18; R:20 |
| L-243 | The eight structure builders' _compute_world_hash sorts StringNames by address; harmless to the hash, switching them was left to the lead. | lead | decision | C:243 |

## 14. Modular

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-244 | Second theme: the names the Chronicle makes (C++) are still the fantasy ones. | T, chronicle? | unfinished | T:95 |
| L-245 | Second theme: rent, fines and wages still speak of coin. | T | unfinished | T:95 |
| L-246 | A pack's biome and buildings reach the ground only with REALM_REGION=1. | T, worldgen | unfinished | T:96 |
| L-247 | Cultures from a pack never found settlements in the Chronicle (C++ knob validation). | T, chronicle? | unfinished | T:96; T:108 |
| L-248 | A pack's errands can only be of the kind "bring a market good". | T | unfinished | T:108 |
| L-249 | travel.traffic_density, travel.wayside_life and travel.wildlife are read from the journey's overrides but are not in the schema; request to append them | PC (config) | unfinished | U:208 |
| L-250 | Coop host and client create_world are not wired to the live-cadence switch | M | unfinished | M:41 |
| L-251 | The war band cap is data/combat/warband.json max_size, not a schema knob | M | unfinished | M:31 |
| L-252 | Theme findings 52, 54, 56 and 9: codex words, hero plates, month names in calendar_hud.gd and menu_format.gd and the 'iron' material still stand in code. | T | unfinished | C:337, C:440 |
| L-253 | Theme finding 58 (with 7, 18, 23): worldgen v2 keeps theme words in settlement_planner.gd, site_plan.cpp, world_data.cpp and chronicle_gd.cpp. | worldgen, T | unfinished | C:431, C:440 |
| L-254 | A biome added by a mod passes validation but the world generator does not know it (id lists in GameSession and ConfigOverrideValidator, core data read directly). | T | unfinished | C:363 |
| L-255 | Ten 'honest spec gaps' are listed in docs/CLAUDE_VISUAL_HOOKUP_MAP.md and not named here; each needs checking. | lead? | unfinished | DUET:116 |
| L-256 | The 6 RealmWatch knobs are scope player (hidden) and herald text sits in data/surfacing instead of data/themes, both only to spare goldens and cache; lead to say if either should move | PC lead | decision | M:29 |
| L-257 | Three config-reach warnings (W1) are held for the PC lead. | lead | decision | DUET:73 |

## 15. Sound, screens, saves, speed

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-258 | Old CRIM pages loaded through JSON.parse_string fail CcSession.from_save_dict, because whole numbers become floats. | W, X? | fault | W:86 |
| L-259 | One signal 11 at boot on a worker in voxel_craft_job.gd _native_stamp, seen once in a scratch copy, before any of X's code ran. | owner of voxel_craft_job | fault | X:20 |
| L-260 | Headless, the autosave the fight held back still makes one multi-second frame; it now falls just after the defeat's 8 s grace. | X, perf? | fault | X:18 |
| L-261 | test_player_words PW3 is red: it names "Slot N" / seven "Quick Slot" labels on the title's pages and in the controls settings page. | T? | fault | X:11; X:84; MQ:82 |
| L-262 | A second forge shift refused within 1 s stacks the first one's success toast under the refusal (cosmetic). | Z | fault | X:197 |
| L-263 | ValleyClock, which the residents follow, lags the sky by up to 0.5 s after a jump in time. | AI lane | fault | N:294-295 |
| L-264 | S16: memory grows about 3 MB for each autosaved night and 52 KB a night without it. | PC save lane | fault | Z:175; Z:201; U:202; U:263 |
| L-265 | The merged tree's frame logic was 11 percent dearer than trial-stage3 (11.3 and 12.1 ms against 10.2 and 10.9, headless). | perf, Z | fault | Z:175 |
| L-266 | A pad modifier's own tap action (LB cast, RB shove, View hub) fires on release, not on press. | T | fault | T:52 |
| L-267 | Loading a war world still adds 160 to 390 MB once and takes the process past 4.4 GB; a save at war holds the main thread 1.5 to 5 s headless. | MQ, perf? | fault | MQ:49; MQ:30 |
| L-268 | The player screens are never built behind play (_sync_visibility stops _process while closed, so prebuild_step never runs): the first opening builds them. | perf | fault | MQ:53-54 |
| L-269 | test_live_play_fixes_b ARCH is red: 162 mesh surfaces where 120 are allowed. | ? (not MQ's) | fault | MQ:78; T:90 |
| L-270 | The codex still quotes the tables of the old, hidden realm houses. | codex owner | fault | CT:187-188 |
| L-271 | GameSession.config_overrides is empty after Continue, so journey knobs such as combat.difficulty and combat.defeat_outcomes fall back to default after a load | owner of config and saves | fault | DB:60; DB:287 |
| L-272 | Engine crash, signal 11 after 'caller thread can't call propagate_notification', seen by U and Y (3 in about 45 runs), no stack; suspect is untyped operator races in worker code (3,355 open by op_lint) | Z / PC | fault | U:13; U:48; U:258; Y:43; Y:213; D:480, GT2:23, GT:23 |
| L-273 | test_pad_reach_all_screens fails 1 of 76: the Codex filter pills cannot be reached by pad | PC UI? | fault | U:52 |
| L-274 | The dressing pass (settlement_dress _settle, sample_height for every prop) takes 4-5 s of a 5-7 s town design setup and grows with the number of buildings | settle lane | fault | F:264 |
| L-275 | F11 caravan rows show the recorded name Draidor where the valley says Belorgard | M? | fault | M:27 |
| L-276 | Keys F2-F4 of the war band clash with the --dev-shortcuts deed keys in living_valley.gd (dev only) | PC | fault | M:31 |
| L-277 | Process memory grows 16-19 MB a year in the walked valley, cause not attributed | perf? | fault | P:9; P:28 |
| L-278 | A v2 save made before cloud-v-work reloads onto the new map | worldgen / lead | fault | V:15 |
| L-279 | wave7_perf certification P24: memory delta +283 MB; test_settle_arson timing limits missed (worst 50.6 ms) | perf | fault | I:32 |
| L-280 | Capture shot 08's camera stands against a bunting pole | look? | fault | I:41 |
| L-281 | The pause screen names the town 'Draidor' while the banner says 'Belorgard Village' | PC UI? | fault | I:42 |
| L-282 | Building a burnable cottage site (ValleyMatterSite) takes 8 to 13 s of worker CPU. | perf? | fault | A:231 |
| L-283 | Refreshing the Companions page in a live valley logs 16 'Lambda capture was freed' errors. | cloud B (UI) | fault | A:687 |
| L-284 | The inn's hearth and peddler cards say 'silver' for coppers. | T? | fault | A:773 |
| L-285 | ws9b missed its 250 draw-call target at the start views (hamlet 251, inn 256, dungeon 272) and the hamlet's worst heading scales to about 395 windowed. | perf | fault | A:877 |
| L-286 | A save made with the region off that names hamlet k > 0 opens at the plan's hamlet k, another place. | worldgen (D) | fault | D:466 |
| L-287 | overhaul ui_layout FAIL: helm_view.gd lays a full-screen ColorRect. | weapons, look? | fault | GT2:30 |
| L-288 | test_ws9_census_valley: estimate_worst_heading 35 against a budget of 28 on prod-perf-graphics ca4b03e9. | perf | fault | GT2:31 |
| L-289 | Each world leaks 122 objects at exit through SoundBank.warm() (f24d5a31), on trial-s4b b0ed0215. | AU, dungeons? | fault | GT4:9, GT4:49 |
| L-290 | The voice lint still carries a baseline of old findings in the game's words (350, later 330) that nobody has gone through. | X | unfinished | X:75; X:207; T:133 |
| L-291 | Local cooperative play: the pad layers serve only the slot applied last, because the InputMap is one per process. | T | unfinished | T:50 |
| L-292 | 397 allow-listed English UI strings are still to be moved, and the settings' strings are English literals (L10N-GAP-2); debug actions are not on the Controls page. | T | unfinished | T:97; T:51 |
| L-293 | "Leaving asks" does not cover the window's own close button; Ironman's "Save and leave" is written but not tested. | MQ | unfinished | MQ:109 |
| L-294 | The map UI does not yet draw fog, roads by class, a look per mark state or filters from MapKnowledge.snapshot; marks reach MapScreen as plain pins while the valley's map key opens the Atlas | PC UI | unfinished | U:218 |
| L-295 | The war band's FOLLOW / HOLD / CHARGE / FALL BACK have no gamepad bindings | M / PC UI? | unfinished | M:31 |
| L-296 | Biome atmosphere uses one environment: split screen would need one per camera | L / look? | unfinished | L:81 |
| L-297 | One of the 31 panel models is bound to no page (30 of 31 bound). | T | unfinished | DUET:28 |
| L-298 | test_ai_round_three R3-PERF-02: the AI director's tick is 6.0 to 7.1 ms at p95 against a limit of 4 ms on the cloud box; the Windows number decides. | lead (PC), perf | not proved | Z:8; Z:220; T:93; T:112; CT:36; GT2:20, GT2:46 |
| L-299 | test_esc_hamlet_inn was killed at 6.8 GB on the cloud tree on the way from hamlet to inn; whether a player meets that growth is being measured. | T | not proved | T:138 |
| L-300 | The cure of the saves' memory is not proved on Windows or a GPU; the process numbers will differ there. | lead (PC) | not proved | MQ:46 |
| L-301 | test_press_every_button does not cover sliders, text fields, lists, the country (region off) and windows opened by their keys. | CT | not proved | CT:47 |
| L-302 | Saving an encounter with the country on, or one that carries a villain's or a den's hook, was not walked | Y | not proved | Y:39 |
| L-303 | A town of 50 buildings and 60 wall pieces is about 15 million triangles before culling (cottage 258,000, tavern 350,000); build_mesh_merged did not help; frame time in a town is unmeasured | PC (perf) | not proved | F:267 |
| L-304 | matter test_perf: light p95 36 ms and heavy p95 62 ms against a 33.3 ms budget on the 4-core cloud machine; to rerun on the PC | PC | not proved | I:33 |
| L-305 | test_wave9_realm_travel has never been run to completion: killed at 3.7 GB. | lead (PC) | not proved | A:617 |
| L-306 | Not confirmed that a template_release export shows no developer keys on the Controls page and that F12 does nothing. | lead (PC) | not proved | DUET:20 |
| L-307 | test_home_land is red on trial-s4b 1a96e6f7 (3 checks): the ground changed after the seed-7 fixture, so an old journey no longer stands on its old ground to the cell. Is that wanted? | lead | decision | W:11 |
| L-308 | Interface scale 200% is shown at 150%: the canvas is 1600x900 divided by the scale in every window. Real 200% needs another stretch in project.godot, which changes the default look. | lead (PC) | decision | T:119; T:128; T:132 |
| L-309 | A valley start now begins the peaceful_settlement music instead of wilderness_travel because the spawn is within 55 m of the green; test or music rule to change | lead / AU? | decision | I:26 |
| L-310 | The Astronomy pill, CalendarSeasonHud layout and pause Almanac button differ from wave4 wiring (G02, G07, G26) and wave5 integrated (W5-04..06, 32, 33, 36) tests | UI owner | decision | I:27 |
| L-311 | The default key of call_horse (Backslash, pad Touchpad) was left for the lead to change. | lead | decision | A:861 |
| L-312 | Three look-for-speed trades (hamlet sun splits, dungeon shadow slots 4 to 2, resident casters 5 to 3) are held until the PC's windowed numbers. | lead | decision | A:900, A:918 |

## Tooling, tests, repository

| Id | What | Owner | Kind | Source |
| --- | --- | --- | --- | --- |
| L-313 | Red on the base, nobody named to mend them: test_theme_fantasy_digest m4 and m5, test_theme_data (contest prize), test_quests_integrated M4-Q2. | ? | fault | X:11; X:40 |
| L-314 | Red on the base: test_unified_playable_audit 27/28 (MENU_UX: the title's Settings, Credits and Load walk, "navigates cleanly"). | ? | fault | X:11; X:31; X:83; MQ:120 |
| L-315 | Suites pin old codex numbers: wave10_codex_and_guide 916/917, playable_wave3_wiring 507/508, world_codex_integrated C1.2; 40 biomes are pinned where there are 37. | codex owner? | fault | X:86; X:11; CT:43; MQ:119 |
| L-316 | test_ui_strings is red on one plural, tactical.boss.stagger_line; the suite is in no CI list. | T? | fault | T:48; X:86; X:131 |
| L-317 | test_fix_crime CR1 is red now and then (a bystander sees the stall theft); T suspects a race in the test and proposes a second look just before the press. | X | fault | T:125; Z:100; W:179 |
| L-318 | game_bin/realm_voxel.windows DLLs (debug, release) differ from game/bin (mirror from 18 December), so test_overhaul_p2_perf_and_viewmodel is red; copy the two files over. | lead (PC) | fault | T:134; T:135 |
| L-319 | test_playable_world_wiring 23/24: the hamlet's name on the calendar in HamletDemo's HUD; red without MQ's and CT's work too. | ? | fault | MQ:51; MQ:120; CT:43 |
| L-320 | save_audit --check names 3 rows on the playtest line: face_dump.gd, region_tour.gd, head_stage.gd. | ? (none MQ's) | fault | MQ:52 |
| L-321 | Mount test SM14 waits 1800 frames for a worker and can miss on a loaded machine (site suite 7/8, alone 21/21) | DB / PC dungeons? | fault | DB:182 |
| L-322 | test_overhaul_p4_valley_world P4-06 fails (unranged MultiMeshes) and the test is not registered in CI | cloud C | fault | U:53; I:37 |
| L-323 | test_region_pages fails 'Belorgard's shipped field cache is used' on the base too; needs the lead's rebake, shipped_cache_check not run | lead / PC | fault | F:210; GT3:38, GT4:83 |
| L-324 | test_overhaul_p6b_live_combat fails P6B-08 and P6B-09 (8/10) without lane changes | combat? | fault | M:31; B:69 |
| L-325 | Timing tests miss on a loaded machine: test_valley_mounts 99/100, test_ai_round_three R3-PERF-02 8/9 | perf? | fault | M:31; P:25; P:27 |
| L-326 | test_region_valley_build fails 1 on integration alone: the farmstead craft gives 3 meshes for 5 parts | not L's; F / region? | fault | L:13 |
| L-327 | test_terrain_streamer_integrated misses 'settled' checks (107-108 of 113), its time budget varies by machine; to rerun on the PC | PC | fault | L:16; I:31 |
| L-328 | test_ws5b_people_save fails 'BYTE-EXACT: the Crime page', on clean stage3 too | ? | fault | P:10; P:23; P:27 |
| L-329 | test_living_clock_valley V3 fails on clean stage3 | ? | fault | P:21; P:27 |
| L-330 | test_combat_sys fails 12 of 120 on clean stage3 | combat? | fault | P:23; P:27 |
| L-331 | test_ws8c_barrow_fire_save fails F6 on clean stage3 | PC dungeons? | fault | P:27 |
| L-332 | test_door_parking fails DP04 on clean stage3: inn minute 1083 against valley 1082 | ? | fault | P:27 |
| L-333 | Census tests fail on clean stage3: test_ws9_census_valley (geometry 28 over 27, surfaces 30 over 29), test_ws9_census_hamlet (baked parts 428 under 450) | ? | fault | P:27 |
| L-334 | test_waystone_stones and test_prop_collision fail on clean stage3 | ? | fault | P:23; P:27 |
| L-335 | Every push to claude/cloud-hub fails data_tools (numpy missing): take data_tools.yml and tools/ui_art/requirements.txt from integration, or add paths-ignore docs/cloud | owner of the hub | fault | E:17; E:37 |
| L-336 | prod-perf-visit and prod-perf-engine are red on data_tools | perf | fault | E:20 |
| L-337 | test_unified_playable_audit 27/28: the New Game wizard roundtrip fails on a HUD part it expects | UI owner? | fault | I:28 |
| L-338 | test_figure_sculpt reads the empty hand_*_grip box and mixes cells with metres; the test is stale and is to be repaired, not the figures. | people | fault | DUET:141 |
| L-339 | test_playable_slice_release SR-05: codex 508 against 507 on prod-perf 9ede25f6; the base passes. | perf | fault | GT:44 |
| L-340 | Suites that fail only beside others: test_rig fp_view, test_talk_face_hamlet H1, test_talk_face_valley V5, test_m_warband_live TWENTY. | GT | fault | GT2:22, GT3:127, GT3:33 |
| L-341 | test_door_parking passes but leaks 143 ObjectDB instances at exit on every tree. | perf? | fault | GT2:33 |
| L-342 | theme_lint and mod_lint are red on prod-creatures-2 277c968c (3 red gates in data_tools). | creatures | fault | GT3:61, GT3:172 |
| L-343 | test_combat_feedback_vfx red by 0.2 points in 184849_dungeons (prod-voice-ahead). | dungeons, weapons? | fault | GT3:129 |
| L-344 | The Windows DLLs must be rebuilt: chronicle/ or its binding changed (W ruler, MQ seat, U war, X decree cost, T save.cpp, CT plague field). | lead (PC) | unfinished | Z:10; Z:36; X:7; X:37; T:85; MQ:174; CT:67 |
| L-345 | The shipped caches are a Linux bake: the PC has to bake them again, and the two were never compared. | lead (PC) | unfinished | Z:10; Z:94 |
| L-346 | test_items_valley_live and test_start_gear pass when run directly but are not in the CI list. | PC, items lane | unfinished | Z:225 |
| L-347 | test_input_prompt_words still mounts its own event forwarder, which the pad router has made needless. | T | unfinished | T:54 |
| L-348 | test_war_campaign_journey should be split into one CI row per journey | U | unfinished | U:66 |
| L-349 | claude/project-thread-j29d3b 505e1634 (#include <algorithm> in plots_test and rise_test, DIALOGUE.md totals) is READY but not merged into cloud-z-all; until then datalint and Linux chronicle fail on every branch | Z | unfinished | E:12; E:16; E:27 |
| L-350 | Three fix branches wait for a merge into their lanes: project-thread-vx9ycs-perf, -combat-anim (SAVES.md rows), -weapons (blade tests, earclip order); weapons must re-export gear after it | perf, motion, weapons | unfinished | H:11; H:43; H:46 |
| L-351 | claude/project-thread-kqf40e: five one-file test and stub fixes (hamlet stations, pause menu null, swim floor snap, V5 walk tour, G35 count) wait for merge | lead | unfinished | I:9 |
| L-352 | Fixed suites nothing runs in CI: wave7_hamlet_stations, swim_and_needs, input_and_prefs_wiring, living_valley_integrated, grand_full_game_e2e (P did not run the last either) | GT? | unfinished | I:45; P:10 |
| L-353 | No row decision for the 168 clean suites outside the CI tables; many suites lanes gate on (test_creatures, test_settlement_*, test_house_room) are not CI rows. | cloud C (c-verify) | unfinished | C:178, GT:44 |
| L-354 | The runner rule 'a suite that exits 0 after a SCRIPT ERROR fails' was only work in progress on claude/cloud-c-verify. | cloud C (c-verify) | unfinished | C:104 |
| L-355 | test_out_of_the_water OW4's planted case finds 4 banks that hold him where 5 are asked, on the join; the comparison with the playtest line is not written down. | W | not proved | W:16 |
| L-356 | After the herbs part of the ledger, test_config_live_wave6_reach, wave12_rng_salts and test_grounded_props were not run. | W | not proved | W:74 |
| L-357 | test_sellsword_muster_journey failed one MUSTER check once and test_m_warband_live its HIRE prompt once; likely flaky, not proven. | W | not proved | W:150; W:267 |
| L-358 | test_n_time_e2e TM08 was red once and green ever since; cause unknown. | N | not proved | N:29 |
| L-359 | Suites that go red on time budgets when the box is loaded: test_valley_mounts, test_valley_matter_perf, test_horse_ride, test_ws5b_granary_mesh, test_talk_face_hamlet, test_ws5b_watch_pursuit. | Z, perf? | not proved | Z:26; Z:44; W:16; N:291; T:14; CT:36 |
| L-360 | Not run on cloud-z-all 48e000a1: the full profile's extra suites, the 30-day play (test_z_long_play) and the soak; test_measured_ride was never proved. | Z | not proved | Z:11; Z:89-90 |
| L-361 | test_sk_presence PRES6 was red once in a while (E by the Flagon opened no rest card); cause not found. | SK | not proved | SK:31; SK:253; SK:262 |
| L-362 | signal_fit cannot judge 2,624 lines, 2,219 of them calls by name on a value of no known type. | CT | not proved | CT:45 |
| L-363 | Some live SK tests top up the purse or seed a level near a tier; each says so in its header. | SK | not proved | SK:108; SK:241-242 |
| L-364 | W's photo list stands in docs/cloud/w/LOOKS.md (10 shots), section 4 of docs/cloud/w/reach/war.md, travel.md and craft.md, and the table column in STATUS_W. | lead (PC) | not proved | W:27; W:138-151 |
| L-365 | X's photo list stands in docs/cloud/x (skills, factions, companions, property, law .md) and in the "PC must look at" paragraphs of STATUS_X. | lead (PC) | not proved | X:22; X:43; X:51; X:131; X:140-160 |
| L-366 | N's photo list stands in docs/cloud/n/reach/review_*.md and week.md ("photograph" sections) and the table column in STATUS_N. | lead (PC) | not proved | N:44; N:171-180 |
| L-367 | Z's photo list, 60 entries by place over the merged lanes, stands in docs/cloud/z/PHOTOS.md, with PLAYTEST.md beside it. | lead (PC) | not proved | Z:177 |
| L-368 | T's photo list stands in the table and log of STATUS_T and in docs/cloud/t/REACH_CONFIG.md, REACH_THEME.md, REACH_MODS.md and REACH_B9.md. | lead (PC) | not proved | T:15; T:90-97; T:132 |
| L-369 | MQ's photo list, 21 set pieces, stands in docs/cloud/mq/SETPIECES.md; the night scenes only after 21:00. No frame was taken. | lead (PC) | not proved | MQ:189; MQ:212-215 |
| L-370 | CT's photo list stands in docs/cloud/ct/PHOTOS.md (seven spots), LEDGER.md sections 4-6 and TOWNS.md section 5. | lead (PC) | not proved | CT:171-173 |
| L-371 | SK's photo list stands in docs/cloud/sk/REACH.md, reach/*.md and four lists in reach/magic_*.md; nothing of SK was seen on a GPU. | lead (PC) | not proved | SK:37-38; SK:105 |
| L-372 | The full core headless profile was not run on lane U's war branches, nor test_z_long_play on cloud-u-warloss | U | not proved | U:51; U:204 |
| L-373 | m7 and m8 structure tests were not verified on the biome registry branch (timed out in parallel) | L | not proved | L:16 |
| L-374 | The full core profile was not run on claude/cloud-p-soak | P | not proved | P:9 |
| L-375 | The Godot core profile and the multiplayer v2 soaks were not run on cloud-v-work | V | not proved | V:21 |
| L-376 | inn/test_fall runs past 15 minutes and was never finished; about a dozen slow suites time out at 300 s and need --fixed-fps 60 with more time | I / GT? | not proved | I:34 |
| L-377 | ShippedCache.DATA_SKIP leaves themes/fantasy/lands and themes/fantasy/dungeons out of the cache key; if the region is on in the baked journey, lands must leave the list and be rebaked | PC lead | decision | L:109; K:26 |

## Perhaps closed already

No STATUS says these are done, but something points that way. The owner's one word settles each.

| Id | Row | What | Owner | Why perhaps closed | Source |
| --- | --- | --- | --- | --- | --- |
| L-378 | 1 | start.place was given scope 'player', not 'world' (as world it moves all six Chronicle goldens), and its enum omits 'any'; the lead was to confirm. | lead | later added at knob 322 (STATUS_DUET.md:51) | C:259 |
| L-379 | 2 | cloud-u-all lacks ae62fb98 (trees-on-the-square fault); merging it conflicts in seven files U does not own, so U put it off until z-all resolves them | Z / U | later U branches sit on newer z-all, not stated | U:266 |
| L-380 | 2 | Walking by keys in the country the body fell 5-16 m through the region's floor in about half the runs (farmstead yard, road_3, road_5, road_8, Belunford (484,267)); cause not looked into | PC region | session 4's kept logs saw none | Y:202; Y:46 |
| L-381 | 2 | No travellers on the region's roads: road traffic exists only in the basin | U | STATUS_U.md:35 says region roads end to end | Y:190 |
| L-382 | 2 | Owner call Q11: is the 512 m basin this slice's valley? Never answered in the file. | owner | the slice plan now has the open country on by default | A:94, A:735 |
| L-383 | 2 | Cloud D's views for the PC (far country, hold cards, terraces, rims, entrances, settlements) have no line saying they were taken and judged. | lead (PC) | merged later and partly seen (STATUS_DUET.md:64) | D:261, D:594, D:620, D:649 |
| L-384 | 2 | Seed 3 has no farmstead on page (1, 0): no spot there passes the checks. | worldgen (D) | settlements over the whole country came later | D:181 |
| L-385 | 2 | With the region on, 460 of 488 town-facing views were calculated over 350 draw calls; near trees per quad was not built. | worldgen (D) | one-ground and far-tree work brought all 39 views to 240 or less (STATUS_D.md:603), townsfolk and HUD not counted | D:239, D:265 |
| L-386 | 2 | The region's ground buffers (536 MB) were not reduced and nothing of the 0.8 GB budget was measured on a GPU. | worldgen | the memory steps of stage S3 are under way | D:542 |
| L-387 | 2 | Prefab surfaces keep 612 MB of system memory and are not freed when no site near needs them. | worldgen | the memory steps of stage S3 are under way | D:537, D:542 |
| L-388 | 2 | On a cold start the first arrival at a settlement took 81 s and at a dungeon site 148 s, over the 60 s hold limit; needs a windowed measurement. | worldgen (D) | holds repaired at STATUS_D.md:629, times not measured again | D:464, D:558 |
| L-389 | 2 | RegionDesign._setup_river sets _up_base to 10.95: the river upstream is drawn about 8 m below the plan's surface until it reads the plan (planner_rev 3). | worldgen (D) | trial-s4b raises _up_base from bel_reach top; the lift block is not reported dropped | C:459, D:353 |
| L-390 | 2 | Ridden ways, 6743e2e0: 8 red places at two gates of a clanfolk town (set 5), one in set 2, three expected in set 3, a red plant in set 6. | worldgen | sets 0, 3, 5, 6 are without a red on f0249184 (STATUS_GT3.md:172) | GT4:83, GT3:62 |
| L-391 | 3 | WildEncounters._ground probably reads Belorgard's height out in the country (untested) | Y | Y later reported country encounters fit the ground, function not named | U:67 |
| L-392 | 3 | The two shrines at (88,-14) (QA audit 2) were left to Z | Z | Z has it on cloud-z-fix-audit2 | Y:47; Y:217 |
| L-393 | 3 | Y's places outside towns were marked only by placeholder marker posts; real set pieces to attach by POI id | duet-l / PC look | L's set pieces exist, attachment not stated | Y:89; Y:107 |
| L-394 | 3 | The fauna lane (claude/cloud-l-fauna: beasts by biome near every viewer, weather smooth across borders) was left 'running'; today a biome change re-rolls the weather abruptly | L | U and Y built wildlife later, weather not named | L:18; L:81; L:26 |
| L-395 | 3 | test_biome_looks stands at 29/31: biome borders 10 and 17 m, and badlands with 43 % flat tops. | nature, look? | branch b02b7570 is contained in trial-s4b; the two checks are not reported | DUET:52, DUET:138 |
| L-396 | 3 | prod-look d488a9fb: test_data_packs has 20 biome-list parity failures (likely 745024fc). | look | branch is in trial-s4b, where core had no red (STATUS_GT4.md:91) | GT2:30 |
| L-397 | 3 | The watermill's approach ground lies at -2.75 m under water at -1.60 m (test_landmarks_dry, prod-look d488a9fb). | look | branch is in trial-s4b, where core had no red (STATUS_GT4.md:91) | GT2:30 |
| L-398 | 4 | In a branch town E at the counting house opened the wayfarers' stone's card; test_z_belorgard_fit checks spots for Belorgard only, no other town. | W, Z | W traced it to a card the test left open (STATUS_W.md:219-223); the missing check for other towns stands | Z:98; Z:227 |
| L-399 | 4 | Settlement pins and the waypoint (SettlementReasons.waypoint) are stored but no map or HUD draws them | PC | U later feeds map pins, waypoint not named | F:118 |
| L-400 | 4 | Lane F's PC frames (arrival, inn, landmark, dungeon mouth of each settlement) are owed; settlement_photos.gd was never run on a GPU | PC | parts 1-7 seen on the GPU 01:42 Dec 18, later parts not | F:9; F:149; F:214 |
| L-401 | 4 | Stable and horse gaps given to prod-mount-b: collision, hoof sound and dust, stable open at night, seat claims while mounted, Maud only on a card. | motion? | lane prod-mount-b was to do them; no report in this file | A:869 |
| L-402 | 4 | Country sites such as the farmstead have no people, no navigation and no saves of their own. | worldgen (D) | cloud F's settlements came later | D:187 |
| L-403 | 4 | trade_sheet.gd passes loop time as the role and alternates sex by row, so the review's smith wears a gown; pale hands not confirmed (glove of kit wearers). | people | people rounds five and later came after | DUET:142 |
| L-404 | 5 | At a site level's entry E is the way out while the HUD shows no words. | DB | T has the words on claude/cloud-t-reach e0dc7faf, not yet in cloud-t-next (STATUS_T.md:136) | Z:42 |
| L-405 | 5 | A dungeon's dwellers' weakness is not told at the mouth or in town (a dagger does about 1/4 of a mace against skeletons) | DB | test_db_bots later 21/21 with no fault excused, this one not named | DB:50 |
| L-406 | 5 | Every room of a tier-1 dungeon holds a pack, so there is no breath between fights | DB | bots later 21/21 with no fault excused, not named | DB:50 |
| L-407 | 5 | A shortcut lift can be ridden down before it is opened from below (nearest_use / link_target should wait for shortcut_opened) | DB | judge branch's link_target change addresses it and is merged; verification not recorded | DB:51 |
| L-408 | 5 | Delves are far beyond a fresh hero, and a cleared delve takes 6-12 minutes against the band's 30-90 | DB | bots retuned and rerun since; length not restated | DB:52 |
| L-409 | 5 | Two expert bot runs in deep delves ended stuck, cause not found | DB | bots rerun since, not named | DB:53 |
| L-410 | 5 | test_site_dungeon_play timed out at 900 s on the judge branch; unknown whether it is as slow on the base | DB | Handoff's WIP branches later 'green and merged', this test not named | DB:42 |
| L-411 | 5 | claude/prod-dungeons is to be merged into DB's branch only when INBOX_DB says so | DB | prod-dungeons-strokes already merged | DB:87; DB:219 |
| L-412 | 5 | Every settlement dungeon entrance leads into the one barrow (slot 0) | lead / PC dungeons | site dungeons per mouth came with DB and S | F:119; F:181; F:225 |
| L-413 | 5 | Site dungeon layouts repeat a cross template across seeds and rooms were too small; the variety pass (claude/cloud-k-layouts 5a57d725) was left WIP, plan sheets to be redone after it | K, now DB / PC dungeons | the widened generator and DB's blueprints came later | K:10; K:45 |
| L-414 | 5 | Two corridors can overlap in the voxels so a lock can be walked round (cave and warren, seed 29028, tier 5) | K, now DB | lint CORRIDORS_TOO_CLOSE was in work on cloud-k-layouts | K:15 |
| L-415 | 5 | The 200-seeds-per-kind walk test of built site dungeons was put off until after the variety pass | K, now DB | S's sampler later ran 200 dungeons with 0 faults | K:11 |
| L-416 | 5 | SiteDungeonBuilder.build_level should call SiteFurnish.level and place each room's props; only a proposal in S's file | PC dungeons | STATUS_DB.md:237 says the furnishing is made on the worker | S:47 |
| L-417 | 5 | Bandits and cultists have no bodies for dungeon packs | PC monsters (creatures) | factions on existing species since | DUNGEONS:32 |
| L-418 | 5 | Lead to settle the roster's generator choice, whether dungeon.* knobs stay out of the menu, and the first-cut biome-to-profile map | lead | K adopted the roster and obeys the knobs; the menu part not said | DUNGEONS:31 |
| L-419 | 5 | PC look at a contact sheet of about 12 roster dungeons, most of all desert and volcanic | PC | K and DB have newer photo lists | DUNGEONS:34 |
| L-420 | 5 | A spell cast in the Hollowbone Barrow costs no Will, because the caster finds no cottage there. | SK? | handed to cloud B, no answer in this file | A:647 |
| L-421 | 5 | Inside every site dungeon the HUD place name, the music and the captions say Hollowbone Barrow. | dungeons (D) | site levels got their own content in C3 to C8 (STATUS_DUET.md:26), names not mentioned | D:557 |
| L-422 | 5 | On seed 1 only 1 of 6 dungeon sites keeps an entrance, through plan_entrances' relief rule. | cloud F / dungeons? | entrances 35/35 were merged later | C:300 |
| L-423 | 5 | test_valley_site_dungeon_mount SM8: a Block_* node and a voxel_overworld Node3D outlive the unmount; flaky, 3 of 3 red on 295bef01, green on d6028e77. | dungeons | SM8 is not named again in later runs | GT:28, GT2:24 |
| L-424 | 5 | test_dungeon_puzzles_integrated: the purse of 900 pence against a test that wants over 5000 (prod-dungeon-ends 073d6f85). | dungeons | later commit 9c2107a4 is reported green (STATUS_GT3.md:169) | GT4:60, GT4:62 |
| L-425 | 6 | Tier-1 sites can get bosses up to tier 3 (barrow wight, werewolf, cave troll, hag, cave bear) that beat the steady bot; candidate fix is site_rules.json tier_rules.species_tier.boss_over = 1 | DB | Now table says dens and holds 100/100 on wayfarer, no fault excused | DB:48 |
| L-426 | 6 | The Sunken Vault's Warden is to be put on DbBossFight by the PC dungeons lane | PC dungeons | claude/prod-dungeons-strokes is merged in cloud-db-play | DB:109 |
| L-427 | 7 | A strike from the saddle has no swing animation: it resolves while the body idles. | weapons, motion? | the weapons lane's saddle fight is in W's join (STATUS_W.md:7) | N:251; N:301 |
| L-428 | 7 | War band members and bandits have no wall collision | M / PC combat? | claude/fix-foes-come may cover it | M:31 |
| L-429 | 7 | b-ws6b (claude/cloud-ws6b) left running: 40 ms matter spike, hide_site / restore_site, Will cost of a cast without a matter site (barrow), cast_touch on Caps Lock | B, now SK / perf? | log stops 2026-12-16 | B:10; B:33; B:50 |
| L-430 | 7 | b-combat-sys (parry windows, poise, stamina rhythm, combos, AI block and dodge reactions) was left running, merging P3 | B, now weapons | log stops 2026-12-16 | B:14 |
| L-431 | 7 | Bucket crews make no measurable difference on a burning house: firebreaks and wetting (decision 8) do not exist, measured only on a woodpile. | SK? | STATUS_DUET.md:90 names a live firebreak knob | A:227 |
| L-432 | 7 | On one-handed swings the empty guard hand of blade_overhead_wind crosses the face. | motion (combat-anim) | many rounds of weapons and people since | A:760 |
| L-433 | 7 | The riding pose is minimal: real ride pose, hands on reins, posting trot, two-point gallop, mount and dismount clips and a whistle gesture are owed. | motion (combat-anim) | test_ride_pose exists; which clips landed is not said | A:867 |
| L-434 | 8 | Asked of the Chronicle for dynamic quests: actor ids on events and a party's current place | Chronicle owner | M added actors to events_since; party place not said | QUESTS:18 |
| L-435 | 9 | warband_battle.gd is not in the walked world (the entry says the same of the mercenaries code). | W | for mercenaries, a sellsword company can be hired since round 2 (STATUS_W.md:147); warband_battle.gd is not mentioned again | W:311 |
| L-436 | 9 | War constants (1 coin a man a day, 90 days of feed, 7 days to a plain peace, 10% tribute a point, 08:00 march) could become politics.* knobs; lead decides | lead | eight politics.war_* knobs were added later, not said which | U:130 |
| L-437 | 9 | The planted fault 'battle opens round a sleeper at the inn' is not caught by the campaign journey test; the stronger check was not yet run | U | the stronger check is on cloud-u-warloss, READY since | U:313 |
| L-438 | 9 | Overthrowing a tyrant without R's plot desk only records a defeat deed and does not depose the ruler in the Chronicle | R / Y | R's PlotDesk is built; the join was not shown | Y:137 |
| L-439 | 9 | With live cadence on, plots stayed 0 in every measured window | M | R later added player plots, AI plots not said | M:41 |
| L-440 | 9 | The effect of the make-peace decree is untested | M | U rebuilt war and peace terms with tests | M:26 |
| L-441 | 9 | Realm decrees are only at the retinue's map table: no hook on the Council hub page | M | council seat and actions came with 3c | M:26 |
| L-442 | 9 | Refusing the tithe collector causes no unrest and paying does not reach the Chronicle treasury | M (cloud-m-treasury) | lane started, no result in file | M:42; M:44 |
| L-443 | 9 | Province danger is not exposed to rank verbs, no rank waives tolls, and some of their card labels are written in code | M | tolls exist since lane 2c, waiver not said | M:34 |
| L-444 | 10 | herbalism_sim keeps its own satchel count (fresh_herbs, dried_herbs) beside the ledger's rows: a second count in the botany lane's store. | W, botany lane | STATUS_W.md:162 says herbs brewed or put away now leave the glade's satchel too | W:80 |
| L-445 | 10 | The outlying markets' purses and stocks never refill (SettlementServices.open_market). | W, N | N took the outlying purses into its running session (STATUS_N.md:7); the stocks are not named there | N:41; N:44 |
| L-446 | 10 | Chronicle lands caravans only at its daily pass, so caravans are never really late or lost | M (cloud-m-treasury) | lane cloud-m-treasury started, no result in file | M:27; M:44 |
| L-447 | 11 | A perk that unlocks during play is not proved live (it shares its code path with the level toast). | X, SK? | SK's skill trees replaced the perks' choice | X:178 |
| L-448 | 11 | The members' bunk in the faction hall sleeps by day with a clock code of its own, without the night rule. | X | STATUS_Z.md:38 says a bed anywhere in town follows the Flagon's two rules | N:333; N:354 |
| L-449 | 11 | Smithy day labour answers only from more than 2.6 m: at the anvil the stables' card takes the key. | N, X | E, its words and the forge shift were rebuilt since (STATUS_Z.md:116) | N:240 |
| L-450 | 11 | test_sk_grit GRIT8 (Smith's Word) is red on cloud-t-next: quote 200, plain 286; suspected clash of W's forge price with SK's perk. | Z, SK | STATUS_Z.md:39 says a forged piece sells at W's worth with SK's perks | T:130 |
| L-451 | 11 | b-classes: replacing the P5 stubs (creator_rules.gd, lifepaths / disciplines.json) with real data and effects was left running | B, now SK? | log stops 2026-12-16 | B:13 |
| L-452 | 12 | By the Flagon, some 4 to 5 m from the door or on the forecourt, the rest prompt can be empty and E does nothing. | Z, N, X | E and its words were put on one table and the door's words win on its step (STATUS_Z.md:37, STATUS_Z.md:116) | MQ:182; SK:117; SK:261 |
| L-453 | 13 | No positioned Chronicle events (battles, sacked sites, lost caravans) reach the region, so every POI's history is made from the seed; poi_events and get_sites asked | worldgen | STATUS_V.md:20 has test_chronicle_sites_and_poi_events 46/46 | L:123; L:25; L:31 |
| L-454 | 13 | Chronicle does not send a dungeon site's builder culture and era, breach event and living faction; get_sites is not bound, so dungeon history is derived from the seed | worldgen / Chronicle | site tests in STATUS_V.md:20 suggest get_sites landed | K:30; K:44 |
| L-455 | 13 | culture_dress.gd:121 sorts StringNames by address, not text; after the repair merges, the lint baseline is to be shrunk. | people | fixed on prod-people, which trial-s4b contains; shrinking not reported | C:238, C:251 |
| L-456 | 13 | On the v2 map the living stores hold only 3 of 6 presets within the vitality bands. | PR, U | world vitality run E 6/6 later (STATUS_DUET.md:43), map not named | DUET:39 |
| L-457 | 14 | Under every theme stand the hand-made fantasy town and its voxel palette. | T, worldgen | T is making the second theme's own small world on claude/cloud-t-world2 | T:95; T:137 |
| L-458 | 14 | Not yet open to mod packs: string tables, config defaults, and the dungeon's own cache key. | T | locale pack override exists since STATUS_DUET.md:86 | C:373 |
| L-459 | 15 | Two of about forty Godot runs died with signal 11 on the engine's sound thread (AudioServer mix step); it fits the mixer fault that claude/fix-audio-bus cures. | Z, lead | STATUS_CT.md:10 says Z found and mended it (AudioBuses), and CT took that | W:183-185; CT:10 |
| L-460 | 15 | test_door_parking DP04: on re-entry the player stands 0.49 m from the inn's spawn point. | inn lane (PC) | STATUS_Z.md:222 has it passing on a quiet rerun | T:93; T:112 |
| L-461 | 15 | UI strings directive.kind.declare_war and directive.hint.declare_war are missing; panel_models, full_production_slice_skeleton, all_31_models and l10n_locale_pack_override L04/L05 fail | C21's owner / PC UI | U's later lint runs report l10n strict 0/0 | P:23; P:27; P:28; R:16 |
| L-462 | 15 | b-load's load-phase instrumentation (claude/cloud-b-load) was left running, no result | B, now perf | log stops 2026-12-16 | B:9 |
| L-463 | 15 | b-pad's check that new pages can be reached by pad and keyboard (claude/cloud-b-pad) was left running | B, now T | log stops 2026-12-16, U later ran test_pad_reach_all_screens | B:12 |
| L-464 | 15 | The valley pause menu lost its Photo Mode button (92365f30) while hamlet and inn kept theirs; test_unified_m9_m14_playable 29/32: bring it back or update the test | lead | QA's save run on dd651c6cb shows PhotoModeButton on the valley's pause menu; the test was not run | I:26 |
| L-465 | 15 | Cloud A's lists of frames and windowed runs owed by the PC (table column 'Frames owed', every lane) have no line saying they were taken. | lead (PC) | the valley was photographed for later builds | A:9 |
| L-466 | 15 | The matter step still showed a 40 ms spike on the main thread, likely MatterWatch count_box; test_valley_matter_perf was not re-run after its last edit. | cloud B (b-ws6b) | test_valley_matter_perf is green alone later (STATUS_GT3.md:148) | A:467 |
| L-467 | 15 | The cold load has not been measured against the windowed 30 s gate (146 s cold, 57 s warm headless). | perf | shipped caches and later loads of 27 to 62 s headless (STATUS_GT3.md:141) | A:373 |
| L-468 | 15 | The double-sided shadow soups (ws9b) rely on Godot behaviour that cannot be checked headless. | lead (PC) | many builds seen on the GPU since | A:899 |
| L-469 | 15 | Stage 3's picture lists (ledger pages, 14 screens, creator rows, Your Place, site levels, war table; badge glyphs) stand as 'needs PC', none reported judged. | lead (PC) | part seen on the GPU on 12-22 (STATUS_DUET.md:64) | DUET:10, DUET:15 |
| L-470 | 15 | test_overhaul_p4_valley_world P4-06: 173 mesh surfaces on trial-stage3, 160 on prod-nature, limit 120. | perf, nature | core on trial-s4b had no red | GT3:39 |
| L-471 | - | Rare signal 11 on a worker thread in long valley suites (often with a propagate_notification line); thought to be the race that op_lint and typed workers cure, never proved. | Z | the cure is on the playtest line and comes with W's join (STATUS_Z.md:46) | Z:46; Z:197; Z:221; N:28; N:293; MQ:40; MQ:142; CT:37; SK:112; W:269 |
| L-472 | - | test_life_law fails now and then, each time elsewhere (LW3, LW4, LW10, LW21); cause not found. | X, SK | SK (thefts nobody saw) and X both have it in work now | SK:29; SK:261-266; W:179 |
| L-473 | - | test_w_fix_forge_live F4 was red on cloud-z-next ff6917b3 and was not looked at since. | W, SK | STATUS_W.md:173 has the suite 6/6 on its own branch | N:27 |
| L-474 | - | The full core profile was not run on several READY shas: W's ledger, X's next, N's on-next, CT's signal-fit, SK's all and magic. | Z | Z ran it whole on 42ccc890, and named suites on the batch that holds most of them (STATUS_Z.md:7, STATUS_Z.md:35) | W:27; X:12; N:30; CT:43; SK:32; SK:109 |
| L-475 | - | The PC must rebuild the Windows DLLs and rebake the shipped caches: chronicle/ or knob_ids.h changed in lanes DB, U, M, R, V, and KERNEL_ABI 2->3 in lane L's gdx/src/region (old DLL = pages about 40x slower) | PC | the Dec 18 parts were probably rebuilt since; DB and U are of Dec 22 | DB:106; U:55; M:33; R:9; V:6; L:91 |
| L-476 | - | VISION 4.3 still says the valley's prices and standing are unmeasured, though WORLD_VITALITY F now measures them | lead | V says it updated VISION 4.3 in its own part | P:9 |
| L-477 | - | b-review's fixes F1-F6 (bandit loot after quick load, props on hamlet rebuild, spell caster rebuilt, freed lambdas) on claude/cloud-b-review never got their ready-to-merge entry | B | log stops 2026-12-16 | B:11; B:71; B:79 |
| L-478 | - | test_live_play_fixes_b: Belorgard 568 draw calls over the 180 limit plus lambda-capture errors; rerun result not logged | B, now perf | log stops 2026-12-16 | B:67 |
| L-479 | - | test_valley_life LIFE-14 and LIFE-17 failed; rerun result not logged | B, now people? | lane F logged test_valley_life PASS on Dec 17 (STATUS_F.md:139) | B:68 |
| L-480 | - | datalint had 13 R101 errors in world/region_rules.json, and save_audit an unmapped draw_call_report.gd | ? | later lanes report datalint 0 and save_audit OK | QUESTS:21; QUESTS:23; DUNGEONS:19 |
| L-481 | - | The full run of test_playable_slice_release is owed on the PC: in the cloud it is killed for memory after SR-31. | lead (PC) | it was handed to cloud B for a run alone (STATUS.md:484) | A:333 |
| L-482 | - | test_first_ten_minutes TM09 gave two different hashes for the same run under memory pressure; lane tm09 never reported its cause. | cloud A (tm09) | green in later core runs | A:737, A:25 |
| L-483 | - | The inn's test_m2_fixes, test_followups and test_settle_arson fail on millisecond limits on the base too. | perf? | cloud I later repaired five suites (STATUS_C.md:178) | A:909 |
| L-484 | - | Windows parity lines for the shape lane's kernel ABI 3 (region_parity_digest.gd, ALL 9b70a54f6b3d31cf) were owed and are not reported. | lead (PC) | shape is contained in claude/trial-s4b | D:583, D:476 |
| L-485 | - | test_ws9_census_hamlet fails on bare integration 07954815. | perf? | later core runs do not list it red | D:497 |
| L-486 | - | overhaul_checks ui_layout reports loading_veil.gd:70 (static finding, report only). | T? | later overhaul runs pass but for helm_view | C:47 |
| L-487 | - | The full list has never been run on trial-stage3 or cloud-z-all, and the causes of the twenty slowest suites were not looked for. | GT3, GT4 | GT3 and GT4 run core and full rows on trial-s4b 731db32f | GT2:38 |
| L-488 | - | test_draw_call_count: 6 MillBank and MillQuay MultiMeshes have no box (prod-look d488a9fb, prod-nature a215626b). | look | branch is in trial-s4b, where core had no red (STATUS_GT4.md:91) | GT2:30, GT3:50 |
| L-489 | - | save_audit: pose_dump.gd and title_save_notice.gd write files without a row in SAVES.md (prod-worldgen2 bc60d395, 4a13c075). | worldgen, motion? | data_tools ran on later worldgen commits, result not given here | GT3:44 |
