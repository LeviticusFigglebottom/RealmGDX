# Lane c-region: the region plan for the 2 x 2 km Living Valley

Branch `claude/cloud-c-region` (from `claude/overhaul-integration` @ `3dd7b6eb`). Milestone B1, lane L-REGION.
Linux container, Godot 4.8-beta5 headless. Nothing here is wired into the live game.

## State

Done: plan format version 1 (`PLAN_FORMAT.md`), planner (revision 2), inputs builder, validator, PNG dump tool,
test in the core list, golden digests (Linux-measured). Fourth C session: merged `claude/overhaul-integration`
@ `5b5e526d` and then @ `e5dcbf03` (shipped world caches); the golden digests did not move with either merge
(neither changed a `data/` file, `gdx/` or the Chronicle; the three goldens and the Chronicle-fed digest
`4c7d5ffa...` came out the same). Planner output unchanged this session: still `version` 1, `planner_rev` 2.
(The fourth session's "Gates (fourth C session)" section was never written; its session ended first.)

Fifth C session: merged integration @ `0df08346` (`eded9318`), goldens unchanged there; then, on the lead's
request (INBOX_C 18:58, cloud D's PLAN_WORLD.md 8a), **planner revision 3** (`493e7cc4`: the river covers Belorgard's
own bed above its falls); then merged integration @ `292dada3` (`f55f7405`), which carries cloud D's valley and
this lane's revision-2 files. Hand-over at the end ("Hand-over (fifth C session)").

Seventh C session: merged integration @ `abe8c832`, `07954815`, `2b115976`, `d0579628`, `4881c47a`, `eaaf71f4` and
`6453f306` (all clean; none touched this lane's files) and **proved revision 3** on the merged head (section "Gates (seventh C session)").
Planner output unchanged since `fd004c95`: `version` 1, `planner_rev` 3, goldens seed1 `6855936a...`.

## Changes for consumers (cloud D)

The layout is unchanged: still `version` 1, no key removed, renamed or retyped. A consumer built to version 1
needs no change. What did change:

| Commit | Change | What a consumer sees |
|---|---|---|
| `2d900ce6` | New optional top-level key `planner_rev` (int, 2). `RegionPlan.PLANNER_REV` | ignore it, or show it. A plan without it is revision 1 |
| `2d900ce6` | PLAN_FORMAT section 1: output changes for the same inputs now raise `planner_rev`, not `version` | `version` stays 1, so nothing refuses the new plans |
| `2d900ce6` | Golden digests moved (every digest moves: the new key is in the canonical text). seed1 `56768f31...`, seed7 `edf9d108...`, seed424242 tiny cold `b8d57b97...` | any digest pinned from `ad0d6ad7` must be re-taken |
| `2d900ce6` | Dungeon sites: placed where a trail can reach a road; a failed cell is refused and the next tried; last resort a trail that crosses the river on a bridge. `node` is set for every site in the 48-plan sweep (at `ad0d6ad7` 8 of 17 dumped plans had a site with `""`) | sites move in many seeds; a trail can now carry a bridge; `stats.sites_untrailed` counts any left without |
| `2d900ce6` | Roads never cross without a shared node (planner guard + validator rule 6b); a road ending near a river crossing stops its straight bridge approach short of the node instead of overshooting and hooking back; spline vertices turning more than 90 degrees are dropped | fewer, cleaner road points near some junctions |
| `2d900ce6` | `data/world/region_rules.json`: `dungeons.trail_attempts` (6) | changes `inputs.data_digest` |
| `2d900ce6` | Validator rules 6b, 7b (a trailed site is reachable from the hub), 9 (`planner_rev` range) | stricter `validate()`; every plan the test and the sweep make passes |
| `ab654911` | Validator rule 6c: a region road at a basin gate is a highroad, and the highroads from each gate run on through the junctions to an edge node of their own. No output change, goldens unchanged | stricter `validate()` with `inputs`; it states what `RegionDesign.highroad_from` already assumes. All 34 plans of the suite pass |
| fourth C session | PLAN_FORMAT section 8 "Walking the highroads": the walk order (first unused region highroad in `roads` order, the same as rule 6c and `RegionDesign.highroad_from`) and that an edge node lies exactly on the bounds; test RGN-I1 now checks the latter on all 34 plans. No output change, goldens unchanged | nothing to change |
| **`493e7cc4`** | **Planner revision 3** (`planner_rev` 3). The river's `surface_y` covers Belorgard's own bed above its falls: from the north edge to the falls every point is at least `rules.river.reach_depth_m` (0.95 m) over the highest bed from its latitude down to the falls, rounded up to 1/16 m, and never rises downstream; the upstream river climbs from that level at the old grade. The bed comes from the new input `basin_reach` (`RegionPlanInputs.basin_reach(seed, basin, rules)`: Belorgard's design ground, `ValleyLandscapeBuilder.sample_height`, for the seed, highest within 1.5 m of the river's middle, every 0.5 m, rounded to 0.25 m). Seed 1: bed 18.0 m at the border (D measured 18.0 m on the built field), river 19.0 m there (was 10.9375); seed 7 19.25 m, seed 42 19.75 m. Inside the basin above the falls `surface_y` now stands over the basin's 10.95 upper water (12.25 m at the lip at seed 1, where the bed is 11.25 m), then falls to -1.6 as before | **D: remove the lift** in `cloud-d-shape` (`RegionDesign`, the block after `_setup_bel_reach()`): its test compares Belorgard's bed with `VoxelOverworld.UPPER_WATER_Y`, not with the plan's level, so it would still fire and flatten the plan's in-basin levels to its own `top` (18.95 at seed 1, under the plan's 19.0). `bel_reach` itself (the water level the region draws in Belorgard's channel) can stay or read the plan's in-basin `surface_y` instead; `_s_in` (`sy[first]`) is now 19.0 at seed 1, not 10.9375. The upstream river, the elevation lattice beside it (it follows the river's level), hamlet `ground_y`, bridge `deck_y`/`water_y` and some routes move. Golden digests (from `fd004c95`): seed1 `6855936a...`, seed7 `eb49321d...`, seed424242 tiny cold `092a3b07...`, Chronicle-fed `0f3bd6f7...` (the `38f2c583...` set of `493e7cc4` is void); any pin from revision 2 must be re-taken. Format `version` 1, no key removed, renamed or retyped; `basin_reach` is an input only (not echoed into the plan, not in `data_digest`). The three tunables are `RegionPlan.REACH_DEPTH_M` 0.95, `REACH_STEP_M` 0.5, `REACH_PROBE_M` 1.5 in code (`e26103cd`; a rules file may override them as `river.reach_depth_m`, `reach_step_m`, `reach_probe_m`), so `data/world/region_rules.json` stays byte-identical to integration and the shipped caches' data key does not move. Validator rule 3b; tests RGN-C7 to C11 |
| `da27fa6b` | PLAN_FORMAT section 8: written down what was true but unstated: `from`/`to` carry no direction; a highroad is cut at junctions; edge node ids and kinds; hub `radius_m`/`ground_y` nominal; `synthetic` iff `settlement_id` 0; **plan hamlets are the Chronicle settlements nearest the hub, not `ValleyMap`'s roster order: match by `settlement_id`** | nothing to change, except a consumer that pairs plan hamlets with roster hamlets by index (see "For cloud D") |

## For cloud D (seventh C session): take revision 3

- **Commit to take: the tip of `claude/cloud-c-region` named in the lead's relay** (the README commit on top of
  `e5b678af`, which merges integration `6453f306` and is the proven tree; any later commit of this lane is
  README-only unless it says otherwise). Against integration it changes only this lane's files:
  `region_planner.gd`, `region_plan.gd`, `region_plan_inputs.gd`, `region_plan_validator.gd`, `test_region_plan.gd`,
  `PLAN_FORMAT.md`, this README and the PNGs here. No `data/` file, no D file, no `gdx/`.
