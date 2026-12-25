extends SceneTree
## docs/VISION.md P8: markets keep moving over centuries. economy.model = living wears surplus stock down and lets a
## household whose trade has sunk take up one that pays (chronicle/src/sys_economy.cpp, sys_people.cpp); the schema
## default stays auto, so the Chronicle's goldens keep their meaning.
##   LE1  the schema has economy.model (auto, living), default auto; New Journey's rules start it at living and hand
##        it to the Chronicle untouched; a player who picks auto hands auto
##   LE2  the same old_empire world, seed 1, 100 years: with auto (the M1 economy) tools and weapons sit at the
##        price floor in three towns in four or more; with living most towns pay more than the floor for them, and
##        fewer goods are glutted across the realm
##   LE3  the menu's own path: the world New Journey grows (M6WatchMode.start_world with the rules page's sets) runs
##        the living economy: after 100 years tools are off the floor in most towns
##   godot --headless --path game --script res://tests/config_live/test_world_living_economy.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const FLOOR := 0.3        # price_smoothed / base at or below this: the price floor (band 0.25x)
const GLUT := 0.6


func _initialize() -> void:
	_go.call_deferred()


## {floor_tools: share of towns with tools at the floor, glut: share of (town, good) pairs below GLUT}
func _markets(ch: Object) -> Dictionary:
	var towns := 0
	var floor_tools := 0
	var pairs := 0
	var glut := 0
	for s: Dictionary in ch.call(&"get_settlements"):
		var pb: Dictionary = ch.call(&"prices", int(s.get("id", 0)))
		if pb.is_empty():
			continue
		towns += 1
		for g: Dictionary in pb.get("goods", []):
			var r := float(g.get("price_smoothed", 0.0)) / maxf(0.0001, float(g.get("base", 1.0)))
			pairs += 1
			if r < GLUT:
				glut += 1
			if String(g.get("core_token", "")) == "TOOL" and r <= FLOOR:
				floor_tools += 1
	return {"towns": towns, "floor_tools": float(floor_tools) / maxf(1.0, float(towns)), "glut": float(glut) / maxf(1.0, float(pairs))}


func _world(sets: Dictionary) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	if not bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 1, DataRoot.schema_path(), sets)):
		return null
	ch.call(&"run_years", 100)
	return ch


func _go() -> void:
	var u = U.new("world_living_economy")
	# LE1
	var cfg := M6SchemaConfig.new()
	u.check(bool(cfg.load_all().get("ok", false)), "the schema loads")
	var kd := cfg.get_knob_def("economy.model")
	u.check(not kd.is_empty() and String(kd.get("default", "")) == "auto" and (kd.get("options", []) as Array) == ["auto", "living"],
		"LE1: economy.model is in the schema, default auto", kd)
	cfg.apply_preset("old_empire")
	var sets0 := cfg.build_chronicle_sets()
	u.check(cfg.is_offered("economy.model") and String(cfg.get_value("economy.model")) == "living" and String(sets0.get("economy.model", "")) == "\"living\"",
		"LE1: New Journey starts at living and hands it to the Chronicle untouched", sets0)
	cfg.set_knob("economy.model", "auto")
	var sets1 := cfg.build_chronicle_sets()
	u.check(String(sets1.get("economy.model", "")) == "\"auto\"", "LE1: a player who picks auto hands auto", sets1)
	# LE2
	var auto_w := _world({"politics.model": "living"})
	var living_w := _world({"politics.model": "living", "economy.model": "living"})
	u.check(auto_w != null and living_w != null, "LE2: both worlds are made")
	if auto_w != null and living_w != null:
		var a := _markets(auto_w)
		var l := _markets(living_w)
		u.check(float(a.floor_tools) >= 0.75 and float(l.floor_tools) <= 0.4 and float(l.glut) < float(a.glut) - 0.2,
			"LE2: old_empire after 100 years: tools at the floor in %.0f%% of towns (M1) vs %.0f%% (living); glutted goods %.0f%% vs %.0f%%"
				% [float(a.floor_tools) * 100.0, float(l.floor_tools) * 100.0, float(a.glut) * 100.0, float(l.glut) * 100.0])
	# LE3
	var cfg2 := M6SchemaConfig.new()
	cfg2.load_all()
	cfg2.apply_preset("old_empire")
	cfg2.active_seed = 1
	var wm := M6WatchMode.new()
	var res: Dictionary = wm.start_world(cfg2.active_preset_id, cfg2.active_seed, cfg2.build_chronicle_sets(), cfg2.schema_path, cfg2.get_preset_path())
	u.check(bool(res.get("ok", false)), "LE3: New Journey's world grows", res)
	if bool(res.get("ok", false)):
		wm.step_years(100)
		var m := _markets(wm.ch)
		u.check(float(m.floor_tools) <= 0.4, "LE3: the world New Journey grows keeps tools off the floor in most towns (%.0f%% at the floor)" % (float(m.floor_tools) * 100.0))
	quit(u.finish())
