extends SceneTree
## Headless gates for WS4 "a living clock" (docs/slice/ws4-clock/README.md):
##   G1  two in-game days of walking (fixed delta, the sky clock's own `_process`) advance the Chronicle by 2 days;
##   G2  a price on the board changes over that span, and the market follows the board;
##   G3  determinism: the same seed and the same tick give the same `state_hash`, however the minutes were reached
##       (hourly clock steps at 60 fps, at 30 fps, or one `run_to_tick`), and two clock runs agree bit for bit;
##   G4  a new journey starts at 18:00 on its start day (decision Q4) and the sky clock starts there with it;
##   G5  the coupling is clean: no double move of the sky after a snapshot, deeds' own day jumps are left alone,
##       the signals other systems hook fire once per move, Chronicle news reaches the NoticeFeed;
##   G7  an order's minutes are owed once, also when the weather changes before the next step;
##   G6  the player's Worldline page reads the live Chronicle;
##   PERF the main-thread cost of a Chronicle step, of the day rollover and of each refresh job (reported; the
##       33 ms frame gate is a route_perf frame owed to the PC lead).
##
## Run headless TWICE; 0 failures and a bit-identical digest:
##   godot --headless --path game --script res://tests/world/test_living_clock.gd

const _LivingClockT := preload("res://world/clock/living_clock.gd")
const _WorldlineLedgerT := preload("res://ui/worldline_ledger.gd")
const _AtmosphereRigT := preload("res://world/weather/atmosphere_rig.gd")

const FPS60 := 1.0 / 60.0
const FPS30 := 1.0 / 30.0
## 30 real minutes per game day (time.day_length_min default): two days are 3600 real seconds.
const TWO_DAYS_S := 3600.0
## A little over: the last hour step needs its full 60 minutes, and float sums of 1/60 s land a hair short.
const SLACK_S := 2.0
const BOOT := {"preset": "old_empire", "seed": 1, "jump_in_year": 2, "player_slots": [0]}

var _passed := 0
var _failed := 0
var _digest: PackedStringArray = []
var _adv_signals := 0
var _day_signals := 0
var _adv_minutes := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(tag: String, cond: bool, msg: String, token: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, msg])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, msg])
		print("  [FAIL][%s] %s" % [tag, msg])
	_digest.append("%s|%s|%s" % [tag, "1" if cond else "0", token])


func _boot() -> ValleySession:
	var s := ValleySession.new()
	var r := s.boot(BOOT)
	if not bool(r.get("ok", false)):
		printerr("boot failed: %s" % str(r))
		return null
	return s


func _new_rig() -> AtmosphereRig:
	var rig: AtmosphereRig = _AtmosphereRigT.new()
	rig.set_process(false)  # the test moves the clock with a fixed delta
	root.add_child(rig)
	return rig


func _free_node(n: Node) -> void:
	if n == null:
		return
	if n.has_method(&"teardown"):
		n.call(&"teardown")
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	n.free()


## A journey as the valley mounts it: boot, begin_journey (dusk), the rig's first snapshot, then the coupling.
func _journey(start_hour: float = 18.0) -> Dictionary:
	var s := _boot()
	var clock: Node = _LivingClockT.new(s)
	root.add_child(clock)
	clock.set_process(false)
	var bj: Dictionary = clock.call(&"begin_journey", start_hour)
	var rig := _new_rig()
	rig.apply_snapshot(s.sync_weather_to_world("", -1, true), {"apply_shader_globals": false})
	clock.call(&"bind_rig", rig)
	return {"session": s, "clock": clock, "rig": rig, "begin": bj}


func _end(j: Dictionary) -> void:
	_free_node(j.get("clock"))
	_free_node(j.get("rig"))


## Walks `seconds` of real time at a fixed frame delta: the sky clock's frame, then the living clock's frame.
func _walk(j: Dictionary, seconds: float, dt: float) -> int:
	var rig: AtmosphereRig = j["rig"]
	var clock: Node = j["clock"]
	var frames := int(ceil(seconds / dt))
	for _i in frames:
		rig._process(dt)
		clock.call(&"pump")
	clock.call(&"flush_jobs")
	return frames


func _run() -> void:
	print("\n==========================================================================")
	print("LIVING CLOCK -- the Chronicle follows the sky clock (WS4)")
	print("==========================================================================")
	if not ClassDB.class_exists(&"Chronicle"):
		_ok("ENV", false, "Chronicle GDExtension class is not registered")
		_finish()
		return
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	_test_start_hour()
	var res60 := _test_two_days(FPS60)
	_test_determinism(res60)
	_test_coupling()
	_test_order_and_weather()
	_test_worldline_page()

	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("ORPHANS", orphans <= 0, "no orphan nodes left (delta=%d)" % orphans, "o")
	_finish()


