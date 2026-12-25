extends "res://tests/qa/pt6/pq_folk.gd"
## QA AUDIT_6: the guided first day by somebody who does only what the goal says and goes only where the compass points
## (ValleyHUD.goal), and stops for a word with everybody he passes (talks=0: with nobody). Keys only: W, E, N, Esc, the mouse,
## the buttons on the cards. Written down: when each step began, how long it took, what stopped him, what was said, every
## notice and new name in each ten minutes. seed=N
var talks := true
var talked := {}
var waited_min := 0


func say(t: String) -> void:
	print("[day] %s | %s | step '%s' | hp %d purse %d | %s" % [p.clock_str(), p.place(), step(), roundi(p.v.player_actor.hp), p.purse(), t])


func goal_at() -> Vector3:
	var g: Variant = p.v.hud.get(&"goal")
	return (g as Dictionary).get("pos", Vector3.INF) if g is Dictionary and not (g as Dictionary).is_empty() else Vector3.INF


## Up to the banner by keys, in short legs; a word with whoever stands within 5 m of the way.
func follow(stop := 1.4) -> bool:
	for _leg in 60:
		var at := goal_at()
		if at == Vector3.INF:
			return false
		var here := p.v.player_actor.global_position
		var d := Vector2(at.x - here.x, at.z - here.z).length()
		if d <= stop + 0.4:
			return true
		if talks and talked.size() < 16:
			for o: Dictionary in p.v._deeds_presenter().observers():
				if not talked.has(str(o.id)) and here.distance_to(o.pos) < 6.0:
					talked[str(o.id)] = true
					await one(o)
					break
		here = p.v.player_actor.global_position
		var to := Vector3(at.x - here.x, 0, at.z - here.z)
		var leg := to if to.length() < 12.0 else to.normalized() * 12.0
		await p.go(here + leg, stop if to.length() < 12.0 else 1.0, true)
		if p.v.player_actor.is_down():
			say("DOWN on the way")
			await p.idle(12.0)
			await p.close_all()
	return false


func wait_key(until_h: float) -> void:
	for _i in 14:
		if float(p.v.atmosphere_rig.get_hour()) >= until_h:
			return
		await p.key("N")
		await p.idle(0.6)
		var ids := p.card_ids()
		var c := PT.choose(ids, ["wait_dusk", "wait_hour", "wait"] if until_h > 17.0 else ["wait_hour"], ["leave", "close"])
		if _i == 0:
			say("N: '%s' %s -> %s" % [p.card_text().left(200), str(ids), c])
		if c == "":
			await p.close_all()
			return
		await p.press_card(c)
		await p.idle(1.5)
		await p.close_all()


func fire() -> String:
	var w := " | ".join(on_screen())
	return w.left(900)


