extends SceneTree
## QA, SP's V71 and V72: the crag's three outlaws with the bow alone; then a fight each by Flame, Tide and Storm alone
## (5, 6, 7; the wolves and the outlaws, one foe down is a win). He shoots from afar, gives ground when somebody comes
## near, never strikes. HARNESS: Ser Aldric's practice arms lent, full health before each fight, set down near.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func aim(at: Vector3) -> void:
	p.look_at(at)
	var pc := p.v.player_ctrl
	for _k in 3:
		var ray := p.v._player_aim_ray()
		var o: Vector3 = ray["origin"]
		var f: Vector3 = ray["forward"]
		var to := at - o
		pc.cam_pitch += atan2(to.y, Vector2(to.x, to.z).length()) - asin(clampf(f.normalized().y, -1.0, 1.0))
		pc.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
		await p.frames(2)


func in_hand(want: String) -> bool:
	for _q in 10:
		if p.v._active_archetype() == want:
			return true
		await p.key("Q")
		await p.idle(0.8)
	return false


## Shoots until nobody is left within 45 m, he is down, or the time is up.
func shoot(label: String, spell: bool, need: int, max_s: float) -> void:
	var a := p.v.player_actor
	var hits: Array = []
	var cb := func(h: Dictionary) -> void: hits.append("%s>%s %.0f" % [h.get("source", "?"), String(h.get("target_id", "?")).right(10), float(h.get("damage", 0))])
	p.v.combat_encounters.combat_hit.connect(cb)
	var dead0 := p.foes().size()
	var t := Time.get_ticks_msec()
	var shots := 0
	var hp0 := a.hp
	var gave := 0
	await aim((p.nearest_foe(45.0).get("pos", a.global_position + Vector3(0, 0, 5)) as Vector3) + Vector3(0, 1, 0))
	p.mouse(MOUSE_BUTTON_MIDDLE, true)                  # locks on, as the guide says
	await p.frames(4)
	p.mouse(MOUSE_BUTTON_MIDDLE, false)
	await p.idle(0.4)
	print("[ranged]    locked on '%s'" % str(p.v.player_ctrl.lock.target_id))
	while Time.get_ticks_msec() - t < int(max_s * 1000.0) and not a.is_down():
		var f := p.nearest_foe(45.0)
		if f.is_empty() or dead0 - p.foes().size() >= need:
			break
		var d := a.global_position.distance_to(f["pos"])
		if d < 2.6 and not spell or d < 1.4:                                     # too near: he turns and runs a few metres, down the open side
			var away: Vector3 = a.global_position + (a.global_position - (f["pos"] as Vector3)).normalized().rotated(Vector3.UP, 0.5) * 9.0
			await p.walk_keys(away, 1.0, 1.6, true)
			gave += 1
			f = p.nearest_foe(45.0)
			if f.is_empty():
				break
		await aim((f["pos"] as Vector3) + Vector3(0, 0.55 if String(f.get("kind", "")) == "wolf" else 1.1, 0))
		p.mouse(MOUSE_BUTTON_LEFT, true)
		await p.idle(0.75 if not spell else 0.15)
		var g := p.nearest_foe(45.0)
		if not g.is_empty():                              # the arrow drops: a hand higher for every ten metres
			var gd := a.global_position.distance_to(g["pos"])
			await aim((g["pos"] as Vector3) + Vector3(0, (0.55 if String(g.get("kind", "")) == "wolf" else 1.1) + (0.0 if spell else gd * gd * 0.0022), 0))
		p.mouse(MOUSE_BUTTON_LEFT, false)
		shots += 1
		await p.idle(0.35 if not spell else 0.7)
	p.v.combat_encounters.combat_hit.disconnect(cb)
	var q := PhysicsRayQueryParameters3D.create(a.global_position + Vector3(0, 1.5, 0), (p.nearest_foe(60.0).get("pos", a.global_position + Vector3(0, 0, 1)) as Vector3) + Vector3(0, 1.0, 0), 1)
	print("[ranged]    a clear line at the end: %s" % str(p.v.get_world_3d().direct_space_state.intersect_ray(q).is_empty()))
	print("[ranged] %s: %s in %.0f s, %d shots, %d hits, gave ground %d times, hp %.0f -> %.0f, foes down %d; hits %s" % [label, "HE IS DOWN" if a.is_down() else ("WON" if dead0 - p.foes().size() >= need else ("nobody near any more" if p.nearest_foe(45.0).is_empty() else "time up")),
		(Time.get_ticks_msec() - t) / 1000.0, shots, hits.size(), gave, hp0, a.hp, dead0 - p.foes().size(), str(hits).left(420)])
	for _w in 60:
		if not a.is_down():
			break
		await p.idle(0.5)
	a.vitals.hp = a.vitals.max_hp if "max_hp" in a.vitals else 100.0
	a.hp = 100.0
	await p.idle(1.0)


