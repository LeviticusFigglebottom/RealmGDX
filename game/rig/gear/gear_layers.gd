class_name GearLayers
extends RefCounted
## Voxel clothing and armour, drawn on the body's own 1/16 m grid (VOXEL_GEAR_SPEC 3). This replaces the smooth
## Craft_* overlay meshes: a kit is either the body's surface voxels repainted (mail, a surcoat, bracers) or
## voxels added one layer proud of it (a helm, pauldrons, a breast ridge), each tagged with the bone it rides
## on, so the armour is part of the one baked rig mesh and costs no extra draw.
##
## Rules kept by every kit:
##   L1  nothing smooth: every face lies on the voxel grid in its bone's frame;
##   L2  an added voxel never sits against another bone's voxels (rule P1): a pauldron stops short of the
##       torso, a helm's brim stays above the shoulders, so nothing tears open when the joint turns;
##   L3  added shells are one voxel thick over the trunk and limbs, two at most on a helm crown or brim;
##   L4  the face stays readable in every kit but the knight's closed helm.
##
## hero_desc(kit) returns a rig description (RigParts.describe form) for the reference villager body wearing
## the kit. KITS lists the kits; the hero's default is &"soldier".

const KITS: Array[StringName] = [&"traveller", &"soldier", &"knight"]
const DEFAULT_KIT := &"soldier"
const METAL := 4
const CLOTH := 7
const WOOD := 3
## Palette groups a kit paints with: [hexes dark -> light, surface].
const GROUPS := {
	&"gear_steel": [["#5a626c", "#6f7883", "#858e99", "#9aa3ad"], METAL],
	&"gear_mail": [["#3d434b", "#4a515a", "#585f69"], METAL],
	&"gear_dark": [["#22252b", "#2e323a"], METAL],
	&"gear_brass": [["#7d5f24", "#a17d33", "#c49c48"], METAL],
	&"gear_leather": [["#3f2a1c", "#503524", "#62422d"], WOOD],
	&"gear_madder": [["#641b19", "#7b2520", "#902e27"], CLOTH],
	&"gear_saffron": [["#a87a26", "#c39535", "#d8ad48"], CLOTH],
	&"gear_wool": [["#4e4a3d", "#5d5848", "#6c6654"], CLOTH],
	&"gear_green": [["#2f4630", "#3a563a", "#466645"], CLOTH],
}
const PAD := Vector3i(3, 0, 3)

## Which kit each player slot wears (the valley's spawn reads it; default DEFAULT_KIT).
static var _slot_kits := {}

var pal: VoxelPalette
var body: VoxelVolume
var layer := VoxelVolume.new()
var tags := {}                 # Vector3i (body coords) -> bone, for added voxels
var _classify: Callable
var _ty := 8
var _tt := 18


static func kit_for_slot(slot: int) -> StringName:
	return _slot_kits.get(slot, DEFAULT_KIT)


static func set_kit_for_slot(slot: int, kit: StringName) -> void:
	if kit in KITS:
		_slot_kits[slot] = kit


## The hero (or anyone built on the reference villager) in a kit.
static func hero_desc(kit: StringName = DEFAULT_KIT, look: NpcLook = null) -> Dictionary:
	if look == null:
		look = NpcLook.from_reference_villager()
	var p := VoxelPalette.new(look.kit if look.kit != &"" else &"people")
	for role: StringName in look.slots.keys():
		if not p.groups.has(look.slots[role]):
			look.slots.erase(role)
	for g: StringName in GROUPS:
		p.register_group(g, GROUPS[g][0], 0.0, false, GROUPS[g][1])
	var g2 := GearLayers.new()
	g2.pal = p
	g2.body = VillagerBuilder.new(p, look).build()
	g2._ty = int(look.dim(&"leg_h", 9)) - 1
	g2._tt = g2._ty + int(look.dim(&"torso_h", 11)) - 1
	g2._classify = RigParts.villager_classifier(g2._ty, g2._tt)
	var sz := g2.body.get_size()
	g2.layer.create(sz + PAD * 2 + Vector3i(0, 4, 0))
	p.apply_to(g2.layer)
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
	return rd


