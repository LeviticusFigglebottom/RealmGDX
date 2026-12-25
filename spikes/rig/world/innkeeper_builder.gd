class_name InnkeeperBuilder
extends CharacterKit
## The innkeeper of the Sunken Flagon: a broad, rosy, freckled woman with thick ginger braids pinned up
## in a crown under a kerchief, sleeves rolled to the elbow over strong forearms, a laced bodice, a
## stained apron with a rag tucked in the waistband, a ladle on her belt. Her hands are a separate part
## so she can polish a tankard with a cloth. Faces +z.

## Reference proportions (NpcLook.from_reference_innkeeper() carries the live values).
const BODY_SIZE := Vector3i(24, 18, 20)
const HEAD_SIZE := Vector3i(22, 18, 20)
const HANDS_SIZE := Vector3i(14, 12, 10)
const NECK := Vector3(12.0, 17.0, 9.0)
const PIVOT := Vector3(11.0, 1.0, 9.0)
const HANDS_PIVOT := Vector3(7.0, 4.0, 5.0)
const HANDS_AT := Vector3(12.0, 14.0, 17.0)

var body: VoxelVolume
var head: VoxelVolume
var hands: VoxelVolume


func _reference_look() -> NpcLook:
	return NpcLook.from_reference_innkeeper()


func build() -> void:
	body = new_volume(look.dim(&"body_size", BODY_SIZE))
	head = new_volume(look.dim(&"head_size", HEAD_SIZE))
	hands = new_volume(look.dim(&"hands_size", HANDS_SIZE))
	_body()
	_head()
	_hands()


func parts() -> Dictionary:
	return {body = body, body_size = look.dim(&"body_size", BODY_SIZE), neck = look.dim(&"neck", NECK), head = head,
			head_size = look.dim(&"head_size", HEAD_SIZE), pivot = look.dim(&"pivot", PIVOT), hands = hands,
			hands_size = look.dim(&"hands_size", HANDS_SIZE), hands_pivot = look.dim(&"hands_pivot", HANDS_PIVOT),
			hands_at = look.dim(&"hands_at", HANDS_AT), action = look.recipe.get("action", &"wipe")}


