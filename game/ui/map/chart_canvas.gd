extends Control
## The map page's sheet of vellum: the ground as the penman drew it (chart_ground.gd), what he has not seen under blank
## vellum, and over both the names, his own place and heading, the tracked quest's banner and his pin. World metres
## throughout: `at` is (x, z). Everything that is written is placed by layout(), which the tests read as well: no name
## lies over another or over a mark, and none is cut; one that finds no room is left out, the least important first.

signal site_clicked(site_id: int)
signal land_clicked(at: Vector2)

const GoalMark := preload("res://ui/kit/goal_mark.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const FOG := preload("res://ui/map/chart_fog.gdshader")
const ACTION_SELECT_SITE := &"map_select_site"
const NEAR_SPAN_M := 210.0
const Ground := preload("res://ui/map/chart_ground.gd")

static var INK := Ground.colour("page_ink")
static var RUBRIC := Ground.colour("rubric")
static var HALO := Color(Ground.colour("halo"), 0.92)
static var GILT := Ground.colour("gilt")

var near := false:
	set(v):
		if v != near:
			_free_span = 0.0                     # the two buttons lead back from wherever he has moved the sheet
		near = v
		_rows_ok = false
var ground: RefCounted = null
## {id, name, at, kind (town | dungeon | landmark), rank (0 first), known, crisis}
var places: Array[Dictionary] = []
var hero := {}                         # {at, yaw}, {} for none
var goal := {}                         # {at, title}
var pins: Array[Dictionary] = []       # {at, label, kind (waypoint: his own)}
var selected_id := 0
var text_scale := 1.0
var name_font: Font = null
var small_font: Font = null
var words := {}                        # {scale: "{n} paces"}
var _sheet: Control
var _fog: ColorRect
var _pen: Control
var _rows: Array[Dictionary] = []
var _rows_ok := false
var _shown := Rect2()                  # the country on the canvas now, on its way to where it is to be
var _free_span := 0.0                  # his own nearness (metres down the canvas), 0 for the button's
var _free_at := Vector2.ZERO
var _press := Vector2.INF              # where the button went down
var _dragging := false


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet = Control.new()
	_sheet.draw.connect(_draw_sheet)
	_fog = ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = FOG
	_fog.material = m
	_pen = Control.new()
	_pen.draw.connect(_draw_pen)
	for c: Control in [_sheet, _fog, _pen]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(c)
	resized.connect(func() -> void:
		_shown = Rect2()
		redraw())
	set_process(false)


func set_fog(tex: Texture2D) -> void:
	(_fog.material as ShaderMaterial).set_shader_parameter("fog", tex)
	(_fog.material as ShaderMaterial).set_shader_parameter("hide", 0.52 if tex != null else 0.0)


func redraw() -> void:
	_rows_ok = false
	var v := view()
	if is_inside_tree() and _shown.has_area() and not _shown.is_equal_approx(_target()):
		set_process(true)
	var r := sheet_rect()
	var m := _fog.material as ShaderMaterial
	var o := (v.position - r.position) / r.size
	var z := v.size / r.size
	m.set_shader_parameter("view", Vector4(o.x, o.y, z.x, z.y))
	var f := Rect2(MapKnowledge.ORIGIN_M, MapKnowledge.ORIGIN_M, MapKnowledge.GRID * MapKnowledge.CELL_M, MapKnowledge.GRID * MapKnowledge.CELL_M)
	m.set_shader_parameter("fog_rect", Vector4((r.position.x - f.position.x) / f.size.x, (r.position.y - f.position.y) / f.size.y, r.size.x / f.size.x, r.size.y / f.size.y))
	_sheet.queue_redraw()
	_pen.queue_redraw()


func sheet_rect() -> Rect2:
	return ground.get(&"rect") if ground != null else Rect2(-1000, -1000, 2000, 2000)


## The sheet glides to its place; it never jumps under his eye.
func _process(dt: float) -> void:
	var to := _target()
	var k := 1.0 - exp(-14.0 * dt)
	_shown = Rect2(_shown.position.lerp(to.position, k), _shown.size.lerp(to.size, k))
	if (_shown.position - to.position).length() + (_shown.size - to.size).length() < to.size.y * 0.002:
		_shown = to
		set_process(false)
	redraw()


## The country the canvas shows, in world metres.
func view() -> Rect2:
	if not _shown.has_area() or not is_visible_in_tree():
		_shown = _target()
	return _shown


func _target() -> Rect2:
	var r := sheet_rect()
	var sz := size.max(Vector2(16, 16))
	var span := NEAR_SPAN_M if near else r.size.y * 1.05
	var vs := Vector2(span * sz.x / sz.y, span) if sz.x >= sz.y or not near else Vector2(span, span * sz.y / sz.x)
	if not near and vs.x < r.size.x * 1.03:
		vs *= r.size.x * 1.03 / vs.x
	var c := r.get_center()
	if _free_span > 0.0:
		vs = Vector2(_free_span * sz.x / sz.y, _free_span)
	if near or _free_span > 0.0:
		c = _free_at if _free_span > 0.0 else _focus()
		for k in 2:                       # the sheet's edge stays outside as long as there is sheet to show
			var room := maxf(0.0, (r.size[k] - vs[k]) * 0.5)
			c[k] = clampf(c[k], r.get_center()[k] - room, r.get_center()[k] + room)
	return Rect2(c - vs * 0.5, vs)


func _focus() -> Vector2:
	for p: Dictionary in places:
		if int(p["id"]) == selected_id and selected_id != 0 and sheet_rect().has_point(p["at"]):
			return p["at"]
	return hero.get("at", sheet_rect().get_center())


## Closer (`by` under 1) or farther off, the place under `px` staying where it is.
func zoom_at(px: Vector2, by: float) -> void:
	var v := _target()
	var span := clampf(v.size.y * by, 70.0, sheet_rect().size.y * 1.05)
	var at := v.position + px / size * v.size
	_free_at = at + (v.get_center() - at) * (span / v.size.y)
	_free_span = span
	redraw()


func move_by(px: Vector2) -> void:
	var v := _target()
	_free_span = v.size.y
	_free_at = v.get_center() - px / size * v.size
	_free_at = _free_at.clamp(sheet_rect().position, sheet_rect().end)
	_shown = _target()                     # under his hand the sheet moves with it
	redraw()


## Near enough that the signs of single houses have room.
func _close_by() -> bool:
	return view().size.y < 330.0


func to_canvas(at: Vector2) -> Vector2:
	var v := view()
	return (at - v.position) / v.size * size


func to_world(px: Vector2) -> Vector2:
	var v := view()
	return v.position + px / size * v.size


func _px(base: float, least := 12.0) -> int:
	return Metrics.font(base, text_scale, int(least))


## What is written and where: [{what (town, dungeon, landmark, hint, goal, pin, hero, off), at (px), id, mark: Rect2,
## text, px, label: Rect2 (without area when there is no name)}].
func layout() -> Array[Dictionary]:
	if _rows_ok:
		return _rows
	_rows = _lay_out()
	_rows_ok = true
	return _rows


func _lay_out() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var close := _close_by()
	var page := Rect2(Vector2.ZERO, size).grow(-7.0)
	var sheet := Rect2(to_canvas(sheet_rect().position), Vector2.ZERO).expand(to_canvas(sheet_rect().end)).intersection(page)
	var taken: Array[Rect2] = [_rose_rect(), _scale_rect()]
	var k := Metrics.font(100.0, text_scale, 100) / 100.0
	var want: Array[Dictionary] = []
	if not hero.is_empty() and page.has_point(to_canvas(hero["at"])):
		want.append({"what": "hero", "at": to_canvas(hero["at"]), "h": 15.0 * k, "text": "", "id": 0, "rank": -3})
	if not goal.is_empty():
		var g := to_canvas(goal["at"])
		var inside := sheet.grow(-6.0)
		want.append({"what": "goal", "at": g.clamp(inside.position + Vector2(14, 34) * k, inside.end - Vector2(14, 8) * k), "h": 27.0 * k,
			"text": String(goal.get("title", "")), "id": 0, "rank": -2, "off": not inside.has_point(g), "dir": (g - inside.get_center()).normalized()})
	for p: Dictionary in pins:
		var pp := to_canvas(p["at"])
		if sheet.has_point(pp):
			want.append({"what": "pin", "at": pp, "h": 20.0 * k, "text": String(p.get("label", "")), "id": 0, "rank": -1 if String(p.get("kind", "")) == "waypoint" else 4})
			if String(p.get("kind", "")) == "mark":
				(want[-1] as Dictionary).merge({"what": "mark", "h": 16.0 * k, "sign": String(p.get("sign", ""))}, true)
	for p: Dictionary in places:
		var at := to_canvas(p["at"])
		var off := not sheet_rect().has_point(p["at"])
		if off:
			if close or not bool(p.get("known", true)):
				continue
			at = _beside(p["at"], sheet, page)        # a neighbour past the sheet's edge: its name in the margin, where the road to it runs out
		elif not page.has_point(at):
			continue
		var known := bool(p.get("known", true))
		if not close and String(p.get("sign", "")) != "" and int(p["id"]) != selected_id:
			continue                                  # the houses' own signs need the near view
		want.append({"what": "hint" if not known else ("off" if off else String(p["kind"])), "at": at, "h": ((15.0 if close else 10.0) if String(p["kind"]) == "town" else 13.0) * k,
			"text": String(p["name"]) if known else "", "id": int(p["id"]) if known else 0, "rank": int(p.get("rank", 3)), "crisis": bool(p.get("crisis", false)),
			"sign": String(p.get("sign", "")), "dir": ((p["at"] as Vector2) - sheet_rect().get_center()).normalized()})
	want.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rank"]) < int(b["rank"]))
	for w: Dictionary in want:
		var h := float(w["h"])
		var at: Vector2 = w["at"]
		if w["what"] == "mark":                       # set where he stands: above his arrow, and above another mark there
			for o: Dictionary in out:
				if o["what"] in ["hero", "goal", "mark"] and (o["mark"] as Rect2).intersects(Rect2(at - Vector2.ONE * h * 0.55, Vector2.ONE * h * 1.1)):
					at.y = (o["mark"] as Rect2).position.y - h * 0.6
			w["at"] = at
		var tall: bool = w["what"] in ["goal", "pin"]
		w["mark"] = Rect2(at - Vector2(h * 0.55, h * (1.12 if tall else 0.55)), Vector2(h * 1.1, h * (1.25 if tall else 1.1)))
		if int(w["id"]) == selected_id and selected_id != 0 or bool(w.get("crisis", false)):
			w["mark"] = Rect2(at - Vector2.ONE * (h + 2.0), Vector2.ONE * (h + 2.0) * 2.0)       # its ring is part of it
		if (w["what"] == "hint" or (w["what"] == "landmark" and int(w["rank"]) > 1)) and not (int(w["id"]) == selected_id and selected_id != 0) and taken.any(func(r: Rect2) -> bool: return r.intersects(w["mark"])):
			continue
		taken.append(w["mark"])
		out.append(w)
	for w: Dictionary in out:
		w["label"] = Rect2()
	var named: Array[Dictionary] = out.duplicate()
	var names: Array[Rect2] = []
	var leads: Array[PackedVector2Array] = []
	named.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _first(a) < _first(b))
	for w: Dictionary in named:
		if String(w["text"]) == "" or name_font == null:
			continue
		var fpx := _px(19.0 if w["what"] == "town" else (16.0 if w["what"] in ["goal", "dungeon"] else 14.5), 13.0)
		w["px"] = fpx
		var ts := name_font.get_string_size(String(w["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fpx)
		var m: Rect2 = w["mark"]
		var c := m.get_center()
		var spots: Array[Vector2] = [Vector2(c.x - ts.x * 0.5, m.end.y + 1.0), Vector2(m.end.x + 4.0, c.y - ts.y * 0.5), Vector2(m.position.x - 4.0 - ts.x, c.y - ts.y * 0.5),
				Vector2(c.x - ts.x * 0.5, m.position.y - ts.y - 1.0), Vector2(m.end.x + 2.0, m.end.y - 2.0), Vector2(m.position.x - ts.x - 2.0, m.end.y - 2.0),
				Vector2(m.end.x + 2.0, m.position.y - ts.y), Vector2(m.position.x - ts.x - 2.0, m.position.y - ts.y)]
		var must: bool = w["what"] in ["town", "goal", "dungeon"] or (int(w["id"]) == selected_id and selected_id != 0)      # its name stands whatever the crowd
		for k2: float in ([16.0, 34.0, 56.0, 80.0, 110.0] if must or int(w["rank"]) <= 1 else [16.0, 34.0]):              # no room beside it: a little farther off
			for q: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(1, 0.5), Vector2(-1, 0.5), Vector2(1, -0.5), Vector2(-1, -0.5), Vector2(0.5, 1), Vector2(-0.5, 1), Vector2(0.5, -1), Vector2(-0.5, -1)]:
				spots.append(c + q * (m.size * 0.5 + ts * 0.5 + Vector2.ONE * k2) - ts * 0.5)
		if w["what"] == "off":
			spots.push_front(Vector2(c.x - ts.x * 0.5, m.position.y - ts.y - 1.0))       # above: the road comes to it from below
		var second := Rect2()                             # free, but a line would run through a name or a sign: only for one that must stand
		for o: Vector2 in spots:
			var r := Rect2(o, ts).grow_individual(5.0, 0.0, 5.0, 0.0)
			if not page.encloses(r) or taken.any(func(q: Rect2) -> bool: return q.intersects(r)):
				continue
			var lead := lead_of({"mark": m, "label": r})
			if leads.any(func(l: PackedVector2Array) -> bool: return struck(r, l)) or names.any(func(q: Rect2) -> bool: return struck(q, lead)) or out.any(func(o2: Dictionary) -> bool: return o2 != w and struck((o2["mark"] as Rect2).grow(-2.0), lead)):
				second = second if second.has_area() or not must else r
				continue
			w["label"] = r
			break
		if not (w["label"] as Rect2).has_area():
			w["label"] = second
		if (w["label"] as Rect2).has_area():
			taken.append(w["label"])
			names.append(w["label"])
			leads.append(lead_of(w))
	return out


## Whether the line runs through the name in `r`.
static func struck(r: Rect2, line: PackedVector2Array) -> bool:
	if line.is_empty():
		return false
	return not Geometry2D.intersect_polyline_with_polygon(line, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])).is_empty()


