extends SceneTree
## A rule for every house: whoever lives in it or calls at it goes in and out by the door and up the steps. Every form of every people
## (CultureForms.LOT_SIZES) and every home a people raises (settlement_rules.json town_cultures), grown, with its real collision:
##   P the player's body walks from the step before the door to the step in, turns, and walks out again;
##   R a resident of SettlementCrowd, set down by the crowd's own code along its way home and out, stands on what is there (not in the
##     steps, not over them) and nothing of the house stands in its body;
##   planted: a bar of eave across the door, a step too high: each is caught for the player and for the resident.
## A house form added later is asked by itself, as long as it stands in one of the two lists.
##   godot --headless --fixed-fps 60 --path game --script res://world/settlement/tests/test_house_entries.gd -- [types=stilt_house,villa] [seeds=101,202]

const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
const MIN_DEPTH_M := 0.55
const FOOT_OFF_M := 0.2                 # a resident's foot may lie so far from what it stands on (a step's own height and a little)

var fails := 0
var _mat := StandardMaterial3D.new()


func _ok(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	fails += 0 if ok else 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## {type: the peoples that raise it}
static func forms() -> Dictionary:
	var out := {}
	for t: StringName in CultureForms.LOT_SIZES:
		out[String(t)] = ""
	var towns: Dictionary = SettlementPlanner.rules()["town_cultures"]
	for people: String in towns:
		if not (towns[people] is Dictionary):
			continue
		var rows: Array = ((towns[people] as Dictionary).get("homes", []) as Array).duplicate()
		rows.append_array(((towns[people] as Dictionary).get("district_homes", {}) as Dictionary).values())
		for row: Array in rows:
			for h: Array in row:
				if String(out.get(String(h[0]), "")) == "":
					out[String(h[0])] = "hearthfolk" if people == "default" else people
	return out


func _run() -> void:
	var only: Array = []
	var seeds: Array = [101, 202]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("types="):
			only = Array(a.trim_prefix("types=").split(","))
		elif a.begins_with("seeds="):
			seeds = Array(a.trim_prefix("seeds=").split(",")).map(func(x: String) -> int: return int(x))
	var all := forms()
	var ids: Array = all.keys()
	ids.sort()
	var n := 0
	var raised := 0
	var bad_p: Array = []
	var bad_r: Array = []
	var no_door: Array = []
	var stilts: Array = []
	var ground: Array = []
	for t: String in ids:
		if not only.is_empty() and not only.has(t):
			continue
		for sd: int in seeds:
			var h := _house(t, sd, String(all[t]))
			if h.is_empty():
				no_door.append("%s %d" % [t, sd])
				continue
			n += 1
			if float(h["door"]["floor_y"]) - float(h["door"]["ground_y"]) > 0.5:
				raised += 1
				stilts = h["all"] if stilts.is_empty() else stilts
			elif ground.is_empty():
				ground = h["all"]
			var p := await _player(h, [])
			if p != "":
				bad_p.append("%s %d: %s" % [t, sd, p])
			var r := await _resident(h, [])
			if r != "":
				bad_r.append("%s %d: %s" % [t, sd, r])
	print("     %d houses of %d forms, %d of them up steps" % [n, ids.size(), raised])
	_ok(no_door.is_empty(), "every form has a door that is known %s" % [no_door])
	_ok(bad_p.is_empty(), "the player's body goes in and out of every one of %d houses by its door %s" % [n, bad_p])
	_ok(bad_r.is_empty(), "a resident goes home and out again at every one, on the steps and through nothing %s" % [bad_r])
	if only.is_empty():
		_ok(raised >= 2 * seeds.size(), "%d houses stand over steps" % raised)
		for case: Array in [["a house on piles", stilts], ["a house on the ground", ground]]:
			var h2 := {"part": case[1][0], "pf": case[1][1], "door": case[1][2]}
			var dr: Dictionary = h2["door"]
			var od: Vector3 = dr["out_dir"]
			var eave := [Vector3(dr["door"]) + od * 0.45 + Vector3(0, 1.2, 0), Vector3(3.0, 0.3, 0.3)]
			var kerb := [Vector3(dr["outside"]) - od * 0.45 + Vector3(0, 0.25, 0), Vector3(3.0, 0.5, 0.3)]
			for pl: Array in [["an eave across the door", eave], ["a step too high", kerb]]:
				var rp := await _player(h2, pl[1])
				var rr := await _resident(h2, pl[1])
				_ok(rp != "" and rr != "", "planted at %s: %s is caught (player: %s; resident: %s)" % [case[0], pl[0], rp, rr])
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _house(t: String, sd: int, people: String) -> Dictionary:
	var part := {"id": "form_%s_%d" % [t, sd], "kind": "structure", "type": t, "pos": Vector2(40, 40), "rot": 0, "seed": sd, "y": 20.0,
		"style": {"culture": people if people != "" else "hearthfolk", "biome": "temperate_meadow", "wealth": 2}}
	var job := CraftJob.new()
	job.start([part])
	job.wait()
	var pf: Dictionary = job.built[0]
	if SettlementDoors.learn(part, pf).is_empty():
		return {}
	var b := {"id": part["id"], "pos": part["pos"], "rot": 0, "y": 20.0, "door": Vector2(40, 44), "role": "home"}
	var dr := SettlementDoors.door_of({"id": "forms"}, b, part)
	return {"part": part, "pf": pf, "door": dr, "all": [part, pf, dr]}


## The house's collision on level ground, and what is planted ([middle, size]).
func _stage(h: Dictionary, plant: Array) -> Node3D:
	var host := Node3D.new()
	root.add_child(host)
	RigWorld.add_collision(host, RegionSites.part_xf(h["part"]) * (h["pf"]["col"] as PackedVector3Array))
	var dr: Dictionary = h["door"]
	_box(host, Vector3(dr["door"].x, float(dr["ground_y"]) - 1.0, dr["door"].z), Vector3(40, 2, 40))
	if not plant.is_empty():
		_box(host, plant[0], plant[1])
	return host


func _box(host: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	host.add_child(body)
	body.global_position = at


## "" when the player's body goes in and comes out again.
func _player(h: Dictionary, plant: Array) -> String:
	var host := _stage(h, plant)
	for _i in 2:
		await physics_frame
	var dr: Dictionary = h["door"]
	var od: Vector3 = dr["out_dir"]
	var from: Vector3 = Vector3(dr["outside"]) + od * 0.25
	var a := RigWorld.spawn_actor(host, from + Vector3(0, 0.05, 0), atan2(-od.x, -od.z), _mat, _mat)
	a.slot = 0
	a.step_over = true
	var out := ""
	var p: Vector3 = await _go(a, dr["inside"])
	var depth := -(p - Vector3(dr["door"])).dot(od)
	if depth < MIN_DEPTH_M or absf(p.y - float(dr["floor_y"])) > 0.15 or not a.is_on_floor():
		out = "not in: %.2f m past the door, %.2f m off its floor" % [depth, p.y - float(dr["floor_y"])]
	else:
		p = await _go(a, from)
		if Vector2(p.x - from.x, p.z - from.z).length() > 0.5 or absf(p.y - float(dr["ground_y"])) > 0.15:
			out = "not out again: stands %.2f m from the step before the door" % Vector2(p.x - from.x, p.z - from.z).length()
	host.queue_free()
	await process_frame
	return out


func _go(a: Node, to: Vector3) -> Vector3:
	var best := INF
	var still := 0
	for _f in 480:
		var p: Vector3 = a.global_position
		var v := Vector2(to.x - p.x, to.z - p.z)
		if v.length() < best - 0.01:
			best = v.length()
			still = 0
		else:
			still += 1
		if v.length() < 0.3 or still > 45:
			break
		a.move_dir = Vector3(v.x, 0.0, v.y).normalized()
		await physics_frame
	a.move_dir = Vector3.ZERO
	for _j in 20:
		await physics_frame
	return a.global_position


## "" when a resident of the crowd, on its way between the step before the door and the threshold, stands on the ground or the steps
## and has nothing of the house in its body.
func _resident(h: Dictionary, plant: Array) -> String:
	var host := _stage(h, plant)
	for _i in 2:
		await physics_frame
	var dr: Dictionary = h["door"]
	var crowd := SettlementCrowd.new()
	var tw := SettlementCrowd.Town.new()
	tw.rec = {"id": "forms", "ground_y": float(dr["ground_y"])}
	tw.doors = {String(dr["id"]): dr}
	var a := SettlementCrowd.Agent.new()
	a.town = tw
	a.spots = [{"anchor": "b:" + String(dr["id"])}]
	var from := Vector2(dr["outside"].x, dr["outside"].z)
	var to := Vector2(dr["threshold"].x, dr["threshold"].z)
	var space := root.get_world_3d().direct_space_state
	var trunk := BoxShape3D.new()
	trunk.size = Vector3(0.4, 1.15, 0.3)
	var out := ""
	var steps := int(ceil(from.distance_to(to) / 0.1))
	for i in steps + 1:
		a.pos2 = from.lerp(to, float(i) / steps)
		crowd._ground(a)
		var foot := a.pos
		var on := -INF                          # the highest thing under the length of its foot
		for along: float in [-0.1, 0.0, 0.1]:
			var under := foot + Vector3(dr["out_dir"]) * along
			var ray := PhysicsRayQueryParameters3D.create(under + Vector3(0, 0.75, 0), under - Vector3(0, 1.5, 0))
			ray.collision_mask = 1
			var hit := space.intersect_ray(ray)
			on = maxf(on, float(hit["position"].y) if not hit.is_empty() else -INF)
		if absf(on - foot.y) > FOOT_OFF_M:
			out = "%.1f m before the door its foot is %.2f m off what it stands on" % [Vector2(dr["door"].x, dr["door"].z).distance_to(a.pos2), foot.y - on]
			break
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = trunk
		q.collision_mask = 1
		q.transform = Transform3D(Basis(Vector3.UP, atan2(dr["out_dir"].x, dr["out_dir"].z)), foot + Vector3(0, 0.45 + 0.575, 0))
		if not space.intersect_shape(q, 1).is_empty():
			out = "%.1f m before the door the house stands in its body" % Vector2(dr["door"].x, dr["door"].z).distance_to(a.pos2)
			break
	if crowd is Node:
		(crowd as Variant).free()
	host.queue_free()
	await process_frame
	return out
