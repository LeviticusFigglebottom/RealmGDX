extends SceneTree
## 29 December: the first evening in the town's own Flagon, by keys, from New Journey to the first morning.
##   EH1  New Journey by the title's own buttons: the goal names the Flagon; W takes him through the open door into the hall,
##        the arrival is counted, and it is the same valley: no card, no second scene
##   EH2  E opens Marta's talk at her bar, the number keys go through every row she has, Esc ends it; the goal has moved on
##   EH3  E at the dice and at the singer's barrel opens their cards, in the hall
##   EH4  F5 and F9 in the hall after each step: he stands in the hall, the step is the one he had, the hall is his still
##   EH5  the bed is asked for at the bar; the night passes, and in the morning the errand is what is asked of him
##   godot --headless --path game --script res://tests/playtest3/test_first_evening_hall.gd

const QP := preload("res://tests/gauges/fun_qa_lib.gd")

var _fails := 0
var _n := 0
var p: Object


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_n += 1
	_fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _process(dt: float) -> bool:
	if p != null:
		p.sim_s += dt
	return false


func _in_hall() -> bool:
	return bool(p.v.world.landscape.call(&"in_tavern", p.v.player_actor.global_position))


func _line() -> OrientationLine:
	return ValleyOrientation.of(p.v).line()


## F5, a few steps, F9: the same step, in the same hall.
func _saved_and_back(after: String) -> void:
	var step := _line().current_step_id(0)
	var was: Vector3 = p.v.player_actor.global_position
	await p.key("F5")
	await p.frames(40)
	await p.key("F9")
	await p.frames(300)
	p.v = (p.j["launcher"] as RealmLauncher).active_world as LivingValley
	var now: Vector3 = p.v.player_actor.global_position
	_ok("EH4", FlagonDoor.of(p.v).own_hall() and _in_hall() and _line().current_step_id(0) == step and now.distance_to(was) < 1.5,
		"saved and loaded after %s: the same step, in the hall" % after, [step, _line().current_step_id(0), snappedf(now.distance_to(was), 0.01), str(p.v.get(&"last_quickload_result")).left(160)])


## E at `at`, and which panel opens; closed again.
func _use(at: Vector3, stop: float) -> String:
	var how: String = await p.go(at, stop, false)
	p.look_at(at)
	await p.frames(45)                  # (he stops before it: first_hour.json stands_s)
	var said: String = p.hud_prompt()
	await p.key("E")
	await p.frames(20)
	var got: String = p.panel()
	print("INFO %s | prompt '%s' | opens '%s' %s" % [how, said, got, p.card_ids()])
	await p.close_all()
	return got


func _talk_marta() -> Dictionary:
	var a: ValleyResidents.Agent = p.v.ai_director.residents.agent("marta_quillfeather")
	var out := {"open": false, "asked": [], "escs": 0}
	if a == null:
		out["why"] = "no Marta"
		return out
	out["how"] = await p.go(a.pos, 1.5, false)
	p.look_at(a.pos)
	await p.frames(6)
	out["prompt"] = p.hud_prompt()
	await p.key("E")
	var t := ValleyTalk.of(p.v)
	for _i in 60:
		if t.is_open():
			break
		await process_frame
	out.open = t.is_open() and t.talking_key == "marta_quillfeather"
	if not out.open:
		out["why"] = [t.talking_key, p.panel(), a.phase, a.pos]
		await p.close_all()
		return out
	var asked := {}
	for _turn in 24:
		await p.frames(20)
		if not t.is_open():
			break
		var menu: Array = t.panel.get(&"_menu")
		var pick := -1
		for i in mini(9, menu.size()):
			var id := String((menu[i] as Dictionary).get("id", ""))
			if asked.has(id) or id == "farewell" or id == FlagonRoom.TAKE or id.begins_with("attitude:") or id.contains("threat"):
				continue
			pick = i
			asked[id] = true
			break
		if pick < 0:
			break
		await p.key(str(pick + 1))
	out.asked = asked.keys()
	while t.is_open() and int(out.escs) < 2:
		await p.key("ESC")
		out.escs += 1
		await p.frames(20)
		print("INFO after Esc %d: open %s, rows %s, says '%s'" % [out.escs, t.is_open(), (t.panel.get(&"_menu") as Array).map(func(m: Dictionary) -> String: return String(m.get("id", ""))), str(t.panel.get(&"_text").text).right(160)])
	out["closed"] = not t.is_open()
	return out


