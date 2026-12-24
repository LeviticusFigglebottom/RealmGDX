extends SceneTree
## Cloud PR gate: a hundred years before a journey, and the watched history that runs.
##   YR01 an untouched New Journey opens after 100 years; a world card's own years stand; 0 to 300 can still be chosen
##   YR02 The Old Empire is still one vast realm on arrival; planted fault: the same world without the promise is not
##   WC01 the clock gives the same history at every speed, frame rate and budget as the +1 year button; planted fault: a
##        day short is another history
##   WC02 by clicks: "Time: Stopped" starts it, the date and the days move, the speed button turns, stopping stops it
##   WC03 "Begin Here" stops the clock and the journey begins on that very day, not days before the next holiday
##   HL01 five headlines on the loading card, each a real event of this world's log, oldest first; two seeds differ;
##        planted fault: a headline of another world is not in this one's log
##   HL02 the card shows them one after another, and only on a journey that has them
##
##   godot --headless --path game --script res://tests/pr/test_watch_and_century.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const JK := preload("res://core/journey_knobs.gd")
const JourneyStart := preload("res://scenes/valley/journey_start.gd")
const HL := preload("res://scenes/menu/history_headlines.gd")
const DAY := 1440


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _living(over := {}) -> Dictionary:
	var d := {"politics.model": "living", "economy.model": "living"}
	d.merge(over)
	return d


func _world(preset: String, sd: int, over := {}) -> M6WatchMode:
	var w := M6WatchMode.new()
	var r := w.start_world(preset, sd, _living(over))
	if not bool(r["ok"]):
		print("  world refused: ", r)
	return w


func _top_share(w: M6WatchMode) -> float:
	var held := {}
	var all := 0
	for s: Dictionary in w.ch.get_settlements():
		if int(s.get("owner", 0)) != 0 and int(s.get("population", 0)) > 0:
			held[int(s["owner"])] = int(held.get(int(s["owner"]), 0)) + 1
			all += 1
	return float(held.values().max()) / float(maxi(1, all)) if not held.is_empty() else 0.0


func _true_there(rows: Array, ch: Object) -> bool:
	var log := {}
	for e: Dictionary in ch.call(&"events_since", 0, 0.0, false):
		log[int(e["id"])] = e
	return rows.all(func(h: Dictionary) -> bool:
		var e: Dictionary = log.get(int(h["id"]), {})
		return not e.is_empty() and int(e["tick"]) == int(h["tick"]) and String(e["text"]) != "" and HL._line(e) == String(h["text"]))


func _in_order(rows: Array) -> bool:
	for i in range(1, rows.size()):
		if int(rows[i]["tick"]) < int(rows[i - 1]["tick"]):
			return false
	return true


func _click(b: Button) -> void:
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed
	b.pressed.emit()


