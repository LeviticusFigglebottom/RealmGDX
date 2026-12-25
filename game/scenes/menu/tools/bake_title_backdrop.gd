extends SceneTree
## Bakes the title screen's hamlet crop (res://scenes/menu/backdrop/title_backdrop.res).
##   godot --headless --path game --script res://scenes/menu/tools/bake_title_backdrop.gd
## Stamps the same settlement the hamlet scene opens on (old_empire, seed 1, settlement 4, 40 years), cuts the
## village green and the houses behind it out of the volume, and saves the voxel ids zstd-compressed.

const BakeT := preload("res://scenes/menu/backdrop/title_backdrop_bake.gd")
const OUT := "res://scenes/menu/backdrop/title_backdrop.res"
const SIDE := 400      # voxels kept either side of the view axis
const BEHIND := 96     # voxels kept behind the road anchor
const AHEAD := 330     # voxels kept past the green centre


func _initialize() -> void:
	var cfg := {preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = -1, auto_hamlet = true}
	var site := SiteSource.from_chronicle(cfg)
	if site.is_empty():
		push_error("bake_title_backdrop: no site")
		quit(1)
		return
	var hamlet: Dictionary = HamletStamper.new().stamp(site)
	if hamlet.is_empty() or bool(hamlet.get("refused", false)):
		push_error("bake_title_backdrop: stamp refused")
		quit(1)
		return
	var vol: VoxelVolume = hamlet.volume
	var nx := int(hamlet.nx)
	var ny := int(hamlet.ny)
	var nz := int(hamlet.nz)
	var ground: PackedInt32Array = hamlet.ground
	var sp: Vector3i = hamlet.anchors.spawn_road
	var gc: Vector3i = hamlet.anchors.green_centre
	var dx := gc.x - sp.x
	var dz := gc.z - sp.z
	var x0: int
	var x1: int
	var z0: int
	var z1: int
	if absi(dz) >= absi(dx):
		var s := 1 if dz >= 0 else -1
		z0 = mini(sp.z - s * BEHIND, gc.z + s * AHEAD)
		z1 = maxi(sp.z - s * BEHIND, gc.z + s * AHEAD)
		x0 = gc.x - SIDE
		x1 = gc.x + SIDE
	else:
		var s := 1 if dx >= 0 else -1
		x0 = mini(sp.x - s * BEHIND, gc.x + s * AHEAD)
		x1 = maxi(sp.x - s * BEHIND, gc.x + s * AHEAD)
		z0 = gc.z - SIDE
		z1 = gc.z + SIDE
	x0 = clampi(x0, 0, nx)
	x1 = clampi(x1, 0, nx)
	z0 = clampi(z0, 0, nz)
	z1 = clampi(z1, 0, nz)
	var lo_g := 1 << 30
	var hi := 0
	for z in range(z0, z1, 2):
		for x in range(x0, x1, 2):
			lo_g = mini(lo_g, ground[z * nx + x])
			hi = maxi(hi, int(vol.get_column_top(x, z)))
	var y0 := clampi(lo_g - 6, 0, ny)
	var y1 := clampi(hi + 3, 0, ny)
	var w := x1 - x0
	var h := y1 - y0
	var d := z1 - z0
	print("bake: crop x %d..%d y %d..%d z %d..%d (%dx%dx%d)" % [x0, x1, y0, y1, z0, z1, w, h, d])
	var data := vol.get_data()
	var raw := PackedByteArray()
	raw.resize(w * h * d)
	var wi := 0
	for y in range(y0, y1):
		for z in range(z0, z1):
			var start := x0 + nx * (z + y * nz)
			var row := data.slice(start, start + w)
			for i in w:
				raw[wi + i] = row[i]
			wi += w
	data = PackedByteArray()
	var bake := BakeT.new()
	bake.size = Vector3i(w, h, d)
	bake.origin = Vector3i(x0, y0, z0)
	bake.raw_size = raw.size()
	bake.voxels_zstd = raw.compress(FileAccess.COMPRESSION_ZSTD)
	var g := PackedInt32Array()
	g.resize(w * d)
	for z in d:
		for x in w:
			g[z * w + x] = ground[(z + z0) * nx + (x + x0)] - y0
	bake.ground = g
	bake.green_centre = gc - bake.origin
	bake.spawn_road = sp - bake.origin
	var lamps := PackedVector3Array()
	for lp: Variant in hamlet.anchors.get("lamps", []):
		if lp is Vector3i:
			var l: Vector3i = lp
			if l.x >= x0 and l.x < x1 and l.z >= z0 and l.z < z1:
				lamps.append(Vector3(l - bake.origin))
	bake.lamps = lamps
	var rects: Array[Rect2i] = []
	var kinds := PackedStringArray()
	for rec: Dictionary in hamlet.get("placed", []):
		var fp: Rect2i = (rec.get("info", {}) as Dictionary).get("footprint", Rect2i())
		if fp.size == Vector2i.ZERO:
			continue
		var local := Rect2i(fp.position - Vector2i(x0, z0), fp.size)
		if Rect2i(0, 0, w, d).intersects(local):
			rects.append(local)
			kinds.append(String(rec.get("type", "")))
	bake.building_rects = rects
	bake.building_kinds = kinds
	bake.palette_entries = (hamlet.palette.get("_entries") as Array).size()
	bake.source = "%s | settlement %s | crop origin %s" % [String(site.get("source", "")), String(site.get("name", "")), str(bake.origin)]
	var err := ResourceSaver.save(bake, OUT, ResourceSaver.FLAG_COMPRESS)
	print("bake: saved %s err=%d raw=%d zstd=%d lamps=%d buildings=%d palette=%d" % [OUT, err, raw.size(), bake.voxels_zstd.size(), lamps.size(), rects.size(), bake.palette_entries])
	quit(0 if err == OK else 1)
