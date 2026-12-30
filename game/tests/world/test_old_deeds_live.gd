extends SceneTree
## Cloud PR, brief item 5: what a player did in his first year is met again in year ten by whoever walks there. In the
## real LivingValley: grain given and raiders killed in the first days by the player's own ways (E at the granary, the
## combat hook), nine years run in the Chronicle, then the town walked by keys:
##   the granary's name over the prompt and its card (E), the day the town keeps on the notice board (E), what residents
##   tell on being spoken to, the annals (the Chronicle book), all four again after a save and load; a stranger (another
##   slot) reads the doer's name, not "you"; the same town where nothing was done says none of it.
##   godot --headless --path game --script res://tests/world/test_old_deeds_live.gd [-- --plant]
## --plant: the planted fault: the deeds are never done; the test must fail.

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const U := preload("res://people/tests/t_util.gd")
const OldDeeds := preload("res://people/old_deeds.gd")
const YEARS := 9


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _stand(lv: LivingValley, x: float, z: float) -> void:
	lv.world.teleport_player(lv.player_actor, Vector3(x, float(lv.world.landscape.ground_y_at(x, z)) + 0.1, z))


## Walks round `at` until E is about it: its prompt says one of `words` (a passer-by nearer than the thing has E first).
func _find(lv: LivingValley, at: Vector3, words: Array) -> bool:
	for r: float in [2.0, 3.0, 4.5]:
		for k in 8:
			var p := Vector3(at.x + cos(k * TAU / 8.0) * r, 0.0, at.z + sin(k * TAU / 8.0) * r)
			_stand(lv, p.x, p.z)
			lv.player_actor.face_yaw = atan2(at.x - p.x, at.z - p.z)
			lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
			await _settle(2)
			var pr := lv.interact_prompt()
			for w: String in words:
				if pr.contains(w):
					return true
	return false


## The interact key, through the valley's own input.
func _key_e(lv: LivingValley) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = &"interact"
		ev.pressed = down
		lv._unhandled_input(ev)
		await _settle(1)


func _press(lv: LivingValley, id: String) -> bool:
	var card: Control = lv.hud_orchestrator.interaction_card
	for i in 8:
		var b: Button = card.call(&"choice_button_at", i) as Button if card != null else null
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			b.pressed.emit()
			return true
	return false


func _card(lv: LivingValley) -> Dictionary:
	var card: Control = lv.hud_orchestrator.interaction_card
	return card.get(&"_spec") if card != null and bool(card.call(&"is_open")) else {}


func _shut(lv: LivingValley) -> void:
	lv.hud_orchestrator.close_interaction_card()
	lv.deeds_presenter.close_card()


## Everything the player meets, as text: {prompt, granary, board, tales, book}.
func _look(lv: LivingValley) -> Dictionary:
	var out := {"tales": []}
	await _find(lv, ValleyDeeds.GRANARY_POS, ["ranary", "Fire"])
	out["prompt"] = lv.interact_prompt()
	await _key_e(lv)
	var c := _card(lv)
	out["granary"] = "%s | %s" % [String(c.get("title", "")), String(c.get("body", ""))]
	_shut(lv)
	await _settle(1)
	await _find(lv, ValleyDeeds.NOTICE_BOARD_POS, ["notice board"])
	await _key_e(lv)
	c = _card(lv)
	out["board"] = "%s | %s" % [String(c.get("title", "")), JSON.stringify(c.get("facts", []))]
	# The days kept, by themselves: the board's own proclamations are worked out again on a load and need not be the same.
	out["days"] = (c.get("facts", []) as Array).filter(func(f: Dictionary) -> bool: return OldDeeds.DAYS_KEPT.values().has(String(f.get("k", ""))))
	_shut(lv)
	var t := ValleyTalk.of(lv)
	for key: String in ["rowan_ash", "torwald_reed", "wendel_marsh", "marta_quillfeather", "sunniva_vale", "maelis_thorn"]:
		var npc: int = lv.session.deeds.person_by_key(key)
		if npc == 0:
			continue
		for l: Dictionary in (t.talk_to(npc) as Dictionary).get("lines", []):
			if String(l.get("kind", "")) == "deed_consequence":
				(out.tales as Array).append(String(l.text))
		t.close()
	out["book"] = ChronicleBook.export_plain_text_from_data(lv.session.build_chronicle_book(0))
	return out


