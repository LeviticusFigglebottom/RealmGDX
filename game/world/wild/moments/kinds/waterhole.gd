extends PlaceMoment
## The waterhole: the truce (MOMENTS.md 15). Three places to lie: by the leaning tree, in the hide, behind the stones. Whoever has the wind
## blowing from him to where they drink is smelt, and that was the evening (`spoilt`: its day). The way of the wind can be read from a thread
## on a stick, by eye or in words. The last who comes is let drink, or not: two ends.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")

enum {QUIET, LIES, THERE, FLED}

var mode := QUIET
var began := 0.0
var side := 1.0                           # the hand of the leaning tree
var _from := Vector3.ZERO                 # where he lies
var _smelt := false                       # the wind as it was when he lay down: it does not turn on him after that
var _came := 0                            # how many of the guests have come
var _recs: Array = []                     # [record, from, to, the time it set out]: none without a display
var _thread := 0.0


func ready() -> void:
	mode = QUIET
	_recs = []
	_came = 0
	var h := hook("lurk")
	if not h.is_empty():
		var q: Vector3 = h["pos"]
		side = -1.0 if PoiBody.turn(Vector2(q.x, q.z) - mid, -yaw).x < 0.0 else 1.0
	for i in 3:
		thing("bed%d" % i, bed(i), yaw, Vector2(1.1, 0.8), 0.6, func(c: PoiCanvas) -> void:
			c.disc("straw", c.cx, c.cz, 5.0, c.gy - 1, c.gy)
			for q in 9:                          # and a few blades that stood up again
				var a := TAU * float(q) / 9.0
				var x := c.cx + roundi(cos(a) * 5.6)
				var k := c.cz + roundi(sin(a) * 5.6)
				c.fill("straw", x, c.gy - 1, k, x, c.gy + q % 3, k))
	var s := stick()
	carved("stick", s, yaw, Vector2(0.4, 0.4), 1.9, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "wand", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_stick}))      # theme-lint: ok (a form of PoiFine)
	carved("thread", s + TIP, 0.0, Vector2(0.9, 0.3), 0.5, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "ribbon", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_ribbon}))
	if ended() == 1:
		_draw_kept()
	elif ended() == 2:
		_draw_broke()


## 0 by the leaning tree, 1 in the hide, 2 behind the stones.
func bed(i: int) -> Vector3:
	match i:
		0:
			return hook_at("lurk", side * 10.4, 2.2)
		1:
			return at(side * 5.2, 9.6)
	return at(-side * 7.4, 4.6)


## At the edge of the trodden way, a step aside of it.
func stick() -> Vector3:
	return at(side * STICK_X, 8.4)


const STICK_X := 2.5
const TIP := Vector3(0.05, 1.52, 0.02)     # where the ribbon is tied


## A peeled hazel wand, a little crooked: a thumb thick at the ground, a finger at its tip, the stub of a twig left on.
static func _draw_stick(f: PoiFine, _more: Dictionary) -> void:
	var line: Array[Vector3] = [Vector3(0.0, -0.3, 0.0), Vector3(0.035, 0.42, 0.01), Vector3(-0.012, 0.9, 0.035), Vector3(0.03, 1.3, 0.0), TIP + Vector3(0.0, 0.1, 0.0)]
	for i in line.size() - 1:
		var k := float(i) / float(line.size() - 1)
		f.pole(line[i], line[i + 1], lerpf(0.021, 0.011, k), lerpf(0.021, 0.011, k + 0.25), "bone", 0.96 if i % 2 == 0 else 1.03, 7)
	f.pole(line[2], line[2] + Vector3(0.05, 0.09, -0.02), 0.008, 0.005, "bone", 0.9, 5)
	f.pole(TIP - Vector3(0.0, 0.016, 0.0), TIP + Vector3(0.0, 0.016, 0.0), 0.017, 0.017, "cloth", 1.0, 7)      # the knot


## A ribbon as long as an arm, two fingers wide, with a wave in it; `_blow` turns it, and lets it hang.
static func _draw_ribbon(f: PoiFine, _more: Dictionary) -> void:
	for tail: Array in [[0.74, 0.0, 0.03], [0.5, -0.05, -0.035]]:
		f.cloth(12, 2, func(u: float, v: float) -> Vector3: return Vector3(0.01 + u * float(tail[0]), float(tail[1]) * u + (0.5 - v) * 0.045, sin(u * 8.0 + float(tail[2]) * 40.0) * 0.045 * u + float(tail[2]) * u),
			func(_u: float, _v: float) -> String: return "cloth")


func drink() -> Vector3:
	return at(0.4, 1.9)


