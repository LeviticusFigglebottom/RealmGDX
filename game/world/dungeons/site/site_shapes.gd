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
##   ["stair", x, z, side, what]                     with `what` one of SiteGreat's stands over the stair nearest to x, z; without it a hoist over the stair nearest to x, z: two posts, a beam, a rope that hangs in it
##   ["dead", x, z]                                  bones that do not get up
##   ["bowl", x, z]                                  a brass bowl on its foot, cold (LordBowls lights it)
##   ["drip", x, z, radius, high]                    dripstone grown under a shaft: one tall, four lesser
##   ["stone", x, z, side, tall]                     a grave stone, its top rough, a row of signs cut in its face
##   ["skull", x, z, side, tall]                     a horse's skull on a pole, its bridle hanging
##   ["harness", x, z, side]                         a rail with a collar, traces and a saddle over it
##   ["cloth", x, z, side, y, wide, long]            a felt hanging on a pole, its hem eaten
##   ["runner", x0, z0, x1, z1]                      a carpet in the floor, worn through along the middle
##   ["inlay", x0, z0, x1, z1]                       a line of brass let into the floor
##   ["crown", x, z, y, radius]                      a ring of cold candles on chains from the roof
##   ["wax", x, z]                                   stumps of candles run together
##   ["fallen", x, z, side, tall]                    a stone bearer thrown down, his head off, his bowl rolled away
##   ["coil", x, z]                                  a coil of rope
##   ["pipe", x, z, side, y, long]                   a lead pipe along the wall behind it, its joints and one leak
##   ["crates", x, z, side, n]                       n crates, two below and one on them
##   ["berth", x, z, side]                           a bunk of planks, a blanket on it
##   ["table", x, z, side, long, high, deep]         boards on two trestles
##   ["boat", x, z, side, long]                      a boat on two blocks, one strake stove in
##   ["prop", x, z, side, tall]                      a pit prop: two posts, a head beam, a wedge
##   ["blown", x, z, side]                           candles the wind leans on: their wax and what burns run to the side it faces
##   ["drift", x, z, side, long]                     sand the wind has laid down, steep on the side it faces
##   ["ragged", x, z, side, y, long]                 a cloth in strips, blown out along the wall
##   ["straw", x, z, side]                           a bed of straw, a saddle for a pillow
##   ["scratched", x, z, side, y]                    a horse scratched into the wall behind it
##   ["blanket", x0, z0, x1, z1]                      a blanket, striped in three quiet colours
##   ["gutter", x0, z0, x1, z1]                      a run of water let into the floor

const DARK_METAL := &"iron"        # theme-lint: ok (VoxelPalette group id)
const WARM_METAL := &"brass"        # theme-lint: ok (VoxelPalette group id)
const BRIGHT := &"gold"        # theme-lint: ok (VoxelPalette group id)
const GREAT := preload("res://world/dungeons/site/site_great.gd")
const HOWE := preload("res://world/dungeons/site/site_howe.gd")
const FINE := preload("res://world/dungeons/site/site_fine.gd")
const HUNG := ["arms", "cloth", "pipe", "ragged", "scratched", "cage", "crown", "bier_hung", "coffin_hung", "web", "net", "dais", "sunk", "stair", "carved", "daylight"]      # theme-lint: ok (shape id of SiteShapes, not shown)
const SIDES := {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "w": Vector2i(-1, 0)}


static func lay(b: Variant, rm: Dictionary) -> void:
	for q: Array in (rm.r as Dictionary).get("shapes", []):
		var h := Hand.new(b, rm, q)
		h.wants = bool((rm.r as Dictionary).get("fine", false))
		match String(q[0]):
			"block":
				var fy := int(rm.fy)
				b.box(Vector3i(int(q[1]), fy + int(q[2]), int(q[3])), Vector3i(int(q[4]), fy + int(q[5]), int(q[6])), StringName(String(q[7])))
				(rm.props as Array).append(Rect2i(int(q[1]), int(q[3]), int(q[4]) - int(q[1]), int(q[6]) - int(q[3])))
			"bearer": _bearer(h, int(q[4]), bool(q[5]))
			"horse": _horse(h)      # theme-lint: ok (shape id of SiteShapes, not shown)
			"wagon": _wagon(h)      # theme-lint: ok (shape id of SiteShapes, not shown)
			"coffin": _coffin(h, int(q[4]))
			"cage": _cage(h, int(q[3]))
			"wheel": _wheel(h, int(q[4]))
			"mound" when h.wants:
				GREAT.lay(h, ["heap", h.x, h.z, int(q[3]), String(q[5])])
			"mound":
				b.vol.fill_cone(Vector3(h.x, h.fy, h.z), float(q[3]), float(q[4]), 1.0, b.ids(StringName(String(q[5]))), 0.35, h.x, true)
				h.keep(int(q[3]), int(q[3]))
			"wreck": _wreck(h, int(q[4]))
			"dead": _dead(h)
			"bowl": _bowl(h)
			"drip": _drip(h, int(q[3]), int(q[4]))
			"stone": _stone(h, int(q[4]))
			"skull": _skull(h, int(q[4]))
			"harness": _harness(h)
			"cloth": _cloth(h, int(q[4]), int(q[5]), int(q[6]))
			"runner": _runner(b, rm, q)
			"inlay": _inlay(b, rm, q)
			"crown": _crown(h, int(q[3]), int(q[4]))      # theme-lint: ok (shape id of SiteShapes, not shown)
			"wax": _wax(h)
			"fallen": _fallen(h, int(q[4]))
			"coil": _coil(h)
			"pipe": _pipe(h, int(q[4]), int(q[5]))
			"crates": _crates(h, int(q[4]))
			"berth": _berth(h)
			"boat": _boat(h, int(q[4]))
			"table": _table(h, int(q[4]), int(q[5]), int(q[6]))
			"prop": _prop(h, int(q[4]))
			"blown": _blown(h)
			"drift": _drift(h, int(q[4]))
			"ragged": _ragged(h, int(q[4]), int(q[5]))
			"straw": _straw(h)
			"scratched":
				for sy in HORSE.size():
					for su in 17:
						if String(HORSE[sy])[su] == "#":
							h.dot(su - 8, int(q[4]) - sy, 0, &"dplaster")
			"blanket":
				for bx in range(int(q[1]), int(q[3])):
					for bz in range(int(q[2]), int(q[4])):
						var band := posmod(bz - int(q[2]), 9)
						b.put(bx, int(rm.fy), bz, &"dcloth" if band < 5 else (&"linen" if band == 6 else &"dtimber"))
			"gutter":
				for gx in range(int(q[1]), int(q[3])):
					for gz in range(int(q[2]), int(q[4])):
						if bool(b.solid(gx, int(rm.fy) - 1, gz)):
							b.put(gx, int(rm.fy) - 1, gz, &"dcobble" if gz in [int(q[2]), int(q[4]) - 1] else &"dwater")
			"stair":
				for p: Variant in (b.link_points as Dictionary).values():
					if Vector2((p as Vector3i).x - h.x, (p as Vector3i).z - h.z).length() < 60.0 and absi((p as Vector3i).y - h.fy) < 12:
						h.x = (p as Vector3i).x
						h.z = (p as Vector3i).z
						if q.size() > 4 and String(q[4]) == "arch":     # it stands over the first tread, square to the way down, whatever side the doors are on
							for st: Dictionary in b.stairs:
								var down := Vector2i((st.foot as Vector3i).x - (st.top as Vector3i).x, (st.foot as Vector3i).z - (st.top as Vector3i).z)
								if (st.foot as Vector3i) == (p as Vector3i) and down != Vector2i.ZERO:
									h.out = Vector2i(-signi(down.x), 0) if absi(down.x) > absi(down.y) else Vector2i(0, -signi(down.y))
									h.x = (st.top as Vector3i).x
									h.z = (st.top as Vector3i).z
							GREAT.lay(h, ["arch", h.x, h.z, String(q[3])])
						elif q.size() > 4 and String(q[4]) != "":
							GREAT.lay(h, [String(q[4]), h.x, h.z, String(q[3])])
						else:
							_stair(h)
						break
			_:
				if not HOWE.lay(h, q):
					GREAT.lay(h, q)
		if h.fine:
			h.fine.settle()
			(b.fine as Array).append(h.fine)
		for m: FINE in h.movers:
			m.settle()
			(b.fine as Array).append(m)


