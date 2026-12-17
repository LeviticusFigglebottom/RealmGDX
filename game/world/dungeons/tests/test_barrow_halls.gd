extends SceneTree
## P3 combat-feel round five: the widened barrow (BarrowHalls) and the camera that looks into it (InteriorView).
## godot --headless --path game --script res://world/dungeons/tests/test_barrow_halls.gd

const SEEDS := [4001, 42, 7, 99, 123456, 2, 31, 800]
const S := 1.0 / 16.0

var _pass := 0
var _fail := 0


func _ok(id: String, ok: bool, what: String, got: String) -> void:
	print("  [%s] [%s] %s -- %s" % ["PASS" if ok else "FAIL", id, what, got])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	print("=== BARROW HALLS ===")
	_halls()
	_camera()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(1 if _fail > 0 else 0)


func _halls() -> void:
	var lint_bad: Array = []
	var small: Array = []
	var low: Array = []
	var homes_bad: Array = []
	var overlap: Array = []
	var least_open := 1.0
	var burrows_min := 99
	for sd: int in SEEDS:
		var plan := BarrowHalls.plan_for(sd, &"lakeland", &"reliquary")
		var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
		var w := DungeonWalkability.lint(built, {keep_reach = true})
		if not bool(w.ok):
			lint_bad.append([sd, w.violations])
		var ids: Array = plan.rooms.keys()
		for i in ids.size():
			for j in range(i + 1, ids.size()):
				if _meet(plan.rooms[ids[i]], plan.rooms[ids[j]]):
					overlap.append([sd, ids[i], ids[j]])
		for u: Dictionary in plan.burrows:
			for rid: StringName in ids:
				if _meet(u, plan.rooms[rid]):
					overlap.append([sd, "burrow", rid])
		burrows_min = mini(burrows_min, plan.burrows.size())
		var vol: VoxelVolume = built.volume
		var solid := DungeonWalkability._solid_table(built.pal)
		for sp: String in plan.lairs:
			var r: Dictionary = plan.rooms[plan.lairs[sp]]
			if mini(r.hi.x - r.lo.x, r.hi.z - r.lo.z) * S < 8.99:
				small.append([sd, sp])
			# The middle 6 x 6 m: nothing to bump into from the knee to 4 m.
			var mid := Vector2i((r.lo.x + r.hi.x) / 2, (r.lo.z + r.hi.z) / 2)
			var open := 0
			var n := 0
			for dz in range(-48, 49, 4):
				for dx in range(-48, 49, 4):
					n += 1
					var clear := true
					for y in range(int(r.floor_y) + 6, int(r.floor_y) + 56, 2):
						if solid[vol.get_voxel(mid.x + dx, y, mid.y + dz)] == 1:
							clear = false
							break
					open += int(clear)
			least_open = minf(least_open, float(open) / n)
			if int(r.hi.y - r.floor_y) * S < 4.0:
				low.append([sd, sp])
		var occ := DungeonOccupants.plan(built, w.reach, sd)
		if not (occ.errors as Array).is_empty():
			homes_bad.append([sd, occ.errors])
		for o: Dictionary in occ.occupants:
			if String(o.species) == "goblin_tribe":
				var near := false
				for u: Dictionary in plan.burrows:
					near = near or Vector3(o.cell).distance_to(Vector3(u.home)) < 12.0
				if not near:
					homes_bad.append([sd, o.id, o.cell])
	_ok("H1", lint_bad.is_empty(), "%d seeds walk clean: every room, stair and the hoard reached, 2 m of headroom" % SEEDS.size(), str(lint_bad))
	_ok("H2", small.is_empty() and low.is_empty(), "The warren and the spider's hollow are 9 x 9 m and over 4 m high", "small %s low %s" % [str(small), str(low)])
	_ok("H3", least_open >= 0.98, "Their middle 6 x 6 m stands open", "least open share %.3f" % least_open)
	_ok("H4", overlap.is_empty() and burrows_min >= 3, "Rooms and burrows never run into one another; at least three burrows", "%s, fewest burrows %d" % [str(overlap), burrows_min])
	_ok("H5", homes_bad.is_empty(), "Every goblin starts in a burrow of the warren", str(homes_bad))
	var a := DungeonGrammar.build(BarrowHalls.plan_for(42, &"lakeland", &"reliquary"), null, Vector3i.ZERO)
	var b := DungeonGrammar.build(BarrowHalls.plan_for(42, &"lakeland", &"reliquary"), null, Vector3i.ZERO)
	_ok("H6", (a.volume as VoxelVolume).get_data() == (b.volume as VoxelVolume).get_data(), "The same seed digs the same barrow", "")


static func _meet(a: Dictionary, b: Dictionary) -> bool:
	return a.lo.x < b.hi.x and b.lo.x < a.hi.x and a.lo.z < b.hi.z and b.lo.z < a.hi.z


