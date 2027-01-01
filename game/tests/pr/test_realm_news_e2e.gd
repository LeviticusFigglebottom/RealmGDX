extends "res://tests/roadlife/test_road_life_journey.gd"
## Cloud PR gate (the lead, 1 January): the ruler of his realm is killed, by his hand, and he hears of it within three days, by keys, from New Journey.
##   NE0  a journey; the deed (as the crown story does it, ValleyStories "kill"); two days and nights go by on the living clock
##   NE1  in town: the herald's notice came once, says "killed" and who rules now, and hangs on the board
##   NE2  at court: the key before the hall's door opens its card, and the clerk speaks of it
##   NE3  on the road: of those he asks for news by the key, somebody tells it, in words with both names; not everybody
##   NE4  F5 and F9: the clerk still tells it, and the herald does not cry it again
##   NE5  three days later the realm's own colours hang at the hall again
##   godot --headless --path game --script res://tests/pr/test_realm_news_e2e.gd   (exit = failures)

const ASKED := 8


func _ruler(s: ValleySession) -> Dictionary:
	var own := 0
	for st: Dictionary in s.chronicle.call(&"get_settlements"):
		if int(st["id"]) == int(s.active_settlement_id):
			own = int(st["owner"])
	for r: Dictionary in s.chronicle.call(&"get_realms"):
		if int(r["id"]) == own:
			return r
	return {}


func _hall_card(v: LivingValley) -> String:
	var hall := ValleyLife.of(v).provider(ValleyFactionHall.NAME) as ValleyFactionHall
	var at := hall.hall_pos(v)
	await LJ.walk_to(self, v, at, 0.8)
	for _i in 6:
		await process_frame
	await LJ.press(self, v, &"interact")
	for _i in 4:
		await process_frame
	var card: Control = v.hud_orchestrator.interaction_card
	var text := String((card.get(&"_spec") as Dictionary).get("body", "")) if card != null and bool(card.call(&"is_open")) else ""
	if LJ.card_ids(v).has("leave"):
		LJ.press_card(v, "leave")
	hall.close_card()
	await process_frame
	return text


func _cries(s: ValleySession) -> Array:
	return (s.realm_watch.log as Array).filter(func(x: Dictionary) -> bool: return String(x["id"]).begins_with("ruler|"))


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "realm_news")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("NE0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	var s := v.session
	var ov: Dictionary = s.game_session.config_overrides
	ov["travel.traffic_density"] = 3.0
	ov["travel.encounter_rate"] = 0.0
	var orient := ValleyOrientation.of(v)
	if orient != null and orient.has_method(&"choose"):
		orient.choose("skip")
	var old := _ruler(s)
	var n0 := _cries(s).size()
	var did: Dictionary = (s.quest_director as Object).call(&"deed_kill_bandit_captain", s.chronicle, v.local_slot, int(old["capital"]), int(old["leader"]), s.quest_log)
	var clock := v.living_clock
	for _n in 40:
		clock.call(&"advance_minutes", 60)
		for _i in 3:
			await process_frame
	var now := _ruler(s)
	_gate("NE0", bool(did.get("ok", false)) and int(now["leader"]) != int(old["leader"]), "the ruler is dead, and another rules", "%s after %s" % [now["leader_name"], old["leader_name"]])
	var was := String(old["leader_name"])
	var rules := String(now["leader_name"])
	var cried := _cries(s).slice(n0)
	var text := String(cried[0]["text"]) if not cried.is_empty() else ""
	var board: Array = (s.quest_board as Object).get(&"proclamations")
	_gate("NE1", cried.size() == 1 and text.contains(was + " has been killed") and text.contains(rules) and board.any(func(b: Dictionary) -> bool: return String(b["text"]) == text), "the herald has cried it once, and it hangs on the board", text)
	while LJ.card_ids(v).size() > 0 and LJ.card_ids(v).has("leave"):
		LJ.press_card(v, "leave")
		await process_frame
	var hall := await _hall_card(v)
	_gate("NE2", hall.contains(was) and hall.contains(rules), "the clerk at the hall speaks of it", hall)
	var colours := v.get_node_or_null(String(ValleyFactionHall.PROPS_NODE) + "/Colours")
	_gate("NE2", ValleyFactionHall.mourns(s) and colours != null and (v.get_node(String(ValleyFactionHall.PROPS_NODE)) as Node).get_child_count() == 1 and bool((ValleyLife.of(v).provider(ValleyFactionHall.NAME) as ValleyFactionHall).get(&"_mourns")), "the colours by its door are black, one pole and not two")
	v._mount_ai_stack(true)
	for _i in 3:
		await process_frame
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	var asked := {}
	var told: Array[String] = []
	var heard: Array[String] = []
	for _n in ASKED:
		var p := await _approach(v, rl, func(q: Dictionary) -> bool: return String(q["state"]) != "flee" and not asked.has(String(q["sid"])), 4)
		if p.is_empty():
			break
		asked[String(p["sid"])] = true
		await LJ.press(self, v, &"interact")
		LJ.press_card(v, "news")
		await process_frame
		var t := String(rl.last_outcome.get("text", ""))
		heard.append(t)
		if t.contains(was):
			told.append(t)
		LJ.press_card(v, "leave")
		await process_frame
		if told.size() >= 2 and told.size() < heard.size():
			break
	_gate("NE3", not told.is_empty() and (told.size() < 2 or told[0] != told[1]) and told.all(func(t: String) -> bool: return t.contains("a stranger had a hand")), "on the road %d of %d asked tell it" % [told.size(), heard.size()], " | ".join(heard))
	await LJ.press(self, v, &"quick_save")
	for _i in 10:
		await process_frame
	await LJ.press(self, v, &"quick_load")
	for _i in 60:
		await process_frame
	s = v.session
	s.realm_watch.update(false)
	var hall2 := await _hall_card(v)
	_gate("NE4", hall2.contains(was) and _cries(s).slice(n0).size() == 1, "after F5 and F9 the clerk tells it still, and the herald is quiet", hall2.right(200))
	for _n in 60:
		v.living_clock.call(&"advance_minutes", 60)
		await process_frame
	for _i in 10:
		await process_frame
	_gate("NE5", not ValleyFactionHall.mourns(s) and not bool((ValleyLife.of(v).provider(ValleyFactionHall.NAME) as ValleyFactionHall).get(&"_mourns")), "three days after the cry the realm's own colours hang there again")
	await _end(j)
