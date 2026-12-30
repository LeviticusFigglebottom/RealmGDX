extends SceneTree
## Controls words (cloud T): larger text without cut words on every page (docs/cloud/t/CONTROLS_WORDS.md). Every row of
## the interface scale's limit (AccessibilityLive.SMALLEST_CANVAS, docs/cloud/t/UI_SCALE.md) is measured: at its text
## size, on its canvas (the smallest the limit lets a window's pages have, whatever scale the player chose), every page
## the pad-reach audit opens goes through TextFitAudit: no Label or Button whose words are cut, ellipsised, broken
## mid-word, run over their neighbours or past the page. The last row is the largest text the game offers, 1.75.
##
##   TF1  each Title screen (Title, New Journey's pages and Advanced, Load Journey, Credits, World Codex, Co-op,
##        Settings on every tab (RB turns tabs), Mod Manager, the character creator's pages): no cut words
##   TF2  the Realm Ledger, every page: no cut words
##   TF3  planted fault: a label forced to a fixed width with clip_text, one ellipsised, one breaking mid-word and
##        one running past a clipping panel are each caught
##   TF8  a button beside a sentence of several lines is not drawn as high as they are; planted, it is
##   TF4  New Journey's rules, every one, with the lands open: their words have grown with the text size, none is cut
##   godot --headless --path game --script res://tests/ui/test_text_fit_largest.gd   (exit = failures)

const MainMenuT := preload("res://scenes/menu/main_menu.gd")
const Fit := preload("res://polish/text_fit_audit.gd")
const Reach := preload("res://polish/pad_reach_audit.gd")
const WordRowT := preload("res://ui/kit/word_row.gd")
const Specs := preload("res://ui/ledger/ledger_specs.gd")
const ValleySessionT := preload("res://scenes/valley/valley_session.gd")

const UI_MAX := 2.0
var TEXT_MAX := 1.75       # the row's text size
var CANVAS := Vector2i.ZERO

## Found, measured and left to the part that owns the file, with the reason. Each still counts and is printed; the
## check fails if one is fixed and still listed here (so the list only shrinks).
## Cut words that belong to another lane's file and are reported there; empty now (the old read-only bindings grid
## in settings_window.gd gave way to the Controls page, which wraps).
const OWNED_ELSEWHERE := {}

var _passed := 0
var _owned_seen := {}
var _failed := 0
var _vp: SubViewport = null
var _all: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % msg)
	else:
		_failed += 1
		print("  FAIL: %s" % msg)


func _frames(n := 3) -> void:
	for _i in n:
		await process_frame


func _pad(btn: JoyButton) -> void:
	Reach.push_pad(_vp, btn)
	await _frames(3)


func _fit(p_tag: String, page: Control) -> void:
	var tag := "%.2f %dx%d %s" % [TEXT_MAX, CANVAS.x, CANVAS.y, p_tag]
	await _frames(3)
	if page == null:
		_ok(false, "TF %s: the page opens" % tag)
		return
	if page.get_viewport().get_visible_rect().size != Vector2(CANVAS):
		_ok(false, "TF %s: the page stands on the canvas meant (it has %s)" % [tag, str(page.get_viewport().get_visible_rect().size)])
		return
	var found := Fit.scan(page, Rect2(Vector2.ZERO, Vector2(_vp.size)))
	for f: Dictionary in found:
		print("    CUT %s | %s | %s '%s' need %.0f have %.0f" % [tag, String(f["kind"]), String(f["path"]), String(f["text"]).left(60).replace("\n", " "), float(f["need"]), float(f["have"])])
	_all.append_array(found)
	var left: Array[Dictionary] = []
	for f: Dictionary in found:
		var owned := ""
		for k: String in OWNED_ELSEWHERE:
			if String(f["path"]).contains(k):
				owned = k
		if owned != "":
			_owned_seen[owned] = int(_owned_seen.get(owned, 0)) + 1
		else:
			left.append(f)
	found = left
	_ok(found.is_empty(), "TF %s: no cut words at text %.2fx on %s (%s)" % [tag, TEXT_MAX, str(CANVAS), Fit.summary(found, page, 4) if not found.is_empty() else "all fit"])


