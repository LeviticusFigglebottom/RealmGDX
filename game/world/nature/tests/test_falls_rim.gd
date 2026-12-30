extends SceneTree
## The turf beside the home valley's falls where it runs out level with the wet rock (GroundCarpet._lips), seed 1.
##   FR1 stones, fern and hanging turf lie along that line: few metres of it are bare. It asks for the share of the line and for things to the
##       metre, not for a number of places: how long the line is depends on the cliff (-- old: counts it on the cliff in blocks)
##   FR2 a journey begun before ground 4 has the carpet it had: nothing there
##   FR3 they stand on the ground of the rim, none in the air and none buried
## Planted in FR1: the same rim measured with nothing laid. In FR3: the same things a metre higher.
## godot --headless --path game --script res://world/nature/tests/test_falls_rim.gd

const Lib := preload("res://tests/saves/home_land_lib.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const G := preload("res://world/nature/ground_carpet.gd")
const FALLS := Rect2(-96, -192, 32, 24)
const FROM := 16                       # floats to a plant
const PER_M := 2.0
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += int(not c)


func _initialize() -> void:
	_run.call_deferred()


## The places (m) along the line between sloping turf and the wet rock level with it.
func _line(f: VoxelTerrainField) -> PackedVector3Array:
	var out := PackedVector3Array()
	for jz in range(int(FALLS.position.y * 4.0), int(FALLS.end.y * 4.0)):
		for ix in range(int(FALLS.position.x * 4.0), int(FALLS.end.x * 4.0)):
			var ci := int(floor((ix * 0.25 + 0.1 - f.x0) * 4.0))
			var cj := int(floor((jz * 0.25 + 0.1 - f.z0) * 4.0))
			if not G._slopes(f, ci, cj) or not G.habitat(f.cell_m(ci, cj) >> 2, 99.0) in ["open", "lush", "dry", "verge", "forest"]:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if G._slopes(f, ci + d.x, cj + d.y) or f.cell_m(ci + d.x, cj + d.y) >> 2 != F.Mat.WET:
					continue
				var e := f.bend_at(float(ci) + 0.5 + 0.5 * d.x, float(cj) + 0.5 + 0.5 * d.y)
				if int(round(e - float(G._stands(f, ci + d.x, cj + d.y)))) < 1:
					out.append(Vector3(f.x0 + (float(ci) + 0.5 + 0.5 * d.x) * 0.25, e * 0.25, f.z0 + (float(cj) + 0.5 + 0.5 * d.y) * 0.25))
	return out


## What `_lips` lays there.
func _laid(f: VoxelTerrainField) -> PackedVector3Array:
	var cp := G.new()
	var got := {}
	for cz in range(int(floorf(FALLS.position.y / G.CELL)), int(ceilf(FALLS.end.y / G.CELL))):
		for cx in range(int(floorf(FALLS.position.x / G.CELL)), int(ceilf(FALLS.end.x / G.CELL))):
			cp._lips(got, Vector2i(cx, cz), f, [], [], [], null)
	cp.free()
	var out := PackedVector3Array()
	for kind: String in got:
		var a: PackedFloat32Array = got[kind]
		for k in range(0, a.size(), FROM):
			out.append(Vector3(a[k + 3], a[k + 7], a[k + 11]))
	return out


func _near(line: PackedVector3Array, things: PackedVector3Array) -> int:
	var n := 0
	for p in line:
		for q in things:
			if Vector2(p.x - q.x, p.z - q.z).length() < 0.6:
				n += 1
				break
	return n


## Three quarters of the line and more have something over them, and two things and more lie to its metre (a place of it is a quarter).
func _dressed(line: PackedVector3Array, things: PackedVector3Array) -> bool:
	return _near(line, things) * 4 > line.size() * 3 and float(things.size()) > PER_M * 0.25 * float(line.size())


func _run() -> void:
	var dir := OS.get_user_data_dir().path_join("falls_rim")
	DirAccess.make_dir_recursive_absolute(dir)
	F.grown_cliff = not OS.get_cmdline_user_args().has("old")
	var lv: LivingValley = await Lib.open(self, dir, {"seed": 1})
	var f: VoxelTerrainField = lv.world.landscape.voxel_field
	var line := _line(f)
	var things := _laid(f)
	var dressed := _near(line, things)
	_ok(f.land_rev >= F.SPRAY_REV and not line.is_empty() and _dressed(line, things) and not _dressed(line, PackedVector3Array()), "FR1 %d of %d places on the line between turf and level wet rock have something over them; planted, nothing laid: %d" % [dressed, line.size(), _near(line, PackedVector3Array())])
	var rev := f.land_rev
	f.land_rev = 3
	var old := _laid(f)
	f.land_rev = rev
	var on_line := 0
	var off := 0
	var up := 0
	for q in things:
		if old.has(q):
			continue
		on_line += 1
		var y := f.surface_at(q.x, q.z)
		off += int(absf(q.y - y) > 0.3)
		up += int(absf(q.y + 1.0 - y) > 0.3)
	_ok(things.size() - on_line == old.size() and float(on_line) > PER_M * 0.25 * float(line.size()), "FR2 ground 3 keeps its %d things and has none of the %d new ones" % [old.size(), on_line])
	_ok(off == 0 and up == on_line, "FR3 %d of the new ones off the ground; planted, a metre higher: %d" % [off, up])
	await Lib.close(self, lv)
	print("test_falls_rim: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
