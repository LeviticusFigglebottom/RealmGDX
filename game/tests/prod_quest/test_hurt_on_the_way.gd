extends SceneTree
## The first line and what a man on it must be told, in the valley itself, headless:
##   HU1  badly hurt, he is sent neither to the crag nor into Hollowbone: the aim names who binds wounds and where a bed is
##   HU2  the compass leads there too
##   CALL what somebody called to him over the lane goes when their talk opens
##   HU3  Maud, or Captain Torwald, says it to his face, one of them and once
##   HU4  mended, the aim is the line's own again; and sound, he hears nothing of it
##   HU5  the moment he is well the aim's place says so, for some seconds
##   EA1  who looks for the boy and asks Maud how one might earn the mare gets her on loan, with the reason; the stable's card has no such row
##   EA2  who has rid her of the crag's men gets her for good, with the reason; who has done nothing hears what it takes
##   RR1  where the word to rein in at the outlaws' camp comes, he can get off his horse, from every side: beside her, or she takes the few steps
##   RR2  after which she stands
##   godot --headless --path game --script res://tests/prod_quest/test_hurt_on_the_way.gd

const LineT := preload("res://quests/orientation/orientation_line.gd")
const LineAt := preload("res://quests/tests/line_at.gd")
const Goal := preload("res://quests/quest_goal.gd")

var _n := 0
var _bad := 0
var v: LivingValley = null
var s := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String, more: Variant = "") -> void:
	_n += 1
	print(("  [PASS] " if c else "  [FAIL] ") + id + " " + what + ("" if c else " -- " + str(more)))
	_bad += int(not c)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _stand(at: Vector2) -> void:
	v.world.teleport_player(v.player_actor, Vector3(at.x, float(v.world.ground_y_at(at.x, at.y)) + 0.1, at.y))
	v.player_actor.velocity = Vector3.ZERO
	await _frames(40)


func _health(share: float) -> void:
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp * share
	await _frames(40)


