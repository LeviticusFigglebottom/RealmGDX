class_name DialoguePortrait
extends Control
## The dialogue panel's portrait cell (docs/UI_GODOT_AUDIT_SPEC.md S09, plate `dialogue.html`): an engraved oval in a
## gilt ring, in its own grid cell left of the speech column, so it never covers text (UI_STYLE §3.2). Until a
## speaker has a painted portrait the oval carries their initials in the skin's title face, ink on the skin's
## ground (the pair UiSkin checks for >= 4.5:1), upright. Colours come from the active skin spec.

const OVAL_DU := Vector2(140.0, 170.0)
const SEGMENTS := 48

var speaker := ""
var ground := Color(0.93, 0.87, 0.74)
var ink := Color(0.16, 0.10, 0.06)
var metal := Color(0.69, 0.55, 0.29)
var title_font: Font = null
var scale_k := 1.0


func _ready() -> void:
	name = "PortraitCell"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = OVAL_DU * scale_k


## Skin colours from a resolved UiSkin spec (ground_color, ink_color, metal_color) and the title font.
func set_skin(spec: Dictionary, p_title_font: Font) -> void:
	if spec.get("ground_color") is Color:
		ground = spec["ground_color"]
	if spec.get("ink_color") is Color:
		ink = spec["ink_color"]
	if spec.get("metal_color") is Color:
		metal = spec["metal_color"]
	title_font = p_title_font
	queue_redraw()


func set_speaker(p_speaker: String) -> void:
	speaker = p_speaker
	queue_redraw()


func set_scale_k(k: float) -> void:
	scale_k = clampf(k, 0.85, 1.75)
	custom_minimum_size = OVAL_DU * scale_k
	queue_redraw()


## The initials shown in the oval: the first letters of the first and last words that start with a capital
## ("Sister Odile Vane" -> "OV", "Marta Quillfeather" -> "MQ"); honorifics are skipped when a name follows.
static func initials_of(p_speaker: String) -> String:
	var words: Array[String] = []
	for w: String in p_speaker.strip_edges().split(" ", false):
		if w.length() > 0 and w[0] == w[0].to_upper() and w[0] != w[0].to_lower():
			words.append(w)
	if words.is_empty():
		return ""
	const HONORIFICS := ["Ser", "Sister", "Brother", "Old", "Captain", "Sergeant", "Warden", "Clerk", "Matron",
		"Mistress", "Master", "Mastersmith", "Factor", "Broker", "Caravaner", "Goodwife", "Watchman", "Lady", "Lord"]
	while words.size() > 1 and words[0] in HONORIFICS:
		words.remove_at(0)
	var first := words[0]
	# "Ser Aldric of Belorgard": the last capitalised word is the place, the person is Aldric.
	if words.size() >= 2 and p_speaker.contains(" of " + words[words.size() - 1]):
		return first.substr(0, 1).to_upper()
	if words.size() == 1:
		return first.substr(0, 1).to_upper()
	return (first.substr(0, 1) + words[words.size() - 1].substr(0, 1)).to_upper()


## Ink on the oval's ground (where the initials sit).
func text_contrast() -> float:
	return UiSkin.contrast_ratio(ink, ground)


func _oval(c: Vector2, r: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in SEGMENTS:
		var a := TAU * float(i) / float(SEGMENTS)
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts


func _draw() -> void:
	var sz := size
	if sz.x < 4.0 or sz.y < 4.0:
		return
	var oval := OVAL_DU * scale_k
	var c := Vector2(sz.x * 0.5, minf(sz.y, oval.y) * 0.5)
	var r := Vector2(minf(sz.x, oval.x) * 0.5 - 2.0, minf(sz.y, oval.y) * 0.5 - 2.0)
	# Gilt ring, a dark keyline, then the engraved ground.
	draw_colored_polygon(_oval(c, r), metal)
	draw_colored_polygon(_oval(c, r - Vector2(4.0, 4.0) * scale_k), metal.darkened(0.55))
	var inner := r - Vector2(6.0, 6.0) * scale_k
	draw_colored_polygon(_oval(c, inner), ground)
	# A fine engraved hatch at the oval's foot, kept clear of the initials.
	var hatch := Color(ink.r, ink.g, ink.b, 0.16)
	var step := 7.0 * scale_k
	var y := c.y + inner.y * 0.45
	while y < c.y + inner.y - 2.0:
		var t := (y - c.y) / inner.y
		var half := inner.x * sqrt(maxf(0.0, 1.0 - t * t))
		draw_line(Vector2(c.x - half + 3.0, y), Vector2(c.x + half - 3.0, y), hatch, 1.0)
		y += step
	var pts := _oval(c, inner)
	pts.append(pts[0])
	draw_polyline(pts, metal.darkened(0.2), 1.5 * scale_k)
	var txt := initials_of(speaker)
	if txt == "":
		return
	var f: Font = title_font if title_font != null else get_theme_default_font()
	var fs := int(round(52.0 * scale_k))
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var base := Vector2(c.x - tw.x * 0.5, c.y - inner.y * 0.08 + f.get_ascent(fs) * 0.5 - f.get_descent(fs) * 0.25)
	draw_string(f, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
