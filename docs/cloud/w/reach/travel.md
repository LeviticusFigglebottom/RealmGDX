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

### Item 3, round 2: the road's people, a party saved, a caravan's market, the region on
- **The road party's people** (`ValleyRoadTravel._stage` / `_folk_line`, `valley_road_travel.gd`): every party met on
  the road now stands there with bodies (crowd rigs from `NpcAssembler.look_for` + `CrowdRig`, as the court's stocks
  prisoner; a marker node headless; looks from the world seed and the meeting's tick, no RNG): the caravan's two
  carters (a merchant and a carter) by its wagon and its guards (`road_guards`: the caravan's troops, at most
  `folk.caravan_guards_max` 3), the road watch (two guards), the pilgrims (a priest and two poor walkers,
  `folk.pilgrims` 3), the broken cart's carter by the wreck. They stand in a short line across the road facing back
  towards the traveller; the robbers stay real fighters (ValleyCombatEncounters). No `game/rig/` edits.
- **A party left standing is saved** (`_persist`, `_reconcile_saved`): the party rides in its trip's TRVL row as
  `road_party` (plain JSON; `docs/SAVES.md` TRVL row note) and is cleared from the row when settled. After a load
  (the quick load key, or Continue) the slot's last row is a new one: the party in memory goes, and the saved party
  stands on the road again, with its people, toll, caravan, card lines and the arrival card's market comparison,
  when the slot is in the place it was met; robbers mid-fight come back demanding their toll.
- **A caravan's fate in its destination's market, on the News on arrival card** (verified first: before this round the
  card only said "{dest} will feel the loss in its market"; the price before/after was recorded in the outcome but
  never shown, and it could not have moved: a Chronicle deed lands at its next step, and the card was drawn at once).
  Now escorting or raiding runs the clock an hour on (`caravan.escort_minutes` / `raid_minutes` 60) so the Chronicle
  takes the deed, and `_market_moved` puts the cart's good first in the card's market: "With the cart stripped, stone
  in Varibrook is 64 cp (it was 46 cp)." / "The cart's timber is in Belorgard's market: 48 cp (it was 46 cp)."; where
  the price already sits at the market's 4.0x ceiling the stores are named instead ("... its stores fell from 247 to
  111"), or that the loss cannot raise it further. The dearest/cheapest comparison is drawn again after the deed.
- **The raid's odds** are against the guards standing with the cart (`road_guards`, at most 3) and the roll is this
  meeting's (the caravan id xor the meeting's tick), not the caravan's for ever: before, a fresh character met
  caravans of 5-8 troops at 11-16% odds, and a given caravan's raid always went the same way.
- **Caravans not on a road** (destination 0: idle or turned back) are no longer picked for the road party (their
  destination read as 0 named the wrong market).
