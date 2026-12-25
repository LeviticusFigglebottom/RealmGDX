extends "res://tests/plot/test_plot_join.gd"
## Cloud U plot (docs/cloud/u/PLOT.md): a player gives a plot up, and another stays silent; from New Journey, by keys, without the plots page.
## "The Open World", The Old Empire, seed 4 (its realm has a plot of the Chronicle's own).
##   OFFER   a plotter comes and is heard
##   TIME    "give me time": he goes, F5/F9, and he is back the next day; there is no third time
##   EXPOSE  "Call the watch": the Chronicle judges the leader; F5/F9; the next day somebody brings the purse and the ruler's thanks
## Run: godot --headless --path game --script res://tests/plot/test_plot_expose.gd


func _run() -> void:
	print("== a plot given up, and one kept quiet ==")
	await _expose(int(OS.get_environment("U_PLOT_SEED")) if OS.get_environment("U_PLOT_SEED") != "" else 4)
	print("plot_expose: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _expose(seed_val: int) -> void:
	if not await _open_world("expose", seed_val):
		_ok("BOOT", "New Journey boots the valley", false)
		return
	var L := _life()
	await _step_out()
	var n := await _nights_until(func() -> bool: return L._body("offer") != null, 12)
	var r := await _hear_plot("offer")
	_ok("OFFER", "somebody of the plot comes and is heard", n >= 1 and bool(r.ok), "%d nights, %s" % [n, String(r.detail)])
	print("     %s" % String(r.text))
	var st := _plot()
	var leader := int(st.leader)
	var purse := p.purse()
	var reward := int(st.reward) * int(st.cp_per_unit)
	_ok("OFFER", "what the ruler pays for it is on the card", String(r.text).contains(VoiceWords.money(reward)), str(reward))
	await _take_time()
	purse = p.purse()                             # a day at the inn has its price
	await _click("expose")
	await _frames(6)
	var now := _plot()
	_ok("EXPOSE", "the plot is out", int(now.get("plot", 0)) == 0 and not bool(now.in_plot), str(L.said.slice(-3)))
	var judged := ""
	for e: Dictionary in v.session.chronicle.call(&"events_since", maxi(0, int(v.session.chronicle.call(&"event_count")) - 60), 0.0, false):
		var k := String(DirectiveDesk._event_kind_name(int(e.kind)))
		if k in ["Execution", "Exile"] and ValleyWarCampaign._actor_id((e.actors as Array)[0]) == leader:
			judged = k
	_ok("EXPOSE", "its leader is judged by the Chronicle's own rule", judged != "", judged)
	_ok("EXPOSE", "the man he sold is gone, and the reward is not yet in the purse", p.purse() == purse and String(_t().stage) == "news", _bodies())
	await _save_load()
	_ok("EXPOSE", "F5/F9: the thanks are still owed", String(_t().stage) == "news" and int((_t().news as Dictionary).get("paid", 0)) == reward, str(_t().news).left(200))
	n = await _nights_until(func() -> bool: return L._body("news") != null, 3)
	purse = p.purse()
	r = await _hear_plot("news")
	print("     %s" % String(r.text))
	_ok("EXPOSE", "the next day somebody brings the ruler's thanks, and what became of the leader", bool(r.ok) and String(r.text).contains("pays its debts") and String(r.text).contains("hanged" if judged == "Execution" else "driven out"), "%d nights, %s" % [n, String(r.detail)])
	await _click("close")
	_ok("EXPOSE", "the purse is heavier by the sum named", p.purse() == purse + reward, "%d + %d -> %d" % [purse, reward, p.purse()])
	_ok("EXPOSE", "the notice board tells the town", (v.session.quest_board.get(&"proclamations") as Array).any(func(x: Dictionary) -> bool: return String(x.text).contains("plot against")))
	await _save_load()
	_ok("EXPOSE", "and nobody comes again", String(_t().stage) == "" and int(_t().rest) > _tick())
	await _quit_journey()
