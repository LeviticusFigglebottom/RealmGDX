extends RefCounted
## Shared helpers for the pages of the hub window (PlayerScreensHost): theme choice, recessed wells, compact
## buttons and text floors. A page draws no frame and no title bar of its own; the window does.
## Stateless apart from two resource caches; no player singletons, no RNG.

const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")

const BUTTON_STATES: PackedStringArray = ["normal", "hover", "focus", "pressed", "disabled"]
const _CACHE_MAX := 96

static var _culture_pages: Dictionary = {}   # Theme (culture) -> Theme (page)
static var _compact: Dictionary = {}         # StyleBox -> {"h|v": StyleBox}


static func clear_cache() -> void:
	_culture_pages.clear()
	_compact.clear()


## The Theme a page is drawn with.
##   material == ""  : the page stands alone (tests, tools) and wears its culture skin as before.
##   use_culture     : the culture skin, completed with the variations the window and pages use.
##   otherwise       : the realm material's drawn art.
static func resolve_theme(material: String, use_culture: bool, culture_theme: Theme, text_scale: float) -> Theme:
	if culture_theme != null and (material == "" or use_culture):
		return culture_page_theme(culture_theme)
	if material == "":
		return culture_theme
	return Art.theme(material, text_scale)


## The Theme of a maker's tag (item card). Alone, or on a culture-skinned page, the tag wears the maker's
## culture skin; inside a realm-material window it is a vellum leaf that names the maker's people in words.
static func tag_theme(material: String, use_culture: bool, card_culture_theme: Theme, text_scale: float) -> Theme:
	if card_culture_theme != null and (material == "" or use_culture):
		return culture_page_theme(card_culture_theme)
	return Art.theme("manuscript", text_scale)


## A culture skin (UiSkin.build_theme) with the type variations the hub needs (TabButton, TabButtonActive,
## CardPanel, LeafPanel, HeadingLabel) and every font size held to the text floors. Variations the skin already
## carries are kept, so a skin that brings its own art for them wins.
static func culture_page_theme(culture: Theme) -> Theme:
	if culture == null:
		return null
	if _culture_pages.has(culture):
		return _culture_pages[culture] as Theme
	if _culture_pages.size() >= _CACHE_MAX:
		_culture_pages.clear()
	var th: Theme = culture.duplicate()
	_alias(th, "TabButton", "Button", "Button")
	_alias(th, "TabButtonActive", "Button", "PrimaryButton")
	_alias(th, "CardPanel", "PanelContainer", "InnerRecessPanel")
	_alias(th, "LeafPanel", "PanelContainer", "InnerRecessPanel")
	_alias(th, "HeadingLabel", "Label", "TitleLabel")
	if th.has_font_size("font_size", "TitleLabel"):
		th.set_font_size("font_size", "HeadingLabel", maxi(20, int(round(th.get_font_size("font_size", "TitleLabel") * 0.7))))
	if th.default_font_size > 0 and th.default_font_size < Metrics.FLOOR_BODY:
		th.default_font_size = Metrics.FLOOR_BODY
	for type: String in th.get_font_size_type_list():
		var floor_du: int = Metrics.FLOOR_BODY if type in ["Label", "RichTextLabel", "SubtitleLabel", "LineEdit"] else Metrics.FLOOR_LABEL
		for item: String in th.get_font_size_list(type):
			if th.get_font_size(item, type) < floor_du:
				th.set_font_size(item, type, floor_du)
	_culture_pages[culture] = th
	return th


static func _alias(th: Theme, variation: String, base: String, source: String) -> void:
	if not th.get_stylebox_list(variation).is_empty():
		return
	th.set_type_variation(variation, base)
	for n: String in th.get_stylebox_list(source):
		th.set_stylebox(n, variation, th.get_stylebox(n, source))
	for n: String in th.get_color_list(source):
		th.set_color(n, variation, th.get_color(n, source))
	for n: String in th.get_font_list(source):
		th.set_font(n, variation, th.get_font(n, source))
	for n: String in th.get_font_size_list(source):
		th.set_font_size(n, variation, th.get_font_size(n, source))
	for n: String in th.get_constant_list(source):
		th.set_constant(n, variation, th.get_constant(n, source))


## Body text size (du) for list rows and detail lines.
static func body_px(text_scale: float) -> int:
	return Metrics.font(17, text_scale, Metrics.FLOOR_BODY)


## Small caps label size (du).
static func label_px(text_scale: float) -> int:
	return Metrics.font(13, text_scale, Metrics.FLOOR_LABEL)


