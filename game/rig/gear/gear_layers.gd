class_name GearLayers
extends RefCounted
## Voxel clothing and armour, drawn on the body's own 1/16 m grid (VOXEL_GEAR_SPEC 3). A kit is either the
## body's own voxels repainted (mail, a surcoat, bracers, a helm painted on the skull) or voxels added one
## layer proud of it (a spaulder, a hood's roll), each tagged with the bone it rides on, so the gear is
## part of the one baked rig mesh and costs no extra draw.
##
## Tone (the brief: whimsical but not cartoony; worn, layered, natural-dyed): every ramp below is a dull,
## road-worn material: madder brick, woad, undyed wool, oiled leather, dull iron. Heraldry is a badge of
## three voxels, not a field. Nothing is speckled: a repaint keeps the form shade the body's builder gave
## each voxel (lit front, shadowed flanks and undersides), mail is shaded by row, plate by plate: a lit
## top edge, a flat face and a dark line where the next plate begins.
##
## Rules kept by every kit:
##   L1  nothing smooth: every face lies on the voxel grid in its bone's frame;
##   L2  an added voxel never sits against another bone's voxels (rule P1): a spaulder stops short of the
##       torso, so nothing tears open when the joint turns;
##   L3  added shells are one voxel thick;
##   L4  helms are painted on the head, not built round it: the head stays the villagers' size, and the
##       face stays readable in every kit but the knight's closed visor.
##
## hero_desc(kit) returns a rig description (RigParts.describe form) for the reference villager body wearing
## the kit. KITS lists the hero's kits (default &"soldier"). NPC_KITS are the layers NpcAssembler puts on
## guards and outlaws built by VillagerBodyBuilder (npc_kit_for / dress_npc); both builders share the
## figure frame (torso x 1..tw, arms x 0..1 and tw..tw+1, head cx-3..cx+3, faces +z), offset in the grid.

const KITS: Array[StringName] = [&"traveller", &"soldier", &"knight"]
const NPC_KITS: Array[StringName] = [&"watch", &"sergeant", &"outlaw"]
## Working dress for everyone else (WS10): no armour, only what a working life puts over the culture's own
## clothes: boots and a belt, a smith's leather apron and bracers, a cook's or a trader's linen apron, a
## cleric's cord. Repaints only (nothing added, so nothing can clip); the culture's colours stay.
const CIVIL_KITS: Array[StringName] = [&"working", &"aproned", &"smith", &"robed", &"child"]
const CIVIL_ROLE_KIT := {
	&"smith": &"smith",
	&"baker": &"aproned", &"innkeeper": &"aproned", &"merchant": &"aproned", &"healer": &"aproned",
	&"artisan": &"aproned",
	&"priest": &"robed", &"scholar": &"robed", &"official": &"robed", &"bard": &"robed", &"noble": &"robed",
}
const DEFAULT_KIT := &"soldier"
const METAL := 4
const CLOTH := 7
const WOOD := 3
## Palette groups a kit paints with: [hexes lit -> dark, surface]. Authored dark and grey: the valley's noon
## sun and tonemap lift a mid tone by about 40%.
const GROUPS := {
	&"gear_iron": [["#a9a7a0", "#7c7b76", "#63625f", "#4b4a48", "#343433"], METAL],
	&"gear_mail": [["#5d5c59", "#494846", "#383837", "#29292a"], METAL],
	&"gear_rust": [["#6a5748", "#55453a", "#40342d", "#2e2622"], METAL],
	&"gear_latten": [["#8a733a", "#6c592c", "#4f4120"], METAL],
	&"gear_dark": [["#262627", "#19191a"], METAL],
	&"gear_leather": [["#573b2b", "#452e22", "#34231a", "#251912"], WOOD],
	&"gear_hide": [["#74593f", "#5e4733", "#483627", "#33261c"], WOOD],
	&"gear_madder": [["#74352a", "#602b22", "#4d231d", "#3b1b17"], CLOTH],
	&"gear_woad": [["#3f5068", "#334258", "#283547", "#1d2835"], CLOTH],
	&"gear_undyed": [["#8d826b", "#776d59", "#615948", "#4a4438"], CLOTH],
	&"gear_hose": [["#6b6252", "#574f42", "#443d33", "#322d26"], CLOTH],
	&"gear_moss": [["#525a3b", "#434a30", "#343a26", "#25291b"], CLOTH],
	&"gear_ochre": [["#8a6c34", "#705729", "#56431f"], CLOTH],
	&"gear_rag": [["#5a4a40", "#483b33", "#362c27", "#26201c"], CLOTH],
	&"gear_bone": [["#b0a58a", "#948a73", "#786f5d"], CLOTH],
}
## The villagers' shared palette has 24 free entries of its 255, so the people's kits register only these
## five ramps (21 entries) and borrow the rest from ramps the villagers already carry.
const NPC_GROUPS: Array[StringName] = [&"gear_iron", &"gear_mail", &"gear_madder", &"gear_woad", &"gear_undyed"]
const NPC_BORROW := {
	&"gear_leather": &"leather", &"gear_hide": &"apron", &"gear_rag": &"felt", &"gear_hose": &"rag",
	&"gear_rust": &"rust", &"gear_moss": &"moss_dye", &"gear_ochre": &"saffron", &"gear_latten": &"brass",
	&"gear_dark": &"black", &"gear_bone": &"bone",
}
const PAD := Vector3i(3, 0, 3)
const ARMS := [&"upper_arm_r", &"upper_arm_l", &"lower_arm_r", &"lower_arm_l"]
const UPPER_ARMS := [&"upper_arm_r", &"upper_arm_l"]
const LOWER_ARMS := [&"lower_arm_r", &"lower_arm_l"]
const HANDS := [&"hand_r", &"hand_l"]
const LEGS := [&"upper_leg_r", &"upper_leg_l", &"lower_leg_r", &"lower_leg_l", &"foot_r", &"foot_l"]
const UPPER_LEGS := [&"upper_leg_r", &"upper_leg_l"]
const SHINS := [&"lower_leg_r", &"lower_leg_l", &"foot_r", &"foot_l"]
const TRUNK := [&"torso", &"hips"]

