extends SceneTree
## Top-down plan pictures of the valley's outlying settlements (docs/slice/b1/SETTLEMENTS.md), for judging layouts
## without a GPU, and a text summary with each one's form signature:
##
##   godot --headless --path game --script res://world/settlement/tools/dump_settlements.gd -- out=/abs/dir \
##       [seed=1] [m=0.25] [span=220] [settlement.density=2] [world.size=tiny] ...
##
## Writes settlement_<hamlet>.png per settlement (span x span metres round its centre, m metres per pixel) and
## valley.png (the whole plan, 4 m per pixel). Colours: ground shaded by the design height (contour every 1 m),
## road carriageways dark brown, river blue, the hamlet's level disc outlined, pads tinted by their ground
## (light: lanes and paths, sand: yards and squares), building footprints (work orange, inn red, home cream) with
## their door as a black dot, props green dots, lamps yellow dots, fields hatched, site centres white crosses.

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const D := preload("res://world/region/region_design.gd")
const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")

var design: RegionDesign


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	var overrides := {}
	for a: String in OS.get_cmdline_user_args():
		var eq := a.find("=")
		if eq <= 0:
			continue
		var key := a.substr(0, eq)
		var val := a.substr(eq + 1)
		if key.contains("."):
			overrides[key] = val.to_float() if val.is_valid_float() else val
		else:
			args[key] = val
	var out_dir := String(args.get("out", ""))
	if out_dir == "":
		print("dump_settlements: out=<absolute directory> is required")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	var seed_v := String(args.get("seed", "1")).to_int()
	var m := String(args.get("m", "0.25")).to_float()
	var span := String(args.get("span", "220")).to_float()
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(seed_v)
	design = RegionDesign.new()
	var sk := {}
	for k: String in overrides:
		if k.begins_with("settlement."):
			sk[k.substr(11)] = overrides[k]
	design.settlement_knobs = sk
	var t0 := Time.get_ticks_msec()
	design.setup(bel, seed_v, D.make_plan(seed_v, [], 0, overrides), true)
	print("seed %d: design setup %d ms, %d sites, %d settlements" % [seed_v, Time.get_ticks_msec() - t0, design.sites.size(), design.settlement_recs.size()])
	for rec: Dictionary in design.settlement_recs:
		_summary(rec)
		_picture(rec, out_dir.path_join("settlement_%s.png" % String(rec["hamlet_id"])), m, span)
	_valley(out_dir.path_join("valley.png"))
	var recs := design.settlement_recs
	for i in recs.size():
		for j in range(i + 1, recs.size()):
			print("form distance %s / %s: %.2f" % [recs[i]["hamlet_id"], recs[j]["hamlet_id"], SettlementPlanner.form_distance(recs[i]["signature"], recs[j]["signature"])])
	quit(0)


func _summary(rec: Dictionary) -> void:
	var c: Vector2 = rec["pos"]
	print("%s (%s) at (%.0f, %.0f) r %.0f: %s, %s, wealth %d, trade %s, centre %s, pattern %s, %d buildings, %d sites (reach %.0f m), %d lamps, %d fields" % [
		rec["hamlet_id"], rec["name"], c.x, c.y, float(rec["radius"]), rec["culture"], rec["biome"], int(rec["wealth"]),
		rec["trade"], rec["centre"], rec["pattern"], (rec["buildings"] as Array).size(), (rec["sites"] as Array).size(),
		float(rec["max_reach"]), (rec["lamps"] as Array).size(), (rec["fields"] as Array).size()])
	print("    fit %s" % str(rec["fit"]))
	print("    signature %s" % str(rec["signature"]))
	var types := {}
	for b: Dictionary in rec["buildings"]:
		types[b["role"] + ":" + b["type"]] = int(types.get(b["role"] + ":" + b["type"], 0)) + 1
	print("    buildings %s; plots refused %s" % [str(types), str(rec.get("misses", {}))])
	if rec.has("tier"):
		var by_d := {}
		for b2: Dictionary in rec["buildings"]:
			by_d[String(b2.get("district", "-"))] = int(by_d.get(String(b2.get("district", "-")), 0)) + 1
		var wt := {}
		for w: Dictionary in rec.get("walls", []):
			var wk := String(w["type"]) + (" gate" if bool(w["gate"]) else "")
			wt[wk] = int(wt.get(wk, 0)) + 1
		var keys := {}
		var parts_n := 0
		for st9: Dictionary in design.sites:
			if String(st9.get("settlement", "")) == String(rec["id"]):
				for p9: Dictionary in st9["parts"]:
					if String(p9["kind"]) == "structure":
						keys[CraftJob.key_of(p9)] = true
						parts_n += 1
		print("    TOWN tier %s layout %s net %s streets %d; districts %s; walls %s; %d structures, %d prefabs to grow" % [rec["tier"], rec["layout"], rec["net"],
			(rec["streets"] as Array).size(), str(by_d), str(wt), parts_n, keys.size()])


