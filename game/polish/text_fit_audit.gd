extends RefCounted
## Larger text without cut words (docs/cloud/t/CONTROLS_WORDS.md): on an open page, every Label and Button a player
## reads must show all of its words. Measured, not guessed: the text's width in the control's own font and size
## against the room the control has.
##
## scan(root, vp_rect) lists, for every visible Label / Button under `root` with text:
##   cut       one line of text wider than the control while it clips or ends in "..." (clip_text, overrun)
##   overflow  one line wider than the control that neither wraps nor clips (it runs over its neighbours)
##   mid_word  a wrapping label narrower than one of its words (the word is broken in two), or one that breaks
##             anywhere (AUTOWRAP_ARBITRARY) and needs more than a line
##   hidden    a wrapping label with more lines than it shows
##   clipped   the control runs past an ancestor that clips its children (clip_contents) outside a ScrollContainer,
##             or past the sides of a ScrollContainer that does not scroll sideways ("clipped_<side>": need = px)
##   offscreen the control runs past the page (`vp_rect`) outside a ScrollContainer ("offscreen_<side>")
##   box_*     the ScrollContainer that holds the words is itself past the page or a clipping panel: scrolling it never
##             brings all of them into view ("box_clipped_<side>", "box_offscreen_<side>")
##   squeezed  that ScrollContainer is less tall than one line of the words: no scroll position shows them whole
## A RichTextLabel (a speech, a rumour) is measured by its longest word and its box, a LineEdit by its placeholder.
## Each finding: {path, text, kind, need, have}. Hidden, zero-size and empty controls are skipped.

const TOL := 1.5


static func scan(root: Control, vp_rect: Rect2 = Rect2()) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if root == null or not is_instance_valid(root):
		return out
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem and not (n as CanvasItem).visible:
			continue
		if n is Window:
			continue
		if n is Label:
			_label(n as Label, root, vp_rect, out)
		elif n is Button:
			_button(n as Button, root, vp_rect, out)
		elif n is RichTextLabel:
			_rich(n as RichTextLabel, root, vp_rect, out)
		elif n is LineEdit:
			_line_edit(n as LineEdit, root, vp_rect, out)
		for ch in n.get_children(true):
			stack.append(ch)
	return out


## One line per finding, for a test's message ("" when none).
static func summary(found: Array, root: Node = null, max_n: int = 8) -> String:
	var parts: PackedStringArray = []
	for f: Dictionary in found.slice(0, max_n):
		parts.append("%s %s '%s' (%.0f > %.0f)" % [String(f["kind"]), String(f["path"]), String(f["text"]).left(40), float(f["need"]), float(f["have"])])
	if found.size() > max_n:
		parts.append("... %d more" % (found.size() - max_n))
	return "; ".join(parts)


static func _font(c: Control) -> Font:
	var f := c.get_theme_font(&"normal_font" if c is RichTextLabel else &"font")
	return f if f != null else ThemeDB.fallback_font


static func _fs(c: Control) -> int:
	return c.get_theme_font_size(&"normal_font_size" if c is RichTextLabel else &"font_size")


