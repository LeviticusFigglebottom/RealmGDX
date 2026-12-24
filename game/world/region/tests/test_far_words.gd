extends SceneTree
## The words for what lies down the road in the wide country (TownWorld.road_facts, world.far.*, the road post's great_*): a city by name
## and quarter; where these parts have none, that and the nearest thing to one, in the voice of each kind of rule. Nothing unfilled,
## nothing said that is not so. Planted: a village called a city, a quarter turned about.
##   godot --headless --path game --script res://world/region/tests/test_far_words.gd

const TW := preload("res://people/town_world.gd")
const Cost := preload("res://world/region/tools/wide_cost.gd")
const RULES := ["none", "colony", "free_city", "council", "theocracy", "chiefdom", "vast", "feuding", "crown"]

var passed := 0
var failed := 0


class Vm extends RefCounted:
	var hamlets: Array = []


class S extends RefCounted:
	var valley_map: Object


func _ok(c: bool, what: String, detail := "") -> void:
	passed += 1 if c else 0
	failed += 0 if c else 1
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	_run.call_deferred()


func _session(city_tier: int) -> S:
	var vm := Vm.new()
	vm.hamlets = [{"settlement_id": 1, "name": "Home", "pos_m": Vector2.ZERO}, {"settlement_id": 2, "name": "Smallby", "pos_m": Vector2(300, 500)},
		{"settlement_id": 3, "name": "Marketon", "pos_m": Vector2(-1200, -1200), "part": "town", "plan_tier": 2},
		{"settlement_id": 4, "name": "Greatholm", "pos_m": Vector2(2300, 2400), "part": "city", "plan_tier": city_tier}]
	var s := S.new()
	s.valley_map = vm
	return s


## A line filled as the grammar fills it, and what is wrong with it.
func _fault(line: String, facts: Dictionary) -> String:
	var out := line
	for k: String in facts:
		out = out.replace("{world.%s}" % k, str(facts[k]))
	if out.contains("{"):
		return "unfilled: " + out
	if bool(facts["far_real"]) == false and (out.contains(String(facts["far_city"]) + ", a city")):
		return "calls a town a city: " + out
	return ""


## The fingerposts of a whole wide country: an arm whose road leaves it names the place of the Chronicle it leads to.
func _posts() -> void:
	var named := 0
	var arms := 0
	var wrong := PackedStringArray()
	for s: int in [1, 2]:
		var got: Dictionary = Cost.lay("old_empire", s, 1)
		var d: RegionDesign = got["design"]
		var beyond := {}
		for b: Dictionary in d.plan["wide"]["beyond"]:
			beyond[String(b["name"])] = Vector2(b["x"], b["z"]).normalized()
		for h: Dictionary in d.plan["hamlets"]:
			if beyond.has(String(h["name"])):
				wrong.append("%s has ground here and is said to lie beyond" % h["name"])
		for told: bool in [true, false]:
			if not told:
				(d.plan["wide"] as Dictionary).erase("beyond")
			var rs := RegionRoadside.new()
			rs.setup(d, s)
			for it: Dictionary in rs.items:
				for a: Dictionary in it.get("arms", []):
					if not String(a["ref"]).begins_with("edge_"):
						continue
					var is_place := beyond.has(String(a["text"]))
					arms += 1 if told else 0
					named += 1 if told and is_place else 0
					if told and is_place and (beyond[String(a["text"])] as Vector2).dot((rs.node_pos[a["ref"]] as Vector2).normalized()) < 0.766:
						wrong.append("%s is not that way" % a["text"])
					if not told and is_place:
						wrong.append("planted: a plan that names nothing beyond has %s on a post" % a["text"])
		if got["chronicle"] is Object and not got["chronicle"] is RefCounted:
			(got["chronicle"] as Object).free()
	_ok(named > 0 and wrong.is_empty(), "the posts name the places beyond the country, where their roads go", "%d of %d arms that leave it name one; %s" % [named, arms, "; ".join(wrong)])


func _run() -> void:
	for d: Array in [[Vector2(0, -5), "north"], [Vector2(5, -5), "north-east"], [Vector2(5, 0), "east"], [Vector2(5, 5), "south-east"], [Vector2(0, 5), "south"], [Vector2(-5, 5), "south-west"], [Vector2(-5, 0), "west"], [Vector2(-5, -5), "north-west"]]:
		_ok(TW.way_word(d[0]) == d[1], "%s is %s" % [str(d[0]), d[1]], TW.way_word(d[0]))
	var real := TW.road_facts(_session(3), 1)
	_ok(real.get("far_city") == "Greatholm" and real["far_real"] and real["far_way"] == "south-east" and real["far_town_way"] == "north-west" and not real["far_here"], "from home: the city by name and quarter, the town too", str(real))
	var there := TW.road_facts(_session(3), 4)
	_ok(there["far_here"] and there.get("far_town_way") == "north-west", "in the city itself it is the one he stands in")
	var none := TW.road_facts(_session(2), 1)
	_ok(not none["far_real"], "a greatest place that is a town is not called a city")
	var near := _session(3)
	for h: Dictionary in (near.valley_map as Vm).hamlets:
		h.erase("part")
	_ok(TW.road_facts(near, 1).is_empty(), "the near country has no such facts, and nobody is asked")
	var sym: Dictionary = (ThemeData.load_json("dialogue/world.json") as Dictionary)["symbols"]
	var bad := PackedStringArray()
	var kinds := {}
	for f: Dictionary in [real, none]:
		for key: String in sym:
			if not key.begins_with("world.far.") or key.begins_with("world.far.none") == bool(f["far_real"]) and key != "world.far.town":
				continue
			for line: Variant in sym[key]:
				var fault := _fault(String(line), f)
				if fault != "":
					bad.append(key + ": " + fault)
	_ok(bad.is_empty(), "every line is filled by the facts there are", "; ".join(bad))
	for r: String in RULES:
		kinds[str(sym.get("world.far.none." + r, r))] = true
		_ok(sym.has("world.far.none." + r) and (sym["world.far.none." + r] as Array).size() >= 2, "a land ruled by '%s' has its own words" % r)
	_ok(kinds.size() == RULES.size(), "and no two the same")
	var words: Dictionary = (DataRoot.load_json(ValleyRoadTravel.DATA_PATH) as Dictionary)["words"]
	var miss := RULES.filter(func(r: String) -> bool: return not String(words.get("great_none_" + r, "")).contains("{city}") or not String(words["great_none_" + r]).contains("{way}"))
	_ok(miss.is_empty() and String(words["great_city"]).contains("a city"), "the road post has its line for each", str(miss))
	_ok(_fault("{world.far_city}, a city, {world.far_way}", none) != "", "planted: a town called a city is caught")
	_ok(_fault("{world.far_town} and {world.nowhere}", real) != "", "planted: a name nobody fills is caught")
	_posts()
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
