extends SceneTree
## Cloud PR gate: "Serve a Household" has somebody above you who gives you the day's work (TownDuty, towns/duty.json).
## From New Journey by the menu's own way to begin; the talk, the work and the save by the player's actions.
##   HS01 the card he begins with names who gives him work and for which lord; the goal line does the same
##   HS02 his superior is a person of the walked town: E, then the row, and the order names a round
##        and the row is the first of the page, as the report is (QA AUDIT_17)
##   HS03 the round is walked place by place; it is not done from where he stands; telling it pays the wage once
##   HS04 the same day has no second wage
##   HS05 F5 in the middle of the second day's round and F9: the same step is still to do, and it can be finished
##   HS06 a day stayed away is a word; two days running cost standing in the town, and his place is still his
##   HS07 every role the way can take over has its line of work, and every task of every line can be done where it says
##   HS08 who serves nobody (The Open World) has no such row (planted: the service asked of him, he would)
##
##   godot --headless --path game --script res://tests/pr/test_household_service.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const Goal := preload("res://quests/quest_goal.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _begin(way: String) -> void:
	var tmp := OS.get_user_data_dir().path_join("pr_serve_" + way)
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, way)
	await _frames(3)
	var menu := la.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	menu.start_watch_world(5)
	menu.select_experience(way)
	var cfg: Dictionary = menu.launch_new_world()
	if not bool(cfg.get("ok", false)):
		push_error("journey: " + String(cfg.get("error", "")))
	await _frames(40)
	v = la.active_world as LivingValley


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _tl() -> Object:
	return ValleyLife.of(v).provider("townlife")


func _purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func _hour(h: float) -> void:                       # the next time the clock shows `h`
	var now := TownLife.hour_of(v)
	ValleyLawLife.pass_minutes(v, posmod(roundi((h - now) * 60.0), 1440))
	await _frames(6)


## E beside the superior; the menu that opens ([] when he cannot be talked to).
func _meet() -> Array:
	var talk := ValleyTalk.of(v)
	var key := String(TownDuty.record(v).get("boss", "torwald_reed"))
	for _n in 24:
		var a := TownDuty._residents(v).agent(key)
		if a != null and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK):
			for off: Vector3 in [Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(0, 0, -1.2)]:
				LJ.stand(v, a.pos + off, a.pos)
				await _frames(2)
				LJ.face(v, a.pos)
				await LJ.press(self, v, &"interact")
				if talk.is_open() and talk.talking_key == key:
					return talk.last_response.get("menu", [])
				if talk.is_open():
					await _leave()
		ValleyLawLife.pass_minutes(v, 15)
		await _frames(4)
	return []


## The numbered key of the row `id`; the words that came back.
func _say(id: String) -> String:
	var talk := ValleyTalk.of(v)
	var menu: Array = talk.last_response.get("page", talk.last_response.get("menu", []))      # the keys are those of the page he sees
	for i in menu.size():
		if String(menu[i]["id"]) == id and i < talk.panel.CHOICE_ACTIONS.size():
			talk.panel._unhandled_input(LJ.action_event(talk.panel.CHOICE_ACTIONS[i]))
			await _frames(2)
			var out := ""
			for l: Dictionary in talk.last_response.get("lines", []):
				out += String(l["text"]) + " "
			return out
	return ""


func _leave() -> void:
	ValleyTalk.of(v).close()
	await _frames(2)


## Goes to the open step's place and does it as it says. False when it could not be done there.
func _do_step() -> bool:
	var rec := TownDuty.record(v)
	var st := TownDuty.step_of(rec)
	var was := int(rec["task"]["step"])
	var p := TownDuty._spot(v, st)
	if not p.is_finite():
		return false
	var ways: Array[Vector3] = [Vector3(0.8, 0, 0), Vector3(-0.8, 0, 0), Vector3(0, 0, 0.8), Vector3(0, 0, -0.8)]
	for off: Vector3 in ways:
		LJ.stand(v, p + off, p)
		await _frames(3)
		if String(st["how"]) == "pass":
			for _i in 40:
				await process_frame
				if int(TownDuty.record(v)["task"]["step"]) > was:
					return true
		else:
			LJ.face(v, p)
			await _frames(1)
			if LJ.prompt(v).contains(String(st["prompt"])):
				await LJ.press(self, v, &"interact")
				if int(TownDuty.record(v)["task"]["step"]) == was + 1:
					return true
	print("  not done at %s: prompt '%s', player %s" % [p, LJ.prompt(v), v.player_actor.global_position])
	return false


