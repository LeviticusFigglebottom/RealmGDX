extends RefCounted
## The floodgate: a stone sluice across a channel. Piers with cutwaters stand in the water, between them oak gates in
## grooves, over them a gangway with the windlasses that lift the gates; on one bank the keeper's house with the great
## key's sign, on both a wing of dressed stone. X lies across the channel, the water runs towards -Z. The gates are parts
## of their own; one is drawn up where he paid. The way over is the gangway, from the steps of one wing to the other.
## Where worldgen gives a channel (`water`), the piers go down into it; else it brings a cut of its own, level with the banks.

const D := preload("res://world/pois/bodies/w/w_draw.gd")
const DECK := 1.0
const FRAME := 4.0




static func _plan(spec: Dictionary) -> Dictionary:
	var wy := D.water(spec)
	var span := D.measure(spec, "span_half", 4.5, 2.5, 7.5)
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
	_little_roof(c, span)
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


static func _little_roof(c: PoiCanvas, span: float) -> void:
	if c.state == "ruined":
		return
	for t in 6:
		var hw := 1.0 - float(t) * 0.17
		D.box(c, "roof", -span - 0.75, FRAME + 0.25 + float(t) * 0.125, -hw, span + 0.75, FRAME + 0.375 + float(t) * 0.125, hw)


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
	var side := 1.0 if (int(spec.get("seed", 0)) & 1) == 0 else -1.0
	var x := side * minf(span + 5.0, 10.4)
	var z := c.rrange(-1.0, 1.0)
	D.put(c, "hut", x, z, 0, {"w": c.rrange(3.8, 4.5), "d": c.rrange(3.4, 4.0), "h": 2.4, "walls": "stone" if c.r01() < 0.5 else "culture", "chimney": true, "windows": 2})
	var kz := c.vk(z + 2.1)
	var i := c.vi(x)
	if c.state != "ruined":
		c.fill("timber", i + 8, c.vy(2.25), kz - 2, i + 8, c.vy(2.25), kz + 5)
		c.fill(D.METAL, i + 8, c.vy(1.25), kz + 4, i + 8, c.vy(2.25), kz + 4)
		c.ring(D.METAL, i + 8, kz + 4, 2.4, 1.0, c.vy(1.75), c.vy(1.75))
		c.fill(D.METAL, i + 8, c.vy(1.25), kz + 4, i + 8, c.vy(1.25), kz + 6)
	D.lamp_post(c, side * (span + 2.1), 1.4)
	D.put(c, "barrels", -side * (span + 3.6), -1.5, 0, {"n": 2})
	D.put(c, "plankstack", -side * (span + 3.4), 1.8)
	D.tool(c, side * (span + 2.1), -2.2)
	D.person(c, "keeper", x - side * 1.4, z + 3.0)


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