## In at the Flagon's door by E, up to Marta, her words; `night`: asks for the room and takes it.
func flagon(night: bool) -> void:
	var la: RealmLauncher = p.j.launcher
	var e := FlagonDoor.of(p.v).entry()
	var dr: Vector3 = e["door"]
	p.look_at(dr)
	await p.idle(0.5)
	say("at the door: '%s'" % p.hud_prompt())
	if not p.hud_prompt().containsn("enter"):
		await p.walk_keys(dr + (e["out_dir"] as Vector3) * 0.9, 0.3, 5.0)
		p.look_at(dr)
		await p.idle(0.5)
		say("a step nearer: '%s'" % p.hud_prompt())
	await p.key("E")
	var t := Time.get_ticks_msec()
	while la.active_scene_id != "inn" and Time.get_ticks_msec() - t < 30000:
		await process_frame
	if la.active_scene_id != "inn":
		say("E did not take him in; panel '%s' %s %s" % [p.panel(), p.card_text(), str(p.card_ids())])
		for w: String in ["rest", "sleep", "room", "bed", "night"]:
			for id: String in p.card_ids():
				if id.contains(w):
					await p.press_card(id)
					await p.idle(4.0)
					say("pressed '%s'" % id)
					return
		await p.close_all()
		return
	for _i in 120:
		await process_frame
	var sc := la.active_world
	var b: Variant = sc.bubble
	var pc: PlayerController = sc.pc
	var a: RigActor = pc.actor
	print("[day] in the Flagon he sees: %s" % texts(root))
	var marta: RigActor = b.npcs.get(b.store.person_by_key(&"marta"))
	if marta != null:
		var pn: Variant = sc.panel
		for _try in 6:                        # she goes about her work: up to her again until it is she who answers
			await to_marta(pc, a, marta)
			var words := on_screen().filter(func(x: String) -> bool: return x.contains("Talk") or x.contains("Speak"))
			await p_key("E")
			for _i in 30:
				await process_frame
			var tx := texts(pn)
			print("[day]   try %d: Marta at %.1f m (there %s), words %s -> %s" % [_try + 1, a.global_position.distance_to(marta.global_position), str(marta.is_present()), str(words), tx.left(110)])
			if tx.contains("Marta"):
				break
			await p_key("ESC")
			for _i in 90:
				await process_frame
		print("[day] Marta: %s" % texts(pn))
		if night:
			for want: String in ["room for the night", "I'll take it"]:
				for x: Button in (pn as Node).find_children("*", "Button", true, false):
					if x.is_visible_in_tree() and not x.disabled and x.text.contains(want):
						x.pressed.emit()
						break
				for _i in 60:
					await process_frame
				print("[day]   '%s' => scene '%s' %s" % [want, la.active_scene_id, texts(pn) if is_instance_valid(pn) else ""])
				if la.active_scene_id != "inn" or not is_instance_valid(pn):
					break
		if la.active_scene_id == "inn" and is_instance_valid(pn) and bool(pn.visible):
			await p_key("ESC")
	if la.active_scene_id == "inn":
		Input.action_press(&"move_forward")
		t = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 12000 and la.active_scene_id == "inn" and is_instance_valid(a):
			var to2: Vector3 = b.spawn_at - a.global_position
			pc.cam_yaw = atan2(-to2.x, -to2.z)
			await physics_frame
			if Vector2(to2.x, to2.z).length() < 0.8:
				break
		Input.action_release(&"move_forward")
		await p_key("E")
		for _i in 90:
			await process_frame
		if la.active_scene_id == "inn":
			print("[day] HARNESS lets him out")
			la.leave_interior_veiled({})
	t = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000 and not (la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done):
		await process_frame
	p.v = la.active_world as LivingValley
	await p.idle(4.0)
	say("outside again; on the screen: %s" % fire())


func to_marta(pc: PlayerController, a: RigActor, marta: RigActor) -> void:
	var t := Time.get_ticks_msec()
	var off := 0.0
	var best := INF
	var best_t := t
	Input.action_press(&"move_forward")
	while Time.get_ticks_msec() - t < 40000:
		var to := marta.global_position - a.global_position
		var dd := Vector2(to.x, to.z).length()
		if dd < 1.8 and off == 0.0:
			break
		if dd < best - 0.3:
			best = dd
			best_t = Time.get_ticks_msec()
			off = 0.0
		elif Time.get_ticks_msec() - best_t > 1200:
			off = {0.0: 60.0, 60.0: -60.0, -60.0: 110.0, 110.0: -110.0, -110.0: 0.0}[off]
			best = dd + 1.0
			best_t = Time.get_ticks_msec()
		var dir := Vector2(to.x, to.z).rotated(deg_to_rad(off))
		pc.cam_yaw = atan2(-dir.x, -dir.y)
		await physics_frame
	Input.action_release(&"move_forward")
	var tm := marta.global_position - a.global_position
	pc.cam_yaw = atan2(-tm.x, -tm.z)
	for _i in 10:
		await process_frame


