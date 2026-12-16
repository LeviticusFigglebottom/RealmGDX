class_name HeroBuilder
extends VillagerBuilder
## The player's own figure: VillagerBuilder's Barony-proportioned villager (same grid, same part boxes, same
## classifier, so the rig, the gear kits and the viewmodel all work unchanged) with the character creator's
## choices drawn into it (docs/slice/creator/SCHEMA.md section 1):
##   body   fem: shoulders and waist trimmed a voxel at the corners, lashes at the eyes' outer corner;
##   build  lean: the back plane taken in; broad: a back plane and a deeper chest; heavy: a belly and a back;
##   face   eyes, brows, nose and mouth presets on the 5-voxel face (rows h0+1..h0+5, plane z = 6, nose z = 7);
##   hair   eight styles; beard seven; marks (scars, freckles, woad, kohl) as single voxels in their own ramps.
## Heights come from NpcLook.body leg_h / torso_h as for any villager. Nothing is stretched: every voxel is
## 1/16 m. The look carries the creator's choices in `face` (keys below) and its ramps in `slots`.
##
## Face keys read from look.face: hair_style, beard, eyes, brows, nose, mouth, marks (Array), body, build.
## Slots: skin, hair, beard (hair ramp of the beard), eye ([iris, white]), mark_scar, mark_woad, mark_kohl.

const HEAD_ROOM := 3          # rows above the crown for topknots and wild hair


func build() -> VoxelVolume:
	var leg_h: int = look.dim(&"leg_h", 9)
	var torso_h: int = look.dim(&"torso_h", 11)
	_ty = leg_h - 1
	_tt = _ty + torso_h - 1
	_hb = _tt
	_skin_shift = 0
	v.create(Vector3i(13, _hb + 8 + HEAD_ROOM, 8))
	pal.apply_to(v)
	_legs(leg_h)
	_torso(torso_h)
	_shape_body()
	_arms()
	_head()
	overlays()
	return v


func _f(key: StringName, default: Variant) -> Variant:
	return look.feature(key, default)


# ---------- body ----------

## Build and body shape, inside the 13 x 8 grid. Torso voxels are x 1..11, z 1..6, rows _ty.._tt; arms x 0..1
## and 11..12 at z 2..5. Added voxels stay off the arm columns, so the classifier keeps them on the trunk.
func _shape_body() -> void:
	var ty := _ty
	var tt := _tt
	var tunic := _g(&"tunic")
	var belt := _g(&"belt")
	var build: StringName = StringName(String(_f(&"build", &"average")))
	var fem: bool = String(_f(&"body", "masc")) == "fem"
	if fem:
		# Narrower at the shoulder's corners and the waist's corners; the hips keep the hem's flare.
		for z: int in [1, 6]:
			for x: int in [2, 10]:
				v.set_voxel(x, tt - 1, z, 0)
				v.set_voxel(x, ty + 3, z, 0)
				v.set_voxel(x, ty + 4, z, 0)
	match build:
		&"lean":
			for y in range(ty + 3, tt):
				for x in range(2, 11):
					v.set_voxel(x, y, 1, 0)
			for y in range(ty + 1, ty + 5):
				for z: int in [2, 5]:
					v.set_voxel(2, y, z, 0)
					v.set_voxel(10, y, z, 0)
		&"broad":
			# A back plane over the shoulder blades and a deeper chest under the collar.
			for y in range(ty + 4, tt):
				for x in range(3, 10):
					if y == tt - 1 and (x == 3 or x == 9):
						continue
					v.set_voxel(x, y, 0, tunic[2])
			for y in range(ty + 4, tt - 3):
				for x in range(3, 10):
					if (x == 3 or x == 9) and (y == ty + 4 or y == tt - 4):
						continue
					var id: int = tunic[1]
					if x == 3 or x == 9 or x == 4 or x == 8:
						id = tunic[2]
					v.set_voxel(x, y, 7, id)
		&"heavy":
			# A belly over the belt, the belt and buckle carried round it, a broad back; no waist taper.
			for y in range(ty + 1, ty + 5):
				for z in range(2, 6):
					v.set_voxel(1, y, z, tunic[2])
					v.set_voxel(11, y, z, tunic[2])
			for y in range(ty, ty + 6):
				for x in range(3, 10):
					var edge := (x == 3 or x == 9)
					if edge and (y == ty or y == ty + 5):
						continue
					var id: int
					if y == ty + 1 or y == ty + 2:
						id = belt[0] if not edge else belt[1]
					elif y == ty:
						id = tunic[2]
					else:
						id = tunic[1] if edge else tunic[0]
					v.set_voxel(x, y, 7, id)
			if look.acc(&"buckle", true):
				var buckle := _g(&"buckle")
				v.set_voxel(6, ty + 1, 7, buckle[1])
				v.set_voxel(6, ty + 2, 7, buckle[0])
			for y in range(ty + 3, tt - 1):
				for x in range(3, 10):
					v.set_voxel(x, y, 0, tunic[2])


