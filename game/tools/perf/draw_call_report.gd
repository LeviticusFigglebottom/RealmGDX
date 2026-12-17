extends SceneTree
## Calculated draw calls of Belorgard and the streamed page for a fixed list of views and a coarse search for the
## worst view (docs/slice/b1/DRAW_CALLS.md). No GPU: the valley is built headless with its visuals and every view
## is counted by tools/perf/draw_call_count.gd over the instances collected once.
##   godot --headless --path game --script res://tools/perf/draw_call_report.gd [-- region=0|1|both]
## DRAW_CALL_JSON=<path> also writes everything as JSON. Takes about two to four minutes.
##
## Cameras: the PC's views (PAGING.md section 2) are the third-person camera as player_controller.gd places it
## (pivot 1.4 m over the feet, 4 m boom at pitch -0.24, lens 0.10 above the boom, vertical FOV 52); every other view
## is an eye (1.7 m, mounted 2.6 m) looking level with the first-person default FOV 62. 16:9, near 0.05, far 400.

const DC := preload("res://tools/perf/draw_call_count.gd")

const PC := {               # PAGING.md section 2, measured on the PC: x -> [east with, east without, west with, west without]
	0: [350, 300, 231, 231], 80: [283, 230, 359, 361], 160: [256, 175, 354, 354], 240: [239, 142, 328, 328], 320: [244, 130, 324, 296]}
const BUDGET := 350
const TP_FOV := 52.0
const EYE_FOV := 62.0
const ASPECT := 16.0 / 9.0
const NEAR := 0.05
const FAR := 400.0
const LOAD_M := 416.0       # RegionPager.load_m
const OVERHEAD_FIXED := 114 # calibration: PC minus model where the world is nearly empty (x 240-320 looking east, page hidden)
const OVERHEAD_TOWN := 246  # calibration: the largest PC minus model, the town in view (x 80 looking west)
const OVERHEAD_TOWN_MEDIAN := 185  # calibration: the median of the five views looking west (147, 178, 185, 210, 246)
const SHADOW_MAX_M := 150.0 # polish/graphics_quality.gd, High: 4 splits to 150 m


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var which := "both"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("region="):
			which = a.get_slice("=", 1)
	var r := Runner.new(self)
	var t0 := Time.get_ticks_msec()
	var out: Dictionary = await r.run(which)
	out["seconds"] = (Time.get_ticks_msec() - t0) / 1000.0
	print("draw_call_report: done in %.1f s" % out["seconds"])
	var jp := OS.get_environment("DRAW_CALL_JSON")
	if jp != "":
		var f := FileAccess.open(jp, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(out, " ", false))
			f.close()
			print("draw_call_report: JSON written to ", jp)
	quit()


