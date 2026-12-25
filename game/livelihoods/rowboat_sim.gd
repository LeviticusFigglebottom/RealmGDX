class_name RowboatSim
extends RefCounted
## M11 Voxel Rowboat Builder & Buoyancy/Rowing Simulation (GAME_PLAN §6 M11, GAPS G-9).
## Integrates directly with `SwimController.WaterField` / `VoxelLiquid` and `VoxelVolume`/`VoxelPalette`.
## Supports left/right oar torque, current drift, hull integrity, cargo weight capacity,
## dock mooring, over-capacity sinking, and multi-slot rower + passenger seating with ZERO singletons!

signal boat_sunk(boat_id: int, reason: String, evacuated_slots: Array)
signal boat_moored(boat_id: int, dock_id: String)

const SCHEMA_VERSION := 1
const VOX := 1.0 / 16.0
const PERSON_MASS_KG := 75.0
const DEFAULT_MAX_CARGO_KG := 160.0
const DEFAULT_HULL_MAX := 100.0
const MAX_PASSENGERS := 2

const OAR_THRUST := 3.8           # m/s^2 forward acceleration at full equal stroke
const OAR_TORQUE := 1.85          # rad/s^2 yaw acceleration from differential oar stroke
const FORWARD_DRAG := 1.45        # hydrodynamic drag along keel
const LATERAL_DRAG := 5.20        # keel resists sideways slip
const ANGULAR_DRAG := 2.80
const BUOYANCY_K := 14.0
const WATER_DRAG_Y := 6.0
const BEACH_DRAG := 9.5

var _boats: Dictionary = {}       # boat_id (int) -> boat Dictionary
var _slot_boat: Dictionary = {}   # valid player_slot (int) -> boat_id (int)


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION


static func _finite_float(v: Variant, fallback: float) -> float:
	if (v is bool) or not (v is float or v is int):
		return fallback
	var fv := float(v)
	return fv if is_finite(fv) else fallback


# ==============================================================================
# Voxel Rowboat Builder (Zero Floating Voxels, Realm VoxelPalette Authentic)
# ==============================================================================

## Builds a standalone `VoxelVolume` containing a clinker-built wooden rowboat with
## curved bow, transom stern, 2 slatted thwarts, iron oarlocks, and mounted wooden oars.
## Local grid: length along Z (36 vox = 2.25m), beam along X (18 vox = 1.125m), height Y (12 vox).
static func build_rowboat_volume(hull_style: StringName = &"oak", with_oars: bool = true) -> Dictionary:
	var pal := VoxelPalette.new(&"town")
	var sz := Vector3i(32, 16, 44) # Extra X margin for out-swept oars
	var vol := VoxelVolume.new()
	vol.create(sz)
	pal.apply_to(vol)
	var origin := Vector3i(16, 1, 22) # Center keel base at (16, 1, 22)
	var counts := stamp_rowboat_into_volume(vol, pal, origin, hull_style, with_oars)
	vol.bake_sky()
	var mesh := vol.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), VOX, Vector3.ZERO)
	return {
		"ok": true,
		"volume": vol,
		"palette": pal,
		"mesh": mesh,
		"size": sz,
		"origin": origin,
		"live_voxels": int(counts["live_voxels"]),
		"voxel_hash": _hash_volume(vol),
	}


