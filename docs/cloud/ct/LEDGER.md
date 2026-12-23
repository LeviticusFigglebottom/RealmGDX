# The Realm Ledger audit (cloud CT)

What every ledger page, realm-house simulation and "pillar" simulation is, what a player can do with it in the walked world today, what it shares with the lanes' real systems, and one verdict. Audit of `claude/cloud-ct-ledger` at `5aa3411e` (every line number is at that commit); what was done with it is section 5.

**The verdicts.** *keep*: a player meets it in the walked world. *join*: its rules or words go into a CT business that exists. *hide*: no way for a player to meet it; it leaves the ledger, the hub, the prompts and New Journey's rules by one list in data; its code, its tests and its saved state stay.

For the house and pillar tables, *keep* means the sim's rules are met through a door in the world that holds **its own copy** of the sim (a prop, a card, the Flagon, the hamlet). The ledger card and the console entry are second copies: they leave with the hidden pages either way. The world copy must not be switched off by the hide list.

Abbreviations: CT = our town businesses (`data/themes/fantasy/towns/kinds/`); W = trade, craft stations, travel, the ruler; N = livelihoods, needs, homestead, family, water; X = law, companions, property, skills, factions; MQ = the story lines (crown, war, below, faith, guilds, past, wild on `origin/claude/cloud-mq-frame:data/stories/lines/`). All file paths are under `game/` unless they start with `data/`, `docs/` or `tools/`.

## 1. The ledger's pages (27 in a journey; 3 before it are out of scope)

Pages and chapters: `ui/ledger/ledger_specs.gd:52-62`. Which pages a person sees: `ui/ledger/who_may.gd:111-133` and `data/ui/ledger_who_may.json:156-221`.

