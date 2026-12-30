extends SceneTree
## Fighting from the saddle in the Living Valley, end to end by keys (the saddle's half of lane N's test_n_water_e2e.gd, and
## what the player must be told and may not lose).
##   RIDE     stock gear leaves her ride as it was, to the last bit; planted: a curb bridle does not
##   FIND     the stable's card names the war saddle, its price and its use; Maud has a word on it; the refusal names it
##   GEAR     a war saddle bought at Harrow's Stable and fitted; barding changes her speed and what a gait costs her
##   SADDLE   an ash spear and a gallop's run-up: a couched lance, its point in the man; cuts to either side
##   LANCE    whom a couched lance strikes at the gallop goes down and out of her way, lies, and gets up
##   THROWN   a heavy blow throws him: he lands beside her, on foot, alive, and fights on foot as before he had the saddle
##   GEARSAVE save, Title, Continue: fitted and bought gear kept; back in the riding saddle he is refused, that saves too, and
##            the war saddle is still his; a mare put in her stall takes nothing with her
##   ORPHANS  none at teardown
## Exit code = failures. SADDLE_VIEW=fp and SADDLE_FILM=<dir> with a window save pictures; SADDLE_TRACE=1 prints the ride.
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_valley_saddle.gd

const Stage := preload("res://mounts/tests/saddle_stage.gd")
const SCENE_LAUNCHER := "res://scenes/launcher.tscn"
const YARD_GATE_Z := 16.0          # the training yard's west gate (its fence is open there), seed 1

var _passed := 0
var _failed := 0
var _root_dir := ""
var _launcher: Node = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _seconds(s: float) -> void:
	var n := int(ceil(s * float(Engine.physics_ticks_per_second)))
	for _i in n:
		await physics_frame
	await process_frame


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var it := d.get_next()
	while it != "":
		if it != "." and it != "..":
			var full := path.path_join(it)
			if d.current_is_dir():
				_rm(full)
			else:
				DirAccess.remove_absolute(full)
		it = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _valley() -> LivingValley:
	var w: Variant = _launcher.get("active_world") if _launcher != null else null
	if w is LivingValley and is_instance_valid(w) and (w as Node).is_inside_tree() and bool((w as LivingValley)._ready_done):
		return w as LivingValley
	return null


func _wait_valley(timeout_s: float) -> LivingValley:
	var end := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while Time.get_ticks_msec() < end:
		var lv := _valley()
		if lv != null and String(_launcher.get("active_scene_id")) == "valley":
			await _frames(30)
			return _valley()
		await process_frame
	return null


func _press_interact() -> void:
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await _frames(2)
	var up := InputEventAction.new()
	up.action = &"interact"
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await _frames(1)


func _release_keys() -> void:
	for a: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"crouch", &"jump"]:
		if InputMap.has_action(a):
			Input.action_release(a)


func _stand(lv: LivingValley, p: Vector2, look_at: Vector2) -> void:
	var y := float(lv.world.ground_y_at(p.x, p.y)) + 0.05
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.y))
	_look(lv, look_at - p)
	await _frames(20)


## Turns the camera (as the mouse does) so the forward key moves along `d`, and the body to face it.
func _look(lv: LivingValley, d: Vector2) -> void:
	if d.length() < 0.001:
		return
	var dn := d.normalized()
	lv.player_ctrl.cam_yaw = atan2(-dn.x, -dn.y)
	lv.player_actor.face_yaw = atan2(dn.x, dn.y)


func _set_purse(lv: LivingValley, cp: int) -> void:
	var s := lv.session
	s.surfaces.credit_coin(lv.local_slot, cp - s.surfaces.coin_of(lv.local_slot))
	s.purse.reconcile(lv.local_slot)
	if s.deeds != null:
		s.deeds.reconcile_purse(lv.local_slot)


func _coin(lv: LivingValley) -> int:
	lv.session.purse.reconcile(lv.local_slot)
	return lv.session.surfaces.coin_of(lv.local_slot)


func _save_and_continue() -> LivingValley:
	var lv := _valley()
	var res: Dictionary = lv.action_quick_save(true)
	await _frames(2)
	_ok("SAVE", "the pause menu's Save Journey writes the journey", bool(res.get("ok", false)), str(res.get("error", "")))
	lv.request_return_to_menu()
	var end := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < end and (_valley() != null or String(_launcher.get("active_scene_id")) != "menu"):
		await process_frame
	await _frames(6)
	var menu: Node = _launcher.get("menu_node")
	var cr: Dictionary = menu.call(&"trigger_continue")
	_ok("SAVE", "Continue on the title loads the journey", bool(cr.get("ok", false)), String(cr.get("path", "")).get_file())
	return await _wait_valley(300.0)


func _run() -> void:
	print("== horse gear and fighting from the saddle, from New Journey ==")
	_root_dir = ProjectSettings.globalize_path("user://valley_saddle_%d" % OS.get_process_id())
	_rm(_root_dir)
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("prefs"))
	await _frames(2)
	await _ride()
	var base_orphans := _orphans()
	var packed := ResourceLoader.load(SCENE_LAUNCHER) as PackedScene
	_launcher = packed.instantiate()
	_launcher.set("parse_cli_on_ready", false)
	_launcher.set("auto_quit_on_exit", false)
	_launcher.set("enable_menu_backdrop", false)
	_launcher.set("saves_root", _root_dir.path_join("saves"))
	_launcher.set("prefs_dir", _root_dir.path_join("prefs"))
	_launcher.set("slot", 0)
	root.add_child(_launcher)
	await _frames(6)
	var menu: Node = _launcher.get("menu_node")
	var nj: Dictionary = menu.call(&"launch_new_world")
	_ok("START", "New Journey launches", bool(nj.get("ok", false)), "settlement=%s seed=%s" % [str(nj.get("settlement_name", "")), str(nj.get("seed", ""))])
	var lv := await _wait_valley(300.0)
	_ok("START", "the Living Valley is ready", lv != null)
	if lv == null:
		await _finish(base_orphans)
		return
	lv.ai_director.set_hour(10.0)
	_film_him = lv.player_actor
	if OS.get_environment("SADDLE_FILM") != "" and lv.atmosphere_rig != null:
		lv.atmosphere_rig.set_hour(11.0, true)
	await _frames(4)
	await _saddle(lv)
	await _finish(base_orphans)


