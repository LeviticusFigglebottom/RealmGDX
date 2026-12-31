extends PlaceMoment
## The wreckers' light: two lights in one line. By night, out over the reef, somebody looks for the way in. There is one gap in the white
## water. On the rock stands a woman with a lamp, who does not move; he has another, and walks behind her, inland, to and fro, till he sees
## her light stand over the gap. There he sets his own down: now there are two, one behind the other, and that is a road. Set down beside
## the line, a voice calls, and stands off, and he is told to which side.
## Kept: `gap` (which way the gap lies, from the first time on), `met`, `tries`, `in` (she has come through), `far` (how far behind the rock
## the lantern stands, in decimetres). A lantern on the way, and a ship under way, begin again after a load.

enum {STANDS, CARRIES, COMES}

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")      # (its `role`: a dye by its own name)
const REEF := 26                          # pieces of white water, half to each side of the gap
const CLEAR_M := 4.2                      # so far off the spot where the place's own card is opened its key keeps

const OFFS: Array[float] = [18.0, -18.0, 11.0, -11.0]      # so far beside the place's middle line the gap lies, metres

var mode := STANDS
var rock := Vector3.ZERO                  # where she stands
var gap := Vector3.ZERO                   # the way in, out there
var inland := Vector3.ZERO                # from the gap over the rock, flat
var lamp_at := Vector3.ZERO               # the lantern on the ground
var _night := true
var _floor := INF
var _n := 0
var _t := 0.0
var _drift := 0.0
var _from := Vector3.ZERO


func ready() -> void:
	if _floor != floor_y:                 # (its ground has come)
		_floor = floor_y
		rock = hook_at("inside", 0.0, -2.1)
		_n = num("gap") - 1 if num("gap") != 0 else _easiest()
		gap = gap_of(_n)
		var v := rock - gap
		inland = Vector3(v.x, 0.0, v.z).normalized()
	mode = STANDS
	_t = 0.0
	_night = in_hours()
	lamp_at = first_place()
	for i in 5:
		no_folk("man%d" % i)
	no_folk("keeper")
	gone("ship")
	gone("reef")
	gone("columns")
	gone("lantern")
	gone("glim")
	gone("hers")
	gone("her_lamp")
	if ended() != 0:
		_kept()
		return
	if num("in") != 0:
		lamp_at = on_line(float(num("far")) * 0.1)
	_lantern()
	if not _night:
		return
	_stand_by(rock, "keeper", doc["keeper"])
	_her_light()
	for i in int(rule("men")):
		var p := _land(lamp_at + (_right() * -_side_of_line()) * (2.2 + 0.9 * float(i)) + inland * (1.6 + 0.5 * float(i % 2)))
		folk("man%d" % i, doc["man"], p, StandIns.yaw_to(p, lamp_at))
	_reef()
	if num("in") == 0:
		_ship()


# ------------------------------------------------------------------ the line

func gap_of(n: int) -> Vector3:
	return _face(over(OFFS[n], 0.0, -rule("gap_m")))


## The gap whose line goes over the easiest ground inland, and that lies in the water, where there is any.
func _easiest() -> int:
	var best := 0
	var least := INF
	for n in OFFS.size():
		var g := gap_of(n)
		var v := rock - g
		var way := Vector3(v.x, 0.0, v.z).normalized()
		var a := _land(rock + way * 14.0)
		var bad := way_cost(a, way, 7.0) + way_cost(a, way.cross(Vector3.UP), 4.0) + way_cost(a, -way.cross(Vector3.UP), 4.0)
		bad += (0.0 if _wet(g) else 3.0) + draw01("gap%d" % n, false) * 0.8
		if bad < least:
			least = bad
			best = n
	return best


func _wet(p: Vector3) -> bool:
	return _water(p) > -INF


func _water(p: Vector3) -> float:         # the water's face there, -INF where it is dry
	var w: Variant = lv.get(&"world")
	var reg: Variant = (w as Object).get(&"region") if w is Object else null
	if reg is Object and is_instance_valid(reg) and (reg as Object).has_method(&"water_y"):
		var y := float((reg as Object).call(&"water_y", p.x, p.z))
		if y > -1000.0:
			return y
	return -INF


