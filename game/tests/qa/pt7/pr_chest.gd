extends SceneTree
## QA AUDIT_7: his chest at home, opened by E and shut by Esc: does the clock go on and can he walk away?
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func state(what: String) -> void:
	var t0 := float(p.v.atmosphere_rig.get_hour())
	var at := p.v.player_actor.global_position
	Input.action_press(&"move_forward")
	await p.idle(4.0)
	Input.action_release(&"move_forward")
	print("[chest] %s | %s | clock moved %.1f min and he %.1f m in 4 s | scene %s, panel '%s' modal %s paused %s exchange %s | prompt '%s'" % [what, p.clock_str(), (float(p.v.atmosphere_rig.get_hour()) - t0) * 60.0, at.distance_to(p.v.player_actor.global_position), (p.j.launcher as RealmLauncher).active_scene_id, p.panel(), str(p.v._is_any_modal_open()), str(paused), str(p.v.valley_gear.is_exchange_open()), p.hud_prompt()])


func _run() -> void:
	p = PT.new(self, "chest")
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	await state("before")
	if OS.get_cmdline_user_args().has("morning"):
		ValleyOrientation.sleep_until_morning(p.v)          # HARNESS: the bed
		await p.idle(4.0)
		ValleyOrientation.sleep_until_morning(p.v)
		await p.idle(4.0)
		await p.close_all()
		await state("the morning after")
	var ok := false
	for r: float in [0.0, 1.0, 1.8]:
		for k in 8:
			if ok:
				break
			await p.teleport(Vector3(-24.0 + sin(k * TAU / 8.0) * r, 0, -19.0 + cos(k * TAU / 8.0) * r))      # HARNESS
			for q in 8:
				p.look_at(p.v.player_actor.global_position + Vector3(sin(q * TAU / 8.0), 0, cos(q * TAU / 8.0)))
				await p.idle(0.2)
				if p.hud_prompt().contains("your chest"):
					ok = true
					break
	print("[chest] found %s at %s: '%s'" % [ok, str(p.v.player_actor.global_position), p.hud_prompt()])
	await p.key("E")
	await p.idle(1.0)
	await state("open")
	for n in 4:
		await p.key("ESC")
		await p.idle(1.0)
		await state("Esc %d" % (n + 1))
	print("[chest] errors %d %s" % [p.trap.count, str(p.trap.lines).left(500)])
	quit(0)
