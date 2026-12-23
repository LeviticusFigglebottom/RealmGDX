extends Control
## Cloud U, the drawn map: paints the orders of known_land_plan.gd over the land's picture (known_land_sheet.gd). It
## redraws only when it is given something new (show_orders); hovering a mark says its words (the tooltip), a click
## picks it, a click on bare ground sets the spot the next pin or note goes to. Upright, no words of its own.

signal picked(key: String)
signal pointed(metres: Vector2)

const Plan := preload("res://world/mapknow/known_land_plan.gd")
const UiArt := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const PICK := &"map_select_site"

const COLOURS_REL := "lands/map_sheet.json"      # the theme's inks and washes
const ROAD_W := {"arterial": 5.5, "lane": 3.2, "trail": 1.7}

static var _inks: Dictionary = {}    # "signs/true" -> Color, read once a theme

var orders: Array[Dictionary] = []
var view := Rect2(-128, -128, 256, 256)
var selected := ""
var spot: Variant = null            # Vector2 metres: where the next pin goes, when pointed at
var sheet: RefCounted = null        # known_land_sheet
var text_scale := 1.0
var draws := 0                      # how often it was given something new (tests)
var words_of := Callable()          # (order) -> String for the tooltip


## An ink of the theme's map sheet: ink("signs", "true"). The page's own ink when the theme names none.
static func ink_of(part: String, key: String) -> Color:
	var id := "%s/%s/%s" % [ThemeData.active_id(), part, key]
	if not _inks.has(id):
		var hex := String((ThemeData.table(COLOURS_REL).get(part, {}) as Dictionary).get(key, ""))
		_inks[id] = Color(hex) if hex != "" else UiArt.ink("manuscript")
	return _inks[id]


func _init() -> void:
	name = "KnownLandChart"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func show_orders(p_orders: Array[Dictionary], p_view: Rect2, p_selected: String) -> void:
	orders = p_orders
	view = p_view
	selected = p_selected
	draws += 1
	queue_redraw()


func _get_tooltip(at: Vector2) -> String:
	var o := Plan.hit(orders, at)
	return String(words_of.call(o)) if not o.is_empty() and words_of.is_valid() else ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and InputMap.has_action(PICK) and event.is_action_pressed(PICK):
		var p := (event as InputEventMouseButton).position
		var o := Plan.hit(orders, p)
		if o.is_empty():
			pointed.emit(Plan.to_metres(view, size, p))
		else:
			picked.emit(String(o["key"]))
		accept_event()


