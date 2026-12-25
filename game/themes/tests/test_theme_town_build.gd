extends SceneTree
## The start town under a theme with a town of its own (ThemeTown, structures/town.json), built headless without a session:
##   T1  every site the plan has is told: a theme's building, kept, or absent; no default building is left standing
##   T2  every building of the theme grows with voxels and nothing outside its lot; no two dwellings are alike
##   T3  the anchors the town's systems read are answered: a door by the hearth's site, homes' doors, obstacles, the bridge
##       walks at the height the ground answers
##   T4  the default theme's plan is untouched by it (same sites, same pads)
##   T5  planted: a town row naming a building type the theme does not have is caught
##   godot --headless --path game --script res://themes/tests/test_theme_town_build.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Land := preload("res://scenes/valley/valley_landscape_builder.gd")


func _initialize() -> void:
	var u = U.new("theme_town_build")
	var theme_id := ""
	for id: String in ThemeRegistry.data_theme_ids():
		if id != ThemeData.DEFAULT_ID and DataRoot.load_json("themes/%s/structures/town.json" % id) is Dictionary:
			theme_id = id
	u.check(theme_id != "", "a data theme ships a town of its own", ThemeRegistry.data_theme_ids())
	ThemeData.set_active("")
	var land0: ValleyLandscapeBuilder = Land.new()
	land0.prepare(9)
	var sites0 := JSON.stringify(land0.site_plan.sites.map(func(s: Dictionary) -> String: return "%s|%s|%s" % [s.id, s.type, s.pos]))
	var kinds0 := {}
	for s: Dictionary in land0.site_plan.sites:
		kinds0[String(s.type)] = true

	ThemeData.set_active(theme_id)
	u.check(ThemeTown.on() and DataPacks.active_theme() == theme_id, "the theme's town and the pack layers follow one theme id")
	var land: ValleyLandscapeBuilder = Land.new()
	land.prepare(9)
	var own := 0
	var kept := {}
	for s: Dictionary in land.site_plan.sites:
		if ThemeTown.is_theme_type(String(s.type)):
			own += 1
		else:
			kept[String(s.type)] = true
	var told: Array = (ThemeTown.doc().get("sites", []) as Array).filter(func(r: Dictionary) -> bool: return bool(r.get("keep", false)))
	var bad := kept.keys().filter(func(k: String) -> bool:
		return not told.any(func(r: Dictionary) -> bool: return String(r.id) == "type." + k or land.site_plan.sites.any(func(s: Dictionary) -> bool: return s.id == r.id and s.type == k)))
	u.check(own >= 15 and bad.is_empty() and land.site_plan.runs.is_empty(), "T1: %d buildings of the theme stand; what else stands was kept by its data: %s" % [own, str(kept.keys())], bad)

	var hashes := {}
	var types := {}
	var errs: Array = []
	var ms := 0
	for s: Dictionary in land.site_plan.sites:
		if not ThemeTown.is_theme_type(String(s.type)):
			continue
		var t0 := Time.get_ticks_msec()
		var g := ThemeTown.grow(String(s.type), int(s.seed))
		ms += Time.get_ticks_msec() - t0
		var vol: VoxelVolume = g.vol
		var solid := vol.get_data().size() - vol.get_data().count(0)
		if solid < 200 or not g.has("reports"):
			errs.append("%s: %d voxels" % [s.id, solid])
		for r: Dictionary in g.get("reports", []):
			if not bool(r.get("ok", false)):
				errs.append("%s: %s" % [s.id, str(r)])
		var h := str(hash(vol.get_data()))
		if s.id.begins_with("cottage"):
			if hashes.has(h):
				errs.append("%s is %s over again" % [s.id, hashes[h]])
			hashes[h] = s.id
			types[String(ThemeTown.row_for(s).type)] = true
	u.check(errs.is_empty() and hashes.size() >= 8 and types.size() >= 5, "T2: all grew (%d ms); %d dwellings of %d kinds, no two alike" % [ms, hashes.size(), types.size()], errs)

	var e := FlagonDoor.minimal_entry(land)
	var doors := land.doors.map(func(d: Dictionary) -> String: return String(d.name))
	u.check(not e.is_empty() and doors.has("sunken_flagon_tavern") and doors.has("cottage_n") and doors.has("cottage_nw") and doors.has("cottage_ne") and doors.has("cottage_s"),
		"T3: the guest place and the residents' homes have doors", doors)
	u.check(land.nav_boxes.size() >= 20, "T3: people walk round %d obstacles" % land.nav_boxes.size())
	var br: Dictionary = land.site_plan.sites.filter(func(s: Dictionary) -> bool: return s.id == "stone_bridge")[0]
	var bv: Dictionary = ThemeTown.grow(String(br.type), int(br.seed))
	var worst := 0.0
	for k in 27:
		var x := Land.BRIDGE_CENTER.x - 13.0 + float(k)
		var vx := roundi((x - Land.BRIDGE_CENTER.x) * 16.0 + float(int(bv.meta.lot[0]) + 4) * 0.5)
		var top := float((bv.vol as VoxelVolume).get_column_top(vx, (int(bv.meta.lot[2]) + 4) / 2) + 1 - int(bv.meta.gy)) / 16.0
		worst = maxf(worst, absf(top - land.sample_bridge_deck_y(x, Land.BRIDGE_CENTER.y)))
	u.check(worst <= 0.13, "T3: the bridge's deck is where the ground answers it is (off by %.2f m at most)" % worst)
	for site: Dictionary in ThemeSites.site_specs():
		if site.get("offset") is Array:
			var p := Vector2(float(site.offset[0]), float(site.offset[1]))
			var ys: Array = []
			for q: Vector2 in [p, p + Vector2(3, 3), p - Vector2(3, 3), p + Vector2(3, -3), p + Vector2(-3, 3)]:
				ys.append(land.ground_y_at(q.x, q.y))
			print("    . %s at %s: ground %.2f..%.2f road %.1f river %.1f clear %s" % [site.id, p, ys.min(), ys.max(), land._query_road_info(p.x, p.y).x, land._query_river_info(p.x, p.y).x, land._is_building_clear(p.x, p.y)])

	var row := {"id": "tavern", "type": "no_such_house"}
	var planted := ThemeTown.grow_type(String(row.type), 1)
	u.check(not planted.has("reports"), "T5: planted: a building type the theme does not have is not built and is told apart")

	ThemeData.set_active("")
	var land1: ValleyLandscapeBuilder = Land.new()
	land1.prepare(9)
	var sites1 := JSON.stringify(land1.site_plan.sites.map(func(s: Dictionary) -> String: return "%s|%s|%s" % [s.id, s.type, s.pos]))
	u.check(sites0 == sites1 and str(land0.site_plan.pads()) == str(land1.site_plan.pads()) and not kinds0.keys().any(func(k: String) -> bool: return ThemeTown.is_theme_type(k))
		and land0.voxel_field.digest() == land1.voxel_field.digest(), "T4: the default theme's town and ground are as they were")
	quit(u.finish())
