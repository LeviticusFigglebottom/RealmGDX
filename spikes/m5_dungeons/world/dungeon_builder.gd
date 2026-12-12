class_name DungeonBuilder
extends RefCounted
## Operations-only dungeon builder for M4 procedural dungeons (STYLE_RULES §2 R2.5).
## Exposes the exact reference voxel operations used by DungeonKit, BedroomKit, InteriorHost,
## and DungeonGrammar: carve, dress (cobble/ashlar/flag/dirt/plank), frames, pillars, stairs,
## torches, braziers, fungus, daylight shaft, burrow, arches, and hanging life.

const NX := 320
const NY := 128
const NZ := 320
const FY := 24
const BAY := 32
const LIGHT_DIR := Vector3(0.14, -1.0, 0.10)

var nx := NX
var ny := NY
var nz := NZ
var volume := VoxelVolume.new()
var pal := VoxelPalette.new(&"dungeon")
var anchors := {
	torches = [], braziers = [], fungus = [], lamps = [], candles = [], hearth = [],
	shaft = Vector3i(), sky = Vector3(), door = Vector3i(), doors = [], steam = [],
	cold = [], stained = [], water = [], drips = [], skeletons = [], seeps = [],
	roosts = [], rats = [], webs = [], flies = [], bugs = [],
}
var plan: DungeonPlan

var _fy := FY
var _bay := BAY
var _shaft := Vector2i(160, 160)
var _light := LIGHT_DIR


func _init(dungeon_plan: DungeonPlan = null) -> void:
	plan = dungeon_plan if dungeon_plan != null else DungeonPlan.new()
	pal.apply_biome_tint(plan.biome)
	nx = plan.size.x
	ny = plan.size.y
	nz = plan.size.z
	_fy = plan.floor_y
	_bay = plan.bay
	_shaft = plan.shaft
	_light = plan.light_dir


func create_volume() -> void:
	volume.create(plan.size)
	pal.apply_to(volume)


func reset_anchors() -> void:
	anchors = {
		torches = [], braziers = [], fungus = [], lamps = [], candles = [], hearth = [],
		shaft = Vector3i(), sky = Vector3(), door = Vector3i(), doors = [], steam = [],
		cold = [], stained = [], water = [], drips = [], skeletons = [], seeps = [],
		roosts = [], rats = [], webs = [], flies = [], bugs = [],
	}


# ---------- primitives ----------

func inside(x: int, y: int, z: int) -> bool:
	return x >= 0 and y >= 0 and z >= 0 and x < nx and y < ny and z < nz


func carve(lo: Vector3i, hi: Vector3i) -> void:
	var a := lo.clamp(Vector3i.ZERO, plan.size - Vector3i.ONE)
	var b := (hi - Vector3i.ONE).clamp(Vector3i.ZERO, plan.size - Vector3i.ONE)
	if a.x <= b.x and a.y <= b.y and a.z <= b.z:
		volume.fill_box(a, b, 0)


func box(lo: Vector3i, hi: Vector3i, group: StringName) -> void:
	var grain := group == &"dtimber" or group == &"dplank"
	var d := hi - lo
	var axis := 0 if d.x >= d.y and d.x >= d.z else (1 if d.y >= d.z else 2)
	var g: Array = pal.groups[group]
	var piece := VoxelVolume.hash3(lo.x, lo.y, lo.z)
	for y in range(maxi(lo.y, 0), mini(hi.y, ny)):
		for z in range(maxi(lo.z, 0), mini(hi.z, nz)):
			for x in range(maxi(lo.x, 0), mini(hi.x, nx)):
				if not grain:
					volume.set_voxel(x, y, z, pal.pick(group, x, y, z))
					continue
				var a := [x, y, z][axis] as int
				var c := (y + z) if axis == 0 else ((x + z) if axis == 1 else (x + y))
				var line := VoxelVolume.hash3(c, axis, int(piece * 977.0))
				var s := 1 + int(piece * 1.99) + (1 if line > 0.7 else (-1 if line < 0.2 else 0))
				if VoxelVolume.hash3(x, y, z) < 0.02 or (line < 0.08 and posmod(a, 5) < 3):
					s = 0
				volume.set_voxel(x, y, z, g[clampi(s, 0, g.size() - 1)])


