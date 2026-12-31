extends "res://tests/qa/pt6/pq_save5.gd"
## QA AUDIT_8 section 10, the lead's order of 24 December, 17:26 ET: save and load at five moments, by keys, on the playtest.
## At each: F5, ten seconds of going on, F9; then Esc, the way out to the title, Continue. Compared: place, hands, quest, purse,
## health, every single thing he owns (by its id: doubled or lost), the horse, the people about, what lives in the barrow.
##   at=talk    the last word of a talk just closed (and F5 pressed while the talk still stands open)
##   at=sword   sword in hand, a blow just struck
##   at=saddle  in the saddle, sword drawn, the horse walking      (HARNESS: the horse given)
##   at=barrow  below, two rooms in, by keys                       (HARNESS: set down before the mouth)
##   at=inn     nine in the evening before the Flagon's door; then in at the door: F5, F9, title, Continue in there
## seed=N
var at := "talk"


func full() -> Dictionary:
	var s := super()
	var m := ValleyMounts.of(p.v)
	s["mounted"] = m.is_mounted(0)
	s["owns_horse"] = m.owns_horse(0)
	var hb: Variant = m.body(0)
	s["horse_at"] = str((hb as Node3D).global_position.snappedf(1.0)) if hb is Node3D and (hb as Node3D).visible else "none"
	s["horses"] = root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is HorseBody).size()
	var ids := {}
	var twice: Array = []
	for it: ItemModel in p.ledger().list_items(0):
		var id := str(it.item_id)
		if ids.has(id):
			twice.append(id)
		ids[id] = true
	s["ids_n"] = ids.size()
	var names := ids.keys()
	names.sort()
	s["ids"] = ",".join(names)
	s["ids_twice"] = twice
	var who := {}
	var dbl: Array = []
	for o: Dictionary in p.v._deeds_presenter().observers():
		if who.has(str(o.id)):
			dbl.append(str(o.id))
		who[str(o.id)] = true
	s["people"] = who.size()
	s["people_twice"] = dbl
	if p.v._in_dungeon and p.v.world.dungeon_bestiary != null:
		s["below_alive"] = p.v.world.dungeon_bestiary.alive_count()
	return s


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("at="):
			at = s.trim_prefix("at=")
	p = PT.new(self, "pv_" + at)
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	var ta := Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(p.v) and Time.get_ticks_msec() - ta < 20000:
		await p.idle(0.2)
	await p.key("ENTER")
	await p.idle(1.0)
	match at:
		"talk":
			await talk()
		"sword":
			await p.walk_keys(p.v.player_actor.global_position + Vector3(3, 0, 5), 1.0, 5.0)
			await p.click_left()
			await p.idle(0.7)
			await both("sword in hand, a blow just struck")
		"saddle":
			await saddle()
		"barrow":
			await barrow()
		"inn":
			var e := FlagonDoor.of(p.v).entry()
			await p.go((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 3.0, 0.6)
			for _i in 9:                                  # by keys: the dusk, then hour by hour
				if float(p.v.atmosphere_rig.get_hour()) >= 20.5:
					break
				await p.key("N")
				await p.idle(0.8)
				var c := PT.choose(p.card_ids(), ["wait_dusk", "wait_hour"], ["leave", "close"])
				await p.press_card(c)
				await p.idle(2.0)
				await p.close_all()
			print("[save] he has waited till %s" % p.clock_str())
			await both("nine in the evening, before the Flagon's door")
			await inside()
	print("[save] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	print("[save] DONE %s" % at)
	quit(0)


func talk() -> void:
	var best := {}
	var bd := 80.0
	for o: Dictionary in p.v._deeds_presenter().observers():
		var d := p.v.player_actor.global_position.distance_to(o.pos)
		if d < bd:
			bd = d
			best = o
	var id := str(best.id)
	for _t in 6:
		for o2: Dictionary in p.v._deeds_presenter().observers():
			if str(o2.id) == id:
				await p.go(o2.pos, 1.5, false)
				p.look_at(o2.pos)
		await p.idle(0.5)
		if p.hud_prompt().containsn("talk"):
			break
	print("[save] before %s: '%s'" % [id, p.hud_prompt()])
	await p.key("E")
	await p.idle(1.6)
	print("[save] in talk: panel '%s' | %s" % [p.panel(), texts(root).left(500)])
	var a := full()
	var said: String = await p.save_key()
	await p.idle(0.5)
	print("[save] F5 with the talk open: %s, panel '%s'" % [said, p.panel()])
	await p.close_all()
	await p.idle(4.0)
	var back: String = await p.load_key()
	await p.idle(3.0)
	report("the talk still open, F5; closed; F9", a, full(), said + " / " + back)
	await p.close_all()
	for _t in 6:
		for o3: Dictionary in p.v._deeds_presenter().observers():
			if str(o3.id) == id:
				await p.go(o3.pos, 1.5, false)
				p.look_at(o3.pos)
		await p.idle(0.5)
		if p.hud_prompt().containsn("talk"):
			break
	await p.key("E")
	await p.idle(1.6)
	var n := await p.close_all()
	await p.frames(2)
	print("[save] talk closed by %d Esc, panel '%s'" % [n, p.panel()])
	await both("at the talk's end")


func saddle() -> void:
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await p.teleport(Vector3(6, 0, 34))
	await p.key("H")
	for _i in 60:
		await p.idle(0.5)
		if p.hud_prompt().containsn("mount") or p.hud_prompt().containsn("ride"):
			break
	await p.key("E")
	await p.idle(2.5)
	print("[save] mounted %s '%s'" % [m.is_mounted(0), p.hud_prompt()])
	await p.click_left()
	await p.walk_keys(p.v.player_actor.global_position + Vector3(-8, 0, 6), 1.5, 5.0)
	await p.idle(0.5)
	await both("in the saddle")
	m = ValleyMounts.of(p.v)
	if m.is_mounted(0):
		await p.key("E")
		await p.idle(2.5)
		print("[save] gets down after it: mounted %s, at %s, horse %s" % [m.is_mounted(0), str(p.v.player_actor.global_position.snappedf(0.1)), full()["horse_at"]])


func barrow() -> void:
	var mouth: Vector3 = p.v.world.world_pos(Vector3(p.v.world.anchors.get("barrow_mouth", p.v.world.anchors.dungeon_portal)))
	await p.teleport(mouth + Vector3(0, 0, -5))
	await p.go(mouth, 2.0)
	print("[save] at the mouth: '%s'" % p.hud_prompt())
	await p.key("E")
	await p.idle(3.0)
	print("[save] below: %s" % str(p.v._in_dungeon))
	if not p.v._in_dungeon:
		return
	var b: DungeonBestiary = p.v.world.dungeon_bestiary
	var from := p.v.player_actor.global_position
	var far := from
	for id: Variant in p.v.world.dungeon_built.plan.rooms:
		var r: Dictionary = p.v.world.dungeon_built.plan.rooms[id]
		var c := b._stand_at(Vector3((r.lo.x + r.hi.x) / 2, r.floor_y, (r.lo.z + r.hi.z) / 2))
		if c.x >= 0:
			var w := b.cell_to_world(Vector3(c))
			if w.distance_to(from) > 8.0 and (far == from or w.distance_to(from) < far.distance_to(from)):
				far = w
	for pt: Vector3 in b.paths.way(b.world_to_cell(from), b.world_to_cell(far)):
		await p.walk_keys(b.cell_to_world(pt), 0.6, 8.0)
		var nf := p.nearest_foe(6.0)
		if not nf.is_empty() and bool(nf.get("aggro", false)):
			await p.duel("guard", 40.0, "below (start)", 8.0)
	await p.idle(1.0)
	print("[save] two rooms in: %.1f m from the stair" % from.distance_to(p.v.player_actor.global_position))
	await both("in the barrow")


## In at the door at night; F5 in there; Esc, the way to the title, "Save and leave"; Continue: where does he wake, and when?
func inside() -> void:
	var la: RealmLauncher = p.j.launcher
	var e := FlagonDoor.of(p.v).entry()
	await p.go((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 1.2, 0.5)
	p.look_at(e["door"])
	await p.idle(0.6)
	var before := full()
	print("[save] at the door at %s: '%s'" % [p.clock_str(), p.hud_prompt()])
	await p.key("E")
	var t := Time.get_ticks_msec()
	while la.active_scene_id != "inn" and Time.get_ticks_msec() - t < 90000:
		await process_frame
	print("[save] in: %s" % la.active_scene_id)
	for _i in 200:
		await process_frame
	await p_key("F5")
	for _i in 120:
		await process_frame
	print("[save] F5 in there says saved: %s" % str(texts(root).contains("Journey saved")))
	await p_key("ESC")
	for _i in 60:
		await process_frame
	var was: Array = buttons(root)
	for b: Button in was:
		if b.text.containsn("return to title"):
			print("[save] presses '%s'" % b.text)
			b.pressed.emit()
			break
	t = Time.get_ticks_msec()
	var asked := false
	while Time.get_ticks_msec() - t < 90000 and not (la.menu_node != null and la.menu_node.visible and la.active_world == null):
		await process_frame
		if not asked:
			for b2: Button in buttons(root):
				if not was.has(b2) and b2.text.containsn("save"):
					print("[save] he is asked, and presses '%s'" % b2.text)
					asked = true
					b2.pressed.emit()
					break
	for _i in 60:
		await process_frame
	var c := la.menu_node.find_child("ContinueButton", true, false) as Button if la.menu_node != null else null
	print("[save] on the title after %d ms: %s, Continue %s" % [Time.get_ticks_msec() - t, str(la.menu_node != null and la.menu_node.visible), str(c != null and not c.disabled)])
	if c == null or c.disabled:
		return
	c.pressed.emit()
	if not await wait_valley(la, 240000):
		print("[save] Continue: scene '%s', world %s" % [la.active_scene_id, str(la.active_world)])
		return
	await p.idle(4.0)
	report("saved inside the Flagon at night, title and Continue (before = at its door)", before, full())
	var from := p.v.player_actor.global_position
	await p.walk_keys(from + Vector3(4, 0, 4), 1.0, 5.0)
	print("[save] he walks on after it: %.1f m" % from.distance_to(p.v.player_actor.global_position))
