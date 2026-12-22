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
	look = npc_look
	pal = palette if is_instance_valid(palette) else VillagerPalette.shared()
	for i in RigParts.BONES.size():
		_bone_idx[RigParts.BONES[i]] = i + 1


# ------------------------------------------------------------------ geometry

func _dims() -> void:
	leg_h = int(look.dim(&"leg_h", 9))
	torso_h = int(look.dim(&"torso_h", 11))
	tw = int(look.dim(&"tw", 11))
	cx = (tw + 1) / 2
	ty = leg_h - 1
	tt = ty + torso_h - 1
	h0 = tt
	thigh = 3 if ty >= 7 else 2
	knee = ty - thigh
	var arm_rows := tt - 1 - (ty + 2) + 1
	hand_n = 3 if arm_rows >= 7 else 2
	var lower_n := maxi(1, (arm_rows - hand_n) / 2)
	wrist = ty + 2 + hand_n
	elbow = wrist + lower_n
	skin_shift = int(look.feature(&"skin_shift", 0))


## Joints in grid coordinates (RigParts conventions; the reference figure gives RigParts.VILLAGER_JOINTS
## shifted by (OX, 0, OZ)).
func joints() -> Dictionary:
	var o := Vector3(OX, 0, OZ)
	var rx := cx - 1.5
	var lx := cx + 2.5
	return {
		&"hips": Vector3(cx + 0.5, ty + 1, 3.5) + o, &"torso": Vector3(cx + 0.5, ty + 3, 3.5) + o, &"head": Vector3(cx + 0.5, tt, 3.5) + o,
		&"upper_arm_r": Vector3(1.0, tt - 0.25, 4.0) + o, &"lower_arm_r": Vector3(1.0, elbow, 4.0) + o, &"hand_r": Vector3(1.0, wrist, 4.0) + o,
		&"upper_arm_l": Vector3(tw + 1.0, tt - 0.25, 4.0) + o, &"lower_arm_l": Vector3(tw + 1.0, elbow, 4.0) + o, &"hand_l": Vector3(tw + 1.0, wrist, 4.0) + o,
		&"upper_leg_r": Vector3(rx, ty - 0.5, 3.5) + o, &"lower_leg_r": Vector3(rx, knee, 3.5) + o, &"foot_r": Vector3(rx, 2.0, 3.5) + o,
		&"upper_leg_l": Vector3(lx, ty - 0.5, 3.5) + o, &"lower_leg_l": Vector3(lx, knee, 3.5) + o, &"foot_l": Vector3(lx, 2.0, 3.5) + o,
	}


func root() -> Vector3:
	return Vector3(cx + 0.5 + OX, 0.0, 3.5 + OZ)


func eye_point() -> Vector3:
	return Vector3(cx + 0.5 + OX, h0 + 3.5, 7.0 + OZ)


# ------------------------------------------------------------------ build

func build() -> VoxelVolume:
	_dims()
	size = Vector3i(tw + 2 + 2 * OX, h0 + 8 + 6, OZ + 11)
	v.create(size)
	pal.apply_to(v)
	bones.resize(size.x * size.y * size.z)
	bones.fill(0)
	layers.resize(size.x * size.y * size.z)
	layers.fill(0)
	var garb: StringName = look.acc(&"garb", &"tunic")
	_legs(garb)
	_torso(garb)
	if garb != &"tunic":
		_skirt(garb)
	_over()
	_arms()
	_head()
	_headwear()
	_wounds()
	_items()
	return v


# ------------------------------------------------------------------ writing

func _g(role: StringName) -> Array:
	var g: StringName = look.slot(role)
	if not pal.groups.has(g):
		g = role if pal.groups.has(role) else &"tunic"
	return pal.groups[g]


func _has(role: StringName) -> bool:
	return look.slots.has(role) and str(look.slots[role]) != ""


func _skin(i: int) -> int:
	var g := _g(&"skin")
	return g[clampi(i + skin_shift, 0, g.size() - 1)]


