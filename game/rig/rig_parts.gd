class_name RigParts
extends RefCounted
## Splits a voxel character into limb parts for VoxelRig, keeping every voxel id (so the same colours and
## the same form shading). VillagerBuilder draws a figure as one merged volume; the CharacterKit builders
## (innkeeper, patrons, trader, goblin priest, prisoner, skeleton) draw body / head / hands volumes for
## VoxelNpc. split_sources() hands each voxel of each source to a bone through a classify callable and crops
## each bone's voxels into its own small volume, in one shared frame (the body's voxel coordinates).
##
## A rig description (what VoxelRig.build() takes):
##   parts:   {bone: {volume: VoxelVolume, offset: Vector3}}  offset = mesh offset in voxels (part -> joint)
##   joints:  {bone: Vector3}   joint (pivot) of each bone in source voxel coords
##   root:    Vector3           the feet centre in source coords (the rig's origin)
##   sockets: {name: [bone, Vector3 source coords]}
##   height:  float metres (figure height), eye: Vector3 source coords (between the eyes)
##   bind:    {bone: Basis} authored bone orientations (kit figures drawn posed; see VoxelRig), optional
##   authored_pose: {bone: Vector3 radians} the pose that reproduces the builder's figure exactly
##   archetype, posture (&"stand" | &"sit" | &"slump" | &"hang"), action (the VoxelNpc hand action)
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
## Limb bones whose bind is the authored direction to their child joint (they hang along -y when neutral).
const LIMB_CHILD := {
	&"upper_arm_r": &"lower_arm_r", &"lower_arm_r": &"hand_r", &"upper_arm_l": &"lower_arm_l", &"lower_arm_l": &"hand_l",
	&"upper_leg_r": &"lower_leg_r", &"lower_leg_r": &"foot_r", &"upper_leg_l": &"lower_leg_l", &"lower_leg_l": &"foot_l",
}
## Every archetype figure() can rig (the inn's people plus the villager).
const FIGURES := [&"villager", &"innkeeper", &"trader", &"priest", &"prisoner", &"patron", &"skeleton"]
const CRAFT_PREFIX := "Craft_"

static var _craft_mesh_cache: Dictionary = {}


## Copies every voxel of `src` into the part chosen by classify.call(x, y, z) -> StringName (&"" drops it).
## Returns {bone: {volume, origin: Vector3i}} (see split_sources).
static func split(src: VoxelVolume, pal: VoxelPalette, classify: Callable) -> Dictionary:
	return split_sources([{volume = src, offset = Vector3i.ZERO, classify = classify}], pal)


## Several source volumes in one frame: each source = {volume, offset: Vector3i (source -> shared coords),
## classify: Callable(x, y, z) in shared coords, or bone: StringName (the whole volume to one bone)}.
## Each part is cropped to its own bounds, padded by one empty layer underneath (the mesher culls faces
## whose neighbour is below y = 0, which would leave holes under a raised hand or a tipped head).
## Returns {bone: {volume, origin: Vector3i (shared coords of the part's (0, 0, 0))}}.
static func split_sources(sources: Array, pal: VoxelPalette) -> Dictionary:
	var cells := {}
	var lo := {}
	var hi := {}
	for src: Dictionary in sources:
		var vol: VoxelVolume = src.volume
		var off: Vector3i = src.get("offset", Vector3i.ZERO)
		var whole: StringName = src.get("bone", &"")
		var classify: Callable = src.get("classify", Callable())
		var size := vol.get_size()
		for y in size.y:
			for z in size.z:
				for x in size.x:
					var id := vol.get_voxel(x, y, z)
					if id == 0:
						continue
					var p := Vector3i(x, y, z) + off
					var b: StringName = whole if whole != &"" else classify.call(p.x, p.y, p.z)
					if b == &"":
						continue
					if not cells.has(b):
						cells[b] = PackedInt32Array()
						lo[b] = p
						hi[b] = p
					var arr: PackedInt32Array = cells[b]     # packed arrays are values: append, then store back
					arr.append_array([p.x, p.y, p.z, id])
					cells[b] = arr
					lo[b] = (lo[b] as Vector3i).min(p)
					hi[b] = (hi[b] as Vector3i).max(p)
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
	return {parts = parts, joints = joints, root = root, sockets = sockets, eye = eye, height = height_vox * S,
		archetype = &"villager", posture = &"stand", action = &""}


## Any archetype by name (FIGURES), from an NpcLook (or the reference look when null). Patrons take a
## reference name in `variant` (NpcLook.patron_recipes()) and skeletons a pose (&"slumped" / &"hung").
static func figure(archetype: StringName, look: NpcLook = null, variant: StringName = &"") -> Dictionary:
	match archetype:
		&"villager":
			return villager(look)
		&"innkeeper":
			return innkeeper(look)
		&"trader":
			return trader(look)
		&"priest":
			return priest(look)
		&"prisoner":
			return prisoner(look)
		&"patron":
			return patron(look if look != null else NpcLook.from_reference_patron(variant if variant != &"" else &"storyteller"))
		&"skeleton":
			return skeleton(look if look != null else NpcLook.from_reference_skeleton(variant if variant != &"" else &"slumped"))
	push_error("RigParts: no figure %s" % archetype)
	return villager(look)


# ---------- the villager (VillagerBuilder: one merged 13 x (leg_h + torso_h + 7) x 8 volume) ----------

## The villager from an NpcLook (NpcLook.generate(seed) / from_reference_villager()), built on the people
## kit unless the look names its own. A Dictionary of palette-group swaps (the spike's stand-in looks:
## tunic, trous, hair, boot, belt, skin) is still accepted.
static func villager(look_or_swaps: Variant = null) -> Dictionary:
	var look: NpcLook
	if look_or_swaps is NpcLook:
		look = look_or_swaps
	else:
		look = NpcLook.from_reference_villager()
		if look_or_swaps is Dictionary:
			var sw: Dictionary = look_or_swaps
			for k: String in sw:
				if k in ["tunic", "trous", "hair", "boot", "belt"]:
					look.slots[StringName(k)] = StringName(sw[k])
			if sw.has("skin"):
				look.face[&"skin_shift"] = int(sw.skin)
	var pal := VoxelPalette.new(look.kit if look.kit != &"" else &"people")
	for role: StringName in look.slots.keys():
		if not pal.groups.has(look.slots[role]):
			look.slots.erase(role)                      # a group this kit lacks falls back to the role's own
	var vol := VillagerBuilder.new(pal, look).build()
	var ty: int = int(look.dim(&"leg_h", 9)) - 1
	var tt: int = ty + int(look.dim(&"torso_h", 11)) - 1
	var joints := villager_joints(ty, tt)
	var sp := split(vol, pal, villager_classifier(ty, tt))
	var rd := describe(sp, joints, Vector3(6.5, 0.0, 3.5),
			{&"weapon_r": [&"hand_r", Vector3(1.0, ty + 3, 4.0)], &"weapon_l": [&"hand_l", Vector3(12.0, ty + 3, 4.0)]},
			Vector3(6.5, tt + 3, 7.0), float(tt + 8))
	rd.palette = pal
	rd.look = look
	rd.craft_profile = _villager_craft_profile(look)
	return rd


