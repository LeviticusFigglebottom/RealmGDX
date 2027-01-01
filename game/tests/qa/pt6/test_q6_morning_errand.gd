extends SceneTree
## QA AUDIT_6: the first morning, seed 1. Marta wakes him at seven with "Buy at the market, and read the notice board"; the
## banner on the compass leads him to the NEAREST stall, kept or not: shuttered until half past seven, then without a keeper.
## By keys (pq_day.gd) the errand cost him from 07:03 to 07:55 and 08:03, five and four shut stalls, in two plays of two.
##   QE1  while the stalls are shuttered the banner does not stand at one (the board is part of the same errand)
##   QE2  once they open: while ANY stall is kept, the one under the banner is, each quarter hour until ten
##   QE3  the control: at some of those hours a stall IS kept, so the banner had somewhere better to point
##   QE4  the mark does not hop from stall to stall as he walks past them (test_first_morning FM3 until 31 December)
## RED on pc-playtest3 b39e1a4d5; planted (`-- --planted`): the old rule again. The cure: quest_goal.gd `_stall` takes the nearest stall that is kept now, else the board.
##   godot --headless --path game --script res://tests/qa/pt6/test_q6_morning_errand.gd
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const GoalT := preload("res://quests/quest_goal.gd")
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	GoalT.planted_nearest = OS.get_cmdline_user_args().has("--planted")
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, d: Variant = "") -> void:
	fails += int(not ok)
	print("%s %s %s -- %s" % ["PASS" if ok else "FAIL", id, what, str(d).left(700)])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("q6_errand")
	DirAccess.make_dir_recursive_absolute(tmp)
	var la := FD.make_launcher(self, tmp, "q6")
	await _frames(3)
	FD.wizard_journey(la, "old_empire", 1, 0, "market_craft")
	await _frames(4)
	var v := la.active_world as LivingValley
	var ori := ValleyOrientation.of(v)
	if ori.line().offer_pending(0):
		ori.choose("begin")
	v.world.teleport_player(v.player_actor, (FlagonDoor.of(v).entry()["outside"] as Vector3) + Vector3(0, 0.1, 0))
	await _frames(40)
	for _k in 3:
		ValleyOrientation.sleep_until_morning(v)
		await _frames(30)
		if v.atmosphere_rig.get_hour() > 5.5 and v.atmosphere_rig.get_hour() < 12.0:
			break
	# an errand of the board that wants something bought: since 31 December the first line has none of its own
	var book: ValleyErrands = v.session.quest_board.errand_book()
	var mine := ""
	for r: Dictionary in book.rows():
		if String((r.get("goal", {}) as Dictionary).get("kind", "bring")) == "bring" and not r.has("ways"):
			book.accept(0, String(r["id"]))
			if not v.session.quest_log.get_entry(0, ValleyErrands.quest_id_of(String(r["id"]))).is_empty() and not book.goal_met(0, String(r["id"])):
				mine = String(r["id"])
				break
	v.session.quest_log.pin_quest(0, ValleyErrands.quest_id_of(mine))
	await _frames(90)
	if mine == "":
		_ok("QE0", false, "an errand to buy something is his", v.atmosphere_rig.get_hour())
		quit(1)
		return
	var shut: Array = []
	var empty: Array = []
	var some_kept := 0
	var looks := 0
	var places: Object = v.deeds_presenter._residents().get(&"places")
	while v.atmosphere_rig.get_hour() < 10.0:
		var g: Dictionary = GoalT.goal(v, 0)
		var at: Vector3 = g.get("pos", Vector3.INF)
		var h: float = v.atmosphere_rig.get_hour()
		var fronts: Array = []
		for i in int(places.call(&"anchor_count", "market", "stall_front")):
			var f: Vector2 = places.call(&"anchor", "market", "stall_front", i)
			fronts.append(Vector3(f.x, at.y, f.y))
		var on_stall: bool = fronts.any(func(f: Vector3) -> bool: return Vector2(f.x - at.x, f.z - at.z).length() < 1.0)
		var clock := "%02d:%02d" % [int(h), int(h * 60.0) % 60]
		if on_stall and h < 7.45:
			shut.append(clock)
		if h >= 7.55:
			looks += 1
			var kept: bool = fronts.any(func(f: Vector3) -> bool: return int(v.deeds_presenter._stall_keeper_near(f)) != 0)
			some_kept += int(kept)
			if kept and on_stall and int(v.deeds_presenter._stall_keeper_near(at)) == 0:
				empty.append(clock)
		ValleyOrientation.pass_minutes(v, 15)
		await _frames(400)                          # the keepers walk to their stalls
	var marks := {}
	var places2: Object = v.deeds_presenter._residents().get(&"places")
	for i in int(places2.call(&"anchor_count", "market", "stall_front")):
		var f: Vector2 = places2.call(&"anchor", "market", "stall_front", i)
		v.world.teleport_player(v.player_actor, Vector3(f.x, v.world.ground_y_at(f.x, f.y) + 0.1, f.y))
		await _frames(3)
		var gp: Vector3 = GoalT.goal(v, 0).get("pos", Vector3.INF)
		marks[Vector2(gp.x, gp.z).round()] = true
	_ok("QE4", marks.size() == 1, "one mark all along the row: it does not hop as he walks past", marks.keys())
	_ok("QE1", shut.is_empty(), "no banner over a shuttered stall", "stood there at %s" % str(shut))
	_ok("QE2", empty.is_empty(), "the stall under the banner is kept", "empty while another was kept at %s; %d looks" % [str(empty), looks])
	_ok("QE3", some_kept > 0, "some stall is kept at those hours", "%d of %d" % [some_kept, looks])
	la.queue_free()
	await _frames(4)
	print("Q6 MORNING ERRAND: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(1 if fails > 0 else 0)
