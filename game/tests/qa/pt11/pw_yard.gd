extends "res://tests/qa/pt6/pq_day.gd"
## QA AUDIT_10: the yard's last lesson from every side a pupil may stand on. The line is set to the yard with every lesson done but
## the spell (HARNESS: a bout with Ser Aldric first by E, for he moves in it), then from 8 bearings round each straw man, at 5 m, he
## takes the staff and casts once at the straw man's breast, by G, as the card tells him. For each: where Aldric stood, his distance
## from the line of the cast, what was hit, what was said, the crimes on the sheet. seed=N bout=0
var bout := true


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s == "bout=0":
			bout = false
	p = PT.new(self, "yard")
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	while not ValleyOrientation.is_asking(p.v) and Time.get_ticks_msec() < 150000:
		await p.idle(0.2)
	await p.key("ENTER")
	await p.idle(1.0)
	ValleyOrientation.pass_minutes(p.v, 17 * 60 + 30)       # HARNESS: nine in the morning
	await p.idle(2.0)
	await p.close_all()
	var yard := Vector3(35.5, 0, 16.0)
	await p.teleport(yard + Vector3(-3, 0, 3))
	await p.idle(1.0)
	(p.v.valley_gear as ValleyGear).lend_practice_arms("Ser Aldric", "staff")
	var a0 := aldric()
	print("[yard] Aldric at first %s" % str(a0))
	if bout:
		await p.go(a0, 1.6, false)
		p.look_at(aldric())
		await p.idle(0.5)
		print("[yard] '%s'" % p.hud_prompt())
		await p.key("E")
		await p.idle(1.0)
		await p.duel("guard", 25.0, "Ser Aldric", 14.0)
		await p.idle(12.0)
		print("[yard] Aldric after the bout %s, hp %.0f, panel '%s'" % [str(aldric()), p.v.player_actor.hp, p.panel()])
	if OS.get_cmdline_user_args().has("line=1"):
		await in_line()
		print("[yard] errors %d %s" % [p.trap.count, str(p.trap.lines).left(900)])
		quit(0)
		return
	for r: Dictionary in p.foes():
		if String(r.get("kind", "")) != "dummy":
			continue
		var d: Vector3 = r.pos
		for k in 8:
			var ang := k * TAU / 8.0
			await p.close_all()
			await p.teleport(d + Vector3(sin(ang), 0, cos(ang)) * 5.0)
			await p.idle(0.6)
			for _q in 6:
				var arch := String(p.v.player_actor.weapon.get_meta(&"archetype", "?")) if p.v.player_actor.weapon != null else "nothing"
				if arch.contains("staff"):
					break
				await p.key("Q")
				await p.idle(1.2)
			await aim(d + Vector3(0, 1.1, 0))
			var me := p.v.player_actor.global_position
			var al := aldric()
			var ab := Vector2(d.x - me.x, d.z - me.z)
			var t := clampf(Vector2(al.x - me.x, al.z - me.z).dot(ab.normalized()), 0.0, 30.0)
			var off := Vector2(al.x - me.x, al.z - me.z).distance_to(ab.normalized() * t)
			var n := p.toasts.size()
			var cr := (p.v.session.deeds.log as Array).size()
			await p.key("G")
			await p.idle(2.6)
			print("[yard] %s from %d deg at %.1f m: Aldric %.1f m along, %.1f m beside the line; deeds +%d %s; told %s" % [r.get("id"), roundi(rad_to_deg(ang)), ab.length(), t, off, (p.v.session.deeds.log as Array).size() - cr,
				str((p.v.session.deeds.log as Array).slice(cr).map(func(x: Dictionary) -> String: return String(x.get("kind", "")))), str(p.toasts.slice(n).map(func(x: Dictionary) -> String: return String(x.text).left(130)))])
			await p.idle(4.0)
	print("[yard] errors %d %s" % [p.trap.count, str(p.trap.lines).left(900)])
	quit(0)


func aldric() -> Vector3:
	return (p.v.combat_encounters.get_target_status("duelist_ser_aldric") as Dictionary).get("pos", Vector3.INF)


## line=1: he stands so that Ser Aldric is straight between him and the straw man, and casts there and stays there, four times.
func in_line() -> void:
	var d := Vector3.INF
	for r: Dictionary in p.foes():
		if String(r.get("kind", "")) == "dummy" and (r.pos as Vector3).distance_to(aldric()) < d.distance_to(aldric()):
			d = r.pos
	var to := (aldric() - d) * Vector3(1, 0, 1)
	await p.teleport(d + to.normalized() * (to.length() + 2.5))
	await p.idle(0.8)
	for _q in 7:
		var ih: Variant = p.v.valley_gear.gear.in_hand()
		if ih != null and String(ih.display_name).containsn("staff"):
			break
		await p.key("Q")
		await p.idle(1.2)
	for k in 4:
		await aim(d + Vector3(0, 1.1, 0))
		var me := p.v.player_actor.global_position
		var ab := Vector2(d.x - me.x, d.z - me.z).normalized()
		var al := aldric()
		var n := p.toasts.size()
		var cr := (p.v.session.deeds.log as Array).size()
		await p.key("G")
		await p.idle(3.0)
		print("[yard] cast %d in the line: Aldric %.1f m beside it before, %.1f after; deeds %s; told %s" % [k + 1, absf(Vector2(al.x - me.x, al.z - me.z).cross(ab)), absf(Vector2(aldric().x - me.x, aldric().z - me.z).cross(ab)),
			str((p.v.session.deeds.log as Array).slice(cr).map(func(x: Dictionary) -> String: return String(x.get("kind", "")))), str(p.toasts.slice(n).map(func(x: Dictionary) -> String: return String(x.text).left(150)))])
		await p.idle(4.0)