# ------------------------------------------------------------------ the saddle

func _saddle(lv: LivingValley) -> void:
	var slot := lv.local_slot
	var vm := ValleyMounts.of(lv)
	var vs := ValleySaddle.find(lv)
	_ok("GEAR", "the saddle node is built with the valley", vs != null)
	if vs == null:
		return
	if OS.get_environment("SADDLE_ONLY") == "dagger" and OS.get_environment("SADDLE_FILM") != "":
		await _lend(lv, "rondel_dagger")          # the short blade as he sees it himself: ready, and a cut
		lv.player_ctrl.set_view(&"fp")
		await _seconds(1.0)
		_film_at(lv.player_actor.global_position, "dagger")
		await _seconds(0.5)
		await _foot_cut(lv)
		_film_at(lv.player_actor.global_position, "")
		quit(0)
		return
	await _lend(lv, "arming_sword")
	_foot0 = await _foot_cut(lv)
	_set_purse(lv, 500)                    # setup (not a player command): enough for a horse and its gear
	await _stand(lv, Vector2(vm.stable_anchor().x + 1.0, vm.stable_anchor().z), Vector2(vm.stable_anchor().x, vm.stable_anchor().z))
	await _press_interact()
	_ok("GEAR", "interact at the rail opens Harrow's Stable", vm._card != null and vm._card.is_open())
	vm._on_card_choice("buy")
	await _frames(2)
	_ok("GEAR", "the horse is bought", vm.owns_horse(slot))
	var ids: Array = vm.card_choices(slot).map(func(c: Dictionary) -> String: return String(c["id"]))
	_ok("GEAR", "owning a horse, the stable's card offers tack and gear", ids.has("gear"), str(ids))
	var price := int(MountGear.item("war_saddle")["price_cp"])
	var hint := String((vm.card_choices(slot)[ids.find("gear")] as Dictionary)["hint"]) if ids.has("gear") else ""
	_ok("FIND", "the card says what the war saddle costs and what it is for", hint.contains("war saddle") and hint.contains(str(price)) and hint.contains("fight"), hint)
	var said := String((vm.master_answer(slot, "tack")["lines"] as Array)[0])
	_ok("FIND", "Maud tells of it when asked", vm.master_topics().any(func(tp: Dictionary) -> bool: return tp["id"] == "maud:tack") and said.contains("war saddle"), said)
	_ok("FIND", "the refusal in a riding saddle names it", vm._refusal_line(slot).contains("war saddle") and vm._refusal_line(slot).contains("Harrow"), vm._refusal_line(slot))
	if vm._card == null or not vm._card.is_open():
		await _press_interact()
	vm._on_card_choice("gear")
	await _frames(2)
	_ok("GEAR", "the gear card opens", vs.card_open())
	var c0 := _coin(lv)
	var gch: Array = vs.card_choices(slot).map(func(c: Dictionary) -> String: return String(c["id"]))
	_ok("GEAR", "it offers the war saddle, the curb bridle and barding", gch.has("buy:war_saddle") and gch.has("buy:curb_bridle") and gch.has("buy:mail_barding"), str(gch))
	vs._on_card_choice("buy:war_saddle")
	await _frames(2)
	_ok("GEAR", "the war saddle is bought and fitted", vs.can_fight(slot) and _coin(lv) == c0 - int(MountGear.item("war_saddle")["price_cp"]), "%d -> %d" % [c0, _coin(lv)])
	var hb := vm.body(slot)
	vs._on_card_choice("buy:mail_barding")
	await _frames(2)
	var heavy_speed := hb.gear_speed
	var heavy_drain := hb.gear_drain
	vs._on_card_choice("fit:no_barding")
	await _frames(2)
	_ok("GEAR", "barding slows her and costs her stamina; taken off, she is herself", heavy_speed < 1.0 and heavy_drain > 1.0 and is_equal_approx(hb.gear_speed, 1.0), "mail %.2f/%.2f" % [heavy_speed, heavy_drain])
	vs._on_card_choice("leave")
	await _frames(2)
	# Saddle her at the rail; then an ash spear from the yard's armory rack (the yard's own interact, on foot).
	if not vm._card.is_open():
		await _press_interact()
	vm._on_card_choice("saddle")
	await _frames(4)
	await _lend(lv, "ash_spear")
	var wid := String(lv.weapon_loadout.get_active_loadout().get("weapon_id", ""))
	_ok("SADDLE", "an ash spear is in hand", wid.begins_with("wpn.polearm."), wid)
	# West of the training yard, on the line through its west gate: whistle her over and mount.
	var enc := lv.combat_encounters
	var dummy: Dictionary = {}
	for tg: Variant in enc._all_targets():
		if String((tg as Dictionary).get("id", "")) == "dummy_timber":
			dummy = tg as Dictionary
	_ok("SADDLE", "the training yard has its timber straw man", not dummy.is_empty())
	if dummy.is_empty():
		return
	var dpos: Vector3 = dummy["pos"]
	var lane_z := YARD_GATE_Z
	await _stand(lv, Vector2(dpos.x - 26.0, lane_z), Vector2(dpos.x, lane_z))
	var ev := InputEventAction.new()
	ev.action = &"call_horse"
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await _frames(1)
	var t := 0.0
	while t < 60.0 and hb.global_position.distance_to(lv.player_actor.global_position) > 3.0:
		await _seconds(0.5)
		t += 0.5
		if OS.has_environment("WHISTLE_TRACE"):
			print("   %.1f s: %s at %s, %.1f m/s, refuses '%s' %s, goes %s at %.1f, he is at %s" % [t, hb.mode, hb.global_position.snapped(Vector3.ONE * 0.1), hb.speed, hb.refusal, hb.refusals,
				hb.comes.dir.snapped(Vector3.ONE * 0.01) if hb.comes != null else null, hb.comes.speed if hb.comes != null else 0.0, lv.player_actor.global_position.snapped(Vector3.ONE * 0.1)])
	_ok("SADDLE", "whistled, she comes", hb.global_position.distance_to(lv.player_actor.global_position) <= 3.5,
		"%.1f s; she is %s at %s, he at %s, refused %s, on her way %s" % [t, hb.mode, hb.global_position, lv.player_actor.global_position, hb.refusals, hb.comes != null])
	if OS.has_environment("WHISTLE_ONLY"):
		quit(_failed)
		return
	if OS.get_environment("SADDLE_VIEW") == "fp":
		lv.player_ctrl.set_view(&"fp")                # the same ride seen by the rider himself
	_film_at(hb.global_position, "mount")
	for i in 6:                        # she may still be stepping up to him: ask again, as a player would
		await _seconds(0.6)
		if vm.is_mounted(slot):
			break
		var off := hb.global_position - lv.player_actor.global_position
		off.y = 0.0
		if off.length() > 2.0:          # she has strayed a few steps: he goes up to her
			var by := hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3
			await _stand(lv, Vector2(by.x, by.z), Vector2(hb.global_position.x, hb.global_position.z))
		await _press_interact()
	await _frames(20)
	_film_at(hb.global_position, "")
	_ok("SADDLE", "interact puts the rider in the saddle", vm.is_mounted(slot), "" if vm.is_mounted(slot) else "the screen says '%s', the key would take %s, she is %.1f m off, modal %s" % [
		lv.hud.prompt_text(), str(lv.interact_target()).left(200), hb.global_position.distance_to(lv.player_actor.global_position), lv._is_any_modal_open()])
	# A man stands in the lane, out before the gate (the yard's own straw man is fenced in: nobody can ride at him). Walk her out
	# west, then gallop back at him: a couched lance.
	var field := _meadow(lv, Vector2(dpos.x, dpos.z))
	_ok("SADDLE", "there is a meadow to gallop on", field != Vector2.INF, "%s, the yard is at %s" % [field, dpos])
	if field == Vector2.INF:
		return
	lane_z = field.y
	var man := _spawn_man(lv, "lane_man", field.x, lane_z)
	_ok("SADDLE", "a man stands in it", not man.is_empty())
	dpos = man["pos"]
	_man = man
	var measure := func(_slot: int, _res: Dictionary) -> void:
		var row := {"feet": _man["pos"], "radius": 0.45, "height": 1.7, "node": _man.get("actor")}
		_touch = float(MeleeContact.blade_gap(lv.player_actor.weapon_segment(), row, MeleeContact.boxes_of(row))[0])
		var her := Basis(Vector3.UP, hb.heading).inverse() * ((_man["pos"] as Vector3) - lv.player_actor.global_position)
		var is_at := (_man["actor"] as Node3D).global_position if is_instance_valid(_man.get("actor")) else Vector3.INF
		_told = "clip %.3f, he stood %s from the rider, his body %.2f m from his record, blade %s to %s" % [lv.player_actor.fsm.clip_t, str(her.snapped(Vector3.ONE * 0.01)), is_at.distance_to(_man["pos"]),
			str((lv.player_actor.weapon_segment()[0] as Vector3 - is_at).snapped(Vector3.ONE * 0.01)), str((lv.player_actor.weapon_segment()[1] as Vector3 - is_at).snapped(Vector3.ONE * 0.01))]
	vs.struck.connect(measure)
	var charges0 := vs.charges
	var st0 := hb.stamina
	var peak := await _gallop_at(lv, vs, hb, man)
	var wind := _wind
	var stood: Vector3 = man["pos"]
	var body := man.get("actor") as EncounterActor
	var clear := INF                     # from her body to him, and to where he stood (planted: not thrown aside)
	var track: Array[Vector3] = []       # the line she ran
	_film_him = body                     # (the lens stays with the fallen man)
	_film_at(man["pos"], "fallen")
	var down := false
	var a_touch := _touch
	for _i in 90:
		await _frames(1)
		var f := hb.forward()
		var ends := [hb.global_position - f * HorseBody.BODY_HALF, hb.global_position + f * HorseBody.BODY_HALF]
		var him: Vector3 = man["pos"]
		clear = minf(clear, _flat(Geometry3D.get_closest_point_to_segment(Vector3(him.x, ends[0].y, him.z), ends[0], ends[1]), him))
		track.append(ends[0])
		track.append(ends[1])
		down = down or (body.fsm.clip == &"laid_out" and body.fsm.clip_t >= 0.7)
	_ok("LANCE", "the blow throws him down", down)
	_ok("LANCE", "horse and man are never in one another", clear > 0.75, "%.2f m from her middle line to him" % clear)
	var lies: Vector3 = man["pos"]
	var off := INF
	var off_there := INF
	for q in track:
		off = minf(off, _flat(q, lies))
		off_there = minf(off_there, _flat(q, stood))
	_ok("LANCE", "he lies well clear of the line she ran", off > LIES_CLEAR_M, "%.2f m" % off)
	_ok("LANCE", "planted: where he stood he would not have", off_there < LIES_CLEAR_M, "%.2f m" % off_there)
	await _seconds(2.0)
	_film_him = lv.player_actor
	_film_at(hb.global_position, "")
	_ok("LANCE", "and he gets up again", body.fsm.state != ActionFSM.State.STAGGER and bool(man["alive"]))
	print("    (charge: peak %.1f m/s, run-up %.1f m)" % [peak, float(vs.run_up.get(slot, 0.0))])
	_ok("SADDLE", "a gallop's run-up with the spear couches a lance that strikes him", vs.charges > charges0 and String(vs.last_strike.get("kind", "")) == "lance"
		and bool(vs.last_strike.get("hit", false)) and float(vs.last_strike.get("damage_mult", 0.0)) > 1.5, str(vs.last_strike))
	_ok("SADDLE", "its point is in him when it strikes", a_touch < 0.12, "%.2f m from his body" % a_touch)
	_ok("SADDLE", "the charge costs her stamina; the rider stays up", wind < st0 and vm.is_mounted(slot), "%.1f -> %.1f" % [st0, wind])
	var lance_dmg := float(vs.last_strike.get("damage", 0.0))
	# The same again at a man with a bandit's health: that is the end of him, and he lies out of her way too.
	await _seconds(1.5)
	man["max_hp"] = 80.0                 # (left alone he recovers to his full health while she rides out)
	man["hp"] = 80.0
	body.vitals.max_hp = 80.0
	body.vitals.hp = 80.0
	man["pos"] = stood
	body.global_position = stood
	hb.stamina = st0
	await _gallop_at(lv, vs, hb, man)
	_film_him = body
	_film_at(stood, "slain")
	await _seconds(3.0)
	var rests: Vector3 = man["pos"]
	_ok("LANCE", "one with a bandit's health does not get up again", not bool(man["alive"]) and body.fsm.is_down(), "health %.0f" % float(man["hp"]))
	_ok("LANCE", "and he too is thrown out of her way", _flat(rests, stood) > 0.45, "%.2f m" % _flat(rests, stood))
	_film_him = lv.player_actor
	_film_at(dpos, "")
	# Turn her to the straw man at a walk and strike: a swing from the saddle, with the spear and with a sword.
	await _seconds(1.5)
	_film_at(dpos, "")
	# For the cuts another man, on open ground: she passes him close by on either side (the smithy fills the lane by now).
	var open := Vector2.INF
	var near := Vector2(dpos.x, dpos.z)
	for k in 700:
		var at := near + Vector2.from_angle(k * 2.4) * (8.0 + sqrt(float(k)) * 2.2)
		if absf(float(lv.world.ground_y_at(at.x - 7.0, at.y)) - float(lv.world.ground_y_at(at.x + 7.0, at.y))) < 1.2 and _in_the_lane(lv, at.x, at.y) == "":
			open = at
			break
	_ok("SADDLE", "there is open ground to ride by a man on", open != Vector2.INF, "%s, he fell at %s" % [open, near])
	if open == Vector2.INF:
		return
	_man = _spawn_man(lv, "field_man", open.x, open.y)
	_lane_z = open.y
	lv.world.teleport_player(lv.player_actor, Vector3(open.x - 9.0, float(lv.world.ground_y_at(open.x - 9.0, open.y)), open.y))
	hb.place(Vector3(open.x - 9.0, 0.0, open.y), PI * 0.5)
	dpos = _man["pos"]
	await _seconds(1.0)
	for row: Array in [["ash_spear", -1.0], ["arming_sword", -1.0], ["arming_sword", 1.0]]:
		await _lend(lv, row[0])
		_touch = INF
		var hit_swing := await _cut_from_the_saddle(lv, vs, hb, dpos, row[1])
		var held := String(vs.last_strike.get("weapon_id", ""))
		_ok("SADDLE", "riding by, the attack key strikes him with the %s, the rider's %s" % [row[0], "right" if float(row[1]) < 0.0 else "left"], hit_swing and String(vs.last_strike.get("kind", "")) == "swing"
			and held.begins_with("wpn.polearm." if row[0] == "ash_spear" else "wpn.blade.")
			and float(vs.last_strike.get("damage", 0.0)) > 0.0 and float(vs.last_strike.get("damage", 0.0)) < lance_dmg, str(vs.last_strike) + " lance=%.1f" % lance_dmg)
		var fl: Dictionary = lv.dungeon_fight()._st(lv.local_slot).last
		_ok("SADDLE", "and the steel is in him", _touch < 0.30, "%.2f m from his body as it was told; %.2f m as it was judged, at clip %.3f; %s" % [_touch, float(fl.get("contact_gap_m", INF)), float(fl.get("contact_clip_t", -1.0)), _told])
	await _seconds(1.0)
	await _thrown(lv, vm, vs, hb)
	if OS.get_environment("SADDLE_FILM") != "":
		return                                    # (the pictures are taken; what is saved needs none)
	# GEARSAVE.
	lv = await _save_and_continue()
	if lv == null:
		return
	vs = ValleySaddle.find(lv)
	_ok("GEARSAVE", "Continue keeps the war saddle fitted and the barding bought", vs != null and vs.can_fight(slot) and vs.owns_item(slot, "mail_barding"),
		str(vs.capture_slot(slot)) if vs != null else "")
	if vs == null:
		return
	# Back in the riding saddle: he may not fight, and the war saddle stays his, over a night in the stall and another save.
	vm = ValleyMounts.of(lv)
	vs.choose(slot, "fit:riding_saddle")
	hb = vm.body(slot)
	await _stand(lv, Vector2(vm.stable_anchor().x + 1.0, vm.stable_anchor().z), Vector2(vm.stable_anchor().x, vm.stable_anchor().z))
	hb.place(vm.stable_anchor(), 0.0)
	var st: Dictionary = vm.choose(slot, "stable")
	_ok("GEARSAVE", "in her stall she keeps the gear he bought", bool(st.get("ok", false)) and vs.owns_item(slot, "war_saddle") and vs.owns_item(slot, "mail_barding"), str(st))
	lv = await _save_and_continue()
	if lv == null:
		return
	vs = ValleySaddle.find(lv)
	vm = ValleyMounts.of(lv)
	_ok("GEARSAVE", "saved in the riding saddle he comes back in it, the war saddle still his", not vs.can_fight(slot) and vs.owns_item(slot, "war_saddle"), str(vs.capture_slot(slot)))
	vm.choose(slot, "saddle")
	await _frames(4)
	hb = vm.body(slot)
	lv.world.teleport_player(lv.player_actor, hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3)
	await _frames(20)
	for i in 4:
		if vm.is_mounted(slot):
			break
		await _press_interact()
		await _seconds(0.6)
	var n0 := vm.combat_refusals
	Input.action_press(&"attack")
	await _frames(2)
	Input.action_release(&"attack")
	await _frames(4)
	_ok("FIND", "up in the riding saddle the attack key is refused and he is told of the war saddle", vm.is_mounted(slot) and vm.combat_refusals > n0 and lv.player_actor.saddle == null
		and vm.last_toast.contains("war saddle"), vm.last_toast)


