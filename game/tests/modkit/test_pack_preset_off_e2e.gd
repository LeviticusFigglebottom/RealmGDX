extends "res://tests/modkit/test_pack_preset_e2e.gd"
## V173, the mod switched off again: a journey begun in the example mod's world goes on without the mod. In a suite of its
## own, because a process that has built the valley under a pack and without it holds both (6 GB). The journey is begun and
## saved by its session alone; from the Title on everything is done by real key events.
##   S7  with the mod off nobody new begins in its world; Continue opens the journey by the rules its save kept and says that
##       the mod is off; what builds the world anew finds the preset; saved without the mod and opened once more (F5, F9)
##       the rules are still there (planted: without what the save kept there are no rules to go on by). The two that name the
##       mod's own land and people ask for nothing then: those are in the save by themselves (its country, its table of peoples)
##   godot --headless --path game --script res://tests/modkit/test_pack_preset_off_e2e.gd   (exit = failures)

const TAG := "preset_off"


func _go() -> void:
	_mount("pack_preset_off_e2e")
	_next_start([PACK])
	var doc: Dictionary = DataRoot.load_json("config/presets/%s.json" % PRESET)
	var begun := ValleySession.new()
	var ok := bool(begun.boot({"preset": PRESET, "seed": 5}).get("ok", false))
	var saves := OS.get_user_data_dir().path_join("camp_drive").path_join(TAG + "_saves")
	DirAccess.make_dir_recursive_absolute(saves)
	ok = ok and bool(begun.save_valley(saves.path_join("begun_with_the_mod.rlmsav")).get("ok", false))
	u.check(ok and begun.preset_name == PRESET, "S7: a journey is begun in the mod's world, and saved")
	begun.release()
	begun = null

	var its_own: Array = (doc.overrides as Dictionary).keys().filter(func(k: String) -> bool: return k in ["biomes.weights", "culture.enabled"])
	doc = doc.duplicate(true)
	for k: String in its_own:
		(doc.overrides as Dictionary).erase(k)

	_next_start([])
	u.check(_rules_of(PRESET) == str({}) and not FileAccess.file_exists(DataRoot.preset_path(PRESET)), "S7 planted: with the pack off and nothing kept there are no rules to go on by")
	var off := await _page(TAG)
	u.check(off.size() == 6 and not off.has(PRESET), "S7: with the pack off nobody new begins in it", off)
	await _close()
	_forget_rules()
	d.launcher = Drive.FD.make_launcher(self, OS.get_user_data_dir().path_join("camp_drive"), TAG)
	d.seen.clear()
	var back := await d.continue_journey()
	u.check(back, "S7: the pack is off: Continue opens the journey")
	if back:
		_has_rules("S7: the pack is off: the journey", doc)
		var asked: Dictionary = d.v.session.game_session.config_overrides
		u.check(its_own.size() == 2 and its_own.all(func(k: String) -> bool: return not str(asked.get(k, "")).contains("heath")), "S7: and asks no more for the land and people it has not", its_own.map(func(k: String) -> String: return str(asked.get(k))))
		await d.until(func() -> bool: return _said_off() != "", 10.0)
		u.check(_said_off().contains(String(doc.label)) and _said_off().contains("goes on"), "S7: %s" % _said_off())
		u.check(FileAccess.file_exists(DataRoot.preset_path(PRESET)), "S7: a trip that builds the world anew finds its preset")
		await d.shut()
		await d.tap(KEY_F5)
		await d.frames(30)
		d.v.session.pack_preset = {}
		d.v.session.game_session.config_overrides = {}
		PackPresets._kept_paths.clear()
		_forget_rules()
		await d.tap(KEY_F9)
		await d.until(func() -> bool: return not d.v.session.pack_preset.is_empty(), 90.0)
		await d.frames(20)
		_has_rules("S7: saved without the pack and opened again (F5, F9)", doc)
	d.launcher.return_to_menu()
	await d.frames(4)
	await _close()
	print("%d key presses; %.0f MB held" % [d.keys, OS.get_static_memory_usage() / 1048576.0])
	quit(u.finish())


func _said_off() -> String:
	for t: String in d.seen:
		if t.contains("which is off"):
			for line: String in t.split("\n"):      # two notices may stand in one: the line that says it
				if line.contains("which is off"):
					return line
	return ""