## Figure-frame write. bone &"" = decided by position (_auto_bone).
func _put(x: int, y: int, z: int, id: int, layer := L_CLOTH, bone := &"") -> void:
	var gx := x + OX
	var gz := z + OZ
	if gx < 0 or y < 0 or gz < 0 or gx >= size.x or y >= size.y or gz >= size.z:
		oob += 1
		return
	v.set_voxel(gx, y, gz, id)
	var i := gx + size.x * (y + size.y * gz)
	bones[i] = _bone_idx[bone if bone != &"" else _auto_bone(x, y, z)]
	layers[i] = layer


func _at(x: int, y: int, z: int) -> int:
	var gx := x + OX
	var gz := z + OZ
	if gx < 0 or y < 0 or gz < 0 or gx >= size.x or y >= size.y or gz >= size.z:
		return 0
	return v.get_voxel(gx, y, gz)


func _clear(x: int, y: int, z: int) -> void:
	var gx := x + OX
	var gz := z + OZ
	if gx < 0 or y < 0 or gz < 0 or gx >= size.x or y >= size.y or gz >= size.z:
		return
	v.set_voxel(gx, y, gz, 0)
	var i := gx + size.x * (y + size.y * gz)
	bones[i] = 0
	layers[i] = 0


func _layer_at(x: int, y: int, z: int) -> int:
	var gx := x + OX
	var gz := z + OZ
	if gx < 0 or y < 0 or gz < 0 or gx >= size.x or y >= size.y or gz >= size.z:
		return 0
	return layers[gx + size.x * (y + size.y * gz)]


## The bone a figure-frame voxel belongs to by position (VillagerBuilder's part boxes, generalised).
func _auto_bone(x: int, y: int, z: int) -> StringName:
	if y >= tt:
		return &"head"
	if (x <= 1 or x >= tw) and y >= ty + 2 and y <= tt - 1 and z >= 2 and z <= 5:
		var s := "_r" if x <= 1 else "_l"
		if y < wrist:
			return StringName("hand" + s)
		if y < elbow:
			return StringName("lower_arm" + s)
		return StringName("upper_arm" + s)
	if y <= ty - 1:
		return _leg_bone(x, y)
	return &"hips" if y <= ty + 2 else &"torso"


func _leg_bone(x: int, y: int) -> StringName:
	var s := "_r" if x <= cx else "_l"
	if y <= 1:
		return StringName("foot" + s)
	if y < knee:
		return StringName("lower_leg" + s)
	return StringName("upper_leg" + s)


# Shade index inside a part's box (VillagerBuilder._shade): 0 = lit, rising toward shadow.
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
	if VoxelVolume.hash3(x * 3 + 1, y * 5 + 2, z * 7 + 3) > 0.9:
		s += 1
	return clampi(s, 0, levels - 1)


func _tone(role: StringName, x: int, y: int, z: int, b: AABB) -> int:
	var g := _g(role)
	var s := _shade(x, y, z, b, g.size())
	if role == &"skin":
		s = mini(s + skin_shift, g.size() - 1)
	return g[s]


static func _corner(x: int, y: int, z: int, b: AABB) -> bool:
	var ex := x == int(b.position.x) or x == int(b.end.x) - 1
	var ey := y == int(b.position.y) or y == int(b.end.y) - 1
	var ez := z == int(b.position.z) or z == int(b.end.z) - 1
	return ex and ey and ez


func _c(g: Array, i: int) -> int:
	return g[clampi(i, 0, g.size() - 1)]


# ------------------------------------------------------------------ body

