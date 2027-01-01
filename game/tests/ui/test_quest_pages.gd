extends SceneTree
## Every task says the same things the same way: on the card when it is new or has grown, in the journal always.
##   QP1  the journal opens on the task he follows; the others stand by size, the realm first; each with the time it has left
##   QP2  the open task says how big, what now, for whom and why, by when, what if not, what it may bring, what has happened
##   QP3  nothing is said of what nobody wrote: no day, no gain, no empty line
##   QP4  "Done: 1  Lost: 2" opens how each of them ended, one line each
##   QP5  the days in words: today, tomorrow at an hour, nine days, over
##   QP6  a new task's card has its size and its day; one that has grown says so; other news has the small form without a foot
##   QP7  on the largest letters in the smallest window no word of either page is cut and no time stands on a title
##   PLANT (QUEST_PLANT=flat: every task is an errand) QP1 and QP6 must go red
##   godot --headless --path game --script res://tests/ui/test_quest_pages.gd

const Journal := preload("res://ui/screens/journal_screen.gd")
const Card := preload("res://ui/hud/task_card.gd")
const TaskWords := preload("res://ui/kit/task_words.gd")

var bad := 0
var n := 0
var told: Array = []


class Day:
	extends RefCounted
	func get_tick() -> int:
		return 100 * 1440 + 600


func _initialize() -> void:
	_go.call_deferred()


func ok(cond: bool, what: String, seen: Variant = "") -> void:
	n += 1
	bad += 0 if cond else 1
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", what, "" if str(seen) == "" else " -- " + str(seen)])


func quest(id: String, title: String, aim: String, first: String) -> Dictionary:
	return {"quest_id": id, "quest_kind": "posted", "situation_kind": "posted", "settlement_id": 0, "surfaces": {"title": title, "objective": aim, "journal_full": first}, "clock": {"clock_kind": "none", "stage": "simmer"}}


func words(at: Node, node_name: String) -> String:
	var l := at.find_child(node_name, true, false) as Label
	return l.text if l != null else ""


