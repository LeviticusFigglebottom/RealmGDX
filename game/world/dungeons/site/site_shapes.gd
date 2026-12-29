class_name SiteShapes
extends RefCounted
## The one large thing a room laid out by hand is known by from its door: SitePreset, a room's `shapes`, each
## [name, x, z, ...] in the level's own voxels, y from the room's floor. Laid by SiteDungeonBuilder after the walls and before
## doors, chests and foes are given their places, so everybody keeps clear of them. No rng.
##   ["block", x0, y0, z0, x1, y1, z1, group]        plain masonry (the far side not included)
##   ["bearer", x, z, side, tall, lit]               a stone bearer, his bowl held out (tall in voxels to his shoulders)
##   ["horse", x, z, side]                           the bones of a horse, standing as it was harnessed
##   ["wagon", x, z, side]                           the king's wagon, its hoops bare
##   ["coffin", x, z, side, done]                    on trestles; done 0 (planks) .. 3 (its lid on)
##   ["cage", x, z, y]                               an iron cage on a chain from the roof, a lamp in it
##   ["wheel", x, z, side, radius]                   the great wheel that turned the bridge
##   ["mound", x, z, radius, high, group]            a heap
##   ["wreck", x, z, side, long]                     what is left of a bridge that fell
##   ["dead", x, z]                                  bones that do not get up

const SIDES := {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "w": Vector2i(-1, 0)}


static func lay(b: Variant, rm: Dictionary) -> void:
	for q: Array in (rm.r as Dictionary).get("shapes", []):
		var h := Hand.new(b, rm, q)
		match String(q[0]):
			"block":
				var fy := int(rm.fy)
				b.box(Vector3i(int(q[1]), fy + int(q[2]), int(q[3])), Vector3i(int(q[4]), fy + int(q[5]), int(q[6])), StringName(String(q[7])))
				(rm.props as Array).append(Rect2i(int(q[1]), int(q[3]), int(q[4]) - int(q[1]), int(q[6]) - int(q[3])))
			"bearer": _bearer(h, int(q[4]), bool(q[5]))
			"horse": _horse(h)
			"wagon": _wagon(h)
			"coffin": _coffin(h, int(q[4]))
			"cage": _cage(h, int(q[3]))
			"wheel": _wheel(h, int(q[4]))
			"mound":
				b.vol.fill_cone(Vector3(h.x, h.fy, h.z), float(q[3]), float(q[4]), 1.0, b.ids(StringName(String(q[5]))), 0.35, h.x, true)
				h.keep(int(q[3]), int(q[3]))
			"wreck": _wreck(h, int(q[4]))
			"dead": _dead(h)


## Writes in a thing's own frame: u to its right hand, v the way it faces, y from the floor.
class Hand extends RefCounted:
	var b: Variant
	var rm: Dictionary
	var x := 0
	var z := 0
	var fy := 0
	var out := Vector2i(0, 1)

	func _init(p_b: Variant, p_rm: Dictionary, q: Array) -> void:
		b = p_b
		rm = p_rm
		fy = int(rm.fy)
		if String(q[0]) == "block":
			return
		x = int(q[1])
		z = int(q[2])
		if q.size() > 3 and q[3] is String:
			out = SIDES[String(q[3])]

	func dot(u: int, y: int, v: int, g: StringName, shade := -1) -> void:
		b.put(x + out.y * u + out.x * v, fy + y, z - out.x * u + out.y * v, g, shade)

	func box(u0: int, y0: int, v0: int, u1: int, y1: int, v1: int, g: StringName) -> void:
		for y in range(y0, y1 + 1):
			for v in range(v0, v1 + 1):
				for u in range(u0, u1 + 1):
					dot(u, y, v, g)

	func ball(cu: float, cy: float, cv: float, ru: float, ry: float, rv: float, g: StringName) -> void:
		for y in range(floori(cy - ry), ceili(cy + ry) + 1):
			for v in range(floori(cv - rv), ceili(cv + rv) + 1):
				for u in range(floori(cu - ru), ceili(cu + ru) + 1):
					if pow((u - cu) / ru, 2.0) + pow((y - cy) / ry, 2.0) + pow((v - cv) / rv, 2.0) <= 1.0:
						dot(u, y, v, g)

	func at(u: float, y: float, v: float) -> Vector3:
		return Vector3(x + out.y * u + out.x * v + 0.5, fy + y, z - out.x * u + out.y * v + 0.5)

	func lamp(kind: String, p: Vector3) -> void:
		(b.anchors.get_or_add(kind, []) as Array).append(p)

	## Nobody and nothing is put within `hu` by `hv` of its middle.
	func keep(hu: int, hv: int) -> void:
		var hx := hu if out.x == 0 else hv
		var hz := hv if out.x == 0 else hu
		(rm.props as Array).append(Rect2i(x - hx, z - hz, hx * 2 + 1, hz * 2 + 1))