- **The river change (PLAN_WORLD.md 8a, item 1):** `river.surface_y` from the north edge down to Belorgard's falls
  now covers Belorgard's own bed: at `basin_range[0]` (the north border) seed 1 gives **19.0 m** (bed 18.0 m + 0.95 m,
  rounded up to 1/16 m; was 10.9375), seed 7 19.25 m, seed 42 19.75 m. Inside the basin the level falls to 12.25 m
  at the lip (seed 1), then -1.6 m below the falls as before; it never rises downstream. Upstream the river climbs
  from 19.0 at the old grade, and the elevation lattice beside it, hamlet `ground_y`, bridge `deck_y`/`water_y` and
  some routes follow. Goldens: seed1 `6855936a...`, seed7 `eb49321d...`, seed424242 tiny cold `092a3b07...`.
- **What D must change with it (D's files, not done here):** `RegionDesign._setup_river` sets
  `_up_base = VoxelOverworld.UPPER_WATER_Y` (10.95) and `_level(s) = _up_base + (s - _s_in)` with `_s_in = sy[first]`.
  On integration as it stands, taking revision 3 alone therefore draws the region's upstream water about 8 m under
  the plan's surface (banks are kept at `s + 0.7`, so the channel becomes an 8 m slot) and the step at Belorgard's
  border stays. The cure is D's: base the upper level on the plan, e.g. `_up_base = maxf(VoxelOverworld.UPPER_WATER_Y,
  _s_in)`, and drop the lift block after `_setup_bel_reach()` on `claude/cloud-d-shape` (its test compares the bed
  with 10.95, so it would still fire and flatten the plan's in-basin levels to its own `top`, 18.95 at seed 1, under
  the plan's 19.0). `bel_reach` can stay or read the plan's in-basin `surface_y`. The region suites on integration
  do not catch the 8 m slot (they passed or failed the same with and without revision 3, see the gates below).
- Not done: 8a item 2 (ground beside the river not under its surface within 150 m) and item 3 (shoulders); see
  "Open items".

## Gates (seventh C session, Linux, box shared by 7 lanes)

Final proof on **`e5b678af`** (this branch merged with integration `6453f306`; toolchain rebuilt and reimported
after the merge). Earlier the same suites ran on `40c136d2` (integration `4881c47a`) with the same results except
where noted. Pre-existing failures were checked by running the same suite on integration alone (a scratch worktree,
same binaries): each fails there in the same way, so none comes from revision 3.

| Gate | Result on `e5b678af` |
|---|---|
| test_region_plan | 76/76; goldens match; RGN-C8 seed 1 bed 18.00, surface 19.00; RGN-C10 seed 42 bed 18.75, surface 19.75; Chronicle-fed `0f3bd6f7...` |
| test_region_pages | PASS. (On `1768a635` it failed "native design nodes equal GDScript's as doubles ... 1 numbers differ": the test compared the kernel's heights with `sample_height`, which includes F's settlement pads; integration's `cf413767` compares with `design_height`. Diagnosed with a probe: both differing points lay on settlement pads, where the kernel equalled `design_height`.) |
| test_region_callers / places / sites / far | 15/15, 31/31 (a "222 RID allocations leaked at exit" engine line after the pass, rc 0), PASS, PASS (15) |
| test_settlement_planner / test_settlement_build | 20/20, 8/8 |
| test_region_readers | 34/35: "region off: the same 116 animals ... as the base code (digest dde65441bdbb1b43, 54 bolts)". **Same on integration `6453f306`**; region off, so not the plan: integration changed `wildlife_herds.gd` and `data/ai/wildlife.json`, and the pinned region-off herd digest needs retaking by its owner (D, `d8989a1b`). 35/35 on `40c136d2` |
| test_region_safety | **83/83 PASS** on a rerun (15:39 UTC, a quieter box). The first run gave 80/83 (W1 x2, W2 "the horse stands on the ground with her rider"). W1 fails the same on integration `6453f306` (81/83) and on `d0579628` (80/83, plus R1). The arrivals at (600, 100) and the others are held the full 60 s and then set down at Belorgard's border: the page's block is not streamed within the hold on a box with 3 Godots on 4 cores. The PC reported safety 83/83 |
| test_region_valley_build | 1 failed: "the farmstead's craft is drawn: 3 meshes (its 5 parts and the hedge)". **Same on integration `4881c47a`**; passed on `1768a635`. Likely cause: integration's merged mesher (prod-perf `e45133b4`) draws a site's craft in fewer meshes than the test's `parts + 1` |
| dump_region_plan (seeds 1, 7, 800 px) | on `1768a635`, planner files identical to now: both valid, digests = goldens. Looked at both: the river runs north to south through the basin, highroads east-west to the edges, three hamlets each on a lane, sites on trails; nothing odd at the north entry |
| data_tools_ci.sh | 55/55 (also on `40c136d2` and `5c3a84c1`) |
| overhaul_checks_ci.sh | exit 0: rig_scale, road_vignettes PASS; gear_clearance, ground_confetti, perf_budget, ui_layout NEEDS_PC |
| shipped_cache_check.sh | PASS, 14 files byte-equal (also on `40c136d2`). No CONTENT_VERSION change: this lane changes no data and nothing the field, crafts or dungeon generate |

Note: `shipped_cache_check.sh` needs `GODOT=<godot binary>` on Linux; without it it fails "bake failed (exit 127)".

## For cloud F (fifth C session: `STATUS_F.md` on `claude/cloud-hub` as of 17:45 UTC, tip `159cf84b`)

- STATUS_F asks nothing of the plan; nothing changed for F. F's tip holds this lane's files at `da27fa6b`
  (planner, inputs, validator, data, dump tool byte-identical to this branch); taking this branch adds only RGN-I1's
  bounds check in the test and one sentence in PLAN_FORMAT section 8, so no plan F builds from moves.
- F's readings that touch the format, checked: an entrance "turned to its trail" uses the trail's last segment,
  which is what the table below guarantees (a site's trail ends at its `pos`); every outlying hamlet becomes a
  settlement keyed by `settlement_id` (right; synthetic hamlets have id 0 and no name, so key those by hamlet `id`
  within one plan, never across plans).

- **Revision 3 for D (PLAN_WORLD.md 8a, item 1), `493e7cc4`**: done in the planner, see "Changes for consumers".
  Items 2 (ground beside the river not under its surface within 150 m) and 3 (a say in the shoulders) are not done:
  item 2 changes the elevation lattice everywhere along the upper river (another revision), listed under "Open
  items" (4); item 3 is D's design.
- **Integration `292dada3` against this branch** (merged as `f55f7405`): integration's copies of the planner,
  inputs, validator, `region_plan.gd`, the dump tool and both data files are byte-identical to `da27fa6b`, which is
  this branch's revision 2. The test, PLAN_FORMAT and this README on integration are older copies of this branch's
  (they lack RGN-I1's bounds check and the walk-order sentence). So nothing D shipped differs from this lane's
  revision 2; this branch's revision 3 is the only output change on top. D's files (`region_design.gd`, pager,
  sites, places, names, water, grid, page field, the native kernel, their tests and `dump_region_world.gd`) are
  untouched here.

## For cloud F (settlements; from `docs/cloud/CLOUD_BRIEF_F.md` on `claude/cloud-hub`, no format change)

All of this is in `PLAN_FORMAT.md` (version 1); section numbers below are that file's. Frame for everything:
metres, origin at Belorgard's crossroads, `x` east, `z` south, a 2D position is `Vector2(x, z)`, heights in the
basin's vertical frame (section 2); positions on 1/16 m, heights on 1/16 m (section 3).

| F needs | Plan keys | Guaranteed | Not given |
|---|---|---|---|
| Which settlement a hamlet is | hamlet `settlement_id`, `name`, `synthetic`, `population`, `tier`; `inputs.settlement_ids` (hub first) | `settlement_id` is the Chronicle id; `synthetic` iff it is 0 (then no name, nothing to match). The outlying hamlets are the Chronicle settlements nearest the hub on the Chronicle map, ties by lower id: **match by `settlement_id`, never by index** (section 8) | wealth, trade, faction, history, persons: ask the Chronicle with the id |
| Place | hamlet `pos` (pad centre, also its road node's position), `ground_y` | the whole pad is clear of the river, the basin square (`basin.half_m`, 256 m) and the bounds; the design ground inside the pad is within 1.5 m of `ground_y` (rule 5); outlying centres at least 3/4 of `rules.hamlets.min_spacing_m` apart. The hub is `pos (0,0)` and is Belorgard: its `radius_m`/`ground_y` are nominal, leave it to Belorgard | a settlement's own frame or facing: derive one from the roads |
| Size | hamlet `radius_m` (the levelled pad a site plan may fill, about 45 to 55 m at default rules), `population`, `tier` | `radius_m` is the pad D levels (`RegionDesign` pads, PADS.md) | plots, building count: F's planner |
| Biome | hamlet `biome` (dominant at `pos`); `RegionPlan.biome_weights_at(plan, x, z)` (K floats summing to 1, order of `biomes.ids`) and `dominant_biome_at` anywhere | ids are registry biome ids from `data/biomes/` (sorted in `biomes.ids`); sampling is pure and deterministic (section 7) | culture: hamlet `culture` is `""` unless the caller passes one (Chronicle records carry none) |
| River (a quay, a mill) | `RegionPlan.river_at(plan, x, z)` -> `{edge_m, half_width, surface_y, index}`; `river.points`/`half_width`/`surface_y`/`depth_m` | `edge_m` is the signed distance to the bank (negative in the water); the pad itself never reaches the water, so "on the river" means `river_at(pos).edge_m - radius_m` is small; `surface_y` never rises downstream (section 8) | no fords, lakes or tributaries; in-basin widths are nominal |
| Streets that follow the real roads | `roads` with `from` or `to` equal to the hamlet's `node` (= its `id`); their `points`, `kind`, `half_width`; `bridges` on them (`road` field) | each region road's first and last point are its nodes' positions, so a road to a hamlet ends exactly at `pos` and enters the pad from the direction of its second-to-last point; points about 10 m apart; `from`/`to` carry no direction (section 8); every hamlet is connected to the hub (rule 6); road kinds are the names in `rules.kinds.road` (highroad, lane, trail) | streets inside the pad; a hamlet usually has one lane, sometimes two (a lane between hamlets) or a highroad junction near it |
| Dungeon entrances | `sites`: `id`, `kind`, `poi` (a POI id from `data/biomes/_pois.json` tagged `dungeon_entry`), `pos`, `ground_y`, `biome`, `seed` (int for the site's generator), `node` | clear of pads, river and basin; at least `rules.dungeons.min_spacing_m` apart; from revision 2 every site has a trail (`node` = the site id, a node at the site's `pos`; the trail ends there, so its approach direction is the trail's last segment) and is reachable from the hub (rule 7b) | no pad, radius or levelled ground for a site (`ground_y` is the design ground there, not levelled); no entrance facing; no interior |

Ids and stability: `version` 1 is frozen. Hamlet ids (`hub`, `hamlet_1`...) follow the nearest-settlement order;
road (`road_N`), bridge, junction, edge and site ids are numbers in the order the planner makes them. The format
promises no id stability across `planner_rev`: revision 2 moved sites and renumbered roads. Within one revision the
same inputs give the same plan byte for byte, on Linux and Windows (section 3). Key F's own data on
`settlement_id` for hamlets and on site `seed` (or position) for sites, and rebuild from the plan rather than
storing road ids. A plan change F asks for in `STATUS_F.md` that changes output raises `planner_rev` here.

## For cloud D (fifth C session: `STATUS_D.md` on `claude/cloud-hub` to 17:40 UTC; tips `cloud-d-plan` `350d174b`, `cloud-d-drawcalls2` `d6265a67`, `cloud-d-sites2` `a9fb04c1`)

- Every D tip holds the planner, inputs, validator, both data files and the dump tool byte-identical to this branch
  (`da27fa6b`); D edited none. The test and PLAN_FORMAT differ only by `d1784842` (RGN-I1 checks edge nodes lie on
  the bounds; section 8 states the walk order), a clean fast-forward of those two files. Plans are the same.
- **D's question (14:06 entry): who fixes "the roster takes the lowest ids, the plan the nearest settlements"?**
  Not the plan: which settlements become plan hamlets is output (version 1, revision 2, golden digests) and stays.
  The plan already picks only among the `settlements` it is given, so no planner change is needed either way:
  (a) the caller passes the roster's own records, `RegionDesign.plan_for` / `make_plan(seed, roster_records, hub)`
  (the four `ValleyMap.build_from_chronicle` picks): the plan's hub and outlying hamlets are then the roster's
  (with 3 outlying at default density all three match; at a density that asks 4, the fourth is `synthetic`), or
  (b) the roster is built from `plan.inputs.settlement_ids` (hub first, then the outlying hamlets in plan order).
  (a) is one argument in D's `region_design.gd`; (b) is an edit to `valley_map.gd` (PC-owned). C's view: (a), by D,
  since D owns the call and it leaves the roster, its saves and every non-region path alone. Plans built from a
  shorter settlement list have other digests: that is an input change, not a format change.
- PLAN_WORLD.md section 8, what belongs to the plan: (1) the square "picture frame": the plan contributes a
  square rim inside its bounds (`terrain.rim_rise_m` 26 m times relief over the outer `rim_width_m` 240 m, by
  Chebyshev distance `max(|x|, |z|)`, so square by construction; varied 40 to 100 % by 340 m noise). The mountains
  past the bounds, the 299 m heights and the straight pass and gorge slots are `RegionDesign`'s. Rounding the
  plan's rim would change `elevation` everywhere near the edge (a `planner_rev` 3): listed under "Open items"; D can
  break the frame in its own country without the plan; (2) the 8.6 m rock step at Belorgard's north rim: the plan's river enters
  the basin at the basin's own upper-reach level, 10.95 (`region_basin.json` `surface_steps`; the live game uses
  the same 10.95 above the falls, `valley_world.gd` water level, bed 10.2 in `falls_bed`), and its upstream
  `surface_y` only rises from there, so the plan's water levels make no step. Likely source (read, not measured):
  the live builder's perimeter foothill rise (`valley_landscape_builder.gd`, step 9 of the height function, 6.5 to
  11 m over the last 32 m to the border) is cut for the east pass and the south-west river exit only, not for the
  river's north entry at about (-82, -256). Belorgard's landscape is PC-owned; D's design can also carve its
  stream through that strip on its own side; (3)
  highroads up to 18 % over 10 m: version 1 gives roads `points` without heights (the ground under them is the
  `elevation` lattice), and the router only charges climbing linearly, with no grade cap. A cap would move roads, a
  `planner_rev` 3: listed under "Open items", not done; D's road bed can ease grades on its own side.

## For cloud D (fourth C session: read-only review of `cloud-d-plan` `6e5d692b`, `cloud-d-pads` `df9d35e8`, `cloud-d-readers` `09d632b2`, `cloud-d-paging` `0bb26f87`)

- This lane's files on D's tips (the four region scripts, the test, the dump tool, both `data/world/region_*.json`,
  `PLAN_FORMAT.md`) are byte-identical to a commit of this branch; D has edited none of them:
  `cloud-d-plan` = `da27fa6b` (current output and validator), `cloud-d-pads` and `cloud-d-readers` = `bd97ed42`
  (revision 2 output, without rule 6c and RGN-I1; same plans, so nothing moves when they take `da27fa6b` or later),
  `cloud-d-paging` = `ad0d6ad7` (revision 1: sites and some road points move when it takes revision 2).
- Keys D reads (`RegionDesign`, `RegionPlaces`, `RegionNames`, `valley_world.gd`): `version`, `bounds.half_m`,
  `basin.skirt_m`/`exits` (`id`, `kind`, `pos`)/`biome`, `elevation.data`/`n`/`cell_m`/`origin`,
  `biomes.data`/`n`/`cell_m`/`origin`/`ids`, `river.points`/`half_width`/`surface_y`/`basin_range`/`depth_m`, hamlet
  `hub`/`pos`/`radius_m`/`ground_y`/`settlement_id`/`name`, node `id`, road `id`/`kind`/`from`/`to`/`basin`/
  `points`/`half_width`, bridge `pos`/`dir`/`length_m`/`half_width`/`deck_y`/`water_y`/`road`/`basin`. Every one
  is in sections 5 to 8 and checked by validator rule 1 (shape). D does not read `sites` yet.
- Readings beyond the key list, each checked against the format: the river's basin points line up with
  `ValleyLandscapeBuilder.river_widths` from `basin_range[0]` (rule 3: the basin's points are copied unchanged);
  the river runs from the north edge to the south edge, so D can carry it on past the bounds (rule 4); the trunk
  kind is taken from the first region road at a gate (rule 6c); `highroad_from` walks highroads greedily in
  `roads` order, the same walk as rule 6c (now written in section 8). **One reading was stated but not checked**:
  `RegionDesign._setup_roads` runs each highroad that ends on an `edge_` node on outward, square to the side of
  the bounds the node lies on (within 1 m); off the bounds it would extend with a zero direction. Section 8 said
  edge nodes lie "on the bounds"; RGN-I1 now checks it on all 34 plans (passes; no output change).
- `RegionSites`/`RegionDesign` hard-code Belorgard's half extent as 256 m (`BEL_HALF`) rather than reading
  `basin.half_m`; both are 256 today and the basin file is not expected to change, so this is a note, not a defect.
- Still open on D's side (unchanged since the third session): `RegionPlaces.hamlet_places` (on `cloud-d-pads` and
  `cloud-d-readers`, called from `valley_world.gd` `_region_hamlet_places` with the plan's hamlets) falls back to
  the plan hamlet's index in the roster when its `settlement_id` is not in the roster, including synthetic hamlets
  (id 0). With a real Chronicle the outlying plan hamlets are the settlements nearest the hub and the roster's are
  the lowest ids, so the fallback names a place after an unrelated roster hamlet. `get_district_at` on
  `cloud-d-readers` already matches by `settlement_id` only (correct).

## For cloud D (third C session: read-only review of `cloud-d-plan` `1b01f14f`, `cloud-d-paging` `0bb26f87`, `cloud-d-callers` `2e27e668`)

- D's branches change none of this lane's files; they are on planner revision 1 (`ad0d6ad7`). Merging revision 2
  moves sites and some road points (table above); D's tests pin no plan digest, so none should need re-taking.
- Every plan key D reads is in the format: `version`, `bounds.half_m`, `basin.skirt_m`/`exits`/`biome`,
  `elevation.*`, `biomes.*`, `river.*` (with `basin_range`), hamlet `hub`/`pos`/`radius_m`/`ground_y`/`settlement_id`,
  node `id`, road `id`/`kind`/`from`/`to`/`basin`/`points`/`half_width`, bridge `pos`/`dir`/`length_m`/`half_width`/
  `deck_y`/`water_y`/`road`/`basin`. Two readings were true but unstated; now written down and checked (rule 6c,
  test RGN-I1): edge nodes found by the `edge_` id prefix, and the highroad walk from a gate to the edge.
- To change on D's side: `RegionPlaces.hamlet_places` (on `cloud-d-paging`) falls back to the plan hamlet's index
  in the session roster when its `settlement_id` is not in the roster. The plan picks the settlements nearest the
  hub; `ValleyMap.build_from_chronicle` picks the lowest ids, so with a real Chronicle the outlying hamlets usually
  differ and the fallback names a plan hamlet after an unrelated roster hamlet (and a synthetic one, id 0, too).
  Either build the roster from `plan.inputs.settlement_ids`, or leave unmatched plan hamlets out.
- Revision 2 trails can carry a footbridge (`half_width` trail + 0.5 m); `RegionDesign` handles every bridge alike,
  so it will deck it like a road bridge.

## Files

| File | What |
|---|---|
| `docs/slice/region/PLAN_FORMAT.md` | The frozen format (version 1). The later lanes build to this |
| `game/world/region/region_plan.gd` | `FORMAT`, `VERSION`, pure sampling (`biome_weights_at`, `dominant_biome_at`, `elevation_at`, `river_at`), digest, JSON codec |
| `game/world/region/region_planner.gd` | `plan(inputs)`: pure, no scene tree, no files |
| `game/world/region/region_plan_inputs.gd` | `build(seed, settlements, focus_settlement_id, overrides)`: the only script that reads `data/` |
| `game/world/region/region_plan_validator.gd` | `validate(plan, inputs, opts)` |
| `game/world/region/tools/dump_region_plan.gd` | top-down PNG of a plan |
| `game/world/region/tests/test_region_plan.gd` | the suite (core list row `test_region_plan`) |
| `data/world/region_rules.json` | every tunable of the planner and every kind name it writes |
| `data/world/region_basin.json` | the Belorgard basin as the planner sees it (control points, bridge, exits) |
| `docs/slice/region/plan_*.png` | six 360 px dumps: seeds 1 and 7 at defaults, seed 5 as `tiny`, `cold` and dense (`settlement.density` 2, `world.dungeon_density` 2), and seed 1 from a real `old_empire` Chronicle |

None of the scripts has a `class_name` (a new global class needs an editor import before a headless `--script`
run can see it). Use `preload`.

## How to run

```bash
G=/home/user/.cache/realmgdx-cloud/godot/godot
# the suite
$G --headless --path game --script res://world/region/tests/test_region_plan.gd
# one PNG (demo settlements), or from a real Chronicle, or with New Journey overrides
$G --headless --path game --script res://world/region/tools/dump_region_plan.gd -- seed=7 out=/abs/plan.png
$G --headless --path game --script res://world/region/tools/dump_region_plan.gd -- seed=1 chronicle=old_empire out=/abs/p.png
$G --headless --path game --script res://world/region/tools/dump_region_plan.gd -- seed=5 world.size=tiny world.climate=cold out=/abs/p.png
# several in one process: writes <out>_s<seed>[_<variant>].png
$G --headless --path game --script res://world/region/tools/dump_region_plan.gd -- seeds=1,3,7 px=360 out=/abs/plan.png \
    "variants=cold:world.climate:cold;dense:settlement.density:2,world.dungeon_density:2"
