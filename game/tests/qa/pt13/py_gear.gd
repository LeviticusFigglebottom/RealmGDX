extends "res://tests/qa/pt10/pu_saves.gd"
## QA, the lead's order of 29 December (dead controls): out of the inn. After each thing DONE on a page he must walk, strike, cast and
## talk (on foot), or ride. In the valley's square, on the horse, and down in Hollowbone Barrow. HARNESS: ten in the morning; the way to
## the horse and to the barrow's mouth.
const DO := [["Put away"], ["Take in hand", "Wield"], ["Take off"], ["Wear", "Put on"], ["Off quick bar"], ["Quick bar", "On quick bar"], ["Lay down"]]
var dead := 0


func say_(t: String) -> void:
	print("[gear] %s | %s | %s" % [p.clock_str(), p.place(), t])


func fit(what: String, riding := false, talk_too := false) -> void:
	var a := p.v.player_actor
	var best := 0.0
	for deg: float in [0.0, 90.0, 180.0, 270.0]:
		p.v.player_ctrl.cam_yaw += deg_to_rad(deg)
		var from := a.global_position
		p.raw_key(KEY_W, true)
		await p.idle(0.8)
		p.raw_key(KEY_W, false)
		await p.idle(0.3)
		best = maxf(best, Vector2(a.global_position.x - from.x, a.global_position.z - from.z).length())
		if best > 0.6:
			break
	var s0 := a.fsm.swing_id
	var casts := [0]
	if not riding:
		for _k in 2:
			p.mouse(MOUSE_BUTTON_LEFT, true)
			for _i in 6:
				await physics_frame
			p.mouse(MOUSE_BUTTON_LEFT, false)
			await p.idle(1.0)
		if p.v._valley_spells() != null:
			var hear := func(_s: int, _r: Dictionary) -> void: casts[0] += 1
			var no := func(_s: int, _sp: String, _w: String) -> void: casts[0] += 100
			p.v._valley_spells().connect(&"cast_submitted", hear)
			p.v._valley_spells().connect(&"cast_refused", no)
			await p.key("G")
			await p.idle(0.8)
			p.v._valley_spells().disconnect(&"cast_submitted", hear)
			p.v._valley_spells().disconnect(&"cast_refused", no)
	var bad := best < 0.3 or (not riding and a.fsm.swing_id == s0)
	dead += int(bad)
	say_("%s: goes %.1f m, %d swings of 2, G heard %s, weapon %s, mounted %s%s" % [what, best, a.fsm.swing_id - s0, "cast" if casts[0] % 100 > 0 else ("and refused" if casts[0] > 0 else "NOT"),
		a.weapon.get_meta(&"archetype", "?") if a.weapon != null else "none", ValleyMounts.of(p.v).is_mounted(0), "   <<<<< DEAD" if bad else ""])
	if p.panel() != "":
		await p.close_all()


func pack(where: String, riding := false) -> void:
	await fit(where + ", before any page", riding)
	for row: Array in DO:
		await p.key("I")
		await p.idle(1.0)
		var hit := ""
		var item := ""
		if row[0] == "Take off" or row[0] == "Wear":                         # the first piece of armour in the list
			for x: Button in root.find_children("*", "Button", true, false):
				if x.is_visible_in_tree() and (x.text.containsn("gambeson") or x.tooltip_text.containsn("gambeson")):
					item = x.text
					x.pressed.emit()
					await p.idle(0.4)
					break
		for x: Button in root.find_children("*", "Button", true, false):
			if hit == "" and x.is_visible_in_tree() and not x.disabled and row.any(func(w: String) -> bool: return x.text.to_lower().begins_with(w.to_lower())):
				hit = x.text
				x.pressed.emit()
		await p.idle(0.6)
		await p.close_all()
		await p.idle(0.4)
		if hit == "":
			say_("%s, the pack has no button like %s" % [where, str(row)])
		else:
			await fit("%s, pack: '%s' %s" % [where, hit, item], riding)


func _run() -> void:
	p = PT.new(self, "py_gear_%d" % OS.get_process_id())
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))
	await p.idle(2.0)
	await p.close_all()
	w = p.v.world
	var b := ValleyDeeds.NOTICE_BOARD_POS
	await p.go(Vector3(b.x, 0, b.z + 6.0), 1.5)
	await pack("in the square")
	for k: String in ["SEMICOLON", "APOSTROPHE"]:
		await p.key(k)
		await p.idle(1.0)
		var hit := ""
		for x: Button in root.find_children("*", "Button", true, false):
			if hit == "" and x.is_visible_in_tree() and not x.disabled and ["Buy ", "Sell", "Make", "Craft", "Forge"].any(func(q: String) -> bool: return x.text.begins_with(q)) and not x.text.contains("Crafting"):
				hit = x.text
				x.pressed.emit()
		await p.idle(0.8)
		await p.close_all()
		await fit("page %s, pressed '%s'" % ["market" if k == "SEMICOLON" else "bench", hit])
	await mount_home()
	say_("in the saddle: %s" % ValleyMounts.of(p.v).is_mounted(0))
	await pack("in the saddle", true)
	if ValleyMounts.of(p.v).is_mounted(0):
		await p.key("E")
		await p.idle(2.0)
	await p.teleport(Vector3(-14.0, 0, 136.6))
	p.look_at(Vector3(-14.0, 0, 130.0))
	for q in 8:
		await p.idle(0.5)
		if p.hud_prompt().containsn("go down"):
			break
		p.v.player_ctrl.cam_yaw += TAU / 8.0
	say_("at the barrow: '%s'" % p.hud_prompt())
	await p.key("E")
	await p.idle(6.0)
	if p.v._in_dungeon:
		await pack("in the barrow")
	else:
		say_("he is not in the barrow: %s" % p.panel())
	print("[gear] DEAD %d times; errors of the game %d %s" % [dead, p.trap.count, str(p.trap.lines).left(900)])
	quit(0)
