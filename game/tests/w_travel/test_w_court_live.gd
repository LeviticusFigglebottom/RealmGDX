extends SceneTree
## W lord play: the court, live from New Journey (docs/cloud/w/reach/travel.md, item 4). Title -> New Journey (the
## host sets politics.law_harshness 2.0 on the wizard's knob) -> "live as someone who is already here": the town's
## highest-standing resident (its ruler's house: a station in the realm) -> the Living Valley; then only the interact
## key, the cards' buttons, standing at places and nights at the inn.
##   C1  the bench stands by the assize waystone; its card (the interact key) lists the day's cases.
##   C2  a case's card: the accused, the charge from the town's people, their kin and purse, five verdicts; the fine
##       is the data's fine x the host's law_harshness (capped).
##   C3  To the stocks: the done card; the accused kneels in the stocks on the green (its card names them); the
##       verdict is cried on the town's notice board and written in the journal and the bench's roll; the accused
##       and their people think the worse of the judge (the store's canonical judgement), the plaintiff the better.
##   C4  A fine: the accused's purse pays, the bench's share lands in the player's purse.
##   C5  Bounded: at most cases_per_day wait; after cases_per_week verdicts the bench is closed for the week.
##   C6  The stocks empty when the sentence has run (a night at the inn).
##   C7  Disruptable: a prisoner let out of the stocks (its card's button) is gone, the Free deed recorded.
##   C8  Saved: the court's state rides in CRIM (valley_court), and comes back from its save dict.
##   C9  A newcomer (a background, no station) reads the roll at the bench but is offered no case.
##   godot --headless --path game --script res://tests/w_travel/test_w_court_live.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"

var _passed := 0
var _failed := 0
var _tmp_root := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	var d := str(detail)
	var line := "[%s] %s%s" % [gid, title, ("" if d == "" else " -- " + d.left(400))]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


func _frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


static func _rm_tree(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _make_launcher(tag: String) -> RealmLauncher:
	FlagonDoor.one_verb = false      # a room is asked for on the first afternoon here (FlagonDoor.one_verb says why)
	var saves := _tmp_root.path_join(tag + "_saves")
	var prefs := _tmp_root.path_join(tag + "_prefs")
	DirAccess.make_dir_recursive_absolute(saves)
	DirAccess.make_dir_recursive_absolute(prefs)
	var launcher: RealmLauncher = (ResourceLoader.load(LAUNCHER_SCENE) as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = saves
	launcher.prefs_dir = prefs
	launcher.slot = 0
	root.add_child(launcher)
	return launcher


func _wizard_journey(launcher: RealmLauncher, preset: String, seed_val: int, roster_pick: int, knobs: Dictionary = {}, takeover: bool = true) -> Dictionary:
	var menu := launcher.menu_node
	menu.select_preset(preset)
	menu.set_world_seed(seed_val)
	var kr := {}
	for k: String in knobs:
		var r: Dictionary = menu.schema_config.set_knob(k, knobs[k])
		if not bool(r.get("ok", true)):
			return {"ok": false, "error": "knob %s: %s" % [k, str(r)]}
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)):
		return {"ok": false, "error": "watch world: " + String(booted.get("error", ""))}
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	var sid := int((roster[clampi(roster_pick, 0, roster.size() - 1)] as Dictionary)["id"])
	var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
	if not takeover:
		menu.spawn_picker.select_background(0, String(((gen["backgrounds"] as Array)[0] as Dictionary)["id"]))
		var cfg0 := menu.launch_new_world()
		await _frames(6)
		return {"ok": bool(cfg0.get("ok", false)) and launcher.active_world is LivingValley, "valley": launcher.active_world, "knob": {"who": "a newcomer"}, "cfg": cfg0}
	var people: Array = menu.spawn_picker.takeover_candidates(menu.watch_mode.ch, sid, 0)
	if people.is_empty():
		return {"ok": false, "error": "nobody to live as"}
	var who: Dictionary = people[0]
	kr = menu.choose_takeover(int(who["id"]))
	kr["who"] = "%s (%s)" % [String(who.get("name", "")), String(who.get("role", ""))]
	var cfg := menu.launch_new_world()
	await _frames(6)
	return {"ok": bool(cfg.get("ok", false)) and launcher.active_world is LivingValley, "valley": launcher.active_world, "knob": kr, "cfg": cfg}


