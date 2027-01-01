extends "res://tests/roadlife/test_region_ride.gd"
## Cloud U: the country's own trade, met (docs/cloud/u/TRADE_ROADS.md). New Journey with the country as every new journey has it.
##   TM1  on nine of ten days a carter with a load is on this country's roads at noon
##   TM2  he meets one: the key opens the card, the card names the load, the place that makes it and the one that lacks it; a unit is
##        bought for a price that no town of the two pays back
##   TM3  asked for news he says what the boards say: where a load is dear it is so on that town's price board; planted: another's board
##   TM4  what is told of the trade leads somewhere: followed to that town, the mark is settled there
##   TM6  at home a townsman he passes tells him once a day who is on the way to this town with what, or from it
##   TM5  F5 and F9: the same carters on the same roads
## Run: godot --headless --path game --script res://tests/roadlife/test_trade_met.gd   -- seed=1


func _run() -> void:
	var sd := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			sd = int(a.get_slice("=", 1))
	var j := await LJ.begin(self, "trade_met", "hybrid", sd)
	v = j.get("v")
	var up := bool(j.get("ok", false)) and v.world.region != null and v.world.region.design != null
	_gate("TM0", up, "New Journey boots the valley with its country", String(j.get("error", "")))
	if not up:
		await _end(j)
		return
	v.enable_autosave = false
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	for _i in 10:
		await physics_frame
	rl = ValleyLife.of(v).provider("roadlife") as RoadLife
	rl.roads(v)
	for p: Dictionary in rl._trade_pairs:
		print("  %s takes %s to %s%s" % [p["from_name"], p["ware"], p["to_name"], " and brings " + String(p["back"]) if p["back"] != "" else ""])
	var got := 0
	var met := false
	for d in 10:
		await _to_hour(12.0)
		got += int(not rl.trades().is_empty())
		print("  day %d: %s" % [d + 1, str(rl.trades().values().map(func(r: Array) -> String: return "%s: %s from %s to %s" % [r[0].names[0], r[0].load, r[0].from, r[0].to]))])
		if not met and not rl.trades().is_empty():
			met = await _meet_one()
	_gate("TM1", got >= 9, "a carter with a load is on the roads", "%d of 10 days" % got)
	if not met:
		_gate("TM2", false, "he meets one of them on the road", "never")
	_boards()
	await _heard_at_home()
	await _followed()
	rl.read_now(v, v.player_actor.global_position)
	var before := _who()
	await LJ.press(self, v, &"quick_save")
	for _i in 10:
		await process_frame
	await LJ.press(self, v, &"quick_load")
	for _i in 60:
		await process_frame
	v = _live()
	rl = ValleyLife.of(v).provider("roadlife") as RoadLife
	rl.read_now(v, v.player_actor.global_position)
	_gate("TM5", _who() == before, "after F5 and F9 the same carters on the same roads", "%s | %s" % [before, _who()])
	await _end(j)


func _live() -> LivingValley:
	var n: Node = root
	for c: Node in n.find_children("*", "", true, false):
		if c is LivingValley and not c.is_queued_for_deletion():
			return c as LivingValley
	return v


func _who() -> String:
	var out: Array = rl.trades().values().map(func(r: Array) -> String: return "%s %s %s %s" % [r[0].sid, r[0].names[0], r[0].load, r[0].to])
	out.sort()
	print("  the clock %.1f, the Chronicle %d: %s" % [rl.now_min(v), int(v.session.chronicle.call(&"get_tick")), str(rl.trades().values().map(func(r: Array) -> String: return "%s leg %d since %.0f" % [r[0].sid, r[0].trade.n, r[0].t_at]))])
	return str(out)


func _pass(minutes: int) -> void:
	ValleyOrientation.pass_minutes(v, minutes)
	(v.living_clock as LivingClock).flush_jobs()
	rl._facts_t = -INF
	rl._t_acc = 1.0
	for _i in 4:
		await physics_frame


