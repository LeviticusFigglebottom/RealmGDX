extends SceneTree
## A player remaps every world action on the Title's Settings > Controls by keys, then plays the first hour with only
## the new keys (docs/cloud/t/CONTROLS_REMAP.md). Every input is a real InputEvent through Input.parse_input_event.
##
##   J1  Title: arrows reach Settings, Enter opens it, ] turns to Controls
##   J2  every remappable world action is rebound through its row (arrows, Enter, the new key); one clash is answered
##       Swap (Move Forward takes Up from Look Up, which takes W until it gets its own key), the others Replace
##   J3  afterwards no clash; every action has exactly its new key; the retired keys (W A S D Space E I M F5, left
##       mouse) act on no world action. An action that ships with a second key loses it by its Clear button.
##   J9  a second key: Jump gets Ctrl beside Kp 0 on the page; in the world both jump, and signs name Kp 0
##   J4  Esc closes Settings; New Journey and Begin Journey (button clicks, as the QA drivers do)
##   J5  in the valley, with the new keys only: walk (Up), jump (Kp 0), strike (Kp 5), satchel (B), map (G), talk
##       (Enter, in front of a resident: the body is put there, logged as such), quick save (F6); each old key does
##       nothing (W, Space, left mouse, I, M, E, F5)
##   J6  hold / toggle obeyed live: Esc, the pause menu's Settings by keys, Sprint's switch to Toggle; one tap of the new
##       sprint key keeps the hero sprinting after it is let go; a second tap stops it
##   J8  a pad rebind by pad events on the same page (Jump to Y, Swap by A) is obeyed in the world: Y jumps, A no longer
##   J7  saved per slot: a fresh binder reading the prefs folder has slot 0's bindings, the toggle pref is on disk,
##       slot 1 has the defaults
## Planted faults for the probes used here live in test_controls_remap_page.gd (R15, R16).
## Headless: godot --headless --path game --script res://tests/ui/test_controls_remap_journey.gd   (exit = failures)

const Common := preload("res://tests/ui/controls_remap_common.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

## The keys a player of this test gives the first-hour actions.
const FIXED := {
	"move_forward": "KEY_UP", "move_back": "KEY_DOWN", "move_left": "KEY_LEFT", "move_right": "KEY_RIGHT",
	"jump": "KEY_KP_0", "sprint": "KEY_KP_ADD", "interact": "KEY_ENTER", "attack": "KEY_KP_5",
	"open_inventory": "KEY_B", "open_map": "KEY_G", "quick_save": "KEY_F6",
}
const SECOND_JUMP := "KEY_CTRL"
## Keys that must act on nothing in the world afterwards.
const RETIRED := ["KEY_W", "KEY_A", "KEY_S", "KEY_D", "KEY_SPACE", "KEY_E", "KEY_I", "KEY_M", "KEY_F5", "MOUSE_BUTTON_LEFT"]
## The rest of the new keys come from here, in order (never Esc, F12 or a modifier).
const POOL := ["KEY_KP_1", "KEY_KP_2", "KEY_KP_3", "KEY_KP_4", "KEY_KP_6", "KEY_KP_7", "KEY_KP_8", "KEY_KP_9",
	"KEY_KP_SUBTRACT", "KEY_KP_MULTIPLY", "KEY_KP_DIVIDE", "KEY_KP_PERIOD", "KEY_KP_ENTER",
	"KEY_INSERT", "KEY_DELETE", "KEY_HOME", "KEY_END", "KEY_PAGEUP", "KEY_PAGEDOWN", "KEY_BACKSPACE",
	"KEY_COMMA", "KEY_PERIOD", "KEY_SLASH", "KEY_SEMICOLON", "KEY_APOSTROPHE", "KEY_BRACKETLEFT", "KEY_BRACKETRIGHT",
	"KEY_BACKSLASH", "KEY_MINUS", "KEY_EQUAL", "KEY_QUOTELEFT", "KEY_TAB",
	"KEY_F1", "KEY_F2", "KEY_F3", "KEY_F4", "KEY_F7", "KEY_F8", "KEY_F9", "KEY_F10", "KEY_F11",
	"KEY_0", "KEY_1", "KEY_2", "KEY_3", "KEY_4", "KEY_5", "KEY_6", "KEY_7", "KEY_8", "KEY_9",
	"KEY_C", "KEY_F", "KEY_H", "KEY_J", "KEY_K", "KEY_L", "KEY_N", "KEY_O", "KEY_P", "KEY_Q", "KEY_R", "KEY_T",
	"KEY_U", "KEY_V", "KEY_X", "KEY_Y", "KEY_Z"]

var u: Common
var launcher: RealmLauncher = null
var v: LivingValley = null
var ib: InputBinder = null
var tmp := ""
var prefs_dir := ""
var target := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_controls_remap_journey ===")
	u = Common.new(self)
	# Headless quirk (see valley_hud.gd _ready): a 0x0 root leaves a singular stretch transform that every input
	# event trips over (affine_invert errors) and that zeroes mouse positions. No stretch in this headless run.
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1600, 900)
	tmp = OS.get_user_data_dir().path_join("controls_remap_journey")
	DirAccess.make_dir_recursive_absolute(tmp)
	for f: String in ["bindings_0.cfg", "prefs_0.cfg"]:          # what an earlier run here has saved: every key already moved, no clash left
		DirAccess.remove_absolute(tmp.path_join("remap_prefs").path_join(f))
	launcher = FD.make_launcher(self, tmp, "remap")
	prefs_dir = tmp.path_join("remap_prefs")
	await u.frames(6)
	ib = launcher.input_binder
	var menu := launcher.menu_node
	var sw := await _title_settings(menu)
	if sw != null:
		await _remap_all(sw.call(&"controls_page") as Control)
		await u.tap("KEY_ESCAPE")
		await u.frames(3)
		u.ok(not bool(sw.call(&"is_open")) and menu.current_screen == "title", "J4 Esc closes Settings; the Title is back")
		if await _new_journey(menu):
			await _play()
			await _sprint_toggle()
			_saved()
	print("CONTROLS_REMAP_JOURNEY_SUMMARY: passed=%d failed=%d" % [u.passed, u.failed])
	await _teardown()
	quit(u.failed)