## Which kit each player slot wears (the valley's spawn reads it; default DEFAULT_KIT).
static var _slot_kits := {}

var pal: VoxelPalette
var body: VoxelVolume
var layer := VoxelVolume.new()
var tags := {}                 # Vector3i (grid coords) -> bone, for added voxels
var painted := 0               # body voxels the kit repainted
var _classify: Callable        # (grid x, y, z) -> bone
var _o := Vector3i.ZERO        # figure frame -> grid
var _tw := 11                  # torso width (figure frame: torso x 1.._tw)
var _cx := 6                   # centre column
var _ty := 8                   # hem row
var _tt := 18                  # shoulder row = the head's base row
var _cells := {}               # bone -> Array of [Vector3i figure coords, shade 0..1]
var _rows := {}                # bone -> Vector2i(first row, last row)
var _ramp_of := {}             # palette id -> [group, index, size]


static func kit_for_slot(slot: int) -> StringName:
	return _slot_kits.get(slot, DEFAULT_KIT)


static func set_kit_for_slot(slot: int, kit: StringName) -> void:
	if kit in KITS:
		_slot_kits[slot] = kit


## Registers the kits' ramps: all of them, or `only` these (the rest are then borrowed, see _grp).
static func register_groups(p: VoxelPalette, only: Array[StringName] = []) -> void:
	for g: StringName in GROUPS:
		if only.is_empty() or g in only:
			p.register_group(g, GROUPS[g][0], 0.0, false, GROUPS[g][1])


## The hero (or anyone built on the reference villager) in a kit.
static func hero_desc(kit: StringName = DEFAULT_KIT, look: NpcLook = null) -> Dictionary:
	if look == null:
		look = NpcLook.from_reference_villager()
	var p := VoxelPalette.new(look.kit if look.kit != &"" else &"people")
	for role: StringName in look.slots.keys():
		if not p.groups.has(look.slots[role]):
			look.slots.erase(role)
	register_groups(p)
	var g2 := GearLayers.new()
	g2.pal = p
	g2.body = VillagerBuilder.new(p, look).build()
	g2._ty = int(look.dim(&"leg_h", 9)) - 1
	g2._tt = g2._ty + int(look.dim(&"torso_h", 11)) - 1
	g2._classify = RigParts.villager_classifier(g2._ty, g2._tt)
	g2._begin()
	g2._dress(kit if kit in KITS else DEFAULT_KIT)
	var tagged := g2.tags
	var base := g2._classify
	var sources := [
		{volume = g2.body, offset = Vector3i.ZERO, classify = base},
		{volume = g2.layer, offset = -PAD, classify = func(x: int, y: int, z: int) -> StringName:
			return tagged.get(Vector3i(x, y, z), base.call(x, y, z))},
	]
	var ty := g2._ty
	var tt := g2._tt
	var rd := RigParts.describe(RigParts.split_sources(sources, p), RigParts.villager_joints(ty, tt), Vector3(6.5, 0.0, 3.5),
			{&"weapon_r": [&"hand_r", Vector3(1.0, ty + 3, 4.0)], &"weapon_l": [&"hand_l", Vector3(12.0, ty + 3, 4.0)]},
			Vector3(6.5, tt + 3, 7.0), float(tt + 8))
	rd.palette = p
	rd.look = look
	rd.gear_kit = kit
	return RigPhysique.apply(rd)


