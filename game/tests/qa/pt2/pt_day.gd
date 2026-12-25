extends "res://tests/qa/pt2/pt_firsthour.gd"
## QA playtest 2: the guided road to its end by somebody who does what the card says, step by step: Marta, the night,
## the market and the board, Ser Aldric's lessons, the crag, Bramble, the barrow's mouth. Then a javelin or knife from
## the market's boards, thrown. Run: ... --script res://tests/qa/pt2/pt_day.gd

func after(what: String) -> void:
	var n0 := p.toasts.size()
	await p.idle(1.5)
	note(what, "step '%s' | said %s" % [step(), str(p.toasts.slice(maxi(0, n0 - 2)).map(func(x: Dictionary) -> String: return String(x.text)))])


func lessons() -> void:
	var a := p.v.player_actor
	await p.go(Vector3(29.9, 0, 13.3), 0.3, false)      # "nothing on that post stands up to it": the heavy blow at the straw man
	for _k in 3:
		p.look_at(Vector3(31.4, 0, 13.3))
		await p.frames(4)
		p.mouse(MOUSE_BUTTON_LEFT, true)
		await p.idle(0.8)
		p.mouse(MOUSE_BUTTON_LEFT, false)
		await p.idle(1.5)
	await after("three heavy blows at the straw man: %s" % JSON.stringify(ValleyOrientation.of(p.v).line().state(0).get("progress", {})))
	for bout in 6:
		if step() != "yard":
			return
		var pg: Dictionary = ValleyOrientation.of(p.v).line().state(0).get("progress", {})
		if int(pg.get("guard", 0)) >= 2 and int(pg.get("parry", 0)) >= 1 and int(pg.get("heavy", 0)) >= 1:
			await straw_man()
			continue
		var at: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
		await p.go(at.get("pos", Vector3.ZERO), 1.8)
		await p.key("E")
		await p.idle(0.5)
		await p.close_all()
		if bout % 3 == 1:                          # the heavy blow: the button held for a second, thrice
			for _k in 4:
				var t: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
				if p.v.player_actor.global_position.distance_to(t.pos) > 1.8:
					await p.walk_keys(t.pos, 1.6, 2.0)
				p.look_at(t.pos)
				p.mouse(MOUSE_BUTTON_LEFT, true)
				await p.idle(0.8)
				p.mouse(MOUSE_BUTTON_LEFT, false)
				await p.idle(0.8)
		await p.duel("guard" if bout % 2 == 0 else "parry", 45.0, "Ser Aldric (start)", 14.0)
		await after("bout %d in the yard: %s" % [bout + 1, JSON.stringify(ValleyOrientation.of(p.v).line().state(0).get("progress", {}))])


