extends RefCounted
## The waterfall grotto: a stream drops over a horseshoe of broken rock into a cold pool, and behind the curtain there is a hollow with
## a mossy ledge, out of the wind. The water bars nobody: one wades the pool, goes through the curtain and stands dry behind it.
##   plan    curtain: one broad sheet over a wide hollow
##           twin:    two falls with a prow of rock between them, a hollow behind the greater
##           stair:   a tall thin fall that strikes a shelf half way and comes down from it wider and to one side
##   card    ritual: wet footmarks from the pool's edge; rest: the seat swept of its leaves; ledge: mussel shells and one pale gleam,
##           bare wet stone when it has been taken (`looted`)
##   parts   the pool with its rill, the streams, the spray at their feet: water and no voxels (PoiWater)

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const Water := preload("res://world/pois/bodies/poi_water.gd")
const Live := preload("res://world/pois/bodies/sk/live.gd")
const S := PoiCanvas.S
const WATER := 0.5                       # the pool over the floor
const FACE := -2.3                       # the rock's face where the water falls (z)
const LEDGE := 0.625


static func plan(spec: Dictionary) -> Dictionary:
	var form := String(["curtain", "twin", "stair"][int(Kit.u(spec, 265) * 2.999)])
	var side := 1.0 if Kit.u(spec, 3) < 0.5 else -1.0
	var tall := 4.6 + 0.9 * Kit.u(spec, 5)
	var falls: Array = []                  # {x, w (half), top, foot, z}
	var cave := {"x": 0.0, "w": 1.7}
	match form:
		"curtain":
			falls = [{"x": 0.0, "w": 1.6 + 0.4 * Kit.u(spec, 6), "top": tall, "foot": WATER, "z": FACE}]
			cave["w"] = float(falls[0]["w"]) + 0.25
		"twin":
			falls = [{"x": side * 1.55, "w": 1.05, "top": tall + 0.3, "foot": WATER, "z": FACE}, {"x": -side * 1.8, "w": 0.55 + 0.2 * Kit.u(spec, 6), "top": tall - 0.9, "foot": WATER, "z": FACE}]
			cave = {"x": side * 1.55, "w": 1.35}
		"stair":
			tall += 1.7
			falls = [{"x": -side * 1.0, "w": 0.6, "top": tall, "foot": 3.0, "z": FACE - 1.3}, {"x": side * 0.35, "w": 1.35, "top": 3.0, "foot": WATER, "z": FACE}]
			cave = {"x": side * 0.35, "w": 1.6}
	return {"form": form, "side": side, "tall": tall, "falls": falls, "cave": cave}


## Metres outside the pool's edge (inside: less than 0).
static func off(spec: Dictionary, x: float, z: float) -> float:
	var n := Kit.noise(int(spec["seed"]) + 2, x, z, 1.4) - 0.5
	return (Vector2(x / (3.5 + 0.5 * Kit.u(spec, 8)), (z - 0.1) / 2.7).length() - 1.0) * 2.9 + n * 0.8


## How far (m) from the middle of the rill that leaves the pool.
static func rill(spec: Dictionary, side: float, x: float, z: float) -> float:
	var on := Geometry2D.get_closest_point_to_segment(Vector2(x, z), Vector2(side * 2.2, 1.9), Vector2(side * 4.4, 6.9))
	return Vector2(x + 0.35 * sin(z * 1.7 + float(posmod(int(spec["seed"]), 7))), z).distance_to(on)


