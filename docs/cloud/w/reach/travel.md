# W reach: travel (item 3) and lord play (item 4)

Branch `claude/cloud-w-travel` (base `origin/claude/trial-stage3`). Default walked valley (`REALM_REGION` off; the default
was not changed). Path in: Title -> New Journey (MainMenu wizard, `launch_new_world()`) -> `game/scenes/launcher.tscn` boots
`game/scenes/valley/living_valley.tscn`. Player means used: the `interact` InputMap action (E / pad), the interaction card's
choice buttons, walking to a place.

## 1. Audit before this work (what reached the player)

| Piece | Where | Reached the player? |
|---|---|---|
| Fast travel | `ValleySession.travel_to_settlement` (`game/scenes/valley/valley_session.gd:1238`), command `travel_settlement` (`valley_sim_command_router.gd:139`, `:630`) | Only as a panel: the Realm Ledger's Atlas page verb (`game/ui/ledger/ledger_specs.gd:278`, `game/ui/models/atlas_travel_model.gd`). It advanced the Chronicle by whole days, rolled an encounter that became a notice only, and did **not** move the body or build the destination's ground. |
| Hamlet travel in the walked world | `LivingValley._travel_to_hamlet` (`living_valley.gd:2353`) from the map screen (`_on_map_travel_requested`, `:1447`) and `action_cycle_hamlet` (`:2381`) | Moved/rebuilt the world, but **no clock, no encounter, no news card**: a teleport. |
| Road encounters | `ValleyRoadEncounters` (`valley_road_encounters.gd`): salt caravan, road patrol, minstrel | Reachable (re-hosted props), but fixed in place: not met on a journey. |
| Caravans: meet / escort / raid | `ValleyCaravanParties` (`valley_caravan_parties.gd:195`, `:232`, `:315`), the AI carts on the roads | Live (interact at a cart): fee, standing, bounty, Chronicle deeds. Already done before this work. |
| Banking | `M8EconomySiege` (`game/travel/m8_economy_siege.gd:357`..`:542`), bank_* ops (`game/travel/m8_session.gd:51`) | Only as a panel: the Council page's deposit/withdraw (`game/ui/screens_m7/banking_council_screen.gd:346`, `:375`). No letter of credit, loan or repay reachable; no place in town. A loan default posted an M8 bounty nothing in the valley reacted to. |
| Ferries | `TravelSim` ferries (`game/travel/travel_sim.gd`), op `board_ferry` | Not reachable from the walked valley (no landing, no prompt). |
| Realm decrees | `DirectiveDesk` (`game/world/realm/directive_desk.gd`) at the war-council map table (`valley_activity_stations.gd:1442`, `:1847`) | Issuable from the map table's card (rank/office gated). Results only as numbers on that card, the F11 book and a notice: **nothing in the town to walk past**. |
| Manor: acquire / hire / collect / levy | `ValleyManor` (`valley_manor.gd:704`) at the assize waystone | Live on the card (`test_p5_rank_manor_scene`). |
| Take-over as a ruler | New Journey "live as someone already here" (`game/tests/slice_ws1/test_takeover_anyone.gd`) | Live. |

## 2. What is live now

### Item 3: travel
- **Fast travel (signpost)**: the wayfarers' waystone ("admiralty_wayfarer_post", by the west road out of the green) lists the
  valley's other places on its card with distance, hours and road risk (`ValleyRoadTravel.waystone_card`,
  `valley_road_travel.gd:344`; merged in `valley_pillar_hub.gd:528`, `:549`). Choosing one (`travel`, `:378`):
  - runs the **living clock** on by the trip's hours (`_advance_clock`, `:438`: LivingClock.advance_minutes, so day jobs,
    banks, estates and prices run; the sky is set to the new hour);
  - sends `travel_settlement` over the **CommandBus** for the slot (the session's encounter roll on `STREAM_TRV_ENCOUNTER`,
    the journal, the arrival digest, the TRVL history);
  - builds the destination's ground (`_travel_to_hamlet`) and sets the body down **on its road in**, by its wayfarers' stone
    (`_arrival_point`, `:463`).
- **News on arrival** (`_news`, `:491`): a card naming the place and the date, the arrival digest (NoticeFeed), how the market
  here compares with the one left (dearest and cheapest good), and what happened on the road.
