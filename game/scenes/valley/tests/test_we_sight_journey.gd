extends SceneTree
## Cloud WE, part SIGHT (docs/cloud/we/sight.md), played from New Journey by the player's own keys and card buttons.
## The weather is set the way the pause menu's weather row sets it (LivingValley.set_live_weather); bystanders at the
## stall are stood in their places by hand so that the look is the same every run.
##   J1  a theft at a stall in fog: the card says beforehand that few see far; four people ten metres off do not see it,
##       and he is told whom the fog hid him from; PLANTED: on a clear day the same four are witnesses
##   J2  a storm: the children go in, the market thins, a keeper still trades, the shut stalls lie under a cloth, E at one
##       says who is gone and when he is back; fowl and dogs shelter; nobody is posed twice for it (one turn, one plan)
##   J3  it passes: the cloths come off and the people are where their day has them
##   J8  what turned while he slept has long been taken in: nobody walks for it as he wakes
##   J4  a plain question in a talk is answered with what truly comes
##   J5  sixteen metres from the crag's men in fog nobody stirs and he is told why; PLANTED: the fog lifts and they come
##   J6  by night his lantern, lit by its quick key, shows him to all; put out, the dark hides him again
##   J7  no script errors, no orphans
##   godot --headless --path game --script res://scenes/valley/tests/test_we_sight_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")
const _Log := preload("res://ai/tests/ai_test_log.gd")

var v: LivingValley = null
var we: WeWeatherLife = null
var _n := 0
var _bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, what: String, detail := "") -> void:
	_n += 1
	if not cond:
		_bad += 1
	print("%s %s%s" % ["  ok  " if cond else "  FAIL", what, "  [%s]" % detail if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _secs(s: float) -> void:
	await _frames(ceili(s * float(Engine.physics_ticks_per_second)))


func _until(cond: Callable, limit_s: float) -> bool:
	var left := limit_s
	while left > 0.0:
		if bool(cond.call()):
			return true
		await _secs(0.5)
		left -= 0.5
	return bool(cond.call())


func _to_hour(h: float) -> void:
	var now := int(v.session.chronicle.call(&"get_tick"))
	ValleyLawLife.pass_minutes(v, posmod(int(h * 60.0) - posmod(now, 1440), 1440))
	await _secs(1.0)


func _esc() -> void:
	for _i in 4:
		if not v._is_any_modal_open():
			return
		await LJ.press(self, v, &"dialogue_close")
		Input.parse_input_event(LJ.action_event(&"ui_cancel", true))
		await _frames(2)
		Input.parse_input_event(LJ.action_event(&"ui_cancel", false))
		await _frames(2)


func _res() -> ValleyResidents:
	return v.ai_director.residents


func _at(activity: String) -> int:
	return _res().agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.activity == activity).size()


func _children_out() -> int:
	return _res().agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.age == "child" and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]).size()


func _run() -> void:
	var elog := _Log.new()
	OS.add_logger(elog)
	await _frames(2)
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "we_sight")
	v = j.get("v")
	if v == null or not bool(j.get("ok", false)):
		_ok(false, "J0 New Journey boots", String(j.get("error", "")))
	else:
		we = WeWeatherLife.on(v)
		_ok(we != null, "J0 New Journey boots and the valley looks at its sky")
		await _frames(4)
		await _esc()
		await _j1_theft()
		await _j2_storm()
		await _j4_talk()
		await _j5_crag()
		await _j6_lantern()
		await _j8_slept()
	await LJ.finish(self, j)
	v = null
	we = null
	await _frames(5)
	var errs: Array = elog.errors if &"errors" in elog else []
	_ok(errs.is_empty() and int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= base, "J7 no script errors, no orphans", "%s orphans %d of %d" % [str(errs).left(300),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), base])
	print("test_we_sight_journey: %d/%d" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)


