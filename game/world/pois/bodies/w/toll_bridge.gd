extends RefCounted
## What makes one of the country's bridges a toll bridge (the bridge itself is the road's own): a gate-tower astride the
## way in, its arch as wide as the road, a chamber over it with a lit window; the keeper's booth with its hatch and
## counter, the board of rates by legs and wheels, the iron-bound chest, a bench for who must wait; at the far end two
## capped pillars with the lord's colours. The road runs along Z through the middle; +Z is the side travellers come from.
## The pole is a part: `drive` "toll" lifts it for who has paid. extras: span_half, lane_half, deck_m, drop_m.

const D := preload("res://world/pois/bodies/w/w_draw.gd")
const HALF := Vector2(8.5, 17.0)
const HEIGHT := 10.0
const GROUND := "bridge"


static func _ex(spec: Dictionary) -> Dictionary:
	var ex: Dictionary = spec.get("extras", {})
	return {"span": clampf(float(ex.get("span_half", 6.0)), 2.0, 10.0), "lane": clampf(float(ex.get("lane_half", 1.75)), 1.25, 2.75)}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var e := _ex(spec)
	var lane: float = e["lane"]
	var span: float = e["span"]
	var side := 1.0 if (int(spec.get("seed", 0)) & 1) == 0 else -1.0
	var tz := span + 3.0
	_tower(c, lane, tz, side)
	_booth(c, spec, side * (lane + 3.0), tz + 3.6, side)
	_board(c, -side * (lane + 1.4), tz + 3.0)
	D.box(c, "plank", -side * (lane + 2.6) - 1.0, 0.375, tz + 4.6, -side * (lane + 2.6) + 1.0, 0.5, tz + 5.0)
	for s: float in [-0.8, 0.7]:
		D.box(c, "timber", -side * (lane + 2.6) + s, 0.0, tz + 4.6, -side * (lane + 2.6) + s + 0.125, 0.375, tz + 5.0)
	D.hitch(c, -side * (lane + 2.6), tz + 6.4, 2.5)
	# The rest of the pole: a fork over the road from its post.
	D.box(c, "timber", -side * (lane + 0.4) - 0.125, 0.0, tz + 2.4, -side * (lane + 0.4) + 0.125, 1.0, tz + 2.65)
	D.box(c, "timber", side * (lane + 0.45) - 0.25, 0.0, tz + 2.3, side * (lane + 0.45) + 0.25, 1.375, tz + 2.75)
	# The far pillars.
	for s2: float in [-1.0, 1.0]:
		var x := s2 * (lane + 0.7)
		D.box(c, "stone", x - 0.5, 0.0, -span - 3.0, x + 0.5, 2.5, -span - 2.0, "courses")
		D.box(c, "stone2", x - 0.625, 2.5, -span - 3.125, x + 0.625, 2.75, -span - 1.875)
		D.rod(c, "timber", Vector3(x, 2.75, -span - 2.5), Vector3(x, 5.5, -span - 2.5), 1)
		if c.state != "ruined":
			D.box(c, "cloth", x + 0.125, 4.4, -span - 2.5, x + 1.0, 5.4, -span - 2.375)
	c.hook("toll", Vector3(side * (lane + 1.4), 0.0, tz + 3.6))
	c.hook("keeper", Vector3(side * (lane + 3.0), 0.125, tz + 3.4))
	c.hook("crossing", Vector3(0.0, 0.0, tz + 1.4))


