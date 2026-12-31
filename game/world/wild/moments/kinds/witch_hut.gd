extends PlaceMoment
## The witch's hut: going round is time. In the yard stands a kettle with something in it. Once round it with the sun and that is older, once
## round against the sun and it is younger, and he sees it: a thing with seven ages. She says what it could do on the day she means, and he has
## to stop there and lift it out. Too far is no harm, one goes back. The wrong one she looks at, and puts in again.
## Kept: `met` (she has told him), `age` (one more than the age it has), `moved` (he has been round once), `missed` (how often he took out the
## wrong one). What he has gone of a round is not kept.

const Room := preload("res://world/wild/moments/moment_room.gd")
const OLDEST := 6
const RIM := Vector3(0.0, 0.72, 0.0)      # what is in it sits so high

var pot := Vector3.INF
var went := 0.0                           # so far round since it last changed; more than 0: with the sun
var _last := INF                          # which way he stood from it
var _q := 0                               # quarters of it
var _floor := INF
var _here := ""                           # the hook she stands at, when it is not the body's own old woman any more


func ready() -> void:
	if pot == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		pot = Room.even(self, doc["out_m"], 3.4)
	went = 0.0
	_last = INF
	_q = 0
	_here = ""
	_lay()


func age() -> int:
	return num("age") - 1 if num("age") != 0 else int(rule("start"))


func how() -> String:
	return String(end_row().get("id", ""))


func in_it() -> bool:                     # it is she who sits in the kettle
	return String(tale_row().get("in", doc["in"])) == "herself"


func her_place() -> Vector3:              # outside the round, on the side of her door
	var d := at(0.0, 0.0) - pot
	return foot(pot + Vector3(d.x, 0.0, d.z).normalized().rotated(Vector3.UP, 0.5) * 3.7)


# ------------------------------------------------------------------ what stands there

func _lay() -> void:
	var over_ := String(end_row().get("sits", ""))
	if over_ != "kettle":
		thing("kettle", pot, yaw, Vector2(0.9, 0.9), 1.2, func(c: PoiCanvas) -> void:
			_draw_kettle(c), true)
		lamp("glow", pot + Vector3(0.0, 1.2, 0.0), "lamp", 0.7, 5.0)
	if ended() == 0:
		_marks()
		_put_in()
		if not (in_it() and num("met") != 0):
			folk("she", doc["she"], her_place(), StandIns.yaw_to(her_place(), pot), "idle_look")
	else:
		var door := hook_at("stand:talk", 0.0, 2.0)
		var p := foot(door + Vector3(1.1, 0.0, 0.0).rotated(Vector3.UP, yaw))
		var n := thing("sits", p, yaw, Vector2(1.6, 1.2), 2.2, func(c: PoiCanvas) -> void:
			_draw_sits(c, over_), false, hash(over_))
		n.scale = Vector3.ONE * (1.0 if over_ == "corn" or over_ == "kettle" else 0.6)


## The four stones he counts by: so many lit as quarters of a round behind him.
func _marks() -> void:
	for i in 4:
		var a := TAU * float(i) / 4.0 + yaw
		var lit := 0 if i >= absi(_q) else (1 if _q > 0 else 2)
		thing("mark%d" % i, foot(pot + Vector3(sin(a), 0.0, cos(a)) * 1.15), a, Vector2(0.4, 0.4), 0.7, func(c: PoiCanvas) -> void:
			lump(c, "stone", Vector3(0.0, 0.1, 0.0), Vector3(0.2, 0.2, 0.2), 0.05)
			if lit != 0:
				lump(c, "lamp" if lit == 1 else "crystal", Vector3(0.0, 0.3, 0.0), Vector3(0.14, 0.14, 0.14), 0.0), false, lit)


func _put_in() -> void:
	var what := String(tale_row().get("in", doc["in"]))
	if what == "herself" and num("met") == 0:
		return
	var n := age()
	var t := thing("in", pot + RIM, StandIns.yaw_to(pot, her_place()) + 0.6, Vector2(1.2, 1.2), 2.4, func(c: PoiCanvas) -> void:
		_draw_in(c, what, n), false, 1 + n)
	t.scale = Vector3.ONE * 0.6              # drawn larger than it is: a voxel of it is a finger wide


static func _draw_in(c: PoiCanvas, what: String, n: int) -> void:
	match what:
		"cat": _draw_cat(c, n)
		"loaf": _draw_loaf(c, n)
		"herself": _draw_her(c, n)