func _shade(h: float, base: Color) -> Color:
	var f := 0.55 + 0.45 * clampf((h + 10.0) / 90.0, 0.0, 1.0)
	var c := base * f
	var frac: float = h - floor(h)
	if frac < 0.06:
		c = c.darkened(0.12)
	c.a = 1.0
	return c


func _picture(rec: Dictionary, path: String, m: float, span: float) -> void:
	var c: Vector2 = rec["pos"]
	var x0 := c.x - span * 0.5
	var z0 := c.y - span * 0.5
	var n := int(span / m)
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	var pads: PackedFloat64Array = design.site_pads
	# Pads by 8 m cell of the picture (a town has thousands: each pixel tests only its cell's), kept in order.
	var cells := {}
	for p0 in range(0, pads.size(), 8):
		var rr0 := maxf(pads[p0 + 2], maxf(pads[p0 + 5], pads[p0 + 6]))
		for cx0 in range(int(floor((pads[p0] - rr0 - x0) / 8.0)), int(floor((pads[p0] + rr0 - x0) / 8.0)) + 1):
			for cz0 in range(int(floor((pads[p0 + 1] - rr0 - z0) / 8.0)), int(floor((pads[p0 + 1] + rr0 - z0) / 8.0)) + 1):
				var ck := Vector2i(cx0, cz0)
				if not cells.has(ck):
					cells[ck] = PackedInt32Array()
				var arr: PackedInt32Array = cells[ck]
				arr.append(p0)
				cells[ck] = arr
	for j in n:
		for i in n:
			var x := x0 + (float(i) + 0.5) * m
			var z := z0 + (float(j) + 0.5) * m
			var h := design.sample_height(x, z)
			var col := _shade(h, Color(0.45, 0.62, 0.35))
			design._road(x, z, o)
			if o[RegionDesign.O_ROAD] < 0.0:
				col = Color(0.36, 0.27, 0.18)
			var ri := design._query_river_info(x, z)
			if ri.x < 0.0:
				col = Color(0.2, 0.35, 0.7)
			# The site pads (last one wins, as in the cell pass).
			for p: int in cells.get(Vector2i(int(floor((x - x0) / 8.0)), int(floor((z - z0) / 8.0))), PackedInt32Array()):
				var dx := x - pads[p]
				var dz := z - pads[p + 1]
				var inside := false
				if pads[p + 5] > 0.0:
					inside = absf(dx) <= pads[p + 5] and absf(dz) <= pads[p + 6]
				else:
					inside = dx * dx + dz * dz <= pads[p + 2] * pads[p + 2]
				if inside:
					var mat := int(pads[p + 4])
					if mat == F.Mat.DIRT:
						col = Color(0.62, 0.5, 0.36)
					elif mat == F.Mat.YARD or mat == F.Mat.GRAVEL:
						col = Color(0.74, 0.68, 0.52)
					elif mat == F.Mat.COBBLE or mat == F.Mat.FLAG:
						col = Color(0.62, 0.62, 0.6)
					elif mat < 0:
						col = col.lightened(0.08)
			img.set_pixel(i, j, col)
	var px := func(v: Vector2) -> Vector2i: return Vector2i(int((v.x - x0) / m), int((v.y - z0) / m))
	# The hamlet's level disc.
	var rr := float(rec["radius"])
	for k in 720:
		var a := float(k) / 720.0 * TAU
		_dot(img, px.call(c + Vector2(cos(a), sin(a)) * rr), Color(1, 1, 1), 0)
	for fr: Rect2 in rec["fields"]:
		_rect(img, px.call(fr.position), px.call(fr.end), Color(0.8, 0.72, 0.3), true)
	for b: Dictionary in rec["buildings"]:
		var wh: Vector2 = b["half"]
		var bp: Vector2 = b["pos"]
		var col2 := Color(0.95, 0.9, 0.78)
		if String(b["role"]) == "work":
			col2 = Color(0.95, 0.55, 0.2)
		elif String(b["role"]) == "inn":
			col2 = Color(0.85, 0.2, 0.2)
		_rect(img, px.call(bp - wh), px.call(bp + wh), col2, false)
		if b.has("district"):
			# the district as a frame round the plot: market gold, craft brown, noble purple, temple white, slum grey,
			# docks blue, garrison red, palace magenta, anything else cyan
			var dc: Color = {"market": Color(0.95, 0.8, 0.1), "craft": Color(0.5, 0.3, 0.1), "noble": Color(0.55, 0.2, 0.75),
				"temple": Color(1, 1, 1), "slum": Color(0.35, 0.35, 0.35), "docks": Color(0.1, 0.4, 0.9), "garrison": Color(0.8, 0.1, 0.1),
				"palace": Color(0.9, 0.1, 0.7)}.get(String(b["district"]), Color(0.1, 0.8, 0.8))
			var g := Vector2(1.0, 1.0)
			_frame(img, px.call(bp - wh.abs() - g), px.call(bp + wh.abs() + g), dc)
		_dot(img, px.call(b["door"]), Color(0, 0, 0), 2)
	for w2: Dictionary in rec.get("walls", []):
		var whh: Vector2 = w2["half"]
		_rect(img, px.call((w2["pos"] as Vector2) - whh), px.call((w2["pos"] as Vector2) + whh),
			Color(0.6, 0.25, 0.15) if bool(w2["gate"]) else (Color(0.2, 0.2, 0.22) if String(w2["type"]) != "wall_tower" else Color(0.1, 0.1, 0.1)), false)
	for ds: Dictionary in rec.get("districts", []):
		var ap: Vector2i = px.call(ds["anchor"])
		for d2 in range(-10, 11):
			_dot(img, ap + Vector2i(d2, d2), Color(1, 0.2, 0.6), 1)
			_dot(img, ap + Vector2i(d2, -d2), Color(1, 0.2, 0.6), 1)
	for st: Dictionary in design.sites:
		if String(st.get("settlement", "")) != String(rec["id"]):
			continue
		for p2: Dictionary in st["parts"]:
			if String(p2["kind"]) == "prop":
				_dot(img, px.call(p2["pos"]), Color(1, 0.9, 0.2) if String(p2["type"]) == "lamp_post" else Color(0.1, 0.45, 0.1), 2)
			elif not String(p2["id"]).contains("_b"):
				_dot(img, px.call(p2["pos"]), Color(0.5, 0.1, 0.5), 4)
		var sc: Vector2i = px.call(st["pos"])
		for d in range(-6, 7):
			_dot(img, sc + Vector2i(d, 0), Color(1, 1, 1), 0)
			_dot(img, sc + Vector2i(0, d), Color(1, 1, 1), 0)
	img.save_png(path)


