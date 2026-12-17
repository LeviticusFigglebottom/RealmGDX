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
- **Craft per block.** A site belongs to the block that holds its centre (`RegionPager._assign_sites`). That block's
  worker task builds the site whole (`RegionSites.build`): every part's prefab under one node in the block's root,
  the hedge as one merged mesh, and **one** static body holding every solid face of the site, whose
  `ConcavePolygonShape3D` is made on the worker. The commit adds the body in one main-thread step
  (`_step_site_body`); freeing the block frees the node and the body with the rest of the block. A site that
  straddles a block or page border is therefore built once and whole. Prefabs are grown once a world and shared
  (`RegionSites.prefab`, a lock per prefab), read from the craft job's disk cache when it has them, and warmed by
  one low-priority task when the pager starts.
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
- Worker, the owner block's task: **12-29 ms per site** with its prefabs ready (meshes, lights, hedge, collision shape).
- Prefabs, once a world on the warm-up task: cottage 116-321 ms, longhouse 3.3-4.7 s (its grammar; the craft job's disk
  cache keeps it after the first time), props 3-51 ms. If a block wants the site before the warm-up has finished, its
  task waits on that prefab's lock; the first test run, without the warm-up, took 7.2 s in the block task.
- Main thread: **one step per site, 7-22 us** (adding one body whose shape was built on the worker). Nothing in it
  grows with the size of a block or a site. The worst step of the same runs is still the pager's flora
  (`_step_flora_shapes` 12-16 ms, `_step_add_body` 8 ms), not the site.
- Draw calls: the farmstead is 5 part meshes (each 1-2 surfaces) and the hedge, about 7 to 10 calls, cast shadows on
  the two buildings only. Not merged per block (see section 6).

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

- No chimney smoke and no fires for region sites (Belorgard's smoke is one MultiMesh built at load).
- Meshes are not merged per block: each part is its own MeshInstance3D sharing the prefab's mesh. Merging, as
  Belorgard does, reads each prefab's surfaces back through the rendering server, which must be on the main thread
  (once per prefab a world, in steps), or wants a `VoxelVolume` call that returns arrays (gdx, not this lane).
- The block's stand-in (proxy) and the far ring do not show the farmstead; it appears when the block is live.
- Off live ground `ValleyWorld.ground_y_at` answers from the design, which knows no pads: over the farmstead the
  answer can be off by the pad's cut or bank (at most half the allowed 2.5 m of relief) until the block is live.
- No people, animals, navigation (`TownNav`) or save deltas for sites. The gateway is an opening between two posts,
  not a gate that swings.
- One site kind, one page. `VoxelOverworld._cell_key` and the `clampi(.., 0, 7)` boundary keys are Belorgard's and stay
  so: region sites never go through them (they are keyed by their block).
- Visuals were built headless only (no renderer): nobody has looked at the farmstead yet. See section 8.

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

The PC lead decides: whether a 5 m opening between posts reads as a gateway or wants a gate piece; whether the yard's
YARD ground should stop at the hedge (it runs 0.75 m past it, to the pad's edge).
