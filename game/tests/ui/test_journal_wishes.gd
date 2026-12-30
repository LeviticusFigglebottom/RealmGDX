extends SceneTree
## Interface: "Worth having" in the journal's Rumours page, and why a story began (WishesBook over cloud PR's StoryWishes).
##   JW1  without the lane, or with nothing told, the page is what it was: no head, no row
##   JW2  what he was told stands above the rumours under its own head, with its price; what he has by now stands last and says so
##   JW3  its page: who told him, where, the price, how much he is short of it; what he lacks for what is not sold; no price where there is none
##   JW4  "Show on map" hands over the place; laid aside it is gone at once
##   JW5  a story's quest says first why it began, and once it is over who has a word for him and where; another quest says neither
##   JW6  planted: a page that is not told of the wishes shows none
## godot --headless --path game --script res://tests/ui/test_journal_wishes.gd

const JournalT := preload("res://ui/screens/journal_screen.gd")

var fails := 0
var told: Array[Dictionary] = []


func ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	fails += 0 if good else 1
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(700)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _words(n: Node) -> String:
	var out := PackedStringArray()
	for l: Node in n.find_children("*", "", true, false):
		if (l is Label or l is Button) and (l as Control).is_visible_in_tree():
			out.append(String(l.get(&"text")))
	return " | ".join(out)


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var log_ := PlayerQuestLog.new()
	log_.ensure_slot(0)
	log_.accept_quest(0, {"quest_id": "story:a_line", "state": "active", "state_token": "open", "quest_kind": "story", "settlement_id": 1, "giver_name": "Wendel", "player_linked": true,
		"surfaces": {"title": "The Long Fence", "objective": "Meet Wendel.", "journal_full": "He asked."}, "clock": {"clock_kind": "none", "days_remaining": 0}}, 1440)
	log_.accept_quest(0, {"quest_id": "q_other", "state": "active", "state_token": "open", "quest_kind": "errand", "settlement_id": 1, "giver_name": "Harl", "player_linked": true,
		"surfaces": {"title": "A Sack of Meal", "objective": "Carry it.", "journal_full": "Heavy."}, "clock": {"clock_kind": "none", "days_remaining": 0}}, 1440)
	var js: JournalScreen = JournalT.new()
	js.size = Vector2(1400, 800)
	root.add_child(js)
	await process_frame
	js.bind(0, log_, null, null, 1)
	js.select_tab(&"rumours")
	await process_frame
	var head := UiPanelModel.shared_strings().tr_key("screen.journal.sec_wishes")
	ok("JW1", not _words(js).contains(head) and WishesBook.new("res://no/such_lane.gd").rows(self, 0).is_empty(), "nobody has told him anything: no head and no row")

	told.assign([
		WishesBook.whole({"id": "horse", "title": "A horse", "price": 340, "who": "Edyth", "told_tick": 5000, "where": "at the stable", "sid": "valley", "pos": Vector3(12, 0, 40), "had": false}),
		WishesBook.whole({"id": "seat", "title": "A seat on the council", "price": 0, "who": "Odile", "told_tick": 5100, "where": "at the hall", "sid": "valley", "lacks": "They want to know you better first."}),
		WishesBook.whole({"id": "plot", "title": "A plot of your own", "price": 200, "who": "Harl", "told_tick": 4000, "where": "at the table", "sid": "valley", "had": true})])
	for t: Dictionary in told:
		t["funds"] = 300
	js.wishes_of = func(_s: int) -> Array[Dictionary]: return told
	js.wish_aside = func(_s: int, id: String) -> bool:
		told.assign(told.filter(func(t: Dictionary) -> bool: return t["id"] != id))
		return true
	log_.record_rumor(0, {"rumor_id": "r1", "text": "The mill turns at night.", "tick": 6000, "settlement_id": 1})
	js.refresh()
	await process_frame
	var rows := js.find_children("Row_*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)
	ok("JW2", _words(js).contains(head) and rows.size() >= 3 and String(rows[0]).contains("A horse") and String(rows[0]).contains(VoiceWords.money(340)) and not String(rows[1]).contains("·") and String(rows[2]).contains("yours"), "they stand first, with their price; what is his says so", rows)
	js.select_entry_by_id("wish:horse")
	await process_frame
	var said := _words(js)
	ok("JW3", said.contains("Edyth") and said.contains("at the stable") and said.contains(VoiceWords.money(340)) and said.contains(VoiceWords.money(40)), "who, where, how much, and how much he is short", said)
	var asked: Array = []
	js.show_land_requested.connect(func(_s: int, at: Vector3, label: String) -> void: asked.append([at, label]))
	(js.find_child("WishOnMap", true, false) as Button).pressed.emit()
	js.select_entry_by_id("wish:seat")
	await process_frame
	said = _words(js)
	ok("JW3", said.contains("They want to know you better first.") and not said.contains("It costs") and js.find_child("WishOnMap", true, false) == null, "what is not sold has no price, and says what he lacks", said)
	js.select_entry_by_id("wish:horse")
	await process_frame
	(js.find_child("WishAside", true, false) as Button).pressed.emit()
	await process_frame
	ok("JW4", asked == [[Vector3(12, 0, 40), "A horse"]] and not _words(js).contains("A horse"), "the map is asked for its place; laid aside it is gone", [asked, told.size()])

	js.story_of = func(_s: int, qid: String) -> Dictionary: return {"cause_text": "The river took the bridge.", "word_from": {"name": "Wendel", "where": "the hall", "pos": Vector3(3, 0, 4)}} if qid.begins_with("story:") else {}
	js.select_tab(&"active")
	js.select_entry_by_id("story:a_line")
	await process_frame
	var cause := js.find_child("CauseLine", true, false) as Label
	var word := js.find_child("WordFrom", true, false) as Label
	var here := cause != null and cause.text == "The river took the bridge." and word != null and word.text.contains("Wendel") and word.text.contains("the hall")
	js.select_entry_by_id("q_other")
	await process_frame
	ok("JW5", here and js.find_child("CauseLine", true, false) == null and js.find_child("WordFrom", true, false) == null, "a story says why it began and who has a word; another quest does not", _words(js))
	js.wishes_of = Callable()
	js.select_tab(&"rumours")
	js.refresh()
	await process_frame
	ok("JW6", not _words(js).contains(head), "planted: not told of them, the page shows none")
	print("JOURNAL WISHES: %d failed" % fails)
	js.free()
	quit(1 if fails > 0 else 0)
