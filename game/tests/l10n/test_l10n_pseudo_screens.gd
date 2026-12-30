extends SceneTree
## A79 / L-292: the screens a player opens, read in the pseudo tongue. UiStrings.pseudo_localize_enabled accents every
## word that comes out of a string table, so what still stands in plain English was written in code, or is a name or a
## line of a data file (which another tongue would ship as its own file).
##
##   PS1  Title, New Journey (both pages and Advanced), Load, Credits, Settings (every tab)
##   PS2  in the valley: the HUD, the pause menu, every hub page, the Chronicle Book, one talk
##        Per screen: at most the plain lines tests/l10n/pseudo_leaks.json allows it (the count may only fall), and at least one accented line. Each line left is printed.
##   PS3  planted faults: a label written in code is named; one out of the table is not
##   PS4  the rows of data files whose words the table holds by their ids say there what their file says; planted: one that differs is named
## Headless: godot --headless --path game --script res://tests/l10n/test_l10n_pseudo_screens.gd   (exit = failures)
##   PS5  a line that is the whole name of a person or place of this very world is counted apart ("names"): no tongue says it otherwise.
##        A name of nothing but words the table writes small is English; planted: a sentence with a name in it is, and a name of another world
##   PS6  what a person says is composed by the dialogue grammar (data/dialogue, a grammar of its own for every tongue: owed, after batch 12)
##        and is no row of the table: counted apart ("speech"), line by line, and printed; planted: a line nobody said is not speech
## `-- --write` writes the counts found, never above those that stand.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const LeakAudit := preload("res://polish/l10n_leak_audit.gd")
const MainMenuT := preload("res://scenes/menu/main_menu.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const ALLOWED := "res://tests/l10n/pseudo_leaks.json"

var _passed := 0
var _failed := 0
var _audit: LeakAudit = null
var _allowed: Dictionary = {}
var _counts: Dictionary = {}
var _allowed_names: Dictionary = {}
var _name_counts: Dictionary = {}
var _names: Dictionary = {}          # name -> true: people and places of the world on the screen
var _allowed_speech: Dictionary = {}
var _speech_counts: Dictionary = {}
var _speech: Dictionary = {}         # the lines the talk's last answer holds
var _small: Dictionary = {}          # the words the table writes small somewhere: English ones


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  %s: %s" % ["PASS" if cond else "FAIL", msg])


func _settle(n := 4) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _screen(tag: String, page: Node) -> void:
	await _settle(3)
	if page == null:
		_ok(false, "%s is open" % tag)
		return
	var plain: Array[Dictionary] = []
	var named: Array[String] = []
	var spoken: Array[String] = []
	for r: Dictionary in _audit.plain_texts(page, tag):
		if _is_name(String(r["text"])):
			named.append(String(r["text"]))
		elif _speech.has(String(r["text"])):
			spoken.append(String(r["text"]))
			print("    speech %s | %s" % [r["where"], r["text"]])
		else:
			plain.append(r)
	var bare := _audit.scan_tree(page, tag)
	_ok(bare.is_empty(), "%s: no key is shown as it stands (%s)" % [tag, LeakAudit.summary(bare)])
	var said := 0
	for row: Array in _audit.shown_texts(page):
		said += 1 if String(row[1]).contains("[!!") else 0
	for r: Dictionary in plain:
		print("    plain  %s | %s" % [r["where"], r["text"]])
	if not named.is_empty() or int(_allowed_names.get(tag, 0)) > 0:
		_name_counts[tag] = named.size()
		_ok(named.size() <= int(_allowed_names.get(tag, 0)), "PS5 %s: %d names of this world (allowed %d): %s" % [tag, named.size(), int(_allowed_names.get(tag, 0)), ", ".join(named)])
	if not spoken.is_empty() or int(_allowed_speech.get(tag, 0)) > 0:
		_speech_counts[tag] = spoken.size()
		_ok(spoken.size() <= int(_allowed_speech.get(tag, 0)), "PS6 %s: %d lines of speech composed in English only (allowed %d)" % [tag, spoken.size(), int(_allowed_speech.get(tag, 0))])
	_counts[tag] = plain.size()
	var most := int(_allowed.get(tag, 0))
	_ok(said > 0 and plain.size() <= most, "%s: %d lines out of the tables, %d plain (allowed %d)" % [tag, said, plain.size(), most])
	if plain.size() < most:
		print("  NOTE: %s does better than its number: lower it to %d in %s" % [tag, plain.size(), ALLOWED])


## Whether `line` is the whole name of somebody or some place of this world, and not a thing the table has English words for.
func _is_name(line: String) -> bool:
	if not _names.has(line):
		return false
	for word: String in line.split(" ", false):
		if word.length() >= 3 and not _small.has(word.to_lower()):
			return true
	return false


## What the talk's answer `resp` says, as the audit reads it: line by line, cut where it cuts.
func _hear(resp: Dictionary) -> void:
	_speech.clear()
	for l: Dictionary in resp.get("lines", []):
		for part: String in String(l.get("text", "")).split("\n"):
			if part.strip_edges() != "":
				_speech[part.strip_edges().substr(0, 120)] = true


## The people and places of `ch`, a Chronicle.
func _learn_names(ch: Object) -> void:
	_names.clear()
	for n: Dictionary in ch.call(&"get_notables", 0):
		_names[String(n["name"])] = true
	for s: Dictionary in ch.call(&"get_settlements"):
		_names[String(s["name"])] = true
		if ch.has_method(&"commoners"):
			for m: Dictionary in ch.call(&"commoners", int(s["id"])):
				_names[String(m["name"])] = true
	_names.erase("")


func _run() -> void:
	print("=== test_l10n_pseudo_screens ===")
	root.size = Vector2i(1600, 900)
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(ALLOWED))
	_allowed = (doc as Dictionary).get("plain_lines", {}) if doc is Dictionary else {}
	_allowed_names = (doc as Dictionary).get("names", {}) if doc is Dictionary else {}
	_allowed_speech = (doc as Dictionary).get("speech", {}) if doc is Dictionary else {}
	var words := UiPanelModel.shared_strings()
	var small := RegEx.create_from_string("(?<![A-Za-z{_])[a-z]{3,}(?![a-z_}])")
	for k_v: Variant in words.all_keys():
		for hit: RegExMatch in small.search_all(words.english_of(String(k_v))):
			_small[hit.get_string()] = true
	words.set_pseudo_localize(true)
	_audit = LeakAudit.new(words)
	await _planted()
	var tmp := OS.get_user_data_dir().path_join("l10n_pseudo")
	DirAccess.make_dir_recursive_absolute(tmp.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(tmp.path_join("prefs"))
	await _title_side(tmp)
	await _in_world(tmp)
	words.set_pseudo_localize(false)
	if "--write" in OS.get_cmdline_user_args():
		for k: String in _counts:
			_counts[k] = mini(int(_counts[k]), int(_allowed.get(k, 9999)))
		for k: String in _name_counts:
			_name_counts[k] = mini(int(_name_counts[k]), int(_allowed_names.get(k, 9999)))
		for k: String in _speech_counts:
			_speech_counts[k] = mini(int(_speech_counts[k]), int(_allowed_speech.get(k, 9999)))
		var f := FileAccess.open(ALLOWED, FileAccess.WRITE)
		f.store_string(JSON.stringify({"format": "realm-l10n-pseudo-leaks/1",
			"doc": "Plain English lines each screen still shows in the pseudo tongue (test_l10n_pseudo_screens): names, lines of data files, and words still in code. A number may only fall.",
			"names_doc": "Whole names of people and places of the world on the screen: no tongue says them otherwise. A number may only fall.",
			"speech_doc": "Lines a person says, composed by the dialogue grammar, which exists in English only: owed. A number may only fall.",
			"speech": _speech_counts, "names": _name_counts, "plain_lines": _counts}, " ") + "\n")
		f.close()
	print("L10N_PSEUDO_SCREENS_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


func _planted() -> void:
	var box := VBoxContainer.new()
	root.add_child(box)
	var a := Label.new()
	a.text = ScreenWords.w("screen.common.player_seat", {"n": 1})
	box.add_child(a)
	_ok(_audit.plain_texts(box, "plant").is_empty(), "PS3 a line out of the table is not named (%s)" % a.text)
	var b := Label.new()
	b.text = "The door is barred"
	box.add_child(b)
	var got := _audit.plain_texts(box, "plant")
	_ok(got.size() == 1 and String(got[0]["text"]) == b.text, "PS3 planted: a line written in code is named (%s)" % str(got))
	b.text = "3 x menu.back, twice"
	_ok(_audit.scan_tree(box, "plant").size() == 1, "PS3 planted: a key drawn inside a line is named")
	_names = {"Katla of Quenewyn": true, "Steel knife": true}
	_ok(_is_name("Katla of Quenewyn"), "PS5 a name of this world is a name")
	_ok(not _is_name("Katla of Quenewyn is waiting at the well"), "PS5 planted: an English sentence with a name in it stays English")
	_ok(not _is_name("Thora of Corilias"), "PS5 planted: a name of another world is none here")
	_ok(not _is_name("Steel knife") and _small.size() > 500, "PS5 planted: English words are no name, though somebody bore them (%d words)" % _small.size())
	_names.clear()
	box.queue_free()
	var rows: Array = ScreenWords.said([{"id": "low road", "word": "menu.back", "n": 3}])
	_ok(ScreenWords.put("{a} of {b}, {a}", [1, "x"]) == "1 of x, 1" and ScreenWords.put("%d left", [2]) == "2 left"
		and String(rows[0]["word"]).contains("[!!") and String(rows[0]["id"]) == "low road" and int(rows[0]["n"]) == 3,
		"PS3 a table is said word by word and its ids are left alone; what is set in late lands in its place (%s)" % str(rows))
	var words := UiPanelModel.shared_strings()
	words.set_pseudo_localize(false)
	var apart := _rows_apart()
	var acts: Array = (DataRoot.load_json("input/actions.json") as Dictionary)["actions"]
	_ok(apart.is_empty() and acts.size() > 50, "PS4 the table says of every action, way to begin, subject and kind of folk what its file says (%s)" % str(apart))
	_ok(_rows_apart("Jump twice") == ["controls.action.jump"], "PS4 planted: a row that says something else than its file is named (%s)" % str(_rows_apart("Jump twice")))
	words.set_pseudo_localize(true)
	var theirs := ScreenWords.row("dialogue.choice.farewell", "Walk warm.")
	_ok(theirs == "Walk warm." and ScreenWords.row("dialogue.choice.farewell", "Farewell.").contains("[!!"), "PS4 another theme's own word for the same row is not written over (%s)" % theirs)
	await _settle(1)


func _title_side(tmp: String) -> void:
	var menu: MainMenu = MainMenuT.new()
	menu.saves_root = tmp.path_join("saves")
	menu.prefs_dir = tmp.path_join("prefs")
	root.add_child(menu)
	await _settle()
	menu.set_locale("pseudo")
	menu.show_screen("title")
	await _screen("title", menu.get("_title_view") as Control)
	menu.start_new_game_flow(1)
	await _settle()
	var ng := menu.get("_new_game_view") as Control
	await _screen("new journey, your realm", ng)
	menu.set_advanced_world_rules_open(true)
	await _screen("new journey, advanced", menu.get("_advanced_view") as Control)
	menu.set_advanced_world_rules_open(false)
	menu.set_wizard_step(menu.STEP_ORIGIN)
	await _settle()
	_learn_names((menu.get("watch_mode") as Object).get("ch") as Object)
	await _screen("new journey, where you begin", ng)
	for row: Array in [["load_game", "_load_view", "load journey"], ["credits", "_credits_view", "credits"]]:
		menu.show_screen(String(row[0]))
		await _screen(String(row[2]), menu.get(String(row[1])) as Control)
	menu.show_screen("settings")
	await _settle()
	var sw := menu.settings_window()
	for tab: String in (sw.call(&"tab_ids") as PackedStringArray):
		sw.call(&"select_tab", tab)
		await _screen("settings, %s" % tab, sw)
	menu.queue_free()
	await _settle()


func _in_world(tmp: String) -> void:
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(8)
	_learn_names(lv.session.chronicle)
	_names[lv.session.settlement_name()] = true
	for a: ValleyResidents.Agent in lv.ai_director.residents.agents:
		_names[a.speaker] = true
		_names[String(a.person.get("name", ""))] = true
	_names.erase("")
	await _screen("valley, hud", lv.hud)
	lv.pause_menu.call(&"open")
	await _screen("valley, pause menu", lv.pause_menu)
	lv.pause_menu.call(&"close")
	await _settle(2)
	var host := lv.hud_orchestrator.screens_host
	for sid: StringName in host.get_tab_order():
		host.open_screen(sid)
		await _settle(2)
		if host.is_open() and host.active_screen_id() == sid:
			await _screen("hub, %s" % sid, host.active_screen())
	host.close()
	await _settle(2)
	await _talk(lv)
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(2)


func _talk(lv: LivingValley) -> void:
	var talk := ValleyTalk.of(lv)
	var me := lv.player_actor.global_position
	var cands: Array = talk.call(&"_candidates")
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return me.distance_to(a.pos) < me.distance_to(b.pos))
	for c: Dictionary in cands.slice(0, 8):
		var at: Vector3 = c.pos
		var p := at + Vector3(0.0, 0.1, 1.2)
		lv.player_actor.global_position = p
		lv.player_actor.face_yaw = ResidentTalk.yaw_toward(p, at)
		lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		await _settle(6)
		if String(lv.interact_target().get("kind", "")) != "talk":
			continue
		lv.action_context_interact()
		await _settle(4)
		if talk.is_open():
			_hear(talk.last_response)
			_ok(not _speech.has("The door is barred") and not _speech.is_empty(), "PS6 planted: a line nobody said is not speech (%d said)" % _speech.size())
			await _screen("talk", talk.panel.get(&"_root") as Control)
			_speech.clear()
			return
	_ok(false, "a talk opens (%d people about)" % cands.size())


## The keys whose words in the table are not those of the data row they stand for (or are missing).
func _rows_apart(jump := "") -> Array[String]:
	var own := {}
	for a: Dictionary in (DataRoot.load_json("input/actions.json") as Dictionary)["actions"]:
		own["controls.action." + String(a["id"])] = jump if jump != "" and String(a["id"]) == "jump" else String(a.get("label", ""))
	for e: Dictionary in (DataRoot.load_json("config/experiences.json") as Dictionary)["experiences"]:
		own["new_game.way.%s.name" % e["id"]] = String(e["label"])
		own["new_game.way.%s.line" % e["id"]] = String(e["pitch"])
	var subjects: Dictionary = (DataRoot.load_json("config/journey_words.json") as Dictionary)["subjects"]
	for g: String in subjects:
		for k: String in ["name", "line"]:
			own["new_game.subject.%s.%s" % [g.to_lower(), k]] = String((subjects[g] as Dictionary).get(k, ""))
	for g: Dictionary in TownFolk.doc().get("groups", []):
		own["new_game.folk." + String(g["id"])] = String(g["label"])
	var talk: Dictionary = (DataRoot.load_json("themes/fantasy/dialogue/greeting.json") as Dictionary)["symbols"]
	for sym: String in talk:
		if sym.begins_with("menu.") and (talk[sym] as Array).size() == 1:
			own["dialogue.choice." + sym.trim_prefix("menu.")] = String(talk[sym][0])
	for gid: String in ["world.size", "combat.difficulty"]:      # (a sample; tools/l10n_lint/data_rows.py asks for every row)
		own["new_game.rule.%s.line" % gid] = String(((DataRoot.load_json("config/journey_words.json") as Dictionary)["rules"][gid] as Dictionary)["line"])
	var out: Array[String] = []
	for key: String in own:
		if String(own[key]) != "" and (not UiPanelModel.shared_strings().has_key(key) or ScreenWords.raw(key) != String(own[key])):
			out.append(key)
	return out