## A heavy blow from the man beside him: out of the saddle. On foot his cut is worth what it was before he had one.
func _thrown(lv: LivingValley, vm: ValleyMounts, vs: ValleySaddle, hb: HorseBody) -> void:
	var slot := lv.local_slot
	var a := lv.player_actor
	_ok("THROWN", "he is in the saddle when the blow comes", vm.is_mounted(slot) and a.saddle != null)
	_film_at(a.global_position, "thrown")
	a.vitals.hp = a.vitals.max_hp
	var push := hb.forward().rotated(Vector3.UP, PI * 0.5)
	var blow := {attacker = null, attacker_id = 99, target = a, target_id = a.actor_id, zone = &"torso", bone = &"", point = a.global_position, from = a.global_position - push,
		dir = push, push = push, swing = &"right", heavy = true, family = &"heavy", kind = &"swing", style = &"simple", stance = &"guard", from_back = false, damage = 60.0, dtype = "blunt", knock = 1.0, poise = 5.0}
	var hips := a.rig.bones[&"hips"] as Node3D
	var y0 := hips.global_position.y
	a.receive_hit(blow)
	var ys: Array[float] = [hips.global_position.y]
	var t := 0.0
	while t < 1.0:                        # (a second of the game's time: headless frames are short)
		await process_frame
		t += root.get_process_delta_time()
		ys.append(hips.global_position.y)
	var leap := 0.0
	for i in ys.size() - 1:
		leap = maxf(leap, ys[i + 1] - ys[i])
	_ok("THROWN", "he falls: from the saddle's height, never back up it, down to the ground", absf(ys[0] - y0) < 0.2 and leap < 0.12 and ys.min() < y0 - 0.9,
		"saddle %.2f, first %.2f, lowest %.2f, greatest rise in a frame %.3f" % [y0, ys[0], ys.min(), leap])
	_ok("THROWN", "to the side the blow drives him", (a.global_position - hb.global_position).dot(push) > 0.3, "%.2f m" % (a.global_position - hb.global_position).dot(push))
	await _seconds(1.5)
	_ok("THROWN", "it throws him: beside her, on his feet, alive", not vm.is_mounted(slot) and vs.falls == 1 and a.vitals.hp >= 1.0 and a.global_position.distance_to(hb.global_position) < 5.0,
		"hp %.0f, %.1f m from her, %s" % [a.vitals.hp, a.global_position.distance_to(hb.global_position), str(vs.last_fall)])
	_ok("THROWN", "and the saddle's fighting is gone with it", a.saddle == null)
	_film_at(a.global_position, "")
	a.vitals.hp = a.vitals.max_hp
	await _lend(lv, "arming_sword")
	var n := vs.strikes
	var foot := await _foot_cut(lv)
	_ok("THROWN", "on foot his cut lands and is no rider's blow", foot > 0.0 and vs.strikes == n, "%.2f, before the saddle %.2f" % [foot, _foot0])
	_ok("THROWN", "and is worth what it was before he had the saddle", absf(foot - _foot0) < 0.01, "%.3f and %.3f" % [_foot0, foot])
	var other := await _foot_cut(lv, 2)
	_ok("THROWN", "planted: a blow worth a fifth more is told apart", other > _foot0 * 1.1, "%.3f" % other)


