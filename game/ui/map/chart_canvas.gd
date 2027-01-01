extends Control
## The map page's sheet of vellum: the ground as the penman drew it (chart_ground.gd), what he has not seen under blank
## vellum, and over both the names, his own place and heading, the tracked quest's banner and his pin. World metres
## throughout: `at` is (x, z). Everything that is written is placed by layout(), which the tests read as well: no name
## lies over another or over a mark, and none is cut; one that finds no room is left out, the least important first.

signal site_clicked(site_id: int)
signal land_clicked(at: Vector2)
signal held_changed                    # his hand is on the chart, or off it

const GoalMark := preload("res://ui/kit/goal_mark.gd")
const PlaceSign := preload("res://ui/map/place_sign.gd")
const WILD: Array[String] = ["heard", "seen", "been"]      # how well he knows a wild place (place_book.gd)
static var planted_pile := false
static var planted_past := false                       # tests: a line may pass by any sign, as before
const PASS_PX := 4.0
const LAST: Array[String] = ["goal", "hero"]      # drawn over everything else, in this order
const FAMILIES_FROM_M := 1100.0        # so much land down the canvas: families' signs, one for several that lie together
const LAND_INK := 0.84                # the names of lands and woods: under a town's, but not sunk into the paper
const LANDS_M := [420.0, 4200.0]       # so much land down the canvas: the lands and highroads say their names
const WILD_NAMES_M := 800.0            # and names only nearer than this
const SIGN_NAMES_M := 330.0            # so much land down the canvas: a place of note says its name without being asked
const HOUSE_NAMES_M := 135.0           # and every house of trade what it is for
const ON_HOUSE := 400.0                # what it costs a name to lie on a roof, and on a road: dearer than any line
const ON_ROAD := 300.0
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const FOG := preload("res://ui/map/chart_fog.gdshader")
const ACTION_SELECT_SITE := &"map_select_site"
const NEAR_SPAN_M := 210.0
const CLOSEST_M := 70.0                # no nearer than this down the canvas
const FADE_MS := 260.0                 # a finer sheet comes up under his eye, it does not jump
const PAN_SHARE := 0.9                 # of the canvas a second, a pan key held down
const Ground := preload("res://ui/map/chart_ground.gd")

# Asked when first drawn, not as this script loads: the theme's own tables may not be ready then (cloud Z).
static var INK: Color:
	get: return Ground.ink("page_ink")
static var RUBRIC: Color:
	get: return Ground.ink("rubric")
static var HALO: Color:
	get: return Color(Ground.ink("halo"), 0.92)
static var GILT: Color:
	get: return Ground.ink("gilt")

var near := false:
	set(v):
		if v != near:
			_free_span = 0.0                     # the two buttons lead back from wherever he has moved the sheet
		near = v
		_rows_ok = false
var ground: RefCounted = null:           # one that is still being drawn calls when it is there
	set(g):
		ground = g
		if g != null and not g.get(&"ready") and not g.is_connected(&"drawn", _ground_drawn):
			g.connect(&"drawn", _ground_drawn, CONNECT_ONE_SHOT)
var finer := Callable()                # (view: Rect2) -> the finer sheets that lie there (chart_ground.gd finer())
## {id, name, at, kind (town | dungeon | landmark), rank (0 first), known, crisis}
var places: Array[Dictionary] = []
var hero := {}                         # {at, yaw}, {} for none
var goal := {}                         # {at, title}
var pins: Array[Dictionary] = []       # {at, label, kind (waypoint: his own)}
var selected_id := 0
var text_scale := 1.0
var name_font: Font = null
var small_font: Font = null
var to_come := PackedVector2Array()    # where every wild place lies, known to him or not: a town's name keeps clear of them all, so it stays where it was as he learns
var lands: Array[Dictionary] = []      # {at, name, road}: the names of the country he has seen something of
var _land_rows: Array[Dictionary] = []
var words := {}                        # {scale: "{n} paces", signs: {what: its word}}
var houses: Array[Dictionary] = []     # the houses of trade: {at, text, word} (chart_source.gd)
var _at_px := Vector2.INF              # the pointer over the chart
var _asked := {}                       # the row whose sign lies under it: its word is shown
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
var _over: Array[RefCounted] = []      # the finer sheets on the canvas, broad ones first
var held := false                      # taken hold of with keys or controller: directions move the land, not the focus
var _over_at := {}                     # sheet -> when it was first there


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	focus_exited.connect(hold.bind(false))
	focus_entered.connect(queue_redraw)
	mouse_exited.connect(func() -> void: _ask_at(Vector2.INF))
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
	m.set_shader_parameter("sheet_m", r.size.x)
	m.set_shader_parameter("view_m", v.size.x)
	var f := Rect2(MapKnowledge.ORIGIN_M, MapKnowledge.ORIGIN_M, MapKnowledge.GRID * MapKnowledge.CELL_M, MapKnowledge.GRID * MapKnowledge.CELL_M)
	m.set_shader_parameter("fog_rect", Vector4((r.position.x - f.position.x) / f.size.x, (r.position.y - f.position.y) / f.size.y, r.size.x / f.size.x, r.size.y / f.size.y))
	_sheet.queue_redraw()
	_pen.queue_redraw()


func sheet_rect() -> Rect2:
	return ground.get(&"rect") if ground != null else Rect2(-1000, -1000, 2000, 2000)


## Takes the chart in hand, or lets it go.
func hold(on: bool) -> void:
	_pen.queue_redraw()
	if on == held:
		return
	held = on
	if on:
		if _free_span <= 0.0:
			_free_span = _target().size.y
			_free_at = _target().get_center()
		set_process(true)
	held_changed.emit()


## The sign under the middle of the chart while it is held, {} for bare land.
func under_middle() -> Dictionary:
	var best := {}
	var best_d := 22.0 * Metrics.font(100.0, text_scale, 100) / 100.0
	for w: Dictionary in layout():
		var d := (w["mark"] as Rect2).get_center().distance_to(size * 0.5)
		if int(w["id"]) != 0 and d < best_d:
			best_d = d
			best = w
	return best


