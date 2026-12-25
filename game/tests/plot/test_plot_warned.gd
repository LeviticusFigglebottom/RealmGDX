extends "res://tests/plot/test_plot_join.gd"
## Cloud U plot (docs/cloud/u/PLOT.md): a player who rules is warned, and acts; from New Journey ("Rule a Realm"), by keys, without the
## plots page. The Old Empire, the first world whose great crown
## somebody means to have when the reign begins, with somebody who would tell him (WarWorlds.warned).
##   WARN    somebody comes to the ruler: who leads, why, how many, and the odds; he acts, or has them watched and is told again
##   TAKE    F9; the leader is taken and judged by his word; the plot is over and he rules on
## Run: godot --headless --path game --script res://tests/plot/test_plot_warned.gd


func _run() -> void:
	print("== a ruler who is warned ==")
	await _warned()
	print("plot_warned: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 or _checks == 0 else 0)


func _warned() -> void:
	p = QP.new(self, "u_plot_warned")
	var b: Dictionary = await p.boot("ruler", int(OS.get_environment("U_PLOT_SEED")) if OS.get_environment("U_PLOT_SEED") != "" else WW.crown_where("", "great", WW.warned, 23), "great", "old_empire")
	_launcher = p.launcher
	v = p.v
	if not _ok2("BOOT", "Rule a Realm boots", bool(b.get("ok", false)) and v != null):
		return
	v.enable_autosave = false
	await _frames(20)
	var L := _life()
	var st := _plot()
	print("     %s" % str(st))
	_ok("BOOT", "he rules, there is a plot against him, and he has not heard of it", bool(st.get("is_ruler", false)) and int(st.get("plot", 0)) != 0
		and not v.session.plot_desk().options(0).any(func(o: Dictionary) -> bool: return String(o.id) == "expose"))
	await _step_out()
	var n := await _nights_until(func() -> bool: return L._body("warn") != null, 10)
	await _press(&"quick_save")
	await _frames(4)
	var r := await _hear_plot("warn")
	_ok("WARN", "somebody comes to the ruler and is heard", n >= 1 and bool(r.ok), "%d nights, %s" % [n, String(r.detail)])
	print("     %s" % String(r.text))
	st = _plot()
	_ok("WARN", "who leads it, how many, and what he stands to lose in numbers", String(r.text).contains(String(st.leader_name)) and (int(st.members) < 2 or String(r.text).contains("There are %d who" % int(st.members)))
		and String(r.text).contains("%s of a hundred" % PlotLife.pct(float(st.strike))))
	_ok("WARN", "three answers", _card_ids().has("hang") and _card_ids().has("exile") and _card_ids().has("watch"), str(_card_ids()))
	await _close_cards()
	_ok("WARN", "closed without a word: they are watched, and he is told again in a week", String(_t().stage) == "warn" and int(_t().asked) == 1 and int(_t().due) - _tick() >= 6 * 1440 and int(_plot().plot) != 0)
	_ok("WARN", "from now on the table's page can take them too", v.session.plot_desk().options(0).any(func(o: Dictionary) -> bool: return String(o.id) == "expose" and bool(o.enabled)))
	await _press(&"quick_load")
	await _frames(30)
	_ok("TAKE", "F9, to before he was heard: he sets out again", String(_t().stage) == "warn" and int(_t().asked) == 0)
	r = await _hear_plot("warn")
	_ok("TAKE", "and is heard", bool(r.ok), String(r.detail))
	var leader := int(_plot().get("leader", 0))
	await _click("exile")
	await _frames(6)
	st = _plot()
	_ok("TAKE", "the plot is over, and he rules on", int(st.plot) == 0 and bool(st.is_ruler), str(L.said.slice(-2)))
	_ok("TAKE", "its leader is driven out, not hanged: his own word", (v.session.chronicle.call(&"get_notables", 0) as Array).any(func(x: Dictionary) -> bool: return int(x.id) == leader and int(x.liege) == 0))
	_ok("TAKE", "the notice board tells the town", L.said.any(func(x: Dictionary) -> bool: return x.kind == "town"))
	await _close_cards()
	await p.survey("the table")
	await _table()
	await _click("realm_plots")
	_ok("NONE", "the table's page says there is no plot against him, and offers him no blow", _card_text().contains("No plot against you has reached your ears") and not _card_text().contains("The blow"), _card_text().left(300))
	await _quit_journey()


func _ok2(gate: String, label: String, cond: bool) -> bool:
	_ok(gate, label, cond)
	return cond
