extends SceneTree
## The keys come back (playtest 3, A9: "I backed out of some menus and could not move, nor use E; the mouse and the
## menus still worked"). A player who opens anything and closes it again can walk, and E is heard. Real key, mouse and
## pad events; he walks with W and S and the body must move.
##   KB1  each key of the keyboard alone, closed as he would: Esc until nothing is open
##   KB2  every page after every other page, closed by Esc
##   KB3  every page shut by each other way: its own key, its cross, the pad's B
##   KB4  a page opened over a talk, a card, the pause menu, a rest
## Where: `-- where=flagon` (the opening inn, through the tavern's door; default), `where=valley`.
##   godot --headless --path game --script res://tests/ui/test_keys_come_back.gd -- where=valley

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const PAGES := {"I": KEY_I, "J": KEY_J, "K": KEY_K, "L": KEY_L, "M": KEY_M, "O": KEY_O, "P": KEY_P, "U": KEY_U,
	";": KEY_SEMICOLON, "'": KEY_APOSTROPHE, "F7": KEY_F7, "F8": KEY_F8, "F11": KEY_F11, "\\": KEY_BACKSLASH, "F1": KEY_F1}
## Keys that load or save, or leave the place, are no page's.
const NOT_ALONE := ["quick_load", "quick_save", "interact", "pause", "attack", "move_forward", "move_back", "move_left", "move_right"]

var _passed := 0
var _failed := 0
var la: RealmLauncher
var w: Node                      # the valley or the inn
var where := "flagon"
var home := Vector3.INF


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String, detail := "") -> bool:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gid, what, "" if detail == "" else " -- " + detail])
	return cond


func _frames(n := 6) -> void:
	for _i in n:
		await process_frame


func _ticks(n: int) -> void:
	for _i in n:
		await physics_frame


