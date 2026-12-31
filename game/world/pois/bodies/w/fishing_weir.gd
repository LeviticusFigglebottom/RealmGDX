extends RefCounted
## The fishing weir: two long wings of wattle in the shallows that lead the fish into a heart-shaped pound and from it
## into basket traps, a plank walk on stakes out to them, and on the bank the fisher's shed, nets on their racks, a fish
## fire, a punt drawn up. The dry bank and the way in lie at +Z, the water at -Z. `used.robbed`: the traps lie open.
## Three of a kind differ in the wings' spread, one pound or two, the side of the walk and what stands on the bank.

const D := preload("res://world/pois/bodies/w/w_draw.gd")
const BED := 1.25            # how far the stakes go down: wading depth and a foot of mud
const HALF_X := 15.0
const EDGE := 3.5            # the water's edge (m from the middle, towards the way in)


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var two := c.r01() < 0.4
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var spread := c.rrange(0.8, 1.0)
	# The walk runs straight out from where one comes; the pound lies beside its end, a second one across from it.
	var hearts: Array = [Vector2(-side * 3.1, c.rrange(-9.0, -6.4))]
	if two:
		hearts = [Vector2(-side * 3.1, c.rrange(-8.8, -6.8)), Vector2(side * c.rrange(6.4, 8.0), c.rrange(-8.0, -4.6))]
	if is_nan(D.water(spec)):
		D.pond(c, -HALF_X + 0.4, -13.4, HALF_X - 0.4, EDGE)
		if PoiSky.ice(spec):
			PoiSky.freeze(c, c.gy - 1, 0, 0, c.sx, c.vk(EDGE + 1.0))
	for h: Vector2 in hearts:
		_weir(c, h, spread * (0.55 if two else 1.0), spec)
	var goal: Vector2 = hearts[0]
	_walk(c, Vector2(goal.x + side * 3.1, EDGE + 1.0), Vector2(goal.x + side * 3.1, goal.y + 0.2))
	# The bank. Its floor is the water's own height, and the land rises from there: what stands on the bank stands on the land.
	var hx := -side * 8.6
	var up := _rise(spec)
	c.gy += up
	var from := c.hooks.size()
	var lit := c.lights.size()
	var burn := c.flames.size()
	if up == 0:
		D.patch(c, "path", 0.0, EDGE + 4.2, 10.5, 3.0)
	D.put(c, "hut", hx, 9.2, 0, {"w": c.rrange(3.4, 5.4), "d": c.rrange(2.8, 4.2), "h": c.rrange(2.0, 3.6), "walls": ["timber", "log", "culture"][c.rint(0, 2)], "windows": 2, "round": D.of_seed(spec, 81) < 0.2, "roof": "gable" if c.r01() < 0.7 else "hip"})
	_nets(c, side * 7.4, 8.8)
	if D.of_seed(spec, 82) < 0.6:
		_nets(c, side * 10.6, c.rrange(6.4, 10.6))
	D.own_thing(c, spec, [Vector2(-side * 12.4, 6.0), Vector2(side * 12.6, 11.4), Vector2(side * 6.4, 12.0), Vector2(-side * 4.4, 12.0)])
	_smoke_rack(c, side * 3.4, 9.8, spec)
	if up == 0:
		_punt(c, side * 11.0, EDGE - 0.2)
	for q in 3 + 2 * int(D.did(spec, "help")):
		_basket(c, hx + side * (3.2 + float(q) * 0.75), 6.9 + c.rrange(-0.3, 0.3), 0.0)
	D.put(c, "barrels", hx - side * 0.5, 6.4, 0, {"n": 2})
	D.lamp_post(c, goal.x + side * 4.1, EDGE + 1.2)
	D.person(c, "fisher", hx + side * 0.6, 5.6, PI)
	D.act(c, "buy", side * 3.4, 8.3)
	c.gy -= up
	if up > 0:
		var by := float(up) * PoiCanvas.S
		for q in range(from, c.hooks.size()):
			var at: Vector3 = c.hooks[q]["pos"]
			c.hooks[q]["pos"] = Vector3(at.x, maxf(PoiBody.land_at(spec, at.x, at.z), 0.0) if String(c.hooks[q]["kind"]) != "smoke" else at.y + by, at.z)
		for list: Array in [c.lights.slice(lit), c.flames.slice(burn)]:
			for one: Dictionary in list:
				one["pos"] = (one["pos"] as Vector3) + Vector3(0.0, by, 0.0)
		_stand(c, spec, up)
		_punt(c, side * 11.0, EDGE - 0.2)
		_trodden(c, spec, goal.x + side * 3.1, hx + side * 1.5, side)
	D.act(c, "help", goal.x + side * 3.1, goal.y + 1.0, -side * PI * 0.5, 0.5)
	if up == 0:
		D.way(c, spec)


