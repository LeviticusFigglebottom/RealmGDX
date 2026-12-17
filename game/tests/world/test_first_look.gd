extends SceneTree
## prod-first-look: the first minute of a new journey, headless, through the real launcher.
##   FL01  the hero opens on the south lane, dry and on the ground, with the Flagon ahead, and the evening is clear
##   FL02  the settling lens is home again: yaw, pitch and boom are exactly the player's own
##   FL03  nothing is on the corner card while the lens settles; then the start choice opens on its own panel and holds play
##   FL04  its second key answers it: the line is set aside, the panel goes, play goes on
##   FL05  the sun rises in the east and sets in the west; golden before blue, and neither at noon or midnight
##   FL06  the Flagon's lamp hangs over its door, dark at noon, lit at dusk, one light and no shadow
##   FL07  stage directions read as prose, and nothing but speech floats
##   FL08  a save's place line carries no preset or trigger id
##   FL09  a journey resumed at a wall opens on the nearest open view
##   godot --headless --path game --script res://tests/world/test_first_look.gd

const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	print("  [%s] [%s] %s -- %s" % ["PASS" if cond else "FAIL", gid, title, str(detail)])
	if cond:
		_passed += 1
	else:
		_failed += 1


func _key(action: StringName) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await process_frame
		await process_frame


func _words() -> void:
	var told := {
		"*Whittles curled pine shavings*": "Wendel whittles curled pine shavings.",
		"*Rattles his dice* \"Care for a throw?\"": "Wendel rattles his dice: Care for a throw?",
		"Never near the water.": "Wendel: Never near the water.",
		"*Fidgets*": "",
	}
	var ok := told.keys().all(func(k: String) -> bool: return BarkLabel.told("Wendel", k) == String(told[k]))
	_gate("FL07", ok and BarkLabel.spoken("*Fidgets*") == ""
		and BarkLabel.spoken("Truly, truly, *rattles his dice* Mind, that's worth a penny.") == "Truly, truly. Mind, that's worth a penny."
		and BarkLabel.spoken("Truly, *hums* I never.") == "Truly, I never."
		and BarkLabel.known_as("Old Wendel Marsh") == "Wendel" and BarkLabel.known_as("Sister Odile Vane") == "Odile" and BarkLabel.known_as("Ser Aldric of Belorgard") == "Ser Aldric" and BarkLabel.known_as("Marta Quillfeather") == "Marta" and BarkLabel.spoken("*Rattles his dice* \"Care for a throw?\"") == "Care for a throw?"
		and BarkLabel.spoken("Gods' teeth, *hums*") == "Gods' teeth.", "barks as prose", told.keys().map(func(k: String) -> String: return BarkLabel.told("Wendel", k)))
	_gate("FL08", MainMenu.place_line("Galormar (old_empire)") == "Galormar" and MainMenu.place_line("Ulorford (Autosave)") == "Ulorford"
		and MainMenu.place_line("Ulorford — Tavern Rest") == "Ulorford — Tavern Rest", "place lines")


## A continued journey that was saved at a wall: the hero a step from the Flagon's front, the lens looking into it.
func _resumed(v: LivingValley, door: Vector3) -> void:
	var out := FlagonDoor.of(v).entry()["out_dir"] as Vector3
	var at := door + out * 1.6 + out.cross(Vector3.UP) * 2.5        # beside the doorway, not in it
	at.y = v.world.landscape.ground_y_at(at.x, at.z) + 0.1
	v.player_actor.global_position = at
	v.player_actor.velocity = Vector3.ZERO
	var into := atan2(out.x, out.z)
	v.player_ctrl.cam_yaw = into
	var old := v.get_node_or_null("ValleyArrival")
	if old != null:
		old.free()
	var mode := String(v.session_config.get("mode", ""))
	v.session_config["mode"] = "continue"
	for _i in 4:
		await physics_frame
	var space := v.player_actor.get_world_3d().direct_space_state
	var skip: Array[RID] = [v.player_actor.get_rid()]
	var eye := v.player_actor.global_position + Vector3.UP * 1.5
	var was := ValleyArrival._clear(space, eye, Vector3(-sin(into), 0.0, -cos(into)), ValleyArrival.OPEN_FRONT_M, skip)
	ValleyArrival.of(v).after_world_ready()
	for _i in 8:
		await physics_frame
	var yaw := v.player_ctrl.cam_yaw
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	eye = v.player_actor.global_position + Vector3.UP * 1.5
	var front := ValleyArrival._clear(space, eye, fwd, ValleyArrival.OPEN_FRONT_M, skip)
	var back := ValleyArrival._clear(space, eye, -fwd, ValleyArrival.OPEN_BACK_M, skip)
	_gate("FL09", was < 4.0 and front >= ValleyArrival.OPEN_FRONT_M and back >= ValleyArrival.OPEN_BACK_M and v.get_node_or_null("ValleyArrival") == null,
		"Continue opens on an open view", "wall ahead at %.1f m; turned %.0f deg to %.1f m ahead, %.1f m behind" % [was, rad_to_deg(angle_difference(into, yaw)), front, back])
	v.session_config["mode"] = mode


