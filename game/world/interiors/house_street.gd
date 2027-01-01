extends RefCounted
## What a finely worked house shows to the street (HouseLook.dress): its braces as the straight timbers they stand for, the sign of its trade
## on an iron arm by the door, and, while the trade is open, the shutter let down as a counter with its wares and the other propped over it.
## The sign and the braces belong to the house; the shutters are of the hours and go into `wares` (HouseLook). Coordinates are HouseLook's.

const Fine := preload("res://world/interiors/house_skin.gd")
const FineCraft := preload("res://world/grammar/fine_craft.gd")
const U := Vector3.UP
const OUT := Vector3.BACK              # the front looks to +z
const SIGNS := {"bakery": "_pretzel"}  # theme-lint: ok (a trade id)
const ARM := 46.0                      # the sign's arm over the sill: what hangs from it clears a tall man's head

var look: RefCounted                   # the HouseLook
var k: FineCraft
var straightened := 0                  # braces


func _init(p_look: RefCounted) -> void:
	look = p_look
	k = look.k


# ------------------------------------------------------------------ the walls

## Each flight of steps a brace stands for, seen from without, becomes lime and one timber before it. `top` is the last row read.
func braces(vol: VoxelVolume, skin: Fine, off: Vector3, top: int) -> void:
	var size := vol.get_size()
	var what: PackedByteArray = skin._what
	for side in 4:
		var n: Vector3 = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT][side]
		var along := Vector3.RIGHT if side < 2 else Vector3.BACK
		var wide := size.x if side < 2 else size.z
		var deep := size.z if side < 2 else size.x
		var planes := {}                                      # depth -> {(along, up): what}
		for y in range(1, mini(top, size.y)):
			for i in wide:
				for j in mini(deep, 40):
					var at := deep - 1 - j if side == 0 or side == 2 else j
					var id := vol.get_voxel(i, y, at) if side < 2 else vol.get_voxel(at, y, i)
					if id == 0:
						continue
					var w := int(what[id])
					if w == Fine.TIMBER or w == Fine.LIME:
						if not planes.has(at):
							planes[at] = {}
						planes[at][Vector2i(i, y)] = w
					break
		for at2: int in planes:
			var cells: Dictionary = planes[at2]
			if cells.size() < 200:
				continue
			var left := cells.duplicate()
			Fine._runs(left, Fine.TIMBER, true, Fine.POST)
			Fine._runs(left, Fine.TIMBER, false, Fine.RAIL)
			var back := at2 - 1 if side == 0 or side == 2 else at2 + 1      # the timbers stand a voxel proud of the lime
			var on := float(at2) + 0.5
			var o := (Vector3(0, 0, on) if side < 2 else Vector3(on, 0, 0)) + off
			var get_at := func(p: Vector2i, z: int) -> int: return vol.get_voxel(p.x, p.y, z) if side < 2 else vol.get_voxel(z, p.y, p.x)
			var put := func(p: Vector2i, z: int, id2: int) -> void:
				if side < 2:
					vol.set_voxel(p.x, p.y, z, id2)
				else:
					vol.set_voxel(z, p.y, p.x, id2)
			for c: Array in Fine._clumps(left, Fine.TIMBER):
				var lo := 9999
				var hi := -9999
				var lime := 0
				var held := true                                  # something is behind each of it
				for p: Vector2i in c:
					lo = mini(lo, p.y)
					hi = maxi(hi, p.y)
					held = held and int(get_at.call(p, back)) != 0
					for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var id3 := int(get_at.call(p + d, back))
						if lime == 0 and int(what[id3]) == Fine.LIME:
							lime = id3
				if c.size() < 10 or hi - lo < 6 or lime == 0 or not held:
					continue
				for p2: Vector2i in c:
					put.call(p2, at2, 0)
					put.call(p2, back, lime)
				skin._aslant("beam", o, along, n, c)
				straightened += 1


# ------------------------------------------------------------------ the sign