func _frame(img: Image, a: Vector2i, b: Vector2i, col: Color) -> void:
	for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		_dot(img, Vector2i(x, a.y), col, 0)
		_dot(img, Vector2i(x, b.y), col, 0)
	for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		_dot(img, Vector2i(a.x, y), col, 0)
		_dot(img, Vector2i(b.x, y), col, 0)


func _dot(img: Image, p: Vector2i, col: Color, r: int) -> void:
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := p + Vector2i(dx, dz)
			if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
				img.set_pixelv(q, col)


func _rect(img: Image, a: Vector2i, b: Vector2i, col: Color, hatch: bool) -> void:
	for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var edge := x == a.x or x == b.x or y == a.y or y == b.y
			if hatch:
				if edge or (x + y) % 8 == 0:
					img.set_pixel(x, y, col)
			else:
				img.set_pixel(x, y, Color(0.15, 0.1, 0.05) if edge else col)


func _valley(path: String) -> void:
	var e := design.ext
	var m := 4.0
	var n := int(e * 2.0 / m)
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	for j in n:
		for i in n:
			var x := -e + (float(i) + 0.5) * m
			var z := -e + (float(j) + 0.5) * m
			var col := _shade(design.sample_height(x, z) * 0.25, Color(0.45, 0.62, 0.35))
			design._road(x, z, o)
			if o[RegionDesign.O_ROAD] < 0.5:
				col = Color(0.36, 0.27, 0.18)
			if design._query_river_info(x, z).x < 0.0:
				col = Color(0.2, 0.35, 0.7)
			if absf(x) < 256.0 and absf(z) < 256.0 and (absf(absf(x) - 255.0) < m or absf(absf(z) - 255.0) < m):
				col = Color(1, 1, 1)
			img.set_pixel(i, j, col)
	for st: Dictionary in design.sites:
		for p: Dictionary in st["parts"]:
			var q := Vector2i(int(((p["pos"] as Vector2).x + e) / m), int(((p["pos"] as Vector2).y + e) / m))
			_dot(img, q, Color(0.95, 0.55, 0.2) if String(p["kind"]) == "structure" else Color(0.1, 0.4, 0.1), 1)
	for s2: Dictionary in design.plan.get("sites", []):
		var q2 := Vector2i(int(((s2["pos"] as Vector2).x + e) / m), int(((s2["pos"] as Vector2).y + e) / m))
		_dot(img, q2, Color(0.5, 0.0, 0.0), 3)
	img.save_png(path)
