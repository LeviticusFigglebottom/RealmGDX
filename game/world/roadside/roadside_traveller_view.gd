class_name RoadsideTravellerView
extends Node3D
## Draws the region's road travellers (RoadsideTravellers, docs/cloud/l/ROADSIDE.md section 4) near the viewers: a
## bounded pool of at most `pool.people_max` figures (the AI director's CrowdRigFactory, one CrowdRig each, posed by a
## RigAnimator as the Belorgard road people are) and `pool.animals_max` beasts (one CreatureCrowd MultiMesh a species).
##
## Where everybody is comes from the roster as a pure function of the clock (RoadsideTravellers.members), so every
## player and every machine sees the same people; this node keeps only what drawing needs (the rigs it holds and the
## animation phase of each), and nothing that changes where anyone is. Viewers are every player slot's position.
## Per frame: one evaluation per group of the roster (a few dozen), the nearest groups within `draw_m` drawn.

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
var waits := false                   # cloud WE: hard weather. All but a patrol stand at the verge, their beasts by them, until it has gone by
var _aside := {}                     # group id -> 0 on the road .. 1 at the verge
var fright := RoadFright.new()    # cloud WE: who sees a beast of the wild (its `lv` is set by the AiDirector)
var afraid := {}                       # group id -> what RoadFright says of it now, for those near him
var _stood := {}                     # group id -> seconds of the roster's clock it has stood so
var struck := {}                     # cloud U: group id -> true: somebody has hold of one of them, or they are scattered: it stands where it is (RoadFolk)
var gone := {}                       # cloud U: group id -> true: struck down or scattered, on no road any more (RoadDead)
var turns := {}                      # cloud U: group id -> how often others have come in their place
const VERGE_M := 2.6
const VERGE_S := 5.0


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