static func _draw_kettle(c: PoiCanvas) -> void:
	for q in 3:
		var a := TAU * float(q) / 3.0
		lump(c, "stone", Vector3(sin(a) * 0.42, 0.1, cos(a) * 0.42), Vector3(0.18, 0.2, 0.18), 0.1)
	box(c, "ember", Vector3(-0.2, 0.0, -0.2), Vector3(0.2, 0.1, 0.2))
	c.flame(Vector3(0.0, 0.1, 0.0), 0.3)
	c.disc(PoiCanvas.METAL, c.cx, c.cz, 3.6, c.gy + 2, c.gy + 2)
	c.ring(PoiCanvas.METAL, c.cx, c.cz, 4.8, 3.6, c.gy + 3, c.gy + 5)
	c.ring(PoiCanvas.METAL, c.cx, c.cz, 5.4, 4.0, c.gy + 6, c.gy + 6)
	c.disc("glow", c.cx, c.cz, 3.6, c.gy + 5, c.gy + 5)


static func _draw_cat(c: PoiCanvas, n: int) -> void:
	if n >= OLDEST:
		for q in 4:
			bar(c, "bone", Vector3(-0.4 + 0.2 * float(q), 0.06, -0.2), Vector3(-0.35 + 0.22 * float(q), 0.06, 0.25))
		lump(c, "bone", Vector3(0.0, 0.3, 0.1), Vector3(0.2, 0.18, 0.18), 0.0)
		c.ring("cloth", c.cx, c.cz - 4, 2.6, 1.4, c.gy, c.gy)
		box(c, "straw", Vector3(0.0, 0.0, -0.25), Vector3(0.1, 0.1, -0.15))
		return
	var fur: String = ["char", "char", "char", "char", "ash", "snow"][n]
	var h: float = [0.55, 1.0, 1.15, 1.15, 1.05, 0.95][n]
	var w: float = [0.22, 0.2, 0.28, 0.52, 0.22, 0.27][n]
	lump(c, fur, Vector3(0.0, h * 0.38, 0.0), Vector3(w, h * 0.42, w * 0.95), 0.05)
	lump(c, fur, Vector3(0.0, h * 0.88, 0.12), Vector3(0.24, 0.21, 0.21), 0.0)
	var top := h * 0.88 + 0.16
	box(c, fur, Vector3(0.13, top, 0.08), Vector3(0.24, top + 0.28, 0.15))
	box(c, fur, Vector3(-0.24, top, 0.08), Vector3(-0.13, top + (0.28 if n < 2 else 0.12), 0.15))      # the goose had it
	for x: float in ([-0.12, 0.12] if n != 5 else [0.12]):
		box(c, "lamp", Vector3(x, h * 0.9, 0.34), Vector3(x + 0.02, h * 0.9 + 0.02, 0.36))
	bar(c, fur, Vector3(w, 0.1, -0.1), Vector3(w + 0.3, 0.35 + 0.1 * float(n % 3), -0.1))


static func _draw_loaf(c: PoiCanvas, n: int) -> void:
	c.disc("plank", c.cx, c.cz, 5.6, c.gy, c.gy)                  # a peel, with its handle
	box(c, "plank", Vector3(-0.08, 0.0, 0.5), Vector3(0.08, 0.05, 1.1))
	match n:
		0:
			lump(c, "straw", Vector3(0.0, 0.16, 0.0), Vector3(0.28, 0.12, 0.28), 0.3)
		1:
			lump(c, "bone", Vector3(0.0, 0.2, 0.0), Vector3(0.5, 0.12, 0.42), 0.1)
			box(c, "canvas", Vector3(0.05, 0.25, 0.05), Vector3(0.15, 0.3, 0.15))
		2:
			lump(c, "bone", Vector3(0.0, 0.42, 0.0), Vector3(0.6, 0.42, 0.55), 0.05)
		3:
			lump(c, "hide", Vector3(0.0, 0.38, 0.0), Vector3(0.6, 0.38, 0.5), 0.05)
			for x: float in [-0.3, 0.0, 0.3]:
				box(c, "bone", Vector3(x, 0.66, -0.2), Vector3(x + 0.05, 0.78, 0.25))
		4:
			lump(c, "bark", Vector3(0.0, 0.32, 0.0), Vector3(0.52, 0.3, 0.42), 0.15)
			box(c, "dark", Vector3(-0.3, 0.55, 0.0), Vector3(0.3, 0.7, 0.05))
		5:
			lump(c, "ash", Vector3(0.0, 0.3, 0.0), Vector3(0.5, 0.26, 0.4), 0.2)
			for q in 9:
				box(c, "crystal" if q % 3 == 0 else "moss", Vector3(-0.35 + 0.09 * float(q), 0.42, -0.2 + 0.13 * float(q * 2 % 4)), Vector3(-0.3 + 0.09 * float(q), 0.62, -0.12 + 0.13 * float(q * 2 % 4)))
		_:                                 # what has eaten it
			lump(c, "ash", Vector3(0.0, 0.24, 0.0), Vector3(0.28, 0.2, 0.24), 0.0)
			box(c, "ash", Vector3(0.2, 0.36, -0.1), Vector3(0.28, 0.45, 0.1))
			bar(c, "flesh", Vector3(-0.28, 0.12, 0.0), Vector3(-0.6, 0.12, 0.2))


