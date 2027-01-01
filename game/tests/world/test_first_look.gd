extends SceneTree
## prod-first-look: the first minute of a new journey, headless, through the real launcher.
##   FL01  the hero opens on the south lane, dry and on the ground, with the Flagon ahead, and the evening is clear
##   FL02  the settling lens is home again: yaw, pitch and boom are exactly the player's own
##   FL03  nothing is on the corner card while the lens settles; then the arrival card opens on its own panel and holds play
##   FL04  it asks nothing: one key puts it away, the line has begun, play goes on
##   FL05  the sun rises in the east and sets in the west; golden before blue, and neither at noon or midnight
##   FL06  the Flagon's lamp hangs over its door, dark at noon, lit at dusk, one light and no shadow
##   FL07  stage directions read as prose, and nothing but speech floats
##   FL08  a save's place line carries no preset or trigger id
##   FL09  a journey resumed at a wall opens on the nearest open view
##   FL10  on every preset a player's lens and the photo lens reach past the far corner of the mountains
##   FL11  under a face the talk panel fits its words: low and narrow for a short talk, taller for a long one, the name
##         whole, every choice in sight up to twelve, at three window shapes
##   FL12  a quick save and a quick load say so in plain words
##   FL13  the pause menu offers photo mode, and Back gives the game back
##   FL14  the town is Belorgard on the HUD, the pause menu, a save's line and every page of the journal, whatever the
##         Chronicle calls it; the Chronicle, the save and the map's digest keep their own name
##   FL15  lit windows carry further at night (the glow brighter, each window light's reach longer) and stand as they
##         were by day; no shadows, the same fade distance, no new lights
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


## From one corner of the valley to the mountains' far corner, crest and all.
func _view(v: LivingValley) -> void:
	var ring := 0.5 * VoxelOverworld.RING_CELL * VoxelOverworld.RING_N           # no mesh without a window
	var half := ValleyLandscapeBuilder.PLAYABLE_HALF_EXTENT
	var need := Vector3(half + ring, 320.0, half + ring).length()
	var was := GraphicsQuality.current_preset
	var photo := PhotoModeController.new()
	v.add_child(photo)
	photo.activate(v.player_actor.global_position, null, v.local_slot, false)
	var reach := []
	for pid in GraphicsQuality.preset_count():
		GraphicsQuality.apply_to_scene(v, pid, root)
		reach.append(v.player_ctrl.cam.far)
		reach.append(photo._camera.far)
	GraphicsQuality.apply_to_scene(v, was, root)
	photo.deactivate()
	photo.free()
	_gate("FL10", reach.min() > need, "the mountains are never cut by the end of the view", "reach %.0f m, needed %.0f m" % [reach.min(), need])


const SHORT := "Aye?"
const LONG := "The old road runs past the mill and over the ford, and if the water is up you will want the long way round by the charcoal burners. Mind the second milestone. My brother lost a cart there in the autumn rains, and the mule with it, and he has not had a civil word for the reeve since, though the reeve never dug that ditch. If you go, go by daylight, and do not stop for anyone who asks the hour."


