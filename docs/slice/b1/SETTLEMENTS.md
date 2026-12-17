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

Not wired yet (PC files; one call each): the quest board's map pin (`valley_quest_board.gd` `_pin` uses ValleyMap's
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