## Writes in a thing's own frame: u to its right hand, v the way it faces, y from the floor.
class Hand extends RefCounted:
	var b: Variant
	var rm: Dictionary
	var x := 0
	var z := 0
	var fy := 0
	var out := Vector2i(0, 1)
	var wants := false                                          # its room is drawn finer than its voxels (SiteFine)
	var fine: FINE = null
	var movers: Array = []                                      # what of it can move, each a FINE of its own
	var _kept: FINE = null
	var _airy := false

	func _init(p_b: Variant, p_rm: Dictionary, q: Array) -> void:
		b = p_b
		rm = p_rm
		fy = int(rm.fy)
		if String(q[0]) in ["block", "runner", "inlay", "gutter", "blanket"]:
			return
		x = int(q[1])
		z = int(q[2])
		if q.size() > 3 and q[3] is String:
			out = SIDES[String(q[3])]
		if bool(rm.get("relief", false)) and not String(q[0]) in HUNG:      # its floor is not one level: a thing stands on what is under it
			while fy < int(rm.fy) + 24 and bool(b.solid(x, fy, z)):
				fy += 1
			while fy > int(rm.fy) - 24 and bool(b.air(x, fy - 1, z)):
				fy -= 1

	## What is laid from here to stays() can move: drawn by itself, about `pivot` (this frame). `airy`: it is only drawn, nobody walks into it.
	## In a room that is not drawn finer it stays where it is, as voxels.
	func moves(id: String, kind: String, pivot: Vector3, way := Vector2(0, 1), airy := false) -> void:
		if not wants:
			return
		_kept = fine
		fine = FINE.new(b, self)
		_airy = airy
		fine.mover = {id = "%d_%d_%s" % [x, z, id], kind = kind, at = at(pivot.x, pivot.y, pivot.z), way = Vector3(out.y * way.x + out.x * way.y, 0.0, -out.x * way.x + out.y * way.y).normalized()}
		movers.append(fine)

	func stays() -> void:
		if wants:
			fine = _kept
			_airy = false

	func dot(u: int, y: int, v: int, g: StringName, shade := -1) -> void:
		if _airy:
			return
		var px := x + out.y * u + out.x * v
		var pz := z - out.x * u + out.y * v
		if wants and y >= 0 and _fine().takes(px, fy + y, pz):
			b.put(px, fy + y, pz, g, shade)
			fine.laid(px, fy + y, pz)
		else:
			b.put(px, fy + y, pz, g, shade)

	func _fine() -> FINE:
		if not is_instance_valid(fine):
			fine = FINE.new(b, self)
		return fine

	func box(u0: int, y0: int, v0: int, u1: int, y1: int, v1: int, g: StringName) -> void:
		if wants and not _fine().quiet and fine.box(u0, y0, v0, u1, y1, v1, g):
			fine.quiet = true
			_box(u0, y0, v0, u1, y1, v1, g)
			fine.quiet = false
		else:
			_box(u0, y0, v0, u1, y1, v1, g)

	func _box(u0: int, y0: int, v0: int, u1: int, y1: int, v1: int, g: StringName) -> void:
		for y in range(y0, y1 + 1):
			for v in range(v0, v1 + 1):
				for u in range(u0, u1 + 1):
					dot(u, y, v, g)

	func ball(cu: float, cy: float, cv: float, ru: float, ry: float, rv: float, g: StringName) -> void:
		if wants and not _fine().quiet and fine.ball(cu, cy, cv, ru, ry, rv, g):
			fine.quiet = true
			_ball(cu, cy, cv, ru, ry, rv, g)
			fine.quiet = false
		else:
			_ball(cu, cy, cv, ru, ry, rv, g)

	## A straight timber, bar or rope from one point to another, `r` half its thickness.
	func rod(a: Vector3, c: Vector3, r: float, g: StringName) -> void:
		if wants:
			_fine().rod(a, c, r, g)
			fine.quiet = true
		var n := maxi(1, ceili(a.distance_to(c)))
		for i in n + 1:
			var p := a.lerp(c, float(i) / n)
			if r < 0.8:
				dot(roundi(p.x), roundi(p.y), roundi(p.z), g)
			else:
				_ball(p.x, p.y, p.z, r, r, r, g)
		if wants:
			fine.quiet = false

	## Aslant from `a` to `c`; only where the thing is drawn finer.
	func slab(a: Vector3, c: Vector3, hw: float, hh: float, g: StringName) -> void:
		_fine().slab(a, c, hw, hh, g)
		fine.quiet = true
		var n := maxi(1, ceili(a.distance_to(c)))
		for i in n + 1:
			var p := a.lerp(c, float(i) / n)
			for k in range(-roundi(hw), roundi(hw) + 1):
				for y in range(roundi(p.y - hh), roundi(p.y + hh) + 1):
					if absf(c.z - a.z) >= absf(c.x - a.x):
						dot(roundi(p.x) + k, y, roundi(p.z), g)
					else:
						dot(roundi(p.x), y, roundi(p.z) + k, g)
		fine.quiet = false

	func shield(c: Vector3, way: Vector3, r: float, g: StringName, g2: StringName) -> void:
		_fine().shield(c, way, r, g, g2)

	func _ball(cu: float, cy: float, cv: float, ru: float, ry: float, rv: float, g: StringName) -> void:
		for y in range(floori(cy - ry), ceili(cy + ry) + 1):
			for v in range(floori(cv - rv), ceili(cv + rv) + 1):
				for u in range(floori(cu - ru), ceili(cu + ru) + 1):
					if pow((u - cu) / ru, 2.0) + pow((y - cy) / ry, 2.0) + pow((v - cv) / rv, 2.0) <= 1.0:
						dot(u, y, v, g)

	## A skull at `c` (its middle), looking along `way` on the floor's plan: brow, cheeks, two holes, a jaw.
	func skull(c: Vector3, way: Vector2, jaw := true) -> void:
		var w := way.normalized()
		var s := Vector2(-w.y, w.x)
		if not wants:
			ball(c.x, c.y, c.z, 2.6, 2.7, 2.7, &"bone")
			for k: int in [-1, 1]:
				dot(roundi(c.x + w.x * 2.6 + s.x * k), roundi(c.y), roundi(c.z + w.y * 2.6 + s.y * k), &"dark")
			return
		ball(c.x - w.x * 0.4, c.y + 0.5, c.z - w.y * 0.4, 1.9 + absf(w.x) * 0.4, 1.8, 1.9 + absf(w.y) * 0.4, &"bone")
		ball(c.x + w.x * 1.1, c.y - 0.6, c.z + w.y * 1.1, 1.35, 1.3, 1.35, &"bone")
		if jaw:
			ball(c.x + w.x * 1.2, c.y - 2.3, c.z + w.y * 1.2, 1.15, 0.6, 1.15, &"bone")
		for k2: int in [-1, 1]:
			ball(c.x + w.x * 1.85 + s.x * k2 * 0.75, c.y - 0.1, c.z + w.y * 1.85 + s.y * k2 * 0.75, 0.55, 0.6, 0.55, &"dark")
		ball(c.x + w.x * 2.35, c.y - 1.0, c.z + w.y * 2.35, 0.3, 0.45, 0.3, &"dark")

	func at(u: float, y: float, v: float) -> Vector3:
		return Vector3(x + out.y * u + out.x * v + 0.5, fy + y, z - out.x * u + out.y * v + 0.5)

	func lamp(kind: String, p: Vector3) -> void:
		(b.anchors.get_or_add(kind, []) as Array).append(p)

	## Nobody and nothing is put within `hu` by `hv` of its middle.
	func keep(hu: int, hv: int) -> void:
		var hx := hu if out.x == 0 else hv
		var hz := hv if out.x == 0 else hu
		(rm.props as Array).append(Rect2i(x - hx, z - hz, hx * 2 + 1, hz * 2 + 1))
		(rm.get_or_add("by_hand", []) as Array).append(Rect2i(x - hx, z - hz, hx * 2 + 1, hz * 2 + 1))