var _foot0 := 0.0                  # a cut on foot before any saddle was bought


## The nearest place to him where nothing stands between a man at it and one 1.5 m east, chest high, and the ground is level.
## (He was set down where the fall left him: now and then with a house's wall between them, and no blade goes through that.)
func _open_ground(lv: LivingValley, a: RigActor) -> Vector2:
	var here := Vector2(a.global_position.x, a.global_position.z)
	var space := lv.get_world_3d().direct_space_state
	for k in 200:
		var at := here + Vector2.from_angle(k * 2.4) * sqrt(float(k)) * 1.2
		var y := float(lv.world.ground_y_at(at.x, at.y))
		var y2 := float(lv.world.ground_y_at(at.x + 1.5, at.y))
		if absf(y - y2) > 0.3:
			continue
		var clear := true
		for off: Vector2 in [Vector2(0.0, 0.0), Vector2(0.0, 0.5), Vector2(0.0, -0.5)]:
			var from := Vector3(at.x - 0.8 + off.x, y + 1.0, at.y + off.y)
			var ray := PhysicsRayQueryParameters3D.create(from, Vector3(at.x + 2.4, y2 + 1.0, at.y + off.y), 1, [a.get_rid()])
			ray.hit_from_inside = true
			if not space.intersect_ray(ray).is_empty():
				clear = false
				break
		if clear:
			return at
	return here