## From a sign to its name when that stands farther off than beside it: [from, to], else [].
static func lead_of(w: Dictionary) -> PackedVector2Array:
	var l: Rect2 = w["label"]
	var m: Rect2 = w["mark"]
	if not l.has_area() or l.grow(11.0).intersects(m):
		return PackedVector2Array()
	var to := m.get_center().clamp(l.position + Vector2(4.0, 2.0), l.end - Vector2(4.0, 2.0))
	return PackedVector2Array([m.get_center() + m.get_center().direction_to(to) * m.size.y * 0.5, to])


static func _first(w: Dictionary) -> int:
	return -10 if w["what"] == "town" else int(w["rank"])


## Where a neighbour's name stands: in the margin on its own side, at the height its road leads to.
func _beside(world_at: Vector2, sheet: Rect2, page: Rect2) -> Vector2:
	var d := world_at - sheet_rect().get_center()
	var room := page.grow(-26.0)
	var x := room.end.x if d.x > 0.0 else room.position.x
	var y := sheet.get_center().y + d.y / maxf(absf(d.x), 1.0) * absf(x - sheet.get_center().x)
	return Vector2(x + (-1.0 if d.x > 0.0 else 1.0) * 34.0, clampf(y, room.position.y + 22.0, room.end.y - 78.0))


