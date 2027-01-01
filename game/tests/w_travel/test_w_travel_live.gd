extends SceneTree
## W travel, live from New Journey (docs/cloud/w/reach/travel.md). Title -> New Journey wizard (travel.encounter_rate
## 3.0 set on the wizard's knob, the player's own setting) -> the Living Valley through the launcher; then only the
## player's means: the interact key (InputMap `interact` through Input.parse_input_event), the interaction card's
## choice buttons, standing at places (the body set where a walk would bring it).
##   T1  the wayfarers' waystone's card lists the roads (distance, hours, risk) for the slot.
##   T2  a trip from the card: the clock runs the trip's hours, the destination's ground is built, the body stands on
##       its road in, the TRVL history has the trip (mode road), the journal has it.
##   T3  news on arrival: a card naming the place, the date, what was heard and how the market compares.
##   T4  the road: over several trips an encounter is met in the walked world (a party on the road with its card);
##       a choice resolves it with consequences (purse / fines / standing / Chronicle) and the outcome is saved
##       in the trip.
##   T5  the counting house in the market: deposit (purse down, deposit up, over the CommandBus), a letter of
##       credit drawn at one branch and cashed at another, a loan, and its default after its day posts a bounty
##       (M8) and a fine on the slot's name (the watch then wants it).
##   T6  the ferry by the jetty: tied up at night; by day the crossing to the lakeland hamlet costs its fare,
##       is shorter than the road and meets nothing on the way.
## Two journeys (QA audit 2 #2: a trip that ends on Belorgard's own square under another town's name is no trip).
##   The first with the wide country on (REALM_REGION=1), the only place a player has trips: T1-T4 and the ferry (T6).
##       The trip ends at that town (`T2` measures where the body stands), and the way on or back is from its road post.
##   The second with the country off, as shipped, for the counting house (T5): the valley's waystone offers no trip
##       (T7), and the other branch's table is reached by the developer's rebuild (ValleyRoadTravel.rebuild_trips), since
##       only Belorgard's market has a table a player can stand at, whichever way the switch is.
##   godot --headless --path game --script res://tests/w_travel/test_w_travel_live.gd

const StallHand := preload("res://tests/life/stall_hand.gd")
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


func _wizard_journey(launcher: RealmLauncher, preset: String, seed_val: int, roster_pick: int) -> Dictionary:
	var menu := launcher.menu_node
	menu.select_preset(preset)
	menu.set_world_seed(seed_val)
	var kr: Dictionary = menu.schema_config.set_knob("travel.encounter_rate", 3.0)
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)):
		return {"ok": false, "error": "watch world: " + String(booted.get("error", ""))}
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	var sid := int((roster[clampi(roster_pick, 0, roster.size() - 1)] as Dictionary)["id"])
	var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
	menu.spawn_picker.select_background(0, String(((gen["backgrounds"] as Array)[0] as Dictionary)["id"]))
	var cfg := menu.launch_new_world()
	await _frames(6)
	return {"ok": bool(cfg.get("ok", false)) and launcher.active_world is LivingValley, "valley": launcher.active_world, "knob": kr, "cfg": cfg}


# ------------------------------------------------------------------ the player's means

## Esc until no card or panel is open (Esc is bound to ui_cancel, menu_back and dialogue_close).
func _esc_out(v: LivingValley) -> void:
	for _i in 6:
		if not v._is_any_modal_open():
			return
		for act: StringName in [&"dialogue_close", &"ui_cancel"]:
			await _press_action(act)
			if not v._is_any_modal_open():
				return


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
	for _i in 1800:                                  # the country holds him until the ground there is live: no key acts till then
		if not v.world.is_held(v.player_actor):
			break
		await _frames(1)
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
	if StallHand.is_open(v):
		out.assign(Array(StallHand.ids(v)))
		return out
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not card.is_visible_in_tree():
		return out
	for i in 24:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and b.is_visible_in_tree():
			out.append(String(b.get_meta(&"choice_id", "")))
	return out


func _card_text(v: LivingValley) -> String:
	var card: Node = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	var out: PackedStringArray = []
	if StallHand.is_open(v):
		card = StallHand.window(v)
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
	if StallHand.is_open(v):
		return StallHand.press(v, id)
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


