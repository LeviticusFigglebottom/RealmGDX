extends SceneTree
## Where a journey's home is (HomePlace; docs/cloud/HOME_ANYWHERE.md, step 2).
##   HP1 a journey begun in a town has that town for its home: its record, its settlement, its inn, smith, yard, board, gate and square
##   HP2 begun in Belorgard, or by a save without the word, its home is the basin
##   HP3 the word goes through a save and back; "any" and a place the country has not are settled when the country is planned
##   HP4 in country number 5 the dungeons grow harder by the way from HIS home, and the first mouth lies near it
##   godot --headless --path game --script res://world/settlement/tests/test_home_place.gd

const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")
var fails := 0


func _ok(id: String, c: bool, what: String, more := "") -> void:
	print("%s %s %s%s" % ["PASS" if c else "FAIL", id, what, "" if c or more == "" else "  [%s]" % more])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var s := JourneyCountry.begin(1, "dark_age", RegionSwitch.TOWNED)
	_ok("HP2", HomePlace.id_of(s) == "" and HomePlace.asked({}) == "" and HomePlace.asked({"start.place": "hub"}) == "", "a journey that asks for nothing begins in the basin", HomePlace.id_of(s))
	var d := _lay(s)
	var at := HomePlace.of(s, d)
	_ok("HP2b", at["kind"] == "basin" and at["pos"] == Vector2.ZERO and (at["places"] as Dictionary).has("inn") and (at["places"] as Dictionary).has("yard"), "the basin answers with its own places", str(at["places"].keys()))
	var near_basin := String((HomePlace.mouth(d, Vector2.ZERO) as Dictionary).get("site", ""))
	var town: Dictionary = {}
	for rec: Dictionary in d.settlement_recs:
		if ["town", "city"].has(String(rec["tier"])):
			town = rec
	s.home_place = String(town["hamlet_id"])
	var d2 := _lay(s)
	var h := HomePlace.of(s, d2)
	var lacks := ["inn", "shop", "smith", "healer", "temple", "yard", "board", "square"].filter(func(r: String) -> bool: return not (h["places"] as Dictionary).has(r))
	_ok("HP1", h["kind"] == "town" and h["name"] == town["name"] and int(h["settlement_id"]) == int(town["settlement_id"]) and lacks.is_empty(), "a journey begun in %s has it for its home, with all a beginning needs" % town["name"], str(lacks))
	var far := (h["places"] as Dictionary).values().filter(func(p: Dictionary) -> bool: return (p["pos"] as Vector2).distance_to(h["pos"]) > 400.0)
	_ok("HP1b", far.is_empty(), "and each stands in it", str(far))
	_ok("HP1c", str(HomePlace.of(s, d2)) == str(h), "asked twice it says the same")
	var m: Dictionary = h["mouth"]
	var ways := {}
	for site: Dictionary in d2.plan["sites"]:
		ways[String(site["id"])] = float(site.get("way_m", INF))
	_ok("HP4", not m.is_empty() and (m["pos"] as Vector2).distance_to(h["pos"]) < (m["pos"] as Vector2).length() and is_equal_approx(float(ways[m["site"]]), float(m["way_m"])),
		"the first dungeon on the way from %s lies nearer to it than to the basin (%s; from the basin it is %s)" % [h["name"], m, near_basin])
	s.home_place = "any"
	_lay(s)
	var drawn := s.home_place
	s.home_place = "any"
	_lay(s)
	_ok("HP3", drawn.begins_with("hamlet_") and drawn == s.home_place, "a place left to the seed is settled, and the same on every run", "%s, then %s" % [drawn, s.home_place])
	s.home_place = "hamlet_77"
	_lay(s)
	_ok("HP3b", s.home_place == "", "a place this country has not is the basin", s.home_place)
	s.home_place = String(town["hamlet_id"])
	var kept: Dictionary = s._valley_adapter.save_shared_dict()
	_ok("HP3c", String(kept.get(HomePlace.KEY, "")) == s.home_place, "the save carries the word", str(kept.get(HomePlace.KEY)))
	s.home_place = ""
	s._valley_adapter.load_shared_dict(kept)
	_ok("HP3e", s.home_place == String(town["hamlet_id"]), "and is read back", s.home_place)
	kept.erase(HomePlace.KEY)
	s._valley_adapter.load_shared_dict(kept)
	_ok("HP3d", s.home_place == "", "planted: a save without it has its home in the basin, whatever its settings ask for", s.home_place)
	print("test_home_place: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(mini(fails, 1))


func _lay(s: ValleySession) -> RegionDesign:
	return JourneyCountry.laid(s)
