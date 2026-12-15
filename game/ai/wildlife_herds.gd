class_name WildlifeHerds
extends Node3D
## Deer, rabbits and birds in the valley's wilds (AI spec 4, data/ai/wildlife.json). Animals are placed once per
## 64 m cell from the world seed, graze, lift their heads when somebody comes near, and bolt at a distance that
## depends on how the nearest player is moving: a sneaking hunter gets to 6 m of a deer, a sprinting one is seen
## at 21 m. Each species is ONE MultiMesh, so the whole valley's wildlife is three draw calls.
##
## The stag herd and the wolf pack stay in valley_combat_encounters.gd (they can be hunted and can fight); this
## file gives them the same gait radii through flee_radius(). Decision D-16: only deer, rabbits and birds are
## placed; the biome's fox, boar and small fauna wait for the Gear track's animal rigs (request G-3).

const GRAZE := 0
const WARY := 1
const FLEE := 2
const SPECIES := ["deer", "rabbit", "birds"]
const DRAW_RADIUS_M := {"deer": 150.0, "rabbit": 60.0, "birds": 90.0}
const MM_CAP := {"deer": 48, "rabbit": 48, "birds": 96}


class Animal extends RefCounted:
	var id := 0
	var species := ""
	var herd := 0
	var home := Vector2.ZERO
	var pos := Vector2.ZERO
	var y := 0.0
	var yaw := 0.0
	var state := 0
	var t := 0.0              # time in the current state
	var head_down := true
	var beat := 0.0           # next graze change
	var flee_to := Vector2.ZERO
	var flee_speed := 8.0
	var delay := 0.0          # herd follow delay
	var lift := 0.0           # birds: height above ground
	var calm := 0.0
	var n := 0


var world: Object = null
var world_seed := 1
var visuals := true
var animals: Array[Animal] = []
var counts := {"deer": 0, "rabbit": 0, "birds": 0, "fleeing": 0, "wary": 0, "drawn": 0}
var keep_out: Array = []       # [{c: Vector2, r: float, what}]
var flee_events := 0

var _doc: Dictionary = {}
var _flee: Dictionary = {}     # species -> {gait: metres}
var _wary_mult := 1.6
var _bounds := 225.0
var _mm: Dictionary = {}       # species -> MultiMeshInstance3D
var _torn_down := false
var _combat_at := Vector3.INF
var _slice := 0


func setup(p_world: Object, opts: Dictionary = {}) -> void:
	world = p_world if (p_world != null and is_instance_valid(p_world)) else null
	world_seed = int(opts.get("world_seed", 1))
	visuals = bool(opts.get("visuals", true))
	_doc = AiData.load_doc("wildlife")
	_wary_mult = float(_doc.get("wary_at_flee_mult", 1.6))
	for a_v: Variant in (_doc.get("animals", []) as Array):
		var a := a_v as Dictionary
		_flee[String(a["id"])] = a["flee_m"]
	_place_all(opts.get("landmarks", {}) as Dictionary)
	if visuals:
		_mm["deer"] = _make_mm("Deer", _deer_mesh(false), int(MM_CAP["deer"]))
		_mm["deer_graze"] = _make_mm("DeerGrazing", _deer_mesh(true), int(MM_CAP["deer"]))
		_mm["rabbit"] = _make_mm("Rabbits", _rabbit_mesh(), int(MM_CAP["rabbit"]))
		_mm["birds"] = _make_mm("Birds", _bird_mesh(), int(MM_CAP["birds"]))


func teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	animals.clear()
	_mm.clear()
	for c in get_children():
		remove_child(c)
		c.free()
	world = null


func _exit_tree() -> void:
	teardown()


