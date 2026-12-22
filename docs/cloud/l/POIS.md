# Places of interest as set pieces (cloud L, lane pois)

Every place of interest in the region is a small story you find on the road: grown from a grammar, in the stuff of
the people who built it and the land it stands in, in one of four states, with something to find (loot, a person or a
clue) and somewhere it leads (a dungeon of the plan, or a quest). Region off: nothing here runs.

## Files

| Path | What |
|---|---|
| `data/themes/fantasy/lands/pois/_index.json` | the kinds (18: 15, and waystation, mass_grave, pilgrim_cairn in round two) |
| `data/themes/fantasy/lands/pois/<kind>.json` | one kind: placement, size, biome fit, state odds, hooks, leads, causes, layouts (slots) |
| `data/themes/fantasy/lands/pois/_rules.json` | counts, spacing, clearances, edges, free turns, eras, Chronicle maps (causes, states, registry POI -> kind, site role -> kind), hook tables, quests by hook |
| `data/themes/fantasy/lands/pois/_style.json` | material roles (culture/biome tokens), biome-family traits, colour table, palette budget |
| `game/world/pois/setpieces/poi_style.gd` | `PoiStyle`: a place's palette and roles from its culture and biome |
| `game/world/pois/setpieces/poi_canvas.gd` | `PoiCanvas`: the 1/8 m voxel canvas, primitives, state and biome passes, floater sweep, digests |
| `game/world/pois/setpieces/poi_symbols.gd` | `PoiSymbols`: the vocabulary (about 60 symbols) |
| `game/world/pois/setpieces/poi_setpiece_grammar.gd` | `PoiSetpieceGrammar`: spec -> canvas -> prefab (worker) |
| `game/world/pois/setpieces/poi_setpiece_plan.gd` | `PoiSetpiecePlan`: where they stand in the region, and their story records |
| `game/world/pois/tests/test_poi_setpieces.gd` | the gates |
| `game/world/pois/tests/poi_place_check.gd` | placement faults (water, road, cliff, edge, bounds) and the grown set piece against the page ground (floating, buried) |
| `game/world/pois/tools/poi_landform_probe.gd` | faults over seeds and forced biome mixes (`-- seeds=1,2 mixes=badlands,fen fit=1`) |
| `game/world/pois/tools/capture_poi_sheets.gd` | the picture sheets (real frames under xvfb; round two refreshed battlefield and added waystation, mass_grave, pilgrim_cairn) |
| `docs/cloud/l/pois/sheet_<kind>.png` | six builds of each kind |
| `docs/cloud/l/pois/CAMERA_PLACES.txt` | where to photograph them on the PC (seeds 1 and 2) |

## Kinds

| Kind | Place | Layouts | Registry POI |
|---|---|---|---|
| watchtower | rise, 10-110 m off a road | round_keep, square_yard, motte_timber, signal_spire | ruined_tower |
| roadside_shrine | roadside, 2-7 m from the edge | canopy, niche_wall, cairn_post, spring_basin | wayshrine |
| standing_stones | open, 18-260 m off a road | ring, avenue, dolmen_mound, henge | standing_stones |
| battlefield (dark) | open | grave_rows, mass_barrow, scattered_fallen, siege_line | battlefield |
| outlying_farm | roadside, 6-26 m | longhouse_yard, courtyard, croft_fields | - |
| woodcutter_camp | woods (woods >= 0.3) | logging, charcoal, sawpit | woodcutters_camp |
| hunting_lodge | woods | lodge_kennel, longlodge, high_seat | hunting_lodge |
| bandit_camp | woods, 28-170 m off a road | palisade_camp, ruin_squat, rock_hollow | bandit_camp |
| mine_entrance | rocky (rock weight or 3 m of relief round it) | adit_portal, headframe, cut_face | abandoned_mine |
| hermit_hut | remote, 70 m and more from a road | turf_hut, rock_shelter, stilt_hut | hermit_cottage |
| wizards_ruin | remote | spire, observatory, sunken_study | necromancer_tower |
| shipwreck | a lake's shore when the valley has a lake, else the river's banks (no coast in the region), bow to the water | heeled_hull, broken_back, beached_boat | shipwreck |
| monster_nest (dark) | remote, 90 m and more | twig_nest, burrow, spire_hive | monster_lair |
| old_bridge | across the river, any heading, 2.5 x 45 m and more from a road bridge | stone_arches, timber_trestle, clapper | toll_bridge |
| border_post | on a highroad, any heading, the road through its middle | toll_gate, gate_towers, blockhouse | toll_bridge |
| waystation | roadside, 5-16 m | inn_ruin, coaching_yard, posthouse | caravanserai (role waystation) |
| mass_grave (dark) | open, 30-240 m off a road | lime_pit, burial_trench, barrow_field | plague_pit (roles burial, mass_grave, plague_pit) |
| pilgrim_cairn | rise, 14-140 m off a road | great_cairn, waymark_stele, cairn_ring | - (role landmark) |