static func _bearer(h: Hand, tall: int, lit: bool) -> void:
	var w := 5 + tall / 12
	h.box(-w - 2, 0, -w - 1, w + 2, 3, w + 1, &"sashlar")
	h.box(-w - 1, 4, -w, w + 1, 4, w, &"sashlar")
	for y in tall:                                            # a cloak that falls from the shoulders in folds
		var k := float(y) / tall
		var r := lerpf(float(w), w * 0.7, k)
		for v in range(-w, w + 1):
			for u in range(-w - 1, w + 2):
				var fold := 0.12 if posmod(roundi(atan2(v, u) * 5.0), 2) == 0 else 0.0
				if pow(u / r, 2.0) + pow(v / (r * 0.75), 2.0) <= 1.0 - fold * (1.0 - k):
					h.dot(u, 5 + y, v, &"dplaster", 1 if fold > 0.0 else 3)
	var belt := 5 + tall * 6 / 10
	for u2 in range(-w, w + 1):
		for v2 in range(-w, w + 1):
			if pow(u2 / (w * 0.82), 2.0) + pow(v2 / (w * 0.64), 2.0) <= 1.0:
				h.dot(u2, belt, v2, &"dplaster", 0)
	var top := tall + 5.0
	h.box(-w + 1, tall + 2, -2, w - 1, tall + 4, 2, &"dplaster")            # the shoulders
	h.ball(0.0, top + w * 0.6, 0.0, w * 0.55, w * 0.72, w * 0.55, &"dplaster")
	var f := roundi(w * 0.5)
	if h.wants:                                                # the dark under the hood is a hollow, not two rows of squares
		h._fine().ball(0.0, top + w * 0.55, w * 0.27, w * 0.38, w * 0.48, w * 0.24, &"hollow")
		var rim: Array[Vector3] = []
		for i in 11:
			var a := TAU * i / 10.0
			rim.append(Vector3(sin(a) * w * 0.4, top + w * 0.57 + cos(a) * w * 0.52, w * (0.38 + 0.08 * cos(a))))
		for i2 in 10:
			h.rod(rim[i2], rim[i2 + 1], w * 0.13, &"dplaster")
	for y3: int in range(0) if h.wants else range(roundi(top + w * 0.25), roundi(top + w * 0.95)):       # a hood, and a dark where the face was
		for u3 in range(-maxi(1, w / 4), maxi(1, w / 4) + 1):
			h.dot(u3, y3, f, &"dark")
	var hand := tall - 3
	for s: int in [-w + 1, w - 1]:                                          # both arms held out, sleeves hanging from them
		h.box(s - 1, hand, 1, s + 1, hand + 2, w + 5, &"dplaster")
		h.box(s - 1, hand - 4, 1, s + 1, hand - 1, w, &"dplaster")
	for v4 in range(w + 1, w + 9):                                          # the bowl
		for u4 in range(-w, w + 1):
			var e := pow(u4 / (w + 0.3), 2.0) + pow((v4 - w - 4.5) / 4.3, 2.0)
			if e <= 1.0:
				h.dot(u4, hand + 3, v4, WARM_METAL)
				if e > 0.5:
					h.dot(u4, hand + 4, v4, WARM_METAL)
					h.dot(u4, hand + 5, v4, WARM_METAL)
	if lit:
		h.box(-2, hand + 4, w + 3, 2, hand + 7, w + 6, &"ember")
		h.box(-1, hand + 8, w + 4, 1, hand + 11, w + 5, &"ember")
		h.lamp("bowls", h.at(0.0, hand + (6.5 if h.wants else 13.0), w + 5.0))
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
	h.box(-3, 18, 10, 3, 27, 14, &"bone")
	for i in 14:                                              # the neck goes up and forward
		h.box(-1, 26 + i, 11 + i / 2, 1, 29 + i, 14 + i / 2, &"bone")
	h.box(-3, 37, 18, 3, 43, 23, &"bone")                     # the head, hanging a little
	h.box(-2, 34, 22, 2, 40, 31, &"bone")
	h.box(-3, 40, 22, -3, 41, 23, &"dark")
	h.box(3, 40, 22, 3, 41, 23, &"dark")
	h.box(-3, 43, 18, -2, 46, 19, &"bone")
	h.box(2, 43, 18, 3, 46, 19, &"bone")
	h.box(-7, 15, 8, 7, 16, 9, &"rope")                       # still in harness
	h.box(-7, 16, 8, -7, 29, 9, &"rope")
	h.box(7, 16, 8, 7, 29, 9, &"rope")
	h.box(-7, 30, 8, 7, 30, 9, &"rug")
	h.box(-3, 31, 9, 3, 33, 10, WARM_METAL)
	for s3: int in [-7, 7]:                                   # the traces, back to the pole; the rein, over the back
		h.box(s3, 18, -40, s3, 18, 7, &"rope")
	for s4: int in [-4, 4]:
		for i2 in 44:
			var k := i2 / 43.0
			h.dot(s4, roundi(lerpf(36.0, 31.0, k) - sin(k * PI) * 5.0), roundi(lerpf(28.0, -16.0, k)), &"dtimber")
	h.box(-4, 35, 26, 4, 36, 28, &"dtimber")                  # a bridle, a plume of what was red
	h.box(-1, 44, 20, 1, 51, 21, &"rug")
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
			h.box(s - 2, 11, v - 2, s + 2, 15, v + 2, WARM_METAL)
	for v3: int in [-28, 28]:
		h.box(-18, 12, v3 - 1, 18, 14, v3 + 1, &"dtimber")
	h.box(-16, 15, -40, 16, 17, 40, &"dplank")
	for s2: int in [-16, 16]:                                 # its sides, carved and gilded
		h.box(s2, 18, -40, s2, 27, 40, &"dplank")
		h.box(s2, 28, -40, s2, 28, 40, BRIGHT)
		for v4 in range(-36, 37, 12):
			h.box(s2, 20, v4 - 2, s2, 25, v4 + 2, WARM_METAL)
	for v5 in range(-40, 41, 20):                             # hoops, a rag or two left on them
		for a3 in 60:
			var t3 := PI * a3 / 59.0
			h.box(roundi(cos(t3) * 16.0), 28 + roundi(sin(t3) * 26.0), v5, roundi(cos(t3) * 16.0), 28 + roundi(sin(t3) * 26.0), v5 + 1, &"dtimber")
	for v6 in range(-19, 20):
		for a4 in range(20, 52):
			var t4 := PI * a4 / 59.0
			if VoxelVolume.hash3(a4 / 5, v6 / 4, 3) > 0.3:
				h.dot(roundi(cos(t4) * 15.0), 28 + roundi(sin(t4) * 25.0), v6, &"rug", 1 if absi(v6) % 12 > 2 else 0)
	h.box(-9, 18, -24, 9, 24, 24, &"cstone")                  # the bier the king was carried on, empty
	h.box(-7, 25, -22, 7, 25, 22, &"rug")
	h.box(-2, 26, -16, 2, 27, 16, DARK_METAL)                    # his sword on it, and his crown
	h.box(-5, 26, -14, 5, 27, -12, WARM_METAL)
	for a5 in 24:
		h.dot(roundi(cos(TAU * a5 / 24.0) * 4.0), 26 + (3 if a5 % 4 == 0 else 1), 19 + roundi(sin(TAU * a5 / 24.0) * 3.0), BRIGHT)
	for v7: int in [28, 36]:                                  # what he was to have with him: jars, a chest, shields, a heap of gold
		for u7: int in [-11, 0, 11]:
			h.ball(float(u7), 23.0, float(v7), 3.6, 5.0, 3.6, &"rust")
			h.box(u7 - 1, 28, v7 - 1, u7 + 1, 30, v7 + 1, &"rust")
	h.box(-13, 18, -39, -2, 25, -28, &"dplank")
	h.box(-13, 22, -39, -2, 22, -28, WARM_METAL)
	h.ball(8.0, 17.0, -33.0, 6.5, 7.0, 5.5, BRIGHT)
	for v8: int in [-14, 8]:
		for s5: int in [-1, 1]:
			for y8 in range(-7, 8):
				for w8 in range(-7, 8):
					if y8 * y8 + w8 * w8 <= 50:
						h.dot(s5 * (12 if y8 < 0 else 11), 26 + y8, v8 + w8, WARM_METAL if y8 * y8 + w8 * w8 < 6 or y8 * y8 + w8 * w8 > 36 else &"rug", 1 if y8 * y8 + w8 * w8 >= 6 and y8 * y8 + w8 * w8 <= 36 else -1)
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
		h.box(-1, 22, -12, 1, 22, 12, WARM_METAL)
		h.box(-4, 22, -7, 4, 22, -5, WARM_METAL)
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
			h.dot(0, yy, 0, DARK_METAL)
			h.dot(1 if posmod(yy, 8) < 4 else 0, yy, 0 if posmod(yy, 8) < 4 else 1, DARK_METAL)
	h.box(-9, y0, -9, 9, y0 + 1, 9, DARK_METAL)
	h.box(-9, y0 + 22, -9, 9, y0 + 23, 9, DARK_METAL)
	for u in range(-9, 10, 3):
		for s: int in [-9, 9]:
			h.box(u, y0 + 2, s, u, y0 + 21, s, DARK_METAL)
			h.box(s, y0 + 2, u, s, y0 + 21, u, DARK_METAL)
	h.box(-3, y0 + 2, -3, 3, y0 + 3, 3, WARM_METAL)
	h.box(-1, y0 + 4, -1, 1, y0 + 6, 1, &"ember")
	h.box(0, y0 + 7, 0, 0, y0 + 8, 0, &"ember")
	h.lamp("lamps", h.at(0.0, y0 + 8.0, 0.0))


