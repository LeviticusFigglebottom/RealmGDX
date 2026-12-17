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
