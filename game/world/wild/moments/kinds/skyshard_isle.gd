extends PlaceMoment
## The skyshard isle: down the chimney (MOMENTS_4.md 20). Out before it, on the land, lies something that a thing has to fall into, and the
## thing is on top. He goes up the stair of stones, and lets it fly the way he looks. How far is no riddle: he throws as far as it has to go.
## To which side is: the wind takes it along, and he has to look as much to the other side. A rag on a pole shows the wind, and stands on that
## edge from where one sees the mark; each miss is told by how much and to which side, as he sees it.
## Kept: `met`, `missed`, `hit` (it is in: he owes an answer).

const Live := preload("res://world/pois/bodies/sk/live.gd")

var mark_ := Vector3.INF
var _floor := INF
var _top := 8.0                           # the turf's height, in the world
var _rim := Vector3.ZERO                  # where the stair comes over the edge
var _flies := -1.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _look := Vector2(0.0, 1.0)            # how he stood when he threw
var _asks := -1.0
var _puffed := -1.0
var _greeted := false
var _wind_t := 9.0


func ready() -> void:
	_flies = -1.0
	_asks = -1.0
	var ups: Array = pm.pl.bodies.hooks_of(id, "way")
	_rim = hook("inside").get("pos", (ups[-1] as Dictionary)["pos"] if not ups.is_empty() else over(0.0, 8.0, 3.0))
	_top = _rim.y
	if mark_ == Vector3.INF or _floor != floor_y:
		_floor = floor_y
		mark_ = _find_mark()
	var row := end_row()
	var way := _mid() - mark_
	var to_isle := atan2(way.x, way.z)
	thing("mark", mark_, to_isle + PI, Vector2(1.9, 1.9), 3.6, func(c: PoiCanvas) -> void:
		_draw_mark(c, String(tale_row().get("mark", doc["mark"])), ended() != 0), String(tale_row().get("mark", doc["mark"])) != "earth", hash([tale, ended()]))
	if String(tale_row().get("mark", "")) == "bell":
		fine("bell", mark_ + Vector3(0.0, 0.28, 0.0), to_isle, 2.5, Vector2(1.2, 1.2), 1.6, _draw_bell)
	match String(row.get("then", "")):
		"smoke":
			lamp("fire", mark_ + Vector3(0.0, 2.9, 0.0), "ember", 1.2, 5.0)
			if pm.pl.bodies.visuals:
				var s := Live.steam(6.0, 0.7, "cloud")
				get_thing("mark").add_child(s)
				s.position.y = 2.7
		"line":                                       # from the bell up to the edge, with a belly in it
			var out := (_mid() - mark_).normalized()
			var up := Vector3(0.0, 0.75, 0.0) + mark_
			var end_ := mark_ + Vector3(out.x, 0.0, out.z) * (flat(mark_, _mid()) - 3.2)
			end_.y = _top + 0.1
			var bits: Array[Transform3D] = []
			for q in 28:
				var a := up.lerp(end_, float(q) / 28.0) - Vector3(0.0, 1.4 * sin(PI * float(q) / 28.0), 0.0)
				var b := up.lerp(end_, float(q + 1) / 28.0) - Vector3(0.0, 1.4 * sin(PI * float(q + 1) / 28.0), 0.0)
				bits.append(Transform3D(Basis.looking_at(b - a, Vector3.UP) * Basis.from_scale(Vector3(0.3, 0.3, a.distance_to(b))), a.lerp(b, 0.5)))
			many("line", bits, Vector2(0.3, 0.7), 0.4, func(c: PoiCanvas) -> void:
				c.fill("rope", c.cx, c.gy, c.vk(-0.5), c.cx, c.gy, c.vk(0.5)))
		"tree", "tree_aside":
			var p := mark_ + (Vector3(-1.5, 0.0, 0.6).rotated(Vector3.UP, to_isle) if String(row["then"]) == "tree_aside" else Vector3.ZERO)
			fine("tree", foot(p), to_isle, 3.0, Vector2(0.9, 1.1), 2.6, func(c: PoiCanvas) -> void:
				bar(c, "bark", Vector3(0.0, 0.0, 0.0), Vector3(0.1, 3.0, 0.4), 2)
				bar(c, "bark", Vector3(0.1, 3.0, 0.4), Vector3(0.3, 5.6, 1.5), 1)
				for q in 6:                              # every branch of it reaches the same way: up, at the isle
					var a := float(q) * 1.9
					var from := Vector3(0.12, 2.0 + 0.6 * float(q), 0.3 + 0.2 * float(q))
					var tip := from + Vector3(1.2 * cos(a), 1.3, 1.2 * sin(a) + 0.5)
					bar(c, "bark", from, tip, 1)
					lump(c, "leaf", tip, Vector3(0.7, 0.45, 0.7), 0.45)
				lump(c, "leaf", Vector3(0.3, 5.9, 1.6), Vector3(0.7, 0.8, 0.7), 0.4))
	folk("below", tale_row().get("who", doc["who"]), _who_at(), to_isle, "idle_look", String(tale_row().get("holds", "")))
	var up_there: Variant = tale_row().get("up", doc.get("up"))
	if up_there is Dictionary:
		if int(row.get("down", 0)) != 0:
			folk("up", up_there, foot(_who_at() + Vector3(0.9, 0.0, 0.2).rotated(Vector3.UP, to_isle)), to_isle, "idle_look")
		else:
			folk("up", up_there, _beside(0.55), atan2(mark_.x - _mid().x, mark_.z - _mid().z), "idle_look")
	if ended() == 0:
		fine("pole", _beside(-0.45), 0.0, 3.0, Vector2(0.2, 0.2), 2.6, func(c: PoiCanvas) -> void:
			bar(c, "timber", Vector3.ZERO, Vector3(0.0, 7.4, 0.0), 2))
		fine("rag", _beside(-0.45) + Vector3(0.0, 1.6, 0.0), 0.0, 2.0, Vector2(0.4, 2.0), 1.0, func(c: PoiCanvas) -> void:
			for q in 30:
				var x := 0.3 * sin(float(q) * 0.42) * float(q) / 30.0
				c.fill("cloth" if q % 8 < 5 else "snow", c.vi(x), c.vy(0.05 + 0.012 * float(q)), c.vk(0.1) + q, c.vi(x), c.vy(1.45 - 0.02 * float(q)), c.vk(0.1) + q))
		_turn_rag()


