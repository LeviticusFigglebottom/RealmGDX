extends PeopleWalls
## The house where a people decides, known from outside as such (docs/prod/settle/FORMS.md, table 2), one a people:
##   council_hearthfolk   the moot hall: a thatched hall over an open undercroft of arches, a bell tower at its corner without a
##                        clock, a stone stair to the landing where verdicts are read, a smoke louvre on the ridge
##   council_steppe       the khan's pavilion: felt and cloth slung from three tall masts to a smoke crown, eight hide seats
##                        before it, horse-tail standards in two rows at the way in
## Both hold the same floor, for the council and for the court: the head at the far end (z -) on a step, a fire in the middle, the
## way in from z +. meta["places"] = {"council": [...], "court": [...]}, each place {name, pos, yaw, sit}: metres from the middle of
## the lot at the ground line, as VoxelCraft.finish_structure gives the door; pos.y is what the feet stand on; sit is &"sit" (on a
## seat 7 voxels high), &"sit_ground" or &"". The rail of the court is not built: its four ends are places.

const PIECES := {&"council_hearthfolk": Vector3i(210, 256, 224), &"council_steppe": Vector3i(232, 176, 258)}
const RING := 40.0                      # the elders' seats from the middle, voxels
const ELDERS: Array[float] = [42.0, 85.0, 128.0]
const DAIS := 5                         # the head's step
const SIDE_Z := 16                      # the side way out, from the middle of the floor
const S := 0.0625

var fz := 0                             # the middle of the floor; across it is cx
var fl := 0                             # what one stands on there
var places := {}


static func has(t: StringName) -> bool:
	return PIECES.has(t)


static func raise(t: StringName, seed_v: int, ctx: Dictionary) -> Dictionary:
	var f := (load("res://world/structures/people_halls.gd") as GDScript).new() as PeopleWalls
	var out := CultureForms.grow_form(f, t, PIECES[t], seed_v, ctx)
	out["meta"]["places"] = f.get("places")
	return out


# ------------------------------------------------------------------ the floor

func _place(who: String, x: float, z: float, up: int, toward: Vector2, sit: StringName) -> Dictionary:
	return {"name": who, "pos": Vector3((float(cx) + 0.5 - float(w) * 0.5) * S + x, float(fl + up) * S, (float(fz) + 0.5 - float(d) * 0.5) * S + z),
		"yaw": atan2(toward.x - x, toward.y - z), "sit": sit}


## Who has which place. `sit` how this people sits, `lift` what an elder's seat is over the floor, `side_x` where the side way opens.
func _give_places(sit: StringName, lift: int, side_x: float) -> void:
	var c: Array = [_place("head", 0.0, -2.5, DAIS + lift, Vector2.ZERO, sit)]
	var n := 0
	for a: float in ELDERS:
		for s: int in [-1, 1]:
			n += 1
			c.append(_place("elder_%d" % n, s * sin(deg_to_rad(a)) * 2.5, -cos(deg_to_rad(a)) * 2.5, lift, Vector2.ZERO, sit))
	n = 0
	for h2: Vector2 in [Vector2(62.0, 3.7), Vector2(91.0, 3.7), Vector2(120.5, 3.85), Vector2(150.0, 3.85)]:
		for s2: int in [-1, 1]:
			n += 1
			c.append(_place("hearer_%d" % n, s2 * sin(deg_to_rad(h2.x)) * h2.y, -cos(deg_to_rad(h2.x)) * h2.y, 0, Vector2.ZERO, &""))
	c.append(_place("player_listen", 0.0, 3.4, 0, Vector2.ZERO, &""))
	c.append(_place("player_step_in", 0.0, 1.0, 0, Vector2(0.0, -2.5), &""))
	c.append(_place("fire", 0.0, 0.0, 0, Vector2(0.0, 1.0), &""))
	# the court on the same floor: the accused before the fire, the elders' seats empty
	var t: Array = [_place("judge", 0.0, -2.5, DAIS + lift, Vector2.ZERO, sit), _place("clerk", -1.5, -3.15, 0, Vector2(0.0, 0.0), &""),
		_place("accused", 0.0, 1.2, 0, Vector2(0.0, -2.5), &""), _place("guard_1", -0.95, 1.75, 0, Vector2(-0.95, -2.5), &""), _place("guard_2", 0.95, 1.75, 0, Vector2(0.95, -2.5), &""),
		_place("witness", -1.6, -0.75, 0, Vector2(0.0, -0.75), &""), _place("wronged", 1.6, -0.75, 0, Vector2(0.0, -0.75), &"")]
	for i in 8:
		var s3 := -1 if i % 2 == 0 else 1
		var k := i / 2
		t.append(_place("hearer_%d" % (i + 1), s3 * (1.35 + 0.85 * float(k % 3) + 0.35 * float(k / 3)), 3.05 + 0.85 * float(k / 3) + 0.12 * float(k % 2), 0, Vector2(0.0, -1.2), &""))
	var ends: Array[float] = [-3.5, -1.0, 1.0, 3.5]
	for r in 4:
		t.append(_place("rail_%d" % (r + 1), ends[r], 2.5, 0, Vector2(ends[r], -2.5), &""))
	t.append(_place("player_listen", 0.0, 3.2, 0, Vector2(0.0, -2.5), &""))
	t.append(_place("player_step_in", 0.0, 2.0, 0, Vector2(0.0, -2.5), &""))
	t.append(_place("fire", 0.0, 0.0, 0, Vector2(0.0, 1.0), &""))
	t.append(_place("side_way", side_x, float(SIDE_Z) * S, 0, Vector2(side_x - 1.0, float(SIDE_Z) * S), &""))
	places = {"council": c, "court": t}


# ------------------------------------------------------------------ strokes

## A block of one shade from the middle of the floor out: x and z from there, y over the ground, the ends in either order.
func bl(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, g: StringName, i := 0) -> void:
	if maxi(y0, y1) < -Y0 or mini(x0, x1) + cx >= w or maxi(x0, x1) + cx < 0 or mini(z0, z1) + fz >= d or maxi(z0, z1) + fz < 0:
		return
	mass(cx + mini(x0, x1), mini(y0, y1), fz + mini(z0, z1), cx + maxi(x0, x1), maxi(y0, y1), fz + maxi(z0, z1), g, i)


