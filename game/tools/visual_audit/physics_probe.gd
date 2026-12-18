extends SceneTree
## Lane scenes: where the hamlet's physics step goes, against the valley's (headless is fine: physics does not draw).
##   godot --headless --path game --script res://tools/visual_audit/physics_probe.gd -- out=<dir> [only=hamlet,valley]
## For each scene, reached through the launcher as a player would: counts of active bodies, character bodies,
## areas, static bodies, shapes and the server's pairs and islands, then the physics frame (ms, mean and p95 over
## PHYS_FRAMES physics frames) with everything on, and again with one group off at a time:
##   residents_still   the residents' scripts and bodies stopped (process off): their whole cost
##   residents_ghost   their bodies taken out of collision (layer and mask 0), scripts still running
##   areas_off         every Area3D stops monitoring and being monitored
##   animals_off       every other moving body (not the player, not a resident) stopped
##   residents_out_of_space  their bodies and areas out of the physics space, scripts and poses still running
##   split:<Class>     below the residents' own tick: every node of that class under a resident stopped
##                     (process off), the resident itself still running; one state per class that processes
## then a census of what processes under the residents (physics, process, their internal kinds) by class.
## Rows go to physics_probe.json and to stdout as "physics_probe: ROW {...}".

const PHYS_FRAMES := 240
const SETTLE_FRAMES := 40
const SETTLE_S := 20.0
const FAR_M := 25.0                   # "far away" for the residents_far_still state

var _out := "user://physics_probe"
var _only: PackedStringArray = []
var _launcher: Node = null
var _rows: Array = []
var _phys_ms: Array = []
var _sampling := false


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	AudioServer.set_bus_mute(0, true)
	physics_frame.connect(_on_physics_frame)
	call_deferred(&"_run")


func _on_physics_frame() -> void:
	if _sampling:
		_phys_ms.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _phys_frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	print("physics_probe: engine=%s ticks=%d max_steps=%d" % [str(ProjectSettings.get_setting("physics/3d/physics_engine", "DEFAULT")),
		int(Engine.physics_ticks_per_second), int(Engine.max_physics_steps_per_frame)])
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(4.0)
	for sc: String in ["hamlet", "valley"]:
		if not _only.is_empty() and not (sc in _only):
			continue
		var r: Dictionary = _launcher.call("travel_to_realm", sc, {"force": true})
		await _seconds(12.0)
		var w: Variant = _launcher.get("active_world")
		if not (w is Node) or not is_instance_valid(w):
			print("physics_probe: no world for %s %s" % [sc, str(r).left(160)])
			continue
		await _probe(sc, w as Node)
	var f := FileAccess.open(_out.path_join("physics_probe.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"engine": str(ProjectSettings.get_setting("physics/3d/physics_engine", "DEFAULT")),
		"rows": _rows}, "  "))
	f.close()
	quit()


## Bodies of the scene, sorted into groups.
func _groups(w: Node) -> Dictionary:
	var player: Node = w.get("player_actor") as Node if w.get("player_actor") is Node else null
	var residents: Array = []
	var res_v: Variant = w.get("npc_actors")
	if res_v is Array:
		for n: Variant in res_v:
			if n is Node and is_instance_valid(n):
				residents.append(n)
	var out := {"player": player, "residents": [], "animals": [], "areas": [], "statics": [], "rigids": [], "chars": [],
		"shapes": 0, "kinds": {}}
	var stack: Array[Node] = [w]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if n is CollisionShape3D or n is CollisionPolygon3D:
			out.shapes = int(out.shapes) + 1
		if n is Area3D:
			out.areas.append(n)
		elif n is StaticBody3D:
			out.statics.append(n)
		elif n is RigidBody3D:
			out.rigids.append(n)
		elif n is CharacterBody3D:
			out.chars.append(n)
		if n is CollisionObject3D and n != player and not (n is StaticBody3D) and not (n is Area3D):
			if residents.has(n) or _under_any(n, residents):
				if residents.has(n):
					out.residents.append(n)
			elif player == null or not (n == player or player.is_ancestor_of(n)):
				out.animals.append(n)
				var sn := _kind(n)
				out.kinds[sn] = int(out.kinds.get(sn, 0)) + 1
	return out


static func _under_any(n: Node, pool: Array) -> bool:
	for s: Variant in pool:
		if (s as Node).is_ancestor_of(n):
			return true
	return false


static func _kind(n: Node) -> String:
	var s: Script = n.get_script() as Script
	if s != null:
		var g := s.get_global_name()
		return String(g) if g != &"" else s.resource_path.get_file()
	return n.get_class()