func _put(kc: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.physical_keycode = kc
	ev.pressed = down
	Input.parse_input_event(ev)


func _key(kc: Key, held := 2) -> void:
	_put(kc, true)
	await _frames(held)
	_put(kc, false)
	await _frames(4)


func _pad(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = b
		ev.pressed = down
		ev.pressure = 1.0 if down else 0.0
		Input.parse_input_event(ev)
		await _frames(2)
	await _frames(4)


func _pc() -> PlayerController:
	return (w.get(&"pc") if where == "flagon" else w.get(&"player_ctrl")) as PlayerController


func _hud() -> WorldHudOrchestrator:
	return (w.get(&"world_hud") if where == "flagon" else w.get(&"hud_orchestrator")) as WorldHudOrchestrator


func _menu() -> CanvasLayer:
	return (w.get(&"menu") if where == "flagon" else w.get(&"pause_menu")) as CanvasLayer


## What the player sees standing open.
func _open() -> bool:
	if _menu().visible or _hud().is_any_modal_open() or la.realm_travel_signpost.is_overlay_open():
		return true
	if where == "flagon":
		return w.panel.visible or w.is_inn_activity_open() or w.is_inn_tales_gear_open()
	return bool(w.call(&"_is_any_modal_open"))


func _shut() -> int:
	var n := 0
	while _open() and n < 6:
		await _key(KEY_ESCAPE)
		n += 1
	return n


func _state() -> String:
	var c := _pc()
	var a := c.actor
	var o := MouseCaptureOwner.of(w, 0)
	var fo := root.gui_get_focus_owner()
	var out := {"input": c.input_enabled, "paused": paused, "muted": c.muted_actions.keys(), "sit": a.sitting, "yielded": a.yielded,
		"down": a.is_down(), "bench": a.bench != null, "fsm": a.fsm.state, "override": c.camera_override, "cursor": o.reasons(), "focus": str(fo)}
	if where == "flagon":
		out["resting"] = w.bubble.resting
	return str(out)


## He holds W, then S: the body goes somewhere. "" when it does.
func _walks() -> String:
	var a := _pc().actor
	if home != Vector3.INF:
		a.global_position = home
		a.velocity = Vector3.ZERO
	await _ticks(2)
	var most := 0.0
	for k: Key in [KEY_W, KEY_S]:
		var p := a.global_position
		_put(k, true)
		await _ticks(24)
		_put(k, false)
		most = maxf(most, Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length())
		await _ticks(2)
		if most > 0.3:
			break
	if most > 0.3 and _pc().input_enabled:
		return ""
	return "went %.2f m; %s" % [most, _state()]


func _check(gid: String, what: String) -> void:
	var esc := await _shut()
	if _open():
		_ok(gid, false, what, "still open after %d Esc; %s" % [esc, _state()])
		_right()
		return
	var why := await _walks()
	if not _ok(gid, why == "", what, why):
		var s := 0                      # how long does it last?
		while s < 20 and why != "":
			await _ticks(60)
			s += 1
			why = await _walks()
		print("      it lasted %s" % ("more than 20 s" if why != "" else "about %d s" % s))
		_right()


## Puts everything right again, so that one fault is told once.
func _right() -> void:
	var a := _pc().actor
	paused = false
	a.yielded = false
	a.sitting = &""
	a.fsm.revive()
	_pc().muted_actions.clear()
	_menu().call(&"close")
	_hud().close_screens()
	_hud().set_dev_console_open(false)
	if where == "flagon":
		w.bubble.resting = false
		w.panel.close()
		w.action_close_inn_activity()
		w.action_close_inn_tales_gear()
	else:
		w.call(&"sync_modal_input_state", true)


func _alone() -> void:
	var acts: Array = (JSON.parse_string(FileAccess.get_file_as_string(DataRoot.dir().path_join("input/actions.json"))) as Dictionary)["actions"]
	for act: Dictionary in acts:
		var id := String(act["id"])
		if id in NOT_ALONE or String(act.get("context", "")) not in ["world", "menu", "global", "any", ""] or id.begins_with("debug") or id.begins_with("slice"):
			continue
		for ks: Variant in act.get("default_keys", []):
			if not String(ks).begins_with("KEY_"):
				continue
			var kc := OS.find_keycode_from_string(String(ks).trim_prefix("KEY_").replace("KP_", "Kp ")) as Key
			for held: int in ([2, 90] if id == "yield" else [2]):
				await _key(kc, held)
				await _frames(10)
				await _check("KB1", "%s (%s)%s" % [id, ks, " held" if held > 2 else ""])


func _pairs() -> void:
	for a: String in PAGES:
		for b: String in PAGES:
			await _key(PAGES[a])
			await _key(PAGES[b])
			await _check("KB2", "%s then %s" % [a, b])


func _ways() -> void:
	for a: String in PAGES:
		await _key(PAGES[a])
		var up := _open()
		await _key(PAGES[a])
		await _check("KB3", "%s and its own key%s" % [a, "" if up else " (nothing opened)"])
		await _key(PAGES[a])
		await _pad(JOY_BUTTON_B)
		await _check("KB3", "%s and the pad's B" % a)
		await _key(PAGES[a])
		var x := _cross()
		if _open() and x != null:
			await _click(x.get_global_rect().get_center())
			await _check("KB3", "%s and a click on %s" % [a, x.name])
		else:
			await _shut()


## The button that shuts the page before him, by its name or its sign.
func _cross() -> BaseButton:
	for n: Node in root.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		var sign_ := String((b as Button).text).strip_edges() if b is Button else ""
		if b.is_visible_in_tree() and not b.disabled and (String(b.name).containsn("close") or sign_ in ["×", "✕", "X", "x"]):
			return b
	return null


func _click(at: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	root.push_input(mv, true)
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
		await _frames(2)
	await _frames(4)


func _over() -> void:
	var under := {"the pause menu": func() -> void: await _key(KEY_ESCAPE)}
	if where == "flagon":
		under["a talk"] = func() -> void:
			for id: int in w.bubble.npcs.keys():
				w.send(&"dialogue_choice", {"npc": id, "choice": "open"})
				await _frames(4)
				if w.panel.visible:
					return
		under["the hearth's card"] = func() -> void: w.action_open_inn_activity("taproom_hearth", 0)
		under["a tale's card"] = func() -> void: w.action_open_inn_tales_gear("inn_peddler_pack", 0)
		under["a rest"] = func() -> void: await _key(KEY_N)
	else:
		under["the wait card"] = func() -> void: await _key(KEY_N)
	for u: String in under:
		for p: String in PAGES:
			await (under[u] as Callable).call()
			await _frames(4)
			await _key(PAGES[p])
			await _check("KB4", "%s over %s" % [p, u])


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("where="):
			where = s.trim_prefix("where=")
	print("=== test_keys_come_back, %s ===" % where)
	var tmp := OS.get_user_data_dir().path_join("keys_back_" + where)
	FD._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	la = FD.make_launcher(self, tmp, "kb")
	await _frames()
	var j: Dictionary = FD.wizard_journey(la, "old_empire", 11, 0, "market_craft")
	await _frames(10)
	var v := la.active_world as LivingValley
	if not _ok("KB0", bool(j.get("ok", false)) and v != null, "New Journey boots the valley", String(j.get("error", ""))):
		quit(1)
		return
	w = v
	if where == "flagon":
		FlagonDoor.of(v).enter()
		var n := 0
		while la.active_scene_id != "inn" and n < 3000:
			await _frames(1)
			n += 1
		w = la.active_world
		n = 0
		while bool(w.bubble.people_hold) and n < 6000:
			await _ticks(1)
			n += 1
		print("  the people came after %d ticks" % n)
	await _ticks(180)
	var why := await _walks()
	_ok("KB0", why == "", "he walks to begin with", why)
	home = _pc().actor.global_position
	why = await _walks()
	_ok("KB0", why == "", "and from his spot again", why)
	await _alone()
	await _pairs()
	await _ways()
	await _over()
	la.queue_free()
	await _frames(4)
	FD._rm_tree(tmp)
	print("=== test_keys_come_back, %s: %d passed, %d failed ===" % [where, _passed, _failed])
	quit(1 if _failed > 0 else 0)
