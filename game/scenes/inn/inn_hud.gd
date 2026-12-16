extends CanvasLayer
## M2 HUD for one local player skinned with the Neutral Realm UiSkin (docs/UI_STYLE.md §2, §6, §9) and
## mounted with the unified NoticeToastBar (docs/UI_SCREENS.md §3.6): health / stamina / will bars, a
## restrained crosshair, the interaction prompt, the selected spell and stance, the game clock, a caption
## log (barks, deeds, world events), controls help, and per-slot NoticeFeed toasts.
## The dialogue panel is its own CanvasLayer (game/dialogue/ui). Reads state; never writes it.

const SkinLib := preload("res://ui/ui_skin.gd")
const NoticeBarT := preload("res://ui/notice_toast_bar.gd")

const HELP := """[b]Controls[/b]
WASD move · Shift sprint · Space jump · C crouch · mouse look · V first/third person
LMB attack (tap light, hold heavy) · RMB block · Alt dodge · F shove · Q blade / axe · R or 1 2 3 stance
E talk / open · T lift a purse (or the strongbox) · G cast bolt · Caps Lock cast touch · 4 Flame · 5 Tide · 6 Storm
Y (hold) yield · X sit · N rest until tomorrow evening · Esc menu (settings) · F1 this help"""

const PIN_S := 45.0
const LOG_LINES := 7

var scene: Node
var player_slot := 0
var active_skin_id := "neutral"
var active_theme: Theme = null
var active_spec: Dictionary = {}
var notice_feed: NoticeFeed = null
var notice_bar: NoticeToastBar = null