## The sheet glides to its place; it never jumps under his eye.
func _process(dt: float) -> void:
	if held:
		var dir := (Input.get_vector(&"menu_left", &"menu_right", &"menu_up", &"menu_down") + Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")).limit_length(1.0)
		if dir != Vector2.ZERO:
			pan(dir, minf(dt, 0.1))
	var to := _target()
	if _shown == to and not _fading():            # held, and at rest
		return
	var k := 1.0 - exp(-14.0 * dt)
	_shown = Rect2(_shown.position.lerp(to.position, k), _shown.size.lerp(to.size, k))
	if (_shown.position - to.position).length() + (_shown.size - to.size).length() < to.size.y * 0.002:
		_shown = to
		set_process(held)
	if _shown == to and _fading():
		set_process(true)
	redraw()


func _fading() -> bool:
	return _over.any(func(g: RefCounted) -> bool: return _alpha(g) < 1.0)


func _alpha(g: RefCounted) -> float:
	return clampf((Time.get_ticks_msec() - int(_over_at.get(g, 0))) / FADE_MS, 0.0, 1.0)


## Asks for the finer sheets under what he looks at. One that is still being drawn calls again when it is there.
func ask_finer() -> void:
	if not finer.is_valid() or not is_visible_in_tree():
		return
	var now: Array[RefCounted] = []
	var at := {}
	for g: RefCounted in finer.call(_target()):
		if not g.get(&"ready"):
			if not g.is_connected(&"drawn", ask_finer):
				g.connect(&"drawn", ask_finer, CONNECT_ONE_SHOT)
			continue
		now.append(g)
		at[g] = _over_at.get(g, Time.get_ticks_msec())
	_over = now
	_over_at = at
	if _fading():
		set_process(true)
	_sheet.queue_redraw()


func _ground_drawn() -> void:
	redraw()
	ask_finer()


## The chart is opened before its broad sheet is drawn: what is there of home stands on the paper, and a line says the rest comes.
func waits() -> bool:
	return ground != null and not ground.get(&"ready")


## Closer or farther by a step, about the middle of what he sees (keys and controller; the wheel goes by the pointer).
func zoom_step(by: float) -> void:
	zoom_at(size * 0.5, by)


## Moves over the land by `dir` for `dt` seconds of a held key.
func pan(dir: Vector2, dt: float) -> void:
	move_by(-dir * size.y * PAN_SHARE * dt)


## The two buttons lead back from wherever he has moved the sheet.
func lead_back() -> void:
	_free_span = 0.0
	redraw()
	ask_finer()


## Brings `at` onto the canvas when it is not there.
func bring(at: Vector2) -> void:
	var v := _target()
	if v.grow(-v.size.y * 0.12).has_point(at):
		return
	_free_span = v.size.y
	_free_at = at
	redraw()
	ask_finer()


## Back to where he stands, as near as he had it.
func to_me() -> void:
	if hero.is_empty():
		return
	_free_span = _target().size.y if near or _free_span > 0.0 else NEAR_SPAN_M
	_free_at = hero["at"]
	redraw()
	ask_finer()


## The country the canvas shows, in world metres.
func view() -> Rect2:
	if not _shown.has_area() or not is_visible_in_tree():
		_shown = _target()
	return _shown


func _target() -> Rect2:
	var r := sheet_rect()
	var sz := size.max(Vector2(16, 16))
	var span := NEAR_SPAN_M if near else r.size.y * 1.03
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
	return hero.get("at", sheet_rect().get_center())


## Closer (`by` under 1) or farther off, the place under `px` staying where it is.
func zoom_at(px: Vector2, by: float) -> void:
	var v := _target()
	var span := clampf(v.size.y * by, CLOSEST_M, sheet_rect().size.y * 1.03)
	var at := v.position + px / size * v.size
	_free_at = at + (v.get_center() - at) * (span / v.size.y)
	_free_span = span
	redraw()
	ask_finer()


func move_by(px: Vector2) -> void:
	var v := _target()
	_free_span = v.size.y
	_free_at = v.get_center() - px / size * v.size
	_free_at = _free_at.clamp(sheet_rect().position, sheet_rect().end)
	_shown = _target()                     # under his hand the sheet moves with it
	redraw()
	ask_finer()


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
	elif not hero.is_empty():                         # he has looked away from himself: which way he is, at the edge
		var to_him := to_canvas(hero["at"]) - size * 0.5
		var room := (size * 0.5 - Vector2.ONE * 26.0 * k)
		var edge_at := size * 0.5 + to_him * minf(room.x / maxf(absf(to_him.x), 0.001), room.y / maxf(absf(to_him.y), 0.001))
		want.append({"what": "hero_off", "at": _clear_of(edge_at, 17.0 * k, taken), "h": 17.0 * k,
			"text": String(words.get("you", "")), "id": 0, "rank": -3, "dir": to_him.normalized()})
	if not goal.is_empty():
		var g := to_canvas(goal["at"])
		var inside := sheet.grow(-6.0)
		var pin_at := g.clamp(inside.position + Vector2(14, 34) * k, inside.end - Vector2(14, 8) * k)
		if not inside.has_point(g):                   # held at the edge: beside the scale and the arrow to him, not on them
			var by: Array[Rect2] = taken.duplicate()
			if not want.is_empty():
				by.append(Rect2((want[0]["at"] as Vector2) - Vector2.ONE * 19.0 * k, Vector2.ONE * 38.0 * k))
			pin_at = _clear_of(pin_at - Vector2(0, 13) * k, 18.0 * k, by) + Vector2(0, 13) * k
		want.append({"what": "goal", "at": pin_at, "h": 27.0 * k,
			"text": String(goal.get("title", "")), "id": 0, "rank": -2, "off": not inside.has_point(g), "dir": (g - inside.get_center()).normalized()})
	for p: Dictionary in pins:
		var pp := to_canvas(p["at"])
		if sheet.has_point(pp):
			want.append({"what": "pin", "at": pp, "h": 20.0 * k, "text": String(p.get("label", "")), "id": 0, "rank": -1 if String(p.get("kind", "")) == "waypoint" else 4})
			if String(p.get("kind", "")) == "mark":
				(want[-1] as Dictionary).merge({"what": "mark", "h": 16.0 * k, "sign": String(p.get("sign", ""))}, true)
	var wide := view().size.y
	for p: Dictionary in places:
		if String(p["kind"]) == "wild":
			_want_wild(want, p, k, wide, page)
			continue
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
		var calls := known and not off and bool(p.get("call", false))
		want.append({"what": "hint" if not known else ("off" if off else ("call" if calls else String(p["kind"]))), "at": at, "h": ((15.0 if close else 10.0) if String(p["kind"]) == "town" else (20.0 if calls else 13.0)) * k,
			"text": String(p.get("short", p["name"])) if known else "", "id": int(p["id"]) if known else 0, "rank": int(p.get("rank", 3)), "crisis": bool(p.get("crisis", false)),
			"sign": String(p.get("sign", "")), "dir": ((p["at"] as Vector2) - sheet_rect().get_center()).normalized()})
	for w: Dictionary in want:                        # a mark says its word when it is pointed at or chosen: not all of them at once
		w["word"] = w["text"]
		var chosen: bool = selected_id != 0 and int(w["id"]) == selected_id
		if not chosen and (w["what"] in ["call", "pin", "mark"] or (w["what"] in ["landmark", "heard", "seen", "been"] and wide > SIGN_NAMES_M)):
			w["text"] = ""
	if wide < HOUSE_NAMES_M:
		_want_houses(want, page)
	for w: Dictionary in want:
		if w["what"] == "goal" and (w["at"] as Vector2).distance_to(to_canvas(goal["at"])) > 1.0:
			_step_aside(w, want, taken, sheet)
	want.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rank"]) < int(b["rank"]) if int(a["rank"]) != int(b["rank"]) else int(a["id"]) < int(b["id"]))      # (the sort alone keeps no order among equals)
	var home := _homes(k, page)
	var kept: Array[Rect2] = []                       # where the towns' names stand, and the lines to them
	var kept_lines: Array[PackedVector2Array] = []
	for id: int in home:
		if not (home[id] as Array).is_empty():
			kept.append(Rect2(home[id][0][0] as Vector2, home[id][0][2] as Vector2).grow_individual(5.0, 0.0, 5.0, 0.0))
			kept_lines.append(home[id][0][3])
	for w: Dictionary in want:
		if WILD.has(w["what"]) and (int(w["id"]) != selected_id or selected_id == 0):
			_off_the_name(w, kept, kept_lines, out, page)
		if WILD.has(w["what"]) and _joined(w, out):
			continue
		var h := float(w["h"])
		var at: Vector2 = w["at"]
		if w["what"] == "mark":                       # set where he stands: above his arrow, and above another mark there
			for o: Dictionary in out:
				if o["what"] in ["hero", "goal", "mark"] and (o["mark"] as Rect2).intersects(Rect2(at - Vector2.ONE * h * 0.55, Vector2.ONE * h * 1.1)):
					at.y = (o["mark"] as Rect2).position.y - h * 0.6
			w["at"] = at
		var tall: bool = w["what"] in ["goal", "pin", "call"]
		w["mark"] = Rect2(at - Vector2(h * 0.55, h * (1.12 if tall else 0.55)), Vector2(h * 1.1, h * (1.25 if tall else 1.1))) if w["what"] != "house" else w["roof"]
		if int(w["id"]) == selected_id and selected_id != 0 or bool(w.get("crisis", false)):
			w["mark"] = Rect2(at - Vector2.ONE * (h + 2.0), Vector2.ONE * (h + 2.0) * 2.0)       # its ring is part of it
		if (w["what"] in ["hint", "heard", "seen", "been"] or (w["what"] == "landmark" and int(w["rank"]) > 1)) and not (int(w["id"]) == selected_id and selected_id != 0) and taken.any(func(r: Rect2) -> bool: return r.intersects(w["mark"])):
			continue
		taken.append(w["mark"])
		out.append(w)
	for w: Dictionary in out:
		w["label"] = Rect2()
		# A house's name belongs to its own sign: led from the edge of all that lies there, it began at the town's far side, in the road.
		# His quest's too, and who asks for him: beside the pile's edge it was three signs away from its banner and had no line.
		w["pile"] = w["mark"] if w["what"] in ["landmark", "goal", "call", "mark"] and not planted_pile else _pile(w, out)
		# What lies partly on a house's sign, on who asks for him or on his own mark: the line shows where it comes out from under it all.
		if w["what"] in ["landmark", "call", "mark"] and not planted_pile:
			w["over"] = out.filter(func(o: Dictionary) -> bool: return o != w and (o["mark"] as Rect2).intersects(w["mark"])).map(func(o: Dictionary) -> Rect2: return o["mark"])
	var roofs := _roofs(out)
	var land := _solid_land(page) if wide < WILD_NAMES_M and not planted_on_the_land else {"roofs": [] as Array[Rect2], "ways": [] as Array[Array]}
	var named: Array[Dictionary] = out.duplicate()
	var names: Array[Rect2] = []
	var leads: Array[PackedVector2Array] = []
	named.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _first(a) < _first(b) if _first(a) != _first(b) else int(a["id"]) < int(b["id"]))
	for w: Dictionary in named:
		if String(w["text"]) == "" or name_font == null:
			continue
		var fpx := _px(19.0 if w["what"] == "town" else (16.0 if w["what"] in ["goal", "dungeon"] else 14.5), 13.0)
		w["px"] = fpx
		var ts := name_font.get_string_size(String(w["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fpx)
		if String(w.get("sign", "")) != "" and w["what"] == "landmark":      # its sign stands on its own roof: the name begins at the eaves
			for q: Rect2 in land["roofs"]:
				if q.has_point(w["at"]):
					w["pile"] = (w["pile"] as Rect2).merge(q)
		var m: Rect2 = w["pile"]
		var c := m.get_center()
		var spots := _round(m, ts)
		var must: bool = w["what"] in ["town", "goal", "dungeon"] or (int(w["id"]) == selected_id and selected_id != 0)      # its name stands whatever the crowd
		for k2: float in ([16.0, 34.0, 56.0, 80.0, 110.0] if must or int(w["rank"]) <= 1 else ([16.0, 34.0, 56.0, 80.0] if w["what"] == "landmark" and String(w.get("sign", "")) != "" else [16.0, 34.0])):              # no room beside it: a little farther off
			for q: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(1, 0.5), Vector2(-1, 0.5), Vector2(1, -0.5), Vector2(-1, -0.5), Vector2(0.5, 1), Vector2(-0.5, 1), Vector2(0.5, -1), Vector2(-0.5, -1)]:
				spots.append(c + q * (m.size * 0.5 + ts * 0.5 + Vector2.ONE * k2) - ts * 0.5)
		if must:                                          # from the middle of a crowd it may be any way out
			for k2: float in [16.0, 34.0, 56.0, 80.0, 110.0, 150.0, 200.0]:
				for n in 32:
					var way := Vector2.DOWN.rotated(n * TAU / 32.0)
					spots.append(c + way / maxf(absf(way.x), absf(way.y)) * (m.size * 0.5 + ts * 0.5 + Vector2.ONE * k2) - ts * 0.5)
		if w["what"] == "off":
			spots.push_front(Vector2(c.x - ts.x * 0.5, m.position.y - ts.y - 1.0))       # above: the road comes to it from below
		var tries: Array[Array] = []                      # [corner, size, lines, beside its sign for certain]
		if w["what"] == "town" and home.has(int(w["id"])):
			for q: Array in home[int(w["id"])]:
				tries.append([q[0], ts, [], q[1]])
		if w["what"] in ["goal", "call"] and String(w["text"]).contains(" "):      # close by in two lines rather than far off in one
			var two := in_two(String(w["text"]))
			var t2 := Vector2(maxf(name_font.get_string_size(two[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fpx).x, name_font.get_string_size(two[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fpx).x), ts.y * 2.0)
			for o: Vector2 in spots.slice(0, 8):
				tries.append([o, ts, [], false])
			for o: Vector2 in _round(m, t2):
				tries.append([o, t2, two, false])
			for q: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				tries.append([c + q * (m.size * 0.5 + t2 * 0.5 + Vector2.ONE * 12.0) - t2 * 0.5, t2, two, false])
		var close_by := tries.size()
		if close_by > 0 and w["what"] == "goal":
			for t: Array in tries.slice(0, close_by):
				if not (t[2] as Array if t[2] is Array else Array(t[2])).is_empty():      # then two lines a little farther off, before one line far away
					for far: float in [26.0, 48.0, 76.0, 110.0]:
						for n in 16:
							var way := Vector2.DOWN.rotated(n * TAU / 16.0)
							tries.append([c + way / maxf(absf(way.x), absf(way.y)) * (m.size * 0.5 + (t[1] as Vector2) * 0.5 + Vector2.ONE * far) - (t[1] as Vector2) * 0.5, t[1], t[2], false])
					break
		for i in spots.size():
			tries.append([spots[i], ts, [], w["what"] == "house" and i < 8])      # (the first eight touch its roof: no line)
		var about := m.grow(ts.x + 130.0)
		var near_roofs: Array[Rect2] = []
		near_roofs.assign((land["roofs"] as Array).filter(func(q: Rect2) -> bool: return q.intersects(about)))
		var near_ways: Array = (land["ways"] as Array).filter(func(s: Array) -> bool: return (s[3] as Rect2).intersects(about))
		if w["what"] == "goal" and view().size.y > WILD_NAMES_M and not _free_near(tries.slice(0, close_by), taken, page):
			_make_room(tries.slice(0, close_by), out, taken, page)
		if w["what"] == "town" and home.has(int(w["id"])) and not _free_near(tries.slice(0, 1), taken, page):
			_make_room(tries.slice(0, 1), out, taken, page, 3)      # the name he has learned to find stays, and the small signs under it step back
		if w["what"] == "town" and view().size.y > FAMILIES_FROM_M and not _free_near(tries, taken, page):
			_make_room(tries, out, taken, page)           # no town without its name
			if not _free_near(tries, taken, page):
				_make_room(tries, out, taken, page, 99)   # whatever lies there that he has only heard of or passed by
		var second := Rect2()                             # free, but its line would run through a name or a sign: only for one that must stand, and where it runs through fewest
		var second_hits := 1 << 20
		var own_house: bool = String(w.get("sign", "")) != "" and w["what"] in ["landmark", "call"]
		var by_others := INF                              # of the free places of a house, a mark or who asks: where the line passes fewest signs, then where it comes out nearest its own
		for t: Array in tries:
			var r := Rect2(t[0] as Vector2, t[1] as Vector2).grow_individual(5.0, 0.0, 5.0, 0.0)
			if not page.encloses(r) or taken.any(func(q: Rect2) -> bool: return q.intersects(r)):
				continue
			var lead := lead_of({"mark": w["mark"], "pile": m, "label": r, "beside": t[3], "over": w.get("over", [])})
			if w.has("over") and int(w["rank"]) > 1 and not lead.is_empty() and lead[0].distance_to(lead[1]) > 60.0:
				continue                                  # a small place's line is short
			if not (w.get("over", []) as Array).is_empty() and lead.is_empty() and not bool(t[3]) and not r.grow(11.0).intersects(m):
				continue                                  # close by what covers its sign, and no line: it would be that one's name
			var hits := 10 * (leads.filter(func(l: PackedVector2Array) -> bool: return struck(r, l)).size() + names.filter(func(q: Rect2) -> bool: return struck(q, lead)).size())
			for o2: Dictionary in out:
				if m == w["mark"] and (o2["mark"] as Rect2).intersects(m):
					continue                              # it lies on this very sign: every line from it comes out from under that
				if o2 != w and struck((o2["mark"] as Rect2).grow(-2.0), lead):
					hits += 1 if o2["what"] == "hint" else 10
			if hits > 0:
				if must and hits < second_hits:
					second = r
					second_hits = hits
				continue
			var cost := 0.0
			if w.has("over") and not planted_past and not lead.is_empty():
				cost = 1000.0 * passed(w, out, lead) + lead[0].distance_to(m.get_center())
			cost += _on_land(r, near_roofs, near_ways)
			if w["what"] == "house" and cost > 0.0:
				continue                                  # every house cannot have its word: one that has no room says it when pointed at
			if own_house and not planted_on_a_house and not planted_past and roofs.any(func(q: Rect2) -> bool: return q.intersects(r) or not lead.is_empty() and q.grow(4.0).has_point(lead[1])):
				cost += 400.0                             # on or against another house it would be that one's name
			if cost >= by_others:
				continue
			by_others = cost
			w["label"] = r
			w["lines"] = t[2]
			w["beside"] = t[3]
			if cost == 0.0:
				break
		if not (w["label"] as Rect2).has_area():
			w["label"] = second
		if (w["label"] as Rect2).has_area():
			taken.append(w["label"])
			names.append(w["label"])
			leads.append(lead_of(w))
	_lay_lands(taken, page)
	# A place not yet seen has no name to lose: its sign gives way to a line that had no other way out.
	return out.filter(func(w: Dictionary) -> bool: return not w.has("gave") and (w["what"] != "hint" or not leads.any(func(l: PackedVector2Array) -> bool: return struck((w["mark"] as Rect2).grow(-2.0), l))))


## Far off, a wild place's sign that would lie on a town's name stands at the name's edge, never farther than its own breadth
## from its spot: the name he has learned to find stays. Nearer, every sign stands on its spot.
static func _off_the_name(w: Dictionary, kept: Array[Rect2], lines: Array[PackedVector2Array], out: Array[Dictionary], page: Rect2) -> void:
	var at: Vector2 = w["at"]
	var half := float(w["h"]) * 0.55
	var clear := func(q: Vector2) -> bool:
		var b := Rect2(q - Vector2.ONE * half, Vector2.ONE * half * 2.0)
		return not kept.any(func(r: Rect2) -> bool: return r.intersects(b)) and not lines.any(func(l: PackedVector2Array) -> bool: return struck(b.grow(-2.0), l))
	if clear.call(at):
		return
	for far: float in [0.35, 0.7, 1.0, 1.35, 1.7, 2.0]:
		for n in 16:
			var q := at + Vector2.UP.rotated(n * TAU / 16.0) * half * far
			var b := Rect2(q - Vector2.ONE * half, Vector2.ONE * half * 2.0)
			if page.encloses(b) and clear.call(q) and not out.any(func(o: Dictionary) -> bool: return not WILD.has(o["what"]) and (o["mark"] as Rect2).intersects(b)):      # (on another wild place's sign: they are one, as ever)
				w["at"] = q
				return


static var planted_on_a_house := false      # tests only: a house's name may stand on another house


static var planted_on_the_land := false     # tests only: names lie on roofs and roads, as before


## What no name should lie on, on the glass: {roofs: [Rect2], ways: [[a, b, half, its box]]}, of the finest sheet that is there and of home.
func _solid_land(page: Rect2) -> Dictionary:
	var out := {"roofs": [] as Array[Rect2], "ways": [] as Array[Array]}
	var sheets: Array[RefCounted] = []
	for g: RefCounted in [ground] + _over:
		if g != null and bool(g.get(&"ready")):
			if not sheets.is_empty() and g.get(&"kind") != "valley" and sheets[-1].get(&"kind") != "valley":
				sheets.pop_back()                         # the finer one knows the same houses
			sheets.append(g)
	var shown := view()
	var k := size.y / shown.size.y
	var per := size / shown.size
	var near := Rect2(shown.position + page.position / per, page.size / per)      # the paper's share of the land: what lies off it is not reckoned with
	for g: RefCounted in sheets:
		for h: Rect2 in g.get(&"houses"):
			if near.intersects(h):
				(out["roofs"] as Array[Rect2]).append(Rect2((h.position - shown.position) * per, h.size * k))
		for way: Dictionary in (g.get(&"roads") as Array) + (g.get(&"streets") as Array):
			var pts: PackedVector2Array = way["pts"]
			if pts.size() < 2:
				continue
			var broad := float(way["half"])
			if not way.has("box"):
				var all := Rect2(pts[0], Vector2.ZERO)
				for p: Vector2 in pts:
					all = all.expand(p)
				way["box"] = all.grow(broad)
			if not near.intersects(way["box"]):
				continue
			for i in pts.size() - 1:
				if Rect2(pts[i], Vector2.ZERO).expand(pts[i + 1]).grow(broad).intersects(near):
					var a := (pts[i] - shown.position) * per
					var b := (pts[i + 1] - shown.position) * per
					(out["ways"] as Array[Array]).append([a, b, broad * k, Rect2(a, Vector2.ZERO).expand(b).grow(broad * k)])
	return out


## What it costs the name in `r` to lie where it does.
static func _on_land(r: Rect2, roofs: Array[Rect2], ways: Array) -> float:
	var cost := 0.0
	for q: Rect2 in roofs:
		if q.intersects(r):
			cost = ON_HOUSE
			break
	for s: Array in ways:
		if (s[3] as Rect2).intersects(r) and struck(r.grow(float(s[2]) * 0.8), PackedVector2Array([s[0], s[1]])):
			return cost + ON_ROAD
	return cost


## Close by, every house of trade he has seen: its own roof is its sign.
func _want_houses(want: Array[Dictionary], page: Rect2) -> void:
	var roofs: Array[Rect2] = _solid_land(page)["roofs"]
	for h: Dictionary in houses:
		var at := to_canvas(h["at"])
		if not page.has_point(at):
			continue
		var roof := Rect2(at - Vector2.ONE * 5.0, Vector2.ONE * 10.0)
		for q: Rect2 in roofs:
			if q.has_point(at):
				roof = q
				break
		if not want.any(func(w: Dictionary) -> bool: return w["what"] == "landmark" and roof.grow(2.0).has_point(w["at"])):      # (the inn and the smithy have signs of their own)
			want.append({"what": "house", "at": at, "h": 0.0, "roof": roof, "text": String(h["text"]), "word": String(h["word"]), "id": 0, "rank": 6})


## The drawn houses on the canvas that have no sign of their own lying on them.
func _roofs(signs: Array[Dictionary]) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var near_enough := Rect2(Vector2.ZERO, size)
	for g: RefCounted in _over + [ground]:
		if g == null:
			continue
		for h: Rect2 in g.get(&"houses"):
			var r := Rect2(to_canvas(h.position), Vector2.ZERO).expand(to_canvas(h.end))
			if near_enough.intersects(r) and not signs.any(func(w: Dictionary) -> bool: return r.grow(2.0).has_point(w["at"])) and not out.any(func(q: Rect2) -> bool: return q.has_point(r.get_center())):
				out.append(r)
	return out


static func _free_near(tries: Array[Array], taken: Array[Rect2], page: Rect2) -> bool:
	return tries.any(func(t: Array) -> bool:
		var r := Rect2(t[0] as Vector2, t[1] as Vector2).grow_individual(5.0, 0.0, 5.0, 0.0)
		return page.encloses(r) and not taken.any(func(q: Rect2) -> bool: return q.intersects(r)))


## Far off, where signs crowd the banner of his quest, one or two of places he has not been to make room for its name; nearer
## they are there.
static func _make_room(tries: Array[Array], out: Array[Dictionary], taken: Array[Rect2], page: Rect2, most := 2) -> void:
	var best: Array = []
	var soft := out.filter(func(o: Dictionary) -> bool: return o["what"] in ["hint", "heard", "seen"] and int(o["rank"]) > 0)
	for t: Array in tries:
		var r := Rect2(t[0] as Vector2, t[1] as Vector2).grow_individual(5.0, 0.0, 5.0, 0.0)
		if not page.encloses(r):
			continue
		var on: Array = soft.filter(func(o: Dictionary) -> bool: return (o["mark"] as Rect2).intersects(r))
		if on.size() <= most and taken.filter(func(q: Rect2) -> bool: return q.intersects(r)).size() == on.size() and (best.is_empty() or on.size() < best.size()):
			best = on
	for o: Dictionary in best:
		o["gave"] = true
		taken.erase(o["mark"])


## The places for a name of size `ts` close about the sign `m`, the best first.
static func _round(m: Rect2, ts: Vector2) -> Array[Vector2]:
	var c := m.get_center()
	return [Vector2(c.x - ts.x * 0.5, m.end.y + 1.0), Vector2(m.end.x + 4.0, c.y - ts.y * 0.5), Vector2(m.position.x - 4.0 - ts.x, c.y - ts.y * 0.5),
		Vector2(c.x - ts.x * 0.5, m.position.y - ts.y - 1.0), Vector2(m.end.x + 2.0, m.end.y - 2.0), Vector2(m.position.x - ts.x - 2.0, m.end.y - 2.0),
		Vector2(m.end.x + 2.0, m.position.y - ts.y), Vector2(m.position.x - ts.x - 2.0, m.position.y - ts.y)]


## A long name in two lines as even as its words allow.
static func in_two(text: String) -> PackedStringArray:
	var best := text.find(" ")
	for i in text.length():
		if text[i] == " " and absi(i * 2 - text.length()) < absi(best * 2 - text.length()):
			best = i
	return PackedStringArray([text.left(best), text.substr(best + 1)]) if best > 0 else PackedStringArray([text, ""])


## Far off, the places for each town's name in the order they are to be tried: {id: [[corner, beside its sign, size, its line], ...]}. The
## order comes from what does not change as he goes about (the towns, every wild place there is, his arrow and the banner as
## if they stood at each town): first where the fewest places will ever lie. A name he has learned to find stays there until
## something he has found does lie on it, and never goes back and forth.
func _homes(k: float, page: Rect2) -> Dictionary:
	var out := {}
	if name_font == null or view().size.y < FAMILIES_FROM_M:
		return out
	var solid: Array[Rect2] = [_rose_rect(), _scale_rect()]
	var coming: Array[Rect2] = []
	for p: Vector2 in to_come:
		coming.append(Rect2(to_canvas(p) - Vector2.ONE * 6.6 * k, Vector2.ONE * 13.2 * k))
	var towns: Array[Dictionary] = places.filter(func(p: Dictionary) -> bool: return String(p["kind"]) == "town" and sheet_rect().has_point(p["at"]) and page.has_point(to_canvas(p["at"])))
	towns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	var signs := {}
	for p: Dictionary in towns:
		signs[int(p["id"])] = Rect2(to_canvas(p["at"]) - Vector2(14.9, 30.3) * k, Vector2(29.8, 38.6) * k)
		solid.append(signs[int(p["id"])])
	for p: Dictionary in towns:
		var m: Rect2 = signs[int(p["id"])]
		var ts := name_font.get_string_size(String(p["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, _px(19.0, 13.0))
		var tries: Array[Array] = []                      # [cost, number, corner, beside]
		var spots := _round(m, ts)
		for i in spots.size():
			tries.append([0.0, i, spots[i], i in [0, 1, 2, 4, 5]])
		for ring: Array in [[16.0, 1.5], [34.0, 2.5], [56.0, 3.5]]:
			for n in 16:
				var way := Vector2.DOWN.rotated(n * TAU / 16.0)
				tries.append([ring[1], tries.size(), m.get_center() + way / maxf(absf(way.x), absf(way.y)) * (m.size * 0.5 + ts * 0.5 + Vector2.ONE * float(ring[0])) - ts * 0.5, false])
		var good: Array[Array] = []
		for t: Array in tries:
			var r := Rect2(t[2] as Vector2, ts).grow_individual(5.0, 0.0, 5.0, 0.0)
			if page.encloses(r) and not solid.any(func(q: Rect2) -> bool: return q.intersects(r)):
				var lead := lead_of({"mark": m, "label": r, "beside": t[3]})      # what will lie on its line moves it as well
				t[0] = float(t[0]) + coming.filter(func(q: Rect2) -> bool: return q.intersects(r) or struck(q.grow(-2.0), lead)).size()
				t.append(lead)
				good.append(t)
		good.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
		out[int(p["id"])] = good.map(func(t: Array) -> Array: return [t[2], t[3], ts, t[4]])
		if not good.is_empty():
			solid.append(Rect2(good[0][2] as Vector2, ts).grow_individual(5.0, 0.0, 5.0, 0.0))
	return out


## The names of the land lie where nothing else does, and give way to everything.
func _lay_lands(taken: Array[Rect2], page: Rect2) -> void:
	_land_rows.clear()
	var wide := view().size.y
	if name_font == null or wide < LANDS_M[0] or wide > LANDS_M[1]:
		return
	for l: Dictionary in lands:
		var px := _px(15.0 if bool(l["road"]) else 18.0, 13.0)
		var ts := name_font.get_string_size(String(l["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		var c := to_canvas(l["at"])
		for dy: float in [0.0, -1.0, 1.0, -2.0, 2.0]:
			var r := Rect2(c + Vector2(-ts.x * 0.5, ts.y * (dy - 0.5)), ts).grow(4.0)
			if page.encloses(r) and not taken.any(func(q: Rect2) -> bool: return q.intersects(r)):
				taken.append(r)
				_land_rows.append({"name": l["name"], "label": r, "px": px, "road": l["road"]})
				break


func land_rows() -> Array[Dictionary]:
	layout()
	return _land_rows


## A wild place as he knows it (place_book.gd): near by its kind's own sign, far off by its family's.
func _want_wild(want: Array[Dictionary], p: Dictionary, k: float, wide: float, page: Rect2) -> void:
	var at := to_canvas(p["at"])
	var chosen: bool = int(p["id"]) == selected_id and selected_id != 0
	var round := float(p["area"]) / view().size.x * size.x
	if not page.grow(round).has_point(at):
		return
	if String(p["state"]) == "hint":
		if wide < FAMILIES_FROM_M:
			want.append({"what": "hint", "at": at, "h": 13.0 * k, "text": "", "id": 0, "rank": 5})
		return
	if not page.has_point(at):
		return
	var far := wide > FAMILIES_FROM_M
	want.append({"what": p["state"], "at": at, "h": (12.0 if far else (16.0 if wide > 330.0 else 19.0)) * k, "text": String(p["name"]) if wide < WILD_NAMES_M or chosen else "",
		"id": int(p["id"]), "rank": 0 if chosen else int(p["rank"]), "poi": "" if far else String(p["poi"]), "family": String(p["family"]), "round": round, "peril": bool(p["peril"]), "n": 1})


## Far off, a place whose sign would lie on another's is counted with it.
func _joined(w: Dictionary, out: Array[Dictionary]) -> bool:
	var h := float(w["h"])
	var m := Rect2((w["at"] as Vector2) - Vector2.ONE * h * 0.55, Vector2.ONE * h * 1.1)
	for o: Dictionary in out:
		if WILD.has(o["what"]) and (o["mark"] as Rect2).intersects(m) and not (int(w["id"]) == selected_id and selected_id != 0):
			o["n"] = int(o["n"]) + 1
			o["peril"] = bool(o["peril"]) or bool(w["peril"])
			if String(o["family"]) != String(w["family"]):
				o["family"] = "wonder"                # places of several families: the star that stands for any
				o["poi"] = ""
			if String(o["poi"]) != String(w["poi"]):
				o["poi"] = ""
			o["what"] = o["what"] if WILD.find(o["what"]) > WILD.find(w["what"]) else w["what"]
			o["text"] = ""
			return true
	return false


## Whether the line runs through the name in `r`.
static func struck(r: Rect2, line: PackedVector2Array) -> bool:
	if line.is_empty():
		return false
	return not Geometry2D.intersect_polyline_with_polygon(line, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])).is_empty()


## How many signs of others the line to `w`'s name passes close by; one that lies partly on its own sign only if it runs through it.
static func passed(w: Dictionary, out: Array[Dictionary], line: PackedVector2Array) -> int:
	return out.filter(func(o: Dictionary) -> bool: return o != w and not o.has("gave") and struck((o["mark"] as Rect2).grow(-1.0 if (o["mark"] as Rect2).intersects(w["mark"]) else PASS_PX), line)).size()


## The sign with those that lie on it (far off, his arrow and the goal stand on the town's own sign): its name and the line to
## it begin at the edge of them all.
static func _pile(w: Dictionary, out: Array[Dictionary]) -> Rect2:
	var all: Rect2 = w["mark"]
	var left := out.filter(func(o: Dictionary) -> bool: return o != w and (all.intersects(o["mark"]) or not WILD.has(o["what"])))
	var more := true
	while more:                                           # his arrow lies on the town, the goal on his arrow
		more = false
		for o: Dictionary in left.duplicate():
			if all.intersects(o["mark"]):
				all = all.merge(o["mark"])
				left.erase(o)
				more = true
	return all


## From a sign to its name when that stands farther off than beside it: [from, to], else [].
static func lead_of(w: Dictionary) -> PackedVector2Array:
	var l: Rect2 = w["label"]
	var m: Rect2 = w.get("pile", w["mark"])
	if not l.has_area() or bool(w.get("beside", false)) or l.grow(11.0).intersects(m):
		return PackedVector2Array()
	var to := m.get_center().clamp(l.position + Vector2(4.0, 2.0), l.end - Vector2(4.0, 2.0))
	var way := m.get_center().direction_to(to)
	var out_at := m.size.y * 0.5
	if w.has("pile") and w["pile"] != w["mark"]:          # to the pile's edge, whichever side it leaves by
		out_at = minf(m.size.x * 0.5 / maxf(absf(way.x), 0.001), m.size.y * 0.5 / maxf(absf(way.y), 0.001))
	var c := m.get_center()
	for o: Rect2 in w.get("over", []):                    # from where it is clear of what covers its sign
		if struck(o, PackedVector2Array([c, to])):
			var x := ((o.end.x if way.x > 0.0 else o.position.x) - c.x) / way.x if absf(way.x) > 0.001 else INF
			var y := ((o.end.y if way.y > 0.0 else o.position.y) - c.y) / way.y if absf(way.y) > 0.001 else INF
			out_at = maxf(out_at, minf(x, y))
	if c.distance_to(to) <= out_at:
		return PackedVector2Array()
	return PackedVector2Array([c + way * out_at, to])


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
	if event is InputEventMouse:
		_ask_at((event as InputEventMouse).position)
	if not (event is InputEventMouse) and has_focus() and _hand_input(event):
		accept_event()
		return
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
			if w["what"] == "hero_off" and (w["mark"] as Rect2).grow(6.0).has_point(mp):
				to_me()
				accept_event()
				return
			if int(w["id"]) != 0 and ((w["mark"] as Rect2).grow(6.0).has_point(mp) or (w["label"] as Rect2).has_point(mp)):
				if int(w.get("n", 1)) > 1:
					zoom_at(mp, 0.4)                    # several under one sign: nearer, they part
				else:
					site_clicked.emit(int(w["id"]))
				accept_event()
				return
		if sheet_rect().has_point(to_world(mp)):
			land_clicked.emit(to_world(mp))
			accept_event()


## The pointer stands over this spot of the chart: the sign under it says its word.
func _ask_at(px: Vector2) -> void:
	_at_px = px
	var now := _sign_at(px)
	if now.get("word", "") != _asked.get("word", "") or now.get("mark", Rect2()) != _asked.get("mark", Rect2()):
		_asked = now
		_pen.queue_redraw()


## The smallest sign that lies under `px`, {} for none: a house's own before the town's round it.
func _sign_at(px: Vector2) -> Dictionary:
	var best := {}
	if px == Vector2.INF:
		return best
	for w: Dictionary in layout():
		var m: Rect2 = (w["mark"] as Rect2).grow(5.0)
		if m.has_point(px) and _word_of(w) != "" and (best.is_empty() or m.get_area() < (best["mark"] as Rect2).grow(5.0).get_area()):
			best = w
	return best


func _word_of(w: Dictionary) -> String:
	var own := String(w.get("word", w.get("text", "")))
	if int(w.get("n", 1)) > 1 or own == "":
		return String((words.get("signs", {}) as Dictionary).get(w["what"], ""))
	return own


## The word of the sign he points at, or has under the middle while he holds the chart: a slip of paper by it, over everything.
func _draw_asked() -> void:
	var w := _sign_at(size * 0.5) if held else _sign_at(_at_px)
	if w.is_empty() or name_font == null or ((w["label"] as Rect2).has_area() and w["what"] != "house"):
		return
	var text := _word_of(w)
	var px := _px(16.0, 13.0)
	var ts := name_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px) + Vector2(18, 8)
	var m: Rect2 = w["mark"]
	var at := Vector2(m.get_center().x - ts.x * 0.5, m.position.y - ts.y - 6.0)
	if at.y < 14.0:
		at.y = m.end.y + 6.0
	at = at.clamp(Vector2(14, 14), (size - ts - Vector2(14, 14)).max(Vector2(14, 14)))
	_pen.draw_rect(Rect2(at, ts), Ground.colour("paper"))
	_pen.draw_rect(Rect2(at, ts), Color(INK, 0.85), false, 1.4)
	_pen.draw_string(name_font, at + Vector2(9, 4 + name_font.get_ascent(px)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK)


## Keys and controller on the chart: accept takes hold of it, and again chooses what stands under the middle (bare land: his
## pin); back lets go; the directions move the land as long as they are down (_process).
func _hand_input(event: InputEvent) -> bool:
	if event.is_action_pressed(&"ui_accept"):
		if not held:
			hold(true)
			return true
		var w := under_middle()
		if int(w.get("n", 1)) > 1:
			zoom_step(0.4)
		elif not w.is_empty():
			site_clicked.emit(int(w["id"]))
		elif sheet_rect().has_point(to_world(size * 0.5)):
			land_clicked.emit(to_world(size * 0.5))
		return true
	if not held:
		return false
	for a: StringName in [&"menu_back", &"ui_cancel"]:
		if InputMap.has_action(a) and event.is_action_pressed(a):
			hold(false)
			return true
	for a: StringName in [&"menu_left", &"menu_right", &"menu_up", &"menu_down", &"ui_left", &"ui_right", &"ui_up", &"ui_down"]:
		if InputMap.has_action(a) and event.is_action(a):
			return true
	return false


func _draw_sheet() -> void:
	var tex: Texture2D = ground.get(&"texture") if ground != null else null
	_sheet.draw_rect(Rect2(Vector2.ZERO, size), Ground.colour("paper"))
	if tex != null:
		var r := sheet_rect()
		var part := view().intersection(r)
		var src := Rect2((part.position - r.position) / r.size * tex.get_size(), part.size / r.size * tex.get_size())
		_sheet.draw_texture_rect_region(tex, Rect2(to_canvas(part.position), to_canvas(part.end) - to_canvas(part.position)), src)
	for g: RefCounted in _over:
		if g != ground:
			_lay_over(g, _alpha(g))


## A finer sheet over the broader one, its edge running out softly.
func _lay_over(g: RefCounted, alpha: float) -> void:
	var tex: Texture2D = g.get(&"texture")
	if tex == null or alpha <= 0.0:
		return
	var r: Rect2 = g.get(&"rect")
	var soft := 0.06
	var o: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var i: Array[Vector2] = [Vector2(soft, soft), Vector2(1.0 - soft, soft), Vector2(1.0 - soft, 1.0 - soft), Vector2(soft, 1.0 - soft)]
	var on := Color(1, 1, 1, alpha)      # theme-lint: ok (no colour: how far it has faded in)
	var off := Color(1, 1, 1, 0)
	_piece(tex, r, i, [on, on, on, on])
	for k in 4:
		var n := (k + 1) % 4
		_piece(tex, r, [o[k], o[n], i[n], i[k]], [off, off, on, on])


func _piece(tex: Texture2D, r: Rect2, uv: Array[Vector2], col: Array[Color]) -> void:
	var pts := PackedVector2Array()
	for q: Vector2 in uv:
		pts.append(to_canvas(r.position + q * r.size))
	_sheet.draw_polygon(pts, PackedColorArray(col), PackedVector2Array(uv), tex)


## An arrow at the edge stands off the rose, the scale and whatever else is `taken`: over it, where the edge runs on.
## The goal's banner held in at the chart's edge would hang on a town's sign: it hangs beside it.
func _step_aside(w: Dictionary, want: Array[Dictionary], taken: Array[Rect2], sheet: Rect2) -> void:
	var h := float(w["h"])
	var at: Vector2 = w["at"]
	var hangs := func(x: float) -> Rect2: return Rect2(Vector2(x, at.y) - Vector2(h * 0.55, h * 1.12), Vector2(h * 1.1, h * 1.25))
	var solid: Array[Rect2] = taken.duplicate()
	for o: Dictionary in want:
		if o["what"] in ["town", "off", "hero", "hero_off"]:
			var r := float(o["h"]) * 1.1 + 2.0                 # with the ring of the chosen place about it
			solid.append(Rect2((o["at"] as Vector2) - Vector2.ONE * r, Vector2.ONE * r * 2.0))
	var best := INF
	var spots: Array[float] = [at.x]
	for r: Rect2 in solid:
		spots.append_array([r.position.x - h * 0.55 - 1.0, r.end.x + h * 0.55 + 1.0])
	for x: float in spots:
		var on: Rect2 = hangs.call(x)
		if absf(x - at.x) < best and on.position.x > sheet.position.x and on.end.x < sheet.end.x and not solid.any(func(r: Rect2) -> bool: return r.intersects(on)):
			best = absf(x - at.x)
			w["at"] = Vector2(x, at.y)


## The signs as they are drawn: the goal's banner over every place, and his own arrow over the banner: in the town where his
## quest waits, the whole country in view, he still sees where he is.
static func drawn_order(rows: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = rows.filter(func(w: Dictionary) -> bool: return not LAST.has(w["what"]))
	for what: String in LAST:
		out.append_array(rows.filter(func(w: Dictionary) -> bool: return w["what"] == what))
	return out


static func _clear_of(at: Vector2, h: float, taken: Array[Rect2]) -> Vector2:
	for r: Rect2 in taken:
		if r.intersects(Rect2(at - Vector2.ONE * h, Vector2.ONE * h * 2.0)):
			at.y = r.position.y - h - 1.0
	return at


func _rose_rect() -> Rect2:
	var r := 27.0 * Metrics.font(100.0, text_scale, 100) / 100.0
	return Rect2(Vector2(13.0, size.y - 15.0 - r * 2.5), Vector2(r * 2.0, r * 2.5))


## The scale: a round number of paces, a pace a metre.
func _scale_m() -> float:
	var want := 110.0 * view().size.x / size.x
	var best := 10.0
	for n: float in [20.0, 50.0, 100.0, 200.0, 500.0, 1000.0, 2000.0]:
		if n <= want * 1.3:
			best = n
	return best


func _scale_rect() -> Rect2:
	var w := maxf(_scale_m() / view().size.x * size.x, 60.0) + 16.0
	return Rect2(size.x - w - 13.0, size.y - 46.0, w, 33.0)


func _write(ci: CanvasItem, font: Font, at: Vector2, text: String, px: int, col: Color) -> void:
	ci.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(10, roundi(px * 0.8)), Color(HALO, 0.5))      # paper about the letters: they lie on roofs and roads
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
		"heard", "seen", "been":
			var tone: Color = RUBRIC if bool(w.get("peril", false)) else INK
			PlaceSign.draw(ci, PlaceSign.sign_of(String(w.get("poi", "")), String(w.get("family", "wonder"))), at, h, what, tone, HALO)
			if int(w.get("n", 1)) > 1 and small_font != null:
				var fpx := _px(12.0, 11.0)
				_write(ci, small_font, at + Vector2(h * 0.45, h * 0.75), str(int(w["n"])), fpx, tone)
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
		"call":                                       # somebody asks for him: a banner too, but not the one he follows
			GoalMark.goal(ci, at, h, Ground.ink("halo"))
		"hero_off":
			var way: Vector2 = w.get("dir", Vector2.RIGHT)
			ci.draw_circle(at, h * 0.78, HALO)
			ci.draw_arc(at, h * 0.78, 0.0, TAU, 28, INK, 1.8, true)
			for k: Array in [[0.62, INK], [0.46, Ground.colour("hero")]]:
				var r := h * float(k[0])
				ci.draw_colored_polygon(PackedVector2Array([at + way * r, at - way * r * 0.7 + way.orthogonal() * r * 0.75, at - way * r * 0.7 - way.orthogonal() * r * 0.75]), k[1])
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
	for l: Dictionary in land_rows():
		var r: Rect2 = l["label"]
		_write(_pen, name_font, Vector2(r.position.x + 4.0, r.position.y + 4.0 + name_font.get_ascent(int(l["px"]))), String(l["name"]), int(l["px"]), Color(INK, LAND_INK))
	for w: Dictionary in layout():
		if float(w.get("round", 0.0)) > float(w["h"]) * 0.7:
			_draw_round(w["at"], float(w["round"]), RUBRIC if bool(w.get("peril", false)) else INK)
	for w: Dictionary in drawn_order(layout()):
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
				var quest: bool = w["what"] == "goal"
				_pen.draw_line(lead[0], lead[1], Color(HALO, 0.9), 6.0 if quest else 3.4, true)
				_pen.draw_line(lead[0], lead[1], Color(INK, 1.0 if quest else 0.85), 2.4 if quest else 1.2, true)
			if w["what"] == "goal":                   # a ribbon of the banner's own colour: a town's name is red, his quest's is not
				_pen.draw_rect(l, Color(GILT, 0.8))
				_pen.draw_rect(l, Color(INK, 0.8), false, 1.0)
			var lines := PackedStringArray(w.get("lines", []) as Array if w.get("lines", []) is Array else w["lines"])
			if lines.is_empty():
				lines = [String(w["text"])]
			for i in lines.size():
				_write(_pen, name_font, Vector2(l.position.x + 2.0, l.position.y + name_font.get_ascent(fpx) + l.size.y / lines.size() * i), lines[i], fpx,
					RUBRIC if w["what"] in ["town", "dungeon"] else INK)
	_draw_asked()
	if has_focus():                          # in his hand, or one press away from it
		_pen.draw_rect(neat.grow(5.0), Color(RUBRIC, 0.9 if held else 0.55), false, 3.0)
	if held:
		var mid := size * 0.5
		for k: Array in [[HALO, 5.0], [INK, 2.0]]:
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				_pen.draw_line(mid + d * 6.0, mid + d * 17.0, k[0], k[1], true)
	if waits() and small_font != null:
		var says := String(words.get("drawing", ""))
		var px := _px(17.0)
		_write(_pen, small_font, Vector2((size.x - small_font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) * 0.5, 22.0 + small_font.get_ascent(px)), says, px, INK)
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


## Somewhere in this round of land.
func _draw_round(at: Vector2, r: float, tone: Color) -> void:
	var parts := maxi(10, roundi(TAU * r / 13.0))
	_pen.draw_circle(at, r, Color(tone, 0.07))
	for i in parts:
		_pen.draw_arc(at, r, TAU * i / parts, TAU * (i + 0.55) / parts, 4, Color(tone, 0.7), 1.8, true)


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
