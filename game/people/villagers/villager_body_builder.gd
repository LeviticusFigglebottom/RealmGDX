class_name VillagerBodyBuilder
extends RefCounted
## The villager sculptor for NpcAssembler looks: VillagerBuilder's Barony-proportioned figure (copied from
## game/world/villager_builder.gd @ a3468d8 and generalised), with
##   - width (torso 9 / 11 / 13), leg and torso heights, a belly;
##   - garments: tunic + trousers, dress, robe, kilt, wrap skirt; overs: apron, coat, cloak, mantle, stole,
##     tabard, smock, plaid, collar; sleeves long or rolled; sashes; barefoot;
##   - heads: 9 hair styles, 6 beards, 12 headwear kinds, heritable face parts (nose, eye set, brow,
##     ears, jaw, chin, freckles), expressions, wrinkles, rosy cheeks;
##   - accessories by job: back items (shield, sack, creel, pick, spade, lute, axe, bow case), belt items
##     (hammer, purse, dirk, horn, scroll case, tongs, sporran), chest items, face items, rings, tattoos;
##   - wounds (SIM_CONTRACT §6.2 bits, data/combat/hit_zones.json looks) and wear (patches).
##
## Every voxel is written together with the rig bone it belongs to and a layer tag, so the rig split is
## exact (no classifier guesses): cloth hanging in front of the legs moves with the legs, a long beard
## moves with the head, a cloak with the torso. `bones` and `layers` are PackedByteArrays over the grid.
##
## Frame: x = width (the figure's right hand at low x), y = up, z = depth, faces +z. The figure frame
## (the reference villager's coordinates: torso x 1..tw, z 1..6) is offset by (OX, 0, OZ) in the grid so
## back items and brims fit. Joints are returned in grid coordinates.

const OX := 1
const OZ := 3
const L_SKIN := 1
const L_HAIR := 2
const L_EYE := 3
const L_BEARD := 4
const L_HAT := 5
const L_CLOTH := 6
const L_ACC := 7

var pal: VoxelPalette
var look: NpcLook
var v := VoxelVolume.new()
var bones := PackedByteArray()
var layers := PackedByteArray()
var size := Vector3i.ZERO
var oob := 0                  # writes outside the grid (a gate: must stay 0)

# figure dimensions
var tw := 11                  # torso width (odd)
var cx := 6                   # centre column (figure frame)
var leg_h := 9
var torso_h := 11
var ty := 8                   # torso base row (hem)
var tt := 18                  # shoulder row = head base
var h0 := 18
var knee := 5                 # knee joint row
var thigh := 3
var wrist := 13
var elbow := 15
var hand_n := 3
var skin_shift := 0
var _bone_idx := {}
# debug switches for negative controls (never set by the assembler)
var debug := {}


func _init(npc_look: NpcLook, palette: VoxelPalette = null) -> void:
	var zzt := Time.get_ticks_usec()
	look = npc_look
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _init:61")
	pal = palette if is_instance_valid(palette) else VillagerPalette.shared()
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _init:62")
	for i in RigParts.BONES.size():
		_bone_idx[RigParts.BONES[i]] = i + 1


# ------------------------------------------------------------------ geometry

func _dims() -> void:
	var zzt := Time.get_ticks_usec()
	leg_h = int(look.dim(&"leg_h", 9))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:70")
	torso_h = int(look.dim(&"torso_h", 11))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:71")
	tw = int(look.dim(&"tw", 11))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:72")
	cx = (tw + 1) / 2
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:73")
	ty = leg_h - 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:74")
	tt = ty + torso_h - 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:75")
	h0 = tt
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:76")
	thigh = 3 if ty >= 7 else 2
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:77")
	knee = ty - thigh
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:78")
	var arm_rows := tt - 1 - (ty + 2) + 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:79")
	hand_n = 3 if arm_rows >= 7 else 2
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:80")
	var lower_n := maxi(1, (arm_rows - hand_n) / 2)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:81")
	wrist = ty + 2 + hand_n
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:82")
	elbow = wrist + lower_n
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _dims:83")
	skin_shift = int(look.feature(&"skin_shift", 0))


## Joints in grid coordinates (RigParts conventions; the reference figure gives RigParts.VILLAGER_JOINTS
## shifted by (OX, 0, OZ)).
func joints() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var o := Vector3(OX, 0, OZ)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd joints:90")
	var rx := cx - 1.5
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd joints:91")
	var lx := cx + 2.5
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd joints:92")
	return {
		&"hips": Vector3(cx + 0.5, ty + 1, 3.5) + o, &"torso": Vector3(cx + 0.5, ty + 3, 3.5) + o, &"head": Vector3(cx + 0.5, tt, 3.5) + o,
		&"upper_arm_r": Vector3(1.0, tt - 0.25, 4.0) + o, &"lower_arm_r": Vector3(1.0, elbow, 4.0) + o, &"hand_r": Vector3(1.0, wrist, 4.0) + o,
		&"upper_arm_l": Vector3(tw + 1.0, tt - 0.25, 4.0) + o, &"lower_arm_l": Vector3(tw + 1.0, elbow, 4.0) + o, &"hand_l": Vector3(tw + 1.0, wrist, 4.0) + o,
		&"upper_leg_r": Vector3(rx, ty - 0.5, 3.5) + o, &"lower_leg_r": Vector3(rx, knee, 3.5) + o, &"foot_r": Vector3(rx, 2.0, 3.5) + o,
		&"upper_leg_l": Vector3(lx, ty - 0.5, 3.5) + o, &"lower_leg_l": Vector3(lx, knee, 3.5) + o, &"foot_l": Vector3(lx, 2.0, 3.5) + o,
	}


func root() -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(cx + 0.5 + OX, 0.0, 3.5 + OZ)


func eye_point() -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(cx + 0.5 + OX, h0 + 3.5, 7.0 + OZ)


# ------------------------------------------------------------------ build

func build() -> VoxelVolume:
	var zzt := Time.get_ticks_usec()
	_dims()
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:113")
	size = Vector3i(tw + 2 + 2 * OX, h0 + 8 + 6, OZ + 11)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:114")
	v.create(size)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:115")
	pal.apply_to(v)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:116")
	bones.resize(size.x * size.y * size.z)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:117")
	bones.fill(0)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:118")
	layers.resize(size.x * size.y * size.z)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:119")
	layers.fill(0)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:120")
	var garb: StringName = look.acc(&"garb", &"tunic")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:121")
	_legs(garb)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:122")
	_torso(garb)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:123")
	if garb != &"tunic":
		_skirt(garb)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:125")
	_over()
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:126")
	_arms()
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:127")
	_head()
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:128")
	_headwear()
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:129")
	_wounds()
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:130")
	_items()
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd build:131")
	return v


# ------------------------------------------------------------------ writing

func _g(role: StringName) -> Array:
	var zzt := Time.get_ticks_usec()
	var g: StringName = look.slot(role)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _g:138")
	if not pal.groups.has(g):
		g = role if pal.groups.has(role) else &"tunic"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _g:140")
	return pal.groups[g]


func _has(role: StringName) -> bool:
	var zzt := Time.get_ticks_usec()
	return look.slots.has(role) and str(look.slots[role]) != ""


func _skin(i: int) -> int:
	var zzt := Time.get_ticks_usec()
	var g := _g(&"skin")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _skin:149")
	return g[clampi(i + skin_shift, 0, g.size() - 1)]


## Figure-frame write. bone &"" = decided by position (_auto_bone).
func _put(x: int, y: int, z: int, id: int, layer := L_CLOTH, bone := &"") -> void:
	var zzt := Time.get_ticks_usec()
	var gx := x + OX
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _put:155")
	var gz := z + OZ
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _put:156")
	if gx < 0 or y < 0 or gz < 0 or gx >= size.x or y >= size.y or gz >= size.z:
		oob += 1
		return
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _put:159")
	v.set_voxel(gx, y, gz, id)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _put:160")
	var i := gx + size.x * (y + size.y * gz)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _put:161")
	bones[i] = _bone_idx[bone if bone != &"" else _auto_bone(x, y, z)]
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _put:162")
	layers[i] = layer


func _at(x: int, y: int, z: int) -> int:
	var zzt := Time.get_ticks_usec()
	var gx := x + OX
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _at:167")
	var gz := z + OZ
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _at:168")
	if gx < 0 or y < 0 or gz < 0 or gx >= size.x or y >= size.y or gz >= size.z:
		return 0
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _at:170")
	return v.get_voxel(gx, y, gz)


func _clear(x: int, y: int, z: int) -> void:
	var zzt := Time.get_ticks_usec()
	var gx := x + OX
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _clear:175")
	var gz := z + OZ
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _clear:176")
	if gx < 0 or y < 0 or gz < 0 or gx >= size.x or y >= size.y or gz >= size.z:
		return
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _clear:178")
	v.set_voxel(gx, y, gz, 0)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _clear:179")
	var i := gx + size.x * (y + size.y * gz)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _clear:180")
	bones[i] = 0
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _clear:181")
	layers[i] = 0


func _layer_at(x: int, y: int, z: int) -> int:
	var zzt := Time.get_ticks_usec()
	var gx := x + OX
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _layer_at:186")
	var gz := z + OZ
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _layer_at:187")
	if gx < 0 or y < 0 or gz < 0 or gx >= size.x or y >= size.y or gz >= size.z:
		return 0
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _layer_at:189")
	return layers[gx + size.x * (y + size.y * gz)]


## The bone a figure-frame voxel belongs to by position (VillagerBuilder's part boxes, generalised).
func _auto_bone(x: int, y: int, z: int) -> StringName:
	var zzt := Time.get_ticks_usec()
	if y >= tt:
		return &"head"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _auto_bone:196")
	if (x <= 1 or x >= tw) and y >= ty + 2 and y <= tt - 1 and z >= 2 and z <= 5:
		var s := "_r" if x <= 1 else "_l"
		if y < wrist:
			return StringName("hand" + s)
		if y < elbow:
			return StringName("lower_arm" + s)
		return StringName("upper_arm" + s)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _auto_bone:203")
	if y <= ty - 1:
		return _leg_bone(x, y)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _auto_bone:205")
	return &"hips" if y <= ty + 2 else &"torso"


func _leg_bone(x: int, y: int) -> StringName:
	var zzt := Time.get_ticks_usec()
	var s := "_r" if x <= cx else "_l"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _leg_bone:210")
	if y <= 1:
		return StringName("foot" + s)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _leg_bone:212")
	if y < knee:
		return StringName("lower_leg" + s)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _leg_bone:214")
	return StringName("upper_leg" + s)