## What the legend must name: only what stands on the chart now.
func shown_kinds() -> Array[String]:
	var out: Array[String] = []
	for w: Dictionary in layout():
		if not out.has(String(w["what"])):
			out.append(String(w["what"]))
	return out


## The wheel comes closer and goes off, a drag moves the sheet, a click chooses.
func _gui_input(event: InputEvent) -> void:
	for a: Array in [[&"camera_zoom_in", 0.8], [&"camera_zoom_out", 1.25]]:
		if event is InputEventMouse and InputMap.has_action(a[0]) and event.is_action_pressed(a[0]):
			zoom_at((event as InputEventMouse).position, a[1])
			accept_event()
			return
	if event is InputEventMouseMotion and _press != Vector2.INF:
		var m := event as InputEventMouseMotion
		if _dragging or m.position.distance_to(_press) > 6.0:
			move_by(m.position - _press if not _dragging else m.relative)
			_dragging = true
		accept_event()
	elif event is InputEventMouseButton and InputMap.has_action(ACTION_SELECT_SITE) and event.is_action_pressed(ACTION_SELECT_SITE):
		_press = (event as InputEventMouseButton).position
		_dragging = false
		accept_event()
	elif event is InputEventMouseButton and _press != Vector2.INF and event.is_action_released(ACTION_SELECT_SITE):
		var mp := _press
		_press = Vector2.INF
		if _dragging:
			accept_event()
			return
		for w: Dictionary in layout():
			if int(w["id"]) != 0 and ((w["mark"] as Rect2).grow(6.0).has_point(mp) or (w["label"] as Rect2).has_point(mp)):
				site_clicked.emit(int(w["id"]))
				accept_event()
				return
		if sheet_rect().has_point(to_world(mp)):
			land_clicked.emit(to_world(mp))
			accept_event()


