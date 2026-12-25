extends SceneTree
## Top-down PNG of a region plan, for judging by eye whether the map reads as a place.
##
##   godot --headless --path game --script res://world/region/tools/dump_region_plan.gd -- \
##       seed=7 out=/abs/path/plan.png [px=500] [chronicle=old_empire] [years=2] [json=1: print the plan as JSON] \
##       [world.size=tiny] [world.climate=cold] [biomes.target_count=8] ...
##   Several at once (one process): seeds=1,2,3 and/or variants="cold:world.climate:cold;tiny:world.size:tiny"
##   write <out>_s<seed>[_<variant>].png.
##
## Any argument whose key has a dot is a New Journey override (schema key = value; numbers are parsed).
## `chronicle=<preset>` takes the hamlets from a real Chronicle of that preset and seed; without it the
## made-up records of RegionPlanInputs.demo_settlements() are used. Colours: biomes by the legend printed to stdout (and drawn as swatches,
## in plan.biomes.ids order, top left), relief as shading, river blue, highroads dark brown, lanes tan, trails
## dotted, bridges white, hamlet pads ochre rings, the hub's basin a grey square, dungeon sites red diamonds.

const RegionPlan := preload("res://world/region/region_plan.gd")
const RegionPlanner := preload("res://world/region/region_planner.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
const RegionPlanValidator := preload("res://world/region/region_plan_validator.gd")

const SWATCHES := [
	Color8(165, 205, 105), Color8(45, 105, 55), Color8(150, 125, 150), Color8(95, 160, 115), Color8(215, 200, 135),
	Color8(200, 225, 150), Color8(120, 140, 70), Color8(205, 150, 100), Color8(236, 236, 236), Color8(100, 130, 130),
	Color8(225, 130, 120), Color8(160, 160, 160), Color8(245, 215, 150), Color8(125, 110, 90), Color8(60, 140, 140),
	Color8(80, 60, 50),
]

var _img: Image
var _px := 500
var _half := 1000.0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := {}
	var base_overrides := {}
	for a: String in OS.get_cmdline_user_args():
		var eq := a.find("=")
		if eq <= 0:
			continue
		var key := a.substr(0, eq)
		var val := a.substr(eq + 1)
		if key.contains("."):
			base_overrides[key] = _parse_value(key, val)
		else:
			args[key] = val
	var out_path := String(args.get("out", ""))
	_px = clampi(String(args.get("px", "500")).to_int(), 64, 2048)
	if out_path == "":
		print("dump_region_plan: out=<absolute .png path> is required")
		quit(2)
		return
	var seeds: Array = []
	for sv: String in String(args.get("seeds", args.get("seed", "1"))).split(",", false):
		seeds.append(sv.to_int())
	# variants=name:key:value,key:value;name2:...  (each adds its overrides to the ones given directly)
	var variants: Array = [["", {}]]
	if args.has("variants"):
		variants = []
		for spec: String in String(args["variants"]).split(";", false):
			var parts := spec.split(":", false, 1)
			var ov := {}
			if parts.size() > 1:
				for kv: String in parts[1].split(",", false):
					var c := kv.find(":")
					if c > 0:
						ov[kv.substr(0, c)] = _parse_value(kv.substr(0, c), kv.substr(c + 1))
			variants.append([parts[0], ov])
	var many := seeds.size() * variants.size() > 1
	var failed := 0
	for seed_v: int in seeds:
		for variant: Array in variants:
			var overrides := base_overrides.duplicate()
			overrides.merge(variant[1], true)
			var path := out_path
			if many:
				path = "%s_s%d%s.png" % [out_path.trim_suffix(".png"), seed_v, ("_" + String(variant[0])) if String(variant[0]) != "" else ""]
			if not _one(seed_v, overrides, path, args):
				failed += 1
	quit(0 if failed == 0 else 1)


static func _parse_value(key: String, val: String) -> Variant:
	if key == "biomes.target_count" and val.is_valid_int():
		return val.to_int()
	if key == "biomes.enabled" and val != "all":
		return Array(val.split("+", false))
	if val.is_valid_float():
		return val.to_float()
	return val


func _one(seed_v: int, overrides: Dictionary, out_path: String, args: Dictionary) -> bool:
	var settlements: Array = RegionPlanInputs.demo_settlements()
	var focus := 0
	if args.has("chronicle"):
		if not ClassDB.class_exists(&"Chronicle"):
			print("dump_region_plan: class Chronicle is not registered")
			return false
		var ch: Object = ClassDB.instantiate(&"Chronicle")
		ch.call(&"set_threads", 2)
		if not ch.call(&"create", DataRoot.preset_path(String(args["chronicle"])), seed_v, DataRoot.schema_path()):
			print("dump_region_plan: Chronicle.create failed: %s" % str(ch.call(&"get_error")))
			return false
		ch.call(&"run_years", String(args.get("years", "2")).to_int())
		settlements = ch.call(&"get_settlements")
		focus = int((settlements[0] as Dictionary)["id"]) if not settlements.is_empty() else 0
	var t0 := Time.get_ticks_msec()
	var inputs := RegionPlanInputs.build(seed_v, settlements, focus, overrides, "?", String(args.get("rev", str(RegionSwitch.NEW_JOURNEYS))).to_int())      # rev=1: the wide country
	var plan := RegionPlanner.plan(inputs)
	if plan.has("error"):
		print("dump_region_plan: %s" % String(plan["error"]))
		return false
	var ms := Time.get_ticks_msec() - t0
	var res := RegionPlanValidator.validate(plan, inputs, {})
	_draw(plan)
	var err := _img.save_png(out_path)
	if args.has("json"):
		print("REGION_PLAN_JSON " + RegionPlan.to_json_text(plan))
	print("REGION_DUMP seed=%d overrides=%s size_m=%d planned_ms=%d digest=%s" % [seed_v, str(overrides), int(plan["bounds"]["size_m"]), ms, String(plan["digest"])])
	print("  valid=%s errors=%s" % [str(res["ok"]), str(res["errors"])])
	print("  stats=%s" % str(plan["stats"]))
	var ids: Array = plan["biomes"]["ids"]
	for b in ids.size():
		var c: Color = SWATCHES[b % SWATCHES.size()]
		print("  biome %d %s share=%.3f rgb=(%d,%d,%d)" % [b, String(ids[b]), float(plan["biomes"]["share"][b]), c.r8, c.g8, c.b8])
	for h: Dictionary in plan["hamlets"]:
		print("  hamlet %s '%s' pos=%s r=%.1f y=%.2f biome=%s settlement=%d" % [String(h["id"]), String(h["name"]), str(h["pos"]),
				float(h["radius_m"]), float(h["ground_y"]), String(h["biome"]), int(h["settlement_id"])])
	for r: Dictionary in plan["roads"]:
		if not bool(r["basin"]):
			print("  road %s %s %s -> %s %.0f m bridges=%s" % [String(r["id"]), String(r["kind"]), String(r["from"]), String(r["to"]), float(r["length_m"]), str(r["bridges"])])
	for s: Dictionary in plan["sites"]:
		print("  site %s %s poi=%s pos=%s biome=%s node=%s" % [String(s["id"]), String(s["kind"]), String(s["poi"]), str(s["pos"]), String(s["biome"]), String(s["node"])])
	var sy: PackedFloat32Array = plan["river"]["surface_y"]
	print("  river: %d points, surface %.2f -> %.2f; ground %.1f .. %.1f m" % [sy.size(), float(sy[0]), float(sy[sy.size() - 1]),
			float(plan["elevation"]["min_y"]), float(plan["elevation"]["max_y"])])
	print("  wrote %s (%s)" % [out_path, "ok" if err == OK else "error %d" % err])
	return err == OK


func _to_px(p: Vector2) -> Vector2:
	return Vector2((p.x + _half) / (2.0 * _half) * float(_px - 1), (p.y + _half) / (2.0 * _half) * float(_px - 1))


func _plot(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < _px and y < _px:
		_img.set_pixel(x, y, c)


func _disc(p: Vector2, r: float, c: Color) -> void:
	var ri := int(ceilf(r))
	for dy in range(-ri, ri + 1):
		for dx in range(-ri, ri + 1):
			if float(dx * dx + dy * dy) <= r * r:
				_plot(int(roundf(p.x)) + dx, int(roundf(p.y)) + dy, c)


func _line(a: Vector2, b: Vector2, r: float, c: Color, dotted := false) -> void:
	var steps := maxi(int(ceilf(a.distance_to(b))), 1)
	for s in steps + 1:
		if dotted and (s % 4) >= 2:
			continue
		_disc(a.lerp(b, float(s) / float(steps)), r, c)


func _polyline(pts: PackedVector2Array, r: float, c: Color, dotted := false) -> void:
	for i in range(pts.size() - 1):
		_line(_to_px(pts[i]), _to_px(pts[i + 1]), r, c, dotted)


func _ring(centre: Vector2, radius_px: float, c: Color) -> void:
	var steps := maxi(int(radius_px * 7.0), 16)
	# A circle by its implicit equation, so no sin or cos is needed.
	var ri := int(ceilf(radius_px)) + 1
	for dy in range(-ri, ri + 1):
		for dx in range(-ri, ri + 1):
			var d := sqrt(float(dx * dx + dy * dy))
			if absf(d - radius_px) <= 0.75:
				_plot(int(roundf(centre.x)) + dx, int(roundf(centre.y)) + dy, c)
	if steps < 0:
		return


func _draw(plan: Dictionary) -> void:
	_half = float(plan["bounds"]["half_m"])
	_img = Image.create_empty(_px, _px, false, Image.FORMAT_RGB8)
	var ids: Array = plan["biomes"]["ids"]
	var m_per_px := 2.0 * _half / float(_px - 1)
	# Ground: biome blend, shaded by relief (light from the north-west), a contour line every 10 m.
	for py in _px:
		var z := -_half + float(py) * m_per_px
		for px in _px:
			var x := -_half + float(px) * m_per_px
			var w := RegionPlan.biome_weights_at(plan, x, z)
			var col := Color(0, 0, 0)
			for b in w.size():
				col += (SWATCHES[b % SWATCHES.size()] as Color) * float(w[b])
			var h := RegionPlan.elevation_at(plan, x, z)
			var shade := (RegionPlan.elevation_at(plan, x + 12.0, z + 12.0) - RegionPlan.elevation_at(plan, x - 12.0, z - 12.0)) / 24.0
			var lum := clampf(1.0 - shade * 3.2, 0.5, 1.4)
			var band := 1.0
			if floorf(h / 10.0) != floorf(RegionPlan.elevation_at(plan, x + m_per_px, z) / 10.0) \
					or floorf(h / 10.0) != floorf(RegionPlan.elevation_at(plan, x, z + m_per_px) / 10.0):
				band = 0.82
			col = Color(clampf(col.r * lum * band, 0.0, 1.0), clampf(col.g * lum * band, 0.0, 1.0), clampf(col.b * lum * band, 0.0, 1.0))
			_img.set_pixel(px, py, col)
	# Basin square and its skirt.
	var bh := float(plan["basin"]["half_m"])
	for edge: float in [bh, bh + float(plan["basin"]["skirt_m"])]:
		var grey := Color8(70, 70, 70) if edge == bh else Color8(120, 120, 120)
		var c := [Vector2(-edge, -edge), Vector2(edge, -edge), Vector2(edge, edge), Vector2(-edge, edge), Vector2(-edge, -edge)]
		for i in 4:
			_line(_to_px(c[i]), _to_px(c[i + 1]), 0.4, grey, edge != bh)
	# River, width to scale (at least a pixel).
	var rp: PackedVector2Array = plan["river"]["points"]
	var rw: PackedFloat32Array = plan["river"]["half_width"]
	for i in range(rp.size() - 1):
		_line(_to_px(rp[i]), _to_px(rp[i + 1]), maxf(float(rw[i]) / m_per_px, 1.0), Color8(40, 90, 200))
	# Roads.
	var road_kinds: Dictionary = {}
	for r: Dictionary in plan["roads"]:
		var kind := String(r["kind"])
		if not road_kinds.has(kind):
			road_kinds[kind] = road_kinds.size()
	for r: Dictionary in plan["roads"]:
		var hwid := float(r["half_width"])
		var col := Color8(70, 45, 25) if hwid >= 3.0 else (Color8(150, 105, 60) if hwid >= 2.0 else Color8(110, 70, 50))
		_polyline(r["points"], 1.1 if hwid >= 3.0 else 0.7, col, hwid < 2.0)
	for b: Dictionary in plan["bridges"]:
		var pos: Vector2 = b["pos"]
		var dir: Vector2 = b["dir"]
		var hl := float(b["length_m"]) * 0.5
		_line(_to_px(pos - dir * hl), _to_px(pos + dir * hl), 1.3, Color8(250, 250, 250))
	# Hamlets, nodes, sites.
	for h: Dictionary in plan["hamlets"]:
		var c := _to_px(h["pos"])
		_ring(c, float(h["radius_m"]) / m_per_px, Color8(235, 180, 40))
		_disc(c, 2.0, Color8(250, 220, 60) if not bool(h["hub"]) else Color8(255, 255, 255))
	for nd: Dictionary in plan["nodes"]:
		if String(nd["id"]).begins_with("junction") or String(nd["id"]).begins_with("edge"):
			_disc(_to_px(nd["pos"]), 1.2, Color8(20, 20, 20))
	for s: Dictionary in plan["sites"]:
		var c := _to_px(s["pos"])
		for d in range(-4, 5):
			var wdt := 4 - absi(d)
			for e in range(-wdt, wdt + 1):
				_plot(int(c.x) + e, int(c.y) + d, Color8(215, 30, 30))
	# Legend swatches, ids order.
	for b in ids.size():
		for dy in 10:
			for dx in 10:
				_plot(4 + b * 12 + dx, 4 + dy, SWATCHES[b % SWATCHES.size()])
