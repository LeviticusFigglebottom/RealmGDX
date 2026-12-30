extends SceneTree
## No page is built under the player's hand: the journal, the pack and the map stand ready when the loading card lifts,
## the other seven are built behind play, a piece at a time.
##   PA1  after the arrival, before any key, the three are built and none of the seven
##   PA2  behind play never two pieces in one frame, and in the end all ten stand
##   PA4  the journal's chronicle tab has its book ready, and reads it anew after a new day
##   PA3  the builder then sleeps, and the open window still wakes
##   PA5  while the loading card waits for the ground, each frame builds one piece of what is left
## The planted fault (`-- --planted`): the builder asleep, as it was while the window was closed. PA1, PA2 and PA5 must fail.
##   godot --headless --path game --script res://tests/ui/test_pages_ahead.gd [-- --planted]   (exit = failures)

const U := preload("res://people/tests/t_util.gd")

var u: Object


func _initialize() -> void:
	PlayerScreensHost.planted_asleep = OS.get_cmdline_user_args().has("--planted")
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _pieces(host: PlayerScreensHost) -> int:
	return (host.get(&"_screens") as Dictionary).size() * 2 + (host.get(&"_pre_made") as Dictionary).size()


func _go() -> void:
	u = U.new("pages_ahead")
	var tmp := OS.get_user_data_dir().path_join("pages_ahead")
	for d: String in ["saves", "prefs"]:
		DirAccess.make_dir_recursive_absolute(tmp.path_join(d))
	var launcher := (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp.path_join("saves")
	launcher.prefs_dir = tmp.path_join("prefs")
	root.add_child(launcher)
	await _frames(3)
	var menu := launcher.menu_node
	menu.ensure_initialized()
	menu.set_world_seed(9)
	menu.select_experience("guided")
	menu.prepare_spawn_picker()
	var t0 := Time.get_ticks_msec()
	menu.launch_new_world()
	var t1 := Time.get_ticks_msec()
	await _frames(20)
	var v := launcher.active_world as LivingValley
	u.check(v != null, "PA0: a guided journey stands in the valley")
	if v == null:
		quit(u.finish())
		return
	var host: PlayerScreensHost = v.hud_orchestrator.screens_host
	var first := PlayerScreensHost.PREBUILD_FIRST
	var late := PlayerScreensHost.PREBUILD_ORDER.filter(func(s: StringName) -> bool: return not s in first)
	print("      the journey was made in %d ms; pages: %s" % [t1 - t0, host.page_build_ms])
	print("      its phases, ms: %s" % v.ready_timings)
	u.check(first.all(func(s: StringName) -> bool: return host.is_screen_built(s)), "PA1: journal, pack and map stand before the first key", (host.get(&"_screens") as Dictionary).keys())
	u.check(not late.any(func(s: StringName) -> bool: return host.is_screen_built(s)), "PA1: with no card, the seven others wait until he has stood in the world a while")

	for s: StringName in first:
		var t := Time.get_ticks_usec()
		host.open_screen(s)
		var first_ms := (Time.get_ticks_usec() - t) / 1000.0
		await _frames(2)
		host.close()
		await _frames(2)
		t = Time.get_ticks_usec()
		host.open_screen(s)
		print("      %s: first opening %.1f ms, second %.1f ms" % [s, first_ms, (Time.get_ticks_usec() - t) / 1000.0])
		await _frames(2)
		host.close()
		await _frames(2)

	# The clock is moved on, the frames are real: each step is one frame's work.
	var before := _pieces(host)
	var most := 0
	for _i in 4:
		host.set(&"_pb_left", minf(float(host.get(&"_pb_left")), 0.0))
		await process_frame
		most = maxi(most, _pieces(host) - before)
		before = _pieces(host)
		if bool(host.get(&"_pb_done")):
			break
	# PA5: the card is up again and its ground does not stand yet, so it waits, frame by frame.
	var at_card := before
	var most_card := 0
	host.set(&"_pb_left", 0.0)          # due behind play in the same frame
	launcher.call(&"_page_behind_card")
	most_card = _pieces(host) - before
	await process_frame
	most_card = maxi(most_card, _pieces(host) - before)
	before = _pieces(host)
	for _i in 2:
		launcher.call(&"_page_behind_card")
		await process_frame
		most_card = maxi(most_card, _pieces(host) - before)
		before = _pieces(host)
	u.check(most_card == 1 and before == at_card + 3, "PA5: a frame of the card's wait builds one piece, never two", [most_card, before - at_card])
	for _i in 400:
		host.set(&"_pb_left", minf(float(host.get(&"_pb_left")), 0.0))
		await process_frame
		most = maxi(most, _pieces(host) - before)
		before = _pieces(host)
		if bool(host.get(&"_pb_done")):
			break
	u.check(most == 1, "PA2: one piece a frame, never two", most)
	u.check(PlayerScreensHost.PREBUILD_ORDER.all(func(s: StringName) -> bool: return host.is_screen_built(s)), "PA2: in the end all ten stand", (host.get(&"_screens") as Dictionary).size())
	await _frames(3)
	var asleep := not host.is_processing()
	host.open_screen(&"map")
	var awake := host.is_processing()
	host.close()
	u.check(asleep and awake and not host.is_processing(), "PA3: then it sleeps with the window closed, and wakes with it", [asleep, awake])
	# PA4
	var js := host.journal_screen
	var read := js.books_read
	host.open_screen(&"journal")
	await _frames(2)
	var t2 := Time.get_ticks_usec()
	js.select_tab(&"chronicle")
	print("      the journal's chronicle tab, first press: %.1f ms" % ((Time.get_ticks_usec() - t2) / 1000.0))
	u.check(js.books_read == read and read > 0, "PA4: the chronicle tab finds its book ready", [read, js.books_read])
	js.select_tab(&"active")
	v.session.chronicle.call(&"advance_days", 1)
	await _frames(3)
	js.refresh()
	js.select_tab(&"chronicle")
	var fresh: Dictionary = ChronicleBook.build_book_data(v.session.chronicle, int(js.get(&"_settlement_id")), 0, null)
	u.check(js.books_read == read + 1 and int(js.get_chronicle_summary()["annals_count"]) == (fresh["chapters"]["annals"] as Array).size()
		and str(js.get_chronicle_summary()["recent_annals"]) == str((fresh["chapters"]["annals"] as Array).slice(0, 4)), "PA4: a new day, and the book is read anew", [read, js.books_read])
	host.close()
	launcher.queue_free()
	await _frames(4)
	quit(u.finish())
