class_name SwimController
extends RefCounted
## M4 Swimming, buoyancy, diving/surfacing, and breath controller (GAPS G-12).
## Strictly multiplayer-ready (MULTIPLAYER_READY.md): zero player singletons!
## Every swim state is keyed by `player_slot: int` (or actor_id for NPCs).
##
## Water queries plug directly into a VoxelLiquid-backed WaterField or a custom Callable(world_pos) -> float.

signal entered_water(player_slot: int, pos: Vector3)
signal exited_water(player_slot: int, pos: Vector3)
signal breath_changed(player_slot: int, breath: float, head_under: bool)
signal drowned(player_slot: int)

const S := 1.0 / 16.0
const BODY_HEIGHT := 26.0 * S          # 1.625 m standing capsule
const EYE_HEIGHT := 21.5 * S           # 1.344 m first-person eye (SCALE.md)
const SWIM_SUBMERSION := 0.50          # chest-deep water triggers swim buoyancy
const TARGET_FLOAT_FRAC := 0.66        # feet float ~66% of body height below surface (head clearly above water)
const BUOYANCY_K := 6.5                # vertical spring stiffness toward surface float height
const WATER_DRAG_Y := 5.5
const WATER_DRAG_XZ := 4.5
const SWIM_SPEED_MULT := 0.72          # horizontal swim speed relative to walk
const DIVE_SPEED := 1.75               # m/s downward swim when diving
const SURFACE_SPEED := 2.15            # m/s upward swim when surfacing
const EXIT_HOP_V := 2.6                # m/s assist when surfacing against a shore bank
const MAX_BREATH := 100.0
const BREATH_DRAIN_RATE := 16.0        # /sec underwater (~6.25 s full breath for crisp test cadence)
const BREATH_RECOVER_RATE := 45.0      # /sec when head is above surface
const HEAVY_ARMOUR_KG := 15.0          # GAPS G-12: > 15 kg metal reduces buoyancy
const HEAVY_SINK_PER_KG := 0.28        # m/s downward bias per kg over HEAVY_ARMOUR_KG (25 kg plate sinks even when surfacing)

var enabled := true                    # false = negative control (no buoyancy, sinks to lakebed)
var water_query: Callable              # func(world_pos: Vector3) -> float (surface Y in metres, or -INF if dry)
var _states: Dictionary = {}           # player_slot -> Dictionary


func _init(query: Callable = Callable()) -> void:
	water_query = query
	CommandOps.register(&"swim", CommandOps.Route.BUBBLE, ["vertical"])


## Disjoint key space for NPCs (< 0) vs player_slots (>= 0) so NPC actor_ids never collide with player slots.
static func actor_key(player_slot: int, actor_id: int) -> int:
	return player_slot if player_slot >= 0 else -(absi(actor_id) + 1)


func ensure_slot(player_slot: int, armour_mass_kg := 0.0) -> Dictionary:
	if not _states.has(player_slot):
		_states[player_slot] = {
			player_slot = player_slot,
			in_water = false,
			swimming = false,
			submersion = 0.0,
			head_under = false,
			near_surface = false,
			water_y = -INF,
			breath = MAX_BREATH,
			max_breath = MAX_BREATH,
			drowned = false,
			armour_mass_kg = armour_mass_kg,
			enter_count = 0,
			exit_count = 0,
			min_y_in_water = INF,
			max_y_in_water = -INF,
		}
	return _states[player_slot]


func set_armour_mass(player_slot: int, mass_kg: float) -> void:
	var st := ensure_slot(player_slot)
	st.armour_mass_kg = maxf(0.0, mass_kg)


func state_of(player_slot: int) -> Dictionary:
	return ensure_slot(player_slot).duplicate(true)


func query_water_y(world_pos: Vector3) -> float:
	if water_query.is_valid():
		return float(water_query.call(world_pos))
	return -INF


