extends SceneTree
## The journal's "Heard and read" is read, not searched: days as headings, a sign for the source, a short line each, and what is old or far folded away.
##   HR1  the words: a teller's own short line goes before the text; else the first sentence, ended at a whole word, never in a name or on "of"
##   HR2  the days: today, yesterday, earlier this week, before he came (only in his first week), older and farther
##   HR3  the page: headings, a sign on every row, the older ones folded with their number; a press opens and closes them, by mouse
##   HR4  the sheet tells the whole text and where he has it from, and never says the line twice
##   HR6  a short line that came with a rumour is saved and read again
##   HR7  counted, not judged: the kinds of news without a short line of their own
##   HR8  told, not filed: sentences begin large, no figures in brackets, no list of names in the short line
##   HR5  planted: a line cut by letters alone is found by HR1's rule
##   godot --headless --path game --script res://tests/ui/test_heard_and_read.gd

const Host := preload("res://tests/ui/text_fit_host.gd")
const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")
const W := preload("res://ui/kit/heard_words.gd")
const TOLL := "The toll at the Belorgard bridge is 3 coppers, by the Ford Due of the Empire of Norunric. Bridge-warden Godley can tell you why."
const KATLA := "Katla of Caeludor, Usurper, gathers the claimant's party near Belorgard."
const LONG := "The reeve of Evunric wants hands for the harvest before the rains come down from the crag, and he pays in grain, bread and beer, for the coin is spent."
const LONG_NAME := "They say that on the night of the storm Ysolde Marrowind Ashcombe of Halorford was seen."


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


## The line is the beginning of the text, whole up to a mark of its own, and never ends in dots.
static func whole(line: String, text: String) -> bool:
	return not line.contains("...") and (text.begins_with(line) or (line.ends_with(".") and text.begins_with(line.left(-1)) and text.substr(line.length() - 1, 1) in [",", ";", ":"]))


