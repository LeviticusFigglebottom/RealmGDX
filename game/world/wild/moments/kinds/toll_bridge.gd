extends PlaceMoment
## The toll bridge: he minds the bar for the keeper. One does not ask, one looks: whoever stands before the bar and is looked at, without a
## word, goes on talking, and says a little more each time than they had meant to. When he has heard enough he lifts the bar. Who is
## looked at too long goes home. The third who comes is another in each tale, and it is worth being silent with them; there the bar
## lifted is one end, and silence to the last the other.
## Kept: `bar` (he has taken it over: from then on the bar is this moment's own), `passed` (how many are done with), `took` (what lies in the box).

enum {IDLE, WAITS, COMES, TALKS, GOES, HOME}

var mode := IDLE
var t_ := 0.0
var said_n := 0                           # how many of their lines have been said
var who := {}                             # whose turn it is: {look, lines ...}
var at_ := Vector3.ZERO                   # where they are
var _up := 0.0                            # the bar: 0 down, 1 up
var _silent := 0.0
var _away := 0.0                          # so long he has looked elsewhere
var _lane := 1.75
var _side := 1.0                          # the booth's side of the road
var _gate := 6.0                          # where the gate stands
var _again := false


func ready() -> void:
	mode = IDLE
	t_ = 0.0
	_up = 0.0
	_again = false
	no_folk("comer")
	var h := hook("act:toll")
	if not h.is_empty():
		var a := local(h["pos"])
		_side = signf(a.x)
		_lane = absf(a.x) - 0.7
		_gate = a.y - 3.6
	if num("bar") != 0:
		_bar()
	if ended() != 0:
		thing("line", over(-_side * (_lane + 1.4), 0.0, _gate + 3.3), yaw, Vector2(0.9, 0.3), 1.4, _draw_line.bind(num(END), tale))


func _bar() -> void:
	thing("bar", _pivot(), yaw, Vector2(_lane * 2.0 + 1.6, 0.4), 1.4, _draw_bar.bind(-_side, _lane * 2.0 + 1.0))
	_lay_bar()


func _pivot() -> Vector3:
	return over(_side * (_lane + 0.45), 1.375, _gate + 2.5)


func _lay_bar() -> void:
	var n := get_thing("bar")
	if n != null:
		n.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -_side * deg_to_rad(82.0) * smoothstep(0.0, 1.0, _up)), _pivot())


static func _draw_bar(c: PoiCanvas, dir: float, long: float) -> void:
	for q in c.vn(long):
		var i := c.cx + int(dir) * q
		c.fill("bone" if (q / 5) % 2 == 0 else "cloth", i, c.gy + 1, c.cz, i, c.gy + 1, c.cz)
	c.fill("stone", c.cx - int(dir) * 5, c.gy, c.cz - 1, c.cx - int(dir), c.gy + 3, c.cz + 1)


## A new line under the keeper's rates: a slate hung below the board, and what it says there. Struck out again, where that is the end.
static func _draw_line(c: PoiCanvas, how: int, which: int) -> void:
	for x: float in [-0.55, 0.45]:
		box(c, "rope", Vector3(x, 0.8, 0.0), Vector3(x + 0.08, 0.95, 0.08))
	box(c, "dark", Vector3(-0.65, 0.35, 0.0), Vector3(0.65, 0.82, 0.08))
	match which % 3:
		0:                                                  # a crown, as a child draws it
			box(c, "gold", Vector3(-0.5, 0.45, 0.1), Vector3(-0.1, 0.52, 0.14))      # theme-lint: ok (a palette role)
			for x: float in [-0.5, -0.32, -0.16]:
				box(c, "gold", Vector3(x, 0.52, 0.1), Vector3(x + 0.06, 0.66, 0.14))      # theme-lint: ok (a palette role)
		1:                                                  # a pair of shoes
			for x: float in [-0.5, -0.25]:
				box(c, "cloth", Vector3(x, 0.45, 0.1), Vector3(x + 0.18, 0.55, 0.14))
				box(c, "cloth", Vector3(x, 0.55, 0.1), Vector3(x + 0.06, 0.68, 0.14))
		_:                                                  # a beard
			box(c, "straw", Vector3(-0.5, 0.55, 0.1), Vector3(-0.1, 0.7, 0.14))
			box(c, "straw", Vector3(-0.4, 0.44, 0.1), Vector3(-0.2, 0.56, 0.14))
	box(c, "bone", Vector3(0.05, 0.6, 0.1), Vector3(0.52, 0.64, 0.14))
	box(c, "bone", Vector3(0.05, 0.48, 0.1), Vector3(0.38, 0.52, 0.14))
	if how == 2:
		bar(c, "bone", Vector3(-0.55, 0.45, 0.14), Vector3(0.55, 0.7, 0.14), 1)


# ------------------------------------------------------------------ the road

func stand() -> Vector3:                  # behind the bar, on the keeper's side
	return at(_side * 0.5, _gate + 3.7)


func fork() -> Vector3:                   # where the bar rests when it is down: there he takes it over, a step beside the place's own spot
	return at(-_side * (_lane + 0.1), _gate + 3.3)


## Where they come from: over the bridge, or, who says so, from behind him.
func _behind() -> bool:
	return int(who.get("behind", 0)) != 0


func _road(z: float) -> Vector3:
	return at(-_side * 0.75, z)


