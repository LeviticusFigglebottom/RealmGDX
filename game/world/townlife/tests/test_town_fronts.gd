extends SceneTree
## Cloud CT: signs and counters before the doors (TownFronts, towns/fronts.json), pure: the village and the town of three peoples, planned as
## a journey plans them.
##   TF1  of the businesses that live in a home nine in ten have something before the door that says what they sell; each says its own
##   TF2  nothing stands in a house, before another's door, on the square's pieces or in the middle of a street, and no two on one spot
##   TF3  the own door stays free: nothing within 0.8 m of it
##   TF4  a poor place has the poor counter, a well-off one the full
##   planted: TF1p without the data nobody says anything; TF2p a thing laid on the next house is found
##   godot --headless --path game --script res://world/townlife/tests/test_town_fronts.gd

const PW := preload("res://world/settlement/tests/test_place_works.gd")

var fails := 0


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


static func in_house(rec: Dictionary, p: Vector2) -> String:
	for b: Dictionary in rec["buildings"]:
		var to := p - Vector2(b["pos"])
		var h := SettlementPlanner.own_half(b)
		if absf(to.dot(SettlementPlanner.in_world(b, Vector2(1, 0)))) < h.x and absf(to.dot(SettlementPlanner.in_world(b, Vector2(0, 1)))) < h.y:
			return String(b["id"])
	return ""


func _run() -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var homes := 0
	var mute: Array = []
	var bad: Array = []
	var shut: Array = []
	var poor: Array = []
	var n := 0
	var first: Dictionary = {}
	for p: String in ["hearthfolk", "steppe_riders", "fenfolk"]:
		for e: Dictionary in PW.laid(bel, 1, p, [1, 2], RegionSwitch.GROUNDED).slice(0, 2):
			var rec: Dictionary = e["rec"]
			var name := "%s %s" % [p, rec["tier"]]
			var things := TownFronts.plan(rec, e["biz"], int(rec["wealth"]))
			n += things.size()
			first = rec
			var by := {}
			for b: Dictionary in rec["buildings"]:
				by[String(b["id"])] = b
			for z: Dictionary in e["biz"]:
				var own: Array = things.filter(func(x: Dictionary) -> bool: return x["bid"] == z["bid"])
				if String((by[z["building_id"]] as Dictionary)["role"]) == "home":
					homes += 1
					if own.is_empty():
						mute.append("%s: %s" % [name, z["kind"]])
				for x: Dictionary in own:
					if (x["pos"] as Vector2).distance_to(by[z["building_id"]]["door"]) < 0.8:
						shut.append("%s: %s" % [name, x["model"]])
					if bool(x["counter"]) and (TownFronts.doc()["poor_for"] as Array).has(z["kind"]) and (x["model"] == "front_poor") != (int(rec["wealth"]) == 0):
						poor.append("%s %d: %s" % [name, rec["wealth"], x["model"]])
			for i in things.size():
				var q: Vector2 = things[i]["pos"]
				var why := in_house(rec, q)
				for st: Dictionary in rec["streets"]:
					if SettlementPlanner.poly_dist(q, st["points"]) < 1.0:
						why = "the street"
				for k in i:
					if q.distance_to(things[k]["pos"]) < 0.5:
						why = things[k]["model"]
				if why != "":
					bad.append("%s: %s on %s" % [name, things[i]["model"], why])
	_ok("TF1", homes > 12 and mute.size() * 10 <= homes, "%d businesses in homes, %d with nothing before the door; %d things in all" % [homes, mute.size(), n], str(mute))
	_ok("TF2", bad.is_empty() and in_house(first, first["buildings"][0]["pos"]) != "", "nothing stands where it should not (planted: on a house it is found)", str(bad.slice(0, 6)))
	_ok("TF3", shut.is_empty(), "every door stays free", str(shut))
	_ok("TF4", poor.is_empty(), "a poor place has a plank, a well-off one its counter", str(poor))
	var was: Variant = TownFronts.doc()["kinds"]
	TownFronts.doc()["kinds"] = {}
	_ok("TF1p", TownFronts.plan(first, [{"bid": "x", "kind": "general_shop", "building_id": first["buildings"][0]["id"]}], 1).is_empty(), "planted: without its row a shop says nothing")
	TownFronts.doc()["kinds"] = was
	var signs := func(model: String, kind: String) -> Array:
		var r2: Dictionary = first.duplicate(true)
		r2["buildings"][0]["model"] = model
		return TownFronts.plan(r2, [{"bid": "x", "kind": kind, "building_id": r2["buildings"][0]["id"]}], 1).filter(func(x: Dictionary) -> bool: return not bool(x["counter"]))
	_ok("TF5", (signs.call("bank_house", "bank") as Array).is_empty() and (signs.call("cottage", "bank") as Array).size() == 1 and (signs.call("stable_yard", "inn") as Array).size() == 1,
		"a house that hangs its trade's sign gets no second one; an inn in a stable yard has its own", str(signs.call("cottage", "bank")))
	print("RESULT town_fronts %s" % ("ALL_PASS" if fails == 0 else "%d FAILED" % fails))
	quit(int(fails > 0))
