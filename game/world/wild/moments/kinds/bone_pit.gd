extends PlaceMoment
## The bone pit: one of theirs. Apart from the pack, farther off than it looks for strangers, lies an old hound who does not hunt any more,
## on a thing that somebody wants back. Whoever smells of man never gets near it. Whoever has rolled in what lies there is asked, in the
## manner of dogs, whether he has been brought up: she stares, she lies down, she scratches, she bows, and each wants its own answer, and a
## wrong one is a nip. Then she moves over, and shows him what she has.
## Kept: `stinks` (he has rolled), `kin` (he has answered all four), `nipped` (how often he has not). A talk that a load cuts off begins again.

enum {LIES, SHY, TALKS}

const DOWN := Vector3(0.0, 0.09, 0.0)     # trodden ground lies level with the grass
const SIGNS: Array[String] = ["stare", "lies", "goes", "bows"]

var mode := LIES
var she := {}                             # {pos, yaw, clip}
var bed := Vector3.INF                    # where she lies
var sign_n := -1                          # which of the four she makes now
var held := 0.0                           # so long he has answered it right
var _t := 0.0
var _wait := 0.0
var _floor := INF
var _back := Vector3.ZERO                 # to the pit
var _along := Vector3.ZERO
var _aside := Vector3.ZERO                # where she carries it, from whoever smells of man
var _there := false                       # she is where she wants to scratch
var _bark := 0.0


func ready() -> void:
	if bed == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		bed = foot(way_out(at(0.0, half.y + 0.5), doc["out_m"], [0.0, 0.35, -0.35, 0.7, -0.7]))
		var b := at(0.0, 0.0) - bed
		_back = Vector3(b.x, 0.0, b.z).normalized()
		_along = _back.cross(Vector3.UP)
		if way_cost(bed, -_along, 7.0) + 0.5 < way_cost(bed, _along, 7.0):
			_along = -_along
	mode = LIES
	sign_n = -1
	held = 0.0
	_wait = 0.0
	_there = false
	she = {"pos": beside(), "yaw": atan2(_back.x, _back.z), "clip": "rest", "coat": 2, "scale": 1.0}
	_lay()


func beside() -> Vector3:                 # her own place, by the thing
	return foot(bed - _back * 0.2 + _along * 0.9)


func carrion() -> Vector3:                # what one rolls in
	return foot(bed + _along * 6.5 - _back * 1.0)


func scrape() -> Vector3:                 # where she scratches
	return foot(bed - _along * 5.0 - _back * 1.2)


func how() -> String:
	return String(end_row().get("id", ""))


# ------------------------------------------------------------------ what lies there

func _lay() -> void:
	var face := atan2(_back.x, _back.z)
	thing("carrion", carrion() - DOWN, face + 0.6, Vector2(1.5, 1.2), 1.2, func(c: PoiCanvas) -> void:
		_draw_carrion(c))
	if ended() == 0:
		thing("bed", bed - DOWN, face, Vector2(1.3, 1.3), 0.6, func(c: PoiCanvas) -> void:
			_draw_bed(c))
		_prize(mode != SHY)
		if num("kin") != 0 or sign_n > 2:
			_scratched()
	else:
		thing("stays", bed - DOWN, face, Vector2(1.5, 1.5), 2.4, func(c: PoiCanvas) -> void:
			_draw_stays(c, String(end_row().get("stays", "leg"))))
		if String(end_row().get("stays", "")) == "leg":
			_prize(true)
	if ended() == 0 or int(end_row().get("gone", 0)) == 0:
		host_of("she", String(doc["species"]), [she], 80.0)


func _scratched() -> void:
	thing("scrape", scrape(), 0.0, Vector2(0.8, 0.8), 0.5, func(c: PoiCanvas) -> void:
		c.disc("dark", c.cx, c.cz, 3.0, c.gy, c.gy)
		lump(c, "soil", Vector3(0.0, 0.05, -0.5), Vector3(0.45, 0.16, 0.2), 0.2))


func _prize(on: bool) -> void:
	if not on:
		gone("prize")
		return
	var n := thing("prize", bed + Vector3(0.0, 0.03, 0.0), atan2(_back.x, _back.z) + 0.5, Vector2(1.4, 1.0), 1.4, func(c: PoiCanvas) -> void:
		_draw_prize(c, String(tale_row().get("prize", doc["prize"]))))
	n.scale = Vector3.ONE * 0.5              # drawn twice as large: a voxel of it is a finger wide


static func _draw_carrion(c: PoiCanvas) -> void:      # what was a cow, or two
	c.disc("soil", c.cx, c.cz, 8.0, c.gy, c.gy)
	lump(c, "hide", Vector3(-0.1, 0.12, 0.0), Vector3(1.0, 0.24, 0.6), 0.3)
	for q in 5:
		var x := -0.6 + 0.26 * float(q)
		bar(c, "bone", Vector3(x, 0.1, -0.3), Vector3(x + 0.1, 0.75 - 0.05 * absf(float(q) - 2.0), 0.0))
		bar(c, "bone", Vector3(x + 0.1, 0.75 - 0.05 * absf(float(q) - 2.0), 0.0), Vector3(x, 0.3, 0.35))
	lump(c, "bone", Vector3(1.0, 0.2, 0.2), Vector3(0.26, 0.18, 0.16), 0.1)


