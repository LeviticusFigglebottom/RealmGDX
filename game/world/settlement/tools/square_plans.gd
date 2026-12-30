extends SceneTree
## Squares from above, close: the middle of each outlying place of a few worlds, its ground by material, its houses with their doors,
## its things by kind; with `before=1` the same places with the squares of an older country beside them. Headless:
##   godot --headless --path game --script res://world/settlement/tools/square_plans.gd -- out=/abs/dir [seeds=1,2,3,4] [tiers=0,1,2,3] [span=76] [before=1] [folk=hearthfolk,clanfolk]
## With `journey=1` (REALM_REGION=1) the country of a journey begun with that seed: its people, trades and names, as he who plays it meets them.
## `parish=1`: a village with its outlying hamlets in one picture, half a metre to the pixel; its core close beside it.
## `flat=1`: no pictures. Prints a line for each: SQUARE seed place tier people form, how much of its rim is fronted, its things, its faults.

const D := preload("res://world/region/region_design.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")
static var M := 0.125                              # metres of a pixel
const THINGS := {"market_stall": Color(0.85, 0.2, 0.15), "village_well": Color(0.1, 0.4, 0.95), "roadside_well": Color(0.1, 0.4, 0.95), "market_fountain": Color(0.1, 0.4, 0.95),
	"water_trough": Color(0.35, 0.7, 1.0), "bench": Color(0.45, 0.2, 0.05), "notice_board": Color(1.0, 0.9, 0.1), "tree_ring": Color(0.05, 0.35, 0.05),
	"market_cross": Color(0.55, 0.1, 0.6), "roadside_campfire": Color(1.0, 0.5, 0.0)}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var out := String(args["out"])
	DirAccess.make_dir_recursive_absolute(out)
	var tiers: Array = Array(String(args.get("tiers", "0,1,2,3")).split(",", false)).map(func(t: String) -> int: return int(t))
	SettlementPlanner.tool_tiers = tiers
	Quarter.tool_on = args.has("quarters")
	SettlementPlanner.tool_facts = Array(String(args.get("folk", "")).split(",", false)).map(func(c: String) -> Dictionary: return {"culture": c})
	var kinds := {}
	for sv: String in String(args.get("seeds", "1,2,3,4")).split(",", false):
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(int(sv))
		for old: bool in ([true, false] if args.has("before") else [false]):
			MarketPlace.tool_off = old
			var d := JourneyCountry.lay(int(sv), String(args.get("preset", "old_empire"))) if args.has("journey") else D.new()
			var plan := D.make_plan(int(sv), [], 0, {}) if not args.has("journey") else d.plan
			var k := 0
			for h: Dictionary in plan["hamlets"]:
				if String(h["id"]) != "hub" and k < tiers.size():
					h["tier"] = tiers[k]
					k += 1
			if not args.has("journey"):
				d.setup(bel, int(sv), plan, true)
			if args.has("journey"):                    # what the Chronicle says of each, and what its ground is worth to every trade
				var trades: Array = SettlementPlanner.rules_of(d)["trades"]
				for pf: Dictionary in SettlementPlanner.profiles(d, d.settlement_facts, d.settlement_knobs):
					var hm: Dictionary = pf["hamlet"]
					var worth := {}
					for t in trades.size():
						worth[trades[t]["id"]] = snappedf(float(pf["scores"][t]), 0.01)
					print("PLACE %s %s souls %d tier %d wealth %d people %s land %s, lives by %s | fit %s | worth %s" % [sv, hm["id"], int(hm.get("population", 0)), int(hm.get("tier", 0)), int(pf["wealth"]), pf["culture"], hm.get("biome", ""), pf["trade"], pf["fit"], worth])
			for rec: Dictionary in d.settlement_recs:
				var pcs: Array = rec["centre_pieces"]
				var faults: Array = SettlementAudit.faults(d, rec).filter(func(f: String) -> bool: return f.contains("square") or f.contains("quarter") or f.contains("door"))
				print("SQUARE %s %s %-7s %-11s %-9s %s fronted %.2f | %s | misses %s | %s" % [sv, rec["hamlet_id"], rec["tier"], rec["culture"], (rec["space"]["form"] if rec.has("space") else "before"),
					(rec["square"] as Rect2).size.snappedf(1.0), MarketPlace.fronted(rec) if rec.has("space") else 0.0, pcs.map(func(p: Dictionary) -> String: return "%s:%s" % [p["type"], p.get("by", "")]), rec["misses"], faults])
				for q0: Dictionary in rec.get("quarters", []):
					kinds[q0["kind"]] = int(kinds.get(q0["kind"], 0)) + 1
					print("QUARTER %s %s %s lies %s, trade %s, %d roads, %s; houses %s" % [sv, rec["hamlet_id"], q0["kind"], q0["lies"], rec["trade"], SettlementPlanner.road_arms(d, {"id": rec["hamlet_id"], "node": rec["hamlet_id"]}).size(),
						"open" if q0["open"] != Vector2.ZERO else "closed", (rec["buildings"] as Array).map(func(b0: Dictionary) -> String: return "%s>%s" % [b0["type"], b0["model"]])])
					if q0["open"] != Vector2.ZERO or q0["lies"] == "climb":
						var li := VillageShape.lie(d, rec["pos"])
						print("   lie: water %.0f slope %.3f knoll %.1f" % [li["water"], li["slope"], li["knoll"]])
				if args.has("flat"):
					continue
				if args.has("parish"):
					if String(rec.get("of", "")) != "":
						continue                                 # drawn with its village
					var parts: Array = d.settlement_recs.filter(func(o1: Dictionary) -> bool: return o1 == rec or String(o1.get("of", "")) == String(rec["hamlet_id"]))
					var box := Rect2(rec["pos"], Vector2.ZERO)
					for o2: Dictionary in parts:
						box = box.expand(o2["pos"])
						var hq: Dictionary = (o2.get("quarters", [{}]) as Array)[0] if not (o2.get("quarters", []) as Array).is_empty() else {}
						var hm2: Dictionary = (d.plan["hamlets"] as Array).filter(func(h2: Dictionary) -> bool: return String(h2["id"]) == String(o2["hamlet_id"]))[0]
						print("PART %s %s '%s' of %s|%s|%s|%d souls|%d houses|lives by %s|lies %s|common %s|%.0f m off" % [sv, o2["hamlet_id"], o2.get("name", ""), o2.get("of", "-"), o2["tier"], hq.get("kind", "no quarter"), int(hm2["population"]),
							(o2["buildings"] as Array).size(), o2["trade"], hq.get("lies", ""), (hq.get("common", {}) as Dictionary).get("type", ""), (o2["pos"] as Vector2).distance_to(rec["pos"])])
					M = 0.5
					_picture(d, rec, out.path_join("parish_s%s_%s.png" % [sv, rec["hamlet_id"]]), maxf(box.size.x, box.size.y) + 130.0, parts, box.get_center())
					M = 0.125
				_picture(d, rec, out.path_join("sq_s%s_%s_%s_%s.png" % [sv, rec["hamlet_id"], rec["tier"], "before" if old else "after"]), String(args.get("span", "76")).to_float())
	print("KINDS %s: %s" % [args.get("preset", "old_empire") if args.has("journey") else "demo", kinds])
	print("SQUARE_PLANS: done")
	quit()