func whole(at: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for l: Label in at.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.get_visible_line_count() < l.get_line_count():
			out.append(l.text)
	return out


func _go() -> void:
	print("=== test_quest_pages ===")
	var flat := OS.get_environment("QUEST_PLANT") == "flat"
	var log := PlayerQuestLog.new()
	log.ensure_slot(0)
	log.told.connect(func(_s: int, kind: StringName, _e: Dictionary, p: String) -> void: told.append([kind, p]))
	log.accept_quest(0, quest("mill", "The Dry Mill", "Speak to the lord's steward.", "Osric showed me the dry wheel."), 1)
	log.set_task(0, "mill", {"who": "Osric the miller", "why": "Without water there is no flour.", "scale": 0 if flat else 1, "due": 102, "due_what": "the market", "if_late": "The mill shuts, and bread will be dear this winter.", "gain": "Osric offers eighteen coppers and flour for the winter."})
	log.accept_quest(0, quest("wagon", "Wilkin's Wagon", "Ask Ser Aldric about the crag.", "Marta's nephew Wilkin is two days late."), 2)
	log.set_task(0, "wagon", {"scale": 0})
	log.accept_quest(0, quest("seat", "A Seat at Court", "Find the priest who wrote the register.", "Lady Ysolde wants the heir proved false."), 3)
	log.set_task(0, "seat", {"scale": 0 if flat else 2, "due": 109, "due_what": "the crowning"})
	for over: Array in [["ring", "A Ring for Edda", "done"], ["wolves", "Wolves at Loriwick", "late"], ["letters", "Letters for the Flagon", "moot"]]:
		log.accept_quest(0, quest(over[0], over[1], "", "I said I would."), 4)
	log.complete_quest(0, "ring", 1440 * 90, "Edda wears it, and her mother speaks to me again.")
	log.fail_quest(0, "wolves", 1440 * 95, "The wolves took nine sheep before anybody came.")
	log.mark_moot(0, "letters", 1440 * 96, "", "The carrier took them himself.")
	log.pin_quest(0, "mill")

	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 900)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var js: Control = Journal.new()
	js.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp.add_child(js)
	js.bind(0, log, null, Day.new())
	await process_frame
	await process_frame
	var list := js.find_child("LeftEntries", true, false)
	var names := list.get_children().map(func(c: Node) -> String: return String(c.name))
	ok(names.slice(0, 6) == ["Group_2", "Row_seat", "Group_1", "Row_mill", "Group_0", "Row_wagon"] and words(js, "SelectedTitle") == "The Dry Mill", "QP1 by size, open on the one he follows", [names, words(js, "SelectedTitle")])
	ok(words(list.get_node_or_null(^"Row_mill") if list.has_node(^"Row_mill") else js, "Due") == "two days", "QP1 with the time it has left", words(list, "Due"))
	var right := js.find_child("RightDetail", true, false)
	var said := []
	for l: Label in right.find_children("*", "Label", true, false):
		said.append(l.text)
	print("      the page says: ", " | ".join(said))
	ok(words(right, "Aim") == "Speak to the lord's steward." and words(right, "ForWhom").begins_with("For Osric the miller. Without") and words(right, "Due") == "The market is in two days."
		and words(right, "IfLate") != "" and words(right, "Gain").begins_with("Osric offers") and words(right, "Past") == "Osric showed me the dry wheel.", "QP2 the open task says everything that is known")
	js.select_entry_by_id("wagon")
	await process_frame
	ok(words(right, "Due") == "" and words(right, "Gain") == "" and words(right, "IfLate") == "" and right.find_children("*", "Label", true, false).all(func(l: Label) -> bool: return l.text.strip_edges() != ""), "QP3 nothing is said of what nobody wrote")

	var over := js.find_child("OverButton", true, false) as Button
	ok(over != null and over.text.contains("1") and over.text.contains("2" if log.get_entries(0, "moot").size() > 0 else "1"), "QP4 how many are over", over.text if over != null else "none")
	if over != null:
		over.pressed.emit()
		await process_frame
	var ends := js.find_child("LeftEntries", true, false).find_children("Row_*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	ok(ends.size() >= 2 and ends.any(func(t: String) -> bool: return t.contains("Edda wears it")) and ends.any(func(t: String) -> bool: return t.contains("nine sheep")), "QP4 and how each of them ended", ends)

	ok(js.find_child("RightDetail", true, false).find_children("*", "Label", true, false).all(func(l: Label) -> bool: return not l.text.contains("[")), "QP4 and its page says it once, without a clerk's bracket")
	var t := {"due": 100, "due_hour": 19, "due_what": "the hearing"}
	ok([TaskWords.due_line(t, 100), TaskWords.due_line(t, 99), TaskWords.due_line(t, 91), TaskWords.due_line(t, 101), TaskWords.due_line({"due": 105}, 100), TaskWords.due_line({"due": -1}, 100), TaskWords.due_line({"due": 101, "due_hour": 12}, 100)] ==
		["The hearing is today in the evening.", "The hearing is tomorrow in the evening.", "The hearing is in nine days.", "The hearing is over.", "Five days left.", "", "Time runs out tomorrow at midday."], "QP5 the days in words")

	var card: Control = Card.new()
	vp.add_child(card)
	told.clear()
	log.set_task(0, "wagon", {"scale": 0 if flat else 1, "why": "The road itself is shut."})
	ok(told.size() == 1 and told[0] == [&"grown", "The road itself is shut."], "QP6 a task that grows is told once", told)
	log.set_task(0, "wagon", {"scale": 0 if flat else 1})
	ok(told.size() <= 1, "QP6 and not again")
	card.tell("Wilkin's Wagon", "The road itself is shut.", "Speak to the reeve.", &"grown", {"scale": 1, "due": "Two days left."})
	await _up(card)
	ok(words(card, "Kind") == "The task has grown" and words(card, "Scale") == "A town's matter" and words(card, "Due") == "Two days left." and card.find_child("Foot", true, false) != null, "QP6 its card says how big and by when", [words(card, "Kind"), words(card, "Scale"), words(card, "Due")])
	card.forget()
	card.tell("The Dry Mill", "The Barrow King is dead.", "Tell Osric that his road is open.", &"moved")
	await _up(card)
	ok(words(card, "Paragraph") == "The Barrow King is dead." and words(card, "Aim") != "" and card.find_child("Foot", true, false) == null and card.find_child("Scale", true, false) == null, "QP6 other news has the small form")
	var r := (card.panel as Control).get_global_rect()
	ok(r.end.y < 0.30 * 900.0, "QP6 and lies close under the compass, not on what he looks at", r)
	card.taken = func() -> bool: return true
	card._process(0.05)
	ok(not card.visible, "QP6 it makes room for a place's name or a foe's bar")
	card.taken = Callable()
	card._process(0.05)
	ok(card.visible, "QP6 and comes back after it")
	card.forget()

	# QP7
	js.select_tab(&"active")
	vp.size = Vector2i(914, 514)
	js.text_scale = 1.75
	js.refresh()
	card.text_scale = 1.75
	card.tell("The Dry Mill", "Osric the miller has no water. The lord upstream has shut the sluice, and the bread is running out.", "Speak to the lord's steward.", &"begun", {"scale": 1, "due": "The market is in two days."})
	await _up(card)
	for _i in 4:
		await process_frame
	var clash := []
	for b: Button in js.find_children("Row_*", "Button", true, false):
		var d := b.get_node_or_null(^"Due") as Label
		if d != null and b.get_theme_stylebox("normal").content_margin_right < d.size.x:
			clash.append(b.text)
	ok(whole(card).is_empty() and Rect2(0, 0, 914, 514).encloses((card.panel as Control).get_global_rect()), "QP7 the card stands whole", [whole(card), (card.panel as Control).get_global_rect()])
	ok(whole(js).is_empty() and clash.is_empty(), "QP7 so does the journal, and no time stands on a title", [whole(js), clash])
	print("SUMMARY quest_pages: %d/%d PASS, %d FAIL" % [n - bad, n, bad])
	quit(1 if bad > 0 else 0)


func _up(card: Control) -> void:
	for _i in 120:
		if card.visible:
			break
		card._process(0.05)
	await process_frame
	await process_frame