static func _draw_bed(c: PoiCanvas) -> void:
	c.disc("path", c.cx, c.cz, 8.6, c.gy, c.gy)
	for q in 6:
		var a := float(q) * 1.05 + 0.4
		var p := Vector3(sin(a) * 0.95, 0.12, cos(a) * 0.95)
		bar(c, "bone", p, p + Vector3(cos(a * 2.0) * 0.4, 0.03, sin(a * 2.0) * 0.4))


static func _draw_prize(c: PoiCanvas, what: String) -> void:
	match what:
		"leg":                                 # of ash wood, with a shoe and a strap
			lump(c, "plank", Vector3(0.05, 0.24, 0.0), Vector3(0.62, 0.17, 0.17), 0.0)
			lump(c, "plank", Vector3(0.55, 0.26, 0.0), Vector3(0.3, 0.24, 0.24), 0.0)
			box(c, "hide", Vector3(0.75, 0.0, -0.28), Vector3(0.92, 0.55, 0.28))
			box(c, "dark", Vector3(-0.85, 0.05, -0.15), Vector3(-0.55, 0.42, 0.15))
			box(c, "dark", Vector3(-0.85, 0.4, -0.15), Vector3(-0.68, 0.85, 0.15))
		"collar":
			c.ring("cloth", c.cx, c.cz, 4.4, 3.2, c.gy, c.gy + 1)
			box(c, "straw", Vector3(-0.15, 0.0, 0.5), Vector3(0.15, 0.24, 0.62))
		"bone":
			bar(c, "bone", Vector3(-0.8, 0.2, 0.0), Vector3(0.8, 0.2, 0.0), 2)
			for x: float in [-0.9, 0.9]:
				for z: float in [-0.16, 0.16]:
					lump(c, "bone", Vector3(x, 0.22, z), Vector3(0.2, 0.2, 0.19), 0.0)
			box(c, "stone", Vector3(-0.15, 0.05, -0.16), Vector3(0.15, 0.4, 0.16))


static func _draw_stays(c: PoiCanvas, what: String) -> void:
	c.disc("path", c.cx, c.cz, 8.0, c.gy, c.gy)
	match what:
		"seat":                                # a flat stone, and what he brings
			lump(c, "stone", Vector3(-0.2, 0.2, 0.0), Vector3(0.6, 0.28, 0.4), 0.05)
			bar(c, "bone", Vector3(0.6, 0.1, 0.3), Vector3(1.0, 0.12, 0.5), 1)
		"leg":                                 # (it lies there itself; beside it an old shoe)
			box(c, "hide", Vector3(0.6, 0.0, 0.5), Vector3(1.0, 0.16, 0.66))
			box(c, "hide", Vector3(0.6, 0.16, 0.5), Vector3(0.75, 0.4, 0.66))
		"grass":
			for q in 14:
				var a := float(q) * 2.4
				var r := 0.24 * sqrt(float(q))
				box(c, "moss", Vector3(sin(a) * r, 0.0, cos(a) * r), Vector3(sin(a) * r + 0.06, 0.2 + 0.06 * float(q % 4), cos(a) * r + 0.06))
		"bowls":
			for q in 5:
				var x := -1.0 + 0.5 * float(q)
				c.disc("timber", c.vi(x), c.cz + 3, 1.8, c.gy, c.gy)
				c.ring("timber", c.vi(x), c.cz + 3, 1.9, 1.2, c.gy + 1, c.gy + 1)
		"bare":
			box(c, "stone", Vector3(-0.1, 0.0, -0.8), Vector3(0.1, 0.12, -0.6))
			bar(c, "timber", Vector3(-0.9, 0.05, 0.6), Vector3(0.5, 0.05, 0.8), 1)      # a stick that somebody has thrown away
		"mound":
			lump(c, "soil", Vector3(0.0, 0.1, 0.0), Vector3(0.8, 0.3, 0.5), 0.15)
			bar(c, "bark", Vector3(-0.6, 0.0, -0.8), Vector3(-0.2, 1.5, -0.6), 1)
			lump(c, "leaf", Vector3(-0.1, 1.7, -0.5), Vector3(0.7, 0.45, 0.55), 0.35)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("stinks") == 0:
		return [{"key": "roll", "at": carrion(), "reach": 2.0, "text": word("roll")}]
	if num("kin") != 0:
		return [{"key": "hers", "at": bed, "reach": 2.0, "text": word("hers")}]
	if mode == TALKS and _is("goes") and _there:
		return [{"key": "dig", "at": scrape(), "reach": 1.7, "text": word("dig")}]
	return []


