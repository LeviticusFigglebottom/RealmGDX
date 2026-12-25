class_name RegionStructures
extends RefCounted
## Built things of the region, each designed frame-first: a structural grid (posts, bays, courses,
## ribs) is laid out before any voxel, and every feature is placed on that grid.

const WL := SliceBuilder.WL
const BAY := 16

var r: RegionBuilder
var vol: VoxelVolume
var pal: VoxelPalette
var dry_cells := {}          # column indices that must hold no water surface (inside the boat)
var solid_boxes: Array[Rect2i] = []   # each structure's ground footprint (x, z), for v2 trees to keep clear of
var _bb := Rect2i()
var _bb_on := false


func _init(region: RegionBuilder) -> void:
	r = region
	vol = region.volume
	pal = region.pal


func build() -> void:
	r.anchors[&"lamps"] = []
	# Each structure's footprint is recorded (solid_boxes; it changes no voxel): a v2 tree keeps a body's
	# passage clear of a structure as it does of another trunk (an oak stood 1.6 from the lumber camp's log
	# pile, SCALE.md T1).
	for f: Callable in [_dock, _bridge, _farm, _well.bind(Vector2i(296, 374)), _cart.bind(Vector2i(300, 404)),
			_lumber_camp, _signpost.bind(Vector2i(352, 250)), _stones]:
		_bb_on = false
		f.call()
		if _bb_on:
			solid_boxes.append(_bb)


# ---------- helpers ----------

func _put(x: int, y: int, z: int, id: int) -> void:
	vol.set_voxel(x, y, z, id)
	_grow(x, z)


## Widen the current structure's footprint to (x, z) +- rad (for pieces drawn without _put: logs, blobs).
func _grow(x: float, z: float, rad := 0.0) -> void:
	var b := Rect2i(floori(x - rad), floori(z - rad), ceili(2.0 * rad) + 1, ceili(2.0 * rad) + 1)
	_bb = _bb.merge(b) if _bb_on else b
	_bb_on = true


func _oak(x: int, y: int, z: int, vertical := true) -> int:
	var g: Array = pal.groups[&"oak"]
	var n := VoxelVolume.hash3(x, y / 5 if vertical else y, z) if vertical else VoxelVolume.hash3(x / 5, y, z / 5)
	return g[0 if n > 0.75 else (2 if n < 0.12 else 1)]


func _post(x: int, z: int, y0: int, y1: int, w := 2) -> void:
	for y in range(y0, y1 + 1):
		for oz in w:
			for ox in w:
				_put(x + ox, y, z + oz, _oak(x + ox, y, z + oz))


func _line(a: Vector3, b: Vector3, group: StringName, sag := 0.0) -> void:
	var n := int(a.distance_to(b)) + 1
	var g: Array = pal.groups[group]
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		_put(roundi(p.x), roundi(p.y), roundi(p.z), g[i % g.size()])


# ---------- dock + rowboat ----------