var _root: Control
var _vitals_panel: PanelContainer
var _clock_panel: PanelContainer
var _spell_panel: PanelContainer
var _horizon_panel: PanelContainer
var _horizon_eyebrow: Label
var _horizon_title: Label
var _horizon_body: Label
var _horizon_data: Dictionary = {}
var _horizon_skin_id := "hearthfolk"
var _horizon_theme: Theme = null
var _bars := {}
var _cross: Control
var _prompt: Label
var _prompt_sb: StyleBoxFlat
var _prompt_empty_sb: StyleBoxEmpty
var _spell: Label
var _clock: Label
var _log: RichTextLabel
var _help: RichTextLabel
var _pin: RichTextLabel         # the opening hook + dusk line: pinned for PIN_S, above the scrolling log
var _pin_t := -1.0
var bars_top := 0.0             # screen y of the top of the bars (the dialogue panel stays above it)
var _lines: Array = []          # [{t, text, kind}]
var _time := 0.0
var _fs := 18
var _paused_ui := false
var _help_before_pause := false


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.name = "HudRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.rotation = 0.0
	add_child(_root)

	var vs := _viewport_size()
	var vh := int(round(vs.y))
	_fs = SkinLib.body_font_size(vh, 1.0)
	active_skin_id = SkinLib.resolve_skin_id("hud", {})
	active_spec = SkinLib.get_skin_spec(active_skin_id)
	active_theme = SkinLib.build_theme(active_skin_id, 1.0, vh)
	_root.theme = active_theme

	var ground: Color = active_spec["ground_color"]
	var ink: Color = active_spec["ink_color"]
	var muted: Color = active_spec["muted_ink_color"]
	var metal: Color = active_spec["metal_color"]
	var accent: Color = active_spec["accent_color"]
	var body_font: FontFile = SkinLib.load_font(String(active_spec.get("body_font", SkinLib.FONT_BODY_REGULAR)))
	var body_semi: FontFile = SkinLib.load_font(String(active_spec.get("body_font_semibold", SkinLib.FONT_BODY_SEMIBOLD)))
	var body_ital: FontFile = SkinLib.load_font(String(active_spec.get("body_font_italic", SkinLib.FONT_BODY_ITALIC)))
	var label_font: FontVariation = SkinLib.tracked_font(String(active_spec.get("label_font", SkinLib.FONT_LABEL_REGULAR)), 2)

	# Quiet dark-leather / brass plate style for compact HUD readouts (no clutter, high contrast)
	var plate_sb := _make_plate_style(ground, metal, 0.80, 14, 10)
	var pill_sb := _make_plate_style(ground, metal, 0.78, 14, 7)
	_prompt_sb = _make_plate_style(ground, metal, 0.82, 18, 7)
	_prompt_empty_sb = StyleBoxEmpty.new()

	# 1. Bottom-left Vitals Plate (Health / Stamina / Will)
	_vitals_panel = PanelContainer.new()
	_vitals_panel.name = "VitalsPlate"
	_vitals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitals_panel.add_theme_stylebox_override("panel", plate_sb)
	_root.add_child(_vitals_panel)

	var bars_col := VBoxContainer.new()
	bars_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars_col.add_theme_constant_override("separation", 6)
	_vitals_panel.add_child(bars_col)

	var bar_w: float = clampf(vs.x * 0.145, 168.0, 260.0)
	var bar_h: float = clampf(float(_fs) * 0.62, 10.0, 16.0)
	var trough_sb := StyleBoxFlat.new()
	trough_sb.bg_color = ground.darkened(0.45)
	trough_sb.bg_color.a = 0.92
	trough_sb.border_color = Color(metal.r, metal.g, metal.b, 0.58)
	trough_sb.set_border_width_all(1)
	trough_sb.set_corner_radius_all(1)

	for b: Array in [
		["hp", Color.html("#9e2a22"), "HEALTH"],
		["st", Color.html("#c4962c"), "STAMINA"],
		["will", Color.html("#4a78c2"), "WILL"],
	]:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 10)
		bars_col.add_child(row)

		var trough := Panel.new()
		trough.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trough.custom_minimum_size = Vector2(bar_w, bar_h)
		trough.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		trough.add_theme_stylebox_override("panel", trough_sb)
		row.add_child(trough)

		var fill := ColorRect.new()
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fill.color = b[1]
		fill.position = Vector2(2.0, 2.0)
		fill.size = Vector2(maxf(0.0, bar_w - 4.0), maxf(2.0, bar_h - 4.0))
		trough.add_child(fill)

		var lab := _label(String(b[2]), maxi(11, int(round(float(_fs) * 0.62))), label_font, muted)
		lab.custom_minimum_size = Vector2(74.0, 0.0)
		lab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lab)
		_bars[b[0]] = [trough, fill, lab]

	# 2. Spell / stance readout pill beside vitals
	_spell_panel = PanelContainer.new()
	_spell_panel.name = "SpellPlate"
	_spell_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spell_panel.add_theme_stylebox_override("panel", pill_sb)
	_root.add_child(_spell_panel)

	_spell = _label("", maxi(14, int(round(float(_fs) * 0.88))), body_semi if body_semi != null else body_font, ink)
	_spell_panel.add_child(_spell)

	# 3. Crosshair (warm ivory-brass reticle with subtle dark backing for readability on light & dark stone)
	_cross = Control.new()
	_cross.name = "Crosshair"
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_cross)
	for r: Rect2 in [Rect2(-9, -1, 6, 2), Rect2(3, -1, 6, 2), Rect2(-1, -9, 2, 6), Rect2(-1, 3, 2, 6)]:
		var sh := ColorRect.new()
		sh.color = Color(0.05, 0.04, 0.03, 0.72)
		sh.position = r.position - Vector2(1, 1)
		sh.size = r.size + Vector2(2, 2)
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cross.add_child(sh)
		var c := ColorRect.new()
		c.color = Color(ink.r, ink.g, ink.b, 0.90)
		c.position = r.position
		c.size = r.size
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cross.add_child(c)

	# 4. Interaction prompt below crosshair (styled directly so `_prompt.visible` controls text + backing)
	_prompt = _label("", _fs, body_semi if body_semi != null else body_font, ink)
	_prompt.name = "WorldPrompt"
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt.add_theme_stylebox_override("normal", _prompt_empty_sb)
	_root.add_child(_prompt)

	# 5. Top-right Clock & Place Plate
	_clock_panel = PanelContainer.new()
	_clock_panel.name = "ClockPlate"
	_clock_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_panel.add_theme_stylebox_override("panel", pill_sb)
	_root.add_child(_clock_panel)

	_clock = _label("", maxi(13, int(round(float(_fs) * 0.82))), body_semi if body_semi != null else body_font, ink)
	_clock.name = "ClockLabel"
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock_panel.add_child(_clock)

	# 6. Top-left Opening Hook (pinned) + Scrolling Caption Log
	_pin = RichTextLabel.new()
	_pin.name = "OpeningPin"
	_pin.bbcode_enabled = true
	_pin.scroll_active = false
	_pin.fit_content = true
	_pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if body_ital != null:
		_pin.add_theme_font_override("normal_font", body_ital)
	_pin.add_theme_font_size_override("normal_font_size", maxi(15, int(round(float(_fs) * 0.92))))
	_pin.add_theme_constant_override("outline_size", 4)
	_pin.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.92))
	_root.add_child(_pin)

	_log = RichTextLabel.new()
	_log.name = "CaptionLog"
	_log.bbcode_enabled = true
	_log.scroll_active = false
	_log.fit_content = true
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if body_font != null:
		_log.add_theme_font_override("normal_font", body_font)
	if body_semi != null:
		_log.add_theme_font_override("bold_font", body_semi)
	_log.add_theme_font_size_override("normal_font_size", maxi(14, int(round(float(_fs) * 0.86))))
	_log.add_theme_font_size_override("bold_font_size", maxi(14, int(round(float(_fs) * 0.86))))
	_log.add_theme_constant_override("outline_size", 4)
	_log.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.92))
	_root.add_child(_log)

	# 7. Controls Help Overlay (styled directly on RichTextLabel so `_help.visible` controls text + frame)
	var help_sb := _make_plate_style(ground, metal, 0.86, 18, 12)
	_help = RichTextLabel.new()
	_help.name = "ControlsHelp"
	_help.bbcode_enabled = true
	_help.fit_content = true
	_help.scroll_active = false
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help.text = HELP.replace("[b]Controls[/b]", "[b][color=#%s]Controls[/color][/b]" % accent.to_html(false))
	if body_font != null:
		_help.add_theme_font_override("normal_font", body_font)
	if body_semi != null:
		_help.add_theme_font_override("bold_font", body_semi)
	_help.add_theme_font_size_override("normal_font_size", maxi(14, int(round(float(_fs) * 0.86))))
	_help.add_theme_font_size_override("bold_font_size", maxi(15, int(round(float(_fs) * 0.92))))
	_help.add_theme_color_override("default_color", ink)
	_help.add_theme_stylebox_override("normal", help_sb)
	_help.visible = true
	_root.add_child(_help)
	get_tree().create_timer(25.0).timeout.connect(func() -> void:
		if is_instance_valid(_help):
			_help.visible = false)

	# 8. Subtle medieval-parchment Arrival Horizon Prompt (bottom-right, UiSkin hearthfolk vellum,
	# strictly suppressed when paused, in dialogue, or in any modal overlay; zero tutorial popups).
	_build_arrival_horizon_panel(vh)

	# 9. Unified NoticeFeed Toast Bar (per-slot, zero player singletons)
	_mount_notice_bar()

	get_viewport().size_changed.connect(_layout)
	_layout()


