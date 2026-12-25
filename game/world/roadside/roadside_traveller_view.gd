class_name RoadsideTravellerView
extends Node3D
## Draws the region's road travellers (RoadsideTravellers, docs/cloud/l/ROADSIDE.md section 4) near the viewers: a
## bounded pool of at most `pool.people_max` figures (the AI director's CrowdRigFactory, one CrowdRig each, posed by a
## RigAnimator as the Belorgard road people are) and `pool.animals_max` beasts (one CreatureCrowd MultiMesh a species).
##
## Where everybody is comes from the roster as a pure function of the clock (RoadsideTravellers.members), so every
## player and every machine sees the same people; this node keeps only what drawing needs (the rigs it holds and the
## animation phase of each), and nothing that changes where anyone is. Viewers are every player slot's position.
## Per frame: one evaluation per group that can be near (`_go_on`), the nearest groups within `draw_m` drawn.

var world: Object = null
var clock: ValleyClock = null
var tv = null                              # RoadsideTravellers
var visuals := true
var world_seed := 1
var _rigs: CrowdRigFactory = null
var _mat: Material = null
var _glow: Material = null
var _style: RigStyle = null
var _people := {}                          # rig key -> {rig, anim, look, ag}
var _crowds := {}                          # "species|outfit" -> CreatureCrowd
var _plays := {}                           # animal key -> CreatureCrowd.Play
var _pool := {}
var drawn: Array = []                      # [[group index, distance]] drawn this frame (tests, telemetry)
var last_t := 0.0
var pace := 1.0                      # cloud WE: what mud or snow leaves of their pace; the way not made good is `lag`
var lag := 0.0                       # seconds of the roster's clock lost so (they walk to and fro: only where they are changes)
var _clock_was := -1.0
var every_look := false              # a check: every group in every frame, as the rule says it
var looks := 0                       # groups asked for (tests)
var _gone := 0.0                     # metres the viewers and the fastest group have gone together
var _look_at := PackedFloat64Array() # by group: ask again when `_gone` is this
var _eyes := PackedVector2Array()    # where the viewers were
var _looked_t := 0.0
var _fastest := 0.1


func setup(p_world: Object, p_clock: ValleyClock, roadside: Object, opts: Dictionary = {}) -> void:
	name = "RoadsideTravellers"
	world = p_world
	clock = p_clock
	tv = roadside.get(&"travellers")
	visuals = bool(opts.get("visuals", true))
	world_seed = int(opts.get("world_seed", 1))
	_rigs = opts.get("rigs", null) as CrowdRigFactory
	_mat = opts.get("npc_mat", null) as Material
	_glow = opts.get("npc_glow", null) as Material
	_pool = (tv.rules as Dictionary).get("pool", {}) if tv != null else {}
	if visuals:
		_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle


## How far everybody together can have come since the last look: the viewers' way and the fastest group's. A group walks its route to and fro and
## waits at its ends, so one that is 900 m off is not near before that much has been gone; until then it is not asked for.
func _go_on(viewers: Array) -> void:
	var n: int = tv.roster.size()
	if _look_at.size() != n or _eyes.size() != viewers.size():
		_look_at.resize(n)
		_look_at.fill(-INF)
		_fastest = 0.1
		for ag: Dictionary in tv.roster:
			_fastest = maxf(_fastest, float(ag["speed"]))
	else:
		var step := 0.0
		for k in viewers.size():
			var e := viewers[k] as Vector3
			step = maxf(step, Vector2(e.x, e.z).distance_to(_eyes[k]))
		_gone += step + absf(last_t - _looked_t) * _fastest
	_looked_t = last_t
	_eyes.resize(viewers.size())
	for k in viewers.size():
		_eyes[k] = Vector2((viewers[k] as Vector3).x, (viewers[k] as Vector3).z)


## Metres to be gone before group `i`, its first member at `at`, can be within `drop_m`. The lane it keeps may change sides where the way bends or
## turns back: that is no more than the road's width.
func _gap(i: int, at: Vector2, viewers: Array, drop_m: float) -> float:
	var d := INF
	for v: Variant in viewers:
		d = minf(d, Vector2((v as Vector3).x, (v as Vector3).z).distance_to(at))
	return d - drop_m - 2.0 * float(tv.routes[int(tv.roster[i]["route"])]["hw"]) - 1.0