## Where the roads are read from: the road post of the country's town he is in, else Belorgard's wayfarers' waystone.
func _wayfarer_use(v: LivingValley) -> Dictionary:
	var post := ValleyRoadTravel.of(v).town_post(v.world.hamlet_index_at(v.player_actor.global_position)) if v.world.region != null else {}
	if not post.is_empty():
		return post
	var st := ValleyWaystoneStones.find(v)
	if st == null or not st.placed.has("waystone_wayfarer"):
		return {}
	return st.placed["waystone_wayfarer"]


## Walks up to the wayfarers' waystone, presses the interact key, picks the trip to hamlet `idx` on its card.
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


func _trip_via_waystone(v: LivingValley, idx: int) -> Dictionary:
	var rec := _wayfarer_use(v)
	if rec.is_empty():
		return {"ok": false, "error": "no wayfarers' stone"}
	await _stand(v, rec["use"], rec["pos"])
	for _i in 3600:                                  # off the ferry the ground may still be coming: nobody can press a key before he stands
		if not v.world.is_held(v.player_actor):
			break
		await _frames(1)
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
	for _i in 1800:                                  # the country holds him until the ground there is live
		if not v.world.is_held(v.player_actor):
			break
		await _frames(1)
	await _frames(20)
	return {"ok": rt.last_trip != before, "trip": rt.last_trip.duplicate(true), "ids": ids}


## A night at the Flagon: stand a few steps out from its door, press the interact key and take the room on its card.
func _rest_at_inn(v: LivingValley) -> int:
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e.get("door", v.world.world_pos(Vector3(v.world.anchors.tavern_door)))
	var od: Vector3 = e.get("out_dir", Vector3(0.0, 0.0, 1.0))
	var spot := door + Vector3(od.x, 0.0, od.z).normalized() * 2.0   # under the rest's words: no words, no act (QA audit 1 item 3)
	var t0 := int(v.session.chronicle.call(&"get_tick"))
	await _stand(v, spot, spot + Vector3(od.x, 0.0, od.z))
	if FlagonDoor.of(v).own_hall() and not AwayTown.is_away(v):      # a journey of the town's own hall: the bed is asked for at the bar
		await preload("res://tests/life/life_journey.gd").stand_for_rest(self, v)
	if AwayTown.is_away(v):              # another town's inn: its own card has the beds, for the evening
		var rest := ValleyRest.of(v)
		if rest.open_wait() and rest.choice_ids().has("wait_dusk"):
			rest._card.choice_selected.emit("wait_dusk")
			await _frames(3)
		elif rest.card_open():
			rest._card.choice_selected.emit("leave")
			await _frames(3)
		# Whoever stands beside him has the key: he goes where the words are the inn's own.
		var bar := FlagonDoor.of(v).rest_point(Vector3.ZERO)
		var bed: Vector3 = FlagonHall.of(v).at("bed")
		for i in 40:
			var a := float(i) * 2.4
			var by := bar + Vector3(cos(a), 0.0, sin(a)) * minf(0.05 * float(i), 1.2)
			await _stand(v, by, bed)
			await _frames(15)
			if v.hud.prompt_text().contains("Take a room"):
				break
		await _press_action(&"interact")
		await _frames(3)
		_click(v, "beds")
		await _frames(3)
		for id: String in _card_ids(v):
			if id.begins_with("buy:") and _click(v, id):
				break
		await _frames(3)
		_click(v, "leave")
		await _frames(3)
		return int(v.session.chronicle.call(&"get_tick")) - t0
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

