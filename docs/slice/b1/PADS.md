# B1 pads and sites: what a hamlet needs to stand on a region page

Lane `pads`, branch `claude/cloud-d-pads`. PAGING.md section 6 item 3: pads in the kernel, then site plans, craft and
boundaries per page. The hamlet lane designs hamlets; this lane gives it the machinery, proved with **one small
farmstead** on page (1, 0). The region is still off by default (`REALM_REGION=1` or `opts.region`).

## 1. What exists

- **Pads in the cell pass and the kernel** (df9d35e8). A pad is world data, 8 doubles:
  `[x, z, radius, height, material or -1, half x, half z, apron]` (metres; a rectangle when `half x > 0`, then
  `radius` is unused). `RegionPageField` takes every pad that can reach the page or the strips its neighbours read of
  it, whichever page its centre is on, so both sides of a border level the same cells. `RegionKernel.cells_padded`
  is the C++ copy, bit for bit; a library without it leaves padded rectangles to the GDScript.
  A cell is levelled exactly as Belorgard's own pads level it: inside the pad the height is the pad's, the step unit
  is 1 (0.25 m), the material is the pad's; over the apron the height eases back to the ground (smoothstep); a road
  keeps its bed across a pad; later pads are laid over earlier ones.
- **Site plans** (`game/world/region/region_sites.gd`, this lane). `RegionSites.plan(design)` runs at the end of
  `RegionDesign.setup` and fills `design.sites` and `design.site_pads` from the plan and the seed alone.
- **Craft per block, but never in the block's way** (branch `claude/cloud-d-sitecost`, section 9). A site belongs to
  the block that holds its centre (`RegionPager._assign_sites`, one `SiteRun` each). The block's own task builds only
  its ground, water, collision heights and flora; it goes live without waiting for any prefab. The site follows on
  its own task once the block is live and the prefabs **it** needs have grown (`_want_sites`), merged per material
  (`RegionSites.build`): one mesh for the voxel material, one for the glow, whatever the site's size, and **one**
  static body for every solid face of the site. The commit adds the body's faces in steps of 256 triangles, then
  the node, the body and the stand-in's fold in one step; freeing the block frees the node and the body with the
  rest of the block. A site that straddles a block or page border is therefore built once and whole. Until the site
  is live a fence box over its footprint keeps walkers out and `collision_live` holds arrivals over it (an arrival
  off the site is set down with its block). Prefabs are grown once a world and shared (`RegionSites.prefab`, a lock
  per prefab), read from the craft job's disk cache when it has them, one at a time on a high-priority worker thread
  in order of need: a site in a block that holds an arrival first, then by the distance from its footprint to the
  nearest focus point (any number of players), the rest of the valley's last. Each grown prefab's surfaces are read
  back once, one main-thread step a surface.
- **Far stand-ins** (section 9). Each page with sites gets one mesh of all of them ("FarSites_px_pz"), built on a
  worker once its sites' prefabs are read: a coloured height field of the site in 0.5 m cells (roof tops and
  colours, wall colours, hedge, yard) that reads from 400 m to the ring, and one MultiMesh of chimney smoke
  ("SiteSmoke_px_pz").
- **Keep-outs.** Each block's scatter instance gets the `keep_rects` and `keep_clear` of every site within 8 m of the
  block (`RegionSites.keep_outs`), the same inputs Belorgard's flora and cover already read. No scatter code changed.
- **Boundaries.** `VoxelOverworld.boundary_pick` is Belorgard's choice of boundary piece (wall, wall cap, hedge with
  its 1-in-23 gaps, fence post and rail), taken out of `_build_dressing` unchanged so a region site picks pieces the
  same way. Belorgard's boundaries are byte-identical (load digest below).

## 2. The contract

**Who may place a pad.** Only `RegionSites.plan`, at the end of `RegionDesign.setup`, before any page field or border
strip exists. Pads never change at run time: a page built with one pad list and a neighbour built with another would
disagree at the seam, and a page cache would go stale. The plan's own hamlet levels (`design._pads`, from
PLAN_FORMAT `hamlets`) are design ground and stay separate.

