extends SceneTree
func _initialize() -> void:
	var d := DungeonBuilder.new()
	if not d.load_cache("user://dungeon_cache.bin") if d.has_method("load_cache") else true:
		d.build()
	var v := d.volume
	for z in [560, 566, 570, 571, 572, 573, 574, 575, 576, 580]:
		var s := ""
		for y in range(100, 120):
			s += "#" if v.get_voxel(315, y, z) != 0 else "."
		print("z ", z, " y100..119 ", s)
	quit()