## One cut on foot at a man set before him: what it took from the man.
func _foot_cut(lv: LivingValley, step := 0) -> float:
	var a := lv.player_actor
	for left: String in ["lane_man", "field_man"]:           # who stood for the ride goes first, or the blow is his
		lv.combat_encounters.remove_battle_fighter(left)
	var at := _open_ground(lv, a)
	var m := _spawn_man(lv, "foot_man_%d" % Engine.get_physics_frames(), at.x + 1.5, at.y)
	await _seconds(0.5)
	var p: Vector3 = m["pos"]
	await _stand(lv, Vector2(p.x - 1.5, p.z), Vector2(p.x, p.z))
	a.vitals.stamina = a.vitals.max_stamina
	await _seconds(2.0)
	lv.weapon_loadout.combo_index = step          # the blows of a chain are not worth the same
	var hp0 := float(m.get("hp", 0.0))
	Input.action_press(&"attack")
	await _frames(2)
	Input.action_release(&"attack")
	var least := hp0
	for i in 72:
		await physics_frame
		least = minf(least, float(m.get("hp", 0.0)))
	print("    (on foot: %.2f m off, took %.2f of %.0f; %s)" % [Vector2(a.global_position.x - (m["pos"] as Vector3).x, a.global_position.z - (m["pos"] as Vector3).z).length(), hp0 - least, hp0, str(lv.dungeon_fight().last_of(lv.local_slot)).left(260)])
	if hp0 - least <= 0.0:                         # why he missed: what kept him from it, and what stood between
		var hb := ValleyMounts.of(lv).body(lv.local_slot)
		var from := a.global_position + Vector3.UP * 1.2
		var ray := PhysicsRayQueryParameters3D.create(from, (m["pos"] as Vector3) + Vector3.UP * 1.2, 0xFFFFFFFF, [a.get_rid()])
		var wall := lv.get_world_3d().direct_space_state.intersect_ray(ray)
		print("    (missed: fsm %d, swing %d, stamina %.0f winded %s, down %s, riding %s, modal %s, input %s, face %.2f, man alive %s state %s, horse %.1f m from him, between them: %s)" % [a.fsm.state, a.fsm.swing_id,
			a.vitals.stamina, a.vitals.is_winded(), a.is_down(), a.is_riding(), lv._is_any_modal_open(), lv.player_ctrl.input_enabled, a.face_yaw, m.get("alive"), m.get("state"),
			hb.global_position.distance_to(m["pos"]) if hb != null else -1.0, (wall.collider as Node).name if not wall.is_empty() else "nothing"])
	lv.combat_encounters.remove_battle_fighter(String(m["id"]))      # (or the next blow finds him)
	await _seconds(0.3)
	return hp0 - least