func _build_arrival_horizon_panel(vh: int) -> void:
	_horizon_skin_id = SkinLib.resolve_skin_id("letter", {"writer_culture": "hearthfolk"})
	var hspec: Dictionary = SkinLib.get_skin_spec(_horizon_skin_id)
	_horizon_theme = SkinLib.build_theme(_horizon_skin_id, 1.0, vh)
	var hground: Color = hspec["ground_color"]
	var hink: Color = hspec["ink_color"]
	var hmuted: Color = hspec["muted_ink_color"]
	var hmetal: Color = hspec["metal_color"]
	var haccent: Color = hspec["accent_color"]
	var h_body_font: FontFile = SkinLib.load_font(String(hspec.get("body_font", SkinLib.FONT_BODY_REGULAR)))
	var h_semi_font: FontFile = SkinLib.load_font(String(hspec.get("body_font_semibold", SkinLib.FONT_BODY_SEMIBOLD)))
	var h_label_font: FontVariation = SkinLib.tracked_font(String(hspec.get("label_font", SkinLib.FONT_LABEL_REGULAR)), 2)

	var h_sb := StyleBoxFlat.new()
	h_sb.bg_color = Color(hground.r, hground.g, hground.b, 0.90)
	h_sb.border_color = Color(hmetal.r, hmetal.g, hmetal.b, 0.85)
	h_sb.set_border_width_all(1)
	h_sb.border_width_left = 3
	h_sb.set_corner_radius_all(2)
	h_sb.content_margin_left = 14
	h_sb.content_margin_right = 14
	h_sb.content_margin_top = 10
	h_sb.content_margin_bottom = 10

	_horizon_panel = PanelContainer.new()
	_horizon_panel.name = "ArrivalHorizonPanel"
	_horizon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_horizon_panel.focus_mode = Control.FOCUS_NONE
	_horizon_panel.rotation = 0.0
	_horizon_panel.theme = _horizon_theme
	_horizon_panel.add_theme_stylebox_override("panel", h_sb)
	_horizon_panel.visible = false
	_root.add_child(_horizon_panel)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 3)
	_horizon_panel.add_child(col)

	_horizon_eyebrow = Label.new()
	_horizon_eyebrow.name = "ArrivalHorizonEyebrow"
	_horizon_eyebrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_horizon_eyebrow.add_theme_font_override("font", h_label_font)
	_horizon_eyebrow.add_theme_font_size_override("font_size", 11)
	_horizon_eyebrow.add_theme_color_override("font_color", haccent)
	col.add_child(_horizon_eyebrow)

	_horizon_title = Label.new()
	_horizon_title.name = "ArrivalHorizonTitle"
	_horizon_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if h_semi_font != null:
		_horizon_title.add_theme_font_override("font", h_semi_font)
	_horizon_title.add_theme_font_size_override("font_size", maxi(15, int(round(float(_fs) * 0.94))))
	_horizon_title.add_theme_color_override("font_color", hink)
	_horizon_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_horizon_title)

	_horizon_body = Label.new()
	_horizon_body.name = "ArrivalHorizonBody"
	_horizon_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if h_body_font != null:
		_horizon_body.add_theme_font_override("font", h_body_font)
	_horizon_body.add_theme_font_size_override("font_size", maxi(13, int(round(float(_fs) * 0.80))))
	_horizon_body.add_theme_color_override("font_color", hmuted)
	_horizon_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_horizon_body)