## The card's last lessons: a bow, then a spell, at the straw man. Q till the weapon is in hand, the button held and let go.
func straw_man() -> void:
	var post := Vector3(31.4, 0, 13.3)
	var hits: Array = []
	p.v.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: hits.append("%s %s %s" % [h.get("source", "?"), h.get("target_id", "?"), h.get("target_kind", "?")]))
	await p.go(Vector3(26.5, 0, 13.4), 0.5)             # west of the row, along it: from nearer than 2.3 m a cast is a touch and counts for nothing
	for want: String in ["recurve_bow", "spell_staff"]:
		var q := 0
		while p.v._active_archetype() != want and q < 6:
			await p.key("Q")
			await p.idle(0.7)
			q += 1
		note("Q x%d for %s" % [q, want], "in hand '%s' | card %s" % [p.v._active_archetype(), card()])
		for _k in 4:
			if step() != "yard" or p.v._active_archetype() != want:
				break
			await aim(Vector3(post.x, 2.75 + 1.1, post.z))
			p.mouse(MOUSE_BUTTON_LEFT, true)
			await p.idle(1.3)
			var st := "state %d draw %.2f" % [int(p.v.player_actor.fsm.state), p.v._bow_draw_t]
			var seq := str(p.v.last_projectile_fired.get("projectile", ""))
			p.mouse(MOUSE_BUTTON_LEFT, false)
			await p.idle(1.5)
			var ray := p.v._player_aim_ray()
			print("      shot: %s, stamina %.0f, at %s, ray %s -> %s, loosed %s from %s toward %s, hits %s" % [st, p.v.player_actor.vitals.stamina, str(p.v.player_actor.global_position), str(ray["origin"]), str(ray["forward"]),
				str(str(p.v.last_projectile_fired.get("projectile", "")) != seq), str(p.v.last_projectile_fired.get("muzzle", "-")), str(p.v.last_projectile_fired.get("aim_point", "-")), str(hits)])
		await after("%s at the straw man: %s" % [want, JSON.stringify(ValleyOrientation.of(p.v).line().state(0).get("progress", {}))])
		if step() != "yard":
			break
	if step() == "yard":
		await aim(Vector3(post.x, 2.75 + 1.1, post.z))
		await p.key("G")
		await p.idle(2.0)
		await after("G at the straw man: %s" % JSON.stringify(ValleyOrientation.of(p.v).line().state(0).get("progress", {})))
	for _k in 6:                                  # the sword again
		if p.v._active_archetype() in ["arming_sword", "sword", "blade"] or p.v._active_archetype().contains("sword"):
			break
		await p.key("Q")
		await p.idle(0.7)


## Aims the crosshair at a point, up and down too (the mouse's job).
func aim(at: Vector3) -> void:
	p.look_at(at)
	var pc := p.v.player_ctrl
	for _k in 4:
		var ray := p.v._player_aim_ray()
		var o: Vector3 = ray["origin"]
		var f: Vector3 = ray["forward"]
		var to := at - o
		var want := atan2(to.y, Vector2(to.x, to.z).length())
		var have := asin(clampf(f.normalized().y, -1.0, 1.0))
		pc.cam_pitch += want - have
		var yw := atan2(-to.x, -to.z)
		pc.cam_yaw += wrapf(yw - atan2(-f.x, -f.z), -PI, PI)
		await p.frames(4)


