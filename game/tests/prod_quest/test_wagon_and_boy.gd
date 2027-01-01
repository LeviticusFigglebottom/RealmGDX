extends SceneTree
## The first line for one who never spoke with Marta, in the valley itself, headless, by the interact key:
##   WB1  the Flagon's wagon stands in the outlaws' camp, on ground that carries it, clear of the ground's rise
##   WB2  the key at the wagon opens Gorm's tally; put away, the line has begun, with its week, and points to Hollowbone
##   WB3  read once, the wagon asks no more
##   WB4  Wilkin is under Hollowbone, where a body fits, behind his door if the barrow has one, else in the open near the way down
##   WB5  the way out is not clear while one who fights stands on it, and clear when he is dead
##   WB6  sent, he runs out by himself, and the aim is Marta
##   WB7  the wagon is fetched when he is home; an older journey that had ended the guided road has neither wagon nor boy
##   WB8  home, he sits by the fire in the Flagon's own hall by day, and not at night
##   P    planted: a foe put on his way back is seen by way_clear (WB5's first half)
## Which of the two forms this build has is printed; the other one is not proved by this run.
##   godot --headless --path game --script res://tests/prod_quest/test_wagon_and_boy.gd

const LineT := preload("res://quests/orientation/orientation_line.gd")

var _bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String, more: Variant = "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ("" if c else " -- " + str(more)))
	_bad += int(not c)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _face(v: LivingValley, at: Vector3, to: Vector3) -> void:
	v.world.teleport_player(v.player_actor, at)
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = atan2(to.x - at.x, to.z - at.z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("wagon_and_boy")
	DirAccess.make_dir_recursive_absolute(tmp)
	var v := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.apply_session_config({"orientation": "offer", "seed": 11, "loot_without_page": true})
	v.autosave_root = tmp
	v.prefs_dir = tmp
	v.enable_autosave = false
	root.add_child(v)
	await _frames(8)
	var s := v.local_slot
	var l := LineT.of(v.session)
	var o := ValleyOrientation.of(v)
	o.choose("begin")
	for f: Dictionary in v.combat_encounters._fighters:                 # nobody on the crag disturbs the reading
		if String(f.get("faction", "")) == "crag_bandits":
			f["hold_t"] = 1e9
	await _frames(60)

	var wg := ValleyWagon.of(v)
	var there := wg.root != null and is_instance_valid(wg.root)
	_ok(there, "WB1 the wagon stands on the crag")
	if not there:
		quit(1)
		return
	var at := wg.root.global_position
	var lo := INF
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-1.7, 0.0, 1.7]:
			lo = minf(lo, float(v.world.ground_y_at(at.x + x, at.z + z)))
	_ok(at.y - lo < 0.5 and Vector2(at.x + 42.0, at.z - 172.0).length() < 10.0, "WB1 the ground carries it (falls %.2f m under it)" % (at.y - lo), at)

	var by := at + Vector3(1.0 + 0.9, 0.0, 0.0)
	by.y = float(v.world.ground_y_at(by.x, by.z)) + 0.1
	v.action_select_weapon_slot(1)                 # nobody reads while one of the camp is on him (ValleyKeyGate)
	for id: String in ValleyOrientation.CRAG_OUTLAWS:
		for _k in 60:
			var st: Dictionary = v.combat_encounters.get_target_status(id)
			if not bool(st.get("alive", true)):
				break
			_face(v, (st["pos"] as Vector3) + Vector3(0.0, 0.0, 1.2), st["pos"])
			v.action_perform_melee_swing(true)
	await _frames(40)
	_face(v, by, at)
	await _physics(4)
	for _k in 6:                                  # what the dead let fall lies about the camp: it is taken up first
		if v.interact_prompt().contains(WilkinLine.words("wagon.prompt")):
			break
		v.action_context_interact()
		await _frames(10)
		_face(v, by, at)
		await _physics(4)
	var words := v.interact_prompt()
	v.action_context_interact()
	await _frames(3)
	var card: Object = v.hud_orchestrator.interaction_card
	var shown := bool(v.hud_orchestrator.is_interaction_card_open()) and l.fact(s, "tally") == 0
	if shown:
		(card.call(&"choice_button_at", 0) as Button).pressed.emit()
	await _frames(20)
	_ok(words.contains(WilkinLine.words("wagon.prompt")) and shown and l.fact(s, "tally") == 1 and l.current_step_id(s) == "barrow" and l.term_day(s) > 0 and l.status(s) == LineT.ST_ACTIVE,
		"WB2 the key opens the tally, and with it the line begins: %s" % l.aim(s, 600), [words, shown, l.facts(s), l.current_step_id(s), ValleyKeyGate.fight_on(v), v.interact_target().get("id", "none"), v.player_actor.global_position - at, v.is_in_fight()])
	await _physics(4)
	_ok(not v.interact_prompt().contains(WilkinLine.words("wagon.prompt")), "WB3 read once, it asks no more", v.interact_prompt())

	# ---- under Hollowbone
	var boy := ValleyWilkin.of(v)
	await _frames(40)
	var door := ValleyWilkin.refuge(v)
	print("       form: %s" % ("behind his door" if door != null else "in the open, no chamber in this barrow"))
	var stands := boy.root != null and is_instance_valid(boy.root)
	_ok(stands, "WB4 he is down there")
	if stands:
		var p := boy.root.global_position
		var way_in: Vector3 = v.world.dungeon_entrance_world()
		_ok(v.world.dungeon_stand_ok(p) and (door != null and ValleyWilkin.behind_door(v) or door == null and p.distance_to(way_in) > 2.0 and p.distance_to(way_in) < 14.0),
			"WB4 a body fits where he stands, %.1f m from the way down" % p.distance_to(way_in), p)
		var best: DungeonBestiary = v.world.dungeon_bestiary
		var rec: Dictionary = best.occupants.filter(func(x: Dictionary) -> bool: return bool(x.alive) and not bool(x.get("db_seated", false)))[0]      # not the king: he keeps his seat
		var was: Variant = rec.cell
		for r: Dictionary in best.occupants:
			r.hold_t = 1e9
		if door == null:
			rec.cell = best.world_to_cell(p.lerp(way_in, 0.5))
			var seen := not boy.way_clear(v)
			rec.cell = was
			_ok(seen and boy.way_clear(v), "WB5 P: one on his way back stops him, and none does not", [seen, boy.way_clear(v), best.occupants.map(func(x: Dictionary) -> Array: return [x.get("kind", "?"), best.cell_to_world(x.cell).distance_to(p), x.awake, x.alive])])
		else:
			var back: Array = (door.get(&"at") as Dictionary).get("back", [])
			var in_way := best.occupants.filter(func(x: Dictionary) -> bool: return bool(x.alive) and not bool(x.get("db_seated", false)) and back.has(String(x.room_id)))
			_ok(not in_way.is_empty(), "WB5 somebody keeps the way between his door and the way out", [back, best.occupants.map(func(x: Dictionary) -> Array: return [x.get("kind", "?"), x.room_id, x.alive, x.get("db_seated", false)])])
			if in_way.is_empty():
				rec.room_id = back[0] if not back.is_empty() else "none"      # (the row below is about his answer, not about the barrow's people)
			# WB9: behind his shut door he is seen while he speaks, on his own side of it
			var vt := ValleyTalk.of(v)
			var ear: Vector3 = door.call(&"outside")
			var seen_face: Array = []
			for plant: bool in [false, true]:
				ValleyTalk.planted_door_only = plant
				v.world.teleport_player(v.player_actor, ear + Vector3(0.0, 0.1, 0.0))
				await _frames(40)
				if boy.root.rig == null and DisplayServer.get_name() == "headless":      # (without a screen he has no body of his own accord)
					var rig := VoxelRig.new()
					boy.root.add_child(rig)
					rig.build(InnGuest.desc(&"pip"), StandardMaterial3D.new(), null)
					boy.root.set(&"_anim", RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle).fit(rig))
					boy.root.rig = rig
				boy.call(&"_place", v)
				vt.talk_to_placed(ValleyWilkin.KEY)
				await _frames(40)
				var at9: Vector3 = vt.shot.get("at", Vector3.INF)
				var mid := (ear + boy.root.global_position) * 0.5
				var his := boy.root.global_position - mid
				seen_face.append([vt.is_open(), at9 != Vector3.INF and (at9 - mid).dot(his) > 0.0, int(vt.shot.get("hidden", 7))])
				vt.close()
				await _frames(10)
			ValleyTalk.planted_door_only = false
			_ok(seen_face[0] == [true, true, 0], "WB9 behind his shut door his face is seen while he speaks", seen_face)
			_ok(seen_face[1][0] and not seen_face[1][1], "WB9 P: nobody in the picture is found", seen_face)
			var held := not boy.way_clear(v)
			for r2: Dictionary in best.occupants:
				r2.alive = false
			_ok(held and boy.way_clear(v), "WB5 P: those between his door and the way out stop him until they are dead", held)
		l.set_fact(s, "met")
		o.talk_act(s, &"send", ValleyWilkin.KEY)
		var from := p.distance_to(way_in)
		await _physics(30)
		var ran := boy.root == null or boy.root.global_position.distance_to(way_in) < from
		for _i in 1200:
			if boy.root == null:
				break
			await physics_frame
		_ok(ran and boy.root == null and l.current_step_id(s) == "home" and (door == null or bool(door.call(&"is_open"))), "WB6 he runs out by himself: %s" % l.aim(s, 600), [ran, boy.root, l.current_step_id(s)])
	l.set_fact(s, "home")
	if FlagonDoor.of(v).own_hall():
		v.atmosphere_rig.set_hour(12.0, true)
		_face(v, Vector3(60.0, float(v.world.ground_y_at(60.0, 60.0)) + 0.1, 60.0), Vector3.ZERO)
		await _frames(90)
		var fs := ValleyFireside.of(v)
		var sat: Variant = fs.figures.get("wilkin")
		var ts := o.scenes() as TalkScenes
		_ok(is_instance_valid(sat) and (sat as Node3D).global_position.y - float(FlagonDoor.of(v).entry()["door"].y) < 1.0 and ts.speaks(s, "wilkin"),
			"WB8 he sits on the settle by the Flagon's fire and has something to say", [sat, ts.speaks(s, "wilkin")])
		v.atmosphere_rig.set_hour(2.0, true)
		await _frames(90)
		_ok(not is_instance_valid(fs.figures.get("wilkin")), "WB8 and at two in the night he is in bed")
	else:
		print("       this journey's Flagon is another scene: nobody is seated")
	await _frames(60)
	_ok((wg.root == null or not is_instance_valid(wg.root)) and boy.root == null, "WB7 he is home, and the wagon is fetched")
	v.prepare_for_teardown()
	root.remove_child(v)
	v.free()
	await _frames(3)

	var v2 := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v2.apply_session_config({"orientation": "offer", "seed": 11})
	v2.autosave_root = tmp
	v2.prefs_dir = tmp
	v2.enable_autosave = false
	root.add_child(v2)
	await _frames(4)
	(LineT.of(v2.session).get(&"_slots") as Dictionary)[v2.local_slot]["status"] = LineT.ST_COMPLETE
	await _frames(60)
	_ok(ValleyWagon.of(v2).root == null and ValleyWilkin.of(v2).root == null, "WB7 a journey that had ended the older road has neither")
	v2.prepare_for_teardown()
	root.remove_child(v2)
	v2.free()
	await _frames(3)
	print("TEST wagon_and_boy %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(int(_bad > 0))
