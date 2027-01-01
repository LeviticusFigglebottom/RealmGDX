extends "res://tests/playtest3/test_first_evening_hall.gd"
## The night in the town's own Flagon, as a player has it in a new journey (the lead, 1 January: who sells him the night now, till what hour,
## and is he mended by it?). By keys: W, E and the number keys of the card; only the clock is put on between the nights.
##   NH1  16:00: E at the bar's end opens the card: hours to wait and the common room until dusk, no bed; the dusk row brings 18:00
##   NH2  19:00: the card lets the bed at its price; he wakes at 07:00 in his room upstairs, mended, once paid
##   NH3  down the stair by W and out; the same morning no second night is let
##   NH4  23:45, when Marta is abed: in from the street by W, and the card lets the bed as before
##   NH5  01:00: the same
##   NH6  planted: paid and not slept he is not mended
##   godot --headless --path game --script res://tests/playtest3/test_night_in_the_hall.gd


func _clock() -> int:
	return posmod(ValleyOrientation.visible_minute(p.v), 1440)


func _said_clock() -> String:
	return "%02d:%02d" % [_clock() / 60, _clock() % 60]


func _hurt() -> void:
	p.v.player_actor.vitals.hp = p.v.player_actor.vitals.max_hp * 0.25


func _well() -> bool:
	return p.v.player_actor.vitals.hp >= p.v.player_actor.vitals.max_hp - 0.5


## The clock put on to `minute` of the day, the next day when it has gone by.
func _put_on(minute: int) -> void:
	ValleyOrientation.pass_minutes(p.v, posmod(minute - _clock() - 1, 1440) + 1)
	await p.frames(60)


## In by the open door from the street (when he is not in the hall already), to the bar's end, and E. The card's rows.
func _ask() -> Array:
	var fd := FlagonDoor.of(p.v)
	var e := fd.entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	if not _in_hall():
		await p.go(door + od * 2.0, 0.6, false)
		await p.walk_keys(door - od * 1.6, 0.5, 8.0, false)
	await p.go(fd.rest_point(Vector3.ZERO), 0.4, false)
	p.look_at(FlagonHall.of(p.v).at("bed"))
	await p.frames(50)
	var said: String = p.hud_prompt()
	await p.key("E")
	await p.frames(20)
	var ids := Array(ValleyRest.of(p.v).choice_ids()) if ValleyRest.of(p.v).card_open() else []
	print("INFO %s at the bar: '%s', the card %s" % [_said_clock(), said, ids])
	return ids


## The card's row by its number key.
func _row(id: String) -> void:
	var k := Array(ValleyRest.of(p.v).choice_ids()).find(id)
	await p.frames(30)
	await p.key(str(k + 1))
	await p.frames(40)


func _may_sleep() -> bool:
	return ValleyRest.of(p.v).card_choices.any(func(c: Dictionary) -> bool: return String(c["id"]) == "sleep" and bool(c.get("enabled", true)))


func _sleeps(id: String, at: String) -> void:
	_hurt()
	var purse := ValleyHomes.of(p.v.session).purse_of(0)
	var day := ValleyOrientation.visible_minute(p.v) / 1440
	var rate := int(p.v.session.surfaces.room_rate(&"sunken_flagon", 0))
	var ids := await _ask()
	var may := _may_sleep()
	_ok(id, ids.has("sleep") and may, "%s: the card lets a bed for the night" % at, [_said_clock(), ids])
	if not ids.has("sleep") or not may:
		await p.close_all()
		return
	var woke := [-1]                          # the minute of the first frame of the morning (read later, a busy box had gone on by four)
	var see := func() -> void:
		if woke[0] < 0 and _clock() >= 7 * 60 and _clock() < 12 * 60:
			woke[0] = _clock()
	process_frame.connect(see)
	await _row("sleep")
	await _until("the morning", func() -> bool: return woke[0] >= 0, 60.0)
	process_frame.disconnect(see)
	await p.frames(60)
	var d := ValleyOrientation.visible_minute(p.v) / 1440 - day
	_ok(id, woke[0] in [7 * 60, 7 * 60 + 1] and d == (1 if at.get_slice(":", 0).to_int() >= 7 else 0), "he wakes at seven, one night later", [woke[0], _said_clock(), d])
	_ok(id, _well(), "mended", [p.v.player_actor.vitals.hp, p.v.player_actor.vitals.max_hp])
	_ok(id, ValleyHomes.of(p.v.session).purse_of(0) == purse - rate, "and it has cost him one night's price", [purse, ValleyHomes.of(p.v.session).purse_of(0), rate])
	var bed := FlagonHall.of(p.v).bedside()
	_ok(id, p.v.player_actor.global_position.distance_to(bed) < 1.5, "beside his bed upstairs", p.v.player_actor.global_position - bed)
	await p.close_all()


