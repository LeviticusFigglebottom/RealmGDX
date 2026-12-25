class_name PrisonerBuilder
extends CharacterKit
## The prisoner in the last cell: a gaunt, hunched man who has been down here a long time. Bare dirty
## feet, a torn rag tunic (ribs show through a rip), thin arms raised to grip the bars, iron shackles
## on both wrists with a length of chain between them. Long matted grey hair, a scraggly beard, a
## hollow-cheeked face with sunken eyes that still catch the light, and an old scar. Faces +z; his
## hands close on bars about 9 voxels in front of him.

const BODY_SIZE := Vector3i(22, 19, 22)
const HEAD_SIZE := Vector3i(20, 22, 20)
const NECK := Vector3(11.0, 17.0, 10.0)
const PIVOT := Vector3(10.0, 2.0, 9.0)

var body: VoxelVolume
var head: VoxelVolume


func _reference_look() -> NpcLook:
	return NpcLook.from_reference_prisoner()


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
	# Bare feet, toes forward.
	for x0: int in [7, 12]:
		for z in range(8, 14):
			for x in range(x0, x0 + 3):
				_px(v, x, 0, z, &"skin", 2 if z < 12 else 1)
		_px(v, x0 + 1, 1, 9, &"skin", 2)
	# Thin legs in ragged trousers, cut off unevenly at the shin.
	for side: int in [-1, 1]:
		_limb(v, Vector3(11 + side * 2.6, 1.5, 10.0), Vector3(11 + side * 2.2, 8.5, 10.0), 1.4, 1.7, &"rags")
		for k in range(1, 4):
			_px(v, int(11 + side * 2.6), k, 10, &"skin", 2)
	# Hunched, narrow torso in a torn tunic; the hem frays into tatters.
	_ell(v, Vector3(11, 12.0, 10.5), Vector3(5.6, 5.6, 4.2), &"rags")
	for x in range(5, 18):
		for z in range(6, 16):
			if VoxelVolume.hash3(x, 6, z) < 0.45 and v.get_voxel(x, 7, z) != 0:
				for k in range(5, 7):
					_px(v, x, k, z, &"rags", 2)     # tatters hanging below the hem
	for y in range(8, 16):
		for z in range(6, 16):
			for x in range(4, 19):
				if not _is(v, x, y, z, &"rags"):
					continue
				var n := Vector3((x + 0.5 - 11) / 5.6, (y + 0.5 - 12.0) / 5.6, (z + 0.5 - 10.5) / 4.2)
				var rip := n.z > 0.55 and x >= 12 and x <= 15 and y >= 10 and y <= 13
				if rip:
					_px(v, x, y, z, &"skin", 2 if posmod(y, 2) == 0 else 1)   # ribs through the tear
				elif VoxelVolume.hash3(x, y, z) < 0.12:
					_px(v, x, y, z, &"rags", 3)                             # grime
	# A rope belt.
	for x in range(5, 18):
		for z in range(6, 16):
			if _is(v, x, 9, z, &"rags") and (v.get_voxel(x, 9, z + 1) == 0 or v.get_voxel(x - 1, 9, z) == 0 or v.get_voxel(x + 1, 9, z) == 0):
				_px(v, x, 9, z, &"rope", 1)
	# Arms raised forward to the bars, thin and bony; shackles on the wrists, chain sagging between.
	for side: int in [-1, 1]:
		var sh := Vector3(11 + side * 5.6, 15.0, 10.0)
		var el := Vector3(11 + side * 6.8, 13.0, 14.5)
		var wr := Vector3(11 + side * 4.2, 16.5, 18.5)
		_limb(v, sh, el, 1.7, 1.3, &"rags")
		_limb(v, el, wr, 1.2, 1.0, &"skin")
		if look.acc(&"shackles", true):
			_ell(v, wr + Vector3(0, 0, 0.3), Vector3(1.6, 1.3, 1.0), &"iron")         # shackle
		_ell(v, wr + Vector3(0, 0.6, 2.0), Vector3(1.3, 1.6, 1.1), &"skin")           # fist round a bar
		_px(v, int(wr.x), int(wr.y + 2.0), int(wr.z + 2.0), &"skin", 1)
	for k in (range(0, 9) if look.acc(&"chain", true) else []):
		var t := float(k) / 8.0
		_px(v, int(lerpf(7.0, 15.0, t)), int(15.5 - sin(t * PI) * 3.0), 18, &"iron", k % 2)


func _head() -> void:
	var v := head
	# Long gaunt face: hollow cheeks (darker), heavy brow ridge, jutting cheekbones.
	_ell(v, Vector3(10, 7.5, 9.5), Vector3(4.6, 6.2, 4.6), &"skin")
	for side: int in [-1, 1]:
		for y in range(4, 7):
			for z in range(11, 15):
				if v.get_voxel(10 + side * 4, y, z) != 0:
					_px(v, 10 + side * 4, y, z, &"skin", 3)      # hollows
		_px(v, 10 + side * 4, 8, 13, &"skin", 0)               # cheekbone catching the light
	# Sunken eyes: dark sockets with a bright glint deep in them.
	for side: int in [-1, 1]:
		var ex := 10 + side * 2
		_px(v, ex, 9, 14, &"dark", 0)
		_px(v, ex - side, 9, 14, &"dark", 0)
		_px(v, ex, 10, 14, &"skin", 3)
		_px(v, ex, 9, 14, &"eye", 1)                           # the glint
		for k in 3:
			_px(v, ex - 1 + k, 11, 14, &"hair", 3)            # heavy grey brows
	# A long thin nose, a mouth set hard.
	for y in range(6, 10):
		_px(v, 10, y, 15, &"nose", 1 if y < 8 else 0)
	_px(v, 10, 6, 16, &"nose", 2)
	for x in range(8, 13):
		_px(v, x, 4, 14, &"dark", 0)
	# An old scar across the left brow and cheek.
	for k in 5:
		_px(v, 12 + k / 2, 11 - k, 14 - (1 if k > 2 else 0), &"nose", 0)
	# Scraggly beard, thin and uneven, longer at the chin.
	for y in range(0, 6):
		for z in range(9, 16):
			for x in range(5, 16):
				var cx := absf(x + 0.5 - 10.0)
				var reach := 4.6 - (5 - y) * 0.25
				if cx > reach or v.get_voxel(x, y, z) != 0 and y > 4:
					continue
				var front := z >= 12 - (5 - y) / 3
				if front and VoxelVolume.hash3(x, y, z) < 0.78:
					_px(v, x, y, z, &"hair", 2 + int(VoxelVolume.hash3(z, x, y) * 1.99))
	# Long matted grey hair: over the crown, falling past the ears to the shoulders in clumps.
	_ell(v, Vector3(10, 10.5, 8.5), Vector3(5.4, 4.6, 5.4), &"hair", func(x: int, y: int, z: int, n: Vector3) -> bool:
		return n.z < 0.3 or n.y > 0.55)
	for x in range(4, 17):
		for z in range(3, 13):
			var side := absf(x + 0.5 - 10.0) > 3.6
			var back := z < 7
			if not (side or back):
				continue
			var length := 8 + int(VoxelVolume.hash3(x, 9, z) * 6.0)
			for y in range(maxi(0, 10 - length), 11):
				if v.get_voxel(x, y, z) == 0 and Vector2(x + 0.5 - 10.0, (z + 0.5 - 8.5) * 1.1).length() < 6.4:
					_px(v, x, y, z, &"hair", 2 if posmod(x + z, 3) else 3)