func halt() -> Vector3:                   # where they stop
	return _road(_gate + (5.9 if _behind() else 1.4))


func _from() -> Vector3:
	return _road(minf(_gate + 15.0, half.y + 4.0) if _behind() else _gate - 12.0)


func _beyond() -> Vector3:                # where they are over it
	return _road(_gate - 9.0 if _behind() else minf(_gate + 13.0, half.y + 3.0))


func last_one() -> bool:
	return num("passed") >= 2


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if mode == IDLE:
		return [{"key": "mind", "at": fork(), "reach": 1.2, "text": word("mind" if num("bar") == 0 else "mind_on")}]
	if mode == TALKS:
		return [{"key": "lift", "at": stand(), "reach": 2.0, "text": word("lift")}]
	return []


func use(key: String) -> void:
	match key:
		"mind":
			if not in_hours():
				cue("snores", hook_at("person:keeper", _side * (_lane + 3.0), _gate + 3.7), 0.0)
				say("by_night")
				return
			if num("bar") == 0:
				put("bar", 1)
				_bar()
			cue("bar", _pivot(), -2.0)
			say("minds" if num("passed") == 0 else "minds_on")
			_next(2.5)
		"lift":
			cue("bar", _pivot(), 0.0)
			mode = GOES
			t_ = 0.0
			_again = last_one() and said_n < (who["lines"] as Array).size() - 1
			if last_one():
				say("over_early" if _again else "over")
			else:
				var pays := 1 + said_n
				put("took", num("took") + pays)
				cue("pays", stand(), 0.0)
				say("pays" if said_n < (who["lines"] as Array).size() - 1 else "pays_all", {"n": str(pays)})


func _next(wait: float) -> void:
	mode = WAITS
	t_ = -wait
	no_folk("comer")
	if last_one():
		who = tale_row()["last"]
	else:
		who = (doc["comers"] as Dictionary)[String((tale_row()["first"] as Array)[num("passed")])]


# ------------------------------------------------------------------ what is not said

func near(dt: float, p: Vector3) -> void:
	if mode == IDLE or ended() != 0:
		return
	dt = minf(dt, 0.1)
	t_ += dt
	var up := 1.0 if mode == GOES else 0.0
	if _up != up:
		_up = move_toward(_up, up, dt * 1.6)
		_lay_bar()
	if flat(p, stand()) > rule("gone_m") and mode != GOES and mode != HOME:      # he has left the bar: they lift it for themselves
		no_folk("comer")
		mode = IDLE
		say("left_it")
		return
	match mode:
		WAITS:
			if t_ > 0.0:
				mode = COMES
				at_ = _from()
				folk("comer", who["look"], at_, StandIns.yaw_to(at_, halt()), "idle_look", String(who.get("holds", "")))
				cue("steps", at_, 0.0, 1.0, 30.0)
		COMES:
			if _walk(dt, halt()):
				mode = TALKS
				said_n = 0
				_silent = 0.0
				_away = 0.0
				tell(String(who["comes"]))
		TALKS:
			folks.move_person("comer", at_, StandIns.yaw_to(at_, p), 0.0)
			_listen(dt, p)
		GOES:
			var there := _walk(dt, _beyond()) if t_ > 0.8 else false
			if last_one() and not _again and t_ > 4.5:
				_done("over")
			elif there or t_ > 14.0:
				if not last_one():
					put("passed", num("passed") + 1)
				elif _again:
					say("comes_again")
				_next(2.0)
		HOME:
			if last_one() and t_ > 4.0:
				_done("back")
			elif _walk(dt, _from()) or t_ > 14.0:
				put("passed", num("passed") + 1)
				_next(2.0)


func _done(how: String) -> void:
	mode = IDLE
	give({"pay_cp": num("took") / 2})
	end(how, {"n": str(num("took") / 2)})


## He looks, and says nothing. That is all he does, and nobody can bear it.
func _listen(dt: float, p: Vector3) -> void:
	var to := Vector2(at_.x - p.x, at_.z - p.z)
	var looks_at := to.length() < rule("near_m") and to.normalized().dot(looks()) > rule("look_dot") and pace() < 0.6
	var lines: Array = who["lines"]
	if not looks_at:
		_silent = 0.0
		_away += dt
		if _away > rule("away_s"):
			_away = -20.0
			say("look_away")
		return
	_away = minf(_away, 0.0)
	_silent += dt
	if _silent < rule("silence_s") * (1.5 if said_n == lines.size() - 1 else 1.0):      # after the last thing there is the longest silence
		return
	_silent = 0.0
	tell(String(lines[said_n]))
	said_n += 1
	if said_n >= lines.size():
		mode = HOME
		t_ = 0.0
		cue("steps", at_, 0.0, 1.0, 30.0)


## On their way; true when they are there.
func _walk(dt: float, to: Vector3) -> bool:
	var left := flat(at_, to)
	var step := minf(rule("walk_mps") * dt, left)
	if left > 0.05:
		var q := at_ + Vector3(to.x - at_.x, 0.0, to.z - at_.z).normalized() * step
		at_ = foot(Vector3(q.x, at_.y, q.z))
		folks.move_person("comer", at_, StandIns.yaw_to(at_, to) if left > 0.2 else yaw, rule("walk_mps"))
	return left - step < 0.1