static func _wheel(h: Hand, r: int) -> void:
	var mid := r + 3
	for a in r * 14:
		var t := TAU * a / float(r * 14)
		for q in range(r - 3, r + 1):
			for v in range(-3, 4):
				h.dot(roundi(cos(t) * q), mid + roundi(sin(t) * q), v, &"dtimber" if absi(v) < 3 else DARK_METAL)
	for k in 8:
		if h.wants:
			h.rod(Vector3(0.0, mid, 0.0), Vector3(cos(TAU * k / 8.0) * (r - 2.0), mid + sin(TAU * k / 8.0) * (r - 2.0), 0.0), 1.5, &"dplank")
		else:
			for q2 in r:
				var p := Vector2(cos(TAU * k / 8.0), sin(TAU * k / 8.0)) * q2
				h.box(roundi(p.x) - 1, mid + roundi(p.y) - 1, -1, roundi(p.x) + 1, mid + roundi(p.y) + 1, 1, &"dplank")
	h.box(-4, mid - 4, -5, 4, mid + 4, 5, WARM_METAL)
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


static func _stair(h: Hand) -> void:
	for s: int in [-20, 20]:
		h.box(s - 1, 0, -15, s + 1, 41, -13, &"dtimber")
		h.box(s - 2, 0, -16, s + 2, 2, -12, &"sashlar")
	h.box(-25, 38, -15, 25, 41, -13, &"dtimber")
	h.box(-3, 34, -17, 3, 44, -11, WARM_METAL)
	for y in range(6, 34):
		h.dot(0 if posmod(y, 6) < 3 else 1, y, -14, &"rope")
	_lantern(h, 14, 33, -11)
	(h.rm.get_or_add("by_hand", []) as Array).append(Rect2i(h.x - 26, h.z - 26, 53, 53))


