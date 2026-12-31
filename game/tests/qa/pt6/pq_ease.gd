extends "res://tests/qa/pt6/pq_day.gd"
## QA AUDIT_6, the owner's fifth point, by the clock (headless: a picture run is too slow to time): how long the arms stay out
## after one blow, after a guard let go, after a spar with Ser Aldric; and whether the guard is ever up without the button.

func watch(what: String, max_s := 40.0) -> void:
	var a := p.v.player_actor
	var t := Time.get_ticks_msec()
	var ready_s := -1.0
	var away_s := -1.0
	var up := 0.0
	var last := t
	while Time.get_ticks_msec() - t < int(max_s * 1000.0):
		await process_frame
		p.observe()
		var now := Time.get_ticks_msec()
		if a.fsm != null and a.fsm.state == ActionFSM.State.BLOCK:
			up += (now - last) / 1000.0
		last = now
		if ready_s < 0.0 and not a.anim.ready:
			ready_s = (now - t) / 1000.0
		if a.rig.stowed:
			away_s = (now - t) / 1000.0
			break
	print("[ease] %s: ready stance ends after %.1f s, arms away after %.1f s, guard up without the button %.1f s" % [what, ready_s, away_s, up])


func _run() -> void:
	p = PT.new(self, "ease")
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	await p.key("ENTER")
	await p.idle(2.0)
	var a := p.v.player_actor
	print("[ease] on arrival: arms away %s, ready %s" % [str(a.rig.stowed), str(a.anim.ready)])
	await p.click_left()
	await watch("one blow in the empty street")
	p.mouse(MOUSE_BUTTON_RIGHT, true)
	await p.idle(1.5)
	p.mouse(MOUSE_BUTTON_RIGHT, false)
	await watch("the guard held 1.5 s and let go")
	Input.action_press(&"move_forward")
	await p.click_left()
	await p.idle(0.5)
	await watch("one blow, then walking on")
	Input.action_release(&"move_forward")
	var al: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
	await p.teleport((al.get("pos", Vector3.ZERO) as Vector3) + Vector3(0, 0, 2.0))
	await p.key("E")
	await p.idle(0.8)
	await p.close_all()
	await p.duel("guard", 25.0, "Ser Aldric (start)", 14.0)
	await watch("after the spar, beside Ser Aldric")
	print("[ease] errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)
