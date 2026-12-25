extends "res://tests/townlife/probe_near_places.gd"
## Probe (not a test): who teaches in the places of the near country, planned without building the valley: the table of docs/cloud/sk/reach/schools.md.
##   godot --headless --path game --script res://tests/sk/probe_sk_schools.gd -- seeds=1,2,3 [preset=old_empire]


func _seed(wseed: int, _short: bool, preset: String) -> void:
	var s := ValleySession.new()
	if not bool(s.boot({"seed": wseed, "player_slots": [0], "preset": preset, "config_overrides": {}}).get("ok", false)):
		return
	var h: Dictionary = s.valley_map.hamlets[0]
	var land := ValleyLandscapeBuilder.new()
	land.prepare(int(s.world_seed), StringName(String(h["biome"])), false)
	var plan := RegionDesign.plan_for(s, int(h["settlement_id"]), int(s.world_seed), {})
	var settle := SettlementPlanner.journey_inputs(s, plan)
	var d := RegionDesign.new()
	d.settlement_facts = settle.get("facts", {})
	d.settlement_knobs = settle.get("knobs", {})
	d.setup(land, int(s.world_seed), plan, true)
	var places: Array = []
	for r: Dictionary in d.settlement_recs:
		var t := TownSizes.from_record(r, (d.settlement_facts as Dictionary).get(int(r.get("settlement_id", 0)), {}))
		var cast := SettlementPeople.cast(r, d.seed_val)
		t["own_people"] = true
		t["people"] = TownSizes.people_of(cast)
		var bizs := TownModel.plan_town(wseed, t)
		places.append({"town": t, "businesses": bizs, "residents": cast["residents"], "n": (r["buildings"] as Array).size()})
	var t0 := Time.get_ticks_usec()
	var all := TownSchools.plan_all(wseed, places)
	print("COUNTRY %d planned in %d us" % [wseed, Time.get_ticks_usec() - t0])
	for e: Dictionary in places:
		var t2: Dictionary = e["town"]
		print("PLACE %d %s, %s, %s, %s, %d houses" % [wseed, t2["name"], t2["tier"], t2["culture"], t2["trades"], e["n"]])
		for x: Dictionary in all[t2["sid"]]:
			print("   %s: %s, %s: %s %s to %d%s" % [x["school"], x["who"], x["house"] if x["house"] != "" else "at home", x["skills"], x["magic"], x["level"], ", by night" if x["dark"] else ""])
	s.release()