## A stall with its keeper behind it: its index, or -1.
func _kept_stall() -> int:
	for i in _res().places.anchor_count("market", "stall_front"):
		var f := v._deeds_presenter().stall_front_at(i, v.player_actor.global_position.y)
		if ValleyPeople.stall_keeper_near(v.session.deeds.ensure(), v._deeds_presenter().observers(), f, ValleyDeedsPresenter.STALL_REACH_M) != 0:
			return i
	return -1


func _j1_theft() -> void:
	await _to_hour(10.0)
	v.set_live_weather("fog")
	await _until(func() -> bool: return _kept_stall() >= 0, 60.0)
	var i := _kept_stall()
	var front := v._deeds_presenter().stall_front_at(maxi(i, 0), v.player_actor.global_position.y)
	LJ.stand(v, front, Vector3(_res().places.anchor("market", "stall_vendor", maxi(i, 0)).x, front.y, _res().places.anchor("market", "stall_vendor", maxi(i, 0)).y))
	await _secs(1.0)
	# Four passers-by stand ten metres off, looking at the stall.
	var four: Array = []
	for a: ValleyResidents.Agent in _res().agents:
		if four.size() < 4 and a.activity == "browsing" and a.age != "child":
			four.append(a)
	for a: ValleyResidents.Agent in _res().agents:
		if four.size() < 4 and not a in four and a.activity != "stall_front":
			four.append(a)
	for k in four.size():
		var a: ValleyResidents.Agent = four[k]
		_res().external_hold[a.eid] = true
		a.phase = ValleyResidents.PH_AT
		a.seated = false
		for t in 24:                                  # where he has the stall in view
			var p := front + Vector3(cos(TAU * float(t * 5 + k * 6) / 24.0), 0.0, sin(TAU * float(t * 5 + k * 6) / 24.0)) * 10.0
			a.pos = LJ.ground(v, p)
			if v._deeds_presenter()._los(a.pos + Vector3(0, 1.6, 0), v.player_actor.global_position):
				break
		a.yaw = atan2(front.x - a.pos.x, front.z - a.pos.z)
	await LJ.press(self, v, &"interact")
	await _frames(2)
	var hint := ""
	var card: Control = v.hud_orchestrator.interaction_card
	for c: Dictionary in ((card.get(&"_spec") as Dictionary).get("choices", []) as Array):
		if String(c["id"]) == "steal":
			hint = String(c["hint"])
	_ok(hint.contains("fog is thick"), "J1 the card says beforehand that few see far in the fog", hint)
	var dl: ValleyDeeds = v.session.deeds
	var at := v.player_actor.global_position
	var fog := CrimeWitness.witnesses(dl.store, dl.person_of(v.local_slot), 0, at, v._deeds_presenter().observers(), v._deeds_presenter()._los)
	var ids: Array = four.map(func(a: ValleyResidents.Agent) -> int: return dl.store.person_by_key(StringName(a.key)))
	LJ.press_card(v, "steal")
	await _frames(3)
	var rec: Dictionary = dl.log[-1] if not dl.log.is_empty() else {}
	var hid: Array = (rec.get("weather_hid", []) as Array).filter(func(id: int) -> bool: return id in ids)
	var saw: Array = (rec.get("witnesses", []) as Array).filter(func(id: int) -> bool: return id in ids)
	_ok(String(rec.get("kind", "")) == "Theft" and saw.is_empty() and not hid.is_empty() and v._deeds_presenter().last_stand.contains("The fog hid you from"),
		"J1 none of the four saw the theft, and he is told so", v._deeds_presenter().last_stand)
	v.set_live_weather("clear")
	await _secs(0.6)
	var clear := CrimeWitness.witnesses(dl.store, dl.person_of(v.local_slot), 0, at, v._deeds_presenter().observers(), v._deeds_presenter()._los)
	_ok(not clear.filter(func(id: int) -> bool: return id in ids).is_empty() and fog.filter(func(id: int) -> bool: return id in ids).is_empty(),
		"J1 PLANTED: on a clear day they are witnesses", "%d in fog, %d on a clear day" % [fog.size(), clear.size()])
	for a: ValleyResidents.Agent in four:
		_res().external_hold.erase(a.eid)
		a.zone = ""
	await _esc()


