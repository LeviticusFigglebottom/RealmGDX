class_name SiteGreat
extends RefCounted
## The great things of a composed place, and floors that are not one level: what a room is told by from its door (SiteShapes lays them; SiteComposer
## writes them). Each stands in the middle, in the height, or along one whole wall. y from the ground where it stands.
##   ["dais", x, z, rx, rz, levels, group]        ground raised in rings a body walks up, a quarter of a metre each
##   ["sunk", x, z, rx, rz, levels, group]        the same downward; `group` lies on the bottom ("" the room's own floor)
##   ["aisles", x0, z0, x1, z1]                   a strip of floor one step higher
##   ["doorstone", x, z, side, long]              the slab that shut the mound, thrown down over broken stone
##   ["bier_hung", x, z, y]                       a king's bier on four chains, hung in the height of a shaft
##   ["lamptree", x, z, tall]                     a stem of brass, three rings of arms, a lamp on each
##   ["sawbench", x, z, side, wide]               a tree trunk on its bench, a coffin half cut out of it, the frame saw standing in the cut
##   ["coffin_hung", x, z, y]                     a finished coffin on a tackle from the roof
##   ["ashring", x, z, r]                         a round hearth of set stones, embers under ash
##   ["banquet", x, z, side, long]                a table laid for the dead, who sit at it
##   ["range", x, z, side, wide]                  a kitchen's hearth: breast, hood, a cauldron on its crane
##   ["toybier", x, z, side]                      a child's boat for a bier, a horse on wheels before it
##   ["arch", x, z, side]                         two grave stones and a lintel over a stair, a sledge with its rope beside it
##   ["spilled", x, z, side]                      the sledge that ran away down the stair, its coffin burst
##   ["windmast", x, z, tall]                     a mast in a cairn, arms and strips of cloth all blown one way
##   ["bonewall", x, z, side, wide, tall]         skulls and long bones built up like a wall, a lamp in its middle
##   ["coffer", x, z, side]                       a stone chest as long as a man, its lid pushed off, gold run out over the edge
##   ["heap", x, z, r, group]                     what lies in a heap, piece by piece: gold, bone, or stone

const RING := 8


static func lay(h: SiteShapes.Hand, q: Array) -> void:
	match String(q[0]):
		"dais": _dais(h, int(q[3]), int(q[4]), int(q[5]), StringName(String(q[6])))
		"sunk": _sunk(h, int(q[3]), int(q[4]), int(q[5]), String(q[6]))
		"aisles":
			for x in range(int(q[1]), int(q[3])):
				for z in range(int(q[2]), int(q[4])):
					if bool(h.b.inside(h.rm, x, z)):
						_ground(h, x, z, 4, &"")
			h.rm["relief"] = true
		"doorstone": _doorstone(h, int(q[4]))
		"bier_hung": _bier_hung(h, int(q[3]))
		"lamptree": _lamptree(h, int(q[3]))
		"sawbench": _sawbench(h, int(q[4]))
		"coffin_hung": _coffin_hung(h, int(q[3]))
		"ashring": _ashring(h, int(q[3]))
		"banquet": _banquet(h, int(q[4]))
		"range": _range(h, int(q[4]))
		"toybier": _toybier(h)
		"arch": _arch(h)
		"spilled": _spilled(h)
		"windmast": _windmast(h, int(q[3]))
		"bonewall": _bonewall(h, int(q[4]), int(q[5]))
		"coffer": _coffer(h)
		"heap": _heap(h, int(q[3]), StringName(String(q[4])))


static func _n(a: float, b: float, c: float) -> float:
	return VoxelVolume.hash3(int(a), int(b), int(c))


# ------------------------------------------------------------------ ground

## One column of ground raised to `up` over the room's floor: the riser in cut stone, the room's own floor on top of it.
static func _ground(h: SiteShapes.Hand, x: int, z: int, up: int, g: StringName) -> void:
	var fy := int(h.rm.fy)
	if not bool(h.b.air(x, fy, z)) or not bool(h.b.solid(x, fy - 1, z)):
		return
	for y in up - 1:
		h.b.put(x, fy + y, z, &"sashlar")
	if g == &"":
		h.b.put_id(x, fy + up - 1, z, int(h.b.floor_id(x, z, fy + up)))
	else:
		h.b.put(x, fy + up - 1, z, g)


