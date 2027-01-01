extends SceneTree
## Vertical slice WS2: Belorgard's tavern door enters the Sunken Flagon, and back out (slice plan Q3, lead decision
## (e)), through the real launcher and the MainMenu wizard (headless):
##   FD01  the valley runs the OPENING for the player (Opening.apply in Belorgard's people) with the wizard's background
##   FD02  the door anchor exists on the tavern (World's `tavern_entry`, else the minimal anchor) with the HUD prompt
##   FD03  the interact key at the door enters the inn scene as an interior (no carriage hop in the travel journal)
##   FD04  the interior shares the session: journey (OPENING preset, name), seed, the valley's time of day
##   FD05  the inn's door, turned toward the way out, offers the way back and the interact key takes it
##   FD06  back in the valley: same seed, same Chronicle (hash at the restore), same journey
##   FD07  same purse and item ledger (WS7's one purse) as when the player went in
##   FD08  the time of day is the minute the player went in plus the minutes spent inside
##   FD09  the player stands on the forecourt outside the door, facing out of it
##   FD10  the valley's OPENING tie is the same after the round trip
##   FD11  "Rest at the tavern" is offered by the Flagon's door (World's hand-off); the doorway itself enters
##   FD12  walking in through the open doorway (no key) enters the Flagon too
##   FD13  inside, the date is the valley's day in the calendar's words ("the 17th of Ciderfall"), never "day 120"
##
##   godot --headless --path game --script res://tests/slice_ws2/test_flagon_door.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const RngT := preload("res://core/rng.gd")
const InnT := preload("res://scenes/inn/inn_evening.gd")

var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var _tmp_root := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	as_before()                          # this suite is about the room behind the door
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


## A shared journey begins as a player's does: the Flagon as the town's own hall with its upper floor, and one word at its door until Marta
## has welcomed him. A test of the room behind the door, which journeys begun before the hall still have, says so before it begins:
## as_before(). (They all had the old room, and no suite but five saw the hall a player gets: the lead, 1 January.) For a comparison by
## hand on the same tree: REALM_TEST_AS_BEFORE=1 begins every shared journey the old way.
static var rooms := RoomsSwitch.OLD if OS.get_environment("REALM_TEST_AS_BEFORE") == "1" else RoomsSwitch.NEW_JOURNEYS
static var one_verb := OS.get_environment("REALM_TEST_AS_BEFORE") != "1"


## The shared journeys of this test begin with the room behind the Flagon's door, and ask for a bed on their first afternoon.
static func as_before() -> void:
	rooms = RoomsSwitch.OLD
	one_verb = false


## The living village behind the title, as a player has it: 220 MB and some seconds a start, so only a test about it asks for it.
static var living_title := false


static func make_launcher(tree: SceneTree, tmp_root: String, tag: String) -> RealmLauncher:
	RoomsSwitch.new_journeys = rooms
	FlagonDoor.one_verb = one_verb
	var saves := tmp_root.path_join(tag + "_saves")
	var prefs := tmp_root.path_join(tag + "_prefs")
	DirAccess.make_dir_recursive_absolute(saves)
	DirAccess.make_dir_recursive_absolute(prefs)
	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = living_title
	launcher.saves_root = saves
	launcher.prefs_dir = prefs
	launcher.slot = 0
	tree.root.add_child(launcher)
	return launcher


## The wizard: preset, seed, start settlement (roster index), background family (first match; else the first one).
static func wizard_journey(launcher: RealmLauncher, preset: String, seed_val: int, roster_pick: int, family: String) -> Dictionary:
	var menu := launcher.menu_node
	menu.select_preset(preset)
	menu.set_world_seed(seed_val)
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)):
		return {"ok": false, "error": "watch world: " + String(booted.get("error", ""))}
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	if roster.is_empty():
		return {"ok": false, "error": "empty roster"}
	var sid := int((roster[clampi(roster_pick, 0, roster.size() - 1)] as Dictionary)["id"])
	var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
	var bg_id := ""
	var bgs: Array = gen.get("backgrounds", []) as Array
	for bg: Dictionary in bgs:
		if String(bg.get("archetype", "")) == family:
			bg_id = String(bg["id"])
			break
	if bg_id == "" and not bgs.is_empty():
		bg_id = String((bgs[0] as Dictionary)["id"])
	if bg_id == "":
		return {"ok": false, "error": "no background"}
	menu.spawn_picker.select_background(0, bg_id)
	var cfg := menu.launch_new_world()
	return {"ok": bool(cfg.get("ok", false)), "cfg": cfg, "sid": sid, "bg_id": bg_id, "error": String(cfg.get("error", ""))}