## Stamps the grounded clinker rowboat centered at `origin` (keel bottom at origin.y, length along Z).
## Every single voxel connects cleanly to the hull (zero floating detached voxels).
static func stamp_rowboat_into_volume(
	vol: VoxelVolume,
	pal: VoxelPalette,
	origin: Vector3i,
	hull_style: StringName = &"oak",
	with_oars: bool = true
) -> Dictionary:
	var wood_g := hull_style if pal.groups.has(hull_style) else &"oak"
	var plank_g := &"plank" if pal.groups.has(&"plank") else wood_g
	var trim_g := &"doak" if pal.groups.has(&"doak") else wood_g
	var iron_g := &"iron" if pal.groups.has(&"iron") else wood_g
	var rope_g := &"rope" if pal.groups.has(&"rope") else plank_g

	var sz := vol.get_size()
	var written := 0

	# Hull spans dz in [-17..+17] (length 35 vox = 2.19m); +Z is tapered bow, -Z is flat transom stern
	for dz in range(-17, 18):
		var half_w := _hull_half_width(dz)
		var y_keel := 0
		if dz >= 14:
			y_keel = 1 # Gentle bow forefoot rise
		if dz >= 16:
			y_keel = 2
		var gunwale_y := 6 + (1 if dz >= 13 or dz <= -15 else 0)

		for dx in range(-half_w, half_w + 1):
			var ax := absi(dx)
			var vx := origin.x + dx
			var vz := origin.z + dz
			if vx < 0 or vz < 0 or vx >= sz.x or vz >= sz.z:
				continue

			# Keel & bottom floor planks
			var floor_y := y_keel
			if ax >= half_w - 1 and half_w >= 4:
				floor_y = y_keel + 1 # Curved bilge chine
			for y in range(floor_y, floor_y + 2):
				var vy := origin.y + y
				if vy >= 0 and vy < sz.y:
					var g := trim_g if (ax == 0 and y == y_keel) else plank_g
					vol.set_voxel(vx, vy, vz, pal.pick(g, vx, vy, vz))
					written += 1

			# Hull side walls & bow/stern shell
			var is_shell := (ax >= half_w - 1) or (dz <= -16) or (dz >= 15)
			if is_shell:
				for y in range(floor_y + 1, gunwale_y + 1):
					var vy := origin.y + y
					if vy >= 0 and vy < sz.y:
						var g := trim_g if y == gunwale_y else (wood_g if (y % 2 == 0) else plank_g)
						vol.set_voxel(vx, vy, vz, pal.pick(g, vx, vy, vz))
						written += 1

	# Bow stempost & mooring painter rope coil at bow (+16/+17)
	for y in range(2, 9):
		_safe_set(vol, sz, origin.x, origin.y + y, origin.z + 17, pal.pick(trim_g, 0, y, 17))
		written += 1
	for dx in range(-1, 2):
		_safe_set(vol, sz, origin.x + dx, origin.y + 7, origin.z + 15, pal.pick(rope_g, dx, 7, 15))
		written += 1

	# Two internal thwarts (rower bench at dz = -1..+2, passenger bench at dz = -11..-8)
	for bench_z_range: Array in [[-1, 2], [-11, -8]]:
		for dz in range(int(bench_z_range[0]), int(bench_z_range[1]) + 1):
			var hw := _hull_half_width(dz) - 1
			for dx in range(-hw, hw + 1):
				var vx := origin.x + dx
				var vy := origin.y + 4
				var vz := origin.z + dz
				_safe_set(vol, sz, vx, vy, vz, pal.pick(plank_g, vx, vy, vz))
				written += 1

	# Iron oarlocks on port (-X) and starboard (+X) gunwales at dz = 3
	var lock_dz := 3
	var lock_hw := _hull_half_width(lock_dz)
	for side: int in [-1, 1]:
		var lx := origin.x + side * lock_hw
		_safe_set(vol, sz, lx, origin.y + 7, origin.z + lock_dz, pal.pick(iron_g, lx, 7, lock_dz))
		written += 1
		if with_oars:
			# Mounted oar shaft passing cleanly through the oarlock (strictly 6-connected voxel-by-voxel)
			# Inner loom inside boat -> oarlock -> outer blade angled slightly aft
			var prev_ox := lx + side * (-3)
			var prev_oy := origin.y + 7
			var prev_oz := origin.z + lock_dz - int(floor(-3.0 * 0.45))
			for step_i in range(-3, 8):
				var ox := lx + side * step_i
				var oz := origin.z + lock_dz - int(floor(float(step_i) * 0.45))
				var oy := origin.y + 7 - (1 if step_i >= 5 else 0)
				if step_i > -3:
					# Bridge one axis at a time (X -> Z -> Y) for guaranteed 6-connectivity
					if ox != prev_ox:
						_safe_set(vol, sz, ox, prev_oy, prev_oz, pal.pick(plank_g, ox, prev_oy, prev_oz))
						written += 1
					if oz != prev_oz:
						_safe_set(vol, sz, ox, prev_oy, oz, pal.pick(plank_g, ox, prev_oy, oz))
						written += 1
				_safe_set(vol, sz, ox, oy, oz, pal.pick(plank_g, ox, oy, oz))
				written += 1
				prev_ox = ox
				prev_oy = oy
				prev_oz = oz
			# Wider oar blade attached directly to tip (ox = lx + side*7, oy = origin.y + 6, oz = origin.z + lock_dz - 3)
			var bx := lx + side * 7
			var bz := origin.z + lock_dz - 3
			_safe_set(vol, sz, bx, origin.y + 5, bz, pal.pick(wood_g, bx, 5, bz))
			_safe_set(vol, sz, bx + side, origin.y + 6, bz, pal.pick(wood_g, bx + side, 6, bz))
			_safe_set(vol, sz, bx + side, origin.y + 5, bz, pal.pick(wood_g, bx + side, 5, bz))
			written += 3

	var live := _count_nonzero_in_box(vol, origin + Vector3i(-16, 0, -18), origin + Vector3i(16, 10, 18))
	return {"written": written, "live_voxels": live}