| page | what it is | what a player can do with it in the walked world today | shares with | verdict | reason |
|---|---|---|---|---|---|
| journal | Orientation, quests, the notice board, news, journal entries (JournalChronicleModel) | The notice board takes quests by E (living_valley.gd:2852, QA REACH); quests and story lines land in it | Hub Journal (J); MQ lines write `story:<line>` quests (MQ STORIES.md 'The journal') | keep | Used in the world every hour |
| character | Worn gear, pack, skills (CharacterInventoryModel) | Same goods and skills as the hub Inventory (I) and Character (K) pages (player_screens_host.gd:84,89) | Hub I and K; X skills; W items (ItemLedger) | hide (fold) | A third copy of I and K; only its Repair verb is missing from the hub (inventory_screen.gd has none). Recommended as one of the two to drop |
| atlas | Settlements, travel, recent trips (AtlasTravelModel) | Travel by the wayfarers' waystone card (valley_pillar_hub.gd:529-532, W ValleyRoadTravel); with the region off a trip rebuilds the same basin (QA REACH line 95) | W travel; the M atlas | keep | Travel is a world act |
| site_dungeons | Site dungeons and their errands (SiteDungeonModel) | Nothing: `site_dungeon_slot` returns null with the region off (valley_world.gd:976-985); yet it is in every journey's first pages (ledger_who_may.json:162) | K region; MQ 'below' | hide | Region off by default |
| codex | How much of the World Codex is known; marked and met entries (WorldCodexPanelModel) | Waystones, sites and road encounters add entries (valley_pillar_hub.gd:437-449); the full codex opens from the hub header and the pause menu | the World Codex screen | keep | Fed by the world; but see the README on chapters VII-X |
| market | Price board, buy and sell, rent a room, a work shift (MarketTradeModel) | Stall keepers by E (living_valley.gd:2854-2870, QA REACH) | Hub Market; W/N one price board; CT shops | keep | Used in the world |
| needs | Body bars, illness, a livelihood summary (LivelihoodHudModel) | Under 'Needs: Full' N's hunger, thirst, sleep and illness drain in the valley (n/valley_needs.gd); off by default (QA REACH 'Survival needs') | N needs; CT food and rest | keep | N's needs are met in the world |
| camp | Pitch a shelter, cook, sharpen, keep watch; forage, mine, hunt (CampGatherModel) | Nothing on this page: its CampcraftHearthSim is built only by this page and the router (camp_gather_model.gd:28-30; valley_sim_command_router.gd:695). The world's camps are X's 'Make camp' with companions (valley_companion_life.gd:744) and the travellers' campfire station (its own copy, valley_activity_stations.gd:9); forage/mine/hunt in the world are N's land cards | X companions' camp; N land; W bench | hide (recommended) | Challenge to the lead's 'keep': no world door reaches this page's camp; the second page to drop |
| spells | The M9 spell composer: the caster's book, ready a spell (SpellComposerModel) | Spells written at the wise-woman's table (SK, `game/magic/spell_craft.gd`) stand here and are readied; the cast key casts them. Writing here is refused with the place to go | magic; the inventory's spell row (inventory_screen.gd:981-1000) | keep (was: hide, until written spells had a key) | A caster's book; shown once he has one or is trained |
| war_band | Muster, orders, members, hire (WarBandModel) | Muster at the training-yard rail by E, orders by keys (combat/warband/valley_war_band.gd:355) | W war band; X companions (one band, OWNERS.md) | keep | Used in the world |
| companions | Party, follow/hold, recruits (CompanionPartyModel) | Recruit by talk; the same CompanionParty as the walked companions (valley_companion_life.gd:97, :900) | X companions; W war band | keep | Used in the world |
| law | Bounty, charges, trial, pleas, history (LawCrimeModel) | Arrest, lock-up, assize, fines (valley_law_life.gd:123); the same CcSession (valley_law.gd:109) | X law; CT courthouse, gaol | keep | Used in the world |
| civic | Owned and for-sale houses, factions, realm decrees (CivicCardsModel) | Houses bought at their doors are X's PropertyDeeds (civic_cards_model.gd:34-49; valley_homes_life.gd:56) | X property and factions; W ruler (directives) | keep | Used in the world |
| war_sea | Walls, the bank, sea passage, the shipyard (WarSeaCardsModel) | Nothing new: no coast, no shipyard in the valley; walls and the bank are W's walked siege and counting house (valley_siege.gd:403; valley_road_travel.gd:232) | W siege, banking; CT wharf, shipyard | hide | No coast; the rest is W's |
| election | Campaigns and ballot day (ElectionCampaignModel) | Nothing: ElectionCampaignSim is reached only by this page and its router ops (valley_sim_command_router.gd:733) | W ruler; MQ 'crown' | hide | No hustings, ballot or candidate in the world |
| workshop | Stations, the bench at work, commissions, reserved crafts, patterns (CraftingWorkshopModel) | W's forge, kitchen and bench make real ItemLedger goods (crafting/station_craft.gd:21) that this page lists; its commissions and reserved crafts are M13 (EnchantingReservedCrafts, crafting_workshop_model.gd:79-90) with no world door (QA REACH item 14) | W craft stations; hub Crafting (C); CT smith, alchemist | keep | Keep the bench and patterns; the M13 sections should go with the hide |
| homestead | Plots and creel, the house and its trade, the estate, family, pastimes (HomesteadFamilyModel) | Partly: the family and the creel are N's real records (n/valley_family.gd:94; n/valley_land.gd:449); the estate is ValleyManor (the assize waystone card); the 'house' is LivelihoodsSession's homestead, not N's walked one (n/valley_homestead.gd does not read session.livelihoods) | N homestead, family, land; X house; ValleyManor | hide | A fourth housing copy. Note: hiding loses the only panel view of N's family; N's own cards remain |
| heist | Senses, locks, traps, pockets (StealthHeistModel) | Nothing: T (steal) works only in the Flagon (inn_evening.gd:3304); the strongbox station has its own copy | X law; MQ 'guilds' | hide | No world door |
| depth | M13 mounts, ships, holdings (DepthRealmModel) | Nothing: the walked horses are N's valley_mounts; no ships; no holdings | N horses; W ruler | hide | No world door |
| court | Plots, notables, faiths, mind arts, the sky (CourtPoliticsFaithModel) | Nothing of its own: its plots are NotablesV2Sim's (court_politics_faith_model.gd:324-330), the walked plots are the map table's PlotDesk (valley_activity_stations.gd:1450-1460); notables are on the hub Council (O) | Hub Council; R plot desk; MQ 'crown', 'faith' | hide | A second plots system |
| tactics | Stance, bosses, lairs, mechanisms, spoor, hardship (TacticalCombatModel) | Nothing: BossEncounterSim is built only by this page and the router (tactical_combat_model.gd:103; valley_sim_command_router.gd:1106) | combat; Y lairs (valley_places.gd:826); DB bosses (unmerged) | hide | No world door |
| institutions | The realm house page: 12 institutions: mint, guilds, auctions, medicine, intrigue, dynasties, assize, academy, cathedral, troupe, rumour contracts, university (InstitutionsRealmModel) | Nothing: no house stands in the world (QA REACH 'Realm houses ... UNREACHABLE'); the page builds its hub when the ledger opens (see README) | see section 2 | hide | No world door |
| enterprise | The realm house page: 12 enterprises: estates, mining, brewing, herbs, digs, caravans, maps, post roads, festivals, abbeys, press, mercenaries (RealmEnterpriseModel) | Nothing: no house stands in the world (QA REACH 'Realm houses ... UNREACHABLE'); the page builds its hub when the ledger opens (see README) | see section 2 | hide | No world door |
| civic_martial | The realm house page: 12 martial, civic and frontier works (RealmCivicMartialModel) | Nothing: no house stands in the world (QA REACH 'Realm houses ... UNREACHABLE'); the page builds its hub when the ledger opens (see README) | see section 2 | hide | No world door |
| artisans | The realm house page: 12 fine crafts (RealmArtisansModel) | Nothing: no house stands in the world (QA REACH 'Realm houses ... UNREACHABLE'); the page builds its hub when the ledger opens (see README) | see section 2 | hide | No world door |
| agrarian | The realm house page: 9 estate and harvest works (RealmAgrarianModel) | Nothing: no house stands in the world (QA REACH 'Realm houses ... UNREACHABLE'); the page builds its hub when the ledger opens (see README) | see section 2 | hide | No world door |
| court_spectacle | The realm house page: 9 court luxuries, retreats and spectacles (RealmCourtSpectacleModel) | Nothing: no house stands in the world (QA REACH 'Realm houses ... UNREACHABLE'); the page builds its hub when the ledger opens (see README) | see section 2 | hide | No world door |

## 2. The 66 realm-house sims, by hub

Hubs: `world/<hub>/` (ids and scripts in each hub file), built by `ValleySession.ensure_*_hub` (`scenes/valley/valley_session.gd:1842-1972`), drawn by the six house pages (`ui/ledger/ledger_specs.gd:170-175`, `_hub` :555). None has a prop, a prompt or a REHOSTS entry in the world.