func _face(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(PlaceMoments.ground(lv, p), _water(p)), p.z)


func _land(p: Vector3) -> Vector3:
	return Vector3(p.x, PlaceMoments.ground(lv, p), p.z)


## The place `m` behind the rock where her light stands over the gap.
func on_line(m: float) -> Vector3:
	return _land(rock + inland * m)


func _right() -> Vector3:                 # to the right of whoever looks out to sea
	return (-inland).cross(Vector3.UP)


## How far beside the line a point lies, metres; over 0: too far to the right.
func beside(p: Vector3) -> float:
	return (p - rock).dot(_right())


func behind(p: Vector3) -> float:         # how far behind her light
	return (p - rock).dot(inland)


## Does it stand in one with hers, over the gap?
func in_one(p: Vector3) -> bool:
	return absf(beside(p)) <= rule("line_m") and behind(p) >= rule("near_m") and behind(p) <= rule("most_m")


## Where the lantern stands at first: before the place, well beside the line, on the side where the path is.
func first_place() -> Vector3:
	var z := half.y + 1.2
	var a := local(rock)
	var b := local(gap)
	var p := rock
	for more in 14:                        # clear of where the place's own card is opened
		var x := a.x + (a.x - b.x) * (z - a.y) / maxf(a.y - b.y, 1.0)
		p = _land(at(x + (1.0 if x < 0.0 else -1.0) * 3.6, z))
		if flat(p, spot()) >= CLEAR_M:
			break
		z += 0.5
	return p


## Where one speaks to them: at the lantern, or, where that is too near the place's own spot, farther back in the line.
func talk_at() -> Vector3:
	var m := behind(lamp_at)
	while flat(on_line(m), spot()) < CLEAR_M and m < 40.0:
		m += 0.5
	return on_line(m)


func _side_of_line() -> float:            # on which side of the line the lantern stands at first
	return -signf(beside(first_place()))


# ------------------------------------------------------------------ what one sees

func _stand_by(p: Vector3, name: String, who: Dictionary) -> void:
	folk(name, who, p, atan2(inland.x, inland.z), "idle_look", "lantern")


## Her lamp, held up on a stick, so that from far inland it is one clear light against the sea.
func _her_light() -> void:
	thing("her_lamp", rock + inland * 0.45, atan2(inland.x, inland.z), Vector2(0.5, 0.5), 2.6, func(c: PoiCanvas) -> void:
		bar(c, "timber", Vector3.ZERO, Vector3(0.0, 1.6, 0.0), 1)
		lump(c, "lamp", Vector3(0.0, 1.95, 0.0), Vector3(0.27, 0.34, 0.27), 0.0)
		box(c, "dark", Vector3(-0.25, 2.3, -0.25), Vector3(0.24, 2.36, 0.24)))
	lamp("hers", rock + Vector3(0.0, 1.95, 0.0) + inland * 0.9, "lamp", 2.4, 10.0)


func _lantern() -> void:
	thing("lantern", lamp_at, atan2(inland.x, inland.z), Vector2(0.5, 0.5), 1.0, func(c: PoiCanvas) -> void: _draw_lantern(c, 0))
	if _night:
		lamp("glim", lamp_at + Vector3(0.0, 0.7, 0.0), "lamp", 1.4, 7.0)


static func _draw_lantern(c: PoiCanvas, y: int) -> void:
	c.fill("iron", c.cx - 2, c.gy + y, c.cz - 2, c.cx + 1, c.gy + y, c.cz + 1)               # theme-lint: ok (a palette role)
	c.fill("lamp", c.cx - 1, c.gy + y + 1, c.cz - 1, c.cx, c.gy + y + 3, c.cz)
	for q: Vector2i in [Vector2i(-2, -2), Vector2i(1, -2), Vector2i(-2, 1), Vector2i(1, 1)]:
		c.fill("iron", c.cx + q.x, c.gy + y + 1, c.cz + q.y, c.cx + q.x, c.gy + y + 3, c.cz + q.y)      # theme-lint: ok (a palette role)
	c.fill("iron", c.cx - 2, c.gy + y + 4, c.cz - 2, c.cx + 1, c.gy + y + 4, c.cz + 1)       # theme-lint: ok (a palette role)