static func _dais(h: SiteShapes.Hand, rx: int, rz: int, levels: int, g: StringName) -> void:
	for dx in range(-rx, rx + 1):
		for dz in range(-rz, rz + 1):
			var k := sqrt(pow(dx / float(rx), 2.0) + pow(dz / float(rz), 2.0))
			if k <= 1.0:
				var lv := mini(levels, int((1.0 - k) * minf(rx, rz) / RING) + 1)
				_ground(h, h.x + dx, h.z + dz, lv * 4, g)
	h.rm["relief"] = true


static func _sunk(h: SiteShapes.Hand, rx: int, rz: int, levels: int, g: String) -> void:
	for dx in range(-rx, rx + 1):
		for dz in range(-rz, rz + 1):
			var k := sqrt(pow(dx / float(rx), 2.0) + pow(dz / float(rz), 2.0))
			var x := h.x + dx
			var z := h.z + dz
			if k > 1.0 or not bool(h.b.air(x, h.rm.fy, z)) or not bool(h.b.solid(x, int(h.rm.fy) - 1, z)):
				continue
			var in_by := int((1.0 - k) * minf(rx, rz))
			var lv := mini(levels, in_by / RING + 1)
			var y0 := int(h.rm.fy) - lv * 4
			if y0 < 3:
				continue
			h.b.carve(Vector3i(x, y0, z), Vector3i(x + 1, int(h.rm.fy), z + 1))
			if lv == levels and g != "":
				h.b.put(x, y0 - 1, z, StringName(g))
			elif in_by % RING == 0 and lv < levels:
				h.b.put(x, y0 - 1, z, &"sashlar")
			else:
				h.b.put_id(x, y0 - 1, z, int(h.b.floor_id(x, z, y0)))
	h.rm["relief"] = true


# ------------------------------------------------------------------ the barrow's

static func _doorstone(h: SiteShapes.Hand, long: int) -> void:
	for v in range(-long / 2, long / 2 + 1):                   # leaning: its foot on the ground, its head on what it broke
		var t := float(v + long / 2) / long
		var y := int(t * 15.0)
		var broken := v == long / 6 or v == long / 6 + 1
		var w := 17 - (3 if t > 0.86 else 0) - (int(_n(v / 3, 5, h.x) * 2.0))
		for u in range(-w, w + 1):
			if broken and absi(u) % 7 != 3:
				continue
			for k in 7:
				h.dot(u + (2 if v > long / 6 else 0), y + k, v, &"cstone", 1 if k == 0 or absi(u) == w else -1)
			if absi(absi(u) - 11) <= 0 or (absi(u) <= 11 and (v + 400) % 22 == 4):
				h.dot(u + (2 if v > long / 6 else 0), y + 6, v, &"dark")      # bands cut in it, as the bearers' line over the door
	for i in 11:                                              # what it lies on, and what it threw about
		var a := TAU * i / 11.0
		var far := 20.0 + _n(i, 2, h.z) * 9.0
		var s := 3.0 + _n(i, 7, h.z) * 4.0
		h.ball(cos(a) * far, s * 0.45, long * 0.28 + sin(a) * far * 0.55, s * 1.25, s * 0.85, s, &"drock")
	h.ball(-9.0, 4.0, long * 0.36, 9.0, 8.0, 6.0, &"drock")
	h.ball(10.0, 4.0, long * 0.38, 8.0, 7.0, 6.0, &"drock")
	h.keep(22, long / 2 + 8)


static func _chain(h: SiteShapes.Hand, u: int, y0: int, y1: int, v: int) -> void:
	for y in range(y0, y1):
		var odd := posmod(y, 6) < 3
		h.dot(u + (1 if odd else 0), y, v, &"iron")
		h.dot(u, y, v + (0 if odd else 1), &"iron")


static func _roof(h: SiteShapes.Hand, u: int, v: int, from: int) -> int:
	var x := h.x + h.out.y * u + h.out.x * v
	var z := h.z - h.out.x * u + h.out.y * v
	var y := from
	while h.fy + y < int(h.b.size.y) - 2 and bool(h.b.air(x, h.fy + y, z)):
		y += 1
	return y