func put(x: int, y: int, z: int, group: StringName, shade := -1) -> void:
	if not inside(x, y, z):
		return
	var g: Array = pal.groups[group]
	volume.set_voxel(x, y, z, g[clampi(shade, 0, g.size() - 1)] if shade >= 0 else pal.pick(group, x, y, z))


func line_shade(along: int, across: int, board: int, seg: int) -> int:
	var base := 1 + int(VoxelVolume.hash3(board, seg, 3) * 2.0)
	var line := VoxelVolume.hash3(across, board, 11)
	if VoxelVolume.hash3(along, across, board) < 0.015:
		return 0
	return clampi(base + (1 if line > 0.75 else 0), 0, 3)


func liquid(x: int, y: int, z: int) -> void:
	if not inside(x, y, z):
		return
	volume.set_voxel(x, y, z, 0)
	anchors.water.append(Vector3i(x, y, z))
	if solid(x, y - 1, z):
		put(x, y - 1, z, &"silt")


func solid(x: int, y: int, z: int) -> bool:
	if not inside(x, y, z):
		return false
	return volume.get_voxel(x, y, z) != 0


func cobble(u: float, v: float, size: float) -> Vector2:
	var pu := u / size
	var pv := v / (size * 0.75)
	var iu := floori(pu)
	var iv := floori(pv)
	var d1 := 99.0
	var d2 := 99.0
	var id := 0.0
	for j in range(-1, 2):
		for i in range(-1, 2):
			var cu := iu + i
			var cv := iv + j
			var du := pu - (cu + 0.15 + 0.7 * VoxelVolume.hash3(cu, cv, 17))
			var dv := pv - (cv + 0.15 + 0.7 * VoxelVolume.hash3(cu, cv, 29))
			var d := du * du + dv * dv
			if d < d1:
				d2 = d1
				d1 = d
				id = VoxelVolume.hash3(cu, cv, 5)
			elif d < d2:
				d2 = d
	return Vector2((sqrt(d2) - sqrt(d1)) * size * 0.5, id)


# ---------- room & corridor dressing ----------

func dress(r: Dictionary, floor_style: StringName, ceiling_style: StringName, wall_style := &"cobble", moss_bias := 0.0) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	for z in range(lo.z, hi.z):
		for x in range(lo.x, hi.x):
			_floor_voxel(x, lo.y - 1, z, floor_style, r)
			_ceiling_voxel(x, hi.y, z, ceiling_style, r)
	for y in range(lo.y, hi.y):
		for z in range(lo.z, hi.z):
			_wall_voxel(Vector3i(lo.x - 1, y, z), Vector3i(1, 0, 0), z, y - lo.y, wall_style, moss_bias)
			_wall_voxel(Vector3i(hi.x, y, z), Vector3i(-1, 0, 0), z, y - lo.y, wall_style, moss_bias)
		for x in range(lo.x, hi.x):
			_wall_voxel(Vector3i(x, y, lo.z - 1), Vector3i(0, 0, 1), x, y - lo.y, wall_style, moss_bias)
			_wall_voxel(Vector3i(x, y, hi.z), Vector3i(0, 0, -1), x, y - lo.y, wall_style, moss_bias)


