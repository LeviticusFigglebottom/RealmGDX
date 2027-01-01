extends SceneTree
## The first line, "Wilkin's Wagon", from Marta's first word to the settle by the fire, in the walked valley, headless. The talks are
## the game's own (ValleyTalk over TalkScenes), the fights the player's own swings, the tally and Wilkin by the interact key.
##   OL1  Marta: her scene stands on her page; "who", "look", "I'll go"
##   OL2  Ser Aldric: his scene; and the row about the axe stays with him afterwards
##   OL3  Maud: Bramble is lent, not given
##   OL4  the three on the crag fall; the wagon's tally sends him to Hollowbone
##   OL5  Wilkin is spoken with where he is; while the way is not clear he waits, then he runs
##   OL6  Marta again: 100 coppers in all, the bed for nothing, Bramble is his; one entry in the journal, closed
##   OL7  Wilkin by the fire has something to say
##   OL8  saved and read at each of these places: the same step, and nothing is said twice
##   OL10 leaving any of these talks by Escape settles nothing
##   OL9  she who was told no keeps his way back, and asks nothing more of him
##   godot --headless --path game --script res://tests/prod_quest/test_orientation_live.gd

const LineT := preload("res://quests/orientation/orientation_line.gd")

var _bad := 0
var v: LivingValley
var s := 0
var said: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String, more: Variant = "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + id + " " + what + ("" if c else " -- " + str(more).left(900)))
	_bad += int(not c)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _stand(p: Vector3, to: Vector3, floor_y := INF) -> void:
	var y := (float(v.world.ground_y_at(p.x, p.z)) if floor_y == INF else floor_y) + 0.1
	v.world.teleport_player(v.player_actor, Vector3(p.x, y, p.z))
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = atan2(to.x - p.x, to.z - p.z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI


func _line() -> OrientationLine:
	return LineT.of(v.session)


func _boot() -> void:
	v = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.apply_session_config({"orientation": "offer", "seed": 11})
	var tmp := OS.get_user_data_dir().path_join("line_live")
	DirAccess.make_dir_recursive_absolute(tmp)
	v.autosave_root = tmp
	v.prefs_dir = tmp
	v.enable_autosave = false
	root.add_child(v)
	await _frames(8)
	s = v.local_slot
	v.atmosphere_rig.set_hour(10.0, true)
	ValleyOrientation.of(v).choose("begin")
	await _frames(20)


func _down() -> void:
	v.prepare_for_teardown()
	root.remove_child(v)
	v.free()
	await _frames(4)


## Maud is one of the town's people from the first word with her on, as the interact key has it (ValleyMounts.talk_to_master).
func _person(key: String) -> int:
	return ValleyTalk.of(v).maud_person() if key == ValleyMounts.MASTER_KEY else v.session.deeds.person_by_key(key)


## Speaks with `key` and takes `rows`, each only if it is on the page. The rows of the first page, and which one was missing.
func _talk(key: String, rows: Array, placed := false) -> Dictionary:
	var t := ValleyTalk.of(v)
	t.talking_key = key
	var r: Dictionary = t.talk_to_placed(key) if placed else t.talk_to(_person(key))
	var out := {"first": [], "missing": "", "scene": String(r.get("scene", ""))}
	for l: Dictionary in r.get("lines", []):
		said.append(String(l["text"]))
	# He left her scene with a goodbye before: now it is one row of her usual page, the first, and he takes it up again there.
	var page: Array = r.get("menu", [])
	if out.scene == "" and not rows.is_empty() and not page.is_empty() and String(page[0]["id"]).begins_with(TalkScenes.KEPT + "wilkin_marta"):
		out.scene = String(page[0]["id"]).trim_prefix(TalkScenes.KEPT)
		t.choose(String(page[0]["id"]))
		for l1: Dictionary in t.last_response.get("lines", []):
			said.append(String(l1["text"]))
	for row: String in rows:
		await _frames(2)
		var menu: Array = (t.last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
		if (out.first as Array).is_empty():
			out.first = menu
		if not menu.has(TalkScenes.ROW + row):
			out.missing = "%s of %s" % [row, menu]
			break
		t.choose(TalkScenes.ROW + row)
		for l2: Dictionary in t.last_response.get("lines", []):
			said.append(String(l2["text"]))
	out["last"] = (t.last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
	await _frames(2)
	t.close()
	await _frames(40)
	return out


## Opens a talk and leaves it by the Escape key: no step is taken by it but the one of having met (`to`), and nothing is paid.
## Ser Aldric at the Flagon's table and Ser Aldric at his drill are one man: face, hair, beard, colours and build.
func _one_face() -> void:
	var rs: ValleyResidents = v.ai_director.residents
	var a: ValleyResidents.Agent = rs.agent("ser_aldric")
	var there := NpcAssembler.look_for(rs._look_person(a), rs._look_ctx(a))
	var here: NpcLook = (v.combat_encounters._targets_by_id["duelist_ser_aldric"] as Dictionary)["look"]
	var strange := NpcAssembler.look_for({person_seed = 701, lineage_seed = 233, culture = &"hearthfolk", role = &"guard", wealth = &"wealthy", sex = &"m", age_band = &"adult"})
	var of := func(l: NpcLook) -> Dictionary:
		var face := l.face.duplicate(true)
		return {"face": face, "slots": ["skin", "hair", "eye", "beard", "brow"].map(func(k: String) -> String: return String(l.slots.get(StringName(k), &""))), "build": [l.recipe["rel_h"], l.recipe["rel_w"], l.recipe["sex"], l.recipe["age_band"]]}
	var m: ValleyResidents.Agent = rs.agent("marta_quillfeather")
	var town := StringName(v.session.settlement_culture(v.session.active_settlement_id))
	var hers := [NpcAssembler.look_for(rs._look_person(m), rs._look_ctx(m)), InnGuest.look_of(&"marta", v.session.world_seed, town), InnGuest.look_of(&"marta")]
	_ok("OL11", of.call(hers[0]) == of.call(hers[1]) and of.call(hers[0]) != of.call(hers[2]), "Marta has one face, in the town's hall and in the room behind the door", hers.map(of))
	var told := JSON.stringify((ValleyOrientation.of(v).scenes() as TalkScenes).doc("wilkin_aldric"))
	var three := ValleyOrientation.CRAG_OUTLAWS.map(func(id: String) -> String: return String((v.combat_encounters._targets_by_id[id] as Dictionary)["display_name"]))
	_ok("OL11", three.all(func(n: String) -> bool: return told.contains(n.get_slice(" ", 0) + " ")), "the three on the crag have in the fight the names Ser Aldric gave them", three)
	var boy := [ValleyWilkin.PERSON, ValleyFireside._person(ValleyWilkin.KEY)]
	_ok("OL11", boy[0] == boy[1] and boy[0] != ValleyFireside._person("howe_berend"), "Wilkin has one face, under the barrow and by the Flagon's fire, and it is not the buyer's", boy)
	_ok("OL11", of.call(there) == of.call(here) and not NamedFaces.of("ser_aldric").is_empty() and of.call(there) != of.call(strange), "Ser Aldric has one face, at the table and in his yard", [of.call(there), of.call(here)])


func _escape(key: String, to: String, placed := false) -> void:
	var t := ValleyTalk.of(v)
	t.talking_key = key
	var was := _line().facts(s)
	var purse := v.session.purse.coin(s)
	var r: Dictionary = t.talk_to_placed(key) if placed else t.talk_to(_person(key))
	await _frames(30)
	for _i in 2:                                 # the first may only show the answer to a farewell
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_ESCAPE
			e.physical_keycode = KEY_ESCAPE
			e.pressed = down
			Input.parse_input_event(e)
			await _frames(3)
		if not t.panel.visible:
			break
	var shut := not t.panel.visible
	t.close()
	await _frames(40)
	var now := _line().facts(s)
	for k: String in ["spoke", "met"]:
		was.erase(k)
		now.erase(k)
	_ok("OL10", shut and String(r.get("scene", "")) != "" and _line().current_step_id(s) == to and was == now and v.session.purse.coin(s) == purse,
		"Escape at %s settles nothing" % key, [shut, r.get("scene", ""), _line().current_step_id(s), was, now])


## Saved and read again: the same step and facts.
func _saved(at: String) -> void:
	var was := [_line().current_step_id(s), _line().facts(s), v.session.quest_log.get_entries(s, "active").size()]
	v.action_quick_save(true)
	await _frames(10)
	v.action_quick_load(true)
	await _frames(60)
	var now := [_line().current_step_id(s), _line().facts(s), v.session.quest_log.get_entries(s, "active").size()]
	_ok("OL8", was == now, "saved and read " + at, [was, now])


func _run() -> void:
	await _boot()
	v.session.purse.reconcile(s)
	var coin := v.session.purse.coin(s)
	await _escape("marta_quillfeather", "ask")
	var m := await _talk("marta_quillfeather", ["who", "look", "go"])
	_ok("OL1", m.missing == "" and m.scene == "wilkin_marta" and (m.first as Array).size() <= 7 and _line().current_step_id(s) == "aldric", "Marta's own scene, and he will go", [m, _line().facts(s)])
	_ok("OL1", (m.last as Array).filter(func(id: String) -> bool: return id != "scene:keep:ways_marta") == [FlagonRoom.ASK, "farewell"], "after his promise she has a bed for him, whom he may ask for a lesson, and a goodbye, and no small talk", m.last)
	await _saved("after Marta")

	# of an evening he sits in the Flagon: he speaks of the crag there, and shows nobody the axe
	var o := ValleyOrientation.of(v)
	var al: Object = v.ai_director.residents.agent("ser_aldric")
	var yard: Vector3 = al.pos
	var before := o.aldric_in()
	al.pos = FlagonDoor.of(v).hall_box().get_center()
	var inside := o.aldric_in()
	var ta := ValleyTalk.of(v)
	ta.talking_key = "ser_aldric"
	ta.talk_to(_person("ser_aldric"))
	var here: Array = (ta.last_response.get("menu", []) as Array).map(func(m3: Dictionary) -> String: return String(m3["id"]))
	var gone: Array = []
	for r2: String in ["dead", "able"]:
		gone.append((ta.last_response.get("menu", []) as Array).any(func(m4: Dictionary) -> bool: return String(m4["id"]) == TalkScenes.ROW + r2))
		ta.choose(TalkScenes.ROW + r2)
	ta.close()
	al.pos = yard
	await _frames(40)
	_ok("OL2", gone == [true, true], "both questions stand there and are answered", gone)
	_ok("OL2", not before and inside and here.has(TalkScenes.ROW + "axe_tomorrow") and not here.has(TalkScenes.ROW + "axe"), "in the Flagon he speaks of the crag, and the axe waits for the yard", [before, inside, here])

	_ok("OL2", _line().current_step_id(s) == "crag", "Ser Aldric has told him of the crag", _line().facts(s))
	var ts := ValleyOrientation.of(v).scenes() as TalkScenes
	await _one_face()
	_ok("OL2", ts.kept(s, "ser_aldric").any(func(k: Dictionary) -> bool: return k["label"] == WilkinLine.words("keep.wilkin_axe")), "the row about the axe stays with him", ts.kept(s, "ser_aldric"))

	await _escape(ValleyMounts.MASTER_KEY, "crag")
	var b := await _talk(ValleyMounts.MASTER_KEY, ["both"])
	var mo := ValleyOrientation.of(v).mounts() as ValleyMounts
	_ok("OL3", b.missing == "" and mo.is_lent(s), "Bramble is lent", [b, mo.horse_state(s)])

	v.action_select_weapon_slot(1)
	var ce: Object = v.combat_encounters
	for id: String in ValleyOrientation.CRAG_OUTLAWS:
		for _k in 60:
			var st: Dictionary = ce.get_target_status(id)
			if not bool(st.get("alive", true)):
				break
			_stand((st["pos"] as Vector3) + Vector3(0.0, 0.0, 1.2), st["pos"])
			v.action_perform_melee_swing(true)
	await _frames(40)
	var wagon_next := _line().current_step_id(s) == "wagon"
	var wg := ValleyWagon.of(v)
	ValleyWagon.of(v).read(v)
	await _frames(4)
	(v.hud_orchestrator.interaction_card.call(&"choice_button_at", 0) as Button).pressed.emit()
	await _frames(20)
	_ok("OL4", wagon_next and wg.root != null and _line().current_step_id(s) == "barrow", "the three are down, and the tally names Hollowbone", [wagon_next, _line().facts(s)])
	await _saved("after the tally")

	var boy := ValleyWilkin.of(v)
	await _frames(40)
	ts = ValleyOrientation.of(v).scenes() as TalkScenes
	var best: DungeonBestiary = v.world.dungeon_bestiary
	for r: Dictionary in best.occupants:
		r.hold_t = 1e9
	var in_way: Dictionary = best.occupants[0]
	var cell: Variant = in_way.cell
	if ValleyWilkin.refuge(v) == null:
		in_way.cell = best.world_to_cell(boy.root.global_position.lerp(v.world.dungeon_entrance_world(), 0.5))
	else:
		in_way["room_id"] = String((ValleyWilkin.refuge(v).get(&"at") as Dictionary).back[0])      # one in the halls behind his door
	await _escape("wilkin", "clear", true)
	var w1 := await _talk("wilkin", ["marta", "oil", "not_yet"], true)
	var waits := _line().current_step_id(s) == "clear"
	in_way.cell = cell
	if ValleyWilkin.refuge(v) != null:
		for r2: Dictionary in best.occupants:
			r2.alive = false
	var w2 := await _talk("wilkin", ["run"], true)
	_ok("OL5", w1.missing == "" and waits and w2.missing == "" and _line().current_step_id(s) == "home", "he waits while the way is not clear, and then he runs (%s)" % ("his door" if ValleyWilkin.refuge(v) != null else "in the open"), [w1, waits, w2, _line().facts(s)])
	await _saved("after Wilkin has run")

	await _escape("marta_quillfeather", "home")
	var h := await _talk("marta_quillfeather", ["boy", "glad"])
	await _frames(60)
	v.session.purse.reconcile(s)
	mo = ValleyOrientation.of(v).mounts() as ValleyMounts
	var e := v.session.quest_log.get_entry(s, "orient_wilkin")
	_ok("OL6", h.missing == "" and v.session.purse.coin(s) - coin == 100 and _line().room_is_free(s) and mo.owns_horse(s) and not mo.is_lent(s) and String(e.get("status", "")) == "completed",
		"home: 100 coppers, the bed for nothing, Bramble is his, the entry is closed", [h, v.session.purse.coin(s) - coin, mo.horse_state(s), e.get("status", "")])
	if FlagonDoor.of(v).own_hall():
		_stand(Vector3(60.0, 0.0, 60.0), Vector3.ZERO)
		await _frames(90)
		var f := await _talk("wilkin", ["where", "well", "rest"], true)
		_ok("OL7", f.missing == "" and f.scene == "wilkin_fire", "he sits by the fire and talks", f)
	var twice := {}
	for x: String in said:
		twice[x] = int(twice.get(x, 0)) + 1
	_ok("OL8", said.size() > 15 and twice.values().max() == 1 and not said.any(func(x: String) -> bool: return x.contains("{") or x.contains("  ")), "nothing is said twice, and no name is left open (%d sentences)" % said.size(), twice)
	for x2: String in said:
		print("       | " + x2)
	await _down()

	await _boot()
	var n := await _talk("marta_quillfeather", ["who", "no"])
	ts = ValleyOrientation.of(v).scenes() as TalkScenes
	_ok("OL9", n.missing == "" and _line().status(s) == LineT.ST_WAITING and _line().current_step_id(s) == "" and ts.first_words(s, "marta_quillfeather").is_empty()
		and ts.kept(s, "marta_quillfeather").filter(func(k: Dictionary) -> bool: return String(k["id"]) != "scene:keep:ways_marta").size() == 1, "refused: no aim, she calls no more, and her row stays", [n, _line().status(s), ts.kept(s, "marta_quillfeather")])
	# what counts is what he has heard and where he goes
	_line().set_fact(s, "yes")
	await _frames(40)
	var to_him := _line().current_step_id(s)
	var t2 := ValleyTalk.of(v)
	t2.talking_key = "ser_aldric"
	t2.talk_to(_person("ser_aldric"))
	await _frames(40)
	t2.close()
	await _frames(40)
	_ok("OL10", to_him == "aldric" and _line().current_step_id(s) == "crag" and ts.running(s, "ser_aldric") == "", "Ser Aldric has said it: left without an answer, the aim is the crag all the same", [to_him, _line().facts(s)])
	(_line()._slots[s]["facts"] as Dictionary).erase("aldric")          # as if he had never gone to him
	await _frames(40)
	var asked_again := _line().current_step_id(s)
	_stand(_line().place_pos("crag") + Vector3(0.0, 0.0, -50.0), _line().place_pos("crag"))
	await _frames(40)
	_ok("OL10", asked_again == "aldric" and _line().current_step_id(s) == "crag", "he goes up there without asking anybody: the aim goes with him", [asked_again, _line().facts(s)])
	await _down()
	print("TEST orientation_live %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(int(_bad > 0))
