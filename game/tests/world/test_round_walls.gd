extends SceneTree
## Round rooms take their light as the curve they stand for (interior_cut.gdshader, ValleySiteDungeons.rounds_of and mark_rounds):
##   RW1 every drawn piece that holds a stretch of a round room's wall carries that room's numbers (PLANTED: a piece without them is told)
##   RW2 the numbers lie where the wall is drawn: the upright faces in reach of the shader's curve go all round each room
##       (PLANTED: a metre and a half beside it they do not)
## How it looks nobody can say here: that is for a picture.
## godot --headless --path game --script res://tests/world/test_round_walls.gd

const V := preload("res://scenes/valley/valley_site_dungeons.gd")
const S := 1.0 / 16.0
const BINS := 24
const KINDS := ["barrow", "crypt", "tower", "temple", "mine", "keep"]

var _bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	_bad += 0 if c else 1
	print("  %s %s" % ["ok  " if c else "FAIL", what])


func _run() -> void:
	var rooms := 0
	var levels := 0
	var bare: Array[String] = []
	var thin: Array[String] = []
	var beside := 0
	var shapes := {}
	for i in 24:
		if rooms >= 8:
			break
		var kind: String = KINDS[posmod(i, KINDS.size())]
		var plan := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "round_%d" % i, seed = 4000 + i * 131, kind = kind, tier = 2}), {})
		if plan.is_empty():
			continue
		var built := SiteDungeonBuilder.build_level(plan, 0)
		var vol: VoxelVolume = built["volume"]
		var sz := vol.get_size()
		var off := V.local_off_of(sz)
		var rounds := V.rounds_of(built, off)
		if rounds.is_empty():
			continue
		levels += 1
		rooms += rounds.size()
		var pieces: Array[MeshInstance3D] = []
		var row := ceili(float(sz.x) / V.VIS_CHUNK)
		for cz in range(0, sz.z, V.VIS_CHUNK):
			for cx in range(0, sz.x, V.VIS_CHUNK):
				var mi := MeshInstance3D.new()
				mi.mesh = V.vis_mesh(vol, Vector2i(cx, cz), off)
				pieces.append(V.mark_rounds(mi, pieces.size(), sz.x, rounds, off))
		for r: PackedVector4Array in rounds:
			shapes[r[1].z] = true
			var seen := {}
			var moved := {}
			for k in BINS * 4:
				var p := _on_curve(r, TAU * float(k) / float(BINS * 4))
				var at := Vector2i(((p.x / S - off.x) / V.VIS_CHUNK) as int, ((p.y / S - off.z) / V.VIS_CHUNK) as int)
				var piece: MeshInstance3D = pieces[at.y * row + at.x]
				if piece.mesh != null and not _carries(piece, r):
					bare.append("%s %s piece %s" % [kind, r[0], at])
			for piece2: MeshInstance3D in pieces:
				if piece2.mesh != null and _carries(piece2, r):
					_faces(piece2.mesh as ArrayMesh, r, seen)
					var wrong := r.duplicate()
					wrong[0] = r[0] + Vector4(1.5, 1.5, 0.0, 0.0)
					_faces(piece2.mesh as ArrayMesh, wrong, moved)
			# Doorways, and the four straight walls of eight-sided rooms, take their share of the ring.
			if seen.size() < BINS / 3.0:
				thin.append("%s %s %d of %d" % [kind, r[0], seen.size(), BINS])
			beside += 1 if moved.size() < seen.size() else 0
		var blank := MeshInstance3D.new()
		if levels == 1:
			_ok(not _carries(blank, rounds[0]), "RW1 PLANTED: a piece without the numbers is told")
		blank.free()
		for m: MeshInstance3D in pieces:
			m.free()
	print("  %d round rooms on %d levels, shapes %s" % [rooms, levels, shapes.keys()])
	_ok(rooms >= 4, "RW0 there are round rooms to look at")
	_ok(bare.is_empty(), "RW1 every piece knows its round walls %d %s" % [bare.size(), " ".join(PackedStringArray(bare.slice(0, 4)))])
	_ok(thin.is_empty(), "RW2 the curve lies on the drawn wall %s" % " ".join(PackedStringArray(thin.slice(0, 6))))
	_ok(beside == rooms, "RW2 PLANTED: beside the wall there is less of it, %d of %d" % [beside, rooms])
	print("test_round_walls: %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(0 if _bad == 0 else 1)


func _on_curve(r: PackedVector4Array, a: float) -> Vector2:
	var c := cos(a)
	var s := sin(a)
	var k := 1.0 if r[1].z < 0.5 else minf(1.42 / (absf(c) + absf(s)), 1.0 / maxf(absf(c), absf(s)))
	return Vector2(r[0].x + c * k * r[0].z * 0.995, r[0].y + s * k * r[0].w * 0.995)


func _carries(mi: MeshInstance3D, r: PackedVector4Array) -> bool:
	for n: StringName in [&"round_a", &"round_b"]:
		var v: Variant = mi.get_instance_shader_parameter(n)
		if v is Vector4 and (v as Vector4).is_equal_approx(r[0]):
			return true
	return false


## The directions, of BINS, in which an upright face lies in the shader's reach of room `r`'s curve.
func _faces(m: ArrayMesh, r: PackedVector4Array, into: Dictionary) -> void:
	for si in m.get_surface_count():
		var a := m.surface_get_arrays(si)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in vs.size():
			if absf(ns[i].y) > 0.1 or vs[i].y < r[1].x - 0.001 or vs[i].y > r[1].y + 0.001:
				continue
			var d := Vector2(vs[i].x - r[0].x, vs[i].z - r[0].y)
			var q := Vector2(d.x / r[0].z, d.y / r[0].w)
			var past := (q.length() - 1.0) * minf(r[0].z, r[0].w)
			if r[1].z > 0.5:
				past = (absf(q.x) + absf(q.y) - 1.42) / Vector2(1.0 / r[0].z, 1.0 / r[0].w).length()
			if absf(past) <= 1.6 * S and Vector2(ns[i].x, ns[i].z).dot(-d) >= 0.0:
				into[posmod(int(d.angle() / TAU * BINS + BINS), BINS)] = true