## TF4: every rule of the page, with the country's rules on it and both choices of lands open: the rules' own words grow
## with the player's text size (they stood at 14 while the headings grew), and none is cut.
func _every_rule(menu: Control) -> void:
	var cfg: M6SchemaConfig = menu.get("schema_config")
	cfg.region_view = 1
	menu.call("set_advanced_world_rules_open", true)
	await _frames(4)
	var adv := menu.get("_advanced_view") as Control
	var tier := adv.find_child("TierFilter", true, false) as OptionButton
	tier.select(2)
	tier.item_selected.emit(2)
	var grown := 0
	var small := 0
	for key: String in ["biomes_enabled", "biomes_weights"]:
		var row := adv.find_child("KnobRow_" + key, true, false) as Control
		(row.find_child("ChooseLands", true, false) as Button).button_pressed = true
	await _frames(6)
	for l: Node in adv.find_child("KnobList", true, false).find_children("*", "Label", true, false):
		if (l as Label).get_theme_font_size(&"font_size") >= int(14 * TEXT_MAX):
			grown += 1
		else:
			small += 1
	_ok(grown > 400 and small == 0, "TF4 %.2f: the rules' words follow the text size (%d grown, %d left small)" % [TEXT_MAX, grown, small])
	await _fit("New Journey / Advanced, every rule, the lands open", adv)
	cfg.region_view = -1
	await _pad(JOY_BUTTON_B)


func _run() -> void:
	print("=== test_text_fit_largest ===")
	var binder := InputBinder.new(true)
	binder.apply_slot_to_input_map(0)
	_vp = SubViewport.new()
	CANVAS = Vector2i(AccessibilityLive.smallest_canvas(TEXT_MAX))
	_vp.size = CANVAS
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.gui_disable_input = false
	root.add_child(_vp)
	_ok(_vp.get_visible_rect().size == Vector2(_vp.size) and Vector2i(preload("res://ui/kit/ui_metrics.gd").canvas_size(_vp)) == CANVAS,
		"the pages lay out on a real canvas of %s, not on a headless window without a size" % str(_vp.get_visible_rect().size))
	await _planted()
	# OS environment TEXT_FIT_ROW="1.0 1066x600,1.25 1142x642" measures other rows (to try a looser limit); CI runs the table.
	var rows: Array = preload("res://tests/ui/text_fit_host.gd").rows()
	_ok(is_equal_approx(float(rows[-1]["text"]), 1.75) or OS.get_environment("TEXT_FIT_ROW") != "", "the table's last row is the largest text size offered")
	for row: Dictionary in rows:
		TEXT_MAX = float(row["text"])
		CANVAS = row["canvas"]
		_vp.size = CANVAS
		await _pages()
	print("TEXT_FIT_LARGEST_SUMMARY: passed=%d failed=%d cut=%d" % [_passed, _failed, _all.size()])
	quit(_failed)