func _run() -> void:
	var plant := "--plant" in OS.get_cmdline_user_args()
	var u = U.new("old_deeds_live")
	var log_: Logger = _Log.new()
	OS.add_logger(log_)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var tmp := OS.get_user_data_dir().path_join("old_deeds_live_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(6)
	var s: ValleySession = lv.session
	lv._deeds_presenter()
	var sid := s.active_settlement_id

	# Year one: nothing is a tale yet.
	u.check(OldDeeds.granary(s.chronicle, sid, 0).is_empty() and OldDeeds.customs(s.chronicle, sid, 0).is_empty(), "before the deeds the town keeps no mark of him")
	if not plant:
		s.surfaces.credit_coin(0, 4000)
		s.purse.reconcile(0)
		for _i in 5:
			lv.deeds_presenter.buy_grain()
		await _find(lv, ValleyDeeds.GRANARY_POS, ["ranary"])
		await _key_e(lv)
		u.check(_press(lv, "deliver"), "year one: E at the granary, the grain given")
		await _settle(2)
		_shut(lv)
		lv._on_combat_hit({"defeated": true, "target_kind": "bandit", "target_id": "bandit_cleaver", "target_name": "Ironhand Cleaver",
			"spark_pos": lv.player_actor.global_position, "hp": 0.0, "max_hp": 105.0, "damage": 30.0})
		await _settle(2)
	u.check(OldDeeds.granary(s.chronicle, sid, 0).is_empty(), "the same week it is news, not a name")

	# Nine years go by in the Chronicle.
	s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + YEARS * OldDeeds.TICKS_PER_YEAR + 5 * OldDeeds.TICKS_PER_DAY)
	s.sync_all()
	ValleyOrientation.sky_to_chronicle(lv)
	await _settle(4)
	var who := String((OldDeeds.deeds(s.chronicle)[0] as Dictionary).who) if not OldDeeds.deeds(s.chronicle).is_empty() else "?"
	var first := OldDeeds.name_of(s.chronicle, OldDeeds.deeds(s.chronicle)[0], 0).get_slice(" ", 0) if who != "?" else "?"
	var a := await _look(lv)
	print("  year ten: ", JSON.stringify({"prompt": a.prompt, "granary": a.granary, "board": a.board, "tales": a.tales}, "  "))
	u.check(String(a.prompt).contains(OldDeeds.possessive(first)), "A NAME: the prompt at the granary carries his name", a.prompt)
	u.check(String(a.granary).contains("filled this house in Year"), "A NAME: the card says what he did and when", a.granary)
	u.check(String(a.board).contains("Bread Day") and String(a.board).contains("Clear Road Day"), "A CUSTOM: the board names the days the town keeps", a.board)
	u.check(not (a.tales as Array).is_empty() and (a.tales as Array).any(func(t: String) -> bool: return t.contains("nine years") or t.contains("Nine years")),
		"A WORD: residents tell of it, nine years on", a.tales)
	u.check(not (a.tales as Array).any(func(t: String) -> bool: return t.contains("ended the shortage") or t.contains("{")), "no nine-year-old news told as today's, no unfilled word", a.tales)
	u.check(String(a.book).contains("delivers") or String(a.book).to_lower().contains("grain to"), "A RECORD: the grain is still in the town's annals")
	u.check(String(a.book).to_lower().contains("slays the raiders") or String(a.book).to_lower().contains("raiders threatening"), "A RECORD: so are the raiders")

	# The kept day itself: everybody tells it.
	if who != "?":
		var d: Dictionary = OldDeeds.of_town(s.chronicle, sid)[0]
		var ahead := posmod(OldDeeds.day_of_year(int(d.tick)) - OldDeeds.day_of_year(int(s.chronicle.call(&"get_tick"))), OldDeeds.DAYS_PER_YEAR)
		if ahead > 0:
			s.chronicle.call(&"advance_days", ahead)
		var told := 0
		for npc in range(100, 120):
			told += 1 if OldDeeds.tale(s.chronicle, sid, 0, npc) != "" else 0
		u.check(told == 20, "on the day the town keeps, everyone has the tale", told)
		var other := OldDeeds.tale(s.chronicle, sid, 1, 100)
		u.check(other.contains(who) or OldDeeds.tale(s.chronicle, sid, 1, 101).contains(who), "told to a stranger, it names him", other)

	# Across a save. From eight in the morning: the valley's clock runs on while the test looks about, and who has a tale to
	# tell changes at midnight.
	var tk := int(s.chronicle.call(&"get_tick"))
	s.chronicle.call(&"run_to_tick", tk + posmod(480 - posmod(tk, 1440), 1440))
	s.sync_all()                     # the town lives the year through now, and not in the middle of the look (GT5)
	ValleyOrientation.sky_to_chronicle(lv)
	await _settle(2)
	var before := await _look(lv)
	@warning_ignore("integer_division")
	var day0 := int(s.chronicle.call(&"get_tick")) / 1440
	var path := tmp.path_join("old_deeds.rlmsav")
	var sv: Dictionary = s.save_valley(path)
	u.check(bool(sv.get("ok", false)), "saved in year ten", sv.get("error", ""))
	var ld: Dictionary = s.load_valley(path)
	u.check(bool(ld.get("ok", false)), "loaded", ld.get("error", ""))
	await _settle(4)
	var after := await _look(lv)
	@warning_ignore("integer_division")
	u.check(int(s.chronicle.call(&"get_tick")) / 1440 == day0, "still the same day, so the two looks can be compared")
	for k: String in ["prompt", "granary", "days", "tales"]:
		if JSON.stringify(before[k]) != JSON.stringify(after[k]):
			print("  differs after the load: %s\n    %s\n    %s" % [k, JSON.stringify(before[k]), JSON.stringify(after[k])])
	u.check(JSON.stringify([before.prompt, before.granary, before.days, before.tales]) == JSON.stringify([after.prompt, after.granary, after.days, after.tales]),
		"the same marks after a save and load", [after.prompt, after.tales])

	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(2)
	u.check(int(log_.call(&"error_count")) == 0, "no script errors", String(log_.call(&"first_errors", 4)))
	OS.remove_logger(log_)
	quit(u.finish())