## The kit a person's role asks for: an armour layer from NPC_KITS for those who carry arms for a living,
## otherwise working dress from CIVIL_KITS over their culture's clothes (children: &"child", never armour).
## NpcAssembler.look_for's person may name one outright (`gear_kit = &"outlaw"`); otherwise the role decides.
static func npc_kit_for(look: NpcLook) -> StringName:
	if not is_instance_valid(look):
		return &""
	if str(look.recipe.get(&"age_band", &"adult")) == "child":
		return &"child"
	var asked: StringName = look.recipe.get(&"gear_kit", &"")
	if asked in NPC_KITS or asked in CIVIL_KITS:
		return asked
	var role: StringName = look.recipe.get(&"role", &"")
	match role:
		&"guard":
			return &"sergeant" if str(look.recipe.get(&"wealth", &"common")) in ["wealthy", "noble"] else &"watch"
		&"bandit", &"outlaw", &"brigand":
			return &"outlaw"
	return CIVIL_ROLE_KIT.get(role, &"working")


## Dresses a VillagerBodyBuilder figure in place (its volume's voxels are repainted) and returns the added
## layer: {volume, offset: Vector3i, tags: {grid Vector3i: bone}, painted: repainted body voxels}, or {} for
## an unknown kit. `tags` is empty when the kit only repaints. `classify` maps grid coords to a bone, as
## NpcAssembler.build_rig_desc does.
static func dress_npc(kit: StringName, b: VillagerBodyBuilder, vol: VoxelVolume, p: VoxelPalette, classify: Callable) -> Dictionary:
	if not (kit in NPC_KITS or kit in CIVIL_KITS):
		return {}
	register_groups(p, NPC_GROUPS)
	p.apply_to(vol)
	var g := GearLayers.new()
	g.pal = p
	g.body = vol
	g._o = Vector3i(VillagerBodyBuilder.OX, 0, VillagerBodyBuilder.OZ)
	g._tw = b.tw
	g._cx = b.cx
	g._ty = b.ty
	g._tt = b.tt
	g._classify = classify
	g._begin()
	g._dress(kit, b.look.slot(&"hat") if is_instance_valid(b.look) else &"")
	return {volume = g.layer, offset = -PAD, tags = g.tags, painted = g.painted}


## Working dress on a figure that is not a VillagerBodyBuilder body (an inn patron: RigParts.patron), painted
## on the rig description's own part volumes after the split: leather shoes (the feet and the bottom two rows
## of the shins) and a belt (the top row of the hips). Repaints only, so it cannot clip and the figure stays
## one mesh. Returns the voxels repainted (0 when the figure has no feet and no hips to paint).
static func dress_parts(rd: Dictionary, kit: StringName = &"working") -> int:
	var p: VoxelPalette = rd.get("palette")
	var parts: Dictionary = rd.get("parts", {})
	if p == null or parts.is_empty() or not kit in CIVIL_KITS:
		return 0
	var shoe := &"gear_hide" if kit in [&"working", &"child"] else &"gear_leather"
	var belt := &"gear_undyed" if kit in [&"robed", &"child"] else &"gear_leather"
	for g: StringName in [shoe, belt]:
		p.register_group(g, GROUPS[g][0], 0.0, false, GROUPS[g][1])
		if not p.groups.has(g) or (p.groups[g] as Array).is_empty():
			return 0
	var ramp_of := {}
	for gname: StringName in p.groups:
		var ids: Array = p.groups[gname]
		for i in ids.size():
			ramp_of[int(ids[i])] = [i, ids.size()]
	var n := 0
	for bone: StringName in parts:
		var rows := Vector2i(-1, -1)
		var group := &""
		if bone in [&"foot_r", &"foot_l"]:
			group = shoe
			rows = Vector2i(0, 1 << 20)
		elif bone in [&"lower_leg_r", &"lower_leg_l"]:
			group = shoe
		elif bone == &"hips":
			group = belt
		else:
			continue
		var v: VoxelVolume = (parts[bone] as Dictionary).volume
		var sz := v.get_size()
		var lo := sz.y
		var hi := -1
		for y in sz.y:
			for z in sz.z:
				for x in sz.x:
					if v.get_voxel(x, y, z) != 0:
						lo = mini(lo, y)
						hi = maxi(hi, y)
		if hi < 0:
			continue
		if bone in [&"lower_leg_r", &"lower_leg_l"]:
			rows = Vector2i(lo, lo + 1)
		elif bone == &"hips":
			rows = Vector2i(hi, hi)
		var ids: Array = p.groups[group]
		for y in range(maxi(rows.x, lo), mini(rows.y, hi) + 1):
			for z in sz.z:
				for x in sz.x:
					var id := v.get_voxel(x, y, z)
					if id == 0:
						continue
					var r: Array = ramp_of.get(id, [1, 3])
					var shade := float(r[0]) / maxf(float(r[1]) - 1.0, 1.0)
					v.set_voxel(x, y, z, int(ids[clampi(int(round(shade * float(ids.size() - 1))), 0, ids.size() - 1)]))
					n += 1
		p.apply_to(v)
	rd.gear_kit = kit
	rd.gear_painted = n
	return n


