extends "res://tests/plot/test_plot_join.gd"
## Cloud U plot (docs/cloud/u/PLOT.md; spec P13): start a plot, win the court, take the seat at fair odds, and rule the realm next morning.
## New Journey as a noble of a small realm (the wizard's "Adopt Notable"; The Old Empire, seed 8), then walking, the interact key at the map
## table and clicks on its plots page (a plot of one's own is begun there), F5/F9 before the blow, the inn's bed, the table again.
##   START   the noble starts a plot; the seat is not his to take yet, and the page says so
##   COURT   people are won one by one with the odds on the page, F5 after each, until most of the court has sworn; when one runs to the
##           ruler, F9, and that one is let be
##   BLOW    F5/F9, the strike at the page's own odds: he rules the same realm, or it is said why not
##   RULE    next morning the map table offers him the decrees, and one is given
## A plain account of the odds: of 71 nobles of small realms in 16 worlds, each asking the likeliest first, nobody twice a day, 15 could take
## the seat within four days and most of the rest were given away; this one lives in a realm of two towns.
## Run: godot --headless --path game --script res://tests/plot/test_plot_crown.gd


func _run() -> void:
	print("== from a noble to the crown ==")
	await _crown(int(OS.get_environment("U_PLOT_SEED")) if OS.get_environment("U_PLOT_SEED") != "" else 8)
	print("plot_crown: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 or _checks == 0 else 0)


## New Journey's wizard as a noble or official of the realm with the fewest towns, or the most (test_n_rv_plots_e2e's calls).
func _begin_noble(seed_val: int, smallest := true) -> bool:
	p = QP.new(self, "u_plot_crown")
	var tmp := OS.get_user_data_dir().path_join("u_plot_crown")
	DirAccess.make_dir_recursive_absolute(tmp)
	_launcher = LJ.FD.make_launcher(self, tmp, "u_plot_crown")
	await _frames(3)
	var menu := _launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(seed_val)
	if not bool(menu._grow_world_if_needed().get("ok", false)):      # as the wizard does: any other world is grown anew at the launch, and he with it
		return false
	var ch: Object = menu.watch_mode.ch
	var towns := {}
	var owner := {}
	for s: Dictionary in ch.call(&"get_settlements"):
		owner[int(s.id)] = int(s.get("owner", 0))
		towns[int(s.get("owner", 0))] = int(towns.get(int(s.get("owner", 0)), 0)) + 1
	var best := ""
	var best_town := 0
	var best_n := 999 if smallest else 0
	for row: Dictionary in menu.spawn_picker.inspect_settlements(ch):
		var n := int(towns.get(int(owner.get(int(row["id"]), 0)), 999))
		if int(owner.get(int(row["id"]), 0)) == 0 or (n >= best_n if smallest else n <= best_n):
			continue
		for bg: Dictionary in (menu.spawn_picker.generate_backgrounds(ch, int(row["id"]), 0).get("backgrounds", []) as Array):
			var title := String(bg.get("title", ""))
			if String(bg.get("archetype", "")) == "adopt_notable" and (title.ends_with("(Noble)") or title.ends_with("(Official)")):
				best = String(bg["id"])
				best_n = n
				best_town = int(row["id"])
				print("     %s, a realm of %d towns" % [title, n])
				break
	if best == "":
		return false
	menu.spawn_picker.generate_backgrounds(ch, best_town, 0)      # his own town is the one the page shows when he is chosen
	menu.spawn_picker.select_background(0, best)
	var cfg := menu.launch_new_world()
	await _frames(6)
	v = _launcher.active_world as LivingValley
	p.launcher = _launcher
	p.v = v
	if v == null or not bool(cfg.get("ok", false)):
		return false
	v.enable_autosave = false
	await _frames(20)
	_own_way(v)
	await p.survey("arrival")
	return true


## "I know these roads", the button's own call: whoever is shown the valley meets one new thing at a time in his first hour, and the map
## table has no words for him before Marta has welcomed him (ValleyFirstHour). A noble of the realm knows his way.
static func _own_way(lv: LivingValley) -> void:
	var o := lv.get_node_or_null("ValleyOrientation") as ValleyOrientation
	if o != null and o.line() != null and o.line().is_active(lv.local_slot):
		o.choose("skip")


func _page(name: String) -> bool:
	await _close_cards()
	await _table()
	if not _card_ids().has("realm_plots"):
		return false
	await _click("realm_plots")
	if name != "" and _card_ids().has("plots_page:" + name):
		await _click("plots_page:" + name)
	return true


func _crown(seed_val: int) -> void:
	if not await _begin_noble(seed_val):
		_ok("BOOT", "New Journey as a noble boots the valley", false)
		return
	var desk := v.session.plot_desk()
	var st := _plot()
	print("     %s" % str(st))
	var me := desk.person_of(0)
	var mine := (v.session.chronicle.call(&"get_notables", 0) as Array).filter(func(n: Dictionary) -> bool: return int(n.id) == me)
	print("     he is %s: %s; the journey's config %s" % [str(me), str(mine).left(300), str(v.get("local_journey")).left(500)])
	_ok("BOOT", "a noble of the realm, not its ruler", not bool(st.is_ruler) and float(st.standing) >= 2.0, "%.2f" % float(st.standing))
	await _page("")
	await _click("plot_start")
	st = _plot()
	_ok("START", "a plot of his own", bool(st.in_plot) and int(st.leader) == desk.person_of(0))
	_ok("START", "alone he may not take the seat himself", String((v.session.chronicle.call(&"plot_check", desk.person_of(0), 6, 0, 0) as Dictionary).reason) == "standing")
	var tries := 0
	var nights := 0
	var told := {}                                # whoever ran to the ruler: he takes up his save, and lets them be
	await _close_cards()
	await _press(&"quick_save")
	await _frames(4)
	while tries < 45:
		if not bool(_plot().get("in_plot", false)):
			if told.size() > 8:
				break
			await _close_cards()
			await _press(&"quick_load")
			await _frames(30)
			await _flagon("wait_hour")               # another hour, another throw
		if bool((v.session.chronicle.call(&"plot_check", desk.person_of(0), 6, 0, 0) as Dictionary).ok) and float(_plot().strike) >= 0.6:
			break
		if not await _page("court"):
			break
		# The page's own order: the most willing first; whoever would surely tell is let be.
		var pick := ""
		var officers := {}
		for t: Dictionary in v.session.chronicle.call(&"plot_targets", desk.person_of(0), 4, 0):
			if String(t.role) in ["noble", "official", "heir"] or int(t.office) != 0:
				officers[int(t.person)] = true
		for o: Dictionary in desk.options(v.local_slot):
			if String(o.id).begins_with("win_persuade:") and bool(o.enabled) and float(o.get("tell", 1.0)) * (1.0 - float(o.get("accept", 0.0))) < 0.25 and not told.has(String(o.id)) and _card_ids().has("plot_" + String(o.id)):
				var weighs := officers.has(int(String(o.id).get_slice(":", 1)))      # half the court has to swear: its officers first
				if pick == "" or weighs:
					pick = "plot_" + String(o.id)
				if weighs:
					break
		if pick == "" or PlotDesk.abed(_tick()):          # nobody else today, or the court is asleep
			nights += 1
			if nights > 7:
				break
			await _close_cards()
			await _flagon("sleep")
			await _close_cards()
			await _press(&"quick_save")
			await _frames(4)
			continue
		var t0 := _tick()
		await _click(pick)
		await _frames(3)
		tries += 1
		if bool(_plot().get("in_plot", false)):
			await _close_cards()
			await _press(&"quick_save")
			await _frames(4)
		else:
			told[pick.trim_prefix("plot_")] = true
		if tries == 1:
			_ok("COURT", "asking somebody takes an hour, and nobody is asked twice in a day", _tick() - t0 >= 50 and not desk.options(0).any(func(o: Dictionary) -> bool: return bool(o.enabled) and String(o.id).ends_with(pick.get_slice(":", 1))), "%d min" % (_tick() - t0))
	st = _plot()
	print("     after %d approaches: %d sworn, %d of %d at court, strike %.2f" % [tries, int(st.get("members", 0)), int(st.get("officers_in", 0)), int(st.get("officers", 0)), float(st.get("strike", 0.0))])
	_ok("COURT", "the court is his (half of it has sworn, or nobody would stand up for the ruler), and the seat is his to take", bool(st.get("in_plot", false)) and bool((v.session.chronicle.call(&"plot_check", desk.person_of(0), 6, 0, 0) as Dictionary).ok), str(desk.last_result(0).get("text", "")))
	await _close_cards()
	await _save_load()
	_ok("COURT", "F5/F9 keeps the plot", int(_plot().members) == int(st.members))
	await _page("blow")
	var realm := int(st.get("realm", 0))
	var got := await _click("plot_strike")
	if not bool(_plot().get("is_ruler", false)):      # fair odds: the blow may fail. F9, an hour later, once more
		print("     the blow failed (%s): F9" % str(desk.last_result(0).get("text", "")))
		await _close_cards()
		await _press(&"quick_load")
		await _frames(30)
		await _flagon("wait_hour")
		await _page("blow")
		got = await _click("plot_strike")
	st = _plot()
	_ok("BLOW", "the blow holds, and he rules the same realm", got == "plot_strike" and bool(st.get("is_ruler", false)) and int(st.get("realm", 0)) == realm, str(desk.last_result(0).get("notice_text", "")))
	await _close_cards()
	await _flagon("sleep")
	await _close_cards()
	_ok("RULE", "next morning he rules still", bool(_plot().get("is_ruler", false)))
	await _decrees_page()
	var on := Array(_card_ids()).filter(func(id: String) -> bool: return id.begins_with("decree_"))
	_ok("RULE", "the map table offers him what only a ruler may decree: a war", on.any(func(id: String) -> bool: return id.begins_with("decree_declare_war:")), str(on))
	var before := (v.session.chronicle.call(&"get_directives") as Array).size()
	await _click("decree_lower_taxes")
	await _frames(4)
	_ok("RULE", "and one is given", (v.session.chronicle.call(&"get_directives") as Array).size() > before or bool(v.session.directive_desk().last_result(0).get("ok", false)), str(v.session.directive_desk().last_result(0)).left(250))
	await _close_cards()
	await _quit_journey()
