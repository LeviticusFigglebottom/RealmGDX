extends SceneTree
## The head of the book is one row, and everything that was ever behind a tab, a link or a key is still found.
##   BH1  in the valley, by the mouse alone: each of the ten pages and the four other books in at most two presses, from the journal;
##        at letters 1.0 on 1600x900 and at 1.75 in the smallest window, where the page's name opens the list of all pages
##   BH2  each of them by its old key too
##   BH3  one row: the keys that turn the page, the seven words and Close stand on one line, none cut; planted: a word without room for
##        it is found
##   BH4  the two turning keys go through all the pages and round, by mouse; past the companions while he has nobody and no house
##   BH5  the journal has two words; "Heard and read" counts only what he has not looked at, nothing once he has, and a saved journey
##        remembers it; an older journey opens
##   BH6  in the smallest window the task stands alone on its leaf, "All tasks" leads to the list and a row back to the leaf
##   BH7  the same words on the board, as a notice and in the street are listed once; planted: another day, other words stay
##   godot --headless --path game --script res://tests/ui/test_book_head.gd

const Host := preload("res://tests/ui/text_fit_host.gd")
const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")
const HostT := preload("res://ui/screens/player_screens_host.gd")
const KEYS := {&"journal": &"open_journal", &"inventory": &"open_inventory", &"map": &"open_map", &"market": &"open_market", &"crafting": &"open_crafting",
	&"chronicle": &"open_chronicle", &"character": &"open_character", &"companions": &"open_companions", &"council": &"open_council", &"crime": &"open_crime"}
const BOOKS := {"HubBookButton": &"menu_secondary", "HubWorldlineButton": &"menu_tertiary", "HubLedgerButton": &"", "HubCodexButton": &""}

var h: Host
var v: LivingValley
var hub: PlayerScreensHost
var asked := ""


func _initialize() -> void:
	_go.call_deferred()


func _press(c: Control) -> String:
	if c == null or not c.is_visible_in_tree():
		return "not there"
	var why: String = await Mouse.click(h.vp, c)
	await h.settle(4)
	return why


func _named(n: String) -> Control:
	return hub.find_child(n, true, false) as Control


func _key(action: StringName) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			for down: bool in [true, false]:
				var k := ev.duplicate() as InputEventKey
				k.pressed = down
				h.vp.push_input(k)
			break
	await h.settle(4)


## Another book answers outside the hub: who asked is written down and it is put away.
func _clear() -> void:
	for s: String in v.overhaul_probe_screens():
		v.overhaul_probe_close(s)
	v.hud_orchestrator.close_codex()
	v.hud_orchestrator.close_screens()
	asked = ""
	await h.settle(3)


func _go() -> void:
	Host.for_mouse = true
	h = Host.new(self)
	v = await h.open_valley("book_head")
	ValleyTalk.of(v).close()
	v.hud_orchestrator.close_interaction_card()
	hub = v.hud_orchestrator.screens_host
	hub.chronicle_book_requested.connect(func(_s: int) -> void: asked = "HubBookButton")
	hub.worldline_requested.connect(func(_s: int) -> void: asked = "HubWorldlineButton")
	hub.ledger_requested.connect(func(_s: int) -> void: asked = "HubLedgerButton")
	hub.codex_requested.connect(func(_s: int) -> void: asked = "HubCodexButton")
	for row: Array in [[1.0, Vector2i(1600, 900)], [1.75, Vector2i(AccessibilityLive.smallest_canvas(1.75))]]:
		await h.set_row(row[0], row[1])
		await _clear()
		var tag := "%.2f %dx%d" % [row[0], row[1].x, row[1].y]
		var small := float(row[0]) > 1.5
		var lost := []
		for sid: StringName in KEYS:
			hub.open_screen(&"journal")
			await h.settle(4)
			var why := ""
			if small:
				why = await _press(_named("PageName"))
				if why == "":
					why = await _press(_named("HubChronicleButton" if sid == &"chronicle" else "Contents_%s" % sid))
			elif sid == &"companions" and not bool(hub.call(&"_leaf_there", "companions")):      # nobody rides with him: no word stands there, only the key goes
				why = await _press(_named("HostTab_character"))
				if why == "" and _named("Leaf_companions").is_visible_in_tree():
					why = "a word for nobody"
				hub.open_screen(sid)
			else:
				why = await _press(_named("HostTab_" + HostT.section_of(sid)))
				if why == "" and hub.active_screen_id() != sid:
					why = await _press(_named("HubChronicleButton") if sid == &"chronicle" else hub.get_tab_button(sid))
			if why != "" or hub.active_screen_id() != sid:
				lost.append([sid, why, hub.active_screen_id()])
		for b: String in BOOKS:
			await _clear()
			hub.open_screen(&"journal")
			await h.settle(4)
			var why := await _press(_named("PageName" if small else "HostTab_books"))
			if why == "":
				why = await _press(_named(b))
			if why != "" or asked != b:
				lost.append([b, why, asked])
		await _clear()
		h.ok(lost.is_empty(), "BH1 %s: fourteen pages and books, each in two presses of the mouse%s" % [tag, " LOST " + str(lost) if not lost.is_empty() else ""])
		hub.open_screen(&"journal")
		await h.settle(6)
		var win: Control = hub.get(&"_win")
		var short: bool = win.call(&"head_is_short")
		var names: Array = ["TabPrevKey", "PageName", "TabNextKey", "Close"] if short else ["TabPrevKey", "HostTab_journal", "HostTab_inventory", "HostTab_map", "HostTab_crafting", "HostTab_character", "HostTab_realm", "HostTab_books", "TabNextKey", "Close"]
		h.ok(short == small and _one_line(names).is_empty(), "BH3 %s: one row, %s%s" % [tag, "the page's name" if short else "seven words", " " + str(_one_line(names))])
		var c := _named(names[1]) as Button
		var said := c.text
		c.text = said + " and a great many words more than there can ever be room for in this row of the head"
		var wide := c.get_theme_font(&"font").get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size(&"font_size")).x
		h.ok(wide > c.size.x and not _one_line(names).is_empty(), "BH3 %s planted: a word without room is found" % tag)
		c.text = said
		await h.settle(3)
		var seen := [hub.active_screen_id()]
		for _i in 10:
			await _press(_named("TabNextKey"))
			if hub.active_screen_id() in seen:
				break
			seen.append(hub.active_screen_id())
		h.ok(seen.size() == 9 and not &"companions" in seen and hub.active_screen_id() == &"journal" and &"books" in seen, "BH4 %s: E goes through all pages and round: %s" % [tag, seen])
		await _press(_named("TabPrevKey"))
		h.ok(hub.active_screen_id() == &"books", "BH4 %s: Q goes back" % tag)
	var deaf := []
	for sid: StringName in KEYS:
		await _clear()
		await _key(KEYS[sid])
		if hub.active_screen_id() != sid:
			deaf.append([sid, hub.active_screen_id()])
	for b: String in BOOKS:
		if BOOKS[b] == &"":
			continue
		await _clear()
		hub.open_screen(&"journal")
		await h.settle(3)
		await _key(BOOKS[b])
		if asked != b:
			deaf.append([b, asked])
	h.ok(deaf.is_empty(), "BH2 every old key opens its page%s" % (" " + str(deaf) if not deaf.is_empty() else ""))
	await _clear()
	await _journal()
	quit(await h.finish("BOOK_HEAD_SUMMARY"))


