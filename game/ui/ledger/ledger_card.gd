extends RefCounted
## One panel-model card (UiPanelModel.card: {id, title, lines, status, enabled, reason}) drawn as a leaf of the
## Realm Ledger: a recessed card with its title, a status badge, its lines, the reason it is shut when it is, and a
## row of verbs. docs/UI_STYLE.md: text upright and wrapped (never clipped), body text at least 4.5:1 on the card's
## own ground, and the status never told by colour alone: every badge carries the model's mark (a shape of its own)
## and its word, and the tone only tints them.
##
## Stateless builder; no player singletons, no RNG. The card's verbs are handed in by the page (LedgerPage), which
## routes them through the bound model (CommandBus); nothing here touches a simulation.

const Page := preload("res://ui/screens/hub_page.gd")
const WholeWords := preload("res://ui/kit/whole_words.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const Art := preload("res://ui/kit/ui_art.gd")

## Tone -> base ink before it is held to the card's ground. Tones are skin roles (UiPanelModel.STATUS); the inks
## are the verdigris, ochre, madder, lapis and slate of the realm's dyes, pushed light or dark per ground until they
## read at TONE_TARGET.
const TONE_INKS := {
	"good": Color(0.25, 0.49, 0.29),  # theme-lint: ok (skin-neutral status tone, held to the ground per skin)
	"caution": Color(0.72, 0.47, 0.12),  # theme-lint: ok (skin-neutral status tone, held to the ground per skin)
	"danger": Color(0.66, 0.2, 0.16),  # theme-lint: ok (skin-neutral status tone, held to the ground per skin)
	"info": Color(0.23, 0.37, 0.56),  # theme-lint: ok (skin-neutral status tone, held to the ground per skin)
	"muted": Color(0.45, 0.42, 0.38),  # theme-lint: ok (skin-neutral status tone, held to the ground per skin)
}
const TONE_TARGET := 4.8
const BUTTON_MIN_W := 120.0


## The colour of a tone on `ground`: the tone's dye held to TONE_TARGET over the ground and a fifth-darker recess.
static func tone_ink(tone: String, ground: Color) -> Color:
	var base: Color = TONE_INKS.get(tone, TONE_INKS["muted"])
	return Page.hold_ink(base, [ground, ground.darkened(0.2)], TONE_TARGET)


## The colour a card's text sits on, for `th` (the card's recessed panel, else the page panel).
static func card_ground(th: Theme, material: String) -> Color:
	if th != null:
		for pair: Array in [["panel", "CardPanel"], ["panel", "InnerRecessPanel"], ["panel", "PanelContainer"]]:
			if th.has_stylebox(pair[0], pair[1]):
				var g: Variant = ground_of(th.get_stylebox(pair[0], pair[1]))
				if g != null:
					return g as Color
	return Art.palette(material)["ground"] as Color


## The colour a stylebox paints behind its text (null when it paints none): hub_page's reading for flat and texture
## boxes, and for the drawn nine-slice art (UiNineSlice) the flat ground, else the mean of its ground tile, else the
## mean of its texture's centre, each under its tint.
static func ground_of(sb: StyleBox) -> Variant:
	if sb == null:
		return null
	var g: Variant = Page._ground_of(sb)
	if g != null:
		return g
	var tile: Variant = sb.get(&"ground")
	if tile is Texture2D:
		var m: Variant = _mean(tile as Texture2D, 0.0, 1.0)
		if m != null:
			var gm: Variant = sb.get(&"ground_modulate")
			var tint: Color = gm if gm is Color else Color.WHITE
			return Color((m as Color).r * tint.r, (m as Color).g * tint.g, (m as Color).b * tint.b, 1.0)
	var tex: Variant = sb.get(&"texture")
	if tex is Texture2D and bool(sb.get(&"draw_center") if sb.get(&"draw_center") != null else true):
		var m2: Variant = _mean(tex as Texture2D, 0.35, 0.65)
		if m2 != null:
			var md: Variant = sb.get(&"modulate")
			var tint2: Color = md if md is Color else Color.WHITE
			return Color((m2 as Color).r * tint2.r, (m2 as Color).g * tint2.g, (m2 as Color).b * tint2.b, 1.0)
	return null


static func _mean(tex: Texture2D, lo: float, hi: float) -> Variant:
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img = img.duplicate()
		if img.decompress() != OK:
			return null
	var w := img.get_width()
	var h := img.get_height()
	var acc := Color(0, 0, 0, 0)
	var n := 0
	for yi: int in 11:
		for xi: int in 11:
			var fx := lo + (hi - lo) * float(xi) / 10.0
			var fy := lo + (hi - lo) * float(yi) / 10.0
			var px := img.get_pixel(clampi(int(w * fx), 0, w - 1), clampi(int(h * fy), 0, h - 1))
			if px.a > 0.5:
				acc += px
				n += 1
	return acc / float(n) if n > 0 else null


## A status badge: the mark and the word side by side, both in the tone's ink. Named so tests and pad focus can find
## its parts. An empty status draws nothing (returns null).
static func badge(st: Dictionary, ground: Color, text_scale: float) -> HBoxContainer:
	if st.is_empty():
		return null
	var ink := tone_ink(String(st.get("tone", "muted")), ground)
	var row := HBoxContainer.new()
	row.name = "Badge"
	row.add_theme_constant_override(&"separation", 6)
	row.size_flags_horizontal = Control.SIZE_SHRINK_END
	var mark := Label.new()
	mark.name = "Mark"
	mark.text = String(st.get("mark", ""))
	mark.add_theme_color_override(&"font_color", ink)
	mark.add_theme_font_size_override(&"font_size", Page.body_px(text_scale))
	row.add_child(mark)
	var word := Label.new()
	word.name = "Word"
	word.text = String(st.get("word", ""))
	word.add_theme_color_override(&"font_color", ink)
	word.add_theme_font_size_override(&"font_size", Page.label_px(text_scale) + 2)
	row.add_child(word)
	row.set_meta(&"tone", String(st.get("tone", "")))
	row.set_meta(&"ground", ground)
	return row


## A wrapping label is never narrower than its longest word (larger text would break the word in two).
static func keep_words_whole(l: Label) -> void:
	if l == null or not is_instance_valid(l):
		return
	var f := l.get_theme_font(&"font")
	var fs := l.get_theme_font_size(&"font_size")
	if f == null:
		return
	var w := 0.0
	for word: String in l.text.split(" ", false):
		w = maxf(w, f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var sb := l.get_theme_stylebox(&"normal")
	w += sb.get_minimum_size().x if sb != null else 0.0
	if w > l.custom_minimum_size.x:
		l.custom_minimum_size.x = ceilf(w) + 1.0


## Builds the card. `verbs`: [{id: String, text: String, enabled: bool}]; `on_verb` is called with (card, verb_id).
static func build(card: Dictionary, th: Theme, material: String, text_scale: float, verbs: Array, on_verb: Callable) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "Card_%s" % _node_safe(String(card.get("id", "card")))
	panel.theme_type_variation = &"CardPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.set_meta(&"card_id", String(card.get("id", "")))
	var ground := card_ground(th, material)
	var col := VBoxContainer.new()
	col.name = "Column"
	col.add_theme_constant_override(&"separation", 4)
	panel.add_child(col)

	var head := HBoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override(&"separation", 12)
	col.add_child(head)
	var title := Page.line(String(card.get("title", "")), "HeadingLabel")
	title.name = "Title"
	head.add_child(title)
	title.ready.connect(func() -> void: keep_words_whole(title), CONNECT_ONE_SHOT)
	var st: Dictionary = card.get("status", {}) if card.get("status") is Dictionary else {}
	var b := badge(st, ground, text_scale)
	if b != null:
		head.add_child(b)

	var lines: Array = card.get("lines", []) if card.get("lines") is Array else []
	var i := 0
	for ln_v: Variant in lines:
		var text := VoiceWords.say(String(ln_v).strip_edges())
		if text == "":
			continue
		var ln := Page.line(text)
		ln.name = "Line%d" % i
		ln.add_theme_font_size_override(&"font_size", Page.body_px(text_scale))
		col.add_child(ln)
		i += 1

	var reason := VoiceWords.say(String(card.get("reason", "")).strip_edges())
	# "Can't afford" on the badge and "You can't afford that yet." under it say one thing.
	var badge_words := String(st.get("word", "")).to_lower()
	var said_already := badge_words.contains(" ") and reason.to_lower().contains(badge_words)
	if not bool(card.get("enabled", true)) and reason != "" and not said_already:
		var rl := Page.line(reason)
		rl.name = "Reason"
		rl.add_theme_font_size_override(&"font_size", Page.body_px(text_scale))
		rl.add_theme_color_override(&"font_color", tone_ink("caution", ground))
		col.add_child(rl)

	if not verbs.is_empty():
		var row := HFlowContainer.new()
		row.name = "Verbs"
		row.add_theme_constant_override(&"h_separation", 8)
		row.add_theme_constant_override(&"v_separation", 6)
		col.add_child(row)
		for v_v: Variant in verbs:
			var v: Dictionary = v_v
			var btn := Button.new()
			btn.name = "Verb_%s" % _node_safe(String(v.get("id", "")))
			btn.text = String(v.get("text", ""))
			btn.focus_mode = Control.FOCUS_ALL
			btn.disabled = not bool(v.get("enabled", true))
			btn.custom_minimum_size = Vector2(BUTTON_MIN_W, 0)
			btn.add_theme_font_size_override(&"font_size", Page.button_px(text_scale))
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # a long verb wraps at large text, its words whole
			WholeWords.keep(btn)
			btn.set_meta(&"verb_id", String(v.get("id", "")))
			var vid := String(v.get("id", ""))
			var c := card
			btn.pressed.connect(func() -> void: on_verb.call(c, vid))
			row.add_child(btn)
	return panel


## One choice of a set (a school, a form, an order) as a plaque: the card's name on its own verb, the chosen one lit and
## carrying the chosen mark. A set of these reads as one row to pick from, not as a page of cards.
static func build_choice(card: Dictionary, text_scale: float, verbs: Array, on_verb: Callable) -> Control:
	var holder := MarginContainer.new()
	holder.name = "Card_%s" % _node_safe(String(card.get("id", "card")))
	holder.set_meta(&"card_id", String(card.get("id", "")))
	var st: Dictionary = card.get("status", {}) if card.get("status") is Dictionary else {}
	var btn := Button.new()
	var name_s := String(card.get("title", ""))
	name_s = name_s.left(1).to_upper() + name_s.substr(1)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override(&"font_size", Page.button_px(text_scale))
	var tip := PackedStringArray([String(st.get("word", ""))])
	for ln: Variant in card.get("lines", []):
		tip.append(String(ln))
	btn.tooltip_text = "\n".join(tip)
	var chosen := bool(card.get("chosen", card.get("selected", false)))
	btn.text = ("%s  %s" % [String(st.get("mark", "")), name_s]) if chosen else name_s
	if chosen:
		btn.theme_type_variation = &"PrimaryButton"
	if verbs.is_empty():
		btn.name = "Chosen"
	else:
		var v: Dictionary = verbs[0]
		var vid := String(v.get("id", ""))
		btn.name = "Verb_%s" % _node_safe(vid)
		btn.disabled = not bool(v.get("enabled", true))
		btn.set_meta(&"verb_id", vid)
		btn.pressed.connect(func() -> void: on_verb.call(card, vid))
	holder.add_child(btn)
	return holder


static func _node_safe(s: String) -> String:
	var out := ""
	for ch: String in s:
		out += ch if (ch.is_valid_identifier() or ch.is_valid_int()) else "_"
	return out.substr(0, 48)