func _title_settings(menu: MainMenu) -> Control:
	var sb := menu.find_child("SettingsButton", true, false) as Button
	var got := sb != null and await u.walk_to(sb)
	await u.tap("KEY_ENTER")
	await u.frames(3)
	var sw := menu.settings_window()
	u.ok(got and sw != null and bool(sw.call(&"is_open")), "J1 arrows reach Settings on the Title; Enter opens it (focus %s)" % u.fname())
	if sw == null:
		return null
	for _i in 6:
		if String(sw.call(&"active_tab")) == "controls":
			break
		await u.tap("KEY_BRACKETRIGHT")
	u.ok(String(sw.call(&"active_tab")) == "controls" and sw.call(&"controls_page") != null, "J1 ] turns to Controls")
	return sw


func _plan(order: PackedStringArray) -> void:
	var used := {}
	for aid: String in FIXED.keys():
		used[String(FIXED[aid])] = true
	for r: String in RETIRED:
		used[r] = true
	var pool_i := 0
	for aid: String in order:
		if FIXED.has(aid):
			target[aid] = FIXED[aid]
			continue
		var own: Array = ib.get_action_def(aid)["default_keys"]
		while pool_i < POOL.size() and (used.has(POOL[pool_i]) or POOL[pool_i] in own):
			pool_i += 1
		if pool_i >= POOL.size():
			push_error("the key pool ran out at %s" % aid)
			return
		target[aid] = POOL[pool_i]
		used[POOL[pool_i]] = true
		pool_i += 1


