extends "res://tests/qa/pt2/pt_firsthour.gd"
## QA AUDIT_6, the lead's point 3: five moments of the guided first hour, and at each F5, ten seconds of going on, F9; then the
## pause menu's way out to the title, and Continue. Everything he had before him is compared: place, hour, purse, health, pack,
## quests, the goal line, the goal on the compass, the step of the road, his arms (away or drawn), his view.
##   part=1 arrival, sword just drawn   part=2 bought grain, first person   part=3 inside the Flagon   part=4 the morning after
##   part=5 wounded, in the middle of the bout with Ser Aldric            part=6 beaten down at the crag
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LOOSE := {"clock": 12, "hp": 6}
var part := 1


func full() -> Dictionary:
	var s := p.body_state()
	var a := p.v.player_actor
	var g: Variant = p.v.hud.get(&"goal")
	s["goal_line"] = p.goal()
	s["goal_at"] = str((g["pos"] as Vector3).snappedf(0.5)) if g is Dictionary and g.has("pos") else "none"
	s["step"] = step()
	s["arms_away"] = a.rig.stowed
	s["in_hand"] = String(a.weapon.get_meta(&"archetype", "?")) if a.weapon != null and is_instance_valid(a.weapon) else "none"
	s["yaw"] = snappedf(p.v.player_ctrl.cam_yaw, 0.1)
	s["goods"] = p.items()
	return s


func differ(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k: String in a:
		if str(a[k]) != str(b[k]):
			out.append("%s: %s -> %s" % [k, str(a[k]).left(140), str(b[k]).left(140)])
	return out


func report(what: String, a: Dictionary, b: Dictionary, said := "") -> void:
	print("[save] == %s | %s\n[save]    before %s\n[save]    CHANGED %s" % [what, said, JSON.stringify(a).left(900), "\n[save]            ".join(differ(a, b))])


func wait_valley(la: RealmLauncher, ms: int) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < ms:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done:
			p.v = la.active_world as LivingValley
			return true
	return false


func buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree())


## Esc, the pause menu's way to the title, the title's Continue.
func out_and_back(what: String, a: Dictionary) -> void:
	var la: RealmLauncher = p.j.launcher
	await p.close_all()
	await p.key("ESC")
	await p.idle(0.6)
	var ret: Button = null
	var names: Array = []
	if p.v.pause_menu != null:
		for b: Button in buttons(p.v.pause_menu):
			names.append(b.text)
			if b.text.containsn("title") or b.text.containsn("leave") or b.text.containsn("menu"):
				ret = b
	print("[save] the pause menu offers %s" % str(names))
	if ret == null:
		print("[save] == %s: NO WAY to the title" % what)
		return
	print("[save] he presses '%s'" % ret.text)
	ret.pressed.emit()
	for _i in 30:
		await process_frame
	if la.active_world != null and p.v != null and is_instance_valid(p.v) and p.v.pause_menu != null:        # "Save before you go?"
		var qs := buttons(root).filter(func(b: Button) -> bool: return not names.has(b.text))
		print("[save] he is asked: %s" % str(qs.map(func(b: Button) -> String: return b.text)))
		for b2: Button in qs:
			if b2.text.containsn("save"):
				b2.pressed.emit()
				break
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 30000 and not (la.menu_node != null and la.menu_node.visible and la.active_world == null):
		await process_frame
	for _i in 30:
		await process_frame
	var c := la.menu_node.find_child("ContinueButton", true, false) as Button
	if c == null or c.disabled:
		print("[save] == %s: no Continue to press; title %s" % [what, str(buttons(la.menu_node).map(func(b: Button) -> String: return b.text))])
		return
	t = Time.get_ticks_msec()
	c.pressed.emit()
	if not await wait_valley(la, 240000):
		print("[save] == %s: CONTINUE BROUGHT NO WORLD" % what)
		return
	var ms := Time.get_ticks_msec() - t
	await p.idle(4.0)
	print("[save] after Continue (%d ms) he reads: %s" % [ms, texts(root)])
	report(what + ", title and Continue", a, full(), "%d ms" % ms)


