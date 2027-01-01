extends PlaceMoment
## The bridge with somebody under it: lay it on my stone. A voice asks a riddle, and a word is no answer to it: it wants the thing itself on
## the flat stone. What that is, is the tale's (`answer`): his shadow, laid across the stone while the sun stands behind him, or, by night and
## under a grey sky, the lantern that somebody left by the road; silence, for as long as he can bear it while the voice does all it can to be
## spoken to; seven steps, no more and no fewer.
## Kept: `heard` (he knows the riddle), `wrong` (how often he has said it aloud), `laid` (it lay there: only the last word is left; 2: by the
## lantern's light).
## What he was in the middle of when a load came he does again.

const DAWN_DEG := 104.0                   # AtmosphereRig.SUN_YAW_DAWN_DEG; at 19 h the same the other way

var held := 0.0                           # seconds that it has been right
var steps := -1                           # counted since he left the stone; -1: he has not been at it
var _went := 0.0
var _was := Vector3.INF
var _still := 0.0
var _tried := 0                           # how often the voice has tried to be spoken to
var _prints: Array[Transform3D] = []
var _asked := -1.0
var _lit := false                         # the lantern burns
var _sun := false


func ready() -> void:
	held = 0.0
	steps = -1
	_went = 0.0
	_still = 0.0
	_tried = 0
	_was = Vector3.INF
	_prints = []
	_lit = false
	gone("prints")
	gone("lit")
	gone("lantern")
	if ended() != 0:
		_kept()
	elif answer() == "shadow":
		_lantern()
	elif answer() == "steps" and num("laid") != 0:
		_old_steps()


func answer() -> String:
	return String(tale_row().get("answer", doc["answer"]))


## Where one stands when one calls, and the flat stone that what is owed is laid on.
func stand() -> Vector3:
	return hook_at("act:toll", 1.3, 12.0)


func side() -> float:
	return -1.0 if local(stand()).x < 0.0 else 1.0


func stone() -> Vector3:
	var q := local(stand())
	return over(side() * 2.3, 0.0, q.y - 0.35)


func voice() -> Vector3:
	var h := hook("voice")
	return h["pos"] if not h.is_empty() else at(side() * 3.5, local(stand()).y - 4.0)


func spots() -> Array:
	if ended() != 0:
		return []
	if num("laid") != 0:
		return [{"key": "last", "at": stand(), "reach": 2.0, "text": word("last")}]
	if num("heard") == 0:
		return [{"key": "ask", "at": stand(), "reach": 2.0, "text": word("ask")}]
	var out: Array = [{"key": "say", "at": stand(), "reach": 1.6, "text": word("say")}]
	if answer() == "shadow" and not _lit and not shines():
		out.append({"key": "light", "at": lantern(), "reach": 1.5, "text": word("light")})
	return out


func use(key: String) -> void:
	match key:
		"ask":
			put("heard", 1)
			_begin()
			cue("voice", voice(), 2.0, 0.7)
			say("riddle")
		"say":
			_begin()
			put("wrong", mini(num("wrong") + 1, 99))
			cue("wet", stand(), 0.0)
			give({"hurt": 0.02})
			say("a_word" if num("wrong") % 2 == 1 else "once_more")
		"light":
			_lit = true
			cue("light", lantern(), 0.0)
			_lantern()
			say("lit")
		"last":
			_question()


func _begin() -> void:
	held = 0.0
	_tried = 0
	_drop_steps()


func _question() -> void:
	var by_lamp := num("laid") == 2
	ask(word("ask_title"), word("ask_text_lamp" if by_lamp else "ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other_lamp" if by_lamp else "other")}])


func chose(id_c: String) -> void:
	if id_c in ["one", "other"]:
		end(id_c, {"long": word("long_lamp" if num("laid") == 2 else "long_sun")})