## The rock's height at (x, z), NONE where there is none.
static func rock(spec: Dictionary, p: Dictionary, x: float, z: float) -> float:
	var sd := int(spec["seed"])
	var b := Kit.block(sd + 90, x, z, 1.25)
	var tall: float = p["tall"]
	var ax := absf(b.x)
	var lop := 1.0 if b.x * float(p["side"]) < 0.0 else 0.55                             # one arm longer than the other
	var front := FACE + clampf((ax - 2.9) * 2.0, 0.0, 4.4 * lop)
	if p["form"] == "twin" and ax < 0.6:
		front += 1.0
	if z > FACE and Kit.off_lanes(Vector2(x, z), [[PoiBody.spot_of("waterfall_grotto"), Vector2(float(p["cave"]["x"]), FACE - 0.4)]]) < 0.6:
		return Kit.NONE                                                                  # one wades straight in to the hollow
	if b.y > front - 0.1 or ax > 7.2 or b.y < -6.8 or absf(x) + absf(z) > 13.2 + b.z:
		return Kit.NONE
	var h := tall * (0.86 + 0.34 * b.z)
	h *= 1.0 - 0.72 * clampf((b.y - FACE) / 4.4, 0.0, 1.0)                                # the arms come down towards the front
	h *= 1.0 - 0.75 * smoothstep(4.6, 7.6, ax + 0.5 * b.z)
	if float(spec["back_m"]) < tall * 0.6:
		h *= 1.0 - 0.8 * smoothstep(4.8, 7.4, -b.y + 0.6 * b.z)
	for f: Dictionary in p["falls"]:
		var d := absf(x - float(f["x"]))
		var z0: float = f["z"]
		if d < float(f["w"]) + 0.1 and z <= z0 + 0.05 and z > z0 - (1.5 if float(f["foot"]) > 1.0 or p["form"] != "stair" else 1.35):
			return float(f["top"])                                                   # the lip and the stream's bed behind it
		if d < float(f["w"]) + 0.8 and z > z0 - 2.2 and h > float(f["top"]) + 0.6:
			h = float(f["top"]) + 0.35 + 0.3 * b.z
	return h if h > 0.4 else Kit.NONE


