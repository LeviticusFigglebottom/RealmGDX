extends SceneTree
## What a town of each size gets, over the worlds of the menu: one line of JSON for each settlement.
##   godot --headless --path game --script res://world/settlement/tools/zz_census.gd -- old_empire:1 free_cities:2
const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var names := preload("res://people/valley_names.gd")
	var hand := {}
	for p: String in names.canon()["people"]:
		hand[p] = true
	var places := {}
	for p2: String in (names.canon()["places"] as Dictionary).values():
		places[p2.to_lower()] = true
	for a: String in OS.get_cmdline_user_args():
		if not a.contains(":"):
			continue
		var d: RegionDesign = JourneyCountry.lay(int(a.get_slice(":", 1)), a.get_slice(":", 0), RegionSwitch.TOWNED)
		print("WORLD %s rev %d home_land '%s' settlements %d" % [a, d.country_rev, "", d.settlement_recs.size()])
		for rec: Dictionary in d.settlement_recs:
			var types := {}
			var trades := {}
			var homes := 0
			var bare := 0
			for b: Dictionary in rec["buildings"]:
				if String(b["role"]) == "ruin":
					continue
				if String(b["role"]) == "home":
					homes += 1
					var t := String(b.get(HouseTrades.KEY, ""))
					bare += int(t == "")
					trades[t] = int(trades.get(t, 0)) + 1
				else:
					types[String(b["type"])] = int(types.get(String(b["type"]), 0)) + 1
			var pieces := {}
			for c: Dictionary in rec.get("centre_pieces", []):
				pieces[String(c["type"])] = int(pieces.get(String(c["type"]), 0)) + 1
			var cast := SettlementPeople.cast(rec, d.seed_val)
			var fixed: Array = []
			var nameless := 0
			for r: Dictionary in cast["residents"]:
				nameless += int(String(r["name"]).strip_edges() == "")
				if hand.has(String(r["name"])):
					fixed.append(r["name"])
			var quarters: Array = (rec.get("town_quarters", rec.get("quarters", [])) as Array).map(func(q: Variant) -> String: return String((q as Dictionary).get("kind", "")) if q is Dictionary else str(q))
			print("REC " + JSON.stringify({"world": a, "id": rec["id"], "name": rec["name"], "tier": rec["tier"], "culture": rec["culture"], "pop": rec.get("population", 0), "wealth": rec.get("wealth", 0), "seat": str(rec.get("seat", "")), "founded": str(rec.get("founded_on", "")), "homes": homes, "bare": bare, "types": types, "trades": trades, "pieces": pieces, "quarters": quarters, "residents": (cast["residents"] as Array).size(), "nameless": nameless, "fixed": fixed, "fixed_place": places.has(String(rec["name"]).to_lower()), "misses": str(rec.get("misses", [])), "drill": str(rec).count("training_yard")}))
	quit(0)