func _go() -> void:
	Host.for_mouse = true
	var h := Host.new(self)
	h.ok(W.short_of({"short": "The bridge costs three coppers.", "text": TOLL}) == "The bridge costs three coppers.", "HR1 his own short line goes first")
	for t: String in [TOLL, KATLA, LONG_NAME, LONG, "Short."]:
		var s := W.short_of({"text": t})
		h.ok(s.length() <= W.MOST * 2 and whole(s, t), "HR1 \"%s\"" % s)
	var clerk := "the Empire of Osuric is at war (1): the watch doubles its shifts. nobody sleeps."
	h.ok(W.told(clerk) == "The Empire of Osuric is at war: the watch doubles its shifts. Nobody sleeps." and W.told("He sold it (the cart) to St. Ann's.") == "He sold it (the cart) to St. Ann's.", "HR8 sentences begin large and a clerk's figures in brackets are left out: %s" % W.told(clerk))
	var levy := "38 of Belorgard's men and women are away with the levy of the Empire of Osuric (309 under arms of 14,563 souls, 2.1%): Caravaner Tessa Merrow, Broker Dain Holloway and 36 others."
	h.ok(W.short_of({"text": levy}) == "38 of Belorgard's men and women are away with the levy of the Empire of Osuric.", "HR8 a list of names is left at its colon: %s" % W.short_of({"text": levy}))
	W.planted_raw = true
	h.ok(W.told(clerk) == clerk, "HR8 planted: a clerk's line goes through as it is")
	W.planted_raw = false
	h.ok(not whole(LONG_NAME.left(46) + " ...", LONG_NAME) and not whole("The toll at the.", TOLL), "HR5 planted: a line cut off, with dots or without, is found")
	h.ok(W.group_of(100, 100) == &"today" and W.group_of(99, 100) == &"yesterday" and W.group_of(95, 100) == &"week" and W.group_of(93, 100) == &"older", "HR2 by the day")
	h.ok(W.group_of(80, 100, 98) == &"before" and W.group_of(80, 106, 98) == &"older" and W.group_of(99, 100, 98, false) == &"older" and W.group_of(5, -1) == &"today", "HR2 before he came, and far away")
	var v: LivingValley = await h.open_valley("heard")
	ValleyTalk.of(v).close()
	v.hud_orchestrator.close_interaction_card()
	v.hud_orchestrator.close_screens()
	var log: PlayerQuestLog = v.session.quest_log
	var now := int(v.session.chronicle.call(&"get_tick"))
	var here := v.session.active_settlement_id
	for r: Array in [["a", now, TOLL], ["b", now, KATLA], ["c", now - 1440, "Nobody knows who shut the sluice."], ["d", now - 1440 * 40, "The old reeve died in his own bed."], ["e", now - 1440 * 41, "A wagon never came down."]]:
		log.record_rumor(0, {"rumor_id": "hr_" + r[0], "settlement_id": here, "tick": r[1], "text": r[2]})
	log.record_rumor(0, {"rumor_id": "hr_s", "settlement_id": here, "tick": now, "text": "Whoever crosses the bridge at Belorgard leaves three coppers there.", "short": "Three coppers to cross."})
	var kept := PlayerQuestLog.new()
	var back := kept.from_save_dict_checked(JSON.parse_string(JSON.stringify(log.to_save_dict())))
	h.ok(bool(back.get("ok", false)) and kept.get_rumors(0).any(func(r: Dictionary) -> bool: return String(r.get("short", "")) == "Three coppers to cross.") and kept.get_rumors(0).any(func(r: Dictionary) -> bool: return not r.has("short")), "HR6 his short line is kept with the save, and none is made up")
	for row: Array in [[1.0, Vector2i(1600, 900)], [1.75, Vector2i(AccessibilityLive.smallest_canvas(1.75))]]:
		var tag := "%.2f" % row[0]
		await h.set_row(row[0], row[1])
		var hub: PlayerScreensHost = v.hud_orchestrator.screens_host
		hub.open_screen(&"journal")
		await h.settle(8)
		var js := hub.journal_screen
		js.came_on = func() -> int: return now / 1440 - 30
		js.select_tab(&"rumours")
		js._on_leaf = false
		js._older_open = false
		js._render_current_view()
		await h.settle(8)
		var rows := js._left_list.find_children("Row_*", "Button", false, false)
		var heads := js._left_list.find_children("Day_*", "Label", false, false)
		var fold := js.find_child("OlderButton", true, false) as Button
		h.ok(heads.size() >= 2 and fold != null and rows.all(func(b: Button) -> bool: return b.get_node_or_null(^"HeardMark") != null), "HR3 %s: %d days, %d rows, each with its sign" % [tag, heads.size(), rows.size()])
		h.ok(rows.all(func(b: Button) -> bool: return not b.text.contains("...")) and not rows.any(func(b: Button) -> bool: return b.text.contains("RUMOUR") or b.text.contains("Year")), "HR3 %s: no line ends in dots, none has a date or a rank" % tag)
		if row[0] == 1.0:
			var bare := {}
			for e: Dictionary in js._cached_rumours:
				if String(e.get("short", "")) == "" and not String(e["_row_id"]).contains("hr_"):
					var kind := String(e.get("entry_key", ""))
					bare[kind if kind != "" else "rumour " + String(e["_row_id"]).get_slice(":", 1).rstrip("0123456789_")] = true
			print("  HR7 kinds of news in this journal that bring no short line of their own: %d %s (the page waits for 0 before it goes into a build)" % [bare.size(), bare.keys()])
			h.ok(rows.all(func(b: Button) -> bool: return b.size.y < 76.0), "HR3 %s: two lines at the most" % tag)
			h.ok(await Mouse.click(h.vp, fold) == "", "HR3 %s: the pointer gets hold of the fold" % tag)
			await h.settle(6)
			var more := js._left_list.find_children("Row_*", "Button", false, false).size()
			h.ok(more >= rows.size() + 2, "HR3 %s: %d more unfolded" % [tag, more - rows.size()])
			(js.find_child("OlderButton", true, false) as Button).pressed.emit()
			await h.settle(4)
			h.ok(js._left_list.find_children("Row_*", "Button", false, false).size() == rows.size(), "HR3 %s: and folded again" % tag)
		js.select_entry_by_id("rumor:hr_a:%d" % now)
		await h.settle(6)
		var from := js.find_child("From", true, false)
		var body := js.find_child("Whole", true, false) as Label
		var title := js.find_child("NewsTitle", true, false) as Label
		h.ok(from != null and (from.get_child(1) as Label).text.contains("today") and not title.visible and body.text == TOLL, "HR4 %s: %s / %s / %s" % [tag, (from.get_child(1) as Label).text, title.text, body.text])
		js.select_entry_by_id("rumor:hr_s:%d" % now)
		await h.settle(6)
		title = js.find_child("NewsTitle", true, false) as Label
		h.ok(title.visible and title.text == "Three coppers to cross." and (js.find_child("Whole", true, false) as Label).text.begins_with("Whoever"), "HR4 %s: the teller's own line heads the page" % tag)
		hub.close()
		await h.settle(4)
	quit(await h.finish("HEARD_AND_READ_SUMMARY"))