## The framing itself. The raised view (the last resort in a passage): for a foe at every bearing and distance, the
## resting locked lens shows the whole hero, off the foe, with no roll. The usual view stands behind him.
func _camera() -> void:
	var v := InteriorView.new()
	var worst_gap := INF
	var cut_off := 0
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = PlayerController.TP_FOV
	var asp := 16.0 / 9.0
	for side: float in [-1.0, 1.0]:
		for dist: float in [1.0, 1.5, 2.0, 3.0, 4.5]:
			for rest: float in [-0.22, 0.0, 0.22]:             # the dead zone either way
				var foe := Vector3(0.0, 0.0, -dist)
				var yaw := (v.side_angle + rest) * side
				var g := v.frame_group(Vector3.ZERO, [{"id": "a", "feet": foe}], "a")
				var at: Vector3 = Vector3(0.0, 1.05, 0.0) + g.shift
				var boom: float = v.raised_boom + float(g.back)
				var basis := Basis.from_euler(Vector3(v.raised_pitch, yaw, 0.0))
				var xf := Transform3D(basis, at + basis * Vector3(0.0, 0.0, boom))
				var th := tan(deg_to_rad(PlayerController.TP_FOV * 0.5))
				var px := func(p: Vector3) -> Vector2:
					var l := xf.affine_inverse() * p
					return Vector2(l.x / (-l.z * th * asp), l.y / (-l.z * th))
				for y: float in [0.0, 1.85]:
					for x: float in [-0.5, 0.5]:
						var q: Vector2 = px.call(Vector3(0.0, y, 0.0) + basis.x * x)
						if absf(q.x) > 0.95 or absf(q.y) > 0.9:
							cut_off += 1
				# How far the foe's chest stands from the hero's silhouette (his upright axis), in hero widths.
				var h0: Vector2 = px.call(Vector3(0.0, 0.2, 0.0))
				var h1: Vector2 = px.call(Vector3(0.0, 1.6, 0.0))
				var f: Vector2 = px.call(foe + Vector3(0.0, 0.9, 0.0))
				var c := Geometry2D.get_closest_point_to_segment(Vector2(f.x * asp, f.y), Vector2(h0.x * asp, h0.y), Vector2(h1.x * asp, h1.y))
				var wide := absf((px.call(basis.x * 0.5) as Vector2).x - (px.call(Vector3.ZERO) as Vector2).x) * asp
				if dist >= 1.5:
					worst_gap = minf(worst_gap, Vector2(f.x * asp, f.y).distance_to(c) / wide)
	cam.free()
	# Three foes round him at 2.2 m: every one of them in the picture, whichever he watches.
	var lost := 0
	var three: Array = []
	for k in 3:
		three.append({"id": str(k), "feet": Vector3(sin(TAU * k / 3.0), 0.0, cos(TAU * k / 3.0)) * 2.2})
	for k in 3:
		var foe_k: Vector3 = three[k].feet
		var g3 := v.frame_group(Vector3.ZERO, three, str(k))
		var b3 := Basis.from_euler(Vector3(v.raised_pitch, atan2(-foe_k.x, -foe_k.z) + v.side_angle, 0.0))
		var x3 := Transform3D(b3, Vector3(0.0, 1.05, 0.0) + (g3.shift as Vector3) + b3 * Vector3(0.0, 0.0, v.raised_boom + float(g3.back)))
		var t3 := tan(deg_to_rad(PlayerController.TP_FOV * 0.5))
		for r3: Dictionary in three:
			var l3 := x3.affine_inverse() * ((r3.feet as Vector3) + Vector3(0.0, 0.7, 0.0))
			if absf(l3.x / (-l3.z * t3 * asp)) > 0.95 or absf(l3.y / (-l3.z * t3)) > 0.95:
				lost += 1
	_ok("C4", lost == 0, "Set upon by three at 2.2 m, he and all of them are in frame", "%d out of frame" % lost)
	_ok("C1", cut_off == 0, "Locked on a foe 1 to 4.5 m off, the hero is whole in frame", "%d corners out of frame" % cut_off)
	_ok("C2", worst_gap > 0.9, "He never covers a foe 1.5 m off or farther", "nearest foe chest %.2f half-metres from his axis" % worst_gap)
	_ok("C3", v.raised_pitch < -0.3 and v.raised_pitch > -1.2, "Raised, it looks down into the room, never from straight above", "%.2f rad" % v.raised_pitch)
	# The usual view, locked on a foe 1 to 4.5 m off: behind his shoulder, hero from the hips up and foe both in frame.
	var out_of := 0
	var clear := INF
	var loc: Dictionary = PlayerController.TP_PROFILES[&"locked"]
	for d5: float in [1.0, 1.5, 2.0, 3.0, 4.5]:
		var b5 := Basis.from_euler(Vector3(PlayerController.LOCK_PITCH, PlayerController.LOCK_SIDE_ANGLE, 0.0))
		var x5 := Transform3D(b5, Vector3(0.0, float(loc.pivot), 0.0) + b5.x * float(loc.shoulder) + b5.z * v.boom)
		var t5 := tan(deg_to_rad(PlayerController.TP_FOV * 0.5))
		var at := func(p: Vector3) -> Vector2:
			var l := x5.affine_inverse() * p
			return Vector2(l.x / (-l.z * t5), l.y / (-l.z * t5))
		for p5: Vector3 in [Vector3(0, 1.8, 0), Vector3(0, 0.9, 0), Vector3(0, 0.3, -d5), Vector3(0, 1.6, -d5)]:
			var q5: Vector2 = at.call(p5)
			if absf(q5.x) > asp * 0.95 or absf(q5.y) > 0.95:
				out_of += 1
		if d5 >= 1.5:
			var half := absf((at.call(b5.x * 0.3) as Vector2).x - (at.call(Vector3.ZERO) as Vector2).x)
			clear = minf(clear, (at.call(Vector3(0, 1.1, -d5)) as Vector2).distance_to(Geometry2D.get_closest_point_to_segment(at.call(Vector3(0, 1.1, -d5)), at.call(Vector3(0, 0.2, 0)), at.call(Vector3(0, 1.6, 0)))) / half)
	_ok("C5", out_of == 0 and clear > 1.0 and v.boom >= 3.0 and v.boom <= 3.5, "Behind him, 3 to 3.5 m back: hero and foe in frame, the foe clear of his body",
		"%d points out of frame, foe %.2f body half-widths off his axis" % [out_of, clear])
