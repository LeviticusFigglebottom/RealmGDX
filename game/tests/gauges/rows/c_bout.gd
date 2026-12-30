extends "res://tests/gauges/rows/c_base.gd"
## Rows G088 G087 G092 G097 G099 G100 G093 G090 V83: one long bout by mouse and keys with the crag's cleaver (mail, no shield) and
## Ser Aldric. What each act did is read from combat_hit, the foe's own record and the hero's state machine.
## CONTROL (each can come out red): `air` strikes with the foe 6 m off must land nothing; a wind-up broken off must succeed where a
## blow already falling must not; the front stab must not count as a stab in the back. part=verbs,cancel,stance,zone,back,push,dir,duel
const FOE := "bandit_cleaver"
var parts: PackedStringArray


func on(s: String) -> bool:
	return parts.is_empty() or s in parts


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			parts = s.trim_prefix("part=").split(",")
	if not await begin("c_bout"):
		quit(1)
		return
	var f := f_(FOE)
	alone(FOE)
	fed = true
	await down((f["pos"] as Vector3) + Vector3(3.0, 0.1, 0.0))
	say("start", "HARNESS set down 3 m from %s, two others taken away; he is %s, armour %s; view %s" % [f["display_name"], f["state"], f["armor_type"], p.v.player_ctrl.view])
	if on("verbs"):
		await verbs(f)
	if on("cancel"):
		await cancel(f)
	if on("stance"):
		await stance(f)
	if on("zone"):
		await zone(f)
	if on("back"):
		await back(f)
	if on("push"):
		await push(f)
	if on("dir") or on("duel"):
		await aldric()
	fin()


## One act; returns what it did.
func act(f: Dictionary, what: String, reach := 1.6) -> Dictionary:
	await rested()
	whole(f)
	f["stagger_t"] = 0.0
	if what != "air":
		await near(f, reach)
	hits.clear()
	var a := me()
	var hp0: float = f["hp"]
	var at0: Vector3 = f["pos"]
	var po0: float = f["poise"]
	var st0 := a.vitals.stamina
	var sw0 := a.fsm.swing_id
	var states: Array = []
	var foe_states: Array = []
	var dir := ""
	var heavy := false
	match what:
		"light", "air":
			p.mouse(MOUSE_BUTTON_LEFT, true)
		"heavy":
			p.mouse(MOUSE_BUTTON_LEFT, true)
		"shove":
			p.raw_key(KEY_F, true)
	var low := st0
	for i in 95:
		await physics_frame
		p.look_at(f["pos"])
		if i == 4 and what in ["light", "air"]:
			p.mouse(MOUSE_BUTTON_LEFT, false)
		if i == 30 and what == "heavy":
			p.mouse(MOUSE_BUTTON_LEFT, false)
		if i == 4 and what == "shove":
			p.raw_key(KEY_F, false)
		var s := st_(a.fsm.state)
		if states.is_empty() or states[-1] != s:
			states.append(s)
		if a.fsm.state == ActionFSM.State.ACTIVE:
			dir = String(a.fsm.dir)
			heavy = a.fsm.heavy
		if foe_states.is_empty() or foe_states[-1] != String(f["state"]):
			foe_states.append(String(f["state"]))
		low = minf(low, a.vitals.stamina)
	return {"what": what, "dir": dir, "heavy": heavy, "dmg": hits.map(func(h: Dictionary) -> float: return h["damage"]), "hits": hits.size(), "hp": hp0 - float(f["hp"]), "moved": snappedf(at0.distance_to(f["pos"]), 0.01),
		"poise": snappedf(po0 - float(f["poise"]), 0.1), "stagger": hits.any(func(h: Dictionary) -> bool: return bool(h["staggered"])), "breath": snappedf(st0 - low, 0.1), "states": ">".join(states), "foe": ">".join(foe_states), "swings": a.fsm.swing_id - sw0}


