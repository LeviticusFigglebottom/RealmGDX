class_name HouseShell
extends RefCounted
## P1 perf, town scale: a grown building seen from outside. The builders make houses that can be walked into, and more
## than half of a house's faces are its rooms, which nobody across the street can see. `closed` gives the same volume
## with its rooms filled in, so the mesher makes no face of them: every outside face is the grown one, voxel for voxel,
## and a doorway or an open window goes in a metre and a quarter and is dark behind.
##
## How: in cells of two voxels, everything solid is thickened by CLOSE cells, which shuts doorways and windows; the air
## that still reaches the volume's edge is outside; then the outside creeps back in between the real solids by as much
## as the thickening took (so porches, eaves, passages and the reveals of doors are outside again). What it does not
## reach is a room. A worker's job, some 0.3 s a house, once.

const CLOSE := 5                    # cells of 1/8 m: shuts an opening up to 1.25 m wide
const FILL_ID := 255                # no builder's palette goes this far (M5StructureBuilder keeps 254)
const FILL := Color(0.012, 0.010, 0.009)


## The volume with its rooms filled, with `palette` put on it by `bind` (VoxelCraftJob.halved's way), or `vol` itself when
## it has no rooms. `stats` (optional) gets {cells, rooms, ms}.
static func closed(vol: VoxelVolume, bind: Callable, stats := {}) -> VoxelVolume:
	var t0 := Time.get_ticks_usec()
	var sz := vol.get_size()
	# One cell of air round everything, so the flood has an edge to start from.
	var cs := (sz + Vector3i.ONE) / 2 + Vector3i(2, 2, 2)
	var nx := cs.x
	var nxz := cs.x * cs.z
	var n := nxz * cs.y
	var data := vol.get_data()
	var occ := PackedByteArray()        # 0 air, 1 part solid, 2 wholly solid
	occ.resize(n)
	for y in range(0, sz.y):
		var cy := (y >> 1) + 1
		for z in range(0, sz.z):
			var o := sz.x * (z + sz.z * y)
			var c := nx * ((z >> 1) + 1 + cs.z * cy) + 1
			for x in range(0, sz.x):
				if data[o + x] != 0:
					occ[c + (x >> 1)] += 1
	var thick := PackedByteArray()
	thick.resize(n)
	for i in n:
		thick[i] = 1 if occ[i] != 0 else 0
	for axis: int in [1, nx, nxz]:
		thick = _spread(thick, axis, nx if axis == 1 else (cs.z if axis == nx else cs.y), n)
	# Outside: the air of the thickened volume that reaches the edge.
	var out := PackedByteArray()
	out.resize(n)
	var front := PackedInt32Array()
	for i in n:
		if thick[i] == 0:
			var x := i % nx
			var z := (i / nx) % cs.z
			var y := i / nxz
			if x == 0 or x == nx - 1 or z == 0 or z == cs.z - 1 or y == cs.y - 1:
				out[i] = 1
				front.append(i)
	var dirs := PackedInt32Array([1, -1, nx, -nx, nxz, -nxz])
	var all := front.duplicate()
	while not front.is_empty():
		var nxt := PackedInt32Array()
		for i in front:
			for d in dirs:
				var j := i + d
				if j >= 0 and j < n and out[j] == 0 and thick[j] == 0:
					out[j] = 1
					nxt.append(j)
		all.append_array(nxt)
		front = nxt
	# ... and back in between the solids themselves, as far as the thickening reached and a little.
	front = all
	for _k in CLOSE * 2 + 2:
		var nxt2 := PackedInt32Array()
		for i in front:
			for d in dirs:
				var j := i + d
				if j >= 0 and j < n and out[j] == 0 and occ[j] == 0:
					out[j] = 1
					nxt2.append(j)
		if nxt2.is_empty():
			break
		front = nxt2
	# Rooms: air the outside did not reach, and the air in part-solid cells that touch no outside cell.
	var made := VoxelVolume.new()
	made.create(sz)
	bind.call(made)
	made.set_palette_entry(FILL_ID, FILL, 0.0, false)
	var rooms := 0
	for y in range(1, cs.y - 1):
		for z in range(1, cs.z - 1):
			var run := -1
			var row := nx * (z + cs.z * y)
			for x in range(1, cs.x):
				var i := row + x
				var fill := false
				if x < cs.x - 1 and out[i] == 0:
					fill = occ[i] < 8
					if fill and occ[i] != 0:
						fill = out[i + 1] == 0 and out[i - 1] == 0 and out[i + nx] == 0 and out[i - nx] == 0 and out[i + nxz] == 0 and out[i - nxz] == 0
				if fill:
					if run < 0:
						run = x
					rooms += 1
				elif run >= 0:
					made.fill_box(Vector3i((run - 1) * 2, (y - 1) * 2, (z - 1) * 2), Vector3i((x - 1) * 2 - 1, (y - 1) * 2 + 1, (z - 1) * 2 + 1), FILL_ID)
					run = -1
	stats["cells"] = n
	stats["rooms"] = rooms
	stats["ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	if rooms == 0:
		return vol
	# The solids over the filling: what was grown stays as it was grown.
	var md := made.get_data()
	for i in data.size():
		if data[i] != 0:
			md[i] = data[i]
	made.set_data(md)
	stats["ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	return made


## `a` spread CLOSE cells both ways along one axis (step `st`, `len` cells a line).
static func _spread(a: PackedByteArray, st: int, length: int, n: int) -> PackedByteArray:
	var out := a.duplicate()
	var span := st * length
	for base in range(0, n, span):
		for o in range(base, base + st):
			var since := CLOSE + 1
			var i := o
			for _k in length:
				since = 0 if a[i] != 0 else since + 1
				if since <= CLOSE:
					out[i] = 1
				i += st
			since = CLOSE + 1
			for _k in length:
				i -= st
				since = 0 if a[i] != 0 else since + 1
				if since <= CLOSE:
					out[i] = 1
	return out
