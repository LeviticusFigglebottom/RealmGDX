extends "res://tests/qa/pt12/px_newcomer.gd"
## QA AUDIT_12, point 1: the opening evening by keys, from New Journey to the way out of the Flagon, twice.
## mode=peace: he waits for dusk, goes in, looks at each page and closes it, tries Q and the lock, talks to six people, leaves.
## mode=kill:  the same as far as the room; then he strikes the nearest guest until he falls and once more, watches the room for 40 s,
##             goes out by the door and stands in the square for 120 s: who comes, what is owed.
## Written down for each thing the owner named on 25 December. seed=N preset=<id> mode=peace|kill arm=N (Q presses first)
var mode := "peace"
var hale := false
var who := ""
var la: RealmLauncher
var sc: Node
var b: Variant
var pc: PlayerController
var a: RigActor
var arms := {}


func ev(t: String) -> void:
	print("[ev %s] %s" % [clk(), t])


func clk() -> String:
	if b != null and is_instance_valid(sc) and la.active_scene_id == "inn":
		var m := posmod(int(b.store.tick), 1440)
		return "inn %02d:%02d" % [m / 60, m % 60]
	return p.clock_str()


func fr(n: int) -> void:
	for _i in n:
		await process_frame


func ph(n: int) -> void:
	for _i in n:
		await physics_frame


func tap(k: String, hold := 3) -> void:
	for on: bool in [true, false]:
		p.raw_key(int(PT.KEYS[k]) if PT.KEYS.has(k) else KEY_0 + int(k), on)
		await fr(hold)
	await fr(8)


func btn(i: int, on: bool) -> void:
	var mb := InputEventMouseButton.new()
	mb.button_index = i as MouseButton
	mb.pressed = on
	Input.parse_input_event(mb)
	await process_frame


func joy(bi: int) -> void:
	for on: bool in [true, false]:
		var je := InputEventJoypadButton.new()
		je.button_index = bi as JoyButton
		je.pressed = on
		je.pressure = 1.0 if on else 0.0
		Input.parse_input_event(je)
		await ph(4)


func up() -> InputEventMouseButton:
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = false
	return mb


func turn_to(at: Vector3) -> void:
	var to := at - a.global_position
	pc.cam_yaw = atan2(-to.x, -to.z)


func hand() -> String:
	var w := a.weapon
	if w == null or not is_instance_valid(w):
		return "nothing (family '%s')" % a.family
	return "%s / %s / family '%s'" % [w.get_meta(&"archetype", w.name), w.get_meta(&"material_tier", "?"), a.family]


## W held for a second: does he move? (the owner's "controls dead after closing a menu")
func moves() -> float:
	var best := 0.0
	for deg: float in [0.0, 90.0, 180.0, 270.0]:
		pc.cam_yaw += deg_to_rad(deg)
		var from := a.global_position
		p.raw_key(KEY_W, true)
		await ph(35)
		p.raw_key(KEY_W, false)
		await ph(10)
		best = maxf(best, Vector2(a.global_position.x - from.x, a.global_position.z - from.z).length())
		if best > 0.5:
			break
	return best


func people() -> Array:
	var out: Array = []
	for id: Variant in b.npcs:
		var n: RigActor = b.npcs[id]
		if n != null and is_instance_valid(n) and n.is_present():
			out.append(n)
	out.sort_custom(func(x: RigActor, y: RigActor) -> bool: return x.global_position.distance_to(a.global_position) < y.global_position.distance_to(a.global_position))
	return out


func nm(n: RigActor) -> String:
	return b.store.first_name(n.actor_id)