static func _hull_half_width(dz: int) -> int:
	if dz >= 17:
		return 1
	if dz >= 15:
		return 2
	if dz >= 13:
		return 3
	if dz >= 10:
		return 5
	if dz >= 7:
		return 6
	if dz <= -16:
		return 4
	if dz <= -13:
		return 5
	if dz <= -10:
		return 6
	return 7


static func _safe_set(vol: VoxelVolume, sz: Vector3i, x: int, y: int, z: int, v: int) -> void:
	if x >= 0 and y >= 0 and z >= 0 and x < sz.x and y < sz.y and z < sz.z:
		vol.set_voxel(x, y, z, v)


static func _count_nonzero_in_box(vol: VoxelVolume, lo: Vector3i, hi: Vector3i) -> int:
	var sz := vol.get_size()
	var n := 0
	for z in range(maxi(0, lo.z), mini(sz.z, hi.z + 1)):
		for y in range(maxi(0, lo.y), mini(sz.y, hi.y + 1)):
			for x in range(maxi(0, lo.x), mini(sz.x, hi.x + 1)):
				if vol.get_voxel(x, y, z) != 0:
					n += 1
	return n


static func _hash_volume(vol: VoxelVolume) -> String:
	var sz := vol.get_size()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var row := PackedByteArray()
	row.resize(sz.x)
	for z in sz.z:
		for y in sz.y:
			for x in sz.x:
				row[x] = vol.get_voxel(x, y, z) & 0xFF
			ctx.update(row)
	return ctx.finish().hex_encode()


# ==============================================================================
# Multi-Slot Boat Lifecycle, Cargo, Mooring & Physics
# ==============================================================================

func spawn_boat(
	boat_id: int,
	owner_slot: int,
	pos: Vector3,
	yaw: float = 0.0,
	boat_name: String = "River Skiff",
	max_cargo_kg: float = DEFAULT_MAX_CARGO_KG,
	hull_max: float = DEFAULT_HULL_MAX
) -> Dictionary:
	if boat_id <= 0:
		return {"ok": false, "error": "invalid_boat_id"}
	if not is_valid_slot(owner_slot):
		return {"ok": false, "error": "invalid_slot"}
	if not pos.is_finite() or not is_finite(yaw):
		return {"ok": false, "error": "non_finite_transform"}
	if _boats.has(boat_id):
		return {"ok": false, "error": "boat_exists"}
	var cap := maxf(20.0, _finite_float(max_cargo_kg, DEFAULT_MAX_CARGO_KG))
	var hmax := maxf(20.0, _finite_float(hull_max, DEFAULT_HULL_MAX))
	var b := {
		"boat_id": boat_id,
		"owner_slot": owner_slot,
		"name": boat_name,
		"pos": pos,
		"vel": Vector3.ZERO,
		"yaw": yaw,
		"yaw_vel": 0.0,
		"water_y": -INF,
		"floating": false,
		"beached": false,
		"sunk": false,
		"sink_reason": "",
		"hull": hmax,
		"hull_max": hmax,
		"flood_level": 0.0,
		"max_cargo_kg": cap,
		"cargo": {},              # item_id (String) -> weight_kg (float)
		"cargo_kg": 0.0,
		"rower_slot": -1,
		"passenger_slots": [],    # Array[int]
		"moored": false,
		"dock_id": "",
		"dock_pos": Vector3.ZERO,
		"distance_rowed_m": 0.0,
	}
	_boats[boat_id] = b
	return {"ok": true, "boat": state_of_boat(boat_id)}


func has_boat(boat_id: int) -> bool:
	return _boats.has(boat_id)


func boat_ids() -> Array[int]:
	var out: Array[int] = []
	for k in _boats.keys():
		out.append(int(k))
	out.sort()
	return out


func boat_of_slot(player_slot: int) -> int:
	return int(_slot_boat.get(player_slot, -1))


func state_of_boat(boat_id: int) -> Dictionary:
	if not _boats.has(boat_id):
		return {}
	return (_boats[boat_id] as Dictionary).duplicate(true)


