extends "res://tests/qa/pt6/pq_day.gd"
## QA AUDIT_12: the lock among townsfolk, and the leap. In Belorgard's square by day, near two residents:
##  L1 the middle button with nobody hostile about: on whom does it go?
##  L2 HARNESS puts a foe's row (it stands 3 m before him, then falls) beside the town's own rows: whom does the lock take when it falls?
##  L3 a flick to the side during the fight: whom does it take?
##  L4 the aid for aiming (soft_lock, from the eye, 2 degrees off a resident): does a shot bend to a neighbour?
##  J1 SPACE: frames of the leap in which the body is posed as if it stood on the ground.
var foe := {"id": "qa:foe", "name": "foe", "valid": true, "hostile": true, "aggro": true, "height": 1.7, "radius": 0.35}
var with_foe := false


func foe_rows(_s: int) -> Array:
	return [foe] if with_foe else []


func mmb() -> void:
	p.mouse(MOUSE_BUTTON_MIDDLE, true)
	await p.frames(3)
	p.mouse(MOUSE_BUTTON_MIDDLE, false)
	await p.frames(6)


func _run() -> void:
	p = PT.new(self, "py_lock_%d" % OS.get_process_id())
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS: ten in the morning
	await p.idle(3.0)
	await p.close_all()
	var pc := p.v.player_ctrl
	var a := p.v.player_actor
	for _t in 3:
		var best := {}
		var bd := INF
		for o: Dictionary in p.v._deeds_presenter().observers():
			var d := a.global_position.distance_to(o.pos)
			if d < bd:
				bd = d
				best = o
		await p.go(best.pos, 3.0, true)
	var fell := a.global_position
	var near: Array = p.v._deeds_presenter().observers().filter(func(o: Dictionary) -> bool: return fell.distance_to(o.pos) < 8.0)
	if near.is_empty():
		print("[lock] nobody within 8 m; HARNESS void")
		quit(1)
		return
	var who: Dictionary = near[0]
	p.look_at(who.pos)
	await p.idle(0.5)
	print("[lock] rows for the lock: %s" % str(p.v._lock_on_candidates(0).map(func(r: Dictionary) -> String: return "%s(%s) hostile %s %.1fm" % [r.id, r.get("name", "?"), r.get("hostile", "unsaid"), fell.distance_to(r.point)])))
	await mmb()
	print("[lock] L1 the button before %s: '%s'" % [who.get("name", who.id), pc.lock.target_id])
	pc.lock.clear()
	with_foe = true
	pc.lock.add_provider(Callable(self, &"foe_rows"))
	var side: Vector3 = ((who.pos as Vector3) - fell)
	var dir := Vector3(side.x, 0, side.z).normalized().rotated(Vector3.UP, deg_to_rad(35.0))
	foe["point"] = fell + dir * 3.0 + Vector3(0, 1.2, 0)
	foe["feet"] = fell + dir * 3.0
	p.look_at(foe["feet"])
	await p.idle(0.3)
	await mmb()
	var on := pc.lock.target_id
	pc.lock.switch_target(self, -1.0, a.global_position, pc.cam.global_position, a.get_world_3d().direct_space_state, [a.get_rid()])
	var fl := pc.lock.target_id
	if fl == on:
		pc.lock.switch_target(self, 1.0, a.global_position, pc.cam.global_position, a.get_world_3d().direct_space_state, [a.get_rid()])
		fl = pc.lock.target_id
	print("[lock] L3 a flick from the foe takes: '%s'" % fl)
	pc.lock.clear()
	p.look_at(foe["feet"])
	await p.idle(0.3)
	await mmb()
	on = pc.lock.target_id
	foe["valid"] = false
	await p.idle(1.5)
	print("[lock] L2 locked on '%s'; it falls; the lock is now on '%s'" % [on, pc.lock.target_id])
	pc.lock.clear()
	with_foe = false
	var eye := pc.cam.global_position
	var at: Vector3 = INF * Vector3.ONE
	for o: Dictionary in p.v._deeds_presenter().observers():
		if a.global_position.distance_to(o.pos) < a.global_position.distance_to(at):
			at = o.pos
	var f := (at + Vector3(0, 1.35, 0) - eye).normalized().rotated(Vector3.UP, deg_to_rad(2.0))
	print("[lock] L4 aim 2 degrees off a neighbour: soft lock on %s (aim_assist %.2f, SOFT_LOCK_DEG %.1f)" % [pc.lock.soft_lock(self, eye, f, a.get_world_3d().direct_space_state, [a.get_rid()], LockOnTargeter.SOFT_LOCK_DEG * pc.aim_assist).get("id", "nobody"), pc.aim_assist, LockOnTargeter.SOFT_LOCK_DEG])
	p.raw_key(KEY_SPACE, true)
	var row: Array = []
	for i in 70:
		await physics_frame
		if i == 3:
			p.raw_key(KEY_SPACE, false)
		row.append([a.is_on_floor(), a.anim.on_floor, snappedf(a.velocity.y, 0.1), snappedf(a.anim.air_w, 0.01)])
	var air := row.filter(func(r: Array) -> bool: return not r[0])
	var wrong := air.filter(func(r: Array) -> bool: return r[1])
	print("[lock] J1 the leap: %d ticks in the air, in %d of them posed as on the ground; vy there %s; air_w %s" % [air.size(), wrong.size(), str(wrong.map(func(r: Array) -> float: return r[2])), str(air.map(func(r: Array) -> float: return r[3]))])
	print("[lock] errors %d %s" % [p.trap.count, str(p.trap.lines).left(900)])
	quit(0)
