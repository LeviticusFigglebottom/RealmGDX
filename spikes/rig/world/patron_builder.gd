class_name PatronBuilder
extends CharacterKit
## An inn patron built from a recipe, Barony-proportioned like the innkeeper (big head, stout
## body). The recipe says how they sit or stand, what they wear, their hair, beard and hat, and
## what is in their hands; VoxelNpc animates the action. Faces +z. Body, head and hands are parts.
##
## Recipe keys (all optional): pose (&"sit", &"stand"), girth (1.0; 1.2 stout, 0.85 thin), shirt,
## trim, legs (palette groups), skin (0 fair .. 1 darker), hair (group), hair_style (&"short",
## &"long", &"bald", &"tied"), beard (&"", &"stubble", &"full", &"long"), hat (&"", &"hood",
## &"cap", &"brim"), hat_group, held (&"mug", &"dice", &"lute", &"none"), action, pipe (bool),
## eyes (&"open", &"shut"), head_rest (Vector3), phase.

const BODY_SIZE := Vector3i(24, 24, 26)
const HEAD_SIZE := Vector3i(24, 24, 24)
const HANDS_SIZE := Vector3i(18, 14, 14)
const PIVOT := Vector3(12.0, 1.0, 9.5)
const HANDS_PIVOT := Vector3(9.0, 4.0, 6.0)
const PIPE := Vector3(16.5, 7.0, 19.5)

var r: Dictionary
var body: VoxelVolume
var head: VoxelVolume
var hands: VoxelVolume
var _neck := Vector3(12.0, 20.0, 8.8)
var _hands_at := Vector3(12.0, 14.5, 18.5)
var _g := 1.0


## `recipe_or_look`: a recipe Dictionary (as the inn seats them) or an NpcLook wrapping one.
func _init(recipe_or_look: Variant) -> void:
	var l: NpcLook = recipe_or_look if recipe_or_look is NpcLook else NpcLook.from_patron_recipe(recipe_or_look)
	super(VoxelPalette.new(l.kit if l.kit != &"" else &"people"), l)
	r = look.recipe
	_g = r.get("girth", 1.0)


func build() -> void:
	body = new_volume(BODY_SIZE)
	head = new_volume(HEAD_SIZE)
	hands = new_volume(HANDS_SIZE)
	if r.get("pose", &"sit") == &"stand":
		_standing()
	else:
		_seated()
	_torso()
	_head()
	_hands()


func parts() -> Dictionary:
	var p := {body = body, body_size = BODY_SIZE, neck = _neck, head = head, head_size = HEAD_SIZE, pivot = PIVOT,
			hands = hands, hands_size = HANDS_SIZE, hands_pivot = HANDS_PIVOT, hands_at = _hands_at,
			action = r.get("action", &"drink"), head_rest = r.get("head_rest", Vector3.ZERO)}
	if r.has("phase"):
		p.phase = r.phase
	if r.get("pipe", false):
		p.smoke = PIPE
	return p


func _skin() -> int:
	return int(r.get("skin", 0))


# ---------- body ----------

## Sitting on a bench or stool (seat top 9 voxels up): thighs forward, shins down, boots flat.
func _seated() -> void:
	var legs: StringName = r.get("legs", &"trous")
	for side: int in [-1, 1]:
		var x := 12.0 + side * 3.4 * _g
		_limb(body, Vector3(x, 10.8, 7.5), Vector3(x, 10.6, 15.8), 2.7 * _g, 2.5, legs)
		_limb(body, Vector3(x, 10.2, 16.2), Vector3(x, 2.6, 17.0), 2.2, 1.9, legs)
		_ell(body, Vector3(x, 1.6, 18.4), Vector3(2.2, 1.7, 3.1), &"boot")
		_px(body, int(x), 3, 17, &"boot", 0)                  # boot cuff
	_ell(body, Vector3(12, 11.6, 8.0), Vector3(6.6 * _g, 2.8, 4.8), legs)
	_neck = Vector3(12.0, 20.0, 8.8)
	_hands_at = Vector3(12.0, 14.5, 18.5)


## Standing, weight on the bar or a rail: legs straight, forearms forward and up.
func _standing() -> void:
	var legs: StringName = r.get("legs", &"trous")
	for side: int in [-1, 1]:
		var x := 12.0 + side * 3.2 * _g
		_limb(body, Vector3(x, 9.5, 9.0), Vector3(x, 2.4, 9.6), 2.5 * _g, 2.2, legs)
		_ell(body, Vector3(x, 1.5, 10.8), Vector3(2.2, 1.6, 3.0), &"boot")
	_ell(body, Vector3(12, 10.2, 9.0), Vector3(6.4 * _g, 2.6, 4.6), legs)
	_neck = Vector3(12.0, 19.2, 9.0)
	_hands_at = Vector3(12.0, 17.0, 16.5)


