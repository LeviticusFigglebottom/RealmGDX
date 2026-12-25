extends RefCounted
## The voxel valley as an rvxd/1 dump for tools/overhaul_checks/ground_confetti.py, shared by
## tests/world/valley_confetti_probe.gd and tests/overhaul_checks/terrain_dump_probe.gd (target "valley").
## The real terrain heights (0.25 m cells, written per 1/16 m column) and every undergrowth and ground-cover voxel
## of a window at 1/16 m, exactly where VoxelOverworld instances them. The whole basin does not fit one volume
## (8192 x 8192 columns), so a dump is a 64 m window. Trees, buildings and vignette props are large connected
## pieces the check never counts and are not stamped. The header also carries the whole-basin figures: lone-cell
## bumps of the terrain field and the "no bare 50 m cell" census (VoxelOverworld.bare_cells).

const S16 := 16.0
const WINDOWS := {"highroad": Vector2(96.0, -40.0), "square": Vector2(-32.0, -40.0), "deepwood": Vector2(76.0, 104.0), "falls": Vector2(-108.0, -196.0)}


## Builds the valley once (no scene, no session). Returns {landscape, overworld}; free the overworld when done.
static func build_world(root: Node) -> Dictionary:
	var L: GDScript = load("res://scenes/valley/valley_landscape_builder.gd")
	var O: GDScript = load("res://world/grammar/voxel_overworld.gd")
	var ls: ValleyLandscapeBuilder = L.new()
	ls.prepare(1, &"temperate_meadow", true)
	var ow: Node3D = O.new()
	root.add_child(ow)
	ow.call("build", ls, ls.voxel_field, {"seed": 1})
	return {"landscape": ls, "overworld": ow}


## One window as {body: PackedByteArray (uncompressed), stamped, bumps, bare: Dictionary}.
static func dump(world: Dictionary, x0: float, z0: float, size_m: float, target: String) -> Dictionary:
	var ls: ValleyLandscapeBuilder = world["landscape"]
	var ow: Node3D = world["overworld"]
	var field: RefCounted = ls.voxel_field
	var n := int(size_m * S16)
	# Terrain: top solid voxel per 1/16 m column.
	var ground := PackedInt32Array()
	ground.resize(n * n)
	var lo := 1 << 30
	var hi := -(1 << 30)
	var cells := int(size_m * 4.0)
	var ci0 := int(round((x0 + 256.0) * 4.0))
	var cj0 := int(round((z0 + 256.0) * 4.0))
	var ch := PackedInt32Array()
	ch.resize(cells * cells)
	for j in cells:
		for i in cells:
			var h: int = field.call("cell_h", ci0 + i, cj0 + j)
			ch[j * cells + i] = h
			lo = mini(lo, h)
			hi = maxi(hi, h)
	var base := lo * 4 - 8                      # volume y of world height (base / 16) m
	var ny := (hi - lo) * 4 + 8 + 56
	for j in n:
		for i in n:
			ground[j * n + i] = ch[(j >> 2) * cells + (i >> 2)] * 4 - 1 - base
	var vol := PackedByteArray()
	vol.resize(n * n * ny)
	var bank: RefCounted = ow.get("bank")
	var voxels: Dictionary = bank.get("voxels")
	var stamped := 0
	for rec: Array in ow.get("ground_layer"):
		var xf: Transform3D = rec[1]
		var o := xf.origin
		# Whole instances only: one cut by the window edge would leave a false speck.
		if o.x < x0 + 1.6 or o.z < z0 + 1.6 or o.x > x0 + size_m - 1.6 or o.z > z0 + size_m - 1.6:
			continue
		if not voxels.has(rec[0]):
			continue
		var list: PackedInt32Array = voxels[rec[0]]
		var bx := xf.basis.x
		var bz := xf.basis.z
		var ax := Vector2i(roundi(bx.x), roundi(bx.z))      # where local +X goes (x, z)
		var az := Vector2i(roundi(bz.x), roundi(bz.z))
		var ox := int(floor((o.x - x0) * S16))
		var oz := int(floor((o.z - z0) * S16))
		var oy := int(round(o.y * S16)) - base
		stamped += 1
		for k in range(0, list.size(), 4):
			var vx := ox + list[k] * ax.x + list[k + 2] * az.x
			var vz := oz + list[k] * ax.y + list[k + 2] * az.y
			var vy := oy + list[k + 1]
			if vx < 0 or vz < 0 or vx >= n or vz >= n or vy < 0 or vy >= ny:
				continue
			vol[vx + n * (vz + n * vy)] = list[k + 3]
	var groups := {}
	var pal: VoxelPalette = bank.get("pal")
	for g: StringName in pal.groups:
		groups[String(g)] = Array(pal.groups[g])
	var bare: Dictionary = ow.call("bare_cells")
	var header := {format = "rvxd/1", target = target, nx = n, ny = ny, nz = n, voxel_m = 1.0 / 16.0, terrain_kind = "voxel",
		groups = groups, window = [x0, z0, size_m], note = "64 m window of the voxel valley; terrain + undergrowth + ground cover",
		field_bumps_whole_basin = int(field.call("count_bumps")), cells_50m = int(bare["cells"]), bare_cells_50m = int(bare["bare"]),
		least_things_in_a_50m_cell = int(bare["least"])}
	var body := (JSON.stringify(header) + "\n").to_utf8_buffer()
	body.append_array(ground.to_byte_array())
	body.append_array(vol)
	return {"body": body, "stamped": stamped, "bumps": int(field.call("count_bumps")), "bare": bare, "dims": Vector3i(n, ny, n)}