func verbs(f: Dictionary) -> void:
	for base: String in ["wpn.blade.arming", "wpn.polearm.spear", "wpn.heavy.axe", "wpn.blunt.mace", "wpn.short.dagger", "wpn.unarmed.fists"]:
		if base.ends_with("fists"):
			p.v.valley_gear.gear.unequip("main_hand")
			p.v.valley_gear.gear.unequip("off_hand")
			await p.idle(1.0)
		else:
			await arm(base)
		for what: String in ["light", "light", "light", "light", "heavy", "heavy", "shove", "shove"]:
			say("G088", "%s %s" % [base, str(await act(f, what, 1.5))])
	await arm("wpn.blade.arming")
	await down((f["pos"] as Vector3) + Vector3(6.0, 0.1, 0.0))
	var t := {"what": "air"}
	p.v.combat_encounters.set_truce("c", f["pos"], 60.0)
	await p.idle(1.0)
	await down((f["pos"] as Vector3) + Vector3(6.0, 0.1, 0.0))
	t = await act(f, "air")
	p.v.combat_encounters.clear_truce("c")
	say("G088", "CONTROL a blow at 6 m: %s -> %s" % [str(t), "right, nothing landed" if int(t["hits"]) == 0 else "WRONG"])
	# the three answers, read from what met him (pt_lib.duel); his health is his own here, filled before each
	fed = false
	for style: String in ["guard", "parry", "dodge"]:
		whole(f)
		me().vitals.hp = me().vitals.max_hp
		await near(f, 3.0)
		var hp0 := me().hp
		f["max_hp"] = 900.0                                    # HARNESS: he lasts out the count
		f["hp"] = 900.0
		var r := await p.duel(style, 35.0, "cleaver (start)", 30.0)
		say("G088", "answers by %s: blows met %s, tells %d, hurt %d times for %.0f, guards %d dodges %d; foe reeled %d times, lost %.0f; hp %.0f -> %.0f" % [style, str(r.blows_met), r.blows_seen, r.hurt_times, r.hurt_hp, r.guards, r.dodges, r.staggered_foes, r.foe_hp_taken, hp0, me().hp])
		for _w in 60:
			if not me().is_down():
				break
			await p.idle(0.5)
		await p.close_all()
	f["max_hp"] = 105.0
	fed = true


## Ten blows broken off at each moment by each answer; did he leave the blow for it at once (within 3 ticks)?
func cancel(f: Dictionary) -> void:
	await arm("wpn.blade.arming")
	p.v.combat_encounters.set_truce("c", f["pos"], 80.0)
	for vw: StringName in [&"fp", &"tp"]:
		await view(vw)
		for heavy: bool in [false, true]:
			for when: String in ["WINDUP", "ACTIVE", "RECOVER"]:
				for by: String in ["dodge", "block"]:
					var n := 0
					var tried := 0
					var after: Array = []
					for k in 5:
						await rested()
						me().fsm.dodge_cd = 0.0
						var a := me()
						p.mouse(MOUSE_BUTTON_LEFT, true)
						var ok := false
						for i in 90:
							await physics_frame
							if i == (28 if heavy else 4):
								p.mouse(MOUSE_BUTTON_LEFT, false)
							if st_(a.fsm.state) == when and (when != "WINDUP" or a.fsm.state_t > 0.03) and (i > 4 or not heavy):
								ok = true
								break
						p.mouse(MOUSE_BUTTON_LEFT, false)
						if not ok:
							continue
						tried += 1
						var want := ActionFSM.State.DODGE if by == "dodge" else ActionFSM.State.BLOCK
						if by == "dodge":
							p.raw_key(KEY_ALT, true)
						else:
							p.mouse(MOUSE_BUTTON_RIGHT, true)
						var t := 0
						while t < 60 and a.fsm.state != want:
							await physics_frame
							t += 1
						after.append(t if a.fsm.state == want else -1)
						n += int(a.fsm.state == want and t <= 4)
						p.raw_key(KEY_ALT, false)
						p.mouse(MOUSE_BUTTON_RIGHT, false)
						await ticks(4)
					say("G087", "%s %s blow, %s pressed in %s: broken off at once %d of %d; ticks till it came %s" % [vw, "heavy" if heavy else "light", by, when, n, tried, str(after)])
	p.v.combat_encounters.clear_truce("c")