## How many voxels the land behind the water's edge lies over the floor, about where the shed and the racks stand.
static func _rise(spec: Dictionary) -> int:
	if int(spec.get("rev", RegionSwitch.GROUNDED)) < RegionSwitch.GROUNDED:
		return 0
	var sum := 0.0
	for x: float in [-8.6, -3.4, 3.4, 8.6]:
		for z: float in [7.5, 10.0]:
			sum += PoiBody.land_at(spec, x, z) / 8.0
	return clampi(int(roundf(sum * PoiCanvas.INV)), 0, 14)


## A foot under all that was set `up` voxels high, where the land falls away under it.
static func _stand(c: PoiCanvas, spec: Dictionary, up: int) -> void:
	for k in range(c.vk(EDGE + 0.6), c.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
			var v := c.vol.get_voxel(i, c.gy + up, k)
			var land := c.vy(PoiBody.land_at(spec, float(i - c.cx) * PoiCanvas.S, float(k - c.cz) * PoiCanvas.S))
			if v != 0 and land < c.gy + up and c.vol.get_voxel(i, c.gy + up - 1, k) == 0:
				c.vol.fill_column(i, k, maxi(land - 3, 1), c.gy + up - 1, v)


## The ground they work on, worn into the land as it lies: from where the way comes in to the walk's foot, the shed's door, the racks and
## the punt; boards over the wet of the last of it.
static func _trodden(c: PoiCanvas, spec: Dictionary, walk: float, shed: float, side: float) -> void:
	var runs: Array = [[Vector2(0.0, c.half.y + 1.0), Vector2(0.0, 8.0), 1.15], [Vector2(0.0, 8.0), Vector2(walk, EDGE + 1.6), 1.35], [Vector2(0.0, 8.0), Vector2(shed, 7.2), 1.5],
		[Vector2(0.0, 8.0), Vector2(side * 7.4, 7.2), 1.4], [Vector2(side * 7.4, 7.2), Vector2(side * 11.0, EDGE + 1.6), 1.0], [Vector2(shed, 7.2), Vector2(walk, EDGE + 1.6), 1.0]]
	var kind := {}
	for role: String in ["ground", "rank"]:
		for id: int in c.ids(role):
			kind[id] = true
	for k in range(c.vk(EDGE + 0.6), c.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
			var p := Vector2((float(i - c.cx) + 0.5) * PoiCanvas.S, (float(k - c.cz) + 0.5) * PoiCanvas.S)
			var in_m := -INF
			for r: Array in runs:
				in_m = maxf(in_m, float(r[2]) - p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[0], r[1])))
			if in_m + (VoxelVolume.value_noise(float(i) / 7.0, float(k) / 7.0, c.seed_v + 13) - 0.5) * 1.3 < 0.0:
				continue
			var land := c.vy(PoiBody.land_at(spec, p.x, p.y))
			var t := c.vol.get_column_top(i, k)
			if t > land or t >= 0 and not kind.has(c.vol.get_voxel(i, t, k)):      # something stands there
				continue
			c.vol.fill_column(i, k, maxi(land - 5, 1), land, D.earth(c, "soil" if p.y < EDGE + 2.6 else "path", i, k))
	var z := EDGE + 1.75
	while z < EDGE + 4.4:
		var y := maxf(PoiBody.land_at(spec, walk, z), 0.0) + 0.125
		D.box(c, "plank" if int(z * 8.0) % 3 > 0 else "deadwood", walk - 0.6, y, z, walk + 0.6, y + 0.125, z + 0.25)
		z += 0.375


