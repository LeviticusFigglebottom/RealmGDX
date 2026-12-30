class_name PaneSides
## Which side of a window's glass is the room's. A pane has a face to the street and one to the room, and voxel_glow.gdshader draws them
## differently: lit from the street and black from the room at night, the other way round by day. The face carries it in UV.y, whoever looks
## at it and from wherever: from the street through the open door the back window is dark, and a lens that rests in the doorway changes nothing.
## Read off the volume the house is meshed from, on its worker; kept with the mesh.

const PANE := 13.0                     # VoxelPalette.Surface.PANE, what a face says that nobody asked (the shader then goes by the eye)
const TO_ROOM := 13.25
const TO_STREET := 12.75
const S := 1.0 / 16.0
const NEAR := 4                        # voxels: so much covered air before something solid is a room's; with less it is a sill, a shutter, a curtain
const FAR := 40                        # 2.5 m under a roof all the way: a room


## Marks the panes in `surfs` ([[arrays, glows], ..]), meshed from `vol` at `offset` voxels.
static func mark(surfs: Array, vol: VoxelVolume, offset: Vector3) -> void:
	var data := PackedByteArray()
	var tops := {}
	for sf: Array in surfs:
		if not bool(sf[1]) or typeof(sf[0][Mesh.ARRAY_TEX_UV]) != TYPE_PACKED_VECTOR2_ARRAY:
			continue
		var uv: PackedVector2Array = sf[0][Mesh.ARRAY_TEX_UV]
		var v: PackedVector3Array = sf[0][Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = sf[0][Mesh.ARRAY_NORMAL]
		var asked := {}                       # a hand's breadth of glass and its way -> -1 street, 1 room
		var votes := {}                       # a window or so of one wall -> the sum of them
		var keys: Array = []
		keys.resize(v.size())
		for i in v.size():
			if absf(uv[i].y - PANE) > 0.1 or absf(nn[i].y) > 0.1:
				continue
			if data.is_empty():
				data = vol.get_data()
			var n := Vector3i(nn[i].round())
			var q := v[i] / S - offset
			var c := Vector3i((q + Vector3(n) * 0.5).floor())
			var across := c.x if n.x == 0 else c.z
			var wall := [n, roundi(q.x if n.x != 0 else q.z), floori(across / 12.0)]
			keys[i] = wall
			var spot := Vector3i(across >> 2, c.y >> 2, 0)
			var k := [wall, spot]
			if asked.has(k):
				continue
			asked[k] = _side(data, vol.get_size(), c, n, tops)
			var had: Vector2 = votes.get(wall, Vector2.ZERO)
			votes[wall] = had + Vector2(float(asked[k]), 1.0)
		if keys.is_empty() or votes.is_empty():
			continue
		for i in v.size():
			if typeof(keys[i]) == TYPE_ARRAY:
				uv[i].y = TO_ROOM if _room(keys[i], votes) else TO_STREET
		sf[0][Mesh.ARRAY_TEX_UV] = uv


## The two faces of a window are asked together: what one leaves open the other settles.
static func _room(k: Array, votes: Dictionary) -> bool:
	var own := _mean(votes[k])
	var n: Vector3i = k[0]
	var other := NAN
	for t in range(1, 6):                     # the face behind it, up to five voxels of glass and frame off
		var k2 := [-n, int(k[1]) - t * (n.x + n.z), k[2]]
		if votes.has(k2):
			other = _mean(votes[k2])
			break
	if is_nan(other) or own > 0.1 or own < -0.5:      # it knows by itself: a pane between two rooms has two of them, one in a ruin none
		return own > 0.0
	return own > other


static func _mean(v: Vector2) -> float:
	return v.x / v.y


## 1 when from `c` along `n` one stays under a roof or comes to a wall, -1 when the sky opens, 0 when it opens behind something that stands close.
static func _side(data: PackedByteArray, sz: Vector3i, c: Vector3i, n: Vector3i, tops: Dictionary) -> int:
	var layer := sz.x * sz.z
	var shut := false
	var free := 0
	for d in range(1, FAR):
		var p := c + n * d
		if p.x < 0 or p.z < 0 or p.x >= sz.x or p.z >= sz.z:
			return 0 if shut else -1
		if p.y < 0 or p.y >= sz.y:
			return -1
		var col := p.x + sz.x * p.z
		if not tops.has(col):
			var y := sz.y - 1
			while y > 0 and data[col + layer * y] == 0:
				y -= 1
			tops[col] = y
		if data[col + layer * p.y] != 0:
			if free > NEAR:
				return 1
			shut = true
			free = 0
		elif int(tops[col]) <= p.y:
			return 0 if shut else -1
		else:
			free += 1
	return 1
