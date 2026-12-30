extends "res://tests/qa/pt13/py_evening.gd"
## QA AUDIT_13: one whole evening and the morning after by keys, as a new player lives it: the street until dusk, in at the Flagon's door,
## Marta, the kettle, the dice, the songs, the peddler, the bounty post, F5 and F9 in the room, the room for the night asked of Marta and
## taken, the morning, the horse, the ride to the barrow, a fight below, F5 and F9 there, up again, title and Continue. After each thing: does
## he walk? HARNESS: in the morning the horse is granted; 40 m short of the barrow he is set to its door if the ride brought him no nearer.
## seed=N  preset=<id>
const ModalCardT := preload("res://ui/kit/modal_card.gd")
var bad := 0
var row := 0


func shows(t: String) -> void:
	row += 1
	ev("%d. %s" % [row, t])


func walks(after: String) -> void:
	if la.active_scene_id == "inn":
		var m := await moves()
		if m < 0.3:
			bad += 1
		ev("   after %s he walks %.2f m, input %s%s" % [after, m, pc.input_enabled, "   <<<<< DEAD" if m < 0.3 else ""])
	else:
		var h := p.v.player_actor
		var best := 0.0
		for d: float in [0.0, 90.0, 180.0, 270.0]:
			p.v.player_ctrl.cam_yaw += deg_to_rad(d)
			var f := h.global_position
			p.raw_key(KEY_W, true)
			await p.idle(0.8)
			p.raw_key(KEY_W, false)
			best = maxf(best, Vector2(h.global_position.x - f.x, h.global_position.z - f.z).length())
			if best > 0.5:
				break
		if best < 0.3:
			bad += 1
		ev("   after %s he walks %.2f m%s" % [after, best, "   <<<<< DEAD, panel '%s'" % p.panel() if best < 0.3 else ""])


func purse_in() -> String:
	var jp := InnJourneyPurse.find(sc)
	return "%s" % (str(sc.hearth_activities.get_slot_silver(int(sc.local_slot))) if sc.hearth_activities != null else str(jp))


## The way a person sees with his eyes: over a grid of 0.2 m, a body's width kept from everything that stands (his own floor only).
func way_to(at: Vector3, stop: float, round_people := true) -> Array[Vector3]:
	var sp := a.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = 1.3
	var o := a.global_position
	var step := 0.2
	var no: Array[RID] = [a.get_rid()]
	for n0: RigActor in people():                          # (round them where there is room, else through where they stand)
		if not round_people:
			no.append(n0.get_rid())
	var was := {Vector2i.ZERO: Vector2i.ZERO}
	var line: Array[Vector2i] = [Vector2i.ZERO]
	var i := 0
	var end := Vector2i(9999, 0)
	var near := INF
	while i < line.size() and i < 30000:
		var c := line[i]
		i += 1
		var q := o + Vector3(c.x * step, 0, c.y * step)
		var d := Vector2(q.x - at.x, q.z - at.z).length()
		if d < near:
			near = d
			end = c
		if d < stop:
			break
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var k := c + n
			if was.has(k):
				continue
			var qp := PhysicsShapeQueryParameters3D.new()
			qp.shape = cap
			qp.collision_mask = 1
			qp.exclude = no
			qp.transform = Transform3D(Basis.IDENTITY, o + Vector3(k.x * step, 0.32 + cap.height * 0.5, k.y * step))
			if sp.intersect_shape(qp, 1).is_empty():
				was[k] = c
				line.append(k)
	var out: Array[Vector3] = []
	if end.x == 9999:
		return out
	while end != Vector2i.ZERO:
		out.push_front(o + Vector3(end.x * step, 0, end.y * step))
		end = was[end]
	return out


