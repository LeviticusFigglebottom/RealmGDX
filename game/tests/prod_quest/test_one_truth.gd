extends SceneTree
## The first line where a player met two truths, or a word that led nowhere (QA, 1 January), in the walked valley, headless.
##   OT1  Ser Aldric stands in his yard at every hour at which Marta sends somebody there, and the mark is at him
##   OT2  beside him the key is his talk, whoever else stands near; the bout is a row of it, and begins when it is taken
##   OT3  the camp's own card empties no camp while the three stand there (its rules: test_crag_camp); the mark stands at the wagon, and
##        from every side where he can stand the wagon has its words
##   OT4  of an evening, with Ser Aldric in the hall, the mark is at him, and he offers no lesson at the table
##   OT5  who has said yes is not offered to say it after all
##   OT6  a bed that costs nothing is not "0 copper"; every sum of a past has its words
##   OT8  in Hollowbone the mark is where the boy is heard and the aim stands on the screen
##   OT9  a great story's word that was waiting before the line began keeps waiting
##   OT10 who comes to the crag before he has met Marta, or after his no, has words for it; the Howe's aim has a way and a mark
##   OT11 the town's own matters: silent on his first evening, after two days not, and after his no at once
##   OT12 after his no to Marta the tally gives him the line back, told by a pop-up; let go again it lies
##   OT7  before the Flagon's open door the aim says: go in
##   OT13 the boy has run: the way home stands on the screen below ground too
##   OT16 a changed step has its new aim in the same moment
##   OT17 who would ride with him now is told when his first line is over
##   OT15 a first step untouched for a week is off the screen and in the journal
##   OT14 after Marta's thanks: nothing new in the Flagon, then one thing, and after three hours one caller, whom the aim names
## `-- plant=bout`: the old key beside him; OT2 must be red.
##   godot --headless --path game --script res://tests/prod_quest/test_one_truth.gd

const LineT := preload("res://quests/orientation/orientation_line.gd")
const Goal := preload("res://quests/quest_goal.gd")