# Shade index inside a part's box (VillagerBuilder._shade): 0 = lit, rising toward shadow.
func _shade(x: int, y: int, z: int, b: AABB, levels: int) -> int:
	var zzt := Time.get_ticks_usec()
	var x0 := int(b.position.x)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _shade:220")
	var x1 := int(b.end.x) - 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _shade:221")
	var y0 := int(b.position.y)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _shade:222")
	var z0 := int(b.position.z)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _shade:223")
	var z1 := int(b.end.z) - 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _shade:224")
	var s := 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _shade:225")
	if x == x0 or x == x1:
		s += 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _shade:227")
	if z == z0:
		s += 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _shade:229")
	if y == y0:
		s += 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _shade:231")
	if z == z1 and absf(x - (x0 + x1) / 2.0) <= (x1 - x0) * 0.3:
		s -= 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _shade:233")
	if VoxelVolume.hash3(x * 3 + 1, y * 5 + 2, z * 7 + 3) > 0.9:
		s += 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _shade:235")
	return clampi(s, 0, levels - 1)


func _tone(role: StringName, x: int, y: int, z: int, b: AABB) -> int:
	var zzt := Time.get_ticks_usec()
	var g := _g(role)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _tone:240")
	var s := _shade(x, y, z, b, g.size())
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _tone:241")
	if role == &"skin":
		s = mini(s + skin_shift, g.size() - 1)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _tone:243")
	return g[s]


static func _corner(x: int, y: int, z: int, b: AABB) -> bool:
	var zzt := Time.get_ticks_usec()
	var ex := x == int(b.position.x) or x == int(b.end.x) - 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _corner:248")
	var ey := y == int(b.position.y) or y == int(b.end.y) - 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _corner:249")
	var ez := z == int(b.position.z) or z == int(b.end.z) - 1
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _corner:250")
	return ex and ey and ez


func _c(g: Array, i: int) -> int:
	var zzt := Time.get_ticks_usec()
	return g[clampi(i, 0, g.size() - 1)]


# ------------------------------------------------------------------ body