## Joints for a villager whose torso starts at row ty (the hem) and whose shoulders are row tt; the
## reference figure (ty 8, tt 18) gives the spike's table exactly.
static func villager_joints(ty: int, tt: int) -> Dictionary:
	return {
		&"hips": Vector3(6.5, ty + 1, 3.5), &"torso": Vector3(6.5, ty + 3, 3.5), &"head": Vector3(6.5, tt, 3.5),
		&"upper_arm_r": Vector3(1.0, tt - 1, 4.0), &"lower_arm_r": Vector3(1.0, tt - 3, 4.0), &"hand_r": Vector3(1.0, tt - 5, 4.0),
		&"upper_arm_l": Vector3(12.0, tt - 1, 4.0), &"lower_arm_l": Vector3(12.0, tt - 3, 4.0), &"hand_l": Vector3(12.0, tt - 5, 4.0),
		&"upper_leg_r": Vector3(4.5, ty, 3.5), &"lower_leg_r": Vector3(4.5, ty - 3, 3.5), &"foot_r": Vector3(4.5, 2.0, 3.5),
		&"upper_leg_l": Vector3(8.5, ty, 3.5), &"lower_leg_l": Vector3(8.5, ty - 3, 3.5), &"foot_l": Vector3(8.5, 2.0, 3.5),
	}


## The reference table (ty 8, tt 18), kept for tools and tests.
const VILLAGER_JOINTS := {
	&"hips": Vector3(6.5, 9.0, 3.5), &"torso": Vector3(6.5, 11.0, 3.5), &"head": Vector3(6.5, 18.0, 3.5),
	&"upper_arm_r": Vector3(1.0, 17.0, 4.0), &"lower_arm_r": Vector3(1.0, 15.0, 4.0), &"hand_r": Vector3(1.0, 13.0, 4.0),
	&"upper_arm_l": Vector3(12.0, 17.0, 4.0), &"lower_arm_l": Vector3(12.0, 15.0, 4.0), &"hand_l": Vector3(12.0, 13.0, 4.0),
	&"upper_leg_r": Vector3(4.5, 8.0, 3.5), &"lower_leg_r": Vector3(4.5, 5.0, 3.5), &"foot_r": Vector3(4.5, 2.0, 3.5),
	&"upper_leg_l": Vector3(8.5, 8.0, 3.5), &"lower_leg_l": Vector3(8.5, 5.0, 3.5), &"foot_l": Vector3(8.5, 2.0, 3.5),
}


## VillagerBuilder's part boxes: legs x 3..5 / 7..9 below the hem, torso ty..tt, arms x 0..1 / 11..12
## from ty+2 to tt-1 (fists ty+2..ty+4, cuff ty+5), head (and hat) from tt up.
static func villager_classifier(ty: int, tt: int) -> Callable:
	return func(x: int, y: int, z: int) -> StringName:
		if y >= tt:
			return &"head"
		if (x <= 1 or x >= 11) and y >= ty + 2 and y <= tt - 1 and z >= 2 and z <= 5:
			var s := &"_r" if x <= 1 else &"_l"
			if y <= ty + 4:
				return StringName("hand" + s)
			if y <= ty + 6:
				return StringName("lower_arm" + s)
			return StringName("upper_arm" + s)
		if y <= ty - 1:
			var s := &"_r" if x <= 6 else &"_l"
			if y <= 1:
				return StringName("foot" + s)
			if y <= ty - 4:
				return StringName("lower_leg" + s)
			return StringName("upper_leg" + s)
		return &"hips" if y <= ty + 2 else &"torso"


# ---------- the CharacterKit people (body / head / hands volumes, drawn posed) ----------

## A kit figure from its builder's parts() plus a joint table. `table` keys:
##   joints {bone: Vector3 body voxels}; caps {bone: [a, b, radius]} body-volume classifier;
##   hands_bone (where the hands volume goes, default hand_r); posture; eye (head-relative, optional);
##   bind_extra {bone: Basis} (beyond the automatic limb binds); torso_bind (bool).
## The head volume goes whole to the head bone (pivot on the neck), the hands volume whole to one hand
## (both hands hold the same mug / tankard / lute). The rig origin is under the neck, as VoxelNpc places
## the figure, so a rigged figure stands exactly where its VoxelNpc stood.
static func kit_figure(builder_parts: Dictionary, pal: VoxelPalette, table: Dictionary, archetype: StringName) -> Dictionary:
	var neck: Vector3 = builder_parts.neck
	var pivot: Vector3 = builder_parts.pivot
	var head_off := Vector3i((neck - pivot).round())
	var sources := [{volume = builder_parts.body, offset = Vector3i.ZERO, classify = capsule_classifier(table.caps)},
		{volume = builder_parts.head, offset = head_off, bone = &"head"}]
	var hands_bone: StringName = table.get("hands_bone", &"hand_r")
	if builder_parts.has("hands"):
		var hp: Vector3 = builder_parts.hands_pivot
		var ha: Vector3 = builder_parts.hands_at
		sources.append({volume = builder_parts.hands, offset = Vector3i((ha - hp).round()), bone = hands_bone})
	var sp := split_sources(sources, pal)
	var joints: Dictionary = (table.joints as Dictionary).duplicate()
	joints[&"head"] = neck
	# Bones without voxels still need joints (a skirt hides the legs): fill any gap from the parent.
	for b: StringName in BONES:
		if not joints.has(b):
			var par: StringName = PARENT[b]
			joints[b] = (joints[par] as Vector3) + Vector3(0, -1, 0) if par != &"" else neck - Vector3(0, 8, 0)
	var hs: Vector3i = builder_parts.head_size
	var top := 0.0
	for b: StringName in sp:
		top = maxf(top, float((sp[b].origin as Vector3i).y + (sp[b].volume as VoxelVolume).get_size().y))
	var eye: Vector3 = table.get("eye", Vector3(neck.x, neck.y + hs.y * 0.4, neck.z + hs.z * 0.35))
	var hand_r: Vector3 = joints[&"hand_r"]
	var hand_l: Vector3 = joints[&"hand_l"]
	var rd := describe(sp, joints, Vector3(neck.x, 0.0, neck.z),
			{&"weapon_r": [&"hand_r", hand_r + Vector3(0, -1, 0)], &"weapon_l": [&"hand_l", hand_l + Vector3(0, -1, 0)]},
			eye, top)
	rd.archetype = archetype
	rd.posture = table.get("posture", &"stand")
	rd.action = builder_parts.get("action", &"")
	rd.palette = pal
	rd.craft_profile = _archetype_craft_profile(archetype)
	_bind(rd, table)
	return rd