## Does what blows there bring his scent to them, when he lies at bed `i`?
func smelt_at(i: int) -> bool:
	var w := wind()
	if float(w["mps"]) < rule("calm_mps"):
		return false
	var b := bed(i)
	var d := drink()
	return (w["to"] as Vector2).normalized().dot(Vector2(d.x - b.x, d.z - b.z).normalized()) >= rule("lee")


func spots() -> Array:
	if ended() != 0:
		return []
	match mode:
		QUIET:
			var out: Array = [{"key": "wind", "at": stick(), "text": word("wind")}]
			for i in 3:
				out.append({"key": "lie%d" % i, "at": bed(i), "text": word("lie")})
			return out
		THERE:
			return [{"key": "out", "at": _from, "text": word("out")}]
	return []


func use(key: String) -> void:
	match key:
		"wind":
			_say_wind()
		"out":
			sound("water_splash_1", drink(), 2.0)
			_flee()
			mode = QUIET
			end("broke")
		_:
			_lie(key.right(1).to_int())


func _say_wind() -> void:
	var w := wind()
	if float(w["mps"]) < rule("calm_mps"):
		say("hangs")
		return
	var to: Vector2 = w["to"]
	var l := PoiBody.turn(to, -yaw)
	var how := "to_water" if l.y < 0.0 else "to_land"
	if absf(l.x) > absf(l.y):
		how = "to_tree" if l.x * side > 0.0 else "to_stones"
	say("blows", {"dir": pm.pl._dir_word(Vector3.ZERO, Vector3(to.x, 0.0, to.y)), "how": word(how)})


func _lie(i: int) -> void:
	if num("spoilt", -1) == day():
		say("spoilt")
		return
	if not in_hours():
		var to := rule("wait_to") - hour()
		if to > 0.0 and hour() > 4.0:
			pass_minutes(int(to * 60.0))
		say("waited" if in_hours() else "late")
		return
	_from = me()
	_smelt = smelt_at(i)
	_came = 0
	mode = LIES
	began = time
	sound("pl_wind_grass", bed(i), -8.0)
	say("down")


func near(dt: float, p: Vector3) -> void:
	_blow(dt)
	_walk()
	match mode:
		LIES:
			_wait(p)
		THERE:
			if flat(p, _from) > rule("stir_m"):
				_gone("seen")
			elif time - began > rule("drink_s"):
				mode = QUIET
				_flee(1.5)
				end("kept")
		FLED:
			if time - began > 3.0:
				mode = QUIET
				_hide()


func _wait(p: Vector3) -> void:
	var since := time - began
	if flat(p, _from) > rule("stir_m"):
		_gone("seen")
		return
	if _smelt and since > rule("nose_s"):
		_gone("lifted")
		return
	var gs: Array = doc["guests"]
	if _came >= gs.size() or since < float(gs[_came][2]):
		return
	var g: Array = gs[_came]
	_came += 1
	say(String(g[0]))
	sound(String(g[1]), drink(), 2.0, 1.0, 60.0)
	match String(g[0]):
		"deer":
			_bring("deer", -2.6, 2.4, 1.0)
			_bring("deer", -4.0, 2.7, 0.9)
		"boar":
			_bring("boar", 3.4, 2.2, 1.0)
		"last":
			var ls: Array = tale_row().get("last_beasts", doc["last_beasts"])
			for l: Array in ls:
				_bring(String(l[0]), float(l[1]), float(l[2]), float(l[3]))
			if ls.is_empty():
				_draw_man()
			mode = THERE
			began = time


## The evening is over: they have smelt him, or seen him.
func _gone(why: String) -> void:
	put("spoilt", day())
	mode = FLED
	began = time
	_flee()
	say(why)
	sound("deer_alarm_1", drink(), 4.0, 1.0, 80.0)


# ------------------------------------------------------------------ what is seen of them

func _bring(species: String, x: float, z: float, k: float) -> void:
	var from := over(x * 0.6, 0.0, 14.5)
	var b := beast(species, from, yaw + PI, "stand", k)
	if not b.is_empty():
		_recs.append([b, from, over(x, 0.0, z), time, 2.4])


func _flee(mps := 5.5) -> void:
	for r: Array in _recs:
		r[1] = (r[0] as Dictionary)["pos"]
		r[2] = over(signf((r[2] as Vector3).x - mid.x) * 3.0, 0.0, 18.0)
		r[3] = time
		r[4] = mps
	gone("man")
	gone("white")


func _hide() -> void:
	for r: Array in _recs:
		(r[0] as Dictionary)["shown"] = false
	_recs.clear()


