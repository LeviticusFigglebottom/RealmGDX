extends RefCounted
## The glass garden: fronds of black glass laid over by one blast, green where they are thin, and a way through them that goes
## under the greatest. Plans: rows like waves, a fan blown out from one mouth, a whirl.

const K := preload("res://world/pois/bodies/sk/shapes.gd")


## One frond: a blade that rises and is bent over towards `wind`, `wide` across, drawn out to a point.
static func frond(c: PoiCanvas, x: float, z: float, high: float, wind: float, curl: float, wide: float) -> void:
	var w := Vector2(cos(wind), sin(wind))
	var side := Vector2(-w.y, w.x)
	var glass := c.ids("glass")
	var thin := c.ids("thin")
	var n := int(high * K.INV * 1.7) + 4
	var p := Vector3(x, -0.25, z)
	var up := 0.0
	var cells := PackedInt32Array()
	var line := PackedVector3Array()
	var halves := PackedFloat32Array()
	var deep := PackedFloat32Array()
	var shades := PackedInt32Array()
	var each := maxi(floori(float(n) / clampf(high * 3.0, 5.0, 18.0)), 1)
	for s in n + 1:
		var t := float(s) / float(n)
		up = curl * t * t                                  # how far it has bent, radians off the upright
		p += Vector3(w.x * sin(up), cos(up), w.y * sin(up)) * (high + 0.25) / float(n)
		var half := wide * 0.5 * (0.55 + 0.75 * sin(PI * minf(t * 1.1 + 0.12, 1.0))) * (1.0 - 0.94 * pow(t, 3.0)) * K.INV
		var o := K.at(c, p.x, p.y, p.z)
		var thick := 2 if t < 0.35 and high > 2.0 else 1
		if posmod(s, each) == 0 or s == n:
			line.append(o)
			halves.append(half if s < n else 0.05)
			deep.append(2.4 if t < 0.35 and high > 2.0 else lerpf(1.8, 0.5, t))
			shades.append(thin[2] if t > 0.86 else glass[posmod(line.size(), glass.size())])
			shades.append(thin[2 if t > 0.72 else (1 if t > 0.4 else 0)])
		var m := ceili(half)
		for u in range(-m, m + 1):
			var e := absf(float(u)) / maxf(half, 0.5)
			if e > 1.25:
				continue
			var i := int(floor(o.x + side.x * float(u)))
			var k := int(floor(o.z + side.y * float(u)))
			var y := int(floor(o.y - e * e * 1.3))              # its edges hang back a little: a trough, not a plank
			var id := thin[(2 if t > 0.72 else (1 if t > 0.4 else 0))] if e > 0.72 or t > 0.86 else glass[posmod(int(float(u) * 0.34 + 9.0), glass.size())]
			c.fill_id(id, i, y, k, i + thick, y + 1, k + thick)
			for d in (thick + 1) * (thick + 1):
				var i2 := i + posmod(d, thick + 1)
				var k2 := k + floori(float(d) / float(thick + 1))
				cells.append(K.Gem.cell(c, i2, y, k2))
				cells.append(K.Gem.cell(c, i2, y + 1, k2))
	K.Gem.told(c, {"form": "blade", "line": line, "half": halves, "thick": deep, "side": Vector3(side.x, 0.0, side.y), "ids": shades}, cells)


