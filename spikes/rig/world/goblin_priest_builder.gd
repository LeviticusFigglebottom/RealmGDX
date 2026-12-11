class_name GoblinPriestBuilder
extends CharacterKit
## The goblin priest of the Sunken Chapel: a small, hunched goblin who has moved into the dead chapel,
## lights its candles, sleeps in the crypt and reads sermons to the empty pews. Green, warty, all ears
## and nose; yellow eyes; one fang over the lip. He wears a moth-eaten red cassock hitched with rope,
## a linen stole with gold ends, and a bishop's mitre far too big for him, slipping over one ear. His
## long-fingered hands rest on the lectern in front of him. Faces +z.

const BODY_SIZE := Vector3i(24, 18, 24)
const HEAD_SIZE := Vector3i(32, 30, 24)
const NECK := Vector3(12.0, 16.0, 11.0)
const PIVOT := Vector3(16.0, 2.0, 11.0)

var body: VoxelVolume
var head: VoxelVolume


func _reference_look() -> NpcLook:
	return NpcLook.from_reference_priest()


func build() -> void:
	body = new_volume(look.dim(&"body_size", BODY_SIZE))
	head = new_volume(look.dim(&"head_size", HEAD_SIZE))
	_body()
	_head()


func parts() -> Dictionary:
	return {body = body, body_size = look.dim(&"body_size", BODY_SIZE), neck = look.dim(&"neck", NECK), head = head,
			head_size = look.dim(&"head_size", HEAD_SIZE), pivot = look.dim(&"pivot", PIVOT)}


func _body() -> void:
	var v := body
	# Long-toed bare feet poking out from under the hem.
	for x0: int in [8, 14]:
		for z in range(11, 18):
			for x in range(x0, x0 + 3):
				if z < 16 or x == x0 + 1:
					_px(v, x, 0, z, &"skin", 2 if z > 14 else 1)
		_px(v, x0 + 1, 1, 15, &"skin", 3)
	# The cassock: a bell from a narrow chest to a wide, ragged hem; he stoops forward.
	for y in range(1, 15):
		var t := (y - 1) / 13.0
		var rad := lerpf(6.6, 4.6, t)
		var lean := t * 2.0
		for z in range(0, BODY_SIZE.z):
			for x in range(0, BODY_SIZE.x):
				var n := Vector3((x + 0.5 - 12.0) / rad, 0.0, (z + 0.5 - (11.0 + lean)) / (rad * 0.85))
				if n.length() > 1.0:
					continue
				if y == 1 and VoxelVolume.hash3(x, 1, z) < 0.35:
					continue                                   # moth-eaten hem
				var s := _shade(n + Vector3(0, 0.3, 0), &"robe")
				if VoxelVolume.hash3(x, y, z) < 0.06:
					s = 3
				_px(v, x, y, z, &"robe", s)
	for x in range(5, 20):                     # rope belt, knotted at the side, ends hanging
		for z in range(4, 20):
			if _is(v, x, 8, z, &"robe") and (v.get_voxel(x + 1, 8, z) == 0 or v.get_voxel(x - 1, 8, z) == 0 or v.get_voxel(x, 8, z + 1) == 0 or v.get_voxel(x, 8, z - 1) == 0):
				_px(v, x, 8, z, &"rope", 0)
	for y in range(4, 8):
		_px(v, 7, y, 15, &"rope", 1)
	# The stole: two linen strips down the front, gold-fringed at the ends.
	for side: int in ([-1, 1] if look.acc(&"stole", true) else []):
		var sx := 12 + side * 2
		for y in range(3, 15):
			var z := _front(v, sx, y)
			if z < 0:
				continue
			_px(v, sx, y, z + 1, &"stole", 0 if side < 0 else 1)
			_px(v, sx + side, y, z + 1, &"stole", 1)
			if y < 5:
				_px(v, sx, y, z + 1, &"trim", 1)
				_px(v, sx + side, y, z + 1, &"trim", 2)
	# Narrow hunched shoulders; arms reaching forward, hands resting on the lectern's edge.
	_ell(v, Vector3(12, 14.5, 12.5), Vector3(5.6, 2.4, 4.0), &"robe")
	for side: int in [-1, 1]:
		var sh := Vector3(12 + side * 5.2, 13.5, 12.5)
		var el := Vector3(12 + side * 5.8, 10.5, 17.0)
		var wr := Vector3(12 + side * 4.0, 10.5, 21.0)
		_limb(v, sh, el, 1.8, 1.6, &"robe")
		_limb(v, el, wr, 1.6, 1.8, &"robe")                 # wide sleeves
		for f in 4:                                           # long knobbly fingers curled over
			var fx := int(wr.x) - 1 + f * side * 0 + (f - 1) * (1 if side > 0 else -1) / 2
			for k in 3:
				_px(v, fx + (f % 2) * side, 10 - (1 if k == 2 else 0), 22 + k, &"skin", 1 if k < 2 else 2)
		_px(v, int(wr.x), 10, 21, &"skin", 2)
		_px(v, int(wr.x) - side, 11, 22, &"skin", 1)       # a thumb
	# A thin green neck.
	_limb(v, Vector3(12, 14, 12), Vector3(12, 17.5, 12.5), 1.5, 1.3, &"skin")