func walk_up(n: RigActor, stop := 1.6, max_ms := 25000) -> float:
	var t := Time.get_ticks_msec()
	var best := INF
	var bt := t
	var off := 0.0
	p.raw_key(KEY_W, true)
	var d := INF
	while Time.get_ticks_msec() - t < max_ms and la.active_scene_id == "inn":
		var to := n.global_position - a.global_position
		d = Vector2(to.x, to.z).length()
		if d < stop:
			break
		if d < best - 0.25:
			best = d
			bt = Time.get_ticks_msec()
			off = 0.0
		elif Time.get_ticks_msec() - bt > 1000:
			off = {0.0: 65.0, 65.0: -65.0, -65.0: 115.0, 115.0: -115.0, -115.0: 0.0}[off]
			bt = Time.get_ticks_msec()
			best = d + 1.0
		var dir := Vector2(to.x, to.z).rotated(deg_to_rad(off))
		pc.cam_yaw = atan2(-dir.x, -dir.y)
		await physics_frame
	p.raw_key(KEY_W, false)
	turn_to(n.global_position)
	await fr(6)
	return d


func into_flagon() -> bool:
	var e := FlagonDoor.of(p.v).entry()
	var out_at: Vector3 = (e["door"] as Vector3) + (e["out_dir"] as Vector3) * 1.2
	var how := await p.go(out_at, 0.5)
	p.look_at(e["door"])
	await p.idle(0.6)
	ev("at the Flagon's door (%s): '%s'" % [how, p.hud_prompt()])
	await p.key("E")
	var t := Time.get_ticks_msec()
	while la.active_scene_id != "inn" and Time.get_ticks_msec() - t < 60000:
		await process_frame
	if la.active_scene_id != "inn":
		ev("E did not take him in: %s %s" % [p.panel(), p.card_text()])
		return false
	await bind()
	ev("in after %d ms" % (Time.get_ticks_msec() - t))
	return true


