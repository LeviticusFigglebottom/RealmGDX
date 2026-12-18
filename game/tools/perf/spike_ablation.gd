extends SceneTree
## P1 perf (round five): which scripts make a scene's process and physics time, by ablation. The scene runs; then the
## nodes of each script (the ten with the most processing nodes) have their _process and _physics_process turned off
## for a while, and the drop in the engine's process and physics times is that script's share. Headless, so render
## time is not here (route_perf's worst_1pct_made_of has it).
##   godot --headless --path game --script res://tools/perf/spike_ablation.gd -- scene=inn|hamlet|dungeon|valley [by=tree]
## by=tree (round six): ablates subtrees instead (process_mode DISABLED, so their bodies also leave the physics space):
## the scene's children and the children of any child with more than 20 nodes; first prints the physics census
## (bodies by class, shapes, and the physics server's active objects, pairs and islands).

const PATHS := {"valley": "res://scenes/valley/living_valley.tscn", "hamlet": "res://scenes/hamlet/hamlet_demo.tscn",
	"inn": "res://scenes/inn/inn_evening.tscn", "dungeon": "res://scenes/dungeon/dungeon.tscn"}
const WARM := 240
const BASE := 180
const EACH := 90

var _scene := "inn"
var _by_tree := false


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("scene="):
			_scene = a.substr(6)
		elif a == "by=tree":
			_by_tree = true
	call_deferred(&"_run")


func _frames(n: int) -> Array:
	var pr := 0.0
	var ph := 0.0
	var pr_max := 0.0
	var ph_max := 0.0
	for i in n:
		await process_frame
		var a := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var b := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		pr += a
		ph += b
		pr_max = maxf(pr_max, a)
		ph_max = maxf(ph_max, b)
	return [pr / n, ph / n, pr_max, ph_max]


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var w: Node = (load(String(PATHS[_scene])) as PackedScene).instantiate()
	root.add_child(w)
	await _frames(WARM)
	if _by_tree:
		await _trees(w)
		return
	# Group processing nodes by script (or class).
	var groups := {}
	var stack: Array[Node] = [w]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n.is_processing() or n.is_physics_processing()):
			continue
		var s: Script = n.get_script()
		var key := s.resource_path.get_file() if s != null and s.resource_path != "" else n.get_class()
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(n)
	var keys := groups.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return (groups[a] as Array).size() > (groups[b] as Array).size())
	var base: Array = await _frames(BASE)
	print("SPIKE_ABL %s base process %.2f ms physics %.2f ms (max %.1f / %.1f), %d scripts processing" % [_scene,
		base[0], base[1], base[2], base[3], keys.size()])
	var rows: Array = []
	for k: String in keys.slice(0, 14):
		var nodes: Array = groups[k]
		var was: Array = []
		for n: Node in nodes:
			was.append([n.is_processing(), n.is_physics_processing()])
			n.set_process(false)
			n.set_physics_process(false)
		var off: Array = await _frames(EACH)
		for i in nodes.size():
			var n2: Node = nodes[i]
			if is_instance_valid(n2):
				n2.set_process(bool(was[i][0]))
				n2.set_physics_process(bool(was[i][1]))
		var again: Array = await _frames(EACH)
		var ref_pr := (float(base[0]) + float(again[0])) * 0.5
		var ref_ph := (float(base[1]) + float(again[1])) * 0.5
		rows.append([ref_pr - float(off[0]) + ref_ph - float(off[1]), k, nodes.size(), ref_pr - float(off[0]), ref_ph - float(off[1]),
			float(again[2]) - float(off[2]), float(again[3]) - float(off[3])])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for r: Array in rows:
		print("SPIKE_ABL %s  %-40s nodes %4d  process -%.2f ms  physics -%.2f ms  (max frame -%.1f / -%.1f)" % [_scene, r[1], r[2], r[3], r[4], r[5], r[6]])
	w.queue_free()
	await _frames(3)
	quit(0)


func _trees(w: Node) -> void:
	var by_class := {}
	var shapes := 0
	for b: Node in w.find_children("*", "CollisionObject3D", true, false):
		var k := b.get_class()
		by_class[k] = int(by_class.get(k, 0)) + 1
		shapes += (b as CollisionObject3D).get_shape_owners().size()
	var space := (w as Node3D).get_world_3d().space if w is Node3D else RID()
	print("SPIKE_ABL %s physics census %s, %d shape owners, active %d pairs %d islands %d" % [_scene, str(by_class), shapes,
		PhysicsServer3D.get_process_info(PhysicsServer3D.INFO_ACTIVE_OBJECTS),
		PhysicsServer3D.get_process_info(PhysicsServer3D.INFO_COLLISION_PAIRS),
		PhysicsServer3D.get_process_info(PhysicsServer3D.INFO_ISLAND_COUNT)])
	# Physics by body class first: every body of the class out of the space at once.
	for cls: String in ["Area3D", "CharacterBody3D", "AnimatableBody3D", "StaticBody3D", "RigidBody3D"]:
		var bodies := w.find_children("*", cls, true, false).filter(func(b: Node) -> bool: return b.get_class() == cls)
		if bodies.is_empty():
			continue
		var b0: Array = await _frames(EACH)
		for b: Node in bodies:
			b.process_mode = Node.PROCESS_MODE_DISABLED
		var b1: Array = await _frames(EACH)
		for b: Node in bodies:
			if is_instance_valid(b):
				b.process_mode = Node.PROCESS_MODE_INHERIT
		print("SPIKE_ABL %s  class %-18s bodies %4d  physics %.2f -> %.2f ms  process %.2f -> %.2f ms" % [_scene, cls, bodies.size(),
			b0[1], b1[1], b0[0], b1[0]])
	var subs: Array[Node] = []
	for c in w.get_children():
		if c.get_child_count() > 0 and _count(c) > 20:
			for g in c.get_children():
				subs.append(g)
		subs.append(c)
	# The 30 biggest subtrees (a big scene has hundreds; 90 frames each is enough time for 30).
	subs = subs.filter(func(n: Node) -> bool: return _count(n) >= 5)
	subs.sort_custom(func(a: Node, b: Node) -> bool: return _count(a) > _count(b))
	subs = subs.slice(0, 30)
	var base: Array = await _frames(BASE)
	print("SPIKE_ABL %s base process %.2f ms physics %.2f ms (max %.1f / %.1f), %d subtrees" % [_scene, base[0], base[1], base[2], base[3], subs.size()])
	var rows: Array = []
	for n: Node in subs:
		if not is_instance_valid(n) or n.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var was := n.process_mode
		n.process_mode = Node.PROCESS_MODE_DISABLED
		var off: Array = await _frames(EACH)
		if is_instance_valid(n):
			n.process_mode = was
		var again: Array = await _frames(EACH)
		var ref_pr := (float(base[0]) + float(again[0])) * 0.5
		var ref_ph := (float(base[1]) + float(again[1])) * 0.5
		rows.append([ref_pr - float(off[0]) + ref_ph - float(off[1]), str(n.get_path()).get_file(), _count(n), ref_pr - float(off[0]), ref_ph - float(off[1])])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for r: Array in rows.slice(0, 20):
		print("SPIKE_ABL %s  tree %-36s nodes %5d  process -%.2f ms  physics -%.2f ms" % [_scene, r[1], r[2], r[3], r[4]])
	w.queue_free()
	await _frames(3)
	quit(0)


static func _count(n: Node) -> int:
	var k := 1
	for c in n.get_children():
		k += _count(c)
	return k
