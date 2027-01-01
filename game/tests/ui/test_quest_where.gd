extends SceneTree
## Every quest the journal can hold in the walked valley says where its present step is, so that the compass can point there;
## one with no place now says why (lead, 23 December). The true places are read off the things themselves: the bodies of the
## town's people, the cards' own spots, the granary, the checkpoint.
##   QW1  the ten residents' errands: the one to ask on the way, then whoever it can be ended with
##   QW2  the work one person gives: word to its hearer, goods to a stall, and back to the giver, in the mark and on the line
##   QW3  every kind of plea, before each goal of its scene: the one named by its words, where that one stands
##   QW4  grain: the home town's to the granary; another town's to a stall and then to the granary, a line and a mark each, the roads open or
##        shut, and when its days are over the card says so in words; planted: no mark, and the Chronicle's own line
##   QW5  the shift promised to the watch: the checkpoint
##   QW6  every stage of the seven great lines meets at a place that has a point; a line that waits says so
##   QW7  the gate: day and night, every entry above has a place or a reason. Planted: a kind nobody knows is caught
##   QW9  whoever is at home is marked by their own door, and the goal line says they are in; planted: as it was, no mark
##   QW10 the line and the mark speak of the same thing (S32): the caller of his past has given him something to do, and the mark goes
##        there although an errand is pinned; he follows the errand by hand, and both speak of that. Planted: the mark went on to the errand
##   QW11 the town's own work: the line says what to buy and where, then where to hand it in; the mark goes to a stall that sells it,
##        and what no kept stall deals in is behind one counter. Planted: any stall, the notice's own sentence, and not to be had
##   QW12 a step before a kept counter the key trades; planted: a bare board
##   QW13 the line of a resident's errand says where that is now, what he is to do there, and with whom, by their full name; the journal keeps why it
##        was asked. Planted, the sentence alone, with a first name in it
##   QW14 the board's notice of every kind of plea names whoever asks, no inn or door that is not here, and no word of the builders'; the
##        journal keeps the same words. Planted, the Chronicle's own notice
##   QW15 the one record of a task holds what, for whom, why and how big for the kinds that are not on the board (test_task_record has those)
##   QW16 whoever he was sent to has the row of it first, whatever other lanes put above it and whatever else this one wants of him;
##        planted: the last one who added a row stood first (QA AUDIT_14, point 7)
##   QW17 whoever he was sent to has the key though a shop's door stands behind them in the same line (HO6); planted: the door has it
##   QW8  planted: the old rule (whoever gave it) fails QW1 to QW3
##   godot --headless --path game --script res://tests/ui/test_quest_where.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Goal := preload("res://quests/quest_goal.gd")
const Where := preload("res://quests/quest_where.gd")

