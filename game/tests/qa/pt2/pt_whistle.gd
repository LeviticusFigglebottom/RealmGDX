extends SceneTree
## QA playtest 2: the horse whistled for (H) from near and far, round houses and fences: does she come, how near, how
## long does it take, what is he told, and can he mount then? Harness: she is granted, he is set down at the places.
## Run: ... --script res://tests/qa/pt2/pt_whistle.gd
const PT := preload("res://tests/qa/pt2/pt_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var p := PT.new(self, "whistle")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var m := ValleyMounts.of(p.v)
	var a := p.v.player_actor
	var n0 := p.toasts.size()
	await p.key("H")
	await p.idle(1.0)
	print("[whistle] with no horse: said %s" % str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))))
	m.grant_horse(0, "bramble", "earned")
	n0 = p.toasts.size()
	await p.key("H")
	await p.idle(1.0)
	print("[whistle] while she is in her stall: said %s" % str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))))
	m.saddle_horse(0)
	await p.idle(1.0)
	var came := 0
	var spots := [["by the stable", Vector3(18, 0, 30)], ["the green", Vector3(0, 0, 4)], ["the yard's fence", Vector3(33, 0, 14)], ["over the river", Vector3(-80, 0, 14)], ["back on the green", Vector3(4, 0, 0)], ["the wayside shrine", Vector3(84, 0, -12)],
		["the crag's foot", Vector3(-45, 0, 110)], ["the barrow on the hill", Vector3(-12, 0, 126)], ["the far road (over 160 m)", Vector3(170, 0, -15)],
		["the green again", Vector3(0, 0, 4)], ["the Flagon's yard, behind the house", Vector3(-20, 0, -26)], ["the green after the yard", Vector3(0, 0, 4)]]
	for s: Array in spots:
		await p.teleport(s[1])
		await p.idle(1.0)
		await p.close_all()
		var hb := m.body(0)
		var d0 := hb.global_position.distance_to(a.global_position)
		n0 = p.toasts.size()
		await p.key("H")
		var t0 := Time.get_ticks_msec()
		var best := d0
		var t_near := -1.0
		while Time.get_ticks_msec() - t0 < 40000:
			await p.frames(10)
			var d := hb.global_position.distance_to(a.global_position)
			best = minf(best, d)
			if d < 4.0:
				t_near = (Time.get_ticks_msec() - t0) / 1000.0
				break
		await p.idle(1.5)
		var hud := p.hud_prompt()
		var up := false
		if t_near >= 0.0:
			came += 1
			if not hud.contains("Mount"):
				await p.walk_keys(hb.global_position, 1.6, 4.0)
				hud = p.hud_prompt()
			await p.key("E")
			await p.idle(2.0)
			up = m.is_mounted(0)
			if up:
				await p.key("E")
				await p.idle(1.5)
				if m.is_mounted(0):                 # no room to get down: can he ride out, by keys, and get down there?
					var from := a.global_position
					for d: Vector3 in [Vector3(0, 0, 9), Vector3(9, 0, 0), Vector3(-9, 0, 0), Vector3(0, 0, -9)]:
						await p.walk_keys(from + d, 1.0, 6.0)
						var rode := from.distance_to(a.global_position)
						await p.key("E")
						await p.idle(1.5)
						print("[whistle]    could not get down at %s; rode %.1f m toward %s, E: mounted %s" % [str(from), rode, str(d), str(m.is_mounted(0))])
						if not m.is_mounted(0):
							break
					if m.is_mounted(0):
						print("[whistle]    STILL IN THE SADDLE; set down by the harness: %s" % str(m.dismount(0, true)))
						await p.idle(1.0)
			await p.close_all()
		print("[whistle] %s: from %.0f m, %s, nearest %.1f m, now %.1f m at %s (%s); HUD '%s', E mounted %s; said %s" % [s[0], d0, ("came in %.0f s" % t_near) if t_near >= 0.0 else "DID NOT COME in 40 s",
			best, hb.global_position.distance_to(a.global_position), str(hb.global_position), str(hb.mode), hud, str(up), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))])
	print("[whistle] came %d of %d" % [came, spots.size()])
	print("errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)
