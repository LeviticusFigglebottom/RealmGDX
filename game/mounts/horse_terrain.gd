class_name HorseTerrain
extends RefCounted
## What a horse needs to know about the ground (lane prod-mount): its height, the water over it and whether it is a
## road bed. The valley's version reads ValleyWorld (bridge decks included); tests subclass it with made-up ground.

## Where the stone bridge's deck is the ground, and not the river's bed under it (the landscape's own numbers).
const BRIDGE_X0 := ValleyLandscapeBuilder.BRIDGE_CENTER.x - ValleyLandscapeBuilder.BRIDGE_HALF_LEN
const BRIDGE_X1 := ValleyLandscapeBuilder.BRIDGE_CENTER.x + ValleyLandscapeBuilder.BRIDGE_HALF_LEN
const BRIDGE_Z0 := ValleyLandscapeBuilder.BRIDGE_CENTER.y - ValleyLandscapeBuilder.BRIDGE_HALF_W
const BRIDGE_Z1 := ValleyLandscapeBuilder.BRIDGE_CENTER.y + ValleyLandscapeBuilder.BRIDGE_HALF_W

var world: Object = null:
	set(v):
		world = v
		_valley = v as ValleyWorld
		_cached_ls = null
		_cached_reg = null
		_cached_vf = null
		_cached_d_river = PackedFloat32Array()
		_clear_move_sq = -1.0
var _valley: ValleyWorld = null      # `world`, when it is the valley: asked by its own type, without looking for each question

# Cached immutable landscape/region references (rebuilt only when _valley.landscape or _valley.region changes).
var _cached_ls: ValleyLandscapeBuilder = null
var _cached_vf: VoxelTerrainField = null
var _cached_d_river := PackedFloat32Array()
var _cached_reg: RegionPager = null
var _cached_reach_design: Object = null

# Per-step cached Belorgard fast-path state (populated by prepare_step(), cleared by finish_step()).
var _step_active := false
var _step_bel_ground := false
var _step_bel_water := false
var _step_bel_foot := false
var _step_clear_vf: VoxelTerrainField = null   # non-null when every point within clear_r of pos is proven dry/clear Belorgard ground
var _step_vf: VoxelTerrainField = null
var _step_d_river := PackedFloat32Array()
var _step_no_ice := false
var _step_no_earth := false
var _step_no_ditch := false
var _step_decks := false
var _sdx0 := 0.0
var _sdx1 := 0.0
var _sdz0 := 0.0
var _sdz1 := 0.0
var _step_has_reach := false
var _srx0 := 0.0
var _srx1 := 0.0
var _srz0 := 0.0
var _srz1 := 0.0
var _wb_x0 := -254.0
var _wb_x1 := 254.0
var _wb_z0 := -254.0
var _wb_z1 := 254.0
var _clear_cx := 0.0
var _clear_cz := 0.0
var _clear_move_sq := -1.0
var _clear_for_r := 0.0
var _clear_earth_ver := -1


func _init(p_world: Object = null) -> void:
	world = p_world


func _sync_valley_cache() -> void:
	var ls := _valley.landscape
	if ls != _cached_ls:
		_cached_ls = ls
		_clear_move_sq = -1.0
		if ls != null:
			_cached_vf = ls.voxel_field
			_cached_d_river = _cached_vf.d_river if _cached_vf != null else PackedFloat32Array()
			_step_decks = ls._has_decks
			_sdx0 = ls._decks_x0
			_sdx1 = ls._decks_x1
			_sdz0 = ls._decks_z0
			_sdz1 = ls._decks_z1
		else:
			_cached_vf = null
			_cached_d_river = PackedFloat32Array()
			_step_decks = false
	var b := _valley.world_bounds
	_wb_x0 = b.position.x + 2.0
	_wb_x1 = b.end.x - 2.0
	_wb_z0 = b.position.y + 2.0
	_wb_z1 = b.end.y - 2.0
	var reg := _valley.region
	if reg != _cached_reg or (reg != null and reg.design != _cached_reach_design):
		_cached_reg = reg
		_clear_move_sq = -1.0
		if reg != null:
			if reg._bel_reach_design != reg.design:
				reg._sync_bel_reach()
			_cached_reach_design = reg.design
			_step_has_reach = reg._has_bel_reach
			_srx0 = reg._bel_reach_x0
			_srx1 = reg._bel_reach_x1
			_srz0 = reg._bel_reach_z0
			_srz1 = reg._bel_reach_z1
		else:
			_cached_reach_design = null
			_step_has_reach = false


