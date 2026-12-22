extends SceneTree
## Lane N clock (docs/cloud/n/reach/clock.md): one day is one day, whichever way the valley's time moves.
## In the real Living Valley scene, counts the Chronicle's days (tick / 1440), the LivingClock's days (its
## day_rolled signal: what LivelihoodsSession.advance_slot_day, ValleyHomestead's builders and the P5 day are fed)
## and the valley's livelihood day (LivelihoodsSession.current_day, set from the Chronicle by ValleyLand) for:
##   WALK    the sky running across midnight (23:00 + 75 s of play): +1 / +1 / +1, the Chronicle 60 minutes on
##   REST22  the Flagon's rest (LivingValley.action_rest_tavern) from 22:00: wake at first light (07:00) the next day, +1 each
##   REST02  the Flagon's rest from 02:00: wake at first light (07:00) the same day, +0 each
##   LAND    ValleyLand.pass_time across midnight (work, the homestead's hours): +1 each
##   TRAVEL  ValleySession.travel_to_settlement: the Chronicle moves the trip's days once, the world sims the same
##   PLANT   planted fault: a day_rolled handler that runs the Chronicle again (the old
##           `m13_session.advance_ticks(days * 1440, chronicle)` in ValleySession.advance_world_days) is caught
##   CLEAN   0 orphan nodes at teardown
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_clock_days.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0
var _tmp_dirs: Array[String] = []
var _clock_days := 0
var _sc: Node = null
var _session: ValleySession = null
var _clock: LivingClock = null
var _rig: AtmosphereRig = null
var _plant := false


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _tmp(tag: String) -> String:
	var d := OS.get_user_data_dir().path_join("test_n_clock_days_" + tag)
	DirAccess.make_dir_recursive_absolute(d)
	_tmp_dirs.append(d)
	return d


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var item := d.get_next()
	while item != "":
		if item != "." and item != "..":
			var full := path.path_join(item)
			if d.current_is_dir():
				_rm(full)
			else:
				DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _tick() -> int:
	return int(_session.chronicle.call(&"get_tick"))


func _on_day_rolled(_day_start: int, days: int) -> void:
	_clock_days += days
	if _plant:  # the planted fault: the old M13 hook ran the Chronicle another day per rollover
		_session.chronicle.call(&"run_to_tick", _tick() + days * 1440)


## The counts now: Chronicle day, LivingClock days so far, the livelihood day, the minute of the day.
func _snap() -> Dictionary:
	_clock.flush_jobs()
	var t := _tick()
	return {"chron": t / 1440, "clock": _clock_days, "liv": int(_session.livelihoods.current_day) if _session.livelihoods != null else -1,
		"tick": t, "min": posmod(t, 1440), "hour": _rig.get_hour()}


static func _delta(a: Dictionary, b: Dictionary) -> Dictionary:
	return {"chron": int(b["chron"]) - int(a["chron"]), "clock": int(b["clock"]) - int(a["clock"]),
		"liv": int(b["liv"]) - int(a["liv"]), "ticks": int(b["tick"]) - int(a["tick"])}


static func _fmt(d: Dictionary, b: Dictionary) -> String:
	return "Chronicle +%d d (+%d min), LivingClock +%d d, livelihood day +%d; now %02d:%02d, sky %.2f h" % [
		int(d["chron"]), int(d["ticks"]), int(d["clock"]), int(d["liv"]), int(b["min"]) / 60, int(b["min"]) % 60, float(b["hour"])]


## Moves the valley to `hour` through the living clock (as waiting does) and sets the sky there.
func _go_to_hour(hour: int) -> void:
	var to := posmod(hour * 60 - posmod(_tick(), 1440), 1440)
	if to > 0:
		_clock.advance_minutes(to)
		_clock.flush_jobs()
	_rig.set_hour(float(hour), false)
	_rig.acknowledge_tick(_tick())
	_clock.bind_rig(_rig, false)
	_clock.set(&"_pending_minutes", 0.0)
	await _frames(2)


