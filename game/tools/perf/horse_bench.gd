extends "res://scenes/valley/tests/test_valley_mounts.gd"
## The ridden tick by its parts, and her track step for step (two trees or two switches must write the same one).


func _t(what: String, n: int, f: Callable) -> void:
	var best := INF
	for _b in 5:
		var t0 := Time.get_ticks_usec()
		for i in n:
			f.call(i)
		best = minf(best, float(Time.get_ticks_usec() - t0) / n)
	print("PART %7.2f us  %s" % [best, what])


func _run() -> void:
	var sc := _spawn(_temp_dir("saves"), _temp_dir("prefs"))
	await _frames(4)
	var vm := ValleyMounts.of(sc)
	var slot := sc.local_slot
	_set_purse(sc, 100000)
	await _gate_buy(sc, vm, slot)
	var hb := vm.body(slot)
	var ter := vm.terrain
	hb.mode = &"idle"
	hb.set_physics_process(false)
	var home := vm.stable_anchor() + Vector3(-6.0, 0.0, 14.0)
	hb.place(home, PI)
	_t("(an empty call)", 2000, func(_i: int) -> void: pass)
	_t("ground_y", 1000, func(i: int) -> void: ter.ground_y(home.x + i * 0.01, home.z))
	_t("water_y", 1000, func(i: int) -> void: ter.water_y(Vector3(home.x + i * 0.01, home.y, home.z)))
	_t("on_road", 1000, func(i: int) -> void: ter.on_road(home.x + i * 0.01, home.z))
	_t("inside", 1000, func(i: int) -> void: ter.inside(home.x + i * 0.01, home.z))
	_t("rf", 1000, func(_i: int) -> void: MountData.rf("deep_m", 1.1))
	_t("turn_rate_at", 1000, func(_i: int) -> void: MountData.turn_rate_at(7.0))
	_t("band_of", 1000, func(_i: int) -> void: MountData.band_of(7.0, &"canter"))
	hb.speed = 9.0
	var f := hb.forward()
	_t("_blocked_along", 300, func(_i: int) -> void: hb._blocked_along(f, 1.0))
	_t("_wall_at 4 m", 300, func(_i: int) -> void: hb._wall_at(home, f, 0.0, 4.0))
	_t("_past", 300, func(_i: int) -> void: hb._past(home, f))
	_t("_clear_ahead", 300, func(_i: int) -> void: hb._clear_ahead(home, f))
	_t("_carried", 300, func(_i: int) -> void: hb._carried(home, 0.0))
	_t("foot_y", 300, func(_i: int) -> void: hb.foot_y(home.x, home.z))
	_t("_stamina", 300, func(_i: int) -> void: hb._stamina(0.0))
	_t("_apply_visual", 300, func(_i: int) -> void: hb._apply_visual(0.0))
	_t("_apply_frame", 300, func(_i: int) -> void: hb._apply_frame(0.0))
	for r in 5:
		hb.place(home, PI)
		hb.speed = 0.0
		var t0 := Time.get_ticks_usec()
		for _i in 300:
			hb._step(hb.forward().rotated(Vector3.UP, 0.2), true, false, 1.0 / 60.0, true)
		var a := float(Time.get_ticks_usec() - t0) / 300.0
		hb.place(home, PI)
		hb.mode = &"idle"
		t0 = Time.get_ticks_usec()
		for _i in 300:
			hb.tick(1.0 / 60.0)
		print("TICK ridden %.1f us, idle %.1f us" % [a, float(Time.get_ticks_usec() - t0) / 300.0])
	# Her track: from twelve places of the valley and beyond it, sixteen ways, four seconds each, straight and turning, ridden.
	var track := PackedStringArray()
	hb.mode = &"ridden"
	hb.gather_reset() if hb.has_method(&"gather_reset") else null
	for s: Vector2 in [Vector2(home.x, home.z), Vector2(0, 0), Vector2(20, 40), Vector2(-52, 174), Vector2(-58, 20), Vector2(-88, 112), Vector2(-119, 165), Vector2(60, -60), Vector2(134, -10), Vector2(-20, -80), Vector2(30, 90), Vector2(-100, -40)]:
		for k in 16:
			hb.place(Vector3(s.x, ter.ground_y(s.x, s.y), s.y), TAU * k / 16.0)
			for z: Array in [["speed", 0.0], ["yaw_rate", 0.0], ["stamina", 100.0], ["pace", 1.0], ["sprint_t", 0.0], ["_passing", false], ["_past_side", 1.0], ["_bank_t", 0.0], ["_wet_at", Vector2.INF], ["water_depth", 0.0], ["_pitch", 0.0], ["_detour_t", 0.0], ["_fan_t", 0.0], ["gait", &"halt"], ["blown", false], ["winded", false], ["spurred", false], ["_about", false], ["travel", hb.forward()]]:
				hb.set(z[0], z[1])
			for i in 240:
				hb._step(hb.forward().rotated(Vector3.UP, sin(i * 0.02 + k) * 0.7), i > 30, false, 1.0 / 60.0, true)
				if i % 10 == 9:
					var p := hb.global_position
					track.append("%d %d %d %s %s %s %s %s %s" % [int(s.x), k, i, p, hb.speed, hb.heading, hb._pitch, hb.refusal, hb.gait])
	var said := "\n".join(track)
	print("TRACK %d rows, %d turned away, sum %s" % [track.size(), track.size() - Array(track).filter(func(l: String) -> bool: return l.contains("  ")).size(), said.md5_text()])
	var fa := FileAccess.open(OS.get_environment("HB_OUT"), FileAccess.WRITE)
	fa.store_string(said)
	fa.close()
	await _teardown(sc)
	quit(0)
