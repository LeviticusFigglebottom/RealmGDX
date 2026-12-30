extends Container
## A row of buttons and labels that never cuts their words (docs/cloud/t/CONTROLS_WORDS.md section 3). While every word
## fits, it lays its children out exactly as an HBoxContainer does (same shares, same separation), so a page at text 1.0
## looks as it did. When the words need more room than the window has (larger text, a longer language) the row goes on
## on a second line, evenly filled, instead of cutting a word or pushing the window past the screen.
##
##     var tab_row := WordRow.new()
##     tab_row.separation = 6
##
## A child's words are measured in its own font, whatever its clip flags say. A WordRow may stand in a WordRow: it
## keeps its children together until they need more than a line of their own. Children keep tree order, so focus
## moves along a line and from line to line as it does along any row.

const LayoutGuard := preload("res://ui/kit/layout_guard.gd")
const STYLES: Array[StringName] = [&"normal", &"hover", &"focus", &"pressed", &"disabled"]

## A wrapping label stands beside its neighbours while it needs no more lines than this there; else it gets a line of
## its own.
const WRAP_LINES := 3.0
## A button beside a label of several lines keeps its own height once theirs is so many times as great (a button of three lines' height
## with one word on it, at 914 x 514 and the largest text).
const STRETCH := 1.6
static var planted_stretch := false      # tests: it is drawn as high as the line

## Between two children of a line, and between lines (-1: the same).
var separation := 4:
	set(v):
		separation = v
		update_minimum_size()
		queue_sort()
var line_separation := -1:
	set(v):
		line_separation = v
		update_minimum_size()
		queue_sort()

var _height := 0.0
var _lines := 1


## How many lines the row stands on now.
func line_count() -> int:
	return _lines


## True for a sentence that may take more than one line: it asks the row for a share, not for its whole length. A button
## may too, when it wraps and its page says so (meta wraps_in_row, with WholeWords.keep): a long deed on a narrow page.
static func _wraps(c: Control) -> bool:
	if c is Button:
		return (c as Button).autowrap_mode != TextServer.AUTOWRAP_OFF and c.has_meta(&"wraps_in_row")
	return c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF


## The width at which every word of `c` stands on one line (never less than the control's own minimum).
static func words_px(c: Control) -> float:
	if c.has_method(&"row_words_px"):
		return float(c.call(&"row_words_px"))
	var least := c.get_combined_minimum_size().x
	if c is LineEdit and (c as LineEdit).placeholder_text != "":       # a field's hint is words too
		var fsb := c.get_theme_stylebox(&"normal")
		var hint := c.get_theme_font(&"font").get_string_size((c as LineEdit).placeholder_text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size(&"font_size")).x
		return maxf(least, ceilf(hint + (fsb.get_minimum_size().x if fsb != null else 0.0)) + 1.0)
	if not (c is Button or c is Label):
		return least
	var text := String(c.get(&"text"))
	if c is Label and (c as Label).uppercase:
		text = text.to_upper()
	var font := c.get_theme_font(&"font")
	if text == "" or font == null:
		return least
	var fs := c.get_theme_font_size(&"font_size")
	var w := 0.0
	for line: String in text.split("\n"):
		w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var pad := 0.0
	if c is Button:
		for st: StringName in STYLES:
			var sb := c.get_theme_stylebox(st)
			if sb != null:
				pad = maxf(pad, sb.get_minimum_size().x)
		var icon := (c as Button).icon
		if icon != null and not (c as Button).expand_icon:
			pad += float(icon.get_width() + c.get_theme_constant(&"h_separation"))
	else:
		var sb_l := c.get_theme_stylebox(&"normal")
		pad = sb_l.get_minimum_size().x if sb_l != null else 0.0
	return maxf(least, ceilf(w + pad))


## All of this row's words on one line (what a row around it asks).
func row_words_px() -> float:
	var kids := _kids()
	var w := float(separation) * maxf(0.0, kids.size() - 1.0)
	for c: Control in kids:
		w += words_px(c)
	return maxf(w, custom_minimum_size.x)


func _kids() -> Array[Control]:
	var out: Array[Control] = []
	for n in get_children():
		var c := n as Control
		if c != null and c.visible and not c.top_level:
			out.append(c)
	return out


func _get_minimum_size() -> Vector2:
	var w := 0.0
	for c: Control in _kids():
		w = maxf(w, c.get_combined_minimum_size().x if c.has_method(&"row_words_px") or _wraps(c) else words_px(c))
	if _height <= 0.0:
		for c: Control in _kids():
			_height = maxf(_height, c.get_combined_minimum_size().y)
	return Vector2(w, _height)