Tally: 12 join (into 10 CT kinds), 7 keep (a world copy exists), 47 hide.

### institutions

| id | what it is | what a player can do with it in the walked world today | shares with | verdict | reason |
|---|---|---|---|---|---|
| royal_mint | Strike coin, debase or recoin, change money (`RoyalMintSim`) | Nothing | CT money_changer, bank; W banking (counting house); one purse (OWNERS.md 'One purse') | join -> money_changer | Lead's join; coin exchange already lives in the CT changer and bank |
| craft_guild | Enrol as apprentice, guild tasks, lobby the charter (`CraftGuildSim`) | Nothing | CT guildhall; W craft stations; X skills (TradeSkills); MQ 'guilds' line | join -> guildhall | Lead's join; also the only source of the 'guild' standing in who_may.gd:51-53 |
| market_auction | Cartels, futures contracts, auction bids (`MarketAuctionSim`) | Nothing | CT market_hall; W/N one price board (surfaces.market) | join -> market_hall | Lead's join |
| plague_medicine | Town sanitation, quarantine, compound theriac (`PlagueMedicineSim`) | Nothing | CT hospital, apothecary; N needs and illness (n/valley_needs.gd, needs_outbreak.gd) | join -> hospital | Lead's join |
| intrigue | Plant agents, gather intelligence, counter-sweep (`IntrigueNetworkSim`) | Nothing | MQ 'crown' and 'guilds' lines; R plot desk at the map table (valley_activity_stations.gd:1450) | hide | No world door; plots already live at the map table |
| noble_dynasty | Succession law, marriages, coronations (`NobleDynastySim`) | Nothing | CT noble_house; W ruler (valley_lord_works.gd); N marriage (n/valley_family.gd); MQ 'crown' | hide | No world door; marriage is N's, rule is W's |
| royal_assize | Open a case, present evidence, jury (`RoyalAssizeSim`) | Nothing | X law: the assize trial (valley_law_life.gd:123); W lord's bench (valley_court.gd); CT courthouse | hide | A third court; X judges the player, W lets the lord judge (OWNERS.md 'Courts') |
| arcane_academy | Defend a thesis, cast a city ward, thermal rite (`ArcaneAcademySim`) | Nothing | CT academy; magic (m9)  | join -> academy | Lead's join; also gives the 'learned' standing through the university (who_may.gd:54-56) |
| cathedral | Charter a cathedral, quarry stone, advance masonry (`CathedralMegaprojectSim`) | Nothing | CT temple; MQ 'faith' line | hide | No world door |
| troupe | Charter a troupe, write a play, stage it (`TravellingTroupeSim`) | Nothing | CT theatre; N performing at the Flagon (n/valley_family.gd) | join -> theatre | Lead's join |
| rumour_contracts | Accept, investigate and claim rumour contracts (`RumourContractEngine`) | Nothing | The walked notice board is ValleyQuestBoard (valley_session.gd:836); the road encounters and the HUD keep their own RumourContractEngine copies (valley_road_encounters.gd:190, world_hud_orchestrator.gd:2131) | hide | The hub's copy has no world door; the other copies stay |
| university | Matriculate and study, disputation, anatomy demo (`UniversityScholasticSim`) | Nothing | CT academy, library | join -> academy | Lead's join; its degree gives the 'learned' standing (who_may.gd:54-56) |

### enterprise

| id | what it is | what a player can do with it in the walked world today | shares with | verdict | reason |
|---|---|---|---|---|---|
| manor_estate | Buy an estate deed, assign rooms, hire retainers (`ManorEstateSim`) | the deeds office on the assize waystone card (ValleyManor, valley_pillar_hub.gd:524-527; valley_manor.gd:35,145) | X property; N homestead; CT noble_house | keep | Its rules are met in the world through ValleyManor's own ManorEstateSim; the hub card is a second copy and leaves the ledger |
| mining_foundry | Prospect, shore a shaft, dig a shift (`MiningFoundrySim`) | the old quarry face (REHOSTS quarry_outcrop, valley_economy_binding.gd:33; valley_wilderness_sites.gd:12,268) | N quarry face (n/valley_land.gd); CT smith | keep | World copy at the quarry stays; the hub card leaves the ledger |
| culinary_brewing | Cook a dish, brew a cask, bottle a vintage (`CulinaryBrewingSim`) | Nothing | CT brewery, cookshop, tavern; W kitchen station; N eating | join -> brewery | Lead's join |
| herbalism | Forage, dry and record herbs (`HerbalismSim`) | the herb beds (REHOSTS herbalist_glade, valley_economy_binding.gd:40; valley_wilderness_sites.gd:9,261) | W wise-woman's bench (brewing); CT apothecary, alchemist | keep | World copy at the herb beds stays; the hub card leaves the ledger |
| excavation | Survey a dig, dig a layer, restore a find (`ExcavationSim`) | Nothing | MQ 'below' and 'past' lines; site dungeons (region only) | hide | No world door |
| caravan_routes | Escort a caravan, trade on the road, pay tolls (`CaravanRouteSim`) | the peddler's pack in the Flagon (inn_patron_tales_and_gear.gd:7-9,226,348; built by inn_evening.gd:503) | W road travel and caravans (ValleyCaravanParties); CT warehouse, market_hall | keep | World copy in the Flagon stays; the hub card leaves the ledger |
| cartography | Explore and chart, place pins, trade maps (`CartographySim`) | the map key in the valley opens the atlas drawn by CartographySim (living_valley.gd:1328 route_open_map_to_atlas; world_hud_orchestrator.gd:5197-5220) | W travel (waystone card); the hub Map page | keep | The HUD's own copy is the M map; the hub card leaves the ledger |
| post_roads | Build relays, send couriers, set bridge tolls (`PostRoadsSim`) | Nothing | W road travel (valley_road_travel.gd); CT stable, inn | hide | No world door; W owns the roads |
| festival_tourney | Enter a tourney, dice wager, commission a ballad (`FestivalTourneySim`) | Nothing through the hub card. World copies: the minstrel's stool (REHOSTS wandering_minstrel, valley_economy_binding.gd:43) and the Flagon skald (inn_patron_tales_and_gear.gd:10-11) | CT arena and the town's feast days | join -> arena | Lead's join; the minstrel and skald copies stay |
| monastic_abbey | Endow an abbey, enshrine relics, infirmary (`MonasticAbbeySim`) | Nothing | CT temple, hospital; MQ 'faith' | hide | No world door |
| library_press | Write a treatise, bind, print (`LibraryPressSim`) | Nothing | CT library | join -> library | Lead's join |
| mercenary_company | Charter a company, sign a contract, march (`MercenaryCompanySim`) | the road watch's checkpoint (REHOSTS road_patrol, valley_economy_binding.gd:42) charters and signs through its own MercenaryCompanySim (valley_road_encounters.gd:1138-1170) | W sellswords (valley_sellswords.gd) and war band; CT barracks; MQ 'war' | keep | World copy at the road watch stays; the hub card leaves the ledger |

