extends RefCounted
## The floodgate: a stone sluice across a channel. Piers with cutwaters stand in the water, between them oak gates in
## grooves, over them a gangway with the windlasses that lift the gates; on one bank the keeper's house with the great
## key's sign, on both a wing of dressed stone. X lies across the channel, the water runs towards -Z. The gates are parts
## of their own; one is drawn up where he paid. The way over is the gangway, from the steps of one wing to the other.
## Where worldgen gives a channel (`water`), the piers go down into it; else it brings a cut of its own, level with the banks.

const D := preload("res://world/pois/bodies/w/w_draw.gd")
const DECK := 1.0
const FRAME := 4.0          # the usual height of its beam; the seed makes it 3.5 to 5




static func _plan(spec: Dictionary) -> Dictionary:
	var wy := D.water(spec)
	var span := D.measure(spec, "span_half", 3.375 + 0.75 * floorf(D.of_seed(spec, 26) * 3.999), 2.5, 7.5)
	var n := maxi(int(roundf(span * 2.0 / (2.25 if (int(spec["seed"]) / 3) % 2 == 0 else 3.0))), 2)
	return {"span": span, "n": n, "w": span * 2.0 / float(n), "own": is_nan(wy),
		"drop": 0.25 if is_nan(wy) else D.measure(spec, "drop_m", 1.0 - wy, 0.5, 4.0)}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var pl := _plan(spec)
	var span: float = pl["span"]
	var drop: float = pl["drop"]
	var n: int = pl["n"]
	var w: float = pl["w"]
	if bool(pl["own"]):
		D.pond(c, -span, -7.6, span, 7.6, 0.0)
	# The wings: dressed stone that holds the banks, stepped down to the water below the gates.
	for s: float in [-1.0, 1.0]:
		var a := span if s > 0.0 else -span - 1.5
		D.box(c, "stone", a, -drop, -3.0, a + 1.5, DECK, 3.0, "courses")
		D.box(c, "stone2", a - 0.125, DECK, -1.75, a + 1.625, DECK + 0.125, 1.75)
		for q in 8:                                   # steps of one voxel: a man climbs no higher riser
			var z := -3.0 - float(q) * 0.25
			var top := DECK - 0.125 * float(q + 1)
			D.box(c, "stone", a, -drop, z - 0.25, a + 1.5, maxf(top, 0.0), z)
			D.box(c, "stone", a, -drop, -z, a + 1.5, maxf(top, 0.0), -z + 0.25)
	# The piers: pointed upstream, square below, grooves for the gates.
	for q2 in range(1, n):
		var x := -span + float(q2) * w
		D.box(c, "stone", x - 0.375, -drop, -2.0, x + 0.375, DECK, 2.0, "courses")
		for t in 3:
			D.box(c, "stone", x - 0.375 + float(t) * 0.125, -drop, 2.0 + float(t) * 0.25, x + 0.375 - float(t) * 0.125, DECK - 0.5, 2.25 + float(t) * 0.25)
		D.box(c, "moss", x - 0.375, -drop + 0.5, -2.125, x + 0.375, -drop + 0.875, -2.0)
	D.box(c, "stone2", -span, -drop, -2.0, span, -drop + 0.25, 2.5)               # the sill
	# The gangway, downstream of the gates, and its rail.
	D.box(c, "plank", -span - 0.25, DECK, -1.75, span + 0.25, DECK + 0.125, -0.375, "bands")
	for z2: float in [-1.75]:
		D.rod(c, "timber", Vector3(-span - 1.4, DECK + 1.0, z2), Vector3(span + 1.4, DECK + 1.0, z2), 1)
		for q3 in range(0, n * 2 + 1):
			var x2 := -span + float(q3) * w * 0.5
			D.rod(c, "timber", Vector3(x2, DECK, z2), Vector3(x2, DECK + 1.0, z2), 1)
	# The frame: a pair of posts on each pier, the head beam, a windlass with its bars over every gate.
	for q4 in range(0, n + 1):
		var x3 := -span + float(q4) * w
		for z3: float in [-0.25, 0.25]:
			D.box(c, "timber", x3 - 0.125, DECK, z3 - 0.125, x3 + 0.125, FRAME, z3 + 0.125)
		D.rod(c, "timber", Vector3(x3, DECK + 0.25, -1.4), Vector3(x3, FRAME - 1.0, -0.3), 1)
	D.box(c, "timber", -span - 0.5, FRAME, -0.375, span + 0.5, FRAME + 0.25, 0.375, "bands")
	match int(D.of_seed(spec, 21) * 2.999):                # one long roof, a cap over each windlass, or bare beams with a crane
		0:
			_little_roof(c, -span - 0.75, span + 0.75, 1.0)
		1:
			for q7 in n:
				_little_roof(c, -span + (float(q7) + 0.12) * w, -span + (float(q7) + 0.88) * w, 0.9)
		_:
			var cx := c.rrange(-0.5, 0.5) * span
			D.box(c, "timber", cx - 0.125, FRAME, -0.125, cx + 0.25, FRAME + 2.2, 0.25)
			D.rod(c, "timber", Vector3(cx, FRAME + 2.1, 0.0), Vector3(cx, FRAME + 1.4, 3.0), 2)
			D.rod(c, "rope", Vector3(cx, FRAME - 1.4, 2.9), Vector3(cx, FRAME + 1.4, 2.9), 1)
	for q5 in n:
		_windlass(c, -span + (float(q5) + 0.5) * w, w)
	# The gauge: a painted staff in the wall; a flag when the water stands high.
	D.box(c, "timber", span - 0.125, -drop, 2.5, span, DECK + 0.75, 2.75)
	for t2 in int((drop + DECK) / 0.5):
		D.box(c, "cloth" if t2 % 2 == 0 else "bone", span - 0.25, -drop + 0.5 * float(t2), 2.5, span - 0.125, -drop + 0.5 * float(t2) + 0.25, 2.75)
	_house(c, spec, span)
	c.add_struct(c.vi(-span), c.vk(-0.5), c.vi(span), c.vk(0.5), c.vy(DECK), c.vy(FRAME + 1.5), 0.6)
	# The box for the coppers, on its post by the foot of the steps.
	var tx := span + 2.5
	D.box(c, "timber", tx - 0.125, 0.0, 3.0, tx + 0.125, 1.0, 3.25)
	D.box(c, "plank", tx - 0.25, 1.0, 2.875, tx + 0.25, 1.25, 3.375)
	if D.did(spec, "toll"):
		for q6 in 2:
			D.box(c, D.BRIGHT, tx - 0.125 + float(q6) * 0.25, 1.25, 3.0, tx + float(q6) * 0.25, 1.375, 3.125)
	D.act(c, "toll", tx, 4.1, PI)
	D.way(c, spec, 0.75)