static func _dead(h: Hand) -> void:
	if h.wants:                                                 # as he fell: on his side, one arm under him, his knees drawn up, his blade beside him
		h.skull(Vector3(-0.5, 2.4, -12.0), Vector2(0.75, -0.5))
		for i in 6:
			h.rod(Vector3(i * 0.2 - 0.6, 1.2, -9.0 + i * 2.4), Vector3((i + 1) * 0.2 - 0.6, 1.2, -6.6 + i * 2.4), 0.6, &"bone")
		for i2 in 5:
			var v2 := -7.6 + i2 * 1.9
			for s: int in [-1, 1]:
				h.rod(Vector3(-0.4, 1.4, v2), Vector3(s * 2.6, 2.6 - absf(i2 - 2.0) * 0.2, v2 + 0.5), 0.36, &"bone")
				h.rod(Vector3(s * 2.6, 2.6 - absf(i2 - 2.0) * 0.2, v2 + 0.5), Vector3(s * 3.0, 0.6, v2 + 1.2), 0.34, &"bone")
		h.ball(0.8, 1.4, 6.0, 3.0, 1.2, 1.6, &"bone")
		for q: Array in [[Vector3(-2.6, 1.6, -8.2), Vector3(-7.4, 0.7, -4.6), Vector3(-6.2, 0.7, 1.0)], [Vector3(2.4, 1.6, -8.0), Vector3(6.6, 0.7, -9.6), Vector3(9.4, 0.7, -5.0)],
				[Vector3(-1.2, 1.2, 6.4), Vector3(4.6, 1.0, 12.4), Vector3(0.6, 0.7, 18.4)], [Vector3(2.2, 1.4, 6.4), Vector3(8.6, 1.4, 9.4), Vector3(7.4, 0.7, 16.8)]]:
			h.rod(q[0], q[1], 0.62, &"bone")
			h.rod(q[1], q[2], 0.5, &"bone")
			h.ball((q[2] as Vector3).x, 0.6, (q[2] as Vector3).z, 0.9, 0.5, 1.3, &"bone")
		h.slab(Vector3(11.0, 0.5, -6.0), Vector3(13.6, 0.5, 6.0), 0.8, 0.25, &"rust")
		h.rod(Vector3(10.0, 0.6, -10.2), Vector3(11.0, 0.6, -6.0), 0.45, &"dtimber")
		h.keep(10, 19)
		return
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


static func _lantern(h: Hand, u: int, y: int, v: int) -> void:
	h.box(u - 2, y, v - 2, u + 2, y, v + 2, DARK_METAL)
	h.box(u - 2, y + 7, v - 2, u + 2, y + 7, v + 2, DARK_METAL)
	h.box(u - 1, y + 8, v - 1, u + 1, y + 8, v + 1, DARK_METAL)
	for a: int in [-2, 2]:
		for c: int in [-2, 2]:
			h.box(u + a, y + 1, v + c, u + a, y + 6, v + c, DARK_METAL)
	h.dot(u, y + 1, v, &"wax")
	h.box(u, y + 2, v, u, y + 4, v, &"ember")


static func _bowl(h: Hand) -> void:
	h.box(-3, 0, -3, 3, 1, 3, &"sashlar")
	h.box(-1, 2, -1, 1, 9, 1, WARM_METAL)
	for y in range(10, 15):
		var r := 3.0 + (y - 10) * 1.1
		for u in range(-8, 9):
			for v in range(-8, 9):
				var d := sqrt(float(u * u + v * v))
				if d <= r and (y < 12 or d > r - 1.6):
					h.dot(u, y, v, WARM_METAL)
				elif d <= r and y < 14:
					h.dot(u, y, v, &"dark")
	h.keep(8, 8)


