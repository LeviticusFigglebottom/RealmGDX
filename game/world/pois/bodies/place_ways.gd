extends RefCounted
## The ways on foot over a body's ground (people lane): the rooms' own path finder (VoxelNav) over the voxels a body was grown in,
## with the land under them, so that its people go up its steps and through its door as a player does. Made on the worker that
## grew the body; asked on the main thread, some tenths of a millisecond a way. Metres, local to the body.

const MAN := {"radius": 2.0, "height": 14, "step": 2, "max_drop": 2}      # voxels of 0.125 m: 0.5 m wide, 1.75 m high
const STANDS: Array[String] = ["person", "beast", "bird", "work", "watch", "seat", "fire", "inside", "bed"]
const LAND := 255
const SNAP_M := 1.0                       # a spot against a wall is come to this near

var nav: VoxelNav = null
var front := Vector3.ZERO              # where one comes onto its ground, his feet on what is there
var _off := Vector3.ZERO
var _floor := PackedByteArray()        # by column: the layer one stands on (LAND: the country's own ground), for places whose beasts go about
var _wide := 0


## `c` is changed: the land is laid under what stands on it.
func _init(kind: String, c: PoiCanvas, land: PackedInt32Array) -> void:
	_off = Vector3(c.cx, c.gy, c.cz)
	var earth := c.ids("path")[0] as int
	var laid := PackedByteArray()
	laid.resize(c.sx * c.sz)
	for k in c.sz:
		for i in c.sx:
			var y := (land[i + k * c.sx] if not land.is_empty() else c.gy) - 1
			if c.vol.get_voxel(i, y, k) == 0 and c.vol.get_voxel(i, y - 1, k) == 0 and not _sunk(c, i, y, k):
				c.vol.set_voxel(i, y, k, earth)
				laid[i + k * c.sx] = 1
	var i0 := clampi(c.vi(PoiBody.spot_of(kind).x), 0, c.sx - 1)
	var k0 := clampi(c.vk(PoiBody.half_of(kind).y - 0.5), 0, c.sz - 1)
	var y0 := c.gy + 4
	while y0 > 0 and c.vol.get_voxel(i0, y0 - 1, k0) == 0:
		y0 -= 1
	front = (Vector3(i0, y0, k0) + Vector3(0.5, 0.0, 0.5) - _off) / PoiCanvas.INV
	if (PoiBody.row(kind).get("beasts", []) as Array).any(func(b: Dictionary) -> bool: return b.has("out")):
		_wide = c.sx
		_floor.resize(c.sx * c.sz)
		for k in c.sz:
			for i in c.sx:
				var y := c.gy + 2
				while y > 0 and c.vol.get_voxel(i, y - 1, k) == 0:
					y -= 1
				_floor[i + k * c.sx] = y if laid[i + k * c.sx] == 0 or y != land_top(c, land, i, k) else LAND
	nav = VoxelNav.new()
	nav.setup(Vector3i.ZERO, Vector3i(c.sx, c.sy, c.sz), MAN)
	nav.load_volume(c.vol, Vector3i.ZERO, Vector3i(c.sx, c.sy, c.sz))
	nav.build(1)


## Its script writes a spot on the level the body was planned on; where the ground falls away under one of its people's he stands on
## what is there. Changes the hooks.
static func settle(c: PoiCanvas, land: PackedInt32Array, hooks: Array) -> void:
	for h: Dictionary in hooks:
		var p: Vector3 = h["pos"]
		if not String(h["kind"]).get_slice(":", 0) in STANDS:
			continue
		var i := clampi(c.cx + floori(p.x * PoiCanvas.INV), 0, c.sx - 1)       # the column it is over: vi() of a voxel's middle is the next one
		var k := clampi(c.cz + floori(p.z * PoiCanvas.INV), 0, c.sz - 1)
		var y := c.gy + roundi(p.y * PoiCanvas.INV)
		var said := y
		if String(h["kind"]).get_slice(":", 0) in ["beast", "bird"]:           # not in the straw or the stone it is to stand on either
			if absf(p.y) <= 0.01:
				y = maxi(y, land_top(c, land, i, k))
			for q in 2:
				y += int(c.vol.get_voxel(i, y, k) != 0)
		var low := mini(land[i + k * c.sx], y) if not land.is_empty() else mini(c.gy, y)
		if absf(p.y) > 0.01:                               # a height of its script's own: a step at most, where a stone it counted on is gone
			low = maxi(low, y - 2)
		while y > low and c.vol.get_voxel(i, y - 1, k) == 0:
			y -= 1
		if c.vol.get_voxel(i, y - 1, k) == 0 and y == land_top(c, land, i, k):
			h["on_land"] = true                            # the country's own ground, finer than voxels: whoever sets something there asks it
		if y != said:
			h["pos"] = Vector3(p.x, float(y - c.gy) / PoiCanvas.INV, p.z)


static func land_top(c: PoiCanvas, land: PackedInt32Array, i: int, k: int) -> int:
	return land[i + k * c.sx] if not land.is_empty() else c.gy


## A pool or a pit was drawn there: its floor lies deeper and is its own.
static func _sunk(c: PoiCanvas, i: int, y: int, k: int) -> bool:
	for q in range(2, 8):
		if y - q >= 0 and c.vol.get_voxel(i, y - q, k) != 0:
			return true
	return false


## The height one stands at there (metres, local); NAN where that is the country's own ground, or nobody asked for it.
func floor_at(x: float, z: float) -> float:
	var i := floori(x * PoiCanvas.INV + _off.x)
	var k := floori(z * PoiCanvas.INV + _off.z)
	if i < 0 or i >= _wide or k < 0 or k * _wide + i >= _floor.size():
		return NAN
	var y := _floor[i + k * _wide]
	return NAN if y == LAND else (float(y) - _off.y) / PoiCanvas.INV


## Empty when one cannot go there on foot.
func way(from: Vector3, to: Vector3) -> PackedVector3Array:
	var got: Dictionary = nav.find_path(from * PoiCanvas.INV + _off, to * PoiCanvas.INV + _off)
	var out := PackedVector3Array()
	if not bool(got["ok"]):
		return out
	for p: Vector3 in got["points"]:
		out.append((p - _off) / PoiCanvas.INV)
	if out.size() == 1:
		out.insert(0, from)
	if out.is_empty() or Vector2(out[-1].x - to.x, out[-1].z - to.z).length() > SNAP_M:
		return PackedVector3Array()
	out[-1] = to
	return out