static func _bier_hung(h: SiteShapes.Hand, y0: int) -> void:
	for s: int in [-12, 12]:                                  # two bearing poles, carved ends
		h.box(s - 1, y0, -30, s + 1, y0 + 2, 30, &"dtimber")
		for e: int in [-31, 31]:
			h.ball(float(s), y0 + 1.0, float(e), 2.6, 2.6, 2.6, &"brass")
	for v in range(-26, 27, 4):
		h.box(-11, y0 + 1, v, 11, y0 + 2, v + 1, &"dplank")
	h.box(-9, y0 + 3, -20, 9, y0 + 11, 20, &"dplank")         # the coffin on it, under a cloth that has gone to strips
	h.box(-10, y0 + 12, -21, 10, y0 + 13, 21, &"dtimber")
	for u in range(-11, 12):
		for v2 in range(-14, 15):
			h.dot(u, y0 + 14, v2, &"rug", 1 if absi(v2) % 7 > 1 else 0)
	for s2: int in [-1, 1]:
		for v3 in range(-14, 15):
			var hang := 8 + int(_n(v3 / 3, s2, 5) * 20.0)
			for y in hang:
				h.dot(s2 * 11, y0 + 13 - y, v3, &"rug", 1 if absi(v3) % 7 > 1 else 0)
	for c: Array in [[-12, -26], [12, -26], [-12, 26], [12, 26]]:
		_chain(h, c[0], y0 + 3, _roof(h, c[0], c[1], y0 + 20), c[1])
	h.box(-2, y0 + 15, -3, 2, y0 + 16, 3, &"brass")
	h.lamp("lamps", h.at(0.0, y0 + 19.0, 0.0))
	h.box(0, y0 + 17, 0, 0, y0 + 18, 0, &"ember")


static func _lamptree(h: SiteShapes.Hand, tall: int) -> void:
	for y in 5:
		h.ball(0.0, y, 0.0, 9.0 - y, 1.0, 9.0 - y, &"brass")
	for y2 in range(4, tall):
		var r := 1.6 + (1.3 if y2 % 14 < 3 else 0.0)
		h.ball(0.0, y2, 0.0, r, 0.6, r, &"brass")
	var tier := 0
	for at: float in [0.42, 0.68, 0.94]:
		var y3 := int(tall * at)
		var arms: int = [8, 6, 4][tier]
		var far: float = [19.0, 14.0, 8.0][tier]
		for i in arms:
			var a := TAU * (i + tier * 0.5) / arms
			for k in int(far) + 1:
				var t := k / far
				h.dot(roundi(cos(a) * k), y3 - roundi(sin(t * PI) * 4.0), roundi(sin(a) * k), &"brass")
			var u := roundi(cos(a) * far)
			var v := roundi(sin(a) * far)
			h.box(u - 2, y3 + 1, v - 2, u + 2, y3 + 1, v + 2, &"brass")
			h.box(u - 1, y3 + 2, v - 1, u + 1, y3 + 2, v + 1, &"brass")
			if (i + tier) % 3 != 1:                             # not all of them burn any more
				h.box(u, y3 + 3, v, u, y3 + 5, v, &"ember")
			else:
				h.box(u, y3 + 3, v, u, y3 + 4, v, &"wax")
		tier += 1
	h.lamp("lamps", h.at(0.0, tall * 0.7, 10.0))
	h.keep(12, 12)


static func _sawbench(h: SiteShapes.Hand, wide: int) -> void:
	var a := wide / 2
	for u: int in [-a + 10, a - 11]:                           # two crutches, and the trunk that lies in them
		for v: int in [-9, 9]:
			for y in 14:
				h.box(u, y, v - signi(v) * (y / 3), u + 2, y, v - signi(v) * (y / 3) + 1, &"dtimber")
		h.box(u, 11, -8, u + 2, 13, 9, &"dtimber")
	for u2 in range(-a, a + 1):
		var hollow := u2 > -a + 6 and u2 < a / 5
		for v2 in range(-10, 11):
			for y2 in range(-10, 11):
				var r := sqrt(float(v2 * v2 + y2 * y2)) + _n(u2 / 9, atan2(y2, v2) * 3.0, 4) * 0.9
				if r > 10.0 or (hollow and y2 > -5 and absi(v2) < 7):
					continue
				if hollow and y2 > 4:
					continue
				h.dot(u2, 23 + y2, v2, &"dtimber" if r > 8.4 else &"dplank")
	var cut := a / 5 + 12                                      # the frame saw, left in its cut
	for v3: int in [-17, 17]:
		h.box(cut - 1, 15, v3 - 1, cut + 1, 45, v3 + 1, &"dtimber")
	h.box(cut - 1, 43, -17, cut + 1, 45, 17, &"dtimber")
	h.box(cut - 1, 15, -17, cut + 1, 17, 17, &"dtimber")
	h.box(cut, 18, 0, cut, 42, 1, &"iron")
	for i in 70:                                              # shavings
		var su := int(_n(i, 1, 9) * wide) - a
		var sv := int(_n(i, 2, 9) * 34.0) - 12
		h.dot(su, 0, sv, &"straw")
		if i % 3 == 0:
			h.dot(su + 1, 0, sv, &"straw")
	for k in 4:                                               # boards stood against the wall behind it
		h.box(-a + 6 + k * 7, 0, -15 - k % 2, -a + 11 + k * 7, 40 + k * 3, -15 - k % 2, &"dplank")
	h.keep(a + 2, 18)