## Button and tab text size (du).
static func button_px(text_scale: float) -> int:
	return Metrics.font(14, text_scale, Metrics.FLOOR_LABEL)


## The page's outer container draws nothing and keeps no margin: the window is the frame.
static func bare_frame(frame: Control) -> void:
	if frame is PanelContainer:
		frame.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	elif frame is MarginContainer:
		for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			frame.add_theme_constant_override(side, 0)


## A recessed well holding one vertical scroll and its list column.
## Returns {panel: PanelContainer, scroll: ScrollContainer, list: VBoxContainer}.
static func well(well_name: String, variation: String = "InnerRecessPanel", separation: int = 4) -> Dictionary:
	var panel := PanelContainer.new()
	panel.name = well_name
	panel.theme_type_variation = variation
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.clip_contents = true
	var scroll := ScrollContainer.new()
	scroll.name = well_name + "Scroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = well_name + "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", separation)
	scroll.add_child(list)
	cull_scrolled(scroll)
	return {"panel": panel, "scroll": scroll, "list": list}


## Rows scrolled wholly out of a scroll area are not drawn at all (alpha 0), so nothing that is off the page
## counts as being on screen. Safe to call more than once.
static func cull_scrolled(scroll: ScrollContainer) -> void:
	if scroll == null or scroll.has_meta(&"hub_cull"):
		return
	scroll.set_meta(&"hub_cull", true)
	var run := func() -> void: _cull_now(scroll)
	scroll.sort_children.connect(run)
	scroll.resized.connect(run)
	scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _cull_now.call_deferred(scroll))
	scroll.child_entered_tree.connect(func(n: Node) -> void:
		if n is Container and not (n as Container).sort_children.is_connected(run):
			(n as Container).sort_children.connect(run)
	)
	for ch in scroll.get_children():
		if ch is Container and not (ch as Container).sort_children.is_connected(run):
			(ch as Container).sort_children.connect(run)
	_cull_now.call_deferred(scroll)


## Every scroll area under `root`.
static func cull_all(root: Node) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is ScrollContainer:
			cull_scrolled(n as ScrollContainer)
		for ch in n.get_children():
			stack.append(ch)


static func _cull_now(scroll: ScrollContainer) -> void:
	if not is_instance_valid(scroll):
		return
	for content in scroll.get_children():
		var body := content as Control
		if body == null:
			continue
		for ch in body.get_children():
			var row := ch as Control
			if row == null:
				continue
			var top: float = body.position.y + row.position.y
			var hidden: bool = top + row.size.y <= 0.5 or top >= scroll.size.y - 0.5
			var want: float = 0.0 if hidden else 1.0
			if not is_equal_approx(row.modulate.a, want):
				row.modulate.a = want


## Tighter content margins on a button, keeping its drawn art. The resized style boxes are shared.
static func compact(btn: Button, th: Theme, px_h: int, px_v: int) -> void:
	if btn == null or th == null:
		return
	var vtype: String = String(btn.theme_type_variation) if String(btn.theme_type_variation) != "" else "Button"
	var key := "%d|%d" % [px_h, px_v]
	for st: String in BUTTON_STATES:
		if not th.has_stylebox(st, vtype):
			continue
		var sb: StyleBox = th.get_stylebox(st, vtype)
		if sb == null:
			continue
		var per: Dictionary = _compact.get(sb, {})
		if not per.has(key):
			if _compact.size() >= _CACHE_MAX * 4:
				_compact.clear()
				per = {}
			var dup: StyleBox = sb.duplicate()
			dup.content_margin_left = px_h
			dup.content_margin_right = px_h
			dup.content_margin_top = px_v
			dup.content_margin_bottom = px_v
			per[key] = dup
			_compact[sb] = per
		btn.add_theme_stylebox_override(st, per[key] as StyleBox)


## A small-caps toolbar or tab button that can shrink with its row instead of pushing the window wider.
static func toolbar_button(btn: Button, th: Theme, text_scale: float, selected: bool) -> void:
	btn.theme_type_variation = &"PrimaryButton" if selected else &""
	btn.clip_text = true
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.add_theme_font_size_override(&"font_size", button_px(text_scale))
	compact(btn, th, 12, 7)


## A list row: body face at body size, left aligned, wrapping inside its well.
static func list_row(btn: Button, th: Theme, text_scale: float, selected: bool) -> void:
	btn.theme_type_variation = &"PrimaryButton" if selected else &"FlatChoiceButton"
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(120, 0)
	if th != null and th.has_font("font", "Label"):
		btn.add_theme_font_override(&"font", th.get_font("font", "Label"))
	btn.add_theme_font_size_override(&"font_size", body_px(text_scale))
	compact(btn, th, 12, 6)