func _legs(garb: StringName) -> void:
	var bare := not _has(&"boot")
	var boot := _g(&"boot") if not bare else []
	var trous := _g(&"trous")
	var bare_shin := garb in [&"kilt", &"wrap_skirt"] or (garb == &"dress" and not _has(&"trous"))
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
	var bare_chest := not _has(&"tunic")
	var role := &"skin" if bare_chest else &"tunic"
	var tunic := _g(role)
	var belt_on := _has(&"belt")
	var belt := _g(&"belt") if belt_on else tunic
	var b := AABB(Vector3(1, ty, 1), Vector3(tw, torso_h, 6))
	var smock: bool = str(look.acc(&"over", &"")) == "smock"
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
	if bare_chest and str(look.recipe.get("sex", &"m")) == "f":
		# a wrap band across the chest (canopy kin, wrap_skirt cultures)
		var w := _g(&"trous")
		for y in range(tt - 5, tt - 2):
			for z in range(1, 7):
				for x in range(1, tw + 1):
					if _at(x, y, z) != 0 and (z == 1 or z == 6 or x == 1 or x == tw):
						_put(x, y, z, _c(w, 1 if y == tt - 4 else 2))
	if look.dim(&"belly", false):
		for y in range(ty + 4, tt - 2):
			for x in range(cx - 2, cx + 3):
				if (y == ty + 4 or y == tt - 3) and (x == cx - 2 or x == cx + 2):
					continue
				_put(x, y, 7, _c(tunic, 0 if absi(x - cx) <= 1 else 1), L_SKIN if bare_chest else L_CLOTH, &"torso")
	if belt_on and look.acc(&"buckle", true):
		var buckle := _g(&"accent")
		_put(cx, ty + 1, 6, _c(buckle, 1), L_ACC)
		_put(cx, ty + 2, 6, _c(buckle, 0), L_ACC)
	if bare_chest:
		return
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
	var role := &"tunic" if garb in [&"dress", &"robe"] else &"skirt"
	if not _has(role):
		role = &"tunic"
	var g := _g(role)
	var hem: int
	match garb:
		&"robe":
			hem = 2
		&"dress":
			hem = maxi(2, knee - 2)
		_:
			hem = maxi(3, knee)
	# On short-legged children (thigh <= 2), knee-length hem avoids shin-skirt swinging into hips on walk.
	if thigh <= 2:
		hem = maxi(hem, knee)
	var kilt := garb == &"kilt"
	var trim := _g(&"trim") if _has(&"trim") else g
	# Match hips bottom hem band (y = ty, z = 1..6) smoothly to skirt perimeter so no waist ledge opens on stride.
	if garb in [&"robe", &"dress"]:
		for z in range(1, 7):
			for x in range(cx - 4, cx + 5):
				if (x == cx - 4 or x == cx + 4) and (z == 1 or z == 6):
					continue
				if _at(x, ty, z) == 0:
					var hs := 2 if (x == cx - 4 or x == cx + 4 or z == 1) else 1
					_put(x, ty, z, _c(g, hs), L_CLOTH, &"hips")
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
	var sleeve_role := &"tunic"
	var over: StringName = look.acc(&"over", &"")
	if over in [&"coat", &"tabard_coat"] and _has(&"over"):
		sleeve_role = &"over"
	var bare_arm := not _has(&"tunic") and sleeve_role == &"tunic"
	var tunic := _g(sleeve_role) if not bare_arm else _g(&"skin")
	var rolled: bool = str(look.acc(&"sleeves", &"long")) == "rolled"
	var cuff_y := mini(elbow, wrist + 2) if rolled else wrist        # rolled sleeve keeps upper arm clothed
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
	if look.acc(&"rings", false):
		var acc := _g(&"accent")
		_put(1, ty + 3, 5, _c(acc, 0), L_ACC)
		_put(tw, ty + 3, 5, _c(acc, 1), L_ACC)


# ------------------------------------------------------------------ overs

func _over() -> void:
	var over: StringName = look.acc(&"over", &"")
	var g := _g(&"over") if _has(&"over") else _g(&"linen")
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
	if _has(&"sash"):
		_sash(_g(&"sash"))


## Apron (VillagerBuilder._apron, generalised): a bib on the chest, a skirt in front of the legs (each
## column moves with the leg behind it), a darker hem; the leather apron has tool loops in `accent` metal.
func _apron(a: Array, tools: bool) -> void:
	for y in range(ty + 3, tt - 2):
		for x in range(cx - 2, cx + 3):
			var az := 7 if (look.dim(&"belly", false) and _at(x, y, 7) != 0) else 6
			_put(x, y, az, _c(a, 0) if x == cx else _c(a, 1), L_CLOTH, &"torso")
	var over_skirt := StringName(String(look.acc(&"garb", &"tunic"))) != &"tunic"
	var bottom := maxi(knee, ty - 3)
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
	if tools:
		var metal := _g(&"accent")
		var lz := 6 if (not over_skirt) else 7
		for x in [cx - 2, cx + 2]:
			if _at(x, ty - 1, lz - 1) != 0:
				_put(x, ty - 1, lz, _c(metal, 0), L_ACC, _leg_bone(x, ty - 1))