func _picture(d: RegionDesign, rec: Dictionary, path: String, span: float, parts: Array = [], mid := Vector2.INF) -> void:
	var c: Vector2 = rec["pos"]
	if not (rec.get("quarters", []) as Array).is_empty():
		c = SettlementCity.poly_mid(rec["quarters"][0]["edge"])
	if mid.is_finite():
		c = mid
	var o0 := c - Vector2(span, span) * 0.5
	var n := int(span / M)
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	var pads: PackedFloat64Array = d.site_pads
	for j in n:
		for i in n:
			var p := o0 + (Vector2(i, j) + Vector2(0.5, 0.5)) * M
			var col := Color(0.42, 0.58, 0.32)
			if (i & 1) == 0 and (j & 1) == 0:
				d._road(p.x, p.y, o)
				if o[RegionDesign.O_ROAD] < 0.0:
					col = Color(0.45, 0.34, 0.24)
				elif VillageShape.water_m(d, p) < 0.0 or d.water_at(p.x, p.y) > d.sample_height(p.x, p.y):
					col = Color(0.25, 0.45, 0.75)
			elif i > 0 and j > 0:
				img.set_pixel(i, j, img.get_pixel(i & ~1, j & ~1))
				continue
			img.set_pixel(i, j, col)
	const COLS := {F.Mat.DIRT: Color(0.58, 0.46, 0.33), F.Mat.GRAVEL: Color(0.72, 0.68, 0.58), F.Mat.COBBLE: Color(0.60, 0.58, 0.56), F.Mat.FLAG: Color(0.78, 0.78, 0.76),
		F.Mat.YARD: Color(0.66, 0.55, 0.4), F.Mat.SAND: Color(0.85, 0.78, 0.55), F.Mat.SOIL: Color(0.35, 0.25, 0.18), F.Mat.STUBBLE: Color(0.75, 0.65, 0.3)}
	for q in range(0, pads.size(), 8):
		var at := Vector2(pads[q], pads[q + 1])
		if maxf(absf(at.x - c.x), absf(at.y - c.y)) > span * 0.5 + 14.0:
			continue
		var h := Vector2(pads[q + 5], pads[q + 6]) if pads[q + 5] > 0.0 else Vector2(pads[q + 2], pads[q + 2])
		var mat := int(pads[q + 4])
		if pads[q + 4] < 0.0:
			continue
		var col2: Color = COLS.get(mat, Color(0.5, 0.5, 0.5))
		for j2 in range(maxi(int((at.y - h.y - o0.y) / M), 0), mini(int((at.y + h.y - o0.y) / M), n - 1) + 1):
			for i2 in range(maxi(int((at.x - h.x - o0.x) / M), 0), mini(int((at.x + h.x - o0.x) / M), n - 1) + 1):
				if pads[q + 5] > 0.0 or (o0 + Vector2(i2, j2) * M).distance_to(at) <= pads[q + 2]:
					img.set_pixel(i2, j2, col2)
	for one: Dictionary in ([rec] if parts.is_empty() else parts):
		_place(img, d, one, o0)
	img.save_png(path)