## Two wings from the wide mouth to the heart, the heart's rim, the trap in its point.
static func _weir(c: PoiCanvas, at: Vector2, s: float, spec: Dictionary) -> void:
	var mouth := at.y + 6.2
	for d: float in [-1.0, 1.0]:
		var bend := Vector2(at.x + d * 4.6 * s, at.y + 3.6)
		D.wattle(c, Vector2(at.x + d * 8.5 * s, mouth), bend, 0.6, 0.0, BED)
		D.wattle(c, bend, Vector2(at.x + d * 0.7, at.y + 1.9), 0.6, 0.0, BED)
		# The rim of the pound turns back on itself: what swims in does not find the gap again.
		var last := Vector2(at.x + d * 0.7, at.y + 1.9)
		for q in 9:
			var a := lerpf(0.35, PI * 0.93, float(q) / 8.0)
			var p := Vector2(at.x + d * sin(a) * 2.5, at.y + cos(a) * 2.2)
			if q > 0:
				D.wattle(c, last, p, 0.75, 0.0, BED)
			last = p
	for e: float in [-1.0, 1.0]:
		D.rod(c, "timber", Vector3(at.x + e * 0.5, -BED, at.y - 2.3), Vector3(at.x + e * 0.5, 1.6, at.y - 2.3), 2)
	D.rod(c, "timber", Vector3(at.x - 0.7, 1.4, at.y - 2.3), Vector3(at.x + 0.7, 1.4, at.y - 2.3), 1)
	if c.state == "ruined":
		return
	if D.looted(spec):
		_basket(c, at.x + 1.2, at.y - 2.4, -0.125)
		return
	if PoiSky.ice(spec):                                     # no trap under the ice (cloud WE)
		c.hook("fish", Vector3(at.x, 0.0, at.y))
		return
	# The trap hangs from its yard, half out of the water, silver in it.
	var i := c.vi(at.x)
	var k := c.vk(at.y - 2.3)
	c.fill("rope", i, c.vy(0.5), k, i, c.vy(1.4), k)
	c.taper("straw", Vector3(i, c.vy(-0.1), k + 2), Vector3(i, c.vy(-0.1), k - 9), 3.4, 1.4)
	for q2 in 4:
		c.fill("timber", i - 3, c.vy(-0.1) - 3 + q2 * 2, k - 2, i + 3, c.vy(-0.1) - 3 + q2 * 2, k - 2)
	c.hook("fish", Vector3(at.x, 0.0, at.y))


