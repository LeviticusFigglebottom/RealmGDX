extends "res://tests/gauges/rows/c_bout.gd"
## The second look at what c_bout.gd found: the foe is pinned to his place and his facing (HARNESS) so that a miss is a miss and a back is a
## back; Ser Aldric first, while he is in the yard. part=duel2,back2,zone2,views,dodge2,stance2
## CONTROLS: the same cut from the front beside the one from behind; the stab with the foe turned round; a roll 0.8 s too early must be hit.
var pin := {}


func hold_him() -> void:
	if pin.is_empty():
		return
	var f: Dictionary = pin.f
	f["pos"] = pin.at
	f["yaw"] = pin.yaw
	f["aggro"] = false
	if String(f["state"]) != "staggered":
		f["state"] = "idle"
	f["patrol_points"] = [pin.at]


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			parts = s.trim_prefix("part=").split(",")
	if not await begin("c_bout2"):
		quit(1)
		return
	physics_frame.connect(hold_him)
	if on("duel2"):
		await with_aldric()
	var f := f_(FOE)
	alone(FOE)
	fed = true
	if on("back2") or on("zone2") or on("views"):
		var at: Vector3 = f["pos"]
		p.v.combat_encounters.set_truce("c", at, 90.0)
		pin = {"f": f, "at": at, "yaw": 0.6}
		if on("back2"):
			await back2(f, at)
		if on("zone2"):
			await zone2(f, at)
		if on("views"):
			await views(f, at)
		pin = {}
		p.v.combat_encounters.clear_truce("c")
	if on("dodge2"):
		await dodge2(f)
	if on("stance2"):
		await stance2(f)
	fin()


func put(at: Vector3, yaw: float, gap: float) -> void:
	await down(at + Vector3(sin(yaw), 0, cos(yaw)) * gap + Vector3(0, 0.05, 0))
	p.look_at(at)
	await rested()
	await ticks(6)


func back2(f: Dictionary, at: Vector3) -> void:
	await view(&"tp")
	for base: String in ["wpn.short.dagger", "wpn.blade.arming"]:
		await arm(base)
		for side: String in ["back", "front"]:
			var got: Array = []
			for i in 3:
				await put(at, 0.6 + (PI if side == "back" else 0.0), 1.05)
				await p.idle(1.0)
				whole(f)
				hits.clear()
				await press(MOUSE_BUTTON_LEFT, 5)
				await ticks(55)
				got.append("%s, backstab %s" % [str(hits.map(func(h: Dictionary) -> float: return h["damage"])), p.v.dungeon_fight()._st(0).last.get("backstab", "no such rule")])
			say("G097", "PINNED, %s from the %s: %s" % [base, side, str(got)])


func zone2(f: Dictionary, at: Vector3) -> void:
	await view(&"fp")
	await arm("wpn.ranged.longbow")
	var h: float = p.v.combat_encounters.get_target_status(FOE)["figure_m"]
	for z: Array in [["crown", 0.98], ["face", 0.92], ["chin", 0.86], ["breast", 0.7], ["shin", 0.2]]:
		var got: Array = []
		for i in 2:
			await put(at, 0.6, 8.0)
			whole(f)
			hits.clear()
			var mark := at + Vector3(0, h * float(z[1]), 0)
			await aim(mark)
			p.mouse(MOUSE_BUTTON_LEFT, true)
			for j in 90:
				await physics_frame
				if j % 10 == 0:
					await aim(mark)
			p.mouse(MOUSE_BUTTON_LEFT, false)
			await ticks(60)
			got.append(hits.map(func(x: Dictionary) -> String: return "%.1f%s" % [x["damage"], " HEAD" if x["is_headshot"] else ""]))
		say("G092", "PINNED, he is %.2f m tall; full draw from 8 m, the crosshair on his %s: %s" % [h, z[0], str(got)])


## S18: twelve cuts from the same places in each view.
func views(f: Dictionary, at: Vector3) -> void:
	for base: String in ["wpn.blade.arming", "wpn.short.dagger", "wpn.blunt.mace"]:
		await arm(base)
		for vw: StringName in [&"tp", &"fp"]:
			await view(vw)
			for gap: float in [1.1, 1.5, 1.9]:
				var n := 0
				for i in 4:
					await put(at, 0.6 + i * 0.5, gap)
					if i % 2 == 1:
						await aim(at + Vector3(0, 1.1, 0))
					whole(f)
					hits.clear()
					await press(MOUSE_BUTTON_LEFT, 5)
					await ticks(55)
					n += int(not hits.is_empty())
				say("S18", "PINNED man, %s, %s, %.1f m off: %d of 4 cuts land" % [base, vw, gap, n])


