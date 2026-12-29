extends "res://tests/qa/pt12/px_evening.gd"
## QA AUDIT_11: who comes late. HARNESS: set down before the inn of settlement idx=N; at 21, 22, 23 and 1 o'clock E at its door: which rows are
## there and which are grey, is there a bed, how else may he pass the night? Then he sits down at the table at the last hour that has one, gets up
## as anybody does (Esc, a step), and asks for his bed at the door. seed=N


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("idx="):
			idx = int(s.trim_prefix("idx="))
	p = PT.new(self, "late%d" % idx)
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	await to_hour(20.7)
	var pl := RegionPlaces.by_idx(p.v.world.hamlet_places, idx)
	var c := Vector3((pl["pos"] as Vector2).x, 0, (pl["pos"] as Vector2).y)
	tl = ValleyLife.of(p.v).provider("townlife") as TownLife
	for b: Dictionary in tl.businesses(p.v):
		if String(b["kind"]) in ["inn", "tavern", "alehouse"] and (b["pos"] as Vector3).distance_to(c) < float(pl["radius_m"]) + 60.0:
			if tap.is_empty() or String(b["kind"]) == "inn":
				tap = b
	var at: Vector3 = tap["pos"]
	p.v.world.teleport_player(p.v.player_actor, Vector3(at.x, p.v.world.ground_y_at(at.x, at.z) + 0.2, at.z))
	var t := Time.get_ticks_msec()
	while p.v.world.is_held(p.v.player_actor) and Time.get_ticks_msec() - t < 240000:
		await process_frame
	await p.idle(6.0)
	for h: float in [21.0, 22.05, 23.0, 1.0]:
		await to_hour(h)
		await to_door()
		await p.key("E")
		await p.idle(1.5)
		print("[late] %s in %s | '%s' | %s\n[late]     %s" % [p.clock_str(), p.place(), tap["name"], p.card_text(), "\n[late]     ".join(rows())])
		print("[late]   whole: %s" % " | ".join(on_screen()).left(1500))
		if p.card_ids().has("evening:sit"):
			await p.press_card("evening:sit")
			await p.idle(3.0)
			print("[late]   the table: %s" % "\n[late]       ".join(rows()))
			await p.close_all()
			await p.idle(1.0)
			var q := p.v.player_actor.global_position
			await p.walk_keys(at, 1.6, 6.0)
			await to_door()
			await p.key("E")
			await p.idle(1.2)
			print("[late]   up from the table (%s), at the door again: %s" % [str(q.snappedf(0.1)), "\n[late]       ".join(rows())])
		await p.close_all()
	print("[late] notices %s" % JSON.stringify(p.toasts).left(3000))
	print("[late] errors %d %s" % [p.trap.count, str(p.trap.lines).left(900)])
	quit(0)


func to_hour(h: float) -> void:
	ValleyOrientation.pass_minutes(p.v, int(fposmod(h - hour(), 24.0) * 60.0))
	await p.idle(3.0)
	await p.close_all()
