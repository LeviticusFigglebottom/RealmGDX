extends SceneTree
## Lane N water, end to end from New Journey (docs/cloud/n/reach/water.md). The real launcher: Title -> New Journey
## (MainMenu.launch_new_world, what the wizard's "Begin Journey" calls) -> the Living Valley; then player commands only:
## the player body is teleported or walked, the camera turned (PlayerController.cam_yaw, the mouse's), the real
## InputMap actions pressed (Input.action_press for held movement, Input.parse_input_event for interact), and the
## cards' choices taken through the functions their buttons call (_on_card_choice). The clock is moved the way the
## game moves it (AiDirector.set_hour). One setup step is not a player command and is said so: the purse is topped up
## (ValleySurfaces.credit_coin, as test_valley_mounts does) so the journey can afford a horse and its gear.
##   JETTY    the boatwright's post stands on dry ground by the jetty; interact there opens Wade's Boats
##   HIRE     hiring takes fee and deposit from the one purse and ties a skiff at the jetty head
##   BOARD    interact on the jetty head boards her: the body is carried, in the rower's seat
##   ROW      forward rows her south across the pond (the movement action, steered by the camera); a bank stops her
##   LAND     interact steps ashore on a dry bank; she stays where she was left
##   SWIM     walking into the pond swims (SwimController); swimming costs stamina; held under, the breath warning
##            shows and at no breath the swimmer is forced up gasping (health never below 1); walking out ends it
##   SAVE     save -> Title -> Continue: the boat lies where she was left, the hire (and deposit) is kept
##   RETURN   rowed back and tied up at the jetty, the card hands back the deposit
##   GEAR     Harrow's Stable: the horse bought, its card offers tack and gear; a war saddle bought and fitted; the
##            barding changes her speed and stamina cost (HorseBody.gear_*)
##   SADDLE   at the training yard, mounted: the attack key strikes the straw man from the saddle and costs her
##            stamina; with an ash spear and a gallop's run-up the strike is a couched lance (more damage)
##   GEARSAVE save -> Continue keeps the gear fitted
##   ORPHANS  none at teardown
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_water_e2e.gd

const SCENE_LAUNCHER := "res://scenes/launcher.tscn"
const YARD_GATE_Z := 16.0          # the training yard's west gate (its fence is open there), seed 1

var _hurt := 1.0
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


## A clear step from the post, his eyes on Wade, and wet.
func _at_wades_feet(lv: LivingValley, vw: ValleyWater) -> bool:
	var a := lv.player_actor
	var to := vw.wade_pos() - a.global_position
	var off := Vector2(a.global_position.x - vw.post_pos.x, a.global_position.z - vw.post_pos.z).length()
	print("    at Wade's feet: %.2f m from the post, %.2f m from him, turned %.0f degrees off him, wet %.2f" % [off, Vector2(to.x, to.z).length(), rad_to_deg(absf(angle_difference(a.face_yaw, atan2(to.x, to.z)))), a.rig.wetness])
	return off > 1.7 and absf(angle_difference(a.face_yaw, atan2(to.x, to.z))) < 0.1 and a.rig.wetness > 0.9


