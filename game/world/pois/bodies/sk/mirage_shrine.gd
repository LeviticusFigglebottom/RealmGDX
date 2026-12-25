extends RefCounted
## The mirage shrine: a tiled dome on pillars over a bowl and a brass bell, there only in the hour after dawn and the hour before
## dusk (its row's `bands`): grown and gone with them, walls and all. What stays: the jars and stones of those who missed it, a bench, and
## prints that end. Plans: four arches, six pillars, eight pillars; the dome round, onion or tall.

const K := preload("res://world/pois/bodies/sk/shapes.gd")
const Live := preload("res://world/pois/bodies/sk/live.gd")


static func measures(spec: Dictionary) -> Dictionary:
	var s := K.key(spec)
	var least := 0.95 if VoxelVolume.hash3(s, 3, 431) >= 2.0 / 3.0 else 0.78      # eight pillars want room between them for a man
	return {"plan": mini(int(VoxelVolume.hash3(s, 3, 431) * 3.0), 2), "big": lerpf(least, 1.24, VoxelVolume.hash3(s, 5, 431)), "tall": lerpf(2.2, 3.4, VoxelVolume.hash3(s, 11, 431)), "cap": lerpf(0.72, 1.3, VoxelVolume.hash3(s, 13, 431)), "towers": [0, 2, 4][mini(int(VoxelVolume.hash3(s, 17, 431) * 3.0), 2)], "dome": mini(int(VoxelVolume.hash3(s, 7, 431) * 3.0), 2)}


static func _roles(c: PoiCanvas) -> void:
	K.role(c, "tile", ["tilework"])
	K.role(c, "white", [])
	K.role(c, K.YELLOW, [K.YELLOW])
	K.role(c, "blue", ["woad"])


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	K.begin(c, spec)
	_roles(c)
	var w := measures(spec)
	c.counts["plan:" + String(["four arches", "six pillars", "eight pillars"][int(w["plan"])])] = 1
	c.counts["dome:%s, towers:%s" % [["round", "onion", "tall"][int(w["dome"])], w["towers"]]] = 1
	var rad := 2.35 * float(w["big"])
	K.ground(c, "sand", "path", 0, 0, 5.6, 5.2, 0.45)
	for i in 19:
		var a := TAU * float(i) / 19.0 + c.rrange(-0.08, 0.08)
		if absf(angle_difference(a, PI * 0.5)) < 0.5:
			continue
		var p := Vector3(cos(a) * (rad + 1.8), 0, sin(a) * (rad + 1.8))
		if Vector2(p.x + 3.6, p.z - 3.3).length() < 1.5 or Vector2(p.x - 3.9, p.z - 4.0).length() < 1.0:      # his seat, the pilgrim's place
			continue
		if posmod(i, 4) == 0:
			K.jar(c, "tile" if posmod(i, 8) == 0 else "hide", p.x, p.z, c.rrange(0.45, 0.7))
		else:
			c.fill("stone", c.vi(p.x), c.gy, c.vk(p.z), c.vi(p.x) + c.rint(0, 2), c.gy + c.rint(0, 1), c.vk(p.z) + 1)
	for i in 9:                                                            # prints, one foot and the other; the last is a toe
		var i2 := c.vi(0.14 if posmod(i, 2) == 0 else -0.2)
		var k2 := c.vk(5.4 - 0.36 * float(i))
		c.fill("soil", i2, c.gy, k2, i2, c.gy, k2 + (1 if i < 8 else 0))
	K.front(c, spec, 0.0, 5.0)
	K.seat(c, "stone", -4.0, 3.6, PI * 0.72)
	if PoiBody.did(spec, "rest"):                                          # a jar more, filled
		K.jar(c, "tile", -4.8, 2.9, 0.62)
	if PoiBody.did(spec, "ritual"):                                        # what the bell left when it went: a ring blown clean in the sand
		c.ring("tile", c.cx, c.cz, 14.0, 13.0, c.gy, c.gy)
	var there := int(spec.get("band", -1)) >= 0
	if there:
		_shrine(c, spec)
	else:                                                                  # what the hot air shows of it to one far off: its likeness, made here on the worker
		var far := PoiCanvas.new(PoiStyle.make(String(spec["culture"]), String(spec["biome"])), Vector2(5.6, 5.0), 13.0, 1.0, c.seed_v, "intact", c.gore)
		K.begin(far, spec)
		_roles(far)
		_shrine(far, spec)
		spec["likeness"] = far.vol.build_mesh_merged(Vector2i.ZERO, Vector2i(far.sx, far.sz), PoiCanvas.S, Vector3(-far.cx, -far.gy, -far.cz))
	c.hook("act:ritual", Vector3(0, 0.5 if there else 0.0, 1.05), PI)
	c.hook("person:pilgrim", Vector3(3.9, 0, 4.0), PI + 0.7)
	K.oddity(c, ["dog", "cage", "chair", "wheel", "head"], Vector2(7.0, 6.5), 0.0, 4.6)
	K.finish(c, spec)