func _mid() -> Vector3:
	return over(0.0, 0.0, 0.0)


## On the turf by the edge that lies over the mark, so far round: only from there one sees it.
func _beside(a: float) -> Vector3:
	var d := mark_ - _mid()
	d.y = 0.0
	var r := maxf(flat(_rim, _mid()) + 0.45, 2.0)
	var q := _mid() + d.normalized().rotated(Vector3.UP, a) * r
	return Vector3(q.x, _top, q.z)


func _who_at() -> Vector3:
	var d := (_mid() - mark_).normalized()
	return foot(mark_ + Vector3(d.z, 0.0, -d.x) * 2.8 + Vector3(d.x, 0.0, d.z) * 0.6)


## Out on the land before the isle, as far as a throw goes: even, dry, nothing in the way, and not under the stair.
func _find_mark() -> Vector3:
	var best := Vector3.ZERO
	var least := INF
	var foot_of := hook("steps")
	for a: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05]:
		var v2 := PoiBody.turn(Vector2(sin(a), cos(a)), yaw)
		var v := Vector3(v2.x, 0.0, v2.y)
		var p := _mid() + v * rule("mark_m")
		p.y = PlaceMoments.ground(lv, p)
		var bad := way_cost(p - v * 2.0, v, 3.5) + way_cost(p, v.cross(Vector3.UP), 1.5) + way_cost(p, -v.cross(Vector3.UP), 1.5) + 0.4 * absf(a) + 1.2 * absf(p.y - floor_y)
		if not foot_of.is_empty():
			bad += maxf(4.5 - flat(p, foot_of["pos"]), 0.0)
		if absf(a) < 0.1:                                 # (the way in: better a little to one side)
			bad += 0.3
		if bad < least:
			least = bad
			best = p
	return Vector3(best.x, PlaceMoments.ground(lv, best), best.z)


