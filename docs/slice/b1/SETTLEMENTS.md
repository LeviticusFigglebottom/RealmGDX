# B1 settlements: every hamlet its own place (lane L-SETTLEMENTS, cloud F)

Branch `claude/cloud-f-settlements` (from `claude/cloud-d-pads` + `claude/cloud-d-plan`, integration `aa8059c2`).
Brief: `docs/cloud/CLOUD_BRIEF_F.md`. Region stays off by default (`REALM_REGION=1` or `opts.region`).

## 1. What I found

- **Belorgard** is an authored layout (`ValleySitePlan.compute`, fixed positions and seeds). Region off, every other
  hamlet is that town again on another seed (`valley_world.gd` `world_seed_val + hamlet_idx * 97`).
- **Region on**, the plan's 3 or 4 outlying hamlets are level ground discs (`RegionDesign._setup_pads`, radius 42 to
  80 m) with nothing on them. `RegionSites.plan` places one proof farmstead. Roads (lanes) end at each hamlet's node.
- **The generated hamlet** (`world/hamlet/*`, `scenes/hamlet/*`) builds one dense 1/16 m `VoxelVolume` from a Chronicle
  `SiteDescriptor` in its own scene, with its own Chronicle. Its layout comes from the Chronicle's 256-voxel plot grid;
  it cannot stand on the paged terrain. What carries over: `CottageGrammar` (by culture, biome, wealth),
  `HamletResidents.populate` (one family per dwelling, roles from the plan, culture dress), `HamletSchedule` (trade to
  work site order), `HamletPeople` / `HamletTalk` (a PersonStore and talk over residents).
- **Data that already says how places differ, unused by the valley:** each biome's `settlement` block (`layout_bias`:
  organic, linear_valley, causeway_linear, scattered_crofts, shoreline, camp_ring, valley_spring_line; `economy`
  weights per good; `special_buildings`), each culture's `architecture` and `settlement.layout`, and
  `data/cultures/_settlement_identity.json` (known for, oddity, custom; no GDScript reads it).
- **Chronicle:** `get_settlements()` has `prosperity, unrest, founding_reason, owner, caravans, population, tier` but no
  culture (only the site descriptor has it, as an index into `HamletPlanAdapter.CULTURE_ORDER`). Persons: only
  `get_notables` (residence = settlement id). Prices: `get_settlement_prices(sid)`, keyed by settlement.
- **Craft:** `VoxelCraftJob._grow` calls `grow_structure(kind, seed)` with no culture or biome: every region building
  would be hearthfolk on meadow. The prefab key has no style in it either.

## 2. What is reused, what is new

| Need | From |
|---|---|
| ground, pads, per-block craft, collision, keep-outs | PADS.md section 2 (`RegionSites`); a settlement is several sites |
| buildings | `CottageGrammar` homes, M4/M5 builders for work buildings, `VoxelCraft` props, by culture/biome/wealth |
| trade, form, look | biome `settlement` block, culture `architecture`/`settlement`, `data/world/settlement_rules.json` (new) |
| people | Chronicle notables of the settlement + `HamletResidents`-style households per dwelling; `HamletSchedule` trade order |
| prices | `Chronicle.get_settlement_prices(settlement_id)` |

New: `game/world/settlement/` (planner, profile, cast), `data/world/settlement_rules.json`, tests and a plan-picture tool.
Edited (small, listed in section 6): `region_sites.gd` `plan()` (one call), `voxel_craft_job.gd` (style in the key).

## 3. What a settlement is made from

`SettlementProfile.make(design, hamlet, facts, rules)` (pure, `RealmRng` entity = settlement id or hamlet index):
- **culture**: Chronicle's (facts) else the culture whose `top_biomes` lists the hamlet's biome first, ties by draw.
- **wealth** 0 poor .. 3 rich: tier and population, nudged by Chronicle `prosperity` when known.
- **trade** (one of the economy goods of the biome data): score = biome economy weight x local fit (river near, relief,
  woods, roads meeting, a dungeon site near); the valley's hamlets take trades greedily so no two share one.
- **centre**: from the trade's list in the rules (green, market, quay, mill yard, shrine close, forge yard, timber
  yard, fold), never one another hamlet of the valley already has.
- **pattern** (street shape): from biome `layout_bias` + culture `layout` + number of roads: street, cross, green ring,
  strand, scatter, ring. Form = (pattern, centre); Belorgard's (cross, market) is taken.

`SettlementPlanner.plan(design, hamlet, profile)` -> site plan in PADS terms:
- **streets**: the real roads that end at the hamlet's node, followed inside the hamlet; the pattern adds lanes
  (DIRT or COBBLE pads) through or round the centre.
- **centre**: an open pad of the centre's ground (YARD, FLAG, COBBLE) with its pieces (well, stalls, cross, jetty...).
- **plots** along the frontages: building front door to the street (local +Z), yard behind, field or garden beyond
  for farming trades, lamps every so many metres on the main street, a well per group.
- Building mix: the trade's work buildings first (granary, watermill, smithy, sawmill, fishery...), then homes by
  wealth (croft, cottage, longhouse, townhouse, shop_house); an inn when roads meet.
- Plots are grouped into **sites** of at most 64 m reach (centre site + sectors), each owned by its block (PADS 2).
- Every pad allowed, every footprint clear of roads, river and other footprints; checked in the planner, tested.

**Measured distinctness**: a form signature per settlement (pattern, centre, plot count, mean spacing, street length,
footprint aspect, orientation histogram); a test sweeps seeds and asserts no two settlements of a valley share
(pattern, centre) and every pair differs in signature.

## 4. Steps

