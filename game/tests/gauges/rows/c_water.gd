extends "res://tests/gauges/rows/c_base.gd"
## Rows A22 G152 A25 A26 V74 V75 G153 V84 S19 G166 V69 A19 A16: in the water, up walls, in the boat and in the saddle, by keys.
## HARNESS: a purse, clothes given and put on, the horse and the war saddle given, set down before each part. CONTROLS: a wall of 2.4 m
## and more must NOT be climbed; a man in a shirt beside one in plate. part=boat,sink,wall,out,ford,wolves,saddle
var parts: PackedStringArray


func on(s: String) -> bool:
	return parts.is_empty() or s in parts


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			parts = s.trim_prefix("part=").split(",")
	if not await begin("c_water"):
		quit(1)
		return
	p.v.session.surfaces.credit_coin(0, 300)                      # HARNESS
	p.v.session.purse.reconcile(0)
	if on("wall"):
		await wall()
	if on("out"):
		await out_of()
	if on("sink"):
		await sink()
	if on("ford2") or on("ford") or on("wolves") or on("wolves2") or on("sword") or on("saddle"):
		await mount_home()
	if on("ford"):
		await ford()
	if on("ford2"):
		await brook()
	if on("wolves") or on("wolves2"):
		await wolves()
	if on("saddle") or on("sword"):
		await fight_from_it()
	if on("boat"):
		if ValleyMounts.of(p.v).is_mounted(0):
			ValleyMounts.of(p.v).dismount(0)
			await p.idle(2.0)
		await boat()
	fin()


func boat() -> void:
	var vw := ValleyWater.of(p.v)
	var how: String = await p.go(vw.wade_pos(), 1.7)
	p.look_at(vw.wade_pos())
	await p.idle(0.8)
	say("A22", "at Wade's Boats (%s): '%s'" % [how, p.hud_prompt()])
	await p.key("E")
	await p.idle(1.0)
	say("A22", "E: %s buttons %s" % [p.card_text().left(300), str(p.card_ids())])
	for _k in 3:
		if p.card_ids().has("hire"):
			break
		for id: String in p.card_ids():
			if id.containsn("boat") or id.containsn("skiff"):
				await p.press_card(id)
				await p.idle(0.7)
				break
	var c0 := p.purse()
	await p.press_card("hire")
	await p.idle(0.8)
	await p.close_all()
	say("A22", "hired %s for %d" % [str(vw.hires), c0 - p.purse()])
	var step := Vector3(ValleyWater.JETTY_STEP.x, 0, ValleyWater.JETTY_STEP.y)
	how = await p.go(step, 0.35, false)
	p.look_at(Vector3(ValleyWater.MOOR_AT.x, 0, ValleyWater.MOOR_AT.y))
	await p.idle(0.8)
	say("A22", "on the jetty's head (%s) at %s: '%s'" % [how, str(me().global_position.snappedf(0.1)), p.hud_prompt()])
	await p.key("E")
	await p.idle(2.0)
	say("A22", "E: aboard %s" % str(vw.is_aboard(0)))
	if not vw.is_aboard(0):
		return
	var at0 := me().global_position
	for goal: Vector3 in [Vector3(-82, 0, 12), Vector3(-90, 0, 5), Vector3(-70, 0, 55), Vector3(-80, 0, 62), Vector3(-110, 0, 35)]:
		Input.action_press(&"move_forward")
		var t := Engine.get_physics_frames()
		var last := me().global_position
		while Engine.get_physics_frames() - t < 60 * 30:
			p.look_at(goal)
			await ticks(60)
			if me().global_position.distance_to(last) < 0.1 and Engine.get_physics_frames() - t > 200:
				break
			last = me().global_position
		Input.action_release(&"move_forward")
		await p.idle(0.7)
		var pr := p.hud_prompt()
		var n0 := p.toasts.size()
		await p.key("E")
		await p.idle(2.5)
		say("A22", "rowed toward %s: %s, %.0f m from the jetty, prompt '%s'; E: aboard %s, told %s" % [str(goal), str(me().global_position.snappedf(0.1)), me().global_position.distance_to(at0), pr, vw.is_aboard(0), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))])
		if not vw.is_aboard(0):
			break
	var q := me().global_position
	say("A22", "E: aboard %s, on the floor %s, in water %s at %s, %.0f m from where he boarded" % [vw.is_aboard(0), me().is_on_floor(), me().in_water, str(q.snappedf(0.1)), q.distance_to(at0)])
	await p.walk_keys(q + (q - at0).normalized() * 6.0, 1.0, 6.0)
	say("A22", "and walks on to %s" % str(me().global_position.snappedf(0.1)))


