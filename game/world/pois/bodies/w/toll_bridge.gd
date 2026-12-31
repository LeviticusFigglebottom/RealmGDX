extends RefCounted
## What makes one of the country's bridges a toll bridge (the bridge itself is the road's own): a gate-tower astride the
## way in, its arch as wide as the road, a chamber over it with a lit window; the keeper's booth with its hatch and
## counter, the board of rates by legs and wheels, the iron-bound chest, a bench for who must wait; at the far end two
## capped pillars with the lord's colours. The road runs along Z through the middle; +Z is the side travellers come from.
## The pole is a part of its own. With no bridge from worldgen it brings a humped one over a brook.

const D := preload("res://world/pois/bodies/w/w_draw.gd")
const PAST := 5.95          # the booth, its landing and stair reach so far past the gate


static func _lane(spec: Dictionary) -> float:
	return D.measure(spec, "lane_half", 1.75, 1.25, 2.75)


static func _span(spec: Dictionary) -> float:
	return D.span_half(spec)


## Belorgard's own: a gate across a road before a bridge that is not this body's. Its far end, the keeper's house and the ricks are left out;
## the number says which side the booth is on.
static func _astride(spec: Dictionary) -> float:
	return float((spec.get("extras", {}) as Dictionary).get("astride", 0.0))


## Where the gate stands on the bank.
static func _tz(spec: Dictionary) -> float:
	if _astride(spec) != 0.0:
		return PoiBody.ASTRIDE_M
	return minf(_span(spec) + 2.75 + 0.5 * floorf(D.of_seed(spec, 8) * 3.999), PoiBody.half_of("toll_bridge").y - PAST)  # theme-lint: ok (its own kind id)


## The booth's side of the road: as the seed has it, unless the land rises into it there and does so less on the other.
static func _side(spec: Dictionary) -> float:
	if _astride(spec) != 0.0:
		return signf(_astride(spec))
	var s := 1.0 if (int(spec["seed"]) & 1) == 0 else -1.0
	var here := _booth_land(spec, s)
	return -s if here > 0.25 and _booth_land(spec, -s) < here else s


