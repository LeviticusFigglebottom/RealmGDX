extends SceneTree
## Cloud W: what a row of stalls lays out (SettlementServices.wares_of, data settlement_people.json "stall_row").
##   SR1  every good of the table is one the market knows, and no list is empty
##   SR2  a timber town's twenty stalls sell four kinds or more, none on more than half of the stalls
##   SR3  the place's own good comes first; a keeper with a trade sells what his work makes; a workshop's door too
##   SR4  a hamlet of three stalls keeps the place's own goods, and even its temple's door sells; a town's temple does not
##   SR5  the same town lays out the same row twice; two peoples differ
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
	_ok("SR5", row == SettlementServices.wares_of(rec, c) and row != SettlementServices.wares_of(_rec("imperial"), c), "the same row twice, another among another people")
	var before: Array = (c["stalls"] as Array).slice(0, 20).map(func(s: Dictionary) -> Array: return s["goods"])
	_ok("SR6", not _varied(before), "planted: twenty times the place's own goods is caught")
	print("W_STALL_ROW_SUMMARY: failed=%d" % _failed)
	quit(_failed)


func _varied(row: Array) -> bool:
	var n := {}
	for goods: Array in row:
		for g: String in goods:
			n[g] = int(n.get(g, 0)) + 1
	return n.size() >= 4 and n.values().all(func(k: int) -> bool: return k * 2 <= row.size())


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
