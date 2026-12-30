extends SceneTree
## The country of a journey of number 0 on sixty seeds, everything it shows and what lies behind its mouths, in whole centimetres. Run in a
## tree of 0e1889845 and in today's, and laid side by side: compare_countries.py. (Without the journey's number 179 of 180 mouths differ.)
##   godot --headless --path game --script <this file> -- OUT.json
func _initialize() -> void:
	var out := {}
	var full := {}
	var land := {}
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var t0 := Time.get_ticks_msec()
	var RD: GDScript = load("res://world/region/region_design.gd")
	var n := 0
	for a: Dictionary in RD.get_script_method_list():
		if String(a["name"]) == "make_plan":
			n = (a["args"] as Array).size()
	for s in range(1, 61):
		var args: Array = [s * 7919 + 13, [], 0, {}, "?"]
		if n > 5:
			args.append(0)
		var plan: Dictionary = RD.callv("make_plan", args)
		if n > 5:
			for site: Dictionary in plan["sites"]:
				site["first"] = true
		var ro: Dictionary = SiteDungeonRoster.from_region_plan(plan, DungeonRoster.resolve_knobs({}), {}, {})
		var rows: Array = []
		var fr: Array = []
		for id: String in ro["plans_by_site_id"]:
			var p: Dictionary = ro["plans_by_site_id"][id]
			var m: Dictionary = p["mission"]
			var rec: Dictionary = ro["records_by_site_id"][id]
			var rooms := 0
			for l: Dictionary in p["levels"]:
				rooms += l["rooms"].size()
			rows.append("%s %s %s %s t%d l%d r%d k%d w%d p%d" % [id, rec["poi"], p["kind"], p["entrance_piece"], int(p["tier"]), (p["levels"] as Array).size(), rooms, m["locks"].size(), m["rewards"].size(), (p["occupants"]["packs"] as Array).size()])
			fr.append([id, var_to_str(p["levels"]).md5_text().left(8), var_to_str(m).md5_text().left(8), var_to_str(p["occupants"]).md5_text().left(8)])
		out[str(args[0])] = rows
		full[str(args[0])] = fr
		land[str(args[0])] = _land(bel, int(args[0]), plan)
		print(s, " ", args[0], " ", Time.get_ticks_msec() - t0, " ms")
		var g := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
		g.store_string(JSON.stringify({"rows": out, "full": full, "land": land}, "", true) + "\n")
		g.close()
	print("BEHIND: done")
	quit()


func _c(p: Vector2) -> Array:
	return [roundi(p.x * 100.0), roundi(p.y * 100.0)]


func _way(pts: PackedVector2Array) -> String:
	var t := ""
	for p in pts:
		t += "%d %d;" % _c(p)
	return "%d %s" % [pts.size(), t.md5_text().left(10)]


## The country itself: everything it shows, in whole centimetres.
func _land(bel: ValleyLandscapeBuilder, seed_v: int, plan: Dictionary) -> Dictionary:
	var out := {}
	var d := RegionDesign.new()
	if "country_rev" in d:
		d.set("country_rev", 0)                       # as RegionPager does from the journey
	d.setup(bel, seed_v, plan, true)
	var hamlets: Array = []
	for i in (plan["hamlets"] as Array).size():
		var h: Dictionary = plan["hamlets"][i]
		out["hamlet:%d" % i] = _c(h["pos"]) + [String(h.get("name", "")), String(h.get("kind", "")), String(h.get("culture", ""))]
		hamlets.append({"idx": i, "settlement_id": int(h.get("settlement_id", 0)), "pos": h["pos"], "radius_m": float(h.get("radius_m", 40.0))})
	for rec: Dictionary in d.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			var door: Variant = b.get("door")
			out["house:%s:%s" % [rec["hamlet_id"], b["id"]]] = _c(b["pos"]) + [roundi(float(b["y"]) * 100.0), int(b["rot"]), String(b["role"]), String(b["type"])] + (_c(door) if door is Vector2 else [])
	for id: String in d.road_splines:
		out["road:" + id] = _way(d.road_splines[id])
	for i in d.bridges.size():
		out["bridge:%d" % i] = _c(d.bridges[i]["pos"]) + _c(d.bridges[i]["dir"]) + [roundi(float(d.bridges[i]["deck_y"]) * 100.0)]
	var river := PackedVector2Array()
	for i in d._rx.size():
		river.append(Vector2(d._rx[i], d._rz[i]))
	out["river"] = _way(river)
	for s: Dictionary in d.sites:
		if (s["pos"] as Vector2).is_finite():
			out["site:" + String(s["id"])] = _c(s["pos"]) + [roundi(float(s.get("yaw", 0.0)) * 100.0), roundi(float(s.get("y", 0.0)) * 100.0), String(s.get("kind", ""))]
	var rs: Variant = RegionRoadside.new()
	rs.setup(d, seed_v, {})
	var n := {}
	for it: Dictionary in rs.items:
		n[it["kind"]] = int(n.get(it["kind"], 0)) + 1
		out["wayside:%s:%d" % [it["kind"], n[it["kind"]]]] = _c(it["pos"])
	if rs is Node:
		rs.free()
	var vp := ValleyPlaces.new()
	var c := WildCountry.new(vp.wp)
	if "first" in c:
		c.set("first", true)
	var t := WildCountry.RegionTerrain.new(d, hamlets)
	var list: Array = c.plan(seed_v, t, [])
	var nests := WildCountryNests.new(c)
	var dens: Array = nests.plan(seed_v, t, list)
	c.add_scenic(seed_v, t, list, dens, float(nests.rules.get("place_clear_m", 260.0)))
	for p: Dictionary in list:
		out["place:" + String(p["id"])] = _c(Vector2((p["pos"] as Vector3).x, (p["pos"] as Vector3).z)) + [roundi((p["pos"] as Vector3).y * 100.0), String(p["poi"]), roundi(float(p.get("yaw", 0.0)) * 100.0)]
	for q: Dictionary in dens:
		out["nest:" + String(q["id"])] = _c(Vector2((q["pos"] as Vector3).x, (q["pos"] as Vector3).z))
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	for z in range(int(-d.half), int(d.half) + 1, 24):
		for x in range(int(-d.half), int(d.half) + 1, 24):
			xs.append(x)
			zs.append(z)
	var row := 0
	var text := ""
	var hs := d.design_heights(xs, zs)
	for i in hs.size():
		text += "%d," % roundi(hs[i] * 100.0)
		if zs[i] != zs[mini(i + 1, hs.size() - 1)] or i == hs.size() - 1:
			out["ground:%d" % row] = text.md5_text().left(10)
			text = ""
			row += 1
	return out