## How far the land stands over the road at the booth, on that side.
static func _booth_land(spec: Dictionary, side: float) -> float:
	return PoiBody.land_at(spec, side * (_lane(spec) + 3.0), _tz(spec) + 3.6)


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var lane := _lane(spec)
	var span := _span(spec)
	var side := _side(spec)
	var tz := _tz(spec)
	if is_nan(D.water(spec)):
		D.hump(c, lane, span, lerpf(0.75, 1.4, D.of_seed(spec, 9)), 8.5)
	match int(D.of_seed(spec, 1) * 2.999):
		0:
			_tower(c, lane, tz, side)
		1:
			_twins(c, lane, tz, D.of_seed(spec, 2) < 0.5)
		_:
			_timber_gate(c, lane, tz, side)
	_booth(c, spec, side * (lane + 3.0), tz + 3.6, side, D.of_seed(spec, 3))
	if not is_nan(D.water(spec)) and int(spec.get("rev", RegionSwitch.GROUNDED)) >= RegionSwitch.GROUNDED:
		_wings(c, lane, span, tz)
	D.act(c, "toll", side * (lane + 0.7), tz + 3.6, side * PI * 0.5)
	D.person(c, "keeper", side * (lane + 3.0), tz + 3.7, -side * PI * 0.5, 0.125)
	_rest(c, side, lane, tz)
	if _astride(spec) != 0.0:
		_board(c, side * (lane + 1.4), tz + 5.9)
		D.own_thing(c, spec, [Vector2(side * 7.4, tz - 1.2)])
		return
	_board(c, -side * (lane + 1.4), tz + 3.0)
	D.box(c, "plank", -side * (lane + 2.6) - 1.0, 0.375, tz + 4.6, -side * (lane + 2.6) + 1.0, 0.5, tz + 5.0)
	for s: float in [-0.8, 0.7]:
		D.box(c, "timber", -side * (lane + 2.6) + s, 0.0, tz + 4.6, -side * (lane + 2.6) + s + 0.125, 0.375, tz + 5.0)
	if D.of_seed(spec, 4) < 0.5 and tz + 7.2 < c.half.y:
		D.hitch(c, -side * (lane + 2.6), tz + 6.4, 2.5)
	# Where the keeper lives: a house on either bank and either side, or none but his chamber.
	var home := int(D.of_seed(spec, 5) * 3.999)
	if home < 3:
		var hs := side if home == 1 else -side
		var hz := tz + c.rrange(-0.4, 0.8) if home == 0 else -span - c.rrange(4.0, 6.0)
		D.put(c, "hut", hs * (lane + 4.4), D.within(c, hz, 2.4), [0, 2, 1][home], {"w": c.rrange(3.0, 3.6), "d": c.rrange(3.2, 4.2), "h": c.rrange(2.1, 2.6), "walls": ["culture", "stone", "log"][int(D.of_seed(spec, 6) * 2.999)],
			"chimney": true, "windows": 2, "roof": ["gable", "hip"][int(D.of_seed(spec, 7) * 1.999)]})
	D.own_thing(c, spec, [Vector2(-side * 6.6, D.within(c, tz + 4.4, 1.8)), Vector2(side * 6.8, -span - 3.0), Vector2(-side * 6.4, D.within(c, -span - 8.0, 1.8)), Vector2(side * 6.8, tz - 1.2)])
	# What the bank has gathered: a rick, a pile of beams for the next flood, a dead tree, somebody's cart.
	for q in 1 + int(D.of_seed(spec, 11) * 2.999):
		for _t in 10:
			var gx := (1.0 if c.r01() < 0.5 else -1.0) * c.rrange(lane + 3.0, 7.0)
			var gz := D.within(c, span + c.rrange(2.5, 9.0), 1.9) * (1.0 if c.r01() < 0.5 else -1.0)
			if c.is_free(gx, gz, 1.8, 1.8):
				D.put(c, ["haystack", "logpile", "deadtree", D.CART][(q + int(D.of_seed(spec, 12) * 3.999)) % 4], gx, gz)
				break
	# The far pillars.
	for s2: float in [-1.0, 1.0]:
		var x := s2 * (lane + 0.7)
		D.box(c, "stone", x - 0.5, 0.0, -span - 3.0, x + 0.5, 2.5, -span - 2.0, "courses")
		D.box(c, "stone2", x - 0.625, 2.5, -span - 3.125, x + 0.625, 2.75, -span - 1.875)
		D.rod(c, "timber", Vector3(x, 2.75, -span - 2.5), Vector3(x, 5.5, -span - 2.5), 1)
		if c.state != "ruined":
			D.box(c, "cloth", x + 0.125, 4.4, -span - 2.5, x + 1.0, 5.4, -span - 2.375)
	if is_nan(D.water(spec)):                                # over the country's bridge the way in is the road itself
		D.way(c, spec, 1.5)


## The rest of the pole: a fork over the road from its post.
static func _rest(c: PoiCanvas, side: float, lane: float, tz: float) -> void:
	D.box(c, "timber", -side * (lane + 0.4) - 0.125, 0.0, tz + 2.4, -side * (lane + 0.4) + 0.125, 1.0, tz + 2.65)
	D.box(c, "timber", side * (lane + 0.45) - 0.25, 0.0, tz + 2.3, side * (lane + 0.45) + 0.25, 1.375, tz + 2.75)


## From the gate to the bridge's parapets a wall on either side: whoever will over the water goes through the arch.
static func _wings(c: PoiCanvas, lane: float, span: float, tz: float) -> void:
	for s: float in [-1.0, 1.0]:
		D.box(c, "stone", s * (lane + 0.75) - 0.25, -0.5, span - 0.25, s * (lane + 0.75) + 0.25, 1.375, tz, "courses")
		D.box(c, "stone2", s * (lane + 0.75) - 0.375, 1.375, span - 0.25, s * (lane + 0.75) + 0.375, 1.5, tz)


