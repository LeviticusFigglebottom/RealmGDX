class_name SliceBuilder
extends RefCounted
## Builds the vertical-slice tile: a 20 x 20 m hillside with a timber-and-plaster cottage, trees, a pond,
## a campfire and a path. 1 voxel = 6.25 cm (Barony scale). Ported from prototypes/look_test.
## Output: `volume` plus anchor points (voxel coordinates) the scene uses for lights and effects.

const NX := 320
const NZ := 320
const NY := 200
const WL := 34  # pond water level (voxels)
const HOUSE := {x0 = 140, x1 = 205, z0 = 118, z1 = 167}  # 4 x 3 frame bays
const PATHS := [
	[Vector2(181, 172), Vector2(166, 188), Vector2(142, 193), Vector2(131, 190)],
	[Vector2(160, 190), Vector2(200, 214), Vector2(250, 226), Vector2(320, 232)],
]
const POND := Vector2(100, 238)
const CAMP := Vector2(120, 182)  # campfire on level meadow, clear of the pond basin

# Extent of the generated volume; a larger world (RegionBuilder) raises these around the same tile.
var nx := NX
var ny := NY
var nz := NZ
var paths: Array = PATHS
var volume := VoxelVolume.new()
var pal := VoxelPalette.new()
var ground := PackedInt32Array()   # terrain height per column
var mat := PackedByteArray()       # 0 grass 1 path 2 sand 3 dirt 4 stone
var pad_h := 0
var anchors := {}                  # chimney, lamp, fire (Vector3i voxel coords)
## The cottage is data: a BuildingPlan placed on a lot (north-west corner). The reference plan on the
## reference lot is the original HOUSE box exactly (tools/golden.gd).
var house_plan := BuildingPlan.from_reference_cottage()
var house_lot := Vector2i(HOUSE.x0, HOUSE.z0)


## The house box in volume coordinates (inclusive x1/z1, as HOUSE). A v2 plan's box also takes in its
## outshot and cross wing (the yard, pad and props keep clear of them); the reference box is HOUSE exactly.
func house_box() -> Dictionary:
	var b := {x0 = house_lot.x, x1 = house_lot.x + house_plan.length_x(), z0 = house_lot.y, z1 = house_lot.y + house_plan.length_z()}
	if house_plan.v2:
		if not house_plan.lean_to.is_empty():
			if house_plan.lean_to.side == &"east":
				b.x1 += int(house_plan.lean_to.depth)
			else:
				b.x0 -= int(house_plan.lean_to.depth)
		if not house_plan.wing.is_empty():
			b.z1 += int(house_plan.wing.depth) * house_plan.bay
	return b


## The front door's centre column (x) and the street line in front of its steps (z); the village path
## starts there. The reference: (181, 172).
func door_front() -> Vector2i:
	var db := maxi(0, house_plan.door_bay())
	var a := house_lot.x + db * house_plan.bay + 2
	var b := a + house_plan.bay - 3
	var steps := 12 if house_plan.v2 else 4
	return Vector2i((a + b + 1) / 2, house_lot.y + house_plan.length_z() + steps + 1)


