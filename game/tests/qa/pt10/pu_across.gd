extends "res://tests/qa/pt10/pu_saves.gd"
## QA AUDIT_9: one journey, two builds. part=make (on the owner's build): New Journey, seed 1, the open country; he owns Bramble,
## rides out, uses two places of the country, takes what a hamlet's stall sells, leases a tavern if he can, talks, and saves on the
## road by Beloias. part=go (on the newer build, with a copy of that folder): Continue, everything compared, then he walks on, uses
## what stands round him, saves and comes back once more. root=<abs folder>.
var phase := "make"
var root_dir := ""


func facts() -> Dictionary:
	var s := full()
	var q := p.v.player_actor.global_position
	var m := ValleyMounts.of(p.v)
	s["mounted"] = m.is_mounted(0)
	s["settlements"] = str(p.v.session.valley_map.hamlets.map(func(h: Dictionary) -> String: return String(h.get("name", ""))))
	s["hamlet_places"] = str(p.v.world.hamlet_places.map(func(h: Dictionary) -> String: return "%d %s" % [h["idx"], str((h["pos"] as Vector2).round())]))
	var pls := ValleyLife.of(p.v).provider("places") as ValleyPlaces
	pls.ensure_plan(p.v)
	var near: Array = []
	for r: Dictionary in pls.plan_list:
		if (r.pos as Vector3).distance_to(q) < 260.0:
			near.append("%s@%d,%d" % [r.poi, r.pos.x, r.pos.z])
	near.sort()
	s["places_near"] = str(near)
	s["map"] = str(p.v._map_world_pins().map(func(x: Dictionary) -> String: return "%s@%.3f,%.3f" % [x.get("label", ""), (x["pos"] as Vector2).x, (x["pos"] as Vector2).y]))
	s["rumours"] = p.v.session.quest_log.get_rumors(0).size()
	s["quests_all"] = str(p.v.session.quest_log.get_entries(0, "active").map(func(e: Dictionary) -> String: return String(e.get("title", ""))))
	s["on_floor"] = p.v.player_actor.is_on_floor()
	return s


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			phase = s.trim_prefix("part=")
		elif s.begins_with("root="):
			root_dir = s.trim_prefix("root=")
	p = PT.new(self, "across")
	if phase == "make":
		await make()
	else:
		await carry_on()
	print("[across] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	quit(0)


func make() -> void:
	if not await p.boot_clicks("sandbox", 1):
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	w = p.v.world
	ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))
	await p.idle(2.0)
	await p.close_all()
	var b := ValleyDeeds.NOTICE_BOARD_POS
	await p.go(Vector3(b.x, 0, b.z), 1.6)
	await p.key("E")
	await p.idle(1.0)
	for bt: Button in root.find_children("*", "Button", true, false):
		if bt.is_visible_in_tree() and not bt.disabled and bt.text.containsn("take on"):
			print("[across] takes '%s'" % bt.text)
			bt.pressed.emit()
			await p.idle(1.0)
			break
	await p.close_all()
	var pls := ValleyLife.of(p.v).provider("places") as ValleyPlaces
	pls.ensure_plan(p.v)
	var c := w.hamlet_places.filter(func(h: Dictionary) -> bool: return int(h["idx"]) == 3)[0]["pos"] as Vector2
	var by := pls.country_list.duplicate()
	by.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return Vector2(x.pos.x, x.pos.z).distance_to(c) < Vector2(y.pos.x, y.pos.z).distance_to(c))
	for r: Dictionary in by.slice(0, 3):
		var q: Vector3 = r.pos
		await down(Vector3(q.x + 1.5, w.ground_y_at(q.x + 1.5, q.z) + 0.1, q.z))
		p.look_at(q)
		await p.idle(1.0)
		var pr := p.hud_prompt()
		await p.key("E")
		await p.idle(0.8)
		var ids := p.card_ids()
		for id: String in ids:
			if not id.contains("leave") and not id.contains("close") and p.card_ids().has(id):
				await p.press_card(id)
				await p.idle(0.8)
		print("[across] used %s (%s) %s" % [r.poi, pr, str(ids)])
		await p.close_all()
	var tl := ValleyLife.of(p.v).provider("townlife") as TownLife
	for bz: Dictionary in tl.businesses(p.v):
		if (bz["pos"] as Vector3).distance_to(Vector3(c.x, 0, c.y)) < 90.0 and String(bz["kind"]) == "tavern":
			await down((bz["pos"] as Vector3) + Vector3(0.6, 0, 0.6))
			await p.key("E")
			await p.idle(0.8)
			for id2: String in p.card_ids():
				if id2.begins_with("own:lease"):
					await p.press_card(id2)
					await p.idle(0.8)
					print("[across] leases: %s" % p.card_text().left(200))
					break
			await p.close_all()
	await mount_home()
	await down(ground(c + Vector2(58, 10)))
	await p.idle(4.0)
	var f := facts()
	var said: String = await p.save_key()
	print("[across] saved %s" % said)
	var fa := FileAccess.open(OS.get_user_data_dir().path_join("qa3_across/facts.json"), FileAccess.WRITE)
	fa.store_string(JSON.stringify(f))
	fa.close()
	print("[across] facts %s" % JSON.stringify(f).left(3000))
	print("[across] folder %s" % OS.get_user_data_dir().path_join("qa3_across"))
	await p.idle(2.0)


func carry_on() -> void:
	var la: RealmLauncher = FD.make_launcher(self, root_dir, "across")
	for _i in 8:
		await process_frame
	var c := la.menu_node.find_child("ContinueButton", true, false) as Button
	if c == null or c.disabled:
		print("[across] NO CONTINUE on the title: %s" % str(buttons(la.menu_node).map(func(b: Button) -> String: return b.text)))
		return
	var t := Time.get_ticks_msec()
	c.pressed.emit()
	if not await wait_valley(la, 400000):
		print("[across] CONTINUE BROUGHT NO WORLD; on the screen %s" % texts(root))
		return
	p.j = {"ok": true, "launcher": la, "v": p.v, "tmp": root_dir}
	w = p.v.world
	print("[across] Continue took %d ms" % (Time.get_ticks_msec() - t))
	await let_go("after Continue")
	await p.idle(3.0)
	print("[across] he reads: %s" % texts(root))
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root_dir.path_join("facts.json")))
	var now: Dictionary = JSON.parse_string(JSON.stringify(facts()))
	print("[across] THE JOURNEY of the owner's build in this one, CHANGED:\n[across]    %s" % "\n[across]    ".join(long_differ(old, now)))
	await rides_on()
	var a := facts()
	print("[across] saves here: %s" % (await p.save_key()))
	await out_and_back("in the newer build", a)


func long_differ(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k: String in a:
		if str(a[k]) != str(b.get(k)):
			out.append("%s:\n      was %s\n      is  %s" % [k, str(a[k]).left(1500), str(b.get(k)).left(1500)])
	return out
