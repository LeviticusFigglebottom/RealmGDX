extends RefCounted
## What a journey's country is, by the game's own way of opening it: ValleySession.load_valley, RegionDesign.plan_for, SettlementPlanner.
## journey_inputs, then all it shows and what lies behind its mouths, in whole centimetres. Asked the same way of the build that made a
## save and of the one that opens it (test_country_settings.gd; tools/save_audit/released/country_by_setting.gd): it names no class newer
## than 0e1889845.


static func shown(path: String) -> Dictionary:
	var s := ValleySession.new()
	s.boot({"seed": 1, "jump_in_year": 0, "player_slots": [0]})
	var r: Dictionary = s.load_valley(path)
	if not bool(r.get("ok", false)):
		return {"error": String(r.get("error", "?"))}
	var sid := s.active_settlement_id
	var plan := RegionDesign.plan_for(s, sid, s.world_seed, {})
	var given: Dictionary = SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(s.world_seed, sid))
	given["roadside"] = RegionRoadside.journey_facts(s, plan, "")
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(s.home_land_seed, &"temperate_meadow", false, s.home_land_rev)
	var out := land(bel, s.world_seed, plan, given, s.country_rev)
	var ro: Dictionary = s.ensure_site_dungeon_roster(plan)
	for id: String in ro["plans_by_site_id"]:
		var p: Dictionary = ro["plans_by_site_id"][id]
		var rec: Dictionary = ro["records_by_site_id"][id]
		out["dungeon:" + id] = [rec["poi"], p["kind"], p["entrance_piece"], int(p["tier"]), var_to_str(p["levels"]).md5_text().left(8), var_to_str(p["mission"]).md5_text().left(8), var_to_str(p["occupants"]).md5_text().left(8)]
	out["journey"] = [s.preset_name, s.world_seed, s.home_land, s.country_rev]
	return out


static func _c(p: Vector2) -> Array:
	return [roundi(p.x * 100.0), roundi(p.y * 100.0)]


static func _way(pts: PackedVector2Array) -> String:
	var t := ""
	for p in pts:
		t += "%d %d;" % _c(p)
	return "%d %s" % [pts.size(), t.md5_text().left(10)]


## The country itself: everything it shows, in whole centimetres.
static func land(bel: ValleyLandscapeBuilder, seed_v: int, plan: Dictionary, given: Dictionary, rev: int) -> Dictionary:
	var out := {}
	var d := RegionDesign.new()
	if "country_rev" in d:
		d.set("country_rev", rev)
	d.settlement_facts = given.get("facts", {})              # as RegionPager.prepare hands it on
	d.settlement_knobs = given.get("knobs", {})
	d.variant_of = given.get("variant_of", Callable())
	if "ruined" in d:
		d.set("ruined", given.get("ruined", {}))
	d.set_meta(&"poi_knobs", given.get("poi_knobs", {}))
	d.set_meta(&"poi_events", given.get("poi_events", []))
	d.set_meta(&"poi_sites", given.get("poi_sites", []))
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
	rs.setup(d, seed_v, given.get("roadside", {}))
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