static func _basket(c: PoiCanvas, x: float, z: float, y: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	c.disc("straw", i, k, 2.6, c.vy(y), c.vy(y) + 3, 1)
	c.disc("deadwood", i, k, 2.9, c.vy(y) + 4, c.vy(y) + 4, 1)
	c.disc("straw", i, k, 1.6, c.vy(y) + 5, c.vy(y) + 7, 1)
	if PoiFine.on(c):                                             # the woven one stands in the voxels' place
		var ids := PackedInt32Array()
		var cells := PackedInt32Array()
		for r: String in ["straw", "deadwood"]:
			ids.append_array(PackedInt32Array(c.ids(r)))
		for t in range(c.vy(y), c.vy(y) + 8):
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					cells.append(PoiGem.cell(c, i + dx, t, k + dz))
		PoiFine.put(c, "basket", c.at_m(i, c.vy(y), k), PoiFine.stood(c.h(i, k, 65) * TAU, 0.05), {"r": 0.30, "h": 0.62}, ids, cells)


static func _walk(c: PoiCanvas, a: Vector2, b: Vector2) -> void:
	D.cut(c, a.x - 0.5, 0.375, minf(a.y, b.y), a.x + 0.5, 2.4, maxf(a.y, b.y))           # over the wing, where they cross
	D.box(c, "plank", a.x - 0.5, 0.375, minf(a.y, b.y), a.x + 0.5, 0.5, maxf(a.y, b.y), "fill")
	var z := a.y
	var n := 0
	while z > b.y:
		D.box(c, "deadwood" if n % 2 == 0 else "timber", a.x - 0.5, 0.375, z - 0.25, a.x + 0.5, 0.5, z - 0.125)
		if n % 4 == 0:
			for s: float in [-0.5, 0.375]:
				D.rod(c, "timber", Vector3(a.x + s, -BED, z), Vector3(a.x + s, 0.5 if s < 0.0 else 1.2, z), 1)
		if c.state == "ruined" and c.h(n, 61) < 0.4:
			D.cut(c, a.x - 0.5, 0.375, z - 0.75, a.x + 0.5, 0.5, z)
		z -= 0.5
		n += 1
	for t in 3:
		D.box(c, "plank", a.x - 0.5, 0.0, a.y + float(t) * 0.375, a.x + 0.5, 0.375 - float(t) * 0.125, a.y + 0.375 + float(t) * 0.375)


## A net hung to dry: a mesh between poles, floats along its head.
static func _nets(c: PoiCanvas, x: float, z: float) -> void:
	for q in 3:
		D.rod(c, "timber", Vector3(x - 1.75 + float(q) * 1.75, 0.0, z), Vector3(x - 1.75 + float(q) * 1.75, 2.0, z), 1)
	D.rod(c, "timber", Vector3(x - 1.9, 2.0, z), Vector3(x + 1.9, 2.0, z), 1)
	if c.state == "ruined":
		return
	for i in range(c.vi(x - 1.7), c.vi(x + 1.7)):
		var u := fposmod((float(i) - float(c.vi(x - 1.7))) / 14.0, 1.0)
		var low := 0.5 + 0.45 * sin(u * PI)
		for y in range(c.vy(low), c.vy(2.0)):
			if i % 3 == 0 or y % 3 == 0:
				c.fill("rope", i, y, c.vk(z), i, y, c.vk(z))
		if i % 6 == 0:
			c.fill("bark", i, c.vy(2.0) + 1, c.vk(z), i, c.vy(2.0) + 1, c.vk(z))
	c.take(x, z, 2.0, 0.4)


static func _smoke_rack(c: PoiCanvas, x: float, z: float, spec: Dictionary) -> void:
	D.put(c, "fire", x, z)
	for s: float in [-1.0, 1.0]:
		D.rod(c, "timber", Vector3(x + s * 1.2, 0.0, z - 0.6), Vector3(x + s * 1.0, 1.9, z), 1)
		D.rod(c, "timber", Vector3(x + s * 1.2, 0.0, z + 0.6), Vector3(x + s * 1.0, 1.9, z), 1)
	for y: float in [1.875]:
		D.rod(c, "timber", Vector3(x - 1.25, y, z), Vector3(x + 1.25, y, z), 1)
	if D.alive(c) and not D.looted(spec):
		for q in 7 - 2 * int(D.did(spec, "buy")):
			var i := c.vi(x - 0.9 + float(q) * 0.3)
			c.fill(D.METAL if q % 2 == 0 else "bone", i, c.vy(1.875) - 4, c.vk(z), i, c.vy(1.875) - 1, c.vk(z))
		c.hook("smoke", Vector3(x, 1.2, z))


## A flat boat, its nose on the bank.
static func _punt(c: PoiCanvas, x: float, z: float) -> void:
	var broken := c.state == "ruined"
	for t in 34:
		var u := float(t) / 33.0
		var zz := z - 2.4 + float(t) * 0.125
		var hw := 0.55 if u > 0.15 and u < 0.85 else 0.55 - absf(u - 0.5) * 0.45 + 0.16
		var lift := 0.25 * maxf(absf(u - 0.5) - 0.3, 0.0) * 4.0
		D.box(c, "plank", x - hw, -0.125 + lift, zz, x + hw, 0.0 + lift, zz + 0.125)
		if broken and t % 5 < 3:
			continue
		for s: float in [-1.0, 1.0]:
			D.box(c, "timber", x + s * hw - (0.125 if s > 0.0 else 0.0), lift, zz, x + s * hw + (0.0 if s > 0.0 else 0.125), 0.375 + lift, zz + 0.125)
	D.box(c, "plank", x - 0.5, 0.125, z - 0.6, x + 0.5, 0.25, z - 0.25)
	D.rod(c, "timber", Vector3(x + 0.2, 0.25, z - 1.8), Vector3(x + 0.2, 0.375, z + 2.2), 1)