static func _tower(c: PoiCanvas, lane: float, z: float, side: float) -> void:
	var hw := lane + 1.375 + 0.25 * float(c.rint(0, 2))
	var hd := 1.5 + 0.25 * float(c.rint(0, 2))
	var top := 5.1 + 0.375 * float(c.rint(0, 3))
	D.box(c, "stone", -hw, 0.0, z - hd, hw, top, z + hd, "courses")
	D.arch(c, 0.0, z - hd - 0.1, z + hd + 0.1, lane * 2.0 + 0.25, 3.6)
	# The chamber: hollow, windows on the road both ways, jettied in timber under a steep roof.
	D.box(c, "timber", -hw - 0.25, top - 1.5, z - hd - 0.25, hw + 0.25, top - 1.25, z + hd + 0.25)
	D.box(c, "wall", -hw - 0.125, top - 1.25, z - hd - 0.125, hw + 0.125, top + 1.0, z + hd + 0.125)
	D.cut(c, -hw + 0.25, top - 1.25, z - hd + 0.25, hw - 0.25, top + 1.0, z + hd - 0.25)
	for s: float in [-1.0, 1.0]:
		var zz := z + s * (hd + 0.125) - (0.125 if s > 0.0 else 0.0)
		for x: float in [-hw - 0.125, -hw * 0.45, hw * 0.45, hw]:
			D.box(c, "timber", x, top - 1.25, zz, x + 0.125, top + 1.0, zz + 0.125)
		for x2: float in [-hw * 0.72, 0.0, hw * 0.72]:
			D.box(c, "pane" if D.alive(c) else "dark", x2 - 0.25, top - 0.5, zz, x2 + 0.25, top + 0.25, zz + 0.125)
			D.box(c, "timber", x2 - 0.0625, top - 0.5, zz, x2 + 0.0625, top + 0.25, zz + 0.125)
	if c.state != "ruined":
		var t := 0
		while true:
			var iz := float(t) * 0.14
			if hd + 0.5 - iz < 0.1:
				break
			D.box(c, "roof", -hw - 0.5 + iz * 0.45, top + 1.0 + float(t) * 0.17, z - hd - 0.5 + iz, hw + 0.5 - iz * 0.45, top + 1.25 + float(t) * 0.17, z + hd + 0.5 - iz)
			t += 1
	# The keeper's ladder to the chamber's trap.
	for e: float in [-0.25, 0.25]:
		D.rod(c, "timber", Vector3(side * (hw + 0.375), 0.0, z + e), Vector3(side * (hw + 0.375), top - 1.5, z + e), 1)
	for q in 14:
		D.rod(c, "timber", Vector3(side * (hw + 0.375), 0.25 + 0.25 * float(q), z - 0.25), Vector3(side * (hw + 0.375), 0.25 + 0.25 * float(q), z + 0.25), 1)
	D.box(c, "timber", side * (hw + 0.375) - 0.375, top - 1.75, z - 0.375, side * (hw + 0.375) + 0.125, top - 1.625, z + 0.375)
	# The lord's arms over the arch, a lantern in the passage.
	D.box(c, "cloth", -0.5, 3.75, z + hd, 0.5, 4.0 + 0.125, z + hd + 0.125)
	D.box(c, D.BRIGHT, -0.25, 3.75, z + hd, 0.25, 4.0, z + hd + 0.25)
	if D.alive(c):
		D.glow(c, Vector3(0.0, 2.9, z), "lamp", 1.4, 7.0)
		D.glow(c, Vector3(0.0, top + 0.1, z + hd + 0.5), "lamp", 1.0, 7.0)
	c.add_struct(c.vi(-hw), c.vk(z - hd), c.vi(hw), c.vk(z + hd), c.gy, c.vy(top + 3.0), 0.45)
	c.take(0.0, z, hw + 1.1, hd + 0.4)


