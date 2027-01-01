extends "res://tests/life/test_fix_defeat.gd"
## Cloud X, G107/P123: with Ironman saves on, a death ends the journey. New Journey with the rule set as the page's row sets
## it, the W key to the crag camp, and the outlaws do it.
##   PE0  an Ironman journey boots, and has its one file
##   PE1  the outlaws strike him down; within the time he lies there the file is closed: archived, and nothing to load
##   PE2  a card tells his name, how he died, his days and his deeds
##   PE3  F9 and F5 change nothing; the file cannot be written again
##   PE4  the card's one choice is the title; Continue offers no such journey, and another journey's save is untouched
##   PH1  a second journey, with two children in the family (staged through the sim's own birth): the fall asks who takes up the road (key 2), the
##        heir stands at home whole, the card names both, and the death is in the file at once
##   PH2  to the title and Continue: the heir, not the parent; no undoing
##   PH3  leaving while he lies there does not undo it either (the heir again takes over, generation 3 or the end)
##   PV1  a third journey, struck down in the Sunken Vault (the blow staged): the same end, and the card says where
##   PN1  without the rule the same fall is the old situation (no end, he wakes): the default stays
##   PLANTED: the check of PE1 run before the fall must say "open"; run it as `-- plant=spare` (the rule taken off after the
##        boot) and PE1, PE2 and PE4 go red
##   godot --headless --path game --script res://tests/life/test_life_permadeath.gd

func _closed(l: RealmLauncher, wid: String) -> Dictionary:
	var am := AutosaveManager.new(null, l.saves_root, true)
	var gs := GameSession.new(0, "", true)
	var ld := am.load_latest_good(gs, wid)
	return {"closed": am.is_ironman_closed(wid), "loads": bool(ld.get("ok", false)), "code": String(ld.get("code", ""))}


func _to_camp_and_fall() -> bool:
	await go(LOOKOUT, 3.0)
	await go(CAMP, 6.0)
	return await stand_until_down()


func _wait_card(sec := 120.0) -> bool:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	var last := Time.get_ticks_usec()
	var longest := 0
	while Time.get_ticks_msec() < end:
		await process_frame
		longest = maxi(longest, Time.get_ticks_usec() - last)
		last = Time.get_ticks_usec()
		var e := ValleyJourneysEnd.of(v)
		if e != null and e.is_card_open():
			print("    longest frame from the fall to the card: %d ms (told, not judged: the box is shared)" % (longest / 1000))
			return true
	return false


