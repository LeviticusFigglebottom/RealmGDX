extends SceneTree
## Writes res://cache/palette.txt ("id sway glow" per line) for the overworld palette, for cpp/mesh_bench.


func _initialize() -> void:
	var pal := VoxelPalette.new()
	var f := FileAccess.open("res://cache/palette.txt", FileAccess.WRITE)
	for id in range(1, pal._entries.size()):
		var e: Array = pal._entries[id]
		f.store_line("%d %f %d" % [id, float(e[1]), 1 if e[2] else 0])
	f.close()
	print("palette entries: ", pal._entries.size() - 1)
	quit()