## DROWN: he dives and does not come up: the water beats him; the boatwright pulls him out, hours pass, his purse pays,
## and he wakes on the bank by the post, alive. Planted (N_WATER_PLANT=gills): choking costs nothing: the first gate goes red.
func _drown(lv: LivingValley, vw: ValleyWater, slot: int) -> void:
	var a := lv.player_actor
	if OS.get_environment("N_WATER_PLANT") == "gills":
		(ValleyWater.data()["swim"] as Dictionary)["choke_hp_s"] = 0.0
	lv.session.surfaces.credit_coin(slot, 400)
	lv.world.teleport_player(a, Vector3(-80.0, lv.world.water_level_at(-80.0, 30.0) - 1.0, 30.0))
	await _seconds(1.0)
	var coin0 := lv.session.surfaces.coin_of(slot)
	var min0 := ValleyOrientation.visible_minute(lv)
	Input.action_press(&"crouch")
	var t := 0.0
	var how: Array[String] = []
	while t < 25.0 and not a.is_down():
		await _seconds(0.25)
		t += 0.25
		if fmod(t, 0.5) == 0.0:
			var st: Dictionary = lv.session.swim.state_of(slot)
			how.append("    drown %.1f s: %s, water %.2f, ground %.2f, air %.0f under %s, hp %.1f, swims %s climbs %s crouched %s, keys %s down %.1f paused %s gone %.2f" % [t, str(a.global_position.snapped(Vector3.ONE * 0.01)), lv.world.query_water_y(a.global_position),
				lv.world.ground_y_at(a.global_position.x, a.global_position.z), float(st.get("breath", -1.0)), str(st.get("head_under")), a.vitals.hp, a.is_swimming, a.climbing(), a.crouched, Input.is_action_pressed(&"crouch"), a.swim_vertical, paused, lv.session.swim.fight_of(slot)])
	Input.action_release(&"crouch")
	if not a.is_down():
		print("\n".join(how))
	_ok("DROWN", "held under past his breath the water beats him: down, not dead", a.is_down() and not a.dead, "after %.1f s, hp %.1f" % [t, a.vitals.hp])
	t = 0.0
	while t < 30.0 and (a.is_down() or String(lv.last_defeat.get("victor", "")) != "water"):
		await _seconds(0.25)
		t += 0.25
	# what any other fall of this journey would have cost him here
	var plan: Dictionary = preload("res://scenes/valley/valley_defeat.gd").resolve(&"environment", {}, preload("res://core/journey_knobs.gd").overrides_of(lv.session), coin0, hash([lv.valley_seed, slot, lv._defeat_seq]))
	var told := String(lv.last_defeat.get("text", ""))
	var paid := coin0 - lv.session.surfaces.coin_of(slot)
	var robbed := int(plan["coin_taken"]) > 0
	var took := ValleyOrientation.visible_minute(lv) - min0
	_ok("DROWN", "he wakes as after any other fall: its hours, its health, its wound, its price", not a.is_down() and lv.last_defeat.get("outcome") == plan["outcome"] and paid == int(plan["coin_taken"]) and lv.last_defeat.get("wound") == plan["wound"]
		and absf(a.vitals.hp - a.vitals.max_hp * float(plan["hp"])) < 6.0 and took >= int(plan["hours"]) * 60 and took < int(plan["hours"]) * 60 + 80, "%s | %d of %d, %d min, hp %.0f, %s" % [str(plan), paid, coin0, took, a.vitals.hp, str(a.global_position)])
	_ok("DROWN", "told in the water's words, and he is on dry land, by Wade's post if it was Wade", (told.contains(VoiceWords.money(paid)) if robbed else (told.contains("Osric Wade") and a.global_position.distance_to(vw.post_pos) < 4.0 and _at_wades_feet(lv, vw)) or plan["outcome"] != &"rescued")
		and told != String(plan["text"]) and not bool(lv.session.swim.state_of(slot).get("in_water", false)), told)
	if told.contains("Osric Wade"):
		await _alone(lv, told)


## Osric's line has the picture to itself for five seconds; then the place's name, the goal and whatever else came.
func _alone(lv: LivingValley, line: String) -> void:
	var hud: Variant = lv.hud
	hud.show_toast("What came meanwhile.")
	var lbl := hud.get("_status_toast_lbl") as Label
	var goal := hud.get("_goal_panel") as Control
	_ok("DROWN", "Osric's line stands alone", lbl.text == line and not hud.is_location_banner_visible() and not goal.visible, lbl.text)
	var t := 0.0
	while t < 40.0 and not lbl.text.contains("What came meanwhile."):
		await _seconds(0.25)
		t += 0.25
	_ok("DROWN", "and what came meanwhile is read after it", t > 2.0 and t < 40.0, "after %.1f s: %s" % [t, lbl.text])
	# (the goal has its line back, unless there is none or the guided road's card beside it says the same)
	_ok("DROWN", "and the goal stands there again", goal.visible or String(hud.goal_text()) == "" or bool(hud.get("_goal_on_card")), "shown %s, on the card %s: %s" % [goal.visible, hud.get("_goal_on_card"), hud.goal_text()])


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
	print("== lane N water: rowboats, swimming, horse gear and fighting from the saddle, from New Journey ==")
	_root_dir = ProjectSettings.globalize_path("user://n_water_e2e_%d" % OS.get_process_id())
	_rm(_root_dir)
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("prefs"))
	await _frames(2)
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
	await _frames(4)
	if OS.get_environment("N_WATER_E2E_ONLY") != "saddle":     # a developer's shortcut while iterating; CI runs both
		await _water(lv)
	lv = _valley()
	if lv != null:
		await _saddle(lv)
	await _finish(base_orphans)


