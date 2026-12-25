class_name RigParts
extends RefCounted
## Splits a voxel character into limb parts for VoxelRig, keeping every voxel id (so the same colours and
## the same form shading). The character kit draws a figure as one merged volume (VillagerBuilder) or as
## body/head/hands (CharacterKit builders); split() hands each voxel to a bone through a classify callable
## and crops each bone's voxels into their own small volume.
##
## A rig description (what VoxelRig.build() takes):
##   parts:   {bone: {volume: VoxelVolume, offset: Vector3}}  offset = mesh offset in voxels (part -> joint)
##   joints:  {bone: Vector3}   joint (pivot) of each bone in source voxel coords
##   root:    Vector3           the feet centre in source coords (the rig's origin)
##   sockets: {name: [bone, Vector3 source coords]}
##   height:  float metres (figure height), eye: Vector3 source coords (between the eyes)
## Conventions: the figure faces +z; its right hand is at -x (Godot: facing +z, right = -x).

const S := 1.0 / 16.0

## Bone tree. Order matters: a parent comes before its children.
const BONES: Array[StringName] = [&"hips", &"torso", &"head",
	&"upper_arm_r", &"lower_arm_r", &"hand_r", &"upper_arm_l", &"lower_arm_l", &"hand_l",
	&"upper_leg_r", &"lower_leg_r", &"foot_r", &"upper_leg_l", &"lower_leg_l", &"foot_l"]
const PARENT := {
	&"hips": &"", &"torso": &"hips", &"head": &"torso",
	&"upper_arm_r": &"torso", &"lower_arm_r": &"upper_arm_r", &"hand_r": &"lower_arm_r",
	&"upper_arm_l": &"torso", &"lower_arm_l": &"upper_arm_l", &"hand_l": &"lower_arm_l",
	&"upper_leg_r": &"hips", &"lower_leg_r": &"upper_leg_r", &"foot_r": &"lower_leg_r",
	&"upper_leg_l": &"hips", &"lower_leg_l": &"upper_leg_l", &"foot_l": &"lower_leg_l",
}


## Copies every voxel of `src` into the part chosen by classify.call(x, y, z) -> StringName (&"" drops it).
## Each part is cropped to its own bounds, padded by one empty layer underneath (the mesher culls faces
## whose neighbour is below y = 0, which would leave holes under a raised hand or a tipped head).
## Returns {bone: {volume, origin: Vector3i (source coords of the part's (0, 0, 0))}}.
static func split(src: VoxelVolume, pal: VoxelPalette, classify: Callable) -> Dictionary:
	var size := src.get_size()
	var cells := {}
	var lo := {}
	var hi := {}
	for y in size.y:
		for z in size.z:
			for x in size.x:
				var id := src.get_voxel(x, y, z)
				if id == 0:
					continue
				var b: StringName = classify.call(x, y, z)
				if b == &"":
					continue
				if not cells.has(b):
					cells[b] = PackedInt32Array()
					lo[b] = Vector3i(x, y, z)
					hi[b] = Vector3i(x, y, z)
				var arr: PackedInt32Array = cells[b]     # packed arrays are values: append, then store back
				arr.append_array([x, y, z, id])
				cells[b] = arr
				lo[b] = (lo[b] as Vector3i).min(Vector3i(x, y, z))
				hi[b] = (hi[b] as Vector3i).max(Vector3i(x, y, z))
	var out := {}
	for b: StringName in cells:
		var o: Vector3i = lo[b] - Vector3i(0, 1, 0)
		var sz: Vector3i = hi[b] - o + Vector3i.ONE
		var v := VoxelVolume.new()
		v.create(sz)
		pal.apply_to(v)
		var c: PackedInt32Array = cells[b]
		for i in range(0, c.size(), 4):
			v.set_voxel(c[i] - o.x, c[i + 1] - o.y, c[i + 2] - o.z, c[i + 3])
		out[b] = {volume = v, origin = o}
	return out


## Turns split() output plus joints into a rig description.
static func describe(split_parts: Dictionary, joints: Dictionary, root: Vector3, sockets: Dictionary, eye: Vector3, height_vox: float) -> Dictionary:
	var parts := {}
	for b: StringName in split_parts:
		var p: Dictionary = split_parts[b]
		parts[b] = {volume = p.volume, offset = Vector3(p.origin) - (joints[b] as Vector3)}
	return {parts = parts, joints = joints, root = root, sockets = sockets, eye = eye, height = height_vox * S}


