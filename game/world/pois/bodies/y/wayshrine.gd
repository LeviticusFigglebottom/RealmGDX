extends RefCounted
## The wayside shrine: a small roofed house for the saint of the road, with a lamp somebody keeps lit. He carries a staff and a lantern.
##   plan    house: four posts on a stepped plinth under the people's own roof, a painted back wall, the lamp hung out before it
##           niche: a tapering pillar of masonry with an arched niche, a stone hood, low walls to sit on curving out from it
##           tree:  a boarded box roofed and pegged to an old tree, ribbons in its boughs, the lamp hung from one of them
##   land    the people's roof, stone and timber; the saint's robe is their banner's colour
##   card    offer: more coppers in the bowl, a new candle burning; pray: a fresh ribbon on the line, the kneeling stone brushed clean
##           stars: the holes in the star stone beside it joined with chalk into their figure
##   marks   tended: a garland and flowers, all candles lit; neglected (a poor land, nobody's offering): the lamp out, webs, weeds, moss,
##           and nobody kneels there

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const S := PoiCanvas.S
const STARS := [[Vector2i(-3, 3), Vector2i(-1, 5), Vector2i(1, 4), Vector2i(3, 6), Vector2i(2, 9)], [Vector2i(-3, 8), Vector2i(-1, 6), Vector2i(0, 3), Vector2i(2, 5), Vector2i(3, 9)],
	[Vector2i(-2, 3), Vector2i(-3, 6), Vector2i(0, 8), Vector2i(3, 6), Vector2i(2, 3)]]


static func plan(spec: Dictionary) -> Dictionary:
	return {"form": ["house", "niche", "tree"][int(Kit.u(spec, 143) * 2.999)], "side": 1.0 if Kit.u(spec, 3) < 0.5 else -1.0,
		"roof": ["gable", "hip", "cone"][int(Kit.u(spec, 4) * 2.999)]}


static func kept(spec: Dictionary) -> bool:
	return PoiBody.marked(spec, "tended") or PoiBody.did(spec, "offer") or float((spec["facts"] as Dictionary).get("prosperity", 1.0)) >= 0.35


static func _roles(c: PoiCanvas) -> void:
	Kit.role(c, "tuft", "tuft")
	Kit.role(c, "face", "gill", "fungal_forest")
	Kit.role(c, "copper", "terracotta")
	Kit.role(c, "chalk", "chalkrock", "chalk_downs")
	Kit.role(c, "bloom", "bloom", "jungle")
	Kit.role(c, "litter", "leafdrift", "witchwood")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	_roles(c)
	var p := plan(spec)
	var side: float = p["side"]
	var lit := kept(spec)
	_floor(c, spec, p)
	var altar := 0                                                       # its top layer
	match String(p["form"]):
		"house": altar = _house(c, spec, p, lit)
		"niche": altar = _niche(c, spec, p, lit)
		"tree": altar = _tree(c, spec, p, lit)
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
	for q in (6 if lit else 22):                                          # weeds round its foot, more when nobody comes
		var a := TAU * Kit.u(spec, 60 + q)
		var r := 1.7 + 1.7 * Kit.u(spec, 90 + q)
		var at := Vector2(cos(a), sin(a)) * r
		if at.y < 0.9 or absf(at.x) > 1.7:
			Kit.tuft(c, spec, at.x, at.y, "tuft", 3 if lit else 6)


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
			c.fill("stone", i, c.gy - 1, k, i + 1 + q % 2, c.gy + int(c.h(q, 9) * 2.0), k + 1)


static func _lamp(c: PoiCanvas, i: int, y: int, k: int, lit: bool, hang := 0) -> void:
	if hang > 0:
		c.fill("iron", i, y + 5, k, i, y + 5 + hang, k)
	c.fill("iron", i - 1, y, k - 1, i + 1, y, k + 1)
	for s: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		c.fill("iron", i + s.x, y + 1, k + s.y, i + s.x, y + 3, k + s.y)
	c.fill("lamp" if lit else "char", i, y + 1, k, i, y + 2, k)
	if lit:
		for e: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			c.fill("lamp", i + e.x, y + 1, k + e.y, i + e.x, y + 3, k + e.y)
		c.light(c.at_m(i, y + 2, k + 2), Color("#ffb868"), 1.7, 8.0)
	c.fill("iron", i - 1, y + 4, k - 1, i + 1, y + 4, k + 1)
	c.fill("iron", i, y + 5, k, i, y + 5, k)