func board_boat(boat_id: int, player_slot: int, role: StringName = &"rower") -> Dictionary:
	if not _boats.has(boat_id):
		return {"ok": false, "error": "unknown_boat"}
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slot_boat.has(player_slot):
		return {"ok": false, "error": "slot_already_aboard"}
	var b: Dictionary = _boats[boat_id]
	if bool(b["sunk"]):
		return {"ok": false, "error": "boat_sunk"}
	if role == &"rower":
		if int(b["rower_slot"]) >= 0:
			return {"ok": false, "error": "rower_seat_occupied"}
		b["rower_slot"] = player_slot
	else:
		var pax: Array = b["passenger_slots"]
		if pax.size() >= MAX_PASSENGERS:
			return {"ok": false, "error": "passenger_seats_full"}
		pax.append(player_slot)
	_slot_boat[player_slot] = boat_id
	return {"ok": true, "boat_id": boat_id, "slot": player_slot, "role": String(role)}


func disembark_boat(boat_id: int, player_slot: int) -> Dictionary:
	if not _boats.has(boat_id):
		return {"ok": false, "error": "unknown_boat"}
	var b: Dictionary = _boats[boat_id]
	var removed := false
	if int(b["rower_slot"]) == player_slot:
		b["rower_slot"] = -1
		removed = true
	else:
		var pax: Array = b["passenger_slots"]
		var idx := pax.find(player_slot)
		if idx >= 0:
			pax.remove_at(idx)
			removed = true
	if not removed:
		return {"ok": false, "error": "slot_not_aboard"}
	_slot_boat.erase(player_slot)
	return {"ok": true, "boat_id": boat_id, "slot": player_slot}


func load_cargo(boat_id: int, item_id: String, weight_kg: float) -> Dictionary:
	if not _boats.has(boat_id):
		return {"ok": false, "error": "unknown_boat"}
	var iid := item_id.strip_edges()
	var w := _finite_float(weight_kg, -1.0)
	if iid == "" or w <= 0.0:
		return {"ok": false, "error": "invalid_cargo"}
	var b: Dictionary = _boats[boat_id]
	if bool(b["sunk"]):
		return {"ok": false, "error": "boat_sunk"}
	var cargo: Dictionary = b["cargo"]
	cargo[iid] = float(cargo.get(iid, 0.0)) + w
	b["cargo_kg"] = _sum_cargo(cargo)
	return {"ok": true, "cargo_kg": float(b["cargo_kg"]), "max_cargo_kg": float(b["max_cargo_kg"]), "overloaded": float(b["cargo_kg"]) > float(b["max_cargo_kg"])}


func unload_cargo(boat_id: int, item_id: String) -> Dictionary:
	if not _boats.has(boat_id):
		return {"ok": false, "error": "unknown_boat"}
	var b: Dictionary = _boats[boat_id]
	var cargo: Dictionary = b["cargo"]
	if not cargo.has(item_id):
		return {"ok": false, "error": "cargo_not_found"}
	var removed_w := float(cargo[item_id])
	cargo.erase(item_id)
	b["cargo_kg"] = _sum_cargo(cargo)
	return {"ok": true, "removed_kg": removed_w, "cargo_kg": float(b["cargo_kg"])}


func moor_boat(boat_id: int, dock_id: String, dock_pos: Vector3) -> Dictionary:
	if not _boats.has(boat_id):
		return {"ok": false, "error": "unknown_boat"}
	if not dock_pos.is_finite() or dock_id.strip_edges() == "":
		return {"ok": false, "error": "invalid_dock"}
	var b: Dictionary = _boats[boat_id]
	if bool(b["sunk"]):
		return {"ok": false, "error": "boat_sunk"}
	b["moored"] = true
	b["dock_id"] = dock_id.strip_edges()
	b["dock_pos"] = dock_pos
	b["pos"] = Vector3(dock_pos.x, float((b["pos"] as Vector3).y), dock_pos.z)
	b["vel"] = Vector3.ZERO
	b["yaw_vel"] = 0.0
	boat_moored.emit(boat_id, String(b["dock_id"]))
	return {"ok": true, "moored": true, "dock_id": String(b["dock_id"])}


func unmoor_boat(boat_id: int) -> Dictionary:
	if not _boats.has(boat_id):
		return {"ok": false, "error": "unknown_boat"}
	var b: Dictionary = _boats[boat_id]
	b["moored"] = false
	b["dock_id"] = ""
	return {"ok": true, "moored": false}


