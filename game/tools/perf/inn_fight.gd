extends SceneTree
## What a fight in the Flagon costs, without a window: the inn's evening as a scene of its own, sixty steps to the second whatever they
## cost, blows by the hero's own arm at people of the house, each from a clear place beside them; then `after` seconds more.
## Told: who was struck and where (the table to hold two versions of the code against each other), and the time of a step.
##   godot --headless --fixed-fps 60 --path game --script res://tools/perf/inn_fight.gd -- [blows=8] [after=8] [table=<file>]

var opt := {"blows": 8.0, "after": 8.0, "probe": 0.0, "old": 0.0}
var table := ""
var rows: Array[String] = []
var bubble: Object
var me: RigActor
var _t0 := 0
var _landed := 0
var _places: Array[int] = []           # where everybody stood, every twentieth step


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var k := a.get_slice("=", 0)
		if opt.has(k):
			opt[k] = a.get_slice("=", 1).to_float()
		elif k == "table":
			table = a.substr(6)
	AudioServer.set_bus_mute(0, true)
	if opt["old"] > 0.0:
		for sw: String in ["steps_known", "swing_known"]:
			if (load("res://actors/player/rig_actor.gd") as Script).get(sw) != null:
				(load("res://actors/player/rig_actor.gd") as Script).set(sw, false)
		load("res://scenes/inn/inn_bubble.gd").set("heads_known", false)
	_run.call_deferred()


func _prof() -> Dictionary:
	var p: Variant = (me.get_script() as Script).get_base_script().get(&"PROF") if (me.get_script() as Script).get_base_script() != null and (me.get_script() as Script).get_base_script().get(&"PROF") is Dictionary else (me.get_script() as Script).get(&"PROF")
	return p if p is Dictionary else {}


## `n` steps; tells the middle and the longest of them, what the parts cost, and each body's own share.
func _steps(what: String, n: int) -> void:
	var ms: Array[float] = []
	_prof().clear()
	(bubble.get(&"slow_ticks") as Array).clear()
	var by := {}
	for i in n:
		var t := Time.get_ticks_usec()
		await physics_frame
		await process_frame
		ms.append((Time.get_ticks_usec() - t) / 1000.0)
		for r: Array in bubble.get(&"slow_ticks"):
			by[r[1]] = by.get(r[1], 0) + 1
		if i % 20 == 19:
			var npcs: Dictionary = bubble.get(&"npcs")
			_places.append(hash(npcs.values().map(func(n: Node3D) -> Transform3D: return n.global_transform) + [me.global_transform]))
		(bubble.get(&"slow_ticks") as Array).clear()
	var so := ms.duplicate()
	so.sort()
	print("FIGHT %s: step middle %.1f, 99th %.1f, longest %.1f ms; over 16.7: %d of %d; ticks over 20 ms %s" % [what, so[n / 2], so[n * 99 / 100], so[-1], so.filter(func(x: float) -> bool: return x > 16.7).size(), n, by])
	var p := _prof()
	for k: String in p:
		print("   %-14s %7.2f ms a step, %6.2f times a step, %7.0f us each" % [k, p[k][0] / 1000.0 / n, float(p[k][1]) / n, float(p[k][0]) / maxi(1, p[k][1])])


func _who() -> String:
	var out: Array[String] = []
	var npcs: Dictionary = bubble.get(&"npcs")
	for id: int in npcs:
		out.append("%s %s hp %.0f" % [npcs[id].name, npcs[id].get(&"mode"), npcs[id].vitals.hp])
	return ", ".join(out)


func _time_of(a: RigActor, way: Vector3) -> float:
	var t := Time.get_ticks_usec()
	for i in 20:
		a.test_move(a.global_transform, way)
	return (Time.get_ticks_usec() - t) / 20.0


## Where each body stands now: what one look ahead costs, without other people, and without each piece of the house near it.
func _probe() -> void:
	var npcs: Dictionary = bubble.get(&"npcs")
	for a: RigActor in [me] + npcs.values():
		if a != me and not a.call(&"is_present"):
			continue
		var up := Vector3.UP * 0.0625
		var mask := a.collision_mask
		var line := "PROBE %s at %s mask %d: up %.0f us, ahead %.0f us" % [a.name, a.global_position.snappedf(0.01), mask, _time_of(a, up), _time_of(a, a.global_basis.z * 0.19)]
		a.collision_mask = 1
		line += "; house only %.0f" % _time_of(a, up)
		a.collision_mask = 0
		line += "; nothing %.0f" % _time_of(a, up)
		a.collision_mask = mask
		var box := AABB(a.global_position - Vector3(0.35, 0.05, 0.35), Vector3(0.7, 1.9, 0.7))
		for b: Node in root.find_children("*", "StaticBody3D", true, false):
			var sb := b as StaticBody3D
			if not sb.collision_layer & mask:
				continue
			for o: int in sb.get_shape_owners():
				for i in sb.shape_owner_get_shape_count(o):
					var sh := sb.shape_owner_get_shape(o, i)
					if not sh is ConcavePolygonShape3D:
						continue
					var fs := (sh as ConcavePolygonShape3D).get_faces()
					var xf := sb.global_transform * sb.shape_owner_get_transform(o)
					var n := 0
					for k in range(0, fs.size(), 3):
						var f := AABB(xf * fs[k], Vector3.ZERO).expand(xf * fs[k + 1]).expand(xf * fs[k + 2])
						n += int(f.grow(0.001).intersects(box))
					if n > 0:
						var was := sb.collision_layer
						sb.collision_layer = 0
						line += "; %s: %d of %d faces near, without it %.0f us" % [sb.name, n, fs.size() / 3, _time_of(a, up)]
						sb.collision_layer = was
		print(line)