const Record := preload("res://tests/errands/test_task_record.gd")
var u: Object
var v: LivingValley
var mute: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _boot() -> void:
	var tmp := OS.get_user_data_dir().path_join("quest_where")
	for d: String in ["saves", "prefs"]:
		DirAccess.make_dir_recursive_absolute(tmp.path_join(d))
	var la := (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
	la.parse_cli_on_ready = false
	la.auto_quit_on_exit = false
	la.enable_menu_backdrop = false
	la.saves_root = tmp.path_join("saves")
	la.prefs_dir = tmp.path_join("prefs")
	root.add_child(la)
	await _frames(3)
	la.menu_node.ensure_initialized()
	la.menu_node.set_world_seed(9)
	la.menu_node.select_experience("sandbox")
	la.menu_node.prepare_spawn_picker()
	la.menu_node.launch_new_world()
	await _frames(20)
	for _i in 30:
		await physics_frame
	v = la.active_world as LivingValley
	if v != null:
		ValleyOrientation.of(v).choose("skip")           # the first evening's own matter holds villages and errands back (OrientationLine.holds): he goes his own way
		await _frames(240)                                # the villages post their first notice


func _agent(key: String) -> ValleyResidents.Agent:
	return (v.ai_director.residents as ValleyResidents).agent(key)


func _entry(qid: String) -> Dictionary:
	return v.session.quest_log.get_entry(0, qid)


## Asks the resolver, and notes who has neither a place nor a reason.
func _at(qid: String) -> Vector3:
	var e := _entry(qid)
	var p := Goal.place(v, 0, e)
	if p.is_empty() and Where.why_none(v, 0, e) == "":
		mute.append(qid)
	return p.get("pos", Vector3.INF)


## Is `p` one of these people, or is none of them to be met and the resolver says so?
func _is_one_of(qid: String, p: Vector3, keys: Array) -> bool:
	var out := keys.filter(func(k: String) -> bool: return _agent(k) != null and not (_agent(k).phase in [ValleyResidents.PH_AWAY, ValleyResidents.PH_INDOORS]))
	if out.is_empty():
		var home := keys.filter(func(k: String) -> bool: return _agent(k) != null and _agent(k).phase == ValleyResidents.PH_INDOORS)
		if home.is_empty() or Where.planted_no_door:
			return p == Vector3.INF and Where.why_none(v, 0, _entry(qid)) == "away"
		return Where.why_none(v, 0, _entry(qid)) == "indoors" and home.any(func(k: String) -> bool: return _agent(k).pos.distance_to(p) < 0.01)
	return out.any(func(k: String) -> bool: return _agent(k).pos.distance_to(p) < 0.01)


func _errands(book: ValleyErrands) -> Array:
	var wrong: Array = []
	for r: Dictionary in book.asked_rows():
		var id := String(r["id"])
		var qid := ValleyErrands.quest_id_of(id)
		if not book.take_asked(0, id):
			wrong.append([id, "not taken"])
			continue
		if r.has("step"):
			if not _is_one_of(qid, _at(qid), [String(r["step"]["at"])]):
				wrong.append([id, "step"])
			book.asked_state(0, id)["step"] = true
		if not _is_one_of(qid, _at(qid), (r["ways"] as Array).map(func(w: Dictionary) -> String: return String(w["at"]))):
			wrong.append([id, "end"])
	return wrong


## QW13: every errand of a resident, step by step, as the sky says it: [what is wrong], and the lines for whoever reads the log.
func _said(book: ValleyErrands) -> Array:
	var wrong: Array = []
	var met := 0
	var spots: Array = ((ThemeData.table(Where.SPOTS_REL) as Dictionary)["zones"] as Dictionary).values().map(func(z: String) -> String: return z.left(1).to_upper() + z.substr(1))
	for r: Dictionary in book.asked_rows():
		var id := String(r["id"])
		var qid := ValleyErrands.quest_id_of(id)
		book.take_asked(0, id)
		if not str(_entry(qid)["notes"]).contains(book.named(String(r["ask"])).get_slice(". ", 0).trim_prefix("\"").left(20)):
			wrong.append([id, "the journal does not keep why", _entry(qid)["notes"]])
		for done: bool in ([false, true] if r.has("step") else [true]):
			book.asked_state(0, id)["step"] = done
			var at: Array = [String(r["step"]["at"])] if not done else (r["ways"] as Array).map(func(w: Dictionary) -> String: return String(w["at"]))
			var task := book.named(String(r["step"]["objective"] if done and r.has("step") else r["objective"]))
			var line: String = Where.said(v, 0, id, task)
			var who: Array = at.map(func(k: String) -> String: return _agent(k).speaker if _agent(k).phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] else "").filter(func(n: String) -> bool: return n != "")
			if who.is_empty():
				continue                                 # at home: the line says from when they are out (QW12)
			met += 1
			print("     ", line)
			var spot: String = line.get_slice(": ", 0)
			if not who.any(func(n: String) -> bool: return line.contains(n)) or not (spot in spots) or not line.get_slice(": ", 1).begins_with(task.get_slice(" ", 0).to_lower()):
				wrong.append([id, line])
	Where.planted_no_spot = true
	var bare: String = Where.said(v, 0, "the_whistle", "Get it back.")
	Where.planted_no_spot = false
	if met < 5 or bare != "Get it back.":
		wrong.append(["only", met, bare])
	return wrong


## Who has the key, when he looks at somebody who stands right before a shop's door: the one he was sent to; the same with the fault planted; another.
func _before_the_shop(book: ValleyErrands) -> Array:
	book.take_asked(0, "the_whistle")
	v.session.quest_log.pin_quest(0, ValleyErrands.quest_id_of("the_whistle"))
	var key := String(Goal.sent_to(v, 0)[0]) if not Goal.sent_to(v, 0).is_empty() else ""
	var out: Array = []
	for c: Array in [[key, false], [key, true], ["nobody_in_particular", false]]:
		Goal.planted_as_anybody = c[1]
		var got := InteractPick.choose([{"id": "talk", "pos": Vector3(0, 0, 1.4), "reach": 2.6, "fixed": false, "bias_deg": Goal.sent_deg(v, 0, String(c[0]))},
			{"id": "shop", "pos": Vector3(0, 0, 2.0), "reach": INF, "fixed": true}], Vector3.ZERO, Vector3(0, 0, 1))
		out.append(String(got.get("id", "")))
	Goal.planted_as_anybody = false
	return out