func to_point(at: Vector3, stop: float) -> float:
	for _t in 4:
		var way := way_to(at, stop)
		if way.is_empty() or Vector2(way[-1].x - at.x, way[-1].z - at.z).length() > stop + 0.4:
			ev("   no way round the people to it (as near as %.1f m); he pushes through" % (Vector2(way[-1].x - at.x, way[-1].z - at.z).length() if not way.is_empty() else -1.0))
			way = way_to(at, stop, false)
		p.raw_key(KEY_W, true)
		var k := 0
		var t := Engine.get_physics_frames()
		while k < way.size() and Engine.get_physics_frames() - t < 60 * 15 and la.active_scene_id == "inn":
			var to: Vector3 = way[k] - a.global_position
			if Vector2(to.x, to.z).length() < 0.25:
				k += 1
				continue
			pc.cam_yaw = atan2(-to.x, -to.z)
			await physics_frame
		p.raw_key(KEY_W, false)
		await ph(6)
		if k < way.size():
			ev("   stuck at %s before %s: %s" % [str(a.global_position.snappedf(0.1)), str(way[k].snappedf(0.1)), str(people().filter(func(n: RigActor) -> bool: return n.global_position.distance_to(a.global_position) < 1.2).map(func(n: RigActor) -> String: return "%s %.1f m" % [nm(n), n.global_position.distance_to(a.global_position)]))])
		if Vector2(at.x - a.global_position.x, at.z - a.global_position.z).length() < stop + 0.3:
			break
	turn_to(at)
	await fr(12)
	return Vector2(at.x - a.global_position.x, at.z - a.global_position.z).length()


## By key, or with `pad` in the arguments by the pad's button.
func press_(key: Key, button: JoyButton) -> void:
	var by_pad := OS.get_cmdline_user_args().has("pad")
	for on: bool in [true, false]:
		if by_pad:
			var je := InputEventJoypadButton.new()
			je.button_index = button
			je.pressed = on
			je.pressure = 1.0 if on else 0.0
			Input.parse_input_event(je)
		else:
			p.raw_key(key, on)
		await fr(4)
	await fr(4)


func stations() -> void:
	var one := ""
	for s0: String in OS.get_cmdline_user_args():
		if s0.begins_with("only="):
			one = s0.trim_prefix("only=")
	for host: Variant in [sc.hearth_activities, sc.patron_tales_gear]:
		if host == null or not is_instance_valid(host):
			ev("a host of stations is missing")
			continue
		var at: Dictionary = host.call(&"get_station_positions")
		for sid: String in at:
			if one != "" and not sid.contains(one):
				continue
			var d := INF
			for stop: float in [2.2, 1.5, 1.0]:
				d = await to_point(at[sid], stop)
				var it: Dictionary = sc.interaction()
				if String(it.get("station_id", "")) == sid:
					break
			var pr := String(sc.hud.prompt_text())
			var before := purse_in()
			if String(sc.interaction().get("station_id", "")) != sid:
				bad += 1
				ev("   it stands at %s, he at %s" % [str((at[sid] as Vector3).snappedf(0.1)), str(a.global_position.snappedf(0.1))])
				shows("%s: at %.1f m the key means '%s' instead   <<<<<" % [sid, d, pr])
				continue
			await tap("E")
			await fr(40)
			var said: Array = []
			var open_now: bool = sc.is_inn_activity_open() or sc.is_inn_tales_gear_open()
			said.append("open %s: %s" % [open_now, " | ".join(on_screen()).left(500)])
			var card := ModalCardT.of(host as Node) if ModalCardT.of(host as Node) != null else (host as Node).find_child(ModalCardT.NODE_NAME, true, false) as Control
			if card == null or not card.is_visible_in_tree():
				bad += 1
				said.append("NO CARD   <<<<<")
			else:
				var ids: Array = Array(card.call(&"choice_ids"))
				for i in ids.size():
					if sid.contains("guestbook") and i == 2 or not card.is_visible_in_tree():
						break                                        # (its third row sleeps until morning)
					var bt := card.call(&"choice_button", String(ids[i])) as Button
					if bt == null or bt.disabled:
						said.append("row '%s' is off" % ids[i])
						continue
					var tx := bt.text
					var moves_ := 0
					while root.gui_get_focus_owner() != card.call(&"choice_button", String(ids[i])) and moves_ < 12:
						await press_(KEY_DOWN, JOY_BUTTON_DPAD_DOWN)
						moves_ += 1
					var on_it: bool = root.gui_get_focus_owner() == card.call(&"choice_button", String(ids[i]))
					var pu0 := purse_in()
					if on_it:
						await press_(KEY_ENTER, JOY_BUTTON_A)
					else:
						bad += 1
					await fr(60)
					said.append("'%s' (%d times Down, on it %s), Enter -> purse %s to %s: %s" % [tx, moves_, on_it, pu0, purse_in(), " | ".join(on_screen()).right(260)])
			for _e in 3:
				if sc.is_inn_activity_open() or sc.is_inn_tales_gear_open():
					await tap("ESC")
					await fr(25)
			if sc.menu.visible:
				await tap("ESC")
			shows("%s at %.1f m, '%s', purse %s -> %s, shut %s\n        %s" % [sid, d, pr, before, purse_in(), not (sc.is_inn_activity_open() or sc.is_inn_tales_gear_open()), "\n        ".join(said)])
			await walks(sid)


