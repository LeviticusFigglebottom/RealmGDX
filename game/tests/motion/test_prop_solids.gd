extends SceneTree
## Nobody walks through a hut, a tent pole, a lock-up or a siege engine, and nobody is stopped by air (PropSolids, lane
## prod-motion). Headless. Run: godot --headless --path game --script res://tests/motion/test_prop_solids.gd
##
##   BLOCK   a walker (the player's capsule over a step) stood on a grid all over each model touches a box wherever the
##           model's cells reach into the body
##   FREE    and touches none where no cell is near
##   BOXES   simple: no model takes more than 120
##   OPEN    the ways in stay open (a tent's mouth, the barrow's, the mine's), and the walls beside them do not
##   PLACED  the siege camp, the lock-up, a wagon on the road (it closes round nobody), the wild places' props and the raised wall give their bodies on the world layer;
##           at twice the size (the windmill) the boxes are twice the size
##   PLANTED the tent as one box over all of it fails OPEN; the tent without its cloth fails BLOCK

const GRID := 0.2
const FEET := 0.3
## model -> [[from, to, "open" | "shut"], ...], voxels from the model's origin, its front +z
const WAYS := {
	"camp_tent": [[Vector2(0, 45), Vector2(0, 0), "open"], [Vector2(-45, 0), Vector2(0, 0), "shut"], [Vector2(45, 8), Vector2(0, 8), "shut"]],
	"barrow_mouth": [[Vector2(0, 45), Vector2(0, 21), "open"], [Vector2(0, -60), Vector2(0, 0), "shut"]],
	"mine_mouth": [[Vector2(0, 40), Vector2(0, 17), "open"], [Vector2(0, 40), Vector2(0, -20), "shut"], [Vector2(-25, 40), Vector2(-25, 0), "shut"]],
	"lockup": [[Vector2(-50, 0), Vector2(0, 0), "shut"], [Vector2(0, 60), Vector2(0, 0), "shut"], [Vector2(0, 0), Vector2(0, -60), "shut"]],
	"hut": [[Vector2(0, 60), Vector2(0, 0), "shut"], [Vector2(-60, 0), Vector2(0, 0), "shut"]],
	"trebuchet": [[Vector2(-40, 0), Vector2(40, 0), "shut"]],
	"ram_shed": [[Vector2(-40, 5), Vector2(40, 5), "shut"], [Vector2(0, 70), Vector2(0, 0), "shut"]],
	"wagon_body": [[Vector2(-40, 0), Vector2(40, 0), "shut"]],
}

var _ok_n := 0
var _bad_n := 0
var _stage: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, detail := "") -> void:
	if ok:
		_ok_n += 1
	else:
		_bad_n += 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", id, "" if detail == "" else " -- " + detail])


func _run() -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	var names: Array = []
	for m: String in (AiVoxelModels.doc()["models"] as Dictionary):
		if AiVoxelModels.model(m).has("runs"):
			names.append(m)
	names.append_array(["palisade", "rubble", "cart_body"].filter(func(n: String) -> bool: return not AiVoxelModels.model(n).is_empty()))
	for m: String in names:
		var b := PropSolids.body([{"model": m, "xf": Transform3D.IDENTITY}])
		_stage.add_child(b)
		await physics_frame
		await physics_frame
		var r := _grid(m)
		_gate("BLOCK %s" % m, r[0] == 0, "%d of %d places inside it are open%s" % [r[0], r[1], r[4]])
		_gate("FREE %s" % m, r[2] == 0, "%d of %d places clear of it are shut%s" % [r[2], r[3], r[5]])
		_gate("BOXES %s" % m, b.get_child_count() > 0 and b.get_child_count() <= 120, str(b.get_child_count()))
		for w: Array in WAYS.get(m, []):
			var f := _way(w[0], w[1])
			_gate("OPEN %s %s to %s %s" % [m, w[0], w[1], w[2]], (f >= 1.0) == (w[2] == "open"), "goes %.2f of the way" % f)
		b.free()
	await _planted()
	await _placed()
	print("== test_prop_solids: %d passed, %d failed ==" % [_ok_n, _bad_n])
	quit(1 if _bad_n > 0 else 0)


func _capsule() -> CapsuleShape3D:
	var c := CapsuleShape3D.new()
	c.radius = RigActor.RADIUS
	c.height = RigActor.HEIGHT - FEET
	return c