func _run() -> void:
	p = PT.new(self, "ranged")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	p.v.valley_gear.lend_practice_arms("Ser Aldric")
	await p.idle(1.0)
	var crag: Vector3 = p.v.world.watchtower_pos
	print("[ranged] bow in hand %s" % str(await in_hand("recurve_bow")))
	var f0 := p.foes().filter(func(r: Dictionary) -> bool: return String(r.kind) == "bandit")
	var by: Vector3 = f0[0]["pos"] if not f0.is_empty() else crag
	await p.teleport(Vector3(by.x + 8.0, 0, by.z + 6.0))
	await p.idle(1.0)
	await shoot("the crag's three with the bow alone", false, 3, 150.0)
	print("[ranged] staff in hand %s" % str(await in_hand("spell_staff")))
	for el: Array in [["5", KEY_5, "Flame"], ["6", KEY_6, "Tide"], ["7", KEY_7, "Storm"]]:
		p.raw_key(el[1], true)
		await p.frames(3)
		p.raw_key(el[1], false)
		await p.idle(0.5)
		var by_num: String = str(p.v._valley_spells().element_of(0))
		p.raw_key(KEY_TAB, true)
		await p.idle(0.7)
		var wheel: Array = root.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree() and ["flame", "tide", "storm", "spell"].any(func(x: String) -> bool: return l.text.containsn(x))).map(func(l: Label) -> String: return l.text)
		p.raw_key(KEY_TAB, false)
		await p.idle(0.4)
		var cells: Array = [5, 6, 7].map(func(c: int) -> String: return str(p.v.valley_gear.gear.quick(c)).left(80))
		var by_tab: String = str(p.v._valley_spells().element_of(0))
		for i in 3:
			if String(p.v._valley_spells().element_of(0)) != {"Flame": "fire", "Tide": "water", "Storm": "charge"}[el[2]]:
				p.v._valley_spells().select_spell(0, i)             # HARNESS, where the keys do not choose it
		print("[ranged] key %s chose '%s', Tab held 0.7 s and let go '%s', on the screen %s; quick cells 5-7 %s; now '%s'" % [el[0], by_num, by_tab, str(wheel).left(200), str(cells), str(p.v._valley_spells().element_of(0))])
		var w := p.foes().filter(func(r: Dictionary) -> bool: return String(r.kind) == "wolf")
		var at: Vector3 = w[0]["pos"] if not w.is_empty() else Vector3(crag.x, 0, crag.z)
		await p.teleport(Vector3(at.x + 13.0, 0, at.z - 4.0))
		await p.idle(1.0)
		await in_hand("spell_staff")                            # 5 may have put the lent staff away: it lies there
		await shoot("%s alone (key %s, chosen: %s), against %s" % [el[2], el[0], str(p.v._valley_spells().element_of(0)), "a wolf" if not w.is_empty() else "an outlaw"], true, 1, 90.0)
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)