func _walk() -> void:
	for r: Array in _recs:
		var a: Vector3 = r[1]
		var b: Vector3 = r[2]
		var q := a.move_toward(b, (time - float(r[3])) * float(r[4]))
		(r[0] as Dictionary)["pos"] = Vector3(q.x, PlaceMoments.ground(lv, q), q.z)
	if mode == THERE and not _recs.is_empty() and int(rule("white")) == 1:      # the white hart: light lies on him where none is
		lamp("white", ((_recs[-1] as Array)[0] as Dictionary)["pos"] + Vector3(0.0, 1.9, 0.0) + (_from - drink()).normalized() * 1.2, "bone", 2.2, 3.6)


func _draw_man() -> void:
	thing("man", drink(), yaw + PI, Vector2(0.5, 0.9), 1.0, func(c: PoiCanvas) -> void:
		var f := D.Frame.new(c, Vector3.ZERO)
		f.bar("bone", Vector3(0.0, 0.62, -0.5), Vector3(0.0, 0.5, 0.25), 0.3)
		f.box("hide", Vector3(-0.11, 0.15, 0.3), Vector3(0.11, 0.4, 0.56))
		for s: float in [-0.15, 0.15]:
			f.bar("bone", Vector3(s, 0.5, 0.2), Vector3(s * 1.4, 0.0, 0.3), 0.13)
			f.bar("bone", Vector3(s, 0.6, -0.5), Vector3(s * 1.2, 0.05, -0.25), 0.15)
			f.bar("bone", Vector3(s * 1.2, 0.05, -0.25), Vector3(s * 1.2, 0.05, -0.75), 0.13))


## The thread turns with the wind, and flaps with it; in a calm it hangs.
func _blow(dt: float) -> void:
	var t := get_thing("thread")
	if t == null:
		return
	var w := wind()
	var to: Vector2 = w["to"]
	var mps := float(w["mps"])
	var calm := mps < rule("calm_mps")
	_thread = lerp_angle(_thread, atan2(-to.y, to.x), minf(dt * 2.0, 1.0))
	var lift := clampf((mps - rule("calm_mps")) / 4.0, 0.0, 1.0)      # a breath lifts it a little, a wind lays it straight
	t.rotation = Vector3(0.0, _thread + (0.03 * sin(time * 0.9) if calm else 0.14 * sin(time * (2.0 + 0.5 * mps))), -1.45 if calm else lerpf(-0.95, -0.08, lift) + 0.1 * sin(time * 3.1))


## Which bed was his is reckoned from the nearest to where he lay; a load knows it by its number.
func _draw_kept() -> void:
	if num("bed", -1) < 0:
		var best := 0
		for i in 3:
			if flat(bed(i), _from) < flat(bed(best), _from):
				best = i
		put("bed", best)
	var b := bed(num("bed"))
	thing("prints", b, yaw, Vector2(1.9, 1.9), 0.5, func(c: PoiCanvas) -> void:
		for q in 14:                             # close up, all round, pair by pair
			var a := TAU * float(q) / 14.0
			var r := 1.15 + 0.4 * float(q % 3) * 0.5
			var i := c.vi(cos(a) * r)
			var k := c.vk(sin(a) * r)
			c.fill("dark", i, c.gy - 1, k, i, c.gy, k + 1)
			c.fill("dark", i + 2, c.gy - 1, k, i + 2, c.gy, k + 1))
	if posmod(tale, 3) == 2:
		thing("blanket", b, yaw + 0.3, Vector2(0.6, 0.5), 0.5, func(c: PoiCanvas) -> void:
			D.Frame.new(c, Vector3.ZERO).box("cloth", Vector3(-0.4, 0.0, -0.28), Vector3(0.4, 0.22, 0.28)))
	beast("deer", foot(b + (drink() - b).normalized() * 3.4), yaw + 0.8, "stand")


func _draw_broke() -> void:
	thing("spoor", drink(), yaw, Vector2(1.3, 0.9), 1.9, func(c: PoiCanvas) -> void:
		c.disc("stain", c.cx, c.cz, 5.0, c.gy - 1, c.gy)
		var f := D.Frame.new(c, Vector3.ZERO)
		for q in 5:
			f.bar("straw", Vector3(-0.9 + 0.42 * float(q), -0.1, -0.5), Vector3(-0.7 + 0.42 * float(q), 0.2, 0.3), 0.12))
	if posmod(tale, 3) == 2:
		thing("coat", at(-side * 2.4, 3.6), yaw, Vector2(0.6, 0.4), 2.0, func(c: PoiCanvas) -> void:
			var f := D.Frame.new(c, Vector3.ZERO)
			f.bar("bark", Vector3(0.0, -0.3, 0.0), Vector3(0.0, 1.6, 0.0), 0.15)
			f.box("cloth", Vector3(-0.35, 0.45, 0.06), Vector3(0.35, 1.45, 0.25)))
	for i in 2:
		beast("crow", at(-1.2 + 2.4 * float(i), 2.6), yaw + float(i) * 2.0, "stand")