# ------------------------------------------------------------------ the player's means

func _press_action(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


## Stands the body at `p` facing `look_at` (where a walk would bring it; the valley's tests stand the body so).
func _stand(v: LivingValley, p: Vector3, look_at: Vector3) -> void:
	var y := float(v.world.ground_y_at(p.x, p.z)) + 0.05
	v.world.teleport_player(v.player_actor, Vector3(p.x, y, p.z))
	var yaw := atan2(look_at.x - p.x, look_at.z - p.z)
	v.player_actor.rotation.y = yaw
	v.player_actor.face_yaw = yaw
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _frames(2)


func _card_button(v: LivingValley, id: String) -> Button:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null:
		return null
	for i in 24:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			return b
	return null


func _card_ids(v: LivingValley) -> Array[String]:
	var out: Array[String] = []
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not card.is_visible_in_tree():
		return out
	for i in 24:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and b.is_visible_in_tree():
			out.append(String(b.get_meta(&"choice_id", "")))
	return out


func _card_text(v: LivingValley) -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	var out: PackedStringArray = []
	if card == null:
		return ""
	var stack: Array[Node] = [card]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label and (n as Label).is_visible_in_tree():
			out.append((n as Label).text)
		elif n is RichTextLabel and (n as RichTextLabel).is_visible_in_tree():
			out.append((n as RichTextLabel).get_parsed_text())
		elif n is Button and (n as Button).is_visible_in_tree():
			out.append((n as Button).text)
		for c: Node in n.get_children():
			stack.append(c)
	return "\n".join(out)


func _click(v: LivingValley, id: String) -> bool:
	var b := _card_button(v, id)
	if b == null or b.disabled or not b.is_visible_in_tree():
		return false
	b.pressed.emit()
	return true


func _dismiss_start_question(v: LivingValley) -> void:
	for _i in 30:
		var panel := v.find_child("RoadChoicePanel", true, false)
		if panel != null and panel.is_visible_in_tree():
			(panel as RoadChoicePanel).chosen.emit("skip")
			await _frames(3)
			return
		await _frames(2)


## A night at the Flagon: stand a few steps out from its door, press the interact key and take the room on its card.
func _rest_at_inn(v: LivingValley) -> int:
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e.get("door", v.world.world_pos(Vector3(v.world.anchors.tavern_door)))
	var od: Vector3 = e.get("out_dir", Vector3(0.0, 0.0, 1.0))
	var spot := door + Vector3(od.x, 0.0, od.z).normalized() * 2.0   # under the rest's words: no words, no act (QA audit 1 item 3)
	var t0 := int(v.session.chronicle.call(&"get_tick"))
	await _stand(v, spot, spot + Vector3(od.x, 0.0, od.z))
	if FlagonDoor.of(v).own_hall():      # a journey of the town's own hall: the bed is asked for at the bar
		await preload("res://tests/life/life_journey.gd").stand_for_rest(self, v)
	await _press_action(&"interact")
	await _frames(3)
	# Lane N time (QA audit 1 item 8): the Flagon asks on a card; by night its "sleep" takes the room, by day the
	# common room's "until dusk" comes first.
	var rq := ValleyRest.of(v)
	if rq.card_open() and not rq.choice_ids().has("sleep") and (rq.choice_ids().has("wait_dusk") or rq.choice_ids().has("wait_hour")):
		rq._card.choice_selected.emit("wait_dusk" if rq.choice_ids().has("wait_dusk") else "wait_hour")   # in the hour before dusk only the hour is offered
		await _frames(3)
		await _press_action(&"interact")
		await _frames(3)
	if rq.card_open() and rq.choice_ids().has("sleep"):
		rq._card.choice_selected.emit("sleep")
		await _frames(3)
	return int(v.session.chronicle.call(&"get_tick")) - t0



# ------------------------------------------------------------------ the court

func _bench_use(v: LivingValley) -> Variant:
	var lp := ValleyLordPlaces.find_lord(v)
	if lp == null or not lp.placed.has("court_bench"):
		return null
	return lp.placed["court_bench"]


## Walks up to the bench and presses the interact key. Returns the card's choice ids.
func _open_bench(v: LivingValley) -> Array[String]:
	var rec: Variant = _bench_use(v)
	if rec == null:
		return []
	await _stand(v, (rec["use"] as Vector3) + Vector3(0.0, 0.0, 0.4), rec["pos"])
	await _press_action(&"interact")
	await _frames(2)
	return _card_ids(v)


## Rests at the inn until the bench sits (its hours), at most `max_nights`.
func _until_court_hours(v: LivingValley, ct: ValleyCourt, max_nights: int = 3) -> void:
	var n := 0
	while n < max_nights and ct.closed_why().contains("sits from"):
		await _rest_at_inn(v)
		await _frames(3)
		n += 1


## Hears one case through the cards: the bench, the case, the verdict. Returns the court's last verdict ({} if none).
## Whom the day's draw names depends on who lives in the town, and some have nobody. Then one who has people is reported.
func _someone_with_kin(ct: ValleyCourt) -> void:
	for cs: Dictionary in ct.docket():
		if not ct.kin_of(int(cs["accused"])).is_empty():
			return
	var store := ct._store()
	var ids: Array = store.persons.keys()
	ids.sort()
	for id: int in ids:
		if ct._role(store, id) in (ct.cfg().get("accused_roles", []) as Array) and not ct.kin_of(id).is_empty():
			for other: int in ids:
				if other != id and not other in ct.kin_of(id) and ct._role(store, other) != "" and ct._alive_resident(store, other):
					if not ct.add_report(id, other, "theft from %s" % store.display_name(other), "Theft", 20, 0, {}).is_empty():
						return


func _hear(v: LivingValley, ct: ValleyCourt, verdict: String, prefer_kin: bool = false) -> Dictionary:
	if prefer_kin:
		_someone_with_kin(ct)
	var ids := await _open_bench(v)
	var case_id := ""
	for id: String in ids:
		if id.begins_with("case_"):
			var cs := ct.case_by_id(int(id.substr(5)))
			if case_id == "" or (prefer_kin and not cs.is_empty() and not ct.kin_of(int(cs["accused"])).is_empty()):
				case_id = id
	if prefer_kin and case_id != "" and ct.kin_of(int(ct.case_by_id(int(case_id.substr(5)))["accused"])).is_empty():      # HARNESS: this world's accused has nobody: a neighbour is fond of him
		var acc := int(ct.case_by_id(int(case_id.substr(5)))["accused"])
		for q: int in ct._store().persons.keys():
			if q != acc and ct._alive_resident(ct._store(), q):
				ct._store().set_rel(q, acc, 700, 500, 0)
				break
	if case_id == "":
		ct.close_card()
		await _frames(2)
		return {"error": "no case on the bench card %s" % str(ids)}
	var before := ct.last_verdict
	if not _click(v, case_id):
		return {"error": "could not open " + case_id}
	await _frames(3)
	if not _click(v, "v_" + verdict):
		var t := _card_text(v)
		ct.close_card()
		await _frames(2)
		return {"error": "no v_%s on %s" % [verdict, t.replace("\n", " | ").left(200)]}
	await _frames(4)
	var r := ct.last_verdict
	var done := _card_text(v)
	_click(v, "ok")
	await _frames(3)
	if r == before:
		return {"error": "no verdict"}
	var out := r.duplicate()
	out["done_text"] = done
	return out


func _boot(tag: String, knobs: Dictionary, takeover: bool) -> Dictionary:
	var la := _make_launcher(tag)
	await _frames(3)
	var j: Dictionary = await _wizard_journey(la, "old_empire", 11, 0, knobs, takeover)
	var v: LivingValley = j.get("valley") as LivingValley
	_gate("C0", bool(j.get("ok", false)), "New Journey (%s) boots the valley" % tag, str(j.get("knob", {}).get("who", "")) + " " + str(j.get("error", "")))
	if v != null:
		await _dismiss_start_question(v)
		await _frames(10)
	return {"launcher": la, "valley": v}


func _free(b: Dictionary) -> void:
	var la: RealmLauncher = b["launcher"]
	la.return_to_menu()
	await _frames(3)
	root.remove_child(la)
	la.free()
	await _frames(3)


func _run() -> void:
	print("== W lord play, the court: live from New Journey ==")
	_tmp_root = OS.get_user_data_dir().path_join("w_court_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)

	var b1 := await _boot("judge", {"politics.law_harshness": 2.0}, true)
	var v: LivingValley = b1["valley"]
	if v != null:
		var lw := ValleyLordWorks.find(v)
		lw.refresh()
		var ct := ValleyCourt.find(v)
		var cc := ValleyCourt.cfg()
		await _until_court_hours(v, ct)
		var lp := ValleyLordPlaces.find_lord(v)
		_gate("C1", lp != null and lp.shown("court_bench") == "court_bench" and lp.shown("stocks") == "stocks", "the bench and the stocks stand in the town",
			"bench %s stocks %s" % [str(lp.placed.get("court_bench", {}).get("pos", "")), str(lp.placed.get("stocks", {}).get("pos", ""))])
		var right := ct.may_judge(v.local_slot)
		var ids := await _open_bench(v)
		var t1 := _card_text(v)
		var n_cases := 0
		for id: String in ids:
			if id.begins_with("case_"):
				n_cases += 1
		_gate("C1", bool(right.get("ok", false)) and t1.contains("The bench of") and n_cases >= 1, "the bench's card (the interact key) lists the day's cases",
			"right %s, %d cases: %s" % [str(right), n_cases, t1.replace("\n", " | ").left(300)])
		_gate("C5", n_cases <= int(cc["cases_per_day"]), "at most cases_per_day cases wait (%d)" % int(cc["cases_per_day"]), str(ids))
		# C2: a case's card
		var first := ""
		for id: String in ids:
			if id.begins_with("case_"):
				first = id
				break
		if first != "" and _click(v, first):
			await _frames(3)
			var cids := _card_ids(v)
			var ctext := _card_text(v)
			var cs := ct.case_by_id(int(first.substr(5)))
			var tm := ct.terms(cs) if not cs.is_empty() else {}
			var want_fine := mini(int(round(float(cs.get("fine_cp", 0)) * 2.0)), int(cc["fine_cap_cp"]))
			_gate("C2", cids.has("v_acquit") and cids.has("v_fine") and cids.has("v_stocks") and cids.has("v_gaol") and cids.has("v_pardon")
				and ctext.contains(String(cs.get("name", "?"))) and ctext.contains("Charged with"), "a case's card: the accused, the charge, five verdicts",
				"%s | %s" % [str(cids), ctext.replace("\n", " | ").left(300)])
			_gate("C2", absf(float(tm.get("harshness", 0.0)) - 2.0) < 0.001 and int(tm.get("fine", -1)) == want_fine and (ctext.contains(VoiceWords.money(want_fine)) or ctext.contains("%d cp" % want_fine) or ctext.contains("%d coin" % want_fine)),   # cloud Z: T's B5 words the money "coin"
				"the fine is the charge's fine x the host's law_harshness, capped", "source %s fine %s want %d" % [str(cs.get("source", "")), str(tm.get("fine", "")), want_fine])
			_click(v, "back")
			await _frames(3)
		ct.close_card()
		await _frames(2)
		# C3: to the stocks
		var tick0 := int(v.session.chronicle.call(&"get_tick"))
		var r3 := await _hear(v, ct, "stocks", true)
		_gate("C3", bool(r3.get("ok", false)) and String(r3.get("done_text", "")).contains("stocks"), "To the stocks: the bench has spoken", str(r3.get("error", r3.get("line", ""))))
		if bool(r3.get("ok", false)):
			var who := String((r3["case"] as Dictionary)["name"])
			var ins := ct.in_stocks()
			var sp: Vector3 = lp.placed["stocks"]["pos"]
			_gate("C3", String(ins.get("name", "")) == who and Vector2((ins.get("pos", Vector3.INF) as Vector3).x - sp.x, (ins.get("pos", Vector3.INF) as Vector3).z - sp.z).length() < 1.5,
				"%s kneels in the stocks on the green" % who, str(ins))
			await _stand(v, (lp.placed["stocks"]["use"] as Vector3) + Vector3(0.0, 0.0, 0.3), sp)
			await _press_action(&"interact")
			var st_text := _card_text(v)
			_gate("C3", st_text.contains(who) and st_text.contains("stocks"), "the stocks' card names who is in them", st_text.replace("\n", " | ").left(200))
			ct.close_card()
			await _frames(2)
			var sid := v.session.active_settlement_id
			var board := v.session.notice_feed.get_notice_board(v.local_slot, sid)
			var on_board := false
			for n: Variant in board:
				if str(n).contains(who) and str(n).contains("stocks"):
					on_board = true
			var j: Array = v.session.surfaces.player_state(v.local_slot).get("journal", [])
			var in_journal := false
			for e: Variant in j:
				if str(e).contains(who):
					in_journal = true
			_gate("C3", on_board and in_journal, "the verdict is cried on the notice board and written in the journal", "board %d journal %d" % [board.size(), j.size()])
			_gate("C3", int(r3.get("accused_delta", 0)) < 0 and String(r3.get("deed", "")) == "Imprison",
				"the accused thinks the worse of the judge (an Imprison deed in the town's store)", "accused %d kin %d (%s) plaintiff %d witnesses %d" % [int(r3.get("accused_delta", 0)),
				int(r3.get("kin_delta", 0)), String(r3.get("kin_names", "")), int(r3.get("plaintiff_delta", 0)), int(r3.get("witnesses", 0))])
			_gate("C3", not (r3.get("kin", []) as Array).is_empty() and int(r3.get("kin_delta", 0)) < 0 and String(r3.get("done_text", "")).contains("think the worse"),
				"the accused's people are told and think the worse of the judge (the done card says so)", "%s: %d" % [String(r3.get("kin_names", "")), int(r3.get("kin_delta", 0))])
			_gate("C3", int(r3.get("plaintiff_delta", 0)) > 0 or int((r3["case"] as Dictionary).get("plaintiff", 0)) == 0, "the plaintiff thinks the better of the judge", str(r3.get("plaintiff_delta", 0)))
			_gate("C3", int(v.session.chronicle.call(&"get_tick")) - tick0 >= int(cc["sit_minutes"]), "the case took the bench's time on the living clock",
				"%d min" % (int(v.session.chronicle.call(&"get_tick")) - tick0))
			ids = await _open_bench(v)
			var roll := _card_text(v)
			_gate("C3", roll.contains(who) and roll.contains("The roll"), "the bench's roll shows the verdict", roll.replace("\n", " | ").left(240))
			ct.close_card()
			await _frames(2)
			# C7: disruptable: let them out of the stocks (the stocks' card)
			var deeds0: int = v.session.deeds.log.size()
			await _stand(v, (lp.placed["stocks"]["use"] as Vector3) + Vector3(0.0, 0.0, 0.3), lp.placed["stocks"]["pos"])
			await _press_action(&"interact")
			var clicked := _click(v, "free")
			await _frames(4)
			var last: Dictionary = v.session.deeds.log.back() if v.session.deeds.log.size() > deeds0 else {}
			_gate("C7", clicked and ct.in_stocks().is_empty() and String(last.get("kind", "")) == "Free" and int(last.get("victim", 0)) == int(ins.get("accused", -1)),
				"%s let out of the stocks is gone from them (a Free deed)" % who, "%s %s" % [str(clicked), str(last.get("kind", ""))])
		# C4: a fine
		var purse0 := v.session.surfaces.coin_of(v.local_slot)
		var r4 := await _hear(v, ct, "fine")
		if r4.has("error") and String(r4["error"]).begins_with("no case"):
			await _rest_at_inn(v)
			await _until_court_hours(v, ct)
			purse0 = v.session.surfaces.coin_of(v.local_slot)
			r4 = await _hear(v, ct, "fine")
		var purse1 := v.session.surfaces.coin_of(v.local_slot)
		_gate("C4", bool(r4.get("ok", false)) and purse1 - purse0 == int(r4.get("coin", -1)) and int(r4.get("coin", 0)) > 0,
			"a fine: the accused's purse pays, the bench's share lands in the player's purse", "%d -> %d (%s) %s" % [purse0, purse1, str(r4.get("coin", "")), str(r4.get("error", ""))])
		# C6 / C5: nights pass, the stocks empty; the week's cap closes the bench
		var heard := 2 if bool(r4.get("ok", false)) else 1
		var nights := 0
		var stocks_empty_after := -1
		var verdicts := ["stocks", "acquit", "gaol", "fine", "acquit", "gaol"]
		var stocked := false
		while (heard < int(cc["cases_per_week"]) or (stocked and stocks_empty_after < 0)) and nights < 8:
			await _rest_at_inn(v)
			await _until_court_hours(v, ct)
			lw.refresh()
			nights += 1
			if stocked and stocks_empty_after < 0 and ct.in_stocks().is_empty():
				stocks_empty_after = nights
			if heard >= int(cc["cases_per_week"]):
				continue
			for _k in 3:
				var vd: String = "stocks" if not stocked else verdicts[heard % verdicts.size()]
				if vd == "stocks" and stocked:
					vd = "acquit"
				var r := await _hear(v, ct, vd)
				if not bool(r.get("ok", false)):
					break
				stocked = stocked or vd == "stocks"
				heard += 1
				if heard >= int(cc["cases_per_week"]):
					break
		_gate("C6", stocks_empty_after >= 1, "the stocks empty when the sentence has run", "after %d nights" % stocks_empty_after)
		var why := ct.closed_why()
		ids = await _open_bench(v)
		var any_case := false
		for id: String in ids:
			any_case = any_case or id.begins_with("case_")
		_gate("C5", heard >= int(cc["cases_per_week"]) and ct.heard_this_week(v.session.active_settlement_id) >= int(cc["cases_per_week"]) and why.contains("week") and not any_case, "after cases_per_week verdicts the bench is closed for the week",
			"heard %d, %s, %s" % [heard, why, str(ids)])
		ct.close_card()
		await _frames(2)
		# C8: saved
		var gs: GameSession = v.session.game_session
		var ad := ValleyCourt.adapter_of(v.session)
		var enc := SaveGame.encode_json_payload(ad.save_shared_dict())
		var saved := (enc["bytes"] as PackedByteArray).get_string_from_utf8()
		ad.begin_staged_load()
		var cleared := (ValleyCourt.state_of(v.session)["towns"] as Dictionary).is_empty()
		var lr := ad.load_shared_dict(SaveGame.decode_json_payload(enc["bytes"])["value"])
		var again := (SaveGame.encode_json_payload(ad.save_shared_dict())["bytes"] as PackedByteArray).get_string_from_utf8()
		_gate("C8", gs.get_subsystem("valley_court") == ad and cleared and bool(lr.get("ok", false)) and again == saved and saved.contains("roll"),
			"the court's state rides in CRIM (valley_court) and comes back from its save dict",
			"%d bytes, sub %s, cleared %s, load %s, same %s" % [saved.length(), str(gs.get_subsystem("valley_court") == ad), str(cleared), str(lr), str(again == saved)])
		await _free(b1)

	# C9: a newcomer has no seat on the bench
	var b2 := await _boot("newcomer", {}, false)
	v = b2["valley"]
	if v != null:
		ValleyLordWorks.find(v).refresh()
		var ct2 := ValleyCourt.find(v)
		await _until_court_hours(v, ct2)
		var ids2 := await _open_bench(v)
		var t2 := _card_text(v)
		var any2 := false
		for id: String in ids2:
			any2 = any2 or id.begins_with("case_")
		_gate("C9", not bool(ct2.may_judge(v.local_slot).get("ok", true)) and t2.contains("no seat") and not any2, "a newcomer reads the roll but is offered no case",
			t2.replace("\n", " | ").left(200))
		ct2.close_card()
		await _free(b2)

	_rm_tree(_tmp_root)
	print("W_COURT_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
