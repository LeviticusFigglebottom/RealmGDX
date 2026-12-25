class_name CottageBuilder
extends RefCounted
## A timber-framed, thatched medieval cottage, designed frame-first.
##
## The frame is the design: every wall is a row of 14-voxel bays between 2-voxel posts, with a sill
## beam, mid rail and wall plate. Openings (windows, door) are assigned to bays, so every opening is
## bounded by real timbers; timbers stand one voxel proud of the plaster so the structure reads in light.
##
## Wall-local coordinates: u runs along the wall, h is height above the floor line (y0), d is depth
## out of the wall plane (+1 = outside, -1 = inside).
##
##   h 41-42 wall plate   (roof thatch sits directly on it)
##   h 26-40 upper panel  (one central stud per bay)
##   h 24-25 mid rail     (window heads)
##   h  9-23 lower panel  (windows, braces)
##   h  7-8  sill beam
##   h  0-6  stone plinth

const BAY := 16          # post spacing (2-voxel post + 14-voxel bay)
const PLATE := 42        # wall plate top (h)
const EAVE := 7          # eave overhang past the long walls
const VERGE := 5         # roof overhang past the gables
const THATCH := 4        # thatch thickness

var vol: VoxelVolume
var pal: VoxelPalette
var x0: int
var x1: int
var z0: int
var z1: int
var y0: int
var wall_top: int
var anchors := {}


func _init(volume: VoxelVolume, palette: VoxelPalette, box: Dictionary, floor_y: int) -> void:
	vol = volume
	pal = palette
	x0 = box.x0
	x1 = box.x1
	z0 = box.z0
	z1 = box.z1
	y0 = floor_y
	wall_top = y0 + PLATE


func build() -> void:
	# Interior first (floor + hollow), so walls can recess glass and the door into it.
	_fill(Vector3i(x0 + 1, y0 - 8, z0 + 1), Vector3i(x1 - 1, y0 + 6, z1 - 1), func(x: int, y: int, z: int) -> int:
		return pal.pick(&"plank", x, 0, z / 3) if y == y0 + 6 else pal.groups[&"found"][1])
	_fill(Vector3i(x0 + 1, y0 + 7, z0 + 1), Vector3i(x1 - 1, wall_top + 30, z1 - 1), func(_x: int, _y: int, _z: int) -> int: return 0)

	var front := ["window", "brace_r", "door", "window"]          # south, faces the path
	var back := ["brace_l", "window", "window", "brace_r"]
	_wall(Vector3i(x0, y0, z1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), x1 - x0, front)
	_wall(Vector3i(x0, y0, z0), Vector3i(1, 0, 0), Vector3i(0, 0, -1), x1 - x0, back)
	_wall(Vector3i(x0, y0, z0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), z1 - z0, ["brace_l", "window", "brace_r"])
	_wall(Vector3i(x1, y0, z0), Vector3i(0, 0, 1), Vector3i(1, 0, 0), z1 - z0, ["brace_l", "plain", "brace_r"])
	for c: Vector2i in [Vector2i(x0 - 1, z0 - 1), Vector2i(x1 + 1, z0 - 1), Vector2i(x0 - 1, z1 + 1), Vector2i(x1 + 1, z1 + 1)]:
		for h in range(-6, PLATE + 1):  # outer corner of the proud corner posts / plinth
			vol.set_voxel(c.x, y0 + h, c.y, _ashlar(c.x, y0 + h, c.y) if h <= 6 else _timber(c.x, y0 + h, c.y, true))

	_gable(x0, -1)
	_gable(x1, 1)
	_roof()
	_chimney()
	_door_dressing()


# ---------- helpers ----------

func _fill(a: Vector3i, b: Vector3i, f: Callable) -> void:
	for y in range(a.y, b.y + 1):
		for z in range(a.z, b.z + 1):
			for x in range(a.x, b.x + 1):
				vol.set_voxel(x, y, z, f.call(x, y, z))


# Timber with grain along its length: vertical members streak vertically, horizontal ones horizontally.
func _timber(x: int, y: int, z: int, vertical: bool) -> int:
	var g: Array = pal.groups[&"oak"]
	var n := VoxelVolume.hash3(x, (y / 5) if vertical else y, z) if vertical else VoxelVolume.hash3(x / 5, y, z / 5)
	return g[0 if n > 0.75 else (2 if n < 0.12 else 1)]


