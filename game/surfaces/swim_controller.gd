class_name SwimController
extends RefCounted
## Swimming, buoyancy, diving/surfacing, heavy armour sink, and breath controller (M4 -> Step 1).
## Strictly multiplayer-ready (MULTIPLAYER_READY.md): zero player singletons!
## Player swim state is keyed strictly by valid `player_slot: int` (0..254) and persists via SaveGame `PLYR`.
## Ephemeral NPC swim state lives in a disjoint negative key space (`actor_key(-1, actor_id) < 0`) so NPCs
## never collide with player slots or leak into `PLYR` saves.
##
## Water queries plug directly into a VoxelLiquid-backed WaterField or any Callable(world_pos: Vector3) -> float.

signal entered_water(player_slot: int, pos: Vector3)
signal exited_water(player_slot: int, pos: Vector3)
signal breath_changed(player_slot: int, breath: float, head_under: bool)
signal drowned(player_slot: int)

const SCHEMA_VERSION := 1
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
const WADE_HOLDS_M := 0.35             # up to here in running water his feet hold him; from there to where he floats it takes him
const WADE_HOLDS_MS := 0.6             # and a current no faster than this never moves a man who stands
const CLIMB_REACH := 1.0               # m over the water: the highest edge a swimmer pulls himself onto (edge_over)
const CLIMB_FEET := 2.1                # m over his feet, standing on the bed: both arms up and a push of the legs
const CLIMB_STAND := 1.5                # m over his feet when he stands at the water's edge, on a shoal under a bank
const CLIMB_LEAN: Array[float] = [0.06, 0.2, 0.38]
const CLIMB_ONTO: Array[float] = [0.3, 0.06]
const CLIMB_ASIDE: Array[float] = [0.0, 0.25, -0.25, 0.45, -0.45]     # m along the edge: up beside a mooring post, not against it
const CLIMB_EDGE := 0.5                # m over the water: a shoal no higher than this is still the water's edge
const CLIMB_FAR := 1.1                 # m past his chest: how far in the edge may lie (a steep bank leans away)
const CLIMB_STEP := 4.0 * S            # what is no higher is a step, not a climb (RigActor.MAX_STEP)
const HAUL_V := 1.1                    # m/s up a wall under water, hand over hand: a man in plate as well, slower
const HAUL_GRIP_S := 0.35              # he keeps his hold so long after the wall was last touched
const MAX_BREATH := 100.0
const MAX_BREATH_CAP := 1000.0
const BREATH_DRAIN_RATE := 16.0        # /sec underwater (~6.25 s full breath for crisp test cadence)
const BREATH_RECOVER_RATE := 45.0      # /sec when head is above surface
const HEAVY_ARMOUR_KG := 15.0          # GAPS G-12: > 15 kg metal reduces buoyancy
const HEAVY_SINK_PER_KG := 0.28        # m/s downward bias per kg over HEAVY_ARMOUR_KG (25 kg plate sinks even when surfacing)
const MAX_ARMOUR_KG := 1000.0
const LOAD_KG := 40.0                  # what he carries is felt from the first pound, and wholly at this (load_of)
## A player who goes under. It begins when his breath is out under water, or when his wind has been gone for TIRED_S in water he
## cannot stand in: he throws himself up, goes under and comes up again, slower and deeper each time, and has FIGHT_S to reach a
## bank, a wall or a shoal. Air alone was missing: up in it he coughs and gets over it. Then nothing holds him, and he sinks.
const TIRED_S := 2.5
const FIGHT_S := 10.0
const FIGHT_OVER_S := 1.5
const FIGHT_AIR := 14.0                # /sec: the gulps of one who is spent
const FIGHT_LUNGE_S := Vector2(1.7, 3.4)          # one time under and up, at first and at last
const FIGHT_HIGH := Vector2(0.10, 0.24)           # m he floats deeper than a swimmer when he is up ...
const FIGHT_DEEP := Vector2(0.24, 0.52)           # ... and how much further down he goes between
const FIGHT_WAY := Vector2(0.7, 0.35)             # what is left of his way
const GONE_SINK := 0.55                # m/s

