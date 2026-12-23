# Reach audit: the story systems a main-quest engine can stand on (cloud MQ, 2026-12-22)

How this was checked: the code was read statically on `origin/claude/cloud-mq-frame` (`18c8aa72`), following real
input from the title screen. Nothing was run. Coordinates are valley metres (x, z); "want" means the builder searches
for clear ground near that point, so the standing spot can move (read it at runtime from the owner named).

Key: **W** reached in the world by walking up and pressing a prompt; **P** a panel or menu only; **H** headless or test
only; **D** a debug key only; **-** missing.

## The path in

- **Title -> New Journey:** `MainMenu.launch_new_world()` (`game/scenes/menu/main_menu.gd:949`) picks the background
  (`CreatorJourney.pick_background`, :971), joins the Chronicle (`spawn_picker.join_world`, :981) and emits
  `start_world` with `background`, `creator`, `experience` (:1003-1007). `launcher.gd:667 _on_menu_start_world` ->
  `:1136 start_world_from_config` -> `scenes/valley/living_valley.tscn`.
- **Boot:** `ValleySession.boot(opts)` (`valley_session.gd:741`) keeps the journey in `session.journey` (:76, saved
  in TRVL). Tests drive the same path: `game/tests/life/life_journey.gd:18 begin(tree, tag, preset, seed, family)`
  -> `test_flagon_door.gd:94 wizard_journey` (picks the background whose `archetype == family`, e.g. `market_craft`).
- **Input:** `interact` (E / pad X) -> `LivingValley.action_context_interact()` (`living_valley.gd:3028`). Candidates:
  `interact_candidates()` (:2786), prompt `interact_prompt()` (:2889), use `use_interact_target()` (:2947), pick rule
  `InteractPick`. With nothing picked, `legacy_key_action()` (:3070) still offers rest at the Flagon, a forge shift and
  the barrow stair.
- **Extension points (no edit of those three functions):**
  - `ValleyLife` providers (`valley_life.gd:37 register_all`, one line each): `interact_candidates(lv, pos, fwd)`
    -> `[{id, pos, reach, fixed, ...}]`, `interact_prompt(lv, t)`, `use_interact_target(lv, t)`, optional
    `on_valley_tick(lv, dt)`. Registered today: companions, factions, law, places, property, roadlife, rumours, skills,
    villains, wayside, wild.
  - Talk topics: one-line hooks in `valley_talk.gd:208` (`talk_decorate`) and `:329-330` (`talk_choice`), as rumours
    and lane N's family do. Quest givers by key: `GIVER_KEYS = rowan_ash, torwald_reed, ser_aldric` (:16).
  - Systems that read the key themselves (muster, siege lines, sellswords, muster field, lane N, mounts) must ask
    `ValleyKeyGate.yields(host, my_distance_m)` first (`valley_key_gate.gd`).
- **Model for an authored line:** `OrientationLine` "The Road In" (`game/quests/orientation/orientation_line.gd`,
  scene glue `valley_orientation.gd`): eight steps fed by real events (`record`, `set_fact`), written to the quest
  log (`quest_kind = "orientation"`), map pins, a GameSession subsystem (chunk PLYR, per slot). It already reads
  `journey.experience.road`, `journey.background`, `journey.opening.hook` (`valley_orientation.gd:170, 257-271`).

## 1. Story-ish systems, by reach