### civic_martial

| id | what it is | what a player can do with it in the walked world today | shares with | verdict | reason |
|---|---|---|---|---|---|
| archery_militia | Season yew, make bows, Sunday butts (`ArcheryMilitiaSim`) | the archery butts in the hamlet (hamlet_living_events.gd:10-14,115,256; mounted by hamlet_demo.gd:675) | CT bowyer, barracks; W muster | keep | World copy in the hamlet stays; the hub card leaves the ledger |
| chivalric_order | Enrol and drill, vigil and dubbing, vows (`ChivalricOrderSim`) | Nothing | W war band; CT noble_house | hide | No world door |
| siege_fortification | Fortify walls, sap and countermine (`SiegeFortificationSim`) | Nothing | W walked sieges (valley_siege.gd:403); CT gatehouse | hide | No world door; W owns sieges |
| grand_tournament | Roll of arms, joust, pas d'armes (`GrandTournamentSim`) | Nothing | CT arena | join -> arena | Lead's join |
| cadastral_domesday | Survey parcels, beat the bounds, collect geld (`CadastralDomesdaySim`) | Nothing | X property deeds; W ruler's levies; CT town_hall | hide | No world door |
| underworld_heist | Case a vault, do the heist, pay tribute (`UnderworldHeistSim`) | Nothing | X law: the fence and parcel jobs (valley_law_life.gd:123); CT pawnbroker, gaming_house; MQ 'guilds' | hide | No world door; X owns crime |
| canal_locks | Work a lock, send barges, break ice (`CanalLocksSim`) | Nothing | N water (n/valley_water.gd); CT wharf | hide | No canal in the valley |
| caravanserai | Silk bazaar, rest at the qanat, hawala notes (`CaravanseraiSim`) | Nothing | W banking letters of credit; CT inn, money_changer | hide | No world door |
| wilderness_expedition | Charter an expedition, pack, advance (`WildernessExpeditionSim`) | Nothing | Y wild places (valley_places.gd); W road travel | hide | No world door |
| signal_relay | Beacons, pigeons, semaphore (`SignalRelaySim`) | Nothing | CT guard_tower | hide | No world door |
| stone_bridge | Cofferdams, keystones, ice starlings (`StoneBridgeSim`) | Nothing | W road travel and tolls | hide | No world door |
| shipwreck_salvage | Chart wrecks, diving bell, pearl reefs (`ShipwreckSalvageSim`) | Nothing | CT wharf, shipyard | hide | No coast in the valley |

### artisans

| id | what it is | what a player can do with it in the walked world today | shares with | verdict | reason |
|---|---|---|---|---|---|
| royal_armoury | Forge plate, quench, proof-test (`RoyalArmourySim`) | Nothing | W forge station (valley_craft_stations.gd); CT armourer, smith | hide | No world door; W owns smithing |
| goldsmith_lapidary | Cut gems, enamel, assay (`GoldsmithLapidarySim`) | Nothing | W craft; CT money_changer (weighing) | hide | No world door |
| ceramics_majolica | Throw pots, glaze, fire a kiln (`CeramicsMajolicaSim`) | Nothing | W craft; CT general_shop | hide | No world door |
| chandlers_perfumery | Bleach wax, boil soap, distil perfume (`ChandlersPerfumerySim`) | Nothing | W bench; CT apothecary, general_shop | hide | No world door |
| buon_fresco | Slake lime, grind pigment, paint a fresco (`BuonFrescoSim`) | Nothing | CT temple | hide | No world door |
| horology_bell | Clocks, bells, navigation instruments (`HorologyBellSim`) | Nothing | CT temple and the town's bells (town rhythm) | hide | No world door |
| luthier_organ | Tonewood, string instruments, pipe organs (`LuthierOrganSim`) | Nothing | CT theatre; N performing | hide | No world door |
| optics_lens | Lens blanks, instruments, lighthouses (`OpticsLensSim`) | Nothing | none | hide | No world door |
| papermill_vellum | Rag paper, vellum, ink (`PapermillVellumSim`) | Nothing | CT library | hide | No world door |
| sculptor_foundry | Quarry marble, carve, cast bronze (`SculptorFoundrySim`) | Nothing | none | hide | No world door |
| tannery_saddlery | Bark pits, cuir bouilli, saddles and boots (`TannerySaddlerySim`) | Nothing | N horse gear (n/valley_saddle.gd); CT stable, tailor | hide | No world door |
| wheelwright_carriage | Wheels, tyres, carriages (`WheelwrightCarriageSim`) | Nothing | CT stable | hide | No world door |

