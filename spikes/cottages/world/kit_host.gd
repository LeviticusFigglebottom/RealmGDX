class_name KitHost
extends RefCounted
## The slice of DungeonBuilder (game/world/dungeon_builder.gd @ a3468d8) that the furnishing kits
## (DungeonKit, BedroomKit) call: put / box / line_shade / solid, plus pal, volume and anchors.
## The spike copies only this, so it does not drag in the whole dungeon (plan, chapel, inn, prison, ...).
## The bodies are the reference ones, unchanged.

var volume: VoxelVolume
var pal: VoxelPalette
var anchors := {torches = [], braziers = [], fungus = [], lamps = [], candles = [], hearth = [], shaft = Vector3i(),
		sky = Vector3(), door = Vector3i(), trader = {}, innkeeper = {}, prisoner = {}, doors = [], steam = [], cold = [],
		stained = [], priest = {}, water = [], drips = [], patrons = [], skeletons = [], seeps = [], roosts = [], rats = [],
		webs = [], flies = [], bugs = []}


func box(lo: Vector3i, hi: Vector3i, group: StringName) -> void:
	var grain := group == &"dtimber" or group == &"dplank"
	var d := hi - lo
	var axis := 0 if d.x >= d.y and d.x >= d.z else (1 if d.y >= d.z else 2)
	var g: Array = pal.groups[group]
	var piece := VoxelVolume.hash3(lo.x, lo.y, lo.z)
	for y in range(lo.y, hi.y):
		for z in range(lo.z, hi.z):
			for x in range(lo.x, hi.x):
				if not grain:
					volume.set_voxel(x, y, z, pal.pick(group, x, y, z))
					continue
				var a := [x, y, z][axis] as int
				var c := (y + z) if axis == 0 else ((x + z) if axis == 1 else (x + y))
				var line := VoxelVolume.hash3(c, axis, int(piece * 977.0))
				var s := 1 + int(piece * 1.99) + (1 if line > 0.7 else (-1 if line < 0.2 else 0))
				if VoxelVolume.hash3(x, y, z) < 0.02 or (line < 0.08 and posmod(a, 5) < 3):
					s = 0
				volume.set_voxel(x, y, z, g[clampi(s, 0, g.size() - 1)])


func put(x: int, y: int, z: int, group: StringName, shade := -1) -> void:
	var g: Array = pal.groups[group]
	volume.set_voxel(x, y, z, g[clampi(shade, 0, g.size() - 1)] if shade >= 0 else pal.pick(group, x, y, z))


func line_shade(along: int, across: int, board: int, seg: int) -> int:
	var base := 1 + int(VoxelVolume.hash3(board, seg, 3) * 2.0)
	var line := VoxelVolume.hash3(across, board, 11)
	if VoxelVolume.hash3(along, across, board) < 0.015:
		return 0
	return clampi(base + (1 if line > 0.75 else 0), 0, 3)


func solid(x: int, y: int, z: int) -> bool:
	return volume.get_voxel(x, y, z) != 0
