# P1 perf: loads, the Flagon's door, the loading card, the valley's frames

Lane `claude/prod-perf`, based on integration `3dd7b6eb`. The first part of this file covers the second pass
(December 16, against the A_perf brief). The first pass (door parking, kept-warm inn, card, declutter) is kept
below under "First pass".

Every number comes from the real game, windowed at 1920x1080 on the High preset, on an AMD Radeon RX 9070 XT, through
`tools/visual_audit/door_perf.gd` and `route_perf.gd`. The PC was shared with 6 to 15 other lanes' Godot jobs all
evening. Each run records the other jobs (`ctx.txt`) and the total CPU load sampled every 5 s (`cpu.csv`). The runs
compared below all had CPU at 41 to 50% on average (p10 23 to 32%, p90 73 to 83%), so they are compared like with
like, but every fps figure is a lower bound for a quiet PC.

## Stage 4 (December 21): towns as variants, site dungeons without a hitch

Base: `trial/stage3` merged (beabb5fb). `region_sites.gd` was the one conflict: the variants now sit on the pager's shared
surfaces and its budgeted uploads.

**Towns: capped variants, on by default** (`SettlementPlanner.assign_variants`, `settlement_rules.json` `tiers.variants`).
- Only a place with a town layer (`rec.tier`) takes them. Hamlets keep one prefab a house: each is unique already.
- The houses of one (type, culture, wealth, look) take at most `per_type` prefabs, and the whole place at most
  `prefabs_max` (22 to 42 by tier). A house never takes the variant of the house planned before it.
- The biome left the group: with an explicit look it only shades a few boards, and half of a city's "different" houses
  were the same mesh grown twice.
- Decision: the caps are lower than the spec's first guess (10 a type alone gave 48 prefabs for 48 houses, which saves
  nothing). Each prefab costs 1 to 5 s to grow the first time and about 13 MB.
- The runs, towers and corners of a town wall are instances too: three prefabs for up to 92 pieces.
- Each house carries `tint` (value 6 %, warmth 3 %) and `wear`. `voxel.gdshader` draws wear as rain-splash up the
  first metre and a half of the walls (`grime`; 0 for every mesh without custom data).
- A variant is one draw a pass a site: its solid and swaying surfaces are joined, its lit panes go into the site's glow mesh.
- `REALM_NO_VARIANTS=1` batches everything as before (for the A/B photographs).

**Also fixed on the way.**
- Wall towers and gatehouses smoked like chimneys (their caps looked like chimney tops). Wall parts carry `wall` ("run" or "gate") and never smoke.
- The dressing read every prop's mesh back from the renderer once a prop, a wait for the main thread each time. Once a mesh now.
- The dressing's own mesh skipped the pager's upload budget. It goes through it now.
- `growers`: prefab growths in flight follow the machine (1 on 4 to 8 threads, 4 on 24), so a city stands sooner.
- A waking town lays its street graph on a worker and brings its residents in at 0.8 ms a frame (`SettlementCrowd._wake_some`).
- A town's sites are 60 m cells instead of 40 m: fewer draws, still within the 64 m reach.

**Site dungeons: no build in the frame** (`ValleySiteDungeons`, `SiteDescent`).
- `prepare` (worker) makes everything but nodes; `advance` assembles the nodes off the tree in steps, 1.5 ms a frame;
  `_commit` puts the finished level in the tree in one short step.
- Levels a stair away are prefetched from 14 m (`prefetch_links`).
- A player who is there first waits behind the loading card, with the level finished at 8 ms a frame (`SiteDescent`).
- An opened lock remeshes the level on a worker (it was the whole level's mesh in the frame of the click).
- Measured headless (test_valley_site_dungeon_mount, SM12, nothing prefetched): the call takes 1.4 ms, the hold is 0.8 s,
  the longest main-thread step is 3.5 ms.

## Where I stopped (round eleven, December 18, kept current after every push)

The lead accepted round ten. Its rulings and the work items, in order:

**(a) `.import` files: done** (commit 217feade).
- 284 `.import` files are tracked: 161 sounds and 123 UI textures. They hold import settings only, and none is
  under reference/ or refs.
- An empty `.gdignore` is in each of the 118 `tests/results` folders. The round ten proposal said 14 folders; the
  real count is 118, holding 133 PNGs plus 5 json/md files. Tests write there with FileAccess, and nothing loads
  them as resources.
- The stray-file rule (`git ls-files -o ... | grep .import`) no longer touches these files, since they are tracked.

**(b) Variants plus instancing: spec written, perf side built.**
- The spec is in `requests/worldgen.md` ("From perf, 2026-12-18"). It covers:
  - the cap per type, culture, wealth and look;
  - `variant` and `prefab_seed` on a part;
  - per-instance `tint` and `wear`.
- `VoxelCraft.instance_layer` draws repeats of one prefab as a MultiMeshInstance3D of its one shared mesh. The tint
  is the instance colour; the wear is custom data `.r`, which waits for a material hook.
- `RegionSites.build` instances any part with `variant` and keys a prefab by `prefab_seed`. This is data-gated:
  nothing carries those keys until the planner emits them, so nothing changes today.
- **Measured (ts5, `REALM_MERGED_CRAFT=1 ... copies=8 variants=1`).** The copies' buildings are variants of the
  original's prefabs, while their yard dressing is still batched.

  | | Video memory growth, 8 copies | Worker build per copy | Draw calls p50 after | Frame p99 after | Frames >100 ms |
  |---|---|---|---|---|---|
  | Batched, mesher off (ts3) | +1938 MB | 1.75 s | 401 | 33.7 ms | 0 |
  | Batched, merged mesher (ts4) | +1402 MB | 1.5 s | 406 | 34.0 ms | 0 |
  | Variants, instanced (ts5) | **+533 MB** | **0.6 s** | 530 | 26.7 ms | 0 |

  - What is left per copy is the yard dressing, about 1.0 M vertices, still unique per plot.
  - Instancing costs about 125 more draw calls for 72 buildings: one draw per prefab per site, plus shadows. That
    is fine on this GPU. If a capital's count grows too high, group one prefab's instances per settlement instead
    of per site.
  - One finding about the tool's tally: the Variants nodes are named `@Variants@N` after the first in a site, so
    its `variant_instances` count only sees the first per site.
  - Not yet looked at: the instance tint. Run `shots=1` next time; that build had no shots.
- **The native batching helper was tried and dropped. It saves nothing.**
  - A native `MeshBatch` (C++, std::vector buffers) gave arrays identical to Kit.Batch, but four adds of a
    townhouse plus the commit took 322 ms against Kit.Batch's 324 ms.
  - The cost is Godot's own GPU read-back (`surface_get_arrays`, about 20 ms a house) and the upload and
    compression in `add_surface_from_arrays`, not GDScript.
  - The C++ and the DLLs were reverted. `craft_merge_probe.gd batch=1` keeps the comparison, which runs only if a
    `MeshBatch` class exists.
  - The real fixes are variants (above), which skip the work, or keeping CPU arrays of prefabs, which costs RAM.

**Next steps, in the lead's order:**
1. **Picture comparison: done. The merged mesher is now ON by default** (`REALM_MERGED_CRAFT=0` or
   `REALM_NO_MERGED_MESH=1` turns it off).
   - I ran `town_ab_photos.sh ab1 only=hamlet_2 hours=12` on Ithenholt, with the views entrance, square and inn.
     Frames are kept in `frames/r11_town_ab_{b_square,c_inn}_off_on.png` (off on the left, on on the right).
   - **Square:** 0.99% of pixels differ by more than 8.
   - **Inn:** 1.59% differ. In both, the differences are all moving things: smoke, horses, people, a dog and
     foliage sway.
   - The building faces and edges are the same. I opened both pairs and the diff images.
   - One difference was not motion: the pale rubble patches at the landmark tower's foot have a different shape.
     That is a z-fight between the prefab's footing and the terrain, which is there both ways; the mesher only
     changes where it lands. It is a pre-existing art issue (coplanar footing), not caused by this change. I am
     reporting it to the lead.
   - **Entrance:** 23% differs, because the whole frame is shifted by a sub-pixel camera or time difference
     between runs (the edges light up everywhere, the player included). It is not usable as a diff, but side by
     side it looks the same.
   - Earlier plan, kept for the record:
   - Run `bash tools/perf/town_ab_photos.sh ab1 only=hamlet_2 hours=12`. It photographs the settlement with the
     merged mesher off and on.
   - Open the pairs and diff them. People, smoke and sway differ between runs anyway; look at the buildings'
     faces and edges.
   - If clean, change `merged_on()` in `game/world/grammar/voxel_craft.gd` to default on, keeping
     `REALM_NO_MERGED_MESH=1` as the off switch.
   - Then re-run the inn suites, test_region_valley_build and test_valley_site_draw (they count vertices).
   - Then rebake the shipped cache if `test_shipped_cache_fresh` fails. The craft cache holds volumes, not meshes,
     so it should not.
2. **Native batching helper: tried, no gain, dropped** (see above). Earlier plan, kept for the record: `Kit.Batch.add_mesh`
   costs about 80 ms a house.
   - The plan is a small native `MeshBatch` (RefCounted, std::vector buffers reserved once):
     - `add_arrays(arrays, xf, glow)` transforms positions, normals and UV2 and offsets the indices in C++;
     - `commit(mat, glow_mat)` returns the ArrayMesh.
   - Kit.Batch calls it when `ClassDB.class_exists("MeshBatch")`.
   - Build it with the hymn DLL build (see round nine: `gdxbuild.sh` from the session scratchpad, which is now
     shared between lanes. Copy it into the worktree first).
3. **24 copies:** `town_stress.sh ts6 copies=24` (with and without `variants=1`).
4. **The residents' wake:** the tool prints `TOWN_STRESS wake one town (N residents): X ms`. If that is long for
   a city-sized cast, spread `SettlementCrowd._wake` over frames: the graph first, then residents in chunks,
   `tw.live` once all are in.

## Where I stopped (round ten, December 18, superseded by round eleven above)

Branch `claude/prod-perf`. The last merged integration is 4881c47a (merge commit c0be7c8b). The round ten commit sits
on top of that. Whoever picks this lane up: the lead's round ten has three items. Their state:

1. **The two 104–105 ms frames in `inn.people` after Continue: done.** `InnEvening` now builds the local player's
   body in `inn.people` and the controller, camera and arrival view a frame later in a new step,
   `inn.people_control` (`_blp_join_body` / `_blp_join_control`; a member flag makes control run once).
   - Measured over three `-m` door runs (r11a, r11b, r11c) on a loaded PC: `inn.people` is now about 49 ms, of
     which `bubble.join_player` (the rig build) is 39 ms, and `inn.people_control` is 22 ms.
   - No frame over 100 ms falls in either step. The frames still over 100 ms after a load are the "done" frames,
     whose time goes on draw waits rather than process time, and one `inn.matter_stream` frame. They are
     loaded-PC noise.
   - `door_perf.gd` now prints `door_perf: TRACE_END {spans}` (the LoadTrace spans of the last walk).
   - Suites run with this change: flagon_door 12/12, journey_continuity 18/18, valley_load_stress 6/6,
     ws9 census_inn 11/11.
2. **Town stress scene: built, but only half measured.** The tool is `game/tools/perf/town_stress.gd`.
   - What it does:
     - Boots New Journey with REALM_REGION=1.
     - Takes the largest planned settlement; today that is 8 buildings, and the planner caps at 24 (`clampi(...,4,24)`).
     - Rides a camera through it.
     - Then builds `copies=N` (up to 24) more copies of its sites round it on a worker, as the pager does, and
       adds them as extra towns of the SettlementCrowd.
     - Rides again and prints TOWN_STRESS lines and town_stress.json.
   - The run script is `tools/perf/town_stress.sh <name> copies=8` (from the worktree root; `TS_ENV="REALM_MERGED_CRAFT=1"` to pass an env var), which wraps
     `gdrun.sh -m ... REALM_REGION=1 godot --path game --script res://tools/perf/town_stress.gd -- out=...`.
   - First "before" ride, one 8-building town (Ithenholt):
     - frame p50 12.7 ms, p99 39.8 ms, max 68 ms, no frames over 100 ms;
     - draw calls p50 265, max 308;
     - one town's sites: 40 nodes, 10 meshes, 5 shadow casters, 18 omni lights, 5 multimeshes,
       **5.0 M mesh vertices**.
   - The first "after" attempt hung: a group task of `RegionSites.build` waited on from the main thread starved
     the pool. The tool now uses one worker task and polls. The second run (ts2) crashed in native code during
     New Journey, before the tool's own code ran. That was with the merged craft mesher (below) on.
   - **Measured (ts3: mesher off; ts4: `REALM_MERGED_CRAFT=1`; 8 copies, so 9 towns, 72 buildings and 149
     residents, ridden at 6 m/s on the High preset on a loaded PC):**

     | Run | Ride | p50 ms | p99 ms | max ms | >100 ms frames | Draw calls p50 | Video memory |
     |---|---|---|---|---|---|---|---|
     | ts3 | before | 13.5 | 38.8 | 79 | 0 | 267 | 4593 MB |
     | ts3 | after | 14.2 | 33.7 | 60 | 0 | 401 | 6531 MB |
     | ts4 | before | 12.3 | 29.1 | 53 | 0 | 271 | 4088 MB |
     | ts4 | after | 14.8 | 34.0 | 89 | 0 | 406 | 5490 MB |

     - Frame time and draw calls scale fine.
     - Main-thread add per copy is 0.4–0.9 ms. The crowd drew at most 6 residents (tier caps).
     - **Video memory does not scale: about 240 MB per 8-building town (30 MB a building).** One town is
       5.0 M vertices with the mesher off: "Structures" 3.5 M (about 440 k a house) and "Dress" 1.5 M. With
       the merged mesher on it is 3.4 M, and growth falls to 175 MB a town (-28%). ts4 also ran a New Journey
       with the mesher on without a crash, so the ts2 crash looks like the old intermittent native fault.
     - **Worker build per copy is 1.5–1.75 s, with prefabs already grown.** That is mostly `Kit.Batch.add_mesh`:
       about 80 ms per house. Of that, the read-back (`surface_get_arrays`) is 25 ms, transforms 5 ms, the index
       loop 9 ms, and the rest is append growth. `commit` adds 113 ms per 1.8 M vertices. A 100-building city
       would be about 20 s of worker time before it shows.
       - Fixes, not yet done:
         - batch from the prefab's CPU arrays (`pf["surfaces"]`, already kept for the overworld) instead of
           reading back from the GPU. I tried and reverted keeping every read-back on RegionSites: it holds
           CPU copies of every prefab for the session (about 17 MB a house), which is too much RAM. Only cache
           hits from disk already carry `surfaces`. A native batch helper avoids both;
         - pre-size the packed arrays once per site;
         - or a native batch helper.
     - **The structural fix, for the worldgen lane to decide:** cap unique prefab variants per settlement (for
       example 8 to 12 per type and culture) and draw repeats as instances of one mesh. Memory and build time
       would then grow with variants, not buildings.
     - **Next:**
       - Make the merged craft mesher the default after a frame A/B of a town (mesh_ab_frames-style).
       - Do the batch read-back fix.
       - Rerun `copies=24`. The tool now also prints `wake one town ... ms` (SettlementCrowd._wake).
   - What already scales (read from the code):
     - Sites are spatial groups. A centre of radius 34 m, otherwise 44 m along a street, with reach at most 56 m.
     - Each dressed site batches its buildings into one "Structures" mesh, its small props into one dress mesh
       and its hedge into one mesh, so the draw calls grow with sites, not buildings.
     - Omni lights fade at 46–56 m.
     - The crowd caps the drawn rigs (tier A 12, tier B 16) and the shadow casters (3).
   - What does not scale:
     - Vertices per building: about 600 k per house, from the face-per-voxel prefab mesher.
     - Possibly `_wake`, as above.
3. **The `.import` proposal: written to `requests/perf.md` (round ten, item 3).** It asks to commit the 284 shipped
   assets' .import files (161 sounds and 123 UI textures) and to put `.gdignore` in the 14 `tests/results` folders
   (133 PNGs). Nothing is committed; the lead decides.

**The merged craft mesher (part of item 2, opt-in, not verified).** `VoxelCraft.mesh_of` routes every craft prefab
(buildings, props, mill wheel) through `VoxelVolume.build_mesh_merged`, the dungeon's round eight and nine mesher.
It is the same picture with far fewer vertices.
- It is off unless `REALM_MERGED_CRAFT=1`.
- `PF_VERSION` is now 2, and the prefab cache key carries "m" when the mesher is on.
- **The probe is clean (run after the push, on the main thread).**
  - It meshed 68 prefabs: every M4/M5 type and the six cottage types, two seeds each.
  - Vertices fell from 20.53 M to 13.99 M (68%). Houses come to 69–76% of their old count; dungeon-like
    structures to 48–59%.
  - Total meshing time fell from 3.55 s to 2.99 s.
  - Every prefab kept the same bounds, and there was no crash.
  - What is left is the threaded game path and frames.
- To repeat the check, run `tools/perf/craft_merge_probe.gd` headless. It grows every M4/M5/cottage type and meshes each
  both ways on the main thread, printing vertex counts, times and whether the bounds agree. A crash there names
  the prefab in the line before it.
- If it is clean, run `tstress.sh` with `REALM_MERGED_CRAFT=1` against a run without it, then mesh_ab_frames-style
  frames of a town both ways.
- If the ts2 crash reproduces only with the mesher on, suspect the merged mesher being called from many pool
  workers at once: each call starts up to 8 std::threads, and the masks are thread_local. Try running it
  sequentially when a call is already on a worker, or below a size.
- Make it the default only after that.

## Shipped caches: when to raise CONTENT_VERSION, and how to rebake

Raise `CONTENT_VERSION` in `game/core/shipped_cache.gd` whenever the voxel field, a craft prefab or the inn's
dungeon volume would come out different for the same seed and data. That covers code changes to the field or page
code, the craft grammars, the pack resolver or the dungeon builder. Then rebake with
`bash tools/ci/shipped_cache_check.sh --write` (on the Windows PC, through `tools/gdrun.sh` with
`GDRUN_KEEP_APPDATA=1`) and commit `game/shipped_cache/`. The core CI suite `test_shipped_cache_fresh` rebakes in
process and fails, naming the files, when any shipped byte differs, so a stale cache cannot pass CI. Data changes
need no version bump: every file name carries a hash of the generators' data (`DATA_DIRS`: biomes, cultures,
structures, world, themes, magic) and of any data pack or non-default theme. A mod or pack that changes terrain or
prefab data therefore misses every shipped file and builds cold (test_shipped_cache SC05). An edit to the repo's own
data makes `test_shipped_cache_fresh` fail until someone rebakes.