static func _coffin_hung(h: SiteShapes.Hand, y0: int) -> void:
	var top := _roof(h, 0, 0, y0 + 14)
	h.box(-7, y0, -17, 7, y0 + 8, 17, &"dplank")
	h.box(-8, y0 + 9, -18, 8, y0 + 10, 18, &"dtimber")
	h.box(-1, y0 + 11, -12, 1, y0 + 11, 12, &"brass")
	for v: int in [-12, 12]:
		h.box(-8, y0 - 1, v, 8, y0 - 1, v + 1, &"rope")
		for s: int in [-8, 8]:
			h.box(s, y0 - 1, v, s, y0 + 11, v + 1, &"rope")
		for k in 16:                                            # the slings come together under the block
			h.dot(roundi(lerpf(8.0, 0.0, k / 15.0)), y0 + 11 + k, roundi(lerpf(v, 0.0, k / 15.0)), &"rope")
			h.dot(roundi(lerpf(-8.0, 0.0, k / 15.0)), y0 + 11 + k, roundi(lerpf(v, 0.0, k / 15.0)), &"rope")
	h.box(-3, y0 + 26, -3, 3, y0 + 31, 3, &"dtimber")
	for y in range(y0 + 32, top):
		h.dot(0, y, 0, &"rope")
		h.dot(1 if posmod(y, 4) < 2 else -1, y, 0, &"rope")


static func _ashring(h: SiteShapes.Hand, r: int) -> void:
	for i in roundi(TAU * r / 7.0):                            # stones set round, no two alike
		var a := TAU * i / roundi(TAU * r / 7.0)
		h.ball(cos(a) * r, 1.0, sin(a) * r, 3.6, 3.4 + _n(i, 1, 6) * 1.8, 3.0, &"sashlar" if i % 4 else &"drock")
	for u in range(-r + 3, r - 2):
		for v in range(-r + 3, r - 2):
			var d := Vector2(u, v).length()
			if d > r - 3:
				continue
			var lump := 1 + int((1.0 - d / r) * 3.0 + _n(u / 3, v / 3, 2) * 1.6)
			for y in lump:
				h.dot(u, y, v, &"sash" if y < lump - 1 or _n(u / 2, v / 2, 8) > 0.22 or d > r * 0.6 else &"ember")
	for k in 5:                                               # charred ends of what burned, leaning together
		var a2 := TAU * k / 5.0 + 0.4
		for t in 15:
			var f := t / 14.0
			h.ball(cos(a2) * (r * 0.62) * (1.0 - f), 3.0 + f * 9.0, sin(a2) * (r * 0.62) * (1.0 - f), 1.5, 1.5, 1.5, &"dtimber" if t < 9 else &"dark")
	h.lamp("bowls", h.at(0.0, 9.0, 0.0))
	h.keep(r + 3, r + 3)


## Someone who has sat here ever since: bones, bent over the board. `to` 1 looks along +v, -1 along -v.
static func _sitter(h: SiteShapes.Hand, u: int, v: int, to: int, lean: int) -> void:
	h.box(u - 3, 8, mini(v, v + 2 * to), u + 3, 9, maxi(v, v + 2 * to), &"bone")
	for y in range(10, 22):
		h.box(u, y, v + to * ((y - 10) * lean / 12), u, y, v + to * ((y - 10) * lean / 12), &"bone")
		if y > 13 and y % 2 == 0:
			h.box(u - 3, y, v + to * ((y - 10) * lean / 12), u + 3, y, v + to * ((y - 10) * lean / 12 + 1), &"bone")
	var hv := v + to * (lean + 1)
	h.ball(u, 25.0, hv, 2.9, 3.1, 3.1, &"bone")
	h.dot(u - 1, 25, hv + to * 3, &"dark")
	h.dot(u + 1, 25, hv + to * 3, &"dark")
	for s: int in [-1, 1]:
		for k in 8:
			h.dot(u + s * 4, 20 - k / 2, v + to * (lean * 2 / 3 + k), &"bone")
		for k2 in 7:
			h.dot(u + s * 2, 9, v + to * (2 + k2 / 2), &"bone")
			h.dot(u + s * 2, 8 - k2, v + to * 6, &"bone")