## The torso in its shirt, a belt with a brass buckle, a linen collar, arms reaching to the hands.
func _torso() -> void:
	var shirt: StringName = r.get("shirt", &"tunic")
	var trim: StringName = r.get("trim", &"belt")
	var cy := _neck.y - 4.4
	var cz := _neck.z
	_ell(body, Vector3(12, cy, cz), Vector3(7.0 * _g, 5.4, 5.2 * _g), shirt, func(x: int, y: int, z: int, n: Vector3) -> bool:
		return true)
	if _g > 1.05:
		_ell(body, Vector3(12, cy - 2.0, cz + 2.5), Vector3(5.6 * _g, 3.6, 3.6 * _g), shirt)   # a belly
	# Folds: every few voxels down the front a darker crease.
	for y in range(int(cy - 5.0), int(cy + 5.0)):
		for z in range(0, BODY_SIZE.z):
			for x in range(0, BODY_SIZE.x):
				if not _is(body, x, y, z, shirt):
					continue
				var outer := body.get_voxel(x, y, z + 1) == 0 or body.get_voxel(x - 1, y, z) == 0 or body.get_voxel(x + 1, y, z) == 0
				if not outer:
					continue
				var belt_y := int(cy - 3.6)
				if y == belt_y or y == belt_y + 1:
					_px(body, x, y, z, trim, 0 if y == belt_y + 1 else 1)
				elif posmod(x * 3 + y, 7) == 0 and VoxelVolume.hash3(x, y, z) < 0.6:
					_px(body, x, y, z, shirt, 2)
	var bz := cz + 5.2 * _g + (2.5 if _g > 1.05 else 0.0)
	for z in range(int(bz) + 2, int(bz) - 6, -1):
		if body.get_voxel(12, int(cy - 3.6), z) != 0:
			_px(body, 12, int(cy - 3.6), z, &"brass", 2)
			_px(body, 12, int(cy - 2.6), z, &"brass", 1)
			break
	# Linen collar showing at the neck.
	for z in range(int(cz) - 4, int(cz) + 5):
		for x in range(7, 18):
			var y := int(_neck.y) - 1
			if body.get_voxel(x, y, z) != 0 and (body.get_voxel(x, y + 1, z) == 0):
				if Vector2(x + 0.5 - 12.0, z + 0.5 - cz).length() < 3.6:
					_px(body, x, y, z, &"linen", 1)
	# Arms: shoulder to elbow out at the sides, forearm in to the hands.
	for side: int in [-1, 1]:
		var sh := Vector3(12.0 + side * 6.4 * _g, _neck.y - 1.8, cz)
		var el := Vector3(12.0 + side * 7.4 * _g, _hands_at.y - 0.8, cz + 3.8)
		var wr := Vector3(12.0 + side * 4.2, _hands_at.y, _hands_at.z - 1.2)
		_limb(body, sh, el, 2.2, 2.0, shirt)
		_limb(body, el, wr, 2.0, 1.7, shirt)
		_ell(body, wr + Vector3(0, 0, -0.4), Vector3(1.9, 1.8, 1.0), &"linen")   # cuff


# ---------- head ----------

func _head() -> void:
	var v := head
	var s := _skin()
	var hair: StringName = r.get("hair", &"hair")
	var shut: bool = r.get("eyes", &"open") == &"shut"
	_ell(v, Vector3(12, 7.0, 10.0), Vector3(5.3 * minf(_g, 1.1), 5.6, 5.0), &"skin", func(x: int, y: int, z: int, n: Vector3) -> bool:
		return true)
	_ell(v, Vector3(12, 3.4, 11.8), Vector3(3.9 * minf(_g, 1.12), 2.2, 2.8), &"skin")
	if s > 0:
		for y in HEAD_SIZE.y:
			for z in HEAD_SIZE.z:
				for x in HEAD_SIZE.x:
					if _is(v, x, y, z, &"skin"):
						var id := v.get_voxel(x, y, z)
						var g: Array = pal.groups[_r(&"skin")]
						_px(v, x, y, z, &"skin", mini(g.find(id) + 1, 3))
	# Ears.
	for side: int in [-1, 1]:
		_ell(v, Vector3(12 + side * 5.6, 7.0, 9.5), Vector3(0.9, 1.6, 1.2), &"skin")
	# Eyes, brows, nose, mouth.
	for side: int in [-1, 1]:
		var ex := 12 + side * 2
		if shut:
			_px(v, ex, 7, 15, &"dark", 0)
			_px(v, ex - side, 7, 15, &"dark", 0)
			_px(v, ex, 8, 15, &"skin", mini(1 + s, 3))
		else:
			_px(v, ex, 7, 15, &"eye", 0)
			_px(v, ex, 8, 15, &"eye", 0)
			_px(v, ex - side, 8, 15, &"eye", 1)
			_px(v, ex, 6, 15, &"skin", mini(2 + s, 3))
		for k in 3:
			_px(v, ex - 1 + k, 10, 15, hair, 2)
	_px(v, 12, 6, 16, &"nose", 0)
	_px(v, 12, 5, 16, &"nose", 1)
	_px(v, 11, 5, 16, &"nose", 1)
	_px(v, 13, 5, 16, &"nose", 1)
	for x in range(10, 15):
		_px(v, x, 3, 15, &"dark", 0)
	_hair(v, hair)
	_beard(v, hair)
	_hat(v)
	if r.get("pipe", false):
		for k in 4:
			_px(v, 13 + k, 3 - (1 if k > 1 else 0), 16 + k, &"dplank", 1)   # the stem, drooping
		for y in range(3, 7):
			for z in range(18, 21):
				for x in range(15, 18):
					if Vector2(x - 16, z - 19).length() < 1.5:
						_px(v, x, y, z, &"dplank", 2 if y < 6 else 0)
		_px(v, 16, 6, 19, &"dark", 0)


