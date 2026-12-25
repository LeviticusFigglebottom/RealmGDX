extends SceneTree
## Twenty journeys of other presets, home lands and settings, begun and saved by 0e1889845 (`-- save`), opened by the tree this runs in by
## the game's own way (ValleySession.load_valley, RegionDesign.plan_for, SettlementPlanner.journey_inputs), and what their country is.
##   godot --headless --path game --script <this file> -- FOLDER NAME [save]     writes FOLDER/NAME.json; compare_countries.py
const N := 20
const PRESETS: Array[String] = ["old_empire", "dark_age", "free_cities", "frontier_colonies", "shattered_provinces", "daggerfall_classic"]
const LANDS: Array[String] = ["", "deepwood", "highland_moor", "steppe", "taiga", "birch_hills", "olive_terraces", "laurel_forest", "savanna", "cactus_scrub"]
const Knobs := preload("res://core/journey_knobs.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0]
	DirAccess.make_dir_recursive_absolute(dir)
	if args.has("save"):
		for i in N:
			var o := {"preset": PRESETS[i % PRESETS.size()], "seed": 104729 + i * 6151, "jump_in_year": 2 + i % 3 * 20, "player_slots": [0], "home_land": LANDS[i % LANDS.size()]}
			if i % 4 == 3:
				o["config_overrides"] = {"settlement.density": 1.4, "world.dungeon_density": 1.5, "content.dark_places": 1.6}
			var s := ValleySession.new()
			var r: Dictionary = s.boot(o)
			var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
			SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(s.world_seed, s.active_settlement_id))
			var w: Dictionary = s.save_valley(dir.path_join("way_%d.rlmsav" % i))
			print("SAVED ", i, " ", r.get("ok"), " ", w.get("ok"), " ", w.get("error", ""), " ", o)
	var out := {}
	var t0 := Time.get_ticks_msec()
	for i in N:
		var s := ValleySession.new()
		s.boot({"seed": 1, "jump_in_year": 0, "player_slots": [0]})
		var r: Dictionary = s.load_valley(dir.path_join("way_%d.rlmsav" % i))
		var sid := s.active_settlement_id
		var plan := RegionDesign.plan_for(s, sid, s.world_seed, {})
		var given: Dictionary = SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(s.world_seed, sid))
		given["roadside"] = RegionRoadside.journey_facts(s, plan, "")
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s.home_land_seed, &"temperate_meadow", false, s.home_land_rev)
		var land := _land(bel, s.world_seed, plan, given, s.country_rev)
		var ro: Dictionary = s.ensure_site_dungeon_roster(plan)
		for id: String in ro["plans_by_site_id"]:
			var p: Dictionary = ro["plans_by_site_id"][id]
			var rec: Dictionary = ro["records_by_site_id"][id]
			land["dungeon:" + id] = [rec["poi"], p["kind"], p["entrance_piece"], int(p["tier"]), var_to_str(p["levels"]).md5_text().left(8), var_to_str(p["mission"]).md5_text().left(8), var_to_str(p["occupants"]).md5_text().left(8)]
		out[str(i)] = land
		print("WAY ", i, " opened ", r.get("ok"), " ", r.get("error", ""), " seed ", s.world_seed, " ", s.preset_name, " land '", s.home_land, "' number ", s.country_rev, " hamlets ", (plan["hamlets"] as Array).size(), " things ", land.size(), " ", Time.get_ticks_msec() - t0, " ms")
		var g := FileAccess.open(dir.path_join(args[1] + ".json"), FileAccess.WRITE)
		g.store_string(JSON.stringify(out, "", true))
		g.close()
	print("WAYS: done")
	quit()


func _c(p: Vector2) -> Array:
	return [roundi(p.x * 100.0), roundi(p.y * 100.0)]


func _way(pts: PackedVector2Array) -> String:
	var t := ""
	for p in pts:
		t += "%d %d;" % _c(p)
	return "%d %s" % [pts.size(), t.md5_text().left(10)]


## The country itself: everything it shows, in whole centimetres.
func _land(bel: ValleyLandscapeBuilder, seed_v: int, plan: Dictionary, given: Dictionary, rev: int) -> Dictionary:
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