func _ashlar(x: int, y: int, z: int) -> int:
	return Masonry.ashlar(pal, x, y, z)


func _plaster(x: int, y: int, z: int) -> int:
	return pal.ppick(&"plast", x, y, z, 8.0)


func _roof_top(z: int) -> int:
	var k := mini(z - (z0 - EAVE), (z1 + EAVE) - z)
	return wall_top - 3 + k


func _post_at(u: int, length: int) -> bool:
	return u <= 1 or u >= length - 1 or posmod(u, BAY) <= 1


# ---------- walls ----------

func _wall(origin: Vector3i, along: Vector3i, out: Vector3i, length: int, bays: Array) -> void:
	var at := func(u: int, h: int, d: int) -> Vector3i: return origin + along * u + Vector3i(0, h, 0) + out * d
	for u in range(0, length + 1):
		var bay := clampi((u - 2) / BAY, 0, bays.size() - 1)
		var a := bay * BAY + 2
		var b := a + BAY - 3
		var kind: String = bays[bay]
		for h in range(-6, PLATE + 1):
			var p: Vector3i = at.call(u, h, 0)
			var q: Vector3i = at.call(u, h, 1)
			if h <= 6:
				if not (kind == "door" and h >= 5 and u >= a and u <= b):
					vol.set_voxel(p.x, p.y, p.z, _ashlar(p.x, p.y, p.z))
					vol.set_voxel(q.x, q.y, q.z, _ashlar(q.x, q.y, q.z))
				continue
			var cell := _wall_cell(u, h, a, b, length, kind)
			match cell:
				"timber", "timber_v":
					var t := _timber(p.x, p.y, p.z, cell == "timber_v")
					vol.set_voxel(p.x, p.y, p.z, t)
					vol.set_voxel(q.x, q.y, q.z, t)
				"jamb":  # thin frame flush with the plaster
					vol.set_voxel(p.x, p.y, p.z, _timber(p.x, p.y, p.z, true))
				"glass":
					vol.set_voxel(p.x, p.y, p.z, 0)
					var r: Vector3i = at.call(u, h, -1)
					vol.set_voxel(r.x, r.y, r.z, _pane(u - a, h))
				"door":
					vol.set_voxel(p.x, p.y, p.z, 0)
					var r: Vector3i = at.call(u, h, -1)
					vol.set_voxel(r.x, r.y, r.z, _door_plank(u - a, h))
				_:
					vol.set_voxel(p.x, p.y, p.z, _plaster(p.x, p.y, p.z))
		if kind == "window" and u == (a + b) / 2:  # lit-window light source, just outside the glass
			if not anchors.has(&"windows"):
				anchors[&"windows"] = []
			anchors[&"windows"].append([at.call(u, 16, 6), out])
		if kind == "window" and u >= a - 1 and u <= b + 1:  # projecting sill + flower box
			for d: int in [1, 2]:
				var s: Vector3i = at.call(u, 11, d)
				vol.set_voxel(s.x, s.y, s.z, _timber(s.x, s.y, s.z, false))
			if u >= a and u <= b:
				for d in range(1, 4):
					for h: int in [12, 13]:
						var f: Vector3i = at.call(u, h, d)
						var edge: bool = d == 3 or u == a or u == b or h == 12
						vol.set_voxel(f.x, f.y, f.z, pal.pick(&"plank", f.x, h, f.z) if edge else pal.groups[&"dirt"][1])
				var top: Vector3i = at.call(u, 14, 2)
				var hv := VoxelVolume.hash3(top.x, 3, top.z)
				if hv > 0.25:
					vol.set_voxel(top.x, top.y, top.z, pal.pick(&"flower", top.x, 0, top.z) if hv > 0.62 else pal.pick(&"leaf", top.x, 1, top.z))
				if hv > 0.8:
					var t2: Vector3i = at.call(u, 15, 2)
					vol.set_voxel(t2.x, t2.y, t2.z, pal.pick(&"leaf", t2.x, 2, t2.z))


