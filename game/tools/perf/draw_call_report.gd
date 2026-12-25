extends SceneTree
## Calculated draw calls of Belorgard and the paged valley for a fixed list of views and a coarse search for the
## worst view (docs/slice/b1/DRAW_CALLS.md). No GPU: the valley is built headless with its visuals and every view
## is counted by tools/perf/draw_call_count.gd. With the region on the pager is pointed at each viewpoint and the
## report waits until every block, quad of far trees and page of far ground it wants is in the tree, then counts
## what is there.
##   godot --headless --path game --script res://tools/perf/draw_call_report.gd [-- configs=off,on] [search=0]
## Configurations (default: all of them, one valley build each):
##   off              region off, as shipped
##   off_bel256       region off, Belorgard's far trees also per 256 m (REALM_FAR_TREES_256)
##   on_before        region on, the pages' far trees per 128 m block (RegionPager.far_trees_256 = false)
##   on               region on, as it stands: the pages' far trees per 256 m quad
##   on_bel256        ... and Belorgard's too
##   on_under         region on, the pages' undergrowth as a MultiMesh per variant (RegionPager.under_instanced)
## DRAW_CALL_JSON=<path> also writes everything as JSON. About four minutes a configuration with the region on.
##
## Cameras: the PC's views (PAGING.md section 2) are the third-person camera as player_controller.gd places it
## (pivot 1.4 m over the feet, 4 m boom at pitch -0.24, lens 0.10 above the boom, vertical FOV 52); every other view
## is an eye (1.7 m, mounted 2.6 m) looking level with the first-person default FOV 62. 16:9, near 0.05, far 400;
## the "longer view" table counts the same views with the far plane further out.

const DC := preload("res://tools/perf/draw_call_count.gd")

const PC := {               # PAGING.md section 2, measured on the PC with the spike's one page: x -> [east with, east without, west with, west without]
	0: [350, 300, 231, 231], 80: [283, 230, 359, 361], 160: [256, 175, 354, 354], 240: [239, 142, 328, 328], 320: [244, 130, 324, 296]}