## Authored orientations: each limb bone's bind turns -y onto the direction to its child joint; hands
## follow their forearm; the torso (optional) turns +y onto the neck. authored_pose is the local euler
## that reproduces them (pose_b = bind[parent]^-1 * bind[b]).
static func _bind(rd: Dictionary, table: Dictionary) -> void:
	var joints: Dictionary = rd.joints
	var bind := {}
	for b: StringName in LIMB_CHILD:
		var d: Vector3 = (joints[LIMB_CHILD[b]] as Vector3) - (joints[b] as Vector3)
		if d.length() > 0.5:
			bind[b] = _arc(Vector3.DOWN, d.normalized())
	for s: String in ["_r", "_l"]:
		var lo := StringName("lower_arm" + s)
		if bind.has(lo):
			bind[StringName("hand" + s)] = bind[lo]
	if table.get("torso_bind", false):
		var d: Vector3 = (joints[&"head"] as Vector3) - (joints[&"torso"] as Vector3)
		bind[&"torso"] = _arc(Vector3.UP, d.normalized())
	var extra: Dictionary = table.get("bind_extra", {})
	for b: StringName in extra:
		bind[b] = extra[b]
	rd.bind = bind
	var authored := {}
	for b: StringName in BONES:
		var par: StringName = PARENT[b]
		var pb: Basis = bind.get(par, Basis.IDENTITY)
		var bb: Basis = bind.get(b, Basis.IDENTITY)
		var local := pb.inverse() * bb
		if not local.is_equal_approx(Basis.IDENTITY):
			authored[b] = local.get_euler()
	rd.authored_pose = authored


## The rotation taking unit vector a onto unit vector b (shortest arc).
static func _arc(a: Vector3, b: Vector3) -> Basis:
	var axis := a.cross(b)
	var d := clampf(a.dot(b), -1.0, 1.0)
	if axis.length_squared() < 1e-8:
		return Basis.IDENTITY if d > 0.0 else Basis(Vector3.RIGHT, PI)
	return Basis(axis.normalized(), acos(d))


static func _arm_caps(sh: Vector3, el: Vector3, wr: Vector3, side: String, r_up: float, r_lo: float, fist: Vector3, r_fist: float) -> Dictionary:
	return {StringName("upper_arm" + side): [sh, el, r_up], StringName("lower_arm" + side): [el, wr, r_lo],
		StringName("hand" + side): [wr, wr + fist, r_fist]}


## The innkeeper of the Sunken Flagon: a skirt to the floor (no legs), arms forward to the tankard.
static func innkeeper(look: NpcLook = null) -> Dictionary:
	if look == null:
		look = NpcLook.from_reference_innkeeper()
	var pal := VoxelPalette.new(look.kit if look.kit != &"" else &"dungeon")   # the inn's kit builders use the dungeon palette
	var b := InnkeeperBuilder.new(pal, look)
	b.build()
	var caps := {&"hips": [Vector3(12, 0, 9), Vector3(12, 8.5, 9), 7.6], &"torso": [Vector3(12, 9.5, 9), Vector3(12, 16.5, 9), 7.0]}
	var j := {&"hips": Vector3(12, 6, 9), &"torso": Vector3(12, 10, 9)}
	for side: int in [-1, 1]:
		var s := "_r" if side < 0 else "_l"
		var sh := Vector3(12 + side * 7.8, 15.0, 9.0)
		var el := Vector3(12 + side * 8.6, 11.5, 12.0)
		var wr := Vector3(12 + side * 3.2, 14.0, 16.5)
		caps.merge(_arm_caps(sh, el, wr, s, 2.6, 1.9, Vector3(0, 0, 1.5), 1.6))
		j[StringName("upper_arm" + s)] = sh
		j[StringName("lower_arm" + s)] = el
		j[StringName("hand" + s)] = wr
		j[StringName("upper_leg" + s)] = Vector3(12 + side * 3, 6, 9)
		j[StringName("lower_leg" + s)] = Vector3(12 + side * 3, 3, 9)
		j[StringName("foot" + s)] = Vector3(12 + side * 3, 1, 9)
	return kit_figure(b.parts(), pal, {joints = j, caps = caps, posture = &"stand"}, &"innkeeper")


## The dungeon shopkeeper: short stout legs and curled boots, arms reaching forward to the counter.
static func trader(look: NpcLook = null) -> Dictionary:
	if look == null:
		look = NpcLook.from_reference_trader()
	var pal := VoxelPalette.new(look.kit if look.kit != &"" else &"dungeon")   # the inn's kit builders use the dungeon palette
	var b := TraderBuilder.new(pal, look)
	b.build()
	var caps := {&"hips": [Vector3(11, 5.5, 8.5), Vector3(11, 8.0, 8.5), 6.8], &"torso": [Vector3(11, 9.0, 8.5), Vector3(11, 15.0, 8.5), 7.0]}
	var j := {&"hips": Vector3(11, 7, 8.5), &"torso": Vector3(11, 10, 8.5)}
	for side: int in [-1, 1]:
		var s := "_r" if side < 0 else "_l"
		var lx := 11.0 + side * 3.0
		var sh := Vector3(11 + side * 7.0, 13.5, 8.5)
		var el := Vector3(11 + side * 8.2, 10.0, 11.5)
		var wr := Vector3(11 + side * 5.0, 11.0, 16.0)
		caps.merge(_arm_caps(sh, el, wr, s, 2.3, 1.9, Vector3(0, -0.3, 3.0), 2.0))
		caps[StringName("upper_leg" + s)] = [Vector3(lx, 6.0, 8.5), Vector3(lx, 4.5, 8.5), 2.2]
		caps[StringName("lower_leg" + s)] = [Vector3(lx, 4.5, 8.5), Vector3(lx, 3.0, 8.5), 2.2]
		caps[StringName("foot" + s)] = [Vector3(lx, 1.2, 8.0), Vector3(lx, 1.5, 13.0), 2.6]
		j[StringName("upper_arm" + s)] = sh
		j[StringName("lower_arm" + s)] = el
		j[StringName("hand" + s)] = wr
		j[StringName("upper_leg" + s)] = Vector3(lx, 6.5, 8.5)
		j[StringName("lower_leg" + s)] = Vector3(lx, 4.5, 8.5)
		j[StringName("foot" + s)] = Vector3(lx, 2.5, 8.5)
	return kit_figure(b.parts(), pal, {joints = j, caps = caps, posture = &"stand"}, &"trader")