static func _way(z: float, amp: float, ph: float) -> float:
	return amp * sin(z * 0.45 + ph) * smoothstep(7.5, 3.5, absf(z))


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	K.begin(c, spec)
	K.role(c, "glass", ["obsidian"])
	K.role(c, "thin", [])
	K.role(c, "lit", [], true)
	K.role(c, "cinder", ["basalt"])
	var plan := K.plan(c, ["rows", "a fan", "a whirl"])
	var wind := c.rrange(-0.45, 0.45) + (0.0 if c.r01() < 0.5 else PI)
	var amp := c.rrange(0.7, 1.7)
	var ph := c.rrange(0.0, TAU)
	var tall := c.rrange(0.62, 1.38)                          # a low garden, or a wood of glass
	K.ground(c, "cinder", "ash", 0, 0, 9.6, 8.8, 0.35)
	for r in 5:                                              # the flow's own ropes, frozen
		var z0 := lerpf(-6.5, 5.5, float(r) / 4.0)
		var last := Vector3(-8.2, 0.05, z0)
		for k in 12:
			var x := lerpf(-8.2, 8.2, float(k + 1) / 12.0)
			var p := Vector3(x, 0.05, z0 + 0.6 * sin(x * 0.6 + float(r)))
			if absf(p.x - _way(p.z, amp, ph)) > 1.0:
				K.taper(c, "cinder", last, p, 0.15, 0.13)
			last = p
	var gz := c.rrange(-1.2, 0.8)
	var gs := 1.0 if c.r01() < 0.5 else -1.0
	var sing := Vector3(_way(gz + 1.0, amp, ph), 0, gz + 1.0)
	var spot := PoiBody.spot_of("glass_garden")  # theme-lint: ok (its own kind id)
	K.front(c, spec, 0.0, 7.2)
	var big := 0
	var seat := Vector2(-2.3 if c.r01() < 0.5 else 2.3, 6.2)
	var sat := seat - Vector2(signf(seat.x) * 0.72, 0)
	K.seat(c, "cinder", seat.x, seat.y, -signf(seat.x) * PI * 0.5)
	if PoiBody.did(spec, "rest"):                              # three splinters set on end beside it
		for s in 3:
			c.fill("thin", c.vi(seat.x) + (s - 1) * 2, c.gy, c.vk(seat.y) - 6, c.vi(seat.x) + (s - 1) * 2, c.gy + 1 + s, c.vk(seat.y) - 6)
	for i in 44:
		var a := K.GOLDEN * float(i)
		var d := 8.9 * sqrt((float(i) + 0.5) / 44.0)
		var x := cos(a) * d
		var z := sin(a) * d * 0.92
		if plan == 0:
			z = roundf(z / 1.9) * 1.9 + c.rrange(-0.15, 0.15)
		var off := absf(x - _way(z, amp, ph))
		var straight := false
		for w3: Array in [[spot, Vector2(sing.x, sing.z)], [spot, sat], [sat, Vector2(sing.x, sing.z)]]:      # he goes straight from thing to thing
			straight = straight or Geometry2D.get_closest_point_to_segment(Vector2(x, z), w3[0], w3[1]).distance_to(Vector2(x, z)) < 1.35
		if straight or off < 1.35 + 0.35 * float(z > 6.0) or Vector2(x - seat.x, z - seat.y).length() < 1.5:
			continue
		var w := wind
		if plan == 1:
			w = atan2(z - 8.5, x)
		elif plan == 2:
			w = atan2(z, x) + PI * 0.55
		var high := c.rrange(0.5, 1.8) * lerpf(1.35, 0.8, clampf((z + 8.0) / 16.0, 0.0, 1.0))
		if off > 2.0 and posmod(i, 5) == 0 and big < 16:
			high = c.rrange(2.8, 5.2) * tall
			big += 1
		if c.state in ["ruined", "abandoned"] and high > 1.0 and c.r01() < 0.35:      # broken: a stump, its pieces lying
			frond(c, x, z, high * 0.25, w, 0.1, 0.8)
			for s in 5:
				c.fill("glass" if s < 3 else "thin", c.vi(x + c.rrange(-0.9, 0.9)), c.gy, c.vk(z + c.rrange(-0.9, 0.9)), c.vi(x) + s, c.gy, c.vk(z))
			continue
		frond(c, x, z, high, w + c.rrange(-0.2, 0.2), 0.35 + high * 0.17, c.rrange(0.75, 1.15) + high * 0.09)
	# the great two, laid over the way: he passes under them
	frond(c, _way(gz, amp, ph) - 2.6 * gs, gz, maxf(c.rrange(7.4, 8.8) * tall, 6.6), 0.0 if gs > 0.0 else PI, 1.75, 1.7)
	frond(c, _way(gz - 1.4, amp, ph) - 3.3 * gs, gz - 1.5, c.rrange(5.6, 6.6) * maxf(tall, 0.9), 0.15 if gs > 0.0 else PI - 0.15, 1.5, 1.3)
	for i in 22:                                              # splinters on the ground
		var x2 := c.vi(c.rrange(-8.0, 8.0))
		var z2 := c.vk(c.rrange(-7.4, 7.4))
		if c.vol.get_voxel(x2, c.gy + 1, z2) == 0:
			c.fill("thin" if posmod(i, 3) == 0 else "glass", x2, c.gy, z2, x2 + posmod(i, 2), c.gy, z2)
	for w4: Array in [[spot, Vector2(sing.x, sing.z)], [spot, sat], [sat, Vector2(sing.x, sing.z)]]:      # no tip hangs into the way at a man's height
		var p0: Vector2 = w4[0]
		var p1: Vector2 = w4[1]
		var n4 := ceili(p0.distance_to(p1) * 8.0)
		for q in n4 + 1:
			var w5 := p0.lerp(p1, float(q) / float(maxi(n4, 1)))
			c.clear(c.vi(w5.x) - 4, c.gy + 1, c.vk(w5.y) - 1, c.vi(w5.x) + 4, c.gy + 15, c.vk(w5.y) + 1)
	for k in range(-6, 7):                                       # room to stand, whatever leans there
		for i in range(-6, 7):
			if i * i + k * k <= 38:
				c.clear(c.vi(sing.x) + i, c.gy, c.vk(sing.z) + k, c.vi(sing.x) + i, c.gy + 15, c.vk(sing.z) + k)
	c.ring("lit" if PoiBody.did(spec, "ritual") else "thin", c.vi(sing.x), c.vk(sing.z), 6.0, 5.0, c.gy, c.gy)      # where it is heard; it still rings when he has stood there
	c.hook("act:ritual", sing, PI)
	K.oddity(c, ["head", "table", "door", "wheel", "dog"], Vector2(10.0, 9.5))
	K.finish(c, spec)