func stance(f: Dictionary) -> void:
	await arm("wpn.blade.arming")
	await view(&"tp")
	for k: Array in [[KEY_8, "guard"], [KEY_9, "flow"], [KEY_0, "press"]]:
		await rested()
		await tap(k[0])
		await p.idle(0.6)
		var got := String(me().stance)
		var out: Array = []
		for i in 3:
			var r := await act(f, "light", 1.5)
			out.append("breath %s dmg %s" % [r.breath, str(r.dmg)])
		var h := await act(f, "heavy", 1.5)
		say("G100", "key for %s: stance '%s'; on the screen '%s'; light: %s; heavy breath %s dmg %s" % [k[1], got, " / ".join(on_screen().filter(func(x: String) -> bool: return x.containsn("stance") or x.to_lower() in ["guard", "flow", "press"])).left(120), str(out), h.breath, str(h.dmg)])
	await rested()
	var was := String(me().stance)
	await tap(KEY_R)
	await p.idle(0.5)
	say("G100", "R: %s -> %s" % [was, me().stance])
	await tap(KEY_9)


func calm(f: Dictionary) -> void:
	p.v.combat_encounters.set_truce("c", f["pos"], 80.0)
	f["aggro"] = false
	f["state"] = "idle"
	f["blocking"] = false


## Five light cuts looking at the head, five at the shin, in each view; and a bow at both.
func zone(f: Dictionary) -> void:
	calm(f)
	for vw: StringName in [&"fp", &"tp"]:
		await view(vw)
		for base: String in ["wpn.blade.arming", "wpn.polearm.spear"]:
			await arm(base)
			for z: Array in [["head", 1.6], ["leg", 0.3]]:
				var got: Array = []
				for i in 4:
					await rested()
					whole(f)
					calm(f)
					await near(f, 1.7)
					await aim((f["pos"] as Vector3) + Vector3(0, z[1], 0))
					hits.clear()
					await press(MOUSE_BUTTON_LEFT, 5)
					await ticks(60)
					got.append(hits.map(func(h: Dictionary) -> String: return "%.1f%s at %.2f m" % [h["damage"], " HEAD" if h["is_headshot"] else "", (h["spark_pos"] as Vector3).y - (f["pos"] as Vector3).y]))
				say("G092", "%s %s aimed at the %s: %s" % [vw, base, z[0], str(got)])
	await view(&"fp")
	await arm("wpn.ranged.longbow")
	for z: Array in [["head", 1.58], ["belly", 1.0], ["leg", 0.35]]:
		var got: Array = []
		for i in 3:
			whole(f)
			calm(f)
			await down((f["pos"] as Vector3) + Vector3(7.0, 0.1, 0.0))
			await aim((f["pos"] as Vector3) + Vector3(0, z[1] + 0.05, 0))
			hits.clear()
			p.mouse(MOUSE_BUTTON_LEFT, true)
			for j in 100:
				await physics_frame
				if j % 10 == 0:
					await aim((f["pos"] as Vector3) + Vector3(0, z[1] + 0.05, 0))
			p.mouse(MOUSE_BUTTON_LEFT, false)
			await ticks(80)
			got.append(hits.map(func(h: Dictionary) -> String: return "%.1f%s" % [h["damage"], " HEAD" if h["is_headshot"] else ""]))
		say("G092", "full draw at the %s: %s" % [z[0], str(got)])
	p.v.combat_encounters.clear_truce("c")


func back(f: Dictionary) -> void:
	await view(&"tp")
	for base: String in ["wpn.short.dagger", "wpn.blade.arming"]:
		await arm(base)
		for side: String in ["back", "front"]:
			var got: Array = []
			for i in 4:
				await rested()
				whole(f)
				calm(f)
				var yaw: float = f["yaw"]
				var fwd := Vector3(sin(yaw), 0, cos(yaw))
				await down((f["pos"] as Vector3) + fwd * (-1.1 if side == "back" else 1.1) + Vector3(0, 0.1, 0))
				calm(f)
				p.look_at(f["pos"])
				await ticks(4)
				hits.clear()
				await press(MOUSE_BUTTON_LEFT, 5)
				await ticks(50)
				var last: Dictionary = p.v.dungeon_fight()._st(0).last
				got.append("%s backstab %s, his state after %s" % [str(hits.map(func(h: Dictionary) -> float: return h["damage"])), last.get("backstab", "-"), f["state"]])
			say("G097", "%s from the %s of one who has not seen him: %s" % [base, side, str(got)])
	p.v.combat_encounters.clear_truce("c")


