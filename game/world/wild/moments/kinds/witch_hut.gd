extends PlaceMoment
## The witch's hut: going round is time. In the yard stands a kettle with something in it. Once round it with the sun and that is older, once
## round against the sun and it is younger, and he sees it: a thing with seven ages. She says what it could do on the day she means, and he has
## to stop there and lift it out. Too far is no harm, one goes back. The wrong one she looks at, and puts in again.
## Kept: `met` (she has told him), `age` (one more than the age it has), `moved` (he has been round once), `missed` (how often he took out the
## wrong one). What he has gone of a round is not kept.

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const Room := preload("res://world/wild/moments/moment_room.gd")
const OLDEST := 6
const RIM := Vector3(0.0, 0.64, 0.0)      # what is in it sits so high
const SMALL := {"cat": 0.2, "loaf": 0.38}      # drawn larger than it is, to be as fine as this makes it

var pot := Vector3.INF
var went := 0.0                           # so far round since it last changed; more than 0: with the sun
var _last := INF                          # which way he stood from it
var _size := 1.0                          # she herself, very young or very old, is smaller
var _where := Vector3.INF                 # where she stands with her hat on, and which way she looks
var _way := 0.0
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
	_size = 1.0
	_where = Vector3.INF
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
		lamp("glow", pot + Vector3(0.0, 1.5, 0.0) + (her_place() - pot).normalized().rotated(Vector3.UP, 0.6) * 1.1, "lamp", 1.1, 5.0)
	if ended() == 0:
		_marks()
		_put_in()
		if not (in_it() and num("met") != 0):
			folk("she", doc["she"], her_place(), StandIns.yaw_to(her_place(), pot), "idle_look")
			_where = her_place()
			_way = StandIns.yaw_to(her_place(), pot)
	else:
		var door := hook_at("stand:talk", 0.0, 2.0)
		var p := foot(door + Vector3(1.1, 0.0, 0.0).rotated(Vector3.UP, yaw))
		var n := thing("sits", p, yaw, Vector2(3.8, 2.6), 4.8, func(c: PoiCanvas) -> void:
			_draw_sits(c, over_), false, hash(over_))
		n.scale = Vector3.ONE * (1.0 if over_ == "kettle" else (float(SMALL["cat"]) if over_ in ["lean", "white"] else 0.4))


## The four stones he counts by: so many lit as quarters of a round behind him.
func _marks() -> void:
	for i in 4:
		var a := TAU * float(i) / 4.0 + yaw
		var lit := 0 if i >= absi(_q) else (1 if _q > 0 else 2)
		thing("mark%d" % i, foot(pot + Vector3(sin(a), 0.0, cos(a)) * 1.15), a, Vector2(1.2, 1.2), 2.0, func(c: PoiCanvas) -> void:
			lump(c, "stone", Vector3(0.0, 0.25, 0.0), Vector3(0.75, 0.5, 0.62), 0.15)
			if lit != 0:
				lump(c, "lamp" if lit == 1 else "crystal", Vector3(0.0, 0.95, 0.0), Vector3(0.34, 0.36, 0.34), 0.0), false, lit).scale = Vector3.ONE * 0.33


func _put_in() -> void:
	var what := String(tale_row().get("in", doc["in"]))
	if what == "herself" and num("met") == 0:
		return
	var n := age()
	if what == "herself":
		_sit_in(n)
		return
	var t := thing("in", pot + (RIM if what == "cat" else Vector3(0.0, 0.84, 0.0)), StandIns.yaw_to(pot, her_place()) + 0.6, Vector2(3.0, 3.0), 4.8, func(c: PoiCanvas) -> void:
		_draw_in(c, what, n), false, 1 + n)
	t.scale = Vector3.ONE * float(SMALL[what])


## She stands in it to the knees: a person like others, of seven ages, under the one hat.
func _sit_in(n: int) -> void:
	var r: Dictionary = (doc["ages"] as Array)[n]
	var p := pot + Vector3(0.0, 0.3, 0.0)
	var way := StandIns.yaw_to(pot, her_place()) + 0.6
	folk("she", r["look"], p, way, "idle_look")
	_size = float(r.get("size", 1.0))
	_where = p
	_way = way
	_put_hat()


