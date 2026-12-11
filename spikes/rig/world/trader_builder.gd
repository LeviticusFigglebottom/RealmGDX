class_name TraderBuilder
extends CharacterKit
## The dungeon shopkeeper: a stout old hoarder. Two voxel models so the head can turn on the body: the
## body (curled boots, barrel belly in a green coat, a pocketed leather apron with a scroll and a spoon
## poking out, key ring, red scarf, arms reaching forward to lean on the counter) and the head (big
## combed white beard forked into braids, bushy brows, bulbous nose, brass spectacles, long pointed
## ears, a tall floppy patched hat, a pipe with a glowing ember). Faces +z.

const BODY_SIZE := Vector3i(22, 18, 20)
const HEAD_SIZE := Vector3i(22, 34, 21)
const NECK := Vector3(11.0, 15.0, 8.5)        # where the head sits on the body (body voxels)
const PIVOT := Vector3(11.0, 9.0, 9.0)        # the head's turning point (head voxels)
const PIPE := Vector3(16.5, 16.0, 19.5)       # top of the pipe bowl (head voxels), smoke rises here

var body: VoxelVolume
var head: VoxelVolume


func _reference_look() -> NpcLook:
	return NpcLook.from_reference_trader()


func build() -> void:
	body = new_volume(look.dim(&"body_size", BODY_SIZE))
	head = new_volume(look.dim(&"head_size", HEAD_SIZE))
	_body()
	_head()


func parts() -> Dictionary:
	var p := {body = body, body_size = look.dim(&"body_size", BODY_SIZE), neck = look.dim(&"neck", NECK), head = head,
			head_size = look.dim(&"head_size", HEAD_SIZE), pivot = look.dim(&"pivot", PIVOT)}
	if look.acc(&"pipe"):
		p.smoke = look.dim(&"pipe_at", PIPE)
	return p


# ---------- body ----------

func _body() -> void:
	var v := body
	# Boots with curled toes.
	for x0: int in [5, 12]:
		for y in 3:
			for z in range(5, 13):
				for x in range(x0, x0 + 5):
					_px(v, x, y, z, &"boot", 2 if y == 0 else (0 if z > 10 and y == 2 else 1))
		_px(v, x0 + 2, 3, 12, &"boot", 1)
		_px(v, x0 + 2, 4, 13, &"boot", 0)
		_px(v, x0 + 2, 3, 13, &"boot", 1)
	# Short stout legs.
	for x0: int in [6, 12]:
		for y in range(3, 6):
			for z in range(6, 11):
				for x in range(x0, x0 + 4):
					_px(v, x, y, z, &"trous", 1 if x == x0 + 3 or z == 6 else 0)
	# Barrel belly in the coat; the apron covers the front, with a belt round the sides.
	_ell(v, Vector3(11, 10, 8.5), Vector3(7.5, 6.2, 6.5), &"coat")
	for y in range(4, 17):
		for z in range(2, 16):
			for x in range(3, 20):
				var id := v.get_voxel(x, y, z)
				if id == 0:
					continue
				var n := Vector3((x + 0.5 - 11) / 7.5, (y + 0.5 - 10) / 6.2, (z + 0.5 - 8.5) / 6.5)
				if n.z > 0.45 and y >= 4 and y <= 13 and absf(n.x) < 0.75:
					var s := _shade(n, &"apron")
					var pocket := y >= 6 and y <= 7 and (absi(x - 7) <= 1 or absi(x - 15) <= 1) and n.z > 0.7
					_px(v, x, y, z, &"apron", 3 if pocket else s)
				elif y == 10 or y == 9:
					_px(v, x, y, z, &"belt", 0 if n.dot(LIGHT) > 0 else 1)
	# Things in the apron pockets: a rolled scroll and a spoon.
	if look.acc(&"scroll"):
		for k in range(8, 11):
			_px(v, 7, k, 15, &"canvas", 0)
		_px(v, 7, 11, 15, &"rope", 0)
		for k in range(8, 11):
			_px(v, 15, k, 15, &"iron", 1)
		_px(v, 15, 11, 15, &"iron", 0)
		_px(v, 16, 11, 15, &"iron", 0)
	# Key ring on the hip.
	if look.acc(&"keys"):
		for d: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
			_px(v, 2, 9 + d.x, 9 + d.y, &"brass", 1)
		for k in range(6, 9):
			_px(v, 2, k, 9, &"iron", 1)
			_px(v, 2, k - 1, 10, &"brass", 2)
	# Scarf round the neck, one end hanging down the front.
	for y in range(14, 17):
		for z in range(3, 15):
			for x in range(5, 18):
				var r := Vector2(x + 0.5 - 11, z + 0.5 - 8.5).length()
				if r <= 5.0 and r >= 2.0 - (y - 14):
					_px(v, x, y, z, &"scarf", 1 if y < 16 else 2)
	for k in range(9, 14):
		_px(v, 8, k, 15, &"scarf", 1 if k % 2 == 0 else 2)
		_px(v, 9, k, 15, &"scarf", 1)
	_px(v, 8, 8, 15, &"canvas", 1)
	# Arms: shoulder, elbow out to the side, forearm forward, hands resting on the counter.
	for side: int in [-1, 1]:
		var sh := Vector3(11 + side * 7.0, 13.5, 8.5)
		var el := Vector3(11 + side * 8.2, 10.0, 11.5)
		var wr := Vector3(11 + side * 5.0, 11.0, 16.0)
		_limb(v, sh, el, 2.3, 1.9, &"coat")
		_limb(v, el, wr, 1.9, 1.6, &"coat")
		_ell(v, wr + Vector3(0, 0, 0.6), Vector3(1.7, 1.4, 1.2), &"coat")         # cuff
		_ell(v, wr + Vector3(0, -0.3, 2.2), Vector3(1.8, 1.3, 1.8), &"skin")       # hand
		_px(v, int(wr.x - side * 1.0), int(wr.y), int(wr.z + 3.0), &"skin", 1)     # thumb


