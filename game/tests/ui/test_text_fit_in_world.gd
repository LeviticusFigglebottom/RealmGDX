extends SceneTree
## Controls words (cloud T): larger text without cut words, the in-world pages (docs/cloud/t/CONTROLS_WORDS.md). The
## player's prefs say text 1.75 and UI scale 2.0; the window is 2560x1440, so the canvas is 1280x720. In the real
## LivingValley, pad events only:
##
##   TW1  the pause menu (Start): no cut words
##   TW2  the hub (Back), every tab stepped with RB: no more cut words than BASELINE (a ratchet, see below)
##   TW3  the Chronicle Book (Back then X) and the Worldline (Back then Y): the same
## The audit itself carries its planted faults in test_text_fit_largest (TF3).
##   godot --headless --path game --script res://tests/ui/test_text_fit_in_world.gd   (exit = failures)

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const Reach := preload("res://polish/pad_reach_audit.gd")
const Fit := preload("res://polish/text_fit_audit.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const TEXT_MAX := 1.75
const CANVAS := Vector2i(1280, 720)

## Measured cut words per in-world page at text 1.75 on 1280x720 when this test was written (cloud T words). These
## pages belong to the hub lanes; most cuts come from one row each that is wider than the window (a page's own tab
## row: journal, character, companions, council, crime, chronicle; crafting's categories; the map's zoom row), which
## pushes the window's Close past the edge. The list in docs/cloud/t/CONTROLS_WORDS.md section 3 names them. A ratchet:
## a page may only lose cuts (lower its number here when it does); a new cut, or a page not listed, fails.
const BASELINE := {
	"TW1 pause menu": 0, "TW2 hub / inventory": 5, "TW2 hub / map": 5, "TW2 hub / market": 2, "TW2 hub / crafting": 6,
	"TW2 hub / chronicle": 11, "TW2 hub / character": 2, "TW2 hub / companions": 2, "TW2 hub / council": 2,
	"TW2 hub / crime": 2, "TW2 hub / journal": 7, "TW3 Chronicle Book": 21, "TW3 Worldline": 1,
}

var _passed := 0
var _failed := 0
var _cut := 0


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


func _fit(tag: String, page: Control) -> void:
	await _settle(2)
	if page == null:
		_ok(false, "%s: the page opens" % tag)
		return
	var found := Fit.scan(page, Rect2(Vector2.ZERO, Vector2(CANVAS)))
	for f: Dictionary in found:
		print("    CUT %s | %s | %s '%s' need %.0f have %.0f" % [tag, String(f["kind"]), String(f["path"]), String(f["text"]).left(60).replace("\n", " "), float(f["need"]), float(f["have"])])
	_cut += found.size()
	var allowed := int(BASELINE.get(tag, 0))
	if found.size() < allowed:
		print("  INFO %s: %d cut, baseline %d: lower BASELINE to lock it in" % [tag, found.size(), allowed])
	_ok(found.size() <= allowed, "%s: cut words at text %.2fx on %s within the measured baseline (%d of %d)%s" % [tag, TEXT_MAX, str(CANVAS), found.size(), allowed,
		(" " + Fit.summary(found, page, 3)) if found.size() > allowed else ""])


func _run() -> void:
	print("=== test_text_fit_in_world ===")
	root.size = CANVAS
	await _settle(2)
	var tmp := OS.get_user_data_dir().path_join("words_text_fit_world")
	DirAccess.make_dir_recursive_absolute(tmp)
	var prefs := ClientPrefsStore.new(true, "", tmp)
	prefs.set_pref(0, "accessibility.text_size", TEXT_MAX)
	prefs.save_slot(0)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(6)
	# The player's text size, as the Settings slider leaves it (automated runs do not read the prefs file at boot).
	lv.prefs_store.set_pref(0, "accessibility.text_size", TEXT_MAX)
	lv.hud_orchestrator.apply_client_prefs(lv.prefs_store)
	lv.hud.set_text_scale(lv.hud_orchestrator.text_scale)
	await _settle(3)
	print("  INFO text scale: hub %.2f, hud %.2f" % [float(lv.hud_orchestrator.text_scale), float(lv.hud.text_scale)])

	await _pad(JOY_BUTTON_START)
	await _fit("TW1 pause menu", lv.pause_menu.get("_main_view") as Control)
	await _pad(JOY_BUTTON_B)

	var host := lv.hud_orchestrator.screens_host
	await _pad(JOY_BUTTON_BACK)
	var order: Array[StringName] = host.get_tab_order()
	var seen := {}
	for _i in order.size() + 1:
		var sid := host.active_screen_id()
		if seen.has(sid):
			break
		seen[sid] = true
		await _fit("TW2 hub / %s" % sid, host.get("_win") as Control)
		await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	await _pad(JOY_BUTTON_B)

	await _pad(JOY_BUTTON_BACK)
	await _pad(JOY_BUTTON_X)
	var hud := lv.hud
	if hud._book_modal != null and hud._book_modal.visible:
		await _fit("TW3 Chronicle Book", hud._book_modal)
	await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_BACK)
	await _pad(JOY_BUTTON_Y)
	await _settle(2)
	if hud._ledger_modal != null and hud._ledger_modal.visible:
		await _fit("TW3 Worldline", hud._ledger_modal)
	await _pad(JOY_BUTTON_B)

	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(2)
	print("TEXT_FIT_IN_WORLD_SUMMARY: passed=%d failed=%d cut=%d" % [_passed, _failed, _cut])
	quit(_failed)