static func _tower(c: PoiCanvas, lane: float, z: float, side: float) -> void:
	var hw := lane + 1.5
	var hd := 1.6
	var top := 5.6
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
			D.box(c, "lamp" if D.alive(c) else "dark", x2 - 0.25, top - 0.5, zz, x2 + 0.25, top + 0.25, zz + 0.125)
			D.box(c, "timber", x2 - 0.0625, top - 0.5, zz, x2 + 0.0625, top + 0.25, zz + 0.125)
	if c.state != "ruined":
		var t := 0
		while true:
			var iz := float(t) * 0.14
			if hd + 0.5 - iz < 0.1:
				break
			D.box(c, "roof", -hw - 0.5 + iz * 0.45, top + 1.0 + float(t) * 0.17, z - hd - 0.5 + iz, hw + 0.5 - iz * 0.45, top + 1.25 + float(t) * 0.17, z + hd + 0.5 - iz)
			t += 1
	# A stair of stone up the side to the chamber's door.
	for q in 16:
		D.box(c, "stone", side * (hw + 0.6) - 0.45, 0.0, z + 1.6 - float(q + 1) * 0.25, side * (hw + 0.6) + 0.45, float(q + 1) * 0.25, z + 1.6 - float(q) * 0.25)
	# The lord's arms over the arch, a lantern in the passage.
	D.box(c, "cloth", -0.5, 3.75, z + hd, 0.5, 4.0 + 0.125, z + hd + 0.125)
	D.box(c, "gold", -0.25, 3.75, z + hd, 0.25, 4.0, z + hd + 0.25)
	if D.alive(c):
		c.light(Vector3(0.0, 2.9, z), Color(1.0, 0.72, 0.4), 1.4, 7.0)
		c.light(Vector3(0.0, top + 0.1, z + hd + 0.5), Color(1.0, 0.76, 0.45), 1.0, 7.0)
	c.add_struct(c.vi(-hw), c.vk(z - hd), c.vi(hw), c.vk(z + hd), c.gy, c.vy(top + 3.0), 0.45)
	c.take(0.0, z, hw + 1.1, hd + 0.4)


static func _booth(c: PoiCanvas, spec: Dictionary, x: float, z: float, side: float) -> void:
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
			D.box(c, "roof", x - w, 2.3 + float(t) * 0.17, z - w, x + w, 2.5 + float(t) * 0.17, z + w)
		D.box(c, "plank", minf(fx - side * 0.75, fx), 2.0, z - 0.75, maxf(fx - side * 0.75, fx), 2.125, z + 0.75)
	var full := D.alive(c) and not D.used(spec, "robbed")
	D.box(c, "timber", x + side * 0.5 - 0.375, 0.125, z - 1.1, x + side * 0.5 + 0.375, 0.625, z - 0.6)
	D.box(c, "iron", x + side * 0.5 - 0.375, 0.625, z - 1.1, x + side * 0.5 + 0.375, 0.75 if full else 0.625 + 0.125, z - 0.6)
	if full:
		for q in 3:
			D.box(c, "gold", fx + side * 0.05 - 0.0625, 1.0, z - 0.5 + float(q) * 0.3, fx + side * 0.05 + 0.0625, 1.125 + 0.125 * float(q % 2), z - 0.375 + float(q) * 0.3)
		c.light(Vector3(x, 1.8, z), Color(1.0, 0.72, 0.4), 1.0, 5.0)
	c.add_struct(c.vi(x - hw), c.vk(z - hw), c.vi(x + hw), c.vk(z + hw), c.gy, c.vy(3.8), 0.9)
	c.take(x, z, hw + 0.4, hw + 0.4)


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
			D.box(c, "gold", x + 0.1 + float(g) * 0.2, y, z + 0.125, x + 0.2 + float(g) * 0.2, y + 0.125, z + 0.25)
	c.hook("notice", Vector3(x, 0.0, z + 0.8))
	c.take(x, z, 0.9, 0.3)


static func parts(spec: Dictionary) -> Array:
	if String(spec.get("state", "")) in ["ruined", "abandoned"]:
		return []
	var e := _ex(spec)
	var side := 1.0 if (int(spec.get("seed", 0)) & 1) == 0 else -1.0
	var lane: float = e["lane"]
	return [{"name": "pole", "at": Vector3(side * (lane + 0.45), 1.125, float(e["span"]) + 5.5), "half": Vector2(lane * 2.0 + 1.6, 0.5), "height": 1.0,
		"footing": 0.6, "axis": Vector3(0, 0, side), "swing_deg": 78.0, "drive": "toll"}]


static func draw_part(_name: String, c: PoiCanvas, spec: Dictionary) -> void:
	var lane: float = _ex(spec)["lane"]
	var side := 1.0 if (int(spec.get("seed", 0)) & 1) == 0 else -1.0
	var ln := int((lane * 2.0 + 1.0) * PoiCanvas.INV)
	for t in ln:
		var i := c.cx - int(side) * t
		c.fill("bone" if (t / 5) % 2 == 0 else "cloth", i, c.gy, c.cz, i, c.gy, c.cz)
	c.fill("stone", c.cx + int(side) * 1, c.gy - 2, c.cz - 1, c.cx + int(side) * 5, c.gy + 1, c.cz + 1)