func _pages() -> void:
	print("--- text %.2f on %s" % [TEXT_MAX, str(CANVAS)])
	var tmp := OS.get_user_data_dir().path_join("words_text_fit")
	DirAccess.make_dir_recursive_absolute(tmp.path_join("saves/w1"))
	DirAccess.make_dir_recursive_absolute(tmp.path_join("prefs"))
	# The player's saved prefs: the largest text size and UI scale the Settings sliders offer.
	var prefs := ClientPrefsStore.new(true, "", tmp.path_join("prefs"))
	var r1: Dictionary = prefs.set_pref(0, "accessibility.text_size", TEXT_MAX)
	var r2: Dictionary = prefs.set_pref(0, "display.ui_scale", UI_MAX)
	prefs.save_slot(0)
	_ok(bool(r1.get("ok", false)) and bool(r2.get("ok", false)), "text size %.2f and UI scale %.1f are offered and saved" % [TEXT_MAX, UI_MAX])
	var env := SaveGame.build_envelope({
		"world_seed": 42, "tick": 1440 * 2, "theme_id": "fantasy", "registry_hash": 0,
		"game_build": "test", "schema_version": 2, "knob_table": "", "journal_cursor": 0,
		"player_slot_count": 1, "save_serial": 1, "save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "Belorgard", "world_id": "w1",
	}, [SaveGame.make_chunk("KNOB", "{}".to_utf8_buffer()), SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0]))])
	SaveGame.atomic_write(tmp.path_join("saves/w1/manual.rlmsav"), env["bytes"], false)

	var menu: MainMenu = MainMenuT.new()
	menu.saves_root = tmp.path_join("saves")
	menu.prefs_dir = tmp.path_join("prefs")
	_vp.add_child(menu)
	await _frames(4)

	menu.show_screen("title")
	await _fit("Title", menu.get("_title_view") as Control)

	menu.start_new_game_flow(1)
	await _frames(4)
	var ng := menu.get("_new_game_view") as Control
	await _fit("New Journey / Your realm", ng)
	menu.set_advanced_world_rules_open(true)
	await _frames(4)
	var adv := menu.get("_advanced_view") as Control
	if adv != null:
		await _fit("New Journey / Advanced", adv)
		await _pad(JOY_BUTTON_B)
		await _every_rule(menu)
	menu.set_wizard_step(menu.STEP_ORIGIN)
	await _frames(4)
	await _fit("New Journey / Where you begin", ng)
	await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_B)

	for row: Array in [["load_game", "_load_view", "Load Journey"], ["credits", "_credits_view", "Credits"],
			["codex", "_codex_view", "World Codex"], ["coop", "_coop_view", "Co-op"]]:
		menu.show_screen(String(row[0]))
		await _frames(4)
		await _fit(String(row[2]), menu.get(String(row[1])) as Control)
		await _pad(JOY_BUTTON_B)

	menu.show_screen("settings")
	await _frames(4)
	var sw := menu.settings_window()
	if sw != null:
		var tabs: PackedStringArray = sw.call(&"tab_ids")
		for i in tabs.size():
			await _fit("Settings / %s" % String(sw.call(&"active_tab")), sw)
			if String(sw.call(&"active_tab")) == "controls":
				await _told_somewhere(sw)
			await _pad(JOY_BUTTON_RIGHT_SHOULDER)
		await _pad(JOY_BUTTON_B)

	var mm := menu.open_mod_manager(tmp.path_join("no_mods"))
	await _frames(4)
	await _fit("Mod Manager", mm.window())
	await _pad(JOY_BUTTON_B)

	menu.show_screen("creator")
	await _frames(4)
	var cv := menu.get("_creator_view") as Control
	if cv != null and cv.has_method(&"open"):
		cv.call(&"open", 4242, ["Aldwyn Marsh"])
		await _frames(4)
		var seen := {}
		for _i in 5:
			var pg := String(cv.get("page"))
			if seen.has(pg):
				break
			seen[pg] = true
			await _fit("Character creator / %s" % pg, cv.get("window") as Control if cv.get("window") is Control else cv)
			await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	menu.show_screen("title")
	await _frames(2)
	menu.queue_free()
	await _frames(2)

	await _ledger()
	for k: String in OWNED_ELSEWHERE:
		print("  INFO owned elsewhere: %d cut on %s: %s" % [int(_owned_seen.get(k, 0)), k, String(OWNED_ELSEWHERE[k])])
		_ok(int(_owned_seen.get(k, 0)) > 0, "TF the owned-elsewhere entry '%s' is still needed (drop it once its owner fixes it)" % k)


func _ledger() -> void:
	var session := ValleySessionT.new()
	var boot := session.boot({"seed": 14042, "preset": "old_empire", "jump_in_year": 2, "player_slots": [0],
		"starting_coin": 800, "advance_join_day": false})
	_ok(bool(boot.get("ok", false)), "boot a live valley session for the Realm Ledger")
	var host := RealmLedgerHost.new()
	host.player_slot = 0
	host.manage_mouse_mode = false
	host.text_scale = TEXT_MAX   # as the HUD hands it the player's text size
	_vp.add_child(host)
	host.bind({"session": session})
	await _frames(2)
	for pid: StringName in Specs.page_ids():
		host.open(pid)
		await _fit("Ledger / %s" % String(pid), host.window())
	host.close()
	host.queue_free()
	session.release()
	await _frames(2)