func _go() -> void:
	await process_frame
	var u = U.new("household_service")
	await _begin("servant")
	var ori := ValleyOrientation.of(v)
	var words := str(ori.way_words())
	var lord := TownDuty.lord_of(v)
	await _frames(40)
	var rec := TownDuty.record(v)
	var boss := TownDuty.say(v, rec, "{boss}") if not rec.is_empty() else "?"
	print("card: ", words)
	ori.choose("skip")
	print("goal: ", (v.get_node("ValleyFirstHour") as ValleyFirstHour).goal())
	u.check(not rec.is_empty() and lord != "" and words.contains(boss) and words.contains(lord) and (v.get_node("ValleyFirstHour") as ValleyFirstHour).goal().contains(boss),
		"HS01 the card and the goal name who gives him work", [boss, lord])
	ori.set_process(false)

	await _hour(9.0)
	var menu := await _meet()
	var top := String((ValleyTalk.of(v).last_response.get("page", [{}]) as Array)[0].get("id", ""))
	var mixed := menu.duplicate(true)                            # his row added last, as whichever lane came later could leave it
	mixed.reverse()
	var cured: Array = Goal.sent_first(v, v.local_slot, mixed.duplicate(true))
	Goal.planted_no_duty = true
	var as_was: Array = Goal.sent_first(v, v.local_slot, mixed)
	Goal.planted_no_duty = false
	u.check(top == "duty:ask" and String(cured[0]["id"]) == "duty:ask" and not as_was.is_empty() and String(as_was[0]["id"]) != "duty:ask", "HS02b what he came for is the first row; planted: as it was, another stood there", [top, as_was.slice(0, 3).map(func(r: Dictionary) -> String: return String(r["id"]))])
	var said := await _say("duty:ask")
	print(boss, ": ", said)
	rec = TownDuty.record(v)
	u.check(not menu.is_empty() and said.contains(lord) and not (rec["task"] as Dictionary).is_empty(), "HS02 his superior gives the day's work", [menu.size(), said])
	await _leave()

	var p0 := _purse()
	var fame0 := TownLifeLog.of(v.session).fame(v.local_slot, TownLife.VALLEY_SID)
	LJ.stand(v, Vector3(0, 0, 60))
	await _frames(60)
	var still := int(rec["task"]["step"])
	await _meet()
	var early := await _say("duty:report")
	await _leave()
	var ok := true
	while not TownDuty.step_of(TownDuty.record(v)).is_empty() and ok:
		print("goal: ", (v.get_node("ValleyFirstHour") as ValleyFirstHour).goal())
		ok = await _do_step()
	await _meet()
	var top2 := String((ValleyTalk.of(v).last_response.get("page", [{}]) as Array)[0].get("id", ""))
	u.check(top2 == "duty:report", "HS03b and so is the report he was sent for", top2)
	var report := await _say("duty:report")
	var got := _purse() - p0
	print(boss, ": ", report, " | paid ", got)
	u.check(still == 0 and early == "" and ok and got == 12, "HS03 the round is walked, told and paid", [still, early, ok, got])
	await _leave()                                              # paid, that talk has no more work in it: he asks anew
	await _meet()
	var again := await _say("duty:ask")
	await _leave()
	u.check(_purse() - p0 == 12 and (TownDuty.record(v)["task"] as Dictionary).is_empty() and again != "", "HS04 one wage a day", again)

	await _hour(9.0)
	await _meet()
	await _say("duty:ask")
	await _leave()
	if (TownDuty.record(v)["task"] as Dictionary).is_empty():     # a day of rest asks for nothing: the next one
		await _hour(8.9)
		await _meet()
		await _say("duty:ask")
		await _leave()
	ok = await _do_step()
	await LJ.press(self, v, &"quick_save")
	await _frames(10)
	var kept := str(TownDuty.record(v)["task"])
	await _do_step()
	await LJ.press(self, v, &"quick_load")
	await _frames(30)
	ValleyOrientation.of(v).set_process(false)
	var back := str(TownDuty.record(v).get("task", {}))
	print("F5 ", kept, " F9 ", back)
	u.check(ok and kept == back and int(TownDuty.record(v)["task"]["step"]) == 1, "HS05 F5 and F9 keep the round", [kept, back])
	while not TownDuty.step_of(TownDuty.record(v)).is_empty() and ok:
		ok = await _do_step()
	var p1 := _purse()
	await _meet()
	await _say("duty:report")
	await _leave()
	rec = TownDuty.record(v)
	u.check(ok and _purse() - p1 == 12 and int(rec["served"]) == 2, "HS05b and it is finished and paid after the load", [_purse() - p1, rec])

	var fame1 := TownLifeLog.of(v.session).fame(v.local_slot, TownLife.VALLEY_SID)
	var d0 := TownLife.today(v)
	while int(TownDuty.record(v)["missed"]) < 1 and TownLife.today(v) < d0 + 4:
		await _hour(6.0)
		await _frames(30)
		if int(TownDuty.record(v)["missed"]) < 1:
			ValleyLawLife.pass_minutes(v, 60)
	var one := TownLifeLog.of(v.session).fame(v.local_slot, TownLife.VALLEY_SID)
	while int(TownDuty.record(v)["missed"]) < 2 and TownLife.today(v) < d0 + 8:
		ValleyLawLife.pass_minutes(v, 1440)
		await _frames(30)
	var two := TownLifeLog.of(v.session).fame(v.local_slot, TownLife.VALLEY_SID)
	await _hour(9.0)
	await _meet()
	var told := await _say("duty:ask")
	await _leave()
	print("name in the town %d, %d, after one day away %d, after two %d | %s" % [fame0, fame1, one, two, told])
	u.check(fame1 == fame0 + 2 and one == fame1 and two == one - 2 and told.contains("looked for you") and told.contains("still yours"), "HS06 a day away is a word, two are felt", [fame0, fame1, one, two, told])

	var bad: Array = []
	for role: String in (JourneyExperiences.data()["takeover_groups"] as Dictionary)["serve"]:
		if not TownDuty.serves(role):
			bad.append(role)
	for role: String in ["guard", "official", "farmer"]:
		(TownLifeLog.of(v.session).slot(v.local_slot)["parts"] as Dictionary).erase(TownDuty.PART)
		v.session.journey["service"] = role
		await _frames(40)
		rec = TownDuty.record(v)
		if rec.is_empty():
			bad.append("nobody gives a %s his work" % role)
			continue
		for t: Dictionary in TownDuty.line_of(role)["tasks"]:
			rec["task"] = {"id": String(t["id"]), "day": TownLife.today(v), "step": 0}
			for i in (t["steps"] as Array).size():
				var g := TownDuty.goal(_tl(), v)
				if g.length() > 96 or not await _do_step():
					bad.append("%s %s step %d (%d letters)" % [role, t["id"], i, g.length()])
					break
			rec["task"] = {}
	u.check(bad.is_empty(), "HS07 every role has its work and every task can be done", bad)
	v.queue_free()
	await _frames(2)

	await _begin("sandbox")
	await _frames(40)
	ValleyOrientation.of(v).set_process(false)
	await _hour(9.0)
	var none := (await _meet()).any(func(r: Dictionary) -> bool: return String(r["id"]).begins_with("duty:"))
	await _leave()
	v.session.journey["service"] = "guard"
	await _frames(40)
	var planted := (await _meet()).any(func(r: Dictionary) -> bool: return String(r["id"]).begins_with("duty:"))
	u.check(not none and planted, "HS08 who serves nobody is given no work; planted: he would be", [none, planted])
	quit(u.finish())
