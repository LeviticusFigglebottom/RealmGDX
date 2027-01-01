extends "res://tests/roadlife/test_region_ride.gd"
## Cloud U: the wider world comes by road, met (docs/cloud/u/TEN_DAYS.md). New Journey with the country as every new journey has it.
##   EM0b he comes in on his first evening and walks past three people: no notice of anybody on a road
##   EM1  a townsman he passes tells him once that they are on the road, and which road
##   EM2  on nine of his first ten days somebody of the wider world is on this country's roads at noon
##   EM3  he goes there: they stand on that road, the key opens their card, and it says their town and their matter; a coin helps
##   EM4  F5 and F9: the same people on the same road, and nobody tells him of them again
##   EM5  one of a town's people the world calls missing is nowhere in it from that hour, and back when he is found (LostPeople)
## Run: godot --headless --path game --script res://tests/roadlife/test_errand_met.gd   -- seed=1


func _run() -> void:
	var sd := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			sd = int(a.get_slice("=", 1))
	var j := await LJ.begin(self, "errand_met", "hybrid", sd)
	v = j.get("v")
	var up := bool(j.get("ok", false)) and v.world.region != null and v.world.region.design != null
	_gate("EM0", up, "New Journey boots the valley with its country", String(j.get("error", "")))
	if not up:
		await _end(j)
		return
	v.enable_autosave = false
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	for _i in 10:
		await physics_frame
	rl = ValleyLife.of(v).provider("roadlife") as RoadLife
	await _first_evening()
	await _to_hour(10.0)
	await _hears()
	await _missing()
	var got := 0
	var met := false
	for d in 10:
		await _to_hour(12.0)
		got += int(not rl.errands().is_empty())
		print("  day %d: %s" % [d + 1, str(rl.errands().values().map(func(r: Array) -> String: return "%s from %s to %s%s" % [r[0].errand, r[0].from, r[0].to, " (over)" if r[0].over else ""]))])
		if not met and not rl.errands().is_empty():
			met = await _meet_one()
		await _pass(60)
	_gate("EM2", got >= 9, "somebody of the wider world is on this country's roads", "%d of 10 days" % got)
	if not met:
		_gate("EM3", false, "he meets one of them on the road", "never")
	await _end(j)


func _pass(minutes: int) -> void:
	ValleyOrientation.pass_minutes(v, minutes)
	(v.living_clock as LivingClock).flush_jobs()
	rl._facts_t = -INF
	rl._t_acc = 1.0
	for _i in 4:
		await physics_frame


func _to_hour(h: float) -> void:
	await _pass(maxi(1, roundi(fposmod(h * 60.0 - rl.now_min(v), 1440.0))))


func _heard() -> Array:
	return (RoadLifeLog.of(v.session).slot(v.local_slot)["met"] as Dictionary).keys().filter(func(k: String) -> bool: return k.ends_with(":heard"))


## In the player's eyes: what the notice line shows, not only what is remembered. `-- plant=news` takes the quiet away.
func _first_evening() -> void:
	RoadLife.planted_hear_at_once = "plant=news" in OS.get_cmdline_user_args()
	ValleyFirstHour.planted_no_pacing = RoadLife.planted_hear_at_once
	var said: Array[String] = []
	var hook: Callable = v.hud.shown_hook
	v.hud.shown_hook = func(t: String) -> void:
		said.append(t)
		hook.call(t)
	var was := _heard().size()
	var n := 0
	for a: ValleyResidents.Agent in (v.ai_director as AiDirector).residents.agents:
		if a.speaker == "" or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]):
			continue
		LJ.stand(v, a.pos + Vector3(2.0, 0.0, 0.0), a.pos)
		for _i in 150:
			await physics_frame
		n += 1
		if n == 3:
			break
	v.hud.shown_hook = hook
	var news: Array[String] = []
	for id: int in rl.errands():
		var e := rl.errand_on(id, rl.now_min(v))
		if not e.is_empty():
			news.append(rl._errand_word(e, "hear"))
	for id: int in rl.trades():
		news.append(rl.trade_word(rl.trades()[id][0], "hear"))
	var road := said.filter(func(t: String) -> bool: return t in news)
	_gate("EM0b", n == 3 and not news.is_empty() and road.is_empty() and _heard().size() == was, "on his first evening nobody's notice tells him who is on the roads",
		"passed %d, hour %.1f, could be told %d, told %d, on screen %s" % [n, fposmod(rl.now_min(v), 1440.0) / 60.0, news.size(), _heard().size() - was, str(said)])
	RoadLife.planted_hear_at_once = false
	ValleyFirstHour.planted_no_pacing = false


func _hears() -> void:
	var res := (v.ai_director as AiDirector).residents
	var before := _heard()
	for a: ValleyResidents.Agent in res.agents:
		if a.speaker == "" or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]):
			continue
		LJ.stand(v, a.pos + Vector3(2.0, 0.0, 0.0), a.pos)
		for _i in 150:
			await physics_frame
		if _heard().size() > before.size():
			break
	var on := rl.errands()
	var words := ""
	for id: int in on:
		var e := rl.errand_on(id, rl.now_min(v))
		if not e.is_empty() and "c%d:heard" % id in _heard():
			words = rl._errand_word(e, "hear")
	_gate("EM1", _heard().size() > before.size() and words != "" and not words.contains("{"), "a townsman tells of those on the road", "%s; on the roads %d" % [words, on.size()])