func _one_line(names: Array) -> Array:
	var wrong := []
	var mid := INF
	for n: String in names:
		var b := _named(n) as Button
		if b == null or not b.is_visible_in_tree():
			wrong.append([n, "not there"])
			continue
		var r := b.get_global_rect()
		if mid == INF:
			mid = r.get_center().y
		var wide := b.get_theme_font(&"font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size(&"font_size")).x
		if absf(r.get_center().y - mid) > 6.0 or wide > r.size.x or b.text == "" or not Rect2(Vector2.ZERO, Vector2(h.CANVAS)).encloses(r):
			wrong.append([n, r, wide])
	return wrong


func _journal() -> void:
	var log: PlayerQuestLog = v.session.quest_log
	log.accept_quest(0, {"quest_id": "bh_mill", "quest_kind": "posted", "situation_kind": "posted", "settlement_id": 0, "clock": {"clock_kind": "none", "stage": "simmer"},
		"surfaces": {"title": "The Dry Mill", "objective": "Speak to the lord's steward.", "journal_full": "Osric has no water."}}, 0)
	var js := hub.journal_screen
	hub.open_screen(&"journal")
	await h.settle(6)
	js.select_tab(&"rumours")
	js.select_tab(&"active")
	var tick := maxi(log.heard_until(0), 0) + 10
	log.record_rumor(0, {"rumor_id": "bh_talk", "settlement_id": 1, "tick": tick, "text": "They say the sluice is shut."})
	js.refresh()
	await h.settle(3)
	var words := js.find_child("JournalTabRow", true, false).get_children().filter(func(b: Control) -> bool: return b.visible).map(func(b: Button) -> String: return b.text)
	h.ok(words.size() == 2 and String(words[1]).ends_with("(1)"), "BH5 two words, and one new thing heard: %s" % str(words))
	js.select_tab(&"rumours")
	js.select_tab(&"active")
	await h.settle(3)
	words = js.find_child("JournalTabRow", true, false).get_children().map(func(b: Button) -> String: return b.text)
	h.ok(not String(words[1]).contains("("), "BH5 looked at, the number is gone: %s" % str(words))
	var kept: Dictionary = JSON.parse_string(JSON.stringify(log.to_slot_save_dict(0)))
	log.from_slot_save_dict(0, kept)
	h.ok(log.heard_until(0) == tick and js.unseen() == 0, "BH5 and a saved journey remembers it")
	kept.erase("heard_until")
	h.ok(bool(log.from_slot_save_dict(0, kept)["ok"]) and log.heard_until(0) == -1, "BH5 an older journey opens")
	js.select_entry_by_id("bh_mill")
	await h.settle(6)
	var back := js.find_child("BackToList", true, false) as Button
	var left := js.find_child("LeftPage", true, false) as Control
	h.ok(js.one_leaf and back != null and not left.is_visible_in_tree(), "BH6 the task alone on its leaf")
	await _press(back)
	var row := js.find_child("Row_bh_mill", true, false) as Button
	h.ok(left.is_visible_in_tree() and row != null, "BH6 \"All tasks\" leads to the list")
	await _press(row)
	h.ok(not left.is_visible_in_tree() and js.find_child("BackToList", true, false) != null, "BH6 and a row back to the leaf")
	var toll := "The toll at the bridge is 3 coppers."
	var three: Array[Dictionary] = [{"tick": 1500, "text": toll}, {"tick": 1500, "text": toll + " "}, {"tick": 1490, "text": toll}]
	var other: Array[Dictionary] = [{"tick": 1500, "text": toll}, {"tick": 20, "text": toll}, {"tick": 1500, "text": "The sluice is shut."}]
	h.ok(JournalScreen._once(three).size() == 1 and JournalScreen._once(other).size() == 3, "BH7 one thing told three ways is listed once")