```

In code:

```gdscript
const RegionPlan := preload("res://world/region/region_plan.gd")
const RegionPlanner := preload("res://world/region/region_planner.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
var inputs := RegionPlanInputs.build(seed, chronicle.get_settlements(), hub_settlement_id, config_overrides)
var plan := RegionPlanner.plan(inputs)           # about 0.5 s for 2 km; {"error": ...} if data is missing
var w := RegionPlan.biome_weights_at(plan, x, z) # K floats, order of plan.biomes.ids
```

The PNG: biomes as colours (legend printed to stdout and drawn as swatches top left, in `plan.biomes.ids` order;
the colours are just distinct, they do not mean anything), relief as shading with a contour line every 10 m, river
blue to scale, highroads dark, lanes tan, trails dotted, bridges white, hamlet pads as ochre rings, the basin as
a grey square with its skirt dotted, dungeon sites as red diamonds.

## Decisions (one line each)

1. Valley extent from `world.size`: `1200 m + 200 m per km`, so the default `medium` is the 2 x 2 km of B1, `tiny` 1600 m, `huge` 2800 m (the schema's own km are the Chronicle's abstract map, where medium is 4 km).
2. Frame: metres, origin at the Belorgard crossroads, `x` east, `z` south, heights in the basin's own vertical frame.
3. Hamlets: 3 or 4 outlying plus the hub (4 or 5 in all), which satisfies "3 to 5 hamlets" whether or not the hub is counted.
4. Which settlements: the hub is `focus_settlement_id` (0 = lowest id, as `ValleySession` picks today); the others are the Chronicle settlements nearest to it on the Chronicle map, each placed in the direction it lies from the hub.
5. Too few Chronicle settlements: the missing hamlets are still planned and marked `synthetic` with `settlement_id` 0 and no name.
6. The river runs north to south through the whole valley and `z` increases along it (the basin fixes both ends); no tributaries or lakes in version 1.
7. The `elevation` lattice (20 m) is bank-level design ground; the consumer carves the channel from the `river` record.
8. Inside the basin square the existing builder is the truth; the plan repeats its river and six roads point for point and marks them `basin`; its own `elevation` and `biomes` samples there are approximations.
9. Only two basin roads reach the basin's edge (west and east), so every region road leaves through those two gates; each gate also gets a highroad on to the valley's edge.
10. Biome count: automatic is 6 (the schema's formula gives 5 for 4 km2, under the B1 target); an explicit `biomes.target_count` is obeyed even below 6.
11. A biome that would lead on under 6 % of the valley gets one coherent patch where it fits best, so every listed biome has real ground.
12. Climate is compressed ("storybook"): 1 m of valley relief counts as 6 m of altitude for the biome envelopes, so 6 biomes fit in 2 km.
13. Coast-required biomes are left out (an inland valley); the basin's own biome is always in.
14. Dungeon sites: `0.75 per km2 x world.dungeon_density` (3 on the default valley); the schema's 3.75 per km2 counts every lair of a world map and would put 15 in 2 km.
15. Dungeon site kinds are POI ids from the local biome's POI table that carry the tag `dungeon_entry` (rules file), never names in code.
16. Numbers are snapped to 1/16 m (heights too) before storing; the digest is SHA-256 over a canonical text with floats as `round(v * 1024)`.
17. No `sin`/`cos`/`pow`/`exp` anywhere in the planner (only `+ - * /`, `sqrt`, `floor`, `round`), so Windows and Linux agree bit for bit.
18. Plans hold `Vector2` and packed arrays in memory; `to_json_text` / `from_json_text` are the lossless JSON form (every int tagged, since a seed can pass 2^53).
19. `scenes/valley/valley_map.gd` is left alone (the audit gave it to this lane, the lane brief says do not wire).
20. Revision 3: Belorgard's bed comes from the live builder's design height (`sample_height`, seed-dependent), read by the inputs builder (the planner stays pure); not from the built voxel field, which needs a full Belorgard build. At seed 1 both give 18.0 m at the border. Rounded up to 1/16 m so the water is never shallower than `reach_depth_m`.

## Knobs honoured

| Knob | How |
|---|---|
| `world.size`, `world.size_km` | extent, decision 1 |
| `world.mountainousness` | relief amplitude (`0.3 + 0.7 x value`) and the upstream river's fall |
| `world.climate` | mean temperature from the schema's `values` table: which biomes fit |
| `world.climate_spread` | size of the temperature and rainfall variation |
| `world.climate_axis` | `north_south` (north colder), `radial` (edges colder), `noise` |
| `world.rainfall` | mean rainfall multiplier |
| `world.dungeon_density` | number of dungeon sites, decision 14 (0 gives none; cap 12) |
| `settlement.density` | 4 outlying hamlets when `density x (size / 2000)^2 >= 1.25`, else 3 |
| `biomes.target_count` | number of biomes (0 = 6) |
| `biomes.enabled`, `biomes.weights` | eligibility and weight per biome |
| `biomes.patch_scale_km` | wavelength of the patchwork noise |
| `biomes.climate_fidelity` | lerp between patchwork noise and climate fit |
| `biomes.edge_blend_m` | blur radius of the weight field |

Not read: `world.river_density`, `world.lake_density` (one river, no lakes), `biomes.overlay_rate`,
`world.poi_density`, `world.aspect`, `world.landmass`.

## Audit claims checked

- "Six roads" of the basin (audit section 4): true, but only `west_bridge_mill` (ends at (-254, 56)) and
  `east_caravan_highroad` (ends at (254, -18)) reach the edge. `north_quarry_road` ends at the quarry (18, -206),
  the switchback at the watchtower, the two lanes inside. So the basin has two road exits, not six.
- `biomes.target_count` automatic (audit appendix, schema doc): `clamp(area / (patch^2 x 1.5), 5, enabled)` is 5 for
  the valley, one short of the B1 target. Not wrong, but it cannot be used as is (decision 10).
- 37 registry biomes (audit section 2): confirmed (4 overlays, 1 underground, 5 coast-required, 27 eligible here).
- `world.size` resizes only the Chronicle map (audit 1a): confirmed; the valley builder's constants are fixed.
- Chronicle settlement records carry `id, name, x, z, population, tier` but no culture or biome
  (`chronicle/gdx/src/chronicle_gd.cpp:115`), so the plan's `culture` is `""` unless the caller adds one.

## Known limits

- Closed in revision 2: roads crossing without a shared node (planner guard and validator rule 6b); the kinked
  bridge approach of a road whose end node is within about 30 m of a crossing (the approach now stops short);
  dungeon sites without a trail (the 48-plan sweep has none).
- Roads must go round the basin square, so a hamlet south or north of it reaches a gate by a lane that passes
  the basin's corner (looks fine in the dumps: the lane hugs the skirt).
- The upstream river is drawn from the basin's falls level upward; the basin's own falls and millpond are not
  described beyond nominal widths and two surface levels.
- No tributaries, lakes or fords (`world.river_density`, `world.lake_density` not read).
- A trail that crosses the river (last resort only) gets a bridge as wide as the trail plus 0.5 m: a footbridge.
- Lanes and trails sometimes run as long straight lines along the 20 m routing grid's axes (seen this session in
  seed 11 dense: a lane down the basin skirt's east side and a trail running due west to a site). Correct and valid,
  but it reads as drawn rather than grown; softening it would change output (a `planner_rev` 3), so it is left.

## Open items (each would change output, so each is another `planner_rev`; none done, none judged worth breaking D and F for now)

1. The rim is square: `_build_elevation` raises the outer 240 m by Chebyshev distance. A rounded or broken rim
   (distance mixed with noise, gaps where the highroads and the river leave) would help D's "picture frame".
2. No grade limit: the router charges climbing linearly (`roads.slope_cost` per metre of rise between 20 m grid
   nodes) but caps no grade, and D measured up to 18 % over 10 m on highroads. A cap or a steeper-than-linear
   climb cost would move highroads and lanes.
3. Straight runs of lanes and trails along the routing grid's axes (see "Known limits").
4. Ground beside the upper river can lie under the river's surface (D, PLAN_WORLD.md 8a item 2: 2 m under at
   (24, -328)); the lattice's base follows a smoothed river level. A floor that never dips under the river's
   surface within 150 m would move the elevation (another revision).
5. Roster and plan hamlets differ with a real Chronicle: not a planner item (answer under "For cloud D", fifth
   session); listed here so it is not lost.

## Review of the dumps (fifth C session, on `eded9318` = integration `0df08346` merged, output unchanged)

Seven dumps at 520 px, each opened and looked at: seeds 3, 8, 15 as `cold` and dense (`settlement.density` 2,
`world.dungeon_density` 2), and seed 8 from a real `old_empire` Chronicle (hub Noriaholt; Zanarthas, Evoias,
Ashilstead). All seven `valid=true`, no error; 6 biomes in each; 3 sites (cold, Chronicle) or 6 (dense).
- The river runs unbroken from the north edge to the south edge, widening downstream, through the basin square.
- Both gates go on as highroads to the west and east edges; every hamlet ring has a lane; every red diamond has a
  dotted trail; lanes crossing the river have white bridges (seed 3 dense, seed 8 Chronicle, seed 15 cold).
- Biomes in soft patches that follow the relief; `cold` shows the taiga and pine upland swap.
- Seen again, known (Open items 1 and 3): contours bunch into an even band along all four edges (the square rim),
  and some trails run as straight north-south lines on the routing grid (seed 15 cold west sites, seed 8 dense
  east sites and the north-west hamlet's lane). No new defect; the committed PNGs were not regenerated.

## Review of the dumps (this session, `2d900ce6`, 13 seeds x default/tiny/cold/dense at 360 to 720 px)

- The river is continuous from the north edge to the south edge, widens downstream, and meets the basin's river
  without a gap; it meanders without loops.
- Every hamlet has a lane to the road net; both basin gates continue as highroads to the valley's edge; every
  road crossing the river has a bridge (white) square to the water.
- Biomes form patches of a few hundred metres with soft edges; the basin square keeps its own biome; no single
  speckled samples.
- Defect found and fixed: at `ad0d6ad7` many dungeon sites had no trail: default seed 7 two of three, default
  seed 3 one, and one each in the tiny or dense variants of seeds 2, 4, 5, 9 and 11 (8 of 17 plans dumped). At `2d900ce6` none in a 48-plan sweep (12 default seeds, 6 seeds each of
  warm, cold, dense, tiny, huge, mountainous), and all 48 pass the validator including the new rules.
- Defect found by the new rule 6b and fixed: seed 1 warm, a lane ending 20 m past a bridge ran past its junction
  and hooked back across a trail.

## Review of the dumps (fourth C session, on `609f348c` = integration `e5dcbf03` merged, output unchanged)

24 dumps at 520 px, seeds 2, 4, 6, 9, 13, 21 x (default, `tiny`, `cold`, dense = `settlement.density` 2 and
`world.dungeon_density` 2), each opened and looked at; all 24 plans `valid=true` with no error, every site
`node` set (66 sites in the variant run, 18 in the default run).
- River: one unbroken blue line from the north edge to the south edge in all 24, widening downstream, joining
  the basin's river at both ends of the basin square, meandering without loops.
- Belorgard: the basin square with its dotted skirt at the centre of every dump, its six roads and bridge as before.
- Roads: both gates go on as dark highroads to the west and east edges in every plan; every hamlet ring has a lane
  to the net; every red site diamond has a dotted trail (where a trail was hard to see on a dark biome, seed 4
  `cold` site_1 and seed 9 `tiny` site_2, a 3x crop showed it running to its junction on the highroad: the dump
  draws trails thin and dark, a drawing matter only). Every place a lane crosses the river has a white bridge
  square to the water (e.g. seed 4 default three bridges, seed 6 dense the north-west lane's bridge).
- Biomes: six in every plan, in patches of a few hundred metres with soft edges, following the relief (valley
  floor one biome, the slopes and heights others); `cold` swaps in glacier, taiga, pine upland as it should.
  `tiny` shows the same layout shrunk to 1.6 km.
- Hamlets: 3 outlying plus the hub in the 18 default, `tiny` and `cold` dumps, 4 outlying in all 6 dense ones;
  no ring touches the river or the basin. Sites: 3 on the default and `cold` valleys, 2 on `tiny`, 6 dense.
- No defect found; nothing changed in the planner. Still seen (known limit, below): some lanes and trails run as
  long straight lines along the 20 m routing grid's axes (seed 2 west lane, seed 13 west trail between two sites).

## Review of the dumps (third C session, `ab654911`, output unchanged)

Six fresh dumps at 600 px (seeds 1, 3, 11, each `cold` and dense) looked at one by one: the river runs unbroken
from the north edge to the south edge and joins the basin's; every hamlet ring has a lane, both gates go on as
highroads to the edge, each crossing has a white bridge square to the water, no hamlet ring touches the river, the
basin square sits at the centre, six biomes in soft patches. No defect found; the committed PNGs were not
regenerated (output did not change).

## Tests added this session

- RGN-I1: on all 34 plans the suite makes (golden seeds, ten sweep seeds, every knob case, the Chronicle plan, the
  empty-settlement plan): gate roads are highroads; the highroads from each gate reach an edge node of their own;
  edge ids match their kind; `synthetic` iff `settlement_id` 0. RGN-I2: a plan with its highroads turned to lanes
  is refused (test and validator rule 6c).
- RGN-H1 also refuses `add_child`, `get_node`, `instantiate`, `ResourceLoader.` and `ClassDB.` in the planner,
  `region_plan.gd` and the validator.
- Requirements against tests: each knob gives a plan of its own (RGN-F1, 19 cases incl. `world.size`,
  `world.climate`, `settlement.density`, `world.dungeon_density`, `biomes.target_count`) and its effect is checked
  (F2 to F10); determinism in one process (D1, D4, G4) and across processes and sessions (D3: digests measured in
  earlier processes, matched again in every run); purity (H1 source scan); 3 to 5 hamlets from the Chronicle's own
  settlements (B2, G2, G3 on a real `old_empire` Chronicle).

## Shared files edited

- `tools/ci/run_godot_headless_ci.ps1`: one core row, `test_region_plan`.
- `docs/FORK_DRIFT.md`: the generated "GDScript files scanned" count, 1450 to 1455 (five new scripts); the
  `fork_drift doc check` gate fails without it. Other lanes that add scripts will touch the same line.

## Frames owed

None: no visuals change. The PNGs here are the tool's own output, not game frames.