## Until the words "you are well again" have had their time, by the clock and not by frames: 20 s at the most, or HU4 is red.
func _well_said() -> void:
	var until := Time.get_ticks_msec() + 20000
	while float(ValleyOrientation.of(v).get(&"_well_s")) > 0.0 and Time.get_ticks_msec() < until:
		await process_frame


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("hurt_on_the_way")
	DirAccess.make_dir_recursive_absolute(tmp)
	v = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.apply_session_config({"orientation": "offer", "seed": 11})
	v.autosave_root = tmp
	v.prefs_dir = tmp
	v.enable_autosave = false
	root.add_child(v)
	await _frames(8)
	s = v.local_slot
	var l := LineT.of(v.session)
	var o := ValleyOrientation.of(v)
	var mo := ValleyMounts.of(v)
	var ts := o.scenes() as TalkScenes
	for f: Dictionary in v.combat_encounters._fighters:                 # nobody on the crag comes for him
		if String(f.get("faction", "")) == "crag_bandits":
			f["hold_t"] = 1e9
	await _frames(40)
	ValleyOrientation.pass_minutes(v, posmod(11 * 60 - ValleyOrientation.visible_minute(v), 1440))
	await _stand(Vector2(0.0, 80.0))

	# HU
	var due := func(who: String) -> String:            # the scene he would hear there: one that runs, else one whose time has come
		return ts.running(s, who) if ts.running(s, who) != "" else ts._due(s, who)
	var town := FlagonDoor.of(v).entry()["door"] as Vector3
	for sid: String in ["crag", "barrow"]:
		LineAt.put(l, s, sid, o)
		await _health(1.0)
		await _well_said()
		var own := l.aim(s, posmod(ValleyOrientation.visible_minute(v), 1440))
		_ok("HU4", o.goal_line() == own and due.call(ValleyMounts.MASTER_KEY) != "wilkin_hurt_maud", "sound, at '%s' he is sent on" % own, o.goal_line())
		await _health(0.17)
		var g := o.goal_line()
		_ok("HU1", g != own and g.contains(o.healer()) and o.healer() != "" and g.contains("Flagon"), "at 17 of 100 the aim is '%s'" % g, own)
		var to: Dictionary = Goal._step_place(v, s)
		_ok("HU2", not to.is_empty() and (to["pos"] as Vector3).distance_to(town) < 90.0 and (to["pos"] as Vector3).distance_to(l.place_pos(WilkinLine.PLACE[sid])) > 50.0, "the compass leads into town", to)
	_ok("HU3", due.call(ValleyMounts.MASTER_KEY) == "wilkin_hurt_maud" and due.call(ValleyOrientation.TORWALD) == "wilkin_hurt_torwald", "Maud and Torwald both would say it", [due.call(ValleyMounts.MASTER_KEY), due.call(ValleyOrientation.TORWALD)])
	var talk := ValleyTalk.of(v)
	talk.first_call({"key": ValleyOrientation.TORWALD, "pos": v.player_actor.global_position}, "You there!")
	var over: Variant = BarkLabel._by_speaker.get(ValleyOrientation.TORWALD.hash())
	_ok("CALL", is_instance_valid(over) and not (over as Node).is_queued_for_deletion(), "he calls out, and it stands over his head", over)
	talk.talking_key = ValleyOrientation.TORWALD
	var r: Dictionary = talk.talk_to(v.session.deeds.person_by_key(ValleyOrientation.TORWALD))
	var said := " ".join((r.get("lines", []) as Array).map(func(x: Dictionary) -> String: return String(x["text"])))
	_ok("CALL", not is_instance_valid(over) or (over as Node).is_queued_for_deletion(), "his talk opens, and what he called is gone from the air", over)
	_ok("HU3", said.contains("Sit down before you fall down") and said.contains(o.healer()), "Captain Torwald: '%s'" % said, r)
	await _frames(20)
	talk.choose(TalkScenes.ROW + "will")
	await _frames(20)
	talk.close()
	await _frames(20)
	_ok("HU3", due.call(ValleyMounts.MASTER_KEY) != "wilkin_hurt_maud" and due.call(ValleyOrientation.TORWALD) == "" and o.badly_hurt(), "told by one of them he does not hear it from the other", [due.call(ValleyMounts.MASTER_KEY), due.call(ValleyOrientation.TORWALD), o.badly_hurt()])
	await _health(0.5)
	_ok("HU4", o.badly_hurt(), "half mended he is not sent on yet", o.goal_line())
	await _health(0.7)
	_ok("HU5", o.goal_line() == WilkinLine.words("aim.well", {"aim": l.aim(s, posmod(ValleyOrientation.visible_minute(v), 1440))}), "the aim's place says once that he is well: '%s'" % o.goal_line(), "")
	await _well_said()
	_ok("HU4", not o.badly_hurt() and o.goal_line() == l.aim(s, posmod(ValleyOrientation.visible_minute(v), 1440)), "mended, the aim is the line's own", o.goal_line())

	# KN: what the card at the king's fall says of the way on
	LineAt.put(l, s, "flagon", o)
	var strangers := o.next_word(s)
	var ways := {}
	for sid: String in ["barrow", "clear", "home"]:
		LineAt.put(l, s, sid, o)
		ways[sid] = o.next_word(s)
	_ok("KN1", strangers == "" and ways.values().all(func(t: String) -> bool: return t != "" and t.length() <= 60) and ways["home"].contains("Marta"), "the king down, the line says where to go, and says nothing to who knows of no boy", [strangers, ways])

	# EA
	var talk_words: Dictionary = (MountData.master()["talk"] as Dictionary)["earn"]
	LineAt.put(l, s, "flagon", o)
	var none := mo.master_answer(s, "earn")
	_ok("EA2", (none["lines"] as Array)[0] == mo.named_now(talk_words["how"]) and not mo.owns_horse(s), "who has done nothing hears what it takes", none)
	LineAt.put(l, s, "crag", o)
	_ok("EA1", not mo.card_choices(s).any(func(c: Dictionary) -> bool: return String(c["id"]) == "earn"), "the stable's card does not give her away", "")
	var lent := mo.master_answer(s, "earn")
	_ok("EA1", mo.is_lent(s) and String((lent["lines"] as Array)[0]).contains("boy") and l.fact(s, "lent") == 1, "who looks for the boy gets her on loan, and why: '%s'" % (lent["lines"] as Array)[0], [lent, l.facts(s)])
	mo.take_back(s)
	LineAt.put(l, s, "flagon", o)
	l.set_fact(s, "crag")
	var given := mo.master_answer(s, "earn")
	_ok("EA2", mo.owns_horse(s) and not mo.is_lent(s) and String((given["lines"] as Array)[0]).contains("colts"), "who has rid her of the crag's men has her for good, and why: '%s'" % (given["lines"] as Array)[0], given)

	await _rein_room(mo)
	print("HURT ON THE WAY: %d/%d passed" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)


