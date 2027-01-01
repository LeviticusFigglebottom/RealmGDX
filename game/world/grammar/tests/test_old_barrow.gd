extends SceneTree
## The old barrow's turf (OldBarrow): ground that no page of the field has.
##   OB1  it leaves the meadow without an edge: all along its foot it is within a hand of the ground, and neither jumps nor leans on it there
##   OB2  nowhere does its earth core, nor the land beneath, come through the sheet
##   OB3  a journey saved where its side runs out now stands on it after the load, on his feet; who stood in the passage, on the stair or
##        before the door stays where he was
##   OB4  the meadow's grass grows on it as thick as beside it
##   OB5  one walks up its side and over it, and along its foot nobody is held
##   OP1  planted: nobody is lifted, and OB3 names how deep they stand; planted: a core as high as the sheet, and OB2 names it
## godot --headless --path game --script res://world/grammar/tests/test_old_barrow.gd

const S := 0.0625

var _good := 0
var _bad := 0
var w: ValleyWorld
var b: OldBarrow


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + (" -- " + more if more != "" else ""))
	_good += int(c)
	_bad += int(not c)


func _out(x: float, z: float) -> Vector3:
	return b.transform * Vector3(x, 0.0, z)


func _core(more := 0.0) -> Array:
	var v: Array = []
	for j in 64:
		for i in 76:
			var x := OldBarrow.LO.x + 0.1 + i * 0.25
			var z := OldBarrow.LO.y + 0.1 + j * 0.25
			var p := _out(x, z)
			if not b.covers(p.x, p.z):
				continue
			var y := b.y_at(p.x, p.z) - p.y
			if maxf(OldBarrow.core_top(x, z), 0.0 if OldBarrow.core_top(x, z) >= 2.0 * S else -9.0) + more > y - 0.05:
				v.append("earth %.2f over sheet %.2f at %.1f %.1f" % [OldBarrow.core_top(x, z), y, x, z])
			if OldBarrow.out_at(x, z) < 0.9 and w.landscape.voxel_field.surface_at(p.x, p.z) > b.y_at(p.x, p.z) - 0.02:
				v.append("land through it at %.1f %.1f" % [x, z])
	return v


func _sunk(lift: bool) -> Array:
	var v: Array = []
	for j in 34:
		for i in 40:
			var p := _out(OldBarrow.LO.x + i * 0.5, OldBarrow.LO.y + j * 0.5)
			if not b.covers(p.x, p.z):
				continue
			var l := b.transform.affine_inverse() * p
			if l.z > -5.6 and absf(l.x) < 2.6 and l.z < 3.0:
				continue
			var was := Vector3(p.x, w.landscape.voxel_field.surface_at(p.x, p.z) + 0.05, p.z)
			var now := w.settled(was) if lift else was
			if now.y < b.y_at(now.x, now.z) - 0.1 or now.y > b.y_at(now.x, now.z) + 0.4:
				v.append("%.2f m in the earth at %.1f %.1f" % [b.y_at(now.x, now.z) - now.y, l.x, l.z])
	return v