func _draw_sheet() -> void:
	var tex: Texture2D = ground.get(&"texture") if ground != null else null
	_sheet.draw_rect(Rect2(Vector2.ZERO, size), Ground.colour("paper"))
	if tex == null:
		return
	var r := sheet_rect()
	var part := view().intersection(r)
	var src := Rect2((part.position - r.position) / r.size * tex.get_size(), part.size / r.size * tex.get_size())
	_sheet.draw_texture_rect_region(tex, Rect2(to_canvas(part.position), to_canvas(part.end) - to_canvas(part.position)), src)


func _rose_rect() -> Rect2:
	var r := 27.0 * Metrics.font(100.0, text_scale, 100) / 100.0
	return Rect2(Vector2(13.0, size.y - 15.0 - r * 2.5), Vector2(r * 2.0, r * 2.5))


## The scale: a round number of paces, a pace a metre.
func _scale_m() -> float:
	var want := 110.0 * view().size.x / size.x
	var best := 10.0
	for n: float in [20.0, 50.0, 100.0, 200.0, 500.0, 1000.0]:
		if n <= want * 1.3:
			best = n
	return best


func _scale_rect() -> Rect2:
	var w := maxf(_scale_m() / view().size.x * size.x, 60.0) + 16.0
	return Rect2(size.x - w - 13.0, size.y - 46.0, w, 33.0)


