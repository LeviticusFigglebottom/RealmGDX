extends SceneTree
## Cloud WE, skills follow the household, from New Journey by keys: walk up to people, interact, press the talk's rows.
##   WH1  a guard who grew up in a fisher's house says so, and says how good he still is
##   WH2  an hour with him: paid once, the skill his house taught rises, the clock moves its hour
##   WH3  a second lesson the same day is refused (his or anybody's), nothing paid
##   WH4  a cloth merchant from a weaver's house offers another skill than the fisher's son
##   WH5  quick save and quick load keep the skill and the day's bound
##   WH6  PLANTED: with the houses taken out of the data nobody has the row
##   WH7  no orphan nodes
##   godot --headless --path game --script res://tests/life/test_we_house_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail)])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _ids(r: Dictionary) -> Array:
	return (r.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m.get("id", "")))


func _texts(r: Dictionary) -> String:
	return " ".join((r.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.get("text", ""))))


## The back key, until no page or card is open.
func _esc() -> void:
	for _i in 4:
		if not v._is_any_modal_open():
			return
		for act: StringName in [&"dialogue_close", &"ui_cancel"]:
			for down: bool in [true, false]:
				root.push_input(LJ.action_event(act, down), true)
				await process_frame


## Walks up to the resident `key` and presses interact until the talk is with them. "" or why not.
func _meet(key: String) -> String:
	var rs: ValleyResidents = v.ai_director.residents
	var why := "never near"
	for _try in 15:
		var a := rs.agent(key)
		if a == null:
			return "no such resident"
		if a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK:
			ValleyLawLife.pass_minutes(v, 20)
			await _frames(20)
			why = "indoors"
			continue
		await LJ.walk_to(self, v, a.pos, 1.1)
		await LJ.press(self, v, &"interact")
		await _frames(3)
		var t := ValleyTalk.of(v)
		if t.is_open() and t.talking_key == key:
			return ""
		why = "interact gives '%s', a card %s, modal %s, talk with '%s'" % [LJ.prompt(v), LJ.card_ids(v), v.hud_orchestrator.is_any_modal_open(), t.talking_key]
		if t.is_open():
			t.close()
		else:
			await _esc()
		await _frames(10)
	return why


func _press(id: String) -> Dictionary:
	var t := ValleyTalk.of(v)
	if t.is_open():
		t.panel.choice_selected.emit(t.talking, id)
	await _frames(3)
	return t.last_response


func _run() -> void:
	var j := await LJ.begin(self, "we_house")
	v = j["v"]
	if not bool(j["ok"]):
		_gate("WH0", false, "New Journey", j["error"])
		quit(1)
		return
	await _frames(30)
	ValleyLawLife.pass_minutes(v, posmod(10 * 60 - ValleyOrientation.visible_minute(v), 1440))
	await _frames(30)
	var slot := v.local_slot
	var b := SkillBook.of(v.session)
	var why := await _meet("garren_pike")
	_gate("WH0", why == "", "walked up to him and spoken", why)
	if why != "":
		quit(1)
		return
	var r := await _press("raised:ask")
	_gate("WH1", _texts(r).contains("Fisher folk") and _texts(r).contains("fair hand") and _ids(r).has("raised:learn"), "his house, and how good he is", _texts(r))
	var coin := int(v.session.surfaces.coin_of(slot))
	var o := ValleyUpbringing.offer(ValleyTalk.of(v), ValleyTalk.of(v).talking)
	var xp := b.xp(slot, "athletics")
	var tick := int(v.session.chronicle.call(&"get_tick"))
	r = await _press("raised:learn")
	var paid := coin - int(v.session.surfaces.coin_of(slot))
	var gained := b.xp(slot, "athletics") - xp
	ValleyTalk.of(v).close()
	await _frames(60)
	var spent := int(v.session.chronicle.call(&"get_tick")) - tick
	_gate("WH2", String(o.get("skill", "")) == "athletics" and paid == int(o["price_cp"]) and paid > 0 and gained > 20.0 and spent >= 60 and spent < 90, "paid, learned, an hour gone", [o, paid, gained, spent])
	why = await _meet("garren_pike")
	coin = int(v.session.surfaces.coin_of(slot))
	xp = b.xp(slot, "athletics")
	r = await _press("raised:ask")
	r = await _press("raised:learn")
	_gate("WH3", why == "" and _texts(r).contains("Sleep on it") and int(v.session.surfaces.coin_of(slot)) == coin and is_equal_approx(b.xp(slot, "athletics"), xp), "one lesson a day", _texts(r))
	ValleyTalk.of(v).close()
	var vela := HouseholdSkills.best(HouseholdSkills.levels({"raised": "weaver", "job": "merchant", "age": "adult"}))
	why = await _meet("rowan_ash")
	r = await _press("raised:ask")
	var o2 := ValleyUpbringing.offer(ValleyTalk.of(v), ValleyTalk.of(v).talking)
	_gate("WH4", why == "" and String(o2.get("skill", "")) not in ["", "athletics"] and String(vela["skill"]) == "trade", "another house, another skill", [why, _texts(r), o2])
	ValleyTalk.of(v).close()
	xp = b.xp(slot, "athletics")
	await LJ.press(self, v, &"quick_save")
	await _frames(30)
	b.practise(slot, "athletics", 500.0)
	await LJ.press(self, v, &"quick_load")
	await _frames(90)
	b = SkillBook.of(v.session)
	_gate("WH5", absf(b.xp(slot, "athletics") - xp) < 0.6 and not bool(ValleySkillLessons.of(v.session).bound_check(slot, "lesson")["ok"]), "F5 and F9 keep both", [xp, b.xp(slot, "athletics")])
	var d := HouseholdSkills.doc()
	var kept: Array = [d["raised"], d["jobs"]]
	d["raised"] = {}
	d["jobs"] = {}
	why = await _meet("garren_pike")
	_gate("WH6", why == "" and not _ids(ValleyTalk.of(v).last_response).has("raised:ask"), "PLANTED: no houses, no row", why)
	d["raised"] = kept[0]
	d["jobs"] = kept[1]
	ValleyTalk.of(v).close()
	(j["launcher"] as Node).queue_free()
	await _frames(6)
	var orph := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_gate("WH7", orph == 0, "no orphan nodes", orph)
	print("test_we_house_e2e: %d/%d" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
