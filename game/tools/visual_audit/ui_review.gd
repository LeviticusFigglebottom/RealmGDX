extends SceneTree
## The UI review sheet: boots the real launcher and photographs every screen a player can open, windowed on the GPU.
##   godot --path game --script res://tools/visual_audit/ui_review.gd -- out=<dir> [res=1920x1080,2560x1080]
##         [only=title,journey,creator,start,hud,pause,ledger,hub,cards,council,inn,hamlet,dungeon,codex,play]
##         [pages=market,law] [text=1.5]
##         [begin=<experience id>|none, or several: begin=guided,war,trade runs `start` for each] [take=rule|serve|trade] [focus=0] [far=1]
## title: title, Mod Manager, World Codex, settings, co-op, load, credits.   journey: New Journey's steps and Advanced.
## creator: its four pages and the ready-made faces.   start: the arrival, its question and the first minute of play.
## ledger: every Realm Ledger page (far=1 also shows each page's far end).   hub: the ten hub screens.
## cards: codex, notice board, atlas, stations, road encounters.   council: the war-council table's decrees as a ruler.
## codex: the World Codex page by page (title).   play: the first ten minutes walked in a hurry, by the player's own keys, for
## the way `begin`: road, square, stall, board, council table, stable, the Flagon and its people, the pages looked at first.
## begin / take choose how the valley groups' journey starts. Saves and prefs live under <dir>/_scratch.

const LAUNCHER := "res://scenes/launcher.tscn"
const HUB := ["journal", "inventory", "map", "market", "crafting", "chronicle", "character", "companions", "council", "crime"]

var _out := ""
var _res_list: Array[Vector2i] = []
var _res := Vector2i(1920, 1080)
var _only := PackedStringArray()
var _pages := PackedStringArray()
var _begin := "none"
var _take := ""
var _far := false
var _text := 0.0
var _launcher: RealmLauncher
var _t0 := 0


func _initialize() -> void:
	_run.call_deferred()


func _want(group: String) -> bool:
	return _only.is_empty() or group in _only


func _wants_any(groups: Array) -> bool:
	return groups.any(func(g: String) -> bool: return _want(g))


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _note(s: String) -> void:
	print("ui_review [%5.1f s] %s" % [float(Time.get_ticks_msec() - _t0) / 1000.0, s])


func _set_res(res: Vector2i) -> void:
	if _res == res and DisplayServer.window_get_size() == res:
		return
	_res = res
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i.ZERO)
	DisplayServer.window_set_size(res)
	await _frames(8)