# ------------------------------------------------------------------ the water

func _water(lv: LivingValley) -> void:
	var slot := lv.local_slot
	var vw := ValleyWater.of(lv)
	_ok("JETTY", "the boatwright's post stands on dry walkable ground by the jetty", vw.post_pos.is_finite() and vw._dry_walkable(Vector2(vw.post_pos.x, vw.post_pos.z))
		and Vector2(vw.post_pos.x - ValleyWater.POST_WANT.x, vw.post_pos.z - ValleyWater.POST_WANT.y).length() < 3.5, str(vw.post_pos))
	var start_coin := _coin(lv)
	print("    (New Journey purse: %d copper)" % start_coin)
	if start_coin < 40:
		_set_purse(lv, 40)                 # setup (not a player command): enough for a hire
	var c0 := _coin(lv)
	await _stand(lv, Vector2(vw.post_pos.x + 1.4, vw.post_pos.z), Vector2(vw.post_pos.x, vw.post_pos.z))
	_ok("JETTY", "the prompt names Wade's Boats", vw.last_prompt.contains(ValleyWater.prompt("post")) or vw.prompt_for(slot).contains(ValleyWater.prompt("post")), vw.prompt_for(slot))
	await _press_interact()
	_ok("JETTY", "interact at the post opens the boatwright's card", vw.card_open())
	var ch := vw.card_choices(slot)
	_ok("HIRE", "the card offers a hire, a sale and leave", ch.size() == 3 and String(ch[0]["id"]) == "hire" and bool(ch[0]["enabled"]) and String(ch[1]["id"]) == "buy", str(ch))
	vw._on_card_choice("hire")
	await _frames(4)
	var sk := ValleyWater.skiff()
	var paid := int(sk["hire_cp"]) + int(sk["deposit_cp"])
	_ok("HIRE", "hiring takes the fee and the deposit from the one purse", _coin(lv) == c0 - paid and vw.hires.has(slot), "%d -> %d" % [c0, _coin(lv)])
	var boats := vw.boats_of(slot)
	_ok("HIRE", "a skiff is tied at the jetty head", boats.size() == 1 and vw.is_at_jetty(boats[0]) and not vw.card_open())
	if boats.is_empty():
		return
	var bid := boats[0]
	var rb := vw.rowboats()
	_ok("HIRE", "she floats", bool(rb.state_of_boat(bid)["floating"]) or is_finite(float(rb.state_of_boat(bid)["water_y"])), str(rb.state_of_boat(bid)["pos"]))

	# BOARD from the jetty head.
	await _stand(lv, ValleyWater.JETTY_STEP, ValleyWater.MOOR_AT)
	_ok("BOARD", "on the jetty head the prompt offers to board", vw.prompt_for(slot).contains(ValleyWater.prompt("board")), vw.prompt_for(slot))
	await _press_interact()
	await _frames(4)
	var a := lv.player_actor
	_ok("BOARD", "interact boards her: carried in the rower's seat", vw.is_aboard(slot) and a.is_riding() and rb.boat_of_slot(slot) == bid
		and a.global_position.distance_to(rb.state_of_boat(bid)["pos"] as Vector3) < 0.6, str(a.global_position))

	# ROW south across the pond until a bank stops her.
	var p0: Vector3 = rb.state_of_boat(bid)["pos"]
	_look(lv, Vector2(0.4, 1.0))
	Input.action_press(&"move_forward")
	var t := 0.0
	var stopped := 0
	var last := p0
	while t < 40.0:
		await _seconds(0.5)
		t += 0.5
		var pn: Vector3 = rb.state_of_boat(bid)["pos"]
		stopped = stopped + 1 if Vector2(pn.x - last.x, pn.z - last.z).length() < 0.05 else 0
		last = pn
		if stopped >= 3:
			break
	_release_keys()
	await _seconds(1.0)
	var p1: Vector3 = rb.state_of_boat(bid)["pos"]
	var rowed := float(rb.state_of_boat(bid)["distance_rowed_m"])
	_ok("ROW", "the forward key rows her south across the pond", p1.z - p0.z > 6.0 and rowed > 6.0, "%s -> %s rowed %.1f m in %.1f s" % [str(p0), str(p1), rowed, t])
	_ok("ROW", "a bank stops her: she is still on water", is_finite(lv.world.query_water_y(p1)), str(p1))
	_ok("ROW", "the rower rides along", a.global_position.distance_to(p1) < 0.8)

	# LAND on the bank.
	_ok("LAND", "the prompt offers to step ashore", vw.prompt_for(slot).contains(ValleyWater.prompt("disembark")), vw.prompt_for(slot))
	await _press_interact()
	await _frames(10)
	var ap := a.global_position
	_ok("LAND", "interact steps ashore onto dry, walkable ground", not vw.is_aboard(slot) and not a.is_riding() and vw.landings == 1
		and vw._dry_walkable(Vector2(ap.x, ap.z)), str(ap))
	await _seconds(1.0)
	var p_left: Vector3 = rb.state_of_boat(bid)["pos"]
	_ok("LAND", "she stays where she was left", Vector2(p_left.x - p1.x, p_left.z - p1.z).length() < 0.5, str(p_left))

	# SWIM: walk back into the pond, north.
	var sess := lv.session
	await _stand(lv, Vector2(ap.x, ap.z), Vector2(ap.x, ap.z - 10.0))
	Input.action_press(&"move_forward")
	t = 0.0
	while t < 12.0 and not bool(sess.swim.state_of(slot).get("swimming", false)):
		await _seconds(0.25)
		t += 0.25
	var st0 := a.vitals.stamina
	t = 0.0
	while t < 12.0 and a.global_position.x > -78.0:       # out into the deep of the pond
		_look(lv, Vector2(-82.0, 34.0) - Vector2(a.global_position.x, a.global_position.z))
		await _seconds(0.25)
		t += 0.25
	_release_keys()
	var sst := sess.swim.state_of(slot)
	_ok("SWIM", "walking into the pond, the player swims", bool(sst.get("swimming", false)), str(a.global_position))
	_ok("SWIM", "swimming costs stamina", a.vitals.stamina < st0 - 1.0 or a.vitals.stamina < 95.0, "%.1f -> %.1f" % [st0, a.vitals.stamina])
	# Hold the dive (crouch) until the breath runs out.
	var hp0 := a.vitals.hp
	Input.action_press(&"crouch")
	t = 0.0
	while t < 14.0 and not vw.toast_log.has(ValleyWater.prompt("choke")):
		await _seconds(0.25)
		t += 0.25
	await _seconds(0.6)
	Input.action_release(&"crouch")
	t = 0.0
	while t < 5.0 and vw.gasps == 0 and not a.is_down():
		await _seconds(0.25)
		t += 0.25
	await _seconds(1.0)
	_ok("SWIM", "held under, the swimmer is warned, chokes while his head is down, and coughs when it is up", vw.gasps == 1 and vw.toast_log.has(ValleyWater.prompt("breath"))
		and vw.toast_log.find(ValleyWater.prompt("breath")) < vw.toast_log.find(ValleyWater.prompt("choke")) and vw.toast_log.find(ValleyWater.prompt("choke")) < vw.toast_log.rfind(ValleyWater.prompt("gasp")), "gasps=%d toasts=%s" % [vw.gasps, str(vw.toast_log)])
	_ok("SWIM", "up in time he has lost health and is on his way", a.vitals.hp > 0.0 and a.vitals.hp < hp0 - 5.0 and not a.is_down() and not bool(sess.swim.state_of(slot).get("head_under", true)), "hp %.1f -> %.1f" % [hp0, a.vitals.hp])
	# Swim back to the bank and walk out.
	Input.action_press(&"move_forward")
	t = 0.0
	while t < 25.0 and bool(sess.swim.state_of(slot).get("in_water", true)):
		_look(lv, Vector2(ap.x - a.global_position.x, ap.z - a.global_position.z))
		await _seconds(0.25)
		t += 0.25
	await _seconds(0.5)
	_release_keys()
	await _seconds(0.5)
	_ok("SWIM", "swimming back, the player walks out of the water", not bool(sess.swim.state_of(slot).get("in_water", true)), str(a.global_position))
	await _drown(lv, vw, slot)
	a = lv.player_actor
	a.vitals.hp = a.vitals.max_hp * 0.42            # (hurt, as he is saved)
	_hurt = a.vitals.hp / a.vitals.max_hp
	a.rig.wetness = 0.6                              # (and half dry)

	# SAVE -> Continue: the boat lies where she was left, the hire is kept.
	lv = await _save_and_continue()
	_ok("SAVE", "the valley comes back", lv != null)
	if lv == null:
		return
	vw = ValleyWater.of(lv)
	rb = vw.rowboats()
	var p_back: Vector3 = rb.state_of_boat(bid)["pos"] if rb.has_boat(bid) else Vector3.INF
	var now: RigActor = lv.player_actor
	_ok("SAVE", "a load does not heal him", absf(now.vitals.hp / now.vitals.max_hp - _hurt) < 0.08, "%.2f, saved at %.2f" % [now.vitals.hp / now.vitals.max_hp, _hurt])
	_ok("SAVE", "and does not dry him", now.rig.wetness > 0.4 and now.rig.wetness <= 0.6, "%.2f, saved at 0.60" % now.rig.wetness)
	now.vitals.hp = 0.0
	now._fall({"attacker": null, "family": &"water", "kind": &"environment", "dtype": "crush", "zone": &"torso"}, Vector3.ZERO, 0)
	var falls := ((lv.session.journey as Dictionary).get("defeats", []) as Array).size()
	lv.action_quick_save(true)
	_ok("SAVE", "a save made as he goes down has the fall in it", not now.is_down() and ((lv.session.journey as Dictionary).get("defeats", []) as Array).size() == falls + 1)
	_ok("SAVE", "the boat lies where she was left", p_back.is_finite() and Vector2(p_back.x - p_left.x, p_back.z - p_left.z).length() < 0.1, "%s vs %s" % [str(p_back), str(p_left)])
	_ok("SAVE", "the hire and its deposit are kept", vw.hires.has(slot) and int((vw.hires[slot] as Dictionary)["boat_id"]) == bid
		and int((vw.hires[slot] as Dictionary)["deposit_cp"]) == int(sk["deposit_cp"]), str(vw.hires))
	lv.ai_director.set_hour(10.0)
	await _frames(4)

	# RETURN: row her back to the jetty and hand her back.
	var bp := Vector2(p_back.x, p_back.z)
	var land := vw.landing_spot(bid)
	await _stand(lv, Vector2(land.x, land.z), bp)
	await _press_interact()
	await _frames(4)
	_ok("RETURN", "the boat is boarded again from the bank", vw.is_aboard(slot))
	a = lv.player_actor
	Input.action_press(&"move_forward")
	t = 0.0
	while t < 60.0 and not vw.is_at_jetty(bid):
		var bpos: Vector3 = rb.state_of_boat(bid)["pos"]
		_look(lv, ValleyWater.MOOR_AT - Vector2(bpos.x, bpos.z))
		await _seconds(0.25)
		t += 0.25
	_release_keys()
	await _seconds(1.5)
	_ok("RETURN", "rowed back to the jetty head", vw.is_at_jetty(bid), "%.1f s" % t)
	_ok("RETURN", "the prompt offers to tie up", vw.prompt_for(slot).contains(ValleyWater.prompt("moor")), vw.prompt_for(slot))
	await _press_interact()
	await _frames(6)
	_ok("RETURN", "interact ties her up and steps onto the jetty", not vw.is_aboard(slot) and bool(rb.state_of_boat(bid)["moored"])
		and lv.player_actor.global_position.distance_to(Vector3(ValleyWater.JETTY_STEP.x, lv.player_actor.global_position.y, ValleyWater.JETTY_STEP.y)) < 0.5)
	var c1 := _coin(lv)
	await _stand(lv, Vector2(vw.post_pos.x + 1.4, vw.post_pos.z), Vector2(vw.post_pos.x, vw.post_pos.z))
	await _press_interact()
	var ch2 := vw.card_choices(slot)
	# (where Osric Wade has had him out of the water before, the row to thank him stands above it)
	_ok("RETURN", "the card offers the return", ch2.any(func(c: Dictionary) -> bool: return String(c["id"]) == "return" and bool(c["enabled"])), str(ch2))
	vw._on_card_choice("return")
	await _frames(2)
	_ok("RETURN", "the deposit comes back and the skiff is his again", _coin(lv) == c1 + int(sk["deposit_cp"]) and not vw.hires.has(slot) and not rb.has_boat(bid), "%d -> %d" % [c1, _coin(lv)])