func _dock() -> void:
	var cx := 482
	var zs := 430
	for z in range(400, 600):
		if r.gh(cx, z) <= WL - 1:
			zs = z
			break
	# Frame: five 16-voxel bays of piles, a bearer across each pile line, three stringers, then boards.
	var z0 := zs - 14
	var z1 := z0 + 7 * BAY
	var x0 := cx - 10
	var x1 := cx + 10
	var deck := WL + 4
	for zb in range(z0, z1 + 1, BAY):
		for px in [x0, x1 - 1]:
			var top := deck + (7 if zb == z1 else (5 if zb == z0 else 0))
			_post(px, zb, r.gh(px, zb) - 3, top)
		for x in range(x0 - 1, x1 + 1):
			for oz in 2:
				_put(x, deck - 2, zb + oz, _oak(x, deck - 2, zb + oz, false))
	for sx in [x0 + 3, cx - 1, x1 - 5]:
		for z in range(z0, z1 + 2):
			for ox in 2:
				_put(sx + ox, deck - 1, z, _oak(sx + ox, deck - 1, z, false))
	var planks: Array = pal.groups[&"plank"]
	for z in range(z0, z1 + 2):
		var board := (z - z0) / 3
		var long := VoxelVolume.hash3(board, 3, 1) > 0.5   # boards stagger by a voxel at the ends
		for x in range(x0 - (1 if long else 0), x1 + (1 if long else 0)):
			if vol.get_voxel(x, deck, z) != 0:
				continue
			_put(x, deck, z, planks[board % 3] if (z - z0) % 3 != 2 or VoxelVolume.hash3(x, z, 2) > 0.3 else pal.groups[&"wood"][1])
	# Lantern post at the end, ladder down to the water, mooring gear.
	var lp := x1 - 1
	_post(lp, z1 - 4, deck + 1, deck + 34)
	for k in 6:
		_put(lp - 1 - k, deck + 34, z1 - 4, _oak(lp - k, deck + 34, z1 - 4, false))
	_put(lp - 4, deck + 33, z1 - 4, pal.groups[pal.made_of(&"metal")][0])
	for y in range(deck + 27, deck + 33):
		for oz in 2:
			for ox in 2:
				var cap := y == deck + 27 or y == deck + 32
				_put(lp - 6 + ox, y, z1 - 5 + oz, pal.groups[pal.made_of(&"metal")][1] if cap else pal.groups[&"lamp"][0])
	r.anchors[&"lamps"].append(Vector3i(lp - 5, deck + 29, z1 - 4))
	for y in range(WL - 4, deck + 1):
		_put(cx - 4, y, z1 + 2, _oak(cx - 4, y, z1 + 2))
		_put(cx + 3, y, z1 + 2, _oak(cx + 3, y, z1 + 2))
		if posmod(y - WL, 4) == 0:
			for x in range(cx - 3, cx + 3):
				_put(x, y, z1 + 2, _oak(x, y, z1 + 2, false))
	r.flora.vol.fill_taper(Vector3(x0 + 2, deck + 1, z1 - 12), Vector3(x0 - 14, deck + 34, z1 + 6), 0.7, 0.5, PackedInt32Array(pal.groups[&"plank"]))
	_line(Vector3(x0 - 14, deck + 34, z1 + 6), Vector3(x0 - 18, WL + 1, z1 + 12), &"rope")
	for a in 16:  # rope coil
		var ang := a * TAU / 16.0
		_put(cx + 4 + roundi(cos(ang) * 3.0), deck + 1, z1 - 14 + roundi(sin(ang) * 3.0), pal.groups[&"rope"][a % 2])
	_barrel(x0 + 4, deck, z0 + 30)
	_crate(x1 - 10, deck + 1, z0 + 18, 8)
	_crate(x1 - 9, deck + 9, z0 + 19, 6)
	_rowboat(x1 + 14, z1 - 34)
	_line(Vector3(x1, deck + 7, z1), Vector3(x1 + 14, WL + 7, z1 - 57), &"rope", 3.0)
	r.anchors[&"dock"] = Vector3i(cx, deck, (z0 + z1) / 2)