## Walls of the town by height: he runs at each with W, jumps with Space, and is he on top?
func wall() -> void:
	var sp := p.v.get_world_3d().direct_space_state
	var found := {}
	for x in range(-60, 62, 3):
		for z in range(-60, 62, 3):
			var gy := w.ground_y_at(x, z)
			for k in 4:
				var d := Vector3(1, 0, 0).rotated(Vector3.UP, TAU * k / 4.0)
				var from := Vector3(x, gy, z)
				var low := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3(0, 0.45, 0), from + Vector3(0, 0.45, 0) + d * 3.0, 1))
				if low.is_empty() or absf((low.normal as Vector3).y) > 0.2:
					continue
				var hit: Vector3 = low.position
				var over := hit + d * 0.3
				var top := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(over.x, gy + 3.6, over.z), Vector3(over.x, gy - 0.5, over.z), 1))
				if top.is_empty() or (top.normal as Vector3).y < 0.9:
					continue
				var foot := w.ground_y_at(hit.x - d.x * 0.5, hit.z - d.z * 0.5)
				var h: float = (top.position as Vector3).y - foot
				if absf(foot - gy) > 0.25 or h < 0.75 or h > 3.2:
					continue
				var key := 1.0 if h < 1.0 else (1.45 if h < 1.45 else (1.9 if h < 1.9 else (2.3 if h < 2.35 else 3.0)))
				if not found.has(key):
					found[key] = []
				if (found[key] as Array).size() < 3:
					(found[key] as Array).append([hit - d * 1.2, d, h, (low.collider as Node).get_parent().name + "/" + (low.collider as Node).name])
	for key: float in found:
		for r: Array in found[key]:
			var a := me()
			await p.teleport(r[0])
			await p.idle(0.4)
			var y0 := a.global_position.y
			p.look_at(a.global_position + (r[1] as Vector3) * 5.0)
			Input.action_press(&"move_forward")
			await ticks(25)
			var climbed := false
			await tap(KEY_SPACE)
			var best := y0
			for i in 150:
				await physics_frame
				climbed = climbed or a.climbing()
				if a.is_on_floor():
					best = maxf(best, a.global_position.y)
			Input.action_release(&"move_forward")
			say("V75 G153", "wall %.2f m high (%s): W and Space: climbed %s, stood %.2f m higher -> %s" % [r[2], r[3], climbed, best - y0, "UP" if best - y0 > float(r[2]) - 0.25 else "not up"])
	if found.is_empty():
		say("V75 G153", "no wall found by the rays")


## Into the pond from the bank and out again at eight places round it, by W alone (and Space).
func out_of() -> void:
	var a := me()
	var mid := Vector2(-84, 32)
	for k in 10:
		var d := Vector2.from_angle(TAU * k / 10.0)
		await p.teleport(Vector3(mid.x, 0, mid.y))
		await p.idle(1.0)
		var wl := w.water_level_at(mid.x, mid.y)
		var t := Engine.get_physics_frames()
		var goal := Vector3(mid.x + d.x * 60.0, 0, mid.y + d.y * 60.0)
		Input.action_press(&"move_forward")
		var shore := -1
		var out_t := -1.0
		var was := a.global_position
		var still := 0
		while Engine.get_physics_frames() - t < 60 * 70:
			p.look_at(goal)
			await physics_frame
			var q := a.global_position
			still = still + 1 if q.distance_to(was) < 0.01 else 0
			was = q
			if still > 30 and shore < 0:
				shore = Engine.get_physics_frames()
			if still > 40:
				p.raw_key(KEY_SPACE, true)
				await ticks(5)
				p.raw_key(KEY_SPACE, false)
				still = 0
			if not a.in_water and a.is_on_floor():
				out_t = (Engine.get_physics_frames() - t) / 60.0
				break
		Input.action_release(&"move_forward")
		say("V74 A25", "from the pond's middle %s toward %d degrees: %s at %s; stopped at the bank for %.1f s" % [str(wl), k * 36, "OUT after %.1f s" % out_t if out_t > 0.0 else "NOT OUT in 70 s", str(a.global_position.snappedf(0.1)), 0.0 if shore < 0 else (Engine.get_physics_frames() - shore) / 60.0])
		a.vitals.hp = a.vitals.max_hp


