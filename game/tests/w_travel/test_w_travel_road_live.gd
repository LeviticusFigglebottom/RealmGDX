extends SceneTree
## W travel round 2, live from New Journey (docs/cloud/w/reach/travel.md): the road's people, a party saved and
## loaded, and a caravan's fate in its destination's market. Title -> New Journey wizard (travel.encounter_rate 3.0
## on the wizard's knob) -> the Living Valley through the launcher; then only the player's means: the interact key
## and the quick save / quick load keys (InputMap actions through Input.parse_input_event), the cards' buttons,
## standing at places, trips from the wayfarers' waystone.
##   R1  each road party met stands on the road with bodies: the caravan's carters and guards by its wagon, the road
##       watch, the pilgrims, the broken cart's carter (the robbers are fighters).
##   R2  a party still standing when the game is quick-saved: settled after the save, then the quick load puts it
##       back on the road (same kind, place, people), the interact key opens its card again and it can be settled.
##   R3  a caravan raided (or escorted) into the town: the News on arrival card's market names the cart's good's
##       price in the destination now against before.
##   R4  the bounds: a party is only put back in the place it was met (the trip row's road_party is cleared once
##       settled; a trip elsewhere leaves no party behind).
## Run with REALM_REGION=1 as well (the CI runs it region off, the default).
##   godot --headless --path game --script res://tests/w_travel/test_w_travel_road_live.gd

const PlainWords := preload("res://ui/kit/plain_words.gd")  # what a card shows: the ledger's "cp" in the money's name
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
	await _frames(2)
	# Region on, the world holds an arrival until the ground there is live (ValleyWorld.arrive): wait for the body.
	for _i in 120:
		var at := v.player_actor.global_position
		if Vector2(at.x - p.x, at.z - p.z).length() < 1.0:
			break
		await _frames(1)
	v.player_actor.face_yaw = yaw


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


## Walks up to the wayfarers' waystone, presses the interact key, picks the trip to hamlet `idx` on its card.
func _trip_via_waystone(v: LivingValley, idx: int) -> Dictionary:
	var rec := _wayfarer_use(v)
	if rec.is_empty():
		return {"ok": false, "error": "no wayfarers' stone"}
	await _stand(v, rec["use"], rec["pos"])
	await _press_action(&"interact")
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


## A night at the Flagon: stand a few steps out from its door and press the interact key (action_rest_tavern).
func _rest_at_inn(v: LivingValley) -> int:
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e.get("door", v.world.world_pos(Vector3(v.world.anchors.tavern_door)))
	var od: Vector3 = e.get("out_dir", Vector3(0.0, 0.0, 1.0))
	var spot := door + Vector3(od.x, 0.0, od.z).normalized() * 4.0
	var t0 := int(v.session.chronicle.call(&"get_tick"))
	await _stand(v, spot, spot + Vector3(od.x, 0.0, od.z))
	await _press_action(&"interact")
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

func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _row(v: LivingValley) -> Dictionary:
	var hist: Array = v.session.travel_history_by_slot.get(v.local_slot, [])
	return (hist.back() as Dictionary) if not hist.is_empty() and hist.back() is Dictionary else {}


const WANT_BODIES := {"caravan_merchant": ["merchant", "guard"], "patrol_watch": ["guard"], "pilgrim_news": ["priest", "commoner"], "broken_wagon": ["commoner"]}
const MIN_BODIES := {"caravan_merchant": 3, "patrol_watch": 2, "pilgrim_news": 3, "broken_wagon": 1}


func _bodies_ok(kind: String, party: Dictionary) -> bool:
	if kind == "road_bandits":
		return (party.get("fighters", []) as Array).size() >= 2
	var bodies: Array = party.get("bodies", [])
	if bodies.size() < int(MIN_BODIES.get(kind, 1)):
		return false
	var roles: Array = []
	for b: Dictionary in bodies:
		roles.append(String(b["role"]))
		var bp: Vector3 = b["pos"]
		var pp: Vector3 = party["pos"]
		if Vector2(bp.x - pp.x, bp.z - pp.z).length() > 6.0:
			return false
	for r: String in (WANT_BODIES.get(kind, []) as Array):
		if not roles.has(r):
			return false
	return true


