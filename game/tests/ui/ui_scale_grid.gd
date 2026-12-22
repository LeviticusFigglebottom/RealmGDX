extends SceneTree
## A measuring tool, not a test (docs/cloud/t/UI_SCALE.md): the in-world pages of the real LivingValley at every text
## size and interface scale, words counted by TextFitAudit. It backs the limit table AccessibilityLive.SMALLEST_CANVAS;
## run it before loosening a row. The valley lives in a Window node with a size of its own, because a headless root
## has none (a page measured under the root is laid out in a 2x2 canvas).
##   godot --headless --path game --script res://tests/ui/ui_scale_grid.gd      (~10 min; reads "TOTAL" lines)

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const Reach := preload("res://polish/pad_reach_audit.gd")
const Fit := preload("res://polish/text_fit_audit.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const TEXTS: Array[float] = [1.0, 1.25, 1.5, 1.75]
const SCALES: Array[float] = [1.0, 1.25, 1.3, 1.4, 1.5, 1.6, 1.75, 2.0]

var w: Window = null
var _cut := 0
var _by_page: PackedStringArray = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _fit(tag: String, page: Control) -> void:
	await _settle(2)
	if page == null:
		_by_page.append("%s=?" % tag)
		return
	var found := Fit.scan(page, Rect2(Vector2.ZERO, w.get_visible_rect().size))
	for f: Dictionary in found:
		print("    CUT %s | %s | %s '%s' need %.0f have %.0f" % [tag, String(f["kind"]), String(f["path"]), String(f["text"]).left(60).replace("\n", " "), float(f["need"]), float(f["have"])])
	_cut += found.size()
	_by_page.append("%s=%d" % [tag, found.size()])


func _run() -> void:
	root.gui_embed_subwindows = true
	w = Window.new()
	w.size = Vector2i(1600, 900)
	root.add_child(w)
	var tmp := OS.get_user_data_dir().path_join("ui_scale_grid")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	w.add_child(lv)
	await _settle(6)
	AccessibilityLive.set_window_scale(lv, 1.0)      # the canvas under test is set here, not by the limit
	for text: float in TEXTS:
		lv.prefs_store.set_pref(0, "accessibility.text_size", text)
		lv.hud_orchestrator.apply_client_prefs(lv.prefs_store)
		lv.hud.set_text_scale(lv.hud_orchestrator.text_scale)
		for scale: float in SCALES:
			w.size = Vector2i(int(1600.0 / scale), int(900.0 / scale))
			await _settle(4)
			_cut = 0
			_by_page.clear()
			Reach.push_pad(w, JOY_BUTTON_START)
			await _settle(2)
			await _fit("pause", lv.pause_menu.get("_main_view") as Control)
			Reach.push_pad(w, JOY_BUTTON_B)
			await _settle(2)
			for sid: StringName in lv.hud_orchestrator.screens_host.get_tab_order():
				lv.hud_orchestrator.open_screen(sid)
				await _fit(String(sid), lv.hud_orchestrator.screens_host.get("_win") as Control)
			lv.hud_orchestrator.close_screens()
			await _settle(2)
			lv.action_toggle_book()
			await _fit("book", lv.hud._book_modal)
			lv.action_toggle_book()
			lv.action_toggle_worldline_ledger()
			await _fit("worldline", lv.hud._ledger_modal)
			lv.action_toggle_worldline_ledger()
			await _settle(2)
			print("TOTAL text %.2f scale %.2f canvas %s cut %d (%s)" % [text, scale, str(w.get_visible_rect().size), _cut, ", ".join(_by_page)])
	lv.prepare_for_teardown()
	w.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	quit(0)
