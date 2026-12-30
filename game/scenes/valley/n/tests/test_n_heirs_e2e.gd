extends "res://tests/life/test_life_permadeath.gd"
## Lane N, the heirs at a death (docs/cloud/n/reach/heirs.md), in an Ironman journey from New Journey. The W key to the crag camp, the outlaws, the
## number keys on the card, F5, F9, Esc, E are his. HARNESS: he is wed and has three children by the valley's own functions within a minute, their
## days of birth are set back (two grown, one small), the purse is filled; the hours until the passed-over one is out of doors are passed by code.
##   HE1 CARD   more than one is grown: the card asks who, the one with the claim first, each with name, age and claim; the small one is only named
##   HE2 KEPT   F5 and F9 change nothing, Esc does not get round it; to the title and Continue: the same question, the parent plays no further
##   HE3 CHOICE key 2 takes the younger: that heir stands at home, whole and seen, with the purse less the tenth; the last card names both
##   HE4 AFTER  F5, F9, the title and Continue: still the one he chose, and nothing is asked again
##   HE5 SHARE  the one passed over is cold when spoken to, and asks for a share; paid (E, the talk's row), it is over
##   HE6 ONE    the next death: one is grown, so nothing is asked, and the last card says the others are too small
## Planted, N_HEIRS_PLANT: deaf (HE3 red), tame (HE5 red), once (HE2 red)
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_heirs_e2e.gd [-- seed=12 preset=old_empire]

var fam: ValleyFamily = null
var slot := 0


func _asking(sec := 120.0) -> bool:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		var e := ValleyJourneysEnd.of(v)
		if e != null and e.is_asking():
			await _frames(20)
			return true
	return false


func _rows() -> Array:
	return (v.hud_orchestrator.interaction_card.get(&"_spec") as Dictionary).get("choices", []) if not LJ.card_ids(v).is_empty() else []


func _names() -> Array:
	return (fam.state(slot).get("children", []) as Array).map(func(c: Dictionary) -> String: return String(c["given_name"]))


## Wed, and three children: the valley's own wedding and births, the days in between left out.
func _family() -> void:
	ValleyOrientation.pass_minutes(v, posmod(10 * 60 - ValleyOrientation.visible_minute(v), 1440))
	await _frames(30)
	var love := 0
	for a: ValleyResidents.Agent in v.ai_director.residents.agents:
		var p := v.session.deeds.person_by_key(a.key)
		if love == 0 and p != 0 and bool(fam.court_status(slot, p)["ok"]) and not fam.not_looking(a.key) and a.age == "adult":
			love = p
	fam._ensure_suitor(slot, love)
	var s: Dictionary = (fam._live_state(slot)["suitors"] as Dictionary)[str(love)]
	s["approval"] = 100
	s["betrothed_day"] = fam.day() - 1
	var wed := fam.hold_wedding(slot)
	(fam._live_state(slot)["spouse"] as Dictionary)["wed_day"] = fam.day() - 60
	for back: int in [31, 24, 5]:
		for c: Dictionary in fam._live_state(slot)["children"]:
			c["born_day"] = fam.day() - 60
		fam.on_new_day(slot, fam.day())
		var kids: Array = fam._live_state(slot)["children"]
		(kids[-1] as Dictionary)["set_back"] = back
	for c: Dictionary in fam._live_state(slot)["children"]:
		c["born_day"] = fam.day() - int(c["set_back"])
		c.erase("set_back")
	v.session.surfaces.credit_coin(slot, 700 - fam.coin(slot))
	v.session.purse.reconcile(slot)
	await _frames(60)
	print("    staged: wed %s, children %s, born %s, purse %d, custom %s" % [str(wed.get("ok")), _names(), str((fam.state(slot)["children"] as Array).map(func(c: Dictionary) -> int: return fam.day() - int(c["born_day"]))), fam.coin(slot), FamilyHeirs.law(fam, slot)])


func _title_and_back(l: RealmLauncher) -> void:
	AutosaveManager.settle_all()
	v.request_return_to_menu()
	await _titles(l)
	v = await _continue(l)
	fam = ValleyFamily.of(v) if v != null else null
	if v != null:
		v.enable_autosave = true
		v.autosave_behind_play = true