## The saint of the road, with his staff and his own small lantern.
static func _saint(c: PoiCanvas, i: int, k: int, y: int, hv: int, lit: bool, old: bool) -> void:
	Kit.saint(c, i, k, y, hv, "bone" if not old else "deadwood", "face" if not old else "stone", "cloth" if not old else "deadwood")
	c.fill("timber", i + hv / 5 + 1, y, k + 1, i + hv / 5 + 1, y + hv, k + 1)
	c.fill("gold" if lit else "rust", i + hv / 5 + 1, y + hv * 2 / 3, k + 2, i + hv / 5 + 1, y + hv * 2 / 3 + 1, k + 2)


static func _house(c: PoiCanvas, spec: Dictionary, p: Dictionary, lit: bool) -> int:
	var w := 9
	var z0 := c.cz - 14
	var z1 := c.cz + 2
	c.courses("stone", c.cx - w - 4, c.gy, z0 - 3, c.cx + w + 4, c.gy + 1, z1 + 5)
	c.courses("stone", c.cx - w - 1, c.gy + 2, z0 - 1, c.cx + w + 1, c.gy + 3, z1 + 1)
	var y := c.gy + 4
	var hv := 17 + int(Kit.u(spec, 11) * 5.0)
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
	Kit.disc(c, c.shade("gold", 1), c.cx, 0, 0.0, 0, 0)
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			if dx * dx + dy * dy <= 17:
				c.fill("gold", c.cx + dx, y + hv - 6 + dy, z0 + 1, c.cx + dx, y + hv - 6 + dy, z0 + 1)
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
	var hv := 24 + int(Kit.u(spec, 12) * 5.0)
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
	c.fill("iron", c.cx, top + 7, c.cz - 4, c.cx, top + 14, c.cz - 4)
	c.fill("gold", c.cx - 1, top + 10, c.cz - 4, c.cx + 1, top + 12, c.cz - 4)
	c.add_struct(c.cx - 11, z0 - 2, c.cx + 11, c.cz + 4, c.gy, top + 9, 0.6)
	# Two low walls curving forward, their caps worn to seats; the ribbons' line runs over one.
	for s: int in [-1, 1]:
		for q in 13:
			var a := 0.12 * float(q)
			var i := c.cx + s * (9 + int(sin(a) * 14.0))
			var k := c.cz - 6 + int((1.0 - cos(a)) * 17.0)
			var hh := 7 - int(c.h(q / 3, s, 7) * (2.0 + 4.0 * float(spec["wear"])))
			c.fill_id(c.shade("stone", q / 2, s, 1), i - 1, c.gy, k - 1, i + 2, c.gy + hh / 2, k + 2)
			c.fill_id(c.shade("stone", q / 2, s, 2), i - 1, c.gy + hh / 2 + 1, k - 1, i + 2, c.gy + hh, k + 2)
	var sd := int(p["side"])
	c.fill("iron", c.cx + sd * 9, c.gy + 24, c.cz, c.cx + sd * 13, c.gy + 24, c.cz)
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
	var ends := Kit.thorn(c, spec, Vector2(-s * 0.4, -2.5), 6.6 + 0.8 * Kit.u(spec, 14), Vector2(s * 0.35, -0.4), "leaf", false)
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
	c.fill("copper", c.cx, y + (1 if gave else 0), k, c.cx, y + (1 if gave else 0), k)
	if gave:
		c.fill("copper", c.cx - 1, y + 1, k, c.cx + 1, y + 1, k + 1)
		c.fill("gold", c.cx, y + 2, k, c.cx, y + 2, k)
	var at: Array[Vector2i] = [Vector2i(-4, 0), Vector2i(4, 1), Vector2i(-3, 1), Vector2i(3, -1), Vector2i(-5, 1)]
	for q in (5 if fresh or gave else (3 if lit else 2)):
		Kit.candle(c, c.cx + at[q].x, k + at[q].y, y, 1 + int(c.h(q, 7) * 3.0) + (1 if q == 4 else 0), lit and (fresh or gave or q == 0))
	if fresh or lit:
		for q in (9 if fresh else 3):                                         # flowers laid at its foot
			var i := c.cx + (6 + int(c.h(q, 15) * 4.0)) * (1 if q % 2 == 0 else -1)
			var kk := k + 4 + int(c.h(q, 17) * 2.0)
			c.fill("tuft", i, c.gy, kk, i, c.gy + 1, kk)
			c.fill("bloom" if q % 2 == 0 else "accent", i, c.gy + 2, kk, i, c.gy + 2, kk)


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
		c.fill("gold" if kept(spec) else "dark", i + o.x, c.gy + o.y, k - (o.y + 1) / 4 + 1, i + o.x, c.gy + o.y, k - (o.y + 1) / 4 + 1)
	c.hook("act:stars", Vector3(side * 2.4, 0.0, 1.35), PI)
