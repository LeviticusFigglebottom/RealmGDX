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
	var zzt := Time.get_ticks_usec()
	var leg_h: int = look.dim(&"leg_h", 9)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:21")
	var torso_h: int = look.dim(&"torso_h", 11)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:22")
	_ty = leg_h - 1
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:23")
	_tt = _ty + torso_h - 1
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:24")
	_hb = _tt
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:25")
	_skin_shift = 0
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:26")
	v.create(Vector3i(13, _hb + 8 + HEAD_ROOM, 8))
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:27")
	pal.apply_to(v)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:28")
	_legs(leg_h)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:29")
	_torso(torso_h)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:30")
	_shape_body()
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:31")
	_arms()
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:32")
	_shape_arms()
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:33")
	_head()
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:34")
	overlays()
	zzt = LoadTrace.zz(zzt, "hero_builder.gd build:35")
	return v


## The feminine shoulder (D12): the arms' outer column stops a row lower and rounds off, so the shoulders slope in.
func _shape_arms() -> void:
	var zzt := Time.get_ticks_usec()
	if String(_f(&"body", "masc")) != "fem":
		return
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _shape_arms:42")
	for z in range(2, 6):
		v.set_voxel(0, _tt - 1, z, 0)
		v.set_voxel(12, _tt - 1, z, 0)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _shape_arms:45")
	for z: int in [2, 5]:
		v.set_voxel(0, _tt - 2, z, 0)
		v.set_voxel(12, _tt - 2, z, 0)