static func _bearer(h: Hand, tall: int, lit: bool) -> void:
	var w := 5 + tall / 12
	h.box(-w - 2, 0, -w - 1, w + 2, 3, w + 1, &"sashlar")
	for y in tall:                                            # a cloak that falls straight from the shoulders
		var k := float(y) / tall
		var r := lerpf(float(w), w * 0.72, k)
		h.ball(0.0, 4.0 + y, 0.0, r, 0.9, r * 0.75, &"dplaster")
	h.ball(0.0, tall + 4.0 + w * 0.55, 0.0, w * 0.5, w * 0.62, w * 0.5, &"dplaster")
	var hand := tall - 3
	h.box(-w, hand, 1, -w + 2, hand + 2, w + 5, &"dplaster")      # both arms held out
	h.box(w - 2, hand, 1, w, hand + 2, w + 5, &"dplaster")
	h.box(-w, hand + 3, w + 1, w, hand + 5, w + 8, &"brass")
	h.box(-w + 2, hand + 5, w + 3, w - 2, hand + 5, w + 6, &"dark")
	if lit:
		h.box(-2, hand + 6, w + 3, 2, hand + 9, w + 6, &"ember")
		h.box(-1, hand + 10, w + 4, 1, hand + 12, w + 5, &"ember")
		h.lamp("bowls", h.at(0.0, hand + 13.0, w + 5.0))
	h.keep(w + 3, w + 9)


static func _horse(h: Hand) -> void:
	for s: int in [-4, 4]:
		for v: int in [-12, 11]:
			h.box(s - 1, 0, v, s, 17, v + 1, &"bone")
			h.box(s - 1, 0, v, s, 1, v + 3, &"sash")
	h.box(-1, 27, -14, 1, 29, 13, &"bone")                    # the back
	for v2 in range(-9, 10, 3):                               # the ribs
		for y in range(16, 27):
			var u := roundi(6.0 * sqrt(maxf(0.0, 1.0 - pow((y - 22) / 7.0, 2.0))))
			h.dot(-u, y, v2, &"bone")
			h.dot(u, y, v2, &"bone")
	h.box(-3, 18, -14, 3, 26, -12, &"bone")
	h.box(-3, 18, 10, 3, 26, 12, &"bone")
	for i in 14:                                              # the neck goes up and forward
		h.box(-1, 26 + i, 12 + i / 2, 1, 28 + i, 14 + i / 2, &"bone")
	h.box(-3, 37, 18, 3, 43, 23, &"bone")                     # the head, hanging a little
	h.box(-2, 33, 22, 2, 40, 31, &"bone")
	h.box(-3, 40, 22, -3, 41, 23, &"dark")
	h.box(3, 40, 22, 3, 41, 23, &"dark")
	h.box(-3, 43, 18, -2, 46, 19, &"bone")
	h.box(2, 43, 18, 3, 46, 19, &"bone")
	h.box(-7, 15, 8, 7, 16, 9, &"rope")                       # still in harness
	h.box(-7, 16, 8, -7, 29, 9, &"rope")
	h.box(7, 16, 8, 7, 29, 9, &"rope")
	h.box(-7, 30, 8, 7, 30, 9, &"rug")
	h.keep(9, 33)