var enabled := true                    # false = negative control (no buoyancy, sinks to lakebed)
var water_query: Callable              # func(world_pos: Vector3) -> float (surface Y in metres, or -INF if dry)
var current_query: Callable            # func(world_pos: Vector3) -> Vector3 (how the water runs there, m/s, flat), or none: still water
var drawn_ground: Callable              # func(x: float, z: float) -> float: the ground as it is drawn (blocks), where its collider is smoother; unset: as it is hit
var _states: Dictionary = {}           # valid player_slot (0..254) -> Dictionary
var _npc_states: Dictionary = {}       # disjoint npc_key (< 0) -> Dictionary (ephemeral)


static func register_ops() -> bool:
	return CommandOps.register(&"swim", CommandOps.Route.BUBBLE, ["vertical"])


func _init(query: Callable = Callable()) -> void:
	water_query = query
	register_ops()


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION


## Disjoint key space for NPCs (< 0) vs valid player_slots (0..254) so NPC actor_ids never collide with player slots.
static func actor_key(player_slot: int, actor_id: int) -> int:
	if is_valid_slot(player_slot):
		return player_slot
	if player_slot < 0:
		if actor_id == RealmRng.INT64_MIN:
			return -1
		return -(absi(actor_id) + 1)
	return player_slot


# ---- GameSession / SaveGame PLYR lifecycle ----

func save_chunk_tag() -> String:
	return "PLYR"