func _j2_storm() -> void:
	await _to_hour(14.2)
	await _secs(2.0)
	var kept := _at("stall_front")
	var idle := _at("browsing")
	v.set_live_weather("storm")
	await _until(func() -> bool: return we.shelter == &"hard", 5.0)
	var turned := await _until(func() -> bool: return _at("browsing") == 0 and _children_out() == 0 and we.covered() > 0, 90.0)
	_ok(turned and _at("stall_front") >= 1 and _at("stall_front") < kept, "J2 in a storm the idle and the children go in, the market is thin, somebody still trades",
		"stalls kept %d -> %d, idling %d -> %d, children out %d, covered %d" % [kept, _at("stall_front"), idle, _at("browsing"), _children_out(), we.covered()] + str(_res().agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.activity == "browsing").map(func(a: ValleyResidents.Agent) -> String: return a.key + " " + v.ai_director.clock.hhmm())))
	var shut := -1
	for i in _res().places.anchor_count("market", "stall_vendor"):
		if not _res().keeps_slot("market", "stall_vendor", i):
			shut = i
	var f := v._deeds_presenter().stall_front_at(maxi(shut, 0), v.player_actor.global_position.y)
	var line := v._deeds_presenter().closed_stall_line()
	LJ.stand(v, f)
	await _secs(0.5)
	_ok(line.contains("covered and tied down") and line.contains("will be back") and line.contains("Still trading"), "J2 a covered stall says who is gone, when he is back and who still trades", line)
	var yard := v.ai_director.yard
	var up := yard != null and yard.sheltering and yard.beasts.any(func(b: YardAnimals.Beast) -> bool: return b.pen == "" and yard._under_wall(b) != Vector2.INF)
	_ok(up, "J2 fowl, dogs and cats have a wall to shelter under")
	_ok(float(we.eyes()) < 0.6 and _res().gloomy and is_equal_approx(WeatherActs.lamp_hour(v, 14.0), 18.5), "J2 the lamps burn in the gloom")
	v.set_live_weather("clear")
	await _until(func() -> bool: return we.shelter == &"", 5.0)
	var back := await _until(func() -> bool: return we.covered() == 0 and _at("stall_front") >= kept - 1 and _at("browsing") > 0, 90.0)
	_ok(back, "J3 it passes: the cloths are off and the people are out again", "stalls %d, idling %d, covered %d" % [_at("stall_front"), _at("browsing"), we.covered()])


func _j4_talk() -> void:
	await _esc()
	v.set_live_weather("auto")
	await _secs(1.0)
	var talk := ValleyTalk.of(v)
	var opened := false
	for c: Dictionary in talk._candidates():
		if String(c.get("role", "")) == "guard" or String(c.get("activity", "")).begins_with("drilling"):
			continue
		var p: Vector3 = c["pos"]
		LJ.stand(v, p + Vector3(0.0, 0.0, 1.5), p)
		await _frames(3)
		await LJ.press(self, v, &"interact")
		await _frames(3)
		# Whoever opens with business of their own (Marta on the first morning) has no small talk, and the row stands beside it.
		if talk.is_open() and (talk.last_response.get("menu", []) as Array).any(func(m: Dictionary) -> bool: return String(m.get("id", "")) == "topic:smalltalk"):
			opened = true
			break
		talk.close()
		await _esc()
	var ask := String(WeWeatherLife.doc()["ask"])
	var asked := false
	if opened:
		for b: Button in talk.panel.choice_buttons():
			if b.text.contains(ask):
				b.pressed.emit()
				asked = true
				break
	await _frames(4)
	var coming := WeatherActs.coming(v, 12)
	var lines: Array = talk.last_response.get("lines", [])
	var said := String((lines[-1] as Dictionary).get("text", "")) if not lines.is_empty() else ""
	var d := WeWeatherLife.doc()
	var pool: Array = (d["holds"] as Dictionary)[we.weather] if coming.is_empty() else (d["answers"] as Dictionary)[String(coming["state"])]
	var fits := pool.any(func(l: Variant) -> bool: return said.contains(String(l).get_slice("{", 0)) and said.length() > 8)
	_ok(asked and fits and not said.contains("{"), "J4 asked about the weather, he says what truly comes", "%s -> %s: %s" % [we.weather, str(coming), said])
	await LJ.press(self, v, &"dialogue_close")
	talk.close()
	await _esc()