# ---------- head ----------

func _head() -> void:
	var h0 := _hb
	var b := AABB(Vector3(3, h0, 0), Vector3(7, 8, 7))
	var hair := _g(&"hair")
	var style: StringName = StringName(String(_f(&"hair_style", &"short")))
	for y in range(h0, h0 + 8):
		for z in range(0, 7):
			for x in range(3, 10):
				if _corner(x, y, z, b):
					continue
				if y == h0 and (z <= 1 or x == 3 or x == 9):
					continue
				if y == h0 + 7 and (x == 3 or x == 9 or z == 0 or z == 6):
					continue
				if (y == h0 + 6 or y == h0 + 1) and (x == 3 or x == 9) and (z == 0 or z == 6):
					continue
				var id := _tone(&"skin", x, y, z, b)
				var top := y >= h0 + 6
				var back := z <= 1 and y >= h0 + 2
				var sides := (x == 3 or x == 9) and y >= h0 + 4 and z <= 4
				match style:
					&"bald":
						top = false
						back = z == 0 and y >= h0 + 3 and y <= h0 + 4
						sides = (x == 3 or x == 9) and y >= h0 + 3 and y <= h0 + 4 and z <= 2
					&"cropped":
						top = y == h0 + 7 or (y == h0 + 6 and z <= 4)
						back = z <= 1 and y >= h0 + 4
						sides = (x == 3 or x == 9) and y >= h0 + 5 and z <= 3
					&"topknot":
						top = y == h0 + 7 and z <= 4
						back = z <= 0 and y >= h0 + 5
						sides = false
					&"long", &"wild", &"braid":
						back = z <= 1 and y >= h0 + 1
						sides = (x == 3 or x == 9) and y >= h0 + 1 and z <= 5
				if top or back or sides:
					id = hair[2] if (z == 0 or x == 3 or x == 9) else hair[int(VoxelVolume.hash3(x, y, z) > 0.6)]
				v.set_voxel(x, y, z, id)
	if not style in [&"bald", &"topknot", &"cropped"]:
		for x in range(4, 9):
			v.set_voxel(x, h0 + 6, 6, hair[1])
		v.set_voxel(4, h0 + 5, 6, hair[1])
		v.set_voxel(8, h0 + 5, 6, hair[1])
	elif style == &"cropped":
		for x in range(4, 9):
			v.set_voxel(x, h0 + 6, 6, hair[2] if (x == 4 or x == 8) else hair[1])
	match style:
		&"tied":
			for x in range(5, 8):
				v.set_voxel(x, h0 + 4, 0, _g(&"belt")[0])
			for y in range(h0, h0 + 3):
				v.set_voxel(6, y, 0, hair[1 + (y - h0) % 2])
		&"topknot":
			for z in range(2, 5):
				for x in range(5, 8):
					v.set_voxel(x, h0 + 8, z, hair[1] if z != 3 or x != 6 else hair[0])
			v.set_voxel(6, h0 + 9, 3, hair[1])
			v.set_voxel(6, h0 + 9, 2, hair[2])
			v.set_voxel(6, h0 + 8, 1, _g(&"belt")[0])                       # the cord
		&"wild":
			for p: Vector3i in [Vector3i(2, h0 + 5, 1), Vector3i(2, h0 + 4, 2), Vector3i(2, h0 + 6, 3), Vector3i(2, h0 + 3, 1),
					Vector3i(10, h0 + 5, 2), Vector3i(10, h0 + 4, 1), Vector3i(10, h0 + 6, 2), Vector3i(10, h0 + 2, 1),
					Vector3i(4, h0 + 8, 2), Vector3i(6, h0 + 8, 3), Vector3i(7, h0 + 8, 1), Vector3i(8, h0 + 8, 4),
					Vector3i(5, h0 + 8, 5), Vector3i(3, h0 + 7, 3), Vector3i(9, h0 + 7, 2)]:
				v.set_voxel(p.x, p.y, p.z, hair[int(VoxelVolume.hash3(p.x, p.y, p.z) > 0.5) + 1])
	_face(h0)
	if look.feature(&"ears", true):
		for side in [2, 10]:
			if v.get_voxel(side, h0 + 3, 3) != 0 and style == &"wild":
				continue
			v.set_voxel(side, h0 + 2, 3, _skin(2))
			v.set_voxel(side, h0 + 3, 3, _skin(1))
			v.set_voxel(side, h0 + 3, 4, _skin(2))