const BUDGET := 350
const TP_FOV := 52.0
const EYE_FOV := 62.0
const ASPECT := 16.0 / 9.0
const NEAR := 0.05
const FAR := 400.0
const FARS: Array[float] = [400.0, 800.0, 1600.0, 3200.0]
const OVERHEAD_FIXED := 114 # calibration: PC minus model where the world is nearly empty (x 240-320 looking east, page hidden)
const OVERHEAD_TOWN := 246  # calibration: the largest PC minus model, the town in view (x 80 looking west)
const OVERHEAD_TOWN_MEDIAN := 185  # calibration: the median of the five views looking west (147, 178, 185, 210, 246)
const SHADOW_MAX_M := 150.0 # polish/graphics_quality.gd, High: 4 splits to 150 m
const CONFIGS := {
	"off": {"region": false},
	"off_bel256": {"region": false, "bel256": true},
	"on_before": {"region": true, "page256": false},
	"on": {"region": true},
	"on_bel256": {"region": true, "bel256": true},
	"on_under": {"region": true, "under": true},
}
const ORDER: Array[String] = ["off", "off_bel256", "on_before", "on", "on_bel256", "on_under"]


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var which: Array[String] = ORDER.duplicate()
	var do_search := true
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("configs="):
			which = []
			for c: String in a.get_slice("=", 1).split(","):
				if CONFIGS.has(c):
					which.append(c)
		elif a == "search=0":
			do_search = false
	var r := Runner.new(self)
	var t0 := Time.get_ticks_msec()
	var out: Dictionary = await r.run(which, do_search)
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
	var at := Vector3(1.0e6, 0.0, 0.0)      # where the pager is pointed
	var first_collect := true
	var quiet := false
	var log_lines: Array[String] = []

	func _init(p_tree: SceneTree) -> void:
		tree = p_tree

	func say(s: String) -> void:
		print(s)
		log_lines.append(s)

	# -------------------------------------------------------------- building

	func build(cfg: Dictionary) -> void:
		if vw != null:
			vw.queue_free()
			await tree.process_frame
			await tree.process_frame
		var t0 := Time.get_ticks_msec()
		var region := bool(cfg.get("region", false))
		OS.set_environment("REALM_FAR_TREES_256", "1" if bool(cfg.get("bel256", false)) else "0")
		vw = ValleyWorld.new()
		tree.root.add_child(vw)
		vw.build_valley(null, 0, {"region": region, "build_visuals": true, "build_dungeon": false, "build_nav": false})
		OS.set_environment("REALM_FAR_TREES_256", "0")
		if vw.region != null:
			vw.region.far_trees_256 = bool(cfg.get("page256", true))
			vw.region.under_instanced = bool(cfg.get("under", false))
			at = Vector3(1.0e6, 0.0, 0.0)
			vw.region.focus_fn = func() -> Array[Vector3]: return [at] as Array[Vector3]
		say("valley built (region %s) in %d ms" % ["on" if region else "off", Time.get_ticks_msec() - t0])
		dc = DC.new()
		first_collect = true

	func collect() -> void:
		var t0 := Time.get_ticks_msec()
		dc.call(&"collect", vw, false, not first_collect)
		first_collect = false
		# AtmosphereRig's sun at 12:00 (elevation 8 + 48 * sin(6.5 / 13.5 * PI), yaw -48 + 100 * 6 / 13), High preset.
		dc.call(&"set_sun", Basis.from_euler(Vector3(deg_to_rad(-55.9), deg_to_rad(-1.85), 0.0)), SHADOW_MAX_M, 4)
		if not quiet:
			say("  collected %d instances (%d MultiMesh boxes from the overworld's records, %d without a box) in %d ms" % [
				dc.call(&"size"), int(dc.get(&"hinted")), (dc.get(&"unknown_aabb") as Array).size(), Time.get_ticks_msec() - t0])

	## Points the pager at `p` and waits until every block within its load distance is live, every quad of far trees
	## within its own, every page of far ground, and nothing is being committed or freed (as the pager would be after
	## standing there a while). Then collects. With the region off it only collects, once.
	func stand(p: Vector3, timeout_s := 300.0) -> bool:
		var rg := vw.region
		if rg == null:
			if first_collect:
				collect()
			return true
		at = p
		var end := Time.get_ticks_msec() + int(timeout_s * 1000.0)
		var ok := false
		while Time.get_ticks_msec() < end and not ok:
			await tree.process_frame
			var done := rg.far_ready() and rg.far_trees_settled([p] as Array[Vector3]) and rg._commit.is_empty()
			if done:
				for b: RegionPager.Block in rg._near_blocks:
					var d := RegionGrid.rect_distance(b.rect, p.x, p.z)
					if d < rg.load_m and b.state != RegionPager.LIVE:
						done = false
					elif d > rg.unload_m and b.state != RegionPager.IDLE:
						done = false
					elif b.state == RegionPager.WORKING or b.state == RegionPager.COMMITTING or b.state == RegionPager.FREEING:
						done = false
			ok = done
		await tree.process_frame
		if not ok:
			say("  WARNING: the pager did not settle at (%.0f, %.0f)" % [p.x, p.z])
		collect()
		return ok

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
		var lines: Array = [vw.landscape.road_splines.get("east_caravan_highroad", PackedVector2Array())]
		if vw.region != null:
			lines.append(vw.region.design.highroad_from("gate_east"))
		for line: PackedVector2Array in lines:
			for p: Vector2 in line:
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
			v.append({"name": "crossroads looking %s" % k[0], "at": Vector2.ZERO, "dir": k[1], "group": "crossroads"})
		for b: Array in [["east border (x 248) looking at the town", Vector2(248, 0), Vector2(-1, 0)],
				["west border (x -248) looking at the town", Vector2(-248, 0), Vector2(1, 0)],
				["north border (z -248) looking at the town", Vector2(0, -248), Vector2(0, 1)],
				["south border (z 248) looking at the town", Vector2(0, 248), Vector2(0, -1)]]:
			v.append({"name": b[0], "at": b[1], "dir": b[2], "group": "borders"})
		if vw.region != null:
			# Out in the country: on the east highroad a page and two pages out, and where it climbs to its pass.
			for x: float in [512.0, 768.0, 1000.0]:
				var z := road_z(x)
				v.append({"name": "east highroad x %d looking E" % int(x), "at": Vector2(x, z), "dir": Vector2(1, 0), "group": "country"})
				v.append({"name": "east highroad x %d looking W" % int(x), "at": Vector2(x, z), "dir": Vector2(-1, 0), "group": "country"})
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
			var c0: Dictionary = tp_camera(float(x), z, Vector2(1, 0))
			await stand(c0["pos"])
			for d: float in [1.0, -1.0]:
				var cam := tp_camera(float(x), z, Vector2(d, 0))
				var row := view_row("highroad x %d looking %s" % [x, "east" if d > 0.0 else "west"], cam, region)
				row["x"] = x
				row["dir"] = "east" if d > 0.0 else "west"
				var pc: Array = PC[x]
				row["pc_with"] = pc[0] if d > 0.0 else pc[2]
				row["pc_without"] = pc[1] if d > 0.0 else pc[3]
				row["longer"] = longer(cam)
				if region:
					row["blocks_live"] = int(vw.region.stats["blocks_live"])
				rows.append(row)
		return rows

	## The same view with the far plane further out: colour-pass draws and the far country's part of them.
	func longer(cam: Dictionary) -> Array:
		var out: Array = []
		for far: float in FARS:
			var c := cam.duplicate()
			c["far"] = far
			var r: Dictionary = dc.call(&"count", c, {"shadows": false})
			out.append({"far": far, "total": r["total"], "far_ring": r["by_cat"]["far_ring"], "far_trees": r["by_cat"]["far_trees"], "ground": r["by_cat"]["ground"], "water": r["by_cat"]["water"]})
		return out

	# -------------------------------------------------------------- the search

	## Eye-height views from 64 m points, 16 headings, on foot and mounted: all of Belorgard, and with the region on
	## a strip of the country east of it too. With the region on the pager is stood at every point in turn (a
	## serpentine, so few blocks change between two points).
	func search(region: bool) -> Dictionary:
		var t0 := Time.get_ticks_msec()
		var pts: Array[Vector2] = []
		var zs: Array[float] = [-224.0, -160.0, -96.0, -32.0, 32.0, 96.0, 160.0, 224.0]
		var col := 0
		var x := -224.0
		while x <= (736.0 if region else 224.0):
			var zz: Array[float] = zs.duplicate()
			if x > 256.0:
				zz = [-96.0, -32.0, 32.0, 96.0]
			if col % 2 == 1:
				zz.reverse()
			for z: float in zz:
				pts.append(Vector2(x, z))
			col += 1
			x += 64.0
		var n_views := 0
		var all: Array = []
		quiet = true
		for p in pts:
			var gy := ground(p.x, p.y)
			if gy < float(vw.water_level) - 0.3 and absf(p.x) < 256.0:
				continue
			if region and vw.query_water_y(Vector3(p.x, 0.0, p.y)) > gy:
				continue
			await stand(Vector3(p.x, gy, p.y))
			for eh: float in [1.7, 2.6]:
				for k in 16:
					var a := float(k) * TAU / 16.0
					var d := Vector2(sin(a), -cos(a))
					var cam := eye_camera(p.x, p.y, d, eh)
					var r: Dictionary = dc.call(&"count", cam, {"shadows": true})
					n_views += 1
					all.append({"name": "(%d, %d) eye %.1f heading %d deg" % [int(p.x), int(p.y), eh, k * 360 / 16], "x": p.x, "z": p.y, "eye": eh,
						"heading_deg": k * 360.0 / 16.0, "dir": [d.x, d.y], "total": r["total"], "by_cat": r["by_cat"],
						"shadow": r["shadow"], "shadow_total": r["shadow_total"], "world": int(r["total"]) + int(r["shadow_total"])})
		quiet = false
		all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["world"]) > int(b["world"]))
		say("  search: %d views from %d points in %d ms" % [n_views, pts.size(), Time.get_ticks_msec() - t0])
		return {"views": n_views, "all": all}

	# -------------------------------------------------------------- the whole report

	func smoke() -> Dictionary:
		await build({"region": false})
		collect()
		var tot: Array = []
		for v: Dictionary in fixed_views():
			if v["group"] == "crossroads":
				var r: Dictionary = dc.call(&"count", eye_camera((v["at"] as Vector2).x, (v["at"] as Vector2).y, v["dir"]))
				tot.append(int(r["total"]))
				say("  %s: %d  [%s]  shadow %s" % [v["name"], int(r["total"]), cats_line(r["by_cat"]), str(r["shadow"])])
		var out := {"crossroads": tot, "unknown_aabb": (dc.get(&"unknown_aabb") as Array).size(), "unknown_names": dc.get(&"unknown_aabb"), "instances": dc.call(&"size")}
		vw.queue_free()
		vw = null
		await tree.process_frame
		return out

	func run(which: Array[String], do_search: bool) -> Dictionary:
		var out := {"model": "tools/perf/draw_call_count.gd", "camera": {"tp_fov": TP_FOV, "eye_fov": EYE_FOV, "aspect": ASPECT, "near": NEAR, "far": FAR}}
		for name: String in which:
			var cfg: Dictionary = CONFIGS[name]
			var region := bool(cfg["region"])
			say("\n==== %s %s ====" % [name, str(cfg)])
			await build(cfg)
			var part := {"config": cfg}
			var pcv: Array = await pc_views(region)
			part["pc_views"] = pcv
			_print_pc(pcv, region)
			if region:
				part["calibration"] = calibration(pcv)
				part["blocks"] = await _block_facts()
			var fv: Array = []
			var last := Vector2(INF, INF)
			for v: Dictionary in fixed_views():
				var p: Vector2 = v["at"]
				var cam := eye_camera(p.x, p.y, v["dir"])
				if p != last:
					await stand(cam["pos"])
					last = p
				var row2 := view_row(v["name"], cam, region)
				row2["group"] = v["group"]
				row2["longer"] = longer(cam)
				fv.append(row2)
			part["fixed_views"] = fv
			_print_fixed(fv, region)
			_print_longer(pcv + fv)
			if region:
				var rg := vw.region
				part["far"] = {"far_ground_vertices": rg.far_stats["verts"], "far_ground_pages": rg.far_stats["pages"], "far_ground_worker_ms": rg.far_stats["ms"],
					"quad_jobs": rg.far_stats.get("quads", 0), "quad_job_ms_max": rg.far_stats.get("quad_ms_max", 0.0)}
				var under_v := 0
				var under_i := 0
				var jobs: Array = rg.stats["block_job_ms"]
				for l in rg.log_lines:
					if l.contains(" live: job"):
						under_v += int(l.get_slice("undergrowth ", 1).get_slice(" verts", 0))
						under_i += int(l.get_slice("verts, ", 1).get_slice(" instances", 0)) if l.contains(" instances") else 0
				part["far"]["blocks_loaded"] = jobs.size()
				part["far"]["undergrowth_merged_vertices"] = under_v
				part["far"]["undergrowth_instances"] = under_i
				say("  far ground: %d pages, %d vertices, %.0f ms of worker time in all; far-tree quad jobs %d (slowest %.0f ms); %d block jobs: merged undergrowth %d vertices, instanced undergrowth %d instances" % [
					int(rg.far_stats["pages"]), int(rg.far_stats["verts"]), float(rg.far_stats["ms"]), int(rg.far_stats.get("quads", 0)), float(rg.far_stats.get("quad_ms_max", 0.0)), jobs.size(), under_v, under_i])
			if do_search and (name == "off" or name == "on" or which.size() == 1):
				var se: Dictionary = await search(region)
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
				# Out in the country (region on): the search's points east of Belorgard.
				var country: Array = (se["all"] as Array).filter(func(w8: Dictionary) -> bool: return float(w8["x"]) > 256.0)
				if not country.is_empty():
					var cw: Array = country.map(func(w9: Dictionary) -> int: return int(w9["world"]))
					part["country_counts"] = {"views": country.size(), "world_max": cw.max(), "world_min": cw.min(), "world_median": cw[cw.size() / 2], "worst": country.slice(0, 6)}
					say("  views from the country east of Belorgard: %d (world part %d..%d, median %d); the worst + %d = %d" % [country.size(), cw.min(), cw.max(), cw[cw.size() / 2], OVERHEAD_FIXED, int(cw.max()) + OVERHEAD_FIXED])
					for w10: Dictionary in country.slice(0, 6):
						say("    %-40s world %4d (colour %d + shadow %d)  [%s]" % [w10["name"], int(w10["world"]), int(w10["total"]), int(w10["shadow_total"]), top_cats(w10["by_cat"], 4)])
			out[name] = part
		_print_compare(out, which)
		if vw != null:
			vw.queue_free()
			vw = null
			await tree.process_frame
		out["log"] = log_lines
		return out

	## The views side by side across the configurations run: colour pass + shadows (far trees, undergrowth of it).
	func _print_compare(out: Dictionary, which: Array[String]) -> void:
		if which.size() < 2:
			return
		say("\n==== the configurations side by side: colour pass + shadows (far trees, undergrowth) ====")
		var heads: Array[String] = []
		for w0: String in which:
			heads.append("%-18s" % w0)
		say("    %-46s %s" % ["view", "  ".join(heads)])
		for group: String in ["pc_views", "fixed_views"]:
			var names: Array = []
			for w: String in which:
				for r: Dictionary in (out[w][group] as Array):
					if not names.has(r["name"]):
						names.append(r["name"])
			for nm: String in names:
				var cells: Array[String] = []
				for w2: String in which:
					var cell := "-"
					for r2: Dictionary in (out[w2][group] as Array):
						if r2["name"] == nm:
							cell = "%3d+%2d (%2d, %2d)" % [int(r2["total"]), int(r2["shadow_total"]), int(r2["by_cat"]["far_trees"]), int(r2["by_cat"]["undergrowth"])]
					cells.append("%-18s" % cell)
				say("    %-46s %s" % [nm, "  ".join(cells)])

	func _print_longer(rows: Array) -> void:
		say("  a longer view (colour pass; far ground and ring / far trees of it), far plane %s m:" % str(FARS))
		for r: Dictionary in rows:
			var cells: Array[String] = []
			for l: Dictionary in (r["longer"] as Array):
				cells.append("%4d (%2d / %2d)" % [int(l["total"]), int(l["far_ring"]), int(l["far_trees"])])
			say("    %-46s %s" % [r["name"], "   ".join(cells)])

	## Per distant block: its draws by category and far trees by species, seen from the highroad at x 0 looking east.
	func _block_facts() -> Dictionary:
		var cam := tp_camera(0.0, road_z(0.0), Vector2(1, 0))
		await stand(cam["pos"])
		var r: Dictionary = dc.call(&"count", cam, {"detail": true, "shadows": false})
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
				say("    %-28s with %4d (+%3d shadow) / %3d   without %4d (+%3d shadow) / %3d   the region adds %+4d (%+4d with shadows) / the spike's page %+4d   live %d   [%s]" % [
					r["name"], int(r["total"]), int(r["shadow_total"]), int(r["pc_with"]), int(r["without"]), int(r["without_shadow_total"]), int(r["pc_without"]),
					d_m, d_ms, d_pc, int(r.get("blocks_live", 0)), cats_line(r["by_cat"])])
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