## One place upon the picture.
func _place(img: Image, d: RegionDesign, rec: Dictionary, o0: Vector2) -> void:
	for qr: Dictionary in rec.get("quarters", []):          # a quarter's plots, and the line round it
		var lines: Array = (qr["plots"] as Array).map(func(pl: Dictionary) -> PackedVector2Array: return pl["poly"])
		for q3: PackedVector2Array in lines + [qr["edge"]]:
			var hedge: bool = q3 == qr["edge"]
			for k3 in q3.size():
				var a3 := q3[k3]
				var e3 := q3[(k3 + 1) % q3.size()]
				for s3 in int(a3.distance_to(e3) * 4.0):
					_box(img, o0, a3.lerp(e3, float(s3) / (a3.distance_to(e3) * 4.0)), Vector2(0, 1), Vector2(0.2, 0.2) if hedge else Vector2(0.08, 0.08), Color(0.1, 0.3, 0.1) if hedge else Color(0.3, 0.45, 0.22))
	var jt: Dictionary = (rec.get("space", {}) as Dictionary).get("jetty", {})
	if not jt.is_empty():
		_box(img, o0, jt["pos"], jt["dir"], Vector2(jt["half_width"], jt["half_len"]), Color(0.55, 0.42, 0.28))
		var tip: Vector2 = (jt["pos"] as Vector2) + (jt["dir"] as Vector2) * float(jt["half_len"])
		print("   jetty %.1f m long, head %.1f m past the water's edge, %.2f m deep there, boards %.2f m over the water, way %d m" % [float(jt["half_len"]) * 2.0, -VillageShape.water_m(d, tip), jt["deep"], float(jt["deck_y"]) - float(jt["water_y"]), (jt["way"] as PackedVector2Array).size()])
	for b: Dictionary in rec["buildings"]:
		var f := SettlementPlanner.in_world(b, Vector2(0, 1))
		var col3 := Color(0.93, 0.87, 0.74)
		match String(b["role"]):
			"work", "landmark": col3 = Color(0.93, 0.55, 0.25)
			"inn": col3 = Color(0.8, 0.25, 0.3) if not b.has("let") else Color(0.95, 0.72, 0.66)      # a bed to let in somebody's house
		_box(img, o0, b["pos"], f, SettlementPlanner.own_half(b), col3)
		_box(img, o0, (b["door"] as Vector2) - f * 0.3, f, Vector2(0.6, 0.3), Color(0, 0, 0))
	for st: Dictionary in d.sites:
		if String(st.get("settlement", "")) != String(rec["id"]):
			continue
		for p2: Dictionary in st["parts"]:
			if String(p2["kind"]) == "prop" and String(p2.get("of", "")) != "square":
				_box(img, o0, p2["pos"], SettlementPlanner.in_world(p2, Vector2(0, 1)), SettlementAudit.half_of(String(p2["type"]), 0), Color(0.3, 0.3, 0.3) if String(p2["type"]).begins_with("lamp") else Color(0.5, 0.42, 0.3))
	for pc: Dictionary in rec["centre_pieces"]:
		var fr := SettlementPlanner.in_world(pc, Vector2(0, 1))
		var hh := SettlementCity._square_half(String(pc["type"]), 0)
		_box(img, o0, pc["pos"], fr, hh, THINGS.get(String(pc["type"]), Color(0.9, 0.6, 0.9)))
		_box(img, o0, (pc["pos"] as Vector2) + fr * hh.y * 0.7, fr, Vector2(hh.x, hh.y * 0.3), Color(1, 1, 1))      # its front
	if rec.has("space"):
		var poly: PackedVector2Array = rec["space"]["poly"]
		for k in poly.size():
			var a := poly[k]
			var e := poly[(k + 1) % poly.size()]
			for s in int(a.distance_to(e) * 2.0):
				_box(img, o0, a.lerp(e, float(s) / (a.distance_to(e) * 2.0)), Vector2(0, 1), Vector2(0.1, 0.1), Color(1, 0, 1))


func _box(img: Image, o0: Vector2, at: Vector2, f: Vector2, h: Vector2, col: Color) -> void:
	var x := Vector2(f.y, -f.x)
	var r := h.length()
	for j in range(maxi(int((at.y - r - o0.y) / M), 0), mini(int((at.y + r - o0.y) / M), img.get_height() - 1) + 1):
		for i in range(maxi(int((at.x - r - o0.x) / M), 0), mini(int((at.x + r - o0.x) / M), img.get_width() - 1) + 1):
			var v := o0 + (Vector2(i, j) + Vector2(0.5, 0.5)) * M - at
			var u := Vector2(absf(v.dot(x)), absf(v.dot(f)))
			if u.x <= h.x and u.y <= h.y:
				img.set_pixel(i, j, col.darkened(0.35) if u.x > h.x - M * 1.5 or u.y > h.y - M * 1.5 else col)