## White water in a row across the sea, and one place in it where there is none.
func _reef() -> void:
	var rows: Array[Transform3D] = []
	for q in REEF:
		var s := 1.0 if q % 2 == 0 else -1.0
		var n := q / 2
		var p := gap + _right() * s * (rule("gap_wide_m") + 5.0 + 3.6 * float(n)) - inland * (0.9 * float(n * 5 % 3))
		rows.append(Transform3D(Basis(Vector3.UP, float(q) * 1.9).scaled(Vector3(1.0, 0.7 + 0.2 * float(n * 7 % 4), 1.0)), _face(p)))
	many("reef", rows, Vector2(3.4, 3.4), 3.2, func(c: PoiCanvas) -> void:
		D.role(c, "surf", ["whitewash"], true)       # it shines a little by itself, as the sea does there of a warm night
		lump(c, "rubble", Vector3(0.0, 0.6, 0.0), Vector3(1.5, 1.4, 1.3), 0.25)
		for q in 9:
			var a := float(q) * TAU / 9.0
			lump(c, "surf", Vector3(sin(a) * 1.8, 0.3 + 0.25 * sin(float(q) * 2.3), cos(a) * 1.8), Vector3(1.1, 0.75, 1.1), 0.6))
	# On both sides of the gap the sea breaks on a tooth of rock and is thrown up high: two white columns.
	var two: Array[Transform3D] = []
	for s: float in [-1.0, 1.0]:
		two.append(Transform3D(Basis(Vector3.UP, s), _face(gap + _right() * s * (rule("gap_wide_m") + 1.4))))
	many("columns", two, Vector2(2.6, 2.6), 10.5, func(c: PoiCanvas) -> void:
		D.role(c, "surf", ["whitewash"], true)
		lump(c, "rubble", Vector3(0.0, 0.8, 0.0), Vector3(1.4, 2.4, 1.3), 0.25)
		for q in 15:
			var u := float(q) / 14.0
			var wide := 0.75 + 0.75 * absf(u - 0.35)
			lump(c, "surf", Vector3(0.45 * sin(float(q) * 2.4), 0.5 + 8.2 * u, 0.45 * cos(float(q) * 1.7)), Vector3(wide, 0.75, wide), 0.7)
		for q in 7:                            # and falls again
			var a := float(q) * TAU / 7.0
			lump(c, "surf", Vector3(sin(a) * 1.5, 6.6 + 0.9 * sin(float(q) * 1.9), cos(a) * 1.5), Vector3(0.4, 0.6, 0.4), 0.7))


func _ship() -> void:
	thing("ship", _out(), 0.0, Vector2(2.4, 5.6), 9.0, _draw_ship.bind(String(tale_row().get("ship", doc["ship"]))))
	_lay_ship(_out(), _right())


func _out() -> Vector3:                   # where she stands off and on
	return _face(gap - inland * 20.0 + _right() * sin(_drift * 0.11) * 17.0)


func _lay_ship(p: Vector3, way: Vector3) -> void:
	var n := get_thing("ship")
	if n != null:
		n.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.BACK, 0.05 * sin(_drift * 1.1)), p + Vector3(0.0, 0.12 * sin(_drift * 0.9), 0.0))