# ------------------------------------------------------------------ the saddle

func _saddle(lv: LivingValley) -> void:
	var slot := lv.local_slot
	var vm := ValleyMounts.of(lv)
	var vs := ValleySaddle.find(lv)
	_ok("GEAR", "the saddle node is built with the valley", vs != null)
	if vs == null:
		return
	_set_purse(lv, 500)                    # setup (not a player command): enough for a horse and its gear
	await _stand(lv, Vector2(vm.stable_anchor().x + 1.0, vm.stable_anchor().z), Vector2(vm.stable_anchor().x, vm.stable_anchor().z))
	await _press_interact()
	_ok("GEAR", "interact at the rail opens Harrow's Stable", vm._card != null and vm._card.is_open())
	vm._on_card_choice("buy")
	await _frames(2)
	_ok("GEAR", "the horse is bought", vm.owns_horse(slot))
	var ids: Array = vm.card_choices(slot).map(func(c: Dictionary) -> String: return String(c["id"]))
	_ok("GEAR", "owning a horse, the stable's card offers tack and gear", ids.has("gear"), str(ids))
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
	_ok("SADDLE", "whistled, she comes", hb.global_position.distance_to(lv.player_actor.global_position) <= 3.5, "%.1f s" % t)
	for i in 6:                        # she may still be stepping up to him: ask again, as a player would
		await _seconds(0.6)
		if vm.is_mounted(slot):
			break
		await _press_interact()
	await _frames(20)
	_ok("SADDLE", "interact puts the rider in the saddle", vm.is_mounted(slot))
	# A man stands in the lane, out before the gate (the yard's own straw man is fenced in: nobody can ride at him). Walk her out
	# west, then gallop back at him: a couched lance.
	var man_x := dpos.x - 12.0
	var man := _spawn_man(lv, "lane_man", man_x, lane_z)
	_ok("SADDLE", "a man stands in the lane", not man.is_empty())
	dpos = man["pos"]
	_man = man
	Input.action_press(&"move_forward")
	t = 0.0
	while t < 40.0 and hb.global_position.x > dpos.x - 32.0:
		_look(lv, Vector2(hb.global_position.x - 8.0, lane_z) - Vector2(hb.global_position.x, hb.global_position.z))
		await _seconds(0.1)
		t += 0.1
	var st0 := hb.stamina
	if OS.get_environment("N_WATER_VIEW") == "fp":
		lv.player_ctrl.set_view(&"fp")                # the same ride seen by the rider himself
	Input.action_press(&"sprint")
	var charges0 := vs.charges
	var strikes0 := vs.strikes
	t = 0.0
	var peak := 0.0
	var a_touch := INF
	var measure := func(_slot: int, _res: Dictionary) -> void:
		var row := {"feet": _man["pos"], "radius": 0.45, "height": 1.7, "node": _man.get("actor")}
		_touch = float(MeleeContact.blade_gap(lv.player_actor.weapon_segment(), row, MeleeContact.boxes_of(row))[0])
	vs.struck.connect(measure)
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
	await _frames(4)
	a_touch = _touch
	print("    (charge: peak %.1f m/s, run-up %.1f m)" % [peak, float(vs.run_up.get(slot, 0.0))])
	_ok("SADDLE", "a gallop's run-up with the spear couches a lance that strikes him", vs.charges > charges0 and String(vs.last_strike.get("kind", "")) == "lance"
		and bool(vs.last_strike.get("hit", false)) and float(vs.last_strike.get("damage_mult", 0.0)) > 1.5, str(vs.last_strike))
	_ok("SADDLE", "its point is in him when it strikes", a_touch < 0.12, "%.2f m from his body" % a_touch)
	_ok("SADDLE", "the charge costs her stamina; the rider stays up", hb.stamina < st0 and vm.is_mounted(slot), "%.1f -> %.1f" % [st0, hb.stamina])
	var lance_dmg := float(vs.last_strike.get("damage", 0.0))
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
		_ok("SADDLE", "and the steel is in him", _touch < 0.30, "%.2f m from his body" % _touch)
	await _seconds(1.0)
	# GEARSAVE.
	lv = await _save_and_continue()
	if lv == null:
		return
	vs = ValleySaddle.find(lv)
	_ok("GEARSAVE", "Continue keeps the war saddle fitted and the barding bought", vs != null and vs.can_fight(slot) and vs.owns_item(slot, "mail_barding"),
		str(vs.capture_slot(slot)) if vs != null else "")