func _to_hour(h: float) -> void:
	await _pass(maxi(1, roundi(fposmod(h * 60.0 - rl.now_min(v), 1440.0))))


func _on(id: int) -> Dictionary:
	for rec: Dictionary in rl.trades().get(id, []):
		var on := RoadParties.moving_min(RoadLifeMix.doc(), float(rec["t_at"]), rl.now_min(v), true, false, [], 0.0)
		var s := float(rec["s_at"]) + float(rec["heading"]) * RoadLifeMix.m_per_game_min(float(rec["speed_mps"])) * on
		if s >= 0.0 and s <= float((rl.roads(v)[String(rec["road"])] as Dictionary)["len"]):
			return rec.merged({"s": s}, true)
	return {}


func _meet_one() -> bool:
	for id: int in rl.trades():
		var e := _on(id)
		if e.is_empty() or String(e["load"]) == "":
			continue
		var at: Vector2 = rl.road_point(rl.roads(v)[e.road], float(e.s)).p
		if not await _stand(at + Vector2(2.0, 0.0), at):
			continue
		rl._t_acc = 1.0
		for _i in 6:
			await physics_frame
		var sid := "c%d" % id
		var prompt := ""
		for _k in 5:
			var pp: Vector3 = rl.party(sid).get("pos", Vector3(at.x, 0.0, at.y))
			await _stand(Vector2(pp.x, pp.z) + Vector2(1.6, 0.0), Vector2(pp.x, pp.z))
			for _i in 8:
				await physics_frame
				await process_frame
			prompt = LJ.prompt(v)
			if prompt.begins_with("[@interact] Talk to "):
				break
		print("  prompt '%s'" % prompt)
		if not prompt.begins_with("[@interact] Talk to "):
			continue
		await LJ.press(self, v, &"interact")
		var card := rl.last_card.duplicate(true)
		print("  card: %s | %s | %s" % [card.get("title", ""), card.get("body", ""), str(card.get("facts", []))])
		var t: Dictionary = e["trade"]
		var ok := String(rl._talk.get("sid", "")) == sid and str(card["facts"]).contains(String(e["load"])) and not String(card["body"]).contains("{") \
			and (String(card["body"]).contains(String(t["buyer_name"])) or String(card["body"]).contains(String(t["maker_name"])))
		var purse := RoadLife.money_of(v.session, v.local_slot)
		LJ.press_card(v, "trade")
		await process_frame
		LJ.press_card(v, "buy:" + String(t["good"]))
		await process_frame
		var paid := purse - RoadLife.money_of(v.session, v.local_slot)
		var best := 0
		for s2: int in [int(t["maker"]), int(t["buyer"])]:
			for g: Dictionary in v.session.price_board(s2)["goods"]:
				if String(g["theme_id"]) == String(t["good"]):
					best = maxi(best, int(g["shop_sell_cp"]))
		_gate("TM2", ok and paid > best, "he meets one, and buys of the load", "paid %d, the better town pays %d; %s" % [paid, best, rl.last_outcome.get("text", "")])
		LJ.press_card(v, "back")
		await process_frame
		LJ.press_card(v, "news")
		await process_frame
		print("  news: %s" % rl.last_outcome.get("text", ""))
		LJ.press_card(v, "leave")
		await process_frame
		return true
	return false


func _ratio(sid: int, good: String) -> float:
	for g: Dictionary in v.session.price_board(sid)["goods"]:
		if String(g["theme_id"]) == good:
			return float(g["index_ratio"])
	return 0.0


