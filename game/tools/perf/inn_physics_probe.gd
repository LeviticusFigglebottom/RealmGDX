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
	# Round eight: MatterRegion.count_box in native code against the GDScript loop, on every watched box.
	var bb: Object = w.get("bubble")
	if bb != null and bb.get("region") != null and bool(bb.get("region").get("native_count")):
		var rg: Object = bb.get("region")
		var wt: Object = bb.get("watch")
		var same := 0
		var diff := 0
		var tn := 0
		var tg := 0
		for d: Dictionary in (wt.get("footprints") as Dictionary).values() + (wt.get("openings") as Dictionary).values():
			var st := int(d.get("stride", 1))
			var t0 := Time.get_ticks_usec()
			var a: Dictionary = rg.call("count_box", d.from, d.to, st)
			var t1 := Time.get_ticks_usec()
			rg.set("native_count", false)
			var g: Dictionary = rg.call("count_box", d.from, d.to, st)
			var t2 := Time.get_ticks_usec()
			rg.set("native_count", true)
			tn += t1 - t0
			tg += t2 - t1
			if a == g:
				same += 1
			else:
				diff += 1
				print("INN_COUNT differs %s native %s gdscript %s" % [str(d.get("name", "")), str(a), str(g)])
		print("INN_COUNT native = gdscript on %d boxes, %d differ; native %.2f ms, gdscript %.2f ms" % [same, diff, tn / 1000.0, tg / 1000.0])
	# Round seven: the voxel tiles' render meshes (their GPU upload is the long frame behind play).
	var vox := w.find_child("Voxels", true, false)
	if vox != null:
		for mi: Node in vox.get_children():
			if mi is MeshInstance3D and (mi as MeshInstance3D).mesh != null:
				var m := (mi as MeshInstance3D).mesh
				var verts := 0
				var idx := 0
				var bytes := 0
				for s in m.get_surface_count():
					var a := m.surface_get_arrays(s)
					verts += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
					idx += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null else 0
					for arr: Variant in a:
						if arr is PackedVector3Array:
							bytes += (arr as PackedVector3Array).size() * 12
						elif arr is PackedVector2Array:
							bytes += (arr as PackedVector2Array).size() * 8
						elif arr is PackedColorArray:
							bytes += (arr as PackedColorArray).size() * 16
						elif arr is PackedFloat32Array:
							bytes += (arr as PackedFloat32Array).size() * 4
						elif arr is PackedInt32Array:
							bytes += (arr as PackedInt32Array).size() * 4
				print("INN_TILE %s surfaces %d verts %d indices %d arrays %.1f MB aabb %s" % [mi.name, m.get_surface_count(), verts, idx, bytes / 1048576.0, str(m.get_aabb().size)])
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
	# The bubble's tick, part by part: its own _physics_process off, a stand-in at the same place in the order runs
	# the same calls in the same order and keeps each part's mean and worst over 10 s.
	var bub: Node = w.get("bubble")
	if bub != null:
		var pg := GDScript.new()
		pg.source_code = """extends Node
var b: Node
var st := {}
func _add(k: String, us: int) -> void:
	var s: Array = st.get(k, [0, 0, 0])
	st[k] = [s[0] + us, maxi(s[1], us), s[2] + 1]
func _physics_process(delta: float) -> void:
	if b.store == null or b.region == null:
		return
	var t := Time.get_ticks_usec()
	b._collision_step(delta)
	var t1 := Time.get_ticks_usec(); _add("collision_step", t1 - t)
	b._host_step(delta)
	var t2 := Time.get_ticks_usec(); _add("host_step", t2 - t1)
	b._guard_bodies()
	var t3 := Time.get_ticks_usec(); _add("guard_bodies", t3 - t2)
	b._matter_acc += delta
	while b._matter_acc >= b.MATTER_DT:
		b._matter_acc -= b.MATTER_DT
		_matter()
	var t4 := Time.get_ticks_usec(); _add("matter_tick", t4 - t3)
	b._people_tick(delta)
	var t5 := Time.get_ticks_usec(); _add("people_tick", t5 - t4)
	_add("whole", t5 - t)
# InnBubble.matter_tick, the same calls in the same order, each part timed (perf EWMA bookkeeping left out).
func _matter() -> void:
	var focus := []
	for s: int in b.players:
		focus.append((b.players[s].actor as Node3D).global_position)
	if not focus.is_empty():
		b.region.set_focus_points(focus)
	var t0 := Time.get_ticks_usec()
	b.magic.tick(b.MATTER_DT)
	var t1 := Time.get_ticks_usec(); _add("  m.magic", t1 - t0)
	b.region.step_once()
	var t2 := Time.get_ticks_usec(); _add("  m.region", t2 - t1)
	var rec: Dictionary = b.region.timings[b.region.timings.size() - 1]
	_add("    region.sim", int(float(rec.sim) * 1000.0))
	_add("    region.census", int(float(rec.census) * 1000.0))
	b.mactors.step(b.MATTER_DT)
	var t3 := Time.get_ticks_usec(); _add("  m.actors", t3 - t2)
	var wk: String = b.watch.next_work()
	var t3b := Time.get_ticks_usec()
	b.watch.step()
	var t4 := Time.get_ticks_usec(); _add("  m.watch", t4 - t3)
	_add("    watch." + wk, t4 - t3b)
	b.fire.step(b.MATTER_DT)
	var t5 := Time.get_ticks_usec(); _add("  m.fire", t5 - t4)
	b.mdeeds.tick = b.region.tick
	if b.settle_off:
		pass
	elif b.settle_legacy:
		if b.region.tick % b.SETTLE_TICKS == 0:
			b._settle_round_fires()
	else:
		b._settle_tick()
	var t6 := Time.get_ticks_usec(); _add("  m.settle", t6 - t5)
	for id: int in b.npcs:
		var n = b.npcs[id]
		var it: Dictionary = b.fire.intents.get(id, {})
		var kind := StringName(it.get("kind", &""))
		if kind == &"flee":
			it = {kind = &"flee", target = b.door_at}
		elif kind in [&"fetch", &"throw"]:
			it = b._route(n, it)
		n.fire_intent = it
	_add("  m.intents", Time.get_ticks_usec() - t6)
"""
		pg.reload()
		var proxy := Node.new()
		proxy.set_script(pg)
		proxy.set("b", bub)
		proxy.process_physics_priority = bub.process_physics_priority
		bub.get_parent().add_child(proxy)
		bub.set_physics_process(false)
		for _f in 600:
			await physics_frame
		bub.set_physics_process(true)
		proxy.queue_free()
		var st: Dictionary = proxy.get("st")
		for k: String in st:
			var s: Array = st[k]
			print("INN_BUBBLE_PART %-15s mean %.2f ms  worst %.2f ms  (%d ticks)" % [k, float(s[0]) / maxi(1, int(s[2])) / 1000.0, float(s[1]) / 1000.0, int(s[2])])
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