func _hair(v: VoxelVolume, hair: StringName) -> void:
	var style: StringName = r.get("hair_style", &"short")
	if style == &"bald":
		# A fringe round the back and sides, the crown bare.
		_ell(v, Vector3(12, 7.5, 9.2), Vector3(5.8, 3.2, 5.4), hair, func(x: int, y: int, z: int, n: Vector3) -> bool:
			return n.z < 0.1 and y < 10 and y > 4)
		return
	_ell(v, Vector3(12, 9.6, 9.0), Vector3(5.9, 4.4, 5.6), hair, func(x: int, y: int, z: int, n: Vector3) -> bool:
		return n.z < 0.3 or y > 11)
	# Strands: a little texture in the hair.
	for y in HEAD_SIZE.y:
		for z in HEAD_SIZE.z:
			for x in HEAD_SIZE.x:
				if _is(v, x, y, z, hair) and posmod(x + y * 2, 5) == 0:
					_px(v, x, y, z, hair, 2)
	if style == &"long":
		for z in range(3, 9):
			for y in range(1, 9):
				for side: int in [-1, 1]:
					var x := 12 + side * 6
					if VoxelVolume.hash3(x, y, z) < 0.9 and y > 2 + (8 - z) / 2:
						_px(v, x if side > 0 else x - 1, y, z, hair, 1 + (y % 2))
		_ell(v, Vector3(12, 4.5, 5.0), Vector3(5.2, 4.0, 1.8), hair)
	elif style == &"tied":
		_limb(v, Vector3(12, 8.5, 3.6), Vector3(12, 3.0, 2.4), 1.6, 1.0, hair)
		_px(v, 12, 8, 3, &"leather", 1)


func _beard(v: VoxelVolume, hair: StringName) -> void:
	var b: StringName = r.get("beard", &"")
	if b == &"":
		return
	var group := hair
	if b == &"stubble":
		for y in range(1, 7):
			for z in range(10, 17):
				for x in range(6, 19):
					if _is(v, x, y, z, &"skin") and v.get_voxel(x, y, z + 1) == 0 and VoxelVolume.hash3(x, y, z) < 0.45:
						_px(v, x, y, z, group, 3 if (pal.groups[_r(group)] as Array).size() > 3 else 2)
		return
	var long := b == &"long"
	_ell(v, Vector3(12, 3.0, 12.6), Vector3(4.6, 3.4 + (1.0 if long else 0.0), 3.0), group, func(x: int, y: int, z: int, n: Vector3) -> bool:
		return n.z > -0.2)
	if long:
		_ell(v, Vector3(12, 0.8, 13.6), Vector3(3.2, 2.4, 2.2), group)
	for x in range(10, 15):
		_px(v, x, 5, 16, group, 1)                           # moustache
	_px(v, 9, 4, 16, group, 1)
	_px(v, 15, 4, 16, group, 1)
	for x in range(11, 14):
		_px(v, x, 3, 16, &"dark", 0)                         # the mouth in it
	for y in range(0, 6):
		for z in range(10, 18):
			for x in range(6, 19):
				if _is(v, x, y, z, group) and posmod(x + z, 3) == 0 and y < 4:
					_px(v, x, y, z, group, 2)