static func _banquet(h: SiteShapes.Hand, long: int) -> void:
	var a := long / 2
	h.box(-a, 12, -8, a, 13, 8, &"dplank")
	for v in range(-5, 8, 4):
		h.box(-a, 13, v, a, 13, v, &"dtimber")
	for u: int in [-a + 5, 0, a - 7]:
		h.box(u, 0, -6, u + 2, 11, -4, &"dtimber")
		h.box(u, 0, 4, u + 2, 11, 6, &"dtimber")
		h.box(u, 4, -4, u + 2, 5, 4, &"dtimber")
	for u1 in range(-a + 3, a - 2):                            # a cloth down the middle, worn through
		for v1 in range(-3, 4):
			if _n(u1 / 4, v1 / 2, 6) > 0.16:
				h.dot(u1, 14, v1, &"rug", 1 if absi(v1) < 3 else 0)
	for s: int in [-1, 1]:
		h.box(-a + 4, 5, s * 15 - 2, a - 4, 7, s * 15 + 2, &"dplank")
		for u2: int in [-a + 8, a - 9]:
			h.box(u2, 0, s * 15 - 1, u2 + 1, 4, s * 15 + 1, &"dtimber")
		var i := 0
		for u3 in range(-a + 11, a - 8, 13):
			var set_out := s * 6
			h.box(u3 - 2, 14, set_out - 1, u3 + 2, 14, set_out + 1, &"brass")
			h.box(u3 + 4, 14, set_out, u3 + 5, 16, set_out + 1, &"rust")
			if _n(i, s, 13) > 0.3:                               # one place in three is empty: he got up
				_sitter(h, u3, s * 15, -s, 1 + int(_n(i, s, 3) * 5.0))
			i += 1
	for u4: int in [-a / 2, a / 2]:
		h.box(u4 - 1, 15, -1, u4 + 1, 16, 1, &"brass")
		h.box(u4, 17, 0, u4, 21, 0, &"wax")
		h.dot(u4, 22, 0, &"ember")
	h.lamp("candles", h.at(0.0, 24.0, 0.0))
	h.keep(a + 2, 20)


static func _range(h: SiteShapes.Hand, wide: int) -> void:
	var a := wide / 2
	var top := _roof(h, 0, 8, 30)
	for s: int in [-1, 1]:                                     # two piers, the fire between them, a hood that narrows into the roof
		for y in 28:
			h.box(s * a - (7 if s > 0 else 0), y, -6, s * a + (0 if s > 0 else 7), y, 13 - (1 if y % 7 == 0 else 0), &"sashlar")
	h.box(-a - 2, 28, -6, a + 2, 32, 16, &"dtimber")
	for y2 in range(33, top + 2):
		var k := clampf((y2 - 33) / 34.0, 0.0, 1.0)
		var w := roundi(lerpf(a, a * 0.45, k))
		h.box(-w, y2, -6, w, y2, roundi(lerpf(14.0, 5.0, k)), &"dplaster")
	h.box(-a + 8, 0, -6, a - 8, 27, -5, &"sbasalt")
	h.box(-a + 8, 0, -5, a - 8, 1, 14, &"dcobble")
	for i in 5:
		h.ball(-12.0 + i * 6.0, 3.0, 2.0 + (i % 2) * 3.0, 4.0, 1.7, 1.7, &"dtimber")
	h.box(-10, 4, 1, 10, 5, 4, &"ember")
	h.box(-5, 6, 2, 5, 7, 3, &"ember")
	h.box(a - 9, 2, 6, a - 8, 24, 7, &"iron")                 # the crane, and what hangs on it
	h.box(2, 23, 6, a - 8, 24, 7, &"iron")
	h.box(4, 19, 6, 4, 22, 6, &"iron")
	for y3 in range(8, 19):
		var r := 7.5 if y3 > 10 else 7.5 - (11 - y3) * 1.3
		for u in range(-8, 9):
			for v in range(-8, 9):
				var d := Vector2(u, v).length()
				if d <= r and (d > r - 1.6 or y3 < 10):
					h.dot(4 + u, y3, 7 + v, &"iron")
	for j in 5:                                               # ladles and pans under the beam
		h.box(-a + 12 + j * 7, 20 - j % 2 * 3, 15, -a + 12 + j * 7, 27, 15, &"iron")
		h.box(-a + 11 + j * 7, 17 - j % 2 * 3, 14, -a + 13 + j * 7, 19 - j % 2 * 3, 16, &"brass")
	h.lamp("hearth", h.at(0.0, 8.0, 6.0))
	h.keep(a + 3, 18)