func _coat(g: Array) -> void:
	# Recolour the torso shell including belly (z = 7); keep y < tt so torso never encroaches on head bone.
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
	for y in range(tt - 4, tt):
		var lz := 7 if _at(cx - 1, y, 7) != 0 else 6
		var rz := 7 if _at(cx + 1, y, 7) != 0 else 6
		_put(cx - 1, y, lz, _c(g, 0))
		_put(cx + 1, y, rz, _c(g, 0))
	# coat skirts to mid-thigh: a shell round the upper legs
	var hem := maxi(knee, ty - 3)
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
	var bottom := ty + 2
	for y in range(bottom, tt):
		for x in range(2, tw):
			var id := _c(g, 1 if posmod(x, 3) != 0 else 2)
			if y == bottom:
				id = _c(g, 2)
			_put(x, y, 0, id, L_CLOTH, &"torso")
	if fur:
		var f := _g(&"fur")
		for x in range(2, tw):
			_put(x, tt - 1, 0, _c(f, posmod(x, 3)), L_CLOTH, &"torso")
			for z in range(1, 7):
				if _at(x, tt - 1, z) != 0 and (z <= 2 or x <= 3 or x >= tw - 2):
					_put(x, tt - 1, z, _c(f, (x + z) % 3), L_CLOTH, &"torso")
	var acc := _g(&"accent")
	_put(3, tt - 1, 6, _c(acc, 0), L_ACC, &"torso")


## Draped mantle: a band from the left shoulder across the chest to the right hip, and down the back (y < tt).
func _mantle(g: Array) -> void:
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
	for y in range(ty - 2, tt):
		for x in [cx - 2, cx + 2]:
			var bone := &"torso" if y > ty + 2 else (&"hips" if y >= ty else _leg_bone(x, y))
			var sz := 6
			if y < ty and StringName(String(look.acc(&"garb", &"tunic"))) == &"tunic":
				if _at(x, y, 5) == 0:
					continue
				sz = 5
			_put(x, y, sz, _c(g, 0 if y > ty else 1), L_CLOTH, bone)
	var acc := _g(&"accent")
	var fz := 5 if StringName(String(look.acc(&"garb", &"tunic"))) == &"tunic" else 6
	if _at(cx - 2, ty - 2, fz) != 0:
		_put(cx - 2, ty - 2, fz, _c(acc, 1), L_ACC, _leg_bone(cx - 2, ty - 2))
	if _at(cx + 2, ty - 2, fz) != 0:
		_put(cx + 2, ty - 2, fz, _c(acc, 1), L_ACC, _leg_bone(cx + 2, ty - 2))


## Tabard: front and back panels over the tunic in the over group, a centre stripe in `trim`.
## Below the belt, sits flush on thigh fronts (z = 5) so walking strides never float a block across the leg gap.
func _tabard(g: Array) -> void:
	var trim := _g(&"trim") if _has(&"trim") else _g(&"accent")
	var bottom := maxi(knee + 1, ty - 2)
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
	for y in range(ty + 1, tt):
		var t := float(y - ty - 1) / maxf(1.0, float(tt - ty - 2))
		var xc := roundi(lerpf(2.0, float(tw - 1), t))
		var bone := &"torso" if y > ty + 2 else &"hips"
		for x in range(xc - 1, xc + 2):
			if x >= 2 and x <= tw - 1 and _at(x, y, 6) != 0:
				_put(x, y, 6, _c(g, posmod(x + y, 3)), L_CLOTH, bone)
			if x >= 2 and x <= tw - 1:
				_put(x, y, 0, _c(g, posmod(x + y, 3)), L_CLOTH, bone)
	_put(tw - 2, tt - 2, 7, _c(_g(&"accent"), 0), L_ACC, &"torso")


