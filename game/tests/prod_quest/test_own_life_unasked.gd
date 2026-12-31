extends "res://tests/pr/test_take_over_anyone.gd"
## Whoever takes over somebody who lives here begins in that life: the guided line of a stranger's first evening never meets him unasked
## (the owner, 31 December). New Journey as it stands, "A Guided Beginning" and all, with a person of the town chosen.
##   OU1  no bed to look for: no aim on the screen, nothing told on a card, no step of the road in his journal
##   OU2  he stands before Marta, Ser Aldric and Maud: none of them calls to him, no talk opens by itself
##   OU3  Marta greets him as she greets anybody; what ails her is one row he may ask, and then the line begins like any other's
##   OU4  planted: were he a stranger, she would call
##   godot --headless --path game --script res://tests/prod_quest/test_own_life_unasked.gd   (a lord; test_own_life_beggar: a beggar)

const MARTA := "marta_quillfeather"

var station := "rule"


func _part() -> void:
	(InputBinder.new(true) as InputBinder).apply_slot_to_input_map(0)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await _menu("unasked_" + station)
	var who := _first(station)
	var ok := not who.is_empty() and await _begin_as(who)
	u.check(ok, "a journey as somebody of the town (%s)" % station, who)
	if not ok:
		return
	var o := ValleyOrientation.of(v)
	var l := o.line()
	var road := String(((v.session.journey as Dictionary).get("experience", {}) as Dictionary).get("road", ""))
	if ValleyOrientation.is_asking(v):
		print("  the arrival's card: ", o.way_words())
		o._choice._choose("told")
	var told: Array = []
	for i in 900:
		await process_frame
		if o.told_text() != "" and not told.has(o.told_text()):
			told.append(o.told_text())
	var road_rows := v.session.quest_log.get_entries(0, "active").filter(func(e: Dictionary) -> bool: return String(e["quest_id"]).begins_with(OrientationLine.QUEST_PREFIX))
	var goal: String = v.hud.goal_text()              # "find work in town" may stand there: the town's word to anybody, and no aim of this line
	u.check(l.status(0) == OrientationLine.ST_WAITING and l.current_step_id(0) == "" and goal in ["", UiPanelModel.shared_strings().tr_key("hud.goal.free")] and told.is_empty() and road_rows.is_empty(), "OU1 no road, no card, no aim (New Journey's road: %s)" % road,
		[l.status(0), l.current_step_id(0), v.hud.goal_text(), told, road_rows.map(func(e: Dictionary) -> String: return String(e["quest_id"]))])

	var talk := ValleyTalk.of(v)
	var called := {}
	var rs := TownDuty._residents(v) as ValleyResidents
	for key: String in [MARTA, OrientationLine.ALDRIC, ValleyMounts.MASTER_KEY]:
		var at := func() -> Vector3: return ValleyMounts.of(v).stablemaster_pos() if key == ValleyMounts.MASTER_KEY else rs.agent(key).pos
		for m: float in [4.0, 1.8]:
			LJ.stand(v, (at.call() as Vector3) + Vector3(m, 0, 0), at.call())
			for _i in 240:
				await process_frame
				LJ.face(v, at.call())
				if talk.first.calling(key) != "":
					called[key] = talk.first.calling(key)
				if talk.is_open():
					called[key + " opens"] = talk.last_response.get("lines", [])
					talk.close()
	u.check(called.is_empty(), "OU2 nobody of the first line calls to him", called)

	var ts := TalkScenes.of(v.session)
	var npc: int = v.session.deeds.person_by_key(MARTA)
	talk.talk_to(npc)
	var menu_ids := _ids(talk.last_response)
	var row := TalkScenes.KEPT + "wilkin_neighbour"
	u.check(String(talk.last_response.get("scene", "")) == "" and menu_ids.has(row) and menu_ids.size() > 2, "OU3 her usual talk, and one row to ask what ails her", [menu_ids, talk.last_response.get("lines", [])])
	talk.choose(row)
	var asked := _ids(talk.last_response)
	talk.choose(TalkScenes.ROW + "who")
	talk.choose(TalkScenes.ROW + ("go_late" if WilkinLine.is_late(ValleyOrientation.visible_minute(v)) else "go"))
	talk.close()
	await _frames(60)
	u.check(asked.has(TalkScenes.ROW + "who") and l.fact(0, "yes") == 1 and l.status(0) == OrientationLine.ST_ACTIVE and v.hud.goal_text() != "", "OU3 asked, she tells it, and he may say that he goes",
		[asked, l.facts(0), l.status(0), v.hud.goal_text()])

	l.from_dict(0, {})
	l.offer(0, "blade")
	l.wait_for_him(0)
	await _frames(40)
	u.check(not ts.first_keys(0).has(MARTA), "OU4 the open world: she calls to no newcomer either", ts.first_keys(0))
	l.from_dict(0, {})
	l.offer(0, "blade")
	l.begin(0)
	u.check(ts.first_keys(0).has(MARTA) != l.is_resident(0), "OU4 planted: on the guided road she calls to a stranger, and never to a neighbour", [ts.first_keys(0), l.is_resident(0)])
	await _leave()


func _ids(r: Dictionary) -> Array:
	return (r.get("menu", []) as Array).map(func(x: Dictionary) -> String: return String(x["id"]))
