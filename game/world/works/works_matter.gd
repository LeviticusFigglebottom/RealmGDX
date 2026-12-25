class_name WorksMatter
extends RefCounted
## Lane DG alive: a house a player raised, as the matter simulation holds it (docs/cloud/dg/BUILD.md "Fire"). Pure: runs
## on a worker, from records and heights alone. The house is the same voxels WorksCraft draws, on a strip of ground, so it
## burns by the same rules as a cottage of the town (wood by its fuel, stone and plaster by their lack of it).

const S := WorksCraft.S
const SAMPLES := 96                    # burnable cells remembered of a piece: what is left of them says whether it stands
const GROUND_ROWS := 6                 # rows of earth under the turf


## `row`: {recs: Array[Dictionary], culture, biome, heights: PackedFloat32Array (metres, HEIGHT_M apart, row by row),
## hx, hz (how many), h0: Vector2 (the first one's place)}. {vol, pal, xf (local -> world), offset (voxels), ground (the
## first open row), footprint {from, to}, boxes: {id: [from, to]}, door: Vector3 (world; where one goes in), size}
static func build(row: Dictionary) -> Dictionary:
	var recs: Array[Dictionary] = []
	recs.assign(row["recs"])
	var made := WorksCraft.draw(recs, String(row["culture"]), String(row["biome"]), true)
	if not made.has("vol"):
		return {}
	var vol: VoxelVolume = made["vol"]
	var at: Vector3 = made["at"]
	var off: Vector3 = made["off"]
	var pal := VoxelPalette.new(&"cottage")
	var size := vol.get_size()
	var corner := at + off                              # the world place of voxel (0, 0, 0)
	_ground(vol, pal, size, corner, row)
	var boxes := {}
	var lo := size
	var hi := Vector3i.ZERO
	for r: Dictionary in recs:
		var b := box_of(r)
		var a := Vector3i(((b.position - corner) / S).floor()).clamp(Vector3i.ZERO, size - Vector3i.ONE)
		var e := Vector3i(((b.end - corner) / S).ceil()).clamp(Vector3i.ZERO, size - Vector3i.ONE)
		boxes[int(r["id"])] = [a, e]
		lo = lo.min(a)
		hi = hi.max(e)
	return {"vol": vol, "pal": pal, "size": size, "xf": Transform3D(Basis.IDENTITY, at), "offset": off / S,
		"ground": roundi(-off.y / S), "footprint": {"from": lo, "to": hi}, "boxes": boxes}


## The room a piece takes up, roofs too (world metres).
static func box_of(r: Dictionary) -> AABB:
	var rc := WorksRules.rect_m(r)
	var y := float(int(r["y"])) * 0.25
	match String(r["kind"]):
		"roof":
			return AABB(Vector3(rc.position.x, y + float(WorksCraft.WALL_TOP) * S, rc.position.y), Vector3(rc.size.x, 4.6, rc.size.y))
		"wall", "door":
			return AABB(Vector3(rc.position.x, y, rc.position.y), Vector3(rc.size.x, float(WorksCraft.WALL_TOP) * S, rc.size.y))
		"hearth":
			return AABB(Vector3(rc.position.x, y, rc.position.y), Vector3(rc.size.x, 2.0, rc.size.y))
	return AABB(Vector3(rc.position.x, y, rc.position.y), Vector3(rc.size.x, 1.1, rc.size.y))


## Earth with turf on it wherever the house has left a cell of the ground open.
static func _ground(vol: VoxelVolume, pal: VoxelPalette, size: Vector3i, corner: Vector3, row: Dictionary) -> void:
	var dirt: Array = pal.groups.get(&"dirt", pal.groups.get(&"soil", [1]))
	var grass: Array = pal.groups.get(&"grass", dirt)
	var heights: PackedFloat32Array = row["heights"]
	var hx: int = row["hx"]
	var hz: int = row["hz"]
	var h0: Vector2 = row["h0"]
	for z in size.z:
		for x in size.x:
			var px := corner.x + (float(x) + 0.5) * S
			var pz := corner.z + (float(z) + 0.5) * S
			var i := clampi(floori((px - h0.x) / HEIGHT_M), 0, hx - 1)
			var j := clampi(floori((pz - h0.y) / HEIGHT_M), 0, hz - 1)
			var top := clampi(roundi((heights[j * hx + i] - corner.y) / S), 1, size.y - 2)
			for y in range(maxi(0, top - GROUND_ROWS), top):
				if vol.get_voxel(x, y, z) == 0:
					vol.set_voxel(x, y, z, int(grass[0]) if y == top - 1 else int(dirt[0]))


const HEIGHT_M := 0.5


## Cells of each piece that burn: {id: PackedInt32Array [x, y, z, material, ...]}, at most SAMPLES each, evenly taken. A
## piece with too few of them (a hearth, a field wall) is not in it: fire does not take it.
static func fuel_samples(region: MatterRegion, boxes: Dictionary, stone: Dictionary) -> Dictionary:
	var out := {}
	for id: int in boxes:
		if stone.has(id):
			continue
		var a: Vector3i = boxes[id][0]
		var b: Vector3i = boxes[id][1]
		var all := PackedInt32Array()
		for y in range(a.y, b.y + 1, 3):
			for z in range(a.z, b.z + 1, 2):
				for x in range(a.x, b.x + 1, 2):
					var m: int = region.sim.get_cell(Vector3i(x, y, z))
					if m > 0 and region.fuel_of[m] > 0.0 and region.phase_of[m] == 0:
						all.append_array(PackedInt32Array([x, y, z, m]))
		var n := all.size() / 4
		if n < 12:
			continue
		var step := maxi(1, n / SAMPLES)
		var some := PackedInt32Array()
		for i in range(0, n, step):
			some.append_array(all.slice(i * 4, i * 4 + 4))
		out[id] = some
	return out


## How much of a piece's burnable stuff is still what it was, 0..1.
static func left_of(region: MatterRegion, some: PackedInt32Array) -> float:
	var kept := 0
	var n := some.size() / 4
	for i in n:
		if region.sim.get_cell(Vector3i(some[i * 4], some[i * 4 + 1], some[i * 4 + 2])) == some[i * 4 + 3]:
			kept += 1
	return float(kept) / float(maxi(1, n))