## The same reins twice: a mare who never heard of gear, and one in stock gear. Planted: a curb bridle, then mail, go another way.
func _ride() -> void:
	var tracks: Array = []
	for fit: Variant in [null, {}, {"bridle": "curb_bridle"}, {"barding": "mail_barding"}]:
		var st := Stage.new()
		st.build(root, "arming_sword")
		st.rider.saddle = null
		if fit is Dictionary:
			MountGear.apply_to(st.hb, fit as Dictionary)
		var track := PackedVector3Array()
		for leg: Array in [[Vector3(0, 0, 1), false], [Vector3(0, 0, 1), true], [Vector3(1, 0, 0.4), true], [Vector3(-1, 0, -0.3), false]]:
			st.go(leg[0], leg[1])
			for i in 120:
				st.step()
				track.append(st.hb.global_position)
				track.append(Vector3(st.hb.speed, st.hb.stamina, st.hb.heading))
		tracks.append(track)
		st.free_all()
		await process_frame
	_ok("RIDE", "stock gear changes nothing in how she goes, tires and turns", tracks[0] == tracks[1], "%d ticks" % (tracks[0].size() / 2))
	_ok("RIDE", "planted: a curb bridle or mail does, and is seen here", tracks[2] != tracks[0] and tracks[3] != tracks[0])


## SADDLE_VIEW=fp: what the rider sees instead. With a window and SADDLE_FILM=<dir>: a camera beside the straw man saves every third frame while he rides at it.
var _film: SubViewport = null
var _film_cam: Camera3D = null
var _film_him: Node3D = null
var _film_name := ""
var _film_n := 0


var _film_way := 0.35              # where the lens stands round him, rad


## The lens keeps its side of him while the world leaves it free, else it takes the nearest free one.
func _film_side(at: Vector3) -> Vector3:
	var space := _film_him.get_world_3d().direct_space_state
	for k in 12:
		var way := _film_way + float((k + 1) / 2) * (0.5 if k % 2 == 0 else -0.5)
		var off := Vector3(sin(way) * 4.8, 1.3, cos(way) * 4.8)
		var from := at + Vector3(0.0, 1.0, 0.0)
		var free := true
		for beside: float in [-0.5, 0.0, 0.5]:
			var edge := Vector3(cos(way), 0.0, -sin(way)) * beside
			free = free and space.intersect_ray(PhysicsRayQueryParameters3D.create(from + off.normalized() * 1.2, at + off * 1.1 + edge, 1)).is_empty()
		if free:
			_film_way = way
			return off
	return Vector3(sin(_film_way) * 2.5, 3.2, cos(_film_way) * 2.5)


