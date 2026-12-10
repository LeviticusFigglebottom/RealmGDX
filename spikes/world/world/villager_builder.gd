class_name VillagerBuilder
extends RefCounted
## Original villager in Barony's style: sculpted parts at Barony's part sizes (legs 3x9x5, torso 11x11x6,
## arms 2x8x4, head 7x8x7; x = width, y = height, z = depth), rounded corners and form shading
## (lit front, shadowed sides, back and undersides). Faces +z. Arms sit inside the shoulder caps.
##
## Figure grid: 13 wide (x), 26 tall (y), 8 deep (z). Centre line x = 6.

var pal: VoxelPalette
var v := VoxelVolume.new()


func _init(palette: VoxelPalette) -> void:
	pal = palette


func build() -> VoxelVolume:
	v.create(Vector3i(13, 26, 8))
	pal.apply_to(v)
	_legs()
	_torso()
	_arms()
	_head()
	return v


# Shade index for a voxel inside a part's box: 0 = lit, rising toward shadow.
func _shade(x: int, y: int, z: int, b: AABB, levels: int) -> int:
	var x0 := int(b.position.x)
	var x1 := int(b.end.x) - 1
	var y0 := int(b.position.y)
	var z0 := int(b.position.z)
	var z1 := int(b.end.z) - 1
	var s := 1
	if x == x0 or x == x1:
		s += 1
	if z == z0:
		s += 1
	if y == y0:
		s += 1
	if z == z1 and absf(x - (x0 + x1) / 2.0) <= (x1 - x0) * 0.3:
		s -= 1
	# Only darker variation; lighter jitter reads as specks.
	if VoxelVolume.hash3(x * 3 + 1, y * 5 + 2, z * 7 + 3) > 0.9:
		s += 1
	return clampi(s, 0, levels - 1)


func _tone(group: StringName, x: int, y: int, z: int, b: AABB) -> int:
	var g: Array = pal.groups[group]
	return g[_shade(x, y, z, b, g.size())]


# True on a box corner where three outer edges meet (removed to round the part).
static func _corner(x: int, y: int, z: int, b: AABB) -> bool:
	var ex := x == int(b.position.x) or x == int(b.end.x) - 1
	var ey := y == int(b.position.y) or y == int(b.end.y) - 1
	var ez := z == int(b.position.z) or z == int(b.end.z) - 1
	return ex and ey and ez


func _legs() -> void:
	for x0 in [3, 7]:
		var b := AABB(Vector3(x0, 0, 1), Vector3(3, 9, 5))
		for y in 9:
			for z in range(1, 6):
				for x in range(x0, x0 + 3):
					if y >= 3 and _corner(x, y, z, b):
						continue
					var id: int
					if y <= 1:
						id = _tone(&"boot", x, y, z, b)
					elif y == 2:
						id = pal.groups[&"boot"][2]  # boot cuff
					else:
						id = _tone(&"trous", x, y, z, b)
						if x == x0 + (2 if x0 == 3 else 0):  # inner leg in shadow
							id = pal.groups[&"trous"][2]
					v.set_voxel(x, y, z, id)
			# Boot toes reach forward.
		for x in range(x0, x0 + 3):
			v.set_voxel(x, 0, 6, pal.groups[&"boot"][1])
			v.set_voxel(x, 1, 6, pal.groups[&"boot"][0] if x == x0 + 1 else pal.groups[&"boot"][1])


func _torso() -> void:
	var b := AABB(Vector3(1, 8, 1), Vector3(11, 11, 6))
	for y in range(8, 19):
		for z in range(1, 7):
			for x in range(1, 12):
				# Waist tapers; shoulders round over; hem flares at the bottom.
				var waist := y >= 9 and y <= 12 and (x == 1 or x == 11)
				var shoulder_top := y == 18 and (x <= 2 or x >= 10 or z == 1 or z == 6)
				if waist or shoulder_top or _corner(x, y, z, b):
					continue
				var id := _tone(&"tunic", x, y, z, b)
				if y == 8:
					id = pal.groups[&"tunic"][2]  # hem
				elif y == 9 or y == 10:
					id = pal.groups[&"belt"][0] if z == 6 else pal.groups[&"belt"][1]
				elif z == 6 and (x == 4 or x == 8) and y >= 11 and y <= 15:
					id = pal.groups[&"tunic"][2]  # cloth folds
				v.set_voxel(x, y, z, id)
	# Belt buckle.
	v.set_voxel(6, 9, 6, pal.groups[&"iron"][1])
	v.set_voxel(6, 10, 6, pal.groups[&"iron"][0])
	# Open collar: skin V with a darker trim around it.
	for p in [Vector2i(5, 17), Vector2i(6, 17), Vector2i(7, 17), Vector2i(6, 16), Vector2i(5, 18), Vector2i(6, 18), Vector2i(7, 18)]:
		v.set_voxel(p.x, p.y, 6, pal.groups[&"skin"][1])
	for p in [Vector2i(4, 17), Vector2i(8, 17), Vector2i(5, 16), Vector2i(7, 16), Vector2i(6, 15)]:
		v.set_voxel(p.x, p.y, 6, pal.groups[&"tunic"][2])