func bow_probe() -> void:
	var hits: Array = []
	p.v.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: hits.append("%s %s %s %.0f" % [h.get("source", "?"), h.get("target_id", "?"), h.get("target_kind", "?"), float(h.get("damage", 0))]))
	var post := Vector3(31.4, 0, 13.3)
	var o := ValleyOrientation.of(p.v)
	for ev: String in ["at_flagon", "welcomed", "rested", "morning", "bought", "board_read"]:      # HARNESS: the road up to the yard
		o._event(ev)
		o._fact(ev, 1)
		await p.idle(0.3)
	for ev2: String in ["light", "heavy", "guard", "guard", "parry", "parry"]:
		o._lesson(ev2)
		await p.idle(0.3)
	print("   the road stands at '%s' %s | card %s" % [step(), JSON.stringify(o.line().state(0).get("progress", {})), card()])
	await p.go(post + Vector3(-6.0, 0, 3.0), 0.8)
	for n in 6:
		if p.v._active_archetype() == "recurve_bow":
			break
		await p.key("Q")
		await p.idle(0.7)
	for how: String in ["level", "aimed at the chest", "aimed at the chest", "aimed at the head"]:
		var h := 1.1 if how.contains("chest") else 1.6
		p.look_at(post)
		if how != "level":
			await aim(Vector3(post.x, 2.75 + h, post.z))
		var ray := p.v._player_aim_ray()
		hits.clear()
		var ds := []
		var far := 0.0
		var seen := 0
		var near := 999.0
		var last := ""
		var fired0: Dictionary = p.v.last_projectile_fired.duplicate()
		var t9 := Time.get_ticks_msec()
		p.mouse(MOUSE_BUTTON_LEFT, true)
		var down := true
		while Time.get_ticks_msec() - t9 < 4000:
			await p.frames(1)
			if down and Time.get_ticks_msec() - t9 > 1300:
				p.mouse(MOUSE_BUTTON_LEFT, false)
				down = false
				ds.append("%.2f LET GO" % ((Time.get_ticks_msec() - t9) / 1000.0))
			var now := "state %d hand '%s' family %s" % [int(p.v.player_actor.fsm.state), p.v._active_archetype(), str(p.v.player_actor.family)]
			if now != last:
				last = now
				ds.append("%.2f %s draw %.2f" % [(Time.get_ticks_msec() - t9) / 1000.0, now, p.v._bow_draw_t])
			for pr: Node3D in p.v._active_projectiles:
				if is_instance_valid(pr):
					seen += 1
					far = maxf(far, pr.global_position.distance_to(p.v.player_actor.global_position))
					near = minf(near, pr.global_position.distance_to(Vector3(post.x, 3.85, post.z)))
		ds.append("loosed %s" % str(p.v.last_projectile_fired.get("muzzle", "-") if str(p.v.last_projectile_fired) != str(fired0) else "NOTHING"))
		ds.append("arrow seen in %d frames, went %.1f m, passed %.2f m from the straw man's chest" % [seen, far, near])
		var pack: Array = p.v.valley_gear.ledger().list_items(0).filter(func(i: ItemModel) -> bool: return String(i.base_id).contains("arrow") or String(i.base_id).contains("quiver")).map(func(i: ItemModel) -> String: return String(i.base_id))
		ds.append("arrows in the pack %s, notices %s" % [str(pack), str(p.toasts.slice(-2).map(func(x: Dictionary) -> String: return String(x.text)))])
		print("      %s" % str(ds))
		print("      the road: '%s' %s | card %s" % [step(), JSON.stringify(ValleyOrientation.of(p.v).line().state(0).get("progress", {})), card().right(140)])
		print("   bow, %s: ray from %s toward %s | hits %s" % [how, str(ray["origin"]), str(ray["forward"]), str(hits)])


## The spell lesson by distance: G and the staff's own button, from 1.5 to 8 m, inside the rail and outside it.
func spell_probe() -> void:
	var hits: Array = []
	p.v.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: hits.append("%s->%s" % [h.get("source", "?"), h.get("target_id", "?")]))
	p.v.valley_gear.lend_practice_arms("Ser Aldric")
	var o := ValleyOrientation.of(p.v)
	for ev: String in ["at_flagon", "welcomed", "rested", "morning", "bought", "board_read"]:      # HARNESS
		o._event(ev)
		o._fact(ev, 1)
		await p.idle(0.3)
	for ev2: String in ["light", "heavy", "guard", "guard", "parry", "parry"]:
		o._lesson(ev2)
		await p.idle(0.2)
	print("   (the bow lesson is left open, so that the staff stays lent) card %s" % card())
	var chest := Vector3(34.0, 2.75 + 1.1, 13.3)
	for weapon: String in ["spell_staff"]:
		for off: Vector3 in [Vector3(0, 0, 1.5), Vector3(0, 0, -1.6), Vector3(0, 0, -3.0), Vector3(0, 0, -5.0), Vector3(-5.5, 0, 0.2), Vector3(0, 0, 5.0)]:
			await p.teleport(Vector3(chest.x + off.x, 0, chest.z + off.z))
			for _q in 9:
				if p.v._active_archetype() == weapon:
					break
				await p.key("Q")
				await p.idle(1.0)
			for how: String in ["G", "G", "G", "LMB", "LMB"]:
				if weapon == "arming_sword" and how == "LMB":
					continue
				hits.clear()
				var n0 := p.toasts.size()
				await aim(chest)
				var tw := p.v.spell_touch_wanted()
				if how == "G":
					await p.key("G")
				else:
					p.mouse(MOUSE_BUTTON_LEFT, true)
					await p.idle(1.2)
					p.mouse(MOUSE_BUTTON_LEFT, false)
				await p.idle(2.5)
				print("   %s in hand, %s (the game would touch: %s) from %.1f m: hits %s, spell lesson %s, step %s, notices %s" % [p.v._active_archetype(), how, str(tw), p.v.player_actor.global_position.distance_to(Vector3(chest.x, p.v.player_actor.global_position.y, chest.z)), str(hits),
					str((ValleyOrientation.of(p.v).line().state(0).get("progress", {}) as Dictionary).get("spell", 0)), step(), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))])


