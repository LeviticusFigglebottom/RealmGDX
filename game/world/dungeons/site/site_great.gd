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
##   ["prow", x, z, side, wide]                   the bow of the ship he was buried in, out of the earth of the howe over his hall
##   ["cavein", x, z, r]                          a piece of the roof as large as a cart, down on what was to hold it
##   ["cart", x, z, side, load]                   an ore cart on its rails, heaped with `load`
##   ["spit", x, z, side]                         a goblins' fire, a carcass on the spit, a pot on three legs
##   ["nest", x, z, r]                            a ring of brush and hair, gnawed bones in it
##   ["web", x, z, y]                             a web across the height of the room, somebody wound up in the middle of it
##   ["root", x, z, tall]                         a root thicker than a man, down through the roof into the wet
##   ["winch", x, z, side]                        a drum with its two cranks, the rope run out of it
##   ["windlass", x, z, side] / ["hauled", ...]   what a mine lowers its people by, over the way down, and at the foot of it
##   ["tanks", x, z, side, wide]                  two hooped vats on a stand, a pipe between them
##   ["beam", x, z, side]                         the beam of a pump, as long as the room is wide, its rod in the well
##   ["net", x, z, y]                             a cargo net on a hook, casks in it
##   ["bunks", x, z, side, wide]                  berths three high, somebody's things in each
##   ["ribs", x, z, side, long]                   the ribs of a ship that never came out of the silt
##   ["fall", x, z, tall]                         water that comes down through the roof and stands in a ring of stones
##   ["sluice", x, z, side] / ["mooring", ...]    a lock gate's frame over the way down; posts and a chain at the foot of it
##   ["heap", x, z, r, group]                     what lies in a heap, piece by piece: gold, bone, or stone

const DARK_METAL := &"iron"        # theme-lint: ok (VoxelPalette group id)
const WARM_METAL := &"brass"        # theme-lint: ok (VoxelPalette group id)
const BRIGHT := &"gold"        # theme-lint: ok (VoxelPalette group id)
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
		"prow": _prow(h, int(q[4]))
		"cavein": _cavein(h, int(q[3]))
		"cart": _cart(h, StringName(String(q[4])))      # theme-lint: ok (shape id of SiteShapes, not shown)
		"spit": _spit(h)
		"nest": _nest(h, int(q[3]))
		"web": _web(h, int(q[3]))
		"root": _root(h, int(q[3]))
		"winch": _winch(h)
		"windlass": _windlass(h)
		"hauled": _hauled(h)
		"tanks": _tanks(h, int(q[4]))
		"beam": _beam(h)
		"net": _net(h, int(q[3]))
		"bunks": _bunks(h, int(q[4]))
		"ribs": _ribs(h, int(q[4]))
		"fall": _fall(h, int(q[3]))
		"sluice": _sluice(h)
		"mooring": _mooring(h)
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
	(h.rm.get_or_add("ground_up", {}) as Dictionary)[Vector2i(x, z)] = up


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
		if h.wants:
			break
		var broken := v == long / 6 or v == long / 6 + 1
		var w := 17 - (3 if t > 0.86 else 0) - (int(_n(v / 3, 5, h.x) * 2.0))
		for u in range(-w, w + 1):
			if broken and absi(u) % 7 != 3:
				continue
			for k in 7:
				h.dot(u + (2 if v > long / 6 else 0), y + k, v, &"cstone", 1 if k == 0 or absi(u) == w else -1)
			if absi(absi(u) - 11) <= 0 or (absi(u) <= 11 and (v + 400) % 22 == 4):
				h.dot(u + (2 if v > long / 6 else 0), y + 6, v, &"dark")      # bands cut in it, as the bearers' line over the door
	if h.wants:                                                # two pieces of one stone, the break between them, bands cut along it
		var foot := Vector3(0.0, 3.0, -long / 2.0)
		var head := Vector3(0.0, 18.0, long / 2.0)
		var brk := foot.lerp(head, 0.66)
		h.slab(foot, brk + (foot - head).normalized() * 1.2, 17.0, 3.5, &"cstone")
		h.slab(brk + Vector3(1.8, 1.6, 1.0), head + Vector3(3.4, 0.4, 0.0), 15.5, 3.5, &"cstone")
		for s2: int in [-11, 11]:
			h.slab(foot + Vector3(s2, 3.45, 2.0), brk + Vector3(s2, 3.45, -3.0), 0.5, 0.2, &"dark")
			h.slab(brk + Vector3(s2 + 1.8, 5.05, 3.0), head + Vector3(s2 + 3.2, 3.85, -2.0), 0.5, 0.2, &"dark")
		for t2: float in [0.12, 0.34, 0.56]:
			var c2 := foot.lerp(head, t2) + Vector3(0.0, 3.45, 0.0)
			h.slab(c2 - Vector3(11.0, 0.0, 0.0), c2 + Vector3(11.0, 0.0, 0.0), 0.5, 0.2, &"dark")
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
		h.dot(u + (1 if odd else 0), y, v, DARK_METAL)
		h.dot(u, y, v + (0 if odd else 1), DARK_METAL)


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
			h.ball(float(s), y0 + 1.0, float(e), 2.6, 2.6, 2.6, WARM_METAL)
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
	h.box(-2, y0 + 15, -3, 2, y0 + 16, 3, WARM_METAL)
	h.lamp("lamps", h.at(0.0, y0 + 19.0, 0.0))
	h.box(0, y0 + 17, 0, 0, y0 + 18, 0, &"ember")