func _write(ci: CanvasItem, font: Font, at: Vector2, text: String, px: int, col: Color) -> void:
	ci.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(5, px / 3), HALO)
	ci.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


## The sign of one kind of thing, for the chart and the legend alike; `w`: its layout() row.
func draw_sign(ci: CanvasItem, what: String, at: Vector2, h: float, w := {}) -> void:
	match what:
		"town":
			ci.draw_circle(at, h * 0.5, HALO)
			ci.draw_circle(at, h * 0.42, RUBRIC)
			ci.draw_arc(at, h * 0.52, 0.0, TAU, 28, INK, 1.8, true)
		"dungeon":
			GoalMark.place(ci, "arch", at + Vector2(0, h * 0.42), h * 1.1, RUBRIC)
		"landmark":
			if String(w.get("sign", "")) != "":
				GoalMark.place(ci, String(w.get("sign", "")), at + Vector2(0, h * 0.42), h, Ground.colour("sign"))
			else:
				ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -h * 0.42), at + Vector2(h * 0.42, 0), at + Vector2(0, h * 0.42), at + Vector2(-h * 0.42, 0)]), HALO)
				ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -h * 0.28), at + Vector2(h * 0.28, 0), at + Vector2(0, h * 0.28), at + Vector2(-h * 0.28, 0)]), INK)
		"off":
			GoalMark.arrow(ci, at, (w.get("dir", Vector2.RIGHT) as Vector2), h * 0.4, HALO)
		"hint":
			var q := name_font if name_font != null else small_font
			if q != null:
				var fpx := _px(15.0, 13.0)
				_write(ci, q, at + Vector2(-q.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fpx).x * 0.5, fpx * 0.35), "?", fpx, Color(INK, 0.75))
		"mark":
			var kind := String(w.get("sign", ""))
			GoalMark.place(ci, kind if GoalMark.SIGNS.has(kind) else "errand", at + Vector2(0, h * 0.42), h, Ground.colour("sign"))
		"pin":
			GoalMark.pin(ci, at, h, Ground.colour("sign"))
		"goal":
			GoalMark.goal(ci, at, h, GILT)
			if bool(w.get("off", false)):
				GoalMark.arrow(ci, at + (w.get("dir", Vector2.RIGHT) as Vector2) * h * 0.2 + Vector2(0, h * 0.35), (w.get("dir", Vector2.RIGHT) as Vector2), h * 0.22, GILT)
		"hero":
			var yaw := float(hero.get("yaw", 0.0))
			var d := Vector2(-sin(yaw), -cos(yaw))
			var s := d.orthogonal()
			for k: Array in [[1.35, HALO], [1.08, INK], [0.72, Ground.colour("hero")]]:
				var r := h * float(k[0])
				ci.draw_colored_polygon(PackedVector2Array([at + d * r, at - d * r * 0.72 + s * r * 0.66, at - d * r * 0.3, at - d * r * 0.72 - s * r * 0.66]), k[1])


