extends "res://tests/wild/test_place_bodies_stand.gd"
## The people of the places talk, as a player meets them (REALM_REGION=1, New Journey by clicks, keys): the keeper of the light, whose
## words are written (data/surfacing/place_voices.json). He is set down 30 m off and comes on foot.
##   PT1  the key speaks of him by his work; E opens the common talk panel with his own first greeting, under a name of his own
##   PT2  he stops while one speaks with him, and goes back to his hour's work afterwards
##   PT3  what one asks him he answers in his own words, and the talk goes on
##   PT4  his matter: taken on, its step done at the thing itself, then its two ways are open there; before that neither
##   PT5  one way done: it is on the place's card, the other way is gone, what comes of it is told days later
##   PT6  F5, F9: met by name, greeted as after it; the same name
##   PT7  the other way is a row of whoever one speaks to in the town, and nobody has it who was not asked
##   PT8  who has no words yet opens the place's card, as before
##   PT9  by night those of a camp lie asleep by their fire and are not spoken to; in the morning the same one is at work
## Run: godot --headless --path game --script res://tests/wild/test_place_talk.gd

const Talk := preload("res://people/place_talk.gd")
const SLOT := "lightkeeper"


func _run() -> void:
	OS.set_environment("Y_BODIES", "lighthouse,woodcutters_camp")
	await super()


func _blessings(_p: Variant, _pl: ValleyPlaces) -> void:
	pass


func _panel(v: LivingValley) -> DialoguePanel:
	return ValleyTalk.of(v).panel


