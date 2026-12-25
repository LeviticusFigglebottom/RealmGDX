# Settle lane: the region's settlements as real places

Lane `claude/prod-settle`. Region on only (`REALM_REGION=1`); with it off the game is byte-equal (shipped caches: the
same 14 files' contents by sha256; their names move whenever `data/world` changes, so the lead rebakes).

Design notes: `docs/slice/b1/SETTLEMENTS.md` (cloud F's planner and this lane's knobs). The dressing:
`game/world/settlement/dress/settlement_dress.gd`, data `data/world/settlement_dress.json`, gate
`game/world/settlement/dress/tests/test_settlement_dress.gd` (the rule plus one planted fault per rule).

## Pictures

`REALM_REGION=1 godot --path game --script res://world/settlement/tools/settlement_photos.gd -- out=<dir>
--saves-root=<dir> --prefs-dir=<dir> hours=12 extra=1` gives per settlement: a_entrance, b_square, c_inn, y_yard (a home's
back yard, from `SettlementPlanner.plots_of`), d_approach, e_middle, f_above. `breakdown=1` adds draw calls by layer.
The walk test (`settlement_walk.gd only=hamlet_3`) rides to a settlement, talks, uses a stall and a bed, walks in at the
inn's door.

## Round two (December 18)

Taken over from a session stopped by its usage limit (its uncommitted edits finished and committed in f67ff218).

Done:
- Merged integration abe8c832 and cloud F bbaffaa7 (inn variants, house looks, `plots_of`, F's craft-job key fix; the
  perf lane's 6b6514bd fixes the same bug another way and was not cherry-picked: `RegionSites.prefab` also sets the
  job's `keys`).
- Dressing on F's plot hook: every plot's `keep_free` (door apron, the real door path's steps, the street strip) is
  solid to the dressing and audited (planted fault). Market stalls on the square, the trade's goods or a cart beside.
  Inn rail: more spots, then along a side wall; an inn whose horses the animals' plan rings counts as tied up. Denser
  trees, shrubs and yard things; hay wagons for grain.
- A dressed site draws its buildings as one shadow-casting mesh and its props and dressing as one more.
- Fenothas inn door: the door fell back to the plan's (walk_in false) because `SettlementDoors` keyed a dressed
  house's prefab by its raw part, while `RegionSites.prefab` grows it under its look. Fixed (`SettlementDoors.key_of`).
- test_region_safety W1 flake: a race between the held arrival's block and a neighbour started beside it (JOBS = 2).
  Proven by a planted delay; patch for cloud D in `requests/cloud-d_held_block_alone.patch` (not committed: D's file).
- Draw-call asks for cloud D and the overworld's owner in `requests/cloud-d.md`.

Open / not mine:
- Cloud D's places fix (`claude/cloud-d-places`, WIP 1a336dcd) has not landed: inside a settlement the game still says
  Belorgard (walk test: "place name now 'Belorgard'"). Test when it lands.
- The inns' front set (trough, hay block, mounting block) reads as plain boxes: creatures lane's pen kit.
- Deer graze in Ithenholt's square: wild animals inside a settlement (creatures / AI).

Still looks wrong (judged on the round-two pictures, noon, seed 1):
- Too much open grass between plots: the places are 46-70 m across for 6-11 buildings. Next lever is mine: tighter
  `patterns.*.spacing` / plot gaps in `settlement_rules.json`, then rerun F's planner, looks and places suites.
- Many homes still show no ring round the yard from the street side (the ring needs room the plot hook now keeps free).
- The name board's plaques read as blank white panels.
- Fenothas inn: the door now comes from the grown prefab and the walker gets inside (picture), but stops about 1.1 m in,
  short of the walk test's point 1.9 m in: the coaching inn's first bench and table stand close in line with the door.
  That interior is Belorgard's tavern grammar (shipped cache), so not changed here; the walk check stays red.

Where I stopped: all of the above committed and pushed; pictures in the worktree's `.userdata/sheet_r1before_h*.jpg`
(round one) and `.userdata/sheet_r2dress_h*.jpg` (now). Gates run this round: settlement dress, doors, build, looks,
places PASS; test_region_safety 3/3 PASS plus the planted-race runs; datalint 0; raw_rng_lint 0; shipped caches the same
14 contents (names moved by the data hash: lead rebake).

## Round three (December 18)

Spacing (`data/world/settlement_rules.json`, measured with `tools/settlement_extent.gd`, seeds 1-8, 24 settlements;
"built radius" is the farthest building corner from the centre):

| | built radius mean | worst | buildings |
|---|---|---|---|
| round two | 52.7 m | 73.5 m | 6-11 |
| round three | 40.8 m | 52.1 m | 6-10 |

Tighter pattern spacing and setbacks, shorter arms, rings 13.5 m (green) and 12.5 m (ring), and `plots.retry_step_m`:
a plot that meets its neighbour slides on 1.5 m and tries again (a small edit in cloud F's planner, marked). The houses
now stand 3.5-7 m apart. Not reached: a hamlet inside 30-40 m across. The street forms still run 45-52 m from the
centre, and the green forms are bounded by their 11 m centre piece plus the ring road.

`plots.yard_half_m`: the planner's yard piece takes its own size (the 12 m shepherd fold had a 3.5 m rect). Once the
plots were close, it stood across a neighbour's door path (doors test, caught with a new "what blocks" message). It
also keeps off earlier door paths now.

Fences: every home's ring is laid in a first pass, before any yard is filled, and encloses the planner's own yard piece.
A home with no room for a full ring gets a front fence, with its gate where the door path crosses it (audited, with a
planted fault). The kind is drawn from trade weights mixed with `boundary_biome` and `boundary_culture`. There is a new
wattle hurdle (`DressProps.wattle`).

Name board: the settlement's name is painted on both faces as a Label3D, in the codex title face (IM Fell English SC,
`UiArt.FONT_TITLE`). The board is a plain face with a sill under the lettering.

Inn door: region inns only (`grow_structure` sees `wealth`, which only region settlements pass). In the M4 tavern, the
first table moves onto the rug by the hearth and the cat moves by the fire. Region off is unchanged (shipped caches: the
same 14 contents by sha256; only the manifest's names moved).

Judged on the pictures (`.userdata/sheet_r3final_h*.jpg`, `sheet_r3final_boards.jpg`, noon, seed 1):
- The name boards read: "Draunbrook" dark on the pale board, "Fenothas" cream on the dark one. Ithenholt found no
  clear spot for its post this time, so it has no board.
- Fences show along fronts and yards: rails and wattle in Fenothas, rails in Ithenholt's yard.
- The places are tighter by the numbers, but the photo seed's three barely moved. Ithenholt (a 6-building street) is
  the same layout, and Draunbrook's green is still a ring of houses round open grass. They do not read as 30-40 m.
- Draunbrook's back-yard view shows a tall checkered screen on posts beside a house. It was in the first round-three
  pictures too; not yet identified.

Walk test (Fenothas, `only=hamlet_3`): still red, for a new reason. The walker now stops at the foot of the inn's
entrance steps: the ground is at y 10.0 and the sill at 10.4. In round two the ground there was level with the sill and
the walker got 1.1 m in. So the moved table is not proven by the walk. The doors suite's doorway check passes.

Gates this round: settlement planner 18/18, looks 10/10, places 8/8, doors 28/28, build 8/8, dress PASS; datalint 0;
raw_rng_lint 0; shipped caches the same 14 contents. Not rerun: region safety, pages and sites, because nothing in the
pager or block code changed.

## Round four (December 18)

Orders: wattle as a woven hurdle, a name board everywhere, compact hamlets (mean radius 30 m, worst 38 m over seeds
1-8), steps at region inn doors so the Fenothas walk passes, keys compatible with the worldgen `plan` input.

Done (commits e74f6460, the merge of integration 4881c47a as 19ed0fe7, 679274ce):
- Wattle (`DressProps.wattle`, cache key `wattle2`): eight horizontal courses woven round two oak stakes, in the
  planks' browns, 1.13 m, the same height as a rail fence post (the dress test checks it). Collision 1.1 m.
- Name board: if no spot by the arrival is clear, it goes on the verge of the arrival street, 2-4 m off its edge
  (`_entrance`, with a `_level` check). The audit wants exactly one board per settlement reading its name; planted
  faults: no board standing, a board with another name.
- Planner knobs in `plots` (settle lane, marked in F's file; absent = as before): `yard_at` "behind", `round_centre`,
  `arm_start_m`, `side_cursors` (each side of a street its own cursor), `arms_by_count` (arms grow with the place's
  plot count). After the merge: a landmark or work that meets a neighbour slides twice the retry step, the head's
  patience grows with the sides past four, and the fishery is never farther from the water than the centre.
- Region doors: `RegionSites.door_ramp` puts a collision-only ramp from each dressed structure's sill to the ground.
  The cottage grammar keeps 2 m clear inside the front door (`door_clear`, region only), and the M4 tavern's front
  table and stools move off the door lane (region only). The doors test checks every inn's way 0.8 m past the inside
  step at knee and hip height.
- Front fences leave the straight way from the step to the street open; small plots get small things by the walls.

Numbers (`settlement_extent.gd`, seeds 1-8, merged tree): mean built radius 38.0 m, worst 50.1 m (round three 40.8
and 52.1). By kind: green 32.7 m mean (worst 34.6), street 39.6 m, cross 42.8 m. The street and cross places with 8
or more buildings reach 44-50 m, because the arms lengthen with the plot count. The target is not met for those.

Gates on the merged tree: planner 20/20, looks 10/10, places 8/8, build 8/8, dress PASS, region_sites PASS;
datalint 0, raw_rng_lint 0, input_lint --strict-raw 0. Doors 29/30: seed 1 hamlet_1_b4's straight way to the
street is blocked 1.7 m out by its own cottage (a forward wing or porch beside the door); diagnosis in progress.

### Where I stopped (keep current)

- The lead's "checkered screen on posts" was the fish net poles, not the wattle (crop of Draunbrook's y_yard view,
  round four). The net is now an open diamond mesh on 1.6 m poles (475fa4e2). The new wattle is the brown woven
  panel in `hamlet_3_12_w_wattle`.
- Integration 6453f306 merged (0f8bb165, no conflicts; the worldgen bridge's `plan` path sets its own arm length
  and target, so my `plots` knobs stay compatible: they only apply where no plan is given or shape the plots inside it).
- Gates on 6453f306 merged (done): planner 20/20, looks 10/10, places 8/8, doors 29/30 (b4 below), build 8/8,
  dress PASS, region_sites PASS; extent the same 38.0 m mean, 50.1 m worst. Shipped caches: a scratch bake makes the
  same 13 contents by sha256 as game/shipped_cache (names differ: lead rebake as usual), so region off is unchanged.
- Walk, inn door: the walker gets inside to the inside step (y 10.4 on the sill, so the ramp works). The walk picture
  showed the boxed stair's side 1 m in. Fixed (55bff8aa): region stairs keep their screen out of the door's
  keep-clear. Still red after that. Rays from where it stopped to the goal were clear at 0.35, 0.7 and 1.2 m: the
  walk's own arrival radius (0.8 m) was larger than its pass radius (0.6 m), so it stopped where it counted as a
  fail. Now it walks to 0.3 m (uncommitted when written: `settlement_walk.gd`). Rerun: `.userdata/walk8.sh` to
  `.userdata/walk_r4p`.
- Photos `.userdata/r4m` (`walk5.sh` tail) wait for a render slot.
- Then: sheets (`python ../tools/tile.py OUT .userdata/r4m f_above`, and `w_wattle n_board y_yard`), the
  shipped-cache check (region off byte-equal), update this README and `requests/lead_settle_r4.md`, push, hand back.
- Known red before the merge: doors 29/30, seed 1 hamlet_1_b4. The straight line from its step to the nearest
  street point clips its own cottage 1.7 m out. The way straight out 2.5 m and then to the street is clear. The check
  is left strict.
