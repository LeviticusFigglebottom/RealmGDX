# Roadside life in the paged region (cloud L, lane `roadside`)

Branch `claude/cloud-l-roadside`. What stands and walks beside the roads between Belorgard and the outlying places
when the region is on (`opts.region` / `REALM_REGION=1`). With the region off nothing here runs.

## 1. What there is

| Thing | Where | Style from | Source |
|---|---|---|---|
| Milestone | every `units.unit_m` (200 m) along each highroad, counted from the hub along the roads | the culture of the kingdom whose stretch of road it is (shape, stone, mark) | rule |
| Fingerpost | every node where 3 or more region roads meet (not inside a hamlet) | that node's kingdom: post wood, arm board, cap | rule |
| Wayside grave | a Chronicle death at a plan settlement, on a road out of it; then `graves.per_km` by road kind | the culture's burial custom (`data/cultures/<id>.json` `death_customs.burial`, weighted) through `graves.burial_forms` | Chronicle, else seed |
| Travellers' cairn | `cairns.per_km`, likelier where the road climbs | one form | seed |
| Cart (resting / broken) | `carts.per_km`, never on trails | one form each | seed |
| Travellers | pedlars (and a pack mule), pilgrims, drovers with sheep/cows/goats, patrols | patrol wears its kingdom's culture; others their start place's | seed + clock |

Shrines are the POI lane's and are not built here.

**Kingdom of a stretch of road**: the place (the hub or a hamlet) nearest it *along the roads*. Its culture is the
settlement record's (`SettlementPlanner`, which is the Chronicle's culture when a journey has one), the hub's is the
journey's `culture_id`. Its realm name is the Chronicle's owner realm (`get_settlements().owner` -> `get_realms()`),
kept on every item (`realm`) for the codex / interact lanes.

**Signs**: an arm per (road, place): each road out of the fork names the `places_per_arm` (2) nearest places whose
shortest way from the post starts down that road, with the road distance in the culture's unit (`hearthfolk` mi,
`imperial` m.p., `fjordfolk` rast ...; 1 unit = 200 m, rounded to halves; under half a unit reads "near"). A road
that leads to no place names the country at its far end through `RegionNames` (a trail to a ruin: that wood's name and
its distance; a highroad out of the valley: the rise it climbs, no distance). Milestones read "Belorgard / n" with n in
the culture's numerals (arabic, roman, tally). Text is `Label3D`, never a billboard, turned only about the vertical,
one on each face of an arm, drawn within 30 m (signs) / 22 m (milestones). Hub name is `ValleyMap.HOME_NAME`, hamlet
names are the plan's (Chronicle) names, else `RegionNames`' table, so signs and the district banner agree. Labels go
through Godot's translation like any Label3D (the home-town `TownName` translation applies).

## 2. Files

| File | What |
|---|---|
| `data/themes/fantasy/lands/roadside.json` | every rule: units, verge, milestones, signposts, graves (Chronicle event kinds, burial forms), cairns, carts, culture styles, extra palette groups, travellers (kinds, routes, rates, pool) |
| `game/world/roadside/region_roadside.gd` | `RegionRoadside`: the plan (pure), Chronicle facts, `build_block` (worker), `keep_clear` |
| `game/world/roadside/roadside_props.gd` | the voxel props (VoxelCraft Pen): 10 milestone shapes x mark kinds, fingerpost post (4 caps) and arm, 7 grave forms, cairn, two carts |
| `game/world/roadside/roadside_travellers.gd` | the travellers' routes and roster; `state(i, t)` / `members(i, t)`: pure functions of (roster, t) |
| `game/world/roadside/roadside_traveller_view.gd` | `RoadsideTravellerView`: the drawn pool near every viewer |
| `game/world/region/tests/test_roadside.gd` | the gates |
| `game/world/roadside/tools/roadside_dump.gd`, `tools/roadside/roadside_map.py` | top-down maps |
| `game/world/roadside/tools/roadside_capture.gd` | prop side views (xvfb + opengl3) |

## 3. Placement rules (all in `verge`)