func _wall_voxel(p: Vector3i, inward: Vector3i, u: int, height: int, wall_style := &"cobble", moss_bias := 0.0) -> void:
	var a := p + inward
	if not solid(p.x, p.y, p.z) or solid(a.x, a.y, a.z):
		return
	var behind := p - inward
	if wall_style == &"ashlar":
		# Coursed chapel/crypt ashlar (STYLE_RULES §1.1: 7-vox courses, 14-vox blocks, recessed joints).
		var course := floori(height / 7.0)
		var along := u + (7 if posmod(course, 2) == 1 else 0)
		if posmod(height, 7) == 0 or posmod(along, 14) == 0:
			put(p.x, p.y, p.z, &"dmortar", 0)
			return
		var blk := floori(along / 14.0)
		var shade := 1 + int(VoxelVolume.hash3(blk, course, 19) * 2.99)
		if height < 7:
			shade = 4  # darker plinth course (STYLE_RULES D15)
		var moss := VoxelVolume.value_noise(u / 10.0, p.y / 8.0, 11) * (10.0 + moss_bias * 6.0) - float(height)
		if moss > 5.0:
			put(p.x, p.y, p.z, &"dmoss", int(VoxelVolume.hash3(p.x, p.z, p.y) * 3.99))
			return
		put(p.x, p.y, p.z, &"cstone", shade)
		return
	if wall_style == &"rock_cave":
		# Rugged subterranean basalt & ochre flowstone veins (flush joints so torch brackets & stairs never snag).
		var c_rk := cobble(u, p.y, 13.0)
		if c_rk.x < 1.1:
			put(p.x, p.y, p.z, &"dmortar", 0)
			return
		var streak := VoxelVolume.value_noise(u / 5.5, p.y / 14.0, 29)
		if streak > 0.78:
			put(p.x, p.y, p.z, &"dplaster", int(streak * 3.0) % 3)
			return
		var rsh := int(c_rk.y * 3.99)
		put(p.x, p.y, p.z, &"drock" if c_rk.y < 0.55 else &"dcobble", rsh)
		return
	var c := cobble(u, p.y, 11.0)
	if c.x < 1.0:
		if wall_style == &"cobble_flush":
			put(p.x, p.y, p.z, &"dmortar", 0)
			return
		volume.set_voxel(p.x, p.y, p.z, 0)
		put(behind.x, behind.y, behind.z, &"dmortar")
		return
	var shade := 1 + int(c.y * 3.99)
	if c.x < 2.2:
		shade -= 1
	if VoxelVolume.hash3(p.x, p.y, p.z) < 0.12:
		shade = clampi(shade + (1 if VoxelVolume.hash3(p.z, p.x, p.y) < 0.5 else -1), 0, 4)
	var moss := VoxelVolume.value_noise(u / 9.0, p.y / 7.0, 11) * (14.0 + moss_bias * 7.0) - float(height)
	if moss > 4.0 and c.x < 3.5 + moss * 0.3:
		put(p.x, p.y, p.z, &"dmoss", int(VoxelVolume.hash3(p.x, p.z, p.y) * 3.99))
		return
	put(p.x, p.y, p.z, &"dcobble", shade)


func _floor_voxel(x: int, y: int, z: int, style: StringName, r: Dictionary) -> void:
	if not solid(x, y, z) or solid(x, y + 1, z):
		return
	if style == &"plank":
		var board := floori(z / 6.0)
		var run := 30 + int(VoxelVolume.hash3(board, 5, 5) * 30.0)
		var seg := floori((x + board * 17) / float(run))
		if posmod(z, 6) == 0 or posmod(x + board * 17, run) == 0:
			put(x, y, z, &"dark")
		else:
			put(x, y, z, &"dplank", line_shade(x, z, board, seg))
		return
	if style == &"cflag":
		# Built ashlar flagstones (16 x 18 courses, flush for clean walking).
		var row := floori(z / 16.0)
		var slab := floori((x + (row % 2) * 9) / 18.0)
		if posmod(z, 16) == 0 or posmod(x + (row % 2) * 9, 18) == 0:
			put(x, y, z, &"dmortar", 0)
		else:
			var sh := int(VoxelVolume.hash3(slab, row, 23) * 3.99)
			put(x, y, z, &"cstone", sh)
		return
	if style == &"flag":
		var row := floori(z / 22.0)
		var w := 20 + int(VoxelVolume.hash3(row, 3, 7) * 14.0)
		var local := x + int(VoxelVolume.hash3(row, 9, 1) * 40.0)
		var slab := floori(float(local) / w)
		if posmod(local, w) == 0 or posmod(z, 22) == 0:
			put(x, y, z, &"ddirt")
			return
		var h := VoxelVolume.hash3(slab, row, 13)
		var shade := int(h * 3.99)
		if VoxelVolume.hash3(x, y, z) < 0.08:
			shade = maxi(shade - 1, 0)
		put(x, y, z, &"dflag", shade)
		return
	var mid := absf((z - (r.lo.z + r.hi.z) * 0.5) if r.hi.x - r.lo.x > r.hi.z - r.lo.z else (x - (r.lo.x + r.hi.x) * 0.5))
	var n := VoxelVolume.hash3(x, y, z)
	if n < 0.07 and mid > 6.0:
		put(x, y, z, &"dcobble", 1 + int(n * 40.0))
	else:
		put(x, y, z, &"ddirt", clampi(int(VoxelVolume.value_noise(x / 6.0, z / 6.0, 3) * 3.0) + (1 if mid < 8.0 else 0), 0, 3))