## The designed empty state of a list or a detail pane: air above, a centred iron (or gilt, on a dark ground)
## flourish rule, and the line itself centred under it (the rule is drawn once per pane). `lbl` is the page's own label, already worded and
## named; it is kept as it is apart from its alignment, so a page (or a test) still finds it by name.
## One empty pane then looks like every other, and none looks like a page that failed to load.
## A pane may carry the page's art and a line of guidance (set_empty_art on the pane's box): the first empty
## state in that pane then shows the art over its rule and the guidance under its line, so a page that is
## empty in a new journey is a designed page that says how it fills, not two blank panes.
static func empty_state(lbl: Label) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "EmptyState"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 10)
	var air := Control.new()
	air.name = "Air"
	air.custom_minimum_size = Vector2(0, 28)
	air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(air)
	var rule := HBoxContainer.new()
	rule.name = "Flourish"
	rule.alignment = BoxContainer.ALIGNMENT_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.add_theme_constant_override(&"separation", 2)
	var left := Art.image("hud_iron/flourish")
	var right := Art.image("hud_iron/flourish")
	right.flip_h = true
	rule.add_child(left)
	rule.add_child(right)
	box.add_child(rule)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if lbl.custom_minimum_size.x < 80.0:
		lbl.custom_minimum_size.x = 80.0
	box.add_child(lbl)
	var art_row := HBoxContainer.new()
	art_row.name = "PageArt"
	art_row.alignment = BoxContainer.ALIGNMENT_CENTER
	art_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_row.visible = false
	box.add_child(art_row)
	box.move_child(art_row, 1)
	var guide := Label.new()
	guide.name = "Guidance"
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide.custom_minimum_size.x = 80.0
	guide.theme_type_variation = lbl.theme_type_variation
	guide.visible = false
	box.add_child(guide)
	# The rule takes the metal that reads on the ground it lies on: gilt under pale ink, iron under dark.
	box.set_meta(&"hub_empty_state", true)
	box.set_meta(&"hub_empty_label", lbl)
	# The settle holds the box by WeakRef only: a deferred settle that runs after a refresh freed the pane finds
	# nothing to do (it captured the nodes themselves before, and logged a "Lambda capture ... was freed" each).
	var box_ref: WeakRef = weakref(box)
	var settle := func() -> void: _settle_empty(box_ref)
	lbl.ready.connect(settle)
	lbl.theme_changed.connect(settle)
	# A page fills a pane line by line: look again once the page has finished, so a crest put up for the
	# first empty line does not stay over the lines that came after it.
	lbl.ready.connect(func() -> void: settle.call_deferred())
	return box


## Lays out one empty state (see empty_state): the flourish and air on the first in its pane, the page art and
## guidance while the pane is bare, the metal of the rule for the ink it sits under.
static func _settle_empty(box_ref: WeakRef) -> void:
	var box := box_ref.get_ref() as Control
	if box == null or not is_instance_valid(box) or box.is_queued_for_deletion():
		return
	var air := box.get_node_or_null(^"Air") as Control
	var rule := box.get_node_or_null(^"Flourish") as Control
	var art_row := box.get_node_or_null(^"PageArt") as Control
	var guide := box.get_node_or_null(^"Guidance") as Label
	var lbl_v: Variant = box.get_meta(&"hub_empty_label", null)
	var lbl: Label = lbl_v as Label if (lbl_v is Object and is_instance_valid(lbl_v)) else null
	if air == null or rule == null or art_row == null or guide == null or lbl == null or rule.get_child_count() < 2:
		return
	var left := rule.get_child(0) as TextureRect
	var right := rule.get_child(1) as TextureRect
	# One flourish to a pane: a second quiet line under the first is a line, not another ornament.
	var first := true
	var holder := box.get_parent()
	if holder != null:
		for sib in holder.get_children():
			if sib == box:
				break
			if sib.has_meta(&"hub_empty_state"):
				first = false
				break
	air.visible = first
	rule.visible = first
	var art_name := String(holder.get_meta(&"hub_empty_art", "")) if holder != null else ""
	var with_art := first and art_name != "" and pane_is_bare(holder, box)
	art_row.visible = with_art
	guide.visible = with_art and String(holder.get_meta(&"hub_empty_guide", "")) != ""
	air.custom_minimum_size.y = 56.0 if with_art else 28.0
	if with_art:
		if art_row.get_child_count() == 0:
			var mirror := bool(holder.get_meta(&"hub_empty_art_mirror", false))
			for k in (2 if mirror else 1):
				var pic := TextureRect.new()
				pic.texture = Art.tex(art_name)
				pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				var ts: Vector2 = pic.texture.get_size() if pic.texture != null else Vector2(96, 96)
				var tall := float(holder.get_meta(&"hub_empty_art_px", 96.0))
				pic.custom_minimum_size = Vector2(ts.x * tall / maxf(ts.y, 1.0), tall)
				pic.flip_h = mirror and k == 0
				pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				art_row.add_child(pic)
		guide.text = String(holder.get_meta(&"hub_empty_guide", ""))
		guide.add_theme_font_size_override(&"font_size", maxi(lbl.get_theme_font_size(&"font_size") - 2, 14))
	var ink: Color = lbl.get_theme_color(&"font_color")
	var art := "hud_iron/flourish_gilt" if ink.get_luminance() > 0.5 else "hud_iron/flourish"
	left.texture = Art.tex(art)
	right.texture = Art.tex(art)


