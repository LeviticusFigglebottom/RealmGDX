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


static var took_us := 0                # what the last house cost, for whoever measures


## Marks the panes in `surfs` ([[arrays, glows], ..]), meshed from `vol` at `offset` voxels.
static func mark(surfs: Array, vol: VoxelVolume, offset: Vector3) -> void:
	var t0 := Time.get_ticks_usec()
	var data := PackedByteArray()
	var tops := {}
	for sf: Array in surfs:
		if not bool(sf[1]) or typeof(sf[0][Mesh.ARRAY_TEX_UV]) != TYPE_PACKED_VECTOR2_ARRAY:
			continue
		var uv: PackedVector2Array = sf[0][Mesh.ARRAY_TEX_UV]
		var v: PackedVector3Array = sf[0][Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = sf[0][Mesh.ARRAY_NORMAL]
		var asked := {}                       # a hand's breadth of glass and its way -> -1 street, 1 room
		var votes := {}                       # a strip of one wall -> {height, by hands: [the sum of them, how many, where one of them is]}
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
			if not votes.has(wall):
				votes[wall] = {}
			var had: Array = votes[wall].get(spot.y, [0.0, 0.0, c])
			votes[wall][spot.y] = [float(had[0]) + float(asked[k]), float(had[1]) + 1.0, had[2]]
		if votes.is_empty():
			continue
		var windows := {}                     # the strip -> its windows one over the other: [lowest, highest, sum, how many, where]
		for w: Array in votes:
			windows[w] = _windows(votes[w])
		var rooms := {}
		for w: Array in votes:
			for one: Array in windows[w]:
				var is_room := _room(w, one, windows, data, vol.get_size(), tops)
				for y in range(int(one[0]), int(one[1]) + 1):
					rooms[[w, y]] = is_room
		for i in v.size():
			if typeof(keys[i]) == TYPE_ARRAY:
				uv[i].y = TO_ROOM if bool(rooms[[keys[i], floori((v[i].y / S - offset.y + nn[i].y * 0.5)) >> 2]]) else TO_STREET
		sf[0][Mesh.ARRAY_TEX_UV] = uv
	took_us = Time.get_ticks_usec() - t0


## A strip of wall by its windows: glass that goes on within half a metre upward is one.
static func _windows(by_y: Dictionary) -> Array:
	var ys: Array = by_y.keys()
	ys.sort()
	var out: Array = []
	for y: int in ys:
		var q: Array = by_y[y]
		if out.is_empty() or y - int(out[-1][1]) > 2:
			out.append([y, y, 0.0, 0.0, q[2]])
		out[-1][1] = y
		out[-1][2] = float(out[-1][2]) + float(q[0])
		out[-1][3] = float(out[-1][3]) + float(q[1])
	return out


## The two faces of a window are asked together: what one leaves open the other settles.
static func _room(k: Array, one: Array, windows: Dictionary, data: PackedByteArray, sz: Vector3i, tops: Dictionary) -> bool:
	var own := float(one[2]) / float(one[3])
	var n: Vector3i = k[0]
	var other := NAN
	for t in range(1, 6):                     # the face behind it, up to five voxels of glass and frame off
		for back: Array in windows.get([-n, int(k[1]) - t * (n.x + n.z), k[2]], []):
			if is_nan(other) and int(back[0]) <= int(one[1]) and int(back[1]) >= int(one[0]):
				other = float(back[2]) / float(back[3])
	if own > 0.1 and other > 0.1:             # a roof on both sides: two rooms, or a window under a gate's arch, in an open hall
		return _open_ways(data, sz, one[4], n, tops) < 2
	if is_nan(other) or own > 0.1 or own < -0.5:      # it knows by itself
		return own > 0.0
	return own > other


## Of eight ways from before the pane, how many lead out under the sky: out of a room one at the most, its door; under a gate's arch two and more.
static func _open_ways(data: PackedByteArray, sz: Vector3i, c: Vector3i, n: Vector3i, tops: Dictionary) -> int:
	var layer := sz.x * sz.z
	var out := 0
	for k in 8:
		var way := Vector2.from_angle(TAU * float(k) / 8.0)
		for d in range(1, 176):
			var p := c + n * 12 + Vector3i(roundi(way.x * d), 0, roundi(way.y * d))
			if p.x < 0 or p.z < 0 or p.x >= sz.x or p.z >= sz.z or p.y < 0 or p.y >= sz.y:
				out += 1
				break
			var col := p.x + sz.x * p.z
			if data[col + layer * p.y] != 0:
				break
			if _top(data, sz, col, tops) <= p.y:
				out += 1
				break
	return out


static func _top(data: PackedByteArray, sz: Vector3i, col: int, tops: Dictionary) -> int:
	if not tops.has(col):
		var y := sz.y - 1
		while y > 0 and data[col + sz.x * sz.z * y] == 0:
			y -= 1
		tops[col] = y
	return tops[col]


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
		if data[col + layer * p.y] != 0:
			if free > NEAR:
				return 1
			shut = true
			free = 0
		elif _top(data, sz, col, tops) <= p.y:
			return 0 if shut else -1
		else:
			free += 1
	return 1