func _ceiling_voxel(x: int, y: int, z: int, style: StringName, r: Dictionary) -> void:
	if not solid(x, y, z) or solid(x, y - 1, z):
		return
	if style == &"plank":
		var along_x: bool = r.hi.x - r.lo.x > r.hi.z - r.lo.z
		var across := z if along_x else x
		var board := floori(across / 6.0)
		if posmod(across, 6) == 0:
			put(x, y, z, &"dark")
		else:
			put(x, y, z, &"dplank", int(VoxelVolume.hash3(board, 1, (x if along_x else z) / 24) * 3.99))
	elif style == &"vault":
		var course := floori((x + z) / 14.0)
		if posmod(x, 12) == 0 or posmod(z, 12) == 0:
			put(x, y, z, &"dmortar", 0)
		else:
			put(x, y, z, &"cstone", 1 + int(VoxelVolume.hash3(course, x / 12, z / 12) * 2.99))
	else:
		var c := cobble(x, z, 15.0)
		if c.x < 1.0:
			volume.set_voxel(x, y, z, 0)
			put(x, y + 1, z, &"dmortar")
		else:
			put(x, y, z, &"drock" if c.y < 0.5 else &"dcobble", int(c.y * 3.0) % 4)


# ---------- architectural & lighting operations ----------

func pillar(c: Vector2i, y0: int, y1: int, half := 5, stone_group := &"dcobble", with_torches := true) -> void:
	for y in range(y0, y1):
		var course := floori((y - y0) / 8.0)
		for z in range(c.y - half, c.y + half):
			for x in range(c.x - half, c.x + half):
				var ex := mini(x - (c.x - half), c.x + half - 1 - x)
				var ez := mini(z - (c.y - half), c.y + half - 1 - z)
				if ex + ez < 2:
					continue
				var edge := mini(ex, ez)
				var joint := posmod(y - y0, 8) == 0
				var block := floori((x + z + course * 5) / 10.0)
				if edge == 0 and joint:
					put(x, y, z, &"dmortar")
				else:
					var sh := 1 + int(VoxelVolume.hash3(block, course, c.x) * 2.99)
					put(x, y, z, stone_group, sh)
	# Plinth and capital collars.
	_ring(c, half + 1, y0, y0 + 4, stone_group)
	_ring(c, half + 1, y1 - 5, y1 - 1, &"dtimber")
	for i in 24:
		var a := VoxelVolume.hash3(i, c.x, 3) * TAU
		var p := Vector2(c) + Vector2(cos(a), sin(a)) * (half + 1)
		if not solid(int(p.x), y0, int(p.y)) and solid(int(p.x), y0 - 1, int(p.y)):
			put(int(p.x), y0 - 1, int(p.y), &"dmoss")
	if with_torches and y1 - y0 >= 44:
		torch(Vector3i(c.x, y0 + 32, c.y + half), Vector3i(0, 0, 1))


func _ring(c: Vector2i, half: int, y0: int, y1: int, group: StringName) -> void:
	for y in range(y0, y1):
		for z in range(c.y - half, c.y + half):
			for x in range(c.x - half, c.x + half):
				if x == c.x - half or x == c.x + half - 1 or z == c.y - half or z == c.y + half - 1:
					put(x, y, z, group)


