extends SceneTree
## Every place and den of countries FROM to TO (of twenty) by both finders, unrounded, with how its body lies: -- OUT FROM TO
const PRESETS: Array[String] = ["old_empire", "dark_age", "free_cities", "frontier_colonies", "shattered_provinces", "daggerfall_classic"]
const LANDS: Array[String] = ["", "deepwood", "highland_moor", "steppe", "taiga", "birch_hills", "olive_terraces", "laurel_forest", "savanna", "cactus_scrub"]
const OWN := {"settlement.density": 1.4, "world.dungeon_density": 1.5, "content.dark_places": 1.6}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(int(a[1]), int(a[2]) + 1):
		if FileAccess.file_exists(a[0] + "/one_%d.txt" % i):
			continue
		var lines: PackedStringArray = []
		var t0 := Time.get_ticks_msec()
		var o := {"preset": PRESETS[i % 6], "seed": 104729 + i * 6151, "jump_in_year": 2 + i % 3 * 20, "player_slots": [0], "home_land": LANDS[i % LANDS.size()]}
		if i % 4 == 3:
			o["config_overrides"] = OWN
		var s := ValleySession.new()
		var r: Dictionary = s.boot(o)
		var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
		var given: Dictionary = SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(s.world_seed, s.active_settlement_id))
		given["roadside"] = RegionRoadside.journey_facts(s, plan, "")
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s.home_land_seed, &"temperate_meadow", false, s.home_land_rev)
		var d := RegionDesign.new()
		d.country_rev = s.country_rev
		d.settlement_facts = given.get("facts", {})
		d.settlement_knobs = given.get("knobs", {})
		d.variant_of = given.get("variant_of", Callable())
		d.ruined = given.get("ruined", {})
		d.set_meta(&"poi_knobs", given.get("poi_knobs", {}))
		d.set_meta(&"poi_events", given.get("poi_events", []))
		d.set_meta(&"poi_sites", given.get("poi_sites", []))
		d.setup(bel, s.world_seed, plan, true)
		var hamlets: Array = []
		for k in (plan["hamlets"] as Array).size():
			var h: Dictionary = plan["hamlets"][k]
			hamlets.append({"idx": k, "settlement_id": int(h.get("settlement_id", 0)), "pos": h["pos"], "radius_m": float(h.get("radius_m", 40.0))})
		var t := WildCountry.RegionTerrain.new(d, hamlets)
		var vp := ValleyPlaces.new()
		var lay := vp.layout(bel, s)
		var t1 := Time.get_ticks_msec()
		var now: Array = ValleyPlaces._country_places(vp.wp, t, s.world_seed, lay["places"])
		var dens_now: Array = ValleyPlaces._country_kept["dens"]
		var t2 := Time.get_ticks_msec()
		var c := WildCountry.new(vp.wp)
		c.first = true
		var first: Array = c.plan(s.world_seed, t, [])
		var nests := WildCountryNests.new(c)
		var dens: Array = nests.plan(s.world_seed, t, first)
		c.add_scenic(s.world_seed, t, first, dens, float(nests.rules.get("place_clear_m", 260.0)))
		lines.append("COUNTRY %d boot %s rev %s hamlets %d" % [i, r.get("ok"), s.country_rev, hamlets.size()])
		for e: Array in [["valley", lay["places"]], ["now", now], ["now_den", dens_now], ["first", first], ["first_den", ValleyPlaces.nest_bodies(null, dens)]]:
			for p: Dictionary in e[1]:
				var poi := String(p.get("poi", ""))
				var body := var_to_str(PoiBody.site(t, poi, {"poi": poi, "pos": p["pos"]})) if e[0] != "valley" and PoiBody.has_body(poi) else "-"
				lines.append(("%d %s %s | %s" % [i, e[0], var_to_str(p), body]).replace("\n", " "))
		lines.append(("%d held %s" % [i, var_to_str(PoiBodyStand.ground_held(t, CampRounds.all_grounds(now) + dens_now))]).replace("\n", " "))
		print("CMP %d: %s %s, %d and %d places, %d and %d dens; made ready %d ms, places found %d ms" % [i, o["preset"], o["home_land"], now.size(), first.size(), dens_now.size(), dens.size(), t1 - t0, t2 - t1])
		var f := FileAccess.open(a[0] + "/one_%d.txt" % i, FileAccess.WRITE)
		f.store_string("\n".join(lines) + "\n")
		f.close()
		s.release()
	print("CMP done")
	quit(0)
