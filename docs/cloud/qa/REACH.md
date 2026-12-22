# QA REACH: what a player meets from Title -> New Journey -> the world (independent audit, 2026-12-22)

Tree: `claude/cloud-qa-audit` at `9e0f9493` (overhaul-integration + cloud-z-all). Read-only code tracing; Godot was not
run. Every verdict below was checked against the code, not the lanes' docs. Sources of the promise list: `docs/VISION.md`
(P1-P10, sections 2, 2.1, 3, 5), `docs/GAPS.md` (sections 1-2.2 and the G-rows), the owner's words in the lane briefs on
`origin/claude/cloud-hub` (`CLOUD_BRIEF_{B..Z,CT,DB,GT,MQ,SK}.md`), and the lanes' reach pages (`docs/cloud/{n,t,u,w,x,y}/REACH*.md`,
`docs/cloud/n/reach/*`, `docs/cloud/w/reach/*`, `docs/cloud/m/DEEDS.md`, `docs/cloud/z/PLAYTEST.md`, `docs/cloud/z/OWNERS.md`).

## How reach was traced

- **Menu.** `game/scenes/menu/main_menu.gd`: title plaques (Continue :1726, New Journey, Load :1740, Settings :1743), corner
  links (Co-op :1760, World Codex :1771, Mods :1785, Credits :1795); the wizard steps `STEP_REALM..STEP_ORIGIN` (:63-66) plus
  the creator (:2102); `launch_new_world()` (:949); ways to begin from `data/config/experiences.json`.
- **The valley's interact key.** `LivingValley._unhandled_input` (`living_valley.gd:3158`, interact at :3217) ->
  `action_context_interact` (:3028) -> `InteractPick` over `interact_candidates()` (:2786); words from `interact_prompt()`
  (:2889); acts in `use_interact_target()` (:2947); fallback `legacy_key_action()` (:3070: barrow stair, Flagon rest,
  forge shift). Cards on grounded props: `ValleyEconomyBinding.REHOSTS` (`valley_economy_binding.gd:28-56`). The eleven
  `ValleyLife` providers (`valley_life.gd:38-48`). Eight systems read E themselves and yield through `ValleyKeyGate`
  (war band `valley_war_band.gd:355`, siege `valley_siege.gd:403`, sellswords `valley_sellswords.gd:193`, muster field
  `valley_muster_field.gd:315`, horses `valley_mounts.gd:883`, family `n/valley_family.gd:1080`, homestead
  `n/valley_homestead.gd:1048`, boats `n/valley_water.gd:767`; also needs `n/valley_needs.gd:640`); each pushes its own
  HUD prompt (`ValleyHUD.show_prompt`, `valley_hud.gd:384`).
- **Keys.** Every non-debug action in `data/input/actions.json` was grepped for a handler outside tests (results in the
  "Keys" section below).