## Her front is +z. A boat, a ship, or a ship with paper lanterns.
static func _draw_ship(c: PoiCanvas, what: String) -> void:
	var k := 0.62 if what == "boat" else 1.0
	var wood := "deadwood" if what == "ghost" else "bark"
	var light := "glow" if what == "ghost" else "lamp"
	for q in 11:
		var z := (-4.6 + 0.92 * float(q)) * k
		var w := (0.55 + 1.25 * sqrt(maxf(1.0 - pow((float(q) - 4.6) / 6.6, 2.0), 0.0))) * k
		var y := (1.3 + 0.03 * pow(float(q) - 5.0, 2.0)) * k
		box(c, wood, Vector3(-w, 0.0, z - 0.48 * k), Vector3(w, y, z + 0.48 * k))
	bar(c, "timber", Vector3(0.0, 1.0, 0.4 * k), Vector3(0.0, 8.0 * k, 0.4 * k), 2)
	bar(c, "timber", Vector3(-1.9 * k, 6.2 * k, 0.5 * k), Vector3(1.9 * k, 6.2 * k, 0.5 * k), 1)
	D.role(c, "sail", ["tunic" if what == "ghost" else "found"], true)             # the night is on it
	D.role(c, "surf", ["whitewash"], true)
	for q in 9:
		var y2 := (2.9 + 0.38 * float(q)) * k
		box(c, "sail", Vector3(-1.75 * k, y2, (0.55 + 0.35 * sin(PI * float(q) / 8.0)) * k), Vector3(1.75 * k, y2 + 0.38 * k, (0.68 + 0.35 * sin(PI * float(q) / 8.0)) * k))
	for x: float in [-1.0, 1.0]:
		lump(c, "surf", Vector3(x * 0.8 * k, 0.15, 4.7 * k), Vector3(0.55, 0.2, 0.5), 0.5)
	lump(c, light, Vector3(0.0, 7.4 * k, 0.7 * k), Vector3(0.42, 0.42, 0.42), 0.0)
	lump(c, light, Vector3(0.0, 2.6 * k, 4.4 * k), Vector3(0.42, 0.42, 0.42), 0.0)
	bar(c, "timber", Vector3(0.0, 1.2 * k, 4.4 * k), Vector3(0.0, 2.1 * k, 4.4 * k), 1)
	if what == "feast":
		for q in 9:
			var x := -1.8 + 0.45 * float(q)
			lump(c, "lamp" if q % 2 == 0 else "cloth", Vector3(x, 3.4 + 0.2 * absf(float(q) - 4.0), 0.9), Vector3(0.15, 0.18, 0.15), 0.0)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("in") != 0:
		return [{"key": "ashore", "at": talk_at(), "reach": 2.6, "text": word("ashore")}]
	match mode:
		STANDS:
			return [{"key": "take", "at": lamp_at, "reach": 1.9, "text": word("take" if num("met") == 0 or not _night else "take_on")}]
		CARRIES:
			return [{"key": "set", "at": me(), "reach": 2.0, "text": word("set")}]
	return []


func use(key: String) -> void:
	match key:
		"take":
			if not in_hours():
				say("by_day")
			elif num("met") == 0:
				ask(word("met_title"), word("met_text"), [{"id": "go", "text": word("go")}, {"id": "leave", "text": word("not_now")}])
			else:
				_take()
		"set":
			_set_down()
		"ashore":
			_question()


func chose(id_c: String) -> void:
	if id_c == "go" and num("in") == 0:
		put("met", 1)
		put("gap", _n + 1)
		_take()
	elif id_c in ["one", "other"] and num("in") != 0:
		end(id_c)


func _question() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func _take() -> void:
	mode = CARRIES
	cue("take", me(), 0.0)
	say("taken" if num("tries") == 0 else "taken_on")


func _set_down() -> void:
	var p := me()
	lamp_at = _land(p + Vector3(looks().x, 0.0, looks().y) * 0.45)
	mode = STANDS
	_lantern()
	cue("set", p, 0.0)
	if in_one(p):
		lamp_at = on_line(behind(p))      # (she shifts it by a hand's breadth)
		_lantern()
		put("far", roundi(behind(p) * 10.0))
		mode = COMES
		_t = 0.0
		_from = _out()
		cue("call", _from, 4.0, 1.0, 200.0)
		say("right")
		return
	var off := lamp_at - spot()            # beside the line it does not matter to a step where it stands
	if flat(lamp_at, spot()) < CLEAR_M:
		lamp_at = _land(spot() + (Vector3(off.x, 0.0, off.z).normalized() if Vector2(off.x, off.z).length() > 0.05 else inland) * CLEAR_M)
		_lantern()
	put("tries", mini(num("tries") + 1, 99))
	cue("call", _out(), 2.0, 0.9, 200.0)
	if behind(p) < rule("near_m"):
		say("too_near")
	elif behind(p) > rule("most_m"):
		say("too_far")
	else:
		var to := "l" if beside(p) > 0.0 else "r"
		var n := roundi(absf(beside(p)) / 0.8)
		if num("tries") < 2 or n < 2:
			say("wrong_l" if to == "l" else "wrong_r")
		else:
			say("more_l" if to == "l" else "more_r", {"n": str(n)})


# ------------------------------------------------------------------ out there

