class_name WildBestiary
extends DungeonBestiary
## One lair in the open country: the same bodies, minds, blows, arrows and loot as a dungeon's (DungeonBestiary), standing
## on the world's own ground instead of a level's floor cells. Between visitors they live: some sleep, one eats, the rest
## amble about the place. WildMonsters decides where a lair is and who keeps it; nothing here knows a species.

const CENTRE := Vector3(2048.0, 1024.0, 2048.0)     # the lair's middle in cells, so every cell near it is positive
const REACH_M := 60.0                 # ground further out than this is not theirs
const STEP_UP := 9                    # cells: a rise steeper than this between two steps is a wall
const AMBLE_MPS := 0.8
const DRAW_M := 150.0
const SNEAK_WAKES_M := 4.5            # a sleeper hears him this near when he creeps, and at `wake_m` when he does not

var wild: Object = null                # ground_y_at(x, z), is_walkable(pos)
var centre := Vector3.ZERO
var wake_m := 15.0
var species := ""
var lair := ""
var night_only := false
var life := Callable()                # (rec): who has a day of his own (BeastLairs) says where he is; without one it ambles
var _amble: Dictionary = {}            # uid -> {to: Vector3 cell, wait: float}
var _heights: Dictionary = {}          # Vector2i cell -> stand y (cells), or -1: the ground does not move


## `bodies`: [{species, pos: Vector3, yaw, leads}], placed by WildMonsters. `name_of`: the key its bodies' ids start with.
func setup_wild(p_world: Object, name_of: String, bodies: Array, p_centre: Vector3, p_seed: int, build_visuals: bool, md: MonsterData) -> void:
	name = "Wild_%s" % name_of
	wild = p_world
	centre = p_centre
	world_seed = p_seed
	dungeon_seed = p_seed
	local_off = Vector3.ZERO
	world_base = p_centre - CENTRE * S
	top_level = true                      # the bodies are drawn from this node's own place, as a level's are from its root
	position = world_base
	monster_data = md
	var rows: Array = []
	var roster: Array = []
	var seen := {}
	for i in bodies.size():
		var b: Dictionary = bodies[i]
		var sid := String(b.species)
		var res := md.resolve_species(sid)
		var c := world_to_cell(b.pos as Vector3)
		rows.append({id = "wild_%s_%d" % [name_of, i + 1], uid = i + 1, species = sid, display_name = String(res.get("display_name", sid.capitalize())), room_id = name_of, matter = "",
			hoard = DungeonOccupants._hoard_of(res), cell = Vector3i(roundi(c.x), roundi(c.y), roundi(c.z)), yaw = float(b.yaw)})
		if not seen.has(sid):
			seen[sid] = true
			roster.append({species = sid, count = [1, 1], where = "hero_room" if bool(b.get("leads", false)) else "side_room", matter = ""})
	_roster = roster
	layout = {ok = not rows.is_empty(), occupants = rows, lair_rooms = {}, errors = [], layout_hash = ""}
	_bounds_lo = p_centre - Vector3(REACH_M, 40.0, REACH_M)
	_bounds_hi = p_centre + Vector3(REACH_M, 40.0, REACH_M)
	add_to_group(PROJECTILE_GROUP)
	place.floor_fn = _place_floor
	place.barred_fn = _place_barred
	_spawn_occupants()
	for rec: Dictionary in occupants:
		rec.lurk = false                  # there is no ceiling to cling to out here
	if build_visuals:
		_build_visuals(MonsterPalette.new(md.palette_groups))
		for c: Node in get_children():
			if c is GeometryInstance3D:
				(c as GeometryInstance3D).visibility_range_end = DRAW_M
				(c as GeometryInstance3D).layers = 1


func _place_floor(p: Vector3) -> Dictionary:
	var gy := float(wild.call(&"ground_y_at", p.x, p.z))
	return {"y": gy, "lava": false} if is_finite(gy) else {}


func _place_barred(a: Vector3, b: Vector3) -> bool:
	return is_inside_tree() and HitSweeper.world_blocks(get_world_3d().direct_space_state, a + Vector3(0.0, 0.8, 0.0), Vector3(b.x, a.y + 0.8, b.z))


## The nearest place to stand on the column of `c`, or (-1, -1, -1): the world's ground, unless it is water, a cliff or
## too far from home.
func _stand_at(c: Vector3) -> Vector3i:
	var col := Vector2i(roundi(c.x), roundi(c.z))
	var y := int(_heights.get(col, -2))
	if y == -2:
		y = -1
		var w := cell_to_world(Vector3(col.x, c.y, col.y))
		if Vector2(w.x - centre.x, w.z - centre.z).length() < REACH_M:
			var gy := float(wild.call(&"ground_y_at", w.x, w.z))
			if is_finite(gy) and bool(wild.call(&"is_walkable", Vector3(w.x, gy, w.z))):
				y = roundi(world_to_cell(Vector3(w.x, gy, w.z)).y)
		_heights[col] = y
	if y < 0 or absi(y - roundi(c.y)) > STEP_UP:
		return Vector3i(-1, -1, -1)
	return Vector3i(col.x, y, col.y)