func _face(h0: int) -> void:
	var hair := _g(&"hair")
	var bh := _g(&"beard")
	var eye := _g(&"eye")
	var fem: bool = String(_f(&"body", "masc")) == "fem"
	# Brows (row h0+4; arched lifts the inner pair to h0+5).
	var brows: String = String(_f(&"brows", "soft"))
	match brows:
		"soft":
			for x in [4, 5, 7, 8]:
				v.set_voxel(x, h0 + 4, 6, _skin(2))
		"thin":
			for x in [4, 8]:
				v.set_voxel(x, h0 + 4, 6, _skin(1))
			for x in [5, 7]:
				v.set_voxel(x, h0 + 4, 6, hair[1])
		"thick":
			for x in [4, 5, 7, 8]:
				v.set_voxel(x, h0 + 4, 6, hair[1])
		"heavy":
			for x in [4, 5, 6, 7, 8]:
				v.set_voxel(x, h0 + 4, 6, hair[2])
			for x in [4, 8]:
				v.set_voxel(x, h0 + 4, 7, hair[2])                         # the brow juts at the outer ends (a full
				                                                           # ledge shadowed the eyes on deep skins)
		"arched":
			for x in [4, 8]:
				v.set_voxel(x, h0 + 4, 6, hair[1])
			for x in [5, 7]:
				v.set_voxel(x, h0 + 4, 6, _skin(1))
				v.set_voxel(x, h0 + 5, 6, hair[1])
	# Eyes (row h0+3): white at the outer corner, iris inside, unless a preset says otherwise.
	var eyes: String = String(_f(&"eyes", "level"))
	var white: int = eye[1]
	var iris: int = eye[0]
	var outer := white
	match eyes:
		"narrow":
			outer = _skin(2)
		"heavy":
			# the whites stay (a deep skin otherwise loses the eye); the lid comes down over them
			for x in [4, 5, 7, 8]:
				if v.get_voxel(x, h0 + 4, 6) == _skin(2) or brows == "soft":
					v.set_voxel(x, h0 + 4, 6, _skin(3))                      # the heavy lid
			for x in [4, 8]:
				if v.get_voxel(x, h0 + 4, 7) == 0:
					v.set_voxel(x, h0 + 4, 7, _skin(2))                      # hooded at the outer corners
		"deep":
			outer = _skin(3)
			for x in [4, 5, 7, 8]:
				if v.get_voxel(x, h0 + 4, 7) == 0:
					v.set_voxel(x, h0 + 4, 7, _skin(1))                      # the brow ridge over the hollow
		"wide":
			for x in [4, 5, 7, 8]:
				var cur := v.get_voxel(x, h0 + 4, 6)
				if cur != _skin(2) and cur != 0:
					v.set_voxel(x, h0 + 5, 6, cur)                            # brows lifted
				v.set_voxel(x, h0 + 4, 6, _skin(0))
	v.set_voxel(4, h0 + 3, 6, outer)
	v.set_voxel(5, h0 + 3, 6, iris)
	v.set_voxel(7, h0 + 3, 6, iris)
	v.set_voxel(8, h0 + 3, 6, outer)
	if eyes == "wide":
		v.set_voxel(4, h0 + 3, 6, white)
		v.set_voxel(8, h0 + 3, 6, white)
	v.set_voxel(6, h0 + 3, 6, _skin(1))
	if fem and outer == white:
		# Lashes: the outer corner's top edge, one dark voxel each side, set back on the temple.
		for lx: int in [3, 9]:
			if v.get_voxel(lx, h0 + 3, 6) != 0:
				v.set_voxel(lx, h0 + 3, 6, hair[2])
	# Nose (x = 6; bridge at h0+3, tip at h0+2, z = 7 stands proud).
	match String(_f(&"nose", "straight")):
		"straight":
			v.set_voxel(6, h0 + 2, 7, _skin(1))
			v.set_voxel(6, h0 + 3, 7, _skin(0))
			v.set_voxel(6, h0 + 2, 6, _skin(2))
		"button":
			v.set_voxel(6, h0 + 2, 7, _skin(0))
			v.set_voxel(6, h0 + 2, 6, _skin(2))
		"broad":
			v.set_voxel(6, h0 + 2, 7, _skin(1))
			v.set_voxel(6, h0 + 3, 7, _skin(0))
			v.set_voxel(5, h0 + 2, 7, _skin(2))
			v.set_voxel(7, h0 + 2, 7, _skin(2))
			v.set_voxel(6, h0 + 2, 6, _skin(2))
		"long":
			v.set_voxel(6, h0 + 4, 7, _skin(1))
			v.set_voxel(6, h0 + 3, 7, _skin(0))
			v.set_voxel(6, h0 + 2, 7, _skin(1))
			v.set_voxel(6, h0 + 1, 7, _skin(2))
			v.set_voxel(6, h0 + 2, 6, _skin(2))
		"hooked":
			v.set_voxel(6, h0 + 4, 7, _skin(0))
			v.set_voxel(6, h0 + 3, 7, _skin(0))
			v.set_voxel(6, h0 + 2, 7, _skin(2))
			v.set_voxel(6, h0 + 2, 6, _skin(3))
	# Beard on the face (rows h0..h0+2) before the mouth, so the mouth reads through it.
	var beard: String = String(_f(&"beard", "none"))
	if beard in ["short", "full", "long", "forked"]:
		for x in range(4, 9):
			v.set_voxel(x, h0, 6, bh[1])
		v.set_voxel(4, h0 + 1, 6, bh[1])
		v.set_voxel(8, h0 + 1, 6, bh[1])
		for z in range(2, 6):
			v.set_voxel(3, h0, z, bh[2])
			v.set_voxel(9, h0, z, bh[2])
		if beard != "short":
			for x in range(5, 8):
				v.set_voxel(x, h0, 7, bh[2])
			# the cheeks under the eyes stay skin: a pale beard there joined the eye whites and the brows into
			# one bar on dark skins (D-row: faces read at voxel scale)
			for z in range(3, 6):
				v.set_voxel(3, h0 + 1, z, bh[2])
				v.set_voxel(9, h0 + 1, z, bh[2])
	elif beard == "moustache":
		v.set_voxel(4, h0 + 1, 6, bh[1])
		v.set_voxel(8, h0 + 1, 6, bh[1])
		v.set_voxel(5, h0 + 2, 6, bh[1])
		v.set_voxel(7, h0 + 2, 6, bh[1])
	elif beard == "stubble":
		for x in range(4, 9):
			v.set_voxel(x, h0, 6, bh[2] if (x % 2 == 0) else _skin(3))
		v.set_voxel(4, h0 + 1, 6, bh[2])
		v.set_voxel(8, h0 + 1, 6, bh[2])
	# Mouth (row h0+1).
	var lip := _skin(3)
	match String(_f(&"mouth", "neutral")):
		"neutral":
			for x in range(5, 8):
				v.set_voxel(x, h0 + 1, 6, lip)
		"thin":
			v.set_voxel(5, h0 + 1, 6, _skin(2))
			v.set_voxel(6, h0 + 1, 6, lip)
			v.set_voxel(7, h0 + 1, 6, _skin(2))
		"full":
			for x in range(5, 8):
				v.set_voxel(x, h0 + 1, 6, lip)
			if not beard in ["short", "full", "long", "forked"]:
				v.set_voxel(6, h0, 6, _skin(2))
			if v.get_voxel(6, h0 + 1, 7) == 0:
				v.set_voxel(6, h0 + 1, 7, _skin(2))
		"wide":
			for x in range(4, 9):
				v.set_voxel(x, h0 + 1, 6, lip)
		"stern":
			for x in range(5, 8):
				v.set_voxel(x, h0 + 1, 6, lip)
			if not beard in ["short", "full", "long", "forked"]:
				v.set_voxel(4, h0, 6, _skin(3))
				v.set_voxel(8, h0, 6, _skin(3))
	_marks(h0)


