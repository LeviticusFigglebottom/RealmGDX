extends RefCounted
## The wayside shrine: a small roofed house for the saint of the road, with a lamp somebody keeps lit. He carries a staff and a lantern.
##   plan    house: four posts on a plinth under the people's own roof, a painted back wall, the lamp hung out before it
##           niche: a tapering pillar of masonry with an arched niche, a stone hood, low walls to sit on curving out from it
##           tree:  a boarded box roofed and pegged to an old tree, ribbons in its boughs, the lamp hung from one of them
##           cross: a tall wheel-headed stone on round steps, he in a little hood at its foot
##           rock:  a crag with a niche cut in it, turf and a crooked thorn on its head
##           each in three sizes, mirrored, facing the way or side-on to it, somewhere on its plot; what its land has standing about it;
##           and one thing of its own: a stork's nest, boots with flowers in them, a stone hound, a wheel, a blade, a shrine for mice ...
##   wealth  rich: a paved forecourt between two lamp pillars; poor: small, its lamp out, half of it come down with the years
##   card    offer: more coppers in the bowl, a new candle burning; pray: a fresh ribbon on the line, the kneeling stone brushed clean
##           stars: the holes in the star stone beside it joined with chalk into their figure
##   marks   tended: a garland and flowers, all candles lit; neglected (a poor land, nobody's offering): the lamp out, webs, weeds, moss,
##           and nobody kneels there

const Green := preload("res://world/pois/bodies/poi_green.gd")
const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const S := PoiCanvas.S
const STARS := [[Vector2i(-3, 3), Vector2i(-1, 5), Vector2i(1, 4), Vector2i(3, 6), Vector2i(2, 9)], [Vector2i(-3, 8), Vector2i(-1, 6), Vector2i(0, 3), Vector2i(2, 5), Vector2i(3, 9)],
	[Vector2i(-2, 3), Vector2i(-3, 6), Vector2i(0, 8), Vector2i(3, 6), Vector2i(2, 3)]]


static func plan(spec: Dictionary) -> Dictionary:
	var u := func(n: int) -> float: return Kit.u(spec, n)
	var q := [0, 0, 1, -1][mini(int(float(u.call(151)) * 4.0), 3)] as int
	var at := Vector2(float(u.call(152)) * 4.0 - 2.0, -2.0 + 1.9 * float(u.call(153)))
	if q != 0:                                                              # side-on: it stands to one side and looks across the plot
		at = Vector2(-float(q) * (1.2 + 1.1 * float(u.call(152))), -2.0 + 2.6 * float(u.call(153)))
	var side := 1.0 if float(u.call(3)) < 0.5 else -1.0
	if q != 0:                                                              # the star stone on its far side, out of the way to it
		side = -float(q)
	elif absf(at.x) > 0.5:
		side = signf(at.x)
	return {"form": ["house", "niche", "tree", "cross", "rock"][mini(int(float(u.call(143)) * 5.0), 4)], "side": side,
		"roof": ["gable", "hip", "cone"][int(float(u.call(4)) * 2.999)], "big": clampi(int(float(u.call(5)) * 3.0) + Kit.wealth(spec) - 1, 0, 2), "at": at, "quarter": q}


static func kept(spec: Dictionary) -> bool:
	return PoiBody.marked(spec, "tended") or PoiBody.did(spec, "offer") or float((spec["facts"] as Dictionary).get("prosperity", 1.0)) >= 0.35


static func _roles(c: PoiCanvas) -> void:
	Kit.role(c, "tuft", "tuft")
	Kit.role(c, "face", "gill", "fungal_forest")
	Kit.metals(c)
	Kit.role(c, "chalk", "chalkrock", "chalk_downs")
	Kit.role(c, "bloom", "bloom", "jungle")
	Kit.role(c, "litter", "leafdrift", "witchwood")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	_roles(c)
	var p := plan(spec)
	var at: Vector2 = p["at"]
	var sub := Kit.apart(c, Vector2(4.2, 4.4), 8.5)
	_heart(sub, Kit.flat(spec), p)
	Kit.stamp(c, sub, at, int(p["quarter"]), false)
	_way(c, spec, at + Kit.laid(Vector2(0.0, 1.7), Vector2.ZERO, int(p["quarter"]), false))
	var held: Array = [Vector3(at.x, at.y, 2.0)]
	for x: float in [-2.7, 2.7]:                                             # the star stone's side, and the other
		var o := Kit.laid(Vector2(x, 0.8), at, int(p["quarter"]), false)
		held.append(Vector3(o.x, o.y, 1.1))
	if Kit.wealth(spec) == 2:
		for x: float in [-1.35, 1.35]:
			held.append(Vector3(x, 5.1, 0.4))
			_pillar(c, spec, c.vi(x), c.vk(5.1))
	Kit.about(c, spec, "wayshrine", Kit.of_land(c) + ["way_post"], 2 + int(Kit.u(spec, 154) * 3.0), held)
	Kit.tread(c, "wayshrine")


