extends SceneTree
## Tool: what the first evening's board holds, seed by seed (session only).


const EV := preload("res://tests/errands/evening_lib.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	QuestWays.planted_offer_all = true
	for seed in range(1, 11):
		var t0 := Time.get_ticks_msec()
		var s: ValleySession = await EV.open(self, seed)
		if s == null:
			print("seed ", seed, " boot failed ")
			continue
		var bd := s.quest_board
		s.deeds.join_slot(0)
		s.sync_all()
		var here := int(s.active_settlement_id)
		print("== seed %d home %s (%d) settlements %d tick %d (%s) purse %d grain %d cp, boot %d ms" % [seed, s.settlement_name(here), here, (s.chronicle.call(&"get_settlements") as Array).size(), int(s.chronicle.call(&"get_tick")), s.chronicle.call(&"get_date"), s.surfaces.coin_of(0), s.surfaces.buy_price_for(0, &"grain"), Time.get_ticks_msec() - t0])
		print("   hamlets ", s.valley_map.hamlets.map(func(h: Dictionary) -> String: return "%s:%d" % [h.get("name"), h.get("settlement_id")]))
		for n: Dictionary in bd.notices(0):
			var q := s.quest_director.get_quest(String(n.quest_id))
			var kind := String(q.get("situation_kind", ""))
			if q.is_empty() and bd.density != null:
				q = bd.density.beat_engine.get_quest(String(n.quest_id))
				kind = String(q.get("template_id", "")) + "/" + String(q.get("quest_kind", q.get("situation_kind", "")))
			var extra := ""
			if kind == "shortage":
				extra = str(ValleyDeedConsequences.shortage(s, int(n.settlement_id))) + str(s.plan_settlement_travel(0, int(n.settlement_id)))
			print("   %s %s [%s/%s] at %s local=%s %s | %s | %s" % [n.quest_id, n.title, n.source, kind, n.settlement_name, n.local, n.clock, n.objective, extra])
	quit(0)