func near(dt: float, p: Vector3) -> void:
	if has_thing("candle"):
		_burn()
	if ended() != 0 or num("heard") == 0 or num("laid") != 0 or pm._asking == self:
		return
	var moved := 0.0 if _was == Vector3.INF else flat(p, _was)
	_was = p
	_still = _still + dt if moved < 0.4 * dt and legs() < 0.4 else 0.0
	match answer():
		"shadow":
			_shadow(dt, p)
		"silence":
			_silence(dt, p)
		"steps":
			_steps(moved, p)


func _laid(how := 1) -> void:
	put("laid", how)
	cue("comes", voice(), 2.0, 0.6)
	_question()


# ------------------------------------------------------------------ his shadow

func shines() -> bool:                    # (the sky is asked twice a second)
	if _asked < 0.0 or time - _asked > 0.5:
		_asked = time
		_sun = hour() > 6.2 and hour() < 18.6 and String(sky()["state"]) in ["clear", "heatwave"]
	return _sun


## Where the sun stands, flat: a point's shadow falls the other way.
static func sun_at(h: float) -> Vector3:
	var a := deg_to_rad(lerpf(DAWN_DEG, -DAWN_DEG, clampf((h - 6.0) / 13.0, 0.0, 1.0)))
	return Vector3(sin(a), 0.0, cos(a))


## How long a man's shadow is at that hour.
static func long_m(h: float) -> float:
	return 1.75 / tan(deg_to_rad(clampf(5.0 + sin(clampf((h - 5.5) / 13.5, 0.0, 1.0) * PI) * 51.0, 5.0, 60.0)))


## An old lantern stands on the other side of the road.
func lantern() -> Vector3:
	return at(-side() * 1.5, local(stone()).y + 1.9)


func _lantern() -> void:
	var lit := _lit
	thing("lantern", lantern(), yaw, Vector2(0.3, 0.3), 0.7, func(c: PoiCanvas) -> void: _draw_lantern(c, lit), false, int(lit))
	if lit:
		lamp("lit", lantern() + Vector3(0.0, 0.35, 0.0), "lamp", 1.8, 9.0).shadow_enabled = true


static func _draw_lantern(c: PoiCanvas, lit: bool) -> void:
	c.fill("rust", c.cx - 1, c.gy, c.cz - 1, c.cx + 1, c.gy, c.cz + 1)
	c.fill("lamp" if lit else "dark", c.cx, c.gy + 1, c.cz, c.cx, c.gy + 2, c.cz)
	c.fill("rust", c.cx - 1, c.gy + 3, c.cz - 1, c.cx + 1, c.gy + 3, c.cz + 1)
	for i: int in [-1, 1]:
		c.fill("rust", c.cx + i, c.gy + 1, c.cz - 1, c.cx + i, c.gy + 2, c.cz - 1)


## Does his shadow lie across the stone: the sun's, or the lantern's where there is no sun?
func shadow_on(p: Vector3) -> bool:
	var to := Vector3(stone().x - p.x, 0.0, stone().z - p.z)
	var way := -sun_at(hour())
	var long := long_m(hour()) + 0.35
	if by_lantern():
		way = Vector3(stone().x - lantern().x, 0.0, stone().z - lantern().z)
		long = way.length() - 0.3
		way = way.normalized()
	var along := to.dot(way)
	return along > 0.3 and along < long and (to - way * along).length() < rule("aside_m")


func by_lantern() -> bool:
	return _lit and not shines()


func _shadow(dt: float, p: Vector3) -> void:
	if flat(p, stone()) > 9.0 or not shadow_on(p) or _still < 0.3:
		held = 0.0
		return
	if not shines() and not _lit:
		if held <= 0.0:
			say("no_sun")
		held = 0.01                       # (said once for as long as he stands there)
		return
	if held < 0.05:
		cue("stirs", voice(), 0.0, 0.7)
		say("on_it")
		held = 0.05
	held += dt
	if held >= rule("lies_s"):
		_laid(2 if by_lantern() else 1)


# ------------------------------------------------------------------ silence