func _run() -> void:
	w = ValleyWorld.new()
	root.add_child(w)
	w.build_valley(null, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	for _i in 3:
		await physics_frame
	b = w.overworld.mound
	if b == null:
		_ok(false, "the barrow has its turf")
		quit(1)
		return
	var f := w.landscape.voxel_field
	var edge: Array = []
	var most := 0.0
	for k in 360:
		var a := TAU * k / 360.0
		var d := Vector2(sin(a), cos(a))
		var t := 2.0
		while OldBarrow.out_at(d.x * t, OldBarrow.MIDDLE_Z + d.y * t) < 0.985:
			t += 0.05
		var x := d.x * t
		var z := OldBarrow.MIDDLE_Z + d.y * t
		var p := _out(x, z)
		if not b.covers(p.x, p.z):
			continue
		var gap := absf(b.y_at(p.x, p.z) - f.surface_at(p.x, p.z))
		most = maxf(most, gap)
		if gap > 0.12:
			edge.append("%.2f m at %.1f %.1f" % [gap, x, z])
	_ok(edge.size() <= 12, "OB1 at its foot it is the meadow, at most %.2f m off" % most, "%d: %s" % [edge.size(), "; ".join(PackedStringArray(edge.slice(0, 8)))])
	var through := _core()
	_ok(through.is_empty(), "OB2 neither earth nor land comes through the turf", "%d: %s" % [through.size(), "; ".join(PackedStringArray(through.slice(0, 5)))])
	var sunk := _sunk(true)
	var stays: Array = []
	for q: Vector3 in [Vector3(0, 0.1, 1.3), Vector3(0, -0.9, -2.3), Vector3(0, -1.9, -4.5), Vector3(1.0, 0.1, 4.0), Vector3(0, 0.1, 7.5)]:
		var p := b.transform * q
		if w.settled(p).distance_to(p) > 0.02:
			stays.append("%s goes to %s" % [q, b.transform.affine_inverse() * w.settled(p)])
	_ok(sunk.is_empty() and stays.is_empty(), "OB3 whoever was saved there stands on it, and the passage keeps its people", "%s %s" % ["; ".join(PackedStringArray(sunk.slice(0, 5))), stays])
	var feet: Array = []
	for cell: Vector2i in w.overworld._plant_spots:
		var q: Vector3 = w.overworld._plant_spots[cell]
		if b.covers(q.x, q.y):
			feet.append(Vector2(q.x, q.y).round())
	print("  trees, shrubs and stones on it: %s" % [feet])
	print("  made in %d ms" % b.made_ms)
	# grass
	var gc := GroundCarpet.new()
	gc.setup(w.overworld, null, 1, "", 1.0)
	gc.mound = b
	var on := Vector2.ZERO                            # tufts, square metres
	var off := Vector2.ZERO
	var c0 := Vector2i(floori((b.position.x - 24.0) / GroundCarpet.CELL), floori((b.position.z - 24.0) / GroundCarpet.CELL))
	for cj in 7:
		for ci in 7:
			var c := c0 + Vector2i(ci, cj)
			var got := gc.cell_plants("near", c, f, true, 1.0)
			for kind: String in got:
				if not (kind.begins_with("grass") or kind.begins_with("tall")):
					continue
				var buf: PackedFloat32Array = got[kind]
				for o in range(0, buf.size(), GroundCarpet.STRIDE):
					if b.covers(buf[o + 3], buf[o + 11]):
						on.x += 1.0
						if absf(buf[o + 7] - b.y_at(buf[o + 3], buf[o + 11])) > 0.35:
							on.y += 1000.0
					elif f.mat_at(buf[o + 3], buf[o + 11]) >> 2 == VoxelTerrainField.Mat.MEADOW:
						off.x += 1.0
			for q in 256:
				var x := (c.x + (q % 16 + 0.5) / 16.0) * GroundCarpet.CELL
				var z := (c.y + (q / 16 + 0.5) / 16.0) * GroundCarpet.CELL
				if b.covers(x, z):
					on.y += 0.25
				elif f.mat_at(x, z) >> 2 == VoxelTerrainField.Mat.MEADOW and w.overworld._clear_of_keepouts(x, z, 0.1):
					off.y += 0.25
	gc.free()
	var dense := on.x / maxf(on.y, 0.1)
	var beside := off.x / maxf(off.y, 0.1)
	_ok(on.y < 1000.0 and on.x > 300 and dense > beside * 0.6, "OB4 %.1f tufts on a square metre of it, %.1f beside it" % [dense, beside], "%s %s" % [on, off])
	# walking: a capsule pushed up the side at four places
	var held: Array = []
	for from: Vector2 in [Vector2(9.9, -2.0), Vector2(-9.9, -3.5), Vector2(0.5, -11.4), Vector2(-8.9, 2.0)]:
		var body := CharacterBody3D.new()
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3
		cap.height = 1.7
		cs.shape = cap
		cs.position.y = 0.85
		body.add_child(cs)
		body.floor_max_angle = deg_to_rad(56.0)
		root.add_child(body)
		var at := _out(from.x, from.y)
		body.global_position = Vector3(at.x, f.surface_at(at.x, at.z) + 0.2, at.z)
		var goal := _out(0.0, -3.0)
		for _k in 420:
			var to := Vector3(goal.x - body.global_position.x, 0.0, goal.z - body.global_position.z)
			if to.length() < 0.6:
				break
			body.velocity = to.normalized() * 3.0 + Vector3.DOWN * (0.5 if body.is_on_floor() else 4.0)
			body.move_and_slide()
			await physics_frame
		var left := Vector2(goal.x - body.global_position.x, goal.z - body.global_position.z).length()
		if left > 0.8 or body.global_position.y < b.position.y + 4.5:
			held.append("from %s %.1f m short, %.1f m up" % [from, left, body.global_position.y - b.position.y])
		body.free()
	_ok(held.is_empty(), "OB5 he walks up its sides and its back to the crown", "; ".join(PackedStringArray(held)))
	var deep := _sunk(false)
	_ok(deep.size() > 100, "OP1 planted: nobody is lifted, and %d spots are in the earth" % deep.size(), "; ".join(PackedStringArray(deep.slice(0, 2))))
	_ok(_core(OldBarrow.CORE_IN + 0.2).size() > 100, "OP1 planted: a core as high as the sheet comes through")
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(int(_bad > 0))