## The trodden way from the road's side to it; paved where the land is rich.
static func _way(c: PoiCanvas, spec: Dictionary, to: Vector2) -> void:
	var rich := Kit.wealth(spec) == 2
	for k in range(c.vk(-2.5), c.vk(5.9)):
		for i in range(c.vi(-3.0), c.vi(3.0) + 1):
			var o := Vector2(float(i - c.cx) * S, float(k - c.cz) * S)
			var d := Geometry2D.get_closest_point_to_segment(o, to, Vector2(0.0, 5.9)).distance_to(o)
			if d < 0.5 + 0.5 * Kit.noise(c.seed_v + 4, o.x, o.y, 0.9) and c.vol.get_voxel(i, c.gy - 1, k) == 0:
				var b := Kit.block(c.seed_v + 6, o.x, o.y, 0.55)
				if not rich or b.z < 0.8:
					c.fill_id(c.shade("stone2" if rich else "path", int(b.x * 9.0), int(b.y * 9.0)), i, c.gy - 1, k, i, c.gy - 1, k)


static func _pillar(c: PoiCanvas, _spec: Dictionary, i: int, k: int) -> void:
	c.courses("stone", i - 2, c.gy - 1, k - 2, i + 2, c.gy + 9, k + 2)
	c.fill("stone2", i - 3, c.gy + 10, k - 3, i + 3, c.gy + 10, k + 3)
	_lamp(c, i, c.gy + 11, k, true)


