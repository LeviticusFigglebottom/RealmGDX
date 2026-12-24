extends "res://tests/ui/test_text_fit_in_world.gd"
## A measuring tool, not a test (docs/cloud/t/UI_SCALE.md): the pages test_text_fit_in_world walks (the hub's ten pages and
## their own tabs, the pause menu, the Chronicle Book, the Worldline), on the same screen (TextFitHost) with the same audit, at
## text sizes and canvases that are not in the limit's table. It backs AccessibilityLive.SMALLEST_CANVAS; run it before
## loosening a row. Exit 0 whatever it finds; read the "TOTAL" lines.
##   TEXT_FIT_ROW="1.0 1066x600,1.25 1142x642" godot --headless --path game --script res://tests/ui/ui_scale_grid.gd
## Without TEXT_FIT_ROW it measures GRID. The world's own windows: the same variable with test_text_fit_world_cards; the
## Title side: with test_text_fit_largest.

const GRID := "1.0 1280x720,1.0 1142x642,1.0 1066x600,1.0 1000x562,1.25 1280x720,1.25 1142x642,1.25 1066x600,1.25 1000x562,1.5 1280x720,1.5 1142x642,1.5 1066x600,1.5 1000x562,1.75 1280x720,1.75 1142x642,1.75 1066x600,1.75 1000x562"


func _run() -> void:
	if OS.get_environment("TEXT_FIT_ROW") == "":
		OS.set_environment("TEXT_FIT_ROW", GRID)
	OS.set_environment("TEXT_FIT_QUICK", "1")
	h = Host.new(self)
	await h.check_canvas()
	await h.open_valley("ui_scale_grid")
	var totals: PackedStringArray = []
	for row: Dictionary in Host.rows():
		await h.set_row(float(row["text"]), row["canvas"])
		h.row_tag = "%.2f %dx%d " % [h.TEXT_MAX, h.CANVAS.x, h.CANVAS.y]
		var before := h.cut
		h.pages.clear()
		await _walk()
		var by: PackedStringArray = []
		for t: String in h.pages:
			if int(h.pages[t]) > 0:
				by.append("%s=%d" % [t.trim_prefix(h.row_tag), h.pages[t]])
		totals.append("TOTAL text %.2f canvas %s cut %d (%s)" % [h.TEXT_MAX, str(h.CANVAS), h.cut - before, ", ".join(by)])
		print(totals[-1])
	h.pages.clear()
	await h.finish("UI_SCALE_GRID")
	print("\n".join(totals))
	quit(0)