- **Region on (`REALM_REGION=1`, default unchanged)**: `test_w_travel_live` run with the region on (made region-robust:
  the hamlets are the region plan's, so it takes the first road offered, the hub, and the ferry's far side). Fixed
  cheap breaks: (1) the arrival point: the body was teleported back to the built hub's wayfarers' stone after a trip to
  a hamlet that is a place of the one world; now it stays where `ValleyWorld.arrive` set it on the place's road in,
  facing out, and the party stands 10 m further out (`_arrival_point`); (2) the counting house and the ferry landing
  stand in the built hamlet only, but the branch and the crossing were the slot's reckoned place, which follows the body
  only once it is set down (`ValleyEconomyBinding.follow_place`; in the region-on run the bank booked Halafell's branch
  at Belorgard's table after a held arrival); now `place_sid` / the landing's place are the built hamlet's; (3) the ferry's ends are the valley's named slots (`west_lakeland`), absent with the region on: the
  crossing now runs to the nearest hamlet in the open country. Region-on result: see section 3.

### Item 4: lord play (decrees with results you can walk past)
`ValleyLordWorks` (`valley_lord_works.gd`) reads the Chronicle for the town the valley stands in (`read_state`, `:111`: its
realm's directive in force, tax rate and host; the town's walls) and shows it (`refresh`, `:133`). Whoever issued the decree
(the player at the map table, or the realm's own court), the town answers:
- **Raise / lower taxes**: the crier's notice post in the market (`ValleyLordPlaces` "tax_notice"; card: decree, tax, the stall
  prices now and before), every stall price up 15% (down 10%) while in force, re-applied after each day's price sync
  (`_apply_prices`, `:165`), the market grumbling (or cheering) as you pass (`grumble`, `:219`).
- **Muster the levies**: five levy men in a line on the green (bodies through ValleyCombatEncounters, on the player's side, idle;
  `_ensure_levy`, `:234`) with a card naming the realm's host and the days left.
- **Raise the town walls** (aimed at this town): the Chronicle raises the walls by one at once (`apply_directive`); the town
  shows a scaffold over a half-built course at its edge for `works.build_days` (3) days from the decree (its card: masons,
  days of work left, walls level), then the finished stretch of wall with its tower (`works_scaffold` / `works_rampart`,
  sculpted models in `aip_stations.py`; `refresh`, `valley_lord_works.gd`, reads the directive's `since`).
- **A decree runs out**: at the end of its Chronicle term (`politics.directive_days`, 180 by default, 30..1080, a New
  Journey knob) the notice comes down and the stall prices are the market's own again (`_apply_prices(0)` restores each
  good's base). Walked in the test with the term set to 30 days in New Journey.
- Data: `data/progression/lord_works_live.json`. Nothing new to save: all derived from the Chronicle (saved with it).

### Item 4: the court (a session the player judges, with results you can walk past)
Before: `game/politics/judiciary/royal_assize_sim.gd` (and `game/crime/trial_sim.gd`) were not bound to the valley; the
player was only ever the accused (the watch's arrest flow). Now `ValleyCourt` (`game/scenes/valley/valley_court.gd`,
data `data/progression/court_live.json`), created by `ValleyLordWorks.refresh` (no new `living_valley.gd` lines; the
interact key reaches it through the `w_lord` candidates, `valley_lord_works.gd` `interact_candidates` / `open_card`):
- **The bench** ("court_bench" in `ValleyLordPlaces`, wanted x 16, z -12 by the assize waystone: the clerk's table, the
  lord's stool, the dock bench, the realm's banner and a lantern pole; existing models in `aip_stations.py` PLACED).
  Who judges (`may_judge`): the slot's Chronicle person with a station (ruler, heir, office, noble or official role:
  `Chronicle.directive_check` `station`) in the realm that holds the town. Anyone else gets the card with the roll and
  "You hold no seat on it". It sits 07:00-18:00, not while the town is besieged or burning (`closed_why`).
- **The docket** (`docket`, drawn once a Chronicle day, at most `cases_per_day` 2 waiting, kept `docket_days` 3):
  first the town's own crime deeds in Belorgard's PersonStore (a resident's Theft, Assault, Poach, ...; an outlaw who
  yielded) from the last 14 days, not heard before; only where none waits, one of the watch's charges (data: short
  weight, brawling, poaching, a loose pig, an unpaid debt, slander) against a resident of the working trades, brought
  by another resident (picked by a hash of the world seed and the day; no RNG). In practice the store's residents
  commit no crimes of their own today (the store's deeds are the players'), so the docket is the watch's charges
  unless an outlaw yields: see "Still missing".