## From sixteen sides, at the paces where the word can come: how many of the places leave room to get off, and why the others do not.
func _rein_room(mo: ValleyMounts) -> void:
	var camp := ValleyWagon.of(v).root.global_position
	mo.grant_horse(s, "bramble", "earned")
	mo.saddle_horse(s)
	await _frames(20)
	var hb := mo.body(s, "bramble")
	var why := {}
	var bare: Array = []
	var tight: Array = []
	for k in 16:
		var a := TAU * k / 16.0
		var out := Vector3(sin(a), 0.0, cos(a))
		await _stand(Vector2(camp.x + out.x * 45.0, camp.z + out.z * 45.0))
		var row := ""
		var heads := -out
		for m in range(30, 72, 3):
			var c := camp + out * float(m)
			c.y = float(mo.terrain.ground_y(c.x, c.z))
			var room := mo._spot_by(hb, c, -out, Vector3(-out.z, 0.0, out.x)) != Vector3.INF
			row += "o" if room else "x"
			if not room:
				tight.append([c, heads])
				for w: String in mo.refused:
					why[w.get_slice("m ", w.get_slice_count("m ") - 1)] = int(why.get(w.get_slice("m ", w.get_slice_count("m ") - 1), 0)) + 1
		print("  INFO %3d degrees, 30 to 69 m from the wagon: %s" % [roundi(rad_to_deg(a)), row])
		if row.count("x") > 0:
			bare.append([roundi(rad_to_deg(a)), row])
	print("  INFO without room beside her: ", bare, why)
	# The way straight from the stable: here the mare stood after the word, on the side of the hill, and he could not get off.
	await _stand(Vector2(-18.2, 119.7))
	for x in 7:
		for z in 7:
			var c := Vector3(-21.2 + x, 0.0, 116.7 + z)
			c.y = float(mo.terrain.ground_y(c.x, c.z))
			var f := Vector3(sin(-0.42), 0.0, cos(-0.42))
			if mo._spot_by(hb, c, f, Vector3(-f.z, 0.0, f.x)) == Vector3.INF:
				tight.append([c, f])
	# Where there is none beside her she takes the few steps by herself, and he gets off there.
	var kept_up: Array = []
	for t: Array in tight:
		var c: Vector3 = t[0]
		await _stand(Vector2(c.x + 1.5, c.z))
		hb.place(c, atan2((t[1] as Vector3).x, (t[1] as Vector3).z))
		mo.mount(s, "bramble")
		for _i in 240:
			await physics_frame
			if v.player_actor.anim.getting_on == null and mo.is_mounted(s):
				break
		hb.place(c, atan2((t[1] as Vector3).x, (t[1] as Vector3).z))
		var got := mo.dismount(s)
		var n := 0
		while mo.is_mounted(s) and n < 480:
			await physics_frame
			n += 1
		var went := Vector2(hb.global_position.x - c.x, hb.global_position.z - c.z).length()
		print("  INFO tight at %s: %s, off after %d steps of the clock, %.1f m on" % [c, got, n, went])
		if mo.is_mounted(s) or went > 6.0:
			kept_up.append([c, got, went])
			mo.dismount(s, true)
		await _frames(150)
	_ok("RR1", not tight.is_empty() and kept_up.is_empty(), "at the %d places of 273 with no room beside her he gets off all the same" % tight.size(), kept_up)
	var rest := hb.global_position
	await _frames(120)
	_ok("RR2", hb.global_position.distance_to(rest) < 0.1, "and she stands where he got off, and walks no further", hb.global_position.distance_to(rest))