func on_join_slot(player_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	register_slot(player_slot)


func on_leave_slot(_player_slot: int) -> void:
	pass


func register_slot(player_slot: int, armour_mass_kg := 0.0) -> bool:
	if not is_valid_slot(player_slot):
		return false
	if not is_finite(armour_mass_kg) or armour_mass_kg < 0.0:
		return false
	ensure_slot(player_slot, armour_mass_kg)
	return true


func unregister_slot(player_slot: int) -> void:
	_states.erase(player_slot)


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and _states.has(player_slot)


func slot_ids() -> Array[int]:
	var out: Array[int] = []
	for k in _states.keys():
		out.append(int(k))
	out.sort()
	return out


static func _new_state(slot_key: int, armour_mass_kg := 0.0) -> Dictionary:
	var clean_mass := clampf(armour_mass_kg, 0.0, MAX_ARMOUR_KG) if is_finite(armour_mass_kg) else 0.0
	return {
		"player_slot": slot_key,
		"in_water": false,
		"swimming": false,
		"submersion": 0.0,
		"head_under": false,
		"near_surface": false,
		"water_y": -INF,
		"breath": MAX_BREATH,
		"max_breath": MAX_BREATH,
		"drowned": false,
		"armour_mass_kg": clean_mass,
		"drift": Vector3.ZERO,
		"wind": 1.0,
		"tired_s": 0.0,
		"fight": 0.0,                   # 0 he swims .. 1 he is gone (not saved: a journey taken up again finds him swimming, as spent as he was)
		"lunge": 0.0,
		"enter_count": 0,
		"exit_count": 0,
		"min_y_in_water": INF,
		"max_y_in_water": -INF,
	}


func ensure_slot(player_slot: int, armour_mass_kg := 0.0) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	if not _states.has(player_slot):
		_states[player_slot] = _new_state(player_slot, armour_mass_kg)
	return _states[player_slot]


func set_armour_mass(player_slot: int, mass_kg: float) -> bool:
	if not is_valid_slot(player_slot) or not is_finite(mass_kg) or mass_kg < 0.0:
		return false
	var st := ensure_slot(player_slot)
	st["armour_mass_kg"] = clampf(mass_kg, 0.0, MAX_ARMOUR_KG)
	return true


## Somebody has had him out of the water: the swim he was in is over, his breath and his strokes with it. What he wears stays on him.
func had_out(player_slot: int) -> void:
	if not _states.has(player_slot):
		return
	var old: Dictionary = _states[player_slot]
	var st := _new_state(player_slot, float(old.get("armour_mass_kg", 0.0)))
	for k: String in ["enter_count", "exit_count"]:
		st[k] = old.get(k, 0)
	_states[player_slot] = st


func state_of(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	if _states.has(player_slot):
		return (_states[player_slot] as Dictionary).duplicate(true)
	return _new_state(player_slot)


func npc_state_of(actor_id: int) -> Dictionary:
	var key := actor_key(-1, actor_id)
	if _npc_states.has(key):
		return (_npc_states[key] as Dictionary).duplicate(true)
	return {}


func armour_of(slot_key: int) -> float:
	var st: Dictionary = _states.get(slot_key, _npc_states.get(slot_key, {}))
	return float(st.get("armour_mass_kg", 0.0))


## The edge a body at a bank, a wall, a landing or a jetty can pull itself onto, going `dir` (level, unit): its top no more than
## CLIMB_REACH over the water at `level` (CLIMB_STAND over his feet when he stands on a shoal at the water's edge), ground a man can stand on, and the whole body fits the way there: up, over, down. So a
## ceiling, a grating, a rail on the edge, somebody standing there or a cliff refuse it. {} or {land, edge, rise}: where his feet
## come to stand, the edge under his hands, and how high it is over his feet.
static func edge_over(body: CharacterBody3D, dir: Vector3, level: float, radius: float, more := 0.0) -> Dictionary:
	for aside: float in CLIMB_ASIDE:
		for lean: float in CLIMB_LEAN:                 # back from it first, where a lip hangs over his head
			var e := _edge_from(body, dir, level, radius, lean, aside, more)
			if not e.is_empty():
				return e
	# He who reaches higher looks from higher, and an eave or a beam over the wall hides it from there: then as anybody else.
	return edge_over(body, dir, level, radius) if more > 0.0 else {}


static func _edge_from(body: CharacterBody3D, dir: Vector3, level: float, radius: float, lean: float, aside: float, more := 0.0) -> Dictionary:
	var at := body.global_position
	var along := Vector3(dir.z, 0.0, -dir.x) * aside
	var reach := level + CLIMB_REACH
	if body.is_on_floor() or at.y > level - 0.7:       # he stands, or clings to a slope he cannot stand on; a swimmer hangs deeper
		reach = maxf(reach, at.y + CLIMB_STAND + more)
	var top := minf(reach, at.y + CLIMB_FEET + more)
	if top <= at.y + CLIMB_STEP:
		return {}
	var space := body.get_world_3d().direct_space_state
	var xf := body.global_transform
	var back := -dir * lean
	if body.test_move(xf, back):
		if lean > CLIMB_LEAN[0]:
			return {}
		back = Vector3.ZERO
	xf.origin += back
	if aside != 0.0:
		if body.test_move(xf, along):
			return {}
		xf.origin += along
		at += along
	var d := radius
	while d <= radius + CLIMB_FAR:
		d += S
		var over := at + dir * d
		var q := PhysicsRayQueryParameters3D.create(Vector3(over.x, top + 0.02, over.z), Vector3(over.x, at.y + CLIMB_STEP + 0.02, over.z), 1, [body.get_rid()])
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
			continue
		var rise := (hit.position as Vector3).y - at.y
		var up := Vector3(0.0, rise + 0.04, 0.0)
		if body.test_move(xf, up):
			continue
		for deep: float in CLIMB_ONTO:                 # well onto it where there is room, else just over its lip
			var there := Transform3D(xf.basis, xf.origin + up)
			var on := dir * (d + deep) - back
			if body.test_move(there, on):
				continue
			there.origin += on
			var kc := KinematicCollision3D.new()
			if not body.test_move(there, Vector3(0.0, -0.3, 0.0), kc) or kc.get_normal().y < 0.6:
				continue
			var land := there.origin + kc.get_travel()
			if land.y - at.y < CLIMB_STEP or land.y > reach + 0.1:
				continue
			return {land = land, edge = hit.position as Vector3, rise = land.y - at.y, lean = back.length(), aside = along}
	return {}


## How much of a load `kg` is to one who swims, 0..1. A sword and a shield are a fifth of it already.
static func load_of(kg: float) -> float:
	return pow(clampf(kg / LOAD_KG, 0.0, 1.0), 0.75)


## What he carries is work under water: the breath goes up to half again as fast.
static func breath_cost(armour_kg: float) -> float:
	return 1.0 + 0.5 * load_of(armour_kg)


## How much wind he has left (0..1), told before each step by whoever keeps it (RigActor).
func set_wind(slot_key: int, wind: float) -> void:
	if _states.has(slot_key):
		(_states[slot_key] as Dictionary)["wind"] = clampf(wind, 0.0, 1.0) if is_finite(wind) else 1.0


func fight_of(slot_key: int) -> float:
	return float((_states.get(slot_key, {}) as Dictionary).get("fight", 0.0))


## See TIRED_S. `afloat` he swims, `held` his hands have a wall, `up` his face is out of the water.
func _fight(st: Dictionary, afloat: bool, held: bool, up: bool, dt: float) -> void:
	var f := float(st["fight"])
	if not afloat or held:
		st["tired_s"] = 0.0
		st["fight"] = 0.0 if not afloat else maxf(0.0, f - dt / FIGHT_OVER_S)
		return
	var spent := float(st["wind"]) <= 0.02
	st["tired_s"] = float(st["tired_s"]) + dt if spent else 0.0
	var tired := float(st["tired_s"]) >= TIRED_S or f > 0.0 and float(st["wind"]) < 0.12
	var choked := float(st["breath"]) <= 0.0 and not up
	if f <= 0.0:
		if not (tired or choked):
			return
		st["lunge"] = 0.5
	st["lunge"] = float(st["lunge"]) + dt / lerpf(FIGHT_LUNGE_S.x, FIGHT_LUNGE_S.y, f)
	if f < 1.0 and not tired and float(st["breath"]) > 0.3 * float(st["max_breath"]):
		st["fight"] = maxf(0.0, f - dt / FIGHT_OVER_S)
	else:
		st["fight"] = minf(1.0, f + dt / FIGHT_S * (1.0 + load_of(float(st["armour_mass_kg"]))))


func query_water_y(world_pos: Vector3) -> float:
	if water_query.is_valid() and world_pos.is_finite():
		var wy := float(water_query.call(world_pos))
		return wy if is_finite(wy) else -INF
	return -INF


## How the water carries a body at `pos`, `depth` in it (m/s, flat; RigActor adds it to his own movement for the step): a swimmer
## goes with the river, one who stands only when it is quick and up to his thighs. By the bank (`held`) it has less of him.
func _drift(pos: Vector3, depth: float, sub: float, held: bool) -> Vector3:
	if not enabled or not current_query.is_valid() or depth <= WADE_HOLDS_M:
		return Vector3.ZERO
	var fl: Vector3 = current_query.call(pos)
	if not fl.is_finite():
		return Vector3.ZERO
	fl.y = 0.0
	if sub < SWIM_SUBMERSION:
		var v := fl.length()
		if v <= WADE_HOLDS_MS:
			return Vector3.ZERO
		fl *= (v - WADE_HOLDS_MS) / v * clampf((depth - WADE_HOLDS_M) / (SWIM_SUBMERSION * BODY_HEIGHT - WADE_HOLDS_M), 0.0, 1.0)
	return fl * (0.3 if held else 1.0)


## Steps buoyancy, treading, diving/surfacing, breath, and shore transitions for `slot_key`.
## Called by RigActor._move() before move_and_slide(). Mutates only this actor's velocity and this slot's state.
## Valid player slots (0..254) live in `_states`; negative NPC keys live in `_npc_states`; invalid positive slots (>= 255) are rejected.
func step_actor(slot_key: int, actor: CharacterBody3D, want_xz: Vector3, vertical_cmd: float, want_jump: bool, dt: float) -> Dictionary:
	if actor == null:
		return {}
	var st: Dictionary
	if is_valid_slot(slot_key):
		st = ensure_slot(slot_key)
	elif slot_key < 0:
		if not _npc_states.has(slot_key):
			_npc_states[slot_key] = _new_state(slot_key)
		st = _npc_states[slot_key]
	else:
		return {}

	var step_dt := dt if (is_finite(dt) and dt > 0.0) else 0.0
	var vcmd := clampf(vertical_cmd, -1.0, 1.0) if is_finite(vertical_cmd) else 0.0
	var wxz := want_xz if want_xz.is_finite() else Vector3.ZERO

	var pos := actor.global_position
	var wy := query_water_y(pos)
	st["water_y"] = wy

	var was_in_water := bool(st["in_water"])
	var depth := wy - pos.y if wy > -1e8 else -1.0
	var sub := clampf(depth / BODY_HEIGHT, 0.0, 2.0) if depth > 0.0 else 0.0
	st["submersion"] = sub
	st["in_water"] = depth > 0.05

	if bool(st["in_water"]) and not was_in_water:
		st["enter_count"] = int(st["enter_count"]) + 1
		entered_water.emit(slot_key, pos)
	elif not bool(st["in_water"]) and was_in_water:
		st["exit_count"] = int(st["exit_count"]) + 1
		exited_water.emit(slot_key, pos)

	var head_under := bool(st["in_water"]) and (pos.y + EYE_HEIGHT) < (wy - 0.03)
	st["head_under"] = head_under
	if head_under:
		st["breath"] = maxf(0.0, float(st["breath"]) - BREATH_DRAIN_RATE * breath_cost(float(st["armour_mass_kg"])) * step_dt)
		if float(st["breath"]) <= 0.0 and not bool(st["drowned"]):
			st["drowned"] = true
			drowned.emit(slot_key)
	else:
		st["breath"] = minf(float(st["max_breath"]), float(st["breath"]) + (FIGHT_AIR if float(st["fight"]) > 0.0 and float(st["wind"]) < 0.12 else BREATH_RECOVER_RATE) * step_dt)
		if float(st["breath"]) > 10.0:
			st["drowned"] = false
	breath_changed.emit(slot_key, float(st["breath"]), head_under)

	if bool(st["in_water"]):
		st["min_y_in_water"] = minf(float(st["min_y_in_water"]), pos.y)
		st["max_y_in_water"] = maxf(float(st["max_y_in_water"]), pos.y)

	st["drift"] = _drift(pos, wy - pos.y, sub, actor.is_on_wall())

	# Negative control / disabled mode: no buoyancy; normal gravity sinks the body straight to the bed.
	if not enabled or not bool(st["in_water"]) or sub < SWIM_SUBMERSION:
		_fight(st, false, false, true, step_dt)
		st["swimming"] = false
		st["near_surface"] = false
		return st

	st["swimming"] = true
	var surface_feet_y := wy - BODY_HEIGHT * TARGET_FLOAT_FRAC
	st["near_surface"] = absf(pos.y - surface_feet_y) < 0.35

	var fight := 0.0
	if is_valid_slot(slot_key):
		_fight(st, true, float(st.get("grip", 0.0)) > 0.0, not head_under, step_dt)
		fight = float(st["fight"])

	# Horizontal swim damping & propulsion.
	var swim_want := wxz * SWIM_SPEED_MULT
	if fight >= 1.0:
		swim_want = Vector3.ZERO
	elif fight > 0.0:
		swim_want *= lerpf(FIGHT_WAY.x, FIGHT_WAY.y, fight)
	actor.velocity.x = lerpf(actor.velocity.x, swim_want.x, 1.0 - exp(-WATER_DRAG_XZ * step_dt))
	actor.velocity.z = lerpf(actor.velocity.z, swim_want.z, 1.0 - exp(-WATER_DRAG_XZ * step_dt))

	# Vertical buoyancy / dive / surface (heavy armour sink bias applies across ALL branches!).
	var heavy_sink := maxf(0.0, (float(st["armour_mass_kg"]) - HEAVY_ARMOUR_KG) * HEAVY_SINK_PER_KG)
	# At a wall he goes toward he has his hands on it: no weight pulls him off it, and he hauls himself up to the surface. Along
	# the bottom he walks; so no armour makes a river a grave while there is a bank to reach. To go down, he dives (crouch).
	if actor.is_on_wall() and wxz.length() > 0.1 and actor.get_wall_normal().dot(wxz.normalized()) < -0.3:
		st["grip"] = HAUL_GRIP_S
	else:
		st["grip"] = maxf(0.0, float(st.get("grip", 0.0)) - step_dt)
	var holds := float(st["grip"]) > 0.0 and wxz.length() > 0.1 and vcmd >= -0.05
	var target_vy := 0.0
	if vcmd < -0.05:
		target_vy = vcmd * DIVE_SPEED - heavy_sink
	elif vcmd > 0.05 or want_jump:
		if bool(st["near_surface"]) and actor.is_on_wall() and wxz.length() > 0.1:
			# Shore climb assist: clean exit onto bank lip without getting stuck (reduced by heavy armour).
			target_vy = EXIT_HOP_V - heavy_sink
		elif pos.y < surface_feet_y + 0.08:
			target_vy = SURFACE_SPEED * maxf(vcmd, 1.0 if want_jump else 0.0) - heavy_sink
		else:
			target_vy = (surface_feet_y - pos.y) * BUOYANCY_K - heavy_sink
	else:
		# Neutral buoyancy treading at surface_feet_y (head cleanly above water unless weighed down by heavy metal).
		target_vy = clampf((surface_feet_y - pos.y) * BUOYANCY_K, -1.8, 2.4) - heavy_sink

	if fight > 0.0 and not holds:
		if fight >= 1.0:
			target_vy = -GONE_SINK - heavy_sink
		elif vcmd >= -0.05:                            # (who will not come up is not made to)
			var low := lerpf(FIGHT_HIGH.x, FIGHT_HIGH.y, fight) + lerpf(FIGHT_DEEP.x, FIGHT_DEEP.y, fight) * (0.5 - 0.5 * cos(float(st["lunge"]) * TAU))
			target_vy = clampf((surface_feet_y - low - pos.y) * BUOYANCY_K, -1.4, 1.9) - heavy_sink

	if holds and heavy_sink > 0.0:
		target_vy = clampf((surface_feet_y - pos.y) * BUOYANCY_K, -0.5, HAUL_V / (1.0 + float(st["armour_mass_kg"]) / 60.0))

	actor.velocity.y = lerpf(actor.velocity.y, target_vy, 1.0 - exp(-WATER_DRAG_Y * step_dt))
	return st


# ---- Per-slot persistence (SaveGame PLYR chunk; strictly finite RFC-8259 JSON-safe) ----

func to_dict(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	var st: Dictionary = _states[player_slot] if _states.has(player_slot) else _new_state(player_slot)
	var wy := float(st["water_y"])
	var min_y := float(st["min_y_in_water"])
	var max_y := float(st["max_y_in_water"])
	return {
		"schema_version": SCHEMA_VERSION,
		"in_water": bool(st["in_water"]),
		"swimming": bool(st["swimming"]),
		"submersion": float(st["submersion"]),
		"head_under": bool(st["head_under"]),
		"near_surface": bool(st["near_surface"]),
		"water_y": wy if is_finite(wy) else null,
		"breath": float(st["breath"]),
		"max_breath": float(st["max_breath"]),
		"drowned": bool(st["drowned"]),
		"armour_mass_kg": float(st["armour_mass_kg"]),
		"enter_count": int(st["enter_count"]),
		"exit_count": int(st["exit_count"]),
		"min_y_in_water": min_y if is_finite(min_y) else null,
		"max_y_in_water": max_y if is_finite(max_y) else null,
	}


static func _read_finite_num(snap: Dictionary, key: String, lo: float, hi: float) -> Dictionary:
	if not snap.has(key):
		return {"ok": false, "value": 0.0, "error": "swim snapshot missing '%s'" % key}
	var v: Variant = snap[key]
	if (v is bool) or not (v is float or v is int):
		return {"ok": false, "value": 0.0, "error": "swim.%s must be a number" % key}
	var fv := float(v)
	if not is_finite(fv) or fv < lo or fv > hi:
		return {"ok": false, "value": 0.0, "error": "swim.%s out of range [%s, %s]: %s" % [key, str(lo), str(hi), str(v)]}
	return {"ok": true, "value": fv, "error": ""}


static func _read_nullable_finite(snap: Dictionary, key: String, unset_val: float) -> Dictionary:
	if not snap.has(key) or snap[key] == null:
		return {"ok": true, "value": unset_val, "error": ""}
	var v: Variant = snap[key]
	if (v is bool) or not (v is float or v is int):
		return {"ok": false, "value": unset_val, "error": "swim.%s must be null or a finite number" % key}
	var fv := float(v)
	if not is_finite(fv):
		return {"ok": false, "value": unset_val, "error": "swim.%s must be finite" % key}
	return {"ok": true, "value": fv, "error": ""}


static func _read_nonneg_int(snap: Dictionary, key: String) -> Dictionary:
	if not snap.has(key):
		return {"ok": false, "value": 0, "error": "swim snapshot missing '%s'" % key}
	var v: Variant = snap[key]
	if (v is bool) or not (v is int):
		return {"ok": false, "value": 0, "error": "swim.%s must be an int" % key}
	var iv := int(v)
	if iv < 0:
		return {"ok": false, "value": 0, "error": "swim.%s must be >= 0" % key}
	return {"ok": true, "value": iv, "error": ""}


## Transactional per-slot restore: rejects corrupt/invalid snapshots without mutating live state.
func from_dict(player_slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "swim snapshot must be a Dictionary"}
	var snap: Dictionary = d
	if not snap.has("schema_version"):
		return {"ok": false, "error": "swim snapshot missing schema_version"}
	var ver_v: Variant = snap["schema_version"]
	if (ver_v is bool) or not (ver_v is int) or int(ver_v) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported swim schema_version %s" % str(ver_v)}

	var st := _new_state(player_slot)
	for bkey: String in ["in_water", "swimming", "head_under", "near_surface", "drowned"]:
		if not snap.has(bkey) or not (snap[bkey] is bool):
			return {"ok": false, "error": "swim.%s must be a bool" % bkey}
		st[bkey] = bool(snap[bkey])

	var r_max_b := _read_finite_num(snap, "max_breath", 0.001, MAX_BREATH_CAP)
	if not bool(r_max_b["ok"]):
		return {"ok": false, "error": String(r_max_b["error"])}
	st["max_breath"] = float(r_max_b["value"])

	var r_breath := _read_finite_num(snap, "breath", 0.0, float(st["max_breath"]))
	if not bool(r_breath["ok"]):
		return {"ok": false, "error": String(r_breath["error"])}
	st["breath"] = float(r_breath["value"])

	var r_sub := _read_finite_num(snap, "submersion", 0.0, 2.0)
	if not bool(r_sub["ok"]):
		return {"ok": false, "error": String(r_sub["error"])}
	st["submersion"] = float(r_sub["value"])

	var r_armour := _read_finite_num(snap, "armour_mass_kg", 0.0, MAX_ARMOUR_KG)
	if not bool(r_armour["ok"]):
		return {"ok": false, "error": String(r_armour["error"])}
	st["armour_mass_kg"] = float(r_armour["value"])

	var r_enter := _read_nonneg_int(snap, "enter_count")
	if not bool(r_enter["ok"]):
		return {"ok": false, "error": String(r_enter["error"])}
	st["enter_count"] = int(r_enter["value"])

	var r_exit := _read_nonneg_int(snap, "exit_count")
	if not bool(r_exit["ok"]):
		return {"ok": false, "error": String(r_exit["error"])}
	st["exit_count"] = int(r_exit["value"])

	var r_wy := _read_nullable_finite(snap, "water_y", -INF)
	if not bool(r_wy["ok"]):
		return {"ok": false, "error": String(r_wy["error"])}
	st["water_y"] = float(r_wy["value"])

	var r_miny := _read_nullable_finite(snap, "min_y_in_water", INF)
	if not bool(r_miny["ok"]):
		return {"ok": false, "error": String(r_miny["error"])}
	st["min_y_in_water"] = float(r_miny["value"])

	var r_maxy := _read_nullable_finite(snap, "max_y_in_water", -INF)
	if not bool(r_maxy["ok"]):
		return {"ok": false, "error": String(r_maxy["error"])}
	st["max_y_in_water"] = float(r_maxy["value"])

	if is_finite(float(st["min_y_in_water"])) and is_finite(float(st["max_y_in_water"])):
		if float(st["min_y_in_water"]) > float(st["max_y_in_water"]):
			return {"ok": false, "error": "swim.min_y_in_water > swim.max_y_in_water"}

	_states[player_slot] = st
	return {"ok": true, "error": ""}


# ---- Deterministic hashing via canonical RealmRng ----

func slot_digest(player_slot: int) -> String:
	if not is_valid_slot(player_slot):
		return ""
	var st: Dictionary = _states[player_slot] if _states.has(player_slot) else _new_state(player_slot)
	return RealmRng.hash_variant({
		"player_slot": player_slot,
		"in_water": bool(st["in_water"]),
		"swimming": bool(st["swimming"]),
		"submersion_m": int(round(float(st["submersion"]) * 1000.0)),
		"head_under": bool(st["head_under"]),
		"near_surface": bool(st["near_surface"]),
		"breath_c": int(round(float(st["breath"]) * 100.0)),
		"max_breath_c": int(round(float(st["max_breath"]) * 100.0)),
		"drowned": bool(st["drowned"]),
		"armour_g": int(round(float(st["armour_mass_kg"]) * 1000.0)),
		"enter_count": int(st["enter_count"]),
		"exit_count": int(st["exit_count"]),
	})


func slot_hash(player_slot: int) -> int:
	var dg := slot_digest(player_slot)
	return RealmRng.hash_string(dg) if dg != "" else 0


func state_digest() -> String:
	var slot_digests := {}
	for s: int in slot_ids():
		slot_digests[str(s)] = slot_digest(s)
	return RealmRng.hash_variant({"enabled": enabled, "slots": slot_digests})


func state_hash() -> int:
	return RealmRng.hash_string(state_digest())


## VoxelLiquid-backed water heightfield (single source of truth for both rendering and swim buoyancy).
class WaterField:
	extends RefCounted

	var size: Vector2i
	var levels: PackedFloat32Array   # voxel-space surface height (0.0 = dry)
	var scale: float = 1.0 / 16.0
	var offset: Vector3 = Vector3.ZERO

	func _init(p_size: Vector2i, p_scale := 1.0 / 16.0, p_offset := Vector3.ZERO) -> void:
		size = Vector2i(maxi(0, p_size.x), maxi(0, p_size.y))
		scale = p_scale if (is_finite(p_scale) and p_scale > 0.0) else 1.0 / 16.0
		offset = p_offset if p_offset.is_finite() else Vector3.ZERO
		levels = PackedFloat32Array()
		levels.resize(size.x * size.y)
		levels.fill(0.0)

	func fill_rect(x0: int, z0: int, x1: int, z1: int, surface_y_vox: float) -> void:
		if not is_finite(surface_y_vox):
			return
		for z in range(maxi(0, z0), mini(size.y, z1)):
			for x in range(maxi(0, x0), mini(size.x, x1)):
				levels[z * size.x + x] = surface_y_vox

	func build_liquid_mesh(max_run := 8) -> ArrayMesh:
		return VoxelLiquid.build_mesh(levels, size, scale, offset, max_run)

	func query_world_y(world_pos: Vector3) -> float:
		if not world_pos.is_finite() or size.x <= 0 or size.y <= 0:
			return -INF
		var vx := int(floor(world_pos.x / scale - offset.x))
		var vz := int(floor(world_pos.z / scale - offset.z))
		if vx < 0 or vz < 0 or vx >= size.x or vz >= size.y:
			return -INF
		var lvl := levels[vz * size.x + vx]
		if lvl <= 0.0:
			return -INF
		return (lvl + offset.y) * scale
