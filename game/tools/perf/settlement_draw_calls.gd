extends SceneTree
## Draw calls of every plan settlement's views with the region on, by source, calculated headless (no GPU), before
## and after the far country's draw-call work (docs/slice/b1/DRAW_CALLS.md section 10). It stands where the perf
## lane's census stands (tools/perf/settlement_census.gd walks settlement_photos.gd's views) and counts what the
## renderer would draw, by the census's sources, with the sun's cascades as the renderer culls them.
##   godot --headless --path game --script res://tools/perf/settlement_draw_calls.gd [-- configs=before,after]
##       [only=hamlet_1] [extra=0] [fixed=0]
## extra=0 leaves out the four compass views at each centre; fixed=0 the views of DRAW_CALLS.md section 6.
## DRAW_CALL_JSON=<path> also writes every row as JSON. Seed 1, the plan's settlements, High (4 splits to 150 m).
##
## Cameras, as settlement_photos.gd places its free camera: an eye 1.7 m over the ground at the view's point, looking
## at the target 2 m over its ground; vertical FOV 62, 16:9, near 0.05, far 1200 (the census's). Each view is also
## counted with the player camera's far plane, 1900 m (GraphicsQuality.VIEW_FAR_M, High). The views of DRAW_CALLS.md
## are counted with that far plane too (they were taken at 400 m before the game's far plane grew).

const DC := preload("res://tools/perf/draw_call_count.gd")
const Report := preload("res://tools/perf/draw_call_report.gd")

const BUDGET := 350
const EYE_M := 1.7
const FOV := 62.0
const ASPECT := 16.0 / 9.0
const NEAR := 0.05
const FAR_CENSUS := 1200.0
const FAR_GAME := 1900.0
const SHADOW_MAX_M := 150.0          # GraphicsQuality High: SHADOW_PARALLEL_4_SPLITS to 150 m
const SHADOW_SPLITS := [0.1, 0.2, 0.5]   # AtmosphereRig's sun keeps DirectionalLight3D's default splits
const HOURS: Array[int] = [12, 21]
const SEASON_BIAS := 2.0             # AtmosphereRig._season_elev_bias("Spring"): a new journey starts in spring

## A configuration: the pager's switches for the far country (RegionPager): "before" is the far country as it was
## (eef96e2f), "after" as it stands.
const SWITCHES: Array[String] = ["far_tree_parent", "one_ground", "far_shadows", "merge_bridges"]
const CONFIGS := {
	"before": {"far_tree_parent": false, "one_ground": false, "far_shadows": false, "merge_bridges": false},
	"after": {"far_tree_parent": true, "one_ground": true, "far_shadows": true, "merge_bridges": true},
}


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var which: Array[String] = ["before", "after"]
	var only := ""
	var extra := true
	var fixed := true
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("configs="):
			which.clear()
			for c: String in a.get_slice("=", 1).split(","):
				if CONFIGS.has(c):
					which.append(c)
		elif a.begins_with("only="):
			only = a.get_slice("=", 1)
		elif a == "extra=0":
			extra = false
		elif a == "fixed=0":
			fixed = false
	var sv := Views.new(self)
	var out := {}
	for c: String in which:
		out[c] = await sv.run_config(c, only, extra, fixed)
	sv.print_table(out, which)
	var jp := OS.get_environment("DRAW_CALL_JSON")
	if jp != "":
		var f := FileAccess.open(jp, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(out, " ", false))
			f.close()
	quit()


