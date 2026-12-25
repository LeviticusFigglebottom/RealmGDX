extends SceneTree
## QA, SP's V84: Bramble ridden into the river by keys and out again by a patient rider: from the water he tries sixteen
## headings, six seconds each, then follows the bank up and down for the rest of three minutes, until she stands dry.
## Then: he gets off in the water, climbs out on foot, and whistles. seed 11. HARNESS: the horse, set down at the bank.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func depth() -> float:
	return float(ValleyMounts.of(p.v).body(0).water_depth)


func hold(dir: Vector3, s: float, till_dry := true) -> float:
	var from := p.v.player_actor.global_position
	var t := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	while Time.get_ticks_msec() - t < int(s * 1000.0):
		p.look_at(p.v.player_actor.global_position + dir * 10.0)
		await p.frames(1)
		if till_dry and depth() < 0.05 and p.v.player_actor.global_position.y > 0.8 and Time.get_ticks_msec() - t > 700:
			break
	Input.action_release(&"move_forward")
	return from.distance_to(p.v.player_actor.global_position)


func _run() -> void:
	p = PT.new(self, "riverout")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var m := ValleyMounts.of(p.v)
	var a := p.v.player_actor
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	for bank: Array in [[Vector3(-30, 0, 27), Vector3(-29, 0, -3)], [Vector3(-36, 0, 12.6), Vector3(-1, 0, 0)], [Vector3(-90, 0, 14), Vector3(1, 0, 0)]]:
		if m.is_mounted(0):
			m.dismount(0, true)
			await p.idle(1.0)
		await p.teleport(bank[0])
		m.body(0).place(a.global_position + Vector3(1.5, 0, 0), 0.0)
		await p.idle(1.0)
		await p.key("E")
		await p.idle(1.5)
		if not m.is_mounted(0):
			print("[out] from %s: not in the saddle, HUD '%s'" % [str(bank[0]), p.hud_prompt()])
			continue
		Input.action_press(&"sprint")
		var went_in := 0
		while depth() < 0.4 and went_in < 6:
			await hold((bank[1] as Vector3).normalized().rotated(Vector3.UP, [0.0, 0.0, 0.4, -0.4, 0.8, -0.8][went_in]), 3.0, false)
			went_in += 1
		Input.action_release(&"sprint")
		print("[out] from %s ridden in: %s, water %.2f m" % [str(bank[0]), str(a.global_position.snappedf(0.1)), depth()])
		if depth() < 0.05:
			continue
		var t := Time.get_ticks_msec()
		var tries := 0
		var ok := false
		while Time.get_ticks_msec() - t < 180000 and not ok:
			var ang := TAU * float((tries * 5) % 16) / 16.0
			var went := await hold(Vector3(sin(ang), 0, cos(ang)), 6.0)
			tries += 1
			if true:
				print("[out]    heading %3.0f: %.1f m, now %s, water %.2f" % [rad_to_deg(ang), went, str(a.global_position.snappedf(0.1)), depth()])
			ok = depth() < 0.05 and a.global_position.y > 0.8          # on the bank, not on a ledge in the bed
		print("[out] %s after %.0f s and %d headings, at %s; told %s" % ["OUT" if ok else "STILL IN THE WATER", (Time.get_ticks_msec() - t) / 1000.0, tries, str(a.global_position.snappedf(0.1)), str(p.toasts.slice(-2).map(func(x: Dictionary) -> String: return String(x.text)))])
		if not ok:
			await p.key("E")
			await p.idle(1.0)
			print("[out]    E: mounted %s, told %s" % [str(m.is_mounted(0)), str(p.toasts.slice(-1).map(func(x: Dictionary) -> String: return String(x.text)))])
			if not m.is_mounted(0):
				print("[out]    on foot to the bank: %.1f m short" % await p.walk_keys(bank[0], 1.5, 25.0, true))
				await p.key("H")
				await p.idle(15.0)
				print("[out]    whistled: she stands %.1f m from him, water %.2f" % [m.body(0).global_position.distance_to(a.global_position), depth()])
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)