## Updates the non-intrusive parchment Arrival Horizon Prompt from OpeningArrivalDirector.
func set_arrival_horizon(prompt_data: Dictionary) -> void:
	_horizon_data = prompt_data.duplicate(true)
	if _horizon_panel == null:
		return
	var show_h := bool(_horizon_data.get("visible", false)) and String(_horizon_data.get("text", "")).strip_edges() != ""
	_horizon_eyebrow.text = String(_horizon_data.get("eyebrow", "DUSK AT THE SUNKEN FLAGON"))
	_horizon_title.text = String(_horizon_data.get("title", ""))
	_horizon_body.text = String(_horizon_data.get("text", ""))
	_horizon_panel.visible = show_h and not _prompts_suppressed()
	_layout_horizon()


func _layout_horizon() -> void:
	if _horizon_panel == null:
		return
	var vs := _viewport_size()
	var hw := clampf(vs.x * 0.25, 290.0, 390.0)
	_horizon_panel.custom_minimum_size = Vector2(hw, 0.0)
	_horizon_panel.reset_size()
	var sz := _horizon_panel.get_combined_minimum_size()
	var final_w := maxf(hw, sz.x)
	_horizon_panel.size = Vector2(final_w, sz.y)
	_horizon_panel.position = Vector2(vs.x - final_w - 20.0, vs.y - sz.y - 18.0)


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x > 0.0 and sz.y > 0.0:
			return sz
	return Vector2(1600.0, 900.0)


func _make_plate_style(ground: Color, metal: Color, alpha: float, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ground.r, ground.g, ground.b, alpha)
	sb.border_color = Color(metal.r, metal.g, metal.b, 0.68)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _mount_notice_bar() -> void:
	player_slot = int(scene.get("local_slot")) if scene != null and scene.get("local_slot") != null else 0
	var existing_feed: Variant = scene.get("notice_feed") if scene != null else null
	if existing_feed is NoticeFeed:
		notice_feed = existing_feed as NoticeFeed
	else:
		notice_feed = NoticeFeed.new(true)
	if not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)

	notice_bar = NoticeBarT.new()
	notice_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(notice_bar)
	notice_bar.bind_feed(notice_feed, player_slot)

	# Wire live InnBubble deeds for this player_slot into the unified NoticeFeed (presentation-only).
	if scene != null and scene.get("bubble") != null:
		var b = scene.get("bubble")
		if b != null and b.has_signal("deed_recorded"):
			b.deed_recorded.connect(_on_bubble_deed)