func sink() -> void:
	var a := me()
	var g := p.v.valley_gear.gear
	var best := Vector3.INF
	for x in range(-110, -50, 2):
		for z in range(0, 70, 2):
			var wl := w.water_level_at(x, z)
			if is_finite(wl) and wl - w.ground_y_at(x, z) > 1.7 and (best == Vector3.INF or wl - w.ground_y_at(x, z) > best.y):
				best = Vector3(x, wl - w.ground_y_at(x, z), z)
	say("A26", "the pond's deepest place %s (depth in the middle number)" % str(best))
	for c: Array in [["in a shirt", []], ["in plate", ["arm.breastplate", "arm.greaves", "arm.great_helm", "arm.gauntlets", "arm.spaulders", "arm.vambraces", "arm.sabatons"]]]:
		for sl: String in ["torso", "legs", "head", "hands", "arms", "feet", "off_hand", "main_hand", "cloak"]:
			g.unequip(sl)
		for id: String in c[1]:
			var it := GearMaker.make(g.ledger.data, id, GearMaker.context(p.v.session, 0, "rich", 720), {"tier": "steel"})
			g.take_new(it, false)
			g.equip(it.item_id)
		await p.idle(1.5)
		await down(Vector3(best.x, w.water_level_at(best.x, best.z) - 1.2, best.z))
		var kg: float = a.swim_controller.armour_of(SwimController.actor_key(a.slot, a.actor_id)) if a.swim_controller != null else -1.0
		a.vitals.stamina = a.vitals.max_stamina                    # HARNESS: rested
		# 1. nothing pressed: does he float?
		var y0 := a.global_position.y
		await ticks(180)
		var y1 := a.global_position.y
		# 2. Space held: does he come up, and swim a way?
		p.raw_key(KEY_SPACE, true)
		await ticks(240)
		p.raw_key(KEY_SPACE, false)
		var y2 := a.global_position.y
		var from := a.global_position
		Input.action_press(&"move_forward")
		p.look_at(Vector3(-55, 0, 20))
		var swam := 0.0
		var down_at := -1.0
		var t := Engine.get_physics_frames()
		while Engine.get_physics_frames() - t < 60 * 40:
			await physics_frame
			swam = maxf(swam, Vector2(a.global_position.x - from.x, a.global_position.z - from.z).length())
			if a.is_down():
				down_at = (Engine.get_physics_frames() - t) / 60.0
				break
			if not a.in_water and a.is_on_floor():
				break
		Input.action_release(&"move_forward")
		say("A26", "%s (%.1f kg on him): head %.2f m under after 3 s with no key; after 4 s of Space %.2f m under; then W for the bank: %.1f m, %s; told %s" % [c[0], kg, w.water_level_at(best.x, best.z) - y1 - 1.7, w.water_level_at(best.x, best.z) - y2 - 1.7, swam,
			"DROWNED after %.1f s" % down_at if down_at > 0.0 else (("ashore after %.1f s, wind left %.0f" % [(Engine.get_physics_frames() - t) / 60.0, a.vitals.stamina]) if not a.in_water else "still in it after 40 s"), str(p.toasts.slice(-4).map(func(x: Dictionary) -> String: return String(x.text)))])
		for _w in 80:
			if not me().is_down():
				break
			await p.idle(0.5)
		await p.idle(4.0)
		await p.close_all()
		a.vitals.hp = a.vitals.max_hp


