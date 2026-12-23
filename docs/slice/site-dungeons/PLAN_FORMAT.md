# Site dungeon plan format (cloud K, lane L-DUNGEONS)

Every dungeon site of the world (a region plan site, an atlas `DungeonSite`, later a Chronicle `SiteDescriptor`)
becomes one **site dungeon plan**: pure, frozen, serialisable data (GAME_PLAN 4.11 `DungeonPlan`: origin_story,
era_layers <= 2, mission_graph, set_pieces 1..3, occupants, loot, hazards). The plan carries its own seed and never
reads a world seed (GAME_PLAN 3.3). Voxels are produced from it one level at a time, on a worker.

Pipeline (all in `game/world/dungeons/site/`):

| step | script | in -> out |
|---|---|---|
| record | `SiteDungeonRecord.from_roster_spec / from_atlas_site / from_dict` | a site row -> frozen record `{site_id, seed, poi, origin_story, kind, tier, danger, biome, culture_builder, culture_now, era_layers, history, near, ...}` |
| plan | `SiteDungeonPlanner.plan(record, knobs, rules)` | record + resolved `dungeon.*` knobs + `data/dungeons/site_rules.json` (core) and `data/themes/fantasy/dungeons/kinds.json` (theme) -> plan (below) |
| layout | `SiteLayouts.<style>(ctx)` | one level's rooms and edges, per kind's layout style |
| mission | `SiteMission.apply(plan, ctx)` | locks/keys, levers, secrets, shortcut, boss, rewards, traps across levels |
| lint | `SiteDungeonLint.lint(plan)` | graph gates: solvable, no softlock, bounds, no overlap, counts by tier |
| picture | `SitePlanPicture.render(plan)` | top-down plan sheet (Image) |
| build | `SiteDungeonBuilder.build_level(plan, level, gore)` | one level's VoxelVolume + built dict (DungeonWalkability shape) |
| walk | `SiteDungeonWalk.lint(built)` | capsule flood on the built level |

## Plan (Dictionary)

```
format "realm-site-dungeon", version 1
site_id String, seed int (the site's own seed), kind String (theme kinds.json key), style String,
poi String, origin_story String (mine|crypt|sewer|cave|ruin_keep|cult_den), tier int 1..6, danger float,
biome String, ambience {stone, accent, moisture 0..1, light 0..1, fluid ""|"water"|"lava"|"ice"|"bog", cold bool},
era_layers [{era: "builder"|"breach"|"occupant", culture String, faction String, years_ago int, style String}] (<= 2 + occupant),
knobs {depth:[lo,hi], loop_ratio, set_pieces:[lo,hi], era_layers, trap_rate, loot_richness} (as resolved),
levels [Level], links [{id, from_level, from_room, to_level, to_room, kind: "stair"|"shaft"|"ladder"|"spiral"|"drop"}],
mission {spine [room ids], locks [Lock], secrets [Secret], shortcut Shortcut, boss {room, level}, rewards [Reward],
         traps [Trap], mechanics [Mechanic]},
occupants {faction, packs [{level, room, pack, count:[lo,hi], role: "guard"|"lair"|"boss"|"wander"}]},
story {reason_id, reward_id, hooks [String ids], text_keys {...}},
stats {rooms, levels, edges, loops, secrets, locks, dead_ends}, digest String (sha256 over canonical JSON)
```

### Level

```
index int, size Vector3i (voxels, level-local volume), floors [int] (floor y tiers used), variant String (the style's structural variant, "" for none),
entry String (room id where this level is entered), exit_down String ("" on the last level),
rooms {id: Room}, edges [Edge]
```

### Room

```
id String ("L1R07"), level int, lo Vector3i, hi Vector3i (carve box: lo.y = floor_y, hi.y = floor_y + ceil_h),
floor_y int, shape "rect"|"round"|"blob"|"cross"|"octagon"|"hall"|"cistern"|"chasm"|"tower",
role "entrance"|"room"|"hall"|"junction"|"side"|"reward"|"key"|"lever"|"boss"|"secret"|"stair_up"|"stair_down"|"set_piece",
purpose String (abstract purpose id from the theme kinds.json, e.g. "ossuary", "forge", "library"; theme text names it),
zone int (lock zone: 0 before the first lock), depth int (graph steps from the level entry), tags [String],
features [{id String, ...}] (pool, lava, pit, bridge, pillars, altar, nest, rails, ...)
```

### Edge

```
id String, a String, b String (room ids, same level), kind "open"|"door"|"lock"|"lever_gate"|"secret"|"oneway"|
"bridge"|"crawl"|"flooded"|"collapse", w int (clear width, >= 20 vox; crawl 20 wide x 20 high is never on the
spine), h int (clear height), path [Vector3i] (corridor centreline waypoints at floor height, axis-aligned segments;
first point on a's wall, last on b's; a segment whose ends differ in y is a stair: rise 4 per going 6),
lock String ("" or a mission lock id), loop bool (not on the spanning tree)
```

### Mission records

```
Lock     {id, kind "key"|"lever"|"valve"|"seal", edge String, level int, key_room String, key_level int}
Secret   {id, edge String, room String, level int, tell String (abstract: "draught"|"odd_brick"|"scratches"|"bones")}
Shortcut {edge String, level int, from_room String (deep side, opens it), to_room String (near the entry)}
Reward   {room String, level int, kind "hoard"|"relic"|"cache"|"lore", tier int}
Trap     {id, room String, level int, kind String (data), dc int}
Mechanic {id, kind "lever_bridge"|"collapse_floor"|"water_level"|"portcullis"|"lift", room String, level int, ...}
```

## Plans laid out by hand

A record with a `preset` (an id of the theme's `dungeons/handmade/index.json`) is planned by `SitePreset`
(docs/cloud/db/HANDMADE.md) into this same format, with four more keys, absent from every generated plan:

```
preset String                      the document's id
Room.name String                   the author's name of the room
Level.entries [room ids]           rooms a link sets a body down in beside `entry` (the walk lint and the clue check
                                   start from them as well: level 0 may hold the beginning and the end of the way round)
Level.views [{id, kind "well"|"window", from, to, lo Vector3i, hi Vector3i}]   openings one room is seen through from another
```

## Invariants (SiteDungeonLint)

- Every room of every level is reachable from the entrance by walking open, door, bridge and flooded edges, by
  opening locks whose key or lever room is already reached, and by taking links; secret rooms only through their
  secret edge; the boss room is reached only after every lock on the spine.
- No key behind its own lock; a level's exit is reachable; the shortcut's `from_room` is deeper than its `to_room`.
- Rooms and corridor boxes lie inside the level volume with a 6-voxel rock margin; rooms never overlap each other;
  corridors cross rooms only at their own ends; corridors of different edges leave at least `geometry.min_rock` of
  rock between them, except two leaving one room through different walls.
- Counts by tier (data): rooms, levels, secrets, locks; deeper tiers add mechanics and traps.
- Same record and knobs -> byte-equal plan (digest); a different seed -> a different plan.
