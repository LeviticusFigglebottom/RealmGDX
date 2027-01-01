extends SceneTree
## Lane inn-purse: one journey purse and satchel through the Sunken Flagon's door, and the wizard background's
## starting coin and kit, through the real launcher and the MainMenu wizard (headless):
##   IP01  a fresh journey with a background that grants coin and kit has them on the first frame (purse =
##         starting_coin crowns x JourneyPurse.CP_PER_CROWN on all six readings, entered once, and Belorgard's Person
##         wealth mirrors it (WS5c); one `kit.*` stack per gear entry)
##   IP02  the valley purse is 117 cp on all six readings before the door
##   IP03  inside, the inn's purse readout is the journey's: 117 cp on the authority, the ledger (Inventory and
##         Market), the player's Person (crowns), the hearth and the peddler; the satchel is the valley's
##   IP04  an ale for X and a peddler's flint kit for Y come out of that purse; the kit is in the inn's ledger
##   IP05  a theft in the inn (Tobble's purse) adds its crowns, in pennies, to the purse
##   IP06  a save made inside is the journey's own quick save, purse and satchel with it: a stew bought after it is undone by the load
##   IP07  back out through the door: the valley purse is 117 - X - Y + theft on all six readings, and the peddler's
##         kit and the background kit are in the valley's ledger
##   IP09  the theft reaches Belorgard's people: a day after the walk out a resident has a second-hand line about it
##         naming its source; a control trip through the door with no deed leaves none
##   IP10  through the door, buy a second flint kit, then leave by F7 (realm travel): the valley purse on all six
##         readings (and Belorgard's Person) equals the inn's, and the ledger holds both kits
##   IP08  F7 into the inn (not the door) keeps the standalone purse: the inn's own 45 and the background's crowns
##
##   godot --headless --path game --script res://tests/inn_purse/test_inn_purse.gd

const DoorTestT := preload("res://tests/slice_ws2/test_flagon_door.gd")
const InnT := preload("res://scenes/inn/inn_evening.gd")
const PeopleE := preload("res://people/people_enums.gd")

var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var _tmp_root := ""


func _initialize() -> void:
	preload("res://tests/slice_ws2/test_flagon_door.gd").as_before()      # this suite plays the room behind the Flagon's door, as journeys begun before the hall have it; the hall: test_first_ten_minutes_hall
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	var line := "[%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		_failures.append(line)
		printerr("  [FAIL] " + line)


func _frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


## The valley's six readings of the purse (WS7): the authority, the ledger, the property-deeds coin, Market,
## Inventory and Companions.
static func valley_readings(v: LivingValley, slot: int) -> Dictionary:
	var s := v.session
	s.purse.reconcile(slot)
	var r := s.purse.readings(slot)
	var host: PlayerScreensHost = v.hud_orchestrator.screens_host if v.hud_orchestrator != null else null
	if host != null:
		host.market_screen.refresh()
		host.inventory_screen.refresh()
		host.companions_screen.refresh()
		r["market"] = host.market_screen.get_player_coin()
		r["inventory"] = int(host.inventory_screen.get("_cached_coin"))
		r["companions"] = int(host.companions_screen.get("_cached_coin"))
	return r


static func all_equal(r: Dictionary, want: int, n_min: int) -> bool:
	if r.size() < n_min:
		return false
	for k: Variant in r.keys():
		if int(r[k]) != want:
			return false
	return true


static func inn_readings(inn: Node, slot: int) -> Dictionary:
	var jp := InnJourneyPurse.find(inn)
	var r: Dictionary = jp.readings() if jp != null else {}
	var wh: Variant = inn.get("world_hud")
	if wh is WorldHudOrchestrator and (wh as WorldHudOrchestrator).screens_host != null:
		var host := (wh as WorldHudOrchestrator).screens_host
		host.inventory_screen.refresh()
		host.market_screen.refresh()
		r["inventory"] = int(host.inventory_screen.get("_cached_coin"))
		r["market"] = host.market_screen.get_player_coin()
	return r


static func stack_count(led: ItemLedger, slot: int, key: String) -> int:
	var comms: Dictionary = led.slot_state(slot).get("commodities", {})
	return int((comms[key] as Dictionary).get("count", 0)) if comms.get(key) is Dictionary else 0


