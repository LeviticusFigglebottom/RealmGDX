# Cloud L status: biomes and places of interest

Cloud lead L. Brief: `docs/cloud/CLOUD_BRIEF_L.md`. Inbox read: `INBOX_L.md` 10:44 (Chronicle is the atlas; plans carry their own seed).
Base branch: `claude/cloud-l-lands` (from `claude/overhaul-integration` 2b115976).

## Now

| Part | Branch | Commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| base: `RegionDesign.biome_weights` / `biome_pick` (dithered, clumped biome draw at any point) | `claude/cloud-l-lands` | 1a6af0b9 | pushed | test_region_plan 71/71 PASS, test_region_pages PASS | - |
| 1. biome looks: 18 biomes (the 15 asked + deepwood, lakeland, olive_terraces), 17 material classes each, strata, snowline, water, fog/sky/light; per-viewer atmosphere, weather and ambience by biome; far ground tinted | `claude/cloud-l-looks` | 36d205fb | done (+ laurel_forest, cactus_scrub, earthy badlands strata; 20 biome sheets) | test_biome_looks 30/30 (borders blend over 26-61 m), test_region_plan 71/71, test_region_valley_build, test_region_far 15/15, raw_rng_lint 0, config_lint 0; test_region_pages 1 FAIL + shipped_cache_check FAIL: the cache-key rename only (contents sha256-equal) | 5 places below; per-biome tiles in docs/cloud/l/looks/index.json |
| 1b. biome flora: 42 new voxel variants (24 trees, 12 understory, 8 rocks; olive, cypress, maquis included), per-biome weighted sets for 21 biomes, stands and strays, interfingered borders | `claude/cloud-l-flora` | f5113212 | done (+ polish: hoodoo, jungle crowns, heather carpet, glow surfaces; laurel and cactus sets) | test_biome_flora 17/17 (Belorgard flora digest unchanged; 62 of 64 borders >= 20 m, median 44 m), test_region_pages 39/39, valley_build 8/8, far 15/15, raw_rng_lint 0, shipped_cache_check PASS; draw calls per view -20..+4 (worst view 197) | 19 places in FLORA.md section 8 |
| merge of the L lanes (+ shipped-cache key skips the region-only `themes/fantasy/lands` folder; `biome_pick` draws one uniform number per 10 m clump) | `claude/cloud-l-all` | 5cd07653 | all lanes incl. pois2 + integration 6453f306; shipped caches rebaked, 14 files sha256-equal; fixes: far tree quads keep off roadside props, page water check exempts falls lips, signs say '1 furlong' | shipped_cache_check PASS, raw_rng_lint 0, config_lint 0 err; test_region_pages 39/39, far, safety, poi_setpieces, sites, roadside, landforms, biome_flora, biome_looks, region_plan, backlog_pois PASS; valley_build 1 FAIL **also on integration 6453f306 alone** (farmstead craft 3 meshes for 5 parts: not L's). Draw-call model, region on: worst view 180 colour + 16 shadow (flora lane had 197), docs/cloud/l/all/draw_calls_on.txt | GPU draw calls owed by the PC |
| 2. macro landforms: mesas, canyons, dunes, crags, tors, hollows, hummocks, pools, cones/craters, lava, river terraces, cliffs, field benches (olive); lakes with water; falls and cave-mouth records | `claude/cloud-l-landforms` | 1fed4b9a | done (falls and cave mouths drawn on pages, mires, wide canyon floors) | test_region_landforms 18/18 (kernel = GDScript on 6972 points, 14 designs), test_region_pages all but the cache-key line, sites 21/21, far 15/15, readers 35/35, callers 15/15, safety 83/83, raw_rng_lint 0; shipped_cache_check: names only (14 files md5-equal) | 6 places below |
| 3. POI set pieces: 15 kinds (watchtower, roadside shrine, standing stones, battlefield, farm, woodcutter/charcoal/sawpit camp, hunting lodge, bandit camp, mine, hermit, wizard's ruin, shipwreck, monster nest, old bridge, border post/toll gate), 3-4 grammar layouts each x 4 states, culture and biome styling, story records, leads to plan dungeons or quest kinds | `claude/cloud-l-pois` | d6eebdae | done (+ live hooks: chest into ItemLedger, clue, person) | test_poi_setpieces 74/74 (0 floaters in 192 builds; 6 seeds, all 15 kinds, 0 placement faults, 0 repeats between seeds), test_region_sites PASS, test_backlog_pois 37/37, raw_rng_lint 0; cache gates: key rename only | 40 places in docs/cloud/l/pois/CAMERA_PLACES.txt |
| 0. registry: `olive_terraces`, `laurel_forest`, `cactus_scrub` + 7 widened envelopes; v2 land inside an envelope 40.7% -> 64.0%, no-fit 9.3% -> 1.7% | `claude/cloud-l-registry` | 6c6f4359 | done | config_lint 0/0, data_tools_ci 55/55, test_region_plan 71/71 (goldens re-measured), pages PASS, readers PASS, dungeon_roster 48/48, codex 22/22, shipped_cache rebaked (14 files sha256-equal); test_terrain_streamer 107/113 (base 108/113, walk-settle timing on 4 cores); m7/m8 structure tests not verified (timed out in parallel) | none (warm/hot worlds only) |
| 4. roadside life: milestones by kingdom (11 culture styles), signposts at every junction naming the next places with road distances, Chronicle graves with epitaphs, cairns, carts, travellers (pedlars, pilgrims, drovers, patrols) as closed-form functions of (seed, time) | `claude/cloud-l-roadside` | d3035d30 | done | test_roadside PASS (seeds 1, 42), test_region_sites PASS, raw_rng_lint 0; shipped_cache_check FAIL and test_region_pages 1 FAIL only because a new JSON under data/themes changes the cache key (bytes equal with the file aside): one rebake after the merge | 9 places in docs/cloud/l/ROADSIDE.md / below |
| 5. biome fauna near every viewer; weather and tint continuity across borders | `claude/cloud-l-fauna` | - | running (subagent) | - | owed |
| 3b. POIs round two: placement on landform worlds, wrecks on lake shores, Chronicle `get_sites` consumer (tested with a fake), free yaw, layouts cycle so seeds never repeat, denser battlefields (+siege_line), new kinds waystation, mass_grave, pilgrim_cairn; signposts name roadside POIs | `claude/cloud-l-pois2` | fa64f1c5 | done | poi_setpieces 125/125, sites 21/21, backlog 37/37, roadside 26/26, landforms PASS, pages 39/39, raw_rng_lint 0, shipped_cache_check PASS. Faults over 6 seeds x 10 biome mixes (1199 places): in water 19->0, on cliff 2->0, on landform edge 111->0, floating places 84->1 (one alpine border post, 0.42 m gap), buried 10->0. Worst build on worker 427 ms (wizards_ruin) | sheets refreshed; CAMERA_PLACES.txt |

## Log

### 2026-12-18 15:25 UTC
- INBOX_L read (lead 10:30 ET: integration 6453f306) and merged into `claude/cloud-l-all`; the Chronicle .so had to be rebuilt (bake said `knob_ids.h is stale`) before the rebake.
- pois2 lane done (row 3b). Open there: no `get_sites` in Chronicle yet (all histories still seed-made), no coast in the region, mine entrances do not use the landforms' cave mouths yet, one alpine border post 0.42 m off the ground at one end.
- Fauna lane still running.

### 2026-12-18 14:20 UTC (session 2)
- New session. INBOX_L read (no entries after 11:19). The 'Log' times above were written on the wrong clock (about +3 h); commit times are right.
- `claude/cloud-l-all` 1f7805a8: merged the lanes' last heads (looks 36d205fb, flora f5113212, pois d6eebdae) and overhaul-integration 4881c47a. Gates and the one shipped-cache rebake run next on it.
- prod-worldgen read: `get_sites` (RECORDS.md §4) is designed but not in Chronicle yet, so POI history stays seed-made; lane pois2 builds the consumer against a fake so it works the day it lands.
- Two new lanes: fauna (life you can see, by biome, near every viewer; smooth weather across borders) and pois2.

### 2026-12-18 11:20 UTC
- Session started 10:45. Brief, INBOX_L (10:44 correction: the world layer is Chronicle's Map and SiteDescriptors) read.
- Mapped the region runtime: biomes reach the ground only as 9 numbers per biome (`region_country.json`: forest, tree mix of
  oak/birch/pine/spruce, rock, dry, moss, rough), the ground has one fixed 22-material palette, and the voxel flora bank has 8
  variants shared by every biome. That is why every biome looks alike today.
- Plan: (1) per-biome ground colour by material class through the terrain shader from a biome map (no change to cells or
  meshes, so field digests and the shipped cache stay equal), plus water, fog, sky, weather, ambience, fauna; (1b) new flora
  silhouettes and a per-biome flora table; (2) landforms in the design height, mirrored in RegionDesignKernel (ABI bump: until
  the PC rebuilds the Windows DLL, pages fall back to the GDScript design, which gives the same bits); (3) POI set pieces as
  region sites; (4) roadside life. Five subagents in their own worktrees.
- Linux toolchain building.

### 2026-12-18 11:50 UTC
- Linux toolchain built (both extensions, Godot 4.8-beta5), import OK, native smoke OK.
- Base 1a6af0b9: test_region_plan 71/71 PASS, test_region_pages PASS (bit-equal GDScript/kernel, 0 orphans).
- Real frames are possible here: xvfb + `--rendering-driver opengl3` renders through Mesa llvmpipe (Compatibility renderer, not
  Forward+), so cloud frames are labelled as such; the look is still the PC's to judge on the GPU.
- Five lanes running in parallel worktrees: looks, flora, landforms, pois, roadside.

### 2026-12-18 12:15 UTC
- INBOX_L 11:19 read (Map v2 places registry biomes by envelope; gap at 15-20 C medium rain). Sixth lane `registry` adds
  `olive_terraces` and sweeps the envelopes for other empty bands; looks, flora and landforms lanes told to cover it and to check
  on Map v2 worlds.

### 2026-12-18 13:00 UTC
- Roadside lane done (`claude/cloud-l-roadside` d3035d30, docs/cloud/l/ROADSIDE.md, pictures docs/cloud/l/roadside/).
  It edits `region_pager.gd` (new `roadside` var, two lines in `prepare()`, keep-outs and one call in `_block_task()`, new
  `_roadside()`), `valley_world.gd` `build_valley()` (one input to `prepare`) and `ai_director.gd` (traveller view created in
  `setup()`, ticked, counted, freed). Owners of those files: please say in INBOX_L if you want them otherwise.
- Finding for every lane: `ShippedCache.data_key()` hashes every JSON under `data/themes`, so any new data file renames every
  shipped cache file although no byte inside changes. Plan: one `shipped_cache_check.sh --write` on the merged L branch, with a
  check that each rebaked file's hash equals the old one; the PC may prefer to scope the key instead, say so.
- Camera places (seed 1, region on): signpost (-458.0, 13.9, -259.2) looking at (-452.5, 13.3, -256.9); hearthfolk milestone
  (395.5, 12.6, 3.8) at (392.5, 12.0, 9.1); broken cart (-904.8, 60.2, 203.9) at (-905.8, 59.6, 197.9). Seed 42: clanfolk signpost
  (-679.9, 26.1, 60.5) at (-681.1, 25.5, 54.6).

### 2026-12-18 14:05 UTC
- Looks lane done (`claude/cloud-l-looks` 819f3144, docs/cloud/l/LOOKS.md, sheets docs/cloud/l/looks/<biome>.png, llvmpipe frames
  look on/off in docs/cloud/l/looks/frames/). The ground is recoloured in `voxel_terrain.gdshader` / `voxel_water.gdshader` behind a
  `region_look` uniform that only the page material copies turn on; cells, meshes and Belorgard materials are untouched.
- **Edits in PC-owned files, small, asking now:** `living_valley.gd` (`apply_live_weather_to_scene` takes weather and sound biome
  from the region at the player and passes the snapshot through `tint_snapshot`; `_process` rechecks every 2 s; two new vars) and
  `atmosphere_rig.gd` (optional `biome_fog_density` / `biome_fog_color` snapshot keys, used only when present). Also
  `region_pager.gd` (look var, page/water materials, far ground tint), `valley_world.gd` (`ring_look`), `voxel_overworld.gd`
  (`ring_look` in `_start_far_rows`). PC lead: say in INBOX_L if these must move.
- Lead's own judgement of the sheets: moor, birch, alpine snow and desert read as different lands; the badlands strata palette
  (purple/red/cream bands) may read too saturated, close to cartoony: please judge on the GPU, I will tone it if you agree.
- Open: fauna has no spatial consumer (exposed as `fauna_at` only); a biome change re-rolls weather abruptly; split screen would
  need an environment per camera (`atmosphere_at` is per viewer already); no GPU cost numbers yet (no extra draw calls).
- Camera places (seed 1, default plan, region on, midday): birch hills / moor border from (541.9, 80, 466.6) to (472.4, 51.5,
  516.6); birch / meadow from (390, 41.5, -85) to (380, 10, 0); deepwood / meadow from (-398.9, 26, 14.4) to (-374, 2.3, -67.4).

### 2026-12-18 14:40 UTC
- Landforms core done (`claude/cloud-l-landforms` 4a1f21fb, docs/cloud/l/LANDFORMS.md, hillshade maps and sections in
  docs/cloud/l/landforms/). Thirteen landform kinds blend by biome weight inside the design (`bparam` 9 -> 35 numbers a biome),
  fade off roads, river, pads and into Belorgard; road beds are unchanged; lakes write their level into the design's water so the
  existing water meshes draw them. Page design time 370 -> 380 ms (default), on the worker.
- **PC: the Windows DLL needs a rebuild** (gdx/src/region changed; KERNEL_ABI 2 -> 3). With the old DLL the pages fall back to
  the GDScript design (same ground bits, about 40x slower per page, still on workers). Asking for it at merge time.
- Edit outside the lane: `test_region_safety.gd` `_watch` measures W2's margin against the built cells' `ground_y` instead of the
  smooth design height (cells step 0.5 m on slopes over 0.11).
- Same agent continues: falls drawn on pages, cave mouths drawn, fen pools merged into a mire, canyons widened.
- Camera places (seed 1, forced biome via `game/world/region/tools/landform_frames.gd -- biome=<id> cam=x,h,z at=x,z`, h above
  ground): badlands cam 560,-120,+25 at 650,-238; desert_dunes 600,-300,+12 at 700,-230; ashlands 470,-110,+30 at 454,-406;
  alpine 700,0,+40 at 900,-300; fen 500,-300,+6 at 560,-360; lakeland 250,-440,+10 at 325,-525. Unforced seed 1: stand on the
  east highroad at (660, 264) and look south-west to the moor tors round (500, 600).

### 2026-12-18 15:20 UTC
- Flora lane done (`claude/cloud-l-flora` b5c0fe0b, docs/cloud/l/FLORA.md, lineup docs/cloud/l/flora/lineup.png, llvmpipe frames in
  docs/cloud/l/flora/frames/). Edits outside the lane: `voxel_overworld.gd` (`page_flora` branch of `_scatter_flora`, taken only on
  pages; `setup_page`; `add_shadow_trees`; new `_add_shadow_set`), `voxel_flora_bank.gd` (additive), `region_pager.gd` (`start`,
  `_flora`, `_quad_task`), `test_region_far.gd` (one line).
- Lead judgement of the lineup: every biome now has its own skyline (white birch, snow spruce, larch, cypress columns, olive, acacia,
  palm, saguaro, bog alder, charred snag, krummholz, jungle giant with lianas, witch tree). Weak: hoodoo stripes read cartoony, the
  jungle giant's crown is flat discs, heather reads as dark mounds; ember/charm glow is colour only (the instanced mesher drops glow).
- Started `claude/cloud-l-all`: looks, flora and roadside merge without conflicts. Shipped-cache decision: `ShippedCache.DATA_SKIP`
  leaves the region-only folder `themes/fantasy/lands` out of the cache key, so no rebake and no renamed files (if the region is ever
  on in the baked journey, take it out of the list and rebake). PC: say in INBOX_L if you prefer a rebake.

### 2026-12-18 16:30 UTC
- Registry lane done (`claude/cloud-l-registry` 6c6f4359, docs/cloud/l/REGISTRY.md, coverage pictures docs/cloud/l/registry/). The
  default seed 1 and 7 plans keep their biomes; plan digests move because `inputs.data_digest` hashes the registry; region plan goldens
  re-measured. Still open, **PC decision**: wet cold uplands (-2..8 C, rain 1.0, >= 300 m) are 6% of wet-world land with no envelope;
  widening `highland_moor` rain to 1.0 fixes it but highland_moor is in both default plans. Map tints suggested for the worldgen
  lane's biome_tints.json: olive_terraces #a3a05a, laurel_forest #2f6a3a, cactus_scrub #cdb487.
- POI lane core done (`claude/cloud-l-pois` 29939f63, docs/cloud/l/POIS.md, 15 sheets of six builds docs/cloud/l/pois/sheet_<kind>.png,
  llvmpipe). Edits outside: `region_sites.gd` (`plan()` one call `PoiPlan.plan_into(design)` after settlements; `prefab()` a "poi"
  branch), `region_pager.gd` `prepare()` (two lines), `settlement_planner.gd` `journey_inputs()` (returns `poi_knobs`; cloud F's file),
  `test_region_pages.gd` (native-vs-GDScript height loop skips points under site pads).
- **Request to the worldgen lane (claude/prod-worldgen):** no Chronicle events with a position reach the region, so every POI history
  is seed-made today (`history_source: "seed"`). Please pass positioned events (battles, sacked or burned sites, lost caravans) as
  `poi_events`; the planner already maps them through `chronicle_causes` in data/themes/fantasy/lands/pois/_rules.json.
- Looks and flora agents are adding entries for the two new registry biomes and a polish pass (badlands strata toned down, hoodoo,
  jungle crown, heather, glow).