func cut(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	clear(cx + x0, y0, fz + z0, cx + x1, y1, fz + z1)


func has_at(x: int, y: int, z: int) -> bool:
	return filled(cx + x, y, fz + z)


func chance(a: int, b: int, c: int) -> float:
	return VoxelVolume.hash3(a, b, c + sd % 17)


## A round limb of one shade, r0 thick at `a` and r1 at `b`.
func limb(a: Vector3, b: Vector3, r0: float, r1: float, g: StringName, i := 0) -> void:
	var n := int(ceil(a.distance_to(b))) + 1
	for k in n + 1:
		var p := a.lerp(b, float(k) / float(n))
		var r := lerpf(r0, r1, float(k) / float(n)) + 0.3
		for y in range(int(round(p.y - r)), int(round(p.y + r)) + 1):
			for z in range(int(round(p.z - r)), int(round(p.z + r)) + 1):
				var q := r * r - (float(y) - p.y) * (float(y) - p.y) - (float(z) - p.z) * (float(z) - p.z)
				if q >= 0.0:
					bl(int(round(p.x - sqrt(q))), y, z, int(round(p.x + sqrt(q))), y, z, g, i)


## A part of the ring round the floor's middle, at angle `a` from the head's side, `s` to its left or right.
func arc(a: float, s: int, half: float, r0: float, r1: float, y0: int, y1: int, g: StringName, i: int, ragged := 0.0) -> void:
	for z in range(-50, 51):
		for x in range(-50, 51):
			var r := Vector2(x, z).length()
			var off := absf(rad_to_deg(angle_difference(atan2(float(x), float(-z)), deg_to_rad(a) * float(s))))
			var torn := chance(x / 3, z / 3, 31) * ragged
			if r >= r0 + torn and r <= r1 - torn and off <= half - torn:
				bl(x, y0, z, x, y1, z, g, i)


func disc(x: int, z: int, r: float, y0: int, y1: int, g: StringName, i := 0) -> void:
	for dz in range(-int(r) - 1, int(r) + 2):
		var q := r * r - float(dz * dz)
		if q >= 0.0:
			bl(x - int(sqrt(q)), y0, z + dz, x + int(sqrt(q)), y1, z + dz, g, i)


## The fire: a ring of stones, embers, three logs laid to it. A metre across, no higher than a shin.
func _fire(y: int) -> void:
	disc(0, 0, 5.4, y, y, &"ember", 1)
	for k in 11:
		var a := TAU * float(k) / 11.0
		var p := Vector2(cos(a), sin(a)) * 6.4
		bl(int(round(p.x)) - 1, y, int(round(p.y)) - 1, int(round(p.x)) + 1, y + 1 + k % 2, int(round(p.y)) + 1, &"cobble", int(chance(k, 1, 2) * 4.0))
	disc(0, 0, 2.6, y + 1, y + 1, &"ember", 0)
	limb(Vector3(-4, y + 1, -2), Vector3(3, y + 3, 1), 0.7, 0.7, &"char")
	limb(Vector3(3, y + 1, -4), Vector3(-1, y + 3, 2), 0.7, 0.7, &"char", 1)
	limb(Vector3(2, y + 1, 4), Vector3(0, y + 3, -1), 0.7, 0.7, &"char", 1)


## Field stone laid along x (face at z `v`) or along z (face at x `v`), its faces out to the side `out`.
func rubble(along_x: bool, u0: int, u1: int, v: int, out: int, y0: int, y1: int, key: int) -> void:
	var y := y0
	var row := 0
	while y <= y1:
		var hgt := 5 + int(chance(row, key, 3) * 4.0)
		var u := u0 - int(chance(row, key, 7) * 10.0)
		while u <= u1:
			var long := 8 + int(chance(row, u + 300, key) * 10.0)
			var a := maxi(u, u0)
			var b := mini(u + long - 2, u1)
			var e := v + out * (1 if chance(row, u + 300, key + 9) > 0.7 else 0)
			var i := int(chance(row, u + 300, key + 4) * 97.0)
			if b >= a:
				if along_x:
					bl(a, y, v, b, mini(y + hgt - 2, y1), e, &"found", i)
				else:
					bl(v, y, a, e, mini(y + hgt - 2, y1), b, &"found", i)
			u += long
		y += hgt
		row += 1


## Cloth hung flat with a border and a sign on it: across x at z `v`.
func hanging(x: int, y0: int, y1: int, v: int, half: int, g: int, edge: int) -> void:
	bl(x - half, y0, v, x + half, y1, v, &"rug", edge)
	bl(x - half + 2, y0 + 2, v, x + half - 2, y1 - 2, v, &"rug", g)
	for k in range(-half, half + 1, 3):
		bl(x + k, y0 - 2, v, x + k, y0 - 1, v, &"rug", edge)


func barrel(x: int, y: int, z: int, i: int) -> void:
	disc(x, z, 5.0, y, y + 13, &"oak", i)
	disc(x, z, 5.8, y + 3, y + 10, &"wood", i)
	for q: int in [2, 11]:
		disc(x, z, 6.0, y + q, y + q, &"iron")


func chest(x: int, y: int, z: int, hx: int, hz: int) -> void:
	bl(x - hx, y, z - hz, x + hx, y + 8, z + hz, &"oak", 0)
	bl(x - hx, y + 9, z - hz + 1, x + hx, y + 10, z + hz - 1, &"oak", 1)
	for s: int in [-1, 1]:
		bl(x + s * (hx - 2), y, z - hz, x + s * (hx - 2), y + 10, z + hz, &"iron", 0)


# ------------------------------------------------------------------ hearthfolk: the moot hall

const WALL_IN := 73                     # the hall's walls, from the middle of its floor
const WALL_OUT := 77
const PLATE := 92                       # their head
const RIDGE := 178
const BAYS: Array[int] = [-76, -52, -28, 4, 28, 52, 76]

func _council_hearthfolk() -> void:
	fz = 91
	fl = 44
	_undercroft()
	_hall_floor()
	_hall_walls()
	_thatch()
	_hall_frame()
	_louvre()
	_bell_tower()
	_front_stair()
	_side_stair()
	_hall_things()
	_fire(fl)
	doorway(cx, fl, fz + WALL_IN - 2, fz + WALL_OUT + 1, 26, 40, &"doak", true)
	bl(-13, fl - 2, WALL_IN - 3, 13, fl - 1, WALL_OUT + 2, &"stone", 2)         # the sill, hollowed by feet
	bl(-6, fl - 1, WALL_IN - 3, 6, fl - 1, WALL_OUT + 2, &"stone", 0)
	_give_places(&"sit", 0, -4.7)


## The foot: walls of field stone opened by three arches a side; under the hall oak posts, a pier under the fire, a market's leavings.
func _undercroft() -> void:
	bl(-77, -8, -77, 77, -2, 77, &"dirt", 1)
	for z in range(-77, 78, 11):
		for x in range(-77, 78, 11):
			bl(x, -1, z, mini(x + 10, 77), -1, mini(z + 10, 77), &"cobble", int(chance(x, z, 41) * 4.0))
	for s: int in [-1, 1]:
		bl(-77, -8, s * 67, 77, 36, s * 76, &"found", 1)
		bl(s * 67, -8, -77, s * 76, 36, 77, &"found", 1)
		rubble(true, -78, 78, s * 77, s, -8, 36, 50 + s)
		rubble(false, -78, 78, s * 77, s, -8, 36, 60 + s)
		rubble(true, -66, 66, s * 66, -s, -1, 36, 70 + s)
		rubble(false, -66, 66, s * 66, -s, -1, 36, 80 + s)
	for mid: int in [-46, 0, 46]:                                       # the arches, a ring of long stones round each
		for u in range(-22, 23):
			for y in range(0, 38):
				var q := Vector2(u, maxi(y - 15, 0)).length()
				if q > 21.5 or absi(u) > 21:
					continue
				for s2: int in [-1, 1]:
					if q <= 17.0:
						cut(mid + u, y, 65 if s2 > 0 else -79, mid + u, y, 79 if s2 > 0 else -65)
						cut(65 if s2 > 0 else -79, y, mid + u, 79 if s2 > 0 else -65, y, mid + u)
					else:
						var stone_i := int(rad_to_deg(atan2(float(maxi(y - 15, 0)), float(u))) / 15.0) if y > 15 else y / 6
						bl(mid + u, y, s2 * 66, mid + u, y, s2 * 78, &"ashlar", stone_i % 3)
						bl(s2 * 66, y, mid + u, s2 * 78, y, mid + u, &"ashlar", stone_i % 3)
	bl(-11, -8, -11, 11, 37, 11, &"found", 0)                            # what carries the fire
	for s3: int in [-1, 1]:
		rubble(true, -12, 12, s3 * 12, s3, -1, 37, 90 + s3)
		rubble(false, -12, 12, s3 * 12, s3, -1, 37, 95 + s3)
	for px: int in [-36, 36]:
		for pz: int in [-36, 36]:
			bl(px - 5, -2, pz - 5, px + 5, 2, pz + 5, &"stone", px + pz)
			bl(px - 3, 3, pz - 3, px + 3, 36, pz + 3, &"oak", 0)
			for s4: int in [-1, 1]:
				limb(Vector3(px, 23, pz), Vector3(px + s4 * 13, 35, pz), 1.6, 1.6, &"oak", 1)
				limb(Vector3(px, 23, pz), Vector3(px, 35, pz + s4 * 13), 1.6, 1.6, &"oak", 1)
	for k: int in [0, 1, 2, 3]:
		barrel(-56 + (k % 2) * 13, 0, -56 + (k / 2) * 13, k)
	barrel(-56, 14, -56, 2)
	for q2 in 5:                                                          # sacks against the back
		bl(20 + q2 * 9, 0, -62, 27 + q2 * 9, 9 + q2 % 2, -53, &"canvas", q2)
	bl(24, 10, -61, 32, 17, -54, &"canvas", 1)
	bl(38, 10, -61, 46, 17, -54, &"canvas", 2)
	bl(46, 11, 20, 62, 12, 56, &"plank", 0)                               # a stall's board on its trestles, a scale's baskets on it
	for z2: int in [24, 52]:
		bl(48, 0, z2, 49, 10, z2 + 1, &"oak", 0)
		bl(59, 0, z2, 60, 10, z2 + 1, &"oak", 0)
		disc(54, z2 + (4 if z2 < 40 else -6), 4.5, 13, 16, &"straw", 1)
		disc(54, z2 + (4 if z2 < 40 else -6), 3.4, 16, 17, &"autumn" if z2 < 40 else &"leaf", 1)


func _hall_floor() -> void:
	bl(-76, 37, -76, 76, 41, 76, &"doak", 0)                              # joists end on end, the boards on them
	for x in range(-76, 76, 7):
		var z := -76 - int(chance(x, 5, 1) * 30.0)
		while z < 76:
			var long := 44 + int(chance(x, z + 200, 2) * 24.0)
			var i := int(chance(x, z + 200, 3) * 3.0)
			bl(x, 42, maxi(z, -76), mini(x + 6, 76), fl - 1, mini(z + long - 1, 76), &"plank", i)
			z += long
	for z2 in range(-46, 73):                                             # trodden pale from the door to the fire and round it
		for x2 in range(-46, 47):
			var r := Vector2(x2, z2).length()
			var line := absf(float(x2)) < 8.0 + chance(x2 / 5, z2 / 7, 5) * 4.0 and z2 > 0
			if line or (r < 30.0 + chance(x2 / 6, z2 / 6, 6) * 3.0):
				if posmod(x2 + 76, 7) != 6:
					bl(x2, fl - 1, z2, x2, fl - 1, z2, &"freshoak", posmod((x2 + 76) / 7, 2))
			elif r >= 45.0 and r <= 46.0:
				bl(x2, fl - 1, z2, x2, fl - 1, z2, &"doak", 0)
	disc(0, 0, 11.5, fl - 6, fl - 1, &"stone", 2)                         # the hearth's flag


func _light(x: int, y: int, z: int, half: int, hgt: int, axis: int, box_too: bool) -> void:
	# leaded panes between oak, shutters laid back on the wall, a box of flowers under it. axis 0: in a wall along x
	var s := signi(z) if axis == 0 else signi(x)
	for u in range(-half - 1, half + 2):
		for v in range(-1, hgt + 1):
			var edge := absi(u) > half or v < 0 or v >= hgt
			var bar := u == 0 or v == hgt * 2 / 3
			var g: StringName = &"doak" if edge or bar else &"pane"
			var i := 0 if edge or bar else posmod((u + 40) / 4 + v / 5, 2)
			for k in range(-4, 3 if edge else (1 if bar else 0)):
				if not edge and not bar and k < -1:
					cut(x + (u if axis == 0 else s * k), y + v, z + (s * k if axis == 0 else u), x + (u if axis == 0 else s * k), y + v, z + (s * k if axis == 0 else u))
				elif axis == 0:
					bl(x + u, y + v, z + s * k, x + u, y + v, z + s * k, g, i)
				else:
					bl(x + s * k, y + v, z + u, x + s * k, y + v, z + u, g, i)
	if not box_too:
		return
	for e: int in [-1, 1]:
		var a := e * (half + 2)
		var b := e * (half + 7)
		for q: Vector3i in [Vector3i(0, hgt - 1, 0), Vector3i(3, 4, 1), Vector3i(hgt - 5, hgt - 4, 1)]:
			var o := 2 + q.z
			var gg: StringName = &"dpaint" if q.z == 0 else &"iron"
			if axis == 0:
				bl(x + a, y + q.x, z + s * o, x + b, y + q.y, z + s * o, gg, 0)
			else:
				bl(x + s * o, y + q.x, z + a, x + s * o, y + q.y, z + b, gg, 0)
	for u2 in range(-half - 1, half + 2):
		var tall := 1 + int(chance(u2, x + y, z + 40) * 3.0)
		for dep in range(2, 7):
			var fx2 := x + (u2 if axis == 0 else s * dep)
			var fz2 := z + (s * dep if axis == 0 else u2)
			bl(fx2, y - 6, fz2, fx2, y - 3, fz2, &"oak", 1)
			if dep > 2 and dep < 6:
				bl(fx2, y - 2, fz2, fx2, y - 2, fz2, &"leaf", 0)
				if dep % 2 == 1 and posmod(u2 + dep, 2) == 0:
					bl(fx2, y - 1, fz2, fx2, y - 2 + tall, fz2, &"leaf", 1)
					bl(fx2, y - 1 + tall, fz2, fx2, y - 1 + tall, fz2, &"flower", int(chance(u2 / 4, x, z + 44) * 4.0))


func _hall_walls() -> void:
	for s: int in [-1, 1]:
		bl(-WALL_OUT + 2, fl - 2, s * WALL_IN, WALL_OUT - 2, PLATE, s * (WALL_IN + 2), &"plast", 0)
		bl(s * WALL_IN, fl - 2, -WALL_OUT + 2, s * (WALL_IN + 2), PLATE, WALL_OUT - 2, &"plast", 0)
		for y: Vector3i in [Vector3i(fl - 7, fl, 0), Vector3i(fl + 13, fl + 15, 1), Vector3i(PLATE - 4, PLATE, 0)]:      # sill, rail, plate
			var o := 2 if y.x == fl - 7 else 0
			var skin := WALL_OUT - 1 if y.x == fl - 7 else WALL_IN - (0 if y.x == fl + 13 else 1)
			bl(-WALL_OUT - o, y.x, s * skin, WALL_OUT + o, y.y, s * (WALL_OUT + o), &"doak", y.z)
			bl(s * skin, y.x, -WALL_OUT - o, s * (WALL_OUT + o), y.y, WALL_OUT + o, &"doak", y.z)
		for z: int in BAYS:
			bl(s * (WALL_IN - 1), fl, z - 2, s * WALL_OUT, PLATE, z + 2, &"doak", 0)
		for x: int in [-76, -46, -18, 18, 46, 76]:
			bl(x - 2, fl, s * (WALL_IN - 1), x + 2, PLATE, s * WALL_OUT, &"doak", 0)
		for b in BAYS.size() - 1:                                         # curved braces in the panels under the rail and over it
			for k in 11:
				var bow := int(3.0 * sin(float(k) / 10.0 * PI))
				bl(s * (WALL_IN + 3), fl + 1 + k, BAYS[b] + 2 + k + bow, s * WALL_OUT, fl + 3 + k, BAYS[b] + 4 + k + bow, &"doak", 1)
				bl(s * (WALL_IN + 3), fl + 1 + k, BAYS[b + 1] - 2 - k - bow, s * WALL_OUT, fl + 3 + k, BAYS[b + 1] - 4 - k - bow, &"doak", 1)
	for z2: int in [-40, -12, 16, 40]:
		_light(WALL_IN + 3, fl + 18, z2, 7, 20, 1, true)
		if z2 != 16:
			_light(-WALL_IN - 3, fl + 18, z2, 7, 20, 1, z2 != 40)
	for x2: int in [-32, 32]:
		_light(x2, fl + 18, WALL_IN + 3, 7, 20, 0, x2 > 0)
		_light(x2, fl + 18, -WALL_IN - 3, 7, 20, 0, true)
	_light(61, fl + 18, WALL_IN + 3, 6, 20, 0, false)
	# the side door: planks painted green, folded back outside
	cut(-WALL_OUT - 2, fl, SIDE_Z - 10, -WALL_IN + 1, fl + 33, SIDE_Z + 10)
	bl(-WALL_OUT - 1, fl + 34, SIDE_Z - 12, -WALL_IN + 1, fl + 36, SIDE_Z + 12, &"doak", 1)
	for e: int in [-1, 1]:
		bl(-WALL_OUT - 1, fl, SIDE_Z + e * 11, -WALL_IN + 1, fl + 36, SIDE_Z + e * 12, &"doak", 1)
	bl(-WALL_OUT - 2, fl - 2, SIDE_Z - 10, -WALL_IN + 1, fl - 1, SIDE_Z + 10, &"plank", 2)


## The roof's upper side over (x, z) from the middle: steep, flicked out at the eaves, half hipped at both ends, sagged with age.
func _roof(x: int, z: int) -> int:
	var ax := float(absi(x))
	var main := float(RIDGE) - ax + maxf(ax - 66.0, 0.0) * 0.35 - 2.4 * (1.0 - pow(float(z) / 87.0, 2.0)) * (1.0 - ax / 110.0)
	var hip := 145.0 + 1.35 * float(87 - absi(z))
	return int(round(minf(main, hip)))


func _thatch() -> void:
	for z in range(-87, 88):
		for x in range(-88, 89):
			var top := _roof(x, z)
			var hip := 145.0 + 1.35 * float(87 - absi(z)) < float(RIDGE - absi(x)) - 1.0
			var down := 87 - absi(z) if hip else 88 - absi(x)
			var u := x if hip else z
			var row := down / 8
			var cell := int(floor(float(u + row * 5) / 9.0))
			var c := chance(cell, row, 21 + signi(z if hip else x))
			var g: StringName = &"thatch"
			var i := int(c * 4.0)
			if row <= 3 and chance(cell / 2, row / 2, 25 + signi(x)) > 0.76 and c > 0.3:
				g = &"moss"                                                 # soft and green where the wet runs
				i = int(c * 3.0)
			elif not hip and x > 0 and z > -52 and z < -24 and row >= 3 and row <= 7:
				g = &"freshthatch"                                           # mended after a fire
				i = 1 + int(c * 3.0)
			var lip := 1 if posmod(down, 8) < 3 else 0
			var thick := 9 if down > 3 else 6 + down
			bl(x, top - thick + 2, z, x, top + lip, z, g, i)
			bl(x, top - thick, z, x, top - thick + 1, z, &"soot", 1)
	for z2 in range(-62, 63):                                             # the ridge, sewn down with split hazel
		for x2 in range(-13, 14):
			var edge := 10 + absi(posmod(z2, 12) - 6) / 2
			if absi(x2) > edge:
				continue
			var y := _roof(x2, z2) + 2
			var sewn := absi(x2) == 7 or posmod(z2 + absi(x2), 12) == 0
			bl(x2, y - 2, z2, x2, y + (1 if sewn else 0), z2, &"ligger" if sewn else &"ridge", 0 if sewn else posmod(int(floor(float(z2) / 14.0)), 2))


## Gables, trusses, purlins and rafters.
func _hall_frame() -> void:
	for s: int in [-1, 1]:
		for x in range(-73, 74):
			var up := _roof(x, s * 75) - 8
			if up > PLATE:
				bl(x, PLATE, s * WALL_IN, x, up, s * (WALL_IN + 2), &"plast", 0)
				bl(x, up - 3, s * WALL_IN, x, up, s * WALL_OUT, &"doak", 1)
				for y: int in [PLATE + 32, PLATE + 58]:
					if up > y + 2:
						bl(x, y, s * WALL_IN, x, y + 2, s * WALL_OUT, &"doak", 0)
		for px: int in [-58, -40, -25, 25, 40, 58]:
			bl(px - 1, PLATE, s * WALL_IN, px + 1, _roof(px, s * 75) - 8, s * WALL_OUT, &"doak", 0)
		bl(-1, PLATE + 32, s * WALL_IN, 1, _roof(0, s * 75) - 8, s * WALL_OUT, &"doak", 0)
		for q: int in [-1, 1]:
			for k in 24:
				var bow := int(4.0 * sin(float(k) / 23.0 * PI))
				bl(q * (2 + k), PLATE + 57 - k - bow, s * (WALL_IN + 3), q * (4 + k), PLATE + 59 - k - bow, s * WALL_OUT, &"doak", 1)
				if k < 14:
					bl(q * (57 - k), PLATE + 1 + k, s * (WALL_IN + 3), q * (55 - k), PLATE + 3 + k, s * WALL_OUT, &"doak", 1)
		_gable_light(s)
	for z: int in [-28, 28]:                                               # two trusses, clear of the fire
		bl(-WALL_IN, PLATE - 2, z - 3, WALL_IN, PLATE + 4, z + 3, &"doak", 0)
		bl(-3, PLATE + 5, z - 3, 3, _roof(0, z) - 8, z + 3, &"doak", 1)
		bl(-38, PLATE + 38, z - 2, 38, PLATE + 42, z + 2, &"doak", 1)
		for q2: int in [-1, 1]:
			limb(Vector3(q2 * 72, fl + 26, z), Vector3(q2 * 50, PLATE - 1, z), 2.0, 2.0, &"doak", 0)
			limb(Vector3(q2 * 3, PLATE + 14, z), Vector3(q2 * 24, PLATE + 37, z), 2.0, 2.0, &"doak", 0)
	for z2: int in [-66, -52, -40, -28, -16, 16, 28, 40, 52, 66]:          # rafters under the straw, blackened
		for x2 in range(-72, 73):
			var y2 := _roof(x2, z2) - 9
			bl(x2, y2 - 3, z2 - 1, x2, y2, z2 + 1, &"doak", 1)
	for a: int in [26, 52]:
		for q3: int in [-1, 1]:
			for z3 in range(-73, 74):
				var y3 := _roof(q3 * a, z3) - 11
				bl(q3 * a - 1, y3 - 4, z3, q3 * a + 1, y3, z3, &"doak", 0)


func _gable_light(s: int) -> void:
	# five lights in a row, the thing one sees from the road at dusk
	for k in range(-2, 3):
		var x := k * 9
		var hgt := 22 - absi(k) * 3
		cut(x - 3, PLATE + 6, s * WALL_IN if s > 0 else -WALL_OUT, x + 3, PLATE + 6 + hgt, WALL_OUT if s > 0 else -WALL_IN)
		for y in range(0, hgt + 1):
			var narrow := maxi(y - hgt + 3, 0)
			bl(x - 3 + narrow, PLATE + 6 + y, s * 75, x + 3 - narrow, PLATE + 6 + y, s * 75, &"doak" if y == 11 else &"pane", 0 if y == 11 else posmod(k + y / 6, 2))
			if narrow > 0:
				for q: int in [-1, 1]:
					bl(x + q * (4 - narrow), PLATE + 6 + y, s * 74, x + q * 3, PLATE + 6 + y, s * 76, &"doak", 0)
		for q2: int in [-1, 1]:
			bl(x + q2 * 4, PLATE + 5, s * WALL_IN, x + q2 * 5, PLATE + 8 + hgt, s * WALL_OUT, &"doak", 0)
		bl(x - 5, PLATE + 7 + hgt, s * WALL_IN, x + 5, PLATE + 9 + hgt, s * WALL_OUT, &"doak", 0)
	bl(-25, PLATE + 2, s * WALL_IN, 25, PLATE + 5, s * (WALL_OUT + 1), &"doak", 1)


## The way out for the smoke: the ridge open over the fire, a little roof on slatted sides over it.
func _louvre() -> void:
	cut(-9, PLATE + 6, -13, 9, RIDGE + 6, 13)
	for z in range(-14, 15):
		for x in range(-10, 11):
			if absi(x) >= 9 or absi(z) >= 13:
				var post_here := absi(x) >= 9 and absi(z) >= 13
				var from := _roof(10, 0) - 11
				bl(x, from, z, x, RIDGE + 4, z, &"doak", 1)
				if post_here or posmod(z, 13) == 0 and absi(x) >= 9:
					bl(x, RIDGE + 4, z, x, RIDGE + 21, z, &"doak", 0)
				else:
					for q in range(RIDGE + 7, RIDGE + 20, 4):                    # slats
						bl(x, q, z, x, q, z, &"goak", 1)
	for k in 16:
		var y := RIDGE + 20 + k
		for s: int in [-1, 1]:
			for z2 in range(-18, 19, 6):
				bl(s * (15 - k), y - 1, z2, s * (15 - k), y + 1, mini(z2 + 5, 18), &"shingle", int(chance(k / 4, z2, 33 + s) * 4.0))
		if k < 14:
			for e: int in [-13, 13]:
				bl(-(13 - k), y, e, 13 - k, y, e, &"goak", 0)
	bl(-1, RIDGE + 36, -19, 1, RIDGE + 37, 19, &"doak", 0)


## The tower at the hall's corner: stone, then timber, a bell anyone can see, a tall shingled cap.
func _bell_tower() -> void:
	var tx := -66
	var tz := 101
	var hw := 21
	bl(tx - hw, -8, tz - hw, tx + hw, fl + 4, tz + hw, &"found", 1)
	for s: int in [-1, 1]:
		rubble(true, tx - hw - 1, tx + hw + 1, tz + s * (hw + 1), s, -8, fl + 4, 110 + s)
		rubble(false, tz - hw - 1, tz + hw + 1, tx + s * (hw + 1), s, -8, fl + 4, 120 + s)
	for s2: int in [-1, 1]:                                                 # battered corners
		for y in range(-8, 26, 6):
			var o := 2 if y < 10 else 1
			var long := 7 if posmod(y, 12) == 4 else 4
			bl(tx + s2 * (hw - long), y, tz + hw + 1, tx + s2 * (hw + 1 + o), y + 5, tz + hw + 1 + o, &"ashlar", posmod(y / 6, 3))
			bl(tx + s2 * (hw - 3), y, tz + hw - 11 + long, tx + s2 * (hw + 1 + o), y + 5, tz + hw + 1, &"ashlar", posmod(y / 6 + 1, 3))
	bl(tx - hw - 3, fl + 5, tz - hw - 1, tx + hw + 3, fl + 8, tz + hw + 3, &"doak", 0)
	var top := 158
	bl(tx - hw + 1, fl + 9, tz - hw + 1, tx + hw - 1, top, tz + hw - 1, &"plast", 1)
	for y2: int in [fl + 9, 86, 122, top - 4]:
		bl(tx - hw, y2, tz - hw, tx + hw, y2 + 3, tz + hw, &"doak", 1)
	for a: int in [-1, 0, 1]:
		for s3: int in [-1, 1]:
			bl(tx + a * (hw - 2) - 2, fl + 9, tz + s3 * (hw - 2), tx + a * (hw - 2) + 2, top, tz + s3 * hw, &"doak", 0)
			bl(tx + s3 * (hw - 2), fl + 9, tz + a * (hw - 2) - 2, tx + s3 * hw, top, tz + a * (hw - 2) + 2, &"doak", 0)
	for f: Vector2i in [Vector2i(56, 86), Vector2i(125, top - 4)]:           # crossed braces, low and high
		for s4: int in [-1, 1]:
			for q: int in [-1, 1]:
				limb(Vector3(tx + q * 3, f.x, tz + s4 * (hw - 1)), Vector3(tx + q * (hw - 3), f.y, tz + s4 * (hw - 1)), 1.0, 1.0, &"doak", 1)
				limb(Vector3(tx + s4 * (hw - 1), f.x, tz + q * 3), Vector3(tx + s4 * (hw - 1), f.y, tz + q * (hw - 3)), 1.0, 1.0, &"doak", 1)
	for q2: int in [-1, 1]:                                                 # slits that light its ladder
		for face: int in [0, 1]:
			var ux := tx + q2 * 9 if face == 0 else tx - hw
			var uz := tz + hw if face == 0 else tz + q2 * 9
			if face == 0:
				bl(ux - 4, 96, uz, ux + 4, 115, uz + 1, &"doak", 0)
				bl(ux - 2, 98, uz + 1, ux + 2, 113, uz + 1, &"pane", 0)
			else:
				bl(ux - 1, 96, uz - 4, ux, 115, uz + 4, &"doak", 0)
				bl(ux - 1, 98, uz - 2, ux - 1, 113, uz + 2, &"pane", 1)
	# its door on the landing, its door to the street
	bl(tx + hw + 1, fl, tz - 2, tx + hw + 2, fl + 31, tz + 14, &"doak", 0)
	for z in range(tz, tz + 13, 4):
		bl(tx + hw + 2, fl, z, tx + hw + 2, fl + 29, mini(z + 2, tz + 12), &"dpaint", z / 4)
	bl(tx - 9, 0, tz + hw + 1, tx + 9, 33, tz + hw + 3, &"ashlar", 0)
	for x in range(tx - 7, tx + 7, 4):
		bl(x, 0, tz + hw + 2, x + 2, 30, tz + hw + 4, &"plank", x)
	for y3: int in [6, 23]:
		bl(tx - 7, y3, tz + hw + 5, tx + 5, y3 + 1, tz + hw + 5, &"iron")
	# the open stage, jettied
	for k in 5:
		bl(tx - hw - k, top + k, tz - hw - k, tx + hw + k, top + k, tz + hw + k, &"doak", k % 2)
	var fy := top + 5
	var out := hw + 4
	bl(tx - out, fy, tz - out, tx + out, fy + 1, tz + out, &"plank", 0)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			bl(tx + sx * out, fy + 2, tz + sz * out, tx + sx * (out - 4), fy + 38, tz + sz * (out - 4), &"doak", 0)
			for ax: int in [0, 1]:
				var from := Vector3(tx + sx * (out - 2), fy + 26, tz + sz * (out - 2))
				limb(from, from + (Vector3(-sx * 10, 11, 0) if ax == 0 else Vector3(0, 11, -sz * 10)), 1.3, 1.3, &"doak", 1)
	for s5: int in [-1, 1]:
		for b in range(-out + 5, out - 5, 5):
			bl(tx + b, fy + 2, tz + s5 * out, tx + b + 3, fy + 11, tz + s5 * (out - 1), &"goak", int(chance(b, s5, 61) * 3.0))
			bl(tx + s5 * out, fy + 2, tz + b, tx + s5 * (out - 1), fy + 11, tz + b + 3, &"goak", int(chance(b, s5, 62) * 3.0))
		bl(tx - out, fy + 12, tz + s5 * (out + 1), tx + out, fy + 13, tz + s5 * (out - 2), &"doak", 1)
		bl(tx + s5 * (out + 1), fy + 12, tz - out, tx + s5 * (out - 2), fy + 13, tz + out, &"doak", 1)
		bl(tx - out, fy + 36, tz + s5 * (out + 1), tx + out, fy + 39, tz + s5 * (out - 4), &"doak", 0)
		bl(tx + s5 * (out + 1), fy + 36, tz - out, tx + s5 * (out - 4), fy + 39, tz + out, &"doak", 0)
	bl(tx - out, fy + 35, tz - 3, tx + out, fy + 39, tz + 3, &"doak", 1)
	for y4 in range(0, 18):                                                  # the bell
		var r := 11.5 if y4 < 2 else (10.0 if y4 < 4 else 8.6 - float(y4 - 4) * 0.16 - (2.4 if y4 > 15 else 0.0))
		disc(tx, tz, r, fy + 16 + y4, fy + 16 + y4, &"ridge", 0 if y4 < 3 or y4 == 13 else 1)
	cut(tx - 5, fy + 16, tz - 5, tx + 5, fy + 20, tz + 5)
	bl(tx - 1, fy + 33, tz - 1, tx + 1, fy + 36, tz + 1, &"iron")
	disc(tx, tz, 2.0, fy + 13, fy + 16, &"iron")
	bl(tx, fy + 16, tz, tx, fy + 34, tz, &"iron")
	# the cap: broad at the foot, then steep
	var y5 := fy + 40
	var wide := out + 6
	for z6 in range(-wide, wide + 1):
		for x6 in range(-wide, wide + 1):
			var far := maxi(absi(x6), absi(z6))
			var t := func(q: int) -> int: return y5 - 3 + int(round(maxf(float(wide - q) * 0.75, 0.0) + pow(maxf(float(24 - q), 0.0) / 24.0, 1.15) * 32.0))
			var hi: int = t.call(far)
			var lo: int = mini(t.call(far + 1), hi) - 4
			var along := x6 if absi(z6) >= absi(x6) else z6
			var row := (hi - y5 + 3) / 5
			bl(tx + x6, lo, tz + z6, tx + x6, hi, tz + z6, &"shingle", int(chance(int(floor(float(along + row * 3) / 6.0)), row, 71 + signi(x6 + z6)) * 4.0))
	bl(tx - 1, y5 + 40, tz - 1, tx + 1, 250, tz + 1, &"iron")
	disc(tx, tz, 2.6, 244, 246, &"ochre", 1)


func _hand_rail(a: Vector3i, b: Vector3i, every: int) -> void:
	var n := maxi(maxi(absi(b.x - a.x), absi(b.z - a.z)), 1)
	for k in n + 1:
		var p := Vector3(a).lerp(Vector3(b), float(k) / float(n)).round()
		var x := int(p.x)
		var z := int(p.z)
		bl(x, int(p.y) + 14, z, x, int(p.y) + 16, z, &"doak", 0)
		bl(x, int(p.y) + 6, z, x, int(p.y) + 7, z, &"doak", 1)
		if k % every == 0 or k == n:
			bl(x - 1, int(p.y) - 5, z - 1, x + 1, int(p.y) + 17, z + 1, &"doak", 0)


## The stair along the front and the landing before the door, a board on its rail for what is read out.
func _front_stair() -> void:
	for x: int in [-40, -12, 14]:                                             # the landing on oak, the arches seen behind it
		for z: int in [82, 111]:
			bl(x - 4, -3, z - 4, x + 4, 2, z + 4, &"stone", x + z)
			bl(x - 2, 3, z - 2, x + 2, fl - 5, z + 2, &"oak", 0)
	for z2: int in [82, 111]:
		for v: Array in [[-40, 1], [-12, -1], [-12, 1], [14, -1]]:
			limb(Vector3(int(v[0]), 27, z2), Vector3(int(v[0]) + int(v[1]) * 11, fl - 6, z2), 1.5, 1.5, &"oak", 1)
	bl(-44, fl - 6, 78, 18, fl - 3, 115, &"doak", 0)
	for x2 in range(-44, 18, 6):
		bl(x2, fl - 2, 78, mini(x2 + 4, 18), fl - 1, 116, &"plank", int(chance(x2, 3, 91) * 3.0))
		bl(x2 + 5, fl - 2, 78, mini(x2 + 5, 18), fl - 1, 115, &"plank", 1)
	for i in 10:                                                              # ten steps, a hand high
		var y := fl - 4 * (i + 1)
		var x3 := 19 + i * 6
		bl(x3, -8, 78, x3 + 5, y - 3, 107, &"found", 1)
		for q in 3:
			bl(x3 - 1, y - 2, 78 + q * 10, x3 + 5, y - 1, mini(87 + q * 10, 107), &"stone", int(chance(i, q, 93) * 4.0))
		bl(x3, y - 1, 88, x3 + 5, y - 1, 94, &"ashlar", 0)                        # trodden light down the middle
		rubble(true, x3, x3 + 5, 108, 1, -8, y - 1, 130 + i)
	bl(79, -8, 78, 84, -1, 108, &"stone", 2)
	for u in range(-9, 10):                                                    # a cat's way under the stair
		for v2 in range(0, 21):
			if Vector2(u, maxi(v2 - 11, 0)).length() <= 9.0:
				cut(31 + u, v2, 80, 31 + u, v2, 110)
	_hand_rail(Vector3i(20, fl - 2, 106), Vector3i(78, 3, 106), 14)
	_hand_rail(Vector3i(-43, fl, 114), Vector3i(17, fl, 114), 15)
	_hand_rail(Vector3i(17, fl, 106), Vector3i(17, fl, 114), 8)
	# the reading board, leaned to whoever stands behind it, a sheet on it; under it the hall's cloth
	for k in 9:
		bl(-9, fl + 17 + k / 2, 118 - k, 9, fl + 18 + k / 2, 118 - k, &"oak", 1)
		if k > 1 and k < 8:
			bl(-6, fl + 19 + k / 2, 118 - k, 5, fl + 19 + k / 2, 118 - k, &"linen", 0)
	bl(-2, fl + 12, 113, 2, fl + 18, 115, &"oak", 0)
	hanging(0, fl - 14, fl + 13, 117, 11, 0, 2)
	bl(-11, fl + 13, 115, 11, fl + 14, 117, &"doak", 0)
	_flame(0, fl - 8, 118)
	for s: int in [-32, 11]:                                                   # evergreens in tubs
		disc(s, 109, 3.6, fl, fl + 5, &"oak", 1)
		disc(s, 109, 3.9, fl + 3, fl + 3, &"iron")
		for q2 in 12:
			disc(s, 109, 4.6 * sqrt(1.0 - pow(float(q2) / 12.0, 2.0)) + 0.4, fl + 6 + q2, fl + 6 + q2, &"leaf", 0 if q2 % 3 else 2)
	# a pent roof over the door on two knees, a lantern on its iron
	for s2: int in [-1, 1]:
		limb(Vector3(s2 * 19, fl + 30, 78), Vector3(s2 * 19, fl + 44, 92), 1.6, 1.6, &"doak", 0)
		bl(s2 * 18, fl + 28, 78, s2 * 20, fl + 47, 79, &"doak", 0)
	bl(-22, fl + 44, 91, 22, fl + 46, 93, &"doak", 0)
	shingles(cx - 25, cx + 25, fz + 78, fl + 56, fz + 97, fl + 46)
	bl(-25, fl + 56, 78, 25, fl + 58, 79, &"doak", 0)
	limb(Vector3(24, fl + 36, 78), Vector3(24, fl + 37, 88), 0.8, 0.8, &"iron")
	bl(22, fl + 25, 86, 26, fl + 32, 90, &"pane", 0)
	bl(21, fl + 33, 85, 27, fl + 34, 91, &"iron")
	bl(21, fl + 24, 85, 27, fl + 24, 91, &"iron")
	bl(24, fl + 34, 88, 24, fl + 37, 88, &"iron")
	# the bell's rope down the tower to who calls the town together
	bl(-42, fl + 22, 92, -42, 162, 92, &"rope", 0)
	bl(-43, fl + 15, 91, -41, fl + 22, 93, &"rug", 0)
	for y4: int in [fl + 28, 100, 140]:
		bl(-44, y4, 91, -42, y4 + 1, 93, &"iron")


## The hearth's flame, the sign of their hall: gold in a madder field.
func _flame(x: int, y: int, z: int) -> void:
	var half: Array[int] = [5, 5, 4, 4, 5, 5, 4, 4, 3, 2, 2, 1, 1, 0]
	for k in half.size():
		var lean := 1 if k > 8 else 0
		bl(x - half[k] + lean, y + k, z, x + half[k] + lean, y + k, z, &"ochre", 1)
		if k > 3 and k < 9:
			bl(x - (8 - k) / 2, y + k, z, x + (8 - k) / 2, y + k, z, &"rpaint", 2)


## Down from the side door, along the wall: by it one is led away.
func _side_stair() -> void:
	bl(-101, fl - 4, 4, -78, fl - 3, 30, &"doak", 0)
	for z in range(4, 31, 6):
		bl(-102, fl - 2, z, -78, fl - 1, mini(z + 5, 30), &"plank", int(chance(z, 4, 95) * 3.0))
	for x: int in [-100, -82]:
		for z2: int in [7, 27]:
			bl(x - 3, -4, z2 - 3, x + 3, 1, z2 + 3, &"stone", x + z2)
			bl(x - 2, 2, z2 - 2, x + 2, fl - 5, z2 + 2, &"oak", 0)
	for i in 10:
		var y := fl - 4 * (i + 1)
		var z3 := 3 - i * 6
		bl(-102, y - 2, z3 - 6, -79, y - 1, z3, &"plank", int(chance(i, 8, 96) * 3.0))
		for x2: int in [-101, -80]:
			bl(x2 - 1, y - 7, z3 - 6, x2 + 1, y - 3, z3 + 1, &"doak", 0)
	for x3: int in [-101, -80]:
		bl(x3 - 1, 0, -30, x3 + 1, 18, -27, &"oak", 0)
	bl(-102, -4, -64, -79, -1, -58, &"stone", 1)
	_hand_rail(Vector3i(-102, fl, 4), Vector3i(-102, fl, 30), 13)
	_hand_rail(Vector3i(-102, fl, 30), Vector3i(-79, fl, 30), 11)
	_hand_rail(Vector3i(-102, fl - 2, 2), Vector3i(-102, 4, -56), 14)


func _hall_things() -> void:
	# the head's step and the high seat, its back carved
	bl(-16, fl, -52, 16, fl + DAIS - 2, -28, &"oak", 0)
	for z in range(-52, -27, 5):
		bl(-16, fl + DAIS - 1, z, 16, fl + DAIS - 1, mini(z + 4, -28), &"plank", z)
	var y := fl + DAIS
	bl(-13, y - 1, -50, 13, y - 1, -30, &"rug", 2)
	bl(-11, y - 1, -48, 11, y - 1, -32, &"rug", 0)
	bl(-7, y + 5, -44, 7, y + 6, -36, &"doak", 1)
	bl(-6, y + 6, -43, 6, y + 6, -37, &"rug", 1)
	bl(-8, y, -47, 8, y + 22, -45, &"doak", 0)
	bl(-6, y + 8, -45, 6, y + 20, -45, &"oak", 0)
	for s: int in [-1, 1]:
		bl(s * 8, y, -46, s * 9, y + 13, -37, &"doak", 0)
		bl(s * 8, y + 23, -47, s * 7, y + 26, -45, &"doak", 0)
	bl(-5, y + 23, -47, 5, y + 25, -45, &"doak", 0)
	bl(-2, y + 26, -47, 2, y + 28, -45, &"doak", 0)
	# six benches on the ring, each its own oak; a fleece on two
	var n := 0
	for a: float in ELDERS:
		for s2: int in [-1, 1]:
			n += 1
			for e: float in [-7.0, 7.0]:
				arc(a + e, s2, 1.7, 37.0, 42.6, fl, fl + 4, &"oak", 0)
			arc(a, s2, 9.4, 36.3, 43.4, fl + 5, fl + 6, &"plank", n % 3)
			if n == 1 or n == 4:
				arc(a, s2, 6.0, 36.6, 43.2, fl + 6, fl + 6, &"linen", 1)
	# behind the head: the hearth's hanging, the town's chest with its iron, last harvest's sheaf
	hanging(0, fl + 16, fl + 56, -72, 15, 0, 2)
	bl(-18, fl + 57, -73, 18, fl + 58, -71, &"doak", 0)
	_flame(0, fl + 28, -71)
	chest(-32, fl, -68, 10, 4)
	for k in 3:
		bl(-36 + k * 4, fl + 5, -63, -35 + k * 4, fl + 7, -63, &"ochre", 1)
	for k2 in 15:
		disc(58, -67, 2.6 + absf(float(k2) - 6.0) * 0.32, fl + k2 * 2, fl + 1 + k2 * 2, &"hay", 1 if k2 < 11 else 3)
	disc(58, -67, 3.6, fl + 11, fl + 13, &"rug", 0)
	# the right wall: the town's books and rolls, year by year
	for z2: int in [-26, 2]:
		var z3 := z2 + 24
		bl(66, fl, z2, 72, fl + 15, z2 + 1, &"oak", 1)
		bl(66, fl, z3 - 1, 72, fl + 15, z3, &"oak", 1)
		bl(72, fl, z2, 72, fl + 15, z3, &"oak", 2)
		for shelf: int in [0, 8, 15]:
			bl(66, fl + shelf, z2, 72, fl + shelf, z3, &"oak", 0)
		for shelf2: int in [1, 9]:
			var at := z2 + 2
			while at < z3 - 3:
				var kind := int(chance(at, shelf2, 97) * 5.0)
				var g: Array = [[&"rug", 0], [&"rug", 1], [&"belt", 0], [&"linen", 1], [&"dpaint", 1]][kind]
				bl(68, fl + shelf2, at, 71, fl + shelf2 + (3 if kind == 3 else 4 + at % 2), at + 1, g[0], int(g[1]))
				at += 2 if chance(at, shelf2, 98) < 0.85 else 4
	# the left wall: cloaks on their pegs, a staff left behind; a cask and mugs for afterwards by the door
	for q in 5:
		var z4 := -62 + q * 6
		bl(-72, fl + 27, z4, -70, fl + 28, z4, &"iron")
		if q != 3:
			var cloak: Array = [[&"rug", 1], [&"dpaint", 1], [&"belt", 0], [], [&"rpaint", 0]][q]
			bl(-72, fl + 10, z4 - 2, -71, fl + 26, z4 + 2, cloak[0], cloak[1])
			bl(-70, fl + 14, z4 - 1, -70, fl + 25, z4 + 1, cloak[0], cloak[1])
	bl(-72, fl + 28, -65, -72, fl + 30, -35, &"oak", 0)
	limb(Vector3(-67, fl, -31), Vector3(-71, fl + 27, -31), 0.7, 0.7, &"freshoak")
	barrel(-66, fl + 2, 62, 1)
	bl(-71, fl, 57, -61, fl + 1, 67, &"oak", 0)
	bl(-72, fl + 24, 54, -68, fl + 24, 70, &"oak", 1)
	for m in 4:
		bl(-71, fl + 25, 55 + m * 4, -69, fl + 27, 57 + m * 4, &"pot", m % 2)
	for z5 in range(54, 71, 1):                                               # firewood, split, right of the door
		if posmod(z5, 4) != 3:
			bl(66, fl, z5, 72, fl + 9 + int(chance(z5 / 4, 2, 99) * 5.0), z5, &"freshoak" if posmod(z5 / 4, 3) == 0 else &"oak", posmod(z5 / 4, 3))
	# from the beams: two lanterns, the cloths of the four quarters
	for z6: int in [-28, 28]:
		for s3: int in [-1, 1]:
			bl(s3 * 30, fl + 40, z6, s3 * 30, PLATE - 2, z6, &"iron")
			bl(s3 * 28, fl + 33, z6 - 2, s3 * 32, fl + 39, z6 + 2, &"pane", 0)
			bl(s3 * 27, fl + 40, z6 - 3, s3 * 33, fl + 40, z6 + 3, &"iron")
			bl(s3 * 27, fl + 32, z6 - 3, s3 * 33, fl + 32, z6 + 3, &"iron")
			var o := 4 * signi(z6)
			bl(s3 * 10, fl + 53, z6 - o, s3 * 22, PLATE + 41, z6 - o, &"rug", (1 if s3 > 0 else 0) if z6 < 0 else 2)
			bl(s3 * 10, fl + 53, z6 - o, s3 * 22, fl + 55, z6 - o, &"rug", 2 if z6 < 0 else 0)
			bl(s3 * 9, PLATE + 41, z6 - o, s3 * 23, PLATE + 42, z6, &"doak", 0)
	# outside, to the right: a bench to wait on against the arches' pier, a cart's wheel to mend, a trough
	bl(80, 0, -10, 81, 6, 10, &"oak", 0)
	bl(80, 7, -14, 88, 8, 14, &"plank", 1)
	bl(86, 0, -10, 87, 6, 10, &"oak", 0)
	for a2 in 40:
		var th := TAU * float(a2) / 40.0
		bl(80, 13 + int(round(sin(th) * 12.0)), -46 + int(round(cos(th) * 12.0)), 82, 14 + int(round(sin(th) * 12.0)), -45 + int(round(cos(th) * 12.0)), &"oak", 0)
	for a3 in 4:
		var th2 := PI * float(a3) / 4.0
		limb(Vector3(81, 13.0 - sin(th2) * 11.0, -46.0 - cos(th2) * 11.0), Vector3(81, 13.0 + sin(th2) * 11.0, -46.0 + cos(th2) * 11.0), 0.7, 0.7, &"wood")
	bl(79, 11, -48, 83, 15, -44, &"iron")


# ------------------------------------------------------------------ steppe riders: the khan's pavilion

const HALF_X := 92.0                     # the cloth walls, from the middle of the floor
const Z_BACK := -92.0
const Z_FRONT := 77.0
const EAVE := 43
const MASTS: Array[Vector3] = [Vector3(-71, 122, -6), Vector3(71, 122, -6), Vector3(0, 132, -72)]      # x, the cloth's peak, z
const CROWN := 84

var _tent_h := PackedInt32Array()

func _council_steppe() -> void:
	fz = 109
	fl = 1
	_ground()
	_pavilion()
	_crown()
	_masts()
	_openings()
	_awning()
	_forecourt()
	_khan_things()
	_fire(fl)
	door = [cx, fl, fz + int(Z_FRONT), 27, 33]
	_give_places(&"sit_ground", 1, -5.6)


## How far (x, z) is outside the cloth wall's outer line: a rounded square.
func _edge(x: float, z: float) -> float:
	var r := 34.0
	var mid := (Z_BACK + Z_FRONT) * 0.5
	var q := Vector2(absf(x) - HALF_X + r, absf(z - mid) - (Z_FRONT - Z_BACK) * 0.5 + r)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


## The cloth's upper side: slung from the masts to the crown over the fire, run down to the eaves, a low ridge to the way in.
func _tent_top(x: float, z: float) -> float:
	var e := _edge(x, z)
	if e > 0.0:
		return float(EAVE) - e * 0.75
	var base := float(EAVE) + minf(-e, 34.0) * 0.32
	var best := base
	var p := Vector2(x, z)
	for k in 4:
		var a := Vector2(MASTS[k].x, MASTS[k].z) if k < 3 else Vector2(0, Z_FRONT)
		var high := MASTS[k].y if k < 3 else 56.0
		var t := clampf((p - a).dot(-a) / a.length_squared(), 0.0, 1.0)
		var far := p.distance_to(a * (1.0 - t))
		var line := lerpf(high, float(CROWN), t) - 4.0 * t * (1.0 - t) * (11.0 if k < 3 else 5.0)
		best = maxf(best, base + (line - base) * exp(-far / (15.0 + 13.0 * t)))
	var hold := clampf(-e / 21.0, 0.0, 1.0)
	return lerpf(float(EAVE), best, hold * (2.0 - hold))


func _ground() -> void:
	for z in range(int(Z_BACK) - 2, int(Z_FRONT) + 3):
		for x in range(-94, 95):
			var e := _edge(x, z)
			if e <= 1.0:
				bl(x, -6, z, x, -1, z, &"dirt", 1)
			if e <= -2.0:                                                      # felt underfoot, laid in lengths
				bl(x, 0, z, x, 0, z, &"daub", int(chance(int(floor(float(x) / 24.0)), int(floor(float(z) / 40.0)), 11) * 3.0))
	_carpet(0, 50, 17, 23, 0, 1)                                               # carpets over it, from the way in to the step
	_carpet(-46, 0, 18, 32, 1, 2)
	_carpet(46, 4, 18, 32, 0, 2)
	_carpet(-30, 52, 12, 17, 2, 0)
	_carpet(31, 53, 13, 16, 1, 2)
	_carpet(-38, -52, 19, 13, 0, 1)
	_carpet(38, -51, 19, 13, 2, 1)
	for z2 in range(-31, 32):                                                   # and a round one about the fire
		for x2 in range(-31, 32):
			var r := Vector2(x2, z2).length()
			if r > 31.0:
				continue
			var a := atan2(float(z2), float(x2))
			var horn := posmod(int(floor((a + PI) / TAU * 32.0)), 2)
			var i := 2 if r > 29.0 else (1 if r > 25.0 else (horn if r > 19.0 else (2 if r > 17.6 else 0)))
			bl(x2, 0, z2, x2, 0, z2, &"rug", i)
	disc(0, 0, 10.0, 0, 0, &"stone", 1)


## A carpet let into the floor's felt: two borders, a row of guls down its middle, a foot-worn place.
func _carpet(x: int, z: int, hx: int, hz: int, g: int, edge: int) -> void:
	for dz in range(-hz, hz + 1):
		for dx in range(-hx, hx + 1):
			var e := mini(hx - absi(dx), hz - absi(dz))
			var i := g
			if e < 1 or e == 4:
				i = 3 - g - edge if g != edge else edge
			elif e < 4:
				i = edge
			else:
				var u := posmod(dz + 8, 16) - 8
				var q := absi(u) + absi(dx)
				if q == 7 or q == 6:
					i = 3 - g - edge
				elif q < 4:
					i = edge
			bl(x + dx, 0, z + dz, x + dx, 0, z + dz, &"rug", i)


func _pavilion() -> void:
	var x0 := -101
	var z0 := int(Z_BACK) - 9
	var nx := 203
	var nz := int(Z_FRONT) + 9 - z0 + 1
	_tent_h.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			_tent_h[ix + nx * iz] = int(round(_tent_top(ix + x0, iz + z0))) if _edge(ix + x0, iz + z0) <= 7.0 else -1
	for iz2 in nz:
		for ix2 in nx:
			var top := _tent_h[ix2 + nx * iz2]
			if top < 0:
				continue
			var x := ix2 + x0
			var z := iz2 + z0
			var e := _edge(x, z)
			var low := top
			for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var jx := ix2 + n.x
				var jz := iz2 + n.y
				if jx >= 0 and jz >= 0 and jx < nx and jz < nz and _tent_h[jx + nx * jz] >= 0:
					low = mini(low, _tent_h[jx + nx * jz])
			# which mast this length of cloth hangs from, and which length it is
			var near := 0
			var far := INF
			for k in 3:
				var q := Vector2(x - MASTS[k].x, z - MASTS[k].z).length()
				if q < far:
					far = q
					near = k
			var turn := atan2(float(z) - MASTS[near].z, float(x) - MASTS[near].x)
			var gore := int(floor((turn + PI) / TAU * 18.0))
			var round_at := atan2(float(z) + 7.0, float(x)) * 88.0                    # how far along the eave
			var g: StringName = &"canvas"
			var i: int = [0, 2, 0, 1][gore % 4]
			var down := int(MASTS[near].y) - top
			if down < 20 and far < 16.0:
				g = &"rug"
				i = 2 if down >= 16 else 0
			elif e > -13.0:
				var tooth := absf(fposmod(round_at, 16.0) - 8.0)
				if -e < 3.0 + tooth or e > 0.0:
					g = &"rug"
					i = 0
				elif -e < 5.0 + tooth:
					g = &"rug"
					i = 2
			bl(x, low - 1, z, x, top, z, g, i)
			if e > 6.0 and not (z > 70 and absi(x) < 30) and not (x < -80 and absi(z - SIDE_Z) < 14):       # the hem, cut in tongues
				var tongue := int(4.0 * sqrt(maxf(1.0 - pow((fposmod(round_at, 14.0) - 7.0) / 7.0, 2.0), 0.0)))
				bl(x, top - 3 - tongue, z, x, top - 1, z, &"rug", 1 if posmod(int(floor(round_at / 14.0)), 2) == 0 else 2)
			if e > -3.0 and e <= 0.0:                                             # the walls, in lengths, a hide skirt at the foot
				var panel := int(floor(round_at / 22.0))
				var fold := posmod(int(floor(round_at)), 11) < 3
				if e > -1.0 and not fold:
					continue
				bl(x, -4, z, x, top - 1, z, &"canvas", [1, 0, 1, 2][posmod(panel, 4)])
				bl(x, -2, z, x, 7, z, &"belt", posmod(panel, 2))
				bl(x, 8, z, x, 8, z, &"rope", 0)
				bl(x, 31, z, x, 32, z, &"rug", 1)
				var du := absf(fposmod(round_at, 22.0) - 11.0)
				for y in range(13, 28):
					var q2 := du + absf(float(y) - 20.0)
					if q2 <= 7.0:
						bl(x, y, z, x, y, z, &"rug", 0 if q2 > 3.0 else 2)


## The smoke's way out: a ring of painted ash over the fire, open to the sky, its bars, and half a cover drawn back from it.
func _crown() -> void:
	for z in range(-14, 15):
		for x in range(-14, 15):
			var r := Vector2(x, z).length()
			if r < 10.0:
				cut(x, 40, z, x, CROWN + 24, z)
			elif r <= 13.5:
				bl(x, CROWN - 6, z, x, CROWN + 4, z, &"rpaint", 0 if posmod(int((atan2(float(z), float(x)) + PI) * 5.0), 4) else 2)
				if r > 12.0:
					bl(x, CROWN + 1, z, x, CROWN + 2, z, &"ochre", 0)
	for k in 21:                                                                  # the bars rise a little and cross
		var up := CROWN + 3 + int(round(5.0 * sin(float(k) / 20.0 * PI)))
		for o: int in [-4, 4]:
			bl(-10 + k, up, o, -10 + k, up + 1, o, &"rpaint", 2)
			bl(o, up, -10 + k, o, up + 1, -10 + k, &"rpaint", 2)
	for z2 in range(-15, -3):                                                     # the cover, propped toward the back
		var y := CROWN + 7 + (z2 + 15) * 3 / 4
		var hx := int(sqrt(maxf(210.0 - float(z2 * z2), 0.0)))
		bl(-hx, y - 1, z2, hx, y, z2, &"canvas", 1)
	for s: int in [-1, 1]:
		limb(Vector3(s * 9, CROWN + 3, -5), Vector3(s * 9, CROWN + 15, -5), 0.8, 0.8, &"wood")
		limb(Vector3(s * 5, CROWN + 3, -11), Vector3(s * 5, CROWN + 10, -11), 0.8, 0.8, &"wood")


## A horse's tail bound under a ring, thinning to its end, stirred to one side.
func _horse_tail(x: int, y: int, z: int, long: int, r: float, g: StringName, i := 0) -> void:
	disc(x, z, r * 0.8, y, y + 1, &"rpaint", 0)
	for k in long:
		var t := float(k) / float(long)
		var wide := r * (0.62 + 0.9 * t - 1.35 * t * t)
		disc(x + int(t * t * 3.0), z, maxf(wide, 0.9), y - 1 - k, y - 1 - k, g, i)


func _masts() -> void:
	for k in 3:
		var m := MASTS[k]
		var x := int(m.x)
		var z := int(m.z)
		var tip := int(m.y) + (18 if k < 2 else 30)
		disc(x, z, 5.4, 0, 2, &"stone", 1)
		limb(Vector3(x, 0, z), Vector3(x, tip, z), 2.9, 1.8, &"rpaint", 0)
		for y in range(12, int(m.y) - 8, 22):                                       # bound with rope, ringed with gold
			disc(x, z, 3.7, y, y + 2, &"rope", 0)
			disc(x, z, 3.5, y + 8, y + 9, &"ochre", 1)
		disc(x, z, 4.6, int(m.y) - 1, int(m.y) + 2, &"rope", 1)
		disc(x, z, 2.8, tip, tip + 2, &"ochre", 1)
		bl(x, tip + 3, z, x, tip + 8, z, &"ochre", 0)
		if k < 2:                                                                   # pennons, both blown one way
			for q in 20:
				var up := tip - 2 - q / 5 + int(round(1.6 * sin(float(q) * 0.42)))
				bl(x + 2 + q, up - 6 + q / 4, z, x + 2 + q, up - q / 6, z, &"rug", 1 if q < 14 else 2)
		else:
			_horse_tail(x, tip - 2, z, 22, 5.0, &"linen", 1)
	# guy ropes from the eaves to their pegs
	for s: int in [-1, 1]:
		for v: Array in [[Vector3(90, EAVE - 1, -44), Vector3(110, 0, -52)], [Vector3(91, EAVE - 1, -12), Vector3(111, 0, -12)], [Vector3(90, EAVE - 1, 46), Vector3(110, 0, 54)],
				[Vector3(82, EAVE - 1, 68), Vector3(98, 0, 88)], [Vector3(82, EAVE - 1, -83), Vector3(96, 0, -103)], [Vector3(34, EAVE - 1, -92), Vector3(38, 0, -106)]]:
			var a: Vector3 = v[0]
			var b: Vector3 = v[1]
			a.x *= float(s)
			b.x *= float(s)
			limb(a, b, 0.4, 0.4, &"rope", 0)
			limb(b + Vector3(0, -4, 0), b + Vector3(signf(b.x - a.x) * 1.0, 5, 0), 0.9, 0.9, &"wood", 0)


## The way in, the side way, and four eyes where the cloth is rolled up from its lattice for light.
func _openings() -> void:
	var zf := int(Z_FRONT)
	cut(-13, fl, zf - 5, 13, fl + 32, zf + 8)
	for s: int in [-1, 1]:
		bl(s * 14, 0, zf - 4, s * 17, 37, zf + 1, &"rpaint", 0)
		for y in range(4, 34, 8):
			bl(s * 14, y, zf + 2, s * 17, y + 2, zf + 2, &"ochre", 1)
		for k in 26:                                                                # its door cloth, tied aside
			var pinch := absi(k - 12) / 4
			bl(s * 18, 8 + k, zf + 1, s * (21 + pinch), 8 + k, zf + 2, &"rug", 1 if k % 13 > 10 else 0)
	bl(-19, 34, zf - 4, 19, 37, zf + 2, &"rpaint", 0)
	bl(-19, 35, zf + 3, 19, 36, zf + 3, &"ochre", 1)
	bl(-13, 0, zf - 5, 13, 0, zf + 6, &"plank", 2)
	bl(-6, 0, zf - 5, 6, 0, zf + 6, &"freshoak", 0)
	var xs := -int(HALF_X)
	cut(xs - 8, fl, SIDE_Z - 10, xs + 4, fl + 31, SIDE_Z + 10)
	for e: int in [-1, 1]:
		bl(xs - 1, 0, SIDE_Z + e * 11, xs + 3, 34, SIDE_Z + e * 12, &"wood", 2)
		bl(xs - 1, 6, SIDE_Z + e * 13, xs - 1, 31, SIDE_Z + e * 16, &"rug", 1)
	bl(xs - 1, 32, SIDE_Z - 12, xs + 3, 34, SIDE_Z + 12, &"wood", 2)
	bl(xs - 3, 0, SIDE_Z - 10, xs + 4, 0, SIDE_Z + 10, &"plank", 1)
	for v: Vector2i in [Vector2i(-1, -36), Vector2i(1, -36), Vector2i(1, 4), Vector2i(1, 36), Vector2i(-1, 44)]:
		var wx := v.x * int(HALF_X)
		cut(wx - 4, 14, v.y - 10, wx + 4, 32, v.y + 10)
		for u in range(-10, 11):
			for y2 in range(14, 33):
				if posmod(u + y2, 8) == 0:
					bl(wx - v.x * 2, y2, v.y + u, wx - v.x * 2, y2, v.y + u, &"rpaint", 2)
				if posmod(u - y2, 8) == 0:
					bl(wx - v.x, y2, v.y + u, wx - v.x, y2, v.y + u, &"rpaint", 0)
		for edge: int in [-11, 11]:
			bl(wx - v.x * 3, 12, v.y + edge, wx, 34, v.y + edge, &"wood", 1)
		bl(wx - v.x * 3, 12, v.y - 11, wx, 13, v.y + 11, &"wood", 1)
		limb(Vector3(wx, 33, v.y - 11), Vector3(wx, 33, v.y + 11), 1.9, 1.9, &"canvas", 1)
		for t: int in [-6, 6]:
			bl(wx - 2, 31, v.y + t, wx + 2, 35, v.y + t, &"rope", 1)


## The cloth before the door on two painted poles.
func _awning() -> void:
	for z in range(74, 109):
		var t := float(z - 74) / 34.0
		for x in range(-30, 31):
			var q := absf(float(x)) / 30.0
			var y := int(round(46.0 - 3.0 * t - 6.0 * sin(t * PI) * 0.6 - 5.0 * q * q * (0.4 + t * 0.6)))
			var g := 0 if absi(x) > 26 or z > 104 else -1
			if g == 0:
				bl(x, y - 1, z, x, y, z, &"rug", 0)
			else:
				bl(x, y - 1, z, x, y, z, &"canvas", posmod(int(floor(float(x + 5) / 10.0)), 2) * 2)
			if z == 108:
				bl(x, y - 3 - (2 if posmod(x + 30, 10) in [3, 4, 5, 6] else 0), z, x, y - 2, z, &"rug", 2)
	for s: int in [-1, 1]:
		limb(Vector3(s * 25, -3, 106), Vector3(s * 25, 48, 106), 1.8, 1.5, &"rpaint", 0)
		for y2: int in [10, 26]:
			disc(s * 25, 106, 2.6, y2, y2 + 1, &"ochre", 1)
		disc(s * 25, 106, 2.4, 47, 50, &"ochre", 0)
		limb(Vector3(s * 25, 44, 106), Vector3(s * 40, 0, 120), 0.4, 0.4, &"rope", 0)
		limb(Vector3(s * 40, -4, 120), Vector3(s * 41, 4, 121), 0.9, 0.9, &"wood", 0)


## Before the tent: trodden ground, eight seats of hide in a ring, the horse-tails in two rows.
func _forecourt() -> void:
	for z in range(78, 149):
		for x in range(-46, 47):
			var r := Vector2(x, (z - 114) * 1.1).length() + chance(x / 4, z / 4, 51) * 6.0
			if r < 43.0 or absi(x) < 12 + int(chance(x / 3, z / 4, 52) * 4.0):
				bl(x, -3, z, x, -1, z, &"path", 0 if r > 26.0 else 2)
	var n := 0
	for a: float in [36.0, 70.0, 110.0, 144.0]:
		for s: int in [-1, 1]:
			n += 1
			var x2 := int(round(s * sin(deg_to_rad(a)) * 34.0))
			var z2 := 114 - int(round(cos(deg_to_rad(a)) * 31.0))
			disc(x2, z2, 5.0, -2, 4, &"stone", n % 4)                                 # a flat stone, a hide thrown over it
			disc(x2, z2, 6.0, 5, 6, [&"belt", &"linen", &"daub", &"belt"][n % 4], n % 2)
			for q in 9:
				var th := TAU * float(q) / 9.0 + float(n)
				var hx := x2 + int(round(cos(th) * 6.0))
				var hz := z2 + int(round(sin(th) * 6.0))
				bl(hx, 5 - int(chance(q, n, 53) * 4.0), hz, hx, 6, hz, [&"belt", &"linen", &"daub", &"belt"][n % 4], n % 2)
	for k in 4:
		for s2: int in [-1, 1]:
			var x3 := s2 * 52
			var z3 := 92 + k * 16
			var tip := 92 + int(chance(k, s2, 54) * 7.0) - k * 5
			for c in 6:
				var th2 := TAU * float(c) / 6.0
				bl(x3 + int(cos(th2) * 4.0) - 1, -3, z3 + int(sin(th2) * 4.0) - 1, x3 + int(cos(th2) * 4.0) + 1, 2 + c % 2, z3 + int(sin(th2) * 4.0) + 1, &"stone", c)
			limb(Vector3(x3, -4, z3), Vector3(x3, tip, z3), 1.5, 1.1, &"wood", 0)
			for y: int in [20, 44]:
				disc(x3, z3, 2.2, y, y + 2, &"rpaint", 0)
			_horse_tail(x3, tip - 6, z3, 30, 4.4, [&"char", &"belt", &"char", &"linen"][k], [0, 0, 1, 1][k])
			disc(x3, z3, 2.4, tip - 1, tip, &"ochre", 1)                              # a bronze flame between two horns
			bl(x3, tip + 1, z3, x3, tip + 9, z3, &"ochre", 0)
			for q2: int in [-1, 1]:
				bl(x3 + q2, tip + 1, z3, x3 + q2 * 3, tip + 1, z3, &"ochre", 1)
				bl(x3 + q2 * 3, tip + 1, z3, x3 + q2 * 3, tip + 5, z3, &"ochre", 1)
	# to the right a rail for the guests' saddles
	for x4: int in [64, 92]:
		limb(Vector3(x4, -4, 112), Vector3(x4, 17, 112), 1.4, 1.4, &"wood", 0)
	limb(Vector3(61, 17, 112), Vector3(95, 17, 112), 1.4, 1.4, &"wood", 1)
	_guest_saddle(71, 19, 112, 0)
	_guest_saddle(85, 19, 112, 1)


func _guest_saddle(x: int, y: int, z: int, i: int) -> void:
	bl(x - 5, y - 6, z - 4, x + 5, y - 1, z - 3, &"rug", i)                               # the blanket, both sides of the rail
	bl(x - 5, y - 6, z + 3, x + 5, y - 1, z + 4, &"rug", i)
	bl(x - 5, y, z - 4, x + 5, y, z + 4, &"rug", i)
	bl(x - 4, y + 1, z - 3, x + 4, y + 2, z + 3, &"belt", 0)
	bl(x - 5, y + 1, z - 2, x - 4, y + 6, z + 2, &"rpaint", 0)
	bl(x + 4, y + 1, z - 2, x + 5, y + 4, z + 2, &"rpaint", 0)
	for s: int in [-1, 1]:
		bl(x, y - 9, z + s * 5, x, y, z + s * 5, &"belt", 1)
		bl(x - 1, y - 11, z + s * 5, x + 1, y - 9, z + s * 5, &"iron")


func _khan_things() -> void:
	# the khan's step under carpets, felt upon felt to sit on, a bolster behind
	bl(-16, fl, -52, 16, fl + DAIS - 2, -28, &"plank", 1)
	bl(-16, fl, -28, 16, fl + DAIS - 2, -28, &"rpaint", 0)
	for x in range(-14, 15, 7):
		bl(x - 1, fl + 1, -28, x + 1, fl + DAIS - 2, -28, &"ochre", 1)
	for z in range(-52, -27):
		for x2 in range(-16, 17):
			var e := mini(16 - absi(x2), mini(z + 52, -28 - z))
			var i := 2 if e < 1 or e == 4 else (1 if e < 4 else (2 if posmod(absi(x2) + absi(z + 40), 9) == 0 else 0))
			bl(x2, fl + DAIS - 1, z, x2, fl + DAIS - 1, z, &"rug", i)
	var y := fl + DAIS
	bl(-9, y, -47, 9, y, -33, &"linen", 1)
	limb(Vector3(-11, y + 2, -49), Vector3(11, y + 2, -49), 2.2, 2.2, &"rug", 1)
	for s0: int in [-1, 1]:
		bl(s0 * 11, y, -51, s0 * 13, y + 4, -47, &"rug", 2)
	# the elders' hides on the carpets
	var n := 0
	var hides: Array[StringName] = [&"belt", &"linen", &"daub", &"linen", &"belt", &"daub"]
	for a: float in ELDERS:
		for s: int in [-1, 1]:
			arc(a, s, 13.0, 34.0, 47.0, fl, fl, hides[n], n % 2, 1.8)
			n += 1
	# behind the khan, before his mast: the great hanging on its beam, a ram's skull over it
	for sx: int in [-1, 1]:
		limb(Vector3(sx * 27, 0, -66), Vector3(sx * 27, 52, -66), 1.7, 1.5, &"rpaint", 0)
		disc(sx * 27, -66, 2.6, 52, 54, &"ochre", 1)
	limb(Vector3(-30, 49, -66), Vector3(30, 49, -66), 1.4, 1.4, &"rpaint", 2)
	bl(-23, 14, -66, 23, 49, -66, &"rug", 2)
	bl(-21, 16, -65, 21, 47, -65, &"rug", 1)
	bl(-18, 19, -64, 18, 44, -64, &"rug", 0)
	for sy: int in [-1, 1]:                                                              # the three rams' horns, two of them worked in gold
		for k in 26:
			var th := float(k) / 25.0 * TAU * 0.9
			var r := 8.0 - float(k) * 0.24
			var hx := sy * (9.0 - cos(th) * r)
			bl(int(round(hx)), 31 + int(round(sin(th) * r)), -63, int(round(hx)) + 1, 32 + int(round(sin(th) * r)), -63, &"ochre", 1)
	for fr in range(-22, 23, 3):
		bl(fr, 11, -66, fr, 13, -66, &"rug", 2)
	bl(-3, 50, -64, 3, 58, -62, &"linen", 0)
	bl(-2, 46, -63, 2, 50, -61, &"linen", 0)
	for q: int in [-1, 1]:
		bl(q * 2, 54, -61, q * 2, 55, -61, &"char")
		for k2 in 20:
			var th2 := float(k2) / 19.0 * TAU * 0.8
			var c := Vector2(9.0 - cos(th2) * 6.0, 55.0 + sin(th2) * (6.0 - float(k2) * 0.14))
			disc(q * int(round(c.x)), -63, 1.5 - float(k2) * 0.03, int(round(c.y)), int(round(c.y)) + 1, &"ligger", 0)
	# the back: iron-bound chests, rolled carpets, a bow and its quiver on the pole
	chest(-46, 1, -76, 11, 6)
	bl(-54, 12, -80, -38, 14, -72, &"rug", 0)
	chest(-20, 1, -80, 9, 5)
	for r2: Array in [[40, 4, 0], [49, 4, 1], [44, 11, 2]]:
		limb(Vector3(int(r2[0]), int(r2[1]) + 1, -84), Vector3(int(r2[0]), int(r2[1]) + 1, -67), 3.7, 3.7, &"rug", int(r2[2]))
		limb(Vector3(int(r2[0]), int(r2[1]) + 1, -66), Vector3(int(r2[0]), int(r2[1]) + 1, -66), 2.0, 2.0, &"rug", posmod(int(r2[2]) + 2, 3))
	# left: the tallies, knotted cords on a rail, a cord a year
	for z2: int in [-58, -26]:
		limb(Vector3(-74, 0, z2), Vector3(-74, 32, z2), 1.3, 1.2, &"wood", 0)
	limb(Vector3(-74, 31, -60), Vector3(-74, 31, -24), 1.2, 1.2, &"wood", 2)
	for k3 in 13:
		var z3 := -55 + k3 * 2 + k3 / 5
		var low := 7 + int(chance(k3, 3, 55) * 12.0)
		var hue := int(chance(k3, 4, 56) * 3.0)
		bl(-74, low, z3, -74, 30, z3, &"rug" if k3 % 3 else &"rope", hue)
		for k4 in 3:
			bl(-75, low + 2 + k4 * 5 + k3 % 3, z3, -73, low + 3 + k4 * 5 + k3 % 3, z3, &"rug" if k3 % 3 else &"rope", hue)
	# right: first milk in its skin on three legs, bowls on a low board
	for v: Vector2 in [Vector2(-6, 5), Vector2(6, 5), Vector2(0, -7)]:
		limb(Vector3(76 + v.x, 0, -46 + v.y), Vector3(76 - v.x * 0.1, 39, -46 - v.y * 0.1), 1.1, 1.0, &"wood", 0)
	for y3 in range(13, 31):
		disc(76, -46, 5.6 * sqrt(maxf(1.0 - pow(absf(float(y3) - 19.0) / 12.0, 2.0), 0.04)), y3, y3, &"belt", 0 if y3 < 28 else 1)
	bl(76, 30, -46, 76, 38, -46, &"rope", 0)
	bl(70, 1, -26, 82, 5, -14, &"oak", 1)
	bl(69, 6, -27, 83, 6, -13, &"plank", 2)
	for b: Vector2i in [Vector2i(73, -23), Vector2i(79, -20), Vector2i(74, -17)]:
		disc(b.x, b.y, 1.9, 7, 8, &"linen", 0)
	# along the walls: a saddle on its rail, shields taken and given, a drum
	limb(Vector3(80, 0, 14), Vector3(80, 15, 14), 1.3, 1.3, &"wood", 0)
	limb(Vector3(80, 0, 34), Vector3(80, 15, 34), 1.3, 1.3, &"wood", 0)
	limb(Vector3(80, 15, 12), Vector3(80, 15, 36), 1.3, 1.3, &"wood", 0)
	bl(75, 9, 19, 85, 17, 29, &"rug", 1)
	bl(76, 18, 19, 84, 19, 29, &"belt", 0)
	bl(78, 20, 18, 82, 24, 19, &"rpaint", 0)
	bl(78, 20, 28, 82, 22, 29, &"rpaint", 0)
	disc(-78, 56, 8.0, 1, 12, &"rpaint", 1)
	disc(-78, 56, 8.4, 11, 12, &"rope", 0)
	disc(-78, 56, 7.4, 13, 13, &"linen", 0)
	limb(Vector3(-83, 14, 53), Vector3(-74, 14, 58), 0.6, 0.6, &"wood", 2)
	chest(76, 1, 58, 5, 9)
	bl(71, 12, 51, 81, 14, 65, &"rug", 2)
	# lamps of horn on the masts and at the way in
	for s4: int in [-1, 1]:
		limb(Vector3(s4 * 70, 40, -6), Vector3(s4 * 60, 42, -6), 0.8, 0.8, &"iron")
		bl(s4 * 60, 38, -6, s4 * 60, 41, -6, &"iron")
		bl(s4 * 58, 32, -8, s4 * 62, 37, -4, &"pane", 0)
		bl(s4 * 57, 38, -9, s4 * 63, 38, -3, &"iron")
		bl(s4 * 57, 31, -9, s4 * 63, 31, -3, &"iron")