static func _drip(h: Hand, r: int, high: int) -> void:
	for q: Array in [[0, 0, 1.0, 1.0], [r, 3, 0.55, 0.5], [-r, -2, 0.5, 0.62], [3, -r, 0.45, 0.4], [-4, r + 1, 0.5, 0.3]]:
		var tall := roundi(high * float(q[3]))
		for y in tall:
			var k := float(y) / tall
			var rr := r * float(q[2]) * (0.28 + 0.72 * pow(1.0 - k, 1.6)) * (1.0 + 0.12 * sin(y * 0.9 + int(q[0])))
			for u in range(-r - 2, r + 3):
				for v in range(-r - 2, r + 3):
					var a := atan2(v, u)
					if sqrt(float(u * u + v * v)) <= rr * (1.0 + 0.16 * sin(a * 5.0 + y * 0.15)):
						h.dot(u + int(q[0]), y, v + int(q[1]), &"dplaster", 3 if sin(a * 5.0) > 0.2 else 2)
	for a2 in 160:                                              # the wet round it
		var rad := r * (1.6 + 0.8 * VoxelVolume.hash3(a2, 2, h.x))
		h.dot(roundi(cos(a2 * 0.41) * rad), -1, roundi(sin(a2 * 0.41) * rad), &"dwater")
	h.keep(r * 2 + 2, r * 2 + 2)


static func _stone(h: Hand, tall: int) -> void:
	for y in tall:
		var w := 7 - (1 if y > tall * 0.6 else 0) - (2 if y > tall * 0.88 else 0)
		for u in range(-w, w + 1):
			if y > tall - 5 and VoxelVolume.hash3(u / 2, h.x, h.z) * 6.0 > tall - y:
				continue
			for v in range(-2, 3):
				var g: StringName = &"dmoss" if y < 5 and VoxelVolume.hash3(u, y, v + h.x) > 0.55 else &"drock"
				h.dot(u, y, v, g)
	for i in range(5):                                          # signs: a rider, a wheel, a flame, over and over
		var yy := tall - 8 - i * 5
		if yy > 6:
			h.box(-3, yy, 2, -2 + i % 3, yy, 2, &"dark")
			h.box(-3 + i % 2, yy - 2, 2, -3 + i % 2, yy + 1, 2, &"dark")
			h.box(2, yy - 1, 2, 3, yy - 1, 2, &"dark")
	h.keep(9, 6)


static func _skull(h: Hand, tall: int) -> void:
	h.box(-1, 0, -1, 0, tall, 0, &"dtimber")
	h.box(-4, 0, -4, 3, 2, 3, &"drock")
	h.box(-3, tall, -3, 3, tall + 7, 3, &"bone")
	h.box(-2, tall - 4, 3, 2, tall + 3, 13, &"bone")
	h.box(-3, tall + 3, 3, -3, tall + 5, 4, &"dark")
	h.box(3, tall + 3, 3, 3, tall + 5, 4, &"dark")
	h.box(-1, tall - 3, 13, 1, tall - 1, 13, &"dark")
	h.box(-4, tall - 3, 9, 4, tall - 2, 10, &"dtimber")
	for s: int in [-4, 4]:
		h.box(s, tall - 24 + s if tall < 48 else 33, 9, s, tall - 3, 9, &"rope")       # (over his head where one goes by under it)
		h.box(s / 2, tall + 8, -2, s / 2, tall + 10, -1, &"bone")
	for y9 in range(tall - 14, tall):
		for u9 in range(-3, 3):
			h.dot(u9, y9, -2, &"rug", 1 if u9 > -3 and u9 < 2 else 3)
	h.keep(6, 14)


static func _harness(h: Hand) -> void:
	for s: int in [-24, 24]:
		h.box(s - 1, 0, -5, s + 1, 21, -4, &"dtimber")
		h.box(s - 1, 0, 4, s + 1, 21, 5, &"dtimber")
	h.box(-28, 21, -2, 28, 23, 2, &"dtimber")
	for a in 60:                                                # the collar
		var t := TAU * a / 60.0
		for d in 3:
			h.box(-14 + roundi(cos(t) * (6.0 + d)), 15 + roundi(sin(t) * (8.0 + d)), 3, -14 + roundi(cos(t) * (6.0 + d)), 15 + roundi(sin(t) * (8.0 + d)), 5, &"dtimber")
	h.box(-15, 25, 3, -13, 28, 5, WARM_METAL)
	for u in range(4, 20):                                      # the saddle, thrown over the rail
		for v in range(-7, 8):
			var fall := maxi(0, absi(v) - 2) * 3 / 2               # it lies over the rail and hangs down both sides
			var bow := 3 if (u < 6 or u > 17) and absi(v) < 4 else 0
			h.box(u, 24 - fall, v, u, 25 - fall + bow, v, &"dtimber")
			if absi(v) > 2:
				h.box(u, 22 - fall, v, u, 23 - fall, v, &"rug")
	for u2: int in [-4, -1, 22]:
		for y in range(2 + absi(u2) % 5, 22):
			h.dot(u2 + (1 if posmod(y, 9) > 5 else 0), y, 3, &"rope")
	h.keep(30, 9)


## The riders' sign on their felts.
const HORSE := [
	"............##...", "...........####..", "..........######.", ".........####.##.", "........#####....",
	"#.############...", "##############...", "#.############...", "#.###########....", "..##.....###.....",
	"..#.#....#..#....", ".#..#....#...#...", ".#...#..#....#...", "#....#..#.....#.."]


static func _cloth(h: Hand, y0: int, wide: int, long: int) -> void:
	h.box(-wide - 2, y0 + 1, -1, wide + 2, y0 + 2, 0, &"dtimber")
	for u in range(-wide, wide + 1):
		var end := long - int(VoxelVolume.hash3(u / 2, h.x, h.z) * 11.0)
		for d in end:
			if VoxelVolume.hash3(u / 3, d / 4, h.x + 5) > 0.965:
				continue
			var row := d - 9
			var at := u + 8
			var horse := row >= 0 and row < HORSE.size() and at >= 0 and at < 17 and String(HORSE[row])[at] == "#"
			h.dot(u, y0 - d, 0, &"rug", 3 if horse or absi(u) == wide - 1 else (0 if absi(u) == wide - 2 or d % 30 > 27 else 1))