static func _toybier(h: SiteShapes.Hand) -> void:
	h.box(-12, 0, -20, 12, 3, 20, &"sashlar")
	for v in range(-17, 18):                                   # a small boat, high at both ends
		var t := absf(v) / 17.0
		var w := roundi(8.0 * sqrt(1.0 - t * t * 0.92))
		var up := roundi(t * t * t * 9.0)
		for u in range(-w, w + 1):
			h.dot(u, 4 + up, v, &"dtimber")
		for s: int in [-w, w]:
			h.box(s, 4 + up, v, s, 10 + up, v, &"dplank")
			h.dot(s, 11 + up, v, &"brass")
	h.box(-4, 5, -9, 4, 9, 9, &"linen")                        # who lies in it is covered up
	h.ball(0.0, 10.0, -6.0, 2.6, 2.2, 2.8, &"linen")
	h.box(-4, 10, 0, 4, 10, 2, &"rug")
	for s2: int in [-1, 1]:                                    # a horse on wheels, facing it
		for v2: int in [25, 33]:
			h.ball(s2 * 4.0, 2.0, v2, 0.9, 2.3, 2.3, &"dtimber")
	h.box(-3, 3, 24, 3, 3, 34, &"dplank")
	for v3: int in [25, 32]:
		h.box(-2, 4, v3, -1, 8, v3 + 1, &"rug")
		h.box(1, 4, v3, 2, 8, v3 + 1, &"rug")
	h.ball(0.0, 10.0, 29.0, 2.6, 2.6, 5.4, &"rug")
	h.box(-1, 11, 23, 1, 16, 25, &"rug")
	h.box(-1, 15, 20, 1, 17, 24, &"rug")
	h.box(0, 12, 26, 0, 18, 26, &"straw")
	for y in 12:
		h.dot(0, 3 - mini(3, y / 2), 35 + y, &"rope")             # its string, let go
	h.keep(14, 36)


static func _arch(h: SiteShapes.Hand) -> void:
	for s: int in [-1, 1]:                                     # it goes down between two who carry the stone over it
		for y in 44:
			var w := 6 - (1 if y % 11 == 0 else 0) - y / 20
			h.box(s * 25 - w, y, -22 , s * 25 + w, y, -13 + (1 if y > 34 else 0), &"cstone")
		h.box(s * 25 - 2, 34, -12, s * 25 + 2, 39, -11, &"cstone")
		h.box(s * 25 - 1, 36, -10, s * 25 + 1, 37, -10, &"dark")
	for u in range(-34, 35):
		var y0 := 44 + int(_n(u / 6, 4, 4) * 2.0)
		h.box(u, 44, -23, u, y0 + 8, -12, &"cstone")
	for i in 9:
		h.box(-26 + i * 6, 47, -11, -24 + i * 6, 47 + 1 + i % 3, -11, &"dark")
	_lantern_on(h, -14, 43, -16)
	for s2: int in [-6, 6]:                                    # two worn grooves lead to the first step
		for v in range(16, 40):
			h.b.put(h.x + h.out.y * s2 + h.out.x * v, h.fy - 1, h.z - h.out.x * s2 + h.out.y * v, &"dtimber")
	(h.rm.get_or_add("by_hand", []) as Array).append(Rect2i(h.x - 34, h.z - 34, 69, 69))


static func _lantern_on(h: SiteShapes.Hand, u: int, y: int, v: int) -> void:
	_chain(h, u, y - 8, y + 1, v)
	h.box(u - 2, y - 15, v - 2, u + 2, y - 15, v + 2, &"brass")
	h.box(u - 2, y - 9, v - 2, u + 2, y - 9, v + 2, &"brass")
	h.box(u, y - 14, v, u, y - 12, v, &"ember")
	for c: Array in [[-2, -2], [2, -2], [-2, 2], [2, 2]]:
		h.box(u + c[0], y - 14, v + c[1], u + c[0], y - 10, v + c[1], &"iron")
	h.lamp("lamps", h.at(u, y - 12.0, v))


static func _spilled(h: SiteShapes.Hand) -> void:
	for s: int in [-9, 9]:                                     # runners, one end up on the wall of what it struck
		for v in range(-20, 21):
			h.box(s - 1, 1 + maxi(0, v - 8) * 2 / 3 + (s + 9) / 6, v, s + 1, 3 + maxi(0, v - 8) * 2 / 3 + (s + 9) / 6, v, &"dtimber")
	for v2 in range(-14, 15, 7):
		h.box(-9, 4 + maxi(0, v2 - 8), v2, 9, 5 + maxi(0, v2 - 8), v2 + 2, &"dplank")
	for v3 in range(-13, 10):                                  # the coffin off it, on its side, one board out
		for y in 15:
			if y in [0, 14] or v3 in [-13, 9]:
				h.box(15, y, v3, 24, y, v3, &"dplank")
		if v3 < 2 or v3 > 5:
			h.box(24, 0, v3, 24, 14, v3, &"dplank")
	h.box(10, 0, 12, 13, 1, 34, &"dplank")
	h.ball(18.0, 2.5, 16.0, 2.9, 3.1, 3.1, &"bone")
	h.box(16, 0, 1, 18, 1, 12, &"bone")
	h.box(12, 0, -4, 14, 0, 8, &"bone")
	for i in 26:
		h.dot(-14 + int(sin(i * 0.5) * 3.0), 0, -18 + i, &"rope")
	h.keep(25, 24)