## Snapshots ValleyWorld invariants once at the start of a horse physics step so 15+ terrain queries share one check.
## When `(px, pz)` lies > `clear_r` m clear of Belorgard's borders, bridge, jetty decks, upper reach, and river
## (`_river_off`), sets `_step_clear_vf` for direct zero-branch surface lookups.
func prepare_step(px := INF, pz := INF, clear_r := 18.0) -> void:
	if _valley == null or not is_instance_valid(_valley):
		_step_active = false
		_step_clear_vf = null
		return
	if _valley.landscape != _cached_ls or _valley.region != _cached_reg or (_cached_reg != null and _cached_reg.design != _cached_reach_design):
		_sync_valley_cache()
	_step_active = true
	_step_no_ice = _valley.ice == null or _valley.ice._top.is_empty()
	var el: EarthLedger = _valley.earth.ledger if _valley.earth != null else null
	var ever := el._top_ver if el != null else 0
	_step_no_earth = el == null or not el._has_tops
	_step_no_ditch = not _valley._ditch_active
	_step_vf = _cached_vf
	_step_d_river = _cached_d_river
	_step_bel_ground = _step_no_ice and _step_no_earth and _step_vf != null
	_step_bel_water = _step_no_ice and _step_no_ditch and not _step_d_river.is_empty()
	_step_bel_foot = _step_bel_ground and _step_no_ditch
	if _step_no_ice and _step_no_ditch and _step_vf != null and not _step_d_river.is_empty():
		if _clear_move_sq > 0.0 and clear_r <= _clear_for_r and ever == _clear_earth_ver:
			var cdx := px - _clear_cx
			var cdz := pz - _clear_cz
			if cdx * cdx + cdz * cdz <= _clear_move_sq:
				_step_clear_vf = _step_vf
				return
		_step_clear_vf = null
		if px >= -254.0 + clear_r and px < 254.0 - clear_r and pz >= -254.0 + clear_r and pz < 254.0 - clear_r:
			var m_edge := minf(minf(px + 254.0, 254.0 - px), minf(pz + 254.0, 254.0 - pz))
			var m_br := maxf(maxf(BRIDGE_X0 - px, px - BRIDGE_X1), maxf(BRIDGE_Z0 - pz, pz - BRIDGE_Z1))
			var m_dk := maxf(maxf(_sdx0 - px, px - _sdx1), maxf(_sdz0 - pz, pz - _sdz1)) if _step_decks else INF
			var m_rc := maxf(maxf(_srx0 - px, px - _srx1), maxf(_srz0 - pz, pz - _srz1)) if _step_has_reach else INF
			var m_rv := _step_d_river[int(pz + 256.0) * 513 + int(px + 256.0)] - 3.5
			if m_rv > clear_r:
				m_rv = _river_off(_cached_ls, px, pz)
			var m_ea := INF if _step_no_earth else el.clearance_from(px, pz, clear_r)
			var m_all := minf(minf(minf(m_edge, m_br), minf(m_dk, m_rc)), minf(m_rv, m_ea))
			if m_all > clear_r:
				_step_clear_vf = _step_vf
				var slack := m_all - clear_r - 1.0
				if slack > 0.5:
					_clear_cx = px
					_clear_cz = pz
					_clear_move_sq = slack * slack
					_clear_for_r = clear_r
					_clear_earth_ver = ever
	else:
		_step_clear_vf = null