## Marks are drawn last, over skin only (never over an eye, the hair or the beard).
func _marks(h0: int) -> void:
	var marks: Array = _f(&"marks", []) if _f(&"marks", []) is Array else []
	var skin_ids: Array = _g(&"skin")
	var on_skin := func(x: int, y: int, z: int) -> bool:
		return int(v.get_voxel(x, y, z)) in skin_ids
	for m_v: Variant in marks:
		var m := String(m_v)
		match m:
			"scar_cheek":
				var sc := _g(&"mark_scar")
				for p: Vector3i in [Vector3i(8, h0 + 2, 6), Vector3i(7, h0 + 2, 6), Vector3i(9, h0 + 2, 5), Vector3i(9, h0 + 3, 4)]:
					if on_skin.call(p.x, p.y, p.z):
						v.set_voxel(p.x, p.y, p.z, sc[0])
			"scar_brow":
				var sc := _g(&"mark_scar")
				for p: Vector3i in [Vector3i(7, h0 + 5, 6), Vector3i(7, h0 + 4, 6), Vector3i(7, h0 + 2, 6)]:
					v.set_voxel(p.x, p.y, p.z, sc[0])
			"scar_lip":
				var sc := _g(&"mark_scar")
				if on_skin.call(5, h0 + 2, 6):
					v.set_voxel(5, h0 + 2, 6, sc[0])
				v.set_voxel(5, h0 + 1, 6, sc[0])
			"freckles":
				var fr: int = _skin(3)
				for p: Vector3i in [Vector3i(4, h0 + 2, 6), Vector3i(8, h0 + 2, 6), Vector3i(5, h0 + 2, 6)]:
					if on_skin.call(p.x, p.y, p.z):
						v.set_voxel(p.x, p.y, p.z, fr)
			"woad":
				var wd := _g(&"mark_woad")
				for p: Vector3i in [Vector3i(4, h0 + 2, 6), Vector3i(8, h0 + 2, 6), Vector3i(4, h0 + 1, 6), Vector3i(8, h0 + 1, 6),
						Vector3i(6, h0 + 5, 6), Vector3i(6, h0 + 4, 6)]:
					if on_skin.call(p.x, p.y, p.z):
						v.set_voxel(p.x, p.y, p.z, wd[0])
			"kohl":
				var kh := _g(&"mark_kohl")
				for p: Vector3i in [Vector3i(3, h0 + 3, 6), Vector3i(9, h0 + 3, 6), Vector3i(3, h0 + 3, 5), Vector3i(9, h0 + 3, 5)]:
					if v.get_voxel(p.x, p.y, p.z) != 0:
						v.set_voxel(p.x, p.y, p.z, kh[0])


## What hangs below the head onto the trunk, drawn again after the dress so no kit paints over it: a braid down
## the back (z = 0, the torso's back plane) and long or forked beards on the chest (z = 7). Both ride the torso.
func overlays() -> void:
	var tt := _tt
	if String(_f(&"hair_style", "short")) == "braid":
		var hair := _g(&"hair")
		for y in range(tt - 5, tt):
			v.set_voxel(6, y, 0, hair[1 + (y % 2)])
		v.set_voxel(6, tt - 6, 0, _g(&"belt")[0])                         # the tie at its end
		v.set_voxel(5, tt - 1, 0, hair[2])
		v.set_voxel(7, tt - 1, 0, hair[2])
	var beard: String = String(_f(&"beard", "none"))
	if not beard in ["long", "forked"]:
		return
	var bh := _g(&"beard")
	if beard == "long":
		for x in range(5, 8):
			v.set_voxel(x, tt - 1, 7, bh[1] if x == 6 else bh[2])
		v.set_voxel(6, tt - 2, 7, bh[1])
	else:
		for x in range(5, 8):
			v.set_voxel(x, tt - 1, 7, bh[1])
		v.set_voxel(5, tt - 2, 7, bh[2])
		v.set_voxel(7, tt - 2, 7, bh[2])