func _touches(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _capsule()
	q.collision_mask = 1
	q.transform.origin = at + Vector3(0.0, FEET + (q.shape as CapsuleShape3D).height * 0.5, 0.0)
	return not _stage.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _way(a: Vector2, b: Vector2) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _capsule()
	q.collision_mask = 1
	var pa := Vector3(a.x, 0.0, a.y) * AiVoxelModels.S
	q.transform.origin = pa + Vector3(0.0, FEET + (q.shape as CapsuleShape3D).height * 0.5, 0.0)
	q.motion = Vector3(b.x, 0.0, b.y) * AiVoxelModels.S - pa
	var r := _stage.get_world_3d().direct_space_state.cast_motion(q)
	return float(r[0]) if r.size() == 2 else 1.0


## [inside but open, inside, clear but shut, clear, example, example]
func _grid(model: String) -> Array:
	var m := AiVoxelModels.model(model)
	var v := AiVoxelModels.voxel_m(m)
	var o: Array = m["origin"]
	var sz: Array = m["size"]
	var hard := {}        # columns with cells at the middle of a body
	var any := {}         # columns with cells anywhere a body reaches
	var rope := PropSolids.rope_of(m)
	for c: Array in AiVoxelModels.cells_of(model):
		if int(c[3]) in rope:
			continue
		var y := (float(int(c[1]) - int(o[1])) + 0.5) * v
		var k := Vector2i(int(c[0]) - int(o[0]), int(c[2]) - int(o[2]))
		if y > 0.6 and y < 1.25:
			hard[k] = true
		if y > 0.18 and y < 1.95:
			any[k] = true
	var out := [0, 0, 0, 0, "", ""]
	var x := -float(o[0]) * v - 0.6
	while x < (float(sz[0]) - float(o[0])) * v + 0.6:
		var z := -float(o[2]) * v - 0.6
		while z < (float(sz[2]) - float(o[2])) * v + 0.6:
			var inside := _near(hard, x, z, v, RigActor.RADIUS - 0.1)
			var clear := not _near(any, x, z, v, RigActor.RADIUS + 0.26)
			if inside or clear:
				var t := _touches(Vector3(x, 0.0, z))
				out[1 if inside else 3] += 1
				if inside and not t:
					out[0] += 1
					out[4] = ", as at (%.1f, %.1f) m" % [x, z]
				elif clear and t:
					out[2] += 1
					out[5] = ", as at (%.1f, %.1f) m" % [x, z]
			z += GRID
		x += GRID
	return out


func _near(cols: Dictionary, x: float, z: float, v: float, r: float) -> bool:
	for i in range(floori((x - r) / v), floori((x + r) / v) + 1):
		for j in range(floori((z - r) / v), floori((z + r) / v) + 1):
			if cols.has(Vector2i(i, j)):
				var dx := maxf(0.0, absf((i + 0.5) * v - x) - v * 0.5)
				var dz := maxf(0.0, absf((j + 0.5) * v - z) - v * 0.5)
				if dx * dx + dz * dz < r * r:
					return true
	return false


func _planted() -> void:
	var box := AiProps.build_colliders([{"model": "camp_tent", "xf": Transform3D.IDENTITY}])
	_stage.add_child(box)
	await physics_frame
	await physics_frame
	_gate("PLANTED one box over the tent", _way(Vector2(0, 45), Vector2(0, 0)) < 1.0, "its mouth is shut, as it was")
	box.free()
	await physics_frame
	await physics_frame
	_gate("PLANTED no boxes", int(_grid("camp_tent")[0]) > 50, "a walker goes through the cloth, as he did")


func _placed() -> void:
	var camp := ValleySiegeProps.build(_stage, Vector3.ZERO, Vector3(0, 0, 1), Vector3(0, 0, 40), Vector3(0, 0, 28), func(_x: float, _z: float) -> float: return 0.0)
	await physics_frame
	await physics_frame
	var without: Array = []
	for n: Node in camp.get_children():
		if n is MeshInstance3D and not String(n.name).contains("Banner") and _solid_of(n) == 0:
			without.append(n.name)
	_gate("PLACED the siege camp", without.is_empty() and _solid_of(camp.get_node(^"Tent3")) > 0, "without a body: %s" % str(without))
	camp.free()
	var pen := ValleyLawLife._pen(Vector3.ZERO, Vector3(0, 0, 3))
	_stage.add_child(pen)
	_gate("PLACED the lock-up", _solid_of(pen) > 0)
	pen.free()
	var rt := RoadTraffic.new()
	_stage.add_child(rt)
	rt._assemblies = {"wagon": [{"model": "wagon_body"}]}
	var g := RoadTraffic.Group.new()
	g.wagon = true
	rt._stand_solid(g, Transform3D.IDENTITY, [Vector3(0.2, 0.0, 0.2)])
	var over := g.solid.collision_layer
	rt._stand_solid(g, Transform3D.IDENTITY, [Vector3(4.0, 0.0, 0.0)])
	var beside := g.solid.collision_layer
	await physics_frame
	await physics_frame
	var hit := _way(Vector2(-40, 0), Vector2(40, 0))
	g.slow = 1.0
	rt._stand_solid(g, Transform3D(Basis.IDENTITY, Vector3(4.0, 0.0, 0.0)), [Vector3(4.0, 0.0, 0.0)])
	_gate("PLACED a wagon on the road", over == 0 and beside == 1 and hit < 1.0 and g.solid.collision_layer == 0,
		"with somebody where it stands %d, clear of it %d (a walker goes %.2f of the way), rolled onto somebody %d" % [over, beside, hit, g.solid.collision_layer])
	rt.free()
	var small := AABB()
	var big := AABB()
	for a: AABB in PropSolids.boxes("windmill", 1.0):
		small = a if small.size == Vector3.ZERO else small.merge(a)
	for a: AABB in PropSolids.boxes("windmill", 2.0):
		big = a if big.size == Vector3.ZERO else big.merge(a)
	_gate("PLACED the windmill at twice its size", big.size.z > small.size.z * 1.5 and big.size.y < 2.2, "%s against %s" % [big.size, small.size])
	var props: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../data/surfacing/wild_places.json"))) as Dictionary)["valley"]["props"]
	_gate("PLACED wild places", props["open"] == ["fairy_ring", "reed_hide"], "left open: %s" % str(props["open"]))


func _solid_of(n: Node) -> int:
	for c: Node in n.get_children():
		if c is StaticBody3D and (c as StaticBody3D).collision_layer & 1:
			return c.get_child_count()
	return 0