func _panel() -> void:
	var sv := SubViewport.new()
	root.add_child(sv)
	var p := DialoguePanel.new()
	p.player_id = 1
	p.sits_low = true
	sv.add_child(p)
	var labels := ["Heard any rumours?", "Tell me about someone.", "Tell me about yourself.", "Small talk.", "How's trade?", "(Charm)", "(Threaten)",
		"I would pay what I owe on your slate.", "Farewell.", "Is there work?", "Where might I sleep?", "What is that on your wall?"]
	var ok := true
	var told := []
	for size: Vector2i in [Vector2i(1600, 900), Vector2i(2133, 900), Vector2i(900, 900)]:
		sv.size = size
		for c: Array in [[SHORT, 3, 0.22], [SHORT, 9, 0.30], [SHORT, 12, 0.33], [LONG, 4, 0.30], [LONG, 9, 0.42]]:
			p.close()
			p.show_response({"player": 1, "npc": 7, "speaker": "Marta Quillfeather", "speaker_culture": "hearthfolk", "lines": [{"text": c[0]}],
				"menu": labels.slice(0, c[1]).map(func(l: String) -> Dictionary: return {"id": l, "label": l})})
			for _i in 3:
				await process_frame
			var m := p.measure()
			var r: Rect2 = m.panel
			var tall := r.size.y / float(size.y)
			var fits: bool = tall <= float(c[2]) and bool(m.fits_safe) and bool(m.text_fits) and bool(m.choices_vertical) and not bool(m.choices_scroll)
			fits = fits and (not bool(m.words_scroll) or (size.x == 900 and c[0] == LONG and c[1] == 9))        # half a screen, a speech and nine choices: the speech may scroll
			fits = fits and p._name.size.x >= p._name.get_theme_font("font").get_string_size(p._name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, p._name.get_theme_font_size("font_size")).x
			if size.x > 900 and c[1] == 3:
				fits = fits and r.size.x < 900.0
			ok = ok and fits
			told.append("%s%dx%d %d words %d choices: %dx%d" % ["" if fits else "BAD ", size.x, size.y, String(c[0]).split(" ").size(), c[1], r.size.x, r.size.y])
	_gate("FL11", ok, "the talk panel fits its words", told)
	p.free()
	sv.free()


func _save_words(v: LivingValley) -> void:
	var lbl: Label = v.hud._status_toast_lbl
	v.action_quick_save(true)
	var a := lbl.text
	v.action_quick_load(true)
	var b := v.hud._status_toast_lbl.text
	# Cloud Z: a toast that comes before the last one could be read is stacked above it (ValleyHUD.show_toast), so the
	# load's line leads and the save's line, a frame old, stays readable under it.
	_gate("FL12", a == "Journey saved." and b.begins_with("Journey restored."), "the save and the load in plain words", [a, b])


func _photo(v: LivingValley) -> void:
	v.pause_menu.open()
	await process_frame
	var b := v.pause_menu.find_child("PhotoModeButton", true, false) as Button
	var offered := b != null and b.is_visible_in_tree() and not b.disabled
	if offered:
		b.pressed.emit()
	await process_frame
	var on := v.hud_orchestrator.is_photo_mode_open() and not v.pause_menu.visible
	await _key(&"menu_back")
	await process_frame
	_gate("FL13", offered and on and not v.hud_orchestrator.is_photo_mode_open() and not v.pause_menu.visible and v.player_ctrl.input_enabled,
		"photo mode from the pause menu and back", "offered %s, on %s, off %s, input %s" % [offered, on, not v.hud_orchestrator.is_photo_mode_open(), v.player_ctrl.input_enabled])


## Every text in sight that still says `word`: [node name, text].
func _says(word: String) -> Array:
	var out := []
	for n: Node in root.find_children("*", "Control", true, false):
		if not (n is Label or n is RichTextLabel or n is Button) or not (n as Control).is_visible_in_tree():
			continue
		var t := (n as RichTextLabel).get_parsed_text() if n is RichTextLabel else n.atr(String(n.get("text")))   # what it draws
		if t.contains(word):
			out.append([n.name, t.substr(maxi(0, t.find(word) - 30), 80)])
	return out


