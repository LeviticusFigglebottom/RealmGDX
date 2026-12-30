class_name CtBodies
extends RefCounted
## The brushes of cloud CT's sixteen places (docs/cloud/PLACE_BODIES.md, contract docs/cloud/y/BODIES.md): houses one walks into,
## hearths, beds, ropes and cages. Voxels relative to the canvas' middle and its first layer above the floor, 1/8 m each.
## What moves is drawn within `draw`, where its post is known, on a canvas of its own (`mover`); `parts_of` and `part_of` hand
## it to PoiBody. Hooks beside the contract's: "enter" a threshold, "stand:<choice>" where talk is had, "look:<x>", "ghost:night",
## "bird:day", "indoors:night" one behind a shut door. Pure: every draw is a hash of the spec's seed.

const INV := PoiCanvas.INV
const DOOR_W := 5                      # half a doorway's width in voxels: 1.4 m clear
const DOOR_H := 17                     # 2.1 m clear

static var _made: Dictionary = {}      # thread -> {key, movers}: from draw to its parts, on the one worker that grows it
static var _lock := Mutex.new()


# ------------------------------------------------------------------ what a place says of itself

## Somebody keeps it: a fire burns, a door stands open.
static func lived_in(c: PoiCanvas) -> bool:
	return c.state in ["occupied", "intact"]


## "laid", "looted" and "gift": what a card's choice left here, while it lasts.
static func done(spec: Dictionary, what: String) -> bool:
	match what:
		"laid": return PoiBody.marked(spec, "laid") or PoiBody.did(spec, "lay")
		"looted": return PoiBody.marked(spec, "looted") or PoiBody.did(spec, "take")
	return PoiBody.did(spec, what)


## A place to do a card's choice, or where somebody stands: voxel column and layer.
static func at(c: PoiCanvas, what: String, i: int, y: int, k: int) -> void:
	c.hook(what, c.at_m(i, y, k))


## The way into a room, for whoever walks it by keys: points (x, layer over the ground, z) from outside to the middle of it.
static func way_in(c: PoiCanvas, points: Array) -> void:
	for q in points.size():
		var p: Vector3i = points[q]
		at(c, "inside" if q == points.size() - 1 else "way:%d" % q, c.cx + p.x, c.gy + p.y, c.cz + p.z)


## Draws a part of the place with its middle moved by (ox, oz) voxels: hooks, lights and what moves go with it.
static func shifted(c: PoiCanvas, ox: int, oz: int, part: Callable) -> void:
	var n := [c.hooks.size(), c.lights.size(), c.flames.size(), (c.get_meta(&"movers", []) as Array).size()]
	var green := [c.plants.size(), c.ribbons.size()]
	c.cx += ox
	c.cz += oz
	part.call()
	c.cx -= ox
	c.cz -= oz
	var by := Vector3(ox, 0, oz) * PoiCanvas.S
	for i in range(int(n[0]), c.hooks.size()):
		c.hooks[i]["pos"] += by
	for i in range(int(green[0]), c.plants.size()):
		c.plants[i]["at"] = Transform3D(Basis.IDENTITY, by) * (c.plants[i]["at"] as Transform3D)
	for i in range(int(green[1]), c.ribbons.size()):
		c.ribbons[i]["pos"] += by
	for i in range(int(n[1]), c.lights.size()):
		c.lights[i]["pos"] += by
	for i in range(int(n[2]), c.flames.size()):
		c.flames[i]["pos"] += by
	var ms: Array = c.get_meta(&"movers", [])
	for i in range(int(n[3]), ms.size()):
		ms[i]["at"] += by


## A lean-to of planks or stone against a wall: nobody goes in. `out`: the side its roof falls to (-1 or 1 along x).
static func annex(c: PoiCanvas, x0: int, z0: int, x1: int, z1: int, hv: int, out: int, walls := "plank") -> void:
	if walls == "stone":
		stones(c, "stone", x0, 0, z0, x1, hv - 1, z1)
	else:
		stones(c, "stone", x0, 0, z0, x1, 1, z1)
		bands(c, walls, x0, 2, z0, x1, hv - 1, z1, 2)
	var w := x1 - x0 + 1
	for x in range(x0 - (1 if out < 0 else 0), x1 + (2 if out > 0 else 1)):
		var up := int(float((x1 - x) if out > 0 else (x - x0)) / w * w * 0.5)
		box(c, walls if walls != "stone" else "stone", x, hv, z0, x, hv + maxi(up, 0), z1)
		box(c, "roof", x, hv + maxi(up, 0), z0 - 2, x, hv + maxi(up, 0) + 1, z1 + 2)
	var mz := (z0 + z1) / 2
	var fx := x1 + 1 if out > 0 else x0 - 1
	box(c, "door", fx, 1, mz - 3, fx, mini(12, hv - 1), mz + 3)


