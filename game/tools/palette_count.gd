extends SceneTree
## Prints how many palette entries each kit uses (a volume holds at most 255).

func _initialize() -> void:
	for kit: StringName in [&"overworld", &"town", &"dungeon", &"critters", &"people"]:
		var p := VoxelPalette.new(kit)
		print("palette ", kit, ": ", p._entries.size() - 1)
	quit()
