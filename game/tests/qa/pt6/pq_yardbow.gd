extends "res://tests/qa/pt6/pq_day.gd"
## QA AUDIT_6: the yard's arrow lesson alone ("Take up a bow (Q) and hit a straw man"). Aldric's practice arms lent (HARNESS), then
## by keys: Q to the bow, and arrows at each of the three straw men from the open side, from 5 and 9 m. What was hit, who
## stood in the way, whether the lesson counts it, and what the bystanders shout.

func _run() -> void:
	p = PT.new(self, "yardbow")
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	await p.key("ENTER")
	p.v.valley_gear.lend_practice_arms("Ser Aldric")
	await p.idle(1.0)
	var hits: Array = []
	p.v.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: hits.append("%s>%s/%s %.0f hit=%s" % [h.get("source", "?"), h.get("target_id", "?"), h.get("target_kind", "?"), float(h.get("damage", 0)), str(h.get("hit", "?"))]))
	var l := ValleyOrientation.of(p.v).line()
	print("[bow] the yard open for lessons %s; asks for an arrow %s" % [str(l.is_open(0, "yard")), str(l.wants(0, "bow"))])
	for id: String in ["dummy_timber", "dummy_mail", "dummy_plate"]:
		var st: Dictionary = p.v.combat_encounters.get_target_status(id)
		var d: Vector3 = st.get("pos", Vector3.INF)
		print("[bow] %s at %s: %s" % [id, str(d), str(st).left(200)])
		for m: float in [5.0, 9.0]:
			await p.teleport(d + Vector3(0.3, 0, m))
			for _q in 5:
				if String(p.v._active_archetype()).contains("bow"):
					break
				await p.key("Q")
				await p.idle(1.0)
			for k in 3:
				var n0 := hits.size()
				await aim(d + Vector3(0, 1.1, 0))
				p.mouse(MOUSE_BUTTON_LEFT, true)
				await p.idle(1.2)
				await aim(d + Vector3(0, 1.1, 0))
				p.mouse(MOUSE_BUTTON_LEFT, false)
				await p.idle(1.6)
				var al: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
				print("[bow]   %s from %.0f m, %s: hits %s; wants an arrow still %s; Aldric %.1f m from him; prompt '%s'; quiver %s" % [id, m, p.v._active_archetype(), str(hits.slice(n0)), str(l.wants(0, "bow")),
					p.v.player_actor.global_position.distance_to(al.get("pos", Vector3.ZERO)), p.hud_prompt(), str(p.items().get("Arrow", p.items().get("arrows", "?")))])
	print("[bow] pack %s" % str(p.items()))
	print("[bow] shouted: %s" % str(p.toasts.map(func(x: Dictionary) -> String: return String(x.text))))
	print("[bow] errors %d %s" % [p.trap.count, str(p.trap.lines).left(500)])
	quit(0)