static func _draw_her(c: PoiCanvas, n: int) -> void:
	var h: float = [0.55, 0.95, 1.05, 1.05, 1.0, 0.9, 0.45][n]
	var hair: String = ["rust", "rust", "rust", "rust", "ash", "snow", "web"][n]
	var w: float = [0.22, 0.28, 0.32, 0.38, 0.38, 0.34, 0.2][n]
	lump(c, "cloth", Vector3(0.0, h * 0.4, 0.0), Vector3(w, h * 0.45, w * 0.7), 0.05)
	lump(c, "bone", Vector3(0.0, h + 0.05, 0.04), Vector3(0.2, 0.22, 0.2), 0.0)
	for x: float in [-0.22, 0.22]:          # plaits, or hair to the shoulders, or a knot of it
		box(c, hair, Vector3(x - 0.05, h - (0.35 if n < 3 else 0.05), -0.1), Vector3(x + 0.05, h + 0.2, 0.1))
	box(c, hair, Vector3(-0.2, h - 0.1, -0.24), Vector3(0.2, h + 0.25, -0.12))
	var brim := 0.62 if n == 0 or n == OLDEST else 0.5
	var y := h + (0.12 if n == 0 or n == OLDEST else 0.26)
	c.disc("dark", c.cx, c.cz, brim / S, c.vy(y), c.vy(y))
	c.cone("dark", c.cx, c.cz, c.vy(y) + 1, 5, brim * 0.6 / S, 0.8)


static func _draw_sits(c: PoiCanvas, what: String) -> void:
	match what:
		"lean", "white":
			_draw_cat(c, 2 if what == "lean" else 5)
			if what == "lean":              # his rent
				lump(c, "crystal", Vector3(0.75, 0.1, 0.35), Vector3(0.12, 0.1, 0.5), 0.0)
				box(c, "crystal", Vector3(0.65, 0.0, 0.85), Vector3(0.88, 0.12, 0.95))
			else:
				c.disc("bone", c.cx + 7, c.cz + 3, 2.4, c.gy, c.gy)
				box(c, "straw", Vector3(0.8, 0.12, 0.3), Vector3(0.95, 0.2, 0.45))
		"loaf":
			box(c, "timber", Vector3(-0.9, 0.0, -0.3), Vector3(-0.75, 0.6, 0.3))
			box(c, "timber", Vector3(0.75, 0.0, -0.3), Vector3(0.9, 0.6, 0.3))
			box(c, "plank", Vector3(-1.0, 0.62, -0.4), Vector3(1.0, 0.7, 0.4))
			lump(c, "hide", Vector3(0.0, 0.95, 0.0), Vector3(0.4, 0.28, 0.34), 0.05)
			box(c, "canvas", Vector3(-0.4, 0.75, -0.35), Vector3(-0.02, 1.25, 0.35))
		"corn":
			box(c, "soil", Vector3(-1.2, 0.0, -0.3), Vector3(1.2, 0.05, 0.3))
			for q in 16:
				var x := -1.1 + 0.145 * float(q)
				var z := -0.18 if q % 2 == 0 else 0.18
				box(c, "crop", Vector3(x, 0.1, z), Vector3(x + 0.02, 0.8 + 0.06 * float(q % 3), z + 0.02))
				box(c, "rust", Vector3(x, 0.9 + 0.06 * float(q % 3), z), Vector3(x + 0.02, 1.15 + 0.06 * float(q % 3), z + 0.02))
		"stool":                               # her pipe, put by
			c.disc("plank", c.cx, c.cz, 3.0, c.gy + 4, c.gy + 4)
			for q in 3:
				var a := TAU * float(q) / 3.0
				bar(c, "timber", Vector3(sin(a) * 0.3, 0.0, cos(a) * 0.3), Vector3(sin(a) * 0.15, 0.5, cos(a) * 0.15))
			box(c, "bark", Vector3(-0.2, 0.64, 0.0), Vector3(0.15, 0.7, 0.05))
			box(c, "bark", Vector3(0.12, 0.64, 0.0), Vector3(0.24, 0.85, 0.12))
		"kettle":                              # upside down, to dry
			c.ring(PoiCanvas.METAL, c.cx, c.cz, 5.4, 3.8, c.gy, c.gy)
			c.ring(PoiCanvas.METAL, c.cx, c.cz, 4.8, 3.6, c.gy + 1, c.gy + 3)
			c.disc(PoiCanvas.METAL, c.cx, c.cz, 3.8, c.gy + 4, c.gy + 4)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("met") == 0:
		return [{"key": "look", "at": pot, "reach": 2.6, "text": word("look")}]
	var out: Array = [{"key": "take", "at": pot, "reach": 2.3, "text": word("take")}]
	if not in_it():
		out.append({"key": "ask", "at": her_place(), "reach": 1.5, "text": word("ask")})
	return out


