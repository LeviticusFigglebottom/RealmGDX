extends SceneTree
## Player-facing words (first-look lane, round four): no page a player can open speaks of the program.
##   PW1  every codex entry, known and only heard of: a title, a kind, a line, and no builders' word anywhere
##   PW2  the New Journey's "Where you begin": only places the player arrives in, one today; a plan hamlet joins by itself
##   PW3  the title's pages (journey, settings, load, codex) are clean
##   PW4  the valley's pages (HUD, pause, journal tabs, map, almanac, codex, photo card) are clean
##   PW5  the almanac, the pause menu and the Chronicle say the same year
##   PW7  a save labelled with the Chronicle's name for the village shows the village's; other labels stay
##   PW8  the region plan in the tree, switched on, puts its own hamlets in the list
##   PW9  names of our own world outside the codex: every one the game's scripts carry in a line of text is put right by
##        PlayerWords.our_names, and the notice toast shows them so
##   PW10 at the display layer: with OurWorldNames installed, any Control draws those names put right (a panel's,
##        a market row's or a map label's line, written by a sim), together with the home town's, and leaves other lines be
##   PW11 when the first line sends the player to Ser Aldric "in the morning", he is in his yard all morning by his own schedule
##        (the card that named his hours went with The Road In, 31 December: this line stands in its place); and a text that asks for
##        somebody's hours still gets them from the schedule, in the calendar's words
##   PW6  control: the scan finds the words it is there to find
##   godot --headless --path game --script res://tests/ui/test_player_words.gd

const Scan := preload("res://tests/ui/player_text_scan.gd")
const Words := preload("res://ui/codex/codex_words.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")
const OurWorldNames := preload("res://ui/kit/our_world_names.gd")
const TownName := preload("res://scenes/valley/town_name.gd")

const GATES := 11

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	print("  [%s] [%s] %s -- %s" % ["PASS" if cond else "FAIL", gid, title, str(detail)])
	if cond:
		_passed += 1
	else:
		_failed += 1


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _control() -> void:
	var missed := []
	for t: String in ["Academy [M9]", "144x156x128 vox", "SLOT 0  ·  HUD VISIBLE", "EXPORT user://photos", "Calendar Almanac (G-48)", "JOB-034 Live MP3 Pack", "from HorologyBellSim",
			"Base Cost Cp: 240", "reagent.ember", "mixed_forest", "5 VOXEL BACKLOG", "Canonical Spells", "M3–M12 Rollouts", "#f2b84b", "Year %d"]:
		if Scan.bad_word(t) == "":
			missed.append(t)
	var wrong := []
	for t: String in ["17 Ciderfall, Year 5", "The inn on the square. Marta keeps the fire, the beds and the news.", "Worth 240 coppers", "[E] Talk", "1 of 2", "40 kilometres", "Order of the Brass Orrery"]:
		if Scan.bad_word(t) != "":
			wrong.append([t, Scan.bad_word(t)])
	_gate("PW6", missed.is_empty() and wrong.is_empty(), "the scan knows builders' words from a player's", "missed %s, wrongly caught %s" % [missed, wrong])