func _go() -> void:
	await process_frame
	var u = U.new("watch_and_century")
	var sc := M6SchemaConfig.new()
	sc.load_all()
	var years := {}
	for p: String in ["old_empire", "daggerfall_classic", "shattered_provinces", "frontier_colonies"]:
		sc.apply_preset(p)
		years[p] = JK.prologue_years(sc)
	sc.apply_preset("old_empire")
	sc.set_knob("history.epoch_years", 5)
	var five := JK.prologue_years(sc)
	u.check(years == {"old_empire": 100, "daggerfall_classic": 100, "shattered_provinces": 80, "frontier_colonies": 40} and five == 5,
		"YR01 a hundred years by default, a world's own years, and the player's", [years, five])

	var shares := []
	for sd: int in [2, 10, 11]:
		var w := _world("old_empire", sd)
		w.step_years(100)
		shares.append(snappedf(_top_share(w), 0.01))
	u.check(shares.min() >= 0.6, "YR02 the one vast realm stands when he arrives", shares)
	var no := _world("old_empire", 10, {"politics.max_realm_share": 0.7})
	no.step_years(100)
	u.check(_top_share(no) < 0.5, "YR02 planted fault: a world not made of one vast realm has none by then", _top_share(no))

	# --- headlines
	var told := {}
	var worlds := {}
	for sd: int in [10, 11]:
		var w := _world("old_empire", sd)
		w.step_years(100)
		worlds[sd] = w
		var t := Time.get_ticks_usec()
		told[sd] = HL.pick(w.ch)
		print("headlines of seed %d (%.0f ms):" % [sd, (Time.get_ticks_usec() - t) / 1000.0])
		for l: String in HL.lines(w.ch):
			print("   ", l)
	u.check([10, 11].all(func(sd: int) -> bool: return (told[sd] as Array).size() == 5 and _true_there(told[sd], worlds[sd].ch) and _in_order(told[sd])),
		"HL01 five true headlines, oldest first")
	u.check(told[10].map(func(h: Dictionary) -> String: return h["text"]) != told[11].map(func(h: Dictionary) -> String: return h["text"]), "HL01 two seeds tell of different years")
	var raw := RegEx.create_from_string("[()\\[\\]/]|\\b1 settlements|\\bkind \\d")
	u.check([10, 11].all(func(sd: int) -> bool: return (told[sd] as Array).all(func(h: Dictionary) -> bool: return raw.search(String(h["text"])) == null and String(h["text"]).ends_with("."))),
		"HL01 said in words, not in the log's shorthand", told)
	u.check(not _true_there(told[10], worlds[11].ch), "HL01 planted fault: another world's headlines are not in this log")
	var veil := LoadingVeil.new()
	root.add_child(veil)
	veil.raise("Belorgard", "", "A new journey")
	var bare := veil.headline_now()
	var ls := HL.lines(worlds[10].ch)
	veil.set_headlines(ls)
	var seen := []
	for i in 5:
		veil._show_headline(LoadingVeil.HEADLINE_MS * (float(i) + 0.5))
		seen.append(veil.headline_now())
	veil.raise("The Flagon")
	u.check(bare == "" and seen == Array(ls) and veil.headline_now() == "", "HL02 they pass one after another, and the next card has none", [bare, seen.size(), veil.headline_now()])
	veil.queue_free()

	# --- the clock
	var want := _world("shattered_provinces", 4)
	want.step_years(2)
	var goal := int(want.ch.get_tick())
	var hashes := []
	for way: Array in [[1, 0.9, 6.0], [30, 0.016, 6.0], [360, 0.05, 0.001], [0, 0.016, 2.0]]:
		var w := _world("shattered_provinces", 4)
		w.speed_days = int(way[0])
		u.check(w.run_clock(1.0) == 0, "WC01 a stopped clock lives nothing")
		w.set_paused(false)
		var frames := 0
		while int(w.ch.get_tick()) < goal and frames < 100000:
			var left := (goal - int(w.ch.get_tick())) / DAY
			if left <= 400 and w.speed_days != 1:
				w.speed_days = 1               # the last stretch slowly, to stop on the very day
			w.run_clock(float(way[1]) if left > 400 else 1.0, float(way[2]))
			frames += 1
		hashes.append(String(w.ch.state_hash()) == String(want.ch.state_hash()) and int(w.ch.get_tick()) == goal)
	u.check(hashes == [true, true, true, true], "WC01 the same history whatever the speed, the frames and the budget", hashes)
	var short := _world("shattered_provinces", 4)
	short.step_days(719)
	u.check(String(short.ch.state_hash()) != String(want.ch.state_hash()), "WC01 planted fault: a day short is another history")

	# --- by clicks
	var menu: MainMenu = load("res://scenes/menu/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.start_new_game_flow(1)
	menu.select_preset("frontier_colonies")
	menu.schema_config.active_seed = 4
	menu.set_wizard_step(MainMenu.STEP_HISTORY)
	await process_frame
	var h: Dictionary = menu.watch_ui_handle
	var wm: M6WatchMode = menu.watch_mode
	var t0 := int(wm.ch.get_tick())
	var opened := t0 / (360 * DAY)
	for _i in 10:
		await process_frame
	var still := int(wm.ch.get_tick()) == t0
	_click(h["pause_btn"])
	for _i in 200:
		await process_frame
		if int(wm.ch.get_tick()) >= t0 + 3 * DAY:
			break
	var ran := (int(wm.ch.get_tick()) - t0) / DAY
	var said: String = (h["year_label"] as Label).text
	var speed_before: String = (h["speed_btn"] as Button).text
	_click(h["speed_btn"])
	_click(h["speed_btn"])
	var speed_after: String = (h["speed_btn"] as Button).text
	for _i in 60:
		await process_frame
	var clock: Node = (h["root"] as Control).get_node("WatchClock")
	print("watched %d days, longest frame of the clock %.1f ms, head '%s'" % [int(clock.get("days")), float(clock.get("longest_ms")), (h["year_label"] as Label).text])
	_click(h["pause_btn"])
	var t1 := int(wm.ch.get_tick())
	for _i in 20:
		await process_frame
	u.check(still and ran >= 3 and said.contains(", ") and speed_before == "A month a second" and speed_after == "As fast as it goes",
		"WC02 the button starts the clock, the date moves and the speed turns", [still, ran, said, speed_before, speed_after])
	u.check(int(wm.ch.get_tick()) == t1 and t1 > t0 + ran * DAY and (h["pause_btn"] as Button).text == "Time: Stopped", "WC02 stopping stops it, on a whole day", [(t1 - t0) / DAY, t1 % DAY])
	# --- Begin Here, with time still running
	_click(h["pause_btn"])
	await process_frame
	_click(h["jump_btn"])
	await process_frame
	var here := int(menu.watch_mode.ch.get_tick())
	u.check(menu.watch_mode.paused and menu.current_wizard_step == MainMenu.STEP_ORIGIN, "WC03 Begin Here stops the clock and asks where", [menu.watch_mode.paused, menu.current_wizard_step])
	var got: Array = []
	menu.start_world.connect(func(c: Dictionary) -> void: got.append(c))
	menu.launch_new_world()
	var ov: Dictionary = (got[0] as Dictionary)["overrides"] if not got.is_empty() else {}
	var near := int(ov.get("start.near_holiday_days", -1))
	var on := JourneyStart.opening_start(here, "hearthfolk", near if near >= 0 else 2)
	u.check(not got.is_empty() and near == 0 and int(on["day"]) == here / DAY and int(((got[0] as Dictionary)["chronicle"] as Object).call(&"get_tick")) / DAY == here / DAY,
		"WC03 the journey begins on the very day he stopped the years", [near, on.get("day"), here / DAY])
	var usual := JourneyStart.opening_start(here, "hearthfolk", 2)
	print("without it the journey would begin %d days later" % (int(usual["day"]) - here / DAY))
	menu.queue_free()
	await process_frame
	quit(u.finish())