# ---------- setup ----------

func _begin() -> void:
	var sz := body.get_size()
	layer.create(sz + PAD * 2 + Vector3i(0, 4, 0))
	pal.apply_to(layer)
	for gname: StringName in pal.groups:
		var ids: Array = pal.groups[gname]
		for i in ids.size():
			if not _ramp_of.has(int(ids[i])):
				_ramp_of[int(ids[i])] = [gname, i, ids.size()]
	for y in sz.y:
		for z in sz.z:
			for x in sz.x:
				var id := body.get_voxel(x, y, z)
				if id == 0:
					continue
				var bone: StringName = _classify.call(x, y, z)
				if bone == &"":
					continue
				if not _cells.has(bone):
					_cells[bone] = []
					_rows[bone] = Vector2i(y, y)
				var r: Array = _ramp_of.get(id, [&"", 1, 3])
				(_cells[bone] as Array).append([Vector3i(x, y, z) - _o, float(r[1]) / maxf(float(r[2]) - 1.0, 1.0), r[0]])
				var rr: Vector2i = _rows[bone]
				_rows[bone] = Vector2i(mini(rr.x, y), maxi(rr.y, y))


func _row0(bone: StringName) -> int:
	return (_rows.get(bone, Vector2i(0, 0)) as Vector2i).x


func _row1(bone: StringName) -> int:
	return (_rows.get(bone, Vector2i(0, 0)) as Vector2i).y


# ---------- painting ----------

## The palette group a kit ramp is painted with: itself, or the ramp it borrows where the palette has no room.
func _grp(group: StringName) -> StringName:
	return group if pal.groups.has(group) else NPC_BORROW.get(group, &"dark")


func _id(group: StringName, level: int) -> int:
	var ids: Array = pal.groups[_grp(group)]
	return ids[clampi(level, 0, ids.size() - 1)]


func _px(p: Vector3i, group: StringName, level: int) -> void:
	var q := p + _o
	body.set_voxel(q.x, q.y, q.z, _id(group, level))
	painted += 1


## Repaints the voxels of `bones` (figure rows y0..y1 inclusive) in `group`. Without `rule` each voxel keeps
## its own form shade, mapped onto the new ramp and moved by `bias`. `rule` is
## Callable(p: Vector3i figure coords, shade: float 0 lit .. 1 dark, src_group: StringName) -> int: the ramp
## index to paint, or -1 to leave the voxel as it is.
func _paint(bones: Array, group: StringName, y0 := -99, y1 := 999, bias := 0, rule := Callable()) -> void:
	var n: int = (pal.groups[_grp(group)] as Array).size()
	for bone: StringName in bones:
		for c: Array in _cells.get(bone, []):
			var p: Vector3i = c[0]
			if p.y < y0 or p.y > y1:
				continue
			var lvl: int
			if rule.is_valid():
				lvl = rule.call(p, c[1], c[2])
				if lvl < 0:
					continue
			else:
				lvl = int(round(float(c[1]) * float(n - 1))) + bias
			_px(p, group, lvl)


## Mail: link rows alternate two shades; flanks and undersides a step darker.
func _mail(bones: Array, y0 := -99, y1 := 999, where := Callable()) -> void:
	_paint(bones, &"gear_mail", y0, y1, 0, func(p: Vector3i, shade: float, src: StringName) -> int:
		if where.is_valid() and not bool(where.call(p, shade, src)):
			return -1
		return (p.y & 1) + (1 if shade > 0.6 else 0) + (1 if shade > 0.9 else 0))


## One plate over rows y0..y1 of `bones`: a lit top edge, a flat face, a dark line along the bottom where
## the next plate starts. `face` is the flat's ramp index (1..3); flanks fall a step darker.
func _plate(bones: Array, y0: int, y1: int, face := 2, group := &"gear_iron", where := Callable()) -> void:
	_paint(bones, group, y0, y1, 0, func(p: Vector3i, shade: float, src: StringName) -> int:
		if where.is_valid() and not bool(where.call(p, shade, src)):
			return -1
		if p.y == y1 and y1 > y0:
			return face - 1 if shade < 0.75 else face
		if p.y == y0 and y1 - y0 >= 2:
			return face + 2
		return face + (1 if shade > 0.75 else 0))


func _body_at(p: Vector3i) -> int:
	var q := p + _o
	var sz := body.get_size()
	if q.x < 0 or q.y < 0 or q.z < 0 or q.x >= sz.x or q.y >= sz.y or q.z >= sz.z:
		return 0
	return body.get_voxel(q.x, q.y, q.z)