func _wall_cell(u: int, h: int, a: int, b: int, length: int, kind: String) -> String:
	if _post_at(u, length):
		return "timber_v"
	if h <= 8 and not (kind == "door"):
		return "timber"                                  # sill beam
	if h >= PLATE - 1:
		return "timber"                                  # wall plate
	match kind:
		"door":
			if h >= 33 and h <= 34:
				return "timber"                          # door head
			if h <= 32:
				return "jamb" if (u == a or u == b) else "door"
			return "timber_v" if (u == a + 6 or u == a + 7) else "plaster"
		"window":
			if h >= 12 and h <= 23:
				return "timber_v" if (u == a + 4 or u == a + 9) else "glass"  # three lights, two mullions
	if h == 24 or h == 25:
		return "timber"                                  # mid rail
	if h >= 26:
		return "timber_v" if (u == a + 6 or u == a + 7) else "plaster"
	if kind == "brace_l" or kind == "brace_r":
		var t := (h - 9) / 14.0
		var bu := a + roundi(t * (b - a - 1)) if kind == "brace_l" else b - 1 - roundi(t * (b - a - 1))
		if u == bu or u == bu + 1:
			return "timber"
	return "plaster"


# Leaded glazing: diamond quarries in lead cames.
func _pane(lu: int, h: int) -> int:
	if posmod(lu + h, 4) == 0 or posmod(lu - h, 4) == 0:
		return pal.groups[&"lead"][0]
	return pal.groups[&"pane"][posmod(lu + h, 8) / 4]


func _door_plank(lu: int, h: int) -> int:
	if (h >= 12 and h <= 13 or h >= 27 and h <= 28) and lu <= 9:
		return pal.groups[&"iron"][0]                    # strap hinges
	if lu == 10 and h == 20:
		return pal.groups[&"iron"][1]                    # ring pull
	var plank := (lu - 1) / 3
	if (lu - 1) % 3 == 2:
		return pal.groups[&"plank"][1]                   # plank joint
	return pal.groups[&"plank"][[0, 2, 0, 2][plank % 4]]


# ---------- gables + roof ----------

func _gable(gx: int, out: int) -> void:
	var zc := (z0 + z1) / 2.0
	for z in range(z0, z1 + 1):
		var u := z - z0
		var under := _roof_top(z) - THATCH  # first voxel below the thatch
		for y in range(wall_top + 1, under + 1):
			var hg := y - wall_top
			var cell := "plaster"
			if y >= under - 1:
				cell = "timber"                           # raking rafter along the roof line
			elif hg == 14 or hg == 15:
				cell = "timber"                           # collar beam
			elif absf(z + 0.5 - zc) <= 1.0 and hg > 15:
				cell = "timber_v"                         # king post
			elif hg <= 13 and (posmod(u, BAY) <= 1):
				cell = "timber_v"                         # studs continue the posts below
			elif hg >= 4 and hg <= 11 and u >= 20 and u <= 29:
				cell = "timber_v" if (u == 24 or u == 25) else "glass"
			elif hg == 12 and u >= 20 and u <= 29:
				cell = "timber"                           # gable window head
			var p := Vector3i(gx, y, z)
			var q := Vector3i(gx + out, y, z)
			match cell:
				"timber", "timber_v":
					var t := _timber(gx, y, z, cell == "timber_v")
					vol.set_voxel(p.x, p.y, p.z, t)
					vol.set_voxel(q.x, q.y, q.z, t)
				"glass":
					vol.set_voxel(p.x, p.y, p.z, 0)
					vol.set_voxel(gx - out, y, z, _pane(u - 20, hg))
				_:
					vol.set_voxel(p.x, p.y, p.z, _plaster(gx, y, z))
		if u >= 19 and u <= 30:  # gable window sill
			for d: int in [1, 2]:
				vol.set_voxel(gx + out * d, wall_top + 3, z, _timber(gx, wall_top + 3, z, false))