func bind() -> void:
	var t := Time.get_ticks_msec()
	while (la.is_veiled() or la.active_world == null) and Time.get_ticks_msec() - t < 60000:
		await process_frame
	sc = la.active_world
	b = sc.bubble
	pc = sc.pc
	a = pc.actor
	await fr(60)


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("mode="):
			mode = s.trim_prefix("mode=")
		elif s == "hale=1":
			hale = true
		elif s.begins_with("who="):
			who = s.trim_prefix("who=")
	p = PT.new(self, "py_evening_%s_%d" % [mode, OS.get_process_id()])
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	la = p.j.launcher
	var ta := Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(p.v) and Time.get_ticks_msec() - ta < 60000:
		await p.idle(0.2)
	await p.key("ENTER")
	await p.idle(1.5)
	await p.close_all()
	var vop: Dictionary = ValleyOpening.of(p.v).result_for(p.v.local_slot)
	ev("arrived. background %s, tie %s, hook '%s', goal '%s'" % [(p.v.session.journey.get("background", {}) as Dictionary).get("id", ""), JSON.stringify(vop.get("tie", {})).left(160), vop.get("hook", ""), p.goal()])
	await wait_key(18.2)
	await p.close_all()
	if not await into_flagon():
		quit(1)
		return
	ev("he sees: %s" % " | ".join(on_screen()).left(1600))
	ev("in hand on entering: %s; people in the room: %s" % [hand(), str(people().map(func(n: RigActor) -> String: return "%s %s %.1fm" % [nm(n), n.get(&"mode"), n.global_position.distance_to(a.global_position)]))])
	await q_round("in the room")
	if mode == "probe":
		var v0: RigActor = people()[0]
		await walk_up(v0, 1.5)
		for k in 12:
			if k == 5:
				await lock_try("in the probe")
			var st: Array = []
			await btn(MOUSE_BUTTON_LEFT, true)
			for _q in 20:
				await physics_frame
				st.append(a.fsm.state)
				if _q == 4:
					Input.parse_input_event(up())
			ev("click %d: act pressed %s, enabled %s, swallow %s, stance_switch %s, winded %s, yielded %s sitting '%s' climbing %s, stamina %.0f, hp %.0f, swing %d, states %s, %s hp %.0f" % [k, Input.is_action_pressed(&"attack"), pc.input_enabled, pc.mouse_owner.swallowing_buttons() if pc.mouse_owner != null else "-", a._stance_switch, a.vitals.is_winded(), a.yielded, a.sitting, a.climbing(), a.vitals.stamina, a.hp, a.fsm.swing_id, str(st), nm(v0), v0.hp])
			await ph(20)
	elif mode == "small":
		for k: String in ["5", "6", "7", "TAB", "TAB", "4", "3"]:
			await tap(k)
			await fr(20)
			ev("key %s: the readied spell is %s; screen: %s" % [k, sc.SPELLS[sc.spell].name, " | ".join(on_screen()).left(220)])
		await tap("SPACE")
		await fr(40)
		for pb: Array in [["START", JOY_BUTTON_START], ["DOWN", JOY_BUTTON_DPAD_DOWN], ["DOWN", JOY_BUTTON_DPAD_DOWN], ["B", JOY_BUTTON_B], ["BACK", JOY_BUTTON_BACK], ["DOWN", JOY_BUTTON_DPAD_DOWN], ["RB", JOY_BUTTON_RIGHT_SHOULDER], ["B", JOY_BUTTON_B]]:
			await joy(pb[1])
			await fr(40)
			var fo := root.gui_get_focus_owner()
			ev("pad %s: focus %s, input %s, menu %s, screens %s" % [pb[0], str(fo.name) if fo != null else "none", pc.input_enabled, sc.menu.visible, sc.world_hud.is_screens_open()])
		await walk_up(people()[0], 1.4)
		await joy(JOY_BUTTON_X)
		await fr(60)
		for _k in 3:
			var f2 := root.gui_get_focus_owner()
			ev("pad in a talk: panel %s, focus %s" % [sc.panel.visible, (f2 as Button).text if f2 is Button else str(f2)])
			await joy(JOY_BUTTON_DPAD_DOWN)
			await fr(20)
		await joy(JOY_BUTTON_A)
		await fr(60)
		ev("pad A: %s" % texts(sc.panel).left(300))
		await joy(JOY_BUTTON_B)
		await fr(60)
		await joy(JOY_BUTTON_B)
		await fr(60)
		ev("pad B twice: panel %s, input %s, W moves %.2f" % [sc.panel.visible, pc.input_enabled, await moves()])
	elif mode == "gear":
		await gear()
	elif mode == "peace":
		await peace()
	else:
		await violence()
	ev("==== errors of the game %d %s" % [p.trap.count, str(p.trap.lines).left(2500)])
	quit(0)


## Q eight times: what comes into his hand must be his.
func q_round(where: String) -> void:
	var pg := SceneGear.for_slot(p.v.local_slot if la.active_scene_id != "inn" else int(sc.local_slot), sc.get("item_ledger") if la.active_scene_id == "inn" else null)
	var own: Array = []
	for i in range(1, 5):
		var c := QuickBar.cell(pg, i)
		own.append(String(c.get("title", "-")) if not c.is_empty() else "-")
	var seen: Array = []
	for _i in 6:
		await tap("Q")
		await fr(70)
		seen.append(hand())
	ev("%s Q x6: %s || his quick bar: %s" % [where, " > ".join(seen), str(own)])


func pages() -> void:
	for k: String in ["I", "J", "K", "M", "P", "L", "U", "O", "SEMICOLON", "APOSTROPHE", "F1", "ESC"]:
		var before: Array = on_screen()
		await tap(k)
		await fr(40)
		var opened := on_screen().filter(func(x: String) -> bool: return not before.has(x))
		var modal: bool = not pc.input_enabled
		var foc := root.gui_get_focus_owner()
		var fo := String(foc.name) if foc != null else "none"
		await tap("ESC") if modal else await tap(k)
		await fr(30)
		if not pc.input_enabled:
			await tap("ESC")
			await fr(30)
		var m := await moves()
		ev("page %s: modal %s, focus '%s', %d new texts: %s || closed: input %s, W moves him %.2f m%s" % [k, modal, fo, opened.size(), " | ".join(opened).left(150), pc.input_enabled, m, "  <<<<< DEAD" if m < 0.3 else ""])


