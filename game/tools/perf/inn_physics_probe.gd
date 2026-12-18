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
	# Each big group of static bodies out of the space for 3 s: what the physics tick costs without it.
	for parent_name: String in ["", "Voxels", "RegionCollision", "InnBubble"]:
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
