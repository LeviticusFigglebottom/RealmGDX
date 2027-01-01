extends SceneTree
## Every dungeon of a country as a player would tell it from another: one line of JSON for each, for docs and for who compares them
## (places_table.py makes the table, and says which two of one country are alike).
##   godot --headless --path game --script res://world/dungeons/tools/places_table.gd -- --out=<.jsonl> [--worlds=old_empire,free_cities] [--seeds=1,2]
## The country is laid as the menu begins it (journey_country.gd), number 5.

const JC := preload("res://world/settlement/tools/journey_country.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _arg(name: String, def := "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return def


func _run() -> void:
	var f := FileAccess.open(_arg("out"), FileAccess.WRITE)
	for world: String in _arg("worlds", "old_empire,shattered_provinces,frontier_colonies,free_cities,dark_age,daggerfall_classic").split(",", false):
		for sd: String in _arg("seeds", "1,2").split(",", false):
			var t := Time.get_ticks_msec()
			var d := JC.lay(int(sd), world, RegionSwitch.TOWNED)
			var region: Dictionary = d.plan
			var ro := SiteDungeonRoster.from_region_plan(region, DungeonRoster.resolve_knobs({}))
			var mouths := {}
			for e: Dictionary in d.entrances:
				mouths[String(e.get("plan_site", e["id"]))] = e
				mouths[String(e["id"])] = e
			var n := 0
			for id: String in ro.plans_by_site_id:
				f.store_line(JSON.stringify(line(world, int(sd), id, ro.plans_by_site_id[id], mouths.get(id, {}), (ro.near_by_site_id as Dictionary).get(id, {}))))
				n += 1
			f.flush()
			print("PLACES %s %s: %d, number %s, %d ms" % [world, sd, n, str(region.get("country_rev", "?")), Time.get_ticks_msec() - t])
	quit(0)


static func line(world: String, sd: int, id: String, p: Dictionary, mouth: Dictionary, near: Dictionary) -> Dictionary:
	var m: Dictionary = p.mission
	var shapes := {}
	var rooms := {}
	var great: Array = []
	for L: Dictionary in p.levels:
		for r: Dictionary in (L.rooms as Dictionary).values():
			shapes[String(r.shape)] = int(shapes.get(String(r.shape), 0)) + 1
			rooms[String(r.get("purpose", ""))] = int(rooms.get(String(r.get("purpose", "")), 0)) + 1
			if (r.get("tags", []) as Array).has("great"):
				great.append(String(r.get("purpose", "")))
	var set_rooms: Array = (m.get("set_pieces", []) as Array).map(func(s: Dictionary) -> String: return String(SiteMission.room(p, String(s.room)).get("purpose", "")))
	var card := DbBossBook.card(p, near)
	var man := SiteLootRoller.manifest(p, sd, SiteLootCatalog.get_default())
	return {world = world, seed = sd, id = id, kind = p.kind, by_hand = String(p.get("preset", "")), poi = p.poi, biome = p.biome, tier = p.tier, size = p.size, faction = p.faction,
		name = SiteDungeonStory.name(p, near), layout = (p.levels as Array).map(func(L: Dictionary) -> String: return String(L.style)), shapes = shapes, rooms = rooms, great = great, set_rooms = set_rooms,
		own = String((m.get("own", {}) as Dictionary).get("id", "")), moment = String((m.get("moment", {}) as Dictionary).get("type", "")),
		lord = String(DbBossBook.pick(p).get("id", "")), lord_name = String(card.get("name", "")), lord_play = String(((DbBossBook.pick(p).get("hall", {}) as Dictionary).get("play", "")) if (card.get("def", {}) as Dictionary).has("event") else ""),
		ending = String((m.get("choice", {}) as Dictionary).get("ending", "")), locks = (m.get("locks", []) as Array).map(func(l: Dictionary) -> String: return String(l.kind)),
		mechanics = (m.get("mechanics", []) as Array).map(func(x: Dictionary) -> String: return String(x.kind)), way_out = String((m.get("way_out", {}) as Dictionary).get("type", "")),
		mouth = String(mouth.get("piece", "")), entrance = String(p.get("entrance_piece", "")), eras = (p.era_layers as Array).map(func(e: Dictionary) -> String: return "%s:%s" % [e.get("era", ""), e.get("culture", e.get("cause", ""))]),
		reward = ((man.boss as Dictionary).get("finds", []) as Array).map(func(x: Dictionary) -> String: return String(x.get("id", "")))}