## Two towers, one each side of the road, round or square, and a boarded walk from head to head.
static func _twins(c: PoiCanvas, lane: float, z: float, is_round: bool) -> void:
	var r := c.rrange(10.0, 12.5)
	for s: float in [-1.0, 1.0]:
		var top := c.rrange(5.2, 7.0)
		var i := c.vi(s * (lane + 0.4 + r * 0.125))
		var k := c.vk(z)
		if is_round:
			c.ring("stone", i, k, r, r - 3.0, c.gy, c.vy(top))
			c.cone("roof", i, k, c.vy(top) + 1, int(r * 1.5), r + 2.0, 0.6)
		else:
			c.ring("stone", i, k, r - 1.0, r - 4.0, c.gy, c.vy(top), 4)
			c.cone("roof", i, k, c.vy(top) + 1, int(r * 1.2), r + 1.0, 0.6, 4)
		for w in 2:
			c.clear(i - 1, c.vy(2.0 + float(w) * 1.75), k + int(r) - 4, i + 1, c.vy(2.75 + float(w) * 1.75), k + int(r) + 1)
		D.cut(c, s * (lane + 0.4 + r * 0.125) - 0.45, 0.0, z - r * 0.125 - 0.2, s * (lane + 0.4 + r * 0.125) + 0.45, 2.0, z - r * 0.125 + 0.5)
		c.add_struct(i - int(r), k - int(r), i + int(r), k + int(r), c.gy, c.vy(top), 0.6)
		c.take(s * (lane + 0.4 + r * 0.125), z, r * 0.125 + 0.2, r * 0.125 + 0.2)
	D.box(c, "timber", -lane - 0.75, 4.0, z - 0.75, lane + 0.75, 4.25, z + 0.75, "bands")
	for zz: float in [z - 0.75, z + 0.625]:
		D.box(c, "plank", -lane - 0.75, 4.25, zz, lane + 0.75, 5.0, zz + 0.125)
	if D.alive(c):
		D.glow(c, Vector3(0.0, 3.8, z), "lamp", 1.4, 7.0)


## A gate of whole trunks with a roof along its beam, and a watchman's box up one of its posts.
static func _timber_gate(c: PoiCanvas, lane: float, z: float, side: float) -> void:
	var hv := c.rrange(3.9, 4.9)
	for s: float in [-1.0, 1.0]:
		for q: float in [-0.7, 0.45]:
			D.box(c, "timber", s * (lane + 0.75) - 0.25, 0.0, z + q, s * (lane + 0.75) + 0.25, hv, z + q + 0.375)
		D.box(c, "stone", s * (lane + 0.75) - 0.5, 0.0, z - 1.0, s * (lane + 0.75) + 0.5, 0.5, z + 1.0, "courses")
		D.rod(c, "timber", Vector3(s * (lane + 0.6), hv - 1.0, z), Vector3(s * (lane - 0.5), hv, z), 2)
	D.box(c, "timber", -lane - 1.6, hv, z - 0.5, lane + 1.6, hv + 0.375, z + 0.5, "bands")
	if c.state != "ruined":
		for t in 8:
			var w := 1.3 - float(t) * 0.17
			D.box(c, "roof", -lane - 2.0, hv + 0.375 + float(t) * 0.125, z - w, lane + 2.0, hv + 0.5 + float(t) * 0.125, z + w)
	# The box: four posts, a floor, a parapet, a ladder.
	var x := side * (lane + 2.5)
	for px: float in [-0.75, 0.625]:
		for pz: float in [-0.75, 0.625]:
			D.box(c, "timber", x + px, 0.0, z + pz, x + px + 0.125, hv + 1.6, z + pz + 0.125)
	D.box(c, "plank", x - 0.875, hv - 0.6, z - 0.875, x + 0.875, hv - 0.475, z + 0.875)
	for zz2: float in [-0.875, 0.75]:
		D.box(c, "plank", x - 0.875, hv - 0.475, z + zz2, x + 0.875, hv + 0.375, z + zz2 + 0.125)
	for t2 in 5:
		D.box(c, "roof", x - 1.2 + float(t2) * 0.24, hv + 1.6 + float(t2) * 0.125, z - 1.2 + float(t2) * 0.24, x + 1.2 - float(t2) * 0.24, hv + 1.725 + float(t2) * 0.125, z + 1.2 - float(t2) * 0.24)
	for q2 in 12:
		D.box(c, "timber", x - 0.25, 0.25 + float(q2) * 0.25, z - 1.0, x + 0.25, 0.375 + float(q2) * 0.25, z - 0.875)
	c.add_struct(c.vi(-lane - 1.6), c.vk(z - 1.0), c.vi(lane + 1.6), c.vk(z + 1.0), c.gy, c.vy(hv + 1.4), 0.6)
	c.take(0.0, z, lane + 1.6, 1.1)
	c.take(x, z, 1.1, 1.1)
	if D.alive(c):
		D.glow(c, Vector3(side * lane, hv - 0.6, z + 0.6), "lamp", 1.4, 8.0)


