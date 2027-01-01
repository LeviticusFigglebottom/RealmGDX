extends "res://tests/war/test_war_campaign_journey.gd"
## Cloud U plot (docs/cloud/u/PLOT.md): a player is drawn into the realm's own plot, from New Journey, by keys, without the plots page.
## Title -> New Journey -> "The Open World" (The Old Empire, seed 4, whose realm has a plot of the Chronicle's own) by button clicks;
## then walking, the interact key, clicks on cards, the inn's bed, F5/F9.
##   COMES   nobody on the first day; on a later one a plotter walks up, and no card opens by itself
##   OFFER   the card: against whom, why (the Chronicle's own memory of its leader), what is asked, gained and risked, in numbers
##   JOIN    the slot is in the plot (the Chronicle says so); the journal has the first errand
##   TASK    somebody stands by the notice board and is spoken to; the Chronicle's draw decides
##   MEET    after dark by the wayfarers' stone; F5/F9 in the middle; the word is given
##   BLOW    in the night; by morning it is told: by somebody who comes, or by the watch
## Run: godot --headless --path game --script res://tests/plot/test_plot_join.gd
## Planted faults (by hand, reverted): docs/cloud/u/PLOT.md, "Faults".


## The world these journeys need: a newcomer whose realm has a plot that lasts (WarWorlds.plotted); U_PLOT_SEED names another.
static func plot_world(first := 23) -> int:
	var e := OS.get_environment("U_PLOT_SEED")
	return int(e) if e != "" else WW.town_where("", "sandbox", WW.plotted, first)


var _way_it_went := ""             # won | lost | told on


