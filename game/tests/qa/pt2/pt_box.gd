extends SceneTree
## QA: a spot a walker does not leave (the Crown line's player, day 5, (28, 2.3, 35.7), Z's next batch). Set down there by the harness,
## then W for three seconds in twelve directions, each from the same spot: how far, and what stands before him.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var p := PT.new(self, "box")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	for spot: Vector3 in [Vector3(28.0, 0, 32.5)]:
		var out: Array = []
		for k in 12:
			await p.teleport(spot)
			await p.idle(0.3)
			var from := p.v.player_actor.global_position
			var to := from + Vector3(sin(k * TAU / 12.0), 0, cos(k * TAU / 12.0)) * 12.0
			await p.walk_keys(to, 0.5, 3.0)
			var went := from.distance_to(p.v.player_actor.global_position)
			out.append("%d: %.1f m%s" % [k * 30, went, "" if went > 5.0 else " " + p._what_blocks(to).left(110)])
		print("[box] %s stands at %s: %s" % [str(spot), str(p.v.player_actor.global_position.snappedf(0.1)), " | ".join(out)])
	for k in 12:                                   # W held and a jump each half second, as somebody stuck does
		await p.teleport(Vector3(28.0, 0, 35.7))
		await p.idle(0.2)
		var from := p.v.player_actor.global_position
		var to := from + Vector3(sin(k * TAU / 12.0), 0, cos(k * TAU / 12.0)) * 14.0
		p.look_at(to)
		Input.action_press(&"move_forward")
		for _j in 6:
			p.raw_key(KEY_SPACE, true)
			await p.idle(0.12)
			p.raw_key(KEY_SPACE, false)
			await p.idle(0.4)
		Input.action_release(&"move_forward")
		print("[box] jumping %d: %.1f m, now at %s" % [k * 30, from.distance_to(p.v.player_actor.global_position), str(p.v.player_actor.global_position.snappedf(0.1))])
	print("[box] errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)
