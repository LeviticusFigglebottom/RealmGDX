extends SceneTree
## Two terrain mesh caches, tile by tile: godot --headless --path game --script <this> -- a=<file> b=<file>
const O := preload("res://world/grammar/voxel_overworld.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")


## The points of a tile that lie on its rim, each once.
func _rim(v: PackedVector3Array) -> Dictionary:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in v:
		lo = lo.min(Vector2(q.x, q.z))
		hi = hi.max(Vector2(q.x, q.z))
	var out := {}
	for q in v:
		if q.x == lo.x or q.x == hi.x or q.z == lo.y or q.z == hi.y:
			out[q] = true
	return out


func _initialize() -> void:
	var p := {}
	for s: String in OS.get_cmdline_user_args():
		p[s.get_slice("=", 0)] = s.substr(s.find("=") + 1)
	var n := F.TILES * F.TILES
	var a: Dictionary = O._terrain_file_read(String(p["a"]), n)
	var b: Dictionary = O._terrain_file_read(String(p["b"]), n)
	print("TM read a=%s b=%s" % [not a.is_empty(), not b.is_empty()])
	if a.is_empty() or b.is_empty():
		quit(1)
		return
	var names := {Mesh.ARRAY_VERTEX: "vertex", Mesh.ARRAY_NORMAL: "normal", Mesh.ARRAY_COLOR: "color", Mesh.ARRAY_TEX_UV: "uv"}
	var tiles_off := 0
	for t in n:
		var x: Array = (a["out"] as Array)[t]
		var y: Array = (b["out"] as Array)[t]
		var said: Array[String] = []
		var ra: float = (a["relief"] as PackedFloat32Array)[t]
		var rb: float = (b["relief"] as PackedFloat32Array)[t]
		if ra != rb:
			said.append("relief %.6f/%.6f" % [ra, rb])
		if typeof(x[Mesh.ARRAY_VERTEX]) != typeof(y[Mesh.ARRAY_VERTEX]):
			print("TM tile %d is in one file only" % t)
			tiles_off += 1
			continue
		if typeof(x[Mesh.ARRAY_VERTEX]) == TYPE_NIL:
			continue
		var va: PackedVector3Array = x[Mesh.ARRAY_VERTEX]
		var vb: PackedVector3Array = y[Mesh.ARRAY_VERTEX]
		for slot: int in names:
			if typeof(x[slot]) == TYPE_NIL or typeof(y[slot]) == TYPE_NIL:
				continue
			var fu: PackedFloat32Array = (x[slot].to_byte_array() as PackedByteArray).to_float32_array()
			var fv: PackedFloat32Array = (y[slot].to_byte_array() as PackedByteArray).to_float32_array()
			if fu == fv:
				continue
			if fu.size() != fv.size():
				said.append("%s COUNT %d/%d" % [names[slot], fu.size(), fv.size()])
				continue
			var off := 0
			var most := 0.0
			var at := 0
			for i in fu.size():
				if fu[i] != fv[i]:
					off += 1
					if absf(fu[i] - fv[i]) > most:
						most = absf(fu[i] - fv[i])
						at = i
			said.append("%s %d of %d numbers differ, most %.9f at vertex %s" % [names[slot], off, fu.size(), most, str(va[at * va.size() / fu.size()])])
		if x[Mesh.ARRAY_INDEX] != y[Mesh.ARRAY_INDEX]:
			said.append("index differs (%d/%d)" % [x[Mesh.ARRAY_INDEX].size(), y[Mesh.ARRAY_INDEX].size()])
		if va != vb:
			var pa := _rim(va)
			var pb := _rim(vb)
			var only := 0
			for q: Vector3 in pa:
				only += 0 if pb.has(q) else 1
			for q: Vector3 in pb:
				only += 0 if pa.has(q) else 1
			said.append("RIM points %d/%d, in one file only %d" % [pa.size(), pb.size(), only])
		if not said.is_empty():
			tiles_off += 1
			print("TM tile %d (%d, %d): %s" % [t, t % F.TILES, t / F.TILES, "; ".join(said)])
	print("TM %d of %d tiles differ" % [tiles_off, n])
	quit()