func damage_hull(boat_id: int, amount: float) -> Dictionary:
	if not _boats.has(boat_id):
		return {"ok": false, "error": "unknown_boat"}
	var dmg := maxf(0.0, _finite_float(amount, 0.0))
	var b: Dictionary = _boats[boat_id]
	b["hull"] = clampf(float(b["hull"]) - dmg, 0.0, float(b["hull_max"]))
	return {"ok": true, "hull": float(b["hull"]), "hull_max": float(b["hull_max"])}


func repair_hull(boat_id: int, amount: float) -> Dictionary:
	if not _boats.has(boat_id):
		return {"ok": false, "error": "unknown_boat"}
	var rep := maxf(0.0, _finite_float(amount, 0.0))
	var b: Dictionary = _boats[boat_id]
	b["hull"] = clampf(float(b["hull"]) + rep, 0.0, float(b["hull_max"]))
	if float(b["hull"]) > 15.0:
		b["flood_level"] = maxf(0.0, float(b["flood_level"]) - rep * 0.015)
	return {"ok": true, "hull": float(b["hull"]), "flood_level": float(b["flood_level"])}


## Deterministic fixed-step boat physics over `SwimController.WaterField` (or custom `water_query`).
## `left_oar`, `right_oar` in [-1.0, +1.0]: equal positive drives straight forward; left > right turns starboard (+yaw).
func step_boat(
	boat_id: int,
	dt: float,
	left_oar: float,
	right_oar: float,
	water_field: SwimController.WaterField = null,
	current_xz: Vector2 = Vector2.ZERO,
	water_query: Callable = Callable()
) -> Dictionary:
	if not _boats.has(boat_id):
		return {"ok": false, "error": "unknown_boat"}
	var b: Dictionary = _boats[boat_id]
	var step_dt := dt if (is_finite(dt) and dt > 0.0) else 0.0
	var lo := clampf(_finite_float(left_oar, 0.0), -1.0, 1.0)
	var ro := clampf(_finite_float(right_oar, 0.0), -1.0, 1.0)
	var cur := current_xz if current_xz.is_finite() else Vector2.ZERO
	var pos: Vector3 = b["pos"]
	var vel: Vector3 = b["vel"]
	var yaw := float(b["yaw"])
	var yaw_vel := float(b["yaw_vel"])

	# Query water surface height from WaterField / VoxelLiquid or fallback Callable
	var wy := -INF
	if water_field != null:
		wy = water_field.query_world_y(pos)
	elif water_query.is_valid():
		var qv := float(water_query.call(pos))
		wy = qv if is_finite(qv) else -INF
	b["water_y"] = wy

	var in_water := is_finite(wy) and wy > -1e8
	b["beached"] = not in_water

	# Capacity & hull flood evaluation
	var occupants := (1 if int(b["rower_slot"]) >= 0 else 0) + (b["passenger_slots"] as Array).size()
	var cargo_kg := float(b["cargo_kg"])
	var max_cargo := float(b["max_cargo_kg"])
	var hull_frac := float(b["hull"]) / maxf(1.0, float(b["hull_max"]))
	var effective_cap := max_cargo * clampf(hull_frac, 0.10, 1.0)
	var overload_ratio := cargo_kg / maxf(1.0, effective_cap)

	var flood := float(b["flood_level"])
	if in_water and not bool(b["sunk"]):
		if hull_frac <= 0.01:
			flood = minf(1.0, flood + 0.90 * step_dt)
		elif overload_ratio > 1.05:
			# Over-capacity swamps gunwales quickly
			flood = minf(1.0, flood + (0.35 + (overload_ratio - 1.0) * 0.85) * step_dt)
		elif hull_frac < 0.40:
			flood = minf(1.0, flood + (0.40 - hull_frac) * 0.25 * step_dt)
		else:
			flood = maxf(0.0, flood - 0.08 * step_dt)
	b["flood_level"] = flood

	if in_water and not bool(b["sunk"]) and (flood >= 1.0 or hull_frac <= 0.0):
		b["sunk"] = true
		b["floating"] = false
		b["moored"] = false
		b["sink_reason"] = "hull_breach" if hull_frac <= 0.0 else "over_capacity"
		var evac := _evacuate_all(boat_id)
		boat_sunk.emit(boat_id, String(b["sink_reason"]), evac)

	if bool(b["sunk"]):
		# Sunk hull settles below water surface with zero rowing thrust
		vel.x *= exp(-4.5 * step_dt)
		vel.z *= exp(-4.5 * step_dt)
		var target_sink_y := (wy - 1.10) if in_water else pos.y
		vel.y = lerpf(vel.y, (target_sink_y - pos.y) * 3.5, 1.0 - exp(-5.0 * step_dt))
		pos += vel * step_dt
		b["pos"] = pos
		b["vel"] = vel
		b["yaw_vel"] = 0.0
		return {"ok": true, "boat": state_of_boat(boat_id)}

	if not in_water:
		b["floating"] = false
		vel.x *= exp(-BEACH_DRAG * step_dt)
		vel.z *= exp(-BEACH_DRAG * step_dt)
		vel.y = 0.0
		yaw_vel *= exp(-BEACH_DRAG * step_dt)
		pos += vel * step_dt
		b["pos"] = pos
		b["vel"] = vel
		b["yaw_vel"] = yaw_vel
		return {"ok": true, "boat": state_of_boat(boat_id)}

	# Floating buoyancy on VoxelLiquid surface
	b["floating"] = true
	var load_frac := clampf((cargo_kg + float(occupants) * PERSON_MASS_KG) / maxf(100.0, max_cargo + 225.0), 0.0, 1.4)
	var draft_m := 0.14 + load_frac * 0.22 + flood * 0.25
	var target_y := wy - draft_m
	var target_vy := clampf((target_y - pos.y) * BUOYANCY_K, -2.5, 2.5)
	vel.y = lerpf(vel.y, target_vy, 1.0 - exp(-WATER_DRAG_Y * step_dt))

	if bool(b["moored"]):
		var dp: Vector3 = b["dock_pos"]
		pos.x = dp.x
		pos.z = dp.z
		pos.y += vel.y * step_dt
		vel.x = 0.0
		vel.z = 0.0
		yaw_vel = 0.0
		b["pos"] = pos
		b["vel"] = vel
		b["yaw_vel"] = yaw_vel
		return {"ok": true, "boat": state_of_boat(boat_id)}

	# Rowing requires an assigned rower_slot
	var has_rower := int(b["rower_slot"]) >= 0
	var eff_lo := lo if has_rower else 0.0
	var eff_ro := ro if has_rower else 0.0
	var mass_mult := 1.0 / (1.0 + load_frac * 0.65)

	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))

	var fwd_accel := (eff_lo + eff_ro) * 0.5 * OAR_THRUST * mass_mult
	var yaw_accel := (eff_lo - eff_ro) * OAR_TORQUE * mass_mult

	yaw_vel += yaw_accel * step_dt
	yaw_vel *= exp(-ANGULAR_DRAG * step_dt)
	yaw = wrapf(yaw + yaw_vel * step_dt, -PI, PI)

	# Velocity relative to water current, decomposed into keel forward & lateral components
	var rel_v := Vector3(vel.x - cur.x, 0.0, vel.z - cur.y)
	var v_fwd := rel_v.dot(fwd) + fwd_accel * step_dt
	var v_lat := rel_v.dot(right)
	v_fwd *= exp(-FORWARD_DRAG * step_dt)
	v_lat *= exp(-LATERAL_DRAG * step_dt)
	var next_xz := fwd * v_fwd + right * v_lat + Vector3(cur.x, 0.0, cur.y)
	vel.x = next_xz.x
	vel.z = next_xz.z

	var prev_pos := pos
	pos += vel * step_dt
	var horiz_d := Vector2(pos.x - prev_pos.x, pos.z - prev_pos.z).length()
	b["distance_rowed_m"] = float(b["distance_rowed_m"]) + horiz_d
	b["pos"] = pos
	b["vel"] = vel
	b["yaw"] = yaw
	b["yaw_vel"] = yaw_vel
	return {"ok": true, "boat": state_of_boat(boat_id)}