static func _lamptree(h: SiteShapes.Hand, tall: int) -> void:
	for y in 5:
		h.ball(0.0, y, 0.0, 9.0 - y, 1.0, 9.0 - y, WARM_METAL)
	for y2 in range(4, tall):
		var r := 1.6 + (1.3 if y2 % 14 < 3 else 0.0)
		h.ball(0.0, y2, 0.0, r, 0.6, r, WARM_METAL)
	var tier := 0
	for at: float in [0.42, 0.68, 0.94]:
		var y3 := int(tall * at)
		var arms: int = [8, 6, 4][tier]
		var far: float = [19.0, 14.0, 8.0][tier]
		for i in arms:
			var a := TAU * (i + tier * 0.5) / arms
			for k in int(far) + 1:
				var t := k / far
				h.dot(roundi(cos(a) * k), y3 - roundi(sin(t * PI) * 4.0), roundi(sin(a) * k), WARM_METAL)
			var u := roundi(cos(a) * far)
			var v := roundi(sin(a) * far)
			h.box(u - 2, y3 + 1, v - 2, u + 2, y3 + 1, v + 2, WARM_METAL)
			h.box(u - 1, y3 + 2, v - 1, u + 1, y3 + 2, v + 1, WARM_METAL)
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
	h.box(cut, 18, 0, cut, 42, 1, DARK_METAL)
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
	h.box(-1, y0 + 11, -12, 1, y0 + 11, 12, WARM_METAL)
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
	if h.wants:
		var bow := lean * 0.8
		h.ball(u, 9.2, v, 2.9, 1.3, 1.7, &"bone")
		var was := Vector3(u, 10.0, v)
		for k3 in 6:                                            # his back, bent
			var to3 := Vector3(u, 12.0 + k3 * 1.9, v + to * bow * pow((k3 + 1) / 6.0, 1.6))
			h.rod(was, to3, 0.6, &"bone")
			if k3 > 1:
				for s3: int in [-1, 1]:
					h.rod(to3, to3 + Vector3(s3 * 2.7, -0.9, to * 0.9), 0.34, &"bone")
					h.rod(to3 + Vector3(s3 * 2.7, -0.9, to * 0.9), to3 + Vector3(s3 * 1.2, -1.7, to * 2.9), 0.32, &"bone")
			was = to3
		h.rod(was + Vector3(-3.4, -0.2, 0.0), was + Vector3(3.4, -0.2, 0.0), 0.55, &"bone")
		h.skull(was + Vector3(0.0, 3.6, to * 0.9), Vector2(0.15 * (posmod(u, 3) - 1), to))
		for s4: int in [-1, 1]:
			var elbow := Vector3(u + s4 * 4.2, 15.6, v + to * (bow + 1.4))
			h.rod(was + Vector3(s4 * 3.4, -0.2, 0.0), elbow, 0.55, &"bone")
			h.rod(elbow, Vector3(u + s4 * 3.4, 15.4, v + to * (bow + 6.4)), 0.46, &"bone")
			h.ball(u + s4 * 3.3, 15.2, v + to * (bow + 7.4), 0.9, 0.45, 1.2, &"bone")
			h.rod(Vector3(u + s4 * 1.8, 9.0, v), Vector3(u + s4 * 2.4, 9.2, v + to * 6.6), 0.7, &"bone")
			h.rod(Vector3(u + s4 * 2.4, 9.2, v + to * 6.6), Vector3(u + s4 * 2.2, 1.0, v + to * 6.0), 0.55, &"bone")
			h.ball(u + s4 * 2.2, 0.6, v + to * 7.2, 0.9, 0.6, 1.9, &"bone")
		return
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
			h.box(u3 - 2, 14, set_out - 1, u3 + 2, 14, set_out + 1, WARM_METAL)
			h.box(u3 + 4, 14, set_out, u3 + 5, 16, set_out + 1, &"rust")
			if _n(i, s, 13) > 0.3:                               # one place in three is empty: he got up
				_sitter(h, u3, s * 15, -s, 1 + int(_n(i, s, 3) * 5.0))
			i += 1
	for u4: int in [-a / 2, a / 2]:
		h.box(u4 - 1, 15, -1, u4 + 1, 16, 1, WARM_METAL)
		h.box(u4, 17, 0, u4, 21, 0, &"wax")
		h.dot(u4, 22, 0, &"ember")
	h.lamp("candles", h.at(0.0, 24.0, 0.0))
	h.keep(a + 2, 20)


