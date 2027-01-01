extends SceneTree
## Ser Aldric's first lesson, played by the keys in his yard: a lesson is a lesson. Whoever does nothing is told what to do, shown it
## once, and let go; he is bruised and never brought down. The lens turns to the master as it begins, the smith's rack stands clear of it.
##   FL1  stands still: told after two blows, shown after the third, and at the end it is enough for now; he may ask again
##   FL2  stands turned away: the same, and nothing of Matron Edyth
##   FL3  guards at once, steps out of the wide cut and strikes back: taught, all three
##   FL4  told, he turns and holds his guard up: the lesson goes on and he is taught
##   FL5  walks off: one sentence, and the lesson is over
##   FL6  his companion stands out of it and is not struck
##   FL7  two metres round the fight are free of the rack
##   FL8  planted: struck in earnest and without patience, who stands still goes down with blood on the ground
## With a window, LESSON_FILM=<dir>: four pictures a second of the first three lessons, each from the talk it is asked for in.
##   godot --headless --fixed-fps 60 --path game --script res://tests/prod_quest/test_first_lesson.gd

const LineT := preload("res://quests/orientation/orientation_line.gd")
const MAREN := "comp_maren"

var _bad := 0
var v: LivingValley
var s := 0
var o: ValleyOrientation
var ce: ValleyCombatEncounters
var words: Array[String] = []           # every word that stood in the corner, in order
var goals: Array[String] = []
var low := 1.0
var _film := OS.get_environment("LESSON_FILM")
var _row := 0
var _n := 0
var _tail := 0                         # and a few seconds after the last word


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String, more: Variant = "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + id + " " + what + ("" if c else " -- " + str(more).left(1200)))
	_bad += int(not c)


func _step(n := 1) -> void:
	for _i in n:
		await physics_frame
		await process_frame
		var w := String(v.hud._status_toast_lbl.text) if v.hud._status_toast_timer > 0.0 else ""
		for one: String in w.split("\n"):
			if one != "" and not words.has(one):
				words.append(one)
		var g := v.hud.goal_text()
		if g != "" and (goals.is_empty() or goals.back() != g):
			goals.append(g)
		_n += 1
		if _film != "" and _row in [1, 2, 3] and _n % 15 == 0 and (o._teach > 0 or o._teach_due or ValleyTalk.of(v).is_open() or _n < _tail):
			root.get_texture().get_image().save_jpg(_film.path_join("l%d_%05d.jpg" % [_row, _n]), 0.8)
		low = minf(low, v.player_actor.vitals.hp / v.player_actor.vitals.max_hp)


func _key(action: StringName, down: bool) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey or ev is InputEventMouseButton:
			var e := ev.duplicate() as InputEvent
			e.set(&"pressed", down)
			Input.parse_input_event(e)
			return


func _man() -> Dictionary:
	return ce._targets_by_id[ValleyOrientation.DUELIST_ID]


func _faces() -> float:
	var to := ((_man()["pos"] as Vector3) - v.player_actor.global_position) * Vector3(1, 0, 1)
	return Vector3(-sin(v.player_ctrl.cam_yaw), 0.0, -cos(v.player_ctrl.cam_yaw)).dot(to.normalized())


## He stands two metres from him, on the side of the rack, whole; `turned`: with his back to him. The lesson is asked for.
func _begin(turned: bool) -> void:
	_row += 1
	_key(&"block", false)
	for _i in 900:                              # the last one is over, and he is at his post again
		if String(_man()["state"]) == "idle" and not bool(_man()["spar_active"]):
			break
		await _step()
	var at: Vector3 = _man()["pos"]
	var p := at + Vector3(-1.6, 0.0, 1.2)
	v.world.teleport_player(v.player_actor, Vector3(p.x, float(v.world.ground_y_at(p.x, p.z)) + 0.1, p.z))
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	v.player_actor.vitals.stamina = v.player_actor.vitals.max_stamina
	v.player_actor.face_yaw = atan2(at.x - p.x, at.z - p.z) + (PI if turned else 0.0)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
	await _step(30)
	words.clear()
	goals.clear()
	low = 1.0
	Blood.on(v).stain_count = 0
	(o.line()._slots[s]["facts"] as Dictionary).erase("lesson")
	if _film == "":
		o._teach_due = true
	else:
		await _ask_in_talk()
	await _step(4)


