extends SceneTree
## Vertical slice WS1: a release build has no Realm Tools and no dev console (UI spec S01, slice plan Q8).
##
## A release export runs with OS.is_debug_build() == false. This suite runs the real gating code with that flag
## forced off (DevGate.force_for_tests(FORCE_OFF)), through the real launcher, title screen and Living Valley:
##   DG01-DG02  control: in a debug build the Realm Tools window exists and the console opens on its action.
##   DG03-DG06  release: the title has no Realm Tools node at all (window, corner button, scene-jump buttons) and
##              set_realm_tools_open(true) refuses.
##   DG07-DG10  release: in the valley the console's action (` by default) does nothing, set_dev_console_open
##              refuses, and --dev-shortcuts is ignored.
##   DG11-DG12  release (G-47): the World Codex is still a player surface: the title's World Codex link opens it,
##              and the valley's hub window shows a World Codex button that opens the in-world codex.
##
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/slice_ws1/test_release_dev_gate.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const DevGateT := preload("res://core/dev_gate.gd")
const DEV_NODE_NAMES: Array[String] = [
	"RealmToolsModal", "RealmToolsPanel", "RealmToolsCorner", "RealmToolsButton",
	"QuickValleyButton", "QuickHamletButton", "QuickInnButton", "QuickDungeonButton",
]

var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var _tmp_root := ""


func _initialize() -> void:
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


static func _find_named(node: Node, names: Array[String], out: Array[String]) -> void:
	if String(node.name) in names:
		out.append(String(node.name))
	for ch: Node in node.get_children():
		_find_named(ch, names, out)


func _make_launcher(tag: String) -> RealmLauncher:
	var saves := _tmp_root.path_join(tag + "_saves")
	var prefs := _tmp_root.path_join(tag + "_prefs")
	DirAccess.make_dir_recursive_absolute(saves)
	DirAccess.make_dir_recursive_absolute(prefs)
	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = saves
	launcher.prefs_dir = prefs
	launcher.slot = 0
	root.add_child(launcher)
	return launcher


func _free_launcher(launcher: RealmLauncher) -> void:
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	await _frames(2)


func _console_event() -> InputEvent:
	var evs := InputMap.action_get_events(&"dev_console") if InputMap.has_action(&"dev_console") else []
	if not evs.is_empty():
		var ev: InputEvent = evs[0].duplicate()
		if ev is InputEventKey:
			(ev as InputEventKey).pressed = true
			(ev as InputEventKey).echo = false
		return ev
	var a := InputEventAction.new()
	a.action = &"dev_console"
	a.pressed = true
	return a


## Presses the console action as a player would and reports whether the console opened.
func _press_console(launcher: RealmLauncher) -> bool:
	var orch: WorldHudOrchestrator = (launcher.active_world as LivingValley).hud_orchestrator
	Input.parse_input_event(_console_event())
	await _frames(3)
	var opened := orch.is_dev_console_open()
	if opened:
		orch.set_dev_console_open(false)
		await _frames(2)
	return opened


func _start_valley(launcher: RealmLauncher) -> LivingValley:
	launcher.start_world_from_config({
		"mode": "quick_launch", "scene": "valley", "theme_id": "fantasy", "seed": 4242, "slot": 0, "enable_autosave": false,
	})
	await _frames(5)
	return launcher.active_world as LivingValley