## How far from (x, z) the river's water cannot be, at least. The field's own `d_river` does not tell that: it knows the river to
## 18 m off its edge and says 60 beyond, and since the river widens its number may fall by more than a metre on a metre's way.
static func _river_off(ls: ValleyLandscapeBuilder, x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := INF
	for i in ls.river_spline.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ls.river_spline[i], ls.river_spline[i + 1])) - maxf(ls.river_widths[i], ls.river_widths[i + 1]))
	return best - 1.5


func finish_step() -> void:
	_step_active = false
	_step_bel_ground = false
	_step_bel_water = false
	_step_bel_foot = false
	_step_clear_vf = null
	_step_vf = null


## Walkable ground height at (x, z) in metres.
func ground_y(x: float, z: float) -> float:
	if _step_active:
		if _step_bel_ground and x >= -256.0 and x < 256.0 and z >= -256.0 and z < 256.0:
			if (x < BRIDGE_X0 or x > BRIDGE_X1 or z < BRIDGE_Z0 or z > BRIDGE_Z1) and (not _step_decks or x < _sdx0 or x >= _sdx1 or z < _sdz0 or z >= _sdz1):
				return _step_vf.surface_at(x, z)
		return _valley.stand_y_at(x, z)
	if _valley != null and is_instance_valid(_valley):
		if x >= -256.0 and x < 256.0 and z >= -256.0 and z < 256.0 and (_valley.ice == null or _valley.ice._top.is_empty()) and (_valley.earth == null or _valley.earth.ledger.clear_at(x, z)):
			var ls := _valley.landscape
			if ls != null and ls.voxel_field != null and (x < BRIDGE_X0 or x > BRIDGE_X1 or z < BRIDGE_Z0 or z > BRIDGE_Z1) and (not ls._has_decks or x < ls._decks_x0 or x >= ls._decks_x1 or z < ls._decks_z0 or z >= ls._decks_z1):
				return ls.voxel_field.surface_at(x, z)
		return _valley.stand_y_at(x, z)          # (ice bears her too: cloud SK magic)
	if world != null and world.has_method(&"stand_y_at"):
		return float(world.call(&"stand_y_at", x, z))          # (ice bears her too: cloud SK magic)
	if world != null and world.has_method(&"ground_y_at"):
		return float(world.call(&"ground_y_at", x, z))
	return 0.0


## The water surface over `p`, or -INF where there is none.
func water_y(p: Vector3) -> float:
	if _step_active:
		var wx := p.x
		var wz := p.z
		if _step_bel_water and wx >= -256.0 and wx < 256.0 and wz >= -256.0 and wz < 256.0:
			if (not _step_has_reach or wx < _srx0 or wx >= _srx1 or wz < _srz0 or wz >= _srz1) and _step_d_river[int(wz + 256.0) * 513 + int(wx + 256.0)] > 3.5:
				return -INF
		return _valley.query_water_y(p)
	if _valley != null and is_instance_valid(_valley):
		var wx2 := p.x
		var wz2 := p.z
		if wx2 >= -256.0 and wx2 < 256.0 and wz2 >= -256.0 and wz2 < 256.0 and not _valley._ditch_active and (_valley.ice == null or _valley.ice._top.is_empty()):
			var reg := _valley.region
			if reg == null or (reg._bel_reach_design == reg.design and (not reg._has_bel_reach or wx2 < reg._bel_reach_x0 or wx2 >= reg._bel_reach_x1 or wz2 < reg._bel_reach_z0 or wz2 >= reg._bel_reach_z1)):
				var ls := _valley.landscape
				if ls != null and ls.voxel_field != null and not ls.voxel_field.d_river.is_empty():
					if ls.voxel_field.d_river[int(wz2 + 256.0) * 513 + int(wx2 + 256.0)] > 3.5:
						return -INF
		return _valley.query_water_y(p)
	if world != null and world.has_method(&"query_water_y"):
		return float(world.call(&"query_water_y", p))
	return -INF


## Water height query avoiding Vector3 allocation on the dry Belorgard fast path (delegates to water_y for subclasses).
func water_y_xyz(x: float, y: float, z: float) -> float:
	if _step_active:
		if _step_bel_water and x >= -256.0 and x < 256.0 and z >= -256.0 and z < 256.0:
			if (not _step_has_reach or x < _srx0 or x >= _srx1 or z < _srz0 or z >= _srz1) and _step_d_river[int(z + 256.0) * 513 + int(x + 256.0)] > 3.5:
				return -INF
		return _valley.query_water_y(Vector3(x, y, z))
	return water_y(Vector3(x, y, z))


