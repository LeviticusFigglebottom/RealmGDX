extends SceneTree
## WS5 x WS4: the M4 proof with time carried by ws4's LivingClock (the sky clock's frames), not advance_days.
## Control and deed run on the same seed; the deed is the granary card's (ValleyDeeds.burn_granary) at 11:00 of the
## first day after the dusk arrival; Belorgard's people follow the clock through ValleyDeeds.bind_clock.
##   godot --headless --path game --script res://scenes/valley/tests/test_m4_proof_live_clock.gd
const U := preload("res://people/tests/t_util.gd")
const _LivingClockT := preload("res://world/clock/living_clock.gd")
const _AtmosphereRigT := preload("res://world/weather/atmosphere_rig.gd")

func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")

func _journey() -> Dictionary:
	var s := ValleySession.new()
	s.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 2, "player_slots": [0]})
	var clock: Node = _LivingClockT.new(s)
	root.add_child(clock)
	clock.set_process(false)
	clock.call(&"begin_journey", 18.0)
	var rig: AtmosphereRig = _AtmosphereRigT.new()
	rig.set_process(false)
	root.add_child(rig)
	rig.apply_snapshot(s.sync_weather_to_world("", -1, true), {"apply_shader_globals": false})
	clock.call(&"bind_rig", rig)
	s.deeds.bind_clock(clock)
	return {"s": s, "clock": clock, "rig": rig}

func _walk(j: Dictionary, game_minutes: int) -> void:
	# the sky clock's own frames: 30 real min per game day -> 1.25 s real per game minute; 1 s frames
	var frames := int(ceil(float(game_minutes) * 1.25))
	for _i in frames:
		(j.rig as AtmosphereRig)._process(1.0)
		j.clock.call(&"pump")
	j.clock.call(&"flush_jobs")

func _free(j: Dictionary) -> void:
	for k in ["clock", "rig"]:
		var n: Node = j[k]
		if n.has_method(&"teardown"):
			n.call(&"teardown")
		root.remove_child(n)
		n.free()

func _run_one(deed: bool) -> Dictionary:
	var j := _journey()
	var s: ValleySession = j.s
	var dl: ValleyDeeds = s.deeds
	dl.join_slot(0)
	_walk(j, (11 + 24 - 18) * 60 + 50)       # dusk -> 11:00 next day, on the sky clock (hour steps)
	var out := {"tick0": dl.chronicle_tick()}
	if deed:
		var table := ResidentScheduleTable.new(1, true)
		var places := BelorgardPlaces.new()
		places.setup(null)
		var obs := ValleyPeople.observers_from_schedule(dl.store, table, places, dl.chronicle_tick() % 1440, false)
		out.burn = dl.burn_granary(0, ValleyDeeds.GRANARY_POS + Vector3(-4, 0, 1), obs)
	_walk(j, 2 * 1440 + 8 * 60)               # two days on, to 19:00, on the sky clock
	var four := s.capture_four_surfaces(0)
	out.tick = dl.chronicle_tick()
	out.store_tick = int(dl.store.tick)
	out.price = float(four.surface_1_prices.grain_price)
	out.map = String(four.surface_3_local_map.hash)
	out.vox = String(dl.granary_voxels().hash)
	out.holders = dl.second_hand_holders(0)
	out.line = {}
	for h: Dictionary in out.holders:
		if bool(h.guard) or String(h.key) == "wendel_marsh":
			continue
		var o := dl.opener(0, String(h.key))
		if String(o.get("deed_line", "")) != "":
			out.line = o
			break
	_free(j)
	return out

func _run() -> void:
	var u = U.new("m4_proof_live_clock")
	var b := _run_one(true)
	var a := _run_one(false)
	print("A ", a.price, " ", a.tick, " B ", b.price, " ", b.tick, " line ", b.line.get("deed_line", ""), " src ", b.line.get("source_name", ""))
	u.check(int(a.tick) == int(b.tick) and int(b.tick) - int(b.tick0) >= 2 * 1440, "the sky clock carried the Chronicle two days on in both runs", [a.tick0, a.tick, b.tick])
	u.check(int(b.store_tick) == int(b.tick), "Belorgard's people followed the live clock (bind_clock)", [b.store_tick, b.tick])
	u.check(float(b.price) > float(a.price), "PRICE differs from the control", [b.price, a.price])
	u.check(String(b.line.get("deed_line", "")) != "" and int(b.line.get("hops", 0)) >= 1, "DIALOGUE: a second-hand line with a named source", b.line)
	u.check(String(b.map) != String(a.map), "MAP differs")
	u.check(String(b.vox) != String(a.vox), "VOXELS differ")
	quit(u.finish())