static func _windmast(h: SiteShapes.Hand, tall: int) -> void:
	for i in 26:                                              # a cairn, smaller stones higher
		var a := i * 2.4
		var k := i / 26.0
		h.ball(cos(a) * (15.0 * (1.0 - k)), 1.0 + k * 13.0, sin(a) * (15.0 * (1.0 - k)), 5.2 - k * 2.4, 3.6 - k, 4.6 - k * 2.0, &"drock" if i % 3 else &"sashlar")
	for y in range(8, tall):
		h.box(-1, y, -1, 1, y, 1, &"dtimber")
	h.ball(0.0, tall + 2.0, 0.0, 3.0, 3.0, 3.0, &"bone")        # a skull looks out of the wind
	h.box(-1, tall + 2, 3, -1, tall + 2, 3, &"dark")
	h.box(1, tall + 2, 3, 1, tall + 2, 3, &"dark")
	var n := 0
	for at: float in [0.95, 0.74, 0.54]:
		var y2 := int(tall * at)
		var w := 20 - n * 4
		h.box(-w, y2, 0, w, y2 + 1, 1, &"dtimber")
		for u in range(-w, w + 1, 4):                            # every strip lies out the same way: that way it blows
			var long := 14 + int(_n(u, n, 21) * 18.0)
			for q in long:
				var t := q / 32.0
				var drop := int(t * t * 20.0) + (1 if posmod(q + u, 9) < 3 else 0)
				for uu in 3:
					h.dot(u + uu - 1, y2 - drop, 2 + q, &"rug" if (u / 4 + n) % 3 == 0 else &"dcloth")
		n += 1
	h.keep(17, 17)


static func _bonewall(h: SiteShapes.Hand, wide: int, tall: int) -> void:
	var a := wide / 2
	for y in range(0, tall):
		var row := y / 7
		for u in range(-a, a + 1):
			if Vector2(u, (y - 17) * 1.1).length() < 11.0:           # a round hollow, a lamp in it
				h.dot(u, y, -3, &"dark")
				continue
			if row % 2 == 0:                                        # long bones, their ends outward
				var c := posmod(u, 5) - 2
				var cy := y % 7 % 4 - 1.5
				h.box(u, y, -4, u, y, 3 if c * c + cy * cy < 3.4 else 1, &"bone")
				if c == 0 and absf(cy) < 1.0:
					h.dot(u, y, 3, &"bone", 0)
			else:                                                   # skulls in a row, looking at you
				var cu := posmod(u + row * 4, 9) - 4
				var cy2 := y % 7 - 3
				var r := sqrt(float(cu * cu) + cy2 * cy2)
				if r <= 4.2:
					var out := roundi(sqrt(maxf(0.0, 17.6 - r * r)))
					h.box(u, y, -4, u, y, 1 + out, &"bone")
					if absi(cu) in [1, 2] and cy2 in [0, 1]:
						h.dot(u, y, 1 + out, &"dark")
				else:
					h.box(u, y, -4, u, y, 0, &"bone")
	h.box(-a - 1, tall, -5, a + 1, tall + 2, 5, &"sashlar")
	h.box(-3, 8, -1, 3, 8, 3, &"brass")
	h.box(-1, 9, 0, 1, 12, 1, &"wax")
	h.box(0, 13, 0, 0, 14, 0, &"ember")
	h.lamp("candles", h.at(0.0, 16.0, 4.0))
	h.keep(a + 2, 9)


