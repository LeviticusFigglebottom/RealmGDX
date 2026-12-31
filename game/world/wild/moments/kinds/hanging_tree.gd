extends PlaceMoment
## The hanging tree: which rope belongs to that shadow? Before the tree a dead bough lies over two posts, and from it hang six ropes, all of
## them empty, and stir. A pale light falls slantwise from behind them, so that their shadows lie out on the grass, none under its own rope; and
## one of the shadows is not empty. Each rope swings in its own time, and so does its shadow: by that he finds the one to cut. A wrong one, and
## all the shadows stand still for a moment, and lie otherwise. Nobody is ever drawn here, whatever the measure of blood: only a shadow.
## Kept: `here` (the tree's own ropes are empty as well from then on), `met` (it has spoken to him), `missed` (wrong ropes cut), `cut` (one more
## than the number of the rope that is down).

const Room := preload("res://world/wild/moments/moment_room.gd")
const N := 6
const FLAT := 0.1                         # a shadow is as thin as this, of a voxel

var mid_ := Vector3.INF
var across := Vector3.RIGHT               # along the bough
var out_ := Vector3.BACK                  # the way the shadows fall
var his := 0                              # whose shadow is not empty
var place: Array[int] = []                # rope -> where along the bough its shadow lies
var _lies: Array[float] = []              # rope -> how high the grass is under its shadow
var still := 0.0                          # so long yet the shadows do not stir
var _floor := INF
var _on := false


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.even(self, doc["out_m"], 5.4)
		across = Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, yaw)
		out_ = Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, yaw)
	if num("here") == 0:
		put("here", 1)
	still = 0.0
	_on = in_hours()
	_deal()
	_lay()


## Where the shadows lie this time: his not under the ropes next to his own.
func _deal() -> void:
	for k in 24:
		var tag := "%d|%d" % [num("missed"), k]
		his = mini(int(draw01("his" + tag) * float(N)), N - 1)
		place = [0, 1, 2, 3, 4, 5]
		for i in range(N - 1, 0, -1):
			var j := mini(int(draw01("p%d" % i + tag) * float(i + 1)), i)
			var was := place[i]
			place[i] = place[j]
			place[j] = was
		if absi(place[his] - his) >= 2:
			break
	_lies.clear()
	for i in N:
		var a := shade(i)
		_lies.append(maxf(foot(a).y, maxf(foot(a + out_ * 1.1).y, foot(a + out_ * 2.2).y)))


func rope_x(i: int) -> float:
	return (float(i) - 2.5) * rule("apart_m")


func under(i: int) -> Vector3:            # where one stands to cut it
	return foot(mid_ + across * rope_x(i))


func shade(i: int) -> Vector3:            # the near end of its shadow
	return mid_ + across * rope_x(place[i]) + out_ * (rule("falls_m") + 0.45 * float(i % 2))


func his_shade() -> Vector3:              # where one crouches down to him
	return foot(shade(his) + out_ * 0.9)


## How a rope leans just now, and its shadow with it: each in its own time.
func leans(i: int) -> float:
	var t: Array = doc["period_s"]
	return sin(TAU * time / float(t[i]) + float(i) * 1.9)


# ------------------------------------------------------------------ what is there

func _down() -> int:                      # the rope that is gone
	return num("cut") - 1 if num("cut") != 0 else (3 if ended() != 0 else -1)


func _lay() -> void:
	thing("bough", mid_, yaw, Vector2(5.4, 0.9), 4.3, func(c: PoiCanvas) -> void:
		_draw_bough(c), true)
	for i in N:
		if i == _down():
			gone("rope%d" % i)
		else:
			thing("rope%d" % i, _top(i) - Vector3(0.0, _long(i), 0.0), yaw, Vector2(0.4, 0.4), 2.4, func(c: PoiCanvas) -> void:
				_draw_rope(c, _long(i)), false, i)
	var dark := _on and ended() == 0 and num("cut") == 0
	for i in N:
		if not dark:
			gone("shade%d" % i)
			continue
		var man := i == his
		var hat := bool(tale_row().get("hat_on", false))
		var n := thing("shade%d" % i, shade(i), yaw, Vector2(0.9, 2.6), 0.5, func(c: PoiCanvas) -> void:
			_draw_shade(c, man, hat), false, 1 + int(man) + 2 * int(hat))
		n.scale = Vector3(1.0, FLAT, 1.0)
	if _on and ended() == 0:
		lamp("pale", mid_ - out_ * 4.5 + Vector3(0.0, 5.0, 0.0), "crystal", 2.2, 17.0)
	else:
		gone("pale")
	if ended() != 0:
		var what := String(end_row().get("stays", "grass"))
		thing("stays", foot(mid_ + across * rope_x(_down()) + out_ * 0.2) if what == "hat" else foot(mid_ + across * rope_x(_down()) + out_ * rule("falls_m")), yaw, Vector2(1.3, 1.3), 3.4, func(c: PoiCanvas) -> void:
			_draw_stays(c, what), false, hash(what))


