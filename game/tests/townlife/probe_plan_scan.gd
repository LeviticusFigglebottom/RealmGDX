extends SceneTree
## Probe (not a test): the towns and business kinds of the country of each seed, planned without building the valley
## (the path test_config_region_reach proves equal to the full build).
##   godot --headless --path game --script res://tests/townlife/probe_plan_scan.gd -- seeds=1,2,5 [k:rule=value ...] [year=2] [siege_days=0: which of them the Chronicle besieges]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds: PackedStringArray = ["5"]
	var knobs := {}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.get_slice("=", 1).split(",")
		elif a.begins_with("k:"):
			knobs[a.substr(2).get_slice("=", 0)] = a.get_slice("=", 1)
	var year := 2
	var days := 0
	for a2: String in OS.get_cmdline_user_args():
		if a2.begins_with("year="):
			year = int(a2.get_slice("=", 1))
		elif a2.begins_with("siege_days="):
			days = int(a2.get_slice("=", 1))
	for sd: String in seeds:
		var wseed := int(sd)
		var t0 := Time.get_ticks_msec()
		var s := ValleySession.new()
		var boot := s.boot({"seed": wseed, "player_slots": [0], "jump_in_year": year, "config_overrides": knobs})
		if not bool(boot.get("ok", false)):
			print("SEED %d boot failed %s" % [wseed, String(boot.get("error", ""))])
			continue
		var h: Dictionary = s.valley_map.hamlets[0]
		var land := ValleyLandscapeBuilder.new()
		land.prepare(int(s.world_seed), StringName(String(h["biome"])), false)
		var plan := RegionDesign.plan_for(s, int(h["settlement_id"]), int(s.world_seed), {})
		var settle := SettlementPlanner.journey_inputs(s, plan)
		var d := RegionDesign.new()
		d.settlement_facts = settle.get("facts", {})
		d.settlement_knobs = settle.get("knobs", {})
		d.setup(land, int(s.world_seed), plan, true)
		for r: Dictionary in d.settlement_recs:
			var row: Dictionary = (d.settlement_facts as Dictionary).get(int(r.get("settlement_id", 0)), {})
			var t := TownSizes.from_record(r, row)
			t["own_people"] = true
			var kinds := {}
			for b: Dictionary in TownModel.plan_town(wseed, t):
				kinds[String(b["kind"])] = true
			print("SEED %d %s %s %s w%d kinds %d lacks %s crises %s" % [wseed, r["name"], r.get("tier", ""), r["culture"], int(t["wealth"]), kinds.size(),
				str(TownCatalog.kind_ids().filter(func(k: String) -> bool: return not kinds.has(k))) if kinds.size() > 15 else "-",
				str(TownSizes.live_crises(s.chronicle, int(r.get("settlement_id", 0))))])
		var was := {}
		for day in days:
			s.chronicle.call(&"advance_days", 1)
			for st: Dictionary in (s.chronicle.call(&"get_settlements") as Array):
				for r2: Dictionary in d.settlement_recs:
					if int(r2.get("settlement_id", 0)) == int(st["id"]) and bool(st["besieged"]) != was.has(r2["name"]):
						print("SEED %d %s siege %s on day %d" % [wseed, r2["name"], "begins" if bool(st["besieged"]) else "ends", day + 1])
						if bool(st["besieged"]):
							was[r2["name"]] = day
						else:
							was.erase(r2["name"])
		print("SEED %d took %d ms" % [wseed, Time.get_ticks_msec() - t0])
		s.release()
	quit(0)
