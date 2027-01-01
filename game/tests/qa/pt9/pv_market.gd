extends "res://tests/qa/pt6/test_q6_morning_errand.gd"
## QA AUDIT_8 section 10: on which seeds is a stall of Belorgard's market kept on the first morning, and at what hours? The guided
## road's fourth step ("Buy at the market") stands still for as long as nobody keeps one. seed=N [to=14]
##   Each quarter hour from the opening: stalls kept of all; who should be there and what they do instead.
## HARNESS: the evening, the night and the quarter hours are passed for him; the keepers have 400 frames to walk each time.


func _run() -> void:
	var sd := 7
	var to := 14.0
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("seed="):
			sd = int(s.trim_prefix("seed="))
		if s.begins_with("to="):
			to = float(s.trim_prefix("to="))
	var tmp := OS.get_user_data_dir().path_join("mk%d" % sd)
	DirAccess.make_dir_recursive_absolute(tmp)
	var la := FD.make_launcher(self, tmp, "mk")
	await _frames(3)
	var menu := la.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	await _frames(3)
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = sd
	await _frames(2)
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	for _i in 4000:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done:
			break
	var v := la.active_world as LivingValley
	for _k in 3:
		ValleyOrientation.sleep_until_morning(v)
		await _frames(30)
		if v.atmosphere_rig.get_hour() > 5.5 and v.atmosphere_rig.get_hour() < 12.0:
			break
	var places: Object = v.deeds_presenter._residents().get(&"places")
	var n := int(places.call(&"anchor_count", "market", "stall_front"))
	var line := PackedStringArray()
	var first := ""
	var looks := 0
	var some := 0
	while v.atmosphere_rig.get_hour() < to:
		var h: float = v.atmosphere_rig.get_hour()
		if h >= 7.5:
			var kept := 0
			for i in n:
				var f: Vector2 = places.call(&"anchor", "market", "stall_front", i)
				kept += int(int(v.deeds_presenter._stall_keeper_near(Vector3(f.x, 3.0, f.y))) != 0)
			var clock := "%02d:%02d" % [int(h), int(h * 60.0) % 60]
			line.append("%s %d" % [clock, kept])
			looks += 1
			some += int(kept > 0)
			if kept > 0 and first == "":
				first = clock
		ValleyOrientation.pass_minutes(v, 15)
		await _frames(400)
	var who: Array = []
	var st: Object = v.session.deeds.ensure()
	for o: Dictionary in v.deeds_presenter.observers():
		var ex: Dictionary = st.extra.get(int(o.id), {})
		who.append("%s=%s at %s" % [ex.get("job", "?"), str(o.get("activity", "?")), str((o.pos as Vector3).snappedf(1.0))])
	print("[market] seed %d: %d stalls; the first kept at %s; kept at %d of %d looks | %s" % [sd, n, first if first != "" else "NEVER", some, looks, ", ".join(line)])
	print("[market] seed %d, what the town feels: %s" % [sd, str(st.get(&"town_reasons"))])
	print("[market] seed %d, at %.1f o'clock about him: %s" % [sd, v.atmosphere_rig.get_hour(), " | ".join(who)])
	quit(0)