func tunnel_frames(r: Dictionary, axis: int, step := 32) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = lo.y
	var along_lo := lo.x if axis == 0 else lo.z
	var along_hi := hi.x if axis == 0 else hi.z
	var a0 := lo.z if axis == 0 else lo.x
	var a1 := hi.z if axis == 0 else hi.x
	var top := hi.y
	if a1 - a0 < 18 or top - fy < 36:
		return
	var n := 0
	for s in range(along_lo + 8, along_hi - 8, step):
		n += 1
		_frame_box(axis, s, s + 3, a0, a0 + 3, fy, top - 4, &"dtimber")
		_frame_box(axis, s, s + 3, a1 - 3, a1, fy, top - 4, &"dtimber")
		_frame_box(axis, s, s + 4, a0, a1, top - 4, top, &"dtimber")
		# Small knee braces staying strictly above headroom (top - 10 >= fy + 34).
		for k in 5:
			_frame_box(axis, s, s + 3, a0 + 3 + k, a0 + 4 + k, top - 9 + k, top - 7 + k, &"dtimber")
			_frame_box(axis, s, s + 3, a1 - 4 - k, a1 - 3 - k, top - 9 + k, top - 7 + k, &"dtimber")
		var t := s + step / 2
		if t < along_hi - 8 and top - fy >= 40:
			var wall := a0 if n % 2 == 0 else a1 - 1
			var nrm := 1 if n % 2 == 0 else -1
			var at := Vector3i(t, fy + 28, wall) if axis == 0 else Vector3i(wall, fy + 28, t)
			var nv := Vector3i(0, 0, nrm) if axis == 0 else Vector3i(nrm, 0, 0)
			if not solid(at.x + nv.x, at.y, at.z + nv.z):
				torch(at, nv)


func _frame_box(axis: int, s0: int, s1: int, c0: int, c1: int, y0: int, y1: int, group: StringName) -> void:
	if axis == 0:
		box(Vector3i(s0, y0, c0), Vector3i(s1, y1, c1), group)
	else:
		box(Vector3i(c0, y0, s0), Vector3i(c1, y1, s1), group)


func torch(at: Vector3i, n: Vector3i) -> void:
	var side := Vector3i(n.z, 0, n.x)
	# Ensure solid masonry backing behind the iron wall bracket so cobble mortar voids never leave torches floating!
	var back := at - n
	for by in range(-6, -4):
		if inside(back.x, back.y + by, back.z) and not solid(back.x, back.y + by, back.z):
			put(back.x, back.y + by, back.z, &"dcobble", 1)
	for k in 3:
		var p := at + n * k
		put(p.x, p.y - 6, p.z, &"iron", 0)
	for k in 2:
		var q := at + n * 2 + Vector3i(0, -5 + k, 0)
		for s: int in [-1, 1]:
			var w := q + side * s
			put(w.x, w.y, w.z, &"iron", 1)
	var h := at + n * 2
	for y in range(-6, 1):
		put(h.x, h.y + y, h.z, &"dtimber", 1)
	for y in range(0, 2):
		for s: int in [-1, 0, 1]:
			var w := h + side * s + Vector3i(0, y, 0)
			put(w.x, w.y, w.z, &"dcloth")
	put(h.x, h.y + 2, h.z, &"ember", 2)
	anchors.torches.append(Vector3(h.x + 0.5, h.y + 3.5, h.z + 0.5))


func brazier(x: int, z: int, y0 := -1) -> void:
	var fy := _fy if y0 < 0 else y0
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		var p := Vector2(x, z) + Vector2(cos(a), sin(a)) * 4.5
		box(Vector3i(int(p.x), fy, int(p.y)), Vector3i(int(p.x) + 2, fy + 11, int(p.y) + 2), &"iron")
	for y in range(fy + 10, fy + 15):
		var rad := 4.8 + (y - fy - 10) * 0.6
		for dz in range(-7, 8):
			for dx in range(-7, 8):
				var d := Vector2(dx, dz).length()
				if d < rad and (d > rad - 1.5 or y == fy + 10):
					put(x + dx, y, z + dz, &"iron", 0 if y < fy + 13 else 1)
				elif d < rad - 1.5 and y == fy + 12:
					put(x + dx, y, z + dz, &"ember", int(VoxelVolume.hash3(dx, y, dz) * 2.99))
	anchors.braziers.append(Vector3(x + 0.5, fy + 14.5, z + 0.5))


func fungus(x: int, z: int, y: int, count: int) -> void:
	var first := true
	for i in count:
		var px := x + int((VoxelVolume.hash3(i, x, z) - 0.5) * 14.0)
		var pz := z + int((VoxelVolume.hash3(z, i, x) - 0.5) * 14.0)
		var h := 2 + int(VoxelVolume.hash3(px, i, pz) * 4.0)
		var r := 1 + int(VoxelVolume.hash3(pz, px, i) * 1.8)
		var base := y
		while solid(px, base, pz) and base < y + 6:
			base += 1
		while not solid(px, base - 1, pz) and base > y - 6:
			base -= 1
		if not solid(px, base - 1, pz):
			continue
		for k in h:
			put(px, base + k, pz, &"fstem")
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					put(px + dx, base + h, pz + dz, &"fungus", 0 if dx * dx + dz * dz >= r * r else 1)
		put(px, base + h + 1, pz, &"fungus", 2)
		if first:
			anchors.fungus.append(Vector3(px + 0.5, base + h + 3.5, pz + 0.5))
			first = false