func _run() -> void:
	_words()
	ValleyArrival.ask_without_window = true
	var tmp := OS.get_user_data_dir().path_join("first_look_test_tmp")
	DoorTest._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher := DoorTest.make_launcher(self, tmp, "fl")
	await process_frame
	var j: Dictionary = DoorTest.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	await process_frame
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null:
		_gate("FL01", false, "New Journey boots the valley", j.get("error", ""))
		return _end(launcher)
	var arr := v.get_node_or_null("ValleyArrival") as ValleyArrival
	var p := v.player_actor.global_position
	var lm: Vector3 = v.world.landscape.ground_y_at(p.x, p.z) * Vector3.UP
	var e := FlagonDoor.of(v).entry()
	var to_f := (e["door"] as Vector3) - p
	var fwd := Vector3(-sin(v.player_ctrl.cam_yaw), 0.0, -cos(v.player_ctrl.cam_yaw))
	var off := rad_to_deg(fwd.angle_to(Vector3(to_f.x, 0.0, to_f.z)))
	_gate("FL01", arr != null and arr.placed and absf(p.y - lm.y) < 0.6 and off < 35.0 and v.weather_sim.weather_state == "clear",
		"on the lane, the Flagon ahead, a clear evening", "pos=%s flagon %.0f deg off, %.0f m; weather=%s hour=%.2f" % [p, off, to_f.length(),
			v.weather_sim.weather_state, v.atmosphere_rig.get_hour()])
	var yaw0 := v.player_ctrl.cam_yaw - ValleyArrival.OFF_YAW
	var pitch0 := v.player_ctrl.cam_pitch - ValleyArrival.OFF_PITCH
	var dist0 := v.player_ctrl.tp_distance - ValleyArrival.OFF_DIST
	var card_seen := false
	var t0 := Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(v) and Time.get_ticks_msec() - t0 < 60000:
		if ValleyArrival.is_arriving(v) and not v.hud_orchestrator.onboarding_overlay.get_current_beat(v.local_slot).is_empty() and bool(v.hud_orchestrator.onboarding_overlay.get_current_beat(v.local_slot).get("is_quest", false)):
			card_seen = true
		await process_frame
	_gate("FL02", absf(v.player_ctrl.cam_yaw - yaw0) < 0.002 and absf(v.player_ctrl.cam_pitch - pitch0) < 0.002 and absf(v.player_ctrl.tp_distance - dist0) < 0.02,
		"the lens is home", "yaw %.4f/%.4f pitch %.4f/%.4f boom %.3f/%.3f" % [v.player_ctrl.cam_yaw, yaw0, v.player_ctrl.cam_pitch, pitch0, v.player_ctrl.tp_distance, dist0])
	var o := ValleyOrientation.of(v)
	_gate("FL03", not card_seen and ValleyOrientation.is_asking(v) and not v.player_ctrl.input_enabled,
		"the start choice has the screen to itself", "card during the settle=%s asking=%s" % [card_seen, ValleyOrientation.is_asking(v)])
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 600:
		await process_frame
	await _key(&"dialogue_choice_2")
	for _i in 6:
		await process_frame
	_gate("FL04", not ValleyOrientation.is_asking(v) and v.player_ctrl.input_enabled and not o.line().offer_pending(v.local_slot) and not o.line().is_active(v.local_slot),
		"the second key answers", "asking=%s input=%s pending=%s" % [ValleyOrientation.is_asking(v), v.player_ctrl.input_enabled, o.line().offer_pending(v.local_slot)])
	await _resumed(v, e["door"] as Vector3)
	var rig: AtmosphereRig = v.atmosphere_rig
	var dirs := {}
	for h: float in [7.0, 12.0, 17.5]:
		rig.set_hour(h)
		await process_frame
		dirs[h] = rig.sun_light.global_basis.z          # toward the sun
	_gate("FL05", dirs[7.0].x > 0.5 and dirs[17.5].x < -0.5 and dirs[12.0].y > 0.6
			and AtmosphereRig.golden_factor_for_hour(18.0) > 0.9 and AtmosphereRig.blue_factor_for_hour(19.6) > AtmosphereRig.golden_factor_for_hour(19.6)
			and AtmosphereRig.golden_factor_for_hour(12.0) + AtmosphereRig.blue_factor_for_hour(12.0) + AtmosphereRig.golden_factor_for_hour(0.0) + AtmosphereRig.blue_factor_for_hour(0.0) < 0.01,
		"the day's light", str(dirs))
	var lamp := FlagonDoor.of(v).get_node_or_null("FlagonLamp") as LightPool
	rig.set_hour(12.0)
	for _i in 3:
		await process_frame
	var noon := lamp.night if lamp != null else -1.0
	rig.set_hour(18.0)
	for _i in 3:
		await process_frame
	var omnis := lamp.find_children("*", "OmniLight3D", true, false) if lamp != null else []
	_gate("FL06", lamp != null and noon == 0.0 and lamp.night > 0.9 and omnis.size() == 1 and not (omnis[0] as OmniLight3D).shadow_enabled,
		"the Flagon's lamp", "noon=%.2f dusk=%.2f lights=%d" % [noon, lamp.night if lamp != null else -1.0, omnis.size()])
	_end(launcher)


func _end(launcher: Node) -> void:
	launcher.queue_free()
	await process_frame
	await process_frame
	print("FIRST_LOOK_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