const GroundLean := preload("res://creatures/ground_lean.gd")

## What goes on four legs or lies leans with its hill; what stands on two does not.
func _on_slope(rec: Dictionary, at: Vector3, clip: String, dt: float) -> Basis:
	var lies := clip in ["dead", "rest", "sleep", "heap"]
	if clip == "fly" or not lies and not _on_fours(String(rec.figure)):
		return Basis.IDENTITY
	var st := MonsterLook.stature(String(rec.figure))
	var w := world_base + at
	if not rec.has("leans"):
		rec["leans"] = {}
	return GroundLean.follow(rec["leans"] as Dictionary, Vector2(w.x, w.z), float(rec.drawn_yaw), float(st.get("height", 1.0)) * float(rec.size_k), lies, dt,
		func(x: float, z: float) -> float: return float(wild.call(&"ground_y_at", x, z)))


## Longer than high; the wolf and the spider state no stature, their feet tell it.
static func _on_fours(figure: String) -> bool:
	var st := MonsterLook.stature(figure)
	if st.has("length"):
		return float(st["length"]) >= float(st.get("height", 1.0))
	var f := CreatureGround.feet(figure)
	return f.y + f.z > 0.6


func wake_radius(rec: Dictionary, row: Dictionary) -> float:
	var sees := maxf(wake_m, float(rec.front_m) * 3.0)       # a great one sees him from further off
	var asleep := not bool(rec.awake) and String(rec.get("doing", "")) == "rest"
	if String(row.get("gait", "")) == "sneak":
		return SNEAK_WAKES_M if asleep else sees * 0.5
	return (sees * 0.75 if asleep else sees) * float(row.get("scent", 1.0))      # cloud WE: fog and storm hide him from it


func _ai_step(rows: Array, out: Dictionary) -> void:
	var k := float((rows[0] as Dictionary).get("scent", 1.0)) if not rows.is_empty() else 1.0
	for rec: Dictionary in occupants:
		(rec.ai as MonsterAI).sight_k = k
	super._ai_step(rows, out)
	for rec: Dictionary in occupants:
		if bool(rec.alive) and not bool(rec.awake):
			_live(rec)


## What it does with nobody about.
func _live(rec: Dictionary) -> void:
	if life.is_valid():
		life.call(rec)
		return
	var uid := int(rec.uid)
	if posmod(uid, 3) == 0:
		rec.doing = "rest"
		return
	var a: Dictionary = _amble.get(uid, {"n": 0, "wait": 2.0 + float(uid % 5), "to": Vector3(rec.home)})
	_amble[uid] = a
	var d := Vector3(float(a.to.x) - float(rec.cell.x), 0.0, float(a.to.z) - float(rec.cell.z))
	if float(a.wait) > 0.0:
		a.wait = float(a.wait) - 1.0 / AI_HZ
		rec.doing = "feed" if posmod(uid + int(a.n), 3) == 1 else "stand"
		if float(a.wait) <= 0.0:
			a.n = int(a.n) + 1
			var ang := RealmRng.draw_float_range(world_seed, uid, RealmRng.STREAM_MON_SPAWN, 9000 + int(a.n), 0, 0.0, TAU)
			var r := RealmRng.draw_float_range(world_seed, uid, RealmRng.STREAM_MON_SPAWN, 9000 + int(a.n), 1, 1.0, 6.0)
			a.to = Vector3(rec.home) + Vector3(cos(ang), 0.0, sin(ang)) * r / S
		return
	rec.doing = "walk"
	if d.length() < 3.0 or int(a.get("stuck", 0)) > 12:
		a.wait = 5.0 + RealmRng.draw_float_range(world_seed, uid, RealmRng.STREAM_MON_SPAWN, 9000 + int(a.n), 2, 0.0, 9.0)
		a.stuck = 0
		return
	var before := Vector3(rec.cell)
	rec.cell = _move_clamped(rec, before, before + d.normalized() * minf(d.length(), AMBLE_MPS / AI_HZ / S))
	a.stuck = int(a.get("stuck", 0)) + 1 if Vector3(rec.cell).distance_to(before) < 0.2 else 0
	rec.yaw = lerp_angle(float(rec.yaw), atan2(d.x, d.z), 0.35)


## Metres from `p` to the nearest of them alive (INF when none is).
func nearest_m(p: Vector3) -> float:
	var best := INF
	for rec: Dictionary in occupants:
		if bool(rec.alive):
			best = minf(best, cell_to_world(rec.cell).distance_to(p))
	return best