## Shoved into the river: does the water hurt or hold him? And over a drop.
func push(f: Dictionary) -> void:
	await arm("wpn.blade.arming")
	var best := Vector3.INF
	var into := Vector3.ZERO
	for x in range(-90, 90, 2):
		for z in range(-90, 90, 2):
			var dry := w.ground_y_at(x, z)
			if is_finite(w.water_level_at(x, z)) and w.water_level_at(x, z) > dry:
				continue
			for d: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
				var q := Vector3(x, 0, z) + d * 2.5
				var wl := w.water_level_at(q.x, q.z)
				if best == Vector3.INF and is_finite(wl) and wl - w.ground_y_at(q.x, q.z) > 1.3:
					best = Vector3(x, dry, z)
					into = d
	if best == Vector3.INF:
		say("G099", "no bank with deep water found")
		return
	f["pos"] = best                                         # HARNESS: he is set on the bank, the hero behind him
	(f["actor"] as EncounterActor).place(best, 0.0)
	f["home_pos"] = best
	calm(f)
	await down(best - into * 1.3 + Vector3(0, 0.1, 0))
	say("G099", "on a bank at %s, deep water 2.5 m on" % str(best.snappedf(0.1)))
	for i in 7:
		whole(f)
		var hp0: float = f["hp"]
		await near(f, 1.3)
		await tap(KEY_F)
		await ticks(70)
		var q: Vector3 = f["pos"]
		say("G099", "shove %d: he stands %.1f m from the bank's mark, water %.2f over his feet, lost %.0f, state %s" % [i + 1, q.distance_to(best), w.water_level_at(q.x, q.z) - q.y, hp0 - float(f["hp"]), f["state"]])
	p.v.combat_encounters.clear_truce("c")


func aldric() -> void:
	fed = false
	me().vitals.hp = me().vitals.max_hp
	var pc := p.v.player_ctrl
	await arm("wpn.blade.arming")
	await view(&"tp")
	for style: String in ["simple", "directional"]:
		if String(pc.combat.style) != style:
			await p.key("B", 5)
			await p.idle(0.5)
		say("G090", "B: style now '%s'" % pc.combat.style)
		var d := f_("duelist_ser_aldric")
		await p.teleport((d["pos"] as Vector3) + Vector3(2.0, 0, 0))
		await p.idle(0.5)
		if style == "directional":
			for m: Array in [["right", Vector2(40, 0)], ["left", Vector2(-40, 0)], ["up", Vector2(0, -40)], ["down", Vector2(0, 40)]]:
				await rested()
				for k in 3:
					var ev := InputEventMouseMotion.new()
					ev.relative = m[1]
					Input.parse_input_event(ev)
					await physics_frame
				await press(MOUSE_BUTTON_LEFT, 5)
				var got := ""
				for i in 40:
					await physics_frame
					if me().fsm.state == ActionFSM.State.ACTIVE:
						got = String(me().fsm.dir)
						break
				say("G090", "mouse flicked %s, then a click: the blow is '%s'" % [m[0], got])
		await rested()
		p.look_at(d["pos"])
		await p.idle(0.5)
		say("G090", "HUD '%s'" % p.hud_prompt())
		await p.key("E")
		await p.idle(1.0)
		for _k in 3:
			var ids := p.card_ids()
			if ids.is_empty():
				break
			await p.press_card(PT.choose(ids, ["spar", "fight", "train"], ["leave"]))
			await p.idle(0.4)
		await p.close_all()
		say("G090", "bout asked for: spar %s" % d.get("spar_active"))
		var wins0: int = p.v.combat_encounters._spar_victories
		var r := await p.duel("parry", 100.0, "Ser Aldric (start) " + style, 14.0)
		say("G090", "%s bout: won %s, down %s, %.0f s, swings %d hits %d took %.0f, blows met %s, hurt %.0f" % [style, p.v.combat_encounters._spar_victories > wins0, r.downed, r.secs, r.swings, r.foe_hits, r.foe_hp_taken, str(r.blows_met), r.hurt_hp])
		await p.idle(8.0)
		await p.close_all()
		me().vitals.hp = me().vitals.max_hp