static func parts(spec: Dictionary) -> Array:
	if int(spec.get("band", -1)) < 0:
		return [{"id": "likeness", "at": Vector3.ZERO, "node": true}]
	var big := float(measures(spec)["big"])
	return [{"id": "bell", "at": Vector3(0, bell_y(spec), 0), "axis": Vector3(0, 0, 1), "half": Vector2(0.9, 0.9), "height": 0.3, "footing": 2.6, "motion": "toll", "on": "ritual", "swing_deg": 24.0, "rate": 1.6}]


## By day, from afar, the shrine stands there trembling with its likeness on its head under it; he comes near, and it is gone.
static func node_part(_id: String, spec: Dictionary) -> Node3D:
	return Live.likeness(spec["likeness"])


## The beam's height, where the bell hangs: over steps, pillars and arches.
static func bell_y(spec: Dictionary) -> float:
	var w := measures(spec)
	var big := float(w["big"])
	return float(4 + int(float(w["tall"]) * K.INV) + int((6.0 if int(w["plan"]) < 2 else 4.0) * big) + 2) * 0.125


static func draw_part(_id: String, c: PoiCanvas, _spec: Dictionary) -> void:
	_roles(c)
	var top := c.gy
	for b2 in 5:
		c.disc(K.YELLOW, c.cx, c.cz, 1.0 + 0.45 * float(b2), top - 2 - b2, top - 2 - b2, 1)
	c.fill(K.DULL, c.cx, top - 1, c.cz, c.cx, top - 1, c.cz)
	c.fill("cloth", c.cx, top - 14, c.cz, c.cx, top - 7, c.cz)


