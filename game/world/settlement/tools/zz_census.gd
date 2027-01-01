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
		if a.begins_with("scan:"):
			_scan(a.get_slice(":", 1), int(a.get_slice(":", 2)), int(a.get_slice(":", 3)))
			continue
		var d: RegionDesign = _forced(a.get_slice(":", 1), int(a.get_slice(":", 2))) if a.begins_with("people:") else JourneyCountry.lay(int(a.get_slice(":", 1)), a.get_slice(":", 0), RegionSwitch.TOWNED)
		var places: Array = []
		print("WORLD %s rev %d home_land '%s' settlements %d" % [a, d.country_rev, "", d.settlement_recs.size()])
		var rows := {}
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
			var t := _town(rec, cast)
			var biz: Array = TownModel.plan_town(d.seed_val, t) if not rec.has("of") else []      # a parish's hamlet: its village keeps the book
			var kinds := {}
			var beds: Array = []
			for z: Dictionary in biz:
				kinds[String(z["kind"])] = int(kinds.get(String(z["kind"]), 0)) + 1
				if String(z["kind"]) == "inn":
					var at := (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b["id"]) == String(z["building_id"]))
					beds.append(String(at[0]["type"]) if not at.is_empty() else "?")
			if not biz.is_empty():
				places.append({"town": t, "businesses": biz, "residents": cast["residents"]})
			rows[String(t["sid"])] = null
			print("REC " + JSON.stringify({"sid": String(t["sid"]), "of": str(rec.get("of", "")), "biz": kinds, "beds": beds, "asks": str(rec.get("ruled_by", "")), "world": a, "id": rec["id"], "name": rec["name"], "tier": rec["tier"], "culture": rec["culture"], "pop": rec.get("population", 0), "wealth": rec.get("wealth", 0), "seat": str(rec.get("seat", "")), "founded": str(rec.get("founded_on", "")), "homes": homes, "bare": bare, "types": types, "trades": trades, "pieces": pieces, "quarters": quarters, "residents": (cast["residents"] as Array).size(), "nameless": nameless, "fixed": fixed, "fixed_place": places.has(String(rec["name"]).to_lower()), "misses": str(rec.get("misses", [])), "drill": str(rec).count("training_yard")}))
		var taught := TownSchools.plan_all(d.seed_val, places)
		for sid: String in taught:
			print("TEACH " + JSON.stringify({"world": a, "sid": sid, "schools": (taught[sid] as Array).map(func(q: Dictionary) -> String: return String(q["school"])), "skills": (taught[sid] as Array).map(func(q: Dictionary) -> Array: return q["skills"])}))
	quit(0)


static func _town(rec: Dictionary, cast: Dictionary) -> Dictionary:       # as TownLife.region_towns makes it
	var t := TownSizes.from_record(rec)
	t["own_people"] = true
	var vacant: Array = SettlementPeople.vacant_homes(rec)
	t["buildings"] = (t["buildings"] as Array).filter(func(bl: Dictionary) -> bool: return not vacant.has(String(bl["id"])))
	t["people"] = TownSizes.people_of(cast)
	return t


## Which peoples and sizes the menu's worlds have: no land is laid.
func _scan(preset: String, from: int, to: int) -> void:
	for sd in range(from, to + 1):
		var s := JourneyCountry.begin(sd, preset, RegionSwitch.TOWNED)
		var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
		var facts: Dictionary = SettlementPlanner.journey_inputs(s, plan)["facts"]
		var out := {}
		for h: Dictionary in plan["hamlets"]:
			var k := "%s %d" % [(facts.get(int(h.get("settlement_id", 0)), {}) as Dictionary).get("culture", "?"), int(h["tier"])]
			out[k] = int(out.get(k, 0)) + 1
		var all := {}
		for st: Dictionary in s.chronicle.call(&"get_settlements"):
			all[String(st.get("culture", "?"))] = int(all.get(String(st.get("culture", "?")), 0)) + 1
		print("SCAN %s:%d home %s country %s world %s" % [preset, sd, s.settlement_name(), out, all])


## A country of one people alone, its greatest town a metropolis.
func _forced(people: String, sd: int) -> RegionDesign:
	var s := JourneyCountry.begin(sd, "old_empire", RegionSwitch.TOWNED)
	var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
	var given: Dictionary = SettlementPlanner.journey_inputs(s, plan)
	var facts: Dictionary = given["facts"]
	for k: Variant in facts:
		facts[k]["culture"] = people
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(s.home_land_seed, &"temperate_meadow", false, s.home_land_rev)
	var d := RegionDesign.new()
	d.country_rev = s.country_rev
	d.settlement_facts = facts
	d.settlement_knobs = given.get("knobs", {})
	d.setup(bel, s.world_seed, plan, true)
	return d
