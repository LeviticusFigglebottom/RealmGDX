extends SceneTree
## B9 full gamepad reach, the in-world screens (docs/cloud/t/REACH_B9.md), in the real LivingValley, pad events only:
##
##   W1  the pause menu (Start): every button reached by the d-pad from where focus lands; B closes it
##   W2  the hub (Back / View): every tab page, stepped with RB (inventory, map, journal, market, crafting, character,
##       companions, council, crime, chronicle ...), every control on it reached by the d-pad (or right stick then
##       d-pad on long pages), every slider and option list steps on the d-pad; B closes it
##   W3  the Chronicle Book (Back then X) and the Worldline (Back then Y): reached and closed by the pad
## The title-side screens and the Realm Ledger are walked by test_pad_reach_all_screens; focus details per page are
## gated by test_pad_pages. Planted faults for the audit itself live in test_pad_reach_all_screens (P4).
## Headless: godot --headless --path game --script res://tests/ui/test_pad_reach_in_world.gd   (exit = failures)

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const Reach := preload("res://polish/pad_reach_audit.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const EXEMPT := {"Close": "B closes the window"}
const LeakAudit := preload("res://polish/l10n_leak_audit.gd")

var _passed := 0
var _failed := 0
## B9 localisation: every screen walked here is also read for string-table key leaks.
var _leaks: Object = null
var _leak_hits: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % msg)
	else:
		_failed += 1
		print("  FAIL: %s" % msg)


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _pad(btn: JoyButton) -> void:
	Reach.push_pad(root, btn)
	await _settle(2)


func _audit(tag: String, screen: Control, walk_root: Control = null) -> void:
	await _settle(2)
	if _leaks == null:
		_leaks = LeakAudit.new(UiPanelModel.shared_strings())
	_leak_hits.append_array(_leaks.scan_tree(screen, tag))
	var r: Dictionary = await Reach.reach(screen, root, EXEMPT, walk_root)
	var un: Array = r["unreachable"]
	var stuck: Array = r["stuck"]
	_ok(r["start"] != null and un.is_empty() and stuck.is_empty() and (r["interactive"] as Array).size() > 0,
		"%s: %d controls, all reached by the pad (%d reached; exempt: %s)%s%s" % [tag, (r["interactive"] as Array).size(),
			(r["reached"] as Array).size(), ", ".join(r["exempted"]),
			(" UNREACHABLE: " + Reach.names(un, screen)) if not un.is_empty() else "",
			(" STUCK: " + Reach.names(stuck, screen)) if not stuck.is_empty() else ""])


func _run() -> void:
	print("=== test_pad_reach_in_world ===")
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var tmp := OS.get_user_data_dir().path_join("b9_pad_in_world")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(6)

	# W1 pause menu
	await _pad(JOY_BUTTON_START)
	_ok(lv.pause_menu.visible, "W1 Start opens the pause menu")
	await _audit("W1 pause menu", lv.pause_menu.get("_main_view") as Control)
	await _pad(JOY_BUTTON_B)
	_ok(not lv.pause_menu.visible, "W1 B closes the pause menu")

	# W2 hub tabs
	var host := lv.hud_orchestrator.screens_host
	await _pad(JOY_BUTTON_BACK)
	_ok(host.is_open(), "W2 Back opens the hub")
	var order: Array[StringName] = host.get_tab_order()
	var seen := {}
	for _i in order.size() + 1:
		var sid := host.active_screen_id()
		if seen.has(sid):
			break
		seen[sid] = true
		var scr := host.active_screen()
		if scr != null:
			await _audit("W2 hub / %s" % sid, scr, host.get("_win") as Control)
		await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	_ok(seen.size() >= 4, "W2 RB visits the hub's tabs (%s of %s)" % [str(seen.keys()), str(order)])
	await _pad(JOY_BUTTON_B)
	_ok(not host.is_open(), "W2 B closes the hub")

	# W3 Chronicle Book and Worldline
	await _pad(JOY_BUTTON_BACK)
	await _pad(JOY_BUTTON_X)
	var hud := lv.hud
	var book_open: bool = hud._book_modal != null and hud._book_modal.visible
	_ok(book_open, "W3 Back then X opens the Chronicle Book")
	if book_open:
		await _audit("W3 Chronicle Book", hud._book_modal)
	await _pad(JOY_BUTTON_B)
	_ok(not (hud._book_modal != null and hud._book_modal.visible), "W3 B closes the Chronicle Book")
	await _pad(JOY_BUTTON_BACK)
	await _pad(JOY_BUTTON_Y)
	await _settle(2)
	_ok(hud._ledger_modal != null and hud._ledger_modal.visible, "W3 Back then Y opens the Worldline")
	await _pad(JOY_BUTTON_B)
	await _settle(2)
	_ok(not hud._ledger_modal.visible and not host.is_open(), "W3 B closes the Worldline")

	_ok(_leak_hits.is_empty(), "L every in-world screen above shows no string-table key ([missing:] or bare key) (%s)" % LeakAudit.summary(_leak_hits))
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(2)
	print("PAD_REACH_IN_WORLD_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)