## The first row of a page with more matters than it has room for, one of them (the last) what he was sent for: [with the rule, planted].
func _on_the_page() -> Array:
	var talk := ValleyTalk.of(v)
	talk.talk_to(talk._person_for({"key": "orin_forge"}))
	var out: Array = []
	for planted: String in ["", "sent"]:
		TalkMenu.planted = planted
		var menu: Array = [{"id": "hamlet:do:hamlet_1:shear", "label": "Shear them all"}, {"id": "hamlet:errand:e1", "label": "Give the letter"}, {"id": "hook:ask", "label": "Ask for work"},
			{"id": "hamlet:ask:hamlet_2", "label": "Ask about the cart", "sent": true, "anew": true}, {"id": "farewell", "label": "Farewell"}]
		var tm := TalkMenu.new()
		tm._mark_asked(talk.menu_ctx(), "hamlet:ask:hamlet_2", TalkMenu.rule("hamlet:ask:hamlet_2"))      # asked this morning; since then he has been out to the cut
		var rows: Array = tm._rows(talk.menu_ctx(), {"view": "first", "offers": menu, "kinds": ["greet"], "skip": 0}, menu)
		out.append(String(rows[0]["id"]))
	TalkMenu.planted = ""
	talk.close()
	return out


## QW16: [what is wrong, what is wrong with the fault planted]. Two errands in hand that the same talk could hold, each followed in its turn,
## and a village's matter with another's question above it.
func _came_for(book: ValleyErrands) -> Array:
	var ql := v.session.quest_log
	var foreign := {"id": "below:ask", "label": "Ask about the hill"}
	var cases: Array = []                            # [quest, the menu as the lanes leave it, with what his own rows begin]
	for id: String in ["the_whistle", "the_slate"]:
		book.take_asked(0, id)
		var r := book.row(id)
		var key := String(r["step"]["at"] if r.has("step") else r["ways"][0]["at"])
		var other := {"id": "errand:say:another:way", "label": "Another errand"}
		cases.append([ValleyErrands.quest_id_of(id), [foreign, other] + ValleyErrandTalk._rows(book, 0, key, [{"id": "farewell", "label": "Farewell"}], "").map(func(x: Dictionary) -> Dictionary: return x.duplicate()), "errand:say:" + id])
	for n: Dictionary in ValleyHamlets.notices(v.session, 0):
		var qid := String(n["quest_id"])
		var run := HamletBook.of(v.session).run_by_quest(0, qid)
		if run.is_empty() or not bool(ValleyHamlets.accept(v.session, 0, qid)["ok"]):
			continue
		var hid := String(run["hid"])
		cases.append([qid, [{"id": "hamlet:ask:elsewhere", "label": "Ask about another"}, foreign, {"id": ValleyHamlets.ASK + hid, "label": "Ask"}, {"id": "farewell", "label": "Farewell"}], ValleyHamlets.ASK + hid])
		break
	var out: Array = [[], []]
	for c: Array in cases:
		ql.pin_quest(0, String(c[0]))
		for planted: int in 2:
			Goal.planted_any_row = planted == 1
			var menu: Array = Goal.sent_first(v, 0, (c[1] as Array).duplicate(true))
			if not String(menu[0]["id"]).begins_with(String(c[2])) or not bool(menu[0].get("sent", false)) or menu.size() != (c[1] as Array).size() or String(menu.back()["id"]) != "farewell":
				(out[planted] as Array).append([c[0], String(Goal.tracked(v, 0).get("quest_id", "")), menu.map(func(m: Dictionary) -> String: return String(m["id"]))])
	Goal.planted_any_row = false
	return out + [cases.size()]


## QW14: of every kind of plea, as the board has it and as the journal keeps it.
func _notices() -> Array:
	var wrong: Array = []
	var home := AwayTown.home_of(v.session)
	var book := PleaBook.of(v.session)
	var bd := v.session.quest_board
	for scene: String in (PleaBook.data()["kinds"] as Dictionary):
		var qid := "t_told_" + scene
		var q := _quest(qid, scene.trim_suffix("_wolves"), home)
		q["surfaces"]["notice"] = "Bring word to the Crooked Lantern."
		var run := book.begin(0, q, {"seed": 9, "day": 1, "names": {"giver": "Ada", "s0": "Bela", "s1": "Cass"}, "place": "Belorgard", "item": "a tin ring", "good": "grain"})
		if run.is_empty():
			wrong.append([scene, "no run"])
			continue
		v.session.quest_log.accept_quest(0, q, int(v.session.chronicle.call(&"get_tick")))
		bd._journal_words(0, q)
		var told := String(bd._with_way(bd._notice(q, "m5", false, home), 0, q)["offer"])
		var asks := String(run["people"][String((PleaBook.run_def(run)["first"] as Array)[0])]["name"])
		PleaBook.planted_old_notice = true
		var old := String(bd._with_way(bd._notice(q, "m5", false, home), 0, q)["offer"])
		PleaBook.planted_old_notice = false
		print("      ", told)
		if not told.contains(asks) or told.contains("Lantern") or told.contains("{") or not old.contains("Lantern") or _entry(qid)["notes"] != [told]:
			wrong.append([scene, asks, told, _entry(qid)["notes"], old])
	return wrong