func _evacuate_all(boat_id: int) -> Array[int]:
	var b: Dictionary = _boats[boat_id]
	var out: Array[int] = []
	var rs := int(b["rower_slot"])
	if rs >= 0:
		out.append(rs)
		_slot_boat.erase(rs)
		b["rower_slot"] = -1
	for ps_v in (b["passenger_slots"] as Array):
		var ps := int(ps_v)
		out.append(ps)
		_slot_boat.erase(ps)
	(b["passenger_slots"] as Array).clear()
	out.sort()
	return out


func _sum_cargo(cargo: Dictionary) -> float:
	var tot := 0.0
	for k in cargo.keys():
		tot += maxf(0.0, float(cargo[k]))
	return snappedf(tot, 0.01)


# ==============================================================================
# Lossless Serialization & Deterministic Digest
# ==============================================================================

func export_state_dict() -> Dictionary:
	var out_boats := {}
	for bid: int in boat_ids():
		var b: Dictionary = _boats[bid]
		var pos: Vector3 = b["pos"]
		var vel: Vector3 = b["vel"]
		var dp: Vector3 = b["dock_pos"]
		var wy := float(b["water_y"])
		out_boats[str(bid)] = {
			"boat_id": bid,
			"owner_slot": int(b["owner_slot"]),
			"name": String(b["name"]),
			"pos": [pos.x, pos.y, pos.z],
			"vel": [vel.x, vel.y, vel.z],
			"yaw": float(b["yaw"]),
			"yaw_vel": float(b["yaw_vel"]),
			"water_y": wy if is_finite(wy) else null,
			"floating": bool(b["floating"]),
			"beached": bool(b["beached"]),
			"sunk": bool(b["sunk"]),
			"sink_reason": String(b["sink_reason"]),
			"hull": float(b["hull"]),
			"hull_max": float(b["hull_max"]),
			"flood_level": float(b["flood_level"]),
			"max_cargo_kg": float(b["max_cargo_kg"]),
			"cargo": (b["cargo"] as Dictionary).duplicate(true),
			"cargo_kg": float(b["cargo_kg"]),
			"rower_slot": int(b["rower_slot"]),
			"passenger_slots": (b["passenger_slots"] as Array).duplicate(),
			"moored": bool(b["moored"]),
			"dock_id": String(b["dock_id"]),
			"dock_pos": [dp.x, dp.y, dp.z],
			"distance_rowed_m": float(b["distance_rowed_m"]),
		}
	return {"schema_version": SCHEMA_VERSION, "boats": out_boats}