func _remap_all(page: Control) -> void:
	var order := PackedStringArray()
	for aid: String in page.call(&"row_ids"):
		var def := ib.get_action_def(aid)
		if bool(def["remappable"]) and "world" in (def["contexts"] as Array):
			order.append(aid)
	_plan(order)
	u.ok(target.size() == order.size(), "J2 a new key for each of the %d remappable world actions" % order.size())
	var swaps := 0
	var replaces := 0
	var wrong: Array[String] = []
	var unreached: Array[String] = []
	var swap_ok := false
	var seconds: Array[String] = []
	for aid: String in order:
		var b := page.call(&"key_button", aid) as Button
		if not await u.walk_to(b):
			unreached.append(aid)
			continue
		await u.tap("KEY_ENTER")
		if not bool(page.call(&"is_capturing")):
			unreached.append(aid + "(no capture)")
			continue
		await u.tap(String(target[aid]))
		if bool(page.call(&"is_prompt_open")):
			if aid == "move_forward":
				await u.tap("KEY_ENTER")                    # Swap (focus starts on it)
				swaps += 1
				swap_ok = ib.get_effective_binding(0, "look_up")["keys"] == ["KEY_W"]
			else:
				if u.fname() == "PromptSwap":               # no Swap when this action has no key left to give
					await u.tap("KEY_RIGHT")
				await u.tap("KEY_ENTER")                    # Replace
				replaces += 1
		if ib.key_in_slot(0, aid, 1) != "":
			seconds.append(aid)
			await u.walk_to(page.call(&"clear_button", aid) as Button)
			await u.tap("KEY_ENTER")
		if ib.get_effective_binding(0, aid)["keys"] != [target[aid]]:
			wrong.append("%s=%s" % [aid, str(ib.get_effective_binding(0, aid)["keys"])])
	u.ok(unreached.is_empty(), "J2 every row reached by arrows and Enter started its capture (%s)" % ", ".join(unreached))
	u.ok(swaps == 1 and swap_ok, "J2 the clash on Up answered Swap: Look Up took W until its own turn")
	u.ok(replaces > 0, "J2 the other clashes answered Replace (%d)" % replaces)
	u.ok(wrong.is_empty(), "J3 every world action has exactly its new key (%s)" % ", ".join(wrong))
	var cl := Common.clashes(ib, 0)
	u.ok(cl.is_empty(), "J3 no clash after the remap (%s)" % ", ".join(cl))
	var still: Array[String] = []
	for tok: String in RETIRED:
		for aid: String in order:
			if Common.acts(tok, StringName(aid)):
				still.append("%s->%s" % [tok, aid])
	u.ok(still.is_empty(), "J3 the retired keys act on no world action (%s)" % ", ".join(still))
	u.ok(seconds.size() >= 2, "J3 the actions that ship with two keys kept the second until Clear took it (%s)" % ", ".join(seconds))
	var second := page.call(&"key_button", "jump", 1) as Button
	var got := await u.walk_to(second)
	await u.tap("KEY_ENTER")
	await u.tap(SECOND_JUMP)
	u.ok(got and ib.get_effective_binding(0, "jump")["keys"] == [FIXED["jump"], SECOND_JUMP],
		"J9 Jump's second key set on the page (%s)" % str(ib.get_effective_binding(0, "jump")["keys"]))


func _new_journey(menu: MainMenu) -> bool:
	var ng := menu.find_child("NewGameButton", true, false) as Button
	if ng != null:
		ng.pressed.emit()
	await u.frames(3)
	var qb := menu.find_child("WizardQuickBeginButton", true, false) as Button
	if qb != null:
		qb.pressed.emit()
	await u.frames(8)
	for _i in 30:
		await physics_frame
	v = launcher.active_world as LivingValley
	u.ok(ng != null and qb != null and v != null and v.session != null,
		"J4 New Journey, then Begin Journey (the way to begin left to the arrival): the valley is up")
	if v == null:
		return false
	await u.frames(60)
	return true


func _ground_settle() -> void:
	for _i in 120:
		if v.player_actor.is_on_floor():
			break
		await physics_frame
	await u.physics(4)


func _walk(tok: String, n := 45) -> float:
	await _ground_settle()
	var p0 := v.player_actor.global_position
	await u.down(tok)
	await u.physics(n)
	await u.up(tok)
	await u.physics(4)
	var p1 := v.player_actor.global_position
	return Vector2(p1.x - p0.x, p1.z - p0.z).length()


## Rose off the ground within a second of the key (the body is stood still on the floor first; a landing from the
## walk or the last jump has a short recovery, so it is waited out).
func _jumped(tok: String) -> bool:
	await _ground_settle()
	await u.physics(30)
	await _ground_settle()
	var y0 := v.player_actor.global_position.y
	await u.down(tok)
	var rose := false
	for _i in 60:
		await physics_frame
		if v.player_actor.velocity.y > 1.0 or v.player_actor.global_position.y > y0 + 0.25:
			rose = true
		if _i == 3:
			await u.up(tok)
	if Input.is_action_pressed(&"jump"):
		await u.up(tok)
	return rose


func _pad_jumped(btn: JoyButton) -> bool:
	await _ground_settle()
	await u.physics(30)
	await _ground_settle()
	var y0 := v.player_actor.global_position.y
	await u.pad_down(btn)
	var rose := false
	for _i in 60:
		await physics_frame
		if v.player_actor.velocity.y > 1.0 or v.player_actor.global_position.y > y0 + 0.25:
			rose = true
		if _i == 3:
			await u.pad_up(btn)
	return rose


func _struck(tok: String) -> bool:
	await u.physics(30)
	await u.down(tok)
	var hit := false
	for _i in 8:
		await physics_frame
		hit = hit or v.player_actor.fsm.is_attack()
	await u.up(tok)
	for _i in 40:
		await physics_frame
		hit = hit or v.player_actor.fsm.is_attack()
	return hit


func _close_all() -> void:
	for _i in 4:
		if not v.hud_orchestrator.is_any_modal_open() and not v.pause_menu.visible:
			return
		await u.tap("KEY_ESCAPE", 1, 4)