## QW15: one of each kind that hangs on no board or is met in the country, taken: [what its record lacks, how many].
func _records(book: ValleyErrands) -> Array:
	var ql := v.session.quest_log
	book.take_asked(0, "the_whistle")
	book.accept(0, String(ValleyErrands.giver_doc()["errands"][0]["id"]))
	for n: Dictionary in ValleyHamlets.notices(v.session, 0):
		ValleyHamlets.accept(v.session, 0, String(n["quest_id"]))
	var e := StoryEngine.of(v.session)
	if e.run_of(0, "count").is_empty():
		e._begin_run(ValleyStories.snapshot(v.session), 0, "count", e.day)
	v.session.quest_board.accept(0, "story:count")
	(ValleyLife.of(v).provider("stories") as ValleyStories).sync(v)
	var bad: Array = []
	var kinds := {}
	for t: Dictionary in ql.tasks(0, int(v.session.chronicle.call(&"get_tick")) / 1440):
		var k := "story" if String(t["quest_id"]).begins_with("story:") else ("village" if String(t["quest_id"]).begins_with(HamletBook.QUEST) else String(t["quest_kind"]) + str(String(t["quest_id"]).contains("whistle")))
		if k.begins_with("orient"):
			continue
		kinds[k] = true
		print("     %s | %s | %s | scale %d | due %d | %s" % [t["aim"], t["who"], String(t["why"]).left(100), t["scale"], t["due"], t["if_late"]])
		if not Record.lacks(t).is_empty():
			bad.append([t["quest_id"], Record.lacks(t), t])
	e.leave(0, "count")
	return [bad, kinds.size()]


func _givers(book: ValleyErrands) -> Array:
	var wrong: Array = []
	var stalls: Array = []
	var pl: Object = (v.ai_director.residents as ValleyResidents).places
	for i in int(pl.call(&"anchor_count", "market", "stall_front")):
		stalls.append(pl.call(&"anchor", "market", "stall_front", i))
	stalls.append(Vector2(ValleyDeeds.NOTICE_BOARD_POS.x, ValleyDeeds.NOTICE_BOARD_POS.z))
	for r: Dictionary in ValleyErrands.giver_doc()["errands"]:
		var id := String(r["id"])
		var qid := ValleyErrands.quest_id_of(id)
		var g: Dictionary = r["goal"]
		if not bool(book.accept(0, id).get("ok", false)):
			wrong.append([id, "not taken"])
			continue
		var p := _at(qid)
		if g.has("tell"):
			if not _is_one_of(qid, p, [String(g["tell"])]):
				wrong.append([id, "hearer"])
			(v.session.quest_log.accepted_entry(0, qid)["notes"] as Array).append(String(r["told_note"]))
		else:
			if not (p == Vector3.INF and Where.why_none(v, 0, _entry(qid)) == "shut") and not stalls.any(func(s: Vector2) -> bool: return s.distance_to(Vector2(p.x, p.z)) < 0.1):
				wrong.append([id, "stall", p])
			v.session.surfaces.credit_goods(0, StringName(String(g["good"])), int(g["count"]))
		if not book.line_now(0, id).contains(book._name_of(String(r["giver"]))):
			wrong.append([id, "the line does not say back to whom", book.line_now(0, id)])
		if not _is_one_of(qid, _at(qid), [String(r["giver"])]):
			wrong.append([id, "back to the giver"])
		if not g.has("tell"):
			v.session.surfaces.credit_goods(0, StringName(String(g["good"])), -int(g["count"]))
	return wrong


## The line as the HUD asks for it.
func _line() -> String:
	return ValleyFirstHour.of(v).goal()