## In the saddle through the river by W, there and back, in the valley.
func ford() -> void:
	var m := ValleyMounts.of(p.v)
	var spots: Array = []
	for x in range(-150, -90, 6):
		for z in range(-60, 90, 10):
			var wl := w.water_level_at(x, z)
			if is_finite(wl) and wl - w.ground_y_at(x, z) > 0.5:
				spots.append(Vector2(x, z))
	say("V84", "%d wet places between x -150 and -90" % spots.size())
	var done := 0
	for s: Vector2 in spots:
		if done >= 6:
			break
		# the two dry banks to either side of it, on a line
		var ends: Array = []
		var dirs := Vector2(1, 0)
		for ang in [0.0, 0.8, 1.57, 2.36]:
			var d := Vector2(1, 0).rotated(ang)
			var e: Array = []
			for sg: float in [-1.0, 1.0]:
				for r in range(2, 26):
					var q := s + d * sg * r
					var wl2 := w.water_level_at(q.x, q.y)
					if not is_finite(wl2) or wl2 < w.ground_y_at(q.x, q.y) - 0.1:
						e.append(s + d * sg * (r + 5))
						break
			if e.size() == 2 and (ends.is_empty() or (e[0] as Vector2).distance_to(e[1]) < (ends[0] as Vector2).distance_to(ends[1])):
				ends = e
				dirs = d
		if ends.is_empty() or (ends[0] as Vector2).distance_to(ends[1]) > 40.0:
			continue
		done += 1
		await down(ground(ends[0]))
		if not m.is_mounted(0):
			say("V84", "HARNESS mounts him %s" % str(m.mount(0)))
			await p.idle(2.5)
		var hb: Node3D = m.body(0)
		var goal := Vector3(ends[1].x, 0, ends[1].y)
		Input.action_press(&"move_forward")
		var t := Engine.get_physics_frames()
		var wet := 0
		var swam := 0
		var ok := false
		while Engine.get_physics_frames() - t < 60 * 35:
			p.look_at(goal)
			await physics_frame
			var q := hb.global_position
			var wl3 := w.water_level_at(q.x, q.z)
			wet += int(is_finite(wl3) and wl3 - q.y > 0.3)
			swam += int(p.v.player_actor.is_swimming)
			if Vector2(q.x, q.z).distance_to(ends[1]) < 3.0:
				ok = true
				break
		Input.action_release(&"move_forward")
		say("V84", "ridden from %s to %s: %s in %.0f s, in the water %d ticks, he swam %d, mounted %s, ends %.1f m short at %s" % [str(ends[0]), str(ends[1]), "ACROSS" if ok else "NOT ACROSS", (Engine.get_physics_frames() - t) / 60.0, wet, swam, m.is_mounted(0),
			Vector2(hb.global_position.x, hb.global_position.z).distance_to(ends[1]), str(hb.global_position.snappedf(0.1))])


## S19: he sits on her among five wolves for a minute, then rides at a walk among them.
func wolves() -> void:
	var m := ValleyMounts.of(p.v)
	var ce := p.v.combat_encounters
	var ws: Array = ce._wolves.filter(func(x: Dictionary) -> bool: return bool(x["alive"]))
	if ws.is_empty():
		say("S19", "no wolf")
		return
	await down((ws[0]["pos"] as Vector3) + Vector3(5, 0.1, 0))
	if not m.is_mounted(0):
		m.mount(0)
		await p.idle(2.5)
	for c: String in ["in the saddle", "on foot (control)"]:
		if c.begins_with("on foot"):
			await p.key("E")
			await p.idle(3.0)
			if m.is_mounted(0):
				m.dismount(0)
				await p.idle(2.0)
		me().vitals.hp = me().vitals.max_hp
		if "wolves2" in parts:                                  # HARNESS: near him, and the pack has seen him
			await down((ws[0]["pos"] as Vector3) + Vector3(5, 0.1, 0))
			ce._alert_wolf_pack(String(ws[0]["id"]))
		var hp0 := me().vitals.hp
		var t := Engine.get_physics_frames()
		var hurt := 0
		var last := hp0
		var strikes := 0
		var states := {}
		var was := {}
		var nearest := INF
		while Engine.get_physics_frames() - t < 60 * (50 if m.is_mounted(0) else 25) and not me().is_down():
			await physics_frame
			for x: Dictionary in ws:
				var s := String(x["state"])
				states[s] = int(states.get(s, 0)) + 1
				if s in ["active", "attack", "lunge", "bite"] and String(was.get(x["id"], "")) != s:
					strikes += 1
				was[x["id"]] = s
				if bool(x["alive"]):
					nearest = minf(nearest, (x["pos"] as Vector3).distance_to(me().global_position))
			if me().vitals.hp < last - 0.1:
				hurt += 1
			last = me().vitals.hp
		say("S19", "%s among %d wolves, mounted %s: %.0f s, bites started %d, hurt %d times, health %.0f -> %.0f, nearest %.1f m, their states %s, the horse %s" % [c, ws.size(), m.is_mounted(0), (Engine.get_physics_frames() - t) / 60.0, strikes, hurt, hp0, me().vitals.hp, nearest, str(states), str(m.body(0).get("stamina"))])


