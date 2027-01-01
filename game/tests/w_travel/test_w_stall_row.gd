extends SceneTree
## Cloud W: what a row of stalls lays out (SettlementServices.wares_of, data settlement_people.json "stall_row").
##   SR1  every good of the table is one the market knows, and no list is empty
##   SR2  a timber town's twenty stalls sell four kinds or more, none on more than half of the stalls
##   SR3  the place's own good comes first; a keeper with a trade sells what his work makes; a workshop's door too
##   SR4  a hamlet's one stall keeps the place's own goods, a second lays out others, and even its temple's door sells; a town's temple does not
##   SR5  the same town lays out the same row twice; two peoples differ
##   SR7  what the road brings: the neighbours' goods, the nearest first, not what the place or its workshops make; those are the
##        first of the rounds, and the same row without neighbours is another
##   SR8  no name of a town's people or stalls, of any of the eleven peoples, shows the name rules' sign "~"
##   SR9  no house of a town is called by half a family's name ("Saint van Rietveen's", "ter Zwanmere's Infirmary")
##   SR10 nobody stands behind a single ware: the one his trade has beside it lies there too, on the same sort of boards, and who has two keeps
##        his two; planted: without it single wares are caught
##   SR6  planted: every stall with the place's goods (the row before) is caught by SR2's rule
## Exit code = failures. Run: godot --headless --path game --script res://tests/w_travel/test_w_stall_row.gd

var _failed := 0


func _ok(gate: String, cond: bool, label: String, detail := "") -> void:
	if not cond:
		_failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	var cf: Dictionary = SettlementPeople._data(SettlementPeople.PEOPLE_REL).get("stall_row", {})
	var lists: Array = (cf["rounds"] as Array) + (cf["by_work"] as Dictionary).values() + (cf["by_people"] as Dictionary).values()
	_ok("SR1", lists.all(func(l: Array) -> bool: return not l.is_empty() and l.all(func(g: Variant) -> bool: return ValleySurfaces.BASE_PRICES.has(StringName(str(g))))), "every ware of the table is one the market knows", "%d lists" % lists.size())

	var rec := _rec("canopy_kin")
	var c := _cast(20)
	var row := SettlementServices.wares_of(rec, c)
	_ok("SR2", _varied(row.slice(0, 20)), "twenty stalls of a timber town sell several kinds", str(row))
	_ok("SR3", row[0] == ["timber"] and row[3] == cf["by_work"]["smithy"] and row[20] == cf["by_work"]["granary"], "his own trade, and the workshop's door", "%s, %s, %s" % [row[0], row[3], row[20]])
	var small := SettlementServices.wares_of(rec, _cast(1))
	_ok("SR4", small == [["timber"], ["grain"], ["timber"]] and row[21] == [], "a hamlet's stall sells what the place brings forth, and so does its temple's door; a town's temple does not trade", str(small))
	var two := SettlementServices.wares_of(rec, _cast(2), ["stone"])
	_ok("SR4", two[0] == ["timber"] and two[1] == ["stone", "grain"], "a small place's second stall lays out something else, first what the road brings", str(two))
	_ok("SR5", row == SettlementServices.wares_of(rec, c) and row != SettlementServices.wares_of(_rec("imperial"), c), "the same row twice, another among another people")
	var before: Array = (c["stalls"] as Array).slice(0, 20).map(func(s: Dictionary) -> Array: return s["goods"])
	_ok("SR6", not _varied(before), "planted: twenty times the place's own goods is caught")
	var here := _rec("canopy_kin").merged({"pos": Vector2.ZERO, "name": "Here"})
	var near := [here, _neighbour("a", 900.0, ["stone", "ale"], "Stonebeck"), _neighbour("b", 400.0, ["luxury", "timber"], "Fairholt"), _neighbour("c", 1500.0, ["stone"], "Farstone"), _neighbour("d", 500.0, ["tools_weapons"], "Smithy's End")]
	var road := SettlementServices.road_brings(here, near)
	var by_road := SettlementServices.wares_of(here, c, road.keys())
	_ok("SR7", road == {"luxury": "Fairholt", "stone": "Stonebeck"} and road.keys() == ["luxury", "stone"] and by_road[1] == ["luxury"] and by_road[2] == ["stone"] and by_road[3] == row[3] and by_road != row and _varied(by_road.slice(0, 20)),
		"what the road brings stands on the shelves", "%s; %s" % [road, by_road.slice(0, 6)])
	var lone := func(w: Array) -> bool: return w.size() == 1
	var full := SettlementServices.with_beside(SettlementServices.with_staples(row))
	_ok("SR10", not full.any(lone) and full.size() == row.size() and full[3] == row[3] and full[21] == [] and range(row.size()).all(func(i: int) -> bool: return (full[i] as Array).slice(0, (row[i] as Array).size()) == row[i]), "no keeper of the town has a single ware, his own comes first", str(full))
	_ok("SR10", ValleySurfaces.BASE_PRICES.keys().all(func(g: StringName) -> bool: return ItemSources.keeper_for(SettlementServices.with_beside([[String(g)]])[0]) == ItemSources.keeper_for([String(g)]) and (SettlementServices.with_beside([[String(g)]])[0] as Array).size() == 2), "every good has one beside it, and his boards stay what they were")
	SettlementServices.planted_single = true
	_ok("SR10", SettlementServices.with_beside(SettlementServices.with_staples(row)).any(lone), "planted: as before, a keeper with a single ware is caught")
	SettlementServices.planted_single = false
	var signs: Array = []
	var told := 0
	for people: String in cf["by_people"]:
		var homes: Array = []
		for i in 60:
			homes.append({"id": "h%d" % i, "type": "cottage", "role": "home"})
		homes.append({"id": "w", "type": "smithy", "role": "work"})
		for r: Dictionary in SettlementPeople.cast({"id": "t_" + people, "culture": people, "wealth": 2, "goods": ["timber"], "buildings": homes, "centre_pieces": []}, 1)["residents"]:
			told += 1
			if String(r["name"]).contains("~") or String(r["name"]) != String(r["name"]).strip_edges() or String(r["name"]).contains("  "):
				signs.append(r["name"])
	_ok("SR8", signs.is_empty() and told > 1000, "eleven peoples' names show no sign of the rules", "%d names; %s" % [told, str(signs.slice(0, 5))])
	var cut: Array = []
	var houses := 0
	for people: String in cf["by_people"]:
		for sd in 8:
			for kid: String in TownCatalog.kind_ids():
				var b := TownModel._make(sd, {"entity": 900 + sd, "sid": "t", "name": "Eenddam", "culture": people, "own_people": true, "wealth": 2}, kid, 0, "b0", null)
				houses += 1
				for w: String in ["van ", "ter ", "of ", "the ", "~"]:
					if String(b["name"]).begins_with(w) or String(b["name"]).contains("Saint " + w):
						cut.append(b["name"])
	_ok("SR9", cut.is_empty() and houses > 1000, "a house goes by its keeper's given name", "%d houses; %s" % [houses, str(cut.slice(0, 5))])
	print("W_STALL_ROW_SUMMARY: failed=%d" % _failed)
	quit(_failed)


