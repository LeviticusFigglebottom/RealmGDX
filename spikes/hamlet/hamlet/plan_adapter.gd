class_name HamletPlanAdapter
extends RefCounted
## Swappable building planner + builder contract matching docs/COTTAGE_GRAMMAR.md §1:
##
##     plan_for(b: Dictionary, ctx: Dictionary) -> BuildingPlan
##     build(plan: BuildingPlan, world: VoxelVolume, origin: Vector3i, opts := {}) -> Dictionary
##
## b   = one `buildings[]` row of the SiteDescriptor (normalised by SiteSource): slot, type, role, lot
##       ([x0, z0, x1, z1] in world voxels), storeys, condition, burn, flags, owner, plan_rev, plan_seed,
##       style_culture, history, and optional `facing` ("north"|"south"|"east"|"west").
## ctx = {culture: String|int, biome: String, wealth: int (0..3) | String, era: String, generation: int,
##        roads?: [{from:[x,z], end:[x,z]}], centre?: [x,z], variety?: float,
##        (optional adapter helpers: palette?: VoxelPalette, tick_now?: int)}.
##
## `build(plan, world, origin, opts)` writes ONLY inside `plan.lot` (with origin = (lot_x0, ground_y, lot_z0),
## ground_y = first air voxel above solid terrain) and returns the docs/COTTAGE_GRAMMAR.md §1.3 dictionary:
##   {door_world_pos: Vector3i, door_facing: Vector3i, facing: StringName,
##    floors: [{y: int, walkable_cells_bbox: Rect2i}], stair_links: [{from: Vector3i, to: Vector3i}],
##    street: Vector3i, footprint: Rect2i, lot: Rect2i, hash: int, anchors: Dictionary, ...}
##
## Thread-safety contract:
##   `is_thread_safe()` defaults to `false` so custom adapters (e.g., mocks with mutable counters or stateful
##   bridges) run safely sequentially under `HamletStamper.stamp()`. Adapters whose `build()` writes only to
##   disjoint `(x, z)` lot columns and reads only immutable state (like `CottageAdapter`) override `is_thread_safe()`
##   to return `true` to opt into parallel lot realization.
##
## Palette remap for external adapters (such as `CottageGrammar`, which builds into `VoxelPalette.new(&"cottage")`):
##   Use `HamletPalette.build_remap(src_pal, dst_pal)` or `dst_pal.remap_volume(pf.vol, pf.pal)` before blitting
##   into the hamlet `VoxelVolume` so solid/sway/glow flags and material groups map 1-to-1 with zero corruption.

const CULTURE_ORDER := [&"hearthfolk", &"fjordfolk", &"imperial", &"clanfolk", &"fenfolk", &"steppe_riders",
		&"wellfolk", &"canopy_kin", &"hedgefolk", &"forgefolk", &"goblin_warren"]
const FACING_DIRS := {
	south = Vector3i(0, 0, 1),
	north = Vector3i(0, 0, -1),
	east = Vector3i(1, 0, 0),
	west = Vector3i(-1, 0, 0),
}


func plan_for(_b: Dictionary, _ctx: Dictionary) -> BuildingPlan:
	push_error("HamletPlanAdapter.plan_for is abstract")
	return null


func build(_plan: BuildingPlan, _world: VoxelVolume, _origin: Vector3i, _opts := {}) -> Dictionary:
	push_error("HamletPlanAdapter.build is abstract")
	return {}


## Override to return `true` only when `build()` is strictly thread-safe across disjoint lots.
func is_thread_safe() -> bool:
	return false


## A human-readable name for reports.
func label() -> String:
	return "abstract"


## Resolve lot facing matching CottageGrammar._facing (b.facing, else nearest road segment, else centre, else south).
static func facing_of(b: Dictionary, ctx: Dictionary) -> StringName:
	if b.has("facing") and str(b.facing) != "":
		var f := StringName(str(b.facing))
		if FACING_DIRS.has(f):
			return f
	var lot := lot_rect(b)
	var c := Vector2(lot.get_center())
	var best := Vector2.ZERO
	var bd := INF
	for r: Dictionary in ctx.get("roads", []):
		var a := Vector2(float(r.from[0]), float(r.from[1]))
		var e := Vector2(float(r.end[0]), float(r.end[1]))
		var q := Geometry2D.get_closest_point_to_segment(c, a, e)
		var d := c.distance_to(q)
		if d < bd:
			bd = d
			best = q - c
	if bd == INF and ctx.has("centre"):
		var ct: Array = ctx.centre
		best = Vector2(float(ct[0]), float(ct[1])) - c
	if best == Vector2.ZERO:
		return &"south"
	if absf(best.x) > absf(best.y):
		return &"east" if best.x > 0.0 else &"west"
	return &"south" if best.y > 0.0 else &"north"


static func lot_rect(b: Dictionary) -> Rect2i:
	var l: Array = b.get("lot", [0, 0, 224, 224])
	return Rect2i(int(l[0]), int(l[1]), int(l[2]) - int(l[0]), int(l[3]) - int(l[1]))


## Fallback ground footprint for adapters (like CottageGrammar) that omit optional `ground_footprint`.
static func resolve_ground_footprint(info: Dictionary) -> Rect2i:
	var gfp: Rect2i = info.get("ground_footprint", Rect2i())
	if gfp.size != Vector2i.ZERO:
		return gfp
	return info.get("footprint", Rect2i())


## Fallback door presence for adapters (like CottageGrammar) that omit optional `has_door`.
static func resolve_has_door(rec: Dictionary) -> bool:
	var info: Dictionary = rec.get("info", {})
	if info.is_empty():
		return false
	if info.has("has_door"):
		return bool(info.has_door)
	var t := String(rec.get("type", ""))
	if t == "well" or t == "wayside_shrine":
		return false
	var st: Dictionary = rec.get("state", {})
	if st.get("kind", &"standing") == &"cleared":
		return false
	return info.has("door_world_pos")


static func culture_id(c: Variant) -> StringName:
	if c is int:
		return CULTURE_ORDER[clampi(int(c), 0, CULTURE_ORDER.size() - 1)]
	var s := StringName(str(c))
	return s if s in CULTURE_ORDER else &"hearthfolk"


static func wealth_int(x: Variant) -> int:
	if x is String or x is StringName:
		var idx := [&"poor", &"common", &"wealthy", &"noble"].find(StringName(str(x)))
		return maxi(0, idx)
	return clampi(int(x), 0, 3)