### agrarian

| id | what it is | what a player can do with it in the walked world today | shares with | verdict | reason |
|---|---|---|---|---|---|
| forestry_glassworks | Charter woods, fell timber, blow glass (`ForestryGlassworksSim`) | Nothing | MQ 'wild' line (timber); N livelihoods (no timber yet) | hide | No world door |
| hydropower_mills | Build, run and keep mills (`HydropowerMillsSim`) | Nothing | N mill race (n/valley_land.gd); CT bakery | hide | No world door; N owns the mill race |
| polder_dyke | Sea dykes, wind pumps, tulips (`PolderDykeSim`) | Nothing | none | hide | No coast |
| saltworks_fishery | Salt pans, smoke fish, pay the salt tax (`SaltworksFisherySim`) | Nothing | N fishing and the creel (n/valley_land.gd); CT wharf | hide | No world door |
| viticulture | Grape harvest, barriques, cellar (`ViticultureSim`) | Nothing | CT tavern, brewery | hide | No world door |
| distillery_aquavitae | Malt, still, cask (`DistilleryAquavitaeSim`) | Nothing | CT brewery, tavern | hide | No world door |
| royal_apiary | Tend skeps, overwinter, brew mead (`RoyalApiarySim`) | Nothing | N animals (pen) | hide | No world door |
| botanical_orangery | Graft citrus, heat the glasshouse, winter fruit (`BotanicalOrangerySim`) | Nothing | none | hide | No world door |
| royal_icehouse | Saw ice, store it, cold chain (`RoyalIcehouseSim`) | Nothing | CT cookshop, warehouse | hide | No world door |

### court_spectacle

| id | what it is | what a player can do with it in the walked world today | shares with | verdict | reason |
|---|---|---|---|---|---|
| royal_banquet | Buy spices, roast, host a peace feast (`RoyalBanquetSim`) | Nothing | N food and needs; CT noble_house, tavern | hide | No world door |
| textile_sumptuary | Dyes, vats, tapestries (`TextileSumptuarySim`) | Nothing | CT tailor | hide | No world door |
| stables_falconry | Breed, train and race animals (`StablesFalconrySim`) | Nothing | N horses (valley_mounts.gd, n/valley_saddle.gd); CT stable | hide | No world door; horses are N's |
| amber_coral | Dredge amber, harvest coral, clarify (`AmberCoralSim`) | Nothing | none | hide | No coast |
| alpine_hospice | Mule trains, rescues, hospice hearth (`AlpineHospiceSim`) | Nothing | CT inn, hospital | hide | No mountain pass |
| thermal_bathhouse | Stoke the pool, steam, bottle salts (`ThermalBathhouseSim`) | Nothing | CT bathhouse; N needs (washing) | join -> bathhouse | Lead's join |
| fauna_ecology | Track herds, hunt, cull predators (`FaunaEcologySim`) | Nothing | Y wild places and hunting grounds; N hunting cards. Its species table is the codex Wildlife chapter (world_codex_model.gd:599-706), which stays | hide | The hub card has no world door |
| royal_menagerie | Charter a park, buy beasts, tend them (`RoyalMenagerieSim`) | Nothing | none | hide | No world door |
| pageant_fireworks | Floats, powder, fireworks (`PageantFireworksSim`) | Nothing | CT feast days | hide | No world door |

## 3. The pillar sims (48 of Wave 5, 7 of Wave 6)

Defined in `ui/world_hud_orchestrator.gd:6106-6159` (`_WAVE5_PILLAR_DEFS`) and `:6321-6346` (`_WAVE6_PILLAR_DEFS` and horsemanship). `ensure_pillar_sim` (:6349-6387) builds a copy for the dev console only (registered :6626-6636 and :6484-6506). 47 of the 48 Wave 5 scripts are the same scripts as a house sim (column 'house'). The waystones are a second way in: in the default game the five standing stones are read by E through REHOSTS (`scenes/valley/valley_economy_binding.gd:46-50` -> `living_valley.gd:2684` -> `valley_pillar_hub.gd:368`), and reading a stone builds the console copies of its **first two** pillars and puts their titles in a toast (`valley_pillar_hub.gd:388-404`, `living_valley.gd:2695`). That is all the player gets: a title in a toast and three codex pages. QA's "ValleyPillarHub is built only when show_legacy_kiosk_props" is not quite right: the hub node is always built (`living_valley.gd:576-580`); only its kiosk meshes are off.