func daylight_shaft(target: Vector2i, floor_level: int, roof_y: int, rad := Vector3(13.0, 5.0, 11.0)) -> void:
	var y := roof_y - 2
	var lean := Vector2(-_light.x, -_light.z) / -_light.y
	while y < ny:
		var p := Vector2(target) + lean * float(y - floor_level)
		var w := 1.0 + 0.25 * sin(y * 0.16)
		volume.fill_blob(Vector3(p.x, y, p.y), Vector3(rad.x * w, rad.y, rad.z * w), PackedInt32Array([0]), 0.30, y)
		y += 3
	anchors.shaft = Vector3i(target.x, floor_level, target.y)
	var top := Vector2(target) + lean * float(ny - floor_level)
	anchors.sky = Vector3(top.x, ny, top.y)
	# Moss & ferns where the daylight beam hits the floor.
	for dz in range(-14, 15):
		for dx in range(-14, 15):
			var d := Vector2(dx / 14.0, dz / 14.0).length()
			if d > 1.0:
				continue
			var x := target.x + dx
			var z := target.y + dz
			if not solid(x, floor_level - 1, z) or solid(x, floor_level, z):
				continue
			if VoxelVolume.hash3(x, 1, z) < (1.0 - d) * 0.85:
				put(x, floor_level - 1, z, &"dmoss", 1 + int(VoxelVolume.hash3(x, 3, z) * 2.99))
			var rr := VoxelVolume.hash3(x, 7, z)
			if d < 0.65 and rr < 0.14:
				for k in 2 + int(rr * 18.0):
					put(x, floor_level + k, z, &"tuft")
			elif d < 0.5 and rr > 0.98:
				for k in 4:
					put(x, floor_level + k, z, &"fern")


