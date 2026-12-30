extends SceneTree
## Where the time of the settlement planner goes, step by step: milliseconds of each country's places, on this machine.
##   godot --headless --path game --script res://world/settlement/tools/plan_times.gd -- [seeds=1,2,3] [revs=2,3] [tiers=1,1,1]
## The first country is planned once unsaid (tables read, scripts loaded), then every seed in each revision.


const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	if args.has("tiers"):
		SettlementPlanner.tool_tiers = Array(String(args["tiers"]).split(",", false)).map(func(x: String) -> int: return x.to_int())
	var seeds := String(args.get("seeds", "1,2,3")).split(",", false)
	var revs := String(args.get("revs", "2,3")).split(",", false)
	_one(int(seeds[0]), int(revs[0]), false)
	for rev: String in revs:
		for sv: String in seeds:
			_one(int(sv), int(rev), true)
	print("PLAN_TIMES: done")
	quit()


func _one(sv: int, rev: int, say: bool) -> void:
	var s: ValleySession = JourneyCountry.begin(sv, "old_empire", rev)
	var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
	var given: Dictionary = SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(s.world_seed, s.active_settlement_id))
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(s.home_land_seed, &"temperate_meadow", false, s.home_land_rev)
	var d := RegionDesign.new()
	d.country_rev = rev
	d.settlement_facts = given.get("facts", {})
	d.settlement_knobs = given.get("knobs", {})
	d.variant_of = given.get("variant_of", Callable())
	d.ruined = given.get("ruined", {})
	var ck := {}
	var times := {}
	var t0 := Time.get_ticks_usec()
	var last := [t0]
	SettlementPlanner._Ctx.on_lap = func(what: String) -> void:
		var now := Time.get_ticks_usec()
		times[what] = int(times.get(what, 0)) + 1
		ck[what] = int(ck.get(what, 0)) + now - int(last[0])
		last[0] = now
	d.setup(bel, s.world_seed, plan, true)
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	SettlementPlanner._Ctx.on_lap = Callable()
	if not say:
		return
	var names := ck.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return int(ck[a]) > int(ck[b]))
	var all := 0
	for n: String in names:
		all += int(ck[n]) if n != "between places" else 0
	print("SETUP rev %d seed %d: %s" % [rev, sv, d.setup_split])
	print("TIME rev %d seed %d: %s | setup %.0f ms, planning %.0f ms, %.1f a place | %s" % [rev, sv,
		", ".join(d.settlement_recs.map(func(r: Dictionary) -> String: return "%s %s %d" % [r["tier"], r.get("shape", ""), (r["buildings"] as Array).size()])),
		ms, all / 1000.0, all / 1000.0 / maxf(d.settlement_recs.size(), 1.0), ", ".join(names.map(func(n: String) -> String: return "%s %.0f (%d)" % [n, int(ck[n]) / 1000.0, int(times[n])]))])