## Seconds of the valley clock (day and minute), as the roster counts them.
static func clock_seconds(c: ValleyClock) -> float:
	if c == null:
		return 0.0
	var mins := float(c.day()) * float(c.minutes_per_day) + fposmod(c.minute_f(), float(c.minutes_per_day))
	return mins * 60.0 / maxf(c.time_scale, 0.001)


func tick(dt: float, viewers: Array) -> void:
	if tv == null:
		return
	var now_t := clock_seconds(clock)
	if _clock_was >= 0.0 and now_t > _clock_was and pace < 1.0:
		lag += minf(now_t - _clock_was, 5.0) * (1.0 - pace)      # (hours slept away are not walked in the mud)
	_clock_was = now_t
	last_t = now_t - lag
	var draw_m := float(_pool.get("draw_m", 140.0))
	var drop_m := float(_pool.get("drop_m", 165.0))
	drawn = []
	var near: Array = []
	_go_on(viewers)
	for i in tv.roster.size():
		if _gone < _look_at[i] and not every_look:
			continue
		looks += 1
		_look_at[i] = -INF
		var ms: Array = tv.members(i, last_t)
		if ms.is_empty():
			_look_at[i] = _gone + _gap(i, tv.waits_at(i, last_t), viewers, drop_m)
			continue
		var p: Vector2 = ms[0]["pos"]
		var d := INF
		for v: Variant in viewers:
			var vp := v as Vector3
			d = minf(d, Vector2(vp.x, vp.z).distance_to(p))
		if d <= drop_m:
			near.append([i, d, ms])
		else:
			_look_at[i] = _gone + _gap(i, p, viewers, drop_m)
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) < float(b[1]) or (float(a[1]) == float(b[1]) and int(a[0]) < int(b[0])))
	var people_left := int(_pool.get("people_max", 10))
	var animals_left := int(_pool.get("animals_max", 24))
	var keep := {}
	var herd: Array = []
	for e: Array in near:
		var ag: Dictionary = tv.roster[int(e[0])]
		var held := _people.has(_key(ag, 0))
		if float(e[1]) > draw_m and not held:
			continue
		var np := int(ag["people"])
		if np > people_left:
			continue
		people_left -= np
		drawn.append([int(e[0]), float(e[1])])
		for m: Dictionary in e[2]:
			if String(m["what"]) == "person":
				keep[_key(ag, int(m["n"]))] = [ag, m]
			elif animals_left > 0:
				animals_left -= 1
				herd.append([ag, m])
	if not visuals:
		return
	_draw_people(keep, dt)
	_draw_animals(herd, dt)


func _key(ag: Dictionary, k: int) -> String:
	return "roadside:%s:%d" % [ag["id"], k]


func _ground(x: float, z: float) -> float:
	var reg: Variant = world.get(&"region") if world != null and is_instance_valid(world) else null
	if reg is Object and is_instance_valid(reg) and (reg as Object).has_method(&"ground_y"):
		return float((reg as Object).call(&"ground_y", x, z))
	return 0.0