## Allows callers or a GameSession to bind an external per-slot NoticeFeed onto the live HUD bar.
func bind_notice_feed(p_feed: NoticeFeed, p_slot: int) -> void:
	notice_feed = p_feed
	player_slot = p_slot
	if notice_bar != null:
		notice_bar.bind_feed(notice_feed, player_slot)


func _on_bubble_deed(deed: Dictionary) -> void:
	if notice_feed == null or notice_bar == null:
		return
	var d_slot: int = int(deed.get("slot", -1))
	if d_slot != player_slot:
		return
	var kind_name := String(deed.get("kind_name", "")).strip_edges()
	if kind_name == "":
		return
	var wit: Array = deed.get("witnesses", []) as Array
	var setl_id := 0
	if scene != null and scene.get("bubble") != null and scene.bubble.get("store") != null:
		setl_id = int(scene.bubble.store.settlement_id)
	var ctx := {
		"is_actor": true,
		"witnessed": not wit.is_empty(),
		"caught": not wit.is_empty(),
		"settlement_id": setl_id,
		"player_settlement_id": setl_id,
		"in_settlement": true,
		"tick": int(deed.get("tick", 0)),
		"now_ms": int(round(_time * 1000.0)),
		"player_caused": true,
	}
	notice_feed.push_deed(player_slot, kind_name, ctx)
	notice_bar.poll(int(round(_time * 1000.0)))


func _layout() -> void:
	if _root == null:
		return
	var vs := _viewport_size()
	var vh := int(round(vs.y))
	_fs = SkinLib.body_font_size(vh, 1.0)
	active_theme = SkinLib.build_theme(active_skin_id, 1.0, vh)
	_root.theme = active_theme

	# Bottom-left vitals plate
	_vitals_panel.reset_size()
	var v_sz := _vitals_panel.get_combined_minimum_size()
	var v_pos := Vector2(20.0, vs.y - v_sz.y - 18.0)
	_vitals_panel.position = v_pos
	_vitals_panel.size = v_sz
	bars_top = v_pos.y - 10.0

	# Spell/stance pill neatly aligned to the right of the vitals plate at the bottom edge
	_spell_panel.reset_size()
	var sp_sz := _spell_panel.get_combined_minimum_size()
	_spell_panel.position = Vector2(v_pos.x + v_sz.x + 12.0, vs.y - sp_sz.y - 18.0)

	# Center crosshair + interaction prompt (snug-fitted to text width when populated)
	_cross.position = vs * 0.5
	_fit_prompt()

	# Top-right clock plate
	_clock_panel.reset_size()
	var clk_min := _clock_panel.get_combined_minimum_size()
	var clk_w := maxf(clk_min.x, 220.0)
	_clock_panel.size = Vector2(clk_w, clk_min.y)
	_clock_panel.position = Vector2(vs.x - clk_w - 20.0, 14.0)

	# Top-left opening hook + caption log
	_pin.position = Vector2(20.0, 14.0)
	_pin.size = Vector2(vs.x * 0.46, 0.0)
	_log.position = Vector2(20.0, 14.0)
	_log.size = Vector2(vs.x * 0.46, vs.y * 0.30)
	_place_log()

	# Bottom-center controls help (above the vitals plate)
	var help_w: float = clampf(vs.x * 0.62, 680.0, 1020.0)
	_help.size = Vector2(help_w, 0.0)
	var help_h: float = maxf(float(_help.get_content_height()) + 28.0, float(_fs) * 5.6)
	_help.position = Vector2((vs.x - help_w) * 0.5, minf(vs.y * 0.62, bars_top - help_h - 14.0))

	# Bottom-right Arrival Horizon parchment card
	_layout_horizon()


func _label(t: String, size: int, font: Font = null, col: Color = Color(0.93, 0.89, 0.83)) -> Label:
	var l := Label.new()
	l.text = t
	if font != null:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.90))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _prompts_suppressed() -> bool:
	if scene == null:
		return false
	if scene.menu != null and scene.menu.visible and not bool(scene.menu.get("keep_prompts")):
		return true
	if scene.panel != null and scene.panel.visible:
		return true
	var wh: Variant = scene.get("world_hud")
	if wh != null and (
		(wh.has_method(&"is_screens_open") and bool(wh.is_screens_open()))
		or (wh.has_method(&"is_dev_console_open") and bool(wh.is_dev_console_open()))
	):
		return true
	return false