static func _roles(c: PoiCanvas) -> void:
	Kit.role(c, "tuft", "tuft")
	Kit.role(c, "bed", "scree", "alpine")
	Kit.role(c, "blue", "glacierice", "glacier", false, VoxelPalette.Surface.GLASS)
	Kit.role(c, "pearl", "quartz", "crystal_barrens", false, VoxelPalette.Surface.GLASS)
	Kit.role(c, "fern", "karstgreen", "karst", false, VoxelPalette.Surface.LEAF)


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	_roles(c)
	var p := plan(spec)
	var side: float = p["side"]
	var sd := int(spec["seed"])
	var at := {}
	var spot := PoiBody.spot_of("waterfall_grotto")
	var ways: Array = [[spot, Vector2(spot.x, 7.4)], [spot, Vector2(0.0, 0.0)], [spot, Vector2(float(p["cave"]["x"]), FACE - 0.4)], [spot, Vector2(-side * 2.41, 3.76)]]
	Kit.heap(c, spec, PoiBody.half_of("waterfall_grotto"),
		func(x: float, z: float) -> float:
			var h := rock(spec, p, x, z)
			if h > 0.1:
				at["r"] = "moss" if Kit.noise(sd + 12, x, z, 0.9) > (0.45 if h > 1.5 else 0.6) else "stone"
				if h > float(p["tall"]) * 0.75 and Kit.noise(sd + 14, x, z, 1.4) > 0.35:
					at["r"] = "ground"
				return h
			var e := off(spec, x, z)
			var trod := z > FACE - 0.4 and Kit.off_lanes(Vector2(x, z), ways) < 0.62        # laid flat stones: feet go here, so no living rock (its row)
			if e < 0.0:                                                                     # its bed, a voxel at a time
				at["r"] = "stone2" if trod else ("bed" if Kit.noise(sd + 16, x, z, 0.6) < 0.62 else "stone")
				return maxf(WATER - 0.125 * (1.0 + floorf(-e / 0.2)), 0.0)
			var t := WATER + 0.125 - 0.125 * floorf(maxf(e - 0.5, 0.0) / 0.32 + 0.8 * Kit.noise(sd + 18, x, z, 0.8))
			var way := z > 0.0 and Kit.off_lanes(Vector2(x, z), ways) < 0.95                                             # where feet go, one voxel a step
			if way:
				t = WATER + 0.125 - 0.125 * floorf(maxf(e - 0.4, 0.0) / 0.25)
			# The outflow: a film of water running down over stones to the edge of the place.
			var run := rill(spec, side, x, z)
			if run < 0.42 and z > 1.5:
				at["r"] = "bed" if Kit.noise(sd + 20, x * 2.0, z, 0.5) < 0.7 else "stone"
				return maxf(t - 0.125, 0.125) if t > 0.0 or z < 6.8 else Kit.NONE
			if run < 0.8 and z > 1.5:
				at["r"] = "stone"
				return maxf(t, 0.125) if z < 6.8 else Kit.NONE
			at["r"] = "stone2" if trod and e < 1.6 else "bed" if e < 0.35 else ("moss" if Kit.noise(sd + 22, x, z, 0.8) < 0.45 else "ground")
			if t < 0.13 and not way and Kit.noise(sd + 24, x, z, 0.5) < 0.6:                  # its rim frays out into the land
				return Kit.NONE
			return t if t > 0.06 else Kit.NONE,
		func(_i: int, _k: int, _y: int) -> String: return at["r"], "stone")
	_hollow(c, spec, p)
	_lips(c, p)
	_ledge(c, spec, p)
	# Flat stones in the pool, clear of the straight way across; the dipper has one.
	for q in 5:
		var a := PI * (0.1 + 0.8 * float(q) / 4.0)
		var x := cos(a) * (2.3 + 0.4 * c.h(q, 3))
		var z := 0.4 + 1.3 * c.h(q, 5) - 0.4
		if absf(x) < 1.35:
			x = 1.7 * (1.0 if q % 2 == 0 else -1.0)
		if Kit.off_lanes(Vector2(x, z), ways) < 1.05:
			x = 2.6 * -signf(float(p["cave"]["x"]) + 0.01 * side)
		Kit.disc(c, c.shade("stone", q, 4), c.vi(x), c.vk(z), 2.4 + 1.6 * c.h(q, 7), c.gy - 2, c.vy(WATER) + q % 2)
		if q == 1:
			c.hook("beast:dipper", Vector3(x, Kit.foot(c, spec, x, z), z), -signf(x) * 1.0)
	c.hook("act:ritual", Vector3(0.0, Kit.foot(c, spec, 0.0, 2.6), 2.6), PI)
	if PoiBody.did(spec, "ritual"):
		Kit.wet_feet(c, Vector2(0.0, 2.6), Vector2(-side * 0.6, 6.4))
	Kit.seat(c, spec, Vector2(-side * 2.9, 4.4), Vector2(0.0, 0.6), PoiBody.did(spec, "rest"))
	_green(c, spec, p)
	for f: Dictionary in p["falls"]:                                                       # in frost the curtain has frozen at both edges
		var froze := _frozen(spec, f)
		for q in int(froze * PoiCanvas.INV):
			for s: float in [-1.0, 1.0]:
				var i := c.vi(float(f["x"]) + s * (float(f["w"]) - float(q) * S))
				var k := c.vk(float(f["z"]) + 0.3)
				c.fill("blue", i, c.vy(float(f["foot"])) + int(c.h(i, 81) * 5.0 * float(q)), k, i, c.vy(float(f["top"])) - 1, k + int(c.h(i, 83) * 2.0))
	Kit.tread(c, "waterfall_grotto")
	PoiBody.steps(c, spec, Vector2(0.0, 5.9), Vector2(0.0, 7.4), 1.4, "stone2")