## Every quoted text in the game's scripts (not tests, not tools, not comments) that names a place or people of our
## own world: [file, name, text].
func _our_world_lines() -> Array:
	var re := RegEx.create_from_string(Scan.OUR_WORLD)
	var lit := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var out := []
	var dirs := ["res://"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub: String in DirAccess.get_directories_at(d):
			if not (sub in ["tests", "tools", "addons", ".godot", "bin"]):
				dirs.append(d.path_join(sub))
		for f: String in DirAccess.get_files_at(d):
			if not f.ends_with(".gd") or f.begins_with("test_") or f.begins_with("capture_"):
				continue
			var src := FileAccess.get_file_as_string(d.path_join(f))
			if re.search(src) == null:
				continue
			for line: String in src.split("\n"):
				if line.strip_edges().begins_with("#"):
					continue
				for m: RegExMatch in lit.search_all(line):
					var hit := re.search(m.get_string(1))
					if hit != null:
						out.append([d.path_join(f), hit.get_string(), m.get_string(1)])
	return out


## Is Ser Aldric in his yard at every half hour of `phase`, by his schedule?
func _in_the_yard_all(phase: String) -> bool:
	var table := ResidentScheduleTable.new(1, false)
	var seen := 0
	for i in 48:
		if CalendarHud.phase_for_hour(i / 2) == phase:
			seen += 1
			if String(table.at("ser_aldric", i * 30).get("zone", "")) != "yard":
				return false
	return seen > 0


func _entries() -> void:
	var world_re := RegEx.create_from_string(Scan.OUR_WORLD)
	var carried := _our_world_lines()
	var left := []
	for c: Array in carried:
		var after := world_re.search(PlayerWords.our_names(String(c[2])))
		if after != null:
			left.append([c[0], after.get_string(), String(c[2]).substr(0, 70)])
	for l: Array in left.slice(0, 200):
		print("    ", l)
	var bar := NoticeToastBar.new()
	root.add_child(bar)
	await _frames(2)
	bar._push_toast_card({"seq": 9001, "count": 1, "text": "MURANO CRISTALLO MONOPOLY CHARTER GRANTED to Matteo of Murano Wharf (Baltic Strand-Right Crown)"})
	await _frames(2)
	var shown := ""
	for b: Node in bar.find_children("ToastBody", "Label", true, false):
		shown = (b as Label).text
	bar.queue_free()
	_gate("PW9", carried.size() > 50 and left.is_empty() and shown != "" and world_re.search(shown) == null,
		"names of our own world are put right wherever a line is shown", "%d lines carry one, %d not put right; the toast says: %s" % [carried.size(), left.size(), shown])
	OurWorldNames.ensure()
	var lab := Label.new()
	lab.text = "Murano Wharf pays the Baltic Strand-Right Crown; mules wait at the Aosta Foothill Gate for the COMO SILK STAPLE"
	root.add_child(lab)
	await _frames(1)
	var drawn := lab.atr(lab.text)
	var held := TownName.swap(null, "Galormar")
	var both := lab.atr("Galormar buys Murano glass")
	held = TownName.swap(held, "")
	var plain := "The inn on the square. Marta keeps the fire."
	var plain_drawn := lab.atr(plain)
	lab.queue_free()
	_gate("PW10", world_re.search(drawn) == null and drawn != lab.text and both.begins_with(ValleyMap.HOME_NAME) and world_re.search(both) == null and plain_drawn == plain,
		"a sim's line is drawn with the world's own names, the home town's too; other lines stay", "%s | %s" % [drawn, both])
	var aim := WilkinLine.words(WilkinLine.aim_key({"yes": 1}, "aldric", 21 * 60))
	var hint := OrientationLine.hours_words("{hours:ser_aldric:drilling_recruits}")
	_gate("PW11", aim.contains("Ser Aldric in the morning") and _in_the_yard_all("Morning") and not _in_the_yard_all("Dusk")
			and hint.contains("Morning") and hint.contains("08:00 to 13:00"),
		"Ser Aldric is in his yard when the first line says he is (and by his hours not at dusk)", [aim, hint])
	var env := {"chunks_by_tag": {"VALL": {"decoded_sections": {"255": {"valley_map": {"hamlets": [{"name": "Galormar"}]}}}}}}
	var named := [MainMenu.home_named("Galormar (Autosave)", env), MainMenu.home_named("Galormar", env), MainMenu.home_named("My Galormar run", env), MainMenu.home_named("Galormar (x)", {})]
	_gate("PW7", named == ["Belorgard (Autosave)", "Belorgard", "My Galormar run", "Galormar (x)"], "an older save shows the village's name, and only there", named)
	var m := WorldCodexModel.new(1, null, true, "", true, true)
	var bad := []
	var thin := []
	var n := 0
	var kept := 0
	for cid: String in m.get_chapter_order():
		for eid: String in m.get_chapter_entry_ids(cid):
			var e := m.get_entry(eid)
			n += 1
			if Words.hidden(e):
				kept += 1
				continue
			for known: bool in [true, false]:
				var p := Words.page(e if known else m.get_entry_for_slot(0, eid), known)
				if String(p["title"]) == "" or String(p["kind"]) == "" or String(p["line"]).length() < 12 or String(p["hint"]) == "":
					thin.append([e["id"], p["title"], p["kind"], p["line"]])
				var all: Array = [p["title"], p["kind"], p["under"], p["line"], p["hint"], p["notes"]]
				for f: Array in p["facts"]:
					all.append_array(f)
					if String(f[1]).strip_edges() == "":
						thin.append([e["id"], f])
				for t: String in all:
					var b := Scan.bad_word(t)
					if b != "":
						bad.append([e["id"], b, t.substr(0, 80)])
	for b: Array in bad.slice(0, 300):
		print("    ", b)
	for b: Array in thin.slice(0, 20):
		print("    thin ", b)
	_gate("PW1", n >= 850 and bad.is_empty() and thin.is_empty() and kept <= 14, "every page of the codex in plain words", "%d entries, %d about the program left out, %d words, %d thin" % [n, kept, bad.size(), thin.size()])


func _places(menu: MainMenu) -> void:
	menu.set_wizard_step(MainMenu.STEP_ORIGIN)
	await _frames(2)
	var roster: Array = menu.spawn_ui_handle["roster"]
	var one: Array = menu.spawn_ui_handle["places"]
	var page := menu.find_child("OriginDetail", true, false)
	var said := ""
	for l: Node in page.find_children("*", "Label", true, false):
		said += (l as Label).text + "\n"
	print("    origin page: %s" % said.replace("\n", " / "))
	var alone := menu.find_child("SettlementList", true, false) == null
	var pic := page.find_child("Picture", true, false) as TextureRect
	var pictured := pic != null and pic.texture != null     # read now: choosing a place builds the page anew
	# The region's hamlets, as the plan lists them: the hub, one of the Chronicle's settlements, one it does not know.
	var other: Dictionary = roster[1]
	var plan := func() -> Array:
		return [{"id": "hub", "hub": true, "settlement_id": int(roster[0]["id"])}, {"id": "hamlet_1", "settlement_id": int(other["id"]), "biome": "birch_hills"},
			{"id": "hamlet_3", "settlement_id": int(other["id"]), "of": "hamlet_1"},      # of its parish, without an inn: not offered
			{"id": "hamlet_2", "settlement_id": 0}]
	var q := JourneyPlaces.new()
	q.plan_hamlets = plan
	var ch: Object = menu.watch_mode.ch
	var without := q.open(roster, ch.call(&"get_settlements"), 1, {}, {})
	var knobs := {"start.place": {"key": "start.place"}}
	q.country_open = false
	var shut := q.open(roster, ch.call(&"get_settlements"), 1, {}, knobs).size()      # the country shut: the knob alone opens nothing
	q.country_open = true
	var no_knob := q.open(roster, ch.call(&"get_settlements"), 1, {}, {}).size()
	var with_knob := q.open(roster, ch.call(&"get_settlements"), 1, {}, knobs)
	menu.journey_places = q
	var had: Dictionary = menu.schema_config.knobs_by_key
	menu.schema_config.knobs_by_key = had.merged(knobs)
	menu.choose_start_place("hamlet_1")
	await _frames(2)
	var cards := menu.find_children("Place_*", "PanelContainer", true, false).size()
	var chosen := menu.start_place()
	menu.choose_start_place("hamlet_2")
	var refused := menu.start_place()
	menu.schema_config.knobs_by_key = had
	menu.journey_places = JourneyPlaces.new()
	# The region's own plan, with its switch on: its hamlets come by themselves, under the Chronicle's names.
	var was := OS.get_environment("REALM_REGION")
	OS.set_environment("REALM_REGION", "1")
	var shut_q := JourneyPlaces.new()
	shut_q.country_open = false
	var real_shut := shut_q.open(roster, ch.call(&"get_settlements"), menu.schema_config.active_seed, {}, knobs).size()
	var real := JourneyPlaces.new().open(roster, ch.call(&"get_settlements"), menu.schema_config.active_seed, {}, knobs)      # the data as shipped opens the country
	OS.set_environment("REALM_REGION", was)
	var named := real.filter(func(w: Dictionary) -> bool: return String(w["name"]) != "" and String(w["place"]) != "" and Scan.bad_word(String(w["line"])) == "")
	_gate("PW8", real_shut == 1 and real.size() > 1 and named.size() == real.size(), "the region's hamlets join the list: the shipped data opens the country (shut: %d place)" % real_shut, real.map(func(w: Dictionary) -> String: return "%s (%s)" % [w["name"], w["line"]]))
	menu.choose_start_place("hub")
	await _frames(1)
	_gate("PW2", one.size() == 1 and String(one[0]["name"]) == ValleyMap.HOME_NAME and alone and pictured and not said.contains("souls") and not said.contains("City")
			and without.size() == 1 and shut == 1 and no_knob == 1 and with_knob.size() == 2 and String(with_knob[1]["place"]) == "hamlet_1" and cards == 2 and chosen == "hamlet_1" and refused == "hub",
		"only places one arrives in are offered", "picture %s; today %d of %d settlements; with the region %d, cards %d, chosen %s, unknown falls back to %s" % [pictured, one.size(), roster.size(), with_knob.size(), cards, chosen, refused])


func _settings(under: Node) -> Array:
	return under.find_children("*", "", true, false).filter(func(n: Node) -> bool: return (n.has_method(&"select_tab") and n.get_script().resource_path.ends_with("settings_window.gd")) and (n as Control).is_visible_in_tree())


func _menu(menu: MainMenu) -> void:
	var bad := []
	var pages := 0
	var look := func(what: String) -> void:
		for b: Array in Scan.scan(root):
			bad.append([what] + b)
	for sc: String in [MainMenu.SCREEN_TITLE, MainMenu.SCREEN_NEW_GAME, MainMenu.SCREEN_LOAD_GAME, MainMenu.SCREEN_CODEX, MainMenu.SCREEN_SETTINGS]:   # the credits name files and licences: a legal text
		menu.show_screen(sc)
		await _frames(4)
		pages += 1
		look.call(sc)
		if sc == MainMenu.SCREEN_SETTINGS:
			for s: Node in _settings(root):
				for tab: StringName in [&"display", &"audio", &"controls", &"accessibility", &"gameplay"]:
					s.call(&"select_tab", String(tab))
					await _frames(2)
					pages += 1
					look.call("settings %s" % tab)
		if sc == MainMenu.SCREEN_NEW_GAME:
			for st: int in [MainMenu.STEP_REALM, MainMenu.STEP_ORIGIN]:
				menu.set_wizard_step(st)
				await _frames(4)
				pages += 1
				look.call("journey %d" % st)
			for tab: String in ["rules", "history"]:
				menu.call(&"_open_advanced", tab)
				await _frames(6)
				pages += 1
				look.call("advanced " + tab)
			menu.set_advanced_world_rules_open(false)
		if sc == MainMenu.SCREEN_CODEX and menu.codex_screen != null:
			for c: String in menu.codex_model.get_chapter_order():
				menu.codex_screen.select_chapter(c)
				await _frames(1)
				pages += 1
				look.call("codex " + c)
	menu.show_screen(MainMenu.SCREEN_TITLE)
	await _frames(2)
	for b: Array in bad.slice(0, 40):
		print("    ", b)
	_gate("PW3", pages >= 14 and bad.is_empty(), "the title's pages are in plain words", "%d pages, %d words" % [pages, bad.size()])


func _valley(v: LivingValley) -> void:
	var bad := []
	var pages := 0
	var look := func(what: String) -> void:
		for b: Array in Scan.scan(root):
			bad.append([what] + b)
	await _frames(6)
	look.call("hud")
	v.pause_menu.open()
	await _frames(2)
	look.call("pause")
	var paused_at: String = ""
	for l: Node in v.pause_menu.find_children("*", "Label", true, false):
		if (l as Label).text.contains("Year "):
			paused_at = (l as Label).text
	v.pause_menu.close()
	await _frames(2)
	pages += 2
	for id: StringName in v.hud_orchestrator.screens_host.get_tab_order():
		if v.action_open_realm_hub(id):
			pages += 1
			await _frames(6)
			look.call(String(id))
			v.hud_orchestrator.close_screens()
			await _frames(1)
	v.action_open_codex()
	await _frames(4)
	for c: String in v.hud_orchestrator.codex_model.get_chapter_order():
		v.hud_orchestrator.codex_screen.select_chapter(c)
		await _frames(1)
		pages += 1
		look.call("codex " + c)
	v.action_close_codex()
	v.action_toggle_season_almanac(true)
	await _frames(4)
	pages += 1
	look.call("almanac")
	var year := int(v.session.chronicle.call(&"get_year"))
	var alm := ""
	for l: Node in root.find_children("YearLabel", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			alm = (l as Label).text
	v.action_toggle_season_almanac(false)
	await _frames(2)
	v.action_toggle_photo_mode(true)
	await _frames(3)
	pages += 1
	look.call("photo")
	v.action_toggle_photo_mode(false)
	await _frames(2)
	for b: Array in bad.slice(0, 300):
		print("    ", b)
	_gate("PW4", pages >= 20 and bad.is_empty(), "the valley's pages are in plain words", "%d pages, %d words" % [pages, bad.size()])
	_gate("PW5", alm == "YEAR %d" % year and paused_at.contains("Year %d" % year) and PlayerWords.date_words("Y5 M07 D17") == "17 Ciderfall, Year 5",
		"one year on every page", "the Chronicle %d, the almanac %s, the pause menu %s" % [year, alm, paused_at])


func _run() -> void:
	_control()
	await _entries()
	var tmp := OS.get_user_data_dir().path_join("player_words_tmp_%d" % OS.get_process_id())
	DoorTest._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher := DoorTest.make_launcher(self, tmp, "pw")
	await _frames(2)
	var menu := launcher.menu_node as MainMenu
	menu.start_new_game_flow(1)
	await _frames(2)
	await _places(menu)
	await _menu(menu)
	var j: Dictionary = DoorTest.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	await _frames(1)
	var v := launcher.active_world as LivingValley
	if bool(j.get("ok", false)) and v != null:
		await _valley(v)
	else:
		_gate("PW4", false, "New Journey boots the valley", j.get("error", ""))
	launcher.queue_free()
	await _frames(4)
	DoorTest._rm_tree(tmp)
	if _passed + _failed != GATES:
		_failed += 1
		print("  [FAIL] only %d of %d gates reported" % [_passed + _failed - 1, GATES])
	print("PLAYER WORDS SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