static func _booth(c: PoiCanvas, spec: Dictionary, x: float, z: float, side: float, u: float) -> void:
	var hw := 1.4
	D.box(c, "plank", x - hw, 0.0, z - hw, x + hw, 2.3, z + hw, "bands")
	D.cut(c, x - hw + 0.125, 0.125, z - hw + 0.125, x + hw - 0.125, 2.3, z + hw - 0.125)
	for sx: float in [-hw, hw - 0.25]:
		for sz: float in [-hw, hw - 0.25]:
			D.box(c, "timber", x + sx, 0.0, z + sz, x + sx + 0.25, 2.3, z + sz + 0.25)
	# The hatch to the road, its counter and shutter; the door behind.
	var fx := x - side * hw
	D.cut(c, minf(fx, fx + side * 0.25), 1.0, z - 0.75, maxf(fx, fx + side * 0.25), 2.0, z + 0.75)
	D.box(c, "timber", minf(fx - side * 0.375, fx + side * 0.25), 0.875, z - 0.875, maxf(fx - side * 0.375, fx + side * 0.25), 1.0, z + 0.875)
	D.cut(c, x - 0.45, 0.125, z + hw - 0.125, x + 0.45, 2.0, z + hw)
	if c.state != "ruined":
		for t in 9:
			var w := hw + 0.375 - float(t) * 0.2
			var along := 0.45 if u < 0.33 else (1.0 if u < 0.66 else 0.0)       # hipped, a pyramid, or a plain gable
			var wx := hw + 0.375 - float(t) * 0.2 * along
			D.box(c, "roof", x - wx, 2.3 + float(t) * 0.17, z - w, x + wx, 2.5 + float(t) * 0.17, z + w)
		D.box(c, "plank", minf(fx - side * 0.75, fx), 2.0, z - 0.75, maxf(fx - side * 0.75, fx), 2.125, z + 0.75)
	var full := D.alive(c) and not D.looted(spec)
	D.box(c, "timber", x + side * 0.5 - 0.375, 0.125, z - 1.1, x + side * 0.5 + 0.375, 0.625, z - 0.6)
	D.box(c, D.METAL, x + side * 0.5 - 0.375, 0.625, z - 1.1, x + side * 0.5 + 0.375, 0.75 if full else 0.625 + 0.125, z - 0.6)
	if full:
		for q in 3 + 2 * int(D.did(spec, "toll")):
			D.box(c, D.BRIGHT, fx + side * 0.05 - 0.0625, 1.0, z - 0.6 + float(q) * 0.25, fx + side * 0.05 + 0.0625, 1.125 + 0.125 * float(q % 2), z - 0.475 + float(q) * 0.25)
		D.glow(c, Vector3(x, 1.8, z), "lamp", 1.0, 5.0)
	c.add_struct(c.vi(x - hw), c.vk(z - hw), c.vi(x + hw), c.vk(z + hw), c.gy, c.vy(3.8), 0.9)
	c.take(x, z, hw + 0.4, hw + 0.4)
	_sill(c, spec, x, z + hw, side)


