extends SceneTree
## Lane scenes: the hamlet has its own name, read from one field (RealmTravelSignpost.HAMLET_PLACE_NAME), while
## every id and key keeps the Chronicle site's name (headless, about a minute).
##   godot --headless --path game --script res://scenes/hamlet/tests/test_hamlet_place_name.gd
## The valley's town is Belorgard; the hamlet is another place 3 leagues away and used to show "Belorgard" too.
## - field: the name is set, is not Belorgard, and the travel post's hamlet entry and the waypost arm read it;
## - shown: the hamlet's place label, its quest, its stations, its fair and its people's talk use it;
## - keys: the Chronicle name, the world id (where its saves live) and the people key are unchanged;
## - old save: a stations state saved before the change (name "Belorgard") imports cleanly and the live name stays;
## - codex: no hamlet entry still says "Belorgard".

const NAME := RealmTravelSignpost.HAMLET_PLACE_NAME

var _passed := 0
var _failed := 0
var _tmp := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(tag: String, cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, msg])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, msg])
		print("  [FAIL][%s] %s" % [tag, msg])


func _rm_tree(p: String) -> void:
	var d := DirAccess.open(p)
	if d == null:
		return
	for f in d.get_files():
		DirAccess.remove_absolute(p.path_join(f))
	for sub in d.get_directories():
		_rm_tree(p.path_join(sub))
	DirAccess.remove_absolute(p)


func _run() -> void:
	# field
	var hamlet_spec: Dictionary = {}
	for spec: Dictionary in RealmTravelSignpost.REALM_CATALOG:
		if String(spec["id"]) == "hamlet":
			hamlet_spec = spec
	_ok("field", NAME != "" and NAME != "Belorgard" and not NAME.contains("Belorgard"), "the hamlet's name is '%s'" % NAME)
	_ok("field", String(hamlet_spec.get("title", "")) == NAME + " Hamlet" and String(hamlet_spec.get("short_title", "")) == NAME
			and not str(hamlet_spec).contains("Belorgard"), "travel post: %s" % str(hamlet_spec.get("title", "")))
	var unnamed: Array[String] = []
	for key: String in ["travel.uplands_valley_road_timber", "hamlet.activity_stations.drive_back_the_grey_pack", "hamlet.living_events.s_crier",
			"hamlet.living_events.butts", "hamlet.living_events.patron_of"]:
		if not UiPanelModel.shared_strings().tr_key(key).contains(NAME):
			unnamed.append(key)
	_ok("field", unnamed.is_empty(), "the string table's lines about the hamlet say its name %s" % str(unnamed))
	var wp := RealmTravelWaypost3D.new()
	root.add_child(wp)
	wp.build_waypost("valley", Vector3.ZERO, 0.0, true)
	var arm_text := ""
	for n in wp.find_children("*", "Label3D", true, false):
		arm_text += (n as Label3D).text + "\n"
	wp.teardown()
	wp.free()
	_ok("field", arm_text.contains((NAME + " Hamlet").to_upper()) and not arm_text.contains("BELORGARD"), "waypost arms name the hamlet")

	# boot the hamlet the way travel does
	_tmp = ProjectSettings.globalize_path("user://hamlet_place_name_tmp")
	_rm_tree(_tmp)
	DirAccess.make_dir_recursive_absolute(_tmp.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_tmp.path_join("prefs"))
	var launcher := (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = _tmp.path_join("saves")
	launcher.prefs_dir = _tmp.path_join("prefs")
	launcher.slot = 0
	root.add_child(launcher)
	for i in 3:
		await process_frame
	var boot := launcher.start_world_from_config({"mode": "new_game", "scene": RealmLauncher.SCENE_HAMLET, "seed": 1,
		"preset": "old_empire", "slot": 0, "build_visual_meshes": false})
	for i in 5:
		await physics_frame
	var h := launcher.active_world as HamletDemo
	_ok("boot", bool(boot.get("ok", false)) and h != null, "the hamlet boots through the launcher")
	if h == null:
		_finish(launcher)
		return

	# keys
	_ok("keys", h.settlement_name == "Belorgard", "Chronicle name kept as the key: %s" % h.settlement_name)
	var wid := String(h.game_session.world_id) if h.game_session != null else ""
	_ok("keys", wid.contains("belorgard"), "world id unchanged (old saves are found): %s" % wid)
	var talk := HamletTalk.of(h)
	var store: Object = talk.call(&"_store")
	var info: Dictionary = store.get(&"settlement_info") if store != null else {}
	_ok("keys", String(info.get("key", "")) == "belorgard" and String(info.get("name", "")) == NAME,
			"people: key %s, called %s" % [info.get("key", ""), info.get("name", "")])

	# shown
	_ok("shown", h.place_name == NAME, "the hamlet's place label: %s" % h.place_name)
	var q_text := str(h.quest_log.to_dict(0)) if h.quest_log != null else ""
	_ok("shown", q_text.contains("Walk the Lanes of " + NAME) and not q_text.contains("Lanes of Belorgard"),
			"the hamlet's quest names it")
	var st := h.hamlet_stations
	var ev: Node = h.hamlet_events
	_ok("shown", st != null and st.settlement_name == NAME, "stations: %s" % (st.settlement_name if st != null else "-"))
	_ok("shown", ev != null and String(ev.get(&"settlement_name")) == NAME, "fair: %s" % (str(ev.get(&"settlement_name")) if ev != null else "-"))

	# old save
	if st != null:
		var d := st.export_state_dict()
		var old := d.duplicate(true)
		old["settlement_name"] = "Belorgard"
		var r := st.import_state_dict_checked(old)
		_ok("old save", bool(r.get("ok", false)) and st.settlement_name == NAME,
				"a pre-name stations save imports (%s) and the live name stays %s" % [str(r.get("ok", false)), st.settlement_name])

	# codex
	var cm := WorldCodexModel.new(1, null, true, "", true, true)
	var codex_text := ""
	for q: String in ["smithy anvil", "notice board", "town crier", "archery butts"]:
		codex_text += str(cm.search(q))
	_ok("codex", codex_text != "" and codex_text.contains(NAME) and not codex_text.contains("Belorgard Hamlet"),
			"codex hamlet entries use the name")
	_finish(launcher)


func _finish(launcher: Node) -> void:
	if launcher != null and launcher.has_method(&"return_to_menu"):
		launcher.call(&"return_to_menu")
	for i in 3:
		await process_frame
	if launcher != null:
		launcher.queue_free()
	for i in 3:
		await process_frame
	_rm_tree(_tmp)
	print("test_hamlet_place_name: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