func _make_mm(n: String, mesh: Mesh, cap: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.name = n
	mi.multimesh = mm
	mi.material_override = AiProps.material()
	# Small animals cast no shadow (each cascade would cost a call); deer cast one MultiMesh shadow.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if n.begins_with("Deer") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-300, -40, -300), Vector3(600, 140, 600))
	add_child(mi)
	return mi


static func _deer_mesh(grazing: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coat := Color(0.55, 0.39, 0.24)
	var belly := Color(0.74, 0.66, 0.52)
	var dark := Color(0.30, 0.21, 0.14)
	AiProps.add_box(st, Vector3(0, 15, 0), Vector3(5, 6, 15), coat)
	AiProps.add_box(st, Vector3(0, 12.5, 0), Vector3(4, 1, 12), belly)
	for lz: float in [-6.0, 6.0]:
		for lx: float in [-1.5, 1.5]:
			AiProps.add_box(st, Vector3(lx, 6, lz), Vector3(1, 12, 1), dark)
	if grazing:
		# Neck down, nose in the grass.
		AiProps.add_box(st, Vector3(0, 12, 9.5), Vector3(3, 8, 3), coat)
		AiProps.add_box(st, Vector3(0, 6, 11), Vector3(3, 6, 3), coat)
		AiProps.add_box(st, Vector3(0, 2, 12), Vector3(2, 3, 2), dark)
		AiProps.add_box(st, Vector3(-1.5, 9, 9.5), Vector3(1, 1, 2), coat)
		AiProps.add_box(st, Vector3(1.5, 9, 9.5), Vector3(1, 1, 2), coat)
	else:
		AiProps.add_box(st, Vector3(0, 19.5, 8), Vector3(3, 7, 3), coat)
		AiProps.add_box(st, Vector3(0, 23, 10.5), Vector3(3, 3, 6), coat)
		AiProps.add_box(st, Vector3(0, 22.5, 14), Vector3(2, 2, 1), dark)
		AiProps.add_box(st, Vector3(-1.5, 25.5, 8.5), Vector3(1, 2, 1), coat)
		AiProps.add_box(st, Vector3(1.5, 25.5, 8.5), Vector3(1, 2, 1), coat)
	AiProps.add_box(st, Vector3(0, 16.5, -8), Vector3(2, 2, 1), belly)
	return st.commit()


static func _rabbit_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coat := Color(0.50, 0.42, 0.33)
	AiProps.add_box(st, Vector3(0, 2, 0), Vector3(3, 3, 5), coat)
	AiProps.add_box(st, Vector3(0, 4, 3), Vector3(2, 2, 2), coat)
	AiProps.add_box(st, Vector3(-0.5, 6, 2.5), Vector3(0.5, 2, 1), coat)
	AiProps.add_box(st, Vector3(0.5, 6, 2.5), Vector3(0.5, 2, 1), coat)
	AiProps.add_box(st, Vector3(0, 2.5, -3), Vector3(1, 1, 1), Color(0.86, 0.83, 0.78))
	return st.commit()


static func _bird_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := Color(0.20, 0.19, 0.20)
	AiProps.add_box(st, Vector3(0, 2, 0), Vector3(2, 2, 4), body)
	AiProps.add_box(st, Vector3(0, 3.5, 2), Vector3(1.5, 1.5, 1.5), body)
	AiProps.add_box(st, Vector3(0, 3.3, 3.2), Vector3(0.5, 0.5, 1), Color(0.72, 0.58, 0.22))
	AiProps.add_box(st, Vector3(0, 2.6, 0), Vector3(7, 0.5, 2), Color(0.27, 0.26, 0.28))
	AiProps.add_box(st, Vector3(0, 2, -2.8), Vector3(1.5, 0.5, 2), body)
	return st.commit()


# ------------------------------------------------------------------ placement

func _ground(x: float, z: float) -> float:
	if world != null and world.has_method(&"ground_y_at"):
		return float(world.call(&"ground_y_at", x, z))
	return 0.0


func _place_ok(p: Vector2) -> bool:
	if absf(p.x) > _bounds or absf(p.y) > _bounds:
		return false
	for k: Dictionary in keep_out:
		if p.distance_to(k["c"] as Vector2) < float(k["r"]):
			return false
	if world != null:
		var ls: Variant = world.get(&"landscape")
		if ls != null and (ls as Object).has_method(&"_query_river_info"):
			if ((ls as Object).call(&"_query_river_info", p.x, p.y) as Vector2).x < 3.0:
				return false
			if ((ls as Object).call(&"_query_road_info", p.x, p.y) as Vector2).x < 2.0:
				return false
	return true


func _place_all(landmarks: Dictionary) -> void:
	var pl: Dictionary = _doc.get("placement", {}) as Dictionary
	_bounds = float(pl.get("bounds_m", 225.0))
	var cell := float(pl.get("cell_m", 64.0))
	var lm: Dictionary = landmarks
	if lm.is_empty() and world != null and world.has_method(&"get_landmarks"):
		lm = world.call(&"get_landmarks") as Dictionary
	for k_v: Variant in (pl.get("keep_out", []) as Array):
		var k := k_v as Dictionary
		if k.has("xz"):
			keep_out.append({"c": AiData.v2(k["xz"]), "r": float(k["radius_m"]), "what": String(k["what"])})
		for name_v: Variant in (k.get("from_landmarks", []) as Array):
			var l: Variant = lm.get(String(name_v), null)
			var c := Vector2.ZERO
			if l is Vector3:
				c = Vector2((l as Vector3).x, (l as Vector3).z)
			elif l is Dictionary and (l as Dictionary).has("pos"):
				var lp: Vector3 = (l as Dictionary)["pos"]
				c = Vector2(lp.x, lp.z)
			elif String(name_v) != "village_center":
				continue
			keep_out.append({"c": c, "r": float(k["radius_m"]), "what": String(k["what"])})
	# The stag herd keeps its own ground (it lives in the combat encounters).
	for h_v: Variant in (pl.get("fixed_herds", []) as Array):
		var h := h_v as Dictionary
		keep_out.append({"c": AiData.v2(h["xz"]), "r": float(h.get("radius_m", 28.0)), "what": "stag herd"})
	var half := int(ceil(_bounds / cell))
	var herd := 0
	for cz in range(-half, half):
		for cx in range(-half, half):
			var eid := ((cx + 64) << 8) | (cz + 64)
			var cur := RealmRng.Cursor.new(world_seed, eid, RealmRng.STREAM_MON_SPAWN, 0)
			var roll := cur.next_f01()
			var species := ""
			var n := 0
			if roll < 0.22:
				species = "deer"
				n = cur.next_int_range(3, 5)
			elif roll < 0.50:
				species = "rabbit"
				n = cur.next_int_range(1, 3)
			elif roll < 0.86:
				species = "birds"
				n = cur.next_int_range(3, 6)
			else:
				continue
			var centre := Vector2((float(cx) + cur.next_range(0.2, 0.8)) * cell, (float(cz) + cur.next_range(0.2, 0.8)) * cell)
			if not _place_ok(centre):
				continue
			herd += 1
			var spread := 5.0 if species == "deer" else (2.5 if species == "rabbit" else 3.5)
			for i in n:
				if int(counts[species]) >= int(MM_CAP[species]):
					break
				var ang := cur.next_range(0.0, TAU)
				var p := centre + Vector2(cos(ang), sin(ang)) * cur.next_range(0.6, spread)
				if not _place_ok(p):
					continue
				var a := Animal.new()
				a.id = eid * 8 + i
				a.species = species
				a.herd = herd
				a.home = p
				a.pos = p
				a.yaw = cur.next_range(0.0, TAU)
				a.y = _ground(p.x, p.y)
				a.beat = cur.next_range(1.0, 8.0)
				a.head_down = cur.next_f01() < 0.7
				animals.append(a)
				counts[species] = int(counts[species]) + 1


# ------------------------------------------------------------------ behaviour

## How close a player moving at `gait` may come before `species` bolts (spec 4.2).
func flee_radius(species: String, gait: String) -> float:
	var f: Dictionary = _flee.get(species, _flee.get("deer", {})) as Dictionary
	return float(f.get(gait, f.get("run", 13.0)))


## The gait of a player slot's actor: sneak (crouched), walk, run or sprint.
static func gait_of(actor: Object) -> String:
	if actor == null or not is_instance_valid(actor):
		return "run"
	if bool(actor.get(&"crouched")):
		return "sneak"
	var v: Variant = actor.get(&"velocity")
	var sp := Vector2((v as Vector3).x, (v as Vector3).z).length() if v is Vector3 else 0.0
	if bool(actor.get(&"sprint")) and sp > 3.4:
		return "sprint"
	if sp < 0.2:
		return "sneak"       # standing still frightens nothing more than a crouch does
	return "walk" if sp < 3.4 else "run"


## A fight within 30 m scatters everything (spec 4.3).
func notify_combat(at: Vector3) -> void:
	_combat_at = at


## `threats`: [{pos: Vector3, gait: String}] one per player slot.
func tick(dt: float, threats: Array) -> void:
	if _torn_down:
		return
	var tr: Dictionary = _doc.get("triggers", {}) as Dictionary
	var re: Dictionary = _doc.get("reactions", {}) as Dictionary
	var calm_after := float((re.get("wary", {}) as Dictionary).get("calm_after_s", 6.0))
	var combat_r := float(tr.get("combat_flee_m", 30.0))
	var fleeing := 0
	var wary := 0
	var bolted: Dictionary = {}     # herd -> position of the first to bolt this tick
	for a: Animal in animals:
		a.t += dt
		var near := INF
		var near_p := Vector2.ZERO
		var radius := 0.0
		for th_v: Variant in threats:
			var th := th_v as Dictionary
			var tp: Vector3 = th["pos"]
			var d := a.pos.distance_to(Vector2(tp.x, tp.z))
			var r := flee_radius(a.species, String(th.get("gait", "run")))
			if d - r < near - radius:
				near = d
				radius = r
				near_p = Vector2(tp.x, tp.z)
		if _combat_at != Vector3.INF:
			var dc := a.pos.distance_to(Vector2(_combat_at.x, _combat_at.z))
			if dc < combat_r and a.state != FLEE:
				near = dc
				radius = combat_r
				near_p = Vector2(_combat_at.x, _combat_at.z)
		match a.state:
			GRAZE:
				if near <= radius:
					_bolt(a, near_p, 0.0, re)
					bolted[a.herd] = near_p
				elif near <= radius * _wary_mult:
					a.state = WARY
					a.t = 0.0
					a.calm = 0.0
					a.head_down = false
				else:
					_graze(a, dt, re)
			WARY:
				wary += 1
				a.yaw = lerp_angle(a.yaw, atan2(near_p.x - a.pos.x, near_p.y - a.pos.y), clampf(dt * 5.0, 0.0, 1.0)) if near < INF else a.yaw
				if near <= radius:
					_bolt(a, near_p, 0.0, re)
					bolted[a.herd] = near_p
				elif near > radius * _wary_mult:
					a.calm += dt
					if a.calm >= calm_after:
						a.state = GRAZE
						a.t = 0.0
				else:
					a.calm = 0.0
			FLEE:
				fleeing += 1
				if a.delay > 0.0:
					a.delay -= dt
					continue
				var to := a.flee_to - a.pos
				var dist := to.length()
				if dist < 0.6:
					a.state = WARY if near < radius * _wary_mult else GRAZE
					a.t = 0.0
					a.calm = 0.0
					a.home = a.pos
					a.lift = 0.0
					a.y = _ground(a.pos.x, a.pos.y)
					continue
				var dir := to / dist
				if a.species == "rabbit":
					dir = dir.rotated(sin(a.t * 9.0 + float(a.id)) * 0.7)     # the zig-zag dash
				a.pos += dir * minf(dist, a.flee_speed * dt)
				a.yaw = atan2(dir.x, dir.y)
				a.y = _ground(a.pos.x, a.pos.y)
				if a.species == "birds":
					a.lift = minf(9.0, a.lift + dt * 5.0) if dist > 8.0 else maxf(0.0, a.lift - dt * 6.0)
	# The rest of a herd follows the first to bolt, 0.3 s behind.
	if not bolted.is_empty():
		var follow := float((re.get("flee_deer", {}) as Dictionary).get("herd_follow_s", 0.3))
		for a: Animal in animals:
			if a.state != FLEE and bolted.has(a.herd):
				_bolt(a, bolted[a.herd] as Vector2, follow, re)
	_combat_at = Vector3.INF
	counts["fleeing"] = fleeing
	counts["wary"] = wary
	if visuals:
		_draw(threats)


func _graze(a: Animal, dt: float, re: Dictionary) -> void:
	a.beat -= dt
	if a.beat > 0.0:
		return
	a.n += 1
	var g: Dictionary = re.get("grazing", {}) as Dictionary
	a.head_down = not a.head_down
	var span: Array = (g.get("head_down_s", [4, 10]) if a.head_down else g.get("head_up_s", [1, 2])) as Array
	a.beat = RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_BESTIARY, a.n, 0, float(span[0]), float(span[1]))
	if a.head_down:
		# A step or two between mouthfuls, never far from where the herd was placed.
		var step: Array = g.get("step_m", [0.5, 1.0]) as Array
		var ang := RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_BESTIARY, a.n, 1, 0.0, TAU)
		var d := RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_BESTIARY, a.n, 2, float(step[0]), float(step[1]))
		var p := a.pos + Vector2(sin(ang), cos(ang)) * d
		if p.distance_to(a.home) < 6.0 and _place_ok(p):
			a.pos = p
			a.yaw = ang
			a.y = _ground(p.x, p.y)