var _bad := 0
var v: LivingValley
var s := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String, more: Variant = "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + id + " " + what + ("" if c else " -- " + str(more).left(900)))
	_bad += int(not c)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _stand(p: Vector3, to: Vector3, floor_y := INF) -> void:
	var y := (float(v.world.ground_y_at(p.x, p.z)) if floor_y == INF else floor_y) + 0.1
	v.world.teleport_player(v.player_actor, Vector3(p.x, y, p.z))
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = atan2(to.x - p.x, to.z - p.z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _to_hour(h: float) -> void:
	ValleyOrientation.pass_minutes(v, posmod(roundi(h * 60.0) - ValleyOrientation.visible_minute(v), 1440))
	await _frames(240)


## The aim stands on the screen: as the line, or on the journal's pop-up that has just told it.
func _aim_is_read() -> bool:
	var c: Dictionary = v.hud_orchestrator.task_card.current()
	return v.hud.goal_text() != "" and (v.hud.is_goal_visible() or String(c.get("aim", "")) == v.hud.goal_text())


func _rows_of(key: String) -> Array:
	var ts := ValleyOrientation.of(v).scenes() as TalkScenes
	return ts.kept(s, key).map(func(k: Dictionary) -> String: return String(k["label"]))


func _run() -> void:
	var plant := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("plant="):
			plant = a.trim_prefix("plant=")
	LivingValley.planted_bout_first = plant == "bout"
	v = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.apply_session_config({"orientation": "offer", "seed": 11})
	var tmp := OS.get_user_data_dir().path_join("one_truth")
	DirAccess.make_dir_recursive_absolute(tmp)
	v.autosave_root = tmp
	v.prefs_dir = tmp
	v.enable_autosave = false
	root.add_child(v)
	await _frames(8)
	s = v.local_slot
	var o := ValleyOrientation.of(v)
	o.choose("begin")
	await _frames(20)
	var l := LineT.of(v.session)

	# ---- before the door
	var e := FlagonDoor.of(v).entry()
	_stand((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 3.0, e["door"])
	await _frames(30)
	_ok("OT7", not FlagonDoor.of(v).own_hall() or o.goal_line() == WilkinLine.words("aim.flagon_door"), "before the open door the aim says: go in", [FlagonDoor.of(v).own_hall(), o.goal_line()])

	# ---- a week in which he never went to her: the line steps back from the screen and stays in the journal
	var fh0 := ValleyFirstHour.of(v)
	var first_aim := fh0.goal()
	var was_offered := int((l._slots[s] as Dictionary)["offered_tick"])
	(l._slots[s] as Dictionary)["offered_tick"] = l._tick() - LineT.UNTOUCHED_MIN
	var later := fh0.goal()
	var kept_open := String(v.session.quest_log.get_entry(s, l.entry_id(s)).get("status", ""))
	_ok("OT15", first_aim != "" and later != first_aim and Goal.tracked(v, s).is_empty() and kept_open == "active" and not ValleyHamlets.guided(v),
		"after a week the screen speaks of something else, and the journal keeps it", [first_aim, later, kept_open])
	(l._slots[s] as Dictionary)["offered_tick"] = was_offered
	_ok("OT15", fh0.goal() == first_aim, "before that it stands", fh0.goal())

	# ---- the town leaves him alone, and not for ever
	var kept_st: Dictionary = l._slots[s]
	var since := int(kept_st["offered_tick"])
	var evening := OneVoice.held(v)
	kept_st["offered_tick"] = since - OneVoice.ALONE_MIN
	_ok("OT11", evening and not OneVoice.held(v) and l.holds_others(s), "quiet on his first evening; after two days the town speaks, and the great lines wait on", [evening, OneVoice.held(v), since])
	l._facts(s)["yes"] = 1
	_ok("OT11", OneVoice.held(v), "who has taken the matter up is left alone longer")
	l._facts(s).erase("yes")
	kept_st["offered_tick"] = since

	# ---- he says no, and then yes
	l.set_fact(s, "heard")
	l.set_fact(s, "no")
	_ok("OT11", not OneVoice.held(v), "after his no to Marta it speaks at once")
	await _frames(40)
	var after := WilkinLine.words("keep.wilkin_after_all")
	var then := _rows_of(LineT.MARTA).has(after)
	var mt := ValleyTalk.of(v)
	mt.talking_key = LineT.MARTA
	mt.talk_to(v.session.deeds.person_by_key(LineT.MARTA))
	await _frames(4)
	for m: Dictionary in (mt.last_response.get("menu", []) as Array).filter(func(x: Dictionary) -> bool: return String(x.get("label", "")) == after):
		mt.choose(String(m["id"]))
	mt.choose(TalkScenes.ROW + "go")
	var at_once := (mt.last_response.get("menu", []) as Array).map(func(x: Dictionary) -> String: return String(x.get("label", "")))
	_ok("OT5", l.fact(s, "yes") > 0 and not at_once.is_empty() and not at_once.has(after), "nor among the rows that come with her answer", [l.facts(s), at_once])
	mt.close()
	await _frames(40)
	_ok("OT5", then and not _rows_of(LineT.MARTA).has(after) and l.current_step_id(s) == "aldric", "after his yes the row about it is gone", [then, _rows_of(LineT.MARTA), l.current_step_id(s)])

	# ---- the hours of his yard
	var wrong: Array = []
	var him: ValleyResidents.Agent = v.ai_director.residents.agent(LineT.ALDRIC)
	for h: float in [8.0, 12.5, 13.5, 15.1, 16.0, 16.8]:
		await _to_hour(h)
		var g := Goal.goal(v, s)
		var d := _flat(him.pos, l.place_pos("yard"))
		if d > 14.0 or g.is_empty() or _flat(g["pos"], him.pos) > 3.0:
			wrong.append([h, him.activity, "from the yard %.1f" % d, "mark off %.1f" % (_flat(g["pos"], him.pos) if not g.is_empty() else -1.0)])
	_ok("OT1", wrong.is_empty(), "Ser Aldric is where Marta sends him, and the mark with him", wrong)

	# ---- the evening
	await _to_hour(20.0)
	var label := WilkinLine.words("keep.aldric_bout")
	var box := FlagonDoor.of(v).hall_box()
	him = v.ai_director.residents.agent(LineT.ALDRIC)
	him.pos = box.get_center()
	_stand((e["door"] as Vector3) - (e["out_dir"] as Vector3) * 1.8, him.pos, (e["door"] as Vector3).y)      # just within: too far for him to speak first
	await _frames(40)
	him.pos = box.get_center()
	await _frames(2)
	var g2 := Goal.goal(v, s)
	if ValleyOrientation.in_the_flagon(v) and o.aldric_in():
		_ok("OT4", l.current_step_id(s) == "aldric" and not g2.is_empty() and _flat(g2["pos"], him.pos) < 1.0, "the mark is at Ser Aldric, of whom the aim speaks", [l.current_step_id(s), g2, him.pos, o.goal_line()])
	else:
		_ok("OT4", false, "he and Ser Aldric are in the hall", [ValleyOrientation.in_the_flagon(v), o.aldric_in(), v.player_actor.global_position, him.pos])
	_ok("OT4", not _rows_of(LineT.ALDRIC).has(WilkinLine.words("keep.wilkin_course")) and not _rows_of(LineT.ALDRIC).has(label), "at the table he offers neither lesson nor bout", _rows_of(LineT.ALDRIC))

	# ---- the drill is over and he walks across the green
	var way: Array = []
	for h: float in [17.55, 17.8, 18.5]:
		await _to_hour(h)
		him = v.ai_director.residents.agent(LineT.ALDRIC)
		if o.aldric_in():
			continue
		_stand(him.pos + Vector3(0.0, 0.0, 1.4), him.pos)
		await _frames(3)
		_stand(him.pos + Vector3(0.0, 0.0, 1.4), him.pos)
		await _frames(2)
		var said := v.interact_prompt()
		if not said.contains("Ser Aldric") or said.contains("Spar"):
			way.append([h, him.activity, said])
	_ok("OT2", way.is_empty(), "asked on his way from the yard he speaks too", way)

	# ---- he said no, and reads the tally all the same
	print("  before OT12: talk %s '%s', modal %s, fight %s, hold %s, road %s, hushed %s, hour %.1f" % [ValleyTalk.of(v).is_open(), ValleyTalk.of(v).talking_key, v._is_any_modal_open(), v.is_in_fight(), v.card_hold(), v.on_the_road,
		v.hud_orchestrator.is_hud_suppressed(), ValleyOrientation.visible_minute(v) / 60.0])
	ValleyTalk.of(v).close()                 # (Ser Aldric may have spoken to him in the last row; over a talk a pop-up waits, test_task_card_live TK2)
	_stand(l.place_pos("yard") + Vector3(0.0, 0.0, 14.0), l.place_pos("yard"))
	await _frames(20)
	var was := (l._slots[s] as Dictionary).duplicate(true)
	l.set_fact(s, "no")
	var heard: Array = []
	var ear := func(_s: int, para: String) -> void: heard.append(para)
	l.told_him.connect(ear)
	l.set_fact(s, "tally")
	var again := [heard.duplicate(), l.current_step_id(s), l.fact(s, "no"), l.aim(s, 600), OrientationLine.ST_ACTIVE == l.status(s)]
	var until := Time.get_ticks_msec() + 5000              # (a pop-up waits a moment by the clock, and sixty frames can be less)
	while v.hud_orchestrator.task_card.current().is_empty() and Time.get_ticks_msec() < until:
		if v.hud_orchestrator.is_interaction_card_open():              # the yard's own business with him at that hour; a pop-up waits for it
			print("  before OT12: a card of %s closed: %s" % [v.hud_orchestrator.interaction_card_owner, str(v.hud_orchestrator.interaction_card.get(&"_spec")).left(160)])
			v.hud_orchestrator.close_interaction_card()
		await _frames(1)
	var card: Dictionary = v.hud_orchestrator.task_card.current()
	_ok("OT12", again == [["tally_after_no"], "barrow", 0, WilkinLine.words("aim.barrow"), true] and String(card.get("paragraph", "")).contains("Marta") and String(card.get("aim", "")) == WilkinLine.words("aim.barrow"),
		"the line is his again, and a pop-up says what, why and for whom", [again, card, v.is_in_fight(), v._is_any_modal_open(), v.card_hold(), ValleyTalk.of(v).is_open()])
	l.let_go(s)
	heard.clear()
	l.set_fact(s, "met")
	_ok("OT12", l.current_step_id(s) == "" and l.fact(s, "no") == 2, "let go in the journal it lies, and nothing gives it back to him", [heard, l.current_step_id(s), l.facts(s)])
	l.told_him.disconnect(ear)
	l._slots[s] = was
	v.hud_orchestrator.task_card.forget()

	# ---- money
	var rest := ValleyRest.of(v)
	rest._mode = "inn"
	var spec := rest.card_spec()
	var texts := str(spec["body"]) + str((spec["choices"] as Array).map(func(c: Dictionary) -> String: return String(c["text"])))
	_ok("OT6", v.session.surfaces.room_rate(&"sunken_flagon", s) == 0 and texts.contains("Marta will take no money") and not texts.contains("0 copper"), "a bed for nothing is called that", texts)
	var blank: Array = []
	for kind: String in TownKin.doc()["kinds"]:
		if TownKin.sum_words({"kind": kind, "own": true, "sum": 45}).strip_edges() == "":
			blank.append(kind)
	_ok("OT6", blank.is_empty(), "every sum of a past has its words", blank)
	await _to_hour(10.0)

	# ---- the key beside him
	var near: Array = []
	var at := v.combat_encounters.get_target_status("duelist_ser_aldric")["pos"] as Vector3
	for k in 12:
		var a := TAU * k / 12.0
		at = v.combat_encounters.get_target_status("duelist_ser_aldric")["pos"]
		_stand(at + Vector3(sin(a), 0.0, cos(a)) * 1.9, at)
		await _frames(6)
		var w := v.interact_prompt()
		if not w.contains("Ser Aldric") or w.contains("Spar"):
			near.append([k, w])
	_ok("OT2", near.is_empty(), "from twelve sides the key beside him is his talk", near)
	ValleyTalk.of(v).close()
	await _frames(10)
	_stand(at + Vector3(0.0, 0.0, 1.9), at)
	await _frames(6)
	v.action_context_interact()
	await _frames(6)
	var t := ValleyTalk.of(v)
	_ok("OT2", t.is_open() and t.talking_key == LineT.ALDRIC and not bool(v.combat_encounters.duelist_at()["spar"]), "pressed, he speaks and nobody draws", [t.is_open(), t.talking_key, v.combat_encounters.duelist_at()])
	t.close()
	l.set_fact(s, "aldric")
	await _frames(60)
	t.talking_key = LineT.ALDRIC
	t.talk_to(v.session.deeds.person_by_key(LineT.ALDRIC))
	await _frames(4)
	var menu: Array = t.last_response.get("menu", [])
	var row := menu.filter(func(m: Dictionary) -> bool: return String(m.get("label", "")) == label)
	if not row.is_empty():
		t.choose(String((row[0] as Dictionary)["id"]))
		t.choose(TalkScenes.ROW + "now")
	await _frames(4)
	t.close()
	await _frames(30)
	_ok("OT2", not row.is_empty() and bool(v.combat_encounters.duelist_at()["spar"]), "the bout is a row of his talk, and begins when it is taken",
		[menu.map(func(m: Dictionary) -> String: return String(m.get("label", ""))), v.combat_encounters.duelist_at()])
	_stand(at + Vector3(60.0, 0.0, 0.0), at)
	for _k in 1500:                                # he has walked off: the bout is over, and the key is his again
		if not v.combat_encounters.bout_on():
			break
		await process_frame

	# ---- the crag
	var wg := ValleyWagon.of(v)
	for f: Dictionary in v.combat_encounters._fighters:                 # nobody there disturbs the reading
		if String(f.get("faction", "")) == "crag_bandits":
			f["hold_t"] = 1e9
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var camp := pl.pos_of(v, "bandit_camp")
	pl._open = {"type": "place", "id": "wp:bandit_camp"}
	pl._place_choice(v, "wp:bandit_camp", "raid")              # the camp's card (CragCamp): who goes in by it meets the men who stand there
	await _frames(10)
	var up := ValleyOrientation.CRAG_OUTLAWS.filter(func(id: String) -> bool: return bool(v.combat_encounters.get_target_status(id).get("alive", false)))
	_ok("OT3", camp != Vector3.INF and up.size() == 3 and not pl.store(v).place("wp:bandit_camp").has("cleared_until") and l.current_step_id(s) == "crag",
		"by the camp's own card nobody runs away: the three stand there still, and so does the line", [camp, up, pl.store(v).place("wp:bandit_camp"), l.current_step_id(s)])
	var mark := Goal.goal(v, s)
	_ok("OT3", l.current_step_id(s) == "crag" and not mark.is_empty() and _flat(mark["pos"], wg.root.global_position) < 0.5, "the mark stands at the wagon", [l.current_step_id(s), mark, wg.root.global_position])
	v.action_select_weapon_slot(1)
	for id: String in ValleyOrientation.CRAG_OUTLAWS:
		for _k in 60:
			var st: Dictionary = v.combat_encounters.get_target_status(id)
			if not bool(st.get("alive", true)):
				break
			_stand((st["pos"] as Vector3) + Vector3(0.0, 0.0, 1.2), st["pos"])
			v.action_perform_melee_swing(true)
	await _frames(40)
	var mute: Array = []
	var sides := 0
	var wat := wg.root.global_position
	for k in 16:
		var a := TAU * k / 16.0
		_stand(wat + Vector3(sin(a), 0.0, cos(a)) * 2.4, wat)
		await _frames(8)
		var p := v.player_actor.global_position
		if _flat(p, wat) > 2.6 or absf(p.y - wat.y) > 2.0:          # no room to stand on that side
			continue
		sides += 1
		_stand(p, wat, p.y - 0.1)
		await _frames(4)
		var w := v.interact_prompt()
		if not w.contains(WilkinLine.words("wagon.prompt")) and not w.contains("Search") and not w.contains("Take"):
			mute.append([k, w, (p - wat).snappedf(0.1)])
	_ok("OT3", sides >= 10 and mute.is_empty(), "from every side the wagon has its words (%d sides)" % sides, mute)

	# ---- below
	var old_aim := v.hud.goal_text()
	l.set_fact(s, "tally")
	await _frames(1)
	var at_step := v.hud.goal_text()
	var twice := false
	for _k in 40:
		await _frames(1)
		twice = twice or v.hud.is_goal_visible() and v.hud.goal_text() == old_aim
	_ok("OT16", at_step != old_aim and at_step == WilkinLine.words("aim.barrow") and not twice, "his step has changed: the line has the new aim in the same moment, and the old one is not seen again", [old_aim, at_step, twice])
	await _to_hour(10.0)
	v.action_toggle_dungeon()
	await _frames(90)
	var boy := ValleyWilkin.of(v)
	var g3 := Goal.goal(v, s)
	_ok("OT8", v._in_dungeon and not g3.is_empty() and String(g3["way"]) != "out" and _flat(g3["pos"], boy.ear.global_position) < 0.5 and _aim_is_read(),
		"in Hollowbone the mark is where the boy is heard, and the aim stands", [l.current_step_id(s), g3, boy.ear.global_position if boy.ear != null else null, v.hud.goal_text(), v.hud._goal_on_card, v.hud_orchestrator.task_card.current()])
	v.hud_orchestrator.task_card.forget()
	await _frames(90)
	_ok("OT8", v.hud.is_goal_visible() and v.hud.goal_text() == WilkinLine.words("aim.barrow"), "and when the pop-up is gone the line has it", [v.hud.goal_text(), v.hud._goal_on_card, v.hud_orchestrator.task_card.current()])
	var fh := ValleyFirstHour.of(v)
	fh.queue.assign([{"text": "Somebody is asking for you.", "kind": "story", "duration": 3.5, "at": fh.now_min() - 500}])
	for _k in 5:
		fh._release()
	_ok("OT9", fh.queue.size() == 1, "while the line is his, no great story's word is let out", fh.queue)
	var life := ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	life._say(v, s, "comp_alden", "Ser Alden", "earned", "Word of it reaches Ser Alden.", null)
	for _k in 5:
		fh._release()
	_ok("OT17", fh.queue.size() == 2 and String(fh.queue[1]["kind"]) == "afar", "nor is he told who would ride with him now", fh.queue)
	ValleyCompanionLife.planted_in_the_fight = true
	life._say(v, s, "comp_alden", "Ser Alden", "earned", "Word of it reaches Ser Alden.", null)
	ValleyCompanionLife.planted_in_the_fight = false
	_ok("OT17", fh.queue.size() == 2, "planted, it is said over his line at once", fh.queue)
	fh.queue.remove_at(1)

	# ---- the boy has run, and he is still below
	for f: String in ["met", "sent"]:
		l.set_fact(s, f)
	await _frames(20)
	v.hud_orchestrator.task_card.forget()
	await _frames(60)
	var stood := [l.current_step_id(s), v._in_dungeon, v.hud.is_goal_visible(), v.hud.goal_text()]
	ValleyFirstHour.planted_no_way_home = true
	fh.look_now()
	await _frames(2)
	var empty := not v.hud.is_goal_visible()
	ValleyFirstHour.planted_no_way_home = false
	_ok("OT13", stood == ["home", true, true, WilkinLine.words("aim.home")] and empty, "the boy has run: the way home stands on his screen below ground too; planted, it is empty", [stood, empty])
	for f: String in ["met", "sent"]:
		l._facts(s).erase(f)
	l.set_fact(s, "no", 2)
	fh.queue[0]["at"] = fh.now_min()
	fh.shown.clear()
	for _k in 5:
		fh._release()
	_ok("OT9", fh.queue.is_empty() or not fh.may_show("Somebody is asking for you.", "story"), "and when he has let it go it may come", fh.queue)

	# ---- who comes to the crag in his own way, and what comes after the end
	_ok("OT10", WilkinLine.paragraph({"gorm": 1}, "gorm") == "gorm_first" and WilkinLine.paragraph({"heard": 1, "gorm": 1}, "gorm") == "gorm"
		and WilkinLine.paragraph({"heard": 1, "no": 1, "gorm": 1}, "gorm") == "gorm_no" and not WilkinLine.words("para.gorm_first").contains("Gorm"),
		"who has not met Marta is told of strangers, and who said no has his own words for it")
	var far := l.howe_pos()
	var there := Goal.place(v, s, {"quest_id": LineT.QUEST_PREFIX + WilkinLine.ENTRY_HOWE})
	_ok("OT10", (there.has("pos") and _flat(there["pos"], far) < 1.0 and l.howe_aim().contains(" of town") and not l.howe_aim().contains("{")) if far.is_finite() else there.is_empty(),
		"the Howe's aim says which way, and the compass leads there", [far, there, l.howe_aim()])

	# ---- Marta has thanked him: her words have the room, then one thing, then one caller
	v.action_toggle_dungeon()
	await _frames(60)
	l._facts(s).erase("no")
	(l._slots[s] as Dictionary)["status"] = LineT.ST_ACTIVE
	for f: String in ["met", "sent", "home"]:
		l.set_fact(s, f)
	var door := FlagonDoor.of(v).entry()
	_stand((door["door"] as Vector3) - (door["out_dir"] as Vector3) * 2.5, door["door"], (door["door"] as Vector3).y)
	await _frames(30)
	var eng := StoryEngine.of(v.session)
	var st13: Dictionary = l._slots[s]
	var done := int(st13["finished_tick"])
	var thanks := [l.status(s), l.home_for(s) >= 0, ValleyOrientation.in_the_flagon(v), fh.goal(), OneVoice.held(v), eng.held(s), ValleyStories.calling(v)]
	_ok("OT14", thanks == [LineT.ST_COMPLETE, true, true, "", true, true, ""], "in the Flagon after her thanks: no aim, no caller, nobody's matter", thanks)
	_stand((door["door"] as Vector3) + (door["out_dir"] as Vector3) * 12.0, door["door"])
	await _frames(10)
	_ok("OT14", fh.goal() != "" and ValleyStories.calling(v) == "", "out of the house there is something to do again, and still no caller", fh.goal())
	st13["finished_tick"] = done - LineT.JUST_HOME_MIN
	var call := ValleyStories.calling(v)
	_ok("OT14", call != "" and not eng.held(s) and OneVoice.held(v) and fh.goal() == call, "three hours on one asks for him: the aim names the same, and the town waits", [call, fh.goal(), eng.held(s), OneVoice.held(v)])
	st13["finished_tick"] = done - LineT.HOME_DAY_MIN
	_ok("OT14", not OneVoice.held(v), "the next day the town speaks as ever")
	st13["finished_tick"] = done

	# ---- he lets the first line lie for a week: one of the great ones calls; he takes it up after all: that one stays, no other comes
	st13["status"] = LineT.ST_ACTIVE
	st13["rewarded"] = []
	for f: String in l._facts(s).keys():
		l._facts(s).erase(f)
	var now := l._tick()
	st13["offered_tick"] = now - LineT.UNTOUCHED_MIN + 1
	var silent := [eng.held(s), ValleyStories.calling(v)]
	st13["offered_tick"] = now - LineT.UNTOUCHED_MIN
	LineT.planted_waits_for_ever = true
	var for_ever := ValleyStories.calling(v)
	LineT.planted_waits_for_ever = false
	var one := [ValleyStories.calling(v) != "", OneVoice.held(v)]
	st13["offered_tick"] = now - LineT.UNTOUCHED_MIN - LineT.HOME_DAY_MIN
	var next_day := OneVoice.held(v)
	_ok("OT18", silent == [true, ""] and for_ever == "" and one == [true, true] and not next_day, "a week untouched: one asks for him and the town waits a day for it; planted, nobody ever comes", [silent, for_ever, one, next_day])
	var stories := ValleyLife.of(v).provider("stories") as ValleyStories
	stories._wayfind(v, eng, s)
	var asker := ValleyStories.calling(v)
	l.set_fact(s, "spoke")
	var stays := [eng.held(s), ValleyStories.calling(v) == asker, eng.meetings(s).any(func(m: Dictionary) -> bool: return bool(m["lead"]))]
	StoryEngine.planted_called_away = true
	var away := ValleyStories.calling(v)
	StoryEngine.planted_called_away = false
	var lid := String(eng._slot(s).get("lead", ""))
	eng.run_of(s, lid)["state"] = "refused"
	eng._slot(s)["next_lead_day"] = -1
	eng._offer_lead(ValleyStories.snapshot(v.session), s, eng.day)
	_ok("OT19", stays == [true, true, true] and away == "" and lid != "" and ValleyStories.calling(v) == "" and String(eng._slot(s).get("lead", "")) == "", "he speaks with Marta after all: who asked stays, nobody new comes; planted, they are gone", [stays, away, lid, ValleyStories.calling(v)])

	LivingValley.planted_bout_first = false
	v.prepare_for_teardown()
	root.remove_child(v)
	v.free()
	await _frames(4)
	print("TEST one_truth %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(int(_bad > 0))