func lock_try(where: String) -> void:
	await btn(MOUSE_BUTTON_MIDDLE, true)
	await fr(3)
	await btn(MOUSE_BUTTON_MIDDLE, false)
	await fr(10)
	ev("lock-on %s: target '%s'" % [where, pc.lock.target_id])


func peace() -> void:
	if not OS.get_cmdline_user_args().has("pages=0"):
		await pages()
	var near := people()
	if not near.is_empty():
		await walk_up(near[0], 2.4)
		await lock_try("on the nearest guest (%s)" % nm(near[0]))
		await lock_try("again (release)")
	var done := 0
	for n: RigActor in people():
		if done >= 7 or la.active_scene_id != "inn":
			break
		if n.is_down():
			continue
		done += 1
		var d := await walk_up(n)
		var pr := String(sc.hud.prompt_text())
		await tap("E")
		await fr(40)
		var pn: Variant = sc.panel
		if not bool(pn.visible):
			ev("%s at %.1f m: prompt '%s', E opens nothing" % [nm(n), d, pr])
			continue
		ev("%s at %.1f m, prompt '%s': %s" % [nm(n), d, pr, texts(pn).left(700)])
		var cam := root.get_camera_3d()
		var last := cam.global_transform
		var cuts := 0
		for ch: String in ["1", "2", "3"]:
			await tap(ch)
			for _f in 60:
				await process_frame
				if la.active_scene_id != "inn" or not is_instance_valid(pn):
					break
				cam = root.get_camera_3d()
				if cam.global_transform.origin.distance_to(last.origin) > 0.25:
					cuts += 1
				last = cam.global_transform
			if la.active_scene_id != "inn" or not is_instance_valid(pn) or not bool(pn.visible):
				break
			ev("   %s: %s" % [ch, texts(pn).left(520)])
		if la.active_scene_id != "inn":
			ev("the talk led him out of the inn")
			return
		ev("   camera leaps over 25 cm in one frame in this talk: %d" % cuts)
		for _e in 3:
			if bool(pn.visible):
				await tap("ESC")
				await fr(30)
		if sc.menu != null and sc.menu.visible:
			await tap("ESC")
		ev("   after the talk W moves him %.2f m; pinned: %s" % [await moves(), pin()])
	ev("everybody asked; what still stands on the screen: %s" % " | ".join(on_screen()).left(700))
	ev("journal's quests in here: %s" % quests_in())
	await leave()
	await square(25.0)


func pin() -> String:
	var ql: Variant = sc.get("quest_log")
	return String(ql.get_pinned_quest_id(int(sc.local_slot))) if ql != null else "-"


func quests_in() -> String:
	var ql: Variant = sc.get("quest_log")
	if ql == null:
		return "-"
	var out: Array = []
	for r: Variant in ql.get_entries(int(sc.local_slot), "active"):
		out.append("%s: %s" % [r.get("title", r.get("quest_id", "?")), r.get("objective", "")])
	return str(out)