func _play() -> void:
	var orch := v.hud_orchestrator
	await _close_all()
	var d_old := await _walk("KEY_W")
	var d_new := await _walk("KEY_UP")
	u.ok(d_new > 0.8 and d_old < 0.2, "J5 Up walks (%.2f m); W no longer does (%.2f m)" % [d_new, d_old])
	var j_old := await _jumped("KEY_SPACE")
	var j_new := await _jumped("KEY_KP_0")
	u.ok(j_new and not j_old, "J5 Kp 0 jumps (%s); Space no longer does (%s)" % [str(j_new), str(j_old)])
	var j_two := await _jumped(SECOND_JUMP)
	u.ok(j_two and InputPrompt.cap_text(&"jump", false) == InputPrompt.cap_text(&"jump", false).replace("Ctrl", "") and InputPrompt.cap_text(&"jump", false) != "",
		"J9 the second key jumps too (%s); prompts name the first ('%s')" % [str(j_two), InputPrompt.cap_text(&"jump", false)])
	# Planted: without its second key in the InputMap the same press does nothing, so the check above can fail.
	ib.clear_second_key(0, "jump")
	var j_gone := await _jumped(SECOND_JUMP)
	ib.set_key_slot(0, "jump", 1, SECOND_JUMP)
	u.ok(not j_gone, "J9 planted: a second key that is not in the InputMap is caught (jumped: %s)" % str(j_gone))
	var a_old := await _struck("MOUSE_BUTTON_LEFT")
	var a_new := await _struck("KEY_KP_5")
	u.ok(a_new and not a_old, "J5 Kp 5 strikes; the left mouse button no longer does")
	await u.tap("KEY_I", 1, 6)
	var inv_old := orch.is_screens_open()
	await _close_all()
	await u.tap("KEY_B", 1, 6)
	var inv_new := orch.is_screens_open()
	u.ok(inv_new and not inv_old, "J5 B opens the satchel; I no longer does")
	await _close_all()
	await u.tap("KEY_M", 1, 6)
	var map_old := orch.is_atlas_open() or orch.is_screens_open()
	await _close_all()
	await u.tap("KEY_G", 1, 6)
	var map_new := orch.is_atlas_open() or orch.is_screens_open()
	u.ok(map_new and not map_old, "J5 G opens the map; M no longer does")
	await _close_all()
	await _talk()
	await _close_all()
	var qs := v.quick_save_path()
	for sfx: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(qs + sfx):
			DirAccess.remove_absolute(qs + sfx)
	await u.tap("KEY_F5", 1, 10)
	var qs_old := FileAccess.file_exists(qs)
	await u.tap("KEY_F6", 1, 10)
	for _i in 60:
		if FileAccess.file_exists(qs):
			break
		await u.frames(2)
	u.ok(FileAccess.file_exists(qs) and not qs_old, "J5 F6 quick saves (%s); F5 no longer does" % qs.get_file())


func _talk() -> void:
	var talk := ValleyTalk.of(v)
	var orch := v.hud_orchestrator
	var res := talk._residents()
	var opened := false
	var old_opened := false
	var tried := 0
	for a: ValleyResidents.Agent in res.agents:
		if a.phase != ValleyResidents.PH_AT or a.activity == "stall_front" or v.session.deeds.person_by_key(a.key) == 0:
			continue
		tried += 1
		if tried > 12:
			break
		# Put in front of the resident (a player walks there; this is the one place the body is moved by code).
		var at := a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.5
		var y := float(v.world.landscape.ground_y_at(at.x, at.z)) + 0.1
		v.world.teleport_player(v.player_actor, Vector3(at.x, y, at.z))
		v.player_actor.face_yaw = atan2(a.pos.x - at.x, a.pos.z - at.z)
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		await u.physics(2)
		await u.tap("KEY_E", 1, 4)
		old_opened = old_opened or talk.is_open() or orch.is_any_modal_open()
		await _close_all()
		await u.tap("KEY_ENTER", 1, 4)
		if talk.is_open():
			opened = true
			break
		await _close_all()
	u.ok(opened and not old_opened, "J5 Enter in front of a resident opens the talk; E no longer does (tried %d)" % tried)