- **A case's card**: the accused, the charge, who brought it, the evidence (the town saw it / the watch's charge), their
  people (kin, spouse, lover, friends at opinion >= 400), their purse, the fine. Five verdicts (`judge`):
  acquit (Free deed), fine (Accuse deed; the accused's purse pays, the bench keeps `fine_share_bp` 50%), the stocks on
  the green for 24 h (Imprison deed, public), gaol for 7 days (Imprison), a pardon for a price (40 cp from the
  accused's purse, refused when they cannot pay 10 cp; Free deed). Each is a Deed of the judge in the store
  (`ValleyDeeds.record`, witnesses by sight line from the residents about the bench); the accused's people are told
  (`learn_fact`), so the canonical judgement moves their opinion of the judge; the plaintiff's opinion moves by
  `plaintiff_pm`. The bench's hour runs on the living clock (`sit_minutes` 60). Repute (mercy / severity / venal)
  names the bench on its card.
- **The town sees it**: the verdict is cried (NoticeFeed `event.Verdict`: on screen and on the town's notice board),
  written in the journal and on the bench's roll; the sentenced kneels in **the stocks on the green** ("stocks", new
  sculpted model: stand, posts, the holed board, a bucket of rotten fruit; wanted x -10, z 10) until the sentence has run
  (`refresh_visuals`; a crowd rig with visuals, a marker node headless), with its own card.
- **Bounded**: `cases_per_day` 2 waiting, `cases_per_week` 6 heard in a rolling 7 days, fine capped at `fine_cap_cp` 60,
  gaol at `gaol_max_days` 21. **Regulated**: the data file, and the host's `politics.law_harshness` (New Journey
  knob, read through `JourneyKnobs.overrides_of`) scales fines and gaol days, clamped 0.25..3.0. **Disruptable**:
  anyone may let a prisoner out of the stocks (the stocks' card: a Free deed; a player with no seat on the bench is
  fined `fine_cap_cp` by the court, jurisdiction `court`); the bench does not sit in a siege or a fire.
- **Saved**: CRIM, subsystem `valley_court` (mixed: the towns' courts in section 255, each slot's count of cases heard;
  `docs/SAVES.md` row). Not touched: `sys_politics.cpp`, ruler overturning (session R).

## 3. Tests (end to end from New Journey)
- `game/tests/w_travel/test_w_travel_live.gd` 22/22 (Linux headless, about 10 min). T1 the card offers roads; T2 the trip runs
  the clock, builds the destination, body on the road in, TRVL row; T3 news card; T4 an encounter met in the walked world,
  reopened with the interact key, resolved with a consequence saved in the trip; T5 counting house deposit, letter of credit,
  loan, letter cashed at another branch, loan default -> M8 bounty + fine; T6 ferry by day (fare, shorter, no encounter),
  refused at night. Planted fault: with the `interact_candidates` hook removed from `living_valley.gd` it fails 10 of 21 gates.
- `game/tests/w_travel/test_w_lord_live.gd` 20/20 (about 3.5 min): New Journey as the start town's ruler (take-over), the
  map table's realm decrees: raise taxes (the decree's term set to 30 days on the wizard's `politics.directive_days`
  knob) -> notice post, its card, stall prices up (still after the next day's price sync), grumbling; L4 nights at the
  inn until the decree runs out (45 rests: a rest runs 8 to 16 hours) -> the notice is down, every stall price is the
  market's own; muster -> levy on the green with its card; build walls -> scaffold with its card, walls 1 -> 2, after
  the works' days the finished wall and tower with its card. The purse is staked (as before) so the nights are paid for.
  Planted faults (one run, reverted): the `w_lord` interact hook removed from `living_valley.gd`, the stalls keeping
  the surcharge when the decree ends, the masons never finishing -> 6 of 20 gates fail (L2 card, L4 prices, L5 card,
  L6 card, L6 rampart, L6 wall card).
- `game/tests/w_travel/test_w_court_live.gd` 22/22 (about 5 min): New Journey as the start town's ruler with the host's
  `politics.law_harshness` 2.0 on the wizard's knob; only the interact key, the cards' buttons, standing at places and
  nights at the inn. C1 bench and stocks stand, the bench's card lists the day's cases; C2 a case's card with five
  verdicts, the fine = charge x 2.0 capped; C3 to the stocks: the accused kneels in the stocks, the stocks' card, the
  notice board and journal, the accused and their kin (Old Wendel Marsh's sister Edyth Barrow: -107 pm) think the worse,
  the plaintiff the better, an hour on the clock, the bench's roll; C7 let out of the stocks (Free deed); C4 a fine
  (the purse gains the bench's share); C6 the stocks empty when the sentence has run; C5 at most 2 waiting, closed
  after 6 in the week; C8 the CRIM save dict comes back byte-identical through `SaveGame.encode/decode_json_payload`;
  C9 a newcomer (a background, no station) reads the roll but is offered no case. Planted faults (one run, reverted):
  anyone may judge, the accused's people never told, no weekly bound -> C3 kin, C5, C9 fail (3 of 22).
- `game/tests/w_travel/test_w_travel_road_live.gd` 14/14 (round 2, about 5 min, seed 7 old_empire): New Journey (encounter rate 3.0 on the
  wizard's knob), then only the interact, quick save and quick load keys, the cards' buttons, standing at places, trips
  from the wayfarers' waystone and nights at the inn. The player picks the road: the test reads the session's seeded
  encounter roll for each road on the open card (read only, `_predict`) and takes one that meets a party it still
  wants, else rests a night. R1 the caravan (carters + guards), the road watch, the pilgrims (and the robbers'
  fighters) stand on the road with their people; R2 quick save with a party standing, settle it, quick load: the party is
  back where it stood with the same people/toll/key, its card opens with the interact key and it can be settled
  (R4 the row's `road_party` cleared when settled, and only where it was met); R3 a raided cart's good on the arrival
  card (timber in Ithaeven 48 cp, was 27 cp; stores 589 -> 265), and, when the guards would win the raid, the cart
  seen in instead with its good's line (gated once; seen pre-merge: timber in Belorgard 48 cp, was 46 cp). Planted faults
  (one run, reverted): no restore after a load, no people drawn, the market line not written -> see section 3a.
- `test_w_travel_live` with `REALM_REGION=1`: see section 3a.
All four registered in `tools/ci/run_godot_headless_ci.ps1` (region off, the default).

### 3a. Round 2 runs (Linux headless, llvmpipe not used)
- `test_w_travel_road_live`, region off: 15/15 on seed 11 before merging `origin/claude/overhaul-integration` 4f99e8ed;
  after the merge (its clock fix changes the timeline) seed 11 offered no caravan a raid could take in 60 nights (3
  caravans, the guards would have won each), so the test runs seed 7: 14/14 (4 legs, 14 nights). Planted faults (one
  run on seed 11, reverted): `_reconcile_saved` returning at once, `_folk_line` drawing nobody, `_market_moved`
  writing nothing -> 8 of 15 fail (R1 x3 people, R2 restore x2, R4 after load, R3 escort and raid lines).
- `test_w_travel_live` 22/22 region off after this round's changes (unchanged gates; a T2 note: the Chronicle runs whole
  hours, so the clock gate allows a 1.5 h trip to run 1 h; the helper `_stand` waits for a held arrival).
- `test_w_travel_live` with `REALM_REGION=1`: 19/22. Pass: the waystone's roads (T1), the trip (T2, the body on the
  place's road in), a caravan met on the road with its card (T4 first gate), the arrival card (T3), the counting house
  all through (deposit, letter of credit, loan, letter cashed, default -> bounty + fine), the ferry by day (fare, 60 min
  against the road's 90, no encounter). Fail: T4 the party's card reopened with the interact key and T4 its
  settlement (the body held at the far place, headless), T6 the night refusal (the evening's trips refused, the slot
  reckoned back at the hub after a held ferry arrival). Recorded in section 5; not changed further here.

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
   (x 2..10, z 6); build walls -> the scaffold at the town's edge (wanted x -42, z -48); three nights at the Flagon later,
   the finished wall and tower in the same place (morning light).
8. The road's people (round 2; New Journey with `travel.encounter_rate` 3.0, trips from the wayfarers' waystone until
   one is met): the caravan's wagon with its two carters and up to three guards in a line across the road 10 m out
   from the stone, facing the traveller; the road watch (two guards); the pilgrims (a priest in front, two walkers);
   the broken cart with its carter. Daylight; check the rigs stand on the ground and face down the road towards you.
9. Then quick save (F5) with the party standing, settle it, quick load (F9): the same people back on the road, and the
   News on arrival card after a raid: "With the cart stripped, ... (it was ... cp)" first in "The market".
7. The court (same journey, 10:00): the bench by the assize waystone (placed about x 13.4, z -8.3 on seed 11
   old_empire) with its card listing the day's cases; a case's card; then To the stocks -> the stocks on the green
   (about x -11.1, z 12.8) with the sentenced kneeling behind the board (a crowd rig: check the pose reads as kneeling,
   it is a standing rig set 0.35 m down) and the stocks' card; the town's notice board with the verdict.

## 5. Still missing (and why)
- The court's cases are the watch's charges in practice: Belorgard's PersonStore residents commit no crimes of their
  own (only players' deeds and outlaws' yields land there), so the "real deed" path (`docket` step 1) is wired and
  tested only by its code path, not met in the walked test. Chronicle-level crimes (brawls, feuds) name Chronicle
  people who are not the store's residents, so they are not brought to the bench.
- `royal_assize_sim.gd` (juries, writs, embracery) and `trial_sim.gd` stay unbound: the bench is the lord's summary
  justice, not the assize. Gaol has no body anywhere (a roll entry and a notice); the stocks' prisoner is a standing
  crowd rig set lower (no kneeling pose), not the resident's own drawn body (the resident keeps walking their day).
- The town's mood (TownPressure) is the Chronicle's (siege, famine, unrest): the court moves people's opinions through
  the store's deeds and the bench's repute, not the town's unrest (no Chronicle op for it; `sys_politics.cpp` is session
  R's).
- One decree per realm at a time (Chronicle rule), so each decree is tested in its own journey.
- The levy and the road robbers use the combat encounter bodies; no mustering drill animation.
- The road party's people are standing crowd rigs (no idle or walking animation, no collision); the caravan guards
  are not fighters (a raid is a roll, not a fight). Their facing (yaw `atan2(-out.x, -out.z)`, as the robbers') is
  for the PC to check.
- A raid on a caravan stays a roll against the guards (odds about 25-45% for a fresh character); a war band does
  not add to it (`ValleyCaravanParties._raider_power` reads weapon skill only).
- Region on (`REALM_REGION=1`): the counting house and the ferry landing stand in the built hamlet only (the region's
  other places have no branch or landing drawn: placing them on each place's plan is the region/settlement lanes'
  ground, not cheap here). Headless, the ground of a far place never went live in the run, so the body stayed held on
  arrival there (`ValleyWorld.arrive`, "held true" 120+ frames on): the interact key was not answered at a party met
  there (T4), and after the ferry to Halafell the slot was reckoned back at Belorgard (the body never left the
  landing), so the evening's road trips were refused "already at destination" (T6 night). Both need a real frame (the
  pager streaming the far ground) to judge: on the PC list.
- The stall surcharge is small where a price already sits at the 4.0x ceiling (old_empire's dear goods).
- The rest at the Flagon sometimes runs 32-38 h instead of to the next morning (`ValleyOrientation.sleep_until_morning` reads
  the sky's hour, which can differ from the Chronicle's): seen in the tests, not changed here.