func _draw() -> void:
	var pal: Dictionary = UiArt.palette("manuscript")
	var ink: Color = pal["ink"]
	var muted: Color = pal["muted"]
	var paper := (pal["ground"] as Color).darkened(0.04)
	draw_rect(Rect2(Vector2.ZERO, size), paper)
	# Land nobody has told of: bare vellum with a faint slanted hatch.
	var x := -size.y
	while x < size.x:
		draw_line(Vector2(x, size.y), Vector2(x + size.y, 0.0), Color(muted, 0.07), 1.0)
		x += 14.0
	if sheet != null:
		var whole := MapKnowledge.GRID * MapKnowledge.CELL_M
		var a := Plan.to_page(view, size, Vector2.ONE * MapKnowledge.ORIGIN_M)
		draw_texture_rect(sheet.get(&"texture") as Texture2D, Rect2(a, Vector2.ONE * whole / view.size * size), false)
	var font := UiSkin.load_font(UiArt.FONT_TITLE)
	var fs := Metrics.font(16.0, text_scale, 14)
	var chosen: Dictionary = {}
	for o: Dictionary in orders:
		if String(o.get("key", "-")) == selected:
			chosen = o
		match String(o["op"]):
			"house":
				var r: Rect2 = o["rect"]
				draw_rect(r, Color(ink, 0.55))
				draw_rect(r, ink, false, 1.0)
			"road":
				draw_road(self, o["pts"], String(o["klass"]), String(o["style"]), ink, paper)
			"danger":
				draw_glyph(self, Plan.DANGER_SHAPE, o["at"], float(o["r"]), Color(ink_of("signs", "danger"), 0.35 + 0.55 * float(o["level"])), ink)
			"mark":
				draw_glyph(self, String(o["shape"]), o["at"], 8.0, ink_of("signs", String(o["state"])), ink)
			"pin", "note":
				draw_glyph(self, String(o["shape"]), o["at"], 8.0, ink_of("signs", "own"), ink)
			"town":
				var w := font.get_string_size(String(o["words"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
				var p: Vector2 = o["at"] - Vector2(w.x * 0.5, 0.0)
				draw_string_outline(font, p, String(o["words"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(paper, 0.9))
				draw_string(font, p, String(o["words"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
			"me":
				var at: Vector2 = o["at"]
				var f := Vector2(sin(float(o["yaw"])), cos(float(o["yaw"])))
				var s := Vector2(-f.y, f.x)
				var tri := PackedVector2Array([at + f * 11.0, at - f * 7.0 + s * 7.0, at - f * 3.0, at - f * 7.0 - s * 7.0])
				draw_colored_polygon(tri, pal["accent"])
				tri.append(tri[0])
				draw_polyline(tri, paper, 2.0, true)
	if not chosen.is_empty():
		draw_arc(chosen["at"], 15.0, 0.0, TAU, 28, ink, 2.2, true)
		draw_arc(chosen["at"], 18.0, 0.0, TAU, 28, Color(paper, 0.9), 2.0, true)
	if spot is Vector2:
		var c := Plan.to_page(view, size, spot)
		draw_line(c - Vector2(9, 0), c + Vector2(9, 0), ink_of("signs", "own"), 2.0)
		draw_line(c - Vector2(0, 9), c + Vector2(0, 9), ink_of("signs", "own"), 2.0)
	# North, and a length to measure by.
	var n := Vector2(24.0, 40.0)
	draw_line(n, n - Vector2(0, 18), ink, 1.6)
	draw_colored_polygon(PackedVector2Array([n - Vector2(0, 26), n + Vector2(-5, -15), n + Vector2(5, -15)]), ink)
	var len_m := 50.0
	while len_m * size.x / view.size.x < 60.0:
		len_m *= 2.0
	var px := len_m * size.x / view.size.x
	var e := Vector2(size.x - 14.0, size.y - 12.0)
	draw_line(e - Vector2(px, 0), e, ink, 2.0)
	draw_line(e - Vector2(px, 5), e - Vector2(px, 0), ink, 2.0)
	draw_line(e - Vector2(0, 5), e, ink, 2.0)
	var lbl := ScreenWordsRef.w("screen.known_land.metres", {"n": int(len_m)})
	var lw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string_outline(font, e - Vector2(lw.x, 8), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(paper, 0.9))
	draw_string(font, e - Vector2(lw.x, 8), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), Color(muted, 0.8), false, 1.5)


const ScreenWordsRef := preload("res://ui/kit/screen_words.gd")


## A road: its class is its breadth (a high road has edges), how it is known is its stroke: walked is one full line,
## mapped (a sign, a bought sheet) two thin ones with bare vellum between, told of and past the seen land broken ones.
static func draw_road(ci: CanvasItem, pts: PackedVector2Array, klass: String, style: String, ink: Color, paper: Color) -> void:
	var w := float(ROAD_W.get(klass, 3.2))
	match style:
		"walked":
			if klass == "arterial":
				ci.draw_polyline(pts, ink, w + 2.0, true)
				ci.draw_polyline(pts, ink_of("roads", "arterial"), w - 1.0, true)
			else:
				ci.draw_polyline(pts, ink_of("roads", "lane") if klass == "lane" else ink, w, true)
		"mapped":
			ci.draw_polyline(pts, ink, w + 1.6, true)
			ci.draw_polyline(pts, paper, maxf(w - 0.8, 0.9), true)
		_:
			_dashes(ci, pts, Color(ink, 0.8 if style == "told" else 0.45), maxf(w * 0.6, 1.2), 9.0 if style == "told" else 3.0, 6.0)


static func _dashes(ci: CanvasItem, pts: PackedVector2Array, c: Color, w: float, on: float, off: float) -> void:
	var s := 0.0
	for i in range(1, pts.size()):
		var seg := pts[i] - pts[i - 1]
		var l := seg.length()
		var d := 0.0
		while d < l:
			var ph := fposmod(s + d, on + off)
			var run := minf((on - ph) if ph < on else (on + off - ph), l - d)
			run = maxf(run, 0.05)
			if ph < on:
				ci.draw_line(pts[i - 1] + seg * (d / l), pts[i - 1] + seg * ((d + run) / l), c, w, true)
			d += run
		s += l


## One sign of the map, the same in the chart, on the toggles and in the list. Each shape reads without its colour.
static func draw_glyph(ci: CanvasItem, shape: String, p: Vector2, r: float, c: Color, ink: Color) -> void:
	var light := ink_of("signs", "light")
	match shape:
		"asking_ring":                 # hearsay: an open ring with a question in it
			ci.draw_circle(p, r, Color(light, 0.9))
			ci.draw_arc(p, r, 0.0, TAU, 24, c, 2.2, true)
			ci.draw_arc(p - Vector2(0, r * 0.22), r * 0.32, PI, TAU + PI * 0.4, 12, c, 1.8, true)
			ci.draw_line(p + Vector2(0, r * 0.08), p + Vector2(0, r * 0.3), c, 1.8, true)
			ci.draw_circle(p + Vector2(0, r * 0.58), 1.3, c)
		"ticked_diamond":              # true: a full diamond with a tick
			var d := _poly(p, [Vector2(0, -1.1), Vector2(1.1, 0), Vector2(0, 1.1), Vector2(-1.1, 0)], r)
			ci.draw_colored_polygon(d, c)
			ci.draw_polyline(_closed(d), ink, 1.3, true)
			ci.draw_polyline(_poly(p, [Vector2(-0.4, 0.0), Vector2(-0.1, 0.35), Vector2(0.45, -0.35)], r), light, 2.0, true)
		"half_drop":                   # less than told: a triangle on its point, only its lower half full
			var t := _poly(p, [Vector2(-1, -0.85), Vector2(1, -0.85), Vector2(0, 1.05)], r)
			ci.draw_colored_polygon(t, light)
			ci.draw_colored_polygon(_poly(p, [Vector2(-0.5, 0.1), Vector2(0.5, 0.1), Vector2(0, 1.05)], r), c)
			ci.draw_polyline(_closed(t), c, 2.0, true)
		"struck_cross":                # not so: a cross
			ci.draw_line(p + Vector2(-r, -r) * 0.8, p + Vector2(r, r) * 0.8, light, 6.0, true)
			ci.draw_line(p + Vector2(r, -r) * 0.8, p + Vector2(-r, r) * 0.8, light, 6.0, true)
			ci.draw_line(p + Vector2(-r, -r) * 0.8, p + Vector2(r, r) * 0.8, c, 3.0, true)
			ci.draw_line(p + Vector2(r, -r) * 0.8, p + Vector2(-r, r) * 0.8, c, 3.0, true)
		"square":                      # a place on a sign, a sheet or in a book
			ci.draw_rect(Rect2(p - Vector2.ONE * r * 0.75, Vector2.ONE * r * 1.5), c)
			ci.draw_rect(Rect2(p - Vector2.ONE * r * 0.75, Vector2.ONE * r * 1.5), ink, false, 1.4)
		"dotted_ring":                 # old hearsay
			for i in 8:
				ci.draw_circle(p + Vector2.from_angle(TAU * i / 8.0) * r * 0.9, 1.4, c)
		"spikes":                      # danger: a ring of points round an empty middle
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2.from_angle(a - 0.24) * r * 0.62, p + Vector2.from_angle(a) * r, p + Vector2.from_angle(a + 0.24) * r * 0.62]), c)
			ci.draw_arc(p, r * 0.62, 0.0, TAU, 28, c, 1.8, true)
		"flag":                        # the player's own pin
			ci.draw_line(p, p + Vector2(0, -r * 2.0), ink, 2.0, true)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 2.0), p + Vector2(r * 1.4, -r * 1.5), p + Vector2(0, -r)]), c)
			ci.draw_circle(p, 2.0, ink)
		"leaf":                        # the player's own note
			var n := Rect2(p - Vector2(r * 0.7, r * 0.9), Vector2(r * 1.4, r * 1.8))
			ci.draw_rect(n, light)
			ci.draw_rect(n, c, false, 1.8)
			for i in 3:
				ci.draw_line(n.position + Vector2(3, 4 + i * 4), n.position + Vector2(n.size.x - 3, 4 + i * 4), c, 1.2)
		"line_arterial", "line_lane", "line_trail":
			draw_road(ci, PackedVector2Array([p - Vector2(r, 0), p + Vector2(r, 0)]), shape.trim_prefix("line_"), "walked", ink, light)


static func _poly(p: Vector2, unit: Array, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for u: Vector2 in unit:
		out.append(p + u * r)
	return out


static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out