func both(what: String) -> void:
	var a := full()
	var said: String = await p.save_key()
	await p.walk_keys(p.v.player_actor.global_position + Vector3(6, 0, 4), 1.0, 5.0)
	await p.idle(5.0)
	var back: String = await p.load_key()
	await p.idle(3.0)
	report(what + ", F5 and F9", a, full(), said + " / " + back)
	await out_and_back(what, full())
	var from := p.v.player_actor.global_position
	await p.close_all()
	await p.walk_keys(from + Vector3(5, 0, 0), 1.0, 5.0)
	print("[save] he walks on after it: %.1f m, down %s, panel '%s'" % [from.distance_to(p.v.player_actor.global_position), str(p.v.player_actor.is_down()), p.panel()])


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			part = int(s.trim_prefix("part="))
	p = PT.new(self, "save5_%d" % part)
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	var ta := Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(p.v) and Time.get_ticks_msec() - ta < 20000:
		await p.idle(0.2)
	await p.key("ENTER")
	await p.idle(1.0)
	print("[save] the arrival's question answered: %s" % str(not ValleyOrientation.is_asking(p.v)))
	match part:
		1:
			await p.click_left()
			await p.idle(0.8)
			await both("the first minute, sword just drawn")
		2:
			for o: Dictionary in p.v._deeds_presenter().observers():
				if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) != 0:
					await p.go(o.pos, 1.8)
					if p.hud_prompt().containsn("trade"):
						await p.key("E")
						await p.idle(0.8)
						var ids := p.card_ids()
						await p.press_card(PT.choose(ids, ["buy_grain", "grain", "buy"], ["sell", "steal", "leave", "close"]))
						await p.idle(0.6)
						await p.close_all()
						break
			await p.key("V")
			await p.idle(4.0)
			await both("grain bought, through his own eyes")
		3:
			await in_the_flagon()
		4:
			for _k in 3:
				ValleyOrientation.sleep_until_morning(p.v)          # HARNESS: the night, eight hours each time
				await p.idle(4.0)
				if p.v.atmosphere_rig.get_hour() > 6.5 and p.v.atmosphere_rig.get_hour() < 12.0:
					break
			await p.close_all()
			var b := ValleyDeeds.NOTICE_BOARD_POS
			await p.go(Vector3(b.x, 0, b.z), 1.6)
			await both("the morning after, at the notice board")
		5:
			var al: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
			await p.go(al.get("pos", Vector3.ZERO), 1.8)
			await p.key("E")
			await p.idle(0.8)
			await p.close_all()
			await p.duel("mash", 5.0, "Ser Aldric (start)", 14.0)
			print("[save] in the bout: hp %.0f, foes %d" % [p.v.player_actor.hp, p.foes().size()])
			await both("in the middle of the bout")
		6:
			var c: Vector3 = p.v.world.watchtower_pos
			await p.teleport(Vector3(c.x, 0, c.z) + Vector3(4, 0, 4))    # HARNESS: the way up
			var t := Time.get_ticks_msec()
			while not p.v.player_actor.is_down() and Time.get_ticks_msec() - t < 60000:
				await p.idle(0.2)
			await p.idle(1.0)
			await both("beaten down at the crag")
	print("[save] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1200)])
	quit(0)


## In at the door by keys; F5 and F9 in there; Esc and out to the title from there; Continue.
func in_the_flagon() -> void:
	var la: RealmLauncher = p.j.launcher
	var e := FlagonDoor.of(p.v).entry()
	var before := full()
	await p.go((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 1.2, 0.5)
	p.look_at(e["door"])
	await p.idle(0.6)
	print("[save] at the door: '%s'" % p.hud_prompt())
	await p.key("E")
	var t := Time.get_ticks_msec()
	while la.active_scene_id != "inn" and Time.get_ticks_msec() - t < 60000:
		await process_frame
	print("[save] in: %s" % la.active_scene_id)
	for _i in 200:
		await process_frame
	for k: String in ["F5", "F9"]:
		await p_key(k)
		for _i in 120:
			await process_frame
		print("[save] %s in the Flagon: scene '%s'; on the screen %s" % [k, la.active_scene_id, texts(root)])
	if la.active_scene_id == "inn":
		await p_key("ESC")
		for _i in 40:
			await process_frame
		var bs := buttons(root)
		print("[save] Esc in the Flagon: %s" % str(bs.map(func(b: Button) -> String: return b.text)))
		for b: Button in bs:
			if b.text.containsn("title") or b.text.containsn("menu") or (b.text.containsn("leave") and b.text.containsn("save")):
				print("[save] presses '%s'" % b.text)
				b.pressed.emit()
				break
		for _i in 200:
			await process_frame
	print("[save] now: scene '%s', title %s" % [la.active_scene_id, str(la.menu_node != null and la.menu_node.visible)])
	var c := la.menu_node.find_child("ContinueButton", true, false) as Button if la.menu_node != null else null
	if c != null and c.is_visible_in_tree() and not c.disabled:
		c.pressed.emit()
		if await wait_valley(la, 240000):
			await p.idle(4.0)
			report("inside the Flagon, title and Continue (before = on arrival)", before, full())
		else:
			print("[save] Continue: scene '%s', world %s" % [la.active_scene_id, str(la.active_world)])