func f5f9(where: String) -> void:
	if la.active_scene_id == "inn":
		var at0 := a.global_position
		var pu := purse_in()
		await tap("F5")
		await fr(120)
		shows("%s F5: %s" % [where, " | ".join(on_screen()).left(300)])
		await moves()
		await tap("F9")
		var t := Time.get_ticks_msec()
		await fr(60)
		while Time.get_ticks_msec() - t < 90000 and (la.is_veiled() or la.active_world == null or not is_instance_valid(la.active_world)):
			await process_frame
		if la.active_scene_id == "inn":
			await bind()
			shows("%s F9: in the inn, %.1f m from where he saved, purse %s (was %s): %s" % [where, at0.distance_to(a.global_position), purse_in(), pu, " | ".join(on_screen()).left(300)])
		else:
			p.v = la.active_world as LivingValley
			shows("%s F9: he is in '%s'" % [where, la.active_scene_id])
	else:
		var q0 := p.v.player_actor.global_position
		var s0 := "purse %d hp %d dungeon %s" % [p.purse(), roundi(p.v.player_actor.hp), p.v._in_dungeon]
		var said: String = await p.save_key()
		await p.idle(3.0)
		var back: String = await p.load_key()
		await p.idle(4.0)
		p.v = la.active_world as LivingValley
		shows("%s F5/F9: %s / %s; %.1f m from there; was %s, is purse %d hp %d dungeon %s" % [where, said, back, q0.distance_to(p.v.player_actor.global_position), s0, p.purse(), roundi(p.v.player_actor.hp), p.v._in_dungeon])
	await walks(where + " F9")


func room() -> bool:
	var pn: Variant = sc.panel
	for _t in 6:
		var marta: RigActor = b.npcs.get(b.store.person_by_key(&"marta"))
		if marta == null:
			break
		await walk_up(marta, 1.7)
		await tap("E")
		await fr(40)
		pn = sc.panel
		if bool(pn.visible) and texts(pn).contains("Marta"):
			break
		await tap("ESC")
		await fr(60)
	shows("Marta: %s" % texts(pn).left(700))
	for want_: String in ["room for the night", "I'll take it"]:
		var hit := false
		for x: Button in (pn as Node).find_children("*", "Button", true, false):
			if x.is_visible_in_tree() and not x.disabled and x.text.contains(want_):
				x.pressed.emit()
				hit = true
				break
		await fr(90)
		ev("   '%s' (row there %s) -> scene '%s': %s" % [want_, hit, la.active_scene_id, texts(pn).left(400) if is_instance_valid(pn) else ""])
		if la.active_scene_id != "inn" or not is_instance_valid(pn):
			break
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 120000 and not (la.active_scene_id != "inn" and la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done and not la.is_veiled()):
		await process_frame
		if Time.get_ticks_msec() - t > 30000 and la.active_scene_id == "inn" and not la.is_veiled():
			return false
	return la.active_world is LivingValley