## Combined ground + water height where a horse's hooves sit at (x, z), avoiding Vector3 allocation on dry Belorgard ground.
func foot_y(x: float, z: float, swim_draft_m: float) -> float:
	if _step_active:
		if _step_bel_foot and x >= -256.0 and x < 256.0 and z >= -256.0 and z < 256.0:
			var g := _step_vf.surface_at(x, z) if ((x < BRIDGE_X0 or x > BRIDGE_X1 or z < BRIDGE_Z0 or z > BRIDGE_Z1) and (not _step_decks or x < _sdx0 or x >= _sdx1 or z < _sdz0 or z >= _sdz1)) else _valley.landscape.ground_y_at(x, z)
			if _step_bel_water and (not _step_has_reach or x < _srx0 or x >= _srx1 or z < _srz0 or z >= _srz1) and _step_d_river[int(z + 256.0) * 513 + int(x + 256.0)] > 3.5:
				return g
			var w := _valley.query_water_y(Vector3(x, g, z))
			return maxf(g, w - swim_draft_m) if is_finite(w) else g
	elif _valley != null and is_instance_valid(_valley):
		if x >= -256.0 and x < 256.0 and z >= -256.0 and z < 256.0 and not _valley._ditch_active and (_valley.ice == null or _valley.ice._top.is_empty()) and (_valley.earth == null or _valley.earth.ledger.clear_at(x, z)):
			var ls := _valley.landscape
			if ls != null and ls.voxel_field != null:
				var vf := ls.voxel_field
				var g2: float
				if (x < BRIDGE_X0 or x > BRIDGE_X1 or z < BRIDGE_Z0 or z > BRIDGE_Z1) and (not ls._has_decks or x < ls._decks_x0 or x >= ls._decks_x1 or z < ls._decks_z0 or z >= ls._decks_z1):
					g2 = vf.surface_at(x, z)
				else:
					g2 = ls.ground_y_at(x, z)
				var reg := _valley.region
				if (reg == null or (reg._bel_reach_design == reg.design and (not reg._has_bel_reach or x < reg._bel_reach_x0 or x >= reg._bel_reach_x1 or z < reg._bel_reach_z0 or z >= reg._bel_reach_z1))) and not vf.d_river.is_empty() and vf.d_river[int(z + 256.0) * 513 + int(x + 256.0)] > 3.5:
					return g2
				var w2 := _valley.query_water_y(Vector3(x, g2, z))
				return maxf(g2, w2 - swim_draft_m) if is_finite(w2) else g2
	var g3 := ground_y(x, z)
	var w3 := water_y(Vector3(x, g3, z))
	return maxf(g3, w3 - swim_draft_m) if is_finite(w3) else g3


## Where a beast stands that is `half` metres long before and behind her middle: (the height under her middle, her pitch in rad, up is +),
## of the ground all along under her. A road climbs in steps of a quarter of a metre: asked under her middle alone each of them threw
## her and her rider up in a twentieth of a second. `h`: (x, z) -> height.
const UNDER := 7                   # places, the middle one under her middle (known already where her height is asked)
const UNDER_FAR := 3               # ... of a beast nobody looks at from near
const UNDER_MOST := 0.6            # m from the ground under her middle: a hole or a wall's top under one end is not where she stands
const UNDER_STEEP := 0.58          # ... or what a slope of 30 degrees makes at that place, if it is more: a steep hill under her long stride at
                                   # the gallop was cut off for a wall, and she lagged behind her own hill


## How far before and behind her middle the ground bears her at `speed`: her legs take up what is shorter than her stride, and at the
## gallop that is twice as long as she is.
static func under(half: float, speed: float) -> float:
	return half + 0.1 * absf(speed)