## The front-most filled z of a figure column at row y (0 when the column is empty).
func _front_z(x: int, y: int) -> int:
	for z in range(9, -1, -1):
		if _body_at(Vector3i(x, y, z)) != 0:
			return z
	return 0


## Adds one voxel (figure coords) riding `bone`, in the group's shade `level` (0 = lit). Rule L2: refused
## when the cell is taken by the body or touches a voxel of another bone.
func _add(x: int, y: int, z: int, group: StringName, level: int, bone: StringName, force := false) -> bool:
	var p := Vector3i(x, y, z)
	if _body_at(p) != 0:
		return false
	var g := p + _o
	if not force:
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			var q := g + d
			var other: StringName = tags.get(q, &"")
			if other == &"" and _body_at(p + d) != 0:
				other = _classify.call(q.x, q.y, q.z)
			if other != &"" and other != bone:
				return false
	var c := g + PAD
	var ls := layer.get_size()
	if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= ls.x or c.y >= ls.y or c.z >= ls.z:
		return false
	layer.set_voxel(c.x, c.y, c.z, _id(group, level))
	tags[g] = bone
	return true


# ---------- kits ----------

func _dress(kit: StringName, hat := &"") -> void:
	var ty := _ty
	var tt := _tt
	var cx := _cx
	match kit:
		&"traveller":
			# Undyed wool, an oiled leather jerkin laced down the front, a woad mantle with its hood thrown
			# back, bracers, soft boots. Bare head, bare hands.
			_paint(LEGS, &"gear_hose")
			_boots(2, &"gear_hide")
			_paint(TRUNK + ARMS, &"gear_undyed")
			_paint([&"torso"], &"gear_leather", ty + 3, tt - 2)
			_paint([&"torso"], &"gear_leather", ty + 3, tt - 3, 0, func(p: Vector3i, _s: float, _g: StringName) -> int:
				return 3 if (p.x == cx and p.z >= 6) else -1)                     # the lacing
			_paint(LOWER_ARMS, &"gear_leather")
			_belt(&"gear_hide", &"gear_iron")
			_paint([&"torso"] + UPPER_ARMS, &"gear_woad", tt - 1, tt + 1, 0, func(_p: Vector3i, shade: float, src: StringName) -> int:
				return -1 if _is_skin(src) else int(round(shade * 3.0)))          # the mantle on the shoulders
			_paint([&"torso"], &"gear_woad", tt - 2, tt - 2, 1, func(p: Vector3i, shade: float, _g: StringName) -> int:
				return (2 if shade < 0.6 else 3) if absi(p.x - cx) >= 3 or p.z <= 1 else -1)   # its edge falls lower at the sides and back
			# The hood's roll lies on the shoulders behind the neck (torso bone; it is not the head's).
			for x in range(cx - 3, cx + 4):
				_add(x, tt, 0, &"gear_woad", 2 if absi(x - cx) == 3 else 1, &"torso")
				_add(x, tt, 1, &"gear_woad", 2, &"torso")
			for x in range(cx - 2, cx + 3):
				_add(x, tt - 1, 0, &"gear_woad", 3, &"torso")
		&"soldier":
			# A man-at-arms on the road: quilted gambeson, a mail shirt showing at the collar and sleeves, a
			# short madder surcoat with a three-voxel badge, iron spaulders, a nasal helm over a mail coif.
			_paint(LEGS, &"gear_hose")
			_boots(3, &"gear_leather")
			_paint(ARMS, &"gear_undyed")
			_quilt_arms()
			_mail(UPPER_ARMS, tt - 2, tt + 1)
			_paint(HANDS, &"gear_leather")
			_paint(TRUNK, &"gear_madder")
			_paint([&"hips"], &"gear_madder", ty, ty, 1)                              # the hem, darker with the road
			_mail([&"torso"], tt - 1, tt + 1)
			_belt(&"gear_leather", &"gear_iron")
			_badge(&"gear_bone")
			_spaulders(1)
			_nasal_helm()
		&"knight":
			# Plate, plate by plate; a bascinet with its visor down; a latten band at the brow and the belt
			# buckle are the only colour.
			_plate([&"foot_r", &"foot_l"], 0, 1, 3)
			_plate([&"lower_leg_r", &"lower_leg_l"], _row0(&"lower_leg_r"), _row1(&"lower_leg_r"), 2)
			var u0 := _row0(&"upper_leg_r")
			var u1 := _row1(&"upper_leg_r")
			_plate(UPPER_LEGS, u0, u0, 1)                                           # the poleyn over the knee
			_plate(UPPER_LEGS, u0 + 1, u1, 2)
			_plate([&"hips"], ty, ty, 3)                                            # the fauld's two lames
			_plate([&"hips"], ty + 1, ty + 1, 2)
			_paint([&"hips"], &"gear_leather", ty + 2, ty + 2, 1)
			_px(Vector3i(cx, ty + 2, _front_z(cx, ty + 2)), &"gear_latten", 0)
			_plate([&"torso"], ty + 3, ty + 4, 3)                                   # the plackart
			_plate([&"torso"], ty + 5, tt - 2, 2)                                   # the breastplate
			_paint([&"torso"], &"gear_iron", ty + 6, tt - 2, 0, func(p: Vector3i, _s: float, _g: StringName) -> int:
				return 0 if (p.x == cx and p.z >= 6) else -1)                     # its ridge
			_mail([&"torso"], tt - 1, tt + 1)                                         # the aventail's fall
			var a0 := _row0(&"upper_arm_r")
			_plate(UPPER_ARMS, a0, _row1(&"upper_arm_r"), 2)                        # rerebrace
			_plate(LOWER_ARMS, _row1(&"lower_arm_r"), _row1(&"lower_arm_r"), 1)     # couter at the elbow
			_plate(LOWER_ARMS, _row0(&"lower_arm_r"), _row1(&"lower_arm_r") - 1, 2) # vambrace
			_plate(HANDS, _row0(&"hand_r"), _row1(&"hand_r"), 3)                    # gauntlet
			_spaulders(2)
			_bascinet()
		&"watch":
			# The town watch: quilted sleeves and flanks under the livery tabard, a mail collar, gloves, boots.
			_tone_livery(hat)
			_paint(ARMS, &"gear_undyed")
			_quilt_arms()
			_paint([&"torso"], &"gear_undyed", ty + 3, tt - 1, 0, func(p: Vector3i, shade: float, src: StringName) -> int:
				return int(round(shade * 3.0)) if (absi(p.x - cx) > 3 and not _is_skin(src)) else -1)
			_paint(HANDS, &"gear_leather")
			_boots(3, &"gear_leather")
			_mail([&"torso"], tt - 1, tt + 1, func(p: Vector3i, _s: float, src: StringName) -> bool:
				return absi(p.x - cx) > 3 or _is_skin(src))
			_spaulders(1)
			_coif(hat)
		&"sergeant":
			# A sergeant or household knight: a full mail shirt under the tabard, iron bracers and spaulders.
			_tone_livery(hat)
			_mail(ARMS)
			_plate(LOWER_ARMS, _row0(&"lower_arm_r"), _row1(&"lower_arm_r"), 2)
			_paint(HANDS, &"gear_leather")
			_mail([&"torso"], ty + 3, tt + 1, func(p: Vector3i, _s: float, _g: StringName) -> bool:
				return absi(p.x - cx) > 3 or (p.z >= 1 and p.z <= 5))
			_mail([&"hips"], ty, ty, func(p: Vector3i, _s: float, _g: StringName) -> bool:
				return absi(p.x - cx) > 3 or (p.z >= 1 and p.z <= 5))
			_boots(3, &"gear_leather")
			_plate(SHINS, 2, _row1(&"lower_leg_r"), 2)
			_spaulders(2)
			_coif(hat)
		&"outlaw":
			# Scavenged: a hide jack over rags, one rusted spaulder, a kerchief over the mouth, rope for a belt.
			_paint(LEGS, &"gear_hose", -99, 999, 1)
			_boots(2, &"gear_hide")
			_paint(ARMS, &"gear_rag")
			_paint(LOWER_ARMS, &"gear_hide")
			_paint(TRUNK, &"gear_hide", ty, tt + 1, 0, func(p: Vector3i, shade: float, src: StringName) -> int:
				return -1 if _is_skin(src) else mini(3, int(round(shade * 3.0)) + 1))
			_paint([&"torso"], &"gear_hide", ty + 3, tt - 2, 0, func(p: Vector3i, _s: float, _g: StringName) -> int:
				return 3 if ((p.x == cx - 2 or p.x == cx + 2) and (p.z >= 6 or p.z <= 0)) else -1)   # the jack's seams
			_paint([&"hips"], &"gear_undyed", ty + 2, ty + 2, 1)                      # a rope belt
			_paint([&"hips"], &"gear_rag", ty, ty, 1)
			_spaulder(1, &"gear_rust", 1)
			_kerchief(&"gear_rag")
		&"working":
			# Field, wood and river folk: hide boots to the ankle, a leather belt with an iron buckle.
			_boots(2, &"gear_hide")
			_belt(&"gear_leather", &"gear_iron")
		&"aproned":
			# Bakers, alewives, traders, healers, craftsfolk: a linen apron tied over the clothes, leather shoes.
			_boots(1, &"gear_leather")
			_apron(&"gear_undyed", ty, tt - 3)
			_belt(&"gear_leather", &"gear_latten")
		&"smith":
			# The forge: a heavy leather apron from chest to knee, leather bracers, stout boots.
			_boots(3, &"gear_leather")
			_apron(&"gear_leather", ty - 2, tt - 1)
			_paint(LOWER_ARMS, &"gear_leather", -99, 999, 1)
			_belt(&"gear_hide", &"gear_iron")
		&"robed":
			# Clerics, scribes, officials, singers: soft shoes and a plain cord at the waist.
			_boots(1, &"gear_leather")
			_belt(&"gear_undyed", &"gear_latten")
		&"child":
			# Children: scuffed shoes and a belt of cord.
			_boots(1, &"gear_hide")
			_belt(&"gear_undyed", &"gear_undyed")