static func sstep(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func vnoise(x: float, z: float, s: int) -> float:
	return VoxelVolume.value_noise(x, z, s)


static func vhash(x: int, y: int, z: int) -> float:
	return VoxelVolume.hash3(x, y, z)


func build() -> void:
	if house_plan.v2:
		# The path from the door to the camp starts at this house's door (the reference starts at (181, 172)).
		paths = paths.duplicate()
		var p0: Array = (paths[0] as Array).duplicate()
		p0[0] = Vector2(door_front())
		paths[0] = p0
	volume.create(Vector3i(nx, ny, nz))
	pal.apply_to(volume)
	_terrain()
	_house()
	for t in [[52, 104, 52, &"leaf"], [262, 128, 46, &"autumn"], [284, 262, 50, &"leaf"], [34, 286, 44, &"leaf"], [232, 44, 48, &"leaf"], [80, 36, 40, &"leaf"]]:
		_tree(t[0], t[1], t[2], t[3])
	for r in [[120, 150, 9], [220, 190, 7], [60, 200, 11], [290, 180, 8], [150, 40, 10], [30, 150, 6], [205, 290, 9]]:
		_blob(r[0], gh(r[0], r[1]) + r[2] * 0.35, r[1], r[2] * 1.2, r[2] * 0.8, r[2], &"stone", 0.4)
	_fence()
	_camp_props()
	_dressing()


func gh(x: float, z: float) -> int:
	return ground[clampi(int(z), 0, nz - 1) * nx + clampi(int(x), 0, nx - 1)]


func _put(x: int, y: int, z: int, id: int) -> void:
	volume.set_voxel(x, y, z, id)


func _box(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, fill: Variant) -> void:
	if fill is int:
		volume.fill_box(Vector3i(x0, y0, z0), Vector3i(x1, y1, z1), fill)
		return
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				_put(x, y, z, pal.pick(fill, x, y, z) if fill is StringName else (fill as Callable).call(x, y, z))


func _blob(cx: float, cy: float, cz: float, rx: float, ry: float, rz: float, group: StringName, rough := 0.25) -> void:
	for y in range(floori(cy - ry - 2), int(cy + ry + 2) + 1):
		var dy := (y - cy) / ry
		var shade_y := y + (3 if (y - cy) > ry * 0.3 else 0)
		for z in range(floori(cz - rz - 2), int(cz + rz + 2) + 1):
			var dz := (z - cz) / rz
			for x in range(floori(cx - rx - 2), int(cx + rx + 2) + 1):
				var dx := (x - cx) / rx
				var d := dx * dx + dy * dy + dz * dz
				if d < 1.0 - rough * vnoise(x / 4.0 + y / 5.0, z / 4.0, 11):
					_put(x, y, z, pal.ppick(group, x, shade_y, z, 4.0))


# ---------- terrain ----------

static func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func dist_path(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := 1e9
	for pts: Array in paths:
		for i in pts.size() - 1:
			d = minf(d, _dist_seg(p, pts[i], pts[i + 1]))
	return d


static func _pond_dist(x: float, z: float) -> float:
	return Vector2(x - POND.x, (z - POND.y) * 1.25).length()


static func base_h(x: float, z: float) -> float:
	return 40.0 + 22.0 * VoxelVolume.fbm(x / 110.0, z / 110.0, 1) + 7.0 * VoxelVolume.fbm(x / 34.0, z / 34.0, 5)


## Northern cliff plateau. sharp < 1 narrows the slope toward a sheer face.
static func cliff_h(x: float, z: float, sharp := 1.0) -> float:
	var edge := 82.0 + 14.0 * VoxelVolume.fbm(x / 40.0, 3.0, 9)
	return 40.0 * sstep(edge + 6.0 * sharp, edge - 4.0 * sharp, z)


static func raw_h(x: float, z: float) -> float:
	return base_h(x, z) + cliff_h(x, z) - 30.0 * sstep(62.0, 14.0, _pond_dist(x, z))  # pond basin


## Terrain height before the cottage pad, camp and paths. Larger worlds override this.
func height(x: float, z: float) -> float:
	return raw_h(x, z)


## Last word on a column's height (after pad, camp and paths); larger worlds carve here.
func _final_height(_x: int, _z: int, h: float) -> float:
	return h


## Surface material for a column (0 grass 1 path 2 sand 3 dirt 4 stone; larger worlds add more).
func _material(x: int, z: int, h: int, slope: int, dp: float) -> int:
	if slope >= 5:
		return 4
	if slope >= 3:
		return 3
	if _pond_dist(x, z) < 70.0 and h <= WL + 3:
		return 2
	if dp < 4.2:
		return 1
	return 0


## Top voxel of a column for a material.
func _surface_voxel(m: int, x: int, y: int, z: int) -> int:
	match m:
		0: return pal.ppick(&"grass", x, y, z, 9.0)
		1: return pal.ppick(&"path", x, y, z, 4.0)
		2: return pal.ppick(&"sand", x, y, z)
		3: return pal.ppick(&"dirt", x, y, z, 5.0)
	return pal.ppick(&"stone", x, y, z, 5.0)


## Voxels just under the surface (depth 1..3).
func _subsurface_voxel(m: int, x: int, y: int, z: int) -> int:
	return pal.pick(&"sand" if m == 2 else &"dirt", x, y, z)


func _terrain() -> void:
	ground.resize(nx * nz)
	mat.resize(nx * nz)
	var hb := house_box()
	pad_h = roundi(raw_h((hb.x0 + hb.x1) / 2, (hb.z0 + hb.z1) / 2))   # the house box's centre: (172, 142) for the reference
	var camp_h := roundi(raw_h(CAMP.x, CAMP.y))
	var dpath := PackedFloat32Array()
	dpath.resize(nx * nz)
	# Pass 1: heights, one row per task (each task fills its own row arrays).
	var hrows := []
	var drows := []
	hrows.resize(nz)
	drows.resize(nz)
	var row_heights := func(z: int) -> void:
		var hr := PackedInt32Array()
		var dr := PackedFloat32Array()
		hr.resize(nx)
		dr.resize(nx)
		for x in nx:
			var h := height(x, z)
			var dx := maxf(maxf(int(hb.x0) - 12 - x, 0.0), x - int(hb.x1) - 12)
			var dz := maxf(maxf(int(hb.z0) - 12 - z, 0.0), z - int(hb.z1) - 12)
			var pad := 1.0 - sstep(0.0, 22.0, Vector2(dx, dz).length())
			h += (pad_h - h) * pad
			h += (camp_h - h) * (1.0 - sstep(10.0, 26.0, Vector2(x, z).distance_to(CAMP)))  # level camp ground
			var dp := dist_path(x, z)
			dr[x] = dp
			if dp < 9.0:
				h -= 0.6 * sstep(9.0, 3.0, dp)
			hr[x] = maxi(4, roundi(_final_height(x, z, h)))
		hrows[z] = hr
		drows[z] = dr
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(row_heights, nz))
	for z in nz:
		var hr: PackedInt32Array = hrows[z]
		var dr: PackedFloat32Array = drows[z]
		for x in nx:
			ground[z * nx + x] = hr[x]
			dpath[z * nx + x] = dr[x]

	# Pass 2: materials and painting. Hidden interior is one solid fill; only visible voxels get painted.
	var stone: int = pal.groups[&"stone"][0]
	var mrows := []
	mrows.resize(nz)
	var row_paint := func(z: int) -> void:
		var mr := PackedByteArray()
		mr.resize(nx)
		for x in nx:
			var i := z * nx + x
			var h := ground[i]
			var slope := 0
			var low := h
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var xx := x + o.x
				var zz := z + o.y
				var nh := 0
				if xx >= 0 and zz >= 0 and xx < nx and zz < nz:
					nh = ground[zz * nx + xx]
				slope = maxi(slope, absi(h - ground[clampi(zz, 0, nz - 1) * nx + clampi(xx, 0, nx - 1)]))
				low = mini(low, nh)
			var m := _material(x, z, h, slope, dpath[i] + 1.5 * vhash(x, 2, z))
			mr[x] = m
			var paint_from := maxi(0, low - 1)
			if paint_from > 0:
				volume.fill_column(x, z, 0, paint_from - 1, stone)
			for y in range(paint_from, h + 1):
				var depth := h - y
				var p: int
				if depth == 0:
					p = _surface_voxel(m, x, y, z)
				elif depth < 4 and m != 4:
					p = _subsurface_voxel(m, x, y, z)
				else:
					var band := int((y + 3.0 * vnoise(x / 14.0, z / 14.0, 4)) / 6.0)
					band -= int(band / 4.0) * 4
					p = pal.pick(&"strata" if band == 1 else (&"dstone" if band == 3 else &"stone"), x, y, z)
				volume.set_voxel(x, y, z, p)
		mrows[z] = mr
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(row_paint, nz))
	for z in nz:
		var mr: PackedByteArray = mrows[z]
		for x in nx:
			mat[z * nx + x] = mr[x]


