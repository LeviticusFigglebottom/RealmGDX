class_name AccessibilityLive
extends RefCounted
## B9 accessibility (cloud T, docs/cloud/t/REACH_B9.md): the Settings options that had no live consumer.
##
## display.ui_scale scales every 2D canvas of the window (HUD, menus, windows, captions) through the Window's
## content_scale_factor; the 3D view is not scaled (stretch mode canvas_items). One window, one factor: with several
## local players on one screen the window takes the LOCAL slot's value.
##
## The scale is limited by the canvas (docs/cloud/t/UI_SCALE.md). The pages are laid out in the window's canvas, and
## the project's stretch (canvas_items, keep_height, 1600x900) makes that canvas 1600x900 divided by the scale in a
## window of ANY size, wider only on a wider screen: at 2.0 it is 800x450 on a 4K screen too. A canvas smaller than
## SMALLEST_CANVAS cuts words, so the scale shown stops there. The player's saved choice is never changed: the
## window remembers whose choice it shows and works the limit out again when it is resized, when the text size
## changes and when the choice does. Settings says so beside the slider (`scale_notice`).

const MIN_SCALE := 0.75
const MAX_SCALE := 2.0
const SCALE_KEY := "display.ui_scale"
const TEXT_KEY := "accessibility.text_size"
const TEXT_LARGEST := 1.75
## The scales on offer are the slider's own steps.
const SCALE_STEP := 0.05

## THE LIMIT, one row per text size, smallest text first: the smallest canvas the pages keep their words on at that
## text size. A text size between two rows uses the larger one's row. Measured 2026-12-22 (UI_SCALE.md): no page of the
## Title side or the world cuts a word on 1066x600 at text 1.0, 1.25, 1.5 or 1.75, so the interface goes to 150%.
## To loosen the limit once the pages fit a smaller canvas: measure with tests/ui/ui_scale_grid.gd, change the row, run
## test_text_fit_largest, test_text_fit_in_world and test_text_fit_world_cards (each walks every row) and
## test_ui_scale_limit.
const SMALLEST_CANVAS: Array[Dictionary] = [
	{"text": 1.0, "canvas": Vector2(1066, 600)},
	{"text": 1.25, "canvas": Vector2(1066, 600)},      # the sizes between are rows of their own, so the suites walk them:
	{"text": 1.5, "canvas": Vector2(1066, 600)},       # a page changes its shape at some of them
	{"text": 1.75, "canvas": Vector2(1066, 600)},
]
## The table in force. Only a test puts another one here (to prove the limit follows the text size).
static var table: Array[Dictionary] = SMALLEST_CANVAS

const _META := &"accessibility_ui_scale"


## Shows `display.ui_scale` of `slot` on the window that holds `node`, as far as the canvas allows, and keeps it so
## when the window is resized. Returns the factor set (1.0 without prefs).
static func apply_ui_scale(node: Node, prefs: ClientPrefsStore, slot: int) -> float:
	var w := _window_of(node)
	if w == null:
		return wanted_scale(prefs, slot)
	if not w.has_meta(_META):
		w.size_changed.connect(func() -> void: AccessibilityLive._refit(w))
	w.set_meta(_META, {"prefs": prefs, "slot": slot})
	return _refit(w)


static func _refit(w: Window) -> float:
	var rec: Dictionary = w.get_meta(_META, {})
	if rec.is_empty():
		return w.content_scale_factor
	var prefs := rec.get("prefs") as ClientPrefsStore
	var slot := int(rec.get("slot", 0))
	var f := shown_scale(wanted_scale(prefs, slot), room_at_one(w), text_size(prefs, slot))
	_set_factor(w, f)
	return f


## Sets the factor outright (tests, teardown) and forgets whose choice the window showed, until apply_ui_scale.
static func set_window_scale(node: Node, factor: float) -> void:
	var w := _window_of(node)
	if w != null:
		w.set_meta(_META, {})
		_set_factor(w, factor)