## Two of the crag's outlaws from the war saddle: the sword first, then a spear at the gallop; his own health.
func fight_from_it() -> void:
	var m := ValleyMounts.of(p.v)
	for _w in 60:
		if not me().is_down():
			break
		await p.idle(0.5)
	await p.close_all()
	me().vitals.hp = me().vitals.max_hp
	var vs := ValleySaddle.find(p.v)
	vs.owned[0] = ["war_saddle"]                                 # HARNESS
	say("G166", "HARNESS war saddle: %s" % str(vs.fit(0, "war_saddle")))
	var ce := p.v.combat_encounters
	for base: String in (["wpn.blade.arming", "wpn.polearm.spear"] if not "sword" in parts else ["wpn.blade.arming"]):
		var foes := ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman"].filter(func(i: String) -> bool: return bool(f_(i).get("alive", false)))
		if foes.is_empty():
			break
		await down((f_(foes[0])["pos"] as Vector3) + Vector3(22, 0.1, 8))
		if not m.is_mounted(0):
			m.saddle_horse(0)
			m.body(0).place(me().global_position + Vector3(1.4, 0, 0), 0.0)
			await p.idle(0.8)
			await p.key("E")
			await p.idle(2.5)
			if not m.is_mounted(0):
				say("G166", "HARNESS mounts: %s" % str(m.mount(0)))
				await p.idle(2.5)
			await down((f_(foes[0])["pos"] as Vector3) + Vector3(22, 0.1, 8))      # (mounted: she goes with him)
		await arm(base)
		me().vitals.hp = me().vitals.max_hp
		hits.clear()
		var hb: Node3D = m.body(0)
		var t := Engine.get_physics_frames()
		var swings := 0
		var thrown_ := false
		var ch0: int = vs.charges
		while Engine.get_physics_frames() - t < 60 * 150 and not me().is_down():
			if not m.is_mounted(0):
				thrown_ = true
				break
			var alive := ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman"].filter(func(i: String) -> bool: return bool(f_(i).get("alive", false)))
			if alive.is_empty():
				break
			alive.sort_custom(func(x: String, y: String) -> bool: return me().global_position.distance_to(f_(x)["pos"]) < me().global_position.distance_to(f_(y)["pos"]))
			var f := f_(alive[0])
			var fp: Vector3 = f["pos"]
			var to := fp - hb.global_position
			to.y = 0.0
			# past him, a metre and a quarter to his left, so that he is on the rider's right
			var aside := to.normalized().cross(Vector3.UP) * (-1.25 if base.contains("blade") else -0.6)
			var goal := fp + aside + to.normalized() * 16.0
			Input.action_press(&"move_forward")
			Input.action_press(&"sprint")
			var struck := false
			var held := 0
			for i in 60 * 7:
				await physics_frame
				fp = f["pos"]
				var d := Vector2(fp.x - me().global_position.x, fp.z - me().global_position.z).length()
				if not struck and d > 4.0:
					var to2 := (fp - hb.global_position)
					to2.y = 0
					p.look_at(fp + to2.normalized().cross(Vector3.UP) * (-1.25 if base.contains("blade") else -0.4) + to2.normalized() * 4.0)
				if not struck and d < (7.0 if base.contains("spear") else 5.0):
					struck = true
					swings += 1
					p.mouse(MOUSE_BUTTON_LEFT, true)
				if struck:
					held += 1
					if d < 4.5:
						p.look_at(fp)
					if held == (28 if base.contains("blade") else 45):
						p.mouse(MOUSE_BUTTON_LEFT, false)
					if held > 90:
						break
				if not m.is_mounted(0) or me().is_down():
					break
			p.mouse(MOUSE_BUTTON_LEFT, false)
			if not struck:
				say("G166", "no pass: she stands at %s, he %.0f m off, she refuses '%s' %s, held %s, page %s" % [str(hb.global_position.snappedf(0.1)), me().global_position.distance_to(f["pos"]), hb.get("refusal"), str(hb.get("refusals")), w.is_held(me()), p.panel()])
				await p.close_all()
			p.look_at(goal)
			await ticks(110)
			Input.action_release(&"move_forward")
			Input.action_release(&"sprint")
		say("G166 V69 A19", "%s from the war saddle: %.0f s, %d passes, %d hits %s, charges %d, thrown %s, down %s, health %.0f; outlaws left %s" % [base, (Engine.get_physics_frames() - t) / 60.0, swings, hits.size(), str(hits.map(func(h: Dictionary) -> String: return "%s %.0f" % [String(h["target_id"]).trim_prefix("bandit_"), h["damage"]])), int(vs.charges) - ch0, thrown_, me().is_down(), me().vitals.hp,
			str(["bandit_skirmisher", "bandit_cleaver", "bandit_marksman"].filter(func(i: String) -> bool: return bool(f_(i).get("alive", false))))])
		for _w in 60:
			if not me().is_down():
				break
			await p.idle(0.5)
		await p.close_all()


