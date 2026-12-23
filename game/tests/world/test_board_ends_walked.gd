extends SceneTree
## A matter from the notice board ended on foot, by the interact key and the cards (docs/cloud/mq/ENDS.md; the rules over many
## seeds are test_board_ends.gd). New Journey, old_empire seed 11, the country closed:
##   BW1  every place where somebody may wait is clear, level ground
##   BW2  a feud taken by the board's card: nobody waits before it is taken; both are heard, they shake hands, "completed", paid
##   BW3  a save in the middle of it keeps who was heard and where they wait
##   BW4  a band's camp: the fight with their leader ends the threat
##   BW5  the town's own work: taken and handed in by the board's card
##   godot --headless --path game --script res://tests/world/test_board_ends_walked.gd      (about a minute)

const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0
var _checks := 0
var v: LivingValley


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await _run()
	print("BOARD ENDS WALKED: %d/%d passed" % [_checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _run() -> void:
	var j := await LJ.begin(self, "boardends", "old_empire", 11)
	if not bool(j.ok):
		_ok("BW1", false, "New Journey", j.error)
		return
	v = j.v
	await _frames(20)
	_ground()
	var bd: ValleyQuestBoard = v.session.quest_board
	v.living_clock.advance_minutes(posmod(11 * 60 - int(v.session.chronicle.call(&"get_tick")), 1440))     # the stalls are open
	v.living_clock.flush_jobs()
	await _frames(3)
	bd.density.director_bypass = true
	await _feud(bd)
	bd = v.session.quest_board
	bd.density.director_bypass = true
	await _camp(bd)
	await _town(bd)
	await LJ.finish(self, j)


func _ground() -> void:
	var bad: Array = []
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 1.4, 1.6)
	var n := 0
	var anchors: Dictionary = BoardEnds.cfg()["anchors"]
	for g: String in anchors:
		for a: Dictionary in anchors[g]:
			n += 1
			var x := float(a["at"][0])
			var z := float(a["at"][1])
			var y := float(v.world.landscape.ground_y_at(x, z))
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = box
			q.transform = Transform3D(Basis.IDENTITY, Vector3(x, y + 1.2, z))
			var hit := v.get_world_3d().direct_space_state.intersect_shape(q, 3).filter(func(h: Dictionary) -> bool: return not h["collider"] is CharacterBody3D)
			var step := 0.0
			for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				step = maxf(step, absf(float(v.world.landscape.ground_y_at(x + o.x, z + o.y)) - y))
			if not hit.is_empty() or step > 0.5:
				bad.append([a["name"], hit.map(func(h: Dictionary) -> String: return str(h["collider"])), step])
	_ok("BW1", bad.is_empty() and n >= 14, "%d places to meet somebody are clear and level" % n, bad)


## Takes the newest quest of `kind` in this town from the board, by its card.
func _take(bd: ValleyQuestBoard, kind: String) -> String:
	var qid := String((bd.density.try_spawn_situation(kind, v.session.active_settlement_id).get("quest", {}) as Dictionary).get("quest_id", ""))
	var before := (ValleyLife.of(v).provider("board_ends") as ValleyBoardEnds).spots(v).size()
	v.deeds_presenter.open_board()
	await _frames(2)
	var took := LJ.press_card(v, "accept:" + qid)
	await _frames(2)
	v.deeds_presenter.close_card()
	await _frames(2)
	return qid if took and before == 0 else ""


## Walks to a stop, presses the interact key and one button. "" when it went well, else what was wrong.
func _meet(bd: ValleyQuestBoard, qid: String, stop: String, choice: String) -> String:
	for m: Dictionary in bd.ends_book().open(0):
		for st: Dictionary in m["stops"]:
			if String(m["qid"]) != qid or String(st["id"]) != stop:
				continue
			var at: Vector3 = st["pos"]
			await LJ.walk_to(self, v, at + Vector3(1.3, 0, 0), 0.0)
			LJ.face(v, at)
			await _frames(3)
			var t := v.interact_target()
			if String(t.get("provider", "")) != "board_ends" or not LJ.prompt(v).contains(String(st["prompt"])):
				return "%s: the key would use %s (%s)" % [stop, t.get("id", "nothing"), LJ.prompt(v)]
			await LJ.press(self, v, &"interact")
			await _frames(2)
			if not LJ.press_card(v, choice):
				return "%s: no button %s among %s" % [stop, choice, LJ.card_ids(v)]
			await _frames(2)
			LJ.press_card(v, "close")
			await _frames(2)
			return ""
	return "%s: nobody waits" % stop


func _feud(bd: ValleyQuestBoard) -> void:
	var s := v.session
	var had := s.surfaces.coin_of(0)
	var qid := await _take(bd, "feud")
	var first := bd.ends_book().open(0)
	var early: bool = first.size() == 1 and (first[0]["stops"] as Array).map(func(x: Dictionary) -> String: return x["id"]) == ["a", "b"]
	var w1: String = await _meet(bd, qid, "a", "hear")

	var sv: Variant = v.action_quick_save(true)
	var ids := func() -> Array: return v.session.quest_board.ends_book().open(0).map(func(m: Dictionary) -> Array: return (m["stops"] as Array).map(func(x: Dictionary) -> Array: return [x["id"], x["pos"], x["prompt"]]))
	var was: Array = ids.call()
	var asked := bd.errand_book().town_rows().duplicate(true)
	bd.ends_state = {}
	bd.town_work = {}
	var ld: Variant = v.action_quick_load(true)
	await _frames(10)
	s = v.session
	bd = s.quest_board
	bd.roads_shut = true
	_ok("BW3", was.size() == 1 and (was[0] as Array).size() == 1 and ids.call() == was and bd.errand_book().town_rows() == asked,
		"a save keeps who was heard and what the town asks for", [sv, ld, was, ids.call()])
	await _frames(5)

	var w2: String = await _meet(bd, qid, "b", "hear")
	var w3: String = await _meet(bd, qid, "peace", "peace")
	var e := s.quest_log.get_entry(0, qid)
	_ok("BW2", qid != "" and early and w1 + w2 + w3 == "" and String(e.get("status", "")) == "completed" and s.surfaces.coin_of(0) > had and bd.ends_book().open(0).is_empty(),
		"a feud is heard on both sides and ended by a handshake", [e.get("title", ""), e.get("objective", ""), w1, w2, w3, e.get("status", ""), s.surfaces.coin_of(0) - had])


func _camp(bd: ValleyQuestBoard) -> void:
	v.session.deeds.bandit_slain(0, ValleyDeeds.CAPTAIN_KEY, Vector3(-42, 0, 172))      # setup: the crag's own captain is dead
	var qid := ""
	for tries in 6:                                      # wolves and goblins are other matters
		qid = await _take(bd, "threat")
		if bd.ends_book().open(0).any(func(m: Dictionary) -> bool: return m["mode"] == "camp"):
			break
		bd.ends_state.clear()
	var w := await _meet(bd, qid, "camp", "fight")
	var ml := ValleyLife.of(v).provider("board_ends") as ValleyBoardEnds
	var fid := ml.fight_id()
	var swings := 0
	for _k in 80:
		if ml.fight_id() == "":
			break
		var st: Dictionary = v.combat_encounters.get_target_status(fid)
		if not st.is_empty() and bool(st.get("alive", true)):
			var cp: Vector3 = st["pos"]
			var me := v.player_actor.global_position
			var to := Vector3(cp.x - me.x, 0.0, cp.z - me.z)
			if to.length() > 1.6:
				LJ.stand(v, cp - to.normalized() * 1.3, cp)
			LJ.face(v, cp)
			v.action_perform_melee_swing(false)
			swings += 1
		await _frames(24)
	print("  their leader: ", v.combat_encounters.get_target_status(fid))
	_ok("BW4", w == "" and fid != "" and swings > 1 and String(v.session.quest_log.get_entry(0, qid).get("status", "")) == "completed", "the leader of the band falls and the threat is over",
		[w, swings, v.session.quest_log.get_entry(0, qid).get("outcome_note", "")])


func _town(bd: ValleyQuestBoard) -> void:
	var s := v.session
	var row := {}
	for r: Dictionary in bd.errand_book().town_rows():
		row = r
	var qid := ValleyErrands.quest_id_of(String(row["id"]))
	bd.accept(0, qid)                                    # the card may be full of the world's own work today (BE1 asks for the town's)
	var good := StringName(String(row["goal"]["good"]))
	for i in int(row["goal"]["count"]):
		v.deeds_presenter.buy_good(good)
	v.deeds_presenter.open_board()
	await _frames(2)
	var ids := LJ.card_ids(v)
	var handed := LJ.press_card(v, "turn_in:" + qid)
	await _frames(2)
	v.deeds_presenter.close_card()
	_ok("BW5", handed and String(s.quest_log.get_entry(0, qid).get("status", "")) == "completed", "what the town asked for is handed in at the board", [row["title"], ids])