func violence() -> void:
	var c: Array = people().filter(func(n: RigActor) -> bool: return not n.get(&"guard") and String(n.get(&"mode")) == "seat")
	if c.is_empty():
		ev("nobody sits here")
		return
	var vic: RigActor = c[0]
	for n: RigActor in people():
		if nm(n) == who:
			vic = n
	ev("he goes for %s, %s, in hand %s" % [nm(vic), vic.get(&"mode"), hand()])
	await walk_up(vic, 1.0, 12000)
	await lock_try("on the victim")
	var tpose := {}
	var worst_air := {}
	var stam: Array = []
	var near_n := 0
	var far := 0
	var swings := 0
	var fell := ""
	var hits: Array = []
	var last_id := a.fsm.swing_id
	var t0 := Engine.get_physics_frames()
	var tries := 0
	while Engine.get_physics_frames() - t0 < 60 * 75 and not vic.dead and not a.is_down():
		tries += 1
		if tries == 9 and hits.is_empty():
			ev("eight cuts at %s from %.2f m and not a scratch; he turns to whoever stands" % [nm(vic), a.global_position.distance_to(vic.global_position)])
			for n: RigActor in people():
				if String(n.get(&"mode")) == "stand" and not n.get(&"guard"):
					vic = n
					break
			pc.lock.clear()
			await walk_up(vic, 1.0, 12000)
		if a.global_position.distance_to(vic.global_position) > 1.8:
			far += 1
			await walk_up(vic, 1.1, 2500)
		near_n += 1
		turn_to(vic.global_position)
		var chest := vic.global_position + Vector3(0, 0.15 if vic.is_down() else (0.8 if vic.sitting != &"" else 1.2), 0)
		pc.cam_pitch = atan2(chest.y - (a.global_position.y + 1.6), maxf(0.4, Vector2(chest.x - a.global_position.x, chest.z - a.global_position.z).length()))
		var hp0 := vic.hp
		p.mouse(MOUSE_BUTTON_LEFT, true)
		for q in 38:
			await physics_frame
			if q == 4:
				p.mouse(MOUSE_BUTTON_LEFT, false)
			for n: RigActor in people():
				if not n.is_down() and n.anim.air_w > 0.35:
					tpose[nm(n)] = int(tpose.get(nm(n), 0)) + 1
					worst_air[nm(n)] = maxf(float(worst_air.get(nm(n), 0.0)), n.anim.air_w)
			if a.anim.air_w > 0.35:
				tpose["HIMSELF"] = int(tpose.get("HIMSELF", 0)) + 1
		if a.fsm.swing_id != last_id:
			swings += a.fsm.swing_id - last_id
			last_id = a.fsm.swing_id
			stam.append(roundi(a.vitals.stamina))
		if hale:
			a.vitals.hp = a.vitals.max_hp                  # HARNESS (hale=1): so that the killing is seen to its end
		if vic.hp < hp0:
			hits.append(roundi(hp0 - vic.hp))
		if fell == "" and vic.is_down():
			fell = "%s down after %.1f s and %d swings, blows %s, dead %s" % [nm(vic), (Engine.get_physics_frames() - t0) / 60.0, swings, str(hits), vic.dead]
			ev(fell)
			await fr(20)
			ev("   may die %s; the screen then: %s" % [vic.call(&"may_die") if vic.has_method(&"may_die") else "?", " | ".join(on_screen().filter(func(x: String) -> bool: return x.length() > 22)).left(600)])
			t0 = Engine.get_physics_frames() - 60 * 55
	p.raw_key(KEY_W, false)
	if vic.is_down() and not vic.dead:
		await finish_him(vic)
	ev("(ticks within 2.2 m %d, farther %d) the fight: %d swings, stamina at each begin %s; victim dead %s; he has %d health; arms-out frames (air_w>0.35): %s worst %s" % [near_n, far, swings, str(stam), vic.dead, roundi(a.vitals.hp), str(tpose), str(worst_air)])
	var modes: Array = []
	for _s in 12:
		await ph(300)
		if a.is_down() or la.active_scene_id != "inn":
			break
		modes.append(str(people().map(func(n: RigActor) -> String: return "%s:%s%s %.1fm %s%s" % [nm(n), n.get(&"mode"), "(DEAD)" if n.dead else ("(down)" if n.is_down() else ""), n.global_position.distance_to(a.global_position), "foe=him " if n.get(&"foe") == a else "", "swings %d" % n.fsm.swing_id])) + " || his health %d, panel %s: %s" % [roundi(a.vitals.hp), sc.panel.visible, " | ".join(on_screen().filter(func(x: String) -> bool: return x.length() > 22)).left(260)])
	for m: String in modes:
		ev("room each 5 s: %s" % m)
	if vic.dead and la.active_scene_id == "inn":
		ev("who is at him, and what stands between: %s" % between_all())
		var fr1 := a.global_position                            # he steps out into the open floor, where he came in, and stands there 25 s
		await walk_open(b.spawn_at)
		var hp1 := a.vitals.hp
		for _s in 5:
			await ph(300)
			ev("in the open, %.1f m from there: %s || his health %.0f (%.0f before), down %s, arrested or spoken to %s" % [fr1.distance_to(a.global_position), between_all(), a.vitals.hp, hp1, a.is_down(), sc.panel.visible])
			if a.is_down() or sc.panel.visible:
				ev("   %s" % " | ".join(on_screen()).left(700))
				break
	ev("he has %d health, down %s, scene %s; screen: %s" % [roundi(a.vitals.hp) if is_instance_valid(a) else -1, a.is_down() if is_instance_valid(a) else "?", la.active_scene_id, " | ".join(on_screen()).left(1200)])
	ev("deeds: %s" % str((b.deed_log as Array).map(func(d: Dictionary) -> String: return "%s w%d" % [d.get("kind_name", "?"), (d.get("witnesses", []) as Array).size()])))
	if a.is_down():
		await ph(60 * 20)
		ev("20 s after he fell: scene %s, screen: %s" % [la.active_scene_id, " | ".join(on_screen()).left(1200)])
	if la.active_scene_id == "inn":
		await lock_try("after the killing, with bystanders about")
		await leave()
	await square(150.0)