func _fit_prompt() -> void:
	if _prompt == null:
		return
	var vs := _viewport_size()
	_prompt.reset_size()
	var min_sz := _prompt.get_combined_minimum_size()
	var max_w := clampf(vs.x * 0.54, 360.0, 760.0)
	var pw := clampf(min_sz.x, 120.0, max_w)
	var ph := maxf(min_sz.y, float(_fs) * 1.9)
	_prompt.size = Vector2(pw, ph)
	_prompt.position = Vector2((vs.x - pw) * 0.5, vs.y * 0.5 + 28.0)


func _sync_prompt_style() -> void:
	if _prompt == null:
		return
	var has_txt: bool = _prompt.visible and _prompt.text.strip_edges() != ""
	_prompt.add_theme_stylebox_override("normal", _prompt_sb if has_txt else _prompt_empty_sb)
	if has_txt:
		_fit_prompt()


## The pause menu opened or closed: hide ALL world prompts, crosshair, help overlay and toasts while paused,
## and restore normal prompt updates cleanly on resume (respecting dialogue / downed state).
func world_prompts(on: bool) -> void:
	var pause_active: bool = scene != null and scene.menu != null and scene.menu.visible and not bool(scene.menu.get("keep_prompts"))
	var show_world: bool = on and not _prompts_suppressed()
	_prompt.visible = show_world
	var actor: RigActor = scene.local_actor() if scene != null and scene.has_method("local_actor") else null
	_cross.visible = show_world and (actor == null or not actor.is_down())
	if not show_world:
		_prompt.text = ""
	_sync_prompt_style()
	if _horizon_panel != null:
		var want_h := bool(_horizon_data.get("visible", false)) and String(_horizon_data.get("text", "")).strip_edges() != ""
		_horizon_panel.visible = show_world and want_h
		if _horizon_panel.visible:
			_layout_horizon()
	if notice_bar != null:
		notice_bar.set_suppressed(_prompts_suppressed())
	if pause_active:
		if not _paused_ui:
			_help_before_pause = _help.visible
			_paused_ui = true
		_help.visible = false
	elif _paused_ui:
		_paused_ui = false
		_help.visible = _help_before_pause and not (scene != null and scene.panel != null and scene.panel.visible)
		_help_before_pause = false
	if show_world and actor != null:
		update_from(actor, 0.0)


func toggle_help() -> void:
	_help.visible = not _help.visible


## The arrival lines (opening hook, dusk): pinned at the top for PIN_S so the room's first tells and barks
## cannot scroll them away before they are read.
func pin_opening(lines: Array) -> void:
	var out := []
	for l in lines:
		if String(l).strip_edges() != "":
			out.append("[color=#e8d29c]%s[/color]" % String(l).replace("[", "("))
	_pin.text = "\n".join(out)
	_pin_t = _time
	_place_log.call_deferred()


func _place_log() -> void:
	_log.position.y = 14.0 + (_pin.get_content_height() + 10.0 if _pin.visible and _pin.text != "" else 0.0)


## The dialogue panel opened or closed: hide controls help, world prompt, crosshair, and toasts during dialogue.
func dialogue_open(on: bool) -> void:
	if on:
		_help.visible = false
		_prompt.visible = false
		_prompt.text = ""
		_sync_prompt_style()
		_cross.visible = false
		if _horizon_panel != null:
			_horizon_panel.visible = false
		if notice_bar != null:
			notice_bar.set_suppressed(true)
	else:
		world_prompts(true)


func add_caption(text: String, kind: String) -> void:
	if text.strip_edges() == "":
		return
	_lines.append({t = _time, text = text, kind = kind})
	if _lines.size() > LOG_LINES:
		_lines = _lines.slice(_lines.size() - LOG_LINES)
	_render_log()


