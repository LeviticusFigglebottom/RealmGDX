extends SceneTree
## W lord play, live from New Journey (docs/cloud/w/reach/travel.md, item 4). Title -> New Journey -> "live as
## someone who is already here": the town's highest-standing resident (an officer of the realm by birth) -> the
## Living Valley; then only the interact key, the cards' buttons and standing at places.
##   L1  the war-council map table's card offers the realm decrees; Raise the taxes is enacted in the Chronicle.
##   L2  the crier's tax notice stands in the market; its card names the decree, the tax and the stall prices.
##   L3  every stall price is up by the surcharge while the decree is in force; the market grumbles as you pass.
##   L4  The decree runs out (its term set to 30 days in New Journey, nights at the inn): the notice comes down and
##       the stall prices are the market's own again.
##   (one decree per realm at a time: each decree is tried in its own New Journey)
##   L5  Muster the levies: the levy stands in a line on the green, with its card.
##   L6  Raise the town walls: a scaffold at the town's edge (its card) while the masons work (works.build_days),
##       then the finished stretch of wall with its tower (its card); the Chronicle's walls rose by one.
##   godot --headless --path game --script res://tests/w_travel/test_w_lord_live.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
## The decree's term the host sets in New Journey (politics.directive_days, the schema's minimum): short enough to
## live through at the inn.
const DECREE_DAYS := 30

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


func _wizard_journey(launcher: RealmLauncher, preset: String, seed_val: int, roster_pick: int, knobs: Dictionary = {}) -> Dictionary:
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
	menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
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


func _set_purse(v: LivingValley, cp: int) -> void:
	# The test's stake: a traveller's purse (the journey's own purse can be small).
	var s := v.session
	s.surfaces.credit_coin(v.local_slot, cp - s.surfaces.coin_of(v.local_slot))
	s.purse.reconcile(v.local_slot)


func _wayfarer_use(v: LivingValley) -> Dictionary:
	var st := ValleyWaystoneStones.find(v)
	if st == null or not st.placed.has("waystone_wayfarer"):
		return {}
	return st.placed["waystone_wayfarer"]


## The realm's collector may cross the square and put his question first (laws, "stop and ask"): paid, as a man in a hurry
## does, and the stone's card is asked for again.
func _answer_the_official(v: LivingValley, rec: Dictionary) -> void:
	for _i in 3:
		var ids := _card_ids(v)
		if not ("refuse" in ids and "pay" in ids):
			return
		_click(v, "pay")
		await _frames(4)
		var view := v.get_node_or_null(RealmArrivalsView.NODE_NAME) as RealmArrivalsView
		if view != null and view._card != null and view._card.is_open():      # his receipt
			view._card.dismiss()
		await _frames(6)
		await _stand(v, rec["use"], rec["pos"])
		await _press_action(&"interact")


## Walks up to the wayfarers' waystone, presses the interact key, picks the trip to hamlet `idx` on its card.
func _trip_via_waystone(v: LivingValley, idx: int) -> Dictionary:
	var rec := _wayfarer_use(v)
	if rec.is_empty():
		return {"ok": false, "error": "no wayfarers' stone"}
	await _stand(v, rec["use"], rec["pos"])
	await _press_action(&"interact")
	await _answer_the_official(v, rec)
	var ids := _card_ids(v)
	var rt := ValleyRoadTravel.find(v)
	var before := rt.last_trip.duplicate(true)
	if not _click(v, "trip_%d" % idx):
		return {"ok": false, "error": "no trip_%d on the card %s" % [idx, str(ids)], "ids": ids}
	for _i in 120:
		await _frames(1)
		if rt.last_trip != before and not rt.last_trip.is_empty():
			break
	await _frames(6)
	return {"ok": rt.last_trip != before, "trip": rt.last_trip.duplicate(true), "ids": ids}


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


