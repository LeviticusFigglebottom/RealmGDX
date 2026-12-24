# DG: how the parts fit together

Written before the code, so the parts can be built side by side. If a part must differ from this, it changes this file in the same commit and tells the others.

## Units
- **Earth cell:** 0.25 m cube, world-aligned: `Vector3i(floor(x*4), floor(y*4), floor(z*4))`. Integers, may be negative. Same grid as `VoxelTerrainField` (height units of 0.25 m), valid on Belorgard and on every region page.
- **Craft voxel:** 1/16 m, for houses and pieces, as the towns use.

## Files
| Part | Branch | Owns |
|---|---|---|
| earth (lead) | `claude/cloud-dg-earth` | `game/world/earth/*`, `game/scenes/valley/dg/valley_earth*.gd`, `data/ai/earth.json` |
| build | `claude/cloud-dg-build` | `game/scenes/valley/dg/valley_works*.gd`, `game/world/works/*`, `data/progression/works.json` |
| hamlet | `claude/cloud-dg-hamlet` | `game/scenes/valley/dg/valley_hamlet*.gd`, `data/ai/player_hamlet.json` |
| ways | `claude/cloud-dg-ways` | `game/scenes/valley/dg/earth_ways*.gd`, `data/ai/earth_ways.json` |

Shared files (`living_valley.gd`, `valley_world.gd`, `valley_session.gd`, `valley_economy_binding.gd`, CI lists, `docs/SAVES.md`) get small marked lines only (`# lane DG: ...`).

## ValleyEarth (node under LivingValley, `ValleyEarth.of(host)`)
```
signal earth_changed(slot: int, cells: Array[Vector3i], what: StringName)   # &"dug", &"filled"; slot -1 = the world
func solid(cell: Vector3i) -> bool            # base ground plus edits, and set blocks
func material(cell: Vector3i) -> int          # EarthMat id, 0 air
func ground_y(x: float, z: float) -> float    # top of the highest ground open to the sky, edits included (ValleyWorld.ground_y_at asks it)
func may_dig(slot: int, cell: Vector3i) -> Dictionary    # {ok, reason, deed}: ok with a deed = it can be done and is a crime
func dig(slot: int, cells: Array[Vector3i], tool: StringName) -> Dictionary   # {ok, dug, goods}
func set_block(slot: int, cell: Vector3i, mat: int) -> Dictionary
func open_between(a: Vector3, b: Vector3) -> bool   # a man can get from a to b through dug ground (bounded flood fill)
func dug_depth(x: float, z: float) -> float   # metres the ground there has been lowered, 0 where untouched
func add_guard(id: StringName, fn: Callable) -> void     # fn(slot, cell) -> {} or {ok, reason, deed}; other parts protect their own things
```
Saved in one chunk of the journey (`valley_earth`), edits only.

## ValleyWorks (node under LivingValley, `ValleyWorks.of(host)`)
```
signal work_built(slot: int, rec: Dictionary)
signal work_removed(slot: int, rec: Dictionary)
func works(slot: int) -> Array      # [{id, kind, x, y, z, yaw, mat, slot, tick}]   kind: wall, door, roof, hearth, fence, bed
func buildings(slot: int) -> Array  # [{id, centre: Vector3, half: Vector2, pieces: [id], roofed, door, hearth}] closed and roofed groups
```
A building is counted by geometry (walls closed round a floor, a door, a roof over it), never by a flag.

## ValleyHamlet (node under LivingValley, `ValleyHamlet.of(host)`)
Reads `ValleyWorks.buildings`; three buildings and a hearth make a place. Lane N's bought house counts as a building when it stands within the place.

## EarthWays (a ValleyLife provider; the ways part)
Asks the ground only through `EarthWaysEarth` (`earth_ways_earth.gd`). Work done by card goes in as the world's own (`dig(-1, ...)`): it passes no guard, because each way has its own consequences. The hand's own strokes count wherever a way looks at the ground: a run of the palisade falls when the earth under it is gone, a grave is a grave when it is deep enough, a hole is a cache when something is put in it.
Ditch water is this part's: `ValleyWorld.query_water_y` asks `EarthWaysDitch.water_y` first; `natural_water_y` is the river as the world was made. The digging layer need not add water of its own.
A cottage's matter (`ValleyMatterSite`) loses the cells of ground dug in its yard, here too.
The mine's fallen passage is the dungeons lane's: `EarthWaysHeap` only makes one press with a tool do the work of several of theirs.

## Rules all parts keep
Per player slot. RealmRng only. No nouns in core that belong to a theme: words come from `data/`. Work on worker threads is typed, captures no `self`, and reads no mesh back. Every check has a planted fault.
