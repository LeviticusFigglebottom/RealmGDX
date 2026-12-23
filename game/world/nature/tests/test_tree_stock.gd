extends SceneTree
## TreeStock: a tree taken away is gone for the eye near and far, for a body and for whoever looks for a tree, stays gone when its
## page comes again, and stands as before when it is given back; a sawn trunk's two halves are whole.
##   godot --headless --path game --script res://world/nature/tests/test_tree_stock.gd

const TreeStock := preload("res://world/nature/tree_stock.gd")
const FloraField := preload("res://world/nature/flora_field.gd")

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	await _stand(vw, "Belorgard", Vector3(-60.0, 0.0, 60.0))
	var out := Vector3(-480.0, 0.0, -440.0)
	await _go(vw, out)
	await _stand(vw, "a page", out)
	# A felled tree of a page that is let go and laid again.
	var t: Dictionary = TreeStock.near(vw, out, 90.0)[0]
	var id := String(t["id"])
	_ok(TreeStock.take(vw, id), "T4 %s is taken" % id)
	await _go(vw, Vector3(1100.0, 0.0, 1100.0))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not TreeStock.near(vw, out, 90.0).is_empty():
		await process_frame
	_ok(TreeStock.near(vw, out, 90.0).is_empty(), "T4 its page is away")
	await _go(vw, out)
	t0 = Time.get_ticks_msec()                       # its own block, not a neighbour's
	while Time.get_ticks_msec() - t0 < 60000 and TreeStock.near(vw, t["pos"], 25.0).is_empty():
		await process_frame
	await _drawn(vw)
	_ok(not _has(vw, t) and _seen(vw, t) == 0 and TreeStock.near(vw, out, 90.0).size() > 3 and _solid(vw, t) == 0, "T4 its page has come again without it")
	var bare := TreeStock.taken(vw)
	TreeStock.set_taken(vw, PackedStringArray())
	_ok(_has(vw, t) and _solid(vw, t) > 0, "T4 an empty list gives it back (%s, %d shapes)" % [_has(vw, t), _solid(vw, t)])
	TreeStock.set_taken(vw, bare)
	_ok(TreeStock.taken(vw) == PackedStringArray([id]) and not _has(vw, t), "T4 a save's list takes it again")
	TreeStock.set_taken(vw, PackedStringArray(["oak_a@-99999,5"]))
	_ok(_has(vw, t) and TreeStock.taken(vw).size() == 1, "T4 a tree nobody has laid waits in the list and harms nothing")
	_sawn(vw)
	print("FAILS %d" % fails)
	vw.free()
	quit(1 if fails > 0 else 0)


func _go(vw: ValleyWorld, at: Vector3) -> void:
	var fn := func() -> Array[Vector3]: return [at] as Array[Vector3]
	vw.region.focus_fn = fn
	vw.overworld.field_nodes.focus_fn = fn
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not (vw.region.ground_live(at.x, at.z) and not TreeStock.near(vw, at, 90.0).is_empty()):
		await process_frame


func _drawn(vw: ValleyWorld) -> void:
	var t0 := Time.get_ticks_msec()
	await process_frame
	while Time.get_ticks_msec() - t0 < 30000 and not vw.overworld.field_nodes.settled():
		await process_frame


static func _has(vw: ValleyWorld, t: Dictionary) -> bool:
	return TreeStock.near(vw, t["pos"], 0.1).any(func(r: Dictionary) -> bool: return r["id"] == t["id"])


## How many sets of plants draw something on the tree's spot.
static func _seen(vw: ValleyWorld, t: Dictionary) -> int:
	var want := FloraField.spot((t["pos"] as Vector3).x, (t["pos"] as Vector3).z)
	var n := 0
	for mi: Node in vw.overworld.field_nodes.get_children():
		if not mi is MultiMeshInstance3D or not (mi as MultiMeshInstance3D).visible or (mi as MultiMeshInstance3D).multimesh == null:
			continue
		var mm := (mi as MultiMeshInstance3D).multimesh
		var b := mm.buffer
		var step := 12 + (4 if mm.use_colors else 0) + (4 if mm.use_custom_data else 0)
		for i in (mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count):
			if FloraField.spot(b[i * step + 3], b[i * step + 11]) == want:
				n += 1
				break
	return n


## The live shapes of its bole and limbs.
static func _solid(vw: ValleyWorld, t: Dictionary) -> int:
	var n := 0
	var want: PackedVector3Array = TreeStock._middles(vw.overworld.bank, String(t["kind"]), t["xf"])
	for b in TreeStock._bodies(vw, vw.overworld, t["pos"]):
		for o in b.get_shape_owners():
			if b.is_shape_owner_disabled(o):
				continue
			for w in want:
				if w.distance_squared_to(b.shape_owner_get_transform(o).origin) < 0.0004:
					n += 1
					break
	return n


