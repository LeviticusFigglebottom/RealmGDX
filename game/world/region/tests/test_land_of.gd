extends SceneTree
## LandOf: one land for a place, whoever asks. The table of words is honest in every climate; the home, a hamlet of the country, a
## place without ground, a journey from before the word; the atlas, the road's meetings, the start page and the people's talk say the same.
##   godot --headless --path game --script res://world/region/tests/test_land_of.gd -- [plant=word|atlas]

const LandOf := preload("res://world/region/land_of.gd")
const HomeLandT := preload("res://world/region/home_land.gd")
const Ctx := preload("res://dialogue/dialogue_context.gd")

var fails := 0
var plant := ""


class FakeRules extends RefCounted:
	var config_overrides := {}


class FakeMap extends RefCounted:
	var rows := {}
	func hamlet_by_settlement(sid: int) -> Dictionary:
		return rows.get(sid, {})


class FakeSession extends RefCounted:
	var home_land := ""
	var lands_told := true
	var active_settlement_id := 1
	var valley_map := FakeMap.new()
	var game_session := FakeRules.new()
	var chronicle: Object = null
	func surface_biome(b: String) -> String:
		return "old words of " + b


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("plant="):
			plant = a.substr(6)
	_table()
	_session()
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.call(&"set_threads", 2)
	_ok(bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 7, DataRoot.schema_path(), PackedStringArray())), "a world to ask of")
	_atlas(ch)
	_roads(ch)
	_talk()
	await _start(ch)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _table() -> void:
	var words: Dictionary = (LandOf.words()["by_climate"] as Dictionary).duplicate(true)
	if plant == "word":
		words["frozen"]["mixed_forest"] = "jungle"
	var means: Dictionary = LandOf.words()["mean_c"]
	var classes: Array = (LandOf.words()["order"] as Array).slice(1)
	var homes: Dictionary = (DataRoot.load_json("world/region_basin.json") as Dictionary)["home_lands"]
	for climate: String in words:
		var bad: Array[String] = []
		for c: String in classes:
			var land := String((words[climate] as Dictionary).get(c, c))
			var doc: Variant = DataRoot.load_json("biomes/%s.json" % land)
			if not (doc is Dictionary):
				bad.append("%s is no land" % land)
				continue
			var t: Array = ((doc as Dictionary)["placement"] as Dictionary)["temperature_c"]
			var off := maxf(float(t[0]) - float(means[climate]), float(means[climate]) - float(t[1]))
			if off > (24.0 if c == "alpine" else 8.0):                 # a mountain is as cold as it is high
				bad.append("%s lies %.0f degrees off" % [land, off])
		_ok(bad.is_empty(), "%s: every class of land is one that can lie there %s" % [climate, str(bad) if not bad.is_empty() else ""])
		if homes.has(climate):
			_ok(LandOf.class_word(1) == "temperate_meadow" and String((words[climate] as Dictionary)["temperate_meadow"]) != "temperate_meadow", "%s: no temperate meadow" % climate)


func _session() -> void:
	var s := FakeSession.new()
	s.valley_map.rows = {1: {"index": 0, "biome": "temperate_meadow"}, 2: {"index": 1, "biome": "temperate_meadow", "plan_id": "hamlet_1"},
		3: {"index": 2, "biome": "mixed_forest"}}
	_ok(LandOf.here(s) == "temperate_meadow", "home in its own meadow")
	s.home_land = "deepwood"
	s.game_session.config_overrides = {"world.climate": "cold"}
	_ok(LandOf.here(s) == "deepwood" and LandOf.of_settlement(s, 0) == "deepwood", "home wears its land")
	_ok(LandOf.of_settlement(s, 2) == "temperate_meadow", "a meadow of the country stays a meadow")
	_ok(LandOf.of_settlement(s, 3) == "taiga", "a hamlet without a country is seen in the climate")
	_ok(LandOf.of_settlement(s, 99) == "", "a place nobody knows says nothing")
	_ok(LandOf.name_of("") == "" and LandOf.name_of("olive_terraces") != "", "names")
	s.lands_told = false
	_ok(LandOf.here(s) == "old words of temperate_meadow" and LandOf.told(s).is_empty(), "a journey from before keeps its words")