func _hat(v: VoxelVolume) -> void:
	var hat: StringName = r.get("hat", &"")
	var g: StringName = r.get("hat_group", &"hat")
	match hat:
		&"hood":
			for y in range(2, 18):
				for z in range(1, 19):
					for x in range(3, 22):
						var n := Vector3((x + 0.5 - 12) / 7.0, (y + 0.5 - 8.8) / 7.0, (z + 0.5 - 9.4) / 6.6)
						var d := n.length()
						if d > 1.0 or d < 0.82:
							continue
						if n.z > 0.35 and y < 12:
							continue                       # the face opening
						_px(v, x, y, z, g, _shade(n, g))
			_limb(v, Vector3(12, 14.5, 4.0), Vector3(12, 12.0, 0.6), 1.6, 0.8, g)   # the point hanging back
		&"cap":
			_ell(v, Vector3(12, 12.0, 9.0), Vector3(6.2, 3.4, 5.9), g, func(x: int, y: int, z: int, n: Vector3) -> bool:
				return y >= 12)
			for x in range(8, 17):
				for z in range(14, 17):
					_px(v, x, 12, z, g, 2)               # the peak
			_px(v, 12, 15, 9, g, 0)
		&"brim":
			for z in range(0, HEAD_SIZE.z):
				for x in range(0, HEAD_SIZE.x):
					var d := Vector2(x + 0.5 - 12, (z + 0.5 - 9.5) * 1.1).length()
					if d < 9.0:
						_px(v, x, 12, z, g, 1 if d < 8.0 else 2)
					if d < 5.0:
						for y in range(13, 18):
							_px(v, x, y, z, g, 0 if y == 17 else (3 if y == 13 else 1))
			if r.get("feather", false):
				for k in 7:
					_px(v, 7 - k / 3, 14 + k, 8 - k / 2, &"linen", 0 if k > 3 else 1)


# ---------- hands ----------

func _hands() -> void:
	var v := hands
	var s := _skin()
	var held: StringName = r.get("held", &"mug")
	var fist := func(c: Vector3) -> void:
		_ell(v, c, Vector3(1.7, 1.6, 1.9), &"skin")
		if s > 0:
			for y in HANDS_SIZE.y:
				for z in HANDS_SIZE.z:
					for x in HANDS_SIZE.x:
						if _is(v, x, y, z, &"skin"):
							_px(v, x, y, z, &"skin", mini((pal.groups[_r(&"skin")] as Array).find(v.get_voxel(x, y, z)) + 1, 3))
	match held:
		&"mug":
			fist.call(Vector3(5.0, 4.0, 6.0))
			for y in range(2, 10):
				for z in range(4, 10):
					for x in range(10, 16):
						var rr := Vector2(x + 0.5 - 13.0, z + 0.5 - 7.0).length()
						if rr > 2.7:
							continue
						if rr < 1.5 and y > 2:
							if y == 9:
								_px(v, x, y, z, &"ale", 2)        # froth
							continue
						var hoop := y == 3 or y == 8
						_px(v, x, y, z, &"brass" if hoop else &"dplank", 1 if hoop else (2 + (x + z) % 2))
			for y in range(4, 8):
				_px(v, 9, y, 7, &"dplank", 1)                  # handle
			fist.call(Vector3(9.4, 5.5, 7.0))
		&"dice":
			fist.call(Vector3(5.0, 4.0, 6.0))
			for y in range(3, 9):
				for z in range(5, 10):
					for x in range(10, 15):
						var rr := Vector2(x + 0.5 - 12.5, z + 0.5 - 7.5).length()
						if rr <= 2.4 and not (rr < 1.3 and y > 3):
							_px(v, x, y, z, &"leather", 1 + (y % 2))
			fist.call(Vector3(12.5, 4.0, 8.5))
			_px(v, 6, 2, 9, &"bone", 2)                        # a die on the table
			_px(v, 7, 2, 10, &"bone", 2)
		&"lute":
			# The lute held across the body: a round back, a sound-hole, the neck up to the left.
			_ell(v, Vector3(9.0, 4.5, 8.0), Vector3(4.2, 3.6, 1.8), &"dplank", func(x: int, y: int, z: int, n: Vector3) -> bool:
				return true)
			for y in range(4, 6):
				for x in range(8, 11):
					_px(v, x, y, 10, &"dark", 0)
			_limb(v, Vector3(4.5, 6.0, 8.5), Vector3(0.8, 11.0, 8.5), 0.9, 0.8, &"dplank")
			_px(v, 0, 12, 8, &"dplank", 3)
			_px(v, 1, 12, 9, &"brass", 2)
			for k in range(0, 6):
				_px(v, 8 - k, 4 + k, 10, &"linen", 0)            # strings catching the light
			fist.call(Vector3(2.0, 9.5, 9.5))                  # fretting hand on the neck
			fist.call(Vector3(11.5, 3.5, 10.0))                # strumming hand
		_:
			# Empty hands resting together (arms folded on the table for a sleeper).
			fist.call(Vector3(6.0, 3.5, 6.0))
			fist.call(Vector3(12.0, 3.5, 6.0))
