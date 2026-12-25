extends RefCounted
## Loader and theme builder for the checked-in UI art (game/ui/textures, made by tools/ui_art/gen_ui_art.py).
## The four realm materials (docs/UI_GODOT_AUDIT_SPEC.md 2.4):
##   hud_iron    HUD, captions, toasts, hints, prompts, interaction cards
##   forge_iron  crafting
##   menu_gilt   pause, settings, journeys, character, co-op, credits
##   manuscript  journal, map, codex, chronicle, notice board
## Every frame, button, tab and slider is a nine-slice cut from drawn art; nothing here is a flat box with a border.
## Stateless cached resource factory; no player singletons, no RNG.

const NineSlice := preload("res://ui/kit/ui_nine_slice.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const SkinLib := preload("res://ui/ui_skin.gd")

const TEX_DIR := "res://ui/textures/"
const HUD := "hud_iron"  # theme-lint: ok (the folder of the HUD's drawn art, not a word shown)
const MATERIALS: PackedStringArray = ["hud_iron", "forge_iron", "menu_gilt", "manuscript"]

const FONT_TITLE := "res://fonts/IMFellEnglishSC-Regular.ttf"
const FONT_BODY := "res://fonts/EBGaramond-Regular.ttf"
const FONT_BODY_ITALIC := "res://fonts/EBGaramond-Italic.ttf"
const FONT_BODY_SEMI := "res://fonts/EBGaramond-SemiBold.ttf"
const FONT_LABEL := "res://fonts/Cinzel-SemiBold.ttf"

## ground, ink, muted ink, accent (label ink), primary button fill, primary ink, frame, button prefix, recess, tab prefix
const PALETTES := {
	"menu_gilt": {
		ground = Color("#210709"), ink = Color("#f2e6c8"), muted = Color("#d6c39c"), accent = Color("#e6bc66"),
		primary = Color("#7e1a1c"), primary_ink = Color("#fff4dc"), button_ground = Color("#2c1210"),
		frame = "menu_gilt/frame", button = "menu_gilt/plaque", recess = "menu_gilt/recess",
		tab = "menu_gilt/pennant", register = "regal",
	},
	"forge_iron": {
		ground = Color("#1d1f23"), ink = Color("#ece4d4"), muted = Color("#b9b2a4"), accent = Color("#f0a05a"),
		primary = Color("#7a3410"), primary_ink = Color("#fff0dc"), button_ground = Color("#26282c"),
		frame = "forge_iron/plate", button = "forge_iron/button", recess = "forge_iron/recess",
		tab = "forge_iron/tab", register = "dark",
	},
	"manuscript": {
		ground = Color("#e9dcb9"), ink = Color("#2a1c10"), muted = Color("#57432c"), accent = Color("#8c2414"),
		primary = Color("#b9331f"), primary_ink = Color("#fff8e6"), button_ground = Color("#dccfa8"),
		frame = "manuscript/page", button = "manuscript/button", recess = "manuscript/recess",
		tab = "manuscript/tab", register = "whimsical",
	},
	"hud_iron": {
		ground = Color("#0a0806"), ink = Color("#f2e8d2"), muted = Color("#d8ccb0"), accent = Color("#e6c486"),
		primary = Color("#7a3410"), primary_ink = Color("#fff0dc"), button_ground = Color("#1b1c20"),
		frame = "hud_iron/wash", button = "forge_iron/button", recess = "hud_iron/keycap",
		tab = "forge_iron/tab", register = "dark",
	},
}

static var _meta: Dictionary = {}
static var _tex: Dictionary = {}
static var _themes: Dictionary = {}


static func clear_cache() -> void:
	_meta.clear()
	_tex.clear()
	_themes.clear()


static func _load_meta() -> void:
	if not _meta.is_empty():
		return
	var f := FileAccess.open(TEX_DIR + "ui_art.json", FileAccess.READ)
	if f == null:
		push_error("UiArt: missing %sui_art.json (run tools/ui_art/gen_ui_art.py)" % TEX_DIR)
		_meta = {"assets": {}}
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	_meta = parsed if parsed is Dictionary else {"assets": {}}


static func asset_names() -> PackedStringArray:
	_load_meta()
	var out := PackedStringArray()
	for k: String in (_meta.get("assets", {}) as Dictionary).keys():
		out.append(k)
	out.sort()
	return out


static func has(name: String) -> bool:
	_load_meta()
	return (_meta.get("assets", {}) as Dictionary).has(name)


static func meta(name: String) -> Dictionary:
	_load_meta()
	return (_meta.get("assets", {}) as Dictionary).get(name, {}) as Dictionary


## Texture for an art name such as "menu_gilt/frame". Raw checkouts read the PNG directly (no import cache
## needed, as UiSkin.load_font does); exported builds use the imported resource.
static func tex(name: String) -> Texture2D:
	if _tex.has(name):
		return _tex[name] as Texture2D
	var path := TEX_DIR + name + ".png"
	var out: Texture2D = null
	var abs_path := ProjectSettings.globalize_path(path)
	if not OS.has_feature("template") and FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			if img.get_format() != Image.FORMAT_RGBA8:
				img.convert(Image.FORMAT_RGBA8)
			img.generate_mipmaps()
			out = ImageTexture.create_from_image(img)
	if out == null and ResourceLoader.exists(path):
		out = ResourceLoader.load(path) as Texture2D
	if out == null:
		push_error("UiArt: missing texture %s" % path)
		var ph := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		ph.fill(Color(1, 0, 1, 1))
		out = ImageTexture.create_from_image(ph)
	_tex[name] = out
	return out


## Size of an art piece in du.
static func size_du(name: String) -> Vector2:
	var sz: Array = meta(name).get("size", [16, 16])
	return Vector2(float(sz[0]), float(sz[1]))


static func _v4(a: Variant, fallback: Vector4 = Vector4.ZERO) -> Vector4:
	if a is Array and (a as Array).size() == 4:
		return Vector4(float(a[0]), float(a[1]), float(a[2]), float(a[3]))
	return fallback


## Nine-slice StyleBox for an art name. opts: scale (float), modulate (Color), content (Vector4 du, overrides the
## art's own content margin), expand (Vector4 du), no_ground (bool), draw_center (bool).
const WASH := "hud_iron/wash"
const WASH_RIM := 16.0                 # du of its fade above and below, before it is dark enough to read on


static func slice(name: String, opts: Dictionary = {}) -> StyleBox:
	var m := meta(name)
	var sb := NineSlice.new()
	sb.texture = tex(name)
	sb.tex_scale = 1.0 / float(_meta.get("px_per_du", 2))
	sb.margin = _v4(m.get("margin", null))
	sb.period = float(m.get("period", 0.0))
	sb.tile_x = bool(m.get("tile_x", true))
	sb.tile_y = bool(m.get("tile_y", true))
	sb.scale = float(opts.get("scale", 1.0))
	sb.modulate = opts.get("modulate", Color.WHITE)
	sb.expand = opts.get("expand", Vector4.ZERO)
	if name == WASH and not opts.has("expand") and opts.has("content"):       # it fades out over its rim: the words stand on the full of it
		var c: Vector4 = opts["content"]
		sb.expand = Vector4(0.0, maxf(0.0, WASH_RIM - c.y * sb.scale), 0.0, maxf(0.0, WASH_RIM - c.w * sb.scale))
	sb.draw_center = bool(opts.get("draw_center", true))
	if m.has("ground") and not bool(opts.get("no_ground", false)):
		sb.ground = tex(String(m["ground"]))
		sb.ground_scale = sb.tex_scale
		sb.ground_inset = float(m.get("ground_inset", 0.0))
	var content: Vector4 = opts.get("content", _v4(m.get("content", null), sb.margin))
	sb.content_margin_left = content.x * sb.scale
	sb.content_margin_top = content.y * sb.scale
	sb.content_margin_right = content.z * sb.scale
	sb.content_margin_bottom = content.w * sb.scale
	return sb


## A TextureRect showing one art piece at its du size (times `scale`). Mouse-transparent.
static func image(name: String, scale: float = 1.0, modulate: Color = Color.WHITE) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex(name)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.custom_minimum_size = size_du(name) * scale
	tr.size = tr.custom_minimum_size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.modulate = modulate
	return tr


static func palette(material: String) -> Dictionary:
	return PALETTES.get(material, PALETTES["menu_gilt"]) as Dictionary


static func ink(material: String) -> Color:
	return palette(material)["ink"]


static func accent(material: String) -> Color:
	return palette(material)["accent"]


## Outline + shadow that keep HUD text at 4.5:1 over sky and snow without a box behind it.
static func outline_label(lbl: Control, size_px: int = 4) -> void:
	lbl.add_theme_constant_override(&"outline_size", size_px)
	lbl.add_theme_color_override(&"font_outline_color", Color(0.03, 0.025, 0.02, 0.92))
	lbl.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.55))
	lbl.add_theme_constant_override(&"shadow_offset_x", 0)
	lbl.add_theme_constant_override(&"shadow_offset_y", 1)