**How far it may reach.** `RegionSites.pad_reach`: its extent, its apron, the cell pass's margin (4 cells, 1 m) and one
more metre. `RegionSites.pad_allowed` refuses a pad whose reach touches Belorgard's square (+-256 m: its cells are
frozen) or leaves the open pages. Every pad of a site must pass, or the site is not placed.

**How far a site may reach from its block.** Its collision and meshes live with the block that holds its centre. A
block is wanted inside 416 m of a player and let go beyond 480 m, so a site is always loaded when anyone stands on
it. Keep a site within about 64 m of its centre; a hamlet larger than that should be several sites (one per lot
group), each owned by its own block.

**What a hamlet lane must supply** (one Dictionary per site in `design.sites`, all world coordinates):

| Key | What |
|---|---|
| `id` | unique, stable for the seed (`farmstead_695_218`) |
| `pos`, `rot`, `seed`, `y` | centre on the 0.5 m lattice, quarter turns (local +Z is the way in), seed, level (m) |
| `half` | the main pad's half extents, world axes |
| `parts` | ValleySitePlan site records with world `pos`, `rot`, `seed` and `y`: `kind` structure or prop, `type` any VoxelCraft kind |
| `hedge`, `posts` | 0.5 m lattice cell centres, `hedge` in chain order (other run types go through `boundary_pick`; only hedge is wired) |
| `gate`, `door`, `track` | the way in, for tests and later for NPCs and navigation |
| `keep_rects`, `keep_clear` | what flora and cover keep off |
| `pads` | its pads in laying order (track first, yard last) |

And it must check, as `_try_farm` does: every pad allowed; the site and 2 m round it at least 3 m from a road's edge;
12 m from the river and dry; not within 60 m of a plan hamlet's pad or 50 m of a bridge; ground relief under the yard
at most 2.5 m; the way in climbs at most 16 %. All draws through `RealmRng` with the site's own entity id.

## 3. The proof farmstead (seed 1, default plan)

Placed by `RegionSites.farmstead(design, (1, 0))`: 160 seeded draws, the first half beside the page's lanes, then
beside any road; for each a road point, a side and a gap; the yard faces the road (rounded to a quarter turn) and
steps back until it is 3 m clear. Seed 1 is accepted at draw 3, beside `road_10`.

| | World position (x, z) | |
|---|---|---|
| yard centre | (695.5, 218.0) | level 40.75 m; yard pad 26 x 20 m, x 682.5..708.5, z 208..228, apron 4 m, YARD ground |
| gateway | (695.5, 208.0) | 5 m wide, a fence post each side; the way in faces -z |
| track | (695.5, 208.0) to (695.5, 186.5) | 21.5 m of DIRT pads, from the road bed at 39.75 m up to 40.75 m (4.7 %) |
| house | (690.0, 223.0) | cottage, seed 23, turned 2; its door at (690.0, 219.5) faces the gateway |
| byre | (701.5, 223.5) | longhouse (house and byre under one roof), seed 32, turned 2 |
| woodpile, trough, hay rick and wain | (685.25, 222.5), (704.5, 217.5), (702.0, 212.0) | |

The hedge runs round the yard 0.75 m inside the pad's edge (160 cells). The site digest at seed 1 is
`feed55dc29d40111`; seed 2 places it at (624.0, 77.5). Seed 3 finds no spot on page (1, 0) (relief or roads at all 160
draws), so it has no farmstead: that search costs 729-773 ms in `RegionDesign.setup` (a found site costs 18-25 ms).

## 4. Costs, measured headless (this container, 4 cores shared with other helpers)

- Site plan at design setup: 18-25 ms when the spot is found early (seed 1, draw 3); 773 ms for a seed that finds none.
- Worker, the site's own task: **12-16 ms per site** without visuals, **140-186 ms** with them merged (22-76 ms as
  before, each part its own mesh); a page's stand-ins and smoke 208-219 ms (seed 1, page (1, 0)).