func _roof() -> void:
	var zc := (z0 + z1) / 2.0
	for z in range(z0 - EAVE, z1 + EAVE + 1):
		var k := mini(z - (z0 - EAVE), (z1 + EAVE) - z)
		var top := _roof_top(z)
		for x in range(x0 - VERGE, x1 + VERGE + 1):
			var verge := x == x0 - VERGE or x == x1 + VERGE
			for t in range(0, THATCH + (1 if verge else 0)):
				var y := top - t
				var id: int
				var g: Array = pal.groups[&"straw"]
				if k == 0:
					id = g[0] if t < THATCH - 1 else g[1]   # fresh-cut eave lip
				elif verge:
					id = g[2]                               # rolled verge edge
				else:
					# Courses parallel to the eaves: a darker line every 5 steps, soft patches between.
					var course := posmod(k, 5) == 0 and t == 0
					var n := VoxelVolume.value_noise(x / 9.0, k / 3.0, 17) * 0.75 + VoxelVolume.hash3(x, y, z) * 0.35
					id = g[3] if course else g[mini(2, int(n * 3.0))]
				vol.set_voxel(x, y, z, id)
		# Rafters under the eave overhang, one under every post and stud line.
		if z < z0 or z > z1:
			for x in range(x0, x1 + 1):
				if posmod(x - x0, BAY / 2) <= 1:
					vol.set_voxel(x, top - THATCH, z, _timber(x, top, z, false))
		# Barge boards under the verges.
		for x: int in [x0 - VERGE + 1, x1 + VERGE - 1]:
			for t: int in [THATCH, THATCH + 1]:
				vol.set_voxel(x, top - t, z, _timber(x, top - t, z, false))
	# Ridge: a raised, darker cap with a scalloped lower edge and crossed hazel liggers.
	var apex := _roof_top(int(zc))
	for z in range(z0 - EAVE, z1 + EAVE + 1):
		var dz := absf(z + 0.5 - (zc + 0.5))
		if dz > 7.0:
			continue
		var top := _roof_top(z)
		for x in range(x0 - VERGE, x1 + VERGE + 1):
			var scallop := posmod(x - x0, 6) < 3
			if dz > 5.0 and not scallop:
				continue
			var lift := 1 if dz > 2.0 else 2
			for y in range(top + 1, top + lift + 1):
				var lig := (dz >= 3.0 and dz <= 4.0) or (posmod(x + int(dz), 6) == 0 and dz < 3.0)
				vol.set_voxel(x, y, z, pal.groups[&"ligger"][0] if lig and y == top + lift else pal.pick(&"ridge", x, y, z))
	anchors[&"apex"] = apex


func _chimney() -> void:
	# External stone stack on the east gable: wide breast, weathered shoulders, slim flue above the ridge.
	var zc := (z0 + z1) / 2
	var apex := _roof_top(zc) + 2
	var top := apex + 9
	for y in range(y0 - 6, top + 1):
		var h := y - y0
		var half: int
		var depth: int
		if h < 20:
			half = 7; depth = 8
		elif h < 26:
			var s := h - 20
			half = 7 - s / 2; depth = 8 - s / 2
		else:
			half = 4; depth = 5
		if y >= top - 2:
			half += 1; depth += 1                        # corbelled cap
		for z in range(zc - half, zc + half + 2):
			for x in range(x1 + 2, x1 + 2 + depth):
				var flue := y >= top - 3 and z >= zc - 1 and z <= zc + 2 and x >= x1 + 3 and x <= x1 + 4
				vol.set_voxel(x, y, z, 0 if flue else _ashlar(x, y, z))
		# Clear thatch where the stack passes through the verge.
		if h >= 26:
			for z in range(zc - half, zc + half + 2):
				for x in range(x1, x1 + 2):
					if y > wall_top:
						vol.set_voxel(x, y, z, _ashlar(x, y, z))
	anchors[&"chimney"] = Vector3i(x1 + 4, top + 1, zc)


func _door_dressing() -> void:
	# The door is in bay 2 of the front wall. Stone steps, and a lantern on the right-hand post.
	var a := x0 + 2 * BAY + 2
	var b := a + BAY - 3
	for x in range(a - 1, b + 2):
		for z in range(z1 + 1, z1 + 5):
			for y in range(y0 - 6, y0 + 7):
				var step := y <= y0 + 6 - (3 if z >= z1 + 3 else 0)
				if step:
					vol.set_voxel(x, y, z, _ashlar(x, y, z))
	var lx := b + 2                                    # right-hand door post
	vol.set_voxel(lx, y0 + 31, z1 + 2, pal.groups[&"iron"][0])
	vol.set_voxel(lx, y0 + 31, z1 + 3, pal.groups[&"iron"][0])
	for y in range(y0 + 25, y0 + 31):
		for z: int in [z1 + 3, z1 + 4]:
			for x: int in [lx, lx + 1]:
				var cap := y == y0 + 25 or y == y0 + 30
				vol.set_voxel(x, y, z, pal.groups[&"iron"][1] if cap else pal.groups[&"lamp"][0])
	anchors[&"lamp"] = Vector3i(lx, y0 + 27, z1 + 4)