## Reopens the party's card with the interact key from 3 m off.
func _face_party(v: LivingValley, rt: ValleyRoadTravel) -> Array[String]:
	var party := rt.party_of(v.local_slot)
	if party.is_empty():
		return []
	rt.close_card()
	await _frames(2)
	var pp: Vector3 = party["pos"]
	var me := v.player_actor.global_position
	var dir := Vector3(me.x - pp.x, 0.0, me.z - pp.z)
	dir = dir.normalized() if dir.length() > 0.1 else Vector3(1.0, 0.0, 0.0)
	await _stand(v, pp + dir * 3.0, pp)
	await _press_action(&"interact")
	return _card_ids(v)


## Which party the trip to `sid` will put on the road if it starts now (the clock runs the trip's minutes first).
## Cloud Z: the session's seeded travel roll (ValleySession.travel_to_settlement, STREAM_TRV_ENCOUNTER draw 1) says
## whether the road is met; the wild director (cloud Y, WildEncounters.travel_encounter, draw 2 on the same key)
## chooses who; W stages its scene for the director's kind through director_stage (road_travel_live.json). This
## reads the director's weights and roll without its log's side effects. The director reads the live world at the
## trip's start here and at the arrival in the game, so the prediction can miss: a miss is counted, not gated.
## {kind: the staged W scene, or "none" when the road is not met or the director's kind is not one W stages, director, now}.
func _predict(v: LivingValley, sid: int, plan: Dictionary) -> Dictionary:
	if not bool(plan.get("ok", false)):
		return {"kind": "none", "director": "", "now": 0}
	var s := v.session
	var minutes := maxi(30, roundi(float(plan["travel_hours"]) * 60.0))
	# The Chronicle runs on whole hours: a trip's clock stops at the hour it reaches.
	var now := ((int(s.chronicle.call(&"get_tick")) + minutes) / 60) * 60
	var ent := sid ^ (v.local_slot * 4099)
	if RealmRng.draw_f01(s.world_seed, ent, RealmRng.STREAM_TRV_ENCOUNTER, now, 1) >= float(plan["encounter_chance"]):
		return {"kind": "none", "director": "", "now": now}
	var d := WildEncounterDirector.doc()
	if d.is_empty():
		return {"kind": "none", "director": "", "now": now}
	var log := WildEncounterLog.of(s)
	var st: Dictionary = log.slot(v.local_slot) if log != null and log.has_slot(v.local_slot) else WildEncounterLog.blank()
	var pacing: Dictionary = d.get("pacing", {})
	var tr: Dictionary = log.traces(v.local_slot, int(pacing.get("trace_window", 8))) if log != null and log.has_slot(v.local_slot) else {}
	var read := WildWorldRead.read(s, v.local_slot, {"on_road": true, "klass": "arterial"}, {"hour": float(posmod(now, WildWorldRead.TICKS_PER_DAY)) / 60.0, "now_min": float(now)}, tr, d)
	var wts := WildEncounterDirector.weights(d, read["facts"], [], st.get("memory", []))
	var keys: Array = wts.keys()
	keys.sort()
	var arr: Array = []
	var total := 0.0
	for k: Variant in keys:
		arr.append(float(wts[k]))
		total += float(wts[k])
	if total <= 0.0:
		return {"kind": "none", "director": "", "now": now}
	var dk := String(keys[RealmRng.pick_weighted(arr, s.world_seed, ent, RealmRng.STREAM_TRV_ENCOUNTER, now, 2)])
	var stage := String(ValleyRoadTravel.cfg("director_stage").get(dk, dk))
	return {"kind": stage if stage in ValleyRoadTravel.ENCOUNTER_KINDS else "none", "director": dk, "now": now}