func near(dt: float, p: Vector3) -> void:
	if _night != in_hours():
		again()
		return
	if ended() != 0 or not _night:
		return
	var t := minf(dt, 0.1)
	_drift += t
	if num("in") != 0:
		return
	if mode == COMES:
		_come(t)
		return
	_lay_ship(_out(), _right() * (1.0 if cos(_drift * 0.11) >= 0.0 else -1.0))
	if mode != CARRIES:
		return
	var hand := p + Vector3(looks().x, 0.0, looks().y) * 0.4 + _right_hand() * 0.35
	get_thing("lantern").global_position = hand + Vector3(0.0, 0.45, 0.0)
	get_thing("glim").global_position = hand + Vector3(0.0, 1.1, 0.0)
	if flat(p, rock) > rule("lost_m"):
		mode = STANDS
		lamp_at = first_place()
		_lantern()
		say("left")


func _right_hand() -> Vector3:
	return Vector3(looks().x, 0.0, looks().y).cross(Vector3.UP)


## She turns, sets her own two lights one over the other, and comes in along the line, close by.
func _come(t: float) -> void:
	_t += t
	var k := _t / rule("comes_s")
	var a := _face(gap - inland * 20.0)
	var b := _face(rock - inland * rule("lee_m") + _right() * 9.0)      # clear of her light and of the mast
	if k < 0.2:
		_lay_ship(_from.lerp(a, k / 0.2), (a - _from).normalized().lerp(inland, k / 0.2).normalized())
	else:
		_lay_ship(a.lerp(b, minf((k - 0.2) / 0.8, 1.0)), inland)
	if k >= 1.0 and pm._asking != self:
		put("in", 1)
		mode = STANDS
		_question()


# ------------------------------------------------------------------ for good

func _kept() -> void:
	var stays := String(end_row().get("stays", "post"))
	lamp_at = on_line(float(num("far")) * 0.1 if num("far") > 0 else 12.0)
	if _night:
		_her_light()
		if stays in ["post", "post_ribbon"]:
			lamp("glim", lamp_at + Vector3(0.0, 2.3, 0.0), "lamp", 1.8, 9.0)
		if end_row().has("sits"):
			_stand_by(rock, "keeper", doc[String(end_row()["sits"])])
	thing("lantern", lamp_at, atan2(inland.x, inland.z), Vector2(1.3, 1.3), 2.8, _draw_stays.bind(stays), stays.begins_with("post"), hash(stays))


static func _draw_stays(c: PoiCanvas, what: String) -> void:
	match what:
		"post", "post_ribbon":
			c.fill("timber", c.cx - 1, c.gy, c.cz - 1, c.cx, c.gy + 15, c.cz)
			lump(c, "soil", Vector3(0.0, 0.05, 0.0), Vector3(0.45, 0.16, 0.45), 0.2)
			_draw_lantern(c, 16)
			if what == "post_ribbon":
				box(c, "canvas", Vector3(-0.2, 1.3, -0.2), Vector3(0.2, 1.45, 0.2))
				box(c, "canvas", Vector3(0.15, 0.8, 0.15), Vector3(0.25, 1.35, 0.25))
		"ring":                                # where it stood nothing freezes
			c.ring("moss", c.cx, c.cz, 5.4, 0.0, c.gy, c.gy)
			for q in 5:
				lump(c, "accent", Vector3(0.35 * sin(float(q) * 1.3), 0.18, 0.35 * cos(float(q) * 1.3)), Vector3(0.08, 0.1, 0.08), 0.0)
		"wreath":
			c.ring("leaf", c.cx, c.cz, 5.0, 3.0, c.gy, c.gy + 1)
			for q in 6:
				lump(c, "accent", Vector3(0.5 * sin(float(q) * 1.05), 0.25, 0.5 * cos(float(q) * 1.05)), Vector3(0.1, 0.1, 0.1), 0.0)
		_:                                     # caps of four, on a stone
			lump(c, "stone", Vector3(0.0, 0.1, 0.0), Vector3(0.7, 0.28, 0.45), 0.1)
			for x: float in [-0.4, -0.12, 0.16, 0.42]:
				box(c, "hide", Vector3(x - 0.1, 0.34, -0.1), Vector3(x + 0.08, 0.46, 0.1))