func _rowboat(bx: int, bz: int) -> void:
	var half := 23.0
	var bottom := WL - 2
	var planks: Array = pal.groups[&"plank"]
	for z in range(bz - 24, bz + 25):
		var t := (z - bz) / half
		if absf(t) >= 1.0:
			continue
		var hw := 9.5 * pow(1.0 - t * t, 0.55)
		var rise := int(3.0 * t * t)                  # sheer rises toward bow and stern
		for k in range(0, 8 + rise):
			var y := bottom + k
			var hwk := hw * (0.5 + 0.5 * minf(k, 7) / 7.0)
			for x in range(bx - 11, bx + 12):
				var dx := absf(x + 0.5 - (bx + 0.5))
				if dx > hwk:
					continue
				if k >= 3:
					dry_cells[z * r.nx + x] = true
				var shell := dx > hwk - 1.6 or k == 0
				if not shell:
					continue
				var id: int = planks[(k + (1 if t > 0 else 0)) % 3]
				if k >= 7 + rise - 1:
					id = _oak(x, y, z, false)                     # gunwale
				elif k == 5:
					id = pal.groups[&"paint"][0]                  # painted strake
				_put(x, y, z, id)
	for tz in [bz - 8, bz + 7]:  # thwarts
		for x in range(bx - 8, bx + 9):
			for oz in 3:
				var dx := absf(x + 0.5 - (bx + 0.5))
				if dx < 9.5 * pow(1.0 - pow((tz + oz - bz) / half, 2), 0.55) - 1.0:
					_put(x, bottom + 5, tz + oz, planks[2])
	var oars := PackedInt32Array(pal.groups[&"plank"])
	vol.fill_taper(Vector3(bx - 5, bottom + 3, bz - 18), Vector3(bx - 2, bottom + 6, bz + 18), 0.7, 0.7, oars)
	vol.fill_taper(Vector3(bx + 5, bottom + 3, bz - 18), Vector3(bx + 2, bottom + 6, bz + 18), 0.7, 0.7, oars)


func _barrel(bx: int, by: int, bz: int) -> void:
	for y in range(1, 14):
		var rr := 4.0 if (y == 1 or y == 13) else (5.0 if (y > 3 and y < 11) else 4.6)
		for oz in range(-6, 7):
			for ox in range(-6, 7):
				if ox * ox + oz * oz <= rr * rr:
					_put(bx + ox, by + y, bz + oz, pal.pick(pal.made_of(&"metal") if (y == 3 or y == 10) else &"plank", ox, y, oz))


func _crate(x0: int, y0: int, z0: int, s: int) -> void:
	for y in range(y0, y0 + s):
		for z in range(z0, z0 + s):
			for x in range(x0, x0 + s):
				var e := int(x == x0 or x == x0 + s - 1) + int(y == y0 or y == y0 + s - 1) + int(z == z0 or z == z0 + s - 1)
				_put(x, y, z, _oak(x, y, z) if e >= 2 else pal.pick(&"plank", x, y, z))


# ---------- stone bridge ----------

func _bridge() -> void:
	# Crossing: the stream point nearest the main road.
	var best := 0
	var bd := 1e9
	for i in r.stream_pts.size():
		var d := r.dist_path(r.stream_pts[i].x, r.stream_pts[i].y)
		if d < bd and r.stream_lvl[i] <= r.stream_lvl[0] - 30:
			bd = d
			best = i
	var p := r.stream_pts[best]
	var lvl := r.stream_lvl[best]
	var dir := Vector2(66, 18).normalized()           # road heading at the crossing
	var perp := Vector2(-dir.y, dir.x)
	var deck := maxi(r.gh(p.x - dir.x * 34, p.y - dir.y * 34), r.gh(p.x + dir.x * 34, p.y + dir.y * 34)) + 1
	var rad := clampf(deck - 5 - lvl, 8.0, 16.0)
	var cobble: Array = pal.groups[&"cobble"]
	for z in range(int(p.y) - 40, int(p.y) + 41):
		for x in range(int(p.x) - 48, int(p.x) + 49):
			var q := Vector2(x + 0.5, z + 0.5) - p
			var u := q.dot(dir)
			var v := q.dot(perp)
			var au := absf(u)
			var av := absf(v)
			var g := r.gh(x, z)
			if av <= 9.0 and au <= 30.0:
				var parapet := av > 7.0
				var pier := parapet and au > 26.0
				var top := deck + (6 if pier else (4 if parapet else 0))
				for y in range(g - 3, top + 1):
					var dy := y - lvl
					var dist := sqrt(u * u + dy * dy)
					if dy > -6 and dist < rad:
						if y > g:
							_put(x, y, z, 0)                       # arch opening
						continue
					var id: int
					if dist < rad + 2.6 and dy > -6:
						id = Masonry.voussoir(pal, atan2(dy, u), dist)
					elif y == deck and not parapet:
						id = cobble[int(VoxelVolume.hash3(x / 2, z / 2, 5) * cobble.size())]
					elif y == top and parapet:
						id = pal.groups[&"ashlar"][3]              # coping
					else:
						id = Masonry.ashlar(pal, x, y, z)
					_put(x, y, z, id)
			elif av <= 7.0 and au <= 46.0:                    # ramps meet the road
				var ramp := deck - int((au - 30.0) / 2.0)
				for y in range(g + 1, ramp + 1):
					_put(x, y, z, pal.pick(&"path", x, y, z) if y == ramp else pal.pick(&"dirt", x, y, z))
	r.anchors[&"bridge"] = Vector3i(int(p.x), deck, int(p.y))