func _render_log() -> void:
	var out := []
	for l: Dictionary in _lines:
		var col: String = {
			"bark": "#ece4d4",
			"tell": "#c8b996",
			"deed": "#ebb26c",
			"world": "#e0b840",
			"defeat": "#e87868",
			"opening": "#e8d29c",
			"refusal": "#b8a88e",
			"event": "#e0b840",
			"ui": "#c8b996",
		}.get(String(l.kind), "#ece4d4")
		var age := _time - float(l.t)
		var alpha := clampf(1.0 - (age - 9.0) / 3.0, 0.0, 1.0)
		if alpha <= 0.0:
			continue
		out.append("[color=%s%02x]%s[/color]" % [col, int(alpha * 255.0), String(l.text).replace("[", "(")])
	_log.text = "\n".join(out)


func update_from(a: RigActor, delta: float) -> void:
	if delta > 0.0:
		_time += delta
		if int(_time * 4.0) != int((_time - delta) * 4.0):
			_render_log()
			if _pin_t >= 0.0 and _pin.visible:
				var age := _time - _pin_t
				_pin.modulate.a = clampf(1.0 - (age - (PIN_S - 3.0)) / 3.0, 0.0, 1.0)
				if age >= PIN_S:
					_pin.visible = false
					_place_log()
	var b = scene.bubble
	var w: Dictionary = b.magic.will_of(a.actor_id)
	_set_bar("hp", a.vitals.hp / maxf(1.0, a.vitals.max_hp))
	_set_bar("st", a.vitals.stamina / maxf(1.0, a.vitals.max_stamina))
	_set_bar("will", float(w.cur) / maxf(1.0, float(w.max)))
	var sp: Dictionary = scene.SPELLS[scene.spell]
	_spell.text = "%s  ·  stance %s  ·  %s" % [sp.name, String(a.stance), String(a.input_style)]
	_spell.add_theme_color_override("font_color", sp.color)
	var st = b.store
	var t: int = st.tick
	_clock.text = "Day %d  %02d:%02d\nthe Sunken Flagon" % [st.day_of(t), st.hour_of(t), t % 60]
	var vs := _viewport_size()
	var clk_min := _clock_panel.get_combined_minimum_size()
	var clk_w := maxf(clk_min.x, 220.0)
	_clock_panel.size = Vector2(clk_w, clk_min.y)
	_clock_panel.position = Vector2(vs.x - clk_w - 20.0, 14.0)
	var sp_min := _spell_panel.get_combined_minimum_size()
	_spell_panel.size = sp_min
	_spell_panel.position.y = vs.y - sp_min.y - 18.0

	var it: Dictionary = scene.interaction()
	var txt := ""
	match String(it.get("kind", "")):
		"npc":
			txt = "E  Talk to %s      T  Lift %s's purse" % [it.name, it.name]
		"door":
			txt = "E  %s door%s" % ["Close" if it.open else "Open", " (locked)" if it.locked else ""]
		"strongbox":
			txt = "T  Take the takings from %s" % it.name
		"hearth":
			txt = "E  Warm by %s" % it.name
		"well":
			txt = "E  Draw water from %s" % it.name
		"thatch":
			txt = "E  Inspect %s" % it.name
	if a.is_down():
		txt = "You are down."
	# World prompts, reticle, Arrival Horizon card, and notice toasts are for the world: never while paused or in a modal.
	var sup := _prompts_suppressed()
	if notice_bar != null:
		notice_bar.set_suppressed(sup)
	if sup:
		_prompt.text = ""
		_prompt.visible = false
		_sync_prompt_style()
		_cross.visible = false
		if _horizon_panel != null:
			_horizon_panel.visible = false
		if scene.menu != null and scene.menu.visible and not bool(scene.menu.get("keep_prompts")):
			_help.visible = false
	else:
		_prompt.text = txt
		_prompt.visible = true
		_sync_prompt_style()
		_cross.visible = not a.is_down()
		if _horizon_panel != null:
			var want_h := bool(_horizon_data.get("visible", false)) and String(_horizon_data.get("text", "")).strip_edges() != ""
			_horizon_panel.visible = want_h and not a.is_down()


func _set_bar(k: String, f: float) -> void:
	var e: Array = _bars[k]
	var trough: Control = e[0]
	var fill: ColorRect = e[1]
	var w := maxf(trough.size.x, trough.custom_minimum_size.x)
	fill.size.x = maxf(0.0, (w - 4.0) * clampf(f, 0.0, 1.0))