static func _runner(b: Variant, rm: Dictionary, q: Array) -> void:
	var fy := int(rm.fy)
	var along_x := int(q[3]) - int(q[1]) >= int(q[4]) - int(q[2])
	var lo := Vector2i(int(q[1]), int(q[2])) if along_x else Vector2i(int(q[2]), int(q[1]))
	var hi := Vector2i(int(q[3]), int(q[4])) if along_x else Vector2i(int(q[4]), int(q[3]))
	var mid := (lo.y + hi.y) / 2.0
	for x in range(lo.x, hi.x):                                # x runs along it, z across, whichever way it lies
		for z in range(lo.y, hi.y):
			var side := mini(z - lo.y, hi.y - 1 - z)
			var on := fy - 1                                       # (it lies in a sunk floor as on a level one)
			while on > fy - 12 and bool(b.air(x if along_x else z, on, z if along_x else x)):
				on -= 1
			var worn := absf(z - mid) < 5.0 + 3.0 * VoxelVolume.value_noise(x / 9.0, z / 9.0, 4) and VoxelVolume.value_noise(x / 6.0, z / 5.0, 9) > 0.35
			if worn or VoxelVolume.value_noise(x / 14.0, z / 8.0, 21) > 0.86 or not bool(b.solid(x if along_x else z, on, z if along_x else x)):
				continue
			var diamond := absi(posmod(x, 28) - 14) + absi(roundi(z - mid))
			b.put(x if along_x else z, on, z if along_x else x, &"rug", 0 if side < 2 or diamond in [8, 9] else (3 if side == 3 or diamond < 3 else 1))


static func _inlay(b: Variant, rm: Dictionary, q: Array) -> void:
	var a := Vector2(int(q[1]), int(q[2]))
	var c := Vector2(int(q[3]), int(q[4]))
	var n := int(a.distance_to(c) * 1.5)
	for i in n + 1:
		var p := a.lerp(c, float(i) / n)
		for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
			if b.solid(roundi(p.x) + d.x, int(rm.fy) - 1, roundi(p.y) + d.y):
				b.put(roundi(p.x) + d.x, int(rm.fy) - 1, roundi(p.y) + d.y, WARM_METAL)


static func _crown(h: Hand, y0: int, r: int) -> void:
	for a in r * 8:
		var t := TAU * a / (r * 8.0)
		h.box(roundi(cos(t) * r), y0, roundi(sin(t) * r), roundi(cos(t) * r), y0 + 1, roundi(sin(t) * r), DARK_METAL)
	for k in 12:
		var p := Vector2i(roundi(cos(TAU * k / 12.0) * r), roundi(sin(TAU * k / 12.0) * r))
		h.box(p.x - 1, y0 + 2, p.y - 1, p.x + 1, y0 + 2, p.y + 1, DARK_METAL)
		h.box(p.x, y0 + 3, p.y, p.x, y0 + 4 + k % 4, p.y, &"wax")
		if k % 4 == 0:                                          # three chains up to one ring
			for y in range(y0 + 2, y0 + 30):
				var q := 1.0 - float(y - y0 - 2) / 28.0
				if posmod(y, 3) < 2:
					h.dot(roundi(p.x * q), y, roundi(p.y * q), DARK_METAL)
	var top := y0 + 30
	while top + h.fy < int(h.b.size.y) - 2 and top < y0 + 80 and h.b.air(h.x, h.fy + top, h.z):
		h.dot(0, top, 0, DARK_METAL)
		top += 1


static func _wax(h: Hand) -> void:
	for i in 9:
		var p := Vector2i(roundi(VoxelVolume.hash3(i, 1, h.x) * 12.0) - 6, roundi(VoxelVolume.hash3(i, 2, h.z) * 6.0) - 3)
		h.box(p.x - 1, 0, p.y - 1, p.x + 1, 0, p.y + 1, &"wax")
		h.box(p.x, 1, p.y, p.x, 1 + int(VoxelVolume.hash3(i, 3, h.x) * 4.0), p.y, &"wax")


static func _fallen(h: Hand, tall: int) -> void:
	var w := 6
	for v in tall:                                              # he lies on his face, his feet to the plinth he stood on
		var r := lerpf(float(w), w * 0.7, float(v) / tall)
		h.ball(0.0, r * 0.75, float(v) - tall / 2.0, r, r * 0.75, 0.9, &"dplaster")
	h.box(-9, 0, -tall / 2 - 16, 9, 5, -tall / 2 - 5, &"sashlar")
	h.ball(9.0, 3.5, tall / 2.0 + 6.0, 3.8, 4.2, 3.8, &"dplaster")
	for a in 40:
		h.box(-10 + roundi(cos(TAU * a / 40.0) * 5.0), 0, tall / 2 + 2 + roundi(sin(TAU * a / 40.0) * 5.0), -10 + roundi(cos(TAU * a / 40.0) * 5.0), 2, tall / 2 + 2 + roundi(sin(TAU * a / 40.0) * 5.0), WARM_METAL)
	for i in 14:
		h.dot(roundi(VoxelVolume.hash3(i, 5, h.x) * 26.0) - 13, 0, roundi(VoxelVolume.hash3(i, 6, h.z) * tall) - tall / 2, &"dplaster")
	h.keep(12, tall / 2 + 14)


static func _blown(h: Hand) -> void:
	for i in 7:
		var u := i * 5 - 15 + int(VoxelVolume.hash3(i, h.x, 1) * 3.0)
		var tall := 3 + int(VoxelVolume.hash3(i, h.z, 2) * 5.0)
		for y in tall:
			h.dot(u, y, y / 3, &"wax")
		for v in range(1, 5 + tall / 2):                         # what ran, all to one side
			h.dot(u, 0, v, &"wax")
	h.keep(17, 5)


static func _drift(h: Hand, long: int) -> void:
	for u in range(-long / 2, long / 2 + 1):
		var k := 1.0 - pow(absf(u * 2.0 / long), 2.0)
		for v in range(-16, 6):
			var up := (v + 16) / 16.0 if v <= 0 else 1.0 - v / 6.0
			var tall := roundi(6.0 * k * up + VoxelVolume.value_noise((u + h.x) / 7.0, (v + h.z) / 5.0, 3) - 0.5)
			for y in tall:
				h.dot(u, y, v, &"silt")


static func _ragged(h: Hand, y0: int, long: int) -> void:
	h.box(-11, y0 + 1, -1, 11, y0 + 2, 0, &"dtimber")
	for s in 5:
		var u0 := s * 5 - 11
		var tall := long - int(VoxelVolume.hash3(s, h.x, h.z) * long * 0.5)
		for d in tall:
			var lean := roundi(pow(float(d) / long, 1.6) * long * 0.55)          # the lower it hangs the further the wind has it
			for u in range(0, 4 if d < tall - 4 else 2):
				h.dot(u0 + u + lean, y0 - d, 0 + d / 14, &"rug", 1 if u in [1, 2] else 0)