static func _wagon(h: Hand) -> void:
	for s: int in [-19, 19]:
		for v: int in [-28, 28]:
			for a in 96:
				var t := TAU * a / 96.0
				for r: float in [11.0, 12.0]:
					for t2 in 3:
						h.dot(s + t2 - 1, 13 + roundi(sin(t) * r), v + roundi(cos(t) * r), &"dtimber")
			for a2 in 8:
				for r2 in 11:
					h.dot(s, 13 + roundi(sin(TAU * a2 / 8.0) * r2), v + roundi(cos(TAU * a2 / 8.0) * r2), &"dplank")
			h.box(s - 2, 11, v - 2, s + 2, 15, v + 2, &"brass")
	for v3: int in [-28, 28]:
		h.box(-18, 12, v3 - 1, 18, 14, v3 + 1, &"dtimber")
	h.box(-16, 15, -40, 16, 17, 40, &"dplank")
	for s2: int in [-16, 16]:                                 # its sides, carved and gilded
		h.box(s2, 18, -40, s2, 27, 40, &"dplank")
		h.box(s2, 28, -40, s2, 28, 40, &"gold")
		for v4 in range(-36, 37, 12):
			h.box(s2, 20, v4 - 2, s2, 25, v4 + 2, &"brass")
	for v5 in range(-40, 41, 20):                             # hoops, a rag or two left on them
		for a3 in 60:
			var t3 := PI * a3 / 59.0
			h.box(roundi(cos(t3) * 16.0), 28 + roundi(sin(t3) * 26.0), v5, roundi(cos(t3) * 16.0), 28 + roundi(sin(t3) * 26.0), v5 + 1, &"dtimber")
	for v6 in range(-19, 20):
		for a4 in range(20, 52):
			var t4 := PI * a4 / 59.0
			if VoxelVolume.hash3(a4 / 5, v6 / 4, 3) > 0.3:
				h.dot(roundi(cos(t4) * 15.0), 28 + roundi(sin(t4) * 25.0), v6, &"rug")
	h.box(-9, 18, -24, 9, 24, 24, &"cstone")                  # the bier the king was carried on, empty
	h.box(-7, 25, -22, 7, 25, 22, &"rug")
	h.box(-1, 12, 41, 1, 14, 96, &"dtimber")                  # the pole between the horses
	h.keep(22, 44)


static func _coffin(h: Hand, done: int) -> void:
	for v: int in [-12, 12]:
		h.box(-9, 9, v - 1, 9, 10, v + 1, &"dtimber")
		for s: int in [-8, 8]:
			h.box(s - 1, 0, v - 1, s, 8, v, &"dtimber")
	h.box(-7, 11, -17, 7, 11, 17, &"dplank")
	if done >= 1:
		h.box(-7, 12, -17, -7, 19, 17, &"dplank")
		h.box(-7, 12, -17, 7, 19, -17, &"dplank")
	if done >= 2:
		h.box(7, 12, -17, 7, 19, 17, &"dplank")
		h.box(-7, 12, 17, 7, 19, 17, &"dplank")
	if done >= 3:
		h.box(-8, 20, -18, 8, 21, 18, &"dtimber")
		h.box(-1, 22, -12, 1, 22, 12, &"brass")
		h.box(-4, 22, -7, 4, 22, -5, &"brass")
	else:
		h.box(11, 0, -14, 13, 1, 15, &"dplank")
		h.box(12, 2, -12, 14, 3, 12, &"dplank")
	h.keep(14, 19)