func _collar(g: Array) -> void:
	# Stay strictly between the arms (x in 2..tw-1) and on y = tt - 1 so arms and head never clip the collar.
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
	_coat(g)
	for y in range(ty + 3, tt):
		var t := float(y - ty - 3) / maxf(1.0, float(tt - ty - 4))
		var x := roundi(lerpf(float(cx - 2), float(cx + 2), t))
		var fz := 7 if _at(x, y, 7) != 0 else 6
		_put(x, y, fz, _c(g, 3), L_CLOTH, &"torso")


func _sash(s: Array) -> void:
	for z in range(1, 7):
		for x in range(1, tw + 1):
			for y: int in [ty + 1, ty + 2]:
				if _at(x, y, z) != 0 and (z == 1 or z == 6 or x <= 2 or x >= tw - 1):
					_put(x, y, z, _c(s, 0 if y == ty + 2 else 1), L_CLOTH, &"hips")
	# the knot's tail hangs at the left hip front, with the left leg
	for y in range(ty - 2, ty + 1):
		_put(cx + 3, y, 6, _c(s, 1 if y < ty else 0), L_CLOTH, &"hips" if y >= ty else _leg_bone(cx + 3, y))


# ------------------------------------------------------------------ head

func _head() -> void:
	var b := AABB(Vector3(cx - 3, h0, 0), Vector3(7, 8, 7))
	var hair := _g(&"hair")
	var style: StringName = look.feature(&"hair_style", &"short")
	var hat: StringName = look.acc(&"hat", &"")
	var jaw: StringName = look.feature(&"jaw", &"narrow")
	var xl := cx - 3
	var xr := cx + 3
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
	_hair_extras(style, hair, xl, xr, hat)
	_face(hair, xl, xr)


func _is_hair(style: StringName, x: int, y: int, z: int, xl: int, xr: int) -> bool:
	var top := y >= h0 + 6
	var back := z <= 1 and y >= h0 + 2
	var sides := (x == xl or x == xr) and y >= h0 + 4 and z <= 4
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
	return top or back or sides


