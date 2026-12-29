extends "res://tests/qa/pt13/py_evening.gd"
## QA AUDIT_13: long talks (the lead's order of 29 December): with townspeople by day, then in the Flagon with Marta and two guests. Each is
## spoken to by E, stands for 7 s, W and the left button are tried in it, a row is chosen by its number, 4 s more, W again; Esc; then he
## must walk and strike. The same with a trade page opened out of the talk. LEAK: he moved or struck while the panel stood; DEAD: he could
## not after it; STUCK: Esc did not shut it. n=N people. seed=N
var tot := {"talks": 0, "leak": 0, "dead": 0, "stuck": 0, "trades": 0}


func the_pc() -> PlayerController:
	return pc if la.active_scene_id == "inn" else p.v.player_ctrl


func open_() -> bool:
	if la.active_scene_id == "inn":
		return bool(sc.panel.visible) or sc._is_world_hud_modal_open()
	return p.panel() != "" or p.v._is_any_modal_open()


func words() -> String:
	return " | ".join(on_screen()).left(420) if la.active_scene_id != "inn" else texts(sc.panel).left(420)


## W for 0.7 s and one click: [m, swings].
func press_on() -> Array:
	var h := the_pc().actor
	var best := 0.0
	var s0 := h.fsm.swing_id
	for deg: float in [0.0, 120.0, 240.0]:
		if deg > 0.0 and (best > 0.4 or open_()):
			break
		the_pc().cam_yaw += deg_to_rad(deg)
		var from := h.global_position
		p.raw_key(KEY_W, true)
		await ph(42)
		p.raw_key(KEY_W, false)
		await ph(8)
		best = maxf(best, Vector2(h.global_position.x - from.x, h.global_position.z - from.z).length())
	return [snappedf(best, 0.01), h.fsm.swing_id - s0]


func strike() -> int:
	var h := the_pc().actor
	var s0 := h.fsm.swing_id
	h.vitals.stamina = h.vitals.max_stamina if "max_stamina" in h.vitals else h.vitals.stamina
	p.mouse(MOUSE_BUTTON_LEFT, true)
	await ph(6)
	p.mouse(MOUSE_BUTTON_LEFT, false)
	await ph(50)
	return h.fsm.swing_id - s0


func through(who_: String, trade := false) -> void:
	tot.talks += 1
	var log_: Array = []
	var t := Engine.get_physics_frames()
	for q in 7:
		await ph(60)
		if not open_():
			log_.append("SHUT BY ITSELF after %d s" % (q + 1))
			break
	if open_():
		var m := await press_on()
		if float(m[0]) > 0.08 or int(m[1]) > 0:
			tot.leak += 1
			log_.append("LEAK: W moves him %.2f m in the talk" % m[0])
		if trade:
			var hit := ""
			for x: Button in root.find_children("*", "Button", true, false):
				if x.is_visible_in_tree() and not x.disabled and ["buy", "sell", "wares", "trade", "goods", "drink"].any(func(z: String) -> bool: return x.text.containsn(z)):
					hit = x.text
					x.pressed.emit()
					break
			tot.trades += int(hit != "")
			log_.append("trade row '%s'" % hit)
		else:
			await tap("2")
		await ph(240)
		log_.append("open %s" % open_())
		if open_():
			m = await press_on()
			if float(m[0]) > 0.08 or int(m[1]) > 0:
				tot.leak += 1
				log_.append("LEAK after the row: %.2f m, %d swings" % [m[0], m[1]])
	log_.append("words: %s" % words())
	var esc := 0
	while open_() and esc < 6:
		await tap("ESC")
		await fr(25)
		esc += 1
	if open_():
		tot.stuck += 1
		log_.append("STUCK: six Esc")
	if la.active_scene_id == "inn" and sc.menu.visible:
		await tap("ESC")
	var after := await press_on()
	var sw := await strike() if la.active_scene_id != "inn" else -1        # (no blow among guests)
	var bad := float(after[0]) < 0.3 or sw == 0
	tot.dead += int(bad)
	ev("%s (%d s): %s || %d Esc; then W moves him %.2f m, %d swings%s" % [who_, (Engine.get_physics_frames() - t) / 60, " ; ".join(log_), esc, after[0], sw, "  <<<<< DEAD input %s" % the_pc().input_enabled if bad else ""])


func _run() -> void:
	var n := 5
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("n="):
			n = int(s.trim_prefix("n="))
	p = PT.new(self, "pz_talk_%d" % OS.get_process_id())
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	la = p.j.launcher
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS: ten in the morning
	await p.idle(2.0)
	await p.close_all()
	var seen := {}
	for _k in 30:
		if seen.size() >= n:
			break
		var h := p.v.player_actor.global_position
		var best := {}
		for o: Dictionary in p.v._deeds_presenter().observers():
			if not seen.has(str(o.id)) and (best.is_empty() or h.distance_to(o.pos) < h.distance_to(best.pos)):
				best = o
		if best.is_empty():
			break
		var id := str(best.id)
		seen[id] = true
		for _t in 3:
			for o: Dictionary in p.v._deeds_presenter().observers():
				if str(o.id) == id:
					best = o
			await p.go(best.pos, 1.5, true)
			p.look_at(best.pos)
			await p.idle(0.3)
			if p.hud_prompt().containsn("talk") or p.hud_prompt().containsn("speak"):
				break
		var pr := p.hud_prompt()
		if not (pr.containsn("talk") or pr.containsn("speak")):
			seen.erase(id)
			seen[id + " no"] = true
			ev("no words for %s: '%s'" % [best.get("name", id), pr])
			continue
		await tap("E")
		await fr(20)
		if not open_():
			ev("'%s' opened nothing" % pr)
			continue
		await through("%s, seen %d" % [pr, seen.size()], seen.size() % 2 == 0)
	await wait_key(18.3)
	await p.close_all()
	if await into_flagon():
		for row: Array in [["Marta", false], ["Marta", true], ["Harl", false], ["Tobble", false]]:
			for x: RigActor in people():
				if nm(x) == row[0]:
					for _t in 5:
						await walk_up(x, 1.6)
						await tap("E")
						await fr(40)
						if open_():
							break
					if open_():
						await through("in the inn, %s%s: %s" % [row[0], ", trade" if row[1] else "", texts(sc.panel).left(40)], row[1])
					else:
						ev("%s: E opens nothing at %.1f m" % [row[0], x.global_position.distance_to(a.global_position)])
					break
	ev("TOTAL %s; errors %d %s" % [str(tot), p.trap.count, str(p.trap.lines).left(900)])
	quit(0)