func _a_word() -> void:
	var book := v.session.quest_board.errand_book()
	var ql := v.session.quest_log
	ValleyOrientation.of(v).choose("skip")
	book.take_asked(0, "the_slate")
	ql.pin_quest(0, ValleyErrands.quest_id_of("the_slate"))
	var parts: Dictionary = TownLifeLog.of(v.session).slot(0)["parts"]
	var was: Variant = parts.get(TownKin.PART)
	parts[TownKin.PART] = {"v": 1, "kind": "mentor", "world": "hungry", "name": "Edyth Barrow", "caller": "Edyth Barrow", "pid": "0", "key": "edyth_barrow", "role": "priest", "op": 20,
		"sid": str(int(v.session.active_settlement_id)), "state": "taken", "step": 0, "start": 0, "day": 0, "quiet": 0}
	var at: Vector3 = TownDuty._spot(v, TownKin.open_step(TownKin.record(v)))
	var line := _line()
	var g := Goal.goal(v, 0)
	Goal.planted_wordless = true
	var old := Goal.goal(v, 0)
	Goal.planted_wordless = false
	ql.mark_entry(0, ValleyErrands.quest_id_of("the_slate"), Goal.BY_HAND, 1)
	var line2 := _line()
	var g2 := Goal.goal(v, 0)
	u.check(line.contains("granary") and at.is_finite() and Goal._flat2(g.get("pos", Vector3.INF), at) < 0.5 and not String(old.get("key", "")).begins_with("given"),
		"QW10 the caller's word: the line and the mark go to the same place; planted, the mark leads elsewhere", [line, g, at, old])
	u.check(line2.contains("slate") and String(g2.get("key", "")) == ValleyErrands.quest_id_of("the_slate"), "QW10 what he follows by hand goes before it, in both", [line2, g2])
	if was == null:
		parts.erase(TownKin.PART)
	else:
		parts[TownKin.PART] = was


func _town_work() -> void:
	var s := v.session
	var book := s.quest_board.errand_book()
	var dp := v.call(&"_deeds_presenter") as ValleyDeedsPresenter
	var board := s.price_board()
	var iron: Dictionary = (board.get("goods", []) as Array).filter(func(x: Dictionary) -> bool: return String(x["theme_id"]) == "iron")[0]
	var doc := ThemeData.table(ValleyErrands.TOWN_REL)
	var r := book._town_row(doc, (doc["work"] as Array).filter(func(w: Dictionary) -> bool: return String(w["good"]) == "iron")[0], iron, 1)
	r["until"] = 999999
	(s.quest_board.town_work.get_or_add("rows", []) as Array).append(r)
	var qid := ValleyErrands.quest_id_of(String(r["id"]))
	book.accept(0, String(r["id"]))
	s.quest_log.pin_quest(0, qid)
	var places := (v.ai_director.residents as ValleyResidents).places
	var keeper := _agent("maelis_coin")
	var out: Array = []
	for i: int in [3, 2]:                                   # timber and stone; then iron
		for a: ValleyResidents.Agent in (v.ai_director.residents as ValleyResidents).agents:
			a.activity = "stroll"
		var at := places.anchor("market", "stall_vendor", i)
		keeper.pos = places.ground(at)
		keeper.activity = "stall_front"
		keeper.phase = ValleyResidents.PH_AT
		v.remove_meta(&"goal_stalls_seen")
		v.remove_meta(&"goal_stall")
		var front := dp.stall_front_at(i, 0.0)
		out.append(Goal._flat2(_at(qid), front) < 0.1 and dp.goods_at(i).has("iron"))
		ValleyDeedsPresenter.planted_no_errand_goods = true
		out.append(dp.goods_at(i).has("iron"))
		out.append(_at(qid).is_finite())
		Goal.planted_any_goods = true
		out.append(_at(qid).is_finite())
		Goal.planted_any_goods = false
		ValleyDeedsPresenter.planted_no_errand_goods = false
		mute.clear()
	u.check(out == [true, false, false, true, true, true, true, true], "QW11 the mark goes to a counter that has it, and one has it whoever keeps the stalls; planted, a stall without", out)
	var buy := _line()
	ValleyErrands.planted_notice_line = true
	var old := _line()
	ValleyErrands.planted_notice_line = false
	s.surfaces.credit_goods(0, &"iron", int((r["goal"] as Dictionary)["count"]))
	var hand := _line()
	s.surfaces.credit_goods(0, &"iron", -int((r["goal"] as Dictionary)["count"]))
	u.check(buy.begins_with("Buy ") and buy.contains("stall") and hand.contains("notice board") and old.contains(" here ") and not old.contains("stall"),
		"QW11 the line says what to buy and where, then where to hand it in; planted, the notice's own sentence", [buy, hand, old])

	var front2 := dp.stall_front_at(2, 0.0)
	var vendor := places.anchor("market", "stall_vendor", 2)
	var off := (Vector2(front2.x, front2.z) - vendor).normalized() * 1.5
	var was := v.player_actor.global_position
	v.player_actor.global_position = places.ground(Vector2(front2.x, front2.z) + off)
	var ids := func() -> Array: return v._cands_people(v.player_actor.global_position, Vector3(-off.x, 0, -off.y)).map(func(c: Dictionary) -> String: return String(c["kind"])).filter(func(k: String) -> bool: return k.begins_with("deeds_stall"))
	var now: Array = ids.call()
	ValleyDeedsPresenter.planted_deaf_counter = true
	var then: Array = ids.call()
	ValleyDeedsPresenter.planted_deaf_counter = false
	v.player_actor.global_position = was
	u.check(now == ["deeds_stall"] and then == ["deeds_stall_shut"], "QW12 a step before a kept counter he can trade; planted, a bare board", [now, then])