## Down by the way he would have come up, and out at the door.
func _down_and_out() -> bool:
	var fh := FlagonHall.of(p.v)
	for i in range(UPSTAIRS.size() - 2, -1, -1):
		await p.walk_keys(fh.in_hall((UPSTAIRS[i][1] as Vector3) / 16.0), 0.35, 12.0, false)
	var e := FlagonDoor.of(p.v).entry()
	await p.go((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 2.5, 0.8, false)
	return not _in_hall() and absf(p.v.player_actor.global_position.y - (e["door"] as Vector3).y) < 1.0


func _go() -> void:
	if not await _begin():
		return
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await _along_the_street(door + od * 2.0)
	p.look_at(door)
	await p.go(door - od * 1.6, 0.5, false)
	await _until("he is in the hall", _in_hall, 5.0)
	var m := await _talk_with("marta_quillfeather", ["who", "go"], "marta")
	print("INFO Marta: ", m.get("took", []), " ", m.get("why", ""))
	p.v.session.surfaces.credit_coin(0, 200)
	p.v.session.purse.reconcile(0)
	if _clock() < 16 * 60:
		await _put_on(16 * 60)
	var ids := await _ask()
	_ok("NH1", ids.has("wait_hour") and ids.has("wait_dusk") and not (ids.has("sleep") and _may_sleep()), "by day he may wait, and no bed is let", [_said_clock(), ids])
	var dusk := [-1]
	var sees := func() -> void:
		if dusk[0] < 0 and _clock() >= 17 * 60 + 30:
			dusk[0] = _clock()
	process_frame.connect(sees)
	await _row("wait_dusk")
	await _until("dusk", func() -> bool: return dusk[0] >= 0, 30.0)
	process_frame.disconnect(sees)
	_ok("NH1", dusk[0] in [18 * 60, 18 * 60 + 1], "the common room until dusk", [dusk[0], _said_clock()])
	await p.close_all()
	await _put_on(19 * 60)
	await _sleeps("NH2", "19:00")
	_ok("NH3", await _down_and_out(), "down the stair and out at the door by W", [p.v.player_actor.global_position, _said_clock()])
	ids = await _ask()
	_ok("NH3", not ids.is_empty() and not (ids.has("sleep") and _may_sleep()), "the same morning no second night is let", ids)
	await p.close_all()
	for late: Array in [["NH4", 23 * 60 + 45, "23:45"], ["NH5", 60, "01:00"]]:
		await _down_and_out()
		await _put_on(int(late[1]))
		var she := p.v.ai_director.residents.agent("marta_quillfeather") as ValleyResidents.Agent
		print("INFO %s, Marta is %s" % [_said_clock(), "about" if she != null and she.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] else "abed"])
		await _sleeps(String(late[0]), String(late[2]))
	_hurt()
	_ok("NH6", not _well(), "planted: without the night he is not mended", p.v.player_actor.vitals.hp)
	print("NIGHT IN THE HALL: %d/%d passed" % [_n - _fails, _n])
	OS.remove_logger(p.trap)
	await p.finish()
	quit(1 if _fails > 0 else 0)