## Whatever the road put in the way on the last trip is settled with a plain choice (the gate is T4's).
func _settle_road(v: LivingValley, rt: ValleyRoadTravel, slot: int) -> void:
	var p := rt.party_of(slot)
	if not p.is_empty():
		var kind := String(p["kind"])
		rt.road_act(slot, "flee" if kind == "road_bandits" else _resolve_choice(kind, ["pay", "escort", "ride", "refuse", "listen", "help"]))
	rt.close_card()
	await _frames(2)


func _hamlet_idx_of(v: LivingValley, key: String) -> int:
	for i in v.session.valley_map.hamlets.size():
		if String((v.session.valley_map.hamlets[i] as Dictionary).get("key", "")) == key:
			return i
	return -1


func _resolve_choice(kind: String, ids: Array[String]) -> String:
	var prefs: Dictionary = {
		"road_bandits": ["pay", "flee"], "caravan_merchant": ["escort"], "patrol_watch": ["pay", "ride", "refuse"],
		"pilgrim_news": ["listen"], "broken_wagon": ["help"],
	}
	for c: String in (prefs.get(kind, []) as Array):
		if c in ids:
			return c
	return ""


# ------------------------------------------------------------------ run

## At the war-council map table: the interact key, "Realm decrees", then the decree. Returns the realm's directive.
func _decree(v: LivingValley, directive_id: String) -> Dictionary:
	var use: Variant = ValleyGroundedProps.use_point_of(v, "war_council_table")
	if not (use is Vector3):
		return {"ok": false, "error": "no map table"}
	var gp := ValleyGroundedProps.of(v)
	await _stand(v, use, gp.placed["war_council_table"]["pos"])
	await _press_action(&"interact")
	var ids := _card_ids(v)
	if not _click(v, ValleyActivityStations.DECREES_OPEN):
		return {"ok": false, "error": "no decrees page %s" % str(ids)}
	await _frames(3)
	var ids2 := _card_ids(v)
	var b := _card_button(v, ValleyActivityStations.DECREE_PREFIX + directive_id)
	var why := b.tooltip_text if b != null else ""
	if not _click(v, ValleyActivityStations.DECREE_PREFIX + directive_id):
		v.action_close_activity_station()
		await _frames(2)
		return {"ok": false, "error": "decree %s not offered/enabled %s %s %s" % [directive_id, str(ids2), why, _card_text(v).replace("\n", " | ").left(300)]}
	await _frames(3)
	v.action_close_activity_station()
	await _frames(3)
	var lw := ValleyLordWorks.find(v)
	return {"ok": String(lw.refresh().get("kind", "")) == directive_id, "state": lw.state.duplicate()}


## Nights at the inn until the realm's decree is spent (at most `max_nights`).
func _wait_out_decree(v: LivingValley, max_nights: int) -> int:
	var lw := ValleyLordWorks.find(v)
	var n := 0
	while n < max_nights and String(lw.refresh().get("kind", "")) != "":
		var slept := await _rest_at_inn(v)
		await _frames(2)
		n += 1
		if n % 10 == 0 or slept <= 0:
			print("    night %d: slept %d min, %d days of the decree left, purse %d" % [n, slept, int(lw.state.get("days", 0)), v.session.surfaces.coin_of(v.local_slot)])
	lw.refresh()
	return n


## A fresh New Journey as the town's highest-standing resident: {launcher, valley}.
func _boot(tag: String, knobs: Dictionary = {}, purse: int = 400) -> Dictionary:
	var la := _make_launcher(tag)
	await _frames(3)
	var j: Dictionary = await _wizard_journey(la, "old_empire", 11, 0, knobs)
	var v: LivingValley = j.get("valley") as LivingValley
	_gate("L0", bool(j.get("ok", false)), "New Journey (%s) as someone already here boots the valley" % tag, str(j.get("knob", {}).get("who", "")) + str(j.get("error", "")))
	if v != null:
		await _dismiss_start_question(v)
		await _frames(10)
		_set_purse(v, purse)
	return {"launcher": la, "valley": v}