func _titles(l: RealmLauncher) -> bool:
	for _i in 1200:
		await process_frame
		if l.active_world == null and l.menu_node != null and l.menu_node.visible:
			return true
	return false


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var iron := {"combat.permadeath": true}

	# ---- without the rule: the situation it always was ----
	var j: Dictionary = await ZJ.begin(self, "life_pd", "old_empire", 11, "market_craft", {})
	v = j.get("v")
	if not _gate("PN0", bool(j.get("ok", false)), "a journey without the rule boots", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	await _frames(60)
	var l: RealmLauncher = j["launcher"]
	v.enable_autosave = true
	v.autosave_behind_play = true      # as in a window: the save is read behind the card
	await key(KEY_F5)
	await _frames(10)
	var plain := v.quick_save_path()
	var down := await _to_camp_and_fall()
	var w := await fall_and_wake("plain")
	_gate("PN1", down and not w.is_empty() and not ValleyJourneysEnd.is_over(v) and v.enable_autosave, "without the rule a defeat is a situation", str(w.get("plan", {})).left(160))
	l.return_to_menu()
	await _titles(l)
	_gate("PN2", FileAccess.file_exists(plain), "its quick save is kept", plain.get_file())
	var plain_len := FileAccess.get_file_as_bytes(plain).size()

	# ---- the end ----
	v = await _again(l, iron, 11)
	if not _gate("PE0", v != null and AutosaveManager.is_ironman_session(v.session.game_session), "an Ironman journey boots"):
		await _end(j, base_orphans)
		return
	v.enable_autosave = true
	v.autosave_behind_play = true      # as in a window: the save is read behind the card
	await _frames(60)
	v.request_valley_autosave(AutosaveManager.TRIGGER_EXIT, "", true, {"force": true, "background": false})
	var wid := v.session.game_session.world_id
	var c0 := _closed(l, wid)
	_gate("PE0", bool(c0.loads) and not bool(c0.closed), "its one file is there and open (PLANTED: PE1's check says so)", str(c0))
	if OS.get_cmdline_user_args().has("plant=spare"):
		v.session.game_session.ironman = false
		(v.session.game_session.config_overrides as Dictionary).erase("combat.permadeath")
	var who := String(ValleyFamily.of(v).state(v.local_slot).get("full_name", ""))
	down = await _to_camp_and_fall()
	var sealed_down := false
	for _f in 200:
		await _frames(1)
		if bool(_closed(l, wid).closed):
			sealed_down = downed()
			break
	var c1 := _closed(l, wid)
	_gate("PE1", down and bool(c1.closed) and not bool(c1.loads) and sealed_down, "the file is closed while he lies there", "%s, while down %s" % [str(c1), str(sealed_down)])
	var carded := await _wait_card()
	var e := ValleyJourneysEnd.of(v)
	var told: Dictionary = e.told if e != null else {}
	print("    the card:\n%s" % String(told.get("body", "")))
	_gate("PE2", carded and String(told.get("name", "")) == who and who != "" and String(told.get("body", "")).contains(who) and int(told.get("days", 0)) >= 1
		and String(told.get("body", "")).contains("outlaw"), "a card tells who he was and how he died", str(told).left(200))
	await key(KEY_F9)
	await key(KEY_F5)
	await _frames(20)
	var wr := v.request_valley_autosave(AutosaveManager.TRIGGER_EXIT, "", true, {"force": true, "background": false})
	var c2 := _closed(l, wid)
	_gate("PE3", bool(c2.closed) and not bool(c2.loads) and not bool(wr.get("saved", false)) and ValleyJourneysEnd.is_over(v), "neither F9 nor F5 nor a save on leaving brings him back", str(c2))
	if carded:
		LJ.press_card(v, "on")
	var titled := await _titles(l)
	var offered := l.menu_node.discovered_saves.filter(func(s: Dictionary) -> bool: return String(s.get("world_id", "")) == wid)
	_gate("PE4", titled and offered.is_empty() and FileAccess.get_file_as_bytes(plain).size() == plain_len, "the title; the journey is on no list, the other journey's save is untouched",
		"title %s, %d of its saves offered, the other %d bytes (%d)" % [str(titled), offered.size(), FileAccess.get_file_as_bytes(plain).size(), plain_len])

	# ---- with an heir ----
	if not titled:
		l.return_to_menu()
		await _titles(l)
	v = await _again(l, iron, 12)
	if v == null:
		_gate("PH0", false, "a second Ironman journey boots")
		await _end(j, base_orphans)
		return
	v.enable_autosave = true
	v.autosave_behind_play = true      # as in a window: the save is read behind the card
	await _frames(60)
	var fam := ValleyFamily.of(v)
	var slot := v.local_slot
	var parent := String(fam.state(slot).get("full_name", ""))
	var b1 := _child(fam, slot, "Wynn")
	var b2 := _child(fam, slot, "Hale")
	print("    staged: two children in the family %s" % str([b1, b2]).left(300))
	_gate("PH0", (fam.state(slot).get("children", []) as Array).size() == 2, "two children in the family (staged)")
	FamilyHeirs.planted = OS.get_environment("N_HEIRS_PLANT")      # "beside" (the choice is saved beside a save in flight, and lost): PH2 and PH3 red
	down = await _to_camp_and_fall()
	# Since lane N's heirs (docs/cloud/n/reach/heirs.md) two grown children are a question, and he answers it by key: before the last card, not instead of it.
	var asked := false
	for _i in 7200:
		await process_frame
		var asks := ValleyJourneysEnd.of(v)
		if asks != null and asks.is_asking():
			await _frames(10)
			asked = true
			await key(KEY_2)
			break
	_gate("PH1", asked, "with two of age he is asked who takes up the road")
	carded = await _wait_card()
	var heir := String(fam.state(slot).get("full_name", ""))
	told = ValleyJourneysEnd.of(v).told if ValleyJourneysEnd.of(v) != null else {}
	print("    the card:\n%s" % String(told.get("body", "")))
	var home: Vector3 = FlagonDoor.of(v).entry()["door"]
	var wid2 := v.session.game_session.world_id
	_gate("PH1", down and carded and int(fam.state(slot).get("generation", 1)) == 2 and heir != parent and String(told.get("name", "")) == parent and String(told.get("heir", "")) == heir
		and not downed() and flat(v.player_actor.global_position, home) < 10.0 and v.player_actor.hp >= v.player_actor.max_hp - 0.5, "the heir takes up the road at home, whole; the card names both",
		"%s -> %s, hp %.0f of %.0f, %.0f m from the door" % [parent, heir, v.player_actor.hp, v.player_actor.max_hp, flat(v.player_actor.global_position, home)])
	LJ.press_card(v, "on")
	await _frames(120)
	AutosaveManager.settle_all()
	l.return_to_menu()
	await _titles(l)
	v = await _continue(l)
	var g2 := ValleyFamily.of(v).state(slot) if v != null else {}
	_gate("PH2", v != null and v.session.game_session.world_id == wid2 and int(g2.get("generation", 1)) == 2 and String(g2.get("full_name", "")) == heir, "Continue finds the heir, not the parent",
		"generation %d, %s" % [int(g2.get("generation", 0)), String(g2.get("full_name", ""))])
	if v != null:
		v.enable_autosave = true
		await _frames(60)
		down = await _to_camp_and_fall()
		var lay := downed()
		v.request_return_to_menu()                 # out by the menu while he lies there
		await _titles(l)
		var c3 := _closed(l, wid2)
		var v3 := await _continue(l) if not bool(c3.closed) else null
		var g3 := int(ValleyFamily.of(v3).state(slot).get("generation", 1)) if v3 != null and v3.session.game_session.world_id == wid2 else -1
		_gate("PH3", down and lay and (bool(c3.closed) or g3 == 3), "leaving while he lies there undoes nothing", "closed %s, generation %d" % [str(c3.closed), g3])
	await _vault_end(l, iron)
	await _end(j, base_orphans)


func _vault_end(l: RealmLauncher, iron: Dictionary) -> void:
	l.return_to_menu()
	await _titles(l)
	v = await _again(l, iron, 13)
	if not _gate("PV0", v != null and AutosaveManager.is_ironman_session(v.session.game_session), "a third Ironman journey boots"):
		return
	v.enable_autosave = true
	v.autosave_behind_play = true      # as in a window: the save is read behind the card
	await _frames(60)
	var wid := v.session.game_session.world_id
	(l.get("_world_host") as Node).child_entered_tree.connect(func(n: Node) -> void:
		if "player_session_override" in n:
			n.set("player_session_override", 1))
	l.travel_to_realm("dungeon")
	await _frames(40)
	var d := l.active_world
	for _i in 600:
		if d.get("vault_fight") != null and d.get("vault_hero") != null:
			break
		await _frames(1)
	await _frames(10)
	(d.get("vault_hero") as RigActor)._down()      # staged: the last blow
	for _i in 1200:
		await _frames(1)
		if l.active_world is LivingValley and (l.active_world as LivingValley).player_actor != null:
			break
	v = l.active_world as LivingValley
	if v == null:
		_gate("PV1", false, "the fall in the Vault brings him to his end")
		return
	var carded := await _wait_card()
	var body := String(ValleyJourneysEnd.of(v).told.get("body", "")) if ValleyJourneysEnd.of(v) != null else ""
	print("    the card:\n%s" % body)
	_gate("PV1", carded and bool(_closed(l, wid).closed) and body.contains("Sunken Vault"), "struck down in the Vault: the same end, told where it was", str(_closed(l, wid)))


## The next journey in the same launcher, by the wizard's own steps.
func _again(l: RealmLauncher, knobs: Dictionary, seed_val: int) -> LivingValley:
	var menu := l.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(seed_val)
	for k: String in knobs:
		menu.schema_config.set_knob(k, knobs[k])
	ZJ._wizard_rest(l, "market_craft")
	await _frames(6)
	return l.active_world as LivingValley


func _continue(l: RealmLauncher) -> LivingValley:
	l.menu_node.refresh_save_discovery()
	l.menu_node.trigger_continue()
	for _i in 1800:
		await process_frame
		if l.active_world is LivingValley and (l.active_world as LivingValley).player_actor != null:
			await _frames(30)
			return l.active_world as LivingValley
	return null


func _child(fam: ValleyFamily, slot: int, nm: String) -> Dictionary:
	return fam.submit(slot, &"family_welcome_child", {"child_name": nm, "allow_adoption": true})