func _men() -> Array:
	return v.combat_encounters._fighters.filter(func(f: Dictionary) -> bool: return String(f["kind"]) == "bandit" and not f.has("side") and bool(f["alive"]))


func _j5_crag() -> void:
	await _to_hour(11.0)
	v.set_live_weather("fog")
	await _secs(0.6)
	var men := _men()
	if men.is_empty():
		_ok(false, "J5 the crag has its men")
		return
	# Sixteen metres from the nearest of them, wherever they walk just now.
	var at := Vector3.INF
	var c: Vector3 = v.combat_encounters._bandit_home
	for t in 32:
		for r in range(14, 40):
			var p := c + Vector3(cos(TAU * t / 32.0), 0, sin(TAU * t / 32.0)) * float(r)
			var near := 1.0e9
			for f: Dictionary in men:
				near = minf(near, Vector2((f["pos"] as Vector3).x - p.x, (f["pos"] as Vector3).z - p.z).length())
			if at == Vector3.INF and near > 15.5 and near < 16.5:
				at = p
	LJ.stand(v, at, c)
	await _secs(1.0)
	var calm := _men().all(func(f: Dictionary) -> bool: return not bool(f["aggro"]))
	_ok(calm and we.said.any(func(s: String) -> bool: return s.begins_with("The fog hides you.")), "J5 sixteen metres off in fog nobody stirs, and he is told why", str(we.said))
	v.set_live_weather("clear")
	var woke := await _until(func() -> bool: return _men().any(func(f: Dictionary) -> bool: return bool(f["aggro"])), 6.0)
	_ok(woke, "J5 PLANTED: the fog lifts and they see him")
	LJ.stand(v, Vector3(0, 0, 12))
	v.combat_encounters.stand_down()
	await _secs(1.0)


func _j6_lantern() -> void:
	await _to_hour(23.0)
	v.set_live_weather("clear")
	await _secs(0.6)
	var dark := we.eyes()
	var g := v.valley_gear.gear
	var it := GearMaker.make(g.ledger.data, "lantern", {"seed": 1, "person": 1, "year": 100, "tick": 0, "place": ""}, {})
	var iid := int(g.ledger.add_item(v.local_slot, it).get("item_id", 0))
	g.set_quick(7, {"kind": "item", "item_id": iid})
	await _press_key(KEY_7)
	await _secs(0.6)
	var lit := we.eyes()
	_ok(dark < 0.7 and lit == 1.0 and WeHandLight.burning(v), "J6 a lantern lit by its key shows him to all", "%.2f -> %.2f" % [dark, lit])
	await _press_key(KEY_7)
	await _secs(0.6)
	_ok(is_equal_approx(we.eyes(), dark) and not WeHandLight.burning(v), "J6 put out, the dark hides him again", "%.2f" % we.eyes())


func _press_key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
		await _frames(2)


## The weather turns in the hours he sleeps: nobody stands in the storm and walks in before his eyes as he wakes.
func _j8_slept() -> void:
	await _esc()
	for turn: Array in [["clear", "storm"], ["storm", "clear"]]:
		v.set_live_weather(turn[0])
		await _to_hour(6.2)
		v.set_live_weather(turn[1])
		await _to_hour(14.2)
		var hard := we.shelter == &"hard"
		var good := hard and _at("browsing") == 0 and _children_out() == 0 if turn[1] == "storm" else not hard and _at("browsing") > 0
		_ok(good, "J8 %s when he lay down, %s when he rose: they have long taken it in" % turn, "idling %d, children %d" % [_at("browsing"), _children_out()])