static func _range(h: SiteShapes.Hand, wide: int) -> void:
	var a := wide / 2
	var top := _roof(h, 0, 8, 30)
	for s: int in [-1, 1]:                                     # two piers, the fire between them, a hood that narrows into the roof
		if h.wants:                                             # (drawn finer it is one pier, its courses the mason's)
			h.box(s * a - (7 if s > 0 else 0), 0, -6, s * a + (0 if s > 0 else 7), 33, 13, &"sashlar")
			continue
		for y in 34:
			h.box(s * a - (7 if s > 0 else 0), y, -6, s * a + (0 if s > 0 else 7), y, 13 - (1 if y % 7 == 0 else 0), &"sashlar")
	h.box(-a - 2, 34, -6, a + 2, 38, 16, &"dtimber")
	for y2 in range(39, top + 2):
		var k := clampf((y2 - 39) / 34.0, 0.0, 1.0)
		var w := roundi(lerpf(a, a * 0.45, k))
		h.box(-w, y2, -6, w, y2, roundi(lerpf(14.0, 5.0, k)), &"dplaster")
	h.box(-a + 8, 0, -6, a - 8, 33, -5, &"sbasalt")
	h.box(-a + 8, 0, -5, a - 8, 1, 14, &"dcobble")
	for i in 5:
		h.ball(-12.0 + i * 6.0, 3.0, 2.0 + (i % 2) * 3.0, 4.0, 1.7, 1.7, &"dtimber")
	h.box(-10, 4, 1, 10, 5, 4, &"ember")
	h.box(-5, 6, 2, 5, 7, 3, &"ember")
	h.box(a - 9, 2, 6, a - 8, 24, 7, DARK_METAL)                 # the crane, and what hangs on it
	h.box(2, 23, 6, a - 8, 24, 7, DARK_METAL)
	h.box(4, 19, 6, 4, 22, 6, DARK_METAL)
	for y3 in range(8, 19):
		var r := 7.5 if y3 > 10 else 7.5 - (11 - y3) * 1.3
		for u in range(-8, 9):
			for v in range(-8, 9):
				var d := Vector2(u, v).length()
				if d <= r and (d > r - 1.6 or y3 < 10):
					h.dot(4 + u, y3, 7 + v, DARK_METAL)
	for j in 5:                                               # ladles and pans under the beam
		h.box(-a + 12 + j * 7, 27 - j % 2 * 3, 15, -a + 12 + j * 7, 33, 15, DARK_METAL)
		h.box(-a + 11 + j * 7, 24 - j % 2 * 3, 14, -a + 13 + j * 7, 26 - j % 2 * 3, 16, WARM_METAL)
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
			h.dot(s, 11 + up, v, WARM_METAL)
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
		if h.wants:
			h.box(s * 25 - 7, 0, -23, s * 25 + 7, 5, -12, &"cstone")
			h.box(s * 25 - 5, 6, -22, s * 25 + 5, 38, -13, &"cstone")
			h.box(s * 25 - 7, 39, -23, s * 25 + 7, 43, -12, &"cstone")
		for y in 44:
			if h.wants:
				break
			var w := 6 - (1 if y % 11 == 0 else 0) - y / 20
			h.box(s * 25 - w, y, -22 , s * 25 + w, y, -13 + (1 if y > 34 else 0), &"cstone")
		h.box(s * 25 - 2, 34, -12, s * 25 + 2, 39, -11, &"cstone")
		h.box(s * 25 - 1, 36, -10, s * 25 + 1, 37, -10, &"dark")
	if h.wants:
		h.box(-34, 44, -23, 34, 52, -12, &"cstone")
	for u: int in range(0) if h.wants else range(-34, 35):
		var y0 := 44 + int(_n(u / 6, 4, 4) * 2.0)
		h.box(u, 44, -23, u, y0 + 8, -12, &"cstone")
	for i in 9:
		h.box(-26 + i * 6, 47, -11, -24 + i * 6, 47 + 1 + i % 3, -11, &"dark")
	_lantern_on(h, -14, 50, -16)
	for s2: int in [-6, 6]:                                    # two worn grooves lead to the first step
		for v in range(3, 30):
			h.b.put(h.x + h.out.y * s2 + h.out.x * v, h.fy - 1, h.z - h.out.x * s2 + h.out.y * v, &"dtimber")
	(h.rm.get_or_add("by_hand", []) as Array).append(Rect2i(h.x - 34, h.z - 34, 69, 69))


static func _lantern_on(h: SiteShapes.Hand, u: int, y: int, v: int) -> void:
	_chain(h, u, y - 8, y + 1, v)
	h.box(u - 2, y - 15, v - 2, u + 2, y - 15, v + 2, WARM_METAL)
	h.box(u - 2, y - 9, v - 2, u + 2, y - 9, v + 2, WARM_METAL)
	h.box(u, y - 14, v, u, y - 12, v, &"ember")
	for c: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
		h.box(u + c.x, y - 14, v + c.y, u + c.x, y - 10, v + c.y, DARK_METAL)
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
	h.skull(Vector3(18.0, 2.6, 16.0), Vector2(0.6, 0.8))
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
	h.skull(Vector3(0.0, tall + 2.0, 0.0), Vector2(0.0, 1.0))  # a skull looks out of the wind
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
	h.box(-3, 8, -1, 3, 8, 3, WARM_METAL)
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
			h.box(u2, 4, v2, u2, y2, v2, BRIGHT)
	for t in 26:                                                # its lid, pushed off, leaning
		h.box(-14 - t / 2, 17 - t * 17 / 26, -22, -12 - t / 2, 19 - t * 17 / 26, 17, &"cstone")
	for i in 90:                                                # and run out on the other side, coin by coin
		var a := (_n(i, 1, 31) - 0.5) * 2.2
		var far := pow(_n(i, 2, 31), 0.7) * 22.0
		var u3 := 13 + int(cos(a) * far)
		var v3 := int(sin(a) * far * 1.4)
		for y3 in maxi(1, int(9.0 - far * 0.55)):
			h.dot(u3, y3, v3, BRIGHT)
			h.dot(u3 + 1, y3, v3, BRIGHT)
			h.dot(u3, y3, v3 + 1, BRIGHT)
	h.ball(27.0, 2.6, 12.0, 2.8, 2.6, 2.8, WARM_METAL)
	h.box(-1, 20, -9, 1, 21, 9, DARK_METAL)
	h.box(-4, 20, 5, 4, 21, 6, WARM_METAL)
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
			h.skull(p + Vector3(0.0, 1.0, 0.0), Vector2(cos(a2), sin(a2)), false)
	elif g in [BRIGHT, &"ddirt", &"silt", &"sash", &"sice", &"straw"]:
		for u in range(-r, r + 1):
			for v in range(-r, r + 1):
				var d := Vector2(u, v * 1.15).length() / r + (_n(floorf(u / 4.0), floorf(v / 4.0), h.z) - 0.5) * 0.22
				if d < 1.0:
					h.box(u, 0, v, u, int(r * 0.42 * (1.0 - d * d) + _n(u / 2, v / 2, 3) * 0.9), v, g)
		if g == BRIGHT:
			for i2 in r * 3:                                       # what rolled away
				var a3 := _n(i2, 4, h.x) * TAU
				var f2 := r * (0.95 + _n(i2, 5, h.x) * 0.5)
				h.dot(roundi(cos(a3) * f2), 0, roundi(sin(a3) * f2), BRIGHT)
			h.ball(-r * 0.3, r * 0.42, 1.0, 2.4, 2.4, 2.4, WARM_METAL)
			h.box(int(r * 0.3), int(r * 0.3), -4, int(r * 0.3), int(r * 0.3) + 1, 6, DARK_METAL)
	else:
		for i3 in 5 + r / 2:                                      # broken stone: a few great, many small
			var a4 := i3 * 2.4 + _n(i3, 1, h.x)
			var f3 := r * 0.75 * sqrt(i3 / (5.0 + r * 0.5))
			var s := lerpf(r * 0.5, 2.0, sqrt(i3 / (5.0 + r * 0.5)))
			h.ball(cos(a4) * f3, s * 0.4, sin(a4) * f3, s * 1.15, s * 0.8, s, g)
	h.keep(r, r)


