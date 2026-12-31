extends "res://tests/playtest3/test_first_evening_hall.gd"
## The first line's second part as a player lives it, by keys: Marta, Ser Aldric in his yard in the morning, Maud and her horse, the way
## to the crag. (test_first_evening_hall has the evening itself; what is here of it only leads up to this.)
##   TC1  Ser Aldric calls, tells of the three, and the aim is the crag
##   TC2  Maud lends Bramble, and she stands saddled at the rail
##   TC3  he rides to the crag; on the way the aim stays, and the camp is seen from the edge before anybody there has seen him
##   TC4  of an evening Ser Aldric sits in the Flagon, and the aim says that he may be asked there; left in mid-talk he goes on in the morning
##   godot --headless --path game --script res://tests/playtest3/test_to_the_crag.gd [-- shots=<dir>]


func _go() -> void:
	if not await _begin():
		return
	var v: LivingValley = p.v
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await _along_the_street(door + od * 2.0)
	await p.go(door - od * 1.6, 0.5, false)
	await _until("he is in the hall", _in_hall, 1.0)
	var m := await _talk_with("marta_quillfeather", ["who", "go_late" if WilkinLine.is_late(posmod(p.tick(), 1440)) else "go"], "marta")
	_ok("TC0", _line().fact(0, "yes") == 1, "Marta has his word", m)
	await _read_card("wilkin_card")

	# ---- the evening: he sits here
	ValleyOrientation.pass_minutes(v, posmod(20 * 60 - posmod(p.tick(), 1440), 1440))
	await p.frames(240)
	var left_off := false
	if ValleyOrientation.of(v).aldric_in():
		var t := ValleyTalk.of(v)
		if not t.is_open():
			await p.frames(120)
			_ok("TC4", t.is_open() or p.goal() == WilkinLine.words("aim.aldric_in"), "Ser Aldric at a table: the aim says he may be asked", p.goal())
		p.look_at(_where(OrientationLine.ALDRIC))
		await p.frames(30)
		await _shot("aldric_evening")
		if t.is_open():                                  # he stood near enough: Ser Aldric spoke, and is left with a goodbye in mid-talk
			_ok("TC4", t.talking_key == OrientationLine.ALDRIC, "Ser Aldric speaks to him at the table", t.talking_key)
			left_off = true
			await _leave_talk(t)
			await _until("the talk to close", func() -> bool: return not t.is_open(), 5.0)
			await _read_card("aldric_evening_card")
			_ok("TC4", _line().current_step_id(0) == "crag" and p.goal() == _line().aim(0, posmod(p.tick(), 1440)), "he has heard him out, and the aim is the crag", p.goal())
	else:
		print("INFO at eight in the evening Ser Aldric is not in the Flagon: ", _where(OrientationLine.ALDRIC))
	ValleyOrientation.pass_minutes(v, posmod(9 * 60 - posmod(p.tick(), 1440), 1440))
	await p.frames(240)
	await p.close_all()

	# ---- his yard
	await p.go(door - od * 1.6, 0.6, false)
	await p.go(door + od * 3.0, 0.8, false)
	await _until("he is outside", func() -> bool: return not _in_hall(), 2.0)
	await p.go(_where(OrientationLine.ALDRIC), 2.6, false)
	p.look_at(_where(OrientationLine.ALDRIC))
	await p.frames(60)
	if left_off:
		await p.frames(60)
		await _shot("aldric_yard")                       # the same man in his yard
	_ok("TC1", left_off or ValleyTalk.of(v).is_open() or not p.hud_prompt().contains("Spar"), "while he has something to say the key beside him talks and starts no bout", [left_off, p.hud_prompt()])
	var a := await _talk_with(OrientationLine.ALDRIC, ["dead", "able"], "aldric") if not left_off else {"words": "heard of an evening"}
	_ok("TC1", _line().fact(0, "aldric") == 1 and _line().current_step_id(0) == "crag" and (left_off or String(a.get("words", "")).begins_with("Marta sent you?")), "Ser Aldric has told him of the crag", a)
	await _read_card("aldric_card")
	await _shot("crag_aim")
	print("INFO the aim after Ser Aldric: ", p.goal())

	# ---- the stable
	var w := await _talk_with(ValleyMounts.MASTER_KEY, ["both"], "maud")
	var mo := ValleyMounts.of(v)
	_ok("TC2", _line().fact(0, "lent") == 1, "Maud has lent him Bramble", w)
	await _read_card("maud_card")
	var hb: Node3D = (mo.bodies.get(0, {}) as Dictionary).get("bramble", null)
	await _until("Bramble at the rail", func() -> bool: return is_instance_valid(hb) and hb.is_inside_tree(), 5.0)
	await p.go(hb.global_position, 1.6, false)
	p.look_at(hb.global_position + Vector3.UP)
	await p.frames(30)
	await _shot("bramble")
	print("INFO at the horse: '%s'" % p.hud_prompt())
	await p.key("E")
	await _until("he is in the saddle", func() -> bool: return mo.is_mounted(0), 10.0)
	await p.frames(60)
	await _shot("saddle")

	# ---- the crag
	var camp := ValleyWagon.of(v).root.global_position
	var from := v.player_actor.global_position
	var shot := 0
	var seen := false
	var t0: float = p.sim_s
	while p.sim_s - t0 < 180.0:
		var me := v.player_actor.global_position
		var left := Vector2(camp.x - me.x, camp.z - me.z).length()
		if left < 42.0 or v.is_in_fight():            # nearer, by day and on a horse, the one in the tower sees him
			break
		var step := me + (camp - me).normalized() * minf(25.0, left - 38.0)
		await p.go(step, 3.0, false)
		shot += 1
		if shot % 2 == 1:
			await _shot("way_%d" % shot)
	seen = v.is_in_fight()
	p.look_at(camp)
	await p.frames(30)
	await _shot("the_camp")
	var now := v.player_actor.global_position
	_ok("TC3", now.distance_to(camp) < 45.0 and not seen and p.goal() == _line().aim(0, posmod(p.tick(), 1440)), "he is at the edge of their camp, and nobody has seen him yet", [from, now, camp, seen, p.goal(), p.how])
	print("INFO engine errors: %d %s" % [p.trap.count, p.trap.lines.slice(0, 12)])
	print("TO THE CRAG: %d/%d passed" % [_n - _fails, _n])
	OS.remove_logger(p.trap)
	quit(1 if _fails > 0 else 0)


## The card a task is told on, read and sent away; nothing when none comes.
func _read_card(name: String) -> void:
	for _i in 240:
		if ValleyOrientation.of(p.v).told_text() != "":
			break
		await process_frame
	if ValleyOrientation.of(p.v).told_text() == "":
		return
	await p.frames(30)
	print("INFO card: '%s'" % ValleyOrientation.of(p.v).told_text())
	await _shot(name)
	await _put_away()
	await _until("the card to close", func() -> bool: return ValleyOrientation.of(p.v).told_text() == "" and not _asking())
	await p.frames(40)