func _town(v: LivingValley) -> void:
	var s := v.session
	var rec := s.recorded_name()
	var known := ""
	for d: Dictionary in s.chronicle.call(&"get_settlements"):
		if int(d["id"]) == s.active_settlement_id:
			known = String(d["name"])
	v.pause_menu.open()
	await process_frame
	var title: String = v.pause_menu._title.text
	var bad := _says(rec)
	v.pause_menu.close()
	await process_frame
	bad.append_array(_says(rec))
	var pages := 0
	for id: StringName in v.hud_orchestrator.screens_host.get_tab_order():
		if v.action_open_realm_hub(id):
			pages += 1
			for _i in 6:
				await process_frame
			for b: Array in _says(rec):
				bad.append([id] + b)
			v.hud_orchestrator.close_screens()
			await process_frame
	if bool(v.action_open_codex().get("ok", false)):
		pages += 1
		for _i in 6:
			await process_frame
		for b: Array in _says(rec):
			bad.append([&"codex"] + b)
		v.action_close_codex()
	_gate("FL14", rec == known and rec != ValleyMap.HOME_NAME and title == ValleyMap.HOME_NAME and s.settlement_name() == ValleyMap.HOME_NAME
			and MainMenu.place_line("%s (quick)" % s.settlement_name()) == ValleyMap.HOME_NAME and pages >= 11 and bad.is_empty(),
		"one name for the town", "the Chronicle says %s, the pause menu %s; %d pages; still said: %s" % [known, title, pages, bad])


func _run() -> void:
	_words()
	await _panel()
	ValleyArrival.ask_without_window = true
	var tmp := OS.get_user_data_dir().path_join("first_look_test_tmp")
	DoorTest._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	DoorTest.rooms = RoomsSwitch.NEW_JOURNEYS		# (as a player gets it: the Flagon as the town's own hall, one word at its door)
	var launcher := DoorTest.make_launcher(self, tmp, "fl")
	FlagonDoor.one_verb = true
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
		"the arrival card has the screen to itself", "card during the settle=%s asking=%s" % [card_seen, ValleyOrientation.is_asking(v)])
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 600:
		await process_frame
	var plaques := (o.get(&"_choice") as RoadChoicePanel).buttons.size() if ValleyOrientation.is_asking(v) else 0
	await _key(&"dialogue_choice_1")
	for _i in 6:
		await process_frame
	_gate("FL04", plaques == 1 and not ValleyOrientation.is_asking(v) and v.player_ctrl.input_enabled and not o.line().offer_pending(v.local_slot) and o.line().is_active(v.local_slot),
		"one key puts it away", "asking=%s input=%s pending=%s" % [ValleyOrientation.is_asking(v), v.player_ctrl.input_enabled, o.line().offer_pending(v.local_slot)])
	await _resumed(v, e["door"] as Vector3)
	var rig: AtmosphereRig = v.atmosphere_rig
	var dirs := {}
	for h: float in [7.0, 12.0, 17.5]:
		rig.set_hour(DayLight.clock_hour(h))              # the sun's hours: the journey opens on a day of autumn
		await process_frame
		dirs[h] = rig.sun_light.global_basis.z          # toward the sun
	_gate("FL05", dirs[7.0].x > 0.5 and dirs[17.5].x < -0.5 and dirs[12.0].y > 0.6
			and AtmosphereRig.golden_factor_for_hour(DayLight.clock_hour(18.0)) > 0.9 and AtmosphereRig.blue_factor_for_hour(DayLight.clock_hour(19.6)) > AtmosphereRig.golden_factor_for_hour(DayLight.clock_hour(19.6))
			and AtmosphereRig.golden_factor_for_hour(DayLight.clock_hour(12.0)) + AtmosphereRig.blue_factor_for_hour(DayLight.clock_hour(12.0)) + AtmosphereRig.golden_factor_for_hour(DayLight.clock_hour(0.0)) + AtmosphereRig.blue_factor_for_hour(DayLight.clock_hour(0.0)) < 0.01,
		"the day's light", str(dirs))
	var lamp := FlagonDoor.of(v).get_node_or_null("FlagonLamp") as LightPool
	rig.set_hour(12.0)
	for _i in 3:
		await process_frame
	var noon := lamp.night if lamp != null else -1.0
	rig.set_hour(DayLight.clock_hour(18.0))
	for _i in 3:
		await process_frame
	var omnis := lamp.find_children("*", "OmniLight3D", true, false) if lamp != null else []
	_gate("FL06", lamp != null and noon == 0.0 and lamp.night > 0.9 and omnis.size() == 1 and not (omnis[0] as OmniLight3D).shadow_enabled,
		"the Flagon's lamp", "noon=%.2f dusk=%.2f lights=%d" % [noon, lamp.night if lamp != null else -1.0, omnis.size()])
	await _windows(v, rig)
	_view(v)
	_save_words(v)
	await _photo(v)
	await _town(v)
	_end(launcher)


