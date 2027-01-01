extends RefCounted
## The screen the in-world text-fit tests lay their pages out on (cloud T). A headless root window has no size
## (`root.size = ...` is ignored and its visible rect stays 0x0 or 2x2), and the pages then fall back to the
## 1600x900 design canvas: they were laid out for one screen and measured against another. The valley therefore lives
## in a SubViewport of the size meant, and `canvas_ok` says so again for every page. Pad events enter at the root, as
## the engine's do (PadLayerRouter reads them there), and the SubViewportContainer hands them on.

const Fit := preload("res://polish/text_fit_audit.gd")
const Reach := preload("res://polish/pad_reach_audit.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
## The row being measured (AccessibilityLive.SMALLEST_CANVAS): the player's text size and the canvas its pages stand on.
var TEXT_MAX := 1.75
var CANVAS := Vector2i(AccessibilityLive.smallest_canvas(1.75))
## Before a tag, so a page measured on two rows is two lines ("" on one row).
var row_tag := ""

## The mouse's tests set this before Host.new: the screen stands without its container, which would tell it whether the
## pointer is over it, and headless it never is (nothing was ever under the pointer).
static var for_mouse := false

var tree: SceneTree
var vp: SubViewport
var valley: LivingValley
var passed := 0
var failed := 0
var cut := 0
var pages := {}


func _init(p_tree: SceneTree) -> void:
	tree = p_tree
	vp = SubViewport.new()
	vp.name = "Screen"
	vp.size = CANVAS
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.gui_disable_input = false
	vp.handle_input_locally = true
	if for_mouse:
		vp.process_mode = Node.PROCESS_MODE_PAUSABLE
		tree.root.add_child(vp)
		return
	var frame := SubViewportContainer.new()
	frame.name = "ScreenFrame"
	frame.process_mode = Node.PROCESS_MODE_ALWAYS      # the pause menu stops the tree, not the pad on its way to it
	vp.process_mode = Node.PROCESS_MODE_PAUSABLE
	frame.add_child(vp)
	tree.root.add_child(frame)


func ok(cond: bool, msg: String) -> bool:
	if cond:
		passed += 1
	else:
		failed += 1
	print("  %s: %s" % ["PASS" if cond else "FAIL", msg])
	return cond


func settle(n := 3) -> void:
	for _i in n:
		await tree.physics_frame
		await tree.process_frame


func pad(btn: JoyButton) -> void:
	Reach.push_pad(tree.root, btn)
	await settle(2)


## True when pages on `v` are laid out in, and measured against, a canvas of `want`: its visible rect is that size and
## the UI kit reads the same number (it silently falls back to 1600x900 when the viewport has no real size).
static func canvas_ok(v: Viewport, want: Vector2i) -> bool:
	return v != null and v.get_visible_rect().size.is_equal_approx(Vector2(want)) and Metrics.canvas_size(v).is_equal_approx(Vector2(want))


## The canvas holds, and the check would see it collapse: the root window (the old host of these tests) is no canvas.
func check_canvas() -> void:
	ok(canvas_ok(vp, CANVAS), "TC1 the screen is %s (visible rect %s)" % [str(CANVAS), str(vp.get_visible_rect().size)])
	var root := tree.root
	root.size = CANVAS
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await settle(2)
	ok(DisplayServer.get_name() != "headless" or not canvas_ok(root, CANVAS),
		"TC2 planted fault: the headless root window, told to be %s, is refused as a screen (visible rect %s)" % [str(CANVAS), str(root.get_visible_rect().size)])


## The walked valley with this player's text size at the largest, as Settings leaves it.
func open_valley(tag: String) -> LivingValley:
	var tmp := OS.get_user_data_dir().path_join(tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var prefs := ClientPrefsStore.new(true, "", tmp)
	prefs.set_pref(0, "accessibility.text_size", TEXT_MAX)
	prefs.save_slot(0)
	valley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	valley.valley_seed = 42
	valley.autosave_root = tmp
	valley.prefs_dir = tmp
	valley.enable_autosave = false
	vp.add_child(valley)
	await settle(6)
	# Automated runs do not read the prefs file at boot.
	await set_row(TEXT_MAX, CANVAS)
	return valley


## The player turns the text size to `text` and the pages get a canvas of `canvas`, in the running valley.
func set_row(text: float, canvas: Vector2i) -> void:
	TEXT_MAX = text
	CANVAS = canvas
	vp.size = canvas
	await settle(2)
	if valley != null:
		valley.prefs_store.set_pref(0, "accessibility.text_size", text)
		valley.hud_orchestrator.apply_client_prefs(valley.prefs_store)
		valley.hud.set_text_scale(valley.hud_orchestrator.text_scale)
	await settle(3)
	print("--- text %.2f on %s" % [text, str(canvas)])
	if valley != null:
		var got := [valley.hud_orchestrator.text_scale, valley.hud.text_scale, valley.hud_orchestrator.screens_host.text_scale]
		ok(got.all(func(f: float) -> bool: return is_equal_approx(f, text)), "the game took text size %.2f (HUD orchestrator, HUD, hub: %s)" % [text, str(got)])


## The rows to measure: the limit's own table, or the environment's TEXT_FIT_ROW="1.0 1066x600,1.25 1142x642" to try others.
static func rows() -> Array:
	var out: Array = []
	for one: String in OS.get_environment("TEXT_FIT_ROW").split(",", false):
		var p := one.strip_edges().split(" ", false)
		out.append({"text": float(p[0]), "canvas": Vector2i(int(p[1].get_slice("x", 0)), int(p[1].get_slice("x", 1)))})
	if out.is_empty():
		for r: Dictionary in AccessibilityLive.SMALLEST_CANVAS:
			out.append({"text": float(r["text"]), "canvas": Vector2i(r["canvas"])})
	return out


## Measures one open page: it stands on the real canvas, and no word on it is cut. Returns what it found.
func fit(p_tag: String, page: Control) -> Array:
	var tag := row_tag + p_tag
	await settle(4)
	if page == null or not page.is_visible_in_tree():
		ok(false, "%s: the page opens" % tag)
		return []
	var pv := page.get_viewport()
	if not canvas_ok(pv, CANVAS):
		ok(false, "%s: the page stands on a %s canvas (visible rect %s)" % [tag, str(CANVAS), str(pv.get_visible_rect().size)])
		return []
	var found: Array = Fit.scan(page, Rect2(Vector2.ZERO, Vector2(CANVAS)))
	for f: Dictionary in found:
		print("    CUT %s | %s | %s '%s' need %.0f have %.0f" % [tag, String(f["kind"]), String(f["path"]), String(f["text"]).left(60).replace("\n", " "), float(f["need"]), float(f["have"])])
	cut += found.size()
	pages[tag] = found.size()
	ok(found.is_empty(), "%s: no cut words at text %.2f on %s%s" % [tag, TEXT_MAX, str(CANVAS), (": %d, " % found.size() + Fit.summary(found, page, 2)) if not found.is_empty() else ""])
	return found


func finish(title: String) -> int:
	if valley != null:
		valley.prepare_for_teardown()
		vp.remove_child(valley)
		valley.free()
	await settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	(vp if for_mouse else vp.get_parent()).queue_free()
	await settle(2)
	for t: String in pages:
		print("  COUNT %s = %d" % [t, pages[t]])
	print("%s: passed=%d failed=%d cut=%d" % [title, passed, failed, cut])
	return failed