## The goblin priest: a cassock to the floor (feet only), hunched, long arms reaching to the lectern.
static func priest(look: NpcLook = null) -> Dictionary:
	if look == null:
		look = NpcLook.from_reference_priest()
	var pal := VoxelPalette.new(look.kit if look.kit != &"" else &"dungeon")   # the inn's kit builders use the dungeon palette
	var b := GoblinPriestBuilder.new(pal, look)
	b.build()
	var caps := {&"hips": [Vector3(12, 1.5, 11), Vector3(12, 7.5, 11.5), 6.6], &"torso": [Vector3(12, 8.5, 12), Vector3(12, 17.5, 12.5), 5.8]}
	var j := {&"hips": Vector3(12, 6, 11.5), &"torso": Vector3(12, 9, 12)}
	for side: int in [-1, 1]:
		var s := "_r" if side < 0 else "_l"
		var fx := 9.0 if side < 0 else 15.0
		var sh := Vector3(12 + side * 5.2, 13.5, 12.5)
		var el := Vector3(12 + side * 5.8, 10.5, 17.0)
		var wr := Vector3(12 + side * 4.0, 10.5, 21.0)
		caps.merge(_arm_caps(sh, el, wr, s, 1.8, 1.7, Vector3(0, -0.5, 3.0), 1.6))
		caps[StringName("foot" + s)] = [Vector3(fx, 0.5, 11.0), Vector3(fx, 0.5, 17.5), 1.8]
		j[StringName("upper_arm" + s)] = sh
		j[StringName("lower_arm" + s)] = el
		j[StringName("hand" + s)] = wr
		j[StringName("upper_leg" + s)] = Vector3(fx, 6.0, 11.5)
		j[StringName("lower_leg" + s)] = Vector3(fx, 3.5, 11.5)
		j[StringName("foot" + s)] = Vector3(fx, 1.0, 11.5)
	return kit_figure(b.parts(), pal, {joints = j, caps = caps, posture = &"stand"}, &"priest")


## The prisoner: thin legs in ragged trousers, bare feet, arms raised forward to the bars.
static func prisoner(look: NpcLook = null) -> Dictionary:
	if look == null:
		look = NpcLook.from_reference_prisoner()
	var pal := VoxelPalette.new(look.kit if look.kit != &"" else &"dungeon")   # the inn's kit builders use the dungeon palette
	var b := PrisonerBuilder.new(pal, look)
	b.build()
	var caps := {&"hips": [Vector3(11, 5.0, 10.5), Vector3(11, 9.0, 10.5), 5.4], &"torso": [Vector3(11, 10.0, 10.5), Vector3(11, 16.5, 10.5), 5.8]}
	var j := {&"hips": Vector3(11, 8.5, 10.5), &"torso": Vector3(11, 10.5, 10.5)}
	for side: int in [-1, 1]:
		var s := "_r" if side < 0 else "_l"
		var hip := Vector3(11 + side * 2.2, 8.5, 10.0)
		var knee := Vector3(11 + side * 2.4, 5.0, 10.0)
		var ankle := Vector3(11 + side * 2.6, 1.5, 10.0)
		var sh := Vector3(11 + side * 5.6, 15.0, 10.0)
		var el := Vector3(11 + side * 6.8, 13.0, 14.5)
		var wr := Vector3(11 + side * 4.2, 16.5, 18.5)
		caps.merge(_arm_caps(sh, el, wr, s, 1.7, 1.3, Vector3(0, 0.6, 2.4), 1.7))
		caps[StringName("upper_leg" + s)] = [hip, knee, 1.7]
		caps[StringName("lower_leg" + s)] = [knee, ankle + Vector3(0, 0.6, 0), 1.6]
		caps[StringName("foot" + s)] = [Vector3(ankle.x, 0.5, 8.0), Vector3(ankle.x, 0.5, 13.5), 1.8]
		j[StringName("upper_arm" + s)] = sh
		j[StringName("lower_arm" + s)] = el
		j[StringName("hand" + s)] = wr
		j[StringName("upper_leg" + s)] = hip
		j[StringName("lower_leg" + s)] = knee
		j[StringName("foot" + s)] = ankle
	return kit_figure(b.parts(), pal, {joints = j, caps = caps, posture = &"stand"}, &"prisoner")