# ---------- cottage ----------

func _house() -> void:
	var cottage := CottageBuilder.new(volume, pal, house_plan, Vector3i(house_lot.x, pad_h + 1, house_lot.y))
	cottage.build()
	anchors.merge(cottage.anchors, true)
	if house_plan.v2:
		anchors[&"house"] = cottage.anchors.duplicate()   # interior lights, doors, stairs (the region reuses some keys)


# ---------- nature + props ----------

func _tree(x: int, z: int, h: int, leaves: StringName) -> void:
	var y0 := gh(x, z)
	for y in range(y0 - 3, y0 + h):
		var r := 4 if y < y0 + 5 else 3
		for oz in range(-r, r + 1):
			for ox in range(-r, r + 1):
				if ox * ox + oz * oz <= r * r - (2 if vhash(ox, y, oz) > 0.7 else 0):
					_put(x + ox, y, z + oz, pal.pick(&"trunk", x + ox, y, z + oz))
	for bd in [Vector2(1, 0), Vector2(-1, 0.4), Vector2(0.2, -1)]:
		for t in 9:
			var y := y0 + h - 8 + (t >> 1)
			for k in 2:
				_put(x + roundi(bd.x * t), y + k, z + roundi(bd.y * t), pal.pick(&"trunk", x, y, z))
	_blob(x, y0 + h + 4, z, 20, 13, 20, leaves)
	_blob(x + 12, y0 + h - 4, z + 5, 12, 9, 12, leaves)
	_blob(x - 11, y0 + h - 2, z - 6, 13, 9, 12, leaves)
	_blob(x - 2, y0 + h + 14, z + 3, 12, 8, 12, leaves)


func _fence() -> void:
	for i in 9:
		var x := 206 + i * 12
		var z := 202 + roundi(i * 2.8)
		var y := gh(x, z)
		_box(x, y + 1, z, x + 1, y + 14, z + 1, &"wood")
		if i < 8:
			for ry in [6, 11]:
				for t in 12:
					_put(x + t, y + ry, z + roundi(t * 0.23), pal.pick(&"plank", x + t, ry, z))


