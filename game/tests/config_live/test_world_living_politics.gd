extends SceneTree
## docs/VISION.md section 4: every New Journey world stays alive. politics.model = living runs the living politics
## (towns rising against an over-stretched crown, wars for a few towns, the share cap in play) on any map; the
## schema default stays auto, so the Chronicle's goldens keep their meaning.
##   LP1  the schema has politics.model (auto, living), default auto; New Journey's rules start it at living and hand
##        it to the Chronicle untouched; a player who picks auto hands auto
##   LP2  the same free_cities world, seed 1, 60 years: auto (classic politics) ends as one realm; living keeps two or
##        more standing
##   LP3  the menu's own path: the world New Journey grows (M6WatchMode.start_world with the rules page's sets) runs
##        living politics: after 60 years more than one realm holds towns
##   godot --headless --path game --script res://tests/config_live/test_world_living_politics.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")


func _initialize() -> void:
	_go.call_deferred()


func _standing(ch: Object) -> int:
	var n := 0
	for r: Dictionary in ch.call(&"get_realms"):
		if bool(r.get("alive", false)) and int(r.get("settlements", 0)) > 0:
			n += 1
	return n


func _world(sets: Dictionary) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("free_cities"), 1, DataRoot.schema_path(), sets))
	if not ok:
		return null
	ch.call(&"run_years", 60)
	return ch


func _go() -> void:
	var u = U.new("world_living_politics")
	# LP1
	var cfg := M6SchemaConfig.new()
	u.check(bool(cfg.load_all().get("ok", false)), "the schema loads")
	var kd := cfg.get_knob_def("politics.model")
	u.check(not kd.is_empty() and String(kd.get("default", "")) == "auto" and (kd.get("options", []) as Array) == ["auto", "living"],
		"LP1: politics.model is in the schema, default auto", kd)
	cfg.apply_preset("free_cities")
	var sets0 := cfg.build_chronicle_sets()
	u.check(cfg.is_offered("politics.model") and String(cfg.get_value("politics.model")) == "living" and String(sets0.get("politics.model", "")) == "\"living\"",
		"LP1: New Journey starts at living and hands it to the Chronicle untouched", sets0)
	cfg.set_knob("politics.model", "auto")
	var sets1 := cfg.build_chronicle_sets()
	u.check(String(sets1.get("politics.model", "")) == "\"auto\"", "LP1: a player who picks auto hands auto", sets1)
	# LP2
	var auto_w := _world({})
	var living_w := _world({"politics.model": "living"})
	u.check(auto_w != null and living_w != null, "LP2: both worlds are made")
	if auto_w != null and living_w != null:
		var a := _standing(auto_w)
		var l := _standing(living_w)
		u.check(a == 1 and l >= 2, "LP2: free_cities after 60 years: classic politics %d realm(s), living %d" % [a, l])
	# LP3
	var cfg2 := M6SchemaConfig.new()
	cfg2.load_all()
	cfg2.apply_preset("free_cities")
	cfg2.active_seed = 1
	var wm := M6WatchMode.new()
	var res: Dictionary = wm.start_world(cfg2.active_preset_id, cfg2.active_seed, cfg2.build_chronicle_sets(), cfg2.schema_path, cfg2.get_preset_path())
	u.check(bool(res.get("ok", false)), "LP3: New Journey's world grows", res)
	if bool(res.get("ok", false)):
		wm.step_years(60)
		var n := _standing(wm.ch)
		u.check(n >= 2, "LP3: the world New Journey grows keeps %d realms standing after 60 years" % n)
	quit(u.finish())