## Her hat goes with her, whatever age she is.
func _put_hat() -> void:
	var rig := folks.rig_of("she")
	var tall := (rig.height if rig != null else 1.6) * _size
	if rig != null:
		rig.scale = Vector3.ONE * _size
	var n := thing("hat", _where + Vector3(0.0, tall * rule("hat_at"), 0.0), _way, Vector2(1.6, 1.6), 2.6, func(c: PoiCanvas) -> void:
		_draw_hat(c), false, 77)
	n.scale = Vector3.ONE * 0.24


static func _draw_in(c: PoiCanvas, what: String, n: int) -> void:
	match what:
		"cat": _draw_cat(c, n)
		"loaf": _draw_loaf(c, n)


static func _draw_hat(c: PoiCanvas) -> void:
	c.disc("char", c.cx, c.cz, 10.0, c.gy, c.gy)
	c.cone("char", c.cx, c.cz, c.gy + 1, 7, 6.0, 4.2)
	c.disc("cloth", c.cx, c.cz, 6.4, c.gy + 1, c.gy + 1)
	c.taper("char", Vector3(c.cx, c.gy + 7, c.cz), Vector3(c.cx + 2, c.gy + 13, c.cz - 1), 4.0, 2.4)
	c.taper("char", Vector3(c.cx + 2, c.gy + 13, c.cz - 1), Vector3(c.cx + 6, c.gy + 16, c.cz - 2), 2.4, 0.7)


static func _draw_kettle(c: PoiCanvas) -> void:
	for q in 3:
		var a := TAU * float(q) / 3.0
		lump(c, "stone", Vector3(sin(a) * 0.42, 0.1, cos(a) * 0.42), Vector3(0.18, 0.2, 0.18), 0.1)
	box(c, "ember", Vector3(-0.2, 0.0, -0.2), Vector3(0.2, 0.1, 0.2))
	c.flame(Vector3(0.0, 0.1, 0.0), 0.3)
	c.disc(PoiCanvas.METAL, c.cx, c.cz, 3.6, c.gy + 2, c.gy + 2)
	c.ring(PoiCanvas.METAL, c.cx, c.cz, 4.8, 3.6, c.gy + 3, c.gy + 5)
	c.ring(PoiCanvas.METAL, c.cx, c.cz, 5.4, 4.0, c.gy + 6, c.gy + 6)
	c.disc("water", c.cx, c.cz, 3.6, c.gy + 5, c.gy + 5)


## The same as `lump`, `box`, `bar` and `taper`, half as large again and more: a cat has small bones.
const FINE := 1.7


static func _l(c: PoiCanvas, role: String, p: Vector3, r: Vector3, rough := 0.0) -> void:
	lump(c, role, p * FINE, r * FINE, rough)


static func _b(c: PoiCanvas, role: String, a: Vector3, b: Vector3) -> void:
	box(c, role, a * FINE, b * FINE)


static func _r(c: PoiCanvas, role: String, a: Vector3, b: Vector3, thick := 1) -> void:
	bar(c, role, a * FINE, b * FINE, thick)