func use(key: String) -> void:
	match key:
		"look":
			put("met", 1)
			if in_it():
				no_folk("she")
				_put_in()
				cue("splash", pot, 0.0)
			show(word("met_title"), word("met_text"))
		"ask":
			say("asked")
		"take":
			_take_out()


func _take_out() -> void:
	if num("moved") == 0:
		say("unmoved")
		return
	var is_: String = (tale_row().get("takes", doc["takes"]) as Array)[age()]
	if is_ != "":
		cue("splash", pot, 0.0)
		end(is_)
		return
	put("missed", mini(num("missed") + 1, 99))
	cue("wrong", pot, 0.0)
	if num("missed") == 1:
		say("wrong")
	else:
		say("wrong_young" if age() < int(rule("want")) else "wrong_old")


# ------------------------------------------------------------------ his feet

func near(_dt: float, p: Vector3) -> void:
	_tend_her()
	if ended() != 0 or num("met") == 0 or pm._asking == self:
		_last = INF
		return
	var d := flat(p, pot)
	if d < 0.5 or d > rule("round_m"):
		_last = INF
		return
	var a := atan2(p.x - pot.x, p.z - pot.z)
	if _last == INF:
		_last = a
		return
	var by := angle_difference(a, _last)      # the sun goes from the east over the south to the west: this grows with it
	_last = a
	if absf(by) > 0.8:
		return
	went += by
	if (went > 0.0 and age() >= OLDEST) or (went < 0.0 and age() <= 0):
		if absf(went) > 0.8:
			say("no_older" if went > 0.0 else "no_younger")
			went = 0.0
	elif absf(went) >= TAU:
		_turn(1 if went > 0.0 else -1)
	var q := int(went / (TAU / 4.0))
	if q != _q:
		if absi(q) > absi(_q):
			cue("quarter", pot, -4.0, 1.0 + 0.12 * float(q))
		_q = q
		_marks()


func _turn(by: int) -> void:
	went = 0.0
	put("age", age() + by + 1)
	put("moved", 1)
	_put_in()
	cue("older" if by > 0 else "younger", pot, 0.0)
	tell(word("with_sun" if by > 0 else "against") + " " + word("age%d" % age()))


## She is out here while it lasts; and if she has come out of it another, the old one is not seen at the hut again.
func _tend_her() -> void:
	var young := how() == "one" and in_it()
	if ended() != 0 and not young:
		return
	for hook_n: String in ["person:day", "person:night"]:
		pm.pl.bodies.elsewhere["%s/%s" % [id, hook_n]] = Time.get_ticks_msec() + 1500
	if young:
		var now := "person:day" if PoiBodyStand.hour_in(hour(), 7.0, 18.0) else "person:night"
		if now != _here:
			_here = now
			var h := hook(now)
			folk("she", doc["young"], hook_at(now, 0.0, 3.0), float(h.get("yaw", yaw)), "idle_look")