# ------------------------------------------------------------------ G4 start hour
func _test_start_hour() -> void:
	print("\n-- G4. A new journey starts at 18:00 on its start day --")
	var j := _journey(18.0)
	var s: ValleySession = j["session"]
	var rig: AtmosphereRig = j["rig"]
	var bj: Dictionary = j["begin"]
	var t := int(s.chronicle.call(&"get_tick"))
	_ok("Q4", bool(bj.get("moved", false)) and posmod(t, 1440) == 1080 and int(bj["from_tick"]) / 1440 == t / 1440,
		"begin_journey moved the fresh Chronicle from minute 0 to 18:00 of the same day (tick %d -> %d, %.1f ms)" % [
			int(bj.get("from_tick", -1)), t, float(bj.get("usec", 0)) / 1000.0], "t=%d" % t)
	_ok("Q4", is_equal_approx(rig.get_hour(), 18.0) and not rig.is_clock_held() and rig.get_time_of_day_label() == "Amber Dusk",
		"the sky clock starts at the snapshot's own hour: %.3f (%s), running" % [rig.get_hour(), rig.get_time_of_day_label()], "h=18")
	var again: Dictionary = j["clock"].call(&"begin_journey", 18.0)
	_ok("Q4", not bool(again.get("moved", true)) and int(s.chronicle.call(&"get_tick")) == t,
		"begin_journey on a Chronicle already past minute 0 (a loaded save) leaves it alone", "idem")
	_end(j)


