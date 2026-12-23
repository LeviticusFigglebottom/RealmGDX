extends SceneTree
## Order G025 as a player meets it (docs/cloud/mq/CHRONICLERS.md): New Journey by its buttons, then the keyboard only
## (story_play_lib.gd): F11, the arrows and Enter in the book, W and E to a market stall, a click on the card's row, F5/F9.
##   CP0  New Journey reaches the valley
##   CP1  F11: the book names its writer, their leaning and their side; no second book is there yet
##   CP2  "Ask why" (arrows, Enter) shows the town's plain record of the same matter with its causes; again: the writer's words
##   CP3  F5; at a kept stall the card sells the other side's book; the purse pays its price and the journal says so
##   CP4  F11, arrows and Enter: the other book lies open at the same matter, by another writer; at least four matters in
##        five are in other words (what touches neither side is told plainly in both)
##   CP5  F9 to the save from before the sale: the coin is back and the book is gone (the check can fail)
##   CP8  no leaf of either book, nor of the plain record, runs off the page
##   CP6  bought again, F5, F9: the book is there and reads the same, letter for letter
##
## Run: godot --headless --path game --script res://tests/chroniclers/test_chroniclers_play.gd [-- seed=11]

const SP := preload("res://tests/stories/story_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const ROW := "rumours:other_side"

var p: SP
var checks := 0
var fails := 0
var over: Array = []          # leaves whose words do not fit
var leaves := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail.left(900) + "]") if detail != "" else ""])
	return ok


func _go() -> void:
	var sd := 11
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			sd = int(a.trim_prefix("seed="))
	p = SP.new(self, "chroniclers")
	if _gate("CP0", await p.boot(sd), "New Journey reaches the valley"):
		await _play()
	_gate("CP7", p.trap.count == 0, "no script error on the way", str(p.trap.lines.slice(0, 4)))
	await p.finish()
	print("CHRONICLERS PLAY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


# ------------------------------------------------------------------ the open book, as it is seen

func _book() -> ChronicleBook:
	return p.v.hud._book_ctrl


func _open_book() -> bool:
	await p.close_all()
	await p.key(KEY_F11)
	await p.frames(6)
	return p.v.hud._book_modal != null and p.v.hud._book_modal.visible


func _close_book() -> void:
	await p.key(KEY_ESCAPE)
	await p.frames(4)


## The labels on the open leaf, top to bottom.
func _seen() -> PackedStringArray:
	var out: PackedStringArray = []
	for l: Node in _book().find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text != "" and not l.get_parent().is_queued_for_deletion():
			out.append((l as Label).text)
	return out


## Arrow keys until the button has the focus, then Enter. False when no arrow leads there.
func _press_in_book(button: String) -> bool:
	for k: Key in [KEY_DOWN, KEY_RIGHT, KEY_RIGHT, KEY_RIGHT, KEY_UP, KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_RIGHT, KEY_RIGHT, KEY_UP, KEY_RIGHT]:
		var fo := root.gui_get_focus_owner()
		if fo != null and String(fo.name) == button:
			await p.key(KEY_ENTER)
			await p.frames(4)
			return true
		await p.key(k)
	var last := root.gui_get_focus_owner()
	if last != null and String(last.name) == button:
		await p.key(KEY_ENTER)
		await p.frames(4)
		return true
	print("   the arrows never reached %s (focus %s)" % [button, last])
	return false


func _first_matter() -> int:
	var at := _book().current_page * int(ChronicleBook.ITEMS_PER_PAGE["annals"])
	var items := _book().chapter_items("annals")
	return int((items[at] as Dictionary)["id"]) if at < items.size() else 0


## Everything the open hand has written, leaf by leaf, turned with Page Down.
func _read_through() -> PackedStringArray:
	var out: PackedStringArray = []
	for _i in _book().get_page_count():
		var box: Control = _book()._body_box
		leaves += 1
		if box.get_combined_minimum_size().y > box.size.y + 1.0:
			over.append("%s, leaf %d: %.0f on %.0f" % ["rolls" if _book().asking_why else String(_book().open_hand().get("id", "")), _book().current_page + 1, box.get_combined_minimum_size().y, box.size.y])
		out.append_array(_seen())
		await p.key(KEY_PAGEDOWN)
		await p.frames(2)
	for _i in _book().get_page_count():
		await p.key(KEY_PAGEUP)
	await p.frames(2)
	return out


# ------------------------------------------------------------------ the market

func _row() -> Dictionary:
	for c: Dictionary in p.card_spec().get("choices", []):
		if String(c["id"]) == ROW:
			return c
	return {}


## Walks to the stalls that are kept (W, the camera), E, until a stall's card lies open.
func _to_a_stall() -> bool:
	for _round in 3:
		var dp := p.v.deeds_presenter
		var places: Object = p.v.ai_director.residents.get(&"places")
		for i in int(places.call(&"anchor_count", "market", "stall_front")):
			var front := dp.stall_front_at(i, p.pos().y)
			var keeper := ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), dp.observers(), front, ValleyDeedsPresenter.STALL_REACH_M)
			if keeper == 0:
				continue
			var at := front
			for o: Dictionary in dp.observers():
				if int(o["id"]) == keeper:
					at = o["pos"]
			await p.go(front, 0.9)
			p.look_at(at)
			await p.frames(4)
			await p.key(KEY_E)
			await p.frames(8)
			if Array(LJ.card_ids(p.v)).has("buy_grain"):
				return true
			await p.close_all()
		await p.idle(1.0)
	return false