func _silence(dt: float, p: Vector3) -> void:
	if flat(p, stone()) > rule("by_m"):
		held = 0.0
		_tried = 0
		return
	if _still < 0.2:                      # gravel under a boot
		if held > 3.0:
			say("scrape")
			_tried = 0
		held = 0.0
		return
	held += dt
	var tries: Array = doc["tries_s"]
	if _tried < tries.size() and held >= float(tries[_tried]):
		_tried += 1
		cue("voice", voice(), 0.0, 0.7)
		tell(word("try%d" % _tried))
	if held >= rule("silent_s"):
		_laid()


# ------------------------------------------------------------------ seven steps

func _steps(moved: float, p: Vector3) -> void:
	if flat(p, stone()) < rule("at_stone_m"):      # at the stone: from here they count
		if steps != 0:
			_drop_steps()
		steps = 0
		_went = 0.0
		return
	if steps < 0:
		return
	_went += moved
	var n := int(_went / rule("pace_m"))
	if n > steps and n <= 40:
		steps = n
		_prints.append(_print_at(p, n))
		many("prints", _prints, Vector2(0.4, 0.4), 0.4, func(c: PoiCanvas) -> void: _print(c))
		cue("step", p, -6.0)
	if _still < rule("stop_s") or steps == 0:
		return
	if steps == int(rule("wants")):
		_keep_steps()
		_laid()
		return
	say("many" if steps > int(rule("wants")) else "few", {"n": word("num%d" % mini(steps, 10)) if steps <= 10 else word("num_more")})
	_drop_steps()


func _drop_steps() -> void:
	steps = -1
	_went = 0.0
	_prints = []
	gone("prints")


func _print_at(p: Vector3, n: int) -> Transform3D:
	var f := looks()
	var a := atan2(f.x, f.y)
	var off := Vector3(cos(a), 0.0, -sin(a)) * (0.13 if n % 2 == 0 else -0.13)
	return Transform3D(Basis(Vector3.UP, a), foot(p + off) + Vector3(0.0, -0.09, 0.0))


static func _print(c: PoiCanvas) -> void:
	c.fill("dark", c.cx, c.gy, c.cz - 1, c.cx, c.gy, c.cz + 1)


static func _big_print(c: PoiCanvas) -> void:
	c.disc("dark", c.cx, c.cz, 2.6, c.gy, c.gy)
	for q in 3:
		c.fill("dark", c.cx - 2 + q * 2, c.gy, c.cz + 3, c.cx - 2 + q * 2, c.gy, c.cz + 4)


## The seven are kept by where they go: whole decimetres from the stone, and the way.
func _keep_steps() -> void:
	var a := local(_prints[0].origin)
	var b := local(_prints[-1].origin)
	for k: Array in [["ax", a.x], ["az", a.y], ["bx", b.x], ["bz", b.y]]:
		put(String(k[0]), roundi(float(k[1]) * 10.0))


func _old_steps() -> void:
	var a := Vector2(num("ax"), num("az")) * 0.1
	var b := Vector2(num("bx"), num("bz")) * 0.1
	if a.is_equal_approx(b):              # (an end that was not walked to: up the road)
		a = Vector2(0.9, local(stand()).y + 1.2)
		b = a + Vector2(-0.4, 4.5)
	var way := PoiBody.turn(b - a, yaw)
	var turn_ := atan2(way.x, way.y)
	var small: Array[Transform3D] = []
	for i in 7:
		var q := a.lerp(b, float(i) / 6.0) + (b - a).orthogonal().normalized() * (0.13 if i % 2 == 0 else -0.13)
		small.append(Transform3D(Basis(Vector3.UP, turn_), at(q.x, q.y) + Vector3(0.0, -0.09, 0.0)))
	many("prints", small, Vector2(0.4, 0.4), 0.4, func(c: PoiCanvas) -> void: _print(c))


# ------------------------------------------------------------------ for good