func _planted() -> void:
	var win := PanelContainer.new()
	win.size = Vector2(300, 200)
	win.clip_contents = true
	_vp.add_child(win)
	var vb := VBoxContainer.new()
	vb.name = "VBoxContainer"
	win.add_child(vb)
	var fixed := Label.new()
	fixed.name = "FixedWidth"
	fixed.text = "A sentence far too long for the narrow box it was forced into"
	fixed.clip_text = true
	fixed.custom_minimum_size = Vector2(80, 0)
	fixed.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(fixed)
	var ell := Button.new()
	ell.name = "Ellipsised"
	ell.text = "Begin the journey across the realm"
	ell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ell.custom_minimum_size = Vector2(90, 0)
	ell.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(ell)
	var mid := Label.new()
	mid.name = "MidWord"
	mid.text = "Unquestionably"
	mid.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mid.custom_minimum_size = Vector2(30, 0)
	mid.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(mid)
	var spill := Label.new()
	spill.name = "PastPanel"
	spill.text = "x"
	spill.position = Vector2(290, 10)
	win.add_child(spill)
	var fine := Label.new()
	fine.name = "Fits"
	fine.text = "Short"
	vb.add_child(fine)
	await _frames(3)
	spill.position = Vector2(295, 10)
	spill.size = Vector2(40, 20)
	await _frames(1)
	var found := Fit.scan(win, Rect2(Vector2.ZERO, Vector2(_vp.size)))
	var kinds := {}
	for f: Dictionary in found:
		kinds[String(f["path"])] = String(f["kind"])
	_ok(kinds.get("VBoxContainer/FixedWidth", "") == "cut" and kinds.get("VBoxContainer/Ellipsised", "") == "cut"
		and kinds.get("VBoxContainer/MidWord", "") == "mid_word" and String(kinds.get("PastPanel", "")).begins_with("clipped")
		and not kinds.has("VBoxContainer/Fits"),
		"TF3 planted fault: a fixed-width clipped label, an ellipsised button, a word broken in two and a label past its clipping panel are each caught (%s)" % str(kinds))
	win.queue_free()
	await _frames(1)
	await _planted_boxes()


## What a row of the Controls page is for: whole in the footer, or below its row where the footer has no room, and the page
## keeps room for rows either way.
func _told_somewhere(sw: Control) -> void:
	var page := sw.find_child("ControlsPage", true, false) as Control
	var was := _vp.gui_get_focus_owner()
	(page.call(&"key_button", "lock_on") as Button).grab_focus()
	await _frames(4)
	var says := String(page.call(&"sentence_of", "lock_on"))
	var foot := sw.find_child("SettingsStatus", true, false) as Label
	var below := page.find_child("TellBelow", true, false) as Label
	var row := page.find_child("ControlsRow_lock_on", true, false)
	var in_foot := foot.text == says and foot.get_visible_line_count() == foot.get_line_count()
	var under := below != null and below.is_visible_in_tree() and below.text == says and below.get_index() == row.get_index() + 1
	var room := (sw.find_child("SettingsPage_controls", true, false) as Control).size.y
	_ok(says != "" and in_foot != under and room > 90.0, "TF the row's sentence stands in the footer or below its row, and the page keeps its room (footer %s, below %s, page %.0f)" % [in_foot, under, room])
	if under:
		var sc := sw.find_child("SettingsPage_controls", true, false) as Control
		var key := page.call(&"key_button", "lock_on") as Control
		var fits := below.get_global_rect().end.y - key.get_global_rect().position.y <= sc.size.y      # the words whole; where the page is lower than the row and its words, their beginning, and he scrolls on
		var least := below.get_global_rect().size.y if fits else below.get_line_height() * 0.6
		var seen := func() -> bool:
			var view := sc.get_global_rect().grow(1.0)
			return view.encloses(key.get_global_rect()) and view.intersection(below.get_global_rect()).size.y >= least
		_ok(seen.call(), "TF and it is in view with the button in focus, %s (page %s, words %s)" % ["whole" if fits else "its beginning", sc.get_global_rect(), below.get_global_rect()])
		sc.set(&"scroll_vertical", 0)
		await _frames(2)
		_ok(not seen.call(), "TF planted: scrolled away it is not in view")
	if was != null:
		was.grab_focus()
		await _frames(2)