# ------------------------------------------------------------------ the mine's

## A straight timber or rope from one point to another, `r` thick.
static func _rod(h: SiteShapes.Hand, a: Vector3, b: Vector3, r: float, g: StringName) -> void:
	h.rod(a, b, r, g)


static func _cavein(h: SiteShapes.Hand, r: int) -> void:
	for u in range(-r, r + 1):                                  # the slab, tilted, its underside still flat as the roof was
		for v in range(-r, r + 1):
			var d := Vector2(u, v * 1.2).length() / r + (_n(floorf(u / 5.0), floorf(v / 5.0), h.x) - 0.5) * 0.3
			if d > 0.95:
				continue
			var low := 11 + u * 9 / r
			h.box(u, low, v, u, low + 8 + int((1.0 - d) * 7.0), v, &"drock")
	for i in 16:                                                # what came with it
		var a := i * 2.4
		var s := 2.4 + _n(i, 3, h.z) * 4.5
		var far := r * (0.35 + _n(i, 4, h.z) * 0.75)
		h.ball(cos(a) * far, s * 0.4, sin(a) * far, s * 1.2, s * 0.8, s, &"drock")
	h.ball(-r * 0.55, 1.0, 0.0, 7.0, 6.0, r * 0.5, &"drock")
	_rod(h, Vector3(r * 0.6, 0.0, -r * 0.5), Vector3(r * 0.75, 21.0, -r * 0.4), 2.0, &"dtimber")     # one prop still bears, one has gone
	_rod(h, Vector3(r * 0.5, 0.0, r * 0.7), Vector3(r * 0.15, 11.0, r * 0.95), 2.0, &"dtimber")
	_rod(h, Vector3(r * 0.15, 11.0, r * 0.95), Vector3(-r * 0.2, 2.0, r * 1.05), 1.8, &"dplank")
	h.keep(r + 2, r + 2)


static func _cart(h: SiteShapes.Hand, load: StringName) -> void:
	for s: int in [-8, 8]:
		h.box(s, 0, -34, s, 0, 34, DARK_METAL)
	for v in range(-32, 34, 7):
		h.box(-11, 0, v, 11, 0, v + 2, &"dtimber")
	for s2: int in [-8, 8]:
		for v2: int in [-9, 9]:
			for y in range(-4, 5):
				for q in range(-4, 5):
					if y * y + q * q <= 18:
						h.dot(s2, 5 + y, v2 + q, DARK_METAL)
	for y2 in range(7, 23):                                     # a tub wider at the brim, banded
		var f := (y2 - 7) / 5
		for u in range(-8 - f, 9 + f):
			for v3 in range(-14 - f, 15 + f):
				if y2 == 7 or absi(u) == 8 + f or absi(v3) == 14 + f:
					h.dot(u, y2, v3, DARK_METAL if y2 in [8, 21, 22] or absi(v3) % 9 == 4 else &"dplank")
	if load != &"":
		for u2 in range(-9, 10):
			for v4 in range(-15, 16):
				var top := 18 + int(7.0 * (1.0 - pow(u2 / 11.0, 2.0) - pow(v4 / 18.0, 2.0)) + _n(u2 / 2, v4 / 2, 8) * 2.4)
				h.box(u2, 8, v4, u2, top, v4, load)
	h.keep(12, 34)


static func _spit(h: SiteShapes.Hand) -> void:
	for i in 13:
		var a := TAU * i / 13.0
		h.ball(cos(a) * 15.0, 1.0, sin(a) * 11.0, 3.0, 2.6 + _n(i, 6, 2), 2.6, &"dcobble")
	for u in range(-12, 13):
		for v in range(-8, 9):
			if pow(u / 12.0, 2.0) + pow(v / 8.0, 2.0) < 1.0:
				h.box(u, 0, v, u, int(_n(u / 2, v / 2, 3) * 2.0), v, &"ember" if _n(u / 3, v / 3, 7) > 0.6 else &"sash")
	for k in 4:
		_rod(h, Vector3(-9.0 + k * 6.0, 2.0, -5.0), Vector3(-6.0 + k * 4.0, 5.0, 5.0), 1.4, &"dtimber")
	for s: int in [-1, 1]:                                      # two forks, the pole, what turns on it
		_rod(h, Vector3(s * 24.0, 0.0, -4.0), Vector3(s * 22.0, 25.0, 1.0), 1.2, &"dtimber")
		_rod(h, Vector3(s * 24.0, 0.0, 5.0), Vector3(s * 22.0, 25.0, -1.0), 1.2, &"dtimber")
	h.box(-29, 22, 0, 29, 22, 0, DARK_METAL)
	h.ball(0.0, 22.0, 0.0, 14.0, 5.6, 5.4, &"rust")
	h.ball(15.0, 22.0, 0.0, 5.0, 3.6, 3.4, &"rust")
	for l: int in [-9, 8]:
		_rod(h, Vector3(l, 18.0, 2.0), Vector3(l + 3.0, 13.0, 5.0), 1.0, &"bone")
	for r in range(-8, 9, 3):
		h.box(r, 27, -1, r, 27, 1, &"bone")
	h.lamp("hearth", h.at(0.0, 9.0, 0.0))
	h.keep(28, 15)