## By the key beside him and the rows of his talk, as a player does.
func _ask_in_talk() -> void:
	var t := ValleyTalk.of(v)
	v.action_context_interact()
	if not t.is_open():                         # (with his back to him the key is nobody's)
		t.talking_key = LineT.ALDRIC
		t.talk_to(v.session.deeds.person_by_key(LineT.ALDRIC))
	await _step(60)
	for more: String in ["", "card:more"]:
		if more != "":
			t.choose(more)
		for m: Dictionary in t.last_response.get("menu", []):
			if String(m.get("label", "")) == WilkinLine.words("keep.wilkin_axe"):
				t.choose(String(m["id"]))
				await _step(60)
				t.choose(TalkScenes.ROW + "axe")
				await _step(60)
				t.close()
				for _i in 120:
					if o._teach > 0:
						return
					await _step()
				return
	print("  no row for the axe: ", t.last_response.get("menu", []))
	t.close()
	o._teach_due = true


func _said(key: String) -> bool:
	return words.any(func(w: String) -> bool: return w.contains(WilkinLine.words("lesson." + key)))


## Runs until the lesson is over, at most `most` seconds; `each` is called every frame. How many seconds it took.
func _until_over(most: float, each := Callable()) -> float:
	for i in int(most * 60.0):
		if o._teach <= 0:
			_tail = _n + 300
			await _step(30 if _film == "" else 300)
			return i / 60.0
		if each.is_valid():
			each.call(i)
		await _step()
	return INF


func _in_peace() -> bool:
	return low > 1.0 / 3.0 and Blood.on(v).stain_count == 0 and not v.player_actor.is_down() \
		and not (words + goals).any(func(w: String) -> bool: return w.contains("Edyth") or w.contains("badly hurt"))


func _facts() -> Array:
	return ["lowest %.2f" % low, "stains %d" % Blood.on(v).stain_count, words, goals, o.line().facts(s)]


