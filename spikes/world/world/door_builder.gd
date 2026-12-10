class_name DoorBuilder
extends RefCounted
## Builds a door leaf as its own little voxel model so it can swing: vertical boards with dark seams
## and grain, a ledge-and-brace back (Z brace), iron strap hinges, a ring pull and, for guest rooms,
## brass studs giving the room number. Local frame: x across the door from the hinge, y up, z through
## its thickness. The face side (number, ring, grille) faces +z, or -z when `flip` is set; the leaf
## volume is THICK + 1 deep so the studs and ring stand proud of the boards.

const THICK := 3

var pal: VoxelPalette
var _flip := false


func _init(palette: VoxelPalette) -> void:
	pal = palette


func build(w: int, h: int, number: int, style: StringName, flip := false) -> VoxelVolume:
	_flip = flip
	var v := VoxelVolume.new()
	v.create(Vector3i(w, h, THICK + 1))
	pal.apply_to(v)
	if style == &"bars":
		return _bars(v, w, h)
	var board := 5 if style == &"guest" else 6
	for x in w:
		var bi := floori(x / float(board))
		var tone := int(VoxelVolume.hash3(bi, number, 9) * 3.99)
		for y in h:
			var seam := posmod(x, board) == 0 and x > 0
			var grain := VoxelVolume.value_noise(x * 0.9 + bi * 13.0, y / 7.0, 31) > 0.72
			for z in THICK:
				var g := &"dark" if seam and z == THICK - 1 else &"dplank"
				_put(v, x, y, z, g, clampi(tone + (1 if grain else 0), 0, 3))
	if style == &"secret":
		return v      # just boards, like the back of the wardrobe it pretends to be
	# Ledges and the Z brace on the back face (z = 0 side is the back).
	for y: int in [5, h - 7]:
		for x in range(1, w - 1):
			_put(v, x, y, 0, &"dtimber", 1)
			_put(v, x, y + 1, 0, &"dtimber", 2)
	for k in range(0, h - 13):
		var x := 1 + int(float(k) / (h - 13) * (w - 3))
		_put(v, x, 7 + k, 0, &"dtimber", 2)
		_put(v, x + 1, 7 + k, 0, &"dtimber", 1)
	# Strap hinges on both faces, from the hinge side most of the way across, nail heads along them.
	for y: int in [6, h - 6]:
		for x in range(0, w - 4):
			for z: int in [0, THICK - 1]:
				_put(v, x, y, z, &"iron", 0)
				if x < w - 8:
					_put(v, x, y + 1, z, &"iron", 1)
			if x % 4 == 2:
				_put(v, x, y, THICK, &"iron", 1)
	# Ring pull on the out face and a latch bar on the back, at the free edge.
	var ry := h / 2 - 2
	_put(v, w - 4, ry + 2, THICK, &"iron", 0)
	for d: Vector2i in [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
		_put(v, w - 4 + d.x, ry + d.y, THICK, &"brass" if style == &"guest" else &"rust", 1)
	for x in range(w - 6, w - 1):
		_put(v, x, ry + 1, 0, &"iron", 1)
	# Room number in brass studs near the top.
	for i in number:
		_put(v, w / 2 - number + 1 + i * 2, h - 4, THICK, &"brass", 2)
	if style == &"guest":   # a small iron grille at eye height
		for y in range(h - 16, h - 10):
			for x in range(w / 2 - 3, w / 2 + 3):
				var bar := (x - (w / 2 - 3)) % 2 == 0 or y == h - 16 or y == h - 11
				if bar:
					_put(v, x, y, THICK, &"iron", 0)
	return v


## A cell door: an iron frame, upright bars with gaps between, two cross bars, a lock box.
func _bars(v: VoxelVolume, w: int, h: int) -> VoxelVolume:
	for x in w:
		for y in h:
			var frame := x < 2 or x > w - 3 or y < 2 or y > h - 3
			var bar := posmod(x, 3) == 1
			var cross := absi(y - h / 3) < 1 or absi(y - h * 2 / 3) < 1
			if frame or bar or cross:
				_put(v, x, y, 1, &"iron", 0 if frame or cross else 1)
				if frame or cross:
					_put(v, x, y, 0, &"iron", 1)
					_put(v, x, y, 2, &"iron", 1)
	for y in range(h / 2 - 3, h / 2 + 3):
		for x in range(w - 6, w - 1):
			_put(v, x, y, 2, &"rust", 1)
			_put(v, x, y, 3, &"rust", 0 if y == h / 2 else 1)
	_put(v, w - 4, h / 2 - 1, 3, &"dark", 0)
	return v


func _put(v: VoxelVolume, x: int, y: int, z: int, group: StringName, shade: int) -> void:
	var g: Array = pal.groups[group]
	v.set_voxel(x, y, THICK - z if _flip else z, g[clampi(shade, 0, g.size() - 1)])