static func _widest_line(c: Control, text: String) -> float:
	var f := _font(c)
	var fs := _fs(c)
	var w := 0.0
	for line: String in text.split("\n"):
		w = maxf(w, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	return w


static func _widest_word(c: Control, text: String) -> Array:
	var f := _font(c)
	var fs := _fs(c)
	var best := 0.0
	var word := ""
	for line: String in text.split("\n"):
		for wd: String in line.replace("\u200b", " ").split(" ", false):      # an unseen break is a break too
			var w := f.get_string_size(wd, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if w > best:
				best = w
				word = wd
	return [best, word]


static func _path(c: Node, root: Node) -> String:
	return String(root.get_path_to(c)) if root.is_ancestor_of(c) else String(c.name)


static func _add(out: Array[Dictionary], c: Control, root: Node, text: String, kind: String, need: float, have: float) -> void:
	out.append({"path": _path(c, root), "text": text, "kind": kind, "need": need, "have": have, "node": c})


static func _label(l: Label, root: Control, vp_rect: Rect2, out: Array[Dictionary]) -> void:
	var text := l.text
	if l.uppercase:
		text = text.to_upper()
	if text.strip_edges() == "" or l.size.x < 1.0 or l.visible_characters == 0:
		return
	var sb := l.get_theme_stylebox(&"normal")
	var have := l.size.x - (sb.get_minimum_size().x if sb != null else 0.0)
	if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var need := _widest_line(l, text)
		if need > have + TOL:
			var cuts := l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
			_add(out, l, root, l.text, "cut" if cuts else "overflow", need, have)
			return
	else:
		var ww: Array = _widest_word(l, text)
		if l.autowrap_mode == TextServer.AUTOWRAP_ARBITRARY:
			var need_a := _widest_line(l, text)
			if need_a > have + TOL:
				_add(out, l, root, l.text, "mid_word", need_a, have)
				return
		elif float(ww[0]) > have + TOL:
			_add(out, l, root, String(ww[1]), "mid_word", float(ww[0]), have)
			return
		if l.get_line_count() > l.get_visible_line_count() and (l.clip_text or l.max_lines_visible >= 0 or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING):
			_add(out, l, root, l.text, "hidden", float(l.get_line_count()), float(l.get_visible_line_count()))
			return
	_bounds(l, root, vp_rect, out)


static func _button(b: Button, root: Control, vp_rect: Rect2, out: Array[Dictionary]) -> void:
	var text := b.text
	if text.strip_edges() == "" or b.size.x < 1.0:
		return
	var sb := b.get_theme_stylebox(&"normal")
	var have := b.size.x - (sb.get_minimum_size().x if sb != null else 0.0)
	if b is OptionButton:                   # its arrow stands in the same room as the words
		var arrow := b.get_theme_icon(&"arrow")
		if arrow != null:
			have -= float(arrow.get_width() + b.get_theme_constant(&"h_separation"))
	var icon := b.icon if b.icon != null and not b.expand_icon else null
	if icon != null:
		have -= float(icon.get_width()) + float(b.get_theme_constant(&"h_separation"))
	if b.autowrap_mode != TextServer.AUTOWRAP_OFF:
		var ww: Array = _widest_word(b, text)
		if float(ww[0]) > have + TOL:
			_add(out, b, root, String(ww[1]), "mid_word", float(ww[0]), have)
			return
	else:
		var need := _widest_line(b, text)
		if need > have + TOL:
			var cuts := b.clip_text or b.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
			_add(out, b, root, text, "cut" if cuts else "overflow", need, have)
			return
	_bounds(b, root, vp_rect, out)


static func _rich(t: RichTextLabel, root: Control, vp_rect: Rect2, out: Array[Dictionary]) -> void:
	var text := t.get_parsed_text()
	if text.strip_edges() == "" or t.size.x < 1.0:
		return
	var f := t.get_theme_font(&"normal_font")
	var fs := t.get_theme_font_size(&"normal_font_size")
	var sb := t.get_theme_stylebox(&"normal")
	var have := t.size.x - (sb.get_minimum_size().x if sb != null else 0.0)
	var need := 0.0
	var said := ""
	var wraps := t.autowrap_mode != TextServer.AUTOWRAP_OFF
	for line: String in text.split("\n"):
		for part: String in (line.split(" ", false) if wraps else PackedStringArray([line])):
			var w := f.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if w > need:
				need = w
				said = part
	if need > have + TOL:
		_add(out, t, root, said, "mid_word" if wraps else "cut", need, have)
		return
	if not t.scroll_active and t.get_content_height() > t.size.y + TOL:
		_add(out, t, root, text, "hidden", float(t.get_content_height()), t.size.y)
		return
	_bounds(t, root, vp_rect, out)


## An empty field shows its placeholder: words a player reads. Typed text scrolls with the caret and is not measured.
static func _line_edit(e: LineEdit, root: Control, vp_rect: Rect2, out: Array[Dictionary]) -> void:
	if e.text != "" or e.placeholder_text.strip_edges() == "" or e.size.x < 1.0:
		return
	var sb := e.get_theme_stylebox(&"normal")
	var have := e.size.x - (sb.get_minimum_size().x if sb != null else 0.0)
	var need := _widest_line(e, e.placeholder_text)
	if need > have + TOL:
		_add(out, e, root, e.placeholder_text, "cut", need, have)
		return
	_bounds(e, root, vp_rect, out)


## Past a clipping ancestor or past the page, unless a ScrollContainer between them lets the player scroll to it.
## How far `r` runs past `box` (the largest side), and which side: [px, "left"|"right"|"top"|"bottom"].
static func _past(r: Rect2, box: Rect2) -> Array:
	var sides := {"left": box.position.x - r.position.x, "right": r.end.x - box.end.x, "top": box.position.y - r.position.y, "bottom": r.end.y - box.end.y}
	var best := "right"
	for k: String in sides:
		if float(sides[k]) > float(sides[best]):
			best = k
	return [float(sides[best]), best]


## What a player reads on the control.
static func _said(c: Control) -> String:
	if c is RichTextLabel:
		return (c as RichTextLabel).get_parsed_text()
	return String(c.get(&"placeholder_text")) if c is LineEdit else String(c.get(&"text"))


static func _bounds(c: Control, root: Control, vp_rect: Rect2, out: Array[Dictionary]) -> void:
	var r := c.get_global_rect()
	var said := _said(c)
	var box := ""                           # "box_" once a ScrollContainer stands between: from there its box counts
	var p := c.get_parent()
	while p != null and p is Control:
		if p is ScrollContainer:
			# The player can scroll to it, unless it runs past the sides of a box that does not scroll sideways.
			var sc := p as ScrollContainer
			var sr := sc.get_global_rect().grow(TOL)
			if sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and (r.position.x < sr.position.x or r.end.x > sr.end.x):
				_add(out, c, root, said, box + "clipped_side", float(_past(r, sr)[0]), 0.0)
				return
			if box == "":
				var line_h := minf(r.size.y, _font(c).get_height(_fs(c)))
				if sc.size.y + TOL < line_h:
					_add(out, c, root, said, "squeezed", line_h, sc.size.y)
					return
			# Scrolled to, the words lie inside the box: from here on the box itself must be in view. A box in a box
			# that scrolls is brought into view by the outer one.
			box = "box_"
			r = sc.get_global_rect()
			if p == root:
				break
			p = p.get_parent()
			continue
		var pc := p as Control
		if pc.clip_contents:
			var pr := pc.get_global_rect().grow(TOL)
			if not pr.encloses(r):
				var pp := _past(r, pr)
				_add(out, c, root, said, box + "clipped_" + String(pp[1]), float(pp[0]), 0.0)
				return
		if p == root:
			break
		p = p.get_parent()
	if vp_rect.size.x > 0.0 and not vp_rect.grow(TOL).encloses(r):
		var po := _past(r, vp_rect)
		_add(out, c, root, said, box + "offscreen_" + String(po[1]), float(po[0]), 0.0)