# ---------- kits ----------

func _dress(kit: StringName) -> void:
	var ty := _ty
	var tt := _tt
	match kit:
		&"traveller":
			# A quilted jerkin over the tunic, leather bracers and gloves, a green hood thrown back.
			_repaint(Vector3i(1, ty + 3, 0), Vector3i(11, tt - 1, 7), &"gear_wool", [&"torso"])
			_stripes(ty + 3, tt - 1, &"gear_wool")
			_repaint(Vector3i(0, ty + 5, 0), Vector3i(12, ty + 6, 7), &"gear_leather", [&"lower_arm_r", &"lower_arm_l"])
			_repaint(Vector3i(0, ty + 2, 0), Vector3i(12, ty + 4, 7), &"gear_leather", [&"hand_r", &"hand_l"])
			_belt(&"gear_leather", &"gear_brass")
			# The hood's roll lies on the shoulders behind the neck (torso bone; it is not the head's).
			for x in range(3, 10):
				_add(x, tt, 0, &"gear_green", 1 if x in [3, 9] else 2, &"torso")
				_add(x, tt, 1, &"gear_green", 1, &"torso")
			for x in range(4, 9):
				_add(x, tt - 1, 0, &"gear_green", 0, &"torso")
		&"soldier":
			# Mail under a madder surcoat with a saffron cross, steel spaulders and kettle hat, leather below.
			_repaint(Vector3i(0, ty + 5, 0), Vector3i(12, tt - 1, 7), &"gear_mail", [&"upper_arm_r", &"upper_arm_l", &"lower_arm_r", &"lower_arm_l"])
			_repaint(Vector3i(0, ty + 5, 0), Vector3i(12, ty + 5, 7), &"gear_leather", [&"lower_arm_r", &"lower_arm_l"])
			_repaint(Vector3i(0, ty + 2, 0), Vector3i(12, ty + 4, 7), &"gear_leather", [&"hand_r", &"hand_l"])
			_repaint(Vector3i(1, ty, 0), Vector3i(11, tt - 1, 7), &"gear_madder", [&"torso", &"hips"])
			_repaint(Vector3i(1, tt - 1, 0), Vector3i(11, tt - 1, 7), &"gear_mail", [&"torso"])
			_repaint(Vector3i(1, ty, 0), Vector3i(11, ty, 7), &"gear_saffron", [&"hips"])
			_cross(&"gear_saffron")
			_belt(&"gear_leather", &"gear_brass")
			_spaulders(&"gear_steel", 1)
			_greaves(&"gear_steel")
			_kettle_hat()
		&"knight":
			# Plate: steel over everything, brass at the edges, big spaulders and a closed great helm.
			_repaint(Vector3i(0, ty + 2, 0), Vector3i(12, tt - 1, 7), &"gear_steel", [&"upper_arm_r", &"upper_arm_l", &"lower_arm_r", &"lower_arm_l", &"hand_r", &"hand_l"])
			_repaint(Vector3i(0, ty + 5, 0), Vector3i(12, ty + 5, 7), &"gear_brass", [&"lower_arm_r", &"lower_arm_l"])
			_repaint(Vector3i(1, ty, 0), Vector3i(11, tt - 1, 7), &"gear_steel", [&"torso", &"hips"])
			_repaint(Vector3i(1, ty, 0), Vector3i(11, ty, 7), &"gear_brass", [&"hips"])
			_repaint(Vector3i(1, tt - 1, 0), Vector3i(11, tt - 1, 7), &"gear_mail", [&"torso"])
			_repaint(Vector3i(2, 0, 0), Vector3i(10, ty - 1, 7), &"gear_steel", [&"upper_leg_r", &"upper_leg_l", &"lower_leg_r", &"lower_leg_l", &"foot_r", &"foot_l"])
			_repaint(Vector3i(2, ty - 4, 0), Vector3i(10, ty - 4, 7), &"gear_mail", [&"lower_leg_r", &"lower_leg_l"])
			# A raised breast ridge and a brass collar line.
			for y in range(ty + 4, tt - 1):
				_add(6, y, 7, &"gear_steel", 3, &"torso")
			for x in [5, 7]:
				for y in range(ty + 6, tt - 2):
					_add(x, y, 7, &"gear_steel", 2, &"torso")
			_belt(&"gear_dark", &"gear_brass")
			_spaulders(&"gear_steel", 2)
			_great_helm()


