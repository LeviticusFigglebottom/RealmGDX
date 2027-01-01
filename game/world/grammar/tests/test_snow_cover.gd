extends SceneTree
## What no snow falls on (VoxelVolume.mark_cover, read by voxel.gdshader as COLOR.a 0.9): a room's floor and shelf, what stands under an
## awning, in a gateway and in a cave's mouth. What it does fall on: a chimney's top, a sill, a roof, a ruin without one.
##   godot --headless --path game --script res://world/grammar/tests/test_snow_cover.gd [-- plant=blind] [cost=1]
## Plant: blind = the meshes are made without the marks. cost=1 also prints what the marks cost the prefabs in vertices and time.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const COVERED := 0.9
const SIZE := Vector3i(64, 64, 64)

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _vol() -> VoxelVolume:
	var v := VoxelVolume.new()
	v.create(SIZE)
	v.set_palette_entry(1, Color(0.5, 0.4, 0.3), 0.0, false)
	v.fill_box(Vector3i(0, 0, 0), Vector3i(63, 1, 63), 1)          # the ground
	return v


## The openness the mesh says at the top of the voxel (x, y, z): 1 under the sky, 0.9 where something covers it, -1 when no face is there.
func _open(v: VoxelVolume, x: int, y: int, z: int) -> float:
	var p := Vector3(x + 0.5, y + 1, z + 0.5)
	var m: ArrayMesh = v.build_mesh_merged(Vector2i.ZERO, Vector2i(SIZE.x, SIZE.z), 1.0, Vector3.ZERO)
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var cs: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, ix.size(), 3):
			if ns[ix[t]].y < 0.5 or absf(vs[ix[t]].y - p.y) > 0.01:
				continue
			if Geometry2D.point_is_inside_triangle(Vector2(p.x + 0.13, p.z + 0.07), Vector2(vs[ix[t]].x, vs[ix[t]].z), Vector2(vs[ix[t + 1]].x, vs[ix[t + 1]].z), Vector2(vs[ix[t + 2]].x, vs[ix[t + 2]].z)):
				return cs[ix[t]].a
	return -1.0


func _dry(v: VoxelVolume, at: Vector3i) -> bool:
	return absf(_open(v, at.x, at.y, at.z) - COVERED) < 0.01


func _white(v: VoxelVolume, at: Vector3i) -> bool:
	return absf(_open(v, at.x, at.y, at.z) - 1.0) < 0.001


