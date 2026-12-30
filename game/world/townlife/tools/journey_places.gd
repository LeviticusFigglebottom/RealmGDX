extends RefCounted
## The near country a player gets who begins a New Journey in the menu with a preset and a seed, without building the valley: its
## places as TownLife plans them, their people as the crowd casts them, and the wild places round about (ValleyPlaces). For tools and
## suites that speak of what is met (unlike_table.gd, test_place_character.gd). `begin` boots a session: give it back with done().

var session: ValleySession = null
var design: RegionDesign = null
var rows: Array = []                  # [{town, businesses}] as TownLife.towns() has the country's
var wild: Array = []                  # ValleyPlaces.country_list
var titles: Dictionary = {}           # wild place id -> what it is called
var places: Array = []                # as PlaceCharacter.compose takes them
var sights: Array = []
var design_seed := 0
var world_seed := 0
var error := ""


static func presets() -> PackedStringArray:
	var out := PackedStringArray()
	for f: String in DirAccess.get_files_at(DataRoot.path("config/presets")):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	return out


static func begin(tree: SceneTree, preset: String, seed_v: int) -> RefCounted:
	var me: RefCounted = (load("res://world/townlife/tools/journey_places.gd") as GDScript).new()
	me._begin(tree, preset, seed_v)
	return me


func _begin(tree: SceneTree, preset: String, seed_v: int) -> void:
	var menu := MainMenu.new()
	tree.root.add_child(menu)
	menu.start_new_game_flow(1)
	menu.select_preset(preset)
	menu.set_world_seed(seed_v)
	var cfg := menu.launch_new_world()
	menu.queue_free()
	if not bool(cfg.get("ok", false)):
		error = str(cfg.get("error", "the menu began no journey"))
		return
	session = ValleySession.new()
	var how := {"jump_in_year": 2, "player_slots": [0], "config_overrides": cfg["overrides"], "chronicle_state_hash": cfg["state_hash"], "opening_start": true, "journey_mode": "new_game"}
	for key: String in ["preset", "seed", "theme_id", "settlement_id", "background", "adopt_person", "chronicle", "creator", "experience", "country_rows"]:
		if cfg.has(key):
			how[key] = cfg[key]
	var got: Dictionary = session.boot(how)
	if not bool(got.get("ok", false)):
		error = str(got.get("error", "no session"))
		return
	var key2 := RegionLay.key_of(session.world_seed, session.active_settlement_id)
	var plan := RegionDesign.plan_for(session, session.active_settlement_id, session.world_seed, {})
	var given: Dictionary = SettlementPlanner.journey_inputs(session, plan, key2)
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(session.home_land_seed, &"temperate_meadow", false, session.home_land_rev)
	design = RegionDesign.new()
	design.country_rev = session.country_rev
	design.settlement_facts = given.get("facts", {})
	design.settlement_knobs = given.get("knobs", {})
	design.variant_of = given.get("variant_of", Callable())
	design.ruined = given.get("ruined", {})
	for k: String in ["poi_knobs", "poi_events", "poi_sites"]:      # as RegionPager.prepare hands them on
		design.set_meta(StringName(k), given.get(k, {} if k == "poi_knobs" else []))
	design.setup(bel, session.world_seed, plan, true)
	var notables: Array = session.chronicle.call(&"get_notables", 0) if session.chronicle.has_method(&"get_notables") else []
	var chron: Dictionary = SettlementPlanner.facts_from(session.chronicle, design.plan)
	for r: Dictionary in design.settlement_recs:
		var sid := int(r.get("settlement_id", 0))
		var facts: Dictionary = chron.get(sid, {})
		var t := TownSizes.from_record(r, facts)
		var cast := SettlementPeople.cast(r, design.seed_val, notables.filter(func(n: Variant) -> bool: return sid != 0 and n is Dictionary and int((n as Dictionary).get("residence", 0)) == sid))
		if CityDay.has_day(r) or VillageDay.has_day(r):
			CityDay.appoint(r, cast, design.seed_val)      # as SettlementCrowd.setup has them
		t["own_people"] = true
		var vacant: Array = SettlementPeople.vacant_homes(r)
		t["buildings"] = (t["buildings"] as Array).filter(func(b: Dictionary) -> bool: return not vacant.has(String(b["id"])))
		t["people"] = TownSizes.people_of(cast)
		rows.append({"town": t, "businesses": TownModel.plan_town(session.world_seed, t), "rec": r, "cast": cast})
	TownIdentity.decorate(rows, session.world_seed)
	var vp := ValleyPlaces.new()
	var valley: Array = vp.layout(bel, session)["places"]
	wild = ValleyPlaces._country_places(vp.wp, WildCountry.RegionTerrain.new(design, RegionPlaces.hamlet_places(plan["hamlets"] as Array, session.valley_map.hamlets)), session.world_seed, valley, session, key2)
	for p: Dictionary in vp.titled(wild):
		titles[p["id"]] = p["title"]
	design_seed = design.seed_val
	world_seed = session.world_seed
	for r2: Dictionary in rows:
		places.append({"sid": String(r2["town"]["sid"]), "rec": r2["rec"], "town": r2["town"], "businesses": r2["businesses"], "cast": r2["cast"]})
	for w: Dictionary in wild:
		sights.append({"id": String(w["id"]), "poi": String(w["poi"]), "title": String(titles[w["id"]]), "pos": Vector2(w["pos"].x, w["pos"].z)})


## The same out of a folder of countries laid before (laying one takes most of a minute); laid and written down when it is not there.
static func kept(tree: SceneTree, preset: String, seed_v: int, dir: String) -> RefCounted:
	var file := dir.path_join("%s_%d.country" % [preset, seed_v])
	if dir == "" or not FileAccess.file_exists(file):
		var me := begin(tree, preset, seed_v)
		if dir != "" and me.error == "":
			DirAccess.make_dir_recursive_absolute(dir)
			var f := FileAccess.open(file, FileAccess.WRITE)
			f.store_buffer(var_to_bytes([me.places, me.sights, me.design_seed, me.world_seed]))
			f.close()
		return me
	var it: RefCounted = (load("res://world/townlife/tools/journey_places.gd") as GDScript).new()
	var v: Array = bytes_to_var(FileAccess.get_file_as_bytes(file))
	it.places = v[0]
	it.sights = v[1]
	it.design_seed = v[2]
	it.world_seed = v[3]
	return it


## The six things of every place (PlaceCharacter).
func characters(had: Dictionary = {}) -> Dictionary:
	return PlaceCharacter.compose(places, sights, world_seed, design_seed, had)


func done() -> void:
	rows.clear()
	design = null
	if session != null:
		session.release()
	session = null
