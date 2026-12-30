extends SceneTree
## The region's towns are planned once and kept while the hero goes from one to the next (TownLife._region_planned): the forty of them
## planned again at every arrival held the picture up.
##   TP1  three arrivals, one planning, and at each place the towns are those a new TownLife plans there
##   TP2  a record of the world changes (a town grows rich): planned anew at the next arrival, and again as a new TownLife plans them
##   TP2p planted: kept although the record changed, the difference is seen
##   TP3  replan() (a founded business) plans again whatever the records say
##   TP4  whose people a town is of is asked of the Chronicle once, and told right all the same: not another journey's, nor another
##        town's under the same number
##
## Run: godot --headless --path game --script res://world/townlife/tests/test_town_plans.gd

const SEED := 11

var _fails := 0


class Towns:
	extends TownLife
	# Another place is another town far off: what towns() goes by (its key) is no longer what it was, and nothing else is forgotten.
	var place := 1:
		set(p):
			if p != place:
				_tk_away = -1
				_towns_key = ""
			place = p
	var wealth := 1

	func valley_town(_lv: Node) -> Dictionary:
		return {"sid": "valley", "entity": 1, "name": "Town %d" % place, "tier": "village", "wealth": 1, "culture": "", "family": "", "trades": [],
			"facts": {}, "buildings": [], "places": [{"kind": "general_shop", "pos": Vector3.ZERO, "building_id": "valley:stall"}]}

	func region_towns(_lv: Node) -> Array:
		var out: Array = []
		for i in 6:
			var bs: Array = []
			var types := ["tavern", "smithy", "house", "temple", "warehouse", "mill", "bakery", "house"]
			for j in 4 + i:
				bs.append({"id": "b%d_%d" % [i, j], "type": types[(i + j) % types.size()], "pos": Vector3(i * 100.0, 0, j * 9.0), "district": "market", "role": "work" if j % 2 == 0 else "home"})
			out.append({"sid": "s%d" % (i + 1), "settlement_id": i + 1, "entity": i + 8, "name": "Overton %d" % i, "tier": ["village", "town", "city"][i % 3],
				"wealth": wealth if i == 2 else 1, "culture": "hearthfolk", "family": "anglo", "trades": ["grain"], "facts": {"walls": i > 2, "water": true, "temple": true}, "crises": [],
				"buildings": bs, "places": [], "own_people": true, "people": {"b%d_0" % i: ["Dagna Holt"]}})
		return out


class Realm:
	extends RefCounted
	var asked := 0
	var folk := 1
	var town := "Overton"

	func get_settlements() -> Array:
		return [{"id": 3, "name": town, "prosperity": 0.5}, {"id": 4, "name": "Netherby"}, {"id": 5, "name": "Elsewhere"}]

	func get_site_descriptor(id: int) -> Dictionary:
		asked += 1
		return {"culture": folk if id == 3 else 0}


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _fresh(place: int, wealth: int, lv: Node) -> Array:
	var t := Towns.new()
	t.place = place
	t.wealth = wealth
	return t.towns(lv)


func _run() -> void:
	var lv := Node.new()
	root.add_child(lv)
	var tl := Towns.new()
	var same := true
	var told := 0
	for p in [1, 2, 3]:
		tl.place = p
		same = same and tl.towns(lv) == _fresh(p, 1, lv)
		for e: Dictionary in tl.towns(lv):
			told += int(String(((e["town"] as Dictionary).get("identity", {}) as Dictionary).get("headline", "")) != "")
	_ok("TP1", same and tl.region_plans == 1 and told >= 3 and tl.businesses(lv).size() > 12,
		"three arrivals, one planning, the same towns as planned there", "%d plannings, %d businesses, %d headlines" % [tl.region_plans, tl.businesses(lv).size(), told])
	tl.place = 1
	tl.wealth = 3
	var rich := _fresh(1, 3, lv)
	_ok("TP2", tl.towns(lv) == rich and tl.region_plans == 2, "a town grown rich is planned anew at the next arrival", "%d plannings" % tl.region_plans)
	var deaf := Towns.new()
	deaf.towns(lv)
	deaf.wealth = 3
	deaf.place = 2
	deaf._region_recs = deaf.region_towns(lv)
	_ok("TP2p", deaf.towns(lv) != _fresh(2, 3, lv), "planted: kept although the record changed, it is seen")
	tl.replan()
	_ok("TP3", tl.towns(lv) == rich and tl.region_plans == 3, "replan() plans again")
	var plan := {"inputs": {"settlement_ids": [3, 4]}}
	var realm := Realm.new()
	var first := SettlementPlanner.facts_from(realm, plan)
	var again := SettlementPlanner.facts_from(realm, plan)
	var once := realm.asked == 2 and first == again and first.size() == 2 and String(first[3]["culture"]) == CultureRegistry.id_of(1)
	var other := Realm.new()
	other.folk = 2
	var theirs := String(SettlementPlanner.facts_from(other, plan)[3]["culture"])
	realm.town = "Newton"
	realm.folk = 0
	var renamed := String(SettlementPlanner.facts_from(realm, plan)[3]["culture"])
	_ok("TP4", once and theirs == CultureRegistry.id_of(2) and renamed == CultureRegistry.id_of(0),
		"whose people a town is of is asked once, and is its own", "%d asked, then %s, then %s" % [realm.asked, theirs, renamed])
	lv.free()
	print("RESULT town_plans %s" % ("ALL_PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(int(_fails > 0))