static func _nest(h: SiteShapes.Hand, r: int) -> void:
	for i in r * 9:
		var a := TAU * _n(i, 1, h.x)
		var y := _n(i, 2, h.x) * 7.0
		var far := r * (0.82 + (_n(i, 3, h.x) - 0.5) * 0.36) - y * 0.3
		var turn := a + PI * 0.5 + (_n(i, 4, h.x) - 0.5) * 0.9
		var c := Vector3(cos(a) * far, y, sin(a) * far)
		var w := Vector3(cos(turn), (_n(i, 5, h.x) - 0.5) * 0.5, sin(turn)) * 5.0
		_rod(h, c - w, c + w, 0.5, &"dtimber" if i % 3 else &"straw")
	for u in range(-r + 3, r - 2):
		for v in range(-r + 3, r - 2):
			if Vector2(u, v).length() < r * 0.74:
				h.dot(u, 0, v, &"straw" if _n(u / 2, v, 9) > 0.35 else &"dcloth")
	for k in 4:
		var a2 := k * 1.7
		_rod(h, Vector3(cos(a2) * 4.0, 1.0, sin(a2) * 4.0), Vector3(cos(a2 + 0.9) * 11.0, 1.0, sin(a2 + 0.9) * 11.0), 0.9, &"bone")
	h.skull(Vector3(3.0, 2.8, -4.0), Vector2(0.5, 0.8))
	h.keep(r + 2, r + 2)


static func _web(h: SiteShapes.Hand, y0: int) -> void:
	var rim: Array[Vector3] = []
	for k in 12:                                                # to wherever wall or roof stands that way
		var a := TAU * k / 12.0 + 0.13
		var way := Vector3(cos(a), 0.10 + 0.32 * _n(k, 2, 12), sin(a))
		var p := Vector3(0.0, y0, 0.0)
		for i in 150:
			var q := p + way
			if not bool(h.b.air(h.x + h.out.y * roundi(q.x) + h.out.x * roundi(q.z), h.fy + roundi(q.y), h.z - h.out.x * roundi(q.x) + h.out.y * roundi(q.z))):
				break
			p = q
		rim.append(p)
		_rod(h, Vector3(0.0, y0, 0.0), p, 0.5, &"linen")
	for t in range(1, 7):
		for k2 in 12:
			var a3 := Vector3(0.0, y0, 0.0).lerp(rim[k2], t / 7.0)
			var b3 := Vector3(0.0, y0, 0.0).lerp(rim[(k2 + 1) % 12], t / 7.0)
			var mid := (a3 + b3) * 0.5 - Vector3(0.0, 1.0 + t * 0.5, 0.0)
			if _n(k2, t, 14) > 0.18:
				_rod(h, a3, mid, 0.5, &"linen")
				_rod(h, mid, b3, 0.5, &"linen")
	for y in range(-17, 9):                                     # wound up: a man's length, head down
		var w := 4.6 * sqrt(maxf(0.05, 1.0 - pow((y + 4.0) / 13.6, 2.0)))
		for u in range(-5, 6):
			for v in range(-5, 6):
				if Vector2(u, v).length() <= w:
					h.dot(u, y0 + y, v, &"linen", 1 if posmod(y + u, 4) == 0 else 3)
	_rod(h, Vector3(3.0, y0 - 11.0, 3.0), Vector3(6.0, y0 - 19.0, 5.0), 0.9, &"bone")


static func _root(h: SiteShapes.Hand, tall: int) -> void:
	var top := maxi(tall, _roof(h, 0, 0, 20) + 2)
	for y in range(0, top):
		var t := float(y) / top
		var cx := sin(t * 5.2) * 7.0 * (1.0 - t * 0.5)
		var cz := cos(t * 4.1) * 6.0 * (1.0 - t * 0.5) - 6.0
		var r := lerpf(5.2, 9.0, t) + (4.5 * pow(1.0 - t, 9.0))
		for u in range(-15, 16):
			for v in range(-15, 16):
				var d := Vector2(u, v).length()
				if d <= r - (0.9 if posmod(int(atan2(v, u) * 4.0 + t * 9.0), 3) == 0 else 0.0):
					h.dot(roundi(cx) + u, y, roundi(cz) + v, &"dmoss" if d > r - 1.6 and _n(u / 4, y / 6, v / 4) > 0.72 else &"dtimber")
	for k in 7:                                                 # it lets itself down in fingers
		var a := TAU * k / 7.0
		var from := Vector3(sin(0.9) * 6.0, 14.0 + k * 2.0, cos(0.7) * 5.0 - 6.0)
		var knee := Vector3(cos(a) * 13.0, 10.0 + k % 3 * 2.0, sin(a) * 13.0 - 4.0)
		_rod(h, from, knee, 2.2, &"dtimber")
		_rod(h, knee, Vector3(cos(a) * 22.0, 0.0, sin(a) * 20.0 - 2.0), 1.5, &"dtimber")
	h.keep(20, 20)


static func _winch(h: SiteShapes.Hand) -> void:
	for s: int in [-19, 19]:
		_rod(h, Vector3(s, 0.0, -9.0), Vector3(s, 21.0, 0.0), 1.6, &"dtimber")
		_rod(h, Vector3(s, 0.0, 9.0), Vector3(s, 21.0, 0.0), 1.6, &"dtimber")
		h.box(s - 2, 0, -11, s + 2, 2, 11, &"dtimber")
	for u in range(-24, 25):
		for y in range(-9, 10):
			for v in range(-9, 10):
				var r := Vector2(y, v).length()
				var most := 8.6 if absi(u) in [14, 15] else (6.6 if absi(u) < 14 else 1.8)
				if r <= most:
					h.dot(u, 20 + y, v, &"dplank" if absi(u) >= 14 else (&"rope" if posmod(u, 2) == 0 or r < 5.6 else &"dtimber"))
	for s2: int in [-1, 1]:
		_rod(h, Vector3(s2 * 25.0, 20.0, 0.0), Vector3(s2 * 25.0, 31.0 if s2 > 0 else 9.0, 0.0), 1.2, DARK_METAL)
		_rod(h, Vector3(s2 * 25.0, 31.0 if s2 > 0 else 9.0, 0.0), Vector3(s2 * 31.0, 31.0 if s2 > 0 else 9.0, 0.0), 1.2, &"dtimber")
	_rod(h, Vector3(4.0, 14.0, 6.0), Vector3(2.0, 0.0, 26.0), 0.9, &"rope")
	h.keep(28, 13)


