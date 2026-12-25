extends SceneTree
## QA playtest 2, repro: "Mount Bramble" on the HUD and E, ten times in five places; what the game answers each time.
## Run: ... --script res://tests/qa/pt2/pt_mount.gd
const PT := preload("res://tests/qa/pt2/pt_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var p := PT.new(self, "mount")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	print("saddle: ", m.saddle_horse(0))
	var a := p.v.player_actor
	var ok := 0
	var n := 0
	for at: Vector3 in [Vector3(18, 0, 30), Vector3(-40, 0, 30), Vector3(-30, 0, 60), Vector3(-20, 0, 80), Vector3(60, 0, -10)]:
		await p.teleport(at)
		await p.idle(1.0)
		await p.key("H")
		await p.idle(8.0)
		for k in 2:
			var hb := m.body(0)
			var hud := p.hud_prompt()
			var can: Dictionary = m.can_mount(0)
			var t0 := p.toasts.size()
			await p.key("E")
			var trace: Array = []
			for _f in 30:
				await p.frames(2)
				trace.append(int(m.is_mounted(0)))
			await p.idle(1.0)
			var up := m.is_mounted(0)
			if hud.contains("Mount"):
				n += 1
				ok += int(up)
			print("at %s press %d: HUD '%s', she is %.2f m off (%s), can_mount %s -> mounted %s, frames %s, toasts %s, panel '%s'" % [str(at), k + 1, hud, hb.global_position.distance_to(a.global_position), str(hb.mode), str(can), str(up), str(trace.count(1)),
				str(p.toasts.slice(t0).map(func(x: Dictionary) -> String: return String(x.text))), p.panel()])
			await p.close_all()
			if up:
				var from := a.global_position
				Input.action_press(&"move_forward")
				await p.idle(4.0)
				Input.action_release(&"move_forward")
				await p.idle(1.0)
				print("     W for 4 s: rode %.1f m; E: down" % from.distance_to(a.global_position))
				await p.key("E")
				await p.idle(2.0)
				print("     mounted %s" % str(m.is_mounted(0)))
	print("MOUNT: %d of %d presses under 'Mount Bramble' mounted" % [ok, n])
	print("errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)
