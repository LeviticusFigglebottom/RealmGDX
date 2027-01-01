extends RefCounted
## The country of a journey as he meets it who begins one in the menu with this seed: the menu itself says where it begins, the Chronicle
## who lives there, by what, and what has befallen the places, and it is laid as the region's pager lays it. A tool or a suite that
## speaks of what a player meets lays its country here; RegionDesign.make_plan(seed) alone is a demonstration country with people of its own.


static func begin(sd: int, preset := "old_empire", rev := -1) -> ValleySession:
	var menu: Node = (load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	menu.call("start_new_game_flow", 1)
	menu.call("select_preset", preset)
	menu.call("set_world_seed", sd)
	var cfg: Dictionary = menu.call("launch_new_world")
	assert(bool(cfg.get("ok", false)), "the menu began no journey: %s" % cfg.get("error", ""))
	var s := ValleySession.new()
	var how := {"jump_in_year": 2, "player_slots": [0], "config_overrides": cfg["overrides"], "chronicle_state_hash": cfg["state_hash"], "opening_start": true, "journey_mode": "new_game"}
	for key: String in ["preset", "seed", "theme_id", "settlement_id", "background", "adopt_person", "chronicle", "creator", "experience", "country_rows"]:
		if cfg.has(key):
			how[key] = cfg[key]
	if rev >= 0:
		how["country_rev"] = rev
	s.boot(how)
	menu.queue_free()
	return s


static func lay(sd: int, preset := "old_empire", rev := -1) -> RegionDesign:
	return laid(begin(sd, preset, rev))


## The country of a journey that has begun, home where its `home_place` says.
static func laid(s: ValleySession) -> RegionDesign:
	var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
	var given: Dictionary = SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(s.world_seed, s.active_settlement_id))
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(s.home_land_seed, &"temperate_meadow", false, s.home_land_rev)
	var d := RegionDesign.new()
	d.country_rev = s.country_rev
	d.settlement_facts = given.get("facts", {})
	d.settlement_knobs = given.get("knobs", {})
	d.variant_of = given.get("variant_of", Callable())
	d.ruined = given.get("ruined", {})
	d.setup(bel, s.world_seed, plan, true)
	return d
