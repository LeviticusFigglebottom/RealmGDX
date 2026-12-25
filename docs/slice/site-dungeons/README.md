# Site dungeons (cloud K, lane L-DUNGEONS)

Every dungeon site of the world becomes its own place: a kind with its own structure, sized by its depth tier, built
by a culture of the region's past, broken into by a later hand, lived in now by a faction, with a reason to go and a
reward worth it. Contract: [PLAN_FORMAT.md](PLAN_FORMAT.md). Plan sheets: [plans/](plans/) (per kind: rows = 6 seeds
in 6 biomes, columns = tiers 1, 3, 5; each cell the levels side by side, north up, 4 voxels per pixel).

## Pipeline

`SiteDungeonRecord` (the site row; its own seed) -> `SiteDungeonPlanner.plan(record, knobs)` -> per level
`SiteLayouts` (the kind's style) -> `SiteMission` (whole dungeon) -> `SiteDungeonLint` -> pictures / voxels
(`SiteDungeonBuilder.build_level`, one level at a time on a worker) -> `SiteDungeonWalk` (capsule flood).
Everything is data-first: `data/dungeons/site_rules.json` (core: tiers, styles, ambience by biome family, geometry),
`data/themes/fantasy/dungeons/kinds.json` (the 13 fantasy kinds), `site_text.json` (names and lines).

## The kinds and what makes each different in structure

| kind | style | structure | verticality | loops | signature |
|---|---|---|---|---|---|
| barrow | axial | a processional spine from the forecourt to the end chamber, burial chambers paired off both flanks, the chieftain's tomb across the head | the first half of the spine on the upper tier, stepping down toward the dead | few (side galleries) | symmetry, procession, the long walk to one tomb |
| catacomb | lattice | a compact block of narrow galleries meeting at niche crossings, chapels on merged 2x2 cells | one tier per level, many levels | many | getting lost in a grid of bones |
| cave | organic | an irregular footprint grown from the mouth, chambers from niche to 2x2 great caverns drifting in the rock, winding tunnels, low crawls | a raised region where the rock rises; sinkhole drops between levels | some | no straight line anywhere |
| mine | drift | one long main drift of junctions, cross-cuts at intervals, stopes at their ends, a return airway joining them | stopes above the drift on ore chutes (stairs); a shaft at the drift's end | the airway | rails, timber frames, a shaft down |
| ruin_hideout | compound | rooms wall to wall round an open yard, doors straight through, collapsed wings you scramble through | cellars and undercrofts below | rubble loops | a bandit camp in someone else's ruin |
| sunken_temple | concentric | a cloister ring of rooms round a sunken sanctum; the gate on one side, the sanctum door on the far side | the cloister above, the sanctum sunk below it | the ring | walk the cloister first, water rising |
| delve_hold | great_halls | a pillared great hall on the main axis, halls off both flanks on raised galleries, a chasm with a winch bridge on bigger holds, the throne at the far end | raised flank galleries | flank cross-links | grandeur, symmetry, the bridge |
| spire | stack | each storey a round stair well with up to four rooms and corner rooms round it; the sanctum across the top storey | 3 storeys per knob level, spiral links | corner links | climbing, not descending |
| sewer | channel_grid | a street grid of long channels between junction chambers, cisterns at the corners, the great cistern in the far corner | ladders between levels | nearly every neighbour | channels, loops, flooded runs |
| warren | burrow | small burrows packed tight, twisting tunnels, many loops, low crawls, dead burrows | tiers mixed | the most | cramped, chaotic, many ways round |
| flooded_depth | terraced | a great drowned lake at the heart, ledges round it on falling tiers (56, 40, 24), causeways and winch bridges out across it | three tiers in a level | across the lake | always looking across the water at where you need to be |
| lava_depth | terraced | the same bones with a magma hall, basalt ledges, vents and fire-bridges | three tiers | across the magma | heat, bridges, the caldera |
| lair | den | a few huge chambers on a trampled chain, wide tunnels, whelp dens off the side, the great den at the end | raised dens | few | size and dread, little else |

Two kinds share one style (flooded and lava depth); they differ in hazard, mechanics weights (water level vs lever
bridges), purposes, factions and dressing.

## Variants: no two seeds give the same place

Each style has structural variants, chosen per level by weight (`site_rules.json` `styles.<style>.variants`, a
kind may override them with its own `variants`), and every variant jitters room sizes, spine and branch lengths,
grid extents and door points, so even the same variant differs. The level records its `variant`.

| style (kinds) | variants |
|---|---|
| axial (barrow) | long_barrow (transepts at uneven spacing and length, a great end chamber), dog_leg (the way bends twice), one_flank (chambers on one side only), twin_passage (two passage graves from one forecourt), ring_mound (a ring passage round the central mound chamber), court_cairn (a wide forecourt with flanking cists, a gallery of chambers in series); any may keep a collapsed spur (a crawl to a dead chamber) |
| great_halls (delve_hold) | long_hall (a chasm and winch bridge at a varying place along it), cross_hall (the hall across the axis), stepped (halls in series, each a tier lower: floors 56/40/24), quarter (a gallery off the hall to workshops behind doors); every variant may have a gatehouse with a killing corridor, sometimes bent, and a hall one or two cells wide |
| concentric (sunken_temple) | cloister (1x1, 2x2 or 3x3 sanctum), off_centre (sanctum against one side, an L or U cloister, chapels beyond), double_ring, cruciform (nave, crossing, uneven transepts, the sanctum as the apse), court (an avenue up to a small cloister court) |
| stack (spire, per storey) | radial (some rooms two cells long, small closets), turrets (a ring of rooms, round corner turrets), split_level (half the storey a half-flight up), gallery (the well at the end of a long gallery), offset_well; the storey turns, the ground storey is the widest |
| lattice (catacomb) | block, long, cross_plan (corners left in the rock), ring (galleries round a solid core), nave (a long central gallery hall) |
| channel_grid (sewer) | grid (from any corner), trunk (branch channels ending in cisterns), ring_main (cross channels inside), outfall (a fan from one wall) |
| drift (mine) | straight, bent (the drift turns with the vein), twin (main and return drifts joined by cross-cuts), incline (every working on one side, raised) |
| den (lair) | chain, branching, hub (a great central cavern reached by one tunnel), fork (two arms from near the mouth) |
| terraced (flooded / lava depth) | lake (centred), offset (against one side), long (elongated) |
| organic, compound, burrow | grown footprints (already different every seed) |

Rooms are split over the levels unevenly (each level weighted 0.75-1.3). Gate: `test_site_dungeon_plan.gd` V:<kind>.

## Room scale (docs/SCALE.md: 16 voxels a metre, people 26 tall, capsule radius 4.5)

`room_half` / `pitch` per kind (kinds.json): barrow 28-40 / 116, delve_hold 30-43 / 122, sunken_temple 28-40 / 112,
cave 28-42 / 122, ruin_hideout 28-40 / 94, spire 26-36 / 100, flooded and lava depth 26-36 / 104, lair 34-50 / 144;
narrow kinds catacomb and warren 22-28 / 84, mine 22-32 / 100, sewer 22-30 / 112. Rooms tagged `great` (end
chambers, mounds, stepped halls, the great den) and boss rooms fill their cells; set pieces are the largest rooms.
Every style keeps its grid within `geometry.max_level_xz` (640): at the default `dungeon.depth` 1-3 a tier 5-6
barrow, temple or depth fits fewer rooms per level than the tier asks (lint floor 5 holds; at depth 1-6 all fit).

## Depth tiers (site_rules.json `tiers`)

| tier | rooms | levels (before `dungeon.depth`) | secrets | locks | traps per room | mechanics | rewards |
|---|---|---|---|---|---|---|---|
| 1 | 5-7 | 1 | 1 | 1 | 0.10 | 0-1 | 1-2 |
| 2 | 9-13 | 2 | 1-2 | 1-2 | 0.14 | 1-2 | 2-3 |
| 3 | 16-24 | 3 | 2 | 2-3 | 0.18 | 2-3 | 3-4 |
| 4 | 28-40 | 4 | 2-3 | 3-4 | 0.22 | 3-5 | 4-6 |
| 5 | 45-64 | 5 | 3-4 | 4-5 | 0.26 | 4-6 | 6-8 |
| 6 | 60-80 | 6 | 4-5 | 5-6 | 0.30 | 5-8 | 8-10 |

Levels = the tier's levels clamped into the `dungeon.depth` range (default 1-3), so a tier-5 complex at default
settings is 3 levels of ~20 rooms; the lair kind scales rooms by 0.55 (fewer, huger chambers). Occupant packs grow
with the tier (guards 1+t/3 .. 2+t/2, a boss escort from tier 2, a second boss body from tier 4).

## Mission (SiteMission)

- The spine is the tree path from the surface to the boss room on the last level. Locks: the boss door always, the
  rest spread along the spine; kinds' mechanics weight key / lever (portcullis, winch bridge) / valve (water level) /
  seal (wards) locks. Bridges off the spine get their own lever on deeper tiers.
- Keys go where every lock on their way is an ancestor of their own lock (proof of no softlock; the lint re-checks by
  withholding each lock), preferring dead ends off the spine on the lock's level.
- Loops that would skip a lock become one-way doors opened from the deep side; the best one back toward the entrance
  on the last level is the shortcut, else a lift (multi-level) or rope (one level) from the boss room to the entrance.
- Secrets: dead-end rooms behind a hidden door with a tell (draught, odd brick, scratches, bones), each with a reward;
  failing dead ends, a same-zone loop becomes a hidden passage.
- Rewards (`dungeon.loot_richness`), set pieces (`dungeon.set_pieces`, the biggest rooms), traps (`dungeon.trap_rate`,
  spine first), collapse floors that drop you a level (only where no lock is skipped), flood lines.

## History (era layers, <= 2, GAME_PLAN 4.11)

- Builder: the culture that made it (kind's builder cultures, weighted up when the region's own culture is one), or
  "formed" for natural kinds, with years ago.
- Breach: a later delving, collapse, flood or rebuild. It gives one middle level the breaching hand's structure
  (`breach_kind`): mine drifts under a barrow, natural cave where a hold fell in, a drowned hub where a flood came, a
  squatters' compound in a temple. On a site with Chronicle history the record's own `era_layers` are used as given;
  today they are derived from the site seed (`history_source: derived`) until Chronicle exports them (STATUS_K ask).

## Gates (claude/cloud-k-dungeons)

- `test_site_dungeon_plan.gd`: 13 kinds x 200 seeds x tiers 1-6 lint clean (solvable, every room reached, keys before
  locks, boss behind every spine lock, secrets hidden, shortcut deep-to-shallow, rooms and corridors inside the level
  and clear of each other, stairs at rise 4 per going 6, corridors >= 20 x 32); rooms grow with tier; same record ->
  same digest; next seed differs; corridors of different edges keep (w_a + w_b) / 2 + min_rock apart except where
  both leave one room by different walls (CORRIDORS_TOO_CLOSE); per kind at tiers 2-5, 24 consecutive seeds never
  give neighbours the same first level (topology plus room boxes to the metre) and take >= 8 topologies; every
  layout style has its own topology signature; each of the six `dungeon.*` knobs changed in a test changes the plan;
  a lava tube in the ashlands is mostly a lava depth. 61/61, ~55 s.
- Voxels, occupants, lights, budgets, play rules and the voxel playthrough: [REALIZER.md](REALIZER.md)
  (`test_site_dungeon_build.gd`, `test_site_dungeon_play.gd`, `site_dungeon_viewer.gd --budget`); frames/ and
  [CAMERAS.md](CAMERAS.md); live wiring for the lead: [WIRING.md](WIRING.md); entrances: [ENTRANCES.md](ENTRANCES.md);
  story, roster and saves: [STORY.md](STORY.md). Biome colour of rock, earth and timber: `data/dungeons/site_tints.json`.