func _run() -> void:
	ModalCardT.force = true                                   # (what a player with a window gets; INTERFACE's letter of 30 December)
	p = PT.new(self, "pz_night_%d" % OS.get_process_id())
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
	shows("the street: goal '%s'; %s" % [p.goal(), " | ".join(on_screen()).left(700)])
	await walks("the first card")
	await wait_key(18.2)
	await p.close_all()
	if not await into_flagon():
		quit(1)
		return
	shows("the hall: %s" % " | ".join(on_screen()).left(700))
	await stations()
	if Array(OS.get_cmdline_user_args()).any(func(x: String) -> bool: return x.begins_with("only=")):
		ev("TOTAL bad %d; errors of the game %d %s" % [bad, p.trap.count, str(p.trap.lines).left(900)])
		quit(0)
		return
	await tap("J")
	await fr(60)
	shows("his journal in the hall: %s" % " | ".join(on_screen()).left(1500))
	await tap("ESC")
	await fr(20)
	await f5f9("in the hall")
	if la.active_scene_id != "inn" and not await into_flagon():
		ev("not back in the hall")
	var slept := la.active_scene_id == "inn" and await room()
	if not slept:
		bad += 1
		ev("no bed came of it   <<<<<")
		if la.active_scene_id == "inn":
			await tap("ESC")
			la.leave_interior_veiled({})                              # HARNESS
			var t2 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t2 < 120000 and not (la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done):
				await process_frame
	p.v = la.active_world as LivingValley
	await p.idle(5.0)
	shows("the morning: slept %s; %s; goal '%s'; panel '%s'; %s" % [slept, p.place(), p.goal(), p.panel(), " | ".join(on_screen()).left(900)])
	await p.close_all()
	await walks("the night")
	await f5f9("in the morning")
	var m := ValleyMounts.of(p.v)
	if not m.owns_horse(0):
		m.grant_horse(0, "bramble", "earned")                          # HARNESS
	m.saddle_horse(0)
	await p.idle(1.0)
	var hb := m.body(0)
	await p.go(hb.global_position, 2.2, true)
	for _k in 6:
		await p.walk_keys(hb.global_position, 1.4, 4.0)
		p.look_at(hb.global_position)
		await p.idle(0.5)
		if p.hud_prompt().containsn("mount"):
			break
		p.v.player_ctrl.cam_yaw += 0.6
	var pr := p.hud_prompt()
	await p.key("E")
	await p.idle(3.5)
	if not m.is_mounted(0):
		bad += 1
	shows("the horse: '%s' -> mounted %s" % [pr, m.is_mounted(0)])
	await p.close_all()
	var gate := Vector3(-14.0, 0, 136.6)
	var left := await p.seek(gate, 5.0, 90.0)
	shows("the ride to the barrow: %.0f m short, mounted %s, hp %d, %s" % [left, m.is_mounted(0), roundi(p.v.player_actor.hp), p.panel()])
	if m.is_mounted(0):
		await p.key("E")
		await p.idle(2.5)
	await p.close_all()
	if left > 6.0:
		await p.teleport(gate)
	await p.go(gate, 1.0, false)
	p.look_at(Vector3(-14.0, 0, 130.0))
	for q in 8:
		await p.idle(0.5)
		if p.hud_prompt().containsn("go down"):
			break
		p.v.player_ctrl.cam_yaw += TAU / 8.0
	pr = p.hud_prompt()
	await p.key("E")
	await p.idle(6.0)
	shows("the barrow: '%s' -> below %s; %s" % [pr, p.v._in_dungeon, " | ".join(on_screen()).left(500)])
	if p.v._in_dungeon:
		await walks("the stair")
		await f5f9("below")
		for _k in 8:                                                    # on toward the nearest foe until steel meets
			var f := p.nearest_foe(60.0)
			if f.is_empty() or p.v.player_actor.is_down():
				break
			await p.seek(f["pos"], 2.0, 20.0)
			var r: Dictionary = await p.duel("guard", 40.0, "below (start)", 8.0)
			ev("   a fight below: swings %s hits %s kills %s hp %s -> %s downed %s" % [r.swings, r.foe_hits, r.kills, r.hp0, r.hp1, r.downed])
			if int(r.foe_hits) > 0:
				break
		await p.idle(8.0)
		await p.close_all()
		await walks("the fight")
	for k: String in ["J"]:
		await p.key(k)
		await p.idle(1.0)
		shows("his journal in the end: %s" % " | ".join(on_screen()).left(1500))
		await p.close_all()
	shows("in the end: %s, hp %d, purse %d, goal '%s', quests %s" % [p.place(), roundi(p.v.player_actor.hp), p.purse(), p.goal(), str(p.quests()).left(400)])
	ev("TOTAL bad %d; errors of the game %d %s; loads %s" % [bad, p.trap.count, str(p.trap.lines).left(1500), str(p.loads).left(400)])
	quit(0)