# ---------- pieces ----------

## Repaints the body's voxels of the given bones inside a box (body coords, inclusive). Every voxel, not just
## today's surface: a face hidden against the arm at rest shows as soon as the arm lifts.
func _repaint(lo: Vector3i, hi: Vector3i, group: StringName, bones: Array) -> void:
	var sz := body.get_size()
	for y in range(maxi(lo.y, 0), mini(hi.y, sz.y - 1) + 1):
		for z in range(maxi(lo.z, 0), mini(hi.z, sz.z - 1) + 1):
			for x in range(maxi(lo.x, 0), mini(hi.x, sz.x - 1) + 1):
				if body.get_voxel(x, y, z) == 0 or not _classify.call(x, y, z) in bones:
					continue
				body.set_voxel(x, y, z, pal.pick(group, x, y, z))


func _surface(x: int, y: int, z: int) -> bool:
	var sz := body.get_size()
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		var q := Vector3i(x, y, z) + d
		if q.x < 0 or q.y < 0 or q.z < 0 or q.x >= sz.x or q.y >= sz.y or q.z >= sz.z or body.get_voxel(q.x, q.y, q.z) == 0:
			return true
	return false


## Adds one voxel (body coords) riding `bone`, in the group's shade `level` (0 = darkest). Rule L2: refused
## when the cell is taken by the body or touches a voxel of another bone.
func _add(x: int, y: int, z: int, group: StringName, level: int, bone: StringName, force := false) -> bool:
	var p := Vector3i(x, y, z)
	if _body_at(p) != 0:
		return false
	if not force:
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			var q := p + d
			var other: StringName = tags.get(q, &"")
			if other == &"" and _body_at(q) != 0:
				other = _classify.call(q.x, q.y, q.z)
			if other != &"" and other != bone:
				return false
	var ids: Array = pal.groups[group]
	var c := p + PAD
	var ls := layer.get_size()
	if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= ls.x or c.y >= ls.y or c.z >= ls.z:
		return false
	layer.set_voxel(c.x, c.y, c.z, ids[clampi(level, 0, ids.size() - 1)])
	tags[p] = bone
	return true


func _body_at(p: Vector3i) -> int:
	var sz := body.get_size()
	if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
		return 0
	return body.get_voxel(p.x, p.y, p.z)


func _set_body(x: int, y: int, z: int, group: StringName, level: int) -> void:
	if _body_at(Vector3i(x, y, z)) == 0:
		return
	var ids: Array = pal.groups[group]
	body.set_voxel(x, y, z, ids[clampi(level, 0, ids.size() - 1)])


## Quilting: every other column of the jerkin's front and back a shade darker.
func _stripes(y0: int, y1: int, group: StringName) -> void:
	for y in range(y0, y1 + 1):
		for x in range(2, 11, 2):
			for z in [1, 6]:
				if _body_at(Vector3i(x, y, z)) != 0 and _classify.call(x, y, z) == &"torso":
					_set_body(x, y, z, group, 0)


func _belt(strap: StringName, buckle: StringName) -> void:
	var y := _ty + 2
	for x in range(1, 12):
		for z in range(0, 8):
			var b: StringName = _classify.call(x, y, z) if _body_at(Vector3i(x, y, z)) != 0 else &""
			if (b == &"hips" or b == &"torso") and _surface(x, y, z):
				_set_body(x, y, z, strap, 1 if (x + z) % 3 != 0 else 0)
	_set_body(6, y, 6, buckle, 2)


