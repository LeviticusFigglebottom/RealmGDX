class_name MouthGround
extends MeshInstance3D
## The hill a dungeon's mouth is cut into, as the land's own ground (OwnGround) and no heap of voxels: SiteDungeonEntrance hands it out as
## heights, RegionSites.build lays it where the piece stands, and it is the land's from the moment this node is in the tree till it goes.
## The way in runs under it: whoever is down there is under the hill and not buried in it (OwnGround.under_at).

const S := 1.0 / 16.0
const NONE := -32768
const ROOM := 12                         # cells round the piece for its bank

var id := ""
var own: OwnGround


## SiteDungeonEntrance's `hill` as text, which the prefabs' cache keeps: three numbers a cell, height, passage floor, and 1 cut from
## above, 2 trodden ground, 0 or 3 turf.
static func pack(hill: Dictionary) -> Dictionary:
	var lv: PackedFloat32Array = hill.level
	var hl: PackedFloat32Array = hill.hollow
	var op: PackedByteArray = hill.open
	var b := PackedByteArray()
	b.resize(lv.size() * 5)
	for k in lv.size():
		b.encode_s16(k * 5, NONE if is_nan(lv[k]) else roundi(lv[k] * 16.0))
		b.encode_s16(k * 5 + 2, NONE if is_nan(hl[k]) else roundi(hl[k]))
		b.encode_u8(k * 5 + 4, op[k])
	return {"nx": int(hill.nx), "nz": int(hill.nz), "x0": int(hill.x0), "z0": int(hill.z0), "cells": Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_DEFLATE)), "size": b.size()}


## The skin of a piece that stands at `xf`; `land` (x, z) -> the land's height in the world. Null where nothing of it lies over the land.
## Any thread.
static func shape(hill: Dictionary, xf: Transform3D, seed: int, land: Callable, land_mat: int) -> OwnGround:
	var b := Marshalls.base64_to_raw(String(hill["cells"])).decompress(int(hill["size"]), FileAccess.COMPRESSION_DEFLATE)
	var inx := int(hill["nx"])
	var inz := int(hill["nz"])
	var nx := inx + 2 * ROOM
	var nz := inz + 2 * ROOM
	var level := PackedFloat32Array()
	var hollow := PackedFloat32Array()
	var mats := PackedByteArray()
	var shut := PackedByteArray()
	level.resize(nx * nz)
	hollow.resize(nx * nz)
	mats.resize(nx * nz)
	shut.resize(nx * nz)
	hollow.fill(OwnGround.GONE)
	mats.fill(OwnGround.NONE)
	for j in inz:
		for i in inx:
			var from := (j * inx + i) * 5
			var k := (j + ROOM) * nx + i + ROOM
			var lv := b.decode_s16(from)
			var hl := b.decode_s16(from + 2)
			var how := b.decode_u8(from + 4)
			shut[k] = int(how == 1)
			if lv != NONE and how != 1:
				level[k] = (float(lv) / 16.0 + SiteMouths.LIFT) * S
				mats[k] = VoxelTerrainField.Mat.DIRT if how == 2 else 254
			if hl != NONE:
				hollow[k] = (float(hl) + SiteMouths.LIFT) * S
	var x0 := float(int(hill["x0"])) * S - ROOM * OwnGround.CELL
	var z0 := float(int(hill["z0"])) * S - ROOM * OwnGround.CELL
	var g := OwnGround.shaped({"nx": nx, "nz": nz, "x0": x0, "z0": z0, "level": level, "m": mats, "shut": shut, "hollow": hollow, "seed": seed, "land_mat": land_mat,
		"land": func(x: float, z: float) -> float:
			var w := xf * Vector3(x, 0.0, z)
			return float(land.call(w.x, w.z)) - xf.origin.y})
	if g != null:
		g.mid = Vector2(xf.origin.x, xf.origin.z)
		g.yaw = xf.basis.get_euler().y
		g.floor_y = xf.origin.y
	return g


## The hill from afar: the tops of its cells in one colour, as RegionSites._rasterise takes them.
static func tops(hill: Dictionary, col: Color) -> Array:
	var b := Marshalls.base64_to_raw(String(hill["cells"])).decompress(int(hill["size"]), FileAccess.COMPRESSION_DEFLATE)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var nx := int(hill["nx"])
	for k in b.size() / 5:
		var lv := b.decode_s16(k * 5)
		if lv <= 16 or b.decode_u8(k * 5 + 4) == 1:
			continue
		var p := Vector3(float(int(hill["x0"])) * S + float(k % nx) * OwnGround.CELL, float(lv) / 16.0 * S, float(int(hill["z0"])) * S + float(k / nx) * OwnGround.CELL)
		v.append_array(PackedVector3Array([p, p + Vector3(OwnGround.CELL, 0, 0), p + Vector3(OwnGround.CELL, 0, OwnGround.CELL), p + Vector3(0, 0, OwnGround.CELL)]))
		for q in 4:
			n.append(Vector3.UP)
			c.append(col)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_COLOR] = c
	return out


func _enter_tree() -> void:
	if own == null:
		return
	OwnGround.lay(id, own)
	_lift_all.call_deferred()


func _exit_tree() -> void:
	OwnGround.lift(id)


## Who stood on the bare land where the hill now lies (a journey just loaded, a beast) stands on it.
func _lift_all() -> void:
	if not is_inside_tree():
		return
	for a: Node in get_tree().get_nodes_in_group(&"rig_actors") + get_tree().get_nodes_in_group(&"player"):
		var n := a as Node3D
		if not is_instance_valid(n) or n.get_world_3d() != get_world_3d():
			continue
		var at := n.global_position
		var y := own.world_y(at.x, at.z)
		if y > OwnGround.GONE and at.y < y - 0.02 and at.y > y - 6.0 and not own.world_under(at):
			n.global_position.y = y + 0.03