## The widths an HBoxContainer of `room` gives children that need at least `least` (its own stretch rule).
func _shares(kids: Array[Control], least: PackedFloat32Array, room: float) -> PackedFloat32Array:
	var out := least.duplicate()
	var free := room - float(separation) * maxf(0.0, kids.size() - 1.0)
	var ratio := 0.0
	var grows: Array[int] = []
	for i in kids.size():
		if kids[i].size_flags_horizontal & Control.SIZE_EXPAND:
			grows.append(i)
			ratio += kids[i].size_flags_stretch_ratio
		else:
			free -= least[i]
	var again := true
	while again and ratio > 0.0:
		again = false
		for i: int in grows:
			if free * kids[i].size_flags_stretch_ratio / ratio < least[i]:
				free -= least[i]
				ratio -= kids[i].size_flags_stretch_ratio
				grows.erase(i)
				again = true
				break
	for i: int in grows:
		out[i] = floorf(free * kids[i].size_flags_stretch_ratio / ratio)
	return out


## Where the lines break when no line may be wider than `room`: the index each line starts at.
func _breaks(words: PackedFloat32Array, room: float) -> PackedInt32Array:
	var starts := PackedInt32Array([0])
	var x := 0.0
	for i in words.size():
		if x > 0.0 and x + float(separation) + words[i] > room + 0.5:
			starts.append(i)
			x = words[i]
		else:
			x += words[i] + (float(separation) if x > 0.0 else 0.0)
	return starts


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_SORT_CHILDREN:
			_place()
		NOTIFICATION_THEME_CHANGED:
			_height = 0.0
			update_minimum_size()
			queue_sort()


func _place() -> void:
	var kids := _kids()
	if kids.is_empty():
		return
	var words := PackedFloat32Array()
	var least := PackedFloat32Array()
	var widest := 0.0
	for c: Control in kids:
		var need := words_px(c)
		if _wraps(c):
			need = maxf(c.get_combined_minimum_size().x, need / WRAP_LINES)
		words.append(minf(need, size.x))
		least.append(c.get_combined_minimum_size().x)
		widest = maxf(widest, words[words.size() - 1])
	var one := _shares(kids, least, size.x)
	var fits := true
	var used := float(separation) * maxf(0.0, kids.size() - 1.0)
	for i in kids.size():
		used += one[i]
		fits = fits and one[i] + 0.5 >= words[i]
	fits = fits and used <= size.x + 0.5
	var starts := PackedInt32Array([0])
	if not fits:
		starts = _breaks(words, size.x)
		# The narrowest lines that are still as few: three and two, not four and one.
		var room := size.x
		while room - 16.0 >= widest and _breaks(words, room - 16.0).size() == starts.size():
			room -= 16.0
		starts = _breaks(words, room)
	var gap := float(separation if line_separation < 0 else line_separation)
	var y := 0.0
	for l in starts.size():
		var a := starts[l]
		var b := starts[l + 1] if l + 1 < starts.size() else kids.size()
		var line: Array[Control] = kids.slice(a, b)
		var widths := one if fits else _shares(line, words.slice(a, b), size.x)
		var tall := 0.0
		for c: Control in line:
			tall = maxf(tall, c.get_combined_minimum_size().y)
		if starts.size() == 1:
			tall = maxf(tall, size.y)
		var x := 0.0
		for i in line.size():
			var at := x if not is_layout_rtl() else size.x - x - widths[i]
			var high := tall
			var own := line[i].get_combined_minimum_size().y
			if line[i] is BaseButton and tall > own * STRETCH and not planted_stretch:
				high = own
			fit_child_in_rect(line[i], Rect2(at, y + floorf((tall - high) * 0.5), widths[i], high))
			x += widths[i] + float(separation)
		y += tall + gap
		_link(line)
	_lines = starts.size()
	var want := y - gap
	if starts.size() == 1:
		want = 0.0
		for c: Control in kids:
			want = maxf(want, c.get_combined_minimum_size().y)
	if not is_equal_approx(want, _height):
		_height = want
		if LayoutGuard.may(self, &"height"):
			update_minimum_size()


## Left and right step from one button to the next of its line. The engine goes by the shortest gap between edges: right
## of a button, a long one a few du above it was nearer than the one beside it, and the last of a line was never reached.
## A neighbour the page has set itself stays, and the two ends of a line stay the engine's.
const LINKED := &"word_row_link"

func _link(line: Array[Control]) -> void:
	var prev: Control = null
	for c: Control in line:
		if not (c is BaseButton) or c.focus_mode == Control.FOCUS_NONE:
			continue
		if prev != null:
			_lead(prev, &"focus_neighbor_right", c)
		_lead(c, &"focus_neighbor_left", prev)
		prev = c
	_lead(prev, &"focus_neighbor_right", null)


static func _lead(from: Control, side: StringName, to: Control) -> void:
	if from == null or from is OptionButton:       # left and right step an option list
		return
	var now: NodePath = from.get(side)
	if not now.is_empty() and now != from.get_meta(LINKED + side, NodePath()):
		return
	var path := from.get_path_to(to) if to != null else NodePath()
	if now != path:
		from.set(side, path)
	from.set_meta(LINKED + side, path)
