extends SceneTree
## QA: Bramble ridden into the river below the millpond by W, at three places: does she come out, can he get down?
## (On Z's batch bb7e9ebd6 neither: AUDIT_4 #1.) The horse is given by the harness. For each place: W into the water
## until she is in the bed or 20 s are over; eight directions for 3 s at a gallop; then E; then what he was told.
## Run: ... --script res://tests/qa/pt2/pt_horseriver.gd
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func at() -> String:
	var g := p.v.player_actor.global_position
	return "mounted %s (%.1f,%.2f,%.1f) ground %.2f HUD '%s'" % [str(ValleyMounts.of(p.v).is_mounted(0)), g.x, g.y, g.z, float(p.v.world.landscape.ground_y_at(g.x, g.z)), p.hud_prompt()]


func hold(to: Vector3, s: float) -> float:
	var from := p.v.player_actor.global_position
	var t := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	while Time.get_ticks_msec() - t < int(s * 1000.0):
		p.look_at(to)
		await physics_frame
		p.observe()
		if Vector2(to.x - p.v.player_actor.global_position.x, to.z - p.v.player_actor.global_position.z).length() < 1.5:
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await p.frames(4)
	var g := p.v.player_actor.global_position
	return Vector2(g.x - from.x, g.z - from.z).length()


func _run() -> void:
	p = PT.new(self, "horseriver")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var m := ValleyMounts.of(p.v)
	if not m.owns_horse(0):
		m.grant_horse(0, "bramble", "earned")
	for place: Array in [[Vector3(-48, 0, 12.6), Vector3(-62, 0, 24)], [Vector3(-48, 0, 12.6), Vector3(-62, 0, 12)]]:
		if m.is_mounted(0):
			m.dismount(0, true)                    # the harness: a fresh start for the next place
			await p.frames(10)
		await p.teleport(m.stable_anchor())            # the harness: back to the stable
		await p.key("E")
		await p.frames(10)
		if p.card_ids().has("saddle"):
			await p.press_card("saddle")
		await p.close_all()
		await p.idle(3.0)
		for i in 16:
			if m.is_mounted(0):
				break
			await p.close_all()
			var hp := m.body(0).global_position
			var side := hp + Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0)) * (1.5 if i < 8 else 2.0)
			p.v.player_actor.global_position = Vector3(side.x, float(p.v.world.landscape.ground_y_at(side.x, side.z)) + 0.05, side.z)   # the harness
			p.look_at(hp)
			await p.frames(12)
			if p.hud_prompt().contains("Mount"):
				await p.key("E")
				await p.idle(1.5)
		print("[river] place %s: %s" % [str(place), at()])
		if not m.is_mounted(0):
			continue
		for w: Vector3 in [Vector3(-10, 0, 46), Vector3(-36, 0, 47), Vector3(-24, 0, 38), Vector3(-24, 0, 27), Vector3(-32.5, 0, 15), place[0]]:
			await hold(w, 9.0)
		print("[river]   on the bank: %s" % at())
		var dry := p.v.player_actor.global_position
		await hold(place[1], 12.0)
		print("[river]   ridden at the water: %s" % at())
		var home := p.v.player_actor.global_position
		var far := 0.0
		for k in 8:
			var g := p.v.player_actor.global_position
			var d := Vector3(sin(TAU * k / 8.0), 0, cos(TAU * k / 8.0))
			var w := await hold(g + d * 30.0, 3.0)
			far = maxf(far, home.distance_to(p.v.player_actor.global_position))
			print("[river]     dir (%.1f,%.1f): %.1f m -> %s" % [d.x, d.z, w, at()])
		await hold(dry, 12.0)
		print("[river]   back at the bank he came from: %s, farthest from the water spot %.1f m" % [at(), far])
		var n0 := p.toasts.size()
		await p.key("E")
		await p.idle(1.5)
		print("[river]   E: %s | said %s" % [at(), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))])
	print("[river] end errors %d %s" % [p.trap.count, str(p.trap.lines.slice(0, 5))])
	quit(0)
