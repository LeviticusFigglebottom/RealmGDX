extends SceneTree
## The hub in a low window at a large text (914 x 514, 1.75): what one opens the book for is on the first screen (lead, 30 December).
##   LW1  title, links and tabs fold to one line, the way out at its end; planted: they stand one above the other
##   LW2  the chart has at least half of the page that is seen, its buttons under it; planted: the buttons stand first
##   LW3  the journal's goal line is seen when it opens
##   LW4  everything in the head and on the page is reached by the pad
##   LW5  in a window of the usual height nothing folds, and going from one to the other and back leaves the head as it was
##   godot --headless --path game --script res://tests/ui/test_low_window.gd   (exit = failures)

const Host := preload("res://tests/ui/text_fit_host.gd")
const UiWindowT := preload("res://ui/kit/ui_window.gd")
const MapT := preload("res://ui/screens/map_screen.gd")
const LOW := Vector2i(914, 514)

var h: Host


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _open(sid: StringName, text: float, canvas: Vector2i) -> Control:
	await h.set_row(text, canvas)
	var host := h.valley.hud_orchestrator.screens_host
	host.close()
	await h.settle(3)
	host.open_screen(sid)
	await h.settle(20)
	return host.get_screen(sid)


## How much of `c` is seen, in page coordinates, with every box that clips it.
func _seen(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var up := c.get_parent()
	while up is Control:
		if (up as Control).clip_contents or up is ScrollContainer:
			r = r.intersection((up as Control).get_global_rect())
		up = up.get_parent()
	return r


func _run() -> void:
	h = Host.new(self)
	await h.check_canvas()
	await h.open_valley("low_window")
	var host := h.valley.hud_orchestrator.screens_host
	var win: UiWindowT = host.get("_win")
	var page: Control = host.get("_page_scroll")

	for planted: bool in [true, false]:
		UiWindowT.planted_no_fold = planted
		MapT.planted_buttons_first = planted
		var map := await _open(&"map", 1.75, LOW)
		var ground: Control = host.get("_page_ground")
		var top := ground.get_global_rect().position.y - win.panel.get_global_rect().position.y
		print("  INFO window %s, tabs %s, links %s, close %s, page %s, in it %s" % [win.panel.get_global_rect(), win.tab_row.get_global_rect(), win.header_extra.get_global_rect(), win.close_button.get_global_rect(), ground.get_global_rect(), page.get_global_rect()])
		print("  INFO tabs' heights %s" % [win.tab_row.get_children().filter(func(c: Node) -> bool: return (c as Control).visible).map(func(c: Node) -> Array: return [String(c.name), (c as Control).size])])
		var line: bool = win.close_button.get_global_rect().get_center().y < win.tab_row.get_global_rect().end.y and win.close_button.get_global_rect().get_center().y > win.tab_row.get_global_rect().position.y
		h.ok((top < 110.0 and line and not win.header_row.visible) != planted, "LW1 %s: the page begins %.0f below the window's edge, the way out %s" % ["planted, one above the other" if planted else "one line", top, "on the tabs' line" if line else "not on the tabs' line"])
		var seen := _seen(map.get("_map_canvas"))
		var of := _seen(page)
		h.ok((seen.size.y >= of.size.y * 0.5 - 1.0) != planted, "LW2 %s: %.0f of the chart in %.0f of page" % ["planted, the buttons first" if planted else "the chart", seen.size.y, of.size.y])
		if not planted:
			var r: Dictionary = await Host.Reach.reach(win, h.vp, {}, win)
			h.ok((r["unreachable"] as Array).is_empty(), "LW4 the map by the pad, %d of it: %s" % [(r["interactive"] as Array).size(), r["unreachable_names"]])
			await h.fit("LW4 map", win)
	var j := await _open(&"journal", 1.75, LOW)
	var aim := j.find_child("AimLine", true, false) as Control
	h.ok(aim != null and _seen(aim).size.y >= 20.0, "LW3 the goal's line is seen: %s" % [_seen(aim) if aim != null else null])
	await h.fit("LW4 journal", win)

	await _open(&"journal", 1.0, Vector2i(1280, 720))
	h.ok(win.header_row.visible and win.header_row.is_ancestor_of(win.close_button) and win.header_row.is_ancestor_of(win.header_extra) and not win.folded, "LW5 in the usual window title, links and way out are where they were")
	var before := [win.close_button.get_global_rect(), win.header_extra.get_global_rect(), win.tab_row.get_global_rect()]
	await _open(&"journal", 1.75, LOW)
	h.ok(win.folded, "LW5 low again, folded again")
	await _open(&"journal", 1.0, Vector2i(1280, 720))
	h.ok(before == [win.close_button.get_global_rect(), win.header_extra.get_global_rect(), win.tab_row.get_global_rect()], "LW5 and back, the same to the pixel: %s" % [before])
	quit(await h.finish("LOW_WINDOW"))