func _hair_extras(style: StringName, hair: Array, xl: int, xr: int, hat: StringName) -> void:
	var fringe := style in [&"short", &"long", &"tied", &"bun", &"braids", &"curls"]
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
	var back_covered: bool = hat in [&"hood", &"pointed_hood", &"exec_hood", &"kerchief", &"coif", &"wrap"] or look.acc(&"veil", false)
	var top_covered := hat != &"" and hat != &"circlet"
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
	var brow_kind: StringName = look.feature(&"brow", &"thin")
	var brow_set: StringName = look.feature(&"brow_set", &"level")
	var brow_id: int = _skin(2) if brow_kind == &"thin" else _c(_g(&"brow") if _has(&"brow") else hair, 1)
	var bx := [cx - 2, cx - 1, cx + 1, cx + 2]
	for x: int in bx:
		var y := h0 + 4
		if brow_set == &"furrow" and absi(x - cx) == 1:
			y = h0 + 4
		_put(x, y, 6, brow_id, L_HAIR if brow_kind != &"thin" else L_SKIN)
	if brow_kind == &"heavy":
		for x: int in bx:
			_put(x, h0 + 4, 7, brow_id, L_HAIR)
	if brow_set == &"furrow":
		_put(cx - 1, h0 + 5, 6, _skin(1), L_SKIN)
		_put(cx + 1, h0 + 5, 6, _skin(1), L_SKIN)
		_put(cx - 2, h0 + 5, 6, brow_id, L_HAIR)
		_put(cx + 2, h0 + 5, 6, brow_id, L_HAIR)
	# eyes (STYLE_RULES §9 N4: irises always inboard at cx +- 1, never wall-eyed!)
	var eye := _g(&"eye")
	var set_kind: StringName = look.feature(&"eyes", &"wide")
	var iris := _c(eye, 0)
	var white := _c(eye, 1)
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
	if look.feature(&"squint", false):
		for x: int in bx:
			_put(x, h0 + 4, 6, brow_id, L_HAIR if brow_kind != &"thin" else L_SKIN)
		_put(cx - 2, h0 + 3, 6, _skin(2), L_SKIN)
		_put(cx + 2, h0 + 3, 6, _skin(2), L_SKIN)
	_put(cx, h0 + 3, 6, _skin(1), L_SKIN)
	# nose (proud tip lit in skin[0]/skin[1] per N4, never dark wart at z = 8)
	var nose: StringName = look.feature(&"nose", &"button")
	var crooked := 1 if look.feature(&"crooked_nose", false) else 0
	_put(cx, h0 + 2, 6, _skin(2), L_SKIN)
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
	var beard: StringName = look.feature(&"beard", &"")
	var bg := _g(&"beard") if _has(&"beard") else hair
	var mouth: StringName = look.feature(&"mouth", &"neutral")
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
	var mouth_id := _skin(3)
	for x in range(cx - 1, cx + 2):
		_put(x, h0 + 1, 6, mouth_id, L_SKIN)
	if look.feature(&"lost_teeth", false):
		# Dark toothless gap in the mouth line (never a blinding white bucktooth).
		_put(cx + 1, h0 + 1, 6, _c(_g(&"dark"), 0), L_SKIN)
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
	if beard in [&"short", &"full", &"long"]:
		for z in range(2, 6):
			_put(xl, h0, z, _c(bg, 2), L_BEARD)
			_put(xr, h0, z, _c(bg, 2), L_BEARD)
	if beard in [&"full", &"long"]:
		for x in range(cx - 1, cx + 2):
			_put(x, h0, 7, _c(bg, 2), L_BEARD)
		_put(cx - 2, h0 + 2, 6, _c(bg, 1), L_BEARD)
		_put(cx + 2, h0 + 2, 6, _c(bg, 1), L_BEARD)
	if beard == &"long" and StringName(String(look.acc(&"hat", &""))) != &"exec_hood":
		# Proud wizard/dwarf beard stepping out to z = 8 below the chin (y = h0-2..h0-1) so head yaw/stoop never clips chest.
		for x in range(cx - 1, cx + 2):
			_put(x, h0, 8, _c(bg, 1), L_BEARD, &"head")
			_put(x, h0 - 1, 8, _c(bg, 1 + posmod(x, 2)), L_BEARD, &"head")
		_put(cx, h0 - 2, 8, _c(bg, 2), L_BEARD, &"head")
		if look.acc(&"beard_rings", false):
			_put(cx, h0 - 1, 8, _c(_g(&"accent"), 0), L_ACC, &"head")
	# chin
	match StringName(str(look.feature(&"chin", &"plain"))):
		&"cleft":
			if beard in [&"", &"stubble", &"moustache"]:
				_put(cx, h0, 6, _skin(3), L_SKIN)
		&"jut":
			if beard in [&"", &"stubble", &"moustache"]:
				_put(cx, h0, 7, _skin(1), L_SKIN)
	# cheeks: subtle freckles in skin ramp (saves a palette group & reads naturally), rosy, wrinkles
	if look.feature(&"freckles", false):
		for p in [Vector2i(cx - 2, h0 + 2), Vector2i(cx + 2, h0 + 2)]:
			if _layer_at(p.x, p.y, 6) == L_SKIN:
				_put(p.x, p.y, 6, _skin(2), L_SKIN)
	if look.feature(&"rosy", false):
		if _layer_at(cx - 2, h0 + 2, 6) == L_SKIN:
			_put(cx - 2, h0 + 2, 6, _c(_g(&"cheek"), 0), L_SKIN)
		if _layer_at(cx + 2, h0 + 2, 6) == L_SKIN:
			_put(cx + 2, h0 + 2, 6, _c(_g(&"cheek"), 0), L_SKIN)
	if look.feature(&"wrinkles", false):
		if _layer_at(cx - 2, h0 + 2, 6) == L_SKIN:
			_put(cx - 2, h0 + 2, 6, _skin(2), L_SKIN)
		if _layer_at(cx + 2, h0 + 2, 6) == L_SKIN:
			_put(cx + 2, h0 + 2, 6, _skin(2), L_SKIN)
		_put(xl, h0 + 3, 5, _skin(3), L_SKIN)
		_put(xr, h0 + 3, 5, _skin(3), L_SKIN)
	if int(look.acc(&"tattoo", 0)) > 1:
		_put(cx - 2, h0 + 2, 6, _c(_g(&"tattoo"), 0), L_SKIN)
		_put(cx + 2, h0 + 2, 6, _c(_g(&"tattoo"), 0), L_SKIN)
	# ears
	var ears: StringName = look.feature(&"ears", &"normal")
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
	var kind: StringName = look.acc(&"hat", &"")
	if kind == &"":
		return
	var g := _g(&"hat")
	var xl := cx - 3
	var xr := cx + 3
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
	var xl := cx - 3
	var xr := cx + 3
	var masked := StringName(String(look.acc(&"hat", &""))) == &"exec_hood"
	if look.feature(&"scar", false) and not masked:
		var red := _c(_g(&"cheek"), 1)
		if _layer_at(cx + 1, h0 + 4, 6) == L_SKIN:
			_put(cx + 1, h0 + 4, 6, red, L_ACC)
		if _layer_at(cx + 2, h0 + 2, 6) == L_SKIN:
			_put(cx + 2, h0 + 2, 6, red, L_ACC)
		if _layer_at(cx + 3, h0 + 3, 6) == L_SKIN:
			_put(cx + 3, h0 + 3, 6, red, L_ACC)
	if look.feature(&"brand", false) and not masked:
		if _layer_at(cx - 2, h0 + 2, 6) == L_SKIN:
			_put(cx - 2, h0 + 2, 6, _c(_g(&"tar"), 0), L_ACC)
	if look.feature(&"burn", false):
		for y in range(wrist, tt - 1):
			for z in range(2, 6):
				if posmod(y + z, 2) == 0 and _at(tw + 1, y, z) != 0:
					_put(tw + 1, y, z, _skin(3), L_SKIN)
		if not masked and _layer_at(cx + 2, h0 + 1, 6) == L_SKIN:
			_put(cx + 2, h0 + 1, 6, _skin(3), L_SKIN)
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
	if look.feature(&"chest_scar", false):
		var red := _c(pal.groups[&"cheek"], 1)
		for p: Vector2i in [Vector2i(cx, tt - 1), Vector2i(cx - 1, tt - 2), Vector2i(cx + 1, tt - 3)]:
			if _layer_at(p.x, p.y, 6) == L_SKIN:
				_put(p.x, p.y, 6, red, L_ACC)
	if look.feature(&"torn_ear", false) and not masked:
		# Only notch exposed skin ear voxels — never punch an open hole through hoods/kerchiefs/coifs.
		if _layer_at(xr + 1, h0 + 3, 4) == L_SKIN:
			_clear(xr + 1, h0 + 3, 4)
	if look.feature(&"bandage", false):
		var ln := _g(&"linen")
		for z in range(0, 7):
			for x in range(xl, xr + 1):
				if (x == xl or x == xr or z == 0 or z == 6) and _at(x, h0 + 5, z) != 0 and StringName(String(look.acc(&"hat", &""))) == &"":
					_put(x, h0 + 5, z, _c(ln, posmod(x + z, 2)), L_ACC)
	if look.feature(&"lost_fingers", false):
		_clear(0, ty + 2, 4)
		_clear(1, ty + 2, 4)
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
	if look.feature(&"frostbite", false):
		for z in range(2, 6):
			for x: int in [0, 1, tw, tw + 1]:
				if _at(x, ty + 2, z) != 0:
					_put(x, ty + 2, z, _c(_g(&"tar"), 0), L_SKIN)
	if look.acc(&"soot", false):
		var soot := _c(pal.groups[&"tar"], 0)
		for z in range(2, 6):
			for x: int in [0, 1, tw, tw + 1]:
				if _layer_at(x, ty + 3, z) == L_SKIN and posmod(x + z, 2) == 0:
					_put(x, ty + 3, z, soot, L_SKIN)
		# Put cheek smudge only on unclaimed skin (never overwrites brand/scar or exec mask).
		if not masked and _layer_at(cx - 2, h0 + 2, 6) == L_SKIN:
			_put(cx - 2, h0 + 2, 6, _skin(3), L_SKIN)
	if look.feature(&"sling", false):
		var ln := _g(&"linen")
		# a band from the left shoulder across the chest to the right hip, where the arm rests in it
		for y in range(ty + 3, tt):
			var t := float(y - ty - 3) / maxf(1.0, float(tt - ty - 4))
			var x := roundi(lerpf(2.0, float(tw - 1), t))
			_put(x, y, 7 if look.dim(&"belly", false) and y < tt - 2 else 6, _c(ln, 0), L_ACC, &"torso")
	var patches := int(look.acc(&"patches", 0))
	if patches > 0:
		var rag := _g(&"rag")
		var spots := [Vector3i(cx - 3, ty + 5, 6), Vector3i(cx + 1, knee + 1, 5), Vector3i(tw, ty + 7, 5), Vector3i(cx + 2, ty + 3, 0)]
		for i in mini(patches, spots.size()):
			var s: Vector3i = spots[i]
			if _at(s.x, s.y, s.z) != 0 and _layer_at(s.x, s.y, s.z) == L_CLOTH:
				_put(s.x, s.y, s.z, _c(rag, i % 2), L_CLOTH)