## The cleaver's own blows, met by a roll pressed at a chosen moment before each.
func dodge2(f: Dictionary) -> void:
	await arm("wpn.blade.arming")
	await down((f["pos"] as Vector3) + Vector3(2.0, 0.1, 0.0))
	for vw: StringName in [&"tp", &"fp"]:
		await view(vw)
		for lead: float in [0.8, 0.35, 0.22, 0.12, 0.05]:
			for way: String in ["aside", "back"]:
				var got := {}
				for k in 4:
					var a := me()
					await rested()
					f["max_hp"] = 900.0
					whole(f)
					a.fsm.dodge_cd = 0.0
					var t := 0
					while String(f["state"]) != "windup" and t < 600:
						t += 1
						p.look_at(f["pos"])
						if a.global_position.distance_to(f["pos"]) > 1.9:
							Input.action_press(&"move_forward")
						else:
							Input.action_release(&"move_forward")
						await physics_frame
					Input.action_release(&"move_forward")
					t = 0
					while t < 200:
						t += 1
						p.look_at(f["pos"])
						var b := p.blow_in(6.0)
						if String(f["state"]) != "windup" or float(b.t) <= lead:
							break
						await physics_frame
					var seen := str(a.last_hit)
					var hp0: float = a.vitals.hp
					fed = false
					var side := KEY_D if way == "aside" else KEY_S
					p.raw_key(side, true)
					await ticks(1)
					p.raw_key(KEY_ALT, true)
					var rolled := false
					for i in 50:
						await physics_frame
						rolled = rolled or a.fsm.state == ActionFSM.State.DODGE
						if i == 4:
							p.raw_key(KEY_ALT, false)
							p.raw_key(side, false)
					var r := "not met" if str(a.last_hit) == seen else String((a.last_hit as Dictionary).get("result", "?"))
					var key := "%s%s" % [r, "" if rolled else " (no roll came)"]
					got[key] = int(got.get(key, 0)) + 1
					if a.vitals.hp < hp0 - 0.1:
						got["hurt"] = int(got.get("hurt", 0)) + 1
					fed = true
				say("G088 dodge", "%s, a roll %s %.2f s before the cleaver's blow: %s" % [vw, way, lead, str(got)])
	f["max_hp"] = 105.0


## What a stance is worth: the ticks of a cut, breath back in two seconds, a roll's price, what a stopped blow costs.
func stance2(f: Dictionary) -> void:
	await arm("wpn.blade.arming")
	await view(&"tp")
	p.v.combat_encounters.set_truce("c", f["pos"], 90.0)
	await down((f["pos"] as Vector3) + Vector3(9.0, 0.1, 0.0))
	await p.idle(1.0)
	for k: Array in [[KEY_8, "guard"], [KEY_9, "flow"], [KEY_0, "press"]]:
		await rested()
		await tap(k[0])
		await p.idle(0.8)
		var a := me()
		await rested()
		var st0 := a.vitals.stamina
		p.mouse(MOUSE_BUTTON_LEFT, true)
		var n := 0
		var began := false
		for i in 200:
			await physics_frame
			if i == 4:
				p.mouse(MOUSE_BUTTON_LEFT, false)
			if a.fsm.is_attack():
				began = true
				n += 1
			elif began:
				break
		var cut := st0 - a.vitals.stamina
		a.vitals.stamina = 30.0
		a.vitals.set("regen_wait", 0.0)
		await ticks(150)
		var back_ := a.vitals.stamina - 30.0
		await rested()
		var s1 := a.vitals.stamina
		a.fsm.dodge_cd = 0.0
		p.raw_key(KEY_D, true)
		await tap(KEY_ALT)
		var low := s1
		for i in 20:
			await physics_frame
			low = minf(low, a.vitals.stamina)
		p.raw_key(KEY_D, false)
		await rested()
		var q := a.global_position
		Input.action_press(&"move_forward")
		await ticks(120)
		Input.action_release(&"move_forward")
		say("G100", "%s: a cut lasts %d ticks and costs %.1f; breath back in 2.5 s %.0f; a roll costs %.1f; walks %.1f m in 2 s; the screen names it: %s" % [a.stance, n, cut, back_, s1 - low, q.distance_to(a.global_position), str(on_screen().filter(func(x: String) -> bool: return x.containsn("guard") or x.containsn("flow") or x.containsn("press"))).left(200)])
	p.v.combat_encounters.clear_truce("c")