## The kinds added with the in-world pages: words whose scroll box is itself past the window, a scroll box squeezed to
## less than a line, a speech (RichTextLabel) with a word wider than its box, a field whose hint is cut; and the row
## that wraps: every word whole where an HBoxContainer cuts them.
func _planted_boxes() -> void:
	var win := Panel.new()
	win.name = "Win"
	win.size = Vector2(300, 200)
	win.clip_contents = true
	_vp.add_child(win)
	var boxes := {"Far": Rect2(250, 0, 200, 80), "Flat": Rect2(0, 100, 200, 4), "Good": Rect2(0, 110, 200, 60)}
	for nm: String in boxes:
		var sc := ScrollContainer.new()
		sc.name = nm
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		win.add_child(sc)
		sc.position = (boxes[nm] as Rect2).position
		sc.size = (boxes[nm] as Rect2).size
		var l := Label.new()
		l.name = "Words"
		l.text = "Words to read"
		sc.add_child(l)
	var speech := RichTextLabel.new()
	speech.name = "Speech"
	speech.text = "Unquestionably so"
	speech.position = Vector2(0, 175)
	speech.size = Vector2(40, 20)
	win.add_child(speech)
	var field := LineEdit.new()
	field.name = "Field"
	field.placeholder_text = "Give it a name, if you wish"
	field.position = Vector2(210, 100)
	field.size = Vector2(60, 30)
	win.add_child(field)
	await _frames(3)
	(win.get_node("Flat") as Control).size.y = 4.0
	var kinds := {}
	for f: Dictionary in Fit.scan(win, Rect2(Vector2.ZERO, Vector2(_vp.size))):
		kinds[String(f["path"])] = String(f["kind"])
	_ok(String(kinds.get("Far/Words", "")).begins_with("box_clipped") and kinds.get("Flat/Words", "") == "squeezed" and not kinds.has("Good/Words")
		and kinds.get("Speech", "") == "mid_word" and kinds.get("Field", "") == "cut",
		"TF4 planted faults: a scroll box past its window, one squeezed flat, a speech and a field's hint too long for their boxes are each caught; a good box is not (%s)" % str(kinds))
	win.queue_free()
	var cuts := {}
	for made: Array in [["HBoxContainer", HBoxContainer.new()], ["WordRow", WordRowT.new()]]:
		var row := made[1] as Container
		row.position = Vector2.ZERO
		row.size = Vector2(300, 40)
		_vp.add_child(row)
		for t: String in ["Rumours and notices", "Settled", "Chronicle of the realm"]:
			var b := Button.new()
			b.text = t
			b.clip_text = true
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(b)
		await _frames(3)
		row.size.x = 300.0
		await _frames(3)
		cuts[made[0]] = Fit.scan(row, Rect2(Vector2.ZERO, Vector2(300, 720))).size()
		row.queue_free()
	_ok(int(cuts["HBoxContainer"]) > 0 and int(cuts["WordRow"]) == 0, "TF5 the same three buttons in 300 px: a plain row cuts words, the wrapping row none (%s)" % str(cuts))
	await _wide_rows()
	await _beside_a_tale()


## A planted pair that never settles: a control that changes its own width each time its width changes, by a deferred
## call. Unbraked it fills the engine's message queue inside one frame and the game goes down; LayoutGuard holds it.
func _brake() -> void:
	var guard := preload("res://ui/kit/layout_guard.gd")
	var c := Control.new()
	_vp.add_child(c)
	var calls := [0]
	var flip := func() -> void:
		calls[0] += 1
		c.custom_minimum_size.x = 100.0 if c.custom_minimum_size.x < 50.0 else 10.0
	c.minimum_size_changed.connect(func() -> void:
		if guard.may(c, &"flip"):
			flip.call_deferred())
	c.custom_minimum_size.x = 10.0
	var before := Engine.get_process_frames()
	await _frames(3)
	var frames := Engine.get_process_frames() - before + 1
	_ok(int(calls[0]) >= guard.MOST - 1 and int(calls[0]) <= guard.MOST * (frames + 1),
		"TF7 planted: a layout that answers itself for ever is held to %d calls a frame (%d calls in %d frames)" % [guard.MOST, int(calls[0]), frames])
	c.queue_free()