func _grab(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var err := img.save_jpg("%s/%s_%d.jpg" % [_out, shot, _res.x], 0.93)
	if err != OK or img.get_size() != _res:
		_note("PROBLEM %s err=%d size=%s" % [shot, err, str(img.get_size())])


## One shot at every resolution; the screen stays open while the window changes size.
func _shoot(shot: String, settle := 10) -> void:
	for r: Vector2i in _res_list:
		await _set_res(r)
		await _frames(settle)
		await _grab(shot)
	await _set_res(_res_list[0])


func _scroll_ends(n: Node) -> void:
	for s: Node in n.find_children("*", "ScrollContainer", true, false):
		if (s as ScrollContainer).is_visible_in_tree():
			(s as ScrollContainer).scroll_vertical = 1 << 20


func _run() -> void:
	_t0 = Time.get_ticks_msec()
	if DisplayServer.get_name() == "headless":
		push_error("ui_review: needs a real window")
		quit(2)
		return
	for a: String in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"out": _out = v
			"only": _only = v.split(",", false)
			"pages": _pages = v.split(",", false)
			"begin": _begin = v
			"take": _take = v
			"far": _far = v == "1"
			"text": _text = float(v)
			"res":
				for s: String in v.split(",", false):
					_res_list.append(Vector2i(int(s.get_slice("x", 0)), int(s.get_slice("x", 1))))
	if _res_list.is_empty():
		_res_list = [Vector2i(1920, 1080), Vector2i(2560, 1080)]
	var scratch := _out.path_join("_scratch")
	for d: String in ["saves", "prefs"]:
		DirAccess.make_dir_recursive_absolute(scratch.path_join(d))
	_note("gpu: %s" % RenderingServer.get_video_adapter_name())
	_res = Vector2i.ZERO
	await _set_res(_res_list[0])
	_launcher = (load(LAUNCHER) as PackedScene).instantiate() as RealmLauncher
	_launcher.parse_cli_on_ready = false
	_launcher.auto_quit_on_exit = false
	_launcher.saves_root = scratch.path_join("saves")
	_launcher.prefs_dir = scratch.path_join("prefs")
	root.add_child(_launcher)
	await _seconds(2.5)
	if _text > 0.0:
		_launcher.menu_node.prefs_store.set_pref(0, "accessibility.text_size", _text)
		_launcher.menu_node.call(&"_on_settings_pref_changed", "accessibility.text_size", _text)
	if "codex" in _only:
		await _codex()
	if _want("title"):
		await _title()
	if _want("journey"):
		await _journey()
	if _want("creator"):
		await _creator()
	if _wants_any(["start", "hud", "pause", "ledger", "hub", "cards", "council", "inn", "hamlet", "dungeon"]) or "play" in _only:
		var ways := _begin.split(",", false)
		for i in ways.size():
			_begin = ways[i]
			if i > 0:
				_launcher.return_to_menu()
				await _seconds(1.5)
			await _world()
	_note("done")
	OS.kill(OS.get_process_id())


# ---------------------------------------------------------------- the menu

func _title() -> void:
	var m := _launcher.menu_node
	await _shoot("t01_title")
	m.open_mod_manager()
	await _shoot("t02_mods")
	if m.mod_manager != null:
		m.mod_manager.close()
	m.show_screen("codex")
	await _seconds(1.0)
	await _shoot("t03_codex")
	m.show_screen("settings")
	for tab: String in m.settings_tab_ids():
		m.select_settings_tab(tab)
		await _shoot("t04_settings_" + tab)
		if tab == "controls":                      # and with a row in focus: what it says of it
			var w := m.settings_window()
			var b := w.find_child("Key_lock_on", true, false) as Button if w != null else null
			if b != null:
				b.grab_focus()
				await _shoot("t04_settings_controls_row")
	for s: String in ["load_game", "coop", "credits"]:
		m.show_screen(s)
		await _shoot("t05_" + s)
	m.show_screen("title")
	await _frames(4)


func _codex() -> void:
	var m := _launcher.menu_node
	m.show_screen("codex")
	await _seconds(1.0)
	var c: WorldCodexScreen = m.codex_screen
	for id: String in ["arch:academy", "arch:citadel", "biome:deepwood", "biome:redrock_canyon", "bestiary:griffin", "fauna:red_stag", "poi:dragon_skeleton", "lair:web_hollow", "arcana:heat"]:
		if not c.select_entry(id):
			_note("no codex page %s" % id)
			continue
		if id != "arch:citadel":
			m.codex_model.discover_entry(0, id, "review")
			c.refresh_all()
		await _shoot("x_%s" % id.replace(":", "_"))
	c.select_chapter("heraldry")
	await _shoot("x_arms")
	c.apply_skin("dark", c.active_text_scale, c.active_viewport_h)
	c.select_entry("arch:academy")
	await _shoot("x_dark_skin")
	m.show_screen("title")
	await _frames(4)


func _key(action: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(3)


## Puts the player on their feet at (x, z), looking at (lx, lz), and lets the world catch up.
func _go(v: LivingValley, at: Vector2, look: Vector2, wait := 2.5) -> void:
	var d := look - at
	v.player_actor.global_position = Vector3(at.x, v.world.ground_y_at(at.x, at.y) + 0.1, at.y)
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.reset_physics_interpolation()
	v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	await _seconds(wait)


func _play(v: LivingValley, tag: String) -> void:
	var n := [0]
	var shot := func(what: String) -> void:
		n[0] += 1
		await _shoot("g_%s_%02d_%s" % [tag, n[0], what], 2)
	await shot.call("first_steps")
	await _key(&"open_journal")
	await _seconds(0.8)
	await shot.call("journal_key")
	await _key(&"menu_back")
	await _key(&"open_ledger")
	await _seconds(0.8)
	await shot.call("ledger_key")
	await _key(&"menu_back")
	for stop: Array in [["market", Vector2(-4.2, -20.6), Vector2(-3.4, -23.5)], ["board", Vector2(-8.4, -18.8), Vector2(-8.4, -22)], ["council_table", Vector2.ZERO, Vector2.ZERO], ["stable", Vector2(44, 13.5), Vector2(44, 9)], ["flagon_door", Vector2(-23, -19), Vector2(-23, -26)]]:
		if stop[0] == "council_table":
			v.action_open_activity_station("war_council_table")
			await _seconds(0.6)
			await shot.call("council_table")
			await _key(&"menu_back")
			continue
		await _go(v, stop[1], stop[2])
		await shot.call(String(stop[0]))
		await _key(&"interact")
		await _seconds(1.2)
		if v == _launcher.active_world and is_instance_valid(v) and not _launcher.get(&"_veiled_busy"):
			await shot.call(String(stop[0]) + "_pressed")
			await _key(&"menu_back")
			await _seconds(0.4)
	await _seconds(4.0)
	if _launcher.active_scene_id == "inn" or _launcher.get(&"_veiled_busy"):
		await _arrived("inn")
		await shot.call("inside")
		await _key(&"interact")
		await _seconds(1.5)
		await shot.call("inside_pressed")
		await _key(&"menu_back")


func _journey() -> void:
	var m := _launcher.menu_node
	m.start_new_game_flow(1)
	await _shoot("j01_realm")
	m.select_experience("ruler")
	m.set_wizard_step(1)
	await _shoot("j02_realm_ruler_chosen")
	_scroll_ends(m)
	await _shoot("j03_realm_far_end")
	m.set_wizard_step(4)
	await _seconds(0.5)
	await _shoot("j04_origin_ruler")
	_scroll_ends(m)
	await _shoot("j05_origin_far_end")
	m.select_experience("")
	m.prepare_spawn_picker()
	m.choose_takeover(0)
	m.set_wizard_step(4)
	await _shoot("j06_origin_newcomer")
	for i: int in [2, 3]:
		m.set_wizard_step(i)
		await _shoot("j07_advanced_%d" % i)
		_scroll_ends(m)
		await _shoot("j08_advanced_%d_far_end" % i)
	m.set_wizard_step(1)
	m.show_screen("title")
	await _frames(4)


func _creator() -> void:
	var m := _launcher.menu_node
	m.start_new_game_flow(1)
	m.start_character_creator()
	await _seconds(1.0)
	var c: CharacterCreator = m._creator_view
	await _shoot("c01_look")
	for p: Dictionary in CreatorRules.pregens():
		c.apply_pregen(String(p["id"]))
		await _frames(20)
		await _grab("c02_pregen_" + String(p["id"]))
	await _shoot("c03_summary")
	for p: String in ["look", "lifepath", "discipline"]:
		c.set_page(p)
		await _shoot("c04_%s_after_pregen" % p)
	m.show_screen("title")
	await _frames(4)


# ---------------------------------------------------------------- the world

func _world() -> void:
	var m := _launcher.menu_node
	m.select_experience("" if _begin == "none" else _begin)
	m.prepare_spawn_picker()
	if _take != "":
		var roles: Array = (JourneyExperiences.data()["takeover_groups"] as Dictionary).get(_take, [])
		var sid := int(m.spawn_picker.get_slot_state(0).get("settlement_id", 0))
		for c: Variant in m.spawn_picker.takeover_candidates(m.watch_mode.ch, sid, 0):
			if String((c as Dictionary).get("role", "")) in roles:
				m.choose_takeover(int((c as Dictionary)["id"]))
				break
	var cfg := m.launch_new_world()
	_note("begin=%s take=%s launch ok=%s as %s" % [_begin, _take, str(cfg.get("ok", false)), str((cfg.get("background", {}) as Dictionary).get("character_name", ""))])
	while _launcher.active_world == null or _launcher.get(&"_veiled_busy"):
		await process_frame
	var tag := _begin if _take == "" else "take_" + _take
	var v := _launcher.active_world as LivingValley
	if _want("start"):
		for t: Array in [[0.4, "s1_arrival"], [3.0, "s2_arrival"], [5.0, "s3_question"]]:
			await _seconds(float(t[0]))
			await _shoot("%s_%s" % [t[1], tag], 2)
		var o := ValleyOrientation.of(v)
		if ValleyOrientation.is_asking(v):
			var rp := v.find_child("RoadChoicePanel", true, false) as RoadChoicePanel
			rp.chosen.emit("told" if rp.is_told() else ("skip" if _take != "" else "begin"))
		elif o != null:
			_note("nothing asked; road_offer=%s" % str(o.road_offer().get("title", "")))
		await _seconds(1.5)
		await _shoot("s4_first_steps_" + tag, 2)
		await _seconds(12.0)
		await _shoot("s5_first_minute_" + tag, 2)
	else:
		await _seconds(9.0)
		if ValleyOrientation.is_asking(v):
			var rq := v.find_child("RoadChoicePanel", true, false) as RoadChoicePanel
			rq.chosen.emit("told" if rq.is_told() else "skip")
		await _seconds(1.0)
	if "play" in _only:
		await _play(v, tag)
		return
	if _want("hud"):
		v.action_select_weapon_slot(1)
		await _seconds(1.0)
		await _shoot("h01_valley")
	if _want("pause"):
		var pm: Variant = v.get("pause_menu")
		pm.call("open")
		await _seconds(0.6)
		await _shoot("p01_pause")
		pm.call("close", false)
	if _want("ledger"):
		await _ledger(v)
	if _want("hub"):
		for scr: String in HUB:
			if _pages.is_empty() or scr in _pages:
				v.action_open_realm_hub(StringName(scr))
				await _seconds(0.4)
				await _shoot("b_hub_" + scr)
				v.get("hud_orchestrator").call("close_screens")
				await _frames(4)
	if _want("cards"):
		await _cards(v)
	if _want("council"):
		await _council(v)
	if _want("inn"):
		_launcher.enter_interior_veiled(RealmLauncher.FlagonDoorT.INTERIOR_ID)
		await _arrived("inn")
		await _shoot("h02_inn")
		var inn := _launcher.active_world
		await _open_each(inn, "InnHearthActivities", "list_stations", "open_activity", "close_activity", "i1_inn_activity", 3)
		await _open_each(inn, "InnPatronTalesAndGear", "list_stations", "open_station", "close_station", "i2_inn_landmark", 3)
	if _want("hamlet"):
		_launcher.travel_to_realm("hamlet")
		await _arrived("hamlet")
		await _shoot("h03_hamlet")
		var w := _launcher.active_world
		await _open_each(w, "HamletActivityStations", "list_stations", "open_station", "close_modal", "d1_hamlet_station", 2)
		await _open_each(w, "HamletLivingEvents", "list_events", "open_event", "close_modal", "d2_hamlet_event", 2)
	if _want("dungeon"):
		_launcher.travel_to_realm("dungeon")          # run with --player-session (shoot script): the vault as a player meets it
		await _arrived("dungeon")
		await _shoot("h04_dungeon")
		var d := _launcher.active_world
		for step: Array in [["alcove_sanctuary", "open_station_panel", ["alchemy_bench", 0], "close_panel", "d3_alcove_bench"],
				["reliquary_bridge", "open_puzzle_panel", [0], "close_puzzle_panel", "d4_reliquary"],
				["hazards_warden", "open_warden_duel_panel", [0], "close_panel", "d5_warden"]]:
			var o: Object = d.get(String(step[0]))
			if o == null:
				_note("PROBLEM no %s in the dungeon" % step[0])
				continue
			o.callv(String(step[1]), step[2])
			await _seconds(0.5)
			await _shoot(String(step[4]))
			o.call(String(step[3]))
			await _frames(4)


func _arrived(scene: String) -> void:
	await _seconds(0.5)
	while _launcher.active_scene_id != scene or _launcher.get(&"_veiled_busy"):
		await process_frame
	await _seconds(6.0)


func _open_each(w: Node, cls: String, lister: String, opener: String, closer: String, shot: String, cap: int) -> void:
	var host: Object = null
	for n: Node in w.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s != null and String(s.get_global_name()) == cls:
			host = n
			break
	if host == null:
		_note("PROBLEM no %s" % cls)
		return
	var i := 0
	for e: Dictionary in host.call(lister):
		if i >= cap:
			break
		host.call(opener, String(e.get("id", "")), 0)
		await _seconds(0.5)
		await _shoot("%s_%d" % [shot, i])
		host.call(closer)
		await _frames(4)
		i += 1


func _ledger(v: LivingValley) -> void:
	var hud: Object = v.get("hud")
	for pid: StringName in RealmLedgerHost.Specs.page_ids():
		if not _pages.is_empty() and not (String(pid) in _pages):
			continue
		var host: RealmLedgerHost = hud.call("realm_ledger")
		if host == null or not host.is_open():
			v.action_toggle_realm_ledger(pid)
			host = hud.call("realm_ledger")
		else:
			host.open(pid)
		await _shoot("l_" + String(pid))
		if _far:
			_scroll_ends(host)
			await _frames(4)
			await _grab("l_%s_far_end" % pid)
	var h: RealmLedgerHost = hud.call("realm_ledger")
	if h != null:
		_note("ledger pages met: %s; now: %s" % [str(h.get(&"_met").keys()), str(h.get(&"_now").keys())])
		h.close()
	await _frames(4)


func _cards(v: LivingValley) -> void:
	for c: Array in [["k1_codex", "action_open_codex", "action_close_codex"], ["k2_notice_board", "action_open_notice_board", "action_close_notice_board"],
			["k3_atlas", "action_open_atlas", "action_close_atlas"], ["k5_worldline", "action_toggle_worldline_ledger", "action_toggle_worldline_ledger"], ["k6_chronicle_book", "action_toggle_book", "action_toggle_book"]]:
		v.call(String(c[1]))
		await _seconds(0.6)
		await _shoot(String(c[0]))
		v.call(String(c[2]))
		await _frames(4)
	for st: Dictionary in v.get("activity_stations").call("list_stations"):
		var id := String(st.get("id", ""))
		v.action_open_activity_station(id)
		await _seconds(0.4)
		await _shoot("k7_station_" + id)
		v.action_close_activity_station()
		await _frames(4)
	for e: Dictionary in (v.get("road_encounters").call("list_encounters") as Array).slice(0, 2):
		v.action_open_road_encounter(String(e.get("id", "")))
		await _seconds(0.4)
		await _shoot("k8_road_" + String(e.get("id", "")))
		v.action_close_road_encounter()
		await _frames(4)


func _council(v: LivingValley) -> void:
	v.action_open_activity_station("war_council_table")
	await _seconds(0.4)
	await _shoot("w1_war_council")
	v.get("activity_stations").call("_on_card_choice", "realm_decrees")
	await _seconds(0.4)
	await _shoot("w2_decrees")
	_scroll_ends(v)
	await _shoot("w3_decrees_far_end")
	v.action_close_activity_station()