func _run() -> void:
	print("== W travel: live from New Journey ==")
	_tmp_root = OS.get_user_data_dir().path_join("w_travel_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	OS.set_environment("REALM_REGION", "1")
	if not OS.get_cmdline_user_args().has("--bank"):      # -- --bank: the second journey only, while working on it
		await _the_roads()
	OS.set_environment("REALM_REGION", "0")
	await _the_bank()
	_rm_tree(_tmp_root)
	print("W_TRAVEL_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)


func _the_roads() -> void:
	print("-- the wide country on --")
	var la := _make_launcher("a")
	await _frames(3)
	var j: Dictionary = await _wizard_journey(la, "old_empire", 11, 0)
	var v: LivingValley = j.get("valley") as LivingValley
	_gate("T0", bool(j.get("ok", false)) and bool((j.get("knob", {}) as Dictionary).get("ok", true)), "New Journey boots the valley (encounter rate set in the wizard)", j.get("cfg", {}).get("error", ""))
	if v == null:
		return
	await _dismiss_start_question(v)
	await _frames(10)
	var s := v.session
	var slot := v.local_slot
	var rt := ValleyRoadTravel.find(v)
	_set_purse(v, 600)
	var home_sid := s.active_settlement_id
	var lake_idx := int(rt._ferry_ends()[1])      # the ferry's town; the trip goes to another
	var town_idx := -1
	for i in s.valley_map.hamlets.size():
		if i != 0 and i != lake_idx and v.world.hamlet_in_country(i) and town_idx < 0:
			town_idx = i
	var home_idx := _hamlet_idx_of(v, "hub_meadow")
	var town_sid := int((s.valley_map.hamlets[town_idx] as Dictionary)["settlement_id"])

	# ---- T1 the waystone's card
	var rec := _wayfarer_use(v)
	await _stand(v, rec["use"], rec["pos"])
	await _press_action(&"interact")
	await _answer_the_official(v, rec)
	var ids := _card_ids(v)
	var txt := _card_text(v)
	_gate("T1", ids.has("trip_%d" % town_idx) and txt.contains(s.settlement_name(town_sid)) and txt.contains("km"),
		"the wayfarers' waystone's card offers the roads with distance and hours", "%s | %s" % [str(ids), txt.left(200)])
	v.pillar_hub.close_card()
	await _frames(3)

	# ---- T2/T3 a trip and its news
	var tick0 := ValleyOrientation.visible_minute(v)      # the minute the player sees; the Chronicle steps by the hour
	var hist0 := (s.travel_history_by_slot.get(slot, []) as Array).size()
	var r := await _trip_via_waystone(v, town_idx)
	var trip: Dictionary = r.get("trip", {})
	var tick1 := ValleyOrientation.visible_minute(v)
	var hist: Array = s.travel_history_by_slot.get(slot, [])
	_gate("T2", bool(r.get("ok", false)) and s.active_settlement_id == town_sid and int(s.slot_locations.get(slot, 0)) == town_sid,
		"the trip from the card brings the slot to %s" % s.settlement_name(town_sid), r.get("error", ""))
	_gate("T2", tick1 - tick0 >= int(trip.get("minutes", 0)) and int(trip.get("minutes", 0)) >= 60,
		"the living clock ran the trip's hours", "%d -> %d (%d min)" % [tick0, tick1, int(trip.get("minutes", 0))])
	var stone := _wayfarer_use(v)
	var at := v.player_actor.global_position
	_gate("T2", not stone.is_empty() and Vector2(at.x - (stone["pos"] as Vector3).x, at.z - (stone["pos"] as Vector3).z).length() < 6.0,
		"the body stands on the destination's road in, by its road post", "%s vs %s" % [str(at), str(stone.get("pos"))])
	var town_at: Vector2 = RegionPlaces.by_idx(v.world.hamlet_places, town_idx)["pos"]
	_gate("T2", v.world.region != null and v.world.hamlet_index_at(at) == town_idx and Vector2(at.x, at.z).distance_to(town_at) < 400.0 and Vector2(at.x, at.z).length() > 400.0,
		"and that is at %s itself, not on Belorgard's square" % s.settlement_name(town_sid), "%s, the town at %s, Belorgard %.0f m away" % [str(at), str(town_at), Vector2(at.x, at.z).length()])
	_gate("T2", hist.size() == hist0 + 1 and String((hist.back() as Dictionary).get("mode", "")) == "road" and int((hist.back() as Dictionary).get("to_id", 0)) == town_sid,
		"the TRVL history keeps the trip (mode road)", hist.back() if not hist.is_empty() else {})
	var met: Array[Dictionary] = []
	var news_seen := false
	var road_resolved := false
	# Trips back and forth until the road has been met (the encounter roll is the session's, seeded).
	var legs := 0
	var cur_trip := trip
	while legs < 10:
		var enc := String(cur_trip.get("encounter", "none"))
		# Cloud Z: the wild director (cloud Y) chooses who is met; W stages its road scene for the director's kind through
		# director_stage (data/travel/road_travel_live.json). A kind W does not stage (a duel, a beast) is the News
		# card's line only, so the road is met in the walked world when the director's kind maps onto a W scene.
		var want := String(ValleyRoadTravel.cfg("director_stage").get(enc, enc))
		if enc != "none" and want in ValleyRoadTravel.ENCOUNTER_KINDS:
			var party := rt.party_of(slot)
			var kind := String(party.get("kind", ""))
			var card_ids := _card_ids(v)
			var pos_ok := not party.is_empty() and Vector2((party["pos"] as Vector3).x - v.player_actor.global_position.x, (party["pos"] as Vector3).z - v.player_actor.global_position.z).length() < 16.0
			var fighters_ok := kind != "road_bandits" or (party["fighters"] as Array).size() >= 1
			_gate("T4", kind == want and String(cur_trip.get("stage", "")) == want and pos_ok and fighters_ok and not card_ids.is_empty(),
				"the road is met in the walked world: the director's %s stands on the road as %s with its card" % [enc, want], "%s %s" % [str(card_ids), str(party)])
			# The card closed and opened again with the interact key at the party.
			rt.close_card()
			await _frames(2)
			await _stand(v, v.player_actor.global_position, party["pos"])
			await _stand(v, (party["pos"] as Vector3) + (v.player_actor.global_position - (party["pos"] as Vector3)).normalized() * 3.0, party["pos"])
			await _press_action(&"interact")
			card_ids = _card_ids(v)
			var choice := _resolve_choice(kind, card_ids)
			var purse0 := s.purse.coin(slot)
			var bounty0 := int(s.surfaces.player_state(slot).get("bounty", 0))
			_gate("T4", choice != "" and _click(v, choice), "the interact key reopens the party's card; '%s' is chosen" % choice, str(card_ids))
			await _frames(4)
			var oc: Dictionary = rt.last_outcome
			var purse1 := s.purse.coin(slot)
			var hl: Dictionary = (s.travel_history_by_slot.get(slot, []) as Array).back()
			var consequence := purse1 != purse0 or int(s.surfaces.player_state(slot).get("bounty", 0)) != bounty0 or oc.has("faction") or String(oc.get("outcome", "")) == "listened"
			_gate("T4", String(hl.get("encounter_outcome", "")) not in ["", "met", "none"] and consequence and rt.party_of(slot).is_empty(),
				"the choice resolves the road with its consequence, saved in the trip", "%s purse %d->%d out=%s" % [String(hl.get("encounter_outcome", "")), purse0, purse1, str(oc).left(200)])
			road_resolved = true
			met.append({"kind": kind, "outcome": String(hl.get("encounter_outcome", ""))})
		var t := _card_text(v)
		if t.contains("News on arrival") and t.contains(s.settlement_name(s.active_settlement_id)):
			news_seen = true
			# AUDIT_2 #9: "It is y  5 m07." on the card: the date is said in words.
			_gate("T3", t.contains("Year") and RegEx.create_from_string("(?i)\\by ?\\s*\\d+ m\\d").search(t) == null, "the card's date is in words", t.left(160))
		rt.close_card()
		await _frames(2)
		if road_resolved:
			break
		var back_idx := home_idx if s.active_settlement_id == town_sid else town_idx
		var r2 := await _trip_via_waystone(v, back_idx)
		cur_trip = r2.get("trip", {})
		print("    leg %d: %s enc=%s %s" % [legs + 1, str(cur_trip.get("to_name", "?")), str(cur_trip.get("encounter", "?")), str(r2.get("error", ""))])
		legs += 1
	_gate("T3", news_seen, "a News on arrival card names the place, the date, what was heard and the market")
	_gate("T4", road_resolved, "over %d legs the road was met and resolved" % (legs + 1), str(met))

	# ---- T6 the ferry (from Belorgard to the lakeland hamlet and back)
	if s.active_settlement_id != home_sid:
		await _trip_via_waystone(v, home_idx)
		await _settle_road(v, rt, slot)
	_set_purse(v, 300)
	var lake_sid := int((s.valley_map.hamlets[lake_idx] as Dictionary)["settlement_id"])
	# By day: the ferry runs (nights at the inn until it does).
	var guard := 0
	while not bool(rt.ferry_status(slot).get("open", false)) and guard < 4:
		await _rest_at_inn(v)
		guard += 1
		var h6 := posmod(ValleyOrientation.visible_minute(v), 1440)
		print("    before the ferry: %02d:%02d, %s" % [h6 / 60, h6 % 60, String(rt.ferry_status(slot).get("why", ""))])
	# The bed was not had (the night itself is test_night_in_the_hall's, T): he waits for the boat by the wait's own rule, as on the far shore.
	var dark := posmod(ValleyOrientation.visible_minute(v), 1440)
	if dark < 7 * 60 or dark > 18 * 60:
		ValleyOrientation.pass_minutes(v, posmod(9 * 60 - dark, 1440))
		await _frames(30)
	var tp6 := rt.ensure_places()
	var fu: Variant = tp6.use_point("ferry_landing") if tp6 != null else null
	_gate("T6", fu is Vector3, "the ferry landing stands by the jetty")
	if fu is Vector3:
		await _stand(v, (fu as Vector3) + Vector3(0.0, 0.0, 0.6), tp6.placed["ferry_landing"]["pos"])
		await _press_action(&"interact")
		await _answer_the_official(v, {"use": (fu as Vector3) + Vector3(0.0, 0.0, 0.6), "pos": tp6.placed["ferry_landing"]["pos"]})
		var pf := s.purse.coin(slot)
		var road_plan := s.plan_settlement_travel(slot, lake_sid)
		var tk0 := int(s.chronicle.call(&"get_tick"))
		var shown := "%s | %s | prompt '%s' | ferry %s" % [str(_card_ids(v)), _card_text(v).replace("\n", " | ").left(300), v.interact_prompt(), str(rt.ferry_status(slot))]
		var ok_click := _click(v, "ferry_cross")
		for _i in 120:
			await _frames(1)
			if String(rt.last_trip.get("mode", "")) == "ferry":
				break
		await _frames(4)
		var ft := rt.last_trip
		var hl: Dictionary = (s.travel_history_by_slot.get(slot, []) as Array).back()
		_gate("T6", ok_click and String(ft.get("mode", "")) == "ferry" and s.active_settlement_id == lake_sid,
			"by day the ferry crosses to the lakeland hamlet", shown + str(ft).left(200))
		_gate("T6", s.purse.coin(slot) == pf - int(ft.get("fare_cp", -1)) and int(ft.get("fare_cp", 0)) > 0 and String(hl.get("mode", "")) == "ferry"
			and String(ft.get("encounter", "")) == "none" and int(s.chronicle.call(&"get_tick")) - tk0 < roundi(float(road_plan.get("travel_hours", 0.0)) * 60.0),
			"the fare is paid, the crossing is shorter than the road and meets nothing", "fare %d purse %d->%d, %d min vs road %.1f h" % [int(ft.get("fare_cp", 0)), pf, s.purse.coin(slot), int(s.chronicle.call(&"get_tick")) - tk0, float(road_plan.get("travel_hours", 0.0))])
		rt.close_card()
		await _frames(2)
		# The boat back is asked for in the far town itself, by day.
		var tl := ValleyLife.of(v).provider("townlife") as TownLife
		var boat := TownDuties.at(tl, v, lake_sid, "ferry")
		if bool(boat.get("ok", false)):
			var late := posmod(ValleyOrientation.visible_minute(v), 1440)      # the boat runs from six to eight: he who came late waits for morning
			if late < 7 * 60 or late > 18 * 60:
				ValleyOrientation.pass_minutes(v, posmod(9 * 60 - late, 1440))
				await _frames(30)
			var ba: Vector3 = boat["pos"]
			await _stand(v, ba + Vector3(0.0, 0.0, 1.0), ba)
			await _press_action(&"interact")
			await _answer_the_official(v, {"use": ba + Vector3(0.0, 0.0, 1.0), "pos": ba})
			var bids := _card_ids(v)
			_click(v, "service:ferry")
			await _frames(3)
			var offered := _card_text(v)
			var pb := s.purse.coin(slot)
			_click(v, "ferry_cross")
			for _i in 1800:
				await _frames(1)
				if s.active_settlement_id == home_sid and not v.world.is_held(v.player_actor):
					break
			_gate("T6", "service:ferry" in bids and offered.contains(s.settlement_name(home_sid)) and s.active_settlement_id == home_sid and s.purse.coin(slot) < pb,
				"the boat back is asked for at %s in the far town, and brings him home for the fare" % String(boat["name"]), "%s | purse %d -> %d, now %s" % [str(bids), pb, s.purse.coin(slot), s.settlement_name(s.active_settlement_id)])
		else:
			_gate("T6", false, "somebody in the far town knows of the boat back", str(boat))
		rt.close_card()
		await _frames(2)
		# Into the evening: road trips run the hours on until the ferryman has tied up.
		var legs6 := 0
		s.set_weather_mode("clear")                  # of the hour, not of the weather: a storm ties the boat up as well, and says so
		while (bool(rt.ferry_status(slot).get("open", true)) or s.active_settlement_id != home_sid) and legs6 < 10:
			var tgt6 := home_idx if s.active_settlement_id != home_sid else town_idx
			var r6 := await _trip_via_waystone(v, tgt6)
			var at6 := v.player_actor.global_position
			await _settle_road(v, rt, slot)
			print("    evening leg %d: to %d, now settlement %s, scene's place %d, at (%.0f, %.0f) then (%.0f, %.0f) %s" % [legs6 + 1, tgt6, s.settlement_name(s.active_settlement_id),
				int(v.get(&"_hamlet_idx")), at6.x, at6.z, v.player_actor.global_position.x, v.player_actor.global_position.z, str(r6.get("error", ""))])
			legs6 += 1
		tp6 = rt.ensure_places()
		var fu2: Variant = tp6.use_point("ferry_landing")
		if fu2 is Vector3:
			await _stand(v, (fu2 as Vector3) + Vector3(0.0, 0.0, 0.6), tp6.placed["ferry_landing"]["pos"])
			await _press_action(&"interact")
			await _answer_the_official(v, {"use": (fu2 as Vector3) + Vector3(0.0, 0.0, 0.6), "pos": tp6.placed["ferry_landing"]["pos"]})
			var b := _card_button(v, "ferry_cross")
			var hr := posmod(int(s.chronicle.call(&"get_tick")), 1440) / 60
			# Home by his own feet, not by a trip: the crossing leads to the far shore all the same.
			_gate("T6", s.active_settlement_id == home_sid and String(rt.ferry_status(slot).get("dest", "")) == s.settlement_name(lake_sid),
				"from the home jetty the ferry goes to the lake, however he came home", "%s, scene's place %d" % [str(rt.ferry_status(slot).get("dest", "")), int(v.get(&"_hamlet_idx"))])
			_gate("T6", b != null and b.disabled and _card_text(v).contains("night"), "at night (%02d:00) the ferry is tied up: the crossing is refused on its card" % hr, _card_text(v).replace("\n", " | ").left(200))
			rt.close_card()
			await _frames(2)
	la.return_to_menu()
	await _frames(3)
	root.remove_child(la)
	la.free()
	await _frames(3)


func _the_bank() -> void:
	print("-- the wide country off, as shipped --")
	var la := _make_launcher("b")
	await _frames(3)
	var j: Dictionary = await _wizard_journey(la, "old_empire", 11, 0)
	var v: LivingValley = j.get("valley") as LivingValley
	_gate("T0", bool(j.get("ok", false)), "New Journey boots the valley, the country off", j.get("cfg", {}).get("error", ""))
	if v == null:
		return
	await _dismiss_start_question(v)
	await _frames(10)
	var s := v.session
	var slot := v.local_slot
	var rt := ValleyRoadTravel.find(v)
	_set_purse(v, 600)
	var home_sid := s.active_settlement_id
	var town_idx := _hamlet_idx_of(v, "north_upland")
	var home_idx := _hamlet_idx_of(v, "hub_meadow")

	# ---- T7 no trip while the towns are not there
	var rec := _wayfarer_use(v)
	await _stand(v, rec["use"], rec["pos"])
	await _press_action(&"interact")
	await _answer_the_official(v, rec)
	var ids := _card_ids(v)
	_gate("T7", not ids.is_empty() and not ids.any(func(i: String) -> bool: return i.begins_with("trip_")) and _card_text(v).contains(ValleyRoadTravel.word("roads_shut")),
		"the waystone offers no trip and says the roads are shut", "%s | %s" % [str(ids), _card_text(v).replace("\n", " | ").left(200)])
	v.pillar_hub.close_card()
	await _frames(3)
	rt.rebuild_trips = true      # the developer's way to another town's ground, for the other branch's table

	# ---- T5 the counting house (in a place with a branch: go to the town when here has none)
	if not bool(rt.branch_info(slot).get("has", false)):
		var tgt := home_idx if s.active_settlement_id != home_sid else town_idx
		await _trip_via_waystone(v, tgt)
		rt.close_card()
		await _frames(2)
	# A player leaves whatever card is still open with Esc before walking to the counting house (cloud W 12:45 UTC: an
	# open waystone card took the interact key here).
	await _esc_out(v)
	var branch_a := s.active_settlement_id
	_set_purse(v, 600)
	var tp := rt.ensure_places()
	var ch_use: Variant = tp.use_point("counting_house") if tp != null else null
	_gate("T5", ch_use is Vector3, "the counting house stands in the market of %s" % s.settlement_name(branch_a))
	if ch_use is Vector3:
		await _stand(v, (ch_use as Vector3) + Vector3(0.0, 0.0, 0.6), tp.placed["counting_house"]["pos"])
		await _press_action(&"interact")
		var bids := _card_ids(v)
		_gate("T5", bids.has("bank_dep_200") and bids.has("bank_loan"), "the interact key opens the counting house's card", str(bids))
		var p0 := s.purse.coin(slot)
		_click(v, "bank_dep_200")
		await _frames(3)
		var st := rt.bank_state(slot)
		_gate("T5", s.purse.coin(slot) == p0 - 200 and int(st.get("deposit_here", 0.0)) == 200, "deposit 200 cp: purse down, the branch holds it",
			"%d -> %d, deposit %s" % [p0, s.purse.coin(slot), str(st.get("deposit_here"))])
		_click(v, "bank_loc")
		await _frames(3)
		st = rt.bank_state(slot)
		var letters: Array = st.get("letters", [])
		_gate("T5", letters.size() == 1 and int(st.get("deposit_here", 0.0)) == 100, "a letter of credit is drawn on the deposit", str(st))
		var p1 := s.purse.coin(slot)
		_click(v, "bank_loan")
		await _frames(3)
		st = rt.bank_state(slot)
		_gate("T5", s.purse.coin(slot) == p1 + 200 and (st.get("loans", []) as Array).size() == 1, "a loan of 200 cp is taken", "%d -> %d" % [p1, s.purse.coin(slot)])
		rt.close_card()
		await _frames(2)
		# The letter is cashed at the other branch, after the road. Not every place keeps a branch (a town, city or
		# castle does: M8's world, has_counting_house; the clerk's table stands in every market and says where the
		# nearest branch is). The merged world's tiers can move (cloud Z), so the player picks a road to a place with
		# a branch other than the issuer's, as the table's card names them (read here from the same M8 world).
		var other_idx := home_idx if s.active_settlement_id != home_sid else town_idx
		var m8w: Variant = s.hub_m8.world if s.hub_m8 != null else null
		var branch_names: Array[String] = []
		for d: Dictionary in rt.destinations(slot):
			var dsid := int(d["settlement_id"])
			var has_b: bool = m8w != null and m8w.settlements.has(dsid) and bool((m8w.settlements[dsid] as Dictionary).get("has_counting_house", false))
			if has_b:
				branch_names.append(String(d["name"]))
			if m8w != null and m8w.settlements.has(dsid):
				print("      %s: %s (tier %s, population %s)" % [String(d["name"]), String((m8w.settlements[dsid] as Dictionary).get("archetype", "")),
					str((m8w.settlements[dsid] as Dictionary).get("tier", "")), str((m8w.settlements[dsid] as Dictionary).get("population", ""))])
		print("    places with a branch on the roads from %s: %s" % [s.settlement_name(s.active_settlement_id), str(branch_names)])
		var oth_sid := int((s.valley_map.hamlets[other_idx] as Dictionary)["settlement_id"])
		if m8w == null or not m8w.settlements.has(oth_sid) or not bool((m8w.settlements[oth_sid] as Dictionary).get("has_counting_house", false)):
			for d: Dictionary in rt.destinations(slot):
				if String(d["name"]) in branch_names:
					other_idx = int(d["idx"])
					break
		await _trip_via_waystone(v, other_idx)
		if not rt.party_of(slot).is_empty():
			rt.road_act(slot, "flee" if String(rt.party_of(slot)["kind"]) == "road_bandits" else _resolve_choice(String(rt.party_of(slot)["kind"]), ["pay", "flee", "escort", "ride", "refuse", "listen", "help"]))
		rt.close_card()
		await _frames(2)
		tp = rt.ensure_places()
		ch_use = tp.use_point("counting_house")
		if ch_use is Vector3 and not letters.is_empty():
			await _stand(v, (ch_use as Vector3) + Vector3(0.0, 0.0, 0.6), tp.placed["counting_house"]["pos"])
			await _press_action(&"interact")
			var lid := int((letters[0] as Dictionary)["id"])
			var p2 := s.purse.coin(slot)
			var redeem_ids := _card_ids(v)
			var clicked := _click(v, "bank_redeem_%d" % lid)
			await _frames(3)
			_gate("T5", clicked and s.purse.coin(slot) == p2 + int((letters[0] as Dictionary)["net_payout"]) and (rt.bank_state(slot).get("letters", []) as Array).is_empty(),
				"the letter is cashed at %s's branch (net of the fee)" % s.settlement_name(s.active_settlement_id), "%d -> %d; card %s; out %s" % [p2, s.purse.coin(slot), str(redeem_ids), str(rt.last_outcome).left(300)])
			rt.close_card()
			await _frames(2)
		# The loan's day passes unpaid: nights at the inn (the tavern door, the interact key).
		if s.active_settlement_id != home_sid:      # the loan runs out at home: he sleeps at the Flagon
			await _trip_via_waystone(v, _hamlet_idx_of(v, "hub_meadow"))
			await _settle_road(v, rt, slot)
			rt.close_card()
			await _frames(2)
			var stone := _wayfarer_use(v)      # the bridge's warden has asked him on the way: he is answered, else his card keeps every key
			await _answer_the_official(v, stone)
			await _esc_out(v)
			await _frames(2)
		var fines0 := (s.surfaces.player_state(slot).get("fines", []) as Array).size()
		var nights := 0
		for _n in 30:
			nights += 1
			var slept := await _rest_at_inn(v)
			if nights <= 9:
				print("    night %d: %d minutes, %s | %s" % [nights, slept, v.hud.prompt_text(), _card_text(v).replace("\n", " | ").left(200)])
			rt.tick()
			if int(rt.bank_state(slot).get("debts", 0)) > 0:
				break
		print("    %d nights at the inn: sim_day %d, loans %s" % [nights, s.hub_m8.civic.sim_day, str(rt.bank_state(slot).get("loans", []))])
		rt.tick()
		# A lapsed loan sends the counting house's collector first (test_w_collector_live); told no, it goes on the name.
		rt.answer_collector(slot, "refuse")
		var st2 := rt.bank_state(slot)
		var fines1 := s.surfaces.player_state(slot).get("fines", []) as Array
		var dfine := false
		for f: Dictionary in fines1:
			if String(f.get("jurisdiction", "")) == "counting_house":
				dfine = true
		_gate("T5", int(st2.get("debts", 0)) == 1 and int(st2.get("bounty", 0)) > 0 and dfine and fines1.size() > fines0,
			"the unpaid loan defaults: a bounty is posted (M8) and a fine stands on the slot's name", "debts %d bounty %d fines %d->%d" % [int(st2.get("debts", 0)), int(st2.get("bounty", 0)), fines0, fines1.size()])

	la.return_to_menu()
	await _frames(3)
	root.remove_child(la)
	la.free()
	await _frames(3)