## W held, and turned at the corners the town's own people turn at (a straight line leads into a house).
func _along_the_street(to: Vector3) -> String:
	var at: Vector3 = p.v.player_actor.global_position
	var path: PackedVector2Array = p.v.ai_director.nav.find_path(Vector2(at.x, at.z), Vector2(to.x, to.z))
	print("INFO the street: from %s by %s" % [at, path])
	for i in maxi(0, path.size() - 1):
		await p.walk_keys(Vector3(path[i].x, 0.0, path[i].y), 0.8, 30.0, false)
	return await p.go(to, 0.6, false)


func _go() -> void:
	QP.FD.rooms = RoomsSwitch.NEW_JOURNEYS
	p = QP.new(self, "evening_hall")
	var booted: bool = await p.boot_clicks("guided", 1)
	if not booted:
		_ok("EH1", false, "New Journey by its buttons", p.boot_info)
		quit(1)
		return
	FlagonDoor.one_verb = true
	await p.frames(200)
	p.stop_on_prompt = false
	print("INFO the goal outside: %s | cards %s | prompt %s | step %s" % [p.goal(), p.card_ids(), p.hud_prompt(), _line().current_step_id(0)])
	p.close_all()
	var goal := String(p.v.hud.goal_text())      # (the line may be folded away while the evening's card says the same)
	var valley_id: int = p.v.get_instance_id()
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var way := await _along_the_street(door + od * 2.0)
	var way_in: String = await p.go(door - od * 1.6, 0.5, false)
	await p.frames(30)
	_ok("EH1", goal.contains("Flagon") and way == "keys" and way_in == "keys" and _in_hall() and ((p.j["launcher"] as RealmLauncher).active_world as Node).get_instance_id() == valley_id,
		"by W through the open door into the hall, in the same valley", [goal, way, way_in, p.hud_prompt()])
	_ok("EH1", _line().current_step_id(0) == "welcome", "the arrival is counted: Marta is next", [_line().current_step_id(0), p.goal()])
	var words := ValleyOrientation.of(p.v)
	var card := _line().beat(0)
	var told := "%s | %s | %s" % [words.goal_line(), card.get("body", ""), card.get("hint_resolved", "")]
	_ok("EH1", words.goal_line().contains("Speak with Marta") and not told.contains("Go in"), "inside, nobody tells him to go in", told)
	await _saved_and_back("coming in")

	var m := await _talk_marta()
	print("INFO marta: ", m)
	_ok("EH2", bool(m.open) and bool(m.get("closed", false)) and (m.asked as Array).size() > 2, "E opens Marta's talk, the number keys go through it, Esc ends it", m)
	_ok("EH2", _line().current_step_id(0) == "rest", "she has welcomed him: the goal is the night", [_line().current_step_id(0), p.goal()])
	await _saved_and_back("Marta's welcome")

	var fam := ValleyFamily.of(p.v)
	for g: Array in [["dice", fam.table_pos], ["songs", fam.stage_pos]]:
		var got := await _use(g[1], 1.1)
		_ok("EH3", got.begins_with("card:") and _in_hall(), "E opens it in the hall: " + String(g[0]), got)

	var bar := FlagonDoor.of(p.v).rest_point(Vector3.ZERO)
	var t0: int = p.tick()
	print("INFO to the bar: %s | '%s'" % [await p.go(bar, 0.5, false), p.hud_prompt()])
	p.look_at(FlagonHall.of(p.v).at("bed"))
	await p.frames(6)
	var asked: Array = []
	for _round in 3:                     # by day the wait for dusk is offered first, then the night
		await p.key("E")
		await p.frames(20)
		var rq := ValleyRest.of(p.v)
		if not rq.card_open():
			asked.append(p.panel())
			break
		var ids: PackedStringArray = rq.choice_ids()
		asked.append(ids)
		var want := "sleep" if ids.has("sleep") else ("night" if ids.has("night") else ("room" if ids.has("room") else ("wait_dusk" if ids.has("wait_dusk") else "")))
		if want == "":
			break
		rq._card.choice_selected.emit(want)
		await p.frames(120)
		if want != "wait_dusk":
			break
	await p.close_all()
	await p.frames(60)
	_ok("EH5", p.tick() - t0 >= 300 and _line().current_step_id(0) == "errand", "the bed at the bar, a night, and the errand in the morning", [asked, p.tick() - t0, p.clock_str(), _line().current_step_id(0), p.goal()])
	await _saved_and_back("the first night")
	print("INFO engine errors: %d %s" % [p.trap.count, p.trap.lines.slice(0, 12)])
	print("EVENING IN THE HALL: %d/%d passed" % [_n - _fails, _n])
	OS.remove_logger(p.trap)
	quit(1 if _fails > 0 else 0)