## An inn patron (PatronBuilder recipe; seated on a bench or standing), girth from the recipe.
static func patron(look: NpcLook) -> Dictionary:
	var b := PatronBuilder.new(look)
	b.build()
	var pal: VoxelPalette = b.pal
	var p := b.parts()
	var g: float = float(look.recipe.get("girth", 1.0))
	var seated: bool = look.recipe.get("pose", &"sit") != &"stand"
	var neck: Vector3 = p.neck
	var ha: Vector3 = p.hands_at
	var cz := neck.z
	var caps := {}
	var j := {}
	if seated:
		caps[&"hips"] = [Vector3(12, 9.5, 8.0), Vector3(12, 12.5, 8.0), 6.6 * g]
		j[&"hips"] = Vector3(12, 11.0, 8.5)
	else:
		caps[&"hips"] = [Vector3(12, 8.5, 9.0), Vector3(12, 11.0, 9.0), 6.4 * g]
		j[&"hips"] = Vector3(12, 10.0, 9.0)
	caps[&"torso"] = [Vector3(12, neck.y - 7.5, cz), Vector3(12, neck.y - 0.5, cz), 6.6 * g]
	j[&"torso"] = Vector3(12, neck.y - 7.0, cz)
	for side: int in [-1, 1]:
		var s := "_r" if side < 0 else "_l"
		var x := 12.0 + side * 3.4 * g
		var sh := Vector3(12.0 + side * 6.4 * g, neck.y - 1.8, cz)
		var el := Vector3(12.0 + side * 7.4 * g, ha.y - 0.8, cz + 3.8)
		var wr := Vector3(12.0 + side * 4.2, ha.y, ha.z - 1.2)
		caps.merge(_arm_caps(sh, el, wr, s, 2.2, 2.0, Vector3(0, 0, 1.0), 1.9))
		if seated:
			var hip := Vector3(x, 10.8, 7.5)
			var knee := Vector3(x, 10.4, 16.0)
			var ankle := Vector3(x, 2.6, 17.0)
			caps[StringName("upper_leg" + s)] = [hip + Vector3(0, 0, 1.0), knee - Vector3(0, 0, 0.4), 2.7 * g]
			caps[StringName("lower_leg" + s)] = [knee + Vector3(0, -0.4, 0.2), ankle + Vector3(0, 0.6, 0), 2.2]
			caps[StringName("foot" + s)] = [Vector3(x, 1.6, 16.5), Vector3(x, 1.6, 20.5), 2.3]
			j[StringName("upper_leg" + s)] = hip
			j[StringName("lower_leg" + s)] = knee
			j[StringName("foot" + s)] = ankle
		else:
			var hip := Vector3(x, 9.5, 9.0)
			var knee := Vector3(x, 5.8, 9.3)
			var ankle := Vector3(x, 2.4, 9.6)
			caps[StringName("upper_leg" + s)] = [hip, knee, 2.5 * g]
			caps[StringName("lower_leg" + s)] = [knee, ankle + Vector3(0, 0.4, 0), 2.3]
			caps[StringName("foot" + s)] = [Vector3(x, 1.5, 9.0), Vector3(x, 1.5, 13.0), 2.3]
			j[StringName("upper_leg" + s)] = hip
			j[StringName("lower_leg" + s)] = knee
			j[StringName("foot" + s)] = ankle
		j[StringName("upper_arm" + s)] = sh
		j[StringName("lower_arm" + s)] = el
		j[StringName("hand" + s)] = wr
	var rd := kit_figure(p, pal, {joints = j, caps = caps, posture = &"sit" if seated else &"stand"}, &"patron")
	rd.look = look
	return rd


## The crypt's dead: slumped against a wall (legs out) or hung by the wrists (knees buckled).
static func skeleton(look: NpcLook) -> Dictionary:
	var b := SkeletonBuilder.new(look)
	b.build()
	var pal: VoxelPalette = b.pal
	var p := b.parts()
	var hung: bool = b.pose == &"hung"
	var pelvis := Vector3(12, 9.0, 8.0) if hung else Vector3(12, 3.0, 6.0)
	var neck: Vector3 = p.neck
	var caps := {&"hips": [pelvis + Vector3(0, -1.5, 0), pelvis + Vector3(0, 1.5, 0), 3.6],
		&"torso": [pelvis.lerp(neck, 0.2), neck - Vector3(0, 0.5, 0), 4.8]}
	var j := {&"hips": pelvis, &"torso": pelvis.lerp(neck, 0.2)}
	for s: int in [-1, 1]:
		var side := "_r" if s < 0 else "_l"
		var hip := pelvis + Vector3(s * 2.8, 0, 1.0)
		var knee: Vector3
		var foot: Vector3
		var el: Vector3
		var wr: Vector3
		if hung:
			knee = Vector3(12 + s * 3.0, 4.5, 12.0)
			foot = Vector3(12 + s * 3.2, 0.5, 8.5)
			el = Vector3(12 + s * 7.0, 25.0, 8.0)
			wr = Vector3(12 + s * 3.0, 28.5, 7.5)
		else:
			knee = Vector3(12 + s * 3.6, 4.5, 13.5)
			foot = Vector3(12 + s * (4.2 + s * 0.6), 1.0, 21.0)
			el = Vector3(12 + s * 6.4, 8.0, 6.5)
			wr = Vector3(12 + s * 7.4, 1.4, 9.0)
		var sh := neck + Vector3(s * 5.2, -1.8, 0.5)
		caps[StringName("upper_leg" + side)] = [hip, knee, 1.4]
		caps[StringName("lower_leg" + side)] = [knee, foot, 1.4]
		caps[StringName("foot" + side)] = [foot + Vector3(0, -0.3, 0.6), foot + Vector3(0, -0.2, 3.6), 1.4]
		caps[StringName("upper_arm" + side)] = [sh, el, 1.3]
		caps[StringName("lower_arm" + side)] = [el, wr, 1.2]
		caps[StringName("hand" + side)] = [wr, wr + (Vector3(0, 1.5, 0) if hung else Vector3(0, -1.0, 2.5)), 1.6]
		j[StringName("upper_leg" + side)] = hip
		j[StringName("lower_leg" + side)] = knee
		j[StringName("foot" + side)] = foot
		j[StringName("upper_arm" + side)] = sh
		j[StringName("lower_arm" + side)] = el
		j[StringName("hand" + side)] = wr
	var rd := kit_figure(p, pal, {joints = j, caps = caps, posture = &"hang" if hung else &"slump", torso_bind = not hung}, &"skeleton")
	rd.look = look
	return rd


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


# ---------- Phase 5: sculpted medieval silhouette craft & OrganicPropMaterials PBR ----------

static func _villager_craft_profile(look: NpcLook) -> Dictionary:
	var tunic_slot: StringName = look.slot(&"tunic") if look != null else &"tunic"
	return {
		"enabled": true,
		"pauldrons": true,
		"surcoat_belt": true,
		"cloak_collar": true,
		"greaves_boots": true,
		"helm_visor": true,
		"tunic_group": tunic_slot,
	}


static func _archetype_craft_profile(archetype: StringName) -> Dictionary:
	if archetype == &"skeleton":
		return {"enabled": false}
	if archetype == &"prisoner":
		return {
			"enabled": true,
			"pauldrons": false,
			"surcoat_belt": true,
			"cloak_collar": false,
			"greaves_boots": false,
			"helm_visor": false,
			"tunic_group": &"leather",
		}
	return {
		"enabled": true,
		"pauldrons": false,
		"surcoat_belt": true,
		"cloak_collar": true,
		"greaves_boots": archetype != &"innkeeper" and archetype != &"priest",
		"helm_visor": false,
		"tunic_group": archetype,
	}