func _counts(sc: String, g: Dictionary) -> Dictionary:
	var mon_areas := 0
	for a: Area3D in g.areas:
		if a.monitoring:
			mon_areas += 1
	return {"scene": sc, "residents": (g.residents as Array).size(), "animals": (g.animals as Array).size(),
		"animal_kinds": g.kinds, "character_bodies": (g.chars as Array).size(), "rigid_bodies": (g.rigids as Array).size(),
		"areas": (g.areas as Array).size(), "areas_monitoring": mon_areas, "static_bodies": (g.statics as Array).size(),
		"shapes": int(g.shapes),
		"active_objects": int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)),
		"collision_pairs": int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)),
		"islands": int(Performance.get_monitor(Performance.PHYSICS_3D_ISLAND_COUNT))}


func _measure(sc: String, state: String) -> Dictionary:
	await _phys_frames(SETTLE_FRAMES)
	_phys_ms.clear()
	var pairs := 0.0
	var active := 0.0
	_sampling = true
	for i in PHYS_FRAMES:
		await physics_frame
		pairs += Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)
		active += Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)
	_sampling = false
	var a: Array = _phys_ms.duplicate()
	a.sort()
	var mean := 0.0
	for v: float in a:
		mean += v
	mean /= maxf(1.0, float(a.size()))
	var row := {"scene": sc, "state": state, "phys_ms_mean": snappedf(mean, 0.01),
		"phys_ms_p50": snappedf(float(a[a.size() / 2]) if not a.is_empty() else 0.0, 0.01),
		"phys_ms_p95": snappedf(float(a[int(a.size() * 0.95)]) if not a.is_empty() else 0.0, 0.01),
		"phys_ms_max": snappedf(float(a.back()) if not a.is_empty() else 0.0, 0.01),
		"pairs_mean": snappedf(pairs / PHYS_FRAMES, 0.1), "active_mean": snappedf(active / PHYS_FRAMES, 0.1)}
	print("physics_probe: ROW ", JSON.stringify(row))
	_rows.append(row)
	return row


func _probe(sc: String, w: Node) -> void:
	await _seconds(SETTLE_S)                  # the load's own settling (paths, first plans) is not the steady state
	var g := _groups(w)
	var counts := _counts(sc, g)
	print("physics_probe: COUNTS ", JSON.stringify(counts))
	_rows.append(counts)
	var player: Node3D = g.player as Node3D
	# Each state is measured between two all-on measurements, so a cost that drifts with time shows as drift.
	await _measure(sc, "all_on")
	await _with_off(sc, "residents_still", g.residents, func(n: Node) -> bool: return true)
	await _measure(sc, "all_on")
	await _with_off(sc, "residents_far_still", g.residents, func(n: Node) -> bool:
		return player != null and (n as Node3D).global_position.distance_to(player.global_position) > FAR_M)
	await _measure(sc, "all_on")
	var layers: Array = []
	for n: CollisionObject3D in g.residents:
		layers.append([n.collision_layer, n.collision_mask])
		n.collision_layer = 0
		n.collision_mask = 0
	await _measure(sc, "residents_ghost")
	for i in (g.residents as Array).size():
		(g.residents[i] as CollisionObject3D).collision_layer = layers[i][0]
		(g.residents[i] as CollisionObject3D).collision_mask = layers[i][1]
	await _measure(sc, "all_on")
	var am: Array = []
	for a: Area3D in g.areas:
		am.append([a.monitoring, a.monitorable])
		a.set_deferred(&"monitoring", false)
		a.set_deferred(&"monitorable", false)
	await _measure(sc, "areas_off")
	for i in (g.areas as Array).size():
		(g.areas[i] as Area3D).set_deferred(&"monitoring", am[i][0])
		(g.areas[i] as Area3D).set_deferred(&"monitorable", am[i][1])
	await _measure(sc, "all_on")
	await _with_off(sc, "animals_off", g.animals, func(n: Node) -> bool: return true)
	await _measure(sc, "all_on")
	if not (g.residents as Array).is_empty():
		# The residents' bodies and every area under them out of the physics space (scripts and poses still running):
		# what the server's side of moving them costs (broadphase, body sync), apart from the scripts and transforms.
		var space := (g.residents[0] as Node3D).get_world_3d().space
		var outs: Array = []
		for r: Node in g.residents:
			outs.append([true, (r as CollisionObject3D).get_rid()])
			for ar: Node in r.find_children("*", "Area3D", true, false):
				outs.append([false, (ar as Area3D).get_rid()])
		for o_v: Array in outs:
			if bool(o_v[0]):
				PhysicsServer3D.body_set_space(o_v[1], RID())
			else:
				PhysicsServer3D.area_set_space(o_v[1], RID())
		await _measure(sc, "residents_out_of_space")
		for o_v: Array in outs:
			if bool(o_v[0]):
				PhysicsServer3D.body_set_space(o_v[1], space)
			else:
				PhysicsServer3D.area_set_space(o_v[1], space)
		await _measure(sc, "all_on")
		_resident_costs(sc, g.residents)
		await _child_split(sc, g.residents)