- **Road encounters met in the walked world** (`_stage`, `:554`; card `open_road`, `:669`; choices `road_act`, `:750`), standing
  10 m out on the road, reopened with the interact key:
  - men demanding a toll: two **real fighters** (ValleyCombatEncounters): pay (purse), fight (they turn on you; cut them down
    for their purses, or get clear), run (coin spilled, a wound);
  - a caravan (a Chronicle in-transit caravan; a wagon by the road): escort it in (fee, guild standing, Chronicle
    `escort_caravan` deed), raid it (odds against its guards; fine/bounty; plundered: Chronicle `raid_caravan` deed, loot hoard,
    the destination market's price before/after recorded), ask for news of its destination's market;
  - the road watch: with fines, pay them all or refuse (resist: the fine grows, wanted); without, ride in (standing);
  - pilgrims: alms, or news of the other markets;
  - a broken cart: help (an hour, pay, standing) or pick it over (coin; seen -> fine).
  The outcome is written into the trip's TRVL row (`encounter_outcome`).
- **Counting house** in the market (`ValleyTravelPlaces`, `valley_travel_places.gd`; card `open_bank` `:1072`, actions `bank_act`
  `:1136`, all over the CommandBus bank_* ops): deposit 50/200, withdraw 50/all, a letter of credit drawn on the deposit (3%
  fee), cash a letter at any branch, borrow 200 cp for 7 days, repay. A hamlet with no branch shows a money-changer's table
  naming the nearest branches. **Default -> bounty**: when M8 posts a debt situation the slot also gets a ValleySurfaces fine
  (jurisdiction `counting_house`), so the watch wants it (`check_defaults`, `:1175`).
- **Ferry** at the fishing jetty ("ferry_landing"; `ferry_status` `:1225`, `ferry_cross` `:1271`): Belorgard <-> the lakeland
  hamlet, fare 12 cp, half the road's hours, **no road encounter** (`valley_session.gd:1251`), tied up 20:00-06:00 and in storms.
- Data: `data/travel/road_travel_live.json` (tunables and words), registered in `data/packs/registries.json`. Props
  `counting_house`, `ferry_landing` in `tools/ai_props/aip_stations.py` -> `data/ai/voxel_props.json`.

### Item 4: lord play (decrees with results you can walk past)
`ValleyLordWorks` (`valley_lord_works.gd`) reads the Chronicle for the town the valley stands in (`read_state`, `:111`: its
realm's directive in force, tax rate and host; the town's walls) and shows it (`refresh`, `:133`). Whoever issued the decree
(the player at the map table, or the realm's own court), the town answers:
- **Raise / lower taxes**: the crier's notice post in the market (`ValleyLordPlaces` "tax_notice"; card: decree, tax, the stall
  prices now and before), every stall price up 15% (down 10%) while in force, re-applied after each day's price sync
  (`_apply_prices`, `:165`), the market grumbling (or cheering) as you pass (`grumble`, `:219`).
- **Muster the levies**: five levy men in a line on the green (bodies through ValleyCombatEncounters, on the player's side, idle;
  `_ensure_levy`, `:234`) with a card naming the realm's host and the days left.
- **Raise the town walls** (aimed at this town): a scaffold over a half-built course at the town's edge (its card: masons, days
  left, walls level); the finished stretch of wall with a tower once the works are done and the walls stand
  (`works_scaffold` / `works_rampart`, new sculpted models in `aip_stations.py`).
- Data: `data/progression/lord_works_live.json`. Nothing new to save: all derived from the Chronicle (saved with it).

## 3. Tests (end to end from New Journey)
- `game/tests/w_travel/test_w_travel_live.gd` 22/22 (Linux headless, about 10 min). T1 the card offers roads; T2 the trip runs
  the clock, builds the destination, body on the road in, TRVL row; T3 news card; T4 an encounter met in the walked world,
  reopened with the interact key, resolved with a consequence saved in the trip; T5 counting house deposit, letter of credit,
  loan, letter cashed at another branch, loan default -> M8 bounty + fine; T6 ferry by day (fare, shorter, no encounter),
  refused at night. Planted fault: with the `interact_candidates` hook removed from `living_valley.gd` it fails 10 of 21 gates.
- `game/tests/w_travel/test_w_lord_live.gd` 16/16: New Journey as the start town's ruler (take-over), the map table's realm
  decrees: raise taxes -> notice post, its card, stall prices up (still after the next day's price sync), grumbling;
  muster -> levy on the green with its card; build walls -> scaffold with its card, walls 1 -> 2.
Both registered in `tools/ci/run_godot_headless_ci.ps1`.

## 4. Photograph (PC; everything here was llvmpipe / headless, NOT GPU-verified)
1. Belorgard, 10:00, the wayfarers' waystone west of the green (about x -53, z 0): its card with "Take the road to ...".
2. Choose Wilimere: the body by Wilimere's wayfarers' stone, the News on arrival card over the road.
3. A road party: set `travel.encounter_rate` 3.0 in New Journey; trips Belorgard <-> Wilimere until one is met: two road robbers
   10 m out on the road west of the stone; a wagon by the road (caravan); the cart wreck (broken cart).
4. Counting house: Belorgard market, the table with stools, crate and lantern pole south-east of the market cross (wanted at
   x 10, z -31), 12:00, its card open.
5. Ferry landing by the fishing jetty (around x -60, z 23) at 14:00 with its card; again at 21:00 (tied up).
6. Lord play (New Journey -> live as the ruler of the start town -> the retinue's map table -> Realm decrees): raise taxes ->
   the crier's notice post near the market (wanted x -16, z -33) at noon with its card; muster -> the levy line on the green
   (x 2..10, z 6); build walls -> the scaffold at the town's edge (wanted x -42, z -48).

## 5. Still missing (and why)
- Courts: a court session where the player judges a case (`game/politics/judiciary/royal_assize_sim.gd` is not bound to the
  valley). Not done in this pass (time); the decree results came first.
- A Chronicle decree runs 180 days, so "the notice comes down, prices return" is code only (not walked in a test); one decree
  per realm at a time (Chronicle rule), so each decree is tested in its own journey.
- The levy and the road robbers use the combat encounter bodies; no mustering drill animation.
- The road party's other people (carters, watch, pilgrims) have no bodies; the caravan shows a wagon only.
- A road party left standing when the game is saved is not restored (the trip row keeps `met`).
- Region on (`REALM_REGION=1`): trips skip hamlets outside the open country (`hamlet_in_country`) and the places are placed on
  whatever ground the valley builds; not tested with the region on.
- The stall surcharge is small where a price already sits at the 4.0x ceiling (old_empire's dear goods).
- The rest at the Flagon sometimes runs 32-38 h instead of to the next morning (`ValleyOrientation.sleep_until_morning` reads
  the sky's hour, which can differ from the Chronicle's): seen in the tests, not changed here.