static func _is_skin(src: StringName) -> bool:
	var s := String(src)
	return s.begins_with("skin") or s == "nose" or s == "cheek" or s == "tattoo"


# ---------- pieces ----------

## Boots to row `top`, their cuff a shade lighter where the leather folds.
func _boots(top: int, group: StringName) -> void:
	_paint(SHINS, group, 0, top)
	_paint(SHINS, group, top, top, -1)


## A gambeson's sleeve: stitched rings round the arm every other row.
func _quilt_arms() -> void:
	_paint(ARMS, &"gear_undyed", -99, 999, 0, func(p: Vector3i, shade: float, _g: StringName) -> int:
		return mini(3, int(round(shade * 3.0)) + 1) if (p.y & 1) == 0 else -1)


## One belt row with a small buckle; the row under it goes back to the garment.
func _belt(strap: StringName, buckle: StringName) -> void:
	var y := _ty + 2
	_paint([&"hips", &"torso"], strap, y, y, 1)
	_px(Vector3i(_cx, y, _front_z(_cx, y)), buckle, 0)


## An apron: the front face of the trunk (and the thighs below the hem) from row y0 to y1, five voxels
## wide, in the group's shade; the outermost front voxel of each column only.
func _apron(group: StringName, y0: int, y1: int) -> void:
	_paint(TRUNK + UPPER_LEGS, group, y0, y1, 0, func(p: Vector3i, shade: float, src: StringName) -> int:
		if absi(p.x - _cx) > 2 or _is_skin(src) or p.z < _front_z(p.x, p.y):
			return -1
		return mini(3, int(round(shade * 2.0)) + (1 if p.y == y0 else 0)))


