extends SceneTree
## Whose house it is (HouseTrades; data/world/house_trades.json) in countries laid in quarters:
##   HT1  every home has a trade of the table, and one that lives in its quarter or belongs to its people
##   HT2  no two homes next door to each other have the same (one in twenty at the most, where a row is short)
##   HT3  a town has many: at least a third as many trades as homes, or fifteen
##   HT4  no more of a rare one than its `most` lets there be
##   HT5  somebody grown lives in each home that is lived in, and in nine of ten he who has the trade stays at it
##   HT6  planned and cast twice it is the same; an older country (number 3) has none and its people are who they were
##   HT7  the table: every trade named has its row, three things in its room, its mark and its standing
##   Planted: everybody a seamstress is seen by HT2, HT3 and HT4.
##   godot --headless --path game --script res://world/settlement/tests/test_house_trades.gd [-- only=old_empire:1]

const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")

var fails := 0


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


static func homes(rec: Dictionary) -> Array:
	return (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b["role"]) == "home")


static func same_next_door(rec: Dictionary) -> int:
	var hs := homes(rec)
	var n := 0
	for i in hs.size():
		for k in i:
			if String(hs[i][HouseTrades.KEY]) == String(hs[k][HouseTrades.KEY]) and (hs[i]["pos"] as Vector2).distance_to(hs[k]["pos"]) < HouseTrades.NEAR_M:
				n += 1
				break
	return n


static func kinds(rec: Dictionary) -> Dictionary:
	var out := {}
	for b: Dictionary in homes(rec):
		out[String(b[HouseTrades.KEY])] = int(out.get(String(b[HouseTrades.KEY]), 0)) + 1
	return out


static func too_many(rec: Dictionary) -> Array:
	var had := kinds(rec)
	var n := homes(rec).size()
	return had.keys().filter(func(k: String) -> bool: return int(had[k]) > maxi(1, ceili(float(n) / float(HouseTrades.table()["trades"][k]["most"]))) + 1)


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var t := HouseTrades.table()
	var bad: Array = []
	var named := {}
	for part: String in ["quarters", "folk"]:
		for row: Array in (t[part] as Dictionary).values():
			for id: String in row:
				named[id] = true
	for id2: String in named:
		var tr: Dictionary = (t["trades"] as Dictionary).get(id2, {})
		if tr.is_empty() or (tr["room"] as Array).size() != 3 or String(tr["mark"]) == "" or int(tr["standing"][0]) > int(tr["standing"][1]):
			bad.append(id2)
	for q: String in SettlementPlanner.quartered_rules()["quarters"]["kinds"]:
		if q != "castle" and not (t["quarters"] as Dictionary).has(q):
			bad.append("quarter " + q)
	_ok("HT7", bad.is_empty() and (t["trades"] as Dictionary).keys().all(func(k: String) -> bool: return named.has(k)), "%d trades, each with its room" % named.size(), str(bad))
	var list := "old_empire:1"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			list = a.trim_prefix("only=")
	for j: String in list.split(","):
		var d: RegionDesign = JourneyCountry.lay(int(j.get_slice(":", 1)), j.get_slice(":", 0), RegionSwitch.TOWNED)
		var none: Array = []
		var strange: Array = []
		var near := 0
		var all := 0
		var few: Array = []
		var rich: Array = []
		var idle := 0
		var empty: Array = []
		var big: Dictionary = {}
		for rec: Dictionary in d.settlement_recs:
			var cast := SettlementPeople.cast(rec, d.seed_val)
			var free := SettlementPeople.vacant_homes(rec)
			for b: Dictionary in homes(rec):
				all += 1
				var id3 := String(b.get(HouseTrades.KEY, ""))
				if not (t["trades"] as Dictionary).has(id3):
					none.append(b["id"])
				elif not ((t["quarters"] as Dictionary).get(HouseTrades.kind_at(b), []) as Array).has(id3) and not (t["quarters"]["any"] as Array).has(id3) and not ((t["folk"] as Dictionary).get(rec["culture"], []) as Array).has(id3):
					strange.append("%s %s in %s" % [b["id"], id3, HouseTrades.kind_at(b)])
				if free.has(String(b["id"])):
					continue
				var k := HouseTrades.keeper(cast, b)
				if k.is_empty():
					empty.append(b["id"])
				if not (cast["residents"] as Array).any(func(r: Dictionary) -> bool: return String(r["home"]) == String(b["id"]) and String(r.get("trade", "")) == id3):
					idle += 1
			near += same_next_door(rec)
			rich.append_array(too_many(rec).map(func(x: String) -> String: return "%s %s" % [rec["name"], x]))
			if homes(rec).size() >= 20 and kinds(rec).size() < mini(15, homes(rec).size() / 3):
				few.append("%s: %d in %d homes" % [rec["name"], kinds(rec).size(), homes(rec).size()])
			if big.is_empty() or homes(rec).size() > homes(big).size():
				big = rec
		_ok("HT1", none.is_empty() and strange.is_empty() and all > 50, "%s: %d homes have a trade of their quarter" % [j, all], str(none.slice(0, 6) + strange.slice(0, 6)) if not (none.is_empty() and strange.is_empty()) else "")
		_ok("HT2", near * 20 <= all, "%s: %d of them have one next door that does the same" % [j, near])
		_ok("HT3", few.is_empty(), "%s: %s has %d trades in %d homes" % [j, big["name"], kinds(big).size(), homes(big).size()], str(few))
		_ok("HT4", rich.is_empty(), "%s: none too often" % j, str(rich))
		_ok("HT5", empty.is_empty() and idle * 10 <= all, "%s: a keeper in every house, %d of %d with nobody at its trade" % [j, idle, all], str(empty.slice(0, 6)))
		print("     %s %s" % [big["name"], kinds(big)])
		var twice := var_to_str(big["buildings"]) + str(SettlementPeople.cast(big, d.seed_val)["hash"])
		var again: Dictionary = big.duplicate(true)
		for b2: Dictionary in again["buildings"]:
			b2.erase(HouseTrades.KEY)
		HouseTrades.settle(again, d.seed_val)
		_ok("HT6", var_to_str(again["buildings"]) + str(SettlementPeople.cast(again, d.seed_val)["hash"]) == twice, "%s: twice the same" % j)
		HouseTrades.planted = "same"
		HouseTrades.settle(again, d.seed_val)
		HouseTrades.planted = ""
		_ok("P1", same_next_door(again) * 20 > homes(again).size() and kinds(again).size() == 1 and not too_many(again).is_empty(), "planted: a town of seamstresses is seen")
	var old: RegionDesign = JourneyCountry.lay(1, "old_empire", RegionSwitch.GROUNDED)
	_ok("HT6", old.settlement_recs.all(func(r: Dictionary) -> bool: return (r["buildings"] as Array).all(func(b: Dictionary) -> bool: return not b.has(HouseTrades.KEY)) and (SettlementPeople.cast(r, old.seed_val)["residents"] as Array).all(func(p: Dictionary) -> bool: return not p.has("trade"))), "a country of number 3 has none")
	print("test_house_trades: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(int(fails > 0))