func _sprint_toggle() -> void:
	await _close_all()
	await u.tap("KEY_ESCAPE", 1, 4)
	var pm := v.pause_menu
	var sbtn := pm.find_child("SettingsMenuButton", true, false) as Button
	var got := pm.visible and sbtn != null and await u.walk_to(sbtn)
	await u.tap("KEY_ENTER", 1, 4)
	var sw: Control = pm.settings_window()
	u.ok(got and sw != null and bool(sw.call(&"is_open")), "J6 Esc, then arrows and Enter open Settings from the pause menu")
	if sw == null:
		return
	for _i in 6:
		if String(sw.call(&"active_tab")) == "controls":
			break
		await u.tap("KEY_BRACKETRIGHT")
	var page := sw.call(&"controls_page") as Control
	var mb := page.call(&"mode_button", "sprint") as Button if page != null else null
	got = mb != null and await u.walk_to(mb)
	await u.tap("KEY_ENTER")
	u.ok(got and ib.is_toggle_mode(v.local_slot, "sprint") and mb.text == "Toggle", "J6 Sprint's switch to Toggle by keys on the pause menu's Controls page")
	# The pause menu's page shows this journey's remap too.
	u.ok(String((page.call(&"key_button", "move_forward") as Button).text) == "Up",
		"J6 the pause menu's Controls page shows the new keys (%s)" % (page.call(&"key_button", "move_forward") as Button).text)
	# J8: the pad column by pad on the same page: Jump moves from A to Y (Y clashes with the stance cycle: A on Swap).
	var pj := page.call(&"pad_button", "jump") as Button
	got = await u.walk_to(pj, true)
	await u.pad(JOY_BUTTON_A)
	await u.pad(JOY_BUTTON_Y)
	var swap_focus := u.fname() == "PromptSwap"
	await u.pad(JOY_BUTTON_A)
	u.ok(got and swap_focus and str(ib.get_effective_binding(v.local_slot, "jump")["gamepad"]) == "JOY_BUTTON_Y",
		"J8 by pad on the pause menu's page: Jump's pad button takes Y (Swap with the stance cycle) (reached %s, swap focus %s, jump %s, focus %s, msg '%s')"
		% [str(got), str(swap_focus), str(ib.get_effective_binding(v.local_slot, "jump")["gamepad"]), u.fname(), String(page.get(&"last_message"))])
	await u.tap("KEY_ESCAPE", 1, 4)
	await u.tap("KEY_ESCAPE", 1, 4)
	await u.frames(4)
	u.ok(not pm.visible and not bool(sw.call(&"is_open")), "J6 Esc twice: back in the world")
	await _ground_settle()
	var pa_old := await _pad_jumped(JOY_BUTTON_A)
	var py_new := await _pad_jumped(JOY_BUTTON_Y)
	u.ok(py_new and not pa_old, "J8 in the world pad Y jumps (%s); pad A no longer does (%s)" % [str(py_new), str(pa_old)])
	await _ground_settle()
	var pc := v.player_ctrl
	await u.tap("KEY_KP_ADD", 2, 2)       # one tap, let go
	await u.down("KEY_UP")
	await u.physics(20)
	var on := bool((pc._sent.get(&"move", {}) as Dictionary).get("sprint", false))
	await u.up("KEY_UP")
	await u.physics(4)
	await u.tap("KEY_KP_ADD", 2, 2)       # a second tap
	await u.down("KEY_UP")
	await u.physics(20)
	var off := bool((pc._sent.get(&"move", {}) as Dictionary).get("sprint", false))
	await u.up("KEY_UP")
	await u.physics(4)
	u.ok(on and not off, "J6 Toggle obeyed in the world: one tap of Kp + keeps him sprinting after it is let go (%s); a second tap stops it (%s)" % [str(on), str(off)])


func _saved() -> void:
	var diff := Common.disk_diff(ib, prefs_dir, 0)
	u.ok(FileAccess.file_exists(ib.bindings_path(0)) and diff.is_empty(), "J7 a fresh binder reading the prefs folder has slot 0's remap (%s)" % ", ".join(diff))
	var disk := ClientPrefsStore.new(true, "", prefs_dir)
	disk.load_slot(0)
	u.ok(bool(disk.get_pref(0, "input.toggle_sprint")), "J7 Sprint's toggle is in slot 0's prefs file")
	var fresh := InputBinder.new(true, "", prefs_dir)
	fresh.active_input_map_slot = -1
	fresh.load_slot(1)
	var nondef := 0
	for rec: Dictionary in fresh.actions_ordered:
		if not fresh.is_default_binding(1, String(rec["id"])):
			nondef += 1
	u.ok(nondef == 0, "J7 slot 1 keeps the defaults (%d changed)" % nondef)


func _teardown() -> void:
	if v != null and is_instance_valid(v) and v.has_method(&"prepare_for_teardown"):
		v.prepare_for_teardown()
	if launcher != null and is_instance_valid(launcher):
		root.remove_child(launcher)
		launcher.free()
	await u.frames(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await u.frames(2)