## The badge on the left breast: three voxels, a chevron. All the heraldry a working soldier carries.
func _badge(group: StringName) -> void:
	var y := _tt - 4
	for d: Vector2i in [Vector2i(1, 0), Vector2i(2, 1), Vector2i(3, 0)]:
		var p := Vector3i(_cx + d.x, y + d.y, 0)
		p.z = _front_z(p.x, p.y)
		if _body_at(p) != 0:
			_px(p, group, 1)


func _spaulders(grade: int, group := &"gear_iron") -> void:
	_spaulder(-1, group, grade)
	_spaulder(1, group, grade)


## A spaulder on one shoulder (side -1 = the right arm): a plate down the outside of the upper arm and a cap
## over it; `grade` 2 adds a second lame below. It rides the upper arm and stops short of the torso (L2).
func _spaulder(side: int, group: StringName, grade: int) -> void:
	var bone := &"upper_arm_r" if side < 0 else &"upper_arm_l"
	var xo := -1 if side < 0 else _tw + 2       # the column outside the arm
	var xa := 0 if side < 0 else _tw + 1        # the arm's outer column
	var top := _tt
	for z in range(2, 6):
		var edge := z == 2 or z == 5
		_add(xa, top, z, group, 1 if not edge else 2, bone)
		_add(xo, top - 1, z, group, 1 if not edge else 2, bone)
		_add(xo, top - 2, z, group, 3 if grade < 2 else 2, bone)
		if grade >= 2:
			_add(xo, top - 3, z, group, 4, bone)
	if grade >= 2:
		for z in range(3, 5):
			_add(xo, top, z, group, 0, bone)


## Nasal helm and mail coif, painted on the skull: the crown down to the brow in iron with a lit rim, a
## nasal bar, mail over the back and sides of the head.
func _nasal_helm() -> void:
	var hb := _tt
	var cx := _cx
	_coif()
	_paint([&"head"], &"gear_iron", hb + 5, hb + 9, 0, func(p: Vector3i, shade: float, _g: StringName) -> int:
		if p.y == hb + 5:
			return 1 if p.z >= 6 else 2                                         # the rim: one lit line across the brow
		return (3 if p.y == hb + 6 else 2) + (1 if shade > 0.75 else 0))
	for p: Vector3i in [Vector3i(cx, hb + 4, 6), Vector3i(cx, hb + 3, 7), Vector3i(cx, hb + 3, 6)]:
		if _body_at(p) != 0:
			_px(p, &"gear_iron", 2 if p.z == 6 and p.y == hb + 3 else 1)