Tally: Wave 5: 6 join, 1 keep, 41 hide. Wave 6: 7 keep (each has its own world copy at a station; the console copy is dev-only and goes).

| id | what it is | what a player can do with it in the walked world today | shares with | verdict | reason |
|---|---|---|---|---|---|
| horology | Horology & Bellfounding (`HorologyBellSim`) | Only its title in the toast when its waystone is read (valley_pillar_hub.gd:388-404) | house `horology_bell`; CT temple and the town's bells (town rhythm) | hide | No world door |
| armoury | Royal Armoury & Plate (`RoyalArmourySim`) | Only its title in the toast when its waystone is read (valley_pillar_hub.gd:388-404) | house `royal_armoury`; W forge station (valley_craft_stations.gd); CT armourer, smith | hide | No world door |
| ceramics | Ceramics & Majolica (`CeramicsMajolicaSim`) | Nothing (dev console only) | house `ceramics_majolica`; W craft; CT general_shop | hide | No world door |
| papermill | Papermills & Vellum (`PapermillVellumSim`) | Nothing (dev console only) | house `papermill_vellum`; CT library | hide | No world door |
| luthiers | Luthiers & Pipe Organs (`LuthierOrganSim`) | Nothing (dev console only) | house `luthier_organ`; CT theatre; N performing | hide | No world door |
| optics | Optics & Lighthouses (`OpticsLensSim`) | Nothing (dev console only) | house `optics_lens`; none | hide | No world door |
| tannery | Tannery & Saddlery (`TannerySaddlerySim`) | Nothing (dev console only) | house `tannery_saddlery`; N horse gear (n/valley_saddle.gd); CT stable, tailor | hide | No world door |
| wheelwright | Wheelwrights & Coaches (`WheelwrightCarriageSim`) | Nothing (dev console only) | house `wheelwright_carriage`; CT stable | hide | No world door |
| chandlers | Wax Chandlers & Perfumery (`ChandlersPerfumerySim`) | Nothing (dev console only) | house `chandlers_perfumery`; W bench; CT apothecary, general_shop | hide | No world door |
| goldsmiths | Goldsmiths & Lapidary (`GoldsmithLapidarySim`) | Nothing (dev console only) | house `goldsmith_lapidary`; W craft; CT money_changer (weighing) | hide | No world door |
| sculptors | Marble Sculptors & Bronze (`SculptorFoundrySim`) | Nothing (dev console only) | house `sculptor_foundry`; none | hide | No world door |
| fresco | Buon Fresco & Illumination (`BuonFrescoSim`) | Nothing (dev console only) | house `buon_fresco`; CT temple | hide | No world door |
| glassworks | Forestry & Crown Glassworks (`ForestryGlassworksSim`) | Nothing (dev console only) | house `forestry_glassworks`; MQ 'wild' line (timber); N livelihoods (no timber yet) | hide | No world door |
| textiles | Textiles & Sericulture (`TextileSumptuarySim`) | Nothing (dev console only) | house `textile_sumptuary`; CT tailor | hide | No world door |
| monasteries | Monastic Abbeys & Cloisters (`MonasticAbbeySim`) | Nothing (dev console only) | house `monastic_abbey`; CT temple, hospital; MQ 'faith' | hide | No world door |
| medicine | Plague Medicine & Physick (`PlagueMedicineSim`) | Only its title in the toast when its waystone is read (valley_pillar_hub.gd:388-404) | house `plague_medicine`; CT hospital, apothecary; N needs and illness (n/valley_needs.gd, needs_outbreak.gd) | join -> hospital | Same sim as a joined house |
| mills | Hydropower Mills & Weirs (`HydropowerMillsSim`) | Nothing (dev console only) | house `hydropower_mills`; N mill race (n/valley_land.gd); CT bakery | hide | No world door |
| mint | Royal Mint & Coinage (`RoyalMintSim`) | Only its title in the toast when its waystone is read (valley_pillar_hub.gd:388-404) | house `royal_mint`; CT money_changer, bank; W banking (counting house); one purse (OWNERS.md 'One purse') | join -> money_changer | Same sim as a joined house |
| saltworks | Saltworks & Coastal Fisheries (`SaltworksFisherySim`) | Nothing (dev console only) | house `saltworks_fishery`; N fishing and the creel (n/valley_land.gd); CT wharf | hide | No world door |
| universities | Scholastic Universities (`UniversityScholasticSim`) | Only its title in the toast when its waystone is read (valley_pillar_hub.gd:388-404) | house `university`; CT academy, library | join -> academy | Same sim as a joined house |
| cathedrals | Cathedral Megaprojects (`CathedralMegaprojectSim`) | Only its title in the toast when its waystone is read (valley_pillar_hub.gd:388-404) | house `cathedral`; CT temple; MQ 'faith' line | hide | No world door |
| judiciary | Royal Assize Judiciary (`RoyalAssizeSim`) | Only its title in the toast when its waystone is read (valley_pillar_hub.gd:388-404) | house `royal_assize`; X law: the assize trial (valley_law_life.gd:123); W lord's bench (valley_court.gd); CT courthouse | hide | No world door |
| viticulture | Viticulture & Estates (`ViticultureSim`) | Nothing (dev console only) | house `viticulture`; CT tavern, brewery | hide | No world door |
| archery | Shire Archery Militia (`ArcheryMilitiaSim`) | The hamlet archery butts (scenes/hamlet/hamlet_living_events.gd:10-14,115,256), its own copy | house `archery_militia`; CT bowyer, barracks; W muster | keep | Met in the hamlet |
| chivalric | Chivalric Orders (`ChivalricOrderSim`) | Nothing (dev console only) | house `chivalric_order`; W war band; CT noble_house | hide | No world door |
| tournaments | Grand Tournaments & Jousts (`GrandTournamentSim`) | Nothing (dev console only) | house `grand_tournament`; CT arena | join -> arena | Same sim as a joined house |
| cadastral | Cadastral Domesday Rolls (`CadastralDomesdaySim`) | Nothing (dev console only) | house `cadastral_domesday`; X property deeds; W ruler's levies; CT town_hall | hide | No world door |
| siege | Siege Fortifications (`SiegeFortificationSim`) | Nothing (dev console only) | house `siege_fortification`; W walked sieges (valley_siege.gd:403); CT gatehouse | hide | No world door |
| banquets | Royal Banquets & Courts (`RoyalBanquetSim`) | Nothing (dev console only) | house `royal_banquet`; N food and needs; CT noble_house, tavern | hide | No world door |
| apiaries | Royal Apiaries & Mead (`RoyalApiarySim`) | Nothing (dev console only) | house `royal_apiary`; N animals (pen) | hide | No world door |
| icehouses | Royal Icehouses & Cellars (`RoyalIcehouseSim`) | Nothing (dev console only) | house `royal_icehouse`; CT cookshop, warehouse | hide | No world door |
| distilleries | Highland Distilleries (`DistilleryAquavitaeSim`) | Nothing (dev console only) | house `distillery_aquavitae`; CT brewery, tavern | hide | No world door |
| orangeries | Botanical Orangeries (`BotanicalOrangerySim`) | Nothing (dev console only) | house `botanical_orangery`; none | hide | No world door |
| polders | Coastal Polders & Dykes (`PolderDykeSim`) | Nothing (dev console only) | house `polder_dyke`; none | hide | No world door |
| bathhouses | Thermal Bathhouses (`ThermalBathhouseSim`) | Only its title in the toast when its waystone is read (valley_pillar_hub.gd:388-404) | house `thermal_bathhouse`; CT bathhouse; N needs (washing) | join -> bathhouse | Same sim as a joined house |
| amber | Baltic Amber & Red Coral (`AmberCoralSim`) | Nothing (dev console only) | house `amber_coral`; none | hide | No world door |
| shipyards | Shipyards & Armadas (`ShipyardArmadaSim`) | Only its title in the toast when its waystone is read (valley_pillar_hub.gd:388-404) | war_sea page (ShipyardArmadaSim); CT shipyard | hide | No world door |
| salvage | Shipwreck Salvage & Bells (`ShipwreckSalvageSim`) | Nothing (dev console only) | house `shipwreck_salvage`; CT wharf, shipyard | hide | No world door |
| troupes | Travelling Troupes & Players (`TravellingTroupeSim`) | Nothing (dev console only) | house `troupe`; CT theatre; N performing at the Flagon (n/valley_family.gd) | join -> theatre | Same sim as a joined house |
| postroads | Royal Post-Roads & Relays (`PostRoadsSim`) | Only its title in the toast when its waystone is read (valley_pillar_hub.gd:388-404) | house `post_roads`; W road travel (valley_road_travel.gd); CT stable, inn | hide | No world door |
| expeditions | Wilderness Expeditions (`WildernessExpeditionSim`) | Nothing (dev console only) | house `wilderness_expedition`; Y wild places (valley_places.gd); W road travel | hide | No world door |
| menageries | Royal Menageries (`RoyalMenagerieSim`) | Nothing (dev console only) | house `royal_menagerie`; none | hide | No world door |
| beacons | Signal Beacons & Semaphores (`SignalRelaySim`) | Nothing (dev console only) | house `signal_relay`; CT guard_tower | hide | No world door |
| caravanserais | Caravanserais & Waystations (`CaravanseraiSim`) | Nothing (dev console only) | house `caravanserai`; W banking letters of credit; CT inn, money_changer | hide | No world door |
| canals | Pound-Lock Canals & Barges (`CanalLocksSim`) | Nothing (dev console only) | house `canal_locks`; N water (n/valley_water.gd); CT wharf | hide | No world door |
| pageants | Royal Pageants & Pyrotechnics (`PageantFireworksSim`) | Nothing (dev console only) | house `pageant_fireworks`; CT feast days | hide | No world door |
| bridges | Stone Bridges & Tolls (`StoneBridgeSim`) | Nothing (dev console only) | house `stone_bridge`; W road travel and tolls | hide | No world door |
| hospices | Alpine Hospices & Mountain Passes (`AlpineHospiceSim`) | Nothing (dev console only) | house `alpine_hospice`; CT inn, hospital | hide | No world door |
| combat_feel | Telegraphed blows and duel feel (`CombatFeelDirector`) | the drill ring's tilting pell (REHOSTS sparring_ring, valley_economy_binding.gd:36; valley_activity_stations.gd:8,254) (its own copy) | combat; W muster | keep | Met at a station; the console copy is dev-only |
| wildlife_ecology | Wildlife and spoor (`WildlifeEcologySim`) | the spoor post and hunter's blind (REHOSTS hunters_trailhead and wildlife_tracking_blind, valley_economy_binding.gd:39,41; valley_activity_stations.gd:13; valley_wilderness_sites.gd:11,193) (its own copy) | Y wild places; N hunting | keep | Met at a station; the console copy is dev-only |
| campcraft | Camp, hearth cooking, night watches (`CampcraftHearthSim`) | the travellers' campfire (REHOSTS travellers_hearth, valley_economy_binding.gd:31; valley_activity_stations.gd:9,255) (its own copy) | X companions' 'Make camp' (valley_companion_life.gd:744); the ledger camp page | keep | Met at a station; the console copy is dev-only |
| companion_retinue | Sworn retinue and formations (`CompanionRetinueSim`) | the retinue's map table (REHOSTS war_council_table, valley_economy_binding.gd:38; valley_activity_stations.gd:12) (its own copy) | W war band; X companions | keep | Met at a station; the console copy is dev-only |
| stealth_heists | Locks, traps, heist stealth (`LockpickTrapStealthSim`) | the guild's practice strongbox (REHOSTS guild_strongbox, valley_economy_binding.gd:37; valley_activity_stations.gd:10) (its own copy) | X law; the ledger heist page | keep | Met at a station; the console copy is dev-only |
| dungeon_puzzles | Dungeon mechanisms and vaults (`DungeonPuzzleEngine`) | the Sunken Vault's reliquary (dungeon_reliquary_bridge.gd:164; vault_fight.gd:133) (its own copy) | DB/S dungeons | keep | Met at a station; the console copy is dev-only |
| horsemanship | Riding and stables (`HorsemanshipStablesSim`) | the forge's farrier anvil (REHOSTS royal_stables, valley_economy_binding.gd:30; valley_activity_stations.gd:11) (its own copy) | N horses (valley_mounts.gd); the ledger depth page | keep | Met at a station; the console copy is dev-only |

