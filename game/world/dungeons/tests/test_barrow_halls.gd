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


## The framing itself: the lens stands behind his shoulder and inside the room (never raised over the walls).
func _camera() -> void:
	var v := InteriorView.new()
	var asp := 16.0 / 9.0
	_ok("C1", v.get("raised_boom") == null and v.get("raised_pitch") == null, "There is no raised view: the lens has no place outside the room", "")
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