func _body() -> void:
	var v := body
	# Long skirt flaring to the floor, boot toes peeking out.
	for y in range(0, 9):
		var r := 7.6 - y * 0.18
		for z in range(0, 20):
			for x in range(0, 24):
				var n := Vector3((x + 0.5 - 12) / r, 0.0, (z + 0.5 - 9) / (r * 0.85))
				if Vector2(n.x, n.z).length() > 1.0:
					continue
				var fold := posmod(int(atan2(n.z, n.x) * 4.0), 2)
				_px(v, x, y, z, &"skirt", clampi(_shade(n, &"skirt") + fold, 0, 3))
	for x0: int in [8, 14]:
		for z in range(14, 17):
			for x in range(x0, x0 + 3):
				_px(v, x, 0, z, &"boot", 1)
	# Broad body: bodice over a linen blouse.
	_ell(v, Vector3(12, 12, 9), Vector3(8.0, 5.8, 6.2), &"bodice")
	for y in range(6, 18):
		for z in range(1, 18):
			for x in range(2, 23):
				if v.get_voxel(x, y, z) == 0:
					continue
				var n := Vector3((x + 0.5 - 12) / 8.0, (y + 0.5 - 12) / 5.8, (z + 0.5 - 9) / 6.2)
				if y >= 15:
					_px(v, x, y, z, &"blouse", _shade(n, &"blouse"))          # blouse at the shoulders
				elif n.z > 0.5 and absf(n.x) < 0.2 and y >= 11:
					_px(v, x, y, z, &"blouse", 1)                              # blouse in the laced front
				elif n.z > 0.5 and absf(n.x) < 0.3 and y >= 11 and posmod(y, 2) == 0 and look.acc(&"lacing", true):
					_px(v, x, y, z, &"rope", 0)                                # lacing
	# Apron from the waist down, rag tucked in, a ladle on the belt.
	for y in range(1, 11):
		for z in range(10, 20):
			for x in range(5, 20):
				if v.get_voxel(x, y, z) == 0 or v.get_voxel(x, y, z + 1) != 0:
					continue
				if absi(x - 12) > 6:
					continue
				var stain := VoxelVolume.hash3(x, y, 3) < 0.12
				_px(v, x, y, z, &"apron", 3 if stain else (1 if absi(x - 12) < 5 else 2))
	for y in range(9, 11):
		for z in range(1, 19):
			for x in range(3, 22):
				var id := v.get_voxel(x, y, z)
				if id != 0 and (v.get_voxel(x, y, z + 1) == 0 or v.get_voxel(x - 1, y, z) == 0 or v.get_voxel(x + 1, y, z) == 0 or v.get_voxel(x, y, z - 1) == 0):
					_px(v, x, y, z, &"belt", 0 if y == 10 else 1)
	if look.acc(&"rag"):
		for k in range(4, 10):
			_px(v, 18, k, 15, &"canvas", 1 if k % 2 else 0)
			_px(v, 19, k, 14, &"canvas", 2)
	if look.acc(&"ladle"):
		for k in range(3, 10):
			_px(v, 4, k, 10, &"iron", 0)
		_ell(v, Vector3(4.5, 3.0, 10.5), Vector3(1.4, 1.2, 1.4), &"iron")
	# Arms: shoulders, sleeves rolled to the elbow, bare forearms coming forward to the hands.
	for side: int in [-1, 1]:
		var sh := Vector3(12 + side * 7.8, 15.0, 9.0)
		var el := Vector3(12 + side * 8.6, 11.5, 12.0)
		var wr := Vector3(12 + side * 3.2, 14.0, 16.5)
		_limb(v, sh, el, 2.6, 2.2, &"blouse")
		_ell(v, el + Vector3(0, 0.3, 0), Vector3(2.5, 1.4, 2.5), &"blouse")     # rolled cuff
		_limb(v, el + Vector3(-side * 0.4, 0.4, 0.8), wr, 1.9, 1.6, &"skin")
		for k in 3:   # freckles on the forearm
			var p := el.lerp(wr, 0.3 + k * 0.2)
			_px(v, int(p.x + side * 1.4), int(p.y + 1.5), int(p.z), &"skin", 2)