static func _coffer(h: SiteShapes.Hand) -> void:
	for v in range(-24, 25):
		for y in 17:
			var lip := 1 if y in [0, 1, 15, 16] else 0
			for u in range(-12 - lip, 13 + lip):
				if y > 3 and absi(u) < 9 and absi(v) < 21:
					continue
				h.dot(u, y, v, &"cstone", 0 if (absi(v) % 12 == 6 and y in range(4, 13) and absi(u) == 12) else -1)
	for u2 in range(-8, 9):                                     # full to over the edge
		for v2 in range(-20, 21):
			var y2 := 13 + int(5.0 * (1.0 - pow(u2 / 9.0, 2.0)) * (0.6 + 0.4 * sin(v2 * 0.35)) + _n(u2 / 2, v2 / 2, 5) * 2.0)
			h.box(u2, 4, v2, u2, y2, v2, &"gold")
	for t in 26:                                                # its lid, pushed off, leaning
		h.box(-14 - t / 2, 17 - t * 17 / 26, -22, -12 - t / 2, 19 - t * 17 / 26, 17, &"cstone")
	for i in 90:                                                # and run out on the other side, coin by coin
		var a := (_n(i, 1, 31) - 0.5) * 2.2
		var far := pow(_n(i, 2, 31), 0.7) * 22.0
		var u3 := 13 + int(cos(a) * far)
		var v3 := int(sin(a) * far * 1.4)
		for y3 in maxi(1, int(9.0 - far * 0.55)):
			h.dot(u3, y3, v3, &"gold")
			h.dot(u3 + 1, y3, v3, &"gold")
			h.dot(u3, y3, v3 + 1, &"gold")
	h.ball(27.0, 2.6, 12.0, 2.8, 2.6, 2.8, &"brass")
	h.box(-1, 20, -9, 1, 21, 9, &"iron")
	h.box(-4, 20, 5, 4, 21, 6, &"brass")
	h.keep(26, 27)


static func _heap(h: SiteShapes.Hand, r: int, g: StringName) -> void:
	if g == &"bone":
		for i in r * 2:                                          # long bones crossed, skulls among them
			var a := _n(i, 1, h.x) * TAU
			var far := sqrt(_n(i, 2, h.x)) * r * 0.8
			var y := int((1.0 - far / r) * r * 0.45)
			var way := _n(i, 3, h.x) * PI
			for t in range(-5, 6):
				var big := absi(t) >= 4
				h.box(roundi(cos(a) * far + cos(way) * t), y, roundi(sin(a) * far + sin(way) * t), roundi(cos(a) * far + cos(way) * t) + int(big), y + int(big), roundi(sin(a) * far + sin(way) * t) + int(big), &"bone")
		h.ball(0.0, r * 0.2, 0.0, r * 0.62, r * 0.32, r * 0.62, &"bone")
		for k in maxi(2, r / 4):
			var a2 := k * 2.1 + 0.6
			var p := Vector3(cos(a2) * r * 0.5, r * 0.34, sin(a2) * r * 0.5)
			h.ball(p.x, p.y, p.z, 2.9, 2.9, 3.2, &"bone")
			h.dot(roundi(p.x + cos(a2) * 3.0 - sin(a2)), roundi(p.y), roundi(p.z + sin(a2) * 3.0 + cos(a2)), &"dark")
			h.dot(roundi(p.x + cos(a2) * 3.0 + sin(a2)), roundi(p.y), roundi(p.z + sin(a2) * 3.0 - cos(a2)), &"dark")
	elif g in [&"gold", &"ddirt", &"silt", &"sash", &"sice", &"straw"]:
		for u in range(-r, r + 1):
			for v in range(-r, r + 1):
				var d := Vector2(u, v * 1.15).length() / r + (_n(floorf(u / 4.0), floorf(v / 4.0), h.z) - 0.5) * 0.22
				if d < 1.0:
					h.box(u, 0, v, u, int(r * 0.42 * (1.0 - d * d) + _n(u / 2, v / 2, 3) * 0.9), v, g)
		if g == &"gold":
			for i2 in r * 3:                                       # what rolled away
				var a3 := _n(i2, 4, h.x) * TAU
				var f2 := r * (0.95 + _n(i2, 5, h.x) * 0.5)
				h.dot(roundi(cos(a3) * f2), 0, roundi(sin(a3) * f2), &"gold")
			h.ball(-r * 0.3, r * 0.42, 1.0, 2.4, 2.4, 2.4, &"brass")
			h.box(int(r * 0.3), int(r * 0.3), -4, int(r * 0.3), int(r * 0.3) + 1, 6, &"iron")
	else:
		for i3 in 5 + r / 2:                                      # broken stone: a few great, many small
			var a4 := i3 * 2.4 + _n(i3, 1, h.x)
			var f3 := r * 0.75 * sqrt(i3 / (5.0 + r * 0.5))
			var s := lerpf(r * 0.5, 2.0, sqrt(i3 / (5.0 + r * 0.5)))
			h.ball(cos(a4) * f3, s * 0.4, sin(a4) * f3, s * 1.15, s * 0.8, s, g)
	h.keep(r, r)