func _draw_mark(c: PoiCanvas, what: String, over_: bool) -> void:
	match what:
		"chimney":
			c.fill("wall", c.vi(-1.2), c.gy, c.vk(-1.1), c.vi(1.2), c.vy(1.3), c.vk(1.1))
			for q in 8:
				var w := 1.4 - 0.16 * float(q)
				box(c, "roof", Vector3(-1.45, 1.35 + 0.12 * float(q), -w), Vector3(1.45, 1.45 + 0.12 * float(q), w))
			box(c, "door", Vector3(-0.3, 0.0, 1.14), Vector3(0.2, 1.1, 1.18))
			box(c, "lamp", Vector3(0.55, 0.6, 1.14), Vector3(0.85, 0.9, 1.18))
			c.ring("stone", c.cx, c.cz, 5.4, 3.4, c.vy(1.3), c.vy(2.7))
			c.disc("dark", c.cx, c.cz, 3.6, c.vy(2.5), c.vy(2.5))
		"bell":                                           # the cradle of beams she stands in (she herself: `_draw_bell`), and what one walks round
			for q in 7:
				c.disc("dark", c.cx, c.cz, 2.6 + 4.0 * pow(float(q) / 7.0, 1.6), c.vy(0.3) + q, c.vy(0.3) + q)
			for s: float in [-0.7, 0.7]:
				bar(c, "timber", Vector3(-1.2, 0.1, s), Vector3(1.2, 0.1, s), 2)
				bar(c, "timber", Vector3(s, 0.25, -1.2), Vector3(s, 0.25, 1.2), 2)
		"earth":
			c.disc("soil", c.cx, c.cz, 13.0, c.gy, c.gy)
			c.disc("dark", c.cx, c.cz, 9.0, c.gy, c.gy)
			for q in 14:
				var a := TAU * float(q) / 14.0
				lump(c, "soil", Vector3(cos(a) * 1.6, 0.08, sin(a) * 1.6), Vector3(0.22, 0.14, 0.22), 0.3)
			if not over_:                                 # a hazel rod with a wisp on it: from above one sees the earth badly
				bar(c, "timber", Vector3(1.0, 0.0, 0.8), Vector3(1.0, 2.8, 0.8), 1)
				lump(c, "straw", Vector3(1.0, 2.9, 0.8), Vector3(0.28, 0.4, 0.28), 0.2)
				c.fill("char", c.cx - 1, c.gy, c.cz - 1, c.cx + 1, c.gy, c.cz + 1)


## Two and a half times as large as she is: on her head, the mouth up, a thick lip, two bands.
func _draw_bell(c: PoiCanvas) -> void:
	const HIGH := 26
	var metal := c.ids(PoiCanvas.BRIGHT)
	var band := c.ids("bark")[0]
	for q in HIGH:
		var t := float(q) / float(HIGH - 1)
		var r := 8.0 + 6.0 * smoothstep(0.0, 0.35, t) + 5.5 * pow(t, 5.0)
		var one := band if q in [6, 7, 19] else metal[mini(q * metal.size() / HIGH, metal.size() - 1)]
		var w := ceili(r)
		for k in range(-w, w + 1):
			for i in range(-w, w + 1):
				var d := sqrt(float(i * i + k * k))
				if d <= r and (d > r - 2.6 or q < 4):
					c.fill_id(one, c.cx + i, c.gy + q, c.cz + k, c.cx + i, c.gy + q, c.cz + k)
				elif d <= r and q == 17:
					c.fill("dark", c.cx + i, c.gy + q, c.cz + k, c.cx + i, c.gy + q, c.cz + k)


# ------------------------------------------------------------------ the throw

func on_top(p: Vector3) -> bool:
	return p.y > _top - 0.8 and flat(p, _mid()) < rule("turf_m")


func drift() -> Vector3:
	var w := wind()
	var t: Vector2 = w["to"]
	return Vector3(t.x, 0.0, t.y).normalized() * minf(float(w["mps"]), rule("most_mps")) * rule("drift")


## Where it comes down, thrown from `p` along `look`: as far off as the mark is, and what the wind does. Along the throw that is little.
func lands(p: Vector3, look: Vector2) -> Vector3:
	var f := Vector3(look.x, 0.0, look.y)
	var d := drift()
	var q := p + f * flat(p, mark_) + d - f * d.dot(f) * (1.0 - rule("along"))
	return Vector3(q.x, PlaceMoments.ground(lv, q), q.z)


## The hole gets a little larger for whoever has been at it for some time.
func hit_m() -> float:
	return minf(rule("hit_m") + 0.15 * float(num("missed")), rule("hit_most_m"))


func _turn_rag() -> void:
	var r := get_thing("rag")
	if r == null:
		return
	var w := wind()
	var t: Vector2 = w["to"]
	r.rotation.y = atan2(t.x, t.y) + 0.12 * sin(time * 3.0)
	r.scale = Vector3(1.0, 1.0, clampf(float(w["mps"]) / 4.0, 0.25, 1.0)) / 2.0


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0 or _flies >= 0.0 or _asks >= 0.0:
		return []
	var p := me()
	var up := on_top(p)
	if num("hit") != 0:
		return [{"key": "answer", "at": p if up else _who_at(), "reach": 2.0, "text": word("answer")}]
	if up:
		return [{"key": "throw", "at": p, "reach": 1.0, "text": word("throw")}]
	var out: Array = [{"key": "throw", "at": _rim, "reach": 1.0, "text": word("throw")}]
	if num("met") == 0:
		out.push_front({"key": "look", "at": _who_at(), "reach": 2.2, "text": word("look")})
	return out


