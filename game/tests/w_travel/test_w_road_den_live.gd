extends SceneTree
## Cloud W (docs/cloud/w/CARTS_AND_DENS.md): the den whose beasts stop the town's carts, from New Journey (Dark Age, seed 1).
##   RD1  a cart is lost by the town in the Chronicle's own days: it lies broken by the road; E, its card, "Follow the tracks"; the goal
##        is in the journal, the compass and the map show the den. Before the loss nothing lies there and nobody speaks of it
##   RD2  a carter stopped by E speaks of it and asks for company; whoever is asked for news says it once
##   RD3  a save keeps it
##   RD4  the den is emptied: the goal is done, the Chronicle's den is empty too
##   RD5  some days on a carter tells him, once, and only because no cart was stopped since. Planted: a carter who does not look says it
##        although one was
##   RD6  the town's men were there first: the goal ends with a word and praises nobody
##   RD7  he emptied it before anybody had asked him: no goal, but the carter tells him all the same. Planted: as before, nobody does
##   HARNESS: the days are the Chronicle's own, passed at once; his body is set down at the cart and the wreck; the den is emptied by the
##   call its fight ends in (test_live_pack and the dens' suites play the fight).
##   godot --headless --path game --script res://tests/w_travel/test_w_road_den_live.gd
const TD := preload("res://tests/townlife/town_drive.gd")
const QuestGoal := preload("res://quests/quest_goal.gd")

var D: RefCounted
var v: LivingValley
var den: RoadDen
var pl: ValleyPlaces
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, good: bool, what: String, detail: Variant = "") -> void:
	fails += int(not good)
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(600)])


func _shown(text: String) -> bool:
	for n: Node in root.find_children("*", "", true, false):
		if (n is Label or n is RichTextLabel or n is Button) and (n as Control).is_visible_in_tree() and text in String(n.get(&"text")):
			return true
	return false


func _button(text: String) -> Button:
	for b: Node in root.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and text in (b as Button).text:
			return b as Button
	return null


func _r() -> Dictionary:
	return RoadDen.rec(v.session, v.local_slot)


func _days(n: int) -> void:
	v.session.chronicle.call(&"advance_days", n)
	den.sync(v)
	await D.frames(4)


## A cart's card by E: the words on it, "" when none opened.
func _hail() -> String:
	var cv := ValleyEconomyBinding.of(v).caravans
	for i in 12:
		var ps := cv.parties().filter(func(p: Dictionary) -> bool: return String(p["status"]) != "raided")
		if ps.is_empty():
			return ""
		var p: Dictionary = ps[i % ps.size()]
		v.player_actor.global_position = (p["pos"] as Vector3) + Vector3(1.6, 0.4, 0.0)
		TD.LJ.face(v, p["pos"])
		await D.frames(3)
		await D.press(&"interact")
		await D.frames(3)
		if _button("Walk with them") != null:
			var said := ""
			for n: Node in root.find_children("*", "", true, false):
				if (n is Label or n is RichTextLabel) and (n as Control).is_visible_in_tree() and ("says" in String(n.get(&"text")) or "Mules lean" in String(n.get(&"text"))):
					said = String(n.get(&"text"))
			await D.press(&"ui_cancel")
			await D.frames(4)
			return said
		await D.press(&"ui_cancel")
		await D.frames(8)
	return ""


func _entry() -> Dictionary:
	return v.session.quest_log.get_entry(v.local_slot, String(_r().get("qid", "-")))