## Steps buoyancy, treading, diving/surfacing, breath, and shore transitions for `player_slot`.
## Called by RigActor._move() before move_and_slide(). Mutates only this actor's velocity and this slot's state.
func step_actor(player_slot: int, actor: CharacterBody3D, want_xz: Vector3, vertical_cmd: float, want_jump: bool, dt: float) -> Dictionary:
	var st := ensure_slot(player_slot)
	var pos := actor.global_position
	var wy := query_water_y(pos)
	st.water_y = wy

	var was_in_water: bool = st.in_water
	var depth := wy - pos.y if wy > -1e8 else -1.0
	var sub := clampf(depth / BODY_HEIGHT, 0.0, 2.0) if depth > 0.0 else 0.0
	st.submersion = sub
	st.in_water = depth > 0.05

	if st.in_water and not was_in_water:
		st.enter_count = int(st.enter_count) + 1
		entered_water.emit(player_slot, pos)
	elif not st.in_water and was_in_water:
		st.exit_count = int(st.exit_count) + 1
		exited_water.emit(player_slot, pos)

	var head_under: bool = bool(st.in_water) and (pos.y + EYE_HEIGHT) < (wy - 0.03)
	st.head_under = head_under
	if head_under:
		st.breath = maxf(0.0, float(st.breath) - BREATH_DRAIN_RATE * dt)
		if float(st.breath) <= 0.0 and not bool(st.drowned):
			st.drowned = true
			drowned.emit(player_slot)
	else:
		st.breath = minf(float(st.max_breath), float(st.breath) + BREATH_RECOVER_RATE * dt)
		if float(st.breath) > 10.0:
			st.drowned = false
	breath_changed.emit(player_slot, float(st.breath), head_under)

	if st.in_water:
		st.min_y_in_water = minf(float(st.min_y_in_water), pos.y)
		st.max_y_in_water = maxf(float(st.max_y_in_water), pos.y)

	# Negative control / disabled mode: no buoyancy; normal gravity sinks the body straight to the bed.
	if not enabled or not st.in_water or sub < SWIM_SUBMERSION:
		st.swimming = false
		st.near_surface = false
		return st

	st.swimming = true
	var surface_feet_y := wy - BODY_HEIGHT * TARGET_FLOAT_FRAC
	st.near_surface = absf(pos.y - surface_feet_y) < 0.35

	# Horizontal swim damping & propulsion.
	var swim_want := want_xz * SWIM_SPEED_MULT
	actor.velocity.x = lerpf(actor.velocity.x, swim_want.x, 1.0 - exp(-WATER_DRAG_XZ * dt))
	actor.velocity.z = lerpf(actor.velocity.z, swim_want.z, 1.0 - exp(-WATER_DRAG_XZ * dt))

	# Vertical buoyancy / dive / surface (heavy armour sink bias applies across ALL branches!).
	var heavy_sink := maxf(0.0, (float(st.armour_mass_kg) - HEAVY_ARMOUR_KG) * HEAVY_SINK_PER_KG)
	var target_vy := 0.0
	if vertical_cmd < -0.05:
		target_vy = vertical_cmd * DIVE_SPEED - heavy_sink
	elif vertical_cmd > 0.05 or want_jump:
		if st.near_surface and actor.is_on_wall() and want_xz.length() > 0.1:
			# Shore climb assist: clean exit onto bank lip without getting stuck (reduced by heavy armour).
			target_vy = EXIT_HOP_V - heavy_sink
		elif pos.y < surface_feet_y + 0.08:
			target_vy = SURFACE_SPEED * maxf(vertical_cmd, 1.0 if want_jump else 0.0) - heavy_sink
		else:
			target_vy = (surface_feet_y - pos.y) * BUOYANCY_K - heavy_sink
	else:
		# Neutral buoyancy treading at surface_feet_y (head cleanly above water unless weighed down by heavy metal).
		target_vy = clampf((surface_feet_y - pos.y) * BUOYANCY_K, -1.8, 2.4) - heavy_sink

	actor.velocity.y = lerpf(actor.velocity.y, target_vy, 1.0 - exp(-WATER_DRAG_Y * dt))
	return st


func slot_hash(player_slot: int) -> int:
	var st := ensure_slot(player_slot)
	return hash([
		player_slot,
		st.in_water,
		st.swimming,
		int(round(float(st.submersion) * 1000.0)),
		st.head_under,
		int(round(float(st.breath) * 100.0)),
		st.drowned,
		st.enter_count,
		st.exit_count,
	])


## VoxelLiquid-backed water heightfield (single source of truth for both rendering and swim buoyancy).
class WaterField:
	extends RefCounted

	var size: Vector2i
	var levels: PackedFloat32Array   # voxel-space surface height (0.0 = dry)
	var scale: float = 1.0 / 16.0
	var offset: Vector3 = Vector3.ZERO

	func _init(p_size: Vector2i, p_scale := 1.0 / 16.0, p_offset := Vector3.ZERO) -> void:
		size = p_size
		scale = p_scale
		offset = p_offset
		levels = PackedFloat32Array()
		levels.resize(size.x * size.y)
		levels.fill(0.0)

	func fill_rect(x0: int, z0: int, x1: int, z1: int, surface_y_vox: float) -> void:
		for z in range(maxi(0, z0), mini(size.y, z1)):
			for x in range(maxi(0, x0), mini(size.x, x1)):
				levels[z * size.x + x] = surface_y_vox

	func build_liquid_mesh(max_run := 8) -> ArrayMesh:
		return VoxelLiquid.build_mesh(levels, size, scale, offset, max_run)

	func query_world_y(world_pos: Vector3) -> float:
		var vx := int(floor(world_pos.x / scale - offset.x))
		var vz := int(floor(world_pos.z / scale - offset.z))
		if vx < 0 or vz < 0 or vx >= size.x or vz >= size.y:
			return -INF
		var lvl := levels[vz * size.x + vx]
		if lvl <= 0.0:
			return -INF
		return (lvl + offset.y) * scale