func _draw_people(keep: Dictionary, dt: float) -> void:
	for k: String in _people.keys():
		if not keep.has(k):
			var rec: Dictionary = _people[k]
			if rec.get("rig") != null and is_instance_valid(rec["rig"]):
				(rec["rig"] as Node).queue_free()
			_people.erase(k)
			if _rigs != null:
				_rigs.forget(k)
	if _rigs == null:
		return
	for k: String in keep:
		var ag: Dictionary = keep[k][0]
		var m: Dictionary = keep[k][1]
		if not _people.has(k):
			_people[k] = {"rig": null}
		var rec: Dictionary = _people[k]
		if rec["rig"] == null:
			_rigs.request(k, _look(ag, int(m["n"])), {culture = StringName(String(ag["culture"])), wealth = &"common", variety = 1.0, gore = "off"})
			if _mat == null:
				_mat = RigBake.material()
			var got := _rigs.take(k, _mat, _glow)
			if got.is_empty() or got.get("rig") == null:
				continue
			var rig := got["rig"] as CrowdRig
			rig.name = "Road_" + k.replace(":", "_")
			add_child(rig)
			rig.set_casts_shadow(false)
			if int(m["n"]) == 0 and String(ag["hold"]) != "":
				rig.hold(&"weapon_r", AiProps.make_prop(StringName(String(ag["hold"]))))
			elif String(ag["kind"]) == "patrol":
				rig.hold(&"weapon_r", AiProps.make_prop(&"spear"))
			rec["rig"] = rig
			rec["anim"] = RigAnimator.new(_style)
			rec["look"] = got["look"]
		var r: CrowdRig = rec["rig"]
		var p: Vector2 = m["pos"]
		var f: Vector2 = m["fwd"]
		r.position = Vector3(p.x, _ground(p.x, p.y), p.y)
		r.rotation.y = atan2(f.x, f.y)
		var anim: RigAnimator = rec["anim"]
		anim.speed = float(ag["speed"]) * pace
		anim.local_vel = Vector3(0.0, 0.0, float(ag["speed"]) * pace)
		anim.on_floor = true
		var pose := anim.evaluate(dt)
		if rec.get("look") is NpcLook:
			pose = NpcAssembler.apply_posture(pose, rec["look"] as NpcLook, false, 7.0)
		if String(ag["kind"]) == "patrol":
			ResidentPoses.apply(pose, &"patrol", last_t)
		r.set_pose(pose)


func _look(ag: Dictionary, k: int) -> Dictionary:
	var pid := absi(String(ag["id"]).hash()) % 1000003 * 4 + k
	return {
		person_seed = world_seed * 7907 + pid,
		lineage_seed = pid + 1,
		culture = StringName(String(ag["culture"])),
		role = StringName(String(ag["role"])),
		wealth = &"common",
		sex = &"m" if RealmRng.draw_chance(world_seed, pid, RealmRng.STREAM_GEN_NAME, 3, 0, 0.5) else &"f",
		age_band = &"adult",
	}


func _draw_animals(herd: Array, dt: float) -> void:
	for c: CreatureCrowd in _crowds.values():
		c.begin()
	var seen := {}
	for e: Array in herd:
		var ag: Dictionary = e[0]
		var m: Dictionary = e[1]
		var sp := String(ag["species"])
		if sp == "":
			continue
		var ck := "%s|%s" % [sp, ag["outfit"]]
		if not _crowds.has(ck):
			var outfits: Array = [String(ag["outfit"])] if String(ag["outfit"]) != "" else []
			var c := CreatureCrowd.make("Roadside_" + ck.replace("|", "_"), sp, outfits, int(_pool.get("animals_max", 24)), false)
			add_child(c)
			_crowds[ck] = c
		var crowd: CreatureCrowd = _crowds[ck]
		var key := "%s:%d" % [ag["id"], int(m["n"])]
		seen[key] = true
		if not _plays.has(key):
			_plays[key] = CreatureCrowd.Play.new()
		var p: Vector2 = m["pos"]
		var f: Vector2 = m["fwd"]
		crowd.advance(_plays[key], "walk", dt, float(ag["speed"]) * dt, 0.3)
		crowd.add(Transform3D(Basis(Vector3.UP, atan2(f.x, f.y)), Vector3(p.x, _ground(p.x, p.y), p.y)), _plays[key], int(m["n"]) % 2)
	for c2: CreatureCrowd in _crowds.values():
		c2.finish()
	for k: String in _plays.keys():
		if not seen.has(k):
			_plays.erase(k)


func drawn_mesh_count() -> int:
	var n := 0
	for rec: Dictionary in _people.values():
		if rec.get("rig") != null:
			n += 1
	for c: CreatureCrowd in _crowds.values():
		if c.visible:
			n += 1
	return n


func teardown() -> void:
	for rec: Dictionary in _people.values():
		if rec.get("rig") != null and is_instance_valid(rec["rig"]):
			(rec["rig"] as Node).free()
	_people.clear()
	_plays.clear()
	_crowds.clear()
	for c in get_children():
		c.free()
	_rigs = null
	world = null
