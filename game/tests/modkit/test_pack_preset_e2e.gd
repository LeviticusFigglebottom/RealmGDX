extends SceneTree
## V173: presets are data. The example mod (tools/mod_lint/examples/heathland_kit) brings a seventh world preset, and a
## journey begins in it from the Title by real key events (themes/tests/camp_drive.gd).
##   S1  without the mod New Journey shows the game's six
##   S2  with it the seventh stands beside them, with its own name and line, and is chosen and begun by arrows and Enter
##   S3  the world is the preset's: its own rules and those it inherits, in the new journey and after F5 and Continue
##   S4  the game's own six are as they were; a pack cannot change one of them (planted: refused with words)
##   S5  broken presets (planted: unreadable, a rule that does not exist, a value out of its list, no name, a missing
##       parent) are not offered, the page says of each what is wrong, and the seven that are right can still be begun
##   S7  the pack is switched off and the journey opened again: it goes on by the rules its save kept, says that the mod is
##       off, is begun by nobody new, and keeps the rules when it is saved and opened once more (planted: without what the
##       save kept there are no rules to go on by)
##   S6  the preset of a mod for another setting is not offered under this one
##   godot --headless --path game --script res://tests/modkit/test_pack_preset_e2e.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Drive := preload("res://themes/tests/camp_drive.gd")
const PACK := "heathland_kit"
const PRESET := "burnt_moors"
const PARENT := "dark_age"