## 4. The ledger that is left

Nine pages in five chapters, each about something the player has met. Beyond the audit's two (camp, character) the
lead also took **codex** off the ledger: it is the same World Codex the pause menu and the title open, and its chapters
VII-X still quote the old houses' tables (for the codex's owner; see "Not done" below).

| chapter | page | what the player has met |
|---|---|---|
| Journey | journal | the notice board, quests, story lines |
| Journey | atlas | the wayfarers' waystone and its roads |
| Livelihood | market | the stalls |
| Livelihood | needs | hunger, sleep, illness (when Needs: Full is on) |
| Pursuits | workshop | the forge, the kitchen, the bench |
| Arms | war_band | the muster at the training yard |
| Arms | companions | the companions met in town |
| Law and court | law | the watch, the lock-up, the assize |
| Law and court | civic | houses bought at their doors, factions, decrees |

Before the journey: new_journey, theme_choice, mods stay as they are.

## 5. How it was carried out

- **One list in data:** `data/ui/out_of_play.json`, read by `OutOfPlay` (`game/ui/out_of_play.gd`): 18 pages, 59 realm
  houses (12 of them `joined_into` a business), 47 Wave 5 pillars (6 joined), 6 New Journey rules. A house or pillar with
  its own copy in the world (section 2 and 3 "keep") is not on the list.