static func _shrine(c: PoiCanvas, spec: Dictionary) -> void:
	var w := measures(spec)
	var n: int = [4, 6, 8][int(w["plan"])]
	var big := float(w["big"])
	var dome := int(w["dome"])
	var rad := 2.35 * big
	var y := c.gy
	for j in 4:                                                            # four treads of one voxel, eight-sided, tiled along the edge
		var rs := (rad + 0.85 - 0.26 * float(j)) * K.INV
		for k in range(-int(rs) - 1, int(rs) + 2):
			for i in range(-int(rs) - 1, int(rs) + 2):
				var d := c._dist(i, k, 8)
				if d > rs:
					continue
				var ang := atan2(float(k), float(i))
				var star := j == 3 and d / rs < 0.52 + 0.26 * cos(ang * 8.0)
				var id := c.shade("white", i >> 2, j, k >> 2)
				if d > rs - 1.5:
					id = c.ids("tile")[posmod(int(floor(float(i + k) * 0.5)), 3)]
				elif star:
					id = c.shade("blue", 0) if posmod(i + k, 3) != 0 else c.ids("tile")[0]
				c.fill_id(id, c.cx + i, y, c.cz + k, c.cx + i, y, c.cz + k)
		y += 1
	var rc := rad * 0.80 * K.INV
	var hc := int(float(w["tall"]) * K.INV)
	for k in n:
		var a2 := TAU * (float(k) + 0.5) / float(n) + PI * 0.5
		var pi := c.cx + roundi(cos(a2) * rc)
		var pk := c.cz + roundi(sin(a2) * rc)
		c.disc("white", pi, pk, 2.3, y, y + 1, 1)
		c.disc("white", pi, pk, 1.3, y + 2, y + hc, 3)
		for b: int in [4, int(float(hc) * 0.55), hc - 4]:
			c.disc("tile", pi, pk, 1.5, y + b, y + b, 1)
		c.disc(K.YELLOW, pi, pk, 2.3, y + hc - 1, y + hc, 1)
	# arches from pillar to pillar and the ring over them, one voxel column at a time round the circle
	var rise := (6.0 if n < 8 else 4.0) * big
	var top := y + hc + int(rise) + 3
	var tile := c.ids("tile")
	var steps := int(rc * TAU * 1.6)
	for s in steps:
		var t := float(s) / float(steps) * float(n)
		var f := absf(fposmod(t + 0.5, 1.0) * 2.0 - 1.0)
		var a3 := TAU * float(s) / float(steps) + PI * 0.5
		var under := y + hc + int(rise * pow(1.0 - f, 0.55)) if n > 0 else 0
		for deep in 3:
			var i3 := c.cx + roundi(cos(a3) * (rc - 1.0 + float(deep)))
			var k3 := c.cz + roundi(sin(a3) * (rc - 1.0 + float(deep)))
			c.fill("white", i3, under, k3, i3, top, k3)
			c.fill_id(tile[posmod(int(t * 6.0), 2)], i3, under, k3, i3, under, k3)
			c.fill("blue", i3, top - 1, k3, i3, top - 1, k3)
	c.ring(K.YELLOW, c.cx, c.cz, rc + 2.6, rc - 2.4, top + 1, top + 1)
	# the dome: a shell, ribbed
	var rd := rc + 1.2
	var hd: float = rd * float([1.0, 1.25, 1.65][dome]) * float(w["cap"])
	hd = minf(hd, float(c.sy - 14 - top))
	var yd := 0
	while float(yd) <= hd:
		var q := float(yd) / hd
		var r := rd * sqrt(maxf(1.0 - q * q, 0.0))
		if dome == 1:
			r = rd * (1.0 + 0.16 * sin(PI * minf(q * 1.9, 1.0))) * pow(maxf(1.0 - q, 0.0), 0.55) * (0.88 + 0.12 * (1.0 - q))
		elif dome == 2:
			r = rd * pow(maxf(1.0 - q, 0.0), 0.72)
		r = maxf(r, 0.6)
		var ri := ceili(r)
		for k in range(-ri, ri + 1):
			for i in range(-ri, ri + 1):
				var d2 := sqrt(float(i * i + k * k))
				if d2 > r or d2 < r - 3.2:
					continue
				var rib := absf(fposmod((atan2(float(k), float(i)) + PI) / TAU * 8.0, 1.0) - 0.5) > 0.5 - 0.09 * rd / maxf(d2, 2.0)
				c.fill_id(c.ids(K.YELLOW)[0] if rib else tile[posmod(int(float(yd) / 3.0), 2)], c.cx + i, top + 2 + yd, c.cz + k, c.cx + i, top + 2 + yd, c.cz + k)
		yd += 1
	c.fill(K.BRIGHT, c.cx, top + 1 + yd, c.cz, c.cx, top + 8 + yd, c.cz)
	c.fill(K.BRIGHT, c.cx - 1, top + 3 + yd, c.cz - 1, c.cx + 1, top + 4 + yd, c.cz + 1)
	for q in int(w["towers"]):                                       # slender towers at its corners, two or four or none
		var at := [Vector2(-1, -1), Vector2(1, -1), Vector2(-1.35, 0.1), Vector2(1.35, 0.1)][q] as Vector2
		var ti := c.cx + int(at.x * (rad + 0.35) * K.INV)
		var tk := c.cz + int(at.y * (rad + 0.35) * K.INV)
		c.disc("white", ti, tk, 2.4, c.gy, top + 5, 3)
		c.disc("tile", ti, tk, 3.2, top + 1, top + 1, 1)
		c.cone("tile", ti, tk, top + 6, 7, 2.6, 0.6)
		c.fill(K.BRIGHT, ti, top + 13, tk, ti, top + 14, tk)
	# the beam its bell hangs from (a part: it tolls)
	c.fill("timber", c.cx - int(rc), top - 1, c.cz, c.cx + int(rc), top, c.cz)
	# the bowl: water goes in it
	c.disc("white", c.cx, c.cz, 2.4, y, y, 1)
	c.disc("white", c.cx, c.cz, 1.3, y + 1, y + 4, 2)
	c.disc("white", c.cx, c.cz, 3.6, y + 5, y + 5, 1)
	c.ring("tile", c.cx, c.cz, 4.3, 3.0, y + 6, y + 6)
	if c.state in ["intact", "occupied"]:
		c.disc("water", c.cx, c.cz, 3.0, y + 6, y + 6, 1)