## FL15 (round ten): the lit windows carry further at night and stand as they were by day; the perf lane's culling
## rules stand (no shadows, the same fade distance, no new lights).
func _windows(v: LivingValley, rig: AtmosphereRig) -> void:
	var ow: VoxelOverworld = v.world.overworld if v.world != null else null
	if ow == null:
		_gate("FL15", false, "lit windows carry further at night", "no overworld")
		return
	var read := func() -> Dictionary:
		var ranges: Array = []
		var bad := 0
		for l: Node in get_nodes_in_group(VoxelOverworld.WINDOW_LIGHTS):
			if l is OmniLight3D:
				var ol := l as OmniLight3D
				ranges.append(ol.omni_range)
				bad += int(ol.shadow_enabled or not is_equal_approx(ol.distance_fade_begin, VoxelOverworld.LIGHT_FADE_M))
		var e: Variant = ow.glow_material().get_shader_parameter(&"energy")
		var env: Environment = rig.world_env.environment if rig.world_env != null else null
		return {"energy": 1.0 if e == null else float(e), "ranges": ranges, "bad": bad, "halo": env.glow_intensity if env != null else -1.0}
	# Headless runs draw no buildings (visuals off), so no window lights: one is planted as the dressing makes them, to
	# see the night take it up; in a window the valley's own are counted too.
	var real := get_nodes_in_group(VoxelOverworld.WINDOW_LIGHTS).size()
	var probe := OmniLight3D.new()
	probe.name = "WindowProbe"
	probe.omni_range = 6.0
	probe.shadow_enabled = false
	probe.distance_fade_enabled = true
	probe.distance_fade_begin = VoxelOverworld.LIGHT_FADE_M
	probe.distance_fade_length = 10.0
	probe.add_to_group(VoxelOverworld.WINDOW_LIGHTS)
	v.add_child(probe)
	rig.set_hour(12.0)
	await create_timer(0.6).timeout
	var day: Dictionary = read.call()
	rig.set_hour(23.0)
	await create_timer(0.6).timeout
	var night: Dictionary = read.call()
	rig.set_hour(12.0)
	await create_timer(0.6).timeout
	var back: Dictionary = read.call()
	var n := (day.ranges as Array).size()
	var further := n > 0 and (night.ranges as Array).size() == n
	for i in n if further else 0:
		further = further and is_equal_approx(float(night.ranges[i]), float(day.ranges[i]) * VoxelOverworld.NIGHT_LIGHT_REACH)
	_gate("FL15", further and is_equal_approx(float(day.energy), 1.0) and is_equal_approx(float(night.energy), VoxelOverworld.NIGHT_GLOW_ENERGY)
			and back.ranges == day.ranges and is_equal_approx(float(back.energy), 1.0) and int(night.bad) == 0
			and float(night.halo) >= AtmosphereRig.NIGHT_WINDOW_GLOW - 0.01 and float(day.halo) < float(night.halo),
		"lit windows carry further at night, and stand as they were by day",
		"%d window lights (%d the valley's own); glow %.2f -> %.2f -> %.2f; first range %s; shadowed or refaded %d; halo %.2f -> %.2f" % [n, real, day.energy, night.energy, back.energy,
			[day.ranges[0], night.ranges[0]] if n > 0 else [], night.bad, day.halo, night.halo])
	probe.queue_free()


func _end(launcher: Node) -> void:
	launcher.queue_free()
	await process_frame
	await process_frame
	print("FIRST_LOOK_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