| System | Reach | Where / how |
| --- | --- | --- |
| Notice board: Chronicle Situations as quests | W | E at the board (6.5, -22.5): "[E] Read the notice board" -> `ValleyDeedsPresenter.open_board` (`valley_deeds_presenter.gd:226`), 5 rows, "Take on" -> `ValleyQuestBoard.accept` (`valley_quest_board.gd:208`) -> `accept_quest_via_bus` (`valley_session.gd:2226`). Resolved by the Chronicle's predicate in `QuestDirector.sync` (`quest_director.gd:422`); a close posts a proclamation and a map pin (`valley_quest_board.gd:111 _proclaim`) |
| Board: M5 beat quests (`SituationDensityDirector`, 40 templates) | W accept / - resolve | accepted on the same card; `resolve_quest_branch` and `advance_quest_beat` (`density_director.gd:555, 578`) have no live caller; they end only by moot/fail on the clock (:820-824) |
| Board and talk: errands (`data/quests/errands.json`) | W | ten of them (`ErrandShelf`, `ValleyErrandLife`; docs/QUESTS.md "Errands"): one or two on offer at a time, by the board or in the giver's own talk; plain pack rows are handed in at the board as before |
| Quest from talk | W | a giver (`GIVER_KEYS`) adds "I'll take it on" -> `ValleyQuestBoard.accept_from_hook` (`valley_quest_board.gd:252`) |
| Dynamic quests (predicates, slot filling from real people, approach credit) | H | `game/quests/dynamic/*`; "not wired in" (`docs/DYNAMIC_QUESTS.md`); no caller outside tests |
| `story_templates.json` / `dark_templates.json` | H | loaded by `QuestData`/`M5QuestCatalog`; slots filled from hard-coded name lists, not Chronicle people |
| Orientation line "The Road In" | W | offered on arrival; steps Flagon -> rest -> errand -> Ser Aldric's yard -> crag outlaws -> stable -> barrow arch |
| Journal | P | J (`open_journal`, `player_screens_host.gd:83`): tabs Active / Settled / Rumours & Notices / Chronicle (`journal_screen.gd:33-37`) from `PlayerQuestLog` entries, `get_rumors`, `NoticeFeed` journal and board. Ledger `\` "journal" page (`ledger_specs.gd:238`) adds `ValleySurfaces` journal entries (`journal_chronicle_model.gd:350`) |
| Plots against the ruler (R) | W (sworn, standing >= 2) | E at the war-council map table (want (-33.5, -24), `valley_grounded_props.gd:40`), REHOST `war_council_table` (`valley_economy_binding.gd:38`), third page "Plots against the ruler" (`valley_activity_stations.gd:49`) -> `session.plot_desk().issue(slot, opt)` (`valley_session.gd:2186`) -> `Chronicle.submit_plot`. Y's villains reuse it (`valley_villains.gd:514-537`) |
| Court / assize | W | X: the assize by the assize waystone (plead, sentence, lock-up: `valley_law_life.gd:51-90`); W: the lord's bench `court_bench` want (16, -12) and stocks (-10, 10) (`valley_lord_places.gd:18-21`, `valley_court.gd`), for a slot with a station in the realm |
| Lord's decrees (tax, levy, walls) | W (as ruler by take-over) | map table; tax notice want (-16, -33), wall works want (-42, -48) (`valley_lord_places.gd:13-16`) |
| War band: hire, orders, morale, wages | W | muster post at the training yard: yard centre + `MUSTER_OFFSET` (1.5, 0, 7.6) = (35.5, 23.6) (`valley_war_band.gd:35, 1226`); own `_unhandled_input` |
| March with the levy / instanced battle | W (when the realm's host is in the field) | muster card or the muster-field banner: a ring 48-72 m from the notice board, picked at runtime (`valley_muster_field.gd:82 field_pos`, `data/combat/warband.json:178`) -> `ValleyBattle.march_with` -> `Chronicle.submit_battle` |
| Siege of the walked town | W (only if besieged; rare for the start town; reached by travel) | camp 70 m / lines 44 m from the notice board along the besieger's bearing (`valley_siege.gd:351-361`, `walked_siege.json:14-15`); defend / attack / sneak / bargain; cannot lift the Chronicle's siege |
| Sellswords | W | captain at training yard + (-9, 0, 7.5) = (25, 23.5) (`valley_sellswords.gd:72`, `sellswords.json:13`) |
| Heralds of war, peace, succession, crisis, sieges in reach | W (board + notice) | `RealmWatch` day job (`realm_watch.gd:146, 266-331`): proclamation on the board and `push_notice`; levy roll names residents who march and some who die |
| Villains (Y): tyrant, usurper, bandit chief, robber baron, cult leader | W | wanted post (9.5, -22.5); lookout (-66, 156); quarry hollow (12, -148); patrol (46, -5); contact (-30, 3.5) (`valley_villains.gd:25-29`); slaying a villain kills the Chronicle person (DS_KILL_BANDIT_CAPTAIN, :647) |
| Encounters on roads and in the wild (Y) | W | `WildEncounters` provider; moving, not anchors |
| Wild places, nests, hunting grounds (Y) | W | `ValleyPlaces`, positions planned per seed (`valley_places.gd:120 ensure_plan`, `pos_of(lv, id)`), offered within 9 m (`NEAR_M`) |
| Rumours (U) | W | "Rumours?" in talk, signposts at junctions and the town waypost (23.5, -7.75) (`realm_travel_waypost_3d.gd:64`); `ValleyRumours.tell` only knows Y places, nests, villains and seen events (`valley_rumours.gd:159-215`) |
| Factions, council, members' door (X) | W | the realm's hall = door of `cottage_ne` (`faction_hall.json:5`), about (10.5, -28.3) |
| Companions (X) | W | six waiting: Bram yard + (-6, -5) = (28, 11); Maren board + (3.5, 3.5) = (10, -19); Vespera (2.5, -19.5); Torin granary + (6, 3) = (30.25, -16.75); Alden and Hilda 6 m either side of the Flagon door (`data/progression/companion_life.json:5-20`, `valley_companion_life.gd:155`) |
| Law: lock-up, assize, fence (X) | W | lock-up 3.6 m behind the road-watch checkpoint (want (56, -10)); assize 3.5 m west of the assize waystone; fence 7.5 m behind the Flagon, about (-28, -29), at night (`valley_law_life.gd:51-90`) |
| Homes (X) | W | Eastgate Cottage = `cottage_e` (32.75, -11.75); Orchard End = `cottage_back_se` (37, 32) (`valley_homes.json:6-7`) |
| Manor estate | W (card only) | assize waystone card -> `ValleyManor`; no building, raids are rolls (`valley_manor.gd:1-12`) |
| Dungeon: the Hollowbone Barrow | W | E within 6 m of `anchors.dungeon_portal` (13.5, 17.5) by the waygate, the legacy fallback (`living_valley.gd:3070-3083`, `valley_world.gd:553`) -> `action_toggle_dungeon` (:2286). Occupants `DungeonBestiary`, loot by hoard |
| The deepest place | - (as story) | the barrow has a hero room and a key chamber (`valley_world.gd:1780 dungeon_hero_world`, `mission_graph.gd`); nothing records reaching or clearing it; no Chronicle deed, no journal line |
| Sunken barrow arch (-14, 136) | - (no prompt) | a prop (`valley_site_plan.gd:162`); only the orientation step reads it (within 12 m, `valley_orientation.gd:26, 557`) |
| Region dungeon mouths | W (region on only) | `SettlementEntrances` (`living_valley.gd:2829`); `REALM_REGION=1` |
| Temple / shrine / priests | W (shrine card) / - (temple) | no temple or chapel building in the walked valley. Wayside shrine (88, -16): REHOST site `standing_stone_shrine` (`valley_economy_binding.gd:32`); abbey waystone want (-92, 18) (`valley_waystone_stones.gd:34`). Priests Sister Odile Vane and Matron Edyth Barrow are talkable residents (`data/ai/belorgard_residents.json:555, 996`); Odile prays at the shrine at 06:00 and 18:00 |
| Faith in the Chronicle | H | `EK_RITE` 68, `EK_BURIAL` 69, `EK_WITCH_TRIAL` 82, `DK_DESECRATE` 15 / `DK_CONSECRATE` 16 exist; `religion_myths.gd` (post_m14) reads events; nothing in the valley offers a rite |
| Guilds / crime syndicate | W (fence) / H | X's fence and parcel job; `UnderworldHeistSim` dev console only; guild strongbox station want (29.5, -24) |

## 2. The chosen life (background and creator)

- **Stored:** `session.journey["background"]` = `{id, title, archetype, character_name, settlement_id,
  settlement_name, culture, summary, history_hook, starting_coin, starting_gear, skills, social_ties, adopt_person,
  signature}` (`valley_session.gd:902, 974-983`); `journey["opening"]` = `{preset, kind, partner_id, partner_name,
  partner_role, source, hook, background_id, background_title, character_name}` (`journey_start.gd:93-146`, from
  `:904`); `journey["creator"]` (stages `raised, youth, became, drive`, `creator_rules.gd:18`) (:909);
  `journey["experience"] = {id, road}` (:912). Saved with the journey.
- **Family -> OPENING preset:** `history_forged` pilgrim, `market_craft` sellsword, `culture_kin` hedge_witch,
  `local_calling` smuggler, `adopt_notable` nobody (`journey_start.gd:34-40`). Tie kinds: kin, debt_owed, debt_due,
  rival, mentor, heirloom, liege, counsel (:42-50). `partner_id` is a Chronicle person resident in the start town.
- **Read later by:** `ValleyOpening` (the tie line first in a talk with the partner, `valley_opening.gd:78-90`);
  `ValleyOrientation` offer card (name, `opening.hook`, take-over duty); `JourneyPurse.apply_background_start` (coin
  and kit once); `PlayerWords` (hero name); `CreatorRules.apply_to_session` (skills, coin, spells).
- **Read by nobody:** `history_hook` (shown only in the wizard, `spawn_picker.gd:1097`), `summary`, `social_ties`
  beyond the first name, `creator` stages after boot, `culture`. The tie never escalates or resolves: no quest, no
  follow-up, nothing when the partner dies. "Your own past" has its data and no engine.

## 3. Anchors in the walked valley

Interact owner = something that already answers E within reach there. Keep a new candidate about 3 m clear of an
owned point (the pick takes the nearer / looked-at one; `InteractPick`). Sources: `valley_site_plan.gd` (SP),
`valley_landscape_builder.gd` (LB), `valley_grounded_props.gd` (GP), `valley_waystone_stones.gd` (WS).

| Place | (x, z) | Source | Interact owner there now | Free for a story NPC? |
| --- | --- | --- | --- | --- |
| Sunken Flagon (hall) | (-23, -23.25) | SP:41, :73; LB:940 | door: `FlagonDoor` at door (-14.5, -14.5) (LB:941), legacy rest within 8 m | the forecourt is busy: Alden/Hilda +-6 m beside the door, kitchen want (-16.5, -22) GP:53; fence behind at night |
| Notice board | (6.5, -22.5) | SP:111; `valley_deeds.gd:38` | `deeds_board` | no: wanted post 3.0 m E, groom (7, -21) `valley_mounts.gd:90`, collector stand (6.5, -20.4) `realm_collectors.gd:55`, assize waystone want (4, -20) |
| Wanted post (Y) | (9.5, -22.5) | `valley_villains.gd:25` | villains provider | no |
| Market cross / square | (-6, -22); fountain (0.5, -7) | SP:77, :129; `voxel_terrain_field.gd:26` | produce buyer (-3.5, -19.5) `land.json:17`; stall keepers at stalls a-e (SP:94-105) | fountain side and green centre (0, -2.5) are clear |
| Tithe granary | (24.25, -19.75) | SP:78; `valley_deeds.gd:37` | `deeds_granary`; Torin (30.25, -16.75) | north side, around (24, -26) |
| Smithy / forge | building (24.5, 6.75); forge (22, 16) | SP:79; LB:942 | REHOST `craft:forge`, legacy forge shift, armory rack | sign side (20, 10) |
| Training yard (Ser Aldric's yard) | (34, 16); prop (34.75, 16.5) | LB:943, :963; SP:91 | combat yard (duelist (35.5, 16)), war band muster (35.5, 23.6), sellsword captain (25, 23.5), Bram (28, 11) | crowded; drill ring want (46, 18) GP:36 with the drill-master 3.6 m toward the smithy |
| Barrow stair (dungeon portal) | (13.5, 17.5) | `valley_world.gd:553` | legacy `barrow` within 6 m; waygate prop (14, 22) SP:160 | no |
| Realm's hall (Ser Aldric, the watch captain live here) | `cottage_ne` (10.5, -31.5), door ~(10.5, -28.3) | SP:83; `faction_hall.json:5` | factions provider; counting house want (10, -31) `valley_travel_places.gd:21` | the lord has no hall interior or audience spot of his own |
| Assize waystone / court | stone want (4, -20); court bench want (16, -12); stocks want (-10, 10) | WS:38; `valley_lord_places.gd:18-21` | REHOST waystone (manor, X assize); `ValleyCourt` bench by day | no |
| Lord's works, tax notice | (-42, -48); (-16, -33) | `valley_lord_places.gd:13-16` | `ValleyLordWorks` | near (-42, -48) when no works stand |
| War-council map table | want (-33.5, -24) | GP:40 | REHOST station (decrees, plots) | no |
| Guild strongbox | want (29.5, -24) | GP:38 | REHOST station | no |
| Village well / green | (-8.5, 6.5); green (0, -2.5) | SP:88; `valley_world.gd:543` | wise-woman's bench want (-22, 15); X law drop at the well stand | green centre yes |
| Town edges (no gates or walls exist) | W road (-46, 5); E highroad (46, -5); N road (0, -26)->(5, -66); S switchback (6, 24)->(4, 60) | LB:306-343 | villain patrol (46, -5), contact (-30, 3.5); minstrel want (-36, 9.5) GP:50; road-watch checkpoint want (56, -10) GP:48 + lock-up | N road at (3, -50) and S road at (5, 45) are clear |
| Town waypost (signpost) | (23.5, -7.75) | `realm_travel_waypost_3d.gd:64` | rumours signpost | no |
| Stone bridge / mill | bridge (-66, 6); watermill (-96, 24.5); mill race (-102, 26) | LB:33; SP:37, :175; LB:947 | wayfarers' waystone want (-56, 4) WS:36; lane N fishing at the race | the bridge crown (-66, 6) is 10 m from the waystone: yes |
| Jetty, ferry, boats | jetty (-63.25, 30.25); ferry want (-60, 23); boat mooring (-71.3, 30.25); boat post want (-55, 28.4) | SP:39; `valley_travel_places.gd:23`; `n/valley_water.gd:33-36` | ferry (W travel), boats (lane N) | no |
| Quarry hollow | (12, -148) | LB:951; SP:161 (crane (3, -150)) | villain hollow (same point), REHOST `quarry_outcrop`, lane N quarry face (15.5, -144.5) | no; the falls spit (-75.5, -157.5) SP:36 is free |
| Watchtower crag camp | (-42, 172) | LB:957, :970; SP:155 | combat bandit camp (radius 18 m, aggro 22 m), villain lookout (-66, 156) | only beyond ~25 m, e.g. on the switchback at (-14, 126) |
| Sunken barrow arch | (-14, 136) | LB:958; SP:162 | none (orientation proximity only) | **yes**: the best free mouth for "the thing below" |
| Standing stones | (136, 152) | LB:956; SP:159 | none in code (Y may plan a place near it) | yes |
| Wayside shrine | (88, -16) | SP:40, :158 | REHOST site, pilgrims kneel (wayside) | beside it, 3+ m |
| Abbey waystone | want (-92, 18) | WS:34 | REHOST waystone | no |
| Physick waystone | want (100, 12) | WS:40 | REHOST waystone | no |
| Farmland | barn (112, 18); wheat terraces (136, 48); hay ricks (97, 29), (128, 12) | LB:952, :955; SP:154-157 | lane N rented strip (100, 32), goat pen (120.5, 22) | terraces (136, 48) yes |
| Forest edge (Deepwood) | trail (4, 62)->(44, 88)->(92, 120)->(128, 146) | LB:354 | hunter's spoor post want (38, 88), lane N hunt (40, 89.5), herbalist want (72, 116), wolf pack (105, 133.3) r 24, stags (158, 108) r 28, blind want (182, 100) | the trail head (4, 62) yes |
| Outer cottages | back_nw (-27, -40), back_ne (33, -37), back_se (37, 32), back_sw (-30, 38) | SP:248-249 | back_se is Orchard End (for sale) | doors of back_nw/ne/sw yes |

Runtime positions: `ValleyGroundedProps.use_point_of(lv, id)`, `ValleyWaystoneStones.stone_of(lv, mech)`,
`world.get_landmarks()`, `world.get_combat_anchors()`, `world.anchors`, `ValleyMusterField.of(lv).field_pos()`,
`ValleySiege.camp_pos()/lines_pos()`, `ValleyPlaces.pos_of(lv, id)`.

## 4. How a provider tells the player

| Want | Call | Notes |
| --- | --- | --- |
| A quest in the journal | `session.quest_log.accept_quest(slot, quest, tick)` (`player_quest_log.gd:91`) | needs `quest_id`, `state = "active"`, `state_token = "open"`; uses `quest_kind`, `settlement_id/_name`, `giver_name`, `surfaces {title, objective, journal_full}`, `clock {days_remaining, urgency_tier, stage}`. First accepted is pinned |
| Close it | `complete_quest(slot, qid, tick, outcome_note, why=[], player_linked=true, resolved_by_slot=-1, deed_kind="")` :179; `fail_quest(slot, qid, tick, reason, why)` :212; `mark_moot(slot, qid, tick, cause, line, why, by_slot)` :242; `pin_quest(slot, qid)` :321 | as `OrientationLine` and `ValleyErrands` do (`orientation_line.gd:612`, `valley_errands.gd:172`) |
| A rumour in the journal | `session.quest_log.record_rumor(slot, {rumor_id, situation_id, settlement_id, tick, text})` (`player_quest_log.gd:342`) | dedup by `rumor_id`; keeps the newest `RUMORS_KEEP` |
| A rumour that leads to a place | `ValleyLife.of(lv).provider("rumours").tell(lv, teller)` / `hear_event(lv, {kind, pos, name?, level?, id?})` (`valley_rumours.gd:274, 335`) | subjects must be Y places, nests, villains or seen events today |
| A notice (toast, journal, board) | `session.notice_feed.push_notice(slot, entry_key, {text, settlement_id, player_settlement_id, in_settlement, tick, now_ms, importance})` (`notice_feed.gd:348`) | `entry_key` a channels.json key (`event.WarDeclared`, `event.Verdict`) or a new one (`event.Levy`) |
| A proclamation on the board | push to `session.quest_board.proclamations` front `{quest_id: "<ns>:<id>", kind, source, title, text, tick, date, settlement_id}`, cap `ValleyQuestBoard.MAX_PROCLAMATIONS` (12) | as `RealmWatch._post_board` (`realm_watch.gd:767`); the board card shows the newest and two more |
| A map pin | `session.surfaces.submit(slot, &"add_map_pin", {pos: Vector2i, label, confidence?})` then `surfaces.flush()` (`valley_surfaces.gd:171, 738`) | Y uses world (x, z) rounded (`valley_places.gd:304`); the board uses hamlet index + row (`valley_quest_board.gd:294`) |
| A journal line (Ledger) | `surfaces.submit(slot, &"add_journal", {kind, title, body})` (`valley_surfaces.gd:172, 748`) | shown on the Ledger journal page, not the J screen |
| A daily heartbeat | `LivingClock.add_day_job(name, callable)`; signal `chronicle_advanced(from, to, days)` (`realm_watch.gd:146`) | save: `game_session.register_subsystem(name, adapter)` (`realm_watch.gd:130-141`) |

## 5. Deeds into the Chronicle

- **Session paths:** `session.perform_deed(slot, kind, opts)` (`valley_session.gd:2379`) for `burn_granary`,
  `deliver_grain`, `kill_bandit_captain {target_id}`, `raid_caravan`, `escort_caravan`; live play passes
  `advance_days = 0` (`docs/cloud/m/DEEDS.md` §0). Plots: `plot_desk().issue`; battles: `submit_battle`; tax:
  `submit_tax`; everything slot-owned should go through `session.submit_sim_command(slot, op, args)` (:2195).
- **Raw:** `chronicle.submit_deed({slot, agent, place, kind, subkind, targets[3], payload[2] | good + amount,
  magnitude, trace 0-2, attribution, witnesses[<=8], client_seq})` -> bool (`chronicle_gd.cpp:628`). `action` strings:
  `deliver_goods, escort_caravan, raid_caravan, burn_building, kill_bandit_captain, mediate_feud, settle_debt,
  rescue_missing` (DS 1-8, `core_tokens.h:225-233`).
- **DeedKind** (`core_tokens.h:88`): KILL 1, WOUND 2, ASSAULT 3, THEFT 4, ARSON 5, VANDALISM 6, TRESPASS 7, RESCUE 8,
  HEAL 9, GIFT 10, TRADE 11, BRIBE 12, THREATEN 13, LIE 14, DESECRATE 15, CONSECRATE 16, FREE 17, IMPRISON 18,
  EXTINGUISH 19, BUILD 20, REPAIR 21, BUILDING_DAMAGED 22, DEATH 23, SPARED 24, ACCUSE 25, RECRUIT 26, ESCORT 27,
  MEDIATE 28, INFORM 29, BETRAY 30, BEWITCH 31, ILLEGAL_CASTING 32, DEFEAT 33, YIELD 34, POISON 35, POACH 36,
  PICKPOCKET 37, PLANT 38, LOCK_PICKED 39, DIG 40.
- **Only one deed kills a Chronicle person:** kind 1 + subkind 5 (`DS_KILL_BANDIT_CAPTAIN`) with `targets[0]` a living
  non-player person and `place` a valid settlement emits `EK_DEATH` and `kill_person` (`players.cpp:566-572`). A
  plain `DK_KILL` is remembered (opinion, `world.cpp:939`) but nobody dies.
- **Town memory:** Belorgard's residents are a separate `PersonStore` (`session.deeds.store`); its
  `submit_deed({kind: "Bribe" | "Threaten" | "Betray" ..., agent, targets, place, magnitude})` moves the residents'
  opinions and dialogue (`dialogue_service.gd:813-889`, `valley_war_band.gd:928`).

## 6. Reading the Chronicle for story beats

| Beat | Read | Fields / numbers |
| --- | --- | --- |
| A war started / ended | `get_realms()` (`chronicle_gd.cpp:107`) | `enemies` == `at_war_with` (PackedInt64), `war_since` (ticks), `wars` (count), `alive`; peace = an enemy gone from `enemies` (RealmWatch diffs `wars_seen`, `realm_watch.gd:272-301`). Events: `EK_WAR_DECLARED` 4, `EK_PEACE` 5, `EK_BATTLE` 6, `EK_ARMY_RAISED` 24, `EK_ROUT` 87 |
| A ruler changed | `get_realms()` `leader`, `leader_name`, `heir`, `last_succession_tick`, `crisis_claimant(_name)`, `crisis_since` | `EK_SUCCESSION` 3 (subkind 1 = coup), `EK_SUCCESSION_CRISIS` 30, `EK_PLOT_REVEALED` 11, `EK_REVOLT` 14, `EK_REALM_FELL` 16 |
| A town fell / burned / starved | `get_settlements()` (:180) | `owner` (realm id), `ruined` (int), `besieged` (bool: a live host's goal is the town), `fire`, `famine`, `unrest`, `garrison`, `walls`. Events: `EK_SETTLEMENT_CAPTURED` 7, `EK_ANNEXED` 8, `EK_SACKED` 43, `EK_BUILDING_BURNED` 37, `EK_FAMINE` 17, `EK_RIOT` 64, `EK_MASSACRE` 101. No siege event kind: watch `besieged` |
| A person died | `get_notables(limit)` (:214) lists **living** persons only (limit 0 = all): a death is an id that stops appearing | `EK_DEATH` 2 (actor role 1 = victim), `EK_FELL_IN_BATTLE` 41, `EK_EXECUTION` 12, `EK_MISSING_PRESUMED_DEAD` 62, `EK_BURIAL` 69, `EK_INHERITANCE` 100 |
| Anything, in order | `event_count()`; `events_since(index, min_importance, major_only)` (:252) | rows `{index, id, tick, date, kind, text, importance, place, x, z, secret, actors [{id, role, type}], realms, home, payload0, payload1, subkind}`; keep your own cursor; hide `secret` |
| Armies, caravans, warbands | `get_parties()` | `kind`, `owner`, `goal`, `troops`, `leader(_name)`, `x, z` |
| Lairs and sites | `get_sites("lair")`, `get_poi_events()` | Y's REACH |

Other EventKinds a story engine may want: `EK_PLOT_FORMED` 9 / `JOINED` 10 (secret), `EK_EXILE` 13,
`EK_OFFICE_GRANTED` 28, `EK_MARRIED` 31, `EK_BIRTH` 32, `EK_DEED` 47, `EK_SITUATION_OPENED` 51 / `CLOSED` 52,
`EK_SITE_CLEARED` 53, `EK_BOUNTY_POSTED` 74, `EK_MONSTER_RAID` 88, `EK_TRIAL` 97, `EK_VERDICT` 98, `EK_ELECTION` 99,
`EK_PLAYER_JOINED` 102, `EK_CARAVAN_DELAYED` 104 (`core_tokens.h:60-86`).

## Gaps that matter to a main-quest engine

1. No quest line beyond "The Road In": board quests are single Situations; M5 beat quests cannot be advanced or
   resolved by the player; dynamic quests and story templates are not wired.
2. The background, tie and creator are stored and never pay off: no escalation of the tie, no reaction when its
   partner dies, `history_hook` unread.
3. Places with no story owner: the sunken barrow arch, the standing stones, the barrow's deepest room, the lord (no
   audience spot; the hall door is the factions card), faith (no temple, no rite).
4. Rumours can only point at Y's subjects; a story subject needs either a rumour hook or `record_rumor` plus a pin.
5. War, siege and succession reach the player as heralds and cards, but nothing turns them into a line with a person
   to meet; the region (other towns) is off by default.

## What MQ closed (2026-12-22, `claude/cloud-mq-frame`)

| Gap above | Now | Proof |
| --- | --- | --- |
| No authored long lines besides "The Road In" | Seven great lines (`data/stories/lines/`), each met through a person at a valley anchor, one lead at a time | `test_story_lines` 13/13, `test_story_bots` 14/14 |
| The chosen life is read by nothing after boot (`history_hook`, the tie never escalates, nothing when the partner dies) | "What You Left Behind" casts the creator's tie (journey opening partner) as its first person; every line's vars carry the past (`past`, `tie`, `family`) and offer that life's own choices; the tie's death ends the line in "unsaid" | `test_stories_journey` SJ1, SJ2b; `test_story_bots` adapt plays |
| Nothing records reaching the deepest room | "The Thing Below" ends at the sunken barrow (-14, 136), which had no interact owner | bots: every ending of `below` |
| The plot desk only at the map table for sworn slots | The crown line drives R's plot desk (`plot` effect) and can kill the king in the Chronicle (a real succession) | bots: `crowned` reached in three presets; the year-later rulers changed |
| Story beats were not in the journal | Each open line is a quest `story:<line>` in the J screen (objective = who, where, why; a note per stage; settled or moot at the end) | `test_stories_journey` SJ3, SJ7a |
| Still open | a fight's body and arena are the villains' (a bandit's kit); the barrow's deepest room is told on the card at the arch, not inside the dungeon; no anchor at the barrow stair, the strongbox or the fence; no hour condition for night scenes | `SETPIECES.md` |