## The beasts of the roster, [[species, outfits], ...]: made ahead by whoever makes the country's, not in the frame they come in sight.
func creatures() -> Array:
	var out := {}
	for ag: Dictionary in tv.roster if tv != null else []:
		if String(ag["species"]) != "":
			out["%s|%s" % [ag["species"], ag["outfit"]]] = [String(ag["species"]), [String(ag["outfit"])] if String(ag["outfit"]) != "" else []]
	return out.values()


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
	var first := _clock_was < 0.0 or absf(now_t - _clock_was) > 5.0      # a load, or hours slept away: they stand there already
	var gone_by := clampf(now_t - _clock_was, 0.0, 5.0) * pace if _clock_was >= 0.0 else 0.0
	if _clock_was >= 0.0 and now_t > _clock_was and pace < 1.0:
		lag += minf(now_t - _clock_was, 5.0) * (1.0 - pace)      # (hours slept away are not walked in the mud)
	_clock_was = now_t
	last_t = now_t - lag
	var draw_m := float(_pool.get("draw_m", 140.0))
	var drop_m := float(_pool.get("drop_m", 165.0))
	drawn = []
	afraid = {}
	fright.tick(dt)
	var near: Array = []
	for i in tv.roster.size():
		var gid := String((tv.roster[i] as Dictionary)["id"])
		if gone.has(gid) and not struck.has(gid):
			continue
		var stands := waits and String((tv.roster[i] as Dictionary)["kind"]) != "patrol"
		if stands or struck.has(gid):
			_stood[gid] = float(_stood.get(gid, 0.0)) + gone_by
		var ms: Array = tv.members(i, last_t - float(_stood.get(gid, 0.0)))
		if ms.is_empty():
			continue
		var side := move_toward(float(_aside.get(gid, 1.0 if stands and first else 0.0)), 1.0 if stands else 0.0, dt / VERGE_S)
		_aside[gid] = side
		if side > 0.0:
			for m0: Dictionary in ms:
				var fw: Vector2 = m0["fwd"]
				m0["pos"] = (m0["pos"] as Vector2) + Vector2(-fw.y, fw.x) * VERGE_M * smoothstep(0.0, 1.0, side)
		var p: Vector2 = ms[0]["pos"]
		if viewers.any(func(v: Variant) -> bool: return Vector2((v as Vector3).x, (v as Vector3).z).distance_to(p) <= drop_m):
			var ag0: Dictionary = tv.roster[i]
			var on: Vector2 = ms[0]["fwd"]
			var f := fright.of(i, Vector3(p.x, _ground(p.x, p.y), p.y), Vector3(on.x, 0.0, on.y), "guard" if String(ag0["kind"]) == "patrol" else String(ag0["role"]))
			if not f.is_empty():                       # (they walk to and fro by the clock: what they lose of it is where they are)
				afraid[gid] = f
				var run := BeastFear.num("run_mps") / maxf(0.1, float(ag0["speed"])) * float(f["way"])
				if not stands:
					_stood[gid] = float(_stood.get(gid, 0.0)) + gone_by
				_stood[gid] = float(_stood.get(gid, 0.0)) - gone_by * run
				var look := RoadFright.faces(f, Vector3(p.x, 0.0, p.y))
				for m1: Dictionary in ms:
					m1["fwd"] = Vector2(sin(look), cos(look)) if run == 0.0 else (m1["fwd"] as Vector2) * signf(run)
		var d := INF
		for v: Variant in viewers:
			var vp := v as Vector3
			d = minf(d, Vector2(vp.x, vp.z).distance_to(p))
		if d <= drop_m:
			near.append([i, d, ms])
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
		var led: Dictionary = rec.get("led", {})
		if not led.is_empty():                # cloud U: led by whoever has hold of them
			p = Vector2((led["pos"] as Vector3).x, (led["pos"] as Vector3).z)
			f = Vector2(sin(float(led["yaw"])), cos(float(led["yaw"])))
		r.visible = led.is_empty() or not bool(led["hide"])
		r.position = Vector3(p.x, _ground(p.x, p.y), p.y)
		r.rotation.y = atan2(f.x, f.y)
		var anim: RigAnimator = rec["anim"]
		var f0: Dictionary = afraid.get(String(ag["id"]), {})
		var going := 0.0 if waits and String(ag["kind"]) != "patrol" or struck.has(ag["id"]) else float(ag["speed"]) * pace
		if not f0.is_empty() and not struck.has(ag["id"]):
			going = 0.0 if float(f0["way"]) == 0.0 else BeastFear.num("run_mps")
		if not led.is_empty():
			going = float(led["speed"])
		rec["at"] = p
		rec["yaw"] = r.rotation.y
		rec["going"] = going
		anim.fear = &"" if f0.is_empty() or String(f0["phase"]) == "stand" else (&"startled" if going <= 0.0 else &"flees")
		anim.speed = going
		anim.local_vel = Vector3(0.0, 0.0, going)
		anim.on_floor = true
		anim.heading = r.rotation.y
		var due := r.pose_due(dt)
		if due <= 0.0:
			continue
		var pose := anim.evaluate(due)
		if rec.get("look") is NpcLook:
			pose = NpcAssembler.apply_posture(pose, rec["look"] as NpcLook, false, 7.0)
		if String(ag["kind"]) == "patrol":
			ResidentPoses.apply(pose, &"patrol", last_t)
		elif going <= 0.0:
			ResidentPoses.apply(pose, &"idle_look", last_t + float(int(m["n"])) * 2.3)
		r.set_pose(pose)


const TURN := 0x4000003          # so far apart are the numbers of those who came and those who come after them

## Others in place of group `id` (cloud U): the same way at the same hours, other faces.
func others(id: String, turn: int) -> void:
	if int(turns.get(id, 0)) == turn:
		return
	turns[id] = turn
	for k: String in _people.keys():
		if k.begins_with("roadside:%s:" % id):
			if _people[k].get("rig") != null and is_instance_valid(_people[k]["rig"]):
				(_people[k]["rig"] as Node).queue_free()
			_people.erase(k)
			if _rigs != null:
				_rigs.forget(k)


## The people of group `ag` as they are drawn now, [] while one of them is not made yet: [{rig, look, anim, at, yaw, going, led}].
func drawn_people(ag: Dictionary) -> Array:
	var out: Array = []
	for i in int(ag["people"]):
		var rec: Dictionary = _people.get(_key(ag, i), {})
		if rec.get("rig") == null or not rec.has("at"):
			return []
		out.append(rec)
	return out


func _look(ag: Dictionary, k: int) -> Dictionary:
	var pid := absi(String(ag["id"]).hash()) % 1000003 * 4 + k + int(turns.get(ag["id"], 0)) * TURN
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
		var f1: Dictionary = afraid.get(String(ag["id"]), {})
		var goes := 0.0 if waits or struck.has(ag["id"]) else float(ag["speed"]) * pace
		if not f1.is_empty() and not struck.has(ag["id"]):
			goes = 0.0 if float(f1["way"]) == 0.0 else BeastFear.num("run_mps")
		crowd.advance(_plays[key], "stand" if goes <= 0.0 else ("run" if goes > 2.6 and crowd.has_clip("run") else "walk"), dt, goes * dt, 0.3)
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