func leave() -> void:
	p.raw_key(KEY_W, true)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 30000 and la.active_scene_id == "inn" and is_instance_valid(a):
		var to: Vector3 = b.spawn_at - a.global_position
		pc.cam_yaw = atan2(-to.x, -to.z)
		await physics_frame
		if Vector2(to.x, to.z).length() < 0.8:
			break
	p.raw_key(KEY_W, false)
	var pr := ""
	for q in 8:                      # he looks round until the words of the door are there
		pc.cam_yaw += TAU / 8.0
		await fr(20)
		pr = String(sc.hud.prompt_text())
		if pr.containsn("step out") or pr.containsn("leave") or pr.containsn("outside") or pr.containsn("square"):
			break
	await tap("E")
	await fr(90)
	if la.active_scene_id == "inn" and not la.is_veiled():
		ev("E at the way out (%s) did nothing; he is %.1f m from it; screen %s. HARNESS lets him out" % [pr, a.global_position.distance_to(b.spawn_at), " | ".join(on_screen()).left(500)])
		la.leave_interior_veiled({})
	else:
		ev("out by the door: '%s'" % pr)
	t = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 120000 and not (la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done):
		await process_frame
	p.v = la.active_world as LivingValley
	await p.idle(3.0)


func square(secs: float) -> void:
	if p.v == null or not is_instance_valid(p.v):
		ev("no valley outside")
		return
	var law := ValleyLaw.of(p.v.session)
	var s := p.v.local_slot
	ev("outside: goal '%s'; bounty %d; hp %d; screen: %s" % [p.goal(), law.bounty(s), roundi(p.v.player_actor.hp), " | ".join(on_screen()).left(900)])
	var t := Time.get_ticks_msec()
	var last := ""
	while Time.get_ticks_msec() - t < int(secs * 1000.0):
		await p.idle(5.0)
		var near: Array = []
		for o: Dictionary in p.v._deeds_presenter().observers():
			var d := p.v.player_actor.global_position.distance_to(o.pos)
			if d < 14.0:
				near.append("%s %.0fm" % [o.get("name", o.id), d])
		var now := "panel '%s' card '%s' bounty %d down %s near %s" % [p.panel(), p.card_text().left(400), law.bounty(s), p.v.player_actor.is_down(), str(near.slice(0, 5))]
		if now != last:
			last = now
			ev("+%d s: %s" % [(Time.get_ticks_msec() - t) / 1000, now])
		if p.panel() != "":
			ev("somebody has him: %s" % " | ".join(on_screen()).left(900))
			break
	ev("in the end: goal '%s', quests %s, purse %d" % [p.goal(), str(p.quests()).left(500), p.purse()])
	for k: String in ["J", "I"]:
		await p.key(k)
		await p.idle(1.0)
		ev("page %s: %s" % [k, " | ".join(on_screen()).left(1000)])
		await p.close_all()


