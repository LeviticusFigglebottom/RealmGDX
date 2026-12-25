extends SceneTree
## QA playtest 2: into the river and out again at ten places, by keys: walk in off one bank, swim to the middle, hold W
## for the far bank, then (if held) jump as well. Says where nobody gets out.
## Run: godot --headless --path game --script res://tests/qa/pt2/pt_water.gd
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## Holds W toward `to` for up to `s` seconds; stops when dry and on the ground. Returns seconds taken, -1 when never dry.
func swim_out(to: Vector3, s: float, jump: bool) -> float:
	var a := p.v.player_actor
	var t := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	var got := -1.0
	var n := 0
	while Time.get_ticks_msec() - t < int(s * 1000.0):
		p.look_at(to)
		n += 1
		if jump and n % 40 == 0:
			Input.action_press(&"jump")
		if jump and n % 40 == 10:
			Input.action_release(&"jump")
		await physics_frame
		p.observe()
		if not a.in_water and a.is_on_floor():
			got = (Time.get_ticks_msec() - t) / 1000.0
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"jump")
	return got


func _run() -> void:
	p = PT.new(self, "water")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var ls: Object = p.v.world.landscape
	var spl: PackedVector2Array = ls.river_spline
	var wid: PackedFloat32Array = ls.river_widths
	var a := p.v.player_actor
	var out_n := 0
	var tried := 0
	for k in 10:
		var i := clampi(roundi(lerpf(12.0, spl.size() - 14.0, k / 9.0)), 1, spl.size() - 2)
		var c := spl[i]
		var dir := (spl[i + 1] - spl[i - 1]).normalized()
		var side := Vector2(-dir.y, dir.x)
		for s: float in [1.0, -1.0]:
			var bank := c + side * s * (wid[i] + 6.0)
			var far := c - side * s * (wid[i] + 14.0)
			await p.teleport(Vector3(bank.x, 0, bank.y))      # to the bank by the harness: the swim itself is by keys
			await p.idle(0.6)
			var mid := Vector3(c.x, 0, c.y)
			var t0 := Time.get_ticks_msec()
			var left := await p.walk_keys(mid, 1.5, 25.0)
			var in_s := (Time.get_ticks_msec() - t0) / 1000.0
			var st := p.body_state()
			if not a.in_water:
				p.log_row("place %d side %+d: (%.0f,%.0f) not in the water at mid-river" % [k + 1, int(s), c.x, c.y], "left %.1f m, %s" % [left, str(st)], "keys")
				continue
			tried += 1
			await p.idle(1.0)
			var hp0 := a.hp
			var far3 := Vector3(far.x, 0, far.y)
			var w := await swim_out(far3, 20.0, false)
			var how := "W alone"
			if w < 0.0:
				var at := a.global_position
				how = "stuck with W alone at (%.1f,%.2f,%.1f) %s; W and Space" % [at.x, at.y, at.z, p._what_blocks(far3)]
				w = await swim_out(far3, 15.0, true)
			if w < 0.0:
				how += "; no; back the way he came"
				w = await swim_out(Vector3(bank.x, 0, bank.y), 25.0, true)
			out_n += int(w >= 0.0)
			p.log_row("place %d side %+d: (%.0f,%.0f) half-width %.1f" % [k + 1, int(s), c.x, c.y, wid[i]], "in after %.1f s (stopped %.1f m from mid) | OUT %s in %.1f s by %s | hp %.0f -> %.0f | %s" % [in_s, left,
				str(w >= 0.0), w, how, hp0, a.hp, str(p.body_state())], "keys")
	# Diving and drowning at the millpond.
	var mp := Vector3(-80, 0, 28)
	await p.teleport(Vector3(-60, 0, 28))
	await p.walk_keys(mp, 2.0, 30.0)
	var h0 := a.hp
	p.raw_key(KEY_C, true)
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 25000 and not a.is_down():
		await p.idle(1.0)
		var sst: Dictionary = p.v.session.swim.state_of(p.v.local_slot)
		print("    dive %.0f s: y %.2f breath %.0f under %s hp %.0f HUD '%s'" % [(Time.get_ticks_msec() - t1) / 1000.0, a.global_position.y, float(sst.get("breath", -1)), str(sst.get("head_under")), a.hp, p.hud_prompt()])
	p.raw_key(KEY_C, false)
	p.log_row("dived 25 s at the millpond", "hp %.0f -> %.0f %s" % [h0, a.hp, str(p.body_state())], "keys")
	print("SWIM: out of the water %d of %d times" % [out_n, tried])
	print("errors %d warnings %d %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	p.write_json()
	await p.finish()
	quit(0)
