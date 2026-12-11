class_name VillagerBuilder
extends RefCounted
## Original villager in Barony's style: sculpted parts at Barony's part sizes (legs 3x9x5, torso 11x11x6,
## arms 2x8x4, head 7x8x7; x = width, y = height, z = depth), rounded corners and form shading
## (lit front, shadowed sides, back and undersides). Faces +z. Arms sit inside the shoulder caps.
##
## Built from an NpcLook: leg and torso heights, the garment/skin/hair ramps, hair style, beard, brows,
## collar, buckle, apron and hat are plan fields. NpcLook.from_reference_villager() (the default) is the
## original figure byte-for-byte (tools/golden.gd).
##
## Reference figure grid: 13 wide (x), 26 tall (y), 8 deep (z). Centre line x = 6.

var pal: VoxelPalette
var look: NpcLook
var v := VoxelVolume.new()
# Heights derived from the look (reference: legs 0..8, torso 8..18, head 18..25).
var _ty := 8          # torso base (the hem)
var _tt := 18         # torso top (shoulders); the head's base row
var _hb := 18
var _skin_shift := 0


## `palette` = null builds the palette the look was made for (`look.kit`; "" = overworld).
func _init(palette: VoxelPalette, npc_look: NpcLook = null) -> void:
	look = npc_look if npc_look != null else NpcLook.from_reference_villager()
	pal = palette if palette != null else VoxelPalette.new(look.kit if look.kit != &"" else &"overworld")


func build() -> VoxelVolume:
	var leg_h: int = look.dim(&"leg_h", 9)
	var torso_h: int = look.dim(&"torso_h", 11)
	_ty = leg_h - 1
	_tt = _ty + torso_h - 1
	_hb = _tt
	_skin_shift = look.feature(&"skin_shift", 0)
	var hat: StringName = look.acc(&"hat", &"")
	v.create(Vector3i(13, _hb + 8 + (0 if hat == &"" else 2), 8))
	pal.apply_to(v)
	_legs(leg_h)
	_torso(torso_h)
	_arms()
	_head()
	if look.acc(&"apron", &"") != &"":
		_apron()
	if hat != &"":
		_hat(hat)
	return v


func _g(role: StringName) -> Array:
	return pal.groups[look.slot(role)]


func _skin(i: int) -> int:
	var g := _g(&"skin")
	return g[mini(i + _skin_shift, g.size() - 1)]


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


func _tone(role: StringName, x: int, y: int, z: int, b: AABB) -> int:
	var g := _g(role)
	var s := _shade(x, y, z, b, g.size())
	if role == &"skin":
		s = mini(s + _skin_shift, g.size() - 1)
	return g[s]


# True on a box corner where three outer edges meet (removed to round the part).
static func _corner(x: int, y: int, z: int, b: AABB) -> bool:
	var ex := x == int(b.position.x) or x == int(b.end.x) - 1
	var ey := y == int(b.position.y) or y == int(b.end.y) - 1
	var ez := z == int(b.position.z) or z == int(b.end.z) - 1
	return ex and ey and ez


func _legs(leg_h: int) -> void:
	var boot := _g(&"boot")
	var trous := _g(&"trous")
	for x0 in [3, 7]:
		var b := AABB(Vector3(x0, 0, 1), Vector3(3, leg_h, 5))
		for y in leg_h:
			for z in range(1, 6):
				for x in range(x0, x0 + 3):
					if y >= 3 and _corner(x, y, z, b):
						continue
					var id: int
					if y <= 1:
						id = _tone(&"boot", x, y, z, b)
					elif y == 2:
						id = boot[2]  # boot cuff
					else:
						id = _tone(&"trous", x, y, z, b)
						if x == x0 + (2 if x0 == 3 else 0):  # inner leg in shadow
							id = trous[2]
					v.set_voxel(x, y, z, id)
			# Boot toes reach forward.
		for x in range(x0, x0 + 3):
			v.set_voxel(x, 0, 6, boot[1])
			v.set_voxel(x, 1, 6, boot[0] if x == x0 + 1 else boot[1])