## The lead's order of 29 December: the pack's page with something DONE on it, then: does he walk, turn his blade, talk?
func gear() -> void:
	await check("before any page")
	for row: Array in [["Put away"], ["Take in hand", "Wield", "Equip", "Take up"], ["Put away"], ["Take in hand", "Wield", "Equip", "Take up"]]:
		await tap("I")
		await fr(50)
		var texts_: Array = []
		var hit := ""
		for x: Button in root.find_children("*", "Button", true, false):
			if x.is_visible_in_tree() and not x.disabled:
				texts_.append(x.text)
				if hit == "" and row.any(func(w: String) -> bool: return x.text.containsn(w)):
					hit = x.text
					x.pressed.emit()                                  # (as a click sends it)
		await fr(50)
		await tap("ESC")
		await fr(40)
		await check("pack: looked for %s, pressed '%s'%s" % [str(row), hit, "" if hit != "" else " of " + str(texts_).left(700)])
	await tap("Q")
	await fr(70)
	await check("after Q")


func check(what: String) -> void:
	var m := await moves()
	var s0 := a.fsm.swing_id
	for _k in 2:
		p.mouse(MOUSE_BUTTON_LEFT, true)
		await ph(6)
		p.mouse(MOUSE_BUTTON_LEFT, false)
		await ph(50)
	var talk := false
	var n: RigActor = people()[0]
	await walk_up(n, 1.5, 6000)
	await tap("E")
	await fr(50)
	talk = bool(sc.panel.visible)
	for _e in 2:
		if bool(sc.panel.visible):
			await tap("ESC")
			await fr(30)
	ev("%s: walks %.2f m, %d swings of 2, talk %s, in hand %s, input %s%s" % [what, m, a.fsm.swing_id - s0, talk, hand(), pc.input_enabled, "   <<<<< DEAD" if m < 0.3 else ""])