static func _windlass(h: SiteShapes.Hand) -> void:
	for s: int in [-1, 1]:                                      # three legs that meet, a wheel where they do
		_rod(h, Vector3(s * 27.0, 0.0, -20.0), Vector3(0.0, 50.0, -15.0), 1.9, &"dtimber")
	_rod(h, Vector3(0.0, 0.0, -34.0), Vector3(0.0, 50.0, -15.0), 1.9, &"dtimber")
	for a in 40:
		var t := TAU * a / 40.0
		h.ball(0.0, 42.0 + sin(t) * 6.0, -15.0 + cos(t) * 6.0, 1.2, 1.2, 1.2, DARK_METAL)
	for y in range(37, 42):
		h.dot(0, y, -9, &"rope")
	h.box(-7, 34, -13, 7, 35, -5, &"dplank")                     # the bucket men stood in, drawn up out of reach
	for u in range(-7, 8):
		for v in range(-13, -4):
			if absi(u) == 7 or v in [-13, -5]:
				h.box(u, 36, v, u, 43, v, &"dplank" if posmod(u + v, 5) else DARK_METAL)
	_lantern_on(h, 17, 49, -17)
	(h.rm.get_or_add("by_hand", []) as Array).append(Rect2i(h.x - 32, h.z - 36, 65, 72))


static func _hauled(h: SiteShapes.Hand) -> void:
	for u in range(-9, 10):                                     # the other bucket, come down too fast
		for v in range(-9, 10):
			var r := Vector2(u, v).length()
			for y in range(0, 14):
				if r <= 9.0 and (r > 7.4 or y < 2) and not (u > 2 and y > 5 + v / 3):
					h.dot(u - 18, y, v + 4, DARK_METAL if y in [2, 11] else &"dplank")
	for i in 60:
		var a := i * 0.42
		h.dot(6 + roundi(cos(a) * (6.0 + i * 0.08)), i / 24, 12 + roundi(sin(a) * (6.0 + i * 0.08)), &"rope")
	h.ball(-19.0, 3.0, 5.0, 5.0, 3.4, 5.0, &"drock")
	_rod(h, Vector3(-30.0, 0.0, 14.0), Vector3(-14.0, 2.0, 22.0), 1.0, &"dtimber")
	h.box(-31, 0, 12, -28, 4, 14, DARK_METAL)
	h.keep(30, 20)


# ------------------------------------------------------------------ the cove's

static func _tanks(h: SiteShapes.Hand, wide: int) -> void:
	var a := wide / 2
	h.box(-a, 0, -14, a, 7, 13, &"dcobble")
	for s: int in [-1, 1]:
		var r := 14 if s < 0 else 10
		var high := 40 if s < 0 else 28
		var cu := s * (a - 17)
		for y in high:
			var belly := r - (1 if y < 3 or y > high - 4 else 0)
			for u in range(-r, r + 1):
				for v in range(-r, r + 1):
					var d := Vector2(u, v).length()
					if d <= belly and (d > belly - 2.4 or y < 2):
						h.dot(cu + u, 8 + y, v, DARK_METAL if y % 12 in [4, 5] else &"dplank", -1)
					elif d <= belly - 2.0 and y == high - 7:
						h.dot(cu + u, 8 + y, v, &"dwater")
		h.box(cu - 1, 14, r, cu + 1, 17, r + 4, WARM_METAL)
		h.box(cu, 10, r + 3, cu, 14, r + 4, WARM_METAL)
		for k in 5:
			h.dot(cu + s * -2, 14 + k * 5, r, &"dplaster")
	h.box(-a + 31, 13, -2, a - 27, 16, 2, &"rust")
	h.box(-3, 11, -3, 3, 18, 3, WARM_METAL)
	h.keep(a + 2, 17)


static func _beam(h: SiteShapes.Hand) -> void:
	for s: int in [-1, 1]:                                      # an A of timber, the beam over it, one end down in the well
		_rod(h, Vector3(-12.0, 0.0, s * 7.0), Vector3(0.0, 40.0, s * 4.0), 2.0, &"dtimber")
		_rod(h, Vector3(12.0, 0.0, s * 7.0), Vector3(0.0, 40.0, s * 4.0), 2.0, &"dtimber")
	for u in range(-38, 39):
		var y := 41 + u / 6
		var deep := 4 - absi(u) / 16
		h.box(u, y - deep, -3, u, y + deep, 3, &"dtimber" if absi(u) % 15 != 7 else DARK_METAL)
	h.box(-3, 37, -6, 3, 43, 6, WARM_METAL)
	for y2 in range(3, 47):
		h.box(37, y2, -1, 38, y2, 1, DARK_METAL)
	h.box(-39, 14, -1, -38, 33, 1, DARK_METAL)
	h.ball(-38.0, 12.0, 0.0, 6.0, 6.0, 6.0, DARK_METAL)             # the weight that brings it back
	for u2 in range(-11, 12):
		for v2 in range(-11, 12):
			var d := Vector2(u2, v2).length()
			if d <= 11.0:
				h.box(37 + u2, 0, v2, 37 + u2, 7 if d > 8.4 else 3, v2, &"sashlar" if d > 8.4 else &"dwater")
	h.keep(50, 13)


