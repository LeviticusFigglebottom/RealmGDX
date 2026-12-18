extends SceneTree
## P1 perf (round six): what the inn's physics tick is made of, second by second after it loads. The Bubble keeps a
## running average (ms) of each part of its _physics_process (host: the actors; people: the clock and barks; magic,
## region, actors, watch, fire: the 30 Hz matter tick); this prints them with the engine's physics time.
##   godot --headless --fixed-fps 60 --path game --script res://tools/perf/inn_physics_probe.gd -- [seconds=30]

var _seconds := 30


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seconds="):
			_seconds = int(a.substr(8))
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _run() -> void:
	var w: Node = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	root.add_child(w)
	for _f in 240:
		await physics_frame
	# The physics census: every body's layer, mask and monitoring, grouped (areas that watch the world's own layers
	# pair with its big static shapes every tick).
	var groups := {}
	for b: Node in w.find_children("*", "CollisionObject3D", true, false):
		var co := b as CollisionObject3D
		var shapes := 0
		var faces := 0
		for o: int in co.get_shape_owners():
			for i in co.shape_owner_get_shape_count(o):
				shapes += 1
				var sh := co.shape_owner_get_shape(o, i)
				if sh is ConcavePolygonShape3D:
					faces += (sh as ConcavePolygonShape3D).get_faces().size() / 3
		var key := "%s layer %d mask %d%s parent %s" % [co.get_class(), co.collision_layer, co.collision_mask,
			(" monitoring" if co is Area3D and (co as Area3D).monitoring else "") + (" monitorable" if co is Area3D and (co as Area3D).monitorable else ""),
			str(co.get_parent().name).left(24) if co.get_parent() != null else ""]
		var g: Array = groups.get(key, [0, 0, 0])
		groups[key] = [g[0] + 1, g[1] + shapes, g[2] + faces]
	var keys := groups.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(groups[a][0]) > int(groups[b][0]))
	for k: String in keys.slice(0, 40):
		print("INN_BODIES %4d bodies %5d shapes %7d tris  %s" % [groups[k][0], groups[k][1], groups[k][2], k])
	# Each big group of static bodies out of the space for 3 s: what the physics tick costs without it. After 20 s of
	# settling (the physics time falls for the first 10-15 s), and alternated with the full set, so drift shows.
	for _f in 1200:
		await physics_frame
	# Round seven: the scripts' share of the physics tick, between a node that runs first and one that runs last in
	# the physics pass, against the engine's physics time; then each physics-processing script off in turn.
	var gd := GDScript.new()
	gd.source_code = "extends Node\nvar t := 0\nfunc _physics_process(_d: float) -> void:\n\tt = Time.get_ticks_usec()\n"
	gd.reload()
	var head := Node.new()
	head.set_script(gd)
	head.process_physics_priority = -(1 << 30)
	root.add_child(head)
	var tail := Node.new()
	tail.set_script(gd)
	tail.process_physics_priority = 1 << 30
	root.add_child(tail)
	# The rest of the tick: from the physics_frame signal to the first node (signal handlers, physics timers and
	# tweens, deferred calls, transform notifications), and from the last node to the next process_frame (deferred
	# calls, the transform flush, the physics server's step).
	var marks := {"pf": 0, "pr": 0, "pre": 0.0, "post": 0.0}
	var on_pf := func() -> void:
		marks["pf"] = Time.get_ticks_usec()
	var on_pr := func() -> void:
		marks["pr"] = Time.get_ticks_usec()
	physics_frame.connect(on_pf)
	process_frame.connect(on_pr)
	var measure := func(n: int) -> Array:
		var sc := 0.0
		var ph := 0.0
		marks["pre"] = 0.0
		marks["post"] = 0.0
		for _f in n:
			await physics_frame
			await process_frame
			sc += float(int(tail.get("t")) - int(head.get("t"))) / 1000.0
			ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			marks["pre"] = float(marks["pre"]) + float(int(head.get("t")) - int(marks["pf"])) / 1000.0
			marks["post"] = float(marks["post"]) + float(int(marks["pr"]) - int(tail.get("t"))) / 1000.0
			marks["max_sc"] = maxf(float(marks.get("max_sc", 0.0)), float(int(tail.get("t")) - int(head.get("t"))) / 1000.0)
			marks["max_tick"] = maxf(float(marks.get("max_tick", 0.0)), float(int(marks["pr"]) - int(marks["pf"])) / 1000.0)
			marks["sum_tick"] = float(marks.get("sum_tick", 0.0)) + float(int(marks["pr"]) - int(marks["pf"])) / 1000.0
		# Performance's TIME_PHYSICS_PROCESS is the longest tick of the last second (main.cpp keeps a max and hands it
		# over once a second), not the tick's mean: the per-tick numbers are these.
		print("INN_PHYS_PARTS signal to first node %.2f ms, last node to process_frame %.2f ms; whole tick mean %.2f max %.2f ms, scripts max %.2f ms" % [
			float(marks["pre"]) / n, float(marks["post"]) / n, float(marks["sum_tick"]) / n, float(marks["max_tick"]), float(marks["max_sc"])])
		marks["max_sc"] = 0.0
		marks["max_tick"] = 0.0
		marks["sum_tick"] = 0.0
		return [sc / n, ph / n]
	var base: Array = await measure.call(240)
	print("INN_PHYS_SPLIT scripts %.2f ms of physics %.2f ms, navigation %.2f ms, physics ticks/s %.0f" % [base[0], base[1],
		Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0, Engine.physics_ticks_per_second])
	print("INN_PHYS_SERVER active objects %d, collision pairs %d, islands %d" % [
		Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS),
		Performance.get_monitor(Performance.PHYSICS_3D_ISLAND_COUNT)])
	# The physics server's own step and sync, alternated off and on: what is left when it is off is the scene tree's tick.
	for rep in 4:
		var off := rep % 2 == 1
		PhysicsServer3D.set_active(not off)
		var rs: Array = await measure.call(120)
		print("INN_PHYS_SERVER %s  scripts %.2f physics %.2f ms" % ["off" if off else "on ", rs[0], rs[1]])
	PhysicsServer3D.set_active(true)
	# The hit-box areas (they move with every rig, every tick) out of the space, alternated with them in.
	var areas := w.find_children("*", "Area3D", true, false)
	for rep in 4:
		var off := rep % 2 == 1
		for a: Node in areas:
			a.process_mode = Node.PROCESS_MODE_DISABLED if off else Node.PROCESS_MODE_INHERIT
		var r0: Array = await measure.call(120)
		print("INN_PHYS_AREAS %s  scripts %.2f physics %.2f ms" % ["off" if off else "on ", r0[0], r0[1]])
	var by_script := {}
	for n: Node in w.find_children("*", "Node", true, false):
		if n.is_physics_processing():
			var s: Script = n.get_script()
			var k := s.resource_path.get_file() if s != null else n.get_class()
			if not by_script.has(k):
				by_script[k] = []
			(by_script[k] as Array).append(n)
	for k: String in by_script.keys():
		var ns: Array = by_script[k]
		for n: Node in ns:
			n.set_physics_process(false)
		var r: Array = await measure.call(120)
		for n: Node in ns:
			if is_instance_valid(n):
				n.set_physics_process(true)
		var again: Array = await measure.call(60)
		print("INN_PHYS_SCRIPT %-36s nodes %3d  scripts %.2f -> %.2f ms  physics %.2f -> %.2f ms" % [k, ns.size(), again[0], r[0], again[1], r[1]])
	for parent_name: String in []:
		var off: Array = []
		if parent_name != "":
			for b: Node in w.find_children("*", "CollisionObject3D", true, false):
				if b.get_parent() != null and String(b.get_parent().name) == parent_name:
					b.process_mode = Node.PROCESS_MODE_DISABLED
					off.append(b)
		for _f in 60:
			await physics_frame
		var ph := 0.0
		for _f in 180:
			await physics_frame
			ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		print("INN_PHYS_OFF %-16s bodies off %3d  physics avg %.2f ms" % [parent_name if parent_name != "" else "(none)", off.size(), ph / 180.0])
		for b: Node in off:
			b.process_mode = Node.PROCESS_MODE_INHERIT
	for s in _seconds:
		var ph := 0.0
		var phmax := 0.0
		for _f in 60:
			await physics_frame
			var v := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			ph += v
			phmax = maxf(phmax, v)
		var b: Object = w.get("bubble")
		var perf: Dictionary = b.get("perf") if b != null else {}
		var parts := PackedStringArray()
		for k: String in perf.keys():
			parts.append("%s %.2f" % [k, float(perf[k])])
		print("INN_PHYS t=%2d s physics avg %.2f max %.2f ms | %s" % [s + 1, ph / 60.0, phmax, ", ".join(parts)])
	w.queue_free()
	await process_frame
	quit(0)