# ---------- head ----------

func _head() -> void:
	var v := head
	# Face and cheeks.
	_ell(v, Vector3(11, 15, 9.5), Vector3(5.6, 5.6, 5.0), &"skin")
	for x: int in [7, 15]:
		_px(v, x, 13, 14, &"nose", 1)
		_px(v, x, 14, 14, &"nose", 0)
	# Long pointed ears, sticking out and up.
	for side: int in [-1, 1]:
		for t in 6:
			var cx := 11 + side * (5.5 + t)
			var cy := 15 + int(t * 0.8)
			for dy in range(0, 3 - t / 2):
				_px(v, int(cx), cy + dy, 9 - t / 3, &"skin", 0 if dy > 0 else 1)
			_px(v, int(cx), cy, 10 - t / 3, &"nose", 2 if t < 4 else 1)
	# Eyes and brass spectacles (round rims, a bridge, arms back to the ears, a glint on one lens).
	for ex: int in [8, 14]:
		_px(v, ex, 16, 14, &"eye", 0)
		_px(v, ex, 17, 14, &"skin", 2)
		if look.acc(&"spectacles"):
			for d: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]:
				_px(v, ex + d.x, 16 + d.y, 15, &"spectacles", 1 if d.y < 1 else 2)
	if look.acc(&"spectacles"):
		_px(v, 11, 16, 15, &"spectacles", 1)
		_px(v, 12, 16, 15, &"spectacles", 1)
		_px(v, 10, 16, 15, &"spectacles", 1)
		_px(v, 9, 17, 15, &"lens", 0)
		for z in range(11, 15):
			_px(v, 6, 16, z, &"spectacles", 2)
			_px(v, 16, 16, z, &"spectacles", 2)
	# Big bulbous nose.
	_ell(v, Vector3(11, 13.6, 15.2), Vector3(2.3, 2.4, 2.2), &"nose")
	# Bushy brows.
	for side: int in [-1, 1]:
		for t in 5:
			var x := 11 + side * (1 + t)
			var y := 18 + (1 if t > 2 else 0)
			_px(v, x, y, 14, &"brow", 0)
			_px(v, x, y, 15, &"brow", 1)
	# The beard: full, from the cheeks down over the chest, narrowing to a point.
	_ell(v, Vector3(11, 8.5, 11.5), Vector3(6.8, 8.0, 4.5), &"beard", func(x: int, y: int, z: int, n: Vector3) -> bool:
		var taper := 1.0 - clampf((10.0 - y) / 9.0, 0.0, 1.0) * 0.55
		return y <= 13 and z >= 8 and absf(x + 0.5 - 11.0) <= 6.8 * taper)
	for y in range(9, 14):
		for z in range(8, 12):
			for side: int in [-1, 1]:
				_px(v, 11 + side * 6, y, z, &"beard", 2)      # sideburns
	# Comb the beard into strands (light and dark locks), fork the bottom into two braids with
	# brass beads.
	for y in range(0, 13):
		for z in range(8, 17):
			for x in range(3, 20):
				if not _is(v, x, y, z, &"beard"):
					continue
				var lock := posmod(x + int(sin(y * 0.6) * 1.5), 3)
				if lock == 0:
					_px(v, x, y, z, &"beard", 2 if y < 6 else 1)
	for y in range(-1, 4):
		for z in range(8, 17):
			for x in range(3, 20):
				if absi(x - 11) < 2 and y < 3:
					v.set_voxel(x, y, z, 0)                    # split between the braids
	for side: int in [-1, 1]:
		var bx := 11 + side * 3
		for y in range(-2, 2):
			for dz in range(12, 15):
				for dx in range(-1, 2):
					_px(v, bx + dx, maxi(y, 0), dz, &"beard", 1 if dx == side else 0)
		for dz in range(12, 15):
			for dx in range(-1, 2):
				_px(v, bx + dx, 2, dz, &"brass", 1)
	# Moustache over the mouth, drooping at the ends.
	for x in range(6, 17):
		var droop := 1 if absi(x - 11) > 3 else 0
		_px(v, x, 12 - droop, 16, &"beard", 0)
		_px(v, x, 12 - droop, 15, &"beard", 1)
	_px(v, 5, 10, 15, &"beard", 1)
	_px(v, 17, 10, 15, &"beard", 1)
	# The hat: a floppy brim, a tall crown that leans back and flops over at the tip.
	for z in range(1, 19):
		for x in range(2, 21):
			var r := Vector2(x + 0.5 - 11, z + 0.5 - 9.5).length()
			if r <= 7.6:
				var y := 20 - (1 if r > 6.0 and z < 6 else 0)
				_px(v, x, y, z, &"hat", 1 if z > 9 else 2)
				if r > 6.6:
					_px(v, x, y + 1, z, &"hat", 0 if z > 9 else 1)
	for y in range(21, 32):
		var t := float(y - 21)
		var c := Vector2(11.0 + t * t * 0.035, 9.5 - t * 0.28)
		var rad := 5.6 - t * 0.42
		for z in range(0, 21):
			for x in range(0, 22):
				var d := Vector2(x + 0.5 - c.x, z + 0.5 - c.y)
				if d.length() <= rad:
					var n := Vector3(d.x, 0.4, d.y)
					var s := _shade(n, &"hat")
					if y <= 22:
						s = 3                                            # band
					_px(v, x, y, z, &"hat", s)
	for t in 5:
		_px(v, 16 + t, 31 - t / 2, 6, &"hat", 1 if t < 4 else 0)        # the flopped tip
		_px(v, 16 + t, 30 - t / 2, 6, &"hat", 2)
	if look.acc(&"tassel"):
		_px(v, 21, 28, 6, &"wax", 1)                                     # a tassel
	for x in range(10, 13):
		_px(v, x, 21, 15, &"brass", 2 if x == 11 else 1)                  # buckle
		_px(v, x, 22, 15, &"brass", 1)
	for y in (range(24, 27) if look.acc(&"hat_patch") else []):
		for z in range(7, 10):
			_px(v, 5 + (y - 24) / 2, y, z, &"patch", 3)                    # a patch
	# Pipe from the corner of the mouth: stem out and down, bowl up, ember on top.
	if not look.acc(&"pipe"):
		return
	for t in 5:
		_px(v, 13 + int(t * 0.7), 12 - t / 3, 15 + t, &"dtimber", 1)
	for y in range(11, 15):
		for dz in 2:
			for dx in 2:
				var rim := y == 14 and dx == 0 and dz == 0
				_px(v, 16 + dx, y, 18 + dz, &"ember" if rim else &"dtimber", 2 if rim else (0 if y == 14 else 1))