func _boards() -> void:
	var rows := rl.trade_rows(v)
	var bad: Array = []
	var other: Array = []
	for r: Dictionary in rows:
		var p: Dictionary = r["pair"]
		print("  told: %s" % RoadLife.trade_line(r))
		if String(r["why"]) == "" and int(r["level"]) != TradeRuns.dear_level(_ratio(int(p["to"]), String(p["good"]))):
			bad.append(p)
		if String(r["why"]) == "" and int(r["level"]) != TradeRuns.dear_level(_ratio(int(p["from"]), String(p["good"]))):
			other.append(p)
	_gate("TM3", bad.is_empty() and (rows.is_empty() or not other.is_empty()), "what is told of a price is on that town's board", "%d rows; planted: %d differ on the maker's board" % [rows.size(), other.size()])


func _followed() -> void:
	var ru := ValleyLife.of(v).provider("rumours") as ValleyRumours
	var subs := ru.subjects(v).filter(func(sb: Dictionary) -> bool: return String(sb["source"]) == "trade")
	if subs.is_empty():
		print("  nothing is dear or stopped today: no rumour of the trade")
		return
	var got := {}
	for k in 40:
		var r := ru.tell(v, {"kind": "pedlar", "id": "trade_test_%d" % k, "name": "Ivo", "pos": subs[0]["pos"] + Vector3(300.0, 0.0, 0.0)})
		if String(r.get("subject", "")).begins_with("trade:"):
			got = r
			break
		ru.book(v).slot(v.local_slot)["rumours"] = {}          # STAGED: he forgets the other things they tell of
	print("  a trader: %s" % got.get("line", ""))
	if not _gate2("TM4a", not got.is_empty(), "a trader tells of it", str(subs.map(func(s: Dictionary) -> String: return "%s %d" % [s["name"], s["level"]]))):
		return
	var sb := ru.subject_by_id(v, String(got["subject"]))
	var at: Vector3 = sb["pos"]
	await _stand(Vector2(at.x, at.z), Vector2(at.x, at.z) + Vector2(3.0, 0.0))
	for _i in 60:
		await physics_frame
	ru.step(v)
	_gate("TM4", String(ru.last_resolved.get("rid", "")) == String(got["rumour_id"]), "in that town the mark is settled", str(ru.last_resolved))


func _gate2(id: String, ok: bool, what: String, detail: String) -> bool:
	_gate(id, ok, what, detail)
	return ok


func _heard_at_home() -> void:
	var log := RoadLifeLog.of(v.session)
	var res := (v.ai_director as AiDirector).residents
	var home := int(v.world.settlement_id)
	var said := ""
	var twice := false
	for d in 8:
		await _to_hour(11.0)
		for id: int in rl.errands():                      # STAGED: he has heard of the strangers on the road already
			log.remember(v.local_slot, (rl.errands()[id][0] as Dictionary).merged({"sid": String(rl.errands()[id][0]["sid"]) + ":heard"}, true), "", rl.now_min(v), 64)
		var ours: Array = rl.trades().values().filter(func(r: Array) -> bool: return not bool(r[0].trade.back) and home in [int(r[0].trade.maker), int(r[0].trade.buyer)] \
			and log.memory_of(v.local_slot, String(r[0].sid)).is_empty())
		if ours.is_empty():
			continue
		var key := "trade:heard:%d" % floori(rl.now_min(v) / 1440.0)
		if not log.memory_of(v.local_slot, key).is_empty():      # today's one notice was of the strangers
			continue
		for a: ValleyResidents.Agent in res.agents:
			if a.speaker != "" and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]:
				rl._hear(v, a.pos, rl.now_min(v))
			if not log.memory_of(v.local_slot, key).is_empty():
				break
		var m := log.memory_of(v.local_slot, key)
		if m.is_empty():
			continue
		said = rl.trade_word(ours[0][0], "hear")
		var n := (log.slot(v.local_slot)["met"] as Dictionary).size()
		rl._hear(v, res.agents[0].pos, rl.now_min(v))
		twice = (log.slot(v.local_slot)["met"] as Dictionary).size() != n or int(m["times"]) != 1
		break
	_gate("TM6", said != "" and not said.contains("{") and not twice, "a townsman tells him once who brings what", said)