func _f(key: StringName, default: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	return look.feature(key, default)


# ---------- body ----------

## Build and body shape, inside the 13 x 8 grid. Torso voxels are x 1..11, z 1..6, rows _ty.._tt; arms x 0..1
## and 11..12 at z 2..5. Added voxels stay off the arm columns, so the classifier keeps them on the trunk.
func _shape_body() -> void:
	var zzt := Time.get_ticks_usec()
	var ty := _ty
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _shape_body:60")
	var tt := _tt
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _shape_body:61")
	var tunic := _g(&"tunic")
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _shape_body:62")
	var belt := _g(&"belt")
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _shape_body:63")
	var build: StringName = StringName(String(_f(&"build", &"average")))
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _shape_body:64")
	var fem: bool = String(_f(&"body", "masc")) == "fem"
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _shape_body:65")
	if fem:
		# Round two (D12): the feminine silhouette is read from the front at third-person distance, where the arms
		# are the outline above the belt. Shoulders slope in (the arms' outer column stops a row lower and its top
		# corners round off), the waist pulls in behind the arms, and the hips flare out under the hands (the hem a
		# voxel wider each side and deeper front and back), so shoulders are narrower than hips.
		for z: int in [1, 6]:
			for x: int in [2, 10]:
				v.set_voxel(x, tt - 1, z, 0)
				v.set_voxel(x, ty + 3, z, 0)
				v.set_voxel(x, ty + 4, z, 0)
		for z in range(2, 6):
			v.set_voxel(1, ty + 1, z, belt[1])
			v.set_voxel(11, ty + 1, z, belt[1])
			v.set_voxel(0, ty, z, tunic[2])
			v.set_voxel(12, ty, z, tunic[2])
		for x in range(3, 10):
			v.set_voxel(x, ty, 0, tunic[2])
			v.set_voxel(x, ty, 7, tunic[2])
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _shape_body:83")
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
	var zzt := Time.get_ticks_usec()
	var h0 := _hb
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _head:139")
	var b := AABB(Vector3(3, h0, 0), Vector3(7, 8, 7))
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _head:140")
	var hair := _g(&"hair")
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _head:141")
	var style: StringName = StringName(String(_f(&"hair_style", &"short")))
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _head:142")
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
					id = hair[2] if (z == 0 or x == 3 or x == 9) else hair[int(VoxelVolume.hash3(x, y, z) > 0.82)]
				v.set_voxel(x, y, z, id)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _head:176")
	if not style in [&"bald", &"topknot", &"cropped"]:
		for x in range(4, 9):
			v.set_voxel(x, h0 + 6, 6, hair[1])
	elif style == &"cropped":
		for x in range(4, 9):
			v.set_voxel(x, h0 + 6, 6, hair[2] if (x == 4 or x == 8) else hair[1])
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _head:182")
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
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _head:201")
	_face(h0)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _head:202")
	if look.feature(&"ears", true):
		for side in [2, 10]:
			if v.get_voxel(side, h0 + 3, 3) != 0 and style == &"wild":
				continue
			v.set_voxel(side, h0 + 2, 3, _skin(2))
			v.set_voxel(side, h0 + 3, 3, _skin(1))
			v.set_voxel(side, h0 + 3, 4, _skin(2))


## The face, read by value at voxel scale (round two, lead's face brief):
##   rows  h0 jaw, h0+1 mouth, h0+2 cheekbones and nose tip, h0+3 eyes, h0+4 lid line, h0+5 brows, h0+6 hairline;
##   plane z = 6 for x 4..8, the nose and a heavy brow stand proud at z = 7.
## The face plane is one flat skin tone (the light model shapes it), the eyes are always white + iris under a dark
## lid line, brows sit a row above the lid in a shade a value step from the skin, the mouth is a lip line, and
## beards never rise above the mouth row (the cheekbone row h0+2 stays skin), all from `feat` (HeroLook.FEAT_*).
func _face(h0: int) -> void:
	var zzt := Time.get_ticks_usec()
	var feat := _g(&"feat")
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:219")
	var eye := _g(&"eye")
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:220")
	var bh := _g(&"beard")
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:221")
	var base := _skin(1)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:222")
	var hi := _skin(0)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:223")
	var sh := _skin(2)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:224")
	var lid: int = feat[0]
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:225")
	var lip: int = feat[1]
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:226")
	var line: int = feat[2]
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:227")
	var brow: int = feat[3]
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:228")
	var beard_c: int = feat[4]
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:229")
	var white: int = feat[5]
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:230")
	var brow_soft: int = feat[6]
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:231")
	var stubble: int = feat[7]
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:232")
	var beard_edge: int = feat[8]
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:233")
	var iris: int = eye[0]
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:234")
	var fem: bool = String(_f(&"body", "masc")) == "fem"
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:235")
	var skin_ids: Array = _g(&"skin")
	# One flat tone over the face plane (rows h0+1..h0+5); the sides and the back keep the head's own shading.
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:237")
	for y in range(h0, h0 + 6):
		for x in range(4, 9):
			if int(v.get_voxel(x, y, 6)) in skin_ids:
				v.set_voxel(x, y, 6, base)
	# Eyes: white at the outer corner, the iris inside, a skin bridge between; the lid line over both.
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:242")
	var eyes: String = String(_f(&"eyes", "level"))
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:243")
	v.set_voxel(4, h0 + 3, 6, white)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:244")
	v.set_voxel(5, h0 + 3, 6, iris)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:245")
	v.set_voxel(6, h0 + 3, 6, hi)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:246")
	v.set_voxel(7, h0 + 3, 6, iris)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:247")
	v.set_voxel(8, h0 + 3, 6, white)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:248")
	for x in [4, 5, 7, 8]:
		v.set_voxel(x, h0 + 4, 6, lid)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:250")
	var brow_row := h0 + 5
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:251")
	match eyes:
		"narrow":
			for x in [4, 5, 7, 8]:
				v.set_voxel(x, h0 + 2, 6, sh)                                   # the lower lid: a squint
		"wide":
			v.set_voxel(4, h0 + 4, 6, base)                                     # lid over the iris only: open
			v.set_voxel(8, h0 + 4, 6, base)
		"heavy":
			for x in [4, 8]:
				v.set_voxel(x, h0 + 4, 7, lid)                                  # hooded at the outer corners
		"deep":
			for x in [5, 7]:
				v.set_voxel(x, h0 + 4, 7, sh)                                   # the brow bone over a set-back iris
			v.set_voxel(4, h0 + 2, 6, sh)
			v.set_voxel(8, h0 + 2, 6, sh)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:266")
	if fem:
		for lx: int in [3, 9]:
			if v.get_voxel(lx, h0 + 3, 6) != 0:
				v.set_voxel(lx, h0 + 3, 6, lid)                                 # lashes at the outer corner
	# Brows (row h0+5 over the lid line).
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:271")
	match String(_f(&"brows", "soft")):
		"soft":
			for x in [4, 5, 7, 8]:
				v.set_voxel(x, brow_row, 6, brow_soft)
		"thin":
			for x in [5, 7, 8]:
				v.set_voxel(x, brow_row, 6, brow_soft)
			v.set_voxel(4, brow_row, 6, brow)
			v.set_voxel(8, brow_row, 6, brow)
		"thick":
			for x in [4, 5, 7, 8]:
				v.set_voxel(x, brow_row, 6, brow)
		"heavy":
			# A pale heavy brow on darker skin parts over the nose (two brows, not a band across the face).
			var parted := pal.color_of(brow).get_luminance() > pal.color_of(base).get_luminance()
			for x in ([4, 5, 7, 8] if parted else [4, 5, 6, 7, 8]):
				v.set_voxel(x, brow_row, 6, brow)
			for x in [4, 8]:
				v.set_voxel(x, brow_row, 7, brow)                               # the brow juts at its ends
		"arched":
			v.set_voxel(5, brow_row, 6, brow)
			v.set_voxel(7, brow_row, 6, brow)
			v.set_voxel(4, h0 + 4, 6, brow)                                     # falling to the outer corners
			v.set_voxel(8, h0 + 4, 6, brow)
	# Nose (x = 6): the bridge between the eyes, the tip proud at h0+2, its shadow under it.
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:296")
	match String(_f(&"nose", "straight")):
		"straight":
			v.set_voxel(6, h0 + 2, 7, base)
			v.set_voxel(6, h0 + 3, 7, hi)
		"button":
			v.set_voxel(6, h0 + 2, 7, hi)
		"broad":
			v.set_voxel(6, h0 + 2, 7, base)
			v.set_voxel(6, h0 + 3, 7, hi)
			v.set_voxel(5, h0 + 2, 6, sh)
			v.set_voxel(7, h0 + 2, 6, sh)
		"long":
			v.set_voxel(6, h0 + 4, 7, hi)
			v.set_voxel(6, h0 + 3, 7, hi)
			v.set_voxel(6, h0 + 2, 7, base)
		"hooked":
			v.set_voxel(6, h0 + 4, 7, hi)
			v.set_voxel(6, h0 + 3, 7, base)
			v.set_voxel(6, h0 + 2, 7, sh)
			v.set_voxel(6, h0 + 1, 7, sh)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:316")
	v.set_voxel(6, h0 + 2, 6, sh)                                               # under the nose
	# Mouth (row h0+1): a lip line, lip tone at its ends.
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:318")
	var beard: String = String(_f(&"beard", "none"))
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:319")
	var bearded := beard in ["short", "full", "long", "forked"]
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:320")
	match String(_f(&"mouth", "neutral")):
		"neutral":
			v.set_voxel(5, h0 + 1, 6, lip)
			v.set_voxel(6, h0 + 1, 6, line)
			v.set_voxel(7, h0 + 1, 6, lip)
		"thin":
			for x in range(5, 8):
				v.set_voxel(x, h0 + 1, 6, line)
		"full":
			v.set_voxel(5, h0 + 1, 6, lip)
			v.set_voxel(6, h0 + 1, 6, line)
			v.set_voxel(7, h0 + 1, 6, lip)
			if not bearded:
				v.set_voxel(6, h0, 6, lip)                                      # the lower lip
		"wide":
			v.set_voxel(4, h0 + 1, 6, lip)
			for x in range(5, 8):
				v.set_voxel(x, h0 + 1, 6, line)
			v.set_voxel(8, h0 + 1, 6, lip)
		"stern":
			for x in range(5, 8):
				v.set_voxel(x, h0 + 1, 6, line)
			if not bearded:
				v.set_voxel(4, h0, 6, sh)                                       # the corners turned down
				v.set_voxel(8, h0, 6, sh)
	# Beards: the jaw (h0) and the mouth's corners (h0+1) only; nothing on the cheekbone row or above.
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:346")
	if bearded:
		for x in range(4, 9):
			v.set_voxel(x, h0, 6, beard_c)
		v.set_voxel(4, h0 + 1, 6, beard_c)
		v.set_voxel(8, h0 + 1, 6, beard_c)
		for z in range(2, 6):
			v.set_voxel(3, h0, z, beard_edge)
			v.set_voxel(9, h0, z, beard_edge)
		if beard != "short":
			for x in range(5, 8):
				v.set_voxel(x, h0, 7, beard_c)
			for z in range(3, 6):
				v.set_voxel(3, h0 + 1, z, beard_edge)
				v.set_voxel(9, h0 + 1, z, beard_edge)
	elif beard == "moustache":
		for x in [4, 5, 7, 8]:
			v.set_voxel(x, h0 + 1, 6, beard_c)                                  # over the lip, the line between
		v.set_voxel(4, h0, 6, beard_c)
		v.set_voxel(8, h0, 6, beard_c)
	elif beard == "stubble":
		for x in range(4, 9):
			v.set_voxel(x, h0, 6, stubble)
		v.set_voxel(4, h0 + 1, 6, stubble)
		v.set_voxel(8, h0 + 1, 6, stubble)
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _face:370")
	_marks(h0)


## Marks are drawn last, over skin only (never over an eye, the hair or the beard).
func _marks(h0: int) -> void:
	var zzt := Time.get_ticks_usec()
	var marks: Array = _f(&"marks", []) if _f(&"marks", []) is Array else []
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _marks:376")
	var skin_ids: Array = _g(&"skin")
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _marks:377")
	var on_skin := func(x: int, y: int, z: int) -> bool:
		return int(v.get_voxel(x, y, z)) in skin_ids
	zzt = LoadTrace.zz(zzt, "hero_builder.gd _marks:379")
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
				var fr: int = _skin(2)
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
	var zzt := Time.get_ticks_usec()
	var tt := _tt
	zzt = LoadTrace.zz(zzt, "hero_builder.gd overlays:418")
	if String(_f(&"hair_style", "short")) == "braid":
		var hair := _g(&"hair")
		for y in range(tt - 5, tt):
			v.set_voxel(6, y, 0, hair[1 + (y % 2)])
		v.set_voxel(6, tt - 6, 0, _g(&"belt")[0])                         # the tie at its end
		v.set_voxel(5, tt - 1, 0, hair[2])
		v.set_voxel(7, tt - 1, 0, hair[2])
	zzt = LoadTrace.zz(zzt, "hero_builder.gd overlays:425")
	var beard: String = String(_f(&"beard", "none"))
	zzt = LoadTrace.zz(zzt, "hero_builder.gd overlays:426")
	if not beard in ["long", "forked"]:
		return
	zzt = LoadTrace.zz(zzt, "hero_builder.gd overlays:428")
	var bh := _g(&"beard")
	zzt = LoadTrace.zz(zzt, "hero_builder.gd overlays:429")
	if beard == "long":
		for x in range(5, 8):
			v.set_voxel(x, tt - 1, 7, bh[1] if x == 6 else bh[2])
		v.set_voxel(6, tt - 2, 7, bh[1])
	else:
		for x in range(5, 8):
			v.set_voxel(x, tt - 1, 7, bh[1])
		v.set_voxel(5, tt - 2, 7, bh[2])
		v.set_voxel(7, tt - 2, 7, bh[2])