A thing stands on the verge, `offset_m` (0.9-1.8 m) off the carriageway's edge plus its footprint radius; it must be
`clear_of_road_m` + radius off *every* carriageway (design `_road`), `clear_of_water_m` (6 m) off the river's edge, out
of Belorgard's square, `hamlet_clear_m` past every hamlet pad and settlement record, `bridge_clear_m` off bridges, off
every site's keep-rects and keep-circles, at slope <= `max_slope` (0.42, design heights 1 m either side), and
`min_gap_m` from any other roadside thing. A refused spot tries the other side, then steps along the road
(`retry_step_m` x `retries`). A fingerpost stands in the widest corner between its arms. The prop's height at build
time is the lowest page-field height under its footprint; its Pen footing reaches half a metre down.

## 4. Travellers (pillar P8)

Routes are the shortest road paths between pairs of places, a place and an `edge_` node, or a basin gate and an edge
node (the hub's routes start at its gate: the basin's roads are RoadTraffic's; a path that would cross Belorgard is not
a route). Per kind, up to `max_routes_per_kind` routes are drawn and each gets `floor(per_km * km + draw)` groups. A
group walks its route to and fro at its speed and waits `dwell_s` out of sight at each end, from its own phase:
`state(i, t)` is closed-form, `t` the valley clock in seconds (day and minute, `RoadsideTravellerView.clock_seconds`),
so every machine and every player slot sees the same people. People walk in file on their side of the road; a drove
walks ahead of the drover, a pack mule behind the pedlar; every offset is clamped inside the route's narrowest half
width.

The view (`AiDirector.roadside_travellers`) evaluates each group once a frame (the roster is 10-20 groups), sorts the
visible ones by distance to the nearest viewer (every player position from `AiDirector._players`) and draws at most
`pool.people_max` (10) figures (CrowdRigFactory rigs, posed by RigAnimator; patrols carry spears, pilgrims staffs,
pedlars sacks) and `pool.animals_max` (24) beasts (one `CreatureCrowd` MultiMesh per species) within `draw_m`
(140 m, kept to `drop_m` 165 m). Nothing is kept per traveller but the rig and animation phase while drawn.

## 5. Budgets

- Plan: 7-9 ms once when the region opens (about 22 items, 6 fingerposts, 10-20 traveller groups on a default valley).
- A block's roadside: one merged mesh (all props of the block, shadow casting), its labels, one static body with every
  prop's collision; built on the block's worker (8 ms in the test, prefabs grown once a world and shared).
- Draw calls: 1 per block that holds roadside items + labels in range (a fingerpost with 4 entries: 8 labels within
  30 m) + at most 10 rigs + one per animal species drawn. Worst case near a fork with a drove and a patrol: about 22.

## 6. Hooks in shared files (small, listed)

- `game/world/region/region_pager.gd`: `var roadside`; in `prepare` two lines (`roadside = RegionRoadside.new(); setup`);
  in `_block_task` the roadside keep-circles join the flora keep-outs and one call `_roadside(b, root)`; new function
  `_roadside` (its body goes into `b.out["site_bodies"]`, committed by the existing steps).
- `game/scenes/valley/valley_world.gd` (`build_valley`): the pager's `p_settle` gets `roadside` =
  `RegionRoadside.journey_facts(session, rplan, culture_id)`.
- `game/ai/ai_director.gd`: `roadside_travellers` made in `setup` when the region has a roadside (`opts.ai_roadside`,
  default on), ticked in `tick` with the viewers, counted in `drawn_mesh_count`, freed in `teardown`.

## 7. Gates (`test_roadside.gd`, all PASS)