static func _t(c: PoiCanvas, role: String, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	c.taper(role, _vox(c, a * FINE), _vox(c, b * FINE), ra * FINE / S, rb * FINE / S)


## It sits up, as cats do, with its tail round it: half a metre of it, or less, or more to the sides.
static func _draw_cat(c: PoiCanvas, n: int) -> void:
	if n >= OLDEST:                            # a small tidy heap, and the collar
		for q in 6:
			var z := -0.5 + 0.2 * float(q)
			_r(c, "bone", Vector3(-0.42, 0.06, z), Vector3(0.0, 0.42, z), 1)
			_r(c, "bone", Vector3(0.42, 0.06, z), Vector3(0.0, 0.42, z), 1)
		_r(c, "bone", Vector3(0.0, 0.42, -0.7), Vector3(0.0, 0.42, 0.6), 1)
		_l(c, "bone", Vector3(0.0, 0.62, 0.95), Vector3(0.3, 0.26, 0.32), 0.0)
		for x: float in [-0.2, 0.12]:
			_b(c, "dark", Vector3(x, 0.62, 1.2), Vector3(x + 0.08, 0.72, 1.3))
			_b(c, "bone", Vector3(x, 0.85, 0.85), Vector3(x + 0.1, 1.0, 0.95))
		c.ring("accent", c.cx, c.cz + 9, 6.4, 4.4, c.gy + 3, c.gy + 4)
		_b(c, "straw", Vector3(-0.06, 0.1, 1.05), Vector3(0.1, 0.2, 1.15))
		return
	var fur: String = ["hide", "hide", "hide", "hide", "ash", "snow"][n]
	var light: String = ["canvas", "canvas", "canvas", "canvas", "web", "snow"][n]
	var k: float = [0.62, 0.9, 1.0, 1.0, 0.96, 0.92][n]        # how large
	var fat: float = [1.05, 0.72, 0.92, 1.75, 0.68, 0.95][n]   # how broad
	var y := k * 1.75                                          # the head's middle
	_l(c, fur, Vector3(0.0, 0.5 * k, -0.18 * k), Vector3(0.52 * k * fat, 0.56 * k, 0.58 * k * minf(fat, 1.3)), 0.0)
	_t(c, fur, Vector3(0.0, 0.62 * k, -0.05 * k), Vector3(0.0, y - 0.25 * k, 0.12 * k), 0.42 * k * fat, 0.24 * k * minf(fat, 1.25))
	_l(c, light, Vector3(0.0, 0.95 * k, 0.24 * k * maxf(fat, 0.8)), Vector3(0.2 * k * fat, 0.4 * k, 0.14 * k), 0.0)
	var hr := (0.42 if n == 0 else 0.37) * (k if n != 0 else 0.85)       # a kitten is mostly head
	_l(c, fur, Vector3(0.0, y, 0.16 * k), Vector3(hr * 1.1 * minf(fat, 1.2) if n == 3 else hr * 1.08, hr, hr), 0.0)
	_l(c, light, Vector3(0.0, y - hr * 0.35, 0.16 * k + hr * 0.85), Vector3(hr * 0.42, hr * 0.3, hr * 0.3), 0.0)
	_b(c, "flesh", Vector3(-0.03, y - hr * 0.2, 0.18 * k + hr * 1.15), Vector3(0.03, y - hr * 0.2 + 0.03, 0.18 * k + hr * 1.15 + 0.02))
	for side: float in [-1.0, 1.0]:                            # ears: the left one has met the goose
		var tall := hr * (1.0 if n == 0 else 0.78)
		var bitten := side < 0.0 and n >= 2
		for q in 5:
			var t := float(q) / 4.0
			if bitten and t > 0.45:
				break
			var w := hr * 0.36 * (1.0 - t * 0.8)
			var x := side * hr * (0.62 + 0.12 * t)
			_b(c, fur, Vector3(x - w, y + hr * 0.62 + tall * t * 0.95, 0.1 * k), Vector3(x + w, y + hr * 0.62 + tall * (t * 0.95 + 0.2), 0.1 * k + 0.12))
		if n != 5 or side > 0.0:
			_l(c, "web" if n < 4 else "straw", Vector3(side * hr * 0.46, y + hr * 0.14, 0.16 * k + hr * 0.88), Vector3(0.1, 0.11, 0.08), 0.0)
			_b(c, "dark", Vector3(side * hr * 0.46 - 0.01, y + hr * 0.02, 0.16 * k + hr * 0.88 + 0.08), Vector3(side * hr * 0.46 + 0.01, y + hr * 0.3, 0.16 * k + hr * 0.88 + 0.1))
		else:
			_b(c, "dark", Vector3(side * hr * 0.75, y + hr * 0.08, 0.16 * k + hr * 0.92), Vector3(side * hr * 0.3, y + hr * 0.1, 0.16 * k + hr * 0.95))
		var foot_x := side * 0.2 * k * minf(fat, 1.2)          # and its paws before it
		_t(c, fur, Vector3(foot_x, 0.75 * k, 0.24 * k), Vector3(foot_x, 0.08, 0.46 * k), 0.13 * k, 0.1 * k)
		_l(c, light, Vector3(foot_x, 0.06, 0.56 * k), Vector3(0.13 * k, 0.09, 0.16 * k), 0.0)
	var w0 := 0.5 * k * fat
	if n in [0, 1]:                                            # its tail stands up
		_t(c, fur, Vector3(w0 * 0.4, 0.2, -0.6 * k), Vector3(w0 + 0.25, 1.3 * k, -0.75 * k), 0.13 * k, 0.08 * k)
	else:                                                      # ... or lies round it
		_t(c, fur, Vector3(w0 * 0.5, 0.14, -0.6 * k), Vector3(w0 + 0.22, 0.14, 0.0), 0.13 * k, 0.12 * k)
		_t(c, fur, Vector3(w0 + 0.22, 0.14, 0.0), Vector3(w0 * 0.5, 0.12, 0.78 * k), 0.12 * k, 0.09 * k)


static func _draw_loaf(c: PoiCanvas, n: int) -> void:
	Kit.role(c, "mould", "tunic")
	c.disc("plank", c.cx, c.cz, 9.5, c.gy + 1, c.gy + 1)          # a peel, with its handle
	box(c, "plank", Vector3(-0.12, 0.13, 1.0), Vector3(0.12, 0.2, 2.1))
	match n:
		0:
			for q in 60:
				var a := float(q) * 2.4
				var r := 0.085 * sqrt(float(q))
				var top := 0.3 + 0.3 * maxf(0.0, 1.0 - r * 1.5) * float(q % 3) * 0.5
				box(c, "rust" if q % 4 == 0 else "straw", Vector3(sin(a) * r, 0.25, cos(a) * r), Vector3(sin(a) * r + 0.02, top, cos(a) * r + 0.02))
		1:
			lump(c, "bone", Vector3(0.0, 0.35, 0.0), Vector3(0.85, 0.18, 0.72), 0.12)
			lump(c, "ash", Vector3(0.2, 0.52, 0.1), Vector3(0.16, 0.08, 0.13), 0.0)
		2:
			lump(c, "bone", Vector3(0.0, 0.75, 0.0), Vector3(0.92, 0.72, 0.88), 0.0)
		3:
			lump(c, "hide", Vector3(0.0, 0.72, 0.0), Vector3(0.98, 0.62, 0.84), 0.04)
			for x: float in [-0.5, 0.0, 0.5]:
				for q in 7:
					var z := -0.5 + 0.16 * float(q)
					var y := 0.72 + 0.6 * sqrt(maxf(0.0, 1.0 - pow(x / 0.98, 2.0) - pow(z / 0.84, 2.0)))
					box(c, "straw", Vector3(x + 0.2 * z, y - 0.02, z), Vector3(x + 0.2 * z + 0.12, y + 0.06, z + 0.14))
		4:
			lump(c, "bark", Vector3(0.0, 0.6, 0.0), Vector3(0.86, 0.48, 0.7), 0.12)
			for q in 9:
				var x := -0.6 + 0.15 * float(q)
				box(c, "dark", Vector3(x, 0.75, 0.05 + 0.1 * float(q % 2)), Vector3(x + 0.12, 1.12, 0.1 + 0.1 * float(q % 2)))
		5:
			lump(c, "bark", Vector3(0.0, 0.55, 0.0), Vector3(0.8, 0.42, 0.65), 0.2)
			for q in 70:                       # fur
				var a := float(q) * 2.4
				var r := 0.092 * sqrt(float(q))
				var y := 0.55 + 0.42 * sqrt(maxf(0.0, 1.0 - pow(r / 0.82, 2.0)))
				box(c, "mould" if q % 3 != 1 else "web", Vector3(sin(a) * r, y - 0.1, cos(a) * r * 0.8), Vector3(sin(a) * r + 0.02, y + 0.06 + 0.07 * float(q % 3), cos(a) * r * 0.8 + 0.02))
		_:                                 # what has eaten it, lying on its side
			lump(c, "ash", Vector3(0.0, 0.62, 0.0), Vector3(0.58, 0.44, 0.44), 0.0)
			lump(c, "web", Vector3(0.0, 0.5, 0.25), Vector3(0.42, 0.3, 0.24), 0.0)
			lump(c, "ash", Vector3(0.62, 0.5, 0.1), Vector3(0.3, 0.24, 0.24), 0.0)
			for z: float in [-0.12, 0.3]:
				lump(c, "flesh", Vector3(0.55, 0.78, z), Vector3(0.06, 0.16, 0.14), 0.0)
			box(c, "flesh", Vector3(0.9, 0.46, 0.08), Vector3(0.95, 0.5, 0.12))
			bar(c, "flesh", Vector3(-0.5, 0.35, 0.0), Vector3(-0.95, 0.25, 0.4))
			bar(c, "flesh", Vector3(-0.95, 0.25, 0.4), Vector3(-0.7, 0.25, 0.8))


static func _draw_sits(c: PoiCanvas, what: String) -> void:
	match what:
		"lean":                                # and his rent
			_draw_cat(c, 2)
			_l(c, "web", Vector3(1.35, 0.17, 0.35), Vector3(0.18, 0.17, 0.75))
			_l(c, "ash", Vector3(1.35, 0.27, 0.35), Vector3(0.12, 0.12, 0.66))
			for q in 5:
				_b(c, "ash", Vector3(1.35 - 0.05 - 0.05 * float(q), 0.08, 1.08 + 0.07 * float(q)), Vector3(1.35 + 0.05 + 0.05 * float(q), 0.2, 1.12 + 0.07 * float(q)))
			_b(c, "dark", Vector3(1.24, 0.28, -0.2), Vector3(1.28, 0.32, -0.16))
		"white":
			_draw_cat(c, 5)
			c.disc("bone", c.cx + 19, c.cz + 7, 6.6, c.gy, c.gy)
			c.ring("bone", c.cx + 19, c.cz + 7, 7.4, 5.8, c.gy + 1, c.gy + 1)
			_l(c, "straw", Vector3(1.4, 0.16, 0.52), Vector3(0.26, 0.14, 0.2))
		"loaf":
			for x: float in [-1.7, 1.5]:
				box(c, "timber", Vector3(x, 0.0, -0.5), Vector3(x + 0.2, 1.1, 0.5))
			box(c, "plank", Vector3(-2.0, 1.12, -0.65), Vector3(2.0, 1.25, 0.65))
			lump(c, "hide", Vector3(0.35, 1.75, 0.0), Vector3(0.8, 0.55, 0.62), 0.04)
			for z in range(c.vk(-0.62), c.vk(0.62) + 1):       # cut, and over the rest of it a cloth
				for y in range(c.vy(1.3), c.vy(2.4)):
					for x in range(c.vi(0.75), c.vi(1.2) + 1):
						if c.vol.get_voxel(x, y, z) == 0:
							continue
						if x == c.vi(0.75):
							c.fill("bone", x, y, z, x, y, z)
						else:
							c.clear(x, y, z, x, y, z)
			lump(c, "canvas", Vector3(-0.55, 1.62, 0.0), Vector3(0.75, 0.5, 0.78), 0.1)
			box(c, "canvas", Vector3(-1.1, 1.0, 0.68), Vector3(-0.2, 1.4, 0.72))
		"corn":
			box(c, "soil", Vector3(-2.4, 0.0, -0.6), Vector3(2.4, 0.05, 0.6))
			for q in 60:
				var x := -2.25 + 0.076 * float(q)
				var z := -0.4 + 0.4 * float(q % 3) + 0.1 * sin(float(q) * 1.7)
				var y := 1.5 + 0.12 * float(q * 7 % 6)
				var lean := 0.18 * sin(float(q) * 2.3)
				bar(c, "crop", Vector3(x, 0.05, z), Vector3(x + lean, y, z))
				bar(c, "rust", Vector3(x + lean, y, z), Vector3(x + lean * 1.8, y + 0.4, z), 1)
				if q % 4 == 0:
					bar(c, "crop", Vector3(x + lean * 0.5, y * 0.5, z), Vector3(x + lean * 0.5 + 0.3, y * 0.6, z + 0.1))
		"stool":                               # her pipe, put by
			c.disc("plank", c.cx, c.cz, 6.0, c.gy + 9, c.gy + 10)
			for q in 3:
				var a := TAU * float(q) / 3.0
				bar(c, "timber", Vector3(sin(a) * 0.75, 0.0, cos(a) * 0.75), Vector3(sin(a) * 0.4, 1.1, cos(a) * 0.4), 2)
			bar(c, "dark", Vector3(-0.55, 1.45, 0.05), Vector3(0.3, 1.45, 0.05))
			c.ring("bark", c.cx + 3, c.cz, 1.8, 0.9, c.vy(1.4), c.vy(1.75))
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
	if in_it() and _where != Vector3.INF and folks.has_person("she"):
		_put_hat()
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
			_where = hook_at(now, 0.0, 3.0)
			_way = float(h.get("yaw", yaw))
			folk("she", doc["young"], _where, _way, "idle_look")
