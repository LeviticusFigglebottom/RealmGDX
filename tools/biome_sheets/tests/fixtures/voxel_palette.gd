class_name VoxelPalette
extends RefCounted
## Minimal fixture in the shape of reference/game/world/voxel_palette.gd.
const HANG_SWAY := 0.95
const SURFACE := {
	&"grass": Surface.GRASS, &"dirt": Surface.SOIL, &"stone": Surface.STONE, &"bush": Surface.LEAF,
	&"hmoss": Surface.HANG, &"ember": Surface.MATTE, &"sand": Surface.SOIL,
}


func _init(kit := &"overworld") -> void:
	_add(&"dirt", ["#6b4a2b", "#5c3f24", "#7a5533", "#4f3720"])
	_add(&"stone", ["#6c6860", "#5c5854", "#807870", "#75706a"])
	if kit == &"overworld":
		_add(&"grass", ["#5c7c2c", "#66882f", "#4f6e26", "#739436"])
		_add(&"bush", ["#2a4418", "#34521e", "#406226", "#4e722e"], 0.4)
		_add(&"sand", ["#c2a86c", "#b39a60", "#cfb57a"])
	if kit == &"dungeon" or kit == &"matter":
		_add(&"hmoss", ["#1f3418", "#28401e", "#182a13"], HANG_SWAY)
		_add(&"ember", ["#c2400e", "#ff7424", "#ffb040"], 0.0, true)
	if kit == &"matter":
		_add(&"sand", ["#a08a5a", "#b49c68", "#8c7850"])


func _add(name: StringName, hexes: Array, sway := 0.0, glow := false) -> void:
	_add_inner(name, hexes)
