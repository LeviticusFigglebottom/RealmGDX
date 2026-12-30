extends SceneTree
## Is an old journey's country still the same, bit for bit? Lays the country of a journey begun with each seed under each number and prints
## one sum a line: every key of the plan, every key of every settlement's record and of every site, and every page's ground, cover and lie.
## Run it on two commits (the file stands alone, copy it into the older one) and `diff` what begins with SUM:
##   REALM_REGION=1 godot --headless --path game --script res://world/region/tools/country_sums.gd -- [seeds=1,6] [revs=0,1,2] [pages=1] [ground=3]
## ground= is the number of the ground the journey was begun on (ValleySession.home_land_rev): where the older commit had an older one, say it on both.

var _n := 0
var _ground := -1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	_ground = int(args.get("ground", "-1"))
	for sv: String in String(args.get("seeds", "1,6")).split(",", false):
		for rv: String in String(args.get("revs", "0,1,2")).split(",", false):
			_n = 0
			var d := _lay(int(sv), int(rv))
			var at := "s%s r%s" % [sv, rv]
			for k: Variant in d.plan:
				_say("%s plan.%s" % [at, k], d.plan[k])
			for rec: Dictionary in d.settlement_recs:
				for k: Variant in rec:
					_say("%s place %s.%s" % [at, rec.get("hamlet_id", "?"), k], rec[k])
			for i in d.sites.size():
				var st: Dictionary = d.sites[i]
				for k: Variant in st:
					_say("%s site %d.%s" % [at, i, k], st[k])
			var pages := 0
			if String(args.get("pages", "1")) == "1":
				for p: Vector2i in _pages(d):
					var f := RegionPageField.new()
					f.setup_page(d, p, int(sv))
					f.build_page()
					_say("%s page %s.ground" % [at, p], f.tiles_h)
					_say("%s page %s.cover" % [at, p], f.tiles_m)
					_say("%s page %s.lie" % [at, p], f.get("tiles_r"))
					pages += 1
			print("DONE %s: %d places, %d sites, %d pages, %d sums" % [at, d.settlement_recs.size(), d.sites.size(), pages, _n])
	quit()


## The country as the menu begins it (settlement/tools/journey_country.gd, which older commits do not have).
func _lay(sd: int, rev: int) -> RegionDesign:
	var menu: Node = (load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	menu.call("start_new_game_flow", 1)
	menu.call("select_preset", "old_empire")
	menu.call("set_world_seed", sd)
	var cfg: Dictionary = menu.call("launch_new_world")
	assert(bool(cfg.get("ok", false)), "the menu began no journey: %s" % cfg.get("error", ""))
	var s := ValleySession.new()
	var how := {"jump_in_year": 2, "player_slots": [0], "config_overrides": cfg["overrides"], "chronicle_state_hash": cfg["state_hash"], "opening_start": true, "journey_mode": "new_game", RegionSwitch.KEY: rev}
	for key: String in ["preset", "seed", "theme_id", "settlement_id", "background", "adopt_person", "chronicle", "creator", "experience"]:
		if cfg.has(key):
			how[key] = cfg[key]
	if _ground >= 0:
		how["home_land_rev"] = _ground
	s.boot(how)                                    # (the menu's own rows are those of a new journey's number: left out, the number asked for plans its own)
	menu.queue_free()
	var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
	var given: Dictionary = SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(s.world_seed, s.active_settlement_id))
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(s.home_land_seed, &"temperate_meadow", false, s.home_land_rev)
	var d := RegionDesign.new()
	d.country_rev = s.country_rev
	d.settlement_facts = given.get("facts", {})
	d.settlement_knobs = given.get("knobs", {})
	d.variant_of = given.get("variant_of", Callable())
	d.set("ruined", given.get("ruined", {}))
	var read := DataRoot.files_read
	var t0 := Time.get_ticks_msec()
	d.setup(bel, s.world_seed, plan, true)
	print("LAID s%d r%d: %d ms, %d files read" % [sd, rev, Time.get_ticks_msec() - t0, DataRoot.files_read - read])
	if d.country_rev != rev:
		print("FAIL asked for number %d, was given %d" % [rev, d.country_rev])
	return d


## The pages its places stand on.
func _pages(d: RegionDesign) -> Array:
	var out := {}
	for st: Dictionary in d.sites:
		var p := RegionGrid.page_at((st["pos"] as Vector2).x, (st["pos"] as Vector2).y)
		if p != Vector2i.ZERO:
			out[p] = true
	var ks := out.keys()
	ks.sort()
	return ks


func _say(what: String, v: Variant) -> void:
	_n += 1
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(var_to_bytes(_plain(v)))
	print("SUM %s %s" % [what, ctx.finish().hex_encode().substr(0, 16)])


## Dictionaries by the order of their keys' names, objects by their class: what is left says the same in every run.
static func _plain(v: Variant) -> Variant:
	if v is Dictionary:
		var ks: Array = (v as Dictionary).keys()
		ks.sort_custom(func(a: Variant, b: Variant) -> bool: return var_to_str(a) < var_to_str(b))
		return ks.map(func(k: Variant) -> Array: return [k, _plain(v[k])])
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _plain(x))
	if v is Object:
		return (v as Object).get_class()
	if v is Callable:
		return "callable"
	return v