## A place `m` from `v` from which a blow is free: floor under it, room for a body, nothing of the house between. INF if there is none.
func _beside(v: RigActor, m: float) -> Vector3:
	var sp := v.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = RigActor.HEIGHT
	for i in 16:
		var at := v.global_position + Vector3(0, 0, m).rotated(Vector3.UP, v.rotation.y + TAU * i / 16.0)
		var down := sp.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 0.4, 1))
		if down.is_empty() or absf(down.position.y - v.global_position.y) > 0.3:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.transform = Transform3D(Basis(), down.position + Vector3(0, RigActor.HEIGHT * 0.5 + 0.08, 0))
		q.exclude = [me.get_rid()]
		if not sp.intersect_shape(q, 1).is_empty():
			continue
		var free := true
		for h: float in [0.8, 1.1, 1.4]:
			if not sp.intersect_ray(PhysicsRayQueryParameters3D.create(down.position + Vector3.UP * h, v.global_position + Vector3.UP * h, 1)).is_empty():
				free = false
		if free:
			return down.position + Vector3.UP * 0.03
	return Vector3.INF


func _run() -> void:
	seed(7)
	var inn: Node = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	inn.set(&"saves_root", OS.get_user_data_dir().path_join("inn_fight_saves"))
	root.add_child(inn)
	for i in 3600:
		await process_frame
		bubble = inn.get(&"bubble")
		if bubble != null and inn.get(&"pc") != null and (bubble.get(&"npcs") as Dictionary).values().any(func(n: Object) -> bool: return n.call(&"is_present")) and (bubble.get(&"_to_place") as Dictionary).is_empty():
			break
	me = (inn.get(&"pc") as PlayerController).actor
	for i in 300:
		await physics_frame
	print("FIGHT people: ", _who(), "; he holds ", me.family)
	await _steps("at rest", 240)
	var npcs: Dictionary = bubble.get(&"npcs")
	var k := 0
	for id: int in npcs:
		var name_: String = npcs[id].name
		npcs[id].hit_taken.connect(func(i: Dictionary) -> void:
			var p: Vector3 = i.get("point", Vector3.ZERO)
			_landed += int(i.get("attacker") == me)
			rows.append("%d %s by %s zone %s damage %.4f at %.4f %.4f %.4f" % [int(bubble.get(&"host").frame) - _t0, name_, i.get("attacker").name if i.get("attacker") != null else "-", i.get("zone", ""), float(i.get("damage", 0.0)), p.x, p.y, p.z]))
	_t0 = bubble.get(&"host").frame
	var order: Array = npcs.keys()
	for n in int(opt["blows"]) * 6:
		if k >= int(opt["blows"]):
			break
		var v: RigActor = npcs[order[(n / 3) % order.size()]]
		if not v.call(&"is_present") or v.is_down():
			continue
		var at := _beside(v, 1.0)
		if not at.is_finite():
			continue
		me.global_position = at
		me.velocity = Vector3.ZERO
		if me.vitals.hp < 60.0:
			me.vitals.hp = me.vitals.max_hp
		me.vitals.stamina = me.vitals.max_stamina
		var to := v.global_position - at
		me.command(&"look", {"yaw": atan2(to.x, to.z), "pitch": 0.0})
		me.face_yaw = atan2(to.x, to.z)
		me.rotation.y = me.face_yaw
		me.reset_physics_interpolation()
		k += 1
		me.command(&"attack_press", {"dir": [&"right", &"left", &"overhead"][k % 3]})
		me.command(&"attack_release")
		var had := _landed
		await _steps("blow %d at %s" % [k, v.name], 60)
		rows.append("blow %d at %s: %d landed" % [k, v.name, _landed - had])
	print("FIGHT %d blows, %d landed; people: %s" % [k, _landed, _who()])
	for s in int(opt["after"]):
		await _steps("after %d s" % s, 60)
	print("FIGHT at the end: ", _who())
	if opt["probe"] > 0.0:
		_probe()
	if table != "":
		var f := FileAccess.open(table, FileAccess.WRITE)
		f.store_string("\n".join(rows) + "\n")
		f.close()
	print("FIGHT WEDGED ", (bubble.get(&"npcs") as Dictionary).values().map(func(n: Object) -> int: return n.get(&"wedge_resets")))
	print("FIGHT PLACES ", _places.size(), " ", hash(_places), " ", _places)
	print("FIGHT TABLE ", rows.size(), " rows ", hash(rows))
	for r: String in rows:
		print("   ", r)
	OS.kill(OS.get_process_id())
