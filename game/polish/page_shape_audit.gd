extends RefCounted
## The shape of an open page on a screen (docs/cloud/t/SCREENS.md, slice row 15: every page at 16:9 and 21:9). Words
## are measured by TextFitAudit and the pad by PadReachAudit; this one asks where the window stands and how it reads:
##
##   edge    the window comes nearer to an edge of the canvas than the safe margin (UiMetrics.SAFE)
##   aside   on a canvas wider than 16:9 the window leaves the middle frame the HUD keeps to (UiMetrics.hud_frame), so
##           a player on a 21:9 screen has to look away from the middle to read it
##   thin    the window is a strip: more than TALL times as high as it is wide
##   long    running text whose lines hold more letters than LINE_MAX: the eye loses the next line
##
## scan(window, rect, canvas) returns [{kind, what, need, have}], [] when the page stands well.

const Metrics := preload("res://ui/kit/ui_metrics.gd")
const TOL := 1.5
const TALL := 2.4
const LINE_MAX := 120.0


static func scan(window: Control, rect: Rect2, canvas: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var safe := Metrics.safe_rect(canvas)
	if not safe.grow(TOL).encloses(rect):
		out.append({"kind": "edge", "what": str(rect), "need": Metrics.SAFE, "have": 0.0})
	var mid := Metrics.hud_frame(canvas)
	if rect.position.x < mid.position.x - TOL or rect.end.x > mid.end.x + TOL:
		out.append({"kind": "aside", "what": str(rect), "need": mid.end.x, "have": rect.end.x})
	if rect.size.y > rect.size.x * TALL:
		out.append({"kind": "thin", "what": str(rect), "need": rect.size.y / TALL, "have": rect.size.x})
	if window != null:
		_lines(window, out)
	return out


static func _lines(root: Node, out: Array[Dictionary]) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem and not (n as CanvasItem).visible:
			continue
		stack.append_array(n.get_children(true))
		var words := ""
		var rows := 0
		if n is Label and (n as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
			words = (n as Label).text
			rows = (n as Label).get_line_count()
		elif n is RichTextLabel:
			words = (n as RichTextLabel).get_parsed_text()
			rows = (n as RichTextLabel).get_line_count()
		# A paragraph of three lines and more; the last line is short, so it is left out of the mean.
		if rows < 3 or words.contains("\n"):
			continue
		var per := float(words.length()) / (float(rows) - 0.5)
		if per > LINE_MAX:
			out.append({"kind": "long", "what": "%s '%s'" % [n.name, words.left(40)], "need": LINE_MAX, "have": per})


static func summary(found: Array) -> String:
	var parts: PackedStringArray = []
	for f: Dictionary in found.slice(0, 4):
		parts.append("%s %s (%.0f, %.0f)" % [f["kind"], f["what"], float(f["need"]), float(f["have"])])
	return "; ".join(parts)