static func _little_roof(c: PoiCanvas, x0: float, x1: float, half_z: float) -> void:
	if c.state == "ruined":
		return
	for t in 6:
		var hw := half_z - float(t) * 0.16
		D.box(c, "roof", x0, FRAME + 0.25 + float(t) * 0.125, -hw, x1, FRAME + 0.375 + float(t) * 0.125, hw)


static func _windlass(c: PoiCanvas, x: float, w: float) -> void:
	if c.state == "ruined" and c.r01() < 0.6:
		return
	var y := DECK + 1.5
	c.taper("timber", Vector3(c.vi(x - w * 0.5), c.vy(y), c.vk(-0.3)), Vector3(c.vi(x + w * 0.5), c.vy(y), c.vk(-0.3)), 1.4, 1.4)
	c.taper("rope", Vector3(c.vi(x - 0.3), c.vy(y), c.vk(-0.3)), Vector3(c.vi(x + 0.3), c.vy(y), c.vk(-0.3)), 2.1, 2.1)
	# The bars of a capstan wheel, turned by hand from the gangway.
	var a0 := c.rrange(0.0, 1.0)
	for q in 6:
		var a := a0 + float(q) * TAU / 6.0
		D.rod(c, "timber", Vector3(x + w * 0.32, y, -0.3), Vector3(x + w * 0.32, y + sin(a) * 0.75, -0.3 + cos(a) * 0.75), 1)
	D.rod(c, D.METAL, Vector3(x, y, 0.0), Vector3(x, FRAME, 0.0), 1)