## The road's last step: to the Sunken Barrow's mouth on Bramble's back, and what there is to do there.
func mouth_probe() -> void:
	var o := ValleyOrientation.of(p.v)
	for ev: String in ["at_flagon", "welcomed", "rested", "morning", "bought", "board_read", "light", "heavy", "guard", "guard", "parry", "parry", "bow", "spell", "crag_clear"]:      # HARNESS
		o._event(ev)
		o._fact(ev, 1)
		await p.idle(0.3)
	var m := ValleyMounts.of(p.v)
	if not m.owns_horse(0):
		m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await p.idle(1.0)
	var bp: Vector3 = p.v.world.barrow_pos
	print("   the road stands at '%s'; mouth at %s; the barrow with a stair is at %s" % [step(), str(bp), str(p.v.world.world_pos(Vector3(p.v.world.anchors.dungeon_portal)))])
	await p.teleport(Vector3(bp.x + 2.0, 0, bp.z - 30.0))
	m.body(0).place(p.v.player_actor.global_position + Vector3(1.6, 0, 0), 0.0)
	await p.idle(2.0)
	var h := p.hud_prompt()
	await p.key("E")
	await p.idle(2.0)
	print("   '%s', E: mounted %s" % [h, str(m.is_mounted(0))])
	var left := await p.walk_keys(bp, 3.0, 20.0)
	await p.idle(2.0)
	print("   rode up to %.1f m: step '%s', card '%s', notices %s, HUD '%s'" % [left, step(), card(), str(p.toasts.slice(-3).map(func(x: Dictionary) -> String: return String(x.text))), p.hud_prompt()])
	await p.key("E")
	await p.idle(2.0)
	print("   down: mounted %s" % str(m.is_mounted(0)))
	for off: Vector3 in [Vector3.ZERO, Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, 6), Vector3(0, 0, -3), Vector3(5, 0, 5), Vector3(-5, 0, 5)]:
		await p.walk_keys(bp + off, 0.7, 4.0)
		await p.idle(0.4)
		var w := p.hud_prompt()
		print("   on foot at %s (%.1f m): HUD '%s'" % [str(p.v.player_actor.global_position), p.v.player_actor.global_position.distance_to(bp), w])
		if w != "" and not w.contains("Mount"):
			await p.key("E")
			await p.idle(1.5)
			print("      E: panel '%s' %s, in a dungeon %s" % [p.panel(), p.card_text(), str(p.v._in_dungeon)])
			await p.close_all()