## `door`: the middle of its sill on the wall's face, in the prefab's voxels; `half` its half width.
func sign_of(trade: String, door: Vector3, half: float) -> void:
	if not SIGNS.has(trade):
		return
	var wall := door + Vector3.RIGHT * (half + 4.0) + U * ARM
	# the iron arm with its stay, and a curl at its end
	k.bar("wrought", wall, wall + OUT * 15.0, U, 0.32, 0.32)  # theme-lint: ok (a stuff to draw in)
	k.bar("wrought", wall - U * 2.4 + OUT * 0.15, wall + U * 2.8 + OUT * 0.15, OUT, 0.8, 0.2)  # theme-lint: ok (a stuff to draw in)
	var curl: Array[Vector3] = []
	for s in 9:
		var an := PI * 0.5 + TAU * 0.72 * float(s) / 8.0
		curl.append(wall + OUT * (15.0 + cos(an) * 1.1 * (1.0 - 0.05 * float(s))) + U * (-1.1 + sin(an) * 1.1))
	k.rod("wrought", curl, 0.2, 5)  # theme-lint: ok (a stuff to draw in)
	var stay: Array[Vector3] = []
	for s2 in 7:
		var f := float(s2) / 6.0
		stay.append(wall + OUT * (0.3 + 9.0 * f) + U * (6.0 * (1.0 - f) * (1.0 - f) + 0.2))
	k.rod("wrought", stay, 0.22, 5)  # theme-lint: ok (a stuff to draw in)
	var c := wall + OUT * 8.6 - U * 8.0
	for e: float in [-4.0, 4.0]:
		k.rod("wrought", [wall + OUT * (8.6 + e), c + OUT * e + U * 5.6], 0.16, 4)  # theme-lint: ok (a stuff to draw in)
	_board(c)
	for s3: float in [-1.0, 1.0]:
		call(StringName(SIGNS[trade]), c + Vector3.RIGHT * s3 * 0.55, Vector3.RIGHT * s3)


## Three boards in a frame, painted.
func _board(c: Vector3) -> void:
	for i in 3:
		var y := -3.6 + 3.6 * float(i)
		k.bar("red", c + OUT * -5.6 + U * y, c + OUT * 5.6 + U * y, U, 0.42, 1.76, {"segs": 2})
	for s: float in [-1.0, 1.0]:
		k.bar("beam", c + OUT * -6.4 + U * 5.7 * s, c + OUT * 6.4 + U * 5.7 * s, U, 0.75, 0.5, {"segs": 2})
		k.bar("beam", c + OUT * 5.9 * s - U * 5.6, c + OUT * 5.9 * s + U * 5.6, OUT, 0.7, 0.5, {"segs": 2})


## The bakers' own: one rope of dough, its ends laid over each other and over the bow.
func _pretzel(c: Vector3, n: Vector3) -> void:
	var half: Array[Vector2] = [Vector2(-0.58, -0.66), Vector2(-0.3, -0.3), Vector2(0.0, 0.02), Vector2(0.2, 0.34), Vector2(0.48, 0.66), Vector2(0.8, 0.6), Vector2(0.97, 0.26), Vector2(0.9, -0.16), Vector2(0.66, -0.55), Vector2(0.33, -0.8), Vector2(0.0, -0.88)]
	var all: Array[Vector2] = half.duplicate()
	for i in range(half.size() - 2, -1, -1):
		all.append(Vector2(-half[i].x, half[i].y))
	for i2 in all.size() - 1:
		var mid := absf(float(i2) + 0.5 - float(all.size() - 1) * 0.5) / (float(all.size() - 1) * 0.5)
		var r := lerpf(0.98, 0.5, smoothstep(0.35, 1.0, mid))
		var over := 0.35 if i2 < 3 else 0.0                     # the one end lies on the other
		k.rod("crust", [c + OUT * all[i2].x * 4.3 + U * all[i2].y * 4.3 + n * over, c + OUT * all[i2 + 1].x * 4.3 + U * all[i2 + 1].y * 4.3 + n * over], r, 7, 1.25)
	for g in 7:                                              # salt
		var an := PI * (1.1 + 0.8 * float(g) / 6.0)
		k.rod("milk", [c + OUT * cos(an) * 3.7 + U * (sin(an) * 3.5 - 0.1) + n * 0.8, c + OUT * cos(an) * 3.7 + U * (sin(an) * 3.5 + 0.35) + n * 0.85], 0.17, 4)