func import_state_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "rowboat snapshot must be a Dictionary"}
	var snap: Dictionary = d
	var ver_v: Variant = snap.get("schema_version", null)
	if (ver_v is bool) or not (ver_v is int) or int(ver_v) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported rowboat schema_version %s" % str(ver_v)}
	if not (snap.get("boats") is Dictionary):
		return {"ok": false, "error": "rowboat snapshot missing boats"}

	var next_boats: Dictionary = {}
	var next_slot_map: Dictionary = {}
	var boats_in: Dictionary = snap["boats"]
	for bk in boats_in.keys():
		if not (boats_in[bk] is Dictionary):
			return {"ok": false, "error": "boat record must be Dictionary"}
		var br: Dictionary = boats_in[bk]
		var bid := int(br.get("boat_id", -1))
		var oslot := int(br.get("owner_slot", -1))
		if bid <= 0 or not is_valid_slot(oslot):
			return {"ok": false, "error": "invalid boat_id or owner_slot"}
		var pos_v := _parse_vec3(br.get("pos", null))
		var vel_v := _parse_vec3(br.get("vel", null))
		var dp_v := _parse_vec3(br.get("dock_pos", [0.0, 0.0, 0.0]))
		if not bool(pos_v["ok"]) or not bool(vel_v["ok"]) or not bool(dp_v["ok"]):
			return {"ok": false, "error": "invalid boat vector field"}
		var wy_raw: Variant = br.get("water_y", null)
		var wy := -INF
		if wy_raw != null:
			if (wy_raw is bool) or not (wy_raw is float or wy_raw is int) or not is_finite(float(wy_raw)):
				return {"ok": false, "error": "invalid boat.water_y"}
			wy = float(wy_raw)
		for fk: String in ["yaw", "yaw_vel", "hull", "hull_max", "flood_level", "max_cargo_kg", "cargo_kg", "distance_rowed_m"]:
			var fv: Variant = br.get(fk, null)
			if (fv is bool) or not (fv is float or fv is int) or not is_finite(float(fv)):
				return {"ok": false, "error": "invalid boat.%s" % fk}
		var rs := int(br.get("rower_slot", -1))
		if rs != -1 and not is_valid_slot(rs):
			return {"ok": false, "error": "invalid boat.rower_slot"}
		if rs >= 0:
			if next_slot_map.has(rs):
				return {"ok": false, "error": "duplicate rower_slot %d across boats" % rs}
			next_slot_map[rs] = bid
		var pax_in: Variant = br.get("passenger_slots", [])
		if not (pax_in is Array):
			return {"ok": false, "error": "invalid passenger_slots"}
		var pax_clean: Array = []
		for ps_v in (pax_in as Array):
			var ps := int(ps_v)
			if not is_valid_slot(ps) or next_slot_map.has(ps):
				return {"ok": false, "error": "invalid or duplicate passenger_slot %d" % ps}
			next_slot_map[ps] = bid
			pax_clean.append(ps)
		var cargo_in: Variant = br.get("cargo", {})
		if not (cargo_in is Dictionary):
			return {"ok": false, "error": "invalid boat.cargo"}
		next_boats[bid] = {
			"boat_id": bid,
			"owner_slot": oslot,
			"name": String(br.get("name", "Skiff")),
			"pos": pos_v["value"],
			"vel": vel_v["value"],
			"yaw": float(br["yaw"]),
			"yaw_vel": float(br["yaw_vel"]),
			"water_y": wy,
			"floating": bool(br.get("floating", false)),
			"beached": bool(br.get("beached", false)),
			"sunk": bool(br.get("sunk", false)),
			"sink_reason": String(br.get("sink_reason", "")),
			"hull": float(br["hull"]),
			"hull_max": float(br["hull_max"]),
			"flood_level": float(br["flood_level"]),
			"max_cargo_kg": float(br["max_cargo_kg"]),
			"cargo": (cargo_in as Dictionary).duplicate(true),
			"cargo_kg": float(br["cargo_kg"]),
			"rower_slot": rs,
			"passenger_slots": pax_clean,
			"moored": bool(br.get("moored", false)),
			"dock_id": String(br.get("dock_id", "")),
			"dock_pos": dp_v["value"],
			"distance_rowed_m": float(br["distance_rowed_m"]),
		}

	_boats = next_boats
	_slot_boat = next_slot_map
	return {"ok": true, "error": ""}