## Layouts: a grammar, not stamps

A layout is an ordered list of slots. A slot names a symbol and says where it goes and when it appears:

```json
{"sym": "tower", "at": [0, -0.15], "params": {"plan": "round", "r": [2.3, 3.1], "storeys": [3, 4],
  "crown": {"crenel": 3, "cone": 2, "platform": 1}}}
{"sym": "logpile", "scatter": "side", "n": [1, 2], "p": 0.6, "params": {"len": [1.5, 2.5], "rows": [2, 4]}}
{"sym": "obelisk", "ring": {"r": 0.72, "n": [3, 5]}, "params": {"h": [2.4, 3.4]}}
{"sym": "fire", "scatter": "front", "n": 1, "states": ["occupied"], "params": {}}
```

- Where: `at` [fx, fz] (fractions of the half extents, local axes, +Z the way in), `ring` {r, n}, or `scatter`
  (zone any | front | back | side | edge, `n` a count or a range); scattered symbols keep clear of what is drawn.
- When: `p` a chance, `states` the states it belongs to.
- Parameters: a number, `[lo, hi]` a range (whole numbers for counts), `{a: w, b: w}` a weighted choice.
- The whole layout may be mirrored (per seed); every draw is a hash of the place's seed.
- Expansion runs in phases: ground (mound, outcrop: later symbols stand on them), structures, the state's pass,
  props, then the biome's passes, the footing (whatever touches the ground goes on into it) and the floater sweep
  (only what is 6-joined to the ground stays: 0 floating voxels by construction, and the test counts again).

Symbols (in `poi_symbols.gd`, each `sym_<name>`): hut (walls of the culture's stuff, stone, timber or logs; round;
door, windows, roof of the culture's style and pitch, chimney, finials from the culture's motif: beast heads, spikes,
orbs), stilt_hut, tower (round / square / octagon, battered plinth, coursed in the culture's masonry, slits, crown:
crenels, cone, platform, beacon brazier, dome, hip, gable), stilt_tower, blockhouse, lean_to, tent (A-frame, round),
wall_ring, palisade, fence, fence_wing, wall_wing, palisade_wing, mound, rock, outcrop (terraced when worked), spoil,
menhir, ring_stones (lintels: a henge), stone_row, dolmen, altar, shrine (canopy, niche, cairn, stele), basin, well,
grave (mound, slab, post, cairn), grave_rows, ring_markers, weapons, stakes, banner (torn), bones, carcass, gibbet,
deadtree, fire, bedroll, bench, flowers, logpile, stumps, sawhorse, plankstack, sawpit, clamp (charcoal), crates,
barrels, cart, barricade, drying_rack, kennel, haystack, field, scarecrow, garden, adit, rails, headframe, ladder_up,
hull (keel, ribs, strakes, heel, split, mast), hull_shelter, net_rack, nest, eggs, burrow, spires, web, obelisk,
ritual_circle, crystals, rotunda, stair_down, bridge (arch, trestle, clapper), barrier (raised: never shuts the road),
signboard; round two: scorch (char and ash blots), weapon_field (swords standing, spears leaning or snapped, shields,
helms), carrion (dark birds on the tallest things near, each a `carrion` hook point for the creatures lane; the same at
every gore level), pit (spoil rim, lime, bones by gore), trench (a burial trench with end markers), great_cairn,
prayer_flags. Symbols speak shapes and roles; nouns are the data's.

## States