## Under its door: a sill of stone, and where the land falls a landing with a stair along the back wall, away from the road, a
## voxel a step (0.25 m holds the hero), down to the ground as it lies there.
static func _sill(c: PoiCanvas, spec: Dictionary, x: float, z: float, side: float) -> void:
	var deep := 0.875                                                  # of the landing, behind the wall
	var edge := side * (c.half.x - 0.2)
	var fall := -minf(PoiBody.land_at(spec, x, z + deep), PoiBody.land_at(spec, edge, z + deep * 0.5))
	var down := int(ceilf(fall * PoiCanvas.INV))                         # voxels from the floor to the land where a long stair ends
	var i0 := c.vi(x - 0.625)
	var i1 := c.vi(x + 0.625) - 1
	var k0 := c.vk(z)
	var k1 := c.vk(z + deep) - 1
	var base := maxi(c.gy - down - 4, 1)
	if down <= 1:
		c.fill("stone2", i0, c.gy, k0, i1, c.gy, c.vk(z + 0.375) - 1)
		c.take(x, z + 0.4, 0.7, 0.5)
		return
	c.courses("stone", i0, base, k0, i1, c.gy, k1)
	var room := int((c.half.x - absf(x) - 0.625) * PoiCanvas.INV)          # voxels to the edge of its ground
	var at := i1 + 1 if side > 0.0 else i0 - 1
	var gone := 0.0
	var each := clampf(float(room) / float(down), 1.0, 1.5)              # 0.19 m a tread; steeper where there is no room for it
	for n in down:
		var a := at + int(side) * int(gone)
		gone += each
		var b := at + int(side) * (int(gone) - 1)
		if float(c.gy - 1 - n) < float(c.gy) + PoiBody.land_at(spec, (float(b - c.cx) + 0.5) * PoiCanvas.S, z + deep * 0.5) * PoiCanvas.INV - 1.0:
			break                                                        # it has met the ground
		c.fill("stone2" if n % 2 == 0 else "stone", mini(a, b), base, k0, maxi(a, b), c.gy - 1 - n, k1)
	var w := (1.25 + gone * PoiCanvas.S) * 0.5
	c.take(x + side * (w - 0.625), z + deep * 0.5, w, deep * 0.5)


## The rates, painted so that nobody need read: a man, a horse, a wheel, each with its coins.
static func _board(c: PoiCanvas, x: float, z: float) -> void:
	for s: float in [-0.75, 0.625]:
		D.box(c, "timber", x + s, 0.0, z, x + s + 0.125, 2.4, z + 0.125)
	D.box(c, "plank", x - 0.75, 0.9, z, x + 0.75, 2.25, z + 0.125)
	if c.state == "ruined":
		return
	for q in 3:
		var y := 1.875 - float(q) * 0.375
		D.box(c, "bone", x - 0.6, y, z + 0.125, x - 0.6 + 0.125 * float(q + 1), y + 0.25, z + 0.25)
		for g in q + 1:
			D.box(c, D.BRIGHT, x + 0.1 + float(g) * 0.2, y, z + 0.125, x + 0.2 + float(g) * 0.2, y + 0.125, z + 0.25)
	c.take(x, z, 0.9, 0.3)


## The pole: down across the road, up on its post for who has paid.
static func parts(spec: Dictionary) -> Array:
	if String(spec["state"]) in ["ruined", "abandoned"] or D.did(spec, "mo_bar"):      # (whoever has minded it once has it from his moment)
		return []
	var side := _side(spec)
	var ln := _lane(spec) * 2.0 + 1.6
	return [{"id": "pole", "at": Vector3(side * (_lane(spec) + 0.45), 1.375, _tz(spec) + 2.5), "axis": Vector3(0, 0, 1), "half": Vector3(ln, ln, 0.5), "motion": "still"}]


static func draw_part(_id: String, c: PoiCanvas, spec: Dictionary) -> void:
	var side := int(_side(spec))
	var up := D.did(spec, "toll") or _astride(spec) != 0.0      # over the town's own road folk go all day: down it would stop them all
	for t in int((_lane(spec) * 2.0 + 1.0) * PoiCanvas.INV):
		var i := c.cx - (0 if up else side * t)
		var y := c.gy + (t if up else 0)
		c.fill("bone" if (t / 5) % 2 == 0 else "cloth", i, y, c.cz, i, y, c.cz)
	if up:
		c.fill("stone", c.cx - 1, c.gy - 5, c.cz - 1, c.cx + 1, c.gy - 1, c.cz + 1)
	else:
		c.fill("stone", c.cx + side, c.gy - 2, c.cz - 1, c.cx + side * 5, c.gy + 1, c.cz + 1)