func _free(b: Dictionary) -> void:
	var la: RealmLauncher = b["launcher"]
	la.return_to_menu()
	await _frames(3)
	root.remove_child(la)
	la.free()
	await _frames(3)


func _run() -> void:
	print("== W lord play: live from New Journey ==")
	_tmp_root = OS.get_user_data_dir().path_join("w_lord_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)

	# ---- L1-L3 raise the taxes (a decree runs its Chronicle term: each decree has its own journey)
	var b1 := await _boot("tax", {"politics.directive_days": DECREE_DAYS}, 400 + DECREE_DAYS * 3 * ValleySurfaces.INN_ROOM_RATE)     # the nights at the inn are paid for
	var v: LivingValley = b1["valley"]
	if v != null:
		var lw := ValleyLordWorks.find(v)
		lw.refresh()
		var before := lw.stall_prices(8)
		var d := await _decree(v, "raise_taxes")
		_gate("L1", bool(d.get("ok", false)), "the map table's realm decrees: Raise the taxes is enacted", d.get("error", d.get("state", "")))
		if bool(d.get("ok", false)):
			await _frames(4)
			var lp := ValleyLordPlaces.find_lord(v)
			_gate("L2", lp != null and lp.shown("tax_notice") == "tax_notice", "the crier's tax notice stands in the market")
			if lp != null and lp.placed.has("tax_notice"):
				await _stand(v, (lp.placed["tax_notice"]["use"] as Vector3) + Vector3(0.0, 0.0, 0.4), lp.placed["tax_notice"]["pos"])
				await _press_action(&"interact")
				var t := _card_text(v)
				# The money word is X's: coppers.
				_gate("L2", t.contains("By order of") and t.contains("tax") and (t.contains("coppers (was") or t.contains("copper (was")), "its card names the decree, the tax and the stall prices", t.replace("\n", " | ").left(300))
				lw.close_card()
				await _frames(2)
			var after := lw.stall_prices(8)
			var up := 0
			for i in mini(before.size(), after.size()):
				if int((after[i] as Dictionary)["now"]) > int((before[i] as Dictionary)["now"]):
					up += 1
			_gate("L3", lw.applied_bp > 0 and up >= 3, "the stall prices are up while the decree is in force", "%d of %d goods dearer (%s)" % [up, after.size(), str(after.slice(0, 3))])
			# The daily price sync rewrites the stalls; the surcharge is put back on (a night at the inn).
			await _rest_at_inn(v)
			await _frames(3)
			lw.refresh()
			var after2 := lw.stall_prices(8)
			var up2 := 0
			for r: Dictionary in after2:
				if int(r["now"]) > int(r["was"]):
					up2 += 1
			_gate("L3", up2 >= 3, "after the next day's prices the surcharge still stands", str(after2.slice(0, 3)))
			var mc: Vector3 = v.world.landscape.landmarks["market_cross"]
			await _stand(v, mc + Vector3(4.0, 0.0, 4.0), mc)
			lw._grumble_t = 1000.0          # the market has had a while to talk
			lw._process(1.0)
			_gate("L3", lw.grumbles >= 1 and lw.last_grumble != "", "the market grumbles about the tax as you pass", lw.last_grumble)
			# L4: the decree runs out (the host set its term to DECREE_DAYS in New Journey): nights at the inn.
			var nights := await _wait_out_decree(v, DECREE_DAYS * 4)          # a rest at the inn runs 8 to 16 hours
			var after3 := lw.stall_prices(8)
			var back := 0
			for r: Dictionary in after3:
				if int(r["now"]) == int(r["was"]):
					back += 1
			_gate("L4", String(lw.state.get("kind", "?")) == "" and lp != null and lp.shown("tax_notice") == "", "the decree runs out: the crier's notice comes down",
				"after %d nights: directive '%s', notice '%s'" % [nights, String(lw.state.get("kind", "?")), lp.shown("tax_notice") if lp != null else "?"])
			_gate("L4", lw.applied_bp == 0 and back == after3.size() and after3.size() >= 3, "the stall prices are back to the market's own", str(after3.slice(0, 3)))
		await _free(b1)

	# ---- L5 the levy
	var b2 := await _boot("levy")
	v = b2["valley"]
	if v != null:
		var lw2 := ValleyLordWorks.find(v)
		var d2 := await _decree(v, "muster")
		_gate("L5", bool(d2.get("ok", false)), "Muster the levies is enacted", d2.get("error", ""))
		if bool(d2.get("ok", false)):
			await _frames(3)
			var lps := lw2.levy_positions()
			var green := v.world.player_spawn
			var on_green := lps.size() >= 3
			for lpos: Vector3 in lps:
				on_green = on_green and Vector2(lpos.x - green.x, lpos.z - green.z).length() < 16.0
			_gate("L5", on_green, "the levy stands in a line on the green", str(lps))
			if not lps.is_empty():
				await _stand(v, lps[0] + Vector3(0.0, 0.0, -2.0), lps[0])
				await _press_action(&"interact")
				_gate("L5", _card_text(v).contains("under arms"), "the levy's card names the realm's host", _card_text(v).replace("\n", " | ").left(200))
				lw2.close_card()
				await _frames(2)
		await _free(b2)

	# ---- L6 the wall works
	var b3 := await _boot("walls")
	v = b3["valley"]
	if v != null:
		var lw3 := ValleyLordWorks.find(v)
		var walls0 := int(lw3.refresh().get("walls", 0))
		var d3 := await _decree(v, "build_wall")
		_gate("L6", bool(d3.get("ok", false)), "Raise the town walls is enacted", d3.get("error", ""))
		var lp6 := ValleyLordPlaces.find_lord(v)
		if bool(d3.get("ok", false)) and lp6 != null:
			await _frames(3)
			_gate("L6", lp6.shown("works_rampart") == "works_scaffold", "a scaffold and a half-built course stand at the town's edge", lp6.shown("works_rampart"))
			if lp6.placed.has("works_rampart"):
				await _stand(v, (lp6.placed["works_rampart"]["use"] as Vector3) + Vector3(0.0, 0.0, 0.4), lp6.placed["works_rampart"]["pos"])
				await _press_action(&"interact")
				_gate("L6", _card_text(v).contains("Masons"), "the works' card says what is being built", _card_text(v).replace("\n", " | ").left(200))
				lw3.close_card()
				await _frames(2)
			var nights := 0
			# Cloud Z: on the merged tree a rest by day is eight hours (ValleyOrientation.after_rest), so the works take
			# more rests than nights: up to 16.
			while nights < 16 and lp6.shown("works_rampart") != "works_rampart":
				await _rest_at_inn(v)
				lw3.refresh()
				nights += 1
			var walls1 := int(lw3.refresh().get("walls", 0))
			print("    walls %d -> %d after %d nights, directive %s" % [walls0, walls1, nights, str(lw3.state.get("kind", ""))])
			_gate("L6", walls1 == walls0 + 1, "the decree raised the town's walls (walls %d -> %d)" % [walls0, walls1], str(lw3.state))
			_gate("L6", lp6.shown("works_rampart") == "works_rampart" and nights >= 1 and String(lw3.state.get("kind", "")) == "build_wall",
				"the works done, the finished wall and tower stand in the scaffold's place", "%s after %d nights" % [lp6.shown("works_rampart"), nights])
			if lp6.placed.has("works_rampart"):
				await _stand(v, (lp6.placed["works_rampart"]["use"] as Vector3) + Vector3(0.0, 0.0, 0.4), lp6.placed["works_rampart"]["pos"])
				await _press_action(&"interact")
				_gate("L6", _card_text(v).contains("stands finished"), "the town wall's card", _card_text(v).replace("\n", " | ").left(200))
				lw3.close_card()
				await _frames(2)
		await _free(b3)

	_rm_tree(_tmp_root)
	print("W_LORD_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