static func _cage(h: Hand, y0: int) -> void:
	var y := y0 + 26
	while y + h.fy < int(h.b.size.y) - 2 and h.b.air(h.x + 7, h.fy + y, h.z + 7):      # beside the hole in the roof the chain ends in a beam
		y += 1
	var top := mini(y, y0 + 90)
	h.box(-60, top - 6, -2, 60, top - 2, 2, &"dtimber")
	for yy in range(y0 + 24, top - 5):
		if posmod(yy, 4) < 3:
			h.dot(0, yy, 0, &"iron")
			h.dot(1 if posmod(yy, 8) < 4 else 0, yy, 0 if posmod(yy, 8) < 4 else 1, &"iron")
	h.box(-9, y0, -9, 9, y0 + 1, 9, &"iron")
	h.box(-9, y0 + 22, -9, 9, y0 + 23, 9, &"iron")
	for u in range(-9, 10, 3):
		for s: int in [-9, 9]:
			h.box(u, y0 + 2, s, u, y0 + 21, s, &"iron")
			h.box(s, y0 + 2, u, s, y0 + 21, u, &"iron")
	h.box(-3, y0 + 2, -3, 3, y0 + 3, 3, &"brass")
	h.box(-2, y0 + 4, -2, 2, y0 + 10, 2, &"lamp")
	h.box(-3, y0 + 11, -3, 3, y0 + 11, 3, &"brass")
	h.lamp("lamps", h.at(0.0, y0 + 8.0, 0.0))


static func _wheel(h: Hand, r: int) -> void:
	var mid := r + 3
	for a in r * 14:
		var t := TAU * a / float(r * 14)
		for q in range(r - 3, r + 1):
			for v in range(-3, 4):
				h.dot(roundi(cos(t) * q), mid + roundi(sin(t) * q), v, &"dtimber" if absi(v) < 3 else &"iron")
	for k in 8:
		for q2 in r:
			var p := Vector2(cos(TAU * k / 8.0), sin(TAU * k / 8.0)) * q2
			h.box(roundi(p.x) - 1, mid + roundi(p.y) - 1, -1, roundi(p.x) + 1, mid + roundi(p.y) + 1, 1, &"dplank")
	h.box(-4, mid - 4, -5, 4, mid + 4, 5, &"brass")
	for s: int in [-5, 5]:
		h.box(-3, 0, s - 1, 3, mid - 4, s + 1, &"dtimber")
	h.keep(r + 2, 8)


static func _wreck(h: Hand, long: int) -> void:
	for i in long:
		var y := maxi(0, roundi(15.0 - i * 15.0 / long))
		if VoxelVolume.hash3(i / 5, 3, h.x) > 0.25:
			h.box(-13, y, i, 13 - int(VoxelVolume.hash3(i / 5, 9, h.x) * 14.0), y + 1, i, &"dplank")
		for s: int in [-14, 14]:
			h.box(s, y, i, s + 1, y + 3, i, &"dtimber")
	h.box(-22, 0, -6, -18, 34, -2, &"dtimber")
	h.box(17, 0, -8, 21, 19, -4, &"dtimber")
	(h.rm.props as Array).append(Rect2i(mini(h.x, h.x + h.out.x * long) - 22, mini(h.z, h.z + h.out.y * long) - 22, absi(h.out.x) * long + 44, absi(h.out.y) * long + 44))


static func _dead(h: Hand) -> void:
	h.box(-1, 0, -8, 1, 1, 6, &"bone")
	for v in range(-4, 4, 2):
		h.box(-4, 0, v, 4, 0, v, &"bone")
		h.dot(-4, 1, v, &"bone")
		h.dot(4, 1, v, &"bone")
	h.box(-2, 0, -14, 2, 4, -10, &"bone")
	h.box(-1, 2, -15, -1, 2, -15, &"dark")
	h.box(1, 2, -15, 1, 2, -15, &"dark")
	h.box(-4, 0, 8, -3, 1, 18, &"bone")
	h.box(3, 0, 7, 8, 1, 8, &"bone")
	h.box(8, 0, 8, 9, 1, 16, &"bone")
	h.box(6, 0, -10, 7, 0, 10, &"rust")
	h.keep(10, 19)