func _draw_pen() -> void:
	if size.x < 40.0 or size.y < 40.0:
		return
	var a := to_canvas(sheet_rect().position)
	var b := to_canvas(sheet_rect().end)
	var neat := Rect2(Vector2.ZERO, size).grow(-10.0)
	if not _close_by():
		_draw_ways_out(Rect2(a, b - a))
	for q: Array in [[3.0, 2.4], [7.5, 1.0]]:
		_pen.draw_rect(neat.grow(float(q[0])), Color(INK, 0.85), false, float(q[1]))
	for w: Dictionary in layout():
		var at: Vector2 = w["at"]
		var h := float(w["h"])
		draw_sign(_pen, String(w["what"]), at, h, w)
		if bool(w.get("crisis", false)):
			_pen.draw_arc(at, h * 0.85, 0.0, TAU, 28, RUBRIC, 2.0, true)
		if int(w["id"]) == selected_id and selected_id != 0:
			_pen.draw_arc(at, h * 1.0, 0.0, TAU, 32, INK, 2.0, true)
		var l: Rect2 = w["label"]
		if l.has_area():
			var fpx := int(w["px"])
			var lead := lead_of(w)
			if not lead.is_empty():                   # the name found no room beside its sign: a fine line says whose it is
				_pen.draw_line(lead[0], lead[1], Color(HALO, 0.9), 3.4, true)
				_pen.draw_line(lead[0], lead[1], Color(INK, 0.85), 1.2, true)
			_write(_pen, name_font, Vector2(l.position.x + 2.0, l.position.y + name_font.get_ascent(fpx)), String(w["text"]), fpx,
				RUBRIC if w["what"] in ["town", "goal", "dungeon"] else INK)
	_draw_rose()
	var sr := _scale_rect()
	var len_px := _scale_m() / view().size.x * size.x
	var y := sr.end.y - 6.0
	var x0 := sr.position.x + 8.0
	_pen.draw_rect(Rect2(x0 - 1.5, y - 4.5, len_px + 3.0, 7.0), HALO)
	for i in 4:
		_pen.draw_rect(Rect2(x0 + len_px * i / 4.0, y - 3.0, len_px / 4.0, 4.0), INK if i % 2 == 0 else Color(HALO, 1.0))
	_pen.draw_rect(Rect2(x0, y - 3.0, len_px, 4.0), INK, false, 1.0)
	if small_font != null:
		_write(_pen, small_font, Vector2(x0, y - 9.0), String(words.get("scale", "{n}")).replace("{n}", str(int(_scale_m()))), _px(13.0), INK)