func _run() -> void:
	print("==========================================================================")
	print("REALMGDX -- SLICE WS1 RELEASE DEV GATE")
	print("==========================================================================")
	_tmp_root = OS.get_user_data_dir().path_join("slice_ws1_devgate_tmp")
	DirAccess.make_dir_recursive_absolute(_tmp_root)

	# ---- Control: this editor binary is a debug build, so the developer surfaces exist.
	DevGateT.force_for_tests(DevGateT.FORCE_NONE)
	var ld := _make_launcher("debug")
	await _frames(3)
	var dbg_found: Array[String] = []
	_find_named(ld.menu_node, DEV_NODE_NAMES, dbg_found)
	_gate("DG01", OS.is_debug_build() and "RealmToolsModal" in dbg_found and ld.menu_node.set_realm_tools_open(true),
		"control: a debug build makes Realm Tools and can open it", "found=%s" % str(dbg_found))
	ld.menu_node.set_realm_tools_open(false)
	var vd: LivingValley = await _start_valley(ld)
	var dbg_console := vd != null and await _press_console(ld)
	_gate("DG02", dbg_console, "control: in a debug build the console action opens the dev console")
	await _free_launcher(ld)

	# ---- Release: is_debug_build() forced false.
	DevGateT.force_for_tests(DevGateT.FORCE_OFF)
	var lr := _make_launcher("release")
	await _frames(3)
	var rel_found: Array[String] = []
	_find_named(lr.menu_node, DEV_NODE_NAMES, rel_found)
	var all_found: Array[String] = []
	_find_named(root, DEV_NODE_NAMES, all_found)
	_gate("DG03", rel_found.is_empty() and all_found.is_empty(), "release: no Realm Tools node anywhere in the tree",
		"found=%s" % str(all_found))
	_gate("DG04", not lr.menu_node.set_realm_tools_open(true) and not lr.menu_node.is_realm_tools_open(),
		"release: set_realm_tools_open(true) refuses")
	lr.menu_node.toggle_realm_tools()
	_gate("DG05", not lr.menu_node.realm_tools_open, "release: toggle_realm_tools() stays closed")
	var title_visible_buttons := 0
	for b: Node in lr.menu_node.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and String((b as Button).text).to_lower().contains("realm tools"):
			title_visible_buttons += 1
	_gate("DG06", title_visible_buttons == 0, "release: no visible 'Realm Tools' button text", "count=%d" % title_visible_buttons)

	var codex_link: Button = lr.menu_node.find_child("CodexLinkButton", true, false)
	var codex_ok := codex_link != null and codex_link.is_visible_in_tree()
	if codex_ok:
		codex_link.pressed.emit()
		await _frames(3)
		codex_ok = String(lr.menu_node.get("current_screen")) == "codex" and lr.menu_node.get("codex_screen") != null
		lr.menu_node.show_screen("title")
		await _frames(2)
	_gate("DG11", codex_ok, "release: the title's World Codex link opens the codex")

	var vr: LivingValley = await _start_valley(lr)
	var orch: WorldHudOrchestrator = vr.hud_orchestrator if vr != null else null
	_gate("DG07", orch != null and not orch.allow_dev_console, "release: the valley HUD binds with allow_dev_console = false")
	var rel_console := vr != null and await _press_console(lr)
	_gate("DG08", vr != null and not rel_console, "release: the console action (`) does not open a console")
	_gate("DG09", orch != null and not orch.set_dev_console_open(true) and not orch.is_dev_console_open(),
		"release: set_dev_console_open(true) refuses")
	_gate("DG10", vr != null and not bool(vr.get("_dev_shortcuts")), "release: --dev-shortcuts developer keys are off")
	var hub: PlayerScreensHost = orch.screens_host if orch != null else null
	var hub_codex_ok := false
	if hub != null:
		hub.open_screen(&"journal")
		await _frames(2)
		var hb: Button = hub.find_child("HubCodexButton", true, false)
		if hb != null and hb.is_visible_in_tree():
			hb.pressed.emit()
			await _frames(3)
			hub_codex_ok = orch.is_codex_open()
		orch.close_codex()
	_gate("DG12", hub_codex_ok, "release: the hub window's World Codex button opens the in-world codex")
	await _free_launcher(lr)
	DevGateT.force_for_tests(DevGateT.FORCE_NONE)

	print("==========================================================================")
	print("SLICE_WS1_DEV_GATE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	for f: String in _failures:
		printerr("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)