# ---------- the villager (VillagerBuilder: one merged 13 x 26 x 8 volume) ----------

## The villager's look: palette group swaps applied before building (an NpcLook stand-in).
## Keys: tunic, trous, hair, boot, belt (palette group names of the "people" kit).
static func villager(look: Dictionary = {}) -> Dictionary:
	var pal := VoxelPalette.new(&"people")
	for k: String in look:
		if k in ["tunic", "trous", "hair", "boot", "belt"] and pal.groups.has(StringName(look[k])):
			pal.groups[StringName(k)] = pal.groups[StringName(look[k])]
	if look.has("skin"):   # 0 fair .. 1 darker: shift every skin shade down the ramp
		var sk: Array = pal.groups[&"skin"].duplicate()
		var n := int(look.skin)
		for i in sk.size():
			sk[i] = pal.groups[&"skin"][mini(i + n, sk.size() - 1)]
		pal.groups[&"skin"] = sk
	var vol := VillagerBuilder.new(pal).build()
	var sp := split(vol, pal, _villager_bone)
	var rd := describe(sp, VILLAGER_JOINTS, Vector3(6.5, 0.0, 3.5),
			{&"weapon_r": [&"hand_r", Vector3(1.0, 11.0, 4.0)], &"weapon_l": [&"hand_l", Vector3(12.0, 11.0, 4.0)]},
			Vector3(6.5, 21.0, 7.0), 26.0)
	rd.palette = pal
	return rd


## Joints, read off VillagerBuilder's part boxes (legs x 3..5 / 7..9, y 0..8; torso y 8..18; arms x 0..1 /
## 11..12, y 10..17, z 2..5; head y 18..25).
const VILLAGER_JOINTS := {
	&"hips": Vector3(6.5, 9.0, 3.5), &"torso": Vector3(6.5, 11.0, 3.5), &"head": Vector3(6.5, 18.0, 3.5),
	&"upper_arm_r": Vector3(1.0, 17.0, 4.0), &"lower_arm_r": Vector3(1.0, 15.0, 4.0), &"hand_r": Vector3(1.0, 13.0, 4.0),
	&"upper_arm_l": Vector3(12.0, 17.0, 4.0), &"lower_arm_l": Vector3(12.0, 15.0, 4.0), &"hand_l": Vector3(12.0, 13.0, 4.0),
	&"upper_leg_r": Vector3(4.5, 8.0, 3.5), &"lower_leg_r": Vector3(4.5, 5.0, 3.5), &"foot_r": Vector3(4.5, 2.0, 3.5),
	&"upper_leg_l": Vector3(8.5, 8.0, 3.5), &"lower_leg_l": Vector3(8.5, 5.0, 3.5), &"foot_l": Vector3(8.5, 2.0, 3.5),
}


static func _villager_bone(x: int, y: int, z: int) -> StringName:
	if y >= 18:
		return &"head"
	if (x <= 1 or x >= 11) and y >= 10 and y <= 17 and z >= 2 and z <= 5:
		var s := &"_r" if x <= 1 else &"_l"
		if y <= 12:
			return StringName("hand" + s)
		if y <= 14:
			return StringName("lower_arm" + s)
		return StringName("upper_arm" + s)
	if y <= 7:
		var s := &"_r" if x <= 6 else &"_l"
		if y <= 1:
			return StringName("foot" + s)
		if y <= 4:
			return StringName("lower_leg" + s)
		return StringName("upper_leg" + s)
	return &"hips" if y <= 10 else &"torso"


# ---------- generic: nearest capsule (for kit figures drawn with _limb / _ell) ----------

## classify by the bone capsule whose surface is nearest: caps = {bone: [a, b, radius]} in source coords.
## (dist to segment − radius) so a fat torso wins over a thin arm lying against it.
static func capsule_classifier(caps: Dictionary) -> Callable:
	return func(x: int, y: int, z: int) -> StringName:
		var p := Vector3(x + 0.5, y + 0.5, z + 0.5)
		var best := &""
		var bd := INF
		for b: StringName in caps:
			var c: Array = caps[b]
			var a: Vector3 = c[0]
			var ab: Vector3 = (c[1] as Vector3) - a
			var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			var d := p.distance_to(a + ab * t) - float(c[2])
			if d < bd:
				bd = d
				best = b
		return best
