extends "res://tests/qa/pt15/qa_first2h.gd"
## QA AUDIT_15: the fight by Wilkin's wagon on the crag, blow by blow: who stands where (height too), what the swing met, what lies between.
## He walks there straight from the arrival. visuals=0: without the harness for the yard. hale: his health kept.
func _run() -> void:
	var vis := not Array(OS.get_cmdline_user_args()).has("visuals=0")
	var hale := Array(OS.get_cmdline_user_args()).has("hale")
	p = Walker.new(self, "crag")
	(p as Walker).m = self
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	await p.idle(2.0)
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(9.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
	await p.idle(2.0)
	await p.close_all()
	if vis:
		p.v.combat_encounters.visuals_built = true
	if hale:
		physics_frame.connect(func() -> void:
			if p != null and is_instance_valid(p.v) and p.v.player_actor != null and not p.v.player_actor.is_down():
				p.v.player_actor.vitals.hp = p.v.player_actor.vitals.max_hp
				p.v.player_actor.vitals.stamina = 100.0)
	var to := Vector3(-42.0, 20.5, 172.0)
	var stand := Array(OS.get_cmdline_user_args()).has("stand")       # he comes only to the near side of the wagon and fights from there, as the line's mark leads him
	if stand:
		to = Vector3(-42.0, 20.5, 170.0)
	print("[crag] he sets out; %s" % await p.go(to, 0.5 if stand else 2.0, true))
	var a := p.v.player_actor
	for k in 46:
		if a.is_down():
			print("[crag] DOWN")
			break
		if hale:
			a.vitals.hp = a.vitals.max_hp
		var f := p.nearest_foe(40.0)
		if f.is_empty():
			print("[crag] no foe left")
			break
		var at: Vector3 = f["pos"]
		if Vector2(at.x - a.global_position.x, at.z - a.global_position.z).length() > (2.6 if stand else 1.9):
			await p.walk_keys(at, 1.5, 2.0)
		p.look_at(at)
		await p.click_left(3)
		await p.idle(0.55)
		f = p.nearest_foe(40.0)
		if f.is_empty():
			continue
		at = f["pos"]
		var sp := a.get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(a.global_position + Vector3(0, 1.1, 0), at + Vector3(0, 1.1, 0), 1, [a.get_rid()])
		var hit := sp.intersect_ray(q)
		print("[crag] %d %s | hero %s hp %d floor %s swing %d | %s hp %.0f %s at %s, %.1f m flat, %.1f higher | between them: %s | the swing: %s" % [k, p.clock_str(), str(a.global_position.snappedf(0.1)), roundi(a.hp), a.is_on_floor(), a.fsm.swing_id,
			f.get("name", "?"), float(f.get("hp", 0)), f.get("state", "?"), str(at.snappedf(0.1)), Vector2(at.x - a.global_position.x, at.z - a.global_position.z).length(), at.y - a.global_position.y,
			"nothing" if hit.is_empty() else "%s/%s at %.1f m" % [str((hit.collider as Node).get_parent().name), str((hit.collider as Node).name), (hit.position as Vector3).distance_to(a.global_position + Vector3(0, 1.1, 0))], str(p.v.last_melee_swing).left(150)])
	print("[crag] errors %d %s" % [p.trap.count, str(p.trap.lines).left(600)])
	quit(0)