func _torso(torso_h: int) -> void:
	var ty := _ty
	var tt := _tt
	var tunic := _g(&"tunic")
	var belt := _g(&"belt")
	var b := AABB(Vector3(1, ty, 1), Vector3(11, torso_h, 6))
	for y in range(ty, ty + torso_h):
		for z in range(1, 7):
			for x in range(1, 12):
				# Waist tapers; shoulders round over; hem flares at the bottom.
				var waist := y >= ty + 1 and y <= ty + 4 and (x == 1 or x == 11)
				var shoulder_top := y == tt and (x <= 2 or x >= 10 or z == 1 or z == 6)
				if waist or shoulder_top or _corner(x, y, z, b):
					continue
				var id := _tone(&"tunic", x, y, z, b)
				if y == ty:
					id = tunic[2]  # hem
				elif y == ty + 1 or y == ty + 2:
					id = belt[0] if z == 6 else belt[1]
				elif z == 6 and (x == 4 or x == 8) and y >= ty + 3 and y <= tt - 3:
					id = tunic[2]  # cloth folds
				v.set_voxel(x, y, z, id)
	# Belt buckle.
	if look.acc(&"buckle", true):
		var buckle := _g(&"buckle")
		v.set_voxel(6, ty + 1, 6, buckle[1])
		v.set_voxel(6, ty + 2, 6, buckle[0])
	if look.acc(&"collar", &"open") == &"open":
		# Open collar: skin V with a darker trim around it.
		for p in [Vector2i(5, tt - 1), Vector2i(6, tt - 1), Vector2i(7, tt - 1), Vector2i(6, tt - 2), Vector2i(5, tt), Vector2i(6, tt), Vector2i(7, tt)]:
			v.set_voxel(p.x, p.y, 6, _skin(1))
		for p in [Vector2i(4, tt - 1), Vector2i(8, tt - 1), Vector2i(5, tt - 2), Vector2i(7, tt - 2), Vector2i(6, tt - 3)]:
			v.set_voxel(p.x, p.y, 6, tunic[2])
	else:
		# Closed collar: a darker neckband across the front of the shoulders.
		for x in range(5, 8):
			v.set_voxel(x, tt, 6, tunic[2])
		v.set_voxel(6, tt, 5, _skin(1))


func _arms() -> void:
	var ty := _ty
	var tt := _tt
	var tunic := _g(&"tunic")
	# Each arm overlaps the torso's outer column, so it hangs from inside the shoulder cap.
	for x0 in [0, 11]:
		var b := AABB(Vector3(x0, ty + 2, 2), Vector3(2, tt - ty - 2, 4))
		for y in range(ty + 2, tt):
			for z in range(2, 6):
				for x in range(x0, x0 + 2):
					var outer := x == (0 if x0 == 0 else 12)
					if outer and y == tt - 1 and (z == 2 or z == 5):
						continue  # rounded shoulder
					var id: int
					if y <= ty + 4:
						if y == ty + 2 and (z == 2 or z == 5):
							continue  # fist rounds off
						id = _tone(&"skin", x, y, z, b)
					elif y == ty + 5:
						id = tunic[2]  # sleeve cuff
					else:
						id = _tone(&"tunic", x, y, z, b)
					v.set_voxel(x, y, z, id)