func _initialize() -> void:
	var blind := OS.get_cmdline_user_args().has("plant=blind")
	if not VoxelVolume.new().has_method(&"mark_cover"):
		_ok(false, "the native library knows mark_cover")
	var mark := func(v: VoxelVolume) -> VoxelVolume:
		if not blind:
			Craft.mark_cover(v)
		return v

	# A house: four walls, a door, a shelf, a roof that hangs over by four voxels, a chimney through it, a sill outside.
	var h := _vol()
	h.fill_box(Vector3i(12, 2, 12), Vector3i(51, 40, 51), 1)
	h.fill_box(Vector3i(16, 2, 16), Vector3i(47, 39, 47), 0)
	h.fill_box(Vector3i(28, 2, 12), Vector3i(35, 33, 15), 0)          # the open door
	h.fill_box(Vector3i(18, 14, 42), Vector3i(45, 15, 47), 1)         # a shelf at the back wall
	h.fill_box(Vector3i(8, 41, 8), Vector3i(55, 43, 55), 1)           # the roof
	h.fill_box(Vector3i(40, 44, 40), Vector3i(45, 55, 45), 1)         # the chimney
	h.fill_box(Vector3i(18, 16, 10), Vector3i(25, 17, 11), 1)         # a sill in the front wall
	mark.call(h)
	_ok(_dry(h, Vector3i(30, 1, 30)), "a room's floor stays clear")
	_ok(_dry(h, Vector3i(30, 1, 17)), "and behind the open door")
	_ok(_dry(h, Vector3i(20, 15, 44)), "a shelf in it")
	_ok(_white(h, Vector3i(42, 55, 42)), "the chimney's top takes snow")
	_ok(_white(h, Vector3i(20, 43, 20)) and _white(h, Vector3i(8, 43, 30)), "the roof, to its edge")
	_ok(_white(h, Vector3i(20, 17, 10)), "the sill outside, though the eaves hang over it")
	_ok(_white(h, Vector3i(30, 1, 3)), "the ground before the house")

	# A stall: a cloth on four posts.
	var a := _vol()
	for p: Vector2i in [Vector2i(16, 16), Vector2i(47, 16), Vector2i(16, 47), Vector2i(47, 47)]:
		a.fill_box(Vector3i(p.x, 2, p.y), Vector3i(p.x, 35, p.y), 1)
	a.fill_box(Vector3i(12, 36, 12), Vector3i(51, 36, 51), 1)
	a.fill_box(Vector3i(24, 2, 24), Vector3i(39, 12, 39), 1)
	mark.call(a)
	_ok(_dry(a, Vector3i(30, 12, 30)), "the goods under an awning stay clear")
	_ok(_white(a, Vector3i(30, 36, 30)) and _white(a, Vector3i(12, 1, 30)), "its cloth and the ground at its edge do not")

	# A gateway through a wall, and a cave's mouth: rock over a hollow that is open to one side.
	var g := _vol()
	g.fill_box(Vector3i(0, 2, 20), Vector3i(63, 50, 43), 1)
	g.fill_box(Vector3i(22, 2, 20), Vector3i(41, 30, 43), 0)
	mark.call(g)
	_ok(_dry(g, Vector3i(31, 1, 31)) and _white(g, Vector3i(31, 1, 5)) and _white(g, Vector3i(31, 50, 31)), "a gateway stays clear, its road before it and its walk do not")
	var c := _vol()
	c.fill_box(Vector3i(0, 2, 16), Vector3i(63, 60, 63), 1)
	c.fill_box(Vector3i(20, 2, 16), Vector3i(43, 24, 50), 0)
	mark.call(c)
	_ok(_dry(c, Vector3i(31, 1, 40)) and _dry(c, Vector3i(31, 1, 26)) and _white(c, Vector3i(31, 60, 31)), "a cave's mouth stays clear, the rock over it does not")

	# A ruin: the house's walls, no roof.
	var r := _vol()
	r.fill_box(Vector3i(12, 2, 12), Vector3i(51, 30, 51), 1)
	r.fill_box(Vector3i(16, 2, 16), Vector3i(47, 63, 47), 0)
	mark.call(r)
	_ok(_white(r, Vector3i(30, 1, 30)) and _white(r, Vector3i(13, 30, 30)), "a ruin without a roof: its floor and its walls' tops take snow")
	var room := _vol()
	if room.has_method(&"mark_cover") and not blind:
		room.call(&"mark_cover", true)
	_ok(_dry(room, Vector3i(30, 1, 30)), "what a room is furnished with is marked whole")

	if OS.get_cmdline_user_args().has("cost=1"):
		_cost()
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


## The prefabs' vertices and meshing time with the marks and without.
func _cost() -> void:
	var craft := Craft.new()
	var tot := [0, 0, 0, 0, 0]
	for list: Array in [M4StructureBuilder.ALL_TYPES, M5StructureBuilder.ALL_TYPES, CottageGrammar.TYPES]:
		for t: StringName in list:
			var v := (craft.grow_structure(String(t), 1) as Dictionary).get("vol") as VoxelVolume
			if v == null:
				continue
			var to := Vector2i(v.get_size().x, v.get_size().z)
			var t0 := Time.get_ticks_usec()
			var plain: ArrayMesh = v.build_mesh_merged(Vector2i.ZERO, to, Craft.S, Vector3.ZERO)
			var t1 := Time.get_ticks_usec()
			Craft.mark_cover(v)
			var t2 := Time.get_ticks_usec()
			var marked: ArrayMesh = v.build_mesh_merged(Vector2i.ZERO, to, Craft.S, Vector3.ZERO)
			var t3 := Time.get_ticks_usec()
			tot[0] += 1
			tot[1] += _verts(plain)
			tot[2] += _verts(marked)
			tot[3] += t1 - t0
			tot[4] += t3 - t1
			print("     %s: %d -> %d vertices, marks %.1f ms" % [t, _verts(plain), _verts(marked), (t2 - t1) / 1000.0])
	print("COST %d prefabs: %d -> %d vertices (%+.2f%%), meshing %.0f -> %.0f ms" % [tot[0], tot[1], tot[2], 100.0 * (tot[2] - tot[1]) / maxf(tot[1], 1.0), tot[3] / 1000.0, tot[4] / 1000.0])


static func _verts(m: ArrayMesh) -> int:
	var n := 0
	for s in (m.get_surface_count() if m != null else 0):
		n += m.surface_get_array_len(s)
	return n