func _film_at(dpos: Vector3, name: String) -> void:
	var dir := OS.get_environment("SADDLE_FILM")
	if dir == "" or DisplayServer.get_name() == "headless":
		return
	if _film == null:
		DirAccess.make_dir_recursive_absolute(dir)
		_film = SubViewport.new()
		_film.size = Vector2i(960, 540)
		_film.own_world_3d = false
		root.add_child(_film)
		_film_cam = Camera3D.new()
		_film_cam.fov = 50.0
		_film.add_child(_film_cam)
		_film_cam.current = true
		process_frame.connect(func() -> void:
			if _film_name != "" and is_instance_valid(_film_him):       # the lens goes with him, on the side he falls to
				var at := _film_him.global_position
				_film_cam.look_at_from_position(at + _film_side(at), at + Vector3(0.0, 0.6, 0.0))
			if _film_name != "" and Engine.get_process_frames() % 3 == 0:
				(root if OS.get_environment("SADDLE_VIEW") == "fp" else _film).get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [dir, _film_name, _film_n], 0.9)
				_film_n += 1)
	if name != "":
		_film_cam.look_at_from_position(dpos + Vector3(1.6, 2.2, 4.6), dpos + Vector3(0.3, 1.3, 0.0))
	_film_name = name
	_film_n = 0
	_film.render_target_update_mode = SubViewport.UPDATE_ALWAYS if name != "" else SubViewport.UPDATE_DISABLED


var _lane_z := 0.0
var _man := {}                     # the man in the lane
var _wind := 0.0                   # her stamina as the last charge struck
var _t := 0.0                     # (members: a lambda has only copies of its function's own)
var _hit := false
var _told := ""                   # and where all stood then
var _touch := INF                 # how far the steel was from the straw man as the last blow was told


## From RUN_M west of him at the gallop, a metre off on his right hand, the attack pressed as she comes to him. Her greatest speed;
## `_touch` is how far the point was from him as it struck.
func _gallop_at(lv: LivingValley, vs: ValleySaddle, hb: HorseBody, man: Dictionary) -> float:
	_man = man
	var dpos: Vector3 = man["pos"]
	hb.place(Vector3(dpos.x - RUN_M, 0.0, dpos.z), PI * 0.5)
	await _seconds(1.0)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var strikes0 := vs.strikes
	var t := 0.0
	var peak := 0.0
	while t < 20.0 and vs.strikes == strikes0:
		dpos = man["pos"]
		# Past him a metre off, on his right hand.
		var aim := Vector2(dpos.x + 3.0, dpos.z - 0.85)
		_look(lv, aim - Vector2(hb.global_position.x, hb.global_position.z))
		await _seconds(0.05)
		t += 0.05
		peak = maxf(peak, hb.speed)
		var to := Vector2(dpos.x - hb.global_position.x, dpos.z - hb.global_position.z)
		if _film_name == "" and to.length() < 14.0:
			_film_at(dpos, "lance")
		if to.length() < 9.0 or int(t * 20.0) % 8 == 0:
			_trace(lv, hb, "charge")
		if to.length() < 5.5 and to.x > 0.6:
			Input.action_press(&"attack")
			await _frames(2)
			Input.action_release(&"attack")
			await _frames(1)
	_release_keys()
	_wind = hb.stamina
	return peak


## Rides by the straw man with him on the rider's `side` (- right, + left) and strikes as he comes alongside; round again if she missed.
func _cut_from_the_saddle(lv: LivingValley, vs: ValleySaddle, hb: HorseBody, dpos: Vector3, side: float) -> bool:
	var strikes0 := vs.strikes
	_hit = false
	var him := Vector2(dpos.x, dpos.z)
	_t = 0.0
	Input.action_press(&"move_forward")
	Input.action_press(&"crouch")      # collected: she walks
	var pass_by := false
	while _t < 90.0 and not _hit:
		var at := Vector2(hb.global_position.x, hb.global_position.z)
		him = Vector2((_man["pos"] as Vector3).x, (_man["pos"] as Vector3).z)
		var off := him - at
		var way := off.normalized()
		var ahead := off.dot(Vector2(sin(hb.heading), cos(hb.heading)))
		# Out to six metres and a half from him, then to a place beside him, looked for anew at every step (with x east and z south his
		# left hand is at (way.y, -way.x)).
		if not pass_by:
			pass_by = off.length() > 6.5 or (hb.refusal != &"" and off.length() > 4.0)
			_look(lv, Vector2(him.x + (11.0 if at.x > him.x else -11.0), _lane_z) - at)       # (along the line that was found clear)
		else:
			_look(lv, him + Vector2(way.y, -way.x) * -side * 1.05 - at)
			if ahead > 0.0 and off.length() < 2.4:
				if _film_name == "":
					_film_at(dpos, "%s_%s" % [String(lv.weapon_loadout.get_active_loadout().get("archetype", "cut")), "right" if side < 0.0 else "left"])
				_trace(lv, hb, "cut")
				Input.action_press(&"attack")
				await _frames(2)
				Input.action_release(&"attack")
				for k in 12:
					await _seconds(0.1)
					_trace(lv, hb, "  ..")
				_t += 1.2
				_hit = bool(vs.last_strike.get("hit", false)) and vs.strikes > strikes0
				pass_by = false
		if int(_t * 10.0) % 10 == 0:
			_trace(lv, hb, "pass" if pass_by else "out")
		await _seconds(0.1)
		_t += 0.1
	_release_keys()
	await _frames(4)
	_film_at(dpos, "")
	return _hit