# ---------- farm ----------

func _farm() -> void:
	var f := RegionBuilder.FARM
	var y := r.farm_h
	var wheat: Array = pal.groups[&"wheat"]
	var crop: Array = pal.groups[&"crop"]
	var split := f.position.x + f.size.x / 2
	for z in range(f.position.y + 4, f.end.y - 3):
		var ridge := posmod(z - f.position.y, 5)
		if ridge > 2:
			continue
		for x in range(f.position.x + 4, f.end.x - 3):
			if absi(x - split) <= 2:
				continue                                       # walkway between the fields
			var gy := r.gh(x, z)
			if x < split:
				var hgt := 6 + int(VoxelVolume.hash3(x, 5, z) * 4.0) - (1 if ridge != 1 else 0)
				for k in range(1, hgt + 1):
					_put(x, gy + k, z, wheat[2] if k >= hgt - 1 else wheat[k % 2])
			elif ridge == 1 and posmod(x, 6) == 0:
				vol.fill_blob(Vector3(x + 0.5, gy + 2.5, z + 0.5), Vector3(2.6, 2.2, 2.6), PackedInt32Array(crop), 0.2, x)
			elif ridge == 1 and posmod(x, 6) == 3:
				_put(x, gy + 1, z, crop[2])
				_put(x, gy + 2, z, crop[1])
	# Fence: posts every bay round the field, two rails, a gate gap facing the road.
	var fr := Rect2i(f.position - Vector2i(2, 2), f.size + Vector2i(4, 4))
	var gate := Vector2i(fr.end.x, 360)
	var corners: Array[Vector2i] = [fr.position, Vector2i(fr.end.x, fr.position.y), fr.end, Vector2i(fr.position.x, fr.end.y)]
	for side in 4:
		var a := corners[side]
		var b := corners[(side + 1) % 4]
		var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
		var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		for k in n:
			var c := a + step * k
			if side == 1 and c.y >= gate.y and c.y <= gate.y + 18:
				continue
			var gy := r.gh(c.x, c.y)
			if k % BAY == 0:
				_post(c.x, c.y, gy - 2, gy + 14)
			else:
				for ry in [6, 11]:
					_put(c.x, gy + ry, c.y, pal.pick(&"plank", c.x, ry, c.y))
	_post(gate.x, gate.y - 2, r.gh(gate.x, gate.y) - 2, r.gh(gate.x, gate.y) + 18)
	_post(gate.x, gate.y + 19, r.gh(gate.x, gate.y + 19) - 2, r.gh(gate.x, gate.y + 19) + 18)
	for k in 14:  # gate swung open against the fence
		for ry in [5, 9, 13]:
			_put(gate.x + 2 + k, r.gh(gate.x, gate.y) + ry, gate.y - 1, pal.pick(&"plank", k, ry, 0))
	_scarecrow(f.position.x + 46, f.position.y + 44)
	for h in [[272, 414, 11.0], [287, 432, 9.0], [270, 436, 6.5]]:
		var hx: int = h[0]
		var hz: int = h[1]
		var hr: float = h[2]
		vol.fill_blob(Vector3(hx, r.gh(hx, hz) + hr * 0.55, hz), Vector3(hr, hr * 0.9, hr), PackedInt32Array(pal.groups[&"hay"]), 0.18, hx)