## The front-most voxel of the robe at (x, y), or -1.
func _front(v: VoxelVolume, x: int, y: int) -> int:
	for z in range(BODY_SIZE.z - 1, -1, -1):
		if v.get_voxel(x, y, z) != 0:
			return z
	return -1


func _head() -> void:
	var v := head
	var c := Vector3(16, 8.5, 11.5)
	# A lumpy, wedge-shaped head: broad cheeks, a low brow, the jaw jutting.
	_ell(v, c, Vector3(5.6, 5.4, 5.4), &"skin")
	_ell(v, Vector3(16, 5.2, 13.5), Vector3(4.6, 2.8, 3.6), &"skin")
	for i in 9:                                   # warts
		var p := Vector3i(int(VoxelVolume.hash3(i, 1, 2) * 10.0) + 11, int(VoxelVolume.hash3(i, 2, 2) * 8.0) + 5, 16)
		for z in range(HEAD_SIZE.z - 1, 0, -1):
			if v.get_voxel(p.x, p.y, z) != 0:
				_px(v, p.x, p.y, z, &"skin", 3)
				break
	# Ears: long and leaf-shaped, sweeping out and back, dark inside, the left one notched.
	for side: int in [-1, 1]:
		_limb(v, Vector3(16 + side * 4.5, 9.5, 11.0), Vector3(16 + side * 14.0, 13.5, 8.0), 2.3, 0.6, &"skin")
		for t in range(2, 10):
			var x := 16 + side * (4 + t)
			var y := 9 + int(t * 0.45)
			var z := 12 - int(t * 0.35)
			if v.get_voxel(x, y, z) != 0:
				_px(v, x, y, z, &"skin", 3)
		if side < 0:
			v.set_voxel(16 - 11, 12, 9, 0)
			v.set_voxel(16 - 11, 13, 9, 0)
	# Yellow eyes under a heavy brow, pupils slitted.
	for side: int in [-1, 1]:
		var ex := 16 + side * 2
		_px(v, ex + side, 9, 16, &"eye", 0)                # yellow iris, slit pupil on the inner side
		_px(v, ex + side, 10, 16, &"eye", 1)
		_px(v, ex, 9, 16, &"dark", 0)
		_px(v, ex, 10, 16, &"dark", 0)
		_px(v, ex + side * 2, 9, 16, &"skin", 3)            # the outer corner sunk in shadow
		for dx in range(-1, 3):
			_px(v, ex + dx * side, 11, 17, &"skin", 3)       # brow ridge
		_px(v, ex + side, 8, 16, &"skin", 2)                # a heavy lower lid
	# The nose: long, hooked, drooping over the lip.
	for i in 6:
		_px(v, 16, 9 - i / 2, 17 + i, &"skin", 1 if i < 4 else 2)
		_px(v, 15, 9 - i / 2, 17 + i, &"skin", 2)
	_px(v, 16, 5, 22, &"skin", 2)
	_px(v, 15, 6, 17, &"dark", 0)                              # nostril
	# A wide mouth turned down, one fang over the lip.
	for x in range(13, 20):
		_px(v, x, 4 + (1 if x == 13 or x == 19 else 0), 17, &"dark", 0)
	if look.acc(&"fang", true):
		_px(v, 14, 5, 17, &"bone", 1)                          # the fang over his lip
	# Wisps of white hair escaping at the back of the neck.
	for i in 10:
		var x := 11 + int(VoxelVolume.hash3(i, 3, 1) * 10.0)
		_px(v, x, 5 + int(VoxelVolume.hash3(i, 4, 1) * 4.0), 6, &"beard", 0)
	# The mitre: tall, two-peaked, too big; it has slid down over his right ear and tilts.
	if not look.acc(&"mitre", true):
		return
	for y in range(13, 29):
		var t := (y - 13) / 16.0
		var half := lerpf(4.8, 1.0, t * t)
		var dep := lerpf(4.6, 1.8, t)
		var tilt := t * 1.8
		for z in range(0, HEAD_SIZE.z):
			for x in range(0, HEAD_SIZE.x):
				var dx := x + 0.5 - (15.0 + tilt)
				var dz := z + 0.5 - 11.0
				if absf(dx) > half or absf(dz) > dep:
					continue
				if y > 22 and absf(dz) < 0.9:
					continue                                   # the cleft between the two peaks
				var band := y <= 14 or (absf(dx) < 1.0 and y < 26)
				var g := &"trim" if band else &"mitre"
				var n := Vector3(dx / maxf(half, 1.0), 0.2, dz / maxf(dep, 1.0))
				_px(v, x, y, z, g, 1 if band else mini(_shade(n, &"mitre"), 1))
	for y in range(6, 13):                                     # lappets hanging behind
		_px(v, 13, y, 6, &"robe", 2)
		_px(v, 19, y, 6, &"robe", 2)
		if y < 8:
			_px(v, 13, y, 6, &"trim", 1)
			_px(v, 19, y, 6, &"trim", 1)