## The keeper's house on the bank, a step from his wheel; the iron key hangs over the door.
static func _house(c: PoiCanvas, spec: Dictionary, span: float) -> void:
	var side := 1.0 if D.of_seed(spec, 22) < 0.5 else -1.0
	var x := side * minf(span + 5.0, 10.4)
	var z: float = [-4.6, -2.0, 0.4][int(D.of_seed(spec, 23) * 2.999)] + c.rrange(-0.5, 0.5)      # below the gates, beside them, above
	D.put(c, "hut", x, z, 0, {"w": c.rrange(3.2, 4.4), "d": c.rrange(3.2, 5.0), "h": c.rrange(2.1, 3.0), "walls": ["stone", "culture", "log", "timber"][c.rint(0, 3)], "chimney": c.r01() < 0.7, "windows": 2, "round": D.of_seed(spec, 24) < 0.25, "roof": "gable" if c.r01() < 0.6 else "hip"})
	if c.state != "ruined":                                  # the iron key, on a post before the door
		var kx := c.vi(x - side * 2.0)
		var kk := c.vk(z + 3.6)
		c.fill("timber", kx, c.gy, kk, kx, c.vy(2.25), kk)
		c.fill("timber", kx, c.vy(2.25), kk, kx + 4, c.vy(2.25), kk)
		c.fill(D.METAL, kx + 4, c.vy(1.25), kk, kx + 4, c.vy(2.25), kk)
		c.ring(D.METAL, kx + 4, kk, 2.4, 1.0, c.vy(1.75), c.vy(1.75))
		c.fill(D.METAL, kx + 4, c.vy(1.25), kk, kx + 6, c.vy(1.25), kk)
	D.lamp_post(c, side * (span + 2.1), 1.4)
	# The other bank: an eel house over its ditch, a boat keel up, or a stack of new boards.
	match int(D.of_seed(spec, 25) * 2.999):
		0:
			D.put(c, "hut", -side * minf(span + 4.6, 10.6), c.rrange(-6.0, -3.4), 0, {"w": 2.8, "d": 2.6, "h": 1.9, "walls": "timber", "windows": 0})
		1:
			var bx := -side * minf(span + 4.4, 10.4)
			var bz := c.rrange(-5.0, -3.0)
			for t in 26:
				var wide := 0.75 * sin(clampf(float(t) / 25.0, 0.05, 0.95) * PI)
				D.box(c, "plank" if t % 5 != 0 else "timber", bx - wide, 0.0, bz - 1.6 + float(t) * 0.125, bx + wide, 0.25 + wide * 0.6, bz - 1.475 + float(t) * 0.125)
			c.take(bx, bz, 1.0, 1.8)
	D.own_thing(c, spec, [Vector2(-side * 11.0, 2.6), Vector2(-side * 10.8, 6.4), Vector2(-side * 11.0, -8.0), Vector2(-9.6, 5.4)])
	D.put(c, "barrels", -side * (span + 3.6), -1.5, 0, {"n": 2})
	D.put(c, "plankstack", -side * (span + 3.4), 1.8)
	D.tool(c, side * (span + 2.1), -2.2)
	D.person(c, "keeper", x - side * 0.8, z + 3.7)


## The gates: boards in their grooves; drawn up where he paid and the keeper let the water by.
static func parts(spec: Dictionary) -> Array:
	var pl := _plan(spec)
	var out: Array = []
	var w: float = pl["w"]
	var h := DECK + float(pl["drop"]) + 1.0
	for q in int(pl["n"]):
		var up := 0.75 if D.did(spec, "toll") and q == 0 else 0.0
		var sky := PoiSky.sky(spec)                             # high water: all drawn up; low, or frozen in: all down (cloud WE)
		up = 0.0 if bool(sky["frost"]) or bool(sky["dry"]) else (0.75 if int(sky["flood"]) >= 1 else up)
		out.append({"id": "gate%d" % q, "at": Vector3(-float(pl["span"]) + (float(q) + 0.5) * w, up - float(pl["drop"]), 0.0), "axis": Vector3.UP,
			"half": Vector3(w * 0.5, h, 0.5), "motion": "still", "solid": true})
	return out


static func draw_part(_id: String, c: PoiCanvas, spec: Dictionary) -> void:
	var pl := _plan(spec)
	var hw := float(pl["w"]) * 0.5 - 0.375
	var top := DECK + float(pl["drop"]) - 0.25
	D.box(c, "plank", -hw, 0.0, -0.125, hw, top, 0.125, "bands")
	for x: float in [-hw * 0.6, hw * 0.6]:
		D.box(c, "timber", x - 0.125, 0.0, -0.25, x + 0.125, top, 0.25)
	for y: float in [0.25, top - 0.25]:
		D.box(c, D.METAL, -hw, y, 0.125, hw, y + 0.125, 0.25)
	D.box(c, D.METAL, -0.125, top, -0.125, 0.125, top + 1.0, 0.125)
	D.box(c, "moss", -hw, 0.0, 0.125, hw, top * 0.3, 0.25)