## A mail coif (or the aventail hanging from a helm): the back and sides of the head below the brow.
func _coif(hat_group := &"") -> void:
	var hb := _tt
	var cx := _cx
	_mail([&"head"], hb, hb + 5, func(p: Vector3i, _s: float, src: StringName) -> bool:
		if src == hat_group or String(src).begins_with("gear_") or p.z > 6:
			return false
		return p.z <= 1 or (absi(p.x - cx) >= 3 and p.z <= 4))


## Bascinet, visor down: the whole head in plate, a dark sight across the eyes, breaths below it, a latten
## band at the brow, mail falling from the rim.
func _bascinet() -> void:
	var hb := _tt
	var cx := _cx
	_paint([&"head"], &"gear_iron", hb, hb + 9, 0, func(p: Vector3i, shade: float, _g: StringName) -> int:
		if p.y >= hb + 5:
			return (1 if p.y == hb + 7 else 2) + (1 if shade > 0.75 else 0)     # the skull
		if p.y == hb + 4:
			return 3                                                            # under the band (painted next)
		return (2 if p.y >= hb + 2 else 3) + (1 if shade > 0.75 else 0))        # the visor and bevor
	_paint([&"head"], &"gear_latten", hb + 4, hb + 4, 0, func(p: Vector3i, shade: float, _g: StringName) -> int:
		return 0 if p.z >= 6 else (1 if shade < 0.75 else 2))
	_paint([&"head"], &"gear_dark", hb + 3, hb + 3, 0, func(p: Vector3i, _s: float, _g: StringName) -> int:
		return 0 if (p.z >= 6 and absi(p.x - cx) <= 2 and p.x != cx) else -1)     # the sight
	for dx: int in [-2, 2]:
		var bp := Vector3i(cx + dx, hb + 1, 6)
		if _body_at(bp) != 0:
			_px(bp, &"gear_dark", 1)                                           # breaths
	_mail([&"head"], hb, hb, func(_p: Vector3i, _s: float, _g: StringName) -> bool: return true)
	for p: Vector3i in [Vector3i(cx, hb + 2, 7), Vector3i(cx, hb + 3, 7)]:
		if _body_at(p) != 0:
			_px(p, &"gear_iron", 1)                                            # the visor's snout


## A kerchief tied over the mouth and jaw.
func _kerchief(group: StringName) -> void:
	var hb := _tt
	_paint([&"head"], group, hb, hb + 1, 0, func(p: Vector3i, shade: float, src: StringName) -> int:
		if String(src) == "hat" or p.z < 4:
			return -1
		return (1 if p.y == hb + 1 else 2) + (1 if shade > 0.75 else 0))


## A guard's livery (tabard, tunic, hat) keeps its culture's colours but worn: every bright dye on the
## trunk and legs, and on the hat, is repainted in the road-worn ramp of the same hue (red and pink ->
## madder, blue and violet -> woad, green -> moss, yellow -> ochre, or undyed linen where the palette has no
## ochre). Skin, hair, leather and anything already dull are left alone.
func _tone_livery(hat_group := &"") -> void:
	var worn := {}
	for bone: StringName in [&"head", &"torso", &"hips", &"upper_leg_r", &"upper_leg_l", &"lower_leg_r", &"lower_leg_l"]:
		for c: Array in _cells.get(bone, []):
			var src: StringName = c[2]
			if src == &"" or (bone == &"head" and src != hat_group):
				continue
			if not worn.has(src):
				worn[src] = _worn_ramp(src)
			var to: StringName = worn[src]
			if to == &"":
				continue
			var n: int = (pal.groups[_grp(to)] as Array).size()
			_px(c[0], to, int(round(float(c[1]) * float(n - 1))))
			c[2] = to


## The worn ramp a palette group should be repainted in (&"" = leave it).
func _worn_ramp(src: StringName) -> StringName:
	if _is_skin(src) or String(src).begins_with("gear_") or String(src).begins_with("eye"):
		return &""
	var ids: Array = pal.groups.get(src, [])
	if ids.is_empty():
		return &""
	var col := pal.color_of(int(ids[mini(1, ids.size() - 1)]))
	if pal.surface_of(int(ids[0])) == METAL:
		return &"gear_iron" if col.s < 0.25 else (&"gear_ochre" if pal.groups.has(&"gear_ochre") else &"gear_undyed")
	if col.s < 0.34 or col.v < 0.30:
		return &""
	if col.h < 0.035 or col.h >= 0.80:
		return &"gear_madder"
	if col.h < 0.19:
		if col.v < 0.66:
			return &""                                                          # browns: leather, wood, hide
		return &"gear_ochre" if pal.groups.has(&"gear_ochre") else &"gear_undyed"
	if col.h < 0.47:
		return &"gear_moss"
	return &"gear_woad"
