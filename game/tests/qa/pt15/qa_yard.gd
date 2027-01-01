extends "res://tests/qa/pt15/qa_first2h.gd"
## QA AUDIT_14: a pupil at Ser Aldric's bout, and how many Aldrics stand in the yard. HARNESS: set to `at=` (an hour, 8.8), before him; health kept.
## He asks for the bout by E and fights as any pupil (the guard, blows between). Every half second: the duelist's body, the resident of the
## same name, whether he is hidden, his doing; every notice; the bounty at the end. seed=N at=8.8 secs=60
func _run() -> void:
	var at := 8.8
	var secs := 60.0
	var wait_s := 1.0
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("at="):
			at = float(s.trim_prefix("at="))
		elif s.begins_with("wait="):
			wait_s = float(s.trim_prefix("wait="))                              # so long he only stands by first
		elif s.begins_with("secs="):
			secs = float(s.trim_prefix("secs="))
	p = PT.new(self, "yard")
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(2.0)
	await p.key("ENTER")
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(at - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
	await p.idle(3.0)
	await p.close_all()
	var al: ValleyResidents.Agent = null
	for g: ValleyResidents.Agent in p.v.ai_director.residents.agents:
		if String(g.key).contains("ser_aldric"):
			al = g
	var fd: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
	var d: Vector3 = fd.get("pos", Vector3.INF)
	await p.teleport(d + Vector3(0, 0, 3.0))
	await p.idle(wait_s)
	await p.go(d, 1.6, false)
	p.look_at(d)
	await p.idle(0.6)
	print("[yard] %s | before him: '%s'; bounty %d" % [p.clock_str(), p.hud_prompt(), ValleyLaw.of(p.v.session).bounty(0)])
	await p.key("E")
	await p.idle(0.6)
	var row := func(tag_: String) -> void:
		var f: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
		print("[yard] %s | %s | bout: present %s spar %s at %s hp %.0f | his own body by the day: phase %s hidden %s doing '%s' at %s, %.1f m from the other | bounty %d" % [tag_, p.clock_str(), str(f.get("present", "?")), str(f.get("spar_active", "?")), str((f.get("pos", Vector3.ZERO) as Vector3).snappedf(0.1)), float(f.get("hp", 0)), al.phase, al.hidden_as_duelist, al.activity, str(al.pos.snappedf(0.1)), al.pos.distance_to(f.get("pos", Vector3.ZERO)), ValleyLaw.of(p.v.session).bounty(0)])
	row.call("begin")
	var stop := [false]
	var last := [""]
	physics_frame.connect(func() -> void:
		if stop[0] or not is_instance_valid(p.v):
			return
		var a := p.v.player_actor
		a.vitals.hp = maxf(a.vitals.hp, 60.0)                                 # HARNESS
		var tf := p.v.town_fighters()
		var k := "hidden %s doing %s act_duelist %s proxy %s held by %s fighter's body %s" % [al.hidden_as_duelist, al.activity, bool(al.act.get("duelist", false)), p.v.ai_director.residents.duelist_proxy, str(p.v.ai_director.residents.external_hold.get(al.eid, "nobody")).left(80), tf.rows.has(al.eid)]
		if k != last[0]:
			last[0] = k
			row.call("CHANGE to %s" % k))
	var n0 := p.toasts.size()
	var r := await p.duel("guard", secs, "Ser Aldric (start)", 14.0)
	stop[0] = true
	row.call("end")
	print("[yard] told: %s" % str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))))
	print("[yard] hit by him, health left: %s" % str(r.get("foe_hp_left", {})))
	print("[yard] errors %d %s" % [p.trap.count, str(p.trap.lines).left(900)])
	quit(0)
