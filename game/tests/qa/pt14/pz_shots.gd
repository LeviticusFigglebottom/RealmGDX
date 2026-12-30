extends "res://tests/qa/pt14/pz_things.gd"
## QA AUDIT_13: the bow tapped and drawn, and three javelins one after another, by keys (the lead's order of 29 December), at the yard's straw
## men (where=valley) and in Hollowbone Barrow (where=barrow: at the first foe, or at the wall when none is in sight).
## HARNESS: Ser Aldric's arms lent; in the barrow his health is kept full.
var where_ := "valley"


func inhand2() -> String:
	return "%s / bar %s" % [inhand(), p.v._active_archetype()]


func pull(secs: float) -> void:
	p.mouse(MOUSE_BUTTON_LEFT, true)
	await p.idle(secs)
	if secs > 0.3:
		await aim(at_())                      # (the lens moves as he draws: a player's eye follows)
	p.mouse(MOUSE_BUTTON_LEFT, false)


func shots_n() -> int:
	return p.v.player_projectiles_root.get_child_count() if p.v.player_projectiles_root != null else -1


func things() -> int:
	return (p.v.valley_gear.gear.ledger.list_items(0) as Array).filter(func(it: ItemModel) -> bool: return String(it.base_id).begins_with("wpn.thrown.")).size()


func at_() -> Vector3:
	if where_ == "valley":
		var st: Dictionary = p.v.combat_encounters.get_target_status("dummy_timber")
		return (st.get("pos", Vector3.INF) as Vector3) + Vector3(0, 1.1, 0)
	var f := p.nearest_foe(25.0)
	for r: Dictionary in p.foes():
		if open_to(r) and (not open_to(f) or p.v.player_actor.global_position.distance_to(r["pos"]) < p.v.player_actor.global_position.distance_to(f["pos"])):
			f = r
	return (f["pos"] as Vector3) + Vector3(0, 1.0, 0) if not f.is_empty() else p.v.player_actor.global_position + Vector3(sin(p.v.player_actor.face_yaw), 0.15, cos(p.v.player_actor.face_yaw)) * 6.0 + Vector3(0, 1.2, 0)


func open_to(f: Dictionary) -> bool:
	var a := p.v.player_actor
	var q := PhysicsRayQueryParameters3D.create(a.global_position + Vector3(0, 1.4, 0), (f["pos"] as Vector3) + Vector3(0, 1.0, 0), 1)
	q.exclude = [a.get_rid()]
	return a.global_position.distance_to(f["pos"]) < 14.0 and a.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func want(archs: Array) -> bool:
	for _q in 10:
		var ih: ItemModel = p.v.valley_gear.gear.in_hand()
		if archs.has(p.v._active_archetype()) or (archs.has("thrown") and ih != null and String(ih.base_id).begins_with("wpn.thrown.")):
			return true
		await p.key("Q")
		await p.idle(1.0)
	return false


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("where="):
			where_ = s.trim_prefix("where=")
	what = "shots_" + where_
	p = PT.new(self, "pz_" + what)
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
	await p.idle(2.0)
	await p.close_all()
	w = p.v.world
	var a := p.v.player_actor
	p.v.valley_gear.lend_practice_arms("Ser Aldric", "throw")
	await p.idle(1.0)
	if where_ == "barrow":
		await p.teleport(Vector3(-14.0, 0, 136.6))
		p.look_at(Vector3(-14.0, 0, 130.0))
		for q in 8:
			await p.idle(0.5)
			if p.hud_prompt().containsn("go down"):
				break
			p.v.player_ctrl.cam_yaw += TAU / 8.0
		await p.key("E")
		await p.idle(6.0)
		o_("in the barrow: %s; foes within 25 m %d" % [p.v._in_dungeon, p.foes().filter(func(r: Dictionary) -> bool: return a.global_position.distance_to(r["pos"]) < 25.0).size()])
	else:
		await p.teleport(at_() + Vector3(0.3, 0, 8.0))
	await p.idle(0.6)
	if where_ == "barrow":                                                   # on by keys until a foe stands in the open before him
		await want(["recurve_bow", "longbow", "bow"])
		for _k in 60:
			a.vitals.hp = a.vitals.max_hp
			var f := p.nearest_foe(80.0)
			if f.is_empty() or p.foes().any(func(r: Dictionary) -> bool: return open_to(r)):
				break
			await p.seek(f["pos"], 3.0, 1.2)
		var li: Array = p.foes().filter(func(r: Dictionary) -> bool: return open_to(r))
		var f2: Dictionary = li[0] if not li.is_empty() else p.nearest_foe(80.0)
		o_("the nearest foe: %s at %.1f m, in the open %s" % [f2.get("name", "none"), a.global_position.distance_to(f2.get("pos", Vector3.INF)), not f2.is_empty() and open_to(f2)])
	var hits: Array = []
	p.v.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: hits.append("%s>%s %.0f" % [h.get("source", "?"), String(h.get("target_id", "?")).right(12), float(h.get("damage", 0))]))
	o_("bow: %s; %s" % [await want(["recurve_bow", "longbow", "bow"]), inhand2()])
	for row: Array in ([["full drawn", 1.2], ["full drawn", 1.2]] if where_ == "barrow" else []) + [["tapped", 0.06], ["tapped", 0.06], ["tapped", 0.06], ["half drawn", 0.5], ["full drawn", 1.4], ["full drawn", 1.4], ["held 4 s", 4.0]]:
		a.vitals.hp = a.vitals.max_hp
		await aim(at_())
		var n0 := hits.size()
		var fired0 := str(p.v.last_projectile_fired)
		var st0 := a.vitals.stamina
		await pull(row[1])
		await p.idle(1.9)
		var flew := str(p.v.last_projectile_fired) != fired0
		o_("bow %s: an arrow flew %s, hits %s, stamina %.0f->%.0f, state %s%s" % [row[0], flew, str(hits.slice(n0)), st0, a.vitals.stamina, a.fsm.state, "" if flew else "  <<<<< NOTHING; last %s; told %s" % [fired0.left(120), str(p.toasts.slice(-2).map(func(x: Dictionary) -> String: return String(x.text)))]])
	o_("javelins: %s; %s; he has %d" % [await want(["javelin", "thrown", "throwing_spear"]), inhand2(), things()])
	for k in 4:
		a.vitals.hp = a.vitals.max_hp
		await aim(at_())
		var n1 := hits.size()
		var had := things()
		var h0 := inhand2()
		await pull(0.8)
		await p.idle(0.8)
		o_("javelin %d: in hand before it flew %s, he had %d, has %d, hits %s, now in hand %s, state %s" % [k + 1, h0, had, things(), str(hits.slice(n1)), inhand2(), a.fsm.state])
		await p.idle(0.7)
	await p.key("Q")
	await p.idle(1.0)
	o_("Q after them: %s" % inhand2())
	print("[%s] errors %d %s" % [what, p.trap.count, str(p.trap.lines).left(900)])
	print("[%s] DONE" % what)
	quit(0)