| State | What it does |
|---|---|
| intact | everything whole; doors shut; shrine candles and beacon lit; a crop in the field |
| ruined | the ruin cut: every structure loses its top along a jagged line, leaning one way (how far follows the era: first_years 0.85, old_kingdom 0.75, the_long_war 0.65, else 0.55), rubble heaps and fallen blocks at its foot; tents fallen, stones fallen or gone, spans of a bridge gone, the adit choked, the field burnt, the clamp a black ring; char when the cause burned; heavy moss; sand drifts in dry lands |
| occupied | someone lives there now: the layout's `occupied` slots (fire lit with a light and a flame, tents, bedrolls, crates, banner), doors shut with a door hook, lit windows |
| abandoned | doors ajar, roofs sagging through, the field gone to weed, cold ashes, fences broken, moss, drifts |

## Culture and biome

`PoiStyle.make(culture, biome)` resolves each role (`_style.json` `roles`) through tokens: `biome.<role>` (the
biome's palette roles: top, sub, cliff, path, accent), `biome.walls|frame|roof`, `culture.walls|frame|roof|door|banner`
(`data/cultures/<id>.json` architecture), `culture.stone` (its masonry style). Colours come from the biome's palette,
the shared palette, then the style table. The culture also gives the masonry's course height and block length, the
roof pitch, and the finial motif. The biome family gives traits: cold lands lay snow on every top, dry lands drift
sand (or ash, red sand) half way up their ruins, wet and green lands grow moss, volcanic and dark lands char. In the
stone lands (arid, hot, volcanic, highland, dark, arcane, coastal) a ruin is built of the land's own stone
(sandstone, basalt, granite, tombstone...); elsewhere of its people's masonry.

A place's culture is the nearest settlement's within 700 m (the region's settlement records), else a people whose
home biomes hold its biome (RealmRng).

## Story records

Every place's site carries `poi`:

```
{kind, layout, culture, biome, era, years_ago, cause, state, hook: loot|person|clue, hook_detail,
 leads_to: "dungeon:<plan site id>" | "quest:<quest kind>" | "none", history_source: chronicle|seed, registry_poi, dark,
 situations, plan_seed, hook_pos, hook_y, hook_facing; for a Chronicle site also chronicle_id, role, history}
```

- layout: a kind walks its layouts from a start and with a stride of its own (a hash of the kind's name, the stride
  sharing no factor with the layout count), one step a seed: two seeds in a row never show a kind's first place in the
  same layout; its later places in a valley step on. A Chronicle site takes its role's layout (`role_layouts`: a
  plague pit is a lime pit, a burial a barrow field), else one from its plan seed.

- era: from `_rules.json` `eras`, limited by the state (`state_eras`: a ruin is old, an abandoned place recent).
- cause: by state, from the kind's `causes` (siege, fire, frontier_moved, plague, brood_season, flood_took_the_span ...).
- hook: the kind's weights, raised by state (`hooks_by_state`: an occupied place has a person); detail from
  the kind's `hook_details` (a hermit at a hermit's hut, an outlaw at a bandit camp), else `_rules.json` `hooks`. The grammar also leaves hook points in the prefab
  (`hooks`: door, campfire, loot, offering, entrance, hold, nest, toll, notice, circle, study...).
- situations: the registry POI's (`data/biomes/_pois.json`: a bandit camp's threat and caravan_missing, a hermit's
  missing_person and lost_item ...), or the kind's own `situations`.
- leads_to: a `dungeon` lead takes the nearest of the plan's dungeon sites within 320 m (cloud K's roster reads
  them); a `quest` lead the M4 quest kind whose `situation_kind` is one of the place's situations
  (`data/quests/quest_kinds_m4.json`: clear_threat, find_missing, recover_caravan, end_feud, settle_debt,
  relieve_shortage), else the hook's (`quests_by_hook`).

**History and the Chronicle (GAME_PLAN 3.3-3.4: the Chronicle owns history; planners take frozen records and their
own seed).** Two ways in:

- **Chronicle sites** (`Chronicle.get_sites`, docs/prod/worldgen/RECORDS.md section 4; designed, not in the
  Chronicle yet, so guarded with `has_method`): `PoiSetpiecePlan.sites_from(chronicle, plan)` (called by
  `SettlementPlanner.journey_inputs`, handed through `RegionPager.prepare` as design meta `poi_sites`) keeps the rows
  of this region's cut and turns each into a row the planner reads. Positions are voxels (1/16 m, origin the world's
  north-west corner); the focus settlement stands at the region's centre; a row whose `near` settlement is one of the
  region's hamlets keeps its offset from that hamlet (the cut moves hamlets: they are placed by bearing, not
  distance), else its offset from the focus, and rows outside the region's half are left out. Its kind: the registry
  POI's (`chronicle_pois`: ruined_tower and hillfort -> watchtower, wayshrine -> roadside_shrine, abandoned_mine ->
  mine_entrance, caravanserai -> waystation, plague_pit, bone_pit, barrow -> mass_grave, kurgan and tor ->
  pilgrim_cairn, toll_bridge and troll_bridge -> old_bridge, ... 33 ids), else the site role's (`chronicle_roles`:
  ruin, shrine, battlefield, burial, mass_grave, plague_pit, landmark, waystation, lair, resource); `dungeon` rows
  are cloud K's and are left out. The planner places these first (before any seed-made place), each at the first
  of its kind's candidates within `chronicle_snap_m` (160 m) of the recorded spot that passes every rule but the
  biome draw and the same-kind spacing; then `history_source: "chronicle"`, the row's `plan_seed` grows the set
  piece, the first history event whose token `chronicle_causes` maps to the kind gives the cause, `chronicle_states`
  the state (a sack or a battle ruins, a plague or a famine empties), the event's `years_ago` (or the Chronicle's
  date minus its `year`) the years and the era; an occupant makes it occupied. Seed-made places fill only what is
  left of the valley's count.
- **Chronicle events with a place** (`design.get_meta("poi_events")`, `kind_token`): a seed-made ruin or abandoned
  place whose kind an event names takes that cause (`history_source: "chronicle"`). Nothing sends them yet.

Without either every record says `history_source: "seed"`: its era and cause come from the plan's frozen seed.

## Placement

`PoiSetpiecePlan.plan_into(design)` (the one call in `RegionSites.plan`, after the settlements, before the pad index):

- count: `per_km2` (5) x open region km2 x `world.poi_density`, capped at 24 (20 in a medium valley);
- kinds from a deck: every kind (weight x biome fit, dark kinds x `content.dark_places`) once before any twice; a
  valley never holds the same kind, layout and state twice;