func _scarecrow(x: int, z: int) -> void:
	var y := r.gh(x, z)
	_post(x, z, y - 2, y + 30)
	for k in range(-9, 11):
		_put(x + k, y + 23, z, _oak(x + k, y + 23, z, false))
	var tunic: Array = pal.groups[&"tunic"]
	for yy in range(y + 13, y + 24):
		for oz in range(-2, 4):
			for ox in range(-3, 5):
				if absi(ox) + absi(oz) < 6:
					_put(x + ox, yy, z + oz, tunic[1 if (ox + yy) % 4 else 2])
	for k in range(-8, 10):
		if absi(k) > 3:
			_put(x + k, y + 22, z, tunic[0])
			_put(x + k, y + 22, z + 1, tunic[1])
	vol.fill_blob(Vector3(x + 1, y + 28, z + 1), Vector3(3.2, 3.4, 3.2), PackedInt32Array(pal.groups[&"canvas"]), 0.1, 3)
	vol.fill_cone(Vector3(x + 1, y + 31, z + 1), 4.0, 6.0, 5.0, PackedInt32Array(pal.groups[&"hay"]), 0.15, 4)
	vol.fill_cone(Vector3(x + 1, y + 33, z + 1), 4.0, 3.5, 0.8, PackedInt32Array(pal.groups[&"hay"]), 0.1, 5)
	_put(x, y + 28, z + 4, pal.groups[&"dark"][0])
	_put(x + 2, y + 28, z + 4, pal.groups[&"dark"][0])


func _well(c: Vector2i) -> void:
	var y := r.gh(c.x, c.y)
	for yy in range(y - 2, y + 10):
		for oz in range(-8, 9):
			for ox in range(-8, 9):
				var d := sqrt(ox * ox + oz * oz)
				if d <= 7.5 and d > 4.6:
					_put(c.x + ox, yy, c.y + oz, Masonry.ashlar(pal, c.x + ox, yy, c.y + oz) if yy < y + 9 else pal.groups[&"ashlar"][3])
				elif d <= 4.6:
					_put(c.x + ox, yy, c.y + oz, pal.groups[&"mud"][2] if yy == y + 2 else 0)
	for px in [c.x - 8, c.x + 7]:
		_post(px, c.y, y + 9, y + 28)
	for x in range(c.x - 8, c.x + 9):
		_put(x, y + 24, c.y, _oak(x, y + 24, c.y, false))           # windlass
	for k in 9:  # little gable roof
		for x in range(c.x - 11, c.x + 12):
			for zs in [c.y - 9 + k, c.y + 9 - k]:
				_put(x, y + 27 + k, zs, pal.pick(&"plank", x, k, zs) if x != c.x - 11 and x != c.x + 11 else _oak(x, y + 27 + k, zs, false))
	_line(Vector3(c.x, y + 23, c.y), Vector3(c.x, y + 14, c.y), &"rope")
	for yy in range(y + 10, y + 14):
		for oz in range(-2, 3):
			for ox in range(-2, 3):
				if absi(ox) + absi(oz) <= 3:
					_put(c.x + ox, yy, c.y + oz, pal.groups[pal.made_of(&"metal")][0] if yy == y + 13 else pal.pick(&"plank", ox, yy, oz))


