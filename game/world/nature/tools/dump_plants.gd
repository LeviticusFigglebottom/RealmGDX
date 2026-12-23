extends SceneTree
## Writes plants' meshes as raw floats for tools/nature_preview.py, a small software drawing for a first look without
## the PC's window, and prints their triangles. Never a judgement of the look: that is made on GPU frames.
##   godot --headless --path game --script res://world/nature/tools/dump_plants.gd -- out=<dir> [what=trees|plants|pieces] [only=a,b]

const Plants := preload("res://world/nature/plant_meshes.gd")
const FloraSet := preload("res://world/foliage/biome_flora_set.gd")
const Fine := preload("res://world/nature/fine_flora.gd")


func _initialize() -> void:
	var out := ""
	var what := "trees"
	var only: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("what="):
			what = a.substr(5)
		elif a.begins_with("only="):
			only = a.substr(5).split(",", false)
	DirAccess.make_dir_recursive_absolute(out)
	if what == "plants":
		for k: String in Plants.KINDS:
			if only.is_empty() or only.has(k):
				_write(out, k, Plants.build(k), 0.0)
	elif what == "pieces":
		var Pieces: GDScript = load("res://world/nature/nature_pieces.gd")
		for k2: String in Pieces.KINDS:
			if only.is_empty() or only.has(k2):
				_write(out, k2, Pieces.make(k2, 77)["arrays"], 1.0)
	else:
		var fs := FloraSet.new()
		var names := fs.variants.keys()
		for v: String in VoxelOverworld.Bank.SPECS:
			if not names.has(v):
				names.append(v)
		var t0 := Time.get_ticks_msec()
		for v: String in names:
			if not only.is_empty() and not only.has(v):
				continue
			var b := fs.fine_levels(v)
			if b.is_empty():
				continue
			_write(out, v, b[0]["arrays"], 1.0)
			_write(out, v + "~mid", b[1]["arrays"], 1.0)
			if b.size() > 2:
				_write(out, v + "~far", b[2]["arrays"], 1.0)
		print("built in %d ms" % (Time.get_ticks_msec() - t0))
	quit()


func _write(dir: String, name: String, a: Array, kind: float) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var f := PackedFloat32Array()
	for i in ix:
		f.append_array([v[i].x, v[i].y, v[i].z, n[i].x, n[i].y, n[i].z, c[i].r, c[i].g, c[i].b, c[i].a if kind == 0.0 else 0.0])
	var fa := FileAccess.open(dir.path_join(name + ".f32"), FileAccess.WRITE)
	fa.store_buffer(f.to_byte_array())
	print("%-22s %6d tris" % [name, ix.size() / 3])