- candidates by `place`: road probes every 18 m on both sides (roadside), highroad points on a straight enough
  stretch (on_road: the road along the place's Z; `straight_deg` 14 over four points), river points at most 9 m half
  width (river_span: the span along local X, square across the water), river banks 1-5 m back from the design's own
  water's edge with the bow to the water and every lake's shore walked every 9 m (shore: lakes first, the river as
  the fallback), a jittered 36 m grid kept to the kind's road distance (a chamfer distance field of every road) for
  the rest;
- free turns (`free_yaw_places`: roadside, on_road, river_span, shore): the place takes the heading of its road, its
  river or its shore at that point (a `yaw`, radians about +Y; `rot` keeps the nearest quarter turn for whoever reads
  quarter turns); its footprint, keep rectangle (the turned footprint's box) and pads follow; a turned rectangle is
  padded with a chain of discs along its long axis (pads are rectangles on the world's axes or discs). An old bridge
  must have water a span's half width up and down stream too; a road post must have the carriageway at both ends;
- every spot must: keep 70 m from other places (380 m from its own kind), hamlet radius + 50 m, every other site's
  keep rectangle + 24 m, 45 m from bridges (112 m for an old bridge), 26 m from dungeon sites; have no footprint point
  within 3 m of a road (a road post: the road runs through it), none in any water: the design node's own (`wet`: the
  river, a lake, a fen's pools, a mire; under the shore's edge or at or under the water's level); its ground within
  the kind's relief (1.5-5 m: no cliffs, mesa edges or canyon walls under it); **no drop beside it**: no ground more
  than `edge_drop_m` (4 m) plus half the kind's relief above or below the place on a ring `edge_ring_m` (9 m) past its
  footprint, 32 points (a mesa's rim, a canyon's lip, a crag's edge; water and road beds skipped; a road post stands
  in its road's own graded cut and is not asked); a road post's bed within `road_bed_dev_m` (0.5 m) of its level along
  the place and 0.8 m at its shoulders (the canvas is level: a grade would bury one end and leave the other on air);
  woods, a rise or rock as the kind asks; the biome family's fit (`biomes.families`) passing a draw; every pad allowed
  (`RegionSites.pad_allowed`);
- pads: one rectangle (material kept, 3 m apron), a chain of discs when turned freely, or the two banks of a bridge;
  its keep rectangle keeps the flora out.

The site gets one part `{kind: "poi", type, pos, rot, yaw (free turns), seed, y, spec}`; `RegionSites.prefab` grows it
with `PoiSetpieceGrammar.prefab(spec)` on the block's worker (and in the warm task), shared and cached like the other
prefabs; `RegionSites.build` hangs its mesh, lights and collision under the block, turned by the part's yaw when it
has one.

### With the landforms in the ground (round two)

Landforms (docs/cloud/l/LANDFORMS.md: mesas, canyons, dunes, crags, tors, fen pools and mires, lakes) were merged
after the first round. `tools/poi_landform_probe.gd` over seeds 1-6 and ten biome mixes (default, forced badlands,
desert_dunes, alpine, fen, lakeland, coastal_cliffs, redrock_canyon, highland_moor, and badlands|lakeland split at
x 0), with `poi_place_check.gd` (faults) and its `fit` (each place grown and its canvas read every 0.5 m against
the page ground, pads in: a column whose footing ends more than 0.3 m over the ground floats, ground more than 1 m
over the base buries; a bridge counts only its abutments and piers):

| | Before (round one's planner) | After (final, after merging cloud-l-all 6f3c6e71) |
|---|---|---|
| places | 1197 | 1199 (alpine 117 -> 119) |
| in water (fen pools and mires, moor pools) | 19 | 0 |
| on a cliff (relief under the footprint) | 2 | 0 |
| on an edge (a drop of more than 4 m + half the relief within 9 m) | 111 (alpine 40, redrock 25, badlands 19, coastal 16, moor 8) | 0 |
| floating columns (places) | 5542 (84: old bridges 73, the check then counting arches; border posts 11) | 2 (1: an alpine border post, 0.42 m gap at one end) |
| buried columns (places) | 244 (10 border posts on a grade, up to 1.9 m) | 0 |
| shipwrecks on a lake's shore / the river's | 0 / 61 | 19 / 49 (every valley with a lake puts its wreck there) |

Worst grow + check per kind over those 1199 places (ms, worker): wizards_ruin 427, watchtower 378, outlying_farm 303,
waystation 272, mine_entrance 241, battlefield 239, border_post 211, standing_stones 193, monster_nest 188, shipwreck
179, bandit_camp 176, hunting_lodge 138, mass_grave 132, old_bridge 108, hermit_hut 89, woodcutter_camp 88,
pilgrim_cairn 86, roadside_shrine 32. Plan at region prepare: 143-199 ms (seeds 1-6, default plan).

## Knobs

| Knob | Effect |
|---|---|
| `world.poi_density` | count (0: none) |
| `content.dark_places` | weight of dark kinds (battlefield, monster_nest, mass_grave; 0: none, Chronicle rows of those kinds too) |
| `content.gore` | remains: off - shroud-covered mounds, an empty gibbet, a folded pelt; low - dry bones, a skull, a picked carcass, dry remains in the gibbet; full - the same with dried blood, fresh red kills, clothed remains. Display only: placement and story never depend on it |

They reach the design through `SettlementPlanner.journey_inputs` (`poi_knobs`) and `RegionPager.prepare`
(`design.set_meta("poi_knobs")`); no new knob.

## Edits outside game/world/pois

- `game/world/region/region_sites.gd`: two preload consts; `plan()` one call `PoiPlan.plan_into(design)`; `prefab()`
  a branch for parts of kind `poi`; round two: `build()` turns a part by its `yaw` when it has one (3 lines).
- `game/world/region/region_pager.gd`: `prepare()` three lines (`design.set_meta(&"poi_knobs", ...)`, `poi_events`,
  round two `poi_sites`).
- `game/world/settlement/settlement_planner.gd`: `journey_inputs()` returns `poi_knobs` and (round two) `poi_sites`
  (`PoiSetpiecePlan.sites_from(chronicle, plan)`).
- Round two, `game/world/roadside/region_roadside.gd`: `arms_at()` appends `_poi_entries(road, from_start)` (new
  function, ~35 lines): an arm also names the nearest place of interest on or within 30 m of its road
  (`data/themes/fantasy/lands/roadside.json` `signposts.poi_names` by kind and state: Border Post, Waystation /
  Ruined Waystation, Watchtower / Ruined Tower, Wayshrine; `poi_road_m`, `poi_min_m`, `pois_per_arm`).
- Data only under `data/themes/fantasy/lands/` (cache-key exempt).

## Gates (cloud box, Linux, Godot 4.8-beta5 headless; branch claude/cloud-l-pois2 merged with cloud-l-all 6f3c6e71)

| Gate | Result |
|---|---|
| `game/world/pois/tests/test_poi_setpieces.gd` | PASS 125/125: 18 kinds, 3-4 layouts each, all states, 0 floating voxels in 232 builds, palette in budget, grammar worst 181 ms (watchtower), worker per place worst 325 ms, `RegionSites.build` 23 ms; region seeds 1-6: 20 places each (plan 143-199 ms), 18 kinds, 0 faults, 0 repeats, 0 consecutive-seed layout repeats (88 pairs); landforms (7 forced mixes x 6 seeds, 839 places): 0 faults, 0 floating / 0 buried columns of 53575; wrecks on lakes 12/12; 140 places turned more than 20 degrees off every axis; fingerposts name 24 POI arms; fake Chronicle: 3 rows kept (dungeon and out-of-cut rows dropped), all 3 placed within 160 m with plan seed, cause, state, era; deterministic |
| `test_region_sites.gd` | PASS 21/21 |
| `test_backlog_pois_integrated.gd` | PASS 37/37 |
| `test_roadside.gd` | PASS 26/26 (its arm check now accepts arms naming a place of interest on or beside the arm's road) |
| `test_region_landforms.gd` | PASS (17 checks) |
| `test_region_pages.gd` | PASS (39 checks) |
| `raw_rng_lint.py check` | 0 errors |
| `tools/ci/shipped_cache_check.sh` | PASS (rebaked bytes equal the shipped ones; region off byte-equal) |

## Pictures

- `docs/cloud/l/pois/sheet_<kind>.png`: six builds of each kind (layouts cycled, states ruined, intact, occupied,
  abandoned, ruined, occupied; eight lands cycled) as real frames: xvfb + `--rendering-driver opengl3` (Mesa llvmpipe,
  Compatibility renderer, the game's voxel shader; a flat plane of the biome's top colour under them; the old bridge
  over a strip of water). Colours and light differ from Forward+ on the PC.
- `docs/cloud/l/pois/plan_seed1.png`, `plan_seed2.png`: top-down plans, 4 m a pixel (ground by biome and height,
  river blue, roads brown, Belorgard darkened, other sites grey, places in their kind's colour: watchtower red,
  shrine yellow, stones lilac, battlefield dark red, farm orange, woodcutters green, lodge brown, bandits pink, mine
  grey, hermit cyan, wizard's ruin blue, shipwreck white, nest black, old bridge pale blue, border post deep orange).
- `docs/cloud/l/pois/CAMERA_PLACES.txt`: 40 places with a camera position for each (seeds 1 and 2).

## Open problems

- The Chronicle has no `get_sites` yet (RECORDS.md section 4 is designed, not built): the consumer is written and
  gated against a fake Chronicle in that format; every live record still says `history_source: "seed"`. The
  `history` event format is not fixed in RECORDS.md: the reader takes dicts with `kind_token` (or `kind`, `event`)
  and `years_ago` or `year` (against `get_date().year`), or bare tokens. Positions are mapped by the cut's anchor
  (the row's `near` hamlet, else the focus); the cut places hamlets by bearing, so a row's absolute spot is not the
  Chronicle's, only its offset from its settlement.
- The region has no coast: wrecks lie on lake shores, else river banks. Coastal kinds wait for a sea.
- Old bridges are never on a road (kept 112 m from road bridges), so a fingerpost never names one.
- `_cycle_layout` ignores the layouts' `weight` (every layout equally often across seeds); the stride walk is what
  keeps consecutive seeds apart.
- One alpine border post (seed 5) still leaves a 0.42 m gap under two columns at one end: the road's shoulder falls away
  between the shoulder samples. Woodcutter camps and hunting lodges are rare in forced treeless mixes (by design).
- Cave mouths (`design.cave_mouths()`) are not used for mine entrances yet (mines still take any rocky spot).
- `content.gore` is read when the region is planned (the journey's setting); a live change needs the places' prefabs
  regrown (they are cached by spec).
- The prefab's hook points (door, campfire, loot, entrance, hold, toll, carrion...) and the story record are data for
  the NPC, creature, item and quest lanes; loot, clues and people work through `PoiHooks`, nothing spawns carrion
  birds as creatures.
- Big places (a spire, a keep) mesh to about 140 k vertices at 1/8 m; no LOD of their own (the block's range culls
  them).