# ------------------------------------------------------------------ G1 + G2 two days
func _test_two_days(dt: float) -> Dictionary:
	print("\n-- G1/G2. Two in-game days of walking at a fixed %.4f s delta --" % dt)
	var j := _journey(18.0)
	var s: ValleySession = j["session"]
	var rig: AtmosphereRig = j["rig"]
	var clock: Node = j["clock"]
	clock.connect(&"chronicle_advanced", _on_adv)
	clock.connect(&"day_rolled", _on_day)
	_adv_signals = 0
	_day_signals = 0
	_adv_minutes = 0
	var t0 := int(s.chronicle.call(&"get_tick"))
	var date0 := String(s.chronicle.call(&"get_date"))
	var day0 := rig.get_day()
	var hash_prices0 := s.prices_hash()
	var board0 := s.price_board()
	var ev0 := int(s.chronicle.call(&"event_count"))

	var us0 := Time.get_ticks_usec()
	var frames := _walk(j, TWO_DAYS_S + SLACK_S, dt)
	var wall_ms := float(Time.get_ticks_usec() - us0) / 1000.0

	var t1 := int(s.chronicle.call(&"get_tick"))
	var date1 := String(s.chronicle.call(&"get_date"))
	var perf: Dictionary = clock.call(&"perf_report")
	_ok("G1", t1 - t0 == 2 * 1440,
		"%d frames (%.0f s of play) moved the Chronicle tick by exactly 2 days: %d -> %d (+%d), %s -> %s" % [
			frames, TWO_DAYS_S + SLACK_S, t0, t1, t1 - t0, date0, date1], "dt=%d" % (t1 - t0))
	_ok("G1", rig.get_day() - day0 == 2 and int(perf["days_crossed"]) == 2 and _day_signals == 2,
		"the sky rolled over 2 midnights and so did the Chronicle (rig days +%d, clock days %d, day_rolled x%d)" % [
			rig.get_day() - day0, int(perf["days_crossed"]), _day_signals], "days=2")
	var sky_min := int(floor(rig.get_hour() * 60.0 + 0.0001))
	_ok("G1", posmod(t1, 1440) <= sky_min and sky_min - posmod(t1, 1440) < 60 and posmod(t1, 1440) == 1080,
		"Chronicle and sky share the time of day: chronicle %02d:%02d, sky %02d:%02d" % [
			posmod(t1, 1440) / 60, posmod(t1, 1440) % 60, sky_min / 60, sky_min % 60], "align")
	_ok("G1", _adv_signals == 48 and _adv_minutes == 2880 and int(perf["steps"]) == 48,
		"48 hourly steps, one chronicle_advanced each (%d signals, %d minutes)" % [_adv_signals, _adv_minutes], "steps=48")

	var hash_prices1 := s.prices_hash()
	var board1 := s.price_board()
	var changed: PackedStringArray = []
	var g0: Array = board0.get("goods", [])
	var g1: Array = board1.get("goods", [])
	for i in mini(g0.size(), g1.size()):
		var a: Dictionary = g0[i]
		var b: Dictionary = g1[i]
		if absf(float(a["price"]) - float(b["price"])) > 1e-6:
			changed.append("%s %.3f->%.3f" % [String(a["theme_id"]), float(a["price"]), float(b["price"])])
	_ok("G2", hash_prices0 != hash_prices1 and not changed.is_empty(),
		"the price board moved over the two days (%d of %d goods: %s)" % [changed.size(), g1.size(), ", ".join(changed.slice(0, 3))],
		"n=%d" % changed.size())
	var market_ok := true
	# The board's prices, then what the realm's own law does to them (an open market, a guild charter: this world drew one).
	var lawful := ValleySurfaces.new().market
	for r: Dictionary in g1:
		var tid := StringName(String(r["theme_id"]))
		if lawful.price_mult_bp.has(tid):
			lawful.price_mult_bp[tid] = clampi(int(round(float(r["index_ratio"]) * float(ValleySurfaces.BP))), ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
	var law := RealmLawBook.of(s)
	if law != null:
		law.apply_market(lawful)
	for r: Dictionary in g1:
		var gid := StringName(String(r["theme_id"]))
		if s.surfaces.market.price_mult_bp.has(gid):
			var want := int(lawful.price_mult_bp[gid])
			market_ok = market_ok and int(s.surfaces.market.price_mult_bp[gid]) == want
	_ok("G2", market_ok and String(board1["date"]) == date1,
		"the market's buy/sell multipliers follow the new board after the rollover refresh (%s)" % date1, "mkt")

	var ev1 := int(s.chronicle.call(&"event_count"))
	print("  [INFO] %d Chronicle events over two days; %d notices pushed, %d rumours recorded; wall %.0f ms" % [
		ev1 - ev0, int(perf["notices_pushed"]), int(perf["rumours_recorded"]), wall_ms])
	_print_perf(perf)
	var out := {
		"tick": t1,
		"state_hash": String(s.chronicle.call(&"state_hash")),
		"prices_hash": hash_prices1,
		"perf": perf,
	}
	clock.disconnect(&"chronicle_advanced", _on_adv)
	clock.disconnect(&"day_rolled", _on_day)
	_end(j)
	return out


func _on_adv(from_t: int, to_t: int, _days: int) -> void:
	_adv_signals += 1
	_adv_minutes += to_t - from_t


func _on_day(_day_tick: int, _days: int) -> void:
	_day_signals += 1


func _print_perf(perf: Dictionary) -> void:
	var jm: Dictionary = perf["job_max_usec"]
	print("  [PERF] step max %.2f ms (rollover step max %.2f ms, mean %.2f ms); jobs max: ingest %.2f, prices %.2f, quests %.2f, map %.2f, scene %.2f ms; worst clock frame %.2f ms" % [
		float(perf["max_step_usec"]) / 1000.0, float(perf["max_rollover_step_usec"]) / 1000.0, float(perf["mean_step_usec"]) / 1000.0,
		float(jm.get(&"ingest", 0)) / 1000.0, float(jm.get(&"prices", 0)) / 1000.0, float(jm.get(&"quests", 0)) / 1000.0,
		float(jm.get(&"map", 0)) / 1000.0, float(jm.get(&"scene", 0)) / 1000.0,
		float(perf["max_frame_usec"]) / 1000.0])
	if int(perf["max_frame_usec"]) > 33000:
		print("  [PERF-WARN] a clock frame exceeded 33 ms on this machine (headless, shared CPU); see the README")


# ------------------------------------------------------------------ G3 determinism
func _test_determinism(res60: Dictionary) -> void:
	print("\n-- G3. Same seed and same tick give the same hash --")
	var res30 := _test_two_days_quiet(FPS30)
	_ok("G3", int(res30["tick"]) == int(res60["tick"]) and String(res30["state_hash"]) == String(res60["state_hash"]),
		"60 fps and 30 fps walks reach the same tick and the same state_hash (%s)" % String(res60["state_hash"]).left(16),
		String(res60["state_hash"]))
	var s := _boot()
	var bj_clock: Node = _LivingClockT.new(s)
	root.add_child(bj_clock)
	bj_clock.call(&"begin_journey", 18.0)
	s.chronicle.call(&"run_to_tick", int(res60["tick"]))
	s.sync_all()
	_ok("G3", String(s.chronicle.call(&"state_hash")) == String(res60["state_hash"]) and s.prices_hash() == String(res60["prices_hash"]),
		"one run_to_tick to the same tick gives the same state_hash and price board as 48 clock steps", "direct")
	_free_node(bj_clock)
	var plain := _boot()
	var plain2 := _boot()
	_ok("G3", String(plain.chronicle.call(&"state_hash")) == String(plain2.chronicle.call(&"state_hash")),
		"ValleySession.boot() itself is untouched by the clock: two boots hash alike (%s)" % String(plain.chronicle.call(&"state_hash")).left(16),
		String(plain.chronicle.call(&"state_hash")))


func _test_two_days_quiet(dt: float) -> Dictionary:
	var j := _journey(18.0)
	var s: ValleySession = j["session"]
	_walk(j, TWO_DAYS_S + SLACK_S, dt)
	var out := {"tick": int(s.chronicle.call(&"get_tick")), "state_hash": String(s.chronicle.call(&"state_hash"))}
	_end(j)
	return out


# ------------------------------------------------------------------ G5 coupling
func _test_coupling() -> void:
	print("\n-- G5. Clean coupling: snapshots, deeds, signals, news --")
	var j := _journey(18.0)
	var s: ValleySession = j["session"]
	var rig: AtmosphereRig = j["rig"]
	var clock: Node = j["clock"]
	_walk(j, 75.0 * 3.0 + 1.0, FPS60)  # three game hours
	var h_before := rig.get_hour()
	var t_before := int(s.chronicle.call(&"get_tick"))
	rig.apply_snapshot(s.sync_weather_to_world("", -1, true), {"apply_shader_globals": false})
	_ok("G5", absf(rig.get_hour() - h_before) < 1e-6 and posmod(t_before, 1440) == 1260,
		"a weather snapshot after three clock steps does not move the sky again (%.3f -> %.3f)" % [h_before, rig.get_hour()], "ack")
	var deed := s.perform_deed(0, "burn_granary", {"advance_days": 3})
	var t_deed := int(s.chronicle.call(&"get_tick"))
	_walk(j, 76.0, FPS60)
	var perf: Dictionary = clock.call(&"perf_report")
	_ok("G5", bool(deed.get("ok", false)) and int(s.chronicle.call(&"get_tick")) == t_deed + 60 and int(perf["external_jumps"]) == 1,
		"a deed's own 3-day jump is left alone: the clock goes on one hour from it (tick %d -> %d, external jumps %d)" % [
			t_deed, int(s.chronicle.call(&"get_tick")), int(perf["external_jumps"])], "deed")
	var adv: Dictionary = clock.call(&"advance_minutes", 1440)
	clock.call(&"flush_jobs")
	_ok("G5", int(adv["days_crossed"]) == 1 and int(adv["to_tick"]) - int(adv["from_tick"]) == 1440,
		"advance_minutes(1440) (sleep, waiting) moves through the clock and crosses one day", "adv")
	var st := s.notice_feed.to_dict(0)
	var queued := 0
	for k in (st.get("arrival_queues", {}) as Dictionary).keys():
		queued += ((st["arrival_queues"] as Dictionary)[k] as Array).size()
	print("  [INFO] after %d steps: %d notices pushed, %d items waiting in arrival digests, %d toasts" % [
		int(perf["steps"]), int((clock.call(&"perf_report") as Dictionary)["notices_pushed"]), queued, s.notice_feed.get_toasts(0).size()])
	_ok("G5", _LivingClockT.is_settlement_id((3 << 56) | 1) and not _LivingClockT.is_settlement_id((1 << 56) | 1),
		"only settlement-placed events become place news", "sid")
	_end(j)


# ------------------------------------------------------------------ G6 worldline page
## An order runs the Chronicle on by a few minutes and the weather changes before the next step: the sky does not jump, and
## what it has still to live is owed once (test_war_march CLOCK, five minutes apart after the terms). `clock_first`: the
## clock's own read or the weather's snapshot comes first; planted: the sky takes the minutes too.
func _order_and_weather(clock_first: bool, planted: bool) -> float:
	LivingClock.planted_sky_jumps = planted
	var j := _journey()
	var s: ValleySession = j["session"]
	var clock: LivingClock = j["clock"]
	var rig: AtmosphereRig = j["rig"]
	_walk(j, 5.0, FPS60)
	var t0 := int(s.chronicle.call(&"get_tick"))
	for i in range(1, 62):                        # as DirectiveDesk runs it on: to the first minute the Chronicle takes a step at
		s.chronicle.call(&"run_to_tick", t0 + i)
		if int(s.chronicle.call(&"get_tick")) > t0:
			break
	_order_moved = int(s.chronicle.call(&"get_tick")) - t0
	if clock_first:
		clock.pump()
	else:
		clock.take_external()                     # LivingValley.apply_live_weather_to_scene does this before its snapshot
	rig.apply_snapshot(s.sync_weather_to_world("", -1, true), {"apply_shader_globals": false})
	clock.pump()
	var apart := rig.get_hour() * 60.0 - float(posmod(int(s.chronicle.call(&"get_tick")), 1440)) - clock.pending_minutes()
	_end(j)
	LivingClock.planted_sky_jumps = false
	return apart


## A deed is taken at the minute it comes in, off the hour; then the clock walks on for three hours.
func _order_and_hours(planted: bool) -> float:
	LivingClock.planted_whole_hours = planted
	var j := _journey()
	var s: ValleySession = j["session"]
	var clock: LivingClock = j["clock"]
	var rig: AtmosphereRig = j["rig"]
	_walk(j, 5.0, FPS60)
	var t0 := int(s.chronicle.call(&"get_tick"))
	s.chronicle.call(&"run_to_tick", t0 + 6)             # no step lies there: it still tells t0
	s.perform_deed(0, "burn_granary", {"advance_days": 0})
	for i in range(7, 62):
		s.chronicle.call(&"run_to_tick", t0 + i)
		if int(s.chronicle.call(&"get_tick")) > t0:
			break
	_order_moved = int(s.chronicle.call(&"get_tick")) - t0
	_walk(j, 75.0 * 3.0 + 40.0, FPS60)
	var apart := fposmod(rig.get_hour() * 60.0 - float(posmod(int(s.chronicle.call(&"get_tick")), 1440)) - clock.pending_minutes() + 720.0, 1440.0) - 720.0
	_end(j)
	LivingClock.planted_whole_hours = false
	return apart


var _order_moved := 0

func _test_order_and_weather() -> void:
	for first: bool in [true, false]:
		var a := _order_and_weather(first, false)
		_ok("G7", _order_moved > 0 and absf(a) < 0.01, "an order's %d minutes are owed once, the %s read first (%.2f min apart)" % [_order_moved, "clock" if first else "weather", a])
	var o := _order_and_hours(false)
	_ok("G7", posmod(_order_moved, 60) != 0 and absf(o) < 1.01, "three hours after an order that left the Chronicle off the hour (%d min) the two are one clock (%.2f min apart)" % [_order_moved, o])
	var o2 := _order_and_hours(true)
	_ok("G7", absf(o2) > 1.5, "planted: a step booked as the whole hour asked for, and the row sees it (%.2f min apart)" % o2)
	var p := _order_and_weather(true, true)
	_ok("G7", _order_moved > 0 and absf(p - _order_moved) < 0.01, "planted: the sky takes them too, and the row sees it (%.2f min apart)" % p)


func _test_worldline_page() -> void:
	print("\n-- G6. The player's Worldline reads the live Chronicle --")
	var s := _boot()
	var empty := _WorldlineLedgerT.build_live_report(s, 0)
	_ok("G6", bool(empty["ok"]) and (empty["deeds"] as Array).is_empty() and _WorldlineLedgerT.export_plain_text(empty) == _WorldlineLedgerT.empty_line(),
		"with no deeds the page says so in the player's words", "empty")
	s.perform_deed(0, "burn_granary", {"advance_days": 3})
	var rep := _WorldlineLedgerT.build_live_report(s, 0)
	var txt := _WorldlineLedgerT.export_plain_text(rep)
	_ok("G6", bool(rep["ok"]) and (rep["deeds"] as Array).size() == 1 and txt.contains("You put the granary to the torch"),
		"after a deed the page lists it and %d traced events (scanned %d, %.1f ms)" % [
			(rep["events"] as Array).size(), int(rep["scanned"]), float(rep["build_usec"]) / 1000.0], "n=%d" % (rep["events"] as Array).size())
	var other := _WorldlineLedgerT.build_live_report(s, 1)
	_ok("G6", (other["deeds"] as Array).is_empty(), "another player_slot's page does not show slot 0's deed", "slot")
	var page: Control = _WorldlineLedgerT.new()
	root.add_child(page)
	page.call(&"display_report", rep)
	_ok("G6", page.get_child_count() > 0, "the page builds its controls", "ui")
	_free_node(page)


func _finish() -> void:
	var digest := "|".join(_digest).sha256_text()
	print("\n==========================================================================")
	print("LIVING CLOCK: %d passed, %d failed" % [_passed, _failed])
	print("DIGEST: %s" % digest)
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)