func _arms() -> void:
	# Each arm overlaps the torso's outer column, so it hangs from inside the shoulder cap.
	for x0 in [0, 11]:
		var b := AABB(Vector3(x0, 10, 2), Vector3(2, 8, 4))
		for y in range(10, 18):
			for z in range(2, 6):
				for x in range(x0, x0 + 2):
					var outer := x == (0 if x0 == 0 else 12)
					if outer and y == 17 and (z == 2 or z == 5):
						continue  # rounded shoulder
					var id: int
					if y <= 12:
						if y == 10 and (z == 2 or z == 5):
							continue  # fist rounds off
						id = _tone(&"skin", x, y, z, b)
					elif y == 13:
						id = pal.groups[&"tunic"][2]  # sleeve cuff
					else:
						id = _tone(&"tunic", x, y, z, b)
					v.set_voxel(x, y, z, id)


func _head() -> void:
	var b := AABB(Vector3(3, 18, 0), Vector3(7, 8, 7))
	var skin: Array = pal.groups[&"skin"]
	var hair: Array = pal.groups[&"hair"]
	for y in range(18, 26):
		for z in range(0, 7):
			for x in range(3, 10):
				if _corner(x, y, z, b):
					continue
				if y == 18 and (z <= 1 or x == 3 or x == 9):
					continue  # jaw narrows toward the neck
				if y == 25 and (x == 3 or x == 9 or z == 0 or z == 6):
					continue  # crown rounds over
				if (y == 24 or y == 19) and (x == 3 or x == 9) and (z == 0 or z == 6):
					continue  # soften the vertical edges
				var id := _tone(&"skin", x, y, z, b)
				var top := y >= 24
				var back := z <= 1 and y >= 20
				var sides := (x == 3 or x == 9) and y >= 22 and z <= 4
				if top or back or sides:
					id = hair[2] if (z == 0 or x == 3 or x == 9) else hair[VoxelVolume.hash3(x, y, z) > 0.6 as int]
				v.set_voxel(x, y, z, id)
	# Fringe over the brow.
	for x in range(4, 9):
		v.set_voxel(x, 24, 6, hair[1])
	v.set_voxel(4, 23, 6, hair[1])
	v.set_voxel(8, 23, 6, hair[1])
	# Brow ridge, eyes (white + iris), nose, mouth, short beard.
	for x in [4, 5, 7, 8]:
		v.set_voxel(x, 22, 6, skin[2])
	v.set_voxel(4, 21, 6, pal.groups[&"eye"][1])
	v.set_voxel(5, 21, 6, pal.groups[&"eye"][0])
	v.set_voxel(7, 21, 6, pal.groups[&"eye"][0])
	v.set_voxel(8, 21, 6, pal.groups[&"eye"][1])
	v.set_voxel(6, 21, 6, skin[1])
	v.set_voxel(6, 20, 7, skin[1])   # nose tip
	v.set_voxel(6, 21, 7, skin[0])   # nose bridge catches the light
	v.set_voxel(6, 20, 6, skin[2])
	for x in range(4, 9):
		v.set_voxel(x, 18, 6, hair[1])  # beard along the jaw
	v.set_voxel(4, 19, 6, hair[1])
	v.set_voxel(8, 19, 6, hair[1])
	v.set_voxel(5, 19, 6, skin[3])   # mouth
	v.set_voxel(6, 19, 6, skin[3])
	v.set_voxel(7, 19, 6, skin[3])
	for z in range(2, 6):
		v.set_voxel(3, 18, z, hair[2])
		v.set_voxel(9, 18, z, hair[2])
	# Ears.
	for side in [2, 10]:
		v.set_voxel(side, 20, 3, skin[2])
		v.set_voxel(side, 21, 3, skin[1])
		v.set_voxel(side, 21, 4, skin[2])