# ------------------------------------------------------------------ the shop's window

## Lower shutter down on its chains, upper one propped up against rain and sun. `w` is a window as HouseSkin.panes() tells it, `face` the
## front's z. Returns the counter's box, that one cannot walk through it.
func counter(w: Array, face: float) -> AABB:
	var c: Vector3 = w[0]
	var half := float(w[2]) + 0.9
	var sill := c.y - float(w[3]) - 0.6
	var head := c.y + float(w[3]) + 0.6
	var l := Vector3(c.x - half, sill, face + 0.4)
	var along := Vector3.RIGHT
	for i in 3:
		k.bar("pale", l + OUT * (1.6 + 3.1 * float(i)), l + OUT * (1.6 + 3.1 * float(i)) + along * half * 2.0, U, 1.48, 0.42, {"segs": 2})
	for x: float in [1.6, half * 2.0 - 1.6]:
		k.bar("beam", l + along * x - U * 0.8, l + along * x - U * 0.8 + OUT * 8.8, U, 0.7, 0.4)
		k.bar("beam", l + along * x - U * 7.0, l + along * x - U * 1.1 + OUT * 7.0, along, 0.45, 0.45)
		k.rod("wrought", [l + along * x + OUT * 8.6, Vector3(l.x + x, sill + 9.0, face + 0.3)], 0.16, 4)  # theme-lint: ok (a stuff to draw in)
	# the upper leaf
	var up := Vector3(c.x - half, head, face + 0.4)
	var way := (OUT * 7.6 + U * 2.6).normalized()
	for i2 in 3:
		k.bar("pale", up + way * (1.5 + 2.8 * float(i2)), up + way * (1.5 + 2.8 * float(i2)) + along * half * 2.0, way.cross(along), 1.34, 0.36, {"segs": 2})
	for x2: float in [1.2, half * 2.0 - 1.2]:
		k.bar("beam", up + along * x2 + way * 7.6 - U * 0.3, Vector3(up.x + x2, head - 8.0, face + 0.3), along, 0.34, 0.34)
	# a cloth, and what was baked before light
	look._a = along
	look._d = -OUT
	look._o = l + OUT * 9.2 + U * 0.45
	look.h._spread("linen", look._at(0.8, 1.0, 0.1), along, -OUT, half * 2.0 - 7.4, 6.6, 1.8, 3.0)
	var n := int((half * 2.0 - 7.0) / 4.0)
	for i3 in n:
		look._loaf(look._at(3.0 + 4.0 * float(i3), 5.6, 0.25), 1.8, along, k.between(0.9, 1.15))
		look._round(look._at(3.0 + 4.0 * float(i3), 2.4, 0.25), 1.55, k.between(0.9, 1.15))
	var b: Vector3 = look._at(half * 2.0 - 3.3, 3.8, 0.0)
	k.turned("straw", b, U, [Vector2(1.9, 0.0), Vector2(2.6, 1.9), Vector2(2.7, 2.1), Vector2(2.3, 2.0), Vector2(1.7, 0.8), Vector2(0.0, 0.7)], 12, 0.2)
	for r in 6:
		var an := TAU * float(r) / 5.0
		look.h._lump("crust", b + (Vector3(cos(an), 0, sin(an)) * 1.35 if r < 5 else Vector3.ZERO) + U * (1.9 if r < 5 else 2.7), Vector3(0.95, 0.75, 0.95), 1.0, 0.0, k.between(1.0, 1.25), 4, 8)
	return AABB(Vector3(l.x, sill - 1.0, face), Vector3(half * 2.0, 1.5, 9.6))