- **Ledger:** `LedgerSpecs.page_ids()` / `pages_of_chapter()` leave out listed pages; the index, "show every page" and
  opening a page by name all go through them (`all_page_ids()` keeps every page for the hidden pages' own tests). With the
  house pages gone, opening the ledger no longer builds the six realm-house hubs or joins the player to them.
- **Prompts:** the waystones no longer build or announce a listed pillar (`valley_pillar_hub.gd`); a stone whose pillars
  are all listed says its motto.
- **New Journey:** `M6SchemaConfig.is_offered` refuses a listed rule (253 offered, was 259); `tools/config_reach` counts
  the same way. A listed rule keeps its value and still travels with a journey.
- **Saves:** unchanged. A save holding a hub's state still loads; with the hub never built its state is carried through
  the next save untouched (`valley_extended_save.gd`, the staged branches).
- **Tests:** the six hub suites, `test_m12_hub_world_ripples_e2e` and `test_election_campaign_sim` moved from the core
  list to the full profile; none deleted.
- **Words on the pages left:** the workshop's pot and billet say how hot in words, not degrees; the realm's collectors
  and tolls say "copper", not "cp" or "coin".
- **Proof:** `game/tests/ledger/test_ledger_as_player.gd` (core): New Journey by its buttons, the ledger's own key,
  chapters by `menu_tab_next`, plaques by `ui_*` keys and `ui_accept`, every verb on every card pressed once; nine pages,
  nothing dead, nothing shouting; planted faults (an empty list, shouting, a raw id, a second money word) caught.

## 6. Not done, and for whom

- The **codex** (pause menu, title) still has chapters VII-X quoting the old houses' and pillars' tables, and the
  waystones still mark three of a chapter's entries as discovered (`test_waystone_stones` expects it): the codex's owner.
- The **joined businesses** are all region-only kinds (`docs/cloud/ct/REACH.md`): with the region off a default journey
  meets Belorgard's seven, not these. They are proved in the country's own city (Quenarbrook, seed 5, `REALM_REGION=1`).
- The **guild** and **learned** standings now come from a person's role only, since the institutions hub is no longer
  built by opening the ledger (`who_may.gd`).
- **Homestead**: hiding the page removes the only panel view of N's family records; N's family is met at its own cards.