func _cart(c: Vector2i) -> void:
	var y := r.gh(c.x, c.y)
	for z in range(c.y - 9, c.y + 10):  # bed with side boards
		for x in range(c.x - 6, c.x + 7):
			_put(x, y + 8, z, pal.pick(&"plank", x, 0, z / 3))
			if absi(x - c.x) == 6 or absi(z - c.y) == 9:
				for k in range(1, 4):
					_put(x, y + 8 + k, z, pal.pick(&"plank", x, k, z))
	vol.fill_blob(Vector3(c.x, y + 11, c.y), Vector3(6, 4, 9), PackedInt32Array(pal.groups[&"hay"]), 0.2, 9, true)
	_grow(c.x, c.y, 10.0)
	for side in [-8, 8]:  # wheels: rim, hub, spokes in the x-y plane
		for oy in range(-7, 8):
			for oz in range(-7, 8):
				var d := sqrt(oy * oy + oz * oz)
				var spoke := (oy == 0 or oz == 0 or absi(oy) == absi(oz)) and d < 6.0
				if (d <= 7.0 and d > 5.6) or spoke or d < 1.6:
					_put(c.x + side, y + 7 + oy, c.y + oz, pal.groups[pal.made_of(&"metal")][0] if d > 6.4 else _oak(c.x + side, y + oy, c.y + oz))
	for sx in [c.x - 4, c.x + 4]:  # shafts resting on the ground
		vol.fill_taper(Vector3(sx, y + 8, c.y - 9), Vector3(sx + signi(sx - c.x), y + 1, c.y - 30), 0.8, 0.7, PackedInt32Array(pal.groups[&"oak"]))
		_grow(sx, c.y - 30, 1.0)


# ---------- lumber camp ----------

func _lumber_camp() -> void:
	var c := Vector2i(int(RegionBuilder.CLEARING.x), int(RegionBuilder.CLEARING.y))
	var y := r.gh(c.x, c.y)
	var bark := PackedInt32Array(pal.groups[&"bark"])
	# Log pile, three-two-one, ends showing their rings.
	var rows := [[-1, 0, 1], [-0.5, 0.5], [0]]
	for level in rows.size():
		for k in rows[level]:
			var lz := c.y + 14 + int(k * 9.0)
			var ly := r.gh(c.x - 12, lz) + 4 + level * 8
			vol.fill_taper(Vector3(c.x - 34, ly, lz), Vector3(c.x + 8, ly, lz), 4.2, 4.0, bark, lz)
			_grow(c.x - 34, lz, 4.5)
			_grow(c.x + 8, lz, 4.5)
	for i in 6:
		var a := i * TAU / 6.0 + 0.5
		var sx := c.x + roundi(cos(a) * 26.0)
		var sz := c.y + roundi(sin(a) * 22.0)
		r.flora.stump(sx, r.gh(sx, sz), sz, 50 + i)
		_grow(sx, sz, 6.0)
	# Chopping block with an axe bitten into it.
	var bx := c.x + 10
	var bz := c.y - 4
	var by := r.gh(bx, bz)
	vol.fill_taper(Vector3(bx + 0.5, by - 1, bz + 0.5), Vector3(bx + 0.5, by + 7, bz + 0.5), 4.5, 4.2, bark)
	_grow(bx, bz, 5.0)
	_grow(bx + 10, bz + 3, 1.0)
	vol.fill_taper(Vector3(bx, by + 8, bz), Vector3(bx + 10, by + 17, bz + 3), 0.6, 0.6, PackedInt32Array(pal.groups[&"plank"]))
	for k in 3:
		_put(bx - 1, by + 8 + k, bz, pal.groups[pal.made_of(&"metal")][1])
		_put(bx - 2, by + 8 + k, bz, pal.groups[pal.made_of(&"metal")][0])
	# Split firewood stacked between two stakes.
	var wx := c.x - 20
	var wz := c.y - 16
	var wy := r.gh(wx, wz)
	for x in range(wx, wx + 18):
		for yy in range(wy + 1, wy + 11):
			for z in range(wz, wz + 4):
				var end := z == wz + 3
				_put(x, yy, z, pal.groups[&"plank"][2 if (x / 3 + yy / 3) % 2 == 0 else 0] if end else pal.pick(&"bark", x, yy, z))
	_post(wx - 2, wz + 1, wy - 2, wy + 13, 1)
	_post(wx + 18, wz + 1, wy - 2, wy + 13, 1)
	# Woodcutter's A-frame tent.
	var tx := c.x + 14
	var tz := c.y + 26
	var ty := r.gh(tx, tz)
	var canvas: Array = pal.groups[&"canvas"]
	for k in 15:
		var hw := 9 - int(k * 0.62)
		for z in range(tz - 12, tz + 13):
			for x in [tx - hw, tx + hw]:
				_put(x, ty + 1 + k, z, canvas[(k + z / 4) % 3])
			if z == tz - 12:
				for x in range(tx - hw, tx + hw + 1):
					if absi(x - tx) > 2 or k > 9:
						_put(x, ty + 1 + k, z, canvas[1])
	_post(tx, tz - 13, ty, ty + 17, 1)
	_post(tx, tz + 13, ty, ty + 17, 1)
	for z in range(tz - 13, tz + 14):
		_put(tx, ty + 17, z, _oak(tx, ty + 17, z, false))
	for a in 8:  # cold fire ring
		var ang := a * TAU / 8.0
		r.flora.boulder(c.x - 4 + roundi(cos(ang) * 6.0), y, c.y - 22 + roundi(sin(ang) * 6.0), 300 + a, 0.3, false)