## A button beside a sentence of three lines keeps its own height, in the middle of it; planted: it is drawn as high as they are.
func _beside_a_tale() -> void:
	for planted: bool in [false, true]:
		WordRowT.planted_stretch = planted
		var row := WordRowT.new()
		_vp.add_child(row)
		var b := Button.new()
		b.text = "Near"
		row.add_child(b)
		var tale := Label.new()
		tale.text = "Last quarter moon, an overcast sky over all of it."
		tale.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tale.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tale)
		row.size = Vector2(b.get_combined_minimum_size().x + 4.0 + WordRowT.words_px(tale) / 2.4, 0)
		await _frames(5)
		var own := b.get_combined_minimum_size().y
		var mid := absf(b.get_rect().get_center().y - tale.get_rect().get_center().y) < 1.5
		_ok(tale.get_line_count() >= 3 and (b.size.y > own * 1.6 if planted else absf(b.size.y - own) < 1.0 and mid),
			"TF8 %s (%d lines; %.0f high, needs %.0f)" % ["planted: a button as high as three lines is seen" if planted else "a button beside three lines keeps its own height", tale.get_line_count(), b.size.y, own])
		row.queue_free()
	WordRowT.planted_stretch = false
	await _frames(2)


## At text 1.0 nothing moves: with room enough the wrapping row places its children where an HBoxContainer does.
func _wide_rows() -> void:
	var rects := []
	for made: Container in [HBoxContainer.new(), WordRowT.new()]:
		if made is HBoxContainer:
			made.add_theme_constant_override(&"separation", 6)
		else:
			made.set(&"separation", 6)
		_vp.add_child(made)
		for t: Array in [["Active (2)", 1.0, true], ["Rumours and notices", 1.5, true], ["HINTS", 1.0, false], ["Full", 1.0, true]]:
			var b := Button.new()
			b.text = String(t[0])
			if bool(t[2]):
				b.clip_text = true
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.size_flags_stretch_ratio = float(t[1])
			made.add_child(b)
		made.size = Vector2(1000, 0)
		await _frames(3)
		rects.append(made.get_children().map(func(c: Control) -> Rect2: return c.get_rect()))
		made.queue_free()
	var same := true
	for i in 4:
		var a: Rect2 = rects[0][i]
		var b: Rect2 = rects[1][i]
		same = same and a.position.distance_to(b.position) <= 1.5 and a.size.distance_to(b.size) <= 1.5
	# The hub's header: a wrapping subtitle beside a row of its own of buttons (this stood on two lines once, at text 1.0).
	var heads := []
	for wrapping: bool in [false, true]:
		var outer: Container = WordRowT.new() if wrapping else HBoxContainer.new()
		var inner: Container = WordRowT.new() if wrapping else HBoxContainer.new()
		if wrapping:
			inner.set(&"separation", 10)
		else:
			inner.add_theme_constant_override(&"separation", 10)
		_vp.add_child(outer)
		var sub := Label.new()
		sub.text = "Party 0 of 4, 0 deeds held, and a purse of 120 coin with the road before you"
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outer.add_child(sub)
		outer.add_child(inner)
		for t: String in ["Q / E  Pages", "Chronicle Book", "Worldline", "Realm Ledger", "World Codex"]:
			var b := Button.new()
			b.text = t
			inner.add_child(b)
		outer.size = Vector2(900, 0)
		await _frames(5)
		heads.append([sub.get_rect(), inner.get_rect()])
		outer.queue_free()
	for i in 2:
		var a: Rect2 = heads[0][i]
		var b: Rect2 = heads[1][i]
		same = same and a.position.distance_to(b.position) <= 1.5 and a.size.distance_to(b.size) <= 1.5
	rects.append(heads)
	await _brake()
	_ok(same, "TF6 with room to spare the wrapping row stands as the plain row did (%s)" % str(rects))
	await _frames(1)
