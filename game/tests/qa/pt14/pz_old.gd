extends "res://tests/qa/pt10/pu_across.gd"
## QA AUDIT_13: an old journey (made by pu_across.gd part=make on 86ae59887d) opened in this build, PLAYED for ten minutes of his wall's clock
## by keys, saved, title, Continue, and everything compared. root=<a copy of its folder>  mins=N


func carry_on() -> void:
	var mins := 10.0
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("mins="):
			mins = float(s.trim_prefix("mins="))
	var la: RealmLauncher = FD.make_launcher(self, root_dir, "across")
	for _i in 8:
		await process_frame
	var c := la.menu_node.find_child("ContinueButton", true, false) as Button
	if c == null or c.disabled:
		print("[old] NO CONTINUE on the title")
		return
	c.pressed.emit()
	if not await wait_valley(la, 400000):
		print("[old] CONTINUE BROUGHT NO WORLD; on the screen %s" % texts(root))
		return
	p.j = {"ok": true, "launcher": la, "v": p.v, "tmp": root_dir}
	w = p.v.world
	await let_go("after Continue")
	await p.idle(3.0)
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root_dir.path_join("facts.json")))
	var now: Dictionary = JSON.parse_string(JSON.stringify(facts()))
	print("[old] opened, CHANGED:\n[old]    %s" % "\n[old]    ".join(long_differ(old, now)))
	var m := ValleyMounts.of(p.v)
	var t := Time.get_ticks_msec()
	var turn := 0
	while Time.get_ticks_msec() - t < int(mins * 60000.0) and not p.v.player_actor.is_down():
		turn += 1
		await p.close_all()
		var h := p.v.player_actor.global_position
		var what_ := ""
		match turn % 6:
			1:                                                     # rides or walks toward the goal, or on
				var gd: Variant = p.v.hud.get(&"goal")
				var g: Vector3 = (gd as Dictionary).get("pos", Vector3.INF) if gd is Dictionary else Vector3.INF
				if not g.is_finite():
					g = h + Vector3(60, 0, 30)
				var left := await p.walk_keys(g, 4.0, 45.0, true)
				what_ = "toward the goal: %.0f m on, %.0f m left, mounted %s" % [h.distance_to(p.v.player_actor.global_position), left, m.is_mounted(0)]
			2:
				var was := m.is_mounted(0)
				if was:
					await p.key("E")
					await p.idle(3.0)
				var f := p.v.player_actor.global_position
				await p.walk_keys(f + Vector3(6, 0, 2), 1.0, 5.0)
				what_ = "gets down (%s -> %s) and walks %.1f m" % [was, m.is_mounted(0), f.distance_to(p.v.player_actor.global_position)]
			3:
				for k: String in ["I", "J", "M", "K"]:
					await p.key(k)
					await p.idle(1.0)
					what_ += "%s: %s ... " % [k, p.screen_text(110)]
					await p.close_all()
			4:
				var pr := p.hud_prompt()
				await p.key("E")
				await p.idle(1.5)
				what_ = "E on '%s': %s %s" % [pr, p.panel(), " | ".join(texts_of()).left(240)]
				await p.close_all()
			5:
				if not m.is_mounted(0) and m.owns_horse(0):
					var hb := m.body(0, m.active_horse(0))
					await p.walk_keys(hb.global_position, 1.4, 20.0)
					p.look_at(hb.global_position)
					await p.idle(0.5)
					var pr2 := p.hud_prompt()
					await p.key("E")
					await p.idle(3.5)
					what_ = "'%s' at %.1f m -> mounted %s" % [pr2, p.v.player_actor.global_position.distance_to(hb.global_position), m.is_mounted(0)]
			0:
				what_ = "F5 %s, F9 %s" % [await p.save_key(), await load_key_()]
				p.v = la.active_world as LivingValley
				w = p.v.world
				m = ValleyMounts.of(p.v)
		print("[old] %s | %s | %d min: %s | hp %d errors %d" % [p.clock_str(), p.place(), (Time.get_ticks_msec() - t) / 60000, what_, roundi(p.v.player_actor.hp), p.trap.count])
	await p.close_all()
	var a := facts()
	print("[old] saves: %s" % (await p.save_key()))
	await out_and_back("after ten minutes", full())
	w = p.v.world
	await let_go("after the second Continue")
	await p.idle(2.0)
	print("[old] after ten minutes, save, title, Continue, CHANGED:\n[old]    %s" % "\n[old]    ".join(long_differ(JSON.parse_string(JSON.stringify(a)), JSON.parse_string(JSON.stringify(facts())))))
	await rides_on()


func texts_of() -> Array:
	var out: Array = []
	p._collect_text(root, out)
	return out
