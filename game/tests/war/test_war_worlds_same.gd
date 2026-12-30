extends SceneTree
## Cloud U: the worlds WarWorlds finds for the wars' journeys are the menu's own (WatchMode.start_world, then the prologue as MainMenu grows it):
## the same state, to the hash. Every journey that asks for "the first world where ..." stands on this.
##   WS1  three presets, a ruler's journey: one and the same world
##   WS2  planted: with a year less of history the comparison sees another world
##   godot --headless --path game --script res://tests/war/test_war_worlds_same.gd

const WW := preload("res://tests/war/war_worlds.gd")
const Watch := preload("res://scenes/menu/watch_mode.gd")
const SEED := 5


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var apart: Array = []
	var old: Array = []
	for preset: String in ["free_cities", "old_empire", "dark_age"]:
		var m := M6SchemaConfig.new()
		m.load_all()
		m.apply_preset(preset)
		m.active_seed = SEED
		var rules: Dictionary = JourneyExperiences.find("ruler").get("rules", {})
		for k: String in rules:
			m.set_knob(k, rules[k])
		var wm: Object = Watch.new()
		wm.call(&"start_world", preset, SEED, m.build_chronicle_sets())
		var theirs: Object = wm.get(&"ch")
		theirs.call(&"run_years", WW.Knobs.prologue_years(m))
		var ours: Object = WW._born(m, preset, SEED)
		if String(ours.call(&"state_hash")) != String(theirs.call(&"state_hash")):
			apart.append(preset)
		var bare: Object = ClassDB.instantiate("Chronicle")
		bare.call(&"create_with", DataRoot.preset_path(preset), SEED, DataRoot.schema_path(), m.build_chronicle_sets())
		bare.call(&"run_years", WW.Knobs.prologue_years(m) - 1)
		if String(bare.call(&"state_hash")) != String(theirs.call(&"state_hash")):
			old.append(preset)
		if wm is Node:
			(wm as Node).free()
	print("%s WS1 the finder's worlds are the menu's  [apart: %s]" % ["PASS" if apart.is_empty() else "FAIL", str(apart)])
	print("%s WS2 planted: a year less is another world  [%s]" % ["PASS" if old.size() == 3 else "FAIL", str(old)])
	quit(int(not apart.is_empty()) + int(old.size() != 3))
