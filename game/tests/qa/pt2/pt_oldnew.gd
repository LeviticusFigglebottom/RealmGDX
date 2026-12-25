extends SceneTree
## QA: one save folder, two builds (HOW_TO_PLAY.txt names the same folder in both). Runs on either build; needs only what both have.
##   part=make  New Journey by clicks, seed 1; one errand (6 grain into the pack, 100 coin: HARNESS), F5, then back to the title as the pause menu does
##   part=go    Continue; what is there; F5; 30 s; back to the title
## root=<abs folder> holds the shared saves. Run old and new on it by turns and compare the files' sums between the runs.
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
var root_dir := ""
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func say(what: String) -> void:
	var s: Variant = v.session if v != null else null
	if s == null:
		print("[oldnew] %s: no valley" % what)
		return
	var pos := v.player_actor.global_position if v.player_actor != null else Vector3.ZERO
	print("[oldnew] %s: world '%s', purse %d, tick %s, place %s, notices '%s', journal %s" % [what, str(s.game_session.world_id) if s.game_session != null else "?",
		int(s.surfaces.coin_of(0)), str(s.chronicle.call(&"get_tick") if s.get(&"chronicle") != null and s.chronicle.has_method(&"get_tick") else "?"), str(pos.snappedf(0.1)),
		v.hud.get(&"_status_toast_lbl").text if v.hud != null and v.hud.get(&"_status_toast_lbl") != null else "", str((s.surfaces.player_state(0) as Dictionary).size())])


func key(kc: int) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc as Key
		ev.physical_keycode = kc as Key
		ev.pressed = pressed
		Input.parse_input_event(ev)
		for _i in 3:
			await process_frame


func words(n: Node) -> Array:
	var out: Array = []
	for c: Node in n.find_children("*", "Control", true, false):
		if (c as Control).is_visible_in_tree() and (c is Label or c is Button) and String(c.get("text")).strip_edges() != "":
			out.append(String(c.get("text")).strip_edges().replace("\n", " "))
	return out


func wait_s(sec: float) -> void:
	await create_timer(sec).timeout


func _run() -> void:
	var part := "go"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			part = s.trim_prefix("part=")
		if s.begins_with("root="):
			root_dir = s.trim_prefix("root=")
	var la: RealmLauncher = FD.make_launcher(self, root_dir, "j")
	for _i in 6:
		await process_frame
	var menu := la.menu_node
	if part == "shelf":
		var lb := menu.find_child("LoadGameButton", true, false) as Button
		if lb == null:
			for b: Node in menu.find_children("*", "Button", true, false):
				if (b as Button).text.containsn("load"):
					lb = b as Button
					break
		print("[oldnew] Load button: %s" % ("missing" if lb == null else lb.name))
		if lb != null:
			lb.pressed.emit()
			for _i in 60:
				await process_frame
			print("[oldnew] the Load page: %s" % " | ".join(words(menu)).left(1500))
		quit(0)
		return
	if part == "make":
		(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
		for _i in 4:
			await process_frame
		var spin := menu.find_child("SeedSpin", true, false) as SpinBox
		print("[oldnew] New Journey offers seed %d" % int(spin.value))
		if not OS.get_cmdline_user_args().has("seed=offered"):
			spin.value = 1
		await process_frame
		print("[oldnew] on the page about earlier journeys: %s" % str(words(menu).filter(func(t: String) -> bool: return ["overwrit", "replace", "earlier", "already", "same seed", "saved journey"].any(func(w: String) -> bool: return t.containsn(w)))))
		(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	else:
		var c := menu.find_child("ContinueButton", true, false) as Button
		print("[oldnew] title: Continue %s" % ("missing" if c == null else ("greyed" if c.disabled else "lit")))
		if c == null or c.disabled:
			quit(0)
			return
		c.pressed.emit()
	for _i in 3000:
		await process_frame
		if la.active_world is LivingValley and bool((la.active_world as LivingValley).get(&"_ready_done")):
			break
	v = la.active_world as LivingValley
	await wait_s(3.0)
	say("arrived")
	if part == "make":
		v.session.surfaces.add_coin(0, 100) if v.session.surfaces.has_method(&"add_coin") else null
		v.player_actor.global_position += Vector3(6, 0.3, 0)
		await wait_s(1.0)
	await key(KEY_F5)
	await wait_s(2.0)
	say("after F5")
	if OS.get_cmdline_user_args().has("twice"):
		await wait_s(3.0)
		await key(KEY_F5)
		await wait_s(2.0)
		say("after the second F5")
	await wait_s(30.0)
	say("30 s on")
	print("[oldnew] last autosave: %s" % JSON.stringify(v.last_autosave_result).left(300))
	for m: StringName in [&"save_on_exit", &"action_save_on_exit", &"request_exit_save"]:
		if v.has_method(m):
			print("[oldnew] exit save by %s" % m)
			v.call(m)
			break
	await wait_s(2.0)
	quit(0)
