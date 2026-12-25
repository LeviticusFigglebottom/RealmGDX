extends SceneTree
## What stands in each biome of a country as the game plants it: on the purest blocks of each, away from towns and the rare moods, the
## trees, shrubs, stones and ground plants by kind, the ground's materials and mean colour, the light, and the set pieces and sites in it.
## One JSON line a biome, "CENSUS {...}"; and which of the asked biomes the plan never laid.
## godot --headless --path game --script res://world/region/tools/biome_census.gd -- ids=taiga,alpine [overlay=4] [blocks=3]

const CELLS := 6                      # 8 m cells a side whose ground plants are counted, a block


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ids: PackedStringArray = []
	var overlay := 1.0
	var want := 3
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("ids="):
			ids = a.trim_prefix("ids=").split(",", false)
		elif a.begins_with("overlay="):
			overlay = float(a.trim_prefix("overlay="))
		elif a.begins_with("blocks="):
			want = int(a.trim_prefix("blocks="))
	var plan := RegionDesign.make_plan(1, [], 0, {"biomes.enabled": Array(ids), "biomes.overlay_rate": overlay})
	if plan.has("error"):
		print("CENSUS_ERROR plan: %s" % plan["error"])
		quit(1)
		return
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "region_plan": plan, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	var d := rg.design
	if rg.look == null:
		rg.look = RegionBiomeLook.new()
		rg.look.start(d, true)
	else:
		rg.look.wait()
	print("CENSUS_PLAN asked %s, laid %s, never laid %s" % [ids, d.biome_ids, Array(ids).filter(func(i: String) -> bool: return not d.biome_ids.has(i))])
	var nd := NatureDesign.new(d.seed_val)
	# Every block's purest biome.
	var by := {}                          # biome -> [[purity, rect]]
	var share := {}
	var all_blocks := 0
	for p: Vector2i in rg.open_pages:
		for bz in RegionGrid.BLOCKS:
			for bx in RegionGrid.BLOCKS:
				var r := RegionGrid.block_rect(p, Vector2i(bx, bz))
				var c := r.get_center()
				var sum := {}
				for q in 9:
					var w := d.biome_weights(r.position.x + 21.0 + float(q % 3) * 43.0, r.position.y + 21.0 + float(q / 3) * 43.0)
					for b in w.size():
						sum[b] = float(sum.get(b, 0.0)) + w[b] / 9.0
				var top := 0
				for b2: int in sum:
					if float(sum[b2]) > float(sum.get(top, 0.0)):
						top = b2
				var id := String(d.biome_ids[top])
				share[id] = int(share.get(id, 0)) + 1
				all_blocks += 1
				var md := nd.mood(c.x, c.y)
				var town := d.settlement_recs.any(func(rec: Dictionary) -> bool: return (rec["pos"] as Vector2).distance_to(c) < float(rec.get("radius", 40.0)) + 150.0)
				var wet := 0
				for q2 in 16:
					wet += 1 if d.water_at(r.position.x + 16.0 + float(q2 % 4) * 32.0, r.position.y + 16.0 + float(q2 / 4) * 32.0) > -900.0 else 0
				if maxf(md.x, md.y) > 0.1 or town or wet > 8:
					continue
				(by.get_or_add(id, []) as Array).append([float(sum[top]), r, float(wet) / 16.0])
	var cp := GroundCarpet.new()
	cp.setup(vw.overworld, rg, rg.seed_val, String(vw.biome_id), 1.0)
	var fields := {}
	for id: String in d.biome_ids:
		var list: Array = by.get(id, [])
		list.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		var took: Array = []
		for e: Array in list:
			if took.size() < want and took.all(func(t: Array) -> bool: return (t[1] as Rect2).get_center().distance_to((e[1] as Rect2).get_center()) > 250.0):
				took.append(e)
		var row := {"id": id, "share": snappedf(float(share.get(id, 0)) / maxi(all_blocks, 1), 0.001), "blocks": took.size(), "purity": 0.0, "wet": 0.0, "rise": 0.0,
			"tree": {}, "under": {}, "ground": {}, "mats": {}, "pieces": {}, "sites": {}}
		var tint := Color(0, 0, 0)
		var tint_n := 0
		for e2: Array in took:
			var r2: Rect2 = e2[1]
			row["purity"] += float(e2[0]) / took.size()
			row["wet"] += float(e2[2]) / took.size()
			var pid := RegionGrid.page_at(r2.get_center().x, r2.get_center().y)
			if not fields.has(pid):
				var nf := RegionPageField.new()
				nf.setup_page(d, pid, rg.seed_val, rg.use_native)
				nf.serial = false
				nf.build_page()
				fields[pid] = nf
			var f: RegionPageField = fields[pid]
			var gen := VoxelOverworld.new()
			gen.setup_page(d, f, vw.overworld, rg.seed_val + pid.x * 7919 + pid.y * 104729)
			gen.keep_clear = rg.places.keep_clear(r2)
			var buckets := {}
			gen.scatter_flora(buckets, r2)
			gen.free()
			for key: String in buckets:
				var v := key.get_slice("|", 2)
				_add(row["tree"] if vw.overworld.bank.is_tree(v) else row["under"], v, (buckets[key] as Array).size())
			var lo := INF
			var hi := -INF
			for j in 32:
				for i in 32:
					var x := r2.position.x + 2.0 + i * 4.0
					var z := r2.position.y + 2.0 + j * 4.0
					var y := f.height_at(x, z)
					lo = minf(lo, y)
					hi = maxf(hi, y)
					var mat := f.mat_at(x, z)
					_add(row["mats"], String(VoxelTerrainField.Mat.keys()[mat]), 1)
					if f.road_edge_at(x, z) > 3.0:
						tint += rg.look.ground_colour(x, y, z, mat)
						tint_n += 1
			row["rise"] += (hi - lo) / took.size()
			var c0 := Vector2i((r2.get_center() / GroundCarpet.CELL).floor()) - Vector2i.ONE * (CELLS / 2)
			for ring: String in ["near", "mid"]:
				for q3 in CELLS * CELLS:
					var out := cp.cell_plants(ring, c0 + Vector2i(q3 % CELLS, q3 / CELLS), f, false, 1.0)
					for kind: String in out:
						_add(row["ground"], kind, (out[kind] as PackedFloat32Array).size() / GroundCarpet.STRIDE)
		if tint_n > 0:
			tint /= float(tint_n)
			tint.a = 1.0
			row["colour"] = "#" + tint.linear_to_srgb().to_html(false)
			var mid: Vector2 = (took[0][1] as Rect2).get_center()
			var at := rg.look.atmosphere_at(Vector3(mid.x, 0.0, mid.y))
			row["light"] = [at["sky_tint"], at["light_tint"], at["fog_color"], snappedf(float(at["fog_density"]), 0.00001)]
			row["at"] = [mid.x, mid.y]
		for it: Dictionary in rg.places.items_in(Rect2(-d.half, -d.half, d.half * 2.0, d.half * 2.0)):
			if d.biome_at((it["pos"] as Vector2).x, (it["pos"] as Vector2).y) == id:
				_add(row["pieces"], str(it["kind"]), 1)
		for st: Dictionary in d.sites:
			var sp: Vector2 = st["pos"]
			if d.biome_at(sp.x, sp.y) == id:
				_add(row["sites"], str(st.get("poi", st.get("type", st.get("kind", "?")))), 1)
		print("CENSUS %s" % JSON.stringify(row))
	cp.free()
	vw.free()
	quit()


static func _add(to: Dictionary, k: String, n: int) -> void:
	to[k] = int(to.get(k, 0)) + n