class Runner extends RefCounted:
	var tree: SceneTree
	var vw: ValleyWorld = null
	var dc: RefCounted = null
	var log_lines: Array[String] = []

	func _init(p_tree: SceneTree) -> void:
		tree = p_tree

	func say(s: String) -> void:
		print(s)
		log_lines.append(s)

	# -------------------------------------------------------------- building

	func build(region: bool) -> void:
		if vw != null:
			vw.queue_free()
			await tree.process_frame
			await tree.process_frame
		var t0 := Time.get_ticks_msec()
		vw = ValleyWorld.new()
		tree.root.add_child(vw)
		vw.build_valley(null, 0, {"region": region, "build_visuals": true, "build_dungeon": false, "build_nav": false})
		say("valley built (region %s) in %d ms" % ["on" if region else "off", Time.get_ticks_msec() - t0])
		dc = DC.new()

	func collect() -> void:
		var t0 := Time.get_ticks_msec()
		dc.call(&"collect", vw)
		_centres.clear()
		# AtmosphereRig's sun at 12:00 (elevation 8 + 48 * sin(6.5 / 13.5 * PI), yaw -48 + 100 * 6 / 13), High preset.
		dc.call(&"set_sun", Basis.from_euler(Vector3(deg_to_rad(-55.9), deg_to_rad(-1.85), 0.0)), SHADOW_MAX_M, 4)
		say("  collected %d instances (%d MultiMesh boxes from the overworld's records, %d without a box) in %d ms" % [
			dc.call(&"size"), int(dc.get(&"hinted")), (dc.get(&"unknown_aabb") as Array).size(), Time.get_ticks_msec() - t0])

	## Points the pager at `at` and waits until every block within its load distance is live and nothing is
	## being committed or freed (as the pager would be after standing there a while).
	func settle(at: Vector3, timeout_s := 90.0) -> bool:
		var rg := vw.region
		rg.focus_fn = func() -> Array[Vector3]: return [at] as Array[Vector3]
		var end := Time.get_ticks_msec() + int(timeout_s * 1000.0)
		while Time.get_ticks_msec() < end:
			await tree.process_frame
			var done := true
			for b: RegionPager.Block in rg._all_blocks:
				var d := RegionGrid.rect_distance(b.rect, at.x, at.z)
				if d < rg.load_m and b.state != RegionPager.LIVE:
					done = false
				elif d > rg.unload_m and b.state != RegionPager.IDLE:
					done = false
				elif b.state == RegionPager.WORKING or b.state == RegionPager.COMMITTING or b.state == RegionPager.FREEING:
					done = false
			if done and rg._commit.is_empty():
				await tree.process_frame
				return true
		return false

	# -------------------------------------------------------------- cameras

	func ground(x: float, z: float) -> float:
		return vw.ground_y_at(x, z)

	## The third-person camera of player_controller.gd for a player standing at (x, z) facing `d`.
	func tp_camera(x: float, z: float, d: Vector2) -> Dictionary:
		var yaw := atan2(-d.x, -d.y)
		var cb := Basis.from_euler(Vector3(-0.24, yaw, 0.0))
		var pivot := Vector3(x, ground(x, z) + 1.4, z)
		return DC.camera(pivot + cb.z * 4.0, cb * Basis(Vector3.RIGHT, 0.10), TP_FOV, ASPECT, NEAR, FAR)

	func eye_camera(x: float, z: float, d: Vector2, eye_h := 1.7) -> Dictionary:
		return DC.camera_heading(Vector3(x, ground(x, z) + eye_h, z), atan2(-d.x, -d.y), 0.0, EYE_FOV, ASPECT, NEAR, FAR)

	## z of the highroad at x, as region_ride.gd finds it (Belorgard's spline, then the page's).
	func road_z(x: float) -> float:
		var best := Vector2(INF, 0.0)
		var sets: Array = [[vw.landscape.road_splines, "east_caravan_highroad"]]
		if vw.region != null:
			sets.append([vw.region.design.road_splines, "vale_highroad"])
		for s: Array in sets:
			for p: Vector2 in ((s[0] as Dictionary).get(s[1], PackedVector2Array()) as PackedVector2Array):
				if absf(p.x - x) < best.x:
					best = Vector2(absf(p.x - x), p.y)
		return best.y

	# -------------------------------------------------------------- views

	static func compass() -> Array:
		var out: Array = []
		var nm := ["N (-z)", "NE", "E (+x)", "SE", "S (+z)", "SW", "W (-x)", "NW"]
		for k in 8:
			var a := float(k) * PI / 4.0
			out.append([nm[k], Vector2(sin(a), -cos(a))])
		return out

	func fixed_views() -> Array:
		var v: Array = []
		for k: Array in compass():
			v.append({"name": "crossroads looking %s" % k[0], "cam": eye_camera(0.0, 0.0, k[1]), "group": "crossroads"})
		for b: Array in [["east border (x 248) looking at the town", Vector2(248, 0), Vector2(-1, 0)],
				["west border (x -248) looking at the town", Vector2(-248, 0), Vector2(1, 0)],
				["north border (z -248) looking at the town", Vector2(0, -248), Vector2(0, 1)],
				["south border (z 248) looking at the town", Vector2(0, 248), Vector2(0, -1)]]:
			v.append({"name": b[0], "cam": eye_camera(b[1].x, b[1].y, b[2]), "group": "borders"})
		return v

	## Counts a view; with the region on also without the page (hidden as region_ride.gd hides it).
	func view_row(name: String, cam: Dictionary, region: bool, opts := {}) -> Dictionary:
		var r: Dictionary = dc.call(&"count", cam, opts)
		var row := {"name": name, "pos": _v(cam["pos"]), "total": r["total"], "by_cat": r["by_cat"], "shadow": r.get("shadow", []),
			"shadow_total": r.get("shadow_total", 0), "merged": r["merged"], "by_block_cat": r["by_block_cat"], "by_species_far": r["by_species_far"]}
		if region:
			var o := opts.duplicate()
			o["hide_region"] = true
			var r2: Dictionary = dc.call(&"count", cam, o)
			row["without"] = r2["total"]
			row["without_shadow_total"] = r2.get("shadow_total", 0)
			row["without_by_cat"] = r2["by_cat"]
		return row

	static func _v(p: Vector3) -> Array:
		return [snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1)]

	static func cats_line(bc: Dictionary) -> String:
		var parts: Array[String] = []
		for c: String in DC.CATS:
			if int(bc.get(c, 0)) > 0:
				parts.append("%s %d" % [c, int(bc[c])])
		return ", ".join(parts)

	static func top_cats(bc: Dictionary, n := 3) -> String:
		var arr: Array = []
		for c: String in bc:
			arr.append([int(bc[c]), c])
		arr.sort()
		arr.reverse()
		var parts: Array[String] = []
		for k in mini(n, arr.size()):
			parts.append("%s %d" % [arr[k][1], arr[k][0]])
		return ", ".join(parts)

	# -------------------------------------------------------------- the PC's views

	func pc_views(region: bool) -> Array:
		var rows: Array = []
		for x: int in [0, 80, 160, 240, 320]:
			var z := road_z(float(x))
			if region:
				var c0: Dictionary = tp_camera(float(x), z, Vector2(1, 0))
				var ok: bool = await settle(c0["pos"])
				if not ok:
					say("  WARNING: blocks did not settle at x %d" % x)
				collect()
			for d: float in [1.0, -1.0]:
				var cam := tp_camera(float(x), z, Vector2(d, 0))
				var row := view_row("highroad x %d looking %s" % [x, "east" if d > 0.0 else "west"], cam, region)
				row["x"] = x
				row["dir"] = "east" if d > 0.0 else "west"
				var pc: Array = PC[x]
				row["pc_with"] = pc[0] if d > 0.0 else pc[2]
				row["pc_without"] = pc[1] if d > 0.0 else pc[3]
				if region:
					row["blocks_live"] = int(vw.region.stats["blocks_live"])
					var rd: Dictionary = dc.call(&"count", cam, {"detail": true, "shadows": false})
					row["rows"] = rd["rows"]
				rows.append(row)
		return rows

	# -------------------------------------------------------------- the search

	func search(region: bool) -> Dictionary:
		var t0 := Time.get_ticks_msec()
		var xs: Array = []
		var x := -224.0
		while x <= (736.0 if region else 224.0):
			xs.append(x)
			x += 64.0
		var n_views := 0
		var all: Array = []
		var opts := {"shadows": true, "live_m": LOAD_M if region else 0.0}
		for px: float in xs:
			for pz: float in [-224.0, -160.0, -96.0, -32.0, 32.0, 96.0, 160.0, 224.0]:
				var gy := ground(px, pz)
				if gy < float(vw.water_level) - 0.3:
					continue
				for eh: float in [1.7, 2.6]:
					for k in 16:
						var a := float(k) * TAU / 16.0
						var d := Vector2(sin(a), -cos(a))
						var cam := eye_camera(px, pz, d, eh)
						var r: Dictionary = dc.call(&"count", cam, opts)
						n_views += 1
						all.append({"name": "(%d, %d) eye %.1f heading %d deg" % [int(px), int(pz), eh, k * 360 / 16], "x": px, "z": pz, "eye": eh,
							"heading_deg": k * 360.0 / 16.0, "dir": [d.x, d.y], "total": r["total"], "by_cat": r["by_cat"],
							"shadow": r["shadow"], "shadow_total": r["shadow_total"], "world": int(r["total"]) + int(r["shadow_total"])})
		all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["world"]) > int(b["world"]))
		say("  search: %d views in %d ms" % [n_views, Time.get_ticks_msec() - t0])
		return {"views": n_views, "all": all}

	# -------------------------------------------------------------- what-ifs (facts for the next task)

	## Totals of a view under the changes the next task may make, from the rows actually drawn.
	func what_ifs(cam: Dictionary, opts: Dictionary, under_variants: Dictionary) -> Dictionary:
		var o := opts.duplicate()
		o["detail"] = true
		o["shadows"] = false
		var r: Dictionary = dc.call(&"count", cam, o)
		var total := int(r["total"])
		var far_now := 0
		var far_page := 0
		var far_groups := {}
		var page_groups := {}
		var ring := 0
		var under_now := 0
		var under_mm := 0
		for row: Array in (r["rows"] as Array):
			var c: String = row[1]
			var d: int = row[2]
			if c == "far_trees" and d > 0:
				far_now += d
				var cen := _row_centre(String(row[0]))
				var gk := "%s|%d|%d" % [row[4], int(floor(cen.x / 256.0)), int(floor(cen.z / 256.0))]
				far_groups[gk] = d
				if row[3] != "":
					far_page += d
					page_groups[gk] = d
			elif c == "far_ring":
				ring += d
			elif c == "undergrowth" and d > 0:
				under_now += d
				var key: String = row[3] if row[3] != "" else String(row[0]).get_file()
				under_mm += int(under_variants.get(key, d))
		var far_256 := 0
		for g: String in far_groups:
			far_256 += int(far_groups[g])
		var page_256 := 0
		for g2: String in page_groups:
			page_256 += int(page_groups[g2])
		return {"total": total, "far_trees": far_now, "far_trees_256": far_256, "total_far_256": total - far_now + far_256,
			"far_trees_page": far_page, "far_trees_page_256": page_256, "total_far_256_page_only": total - far_page + page_256,
			"undergrowth": under_now, "undergrowth_as_mm": under_mm, "total_under_mm": total - under_now + under_mm,
			"far_ring": ring, "total_ring_one": total - ring + mini(ring, 1),
			"total_all_three": total - far_now + far_256 - ring + mini(ring, 1)}

	var _centres := {}

	func _row_centre(path: String) -> Vector3:
		if _centres.is_empty():
			var ps: Array = dc.get(&"paths")
			var cs: PackedVector3Array = dc.get(&"centre")
			for i in ps.size():
				_centres[String(ps[i])] = cs[i]
		return _centres.get(path, Vector3.ZERO)

	## Undergrowth draws if each block's (or Belorgard region's) undergrowth were one MultiMesh per variant: the
	## number of variants it holds times their surfaces. Pager blocks are scattered again with the pager's own call.
	func undergrowth_variants(region: bool) -> Dictionary:
		var out := {}
		var ow := vw.overworld
		var per := {}
		for rec: Array in ow.ground_layer:
			var vname: String = rec[0]
			if vname in VoxelOverworld.Bank.GRASS or vname in ["ferns", "reeds", "wheat", "crop"]:
				continue
			var tx: Transform3D = rec[1]
			var k := "under_%d_%d" % [int((tx.origin.x + 256.0) / 128.0), int((tx.origin.z + 256.0) / 128.0)]
			if not per.has(k):
				per[k] = {}
			per[k][vname] = true
		for k2: String in per:
			out[k2] = _variant_surfaces(per[k2])
		if region and vw.region != null:
			var rg := vw.region
			for b: RegionPager.Block in rg._all_blocks:
				if b.page.field == null or not b.page.ready:
					continue
				var gen := VoxelOverworld.new()
				gen.setup_page(rg.design, b.page.field, rg.overworld, rg.seed_val + b.page.id.x * 7919 + b.page.id.y * 104729)
				var buckets := {}
				gen.scatter_flora(buckets, b.rect)
				gen.free()
				var vs := {}
				for key: String in buckets:
					var vn := key.get_slice("|", 2)
					if not (vn in VoxelOverworld.Bank.TREES):
						vs[vn] = true
				out["Block_%d_%d_%d_%d" % [b.page.id.x, b.page.id.y, b.at.x, b.at.y]] = _variant_surfaces(vs)
		return out

	func _variant_surfaces(vs: Dictionary) -> int:
		var n := 0
		for vn: String in vs:
			var m: Mesh = vw.overworld.bank.meshes.get(vn)
			n += m.get_surface_count() if m != null else 1
		return n

	# -------------------------------------------------------------- the whole report

	func smoke() -> Dictionary:
		await build(false)
		collect()
		var tot: Array = []
		for v: Dictionary in fixed_views():
			if v["group"] == "crossroads":
				var r: Dictionary = dc.call(&"count", v["cam"])
				tot.append(int(r["total"]))
				say("  %s: %d  [%s]  shadow %s" % [v["name"], int(r["total"]), cats_line(r["by_cat"]), str(r["shadow"])])
		var out := {"crossroads": tot, "unknown_aabb": (dc.get(&"unknown_aabb") as Array).size(), "instances": dc.call(&"size")}
		vw.queue_free()
		vw = null
		await tree.process_frame
		return out

	func run(which: String) -> Dictionary:
		var out := {"model": "tools/perf/draw_call_count.gd", "camera": {"tp_fov": TP_FOV, "eye_fov": EYE_FOV, "aspect": ASPECT, "near": NEAR, "far": FAR}}
		for region: bool in ([false, true] if which == "both" else [which == "1"]):
			var tag := "on" if region else "off"
			say("\n==== region %s ====" % tag)
			await build(region)
			if not region:
				collect()
			var part := {}
			var pcv: Array = await pc_views(region)
			if region:
				# Every block live, then the search and the fixed views use the pager's own rule (live within 416 m).
				vw.region.load_m = 5000.0
				vw.region.unload_m = 6000.0
				var ok: bool = await settle(Vector3(512, 0, 0), 180.0)
				say("  all 16 blocks live: %s (%d)" % [ok, int(vw.region.stats["blocks_live"])])
			collect()
			var opts := {"live_m": LOAD_M} if region else {}
			# The PC's views again from the all-live set, to check the 416 m rule against the real pager state.
			for row: Dictionary in pcv:
				var cam := tp_camera(float(row["x"]), road_z(float(row["x"])), Vector2(1 if row["dir"] == "east" else -1, 0))
				var r: Dictionary = dc.call(&"count", cam, opts.merged({"shadows": false}))
				row["total_from_rule"] = r["total"]
			part["pc_views"] = pcv
			_print_pc(pcv, region)
			if region:
				part["calibration"] = calibration(pcv)
			var fv: Array = []
			for v: Dictionary in fixed_views():
				var row2 := view_row(v["name"], v["cam"], region, opts)
				row2["group"] = v["group"]
				fv.append(row2)
			part["fixed_views"] = fv
			_print_fixed(fv, region)
			var se := search(region)
			var worst: Array = (se["all"] as Array).slice(0, 10)
			part["search_views"] = se["views"]
			part["worst"] = worst
			_print_worst(worst)
			# Belorgard's own views back toward the town (heading within 45 degrees of the crossroads), by what the
			# model sees (colour + shadows). The frame adds what the model does not build: OVERHEAD_FIXED wherever the
			# player stands (HUD, hero) and up to OVERHEAD_TOWN with the town's life in view (calibration).
			var back: Array = []
			for w2: Dictionary in (se["all"] as Array):
				var to := -Vector2(float(w2["x"]), float(w2["z"]))
				if to.length() < 1.0 or absf(float(w2["x"])) > 256.0 or absf(float(w2["z"])) > 256.0:
					continue
				if to.normalized().dot(Vector2(w2["dir"][0], w2["dir"][1])) < cos(PI / 4.0):
					continue
				back.append(w2)
			back.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["world"]) > int(b["world"]))
			var over_lo := back.filter(func(w5: Dictionary) -> bool: return int(w5["world"]) + OVERHEAD_FIXED > BUDGET).size()
			var over_hi := back.filter(func(w5: Dictionary) -> bool: return int(w5["world"]) + OVERHEAD_TOWN > BUDGET).size()
			part["back_to_town"] = back.slice(0, 40)
			var worlds: Array = back.map(func(w7: Dictionary) -> int: return int(w7["world"]))
			var over_med := back.filter(func(w5: Dictionary) -> bool: return int(w5["world"]) + OVERHEAD_TOWN_MEDIAN > BUDGET).size()
			part["back_to_town_counts"] = {"views": back.size(), "over_with_fixed_overhead": over_lo, "over_with_town_overhead": over_hi,
				"over_with_median_town_overhead": over_med, "world_max": worlds.max(), "world_min": worlds.min(), "world_median": worlds[worlds.size() / 2]}
			say("  Belorgard views toward the town: %d (world part %d..%d, median %d); over %d with the fixed overhead (+%d): %d; with the town's median (+%d): %d; with its largest (+%d): %d" % [
				back.size(), worlds.min(), worlds.max(), worlds[worlds.size() / 2], BUDGET, OVERHEAD_FIXED, over_lo, OVERHEAD_TOWN_MEDIAN, over_med, OVERHEAD_TOWN, over_hi])
			for w3: Dictionary in back.slice(0, 12):
				say("    %-40s world %4d (colour %d + shadow %d) -> frame %d..%d  [%s]" % [w3["name"], int(w3["world"]), int(w3["total"]),
					int(w3["shadow_total"]), int(w3["world"]) + OVERHEAD_FIXED, int(w3["world"]) + OVERHEAD_TOWN, top_cats(w3["by_cat"], 4)])
			var uv := undergrowth_variants(region)
			part["undergrowth_variant_draws"] = uv
			var wi: Array = []
			for row3: Dictionary in pcv:
				var cam3 := tp_camera(float(row3["x"]), road_z(float(row3["x"])), Vector2(1 if row3["dir"] == "east" else -1, 0))
				var f := what_ifs(cam3, opts, uv)
				f["name"] = row3["name"]
				wi.append(f)
			for v2: Dictionary in fv:
				var f2 := what_ifs(v2["cam"] if v2.has("cam") else _fixed_cam(String(v2["name"])), opts, uv)
				f2["name"] = v2["name"]
				wi.append(f2)
			for w4: Dictionary in worst.slice(0, 3):
				var f3 := what_ifs(eye_camera(float(w4["x"]), float(w4["z"]), Vector2(w4["dir"][0], w4["dir"][1]), float(w4["eye"])), opts, uv)
				f3["name"] = "worst: " + String(w4["name"])
				wi.append(f3)
			for w6: Dictionary in back.slice(0, 6):
				var f4 := what_ifs(eye_camera(float(w6["x"]), float(w6["z"]), Vector2(w6["dir"][0], w6["dir"][1]), float(w6["eye"])), opts, uv)
				f4["name"] = "to town: " + String(w6["name"])
				wi.append(f4)
			part["what_if"] = wi
			_print_what_if(wi)
			if region:
				part["blocks"] = _block_facts(opts)
			out["region_" + tag] = part
		out["log"] = log_lines
		return out

	func _fixed_cam(name: String) -> Dictionary:
		for v: Dictionary in fixed_views():
			if v["name"] == name:
				return v["cam"]
		return {}

	## Per distant block: its draws by category and far trees by species, seen from the highroad at x 0 looking east.
	func _block_facts(opts: Dictionary) -> Dictionary:
		var cam := tp_camera(0.0, road_z(0.0), Vector2(1, 0))
		var r: Dictionary = dc.call(&"count", cam, opts.merged({"detail": true, "shadows": false}))
		var per := {}
		for row: Array in (r["rows"] as Array):
			if row[3] == "":
				continue
			var b: String = row[3]
			if not per.has(b):
				per[b] = {"cats": {}, "far_species": {}, "near_species": {}}
			per[b]["cats"][row[1]] = int(per[b]["cats"].get(row[1], 0)) + int(row[2])
			if row[1] == "far_trees":
				per[b]["far_species"][row[4]] = int(row[2])
			elif row[1] == "flora_near":
				per[b]["near_species"][row[4]] = int(row[2])
		say("  per block, from the highroad at x 0 looking east (blocks drawn):")
		var names := per.keys()
		names.sort()
		for b2: String in names:
			say("    %s: %s; far trees %s" % [b2, str(per[b2]["cats"]), str(per[b2]["far_species"])])
		return per

	## Residuals against the PC, view by view: absolute (PC minus colour pass plus shadows) and what the page adds.
	func calibration(rows: Array) -> Dictionary:
		var out: Array = []
		var res_e: Array = []
		var res_w: Array = []
		say("  calibration against the PC (model = colour pass + estimated sun shadow passes; residual = PC - model):")
		say("    %-28s %5s %5s %5s | %5s %5s %5s | %5s %5s %6s" % ["view", "PC", "model", "resid", "PC", "model", "resid", "PC", "model", "error"])
		say("    %-28s %17s | %17s | %19s" % ["", "with the page", "without", "the page adds"])
		for r: Dictionary in rows:
			var mw := int(r["total"]) + int(r["shadow_total"])
			var mo := int(r["without"]) + int(r["without_shadow_total"])
			var dp := int(r["pc_with"]) - int(r["pc_without"])
			var dm := mw - mo
			var err := "" if dp == 0 else "%+.0f%%" % (100.0 * float(dm - dp) / float(absi(dp)))
			if absi(dp) < 10:
				err = "%+d" % (dm - dp)
			say("    %-28s %5d %5d %5d | %5d %5d %5d | %+5d %+5d %6s" % [r["name"], int(r["pc_with"]), mw, int(r["pc_with"]) - mw, int(r["pc_without"]), mo,
				int(r["pc_without"]) - mo, dp, dm, err])
			out.append({"name": r["name"], "pc_with": r["pc_with"], "model_with": mw, "resid_with": int(r["pc_with"]) - mw, "pc_without": r["pc_without"],
				"model_without": mo, "resid_without": int(r["pc_without"]) - mo, "pc_adds": dp, "model_adds": dm, "model_adds_colour_only": int(r["total"]) - int(r["without"])})
			(res_e if r["dir"] == "east" else res_w).append(int(r["pc_without"]) - mo)
		res_e.sort()
		res_w.sort()
		say("    residual without the page: looking east %s, looking west %s" % [str(res_e), str(res_w)])
		return {"rows": out, "resid_without_east": res_e, "resid_without_west": res_w}

	func _print_pc(rows: Array, region: bool) -> void:
		say("  the PC's views (third-person camera on the highroad): model / PC")
		for r: Dictionary in rows:
			if region:
				var d_m := int(r["total"]) - int(r["without"])
				var d_ms := d_m + int(r["shadow_total"]) - int(r["without_shadow_total"])
				var d_pc := int(r["pc_with"]) - int(r["pc_without"])
				say("    %-28s with %4d (+%3d shadow) / %3d   without %4d (+%3d shadow) / %3d   page adds %+4d (%+4d with shadows) / %+4d   rule %d   live %d   [%s]" % [
					r["name"], int(r["total"]), int(r["shadow_total"]), int(r["pc_with"]), int(r["without"]), int(r["without_shadow_total"]), int(r["pc_without"]),
					d_m, d_ms, d_pc, int(r.get("total_from_rule", -1)), int(r.get("blocks_live", 0)), cats_line(r["by_cat"])])
			else:
				say("    %-28s %4d (+%3d shadow %s) / PC without the page %3d   [%s]" % [r["name"], int(r["total"]), int(r["shadow_total"]), str(r["shadow"]), int(r["pc_without"]), cats_line(r["by_cat"])])

	func _print_fixed(rows: Array, region: bool) -> void:
		say("  fixed views (eye 1.7 m, FOV %d):" % int(EYE_FOV))
		for r: Dictionary in rows:
			say("    %-46s %4d%s  shadow %3d %s  [%s]" % [r["name"], int(r["total"]), (" (without the page %d)" % int(r["without"])) if region else "",
				int(r["shadow_total"]), str(r["shadow"]), cats_line(r["by_cat"])])

	func _print_worst(rows: Array) -> void:
		say("  the worst ten views of the search (colour pass + shadow passes):")
		for r: Dictionary in rows:
			say("    %-40s %4d = colour %3d + shadow %2d %s  [%s]" % [r["name"], int(r["world"]), int(r["total"]), int(r.get("shadow_total", 0)), str(r.get("shadow", [])), cats_line(r["by_cat"])])

	func _print_what_if(rows: Array) -> void:
		say("  what-ifs (colour pass): now | far trees per 256 m everywhere (page only) | undergrowth one MultiMesh per variant | far ring one mesh | all three")
		for r: Dictionary in rows:
			say("    %-46s %4d | %4d (far %d -> %d; page only %d: %d -> %d) | %4d (under %d -> %d) | %4d (ring %d -> %d) | %4d" % [r["name"], int(r["total"]),
				int(r["total_far_256"]), int(r["far_trees"]), int(r["far_trees_256"]), int(r["total_far_256_page_only"]), int(r["far_trees_page"]),
				int(r["far_trees_page_256"]), int(r["total_under_mm"]), int(r["undergrowth"]), int(r["undergrowth_as_mm"]),
				int(r["total_ring_one"]), int(r["far_ring"]), mini(int(r["far_ring"]), 1), int(r["total_all_three"])])