func _run() -> void:
	D = TD.new(self, "w_road_den")
	var j: Dictionary = await D.boot("", 1, {"preset": "dark_age"})
	v = D.v
	_gate("RD0", bool(j.get("ok", false)) and bool(j.get("preset_button", false)), "Title, New Journey, Dark Age, Begin", j)
	if v == null:
		quit(1)
		return
	await D.frames(60)
	den = ValleyLife.of(v).provider(RoadDen.NAME) as RoadDen
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	den.sync(v)
	var id := RoadDen.nest_id(v)
	_gate("RD1", not pl.history_den(v).is_empty() and den.wreck_at().is_empty() and RoadDen.road_line(v, "X") == "" and not _r().has("ev"), "the first day: a den, no cart yet, nobody speaks of it", pl.history_den(v).get("beasts", 0))
	var day := 0
	while day < 40 and not bool((_r().get("ev", {}) as Dictionary).get("lost", false)):
		await _days(1)
		day += 1
	var w := den.wreck_at()
	_gate("RD1", not w.is_empty(), "a cart is lost to beasts by the town and lies by the road", ["day", day, _r().get("ev"), _r().get("wreck")])
	if w.is_empty():
		quit(1)
		return
	var at: Vector3 = w["pos"]
	var dp := pl.pos_of(v, id)
	_gate("RD1", v.world.road_edge_at(at.x, at.z) > 0.5 and v.world.road_edge_at(at.x, at.z) < 8.0, "beside the road, not on it", ["edge", v.world.road_edge_at(at.x, at.z), "town", at.length(), "den", at.distance_to(dp)])
	await D.run_to(w["use"], at, 0.4)
	await D.frames(20)
	var pick: Array = den.interact_candidates(v, v.player_actor.global_position, Vector3.FORWARD)
	await D.press(&"interact")
	await D.frames(6)
	var b := _button(RoadDen.word("wreck_follow"))
	_gate("RD1", b != null and _shown("mules are gone"), "E at the broken cart: what happened, and where the tracks go", [pick.size(), RoadDen.card_spec(v)["body"]])
	if b == null:
		quit(1)
		return
	b.pressed.emit()
	await D.frames(6)
	var q := QuestGoal.place(v, v.local_slot, _entry())
	_gate("RD1", String(_entry().get("status", "")) == "active" and not q.is_empty() and Vector2(q["pos"].x - dp.x, q["pos"].z - dp.z).length() < 1.0, "the goal is in the journal and leads to the den", [_entry().get("objective"), _entry().get("notes")])
	var tk: Dictionary = _entry().get("task", {})
	_gate("RD1", int(tk.get("scale", -1)) == 1 and String(tk.get("gain", "")) != "", "the record of a task: a town's matter, and what it brings", tk)
	_gate("RD1", not MapKnowledge.of(v.session).mark_of(v.local_slot, String(_r()["qid"])).is_empty(), "the den is on his map", MapKnowledge.of(v.session).mark_of(v.local_slot, String(_r()["qid"])))

	var said := await _hail()
	_gate("RD2", "Walk with us past the place" in said, "a carter asks for company, and says why", said)
	var l1 := RoadDen.road_line(v, "Harl")
	_gate("RD2", l1 != "" and RoadDen.road_line(v, "Harl") == "", "asked for news on the road: once", l1)

	var kept: Variant = JSON.parse_string(JSON.stringify(RoadLifeLog.of(v.session).to_dict(v.local_slot)))
	var fresh := RoadLifeLog.new()
	fresh.from_dict(v.local_slot, kept)
	_gate("RD3", fresh.slot(v.local_slot).get("den", {}) == _r() and not _r().is_empty(), "a save keeps it, number for number", fresh.slot(v.local_slot).get("den", {}))

	var before := _r().duplicate(true)
	pl.clear_nest(v, id)
	den.sync(v)
	await _days(1)
	_gate("RD4", String(_r()["state"]) == "done" and String(_entry()["status"]) == "completed" and pl.history_den(v).is_empty(), "the den emptied: the goal is done, the history's den is empty", [_r(), pl.history_den(v)])
	_gate("RD5", RoadDen.road_line(v, "Harl") == "", "the next day nobody praises him yet")
	var ended := int(_r()["end"])
	await _days(int(RoadDen.rule("quiet_days")))
	var stopped := String(_r()["state"]) != "done"
	print("  since then: ", _r(), " bread ", RoadDen.staple_price(v.session))
	_gate("RD5", not stopped, "no cart was stopped by beasts here since")
	var st := _r().duplicate(true)
	# planted: one was stopped yesterday, in the log not yet read
	var praise := await _hail()
	_gate("RD5", "not a cart stopped" in praise and String(_r()["state"]) == "said" and RoadDen.ask(v, "Harl") == "", "a carter tells him, once", praise)
	_r().merge(st, true)
	_r()["state"] = ""
	_r()["ev"] = {"id": "1", "tick": ended + 1440, "lost": false, "from": before["ev"]["from"]}
	_r()["state"] = "more"
	var more := RoadDen.ask(v, "Harl")
	_gate("RD5", "only the one den" in more and RoadDen.ask(v, "Harl") == "", "after another cart was stopped he hears that instead", more)
	RoadDen.planted_deaf = true
	_r()["state"] = "done"
	_r()["end"] = ended
	_gate("RD5p", "not a cart stopped" in RoadDen.ask(v, "Harl"), "planted: a carter who does not look says it all the same")
	RoadDen.planted_deaf = false

	_r().clear()
	_r().merge(before, true)
	_r()["qid"] = RoadDen.QUEST + "77"
	_r()["state"] = ""
	_r()["ev"] = (before["ev"] as Dictionary).merged({"id": "77"}, true)
	RoadDen.begin(v, "journal_told", "Harl")
	den.sync(v)
	_gate("RD6", String(_r()["state"]) == "said" and String(_entry()["status"]) == "moot", "others emptied it: it ends with a word, nobody praises him", [_entry().get("status"), _entry().get("moot_line")])
	for planted: bool in [true, false]:
		RoadDen.planted_unasked = planted
		_r().clear()
		_r().merge({"seen": before["seen"], "ev": before["ev"]}, true)
		RoadDen.by_him(v.session, v.local_slot)
		_r()["seen"] = int(v.session.chronicle.call(&"event_count"))
		den.sync(v)
		_r()["end"] = int(_r().get("end", 0)) - 7 * 1440      # a week ago
		var thanks := RoadDen.ask(v, "Harl")
		if planted:
			_gate("RD7", thanks == "", "PLANTED: who was not asked first is never thanked", thanks)
		else:
			_gate("RD7", "not a cart stopped" in thanks and not _r().has("qid"), "unasked, and thanked all the same", thanks)
	await D.finish()
	print("== W ROAD DEN: %s ==" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
