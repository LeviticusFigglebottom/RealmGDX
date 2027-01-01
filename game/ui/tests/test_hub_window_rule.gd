extends SceneTree
## The hub window rule: one frame, one position, one size on all tabs but the map, which since 2026-12-23 ("One map") has a
## window of its own, wider for the chart: centred too, and the same each time. Its tabs stand where they stand on the others,
## so that nothing jumps when he turns to the map (planted: they go with the window); all of them and Close are inside it and
## the pad's stick walks to each.
## Opens every page of PlayerScreensHost in turn at four canvas shapes and checks that the window, its header,
## its tab row and the page area keep exactly the same rectangles and the same frame art, that the window is
## centred and leaves the world visible round it, and that the page area alone follows the page.
## Headless: godot --headless --path game --script res://ui/tests/test_hub_window_rule.gd   (exit = failed checks)

const HostT := preload("res://ui/screens/player_screens_host.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")

const SHAPES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(1440, 900)]

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s" % ["PASS" if cond else "FAIL", msg])


func _rect(c: Control) -> Rect2:
	return c.get_global_rect()


func _run() -> void:
	for shape: Vector2i in SHAPES:
		await _check_shape(shape)
	await _check_way_out(false)
	await _check_way_out(true)
	print("HUB_WINDOW_RULE_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


func _check_shape(shape: Vector2i) -> void:
	var vp := SubViewport.new()
	vp.size = shape
	vp.size_2d_override = Vector2i(roundi(900.0 * float(shape.x) / float(shape.y)), 900)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var host: Control = HostT.new()
	host.manage_mouse_mode = false
	host.input_enabled = false
	vp.add_child(host)
	await process_frame
	var win: Control = host.get("_win")
	var first := {}
	var chart := {}
	var same_window := true
	var same_header := true
	var same_tabs := true
	var same_ground := true
	var same_frame := true
	var grounds := {}
	var worst := ""
	for sid: StringName in HostT.SCREEN_ORDER:
		host.open_screen(sid)
		await process_frame
		await process_frame
		var panel: PanelContainer = win.get("panel")
		var now := {
			"window": _rect(panel),
			"header": _rect(win.get("header_row")),
			"tabs": _rect(win.get("tab_row")),
			"ground": _rect(host.get("_page_ground")),
			"frame": panel.get_theme_stylebox(&"panel"),
			"material": String(win.get("realm_material")),
		}
		grounds[String((host.get("_page_ground") as Control).get_meta(&"page_material", ""))] = true
		if sid == &"map":
			chart = now
			continue
		if first.is_empty():
			first = now
			continue
		for key: String in ["window", "header", "tabs", "ground"]:
			if not (now[key] as Rect2).is_equal_approx(first[key]):
				worst = "%s on %s: %s, on %s: %s" % [key, HostT.SCREEN_ORDER[0], str(first[key]), sid, str(now[key])]
				match key:
					"window": same_window = false
					"header": same_header = false
					"tabs": same_tabs = false
					"ground": same_ground = false
		if now["frame"] != first["frame"] or now["material"] != first["material"]:
			same_frame = false
	var tag := "%dx%d" % [shape.x, shape.y]
	_ok(same_window, "%s: the window rectangle is the same on the nine tabs beside the map (%s)%s" % [tag, str(first["window"]), "" if same_window else " -- " + worst])
	_ok(same_header and same_tabs, "%s: the header and the tab row do not move between tabs%s" % [tag, "" if same_header and same_tabs else " -- " + worst])
	_ok(same_ground, "%s: the page area is one rectangle on the nine tabs beside the map (%s)%s" % [tag, str(first["ground"]), "" if same_ground else " -- " + worst])
	_ok(same_frame and String(first["material"]) == HostT.WINDOW_MATERIAL, "%s: one frame art and one window material (%s) on the nine tabs beside the map" % [tag, String(first["material"])])
	# Written things on the vellum leaf, worked goods on the window's iron, and nothing else: council, crime and market
	# wore a flat culture skin until 2026-12-21, the one ground that looked like a form.
	_ok(grounds.size() == 2 and grounds.has("manuscript") and grounds.has("forge_iron"), "%s: the page area follows the page (%s)" % [tag, ", ".join(grounds.keys())])
	var canvas := Metrics.canvas_size(vp)
	var w: Rect2 = first["window"]
	var centred := absf(w.get_center().x - canvas.x * 0.5) <= 1.0 and absf(w.get_center().y - canvas.y * 0.5) <= 1.0
	var share := w.get_area() / (canvas.x * canvas.y)
	_ok(centred, "%s: the window is centred on the canvas (centre %s of %s)" % [tag, str(w.get_center()), str(canvas)])
	_ok(share <= 0.80 and w.size.x <= HostT.WINDOW_MAX_SIZE.x and w.size.y <= HostT.WINDOW_MAX_SIZE.y, "%s: it covers %.0f%% of the canvas, the world shows round it" % [tag, share * 100.0])
	host.open_screen(&"journal")
	await process_frame
	host.open_screen(&"map")
	await process_frame
	await process_frame
	var cw: Rect2 = chart["window"]
	_ok(cw.is_equal_approx(_rect(win.get("panel"))) and chart["frame"] == first["frame"] and chart["material"] == first["material"], "%s: the map's window is the same each time, in the same frame (%s)" % [tag, cw])
	_ok(cw.get_center().distance_to(canvas * 0.5) <= 1.5 and cw.size.x > w.size.x and cw.size.x <= HostT.MAP_MAX_SIZE.x and cw.size.y <= HostT.MAP_MAX_SIZE.y
		and Rect2(Vector2.ZERO, canvas).encloses(cw), "%s: the map's window is centred, wider than the others and on the canvas (%s of %s)" % [tag, cw, canvas])
	_ok((chart["tabs"] as Rect2).is_equal_approx(first["tabs"]), "%s: the tabs do not jump when he turns to the map (%s, on the others %s)" % [tag, chart["tabs"], first["tabs"]])
	win.set("tabs_as", Vector2.ZERO)
	win.call("_layout")
	await process_frame
	await process_frame
	_ok(not _rect(win.get("tab_row")).is_equal_approx(first["tabs"]), "%s: planted: tabs that go with the window jump" % tag)
	win.set("tabs_as", HostT.WINDOW_MAX_SIZE)
	win.call("_layout")
	await process_frame
	await process_frame
	var wanted: Array[Control] = [win.get("close_button")]
	for b: Node in (win.get("tab_row") as Control).get_children():
		if b is Button and (b as Button).is_visible_in_tree():
			wanted.append(b)
	var out := wanted.filter(func(c: Control) -> bool: return not c.is_visible_in_tree() or not cw.encloses(_rect(c)))
	_ok(out.is_empty() and wanted.size() >= 7, "%s: Close and the %d tabs are inside the map's window %s" % [tag, wanted.size() - 1, out])
	host.call("focus_active_page")
	await process_frame
	var at := vp.gui_get_focus_owner()
	var seen := {}
	var ahead: Array[Control] = []
	if at != null:
		ahead.append(at)
	while not ahead.is_empty():
		var c: Control = ahead.pop_back()
		if seen.has(c):
			continue
		seen[c] = true
		for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var next := c.find_valid_focus_neighbor(side)
			if next != null:
				ahead.append(next)
	var lost := wanted.filter(func(c: Control) -> bool: return not seen.has(c) and not (c as Button).disabled)
	_ok(at != null and lost.is_empty(), "%s: the stick walks from the map to Close and to every tab, not to %s" % [tag, lost])
	var scrim: ColorRect = win.get("scrim")
	_ok(scrim != null and scrim.visible and scrim.color.a >= 0.3, "%s: the world behind it is dimmed (scrim alpha %.2f)" % [tag, scrim.color.a if scrim != null else 0.0])
	host.close()
	vp.remove_child(host)
	host.free()
	root.remove_child(vp)
	vp.free()
	await process_frame


## The largest letters in the smallest window: turned to the foot of any page, Close still stands in sight. Planted, as it was, it
## scrolls away with the head (the map's chart takes the wheel, so nothing brought it back).
func _check_way_out(planted: bool) -> void:
	const Win := preload("res://ui/kit/ui_window.gd")
	Win.planted_close_scrolls = planted
	var canvas := Vector2i(AccessibilityLive.smallest_canvas(1.75))
	var vp := SubViewport.new()
	vp.size = canvas
	root.add_child(vp)
	var host: Control = HostT.new()
	host.manage_mouse_mode = false
	host.input_enabled = false
	host.text_scale = 1.75
	vp.add_child(host)
	await process_frame
	var win: Control = host.get("_win")
	win.text_scale = 1.75
	win.call("_apply_theme")
	var gone := PackedStringArray()
	var turned := 0
	for sid: StringName in HostT.SCREEN_ORDER:
		host.open_screen(sid)
		for _i in 4:
			await process_frame
		var box := win.get("column_scroll") as ScrollContainer
		box.scroll_vertical = 100000
		await process_frame
		turned += 1 if box.scroll_vertical > 0 else 0
		var close := win.get("close_button") as Button
		var glass := (win.get("panel") as Control).get_global_rect().intersection(Rect2(Vector2.ZERO, Vector2(canvas)))
		if not close.is_visible_in_tree() or not glass.encloses(close.get_global_rect()):
			gone.append(String(sid))
	if planted:
		_ok(not gone.is_empty(), "planted: with the head inside the scroll Close is gone on %s" % ", ".join(gone))
	else:
		_ok(gone.is_empty() and turned > 0, "%s at 1.75: turned to its foot, every page keeps Close in sight (%d pages turn)%s" % [str(canvas), turned, "" if gone.is_empty() else " -- not on " + ", ".join(gone)])
	Win.planted_close_scrolls = false
	host.close()
	root.remove_child(vp)
	vp.free()
	await process_frame
