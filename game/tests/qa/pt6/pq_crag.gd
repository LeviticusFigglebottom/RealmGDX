extends "res://tests/qa/pt6/pq_day.gd"
## QA AUDIT_6: what the bare hands cost. The same careful player (guards, strikes when the other has struck) against the crag's three
## outlaws, 100 health, from the same spot (HARNESS sets him down there): hand=sword as he owns it, or hand=fists as the yard leaves him.

func _run() -> void:
	var fists := OS.get_cmdline_user_args().has("hand=fists")
	p = PT.new(self, "crag")
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	await p.key("ENTER")
	await p.idle(1.0)
	if fists:
		p.v.valley_gear.lend_practice_arms("Ser Aldric")
		for _q in 5:
			if String(p.v._active_archetype()).contains("staff"):
				break
			await p.key("Q")
			await p.idle(1.4)
		p.v.valley_gear.return_loans()
		await p.idle(2.0)
	var c: Vector3 = p.v.world.watchtower_pos
	await p.teleport(Vector3(c.x + 9.0, 0, c.z - 6.0))
	print("[crag] in hand: %s" % str(p.v._active_archetype()))
	for k in 3:
		var hp0 := p.v.player_actor.hp
		var r := await p.duel("guard", 150.0, "the crag (start)", 45.0)
		print("[crag] bout %d: %s s, health %.0f -> %.0f, down %s, slain %s, blows landed %s, guards broken %s, purse %d" % [k + 1, str(r.get("secs")), hp0, p.v.player_actor.hp, str(r.downed), str(r.kills), str(r.foe_hits), str((r.get("blows_met", {}) as Dictionary).get("guard_break", 0)), p.purse()])
		if bool(r.downed) or p.nearest_foe(45.0).is_empty():
			break
	print("[crag] errors %d" % p.trap.count)
	quit(0)