## Shared cached PBR ShaderMaterial (pbr_surface_triplanar.gdshader via OrganicPropMaterials)
## for stylized medieval character armor, leather, brass trim, and woven cloaks/surcoats.
static func craft_material(role: StringName, tunic_group: StringName = &"") -> Material:
	match role:
		&"metal_steel":
			return OrganicPropMaterials.get_material("tempered_steel")
		&"metal_iron":
			return OrganicPropMaterials.get_material("forged_iron")
		&"brass":
			return OrganicPropMaterials.get_material("polished_brass")
		&"leather":
			return OrganicPropMaterials.get_material("leather_brown")
		&"cloak", &"surcoat":
			var tg := String(tunic_group).to_lower()
			if tg.contains("blue") or tg.contains("navy") or tg.contains("teal") or tg.contains("slate") or tg == "trader":
				return OrganicPropMaterials.get_material("banner_royal_blue")
			if tg.contains("red") or tg.contains("crimson") or tg.contains("burgundy") or tg.contains("rust") or tg == "innkeeper":
				return OrganicPropMaterials.get_material("banner_crimson")
			if tg.contains("green") or tg.contains("moss") or tg.contains("olive") or tg.contains("forest") or tg == "tunic":
				return OrganicPropMaterials.get_material("banner_forest_green")
			if tg.contains("leather") or tg.contains("brown"):
				return OrganicPropMaterials.get_material("leather_brown")
			return OrganicPropMaterials.get_material("banner_royal_blue") if role == &"surcoat" else OrganicPropMaterials.get_material("banner_crimson")
	return OrganicPropMaterials.get_material("leather_brown")


## Attaches beveled/chamfered procedural medieval craft meshes (pauldrons, tapered surcoat & belt,
## collared cloak shoulder drape, shaped greaves/boots, metallic helm visor) onto an existing
## VoxelRig's bones using OrganicPropMaterials PBR shading while leaving rd.parts voxel volumes intact.
static func apply_visual_craft(rig: VoxelRig, rig_desc: Dictionary, options: Dictionary = {}) -> Dictionary:
	var attached := {}
	if rig == null or rig.bones.is_empty() or not VoxelRig.legacy_gear:
		return attached
	# Idempotent: clear prior Craft_* nodes before rebuilding.
	for b_key in rig.bones:
		var bn := rig.bones[b_key] as Node3D
		if bn == null:
			continue
		for ch in bn.get_children():
			if String(ch.name).begins_with(CRAFT_PREFIX):
				bn.remove_child(ch)
				ch.free()

	var prof: Dictionary = (rig_desc.get("craft_profile", {}) as Dictionary).duplicate()
	if prof.is_empty():
		var arch: StringName = rig_desc.get("archetype", &"villager")
		prof = _villager_craft_profile(rig_desc.get("look", null)) if arch == &"villager" else _archetype_craft_profile(arch)
	for k in options:
		prof[k] = options[k]
	if not bool(prof.get("enabled", true)):
		return attached

	var tg: StringName = StringName(prof.get("tunic_group", &"tunic"))
	var mat_steel := craft_material(&"metal_steel", tg)
	var mat_iron := craft_material(&"metal_iron", tg)
	var mat_brass := craft_material(&"brass", tg)
	var mat_leather := craft_material(&"leather", tg)
	var mat_cloak := craft_material(&"cloak", tg)
	var mat_surcoat := craft_material(&"surcoat", tg)

	# 1. Beveled/chamfered pauldrons over upper arms.
	if bool(prof.get("pauldrons", false)):
		if rig.bones.has(&"upper_arm_r"):
			var pr := _make_craft_mesh("Craft_PauldronR", _cached_craft_mesh(&"pauldron_r"), mat_iron)
			pr.position = Vector3(-0.35 * S, 0.45 * S, 0.0)
			(rig.bones[&"upper_arm_r"] as Node3D).add_child(pr)
			attached[&"pauldron_r"] = pr
		if rig.bones.has(&"upper_arm_l"):
			var pl := _make_craft_mesh("Craft_PauldronL", _cached_craft_mesh(&"pauldron_l"), mat_iron)
			pl.position = Vector3(0.35 * S, 0.45 * S, 0.0)
			(rig.bones[&"upper_arm_l"] as Node3D).add_child(pl)
			attached[&"pauldron_l"] = pl

	# 2. Tapered surcoat chest trim, cinched leather belt & polished brass buckle.
	if bool(prof.get("surcoat_belt", false)):
		if rig.bones.has(&"torso"):
			var torso_n := rig.bones[&"torso"] as Node3D
			var surcoat := _make_craft_mesh("Craft_Surcoat", _cached_craft_mesh(&"surcoat"), mat_surcoat)
			surcoat.position = Vector3(0.0, 3.0 * S, 0.45 * S)
			torso_n.add_child(surcoat)
			attached[&"surcoat"] = surcoat
		if rig.bones.has(&"hips"):
			var hips_n := rig.bones[&"hips"] as Node3D
			var belt := _make_craft_mesh("Craft_Belt", _cached_craft_mesh(&"belt"), mat_leather)
			belt.position = Vector3(0.0, 1.0 * S, 0.45 * S)
			hips_n.add_child(belt)
			attached[&"belt"] = belt
			var buckle := _make_craft_mesh("Craft_BeltBuckle", _cached_craft_mesh(&"belt_buckle"), mat_brass)
			buckle.position = Vector3(0.0, 1.0 * S, 3.55 * S)
			hips_n.add_child(buckle)
			attached[&"belt_buckle"] = buckle

	# 3. Collared cloak shoulder drape framing the neck & upper back.
	if bool(prof.get("cloak_collar", false)) and rig.bones.has(&"torso"):
		var torso_n := rig.bones[&"torso"] as Node3D
		var collar := _make_craft_mesh("Craft_CloakCollar", _cached_craft_mesh(&"cloak_collar"), mat_cloak)
		collar.position = Vector3(0.0, 6.4 * S, 0.2 * S)
		torso_n.add_child(collar)
		attached[&"cloak_collar"] = collar
		var drape := _make_craft_mesh("Craft_CloakDrape", _cached_craft_mesh(&"cloak_drape"), mat_cloak)
		drape.position = Vector3(0.0, 2.5 * S, -2.9 * S)
		torso_n.add_child(drape)
		attached[&"cloak_drape"] = drape

	# 4. Shaped greaves & cuffed reinforced boots.
	if bool(prof.get("greaves_boots", false)):
		for side_tag: String in ["_r", "_l"]:
			var leg_b := StringName("lower_leg" + side_tag)
			if rig.bones.has(leg_b):
				var gr := _make_craft_mesh("Craft_Greave" + side_tag.to_upper(), _cached_craft_mesh(&"greave"), mat_leather)
				gr.position = Vector3(0.0, -1.4 * S, 0.2 * S)
				(rig.bones[leg_b] as Node3D).add_child(gr)
				attached[StringName("greave" + side_tag)] = gr
			var foot_b := StringName("foot" + side_tag)
			if rig.bones.has(foot_b):
				var bc := _make_craft_mesh("Craft_BootCap" + side_tag.to_upper(), _cached_craft_mesh(&"boot_cap"), mat_leather)
				bc.position = Vector3(0.0, -0.95 * S, 0.65 * S)
				(rig.bones[foot_b] as Node3D).add_child(bc)
				attached[StringName("boot_cap" + side_tag)] = bc

	# 5. Sculpted metallic helm brow visor / nasal guard (open-face so eyes remain readable).
	if bool(prof.get("helm_visor", false)) and rig.bones.has(&"head"):
		var head_n := rig.bones[&"head"] as Node3D
		var visor := _make_craft_mesh("Craft_HelmVisor", _cached_craft_mesh(&"helm_visor"), mat_steel)
		visor.position = Vector3(0.0, 5.8 * S, 0.1 * S)
		head_n.add_child(visor)
		attached[&"helm_visor"] = visor

	return attached