1. Planner + rules + plan pictures + tests (this note's section 3). Push one settlement early for the PC to see.
2. Craft by style: culture/biome/wealth into `VoxelCraftJob` and the prefab key (Belorgard's keys unchanged).
3. Settings: `settlement.density` (count, via the plan), size (`settlement.rural_spread`, `max_tier`), culture,
   biome, chaos (`settlement.identity_strength`), start; a test that changes each.
4. People: cast per settlement from notables + households; schedules; prices; talk and rumours. Far ones as numbers.
5. Reasons to go: quest/contract/caravan targets resolved to settlement places; dungeon entrances at plan sites.
6. New Journey at any settlement (Belorgard default, untouched).
7. Interiors: list what is missing first.

## 5. Decisions taken in the lane

- The plan's hamlet pads stay as they are (design ground); settlement pads sit on them and on the slopes round them.
- Without Chronicle facts (no session, tests) the profile comes from the plan alone, so the planner is pure and the same
  on every machine. With a journey, `RegionDesign.settlement_facts` (settlement id -> facts) is filled before setup.

## 6. Shared files edited

| File | Owner | What changed |
|---|---|---|
| `game/world/region/region_sites.gd` `plan()` | D | one call after the farmstead: `design.settlement_recs = SettlementPlanner.plan_all(...)` |
| `game/world/region/region_design.gd` | D | three vars: `settlement_recs`, `settlement_facts`, `settlement_knobs` |
| `game/world/region/region_pager.gd` `prepare()` | D | optional 4th argument `{facts, knobs}` into the design; one log line per settlement |
| `game/scenes/valley/valley_world.gd` (region.prepare line) | PC | passes `SettlementPlanner.journey_inputs(session, plan)` |
| `game/world/grammar/voxel_craft_job.gd` | L-HAMLETS | `style_tag`: a part's optional `style` {culture, biome, wealth} into the key, cache path and grammar ctx; no style = unchanged key, path, shipped copy |
| `game/world/grammar/voxel_craft.gd` `grow_structure` | L-HAMLETS | passes `ctx.wealth` to CottageGrammar when given |
| `game/world/region/tests/test_region_sites.gd` | D | expects one farmstead first of the sites, not exactly one site |

## 7. Settings obeyed (test_settlement_planner)

| Setting | Effect |
|---|---|
| `settlement.density` | 3 or 4 settlements (the plan's hamlet count) |
| `settlement.rural_spread` | plot spacing, street and ring length |
| `settlement.size_distribution` | plot count and street length (many_small 0.75 .. few_large 1.3) |
| `settlement.max_tier` | wealth cap (hamlet 0, village 1, town 2, city and metropolis 3) |
| `settlement.identity_strength` | how much the seed's draws move trades and patterns (0 = only the land decides) |
| culture | the Chronicle's (site descriptor) when a journey has one, else the culture whose home biomes hold the hamlet's |
| biome | the plan's biome at the hamlet (`biomes.*`, `world.climate`); styles every building |

## 8. Something worth the ride

Each settlement gets a landmark from its trade's `landmarks` list (chapel, sacred grove, watchtower, old churchyard),
never one another settlement of the valley has; it takes the first plot by the centre. Its name for talk and the map
is in `names.landmark`.

## 9. People, prices, talk (`settlement_people.gd`, from the helper branch `claude/cloud-f-people`)

`SettlementPeople.cast(rec, seed, notables)`: a household per home, workers for every work building, an innkeeper and a
bed at an inn, a stall per market piece and per selling work building, a day's schedule per resident (home, work,
centre, inn). Chronicle notables of the settlement come first and keep their person id. Names from `HamletPeople`.
`prices_for(rec, chronicle)`: the Chronicle's `get_settlement_prices` when it has them, else the trade and wealth
(`prices` in the rules). `talk(rec, all, seed)`: 4 to 8 lines about the place and its nearest neighbours
(`data/world/settlement_talk.json`). `lod(rec, viewers)`: live near a viewer, else data only (pillar P8).

Found on the way, not fixed (not this lane's file): `HamletPeople._expand` fails on a culture name rule written as one
plain string (goblin_warren `given_f`, imperial `given_f` and `cognomen_*`, wellfolk `family`, hearthfolk `proot_hot`).
`SettlementPeople._name` follows top-level aliases itself; a nested one can still fail inside HamletPeople.

## 10. Reasons to go (`settlement_places.gd`)

`SettlementPlaces.where(design, settlement_id, person_id, notables, hour)`: a Chronicle settlement and person lead to the
person's home door or their place at that hour, else the settlement's centre. `entrance_of(design, plan_site)`: a
dungeon site's entrance mouth. `ValleyWorld.place_of(settlement_id, person_id, hour)` is the world's door to it (new
function, region on only). Every dungeon site of the plan with ground calm enough gets an entrance (`barrow_arch` by
default, `entrances.by_poi` in the rules), turned to its trail.

Wired in section 14 (was: not wired yet, PC files, one call each): the quest board's map pin (`valley_quest_board.gd` `_pin` uses ValleyMap's
4-slot roster), the contract and caravan targets, and the dungeon swap at an entrance's mouth.

## 11. Interiors: what exists, what is missing

- Exists: `CottageGrammar` grows furnished v2 houses (`cottage_interior.gd`: hearth, stairs, furniture by household
  wealth and role), so every settlement house is already furnished inside its own volume. The inn path is
  `RealmLauncher.enter_interior`, which accepts only the Flagon (`FlagonDoor.INTERIOR_ID`) and swaps to the inn scene.
- Missing: (1) a door contract per region building (FlagonDoor is Belorgard's: one door, one interior id), so a
  settlement house's door opens and a walker gets in; whether the house collision leaves the doorway open is checked
  by `test_settlement_build` (way from door to street) but not the inside; (2) an inn interior for a settlement inn
  (the inn scene is the Flagon's cast and room); (3) the bed service (`services` kind bed) has no sleep action behind
  it outside the Flagon. Not built in this pass.

## 12. People as actors and talk (`settlement_crowd.gd`, `settlement_talk.gd`, from the helper branch `claude/cloud-f-actors`)

**What it does.** `SettlementCrowd` (a child of the AiDirector, region on only) keeps every settlement of
`world.region.design.settlement_recs` as data (`SettlementPeople.cast(rec, design.seed_val, notables)`, the Chronicle's
notables filtered by residence). A settlement comes to life while a viewer (every player slot, as `AiDirector._players`)
is within 300 m (`SettlementPeople.lod`; dropped past 340 m); asleep it costs one distance check a frame (P8). Live:
- where a resident is, is a pure function of the clock minute: the schedule's place for the hour (the rule of
  `SettlementPlaces.where`), and after each change of place a walk that leaves 0 to 25 clock minutes after the hour (own
  RealmRng draw) at ValleyResidents' walk speeds (child 1.25, youth 1.52, adult 1.44, elder 1.18 m/s, turned into clock
  minutes by the clock's time scale), along a street graph of the record (street polylines split every 6 m, joins where
  streets meet, the centre, every door and centre piece projected onto its nearest street; Dijkstra once per anchor,
  cached). Same seed and minute, same positions; no per-frame walking state.
- home and inn are indoors (not drawn); work is done 1.6 m in front of the work building's door, facing it; the
  centre is a spot 1.5 to 5 m round the scheduled piece, facing it.
- drawn like Belorgard's residents: the AiDirector's `CrowdRigFactory` (worker-described, one build a frame), the
  settlement's culture and wealth in `NpcAssembler.look_for`, one `CrowdRig` per person on `world.ground_y_at`, the
  `RigAnimator` + `ResidentPoses` walk/stand; tier A 40 m (cap 12, posed every frame), tier B 120 m (cap 16, posed at
  10 Hz), nobody beyond; 3 shadow casters. Per frame: the lod check, a round-robin scan of 16 residents (a full sweep
  re-tiers), the drawn ones. Leaving frees every rig node.

`SettlementTalk` (a `ResidentTalk`, one per local slot under the valley) talks to drawn residents: a PersonStore per
settlement from `HamletPeople.build` over the cast (cast names kept, households bonded as kin, notables'
Chronicle id in `extra[id].chronicle_person`) and a `DialogueService` on it; the settlement's own
`SettlementPeople.talk` lines are said on top: one when the talk opens, two more under "Rumours?". The resident stops
and faces the player while the panel is open, then walks back to where the schedule has them by then.

**Shared files edited.**

| File | Owner | What changed |
|---|---|---|
| `game/ai/ai_director.gd` | AI | `var settlements`; one guarded block in `setup` (only when `world.region.design.settlement_recs` is not empty; option `ai_settlements`); one tick line after residents; `settlements` added to the teardown, `set_characters_visible` and `drawn_mesh_count` lists |
| `game/scenes/valley/living_valley.gd` `action_context_interact` | PC | one `if ... SettlementTalk.interact(self): return` after the ValleyTalk line; returns false at once with no crowd (region off) |

**Gates** (`game/world/settlement/tests/test_settlement_actors.gd`, AiDirector on a stand-in world, seeds 1 and 4):
far viewer 0 live, 0 drawn; viewer at the first settlement at 10:45: seed 1 28 of 34 drawn (tier A 12/12, B 16/16,
shadows 3/3), seed 4 17 of 17; at most 44 residents evaluated and 22 posed in any frame (12 every frame + tier B at
10 Hz); 1.2 to 1.5 ms a frame once the rigs are built (5.3 ms once on a loaded machine) (the test builds them unthreaded: 0.3 s ticks while building);
drawn residents on `ground_y_at`, rig where they are; 03:00 everybody indoors; 10:59 everybody at or walking to their
10:00 place; 64 (seed 1) and 31 (seed 4) walking samples 07:00 to 08:00, none off the streets; a second director on the
same seed gives the same positions at 07:20, 10:30, 18:10; talk opens with a line of that settlement's talk and
"Rumours?" adds 2; the resident is held during talk and released after; leaving frees every rig; a notable keeps
name and Chronicle id in cast and store; region off builds no SettlementCrowd and the hook makes nothing.
`test_settlement_people` passes (19 ok); `test_valley_life` (Belorgard, region off) passes 17 of 17 (19 residents, schedule
mismatches 0, 5 shadow casters, 0 script errors, 0 orphans).
`test_settlement_planner` fails one gate ("1 of 3 dungeon sites have an entrance") with or without this branch (it
touches no planner file).

**Where to photograph them** (seed 1, region on, `REALM_REGION=1`; places from the plan without a journey: check
`world.region.design.settlement_recs[i].pos` if a journey moves them). Camera eye at `world.ground_y_at(x, z) + 1.7`;
heading = yaw with 0 looking to +z and 90 to +x (a Camera3D looking along -z wants rotation.y = heading + 180).

| Settlement (culture) | Hour | Camera x, z | Heading | Looking at x, z | What is there |
|---|---|---|---|---|---|
| `settlement_hamlet_1` (hearthfolk, green) | 10:45 | 50.8, -696.7 | 105 | 59.5, -699.0 | 31 of 34 out round the well and the green |
| `settlement_hamlet_1` | 07:10 | 50.8, -696.7 | 105 | 59.5, -699.0 | people leaving their doors for work |
| `settlement_hamlet_1` | 18:15 | 72.7, -687.0 | 44 | 79.0, -680.6 | evening: a few at the centre, the rest home |
| `settlement_hamlet_2` (hedgefolk, street) | 10:45 | -482.1, -303.5 | 31 | -477.5, -295.8 | the woodcutters' camp, 4 together |
| `settlement_hamlet_3` (imperial, cross) | 10:45 | -182.5, 550.5 | 16 | -179.9, 559.1 | 22 of 27 round the village well |
| `settlement_hamlet_3` | 18:15 | -179.5, 560.1 | 82 | -170.6, 561.3 | evening at the crossroads |

**Not done.** People do not go through a door (indoors means not drawn: section 11's door contract); no props or work
poses per trade (they stand and walk); no barks through the AmbientBarkGate; one shared panel culture ("hearthfolk")
for the dialogue panel's frame; the scan's clock-minute walk assumes the clock's own time scale (follow mode with a
sky running at another speed makes walks shorter or longer in real seconds, never off the street).

## 13. Shops, beds and the start (`settlement_services.gd`, helper branch `claude/cloud-f-services`)

`SettlementServices` (game/world/settlement/settlement_services.gd), region on only:
- **Stalls**: every stall of the cast (`SettlementPeople.cast`: a market piece, or a selling work building's door) is an
  interactable at its world spot (piece position at the settlement's ground, or the building's door at its level).
  The interact key within `services.reach_m` (3 m) opens the shared interaction card (`InteractionCardPresenter`,
  as Belorgard's stall card in `ValleyDeedsPresenter.open_stall`): a buy row per stall good, a sell row per market good
  the slot carries, at that settlement's prices (`SettlementPeople.prices_for(rec, chronicle)`: the Chronicle's
  `get_settlement_prices` when the journey has them, else trade and wealth). No second shop page.
- **Trade path**: `ValleySurfaces` was keyed to Belorgard's one `market`. The smallest settlement-aware variant:
  `ValleySurfaces.markets` (market id = settlement record id -> name, merchant purse, stock, price multipliers),
  `open_market()` (stock and purse set once, prices refreshed on every open), and an optional `market` arg on the
  canonical `&"buy"` / `&"sell"` (no arg = Belorgard's market, unchanged). Trades are submitted per slot through the
  surfaces' CommandBus like `buy_grain`, then `ValleyPurse.reconcile` and `ValleyDeeds.reconcile_purse`.
- **Beds**: an inn (service kind `bed`, at the inn's door) opens an inn card; "take a bed" registers the inn in
  `ValleySurfaces.inns` at its rate (`price_hint` by wealth from the cast x the mean of the place's price multipliers),
  submits `&"rent_room"` + `&"rest"` (8 h, `services.rest_hours`), then `ValleyOrientation.after_rest` runs the living
  clock to morning and the sleep autosave is requested, as `action_rest_tavern` does for the Flagon. No inn, no bed.
- Saves: `markets` and `inns` ride in `ValleySurfaces.to_dict` only when non-empty, so with the region off the
  surfaces save (and every Belorgard digest) is byte-identical.
- Tunables: `services` in `data/world/settlement_rules.json` (reach, first stock of own and other goods, merchant purse
  by wealth, rest hours, sell rows on the card).

**Start**: New Journey's `start.place` (`ValleyWorld.start_place`, already wired) is gated by `test_settlement_start`.
Found: `start.place` is not a knob in `data/config/schema.json`, so `GameSession.create_world` rejects it as an unknown
knob; the New Journey screen cannot set it until the knob is added there (not done here: schema is shared with the
native Chronicle). Found: on a winding road the planner's arrival (measured along the road) can lie inside the
settlement's disc (seeds 1 and 2, hamlet_1: 40 m from the centre, radius 52 m); `test_settlement_places` fails on this.

Shared files edited:

| File | Owner | What changed |
|---|---|---|
| `game/scenes/valley/living_valley.gd` `action_context_interact` | PC | one line before the Flagon door: `SettlementServices.interact(self, pos)` |
| `game/surfaces/valley_surfaces.gd` | M4 | `markets`, `inns`, `open_market`, `open_inn`, `market_of`, `room_rate`; optional `market` arg on buy/sell; `buy_price`/`sell_price` take an optional market id; rent_room charges a registered inn's rate; both saved only when non-empty |
| `data/world/settlement_rules.json` | F | `services` block |

Gates (headless, Godot 4.8-beta5): `test_settlement_services` PASS (seeds 1 and 2: every settlement has a stall with
goods cheaper than Belorgard's, e.g. seed 1 timber 9 cp / Belorgard 12, fish 12 / 16, grain 10 / 12; no two price
tables alike; a buy moves coin, stall stock and the slot's goods and leaves Belorgard's stock; selling back pays; the
market saves and restores; the key opens the card at the stall and does nothing 40 m away or with the region off; the
surfaces save has no markets or inns with the region off). The plans of seeds 1 and 2 have no inn (the planner puts one
only where 2 roads meet, and every hamlet of these plans has 1), so the bed is gated on each settlement with its first
home made its inn: a night costs 5, 5 and 3 cp (Flagon 12), 8 h pass, rested; too poor, nothing happens; 5 m away
nothing. `test_settlement_start` PASS (seeds 1 and 2: "" / "hub" / unknown -> Belorgard; each hamlet_N and "any" ->
its road, on its ground, the same every time; changing the setting on the live session changes the answer; region off
ignores it). Not covered headless: the card through the real HUD orchestrator, the full LivingValley key path, and a
two-player sleep (the rest then waits for agreement, as the Flagon's does).

Camera places for the PC lead (region on, seed 1, `REALM_REGION=1`, hour 10):
- **Stall** (`settlement_hamlet_1_s0`, the timber yard's sawmill door, settlement_hamlet_1): camera at x 618.5,
  z -285.0, y 37.2 (1.7 m over the ground), yaw 180 (looking south, +Z), at the door x 618.5 z -278.0.
- **Inn**: none on seed 1's plan (no hamlet has two roads), so there is no inn to photograph; with a plan where roads
  meet the inn's door is `points_of(design)` kind `bed`.

## 14. Reasons to go, wired (`settlement_reasons.gd`, `settlement_entrances.gd`, from the helper branch `claude/cloud-f-reasons`)

**What is built.** Region on only; region off nothing below runs (no bind, no node, the same pins and digests).

- `SettlementReasons.bind(session, world)`: `ValleyWorld.build_valley` says it is the session's country (a weak ref
  in a session meta; region off it unbinds). Every answer is read when asked; nothing is stored or saved.
- **Pins and waypoint.** A quest (Chronicle or M5), a contract, a caravan escort or a deed whose settlement is one of
  the region's outlying settlements is pinned at `ValleyWorld.place_of(settlement, person, hour)`: the giver's (quest)
  or issuer's (contract) spot at the Chronicle's hour (its ticks are clock minutes), else the centre. The pin's `pos`
  is world x, z in metres (OrientationLine's convention); the 4-slot roster encoding (hamlet index, n) stays for
  everything else. The roster is not changed: its `hamlet_by_settlement` knows none of the 3 outlying settlements on
  seeds 1 and 2, so the pins go round it. `SettlementReasons.waypoint(session, slot)` is the slot's pinned quest's
  place now (the giver walks through the day); nothing draws it yet (see below).
- **Results show there**, through what exists: the notice board's proclamations (quest closed, failed, moot) and the
  slot's PlayerQuestLog rumours of that settlement (deeds already write one; a closed contract writes one,
  `rumor_id` `contract_<id>_<status>`) are its news (`news_for`, newest first, at most 3); the first resident talked
  to there after says the newest unsaid one before the place's own line (`SettlementTalk._news`, `kind` "news").
  Prices: a deed at the settlement goes through the Chronicle, and `SettlementPeople.prices_for` (its stalls) reads
  them. The pin's label says how it ended ("Settled:", "Too late:", "Hushed:").
- **Caravans.** Escort start pins where the caravan is bound; escort done and a plundered raid are deeds at the
  destination when it is an outlying settlement (journal, pin, rumour there); otherwise as before.
- **Entrances.** `SettlementEntrances.interact(valley, pos)`: within 3.5 m (and 4 m of height) of an entrance's mouth
  the interact key goes through `action_toggle_dungeon`, the portal's own door, into the barrow (slot 0: the only
  dungeon built). The way out (`way_back`) sets the player down 1.5 m out of that mouth, away from the arch; any other
  interact outside forgets the mouth, so Belorgard's portal still comes out at the portal. Per local slot (one node
  under the valley, keyed by slot); not saved: a load inside after a mouth comes out at the portal.
- Fixed on the way: `SettlementPlanner.facts_from` stopped at `String(founding_reason)` (an int) with a real
  Chronicle, so a journey's settlements never got the Chronicle's culture or prosperity; now `str()`.

**Shared files edited** (each a line or two, inside the named function).

| File | Owner | Function | What changed |
|---|---|---|---|
| `game/scenes/valley/living_valley.gd` | PC | `action_context_interact` | `if not _in_dungeon and SettlementEntrances.interact(self, pos): return` after the SettlementTalk line |
| | PC | `action_toggle_dungeon` | the way out teleports to `SettlementEntrances.way_back(self, <the portal point as before>)` |
| `game/scenes/valley/valley_world.gd` | PC | `build_valley` | `SettlementReasons.bind(session, self if region != null else null)` after `hamlet_places` |
| `game/scenes/valley/valley_quest_board.gd` | PC | `_pin`, `accept` | `_pin` takes an optional person and first tries `SettlementReasons.pin`; `accept` passes the quest's `giver_id` |
| `game/scenes/valley/valley_session.gd` | PC | `perform_deed` | the deed pin's `pos` through `SettlementReasons.pin_pos(self, sid, <old pos>)` |
| `game/scenes/valley/valley_caravan_parties.gd` | PC | `begin_escort`, `_finish_escort`, `raid` | pin the destination; the deed's `settlement_id` = destination when outlying |
| `game/ui/world_hud_orchestrator.gd` | PC | `_on_notice_board_command_requested` | `SettlementReasons.on_contract(_valley_session_ref, sl, rumour_engine, op_name, cid)` after the op |
| `game/world/settlement/settlement_talk.gd` | F | `_decorate`, new `_news` | the news line on opening |
| `game/world/settlement/settlement_planner.gd` | F | `facts_from` | `str()` for `founding_reason` |

**Gates** (`game/world/settlement/tests/test_settlement_reasons.gd`; P and E on seeds 1 and 2, L on seed 1; 49 ok):
- P: 3 outlying settlements per seed stand for Chronicle settlements, the roster knows 0 of them; a settlement alone
  leads to its centre, the same as `place_of`; 19 (seed 1) and 22 (seed 2) Chronicle notables lead to their spot for the
  hour (6 each are elsewhere at 09:00 than at 03:00); seed 2: a board quest of an outlying settlement is pinned at its
  giver's spot (200, -740) and the pinned quest's waypoint is that spot (seed 1 posts none there: the board's `_pin` is
  gated directly); `_pin` pins the centre, not the roster slot; a closed quest is the settlement's news; the accepted
  quest failing pins "Too late: ..." there; a deed there is pinned there, moves 2 (seed 1) and 3 (seed 2) of its 8
  Chronicle prices and is its newest news; seed 2: escorting caravan bound for an outlying settlement pins its
  destination (540, -160), and done, is pinned and heard there (seed 1 has no caravan bound there that day); a contract
  there (made there when none is synthesized there) is pinned at its issuer's spot when taken, "Hushed: ..." when
  covered up, heard there, pinned once when told twice; a resident there opens with the news line.
- O (region off): nothing bound; the board pins (hamlet index, 100 + n) as before; `pin_pos` returns the old pos;
  no pin, news or waypoint; the entrance hook makes no node and the way out is the portal.
- E: 1 of 1 entrances per seed (the plan's other dungeon sites are too rough for one): in at the mouth, out 1.5 m past
  it; 8 m away the key does not go in; through Belorgard's portal the way out is the portal even after a mouth.
- L (the whole Living Valley, region on, seed 1): the player set down at `entrance_site_1`'s mouth (held 0.8 s once the
  site prefabs have grown, 64 s after the valley is up headless); the interact key enters the barrow (in_dungeon); the
  way out sets him down 1.5 m from that mouth (held 0.7 s, no rescue); Belorgard's portal still in and out at the portal.
- Rerun: `test_settlement_places` PASS (8 ok), `test_settlement_planner` PASS (now also "1 of 3 dungeon sites have an
  entrance"), `test_settlement_actors` PASS (37, talk path touched), `test_valley_quest_board` PASS (24 checks, region off: the
  board's pins unchanged). The test ends with the engine's leak notes of the freed Living Valley (55 objects, 38 bodies).

**Where to photograph** (seed 1, region on, `REALM_REGION=1`, a new journey: these come from the journey's plan;
camera eye at `world.ground_y_at(x, z) + 1.7`, heading as in section 12).

| What | Hour | Camera x, z | Heading | Looking at x, z | What is there |
|---|---|---|---|---|---|
| a pin's place: settlement `hamlet_1` (Fenunmere, fenfolk, timber) centre | 10:45 | -335.0, -510.0 | 124 | -320.0, -520.0 | where a quest, deed or contract there is pinned; its people say the news |
| a contract issuer's spot in `hamlet_1` (made-there contract, seed 1) | 00:00 | -335.0, -505.0 | 220 | -346.0, -518.0 | the issuer's pin (their door at that hour) |
| entrance `entrance_site_1` (haunted_manor arch) | 10:00 | 782.0, 120.0 | 90 | 800.0, 120.0 | the arch; the mouth at 791, 120 (y 43.5); E there enters the barrow, the way out stands at 789.5, 120 |

**Not done, and why.**
- Nothing draws `map_pins` (ValleySurfaces keeps them and the save carries them; no map screen or HUD reads them), and
  there is no waypoint marker in the HUD: `waypoint()` is ready for the PC lane's compass or map (one call).
- The ValleyMap roster stays 4 slots (its caravan dots use its own 2 km layout); pins go round it instead of
  changing it, which kept the PC's map file untouched.
- Every entrance leads into the one barrow built (dungeon slot 0); a dungeon per entrance (slots 1+) needs the
  dungeon build per slot. The mouth gone in by is not saved.
- A held arrival at a site's block in the first ~64 s after load (headless) times out to the nearest live ground: the
  block waits for every site prefab to grow (`RegionPager._warm_task`). Pager behaviour (D's lane), seen by L.
- The exit toast still says "Returned to <hamlet> Valley Hamlet" (Belorgard's text) at a mouth.

## 15. Animals (`settlement_animals.gd`, `data/world/settlement_animals.json`, from the helper branch `claude/cloud-f-animals`)

**What is built.** Region on only. Every outlying settlement has the tame animals its trade, centre and buildings call
for, drawn and living by the same creature kit and the same `YardAnimals` as Belorgard and its farm.
- **From data.** `data/world/settlement_animals.json` `rules`, taken in order: `when` (trade, centre, pattern, a
  building type the place has, wealth_min) picks the rules that apply; `pen` says where the animals are kept: round a
  centre piece (sheep inside the `shepherd_fold`, hens round the green's `tree_ring`, a mule at the `hay_wagon`, a
  horse at the forge yard's `hitching_rail`; offsets and things to keep clear of in the piece's own frame, the centre's
  quarter turn recovered from the record by `SettlementAnimals.centre_rot`), in a field (oxen of a grain place, wool
  sheep), on the centre (the village dog), or `behind`/`beside` a building named by type or role (horses and a mule
  beside the inn, oxen behind the granary, mules behind the sawmill or mine head, a horse beside the smithy, cats
  beside the fishery and granary, pigs, goats, hens, a cockerel and a cat behind or beside homes, in an order of the
  seed's). Habits are Belorgard's (`data/ai/yard_animals.json`) or the file's own (`like` one there and change a few:
  `stable` for horses and mules, pen versions of flock and cattle that are not kept to grass).
- **The plan** `SettlementAnimals.plan(rec, seed)` is pure (record, data, RealmRng stream `MON_BESTIARY`, entity
  `entity_base` x 100000 + the settlement id's hash): flocks `{id, rule, species, n, coats, at, radius_m, habit, pen}`.
  A pen is kept only where it is clear (`_pen_clear`: its middle and 7 of 8 points two thirds out are off every
  building footprint grown 0.35 m, every street, every centre piece and lamp, and it does not touch another pen);
  the fold, a walled pen, may stand on a road that runs through it (`streets_ok`). Seed 1: fish 16 animals, 7 species
  (cats, hens, cockerel, dog, horses, a mule, pigs); timber 15, 7 (mules, horse, goats, pig, hens, cat, dog); grain 19,
  8 (5 oxen, horses, a mule, cats, pig, hens, cockerel, dog). Seed 2: cloth 24, 7 (11 sheep in the fold and a field).
- **Live with their settlement.** `SettlementAnimals` (a child of the AiDirector) follows the `SettlementCrowd`'s live
  flag of each settlement (without a crowd, `SettlementPeople.lod` with the crowd's 300/340 m); asleep it costs one
  flag read a frame and has no node. Of the live settlements, only the `caps.settlements_with_animals` (2) nearest a
  viewer (every player slot, AiDirector's threat rows; ties by index) have their animals; one settlement's animals
  are built a frame (one `YardAnimals` named `Animals_<id>`, flocks at their pens). Leaving frees every node.
- **In their pens.** The flocks are fenced (`"ring": true`: a hard circle at the flock's radius; `pen` in YardAnimals is the name of a fenced rectangle): YardAnimals' walks, flights and a dog's greeting stop at
  the fence; the record's walls, centre pieces, lamps and the pens' own `avoid` circles are its keep-out; the trees
  round the settlement come from the overworld's 32 m cells over it (not every tree of the world). Animals stand on
  `world.ground_y_at` and settle with level feet (`CreatureGround.settle`), like Belorgard's.
- **Caps.** At most 24 animals and 8 species (one `CreatureCrowd` draw call each, plus shadow passes for the species
  within their `shadow_m`) a settlement; at most 2 settlements with animals: at most 48 animals and 16 draw calls
  over all (view budget 350). Measured: 5 to 8 crowds drawn at a settlement.

**Shared files edited.**

| File | Owner | What changed |
|---|---|---|
| `game/ai/yard_animals.gd` | creatures | `setup` reads opts `flocks` (placed at `at`, no landmark), `habits` (merged over a copy of the doc), `keep_out` (Callable), `trunks`; `settlement` (the pens of the doc are built only for the doc's own settlement); `Beast.ring` (flock key `ring`); `_in_pen` checked in `_level`, `_can_go` and the greeting step; `_open` asks `keep_out`; the home does not drift after a flight when penned. Without the opts nothing changes (Belorgard's flocks, draws and digests as before). |
| `game/ai/ai_director.gd` | AI | `var settlement_animals`; one guarded block in `setup` after the crowd's (region design with settlements, option `ai_settlement_animals`, default `ai_yard`); one tick line after the yard; added to the teardown (before the crowd), `set_characters_visible` and `drawn_mesh_count` |

**Gates** (`game/world/settlement/tests/test_settlement_animals.gd`, AiDirector on a stand-in world, seeds 1 and 2;
40 of 40): every flock from a rule whose `when` the settlement meets; the 3 settlements of each seed (fish, timber,
grain; cloth, grain, timber) have 3 different animal sets; every one has animals within 24 / 8 species; the fold and
cloth place has sheep, every inn horses or a mule, every grain place oxen; far viewer: 0 animals, 0 drawn, no node;
the viewer at each settlement, then circling the centre at 9 m for 8 s: all planned animals stand (16/16, 15/15,
19/19; 24/24, 20/20, 15/15), inside their pens (worst 0.00 m past the fence), out of the walls, on `ground_y_at`
within 0.01 m, at most 8 crowds drawn; two directors on the same seed and frames: the same plan and the same animals
in the same places; a viewer in each of the 3 settlements: 3 live, 2 with animals, 31 (seed 1) / 44 (seed 2) animals,
13 / 15 crowds drawn (cap 16); a tick of only the animals 0.30 / 0.72 ms mean, 0.60 / 1.06 ms slowest, waking a
settlement's animals 2.8 / 5.2 ms once; the viewer leaves: 0 animals, no node; region off: no SettlementAnimals.
Rerun: `test_settlement_actors` PASS (36 gates, unchanged: it turns `ai_yard` off, so it builds no animals),
`test_valley_life` 17 of 17 (Belorgard, region off), `test_yard_animals` 13 of 13 (Belorgard's 35 animals, the real
Living Valley). The load digest probe was not rerun: no world, terrain or planner file is touched.

**Live check** (the whole Living Valley, region on, seed 1, a new journey, AI drawn as in `test_valley_life`, the
player set down at each settlement's centre at 10:30, 6 s later; a throwaway script, not kept): `hamlet_1` (timber)
18 of 18 planned animals, 8 crowds drawn; `hamlet_2` (grain) 18 of 18, 6 crowds (9 animals within their draw
distance); `hamlet_3` (fish) 15 of 15, 7 crowds; every one inside its pen and on `ground_y_at`, 0 script errors.

**Where to photograph them** (seed 1, region on, `REALM_REGION=1`, a new journey: the places of section 14, from the
journey's plan; camera eye at `world.ground_y_at(x, z) + 1.7`, heading as in section 12; animals sleep 20:30 to 05:30).

| Settlement (trade, centre) | Hour | Camera x, z | Heading | Looking at x, z | What is there |
|---|---|---|---|---|---|
| `settlement_hamlet_1` (timber, timber yard; centre -320, -520) | 10:30 | -297.1, -488.0 | 270 | -306.4, -488.0 | two horses beside the inn |
| `settlement_hamlet_1` | 10:30 | -324.8, -478.8 | 240 | -333.0, -483.5 | the sawmill's two mules |
| `settlement_hamlet_1` | 10:30 | -338.3, -525.2 | 270 | -347.5, -525.2 | goats behind a home, pigs beyond |
| `settlement_hamlet_2` (grain, green; centre 620, -240) | 10:30 | 659.0, -240.6 | 270 | 648.5, -240.6 | oxen behind the granary |
| `settlement_hamlet_2` | 10:30 | 670.5, -234.0 | 270 | 660.5, -234.0 | oxen in a field |
| `settlement_hamlet_3` (fish, well square; centre 100, -720) | 10:30 | 142.3, -716.5 | 270 | 133.1, -716.5 | two horses beside the inn |
| `settlement_hamlet_3` | 10:30 | 111.5, -751.0 | 270 | 102.0, -751.0 | three cats beside the fishery |
| `settlement_hamlet_3` | 10:30 | 110.0, -680.2 | 270 | 101.0, -680.2 | hens behind a cottage |

**Not done, and why.**
- No fences or hurdles are built round the yards: a pen is an invisible fence (the planner's yard props stand where
  they stand; building fences is a planner change, not this lane's). The fold is the only walled pen.
- No stable building: the inn's horses stand beside it; the planner has no stable type yet.
- A settlement whose cap is reached drops its later rules (seed 2's cloth place has no cockerel); the order of the
  rules in the data is the priority.
- No voices (Belorgard's tame animals have none either); a mule carries no pack outfit.
- Not photographed (headless only here); the camera places are from the journey's plan and the live check.

## 16. Interiors: the plan (step 7, helper branch `claude/cloud-f-interiors`)

Checked in code against section 11 (2026-12, on `7e26e35d`):
- Homes (`cottage`, `croft`, `longhouse`, `townhouse`, `shop_house`) grow through `VoxelCraft.grow_structure` ->
  `CottageGrammar.plan_for` (unknown types fall back to `cottage`) -> `CottageGrammar.prefab` -> `CottageBuilder`, the
  v2 path: `cottage_interior.gd` furnishes by household wealth and role, and `_v2_openings` stands the front leaf
  open 90 degrees into the room, so the doorway is empty voxels (2.0 m high, `_bay - 4` >= 12 voxels = 0.75 m wide).
  The door is on the plan's front wall (local +Z, `anchors.doors[0]`), but in its own bay, not at the front's centre.
- Work buildings and the inn (`tavern`) are the M4/M5 builders (`grow_structure` `m: 1`): v2 doorways open too
  (`M4StructureBuilder` `_v2` cells "door"/"open" are 0); `meta.door` = `door_world_pos`, `finish_structure` gives
  `pf.door` in prefab space. The facing is not kept.
- Collision: `finish_structure` gives `col` = `VoxelVolume.build_collision` of the whole volume (walls, floor, stairs,
  furniture) + `solid_slices`; `RegionSites.build` puts every part's faces into the site's one static body. Nothing
  closes the doorway. Light and sight: the voxel mesh has its inside faces; a cottage prefab carries one warm omni at
  (0, 1.4, 0), range 6.5 m, fading at `VoxelOverworld.LIGHT_FADE_M` (46 m); an M4 building its builder's lights.
- The planner's `building.door` is `pos + turn(rot, (0, half.y))` from the rules' footprint: the front's centre on the
  footprint edge, not the grown doorway (off by up to a few bays, and the real front wall stands where the prefab's
  bbox puts it).
- `RealmLauncher.enter_interior` returns `unknown_interior` for anything but `FlagonDoor.INTERIOR_ID`; the inn scene
  (`InnEvening`) is the Flagon's room, builder and cast (Marta and her patrons by key); `apply_session_config` keeps
  only `interior`, `minute` and `local_place` of a door entry.
- The settlement inn's bed is `SettlementServices` (card at the planner door, `rent_room` + `rest`): it needs no
  interior. `SettlementCrowd._spot` makes home and inn "indoors" at the planner door: a resident walks to that point
  on the street side and stops being drawn.

**(a) A door contract per region building.** Exists: the planner door (a point) and the cast (households, keeper,
workers, schedules). Missing: the real doorway, its facing, what is behind it, and when it is open.
Smallest path: `SettlementDoors` (F, new, `game/world/settlement/settlement_doors.gd`), pure over the record and the
cast: per building {id, settlement, role, kind (house | inn | work | landmark), door (world, at the floor), out_dir,
yaw_out, outside (a step out), inside (a step in), width, height, floor_y, source = "prefab" | "plan"} and
`open_at(door, hour, who)` by role and hour from the cast and `doors` in `settlement_rules.json` (a home is open
while one of its household is scheduled home and awake, locked at night to anyone else; an inn while its keeper is
scheduled at the inn; a work building while one of its workers is at work; always open to the household or keeper).
The doorway comes from the grown prefab when the region's kit has it (`RegionPager.sites_kit` prefab, read without
growing), else the planner door. Hook: `VoxelCraft.grow_structure` / `finish_structure` keep the cottage's front door
anchor (`meta.front_door`, `pf.front_door`: a new key, so Belorgard's `door`, meshes and collision are untouched).

**(b) Walking into a settlement house's own volume.** Exists: the open doorway, the furnished inside, its collision,
its light. Missing: proof that a body gets in (the plinth, the doorstep and the 0.75 m doorway against the 0.28 m
capsule), and a way for the world to say "inside" (prompt, residents). Smallest path: no new geometry; a headless
gate that grows a home and the inn as the region does (same part, style and transform), stands them on a flat
ground at the plot's level and walks `RigActor` (the player's body and step-up) from the street side through the
contract's doorway onto the inside floor. Residents: `SettlementCrowd._spot` takes the contract's inside point and
doorway for home and inn, so a resident walks up to the door, through it and is hidden inside (F's file).
Not needed for this: the pager or `voxel_overworld.gd` (D); a region house is walked into in the paged world.

**(c) A settlement inn's interior.** Two ways: walk into the tavern's own grown volume (as (b); the bed stays the
card), or reuse the inn scene. The inn scene is the PC's (`game/scenes/launcher.gd`, `game/scenes/inn/*`) and is the
Flagon in every line (its builder, Marta's strongroom, the patrons by key, `ARRIVE_FLAGON` back at Belorgard's door).
What the PC must change to reuse it, written here and not done in F's files:
1. `RealmLauncher.enter_interior`: accept `interior_id` starting `settlement_inn:` (the door contract's id
   `settlement_inn:<rec id>:<building id>`) besides `FlagonDoor.INTERIOR_ID`; keep `opts.door` (the contract) in
   `active_interior`.
2. `RealmLauncher.leave_interior`: `arrive_at` = the contract's id; `FlagonDoor.after_world_ready` (or a sibling)
   stands the player at that contract's `outside`, `yaw_out` (`SettlementDoors.find(design, id)`), not the Flagon's.
3. `InnEvening.apply_session_config`: keep `opts.cast` (`SettlementDoors.inn_cast(rec, seed)`: keeper name, culture,
   wealth, the residents scheduled at the inn at that hour, the bed's rate) and replace Marta and the patrons by
   it; skip the Flagon's own story pieces (strongroom, trader, prisoner, goblin priest) when the id is not the Flagon.
4. A `prompt_for` / `try_interact` line in `LivingValley.action_context_interact` and `ValleyHud` for a settlement
   inn's door (F would give `SettlementDoors.interact(valley, pos)`).
Until then a settlement inn is walked into (b) and its bed is the card.

**Owners.** F: `game/world/settlement/*`, `data/world/settlement_rules.json`, this note. Hooks (function-scoped,
listed when made): `game/world/grammar/voxel_craft.gd` `grow_structure`, `finish_structure` (L-HAMLETS; F has edited
it before). Not touched: `game/rig`, `game/combat`, `game/ui`, `living_valley.gd`, the inn (PC); the kernel,
`region_pager.gd`, `voxel_overworld.gd`, `region_sites.gd` (D).

### 16.1 Built: the door contract and walking in ((a) and (b))

- `SettlementDoors` (`game/world/settlement/settlement_doors.gd`, F): `doors_of(design, rec, kit)`, `door_of`,
  `find(design, id)` (building id or `interior_id`), `open_for(door, cast, hour, who)`, `place_at(resident, hour)`,
  `learn(part, pf)` / `known(part, kit)`. The doorway comes from the grown prefab (`source: "prefab"`, `walk_in` for
  house and inn); before its prefab is known, the planner's door (`source: "plan"`, no walk-in). The kit is only
  read (`RegionSites._prefabs` under its own mutex); nothing grows on the caller's thread.
- Open or locked (`doors` in `data/world/settlement_rules.json`): the household, the keeper's household and a building's
  workers always; a stranger finds a home open from `day_from` (6) to `night_from` (21) while one of its household is
  scheduled home, an inn while a keeper is scheduled at the inn (06:00 to 21:00 with today's schedules), a work building
  while a worker is at work there, a landmark by day. Nothing in the world asks yet: the PC's interact line would.
- Walking in needs no new geometry: the v2 leaf stands open and the collision of `finish_structure` leaves the doorway
  and the floor walkable; the gate below walks the player's body in.
- Residents (`SettlementCrowd`, F): `_wake` takes the settlement's doors from the region's kit; home and inn spots of a
  building with a known doorway are its threshold (0.3 m out of the door, on the step), and the walk there goes
  street -> the step before the door (`outside`) -> threshold; the resident is last drawn there. From indoors they
  come out the same way. A building whose prefab is not known yet keeps the old planner-door spot.
- The planner's footprints (rules `footprints`) are larger than the grown buildings: its door is 2.3 to 3.9 m in front
  of the real doorway, in the yard (seeds 1 and 2). Stalls and the bed card (`SettlementServices.points_of`) still
  use the planner door; within their 3 m reach of the doorway on most plots, not changed here.

Shared file edited (function-scoped):

| File | Owner | Function | What changed |
|---|---|---|---|
| `game/world/grammar/voxel_craft.gd` | L-HAMLETS | `grow_structure` | cottage path: `meta.front_door` (CottageBuilder `anchors.doors` front: at, w, h); M4/M5 path: `meta.door_n` (the builder's `door_facing`) |
| | | `finish_structure` | `pf.front_door` {at (prefab space, outer face of the front wall, on the sill), w, h} and `pf.door_n` when the meta has them; meshes, collision, lights and `pf.door` unchanged |

**Gates** (`game/world/settlement/tests/test_settlement_doors.gd`, seeds 1 and 2, every settlement part grown as the
region grows it, 44 and 48 parts in 20 and 24 s on 4 cores):
- D: 15 homes and inns a seed, 15 with the prefab's doorway; 15 of 15 face their street; 15 of 15 a clear way at knee
  height from the step to the street (the whole settlement's craft collision); 15 of 15 doorways open in collision.
- O: 03:00 all locked to a stranger and open to their own; 3 of 3 inns open at 08:00 and 20:00; at 14:00 a home is
  open exactly when one of its household is in (seed 1 and 2: 11 open, 1 shut); `night_from` 23 opens 12 of 12 homes
  at 22:00 whose household is in.
- W: `RigActor` (the player's body, step-up on) walks from the step through 15 of 15 doorways a seed and stands on
  the floor, 0.71 m (seed 1) / 0.91 m (seed 2) or more past the door plane, 0.01 m off the floor line, within 105 frames.
- C: 28 (seed 1) / 36 (seed 2) of the first settlement's home and inn spots are thresholds; 12 / 18 of 12 / 18 walks
  there pass the step last; 03:00 everyone indoors.
- R: region off, no doors and no settlement crowd.
- Belorgard (region off): `tools/perf/load_digest_probe.gd`, headless, cold (`REALM_NO_FIELD_CACHE=1`), base
  `7e26e35d` against this branch: all 11 lines equal (collision, heightmap, dungeon, field, design, grid, records,
  mesh, tree, world, ALL `72e70338b79e3118`).
- Rerun: `test_settlement_build` PASS (hamlet_1: 18 parts drawn, a roof over all, 0 doors blocked, 45 draw calls, no
  error), `test_settlement_services` PASS (106 ok), `test_settlement_actors` PASS (37; the stand-in world has no kit and
  learns no doorway, so it runs the planner-door path as before).

**Left for later.** (c) the settlement inn through the inn scene: the PC's four changes above. A prompt or interact
line at a settlement door (`living_valley.gd`, `ValleyHud`: PC) that would ask `open_for`; today every doorway is
simply open to walk through whatever the hour (no leaf to shut: the v2 leaf is voxels standing open). Residents are
hidden on the threshold rather than walking about inside (their y is the terrain's, and nothing inside is a place
in their schedule). Stalls and the bed card stay at the planner's door.

## 17. Plan pictures, draw calls, the lead's reading (seed 1, no journey)

Pictures: `docs/slice/b1/frames/settlements_seed1/` (`dump_settlements.gd`; 0.25 m a pixel, 220 m square; `valley.png` 4 m).

| Settlement | Form | Buildings | First impression from the road |
|---|---|---|---|
| hamlet_1 (60, -700) | green ring round a well square, fishery, chapel | 11 | a closed ring of doors round the well; the inn (red) and the fishery (orange) flank the way in |
| hamlet_2 (-480, -300) | one street up the slope, timber yard, grove sanctuary | 6 | a poor timber camp strung along a track; two longhouses stand past the level disc on the hill |
| hamlet_3 (-180, 560) | cross round a green, granary, churchyard, three fields | 10 | the road runs straight in to the green; fields hatched at three corners |

Form distances 3.33, 2.88, 3.03 (no pair shares trade, centre or pattern).

What I would change as level designer (not done yet): hamlet_1's ring is too even (equal steps, equal setbacks: a clock face); its
fishery stands 120 m from the river it lives on; hamlet_2's sanctuary, its thing worth the ride, is not visible from the arrival.

Draw calls, calculated headless with D's counter (`settlement_draw_calls.gd`, seed 1, region on, pager settled at each centre,
eye views, far 400 m): colour pass 119 to 184 in the 27 views, shadows 10 to 93. With SettlementCrowd's cap (28 skinned rigs, 3
shadow casters) the worst view is **212 of 350** (hamlet_1, from its arrival looking in). Calculated, not measured; the PC's
Belorgard measurements ran above D's calculation by the town overhead (DRAW_CALLS.md), which settlements do not have.

Camera places for the PC (seed 1, region on, New Journey without a Chronicle plan: the plan's own hamlets; with a journey
the positions come from the Chronicle's plan, read `region.design.settlement_recs[i].arrival` and `.pos`): stand at each
`arrival` at 10:30 and look at `pos`: hamlet_1 (27, -691) toward (60, -700); hamlet_2 (-464, -268) toward (-480, -300);
hamlet_3 (-190, 527) toward (-180, 560). Then from each centre a full circle at 10:30 and at 19:00 (lamps, people at the inn).

## 18. Inns by variant, house looks, the plot hook (the lead's 01:42 list, items 1 and 2)

**Inns.** `rules.inns` lists the variants: `coaching_inn` (the M4 tavern: two storeys, jettied, wealth 2 and up),
`alehouse` (a CottageGrammar longhouse: long and low, wealth 0 to 1), `inn_house` (a townhouse: tall and narrow, wealth 1
and up), `wayside_inn` (a shop house, any wealth). `SettlementPlanner.inn_variant` gives each settlement one its wealth allows,
not yet taken in the valley while others last, weighted by the seed and by the variant's `trades`. The building stays
`type: "tavern"`, `role: "inn"` (people, doors, beds, animals key on those); what grows is its `model`. Seeds 1 to 8: all four
models stand, no valley repeats one.

**Looks.** A house's look is its walls and roof (CottageGrammar INFILL and ROOF tokens). `SettlementPlanner.looks_for` lists a
place's looks: the biome's own walls and roofs first (data/biomes `settlement.materials.walls`, `roof_styles`), then the
trade's (`rules.looks.by_trade`), paired so that each new look changes both, turned by the seed. Houses take them in turn,
none on more than `looks.max_each` (2) buildings; the models that take one are `looks.models` (CottageGrammar's types; the
M4 work buildings and the coaching inn keep their builders' materials). The look goes in the part's `style.look`, from there
into the grammar ctx (`voxel_craft.gd`, two lines) and the prefab key (`voxel_craft_job.gd style_tag`: appended only when there
is a look). `cottage_grammar.gd plan_for` applies it after every draw, so no draw moves: two lines for the roof (not
terracotta in an alpine biome), two for the walls. Without `ctx.look` nothing changes: Belorgard passes none.
`signature(rec).models` counts `model_key` (model plus look); `test_settlement_looks` holds every settlement of seeds 1 to 8
to 2 of a look, and no two settlements of a valley to one set of looks.

**The plot hook** (`SettlementPlanner.plots_of(rec)`, signature in docs/cloud/STATUS_F.md): per building its plot polygon
(street edge to the back of the yard, counter-clockwise), the rule footprint, the plan door and its 0.5 m cell, the path pad
centres, the yard and field rects, and `keep_free` (house + 0.5 m, a 2 x 2 m apron before the door, each path step, the strip
along the street). Built from fields the planner now stores in each building (`edge`, `front`, `tangent`, `plot_depth`,
`plot_half`, `path`, `path_half_m`, `yard`, `field`, `model`, `look`). Gated in `test_settlement_looks` (every plot holds its
house and door, its path reaches the street, no house stands in another plot's keep_free).

**Shared files edited:** `game/world/grammar/cottage_grammar.gd` (`plan_for`: ctx.look, four lines and a trace),
`voxel_craft.gd` (`grow_structure`: ctx.look into the grammar ctx), `voxel_craft_job.gd` (`style_tag`: the look appended).

**The Fenothas inn threshold (item 3).** Probed headless (the grown coaching inn, voxels along the line in from its door):
nothing stands from 0.6 m outside the door to 2.4 m inside it at any height a walker meets; there the first table's bench
begins (2.4 to 2.7 m, 0.8 m high), the table follows (2.9 to 3.8 m). The walker aimed at a point 2 m past the inside step,
3.05 m in: inside that table. So the sill and steps were not the fault. `settlement_walk.gd` now aims 0.8 m past the inside step
(about 1.9 m in) and passes only within 0.6 m of it. The longhouse inn is clear 4.5 m in; the townhouse and shop-house inns
have a rug (one voxel) from 2.2 m and a wall 3.9 m in. Not run in play here (no GPU).

## 19. First impressions: water work by the water, a landmark everywhere, open views from the arrival

**Water work.** A trade's `work_by_water` (data: `fish` -> `fishery`) waits for a frontage near the river: the planner
first finds the street point nearest the river (`RegionPlan.river_at`, every 4 m of every street), and while the work
waits a plot farther than that plus `plots.water_slack_m` (18 m) takes a home instead; when only the work's room is left,
such a frontage stays empty. After `plots.water_patience` (60) tries it takes the next plot. Seeds 1 to 8, the three
fisheries: 90 m (unchanged), 157 -> 126 m, 134 -> 94 m from the river; each nearer it than its settlement's centre.

**A landmark for every settlement.** When a trade's own landmarks are all taken in the valley, the settlement takes the
first landmark of any trade not yet there (seed 8: the cloth hamlet had none, now a chapel).

**Open views.** The arrival (where the road brings a traveller in, `rec.arrival`) depends only on the plan's roads and the
streets, so it is computed before the plots (`_arrival`, the same code as before). Once the landmark and the inn stand, no
later plot may cross the line from the arrival to either, `plots.sight_m` (4 m) wide times `rural_spread`; a home simply
skips that frontage, a work building after 12 tries no longer waits. `tools/landmark_sight.gd` measures it (eye 1.7 m over
the arrival, a point 4 m over the building's floor, the ground with its pads and every other building as a 5 m box):

| seeds 1 to 8, 24 settlements | before | after |
|---|---|---|
| landmark seen from the arrival | 19 | 24 |
| inn seen from the arrival | 20 | 24 |

**Dungeon toasts.** `SettlementEntrances.enter_line` / `out_line`: "Entered the Barrow near Draunbrook", "Came out at
the ... near ..." (the POI's name from `data/biomes/_pois.json`, the nearest settlement of the region). Belorgard's portal
keeps its own lines. Every entrance still leads into the one barrow (slot 0) until the dungeon roster is wired
(`docs/slice/dungeon-roster/PROPOSAL.md`, the lead's decisions).

## 20. Above the hamlet: villages of a plan, towns, cities, capitals (`settlement_town.gd`, the lead's 10:38 ask)

What the Chronicle hands (docs/prod/worldgen/RECORDS.md section 2, read through the worldgen lane's bridge): `plan.tier_name`,
`kind_id`, `layout`, `walls {type, rings, gates}`, `districts`, `quarters`, `structures`. A classic world has none of it: the
region plan's `tier` index (0 hamlet, 1 village, 2 town, 3 city, 4 metropolis) stands in, and the layer starts only at
`tiers.classic_from` ("town"), so every hamlet and village of a classic world is planned exactly as before.

The layer, in `plan_one`'s order (all data in `data/world/settlement_rules.json` "tiers": `common`, then the tier's own keys):

1. **Size and reach.** A plan's homes come from its households (`PLAN_HOMES`, the bridge); a classic town takes the middle of
   its tier's range times the size setting. The streets reach `tiers.<tier>.reach_m` (village 55, town 75, city 95,
   metropolis and capital 110 m), times `rural_spread` and size.
2. **Layout.** The plan's own `layout` (through settlements.json `layout_aliases`), else the kind's layout weights times the
   culture's (`cultures/<id>.json` settlement.layout): imperial draws grid, hearthfolk organic, fenfolk linear, wellfolk
   compact (built as a grid), steppe and canopy rings (built radial). `tiers.net_of` maps each layout to one of four networks.
3. **Streets.** The real roads stay the main streets. `organic`: a lane branches off each street at uneven steps, on
   alternate sides, leaning, with one bend. `grid`: lanes every `block_m` on two world axes (the craft turns in quarter
   turns, so a grid town's houses all square to it), the square left open. `radial`: spokes from the square (the roads are
   some of them) and rings at `rings_frac` of the reach. `linear`: one spine, a back lane on each side, cross lanes to them.
   Water cuts every lane. A town's square is `square_m` wide.
4. **Density and growth.** Plot spacing, setback and the gap between plots scale by distance from the centre (`dense`:
   [spacing, setback] at the square and at the edge; `gap_m` likewise, times `rural_spread`): rows round the market,
   houses apart at the edge. A town grows from its heart: the plot loop takes the open frontage nearest the centre (or,
   for work that wants a district, nearest that district's anchor), walks its streets again a quarter step on for the
   gaps (`passes`), and a lane keeps only the length its plots use (a lane with none is not laid). The square is kept as
   an octagon and a rim lane round it takes houses facing in. Measured honestly: the band 15 to 35 m round the square stays
   thin where lanes converge; the strict "more buildings an area within half the reach than beyond" holds in 3 of 12 test
   towns, "no thinner than three quarters of the edge" in 8 of 12. Next: a core block of row houses round the square.
5. **Districts.** The plan's districts, else the kind's (without the "?" ones). Each has an anchor from settlements.json's
   place words, as `district_place` [how, fraction of reach]: market at the centre, temple and noble on the highest ground of
   the ring (distinct directions), slum on the lowest at the edge, docks at the nearest river point, garrison by the first
   gate, palace at the head of the main axis, foreign by the second road's gate, craft behind the market. A plot belongs to
   its nearest anchor (the market's pull stretched by `market_pull`). A work type named in a district's `types` waits up
   to `district_patience` tries for a frontage there (as the fishery waits for water); homes take `district_homes` (noble
   townhouses, market shop houses) and `district_wealth` (noble +1, slum -1: their look and roof).
6. **Walls.** From `plan.walls` (a classic town: `classic_walls`, palisade for a town, curtain wall from city). The ring
   follows the built outline of the core (the buildings and yards grown by `margin_m`; the fields lie outside) in whole
   `segment_m` steps (worldgen r8): cells of a grid centred on the place, one-cell notches closed, holes filled, only the
   body round the centre kept. Every in/out cell edge is a run, facing out. The grid is shifted under one run so the roads
   cross runs at their middle: that run is the gate (gatehouse, or the palisade's own gate) and a neighbour the same road
   crosses stays open. Towers (stone) on the outline's outer corners, at least `tower_gap_m` apart, never beside a gate.
   A run over water, on rough ground or on a plot is left out. Runs are the builders' `curtain_wall` and `palisade` with a new **variant `plain`**
   (the run end to end, no sally port, stair or hoarding; passed through the part's style, keyed in the prefab key).
7. **Sites.** A town's parts group by 40 m cells (`group_cell_m`), not by street: a site's buildings are one mesh, so the
   draws stay a few per cell however many lanes there are.

Shared files edited (small): `voxel_craft.gd` (`ctx.variant` into the builder's plan), `voxel_craft_job.gd` (`style_tag`
adds `|v:<variant>` only when a part has one), `m8_city_structure_builder.gd` `_build_curtain_wall` and
`m5_structure_builder.gd` `_build_palisade` (the `plain` branch; the default builds as before). Belorgard's parts carry no
style, so its keys and prefabs do not move.

Cost: the planner takes about 0.3 s for a seed's town, city and metropolis; the dressing pass (its own lane) 4 to 5 s of a
5 to 7 s design setup, most of it `_settle` sampling heights for each prop and chain cell. Grown prefabs are heavy: a cottage
is about 258,000 triangles, a tavern 350,000, a plain curtain run 59,000, a palisade run 37,000, a gatehouse 146,000.

Gate: `game/world/settlement/tests/test_settlement_tiers.gd` (hamlets and classic villages unchanged by digest; towns of seeds
1 to 4 sound, walled with gates, work in district; a Chronicle plan obeyed; culture picks the layout; settings live).

Tool: `world/settlement/tools/town_plans.gd` (a classic plan's hamlets raised to the tiers given, `tiers=2,3,4`), and the
worldgen lane's `bridge_plans.gd` for a v2 journey; both print a `TOWN` line per place and draw walls (gates brown, towers
black), district frames and anchors (pink crosses). `settlement_draw_calls.gd tiers=2,3,4` counts draws in towns (the
planner's `tool_tiers`, tools only, raises hamlet_1.. to those tiers).

## 21. Towns, cities and capitals as plans of their own (`settlement_city.gd`, Stage 4; replaces section 20 points 1, 3, 4, 6)

`SettlementPlanner.plan_one` hands every place, farmstead to capital, to `SettlementCity.plan`: one planner lays them all out, so a
hamlet's houses front its road by the same rules as a city's, and hamlet layouts differ from those of earlier builds.
Section 20's street layer (`SettlementTown.network`), its quarter-turn wall ring and the shared plot loop are gone;
`SettlementTown` keeps the tier rules, the layout choice and the district anchors.

1. **Outline.** 24 directions round the centre whose area holds the buildings (`tiers.<tier>.lot_m2`), shaped by the layout's
   style (`styles`: lobes, aspect along the main road, a square for a grid) and cut back at rivers, steep ground and the rim.
2. **Mains.** The real roads through it, and streets of the town's own where they leave a side unserved (`mains`).
3. **Grounds.** The square, then `compounds`: a castle ward with its own wall, gate and towers, a palace court, a temple close, a
   cloister, a well yard for every 45 homes. Each takes its buildings out of the plan's works, stands near its district's anchor,
   fronts the nearest main street, and has a lane round it and a way in that its buildings face.
4. **Streets.** Blocks cut and cut again from the sectors between the mains (organic, linear, scattered, compact, huddled,
   terraced along the slope), a lattice (grid), or rings and spokes (radial, rings). A cut is a street: wide first, alleys last.
5. **Plots.** Works on the best frontage near their district's anchor; then homes both ways along both sides of every street from
   the point nearest the centre, sliding past what is in the way: rows at the heart, room at the rim (`gap_m`, `setback_m`).
6. **Wall.** A polygon round what was built: a gate square to every main street, a tower where the wall turns, runs at any angle
   (`part.dir`, stretched by `part.sx` to meet; `RegionSites.part_xf`). A share of the homes (`suburb`) stands outside, on the roads.
7. **History.** The oldest looks at the heart, the newest at the rim; the sacked quarter in the rebuilt look, some of its houses
   still black shells (`style.state` "burnt") for about 25 years.
   What befalls a house later (burnt, scorched, under scaffold) is kept by TownMarks for every town and read when the country is laid.
   **Known gap:** a house out in the country that already stands is not drawn anew at once, only at the next visit to the game, and
   only Belorgard's houses can catch fire in play. A marked house is a kind of its own, on disk too, so it comes back as marked.
8. **Peoples** (`town_cultures`). Each culture's homes by wealth and district, `swap` (the form it gives a civic type), looks,
   paving, square, lamp and wall. The forms are `CultureForms` (26 buildings: yurts and wagon tents, bowed longhouses and a stave
   hall, court, dome and wind houses, stilt houses, tree houses and saddle roofs, holds cut in rock, villas and insulae,
   roundhouses, blackhouses and a broch, burrows and hat houses) and `CultureProps` (lamps, shade sails, rune stones, herms). The
   building keeps its `type` (its work, people and prices); `model` is what is grown. Fences, yards and trees: settlement_dress.json
   "cultures". The dressing no longer lends a town its trade's style (`SettlementDress._styles`): that made every fishing town one town.
9. **Repeats** are variants drawn as instances (`SettlementPlanner.assign_variants`, docs/prod/perf). They share their collision
   too: a prefab's shapes are made once and set down where each repeat stands (`RegionSites.grow_shape`, `set_down`).
10. **Gates** stand square to the wall with the road through the middle, in the builders' "town" variant: an arch about 2.9 m wide
   for a rider or a cart, no ditch, stair or notice board in the way.
11. **The check.** `SettlementAudit.faults` looks at a finished plan for what a visitor would notice: gaps, steps and overlaps in the
   wall, a gate off its road, houses that do not front a street, props that belong to nothing or face away from their user.
   `test_settlement_placement` runs it over 21 settlements and plants each fault to see it caught.

Homes by tier (`PLAN_HOMES`): village 14-32, town 44-76, city 90-150, capital 170-240, with works about 60-100, 120-180 and 200-280.

Tools: `tools/town_lab.gd` (plans of real Chronicle places, `tests/site_plans.json`, as JSON; `warm=1` grows their prefabs into the
cache) with `tools/worldgen/town_plan_draw.py`; `tools/tier_frames.gd` (GPU frames in the game); `tools/culture_kit.gd` (a row of
buildings a culture, in colour and as a black silhouette: the cultures must be told apart by the silhouette alone).
Gates: `test_settlement_placement`, `test_settlement_tiers`, `structures/tests/test_culture_forms`.

## 22. The ways a rider takes (the lead's rule of 2026-12-22)

Along every road, through every gate and over every bridge: no lip above 0.10 m, no slope a cart cannot climb, nothing in a horse's way,
**on the collision, not on the plan**.

1. **The floor is the picture.** The mesher draws a road as a slope (`_road_grade`, 3 m); the collision used to keep the quarter-metre
   steps of the cells. `RegionPager._grade_ways` gives a way's nodes the same mean.
2. **A street is a way.** A street's pad carries its material number and a half (`RegionPageField.WAY`); its cells get the road flag.
   Every road of the region that comes onto a town's ground has a street, for `give_ground` takes the road's bed away there.
3. **A gate has one height**, its road's (`RegionDesign.graded_bed`), in quarter metres. The way through it is laid last of all
   (`RegionSites._gate_ways`): level for 2.5 m to either side, then one even slope to the street and the road by 12 m. No gate has a sill or boards of its own.
4. **The wall comes down to its gates**: `WALL_STEP` from piece to piece, up and down. Two gates too near for their difference in
   height each give half way. (Before, gates were lifted with the wall, up to seven metres above their road.)
5. **Where roads meet at the wall** the gate stands clear of the junction, on the one road that leads out (`SettlementCity.meeting`).
6. **A way stands at the weighted mean of its pads** (`RegionPageField._ways`, `RegionDesign.pads_height`), not at the last one laid.
7. **No street steeper than one in five** (`RegionSites._ease_ways`): all way pads as one net, gates pinned; streets whose surfaces
   touch are held to each other as well.
8. **Nothing in the way**: a square's furniture leaves its ways open (`_square`); low boughs, fallen trunks and thorns keep off the
   country's roads (`RegionPager._off_the_way`).

Gates: `region/tests/test_ways_ridden` (rays on three tracks every 10 cm and a box of a horse's bulk; args `set=0..4`, `only=gates`),
`region/tests/test_hub_bridge_ridden` (Belorgard's own bridge, in CI), `SettlementAudit.gate_ways` on the plan. Each has planted faults.