- **Panels.** Hub pages by key (`player_screens_host.gd:83-92`, `handle_hotkey` :886); the Realm Ledger (`\`,
  `living_valley.gd:3197`; pause menu `valley_pause_menu.gd:165`): 6 chapters, 30 pages (`ui/ledger/ledger_specs.gd:53-62`).
- **Callers.** All 866 non-test `class_name` scripts were indexed for references from production code (not `tests/`,
  not `tools/`): 93 have none (list in "Code nobody calls").
- **Region.** The generated country with its other towns is behind an environment variable: `ValleyWorld.region_on()`
  returns `OS.get_environment("REALM_REGION") == "1"` (`valley_world.gd:222`). Nothing in the menu sets it. Everything
  that needs the region is UNREACHABLE from New Journey.
- **Tests.** "NJ+input" = starts at New Journey and drives the game by input actions and card buttons. Caveats that apply
  to the lanes' journey tests: the menu is driven by calling `MainMenu` methods (`select_preset`, `launch_new_world`),
  not by clicking (`tests/slice_ws2/test_flagon_door.gd:94`); walking is teleport-stepping along a line
  (`tests/life/life_journey.gd:50`); and the X/life helper presses E by calling `LivingValley._unhandled_input` directly
  (`life_journey.gd:74`), which skips the eight self-reading systems' own `_unhandled_input` and the real dispatch
  order. Lane N's tests use `Input.parse_input_event` (real dispatch). "Scene-direct" = the valley scene is instanced
  without the menu; "internals" = `ValleySession.new()` or model calls.

Verdicts: **GOOD** (met by real input from New Journey, complete), **NEEDS WORK** (met, but thin/half/confusing),
**UNREACHABLE** (built and tested, but no in-world path; only a test, a debug path, a capture tool, an env var, or a
Realm Ledger card page nothing in the world points to), **MISSING** (promised, not built in this tree). Nothing here has
been seen on a GPU; GOOD means the path and the loop are there, not that it looks right.

## 1. Summary table, by pillar

### P1 World setup

| System | Verdict | Player's path, or why not | Evidence | Proving test (NJ+input?) |
|---|---|---|---|---|
| New Journey wizard (realm, rules, history, origin, who you are) | GOOD | Title -> New Journey -> 4 steps + creator -> Begin | `main_menu.gd:63-66`, `:949`, `:2102` | `test_takeover_anyone` (menu buttons pressed: yes); lanes' `wizard_journey` (menu methods, not clicks) |
| "Every advanced setting changes the world you walk in" (259 of 324 knobs offered) | NEEDS WORK | Offered in Rules/Advanced, but 81 offered knobs act only on the history sim, 41 are proven only by unit tests that call `apply_knobs` by hand, `combat.destruction`'s only reader (`VoxelBreachSim`) is never built, `player.background_mode` can never act | `docs/cloud/t/REACH_CONFIG.md` "Weak proofs", "Not offered"; `data/config/schema.json` (324 knobs) | `test_config_menu_offer`, `test_config_live_*` (mostly session-level, not NJ+input) |
| World size, biomes, climate, cultures chosen in New Journey shaping the walked land | UNREACHABLE | 13 region-only knobs (`world.size`, `biomes.*`...) are hidden with the region off; 6 more are offered but act only with the region on. The walked land is always Belorgard's 512 m basin | `valley_world.gd:222`; REACH_CONFIG "Region-only knobs" | region tests need `REALM_REGION=1` |
| Six world presets (+ v2 map generator) | NEEDS WORK | Picked on the Realm page; they change the history and the realm around you, not the basin you walk | `main_menu.gd` `select_preset`; `data/config/presets/` | `test_journey_experiences` (NJ) |
| Second theme: Prehistoric | NEEDS WORK | Setting row -> Prehistoric: four theme places west of the green, barter, themed names; the fantasy town (Flagon, smithy, granary, barrow) still stands, Chronicle names stay fantasy, inn/fines/wages still in coin | `main_menu.gd:608`; `world/theme_sites/theme_sites.gd:276`; REACH_THEME section 4 | `test_m10_prehistoric_session_e2e` |
| Third theme button: Steampunk | NEEDS WORK | Offered in the same row; gives a skin and nothing else: `SteampunkOps` and `SteampunkMechanics` have no production caller | `themes/steampunk/steampunk_ops.gd`, `steampunk_mechanics.gd` (0 prod refs) | tests only |
| Mods screen (data packs, example heath kit) | GOOD | Title -> Mods link -> the Ledger's mods page; host stages packs for the next start | `main_menu.gd:1785`; `ledger_specs.gd:56` (`mods`) | `test_modkit_pack_e2e` (internals) |

### P2 Logical presets

| System | Verdict | Player's path, or why not | Evidence | Proving test |
|---|---|---|---|---|
| Six ways to begin ("How you want to begin") | GOOD | First New Journey page; sets road, preset, take-over group | `data/config/experiences.json`; `core/journey_experiences.gd` | `test_journey_experiences` (NJ, menu methods) |
| Rule a Realm -> decrees at the War Council Table | GOOD | Begin as the town's highest-born; walk to the retinue's map table; E -> decrees (tax, muster, walls, war on a neighbour) with results in town | REHOSTS `war_council_table` `valley_economy_binding.gd:38`; `valley_activity_stations.gd:1425-1495`; `valley_lord_works.gd:300` | `test_w_lord_live` (NJ+input); `test_ruler_war` (scene-direct, buttons) |
| Serve a Household | NEEDS WORK | Takes over a guard/clerk/hand; "your place" is a line of text: "the notice board pays for work and the market buys what you make" -- no duties, no master who gives orders | `quests/data/orientation.json:40`; `valley_orientation.gd:241` `place_duty` | `test_your_place` (NJ) |
| A Merchant's Life | NEEDS WORK | Takes over a merchant/artisan: a purse and the same market as everyone; no stall or trade route of one's own | `experiences.json` `trade`; same orientation text | `test_your_place` |
| A Land at War | NEEDS WORK | Only swaps the preset to `shattered_provinces`; the start town is rarely besieged (W reach) | `experiences.json` `war` | `test_journey_experiences` |

### P3 Character

| System | Verdict | Player's path, or why not | Evidence | Proving test |
|---|---|---|---|---|
| Character creator (faces, four lifepath stages, four disciplines) | GOOD | New Journey step "Who You Are" | `main_menu.gd:2083-2102`; `scenes/menu/creator/character_creator.gd` | `test_creator_pregens` (internals) |
| Six ready-made characters | GOOD | Row at the top of the Look page | `pregens.json`, `CreatorRules.pregen_creator` | `test_creator_pregens` (internals) |
| Start with matching skills, gear, purse, ties | GOOD | Applied on arrival for a new journey | `living_valley.gd:3257` `CreatorRules.apply_to_session` | `test_your_place` (NJ) |
| Skill trees: six attributes, ~20 skills, a perk choice every 25 levels, teachers/books/rivals (owner via SK brief) | MISSING | Not in this tree (`claude/cloud-sk-trees` unmerged). What exists: six weapon families + trades by use, toasts, the drill-master's lessons | `progression/weapon_skills.gd`, `trade_skills.gd` | - |

### P4 Ways to start

| System | Verdict | Player's path, or why not | Evidence | Proving test |
|---|---|---|---|---|
| Guided beginning "The Road In", ends with Bramble the mare | GOOD | Choose guided (or answer on arrival); line ends with the horse granted | `valley_orientation.gd:321-351`, `:445` `grant_horse` | `test_orientation_live` (NJ, partly internals) |
| Sandbox start ("I know these roads") | GOOD | The Open World, or set aside on arrival | `experiences.json` `sandbox` | `test_journey_experiences` |
| Arrive after a watched history | GOOD | History step watches years pass before you step in | `main_menu.gd:65`, `start_watch_world` | menu tests |
| Take over anyone alive, ruler to beggar | GOOD | Origin step "Or live as someone who is already here" | `spawn_picker.gd:594`, `:633` | `test_takeover_anyone` (menu buttons: yes) |
| "Your Place" card and the opening tie to one's lord | GOOD | Arrival card for a take-over | `ValleyOrientation.road_offer`, `JourneyStart.resolve_opening_tie` | `test_your_place` (NJ) |

### P5 Settlements at every scale

| System | Verdict | Player's path, or why not | Evidence | Proving test |
|---|---|---|---|---|
| Belorgard, the walked town | NEEDS WORK | Arrive at dusk; one 512 m basin; homes cannot be entered, the drill-master has no body, children are not shown (PLAYTEST "Known gaps") | `valley_world.gd`, `valley_landscape_builder.gd` | `test_z_belorgard_fit` (NJ+input) |
| Linked scenes: the Sunken Flagon, Halungard hamlet, the Sunken Vault | GOOD | Flagon by its door (E); hamlet and vault by the F7 waypost overlay | `flagon_door.gd:234`; `launcher.gd:1650` `_mount_realm_travel_for_world` | `test_flagon_door` (NJ); `test_wave9_realm_travel` (NJ+input) |
| Hollowbone Barrow (occupants, webs, fires, hoards) | GOOD | E at the barrow stair (legacy fallback); HUD names it. Z open item: the act fires 6-8 m out while the words show at 3 m | `living_valley.gd:3070-3087`, `valley_hud.gd` anchor prompts | `test_ws8_dungeon_occupants`, `test_ws8_valley_dungeon_combat` (scene-direct) |
| Travel to other settlements (waystone card, atlas page) | NEEDS WORK | Works, but with the region off the arrival rebuilds the same basin for another settlement id; a besieged town is the only reason to go | `living_valley.gd:2554` `_rebuild_world_for_hamlet`; `valley_road_travel.gd:232` | `test_w_travel_live` (NJ+input) |
| A generated country: three real settlements with their people, stalls, inns, interiors; start anywhere | UNREACHABLE | Built (cloud F, D) but only with `REALM_REGION=1` | `valley_world.gd:222`; `living_valley.gd:2833-2845`, `:3039-3043` (region-only branches) | `test_settlement_start` etc. (env var) |
| Site dungeons: 13 kinds, depth tiers, culture/history, entrances (cloud K) | UNREACHABLE | Mouths exist only in the region (`SettlementEntrances.entrances_of` reads `world.region`); `site_dungeon_slot` returns null with region off | `world/settlement/settlement_entrances.gd:30-40`; `valley_world.gd:976-985` | region tests only |
| Cities of hundreds of buildings, each culture's own hamlets-to-capitals | MISSING | VISION section 5 P5 itself: "Cities of hundreds of buildings are not walkable yet" | `docs/VISION.md` section 5 | - |
| 30 kinds of establishments you enter and use, arenas, a town's rhythm, owning one (CT brief) | MISSING | `claude/cloud-ct-work` not merged (39 commits); only the Flagon has a walkable interior | branch state | - |
| Biome identity, landforms, POI set pieces (L brief) | MISSING | `claude/cloud-l-all` not merged (71 commits); set pieces wait on a DLL rebuild | branch state | - |
| Dungeon room blueprints, secrets, 12 puzzle families (S brief) | MISSING | `claude/cloud-s-*` not merged | branch state | - |
| Dungeon bosses, loot worth the trip, difficulty, life after (DB brief) | MISSING | `claude/cloud-db-all` not merged (75 commits) | branch state | - |
| Procedural mission-graph dungeons with levers, bridges, collapsing floors, water levels | UNREACHABLE | `ProceduralDungeonHost` (the only user of `DungeonMechanics`) is instanced only by a capture tool | `scenes/dungeon/tools/capture_dungeon_polish.gd:442`; no other caller | tests/capture only |

### P6 People with lives

| System | Verdict | Player's path, or why not | Evidence | Proving test |
|---|---|---|---|---|
| Talk to any resident (topics, deed lines, rumours, quest hooks, faces) | GOOD | E in front of a resident | `living_valley.gd:2847-2850`; `valley_talk.gd:329-331`, `interact_from_player` | `test_ws3_valley_talk_live` (scene-direct, input) |
| Routines, needs, moods, traits, memory, fading opinions of you | GOOD | Felt through talk, faces and barks (not readable directly) | `people/people_sim.gd`; VISION section 5 P6 | `test_valley_vitality` (headless, internals) |
| The town acts on a crisis (queues at the granary, crowd at a ruin, barks naming it) | GOOD | Appears when the Chronicle's town is in famine/fire/siege (the player's own granary fire makes one) | `ai/resident_schedule_table.gd`; `people/person_store.gd` `town_reasons` | `test_valley_town_crisis` (internals) |
| Births and deaths in the walked town | MISSING | "Nobody in town is born or dies" | `docs/cloud/z/PLAYTEST.md` Known gaps | - |

### P7 Realm layer

| System | Verdict | Player's path, or why not | Evidence | Proving test |
|---|---|---|---|---|
| The realm reaching town: collectors, wardens, refugees, heralds, notices | GOOD | Arrive on the road and green on the clock; E for their cards | `world/realm/realm_arrivals_view.gd:446`; `world/clock/valley_clock_hooks.gd:82` | lane M tests |
| Decrees with results you can walk past (tax notice, levy on the green, wall works) | GOOD | As a ruler, at the map table | `valley_lord_works.gd:300` | `test_w_lord_live` (NJ+input) |
| A lord's court (judge the town's people) | NEEDS WORK | A bench 12 m from X's assize at the same waystone: two courts in one spot; cases come only from the watch | `valley_court.gd`; `docs/cloud/z/OWNERS.md` "Courts" | `test_w_court_live` (NJ+input) |
| Plots against a ruler, by standing | NEEDS WORK | The map table's plots page; "In tests no plot ever toppled a ruler" | `valley_activity_stations.gd:1450-1460`; `world/realm/plot_desk.gd` | `test_plot_live` (internals: `ValleySession.new()`) |
| War band: hire, wages, orders F2/F3/F4/F6, morale, desertion | GOOD | Muster at the training yard rail (E), orders by keys | `combat/warband/valley_war_band.gd:355` | `test_m_warband_live` (scene-direct, walks) |
| Join and tip a Chronicle battle (muster field, march with the levy) | NEEDS WORK | Muster field E; the result reaches the Chronicle capped by standing; `warband_battle.gd` stays panel/command only | `valley_muster_field.gd:315`; `docs/cloud/w/REACH.md` item 1 | `test_m_battle_live` (scene-direct) |
| Sellswords | GOOD | Their camp by the yard, E | `valley_sellswords.gd:193` | `test_sellsword_muster_journey` (NJ+input) |
| Sieges in the walked world | NEEDS WORK | Only by travelling to a besieged town; your four answers never lift the Chronicle's siege; "a siege's end ignores what you did there" | `living_valley.gd:1741` `ValleySiege.frame`; `valley_siege.gd:403` | `test_walked_siege_journey` (NJ+input) |
| Villains with a life (chiefs, barons, cult leaders, tyrants) | GOOD | Wanted post by the notice board, their lairs, encounters | `world/wild/villains/valley_villains.gd:194` | `test_villains_journey` (NJ+input) |
| Elections and campaigns (lobby, bribe, speech, ballot day) | UNREACHABLE | `ElectionCampaignSim` is reached only by the Ledger's "election" page; no hustings, ballot or candidate in the world | `ledger_specs.gd:58`; `valley_session.gd` | panel tests |
| Naval war, shipyards, armadas | UNREACHABLE | Ledger "war_sea" page only; no coast in the valley | `ledger_specs.gd:58` | panel tests |

### P8 Economies

| System | Verdict | Player's path, or why not | Evidence | Proving test |
|---|---|---|---|---|
| Market stall trade and the Market page | GOOD | E at a stall keeper; `;` for the hub page | `living_valley.gd:2854-2870`; `valley_deeds_presenter.gd:254` | `test_ws7_economy` (NJ, partly internals) |
| Prices that move with the world and with you | NEEDS WORK | Deeds move grain prices (3 -> 48 cp); but "Belorgard's market barely moves", player sales never reach the Chronicle's economy (discount sits on the valley side) | `docs/cloud/m/DEEDS.md` section 3; `docs/cloud/n/REACH.md` "Still missing" | `test_m_deeds_live` (scene-direct) |
| Caravans: meet, escort, raid | GOOD | A cart on the road, E | `living_valley.gd:2798-2803`; `valley_caravan_parties.gd` | `test_ws7_economy` CARAV; `test_w_travel_live` |
| Banking: deposit, loan, letter of credit, default -> bounty | GOOD | Counting house table in the market, E | `valley_road_travel.gd:232` | `test_w_travel_live` (NJ+input) |
| Crafting at the forge, yard kitchen, wise-woman's bench (simple/standard/deep) | GOOD | E at each station | REHOSTS `valley_economy_binding.gd:52-55`; `crafting/station_craft.gd` | `test_w_craft_live` (NJ+input) |
| Livelihoods: fish, farm, keep animals, dig, hunt, sell | NEEDS WORK | Mill race, strip, pen, quarry face, produce buyer by E; mining and hunting are card actions, not voxel digging or stalking; no timber | `n/valley_land.gd:555`; `valley_economy_binding.gd:340` | `test_n_land_e2e` (NJ+input) |
| Own shop (homestead business) | NEEDS WORK | After building a homestead; prices and till; no staff to hire | `n/valley_homestead.gd:1048` | `test_n_home_e2e` (NJ+input) |
| Day labour at the forge | GOOD | E at the smithy front (legacy fallback); pay + smithing | `living_valley.gd:3054-3060` | `test_life_skills` SK8 (NJ, direct handler) |
| Barter economy (Prehistoric) | NEEDS WORK | Market is barter under that theme, but rent, fines, wages, horses and the Flagon still take coin | REACH_THEME section 4 | `test_m10_prehistoric_session_e2e` |
| Realm houses: mint, guilds, auctions, caravanserai, cathedral works, tournaments, festivals, abbey, mercenary company, canals, polders, distillery, pageants... (66 M12 sims) | UNREACHABLE | Six Realm Ledger pages of cards ("houses" chapter); none stands in the world; their 60+ voxel builders have no non-test caller | `ledger_specs.gd:61`; `valley_session.gd:120-125`; e.g. `TournamentVoxelBuilder` (0 prod refs) | panel/model tests |

### P9 Bounded butterfly effect

| System | Verdict | Player's path, or why not | Evidence | Proving test |
|---|---|---|---|---|
| A deed reaches the Chronicle and spreads (prices, notices, rumours, Worldline) | GOOD | Burn the granary, deliver grain, kill Ironhand Cleaver | `valley_deeds_presenter.gd:196`; `docs/cloud/m/DEEDS.md` | `test_m_deeds_live` (scene-direct, input) |
| The walked valley's own long-run balance (prices, standing over seasons) | NEEDS WORK | VISION 4.3: "Not yet measured: the walked valley's prices and the player's standing over seasons"; Z soak is 30 days | `docs/VISION.md` 4.3; `tests/z/test_z_long_play.gd` | `test_z_long_play` (NJ+input) |

### P10 Your impact, felt

| System | Verdict | Player's path, or why not | Evidence | Proving test |
|---|---|---|---|---|
| Deeds: granary, grain, bandit captain, stall theft | GOOD | Board, granary, stall cards; the captain is a real fighter | `living_valley.gd:2852-2870`; `valley_deeds_presenter.gd:196-254` | `test_valley_deeds_live` (scene-direct, keys and cards) |
| Witnesses, rumour, the watch walks to you, arrest card | GOOD | Commit a deed in sight | `valley_watch_pursuit.gd`; `valley_deeds_presenter.gd` | `test_valley_crime_chain` (scene-direct) |
| Lock-up, assize trial, fines, sentence | GOOD | Go quietly; the assize by the waystone | `valley_law_life.gd:123` | `test_life_law` (NJ+input*) |
| Fence, disguise, parcel job, heat | GOOD | Hooded fence behind the Flagon at night | `valley_law_life.gd:123` | `test_life_law` |
| Pickpocketing, lockpicking, heists in the valley | UNREACHABLE | `steal` (T) is handled only in the Flagon interior (`inn_evening.gd:3304`); in the valley T does nothing; heists and lockpicking are the Ledger "heist" page | `inn_evening.gd:3304`; `ledger_specs.gd:57` | Flagon tests; model tests |
| Factions: join, rank, dues, council motions, members' door | GOOD | The realm's hall north of the notice board | `valley_faction_hall.gd:61`; `valley_council.gd:457` | `test_life_factions` (NJ+input*) |
| Buy a house in town (Eastgate Cottage, Orchard End): sleep, chest, lodger, upkeep | NEEDS WORK | E at the door; but the house cannot be entered; furnishing sets stand by the door | `valley_homes_life.gd:56` | `test_life_property` (NJ+input*) |
| Build a homestead from plans (land agent, stages over days) | NEEDS WORK | South road past Harrow's Stable; interior not walkable; its bed does not bind the hearth; a bought cottage is not a family home | `n/valley_homestead.gd:1048`; OWNERS.md "House and homestead" | `test_n_home_e2e` (NJ+input) |
| Manor / estate from the assize waystone | NEEDS WORK | A card bought at a waystone; weekly rent on the clock; a third housing path | `valley_manor.gd`; REHOSTS `assize_exchequer_pillar` | `test_valley_m7_craft_property_faction_e2e` |
| Inheriting from a notable's death | UNREACHABLE | `record_notable_death` has no live caller | grep: no non-test caller | unit tests |
| Courtship, marriage, children, heir, play on as heir | NEEDS WORK | "Court" in talk; children have no bodies; permadeath is off by default and with no heir a fall still lets you get up | `valley_talk.gd:330`; `n/valley_family.gd:1080` | `test_n_family_e2e` (NJ+input) |
| Pets, tavern dice, performing | NEEDS WORK | Flagon forecourt; simple meshes | `n/valley_family.gd` | `test_n_family_e2e` |
| Companions: recruit by talking, follow, opinions, camp, lend gear, leave, die | NEEDS WORK | Six wait in town; the `companion_order` key (Z) has no handler anywhere; death path "wired, not staged" | `valley_companion_life.gd:215`, `:884-905`; actions.json `companion_order` | `test_life_companions` (NJ+input*) |
| Skills by use, toasts, drill-master lessons, perks felt in combat | GOOD | Fight, forge, lessons at the drill ring; K sheet | `valley_skills_life.gd:113` | `test_life_skills` (NJ+input*) |
| Perk verbs (active perk abilities) | UNREACHABLE | `invoke_perk_verb` has no caller outside tests | grep | unit tests |
| Notice board -> journal, dynamic quests from situations, quest hooks in talk | GOOD | E at the board; "accept" in talk | `living_valley.gd:2852`; `valley_talk.gd:331-345` | `test_valley_quest_board` (internals); `test_m4_proof` |
| Long story lines with acts, branches, endings (MQ brief) | MISSING | `claude/cloud-mq-*` not merged | branch state | - |
| Worldline (F8) and the Chronicle book (F11) | GOOD | Keys in the valley | `living_valley.gd:3193`, `:3201` | `test_m_deeds_live` |
| Bounties and wanted posts | GOOD | Wanted post by the board; loan default and plots also post bounties | `valley_villains.gd`; `valley_road_travel.gd` | `test_villains_journey`, `test_w_travel_live` |

### Cross-cutting play

| System | Verdict | Player's path, or why not | Evidence | Proving test |
|---|---|---|---|---|
| Melee combat: attack, heavy, block, dodge, shove, stances, lock-on, yield | GOOD | Keys in `PlayerController.ACTIONS` | `actors/player/player_controller.gd:30-39` | combat suites (scene-direct) |
| Beasts and ghosts on the road | NEEDS WORK | Fought "by odds": no bodies (Y) | `docs/cloud/y/REACH.md` "Still missing" | `test_wild_encounters_journey` |
| Three staff spells (Flame, Tide, Storm), fire spread, the fire crew | GOOD | G casts, 5/6/7 choose, Tab cycles; a fire is a deed | `living_valley.gd:3225-3229`, `:4046` | `test_valley_spell_matter`, `test_valley_fire_crew` (scene-direct) |
| Composed spells: 7 schools x 7 forms, runes, wards (the Ledger's spell composer) | UNREACHABLE | You can compose and select a recipe on the "spells" page, but no key casts it: `LivingValley.action_cast_composed` is called only by a capture tool; `ValleyM9SpellBridge.cast_from_book` has no caller | `living_valley.gd:3876`; `tools/visual_audit/s10_spell_frames.gd:272`; `magic/valley_m9_spell_bridge.gd:314` | model tests |
| Horses: Bramble, buying at Harrow's Stable, whistle (H), riding | GOOD | H calls, E mounts | `valley_mounts.gd:883-898` | mount suites; `test_orientation_live` |
| Mounted combat and horse gear | NEEDS WORK | Gear at the stable; fight from a war saddle; no swing animation from the saddle | `n/valley_saddle.gd`; `n/valley_water.gd:155` | `test_n_water_e2e` (NJ+input) |
| Swimming, rowboats, the ferry | NEEDS WORK | Wade's Boats at the millpond (E); the rower uses the riding pose | `n/valley_water.gd:767` | `test_n_water_e2e` (NJ+input) |
| Coastal sailing | UNREACHABLE | `CoastalVoyage` has no production caller; no coast | `depth/coastal_voyage.gd` (0 prod refs) | unit test |
| Survival needs (hunger, thirst, fatigue, warmth, disease, remedies) | NEEDS WORK | Off by default (`player.needs = wet_cold`); "Needs: Full" is in World rules > Advanced | `n/valley_needs.gd:640`; PLAYTEST "Rules to turn on" | `test_n_needs_e2e` (NJ+input) |
| Rest and wait | NEEDS WORK | `rest_wait` (N) is handled only in the Flagon interior (`inn_evening.gd:3334`); in the valley you rest at the Flagon's door, a bought house, a homestead bed, a camp, or a wayside camp: five ways, no key | `living_valley.gd:2617`; `inn_evening.gd:3334` | `test_flagon_door` FD11 |
| Road traffic, wayside life, animals crossing | GOOD | Walk the six roads; E on travellers and scenes | `world/roadlife/road_life.gd:68`; `world/wayside/wayside_life.gd:281` | `test_road_life_journey`, `test_wayside_journey` (NJ+input) |
| Rumours that lead somewhere, the map's knowledge | GOOD | Ask residents and travellers; marks on the map | `world/rumours/valley_rumours.gd:461` | `test_rumours_journey` (NJ+input) |
| Road and wild encounters drawn from the live world | GOOD | Walking out and fast travel; talk, help, rob, fight. An encounter standing at save time is lost on reload | `world/wild/wild_encounters.gd:58` | `test_wild_encounters_journey` (NJ+input) |
| Places outside towns, nests, hunting grounds | GOOD | Shrines, stones, den, bandit camp on the map; E | `world/wild/places/valley_places.gd:218` | `test_wild_places_journey` (NJ+input) |
| Player digging, terraforming, building with voxels (G-1, G-76); staged construction, signage, mobile settlements, monster architecture (G-62..G-64, G-72, G-77) | UNREACHABLE | No input digs or places voxels; `LandPlan`, `StagedConstruction`, `SettlementSignage`, `MobileSettlement`, `MonsterArchitecture`, `VoxelBreachSim` have no production caller (GAPS marks them CLOSED) | 0 prod refs (see list) | unit tests |
| Hub pages: Journal J, Inventory I, Map M, Market ;, Crafting ', Chronicle L, Character K, Companions P, Council O, Crime U | GOOD | Keys | `player_screens_host.gd:83-92`, `:886-920` | `test_ws7_economy` hub x10 |
| Realm Ledger (\, pause menu): 27 in-journey pages over the panel models | NEEDS WORK | Open, but most of its pages are abstract simulations with card verbs and no world presence (see the UNREACHABLE rows) | `ledger_specs.gd:53-62`; `valley_pause_menu.gd:165` | `test_realm_ledger` |
| Settings, remapping, accessibility, gamepad | GOOD | Title and pause | `main_menu.gd:1743`; `valley_pause_menu.gd:181` | B9 suites |
| Saves: quick save/load, autosave, Ironman, Continue, Load Journey | GOOD | F5/F9, pause "Save Journey", title | `living_valley.gd:3240-3243`; `valley_pause_menu.gd:186` | `test_life_skills` SK10 etc. |
| World Codex | GOOD | Title link, pause, hub header | `main_menu.gd:1771`; `valley_pause_menu.gd:156` | `test_release_dev_gate` DG11-12 |
| Photo mode | GOOD | Pause -> Photo Mode | `valley_pause_menu.gd:195` | photo suites |
| Co-op ("Sharing a journey with a friend") | NEEDS WORK | Title link opens a lobby over a `LoopbackTransport`; no network peer exists anywhere in `game/` (no ENet/WebSocket), so no friend can join | `main_menu.gd:260`, `:1760-1765` | `test_four_slot_lockstep_soak` (internals) |

`*` NJ+input through `life_journey.gd`: E is delivered by calling `LivingValley._unhandled_input` directly, so the
real dispatch order with the eight self-reading systems is not exercised.

## 2. Counts per verdict

| Verdict | Rows |
|---|---:|
| GOOD | 49 |
| NEEDS WORK | 31 |
| UNREACHABLE | 13 |
| MISSING | 8 |
| **Total** | **101** |

(Counted from the tables above. The 66 M12 simulations are one row; counted one by one, UNREACHABLE would be 78.)

## 3. Built but unreachable, in order of how much a player would miss it

1. **The generated country and its towns** (cloud F, D; P5 "travel between settlements"). Three real settlements
   with people, stalls, inns and interiors, start-anywhere, and the region roads that U and Y wrote for, all behind
   `REALM_REGION=1` (`valley_world.gd:222`). With it off every journey is one 512 m basin.
2. **Site dungeons** (cloud K: 13 kinds, depth tiers 1-5, culture and history, entrances). Their mouths are region
   data (`settlement_entrances.gd:30-40`); `site_dungeon_slot` returns null with the region off (`valley_world.gd:976`).
   The player has one barrow and the Sunken Vault.
3. **Composed magic** (M9: 7 schools x 7 forms, runes, wards, legality). Composed and selected on the Ledger's
   spells page, never cast: `action_cast_composed` (`living_valley.gd:3876`) is called only by
   `tools/visual_audit/s10_spell_frames.gd:272`; `cast_from_book` (`valley_m9_spell_bridge.gd:314`) has no caller.
4. **Pickpocketing, lockpicking and heists in the valley.** `steal` (T) is handled only in `inn_evening.gd:3304`;
   the heist sim is a Ledger page (`StealthHeistModel`).
5. **Procedural mission-graph dungeons with mechanics** (levers, bridges, collapsing floors, water levels):
   `ProceduralDungeonHost` is instanced only by `scenes/dungeon/tools/capture_dungeon_polish.gd:442`.
6. **Bosses.** `BossEncounterSim` is reached through the Ledger's tactics page and router ops only; nothing named
   waits in a dungeon (DB lane unmerged).
7. **Building and digging with your hands** (G-1, G-76, G-62/63/64/72/77): no input; `LandPlan`, `StagedConstruction`,
   `SettlementSignage`, `MobileSettlement`, `MonsterArchitecture`, `VoxelBreachSim` have no production caller, yet
   `docs/GAPS.md` section 2 marks them CLOSED.
8. **Elections and campaigns** (G-45): Ledger "election" page only.
9. **The 66 "realm houses" simulations** (mint, guilds, cathedral works, tournaments, festivals, abbeys, mercenary
   companies, canals, polders, distilleries, pageants...): six Ledger pages of cards; 60+ voxel builders for them
   are referenced only by tests and capture tools.
10. **Naval: shipyards, armadas, coastal sailing**: Ledger "war_sea" page; `CoastalVoyage` has no caller.
11. **Inheriting from a notable's death** (`record_notable_death` has no live caller).
12. **Perk verbs** (`invoke_perk_verb` has no live caller).
13. **World size, biomes, climate chosen in New Journey shaping the walked land** (region-only knobs).
14. **Enchanting and the M13 "depth" verbs**: Ledger workshop/depth pages only (`EnchantingReservedCrafts` via
    `m13_session.gd` and `crafting_workshop_model.gd`).

Also dead or dev-only: the `companion_order` key (Z) has no handler anywhere; `RoadEncounterDirector` is mounted only
for the dev console (superseded by Y's `WildEncounters`); the legacy kiosks (`show_legacy_kiosk_props = false`,
`living_valley.gd:61`) are a second copy of the stations, waystones, road encounters and wilderness sites that the
REHOSTS cards already serve; the debug deed keys need `--dev-shortcuts`.

## 4. Code nobody calls (production references = 0), 93 classes

Mostly voxel builders for the M12/M13 showcase simulations (60+: `TournamentVoxelBuilder`, `ShipyardVoxelBuilder`,
`RoyalMintVoxelBuilder`, `MonasticAbbeyVoxelBuilder`, `BossVoxelBuilder`, `TreasuryVaultVoxelBuilder`...), plus these
systems: `CoastalVoyage`, `LandPlan`, `StagedConstruction`, `SettlementSignage`, `MobileSettlement`,
`MonsterArchitecture`, `VoxelBreachSim`, `QuestGoalTracker`, `BubbleAiDirector`, `VillagerRosters`,
`TerrainStreamHost`, `SteampunkOps`, `SteampunkMechanics`, `PrehistoricOps`, `WorldSetupModel`, `SiteDungeonEntrance`,
`RigArena`, `CombatFeelVfxArena`. (Index: every `class_name` outside `tests/` and `tools/`, referenced by name or
`res://` path from another production `.gd`/`.tscn`.)

## 5. Overlaps: two (or more) of the same thing

| Thing | The copies | Effect on the player |
|---|---|---|
| Housing | X's bought cottage (`valley_homes_life.gd`), N's homestead (`n/valley_homestead.gd`), the manor/estate card (`valley_manor.gd`), the Ledger's homestead page (`HomesteadFamilyModel`) | Four ways to own a home; two furnishing models; the cottage is not a family home, the homestead bed does not bind the hearth (OWNERS.md) |
| Sleeping/resting | Flagon door rest (legacy E), Flagon interior (N key), inn bed (region), cottage, homestead bed, companion camp, wayside camp | Seven places, one shared path since Z, and the N key works in one of them |
| Hunting | Y's hunting grounds, N's hunt at the spoor post, the legacy hunter's blind and spoor-post cards (REHOSTS), `ForageHunt`, U's "Watch the deer" pointing to Y | Four hunting entries in one valley |
| Crafting | W's three stations, the hub Crafting page ('), the Ledger workshop page, the forge shift (X day labour 2.6 m from W's forge) | Same anvil, two prompts; smithing counted twice (`StationCraft.skill_by_slot` and `TradeSkills`) |
| Followers | X companions (cap 4) inside W's war band (6-20), the war council table's `CompanionRetinueSim` "Sworn Retinue", the P page's `CompanionParty`, N's pets | Three follower lists with different caps; Z folded X into W but the retinue station is separate |
| Road encounters | Y `WildEncounters` (chooser), W road travel (stager), Wave-8 `ValleyRoadEncounters` (rehost props), `ValleyCombatEncounters` fixed camp, `RoadEncounterDirector` (dev console), U `RoadLife` travellers | Six sources; W's party and Y's walk-in do not check each other (OWNERS.md) |
| Courts | X's assize (judges you) and W's lord's bench (you judge), at one waystone 12 m apart | Two courts in one spot |
| Travel | F7 waypost overlay (scene hops), the wayfarers' waystone card, the Ledger atlas page, the map screen's hamlet travel, the region (off) | Four travel UIs with different destinations |
| Rumours | `DialogueService` rumour topic, U's `ValleyRumours`, the road's `RumourContractEngine`, `PlayerQuestLog.record_rumor` | Different lists in talk, the map and the journal |
| Skills | `WeaponSkills`, `TradeSkills`, `StationCraft.skill_by_slot`, `ItemLedger` trade skills, creator disciplines, the M9 composer's school skills, `riding` | No one sheet holds them all |
| Purse | `ValleySurfaces` (the one purse) kept equal to ItemLedger coin, PropertyDeeds coin, M8, the family sim; outside it on purpose: house chest, homestead till, wages owed, sellsword debt, craft buyers' purses | Works (Z LP3) but is five reconciled copies |
| Needs | `session.needs` wet/cold tick (`living_valley.gd:1717`), N's `ValleyNeeds`, `FullNeedsDiseaseSim`, the Ledger "needs" page | Two drains, one switched by a knob |
| Themes | Prehistoric (real data) and Steampunk (a skin) offered side by side | The steampunk button promises a world it does not have |

## 6. Too much for a player?

- **Keys:** 67 world actions on 69 default keys (movement and camera aside, about 45 to learn), including F1-F11,
  `\`, `;`, `'`, `=`, `,`, `.`, 5-9 and 0. Three are dead in the valley (T steal, N rest/wait, Z companion order).
- **Panels:** 10 hub pages, a 27-page Realm Ledger in six chapters, the Worldline (F8), the Chronicle book (F11), the F7
  travel overlay, the pause menu's Journal & Map, Codex, Almanac, plus interaction cards at 22 REHOSTS props and five
  waystones.
- **Settings:** 259 New Journey knobs offered (324 in the schema), 43 client prefs.
- **Interact kinds:** 23 candidate kinds in `interact_prompt`, 11 `ValleyLife` providers, eight self-reading systems
  and three legacy fallbacks all compete for E; Z had to add `ValleyKeyGate` to arbitrate.
- **Meters and currencies:** coin plus faction standing and rank, deed standing (1-4), fame, infamy and underworld heat,
  resident opinion and familiarity, companion approval, and under Prehistoric a barter numeraire.
- **New terms in the first hour:** waystones (five, each with a pillar name), the War Council Table, the Realm Ledger
  and its chapters, Worldline, Chronicle, the assize, tithe granary, Your Place.