## Counts a starting-kit entry whether it stayed a ws7b `kit.<id>` commodity stack or was upgraded into a real
## `ItemModel` (`base_id == "kit.<id>"`, or the garment it is) by StartGear.
static func kit_count(led: ItemLedger, slot: int, gear_name: String) -> int:
	var kid := JourneyPurse.kit_id(gear_name)
	var worn := String((StartGear.doc()["kit_is"] as Dictionary).get(kid.trim_prefix("kit."), kid))     # items lane: a gambeson is worn, as itself
	var n := stack_count(led, slot, JourneyPurse.kit_stack_key(kid))
	for it: ItemModel in led.list_items(slot):
		if it.base_id == kid or it.base_id == worn:
			n += 1
	return n


func _wait_inn(launcher: RealmLauncher) -> Node:
	var waited := 0
	while launcher.active_scene_id != "inn" and waited < 600:
		await _frames(1)
		waited += 1
	if launcher.active_scene_id != "inn":
		return null
	var inn: Node = launcher.active_world
	await _physics(20)
	var b: Object = inn.get("bubble")
	var held := 0
	while bool(b.get("people_hold")) and held < 6000:
		await _physics(1)
		held += 1
	return inn


## Through the door and straight back out (no purchase, no deed); returns the valley after the walk out.
func _door_in_and_out(launcher: RealmLauncher, v: LivingValley) -> LivingValley:
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set_hour(v.atmosphere_rig.get_hour(), true)
	var e := FlagonDoor.of(v).entry()
	var od: Vector3 = e.get("out_dir", Vector3.ZERO)
	v.player_actor.global_position = (e["outside"] as Vector3) + Vector3(0.0, 0.05, 0.0)
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = atan2(-od.x, -od.z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _physics(2)
	v.action_context_interact()
	var inn: Node = await _wait_inn(launcher)
	if inn == null:
		return null
	var pc: PlayerController = inn.get("pc")
	pc.actor.global_position = inn.call(&"vpos", InnT.SPAWN_V) + Vector3(0.0, 0.05, 0.0)
	pc.actor.velocity = Vector3.ZERO
	pc.cam_yaw = 0.0
	pc.cam_pitch = 0.0
	await _physics(90)
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	inn.call(&"_unhandled_input", ev)
	var waited := 0
	while launcher.active_scene_id != "valley" and waited < 600:
		await _frames(1)
		waited += 1
	await _frames(3)
	return launcher.active_world as LivingValley


func _run() -> void:
	print("==========================================================================")
	print("REALMGDX -- INN PURSE (one journey purse through the Flagon's door; background coin and kit)")
	print("==========================================================================")
	_tmp_root = OS.get_user_data_dir().path_join("inn_purse_tmp")
	DoorTestT._rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var launcher := DoorTestT.make_launcher(self, _tmp_root, "purse")
	await _frames(3)
	var j: Dictionary = DoorTestT.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null or v.session == null:
		_gate("IP01", false, "New Journey boots the valley", String(j.get("error", "")))
		_finish(launcher)
		return
	var slot := v.local_slot
	var s := v.session
	var led: ItemLedger = s.m9_world.item_ledger

	# ---- IP01: the background's coin and kit, on the first frame.
	var bg: Dictionary = s.journey.get("background", {}) as Dictionary
	var bs: Dictionary = s.journey.get("background_start", {}) as Dictionary
	var want0 := int(bg.get("starting_coin", -1)) * JourneyPurse.CP_PER_CROWN
	var coin_first := s.purse.coin(slot)    # before any frame has run
	await _frames(1)
	var r0 := valley_readings(v, slot)
	var gear: Array = bg.get("starting_gear", []) as Array
	var kit_ok := not gear.is_empty()
	var kit_txt: Array = []
	for g: Variant in gear:
		var n := kit_count(led, slot, String(g))
		kit_ok = kit_ok and n >= 1
		kit_txt.append("%s x%d" % [JourneyPurse.kit_id(String(g)), n])
	# WS5c: Belorgard's Person wealth mirrors the one purse (copper); the background coin went in once.
	var vp_w := s.deeds.reconcile_purse(slot)
	var vp_fx := int(s.deeds.store.persons[s.deeds.person_of(slot)].wealth) if s.deeds.person_of(slot) != 0 else -1
	r0["person"] = vp_fx / PeopleE.FX_ONE
	_gate("IP01", want0 > 0 and coin_first == want0 and all_equal(r0, want0, 7) and vp_w == want0 and s.purse.coin(slot) == want0 and kit_ok
		and int(bs.get("purse_cp", -1)) == want0 and (bs.get("kit", []) as Array).size() == gear.size(),
		"a fresh journey has the background's coin (crowns x %d cp) and kit on the first frame" % JourneyPurse.CP_PER_CROWN,
		"background %s: %d crowns -> purse %d cp (first frame %d); readings %s; kit %s" % [String(bg.get("id", "")),
			int(bg.get("starting_coin", -1)), want0, coin_first, JSON.stringify(r0), ", ".join(kit_txt)])

	# ---- control: a trip through the door with no deed; a day later nobody in Belorgard talks of the player.
	v = await _door_in_and_out(launcher, v)
	if v == null:
		_gate("IP09", false, "control trip through the door", "scene=%s" % launcher.active_scene_id)
		_finish(launcher)
		return
	s = v.session
	led = s.m9_world.item_ledger
	s.deeds.advance_days(1)
	var ctrl_holders: Array = s.deeds.second_hand_holders(slot)
	var ctrl_goal: Dictionary = s.deeds.arrest_goal(slot)

	# A theft is known by who saw it. The journey starts at 15:00 (cloud Z), when the taproom is all but empty, so the
	# player goes in on the evening, among people, as he did when it started at 18:00.
	var hr := v.atmosphere_rig.get_hour() if v.atmosphere_rig != null else 19.5
	if hr < 19.0:
		ValleyOrientation.pass_minutes(v, int((19.5 - hr) * 60.0))
		await _frames(4)

	# ---- IP02: 117 cp in the valley.
	s.surfaces.credit_coin(slot, 117 - s.surfaces.coin_of(slot))
	var r1 := valley_readings(v, slot)
	_gate("IP02", all_equal(r1, 117, 6), "the valley purse is 117 cp on all six readings", JSON.stringify(r1))
	var kit_gear0 := String(gear[0]) if not gear.is_empty() else ""
	var kit_key0 := JourneyPurse.kit_id(kit_gear0) if kit_gear0 != "" else ""
	var kit_n0 := kit_count(led, slot, kit_gear0) if kit_gear0 != "" else 0

	# ---- the door, at seven in the evening: by day the regulars are out, and nobody would be there to rob or to see it.
	var till := 19 * 60 - FlagonDoor.valley_minute_of_day(v)
	if till > 0:
		ValleyOrientation.pass_minutes(v, till)
		await _frames(4)
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set_hour(v.atmosphere_rig.get_hour(), true)
	var e := FlagonDoor.of(v).entry()
	var od: Vector3 = e.get("out_dir", Vector3.ZERO)
	v.player_actor.global_position = (e["outside"] as Vector3) + Vector3(0.0, 0.05, 0.0)
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = atan2(-od.x, -od.z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _physics(2)
	v.action_context_interact()
	var inn: Node = await _wait_inn(launcher)
	if inn == null or not bool(inn.call(&"is_interior")):
		_gate("IP03", false, "the door enters the Flagon", "scene=%s" % launcher.active_scene_id)
		_finish(launcher)
		return
	var jp := InnJourneyPurse.find(inn)
	var b: Object = inn.get("bubble")
	var store: Object = b.get("store")
	var p_id := int(((b.get("players") as Dictionary)[slot] as Dictionary).person)
	var inn_led: ItemLedger = inn.get("item_ledger")

	# ---- IP03: the inn's readout on entry.
	var ri := inn_readings(inn, slot)
	var wealth0 := int((store.get("persons") as Dictionary)[p_id].wealth)
	_gate("IP03", jp != null and all_equal(ri, 117, 7) and wealth0 == JourneyPurse.cp_to_wealth_fx(117)
		and kit_gear0 != "" and kit_count(inn_led, slot, kit_gear0) == kit_n0,
		"the inn's purse readout on entry is the journey's 117 cp and the satchel is the valley's",
		"readings %s; Person %.2f crowns; %s x%d" % [JSON.stringify(ri), float(wealth0) / PeopleE.FX_ONE, kit_key0,
			kit_count(inn_led, slot, kit_gear0)])

	# ---- IP04: an ale and a flint kit.
	var ha: Node = inn.get("hearth_activities")
	var tg: Node = inn.get("patron_tales_gear")
	var ale: Dictionary = ha.call(&"perform_action", "taproom_hearth", "order_spiced_ale", slot)
	var kit: Dictionary = tg.call(&"perform_action", "inn_peddler_pack", "buy_flint_tinder", slot)
	await _frames(2)
	var x := int(ale.get("cost_silver", 0))
	var y := int(kit.get("cost_silver", 0))
	var flint_key := "peddler_flint_tinder_kit|dry|fine"
	var r2 := inn_readings(inn, slot)
	_gate("IP04", bool(ale.get("ok", false)) and bool(kit.get("ok", false)) and x > 0 and y > 0
		and all_equal(r2, 117 - x - y, 7) and stack_count(inn_led, slot, flint_key) == 1,
		"an ale for X and the peddler's flint kit for Y come out of the journey purse; the kit is in the satchel",
		"X=%d Y=%d readings %s; %s x%d" % [x, y, JSON.stringify(r2), flint_key, stack_count(inn_led, slot, flint_key)])

	# ---- IP05: Tobble's purse.
	var a: RigActor = (inn.get("pc") as PlayerController).actor
	var tobble: RigActor = (b.get("npcs") as Dictionary)[store.call(&"person_by_key", &"tobble")]
	a.global_position = tobble.global_position + Vector3(0.6, 0.15, -0.6)
	a.velocity = Vector3.ZERO
	a.reset_physics_interpolation()
	b.call(&"teleported", a)
	await _physics(6)
	var thefts0 := (b.get("deed_log") as Array).filter(func(d): return d.kind_name == "Theft").size()
	var before_theft := jp.reconcile()
	inn.call(&"send", &"take_item", {"from": tobble.actor_id, "item": "purse"})
	var tw := 0
	while jp.reconcile() == before_theft and tw < 900:   # the store applies the deed on its next minute
		await _physics(1)
		tw += 1
	await _frames(2)
	var thefts: Array = (b.get("deed_log") as Array).filter(func(d): return d.kind_name == "Theft")
	var lifted := int((thefts.back() as Dictionary).payload[0]) if thefts.size() > thefts0 else 0
	var t_cp := lifted * JourneyPurse.CP_PER_CROWN
	var after_theft := 117 - x - y + t_cp
	var r3 := inn_readings(inn, slot)
	_gate("IP05", lifted > 0 and all_equal(r3, after_theft, 7),
		"a theft in the inn adds its crowns to the journey purse (1 crown = %d cp)" % JourneyPurse.CP_PER_CROWN,
		"lifted %d crowns = %d cp; readings %s" % [lifted, t_cp, JSON.stringify(r3)])

	# ---- IP06: a save made inside.
	var qs: Dictionary = inn.call(&"quicksave", "inn purse", true)
	var parked := launcher.get("_parked_valley") as LivingValley        # the save is the journey itself, with what was won inside in it
	var journey_saved: bool = parked != null and String(qs.get("path", "")) == parked.quick_save_path() and parked.session.purse.coin(slot) == after_theft
	var stew: Dictionary = ha.call(&"perform_action", "taproom_hearth", "eat_mutton_stew", slot)
	await _frames(2)
	var after_stew := jp.reconcile()
	var ql: Dictionary = inn.call(&"quickload")
	await _frames(2)
	var r4 := inn_readings(inn, slot)
	_gate("IP06", bool(qs.get("ok", false)) and journey_saved and bool(stew.get("ok", false)) and after_stew == after_theft - int(stew.get("cost_silver", 0))
		and bool(ql.get("ok", false)) and all_equal(r4, after_theft, 7) and stack_count(inn_led, slot, flint_key) == 1,
		"a save made inside is the journey's, with its purse and satchel (the stew after it is undone by the load)",
		"saved %d, stew -> %d, loaded %s" % [after_theft, after_stew, JSON.stringify(r4)])

	# ---- IP07: back out through the door.
	var pc: PlayerController = inn.get("pc")
	pc.actor.global_position = inn.call(&"vpos", InnT.SPAWN_V) + Vector3(0.0, 0.05, 0.0)
	pc.actor.velocity = Vector3.ZERO
	pc.cam_yaw = 0.0
	pc.cam_pitch = 0.0
	await _physics(4)
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	inn.call(&"_unhandled_input", ev)
	var waited := 0
	while launcher.active_scene_id != "valley" and waited < 600:
		await _frames(1)
		waited += 1
	var v2 := launcher.active_world as LivingValley
	if v2 == null or v2.session == null:
		_gate("IP07", false, "back out through the door", "scene=%s" % launcher.active_scene_id)
		_finish(launcher)
		return
	await _frames(3)
	var led2: ItemLedger = v2.session.m9_world.item_ledger
	var r5 := valley_readings(v2, slot)
	v2.session.deeds.reconcile_purse(slot)
	r5["person"] = int(v2.session.deeds.store.persons[v2.session.deeds.person_of(slot)].wealth) / PeopleE.FX_ONE
	var ret: Dictionary = FlagonDoor.of(v2).last_purse_return
	_gate("IP07", all_equal(r5, after_theft, 7) and stack_count(led2, slot, flint_key) == 1
		and kit_count(led2, slot, kit_gear0) == kit_n0 and bool(ret.get("ok", false)),
		"outside, the valley purse is 117 - X - Y + theft on all six readings; the peddler's kit and the background kit are in the ledger",
		"117 - %d - %d + %d = %d; readings %s; %s x%d; %s x%d" % [x, y, t_cp, after_theft, JSON.stringify(r5), flint_key,
			stack_count(led2, slot, flint_key), kit_key0, kit_count(led2, slot, kit_gear0)])

	# ---- IP09: the inn's theft reaches Belorgard's people; the next day a resident has it second-hand.
	var rec: Array = ((ret.get("deeds", {}) as Dictionary).get("recorded", []) as Array)
	var theft_rec: Dictionary = {}
	for r_v: Variant in rec:
		if String((r_v as Dictionary).get("kind", "")) == "Theft":
			theft_rec = r_v
	v2.session.deeds.advance_days(1)
	var holders: Array = v2.session.deeds.second_hand_holders(slot)
	var line := {}
	for h: Dictionary in holders:
		if not bool(h.get("guard", false)):
			line = v2.session.deeds.opener(slot, String(h.key))
			if String(line.get("deed_line", "")) != "":
				break
	var goal: Dictionary = v2.session.deeds.arrest_goal(slot)
	_gate("IP09", ctrl_holders.is_empty() and not theft_rec.is_empty() and not holders.is_empty()
		and String(line.get("deed_line", "")) != "" and String(line.get("source_name", "")) != "" and int(line.get("hops", 0)) >= 1,
		"a theft in the Flagon is known in Belorgard the next day: a second-hand line naming its source (control trip: none)",
		"control: %d holders, warrant %s | inn theft from %s -> Belorgard deed (victim %d, witnesses %s); a day later %d holders; %s (hops %d, from %s): \"%s\"; warrant: %s" % [
			ctrl_holders.size(), str(not ctrl_goal.is_empty()), String(theft_rec.get("inn_victim", "")), int(theft_rec.get("victim", 0)),
			str(theft_rec.get("witnesses", [])), holders.size(), String(line.get("speaker_name", "")), int(line.get("hops", 0)),
			String(line.get("source_name", "")), String(line.get("deed_line", "")), String(goal.get("guard_name", "none"))])

	# ---- IP10: through the door, buy, then F7 (realm travel) out instead of the door: the same hand-back.
	var v3 := v2
	if v3.atmosphere_rig != null:
		v3.atmosphere_rig.set_hour(v3.atmosphere_rig.get_hour(), true)
	var e3 := FlagonDoor.of(v3).entry()
	var od3: Vector3 = e3.get("out_dir", Vector3.ZERO)
	v3.player_actor.global_position = (e3["outside"] as Vector3) + Vector3(0.0, 0.05, 0.0)
	v3.player_actor.velocity = Vector3.ZERO
	v3.player_actor.face_yaw = atan2(-od3.x, -od3.z)
	v3.player_ctrl.cam_yaw = v3.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _physics(2)
	v3.action_context_interact()
	var inn3: Node = await _wait_inn(launcher)
	var f7_ok := false
	var inn_purse3 := -1
	var r6: Dictionary = {}
	var flint3 := -1
	var buy3: Dictionary = {}
	if inn3 != null and bool(inn3.call(&"is_interior")):
		buy3 = (inn3.get("patron_tales_gear") as Node).call(&"perform_action", "inn_peddler_pack", "buy_flint_tinder", slot)
		await _frames(2)
		inn_purse3 = InnJourneyPurse.find(inn3).reconcile()
		var tr3: Dictionary = launcher.travel_to_realm("valley", {"slot": slot})
		var w3 := 0
		while launcher.active_scene_id != "valley" and w3 < 600:
			await _frames(1)
			w3 += 1
		var v4 := launcher.active_world as LivingValley
		if bool(tr3.get("ok", false)) and v4 != null and v4.session != null:
			await _frames(3)
			r6 = valley_readings(v4, slot)
			v4.session.deeds.reconcile_purse(slot)
			r6["person"] = int(v4.session.deeds.store.persons[v4.session.deeds.person_of(slot)].wealth) / PeopleE.FX_ONE
			flint3 = stack_count(v4.session.m9_world.item_ledger, slot, flint_key)
			f7_ok = String(tr3.get("via", "")) == "road" and launcher.active_interior.is_empty()
	_gate("IP10", bool(buy3.get("ok", false)) and f7_ok and inn_purse3 == after_theft - int(buy3.get("cost_silver", 0))
		and all_equal(r6, inn_purse3, 7) and flint3 == 2,
		"F7 out of a door-entered inn hands the purse and satchel back like the door (all six readings = the inn's purse)",
		"bought %d, inn purse %d; F7 out (%s): readings %s; %s x%d" % [int(buy3.get("cost_silver", 0)), inn_purse3, str(f7_ok),
			JSON.stringify(r6), flint_key, flint3])

	# ---- IP08: F7 (realm travel, not the door) keeps the inn's standalone purse.
	var tr: Dictionary = launcher.travel_to_realm("inn", {"slot": slot})
	var inn2: Node = await _wait_inn(launcher) if bool(tr.get("ok", false)) else null
	if inn2 == null:
		_gate("IP08", false, "F7 into the inn", str(tr))
		_finish(launcher)
		return
	var b2: Object = inn2.get("bubble")
	var p2 := int(((b2.get("players") as Dictionary)[slot] as Dictionary).person)
	var w2 := int((b2.get("store").get("persons") as Dictionary)[p2].wealth)
	var op2: Dictionary = ((b2.get("players") as Dictionary)[slot] as Dictionary).opening
	var pre := Opening.preset(String(op2.get("background", "")))
	var led3: ItemLedger = inn2.get("item_ledger")
	_gate("IP08", not bool(inn2.call(&"is_interior")) and InnJourneyPurse.find(inn2) == null
		and (inn2.call(&"journey_purse_out") as Dictionary).is_empty()
		and int(led3.slot_state(slot).get("coin", -1)) == 45 and w2 == int(pre.get("coin", 5)) * PeopleE.FX_ONE,
		"F7 into the inn keeps its standalone purse (the inn's 45 and the background's crowns)",
		"interior=%s ledger coin %d, Person %d crowns (preset %s: %d)" % [str(inn2.call(&"is_interior")),
			int(led3.slot_state(slot).get("coin", -1)), w2 / PeopleE.FX_ONE, String(op2.get("background", "")), int(pre.get("coin", 5))])
	_finish(launcher)


func _finish(launcher: RealmLauncher = null) -> void:
	if launcher != null and is_instance_valid(launcher):
		launcher.return_to_menu()
		await _frames(3)
		root.remove_child(launcher)
		launcher.free()
		await _frames(2)
	DoorTestT._rm_tree(_tmp_root)
	print("==========================================================================")
	print("INN_PURSE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	for f: String in _failures:
		printerr("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)
