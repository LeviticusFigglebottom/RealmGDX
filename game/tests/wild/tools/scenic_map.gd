extends SceneTree
## Which scenic places a country has, where, and how level they stand; no world is built (seconds a seed). Not a test.
##   godot --headless --path game --script res://tests/wild/tools/scenic_map.gd -- seeds=1,5,11

func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _run() -> void:
	var seeds: PackedStringArray = ["1", "5", "11", "13"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.trim_prefix("seeds=").split(",", false)
	var wp := WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL)))
	for s: String in seeds:
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(int(s))
		var d := RegionDesign.new()
		d.setup(bel, int(s), RegionDesign.make_plan(int(s), [], 0, {}), true)
		var t := WildCountry.RegionTerrain.new(d, [])
		var wc := WildCountry.new(wp)
		var list := wc.plan(int(s), t)
		var dens := WildCountryNests.new(wc).plan(int(s), t, list)
		var t0 := Time.get_ticks_msec()
		var rows := wc.add_scenic(int(s), t, list, dens)
		print("SEED %s: %d scenic, %d ms (roads and hamlets before them %.0f ms)" % [s, rows.size(), Time.get_ticks_msec() - t0, float(wc.stats["ms"])])
		t0 = Time.get_ticks_usec()
		for i in 1000:
			t.height(300.0 + float(i) * 0.3, 400.0)
		var t1 := Time.get_ticks_usec()
		for i in 1000:
			t.road_edge(300.0 + float(i) * 0.3, 400.0)
		var t2 := Time.get_ticks_usec()
		for i in 1000:
			t.building_clear(300.0 + float(i) * 0.3, 400.0)
		print("  a height %.0f us, a road's edge %.0f us, a pad %.0f us" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (Time.get_ticks_usec() - t2) / 1000.0])
		for r: Dictionary in rows:
			var at: Vector3 = r["pos"]
			var f := String(r["poi"]).trim_prefix(WildPlaces.SCENIC)
			print("  %-18s %-24s (%d, %d) %4.0f m from the square, %4.0f m off a road, uneven %.1f m%s" % [wp.places[r["poi"]]["biome"], f, roundi(at.x), roundi(at.z), Vector2(at.x, at.z).length(),
				WildCountryNests.road_dist(t.roads(), Vector2(at.x, at.z)), WildCountry.unevenness(t, Vector2(at.x, at.z), ScenicStand.radius_of(String(r["poi"]))), "  FORM" if ScenicStand.seen_m(String(r["poi"])) > 0.0 else ""])
	quit()