static func _heart(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var side: float = p["side"]
	var lit := kept(spec)
	_floor(c, spec, p)
	for q in (6 if lit else 22):                                          # weeds round its foot, more when nobody comes
		var a := TAU * Kit.u(spec, 60 + q)
		var r := 1.7 + 1.7 * Kit.u(spec, 90 + q)
		var at := Vector2(cos(a), sin(a)) * r
		if at.y < 0.9 or absf(at.x) > 1.7:
			Kit.tuft(c, spec, at.x, at.y, "tuft", 3 if lit else 6)
	var altar := 0                                                       # its top layer
	match String(p["form"]):
		"house": altar = _house(c, spec, p, lit)
		"niche": altar = _niche(c, spec, p, lit)
		"tree": altar = _tree(c, spec, p, lit)
		"cross": altar = _cross(c, spec, p, lit)
		"rock": altar = _rock(c, spec, p, lit)
	if Kit.fallen(spec) and p["form"] in ["house", "niche"]:
		Kit.breach(c, Vector2(side * 1.0, 0.1), 1.9 + 0.35 * float(p["big"]), 0.95, "timber" if p["form"] == "house" else "stone")
	_own(c, spec, p, lit)
	_gifts(c, spec, p, lit, altar)
	_star_stone(c, spec, -side)
	var kz := c.vk(1.55)                                                 # where knees have worn the stone
	c.fill("stone", c.cx - 5, c.gy, kz - 2, c.cx + 5, c.gy, kz + 3)
	c.clear(c.cx - 3, c.gy, kz, c.cx - 1, c.gy, kz + 1)
	c.clear(c.cx + 1, c.gy, kz, c.cx + 3, c.gy, kz + 1)
	if not PoiBody.did(spec, "pray"):
		for q in 5:
			var i := c.cx - 4 + int(c.h(q, 3) * 9.0)
			var k := kz - 1 + int(c.h(q, 5) * 4.0)
			if c.vol.get_voxel(i, c.gy, k) != 0:
				c.fill("litter" if not lit else "path", i, c.gy, k, i, c.gy, k)
	c.hook("act:offer", Vector3(0.0, 0.0, 1.55), PI)
	c.hook("act:pray", Vector3(-side * 0.5, 0.0, 1.75), PI)
	if lit:
		c.hook("person:pilgrim", Vector3(side * 1.2, 0.0, 1.95), PI - side * 0.35)


## The trodden place before it, edged with set stones.
static func _floor(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	for k in range(c.vk(-1.9), c.vk(3.6)):
		for i in range(c.vi(-2.4), c.vi(2.4) + 1):
			var x := float(i - c.cx) * S
			var z := float(k - c.cz) * S
			var e := Vector2(x / 2.2, (z - 0.8) / 2.7).length() + 0.5 * (Kit.noise(c.seed_v, x, z, 0.9) - 0.5)
			if e < 1.0 and (Kit.land(c, spec, i, k) >= c.gy - 3):
				c.fill_id(c.shade("path", i / 5, k / 5), i, c.gy - 1, k, i, c.gy - 1, k)
	for q in 9:
		var a := PI * (0.12 + 0.76 * float(q) / 8.0)
		var x := cos(a) * 2.3
		var z := 0.9 + sin(a) * 2.0
		if absf(x) > 0.8:
			var i := c.vi(x)
			var k := c.vk(z)
			c.fill("stone", i, c.gy - 1, k, i + 1 + q % 2, c.gy, k + 1)


static func _lamp(c: PoiCanvas, i: int, y: int, k: int, lit: bool, hang := 0) -> void:
	if hang > 0:
		c.fill("metal", i, y + 5, k, i, y + 5 + hang, k)
	c.fill("metal", i - 1, y, k - 1, i + 1, y, k + 1)
	for s: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		c.fill("metal", i + s.x, y + 1, k + s.y, i + s.x, y + 3, k + s.y)
	c.fill("lamp" if lit else "char", i, y + 1, k, i, y + 2, k)
	if lit:
		for e: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			c.fill("lamp", i + e.x, y + 1, k + e.y, i + e.x, y + 3, k + e.y)
		c.lamp_light("lamp", c.at_m(i, y + 2, k + 2), 1.7, 8.0)
	c.fill("metal", i - 1, y + 4, k - 1, i + 1, y + 4, k + 1)
	c.fill("metal", i, y + 5, k, i, y + 5, k)


## The saint of the road, with his staff and his own small lantern.
static func _saint(c: PoiCanvas, i: int, k: int, y: int, hv: int, lit: bool, old: bool) -> void:
	Kit.saint(c, i, k, y, hv, "bone" if not old else "deadwood", "face" if not old else "stone", "cloth" if not old else "deadwood")
	c.fill("timber", i + hv / 5 + 1, y, k + 1, i + hv / 5 + 1, y + hv, k + 1)
	c.fill("gleam" if lit else "rust", i + hv / 5 + 1, y + hv * 2 / 3, k + 2, i + hv / 5 + 1, y + hv * 2 / 3 + 1, k + 2)


static func _house(c: PoiCanvas, spec: Dictionary, p: Dictionary, lit: bool) -> int:
	var w := 7 + 2 * int(p["big"])
	var z0 := c.cz - 11 - 2 * int(p["big"])
	var z1 := c.cz + 2
	c.courses("stone", c.cx - w - 4, c.gy, z0 - 3, c.cx + w + 4, c.gy + 1, z1 + 5)
	c.courses("stone", c.cx - w - 1, c.gy + 2, z0 - 1, c.cx + w + 1, c.gy + 3, z1 + 1)
	var y := c.gy + 4
	var hv := 16 + 4 * int(p["big"])
	for s: int in [-1, 1]:
		for z: int in [z0, z1 - 1]:
			c.fill("timber", c.cx + s * w - (1 if s > 0 else 0), y, z, c.cx + s * w + (0 if s > 0 else 1), y + hv, z + 1)
			for t in 4:                                                    # braces
				c.fill("timber", c.cx + s * (w - 1 - t), y + hv - 4 + t, z, c.cx + s * (w - 1 - t), y + hv - 3 + t, z + 1)
		c.fill("timber", c.cx + s * w, y + hv, z0, c.cx + s * w, y + hv + 1, z1)
		c.bands("plank", c.cx + s * w, y, z0 + 2, c.cx + s * w, y + 5, z1 - 2, 2)              # a low boarded side
		c.fill("timber", c.cx + s * w, y + 6, z0 + 2, c.cx + s * w, y + 6, z1 - 2)
	c.fill("timber", c.cx - w, y + hv, z0, c.cx + w, y + hv + 1, z0)
	c.fill("timber", c.cx - w, y + hv, z1, c.cx + w, y + hv + 1, z1)
	# The back wall, painted: the road going up to a gold sun.
	c.bands("wall", c.cx - w + 2, y, z0, c.cx + w - 2, y + hv - 1, z0, 3)
	for t in hv - 3:
		var x := c.cx + int(roundf(sin(float(t) * 0.55) * (4.0 - float(t) * 0.2)))
		c.fill("path", x - 1, y + t, z0 + 1, x + 1, y + t, z0 + 1)
	Kit.disc(c, c.shade("gleam", 1), c.cx, 0, 0.0, 0, 0)
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			if dx * dx + dy * dy <= 17:
				c.fill("gleam", c.cx + dx, y + hv - 6 + dy, z0 + 1, c.cx + dx, y + hv - 6 + dy, z0 + 1)
	c.courses("stone", c.cx - 5, y, z0 + 3, c.cx + 5, y + 2, z0 + 8)
	_saint(c, c.cx, z0 + 5, y + 3, 13, lit, not lit)
	var roof: Object = PoiSetpieceGrammar._symbols()
	roof.call(&"roof", c, c.cx - w, z0, c.cx + w, z1, y + hv + 2, "gable" if float(c.style.get("pitch", 1.0)) > 0.6 and p["roof"] != "hip" else ("dome" if String(spec["culture"]) == "wellfolk" else "hip"))
	c.add_struct(c.cx - w - 3, z0 - 3, c.cx + w + 3, z1 + 3, y, y + hv + 12, 0.7)
	# The lamp hangs out before it on an arm.
	var s2 := int(p["side"])
	c.fill("timber", c.cx + s2 * w, y + hv - 1, z1 + 1, c.cx + s2 * w, y + hv, z1 + 7)
	_lamp(c, c.cx + s2 * w, y + hv - 8, z1 + 6, lit, 2)
	if lit and PoiBody.marked(spec, "tended"):
		_garland(c, Vector3(c.cx - w, y + hv - 1, z1 + 1), Vector3(c.cx + w, y + hv - 1, z1 + 1), 3)
	if not lit:
		_web(c, c.cx - w + 1, y + hv - 1, z0 + 1, 1)
	Kit.knots(c, Vector3(c.cx - w, y + 9, z1 + 1), Vector3(c.cx - w, y + 9, z0 + 1), ["canvas", "accent", "web", "cloth"], 6 + (2 if PoiBody.did(spec, "pray") else 0))
	c.courses("stone", c.cx - 5, c.gy, z1 + 3, c.cx + 5, c.gy + 6, z1 + 6)
	c.fill("stone", c.cx - 6, c.gy + 7, z1 + 2, c.cx + 6, c.gy + 7, z1 + 7)
	return c.gy + 8


static func _niche(c: PoiCanvas, spec: Dictionary, p: Dictionary, lit: bool) -> int:
	var hv := 24 + 6 * int(p["big"])
	var z0 := c.cz - 11
	c.courses("stone", c.cx - 11, c.gy, z0 - 3, c.cx + 11, c.gy + 1, c.cz + 7)
	for t in hv:
		var w := 9 - t * 2 / hv
		if (t % 3) == 0:
			c.courses("stone", c.cx - w, c.gy + 2 + t, z0 + t / 14, c.cx + w, c.gy + 4 + t, c.cz + 1 - t / 14)
	var y := c.gy + 9
	for t in 14:                                                             # the niche, round-headed
		var w2 := 5 if t < 9 else int(sqrt(maxf(28.0 - pow(float(t - 9), 2.0), 0.0)))
		c.clear(c.cx - w2, y + t, c.cz - 6, c.cx + w2, y + t, c.cz + 3)
		c.fill("wall", c.cx - w2, y + t, c.cz - 7, c.cx + w2, y + t, c.cz - 7)
	for t in 16:                                                             # its arch in other stone
		var w3 := 6 if t < 10 else int(sqrt(maxf(40.0 - pow(float(t - 9), 2.0), 0.0)))
		for s: int in [-1, 1]:
			c.fill("stone2", c.cx + s * w3, y + t, c.cz - 1, c.cx + s * w3, y + t, c.cz + 2)
	c.fill("stone2", c.cx - 1, y + 15, c.cz - 1, c.cx + 1, y + 17, c.cz + 2)
	c.fill("stone2", c.cx - 7, y - 1, c.cz - 4, c.cx + 7, y - 1, c.cz + 3)
	_saint(c, c.cx, c.cz - 4, y, 11, lit, false)
	# A hood of slabs, stepping in, and what crowns it.
	var top := c.gy + 2 + hv
	for t in 7:
		c.fill("roof" if Kit.u(spec, 13) < 0.5 else "stone", c.cx - 11 + t * 3 / 2, top + t, z0 - 1 + t / 3, c.cx + 11 - t * 3 / 2, top + t, c.cz + 4 - t / 3)
	c.fill("metal", c.cx, top + 7, c.cz - 4, c.cx, top + 14, c.cz - 4)
	c.fill("gleam", c.cx - 1, top + 10, c.cz - 4, c.cx + 1, top + 12, c.cz - 4)
	c.add_struct(c.cx - 11, z0 - 2, c.cx + 11, c.cz + 4, c.gy, top + 9, 0.6)
	# Two low walls curving forward, their caps worn to seats; the ribbons' line runs over one.
	for s: int in [-1, 1]:
		for q in (13 if int(p["quarter"]) == 0 and float(s) == float(p["side"]) else 5):          # on the star stone's side they are short
			var a := 0.12 * float(q)
			var i := c.cx + s * (9 + int(sin(a) * 14.0))
			var k := c.cz - 6 + int((1.0 - cos(a)) * 17.0)
			var hh := 7 - int(c.h(q / 3, s, 7) * (2.0 + 4.0 * float(spec["wear"])))
			c.fill_id(c.shade("stone", q / 2, s, 1), i - 1, c.gy, k - 1, i + 2, c.gy + hh / 2, k + 2)
			c.fill_id(c.shade("stone", q / 2, s, 2), i - 1, c.gy + hh / 2 + 1, k - 1, i + 2, c.gy + hh, k + 2)
	var sd := int(p["side"])
	c.fill("metal", c.cx + sd * 9, c.gy + 24, c.cz, c.cx + sd * 13, c.gy + 24, c.cz)
	_lamp(c, c.cx + sd * 13, c.gy + 16, c.cz, lit, 2)
	Kit.knots(c, Vector3(c.cx - sd * 8, c.gy + 20, c.cz + 2), Vector3(c.cx - sd * 19, c.gy + 13, c.cz + 1), ["canvas", "accent", "web", "cloth"], 5 + (3 if PoiBody.did(spec, "pray") else 0))
	c.fill("timber", c.cx - sd * 19, c.gy - 2, c.cz + 1, c.cx - sd * 19, c.gy + 14, c.cz + 1)
	if lit and PoiBody.marked(spec, "tended"):
		_garland(c, Vector3(c.cx - 8, top - 1, c.cz + 3), Vector3(c.cx + 8, top - 1, c.cz + 3), 3)
	if not lit:
		_web(c, c.cx - 5, y + 9, c.cz - 5, 1)
	c.courses("stone", c.cx - 6, c.gy + 2, c.cz + 3, c.cx + 6, c.gy + 5, c.cz + 6)
	return c.gy + 6


static func _tree(c: PoiCanvas, spec: Dictionary, p: Dictionary, lit: bool) -> int:
	var s := float(p["side"])
	var ends := Kit.thorn(c, spec, Vector2(-s * 0.4, -2.5), 5.7 + 1.1 * float(p["big"]), Vector2(s * 0.35, -0.4), "leaf", false)
	Kit.ribbons(c, ends, ["canvas", "cloth", "accent", "web"], 12 + (4 if PoiBody.did(spec, "pray") else 0))
	var y := c.gy + 9
	var z0 := c.cz - 9
	var z1 := c.cz - 1
	for q: int in [-6, 5]:                                                    # its legs, set in stones
		c.fill("timber", c.cx + q, c.gy - 2, z1 - 2, c.cx + q + 1, y, z1 - 1)
		c.fill("stone", c.cx + q - 1, c.gy, z1 - 3, c.cx + q + 2, c.gy + 1, z1)
	c.fill("timber", c.cx - 7, y, z0, c.cx + 7, y, z1 + 1)
	c.bands("plank", c.cx - 6, y + 1, z0, c.cx + 6, y + 13, z0 + 1, 3)
	for e: int in [-1, 1]:
		c.bands("plank", c.cx + e * 6, y + 1, z0, c.cx + e * 6, y + 13, z1, 3)
		c.fill("door", c.cx + e * 6, y + 1, z1 + 1, c.cx + e * 9, y + 12, z1 + 1)               # its shutters, open
	c.clear(c.cx - 5, y + 1, z0 + 2, c.cx + 5, y + 13, z1 + 1)
	c.fill("wall", c.cx - 5, y + 1, z0 + 2, c.cx + 5, y + 13, z0 + 2)
	_saint(c, c.cx, z0 + 5, y + 1, 11, lit, not lit)
	var roof: Object = PoiSetpieceGrammar._symbols()
	var top: int = roof.call(&"roof", c, c.cx - 7, z0, c.cx + 7, z1 + 2, y + 14, "gable")
	c.add_struct(c.cx - 9, z0 - 1, c.cx + 9, z1 + 3, c.gy, top, 0.5)
	# The lamp on a crook beside it.
	var i := c.cx + int(s) * 14
	c.fill("timber", i, c.gy - 3, c.cz + 1, i, c.gy + 21, c.cz + 1)
	c.beam("timber", Vector3(i, c.gy + 21, c.cz + 1), Vector3(i - int(s) * 4, c.gy + 23, c.cz + 1), 1)
	_lamp(c, i - int(s) * 4, c.gy + 15, c.cz + 1, lit, 3)
	if lit and PoiBody.marked(spec, "tended"):
		_garland(c, Vector3(c.cx - 8, y + 13, z1 + 2), Vector3(c.cx + 8, y + 13, z1 + 2), 3)
	if not lit:
		_web(c, c.cx - 5, y + 11, z0 + 3, 1)
	# A flat stone on two others.
	c.fill("stone", c.cx - 5, c.gy, c.cz + 4, c.cx - 3, c.gy + 3, c.cz + 7)
	c.fill("stone2", c.cx + 3, c.gy, c.cz + 4, c.cx + 5, c.gy + 3, c.cz + 7)
	c.fill("stone", c.cx - 7, c.gy + 4, c.cz + 3, c.cx + 7, c.gy + 4, c.cz + 8)
	return c.gy + 5


static func _cross(c: PoiCanvas, spec: Dictionary, p: Dictionary, lit: bool) -> int:
	var big: int = p["big"]
	var k := c.cz - 6
	for t in 3 + big:                                                          # round steps, a voxel each
		Kit.disc(c, c.shade("stone2" if t % 2 == 0 else "stone", t, 3), c.cx, k, 14.0 + 2.0 * float(big) - 2.0 * float(t), c.gy + t, c.gy + t)
	var y := c.gy + 3 + big
	var hv := 24 + 6 * big
	for t in hv:
		var w := 4 if t < hv / 3 else 3
		c.fill_id(c.shade("stone", t / 5, 8), c.cx - w, y + t, k - 2, c.cx + w, y + t, k + 2)
		if t % 5 == 2:                                                            # its knotwork, cut in
			c.fill("stone2", c.cx - w + 1, y + t, k + 2, c.cx + w - 1, y + t + 1, k + 2)
	var hy := y + hv + 3
	var broken := Kit.fallen(spec)
	for dy in range(-9, 10):
		for dx in range(-9, 10):
			var d := sqrt(float(dx * dx + dy * dy))
			if (d < 7.6 and d > 5.2) or (absi(dx) < 3 and absi(dy) < 10) or (absi(dy) < 3 and absi(dx) < 10):
				if broken and dx * int(p["side"]) > 0 and dy > -3:                       # one arm has come down
					continue
				c.fill_id(c.shade("stone", dx / 4, dy / 4), c.cx + dx, hy + dy, k - 1, c.cx + dx, hy + dy, k + 1)
	c.fill("gleam" if lit else "rust", c.cx - 1, hy - 1, k + 2, c.cx + 1, hy + 1, k + 2)
	if broken:
		c.fill("stone", c.cx + int(p["side"]) * 9, c.gy, k + 13, c.cx + int(p["side"]) * 15, c.gy + 2, k + 17)
	# He stands before it under a hood of two slabs.
	c.courses("stone", c.cx - 5, c.gy, c.cz - 2, c.cx + 5, c.gy + 7, c.cz + 3)
	_saint(c, c.cx, c.cz, c.gy + 8, 10, lit, not lit)
	for s: int in [-1, 1]:
		c.fill("stone", c.cx + s * 5, c.gy + 8, c.cz - 2, c.cx + s * 5, c.gy + 19, c.cz + 2)
	for t in 4:
		c.fill("stone2", c.cx - 7 + t * 2, c.gy + 20 + t, c.cz - 3, c.cx + 7 - t * 2, c.gy + 20 + t, c.cz + 3)
	c.fill("timber", c.cx - int(p["side"]) * 12, c.gy - 2, c.cz + 2, c.cx - int(p["side"]) * 12, c.gy + 20, c.cz + 2)
	c.fill("timber", c.cx - int(p["side"]) * 12, c.gy + 20, c.cz + 2, c.cx - int(p["side"]) * 9, c.gy + 20, c.cz + 2)
	_lamp(c, c.cx - int(p["side"]) * 9, c.gy + 13, c.cz + 2, lit, 2)
	if lit and PoiBody.marked(spec, "tended"):
		_garland(c, Vector3(c.cx - 7, c.gy + 19, c.cz + 4), Vector3(c.cx + 7, c.gy + 19, c.cz + 4), 3)
	Kit.knots(c, Vector3(c.cx - int(p["side"]) * 12, c.gy + 17, c.cz + 2), Vector3(c.cx - int(p["side"]) * 3, c.gy + 15, k + 3), ["canvas", "accent", "web", "cloth"], 4 + (3 if PoiBody.did(spec, "pray") else 0))
	c.courses("stone", c.cx - 6, c.gy, c.cz + 3, c.cx + 6, c.gy + 4, c.cz + 7)
	return c.gy + 5


static func _rock(c: PoiCanvas, spec: Dictionary, p: Dictionary, lit: bool) -> int:
	var big: int = p["big"]
	var tall := 2.6 + 0.7 * float(big)
	var wide := 1.5 + 0.35 * float(big)
	var skew := float(p["side"]) * 0.5
	Kit.heap(c, spec, Vector2(3.6, 3.6),
		func(x: float, z: float) -> float:
			var b := Kit.block(c.seed_v + 15, x, z, 0.85)
			var d := Vector2((b.x - skew * 0.4) / wide, (b.y + 1.5) / 1.45).length()
			return Kit.NONE if d > 1.0 or z > 0.1 else tall * sqrt(1.0 - d * d * 0.85) * (0.75 + 0.35 * b.z),
		func(i: int, k: int, y: int) -> String: return "ground" if y > c.vy(tall * 0.62) else ("moss" if c.h(i / 3, k / 3, 5) < 0.4 else "stone"), "stone")
	var k := c.cz + 1
	while k > c.cz - 12 and c.vol.get_voxel(c.cx, c.gy + 10, k) == 0:
		k -= 1
	c.courses("stone", c.cx - 6, c.gy, k - 5, c.cx + 6, c.gy + 6, k + 1)
	for t in 13:
		var w := 5 if t < 8 else 12 - t
		c.fill("stone2", c.cx - w - 1, c.gy + 7 + t, k - 6, c.cx + w + 1, c.gy + 7 + t, k + 1)
		c.clear(c.cx - w, c.gy + 7 + t, k - 5, c.cx + w, c.gy + 7 + t, k + 2)
		c.fill("wall", c.cx - w, c.gy + 7 + t, k - 6, c.cx + w, c.gy + 7 + t, k - 6)
	_saint(c, c.cx, k - 2, c.gy + 7, 10, lit, not lit)
	if not lit:
		_web(c, c.cx - 5, c.gy + 15, k - 1, 1)
	if big > 0 and String(c.traits.get("family", "")) not in ["arid", "hot"]:
		var ends := Kit.thorn(c, spec, Vector2(skew, -1.9), 2.4 + 0.5 * float(big), Vector2(-skew, 0.1))
		Kit.ribbons(c, ends, ["canvas", "accent", "web"], 5 + (4 if PoiBody.did(spec, "pray") else 0))
	var i := c.cx + int(p["side"]) * 12
	c.fill("timber", i, c.gy - 2, c.cz + 2, i, c.gy + 19, c.cz + 2)
	c.fill("timber", i, c.gy + 19, c.cz + 2, i - int(p["side"]) * 3, c.gy + 19, c.cz + 2)
	_lamp(c, i - int(p["side"]) * 3, c.gy + 12, c.cz + 2, lit, 2)
	Kit.knots(c, Vector3(i, c.gy + 13, c.cz + 2), Vector3(c.cx + int(p["side"]) * 7, c.gy + 10, k), ["canvas", "cloth", "web"], 3 + (3 if PoiBody.did(spec, "pray") else 0))
	if lit and PoiBody.marked(spec, "tended"):
		_garland(c, Vector3(c.cx - 7, c.gy + 18, k + 2), Vector3(c.cx + 7, c.gy + 18, k + 2), 3)
	c.courses("stone2", c.cx - 6, c.gy, k + 2, c.cx + 6, c.gy + 4, c.cz + 7)
	return c.gy + 5


## The one thing by which people know this shrine from the next.
static func _own(c: PoiCanvas, spec: Dictionary, p: Dictionary, lit: bool) -> void:
	var side: float = p["side"]
	var i := c.vi(side * 2.9)
	var k := c.vk(2.2 if int(p["quarter"]) == 0 else 0.2)
	if p["form"] == "niche" and int(p["quarter"]) != 0:
		i = c.vi(side * 3.3)
	var y := c.gy
	match int(Kit.u(spec, 155) * 9.0):
		0:                                                                           # storks have built on it
			var kk := c.cz - (6 if p["form"] != "rock" else 10)
			Kit.nest(c, c.cx, c.vol.get_column_top(c.cx, kk) + 1, kk, 5.0)
		1:                                                                           # a pair of boots, and flowers have come up in them
			for q in 2:
				c.fill("hide", i + q * 4, y, k, i + 1 + q * 4, y, k + 3)
				c.fill("hide", i + q * 4, y + 1, k, i + 1 + q * 4, y + 3, k + 1)
				c.fill("tuft", i + q * 4, y + 4, k, i + q * 4, y + 6, k)
				c.fill("bloom", i + q * 4, y + 7, k, i + 1 + q * 4, y + 7, k + 1)
		2:                                                                           # his hound, in stone, lies watching the road
			c.fill("stone", i - 3, y - 1, k - 6, i + 3, y + 1, k + 5)
			c.fill("stone2", i - 1, y + 2, k - 5, i + 2, y + 5, k + 1)
			c.fill("stone2", i - 1, y + 2, k + 2, i - 1, y + 3, k + 5)
			c.fill("stone2", i + 2, y + 2, k + 2, i + 2, y + 3, k + 5)
			c.fill("stone2", i - 1, y + 5, k, i + 2, y + 8, k + 3)
			c.fill("stone2", i, y + 5, k + 4, i + 1, y + 6, k + 5)
			c.fill("stone2", i - 1, y + 9, k, i - 1, y + 9, k + 1)
			c.fill("stone2", i + 2, y + 9, k, i + 2, y + 9, k + 1)
		3:                                                                           # the wheel of the cart he is said to have held up
			for dy in range(-8, 9):
				for dx in range(-8, 9):
					var d := sqrt(float(dx * dx + dy * dy))
					if (d > 6.2 and d < 8.4) or d < 2.0 or (d < 7.0 and (absi(dx) < 1 or absi(dy) < 1 or absi(dx) == absi(dy))):
						c.fill("timber" if d < 7.4 else "metal", i + dx, y + 8 + dy, k, i + dx, y + 8 + dy, k + 1)
			c.fill("timber", i, y - 2, k - 1, i, y + 9, k - 1)
		4:                                                                           # a blade a soldier left in the stone, wound with briar
			c.blob("stone", Vector3(i, y + 1, k), Vector3(5, 4, 4), 0.2)
			Kit.blade(c, i, c.vol.get_column_top(i, k) + 1, k)
			Kit.fleck(c, "tuft", Vector2(float(i - c.cx) * S - 0.6, float(k - c.cz) * S - 0.5), Vector2(float(i - c.cx) * S + 0.6, float(k - c.cz) * S + 0.5), 0.2, 0.3)
		5:                                                                           # a hill of old wax, a hundred candles deep
			c.cone("bone", i, k, y - 1, 5, 6.0, 2.5)
			for q in 16:
				var a := TAU * c.h(q, 61)
				var ci := i + int(cos(a) * 5.0 * c.h(q, 63))
				var ck := k + int(sin(a) * 5.0 * c.h(q, 63))
				Kit.candle(c, ci, ck, c.vol.get_column_top(ci, ck) + 1, 1 + q % 3, lit and q % 3 == 0)
		6:                                                                           # a shrine just like it, for mice
			c.fill("stone", i - 3, y - 1, k - 3, i + 3, y + 1, k + 3)
			for e: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
				c.fill("timber", i + e.x, y + 2, k + e.y, i + e.x, y + 6, k + e.y)
			c.fill("cloth", i, y + 2, k - 1, i, y + 4, k - 1)
			c.fill("lamp" if lit else "char", i, y + 2, k + 1, i, y + 2, k + 1)
			for t in 4:
				c.fill("roof", i - 3 + t, y + 7 + t, k - 3, i + 3 - t, y + 7 + t, k + 3)
		7:                                                                           # crutches, hung up by those who walked home
			c.fill("timber", i - 7, y - 2, k, i - 7, y + 14, k)
			c.fill("timber", i + 7, y - 2, k, i + 7, y + 14, k)
			c.fill("timber", i - 7, y + 13, k, i + 7, y + 13, k)
			for q in 4:
				var x := i - 5 + q * 3
				c.fill("deadwood", x, y + 3 + q % 2, k + 1, x, y + 14, k + 1)
				c.fill("deadwood", x - 1, y + 11, k + 1, x + 1, y + 11, k + 1)
		_:                                                                           # a pilgrim who came this far, and sat down
			c.fill("stone", i - 3, y - 1, k - 4, i + 3, y + 6, k - 3)
			Kit.bones(c, i, y, k - 1, "hide")
			c.fill("timber", i + 4, y - 1, k - 2, i + 4, y + 13, k - 2)


static func _garland(c: PoiCanvas, a: Vector3, b: Vector3, sag: int) -> void:
	for q in 33:
		var t := float(q) / 32.0
		var o := a.lerp(b, t)
		var y := int(o.y - sin(fposmod(t * 2.0, 1.0) * PI) * float(sag))
		c.fill("tuft" if q % 3 > 0 else "bloom", int(o.x), y, int(o.z), int(o.x), y + 1, int(o.z))


static func _web(c: PoiCanvas, i: int, y: int, k: int, dir: int) -> void:
	for t in 6:
		for w in 6 - t:
			if (t + w) % 2 == 0 or t == 0 or w == 0:
				c.fill("web", i + dir * w, y - t, k, i + dir * w, y - t, k)


## What travellers have left: a bowl of coppers, candles, flowers, a heel of bread. `y`: the first free layer on the altar.
static func _gifts(c: PoiCanvas, spec: Dictionary, p: Dictionary, lit: bool, y: int) -> void:
	var k := c.cz + 5 if p["form"] != "tree" else c.cz + 6
	var gave := PoiBody.did(spec, "offer")
	var fresh := lit and PoiBody.marked(spec, "tended")
	c.fill("stone2", c.cx - 1, y, k - 1, c.cx + 1, y, k + 1)                      # the bowl
	c.fill("small", c.cx, y + (1 if gave else 0), k, c.cx, y + (1 if gave else 0), k)
	if gave:
		c.fill("small", c.cx - 1, y + 1, k, c.cx + 1, y + 1, k + 1)
		c.fill("gleam", c.cx, y + 2, k, c.cx, y + 2, k)
	var at: Array[Vector2i] = [Vector2i(-4, 0), Vector2i(4, 1), Vector2i(-3, 1), Vector2i(3, -1), Vector2i(-5, 1)]
	for q in (5 if fresh or gave else (3 if lit else 2)):
		Kit.candle(c, c.cx + at[q].x, k + at[q].y, y, 1 + int(c.h(q, 7) * 3.0) + (1 if q == 4 else 0), lit and (fresh or gave or q == 0))
	if fresh or lit:
		for q in (9 if fresh else 3):                                         # flowers laid at its foot
			var i := c.cx + (6 + int(c.h(q, 15) * 4.0)) * (1 if q % 2 == 0 else -1)
			var kk := k + 4 + int(c.h(q, 17) * 2.0)
			Green.small(c, "flower", float(i - c.cx) * PoiCanvas.S, float(kk - c.cz) * PoiCanvas.S, 0.8 + 0.3 * c.h(q, 18), 0.0, q % 2)


## The star stone: a leaning slab bored with holes, a figure of the sky; chalk joins them when it has been read.
static func _star_stone(c: PoiCanvas, spec: Dictionary, side: float) -> void:
	var i := c.vi(side * 2.55)
	var k := c.vk(0.55)
	for t in 13:
		var w := 5 if t < 11 else 5 - (t - 10)
		c.fill_id(c.shade("stone", t / 3, 5, 5), i - w, c.gy + t - 1, k - t / 4 - 1, i + w, c.gy + t - 1, k - t / 4 + 1)
	var st: Array = STARS[int(Kit.u(spec, 16) * float(STARS.size()) * 0.999)]
	if PoiBody.did(spec, "stars"):
		for q in st.size() - 1:
			var a: Vector2i = st[q]
			var b: Vector2i = st[q + 1]
			for t in 9:
				var o := Vector2(a).lerp(Vector2(b), float(t) / 8.0).round()
				c.fill("chalk", i + int(o.x), c.gy + int(o.y), k - (int(o.y) + 1) / 4 + 1, i + int(o.x), c.gy + int(o.y), k - (int(o.y) + 1) / 4 + 1)
	for o: Vector2i in st:
		c.fill("gleam" if kept(spec) else "dark", i + o.x, c.gy + o.y, k - (o.y + 1) / 4 + 1, i + o.x, c.gy + o.y, k - (o.y + 1) / 4 + 1)
	c.hook("act:stars", Vector3(side * 2.4, 0.0, 1.35), PI)
