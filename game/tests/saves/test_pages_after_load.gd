extends SceneTree
## Pages of the player screens opened for the first time late in a sitting: New Journey, two journeys to other hamlets, F5,
## a third, F9, and only then each of the ten pages. A page not opened yet keeps the newest call of each kind
## (PlayerScreensHost._defer); it must show what a page shows that was there all along.
##   PG1  the third journey and F9 are done; no page but the one the scene builds is built
##   PG2  every page's words on its first opening are those it has when it is bound again, open (the direct way)
##   PG3  every page that knows the Chronicle knows today's (the loaded one), and the settlement is today's
##   PG4  the market: today's place and today's stock; the Buy button buys (coin and stock move, once)
##   PG5  every button on show has somebody listening
##   PG6  planted: the market page bound to another hamlet's slate is told apart by PG2's and PG4's comparisons
##   PG7  the ground dries and turns to mud with no new day and no journey between: the map's words of the ways are those of
##        the hour it is opened in; planted: without MapScreen.way_source they stay those of the last filling
##   godot --headless --path game --script res://tests/saves/test_pages_after_load.gd   (exit = failures)
const LIB := preload("res://tests/saves/save_memory_lib.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	checks += 1
	failures += int(not cond)
	print("%s %s" % ["ok  " if cond else "FAIL", what])


func _words(n: Node, out: PackedStringArray) -> PackedStringArray:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return out
	if n is Label:
		out.append((n as Label).text)
	elif n is RichTextLabel:
		out.append((n as RichTextLabel).get_parsed_text())
	elif n is Button:
		out.append("[" + (n as Button).text + "]")
	for c: Node in n.get_children():
		_words(c, out)
	return out


func _buttons(n: Node, out: Array) -> Array:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return out
	if n is BaseButton and not (n as BaseButton).disabled:
		out.append(n)
	for c: Node in n.get_children():
		_buttons(c, out)
	return out


func _show(host: PlayerScreensHost, sid: StringName, p: Object) -> PackedStringArray:
	host.open_screen(sid)
	await p.frames(6)
	return _words(host.get_screen(sid), PackedStringArray())


func _heard(host: PlayerScreensHost) -> Array:
	return (host.get_screen(&"journal").call(&"get_rumour_notice_items") as Array).map(func(r: Dictionary) -> String:
		return "%s | %s | %s" % [r.get("source", ""), r.get("title", ""), String(r.get("text", "")).left(90)])


## What the map says of the ways out of here, opened while the ground is dry and again while it is deep in mud.
func _ways_told(v: LivingValley, host: PlayerScreensHost, p: Object) -> Array[String]:
	var ws := v.session.weather_sim
	var out: Array[String] = []
	for soak: int in [0, 10000]:
		ws.ground_soak_bps = soak
		await _show(host, &"map", p)
		var said := ""
		for s: Dictionary in (host.get_screen(&"map") as MapScreen).get_sites():
			said += String(s.get("way", ""))
		out.append(said)
		host.close()
		await p.frames(2)
	return out


func _ways(v: LivingValley, host: PlayerScreensHost, p: Object) -> void:
	var ws := v.session.weather_sim
	var kept := [ws.ground_soak_bps, ws.ground_ice_bps, ws.ground_snow_bps, ws.ground_pass_bps]
	ws.ground_ice_bps = 0
	ws.ground_snow_bps = 0
	ws.ground_pass_bps = 0
	host.close()
	var told: Array[String] = await _ways_told(v, host, p)
	var page := host.get_screen(&"map") as MapScreen
	var asks := page.way_source
	page.way_source = Callable()
	var old: Array[String] = await _ways_told(v, host, p)
	page.way_source = asks
	ws.ground_soak_bps = kept[0]
	ws.ground_ice_bps = kept[1]
	ws.ground_snow_bps = kept[2]
	ws.ground_pass_bps = kept[3]
	_ok(told[0] == "" and told[1] != "", "PG7 the map's words of the ways are those of the hour: dry '%s', then in mud '%s'" % [told[0].left(80), told[1].left(80)])
	_ok(old[0] == old[1], "PG7 planted: filled once and not asked again, they stay as they were: '%s', '%s'" % [old[0].left(60), old[1].left(60)])


func _run() -> void:
	var p := LIB.new(self)
	if not await p.boot(OS.get_user_data_dir().path_join("pages_%d" % OS.get_process_id()), 11, true):
		_ok(false, "PG1 New Journey reaches the valley")
		quit(1)
		return
	var v: LivingValley = p.v
	var start := v.session.active_settlement_id
	v.action_cycle_hamlet()
	await p.frames(20)
	v.action_cycle_hamlet()
	await p.frames(20)
	var here := v.session.active_settlement_id
	var saved := bool(v.action_quick_save(true).get("ok", false))
	v.action_cycle_hamlet()
	await p.frames(20)
	var third := v.session.active_settlement_id
	var other_slate: Dictionary = ValleyEconomyBinding.of(v).market_state().duplicate(true)
	var loaded := bool(v.action_quick_load(true).get("ok", false))
	await p.frames(30)
	var host: PlayerScreensHost = v.hud_orchestrator.screens_host
	var built := (host._screens as Dictionary).size()
	var prebuilt_cap := PlayerScreensHost.PREBUILD_FIRST.size()
	_ok(saved and loaded and here != start and third != here and v.session.active_settlement_id == here and built <= prebuilt_cap,
		"PG1 three journeys (%d, %d, %d) and one F9 back to %d; pages built so far: %d (cap %d)" % [start, here, third, v.session.active_settlement_id, built, prebuilt_cap])
	# A line that waits for its turn on the screen is not in the journal yet (NoticeFeed: one toast in so many seconds). The
	# run hurried, the refugees of the first morning still waited at the first look and were told at the second: all out first.
	var feed: NoticeFeed = v.session.notice_feed
	var at := 0
	for _i in 200:
		if feed.get_pending_toasts(v.local_slot).is_empty():
			break
		at = maxi(at, int((feed.get_pending_toasts(v.local_slot)[0] as Dictionary)["first_ms"])) + feed.toast_min_interval_ms
		feed.flush_pending_toasts(v.local_slot, at)
	_ok(feed.get_pending_toasts(v.local_slot).is_empty(), "PG2 no line of the HUD waits for its turn while the pages are compared")
	# The same minute for both looks: the world stands still, not only its clock. He stood in the rain between the two, and the
	# character page rightly said the second time that he is soaked. The pages themselves live on.
	v.process_mode = Node.PROCESS_MODE_DISABLED
	v.hud_orchestrator.process_mode = Node.PROCESS_MODE_ALWAYS
	# --- each page's first opening, then the same page bound again while it is there
	var first := {}
	var heard: Array = []                       # the journal's lines at the first look, to name the one that came between
	for sid: StringName in PlayerScreensHost.SCREEN_ORDER:
		first[sid] = await _show(host, sid, p)
		if sid == &"journal":
			heard = _heard(host)
	host.close()
	await p.frames(4)
	v._bind_hud_orchestrator()
	v._refresh_orchestrator_context()
	await p.frames(4)
	var differ: Array = []
	for sid: StringName in PlayerScreensHost.SCREEN_ORDER:
		var again := await _show(host, sid, p)
		if again != first[sid]:
			var why := "%d words, then %d" % [(first[sid] as PackedStringArray).size(), again.size()]
			for i in mini(again.size(), (first[sid] as PackedStringArray).size()):
				if again[i] != first[sid][i]:
					why = "'%s' then '%s'" % [first[sid][i].left(80), again[i].left(80)]
					break
			if sid == &"journal":
				why += "; came between: %s" % str(_heard(host).filter(func(t: String) -> bool: return not heard.has(t)))
			differ.append("%s: %s" % [sid, why])
	_ok(differ.is_empty() and first.size() == 10, "PG2 %d pages read the same on their first opening as bound anew %s" % [first.size(), str(differ)])
	await _ways(v, host, p)
	v.hud_orchestrator.process_mode = Node.PROCESS_MODE_INHERIT
	v.process_mode = Node.PROCESS_MODE_INHERIT
	if v.living_clock != null:
		v.living_clock.set_process(false)
	# --- whose world they show
	var wrong: Array = []
	var know := 0
	for sid: StringName in PlayerScreensHost.SCREEN_ORDER:
		var pg := host.get_screen(sid)
		if "_chronicle" in pg:
			know += 1
			if pg.get(&"_chronicle") != v.session.chronicle:
				wrong.append(sid)
	var place := v.session.settlement_name(here)
	var ms := host.get_screen(&"market") as MarketScreen
	_ok(know >= 4 and wrong.is_empty(), "PG3 %d pages know the Chronicle, all of them the loaded one %s" % [know, str(wrong)])
	# --- the market
	await _show(host, &"market", p)
	var slate := String(ms.call(&"page_title"))                # the window's title bar
	var listening: Array = []
	var n_buttons := 0
	for sid: StringName in PlayerScreensHost.SCREEN_ORDER:
		await _show(host, sid, p)
		for b: BaseButton in _buttons(host.get_screen(sid), []):
			n_buttons += 1
			if b.pressed.get_connections().is_empty() and b.toggled.get_connections().is_empty() and b.gui_input.get_connections().is_empty() \
					and (not (b is OptionButton) or (b as OptionButton).item_selected.get_connections().is_empty()) \
					and b.button_down.get_connections().is_empty() and (b.button_group == null or b.button_group.pressed.get_connections().is_empty()):
				listening.append("%s/%s" % [sid, b.name])
	await _show(host, &"market", p)
	var stock: Dictionary = v.session.surfaces.market["stock"]
	var slot := v.local_slot
	var coin0 := v.session.surfaces.coin_of(slot)
	var stock0 := stock.duplicate()
	var buy := ms.find_child("ConfirmBuyButton", true, false) as Button
	var could := buy != null                          # the row is drawn anew after a trade: the button is gone then
	if could:
		buy.pressed.emit()
		await p.frames(6)
	var coin1 := v.session.surfaces.coin_of(slot)
	var sold := 0
	for g: Variant in stock0:
		sold += int(stock0[g]) - int(stock.get(g, 0))
	if not slate.contains(place):
		print("  the title: %s" % slate)
	_ok(slate.contains(place) and could and coin1 < coin0 and sold >= 1, "PG4 the slate is %s's; Buy: coin %d to %d, %d off the stock" % [place, coin0, coin1, sold])
	_ok(n_buttons > 20 and listening.is_empty(), "PG5 %d buttons on show, nobody listens to %s" % [n_buttons, str(listening)])
	# --- planted
	ms.bind(slot, ValleyEconomyBinding.of(v).ledger(), other_slate, v.session.chronicle, v.session.notice_feed, v.session.game_session.bus, 0, "hearthfolk", false, false)
	var bad := await _show(host, &"market", p)
	_ok(bad != first[&"market"] and not String(ms.call(&"page_title")).contains(place), "PG6 planted: another hamlet's slate on the page is told apart")
	print("PAGES AFTER LOAD: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(failures)