func _bolt(a: Animal, from: Vector2, delay: float, re: Dictionary) -> void:
	var key := "flee_deer" if a.species == "deer" else ("flee_rabbit" if a.species == "rabbit" else "flee_birds")
	var r: Dictionary = re.get(key, {}) as Dictionary
	var dr: Array = r.get("distance_m", [20, 40]) as Array
	a.n += 1
	var dist := RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_HUNT, a.n, 0, float(dr[0]), float(dr[1]))
	var away := a.pos - from
	away = away.normalized() if away.length() > 0.05 else Vector2(sin(a.yaw), cos(a.yaw))
	away = away.rotated(RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_HUNT, a.n, 1, -0.35, 0.35))
	var to := a.pos + away * dist
	# Never into the town, a camp or the river: turn along the edge instead.
	var tries := 0
	while not _place_ok(to) and tries < 6:
		tries += 1
		away = away.rotated(0.6 if (a.id & 1) == 0 else -0.6)
		to = a.pos + away * dist
	a.flee_to = Vector2(clampf(to.x, -_bounds, _bounds), clampf(to.y, -_bounds, _bounds))
	var sp: Array = r.get("speed_mps", [7, 9] if a.species == "deer" else ([6, 8] if a.species == "rabbit" else [8, 11])) as Array
	a.flee_speed = RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_HUNT, a.n, 2, float(sp[0]), float(sp[1]))
	a.state = FLEE
	a.t = 0.0
	a.delay = delay
	a.head_down = false
	flee_events += 1