## What processes under the residents, by class, and the physics frame with each class stopped in turn.
func _child_split(sc: String, residents: Array) -> void:
	var by_class := {}
	var census := {}
	for r: Node in residents:
		for n: Node in r.find_children("*", "", true, false):
			var k := n.get_class()
			var c: Dictionary = census.get(k, {"n": 0, "phys": 0, "phys_int": 0, "proc": 0, "proc_int": 0})
			c.n = int(c.n) + 1
			c.phys = int(c.phys) + int(n.is_physics_processing())
			c.phys_int = int(c.phys_int) + int(n.is_physics_processing_internal())
			c.proc = int(c.proc) + int(n.is_processing())
			c.proc_int = int(c.proc_int) + int(n.is_processing_internal())
			census[k] = c
			var arr: Array = by_class.get(k, [])
			arr.append(n)
			by_class[k] = arr
	var row := {"scene": sc, "state": "resident_children", "census": census}
	print("physics_probe: ROW ", JSON.stringify(row))
	_rows.append(row)
	for k: String in ["AnimationPlayer", "AnimationTree", "Area3D", "Label3D", "AudioStreamPlayer3D", "OmniLight3D", "SpotLight3D",
			"MeshInstance3D", "Skeleton3D", "CollisionShape3D", "GPUParticles3D", "CPUParticles3D", "Node3D", "Timer"]:
		if not by_class.has(k):
			continue
		await _with_off(sc, "split:" + k, by_class[k], func(_n: Node) -> bool: return true)
		await _measure(sc, "all_on")


## Where one resident's physics tick goes: each resident's own tick timed as it runs now (its tier), then the parts
## of a posed kinematic step (schedule sample, animator, rig pose) timed on their own. Microseconds per call.
func _resident_costs(sc: String, residents: Array) -> void:
	var tiers := {}
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	for a: Node in residents:
		var tier := "full_sim" if bool(a.get("full_sim")) else ("kin_every_tick" if float(a.get("pose_every")) <= 0.0 else "kin_%dhz" % roundi(1.0 / float(a.get("pose_every"))))
		a.set_physics_process(false)
		var t0 := Time.get_ticks_usec()
		for i in 30:
			a.call(&"tick", dt)
		var us := float(Time.get_ticks_usec() - t0) / 30.0
		a.set_physics_process(true)
		var e: Dictionary = tiers.get(tier, {"n": 0, "us": 0.0})
		e.n = int(e.n) + 1
		e.us = float(e.us) + us
		tiers[tier] = e
	var total := 0.0
	for k: String in tiers:
		var e: Dictionary = tiers[k]
		total += float(e.us)
		e["us_each"] = snappedf(float(e.us) / float(e.n), 0.1)
		e.us = snappedf(float(e.us), 0.1)
	var a0: Node = residents[0]
	var parts := {}
	var t1 := Time.get_ticks_usec()
	for i in 50:
		HamletSchedule.sample_at(a0.get("schedule_plan"), fposmod(float(a0.get("day_t")), 1.0))
	parts["schedule_sample_us"] = snappedf(float(Time.get_ticks_usec() - t1) / 50.0, 0.1)
	var anim: Object = a0.get("anim")
	var pose: Dictionary = {}
	t1 = Time.get_ticks_usec()
	for i in 50:
		pose = anim.call(&"evaluate", dt)
	parts["anim_evaluate_us"] = snappedf(float(Time.get_ticks_usec() - t1) / 50.0, 0.1)
	t1 = Time.get_ticks_usec()
	for i in 50:
		a0.call(&"_pose", pose)
	parts["rig_pose_us"] = snappedf(float(Time.get_ticks_usec() - t1) / 50.0, 0.1)
	var row := {"scene": sc, "state": "resident_costs", "tiers": tiers, "sum_us_per_tick": snappedf(total, 0.1), "parts": parts}
	print("physics_probe: ROW ", JSON.stringify(row))
	_rows.append(row)


## Stops (process off) the nodes of `pool` that `pick` accepts, measures, and restores them.
func _with_off(sc: String, state: String, pool: Array, pick: Callable) -> void:
	var off: Array = []
	var keep: Array = []
	for n: Node in pool:
		if pick.call(n):
			off.append(n)
			keep.append(n.process_mode)
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var row := await _measure(sc, state)
	row["stopped"] = off.size()
	for i in off.size():
		(off[i] as Node).process_mode = keep[i]
