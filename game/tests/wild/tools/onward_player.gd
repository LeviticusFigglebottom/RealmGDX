extends RefCounted
## Cloud Y: how a player plays the threads (ValleyOnward) by keys and card buttons, shared by test_onward_journey.gd and
## the driver onward_days.gd. Not a test: preload it. `p` is QA's player (tests/qa/qa_play_lib.gd).

const LJ := preload("res://tests/life/life_journey.gd")

var p: Variant = null
var story: Array[String] = []         # what was read and done, in order


func _init(p_player: Variant) -> void:
	p = p_player


func on() -> ValleyOnward:
	return ValleyLife.of(p.v).provider("onward") as ValleyOnward


func places() -> ValleyPlaces:
	return ValleyLife.of(p.v).provider("places") as ValleyPlaces


func st() -> Dictionary:
	return on().state(p.v)


func live() -> Dictionary:
	return on().live(p.v)


func say(t: String) -> void:
	story.append(t)
	print("  | ", p.clock_str(), " ", t)


## Answers whatever a stranger's card on the way holds by leaving it, and stands clear.
func _clear_screen() -> void:
	if ValleyTalk.of(p.v).is_open():
		await _leave_talk()
	if p.panel() != "" or p.v._is_any_modal_open():
		await p.close_all()


## Out of a conversation by its last row, the farewell.
func _leave_talk() -> void:
	for _i in 4:
		var talk := ValleyTalk.of(p.v)
		if not talk.is_open():
			return
		var bs: Array = talk.panel.choice_buttons()
		if bs.is_empty():
			await p.key("ESC")
		else:
			(bs.back() as Button).pressed.emit()
		await p.frames(6)


## Walks by keys to `at` and turns to it until the HUD's words are the thread's own (id "onward:..."). True when they are.
func walk_to(at: Vector3, want_id: String) -> bool:
	for k in 9:
		await _clear_screen()
		var off := Vector3.ZERO if k == 0 else Vector3(cos(float(k) * TAU / 8.0), 0.0, sin(float(k) * TAU / 8.0)) * 1.6
		await p.go(at + off, 1.4 if k == 0 else 0.8, k == 0)
		p.look_at(at)
		await p.frames(12)
		if String(p.v.interact_target().get("id", "")) == want_id and p.hud_prompt() != "":
			return true
	print("  not reached: %s at %s, he is at %s, HUD '%s', target %s, panel '%s'" % [want_id, str(at), str(p.v.player_actor.global_position), p.hud_prompt(),
		str(p.v.interact_target().get("id", "")), p.panel()])
	return false


## E, read the card, press `want` (the first of the list the card offers and lets him press). The choice made, "" when none.
func answer(want: Array) -> String:
	say("[%s]" % p.hud_prompt())
	await p.key("E")
	await p.frames(6)
	var ids: PackedStringArray = p.card_ids()
	say("CARD %s | %s" % [str(ids), p.card_text()])
	for c: Variant in want + Array(ids):
		if String(c) == "close" or not ids.has(String(c)):
			continue
		if await p.press_card(String(c)):
			await p.frames(4)
			say("-> %s | %s" % [String(c), p.card_text()])
			await p.press_card("close")
			await p.frames(4)
			await _clear_screen()
			return String(c)
	await _clear_screen()
	return ""


## The meeting that waits: walk to it, answer it. {ok, id, choice, state before/after}.
func meet(want: Array) -> Dictionary:
	var l := live()
	if l.is_empty():
		return {"ok": false, "why": "nothing waits"}
	var id := String(l["id"])
	var before := String(l["run"]["state"])
	if not await walk_to(on().spot_now(p.v), "onward:" + id):
		return {"ok": false, "why": "not reached", "id": id}
	l = live()
	var ch := await answer(want)
	return {"ok": ch != "", "id": id, "choice": ch, "before": before, "after": String((st()["runs"][id] as Dictionary)["state"])}


## The one in town who tells of the last thread.
func hear(want: Array) -> Dictionary:
	var t := on().teller(p.v)
	if t.is_empty():
		return {"ok": false, "why": "nobody stands"}
	var id := String(t["id"])
	if not await walk_to(t["pos"], "onward:later:" + id):
		return {"ok": false, "why": "not reached", "id": id}
	var ch := await answer(want)
	return {"ok": ch != "", "id": id, "choice": ch}


## Sleeps at the Flagon until the Chronicle's next day. True when the day turned.
func sleep_to_next_day() -> bool:
	var d := ValleyPlaces.today(p.v)
	for _i in 4:
		await _clear_screen()
		if await LJ.stand_for_rest(p.tree, p.v):
			await p.key("E")
			await LJ.answer_inn(p.tree, p.v)
			await p.frames(10)
			await p.close_all()
		if ValleyPlaces.today(p.v) > d:
			await p.frames(40)
			return true
	return false


## In the Flagon's common room until dusk (its card's own choice). True when it is evening.
func wait_for_dusk() -> bool:
	for _i in 3:
		await _clear_screen()
		if ValleyOnward.night(p.v):
			return true
		if await LJ.stand_for_rest(p.tree, p.v):
			await p.key("E")
			await p.frames(6)
			await p.press_card("wait_dusk")
			await p.frames(8)
			await p.close_all()
			if WildEncounters.hour_of(p.v) >= 17.0:
				return true
	return WildEncounters.hour_of(p.v) >= 17.0


## Talks to residents out of doors until one speaks of a thread; the line, "" when none of `tries` did.
func town_talk(tries := 4) -> String:
	var talk := ValleyTalk.of(p.v)
	for c_v: Variant in talk._candidates():
		if tries <= 0:
			break
		var c: Dictionary = c_v
		var at: Vector3 = c["pos"]
		if Vector2(at.x, at.z).length() > 60.0:
			continue
		tries -= 1
		await _clear_screen()
		await p.go(at, 1.6, true)
		for _k in 3:
			for a: Dictionary in talk._candidates():
				if String(a["key"]) == String(c["key"]):
					at = a["pos"]
			await p.go(at, 1.3, false)
			p.look_at(at)
			await p.frames(6)
			if p.hud_prompt().contains("Talk to"):
				break
		if not p.hud_prompt().contains("Talk to"):
			continue
		await p.key("E")
		await p.frames(10)
		var line := said(talk.panel.speech_text())
		await _leave_talk()
		if line != "":
			say("TOWN: " + line)
			return line
	return ""


## The thread's line in what is on the screen.
func said(txt: String) -> String:
	for id: Variant in (st()["runs"] as Dictionary).keys():
		var run: Dictionary = st()["runs"][id]
		for t: String in [String(OnwardThreads.end_of(String(id), String(run["end"])).get("talk", "")), String(OnwardThreads.thread(String(id)).get("tease", ""))]:
			var f := WildPlaces.fill(t, on().vars_of(p.v, String(id), run))
			if f != "" and txt.contains(f.left(40)):
				return f
	return ""