static func _net(h: SiteShapes.Hand, y0: int) -> void:
	for c: Array in [[-7, 4, -5], [7, 5, -4], [0, 4, 6], [-2, 13, 0]]:
		for y in range(-6, 7):
			var r := 5.6 - absf(y) * 0.2
			h.ball(float(c[0]), y0 + float(c[1]) + y, float(c[2]), r, 0.6, r, DARK_METAL if absi(y) == 4 else &"dplank")
	for k in 20:
		var a := TAU * k / 20.0
		for i in 40:
			var t := i / 39.0
			var r2 := 15.5 * sin(minf(1.0, t * 1.5) * PI * 0.5) * (1.0 - pow(maxf(0.0, t - 0.5) * 2.0, 2.0) * 0.94)
			var turn := a + (t * 1.1 if k % 2 else -t * 1.1)
			h.dot(roundi(cos(turn) * r2), y0 - 4 + roundi(t * 34.0), roundi(sin(turn) * r2), &"rope")
	h.ball(0.0, y0 + 32.0, 0.0, 2.2, 2.6, 2.2, DARK_METAL)
	for y3 in range(y0 + 34, _roof(h, 0, 0, y0 + 34)):
		h.box(0, y3, 0, 1, y3, 0, &"rope")


static func _bunks(h: SiteShapes.Hand, wide: int) -> void:
	var a := wide / 2
	var n := maxi(2, wide / 34)
	for i in n + 1:
		var u := -a + i * (wide - 3) / n
		for v: int in [-9, 9]:
			h.box(u, 0, v, u + 2, 47, v + 1, &"dtimber")
	for tier in 3:
		var y := 5 + tier * 15
		h.box(-a, y, -9, a, y + 1, 10, &"dplank")
		h.box(-a, y + 2, 10, a, y + 3, 10, &"dtimber")
		for i2 in n:
			var u2 := -a + 4 + i2 * (wide - 3) / n
			var k := _n(i2, tier, h.x)
			h.box(u2, y + 2, -7, u2 + 24, y + 2, 8, &"straw")
			if k > 0.25:
				h.box(u2 + 5, y + 3, -7, u2 + 24, y + 3 + int(k * 2.0), 8, &"rug" if k > 0.6 else &"dcloth")
			h.ball(u2 + 2.0, y + 4.0, 0.0, 2.4, 1.6, 5.0, &"linen")
			if k < 0.4 and tier < 2:
				h.box(u2 + 10, y + 3, -4, u2 + 14, y + 6, 1, &"dplank")
				h.dot(u2 + 12, y + 7, -1, WARM_METAL)
	for y4 in range(2, 44, 6):
		h.box(-4, y4, 12, 5, y4, 13, &"dtimber")
	h.box(-5, 0, 12, -4, 44, 13, &"dtimber")
	h.box(5, 0, 12, 6, 44, 13, &"dtimber")
	h.keep(a + 2, 14)


static func _ribs(h: SiteShapes.Hand, long: int) -> void:
	var a := long / 2
	for v in range(-a, a + 1):
		var t := absf(float(v)) / a
		h.box(-2, 0, v, 2, 2 + int(pow(t, 4.0) * 14.0), v, &"dtimber")
	for v2 in range(-a + 5, a - 4, 9):
		var f := sqrt(1.0 - pow(absf(float(v2)) / a, 2.0) * 0.8)
		for s: int in [-1, 1]:
			var high := (0.55 + 0.45 * _n(v2, s, 17)) * 1.35
			for i in 46:
				var t2 := i / 45.0 * high
				h.ball(s * sin(minf(t2, 1.45)) * 25.0 * f, (1.0 - cos(minf(t2, 1.45))) * 38.0 * f, v2, 1.7, 1.7, 1.5, &"dtimber" if _n(i / 5, v2, s) > 0.2 else &"dmoss")
	for k in 3:                                                 # a few strakes still on it
		var y := 9 + k * 6
		for v3 in range(-a + 8, a - 20 - k * 9):
			var u := -int(sqrt(maxf(0.0, 1.0 - pow(1.0 - y / 38.0, 2.0))) * 25.0 * sqrt(1.0 - pow(absf(float(v3)) / a, 2.0) * 0.8))
			h.box(u - 1, y, v3, u, y + 3, v3, &"dplank")
	h.keep(27, a + 2)


static func _fall(h: SiteShapes.Hand, tall: int) -> void:
	var top := maxi(tall, _roof(h, 0, 0, 24) + 2)
	for i in 22:
		var a := TAU * i / 22.0
		h.ball(cos(a) * 21.0, 1.0, sin(a) * 21.0, 4.2, 3.0 + _n(i, 2, 5) * 2.4, 3.6, &"drock" if i % 3 else &"dmoss")
	for u in range(-19, 20):
		for v in range(-19, 20):
			var d := Vector2(u, v).length()
			if d <= 19.0:
				h.box(u, 0, v, u, 1 + (1 if d < 9.0 and _n(u / 2, v / 2, 4) > 0.5 else 0), v, &"dwater")
	for y in range(2, top):
		for k in 9:
			var a2 := k * 2.4
			var r := (k % 3) * 1.7
			if _n(k, y / 7, 19) > 0.22:
				h.dot(roundi(cos(a2) * r), y, roundi(sin(a2) * r), &"dwater" if k % 4 else &"linen")
	h.keep(24, 24)