func _signpost(c: Vector2i) -> void:
	var y := r.gh(c.x, c.y)
	_post(c.x, c.y, y - 2, y + 32)
	var paint: Array = pal.groups[&"paint"]
	for arm in [[Vector2(1, 0.28), y + 27, 0], [Vector2(-0.3, 1), y + 21, 1]]:
		var d: Vector2 = (arm[0] as Vector2).normalized()
		var ay: int = arm[1]
		for k in range(1, 16):
			for oy in range(0, 4):
				var w := 4 if k < 13 else 4 - (k - 12) * 2  # arrow tip
				if oy >= w or (oy == 0 and false):
					continue
				var px := c.x + roundi(d.x * k) + (1 if d.x > 0 else 0)
				var pz := c.y + roundi(d.y * k) + (1 if d.y > 0 else 0)
				_put(px, ay + oy - (0 if k < 13 else -(k - 12)), pz, paint[arm[2]] if oy == 1 or oy == 2 else pal.pick(&"plank", k, oy, 0))


# ---------- standing stones ----------

func _stones() -> void:
	var c := Vector2(RegionBuilder.STONES.x, RegionBuilder.STONES.y)
	var rad := RegionBuilder.STONES.z
	var y := r.stones_h
	for i in 9:
		var a := i * TAU / 9.0 + 0.3
		var at := c + Vector2(cos(a), sin(a)) * rad
		var tang := Vector2(-sin(a), cos(a))
		var hgt := 22 + int(VoxelVolume.hash3(i, 1, 4) * 16.0)
		if i == 6:  # fallen stone
			for t in range(-14, 16):
				for w in range(-3, 4):
					for k in 5:
						var p := at + tang * t * 0.1 + Vector2(cos(a), sin(a)) * t + tang * w
						_put(roundi(p.x), y + 1 + k, roundi(p.y), pal.ppick(&"stone", roundi(p.x), k, roundi(p.y), 3.0) if k < 4 else pal.pick(&"moss", t, k, w))
			continue
		for k in range(-3, hgt):
			var taper := 1.0 - 0.3 * float(k) / hgt
			for w in range(-4, 5):
				for d in range(-2, 3):
					if absf(w) > 3.6 * taper or (k > hgt - 3 and absi(w) > 2):
						continue
					var p := at + tang * w + Vector2(cos(a), sin(a)) * d
					var px := roundi(p.x)
					var pz := roundi(p.y)
					var moss := k >= hgt - 1 or (k < 3 and VoxelVolume.hash3(px, k, pz) > 0.4)
					_put(px, y + 1 + k, pz, pal.pick(&"moss", px, k, pz) if moss else pal.ppick(&"stone", px, y + k, pz, 3.0))
	for x in range(int(c.x) - 6, int(c.x) + 7):  # altar slab
		for z in range(int(c.y) - 4, int(c.y) + 5):
			for k in 5:
				_put(x, y + 1 + k, z, pal.pick(&"dstone", x, k, z) if k < 4 else pal.pick(&"stone", x, k, z))
