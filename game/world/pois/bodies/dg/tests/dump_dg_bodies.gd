extends SceneTree
## Writes grown bodies as raw volumes for a picture made elsewhere (no display needed): SPECS is a JSON list of specs (one more
## key each: "out", a file path; "slope", how the land falls). Header: 6 int32 (sx sy sz gy cx cz), 256 x 4 float (r g b glow),
## 3 float ground colour, voxels.
## Run: SPECS='[...]' godot --headless --path game --script res://world/pois/bodies/dg/tests/dump_dg_bodies.gd


## PoiBody._far_mesh, for its count.
static func _far(c: PoiCanvas) -> ArrayMesh:
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	var n := Vector3i((c.sx + 3) / 4, (c.sy + 3) / 4, (c.sz + 3) / 4)
	var v := VoxelVolume.new()
	v.create(n)
	c.pal.apply_to(v)
	for y in n.y:
		for k in n.z:
			for i in n.x:
				var id_v := 0
				for q in 8:
					var x := i * 4 + (q & 1) * 2
					var yy := y * 4 + ((q >> 1) & 1) * 2
					var z := k * 4 + ((q >> 2) & 1) * 2
					if x < c.sx and yy < c.sy and z < c.sz and data[yy * lay + z * c.sx + x] != 0:
						id_v = data[yy * lay + z * c.sx + x]
				if id_v != 0:
					v.set_voxel(i, y, k, id_v)
	return v.build_mesh_merged(Vector2i.ZERO, Vector2i(n.x, n.z), 0.5, Vector3.ZERO)


## A body as PoiBody.make grows it, without the country PoiBody brings along (it takes minutes and gigabytes to load): to look at,
## not to prove.
static func _grow(row: Dictionary, spec: Dictionary, slope: float) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var half := Vector2(row["half"][0], row["half"][1])
	var c := PoiCanvas.new(PoiStyle.make(spec["culture"], spec["biome"]), half, float(row["height"]), 1.0 + slope * (half.x * 2.0 + 1.0), int(spec["seed"]), spec["state"], spec["gore"])
	c.coursed = true
	c.traits = c.traits.duplicate()
	c.traits["snow_cap"] = 0.0
	var land := PackedInt32Array()
	land.resize(c.sx * c.sz)
	for k in c.sz:
		for i in c.sx:
			land[i + k * c.sx] = clampi(c.gy + int(roundf(minf((float(i - c.cx) * PoiCanvas.S - half.x) * slope, 0.0) * 8.0)), 2, c.sy - 4)
	c.stand = land.duplicate()
	if slope <= 0.0:
		land = PackedInt32Array()
	(load("res://world/pois/bodies/dg/%s.gd" % spec["kind"]) as GDScript).call(&"draw", c, spec)
	if land.is_empty():
		c.footing()
	for k in range(2, c.sz - 2) if not land.is_empty() else []:
		for i in range(2, c.sx - 2):
			var l := land[i + k * c.sx]
			var v := c.vol.get_voxel(i, l, k)
			if v != 0 and c.vol.get_voxel(i, l - 1, k) == 0:
				c.vol.fill_column(i, k, maxi(l - 6, 1), l - 1, v)
	c.clear_border()
	c.sweep_floaters(land)
	var off := Vector3(-c.cx, -c.gy, -c.cz)
	return {"canvas": c, "land": land, "floaters": c.removed_floaters, "ms": float(Time.get_ticks_usec() - t0) / 1000.0, "mesh": c.vol.build_mesh_merged(Vector2i.ZERO, Vector2i(c.sx, c.sz), PoiCanvas.S, off),
		"faces": c.vol.build_collision(Vector2i.ZERO, Vector2i(c.sx, c.sz), PoiCanvas.S, off), "hooks": c.hooks}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var rows: Dictionary = PoiStyle._json("surfacing/bodies/dg.json")["kinds"]
	for s: Dictionary in JSON.parse_string(OS.get_environment("SPECS")):
		var kind := String(s["kind"])
		var did := {}
		for d: String in s.get("did", []):
			did[d] = 0
		var spec := {"kind": kind, "seed": int(s["seed"]), "biome": s["biome"], "culture": s["culture"], "state": String(s.get("state", "abandoned")), "wear": float(s.get("wear", VoxelVolume.hash3(int(s["seed"]), 71, 5))),
			"marks": {"did": did, "laid": bool(s.get("laid", false))}, "gore": String(s.get("gore", "low")), "era": "", "cause": String(s.get("cause", "")), "facts": {"war": bool(s.get("war", false)), "famine": false, "prosperity": 1.0, "years": int(s.get("years", -1))}}
		var g := _grow(rows[kind], spec, float(s.get("slope", 0.0)))
		var c: PoiCanvas = g["canvas"]
		var tris := func(m: ArrayMesh) -> int: return range(m.get_surface_count()).reduce(func(a: int, q: int) -> int: return a + m.surface_get_array_index_len(q) / 3, 0)
		print("%s %d: %.0f ms, near %d far %d walls %d, %d swept, %s" % [kind, s["seed"], g["ms"], tris.call(g["mesh"]), tris.call(_far(c)), (g["faces"] as PackedVector3Array).size() / 3, g["floaters"],
			c.hooks.map(func(h: Dictionary) -> String: return "%s%s" % [h["kind"], (h["pos"] as Vector3).snapped(Vector3.ONE * 0.1)])])
		if not s.has("out"):
			continue
		var f := FileAccess.open(String(s["out"]), FileAccess.WRITE)
		for v: int in [c.sx, c.sy, c.sz, c.gy, c.cx, c.cz]:
			f.store_32(v)
		for q in 256:
			var col := c.pal.color_of(q) if q > 0 and q < c.pal._entries.size() else Color.BLACK
			f.store_float(col.r)
			f.store_float(col.g)
			f.store_float(col.b)
			f.store_float(1.0 if q in c.ids("lamp") or q in c.ids("ember") else 0.0)
		var gc := c.pal.color_of(c.ids("ground")[0])
		f.store_float(gc.r)
		f.store_float(gc.g)
		f.store_float(gc.b)
		var land: PackedInt32Array = g["land"]
		if land.is_empty():
			f.store_buffer(c.vol.get_data())
		else:
			var data := c.vol.get_data()
			for col2 in c.sx * c.sz:
				for y in range(c.gy, land[col2]) if land[col2] > c.gy else []:
					data[col2 + y * c.sx * c.sz] = c.ids("ground")[0]
			f.store_buffer(data)
		f.close()
	quit(0)