static func stance(h: Callable, x: float, z: float, yaw: float, half: float, places := UNDER) -> Vector2:
	var mid := float(h.call(x, z))
	var sum := 0.0
	var turn := 0.0
	var long := 0.0
	for i in places:
		var s := half * (2.0 * float(i) / float(places - 1) - 1.0)
		var most := maxf(UNDER_MOST, absf(s) * UNDER_STEEP)
		var g := mid if s == 0.0 else clampf(float(h.call(x + sin(yaw) * s, z + cos(yaw) * s)), mid - most, mid + most)
		sum += g
		turn += g * s
		long += s * s
	return Vector2(sum / float(places), atan(turn / long))


## How the water runs at `p` (m/s, flat); ZERO where it stands.
func current(p: Vector3) -> Vector3:
	if _valley != null and is_instance_valid(_valley):
		return _valley.river_current(p)
	return world.call(&"river_current", p) as Vector3 if world != null and world.has_method(&"river_current") else Vector3.ZERO


## Why a ridden horse will not swim the water at `p`: &"deep" (nothing said for it: she keeps to where she can stand), &"wide"
## or &"flood"; &"" she will.
func swims(p: Vector3) -> StringName:
	if _valley != null and is_instance_valid(_valley):
		return _valley.horse_swims(p)
	return world.call(&"horse_swims", p) as StringName if world != null and world.has_method(&"horse_swims") else &"deep"


## lane DG: true where hands have dug the ground away: she gets out over a ledge there, as out of water.
func dug(x: float, z: float) -> bool:
	if _step_active:
		return false if _step_no_earth else _valley.earth.dug_depth(x, z) > 0.2
	if _valley != null and is_instance_valid(_valley):
		return _valley.earth != null and is_instance_valid(_valley.earth) and _valley.earth.ledger._has_tops and _valley.earth.dug_depth(x, z) > 0.2
	var e: Variant = world.get(&"earth") if world != null else null
	return e is ValleyEarth and is_instance_valid(e) and (e as ValleyEarth).dug_depth(x, z) > 0.2


## True where rock stands over the ground (RockBody): `ground_y` is the ground beneath it.
func rock(x: float, z: float) -> bool:
	return world != null and world.has_method(&"rock_at") and bool(world.call(&"rock_at", x, z))


## True on a road bed (VoxelTerrainField.road_edge_at <= 0: inside the road's edge).
func on_road(x: float, z: float) -> bool:
	if _step_active:
		if _step_vf != null and x >= -256.0 and x < 256.0 and z >= -256.0 and z < 256.0:
			return _step_vf.road_edge_at(x, z) <= 0.0
		return _valley.road_edge_at(x, z) <= 0.0
	if _valley != null and is_instance_valid(_valley):
		if x >= -256.0 and x < 256.0 and z >= -256.0 and z < 256.0 and _valley.landscape != null and _valley.landscape.voxel_field != null:
			return _valley.landscape.voxel_field.road_edge_at(x, z) <= 0.0
		return _valley.road_edge_at(x, z) <= 0.0
	if world == null:
		return false
	if world.has_method(&"road_edge_at"):            # ValleyWorld: the field of the page under (x, z)
		return float(world.call(&"road_edge_at", x, z)) <= 0.0
	var ls: Variant = world.get(&"landscape")
	if ls == null:
		return false
	var f: Variant = (ls as Object).get(&"voxel_field")
	if f == null:
		return false
	return float((f as Object).call(&"road_edge_at", x, z)) <= 0.0


## Inside the playable ground (a horse never leaves the valley's basin).
func inside(x: float, z: float) -> bool:
	if _step_active:
		return x >= _wb_x0 and x < _wb_x1 and z >= _wb_z0 and z < _wb_z1
	if _valley != null and is_instance_valid(_valley):
		var b := _valley.world_bounds
		return x >= b.position.x + 2.0 and x < b.end.x - 2.0 and z >= b.position.y + 2.0 and z < b.end.y - 2.0
	if world == null:
		return true
	var b2: Variant = world.get(&"world_bounds")
	return not (b2 is Rect2) or (b2 as Rect2).grow(-2.0).has_point(Vector2(x, z))
