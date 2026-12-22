extends SceneTree
## P1 perf: what the Sunken Flagon's buffers are made of (headless; tools/perf/vram_count.gd), by branch and by node:
##   godot --headless --path game --script res://tools/perf/inn_census.gd
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var VC: GDScript = load("res://tools/perf/vram_count.gd")
	var inn: Node = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	root.add_child(inn)
	for _i in 60:
		await process_frame
	var seen := {}
	var by := {}
	var rows: Array = []
	var tris := 0
	for n: Node in inn.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = (n as MeshInstance3D).mesh if n is MeshInstance3D else null
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			m = (n as MultiMeshInstance3D).multimesh.mesh
			by["(instances)"] = int(by.get("(instances)", 0)) + int(VC.call("multimesh_bytes", (n as MultiMeshInstance3D).multimesh))
		if m == null or seen.has(m):
			continue
		seen[m] = true
		var b := int(VC.call("mesh_bytes", m))
		var branch := String(inn.get_path_to(n)).get_slice("/", 0) + "/" + String(inn.get_path_to(n)).get_slice("/", 1).rstrip("0123456789")
		by[branch] = int(by.get(branch, 0)) + b
		rows.append([b, String(inn.get_path_to(n)), m.get_surface_count(), str(m.get_aabb().size)])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) > int(y[0]))
	var keys := by.keys()
	keys.sort_custom(func(x: String, y: String) -> bool: return int(by[x]) > int(by[y]))
	var total := 0
	for k: String in keys:
		total += int(by[k])
	print("INN_CENSUS total %.1f MB in %d meshes" % [total / 1048576.0, seen.size()])
	for k2: String in keys.slice(0, 16):
		print("INN_CENSUS   %-50s %8.1f MB" % [k2, int(by[k2]) / 1048576.0])
	for r: Array in rows.slice(0, 14):
		print("INN_CENSUS      %7.1f MB  %s  %d surfaces  %s" % [int(r[0]) / 1048576.0, r[1], r[2], r[3]])
	quit()