func _ray(vw: ValleyWorld, t: Dictionary) -> String:
	await physics_frame
	await physics_frame
	var foot := (t["pos"] as Vector3) + Vector3(0.0, 1.0, 0.0)
	var q := PhysicsRayQueryParameters3D.create(foot + Vector3(float(t["radius_m"]) + 1.2, 0.0, 0.0), foot, 1)
	q.hit_from_inside = true
	var hit := vw.get_world_3d().direct_space_state.intersect_ray(q)
	return TreeStock.of_hit(vw, hit["collider"], hit["shape"]) if not hit.is_empty() else ""


func _stand(vw: ValleyWorld, where: String, at: Vector3) -> void:
	var fn := func() -> Array[Vector3]: return [at] as Array[Vector3]
	vw.overworld.field_nodes.focus_fn = fn
	await _drawn(vw)
	var all := TreeStock.near(vw, at, 90.0)
	_ok(all.size() > 5, "T1 %s: %d trees within 90 m" % [where, all.size()])
	if all.is_empty():
		return
	var odd := all.filter(func(r: Dictionary) -> bool: return float(r["radius_m"]) < 0.05 or float(r["radius_m"]) > 2.0 or float(r["height_m"]) < 1.0 or float(r["height_m"]) > 60.0)
	_ok(odd.is_empty(), "T1 %s: each has the measure of a tree: %s" % [where, odd.slice(0, 2)])
	var t: Dictionary = all[0]
	var many := TreeStock.near(vw, at, 90.0).size()
	var seen := _seen(vw, t)
	var solid := _solid(vw, t)
	_ok(seen > 0 and solid > 0, "T2 %s: %s is drawn in %d sets and has %d shapes" % [where, t["id"], seen, solid])
	var met := await _ray(vw, t)
	_ok(met == String(t["id"]), "T2 %s: a ray at its bole names it (%s)" % [where, met])
	_ok(TreeStock.take(vw, String(t["id"])) and not TreeStock.take(vw, String(t["id"])), "T2 %s: taken once" % where)
	await _drawn(vw)
	_ok(_seen(vw, t) == 0, "T2 %s: nothing draws it" % where)
	_ok(_solid(vw, t) == 0 and (await _ray(vw, t)) != String(t["id"]), "T2 %s: nothing of it stops a body" % where)
	_ok(TreeStock.near(vw, at, 90.0).size() == many - 1 and TreeStock.taken(vw) == PackedStringArray([t["id"]]), "T2 %s: one tree fewer, and one in the list" % where)
	_ok(TreeStock.give_back(vw, String(t["id"])), "T3 %s: given back" % where)
	await _drawn(vw)
	_ok(_seen(vw, t) == seen and _solid(vw, t) == solid and _has(vw, t) and TreeStock.taken(vw).is_empty(), "T3 %s: it stands as before" % where)


## The sawn tree: every triangle is in one of the three, each half ends at the cut and is closed there.
func _sawn(vw: ValleyWorld) -> void:
	var bank: Object = vw.overworld.bank
	for kind: String in ["oak_a", "pine_a", "birch_a"]:
		var m: Mesh = bank.call(&"shadow_mesh_of", kind)
		var p := TreeStock.sawn(m, 0.7)
		if p["stump"] == null or p["trunk"] == null or p["crown"] == null:
			_ok(false, "T5 %s comes apart in three" % kind)
			continue
		var s := (p["stump"] as Mesh).get_aabb()
		var t := (p["trunk"] as Mesh).get_aabb()
		_ok(s.end.y < 0.701 and t.position.y > 0.699 and is_equal_approx(t.end.y, maxf(t.end.y, 1.0)), "T5 %s: the stump ends and the trunk begins at the cut (%.3f, %.3f)" % [kind, s.end.y, t.position.y])
		var area := _area(m)
		var parts := _area(p["stump"]) + _area(p["trunk"]) + _area(p["crown"])
		var lid := _lid(p["stump"], 0.7)
		_ok(lid > 0.01 and absf(lid - _lid(p["trunk"], 0.7)) < 0.001 and absf(parts - 2.0 * lid - area) < 0.001 * area, "T5 %s: nothing is lost, both cuts are closed (%.3f m2 of wood)" % [kind, lid])


static func _area(m: Mesh) -> float:
	var f := m.get_faces()
	var a := 0.0
	for i in range(0, f.size(), 3):
		a += (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).length() * 0.5
	return a


static func _lid(m: Mesh, y: float) -> float:
	var f := m.get_faces()
	var a := 0.0
	for i in range(0, f.size(), 3):
		if absf(f[i].y - y) < 0.0001 and absf(f[i + 1].y - y) < 0.0001 and absf(f[i + 2].y - y) < 0.0001:
			a += (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).length() * 0.5
	return a