func _head() -> void:
	var v := head
	# Round face, full cheeks, double chin.
	_ell(v, Vector3(11, 6.5, 9.5), Vector3(5.4, 5.6, 5.0), &"skin")
	_ell(v, Vector3(11, 2.4, 11.5), Vector3(3.6, 1.8, 2.6), &"skin")
	for side: int in [-1, 1]:
		_ell(v, Vector3(11 + side * 3.4, 4.8, 13.6), Vector3(1.6, 1.2, 0.8), &"nose")
	# Freckles across the nose and cheeks.
	for d: Vector2i in ([Vector2i(-4, 6), Vector2i(-3, 5), Vector2i(-2, 6), Vector2i(2, 6), Vector2i(3, 5), Vector2i(4, 6), Vector2i(-1, 7), Vector2i(1, 7)] if look.feature(&"freckles", true) else []):
		for z in range(16, 9, -1):
			if v.get_voxel(11 + d.x, d.y, z) != 0:
				_px(v, 11 + d.x, d.y, z, &"freckle", 1)
				break
	# Eyes: dark with a bright catch-light, smile creases under; brows ginger.
	for side: int in [-1, 1]:
		var ex := 11 + side * 2
		_px(v, ex, 7, 14, &"eye", 0)
		_px(v, ex, 8, 14, &"eye", 0)
		_px(v, ex - side, 8, 14, &"eye", 1)
		_px(v, ex, 6, 14, &"skin", 2)
		for k in 3:
			_px(v, ex - 1 + k, 10, 14, &"brow", 1)
	# Nose, a wide smile (look.face.smile; without it a straight, shut mouth).
	_px(v, 11, 6, 15, &"nose", 0)
	_px(v, 11, 5, 15, &"nose", 1)
	_px(v, 10, 5, 15, &"nose", 1)
	_px(v, 12, 5, 15, &"nose", 1)
	if look.feature(&"smile", true):
		for x in range(8, 15):
			_px(v, x, 3 + (1 if x == 8 or x == 14 else 0), 14, &"dark", 0)
		for x in range(9, 14):
			_px(v, x, 2, 14, &"nose", 1)
	else:
		for x in range(9, 14):
			_px(v, x, 3, 14, &"dark", 0)
	# Ears with brass hoops.
	for side: int in [-1, 1]:
		_ell(v, Vector3(11 + side * 5.6, 6.5, 9.0), Vector3(0.9, 1.6, 1.2), &"skin")
		if look.acc(&"earrings"):
			_px(v, 11 + side * 6, 4, 9, &"earring", 1)
			_px(v, 11 + side * 6, 3, 9, &"earring", 2)
	# Ginger hair swept back, braids looped up and pinned round the head like a crown.
	_ell(v, Vector3(11, 9.5, 8.0), Vector3(6.0, 4.6, 5.6), &"hair", func(x: int, y: int, z: int, n: Vector3) -> bool:
		return n.z < 0.35 or y > 11)
	for k in 64:
		var a := k * TAU / 64.0
		var c := Vector3(11 + cos(a) * 6.2, 11.0 + sin(a * 2.0) * 0.4, 8.5 + sin(a) * 5.8)
		var lock := k % 4
		_ell(v, c, Vector3(1.3, 1.3, 1.3), &"hair", func(x: int, y: int, z: int, n: Vector3) -> bool:
			return true)
		if lock == 0:
			_px(v, int(c.x), int(c.y + 1.0), int(c.z), &"hair", 3)      # the plait's twist
	# A green kerchief knotted on top, its ends sticking up like ears.
	if not look.acc(&"kerchief"):
		return
	for y in range(12, 16):
		for z in range(3, 15):
			for x in range(4, 19):
				var n := Vector3((x + 0.5 - 11) / 5.4, (y + 0.5 - 11.5) / 4.4, (z + 0.5 - 8.5) / 5.2)
				if n.length() <= 1.0 and n.length() > 0.55:
					var spot := posmod(x + z + y, 4) == 0
					_px(v, x, y, z, &"kerchief", 0 if spot else _shade(n, &"kerchief"))
	for k in 3:
		_px(v, 9 - k, 15 + k, 5 - k / 2, &"kerchief", 1)
		_px(v, 13 + k, 15 + k, 5 - k / 2, &"kerchief", 1)
	_px(v, 11, 15, 4, &"kerchief", 2)


## Big hands polishing a tankard with a rag.
func _hands() -> void:
	var v := hands
	# What she polishes (look.accessories.held): &"tankard" (the reference) or &"none" (just the rag).
	if look.acc(&"held", &"tankard") == &"tankard":
		_tankard(v)
	_hands_and_rag(v)


## The tankard, held upright between the hands.
func _tankard(v: VoxelVolume) -> void:
	for y in range(1, 9):
		for z in range(3, 8):
			for x in range(5, 10):
				var r := Vector2(x + 0.5 - 7.5, z + 0.5 - 5.5).length()
				if r > 2.6:
					continue
				var inside := r < 1.4 and y > 1
				if inside:
					if y == 8:
						_px(v, x, y, z, &"ale", 2)
					continue
				var hoop := y == 2 or y == 7
				_px(v, x, y, z, &"iron" if hoop else &"dplank", 0 if hoop else (1 if x < 7 else 2))
	_px(v, 10, 4, 5, &"dplank", 1)
	_px(v, 10, 5, 5, &"dplank", 1)
	_px(v, 10, 6, 5, &"dplank", 1)


func _hands_and_rag(v: VoxelVolume) -> void:
	# Left hand cradles the base; right hand rubs the side with a rag that hangs down.
	_ell(v, Vector3(7.5, 1.0, 5.5), Vector3(3.0, 1.2, 2.4), &"skin")
	_ell(v, Vector3(3.2, 5.0, 6.0), Vector3(1.8, 2.4, 2.0), &"skin")
	_px(v, 4, 6, 8, &"skin", 1)
	for y in range(2, 8):
		for z in range(4, 9):
			_px(v, 4 + (1 if y > 4 else 0), y, z, &"canvas", 0 if y > 5 else 1)
	for y in range(0, 3):
		_px(v, 3, y, 6, &"canvas", 2)
		_px(v, 3, y, 7, &"canvas", 1)
