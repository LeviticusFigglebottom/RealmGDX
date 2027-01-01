extends "res://tests/playtest3/test_first_evening_old_room.gd"
## Lane N: the bounty post in the Flagon's hall by keys, from New Journey (QA AUDIT_13, row 2).
##   HK1  E at the post opens it; the row of the first bill names a job of the town's own board
##   HK2  its button: the job is his; out by the door it stands in the journey's journal, and the town's board shows it as taken
##   HK3  F5 and F9 in the valley: it stands there still
## Planted: N_HALL_PLANT=own_bill (the post has a job of its own, as it did): HK1, HK2 red
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_hall_keys.gd

const ActsT := preload("res://scenes/inn/inn_hearth_activities.gd")


func _go() -> void:
	ActsT.planted = OS.get_environment("N_HALL_PLANT")
	p = QP.new(self, "n_hall_%d" % OS.get_process_id())
	var ok: bool = await p.boot_clicks("", 1)
	if not ok or not await _enter():
		_ok("HK0", false, "New Journey, and in at the Flagon's door")
		await _bye()
		return
	await _post()
	await _bye()


func _bye() -> void:
	ActsT.planted = ""
	print("%d of %d rows failed" % [_fails, _n])
	quit(1 if _fails > 0 else 0)


func _post() -> void:
	var acts := inn.get(&"hearth_activities") as ActsT
	var at: Vector3 = acts.get_station_positions()["inn_bounty_post"]
	var how := await _walk(at, 1.6)
	print("INFO to the post: %s; it offers %s" % [how, str(inn.call(&"interaction")).left(160)])
	await _key(KEY_E)
	await _frames(12)
	var s: ValleySession = inn.call(&"journey_session")
	var board := s.quest_board.notices(0)
	var hang := acts.bills(0)
	var bill: Dictionary = hang[0] if not hang.is_empty() else {}
	var qid := String(bill.get("quest_id", ""))
	var said := acts.get_action_button(1).text
	_ok("HK1", acts.is_activity_open() and acts.active_station_id() == "inn_bounty_post" and board.any(func(r: Dictionary) -> bool: return String(r["quest_id"]) == qid) and said.contains(String(bill.get("title", "?"))),
		"E at the post opens it, and its row names a job of the town's board", said)
	acts.get_action_button(0).pressed.emit()
	await _frames(6)
	print("INFO he reads: %s" % String(acts.get_last_receipt().get("detail", "")).replace("\n", " / "))
	acts.get_action_button(1).pressed.emit()
	await _frames(6)
	print("INFO he takes it: %s" % String(acts.get_last_receipt().get("detail", "")))
	await _key(KEY_ESCAPE)
	await _frames(10)
	var v := await _leave()
	var e: Dictionary = v.session.quest_log.get_entry(0, qid)
	_ok("HK2", String(e.get("status", "")) == "active" and v.session.quest_board.notices(0).any(func(r: Dictionary) -> bool: return String(r["quest_id"]) == qid and bool(r["accepted"])),
		"out by the door: it is in the journey's journal, and the board shows it as taken", "%s: %s" % [e.get("title", ""), e.get("objective", "")])
	await _key(KEY_F5)
	await _frames(150)
	await _key(KEY_F9)
	await _frames(400)
	for _i in 6000:
		await physics_frame
		var w: Node = _launcher().active_world
		if w is LivingValley and (w as LivingValley).session != null and not (w as LivingValley).world.is_held((w as LivingValley).player_actor):
			v = w
			break
	_ok("HK3", String(v.session.quest_log.get_entry(0, qid).get("status", "")) == "active", "after F5 and F9 it stands there still", v.session.quest_log.get_entry(0, qid).get("title", ""))