func with_aldric() -> void:
	await arm("wpn.blade.arming")
	var pc := p.v.player_ctrl
	for style: String in ["directional", "simple"]:
		if String(pc.combat.style) != style:
			await p.key("B", 5)
			await p.idle(0.5)
		var d := f_("duelist_ser_aldric")
		for h in 40:
			if bool(d.get("present", true)):
				break
			await p.idle(1.0)
		var at: Vector3 = d["pos"]
		await p.go(at, 2.0)
		p.look_at(at)
		await p.idle(0.8)
		say("G090", "%s; Ser Aldric present %s; HUD '%s'" % [style, d.get("present"), p.hud_prompt()])
		await p.key("E")
		await p.idle(1.0)
		for _k in 4:
			var ids := p.card_ids()
			if ids.is_empty():
				break
			say("G090", "card %s" % str(ids))
			await p.press_card(PT.choose(ids, ["spar", "fight", "train", "bout", "cross"], ["leave"]))
			await p.idle(0.5)
		await p.close_all()
		var wins0: int = p.v.combat_encounters._spar_victories
		me().vitals.hp = me().vitals.max_hp
		if style == "directional":
			await by_side(d)
		else:
			var r := await p.duel("guard", 90.0, "Ser Aldric (start)", 14.0)
			say("G090", "simple style by guard: %s" % str(r.blows_met))
		say("G090", "%s bout over: won %s, down %s, hp %.0f" % [style, p.v.combat_encounters._spar_victories > wins0, me().is_down(), me().vitals.hp])
		await p.idle(8.0)
		await p.close_all()


## A bout in the directional style by the mouse alone: he guards the side the other lifts his blade to, and cuts by turns from another side.
func by_side(d: Dictionary) -> void:
	var a := me()
	var t := Engine.get_physics_frames()
	var wins0: int = p.v.combat_encounters._spar_victories
	var sides: Array = [Vector2(45, 0), Vector2(-45, 0), Vector2(0, -45), Vector2(0, 45)]
	var n := 0
	var dirs := {}
	var guards := 0
	hits.clear()
	var met := {}
	var seen := str(a.last_hit)
	while Engine.get_physics_frames() - t < 60 * 110 and p.v.combat_encounters._spar_victories == wins0 and not a.is_down():
		if not bool(d.get("spar_active", false)) and Engine.get_physics_frames() - t > 300:
			break
		p.look_at(d["pos"])
		if str(a.last_hit) != seen:
			seen = str(a.last_hit)
			var rr := String((a.last_hit as Dictionary).get("result", "?"))
			met[rr] = int(met.get(rr, 0)) + 1
		var far := a.global_position.distance_to(d["pos"])
		if String(d["state"]) in ["windup", "active"] and far < 4.0:
			Input.action_release(&"move_forward")
			# the side of his blade as it is drawn: his swing's own name, met from the same side of the picture
			var act := d.get("actor") as EncounterActor
			var his := String(act.fsm.dir) if act != null else "right"
			var flick: Vector2 = {"right": Vector2(-45, 0), "left": Vector2(45, 0), "overhead": Vector2(0, -45), "thrust": Vector2(0, 45)}.get(his, Vector2(0, -45))
			await motion(flick)
			p.mouse(MOUSE_BUTTON_RIGHT, true)
			guards += 1
			for i in 90:
				await physics_frame
				p.look_at(d["pos"])
				if not String(d["state"]) in ["windup", "active"]:
					break
			p.mouse(MOUSE_BUTTON_RIGHT, false)
			continue
		if far > 2.0:
			Input.action_press(&"move_forward")
			await physics_frame
			continue
		Input.action_release(&"move_forward")
		await motion(sides[n % 4])
		await physics_frame
		p.mouse(MOUSE_BUTTON_LEFT, true)
		await ticks(5)
		p.mouse(MOUSE_BUTTON_LEFT, false)
		n += 1
		for i in 45:
			await physics_frame
			if a.fsm.state == ActionFSM.State.ACTIVE:
				dirs[String(a.fsm.dir)] = int(dirs.get(String(a.fsm.dir), 0)) + 1
				await ticks(12)
				break
			if String(d["state"]) == "windup":
				break
		if a.vitals.stamina < 30.0:
			await ticks(60)
	Input.action_release(&"move_forward")
	say("G090", "directional: %.0f s, cuts by side %s, hits %d (stopped by his guard %d), guards %d, his blows met %s" % [(Engine.get_physics_frames() - t) / 60.0, str(dirs), hits.size(), hits.filter(func(h: Dictionary) -> bool: return bool(h["blocked"])).size(), guards, str(met)])


func motion(by: Vector2) -> void:
	for k in 3:
		var ev := InputEventMouseMotion.new()
		ev.relative = by
		Input.parse_input_event(ev)
		await physics_frame