func _long(i: int) -> float:
	return 0.9 + 0.12 * float((i * 5) % 4)


func _top(i: int) -> Vector3:
	return mid_ + across * rope_x(i) + Vector3(0.0, 3.1 - 0.05 * float(i), 0.0)


static func _draw_bough(c: PoiCanvas) -> void:
	bar(c, "deadwood", Vector3(-5.1, 3.45, 0.0), Vector3(0.0, 3.3, 0.1), 3)
	bar(c, "deadwood", Vector3(0.0, 3.3, 0.1), Vector3(5.1, 3.0, 0.0), 2)
	for x: float in [-4.7, 4.7]:
		var y := 3.35 if x < 0.0 else 3.0
		bar(c, "deadwood", Vector3(x, 0.0, 0.0), Vector3(x, y, 0.0), 2)
		bar(c, "deadwood", Vector3(x, y - 0.5, 0.0), Vector3(x, y + 0.45, 0.45), 1)
		bar(c, "deadwood", Vector3(x, y - 0.5, 0.0), Vector3(x, y + 0.45, -0.45), 1)
	bar(c, "deadwood", Vector3(-3.2, 3.5, 0.0), Vector3(-2.4, 4.1, 0.4), 1)
	bar(c, "deadwood", Vector3(2.0, 3.3, 0.0), Vector3(2.7, 3.9, -0.4), 1)


static func _draw_rope(c: PoiCanvas, long: float) -> void:
	box(c, "rope", Vector3(0.0, 0.1, 0.0), Vector3(0.0, long, 0.0))
	c.fill("rope", c.cx - 1, c.gy, c.cz, c.cx - 1, c.gy, c.cz)      # frayed
	c.fill("rope", c.cx + 1, c.gy, c.cz, c.cx + 1, c.gy, c.cz)


## A shadow lies along the grass, away from the light. One of them has shoulders, and no face.
static func _draw_shade(c: PoiCanvas, man: bool, hat_on: bool) -> void:
	var y := c.gy
	var put_ := func(x0: float, z0: float, x1: float, z1: float) -> void:
		c.fill("dark", c.vi(x0), y, c.vk(z0), c.vi(x1), y, c.vk(z1))
	put_.call(0.0, 0.0, 0.0, 1.0 if not man else 0.35)
	if not man:
		put_.call(-0.12, 1.0, -0.12, 1.1)
		put_.call(0.12, 1.0, 0.12, 1.1)
		return
	put_.call(-0.14, 0.4, 0.14, 0.7)
	put_.call(-0.34, 0.76, 0.34, 0.95)
	put_.call(-0.27, 0.95, 0.27, 1.6)
	put_.call(-0.24, 1.6, -0.06, 2.3)
	put_.call(0.08, 1.6, 0.26, 2.3)
	if hat_on:
		put_.call(-0.36, 0.38, 0.36, 0.44)
		put_.call(-0.2, 0.2, 0.2, 0.38)
		put_.call(0.24, 0.1, 0.27, 0.36)
	else:                                      # he holds it before him
		put_.call(-0.45, 1.25, 0.45, 1.32)


