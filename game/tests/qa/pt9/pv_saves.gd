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
		var id := String(it.item_id)
		if ids.has(id):
			twice.append(id)
		ids[id] = true
	s["ids_n"] = ids.size()
	s["ids_hash"] = str(ids.keys().map(func(x: String) -> String: return x)).md5_text().left(8) if _sorted(ids) else ""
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


func _sorted(ids: Dictionary) -> bool:
	ids.sort()
	return true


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
			p.v.atmosphere_rig.call("set_hour", 21.0, true)          # HARNESS: the hour
			await p.idle(2.0)
			await both("nine in the evening, before the Flagon's door")
			await in_the_flagon()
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