## Theme for one realm material. Carries the same type variations as UiSkin.build_theme (TitleLabel,
## SubtitleLabel, SectionLabel, PrimaryButton, FlatChoiceButton, InnerRecessPanel) plus TabButton,
## TabButtonActive, TextLinkButton, LeafPanel, CardPanel and SelectedCardPanel, so a screen built against a culture skin can wear a realm material.
static func theme(material: String, text_scale: float = 1.0) -> Theme:
	var mat := material if PALETTES.has(material) else "menu_gilt"
	var ts := Metrics.text_scale(text_scale)
	var key := "%s|%.3f" % [mat, ts]
	if _themes.has(key):
		return _themes[key] as Theme
	var p: Dictionary = PALETTES[mat]
	var ink_c: Color = p["ink"]
	var muted: Color = p["muted"]
	var accent_c: Color = p["accent"]
	var ground: Color = p["ground"]
	var body := SkinLib.load_font(FONT_BODY)
	var body_it := SkinLib.load_font(FONT_BODY_ITALIC)
	var body_semi := SkinLib.load_font(FONT_BODY_SEMI)
	var title := SkinLib.load_font(FONT_TITLE)
	var label := SkinLib.tracked_font(FONT_LABEL, 1)
	var body_px := Metrics.font(20, ts, Metrics.FLOOR_BODY)
	var label_px := Metrics.font(15, ts)
	var title_px := Metrics.font(30, ts)
	var btn_px := Metrics.font(16, ts, Metrics.FLOOR_BODY)

	var th := Theme.new()
	th.default_font = body
	th.default_font_size = body_px
	th.set_meta("skin_id", mat)
	th.set_meta("realm_material", mat)
	th.set_meta("register", p["register"])
	th.set_meta("ground_color", ground)
	th.set_meta("ink_color", ink_c)
	th.set_meta("muted_ink_color", muted)
	th.set_meta("accent_color", accent_c)
	th.set_meta("metal_color", accent_c)
	th.set_meta("body_contrast", SkinLib.contrast_ratio(ink_c, ground))
	th.set_meta("upright_text", true)
	th.set_meta("content_margin", int(_v4(meta(String(p["frame"])).get("content", null)).x))

	var panel := slice(String(p["frame"]))
	th.set_stylebox("panel", "PanelContainer", panel)
	th.set_stylebox("panel", "Panel", panel)
	th.set_type_variation("InnerRecessPanel", "PanelContainer")
	th.set_stylebox("panel", "InnerRecessPanel", slice(String(p["recess"])))
	th.set_type_variation("CardPanel", "PanelContainer")
	th.set_stylebox("panel", "CardPanel", slice("menu_gilt/card") if mat == "menu_gilt" else slice(String(p["recess"])))
	# The chosen card of a set (a realm, a saved journey, an origin): heavier moulding, lit from inside.
	th.set_type_variation("SelectedCardPanel", "PanelContainer")
	th.set_stylebox("panel", "SelectedCardPanel", slice("menu_gilt/card_selected") if mat == "menu_gilt" else slice(String(p["recess"])))
	th.set_type_variation("LeafPanel", "PanelContainer")
	th.set_stylebox("panel", "LeafPanel", slice("manuscript/leaf" if mat == "manuscript" else "menu_gilt/leaf"))

	th.set_font("font", "Label", body)
	th.set_font_size("font_size", "Label", body_px)
	th.set_color("font_color", "Label", ink_c)
	th.set_type_variation("TitleLabel", "Label")
	th.set_font("font", "TitleLabel", title)
	th.set_font_size("font_size", "TitleLabel", title_px)
	th.set_color("font_color", "TitleLabel", accent_c if mat != "manuscript" else ink_c)
	th.set_type_variation("SubtitleLabel", "Label")
	th.set_font("font", "SubtitleLabel", body_it)
	th.set_font_size("font_size", "SubtitleLabel", maxi(Metrics.FLOOR_BODY, body_px - 2))
	th.set_color("font_color", "SubtitleLabel", muted)
	th.set_type_variation("SectionLabel", "Label")
	th.set_font("font", "SectionLabel", label)
	th.set_font_size("font_size", "SectionLabel", label_px)
	th.set_color("font_color", "SectionLabel", accent_c)
	th.set_type_variation("RunicBandLabel", "Label")
	th.set_font("font", "RunicBandLabel", SkinLib.tracked_font(SkinLib.FONT_RUNIC, 4))
	th.set_font_size("font_size", "RunicBandLabel", maxi(14, body_px - 1))
	th.set_color("font_color", "RunicBandLabel", accent_c)
	th.set_type_variation("HeadingLabel", "Label")
	th.set_font("font", "HeadingLabel", title)
	th.set_font_size("font_size", "HeadingLabel", Metrics.font(22, ts))
	th.set_color("font_color", "HeadingLabel", ink_c)

	th.set_font("normal_font", "RichTextLabel", body)
	th.set_font("italics_font", "RichTextLabel", body_it)
	th.set_font("bold_font", "RichTextLabel", body_semi)
	th.set_font("bold_italics_font", "RichTextLabel", body_it)
	for k: String in ["normal_font_size", "italics_font_size", "bold_font_size", "bold_italics_font_size"]:
		th.set_font_size(k, "RichTextLabel", body_px)
	th.set_color("default_color", "RichTextLabel", ink_c)

	var bp := String(p["button"])
	var btn_ink := ink_c if mat != "manuscript" else Color("#2a1c10")
	_button_set(th, "Button", bp, "", label, btn_px, btn_ink, muted)
	th.set_type_variation("PrimaryButton", "Button")
	_button_set(th, "PrimaryButton", bp, "_primary", label, btn_px, p["primary_ink"], muted)
	if not has(bp + "_primary_pressed"):   # the pressed art is the plain button's, so its ink is too
		th.set_color("font_pressed_color", "PrimaryButton", btn_ink)
		th.set_color("font_hover_pressed_color", "PrimaryButton", btn_ink)
	# Words on the lit line (the gilt glow behind a hovered or focused text button): the brightest ink on the
	# dark materials, the rubric red on the page. Measured by ui/tests/test_ui_skin.gd (kit contrast).
	var lit_ink: Color = accent_c if mat == "manuscript" else (p["primary_ink"] as Color)
	# Menu line: text only; the chosen line carries a glow (gilt) or an underline rule.
	th.set_type_variation("FlatChoiceButton", "Button")
	th.set_font("font", "FlatChoiceButton", title)
	th.set_font_size("font_size", "FlatChoiceButton", Metrics.font(22, ts))
	th.set_color("font_color", "FlatChoiceButton", ink_c)
	for c: String in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		th.set_color(c, "FlatChoiceButton", lit_ink)
	th.set_color("font_disabled_color", "FlatChoiceButton", Color(muted.r, muted.g, muted.b, 0.6))
	var glow := slice("menu_gilt/line_glow", {content = Vector4(18, 6, 18, 6)})
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 18
	empty.content_margin_right = 18
	empty.content_margin_top = 6
	empty.content_margin_bottom = 6
	th.set_stylebox("normal", "FlatChoiceButton", empty)
	th.set_stylebox("disabled", "FlatChoiceButton", empty)
	th.set_stylebox("hover", "FlatChoiceButton", glow)
	th.set_stylebox("focus", "FlatChoiceButton", glow)
	th.set_stylebox("pressed", "FlatChoiceButton", glow)

	# Text link: small words over a hairline rule, for the quiet entries beside a screen's main buttons.
	th.set_type_variation("TextLinkButton", "Button")
	th.set_font("font", "TextLinkButton", title)
	th.set_font_size("font_size", "TextLinkButton", Metrics.font(18, ts))
	th.set_color("font_color", "TextLinkButton", ink_c)
	for c: String in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		th.set_color(c, "TextLinkButton", lit_ink)
	th.set_color("font_disabled_color", "TextLinkButton", Color(muted.r, muted.g, muted.b, 0.6))
	var link_n := slice("menu_gilt/link")
	var link_h := slice("menu_gilt/link_hover")
	th.set_stylebox("normal", "TextLinkButton", link_n)
	th.set_stylebox("disabled", "TextLinkButton", link_n)
	th.set_stylebox("hover", "TextLinkButton", link_h)
	th.set_stylebox("focus", "TextLinkButton", link_h)
	th.set_stylebox("pressed", "TextLinkButton", link_h)

	# Tabs: cloth pennants (gilt), forged tabs (forge), page tabs (manuscript).
	var tp := String(p["tab"])
	var tab_ink: Color = Color("#f6ecd2") if mat != "manuscript" else Color("#2a1c10")
	for v: String in ["TabButton", "TabButtonActive"]:
		th.set_type_variation(v, "Button")
		th.set_font("font", v, label)
		th.set_font_size("font_size", v, Metrics.font(14, ts))
		for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
			th.set_color(c, v, tab_ink)
	var tab_hover := tp + ("_hover" if has(tp + "_hover") else "_active")
	th.set_stylebox("normal", "TabButton", slice(tp))
	th.set_stylebox("disabled", "TabButton", slice(tp))
	th.set_stylebox("hover", "TabButton", slice(tab_hover))
	th.set_stylebox("focus", "TabButton", slice(tab_hover))
	th.set_stylebox("pressed", "TabButton", slice(tp + "_active"))
	for st: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		th.set_stylebox(st, "TabButtonActive", slice(tp + "_active"))

	# OptionButton, LineEdit, SpinBox, popups
	_button_set(th, "OptionButton", bp, "", body, maxi(Metrics.FLOOR_BODY, body_px - 2), btn_ink, muted)
	th.set_font("font", "LineEdit", body)
	th.set_font_size("font_size", "LineEdit", maxi(Metrics.FLOOR_BODY, body_px - 2))
	th.set_color("font_color", "LineEdit", ink_c)
	th.set_color("font_placeholder_color", "LineEdit", Color(muted.r, muted.g, muted.b, 0.75))
	th.set_color("caret_color", "LineEdit", accent_c)
	var recess := slice(String(p["recess"]))
	th.set_stylebox("normal", "LineEdit", recess)
	th.set_stylebox("focus", "LineEdit", recess)
	th.set_stylebox("read_only", "LineEdit", recess)
	var popup := slice("menu_gilt/card" if mat != "manuscript" else "manuscript/leaf", {content = Vector4(10, 10, 10, 10)})
	th.set_stylebox("panel", "PopupMenu", popup)
	th.set_stylebox("panel", "PopupPanel", popup)
	th.set_stylebox("hover", "PopupMenu", slice("menu_gilt/line_glow") if mat != "manuscript" else slice("manuscript/recess"))
	th.set_font("font", "PopupMenu", body)
	th.set_font_size("font_size", "PopupMenu", maxi(Metrics.FLOOR_BODY, body_px - 2))
	var pop_ink: Color = Color("#f2e6c8") if mat != "manuscript" else Color("#2a1c10")
	th.set_color("font_color", "PopupMenu", pop_ink)
	th.set_color("font_hover_color", "PopupMenu", pop_ink)
	th.set_constant("v_separation", "PopupMenu", 8)
	th.set_stylebox("panel", "TooltipPanel", popup)
	th.set_color("font_color", "TooltipLabel", pop_ink)
	th.set_font("font", "TooltipLabel", body)
	th.set_font_size("font_size", "TooltipLabel", Metrics.FLOOR_BODY)

	# Sliders: a gilt groove with a ruby in a claw setting; switches: an emerald when on.
	th.set_stylebox("slider", "HSlider", slice("menu_gilt/slider_groove", {content = Vector4(0, 6, 0, 6)}))
	th.set_stylebox("grabber_area", "HSlider", slice("menu_gilt/slider_fill", {content = Vector4(0, 6, 0, 6)}))
	th.set_stylebox("grabber_area_highlight", "HSlider", slice("menu_gilt/slider_fill", {content = Vector4(0, 6, 0, 6)}))
	var gem_tex := _scaled_icon("menu_gilt/gem_ruby")
	th.set_icon("grabber", "HSlider", gem_tex)
	th.set_icon("grabber_highlight", "HSlider", gem_tex)
	th.set_icon("grabber_disabled", "HSlider", gem_tex)
	for cls: String in ["CheckButton"]:
		th.set_icon("checked", cls, _scaled_icon("menu_gilt/switch_on"))
		th.set_icon("unchecked", cls, _scaled_icon("menu_gilt/switch_off"))
		th.set_icon("checked_disabled", cls, _scaled_icon("menu_gilt/switch_on"))
		th.set_icon("unchecked_disabled", cls, _scaled_icon("menu_gilt/switch_off"))
		th.set_font("font", cls, body)
		th.set_font_size("font_size", cls, body_px)
		th.set_color("font_color", cls, ink_c)
		th.set_color("font_hover_color", cls, accent_c)
		th.set_color("font_pressed_color", cls, ink_c)
		th.set_color("font_hover_pressed_color", cls, accent_c)
		th.set_color("font_focus_color", cls, lit_ink)   # focus draws the lit line behind the words
		for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			th.set_stylebox(st, cls, StyleBoxEmpty.new())
		th.set_stylebox("focus", cls, slice("menu_gilt/line_glow"))

	th.set_stylebox("grabber", "VScrollBar", slice("menu_gilt/scroll_grabber"))
	th.set_stylebox("grabber_highlight", "VScrollBar", slice("menu_gilt/scroll_grabber"))
	th.set_stylebox("grabber_pressed", "VScrollBar", slice("menu_gilt/scroll_grabber"))
	var sb_track := StyleBoxEmpty.new()
	sb_track.content_margin_left = 5
	sb_track.content_margin_right = 5
	th.set_stylebox("scroll", "VScrollBar", sb_track)

	var sep := StyleBoxLine.new()
	sep.color = Color(accent_c.r, accent_c.g, accent_c.b, 0.55)
	sep.thickness = 1
	th.set_stylebox("separator", "HSeparator", sep)
	th.set_constant("separation", "HSeparator", 12)
	th.set_stylebox("background", "ProgressBar", slice("menu_gilt/slider_groove"))
	th.set_stylebox("fill", "ProgressBar", slice("menu_gilt/slider_fill"))
	th.set_color("font_color", "ProgressBar", ink_c)
	_themes[key] = th
	return th