static func _sluice(h: SiteShapes.Hand) -> void:
	for s: int in [-1, 1]:
		h.box(s * 24 - 3, 0, -20, s * 24 + 3, 52, -13, &"sashlar")
		for y in range(3, 50, 4):
			h.box(s * 20, y, -18, s * 20, y + 1, -15, DARK_METAL)
	h.box(-28, 47, -21, 28, 53, -12, &"dtimber")
	h.box(-19, 36, -18, 19, 46, -15, &"dplank")                  # the gate, wound up over his head, dripping
	for u in range(-18, 19, 6):
		h.box(u, 36, -14, u + 1, 46, -14, DARK_METAL)
	h.box(-16, 34, -17, 16, 35, -16, &"dmoss")
	for a in 48:
		var t := TAU * a / 48.0
		h.ball(28.0 + 3.0, 30.0 + sin(t) * 9.0, -16.0 + cos(t) * 9.0, 1.0, 1.0, 1.0, DARK_METAL)
	for k in 6:
		var t2 := TAU * k / 6.0
		_rod(h, Vector3(31.0, 30.0, -16.0), Vector3(31.0, 30.0 + sin(t2) * 9.0, -16.0 + cos(t2) * 9.0), 0.5, DARK_METAL)
	_lantern_on(h, -13, 52, -10)
	(h.rm.get_or_add("by_hand", []) as Array).append(Rect2i(h.x - 34, h.z - 34, 69, 69))


static func _mooring(h: SiteShapes.Hand) -> void:
	for p: Vector2i in [Vector2i(-22, -8), Vector2i(-24, 14), Vector2i(20, 16)]:
		for y in 17 + p.y / 4:
			h.ball(p.x, y, p.y, 3.4, 0.6, 3.4, &"dtimber" if y < 15 else DARK_METAL)
	for i in 26:
		var t := i / 25.0
		h.ball(lerpf(-22.0, -24.0, t), 12.0 - sin(t * PI) * 8.0, lerpf(-8.0, 14.0, t), 0.9, 0.9, 0.9, DARK_METAL if i % 2 else &"rust")
	for i2 in 80:
		var a := i2 * 0.4
		h.dot(20 + roundi(cos(a) * (5.0 + i2 * 0.05)), i2 / 30, -8 + roundi(sin(a) * (5.0 + i2 * 0.05)), &"rope")
	h.keep(28, 20)


# ------------------------------------------------------------------ what a lord sits before

static func _prow(h: SiteShapes.Hand, wide: int) -> void:
	var a := wide / 2
	for u in range(-a, a + 1):                                  # the earth it stands in, steps and stones in it
		for v in range(-34, 20):
			var side := absf(float(u)) / a
			var top := int((1.0 - pow(side, 2.2)) * 24.0 * clampf(1.0 - (v + 34.0) / 54.0, 0.0, 1.0) + _n(u / 5, v / 5, 21) * 4.0) - 2
			if top > 0:
				h.box(u, 0, v, u, top, v, &"ddirt" if _n(u / 4, v / 4, 23) > 0.3 else &"drock")
	for v2 in range(-34, 31):                                   # the hull: full at the wall, drawn in to the stem
		var t := (v2 + 34.0) / 64.0
		var gun := 40 + int(pow(t, 3.0) * 26.0)
		var keel := 6 + int(pow(t, 4.0) * 26.0)
		for y in range(keel, gun + 1):
			var f := float(y - keel) / maxf(1.0, gun - keel)
			var w := 30.0 * sqrt(maxf(0.0, 1.0 - t * t)) * (0.18 + 0.82 * sqrt(f)) + 1.2
			for s: int in [-1, 1]:
				var u2 := s * roundi(w)
				h.box(u2 - s * 2, y, v2, u2, y, v2, &"dtimber" if (y - keel) % 6 == 0 else &"dplank")
				if (y - keel) % 6 == 3 and posmod(v2, 7) == 0:
					h.dot(u2 + s, y, v2, DARK_METAL)
		var wg := roundi(30.0 * sqrt(maxf(0.0, 1.0 - t * t)) + 1.2)
		h.box(-wg - 1, gun, v2, -wg + 2, gun + 2, v2, &"dtimber")
		h.box(wg - 2, gun, v2, wg + 1, gun + 2, v2, &"dtimber")
	for y2 in range(4, 88):                                     # the stem, and the horse it carries
		var lean := 29.0 + sin(clampf((y2 - 30.0) / 58.0, 0.0, 1.0) * PI * 0.75) * 9.0
		h.ball(0.0, y2, lean, 3.0, 1.0, 4.0, &"dtimber")
		if y2 > 40 and y2 % 4 < 2:
			h.box(-1, y2, int(lean) + 4, 1, y2, int(lean) + 4, WARM_METAL)
	h.ball(0.0, 89.0, 40.0, 4.0, 5.0, 9.0, &"dtimber")
	h.ball(0.0, 85.0, 48.0, 3.0, 3.4, 5.0, &"dtimber")
	for s2: int in [-1, 1]:
		h.ball(s2 * 3.6, 91.0, 41.0, 1.2, 1.6, 1.6, WARM_METAL)
		h.box(s2 * 2, 93, 33, s2 * 3, 98, 35, &"dtimber")
	for y3 in range(70, 95, 3):
		h.box(-1, y3, 26 + (y3 - 70) / 6, 1, y3 + 1, 30 + (y3 - 70) / 6, &"rug")
	for k in 4:                                                 # the shields of those who rowed him here
		var v4 := -26 + k * 12
		var t4 := (v4 + 34.0) / 64.0
		var w4 := 30.0 * sqrt(1.0 - t4 * t4) + 3.0
		for s3: int in [-1, 1]:
			if h.wants:
				h.shield(Vector3(s3 * w4, 36.0, v4), Vector3(s3, 0.0, 0.0), 7.5, &"rug", &"linen")
				continue
			for y4 in range(-7, 8):
				for z4 in range(-7, 8):
					var d := Vector2(y4, z4).length()
					if d <= 7.0:
						h.dot(s3 * roundi(w4 + (2.0 if d < 2.0 else 0.0)), 36 + y4, v4 + z4, WARM_METAL if d < 2.2 or d > 6.0 else (&"rug" if (k + (1 if y4 * z4 > 0 else 0)) % 2 else &"linen"))
	for s4: int in [-1, 1]:
		h.lamp("braziers", h.at(s4 * 34.0, 34.0, 18.0))
	h.keep(a, 34)