static func _draw_stays(c: PoiCanvas, what: String) -> void:
	if what == "hat":                          # where the sixth one hung
		box(c, "rope", Vector3(0.0, 2.55, 0.0), Vector3(0.0, 3.0, 0.0))
		c.disc("hide", c.cx, c.cz, 3.4, c.vy(2.3), c.vy(2.3))
		lump(c, "hide", Vector3(0.0, 2.45, 0.0), Vector3(0.22, 0.2, 0.22), 0.0)
		bar(c, "feather", Vector3(0.22, 2.4, 0.0), Vector3(0.3, 2.75, 0.0))
		bar(c, "feather", Vector3(0.3, 2.75, 0.0), Vector3(0.5, 2.6, 0.0))
	for q in 26:                               # grass, where nothing grew
		var a := float(q) * 2.4
		var r := 0.22 * sqrt(float(q))
		box(c, "moss", Vector3(sin(a) * r, 0.0, cos(a) * r), Vector3(sin(a) * r + 0.05, 0.1 + 0.08 * float(q % 4), cos(a) * r + 0.05))
	match what:
		"lime":
			bar(c, "bark", Vector3.ZERO, Vector3(0.05, 0.7, 0.0))
			lump(c, "leaf", Vector3(0.05, 0.8, 0.0), Vector3(0.24, 0.24, 0.24), 0.2)
		"rose":
			for q in 4:
				var a := float(q) * 1.6
				bar(c, "leaf", Vector3.ZERO, Vector3(sin(a) * 0.4, 0.8 + 0.1 * float(q % 2), cos(a) * 0.4))
				lump(c, "accent", Vector3(sin(a) * 0.42, 0.95 + 0.1 * float(q % 2), cos(a) * 0.42), Vector3(0.13, 0.13, 0.13), 0.0)
		"names":                               # a slip of wood with a great many small notches
			box(c, "plank", Vector3(-0.4, 0.0, 0.0), Vector3(0.4, 1.1, 0.06))
			for q in 15:
				var x := -0.3 + 0.25 * float(q % 3)
				var y := 0.25 + 0.17 * float(q / 3)
				box(c, "dark", Vector3(x, y, 0.13), Vector3(x + 0.12, y + 0.02, 0.14))


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("cut") != 0:
		return [{"key": "last", "at": foot(mid_ + out_ * 2.6), "reach": 2.4, "text": word("last")}]
	if not _on or num("met") == 0:
		return [{"key": "look", "at": foot(mid_ + out_ * 2.6), "reach": 2.6, "text": word("look" if _on else "look_day")}]
	if still > 0.0:
		return []
	var out: Array = [{"key": "speak", "at": his_shade(), "reach": 1.2, "text": word("speak")}]
	for i in N:
		out.append({"key": "rope%d" % i, "at": under(i), "reach": 0.8, "text": word("rope")})
	return out


func use(key: String) -> void:
	match key:
		"look":
			if not _on:
				say("by_day")
				return
			put("met", 1)
			show(word("met_title"), word("met_text"))
		"speak":
			say("speaks")
		"last":
			_offer()
		_:
			if key.begins_with("rope"):
				_cut(int(key.trim_prefix("rope")))


func _cut(i: int) -> void:
	cue("cut", under(i), 0.0)
	if i == his:
		put("cut", i + 1)
		_lay()
		_offer()
		return
	put("missed", mini(num("missed") + 1, 99))
	still = rule("still_s")
	cue("still", mid_, -2.0)
	say("wrong" if num("missed") == 1 else "wrong_more")


func _offer() -> void:
	var dear := int((PlaceMoments.end_of(doc, PlaceMoments.end_no(doc, "other"), tale).get("win", {}) as Dictionary).get("cost_cp", 0))
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other"), "enabled": can_pay(dear)}])


func chose(id_c: String) -> void:
	if id_c in ["one", "other"] and num("cut") != 0:
		end(id_c)


# ------------------------------------------------------------------ they stir

func near(dt: float, p: Vector3) -> void:
	var on := in_hours()
	if on != _on:
		_on = on
		_lay()
	if flat(p, mid_) > 60.0:
		return
	if still > 0.0:
		still -= dt
		if still <= 0.0:                         # and now they lie otherwise
			_deal()
			for i in N:
				gone("shade%d" % i)
			_lay()
	for i in N:
		var a := leans(i)
		var rope := get_thing("rope%d" % i)
		if rope != null:
			var turned := Basis(out_, deg_to_rad(rule("rope_deg")) * a) * Basis(Vector3.UP, yaw)
			rope.global_transform = Transform3D(turned, _top(i) - turned.y * _long(i))
		var dark := get_thing("shade%d" % i)
		if dark != null:
			dark.global_transform = Transform3D(Basis(Vector3.UP, yaw + deg_to_rad(rule("shade_deg")) * (a if still <= 0.0 else 0.0)).scaled_local(Vector3(1.0, FLAT, 1.0)), Vector3(shade(i).x, _lies[i] + 0.04, shade(i).z))