func _run() -> void:
	print("\n==========================================================================")
	print("LANE N CLOCK: ONE DAY IS ONE DAY")
	print("==========================================================================")
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	_sc = ps.instantiate()
	_sc.set("autosave_root", _tmp("saves"))
	_sc.set("prefs_dir", _tmp("prefs"))
	_sc.set("enable_autosave", false)
	root.add_child(_sc)
	await _frames(4)
	_session = _sc.get("session")
	_clock = _sc.get("living_clock") as LivingClock
	_rig = _sc.get("atmosphere_rig") as AtmosphereRig
	if _session == null or _clock == null or _rig == null:
		_ok("BOOT", "the valley mounts its session, LivingClock and AtmosphereRig", false)
		await _finish(base_orphans)
		return
	_clock.day_rolled.connect(_on_day_rolled)
	var m13_on := _session.m13_session != null and not _session.m13_session.active_slots().is_empty()
	_ok("BOOT", "the valley is up with the M13 depth session joined (the sim whose hook moved the Chronicle)", m13_on)

	# WALK: the sky runs across midnight.
	await _go_to_hour(23)
	var a := _snap()
	_rig.advance_clock(75.5)
	await _frames(14)
	var b := _snap()
	var d := _delta(a, b)
	_ok("WALK", "crossing midnight on the living clock is one day everywhere", d["chron"] == 1 and d["clock"] == 1 and d["liv"] == 1 and d["ticks"] == 60, _fmt(d, b))

	# REST22: the Flagon's rest at 22:00.
	await _go_to_hour(22)
	a = _snap()
	_sc.call(&"action_rest_tavern")
	await _frames(4)
	b = _snap()
	d = _delta(a, b)
	_ok("REST22", "one night's rest from 22:00 wakes at first light (07:00) the next day, one day everywhere",
		d["chron"] == 1 and d["clock"] == 1 and d["liv"] == 1 and int(b["min"]) == ValleyOrientation.WAKE_HOUR * 60 and absf(float(b["hour"]) - float(ValleyOrientation.WAKE_HOUR)) < 0.05, _fmt(d, b))

	# REST02: the Flagon's rest at 02:00 (the night already turned).
	await _go_to_hour(2)
	a = _snap()
	_sc.call(&"action_rest_tavern")
	await _frames(4)
	b = _snap()
	d = _delta(a, b)
	_ok("REST02", "a rest from 02:00 wakes at first light (07:00) the same day: no day passes",
		d["chron"] == 0 and d["clock"] == 0 and d["liv"] == 0 and int(b["min"]) == ValleyOrientation.WAKE_HOUR * 60, _fmt(d, b))

	# LAND: work passes time across midnight (ValleyLand.pass_time, used by the land's and the homestead's work).
	var land: Variant = ValleyLand.of(_sc)
	if land != null:
		await _go_to_hour(21)
		a = _snap()
		(land as ValleyLand).pass_time(6 * 60)
		await _frames(4)
		b = _snap()
		d = _delta(a, b)
		_ok("LAND", "six hours of work from 21:00 is one day everywhere, the Chronicle 360 minutes on",
			d["chron"] == 1 and d["clock"] == 1 and d["liv"] == 1 and d["ticks"] == 360 and int(b["min"]) == 180, _fmt(d, b))
	else:
		_ok("LAND", "ValleyLand mounted", false)

	# PLANT: the old hook (a second Chronicle run per rollover) is caught by the same count.
	await _go_to_hour(23)
	_plant = true
	a = _snap()
	_rig.advance_clock(75.5)
	await _frames(14)
	b = _snap()
	_plant = false
	d = _delta(a, b)
	var caught: bool = not (d["chron"] == 1 and d["clock"] == 1 and d["ticks"] == 60)
	_ok("PLANT", "planted fault (the Chronicle run a second day on day_rolled) is caught: the counts disagree", caught and d["chron"] == 2, _fmt(d, b))

	# TRAVEL: the trip's days move the Chronicle once.
	var here := int(_session.active_settlement_id)
	var dest := 0
	for s_v: Variant in _session.chronicle.call(&"get_settlements"):
		var sid := int((s_v as Dictionary).get("id", 0))
		if sid != 0 and sid != here:
			var pl := _session.plan_settlement_travel(int(_sc.get("local_slot")), sid)
			if bool(pl.get("ok", false)) and int(pl.get("travel_days", 0)) >= 1:
				dest = sid
				break
	if dest != 0:
		var plan := _session.plan_settlement_travel(int(_sc.get("local_slot")), dest)
		var days := int(plan["travel_days"])
		var t0 := _tick()
		var m0 := _session.m13_session.current_tick
		_session.travel_to_settlement(int(_sc.get("local_slot")), dest)
		var t1 := _tick()
		_ok("TRAVEL", "a %d-day trip moves the Chronicle %d days, once (M13 follows it)" % [days, days],
			t1 - t0 == days * 1440 and _session.m13_session.current_tick == maxi(m0 + days * 1440, t1),
			"Chronicle +%d min, M13 tick %d -> %d" % [t1 - t0, m0, _session.m13_session.current_tick])
	else:
		_ok("TRAVEL", "a second settlement to travel to", false)
	await _finish(base_orphans)


func _finish(base_orphans: int) -> void:
	if _clock != null and is_instance_valid(_clock) and _clock.day_rolled.is_connected(_on_day_rolled):
		_clock.day_rolled.disconnect(_on_day_rolled)
	if _sc != null and is_instance_valid(_sc):
		if _sc.has_method(&"prepare_for_teardown"):
			_sc.call(&"prepare_for_teardown")
		_sc.queue_free()
	_sc = null
	_session = null
	_clock = null
	_rig = null
	await _frames(6)
	for dd: String in _tmp_dirs:
		_rm(dd)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("CLEAN", "no orphan nodes after teardown", orphans <= 0, "delta=%d" % orphans)
	print("\n==========================================================================")
	print("LANE N CLOCK: %d passed, %d failed" % [_passed, _failed])
	print("==========================================================================")
	quit(_failed)