func _varied(row: Array) -> bool:
	var n := {}
	for goods: Array in row:
		for g: String in goods:
			n[g] = int(n.get(g, 0)) + 1
	return n.size() >= 4 and n.values().all(func(k: int) -> bool: return k * 2 <= row.size())


func _neighbour(id: String, x: float, goods: Array, nm: String) -> Dictionary:
	return {"id": id, "pos": Vector2(x, 0.0), "goods": goods, "name": nm}


func _rec(people: String) -> Dictionary:
	return {"id": "t", "culture": people, "goods": ["timber"], "buildings": [{"id": "b0", "type": "smithy"}, {"id": "b1", "type": "granary"}, {"id": "b2", "type": "temple"}]}


## `n` stalls of the market, the fourth kept by the smith and the rest by a priest; then the granary's door.
func _cast(n: int) -> Dictionary:
	var stalls: Array = []
	for i in n:
		stalls.append({"id": "t_s%d" % i, "piece": "market_stall", "piece_index": i, "goods": ["timber"], "seller": "p0" if i == 3 else "p2"})
	stalls.append({"id": "t_g", "building": "b1", "goods": ["timber"], "seller": "p1"})
	stalls.append({"id": "t_t", "building": "b2", "goods": ["timber"], "seller": "p2"})
	return {"stalls": stalls, "residents": [{"id": "p0", "work": "b0"}, {"id": "p1", "work": "b1"}, {"id": "p2", "work": "b2"}]}