func use(key: String) -> void:
	match key:
		"look":
			put("met", 1)
			show(word("met_title"), word("met_text"))
		"throw":
			if not on_top(me()):
				return
			_look = looks()
			_from = me() + Vector3(_look.x * 0.4, 1.4, _look.y * 0.4)
			_to = lands(me(), _look)
			_flies = time
			gone("last")
			fine("flier", _from, 0.0, 4.0, Vector2(0.35, 0.35), 0.5, _draw_flier)
			cue("throw", _from, -2.0)
		"answer":
			_ask()


func _draw_flier(c: PoiCanvas) -> void:      # four times as large as it is
	match String(tale_row().get("mark", doc["mark"])):
		"chimney":
			lump(c, "straw", Vector3(0.0, 0.5, 0.0), Vector3(1.1, 0.55, 0.75), 0.05)
			for x: float in [-0.55, 0.0, 0.55]:
				lump(c, "bone", Vector3(x, 1.0, 0.0), Vector3(0.1, 0.1, 0.45), 0.0)
		"bell":
			bar(c, "dark", Vector3(0.0, 0.5, 0.0), Vector3(0.0, 1.9, 0.0), 1)
			lump(c, "dark", Vector3(0.0, 0.45, 0.0), Vector3(0.5, 0.45, 0.5), 0.0)
		_:
			lump(c, "straw", Vector3(0.0, 0.5, 0.0), Vector3(0.42, 0.6, 0.42), 0.0)
			lump(c, "bark", Vector3(0.0, 0.95, 0.0), Vector3(0.52, 0.3, 0.52), 0.1)
			bar(c, "bark", Vector3(0.0, 1.2, 0.0), Vector3(0.1, 1.5, 0.0), 1)


func _ask() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(c: String) -> void:
	if num("hit") != 0 and c in ["one", "other"]:
		end(c)


# ------------------------------------------------------------------ every frame

func near(dt: float, p: Vector3) -> void:
	if ended() != 0:
		return
	_wind_t += dt
	if _wind_t > 0.2:
		_wind_t = 0.0
		_turn_rag()
	if not _greeted and num("hit") == 0 and on_top(p):
		_greeted = true
		say("up_here")
	if _asks >= 0.0 and time > _asks:
		_asks = -1.0
		_ask()
	if _puffed >= 0.0 and time - _puffed > 1.4:
		_puffed = -1.0
		gone("puff")
	if _flies < 0.0:
		return
	var k := (time - _flies) / rule("fly_s")
	var f := get_thing("flier")
	if k < 1.0:
		f.global_position = _from.lerp(_to, k) + Vector3(0.0, rule("hump_m") * 4.0 * k * (1.0 - k) + (_from.y - _to.y) * k * (1.0 - k), 0.0)
		f.rotation = Vector3(k * 6.0, time, 0.0)
		return
	_flies = -1.0
	gone("flier")
	_puff()
	if flat(_to, mark_) <= hit_m():
		put("hit", 1)
		cue("in", mark_, 4.0, 1.0, 60.0)
		say("in")
		_asks = time + 2.0
		return
	put("missed", mini(num("missed") + 1, 99))
	cue("down", _to, 0.0, 1.0, 40.0)
	if String(tale_row().get("mark", doc["mark"])) == "chimney":      # (the others come back to him by themselves)
		fine("last", _to, 0.7, 4.0, Vector2(0.35, 0.35), 0.5, _draw_flier)
	say("miss", {"how": how(_to)})
	if num("missed") == 3:
		say("third")
	elif num("missed") == 2 or num("missed") % 3 == 0:
		say("more")


func _puff() -> void:
	_puffed = time
	thing("puff", _to + Vector3(0.0, 0.1, 0.0), 0.0, Vector2(0.9, 0.9), 0.9, func(c: PoiCanvas) -> void:
		for q in 5:
			lump(c, "soil", Vector3(0.45 * cos(float(q) * 1.26), 0.2, 0.45 * sin(float(q) * 1.26)), Vector3(0.2, 0.14, 0.2), 0.3))


## By how much it was out, and to which side, as he sees it who looks at the mark.
func how(at_: Vector3) -> String:
	var d := Vector2(mark_.x - me().x, mark_.z - me().z).normalized()
	if d.dot(_look) < 0.35:
		return word("behind")
	var e := at_ - mark_
	var s := -e.x * d.y + e.z * d.x
	return word("to_right" if s > 0.0 else "to_left", {"n": _paces(s)})


func _paces(m: float) -> String:
	return word("n%d" % clampi(roundi(absf(m)), 1, 12))
