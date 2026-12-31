extends SceneTree
## The player's own body at the working things of a quarter (QuarterThings), each grown with its real collision on level ground: from its front he
## walks to every place of work and back out. The way is the one test_quarter_things measures in the voxels; here the body has to go it.
## Planted: a hurdle across its front. By a ladder (saw_above) nobody walks.
## godot --headless --fixed-fps 60 --path game --script res://world/structures/tests/test_quarter_things_walk.gd [-- only=saw_pit,midden] [seeds=101,202]

const Things := preload("res://world/structures/tests/test_quarter_things.gd")
const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
const AT := Vector3(40, 20, 40)

var _good := 0
var _bad := 0
var _mat := StandardMaterial3D.new()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _measure() -> Object:
	return Things.new()


func _run() -> void:
	var only: PackedStringArray = []
	var seeds: Array = [101, 202]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=").split(",")
		elif a.begins_with("seeds="):
			seeds = Array(a.trim_prefix("seeds=").split(",")).map(func(x: String) -> int: return int(x))
	var measure: Object = _measure()
	for t: StringName in measure.call("_list"):
		if not only.is_empty() and String(t) not in only:
			continue
		var faults: Array[String] = []
		var walked := 0
		var caught := false
		for sd: int in seeds:
			var style := {"culture": "hearthfolk", "biome": "temperate_meadow", "wealth": 2}
			var g := CultureForms.grow(t, sd, style)
			var lacks: String = measure.call("_work", g)
			if lacks != "":
				faults.append("%d: %s" % [sd, lacks])
				continue
			var ways: Dictionary = (measure.get("ways") as Dictionary).duplicate(true)
			var part := {"id": "thing_%s_%d" % [t, sd], "kind": "structure", "type": String(t), "pos": Vector2(AT.x, AT.z), "rot": 0, "seed": sd, "y": AT.y, "style": style}
			var job := CraftJob.new()
			job.start([part])
			job.wait()
			var host := Node3D.new()
			root.add_child(host)
			RigWorld.add_collision(host, RegionSites.part_xf(part) * (job.built[0]["col"] as PackedVector3Array))
			_box(host, AT - Vector3(0, 1.0 if t != &"ferry_stage" else 2.0, 0), Vector3(60, 2, 60))
			for wi: int in ways:
				var name_: String = g["meta"]["works"][wi][0]
				var miss := await _go(host, g["meta"], ways[wi])
				walked += 1
				if miss != "":
					faults.append("%d %s: %s" % [sd, name_, miss])
			if sd == seeds[0]:
				var fd: Array = g["meta"]["front_door"]
				_box(host, _metres(g["meta"], Vector3i(int(fd[0]), int(g["meta"]["y0"]), int(fd[2]) - 8)) + Vector3(0, 0.6, 0), Vector3(30, 1.6, 0.2))
				caught = await _go(host, g["meta"], ways[ways.keys()[0]]) != ""
			host.queue_free()
			await process_frame
		if faults.is_empty() and caught and walked > 0:
			_good += 1
			print("  [PASS] %s: %d ways walked in and out; fault caught" % [t, walked])
		else:
			_bad += 1
			printerr("  [FAIL] %s: %s (the hurdle caught: %s)" % [t, ", ".join(faults), caught])
	measure.free()
	print("QUARTER_THINGS_WALK_SUMMARY: passed=%d failed=%d" % [_good, _bad])
	quit(0 if _bad == 0 and _good > 0 else 1)


func _metres(meta: Dictionary, v: Vector3i) -> Vector3:
	return AT + (Vector3(float(v.x) + 0.5 - float(int(meta["size"][0])) * 0.5, float(v.y - int(meta["y0"])), float(v.z) + 0.5 - float(int(meta["size"][2])) * 0.5)) / 16.0


## "" when he comes to the way's end and back to its beginning.
func _go(host: Node3D, meta: Dictionary, way: Array) -> String:
	var pts: Array[Vector3] = []
	for i in range(0, way.size(), 5):
		pts.append(_metres(meta, way[i]))
	pts.append(_metres(meta, way[way.size() - 1]))
	for _i in 2:
		await physics_frame
	var a := RigWorld.spawn_actor(host, pts[0] + Vector3(0, 0.05, 0), PI, _mat, _mat)
	a.slot = 0
	a.step_over = true
	var out := ""
	var back := pts.duplicate()
	back.reverse()
	for leg: Array in [pts, back]:
		for p: Vector3 in leg:
			var left := 90
			while left > 0 and Vector2(p.x - a.global_position.x, p.z - a.global_position.z).length() > 0.25:
				a.move_dir = Vector3(p.x - a.global_position.x, 0.0, p.z - a.global_position.z).normalized()
				await physics_frame
				left -= 1
			if left == 0:
				out = "held %.2f m short of its end, %s" % [a.global_position.distance_to(leg[leg.size() - 1]), "coming out" if leg == back else "going in"]
				break
		a.move_dir = Vector3.ZERO
		for _j in 15:
			await physics_frame
		if out == "" and absf(a.global_position.y - (leg[leg.size() - 1] as Vector3).y) > 0.2:
			out = "%.2f m off the floor there" % (a.global_position.y - (leg[leg.size() - 1] as Vector3).y)
		if out != "":
			break
	a.queue_free()
	await process_frame
	return out


func _box(host: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	host.add_child(body)
	body.global_position = at