## Round nine (December 18): corner-only borders, waste on the Continue path, the post-merge crashes

The owner's direction for this round: no performance number is a target any more. The bar is "effectively optimized
without compromising quality", so the Continue work below removes only waste and trades nothing in the picture. No
before/after tables (the lead's ruling); every run named was on a loaded PC.

**Corner-only borders** (`VoxelVolume.build_mesh_merged`, realm_voxel rebuilt for both targets).
- *What changed:* round eight made every lattice point on a merged face's border a vertex, so no long edge passes a
  neighbour's corner. A border point only needs to be a vertex where another face has a corner, though. While the
  bands mesh, every face's corners are now marked in one bit grid over the tile's lattice. Then each band's fans keep
  only the marked points, plus every point on the tile's own sides, because the faces past those belong to another
  tile. A fan left with only its four corners becomes the plain two-triangle quad.
- *A/B switch:* `VoxelVolume.set_merged_all_borders(true)` brings back round eight's borders. It is process-wide and
  exists for the A/B check.
- *Hashes* (`tools/perf/mesh_hash.gd`, the dungeon's tiles):
  - `all=1` gives exactly round eight's digest: `2d92dff3...`, 23,310,426 vertices.
  - Corner-only gives `85def4c0...`, 22,325,672 vertices (4.2% fewer).
  - In the scenes, the Flagon's tiles fell from 15.10 M to 14.56 M vertices and the dungeon's from 16.03 M to 15.54 M.
- *Why so little:* most border points really are corners: of the neighbouring faces with other AO or sky, and of the
  walls standing on them.
- *Mesh time:* the same within noise. Tile 0 takes 1.32 to 1.48 s corner-only and 1.51 to 1.60 s with all borders,
  against 2.8 to 3.1 s for the old mesher.
- *Frames* (`mesh_ab_frames.gd frozen=1 vs=all`: time stopped, the tiles' meshes swapped in place for the all-borders
  build, eight views of the Flagon and the dungeon):
  - 46 pixels in all differ by more than 8/255, between 1 and 13 per 1920x1080 frame.
  - Every one lies on the edge between two faces and took the colour of the face on the other side. Each equals a
    neighbouring pixel's colour in the all-borders frame: no crack, no new colour.
  - Every other pixel differs by at most 1/255, the same as the frame-to-frame noise.
  - Frames: `r9_corner_dungeon_hearth_corners.png` / `_allborders.png` (the hearth, chair and mantel, the same
    picture), and `r9_corner_dungeon_hearth_edge_x16.png` (one such pixel at 16x, corner-only left: the step of a
    brick edge falls one pixel later).

**Waste taken off the Continue path** (nothing drawn changes).
- *The card waits for the GPU work only* (`InnEvening.meshes_drawn`, `RealmLauncher._inn_tiles_behind_card`).
  - Round eight kept the card up until the whole "inn.meshes" step was past. That step ends with the Flagon's
    collision bodies (`dungeon.bodies`, about 0.95 s), which are physics only. The player is in the valley, not the
    inn.
  - The card now comes down once the tiles are added and their shadow soups and caster sets are made. The bodies
    follow behind play, 3 ms a frame, as every other staged step does. `INN_TILES_CARD` prints `past_bodies`.
  - On Continue the card was held 4.2 s in r9card8 and 3.1 s in r10a, r10b and r10c. After the step starts it now
    stays up 0.2 s, against 1.9 s before.
  - Walks after Continue, frames over 100 ms:
    - r10a: two, at 104 and 105 ms, during `inn.people` (the inn's residents, a later step; not the bodies).
    - r10b and r10c: none.
- *The field boundaries are chosen while the craft chunks merge* (`VoxelOverworld._boundary_pieces`).
  - The main thread used to wait for the merge workers (`t_merge`, 1.2 to 1.5 s), then spent 0.7 to 0.9 s choosing
    the boundary pieces (`t_bound`).
  - Those pieces read only the plan, the craft and the field, so they are now chosen inside the wait: `t_bound`
    0.27 to 0.31 s, and the wait left after it is still 1.3 to 1.5 s.
  - Their census counts are still made where they were, so the census keeps its order.
  - test_world_grammar 49/49 and test_valley_ground 16/16 pass.
- *What is left on the path,* by LoadTrace span (r10c, CPU 50%; Continue's first frame at 11.4 s, card down at
  14.2 s):

| part | ms | what it is |
|---|---|---|
| overworld dressing | 2,400 to 3,100 | mostly the wait for the craft chunks' merge workers |
| overworld flora | about 1,100 | |
| economy: mounts | 480 to 900 | `mounts.stable_place` 350 ms (the stable's search for level ground), `stable_mesh` 110, the stablemaster 100 |
| economy: grounded props, restored state | 300 to 600 each | |
| HUD: codex, photo, atlas | 300 to 500 | now split by `bw.codex_sync` and `bw.photo` marks |

- *Creature bakes:* all 25 are current. `tools/perf/creature_bake_probe.gd` checks each one against its data's hash:
  a stale bake would be rebuilt and painted on the main thread at every launch. None is.

**The two crashes after the de96c99c merge** (settle9 and r9card2, segfaults; the runs after `--import` were clean).
- *The replay:*
  - 90ef9136's `game/` was exported to a scratch folder and imported.
  - de96c99c's changed files were then laid over it without re-importing: the state the two crashed runs had.
  - In that state, door_perf (New Journey, Flagon door, Continue) and two settlement censuses (REALM_REGION=1,
    Draunbrook) ran clean. Three more door_perf runs on this branch under a crash catcher were also clean.
- *What `--import` changed in that state:* only `uid_cache.bin` (the new files' uids) and the editor's filesystem
  cache.
  - The merge added no `class_name`, no `.gdextension` and no DLL, and no asset needed importing.
  - The two new or changed `.res` files are baked creatures, loaded by path.
  - No class cache, imported asset or extension list changed.
- *Conclusion:* the import was not the fix. The two crashes were an intermittent native fault in the region and
  Continue loads, and later runs have not reproduced it.
- *For the next one:* `tools/perf/crash_catch.py` wraps a run as its debugger and writes the faulting module and
  offset (realm_voxel, chronicle, godot or a driver) and a stack scan.
- *For players:* `tools/release_pkg/build_windows_release.ps1` runs `--import` before `--export-release`, and the
  export packs `.godot/imported` and the caches. A player's build cannot be in the un-imported state, so nothing more
  needs to ship.
- *For developers:* every `--import` in a worktree re-imports 330 to 420 sounds, because their `.import` files are
  untracked and the stray-file rule deletes them before each commit.

## Round eight (December 18): the inn's matter spikes, merged voxel faces

There are no before/after tables, by the lead's ruling. The numbers below name what changed, and the run that shows
it. All the runs were on a loaded PC.

**The merge.** `claude/prod-perf` merges integration abe8c832. In `dungeon_bestiary.gd` it keeps all three changes:
- the pre-planned data on the worker (`plan_data` now takes the roster);
- scenes' `roster` argument (`setup` replans when `pre_planned` was made for a different roster);
- combat-feel's pack line.

Passing: test_vault_fight 18/18 (with `--player-session`), ws8 occupants 11/11, ws8b barrow save 11/11, barrow_halls
8/8.

**The inn's physics spikes** (`tools/perf/inn_physics_probe.gd`, headless `--fixed-fps 60`, 10 s, InnBubble's own
timers):
- *The census (once every 30 ticks):* `MatterSim.blame_histogram` now counts eight unblamed cells at a time, with the
  same counts as before. `region.census` fell from 11.9 ms to 2.1 ms at worst.
- *The footprint check (once a second):* MatterWatch's `_check_footprint` ran `MatterRegion.count_box` as a GDScript
  loop. It now calls `MatterSim.count_box_phases`, which uses the same lattice and the same phase buckets. The probe
  checks both paths on every watched box: they are equal, 0.30 ms native against 7.69 ms in GDScript.
  `watch.footprint` fell from 8.3 ms mean (12.1 worst) to 0.19 ms (0.24 worst).
- *The worst tick:* the inn's worst physics tick (InnBubble `whole`) fell from 15.9 ms to 6.4 ms. What is left is the
  actors' bodies (`host_step` worst 5.1 ms), not matter. The engine's own worst tick per second (all scripts)
still swings from 5 to 24 ms under the loaded PC's scheduling. No one script owns those swings: in the probe's
per-script split, removing any single script moves them by less than they vary from second to second.

These tests still pass: matter_watch_moves 10/10, attribution 19/19, matter test_perf (both WITHIN), door_burn
13/13, valley_spell_deed 10/10, valley_fire_crew 5/5, flagon_door 12/12, wave10 inn tales 38/38.

**Merged voxel faces.**
- *What changed:* `VoxelVolume.build_mesh_merged` (C++, realm_voxel rebuilt for template_debug and template_release)
  merges solid faces that would look the same, one layer at a time: same palette entry, the same AO at all four
  corners, and the same baked sky. Every other face (glow, sway, AO gradients) is built as before.
- *Where it is used:* only the dungeon's visual tiles (the Flagon and the barrows) use it. `REALM_NO_MERGED_MESH=1`
  brings back the old mesher.
- *Vertices (first version):* the Flagon's voxel meshes went from 19.06 M to 13.09 M vertices, and the dungeon's
  from 19.80 M to 14.04 M. The four Flagon tiles were 4.95 M, 1.03 M, 1.12 M and 0.44 M (7.5 M, was 13.5 M).
  After the T-junction fix below the totals are 15.10 M and 16.03 M.
- *Upload (first version):* the Continue upload frame added 217 MB of buffers (was 346 MB). Under load it ran 105
  to 119 ms, and the quiet-PC figure is the ship gate's.
- *The shipped caches:* untouched, as expected, because meshes are rebuilt from the volumes. `shipped_cache_check`:
  PASS.
- *The picture:* `tools/perf/mesh_ab_frames.gd` takes the same camera on four anchors in the Flagon and four in the
  dungeon with each mesher. `door_perf square=1` gives the square's five views. Every differing pixel is on
  something that moves: NPC poses, flames, the dungeon's water channel, bats, smoke and swaying leaves. No wall,
  floor or edge differs at this scale. The frozen check below found single-pixel cracks that these two-process
  diffs could not tell apart from noise, and fixed them.
- *Frames* (in `frames/`, each as new, old and a diff mask of pixels that differ by more than 8):
  - `r8_mesh_inn_evening_hearth_*`: the Flagon's hearth. Only the flames differ.
  - `r8_mesh_dungeon_prisoner_*`: the cell row. Only the water channel and the prisoner's cups differ.
  - `r8_mesh_square_*`: Belorgard's square from the Flagon, under the first-day card. Only people, smoke and the
    oak's leaves differ.

**The frozen check, and the T-junction fix** (the lead's review of `r8_mesh_dungeon_prisoner_diff`):
- *The method:* `mesh_ab_frames.gd frozen=1` works in one process with time stopped (tree paused,
  `Engine.time_scale` 0). Per anchor it saves the merged frame twice, 20 frames apart, which shows that nothing moves
  (0 pixels differ in all eight views). It then swaps each tile's mesh in place for the old mesher's and saves that
  frame too.
- *What it found:*
  - The bars were identical. The dashes on the bars in the two-process diff came from the separate runs, not the
    mesher.
  - The merged mesh did have T-junction cracks: 3 to 27 single pixels per 1080p frame, most showing the clear colour
    through. They came from the long edges of merged faces passing a neighbouring face's corner.
  - `r8_frozen_dungeon_{prisoner,hearth}_cracks_before.png` mark each crack pixel in red. They are scattered on
    walls and floors, not on the bars.
- *The fix (in `mesh_region_merged`):* every lattice point on a merged face's border is now a vertex, and the face is
  a fan round its centre. Each border segment is then one voxel long, exactly like the old mesher's unit faces, so the
  mesh is watertight.
- *Picture after the fix:* in all eight frozen views (four in the Flagon, four in the dungeon), merged against old
  differs by at most 1/255 in any channel, which is interpolation rounding. Above 1/255, 0 pixels differ.
  - `r8_frozen_dungeon_prisoner_{merged,old}.png` are the frozen pair.
  - `..._diff_any.png` marks every pixel that differs at all: only the 1/255 speckle.
- *Vertices after the fix:* the extra border vertices cost part of the saving. The Flagon's voxel meshes are now
  15.10 M (19.06 M old, 13.09 M with cracks) and the dungeon's 16.03 M (19.80 M old).
- *Tests:* ws9 census_dungeon 16/16 and flagon_door 12/12 pass with the rebuilt DLLs.

**The Continue frame: the Flagon's tiles upload behind the card** (`launcher._inn_tiles_behind_card`):
- *The change:* the staged inn now starts under the valley's card, not 1.5 s after it. The card stays up until the
  inn is past `inn.meshes`, so its tiles are meshed, uploaded and added, and their shadow soups and bodies too. It
  then waits two more frames so the queued uploads reach the GPU behind the card. The rest of the inn (people, world
  HUD) is still built behind play.
- *Settings:* `inn_tiles_behind_card` turns it on and off, and `door_perf tilescard=0` is the ablation.
  `inn_tiles_card_budget_us` (12 ms) is the inn's share of a card frame. `inn_tiles_card_max_ms` (15 s) is a safety
  cap. `INN_TILES_CARD` prints how long the card was held and when each step began.
- *The mesher is faster too, with the same bytes:* `build_mesh_merged` meshes bands of 8 layers on up to 8 threads
  and joins them in layer order. Each thread reuses its own masks, and the merge pass visits only the mask entries
  each layer set. `tools/perf/mesh_hash.gd` digests every dungeon tile's arrays: the SHA-256 is the same as
  90ef9136's DLL (2d92dff3...). The Flagon's 512 x 512 tile meshes in 1.5 s, against 3.4 s before and 2.0 s for the
  old mesher.
- *Measured* (the same loaded PC, back to back, `doorsamp`; door_perf's card-down time and the 10 s walk after each
  load):
  - Continue: the card came down at 14.39 s with the change and 14.14 s without (+0.25 s). Holding the card took
    about 3 s, but most of it overlapped the card's own work.
  - Worst frame after Continue: 69 ms with the change. Without it there were six frames over 100 ms (worst 215 ms),
    the first at 1.1 s.
  - Every walk after the change: no frame over 100 ms (the worst was 74 ms). Without it the worst was 215 ms.
- *The 12 s gate:* on a quieter run the card came down at 9.4 s (r9card3). The loaded runs (14 s) are over 12 s with
  or without the change. The quiet-PC figure is the ship gate's.

**The valley behind a settlement's inn** (`VoxelOverworld._cull_from_outside`):
- *The cause:* from Draunbrook's inn door, the whole of Belorgard's valley 390 to 850 m away was drawn behind the
  forest: 41 terrain meshes, 66 far-tree MultiMeshes and 22 crafts. The camera's far plane is 1,900 m, and the
  overworld had no distance limit. The region's own pages stop at 416 m.
- *The rule:* with the region on, while every local camera is off Belorgard's page, a valley mesh is drawn only
  within 416 m (RegionPager.load_m) of its box. On Belorgard's page nothing changes. Without the region the function
  returns at once, so region-off play is byte-equal. test_world_grammar 49/49 and test_valley_ground 16/16 pass.
- *What it keeps:* the horizon tier (MountainHorizonVista2km), shadow-only sets and meshes whose own range is
  already 416 m or less.
- *Draunbrook census* (settlement_census, seed 1, High, 1080p):
  - Inn door at 21:00: 393 calls before, 272 after (overworld terrain 41 to 6, far trees 66 to 5, crafts 22 to 0).
  - Inn door at 12:00: 406 before, 285 after.
  - Entrance and square: unchanged.
- *Frames:* `r8_cull_draunbrook_inn_{before,after,diff}.png`. The valley was hidden behind the forest, so the
  picture is the same; the diff shows only the horses' poses and the trees' sway.

**How the realm_voxel DLLs were rebuilt** (both `game/bin/realm_voxel.windows.template_{debug,release}.x86_64.dll`,
from `gdx/src` of the same commit: first 046937c1, then the T-junction fix):
- *Toolchain:* WSL2 Ubuntu 24.04, SCons 4.5.2, mingw-w64 `x86_64-w64-mingw32-g++` 13 (win32 threads).
  godot-cpp was checkout 8f5fd84d (the copy that `gdx/build.sh` links as `godot-cpp`), built against the repo's
  `gdx/extension_api.json`.
- *The distro:* the WSL distro used is `hymn`. It belongs to another project on this PC, and only its toolchain was
  borrowed. Any Ubuntu with `scons` and `g++-mingw-w64-x86-64-win32` works.
- *The command:* this is `gdx/build.sh` with a private work directory, so it does not touch the shared
  `~/realm/gdx`. From the worktree, per target:

  ```
  # inside WSL, with godot-cpp cloned at ~/realm/godot-cpp
  W=~/realm_perf/gdx; mkdir -p $W
  rsync -a --delete gdx/src/ $W/src/ && cp gdx/SConstruct gdx/extension_api.json $W/
  ln -sfn ~/realm/godot-cpp $W/godot-cpp
  cd $W && scons -j8 platform=windows use_mingw=yes target=template_debug custom_api_file=extension_api.json
  cd $W && scons -j8 platform=windows use_mingw=yes target=template_release custom_api_file=extension_api.json
  cp ~/realm_perf/game_bin/realm_voxel.windows.template_*.x86_64.dll <worktree>/game/bin/
  ```

  `gdx/build.sh [target]` does the same into `~/realm/gdx` and `../game_bin`.
- *Which DLL runs where:* the editor and console executables load `template_debug`, and exports use
  `template_release`. Commit both.

**For cloud D:** the census numbers for the region pager's share of draw calls are in `requests/perf.md` (round
eight), for the lead to forward.

## Round seven (December 17, late): what the long frames and the inn's physics are

No before/after tables this round (the lead's ruling: quiet-PC numbers are taken at the ship gate). The PC was loaded
by other lanes throughout. Everything below names a cause, and the run that names it.

### Physics catch-up

`physics/common/max_physics_steps_per_frame` is 4 (was the default 8). test_combat_blow_order with `--fixed-fps 60`:
9/9. There is no strike_window test in this tree, so only blow_order was run.

### The long frames after New Journey and Continue: the Flagon's voxel tiles reaching the GPU

- **Tool.** `tools/perf/main_thread_sampler.py` is a small sampling profiler (no admin rights, no symbols). It starts
  Godot, follows the `_console.exe` wrapper to the real exe, and samples the main thread's instruction pointer, a
  stack scan and its CPU time every ~2-3 ms. `door_perf` now stamps every long frame with its wall clock, so the
  sampler's `--report` can cut out that frame. Godot's official exe has no symbols; the functions were named from
  the error-macro strings their code references (`.pdata` gives each function's bounds; capstone finds the strings).
- **What the main thread does in the frame.** Continue's 171 ms frame (r7s2): the thread was busy (156 ms of CPU in
  168 ms), not waiting or descheduled. About half the samples were in a `memcpy` under
  `RenderingDevice::_buffer_initialize` < `vertex_buffer_create` / `index_buffer_create` <
  `MeshStorage::mesh_add_surface`. Most of the rest were in the AMD driver (`amdvlk64.dll`) allocating and mapping
  memory. New Journey's 204 ms frame showed the same stacks.
- **Whose meshes.** With `noinn=1` (door_perf: the launcher builds no Flagon behind play), New Journey and Continue
  each had **no frame over 100 ms** (worst 69 and 71 ms, r7s5). With the inn built behind play, the frame comes
  during the step `inn.tiles_wait` (r7s8; door_perf now prints the staged inn's step before and after a long frame).
  So it is the GPU upload of the dungeon's visual tiles. `Dungeon.start_visual_tiles` meshes them on workers with
  `VoxelVolume.build_mesh`, and the renderer copies them to the GPU on the main thread at its next sync. That is why
  no script span covers the frame.
- **Why it is so big.** The Flagon's 4 tiles are 13.5 million vertices and 20.3 million indices (7.9 M, 2.6 M,
  2.1 M and 0.9 M vertices). Buffer memory rises by 346 MB in that frame. The collision is greedy-merged, but the
  render mesh is not: it has a quad per visible voxel face.
- **What I tried.** Meshing the tiles one at a time, one a frame, left the frame where it was: one tile is 7.9 M
  vertices, and that tile alone is the hitch. I reverted it. Smaller tiles would spread the upload but add draw calls
  inside the inn (the census budget). Merging same-colour faces in `build_mesh` would cut both the upload and the
  inn's GPU vertex load. That is a realm_voxel change, so it is asked in requests/perf.md.

### The inn's physics: one script, two periodic sim steps

- **The monitor.** `Performance.TIME_PHYSICS_PROCESS` (and `TIME_PROCESS`) is the **longest** tick of the last
  second; main.cpp keeps the maximum and hands it over once a second. It is not a per-tick mean. The round-six
  splits that read it as a mean ("other physics 7.2 ms") overstated the steady cost. `inn_physics_probe` now times
  each tick itself, from the physics_frame signal through the first and last physics nodes to the next
  process_frame.
- **Per tick in the inn (headless, fixed 60 fps, after 20 s settling):** mean 2.1-3.0 ms, worst 13-18 ms. The
  scripts take all of the worst tick. The time from the signal to the first node is 0.01 ms, and from the last
  node to process_frame (the server's step and sync) 0.1-0.3 ms.
- **The physics server is not the cost.** With `PhysicsServer3D.set_active(false)` alternated on and off, the tick
  did not change (14.2 / 14.1 / 14.1 / 14.7 ms, read through the one-second monitor). Taking out the dungeon's
  Voxels bodies (110 bodies, 730 818 triangles) or the 110 hit-box areas, alternated, changed nothing beyond the
  noise either. So I did not page the dungeon's collision by the door: it would not buy anything.
- **It is `InnBubble`.** With inn_bubble's `_physics_process` off, the whole tick's worst fell to 0.34 ms. Its parts
  over 600 ticks (a stand-in runs the same calls in the same order):

  | part | mean ms | worst ms |
  |---|---|---|
  | host_step (the actors) | 1.28 | 2.8 |
  | matter_tick (30 Hz) | 0.76 | 15.5 |
  | ... region.step_once | 0.35 | 11.2 |
  | ... watch.step | 0.38 | 14.1 |
  | ... actors, fire, magic, settle, intents | 0.75 | 1.6 |

- **What the two spikes are.** `MatterWatch.step` runs `_check_footprint` once a second: a lattice count over a whole
  building. `MatterWatch.prefetch()` exists to do that count on a worker, but the inn steps the sim on the main
  thread, so nothing calls it. `region.step_once` has its own periodic spike of the same size. Both are the matter
  lane's code. The ask is in requests/perf.md.

### The Continue frame's staged steps

- `inn.trader` is now three steps (`inn.trader`, `inn.prisoner`, `inn.priest`).
- `inn.people` is now two (`inn.people`: the body, then `inn.people_session`: GameSession, the autosave manager and
  the notice feed).
- `inn.people_whud_node` is WorldHudOrchestrator `_ensure_built` in one piece. In r7m1 its parts were: season pill
  12-26 ms, screens host 2-18 ms, acoustics photo 11-13 ms, onboarding 4-11 ms, perf/l10n 7-9 ms. Splitting it
  means editing the UI lane's file, so it is asked in requests.
- Tests: flagon_door 12/12, journey_continuity 18/18, wave10 inn tales 38/38, inn purse 10/10. test_fall got through
  hold, coverage, grid, edges, drops, stairs and the door with 0 falls, then reached the 900 s timeout in its random
  walk: it was run without `--fixed-fps` on a loaded PC.

### Settlements: Draunbrook's draw calls by source (for the settle lane)

`tools/perf/settlement_census.gd` (`REALM_REGION=1`, seed 1, High, 1920x1080) walks settlement_photos' three views.
At each it prints the real draw calls, the census estimate by group (main, sun cascades, omni, spot), the region
pager's main-pass estimate by kind of child, and the measured calls per layer with each group hidden in turn.
Draunbrook is `hamlet_1`.

| view (hour) | real calls | estimate main / sun | region pager | of it: far trees | terrain blocks | the settlement's sites | valley overworld | people + animals |
|---|---|---|---|---|---|---|---|---|
| entrance (12) | 326 | 274 / 113 | 316 (measured 224) | | | | 21 | 32 |
| square (12) | 265 | 252 / 101 | 289 (measured 176) | | | | 1 | 41 |
| inn (12) | 406 | 372 / 111 | 263 | | | | 154 | 12 |
| entrance (21) | 224 | 170 / 104 | | 50 | 66 | 36 | 21 | 16 |
| square (21) | 334 | 233 / 117 | | 106 | 93 | 17 | 1 | 17 |
| inn (21) | 390 | 367 / 121 | | 107 | 75 | 6 | 154 | 14 |

The 12 h rows come from run settle2. The 21 h rows come from settle3, which added the region's split by kind; their
last two columns are settle2's for the same view. The same view's real calls differed by up to 70 between the two
runs, because of how far the region had streamed in.

- The houses are not the cost. Their site meshes are 6 to 36 calls. Draunbrook's people and animals are 12 to 41.
- The region pager's far tree tiles (`FarTrees_*`) are 50 to 107 calls, and its terrain blocks 66 to 93.
- From the inn's door the camera looks back into the valley, so the valley overworld adds 154 calls (134 of them in
  the main pass).
- The sun's cascades add 100 to 120 calls everywhere.
- So the content lever for the settle lane is small. The worst views go over 350 on the far trees, the region's
  terrain blocks and the valley behind. That is the region pager's LOD and merging (whoever owns `RegionPager`) and
  the overworld's distance culling.
- **A bug the census found.** With `REALM_REGION=1`, every settlement prefab failed in integration ef298243 with
  "Out of bounds get index '0'" at `voxel_craft_job.gd:64` (128 errors per run). `RegionSites.prefab` fills a
  craft job by hand without `keys`, and my user-cache lookup read `keys[i]`. Fixed (a hand-filled job skips the
  user cache, as before it). The shipped cache check still passes.

## A first start, with and without the first looks (December 31)

What the graphics driver has never seen it builds in the frame that first shows it. On this PC its cache is never empty, so the stops
of a first start were not seen here before. One process can be given an empty one: `USERPROFILE` and `LOCALAPPDATA` set to a new folder
for that process alone, and the driver writes its caches there. The machine's own cache is not touched.

Three runs from source, 1600x900, High, `play_session.gd only=quick` (the card, the Flagon, the inventory, a first fight, four first
spells), on 08742dcd7b. Nothing else drew on the PC; one headless test on one core ran beside all three. One run each. The engine's own
count of pipelines is the same with a full driver cache; only the time shows what an empty one costs.

| longest frame, ms (frames of 100 ms or more) | first start, `first_looks_none` | first start | second start |
|---|---|---|---|
| the Flagon | 676 (1) | 89 (0) | 50 (0) |
| the inventory | 2651 (2) | 645 (2) | 69 (0) |
| set down at the camp | 314 (1) | 253 (1) | 217 (1) |
| the first fight | 684 (2) | 84 (0) | 59 (0) |
| four first spells | 798 (2) | 65 (0) | 44 (0) |
| the seconds after the card | 121 (2) | 3163 (3), behind the card | 599 (1), behind the card |
| what the list takes behind the card | none | 5289 | 894 |

The stops "after the card" belong to the card: `is_veiled()` turns false before `lower()`, and `lower()` waits for the list before it
fades. So the card stands still there for up to 3.2 s on a first start. In all three runs its own longest stand-still was 7.5 to 7.9 s.

Left: the inventory on a first start builds two more pipelines after the doll (645 ms).

## At a dungeon's wall (December 31): what a body pays for small faces, and what did not help

A body is stopped by faces, and a dungeon's wall is many small ones: 0 to some 200 triangles lie within half a metre of a man there, 1272 at one
place in a blight (that level: 451 thousand in all). Counted headless on a busy PC: the counts are firm, the times rough.

| pressed at | moves tried a tick by the step (before) | one tried move |
|---|---|---|
| open ground | 0 | - |
| a plain box | 16 | 0.016 ms |
| barrow | 12 to 14 | 0.3 to 0.8 ms |
| catacomb | 14 | 0.8 to 2.8 ms |
| blight | 1 to 11 | 4 to 14 ms |

**Cured: the step.** `RigActor._step_up` tried every length of step at every height, each tick, in vain. Straight at a wall it now asks first whether
the shortest is barred (`_barred`, two overlap questions). `tests/perf/test_wall_step.gd` takes each step the old way and the new from one stand.

**Tried and dropped: fewer faces to walk against.** Do not try it again without a new idea.
- Flat neighbours in one plane are joined already, whatever they are made of (`VoxelVolume.collision_from_grid`).
- Closing the pits of 2 or of 4 voxels (a prototype, 24 places by the walls of blight, catacomb, barrow and cave), one `move_and_slide` in ms where he
  touches the wall:

| place | faces: true / 2 closed / 4 closed | ms: true / 2 closed / 4 closed |
|---|---|---|
| blight 1 | 8814 / 5306 / 2534 | 3.3 / 3.2 / 6.3 |
| catacomb 1 | 708 / 570 / 384 | 2.0 / 2.0 / 1.0 |
| catacomb 3 | 588 / 424 / 332 | 2.0 / 0.9 / 0.7 |
| catacomb 4 | 696 / 518 / 354 | 0.2 / 1.1 / 0.2 |
| catacomb 5 | 1986 / 724 / 368 | 1.0 / 2.3 / 2.0 |
| barrow 1 | 468 / 400 / 294 | 1.2 / 1.1 / 1.1 |
| cave 1 | 7812 / 5542 / 3238 | 11.3 / 11.5 / 9.4 |

  Fewer faces, no steady gain in time, and he stands up to 7 cm elsewhere. Where he touches nothing a move costs 0.01 to 0.3 ms with any of them.
- A ray costs 0.001 to 0.009 ms among the same faces: the lens and whatever else asks by rays does not pay for them. Bodies do, foes too.

## Round six (December 17, night): the 1% lows at their source, Continue 10.3 s

Same conditions as round five: windowed, 1920x1080, High, through `gdrun.sh -m`. Total CPU load is given as avg /
p10 / p90 beside every run. Before and after runs were taken back to back, but the PC's load moved between them, so
the load is part of every comparison. None of these runs was on a quiet PC.

### What changed

- **Flames on the GPU.** `VoxelFlameField` draws every fielded flame with `rendering/voxel_fire.gdshader`, the
  valley fires' shader, which has the same pose and heat as `VoxelFlame.pose`. Each instance carries its cube's
  seed, tongue, phase and size. A fielded flame runs no script after `_ready`: the inn's and dungeon's 103 flames
  were 1 236 cube poses on the CPU every frame. The field rewrites a flame only when it moves, hides or goes, and
  checks for that 10 times a second. The light flicker was already one pass in `LightPool`.
  - Pictures: `frames/r6_flames_flagon_hearth_before_after.png` and `frames/r6_flames_dungeon_brazier_before_after.png`
    (before on the left, after on the right, the same camera; `tools/perf/flame_frames.gd`).
  - The hearth shows the same three-tongue fire behind the logs: amber at the core, red at the tips.
  - The brazier shows the same tall flame over the coals.
  - Only the phase of the motion differs between the two halves, because a flicker is never caught twice.
- **Critters (Pillar P8, NPC-cheap).**
  - Every bug and moth keeps one slot in its flipbook frames, and is written only when it moves. There are no
    per-frame lists.
  - A bug within 9 m and on screen steps every frame. Out of view, or further off, it steps every 4th frame with
    the time it missed. Past 22 m it keeps still, as before. Moths do the same at 8 m.
  - Bat roosts that are quiet and more than 30 m off are posed every 4th frame.
- **The caption strip** stops processing while no caption shows or waits, and starts again when one is pushed.
- **Valley clocks.**
  - The living clock reads the sky at 4 Hz. A Chronicle step, or its refresh jobs, still runs on the frame it is
    due.
  - The sky relights once a second instead of four times; at the default day the sun moves 0.2 degrees a second.
  - The waystone stones' empty `_process` is switched off.
  - None of these allocate per frame.
  - Combat ticks from `living_valley.gd`, which is combat-feel's; I did not touch it.
- **The inn's staged build.** `inn.p.to_hearth` (88 ms in play) is now three steps: `to_hearth` (edge walls),
  `stair_ramp`, and `hearth_activities`. The hearth stations' visuals are then built one per frame
  (`hearth_visuals`), the same way the tales-and-gear stations were in round five.
- **The barrow at Continue.** `DungeonBestiary.plan_data` (the monster data, stand columns and occupant plan; no
  nodes) runs on the valley's dungeon worker, and `setup` takes it as `pre_planned`.
  - Headless, single thread, the plan alone is 330–1 094 ms (`tools/perf/barrow_bench.gd`).
  - At Continue, world.embedded_dungeon went from 637–711 ms to 223 ms, and dungeon.bestiary from 435–476 ms to
    under 75 ms.
- **door_perf names a long frame's phases.** It reports when drawing started and ended after the last frame, how
  many physics ticks ran, the measured render CPU and GPU times, and the new pipelines.

### Before and after (ms, fps)

| Scene / step | Before (run, CPU) | After (run, CPU) |
|---|---|---|
| Inn standing: avg / 1% low | 102.0 / 29.7 fps (r7base, 33/24/45) | 113.4 / 34.3 fps (r7a, 53/36/77) |
| Inn standing: scripts in the worst 1% | 11.4 ms | 5.8 ms |
| Inn turning: avg / 1% low | 104.0 / 30.3 fps | 114.8 / 31.1 fps |
| Inn turning: scripts in the worst 1% | 11.3 ms | 7.7 ms |
| Dungeon standing: avg / 1% low | 119.4 / 70.2 fps | 119.8 / 49.9 fps (render CPU 5.5 to 10.2 ms: load) |
| Dungeon turning: avg / 1% low | 128.0 / 50.4 fps | 123.9 / 42.9 fps |
| Valley square, settled: avg / 1% low | 67.8 / 25.4 fps (r6v, 49/41/62) | 84.6 / 65.2 fps (r7v, 28/18/43) |
| Valley highroad at speed | 75.2 / 29.4 fps | 110.9 / 46.8 fps |
| Valley Deepwood trail | 76.4 / 26.3 fps | 122.9 / 51.1 fps |
| Valley combat (bandit camp) | 68.0 / 23.0 fps | 97.6 / 45.9 fps |
| Valley day rollover | 71.0 / 33.2 fps | 87.8 / 27.7 fps |
| Continue: first frame / card down | 12 705 / 13 136 ms (r6m3, 54/48/63) | 10 294 / 10 626 ms (r7m1, 49/28/93) |
| Continue: the frame about 3.5 s in | 228–277 ms | 166 ms |
| Door-in 1 / door-in 2 (first frame) | 1 778 / 475 ms | 1 171 / 493 ms |
| New Journey, first frame | 16 966 ms | 14 465 ms |

- The inn's scripts share of its worst frames halved, but the dungeon's after run had a third more CPU load, and its
  worst frames are render CPU. The dungeon pair needs the quiet-PC window before it says anything.
- The valley's after run was on a quieter PC (28% against 49%), so part of its gain is the load.

### The inn's 1% low is now physics

The inn's worst frames are physics (13.5–17 ms of physics scripts and 13–16 ms of other physics per frame), and long
frames run 2 to 7 physics ticks to catch up.

- The Bubble's own parts are small. `tools/perf/inn_physics_probe.gd` (headless, fixed 60 fps) shows host 1.2–1.8
  ms, matter region 0.3–0.6 ms, matter actors 0.6–0.9 ms, and people 0.1 ms. Yet the engine's physics time is
  15–16 ms after the first 10 s (25–30 ms before).
- The inn has 110 static bodies with 730 818 triangles of concave collision (the whole dungeon map under the
  taproom), 56 more for the matter region with 64 910, and 110 hit-box areas, which only monitor and are cheap.
  Taking each group out of the space in turn gave no clear single cause (the time falls by itself as the inn
  settles).
- `max_physics_steps_per_frame` would bound the catch-up; that is the lead's call, in requests.

### Continue's long frames, named

- **About 3.5 s in, 166 ms** (was 228–277). It is not script time: drawing ended 15 ms into it, and one physics tick
  ran. About 130 ms then pass inside the engine between the end of the draw and the next frame's process, with no
  new pipelines and render CPU 2.1 / GPU 9.6 ms. What is left is the engine's own step (present, OS events or a
  join), so the next tool is a native profile, not more spans.
- **Later frames** are staged inn steps behind play: inn.trader 87 ms, inn.people 81 ms, inn.people_whud_node
  80 ms. Each ran with 6 or 7 physics ticks of catch-up.

### Census inn 176 (budget 170)

It came in with integration's merge of prod-first-look, `0f828a3a`.

- Census runs at earlier commits: 166a7737 reads 70, 38439304 67, 77dae33f 66 and 292dada3 66; 0f828a3a and
  67d1a443 read 176.
- The cause is the two door torches `InnEvening._light_the_way_in` adds. With them skipped, the estimate is 104.
  Their cube shadows reach the taproom's casters: omni passes at the in-play eye go from 34 to 144.
- I asked first-look, in requests, to unshadow or shorten them. The budget is not raised.

### Crashes

The stations suite (`test_wave7_valley_stations`) ran 30 rounds under combat-feel's debugger script, at idle
priority, in its own slot, beside the other lanes' runs. All 30 passed with no fault recorded, so there is still no
address for first-look's exit 139. The loop stopped at 30 rounds, as the lead asked.

## Round five (December 17): Continue under 12 s, door-in, what the spikes are made of, P24

Every number is from the real windowed game at 1920x1080 on the High preset, through `gdrun.sh -m`. Other lanes'
headless jobs ran beside every run (3 to 4 other slots busy). CPU load (total, sampled every 5 s) is given as
avg / p10 / p90. Load times would be shorter on a quiet PC. Spike *shares* (which part of a long frame dominates)
should hold on a quiet PC. Absolute 1% lows would not: they are lower bounds.

**Loads and doors (door_perf).** Times are ms from the click to the first frame / to the card fully down.

| Run | CPU | Continue | New Journey | Door-in 1 | Door-in 2 | Door-out 1 |
|---|---|---|---|---|---|---|
| r5m1 (HUD parts lazy) | 52 / 37 / 74 | 13 456 / 13 873 | 14 462 / – | 1 066 / 1 911 | 404 / 524 | – |
| r5m2 (+ terrain cache, far ring on a worker) | 63 / 42 / 91 | 13 101 / 13 455 | 15 142 / – | 1 207 / 2 162 | – / 621 | – |
| r5m3 (+ finished-prefab user cache) | 49 / 35 / 65 | **10 720 / 11 128** | 13 274 / 13 605 | 891 / 1 615 | 424 / 607 | 682 / 888 |
| r5m4 (+ shorter card hold and sweep) | 47 / 36 / 62 | **10 394 / 10 626** | 13 784 / 14 108 | 911 / **1 539** | 410 / **465** | 447 / 552 |
| r6m1 (integration 3e2e735d merged) | 55 / 43 / 69 | 15 354 / 15 679 | 19 935 / 20 404 | 1 615 / 2 005 | 415 / 463 | 632 / 856 |
| r6m2 (+ barrow lint 4.1 → 1.2 s, geometry beside it) | 49 / 36 / 63 | 13 419 / 13 825 | 14 377 / 14 766 | 1 359 / 1 681 | 457 / 524 | 552 / 685 |
| r6m3 (+ inn clone check and stations off the frame) | 54 / 48 / 63 | 12 705 / 13 136 | 16 966 / 17 423 | 1 247 / 1 778 | 405 / 475 | 480 / 689 |

**After the integration merge (3e2e735d)**, Continue went from 10.4 s to 15.4 s.
- Most of that was the valley's embedded dungeon, now combat-feel's BarrowHalls (528 x 128 x 544 voxels).
  - Its worker took about 7 s on one thread: build 1.6 s, walkability lint 4.1 s, mesh 1.1 s.
  - The world build waited 2.3 s for it (dungeon.prefetch_wait).
- The lint now builds its walk grid on the WorkerThreadPool (2.2 s → 0.4 s), and headroom reads the volume's bytes.
  The lint's digest is unchanged.
- The collision and mesh are built on a second worker beside the lint. prefetch_wait is now 0.
- Still over the old figures:
  - The barrow's main-thread work: world.embedded_dungeon 637–711 ms, was 209. Of that, dungeon.bestiary is
    435–476 ms, was 140.
  - A general rise of 100–300 ms in economy.mounts, grounded props and the craft job start.
- Continue is 12.7–13.4 s at 49–54% CPU, so the 12 s target is missed by about 1 s on this shared PC. The barrow's
  main-thread setup, about 0.5 s over the old dungeon, is the clearest remaining item. It belongs with combat-feel's
  barrow.
- **Door-in 1** is 1.4–1.8 s. Its first live inn frame drew in 104–294 ms during the sweep, with process up to
  154 ms. **Door-in 2** stays at 0.5 s.
- **First-look's longer view:** the valley paths (r6v, CPU 49 / 41 / 62) averaged 68–76 fps, against 65–79 before
  the merge. In the worst 1% the GPU took 6.9–13.9 ms. That is inside run-to-run noise on this PC, so its 0.1–0.6 ms
  is not visible here.

- Continue's world_build fell from 8 790 ms (r5m1) to 6 455 ms (r5m3).
  - The terrain tile meshes are cached: shipped for the default world, user cache otherwise. terrain_ms went from
    2 120 to 731–945.
  - The far ring's quads are built on a worker.
  - The finished craft prefabs (their mesh surfaces) are kept in `user://cache/craftpf_*.bin`, so a warm Continue
    neither grows them nor reads them back. t_read went from 796–868 ms to 1 ms.
  - craftpf is not shipped: the 130 prefabs come to 74 MB, over the 40 MB budget.
- Shipped caches now total 14 files, 30 771 978 bytes: field 1, terrain 1 (+24 954 279 bytes), craft 11, dungeon 1.
  test_shipped_cache SC06 checks that four shipped terrain tiles equal a fresh mesh of the shipped field.
- **Door-in.**
  - The card is held one frame before the pipeline sweep, not three, because the sweep's frames are frames of the
    new place too.
  - The sweep turns through the four quarters first, and stops after them when nothing compiled. A parked inn
    compiles nothing: 0 draw-time compiles in every door run.
  - The first door-in is 1 539 ms at 47% CPU, against the 1.5 s target. Its remaining cost is the inn's first live
    frames, 113 to 196 ms each. It is not the card or the sweep. The second door-in is 465 ms.
- **Frames over 100 ms in play** (10 s after each load, r5m4):
  - New Journey has 3: inn.matter_view 93 ms and inn.p.to_tales_gear 98 ms, both staged inn steps behind play, and
    one 144 ms frame at 3.0 s.
  - Continue has 1: 150 ms at 3.5 s, with process 49 and physics 43.
  - Door-out (2) has 1: 103 ms on its first frame.
  - Both door-ins have 0.
  - The staged inn steps are the remaining work for the "no frame over 100 ms" goal.

**What the spikes are made of.** route_perf now records, for the worst 1% of frames of each path, which part
dominates each frame:
- **scripts:** process.
- **physics_etc:** from draw end to the next process, so the physics ticks.
- **render_cpu:** culling and draw submission.
- **gpu.**
- **sync.**

`tools/perf/spike_ablation.gd` turns each script's processing off in turn, headless, and names the scripts. Its
per-script numbers are noisy on a shared PC (±3 ms), so only the large ones are quoted. Runs: r5s2 (scenes, CPU
60 / 46 / 71) and r5v (valley, CPU 51 / 40 / 70).

| Scene | Avg fps / 1% low | Top three causes of the worst 1% |
|---|---|---|
| Valley square, first circle after load | 65.2 / 11.0 | 1. The Flagon's staged build steps behind play (scripts 150–161 ms in the five worst frames). 2. AI director peaks (ai 157 ms in the worst frame). 3. New nodes entering (+63 to +194 per frame). |
| Valley square, later / highroad / Deepwood | 72–79 / 28–38 | 1. Render CPU (culling and draw submission) 25–33 ms. 2. Process scripts 13–37 ms: atmosphere_rig, waystone stones, caption strip and living clock, about 4–5 ms each. 3. Physics scripts up to 18 ms (player_controller physics 4.3 ms on average, 23.5 ms at worst). |
| Hamlet (standing) | 80.8 / 27.2 | 1. Physics ticks and physics scripts (18.2 ms, 12.1 of it scripts; hamlet_world physics). 2. Render CPU 15.5 ms. 3. voxel_rig across 51 villagers (6 ms at worst). GPU about 5.8 ms. |
| Inn (standing) | 70.5 / 19.7 | 1. Physics, 28.5 ms, 25.5 of it scripts: 103 voxel_flame nodes, voxel_rig, voxel_npc and dungeon doors. 2. Process scripts 12.8 ms: flames, light_pool, the notice and toast bar, dungeon_audio. 3. Render CPU 9 ms. GPU 6.6 ms. |
| Dungeon (standing) | 91.5 / 38.3 | 1. Process scripts 14.1 ms: crawlers, flyers (35.7 ms at worst) and the caption strip (42 ms at worst). 2. Render CPU 9.7 ms. 3. The 103 voxel flames (4.4 ms, 9 ms at worst). |

The GPU never dominates a spike frame. The lead's targets for these frames, 60 fps 1% lows at 1080p High, are not
met on this shared PC. The causes are CPU-side scripts and physics in each scene's own systems. They are owned by
the scene lanes, and the per-script numbers above are where to start.

**wave7_perf P24 (memory +280 MB) was a leak.** `tools/perf/realm_memory_probe.gd` does P24's four round trips
twice:
- The second valley added another 157.8 MB, each further valley visit added the same again, and nothing else grew.
- The valley's landscape owned its field and site plan. The field held the landscape (`VoxelTerrainField.landscape`)
  and so did the grammar (`WorldGrammar._landscape`), making two reference cycles. Every valley's landscape, field
  and grammar outlived the valley.
- The field now drops the reference after `build()`. The grammar keeps a WeakRef after planning, because
  `get_vignette_anchors` still asks the landscape for ground heights.
- The probe shows the landscape alone used to stay at +33 MB per copy (and +820 MB with its craft job).
- That left 125 MB per valley. The probe's weak references showed the whole `ValleySession` graph surviving: 27
  subsystems (chronicle, quests, needs, purse, deeds, the m8/m9/m13 hubs, the save adapters) that hold the session
  and each other. Nulling the session's own members freed all 125 MB. `ValleySession.release()` does that, called
  from LivingValley's PREDELETE. It is not called at teardown, because a parked valley keeps its session.
- After the integration merge (3e2e735d) the probe ends both passes at the same +124.8 MB, so the second pass adds
  nothing. That +124.8 MB is a one-time cost: scripts, data tables and shared materials, freed at exit.
- wave7_perf now passes 32/32: P24 delta +124.0 MB (limit 240), reclaimed 92.4%. P32's digest is unchanged
  (bc91fe616daae4ad).

**test_settle_arson.** Two runs on this PC:
- Run 1: settle worst 27.1 ms (passes, limit 30). note_bricks 5.30 ms against a 5.0 ms limit (fails).
- Run 2: settle worst 41.0 ms, note_bricks 32.6 ms. Both fail.
- Medians were 4.0 ms with p99 10.1 ms in both.

The worst frames are outliers on a busy PC. The test's wall-clock limits are not stable under shared load. It should
be judged on a quiet PC, or on p99.

## Fourth pass (December 17): SOAK-07, shipped caches, the inn built behind play, draw calls

Windowed runs here used `gdrun.sh -m` (door_perf, `ship1`, `ship2`) or `-w` (route_perf `exp=3`, `dc2`). Other
lanes' headless jobs ran beside every one. CPU load (total, sampled every 5 s) is given as avg / p10 / p90.

**SOAK-07 (the "too far away" errors).** The cause was explicit Euler springs in `RigAnimator`: the guard kick spring
(w0 18, zeta 0.55) goes unstable when w0·dt is large (the soak's x5 time scale, or any long frame). `hips_offset`
grew about 2.2x per frame, flipping sign, until Actor1001's hurtbox Areas left the physics world. It came in with the
combat-anim merge `a59556fd`. Each spring is now substepped to at most 1/120 s. test_valley_soak went from 6 064
errors to 9/9 with 0. The lead merged the fix into integration `38811281`.

**Shipped caches.** The voxel field, the craft volumes and the Flagon's dungeon are built at export for the default
seed and settings and shipped in `game/shipped_cache/` (13 files: field 1, craft 11, dungeon 1).
- **Size added to the Windows package: 5 817 699 bytes (5.5 MiB).**
- Files are keyed by `CONTENT_VERSION` (in `game/core/shipped_cache.gd`) and the world's identity (seed, biome, pads,
  dungeon config), not by script hashes. A user cache, if present, is still used first. Arbitrary seeds miss the
  shipped files and build cold as before.
- `tools/ci/shipped_cache_check.sh` rebakes with an empty user folder and fails if any byte differs from the
  manifest (`--write` rebakes). It passes on this commit. Whoever changes world output bumps `CONTENT_VERSION` and
  rebakes.
- The export preset includes `shipped_cache/*.bin`.
- test_shipped_cache 4/4.

**Cold New Journey with an empty APPDATA (shipped caches only):**

| Run | CPU avg / p10 / p90 | New Journey: first frame / longest frozen / card down | Before (third pass, cold) |
|---|---|---|---|
| ship1 | 56 / 35 / 86 | 16 297 / 1 562 / 16 608 ms | 49 119–49 645 / 1 564–8 522 / 49 686–50 175 |
| ship2 | 51 / 36 / 86 | 19 249 / 1 896 / 19 602 ms | (same) |

Both runs logged "Dungeon: loaded from cache" with no user cache. ship2's fresh user folder ended the run with
no cache `.bin` at all, so the field, craft and dungeon were never built cold: each came from the shipped files. **A new
player's first load fell from about 49 s to 16–19 s.**

**The inn built behind play.** On Continue and New Journey, the launcher now shows the valley first. 1.5 s later it
builds the Flagon parked, in named steps, within about 3 ms of each frame:
- The inn scene and its sounds load on worker threads first.
- The dungeon meshes are a resumable state machine (`build_meshes_step`).
- The regulars spawn one a frame. `_build_life`, the matter stream and the world HUD mount are split into steps.
- The steps that only matter inside (the world HUD's screens, about 0.7–1 s of UI code; the critters; the prefs) run
  behind the door's card. A half-built inn is finished there too.

| Run | CPU avg / p10 / p90 | Continue: first frame / card down | Before (third pass, warm) |
|---|---|---|---|
| ship1 | 56 / 35 / 86 | 17 834 / 18 115 ms | 21 274–23 489 / 21 686–23 949 |
| ship2 | 51 / 36 / 86 | **14 599 / 14 832 ms** | (same) |

- **Warm Continue is 14.6–17.8 s: the 12 s target is not met.** The inn is now off the load. What is left is the
  valley itself: world_build 11.7–12.3 s (dressing 4.3 s, terrain 1.9 s, flora 1.8 s, merge 1.8 s), hud_and_pause
  1.9–2.0 s, economy_binding 1.1–1.2 s and session boot 1.4 s, all at about 50% CPU from other lanes.
- **Staged build in play:**
  - headless DP09: worst step 101–133 ms over 534–616 frames, 1.8–2.1 s of main-thread time in all;
  - windowed ship2: 307 frames, 2.9 s main, worst frame share 190 ms.

  Steps of 100 ms or more are left in play: `inn.matter_view` (the region clone reads back six meshes, about 130 ms)
  and, on a loaded PC, `inn.p.to_collision` and `inn.dress`. **"Never hitch" is not met yet.** The New Journey 10 s
  walk had 9 frames over 100 ms (worst 212 ms). Some of them are pipeline compiles, not the inn.
- **The first door-in's card is now down at 3.1 s** (was 1.24–1.40 s), because the door finishes the world HUD and
  the critters (`finish_ms` 1.1 s) and sweeps the inn's pipelines (0.7 s). Later door-ins: 0.54–0.68 s, and
  door-outs 0.55–0.58 s.
- The inn scene's start cost went from 896 ms to 12 ms, because it now loads on a worker.
- test_door_parking 10/10: DP09 (the inn builds parked behind play, the camera is kept, the groups stay clean, the
  first door-in walks into the same inn) and DP10 (a half-built inn is finished by the door's card and freed at a
  return to the title, with 0 orphans).

**Draw calls in the square** (route_perf `exp=3`, 12 stops round the square, `-w`, `RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME`
including the shadow passes):

| Run | CPU avg / p10 / p90 | Max over the 12 stops | Base at the peak | Encounters hidden drop |
|---|---|---|---|---|
| dc1 (before) | 58 / 44 / 75 | 337 | 340 | 67 |
| dc2 (after) | 55 / 39 / 77 | **335** | 341 | 36 |

- `ValleyCombatEncounters` now has a draw range of 130 m for its non-MultiMesh parts.
- The 365–384 figure was the **dungeon** scene's row (dc1: p50 373, max 383). On integration `a83b52c9` it is
  p50 333, max 339, after the scenes lane turned off the critters' shadows.
- **Every view measured is at or under 350: the square 335, the dungeon 339, the inn 323, the hamlet 222.**
- `frames/drawcalls_square_peak_335.png` shows the peak view (u = 0.92). It looks north over the fountain, with the
  striped market stalls, the half-timbered houses, the bunting and the forest ridge, the player in the foreground,
  and the first-evening card at the left.

**Scene rows after the hamlet haze fix** (route_perf, 30 s standing, `-w`; dc1 at CPU 58 / 44 / 75, dc2 at
55 / 39 / 77):

| Scene | dc1: avg fps / 1% low | dc2: avg fps / 1% low |
|---|---|---|
| Hamlet | 4.6 / 3.5 | **79.1 / 26.0** |
| Inn | 70.5 / 25.0 | 45.9 / 8.4 |
| Dungeon | 80.5 / 18.3 | 50.8 / 11.2 |

- The hamlet's volumetric fog was the cause of its 4.6 fps.
- The inn and dungeon rows in dc2 had GPU frames of 40–65 ms within their first second, while my own headless suite
  ran beside them. They need a `-m` rerun before anyone reads them as a regression.

**`InnBubble._slide_off_heads`** (cloud E's fix): `tools/perf/head_slide_probe.gd` times it in the settled inn over
600 physics frames, headless. With 10 actors: avg 0.022 ms, p99 0.047 ms, max 0.076 ms. No actor took the
extra `test_move` branch: every one at rest had a floor contact. **That is well under the 0.2 ms bar, so it needs no
stagger.** The worst case would be 20 actors all taking `test_move` in the same frame. That has not been measured.

## What changed (second pass)

1. **The loading card moves while the game loads** (`ui/loading_veil.gd`, `core/load_trace.gd`).
   - The long loads block the main thread for 15 to 35 s, so before this the card was a still picture.
   - `LoadTrace.pump` is set by `RealmLauncher._veiled` while a veiled job runs. Every LoadTrace span and stage
     mark, and every wait on worker threads (`LoadTrace.wait_group` / `wait_task`, which replace the plain
     `WorkerThreadPool.wait_*` in the overworld, terrain field, flora bank, landscape builder, craft job, site draw,
     dungeon, inn matter view and valley world), calls `LoadingVeil.pump_frame()`.
   - `pump_frame` draws one frame with `RenderingServer.force_draw` at most every 50 ms, and lets Windows have its
     events every 250 ms (so the window never shows "Not responding").
   - While the card is opaque, the 3D world is switched off (`viewport.disable_3d`), so a pumped frame costs about a
     millisecond.
   - The fill and a gilt glint travel along the progress rule. Both are moved by position only, which reaches the
     renderer without a process frame. The fill creeps towards 92% on a 9 s time constant between real progress
     marks and never goes backwards.
   - New Journey pumped 389 to 461 frames, Continue 151. The longest frame the player sees during New Journey fell from
     about 25 000 ms (one frozen frame) to 1 852 to 2 245 ms (one long GDScript stretch with no span in it).
2. **Shader pipelines are compiled behind the card.**
   - `LoadingVeil.prewarm_pipelines()`: before the card fades, a temporary camera copies the player's camera and turns
     through 8 headings at two pitches. It stays on a heading while Godot's DRAW pipeline-compile counter is still
     rising (at most 40 frames).
   - `RealmLauncher._prewarm_inn_pipelines()`: after the inn prewarm, the valley is parked for a moment, the parked
     inn is shown with its processing off and swept the same way, then both are put back as they were. Nothing in
     either world's state changes (test_door_parking 8/8, test_flagon_door 12/12).
   - The first Flagon door-in now compiles 1 pipeline instead of 12.
3. **The barrow inside the valley is meshed on the worker that already prefetches it.**
   `ValleyWorld._start_dungeon_prefetch` now also builds the collision faces and one whole-volume visual mesh. The
   main thread only adds one MeshInstance (`DungeonVisuals/BatchedStaticMesh`, materials by surface name, glow
   apart). `dungeon.chunks_merge` went from 1 374–1 746 ms to 47–55 ms. This took away the GPU read-back that
   `merge_static_meshes` did on the main thread. ws9 census valley (17/17) and test_ws8b_valley_barrow (5/5) pass.
4. **`SaveGame.validate_file` is memoized** by path, size and MD5. A 5.9 MB save took 975–1 063 ms to validate and
   Continue validated it three times. MD5 costs 9 ms. A hit returns a deep copy (100 ms).
5. **Continue does not scan the saves twice** (`scenes/menu/main_menu.gd`, the UI lane's file, one function-scoped
   change). `trigger_continue` reuses the discovery from the title screen when the saves' `path|mtime|md5` stamp is
   unchanged. The card now rises 14–15 ms after the click (it used to be about 2.4 s).
6. **Two more pieces of the valley build moved to worker threads** (`world/grammar/voxel_overworld.gd`):
   - the flora grid scan, one row per task, folded back in row order (it was 1.0 s on the main thread);
   - each craft cell's mesh commit, on the cell's merge worker; the glow faces still join the one valley glow mesh in
     cell order on the main thread.
   test_world_grammar 49/49 and test_valley_ground 16/16 hold the goldens.
7. **Measuring.**
   - LoadTrace spans inside the inn build (`inn.*`), the dungeon tiles (`dungeon.*`), the flora and far ring and terrain
     merge (`flora.*`, `far_ring.*`, `terrain.merge_nodes`).
   - `door_perf.gd`: all five pipeline monitors per drawn frame, the LoadTrace snapshot per transition, the veil's
     timings (`raise_after_trigger_ms`, `card_drawn_ms`, `job_ms`, `lower_ms`), pumped frames, both sweeps, and inn
     bubble diagnostics on every frame over 100 ms. With `shots=1` every 20th pumped frame is saved.
   - `route_perf.gd`: per-frame phases (process, to draw, draw, after draw) as p50/p95/p99/max, a physics-tail stamp,
     and `exp=1`, which runs the square for 20 s six ways (as is, 1280x720, no sun shadows, AI paused, fog/SSAO/SDFGI/
     glow off, as is again).

## Third pass: loads with `gdrun.sh -m`, High preset (December 17)

door_perf now applies High at boot and after each load. Before this, door_perf ran on the game's default, which is
Medium; the second pass's door numbers above are on Medium. Every run here used `-m`, so no other window ran
beside it. Headless jobs from other lanes still ran: CPU averaged 45–55% (p90 69–98%).

| Run | Cache | New Journey: first frame / longest frozen / card down | Continue: first frame / card down | First door-in: card down |
|---|---|---|---|---|
| cold1 | empty APPDATA | 49 645 / **8 522** / 50 175 | 22 292 / 22 680 | 1 300 |
| cold2 (+ dungeon build pumps the card) | empty | 49 119 / **1 564** / 49 774 | – | 1 403 |
| cold3 (+ inn voxels prefetched on a worker) | empty | 49 152 / 2 777 / 49 686 | 21 449 / 21 829 | 1 367 |
| warm4 | warm | 23 893 / 1 969 / 24 528 | 21 274 / 21 686 | 1 373 |
| warm5 (last commit's code) | warm | 20 873 / 1 540 / 21 391 | 23 489 / 23 949 | 1 240 |

- **A new player's first New Journey is about 49 s** behind a moving card. Where the time goes (cold2):
  - voxel field, 11.0 s;
  - craft prefab growth, 4.3 s;
  - terrain and far ring, 3.2 s and 1.4 s;
  - the Flagon's dungeon build, 6.5 s;
  - the rest of the inn, 8 s.

  These caches are keyed by script hashes, so every update that touches those scripts puts every player through
  the cold path again. Generating them at export time is the real fix (`requests/perf.md`).
- **The cold dungeon build no longer freezes the card.** The longest frozen frame went from 8.5 s to 1.6–2.8 s,
  because DungeonBuilder.build now pumps the card between ops.
- **The Flagon's voxels are now prefetched.** The launcher starts them on a worker before the valley build:
  - cold `inn.generate` went from 6 512 ms to 46 ms;
  - the cold inn prewarm went from 14.6 s to 6.9 s.

  cold3's valley build grew by the same amount, though: field 13.5 s, craft 8.5 s, at p90 98% CPU. So on this PC
  the total did not move. On a quiet PC the worker should be free.
- **The inn tiles now start meshing early**, under the materials and MatterSim region. `dungeon.tiles_wait` went from
  1.8–2.3 s to 1.5–1.8 s.
- **Warm Continue is 21.3–23.5 s.** Valley ready takes 13–16 s and the inn prewarm 5.6–7.6 s. **Target 12 s: not met.**
  The inn's `inn.people` (1.3–1.7 s) is about 0.4 s bubble, 0.1 s collision start, 0.1 s hearth and tales, and
  **0.8 s `_build_local_player`**: the inn builds its own player rig.
- **Door-in card down is 1.24–1.40 s; door-out 0.45–0.57 s. Both meet 1.5 s.**
- **No frame over 100 ms after any load in any of the five runs.**

## Loads, before and after (ms)

`base2` is the lane's base, warm. `pump2` is after items 1 to 5; `pump3` after all of them (the last commit's code).
All warm; CPU 41%, 50% and 37% on average.

| Transition | base2: first frame / longest frozen | pump2: first / frozen / card down | pump3: first / frozen / card down | Target |
|---|---|---|---|---|
| New Journey → valley | 25 268 / **25 021** | 43 397 / 2 245 / 43 952 | 22 111 / **1 659** / 22 606 | – |
| Valley → Flagon, first time | 436 / 236 | 565 / 231 / 1 450 | 385 / 189 / **1 288** | ≤ 1 500 |
| Inn → valley | 333 / 113 | 441 / 107 / 554 | 372 / 144 / 507 | ≤ 1 500 |
| Valley → Flagon, second time | 350 / 79 | 439 / 94 / 638 | 248 / 49 / 368 | ≤ 1 500 |
| Inn → valley, second time | 305 / 105 | 466 / 107 / 565 | 325 / 101 / 420 | ≤ 1 500 |
| Title → Continue → valley | 25 173 / **24 088** | 22 301 / 2 184 / 22 831 | **21 300** / **1 570** / 21 784 | ≤ 12 000 warm |

- "First frame" is the first frame of the new place, under the fading card. "Card down" is when the card has gone and
  the player can play.
- **New Journey was slower in pump2** (43.4 s against 25.3 s). Its valley `ready` was 34.2 s against 16.7 s, with
  every prefab in the dressing at 5–20 s: the craft cache was cold in that run (`t_grow` 8 850 ms against 12 ms on
  Continue), and pump1, same code less the inn sweep, took 37.3 s. The New Journey number swings with the craft cache
  and the CPU load and is not a fair before/after. Continue, which reads the same warm cache in both runs, is.
- In pump3 the craft cache was warm again and New Journey took 22.1 s.
- **Warm Continue: 21.3 s, down from 25.2 s. The 12 s target is not met.** pump3: valley `ready` 13.5 s (was 15.3 in
  pump2 and 16.2 in base2), `world_build` 9.6 s (flora 0.92 s, was 1.75), inn prewarm 7.2 s, inn sweep 0.33 s.
  Where the 22.2 s job went in pump2, in detail:
  - valley `ready` 15.3 s: overworld 9.9 s (dressing 4.3, terrain 2.4, flora 1.7, far ring 0.9, water 0.5),
    hud_and_pause 1.25, economy_binding 1.07, session_boot_and_load 0.87, prepare_field 0.72, terrain collision 0.42;
  - inn prewarm 6.3 s: `inn.meshes` 2.8 (of which `dungeon.tiles_wait` 1.8 on workers), `inn.people` 1.5,
    `inn.region` 0.64, `inn.sound_matter_view` 0.57, `inn.generate` 0.31;
  - inn pipeline sweep 0.39 s.
- **The Flagon door meets 1.5 s**: the card is down by 1 288–1 450 ms on the first entry and 368–638 ms after. The
  first entry still spends 652–702 ms in the door's own sweep (9 frames with 1 compile). The frames are slow, not the compiles;
  the second entry's sweep is 133 ms.

## Frames over 100 ms after a load (10 s walks)

| After | pump2: 1% low / worst ms / > 100 ms | pump3: 1% low / worst ms / > 100 ms | Draw calls (pump3) |
|---|---|---|---|
| New Journey (valley) | 23.3 / 102.9 / 1, at 0.1 s | 36.1 / 51.1 / **0** | 233 |
| First door-in (inn) | 32.5 / 36.5 / 0 | 40.5 / 26.9 / **0** | 360 |
| Door-out (valley) | 20.1 / 82.3 / 0 | 38.3 / 42.0 / **0** | 243 |
| Second door-in (inn) | 18.6 / 103.7 / 1, first frame | 18.0 / 72.0 / **0** | 329 |
| Second door-out | 27.8 / 60.4 / 0 | 28.4 / 39.8 / **0** | 243 |
| Continue (valley) | 23.5 / 53.6 / 0 | 35.2 / 55.8 / **0** | 242 |

- base2's first door-in had 4 frames over 100 ms (123, 103, 296, 142) and a 1% low of 7.4 fps. pump2 has none on the
  first entry.
- pump3 had no frame over 100 ms after any load. pump2's two 103–104 ms frames were in the first 0.1 s, under the
  fading card. Neither changed a pipeline count. The
  New Journey one added 36 nodes; the door-in one did not. Not explained.
- **Draw calls are within 350 everywhere measured after loads**: valley 235–245, inn 329–361. The inn's old 905 is
  gone since ws9b. The first door-in's 360–361 is just over.

## The valley's frame time, and the 1% lows

`rbase1`, route_perf `long=300` on the base, CPU 46% on average:

| Walk | s | fps avg | 1% low | p95 ms | Worst ms | > 33 ms | Draw calls p50 / max |
|---|---|---|---|---|---|---|---|
| Title screen | 30 | 132.9 | 41.4 | 16.9 | 31.0 | 0 | 91 / 94 |
| Belorgard square | 300 | 70.0 | 25.9 | 24.2 | 72.2 | 208 | 282 / **379** |
| East highroad | 150 | 88.7 | 33.2 | 18.1 | 61.3 | 27 | 208 / 305 |
| Deepwood trail | 150 | 90.0 | 40.5 | 17.1 | 39.4 | 5 | 224 / 267 |

**What the "post/phys" time is.** The first pass read the slow frames as time "between the end of drawing and the next
physics step". The new stamps say otherwise. In every slow frame (33–52 ms) the time is inside `RenderingServer`'s
draw, between `frame_pre_draw` and `frame_post_draw`: 15–28 ms, while the measured render CPU time of the viewport is
1–3.6 ms and its GPU time 8–10 ms. Physics after the draw is 1–5 ms; process is 8–15 ms. So the time is a wait inside
the draw call that is neither the viewport's measured CPU nor its GPU work.

`route_perf exp=1` (run `exp1`, after all the changes here, CPU 47% average) then held the square for 20 s six ways:

| Square, 20 s | fps avg | 1% low | Worst ms | > 33 ms | draw phase p99 / max ms | Draw calls p50 / max |
|---|---|---|---|---|---|---|
| As is | 84.1 | 28.7 | 57.7 | 6 | 12.9 / 32.7 | 280 / 372 |
| 1280x720 window | 87.5 | 30.8 | 44.3 | 6 | 13.6 / 21.7 | 270 / 369 |
| Sun shadows off | 82.7 | 34.0 | 48.4 | 4 | 11.3 / 22.5 | 203 / 265 |
| **AI director paused** | 89.0 | **47.1** | **27.7** | **0** | **9.8 / 14.9** | 279 / 369 |
| Fog, SSAO, SDFGI, glow off | 78.0 | 26.3 | 61.4 | 8 | 13.0 / 21.1 | 282 / 365 |
| As is, again | 73.5 | 30.1 | 45.2 | 5 | 12.7 / 21.9 | 282 / 369 |

- Resolution and the environment effects change nothing, so the GPU is not the limit. Sun shadows cut 75–100 draw
  calls and help a little.
- **Correction (third pass):** the "AI director paused" row above is wrong as evidence. It only disabled the
  director node; LivingValley calls `AiDirector.tick` itself, so the residents still thought and walked. Only their
  rigs' `_process` stopped. The good row was a quiet moment on a shared PC. See exp2 below.

### exp=2: the residents, measured properly (third pass, `gdrun.sh -m`)

`route_perf exp=2` samples the square A/B/A/B: as is, the distant-resident pose stagger off, and the AI director
truly detached (no tick, no rig `_process`). Then it samples 20 s standing still. Two runs:

| Square | exp2b: CPU 47% (p90 72%), 1% low / > 33 ms / worst | exp2c: CPU 28% (p90 38%), 1% low / > 33 ms / worst |
|---|---|---|
| As is (two samples) | 24.4, 23.4 / 20, 24 / 72, 58 | **52.1, 48.2 / 0, 0 / 24, 30** |
| Pose stagger off | 25.0, 26.6 / 19, 13 / 64, 60 | 49.9, 63.4 / 0, 0 / 25, 21 |
| AI director detached | (exp2b only stopped the node) | 54.8, 67.0 / 0, 0 / 22, 18 |
| Standing still, looking north | – | 67.5 / 0 / 17 |
| Title screen | 65.0 / 0 / 21 | 55.5 / 0 / 30 |

- **The square's spikes are the other lanes' load on the CPU, not the residents.** On the quieter PC (exp2c) the
  square as is had no frame over 33 ms (worst 24–30 ms) and a 1% low of 48–52 fps, up from 23–26 at 47% CPU. The
  draw phase's p99 fell from 13–15 ms to 9–10 ms with no change in the game.
- **The residents cost about 2 ms a frame** (process p50 4.1 ms as is against 1.9 ms detached). Detaching them raised
  the 1% low by 3–4 fps. Stagger on and off cannot be told apart in these samples.
- **60 fps 1% lows in the square: close, not met** (48–63 as is on the quieter PC; 67 standing still). The square
  also peaks at 365–384 draw calls, over the 350 budget.
- **What changed for the residents anyway (lead's request):**
  - `VoxelRig.sync_skin()` sets only bones whose transform changed, and none when the pose did not change. A full
    set still happens after attach, rebake, or a bone-count change. Tier-B residents (posed at 10 Hz) no longer
    re-skin on the frames in between.
  - Distant residents are posed every 2nd frame beyond 20 m and every 3rd beyond 30 m from every local eye (each
    player body and each viewport's camera). The skipped frames are staggered by eid, and the body still moves every
    frame. Held residents (talk, fire crew) and anyone within 20 m are posed every frame. Residents never fight or
    get ridden; combat actors are not ValleyResidents.
  - Tier-B 10 Hz poses now start staggered by eid.
- **Strips** (`frames/resident_strip_every{1,2,3}.png`): 8 consecutive drawn frames (about 10 ms apart) of one
  walking resident, cropped.
  - every1: Dain Copper, near, legs and arms moving each frame.
  - every2: Maelis Coin, 20–30 m, partly behind a seated figure; the limbs change every second frame, the body
    every frame.
  - every3: Torwald Reed, the spear watchman, beyond 30 m; the leg swing advances in steps of three frames, each step
    a few pixels.

  At 90–100 fps that is a 30–50 Hz limb update at a distance where a figure is 60–120 px tall. I could not see
  stepping in the strips, but a still strip is weak proof of motion. A short video at 60 fps would be better, and I
  did not make one.
- The director's worst ticks are still 11–25 ms. They are rig builds, `CrowdRig.from_desc` at 12–13 ms for one
  resident or one cart: `RigBake.merge` reads each part mesh back from the GPU. That is the people lane's code
  (`requests/perf.md`). Thinking (schedules, paths) is not the peak, so I did not spread it over frames.

The square's worst moment has 379 draw calls, over the 350 budget.

## Frames

Under `frames/`, 960x540, 256 colours. Taken by door_perf `shots=1` in pump2.

- `card_pumped_new_journey_early.png`: a pumped frame early in New Journey. The card reads "A new journey /
  Galormar / The road ends at dusk, at a village with its lamps already lit." The fill is short and the glint is on it.
- `card_pumped_new_journey_late.png`: 200 pumped frames later, the same card with the fill at about three quarters.
  The animation is real.
- `card_pumped_continue_late.png`: Continue, near its end: "Galormar (old_empire) / The Living Valley / The Flagon's
  door is always open...". The fill is about four fifths. **Still wrong:** the place line shows the internal preset id
  `(old_empire)`; that string comes from the title screen's Continue (UI lane).
- `continue_card_over_valley.png`: the card fading over the first valley frame after Continue: the HUD (compass,
  "Belorgard Village / Amber Dusk", quest card "A Night Under the Flagon's Roof", two "Spelldiscovered" notices) shows
  through. **Possibly wrong:** behind the card the view is timber beams, windows and a stair close to the camera, as
  if the Continue camera starts inside or against a building; I cannot tell which from this frame alone. The notices
  read "World · SPELLDISCOVERED", which looks like an unformatted category id.
- `door_in_card_over_inn.png`: the Sunken Flagon card fading over the first inn frame: dialogue lines top left, a
  quest card, the stance strip, "Wendel: Fidgets" bubble, warm interior. Nothing pops in.

I did not take a frame that shows the barrow's new single mesh from inside the valley. Its geometry is the same voxel
volume meshed in one piece rather than per chunk, and the census and barrow tests pass, but **it has not been checked
by eye**.

## Determinism and tests

All headless through `gdrun`:

- test_world_grammar 49/49, test_valley_ground 16/16, test_flagon_door 12/12, test_journey_continuity 18/18,
  test_valley_load_stress 6/6 (0 orphans).
- test_ws9b_casters 27/27; ws9 census valley 17/17, inn 11/11, dungeon 16/16, hamlet 16/16.
- test_ws8b_valley_barrow 5/5, test_door_parking 8/8, test_step0_core 508/0, test_m6_integrated 17 704/0 (digest
  unchanged).
- test_living_valley_integrated 28/29: the one failure, V5 `live_valley_walkability_zero_fall_tour` (visited 1/7), is
  pre-existing and recorded in `docs/slice/ws7-economy/README.md`.
- `tools/ci/data_tools_ci.sh`: 55/55.

## Not finished

Fourth pass:
- **Warm Continue: 14.6–17.8 s, not 12 s.** The inn is off the load. What remains is the valley's own build and its
  UI.
- **Staged inn steps of 100–190 ms are left in play**, `inn.matter_view` first among them.
- **The first door-in's card is at 3.1 s**, past the 1.5 s target, because it now finishes the world HUD.
- **The inn and dungeon fps in dc2 need a `-m` rerun.**
- **The quiet-PC ship gate is not run.**

Second and third passes (kept for the record):
- **Warm Continue ≤ 12 s: not met (21.3 s).** The obvious next steps, in size order:
  - build the inn after the valley is shown, in slices behind play (6.3 s off the load); the people (1.5 s) and the
    dungeon tile wait (1.8 s) are the big parts;
  - an in-process cache of the overworld across a return to the title, keyed by seed and biome (about 9 s), minding
    CraftCellPatch's burnt granary, which mutates the town cell;
  - hud_and_pause 1.25 s and economy_binding 1.07 s.
- **1% lows toward 60 fps: not met.** Square 48–63 on a quieter PC (exp2c), 23–26 at 47% CPU. After loads (10 s
  walks): valley 28–38, inn 18–40. Most of the gap on this PC is other lanes' CPU load. The rest is about 2 ms of
  residents, 365–384 draw calls in the square, and rig-build spikes.
- **`route_perf long=300` was not re-run after the changes.** The render lock had 10 to 15 windowed jobs waiting for
  most of the evening (`exp1` waited 70 minutes for it). The after-change valley numbers are the `exp1` square rows.
- **New Journey is 37–43 s** behind a moving card, with the craft cache cold. It is longer than before.
- **The first door-in's own sweep still takes 0.7 s** behind its card, for 1 compile.
- **No PNG of the barrow mesh** (above).

## A rare exit 139 in the middle of a run: the engine's operator race (December 22)

Godot at our commit (a661dfdbc) keeps a cache in the bytecode of every script operator whose types the compiler does not know. Two threads that
run such an operator for the first time together can jump to address 0 (exit 139) or read a wrong value. `tools/engine/UPSTREAM.md` has the cause,
once the engine branch is merged; `tools/perf/operator_race` shows it in seconds.

- **What we do about it.** Code that worker threads run gives its values types, and `tools/op_lint/op_lint.py` fails when an open operator comes in.
  A release can be built with a patched engine template. **The editor binary, which our tests run on, is not patched.**
- **So a rare 139 in the middle of a test may be this,** in code the check cannot see: a method called by name on a value of no known type, a test's
  own lambda, a branch that is not typed yet. Run it again under `tools/perf/crash_catch.py` before you look elsewhere: this race jumps to address 0
  from `GDScriptFunction::call`. A 139 after the last line, at exit, is something else.
- **Whole-number `/` and `%`** stay open however they are typed, but only in a release engine: a debug build never fills their cache.
  `op_lint.py --cold` lists the places that start tasks which meet them. The group tasks for terrain, cover, water, plants, music and the page fields
  have none left. Two group tasks keep theirs, `VoxelCraftJob._grow` (every builder of houses, some 800) and the old hamlet's `HamletStamper.stamp`
  (some 200): the patched template covers those.

## First pass (kept for the record)

Lane started from integration `f82d09c`, merged `900cf90` and `190c29a`, answering the playtest note: "it lagged really
long on world load/entering tavern, which caused more ui issues and was a little crowded (waypost in the middle too?)".

1. **The valley is parked, not rebuilt, behind the Flagon's door** (`scenes/world_parking.gd`,
   `RealmLauncher.park_valley_at_door`): process DISABLED, hidden, WorldEnvironment detached, cameras and listeners
   un-current, navigation disabled, nodes out of their groups. No travel snapshot is written on the way in (3.1 s).
2. **The inn is kept warm**: parked after the first visit, `InnEvening.reenter_interior` on later entries;
   `prewarm_inn` builds it behind the New Journey / Continue card.
3. **Freeing a valley no longer costs 2.5 s**: FloraCollision shapes are freed from the last index down.
4. **A loading card** before every player-facing swap: menu_gilt palette, IM Fell English SC title between gilt rules,
   place line, italic line or tip, gilt progress rule. It swallows input while up and flushes it when it lowers.
5. **Declutter**: the Realm Travel waypost moved to the highroad's north verge at the square's east edge (23.5, -7.75);
   no waypost inside the Flagon; `handcart_n`, `crates_square`, `crates_stall_e` and `bunting_64` left the square.

First-pass frames are the PNGs in this folder (`after_card_*`, `after_door_*_first_frame`, `before_town_map_waypost_
centre`, `after_waypost_by_the_road`, `after_square_from_*`).