# ------------------------------------------------------------------ brushes (voxels, relative to the canvas' middle and ground)

## A box, corners relative to the place's middle and its ground.
static func box(c: PoiCanvas, role: String, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	c.fill(role, c.cx + x0, c.gy + y0, c.cz + z0, c.cx + x1, c.gy + y1, c.cz + z1)


static func bands(c: PoiCanvas, role: String, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, band := 2) -> void:
	c.bands(role, c.cx + x0, c.gy + y0, c.cz + z0, c.cx + x1, c.gy + y1, c.cz + z1, band)


static func stones(c: PoiCanvas, role: String, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	c.courses(role, c.cx + x0, c.gy + y0, c.cz + z0, c.cx + x1, c.gy + y1, c.cz + z1)


static func cut(c: PoiCanvas, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	c.clear(c.cx + x0, c.gy + y0, c.cz + z0, c.cx + x1, c.gy + y1, c.cz + z1)


## Glass in a window (PoiCanvas.pane): lit from dusk where somebody lives.
static func pane(c: PoiCanvas, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	c.pane(c.cx + x0, c.gy + y0, c.cz + z0, c.cx + x1, c.gy + y1, c.cz + z1)


static func rod(c: PoiCanvas, role: String, a: Vector3, b: Vector3, thick := 1) -> void:
	var o := Vector3(c.cx, c.gy, c.cz)
	c.beam(role, o + a, o + b, thick)


static func limb(c: PoiCanvas, role: String, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var o := Vector3(c.cx, c.gy, c.cz)
	c.taper(role, o + a, o + b, ra, rb)


static func lump(c: PoiCanvas, role: String, p: Vector3, r: Vector3, rough := 0.3, only_air := false) -> void:
	c.blob(role, Vector3(c.cx, c.gy, c.cz) + p, r, rough, only_air)


## A house one can walk into: walls of `walls` ("stone", "log", "plank", "wall") over a stone foot, a plank floor flush with
## the ground's first layer, corner posts, a doorway in the middle of its front (+Z) unless `door_x` moves it, windows, a
## hollow roof. Rect in voxels, outer walls. Returns {x0, z0, x1, z1 (inside), top, door: Vector2i}.
static func house(c: PoiCanvas, x0: int, z0: int, x1: int, z1: int, hv: int, o := {}) -> Dictionary:
	var walls := String(o.get("walls", "wall"))
	var th := 3 if walls == "stone" else 2
	if bool(o.get("shut_up", false)):          # nobody comes in: no room is drawn behind the walls
		box(c, "dark", x0 + 1, 0, z0 + 1, x1 - 1, hv - 1, z1 - 1)
	var skin := "logwall" if walls == "log" else walls
	for r: Array in [[x0, z0, x1, z0 + th - 1], [x0, z1 - th + 1, x1, z1], [x0, z0, x0 + th - 1, z1], [x1 - th + 1, z0, x1, z1]]:
		if walls == "stone":
			stones(c, "stone", r[0], 0, r[1], r[2], hv - 1, r[3])
		else:
			stones(c, "stone", r[0], 0, r[1], r[2], 1, r[3])
			if walls == "wall":
				box(c, "wall", r[0], 2, r[1], r[2], hv - 1, r[3])
			else:
				bands(c, skin, r[0], 2, r[1], r[2], hv - 1, r[3], 2)
	if walls != "stone":
		for q: Array in [[x0, z0], [x1 - 1, z0], [x0, z1 - 1], [x1 - 1, z1 - 1]]:
			box(c, "timber", q[0], 0, q[1], q[0] + 1, hv - 1, q[1] + 1)
		if walls == "wall":      # a frame over the infill: a rail, a plate, studs
			for z: int in [z0, z1]:
				box(c, "timber", x0, hv - 2, z, x1, hv - 1, z)
				box(c, "timber", x0, 8, z, x1, 8, z)
				for x in range(x0, x1 + 1, 9):
					box(c, "timber", x, 2, z, x, hv - 1, z)
			for x2: int in [x0, x1]:
				box(c, "timber", x2, hv - 2, z0, x2, hv - 1, z1)
				box(c, "timber", x2, 8, z0, x2, 8, z1)
				for z2 in range(z0, z1 + 1, 9):
					box(c, "timber", x2, 2, z2, x2, hv - 1, z2)
	if not bool(o.get("shut_up", false)):
		box(c, "plank", x0 + th, 0, z0 + th, x1 - th, 0, z1 - th)
	for x3 in range(x0 + th, x1 - th + 1, 3) if not bool(o.get("shut_up", false)) else []:        # boards
		c.fill("timber" if (x3 / 3) % 5 == 0 else "plank", c.cx + x3, c.gy, c.cz + z0 + th, c.cx + mini(x3 + 2, x1 - th), c.gy, c.cz + z1 - th)
	var dx := int(o.get("door_x", (x0 + x1) / 2))
	doorway(c, dx, z1, th, hv, String(o.get("leaf", "open")), int(o.get("leaf_side", -1)))
	for w: Array in o.get("windows", []):            # [side: "n"|"s"|"e"|"w", place along it, half width]
		window(c, x0, z0, x1, z1, th, w)
	var top := hv
	var style := String(o.get("roof", "gable"))
	if style != "none":
		top = hollow_roof(c, x0, z0, x1, z1, hv, style, String(o.get("roof_role", "roof")), skin if walls != "stone" else "stone", bool(o.get("shut_up", false)))
	c.take(float(x0 + x1) * 0.5 / INV, float(z0 + z1) * 0.5 / INV, float(x1 - x0) * 0.5 / INV + 0.5, float(z1 - z0) * 0.5 / INV + 0.5)
	return {"x0": x0 + th, "z0": z0 + th, "x1": x1 - th, "z1": z1 - th, "top": top, "door": Vector2i(dx, z1)}


## A doorway in a wall whose outer face is z1: a clear way 1.4 m by 2.1 m, a frame, a sill one can step over, and its leaf:
## "open" (swung in against the wall), "none", "shut", "barred" (boards nailed over it).
static func doorway(c: PoiCanvas, dx: int, z1: int, th: int, hv: int, leaf := "open", side := -1) -> void:
	var dh := mini(DOOR_H, hv - 2)
	cut(c, dx - DOOR_W, 1, z1 - th + 1, dx + DOOR_W, dh, z1)
	box(c, "plank", dx - DOOR_W, 0, z1 - th + 1, dx + DOOR_W, 0, z1 + 1)
	box(c, "timber", dx - DOOR_W - 1, 1, z1, dx - DOOR_W - 1, dh + 1, z1 + 1)
	box(c, "timber", dx + DOOR_W + 1, 1, z1, dx + DOOR_W + 1, dh + 1, z1 + 1)
	box(c, "timber", dx - DOOR_W - 1, dh + 1, z1, dx + DOOR_W + 1, dh + 2, z1 + 1)
	match leaf:
		"open":
			box(c, "door", dx + side * DOOR_W, 1, z1 - th - 9, dx + side * DOOR_W, dh, z1 - th)
			box(c, PoiCanvas.METAL, dx + side * (DOOR_W - 1), 8, z1 - th - 8, dx + side * (DOOR_W - 1), 8, z1 - th - 7)
		"shut", "barred":
			box(c, "door", dx - DOOR_W, 1, z1 - 1, dx + DOOR_W, dh, z1 - 1)
			box(c, PoiCanvas.METAL, dx + DOOR_W - 2, 8, z1, dx + DOOR_W - 2, 9, z1)
			if leaf == "barred":
				rod(c, "plank", Vector3(dx - DOOR_W - 2, 5, z1 + 2), Vector3(dx + DOOR_W + 2, 8, z1 + 2), 2)
				rod(c, "plank", Vector3(dx - DOOR_W - 2, 13, z1 + 2), Vector3(dx + DOOR_W + 2, 10, z1 + 2), 2)


static func window(c: PoiCanvas, x0: int, z0: int, x1: int, z1: int, th: int, w: Array) -> void:
	var a := int(w[1])
	var hw := int(w[2]) if w.size() > 2 else 2
	var y := int(w[3]) if w.size() > 3 else 8
	match String(w[0]):
		"n":
			cut(c, a - hw, y, z0, a + hw, y + 5, z0 + th - 1)
			pane(c, a - hw, y, z0 + th - 1, a + hw, y + 5, z0 + th - 1)
			box(c, "timber", a - hw - 1, y - 1, z0 - 1, a + hw + 1, y - 1, z0)
			box(c, "timber", a, y, z0, a, y + 5, z0)
		"s":
			cut(c, a - hw, y, z1 - th + 1, a + hw, y + 5, z1)
			pane(c, a - hw, y, z1 - th + 1, a + hw, y + 5, z1 - th + 1)
			box(c, "timber", a - hw - 1, y - 1, z1, a + hw + 1, y - 1, z1 + 1)
			box(c, "timber", a, y, z1, a, y + 5, z1)
			box(c, "door", a - hw - 3, y, z1 + 1, a - hw - 1, y + 5, z1 + 1)
			box(c, "door", a + hw + 1, y, z1 + 1, a + hw + 3, y + 5, z1 + 1)
		"w":
			cut(c, x0, y, a - hw, x0 + th - 1, y + 5, a + hw)
			pane(c, x0 + th - 1, y, a - hw, x0 + th - 1, y + 5, a + hw)
			box(c, "timber", x0 - 1, y - 1, a - hw - 1, x0, y - 1, a + hw + 1)
			box(c, "timber", x0, y, a, x0, y + 5, a)
		"e":
			cut(c, x1 - th + 1, y, a - hw, x1, y + 5, a + hw)
			pane(c, x1 - th + 1, y, a - hw, x1 - th + 1, y + 5, a + hw)
			box(c, "timber", x1, y - 1, a - hw - 1, x1 + 1, y - 1, a + hw + 1)
			box(c, "timber", x1, y, a, x1, y + 5, a)


## A roof two voxels thick with the room open to it, tie beams across, gable ends closed in the walls' stuff. "gable", "hip"
## or "cone". Returns its top layer.
static func hollow_roof(c: PoiCanvas, x0: int, z0: int, x1: int, z1: int, y: int, style: String, role := "roof", gable := "plank", solid := false) -> int:
	var pitch := clampf(float(c.style.get("pitch", 1.0)), 0.6, 1.5)
	var along_x := (x1 - x0) >= (z1 - z0)
	var top := y
	if style == "cone":
		var r := float(maxi(x1 - x0, z1 - z0)) * 0.5 + 3.0
		var hv := int(ceil(r * pitch)) + 1
		var mx := c.cx + (x0 + x1) / 2
		var mz := c.cz + (z0 + z1) / 2
		c.cone(role, mx, mz, c.gy + y, hv, r, 0.8)
		for t in maxi(hv - 5, 0):
			var ri := lerpf(r, 0.8, float(t) / float(hv - 1)) - 3.0
			if ri > 1.0:
				c.vol.fill_box(Vector3i(mx - int(ri * 0.7), c.gy + y + t, mz - int(ri * 0.7)), Vector3i(mx + int(ri * 0.7), c.gy + y + t, mz + int(ri * 0.7)), 0)
		return y + hv
	var span := (z1 - z0 if along_x else x1 - x0) + 6
	var rise := int(ceil(float(span) * 0.5 * pitch))
	for t2 in range(0, rise + 1, 3) if solid else range(rise + 1):
		var n := int(floor(float(t2) / pitch))
		var nx := int(floor(float(t2 + 1) / pitch))
		var hip := n if style == "hip" else 0
		if solid:
			if along_x and z0 - 3 + n <= z1 + 3 - n:
				box(c, role, x0 - 2 + hip, y + t2, z0 - 3 + n, x1 + 2 - hip, y + t2 + 2, z1 + 3 - n)
				if style == "gable" and z0 + n + 1 <= z1 - n - 1:
					box(c, gable, x0 - 2, y + t2, z0 + n, x0 - 2, y + t2 + 2, z1 - n)
					box(c, gable, x1 + 2, y + t2, z0 + n, x1 + 2, y + t2 + 2, z1 - n)
			elif not along_x and x0 - 3 + n <= x1 + 3 - n:
				box(c, role, x0 - 3 + n, y + t2, z0 - 3 + hip, x1 + 3 - n, y + t2 + 2, z1 + 3 - hip)
			top = y + t2 + 2
			continue
		var thick := maxi(nx - n + 1, 2)
		if along_x:
			var a := z0 - 3 + n
			var b := z1 + 3 - n
			if a > b:
				break
			box(c, role, x0 - 3 + hip, y + t2, a, x1 + 3 - hip, y + t2, mini(a + thick, b))
			box(c, role, x0 - 3 + hip, y + t2, maxi(b - thick, a), x1 + 3 - hip, y + t2, b)
			for gx: int in ([x0, x1] if style == "gable" else [x0 - 3 + hip, x1 + 3 - hip]):
				var o := 0 if style == "gable" else (1 if gx < (x0 + x1) / 2 else -1) * thick
				if b - thick - 1 >= a + thick + 1:
					box(c, gable if style == "gable" else role, mini(gx, gx + o), y + t2, a + thick + 1, maxi(gx, gx + o), y + t2, b - thick - 1)
		else:
			var a2 := x0 - 3 + n
			var b2 := x1 + 3 - n
			if a2 > b2:
				break
			box(c, role, a2, y + t2, z0 - 3 + hip, mini(a2 + thick, b2), y + t2, z1 + 3 - hip)
			box(c, role, maxi(b2 - thick, a2), y + t2, z0 - 3 + hip, b2, y + t2, z1 + 3 - hip)
			for gz: int in ([z0, z1] if style == "gable" else [z0 - 3 + hip, z1 + 3 - hip]):
				var o2 := 0 if style == "gable" else (1 if gz < (z0 + z1) / 2 else -1) * thick
				if b2 - thick - 1 >= a2 + thick + 1:
					box(c, gable if style == "gable" else role, a2 + thick + 1, y + t2, mini(gz, gz + o2), b2 - thick - 1, y + t2, maxi(gz, gz + o2))
		top = y + t2
	# tie beams under the roof
	if along_x:
		for x in range(x0 + 10, x1 - 6, 14):
			box(c, "timber", x, y - 1, z0, x + 1, y, z1)
	else:
		for z in range(z0 + 10, z1 - 6, 14):
			box(c, "timber", x0, y - 1, z, x1, y, z + 1)
	return top + 1


## A hearth against the back wall with its chimney through the roof; it burns when somebody lives here.
static func hearth(c: PoiCanvas, x: int, z: int, top: int) -> void:
	stones(c, "stone", x - 6, 0, z - 1, x + 6, 11, z + 3)
	cut(c, x - 4, 1, z + 1, x + 4, 7, z + 3)
	stones(c, "stone", x - 3, 12, z - 1, x + 3, top + 6, z + 2)
	cut(c, x - 1, top + 5, z, x + 1, top + 6, z + 1)
	box(c, "timber", x - 7, 9, z + 4, x + 7, 9, z + 4)
	box(c, "bark", x - 3, 1, z + 2, x + 3, 1, z + 2)
	if lived_in(c):
		box(c, "ember", x - 2, 2, z + 2, x + 2, 2, z + 2)
		c.flame(c.at_m(c.cx + x, c.gy + 3, c.cz + z + 2), 0.55)
		lit(c, c.at_m(c.cx + x, c.gy + 7, c.cz + z + 8), "fire", 1.3, 6.5)
	else:
		box(c, "ash", x - 2, 1, z + 3, x + 2, 1, z + 3)


## A bed, head to -Z; `cloth` its blanket.
static func bed(c: PoiCanvas, x: int, z: int, blanket := "cloth", y := 0) -> void:
	box(c, "timber", x, y + 1, z, x + 7, y + 3, z + 15)
	box(c, "straw", x + 1, y + 4, z + 1, x + 6, y + 4, z + 14)
	box(c, "canvas", x + 1, y + 5, z + 1, x + 6, y + 5, z + 3)
	box(c, blanket, x + 1, y + 5, z + 5, x + 6, y + 5, z + 14)
	box(c, "timber", x, y + 4, z, x + 7, y + 7, z)


static func table(c: PoiCanvas, x: int, z: int, w := 9, d := 6, y := 0) -> void:
	for q: Array in [[0, 0], [w - 1, 0], [0, d - 1], [w - 1, d - 1]]:
		box(c, "timber", x + q[0], y + 1, z + q[1], x + q[0], y + 5, z + q[1])
	box(c, "plank", x, y + 6, z, x + w - 1, y + 6, z + d - 1)


static func stool(c: PoiCanvas, x: int, z: int, y := 0) -> void:
	box(c, "timber", x, y + 1, z, x + 2, y + 2, z + 2)
	box(c, "plank", x, y + 3, z, x + 2, y + 3, z + 2)


## A shelf on a wall along x with what stands on it, by the seed.
static func shelf(c: PoiCanvas, x0: int, x1: int, y: int, z: int, things: Array, deep := 2) -> void:
	box(c, "plank", x0, y, z, x1, y, z + deep)
	var x := x0
	while x < x1:
		var th := String(things[c.rint(0, things.size() - 1)])
		var w := c.rint(0, 1)
		box(c, th, x, y + 1, z, mini(x + w, x1), y + c.rint(1, 3), z + deep - 1)
		x += w + 2


static func barrel(c: PoiCanvas, x: int, z: int, y := 0, hv := 7) -> void:
	if PoiFine.on(c):
		PoiFine.put(c, "barrel", c.at_m(c.cx + x, c.gy + y, c.cz + z), Basis(Vector3.UP, c.h(x, z, 61) * TAU), {"h": float(hv) * PoiCanvas.S, "r": 0.30})
		return
	c.disc("plank", c.cx + x, c.cz + z, 2.6, c.gy + y, c.gy + y + hv - 1, hv)
	c.ring(PoiCanvas.METAL, c.cx + x, c.cz + z, 3.0, 2.2, c.gy + y + 1, c.gy + y + 1)
	c.ring(PoiCanvas.METAL, c.cx + x, c.cz + z, 3.0, 2.2, c.gy + y + hv - 2, c.gy + y + hv - 2)


## A spoked wheel standing on the ground plane of its rim: centre (x, y, z), radius r, `thick` voxels wide along its axle ("x" or "z").
static func wheel(c: PoiCanvas, role: String, x: int, y: int, z: int, r: int, axle: String, thick := 2) -> void:
	if PoiFine.on(c) and role != "stone":                         # (a mill's stone is cut from the block)
		var mid := Vector3(float(x), float(y), float(z)) * PoiCanvas.S + (Vector3(float(thick) * 0.5, 0.5, 0.5) if axle == "x" else Vector3(0.5, 0.5, float(thick) * 0.5)) * PoiCanvas.S
		PoiFine.put(c, "wheel", mid, (Basis(Vector3.UP, PI * 0.5) if axle == "x" else Basis.IDENTITY) * Basis(Vector3.BACK, c.h(x, z, 62)), {"r": (float(r) + 0.5) * PoiCanvas.S, "wood": role})
		return
	for a in range(-r, r + 1):
		for b in range(-r, r + 1):
			var d := sqrt(float(a * a + b * b))
			if d > r + 0.4 or (d < r - 1.1 and a != 0 and b != 0 and d > 1.5):
				continue
			if axle == "x":
				box(c, role, x, y + b, z + a, x + thick - 1, y + b, z + a)
			else:
				box(c, role, x + a, y + b, z, x + a, y + b, z + thick - 1)


static func candle(c: PoiCanvas, x: int, y: int, z: int, lit := true) -> void:
	box(c, "bone", x, y, z, x, y + 1, z)
	if lit:
		box(c, "ember", x, y + 2, z, x, y + 2, z)
		c.flame(c.at_m(c.cx + x, c.gy + y + 2, c.cz + z), 0.14)


## What the laying to rest leaves, and only that: candles round the spot, a posy, a cloth. Each place calls it where its dead are.
static func laid_out(c: PoiCanvas, x: int, y: int, z: int) -> void:
	for a in 5:
		candle(c, x + int(roundf(cos(a * TAU / 5.0) * 6.0)), y, z + int(roundf(sin(a * TAU / 5.0) * 6.0)))
	box(c, "canvas", x - 3, y, z - 2, x + 3, y, z + 2)
	box(c, "accent", x - 1, y + 1, z, x + 1, y + 1, z)
	lit(c, c.at_m(c.cx + x, c.gy + y + 6, c.cz + z), "candle", 0.9, 5.0)


## A chest, or, once emptied, the same chest open.
static func chest(c: PoiCanvas, x: int, z: int, empty: bool, y := 0) -> void:
	box(c, "plank", x, y + 1, z, x + 8, y + 4, z + 4)
	box(c, PoiCanvas.METAL, x + 4, y + 1, z + 5, x + 4, y + 4, z + 5)
	if empty:
		cut(c, x + 1, y + 3, z + 1, x + 7, y + 4, z + 3)
		box(c, "plank", x, y + 5, z - 1, x + 8, y + 9, z)
	else:
		box(c, "plank", x, y + 5, z, x + 8, y + 6, z + 4)
		box(c, PoiCanvas.METAL, x + 1, y + 5, z, x + 1, y + 6, z + 5)
		box(c, PoiCanvas.METAL, x + 7, y + 5, z, x + 7, y + 6, z + 5)


## Flat stones from z0 out to z1, `w` voxels to each side of `x`, `gap` between them, at the floor's height: where the land falls
## away the contract's earth bank goes down from the last of them.
static func path(c: PoiCanvas, _spec: Dictionary, x: int, w: int, z0: int, z1: int, role := "path", slab := 5, gap := 1) -> void:
	var z := z0
	while z < z1:
		box(c, role, x - w + c.rint(-1, 1), 0, z, x + w + c.rint(-1, 1), 0, mini(z + slab - 1, z1))
		z += slab + gap


## The land's moss and snow on a wide place, in patches of a metre (row `passes`: ["state"]): the contract's own passes go voxel
## by voxel, and on five houses that is a third of all there is to draw.
static func weather(c: PoiCanvas) -> void:
	var snow := float(c.traits.get("snow_cap", 0.0))
	if snow <= 0.0:
		return
	for k in range(4, c.sz - 4, 2):
		for i in range(4, c.sx - 4, 2):
			if VoxelVolume.hash3(c.seed_v, (i + int(4.0 * sin(k * 0.21))) / 12, k / 12) > 0.25 + snow:
				continue
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var t := c.vol.get_column_top(i + q.x, k + q.y)
				if t > c.gy + 3 and t < c.sy - 3:
					c.fill("snow", i + q.x, t, k + q.y, i + q.x, t, k + q.y)


# ------------------------------------------------------------------ what moves

## A thing that hangs or turns, on a canvas of its own whose top layer is the pivot. `half` in metres. Draw it with the
## brushes and voxel layers from `hang_top(mc)` downward. motion: {motion, rate, amp, axis, when}, the contract's words.
static func mover(c: PoiCanvas, name_s: String, pivot: Vector3, half: Vector2, height_m: float, motion: Dictionary) -> PoiCanvas:
	var all: Array = c.get_meta(&"movers", [])
	var mc := PoiCanvas.new(c.style, half, height_m, 0.5, c.seed_v + all.size() * 101 + 7, c.state, c.gore)
	PoiGem.open(mc)
	all.append({"id": name_s, "at": pivot, "canvas": mc, "half": Vector3(half.x, height_m + 0.75, half.y)}.merged(motion))
	c.set_meta(&"movers", all)
	return mc


static func _movers(draw: Callable, spec: Dictionary) -> Array:
	var key := hash([spec["kind"], spec["seed"], spec["biome"], spec["culture"], spec["state"], spec["gore"], spec["marks"]])
	var me := OS.get_thread_caller_id()
	_lock.lock()
	var got: Dictionary = _made.get(me, {})
	_lock.unlock()
	if got.get("key") != key:
		var r := PoiBody.row(String(spec["kind"]))
		var c := PoiCanvas.new(PoiStyle.make(String(spec["culture"]), String(spec["biome"])), PoiBody.half_of(String(spec["kind"])), float(r["height"]), 1.0,
			int(spec["seed"]), String(spec["state"]), String(spec["gore"]))
		draw.call(c, spec)
		got = {"key": key, "movers": c.get_meta(&"movers", [])}
		_lock.lock()
		_made[me] = got
		_lock.unlock()
	return got["movers"]


static func parts_of(draw: Callable, spec: Dictionary) -> Array:
	return _movers(draw, spec).map(func(m: Dictionary) -> Dictionary:
		var p := m.duplicate()
		p.erase("canvas")
		return p)


## The mover's own voxels, its top at the part's middle.
static func part_of(draw: Callable, id: String, c: PoiCanvas, spec: Dictionary) -> void:
	for m: Dictionary in _movers(draw, spec):
		if String(m["id"]) != id:
			continue
		var mc: PoiCanvas = m["canvas"]
		for y in range(1, mc.sy):
			for k in mc.sz:
				for i in mc.sx:
					var v := mc.vol.get_voxel(i, y, k)
					if v != 0:
						c.vol.set_voxel(i - mc.cx + c.cx, y - hang_top(mc) + c.gy, k - mc.cz + c.cz, v)
		PoiGem.brought(mc, c, Vector3i(c.cx, c.gy - hang_top(mc), c.cz), 0, false)


static func hang_top(mc: PoiCanvas) -> int:
	return mc.sy - 5


## A noose: `len_v` voxels of rope and the loop.
static func noose(mc: PoiCanvas, len_v: int) -> void:
	var y := hang_top(mc)
	mc.fill("rope", mc.cx, y - len_v, mc.cz, mc.cx, y, mc.cz)
	var b := y - len_v
	mc.fill("rope", mc.cx - 1, b, mc.cz, mc.cx + 1, b, mc.cz)
	mc.fill("rope", mc.cx - 2, b - 3, mc.cz, mc.cx - 2, b - 1, mc.cz)
	mc.fill("rope", mc.cx + 2, b - 3, mc.cz, mc.cx + 2, b - 1, mc.cz)
	mc.fill("rope", mc.cx - 1, b - 4, mc.cz, mc.cx + 1, b - 4, mc.cz)


## What hangs where a man was hanged: a shrouded figure, wound from the hood to the feet and bound at neck, waist and ankles;
## content.gore "full" leaves it the colour of its own clothes under the hood. No face, no wound. From layer `y` downward.
static func hanged(mc: PoiCanvas, y: int) -> void:
	var x := mc.cx
	var z := mc.cz
	mc.fill("rope", x, y, z, x, hang_top(mc), z)
	var stuff := "cloth" if mc.gore == "full" else "canvas"
	# half width and half depth from the crown down: hood, neck, shoulders, chest, waist, hips, thighs, shins, feet
	var form: Array = [[1.2, 1.2], [1.8, 1.7], [1.8, 1.8], [1.5, 1.6], [1.0, 1.0], [2.4, 1.3], [3.3, 1.6], [3.4, 1.8], [3.1, 1.8], [2.9, 1.7], [2.6, 1.6], [2.2, 1.4],
		[2.4, 1.6], [2.5, 1.7], [2.4, 1.7], [2.2, 1.6], [2.0, 1.5], [1.8, 1.4], [1.6, 1.3], [1.5, 1.2], [1.2, 1.1], [1.3, 1.6], [0.9, 1.9]]
	var id_h := mc.shade("canvas", 1)
	var id_b := mc.shade(stuff, 2)
	for t in form.size():
		var w := float(form[t][0])
		var d := float(form[t][1])
		var id_v := id_h if t < 5 else id_b
		if t in [4, 11, 20]:
			id_v = mc.shade("rope", t)
		for k in range(-2, 3):
			for i in range(-4, 5):
				if (i * i) / (w * w) + (k * k) / (d * d) <= 1.08:
					mc.fill_id(id_v, x + i, y - 1 - t, z + k, x + i, y - 1 - t, z + k)


## An iron cage hung from its ring; what is in it follows content.gore. `gone`: opened and emptied.
static func cage(mc: PoiCanvas, y: int, gone := false) -> void:
	var x := mc.cx
	var z := mc.cz
	mc.fill(PoiCanvas.METAL, x, y, z, x, hang_top(mc), z)
	mc.fill(PoiCanvas.METAL, x - 1, y - 1, z - 1, x + 1, y, z + 1)
	for ring_y: int in [y - 3, y - 8, y - 16]:
		mc.ring("rust" if ring_y == y - 8 else PoiCanvas.METAL, x, z, 3.6, 2.6, ring_y, ring_y)
	for a in 8:
		var bx := x + int(roundf(cos(a * TAU / 8.0) * 3.0))
		var bz := z + int(roundf(sin(a * TAU / 8.0) * 3.0))
		if gone and a in [1, 2]:
			continue
		mc.fill(PoiCanvas.METAL, bx, y - 16, bz, bx, y - 3, bz)
	for q: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		mc.fill(PoiCanvas.METAL, x + q.x * 2, y - 2, z + q.y * 2, x + q.x * 2, y - 2, z + q.y * 2)
	mc.disc(PoiCanvas.METAL, x, z, 3.0, y - 17, y - 17, 1)
	if gone or mc.gore == "off":
		return
	mc.fill("bone", x - 1, y - 16, z, x + 1, y - 15, z + 1)
	mc.fill("canvas" if mc.gore == "low" else "cloth", x - 1, y - 14, z, x + 1, y - 9, z + 1)
	mc.fill("bone", x, y - 8, z, x + 1, y - 6, z + 1)


static func swing(c: PoiCanvas, deg := 5.0) -> Dictionary:
	return {"motion": "sway", "amp": deg_to_rad(deg * c.rrange(0.7, 1.3)), "rate": TAU / c.rrange(2.8, 4.2), "axis": Vector3(1, 0, 0) if c.r01() < 0.5 else Vector3(0, 0, 1), "when": "always"}


## A light in one of this lane's colours (data/themes/<theme>/lands/pois/_ct_lights.json).
static func lit(c: PoiCanvas, at: Vector3, tint: String, energy: float, reach: float) -> void:
	c.light(at, Color.html(String((PoiStyle._json(PoiSetpieceGrammar.DIR + "_ct_lights.json").get("lights", {}) as Dictionary).get(tint, "ffffff"))), energy, reach)