## Sets render layers on all Craft_* visual attachment meshes attached to the listed bones.
## Called alongside VoxelRig.set_part_layers() so 1st-person hides the player's own armor cleanly.
static func set_craft_layers(rig: VoxelRig, parts: Array, layers: int) -> void:
	if rig == null:
		return
	for b: StringName in parts:
		if not rig.bones.has(b):
			continue
		var bn := rig.bones[b] as Node3D
		if bn == null:
			continue
		for ch in bn.get_children():
			if ch is GeometryInstance3D and String(ch.name).begins_with(CRAFT_PREFIX):
				(ch as GeometryInstance3D).layers = layers


## Returns all Craft_* MeshInstance3D attachments currently mounted on a VoxelRig.
static func get_craft_meshes(rig: VoxelRig) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if rig == null:
		return out
	for b_key in rig.bones:
		var bn := rig.bones[b_key] as Node3D
		if bn == null:
			continue
		for ch in bn.get_children():
			if ch is MeshInstance3D and String(ch.name).begins_with(CRAFT_PREFIX):
				out.append(ch as MeshInstance3D)
	return out


## Clears cached procedural craft ArrayMeshes.
static func clear_craft_caches() -> void:
	_craft_mesh_cache.clear()


static func _make_craft_mesh(node_name: String, mesh: ArrayMesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	if mat != null and mesh != null:
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, mat)
	return mi


static func _cached_craft_mesh(kind: StringName) -> ArrayMesh:
	if _craft_mesh_cache.has(kind):
		return _craft_mesh_cache[kind] as ArrayMesh
	var m: ArrayMesh
	match kind:
		&"pauldron_r":
			m = _build_pauldron_mesh(-1.0)
		&"pauldron_l":
			m = _build_pauldron_mesh(1.0)
		&"surcoat":
			m = _build_tapered_surcoat_mesh()
		&"belt":
			m = _build_beveled_frustum_mesh(Vector3(9.4 * S, 1.9 * S, 6.5 * S), Vector3(9.6 * S, 1.9 * S, 6.6 * S), 0.35 * S)
		&"belt_buckle":
			m = _build_beveled_frustum_mesh(Vector3(1.8 * S, 1.7 * S, 0.55 * S), Vector3(1.5 * S, 1.4 * S, 0.45 * S), 0.16 * S)
		&"cloak_collar":
			m = _build_cloak_collar_mesh()
		&"cloak_drape":
			m = _build_cloak_drape_mesh()
		&"greave":
			m = _build_beveled_frustum_mesh(Vector3(3.15 * S, 3.1 * S, 5.15 * S), Vector3(3.35 * S, 3.1 * S, 5.35 * S), 0.35 * S)
		&"boot_cap":
			m = _build_beveled_frustum_mesh(Vector3(3.25 * S, 1.95 * S, 6.15 * S), Vector3(3.1 * S, 1.95 * S, 5.75 * S), 0.32 * S)
		&"helm_visor":
			m = _build_helm_visor_mesh()
		_:
			m = _build_beveled_frustum_mesh(Vector3(2.0 * S, 2.0 * S, 2.0 * S), Vector3(2.0 * S, 2.0 * S, 2.0 * S), 0.25 * S)
	_craft_mesh_cache[kind] = m
	return m


## Builds a chamfered/beveled frustum prism with smooth faceted bevel bands and vertical vertex AO.
static func _build_beveled_frustum_mesh(bot_size: Vector3, top_size: Vector3, bevel: float, top_shift: Vector3 = Vector3.ZERO) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := bot_size.y
	var b := clampf(bevel, 0.002, minf(h * 0.3, minf(bot_size.x, bot_size.z) * 0.28))
	var rings: Array[Dictionary] = [
		{"y": -h * 0.5, "sx": maxf(bot_size.x - b * 2.0, 0.004), "sz": maxf(bot_size.z - b * 2.0, 0.004), "off": Vector3.ZERO, "ao": 0.78},
		{"y": -h * 0.5 + b, "sx": bot_size.x, "sz": bot_size.z, "off": top_shift * 0.15, "ao": 0.88},
		{"y": h * 0.5 - b, "sx": top_size.x, "sz": top_size.z, "off": top_shift * 0.85, "ao": 0.96},
		{"y": h * 0.5, "sx": maxf(top_size.x - b * 2.0, 0.004), "sz": maxf(top_size.z - b * 2.0, 0.004), "off": top_shift, "ao": 1.0},
	]
	_emit_chamfered_loft(st, rings)
	st.generate_normals()
	return st.commit()


## Builds a layered, arched medieval pauldron with beveled shoulder cap and outer lames.
static func _build_pauldron_mesh(side_sign: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Dictionary] = [
		{"y": -2.0 * S, "sx": 2.9 * S, "sz": 4.5 * S, "off": Vector3(side_sign * 0.45 * S, 0.0, 0.0), "ao": 0.78},
		{"y": -1.1 * S, "sx": 3.4 * S, "sz": 4.9 * S, "off": Vector3(side_sign * 0.35 * S, 0.0, 0.0), "ao": 0.88},
		{"y": 0.3 * S, "sx": 3.5 * S, "sz": 4.8 * S, "off": Vector3(side_sign * 0.15 * S, 0.0, 0.0), "ao": 0.96},
		{"y": 1.2 * S, "sx": 2.6 * S, "sz": 3.8 * S, "off": Vector3(-side_sign * 0.25 * S, 0.0, 0.0), "ao": 1.0},
	]
	_emit_chamfered_loft(st, rings)
	st.generate_normals()
	return st.commit()


