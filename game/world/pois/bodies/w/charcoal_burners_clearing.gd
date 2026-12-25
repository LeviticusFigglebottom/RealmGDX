extends RefCounted
## The charcoal burners' clearing: a ring of black ground with the clamps at every stage of their week: one being built,
## its billets still bare round the stake, one or two smoking under their turf with ladders and a ring of vents, one
## raked open. Hurdles stand to windward, the burners' turf hut by the edge with its one-legged stool, cordwood and sacks.
## Who lent a hand sees more sacks by the opened clamp.

const D := preload("res://world/pois/bodies/w/w_draw.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	D.patch(c, "ash", 0.0, 0.0, 10.5, 9.5)
	D.patch(c, "char", 0.5, -0.5, 8.0, 7.0)
	c.take(0.0, 9.6, 1.5, 2.6)                                     # the way in
	var stages: Array = ["built", "burning", "open", "burning"] if c.r01() < 0.5 else ["built", "burning", "open"]
	var first := c.rint(0, stages.size() - 1)
	for q in stages.size():
		# A corner each, so that nobody has to climb a clamp to come in.
		var a := (PI * 0.25 if stages.size() == 4 else PI / 6.0) + float((q + first) % stages.size()) * TAU / float(stages.size()) + c.rrange(-0.12, 0.12)
		var at := Vector2(cos(a) * 5.6, sin(a) * 4.9)
		var r := c.rrange(2.0, 2.6)
		match String(stages[q]):
			"built":
				_built(c, at, r)
			"open":
				_open(c, at, r, spec)
			_:
				_burning(c, at, r, false)
	_hut(c, -9.6 if c.r01() < 0.5 else 9.6, c.rrange(-8.8, -8.0))
	for q2 in c.rint(3, 4):
		for _t in 14:
			var b := c.rrange(0.0, TAU)
			var p := Vector2(cos(b) * 11.0, sin(b) * 9.8)
			if p.y < 7.0 and c.is_free(p.x, p.y, 1.5, 1.2):
				if q2 == 0:
					D.put(c, "sawhorse", p.x, p.y)
				else:
					D.put(c, "logpile", p.x, p.y, 0, {"len": 2.2, "rows": c.rint(2, 4)})
				break
	for q3 in 6:
		var b2 := c.rrange(0.0, TAU)
		var p2 := Vector2(cos(b2) * 12.0, sin(b2) * 11.0)
		if c.is_free(p2.x, p2.y, 0.5, 0.5):
			D.put(c, "stumps", p2.x, p2.y)
	D.own_thing(c, spec, [Vector2(-9.6, 6.4), Vector2(9.8, 6.0), Vector2(-4.0, 9.6), Vector2(4.2, 9.8)])
	D.put(c, "fire", 0.3, 0.6)
	D.tool(c, 1.6, 1.4, "plank", 1.9)
	D.barrow(c, -2.4, 0.5, "char" if D.alive(c) else "")
	D.act(c, "help", -0.5, 1.9, PI)
	D.way(c, spec)


## A stake, billets leaning round it in two tiers, a gap still to be filled; the turf lies cut beside.
static func _built(c: PoiCanvas, at: Vector2, r: float) -> void:
	var i := c.vi(at.x)
	var k := c.vk(at.y)
	D.rod(c, "timber", Vector3(at.x, 0.0, at.y), Vector3(at.x, r + 0.9, at.y), 2)
	var open := c.rrange(0.0, TAU)
	for dk in range(-int(r * 8.0), int(r * 8.0) + 1):
		for di in range(-int(r * 8.0), int(r * 8.0) + 1):
			var d := sqrt(float(di * di + dk * dk)) / (r * 8.0)
			if d > 1.0 or d < 0.07:
				continue
			var a := atan2(float(dk), float(di))
			var in_gap := absf(wrapf(a - open, -PI, PI))
			# Two tiers of billets set on end; the upper one is only begun, and a wedge of the lower still open.
			var tier := 0 if d > 0.6 else (1 if in_gap > 1.3 else 0)
			if in_gap < 0.42 and d > 0.2:
				continue
			var hv := (8.0 if tier == 0 else 15.0) + floorf((1.0 - d) * 2.0) * 2.0
			var billet := int((a + PI) * maxf(d * r * 8.0, 2.0) / 2.2)
			hv = floorf(hv * 0.25) * 4.0 + floorf(c.h(billet / 4, 3, 6) * 2.0)
			var role: String = ["bark", "deadwood", "bark", "timber"][posmod(billet, 4)]
			c.fill(role, i + di, c.gy, k + dk, i + di, c.gy + int(hv) - 1, k + dk)
			c.fill("plank", i + di, c.gy + int(hv), k + dk, i + di, c.gy + int(hv), k + dk)
	for q2 in 4:
		D.box(c, "ground", at.x + r + 0.2, 0.125 * float(q2), at.y - 0.5, at.x + r + 1.0, 0.125 * float(q2 + 1), at.y + 0.4)
	c.take(at.x, at.y, r + 0.9, r + 0.4)


static func _burning(c: PoiCanvas, at: Vector2, r: float, flared: bool) -> void:
	var i := c.vi(at.x)
	var k := c.vk(at.y)
	var hv := r * 0.95
	if flared or not D.alive(c):
		c.blob("char", Vector3(i, c.gy - 1, k), Vector3(r * 8.0, hv * 3.5, r * 8.0), 0.35)
		c.blob("ash", Vector3(i + 4, c.gy, k - 3), Vector3(r * 5.0, hv * 2.5, r * 5.0), 0.4, true)
		c.take(at.x, at.y, r, r)
		return
	# Turf laid like slates over the earth, sooty towards the vent.
	c.blob("soil", Vector3(i, c.gy - 1, k), Vector3(r * 8.0, hv * 8.0, r * 8.0), 0.05)
	for kk in range(k - int(r * 8.0) - 1, k + int(r * 8.0) + 2):
		for ii in range(i - int(r * 8.0) - 1, i + int(r * 8.0) + 2):
			var t := c.vol.get_column_top(ii, kk)
			if t <= c.gy or Vector2(ii - i, kk - k).length() > r * 8.0 + 1.0:
				continue
			var up := float(t - c.gy) / (hv * 8.0)
			var n := c.h(ii / 3, kk / 3, t / 3)
			c.fill("char" if up > 0.86 or n < up * 0.35 else ("soil" if n < 0.8 else ("ground" if n < 0.9 else "moss")), ii, t, kk, ii, t, kk)
	var top := c.gy + int(hv * 8.0)
	c.fill("char", i - 1, top - 3, k - 1, i + 1, top, k + 1)
	c.fill("ember", i, top, k, i, top, k)
	for q in 7:
		var a := float(q) * TAU / 7.0
		var vi2 := i + int(cos(a) * r * 6.2)
		var vk2 := k + int(sin(a) * r * 6.2)
		var ty := c.vol.get_column_top(vi2, vk2)
		c.fill("ember" if q % 2 == 0 else "char", vi2, ty, vk2, vi2, ty, vk2)
	D.glow(c, Vector3(at.x, hv + 0.4, at.y), "ember", 1.0, 6.0)
	c.hook("smoke", Vector3(at.x, hv + 0.2, at.y))
	# The burner's ladder: a notched trunk against the slope.
	var la := at.angle() + c.rrange(-0.9, 0.9)          # on the outer side: the middle stays clear
	var f := Vector3(at.x + cos(la) * (r + 0.7), 0.0, at.y + sin(la) * (r + 0.7))
	var h := Vector3(at.x + cos(la) * r * 0.35, hv + 0.3, at.y + sin(la) * r * 0.35)
	var across := Vector3(-sin(la), 0.0, cos(la)) * 0.25
	D.rod(c, "timber", f + across, h + across, 1)
	D.rod(c, "timber", f - across, h - across, 1)
	for s in 6:
		var m := f.lerp(h, (float(s) + 0.5) / 6.0)
		D.rod(c, "plank", m + across, m - across, 1)
	# Hurdles to windward.
	var w0 := Vector2(at.x - r - 1.0, at.y - r * 0.8)
	D.wattle(c, w0, Vector2(at.x - r - 1.1, at.y + r * 0.5), 1.4)
	D.wattle(c, w0, Vector2(at.x - r * 0.2, at.y - r - 1.0), 1.4)
	c.take(at.x, at.y, r + 0.8, r + 0.8)


static func _open(c: PoiCanvas, at: Vector2, r: float, spec: Dictionary) -> void:
	var i := c.vi(at.x)
	var k := c.vk(at.y)
	c.blob("char", Vector3(i, c.gy - 1, k), Vector3(r * 7.5, r * 3.2, r * 7.5), 0.25)
	for q in 5:
		var a := c.rrange(0.0, TAU)
		c.blob("soil", Vector3(i + cos(a) * r * 8.5, c.gy - 1, k + sin(a) * r * 8.5), Vector3(6, 3, 5), 0.4, true)
	for q2 in 6:
		var a2 := c.rrange(0.0, TAU)
		var d := c.rrange(0.2, 0.9) * r
		var p := Vector3(at.x + cos(a2) * d, 0.0, at.y + sin(a2) * d)
		var t := float(c.vol.get_column_top(c.vi(p.x), c.vk(p.z)) - c.gy) * PoiCanvas.S
		D.rod(c, "dark", Vector3(p.x, maxf(t, 0.0), p.z), Vector3(p.x + c.rrange(-0.6, 0.6), maxf(t, 0.0) + 0.1, p.z + c.rrange(-0.6, 0.6)), 1)
	D.tool(c, at.x + 0.7, at.y + 0.6, D.METAL, 1.7, 0.25)
	if D.alive(c) and not D.looted(spec):
		for q3 in 5 + 3 * int(D.did(spec, "help")) - int(D.did(spec, "buy")):
			var x := at.x - 1.2 + float(q3 % 4) * 0.6
			var y := 0.0 if q3 < 4 else 0.625
			D.box(c, "canvas", x, y, at.y + r + 0.2, x + 0.5, y + 0.625, at.y + r + 0.7)
			D.box(c, "char", x + 0.125, y + 0.625, at.y + r + 0.325, x + 0.375, y + 0.75, at.y + r + 0.575)
		D.act(c, "buy", at.x, at.y + r + 1.3, PI)
	c.take(at.x, at.y, r + 0.4, r + 0.9)


## A cone of poles under turf, its door to the clamps; the stool with one leg, on which nobody falls asleep.
static func _hut(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var r := 2.2
	var hv := 3.1
	if c.state == "ruined":
		c.blob("soil", Vector3(i, c.gy - 1, k), Vector3(r * 7.0, 5, r * 7.0), 0.4)
	else:
		D.drum(c, "soil", i, k, c.gy, c.vn(hv), r * 8.0 + 1.0, 1.5, 0, 2)
		for q in 9:                                                        # tufts that took root in it
			var a := c.rrange(0.0, TAU)
			var t := c.rrange(0.1, 0.7)
			var rr := lerpf(r * 8.0 + 1.0, 1.5, t)
			c.blob("moss", Vector3(i + cos(a) * rr, c.gy + t * float(c.vn(hv)), k + sin(a) * rr), Vector3(3.2, 2.2, 3.2), 0.3, true)
		_hollow(c, i, k, r * 8.0 - 2.0, c.vn(hv) - 7)
		for a2: float in [0.3, 1.4, 2.5, 3.6, 4.7, 5.8]:
			D.rod(c, "timber", Vector3(x + cos(a2) * (r + 0.1), 0.0, z + sin(a2) * (r + 0.1)), Vector3(x - cos(a2) * 0.35, hv + 0.5, z - sin(a2) * 0.35), 1)
		var dx := -signf(x)
		for t in 13:
			c.clear(i + int(dx * 6.0), c.gy + t, k - 4 + t / 5, i + int(dx * 19.0), c.gy + t, k + 4 - t / 5)
		D.box(c, "straw", x - dx * 1.3 - 0.5, 0.0, z - 0.9, x - dx * 1.3 + 0.5, 0.25, z + 0.9)
	c.add_struct(i - 18, k - 18, i + 18, k + 18, c.gy, c.gy + c.vn(hv), 0.4)
	c.take(x, z, r + 0.4, r + 0.4)
	var sx := x - signf(x) * 3.2
	D.box(c, "timber", sx, 0.0, z + 1.5, sx + 0.125, 0.5, z + 1.625)
	D.box(c, "plank", sx - 0.125, 0.5, z + 1.375, sx + 0.25, 0.625, z + 1.75)
	D.person(c, "burner", sx, z + 2.4)


static func _hollow(c: PoiCanvas, i: int, k: int, r0: float, hv: int) -> void:
	for t in hv:
		var r := lerpf(r0, 1.0, float(t) / float(maxi(hv - 1, 1)))
		for dk in range(-int(r), int(r) + 1):
			var w := int(sqrt(maxf(r * r - float(dk * dk), 0.0)))
			c.clear(i - w, c.gy + t, k + dk, i + w, c.gy + t, k + dk)