## Marks a pane (the box its empty states are added to) with the page's art and a line of guidance.
## They show only while the pane is bare: nothing in it but section headings, rules and empty states. A pane
## with one real line in it (a perk, a rank, a deed) keeps its quiet empty lines and no crest.
static func set_empty_art(pane: Control, art: String, guide: String, mirror := false, px := 96.0) -> void:
	pane.set_meta(&"hub_empty_art", art)
	pane.set_meta(&"hub_empty_guide", guide)
	pane.set_meta(&"hub_empty_art_mirror", mirror)
	pane.set_meta(&"hub_empty_art_px", px)


## True when nothing in `pane` but `except` is content: only empty states, section headings and rules.
static func pane_is_bare(pane: Node, except: Node = null) -> bool:
	if pane == null:
		return false
	for sib in pane.get_children():
		if sib == except or sib.has_meta(&"hub_empty_state") or sib.is_queued_for_deletion():
			continue
		if sib is Control and not (sib as Control).visible:
			continue
		if sib is Separator:
			continue
		if sib is Label and String((sib as Label).theme_type_variation) in ["SectionLabel", "HeaderLabel"]:
			continue
		return false
	return true


## The stylebox of the page area inside the hub window, by what the page is:
##   a culture-skinned page (or any page in a dark place) lies on its people's own panel;
##   a written page lies on the illuminated vellum leaf;
##   a page of worked goods lies on the window's own iron.
## Whatever it is, its outer rectangle is the same: the window, its header and its tab row never move.
static func page_ground(material: String, use_culture: bool, page_theme: Theme) -> StyleBox:
	if use_culture and page_theme != null and page_theme.has_stylebox("panel", "PanelContainer"):
		return page_theme.get_stylebox("panel", "PanelContainer")
	if material == "manuscript":
		return Art.slice("manuscript/page")
	var bare := StyleBoxEmpty.new()
	bare.content_margin_left = 4
	bare.content_margin_right = 4
	bare.content_margin_top = 6
	bare.content_margin_bottom = 2
	return bare


## A wrapped text line for a detail pane. `variation` "" is body text.
static func line(text: String, variation: String = "") -> Label:
	var lbl := Label.new()
	lbl.text = text
	if variation != "":
		lbl.theme_type_variation = variation
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(80, 0)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return lbl


## Raises every font size override under `root` that sits below the label floor (pages the hub hosts but
## whose scripts still size text from the old viewport-height rules). Returns how many were raised.
static func enforce_text_floor(root: Node) -> int:
	var raised := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		var c := n as Control
		if c == null:
			continue
		if (c is Label or c is Button or c is LineEdit) and c.has_theme_font_size_override(&"font_size"):
			var floor_du: int = Metrics.FLOOR_BODY if (c is Label and String(c.theme_type_variation) == "") else Metrics.FLOOR_LABEL
			if c.get_theme_font_size(&"font_size") < floor_du:
				c.add_theme_font_size_override(&"font_size", floor_du)
				raised += 1
	return raised


## "weapon_family" -> "Weapon family"; ids never reach the player as written.
static func plain_name(id: String) -> String:
	var s := id.strip_edges()
	if s.contains("."):
		s = s.get_slice(".", s.get_slice_count(".") - 1)
	s = s.replace("_", " ").strip_edges()
	return s.substr(0, 1).to_upper() + s.substr(1) if s != "" else s