func _run() -> void:
	v = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.apply_session_config({"orientation": "offer", "seed": 11})
	var tmp := OS.get_user_data_dir().path_join("first_lesson")
	DirAccess.make_dir_recursive_absolute(tmp)
	v.autosave_root = tmp
	v.prefs_dir = tmp
	v.enable_autosave = false
	root.add_child(v)
	await process_frame
	await process_frame
	for _i in 8:
		await process_frame
	s = v.local_slot
	o = ValleyOrientation.of(v)
	ce = v.combat_encounters
	v.atmosphere_rig.set_hour(10.0, true)
	o.choose("begin")
	await _step(30)
	for f: String in ["spoke", "heard", "yes", "aldric"]:
		o.line().set_fact(s, f, 1)
	ce.set_duelist_present(true)
	await _step(60)

	var home: Vector3 = _man()["home_pos"]
	var rack := ce.get_armory_rack_position()
	var rack_m := INF                            # from the line the two may stand on, to the nearest end of the rack
	for a: int in 16:
		var hero := home + Vector3(sin(TAU * a / 16.0), 0.0, cos(TAU * a / 16.0)) * 2.0
		for e: float in [-1.05, 0.0, 1.05]:
			rack_m = minf(rack_m, Vector2(hero.x - rack.x, hero.z - rack.z - e).length())
	_ok("FL7", rack_m >= 2.0 + 0.38, "the rack stands %.1f m from the nearest place a pupil has" % rack_m, [home, rack])

	await _begin(false)
	var t := await _until_over(150.0)
	_ok("FL1", t < 150.0 and _said("told_1") and _said("shown_1") and _said("enough"), "he stands still: told, shown, and then it is enough (%.0f s)" % t, _facts())
	_ok("FL1", _in_peace(), "bruised, not wounded", _facts())
	_ok("FL1", o.line().fact(s, "lesson") == 0 and o._axe_row(o.line()), "and he may ask for it again", o.line().facts(s))

	await _begin(true)
	await _step(90)
	var turned := _faces()
	_ok("FL2", turned > 0.9, "asked for with his back to him: the view turns to Ser Aldric", turned)
	v.player_ctrl.cam_yaw += PI
	v.player_actor.face_yaw += PI
	t = await _until_over(150.0, func(_i: int) -> void:
		var to := ((_man()["pos"] as Vector3) - v.player_actor.global_position)
		v.player_actor.face_yaw = atan2(-to.x, -to.z))
	_ok("FL2", t < 150.0 and _said("told_1") and _said("shown_1") and _said("enough"), "he keeps his back to him: told, shown, enough (%.0f s)" % t, _facts())
	_ok("FL2", _in_peace(), "bruised, not wounded", _facts())

	await _begin(false)
	_key(&"block", true)
	var stage := {"roll": false, "hit": 0}
	t = await _until_over(90.0, func(i: int) -> void:
		if o._teach == 2:
			_key(&"block", false)
			var winds: bool = String(_man()["state"]) == "windup" and float(_man()["state_t"]) > 0.6
			_key(&"dodge", winds and not stage.roll)
			stage.roll = winds
		elif o._teach == 3:
			_key(&"dodge", false)
			_key(&"attack", i % 30 < 4))
	_key(&"attack", false)
	_ok("FL3", o.line().fact(s, "lesson") == 3 and _said("say_2") and _said("say_3") and _said("done"), "guard up at once, out of the wide cut, and a blow back: taught (%.0f s)" % t, _facts())
	_ok("FL3", _in_peace() and not _said("told_1"), "and nobody had to tell him twice", _facts())

	await _begin(false)
	for _i in 60 * 40:
		if o._waits == "told":
			break
		await _step()
	var blows := int(_man()["swings"])
	await _step(180)
	var waited := int(_man()["swings"]) == blows
	var to := (_man()["pos"] as Vector3) - v.player_actor.global_position
	v.player_ctrl.cam_yaw = atan2(-to.x, -to.z)          # he turns to him, by his lens
	_key(&"block", true)
	for _i in 60 * 15:
		if o._teach != 1:
			break
		await _step()
	_key(&"block", false)
	_ok("FL4", waited and o._teach == 2 and o.line().fact(s, "lesson") == 1, "told, he holds it up: Ser Aldric, who has waited, strikes, and that is learnt", [waited, o._teach, v.player_actor.fsm.state, _faces(), _facts()])

	var far := home + Vector3(-2.0, 0.0, 14.0)
	v.world.teleport_player(v.player_actor, Vector3(far.x, float(v.world.ground_y_at(far.x, far.z)) + 0.1, far.z))
	t = await _until_over(20.0)
	_ok("FL5", t < 6.0 and _said("enough") and not bool(_man()["spar_active"]), "he walks off: one sentence and it is over (%.0f s)" % t, _facts())

	await _companion()

	ValleyOrientation.planted_no_patience = true
	ValleyCombatEncounters.planted_full_force = true
	await _begin(false)
	t = await _until_over(60.0)
	_ok("FL8", not _in_peace(), "planted: without all this he is beaten down", _facts())
	ValleyOrientation.planted_no_patience = false
	ValleyCombatEncounters.planted_full_force = false

	v.prepare_for_teardown()
	root.remove_child(v)
	v.free()
	for _i in 4:
		await process_frame
	print("SUMMARY: %d red" % _bad)
	quit(1 if _bad > 0 else 0)


func _companion() -> void:
	var wb := ValleyWarBand.of(v)
	var cp: CompanionParty = v.session.progression.companion_party
	if not cp.has_slot(s):
		cp.register_slot(s)
	var gate := cp.recruit_gate
	cp.recruit_gate = Callable()
	cp.recruit_companion(s, MAREN)
	cp.recruit_gate = gate
	wb.muster_companions(s)
	await _step(60)
	await _begin(false)
	var bd := wb.body_of(s, MAREN)
	var least := {"m": INF, "hp": INF}
	await _until_over(150.0, func(i: int) -> void:
		var b := wb.body_of(s, MAREN)
		if b.is_empty():
			return
		var two := ce.lesson_line()
		if i > 240 and not two.is_empty():
			var p: Vector3 = b["pos"]
			var near := Geometry3D.get_closest_point_to_segment(p * Vector3(1, 0, 1), (two[0] as Vector3) * Vector3(1, 0, 1), (two[1] as Vector3) * Vector3(1, 0, 1))
			least.m = minf(least.m, near.distance_to(p * Vector3(1, 0, 1)))
		var act := b.get("actor") as RigActor
		if act != null:
			least.hp = minf(least.hp, act.vitals.hp / act.vitals.max_hp))
	_ok("FL6", not bd.is_empty() and least.m > 1.8 and least.m < INF and least.hp >= 1.0, "his companion keeps %.1f m from it and is not struck" % least.m, [bd.keys(), least])