## N_WATER_VIEW=fp: what the rider sees instead. With a window and N_WATER_FILM=<dir>: a camera beside the straw man saves every third frame while he rides at it.
var _film: SubViewport = null
var _film_name := ""
var _film_n := 0


func _film_at(dpos: Vector3, name: String) -> void:
	var dir := OS.get_environment("N_WATER_FILM")
	if dir == "" or DisplayServer.get_name() == "headless":
		return
	if _film == null:
		DirAccess.make_dir_recursive_absolute(dir)
		_film = SubViewport.new()
		_film.size = Vector2i(960, 540)
		_film.own_world_3d = false
		root.add_child(_film)
		var cam := Camera3D.new()
		cam.fov = 50.0
		_film.add_child(cam)
		cam.look_at_from_position(dpos + Vector3(-1.5, 2.2, 7.5), dpos + Vector3(-1.5, 1.3, 0.0))
		cam.current = true
		process_frame.connect(func() -> void:
			if _film_name != "" and Engine.get_process_frames() % 3 == 0:
				(root if OS.get_environment("N_WATER_VIEW") == "fp" else _film).get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [dir, _film_name, _film_n], 0.9)
				_film_n += 1)
	_film_name = name
	_film_n = 0
	_film.render_target_update_mode = SubViewport.UPDATE_ALWAYS if name != "" else SubViewport.UPDATE_DISABLED


var _lane_z := 0.0
var _man := {}                     # the man in the lane
var _t := 0.0                     # (members: a lambda has only copies of its function's own)
var _hit := false
var _touch := INF                 # how far the steel was from the straw man as the last blow was told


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


## N_WATER_TRACE=1: where the man is from her (x + left, z + ahead), her speed, and what the rider's arm is doing.
func _trace(lv: LivingValley, hb: HorseBody, what: String) -> void:
	if OS.get_environment("N_WATER_TRACE") == "":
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
	_ok("ORPHANS", "teardown leaves no orphan nodes", leaked <= 0, "orphans=%d" % leaked)
	print("N_WATER_E2E_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