static func _straw(h: Hand) -> void:
	for u in range(-17, 18):
		for v in range(-9, 10):
			var tall := roundi(4.0 * (1.0 - maxf(absf(u) / 18.0, absf(v) / 10.0)) + VoxelVolume.hash3(u, v, h.x) * 1.6)
			for y in tall:
				h.dot(u, y, v, &"straw")
	h.box(10, 3, -5, 15, 6, 5, &"dtimber")
	h.box(11, 7, -3, 14, 7, 3, &"dcloth")
	h.keep(18, 10)


static func _pipe(h: Hand, y0: int, long: int) -> void:
	for u in range(-long / 2, long / 2 + 1):
		var r := 5 if posmod(u, 24) < 4 else 3                 # a collar at every joint
		for y in range(-r, r + 1):
			for v in range(-r, r + 1):
				if y * y + v * v <= r * r + 2:
					h.dot(u, y0 + y, 4 + v, &"rust" if r == 5 or VoxelVolume.hash3(u / 5, y, v + h.z) > 0.82 else DARK_METAL)
	for y2 in range(0, y0 - 3):                                  # what has run out of it for years
		if VoxelVolume.hash3(y2 / 3, h.x, 5) > 0.3:
			h.dot(long / 4, y2, 0, &"dmoss")


static func _table(h: Hand, long: int, high: int, deep: int) -> void:
	var a := long / 2
	var b := deep / 2
	h.box(-a, high - 2, -b, a, high - 1, b, &"dplank")
	for v in range(-b + 4, b, 5):                                # its boards
		for u in range(-a, a + 1):
			h.dot(u, high - 1, v, &"dtimber")
	for u2: int in [-a + 3, a - 4]:                              # trestles, and the bar between them
		for s: int in [-1, 1]:
			for y in range(0, high - 2):
				var v2 := roundi(lerpf(b - 1.0, b * 0.45, float(y) / high)) * s
				h.box(u2, y, v2, u2 + 1, y, v2, &"dtimber")
		h.box(u2, high - 4, -b / 2, u2 + 1, high - 3, b / 2, &"dtimber")
	h.box(-a + 4, high / 2, 0, a - 4, high / 2, 0, &"dtimber")
	h.keep(a, b)


static func _crates(h: Hand, n: int) -> void:
	for i in n:
		var u := -9 if i == 0 else 9
		var y0 := 0
		if i == 2:
			u = -2
			y0 = 15
		h.box(u - 7, y0, -7, u + 7, y0 + 14, 7, &"dplank")
		for gap: int in [4, 10]:                                 # three boards a side, and dark between them
			for q in range(-6, 7):
				for f: int in [-7, 7]:
					h.dot(u + q, y0 + gap, f, &"dark")
					h.dot(u + f, y0 + gap, q, &"dark")
				h.dot(u - 7 + gap, y0 + 14, q, &"dark")
		for e: int in [-7, 7]:
			for y in [y0, y0 + 14]:
				h.box(u - 7, y, e, u + 7, y, e, &"dtimber")
				h.box(u + e, y, -7, u + e, y, 7, &"dtimber")
			for e2: int in [-7, 7]:
				h.box(u + e, y0, e2, u + e, y0 + 14, e2, &"dtimber")
	h.keep(18, 9)


static func _berth(h: Hand) -> void:
	h.box(-15, 5, -8, 15, 6, 8, &"dplank")
	for u: int in [-15, 15]:
		for v: int in [-8, 8]:
			h.box(u, 0, v, u, 9, v, &"dtimber")
	h.box(-14, 7, -7, 8, 8, 7, &"dcloth")
	h.box(10, 7, -5, 14, 9, 5, &"linen")
	h.keep(17, 10)


static func _boat(h: Hand, long: int) -> void:
	var half := long / 2
	for u: int in [-half / 2, half / 2]:
		h.box(u - 3, 0, -8, u + 3, 5, 8, &"dtimber")
	for u2 in range(-half, half + 1):
		var k := 1.0 - pow(absf(float(u2)) / half, 2.4)
		var wide := maxf(1.0, 12.0 * k)
		var rise := roundi(5.0 * (1.0 - k))
		for y in range(0, 13):
			var w := roundi(wide * sqrt((y + 1.0) / 13.0))
			for v: int in ([-w, w] if y > 1 else range(-w, w + 1)):
				if v > 0 and u2 in range(6, 15) and y in range(3, 9):
					continue                                      # where the rock came in
				h.dot(u2, 6 + rise + y, v, &"dtimber" if y == 12 or posmod(y, 4) == 0 else &"dplank")
	for u3: int in [-half / 3, half / 4]:
		h.box(u3 - 1, 15, -9, u3 + 1, 16, 9, &"dplank")
	h.keep(half + 2, 14)


static func _prop(h: Hand, tall: int) -> void:
	for u: int in [-13, 13]:
		h.box(u - 2, 0, -2, u + 2, tall - 1, 2, &"dtimber")
		h.box(u - 4, 0, -4, u + 4, 1, 4, &"dplank")
		h.dot(u, tall / 2, 3, &"dark")
	h.box(-19, tall, -3, 19, tall + 5, 3, &"dtimber")
	h.box(-15, tall - 3, -2, -11, tall - 1, 2, &"dplank")
	for y in range(tall + 6, tall + 60):                          # packed up to the roof, as far as there is air
		var free := false
		for u2 in range(-9, 10, 6):
			if not bool(h.b.solid(h.x + h.out.y * u2, h.fy + y, h.z - h.out.x * u2)):
				h.box(u2 - 2, y, -2, u2 + 2, y, 2, &"dplank" if y % 5 else &"dtimber")
				free = true
		if not free:
			break
	(h.rm.props as Array).append(Rect2i(h.x - 4 - absi(h.out.y) * 13, h.z - 4 - absi(h.out.x) * 13, 9 + absi(h.out.y) * 26, 9 + absi(h.out.x) * 26))
	(h.rm.get_or_add("by_hand", []) as Array).append(Rect2i(h.x - 20, h.z - 20, 41, 41))


static func _coil(h: Hand) -> void:
	for y in 4:
		for a in 44:
			var r := 6.0 - (y % 2) * 0.8
			h.dot(roundi(cos(TAU * a / 44.0) * r), y, roundi(sin(TAU * a / 44.0) * r), &"rope")
			h.dot(roundi(cos(TAU * a / 44.0) * (r - 1.0)), y, roundi(sin(TAU * a / 44.0) * (r - 1.0)), &"rope", 0)
	h.keep(7, 7)