func _spawn_man(lv: LivingValley, id: String, x: float, z: float) -> Dictionary:
	return lv.combat_encounters.spawn_battle_fighter({"id": id, "display_name": "", "kind": "bandit", "faction": "wild_highwaymen", "role": &"bandit", "gear_kit": &"outlaw",
		"archetype": "falchion", "material_tier": "iron", "shield_kind": "", "armor_dr": 0.1, "impact_material": "flesh", "hp": 900.0, "poise": 900.0, "attack_damage": 0.1, "attack_poise": 0.1,
		"windup_sec": 30.0, "active_sec": 0.15, "recover_sec": 0.6, "guard_break": false, "move_speed": 0.0, "hostile": false, "pos": lv.world.ground_point(x, z) if lv.world.has_method(&"ground_point") else Vector3(x, float(lv.world.ground_y_at(x, z)), z),
		"patrol_points": [Vector3(x, float(lv.world.ground_y_at(x, z)), z)], "person_seed": 77, "loot_index": 0, "with_trail": false, "side": "b", "friendly": false, "brain_id": "bandit_skirmisher"})


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


const LIES_CLEAR_M := 1.25           # her half breadth and his, and room to see between them
const RUN_M := 32.0
## Open, even, dry ground to gallop on, RUN_M west of the place to twelve metres east of it, the nearest to `near`.
func _meadow(lv: LivingValley, near: Vector2) -> Vector2:
	for k in 4000:
		var at := near + Vector2.from_angle(k * 2.4) * (20.0 + sqrt(float(k)) * 3.0)
		var even := true
		var y0 := float(lv.world.ground_y_at(at.x - RUN_M - 2.0, at.y))
		for i in range(-34, 14, 2):
			var y := float(lv.world.ground_y_at(at.x + i, at.y))
			even = even and absf(y - y0) < 0.55 and absf(float(lv.world.ground_y_at(at.x + i, at.y - 1.5)) - y) < 0.55 and absf(float(lv.world.ground_y_at(at.x + i, at.y + 1.5)) - y) < 0.55 \
				and lv.world.is_walkable(Vector3(at.x + i, y, at.y))
			y0 = y
			if not even:
				break
		if even and _in_the_lane(lv, at.x + 4.0, at.y) == "" and _in_the_lane(lv, at.x - 10.0, at.y) == "" and _in_the_lane(lv, at.x - 24.0, at.y) == "":
			return at
	return Vector2.INF


## What stands in the way of riding by a man at (x, z) on either side of him, seven metres each way; "" when nothing does.
func _in_the_lane(lv: LivingValley, x: float, z: float) -> String:
	var space := lv.get_world_3d().direct_space_state
	for dz: float in [-1.6, -1.05, 0.0, 1.05, 1.6]:
		var from := Vector3(x - 7.5, float(lv.world.ground_y_at(x - 7.5, z + dz)) + HorseBody.WALL_RAY_Y, z + dz)
		var to := Vector3(x + 7.5, float(lv.world.ground_y_at(x + 7.5, z + dz)) + HorseBody.WALL_RAY_Y, z + dz)
		for way: Array in [[from, to], [to, from]]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(way[0], way[1], 1))
			if not hit.is_empty():
				return "%s at %s" % [(hit.collider as Node).name, hit.position]
	return ""


## SADDLE_TRACE=1: where the man is from her (x + left, z + ahead), her speed, and what the rider's arm is doing.
func _trace(lv: LivingValley, hb: HorseBody, what: String) -> void:
	if OS.get_environment("SADDLE_TRACE") == "":
		return
	var a := lv.player_actor
	var q := Basis(Vector3.UP, hb.heading).inverse() * ((_man["pos"] as Vector3) - hb.global_position)
	print("    T %s at(%.1f,%.1f) him(%.2f,%.2f) v=%.1f st=%d dir=%s saddle=%s side=%s refusal=%s run=%.1f down=%.2f brace=%.2f fight=%s" % [what, hb.global_position.x, hb.global_position.z, q.x, q.z, hb.speed, a.fsm.state, a.fsm.dir, a.saddle != null,
		a.saddle.side if a.saddle != null else &"", hb.refusal, a.saddle.run_up if a.saddle != null else 0.0, a.saddle.lance_down if a.saddle != null else 0.0, a.saddle.brace_t if a.saddle != null else 0.0,
		str(lv.dungeon_fight().last_of(lv.local_slot)).left(170)])


## The spear and the sword are lent to him: the yard's rack belongs to the smith now, and his card stayed open over the whistle.
func _lend(lv: LivingValley, arch: String) -> void:
	lv.action_equip_weapon_in_slot(1, arch, "steel", "")
	lv.action_select_weapon_slot(1)
	await _frames(4)


func _finish(base_orphans: int) -> void:
	_release_keys()
	var lv := _valley()
	if lv != null:
		lv.prepare_for_teardown()
	if _film != null:
		_film_name = ""
		_film.queue_free()
	if _launcher != null:
		_launcher.queue_free()
		_launcher = null
	await _frames(10)
	_rm(_root_dir)
	var leaked := _orphans() - base_orphans
	if leaked > 0:
		Node.print_orphan_nodes()
	_ok("ORPHANS", "teardown leaves no orphan nodes", leaked <= 0, "orphans=%d" % leaked)
	print("VALLEY_SADDLE_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