# ------------------------------------------------------------------ items

func _bone_at(x: int, y: int, z: int) -> StringName:
	var gx := x + OX
	var gz := z + OZ
	if gx < 0 or y < 0 or gz < 0 or gx >= size.x or y >= size.y or gz >= size.z:
		return &""
	var bi := bones[gx + size.x * (y + size.y * gz)]
	return RigParts.BONES[bi - 1] if (bi > 0 and bi <= RigParts.BONES.size()) else &""


func _front_z(x: int, y: int) -> int:
	if _at(x, y, 7) != 0 and _bone_at(x, y, 7) == &"torso":
		return 8
	if _at(x, y, 6) != 0 and _bone_at(x, y, 6) == &"torso":
		return 7
	return 6


## Write a back-item voxel on `torso` at `bz`, adding a flush backing strap voxel at z = 0 if `bz == -1`
## sits behind empty air over the torso back so diagonal items never float or detach on `torso`.
func _put_back(x: int, y: int, bz: int, id: int, strap_id: int) -> void:
	_put(x, y, bz, id, L_ACC, &"torso")
	if bz == -1 and y >= ty + 3 and y < tt and x >= 2 and x <= tw - 1 and _at(x, y, 0) == 0 and _at(x, y, 1) != 0:
		_put(x, y, 0, strap_id, L_ACC, &"torso")


