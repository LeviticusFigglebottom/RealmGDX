extends "res://tests/qa/pt10/pu_saves.gd"
## QA AUDIT_13: how long F5, F9 and Continue take, alone on the machine, at the arrival spot: for two builds side by side. seed=N


func _run() -> void:
	p = PT.new(self, "pz_load")
	var t := Time.get_ticks_msec()
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	print("[load] New Journey %d ms" % (Time.get_ticks_msec() - t))
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	await p.idle(20.0)
	w = p.v.world
	for k in 3:
		t = Time.get_ticks_msec()
		await p.key("F5")
		var f5 := Time.get_ticks_msec() - t
		await p.idle(4.0)
		t = Time.get_ticks_msec()
		await p.key("F9")
		var la: RealmLauncher = p.j.launcher
		while la.is_veiled() or p.v.world.is_held(p.v.player_actor):
			await process_frame
		print("[load] %d: F5 %d ms, F9 until he may walk %d ms" % [k + 1, f5, Time.get_ticks_msec() - t])
		await p.idle(8.0)
	print("[load] errors %d" % p.trap.count)
	quit(0)
