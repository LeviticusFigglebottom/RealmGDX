# Site dungeon entrances (cloud K, lane L-DUNGEONS)

Every dungeon site gets an overworld entrance piece that reads from outside: a voxel volume (1 voxel = 1/16 m) grown
into its own patch of ground, with a walkable way from its front edge to a dark door. Stepping into the door's trigger
box goes down to level 0 (the plan's `K00` "surface" link to `levels[0].entry`).

| file | what |
|---|---|
| `game/world/dungeons/site/site_dungeon_entrance.gd` | `SiteDungeonEntrance.build(plan) -> Dictionary`: 13 generator styles |
| `data/themes/fantasy/dungeons/entrances.json` | entrance id -> recipe (style, sizes, way, material roles, mood), biome family ground/flora, masonry maps, extra palette groups |
| `game/world/dungeons/tests/test_site_dungeon_entrance.gd` | gates (below) |
| `game/world/dungeons/tools/site_entrance_frames.gd` | CPU renderer: `entrances/<entrance_id>_<n>.png`, 3 variants each |

## Contract

`SiteDungeonEntrance.build(plan)` reads only `plan.entrance_piece`, `plan.family` (biome family; the planner sets it),
`plan.tier`, `plan.seed` and the builder culture (`era_layers[era == "builder"].culture`, "" for a natural place). It is
pure and deterministic (every draw is `SiteRng` on the plan's own seed, every texture `VoxelVolume.hash3/value_noise`;
no `randf`), and worker-safe (the recipes and culture blocks load once under a mutex; volume and palette are new per
call). It returns:

```
volume VoxelVolume, pal VoxelPalette (overworld kit + the groups entrances.json adds; already applied to the volume),
size Vector3i, ground_y int, door_pos Vector3i, facing Vector3i(0, 0, 1), rot 0, trigger_box {lo, hi} (inclusive voxels),
anchors {torches, braziers, lamps, smoke, glow, drips: [Vector3 voxel]}, voxel_hash String (sha256 of the voxels, 16 hex),
entrance_id, style, mood, tier, wear, family, culture, arch, way_w, way_h, build_ms
```

Axes are volume-local: x across, y up, z toward the approach. The way in always comes from the +z edge along
x = `door_pos.x`, so the piece faces +z (RegionSites' convention: local +Z faces the way in, quarter turn 0).
`ground_y` is the first air row of the surrounding ground: rows `0 .. ground_y - 1` are ground at the volume's rim, so
the volume's floor plane sits at `terrain_height - ground_y / 16` m. `door_pos` stands on the floor in front of the dark
end of the way (a `dark` voxel wall); the trigger box spans the way's width from the dark wall to `door_pos`, 40 high.

### Placing a piece (for the region lane; region_sites.gd / valley_world.gd are not touched here)

For a site at world `pos: Vector2` (m) with terrain height `y` (m) at its centre and quarter turns `rot` (local +Z faces
the way in), with `plan := SiteDungeonPlanner.plan(SiteDungeonRecord.from_roster_spec(spec, culture), knobs)`:

```gdscript
var e := SiteDungeonEntrance.build(plan)                       # on the block's worker
var sz: Vector3i = e.size
var pivot := Vector3(sz.x * 0.5, float(e.ground_y), sz.z * 0.5)  # footprint centre at ground level
var basis := Basis(Vector3.UP, rot * PI * 0.5)
var to_world := func(v: Vector3) -> Vector3: return Vector3(pos.x, y, pos.y) + basis * ((v - pivot) / 16.0)
# mesh: e.volume.build_chunks(chunk, 1.0 / 16.0, -pivot / 16.0) (or build_mesh over the whole box) under a Node3D at
#       Vector3(pos.x, y, pos.y) rotated by `basis`
# pad: level the terrain under the footprint (sz.x / 16 x sz.z / 16 m, rotated) to `y`, apron 2 m; keep it clear of roads
# door: to_world.call(Vector3(e.door_pos) + Vector3(0.5, 0, 0.5)); facing: basis * Vector3(0, 0, 1)
# trigger: the box to_world(trigger_box.lo) .. to_world(trigger_box.hi + Vector3i.ONE) -> enter level 0 (plan.links[0])
# lights: anchors.torches / braziers / lamps (warm), glow (ember), smoke (a smoke column), drips (water)
```

The terrain round the volume should be at `y` along the footprint's edge (the volume's own ground meets it there; its
top row is the family's ground group, so a pad of the same ground hides the seam). The way approaches from the +z edge
at x = `door_pos.x`: keep a 3 m wide lane clear of props in front of it.

## Recipes (entrances.json)

Each entrance id names a generator style; core code knows only the styles. Sizes are voxels at tier 1 and grow by
`grow` per tier (`size x (1 + grow (tier - 1))`); `descend` is how far the door floor lies below the ground; `way_w x
way_h` is the clear way (every way is >= 20 wide x 40 high; stairs rise 4, going 6 or more). Material roles are palette
groups, or `@masonry` / `@accent` (the builder culture's masonry style mapped by `masonry.groups` / `masonry.accents`:
drystone, basalt, brick, plaster, adobe, rubble, ashlar), or `@rock` / `@ground` / `@soil` / `@cover` (the biome
family's). Culture `architecture.masonry` sets course, block and bond (and drystone joints, plaster patches, brick);
`motifs.arch` picks the arch (round, pointed, horseshoe, corbelled, rune lintel, lintel) and `motifs.gable` the crypt
roof (dome or slab gable). Tier sets `wear` (`tier.wear`: broken tops, missing kerbs, fallen columns, decapitated
statues) and extras (braziers, a guardian stone). The family sets ground, soil, rock, cover (moss, lichen, snow, sand,
ash), flora and trees. The seed jitters every proportion and placement.

| entrance id (kind) | style | the piece |
|---|---|---|
| barrow_mound (barrow) | mound | a turf long mound, wider and higher at its entrance end; an open stair trench in the forecourt lined with drystone, a trilithon portal of two orthostats and a capstone, a passage roofed with capstones under the mound to the dark; a crescent of standing stones whose horns swing forward, a kerb ring (gaps by wear), a guardian stone at tier 3+ |
| crypt_stair (catacomb) | crypt_house | a small mausoleum in the culture's masonry with corner pilasters and a cornice; slab gable roof with pediments (imperial: low pitch) or a dome (wellfolk); the culture's arch with a voussoir ring, a broken iron gate; inside, a stair down to a passage under the yard; headstones, braziers at tier 3+ |
| cave_mouth (cave) | outcrop | an irregular outcrop of piled rock with crags and a rock brow over a ragged dark mouth; the floor steps down in natural ledges (going 10); boulders, cover on the tops, ferns under the brow, a tree on top |
| mine_adit (mine) | adit | a rounded hillside spur; an open cutting boarded with lagging and posts into a heavy timber portal set with a header board, timber sets every 16 inside; a rail on sleepers curving out to a spoil heap, a tipped cart, a lantern post and a lamp under the cap |
| ruined_stair (ruin_hideout) | ruin_stair | the broken walls of a small keep in the culture's masonry (ragged tops, one corner tower stump, arched windows), a flagged floor with grass in the cracks, an open stairwell with a broken parapet going down 48 to a lintel door; rubble, fallen blocks, ivy, a tree inside at tier 3+ |
| temple_steps (sunken_temple) | steps | grand: a court sunk 32 below the ground, broad steps the court's full width down to it, retaining walls with coping and roots, colonnades down the sides (broken drums lying), a portico of six columns with an entablature and a broken pediment before a façade with lower wings and pilasters, the great door in the culture's arch; the temple body is buried under a grassy hump behind |
| hold_gate (delve_hold) | rock_gate | grand: a stratified cliff spur with a dressed, framed panel carved into its face, a rune band, a great corbelled (or the culture's) door with two iron-banded oak leaves standing open, two helmed and bearded guardian statues on plinths (one may have lost its head), a platform up three steps with two braziers |
| tower_door (spire) | tower_base | grand: the base of a round tower (5.5 to 8 m across, 7 to 12 m standing) with a battered plinth, string courses per storey, slit and arched windows, a top broken away toward one side (deeper tiers more), a crenel stub left; a door up two steps; inside, a stair down under a timber deck; rubble and a fallen wall chunk, ivy |
| sewer_grate (sewer) | grate | a cobbled patch with a sunken channel and iron railings, steps down 48 to a culvert head wall with a round arch and a rusted grille bent open in the middle, a gutter of water; a drain grate in the cobbles, a lamp post, puddles |
| warren_hole (warren) | burrow | a grassy bank with a ragged hole stepping down in ledges, roots over the lip, spill heaps, a crooked stake fence with skulls, bones, junk (planks, a cart wheel, a staved barrel), a ragged banner on a pole |
| drowned_shaft (flooded_depth) | well_head | a wide well-head: a broken parapet in the culture's masonry, mud and reeds round it, a winch frame with rope and bucket (fallen beam by wear); a stone causeway steps down the flooded shaft to a landing and a dark door under a lintel; water below |
| smoking_vent (lava_depth) | cone | a cracked basalt cone with flank lumps, a crater with an ember floor (smoke anchor), glowing cracks down the flanks, a jagged fissure going in and down; ash ground, basalt boulders, burnt trees |
| lair_mouth (lair) | maw | a craggy rock mass over a huge (56 wide x 60 high) maw, the ground before it trampled into a muddy hollow stepping down in terraces; a great rib cage and a beast skull with tusks and horns, scattered bones, claw gouges, snapped trees at the rim |

## The places of the open country

`game/world/dungeons/db/site_entrance_places.gd` (`SiteEntrancePlaces`) has nine more styles on the same builder, for the
marked places of a region that have a dungeon under them. Each is a generator of its own and keeps the contract above.
Its size, way, door and cut come only from the seed, the tier and the recipe, never from the family or the culture. The
overworld palette is full, so a recipe's own colours (`groups`, and `glow` for those that shine) take over the ids of
`spare_groups` in that piece's palette. `found_in` names the families its pictures are made in.

| entrance id (place) | style | the piece |
|---|---|---|
| sink_pit (sinkhole) | sinkhole | a round pit fallen in through jutting and hollow beds of limestone; a winding spur of broken ledges goes down the middle to a gravel shore, a second ledge runs round the wall; a river lies along one side and comes out of a wide dark cave; tilted slabs, ferns and creepers at the lip, a fallen tree across it |
| buried_street (buried city) | buried_street | wind-ribbed dunes; a tiled dome with a hole in it on an eight-sided drum, a leaning minaret with a gallery, tops of house walls; a paved street stair goes down between two house fronts (arched windows, beam ends, a blocked door) to a pointed doorway |
| ziggurat_door (overgrown ziggurat) | ziggurat | five terraces with cornices and painted panels, a great stair between balustrades with beasts' heads at their feet, a shrine with a roof comb; six steps up, on the first terrace, a door under a carved mask; a strangler fig and its roots over one side, creepers, a slid corner |
| geode_mouth (geode grotto) | geode | a boulder as big as a house, split to the front and above: dull rock, then pale and dark bands of shell, then crystals; tall ones stand by the way and in the split, some of them shine; natural ledges down to the dark |
| bone_chapel (ossuary) | ossuary | a lime-washed chapel under slate with a bell cote or bone finials; courses of skulls in niches with bands of bone ends between them, an arch and jambs of long bones, a rose of bones in the gable; a rib lantern on a post, hedges, a kerbed path; a stair down inside |
| black_tower (necromancer tower) | black_tower | an eight-sided black tower of 15 to 17 m with ribs that end in a crown of claws; one cold lit window high up; violet tainted stone creeps up it and out of the ground; a pointed porch, a stair down inside |
| altar_ring (sacrificial altar) | altar_ring | ten or eleven dark leaning stones, one fallen, open to the front; a low dais, a stained slab with a groove, tallow lights; the way passes the slab and goes down behind it between two uprights with a lintel |
| blight_crater (blight heart) | blight | a shallow bowl of cracked dead earth with a cast-up rim, dead trees bent away from the middle; a heart of fused root and black stone on its own roots with a dim light in its cleft; the way goes down beneath it |
| lava_tube_mouth (lava tube) | lava_tube | a long low back of ropy basalt; at the near end the roof is down and only curved walls stand, behind them a round black bore glazed in rings, ropy floor, lit cracks further in |

All nine with three seeds each: [places_sheet.png](entrances/places_sheet.png).

The window of the tower, the crystals and the cleft of the heart give their places in `anchors.cold` (a cold light);
nothing reads that anchor yet, so in the country they glow but cast no light.

## Gates (test_site_dungeon_entrance.gd)

`godot --headless --path game --script res://world/dungeons/tests/test_site_dungeon_entrance.gd [-- --seeds N --walk N --id x]`

- E0/E1: every kinds.json entrance has a recipe; one style per id.
- B: every id builds for 20 seeds x tiers 1/3/5 x 4 families (temperate, cold, arid, volcanic) with the kind's builder
  cultures in turn; door and trigger inside the volume, door on a floor.
- U: inside budget (<= 16 M cells, <= 6 M solid voxels, <= 4 s a build); reports max cells/solid/width and mean/max ms.
- V: all 240 builds of an id differ (distinct voxel hashes); D: the same plan twice gives the same hash.
- W: for 2 seeds per family and tier, a capsule (26 high, radius 4) floods from the front edge to `door_pos` with steps
  of 4 at most, and the centreline from the edge to the door is >= 20 wide x 40 high everywhere, with treads >= 6
  between height changes.
- Z, F, S (the places of the open country): every size band from den to deep delve walks and keeps the budget; nothing hangs in the air (no lump of more than 6 voxels that touches nothing
  standing on the ground), and size, way, door, mouth and cut are the same in every family and culture.
- P0: a real planner plan of every kind builds a walkable entrance.

### Last run (20 seeds, 2 walk seeds): 68 passed, 0 failed, 802 s

| entrance id | max cells | max solid | max volume width | build mean / max |
|---|---|---|---|---|
| barrow_mound | 7.45 M | 2.49 M | 12.0 m | 156 / 276 ms |
| cave_mouth | 7.14 M | 1.71 M | 12.4 m | 140 / 263 ms |
| crypt_stair | 5.81 M | 2.02 M | 9.8 m | 233 / 410 ms |
| drowned_shaft | 5.10 M | 2.17 M | 11.2 m | 268 / 438 ms |
| hold_gate | 13.60 M | 4.02 M | 17.8 m | 304 / 556 ms |
| lair_mouth | 7.76 M | 2.09 M | 13.6 m | 158 / 200 ms |
| mine_adit | 6.51 M | 1.56 M | 11.2 m | 115 / 184 ms |
| ruined_stair | 8.40 M | 2.42 M | 12.4 m | 171 / 261 ms |
| sewer_grate | 4.49 M | 1.87 M | 11.1 m | 110 / 135 ms |
| smoking_vent | 8.11 M | 1.80 M | 12.6 m | 132 / 234 ms |
| temple_steps | 14.83 M | 3.61 M | 17.5 m | 432 / 595 ms |
| tower_door | 9.17 M | 1.81 M | 11.5 m | 757 / 1097 ms |
| warren_hole | 3.84 M | 1.04 M | 9.7 m | 74 / 109 ms |

Widths are the volume's, apron included. The full run takes about 13 minutes; `--seeds 2` takes about 2.

## Pictures and in-game camera places

`entrances/<entrance_id>_<n>.png`, 480x320, made by
`godot --headless --path game --script res://world/dungeons/tools/site_entrance_frames.gd` (`--id x` for one id;
`--seed n --tier t --family f --culture c --n k` for one picture). Variant n = 1, 2, 3 are tiers 1, 3, 5 in the biome
families where the kind is most often planned (kinds.json `family_kind_bias`, then temperate, highland, cold, arid)
with the kind's builder cultures in turn. Light: `mood` (dark: low warm sun, grey sky; grand: high clear sun).

To photograph the same pieces in the game, build the plan below with `SiteDungeonEntrance.build({entrance_piece, seed,
tier, family, era_layers: [{era: "builder", culture}]})`, place it (above), and put the camera at `door_pos + eye`
looking at `door_pos + look` (metres, volume axes at rot 0: x right, y up, +z toward the viewer). A 38 degree vertical
field of view matches the pictures. For a player's-eye shot, stand at "approach eye" (on the way at the front edge,
eye height 1.34 m) and look at `door_pos + (0, 1.5, 0)`.

| picture | seed | tier | family | culture | size (vox) | ground_y | door_pos | eye (m) | look (m) | approach eye (m) |
|---|---|---|---|---|---|---|---|---|---|---|
| [barrow_mound_1](entrances/barrow_mound_1.png) | 5257 | 1 | cold | clanfolk | 140, 119, 234 | 32 | (70, 12, 106) | (8.0, 7.7, 15.2) | (-0.4, 2.6, 0.7) | (0.0, 2.6, 7.4) |
| [barrow_mound_2](entrances/barrow_mound_2.png) | 13176 | 3 | dark | fjordfolk | 174, 120, 254 | 32 | (87, 12, 115) | (9.4, 8.1, 17.0) | (0.1, 2.4, 0.8) | (0.0, 2.6, 8.1) |
| [barrow_mound_3](entrances/barrow_mound_3.png) | 21095 | 5 | highland | hearthfolk | 186, 131, 292 | 32 | (93, 12, 133) | (11.8, 9.7, 20.4) | (0.6, 2.8, 0.8) | (0.0, 2.6, 9.3) |
| [cave_mouth_1](entrances/cave_mouth_1.png) | 5231 | 1 | subterranean | - | 144, 158, 164 | 22 | (72, 10, 61) | (6.6, 6.4, 13.8) | (-0.3, 2.1, 1.8) | (0.0, 2.1, 5.8) |
| [cave_mouth_2](entrances/cave_mouth_2.png) | 13150 | 3 | temperate | - | 156, 171, 186 | 22 | (78, 10, 68) | (9.0, 7.8, 17.3) | (0.1, 2.4, 1.9) | (0.0, 2.1, 6.8) |
| [cave_mouth_3](entrances/cave_mouth_3.png) | 21069 | 5 | highland | - | 190, 166, 194 | 22 | (95, 10, 71) | (10.3, 9.4, 19.6) | (0.1, 3.1, 2.0) | (0.0, 2.1, 7.1) |
| [crypt_stair_1](entrances/crypt_stair_1.png) | 5244 | 1 | dark | hearthfolk | 128, 161, 188 | 56 | (64, 8, 52) | (6.8, 8.9, 14.9) | (-0.5, 4.4, 2.2) | (0.0, 4.3, 7.9) |
| [crypt_stair_2](entrances/crypt_stair_2.png) | 13163 | 3 | arid | imperial | 141, 176, 188 | 56 | (70, 8, 52) | (7.4, 9.1, 16.3) | (-0.1, 4.5, 3.2) | (0.0, 4.3, 7.9) |
| [crypt_stair_3](entrances/crypt_stair_3.png) | 21082 | 5 | hot | wellfolk | 156, 188, 195 | 56 | (78, 8, 59) | (7.2, 9.6, 16.4) | (-0.6, 4.8, 2.9) | (0.0, 4.3, 7.9) |
| [drowned_shaft_1](entrances/drowned_shaft_1.png) | 5270 | 1 | wetland | - | 162, 146, 176 | 70 | (81, 30, 44) | (8.1, 8.7, 17.2) | (-0.1, 3.6, 2.9) | (0.0, 3.8, 7.6) |
| [drowned_shaft_2](entrances/drowned_shaft_2.png) | 13189 | 3 | coastal | fenfolk | 170, 146, 184 | 70 | (85, 30, 44) | (7.1, 8.5, 17.2) | (-0.7, 3.7, 3.6) | (0.0, 3.8, 8.1) |
| [drowned_shaft_3](entrances/drowned_shaft_3.png) | 21108 | 5 | temperate | imperial | 180, 146, 194 | 70 | (90, 30, 44) | (7.7, 9.0, 18.4) | (-1.0, 3.7, 3.4) | (0.0, 3.8, 8.8) |
| [hold_gate_1](entrances/hold_gate_1.png) | 5218 | 1 | highland | clanfolk | 230, 193, 152 | 10 | (115, 22, 32) | (10.2, 8.1, 20.5) | (0.0, 1.8, 2.8) | (0.0, 0.6, 6.9) |
| [hold_gate_2](entrances/hold_gate_2.png) | 13137 | 3 | subterranean | forgefolk | 258, 207, 176 | 10 | (129, 22, 56) | (11.6, 9.2, 22.6) | (-0.1, 2.1, 2.4) | (0.0, 0.6, 6.9) |
| [hold_gate_3](entrances/hold_gate_3.png) | 21056 | 5 | volcanic | clanfolk | 258, 218, 187 | 10 | (129, 22, 67) | (12.2, 9.9, 23.2) | (-0.2, 2.3, 1.8) | (0.0, 0.6, 6.9) |
| [lair_mouth_1](entrances/lair_mouth_1.png) | 5231 | 1 | temperate | - | 171, 145, 179 | 36 | (85, 12, 41) | (8.4, 8.0, 17.6) | (-0.1, 2.8, 2.9) | (0.0, 2.8, 8.0) |
| [lair_mouth_2](entrances/lair_mouth_2.png) | 13150 | 3 | highland | - | 193, 157, 200 | 36 | (96, 12, 50) | (9.8, 9.5, 20.1) | (-0.1, 3.5, 2.9) | (0.0, 2.8, 8.8) |
| [lair_mouth_3](entrances/lair_mouth_3.png) | 21069 | 5 | cold | - | 204, 161, 218 | 36 | (102, 12, 57) | (10.3, 9.5, 20.5) | (0.2, 3.2, 2.9) | (0.0, 2.8, 9.4) |
| [mine_adit_1](entrances/mine_adit_1.png) | 5218 | 1 | highland | clanfolk | 148, 148, 178 | 10 | (74, 10, 38) | (7.9, 6.2, 17.6) | (-0.2, 1.2, 3.6) | (0.0, 1.3, 8.1) |
| [mine_adit_2](entrances/mine_adit_2.png) | 13137 | 3 | temperate | forgefolk | 156, 155, 191 | 10 | (78, 10, 53) | (9.7, 8.5, 20.5) | (-0.2, 2.4, 3.2) | (0.0, 1.3, 8.0) |
| [mine_adit_3](entrances/mine_adit_3.png) | 21056 | 5 | cold | hearthfolk | 166, 164, 210 | 10 | (83, 10, 75) | (10.6, 9.2, 21.2) | (-0.3, 2.6, 2.3) | (0.0, 1.3, 7.8) |
| [ruined_stair_1](entrances/ruined_stair_1.png) | 5257 | 1 | temperate | clanfolk | 154, 184, 181 | 56 | (77, 8, 41) | (9.1, 10.8, 19.6) | (-0.2, 5.1, 3.4) | (0.0, 4.3, 8.1) |
| [ruined_stair_2](entrances/ruined_stair_2.png) | 13176 | 3 | highland | fjordfolk | 175, 173, 191 | 56 | (87, 8, 51) | (8.2, 8.9, 16.9) | (0.6, 4.2, 3.6) | (0.0, 4.3, 8.1) |
| [ruined_stair_3](entrances/ruined_stair_3.png) | 21095 | 5 | cold | hearthfolk | 179, 180, 211 | 56 | (89, 8, 71) | (9.4, 10.3, 19.2) | (-0.2, 4.4, 2.4) | (0.0, 4.3, 8.1) |
| [sewer_grate_1](entrances/sewer_grate_1.png) | 5244 | 1 | coastal | hearthfolk | 156, 128, 174 | 56 | (78, 8, 62) | (5.9, 8.1, 12.9) | (-0.6, 4.1, 1.5) | (0.0, 4.3, 6.4) |
| [sewer_grate_2](entrances/sewer_grate_2.png) | 13163 | 3 | temperate | imperial | 156, 128, 180 | 56 | (78, 8, 68) | (4.7, 7.0, 11.4) | (-0.1, 4.1, 3.1) | (0.0, 4.3, 6.4) |
| [sewer_grate_3](entrances/sewer_grate_3.png) | 21082 | 5 | highland | wellfolk | 177, 128, 190 | 56 | (88, 8, 78) | (4.0, 7.1, 11.7) | (-1.0, 4.1, 3.1) | (0.0, 4.3, 6.4) |
| [smoking_vent_1](entrances/smoking_vent_1.png) | 5257 | 1 | volcanic | - | 162, 144, 192 | 26 | (81, 10, 62) | (6.9, 7.1, 16.0) | (-0.7, 2.4, 2.8) | (0.0, 2.3, 7.5) |
| [smoking_vent_2](entrances/smoking_vent_2.png) | 13176 | 3 | temperate | forgefolk | 176, 169, 206 | 26 | (88, 10, 72) | (9.6, 8.5, 18.5) | (0.4, 2.9, 2.6) | (0.0, 2.3, 7.8) |
| [smoking_vent_3](entrances/smoking_vent_3.png) | 21095 | 5 | highland | - | 192, 171, 222 | 26 | (96, 10, 84) | (10.9, 9.1, 19.6) | (0.8, 3.0, 2.2) | (0.0, 2.3, 8.0) |
| [temple_steps_1](entrances/temple_steps_1.png) | 5257 | 1 | tropical | canopy_kin | 223, 155, 211 | 42 | (111, 10, 64) | (11.1, 10.4, 22.0) | (0.1, 3.7, 2.9) | (0.0, 3.3, 8.6) |
| [temple_steps_2](entrances/temple_steps_2.png) | 13176 | 3 | wetland | fenfolk | 241, 180, 258 | 42 | (120, 10, 99) | (13.0, 12.0, 24.5) | (0.1, 4.1, 2.2) | (0.0, 3.3, 9.3) |
| [temple_steps_3](entrances/temple_steps_3.png) | 21095 | 5 | hot | imperial | 254, 183, 276 | 42 | (127, 10, 112) | (13.1, 12.2, 24.3) | (0.0, 4.2, 1.7) | (0.0, 3.3, 9.6) |
| [tower_door_1](entrances/tower_door_1.png) | 5231 | 1 | arcane | hedgefolk | 152, 185, 180 | 34 | (76, 10, 52) | (10.7, 10.3, 19.8) | (0.4, 4.1, 2.1) | (0.0, 2.8, 7.4) |
| [tower_door_2](entrances/tower_door_2.png) | 13150 | 3 | dark | imperial | 158, 188, 186 | 34 | (79, 10, 58) | (11.1, 10.5, 19.9) | (0.6, 4.1, 1.8) | (0.0, 2.8, 7.4) |
| [tower_door_3](entrances/tower_door_3.png) | 21069 | 5 | temperate | wellfolk | 184, 213, 212 | 34 | (92, 10, 84) | (12.4, 12.1, 23.0) | (0.1, 4.6, 1.6) | (0.0, 2.8, 7.4) |
| [warren_hole_1](entrances/warren_hole_1.png) | 5244 | 1 | subterranean | - | 122, 148, 138 | 26 | (61, 10, 36) | (6.0, 5.6, 12.7) | (0.1, 2.0, 2.4) | (0.0, 2.3, 5.8) |
| [warren_hole_2](entrances/warren_hole_2.png) | 13163 | 3 | temperate | - | 135, 151, 144 | 26 | (67, 10, 42) | (7.6, 7.2, 14.9) | (0.2, 2.7, 2.1) | (0.0, 2.3, 5.8) |
| [warren_hole_3](entrances/warren_hole_3.png) | 21082 | 5 | highland | - | 150, 157, 154 | 26 | (75, 10, 52) | (7.7, 7.3, 15.1) | (0.1, 2.6, 1.9) | (0.0, 2.3, 5.8) |

## Known limits

- The pictures are a CPU splat of voxel faces (sun shadows, sky occlusion), not the game's shader: no rain gloss, no
  sway, no fog volumes. Smoke, flame and drips are anchors only.
- Footprints: the ordinary pieces stand 6 to 10 m across in their volume (the volume adds a 1 to 2 m apron of ground,
  so a tier-5 barrow volume is 11.6 m wide); the grand ones (hold gate, temple steps) reach 16 m.
- Pieces are built at quarter turn 0; the region lane rotates the mesh and the trigger (above).