var u: Object
var d: Drive
var _mods := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _copy_tree(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f: String in DirAccess.get_files_at(src):
		DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for s: String in DirAccess.get_directories_at(src):
		_copy_tree(src.path_join(s), dst.path_join(s))


func _put(rel: String, text: String) -> void:
	var p := _mods.path_join(rel)
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _next_start(on: Array) -> void:
	_put("enabled.json", JSON.stringify({"format": "realm-pack-enabled/1", "enabled": on}))
	DataPacks.reset()
	DataRoot.clear_cache()
	ThemeData.clear_cache()
	StructureRegistry.clear_cache()
	SettlementPlanner.clear_cache()
	AiData.clear_cache()
	_forget_rules()


func _forget_rules() -> void:
	var held: Variant = (load("res://core/journey_knobs.gd") as GDScript).get(&"_preset_cache")
	(held as Dictionary).clear()


func _rules_of(id: String) -> String:
	_forget_rules()
	return str((load("res://core/journey_knobs.gd") as GDScript).call(&"preset_rules", id))


## A fresh Title with New Journey opened by keys; the ids of the page's preset cards, in order.
func _page(tag: String) -> Array:
	d.launcher = Drive.FD.make_launcher(self, OS.get_user_data_dir().path_join("camp_drive"), tag)
	await d.frames(6)
	await d.press_named(d.launcher.menu_node, "NewGameButton")
	await d.frames(6)
	d.seen.clear()
	d.look()
	var out: Array = []
	for c: Node in d.launcher.menu_node.find_children("RealmCard_*", "PanelContainer", true, false):
		out.append(String(c.name).trim_prefix("RealmCard_"))
	return out


func _close() -> void:
	d.v = null
	d.launcher.queue_free()
	await d.frames(4)


func _go() -> void:
	u = U.new("pack_preset_e2e")
	d = Drive.new(self)
	_mods = OS.get_user_data_dir().path_join("pack_preset_mods")
	_copy_tree(ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint/examples").path_join(PACK).simplify_path(), _mods.path_join(PACK))
	OS.set_environment("REALM_MODS_DIR", _mods)
	OS.set_environment("REALM_NO_MODS", "")

	# S1
	_next_start([])
	var six := await _page("preset0")
	u.check(six.size() == 6 and not six.has(PRESET), "S1: the game's own six", six)
	var own := {}
	for id: String in six:
		own[id] = _rules_of(id) + DataRoot.preset_path(id)
	await _close()

	# S2
	_next_start([PACK])
	var changed: Array = six.filter(func(id: String) -> bool: return _rules_of(id) + DataRoot.preset_path(id) != own[id])
	u.check(changed.is_empty(), "S4: with the mod on the six are as they were", changed)
	var seven := await _page("preset1")
	var doc: Dictionary = DataRoot.load_json("config/presets/%s.json" % PRESET)
	u.check(seven.size() == 7 and seven.slice(0, 6) == six and seven[6] == PRESET, "S2: the seventh stands beside them", seven)
	u.check(d.seen.has(String(doc.label)) and d.seen.has(String(doc.pitch)), "S2: under its own name and line: %s" % String(doc.label))
	var menu := d.launcher.menu_node
	var pressed := await d.press_named(menu.find_child("RealmCard_" + PRESET, true, false), "Choose")
	u.check(pressed and menu.schema_config.active_preset_id == PRESET, "S2: chosen by arrows and Enter", menu.schema_config.active_preset_id)
	await d.frames(4)
	u.check(await d.press_named(menu, "WizardQuickBeginButton"), "S2: Quick Begin")
	var up := await d.until(func() -> bool: return d.launcher.active_world is LivingValley and bool((d.launcher.active_world as LivingValley).get(&"_ready_done")), 300.0)
	u.check(up, "S2: a journey begins in it")
	if not up:
		quit(u.finish())
		return
	d.v = d.launcher.active_world as LivingValley

	# S3
	_has_rules("S3: the new journey", doc)
	await d.frames(10)
	await d.shut()
	await d.tap(KEY_F5)
	await d.frames(30)
	await d.tap(KEY_ESCAPE)
	await d.until(func() -> bool: return d.v.pause_menu.visible, 5.0)
	await d.press_named(d.v.pause_menu, "MainMenuButton")
	await d.until(func() -> bool: return not (d.launcher.active_world is LivingValley), 60.0)
	_forget_rules()
	var back := await d.continue_journey()
	u.check(back, "S3: Continue brings it back")
	if back:
		_has_rules("S3: Continue", doc)
	d.launcher.return_to_menu()
	await d.frames(4)
	await _close()

	# S7
	_next_start([])
	u.check(_rules_of(PRESET) == str({}) and not FileAccess.file_exists(DataRoot.preset_path(PRESET)), "S7 planted: with the pack off and nothing kept there are no rules to go on by")
	var off := await _page("preset1")
	u.check(off == six, "S7: with the pack off nobody new begins in it", off)
	await _close()
	_forget_rules()
	d.launcher = Drive.FD.make_launcher(self, OS.get_user_data_dir().path_join("camp_drive"), "preset1")
	d.seen.clear()
	back = await d.continue_journey()
	u.check(back, "S7: the pack is off: Continue opens the journey")
	if back:
		_has_rules("S7: the pack is off: the journey", doc)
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

	# S4
	_put("t_meddler/pack.json", JSON.stringify({"format": "realm-pack/1", "id": "t_meddler", "name": "Meddler", "version": "1.0.0"}))
	_put("t_meddler/data/config/presets/%s.json" % PARENT, JSON.stringify({"id": PARENT, "label": "Mine now", "pitch": "x", "overrides": {}}))
	_next_start([PACK, "t_meddler"])
	var events: Array = DataPacks.report().get("events", [])
	u.check(String((DataRoot.load_json("config/presets/%s.json" % PARENT) as Dictionary).label) != "Mine now"
		and events.any(func(e: Dictionary) -> bool: return String(e.get("action", "")) == "reject" and String(e.get("reason", "")).contains("the game's own")),
		"S4 planted: a pack that would change one of the six is refused with words", events.slice(0, 3))

	# S5 and S6
	var whole := {"format": "realm-config-preset", "label": "A Broken World", "pitch": "x.", "inherits": "old_empire", "overrides": {}}
	var broken := {
		"t_torn": "{ \"id\": \"t_torn\", ",
		"t_rule": JSON.stringify(whole.merged({"id": "t_rule", "overrides": {"no.such_rule": 3}}, true)),
		"t_value": JSON.stringify(whole.merged({"id": "t_value", "overrides": {"world.climate": "purple"}}, true)),
		"t_nameless": JSON.stringify(whole.merged({"id": "t_nameless", "label": ""}, true)),
		"t_orphan": JSON.stringify(whole.merged({"id": "t_orphan", "inherits": "nobody"}, true)),
	}
	_put("t_broken/pack.json", JSON.stringify({"format": "realm-pack/1", "id": "t_broken", "name": "Broken", "version": "1.0.0"}))
	for id: String in broken:
		_put("t_broken/data/config/presets/%s.json" % id, String(broken[id]))
	_put("t_other/pack.json", JSON.stringify({"format": "realm-pack/1", "id": "t_other", "name": "Other", "version": "1.0.0", "themes": ["t_elsewhere"]}))
	_put("t_other/data/config/presets/t_far.json", JSON.stringify(whole.merged({"id": "t_far"}, true)))
	_next_start([PACK, "t_broken", "t_other"])
	var left := await _page("preset2")
	u.check(left == seven, "S5, S6: neither the broken ones nor one for another setting are offered; the seven are", left)
	for id: String in broken:
		var said := d.seen.keys().filter(func(t: String) -> bool: return t.contains("\"%s\"" % id) and t.contains("cannot be begun"))
		u.check(said.size() == 1, "S5: %s" % (String(said[0]) if not said.is_empty() else "%s: nothing is said" % id))
	menu = d.launcher.menu_node
	pressed = await d.press_named(menu.find_child("RealmCard_" + PRESET, true, false), "Choose")
	u.check(pressed and menu.schema_config.active_preset_id == PRESET, "S5: and the right one can still be chosen")
	await _close()
	_next_start([])
	print("%d key presses; %.0f MB held" % [d.keys, OS.get_static_memory_usage() / 1048576.0])
	quit(u.finish())


func _said_off() -> String:
	for t: String in d.seen:
		if t.contains("which is off"):
			return t.get_slice("\n", 0)
	return ""


## The world that stands has the preset's own rules and, where it says nothing, its parent's.
func _has_rules(when: String, doc: Dictionary) -> void:
	var s := d.v.session
	var ov: Dictionary = s.game_session.config_overrides
	var want: Dictionary = (doc.overrides as Dictionary).duplicate()
	var parent: Dictionary = (DataRoot.load_core_json("config/presets/%s.json" % PARENT) as Dictionary).overrides
	for k: String in ["monsters.pressure", "magic.legality", "factions.cults"]:
		want[k] = parent[k]
	var wrong := want.keys().filter(func(k: String) -> bool: return str(ov.get(k)) != str(want[k]))
	u.check(s.preset_name == PRESET and wrong.is_empty(), "%s has the preset's rules and its parent's" % when, [s.preset_name, wrong])