func _buy() -> Dictionary:
	var out := {"stall": await _to_a_stall(), "row": _row(), "paid": 0}
	var before := p.purse()
	if not (out["row"] as Dictionary).is_empty():
		out["clicked"] = await p.press_card(ROW)
		await p.frames(6)
	out["paid"] = before - p.purse()
	await p.close_all()
	return out


# ------------------------------------------------------------------ the play

func _play() -> void:
	var opened := await _open_book()
	var b := _book()
	var w: Dictionary = b.open_hand().get("writer", {})
	var seen := " | ".join(_seen())
	var other_btn := b.find_child("OtherHandButton", true, false) as Button
	print("   F11, first leaf: %s" % seen.left(1800))
	_gate("CP1", opened and not w.is_empty() and seen.contains(String(w["name"])) and seen.contains(String(w["realm_name"])) and seen.contains(String(b.open_hand()["byline"])) and not other_btn.is_visible_in_tree(),
		"F11: the page says who writes, how they lean and whom they hold with; there is no second book yet", str(b.open_hand().get("byline", "")) + " " + str(b.open_hand().get("stands", "")))

	var id0 := _first_matter()
	var told0 := _seen()
	var pressed := await _press_in_book("AskWhyButton")
	var plain := " | ".join(_seen())
	var neutral := ""
	for e: Dictionary in b.book_data["chapters"]["annals"]:
		if int(e["id"]) == id0:
			neutral = String(e["prose"])
	var id1 := _first_matter()
	var at_hand := b.asking_why and plain.contains(ChronicleFormat.capitalize_first(neutral)) and plain.contains("Because of this: ")
	var back := await _press_in_book("AskWhyButton")
	print("   ask why: %s" % plain.left(900))
	_gate("CP2", pressed and at_hand and back and not b.asking_why and _first_matter() == id0 and _seen() == told0, "'Ask why' shows the plain record with its causes, and back again to the writer's words",
		"matter %d on the leaf that opened with %d; neutral: %s" % [id0, id1, neutral])
	await _close_book()

	await p.key(KEY_F5)
	await p.frames(10)
	var purse0 := p.purse()
	var sale := await _buy()
	var titles: Array = (ValleyLife.of(p.v).provider("rumours") as ValleyRumours).journal_log.map(func(e: Dictionary) -> String: return String(e["title"]))
	_gate("CP3", bool(sale["stall"]) and bool(sale.get("clicked", false)) and int(sale["paid"]) == ChroniclerShelf.price() and titles.any(func(t: String) -> bool: return t.begins_with("Bought ")),
		"a market stall sells the other side's book for %d coppers" % ChroniclerShelf.price(), "purse %d, %s, journal %s" % [purse0, str(sale), str(titles)])

	await _open_book()
	b = _book()
	var home_words := {}
	for e: Dictionary in b.chapter_items("annals"):
		home_words[int(e["id"])] = String(e["told"])
	var id2 := _first_matter()
	var turned := await _press_in_book("OtherHandButton")
	var h: Dictionary = b.open_hand()
	var ow: Dictionary = h.get("writer", {})
	seen = " | ".join(_seen())
	print("   the other book: %s" % seen.left(1800))
	var both := 0
	var other_words := 0
	for e: Dictionary in b.chapter_items("annals"):
		if home_words.has(int(e["id"])):
			both += 1
			other_words += 1 if String(home_words[int(e["id"])]) != String(e["told"]) else 0
	_gate("CP4", turned and String(h.get("id", "")) == "other" and seen.contains(String(ow["name"])) and int(ow["id"]) != int(w["id"]) and int(ow["realm"]) != int(w["realm"]) and seen.contains(String(h["title"]))
		and _first_matter() == id2 and both >= 10 and other_words * 5 >= both * 4, "the other book lies open at the same matter: another writer, another side, other words",
		"%s and %s: %d matters in both, %d told otherwise" % [w["name"], ow.get("name", "?"), both, other_words])
	await _close_book()

	await p.key(KEY_F9)
	await p.frames(40)
	p.v = p.launcher.get(&"active_world") as LivingValley
	await _open_book()
	_gate("CP5", p.purse() == purse0 and _book().hands.size() == 1, "F9 to the save before the sale: the coin is back and the book is gone", "purse %d, hands %d" % [p.purse(), _book().hands.size()])
	await _close_book()

	sale = await _buy()
	await _open_book()
	await _press_in_book("OtherHandButton")
	var before := await _read_through()
	await _press_in_book("OtherHandButton")
	await _read_through()
	await _press_in_book("AskWhyButton")
	await _read_through()
	_gate("CP8", leaves >= 9 and over.is_empty(), "no leaf runs off the page", "%d leaves; %s" % [leaves, str(over)])
	await _close_book()
	var loaded := await p.quick_save_load()
	await p.frames(20)
	await _open_book()
	var again := await _press_in_book("OtherHandButton")
	var after := await _read_through()
	_gate("CP6", loaded and again and before.size() > 20 and before == after, "bought again, F5 and F9: the other book reads the same, letter for letter", "%d lines, then %d" % [before.size(), after.size()])
	await _close_book()
	print("   keys used: %s" % str(p.keys_used))