## The hollow behind the water: an arched room in the rock, its walls wet, moss on what is flat.
static func _hollow(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var cave: Dictionary = p["cave"]
	var x0: float = cave["x"]
	var w: float = cave["w"]
	for k in range(c.vk(FACE - 2.0), c.vk(FACE + 0.95)):
		var z := float(k - c.cz) * S
		var deep := clampf((FACE - z) / 2.0, 0.0, 1.0)
		for i in range(c.vi(x0 - w), c.vi(x0 + w) + 1):
			var x := float(i - c.cx) * S
			var u := (x - x0) / (w * (1.0 - 0.25 * deep))
			if absf(u) >= 1.0:
				continue
			var roof := LEDGE + (2.35 - 0.35 * deep) * pow(1.0 - u * u, 0.4) + 0.3 * (Kit.noise(c.seed_v + 33, x, z, 0.6) - 0.5)
			var floor_y := c.vy(LEDGE)
			if z > FACE - 0.1:                                                               # down into the pool, a voxel a step
				floor_y = c.vy(maxf(LEDGE - 0.125 * floorf((z - FACE + 0.1) / 0.16), WATER - 0.375))
				if off(spec, x, z) > 0.0 and c.vol.get_column_top(i, k) < c.vy(LEDGE):
					continue
			c.clear(i, floor_y, k, i, maxi(c.vy(roof), floor_y), k)
			c.fill("stone2", i, floor_y - 1, k, i, floor_y - 1, k)                       # cut steps and a level floor: no living rock (its row), feet go here
	c.lamp_light("glow", Vector3(x0, 1.6, FACE - 0.9), 0.6, 4.0)


## The stream at the top of each fall: water between stones up to the edge.
static func _lips(c: PoiCanvas, p: Dictionary) -> void:
	for f: Dictionary in p["falls"]:
		var w: float = f["w"]
		var y := c.vy(float(f["top"]))
		for k in range(c.vk(float(f["z"]) - 1.4), c.vk(float(f["z"])) + 1):
			for i in range(c.vi(float(f["x"]) - w), c.vi(float(f["x"]) + w) + 1):
				if c.vol.get_voxel(i, y - 1, k) == 0:
					continue
				var r := "bed" if c.h(i, k / 4, 3) < 0.75 else "stone"
				c.fill_id(c.shade(r, i, k / 3), i, y - 1, k, i, y - 1, k)
			for s: int in [-1, 1]:                                                            # stones that hold it in
				if (k / 5) % 2 == 0 or c.h(k / 5, s, 5) < 0.6:
					var i2 := c.vi(float(f["x"]) + float(s) * (w + 0.12))
					if c.vol.get_voxel(i2, y - 1, k) != 0:
						c.fill_id(c.shade("stone", k / 5, s), mini(i2, i2 + s), y, k, maxi(i2, i2 + s), y + int(c.h(k / 5, s, 7) * 3.0), k)


## What the river leaves on the ledge: open mussels and, until it is taken, a pearl.
static func _ledge(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var cave: Dictionary = p["cave"]
	var x: float = cave["x"]
	var taken := PoiBody.marked(spec, "looted") or PoiBody.did(spec, "ledge")
	var k := c.vk(FACE - 1.35)
	var y := c.vy(LEDGE)
	var i0 := c.vi(x - 0.85)
	var i1 := c.vi(x + 0.85)
	c.courses("stone2", i0, y, k - 4, i1, y + 3, k)                                         # a shelf at the back, knee high
	for i in range(i0, i1 + 1):
		for kk in range(k - 4, k + 1):
			if c.h(i, kk, 9) < (0.6 if not taken else 0.2):
				c.fill("moss", i, y + 3, kk, i, y + 3, kk)
	if not taken:
		for q in 6:
			var i := i0 + 1 + int(c.h(q, 11) * float(i1 - i0 - 3))
			var kk := k - 3 + int(c.h(q, 13) * 3.0)
			c.fill("char", i, y + 4, kk, i + 1, y + 4, kk)
			c.fill("bone", i, y + 4, kk + 1, i + 1, y + 4, kk + 1)
		c.fill("pearl", c.vi(x) + 1, y + 4, k, c.vi(x) + 1, y + 4, k)
		c.fill("bone", c.vi(x), y + 4, k, c.vi(x), y + 5, k)
	else:
		c.fill("char", i0 + 3, y + 4, k - 1, i0 + 4, y + 4, k - 1)
	var h := Vector3(x, LEDGE, FACE - 0.45)
	c.hook("way", Vector3(x * 0.5, Kit.foot(c, spec, x * 0.5, 1.2), 1.2), PI)
	c.hook("way", Vector3(x, Kit.foot(c, spec, x, 0.0), 0.0), PI)
	c.hook("inside", h, 0.0)
	c.hook("act:ledge", h, PI)


## A thorn on the shoulder of the rock, ferns at its foot, green hanging from the lips.
static func _green(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var s: float = p["side"]
	var at := Vector2(s * 3.5, -3.6)
	if Kit.foot(c, spec, at.x, at.y) > 1.5:
		Kit.thorn(c, spec, at, 3.0 + 0.8 * Kit.u(spec, 41), Vector2(-s * 0.4, 0.5))
	for q in 26:
		var a := TAU * Kit.u(spec, 100 + q)
		var o := Vector2(cos(a) * (4.0 + 2.2 * Kit.u(spec, 130 + q)), 0.4 + sin(a) * (3.0 + 2.0 * Kit.u(spec, 130 + q)))
		if absf(o.x) > 1.3 and (o - Vector2(-s * 2.9, 4.4)).length() > 1.4 and Kit.foot(c, spec, o.x, o.y) < 3.0:
			Kit.tuft(c, spec, o.x, o.y, "fern" if q % 3 > 0 else "tuft", 4)
	for q in 34:                                                                              # what hangs from edges of the rock's face
		var i := c.vi(-5.5 + 11.0 * Kit.u(spec, 160 + q))
		var k := c.vk(3.0)
		while k > c.vk(-3.2) and c.vol.get_column_top(i, k) < c.vy(1.6):
			k -= 1
		var t := c.vol.get_column_top(i, k)
		if t < c.vy(1.6):
			continue
		var x := float(i - c.cx) * S
		var wet := false
		for f: Dictionary in p["falls"]:
			wet = wet or absf(x - float(f["x"])) < float(f["w"]) + 0.15
		if not wet:
			Kit.tuft(c, spec, x, float(k - c.cz) * S, "fern" if q % 2 == 0 else "tuft", 3)


# ------------------------------------------------------------------ the water

## How much of a fall's half width is ice at its edge now: the middle runs on, wide enough for a man (0 for a thin one).
static func _frozen(spec: Dictionary, f: Dictionary) -> float:
	return 0.45 if PoiSky.ice(spec) and float(f["w"]) >= 1.0 else 0.0


static func parts(spec: Dictionary) -> Array:
	var p := plan(spec)
	var out: Array = [{"id": "pool", "at": Vector3.ZERO, "node": true}]
	for n in (p["falls"] as Array).size():
		var f: Dictionary = p["falls"][n]
		out.append({"id": "fall%d" % n, "at": Vector3(float(f["x"]), float(f["foot"]) - 0.06, float(f["z"])), "node": true})
	return out


static func node_part(id: String, spec: Dictionary) -> Node3D:
	var p := plan(spec)
	if id == "pool":
		return _pool(spec, p)
	var f: Dictionary = p["falls"][int(id.right(1))]
	var half := float(f["w"]) - _frozen(spec, f)
	var high := float(f["top"]) - float(f["foot"]) + 0.02
	var n := Node3D.new()
	n.add_child(Water.fall(high, half))
	# The stream on its way to the lip, a hand deep between its stones.
	n.add_child(Water.sheet(Rect2(-half - 0.2, -1.4, half * 2.0 + 0.4, 1.6), func(x: float, z: float) -> Array:
		return [minf(minf(half - absf(x), (z + 1.4) * 0.5) * 0.6, 0.16), high + 0.02 - 0.06 * smoothstep(-0.2, 0.2, z), 0.35 + 0.5 * smoothstep(-0.7, 0.1, z)]))
	var mist := Live.steam(0.7, 0.4 + half * 0.45, "cloud")
	mist.position = Vector3(0.0, 0.0, 0.6)
	n.add_child(mist)
	return n


## The pool, broken where the streams strike it, and the rill that runs out of it over the stones to the edge of the place.
static func _pool(spec: Dictionary, p: Dictionary) -> Node3D:
	var side: float = p["side"]
	return Water.sheet(Rect2(-5.6, FACE - 0.4, 11.2, 9.6), func(x: float, z: float) -> Array:
		var e := off(spec, x, z)
		var deep := minf(-e * 0.6 + 0.08, 0.5)
		var y := WATER - 0.02
		var white := 0.0
		for f: Dictionary in p["falls"]:
			if float(f["foot"]) < 1.0:
				var far := Vector2(maxf(absf(x - float(f["x"])) - float(f["w"]) * 0.8, 0.0), z - FACE - 0.5).length()
				white = maxf(white, 1.0 - smoothstep(0.1, 1.5, far))
		if z > 1.5:
			var in_rill := (0.47 - rill(spec, side, x, z)) * 0.5
			if in_rill > deep:
				deep = minf(in_rill, 0.14)
				y = maxf(WATER + 0.04 - 0.39 * maxf(e - 0.5, 0.0), 0.17)
				white = 0.62
			deep = minf(deep, (6.9 - z) * 0.5)
		return [deep, y, white])