determinism (digest per seed, another seed differs); a fingerpost at each junction (6/6 both seeds); every arm names a
real place at its road distance (checked against the test's own Dijkstra; 18 and 16 named arms); milestones every
200 m from the hub on every highroad (8/8 both seeds), styled by the kingdom's culture; none of 22/23 items on a
carriageway (centre and 8 points round the footprint), in or by water, on steep ground, in Belorgard or a hamlet;
travellers pure in (seed, t) and every sampled member (2300 / 1600 samples) on a carriageway; every kind walks; a
Chronicle death makes a grave with its epitaph, a realm comes from the Chronicle; a block's items are one mesh and one
body, its labels upright; streamed in the pager a fingerpost is under its live block and solid to a ray; the drawn pool
stays within its caps and draws nobody far from every viewer.

## 8. Pictures (`docs/cloud/l/roadside/`)

- `map_seed_1.png`, `map_seed_42.png`: top-down, ground by height, river, roads by kind, places with culture, every
  item marked (M milestone with its count and culture, S fingerpost with its arms' text, + grave, c cairn, w cart) and
  the travellers at six moments 90 s apart. (PIL's default font draws ½ as a box; the game's font has it.)
- `props_<culture>.png` (11) and `props_cairns_carts.png`: side views built by `build_block` itself, rendered under
  xvfb with `--rendering-driver opengl3` (llvmpipe / Compatibility renderer: colours and light differ from Forward+).

Level-design reading: the west highroad of seed 1 changes kingdom at its middle (Belorgard's slab stones, then the
hedgefolk's carved posts towards Coldharbour), which reads as a border on the ground. Junctions 2 and 3 of seed 1 are
60 m apart and both carry posts: a cluster a rider passes in a few seconds; acceptable, but a later rule could merge
forks under 80 m. Lanes have no milestones by rule, so the long lanes (700 m to Wrenfold) carry only travellers and a
rare grave; raise `graves.per_km.lane` / `carts.per_km.lane` if they feel empty on the PC.

## 9. Camera places for the PC (seed = world seed, region on, other knobs default)

Eye about 1.7 m over the ground on the road, looking at the item (y from the design ground; adjust to the live ground).

| Seed | What | Camera (x, y, z) | Look at (x, y, z) |
|---|---|---|---|
| 1 | fingerpost junction_1 (hedgefolk) | (-458.0, 13.9, -259.2) | (-452.5, 13.3, -256.9) |
| 1 | fingerpost junction_6 (hearthfolk) | (640.4, 40.1, 239.6) | (636.1, 39.5, 243.9) |
| 1 | milestone 2, east highroad (hearthfolk slab) | (395.5, 12.6, 3.8) | (392.5, 12.0, 9.1) |
| 1 | milestone 3, west highroad (hedgefolk post) | (-588.8, 11.5, 64.3) | (-589.6, 10.9, 58.4) |
| 1 | broken cart by junction_5 | (-904.8, 60.2, 203.9) | (-905.8, 59.6, 197.9) |
| 1 | headstone grave, east highroad | (695.0, 41.5, 182.5) | (699.1, 40.9, 186.8) |
| 42 | fingerpost junction_3 (clanfolk) | (-679.9, 26.1, 60.5) | (-681.1, 25.5, 54.6) |
| 42 | milestone 3 (clanfolk boulder, tally marks) | (-589.1, 17.7, 61.1) | (-589.1, 17.1, 55.1) |
| 42 | travellers' cairn | (-797.7, 44.1, 55.2) | (-803.7, 43.5, 55.2) |

Travellers: at clock minute 600 of day 0 on seed 1 a group of nine (a drove) is on the road; stand by any highroad
for a minute and a pedlar or patrol passes.

## 10. Open

- The new data file changes `ShippedCache.data_key()` (it hashes every JSON under `data/themes`), so the shipped
  field cache no longer matches: `test_region_pages` fails its "shipped field cache is used" line and
  `shipped_cache_check.sh` reports the shipped caches as stale until they are rebaked (`--write`). Every cloud-L lane
  that adds `data/themes/fantasy/lands/*.json` does the same; the lead should rebake once after merging the lanes.
  Checked: with `roadside.json` moved aside (all the code of this lane in place) `shipped_cache_check.sh` PASSes
  (rebaked bytes equal the shipped ones), so the region-off game is unchanged but for the data key; the fresh field's
  digest with the region on is f37e314f55ec0a2d, as before.
- No interact prompt for graves (the epitaph is on the item, `epitaph`), nor barks from travellers yet.
- Travellers walk through each other and through a player (no avoidance), and do not stop at milestones or posts.
- Cultures' unit words are short nouns in data; `unit_one` (optional) is the word for one or less ("1 furlong", "½ league"); styles with an invariant word ("mi", "rast") leave it out.