func _meet_one() -> bool:
	for id: int in rl.errands():
		var e := rl.errand_on(id, rl.now_min(v))
		if e.is_empty():
			continue
		var r: Dictionary = rl.roads(v)[e.road]
		var at: Vector2 = rl.road_point(r, float(e.s)).p
		if not await _stand(at + Vector2(2.0, 0.0), at):
			continue
		rl._t_acc = 1.0
		for _i in 6:
			await physics_frame
		var p := rl.party("c%d" % id)
		if p.is_empty():
			continue
		var prompt := ""
		for _k in 5:
			var pp: Vector3 = rl.party("c%d" % id).get("pos", p.pos)
			await _stand(Vector2(pp.x, pp.z) + Vector2(1.6, 0.0), Vector2(pp.x, pp.z))
			for _i in 8:                        # he stops: the road's everyday life speaks to whoever stands (RoadQuiet)
				await physics_frame
				await process_frame
			prompt = LJ.prompt(v)
			if prompt.begins_with("[@interact] Talk to "):
				break
		print("  prompt '%s'; near %s; candidates %s; modal %s" % [prompt, str(rl.party("c%d" % id)).left(300), str(rl.interact_candidates(v, v.player_actor.global_position, Vector3.FORWARD)), str(v._is_any_modal_open())])
		if not prompt.begins_with("[@interact] Talk to "):
			continue
		await LJ.press(self, v, &"interact")
		var body := String(rl.last_card.get("body", ""))
		LJ.press_card(v, "news")
		await process_frame
		var news := String(rl.last_outcome.get("text", ""))
		var purse := RoadLife.money_of(v.session, v.local_slot)
		LJ.press_card(v, "help")
		await process_frame
		var help := rl.last_outcome.duplicate()
		LJ.press_card(v, "leave")
		await process_frame
		var good := prompt.contains(String(p.to)) and (body.contains(String(p.from)) or bool(p.over)) and news.length() > 10 and not (body + news + prompt).contains("{")
		_gate("EM3", good and (purse < 3 or RoadLife.money_of(v.session, v.local_slot) == purse - 3), "he meets them on that road, and they say what brings them",
			"%s | %s | %s | %s" % [prompt, body, news, str(help.get("text", ""))])
		await _again(id, String(p.road), float(p.s))
		return true
	return false


func _again(id: int, road: String, s: float) -> void:
	await LJ.press(self, v, &"quick_save")
	for _i in 6:
		await process_frame
	var told := _heard().size()
	await LJ.press(self, v, &"quick_load")
	for _i in 40:
		await physics_frame
	rl = ValleyLife.of(v).provider("roadlife") as RoadLife
	rl._facts_t = -INF
	rl._t_acc = 1.0
	for _i in 6:
		await physics_frame
	var e := rl.errand_on(id, rl.now_min(v))
	_gate("EM4", not e.is_empty() and String(e.road) == road and absf(float(e.s) - s) < 12.0 and _heard().size() == told, "the same people on the same road after a load",
		"%s %.0f, was %s %.0f" % [String(e.get("road", "")), float(e.get("s", -1.0)), road, s])


## STAGED: the Chronicle's list is given one of this country's people more (no seed has one missing here in ten days).
func _missing() -> void:
	var crowd := SettlementTalk.crowd_of(v)
	var tc := ValleyLife.of(v).provider("townlife") as TownLife
	var tw: SettlementCrowd.Town = null
	var who := {}
	for t: SettlementCrowd.Town in crowd.towns:
		for r: Dictionary in t.cast["residents"]:
			if int(r.get("person", 0)) != 0 and who.is_empty():
				who = r
				tw = t
	if who.is_empty():
		_gate("EM5", false, "a town of this country has somebody the Chronicle knows", "none")
		return
	var sid := int(tw.rec["settlement_id"])
	await _stand((tw.rec["pos"] as Vector2) + Vector2(3.0, 0.0), tw.rec["pos"])
	for _i in 240:
		await physics_frame
	var was := String(crowd.whereabouts(sid, int(who["person"]), 11.0).get("kind", ""))
	var ch: Object = v.session.chronicle
	LostPeople.ids(ch)
	LostPeople._ids = {int(who["person"]): sid}
	await _look(tc)
	var gone := String(crowd.whereabouts(sid, int(who["person"]), 11.0).get("kind", ""))
	for _k in 200:                         # he goes in, if he was about
		if not _about(tw, who):
			break
		for _i in 30:
			await physics_frame
	var seen := _about(tw, who)
	var how := ""
	for a: SettlementCrowd.Agent in tw.agents:
		if a.key == String(who["id"]):
			how = "%s %s" % [a.phase, a.place_kind]
	print("  he: %s" % how)
	LostPeople._ids = {}
	await _look(tc)
	var back := String(crowd.whereabouts(sid, int(who["person"]), 11.0).get("kind", ""))
	_gate("EM5", was != "lost" and was != "" and gone == "lost" and not seen and back == was, "one who is missing is nowhere in his town, and back when he is found", "%s of %s: %s, %s, %s; still seen %s" % [who["name"], tw.rec["name"], was, gone, back, str(seen)])


func _about(tw: SettlementCrowd.Town, who: Dictionary) -> bool:
	return tw.agents.any(func(a: SettlementCrowd.Agent) -> bool: return a.key == String(who["id"]) and a.phase != SettlementCrowd.PH_INDOORS)


func _look(tl: TownLife) -> void:
	var city := tl.handlers["city"] as TownCity
	city._lost.clear()
	city.look(tl, v)
	for _i in 60:
		await physics_frame