## V84 on the open country: shallows with dry land on both sides, no deeper on the way than she wades; ridden through by W and back.
func brook() -> void:
	var m := ValleyMounts.of(p.v)
	var got: Array = []
	for x in range(-900, 901, 9):
		for z in range(-900, 901, 9):
			if got.size() >= 40:
				break
			var wl := w.water_level_at(x, z)
			var dp := wl - w.ground_y_at(x, z)
			if not is_finite(wl) or dp < 0.35 or dp > MountData.deep_m - 0.1:
				continue
			for ang: float in [0.0, 0.785, 1.57, 2.356]:
				var d := Vector2(1, 0).rotated(ang)
				var e: Array = []
				var most := 0.0
				var steep := false
				for sg: float in [-1.0, 1.0]:
					var y0 := w.ground_y_at(x, z)
					for r in range(1, 15):
						var q := Vector2(x, z) + d * sg * r
						var gy := w.ground_y_at(q.x, q.y)
						var wl2 := w.water_level_at(q.x, q.y)
						steep = steep or absf(gy - y0) > 0.6
						y0 = gy
						if not is_finite(wl2) or wl2 < gy - 0.05:
							e.append(Vector2(x, z) + d * sg * (r + 4))
							break
						most = maxf(most, wl2 - gy)
				if e.size() == 2 and most < MountData.deep_m - 0.05 and not steep:
					got.append([e[0], e[1], most])
					break
	say("V84", "%d shallows found with dry land on both sides" % got.size())
	var last := Vector2.INF
	var n := 0
	var across := 0
	for r: Array in got:
		if n >= 5:
			break
		if last != Vector2.INF and last.distance_to(r[0]) < 60.0:
			continue
		last = r[0]
		n += 1
		await down(ground(r[0]))
		if not m.is_mounted(0):
			m.mount(0)
			await p.idle(2.5)
		for turn in 2:
			var goal2: Vector2 = r[1 - turn]
			var hb: Node3D = m.body(0)
			var wet := 0
			var ok := false
			var t := Engine.get_physics_frames()
			Input.action_press(&"move_forward")
			while Engine.get_physics_frames() - t < 60 * 30:
				p.look_at(Vector3(goal2.x, 0, goal2.y))
				await physics_frame
				var q := hb.global_position
				var wl := w.water_level_at(q.x, q.z)
				wet += int(is_finite(wl) and wl - q.y > 0.2)
				if Vector2(q.x, q.z).distance_to(goal2) < 2.0:
					ok = true
					break
			Input.action_release(&"move_forward")
			across += int(ok and wet > 0)
			say("V84", "brook %d, %s, %.2f m deep, %s: %s in %.0f s, %d ticks in the water, mounted %s, refused '%s'" % [n, str(r[turn]), r[2], "there" if turn == 0 else "back", "THROUGH" if ok else "NOT THROUGH", (Engine.get_physics_frames() - t) / 60.0, wet, m.is_mounted(0), str(hb.get("refusals"))])
			await p.idle(0.5)
			if not ok:
				break
	say("V84", "ridden through water %d times" % across)