## Every cast from the spots where some counted and some did not: what it was (bolt, touch), what it was aimed at.
func cast_probe() -> void:
	var hits: Array = []
	p.v.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: hits.append("%s->%s" % [h.get("source", "?"), h.get("target_id", "?")]))
	p.v.valley_gear.lend_practice_arms("Ser Aldric")
	var chest := Vector3(34.0, 3.85, 13.3)
	var t := Vector3(31.4, 3.85, 13.3)
	var spots: Array = []
	for d: float in [2.0, 2.4, 2.7, 3.0, 3.3, 3.6, 4.0, 5.0]:
		spots.append(["%.1f m west" % d, Vector3(t.x - d, 0, 13.4), t])
	spots.append(["the day's spot", Vector3(34.5, 0, 14.71), t])
	for spot: Array in spots:
		await p.teleport(spot[1])
		for _q in 9:
			if p.v._active_archetype() == "spell_staff":
				break
			await p.key("Q")
			await p.idle(0.9)
		for k in 3:
			await aim(spot[2])
			hits.clear()
			var before := str(p.v.last_projectile_fired.get("projectile", ""))
			var shot: Dictionary = p.v._solve_shot(34.0, 0.0, 0.4)
			var q := PhysicsRayQueryParameters3D.create(shot["muzzle"], (shot["muzzle"] as Vector3) + ((shot["aim_point"] as Vector3) - (shot["muzzle"] as Vector3)).normalized() * 12.0)
			q.exclude = p.v._player_shot_exclude()
			var h := p.v.get_world_3d().direct_space_state.intersect_ray(q)
			var on := "%s/%s" % [(h.get("collider") as Node).get_parent().name, (h.get("collider") as Node).name] if not h.is_empty() else "nothing"
			await p.key("G")
			await p.idle(1.6)
			print("   %s, view %s, cast %d: aim point %.2f m from the staff, on %s; touch wanted %s -> %s; hits %s" % [spot[0], str(p.v.player_ctrl.view), k + 1, (shot["muzzle"] as Vector3).distance_to(shot["aim_point"]), on, str(p.v.spell_touch_wanted()),
				"a bolt" if str(p.v.last_projectile_fired.get("projectile", "")) != before else "no bolt", str(hits)])


func thrown() -> void:
	var g: ValleyGear = p.v.valley_gear
	for o: Dictionary in p.v._deeds_presenter().observers():
		if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
			continue
		await p.go(o.pos, 1.8)
		if not p.hud_prompt().containsn("trade"):
			continue
		await p.key("E")
		await p.idle(0.6)
		if p.card_ids().has("wares"):
			await p.press_card("wares")
			await p.idle(1.0)
			note("the market's boards", "open %s: %s" % [str(g.is_exchange_open()), on_screen(900)])
		await p.key("ESC")
		await p.idle(0.6)
		await p.close_all()
		break
	# HARNESS: a knife, an axe and a javelin put in his pack and in his hand, as the item tests do.
	for base: String in ["wpn.thrown.knife", "wpn.thrown.axe", "wpn.thrown.javelin"]:
		var it := GearMaker.make(g.gear.ledger.data, base, GearMaker.context(p.v.session, 0, "middling", 701))
		g.gear.take_new(it, false)
		g.gear.equip(it.item_id)
		await p.idle(1.0)
		await p.teleport(Vector3(-20, 0, 45))
		var from := p.v.player_actor.global_position
		p.look_at(from + Vector3(0, 0, 12))
		var n0 := p.toasts.size()
		p.mouse(MOUSE_BUTTON_LEFT, true)
		await p.idle(0.9)
		p.mouse(MOUSE_BUTTON_LEFT, false)
		await p.idle(3.0)
		var heaps: Array = g.candidates(from)
		var lie := g.ledger().list_items(0).filter(func(i: ItemModel) -> bool: return String(i.base_id) == base).size()
		note("threw %s" % base, "in the pack after: %d | notices %s | HUD '%s'" % [lie, str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))), p.hud_prompt()])
		var got := false
		for d: float in [3.0, 6.0, 9.0, 12.0, 15.0, 18.0, 21.0, 24.0]:
			await p.walk_keys(from + Vector3(0, 0, d), 0.5, 4.0)
			await p.idle(0.3)
			if p.hud_prompt().containsn("take up"):
				var w := p.hud_prompt()
				await p.key("E")
				await p.idle(0.8)
				got = true
				note("%s found %.0f m on: '%s'" % [base, d, w], "back in the pack %d" % g.ledger().list_items(0).filter(func(i: ItemModel) -> bool: return String(i.base_id) == base).size())
				break
		if not got:
			note("%s not found on the ground along 24 m" % base, "")