## Builds a heroically tapered medieval surcoat torso shell (broad upper chest tapering to waist).
static func _build_tapered_surcoat_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Dictionary] = [
		{"y": -2.8 * S, "sx": 9.2 * S, "sz": 6.1 * S, "off": Vector3.ZERO, "ao": 0.80},
		{"y": -1.2 * S, "sx": 9.6 * S, "sz": 6.35 * S, "off": Vector3.ZERO, "ao": 0.88},
		{"y": 2.2 * S, "sx": 10.9 * S, "sz": 6.55 * S, "off": Vector3.ZERO, "ao": 0.97},
		{"y": 3.3 * S, "sx": 9.8 * S, "sz": 5.8 * S, "off": Vector3.ZERO, "ao": 1.0},
	]
	_emit_chamfered_loft(st, rings)
	st.generate_normals()
	return st.commit()


## Builds a collared cloak mantle wrapping the upper shoulders and neck rim.
static func _build_cloak_collar_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Dictionary] = [
		{"y": -0.9 * S, "sx": 11.4 * S, "sz": 6.8 * S, "off": Vector3(0.0, 0.0, -0.35 * S), "ao": 0.82},
		{"y": 0.0, "sx": 10.6 * S, "sz": 6.4 * S, "off": Vector3(0.0, 0.0, -0.45 * S), "ao": 0.93},
		{"y": 0.85 * S, "sx": 8.4 * S, "sz": 5.3 * S, "off": Vector3(0.0, 0.0, -0.55 * S), "ao": 1.0},
	]
	_emit_chamfered_loft(st, rings)
	st.generate_normals()
	return st.commit()


## Builds a sloped back cloak cape draping from the shoulders down the back.
static func _build_cloak_drape_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Dictionary] = [
		{"y": -4.6 * S, "sx": 9.8 * S, "sz": 0.8 * S, "off": Vector3(0.0, 0.0, -1.1 * S), "ao": 0.76},
		{"y": -1.2 * S, "sx": 9.2 * S, "sz": 1.0 * S, "off": Vector3(0.0, 0.0, -0.6 * S), "ao": 0.88},
		{"y": 3.2 * S, "sx": 10.4 * S, "sz": 1.15 * S, "off": Vector3(0.0, 0.0, -0.1 * S), "ao": 0.98},
	]
	_emit_chamfered_loft(st, rings)
	st.generate_normals()
	return st.commit()


## Builds an open-face forged steel brow band, crown ridge & nasal visor so the face stays expressive.
static func _build_helm_visor_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Upper dome / brow band sitting above eyes (y = 5.8*S base -> spans ~4.6..8.2 vox on head).
	var dome_rings: Array[Dictionary] = [
		{"y": -0.9 * S, "sx": 7.5 * S, "sz": 7.5 * S, "off": Vector3.ZERO, "ao": 0.84},
		{"y": 0.4 * S, "sx": 7.7 * S, "sz": 7.7 * S, "off": Vector3.ZERO, "ao": 0.94},
		{"y": 1.65 * S, "sx": 6.4 * S, "sz": 6.5 * S, "off": Vector3.ZERO, "ao": 0.98},
		{"y": 2.35 * S, "sx": 3.8 * S, "sz": 4.4 * S, "off": Vector3.ZERO, "ao": 1.0},
	]
	_emit_chamfered_loft(st, dome_rings)
	# Center nasal guard bar descending cleanly between the eyes.
	var nasal_rings: Array[Dictionary] = [
		{"y": -2.75 * S, "sx": 0.95 * S, "sz": 0.7 * S, "off": Vector3(0.0, 0.0, 3.85 * S), "ao": 0.86},
		{"y": -0.65 * S, "sx": 1.35 * S, "sz": 0.85 * S, "off": Vector3(0.0, 0.0, 3.75 * S), "ao": 0.96},
	]
	_emit_chamfered_loft(st, nasal_rings)
	st.generate_normals()
	return st.commit()


## Emits an 8-sided chamfered-rectangle loft across `rings` with top/bottom caps and smooth bevels.
static func _emit_chamfered_loft(st: SurfaceTool, rings: Array[Dictionary]) -> void:
	if rings.size() < 2:
		return
	var profiles: Array[PackedVector3Array] = []
	var aos: PackedFloat32Array = PackedFloat32Array()
	for r: Dictionary in rings:
		var y := float(r["y"])
		var hx := float(r["sx"]) * 0.5
		var hz := float(r["sz"]) * 0.5
		var off: Vector3 = r.get("off", Vector3.ZERO)
		var c := minf(hx, hz) * 0.28
		var pts := PackedVector3Array([
			Vector3(-hx + c, y, -hz) + off,
			Vector3(hx - c, y, -hz) + off,
			Vector3(hx, y, -hz + c) + off,
			Vector3(hx, y, hz - c) + off,
			Vector3(hx - c, y, hz) + off,
			Vector3(-hx + c, y, hz) + off,
			Vector3(-hx, y, hz - c) + off,
			Vector3(-hx, y, -hz + c) + off,
		])
		profiles.append(pts)
		aos.append(float(r.get("ao", 1.0)))

	var n := 8
	for ri in range(profiles.size() - 1):
		var a := profiles[ri]
		var b := profiles[ri + 1]
		var ca := Color(aos[ri], aos[ri], aos[ri], aos[ri])
		var cb := Color(aos[ri + 1], aos[ri + 1], aos[ri + 1], aos[ri + 1])
		for i in n:
			var j := (i + 1) % n
			# Godot front faces are clockwise viewed from outside.
			_emit_tri(st, a[i], a[j], b[j], ca, ca, cb)
			_emit_tri(st, a[i], b[j], b[i], ca, cb, cb)

	# Bottom cap (outward normal -Y)
	var bot := profiles[0]
	var bot_c := Vector3.ZERO
	for p in bot:
		bot_c += p
	bot_c /= float(n)
	var cbot := Color(aos[0], aos[0], aos[0], aos[0])
	for i in n:
		var j := (i + 1) % n
		_emit_tri(st, bot_c, bot[j], bot[i], cbot, cbot, cbot)

	# Top cap (outward normal +Y)
	var top := profiles[profiles.size() - 1]
	var top_c := Vector3.ZERO
	for p in top:
		top_c += p
	top_c /= float(n)
	var ctop := Color(aos[aos.size() - 1], aos[aos.size() - 1], aos[aos.size() - 1], aos[aos.size() - 1])
	for i in n:
		var j := (i + 1) % n
		_emit_tri(st, top_c, top[i], top[j], ctop, ctop, ctop)


static func _emit_tri(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3, c0: Color, c1: Color, c2: Color) -> void:
	st.set_color(c0)
	st.add_vertex(v0)
	st.set_color(c1)
	st.add_vertex(v1)
	st.set_color(c2)
	st.add_vertex(v2)
