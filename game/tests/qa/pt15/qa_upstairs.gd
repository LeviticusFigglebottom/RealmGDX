extends "res://tests/qa/pt15/qa_free.gd"
## QA: who has slept upstairs in the Flagon, can he get out? By keys only: to the bar, a bed, the morning, then W along the floor that is free to
## his body, room, door, stair, taproom, street. His place every two metres; nothing sets him anywhere. seed=N nights=N
func _run() -> void:
	(load("res://ui/kit/modal_card.gd") as GDScript).set(&"force", true)
	(load("res://scenes/valley/valley_arrival.gd") as GDScript).set(&"ask_without_window", true)
	var nights := 2
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("nights="):
			nights = int(s.trim_prefix("nights="))
	p = PT.new(self, "upstairs")
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	await p.idle(4.0)
	await p.close_all()
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	for n in nights:
		if hour() < 19.0 and hour() > 5.0:
			await wait_key(19.0)
		await p.go(door + od * 2.0, 0.6, true)
		await p.walk_keys(door - od * 1.8, 0.4, 8.0)
		await p.idle(1.0)
		await walk_in(FlagonDoor.of(p.v).rest_point(Vector3.ZERO), 0.4)
		p.look_at(FlagonHall.of(p.v).at("bed"))
		await p.idle(0.7)
		for k in 4:
			print("[up] night %d, %s: purse %d, goal '%s', words '%s'" % [n + 1, p.clock_str(), p.purse(), p.goal(), p.hud_prompt()])
			await p.key("E")
			await p.idle(1.5)
			for want: Array in [["need a bed", "room for the night"], ["take it", "take a room"]]:
				var b := row_(want)
				if b != null:
					print("[up]    he takes '%s'" % b.text.replace("\n", " "))
					b.pressed.emit()
					await p.idle(5.0)
					print("[up]    purse %d, %s: %s" % [p.purse(), p.clock_str(), fire().left(500)])
			await p.close_all()
			if hour() > 5.0 and hour() < 12.0:
				break
		var a := p.v.player_actor
		print("[up] MORNING, purse %d, %s at %s, %.1f m over the taproom's floor, guests in the house %d, words '%s', screen %s" % [p.purse(), p.clock_str(), str(a.global_position.snappedf(0.1)), a.global_position.y - float(e["floor_y"]), guests().size(), p.hud_prompt(), fire().left(200)])
		if not (hour() > 5.0 and hour() < 12.0):
			print("[up] HE HAS NOT SLEPT")
			break
		var t := wall()
		await walk_in(door - od * 0.9, 0.4)
		print("[up] after %.0f s he is %.1f m from the door, at %s" % [wall() - t, a.global_position.distance_to(door), str(a.global_position.snappedf(0.1))])
		await p.walk_keys(door + od * 2.5, 0.5, 8.0)
		print("[up] OUT OF DOORS %s after %.0f s, at %s" % ["yes" if not in_hall() else "NO   <<<<<", wall() - t, str(a.global_position.snappedf(0.1))])
	print("[up] errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)