func _items() -> void:
	var acc := _g(&"accent")
	var wood: Array = pal.groups[&"wood"]
	var metal := acc
	var is_hedge := StringName(String(look.recipe.get(&"culture", &""))) == &"hedgefolk"
	var blade: Array = acc if (is_hedge or StringName(String(look.slot(&"accent"))) in [&"iron", &"steel"]) else pal.groups[&"steel"]
	var strap: Array = _g(&"belt") if _has(&"belt") else (_g(&"boot") if _has(&"boot") else pal.groups[&"leather"])
	var masked := StringName(String(look.acc(&"hat", &""))) == &"exec_hood"
	# Back plane flush behind the torso (z = 0) or behind a back over-garment (z = -1).
	var has_back_layer: bool = StringName(String(look.acc(&"over", &""))) in [&"cloak", &"fur_cloak", &"mantle", &"plaid", &"tabard"]
	var bz := -1 if has_back_layer else 0
	var back_kind := StringName(String(look.acc(&"back", &"")))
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
	var kind := StringName(String(look.acc(&"held", &"")))
	if kind == &"":
		return {}
	var h := VoxelVolume.new()
	h.create(Vector3i(3, 5, 4))
	pal.apply_to(h)
	var wood: Array = pal.groups[&"wood"]
	var is_hedge := StringName(String(look.recipe.get(&"culture", &""))) == &"hedgefolk"
	var off := Vector3(-2.5, -3.5, -0.5)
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
	return {volume = h, offset = off}
