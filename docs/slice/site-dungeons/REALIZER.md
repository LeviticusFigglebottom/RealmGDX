# Site dungeon realizer, walk, occupants, lights and play rules (cloud K, lane L-DUNGEONS)

From a plan ([PLAN_FORMAT.md](PLAN_FORMAT.md)) to a level you can walk, light, fill and play. All of it is pure data
(no nodes) and safe on a `WorkerThreadPool` thread; the scene that shows a level only meshes, lights and spawns what
these return. Nothing here is wired into the live game: with the region off (the default) no site dungeon is built.

## Pieces (game/world/dungeons/site/)

| piece | in | out |
|---|---|---|
| `SiteDungeonBuilder.build_level(plan, level, gore, origin)` | a plan level | `{volume, pal, origin, rooms, entrance_pos, hero_room_pos, doors, stair_links, anchors, water_pools, dark_anchors, voxel_hash, link_points, mission_points, blockers, style, floors}` in the shape `DungeonWalkability`, `DungeonOccupants` and `ValleyWorld` read |
| `SiteDungeonWalk.lint(built, plan, level, opts)` | a built level | capsule flood (radius 4.5, height 26, step up 4, down 6) from the entrance: every room, link point and mission point reached; headroom >= 32; doors >= 12 x 32; stairs >= 16 wide, rise <= 4, going >= 5. `opts.keep_reach` returns the flood; `opts.closed` keeps blockers shut and lists `reached_points` / `reached_links` |
| `SiteDungeonOccupants.plan(plan, level, built, reach)` | the plan's packs of that level | bodies on flood cells: each pack in its planned room (guards on the spine, lairs in side rooms and set pieces, the boss and its escort in the boss room), off walls, 14 apart (relaxed to 10 / 7 / 5 in tight rooms), clear of the way in (48, relaxed to 32 / 20), of link stands and of mission points; a full room spills bodies to its nearest neighbour (`moved`), a level with no stand left trims them (`trimmed`, every pack keeps one); `layout_hash` |
| `SiteDungeonLights.plan(built)` | the level's light anchors | the lights to make, inside the Hollowbone Barrow's envelope (see Budgets) |
| `SiteDungeonPlay.use(save, plan, built, slot, point_id, from_room)` | a mission point a player slot uses | `{ok, why, opened [blocker ids], events}` on `SiteDungeonSave`; `open_blockers` / `closed_blockers` for building or loading a level |

Builder passes: rock, rooms by shape (blob rooms onion-shelled then carved), corridors (stairs rise 4 per going 6,
crawls, flooded dips, bridges, channels) with a throat from every room wall to its clear centre, skins (the builder
culture's masonry from `data/themes/fantasy/cultures/*.json`, or raw rock), link structures (stairwells, spirals,
shafts, ladders, sinkholes, lifts), the style's architecture, sunken features (lakes, lava, cisterns, chasms: never
across a lane), room features, doors, mission voxels (locks, keys, levers, secret walls with their tell, trap plates,
rewards, set pieces, the boss dais), the breach era overlay and its seam, the occupant faction's dressing by species
family (camp, junk, bones, nests, webs, candles, coffins, hoard...), lights, life (moss, roots, fungus by moisture),
gore in dark anchors (`gore`: none / low / high).

## Play rules (SiteDungeonPlay)

- `key:<lock>`: a key is taken by the slot that picks it up (theirs alone); a lever, valve (the water falls) or seal
  (the ward breaks) opens its lock for everyone at once.
- `lock:<lock>`: a key lock opens for everyone when a slot holding its key uses it; it answers `no_key` otherwise, and
  `use_the_lever` / `use_the_valve` / `use_the_seal` for the other kinds.
- `secret:<id>`: the finder's discovery; the wall stands open for everyone.
- `oneway:<edge>`: barred from the near side (`barred_from_this_side`); opened from the deep side it stays open; the
  plan's shortcut edge also marks `shortcut_opened`.
- `reward:<n>` empties the room once for everyone; `trap:<id>` is sprung for everyone.
- State: `SiteDungeonSave` (`DUNG`, subsystem `site_dungeons`; shared `oneways_opened` added beside `locks_opened`,
  `secrets_opened`). The scene clears the voxel box of every id in `opened` (and of `open_blockers` on load).

## Budgets

Measured on the Hollowbone Barrow (seed 4001), which the PC lane tuned on the GPU: `build_mesh_merged` 2 643 343
vertices (the valley's `build_mesh` 4 880 360), 27 torches, at most 11 within 8 m of a room centre. A site level must
stay inside: <= 4 mesh surfaces (one draw call each), <= 2.7 M merged vertices, <= 48 lights, <= 12 lights within 8 m
of any room centre. `SiteDungeonLights` enforces the light caps by priority (braziers, torches, lamps, daylight
shafts, lava, candles, fungus; candles and fungus thinned). Building runs on a worker: build mean 0.2-1.6 s a level,
max 3 s (test_site_dungeon_build), walk 0.06-0.4 s, occupants 15-140 ms; nothing on the main thread grows with size.

`site_dungeon_viewer.gd -- --budget` (headless) checks every level of every kind (seed 4242 tier 4): 0 over.

## Gates

| test | what | last run |
|---|---|---|
| `tests/test_site_dungeon_build.gd -- --seeds N` | per kind N plans over tiers 1-6, every level built and walked clean; occupants: every pack placed, every body reachable, deterministic; same plan same `voxel_hash`, next seed differs; fast flood agrees with `DungeonWalkability._WalkGrid` on reached rooms | see STATUS_K |
| `tests/test_site_dungeon_play.gd -- --seeds N` | voxel playthrough: one slot from the entrance with every blocker shut, using what it can reach until nothing changes; never opening a secret it enters every level, opens every lock, reaches the boss and every non-secret room; every lock that is the only way into its room shut that room off until opened; with secrets, every room; refusals (no key, wrong side of a one-way door); save round trip | see STATUS_K |
| `tools/site_dungeon_viewer.gd -- --budget` | budgets above | 0 over |

## Pictures

- CPU frames: `tools/site_room_frames.gd` writes `frames/<kind>_<n>.png` (four rooms per kind: the entrance, a typical
  room, a set piece or hall, the boss room; seed 4242 tier 4) and `frames/cameras.json`; [CAMERAS.md](CAMERAS.md)
  lists each eye.
- GPU: `godot --path game --script res://world/dungeons/tools/site_dungeon_viewer.gd -- --shots` photographs every
  camera of `cameras.json` at 1920x1080 into `docs/slice/site-dungeons/gpu_frames/` with the barrow's interior
  material and the level's lights; occupants stand in as coloured capsules named by species (boss red, guard orange,
  lair purple, wanderer yellow), mission points as small cubes (key gold, lock red, lever cyan, reward amber, secret
  violet). One level, any eye: `-- --kind K --seed S --tier T --level L --eye x,y,z --look x,y,z`.