## E beside `key`, at an hour that has them out of doors.
func _speak(key: String) -> bool:
	for h: int in [9, 11, 13, 15, 17]:
		ValleyOrientation.pass_minutes(v, posmod(h * 60 - ValleyOrientation.visible_minute(v), 1440))
		await _frames(200)
		for t in 6:
			var a := v.ai_director.residents.agent(key)
			if a == null or not a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]:
				break
			if flat(a.pos, v.player_actor.global_position) > 25.0:
				LJ.stand(v, a.pos + Vector3(3, 0, 0))
				await _frames(60)
			LJ.stand(v, a.pos + Vector3(1.1, 0, 0).rotated(Vector3.UP, t * 1.3), a.pos)
			await _frames(8)
			await LJ.press(self, v, &"interact")
			await _frames(10)
			if ValleyTalk.of(v).is_open() and ValleyTalk.of(v).talking_key == key:
				return true
			for _i in 4:
				if ValleyTalk.of(v).is_open() or v._is_any_modal_open():
					await key_out()
	return false


func key_out() -> void:
	await key(KEY_ESCAPE)
	await _frames(6)


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	FamilyHeirs.planted = OS.get_environment("N_HEIRS_PLANT")
	var j: Dictionary = await ZJ.begin(self, "n_heirs_%d" % OS.get_process_id(), String(args.get("preset", "old_empire")), int(args.get("seed", "12")), "market_craft", {"combat.permadeath": true})
	v = j.get("v")
	if not _gate("HE0", bool(j.get("ok", false)) and AutosaveManager.is_ironman_session(v.session.game_session), "an Ironman journey boots", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	v.enable_autosave = true
	v.autosave_behind_play = true
	var l: RealmLauncher = j["launcher"]
	fam = ValleyFamily.of(v)
	slot = v.local_slot
	await _frames(60)
	await _family()
	await _play(l)
	FamilyHeirs.planted = ""
	await _end(j, base_orphans)


func _play(l: RealmLauncher) -> void:
	var parent := String(fam.state(slot)["full_name"])
	var kids := _names()
	var house: String = fam.state(slot)["surname"]
	if not _gate("HE0", kids.size() == 3, "three children in the family (staged)", str(kids)):
		return
	var down := await _to_camp_and_fall()
	var asked := await _asking()
	var rows := _rows()
	var spec: Dictionary = v.hud_orchestrator.interaction_card.get(&"_spec")
	print("    the card: %s / %s\n%s\n    %s" % [spec.get("title", ""), spec.get("subtitle", ""), spec.get("body", ""), str(spec.get("facts", []))])
	for r: Dictionary in rows:
		print("    %s | %s" % [r["text"], r["hint"]])
	var share := FamilyHeirs.share_of(FamilyHeirs.purse_left(fam.coin(slot)))
	_gate("HE1", down and asked and rows.size() == 2 and String((rows[0] as Dictionary)["text"]).contains("%s %s" % [kids[0], house]) and String((rows[1] as Dictionary)["text"]).contains(kids[1])
		and String((rows[0] as Dictionary)["hint"]).contains("31 days") and String((rows[1] as Dictionary)["hint"]).contains("24 days") and String((rows[1] as Dictionary)["hint"]).contains(VoiceWords.money(share))
		and String(spec["body"]).contains(String(kids[2])) and String(spec["subtitle"]) == parent, "the card asks who, the eldest first, each with age and claim; the small one cannot be taken")
	if not asked:
		return
	var purse0 := fam.coin(slot)
	await key(KEY_F5)
	await key(KEY_F9)
	await _frames(20)
	var still := ValleyJourneysEnd.of(v).is_asking() and int(fam.state(slot)["generation"]) == 1
	await key(KEY_ESCAPE)
	await _idle(1.0)
	await _frames(60)
	for _i in 4:                                     # (Esc twice is the pause menu: it closes the same way)
		if ValleyJourneysEnd.of(v).is_asking():
			break
		await key(KEY_ESCAPE)
		await _frames(60)
	var back := ValleyJourneysEnd.of(v).is_asking()
	await _title_and_back(l)
	var again := v != null and await _asking(20.0)
	var rows2 := _rows() if v != null else []
	_gate("HE2", still and back and again and rows2.map(func(r: Dictionary) -> String: return r["id"]) == rows.map(func(r: Dictionary) -> String: return r["id"]) and int(fam.state(slot)["generation"]) == 1 and fam.coin(slot) == purse0,
		"F5, F9 and Esc change nothing; after the title and Continue the same question stands", "still %s, after Esc %s, after Continue %s, %d rows" % [still, back, again, rows2.size()])
	if not again:
		return
	await key(KEY_2)
	var carded := await _wait_card(30.0)
	var st := fam.state(slot)
	var told := ValleyJourneysEnd.of(v).told
	print("    the last card:\n%s" % String(told.get("body", "")))
	var home: Vector3 = FlagonDoor.of(v).entry()["door"]
	var tax := purse0 - FamilyHeirs.purse_left(purse0)
	_gate("HE3", carded and int(st["generation"]) == 2 and String(st["given_name"]) == String(kids[1]) and flat(v.player_actor.global_position, home) < 10.0 and v.player_actor.visible and not downed()
		and v.player_actor.hp >= v.player_actor.max_hp - 0.5 and fam.coin(slot) == purse0 - tax and String(told.get("name", "")) == parent and String(told.get("body", "")).contains(String(kids[1])),
		"key 2: %s stands at home with the purse less the tenth; the last card names both" % kids[1], "%s, purse %d -> %d, %.0f m from the door" % [st["full_name"], purse0, fam.coin(slot), flat(v.player_actor.global_position, home)])
	await key(KEY_1)
	await _frames(60)
	await key(KEY_F5)
	await key(KEY_F9)
	await _frames(60)
	var same := String(fam.state(slot)["given_name"]) == String(st["given_name"])
	await _title_and_back(l)
	await _idle(2.0)
	await _frames(60)
	_gate("HE4", same and v != null and String(fam.state(slot)["full_name"]) == String(st["full_name"]) and int(fam.state(slot)["generation"]) == 2 and v.player_actor.visible and not v._is_any_modal_open()
		and not v.session.journey.has("heir_wait"), "after F5, F9 and Continue it is still %s, and nothing is asked again" % st["given_name"])
	var first := "family_%d_%s" % [slot, String(((fam.state(slot)["children"] as Array)[0] as Dictionary)["heir_id"])]
	var met := await _speak(first)
	var t := ValleyTalk.of(v)
	var line := str((t.last_response.get("lines", []) as Array).map(func(x: Dictionary) -> String: return String(x["text"]))) if met else ""
	var ids := (t.last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"])) if met else []
	var cold: Array = HouseholdDay.sec("heirs")["cold"]
	var purse1 := fam.coin(slot)
	var is_cold := cold.any(func(c: String) -> bool: return line.contains(c))
	print("    %s: %s %s" % [kids[0], line, str((t.last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["label"])))])
	if ids.has("family:share"):
		t.panel.choice_selected.emit(t.talking, "family:share")
		await _frames(10)
	var paid := purse1 - fam.coin(slot)
	print("    paid %d: %s" % [paid, str(t.last_response.get("lines", [])).left(200)])
	for _i in 4:
		if ValleyTalk.of(v).is_open():
			await key_out()
	var warm := await _speak(first)
	var line2 := str((ValleyTalk.of(v).last_response.get("lines", []) as Array).map(func(x: Dictionary) -> String: return String(x["text"])))
	_gate("HE5", met and is_cold and paid == share and warm and not cold.any(func(c: String) -> bool: return line2.contains(c)), "%s, passed over, is cold and asks for a share; paid, it is over" % kids[0], "met %s, paid %d of %d, then %s" % [met, paid, share, line2.left(120)])
	for _i in 4:
		if ValleyTalk.of(v).is_open():
			await key_out()
	down = await _to_camp_and_fall()
	carded = await _wait_card()
	told = ValleyJourneysEnd.of(v).told if ValleyJourneysEnd.of(v) != null else {}
	_gate("HE6", down and carded and int(fam.state(slot)["generation"]) == 3 and String(fam.state(slot)["given_name"]) == String(kids[0]) and String(told.get("body", "")).contains(FamilyHeirs.word("only_grown_one", {"others": kids[2]})),
		"the next death: one is grown, nothing is asked, and the card says why", String(told.get("body", "")).right(200))
	await key(KEY_1)
	await _frames(30)