- Prefabs, once a world, by need: cottage 60-130 ms, longhouse 3.8-5.5 s cold (its grammar; the craft job's disk
  cache keeps it after the first time), props 3-268 ms. No block waits for them any more: before this branch a
  block's task grew or waited for its site's prefabs and shared the pool's single low-priority thread (4 cores) with
  the warm-up, so a block holding a site waited for the warm-up (7.2 s in the first test run; about 60 s on cloud F's
  branch with three settlements). Now, with every growth made 6 s slower in `test_region_sites`, an arrival in the
  farmstead's block but off the site is set down in 0.66-1.15 s (its block live in 0.64-1.13 s), while the site comes
  at 30.4-30.6 s and the arrival on it is held until then. The first hold of that test (nothing slowed, page field
  cold) is 3.0-3.2 s; the farmstead then follows its block by 2.1-3.1 s (the longhouse growing).
- Main thread. **The commit: 130-190 us** (the node, the body, the fence, the stand-in's fold). Before it, the site's
  collision in steps of 256 triangles: 142-284 steps, about 200 us each, 29-68 ms in all (one at a time within the
  pager's 1.5 ms budget a frame). The old figure here, 7-22 us for adding the body, hid the real cost: the physics
  server builds a concave shape's tree on the main thread whichever thread asks for it, so adding the farmstead's
  body in one step took 75-137 ms (measured now). The stand-in's fold: 12-26 us. Reading the prefabs' surfaces back:
  9 steps, once a world, 27-77 ms at most (the longhouse's surface; the first read also runs whatever the rendering
  server had queued), 53-117 ms in all, headless; on a GPU it is a buffer read-back, not measured here. Nothing in
  any of these grows with the size of a block or with the number of sites (a step is one surface of one prefab, or
  256 triangles).
- Draw calls (calculated, headless): the farmstead was 8 meshes and **10 calls** (6 surfaces casting shadows, each a
  call per cascade); merged it is **2 calls** (the voxel material, casting shadows: 1 a cascade; the glow, no
  shadows). Its stand-in is 1 call for the page's sites (0 while all of them are live); its smoke 1 (to 260 m).

## 5. Gates

| Gate (head after merging cloud-d-plan 643f7514) | Result |
|---|---|
| test_region_sites (new) | 18 of 18, PASS |
| test_region_pages | 39 of 39, PASS (one check added: Belorgard's shipped field cache is used with the region on and off and equals a fresh build) |
| test_region_sweep | 10 of 10, PASS |
| test_region_valley_build | 8 of 8, PASS (one spot and one check added: the farmstead's craft drawn with visuals on, every surface with a material, no error printed) |
| Belorgard with the region off (`load_digest_probe`, every line, `tree` included) | equal to the lines taken on 6e5d692b's code |
| `tools/ci/shipped_cache_check.sh` | PASS: 13 files, rebaked bytes equal the shipped ones |

test_region_sites checks: same seed and plan, same digest; another seed, another place; all pads allowed; kernel and
GDScript cut the site's page alike; 0 differing border cells; Belorgard's field unchanged with the region on; the
ground at the 4 yard corners, the 8 building corners, the door and the gateway is the yard's level (0 off); the track
climbs in steps of at most 0.25 m; with the block live, the roof, the door's ground, the front wall and the hedge are
solid; a horse-sized box (1 x 1.4 x 2.4 m) passes from the road through the gateway to the door meeting nothing but
ground; no flora box in the yard; the body is gone when the block is let go and back when it returns; the pager
holds as many nodes after two loads as before.

## 6. Not done

- No fires for region sites. Smoke rises from every building whose prefab has a chimney-sized cap (VoxelCraft's
  rule), not from a plan's `smoke` list as in Belorgard: the farmstead has 2 chimneys, 52 puffs.
- Merging reads each prefab's surfaces back through the rendering server, once a world, one surface a step: the
  longhouse's is a 27-77 ms step headless (a hitch, once). A `VoxelVolume` call that returns arrays (gdx, not this
  lane) would move it to a worker.
- The far ring (past +-1280 m) does not show sites; the pages' stand-ins do, to the ring.
- The merged site casts shadows from its props and hedge too (they did not before); one mesh, so it costs no call.
- The far stand-in has 128 slots a page (a 129th site shares slot 127 and folds with it).
- Off live ground `ValleyWorld.ground_y_at` answers from the design, which knows no pads: over the farmstead the
  answer can be off by the pad's cut or bank (at most half the allowed 2.5 m of relief) until the block is live.
- No people, animals, navigation (`TownNav`) or save deltas for sites. The gateway is an opening between two posts,
  not a gate that swings.
- One site kind, one page. `VoxelOverworld._cell_key` and the `clampi(.., 0, 7)` boundary keys are Belorgard's and stay
  so: region sites never go through them (they are keyed by their block).
- Visuals were built headless only (no renderer): nobody has looked at the farmstead, its merged mesh or its stand-in
  yet. See section 8.

## 7. Later: a shipped store for pages and sites (design note, no code)

Integration ships Belorgard's field, craft prefabs and the inn's volume in `game/shipped_cache/`, keyed by what they
hold and a hand-raised `CONTENT_VERSION` (core/shipped_cache.gd). A region page could use the same store:

- **One set of files per page**: the page's cells after the bump fix (`tiles_h`, `tiles_m`, `tiles_r`) and its four
  side and four corner strips, in one file, as Belorgard's field file holds its tiles.
- **Key**: kind `page`, identity `page x|page z|seed|plan digest|RegionDesign.VERSION|RegionSites digest`. The plan
  digest covers roads, river and hamlets; the site digest covers every pad that reaches the page (or, tighter, the
  digest of `RegionPageField.world_pads` for that page). Any change to them is another file, never a stale one.
- **Site crafts** are already prefab-keyed: the craft job's shipped `craft` files would serve region parts as they
  serve Belorgard's, when the bake grows them (the bake would have to open the region and warm `RegionSites`).
- Only the default seed and plan would ship, as today; others take the cold path (the kernel builds a page in about
  1 s on a worker). The CI check rebakes and compares bytes, so a design change that moves cells fails there.

## 8. Views for the PC lead (region on: `REALM_REGION=1`, seed 1, default New Journey)

Ride out along +x on the highroad, then onto the lane `road_10` (it crosses page (1, 0) from (800, 120) to (647, 233)). Hour: 10:00 (low enough sun for
the buildings' shadows on the yard).

1. **The way in**: stand on the lane at (695.5, 186.5), eye height, look along +z: the dirt track climbing to the
   gateway, the hedge either side, the house to the right (lower x) and the byre to the left.
2. **The yard**: stand in the gateway (695.5, 208.5), look along +z towards the house door at (690.0, 219.5): yard
   ground, woodpile, trough, hay rick, nothing floating at the house's footing.
3. **The pad's edge**: from (715, 200) look back at the yard's corner (708.5, 208): the apron where the pad meets the
   slope; whether the cut or bank reads as ground, not a step.
4. **From afar**: from (740, 170), about 60 m off, look towards (695.5, 218): the farmstead in its country, the hedge
   line, trees kept off the yard.
5. **On horseback** through the gateway into the yard and out again: does the horse pass, does the camera clip the
   hedge or the posts.

6. **The stand-in from afar** (this branch): from Belorgard's east side (250, 150), eye height, look towards
   (695.5, 218), about 450 m: the farmstead as its stand-in (roofs, walls, hedge, yard). Then ride towards it along
   the highroad and lane and watch the moment its block goes live (about 416 m) and the site follows: no double
   image, no gap, nothing popping into being; the yard's stand-in lies 0.25 m under the live yard until the site comes.
7. **From 1.2 km**: from (-500, 218) look east towards (695.5, 218), far plane at the horizon: does the farmstead
   read at all (it is 26 x 20 m), and is the roof colour right.
8. **The chimney smoke**: from view 4, at 10:00 and at dusk: the two chimneys' smoke (one MultiMesh for the page).

The PC lead decides: whether a 5 m opening between posts reads as a gateway or wants a gate piece; whether the yard's
YARD ground should stop at the hedge (it runs 0.75 m past it, to the pad's edge).

## 9. Site cost and the far stand-in (branch `claude/cloud-d-sitecost`)

**Per-site readiness.** `RegionPager` keeps a `SiteRun` per site. A block's task no longer builds sites; the site is
built by its own task (`_site_task`, SITE_JOBS = 2 in flight) when its block is live and every prefab it needs is
grown and read back. Prefabs grow one at a time on a high-priority worker thread, in order of need (`_want_sites`:
a site in a block that holds an arrival first, then nearest a focus point, the rest after), so a growth never holds
the pool's one low-priority thread the block tasks run on (4 cores: `low_priority_thread_ratio` 0.3). The site's
collision goes in in steps of `RegionSites.SHAPE_TRIS` (256) triangles, then one step commits the node, the body,
removes the site's fence and folds its stand-in. A block let go or asked for again meanwhile (`Block.gen`) drops the
result. While the block is live and the site is not: a fence box over the site's footprint (`keep_rects`, grown
1 m) keeps walkers out and `collision_live` is false over it, so `ValleyWorld.arrive` holds an arrival there until the
site is in; elsewhere on the block it is set down with the block. Multiplayer: the order uses every focus point and
every held arrival; nothing reads a camera.

**Merged per material.** `RegionSites.build` puts every part (the prefab's surfaces, read back once a world) and the
hedge and posts into one `Kit.Batch`: "SiteMesh" (voxel material, casts shadows) and "SiteGlow" (glow, no shadows).
The farmstead: 10 calls before, 2 after; any site: 2 (the two materials), whatever its size. Lights stay one
OmniLight3D each (no draw call). A block wanted before the prefabs are read would build the old way (each part its
own mesh); with per-site readiness that no longer happens in the pager (the test's "before" column uses it).

**The far stand-in.** `RegionSites.far_arrays(sites, slots)`: for each site, every upward and side face of its parts'
meshes and of its hedge and posts (any site kind: only the contract's `parts`, `hedge`, `posts`, `pos`, `half`, `y`)
is rasterised into 0.5 m cells: a cell's top is its highest upward face, coloured as the faces there; its sides
take the colour of the side faces in it. The yard (the main pad's rectangle) is filled at `y - 0.25` in the YARD
ground's colour. Each cell is a box down to 7 m under the yard (the far ground lies 2-6 m under it), tops merged in
runs. The farmstead: 7,024 vertices, from 33.75 to 48.38 m (the house's roof 5.75 m over the yard), 208-219 ms on a
worker, the same made twice. One mesh per page ("FarSites_px_pz") with `world/region/far_site.gdshader` (vertex
colour, Lambert, cloud shadows like the voxel material); no shadows.

**No double image, no gap, no z-fight.** Each vertex carries its site's slot in the page (UV.x). The shader folds a
site whose bit is set in `live_mask` (int[4], 128 sites a page) to a point, which draws nothing. `RegionPager` sets
the bit in the very step that commits the site, and clears it in the very step that frees its block (`_step_hide`),
so in no frame are both drawn or neither (`test_region_far` counts 0 and 0 frames). With every site of the page live
the node is hidden (0 calls). While the block is live and the site still to come, the stand-in's buildings stand on
the live yard as placeholders and its yard lies 0.25 m under the live yard (not at its level, which would fight).

**Smoke.** One MultiMesh a page ("SiteSmoke_px_pz"), Belorgard's puffs (`voxel_smoke.gdshader`, 26 cards a chimney,
to 260 m, no shadows), its buffer written whole on the worker, from every building whose prefab has a chimney cap.

**Counted** (`draw_call_count.gd`: `r.sites {live, far, smoke}`; live sites and smoke as buildings, stand-ins as far
ring, never a block's proxy). `test_region_far` prints the farmstead's views before and after; the figures are in the
branch's report and section 4.

**Shared files edited** (function-scoped): `region_pager.gd` (`Block`, new `SiteRun`, vars, `start`, `_exit_tree`,
`_process`, `_want_blocks` (gen), `_block_task` (no sites), new site functions after `_block_task`,
`_assign_sites`, `_want_far`, `_plan_commit`, `_step_ground_shape`, `_plan_free`, `_step_hide`, `collision_live`).
`region_sites.gd`: additive (no contract field changed or added). No edit to `voxel_overworld.gd`,
`valley_world.gd`, `region_design.gd` or `gdx/src`.