## The caravan the road to `sid` would put in the way (ValleyRoadTravel._pick_caravan's rule, read from the
## Chronicle's caravans) and whether a raid on it would carry (its roll against the slot's odds). Read only.
func _raidable(v: LivingValley, sid: int, now: int) -> bool:
	var s := v.session
	var slot := v.local_slot
	var best: Dictionary = {}
	for c: Variant in s.chronicle.call(&"view").call(&"get_active_caravans"):
		if not (c is Dictionary) or int((c as Dictionary).get("destination", 0)) == 0:
			continue
		if int((c as Dictionary).get("destination", 0)) == sid:
			best = c
			break
		if best.is_empty() or int((c as Dictionary).get("id", 0)) < int(best.get("id", 0)):
			best = c
	if best.is_empty():
		print("    no caravan on a road for %d" % sid)
		return false
	# A cart whose good its destination already sells at the market's ceiling with none in store cannot show any
	# change (neither price nor stores): not that one.
	var good := ValleyRoadTravel._top_cargo(best)
	if good == "":
		return false   # an empty cart: nothing whose market could answer
	for r: Dictionary in (s.price_board(int(best["destination"])).get("goods", []) as Array):
		if String(r["theme_id"]) == good and float(r.get("index_ratio", 1.0)) >= 3.5 and float(r.get("stock", 0.0)) < 1.0:
			return false
	var eco := ValleyEconomyBinding.of(v)
	var power: float = eco.caravans._raider_power(slot) if eco != null and eco.caravans != null else 1.0
	var odds := power / (power + float(ValleyRoadTravel.road_guards(best)))
	return RealmRng.draw_f01(s.world_seed, int(best["id"]) ^ now ^ (slot << 40), RealmRng.STREAM_TRV_ENCOUNTER, ValleyRoadTravel.STREAM_KEY_ROAD, 2) < odds