func _legs(garb: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	var bare := not _has(&"boot")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _legs:261")
	var boot := _g(&"boot") if not bare else []
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _legs:262")
	var trous := _g(&"trous")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _legs:263")
	var bare_shin := garb in [&"kilt", &"wrap_skirt"] or (garb == &"dress" and not _has(&"trous"))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _legs:264")
	for x0: int in [cx - 3, cx + 1]:
		var b := AABB(Vector3(x0, 0, 1), Vector3(3, leg_h, 5))
		for y in leg_h:
			for z in range(1, 6):
				for x in range(x0, x0 + 3):
					if y >= 3 and _corner(x, y, z, b):
						continue
					var id: int
					var layer := L_CLOTH
					if y <= 1 and not bare:
						id = _tone(&"boot", x, y, z, b)
					elif y == 2 and not bare:
						id = _c(boot, 2)
					elif bare and y <= 2:
						if y == 2 and (z == 1 or z == 5) and (x == x0 or x == x0 + 2):
							continue
						id = _tone(&"skin", x, y, z, b)
						layer = L_SKIN
					elif bare_shin and y < knee:
						id = _tone(&"skin", x, y, z, b)
						layer = L_SKIN
					else:
						id = _tone(&"trous", x, y, z, b)
						if x == x0 + (2 if x0 < cx else 0):
							id = _c(trous, 2)
					_put(x, y, z, id, layer)
		for x in range(x0, x0 + 3):
			if bare:
				_put(x, 0, 6, _skin(1), L_SKIN)
			else:
				_put(x, 0, 6, _c(boot, 1))
				_put(x, 1, 6, _c(boot, 0) if x == x0 + 1 else _c(boot, 1))
		if look.feature(&"frostbite", false) and bare:
			for x in range(x0, x0 + 3):
				_put(x, 0, 6, _c(_g(&"tar"), 0), L_SKIN)


func _torso(garb: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	var bare_chest := not _has(&"tunic")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _torso:303")
	var role := &"skin" if bare_chest else &"tunic"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _torso:304")
	var tunic := _g(role)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _torso:305")
	var belt_on := _has(&"belt")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _torso:306")
	var belt := _g(&"belt") if belt_on else tunic
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _torso:307")
	var b := AABB(Vector3(1, ty, 1), Vector3(tw, torso_h, 6))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _torso:308")
	var smock: bool = str(look.acc(&"over", &"")) == "smock"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _torso:309")
	for y in range(ty, ty + torso_h):
		for z in range(1, 7):
			for x in range(1, tw + 1):
				var waist := y >= ty + 1 and y <= elbow and (x == 1 or x == tw)
				var armpit_chamfer := y > elbow and y < tt and (x == 1 or x == tw) and (z == 1 or z == 6)
				var shoulder_top := y == tt and (x <= 2 or x >= tw - 1 or z == 1 or z == 6)
				if waist or armpit_chamfer or shoulder_top or _corner(x, y, z, b):
					continue
				var id := _tone(role, x, y, z, b)
				var layer := L_SKIN if bare_chest else L_CLOTH
				if y == ty and not bare_chest:
					id = _c(tunic, 2)
				elif (y == ty + 1 or y == ty + 2) and belt_on:
					id = _c(belt, 0) if z == 6 else _c(belt, 1)
					layer = L_CLOTH
				elif z == 6 and (x == cx - 2 or x == cx + 2) and y >= ty + 3 and y <= tt - 3 and not bare_chest:
					id = _c(tunic, 2)
				elif smock and z == 6 and (y == tt - 3 or y == tt - 4) and posmod(x, 2) == 0:
					id = _c(tunic, 2)
				_put(x, y, z, id, layer)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _torso:329")
	if bare_chest and str(look.recipe.get("sex", &"m")) == "f":
		# a wrap band across the chest (canopy kin, wrap_skirt cultures)
		var w := _g(&"trous")
		for y in range(tt - 5, tt - 2):
			for z in range(1, 7):
				for x in range(1, tw + 1):
					if _at(x, y, z) != 0 and (z == 1 or z == 6 or x == 1 or x == tw):
						_put(x, y, z, _c(w, 1 if y == tt - 4 else 2))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _torso:337")
	if look.dim(&"belly", false):
		for y in range(ty + 4, tt - 2):
			for x in range(cx - 2, cx + 3):
				if (y == ty + 4 or y == tt - 3) and (x == cx - 2 or x == cx + 2):
					continue
				_put(x, y, 7, _c(tunic, 0 if absi(x - cx) <= 1 else 1), L_SKIN if bare_chest else L_CLOTH, &"torso")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _torso:343")
	if belt_on and look.acc(&"buckle", true):
		var buckle := _g(&"accent")
		_put(cx, ty + 1, 6, _c(buckle, 1), L_ACC)
		_put(cx, ty + 2, 6, _c(buckle, 0), L_ACC)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _torso:347")
	if bare_chest:
		return
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _torso:349")
	if str(look.acc(&"collar", &"open")) == "open":
		for p in [Vector2i(cx - 1, tt - 1), Vector2i(cx, tt - 1), Vector2i(cx + 1, tt - 1), Vector2i(cx, tt - 2), Vector2i(cx - 1, tt), Vector2i(cx, tt), Vector2i(cx + 1, tt)]:
			_put(p.x, p.y, 6, _skin(1), L_SKIN)
		for p in [Vector2i(cx - 2, tt - 1), Vector2i(cx + 2, tt - 1), Vector2i(cx - 1, tt - 2), Vector2i(cx + 1, tt - 2), Vector2i(cx, tt - 3)]:
			_put(p.x, p.y, 6, _c(tunic, 2))
	else:
		for x in range(cx - 1, cx + 2):
			_put(x, tt, 6, _c(tunic, 2))
		_put(cx, tt, 5, _skin(1), L_SKIN)


## Dress / robe / kilt / wrap skirt: a shell round the legs from the hem down to `hem`; each voxel moves
## with the leg on its side (upper above the knee, lower below), so a seated figure's skirt lies on its lap.
## Solid cloth cross-section at the hip/knee seams (y = ty - 1, knee, knee - 1) and flush hips-to-skirt
## depth (z = 1..6 above knee, 1..5 below) prevent dark horizontal waist/knee cracks during mid-stride.
func _skirt(garb: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	var role := &"tunic" if garb in [&"dress", &"robe"] else &"skirt"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _skirt:366")
	if not _has(role):
		role = &"tunic"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _skirt:368")
	var g := _g(role)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _skirt:369")
	var hem: int
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _skirt:370")
	match garb:
		&"robe":
			hem = 2
		&"dress":
			hem = maxi(2, knee - 2)
		_:
			hem = maxi(3, knee)
	# On short-legged children (thigh <= 2), knee-length hem avoids shin-skirt swinging into hips on walk.
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _skirt:378")
	if thigh <= 2:
		hem = maxi(hem, knee)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _skirt:380")
	var kilt := garb == &"kilt"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _skirt:381")
	var trim := _g(&"trim") if _has(&"trim") else g
	# Match hips bottom hem band (y = ty, z = 1..6) smoothly to skirt perimeter so no waist ledge opens on stride.
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _skirt:383")
	if garb in [&"robe", &"dress"]:
		for z in range(1, 7):
			for x in range(cx - 4, cx + 5):
				if (x == cx - 4 or x == cx + 4) and (z == 1 or z == 6):
					continue
				if _at(x, ty, z) == 0:
					var hs := 2 if (x == cx - 4 or x == cx + 4 or z == 1) else 1
					_put(x, ty, z, _c(g, hs), L_CLOTH, &"hips")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _skirt:391")
	for y in range(hem, ty):
		var below_knee := y < knee
		# Taper flare to the lower hem only (never an abrupt flare step right at the knee hinge y == knee - 1).
		var flare := 1 if (below_knee and y < knee - 1 and garb != &"kilt") else 0
		# Flush depth z = 1..6 above knee (matches hips z = 1..6, zero rear overhang) and z = 1..5 below knee.
		var z0 := 1
		var z1 := 5 if below_knee else 6
		var rings: Array = [0, 1] if (flare == 1 and y == knee - 2) else [flare]
		var solid_cap := (y == ty - 1) or (y == knee) or (y == knee - 1)
		for rf: int in rings:
			var x0 := cx - 4 - rf
			var x1 := cx + 4 + rf
			for z in range(z0, z1 + 1):
				for x in range(x0, x1 + 1):
					var edge := x == x0 or x == x1 or z == z0 or z == z1
					if not edge and not solid_cap:
						continue
					if (x == x0 or x == x1) and (z == z0 or z == z1):
						continue          # round the corners
					var s := 1
					if not edge:
						s = 2             # shaded inner cloth backing prevents black hollow gap during stride
					elif z == z0:
						s = 2
					elif x == x0 or x == x1:
						s = 2
					elif z == z1 and posmod(x - cx, 3) == 0:
						s = 2             # folds
					if y == hem:
						s = mini(s + 1, g.size() - 1)
					var id := _c(g, s)
					if kilt and (posmod(x + z, 4) == 0 or y == ty - 2):
						id = _c(trim, 1 if y == ty - 2 else 2)   # sett bands
					var bone := _leg_bone(x, y)
					if y <= 1:
						bone = _leg_bone(x, 2)
					_put(x, y, z, id, L_CLOTH, bone)


func _arms() -> void:
	var zzt := Time.get_ticks_usec()
	var sleeve_role := &"tunic"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _arms:432")
	var over: StringName = look.acc(&"over", &"")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _arms:433")
	if over in [&"coat", &"tabard_coat"] and _has(&"over"):
		sleeve_role = &"over"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _arms:435")
	var bare_arm := not _has(&"tunic") and sleeve_role == &"tunic"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _arms:436")
	var tunic := _g(sleeve_role) if not bare_arm else _g(&"skin")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _arms:437")
	var rolled: bool = str(look.acc(&"sleeves", &"long")) == "rolled"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _arms:438")
	var cuff_y := mini(elbow, wrist + 2) if rolled else wrist        # rolled sleeve keeps upper arm clothed
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _arms:439")
	for x0: int in [0, tw]:
		var b := AABB(Vector3(x0, ty + 2, 2), Vector3(2, tt - ty - 2, 4))
		var right := x0 == 0
		for y in range(ty + 2, tt):
			for z in range(2, 6):
				for x in range(x0, x0 + 2):
					var outer := x == (0 if right else tw + 1)
					if outer and y == tt - 1 and (z == 2 or z == 5):
						continue
					var id: int
					var layer := L_CLOTH
					if y < wrist:
						if y == ty + 2 and (z == 2 or z == 5):
							continue
						id = _tone(&"skin", x, y, z, b)
						layer = L_SKIN
					elif bare_arm or y < cuff_y:
						id = _tone(&"skin", x, y, z, b)
						layer = L_SKIN
					elif y == cuff_y:
						id = _c(tunic, 2)
					else:
						id = _tone(sleeve_role, x, y, z, b)
					_put(x, y, z, id, layer)
		if int(look.acc(&"tattoo", 0)) > 0:
			var tg := _g(&"tattoo")
			for k in mini(int(look.acc(&"tattoo", 0)), 2):
				var y := wrist + 1 + k * 2
				if y < tt - 1:
					for z in range(2, 6):
						for x in range(x0, x0 + 2):
							if _layer_at(x, y, z) == L_SKIN:
								_put(x, y, z, _c(tg, 0), L_SKIN)
	# rings (greedy, wealthy)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _arms:473")
	if look.acc(&"rings", false):
		var acc := _g(&"accent")
		_put(1, ty + 3, 5, _c(acc, 0), L_ACC)
		_put(tw, ty + 3, 5, _c(acc, 1), L_ACC)


# ------------------------------------------------------------------ overs

func _over() -> void:
	var zzt := Time.get_ticks_usec()
	var over: StringName = look.acc(&"over", &"")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _over:483")
	var g := _g(&"over") if _has(&"over") else _g(&"linen")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _over:484")
	match over:
		&"apron", &"leather_apron":
			_apron(_g(&"apron") if _has(&"apron") else g, over == &"leather_apron")
		&"coat":
			_coat(g)
		&"cloak", &"fur_cloak":
			_cloak(g, over == &"fur_cloak")
		&"mantle":
			_mantle(g)
		&"stole":
			_stole(g)
		&"tabard":
			_tabard(g)
		&"plaid":
			_plaid(g)
		&"collar":
			_collar(_g(&"linen"))
		&"wrap_coat":
			_wrap_coat(g)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _over:503")
	if _has(&"sash"):
		_sash(_g(&"sash"))


## Apron (VillagerBuilder._apron, generalised): a bib on the chest, a skirt in front of the legs (each
## column moves with the leg behind it), a darker hem; the leather apron has tool loops in `accent` metal.
func _apron(a: Array, tools: bool) -> void:
	var zzt := Time.get_ticks_usec()
	for y in range(ty + 3, tt - 2):
		for x in range(cx - 2, cx + 3):
			var az := 7 if (look.dim(&"belly", false) and _at(x, y, 7) != 0) else 6
			_put(x, y, az, _c(a, 0) if x == cx else _c(a, 1), L_CLOTH, &"torso")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _apron:514")
	var over_skirt := StringName(String(look.acc(&"garb", &"tunic"))) != &"tunic"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _apron:515")
	var bottom := maxi(knee, ty - 3)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _apron:516")
	for y in range(bottom, ty + 1):
		for x in range(cx - 3, cx + 4):
			var edge := x == cx - 3 or x == cx + 3 or y == bottom
			var bone := &"hips" if y >= ty else _leg_bone(x, y)
			var az := 6
			if y < ty and not over_skirt:
				# On trousers, paint apron flush onto thigh fronts (z = 5) so it never floats over the leg gap in walk.
				if _at(x, y, 5) == 0:
					continue
				az = 5
			_put(x, y, az, _c(a, 2) if edge else _c(a, 1 if posmod(x, 3) == 0 else 0), L_CLOTH, bone)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _apron:527")
	if tools:
		var metal := _g(&"accent")
		var lz := 6 if (not over_skirt) else 7
		for x in [cx - 2, cx + 2]:
			if _at(x, ty - 1, lz - 1) != 0:
				_put(x, ty - 1, lz, _c(metal, 0), L_ACC, _leg_bone(x, ty - 1))


func _coat(g: Array) -> void:
	# Recolour the torso shell including belly (z = 7); keep y < tt so torso never encroaches on head bone.
	var zzt := Time.get_ticks_usec()
	for y in range(ty, tt):
		for z in range(1, 8):
			for x in range(1, tw + 1):
				if _at(x, y, z) == 0 or _layer_at(x, y, z) != L_CLOTH:
					continue
				if (y == ty + 1 or y == ty + 2) and _has(&"belt") and z <= 6:
					continue
				var s := 1
				if x == 1 or x == tw or z == 1:
					s = 2
				var front_z := 7 if _at(x, y, 7) != 0 else 6
				if z == front_z and x == cx:
					s = 3
				_put(x, y, z, _c(g, s))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _coat:551")
	for y in range(tt - 4, tt):
		var lz := 7 if _at(cx - 1, y, 7) != 0 else 6
		var rz := 7 if _at(cx + 1, y, 7) != 0 else 6
		_put(cx - 1, y, lz, _c(g, 0))
		_put(cx + 1, y, rz, _c(g, 0))
	# coat skirts to mid-thigh: a shell round the upper legs
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _coat:557")
	var hem := maxi(knee, ty - 3)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _coat:558")
	for y in range(hem, ty):
		for z in range(0, 7):
			for x in range(cx - 4, cx + 5):
				var edge := x == cx - 4 or x == cx + 4 or z == 0 or z == 6
				if not edge or ((x == cx - 4 or x == cx + 4) and (z == 0 or z == 6)):
					continue
				if z == 6 and x == cx:
					continue           # open at the front
				_put(x, y, z, _c(g, 2 if (y == hem or z == 0) else 1), L_CLOTH, _leg_bone(x, y))


## A cloak hangs at the back from the shoulders (strictly y <= tt - 1 so head turns/stoops never clip it)
## to the hips (never below: the legs swing there), between the arms; a brooch at the right shoulder.
func _cloak(g: Array, fur: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var bottom := ty + 2
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _cloak:573")
	for y in range(bottom, tt):
		for x in range(2, tw):
			var id := _c(g, 1 if posmod(x, 3) != 0 else 2)
			if y == bottom:
				id = _c(g, 2)
			_put(x, y, 0, id, L_CLOTH, &"torso")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _cloak:579")
	if fur:
		var f := _g(&"fur")
		for x in range(2, tw):
			_put(x, tt - 1, 0, _c(f, posmod(x, 3)), L_CLOTH, &"torso")
			for z in range(1, 7):
				if _at(x, tt - 1, z) != 0 and (z <= 2 or x <= 3 or x >= tw - 2):
					_put(x, tt - 1, z, _c(f, (x + z) % 3), L_CLOTH, &"torso")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _cloak:586")
	var acc := _g(&"accent")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _cloak:587")
	_put(3, tt - 1, 6, _c(acc, 0), L_ACC, &"torso")


## Draped mantle: a band from the left shoulder across the chest to the right hip, and down the back (y < tt).
func _mantle(g: Array) -> void:
	var zzt := Time.get_ticks_usec()
	for y in range(ty + 1, tt):
		var t := float(y - ty - 1) / maxf(1.0, float(tt - ty - 2))
		var xc := roundi(lerpf(2.0, float(tw - 1), t))
		var bone := &"torso" if y > ty + 2 else &"hips"
		for x in range(xc - 1, xc + 2):
			if x >= 2 and x <= tw - 1 and _at(x, y, 6) != 0:
				_put(x, y, 6, _c(g, 1 if x == xc else 0), L_CLOTH, bone)
			if x >= 2 and x <= tw - 1:
				_put(x, y, 0, _c(g, 2), L_CLOTH, bone)


func _stole(g: Array) -> void:
	var zzt := Time.get_ticks_usec()
	for y in range(ty - 2, tt):
		for x in [cx - 2, cx + 2]:
			var bone := &"torso" if y > ty + 2 else (&"hips" if y >= ty else _leg_bone(x, y))
			var sz := 6
			if y < ty and StringName(String(look.acc(&"garb", &"tunic"))) == &"tunic":
				if _at(x, y, 5) == 0:
					continue
				sz = 5
			_put(x, y, sz, _c(g, 0 if y > ty else 1), L_CLOTH, bone)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _stole:613")
	var acc := _g(&"accent")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _stole:614")
	var fz := 5 if StringName(String(look.acc(&"garb", &"tunic"))) == &"tunic" else 6
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _stole:615")
	if _at(cx - 2, ty - 2, fz) != 0:
		_put(cx - 2, ty - 2, fz, _c(acc, 1), L_ACC, _leg_bone(cx - 2, ty - 2))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _stole:617")
	if _at(cx + 2, ty - 2, fz) != 0:
		_put(cx + 2, ty - 2, fz, _c(acc, 1), L_ACC, _leg_bone(cx + 2, ty - 2))


## Tabard: front and back panels over the tunic in the over group, a centre stripe in `trim`.
## Below the belt, sits flush on thigh fronts (z = 5) so walking strides never float a block across the leg gap.
func _tabard(g: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var trim := _g(&"trim") if _has(&"trim") else _g(&"accent")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _tabard:625")
	var bottom := maxi(knee + 1, ty - 2)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _tabard:626")
	for y in range(bottom, tt):
		for x in range(cx - 3, cx + 4):
			var id := _c(trim, 1) if x == cx else _c(g, 0 if absi(x - cx) <= 2 else 1)
			var bone := &"torso" if y > ty + 2 else (&"hips" if y >= ty else _leg_bone(x, y))
			if y < ty:
				if _at(x, y, 5) != 0:
					_put(x, y, 5, id, L_CLOTH, bone)
			else:
				var fz := 7 if (look.dim(&"belly", false) and _at(x, y, 7) != 0) else 6
				_put(x, y, fz, id, L_CLOTH, bone)
				_put(x, y, 0, _c(g, 2), L_CLOTH, &"torso" if y > ty + 2 else &"hips")


func _plaid(g: Array) -> void:
	# a diagonal band over the left shoulder to the right hip (front & back, strictly y < tt), with a pin
	var zzt := Time.get_ticks_usec()
	for y in range(ty + 1, tt):
		var t := float(y - ty - 1) / maxf(1.0, float(tt - ty - 2))
		var xc := roundi(lerpf(2.0, float(tw - 1), t))
		var bone := &"torso" if y > ty + 2 else &"hips"
		for x in range(xc - 1, xc + 2):
			if x >= 2 and x <= tw - 1 and _at(x, y, 6) != 0:
				_put(x, y, 6, _c(g, posmod(x + y, 3)), L_CLOTH, bone)
			if x >= 2 and x <= tw - 1:
				_put(x, y, 0, _c(g, posmod(x + y, 3)), L_CLOTH, bone)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _plaid:650")
	_put(tw - 2, tt - 2, 7, _c(_g(&"accent"), 0), L_ACC, &"torso")


func _collar(g: Array) -> void:
	# Stay strictly between the arms (x in 2..tw-1) and on y = tt - 1 so arms and head never clip the collar.
	var zzt := Time.get_ticks_usec()
	for x in range(2, tw):
		for z in range(0, 8):
			var on_edge := z == 0 or z == 7 or x == 2 or x == tw - 1
			if not on_edge:
				continue
			if z == 7 and absi(x - cx) <= 1:
				continue
			_put(x, tt - 1, z, _c(g, 0 if z >= 6 else 1), L_CLOTH, &"torso")


## Steppe wrap coat: the coat with an overlap line from the left shoulder down to the right hip.
func _wrap_coat(g: Array) -> void:
	var zzt := Time.get_ticks_usec()
	_coat(g)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wrap_coat:668")
	for y in range(ty + 3, tt):
		var t := float(y - ty - 3) / maxf(1.0, float(tt - ty - 4))
		var x := roundi(lerpf(float(cx - 2), float(cx + 2), t))
		var fz := 7 if _at(x, y, 7) != 0 else 6
		_put(x, y, fz, _c(g, 3), L_CLOTH, &"torso")


func _sash(s: Array) -> void:
	var zzt := Time.get_ticks_usec()
	for z in range(1, 7):
		for x in range(1, tw + 1):
			for y: int in [ty + 1, ty + 2]:
				if _at(x, y, z) != 0 and (z == 1 or z == 6 or x <= 2 or x >= tw - 1):
					_put(x, y, z, _c(s, 0 if y == ty + 2 else 1), L_CLOTH, &"hips")
	# the knot's tail hangs at the left hip front, with the left leg
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _sash:682")
	for y in range(ty - 2, ty + 1):
		_put(cx + 3, y, 6, _c(s, 1 if y < ty else 0), L_CLOTH, &"hips" if y >= ty else _leg_bone(cx + 3, y))


# ------------------------------------------------------------------ head

func _head() -> void:
	var zzt := Time.get_ticks_usec()
	var b := AABB(Vector3(cx - 3, h0, 0), Vector3(7, 8, 7))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _head:690")
	var hair := _g(&"hair")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _head:691")
	var style: StringName = look.feature(&"hair_style", &"short")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _head:692")
	var hat: StringName = look.acc(&"hat", &"")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _head:693")
	var jaw: StringName = look.feature(&"jaw", &"narrow")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _head:694")
	var xl := cx - 3
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _head:695")
	var xr := cx + 3
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _head:696")
	for y in range(h0, h0 + 8):
		for z in range(0, 7):
			for x in range(xl, xr + 1):
				if _corner(x, y, z, b):
					continue
				if y == h0:
					var cut := z <= 1 or x == xl or x == xr
					if jaw == &"square":
						cut = z <= 1 or ((x == xl or x == xr) and z <= 3)
					elif jaw == &"round":
						cut = cut or (z == 6 and (x == xl + 1 or x == xr - 1))
					if cut:
						continue
				if y == h0 + 7 and (x == xl or x == xr or z == 0 or z == 6):
					continue
				if (y == h0 + 6 or y == h0 + 1) and (x == xl or x == xr) and (z == 0 or z == 6):
					continue
				var id := _tone(&"skin", x, y, z, b)
				var layer := L_SKIN
				if _is_hair(style, x, y, z, xl, xr):
					id = _c(hair, 2) if (z == 0 or x == xl or x == xr) else _c(hair, int(VoxelVolume.hash3(x, y, z) > 0.6))
					layer = L_HAIR
				_put(x, y, z, id, layer)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _head:719")
	_hair_extras(style, hair, xl, xr, hat)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _head:720")
	_face(hair, xl, xr)


func _is_hair(style: StringName, x: int, y: int, z: int, xl: int, xr: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var top := y >= h0 + 6
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _is_hair:725")
	var back := z <= 1 and y >= h0 + 2
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _is_hair:726")
	var sides := (x == xl or x == xr) and y >= h0 + 4 and z <= 4
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _is_hair:727")
	match style:
		&"bald":
			top = top and z <= 2
		&"long", &"braids":
			back = z <= 1 and y >= h0 + 1
			sides = (x == xl or x == xr) and y >= h0 + 1 and z <= 5
		&"cropped":
			top = y >= h0 + 7 or (y == h0 + 6 and z <= 4)
			back = z <= 0 and y >= h0 + 4
			sides = false
		&"receding":
			top = top and z <= 3
			sides = (x == xl or x == xr) and y >= h0 + 3 and y <= h0 + 5 and z <= 3
		&"shaved":
			return false
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _is_hair:742")
	return top or back or sides


func _hair_extras(style: StringName, hair: Array, xl: int, xr: int, hat: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	var fringe := style in [&"short", &"long", &"tied", &"bun", &"braids", &"curls"]
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _hair_extras:747")
	if fringe and hat not in [&"wrap", &"exec_hood"]:
		if hat in [&"kerchief", &"coif"]:
			# Let side locks peek out beneath a headscarf or coif so hair colour still reads.
			_put(xl + 1, h0 + 5, 6, _c(hair, 1), L_HAIR)
			_put(xr - 1, h0 + 5, 6, _c(hair, 1), L_HAIR)
		else:
			for x in range(xl + 1, xr):
				_put(x, h0 + 6, 6, _c(hair, 1), L_HAIR)
			_put(xl + 1, h0 + 5, 6, _c(hair, 1), L_HAIR)
			_put(xr - 1, h0 + 5, 6, _c(hair, 1), L_HAIR)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _hair_extras:757")
	var back_covered: bool = hat in [&"hood", &"pointed_hood", &"exec_hood", &"kerchief", &"coif", &"wrap"] or look.acc(&"veil", false)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _hair_extras:758")
	var top_covered := hat != &"" and hat != &"circlet"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _hair_extras:759")
	match style:
		&"tied":
			if not back_covered:
				var tie_g := _g(&"belt") if _has(&"belt") else _g(&"accent")
				for x in range(cx - 1, cx + 2):
					_put(x, h0 + 3, 0, _c(tie_g, 0), L_HAIR, &"head")
				_put(cx, h0 + 3, -1, _c(tie_g, 0), L_HAIR, &"head")
				for y in range(h0, h0 + 3):
					_put(cx, y, -1, _c(hair, 1 + (y - h0) % 2), L_HAIR, &"head")
		&"bun":
			if not back_covered:
				for y in range(h0 + 5, h0 + 8):
					for x in range(cx - 1, cx + 2):
						if y == h0 + 7 and x != cx:
							continue
						_put(x, y, -1, _c(hair, 1 if x == cx else 2), L_HAIR, &"head")
		&"braids":
			# Twin side braids framing the cheeks/ears (y >= h0) so head yaw never clips the chest.
			for x in [xl - 1, xr + 1]:
				for y in range(h0, h0 + 4):
					_put(x, y, 5, _c(hair, 1 + posmod(y, 2)), L_HAIR, &"head")
				_put(x, h0, 5, _c(_g(&"accent") if _has(&"accent") else hair, 0), L_HAIR, &"head")
				_put(x, h0 + 3, 4, _c(hair, 2), L_HAIR, &"head")
		&"long":
			# Shoulder-length back curtain stays at y >= h0 + 1 behind the head (z = -1) so head pitch/yaw never clips cloaks or torso.
			if not back_covered:
				for x in range(xl + 1, xr):
					_put(x, h0 + 1, -1, _c(hair, 2), L_HAIR, &"head")
					_put(x, h0 + 2, -1, _c(hair, 1), L_HAIR, &"head")
					_put(x, h0 + 3, -1, _c(hair, 2), L_HAIR, &"head")
		&"curls":
			if not top_covered:
				for z in range(1, 6):
					for x in range(xl + 1, xr):
						if posmod(x + z, 2) == 0:
							_put(x, h0 + 8, z, _c(hair, 1), L_HAIR)


func _face(hair: Array, xl: int, xr: int) -> void:
	var zzt := Time.get_ticks_usec()
	var brow_kind: StringName = look.feature(&"brow", &"thin")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:799")
	var brow_set: StringName = look.feature(&"brow_set", &"level")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:800")
	var brow_id: int = _skin(2) if brow_kind == &"thin" else _c(_g(&"brow") if _has(&"brow") else hair, 1)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:801")
	var bx := [cx - 2, cx - 1, cx + 1, cx + 2]
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:802")
	for x: int in bx:
		var y := h0 + 4
		if brow_set == &"furrow" and absi(x - cx) == 1:
			y = h0 + 4
		_put(x, y, 6, brow_id, L_HAIR if brow_kind != &"thin" else L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:807")
	if brow_kind == &"heavy":
		for x: int in bx:
			_put(x, h0 + 4, 7, brow_id, L_HAIR)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:810")
	if brow_set == &"furrow":
		_put(cx - 1, h0 + 5, 6, _skin(1), L_SKIN)
		_put(cx + 1, h0 + 5, 6, _skin(1), L_SKIN)
		_put(cx - 2, h0 + 5, 6, brow_id, L_HAIR)
		_put(cx + 2, h0 + 5, 6, brow_id, L_HAIR)
	# eyes (STYLE_RULES §9 N4: irises always inboard at cx +- 1, never wall-eyed!)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:816")
	var eye := _g(&"eye")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:817")
	var set_kind: StringName = look.feature(&"eyes", &"wide")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:818")
	var iris := _c(eye, 0)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:819")
	var white := _c(eye, 1)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:820")
	match set_kind:
		&"wide":
			_put(cx - 2, h0 + 3, 6, white, L_EYE); _put(cx - 1, h0 + 3, 6, iris, L_EYE)
			_put(cx + 1, h0 + 3, 6, iris, L_EYE); _put(cx + 2, h0 + 3, 6, white, L_EYE)
		&"close":
			# Close-set inboard eyes: irises inboard, soft skin corners (no white touching the nose).
			_put(cx - 2, h0 + 3, 6, _skin(1), L_SKIN); _put(cx - 1, h0 + 3, 6, iris, L_EYE)
			_put(cx + 1, h0 + 3, 6, iris, L_EYE); _put(cx + 2, h0 + 3, 6, _skin(1), L_SKIN)
		_:  # &"deep": shadowed deep-set eye sockets
			_put(cx - 2, h0 + 3, 6, _skin(3), L_SKIN); _put(cx - 1, h0 + 3, 6, iris, L_EYE)
			_put(cx + 1, h0 + 3, 6, iris, L_EYE); _put(cx + 2, h0 + 3, 6, _skin(3), L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:831")
	if look.feature(&"squint", false):
		for x: int in bx:
			_put(x, h0 + 4, 6, brow_id, L_HAIR if brow_kind != &"thin" else L_SKIN)
		_put(cx - 2, h0 + 3, 6, _skin(2), L_SKIN)
		_put(cx + 2, h0 + 3, 6, _skin(2), L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:836")
	_put(cx, h0 + 3, 6, _skin(1), L_SKIN)
	# nose (proud tip lit in skin[0]/skin[1] per N4, never dark wart at z = 8)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:838")
	var nose: StringName = look.feature(&"nose", &"button")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:839")
	var crooked := 1 if look.feature(&"crooked_nose", false) else 0
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:840")
	_put(cx, h0 + 2, 6, _skin(2), L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:841")
	match nose:
		&"button":
			_put(cx + crooked, h0 + 2, 7, _skin(1), L_SKIN)
			_put(cx, h0 + 3, 7, _skin(0), L_SKIN)
		&"long":
			_put(cx, h0 + 3, 7, _skin(0), L_SKIN)
			_put(cx + crooked, h0 + 2, 7, _skin(1), L_SKIN)
			_put(cx + crooked, h0 + 2, 8, _skin(1), L_SKIN)
		&"broad":
			_put(cx, h0 + 3, 7, _skin(0), L_SKIN)
			for x in range(cx - 1, cx + 2):
				_put(x + crooked, h0 + 2, 7, _skin(1 if x == cx else 2), L_SKIN)
		&"hooked":
			_put(cx, h0 + 4, 7, _skin(1), L_SKIN)
			_put(cx, h0 + 3, 7, _skin(0), L_SKIN)
			_put(cx + crooked, h0 + 2, 7, _skin(1), L_SKIN)
	# mouth and beard
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:858")
	var beard: StringName = look.feature(&"beard", &"")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:859")
	var bg := _g(&"beard") if _has(&"beard") else hair
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:860")
	var mouth: StringName = look.feature(&"mouth", &"neutral")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:861")
	if beard in [&"short", &"full", &"long"]:
		for x in range(cx - 2, cx + 3):
			_put(x, h0, 6, _c(bg, 1), L_BEARD)
		_put(cx - 2, h0 + 1, 6, _c(bg, 1), L_BEARD)
		_put(cx + 2, h0 + 1, 6, _c(bg, 1), L_BEARD)
	elif beard == &"moustache":
		_put(cx - 2, h0 + 1, 6, _c(bg, 1), L_BEARD)
		_put(cx + 2, h0 + 1, 6, _c(bg, 1), L_BEARD)
		_put(cx - 1, h0 + 2, 6, _c(bg, 1), L_BEARD)
		_put(cx + 1, h0 + 2, 6, _c(bg, 1), L_BEARD)
	elif beard == &"stubble":
		for x in range(cx - 2, cx + 3):
			if posmod(x, 2) == 0:
				_put(x, h0, 6, _skin(3), L_BEARD)
		_put(xl, h0 + 1, 5, _skin(3), L_BEARD)
		_put(xr, h0 + 1, 5, _skin(3), L_BEARD)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:877")
	var mouth_id := _skin(3)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:878")
	for x in range(cx - 1, cx + 2):
		_put(x, h0 + 1, 6, mouth_id, L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:880")
	if look.feature(&"lost_teeth", false):
		# Dark toothless gap in the mouth line (never a blinding white bucktooth).
		_put(cx + 1, h0 + 1, 6, _c(_g(&"dark"), 0), L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:883")
	match mouth:
		&"smile":
			if beard not in [&"moustache"]:
				_put(cx - 2, h0 + 2, 6, mouth_id, L_SKIN)
				_put(cx + 2, h0 + 2, 6, mouth_id, L_SKIN)
				_put(cx, h0 + 1, 6, _skin(2), L_SKIN)
		&"frown":
			if beard not in [&"short", &"full", &"long"]:
				_put(cx - 2, h0, 6, mouth_id, L_SKIN)
				_put(cx + 2, h0, 6, mouth_id, L_SKIN)
		&"grim":
			_put(cx - 1, h0 + 1, 6, _skin(2), L_SKIN)
			_put(cx + 1, h0 + 1, 6, _skin(2), L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:896")
	if beard in [&"short", &"full", &"long"]:
		for z in range(2, 6):
			_put(xl, h0, z, _c(bg, 2), L_BEARD)
			_put(xr, h0, z, _c(bg, 2), L_BEARD)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:900")
	if beard in [&"full", &"long"]:
		for x in range(cx - 1, cx + 2):
			_put(x, h0, 7, _c(bg, 2), L_BEARD)
		_put(cx - 2, h0 + 2, 6, _c(bg, 1), L_BEARD)
		_put(cx + 2, h0 + 2, 6, _c(bg, 1), L_BEARD)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:905")
	if beard == &"long" and StringName(String(look.acc(&"hat", &""))) != &"exec_hood":
		# Proud wizard/dwarf beard stepping out to z = 8 below the chin (y = h0-2..h0-1) so head yaw/stoop never clips chest.
		for x in range(cx - 1, cx + 2):
			_put(x, h0, 8, _c(bg, 1), L_BEARD, &"head")
			_put(x, h0 - 1, 8, _c(bg, 1 + posmod(x, 2)), L_BEARD, &"head")
		_put(cx, h0 - 2, 8, _c(bg, 2), L_BEARD, &"head")
		if look.acc(&"beard_rings", false):
			_put(cx, h0 - 1, 8, _c(_g(&"accent"), 0), L_ACC, &"head")
	# chin
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:914")
	match StringName(str(look.feature(&"chin", &"plain"))):
		&"cleft":
			if beard in [&"", &"stubble", &"moustache"]:
				_put(cx, h0, 6, _skin(3), L_SKIN)
		&"jut":
			if beard in [&"", &"stubble", &"moustache"]:
				_put(cx, h0, 7, _skin(1), L_SKIN)
	# cheeks: subtle freckles in skin ramp (saves a palette group & reads naturally), rosy, wrinkles
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:922")
	if look.feature(&"freckles", false):
		for p in [Vector2i(cx - 2, h0 + 2), Vector2i(cx + 2, h0 + 2)]:
			if _layer_at(p.x, p.y, 6) == L_SKIN:
				_put(p.x, p.y, 6, _skin(2), L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:926")
	if look.feature(&"rosy", false):
		if _layer_at(cx - 2, h0 + 2, 6) == L_SKIN:
			_put(cx - 2, h0 + 2, 6, _c(_g(&"cheek"), 0), L_SKIN)
		if _layer_at(cx + 2, h0 + 2, 6) == L_SKIN:
			_put(cx + 2, h0 + 2, 6, _c(_g(&"cheek"), 0), L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:931")
	if look.feature(&"wrinkles", false):
		if _layer_at(cx - 2, h0 + 2, 6) == L_SKIN:
			_put(cx - 2, h0 + 2, 6, _skin(2), L_SKIN)
		if _layer_at(cx + 2, h0 + 2, 6) == L_SKIN:
			_put(cx + 2, h0 + 2, 6, _skin(2), L_SKIN)
		_put(xl, h0 + 3, 5, _skin(3), L_SKIN)
		_put(xr, h0 + 3, 5, _skin(3), L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:938")
	if int(look.acc(&"tattoo", 0)) > 1:
		_put(cx - 2, h0 + 2, 6, _c(_g(&"tattoo"), 0), L_SKIN)
		_put(cx + 2, h0 + 2, 6, _c(_g(&"tattoo"), 0), L_SKIN)
	# ears
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:942")
	var ears: StringName = look.feature(&"ears", &"normal")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _face:943")
	if ears != &"hidden":
		for side: int in [xl - 1, xr + 1]:
			_put(side, h0 + 2, 3, _skin(2), L_SKIN)
			_put(side, h0 + 3, 3, _skin(1), L_SKIN)
			_put(side, h0 + 3, 4, _skin(2), L_SKIN)
			if ears == &"large":
				_put(side, h0 + 4, 3, _skin(1), L_SKIN)
				_put(side, h0 + 2, 4, _skin(2), L_SKIN)


# ------------------------------------------------------------------ headwear

func _headwear() -> void:
	var zzt := Time.get_ticks_usec()
	var kind: StringName = look.acc(&"hat", &"")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _headwear:957")
	if kind == &"":
		return
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _headwear:959")
	var g := _g(&"hat")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _headwear:960")
	var xl := cx - 3
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _headwear:961")
	var xr := cx + 3
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _headwear:962")
	match kind:
		&"cap", &"helmet":
			for z in range(0, 7):
				for x in range(xl, xr + 1):
					if _at(x, h0 + 7, z) != 0:
						_put(x, h0 + 7, z, _c(g, 1), L_HAT)
			for z in range(1, 6):
				for x in range(xl + 1, xr):
					_put(x, h0 + 8, z, _c(g, 0) if z >= 3 else _c(g, 1), L_HAT)
			if kind == &"cap":
				for x in range(xl + 1, xr):
					_put(x, h0 + 6, 7, _c(g, 2), L_HAT)
			else:
				# a steel cap: rim round the head and a nasal bar
				for z in range(0, 7):
					for x in [xl, xr]:
						_put(x, h0 + 6, z, _c(g, 2), L_HAT)
				for x in range(xl, xr + 1):
					_put(x, h0 + 6, 6, _c(g, 1), L_HAT)
					_put(x, h0 + 6, 0, _c(g, 2), L_HAT)
				_put(cx, h0 + 5, 7, _c(g, 0), L_HAT)
				_put(cx, h0 + 4, 7, _c(g, 1), L_HAT)
			if look.acc(&"lamp", false):
				_put(cx, h0 + 7, 7, _c(_g(&"lamp"), 0), L_ACC)
				_put(cx, h0 + 8, 6, _c(_g(&"accent"), 0), L_ACC)
		&"hood", &"pointed_hood", &"exec_hood":
			for y in range(h0 + 1, h0 + 8):
				for z in range(0, 5 if kind != &"exec_hood" else 7):
					for x: int in [xl - 1, xr + 1]:
						_put(x, y, z, _c(g, 2) if z == 0 else _c(g, 1), L_HAT, &"head")
			for z in range(0, 6 if kind != &"exec_hood" else 7):
				for x in range(xl, xr + 1):
					_put(x, h0 + 8, z, _c(g, 0) if z >= 2 and x > xl and x < xr else _c(g, 1), L_HAT, &"head")
			for y in range(h0 + 1, h0 + 8):
				for x in range(xl, xr + 1):
					_put(x, y, -1, _c(g, 2), L_HAT, &"head")
			# Hood lower rim stays on `head` (y = h0), while the shoulder cowl anchors flush on `torso` back
			# (y = h0 - 1, z = 0 touching torso z = 1): zero detached bone islands and zero head/torso clipping.
			for x in range(xl, xr + 1):
				_put(x, h0, -1, _c(g, 2), L_HAT, &"head")
				_put(x, h0, 0, _c(g, 2), L_HAT, &"head")
			for x in range(maxi(2, xl), mini(tw - 1, xr) + 1):
				if _at(x, h0 - 1, 1) != 0:
					_put(x, h0 - 1, 0, _c(g, 2), L_HAT, &"torso")
			if kind == &"pointed_hood":
				_put(cx, h0 + 9, 1, _c(g, 1), L_HAT, &"head")
				_put(cx, h0 + 9, 0, _c(g, 1), L_HAT, &"head")
				_put(cx, h0 + 10, 0, _c(g, 2), L_HAT, &"head")
				_put(cx, h0 + 10, -1, _c(g, 2), L_HAT, &"head")
				_put(cx, h0 + 11, -1, _c(_g(&"accent"), 0), L_HAT, &"head")
				# patchwork
				_put(xl - 1, h0 + 5, 2, _c(_g(&"trim") if _has(&"trim") else _g(&"rag"), 0), L_HAT, &"head")
				_put(xr - 1, h0 + 8, 3, _c(_g(&"trim") if _has(&"trim") else _g(&"rag"), 0), L_HAT, &"head")
			elif kind == &"hood":
				_put(cx, h0 + 9, 1, _c(g, 1), L_HAT, &"head")
			else:
				# executioner: full face mask clearing BOTH z = 7 and z = 8 (long noses & beards!), with recessed readable eye holes.
				for y in range(h0 - 3, h0 + 8):
					for x in range(xl, xr + 1):
						if _at(x, y, 7) != 0 and (y >= h0 or _bone_at(x, y, 7) == &"head"):
							_clear(x, y, 7)
						if _at(x, y, 8) != 0 and (y >= h0 or _bone_at(x, y, 8) == &"head"):
							_clear(x, y, 8)
						if y >= h0:
							_put(x, y, 6, _c(g, 0 if (x + y) % 3 else 1), L_HAT, &"head")
				# Clear 1-voxel recessed eye slits at z = 6 exposing skin/eyes at z = 5 so front mask reads unmistakably.
				for ex: int in [cx - 1, cx + 1]:
					_clear(ex, h0 + 3, 6)
					_put(ex, h0 + 3, 5, _skin(1), L_SKIN, &"head")
				for x in range(maxi(2, xl), mini(tw - 1, xr) + 1):
					for z in range(0, 7):
						if (x == xl or x == xr or z == 0 or z == 6) and _at(x, h0 - 1, z) != 0:
							_put(x, h0 - 1, z, _c(g, 2), L_HAT, &"torso")
		&"brim", &"straw":
			for z in range(-1, 8):
				for x in range(xl - 2, xr + 3):
					var d := Vector2(x + 0.5 - (cx + 0.5), (z + 0.5 - 3.5) * 1.2).length()
					if d < 6.2:
						_put(x, h0 + 7, z, _c(g, 1) if d < 5.0 else _c(g, 2), L_HAT)
			for y in range(h0 + 8, h0 + 10):
				for z in range(1, 6):
					for x in range(xl + 1, xr):
						var id := _c(g, 0) if y == h0 + 9 else (_c(g, 2) if y == h0 + 8 and z == 5 else _c(g, 1))
						if kind == &"brim" and y == h0 + 8 and _has(&"trim"):
							id = _c(_g(&"trim"), 1)
						_put(x, y, z, id, L_HAT)
			if look.acc(&"feather", false):
				var fg := _g(&"trim") if _has(&"trim") else _g(&"linen")
				_put(xr - 1, h0 + 9, 1, _c(fg, 0), L_HAT)
				_put(xr - 1, h0 + 10, 1, _c(fg, 0), L_HAT)
				_put(xr - 1, h0 + 10, 2, _c(fg, 1), L_HAT)
				_put(xr - 1, h0 + 11, 2, _c(fg, 0), L_HAT)
		&"kerchief", &"coif":
			for z in range(-1, 7):
				for x in range(xl - 1, xr + 2):
					for y in range(h0 + 3, h0 + 9):
						var inside := x >= xl and x <= xr and z >= 0 and z <= 6 and y <= h0 + 7
						if inside:
							continue
						var near := _at(clampi(x, xl, xr), clampi(y, h0, h0 + 7), clampi(z, 0, 6)) != 0
						if not near:
							continue
						if z == 6 and y < h0 + 7:
							continue
						if z > 4 and y < h0 + 6 and (x == xl - 1 or x == xr + 1):
							continue
						if y == h0 + 8 and (x == xl - 1 or x == xr + 1 or z == -1 or z == 6):
							continue
						_put(x, y, z, _c(g, 0 if y >= h0 + 7 else 1), L_HAT)
			# front band over the brow line
			for x in range(xl, xr + 1):
				_put(x, h0 + 6, 6, _c(g, 0), L_HAT)
				_put(x, h0 + 7, 6, _c(g, 0), L_HAT)
			if kind == &"kerchief":
				_put(cx, h0 + 4, -2, _c(g, 2), L_HAT)        # the knot at the back
				_put(cx, h0 + 3, -2, _c(g, 1), L_HAT)
			else:
				for x: int in [xl - 1, xr + 1]:               # ties under the chin
					_put(x, h0 + 2, 5, _c(g, 1), L_HAT)
					_put(x, h0 + 1, 5, _c(g, 1), L_HAT)
		&"circlet":
			for z in range(0, 7):
				for x in range(xl, xr + 1):
					if (x == xl or x == xr or z == 0 or z == 6) and _at(x, h0 + 6, z) != 0:
						_put(x, h0 + 6, z, _c(g, 1 if z != 6 else 0), L_HAT)
			_put(cx, h0 + 6, 7, _c(g, 0), L_HAT)
			if look.acc(&"crown", false):
				for x in [xl + 1, cx, xr - 1]:
					_put(x, h0 + 7, 6, _c(g, 0), L_HAT)
					_put(x, h0 + 8, 6, _c(g, 1), L_HAT)
		&"fur_hat":
			for y in range(h0 + 6, h0 + 10):
				for z in range(-1, 8):
					for x in range(xl - 1, xr + 2):
						var d := Vector2(x + 0.5 - (cx + 0.5), (z + 0.5 - 3.5)).length()
						if d > 4.6 or (y == h0 + 9 and d > 3.6):
							continue
						if y < h0 + 8 and d < 3.4 and z < 6:
							continue
						var id := _c(g, posmod(x * 3 + y + z, 4))
						_put(x, y, z, id, L_HAT)
		&"wrap":
			for y in range(h0 + 5, h0 + 10):
				for z in range(-1, 8):
					for x in range(xl - 1, xr + 2):
						var d := Vector2(x + 0.5 - (cx + 0.5), (z + 0.5 - 3.5) * 0.95).length()
						var r := 4.4 if y < h0 + 9 else 3.2
						if d > r or (d < r - 1.2 and y < h0 + 8):
							continue
						if z >= 6 and y < h0 + 6:
							continue
						_put(x, y, z, _c(g, 1 if posmod(y + roundi(x * 0.5), 2) == 0 else 0), L_HAT)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _headwear:1114")
	if look.acc(&"veil", false):
		# Keep the entire veil curtain on `head` at y >= h0 (z = -1) so head yaw never shears or clips torso.
		var vg := _g(&"veil") if _has(&"veil") else g
		for y in range(h0, h0 + 6):
			for x in range(xl - 1, xr + 2):
				_put(x, y, -1, _c(vg, 1 if posmod(x, 3) else 2), L_HAT, &"head")
			for z in range(0, 3):
				if y >= h0 + 1:
					_put(xl - 1, y, z, _c(vg, 1), L_HAT, &"head")
					_put(xr + 1, y, z, _c(vg, 1), L_HAT, &"head")
		# Anchor the top edge of the veil onto the back of the head so it is always 6-connected.
		for x in range(xl, xr + 1):
			_put(x, h0 + 5, 0, _c(vg, 1), L_HAT, &"head")


# ------------------------------------------------------------------ wounds

func _wounds() -> void:
	var zzt := Time.get_ticks_usec()
	var xl := cx - 3
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1133")
	var xr := cx + 3
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1134")
	var masked := StringName(String(look.acc(&"hat", &""))) == &"exec_hood"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1135")
	if look.feature(&"scar", false) and not masked:
		var red := _c(_g(&"cheek"), 1)
		if _layer_at(cx + 1, h0 + 4, 6) == L_SKIN:
			_put(cx + 1, h0 + 4, 6, red, L_ACC)
		if _layer_at(cx + 2, h0 + 2, 6) == L_SKIN:
			_put(cx + 2, h0 + 2, 6, red, L_ACC)
		if _layer_at(cx + 3, h0 + 3, 6) == L_SKIN:
			_put(cx + 3, h0 + 3, 6, red, L_ACC)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1143")
	if look.feature(&"brand", false) and not masked:
		if _layer_at(cx - 2, h0 + 2, 6) == L_SKIN:
			_put(cx - 2, h0 + 2, 6, _c(_g(&"tar"), 0), L_ACC)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1146")
	if look.feature(&"burn", false):
		for y in range(wrist, tt - 1):
			for z in range(2, 6):
				if posmod(y + z, 2) == 0 and _at(tw + 1, y, z) != 0:
					_put(tw + 1, y, z, _skin(3), L_SKIN)
		if not masked and _layer_at(cx + 2, h0 + 1, 6) == L_SKIN:
			_put(cx + 2, h0 + 1, 6, _skin(3), L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1153")
	if look.feature(&"eyepatch", false) and not masked:
		var dark := _c(_g(&"black"), 0)
		_put(cx + 1, h0 + 3, 6, dark, L_ACC)
		_put(cx + 2, h0 + 3, 6, dark, L_ACC)
		_put(cx + 1, h0 + 3, 7, dark, L_ACC)
		for z in range(0, 6):
			if _at(xr, h0 + 5, z) != 0:
				_put(xr, h0 + 5, z, dark, L_ACC)
		_put(xr - 1, h0 + 4, 6, dark, L_ACC)
	elif look.feature(&"milky_eye", false) and not masked:
		_put(cx + 1, h0 + 3, 6, _c(pal.groups[&"beard"], 1), L_EYE)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1164")
	if look.feature(&"chest_scar", false):
		var red := _c(pal.groups[&"cheek"], 1)
		for p: Vector2i in [Vector2i(cx, tt - 1), Vector2i(cx - 1, tt - 2), Vector2i(cx + 1, tt - 3)]:
			if _layer_at(p.x, p.y, 6) == L_SKIN:
				_put(p.x, p.y, 6, red, L_ACC)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1169")
	if look.feature(&"torn_ear", false) and not masked:
		# Only notch exposed skin ear voxels — never punch an open hole through hoods/kerchiefs/coifs.
		if _layer_at(xr + 1, h0 + 3, 4) == L_SKIN:
			_clear(xr + 1, h0 + 3, 4)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1173")
	if look.feature(&"bandage", false):
		var ln := _g(&"linen")
		for z in range(0, 7):
			for x in range(xl, xr + 1):
				if (x == xl or x == xr or z == 0 or z == 6) and _at(x, h0 + 5, z) != 0 and StringName(String(look.acc(&"hat", &""))) == &"":
					_put(x, h0 + 5, z, _c(ln, posmod(x + z, 2)), L_ACC)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1179")
	if look.feature(&"lost_fingers", false):
		_clear(0, ty + 2, 4)
		_clear(1, ty + 2, 4)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1182")
	if look.feature(&"lost_hand", false):
		for y in range(ty + 2, wrist):
			for z in range(2, 6):
				for x in range(0, 2):
					_clear(x, y, z)
		if look.feature(&"hook", false):
			var st: Array = _g(&"accent") if StringName(String(look.recipe.get(&"culture", &""))) == &"hedgefolk" else pal.groups[&"steel"]
			_put(1, wrist - 1, 3, _c(st, 1), L_ACC, &"hand_r")
			_put(1, wrist - 2, 3, _c(st, 0), L_ACC, &"hand_r")
			_put(1, wrist - 2, 4, _c(st, 0), L_ACC, &"hand_r")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1192")
	if look.feature(&"frostbite", false):
		for z in range(2, 6):
			for x: int in [0, 1, tw, tw + 1]:
				if _at(x, ty + 2, z) != 0:
					_put(x, ty + 2, z, _c(_g(&"tar"), 0), L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1197")
	if look.acc(&"soot", false):
		var soot := _c(pal.groups[&"tar"], 0)
		for z in range(2, 6):
			for x: int in [0, 1, tw, tw + 1]:
				if _layer_at(x, ty + 3, z) == L_SKIN and posmod(x + z, 2) == 0:
					_put(x, ty + 3, z, soot, L_SKIN)
		# Put cheek smudge only on unclaimed skin (never overwrites brand/scar or exec mask).
		if not masked and _layer_at(cx - 2, h0 + 2, 6) == L_SKIN:
			_put(cx - 2, h0 + 2, 6, _skin(3), L_SKIN)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1206")
	if look.feature(&"sling", false):
		var ln := _g(&"linen")
		# a band from the left shoulder across the chest to the right hip, where the arm rests in it
		for y in range(ty + 3, tt):
			var t := float(y - ty - 3) / maxf(1.0, float(tt - ty - 4))
			var x := roundi(lerpf(2.0, float(tw - 1), t))
			_put(x, y, 7 if look.dim(&"belly", false) and y < tt - 2 else 6, _c(ln, 0), L_ACC, &"torso")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1213")
	var patches := int(look.acc(&"patches", 0))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _wounds:1214")
	if patches > 0:
		var rag := _g(&"rag")
		var spots := [Vector3i(cx - 3, ty + 5, 6), Vector3i(cx + 1, knee + 1, 5), Vector3i(tw, ty + 7, 5), Vector3i(cx + 2, ty + 3, 0)]
		for i in mini(patches, spots.size()):
			var s: Vector3i = spots[i]
			if _at(s.x, s.y, s.z) != 0 and _layer_at(s.x, s.y, s.z) == L_CLOTH:
				_put(s.x, s.y, s.z, _c(rag, i % 2), L_CLOTH)


# ------------------------------------------------------------------ items

func _bone_at(x: int, y: int, z: int) -> StringName:
	var zzt := Time.get_ticks_usec()
	var gx := x + OX
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _bone_at:1227")
	var gz := z + OZ
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _bone_at:1228")
	if gx < 0 or y < 0 or gz < 0 or gx >= size.x or y >= size.y or gz >= size.z:
		return &""
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _bone_at:1230")
	var bi := bones[gx + size.x * (y + size.y * gz)]
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _bone_at:1231")
	return RigParts.BONES[bi - 1] if (bi > 0 and bi <= RigParts.BONES.size()) else &""


func _front_z(x: int, y: int) -> int:
	var zzt := Time.get_ticks_usec()
	if _at(x, y, 7) != 0 and _bone_at(x, y, 7) == &"torso":
		return 8
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _front_z:1237")
	if _at(x, y, 6) != 0 and _bone_at(x, y, 6) == &"torso":
		return 7
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _front_z:1239")
	return 6


## Write a back-item voxel on `torso` at `bz`, adding a flush backing strap voxel at z = 0 if `bz == -1`
## sits behind empty air over the torso back so diagonal items never float or detach on `torso`.
func _put_back(x: int, y: int, bz: int, id: int, strap_id: int) -> void:
	var zzt := Time.get_ticks_usec()
	_put(x, y, bz, id, L_ACC, &"torso")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _put_back:1246")
	if bz == -1 and y >= ty + 3 and y < tt and x >= 2 and x <= tw - 1 and _at(x, y, 0) == 0 and _at(x, y, 1) != 0:
		_put(x, y, 0, strap_id, L_ACC, &"torso")


func _items() -> void:
	var zzt := Time.get_ticks_usec()
	var acc := _g(&"accent")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1252")
	var wood: Array = pal.groups[&"wood"]
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1253")
	var metal := acc
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1254")
	var is_hedge := StringName(String(look.recipe.get(&"culture", &""))) == &"hedgefolk"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1255")
	var blade: Array = acc if (is_hedge or StringName(String(look.slot(&"accent"))) in [&"iron", &"steel"]) else pal.groups[&"steel"]
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1256")
	var strap: Array = _g(&"belt") if _has(&"belt") else (_g(&"boot") if _has(&"boot") else pal.groups[&"leather"])
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1257")
	var masked := StringName(String(look.acc(&"hat", &""))) == &"exec_hood"
	# Back plane flush behind the torso (z = 0) or behind a back over-garment (z = -1).
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1259")
	var has_back_layer: bool = StringName(String(look.acc(&"over", &""))) in [&"cloak", &"fur_cloak", &"mantle", &"plaid", &"tabard"]
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1260")
	var bz := -1 if has_back_layer else 0
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1261")
	var back_kind := StringName(String(look.acc(&"back", &"")))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1262")
	match back_kind:
		&"shield":
			var sg: Array = _g(&"trim") if _has(&"trim") else wood
			var c := Vector2(cx + 0.5, (ty + tt) * 0.5 + 0.5)
			for y in range(ty + 1, tt):
				for x in range(1, tw + 1):
					var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
					if d < 4.6:
						var id := _c(metal, 1) if d > 3.8 else (_c(acc, 0) if d < 1.0 else _c(sg, posmod(x, 2)))
						_put_back(x, y, bz, id, _c(strap, 1))
		&"sack", &"creel":
			var sg: Array = pal.groups[&"canvas"] if back_kind == &"sack" else pal.groups[&"straw"]
			for y in range(ty + 3, tt):
				for x in range(2, tw):
					for z: int in [bz, bz - 1]:
						if str(back_kind) == "creel" and z == bz - 1 and float(posmod(y, 2)) == 0:
							_put(x, y, z, _c(sg, 2), L_ACC, &"torso")
							continue
						_put(x, y, z, _c(sg, 1 if posmod(x + y, 3) else 2), L_ACC, &"torso")
					if bz == -1 and _at(x, y, 0) == 0 and _at(x, y, 1) != 0:
						_put(x, y, 0, _c(sg, 2), L_ACC, &"torso")
			for sx: int in [3, tw - 2]:
				_put(sx, tt - 1, 6, _c(strap, 1), L_ACC, &"torso")
				if _at(sx, tt - 1, 5) != 0:
					_put(sx, tt - 1, 5, _c(strap, 1), L_ACC, &"torso")
		&"pick", &"spade", &"axe":
			# Single-bone (`torso`) 6-connected diagonal handle across the back; upper end steps behind head/hood
			# cleanly at y >= tt - 1 so it never carves head voxels or clips during head pitch/yaw.
			var head_bz := mini(bz, -2 if _at(cx, tt + 1, -1) != 0 else -1)
			var n := tt - ty - 1
			var x_start := tw - 1
			var x_end := 3 if back_kind == &"axe" else 2
			var prev_x := x_start
			var prev_z := bz
			for i in range(0, n + 2):
				var x := roundi(lerpf(float(x_start), float(x_end), float(i) / maxf(1.0, float(n + 1))))
				var y := ty + 1 + i
				var cz := head_bz if y >= tt else bz
				if i > 0 and cz != prev_z:
					var step_z := signi(cz - prev_z)
					var zz := prev_z
					while zz != cz:
						zz += step_z
						_put(prev_x, y - 1, zz, _c(wood, 1), L_ACC, &"torso")
				if i > 0 and x != prev_x:
					var step_x := signi(x - prev_x)
					var bx := prev_x
					while bx != x:
						_put_back(bx, y, cz, _c(wood, 1), _c(strap, 1))
						bx += step_x
				_put_back(x, y, cz, _c(wood, 0 if i % 2 else 1), _c(strap, 1))
				prev_x = x
				prev_z = cz
			var hx := x_end
			var hy := ty + 2 + n
			match back_kind:
				&"pick":
					for d in range(-2, 3):
						var py := hy - absi(d) / 2
						_put(hx + d, py, head_bz, _c(metal, 1 if absi(d) < 2 else 0), L_ACC, &"torso")
						if absi(d) == 2:
							_put(hx + d, hy, head_bz, _c(metal, 1), L_ACC, &"torso")
				&"spade":
					for y in range(hy - 1, hy + 2):
						for x in range(hx - 1, hx + 1):
							_put(x, y, head_bz, _c(metal, 1), L_ACC, &"torso")
				&"axe":
					# Blade tucked behind shoulder (x = 2..3) so it reads in 3/4 back without specking beside ear in front view.
					for y in range(hy - 2, hy + 1):
						_put(hx - 1, y, head_bz, _c(blade, 1 if y != hy - 1 else 0), L_ACC, &"torso")
					_put(hx, hy - 1, head_bz, _c(blade, 0), L_ACC, &"torso")
		&"lute":
			# Single-bone (`torso`) lute reusing `wood` ramp + `accent` peg; neck clears head/hood at y >= tt.
			var head_bz := mini(bz, -2 if _at(cx, tt + 1, -1) != 0 else -1)
			for y in range(ty + 1, ty + 6):
				for x in range(cx - 2, cx + 3):
					if (y == ty + 1 or y == ty + 5) and absi(x - cx) == 2:
						continue
					_put_back(x, y, bz, _c(wood, 0 if absi(x - cx) < 2 else 1), _c(strap, 1))
			_put(cx, ty + 3, bz, _c(wood, 2), L_ACC, &"torso")
			for y in range(ty + 6, tt):
				_put_back(cx, y, bz, _c(wood, 2), _c(strap, 1))
			if head_bz != bz:
				var zz := bz
				var sz_step := signi(head_bz - bz)
				while zz != head_bz:
					zz += sz_step
					_put(cx, tt - 1, zz, _c(wood, 2), L_ACC, &"torso")
			_put(cx, tt, head_bz, _c(wood, 2), L_ACC, &"torso")
			_put(cx + 1, tt, head_bz, _c(acc, 0), L_ACC, &"torso")
			_put(cx + 1, tt + 1, head_bz, _c(wood, 1), L_ACC, &"torso")
		&"bow_case":
			# Single-bone (`torso`) quiver/bow-case with full multi-column X bridging and back-plane anchor.
			var prev_x := 2
			var steps := maxi(2, tt - ty - 1)
			for i in range(0, steps):
				var x := roundi(lerpf(2.0, float(tw - 1), float(i) / maxf(1.0, float(steps - 1))))
				var y := ty + 1 + i
				if i > 0 and x != prev_x:
					var step_x := signi(x - prev_x)
					var bx := prev_x
					while bx != x:
						_put_back(bx, y, bz, _c(strap, 1), _c(strap, 1))
						bx += step_x
				_put_back(x, y, bz, _c(strap, i % 2), _c(strap, 1))
				prev_x = x
	# Belt items: kept strictly on `hips` (rows ty..ty+2, anchored onto belt z = 6 -> z = 7) so nothing snaps in half or clips torso/thighs.
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1369")
	for raw_it in look.acc(&"belt_items", []):
		var it := StringName(String(raw_it))
		match it:
			&"hammer":
				_put(cx - 3, ty + 1, 7, _c(wood, 0), L_ACC, &"hips")
				_put(cx - 3, ty + 2, 7, _c(metal, 1), L_ACC, &"hips")
				_put(cx - 4, ty + 2, 7, _c(metal, 0), L_ACC, &"hips")
				_put(cx - 2, ty + 2, 7, _c(metal, 0), L_ACC, &"hips")
			&"tongs":
				_put(cx - 3, ty + 1, 7, _c(metal, 0), L_ACC, &"hips")
				_put(cx - 3, ty + 2, 7, _c(metal, 1), L_ACC, &"hips")
				_put(cx - 2, ty + 2, 7, _c(metal, 0), L_ACC, &"hips")
			&"purse":
				_put(cx + 2, ty + 1, 7, _c(strap, 0), L_ACC, &"hips")
				_put(cx + 3, ty + 1, 7, _c(strap, 1), L_ACC, &"hips")
				_put(cx + 2, ty + 2, 7, _c(acc, 0), L_ACC, &"hips")
			&"dirk":
				# Sheathed belt dirk: leather sheath + metal guard/pommel (reuses strap + accent).
				_put(cx - 3, ty + 1, 7, _c(strap, 1), L_ACC, &"hips")
				_put(cx - 2, ty + 1, 7, _c(strap, 0), L_ACC, &"hips")
				_put(cx - 2, ty + 2, 7, _c(acc, 0), L_ACC, &"hips")
			&"horn":
				_put(tw - 2, ty + 1, 7, _c(pal.groups[&"bone"], 2), L_ACC, &"hips")
				_put(tw - 2, ty + 2, 7, _c(pal.groups[&"bone"], 0), L_ACC, &"hips")
				_put(tw - 1, ty + 2, 7, _c(pal.groups[&"bone"], 1), L_ACC, &"hips")
			&"scroll_case":
				_put(cx + 3, ty + 1, 7, _c(strap, 1), L_ACC, &"hips")
				_put(cx + 3, ty + 2, 7, _c(strap, 0), L_ACC, &"hips")
				_put(cx + 2, ty + 2, 7, _c(acc, 0), L_ACC, &"hips")
			&"sporran":
				var sp_g := _g(&"over") if _has(&"over") else strap
				_put(cx, ty + 1, 7, _c(sp_g, 1), L_ACC, &"hips")
				_put(cx, ty + 2, 7, _c(sp_g, 0), L_ACC, &"hips")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1402")
	match StringName(String(look.acc(&"chest", &""))):
		&"pendant":
			if _at(cx, tt - 3, 7) == 0 or _bone_at(cx, tt - 3, 7) == &"torso":
				_put(cx, tt - 3, _front_z(cx, tt - 3), _c(acc, 0), L_ACC, &"torso")
		&"beads":
			for bp: Vector2i in [Vector2i(cx - 1, tt - 3), Vector2i(cx, tt - 4), Vector2i(cx + 1, tt - 3)]:
				if _at(bp.x, bp.y, 7) == 0 or _bone_at(bp.x, bp.y, 7) == &"torso":
					_put(bp.x, bp.y, _front_z(bp.x, bp.y), _c(wood, 1 if bp.x == cx else 0), L_ACC, &"torso")
		&"posy":
			var px := mini(cx + 2, tw - 2)
			_put(px, tt - 2, _front_z(px, tt - 2), _c(pal.groups[&"moss_dye"], 0), L_ACC, &"torso")
			_put(px + 1, tt - 2, _front_z(px + 1, tt - 2), _c(pal.groups[&"saffron"], 0), L_ACC, &"torso")
		&"brooch":
			var bx := maxi(cx - 2, 2)
			if _at(bx, tt - 2, 7) == 0 or _bone_at(bx, tt - 2, 7) == &"torso":
				_put(bx, tt - 2, _front_z(bx, tt - 2), _c(acc, 0), L_ACC, &"torso")
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd _items:1418")
	if not masked:
		for raw_fi in look.acc(&"face_items", []):
			var it := StringName(String(raw_fi))
			match it:
				&"spectacles":
					var br: Array = pal.groups[&"brass"]
					var ln: Array = pal.groups[&"lens"]
					var has_patch := bool(look.feature(&"eyepatch", false))
					# If wearing an eyepatch on cx+1..cx+2, frame only the uncovered eye + bridge so eyepatch is never overwritten.
					var lens_xs := [cx - 2, cx - 1] if has_patch else [cx - 2, cx - 1, cx + 1, cx + 2]
					for x: int in lens_xs:
						_put(x, h0 + 3, 7, _c(br, 1) if absi(x - cx) == 2 else _c(ln, 0), L_ACC)
					_put(cx, h0 + 3, 7, _c(br, 0), L_ACC)
				&"pipe":
					_put(cx + 1, h0 + 1, 7, _c(wood, 1), L_ACC)
					_put(cx + 1, h0 + 1, 8, _c(wood, 1), L_ACC)
					_put(cx + 2, h0 + 1, 8, _c(wood, 1), L_ACC)
					_put(cx + 2, h0 + 2, 8, _c(wood, 0), L_ACC)
				&"straw":
					_put(cx + 1, h0 + 1, 7, _c(pal.groups[&"straw"], 0), L_ACC)
					_put(cx + 1, h0 + 1, 8, _c(pal.groups[&"straw"], 1), L_ACC)
				&"flower":
					_put(cx - 4, h0 + 4, 4, _c(pal.groups[&"hibiscus"], 0), L_ACC)
					_put(cx - 4, h0 + 5, 4, _c(pal.groups[&"saffron"], 0), L_ACC)
				&"laurel":
					for x in range(cx - 3, cx + 4):
						if _at(x, h0 + 6, 6) != 0 and posmod(x, 2) == 0:
							_put(x, h0 + 6, 6, _c(pal.groups[&"moss_dye"], 0), L_ACC)


## A small held item for the right hand socket (VoxelRig.hold), or {}.
## Returns {volume, offset (voxels: mesh origin relative to weapon_r socket at outer-front of right fist)}.
func held_item() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var kind := StringName(String(look.acc(&"held", &"")))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd held_item:1452")
	if kind == &"":
		return {}
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd held_item:1454")
	var h := VoxelVolume.new()
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd held_item:1455")
	h.create(Vector3i(3, 5, 4))
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd held_item:1456")
	pal.apply_to(h)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd held_item:1457")
	var wood: Array = pal.groups[&"wood"]
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd held_item:1458")
	var is_hedge := StringName(String(look.recipe.get(&"culture", &""))) == &"hedgefolk"
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd held_item:1459")
	var off := Vector3(-2.5, -3.5, -0.5)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd held_item:1460")
	match kind:
		&"book", &"tablet":
			var g: Array = pal.groups[&"damask"] if kind == &"book" else (pal.groups[&"wax"] if pal.groups.has(&"wax") else pal.groups[&"plank"])
			for y in range(0, 4):
				for z in range(0, 3):
					h.set_voxel(1, y + 1, z, _c(g, 0 if z == 1 else 1))
			h.set_voxel(1, 2, 3, _c(pal.groups[&"linen"], 0))
			off = Vector3(-1.8, -2.8, 0.0)
		&"bowl":
			var g: Array = pal.groups[&"wood"]
			for x in range(0, 3):
				for z in range(0, 3):
					h.set_voxel(x, 1, z, _c(g, 1))
					if x != 1 or z != 1:
						h.set_voxel(x, 2, z, _c(g, 0))
			off = Vector3(-2.6, -2.5, 0.2)
		&"basket":
			var g: Array = pal.groups[&"straw"]
			for x in range(0, 3):
				for z in range(0, 3):
					for y in range(1, 3):
						h.set_voxel(x, y, z, _c(g, posmod(x + y + z, 3)))
			h.set_voxel(1, 3, 1, _c(g, 2))
			h.set_voxel(1, 4, 1, _c(g, 2))
			off = Vector3(-2.6, -3.6, 0.0)
		&"sickle":
			var blade: Array = _g(&"accent") if is_hedge else pal.groups[&"steel"]
			h.set_voxel(1, 1, 1, _c(wood, 0))
			h.set_voxel(1, 2, 1, _c(wood, 1))
			h.set_voxel(1, 2, 2, _c(blade, 1))
			h.set_voxel(1, 3, 2, _c(blade, 0))
			h.set_voxel(1, 4, 3, _c(blade, 1))
			h.set_voxel(1, 3, 3, _c(blade, 1))
			off = Vector3(-1.8, -2.5, 0.0)
	zzt = LoadTrace.zz(zzt, "villager_body_builder.gd held_item:1494")
	return {volume = h, offset = off}