func _head() -> void:
	var h0 := _hb
	var b := AABB(Vector3(3, h0, 0), Vector3(7, 8, 7))
	var hair := _g(&"hair")
	var style: StringName = look.feature(&"hair_style", &"short")
	for y in range(h0, h0 + 8):
		for z in range(0, 7):
			for x in range(3, 10):
				if _corner(x, y, z, b):
					continue
				if y == h0 and (z <= 1 or x == 3 or x == 9):
					continue  # jaw narrows toward the neck
				if y == h0 + 7 and (x == 3 or x == 9 or z == 0 or z == 6):
					continue  # crown rounds over
				if (y == h0 + 6 or y == h0 + 1) and (x == 3 or x == 9) and (z == 0 or z == 6):
					continue  # soften the vertical edges
				var id := _tone(&"skin", x, y, z, b)
				var top := y >= h0 + 6
				var back := z <= 1 and y >= h0 + 2
				var sides := (x == 3 or x == 9) and y >= h0 + 4 and z <= 4
				match style:
					&"bald":
						top = top and z <= 2
					&"long":
						back = z <= 1 and y >= h0 + 1
						sides = (x == 3 or x == 9) and y >= h0 + 1 and z <= 5
				if top or back or sides:
					id = hair[2] if (z == 0 or x == 3 or x == 9) else hair[VoxelVolume.hash3(x, y, z) > 0.6 as int]
				v.set_voxel(x, y, z, id)
	if style != &"bald":
		# Fringe over the brow.
		for x in range(4, 9):
			v.set_voxel(x, h0 + 6, 6, hair[1])
		v.set_voxel(4, h0 + 5, 6, hair[1])
		v.set_voxel(8, h0 + 5, 6, hair[1])
	if style == &"tied":
		for x in range(5, 8):
			v.set_voxel(x, h0 + 4, 0, _g(&"belt")[0])    # the tie
		for y in range(h0, h0 + 3):
			v.set_voxel(6, y, 0, hair[1 + (y - h0) % 2])  # the tail hanging behind
	# Brow ridge, eyes (white + iris), nose, mouth, short beard.
	var brow: int = _skin(2) if look.feature(&"brow", &"skin") == &"skin" else hair[1]
	for x in [4, 5, 7, 8]:
		v.set_voxel(x, h0 + 4, 6, brow)
	var eye := _g(&"eye")
	v.set_voxel(4, h0 + 3, 6, eye[1])
	v.set_voxel(5, h0 + 3, 6, eye[0])
	v.set_voxel(7, h0 + 3, 6, eye[0])
	v.set_voxel(8, h0 + 3, 6, eye[1])
	v.set_voxel(6, h0 + 3, 6, _skin(1))
	v.set_voxel(6, h0 + 2, 7, _skin(1))   # nose tip
	v.set_voxel(6, h0 + 3, 7, _skin(0))   # nose bridge catches the light
	v.set_voxel(6, h0 + 2, 6, _skin(2))
	var beard: StringName = look.feature(&"beard", &"short")
	if beard == &"short" or beard == &"full":
		for x in range(4, 9):
			v.set_voxel(x, h0, 6, hair[1])  # beard along the jaw
		v.set_voxel(4, h0 + 1, 6, hair[1])
		v.set_voxel(8, h0 + 1, 6, hair[1])
	elif beard == &"moustache":
		v.set_voxel(4, h0 + 1, 6, hair[1])
		v.set_voxel(8, h0 + 1, 6, hair[1])
		v.set_voxel(5, h0 + 2, 6, hair[1])
		v.set_voxel(7, h0 + 2, 6, hair[1])
	v.set_voxel(5, h0 + 1, 6, _skin(3))   # mouth
	v.set_voxel(6, h0 + 1, 6, _skin(3))
	v.set_voxel(7, h0 + 1, 6, _skin(3))
	if beard == &"short" or beard == &"full":
		for z in range(2, 6):
			v.set_voxel(3, h0, z, hair[2])
			v.set_voxel(9, h0, z, hair[2])
	if beard == &"full":
		for x in range(5, 8):
			v.set_voxel(x, h0, 7, hair[2])    # the chin's beard juts forward
		v.set_voxel(4, h0 + 2, 6, hair[1])
		v.set_voxel(8, h0 + 2, 6, hair[1])
	# Ears.
	if look.feature(&"ears", true):
		for side in [2, 10]:
			v.set_voxel(side, h0 + 2, 3, _skin(2))
			v.set_voxel(side, h0 + 3, 3, _skin(1))
			v.set_voxel(side, h0 + 3, 4, _skin(2))


## An apron over the front: a bib on the chest, a skirt hanging in front of the legs, a darker hem.
func _apron() -> void:
	var a := _g(&"apron")
	for y in range(_ty + 3, _tt - 2):
		for x in range(4, 9):
			v.set_voxel(x, y, 6, a[0] if x == 6 else a[1])
	for y in range(maxi(_ty - 4, 2), _ty + 1):
		for x in range(3, 10):
			var edge := x == 3 or x == 9 or y == maxi(_ty - 4, 2)
			v.set_voxel(x, y, 6, a[mini(2, a.size() - 1)] if edge else a[1 if posmod(x, 3) == 0 else 0])


func _hat(kind: StringName) -> void:
	var g := _g(&"hat")
	var h0 := _hb
	match kind:
		&"cap":
			for z in range(0, 7):
				for x in range(3, 10):
					if v.get_voxel(x, h0 + 7, z) != 0:
						v.set_voxel(x, h0 + 7, z, g[1])
			for z in range(1, 6):
				for x in range(4, 9):
					v.set_voxel(x, h0 + 8, z, g[0] if z >= 3 else g[1])
			for x in range(4, 9):
				v.set_voxel(x, h0 + 6, 7, g[2])     # the peak
		&"hood":
			for y in range(h0 + 1, h0 + 8):
				for z in range(0, 5):
					for x: int in [2, 10]:
						v.set_voxel(x, y, z, g[2] if z == 0 else g[1])
			for z in range(0, 6):
				for x in range(3, 10):
					v.set_voxel(x, h0 + 8, z, g[0] if z >= 2 and x > 3 and x < 9 else g[1])
			for y in range(h0 + 2, h0 + 8):
				for x in range(3, 10):
					v.set_voxel(x, y, 0, g[2])
			v.set_voxel(6, h0 + 9, 1, g[1])        # the point
		&"brim":
			for z in range(0, 8):
				for x in range(1, 12):
					var d := Vector2(x + 0.5 - 6.5, (z + 0.5 - 3.5) * 1.2).length()
					if d < 6.2:
						v.set_voxel(x, h0 + 7, z, g[1] if d < 5.0 else g[2])
			for y in range(h0 + 8, h0 + 10):
				for z in range(1, 6):
					for x in range(4, 9):
						v.set_voxel(x, y, z, g[0] if y == h0 + 9 else g[2] if y == h0 + 8 and z == 5 else g[1])