class Views extends RefCounted:
	var tree: SceneTree
	var r: RefCounted = null          # draw_call_report.gd's Runner: builds the valley, stands the pager, collects

	func _init(p_tree: SceneTree) -> void:
		tree = p_tree

	## The sun of AtmosphereRig at `hour` (its key light: the sun by day, the moon 12 degrees up by night), clear weather.
	static func sun_basis(hour: float) -> Basis:
		var day_arc := clampf(sin(clampf((hour - 5.5) / 13.5, 0.0, 1.0) * PI), 0.0, 1.0)
		var night_t := AtmosphereRig.night_factor_for_hour(hour)
		var elev := lerpf(clampf(5.0 + day_arc * (51.0 + SEASON_BIAS), 5.0, 66.0), 12.0, night_t)
		var yaw := lerpf(AtmosphereRig.SUN_YAW_DAWN_DEG, AtmosphereRig.SUN_YAW_DUSK_DEG, clampf((hour - 6.0) / 13.0, 0.0, 1.0))
		if hour > 19.0 or hour < 6.0:
			var nh := (hour - 19.0) if hour > 19.0 else (hour + 5.0)
			yaw = lerpf(AtmosphereRig.SUN_YAW_DUSK_DEG, AtmosphereRig.SUN_YAW_DAWN_DEG, smoothstep(0.0, 11.0, nh))
		return Basis.from_euler(Vector3(deg_to_rad(-elev), deg_to_rad(yaw), 0.0))


	func say(s: String) -> void:
		print(s)

	## Builds the valley (seed 1, region on, visuals) with the configuration's switches and counts every view.
	func run_config(cname: String, only: String, extra: bool, fixed: bool) -> Dictionary:
		var cfg: Dictionary = CONFIGS[cname]
		r = Report.Runner.new(tree)
		r.set(&"quiet", true)
		await r.call(&"build", {"region": true, "page256": true, "under": true})
		var vw: ValleyWorld = r.get(&"vw")
		var rg := vw.region
		for sw: String in SWITCHES:
			rg.set(sw, bool(cfg[sw]))
		# The overworld's own distance rules follow the camera as in the game (ValleyWorld gives it the local cameras):
		# its shadows by distance and, with the region on, Belorgard seen from another page only within 416 m
		# (VoxelOverworld._cull_from_outside). The report's Runner leaves it without a focus.
		var rr: RefCounted = r
		vw.overworld.focus_fn = func() -> Array[Vector3]: return [rr.get(&"at")] as Array[Vector3]
		say("settlement_draw_calls: config %s %s" % [cname, str(cfg)])
		var rows: Array = []
		for v: Dictionary in views(rg.design.settlement_recs, only, extra):
			rows.append(await count_view(v))
		if fixed and only == "":
			var fv: Array = r.call(&"fixed_views")
			for v2: Dictionary in fv:
				var at: Vector2 = v2["at"]
				var d: Vector2 = v2["dir"]
				rows.append(await count_view({"name": String(v2["name"]), "at": at, "look": at + d * 50.0, "level": true, "place": String(v2["group"])}))
		var vwn: Node = r.get(&"vw")
		vwn.queue_free()
		await tree.process_frame
		await tree.process_frame
		return {"config": cfg, "rows": rows}

	## The views of every settlement: settlement_photos.gd's (entrance, square, inn) and the four compass views from
	## its centre, each {name, at, look, place}.
	static func views(recs: Array, only: String, extra: bool) -> Array:
		var out: Array = []
		for rec: Dictionary in recs:
			var hid := String(rec["hamlet_id"])
			if only != "" and hid != only:
				continue
			var nm := hid if String(rec.get("name", "")) == "" else "%s %s" % [hid, String(rec["name"])]
			var c: Vector2 = rec["pos"]
			var arr: Vector2 = rec["arrival"]
			var to_c := (c - arr).normalized()
			out.append({"name": nm + " a_entrance", "at": arr, "look": c, "place": nm})
			var inn := {}
			var mark := {}
			for b: Dictionary in rec["buildings"]:
				if String(b["role"]) == "inn" and inn.is_empty():
					inn = b
				elif String(b["role"]) == "landmark" and mark.is_empty():
					mark = b
			var look_m: Vector2 = (mark["pos"] as Vector2) if not mark.is_empty() else c + to_c * 20.0
			out.append({"name": nm + " b_square", "at": c - (look_m - c).normalized() * 6.0, "look": look_m, "place": nm})
			if not inn.is_empty():
				var dv: Vector2 = inn["door"]
				var od := (dv - (inn["pos"] as Vector2)).normalized()
				out.append({"name": nm + " c_inn", "at": dv + od * 9.0, "look": dv, "place": nm})
			if extra:
				for k: Array in [["N (-z)", Vector2(0, -1)], ["E (+x)", Vector2(1, 0)], ["S (+z)", Vector2(0, 1)], ["W (-x)", Vector2(-1, 0)]]:
					out.append({"name": "%s centre looking %s" % [nm, k[0]], "at": c, "look": c + (k[1] as Vector2) * 50.0, "level": true, "place": nm})
		return out

	## The camera of a view for a far plane: settlement_photos' look_at the target 2 m over its ground, or level.
	func cam_of(v: Dictionary, far: float) -> Dictionary:
		var vw: ValleyWorld = r.get(&"vw")
		var at: Vector2 = v["at"]
		var lk: Vector2 = v["look"]
		var eye := Vector3(at.x, vw.ground_y_at(at.x, at.y) + EYE_M, at.y)
		var tgt := Vector3(lk.x, vw.ground_y_at(lk.x, lk.y) + 2.0, lk.y)
		if bool(v.get("level", false)):
			tgt.y = eye.y
		var b := Basis.looking_at(tgt - eye, Vector3.UP)
		return DC.camera(eye, b, FOV, ASPECT, NEAR, far)

	## Stands the pager at the view (every block within its load distance live, quads and far ground in, every site of
	## a live block live), then counts at both far planes and both hours.
	func count_view(v: Dictionary) -> Dictionary:
		var vw: ValleyWorld = r.get(&"vw")
		var cam := cam_of(v, FAR_CENSUS)
		await r.call(&"stand", cam["pos"])
		await sites_live(vw.region)
		var t_ow := Time.get_ticks_msec() + 300          # the overworld looks at its focus every 0.25 s
		while Time.get_ticks_msec() < t_ow:
			await tree.process_frame
		r.call(&"collect")
		var dc: RefCounted = r.get(&"dc")
		var row := {"name": v["name"], "place": v["place"], "pos": [snappedf(cam["pos"].x, 0.1), snappedf(cam["pos"].y, 0.1), snappedf(cam["pos"].z, 0.1)],
			"look": [(v["look"] as Vector2).x, (v["look"] as Vector2).y], "level": bool(v.get("level", false))}
		for far: float in [FAR_CENSUS, FAR_GAME]:
			var c := cam_of(v, far)
			var res: Dictionary = dc.call(&"count", c, {"shadows": false})
			row["main_%d" % int(far)] = res["total"]
			row["by_source_%d" % int(far)] = res["by_source"]
			row["by_source_cat_%d" % int(far)] = res["by_source_cat"]
		for h: int in HOURS:
			dc.call(&"set_sun", sun_basis(float(h)), SHADOW_MAX_M, 4, PackedFloat32Array(SHADOW_SPLITS))
			var sh: Dictionary = dc.call(&"count", cam, {})
			row["shadow_%d" % h] = sh["shadow"]
			row["shadow_total_%d" % h] = sh["shadow_total"]
			row["shadow_by_source_%d" % h] = sh["shadow_by_source"]
		var worst := 0
		for far2: float in [FAR_CENSUS, FAR_GAME]:
			for h2: int in HOURS:
				worst = maxi(worst, int(row["main_%d" % int(far2)]) + int(row["shadow_total_%d" % h2]))
		row["worst"] = worst
		say("  %-46s main %3d (1900 m: %3d)  sun %s / %s  worst %3d  %s" % [row["name"], row["main_1200"], row["main_1900"],
			str(row["shadow_total_12"]), str(row["shadow_total_21"]), worst, src_line(row["by_source_1200"] as Dictionary)])
		if OS.get_environment("DRAW_CALL_DETAIL") == "1":
			say("      by source and category %s; sun by source %s" % [str(row["by_source_cat_1200"]), str(row["shadow_by_source_12"])])
		return row

	## Waits until every site of a live block is live and every page's stand-ins are in (at most 120 s).
	func sites_live(rg: RegionPager) -> void:
		var end := Time.get_ticks_msec() + 120000
		while Time.get_ticks_msec() < end:
			var ok := rg.far_sites_ready() and rg._commit.is_empty()
			for run: RegionPager.SiteRun in rg.site_runs:
				if run.block.state == RegionPager.LIVE and run.state != RegionPager.LIVE:
					ok = false
			if ok:
				break
			await tree.process_frame
		await tree.process_frame

	static func src_line(bs: Dictionary) -> String:
		var parts: Array[String] = []
		for s: String in DC.SOURCES:
			if int(bs.get(s, 0)) > 0:
				parts.append("%s %d" % [s, int(bs[s])])
		return ", ".join(parts)

	func print_table(out: Dictionary, which: Array[String]) -> void:
		say("settlement_draw_calls: view | " + " | ".join(which.map(func(c: String) -> String: return c + " worst (main 1200 + sun 12 h)")))
		var first: Array = (out[which[0]] as Dictionary)["rows"]
		for i in first.size():
			var cells: Array[String] = []
			for c: String in which:
				var rw: Dictionary = ((out[c] as Dictionary)["rows"] as Array)[i]
				cells.append("%d (%d + %d)" % [int(rw["worst"]), int(rw["main_1200"]), int(rw["shadow_total_12"])])
			say("settlement_draw_calls: %s | %s" % [String((first[i] as Dictionary)["name"]), " | ".join(cells)])