## One who lies at his feet, killed as a player who means it does it: the lock let go, a step off his middle, the eye on his trunk, an edge
## in the hand, breath in the lungs (HARNESS: stamina filled), up to eight cuts.
func finish_him(vic: RigActor) -> void:
	var want := [1.2, 1.0, 0.8, 1.2, 1.0, 0.8, 1.2, 1.0, 0.8, 1.0]
	for k in want.size():
		if vic.dead or not vic.is_down() or a.is_down():
			break
		if pc.lock.target_id != "":
			pc.lock.clear()                                                # (the middle button)
		var mid := RigActor._middle_of(vic)
		var off := Vector3(a.global_position.x - mid.x, 0, a.global_position.z - mid.z)
		var t := 0
		while absf(off.length() - float(want[k])) > 0.08 and t < 150:       # by keys: W toward him, S away
			var back := off.length() < float(want[k])
			pc.cam_yaw = atan2(off.x, off.z)
			p.raw_key(KEY_W if back else KEY_S, false)
			p.raw_key(KEY_S if back else KEY_W, true)
			await physics_frame
			t += 1
			off = Vector3(a.global_position.x - mid.x, 0, a.global_position.z - mid.z)
		p.raw_key(KEY_W, false)
		p.raw_key(KEY_S, false)
		await ph(6)
		mid = RigActor._middle_of(vic)
		pc.cam_yaw = atan2(a.global_position.x - mid.x, a.global_position.z - mid.z)
		pc.cam_pitch = -0.6
		await ph(12)
		off = Vector3(a.global_position.x - mid.x, 0, a.global_position.z - mid.z)
		a.vitals.stamina = 100.0
		if hale:
			a.vitals.hp = a.vitals.max_hp
		var c0 := vic.finish_cuts
		var sw := a.fsm.swing_id
		var said := "%.2f m off his trunk, trunk %.2f m over the hero's feet, looked at %s, may strike %s, lies since %.1f s" % [off.length(), mid.y - a.global_position.y, a._looks_at_fallen(), a._may_strike(vic), vic.downed_t]
		p.mouse(MOUSE_BUTTON_LEFT, true)
		await ph(6)
		p.mouse(MOUSE_BUTTON_LEFT, false)
		var dirs := {}
		var tip := INF
		var sh := (a.rig.bones[&"upper_arm_r"] as Node3D).global_position
		var rq := PhysicsRayQueryParameters3D.create(sh, mid, 1)
		rq.exclude = [a.get_rid(), vic.get_rid()]
		var bh := a.get_world_3d().direct_space_state.intersect_ray(rq)
		var between: String = "nothing" if bh.is_empty() else "%s/%s at %.2f m of %.2f" % [(bh.collider as Node).get_parent().name, (bh.collider as Node).name, sh.distance_to(bh.position), sh.distance_to(mid)]
		for _i in 45:
			await physics_frame
			if a.fsm.is_busy():
				dirs["%s/%s" % [a.fsm.dir, a.fsm.clip]] = true
				var seg := a._segment()
				tip = minf(tip, Geometry3D.get_closest_point_to_segment(mid, seg[0], seg[1]).distance_to(mid))
		ev("the fallen, cut %d: between shoulder and trunk: %s; %s -> swings %d %s, the blade came within %.2f m of his middle, cuts on him %d (+%d), dead %s, still down %s, last blow %s" % [k + 1, between, said, a.fsm.swing_id - sw, str(dirs.keys()), tip, vic.finish_cuts, vic.finish_cuts - c0, vic.dead, vic.is_down(), str(vic.last_hit).left(160)])


func between_all() -> String:
	var out: Array = []
	for n: RigActor in people():
		if n.get(&"foe") != a or n.is_down():
			continue
		var from := n.global_position + Vector3(0, 0.45, 0)
		var q := PhysicsRayQueryParameters3D.create(from, a.global_position + Vector3(0, 0.45, 0), 1)
		q.exclude = [n.get_rid(), a.get_rid()]
		var h := n.get_world_3d().direct_space_state.intersect_ray(q)
		out.append("%s %s %.1fm speed %.2f swings %d, between: %s" % [nm(n), n.get(&"mode"), n.global_position.distance_to(a.global_position), n.velocity.length(), n.fsm.swing_id, "nothing" if h.is_empty() else "%s/%s at %.1f m" % [(h.collider as Node).get_parent().name, (h.collider as Node).name, from.distance_to(h.position)]])
	return " ; ".join(out)


## By keys toward `at`, feeling round what stands in the way.
func walk_open(at: Vector3) -> void:
	var t := Engine.get_physics_frames()
	var best := INF
	var bt := t
	var off := 0.0
	p.raw_key(KEY_W, true)
	while Engine.get_physics_frames() - t < 60 * 20 and la.active_scene_id == "inn" and not a.is_down():
		var to := at - a.global_position
		var d := Vector2(to.x, to.z).length()
		if d < 1.2:
			break
		if d < best - 0.25:
			best = d
			bt = Engine.get_physics_frames()
			off = 0.0
		elif Engine.get_physics_frames() - bt > 60:
			off = {0.0: 65.0, 65.0: -65.0, -65.0: 115.0, 115.0: -115.0, -115.0: 0.0}[off]
			bt = Engine.get_physics_frames()
			best = d + 1.0
		var dir := Vector2(to.x, to.z).rotated(deg_to_rad(off))
		pc.cam_yaw = atan2(-dir.x, -dir.y)
		await physics_frame
	p.raw_key(KEY_W, false)