func _said(v: LivingValley) -> String:
	return " / ".join((ValleyTalk.of(v).last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"])))


func _rows(v: LivingValley) -> Array:
	return (ValleyTalk.of(v).last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))


## Presses the row of the panel that has this id.
func _press(p: Variant, id: String) -> bool:
	var v: LivingValley = p.v
	var i := _rows(v).find(id)
	var btns := _panel(v).choice_buttons()
	if i < 0 or i >= btns.size():
		return false
	btns[i].pressed.emit()
	await p.frames(6)
	return true


## Up to him, wherever his work has him by now.
func _to(p: Variant, pl: ValleyPlaces, pid: String) -> float:
	var v: LivingValley = p.v
	for i in 5:
		var to := pl.bodies.folk_pos(pid)
		if not to.is_finite():
			return INF
		if v.player_actor.global_position.distance_to(to) <= 1.8:
			break
		await _beside(p, to, 1.2)
	return v.player_actor.global_position.distance_to(pl.bodies.folk_pos(pid))


func _body(p: Variant, kind: String, id: String, wear: Dictionary) -> void:
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	await _clock(p, 9)
	var at: Vector3 = pl.plan_row(id)["pos"]
	await _stand_near(p, at, float(pl.bodies.rows[id]["lie"]["yaw"]), 30.0)
	v.set_live_weather("clear")
	if not await _up(p, pl, id):
		_gate("PT1 " + kind, false, "its body stands")
		return
	await p.frames(80)
	await _come(p, at)
	if kind != "lighthouse":
		var other := String(pl.bodies.people_of(id)[0]) if not pl.bodies.people_of(id).is_empty() else ""
		var off := await _to(p, pl, other)
		await p.key("E")
		await p.frames(6)
		_gate("PT8 " + kind, other != "" and not _panel(v).visible and p.card_text().contains(String(pl.wp.places[kind]["line"]).left(30)), "without words of their own the place's card opens", "%.1f m from %s" % [off, other])
		await p.close_all()
		if pl.bodies.hooks_of(id, "bed").is_empty():
			return
		await _clock(p, 23)
		var lies: Array = pl.bodies.people_of(id).filter(func(q: String) -> bool: return pl.bodies._people.task_of(q) == StandIns.LIES)
		var near: Array = lies.map(func(q: String) -> bool: return pl.bodies.folk_near(pl.bodies.folk_pos(q)).any(func(f: Dictionary) -> bool: return f["person"] == q))
		_gate("PT9 " + kind, not lies.is_empty() and not true in near, "by night they lie asleep by their fire, and are let sleep", str(lies))
		await _clock(p, 9)
		_gate("PT9 up " + kind, pl.bodies.people_of(id).has(other) and pl.bodies._people.task_of(other) != StandIns.LIES, "and next morning the same one is at work", other)
		return
	var pid := "%s/%s" % [id, SLOT]
	var row := Talk.voice(kind, SLOT)
	var th: Dictionary = row["thing"]
	_gate("PT4 before", Talk.things_near(pl, v, pl.bodies.hooks_of(id, "bell")[0]["pos"], 1.0).is_empty(), "nothing is open at the bell that he has not spoken of")
	var off := await _to(p, pl, pid)
	var pr: String = p.hud_prompt()
	await p.key("E")
	await p.frames(6)
	var first := _said(v)
	var nm := String(ValleyTalk.of(v).last_response.get("speaker", ""))
	_gate("PT1", pr.contains("Speak with the") and _panel(v).visible and (row["greet"]["first"] as Array).any(func(g: String) -> bool: return first.contains(g)) and nm in (row["names"]["m"] as Array + row["names"].get("f", [])),
		"he is offered by his work, and greets in his own words under his own name", "%.1f m, '%s'; %s: %s" % [off, pr, nm, first])
	var stood := pl.bodies.folk_pos(pid)
	await p.frames(200)
	var faces := pl.bodies.folk_faces(pid, v.player_actor.global_position)
	_gate("PT2 stops", pl.bodies.folk_pos(pid).distance_to(stood) < 0.02 and is_equal_approx(faces, StandIns.yaw_to(stood, v.player_actor.global_position)), "he stands while one speaks with him", str(stood))
	var asked := await _press(p, Talk.PRE + "ask:self")
	_gate("PT3", asked and _said(v).contains(String(row["asks"][0]["says"][0]).left(40)) and _panel(v).visible and (Talk.PRE + "thing") in _rows(v), "his own answer, and the talk goes on", _said(v).left(80))
	var took := await _press(p, Talk.PRE + "thing")
	var told := _said(v)
	await _press(p, "farewell")
	_panel(v).close()
	await p.frames(30)
	_gate("PT2 goes on", not pl.bodies._spoken.has(pid) and not _panel(v).visible, "and he is let go again")
	var bell: Vector3 = pl.bodies.hooks_of(id, "bell")[0]["pos"]
	var gone := INF
	for q: Vector3 in pl.bodies._way_at(v.player_actor.global_position, bell, id):      # the way its own people take, round the wall
		gone = await _beside(p, q, 0.5)
	gone = await _beside(p, bell, 0.6)
	var pr2: String = p.hud_prompt()
	await p.key("E")
	await p.frames(6)
	var rang: String = p.card_text()
	await p.close_all()
	await p.frames(6)
	var pr3: String = p.hud_prompt()
	_gate("PT4", took and told.contains(String(th["ask"]).left(30)) and pr2.contains(String(th["step"]["label"])) and rang.contains(String(th["step"]["says"]).left(30)) and pr3.contains(String(th["ways"][0]["label"]).left(30)),
		"taken on, done at the bell, and then a way of settling it is open there", "%.1f m; '%s' then '%s'; by %s" % [gone, pr2, pr3, pl.bodies._way_at(stood, bell, id)])
	# In the town: whoever one speaks to can be asked; the row is there because the matter stands open.
	var tv := ValleyTalk.of(v)
	var some: ValleyResidents.Agent = v.ai_director.residents.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.age != "child")[0]
	var town_id := "%stown:%s/%s/ears" % [Talk.PRE, id, SLOT]
	tv.talking_key = some.key
	tv.talk_to(tv.enter(some))
	_gate("PT7", town_id in _rows(v) and tv.talking != 0, "the other way is asked of the town", "%s: %s" % [some.key, _rows(v).slice(0, 4)])
	tv.close()
	await p.frames(6)
	await p.key("E")
	await p.frames(6)
	var tied: String = p.card_text()
	await p.close_all()
	await p.frames(6)
	var pr4: String = p.hud_prompt()
	tv.talking_key = some.key
	tv.talk_to(tv.enter(some))
	var town_after := town_id in _rows(v)
	tv.close()
	var later := String(th["ways"][0]["after"]["text"]).left(30)
	_gate("PT5", tied.contains(String(th["ways"][0]["stays"]).left(30)) and not tied.contains(later) and not pr4.contains(String(th["ways"][0]["label"]).left(20)) and not town_after, "one way done stays to be seen, and the other is gone with it", tied.right(160))
	await p.key("F5")
	await p.frames(10)
	await p.key("F9")
	await p.frames(60)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	_dress(pl, v, wear)
	await _up(p, pl, id)
	await p.frames(80)
	await _to(p, pl, pid)
	var pr5: String = p.hud_prompt()
	await p.key("E")
	await p.frames(6)
	var again := _said(v)
	_gate("PT6", pr5.ends_with("Speak with " + nm) and String(ValleyTalk.of(v).last_response.get("speaker", "")) == nm and again.contains(String(row["greet"]["after"][0]).left(20)), "read back he is known by name, and greets as after it", "'%s'; %s" % [pr5, again])
	await _press(p, "farewell")
	_panel(v).close()
	var t: Dictionary = pl.store(v).place(id)["voices"][SLOT]
	if not t.has("day"):
		_gate("PT5 later", false, "one way was done")
		return
	var before := Talk.card_lines(pl, v, id)
	t["day"] = int(t["day"]) - int(th["ways"][0]["after"]["days"])
	_gate("PT5 later", not before.contains(later) and Talk.card_lines(pl, v, id).contains(later), "what came of it is told some days after, not before")
