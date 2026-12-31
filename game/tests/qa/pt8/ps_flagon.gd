extends "res://tests/qa/pt6/pq_folk.gd"
## QA AUDIT_8: does the Flagon know which town it stands in? Into the inn by its own door, by the key; everybody in there is
## greeted, and every sentence with the name of a town in it is printed. seed=N preset=<id>
func _run() -> void:
	p = PT.new(self, "flagon")
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	var town: String = str(p.v.session.settlement_name)
	var e: Dictionary = FlagonDoor.of(p.v).entry()
	await p.teleport((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 1.2)       # HARNESS: he is set down before the door
	p.look_at(e["door"])
	await p.idle(0.8)
	print("[flagon] town '%s', words at the door '%s'" % [town, p.hud_prompt()])
	await p.key("E")
	var la: RealmLauncher = p.j.launcher
	var t := Time.get_ticks_msec()
	while la.active_scene_id == "valley" and Time.get_ticks_msec() - t < 90000:
		await process_frame
	await p.idle(8.0)
	print("[flagon] now in '%s'" % la.active_scene_id)
	var said := {}
	var sc := la.active_world
	var pc: PlayerController = sc.pc
	var b: Variant = sc.bubble
	var si: Dictionary = b.store.settlement_info
	print("[flagon] the inn's people live in '%s' under '%s' (%s)" % [si.get("name"), si.get("ruler"), si.get("faction")])
	var n := 0
	for id: Variant in b.npcs:
		var who: RigActor = b.npcs[id]
		if who == null or not who.is_present() or n >= 12:
			continue
		n += 1
		var to := (who.global_position - pc.actor.global_position) * Vector3(1, 0, 1)
		pc.actor.global_position = who.global_position - to.normalized() * 1.1 + Vector3(0, 0.4, 0)       # HARNESS: set down before him
		pc.cam_yaw = atan2(-to.x, -to.z)
		await frames_(60)
		await tap("E")
		for q in ["", "1", "5", "3"]:
			if q != "":
				await tap(q)
			var lines: Array = []
			for s: String in on_screen():
				if s.length() > 24 and not said.has(s):
					said[s] = true
					lines.append(s)
			for s: String in lines:
				print("[said] %s: %s%s" % [b.store.first_name(id), "<<< ANOTHER TOWN " if RegEx.create_from_string("Brackenford|Aldo Fenwick").search(s) else "", s.left(260)])
		await tap("ESC")
		if la.active_scene_id != "inn":
			break
	print("[flagon] greeted %d" % n)
	print("[flagon] errors %d %s" % [p.trap.count, str(p.trap.lines).left(600)])
	quit(0)


func frames_(k: int) -> void:
	for _i in k:
		await process_frame


func tap(k: String) -> void:
	for on: bool in [true, false]:
		p.raw_key(int(PT.KEYS[k]) if PT.KEYS.has(k) else KEY_0 + int(k), on)
		await frames_(3)
	await frames_(30)
