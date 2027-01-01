extends SceneTree
## QA AUDIT_13: can the dice table of the Flagon be walked to? The room alone (no valley): from where a guest comes in, over a grid of 0.1 m on
## his own floor, a body of his width (width=N m to try a thinner one), everything solid in the way; for each station: reached, or how near and
## what stands there. Then a map of the room from above: # solid, . walked, S stations, @ where he came in.
var a: RigActor
var sc: Node


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	sc = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	for _i in 600:
		await process_frame
		if sc.get("pc") != null and sc.pc.actor != null and sc.bubble != null:
			break
	for _i in 200:
		await physics_frame
	a = sc.pc.actor
	var at := {}
	for host: Variant in [sc.hearth_activities, sc.patron_tales_gear]:
		at.merge(host.call(&"get_station_positions"))
	var from: Vector3 = sc.bubble.spawn_at
	if not from.is_finite():
		from = a.global_position
	print("[dice] he comes in at %s, stands at %s" % [str(from.snappedf(0.1)), str(a.global_position.snappedf(0.1))])
	for width: float in [RigActor.RADIUS, 0.24, 0.18]:
		var seen := flood(a.global_position, width)
		print("[dice] a body of %.2f m half width walks over %d cells" % [width, seen.size()])
		for id: String in at:
			var q: Vector3 = at[id]
			var best := INF
			var bc := Vector3.ZERO
			for c: Vector2i in seen:
				var w := a.global_position + Vector3(c.x * 0.1, 0, c.y * 0.1)
				var d := Vector2(w.x - q.x, w.z - q.z).length()
				if d < best:
					best = d
					bc = w
			var hit := a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(bc + Vector3(0, 0.6, 0), Vector3(q.x, bc.y + 0.6, q.z), 1))
			print("[dice]   %s at %s: comes within %.1f m%s%s" % [id, str(q.snappedf(0.1)), best, "" if best < 2.4 else "  <<<<< OUT OF REACH (2.9 m)", "" if hit.is_empty() else "; toward it stands %s at %.1f m" % [(hit.collider as Node).name, bc.distance_to(hit.position)]])
		if is_equal_approx(width, RigActor.RADIUS):
			draw(seen, at)
	var people_: Array = []
	for id2: int in sc.bubble.npcs:
		var n: RigActor = sc.bubble.npcs[id2]
		if n.is_present():
			people_.append("%s %s %s" % [sc.bubble.store.first_name(id2), str(n.global_position.snappedf(0.1)), n.get(&"mode")])
	print("[dice] people: %s" % str(people_))
	quit(0)


func free_at(q: Vector3, width: float) -> bool:
	var cap := CapsuleShape3D.new()
	cap.radius = width
	cap.height = 1.3
	var qp := PhysicsShapeQueryParameters3D.new()
	qp.shape = cap
	qp.collision_mask = 1
	var no: Array[RID] = []
	for id: int in sc.bubble.npcs:
		no.append((sc.bubble.npcs[id] as RigActor).get_rid())          # (people move)
	no.append(a.get_rid())
	qp.exclude = no
	qp.transform = Transform3D(Basis.IDENTITY, q + Vector3(0, 0.32 + 0.65, 0))
	return a.get_world_3d().direct_space_state.intersect_shape(qp, 1).is_empty()


func flood(o: Vector3, width: float) -> Dictionary:
	var seen := {Vector2i.ZERO: true}
	var line: Array[Vector2i] = [Vector2i.ZERO]
	var i := 0
	while i < line.size() and i < 40000:
		var c := line[i]
		i += 1
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k := c + n
			if not seen.has(k) and absi(k.x) < 160 and absi(k.y) < 160 and free_at(o + Vector3(k.x * 0.1, 0, k.y * 0.1), width):
				seen[k] = true
				line.append(k)
	return seen


func draw(seen: Dictionary, at: Dictionary) -> void:
	var o := a.global_position
	var lo := Vector2i(9999, 9999)
	var hi := Vector2i(-9999, -9999)
	for c: Vector2i in seen:
		lo = lo.min(c)
		hi = hi.max(c)
	for id: String in at:
		var s := Vector2i(roundi((at[id].x - o.x) * 10.0), roundi((at[id].z - o.z) * 10.0))
		lo = lo.min(s)
		hi = hi.max(s)
	print("[dice] from above, each sign 0.3 m, x to the right from %.1f, z down from %.1f" % [o.x + lo.x * 0.1, o.z + lo.y * 0.1])
	for y in range(lo.y - 3, hi.y + 4, 3):
		var r := ""
		for x in range(lo.x - 3, hi.x + 4, 3):
			var sign_ := "#"
			for dy in 3:
				for dx in 3:
					if seen.has(Vector2i(x + dx, y + dy)):
						sign_ = "."
			for id: String in at:
				if absf((at[id].x - o.x) * 10.0 - x - 1) <= 1.5 and absf((at[id].z - o.z) * 10.0 - y - 1) <= 1.5:
					sign_ = String(id).left(1).to_upper() if not id.contains("knuckle") else "D"
			if absi(x + 1) <= 1 and absi(y + 1) <= 1:
				sign_ = "@"
			r += sign_
		print("[dice] " + r)