func _run() -> void:
	var seed_v := 1
	for s: String in OS.get_cmdline_user_args():
		if s == "talks=0":
			talks = false
	p = PT.new(self, "day")
	if not await p.boot_clicks("", seed_v):
		quit(1)
		return
	var ta := Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(p.v) and Time.get_ticks_msec() - ta < 60000:
		await p.idle(0.2)
	say("the question after %d ms: %s" % [Time.get_ticks_msec() - ta, fire()])
	await p.key("ENTER")
	await p.idle(1.5)
	say("after Enter: %s" % fire())
	var began := {}
	var tries := {}
	for _n in 40:
		var s := step()
		if s == "" or s == "done":
			break
		if not began.has(s):
			began[s] = p.tick()
			say("=== NEW STEP. goal '%s', compass %s, card: %s" % [p.goal(), str(goal_at()), card()])
		tries[s] = int(tries.get(s, 0)) + 1
		if int(tries[s]) > (12 if s in ["yard", "errand"] else 6):
			say("GIVES UP on '%s' after six tries" % s)
			break
		var there := await follow()
		var pr := p.hud_prompt()
		say("at the banner %s; prompt '%s', goal '%s'" % [there, pr, p.goal()])
		match s:
			"arrival":
				await p.idle(1.0)
			"welcome":
				await flagon(false)
			"rest":
				if float(p.v.atmosphere_rig.get_hour()) < 18.0 and float(p.v.atmosphere_rig.get_hour()) > 7.0:
					var m0 := p.tick()
					await wait_key(18.2)
					say("waited %d minutes for the dusk" % (p.tick() - m0))
				await flagon(true)
			"errand":
				if p.goal().contains("opens") and not p.goal().contains("Read"):
					say("the goal line tells him to wait; he does (N)")
					await wait_key(float(p.v.atmosphere_rig.get_hour()) + 0.5)
				elif p.goal().contains("Nobody keeps"):
					await p.idle(15.0)
				else:
					await use()
			"yard":
				await lesson()
			"road":
				await p.duel("guard", 120.0, "the crag (start)", 45.0)
			_:
				await use()
				await p.idle(1.0)
	say("END. steps %s" % str(tries))
	var prev := p.t0_tick
	for s2: String in began:
		print("[day] step %s began %d min after arrival" % [s2, int(began[s2]) - p.t0_tick])
	print("[day] TALLY of people %s" % str(tally))
	p.print_bins()
	print("[day] notices %s" % JSON.stringify(p.toasts))
	print("[day] stuck %s" % JSON.stringify(p.stuck_spots).left(3000))
	print("[day] hitches %s" % JSON.stringify(p.hitches).left(1200))
	print("[day] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1200)])
	quit(0)


## E on what stands at the banner; the card read; the first button that serves the goal pressed, and up to four more.
func use() -> void:
	await p.key("E")
	await p.idle(1.2)
	say("E: panel '%s' %s" % [p.panel(), fire()])
	for _k in 5:
		var ids := p.card_ids()
		var c := PT.choose(ids, ["buy_grain", "lesson", "spar", "teach", "learn", "mare", "bramble", "horse", "earn", "buy_grain", "enter"], ["accept", "sell", "steal", "leave", "close", "attack", "burn"])
		if c == "":
			break
		var ok := await p.press_card(c)
		await p.idle(1.0)
		say("pressed '%s' %s of %s: %s" % [c, ok, str(ids), p.card_text().left(240)])
		if step() not in ["errand", "stable"] or p.card_ids() == ids:
			break
	await p.close_all()
	if step() == "errand":
		var b := ValleyDeeds.NOTICE_BOARD_POS
		await p.go(Vector3(b.x, 0, b.z), 1.6)
		await p.key("E")
		await p.idle(1.0)
		say("the board: %s" % fire())
		await p.close_all()


## One lesson of the yard, as the card words it: with Aldric (guard, parry) or on a straw man (quick cut, heavy, bow, spell).
func lesson() -> void:
	var c := card()
	var l := fire()
	say("the lesson as he reads it: %s || %s" % [c.right(260), l.left(420)])
	if c.containsn("shield up") or c.containsn("Meet his blade"):
		await p.key("E")
		await p.idle(1.0)
		await p.duel("guard" if c.containsn("shield up") else "parry", 40.0, "Ser Aldric (start)", 14.0)
		await p.idle(3.0)
		return
	var d := Vector3.INF
	for r: Dictionary in p.foes():
		if String(r.get("kind", "")) == "dummy" and p.v.player_actor.global_position.distance_to(r.pos) < p.v.player_actor.global_position.distance_to(d):
			d = r.pos
	if d == Vector3.INF:
		say("no straw man to be seen; foes %s" % str(p.foes().map(func(r: Dictionary) -> String: return "%s/%s" % [r.get("id", "?"), r.get("kind", "?")])))
		return
	var arm := "javelin" if c.containsn("javelin") else ("bow" if c.containsn("bow") else "staff")
	var far := c.containsn("bow") or c.containsn("staff") or arm == "javelin"      # AUDIT_10: Dark Age's last lesson is a throw
	if far:
		var al: Vector3 = (p.v.combat_encounters.get_target_status("duelist_ser_aldric") as Dictionary).get("pos", Vector3.INF)
		var side := Vector3(0.3, 0, 5.0)                       # the yard's open side; he stays where the bout ended (AUDIT_10), so the
		for deg: float in [0.0, 25.0, -25.0, 45.0, -45.0]:     # pupil steps aside until the line to the straw man is clear of him
			var tr := Vector3(0, 0, 5.0).rotated(Vector3.UP, deg_to_rad(deg))
			var ab := Vector2(-tr.x, -tr.z).normalized()
			var to_al := Vector2(al.x - d.x - tr.x, al.z - d.z - tr.z)
			if al == Vector3.INF or to_al.dot(ab) < 0.0 or absf(to_al.cross(ab)) > 1.4:
				side = tr
				break
		say("Aldric at %s; he steps to %s of the straw man" % [str(al.snappedf(0.1)), str(side.snappedf(0.1))])
		await p.go(d + side, 0.6, false)
	else:
		await p.go(d, 1.3, false)
	p.look_at(d)
	if far:
		for _q in 7:                                # Q until it is in his hand
			var arch := String(p.v.player_actor.weapon.get_meta(&"archetype", "?")) if p.v.player_actor.weapon != null else "nothing"
			var ih: Variant = p.v.valley_gear.gear.in_hand()
			if arch.contains(arm) or (ih != null and String(ih.display_name).containsn(arm)):
				break
			await p.key("Q")
			await p.idle(1.4)
		say("in hand: %s; the straw man at %.1f m" % [String(p.v.player_actor.weapon.get_meta(&"archetype", "?")) if p.v.player_actor.weapon != null else "nothing", p.v.player_actor.global_position.distance_to(d)])
	for k in 8:
		if far:
			await aim(d + Vector3(0, 1.1, 0))
			if c.containsn("staff"):
				await p.key("G")
			else:
				p.mouse(MOUSE_BUTTON_LEFT, true)
				await p.idle(1.3)
				await aim(d + Vector3(0, 1.1, 0))
				p.mouse(MOUSE_BUTTON_LEFT, false)
		else:
			p.mouse(MOUSE_BUTTON_LEFT, true)
			await p.idle(0.9)                       # the left button held: the only heavy blow of an ordinary mouse
			p.mouse(MOUSE_BUTTON_LEFT, false)
		await p.idle(2.0)
		if card() != c:
			say("done, after %d" % (k + 1))
			return
	say("five tries and the card has not moved")


## The mouse's work: the camera turned until the crosshair rests on `at` (pt_ranged.gd).
func aim(at: Vector3) -> void:
	var pc := p.v.player_ctrl
	for _i in 6:
		var ray: Dictionary = p.v._player_aim_ray()
		var f: Vector3 = ray.get("dir", ray.get("forward", Vector3.FORWARD))
		var to: Vector3 = at - (ray.get("from", ray.get("origin", pc.cam.global_position)) as Vector3)
		pc.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
		pc.cam_pitch += atan2(to.y, Vector2(to.x, to.z).length()) - asin(clampf(f.normalized().y, -1.0, 1.0))
		await p.frames(3)