func _quest(qid: String, kind: String, sid: int) -> Dictionary:
	return {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "situation", "situation_kind": kind, "settlement_id": sid,
		"giver_name": "Nobody Of Nowhere", "surfaces": {"title": qid, "objective": qid}, "clock": {"days_remaining": 9, "clock_kind": "standard"}}


func _pleas() -> Array:
	var wrong: Array = []
	var home := AwayTown.home_of(v.session)
	var book := PleaBook.of(v.session)
	var vp := ValleyLife.of(v).provider(ValleyPleas.NAME) as ValleyPleas
	var seen := 0
	for scene: String in (PleaBook.data()["kinds"] as Dictionary):
		var kind := scene.trim_suffix("_wolves")
		var qid := "t_plea_" + scene
		var q := _quest(qid, kind, home)
		var ctx := {"seed": 9, "day": 1, "names": {"giver": "Ada", "s0": "Bela", "s1": "Cass"}, "place": "Belorgard"}
		if scene.begins_with("wish_"):               # two of the town's own, as WishPleas.ctx brings them
			ctx.merge({"names": {"a": "Wendel Marsh", "b": "Ser Aldric"}, "firsts": {"a": "Wendel", "b": "Aldric"}, "ids": {"a": v.session.deeds.person_by_key("wendel_marsh"), "b": v.session.deeds.person_by_key("ser_aldric")},
				"keys": {"a": "wendel_marsh", "b": "ser_aldric"}, "variant": "ser_aldric", "third": "Marta"}, true)
		var run := book.begin(0, q, ctx)
		v.session.quest_log.accept_quest(0, q, int(v.session.chronicle.call(&"get_tick")))
		if run.is_empty():
			wrong.append([scene, "no run"])
			continue
		run["scene"] = scene
		run["state"] = "asked"
		for g: Dictionary in PleaBook.run_def(run)["goal"]:
			run["marks"] = (g.get("if", []) as Array).duplicate()
			var now := PleaBook.goal(run)
			if now.is_empty():
				continue                                 # not in this variant's cast
			seen += 1
			var t := vp.spot(v, run, String(now["who"]))
			var p := _at(qid)
			if not p.is_finite() or Vector2(p.x - t.x, p.z - t.z).length() > 0.05:
				wrong.append([scene, now["who"], p, t])
	if seen < 14:
		wrong.append(["only", seen])
	return wrong