func _draw(threats: Array) -> void:
	var n := {"deer": 0, "deer_graze": 0, "rabbit": 0, "birds": 0}
	for a: Animal in animals:
		var near := INF
		for th_v: Variant in threats:
			var tp: Vector3 = (th_v as Dictionary)["pos"]
			near = minf(near, a.pos.distance_to(Vector2(tp.x, tp.z)))
		if threats.is_empty():
			near = 0.0
		if near > float(DRAW_RADIUS_M[a.species]):
			continue
		var key := a.species
		var pitch := 0.0
		var bob := 0.0
		if a.state == FLEE and a.delay <= 0.0:
			# A bounding gait: the body rocks and leaves the ground.
			var ph := a.t * (9.0 if a.species != "birds" else 14.0) + float(a.id)
			pitch = sin(ph) * (0.16 if a.species == "deer" else 0.3)
			bob = absf(sin(ph)) * (0.22 if a.species == "deer" else 0.12)
		elif a.head_down and a.state == GRAZE:
			if a.species == "deer":
				key = "deer_graze"
			elif a.species == "birds":
				pitch = 0.5           # pecking
		var i := int(n[key])
		if i >= (_mm[key] as MultiMeshInstance3D).multimesh.instance_count:
			continue
		var bas := Basis(Vector3.UP, a.yaw) * Basis(Vector3.RIGHT, pitch)
		(_mm[key] as MultiMeshInstance3D).multimesh.set_instance_transform(i,
			Transform3D(bas, Vector3(a.pos.x, a.y + bob + a.lift, a.pos.y)))
		n[key] = i + 1
	var total := 0
	for key: String in _mm.keys():
		var mi := _mm[key] as MultiMeshInstance3D
		mi.multimesh.visible_instance_count = int(n[key])
		mi.visible = int(n[key]) > 0
		total += int(n[key])
	counts["drawn"] = total


func nearest(species: String, to: Vector3) -> Animal:
	var best: Animal = null
	var bd := INF
	for a: Animal in animals:
		if a.species == species:
			var d := a.pos.distance_to(Vector2(to.x, to.z))
			if d < bd:
				bd = d
				best = a
	return best


func drawn_mesh_count() -> int:
	var n := 0
	for sp: String in _mm.keys():
		if (_mm[sp] as MultiMeshInstance3D).visible:
			n += 1
	return n