func on_screen(limit: int) -> String:
	var bits: Array = []
	for w: Node in root.find_children("*", "Control", true, false):
		if w is Label and (w as Label).is_visible_in_tree() and (w as Label).text.strip_edges() != "":
			bits.append((w as Label).text.strip_edges().replace("\n", " ").left(40))
	return " | ".join(bits).left(limit)


func _run() -> void:
	p = PT.new(self, "day")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	if OS.get_cmdline_user_args().has("part=bow"):
		await bow_probe()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("part=spell"):
		await spell_probe()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("part=cast"):
		await cast_probe()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("part=mouth"):
		await mouth_probe()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("part=thrown"):
		ValleyOrientation.sleep_until_morning(p.v)
		await p.idle(75.0)
		await thrown()
		quit(0)
		return
	note("arrive")
	var e := FlagonDoor.of(p.v).entry()
	var dr: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	if not OS.get_cmdline_user_args().has("inn=no"):          # inn=no: the night at the door, never gone in
		await p.go(dr + od * 9.0, 0.8, false)
		await p.walk_keys(dr - od * 1.0, 0.2, 9.0)
		var la: RealmLauncher = p.j.launcher
		var t := Time.get_ticks_msec()
		while la.active_scene_id != "inn" and Time.get_ticks_msec() - t < 60000:
			await process_frame
		for _i in 300:
			await process_frame
		la.leave_interior_veiled({})                  # HARNESS: out by the door (the driver has no eyes for the taproom)
		t = Time.get_ticks_msec()
		while la.active_scene_id != "valley" and Time.get_ticks_msec() - t < 60000:
			await process_frame
		p.v = la.active_world as LivingValley
		await after("out of the Flagon")
	else:
		await p.go(dr + od * 9.0, 0.8, false)
		await p.idle(10.0)
	await p.go(dr + od * 2.0, 0.5)
	p.look_at(dr)
	for _k in 12:                                  # somebody may stand in the way of the words: he waits or steps aside
		if p.hud_prompt().containsn("rest at"):
			break
		await p.walk_keys(dr + od * (2.0 + 0.2 * (_k % 4)) + Vector3(0.3 * (_k % 3 - 1), 0, 0), 0.2, 2.0)
		p.look_at(dr)
		await p.idle(1.5)
	var asked := p.hud_prompt()
	await p.key("E")
	await p.idle(1.0)
	note("E at the door under '%s'" % asked, "asks: %s %s | on the screen %s" % [p.card_text(), str(p.card_ids()), on_screen(300)])
	for b: Button in root.find_children("*", "Button", true, false):      # the room's card: its own words, clicked
		if b.is_visible_in_tree() and not b.disabled and (b.text.containsn("sleep") or b.text.containsn("take a room") or b.text.containsn("for the night")):
			print("    click '%s'" % b.text)
			b.pressed.emit()
			break
	await p.idle(3.0)
	await p.close_all()
	await after("the night")
	while p.v.atmosphere_rig.get_hour() < 8.5:
		await p.idle(2.0)
	for o: Dictionary in p.v._deeds_presenter().observers():
		if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
			continue
		await p.go(o.pos, 1.8)
		if p.hud_prompt().containsn("trade"):
			await p.key("E")
			await p.idle(0.6)
			await p.press_card("buy_grain")
			await p.close_all()
			break
	await after("grain")
	await p.go(Vector3(ValleyDeeds.NOTICE_BOARD_POS.x, 0, ValleyDeeds.NOTICE_BOARD_POS.z), 1.6)
	await p.key("E")
	await p.idle(1.5)
	await p.close_all()
	await after("the board")
	await lessons()
	var crag: Vector3 = p.v.world.watchtower_pos
	for k in 4:
		if step() != "road":
			break
		await p.go(Vector3(crag.x, 0, crag.z), 8.0)
		var r := await p.duel("guard", 90.0, "the crag (start)", 45.0)
		await after("the crag %d: down %s, hp %d -> %d in %.0f s" % [k + 1, str(r.downed), r.hp0, r.hp1, r.secs])
	var m := ValleyMounts.of(p.v)
	await p.go(m.stable_anchor(), 1.5)
	await p.key("E")
	await p.idle(0.8)
	note("at the stable", "%s %s" % [p.card_text(), str(p.card_ids())])
	if p.card_ids().has("earn"):
		await p.press_card("earn")
	await p.idle(1.0)
	await p.close_all()
	await after("asked how to earn her: owns her %s" % str(m.owns_horse(0)))
	await p.key("E")
	await p.idle(0.8)
	if p.card_ids().has("saddle"):
		await p.press_card("saddle")
	await p.idle(1.0)
	await p.close_all()
	var bp: Vector3 = p.v.world.barrow_pos
	await p.teleport(Vector3(-10, 0, 60))          # HARNESS: past the fences she stops at; the ride itself by keys
	await p.key("H")
	for _k in 14:
		if p.hud_prompt().contains("Mount"):
			break
		await p.idle(1.5)
	if not p.hud_prompt().contains("Mount"):
		await p.teleport(m.body(0).global_position + Vector3(1.4, 0, 0))
		await p.idle(1.0)
	await p.key("E")
	await p.idle(2.0)
	note("mounted %s, the barrow's mouth is at (%.0f, %.0f)" % [str(m.is_mounted(0)), bp.x, bp.z], card())
	for hop in 12:
		var here := p.v.player_actor.global_position
		var left := Vector2(bp.x - here.x, bp.z - here.z).length()
		if left < 6.0 or step() != "barrow":
			break
		var got := await p.walk_keys(bp, 5.0, 25.0, true)
		if got > 6.0:                                # up against something: a few metres to one side, then on
			var dv := (Vector3(bp.x, 0, bp.z) - Vector3(here.x, 0, here.z)).normalized().rotated(Vector3.UP, deg_to_rad(100.0 if hop % 2 == 0 else -100.0)) * 9.0
			await p.walk_keys(p.v.player_actor.global_position + dv, 1.5, 4.0)
	await after("at the barrow's mouth, %.0f m off, mounted %s" % [Vector2(bp.x - p.v.player_actor.global_position.x, bp.z - p.v.player_actor.global_position.z).length(), str(m.is_mounted(0))])
	note("the end of the road", "card %s | journal quests %s" % [card(), str(p.quests())])
	if m.is_mounted(0):
		await p.key("E")
		await p.idle(2.0)
	note("down from her: mounted %s" % str(m.is_mounted(0)), "HUD '%s'" % p.hud_prompt())
	for off: Vector3 in [Vector3.ZERO, Vector3(0, 0, 2), Vector3(0, 0, -2), Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 4), Vector3(0, 0, -4)]:
		if p.hud_prompt().containsn("barrow"):
			break
		await p.walk_keys(Vector3(bp.x, 0, bp.z) + off, 0.6, 5.0)
		await p.idle(0.5)
	note("at the arch on foot", "HUD '%s' at %s" % [p.hud_prompt(), str(p.v.player_actor.global_position)])
	await p.key("E")
	await p.idle(4.0)
	note("E", "below %s, HUD '%s', %s" % [str(p.v._in_dungeon), p.hud_prompt(), card()])
	print("    F5 below: %s | F9: %s" % [await p.save_key(), await p.load_key()])
	await p.idle(2.0)
	note("after F5, F9 below", str(p.body_state()) + " HUD '%s'" % p.hud_prompt())
	await p.key("E")
	await p.idle(4.0)
	note("E to go up", "below %s, at %s, HUD '%s'" % [str(p.v._in_dungeon), str(p.v.player_actor.global_position), p.hud_prompt()])
	print("\nSTEPS %s" % JSON.stringify(step_log))
	print("errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)