func use(key: String) -> void:
	match key:
		"roll":
			put("stinks", 1)
			pass_minutes(5)
			cue("roll", carrion(), 0.0)
			show(word("roll_title"), word("roll_text"))
			mode = LIES if mode != SHY else SHY
			_wait = 2.0
		"dig":
			cue("dig", scrape(), 0.0)
			_scratched()
			_answered()
		"hers":
			ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(id_c: String) -> void:
	if id_c in ["one", "other"] and num("kin") != 0:
		end(id_c)


# ------------------------------------------------------------------ her manners

func _is(what: String) -> bool:
	return sign_n >= 0 and sign_n < SIGNS.size() and SIGNS[sign_n] == what


func near(dt: float, p: Vector3) -> void:
	if ended() != 0:
		return
	var d := flat(p, she["pos"])
	_wait = maxf(_wait - dt, 0.0)
	_bark = maxf(_bark - dt, 0.0)
	match mode:
		LIES:
			_go(beside(), 2.2, dt)
			if flat(she["pos"], beside()) < 0.1:
				she["clip"] = "rest" if d > rule("sees_m") or num("kin") != 0 else "notice"
			if num("kin") != 0 or _wait > 0.0 or d > rule("asks_m"):
				return
			if num("stinks") == 0:
				mode = SHY
				var off := Vector3(she["pos"].x - p.x, 0.0, she["pos"].z - p.z).normalized()
				_aside = foot(she["pos"] + (off - _back * 0.4).normalized() * rule("shies_m"))
				_prize(false)
				cue("growl", she["pos"], 2.0)
				say("smells")
			else:
				mode = TALKS
				sign_n = -1
				_wait = 1.0
				cue("growl", she["pos"], -4.0, 0.8)
				say("comes")
		SHY:
			_go(_aside, 4.0, dt)
			she["clip"] = "notice"
			if flat(p, bed) > rule("sees_m") or num("stinks") != 0:
				mode = LIES
				_wait = 1.5
				_prize(true)
		TALKS:
			_talk(dt, p, d)


func _talk(dt: float, p: Vector3, d: float) -> void:
	if flat(p, bed) > rule("lost_m"):
		_stop()
		say("left")
		return
	if _wait > 0.0:
		_face(p)
		return
	if held < 0.0:                             # she has taken it in: the next
		held = 0.0
		sign_n += 1
		_t = 0.0
		if sign_n >= SIGNS.size():
			put("kin", 1)
			_stop()
			cue("glad", she["pos"], 0.0)
			say("kin")
			return
		_there = false
		cue(SIGNS[sign_n], she["pos"], 0.0)
		say("sign_" + SIGNS[sign_n])
	elif sign_n < 0:
		held = -1.0
		return
	_t += dt
	var right_ := false
	match SIGNS[sign_n]:
		"stare":
			_face(p)
			she["clip"] = "notice"
			var to := Vector2(she["pos"].x - p.x, she["pos"].z - p.z).normalized()
			right_ = _t > 1.0 and to.dot(looks()) < rule("away_dot")
		"lies":
			she["clip"] = "rest"
			right_ = _t > 1.2 and legs() < 0.3
		"goes":
			var to_ := foot(scrape() + _back * 1.3)
			_go(to_, 3.2, dt)
			if not _there and flat(she["pos"], to_) < 0.15:
				_there = true
				cue("dig", scrape(), 0.0)
			she["clip"] = "feed"
			if _there:
				_face(p if _t > 6.0 else scrape())
		"bows":
			_face(p)
			she["clip"] = "feed"
			right_ = legs() > rule("run_mps")
			if held > 0.2:                     # she with him
				var ahead := looks()
				_go(foot(p + Vector3(ahead.x, 0.0, ahead.y).cross(Vector3.UP) * 1.6), 6.0, dt)
	held = held + dt if right_ else (held if _is("bows") else 0.0)
	if held >= rule("held_" + SIGNS[sign_n], 1.0e9):
		_answered()
	elif _t > rule("most_" + SIGNS[sign_n]) and d < rule("lost_m"):
		_nips(p)


func _answered() -> void:
	say("right_" + SIGNS[sign_n])
	held = -1.0
	_wait = 2.2


func _nips(p: Vector3) -> void:
	var which := SIGNS[sign_n]
	put("nipped", mini(num("nipped") + 1, 99))
	give({"hurt": 0.03})
	cue("nip", p, 2.0)
	_stop()
	_wait = 5.0
	say("wrong_" + which)


func _stop() -> void:
	mode = LIES
	sign_n = -1
	held = 0.0
	_there = false


func _face(p: Vector3) -> void:
	she["yaw"] = lerp_angle(float(she["yaw"]), atan2(p.x - she["pos"].x, p.z - she["pos"].z), 0.15)


func _go(to: Vector3, mps: float, dt: float) -> void:
	var at_: Vector3 = she["pos"]
	var left := flat(at_, to)
	if left < 0.05:
		return
	var way := Vector3(to.x - at_.x, 0.0, to.z - at_.z).normalized()
	var q := at_ + way * minf(mps * dt, left)
	she["pos"] = Vector3(q.x, PlaceMoments.ground(lv, q), q.z)
	she["yaw"] = lerp_angle(float(she["yaw"]), atan2(way.x, way.z), 0.2)