func _run() -> void:
	print("== a player in the realm's plot ==")
	await _journey(plot_world())
	print("plot_join: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 or _checks == 0 else 0)


func _open_world(tag: String, seed_val: int, way := "sandbox", preset := "old_empire") -> bool:
	p = QP.new(self, "u_plot_" + tag)
	var b: Dictionary = await p.boot(way, seed_val, "", preset)
	_launcher = p.launcher
	v = p.v
	if not bool(b.get("ok", false)) or v == null:
		return false
	v.enable_autosave = false
	await _frames(20)
	return true


func _life() -> PlotLife:
	return PlotLife.of(v)


func _t() -> Dictionary:
	return PlotThread.of(v.session).slot(v.local_slot)


func _plot() -> Dictionary:
	return v.session.plot_desk().state(v.local_slot)


func _tick() -> int:
	return int(v.session.chronicle.call(&"get_tick"))


func _bodies() -> String:
	return "hour %d, stage '%s' due in %.1f h, %s" % [_hour(), String(_t().stage), float(int(_t().due) - _tick()) / 60.0,
		str(_life().bodies.map(func(q: WarMessenger.Person) -> String: return "%s %s %.0f m" % [q.kind, q.state, q.pos.distance_to(v.player_actor.global_position)]))]


func _wait(pred: Callable, sec: float) -> bool:
	var t_end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < t_end:
		if bool(pred.call()):
			return true
		await _frames(2)
	return bool(pred.call())


## Days go by at the inn until `pred`, the player about the square by day. How many nights it took, -1 for never.
func _nights_until(pred: Callable, most: int) -> int:
	for n in most:
		for _i in 3:
			if await _wait(pred, _patience()):
				return n
			if _hour() >= 20 or _hour() < 6:
				break
			await _flagon("wait_hour")
			await _step_out()
		if await _wait(pred, 1.0):
			return n
		await _close_cards()
		await _flagon("sleep")
		await _close_cards()
		await _step_out()
	return most if await _wait(pred, _patience()) else -1


## Somebody whose hour has come needs a quiet moment to set out; else a look is enough.
func _patience() -> float:
	return 12.0 if String(_t().stage) != "" and int(_t().due) <= _tick() and _hour() >= PlotThread.FROM_H and _hour() < PlotThread.TO_H else 1.0


## Away from the inn's door, whose room has the key there.
func _step_out() -> void:
	await _walk(Vector3(0.0, 0.0, -14.0), 0.0)


## Somebody of `kind` finds the player, and the interact key opens his card.
func _hear_plot(kind: String, sec := 120.0) -> Dictionary:
	var L := _life()
	var from := 0.0
	var popped := false
	var t_end := Time.get_ticks_msec() + int(sec * 1000.0)
	var words := ""
	while Time.get_ticks_msec() < t_end:
		await _frames(2)
		popped = popped or L.card_kind() == kind
		var b := L._body(kind)
		if b == null:
			continue
		from = maxf(from, b.pos.distance_to(v.player_actor.global_position))
		if b.state == "here":
			LJ.face(v, b.pos)
			await _frames(6)
			words = v.hud.prompt_text()
			if words.contains(PlotLife.W("prompt." + kind, {"name": L._name(v, int(b.key))})):
				break
	await _press(&"interact")
	await _frames(4)
	return {"ok": L.card_kind() == kind and not popped and from > 15.0 and words.begins_with("[") , "text": _card_text(), "words": words, "detail": "prompt '%s', from %.0f m, by itself %s, %s" % [words, from, str(popped), _bodies()]}


## Walks to whoever stands there for `kind`, and speaks to him with the interact key.
func _speak(kind: String) -> Dictionary:
	var L := _life()
	await _wait(func() -> bool: return L._body(kind) != null, 5.0)
	var b := L._body(kind)
	if b == null:
		return {"ok": false, "text": "", "detail": "nobody there: " + _bodies()}
	await _walk(b.pos, 1.7)
	LJ.face(v, b.pos)
	await _frames(8)
	var words := v.hud.prompt_text()
	await _press(&"interact")
	await _frames(4)
	return {"ok": L.card_kind() == kind, "text": _card_text(), "words": words, "detail": "prompt '%s', card '%s', %s" % [words, L.card_kind(), _bodies()]}


func _save_load() -> void:
	await _press(&"quick_save")
	await _frames(4)
	await _press(&"quick_load")
	await _frames(30)


func _journey(seed_val: int) -> void:
	if not await _open_world("join", seed_val):
		_ok("BOOT", "New Journey boots the valley", false)
		return
	var L := _life()
	var st := _plot()
	print("     %s" % str(st))
	_ok("BOOT", "the realm has a plot of its own, and the newcomer has heard nothing of it", int(st.get("plot", 0)) != 0 and not bool(st.in_plot)
		and String(v.session.chronicle.call(&"plot_check", v.session.plot_desk().person_of(0), 2, 0, 0).reason) == "unknown_plot", str(st.get("leader_name", "")))
	await _step_out()
	await _wait(func() -> bool: return false, 8.0)
	_ok("COMES", "nobody comes on the first day", L.bodies.is_empty() and String(_t().stage) == "", _bodies())
	var n := await _nights_until(func() -> bool: return L._body("offer") != null, 12)
	_ok("COMES", "on a later day somebody is looking for him, once the town is quiet", n >= 1, "after %d nights, %s" % [n, _bodies()])
	var r := await _hear_plot("offer")
	_ok("COMES", "he walks up from out of sight and is heard with the interact key; no card opens by itself", bool(r.ok), String(r.detail))
	var text := String(r.text)
	print("     %s" % text)
	st = _plot()
	_ok("OFFER", "against whom, who leads, how many, and the odds in numbers", text.contains(String(st.ruler_name)) and text.contains(String(st.leader_name)) and (int(st.members) < 2 or text.contains("There are %d of us" % int(st.members))) and text.contains("%d sworn" % int(st.members))
		and text.contains("hold in %s of a hundred" % PlotLife.pct(float(st.strike))), str(st.members))
	var lead: Dictionary = (v.session.chronicle.call(&"plot_people", v.session.plot_desk().person_of(0)) as Array)[0]
	var why := PlotLife.reasons(lead, st)
	_ok("OFFER", "why: the reasons of its leader, from the Chronicle", not why.is_empty() and why.all(func(w: String) -> bool: return text.contains(w)), str(lead.why).left(300))
	_ok("OFFER", "the price for a nobody is named: the gallows", String(st.fate) == "gallows" and text.contains("The gallows"))
	_ok("OFFER", "four answers", _card_ids().has("join") and _card_ids().has("time") and _card_ids().has("silent") and _card_ids().has("expose"), str(_card_ids()))
	await _join()


## "Give me time": he goes, F5/F9, and he is back the next day; there is no third time (test_plot_expose).
func _take_time() -> void:
	var L := _life()
	await _click("time")
	_ok("TIME", "he goes, and nothing is decided", not bool(_plot().in_plot) and int(_t().asked) == 1 and L.card_kind() == "")
	await _save_load()
	_ok("TIME", "F5/F9: he is still coming for his answer", String(_t().stage) == "offer" and int(_t().asked) == 1 and int(_t().due) > _tick(), _bodies())
	var n := await _nights_until(func() -> bool: return L._body("offer") != null, 3)
	var r := await _hear_plot("offer")
	_ok("TIME", "he is back the next day, and there is no third time", n >= 1 and bool(r.ok) and not _card_ids().has("time") and _card_ids().has("join"), "%d nights, %s, %s" % [n, str(_card_ids()), String(r.detail)])


func _join() -> void:
	await _click("join")
	var st := _plot()
	_ok("JOIN", "he is in the plot", bool(st.in_plot) and bool(_t().member) and String(_t().stage) in ["task", "meet"], _bodies())
	_ok("JOIN", "the journal knows what is asked", _journal_line() != "", _journal_line())
	_ok("JOIN", "the card has who, why, how big, by when, and what if he does not come", _task_ok(), str(_task()))
	PlotLife.planted_no_day = true
	_life().look(v)
	var blind := _task_ok()
	PlotLife.planted_no_day = false
	_life().look(v)
	_ok("JOIN", "PLANTED, no day: the row above is red, and green again without the fault", not blind and _task_ok(), str(_task().get("due", -1)))
	await _tasks()
	if not bool(_plot().get("in_plot", false)):
		await _ending("told on")
		await _quit_journey()
		return
	await _meeting()
	await _quit_journey()


func _task() -> Dictionary:
	for t: Dictionary in (v.session.quest_log as PlayerQuestLog).tasks(v.local_slot, _tick() / 1440):
		if String(t["quest_id"]).begins_with("plot:"):
			return t
	return {}


## The record he reads: a realm's matter, with a day that is still to come, and no empty or unfilled field.
func _task_ok() -> bool:
	var t := _task()
	return not t.is_empty() and int(t["scale"]) == PlayerQuestLog.SCALE_REALM and int(t["due"]) >= _tick() / 1440 \
		and ["who", "why", "due_what", "if_late", "gain", "loss"].all(func(k: String) -> bool: return String(t[k]) != "" and not String(t[k]).contains("{") and not String(t[k]).contains("task_") and not String(t[k]).contains("due_what."))


func _journal_line() -> String:
	var acc: Dictionary = (v.session.quest_log.call(&"ensure_slot", v.local_slot) as Dictionary).get("accepted", {})
	for q: String in acc:
		if q.begins_with("plot:") and String(acc[q].get("status", "")) == "active":
			return String(acc[q].get("objective", ""))
	return ""


func _tasks() -> void:
	var L := _life()
	var saved := false
	for i in 4:
		if String(_t().stage) != "task":
			break
		var n := await _nights_until(func() -> bool: return L._body("task") != null or String(_t().stage) != "task", 3)
		var members := int(_plot().members)
		var r := await _speak("task")
		_ok("TASK", "%d: somebody stands by the notice board and is spoken to" % (i + 1), bool(r.ok) and String(r.text).contains("of a hundred"), "%d nights, %s" % [n, String(r.detail)])
		print("     %s" % String(r.text))
		if not saved:
			saved = true
			await _close_cards()
			await _save_load()
			r = await _speak("task")
			_ok("TASK", "F5/F9: he stands there still, and nothing was said", bool(r.ok) and int(_plot().members) == members, String(r.detail))
		if await _click("gift") == "":
			await _click("persuade")
		await _frames(6)
		var st := _plot()
		print("     answered: %s -> members %d, strike %.2f, stage %s" % [str(L.said.slice(-2)), int(st.get("members", 0)), float(st.get("strike", 0.0)), String(_t().stage)])
		_ok("TASK", "%d: his answer is the Chronicle's" % (i + 1), int(st.get("members", 0)) == members + 1 or not L.said.is_empty() and (int(st.get("members", 0)) == members or not bool(st.get("in_plot", false))))
		if not bool(st.get("in_plot", false)):
			return


func _meeting() -> void:
	var L := _life()
	_ok("MEET", "the plotters are to be met after dark", String(_t().stage) == "meet", _bodies())
	_ok("MEET", "nobody stands by the stone by day", L._body("meet") == null or _hour() >= 21 or _hour() < 4, _bodies())
	var ok := false
	for _i in 14:
		if _hour() >= 21 or _hour() < 3:
			ok = await _wait(func() -> bool: return L._body("meet") != null, 3.0)
			if ok:
				break
		await _flagon("wait_hour")
		await _close_cards()
	_ok("MEET", "after dark they stand by the wayfarers' stone", ok and L.bodies.filter(func(q: WarMessenger.Person) -> bool: return q.kind == "meet").size() >= 2, _bodies())
	await _save_load()
	var r := await _speak("meet")
	_ok("MEET", "F5/F9, and they are spoken to with the interact key", bool(r.ok), String(r.detail))
	print("     %s" % String(r.text))
	var st := _plot()
	var got := await _click("tonight")
	_ok("MEET", "the word is given, when its leader dares", (got == "tonight") == bool(st.dares), "strike %.2f, dares %s" % [float(st.strike), str(st.dares)])
	if got == "":
		await _close_cards()
		return
	_ok("BLOW", "the card has the hour of the blow", _task_ok() and int(_task()["due_hour"]) == PlotThread.STRIKE_H and int(_task()["due"]) * 1440 + PlotThread.STRIKE_H * 60 > _tick(), str(_task()))
	_ok("BLOW", "nothing has happened yet", bool(_plot().in_plot) and String(_t().stage) == "strike", _journal_line())
	var now := await _night(int(st.ruler))
	print("     after the night: ruler %s -> %s, plot %d" % [str(st.ruler_name), str(now.get("ruler_name", "")), int(now.get("plot", 0))])
	_ok("BLOW", "in the night the blow fell: the seat is taken, or the plot is crushed", int(now.get("plot", 0)) == 0, str(L.said.slice(-3)))
	await _ending("won" if int(now.get("ruler", 0)) != int(st.ruler) and int(now.get("realm", 0)) != 0 else "lost")


## The night of the blow, at the inn. What the plot's state is after it.
func _night(_ruler: int) -> Dictionary:
	await _flagon("sleep")
	await _close_cards()
	await _frames(20)
	return _plot()


func _at_cell() -> bool:
	return ValleyLawLife._flat(v.player_actor.global_position, ValleyLawLife.of(v).places(v).cell) < 4.0


## In the lock-up, by the guard's card, with nobody to help: until the hour has come, and the morning after.
func _to_the_rope() -> void:
	_ok("ROPE", "he sits in the lock-up, and the guard's card has what is left to try, with the odds", _at_cell() and String(_plot().sentence) == "gallows" and _card_ids().has("plot_plead") and _card_ids().has("plot_escape")
		and _card_text().contains("The rope, within"), _card_text())
	await _click("plot_rope")
	await _wait(func() -> bool: return _life().card_kind() == "fate", 40.0)
	_ok("ROPE", "the hour comes, and is told", _card_text().contains("The hour has come") and not bool(_plot().get("alive", true)), _card_text())
	await _click("go")
	await _frames(20)


func _ending(how: String) -> void:
	var L := _life()
	_way_it_went = how
	await _step_out()
	print("     the end: %s, %s" % [how, str(_t().news)])
	var purse := p.purse()
	if how == "won":
		await _nights_until(func() -> bool: return L._body("news") != null, 2)
		var r := await _hear_plot("news")
		_ok("END", "one of the plot brings the news, and the new ruler's thanks", bool(r.ok) and String(r.text).contains("The seat has changed hands"), String(r.detail) + String(r.text))
		await _click("close")
	else:
		await _wait(func() -> bool: return L.card_kind() == "fate", 30.0)
		var t := _card_text()
		_ok("END", "the watch comes for him, and the sentence is the Chronicle's", t.contains("The watch comes for you"), t)
		_ok("END", "it is the gallows, and a day is left him", t.contains("The sentence is the gallows") and t.contains("ways out"))
		await _click("go")
		await _frames(10)
		await _to_the_rope()
		_ok("END", "and he lives on: the slot has a living person in the Chronicle", bool(_plot().get("alive", false)) and not bool(_plot().get("captive", false)), str(_plot()).left(200))
	print("     purse %d" % purse)
	_ok("END", "the town talks of it: the board and the journal's rumours", L.said.any(func(x: Dictionary) -> bool: return x.kind == "town"), str(L.said.slice(-4)))
	_ok("END", "nothing more is asked of him", _journal_line() == "" and String(_t().stage) == "", _bodies())