func _go() -> void:
	u = U.new("quest_where")
	await _boot()
	u.check(v != null, "QW0 a journey stands in the valley")
	if v == null:
		quit(u.finish())
		return
	# The first evening's own matter holds every village back till it is let go (OrientationLine.holds; test_errands_walked EW0): he goes his
	# own way, and the next hours bring the notice QW15 asks for.
	ValleyOrientation.of(v).choose("skip")
	for _h in 24:
		await _frames(20)
		if not ValleyHamlets.notices(v.session, 0).is_empty():
			break
		ValleyOrientation.pass_minutes(v, 60)
	print("     on the board from the country: %d" % ValleyHamlets.notices(v.session, 0).size())
	v.ai_director.set_process(false)                     # nobody walks on between the question and the answer
	var s := v.session
	var book := s.quest_board.errand_book()
	var keep := s.quest_log.to_dict().duplicate(true)
	var villages := HamletBook.of(s).runs(0).duplicate(true)
	var clean := func() -> void:
		s.quest_log.from_dict(keep.duplicate(true))
		s.quest_board.asked_state = {}
		HamletBook.of(s).runs(0).clear()                # (the notice QW16 took down hangs there again for QW15)
		HamletBook.of(s).runs(0).merge(villages.duplicate(true))

	var w1 := _errands(book)
	u.check(book.asked_rows().size() == 10 and w1.is_empty(), "QW1 the ten residents' errands lead to who is next", w1)
	var w2 := _givers(book)
	u.check(w2.is_empty(), "QW2 the nine works one person gives: the hearer, the stall, the giver", w2)
	var w3 := _pleas()
	u.check(w3.is_empty(), "QW3 every plea leads to the one its words name", w3)

	clean.call()
	var w13 := _said(book)
	u.check(w13.is_empty(), "QW13 an errand's line says who that is and where they are; the journal why", w13)
	clean.call()
	var w14 := _notices()
	u.check(w14.is_empty(), "QW14 every plea's notice names whoever asks, and the journal keeps it", w14)
	clean.call()
	var w16 := _came_for(book)
	var on_page := _on_the_page()
	u.check(on_page[0] == "hamlet:ask:hamlet_2" and on_page[1] != on_page[0], "QW16b the page of the talk (TalkMenu) keeps it first, before whatever else is their matter; planted: it waits its turn", on_page)
	var w17 := _before_the_shop(book)
	u.check(w17 == ["talk", "shop", "shop"], "QW17 whoever he was sent to has the key though a shop door stands behind them in the same line; anybody else there has not; planted: the door has it", w17)
	u.check((w16[0] as Array).is_empty() and int(w16[2]) >= 3 and (w16[1] as Array).size() == int(w16[2]), "QW16 what he was sent for stands first in the talk (%d quests); planted: the row added last" % int(w16[2]), w16)
	clean.call()

	var w15 := _records(book)
	u.check(w15[0].is_empty() and int(w15[1]) >= 4, "QW15 the record of a task (PlayerQuestLog.tasks) says of an errand, one person's work, a village's matter and a story what, for whom, why and how big", w15)
	clean.call()

	var home := AwayTown.home_of(s)
	var barn := ValleyDeeds.GRANARY_POS
	s.quest_log.accept_quest(0, _quest("t_here", "shortage", home), 0)
	var h := _at("t_here")
	u.check(Vector2(h.x - barn.x, h.z - barn.z).length() < 0.1, "QW4 the home town's want of grain: its granary", h)
	var far: Dictionary = {}
	for k: String in ["t_far"]:
		far = _quest(k, "shortage", home + 1)
		far["good_theme_id"] = "grain"
		s.quest_director._quests[k] = far
		s.quest_log.accept_quest(0, far, 0)
	# Grain for another town (cloud W; QA, AUDIT_17: no mark while the roads are open, and three places in one line): step by step, the roads
	# open or shut.
	var shut := s.quest_board.roads_shut
	s.quest_log.pin_quest(0, "t_far")
	var keeper := _agent("maelis_coin")
	var places := (v.ai_director.residents as ValleyResidents).places
	var dp := v.deeds_presenter
	var grain_at := range(int(places.anchor_count("market", "stall_front"))).filter(func(i: int) -> bool: return dp.goods_at(i).has("grain"))
	keeper.pos = places.ground(places.anchor("market", "stall_vendor", int(grain_at[0]) if not grain_at.is_empty() else 0))
	keeper.activity = "stall_front"
	keeper.phase = ValleyResidents.PH_AT
	var seen: Array = []
	for closed: bool in [false, true]:
		s.quest_board.roads_shut = closed
		v.remove_meta(&"goal_stalls_seen")
		v.remove_meta(&"goal_stall")
		var had := s.deeds.pack_grain(0)
		s.deeds._pack_adjust(0, 0, -had, "", "")
		var buy_at := _at("t_far")
		var buy := _line()
		s.deeds._pack_adjust(0, 0, 3, "", "")
		var f := _at("t_far")
		var give := _line()
		s.deeds._pack_adjust(0, 0, -3 + had, "", "")
		seen.append([buy_at.is_finite() and Goal._flat2(buy_at, barn) > 5.0, buy, Vector2(f.x - barn.x, f.z - barn.z).length() < 0.1, give])
	u.check(seen.all(func(r: Array) -> bool: return r[0] and String(r[1]).begins_with("Buy grain at a market stall") and r[2] and String(r[3]).contains("carters at the tithe granary") and not String(r[3]).contains("market")),
		"QW4 another town's, the roads open or shut: a stall that sells grain, then the carters at the granary, one place a line", seen)
	s.quest_board.roads_shut = false
	Where.planted_one_step = true
	u.check(not _at("t_far").is_finite() and not _line().begins_with("Buy grain at a market stall"), "QW4 planted: as it was, no mark while the roads are open, and the notice's sentence", _line())
	Where.planted_one_step = false
	mute.clear()
	var director: GDScript = load("res://quests/quest_director.gd")
	var chain := ["Y80 M02 — Shortage failed in Elarthas"]
	director.planted_log_line = true
	var before: String = director._extract_cause_summary(chain, "failed", "shortage", "Elarthas")
	director.planted_log_line = false
	var late: String = director._extract_cause_summary(chain, "failed", "shortage", "Elarthas")
	u.check(late.contains("nobody had brought enough to Elarthas") and before.contains("failed"), "QW4 when the days are over he reads it in words; planted: the Chronicle's line", [late, before])
	s.quest_board.roads_shut = true
	s.quest_log.accept_quest(0, _quest("t_far_feud", "feud", home + 1), 0)
	u.check(not _at("t_far_feud").is_finite() and Where.why_none(v, 0, _entry("t_far_feud")) == "no_way", "QW4 a matter no road leads to has no mark, and it is said why")
	s.quest_board.roads_shut = shut
	(s.quest_director._quests as Dictionary).erase("t_far")

	var pr := ValleyRankVerbs.of(s).make_promise(0, 1, "Torwald Reed")
	var cp: Variant = ValleyGroundedProps.use_point_of(v, "road_patrol")
	u.check(bool(pr.get("ok", false)) and cp is Vector3 and _at(String(pr["quest_id"])).distance_to(cp) < 0.1, "QW5 the promised shift: the checkpoint", [pr, cp])

	var bad: Array = []
	for lid: String in StoryEngine.line_ids():
		for st: String in StoryEngine.line(lid)["stages"]:
			var at := String((StoryEngine.line(lid)["stages"][st] as Dictionary).get("at", ""))
			if at != "" and (not StoryEngine.anchors().has(at) or not ValleyStories.anchor_pos(at).is_finite() or ValleyStories.anchor_pos(at) == Vector3.ZERO):
				bad.append([lid, st, at])
	u.check(bad.is_empty(), "QW6 every meeting of the great lines has its point", bad)
	var se := StoryEngine.of(s)
	var lid0 := String(StoryEngine.line_ids()[0])
	se.runs(0)[lid0] = {"line": lid0, "state": "active", "stage": String(StoryEngine.line(lid0).get("start", (StoryEngine.line(lid0)["stages"] as Dictionary).keys()[0])), "cast": {}, "stage_day": se.day + 5, "clock_due": -1, "history": [], "notes": []}
	s.quest_log.accept_quest(0, _quest("story:" + lid0, "story", home), 0)
	u.check(not _at("story:" + lid0).is_finite() and Where.why_none(v, 0, _entry("story:" + lid0)) == "waits", "QW6 a line whose day has not come has no mark, and it is said why")
	se.runs(0).erase(lid0)

	# QW7: the same again by night
	u.check(mute.is_empty(), "QW7 by day nobody is without a place or a reason", mute)
	mute.clear()
	(v.ai_director.residents as ValleyResidents).agents.map(func(a: ValleyResidents.Agent) -> void: a.phase = ValleyResidents.PH_INDOORS)
	clean.call()
	var n1 := _errands(book)
	u.check(n1.is_empty() and mute.is_empty(), "QW7 with everybody at home, their errands say so", [n1, mute])
	clean.call()
	book.take_asked(0, "the_slate")
	s.quest_log.pin_quest(0, ValleyErrands.quest_id_of("the_slate"))
	var g := Goal.goal(v, 0)
	var says := Goal.sleeps(v, 0)
	Where.planted_no_door = true
	var old := Goal.goal(v, 0)
	Where.planted_no_door = false
	u.check(not g.is_empty() and not bool(g["person"]) and (g["pos"] as Vector3).distance_to(_agent("garren_pike").pos) < 0.01 and says.begins_with("Garren") and old.is_empty(),
		"QW9 one at home: the mark at their door and the line says it; planted, no mark", [g, says, old])
	clean.call()
	s.quest_log.accept_quest(0, _quest("t_unknown", "a_kind_nobody_knows", home), 0)
	_at("t_unknown")
	u.check(mute == ["t_unknown"], "QW7 planted: a kind nobody knows is caught", mute)

	(v.ai_director.residents as ValleyResidents).agents.map(func(a: ValleyResidents.Agent) -> void: a.phase = ValleyResidents.PH_AT)
	PleaBook.of(s).runs(0).clear()
	clean.call()
	_a_word()
	clean.call()
	_town_work()
	clean.call()
	Where.planted_giver = true
	var o := [_errands(book).size(), _givers(book).size(), _pleas().size()]
	Where.planted_giver = false
	u.check(o[0] >= 8 and o[1] >= 6 and o[2] >= 7, "QW8 planted: by the old rule they lead astray", o)
	quit(u.finish())