func _camp_props() -> void:
	var fire := Vector3i(int(CAMP.x), gh(CAMP.x, CAMP.y), int(CAMP.y))
	anchors[&"fire"] = fire
	for a in 10:  # stone ring
		var x := fire.x + roundi(cos(a / 10.0 * TAU) * 7)
		var z := fire.z + roundi(sin(a / 10.0 * TAU) * 7)
		_blob(x, fire.y + 1, z, 2.2, 1.8, 2.2, &"stone", 0.2)
	for t in range(-5, 6):  # crossed logs
		_put(fire.x + t, fire.y + 1, fire.z + roundi(t * 0.3), pal.pick(&"trunk", t, 1, 0))
		_put(fire.x + roundi(t * 0.3), fire.y + 2, fire.z + t, pal.pick(&"trunk", t, 2, 1))
	var bench_y := gh(fire.x - 16, fire.z)
	for t in range(-10, 11):  # log bench, west of the fire
		for o in [Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 0), Vector2i(2, 1), Vector2i(3, 0)]:
			_put(fire.x - 16 + o.y + roundi(t * 0.15), bench_y + o.x, fire.z + t, pal.pick(&"trunk", t, o.x, o.y))
	# barrel (by the house's east end: (212, 170) for the reference box)
	var hb := house_box()
	var bx: int = hb.x1 + 7
	var bz: int = hb.z1 + 3
	var by := gh(bx, bz)
	for y in range(1, 14):
		var r := 4.0 if (y == 1 or y == 13) else (5.0 if (y > 3 and y < 11) else 4.6)
		for oz in range(-6, 7):
			for ox in range(-6, 7):
				if ox * ox + oz * oz <= r * r:
					_put(bx + ox, by + y, bz + oz, pal.pick(&"iron" if (y == 3 or y == 10) else &"plank", ox, y, oz))
	# crates (against the east end: x 209..218, z 154..163 for the reference box)
	var p := pad_h
	var cx: int = hb.x1 + 4
	var cz: int = hb.z1 - 13
	_box(cx, p + 1, cz, cx + 9, p + 10, cz + 9, func(x: int, y: int, z: int) -> int:
		var edge := x == cx or x == cx + 9 or y == p + 1 or y == p + 10 or z == cz or z == cz + 9
		return pal.pick(&"wood" if edge else &"plank", x, y, z))
	_box(cx + 2, p + 11, cz + 1, cx + 9, p + 17, cz + 7, func(x: int, y: int, z: int) -> int:
		var edge := x == cx + 2 or x == cx + 9 or y == p + 11 or y == p + 17
		return pal.pick(&"wood" if edge else &"plank", x, y, z))


func _dressing() -> void:
	for i in 9:  # lily pads
		var a := vhash(i, 1, 1) * TAU
		var r := 8.0 + vhash(i, 2, 2) * 22.0
		var x := roundi(POND.x + cos(a) * r)
		var z := roundi(POND.y + sin(a) * r)
		if gh(x, z) < WL - 1:
			for oz in range(-2, 3):
				for ox in range(-2, 3):
					if ox * ox + oz * oz <= 5 and not (ox > 0 and oz == 0):
						_put(x + ox, WL + 1, z + oz, pal.pick(&"lily", ox, 0, oz))
	var row := func(z: int) -> void:
		for x in nx:
			var i := z * nx + x
			var h := ground[i]
			var m := mat[i]
			var r := vhash(x, 77, z)
			if m == 2 and h >= WL - 1 and h <= WL + 2 and r < 0.06:  # reeds at the waterline
				var t := 6 + int(vhash(x, 3, z) * 10)
				for y in range(1, t + 1):
					volume.set_voxel(x, h + y, z, pal.pick(&"reed", x, y, z))
			if m != 0 or volume.get_voxel(x, h + 1, z) != 0:
				continue
			var meadow := vnoise(x / 26.0, z / 26.0, 21)
			var bloom := sstep(0.72, 0.86, vnoise(x / 16.0, z / 16.0, 33))  # flowers only in a few patches
			if r < 0.012 + meadow * 0.03:
				var t := 1 + int(vhash(x, 9, z) * 3)
				for y in range(1, t + 1):
					volume.set_voxel(x, h + y, z, pal.ppick(&"tuft", x, y, z, 5.0))
			elif bloom > 0.0 and r > 1.0 - 0.05 * bloom:
				volume.set_voxel(x, h + 1, z, pal.pick(&"tuft", x, 1, z))
				var fl: Array = pal.groups[&"flower"]
				volume.set_voxel(x, h + 2, z, fl[int(vnoise(x / 40.0, z / 40.0, 31) * 3.99)])
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(row, nz))


## The villager is built by VillagerBuilder (Barony-style sculpted parts) from an NpcLook.
func build_villager(look: NpcLook = null) -> VoxelVolume:
	return VillagerBuilder.new(pal, look).build()