func _kept() -> void:
	var one := String(end_row()["id"]) == "one"
	var top := stone() + Vector3(0.0, 0.375, 0.0)
	match answer():
		"shadow":
			if one:
				thing("outline", top - Vector3(0.0, 0.06, 0.0), yaw, Vector2(0.5, 0.5), 0.4, func(c: PoiCanvas) -> void: _outline(c))
			else:
				thing("candle", top, yaw, Vector2(0.3, 0.3), 0.6, func(c: PoiCanvas) -> void: _candle(c))
				_burn()
		"silence":
			if one:
				_straw()
			else:
				thing("hats", top, yaw, Vector2(0.6, 0.4), 0.8, func(c: PoiCanvas) -> void: _hats(c))
		"steps":
			_old_steps()
			if one:                       # ... and beside them somebody else's, going the same way
				var big: Array[Transform3D] = []
				var z0 := local(stand()).y + 0.6
				for i in 6:
					big.append(Transform3D(Basis(Vector3.UP, yaw), at(-side() * (0.5 + 0.9 * float(i % 2)), z0 + 1.35 * float(i)) + Vector3(0.0, -0.09, 0.0)))
				many("big", big, Vector2(0.6, 0.7), 0.4, func(c: PoiCanvas) -> void: _big_print(c))


## A head with a hat on, shoulders, and no more: what lay there, scratched round.
static func _outline(c: PoiCanvas) -> void:
	var rows: Array = ["..###..", "..#.#..", ".#####.", "#.....#", "#.....#", "#.....#"]
	for k in rows.size():
		for i in 7:
			if String(rows[k])[i] == "#":
				c.fill("char", c.cx - 3 + i, c.gy, c.cz - 3 + k, c.cx - 3 + i, c.gy, c.cz - 3 + k)


static func _candle(c: PoiCanvas) -> void:
	c.disc("bone", c.cx, c.cz, 1.5, c.gy, c.gy)
	c.fill("bone", c.cx, c.gy + 1, c.cz, c.cx, c.gy + 2, c.cz)


static func _hats(c: PoiCanvas) -> void:
	for h: Array in [[-2, "straw"], [2, "hide"]]:
		c.disc(String(h[1]), c.cx + int(h[0]), c.cz, 2.2, c.gy, c.gy)
		c.disc(String(h[1]), c.cx + int(h[0]), c.cz, 1.2, c.gy + 1, c.gy + 2)
	c.disc("char", c.cx - 2, c.cz, 2.0, c.gy + 3, c.gy + 3)
	c.disc("char", c.cx - 2, c.cz, 1.0, c.gy + 4, c.gy + 4)


## Straw over the road, as one lays it before a house where somebody sleeps badly.
func _straw() -> void:
	var z0 := local(stand()).y - 3.0
	var beds: Array[Transform3D] = []
	for i in 14:
		var x := -1.2 + 0.8 * float(i % 4) + (0.3 if i % 3 == 0 else 0.0)
		beds.append(Transform3D(Basis(Vector3.UP, yaw + 0.7 * float(i)), at(x, z0 + 0.62 * float(i)) + Vector3(0.0, -0.05, 0.0)))
	many("straw", beds, Vector2(0.9, 0.9), 0.4, func(c: PoiCanvas) -> void: _bed(c))


static func _bed(c: PoiCanvas) -> void:
	for q in 26:
		var a := float(q) * 2.4
		var r := 5.6 * sqrt(float(q) / 26.0)
		var i := c.cx + roundi(cos(a) * r)
		var k := c.cz + roundi(sin(a) * r)
		c.fill("straw", i - q % 2, c.gy, k, i + q % 2, c.gy, k + (q + 1) % 2)


## The candle on the stone burns by night.
func _burn() -> void:
	lamp("flame", stone() + Vector3(0.0, 0.85, 0.0), "lamp", 1.2 if hour() > 18.5 or hour() < 6.0 else 0.0, 7.0)