static func _set_factor(w: Window, factor: float) -> void:
	if not is_equal_approx(w.content_scale_factor, factor):
		w.content_scale_factor = factor


static func window_scale(node: Node) -> float:
	var w := _window_of(node)
	return w.content_scale_factor if w != null else 1.0


static func _window_of(node: Node) -> Window:
	return node.get_window() if node != null and node.is_inside_tree() else null


## The scale the player chose (saved, never changed by the limit).
static func wanted_scale(prefs: ClientPrefsStore, slot: int) -> float:
	return clampf(_number(prefs, slot, SCALE_KEY, 1.0), MIN_SCALE, MAX_SCALE)


static func text_size(prefs: ClientPrefsStore, slot: int) -> float:
	return _number(prefs, slot, TEXT_KEY, 1.0)


static func _number(prefs: ClientPrefsStore, slot: int, key: String, fallback: float) -> float:
	if prefs == null or not prefs.has_pref(key):
		return fallback
	var v: Variant = prefs.get_pref(slot, key)
	return float(v) if (v is float or v is int) and not (v is bool) else fallback


## The canvas the window gives at scale 1.0, measured from the window itself (whatever its stretch is).
static func room_at_one(w: Window) -> Vector2:
	if w.size.x <= 0 or w.size.y <= 0:
		return Vector2(w.content_scale_size)       # a headless root has no size of its own; the stretch base is its canvas
	return w.get_visible_rect().size * w.content_scale_factor


static func smallest_canvas(text: float) -> Vector2:
	for row: Dictionary in table:
		if text <= float(row["text"]) + 0.001:
			return row["canvas"]
	return table[-1]["canvas"]


## The largest scale at which no page cuts a word, in the slider's steps; never above MAX_SCALE.
static func largest_scale(room: Vector2, text: float) -> float:
	var need := smallest_canvas(text)
	if room.x <= 0.0 or room.y <= 0.0:
		return MAX_SCALE
	# Half a unit of slack: the engine rounds the canvas to whole units.
	var f := minf((room.x + 0.5) / need.x, (room.y + 0.5) / need.y)
	return clampf(floorf(f / SCALE_STEP + 0.001) * SCALE_STEP, MIN_SCALE, MAX_SCALE)


static func shown_scale(wanted: float, room: Vector2, text: float) -> float:
	return minf(wanted, largest_scale(room, text))


## The words beside the slider while the choice is limited ("" when it is shown as chosen). Only what is true here:
## smaller text is offered when it really allows more, a larger window when there is a larger one to have.
static func scale_notice(node: Node, prefs: ClientPrefsStore, slot: int) -> String:
	var w := _window_of(node)
	if w == null or prefs == null:
		return ""
	var room := room_at_one(w)
	var text := text_size(prefs, slot)
	var wanted := wanted_scale(prefs, slot)
	var shown := shown_scale(wanted, room, text)
	if shown >= wanted - 0.001:
		return ""
	var out := "Shown at %s: at %s some words would not fit on the screen. Your choice is kept." % [_pct(shown), _pct(wanted)]
	for i in range(table.size() - 1, -1, -1):
		var row_text := float(table[i]["text"])
		var there := shown_scale(wanted, room, row_text)
		if row_text < text - 0.001 and there > shown + 0.001:
			out += " With Text Size at %s it can be shown at %s." % [_pct(row_text), _pct(there)]
			break
	if text < TEXT_LARGEST - 0.001:
		out += " For larger words, turn up Text Size: every page keeps its words up to %s." % _pct(TEXT_LARGEST)
	if w.mode == Window.MODE_WINDOWED or w.mode == Window.MODE_MAXIMIZED:
		out += " A larger window makes everything in it bigger."
	return out


static func _pct(f: float) -> String:
	return "%d%%" % roundi(f * 100.0)