## Past the sheet's edge nothing is surveyed: the roads run out to the neighbours' names.
func _draw_ways_out(sheet: Rect2) -> void:
	var ways: Array = ground.get(&"roads") if ground != null else []
	var r := sheet_rect()
	for w: Dictionary in layout():
		if w["what"] != "off":
			continue
		var best := Vector2.INF
		var from := Vector2.ZERO
		for road: Dictionary in ways:
			var pts: PackedVector2Array = road["pts"]
			for e: Array in [[pts[0], pts[1]], [pts[-1], pts[-2]]]:
				var p: Vector2 = e[0]
				if minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y)) < 14.0 \
						and to_canvas(p).distance_to(w["at"]) < (INF if best == Vector2.INF else to_canvas(best).distance_to(w["at"])):
					best = p
					from = (p - (e[1] as Vector2)).normalized()
		if best == Vector2.INF:
			continue
		var p0 := to_canvas(best - from * r.size.x * 0.14)      # from where the sheet still has its full ink
		var p2: Vector2 = w["at"]
		var p1 := p0 + from * p0.distance_to(p2) * 0.5
		var line := PackedVector2Array()
		for i in 17:
			var t := i / 16.0
			line.append(p0.lerp(p1, t).lerp(p1.lerp(p2, t), t))
		_pen.draw_polyline(line, Color(INK, 0.6), 5.0, true)
		_pen.draw_polyline(line, Ground.colour("road"), 3.0, true)


func _draw_rose() -> void:
	var q := _rose_rect()
	var r := q.size.x * 0.5
	var c := q.position + Vector2(r, q.size.y - r)
	_pen.draw_circle(c, r * 1.02, Color(HALO, 0.6))
	_pen.draw_arc(c, r * 0.72, 0.0, TAU, 40, Color(INK, 0.8), 1.2, true)
	_pen.draw_arc(c, r * 0.62, 0.0, TAU, 40, Color(INK, 0.5), 1.0, true)
	for i in 8:
		var l := r * (1.0 if i % 2 == 0 else 0.62)
		var d := Vector2.UP.rotated(TAU * i / 8.0)
		var s := d.orthogonal() * r * 0.17
		var root := d * r * 0.17
		_pen.draw_colored_polygon(PackedVector2Array([c, c + root + s, c + d * l]), INK if i != 0 else RUBRIC)
		_pen.draw_colored_polygon(PackedVector2Array([c, c + root - s, c + d * l]), Color(HALO, 1.0))
		_pen.draw_polyline(PackedVector2Array([c, c + root + s, c + d * l, c + root - s, c]), INK, 1.0, true)
	if name_font != null:
		var fpx := _px(14.0, 13.0)
		_write(_pen, name_font, Vector2(c.x - name_font.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, fpx).x * 0.5, c.y - r - 2.0), "N", fpx, RUBRIC)
