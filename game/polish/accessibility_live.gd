class_name AccessibilityLive
extends RefCounted
## B9 accessibility (cloud T, docs/cloud/t/REACH_B9.md): the Settings options that had no live consumer.
##
## display.ui_scale was on the Settings page (Display tab, Title and pause menu), saved per player, and read by
## nobody: moving it changed nothing. It now scales every 2D canvas of the window (HUD, menus, windows, captions)
## through the root Window's content_scale_factor; the 3D view is not scaled (stretch mode canvas_items).
## One window, one factor: with several local players on one screen the window takes the LOCAL slot's value.

const MIN_SCALE := 0.75
const MAX_SCALE := 2.0


## Applies `display.ui_scale` of `slot` to the window that holds `node`. Returns the factor set (1.0 without prefs).
static func apply_ui_scale(node: Node, prefs: ClientPrefsStore, slot: int) -> float:
	var f := 1.0
	if prefs != null and prefs.has_pref("display.ui_scale"):
		var v: Variant = prefs.get_pref(slot, "display.ui_scale")
		if (v is float or v is int) and not (v is bool):
			f = clampf(float(v), MIN_SCALE, MAX_SCALE)
	set_window_scale(node, f)
	return f


static func set_window_scale(node: Node, factor: float) -> void:
	if node == null or not node.is_inside_tree():
		return
	var w := node.get_tree().root
	if w != null and not is_equal_approx(w.content_scale_factor, factor):
		w.content_scale_factor = factor


static func window_scale(node: Node) -> float:
	if node == null or not node.is_inside_tree():
		return 1.0
	return node.get_tree().root.content_scale_factor