func _run() -> void:
	print("==========================================================================")
	print("REALMGDX -- SLICE WS2 THE FLAGON'S DOOR (valley -> door -> inn -> door -> valley)")
	print("==========================================================================")
	_tmp_root = OS.get_user_data_dir().path_join("slice_ws2_door_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var launcher := make_launcher(self, _tmp_root, "door")
	await _frames(3)
	var j: Dictionary = wizard_journey(launcher, "old_empire", 11, 0, "culture_kin")
	await _frames(4)
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null or v.session == null:
		_gate("FD01", false, "New Journey boots the valley", String(j.get("error", "")))
		_finish()
		return
	var slot := v.local_slot
	var s := v.session
	# Hold the sky clock so the minute the player goes in is the same on every machine (frame time is wall time).
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set_hour(v.atmosphere_rig.get_hour(), true)

	# ---- FD01: the OPENING in the valley's people, with the wizard's background.
	var vo := ValleyOpening.of(v)
	var op: Dictionary = vo.result_for(slot)
	var tie: Dictionary = op.get("tie", {}) as Dictionary
	var preset := s.opening_preset_id()
	var pkey := vo.partner_key(slot)
	var line0 := ""
	var line_kind := ""
	if vo.partner_of(slot) != 0:
		var raw: Dictionary = s.deeds.dialogue.choose(int(op["person"]), vo.partner_of(slot), "open")
		var enr := vo.enrich(slot, raw)
		if not (enr.get("lines", []) as Array).is_empty():
			line0 = String((enr["lines"][0] as Dictionary).get("text", ""))
			line_kind = String((enr["lines"][0] as Dictionary).get("kind", ""))
		s.deeds.dialogue.choose(int(op["person"]), vo.partner_of(slot), "farewell")
	_gate("FD01", preset != "" and String(op.get("background", "")) == preset and vo.partner_of(slot) != 0
		and String(op.get("hook", "")) != "" and line_kind == "personal_tie",
		"Opening.apply runs for the player in the valley session with the wizard's background",
		"preset=%s tie=%s partner=%s hook=\"%s\" first line(%s)=\"%s\"" % [preset, String(tie.get("kind", "")), pkey,
			String(op.get("hook", "")), line_kind, line0.substr(0, 70)])

	# ---- WS7 purse and ledger: buy a measure of grain so the purse is not the starting one.
	s.surfaces.submit(slot, &"buy", {source = &"market", good = &"grain", qty = 1})
	s.surfaces.flush()
	s.purse.reconcile(slot)
	var coin0 := s.purse.coin(slot)
	var readings0 := s.purse.readings(slot)
	var ledger0 := RngT.hash_variant(s.m9_world.item_ledger.to_dict(slot))
	var grain0 := s.surfaces.goods_of(slot, &"grain")

	# ---- FD02: the door.
	var door := FlagonDoor.of(v)
	var e := door.entry()
	var tavern_site := Vector3.INF
	for st: Dictionary in v.world.landscape.site_plan.sites:
		if String(st["id"]) == "tavern":
			tavern_site = Vector3((st["pos"] as Vector2).x, 0.0, (st["pos"] as Vector2).y)
	var door_p: Vector3 = e.get("door", Vector3.INF)
	var outside: Vector3 = e.get("outside", Vector3.INF)
	var od: Vector3 = e.get("out_dir", Vector3.ZERO)
	var a := v.player_actor
	a.global_position = outside + Vector3(0.0, 0.05, 0.0)
	a.velocity = Vector3.ZERO
	a.face_yaw = atan2(-od.x, -od.z)   # facing the door
	await _physics(2)
	var prompt := FlagonDoor.prompt_for(v, a.global_position)
	_gate("FD02", not e.is_empty() and Vector2(door_p.x - tavern_site.x, door_p.z - tavern_site.z).length() < 6.0
		and door.at_door(a.global_position) and prompt == "[@interact] Enter the Sunken Flagon",
		"the tavern's door anchor and its prompt", "source=%s door=%s outside=%s prompt=\"%s\"" % [
			String(e.get("source", "")), str(door_p), str(outside), prompt])

	var seed0 := s.world_seed
	var hash0 := String(s.chronicle.call(&"state_hash"))
	var tick0 := int(s.chronicle.call(&"get_tick"))
	var minute0 := FlagonDoor.valley_minute_of_day(v)
	var bg0 := String((s.journey.get("background", {}) as Dictionary).get("id", ""))
	var sid0 := s.active_settlement_id
	var hops0 := str(launcher.export_travel_journal_state().get("hop_seq", -1))

	# ---- FD03: the interact key at the door.
	v.action_context_interact()
	var waited := 0
	while launcher.active_scene_id != "inn" and waited < 600:
		await _frames(1)
		waited += 1
	var inn: Node = launcher.active_world
	var hops1 := str(launcher.export_travel_journal_state().get("hop_seq", -2))
	_gate("FD03", launcher.active_scene_id == "inn" and inn != null and bool(inn.call(&"is_interior"))
		and hops1 == hops0 and String(launcher.active_interior.get("id", "")) == "sunken_flagon",
		"the interact key at the door enters the Sunken Flagon as an interior (no carriage hop)",
		"scene=%s frames=%d interior=%s carriage hops %s -> %s" % [launcher.active_scene_id, waited, str(launcher.active_interior), hops0, hops1])
	if launcher.active_scene_id != "inn" or inn == null:
		_finish(launcher)
		return
	await _physics(20)
	var b: Object = inn.get("bubble")
	var held_frames := 0
	while bool(b.get("people_hold")) and held_frames < 6000:
		await _physics(1)          # the room streams in; the people wait for it (and so does the clock)
		held_frames += 1
	var inn_minute := posmod(int(b.get("store").get("tick")), 1440)
	var inn_op: Dictionary = (b.get("players") as Dictionary)[slot].opening if (b.get("players") as Dictionary).has(slot) else {}
	_gate("FD04", String(inn.get("local_preset")) == preset and int(launcher.active_session_config.get("seed", 0)) == seed0
		and inn_minute == minute0 and String((inn_op.get("tie", {}) as Dictionary).get("kind", "")) == String(tie.get("kind", "")),
		"the interior shares the session: OPENING preset, seed, the valley's time of day, the same kind of tie",
		"preset=%s seed=%d inn %02d:%02d valley %02d:%02d tie=%s/%s name=%s" % [String(inn.get("local_preset")),
			int(launcher.active_session_config.get("seed", 0)), inn_minute / 60, inn_minute % 60, minute0 / 60, minute0 % 60,
			String((inn_op.get("tie", {}) as Dictionary).get("kind", "")), String(tie.get("kind", "")), String(inn.get("local_name"))])

	var cal0 := CalendarHud.decompose_tick(tick0)
	var want_date := "the %s of %s" % [ChronicleFormat.ordinal(int(cal0["day"])), String(cal0["month_name"])]
	var inn_date := String(inn.call(&"realm_date")) if inn.has_method(&"realm_date") else ""
	_gate("FD13", inn_date == want_date and not inn_date.to_lower().contains("day "),
		"inside, the date is the valley's day in the calendar's words", "inn \"%s\" valley \"%s\"" % [inn_date, want_date])

	# ---- FD05: turn round at the threshold and use the door.
	var pc: PlayerController = inn.get("pc")
	var ia: RigActor = pc.actor
	ia.global_position = inn.call(&"vpos", InnT.SPAWN_V) + Vector3(0.0, 0.05, 0.0)
	ia.velocity = Vector3.ZERO
	pc.cam_yaw = 0.0          # forward -Z: down the way the player came in
	pc.cam_pitch = 0.0
	await _physics(90)        # a little time inside
	var it: Dictionary = inn.call(&"interaction")
	var elapsed := int(inn.call(&"interior_elapsed_minutes"))
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	inn.call(&"_unhandled_input", ev)
	waited = 0
	while launcher.active_scene_id != "valley" and waited < 600:
		await _frames(1)
		waited += 1
	_gate("FD05", String(it.get("kind", "")) == "flagon_exit" and launcher.active_scene_id == "valley",
		"the inn's door, turned toward the way out, takes the player back out", "prompt kind=%s place=%s frames=%d elapsed=%d min" % [
			String(it.get("kind", "")), String(it.get("name", "")), waited, elapsed])
	var v2 := launcher.active_world as LivingValley
	if v2 == null or v2.session == null:
		_finish(launcher)
		return
	await _frames(3)
	var s2 := v2.session
	var arr: Dictionary = FlagonDoor.of(v2).last_arrival
	var bg1 := String((s2.journey.get("background", {}) as Dictionary).get("id", ""))
	_gate("FD06", s2.world_seed == seed0 and String(arr.get("restored_hash", "")) == hash0 and int(arr.get("restored_tick", -1)) == tick0
		and bg1 == bg0 and s2.active_settlement_id == sid0 and s2.opening_preset_id() == preset,
		"back in the valley: the same seed, Chronicle and journey",
		"seed %d->%d hash %s->%s tick %d->%d bg %s->%s sid %d->%d" % [seed0, s2.world_seed, hash0.substr(0, 14),
			String(arr.get("restored_hash", "")).substr(0, 14), tick0, int(arr.get("restored_tick", -1)), bg0, bg1, sid0, s2.active_settlement_id])
	s2.purse.reconcile(slot)
	var coin1 := s2.purse.coin(slot)
	var ledger1 := RngT.hash_variant(s2.m9_world.item_ledger.to_dict(slot))
	_gate("FD07", coin1 == coin0 and ledger1 == ledger0 and s2.surfaces.goods_of(slot, &"grain") == grain0
		and JSON.stringify(s2.purse.readings(slot)) == JSON.stringify(readings0),
		"the same purse and item ledger (WS7's one purse) as when the player went in",
		"coin %d->%d grain %d->%d ledger %s->%s" % [coin0, coin1, grain0, s2.surfaces.goods_of(slot, &"grain"), ledger0.substr(0, 12), ledger1.substr(0, 12)])
	var minute1 := FlagonDoor.valley_minute_of_day(v2)
	var want := posmod(minute0 + int(arr.get("elapsed_min", 0)), 1440)
	# The Chronicle runs hour by hour (it reports the last hour it stepped); the sky shows the minute.
	var ch_min := posmod(int(s2.chronicle.call(&"get_tick")), 1440)
	_gate("FD08", minute1 == want and int(arr.get("elapsed_min", -1)) == elapsed and elapsed >= 1
		and int(arr.get("target_tick", -1)) == tick0 + (minute0 - posmod(tick0, 1440)) + elapsed
		and posmod(want - ch_min, 1440) < 60,
		"the time of day is the minute the player went in plus the minutes spent inside",
		"went in %02d:%02d, %d min inside, out at %02d:%02d (Chronicle %02d:%02d)" % [minute0 / 60, minute0 % 60, elapsed,
			minute1 / 60, minute1 % 60, posmod(int(s2.chronicle.call(&"get_tick")), 1440) / 60, posmod(int(s2.chronicle.call(&"get_tick")), 1440) % 60])
	var a2 := v2.player_actor
	var e2 := FlagonDoor.of(v2).entry()
	var out2: Vector3 = e2.get("outside", Vector3.INF)
	var od2: Vector3 = e2.get("out_dir", Vector3.ZERO)
	var face2 := Vector3(sin(a2.face_yaw), 0.0, cos(a2.face_yaw))
	# Straight out of the door, from the door step up to ARRIVE_OUT_M (the camera's boom outside the walls too).
	var rel := a2.global_position - out2
	var along := rel.dot(od2)
	var dpos := Vector2(rel.x - od2.x * along, rel.z - od2.z * along).length()
	_gate("FD09", bool(arr.get("placed", false)) and dpos < 0.6 and face2.dot(od2) > 0.9
		and along > -0.3 and along < FlagonDoor.ARRIVE_OUT_M - FlagonDoor.OUT_STEP_M + 0.3
		and Vector2(out2.x - outside.x, out2.z - outside.z).length() < 0.6,
		"the player stands on the forecourt outside the door, facing out of it",
		"pos=%s outside=%s %.2f m out from the step, %.2f m aside, facing.out=%.2f" % [str(a2.global_position), str(out2), along, dpos, face2.dot(od2)])
	var vo2 := ValleyOpening.of(v2)
	_gate("FD10", vo2.partner_key(slot) == pkey and pkey != ""
		and String((vo2.result_for(slot).get("tie", {}) as Dictionary).get("kind", "")) == String(tie.get("kind", "")),
		"the valley's OPENING tie is the same after the round trip", "%s -> %s" % [pkey, vo2.partner_key(slot)])
	# ---- FD11: "Rest at the tavern" is offered at the Flagon's door now (World's hand-off), off the doorway itself.
	var legacy := v2.world.world_pos(Vector3(v2.world.anchors.tavern_door))
	var rp := FlagonDoor.of(v2).rest_point(legacy)
	var rest_spot: Vector3 = (e2["door"] as Vector3) + od2 * 2.4
	var rest_prompt := String(v2.hud.call(&"_resolve_parent_proximity_prompt", v2, rest_spot))
	var door_prompt := String(v2.hud.call(&"_resolve_parent_proximity_prompt", v2, out2))
	var legacy_prompt := String(v2.hud.call(&"_resolve_parent_proximity_prompt", v2, legacy))
	_gate("FD11", rp.is_equal_approx(e2["door"] as Vector3) and rest_prompt == "[@interact] Rest at the tavern"
		and door_prompt == "[@interact] Enter the Sunken Flagon" and legacy_prompt != "[@interact] Rest at the tavern",
		"the rest is offered by the Flagon's door (the doorway itself enters); the old anchor no longer offers it",
		"rest point %s (legacy %s); 2.4 m out \"%s\", at the door \"%s\", legacy anchor \"%s\"" % [str(rp), str(legacy), rest_prompt, door_prompt, legacy_prompt])

	# ---- FD12: walking in through the open doorway (no key) goes in too.
	a2.global_position = (e2["door"] as Vector3) - od2 * 0.5 + Vector3(0.0, 0.05, 0.0)
	a2.velocity = -od2 * 1.4
	var walk_in := FlagonDoor.of(v2).walking_in(a2.global_position, a2.velocity)
	FlagonDoor.of(v2)._physics_process(1.0 / 60.0)
	waited = 0
	while launcher.active_scene_id != "inn" and waited < 600:
		await _frames(1)
		waited += 1
	_gate("FD12", walk_in and launcher.active_scene_id == "inn" and launcher.active_interior.get("id", "") == "sunken_flagon",
		"walking in through the open doorway enters the Flagon", "walking_in=%s scene=%s frames=%d entry=%s" % [str(walk_in),
			launcher.active_scene_id, waited, String(e2.get("source", ""))])
	_finish(launcher)


func _finish(launcher: RealmLauncher = null) -> void:
	if launcher != null and is_instance_valid(launcher):
		launcher.return_to_menu()
		await _frames(3)
		root.remove_child(launcher)
		launcher.free()
		await _frames(2)
	_rm_tree(_tmp_root)
	print("==========================================================================")
	print("SLICE_WS2_FLAGON_DOOR_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	for f: String in _failures:
		printerr("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)