static func _button_set(th: Theme, type: String, prefix: String, variant: String, font: Font, size: int,
		ink_c: Color, muted: Color) -> void:
	th.set_font("font", type, font)
	th.set_font_size("font_size", type, size)
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		th.set_color(c, type, ink_c)
	th.set_color("font_disabled_color", type, Color(muted.r, muted.g, muted.b, 0.7))
	var normal := prefix + variant
	var hover := prefix + variant + "_hover"
	var pressed := prefix + "_pressed"
	var disabled := prefix + "_disabled"
	th.set_stylebox("normal", type, slice(normal))
	th.set_stylebox("hover", type, slice(hover if has(hover) else normal))
	th.set_stylebox("focus", type, slice(hover if has(hover) else normal))
	th.set_stylebox("pressed", type, slice(pressed if has(pressed) else normal))
	th.set_stylebox("disabled", type, slice(disabled if has(disabled) else normal))


## Theme icons draw at the texture's size, so the 2x art gets a du size override (stays sharp at 4K).
static func _scaled_icon(name: String) -> Texture2D:
	var key := "icon|" + name
	if _tex.has(key):
		return _tex[key] as Texture2D
	var src := tex(name)
	var img := src.get_image()
	if img == null:
		return src
	if img.is_compressed():
		img.decompress()
	var out := ImageTexture.create_from_image(img)
	var sz := size_du(name)
	out.set_size_override(Vector2i(int(sz.x), int(sz.y)))
	_tex[key] = out
	return out