## The surcoat's device: a cross on the chest, the same saffron-on-madder as the heater shield's lozenge.
func _cross(group: StringName) -> void:
	for y in range(_ty + 4, _tt - 1):
		_set_body(6, y, 6, group, 2)
	for x in range(4, 9):
		_set_body(x, _tt - 4, 6, group, 2 if x != 6 else 1)


## Spaulders: a cap over each shoulder and a plate down the outside of the upper arm; `grade` 2 adds a
## second, flared lame. They ride the upper arm, and stop one voxel short of the torso (L2).
func _spaulders(group: StringName, grade: int) -> void:
	for side: int in [-1, 1]:
		var bone := &"upper_arm_r" if side < 0 else &"upper_arm_l"
		var xo := -1 if side < 0 else 13             # the column outside the arm
		var xa := 0 if side < 0 else 12              # the arm's outer column
		for z in range(2, 6):
			for y in range(_tt - 3, _tt):
				_add(xo, y, z, group, 2 if y == _tt - 1 else 1, bone)
			_add(xo, _tt, z, group, 3, bone)
			_add(xa, _tt, z, group, 3, bone)
		for y in range(_tt - 2, _tt + 1):
			_add(xo, y, 1, group, 1, bone)
			_add(xo, y, 6, group, 1, bone)
			_add(xa, y, 1, group, 1, bone)
			_add(xa, y, 6, group, 1, bone)
		if grade >= 2:
			var x2 := xo + side
			for z in range(1, 7):
				_add(x2, _tt - 1, z, group, 2, bone)
				_add(x2, _tt, z, group, 3, bone)
			for z in range(2, 6):
				_add(xo, _tt + 1, z, &"gear_brass", 2, bone)


func _greaves(group: StringName) -> void:
	for x in range(2, 11):
		for y in range(2, _ty - 3):
			for z in range(0, 8):
				var p := Vector3i(x, y, z)
				if _body_at(p) != 0 and String(_classify.call(x, y, z)).begins_with("lower_leg"):
					_set_body(x, y, z, group, 1 if y > 2 else 0)


## Kettle hat: a low crown and a brim one voxel wide at the brow, the face open beneath it.
func _kettle_hat() -> void:
	var hb := _tt                    # the head's base row; the head is 8 rows, x 3..9, z 0..6
	var by := hb + 6                 # the brim's row
	for x in range(2, 11):
		for z in range(-1, 8):
			if not (x in [2, 10] and z in [-1, 7]):
				_add(x, by, z, &"gear_steel", 1 if (x in [2, 10] or z in [-1, 7]) else 2, &"head", true)
	for x in range(3, 10):
		for z in range(0, 7):
			_add(x, by + 1, z, &"gear_steel", 2, &"head", true)
	for x in range(3, 10):
		for z in range(0, 7):
			if not (x in [3, 9] and z in [0, 6]):
				_add(x, by + 2, z, &"gear_steel", 3, &"head", true)
	for x in range(5, 8):
		for z in range(2, 5):
			_add(x, by + 3, z, &"gear_steel", 3, &"head", true)


## Great helm: a flat-topped steel box closed round the head, an eye slit and a brass cross on its face.
func _great_helm() -> void:
	var hb := _tt
	for y in range(hb + 1, hb + 9):
		for x in range(2, 11):
			for z in range(-1, 9):
				var edge := x in [2, 10] or z in [-1, 8]
				if not edge or (x in [2, 10] and z in [-1, 8]):
					continue
				var grp := &"gear_steel"
				var lvl := 2 if y > hb + 4 else 1
				if z == 8:
					if y == hb + 5 and x != 6:
						grp = &"gear_dark"           # the eye slit
						lvl = 0
					elif x == 6 or y == hb + 6:
						grp = &"gear_brass"          # the cross
						lvl = 2
				_add(x, y, z, grp, lvl, &"head", true)
	for x in range(2, 11):
		for z in range(-1, 9):
			if not (x in [2, 10] and z in [-1, 8]):
				_add(x, hb + 9, z, &"gear_steel", 3, &"head", true)