func _run() -> void:
	print("== W travel round 2: the road's people, saved parties, a caravan's market ==")
	print("    REALM_REGION=%s" % OS.get_environment("REALM_REGION"))
	_tmp_root = OS.get_user_data_dir().path_join("w_travel_road_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var la := _make_launcher("r")
	await _frames(3)
	var j: Dictionary = await _wizard_journey(la, "old_empire", 7, 0)
	var v: LivingValley = j.get("valley") as LivingValley
	_gate("R0", bool(j.get("ok", false)) and bool((j.get("knob", {}) as Dictionary).get("ok", true)), "New Journey boots the valley (encounter rate set in the wizard)", j.get("cfg", {}).get("error", ""))
	if v == null:
		quit(1)
		return
	await _dismiss_start_question(v)
	await _frames(10)
	var s := v.session
	var slot := v.local_slot
	var rt := ValleyRoadTravel.find(v)
	_set_purse(v, 800)
	var town_idx := _hamlet_idx_of(v, "north_upland")
	var home_idx := _hamlet_idx_of(v, "hub_meadow")
	if town_idx < 0:   # region on (REALM_REGION=1): the country's hamlets are the region plan's
		town_idx = int((rt.destinations(slot)[0] as Dictionary)["idx"])
	if home_idx < 0:
		home_idx = 0
	var town_sid := int((s.valley_map.hamlets[town_idx] as Dictionary)["settlement_id"])
	var bodies_seen: Dictionary = {}
	var saved_done := false
	var market_done := false
	var escort_done := false
	var legs := 0
	var nights := 0
	var predicted_ok := 0
	var caravans_passed := 0
	while legs < 30 and nights < 60:
		if saved_done and market_done and bodies_seen.has("caravan_merchant") and bodies_seen.has("patrol_watch") and bodies_seen.has("pilgrim_news"):
			break
		# The player picks the road (all of them are on the waystone's card); the test reads which one the
		# session's seeded roll will meet a wanted party on, and rests a night at the inn when none will.
		var want: Array[String] = []
		if not market_done:
			want.append("caravan_merchant")
		for k: String in ["patrol_watch", "pilgrim_news"]:
			if not bodies_seen.has(k):
				want.append(k)
		if not saved_done:
			want.append_array(["broken_wagon", "road_bandits"])
		# At the waystone, its card open: the roads on offer, and the one the roll will meet a wanted party on.
		var rec := _wayfarer_use(v)
		if rec.is_empty():
			_gate("R0", false, "a wayfarers' stone stands here")
			break
		await _stand(v, rec["use"], rec["pos"])
		await _press_action(&"interact")
		var pick := -1
		var pick_kind := ""
		var pick_now := 0
		var any_pick: Dictionary = {}
		for d: Dictionary in rt.destinations(slot):
			var pr := _predict(v, int(d["settlement_id"]), d["plan"] as Dictionary)
			if any_pick.is_empty() and String(pr["director"]) != "":
				any_pick = {"idx": int(d["idx"]), "kind": String(pr["kind"]), "now": int(pr["now"])}
			if String(pr["kind"]) == "caravan_merchant" and escort_done and not market_done and not _raidable(v, int(d["settlement_id"]), int(pr["now"])):
				caravans_passed += 1
				continue   # the guards would drive a raid off: wait for a caravan that can be taken
			if String(pr["kind"]) in want:
				pick = int(d["idx"])
				pick_kind = String(pr["kind"])
				pick_now = int(pr["now"])
				break
		# The director does not draw a kind met in its last few encounters (wild_encounters.json pacing.memory): a
		# night's rest does not clear that, meeting others on the road does. So when no road meets a wanted party but
		# one meets somebody, the player takes that road (and settles whatever stands there).
		if pick < 0 and not any_pick.is_empty() and nights % 2 == 1:
			pick = int(any_pick["idx"])
			pick_kind = String(any_pick["kind"])
			pick_now = int(any_pick["now"])
		if pick < 0:
			v.pillar_hub.close_card()
			await _frames(2)
			_set_purse(v, 800)   # the test's stake: the nights are paid for (a refused rest would stop the clock)
			var ran := await _rest_at_inn(v)
			if ran <= 0:
				print("    night %d: the rest did not run the clock" % nights)
			nights += 1
			continue
		var before_trip := rt.last_trip.duplicate(true)
		if not _click(v, "trip_%d" % pick):
			_gate("R0", false, "trip_%d is on the waystone's card" % pick, str(_card_ids(v)))
			break
		for _i in 120:
			await _frames(1)
			if rt.last_trip != before_trip and not rt.last_trip.is_empty():
				break
		await _frames(6)
		var r := {"ok": rt.last_trip != before_trip, "trip": rt.last_trip.duplicate(true)}
		legs += 1
		var trip: Dictionary = r.get("trip", {})
		var enc := String(trip.get("encounter", "none"))   # the director's kind (cloud Y)
		var staged := String(trip.get("stage", "none"))    # the W road scene staged for it (director_stage)
		if staged == pick_kind:
			predicted_ok += 1
		else:
			print("    leg %d: the roll read %s at tick %d, the trip arrived at tick %d and the director chose %s (staged: %s)" % [legs, pick_kind, pick_now, int(trip.get("tick_to", 0)), enc, staged])
		if not bool(r.get("ok", false)):
			_gate("R0", false, "trip %d from the waystone" % legs, r.get("error", ""))
			break
		var party := rt.party_of(slot)
		if enc == "none" or staged == "none" or party.is_empty():
			# Nobody met, or the director's kind is not one W stages (a duel, a beast on its kill): that is the News
			# card's line only and no party stands on the road. A staged kind with no party is the fault R1 gates.
			if staged != "none" and party.is_empty():
				_gate("R1", false, "%s (the director's %s) stands on the road with its people" % [staged, enc], "no party")
			rt.close_card()
			await _frames(2)
			continue
		var kind := String(party.get("kind", ""))
		print("    leg %d: %s met on the road to %s (picked for %s)" % [legs, kind, String(trip.get("to_name", "")), pick_kind])
		# ---- R1 the party's people on the road
		if not bodies_seen.has(kind):
			bodies_seen[kind] = _bodies_ok(kind, party)
			_gate("R1", bool(bodies_seen[kind]), "%s stands on the road with its people" % kind,
				str(party.get("bodies", [])).left(300) if kind != "road_bandits" else str(party.get("fighters", [])))
		# ---- R2 saved while standing, settled, loaded: back on the road
		if not saved_done:
			saved_done = true
			rt.close_card()
			await _frames(2)
			var before := rt.party_of(slot)
			var row0 := _row(v)
			await _press_action(&"quick_save")
			await _frames(3)
			var qpath := v.quick_save_path()
			var saved_ok: bool = FileAccess.file_exists(qpath) and (row0.get("road_party", {}) as Dictionary).get("kind", "") == kind
			_gate("R2", saved_ok, "the quick save key saves the journey with the party standing in the trip's row", qpath)
			var ids := await _face_party(v, rt)
			var ch := _resolve_choice(kind, ids)
			if kind == "road_bandits":
				ch = "flee" if ids.has("flee") else ch
			_click(v, ch)
			await _frames(4)
			var gone: bool = rt.party_of(slot).is_empty() and not _row(v).has("road_party")
			_gate("R4", gone, "settled ('%s'): the party is gone and the trip's row no longer holds it" % ch, str(_row(v).get("encounter_outcome", "")))
			rt.close_card()
			await _frames(2)
			await _press_action(&"quick_load")
			await _frames(6)
			await _wait(1.0)
			var after := rt.party_of(slot)
			var same: bool = not after.is_empty() and String(after.get("kind", "")) == kind and int(after.get("key", -1)) == int(before.get("key", -2)) \
				and Vector2((after["pos"] as Vector3).x - (before["pos"] as Vector3).x, (after["pos"] as Vector3).z - (before["pos"] as Vector3).z).length() < 0.5 \
				and (after.get("bodies", []) as Array).size() == (before.get("bodies", []) as Array).size() \
				and (kind != "road_bandits" or (after.get("fighters", []) as Array).size() == (before.get("fighters", []) as Array).size()) \
				and int(after.get("toll", 0)) == int(before.get("toll", 0)) and String(_row(v).get("encounter_outcome", "")) == "met"
			_gate("R2", same, "the quick load key puts the party back on the road where it stood, with its people", "%s | %s" % [str(before).left(200), str(after).left(200)])
			ids = await _face_party(v, rt)
			ch = _resolve_choice(kind, ids)
			if kind == "road_bandits":
				ch = "flee" if ids.has("flee") else ch
			_gate("R2", ids.size() >= 1 and _click(v, ch), "the interact key opens the restored party's card; '%s' settles it" % ch, str(ids))
			await _frames(4)
			_gate("R4", rt.party_of(slot).is_empty() and String(_row(v).get("encounter_outcome", "")) not in ["", "met"] and not _row(v).has("road_party"),
				"settled after the load: the outcome is saved in the trip", str(_row(v).get("encounter_outcome", "")))
			rt.close_card()
			await _frames(2)
			continue
		# ---- R3 a caravan's fate in its destination's market
		if kind == "caravan_merchant" and not market_done:
			await _face_party(v, rt)
			# Whether the guards would drive the raid off (the road's roll is the caravan's own): if so the player
			# sees the cart in instead (its line on the card is gated once) and waits for another caravan.
			var cv: Dictionary = rt.pending[slot]["caravan"]
			var eco := ValleyEconomyBinding.of(v)
			var power: float = eco.caravans._raider_power(slot) if eco != null and eco.caravans != null else 1.0
			var odds := power / (power + float(ValleyRoadTravel.road_guards(cv)))
			var cid := int(cv.get("id", 0))
			var roll := RealmRng.draw_f01(s.world_seed, cid ^ int(rt.pending[slot]["key"]) ^ (slot << 40), RealmRng.STREAM_TRV_ENCOUNTER, ValleyRoadTravel.STREAM_KEY_ROAD, 2)
			var dest_name := s.settlement_name(int(cv.get("destination", 0)) if int(cv.get("destination", 0)) != 0 else s.active_settlement_id)
			# A cart whose good its destination already sells at the market's ceiling with none in store cannot show the
			# raid in the price or the stores (the game says so: news_price_capped). Such a cart is let by like one the
			# guards would hold, so R3 still sees the price or the stores move; only when the road runs out of legs is
			# it raided (legs 24 on) and the card's capped line is what R3 reads (the loss named, and why nothing moved).
			var good3 := ValleyRoadTravel._top_cargo(cv)
			var capped := good3 == ""   # an empty cart (no manifest) has no good whose market could answer: let it by
			if good3 == "":
				print("    the cart carries nothing (an empty manifest): no market can answer for it")
			for gr: Dictionary in (s.price_board(int(cv.get("destination", 0)) if int(cv.get("destination", 0)) != 0 else s.active_settlement_id).get("goods", []) as Array):
				if String(gr["theme_id"]) == good3 and float(gr.get("index_ratio", 1.0)) >= 3.95 and float(gr.get("stock", 0.0)) < 1.0:
					capped = true
			var let_by := capped and (legs < 24 or good3 == "")
			if let_by:
				caravans_passed += 1
				if good3 != "":
					print("    the cart's %s is at the ceiling in %s with none in store: let by" % [good3, dest_name])
			if roll >= odds or let_by:
				_click(v, "escort")
				await _frames(4)
				var oe: Dictionary = rt.last_outcome
				var te := _card_text(v)
				if not escort_done and good3 != "":
					escort_done = true
					var be := int(oe.get("dest_price_before", 0))
					var ae := int(oe.get("dest_price_after", 0))
					_gate("R3", String(oe.get("outcome", "")) == "escorted" and te.contains("News on arrival") and te.contains(dest_name)
						and (te.contains(PlainWords.line("%d cp (it was %d cp)" % [ae, be])) if ae != be else te.contains(PlainWords.line("at %d cp" % ae))),
						"an escorted cart's good in %s's market is on the News on arrival card (%d cp, was %d cp)" % [dest_name, ae, be], te.replace("\n", " | ").left(500))
				print("    the raid would be driven off (roll %.3f, odds %.3f): escorted instead" % [roll, odds])
			else:
				_click(v, "raid")
				await _frames(4)
				var oc: Dictionary = rt.last_outcome
				market_done = true
				var txt := _card_text(v)
				var b := int(oc.get("dest_price_before", 0))
				var a := int(oc.get("dest_price_after", 0))
				# The price rises; where it already sits at the market's ceiling, the stores the cart was bringing fall.
				var s0 := roundi(float(oc.get("dest_stock_before", 0.0)))
				var s1 := roundi(float(oc.get("dest_stock_after", 0.0)))
				var shown: bool = txt.contains(PlainWords.line("%d cp (it was %d cp)" % [a, b])) if a != b else (s1 < s0 and txt.contains("stores fell from %d to %d" % [s0, s1]))
				if a == b and s0 == s1 and capped:
					shown = txt.contains(PlainWords.line("as dear as the market allows (%d cp), with none in store" % a))
				_gate("R3", String(oc.get("outcome", "")) == "plundered" and a >= b and b > 0 and txt.contains("News on arrival") and txt.contains(dest_name) and shown,
					"the raid shows in the News on arrival card's market: the cart's good in %s %d cp (was %d cp), stores %d (were %d)" % [dest_name, a, b, s1, s0], txt.replace("\n", " | ").left(500))
			rt.close_card()
			await _frames(2)
			_set_purse(v, 800)
			if not rt.party_of(slot).is_empty():
				await _settle_road(v, rt, slot)
			continue
		var ids5 := await _face_party(v, rt)
		var c5 := _resolve_choice(kind, ids5)
		if kind == "road_bandits":
			c5 = "flee"
		if kind == "patrol_watch" and ids5.has("pay"):
			_set_purse(v, 2000)
			ids5 = await _face_party(v, rt)
		_click(v, c5)
		await _frames(4)
		if not rt.party_of(slot).is_empty():
			await _settle_road(v, rt, slot)
		rt.close_card()
		await _frames(2)
	print("    %d legs, %d nights at the inn; parties met: %s; the roll read right on %d legs; %d caravans on offer passed by as not to be taken" % [legs, nights, str(bodies_seen), predicted_ok, caravans_passed])
	_gate("R1", bodies_seen.has("caravan_merchant") and bodies_seen.has("patrol_watch") and bodies_seen.has("pilgrim_news"),
		"over %d legs the caravan, the road watch and the pilgrims were all met on the road" % legs, str(bodies_seen.keys()))
	_gate("R2", saved_done, "a party was met, saved and loaded")
	_gate("R3", market_done, "a caravan was plundered and its destination's market answered on the arrival card")
	# ---- R4 no party follows the slot elsewhere: a last trip, the row's party only where it was met
	await _trip_via_waystone(v, home_idx if s.active_settlement_id == town_sid else town_idx)
	var p9 := rt.party_of(slot)
	var row9 := _row(v)
	_gate("R4", p9.is_empty() == (not row9.has("road_party")) and (p9.is_empty() or int((row9["road_party"] as Dictionary)["trip"]["to_id"]) == s.active_settlement_id),
		"a party stands only where it was met, and the trip's row holds it only while it stands", "%s | %s" % [str(p9).left(120), str(row9.get("road_party", {})).left(120)])
	la.return_to_menu()
	await _frames(3)
	root.remove_child(la)
	la.free()
	await _frames(3)
	_rm_tree(_tmp_root)
	print("W_TRAVEL_ROAD_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