static func _parse_vec3(v: Variant) -> Dictionary:
	if not (v is Array) or (v as Array).size() != 3:
		return {"ok": false, "value": Vector3.ZERO}
	var a: Array = v
	for i in 3:
		if (a[i] is bool) or not (a[i] is float or a[i] is int) or not is_finite(float(a[i])):
			return {"ok": false, "value": Vector3.ZERO}
	return {"ok": true, "value": Vector3(float(a[0]), float(a[1]), float(a[2]))}


func state_digest() -> String:
	var out := {}
	for bid: int in boat_ids():
		var b: Dictionary = _boats[bid]
		var p: Vector3 = b["pos"]
		out[str(bid)] = {
			"owner": int(b["owner_slot"]),
			"pos_mm": [int(round(p.x * 1000.0)), int(round(p.y * 1000.0)), int(round(p.z * 1000.0))],
			"yaw_m": int(round(float(b["yaw"]) * 1000.0)),
			"floating": bool(b["floating"]),
			"sunk": bool(b["sunk"]),
			"hull_c": int(round(float(b["hull"]) * 100.0)),
			"cargo_c": int(round(float(b["cargo_kg"]) * 100.0)),
			"rower": int(b["rower_slot"]),
			"pax": b["passenger_slots"],
			"moored": bool(b["moored"]),
		}
	return RealmRng.hash_variant({"boats": out})


# ==============================================================================
# Lane N water: the walked valley's hooks (ValleyWater)
# ==============================================================================

## Sets a boat where it is (a bank stops it, a load puts it back): position and heading, its way taken off.
func place_boat(boat_id: int, pos: Vector3, yaw: float) -> Dictionary:
	if not _boats.has(boat_id):
		return {"ok": false, "error": "unknown_boat"}
	if not pos.is_finite() or not is_finite(yaw):
		return {"ok": false, "error": "non_finite_transform"}
	var b: Dictionary = _boats[boat_id]
	b["pos"] = pos
	b["yaw"] = wrapf(yaw, -PI, PI)
	b["vel"] = Vector3.ZERO
	b["yaw_vel"] = 0.0
	return {"ok": true}


## Takes a boat off the water (a hired boat handed back): nobody may be aboard.
func remove_boat(boat_id: int) -> Dictionary:
	if not _boats.has(boat_id):
		return {"ok": false, "error": "unknown_boat"}
	var b: Dictionary = _boats[boat_id]
	if int(b["rower_slot"]) >= 0 or not (b["passenger_slots"] as Array).is_empty():
		return {"ok": false, "error": "boat_occupied"}
	_boats.erase(boat_id)
	return {"ok": true}