func _atlas(ch: Object) -> void:
	var a := CartographySim.new(7, 0, 300)
	var said := func(sid: int) -> String: return "olive_terraces" if sid == int((ch.call(&"get_settlements") as Array)[0]["id"]) else ""
	a.sync_from_chronicle(ch, {"climate": "warm", "land_of": said})
	var raster: PackedByteArray = ch.call(&"biome_raster")
	var size: Vector2i = ch.call(&"map_size")
	var wrong := 0
	var land := 0
	var towns := {}
	for sid: int in a.settlements:
		towns[Vector2i(int(a.settlements[sid]["gx"]), int(a.settlements[sid]["gz"]))] = true
	for gz in CartographySim.GRID_H:
		for gx in CartographySim.GRID_W:
			var n := int(raster[clampi(gz * size.y / CartographySim.GRID_H, 0, size.y - 1) * size.x + clampi(gx * size.x / CartographySim.GRID_W, 0, size.x - 1)])
			if n == 0 or towns.has(Vector2i(gx, gz)):
				continue
			land += 1
			if a.biome_id_at(gx, gz) != LandOf.of_class(n, "warm" if plant != "atlas" else "cold"):
				wrong += 1
	_ok(land > 500 and wrong == 0, "the atlas shows the Chronicle's own land in the climate: %d of %d cells wrong" % [wrong, land])
	var first: Dictionary = a.settlements[int((ch.call(&"get_settlements") as Array)[0]["id"])]
	_ok(String(first["biome_id"]) == "olive_terraces" and a.biome_id_at(int(first["gx"]), int(first["gz"])) == "olive_terraces", "a town stands in the land its ground has")
	var old := CartographySim.new(7, 0, 300)
	old.sync_from_chronicle(ch)
	_ok(old.biome_palette_ids.find("olive_terraces") < 0 or DataRoot.country_on(), "without a journey round it the atlas is as before")


func _roads(ch: Object) -> void:
	var r := RoadEncounterDirector.new(7, 1440, 300, false)
	r.land_of = func(_sid: int) -> String: return "olive_terraces"
	r.sync_from_chronicle(ch)
	var other := 0
	for sid: int in r.settlements:
		if String(r.settlements[sid]["biome_id"]) != LandOf.meets_like("olive_terraces"):
			other += 1
	_ok(r.settlements.size() > 3 and other == 0, "the road's meetings are of the land the towns stand in (%d towns)" % r.settlements.size())
	for land: String in HomeLandT.known_lands():
		_ok(RoadEncounterDirector.BIOME_37_BASE_WEIGHTS.has(LandOf.meets_like(land)), "%s has a road table" % land)


func _talk() -> void:
	var store: Object = (load("res://people/valley_people.gd") as GDScript).call(&"build", 7, 0, {})
	store.set(&"land", "highland_moor")
	var place: Dictionary = Ctx.world(store)["place"]
	_ok(String(place["biome"]) == "highland_moor" and (place["biome_quirks"] as Array).has("mist_banks") and String(place["biome_family"]) == "highland", "the people speak of the land they live in")
	var phrases: Dictionary = DataRoot.load_json("themes/fantasy/dialogue/haggle.json")
	var text := JSON.stringify(phrases)
	for kind: String in ["event.Drought", "event.Plague", "event.OreStrike"]:
		_ok(text.contains(kind), "a dear price has words for %s" % kind)


func _start(ch: Object) -> void:
	var roster: Array = []
	for s: Dictionary in ch.call(&"get_settlements"):
		roster.append({"id": int(s["id"]), "name": String(s["name"]), "biome": "temperate_meadow", "tier": int(s["tier"]), "population": int(s["population"])})
	roster.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["population"] > b["population"] if a["population"] != b["population"] else a["id"] < b["id"])
	var home := int(roster[0]["id"])
	var knobs := {"start.place": {"key": "start.place"}}
	var was := OS.get_environment("REALM_REGION")
	OS.set_environment("REALM_REGION", "0")
	var q := JourneyPlaces.new()
	q.about("old_empire", {"world.climate": "hot"}, 7)
	var hub: Dictionary = q.open(roster, ch.call(&"get_settlements"), 7, {"world.climate": "hot"}, knobs)[0]
	var land := HomeLandT.for_climate("hot", 7)
	_ok(String(hub["biome"]) == land and String(hub["picture"]).find("belorgard.jpg") < 0 and not String(hub["line"]).contains("forest at its back"), "the start page shows home as %s: %s" % [land, hub["line"]])
	_ok(q.land_of(home, home, "mixed_forest") == land and q.land_of(int(roster[1]["id"]), home, "mixed_forest") == "jungle", "the other towns in the climate")
	OS.set_environment("REALM_REGION", "1")
	q = JourneyPlaces.new()
	q.about("old_empire", {"world.climate": "warm"}, 7)
	var rules := JourneyPlaces.Knobs.world_rules("old_empire", {"world.climate": "warm"})
	var t0 := Time.get_ticks_msec()
	var first := q.open(roster, ch.call(&"get_settlements"), 7, rules, knobs, false)
	var took := Time.get_ticks_msec() - t0
	var silent := 0
	for r: Dictionary in roster.slice(1):
		silent += 1 if q.land_of(int(r["id"]), home, "mixed_forest") == "" else 0
	_ok(first.size() == 1 and silent == roster.size() - 1, "before the plan is made nothing is said of the other towns (asked in %d ms)" % took)
	await q.arrived
	var places := q.open(roster, ch.call(&"get_settlements"), 7, rules, knobs, false)
	var differ := 0
	for p: Dictionary in places.slice(1):
		differ += 0 if q.land_of(int(p["settlement_id"]), home, "mixed_forest") == String(p["biome"]) and String(p["biome"]) != "" else 1
	_ok(places.size() > 1 and differ == 0, "then the page names %d towns, each in its own land, after %d ms" % [places.size() - 1, Time.get_ticks_msec() - t0])
	OS.set_environment("REALM_REGION", was)
