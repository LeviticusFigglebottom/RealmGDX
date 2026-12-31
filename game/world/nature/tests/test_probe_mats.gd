extends SceneTree
## godot --headless --fixed-fps 60 --path game --script res://world/nature/tests/test_probe_mats.gd
const F := preload("res://world/grammar/voxel_terrain_field.gd")
func _initialize() -> void:
	var b := ValleyLandscapeBuilder.new()
	b.prepare(1)
	var f: VoxelTerrainField = b.voxel_field
	print("FAIL-LIST rev %d x from -74 by 0.5; mat, height, * pool shore" % f.land_rev)
	for j in 22:
		var z := -169.875 + float(j) * 0.5
		var row := ""
		for i in 26:
			var x := -73.875 + float(i) * 0.5
			var m := f.cell_m(int(floor((x - f.x0) * 4.0)), int(floor((z - f.z0) * 4.0)))
			row += " %d%s%.1f" % [m >> 2, "*" if F._pool_shore(x, z) else ":", f.surface_at(x, z)]
		print("FAIL-LIST z%.1f%s" % [z, row])
	quit(1)