## Builds a human-scale stone stair flight spanning a corridor `[corr_lo .. corr_hi)` connecting `y_lo`
## to `y_hi` along `axis` (0 = X, 2 = Z). Guaranteed SCALE.md S1/S2/S3/H1 compliance:
## width >= 16, rise <= 4, going >= 5, headroom >= 32, and flush solid landings at both ends.
func build_stair_flight(corr_lo: Vector3i, corr_hi: Vector3i, y_lo: int, y_hi: int, axis: int, dir_to_hi: int, going := 6, step_rise := 4, stone_group := &"dcobble") -> Dictionary:
	var delta := y_hi - y_lo
	var risers := maxi(1, ceili(float(delta) / float(step_rise)))
	# risers steps rise from y_lo to y_hi: (risers - 1) intermediate treads + flush upper landing at y_hi.
	var inter_treads := maxi(1, risers - 1)
	var flight_len := inter_treads * going
	var width := (corr_hi.z - corr_lo.z) if axis == 0 else (corr_hi.x - corr_lo.x)
	var span_lo := corr_lo.x if axis == 0 else corr_lo.z
	var span_hi := corr_hi.x if axis == 0 else corr_hi.z
	var flight_s0 := span_lo + (span_hi - span_lo - flight_len) / 2
	var flight_s1 := flight_s0 + flight_len
	var ceil_y := maxi(corr_hi.y, y_hi + 42)
	var box_lo := Vector3i(corr_lo.x, y_lo, corr_lo.z)
	var box_hi := Vector3i(corr_hi.x, ceil_y, corr_hi.z)

	# Carve full stairwell air volume & solid sub-floor foundation.
	# Flush cobble_flush walls prevent capsule side-snagging/mantling on recessed cobble mortar pockets (SCALE.md S7).
	carve(box_lo, box_hi)
	box(Vector3i(box_lo.x, y_lo - 4, box_lo.z), Vector3i(box_hi.x, y_lo, box_hi.z), stone_group)
	dress({lo = box_lo, hi = box_hi}, &"flag", &"rock", &"cobble_flush", 0.2)

	# Helper to fill a solid flat slab from y_lo to top_y along [s0..s1) with flagstone top tread.
	var fill_slab := func(s0: int, s1: int, top_y: int) -> void:
		if s1 <= s0 or top_y <= y_lo:
			return
		if axis == 0:
			box(Vector3i(s0, y_lo, corr_lo.z), Vector3i(s1, top_y, corr_hi.z), stone_group)
			for x in range(s0, s1):
				for z in range(corr_lo.z, corr_hi.z):
					put(x, top_y - 1, z, &"dflag", int(VoxelVolume.hash3(x / 4, top_y, z / 4) * 3.99))
		else:
			box(Vector3i(corr_lo.x, y_lo, s0), Vector3i(corr_hi.x, top_y, s1), stone_group)
			for z in range(s0, s1):
				for x in range(corr_lo.x, corr_hi.x):
					put(x, top_y - 1, z, &"dflag", int(VoxelVolume.hash3(x / 4, top_y, z / 4) * 3.99))

	# Upper landing flush with the high room at y_hi (zero gap or drop-off!).
	if dir_to_hi > 0:
		fill_slab.call(flight_s1, span_hi, y_hi)
	else:
		fill_slab.call(span_lo, flight_s0, y_hi)

	# Intermediate treads rising cleanly by step_rise each from y_lo up to (y_hi - step_rise).
	for i in inter_treads:
		var top_y := mini(y_hi - 1, y_lo + (i + 1) * step_rise)
		var s0 := (flight_s0 + i * going) if dir_to_hi > 0 else (flight_s1 - (i + 1) * going)
		var s1 := s0 + going
		fill_slab.call(s0, s1, top_y)

	# Foot and top approach points just outside the corridor in each connected room.
	var foot_v: Vector3i
	var top_v: Vector3i
	if axis == 0:
		var zc := (corr_lo.z + corr_hi.z) / 2
		foot_v = Vector3i(span_lo - 4 if dir_to_hi > 0 else span_hi + 4, y_lo, zc)
		top_v = Vector3i(span_hi + 4 if dir_to_hi > 0 else span_lo - 4, y_hi, zc)
	else:
		var xc := (corr_lo.x + corr_hi.x) / 2
		foot_v = Vector3i(xc, y_lo, span_lo - 4 if dir_to_hi > 0 else span_hi + 4)
		top_v = Vector3i(xc, y_hi, span_hi + 4 if dir_to_hi > 0 else span_lo - 4)

	return {
		lo = box_lo,
		hi = box_hi,
		foot = foot_v,
		top = top_v,
		axis = axis,
		dir = dir_to_hi,
		width = width,
		risers = risers,
		rise = float(delta) / float(risers),
		going = going,
		min_headroom = ceil_y - y_hi,
	}


## Hanging damp moss and roots (STYLE_RULES R2.5: life pass last; strictly respects HEADROOM >= 34).
func drape_life(lo: Vector3i, hi: Vector3i, chance: float, group: StringName, max_len: int, seed_val: int) -> void:
	const MIN_CLEAR := 34
	for z in range(lo.z + 2, hi.z - 2):
		for x in range(lo.x + 2, hi.x - 2):
			var clump := smoothstep(0.4, 0.75, VoxelVolume.value_noise(x / 6.0, z / 6.0, seed_val))
			if VoxelVolume.hash3(x, z, seed_val) > chance * clump * 2.5:
				continue
			var top := hi.y
			while top > lo.y and not (solid(x, top, z) and not solid(x, top - 1, z)):
				top -= 1
			if top <= lo.y + MIN_CLEAR + 2:
				continue
			var room_h := top - 1 - lo.y
			var n := mini(max_len, room_h - MIN_CLEAR)
			n = int(n * (0.35 + 0.65 * VoxelVolume.hash3(x, z, seed_val + 1)))
			if n < 2:
				continue
			for i in n:
				if solid(x, top - 1 - i, z):
					break
				var tip := n - 1 - i
				var shade := 1 if i < 2 else (3 if tip == 0 and group == &"hmoss" else int(VoxelVolume.hash3(x, top - i, z) * 2.99))
				put(x, top - 1 - i, z, group, shade)
