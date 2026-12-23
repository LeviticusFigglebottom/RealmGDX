class_name DungeonBuilder
extends RefCounted
## Phase-1 dungeon test: an entrance tunnel framed like Barony's mines, a tall hall with a timber
## gallery and stairs, two great pillars, a crack in the roof that lets one shaft of daylight in,
## and a side tunnel that has caved in. It is built only from the operations the generator will use
## later: carve a room, dress its faces (cobble walls, flag or dirt floors, plank or rock ceilings),
## frame a tunnel, and place kit pieces (torches, braziers, fungus, rubble, stairs, gallery).

const NX := 640
const NY := 256
const NZ := 700
const FY := 48                     # floor level (voxels); the undercroft (cellar, drains) lies below it
const BAY := 32                    # one Barony tile, 2 m: tunnel frames stand a bay apart
const HALL := {lo = Vector3i(160, FY, 100), hi = Vector3i(400, FY + 168, 300)}
const TUNNEL_A := {lo = Vector3i(8, FY, 240), hi = Vector3i(160, FY + 56, 288)}     # entrance, runs along x
const TUNNEL_B := {lo = Vector3i(252, FY, 300), hi = Vector3i(300, FY + 56, 376)}   # caved in, runs along z
const TUNNEL_C := {lo = Vector3i(176, FY, 300), hi = Vector3i(224, FY + 56, 392)}   # down to the inn, along z
const TUNNEL_B2 := {lo = Vector3i(300, FY, 340), hi = Vector3i(398, FY + 48, 376)}  # past the cave-in, east; its floor has fallen in
const CRAWL := {lo = Vector3i(384, FY, 376), hi = Vector3i(398, FY + 18, 512)}      # crouch-crawl south to the prison's escape cell
const APPROACH := {lo = Vector3i(352, FY, 304), hi = Vector3i(436, FY + 48, 330)}   # behind the gaol arch in the hall's south wall, east to the guardroom door
const FLOOR_HOLE := {lo = Vector3i(324, 40, 340), hi = Vector3i(348, FY, 376)}      # B2's collapse, down into the drain
const HIGH := {lo = Vector3i(400, FY + 96, 264), hi = Vector3i(452, FY + 128, 288)}   # the high tunnel out of the hall's east wall
const GALLERY_Y := FY + 72         # walkway deck top
const GALLERY_D := 36              # walkway depth from the north wall
const SHAFT := Vector2i(318, 236)  # where the daylight lands on the hall floor
const LIGHT_DIR := Vector3(0.16, -1.0, 0.1)   # the daylight's direction (down the shaft); the scene aims its sun along it

var nx := NX
var ny := NY
var nz := NZ
var volume := VoxelVolume.new()
var pal := VoxelPalette.new(&"dungeon")
## torches / braziers / fungus: Arrays of Vector3 (voxel coords of the flame or glow); shaft: floor
## spot the daylight lands on; door: the entrance door's centre.
var anchors := {torches = [], braziers = [], fungus = [], lamps = [], candles = [], hearth = [], shaft = Vector3i(), sky = Vector3(), door = Vector3i(), trader = {}, innkeeper = {}, prisoner = {}, doors = [], steam = [], cold = [], stained = [], priest = {},
		water = [], drips = [], patrons = [], skeletons = [], seeps = [], roosts = [], rats = [], webs = [], flies = [], bugs = []}


## The plan this dungeon is built from (DungeonPlan.from_reference() = the Sunken Flagon, byte-for-byte).
var plan: DungeonPlan


# Plan scalars the operations read (reference: FY, BAY, GALLERY_Y, GALLERY_D, SHAFT, LIGHT_DIR).
var _fy := FY
var _bay := BAY
var _gallery_y := GALLERY_Y
var _gallery_d := GALLERY_D
var _shaft := SHAFT
var _light := LIGHT_DIR


func _init(dungeon_plan: DungeonPlan = null) -> void:
	plan = dungeon_plan if is_instance_valid(dungeon_plan) else DungeonPlan.from_reference()
	nx = plan.size.x
	ny = plan.size.y
	nz = plan.size.z
	_fy = plan.floor_y
	_bay = plan.bay
	_gallery_y = plan.gallery_y
	_gallery_d = plan.gallery_d
	_shaft = plan.shaft
	_light = plan.light_dir


## Executes the plan's operation records in order.
func build() -> void:
	volume.create(plan.size)
	pal.apply_to(volume)
	var prison: DungeonPrison
	for o: Dictionary in plan.ops:
		match StringName(str(o.op)):
			&"fill":
				volume.fill_box(Vector3i.ZERO, plan.size - Vector3i.ONE, pal.groups[o.group][o.shade])
			&"carve":
				var r := plan.room(o.room)
				carve(r.lo, r.hi)
			&"dress":
				dress(plan.room(o.room), o.floor, o.ceiling)
			&"pillar":
				_pillar(o.at)
			&"frames":
				var r := plan.room(o.room)
				if o.has("clip_hi_x"):
					r = {lo = r.lo, hi = Vector3i(o.clip_hi_x, r.hi.y, r.hi.z)}
				_tunnel_frames(r, o.axis)
			&"hall_dressing":
				_hall_dressing(o)
			&"feature":
				_feature(o)
			&"set_piece":
				match StringName(str(o.kind)):
					&"chapel": DungeonChapel.new(self).build()
					&"shop": DungeonShop.new(self).build()
					&"inn": DungeonInn.new(self, o).build()
					&"prison":
						prison = DungeonPrison.new(self)
						prison.build()
					&"undercroft": DungeonUndercroft.new(self).build()
					_: push_error("DungeonBuilder: unknown set piece %s" % str(o.kind))
			&"prison_grates":
				if is_instance_valid(prison):
					prison.open_grates()
			&"life":
				DungeonLife.new(self).build()   # moss, seeps, puddles and drips go on the finished stone
			_:
				push_error("DungeonBuilder: unknown op %s" % str(o.op))
		LoadTrace.tick()   # P1 perf: a cold build is 7 s; the loading card draws between ops


## The hand-made reference operations, by name. Each reads its placements, sizes and seeds from its
## record (DungeonPlan.from_reference() lists them); the shapes it draws from them are still code.
func _feature(o: Dictionary) -> void:
	match StringName(str(o.name)):
		&"shaft": _shaft_op(o)
		&"dress_shaft": _dress_shaft(o)
		&"stalactites": _stalactites(o)
		&"gallery": _gallery(o)
		&"door": _door(o)
		&"cave_in": _cave_in(o)
		&"gaol_arch": _gaol_arch(o)
		&"crawl": _crawl(o)
		&"high_route": _high_route(o)
		&"floor_hole": _floor_hole(o)
		_: push_error("DungeonBuilder: unknown feature %s" % str(o.name))


# ---------- primitives ----------

func carve(lo: Vector3i, hi: Vector3i) -> void:
	volume.fill_box(lo, hi - Vector3i.ONE, 0)


func box(lo: Vector3i, hi: Vector3i, group: StringName) -> void:
	var grain := group == &"dtimber" or group == &"dplank"
	var d := hi - lo
	var axis := 0 if d.x >= d.y and d.x >= d.z else (1 if d.y >= d.z else 2)
	var g: Array = pal.groups[group]
	var piece := VoxelVolume.hash3(lo.x, lo.y, lo.z)
	for y in range(lo.y, hi.y):
		for z in range(lo.z, hi.z):
			for x in range(lo.x, hi.x):
				if not grain:
					volume.set_voxel(x, y, z, pal.pick(group, x, y, z))
					continue
				# Wood grain: lines run down the length of the piece, each piece its own tone,
				# the odd knot or check darker.
				var a := [x, y, z][axis] as int
				var c := (y + z) if axis == 0 else ((x + z) if axis == 1 else (x + y))
				var line := VoxelVolume.hash3(c, axis, int(piece * 977.0))
				var s := 1 + int(piece * 1.99) + (1 if line > 0.7 else (-1 if line < 0.2 else 0))
				if VoxelVolume.hash3(x, y, z) < 0.02 or (line < 0.08 and posmod(a, 5) < 3):
					s = 0
				volume.set_voxel(x, y, z, g[clampi(s, 0, g.size() - 1)])


func put(x: int, y: int, z: int, group: StringName, shade := -1) -> void:
	var g: Array = pal.groups[group]
	volume.set_voxel(x, y, z, g[clampi(shade, 0, g.size() - 1)] if shade >= 0 else pal.pick(group, x, y, z))


## Wood tone for a board: each board its own shade, grain lines along it, the odd dark knot.
func line_shade(along: int, across: int, board: int, seg: int) -> int:
	var base := 1 + int(VoxelVolume.hash3(board, seg, 3) * 2.0)
	var line := VoxelVolume.hash3(across, board, 11)
	if VoxelVolume.hash3(along, across, board) < 0.015:
		return 0
	return clampi(base + (1 if line > 0.75 else 0), 0, 3)


## Water: the voxel stays air and the column joins the one water system; the scene meshes every
## recorded voxel with the water shader (surface a little under the voxel's top).
func liquid(x: int, y: int, z: int) -> void:
	volume.set_voxel(x, y, z, 0)
	anchors.water.append(Vector3i(x, y, z))
	if solid(x, y - 1, z):
		put(x, y - 1, z, &"silt")                     # dark silt under standing water


func solid(x: int, y: int, z: int) -> bool:
	return volume.get_voxel(x, y, z) != 0


## Rounded field stones (Barony's cobble): returns (distance to the nearest joint in voxels, stone id 0..1).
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


# ---------- dressing: the faces of a carved room ----------

## Every face of a box room that is still rock with air in front of it gets its finish.
func dress(r: Dictionary, floor_style: StringName, ceiling_style: StringName) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	for z in range(lo.z, hi.z):
		for x in range(lo.x, hi.x):
			_floor_voxel(x, lo.y - 1, z, floor_style, r)
			_ceiling_voxel(x, hi.y, z, ceiling_style, r)
	for y in range(lo.y, hi.y):
		for z in range(lo.z, hi.z):
			_wall_voxel(Vector3i(lo.x - 1, y, z), Vector3i(1, 0, 0), z, y - lo.y)
			_wall_voxel(Vector3i(hi.x, y, z), Vector3i(-1, 0, 0), z, y - lo.y)
		for x in range(lo.x, hi.x):
			_wall_voxel(Vector3i(x, y, lo.z - 1), Vector3i(0, 0, 1), x, y - lo.y)
			_wall_voxel(Vector3i(x, y, hi.z), Vector3i(0, 0, -1), x, y - lo.y)


## Cobble walls: stones stand proud, joints are raked back one voxel, edges of each stone darken,
## damp moss creeps up from the floor.
func _wall_voxel(p: Vector3i, inward: Vector3i, u: int, height: int) -> void:
	var a := p + inward
	if not solid(p.x, p.y, p.z) or solid(a.x, a.y, a.z):
		return
	var c := cobble(u, p.y, 11.0)
	var behind := p - inward
	if c.x < 1.0:
		volume.set_voxel(p.x, p.y, p.z, 0)
		put(behind.x, behind.y, behind.z, &"dmortar")
		return
	var shade := 1 + int(c.y * 3.99)
	if c.x < 2.2:
		shade -= 1
	if VoxelVolume.hash3(p.x, p.y, p.z) < 0.12:
		shade = clampi(shade + (1 if VoxelVolume.hash3(p.z, p.x, p.y) < 0.5 else -1), 0, 4)
	var moss := VoxelVolume.value_noise(u / 9.0, p.y / 7.0, 11) * 14.0 - float(height)
	if moss > 4.0 and c.x < 3.5 + moss * 0.3:
		put(p.x, p.y, p.z, &"dmoss", int(VoxelVolume.hash3(p.x, p.z, p.y) * 3.99))
		return
	put(p.x, p.y, p.z, &"dcobble", shade)


func _floor_voxel(x: int, y: int, z: int, style: StringName, r: Dictionary) -> void:
	if not solid(x, y, z) or solid(x, y + 1, z):
		return
	if style == &"plank":
		# Boards run along x, ends staggered; seams dark.
		var board := floori(z / 6.0)
		var run := 30 + int(VoxelVolume.hash3(board, 5, 5) * 30.0)
		var seg := floori((x + board * 17) / float(run))
		if posmod(z, 6) == 0 or posmod(x + board * 17, run) == 0:
			put(x, y, z, &"dark")
		else:
			var g := line_shade(x, z, board, seg)
			put(x, y, z, &"dplank", g)
		return
	if style == &"flag":
		# Flagstones in courses; some sit a voxel proud, joints are packed dirt.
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
		if h < 0.22 and posmod(local, w) > 1 and posmod(z, 22) > 1:
			put(x, y + 1, z, &"dflag", shade)
	else:
		# Packed tunnel floor: dirt with stones trodden into it, a worn path down the middle.
		var mid := absf((z - ((r.lo as Vector3i).z + (r.hi as Vector3i).z) * 0.5) if (r.hi as Vector3i).x - (r.lo as Vector3i).x > (r.hi as Vector3i).z - (r.lo as Vector3i).z else (x - ((r.lo as Vector3i).x + (r.hi as Vector3i).x) * 0.5))
		var n := VoxelVolume.hash3(x, y, z)
		if n < 0.07 and mid > 6.0:
			put(x, y, z, &"dcobble", 1 + int(n * 40.0))
		else:
			put(x, y, z, &"ddirt", clampi(int(VoxelVolume.value_noise(x / 6.0, z / 6.0, 3) * 3.0) + (1 if mid < 8.0 else 0), 0, 3))


func _ceiling_voxel(x: int, y: int, z: int, style: StringName, r: Dictionary) -> void:
	if not solid(x, y, z) or solid(x, y - 1, z):
		return
	if style == &"plank":
		# Boards run down the tunnel; seams between them are dark.
		var along_x: bool = (r.hi as Vector3i).x - (r.lo as Vector3i).x > (r.hi as Vector3i).z - (r.lo as Vector3i).z
		var across := z if along_x else x
		var board := floori(across / 6.0)
		if posmod(across, 6) == 0:
			put(x, y, z, &"dark")
		else:
			put(x, y, z, &"dplank", int(VoxelVolume.hash3(board, 1, (x if along_x else z) / 24) * 3.99))
	else:
		var c := cobble(x, z, 15.0)
		if c.x < 1.0:
			volume.set_voxel(x, y, z, 0)
			put(x, y + 1, z, &"dmortar")
		else:
			put(x, y, z, &"drock" if c.y < 0.5 else &"dcobble", int(c.y * 3.0) % 4)


# ---------- the hall ----------

## The roof cracks open into a ragged chimney up to daylight. It leans the way the light comes in,
## so the beam reaches the floor; its width breathes so the walls stay rough.
## Record: {room, step, radii: Vector3 (x, y, z at w = 1), noise}; lands at plan.shaft along plan.light_dir.
func _shaft_op(o: Dictionary) -> void:
	var hall := plan.room(o.room)
	var y: int = (hall.hi as Vector3i).y - 2
	var lean := Vector2(-_light.x, -_light.z) / -_light.y
	var rad: Vector3 = o.radii
	while y < ny:
		var p := Vector2(_shaft) + lean * float(y - _fy)
		var w := 1.0 + 0.35 * sin(y * 0.15) + 0.2 * sin(y * 0.41 + 1.0)
		volume.fill_blob(Vector3(p.x, y, p.y), Vector3(rad.x * w, rad.y, rad.z * w), PackedInt32Array([0]), o.noise, y)
		y += int(o.step)
	anchors.shaft = Vector3i(_shaft.x, _fy, _shaft.y)
	var top := Vector2(_shaft) + lean * float(ny - _fy)
	anchors.sky = Vector3(top.x, ny, top.y)


## Record: {room, reach: Vector2i (x, z half-extent scanned round the beam)}.
func _dress_shaft(o: Dictionary) -> void:
	var hall := plan.room(o.room)
	var reach: Vector2i = o.reach
	var lean := Vector2(-_light.x, -_light.z) / -_light.y
	for y in range((hall.hi as Vector3i).y - 4, ny):
		var c := Vector2(_shaft) + lean * float(y - _fy)
		for z in range(int(c.y) - reach.y, int(c.y) + reach.y):
			for x in range(int(c.x) - reach.x, int(c.x) + reach.x):
				if not solid(x, y, z):
					continue
				if not (solid(x + 1, y, z) and solid(x - 1, y, z) and solid(x, y, z + 1) and solid(x, y, z - 1) and solid(x, y + 1, z) and solid(x, y - 1, z)):
					var lit: float = float(y - (hall.hi as Vector3i).y) / float(ny - (hall.hi as Vector3i).y)
					if not solid(x, y + 1, z) and VoxelVolume.hash3(x, y, z) < 0.25 + lit * 0.6:
						put(x, y, z, &"dmoss")   # ledges that see the sky grow green
					else:
						volume.set_voxel(x, y, z, pal.ppick(&"drock", x, y, z, 4.0))


## Record: {room, count, margin, clear (keep this far from the beam), length: Vector2 (min, extra)}.
func _stalactites(o: Dictionary) -> void:
	var hall := plan.room(o.room)
	var m: int = o.margin
	var ids := PackedInt32Array(pal.groups[&"drock"])
	for i in o.count:
		var x: int = (hall.lo as Vector3i).x + m + int(VoxelVolume.hash3(i, 4, 1) * ((hall.hi as Vector3i).x - (hall.lo as Vector3i).x - 2 * m))
		var z: int = (hall.lo as Vector3i).z + _gallery_d + m + int(VoxelVolume.hash3(i, 8, 2) * ((hall.hi as Vector3i).z - (hall.lo as Vector3i).z - _gallery_d - 2 * m))
		if Vector2(x, z).distance_to(Vector2(_shaft) + Vector2(-_light.x, -_light.z) * float((hall.hi as Vector3i).y - _fy)) < float(o.clear):
			continue
		var length: float = (o.length as Vector2).x + VoxelVolume.hash3(i, 2, 9) * (o.length as Vector2).y
		var top := Vector3(x, float(hall.hi.y) + 1.0, z)
		volume.fill_taper(top, top - Vector3(0, length, 0), 3.0 + length * 0.12, 0.3, ids, i, true)


## A great square pillar of coursed blocks, chamfered at the corners, with a timber collar.
func _pillar(c: Vector2i) -> void:
	var half := 11
	for y in range(_fy, plan.room(&"HALL").hi.y):
		var course := floori((y - _fy) / 9.0)
		for z in range(c.y - half, c.y + half):
			for x in range(c.x - half, c.x + half):
				var ex := mini(x - (c.x - half), c.x + half - 1 - x)
				var ez := mini(z - (c.y - half), c.y + half - 1 - z)
				if ex + ez < 2:
					continue   # chamfer
				var edge := mini(ex, ez)
				var joint := posmod(y - _fy, 9) == 0
				var block := floori((x + z + course * 7) / 13.0)
				var vert := posmod(x + z + course * 7, 13) == 0 and edge == 0
				if edge == 0 and (joint or vert):
					volume.set_voxel(x, y, z, 0)
				elif edge <= 1 and (joint or vert):
					put(x, y, z, &"dmortar")
				else:
					put(x, y, z, &"dcobble", 1 + int(VoxelVolume.hash3(block, course, c.x) * 3.99) - (1 if edge == 0 and VoxelVolume.hash3(x, y, z) < 0.15 else 0))
	# Timber collar where the gallery beams meet it, and a moss skirt at the foot.
	_ring(c, half + 1, _gallery_y - 6, _gallery_y, &"dtimber")
	_ring(c, half + 2, _gallery_y - 5, _gallery_y - 4, &"iron")
	for i in 40:
		var a := VoxelVolume.hash3(i, c.x, 3) * TAU
		var p := Vector2(c) + Vector2(cos(a), sin(a)) * (half + 1)
		put(int(p.x), _fy, int(p.y), &"dmoss")
	torch(Vector3i(c.x, _fy + 44, c.y + half), Vector3i(0, 0, 1))
	torch(Vector3i(c.x, _fy + 44, c.y - half - 1), Vector3i(0, 0, -1))


func _ring(c: Vector2i, half: int, y0: int, y1: int, group: StringName) -> void:
	for y in range(y0, y1):
		for z in range(c.y - half, c.y + half):
			for x in range(c.x - half, c.x + half):
				if x == c.x - half or x == c.x + half - 1 or z == c.y - half or z == c.y + half - 1:
					put(x, y, z, group)


## A timber walkway along the north wall on posts and joists, with a rail, reached by a stair.
## Record: {room, joist_step, post_step, rail_open, rail_broken, stair_w, stair_steps, sconce_step};
## deck top plan.gallery_y, depth plan.gallery_d.
func _gallery(o: Dictionary) -> void:
	var hall := plan.room(o.room)
	var gy := _gallery_y
	var z0: int = hall.lo.z
	var z1 := z0 + _gallery_d
	var x0: int = hall.lo.x
	var x1: int = hall.hi.x
	# Deck boards (run along x, seams every 7), on joists every 16 that rest in the wall.
	for z in range(z0, z1):
		for x in range(x0, x1):
			for y in range(gy - 3, gy):
				var seam := posmod(z - z0, 7) == 0
				put(x, y, z, &"dark" if seam and y == gy - 1 else &"dplank", int(VoxelVolume.hash3(floori((z - z0) / 7.0), floori(x / 40.0), 2) * 3.99))
	for x in range(x0 + 6, x1, o.joist_step):
		box(Vector3i(x, gy - 8, z0), Vector3i(x + 3, gy - 3, z1 + 2), &"dtimber")
	# Edge beam, posts down to the floor with knee braces, rail.
	box(Vector3i(x0, gy - 9, z1 - 1), Vector3i(x1, gy - 3, z1 + 3), &"dtimber")
	for x in range(x0 + 46, x1 - 8, o.post_step):
		box(Vector3i(x, _fy, z1), Vector3i(x + 5, gy - 9, z1 + 4), &"dtimber")
		for k in 12:
			box(Vector3i(x + 5 + k, gy - 21 + k, z1), Vector3i(x + 7 + k, gy - 19 + k, z1 + 3), &"dtimber")
			box(Vector3i(x - 2 - k, gy - 21 + k, z1), Vector3i(x - k, gy - 19 + k, z1 + 3), &"dtimber")
		box(Vector3i(x - 1, gy - 8, z1 + 3), Vector3i(x + 6, gy - 4, z1 + 4), &"iron")
	# Rail, open where the stair arrives (west end).
	var open_to: int = x0 + int(o.rail_open)
	var rail_end: int = x1 - int(o.rail_broken)   # the rail has broken away at the east end: the way onto the ledges
	for x in range(open_to, rail_end, 14):
		box(Vector3i(x, gy, z1 - 1), Vector3i(x + 2, gy + 15, z1 + 1), &"dtimber")
	box(Vector3i(open_to, gy + 15, z1 - 2), Vector3i(rail_end, gy + 18, z1 + 1), &"dtimber")
	for k in 9:                      # the snapped rail end hangs down
		put(rail_end + k / 3, gy + 15 - k, z1 - 1, &"dtimber", 2)
	# Stair down the west wall: treads on two stringers, a landing at the gallery.
	var sx0 := x0
	var sx1: int = x0 + int(o.stair_w)
	var steps: int = o.stair_steps
	for s in steps:
		var top := gy - s * 6
		var zs := z1 + s * 7
		box(Vector3i(sx0, top - 3, zs), Vector3i(sx1, top, zs + 8), &"dplank")
		put(sx0 + 4, top - 1, zs + 7, &"dark")
		for side: int in [sx0, sx1 - 3]:
			box(Vector3i(side, maxi(top - 12, _fy), zs), Vector3i(side + 3, top - 3, zs + 8), &"dtimber")
	# Sconces along the gallery wall.
	for x in range(x0 + 60, x1 - 20, o.sconce_step):
		torch(Vector3i(x, gy + 30, z0), Vector3i(0, 0, 1))


## Wall torch: an iron bracket, a wrapped wooden haft, the flame sits just above (anchor).
## `at` is the first air voxel in front of the wall; `n` points away from the wall.
func torch(at: Vector3i, n: Vector3i) -> void:
	var side := Vector3i(n.z, 0, n.x)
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


func brazier(x: int, z: int) -> void:
	# Three iron legs, a wide bowl, a bed of coals.
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		var p := Vector2(x, z) + Vector2(cos(a), sin(a)) * 6.0
		box(Vector3i(int(p.x), _fy, int(p.y)), Vector3i(int(p.x) + 2, _fy + 14, int(p.y) + 2), &"iron")
	for y in range(_fy + 12, _fy + 18):
		var rad := 6.0 + (y - _fy - 12) * 0.8
		for dz in range(-9, 10):
			for dx in range(-9, 10):
				var d := Vector2(dx, dz).length()
				if d < rad and (d > rad - 1.6 or y == _fy + 12):
					put(x + dx, y, z + dz, &"iron", 0 if y < _fy + 16 else 1)
				elif d < rad - 1.6 and y == _fy + 15:
					put(x + dx, y, z + dz, &"ember", int(VoxelVolume.hash3(dx, y, dz) * 2.99))
	anchors.braziers.append(Vector3(x, _fy + 17, z))


func fungus(x: int, z: int, y: int, count: int) -> void:
	var first := true
	for i in count:
		var px := x + int((VoxelVolume.hash3(i, x, z) - 0.5) * 18.0)
		var pz := z + int((VoxelVolume.hash3(z, i, x) - 0.5) * 18.0)
		var h := 2 + int(VoxelVolume.hash3(px, i, pz) * 5.0)
		var r := 1 + int(VoxelVolume.hash3(pz, px, i) * 2.2)
		var base := y
		while solid(px, base, pz) and base < y + 8:
			base += 1
		while not solid(px, base - 1, pz) and base > y - 8:
			base -= 1
		for k in h:
			put(px, base + k, pz, &"fstem")
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					put(px + dx, base + h, pz + dz, &"fungus", 0 if dx * dx + dz * dz >= r * r else 1)
		put(px, base + h + 1, pz, &"fungus", 2)
		if first:
			anchors.fungus.append(Vector3(px, base + h + 4, pz))
			first = false


func _hall_dressing(o: Dictionary) -> void:
	var hall := plan.room(o.room)
	var fy := plan.floor_y
	for b: Vector2i in o.braziers:
		brazier(b.x, b.y)
	# Torches on the east and south walls.
	for z in range((hall.lo as Vector3i).z + _gallery_d + int(o.torch_start), (hall.hi as Vector3i).z - int(o.torch_end), int(o.torch_step)):
		torch(Vector3i((hall.hi as Vector3i).x - 1, fy + int(o.torch_y), z), Vector3i(-1, 0, 0))
	for t: Array in o.torches:
		torch(t[0], t[1])
	# Rubble heaped in the corners, a fallen block, fungus in the damp south-east corner.
	var ids := PackedInt32Array(pal.groups[&"dcobble"])
	for r: Array in o.rubble:
		volume.fill_blob(r[0], r[1], ids, r[2], r[3], true)
	for f: Array in o.fungus:
		fungus(f[0], f[1], f[2], f[3])
	# Where the daylight falls: moss, ferns and grass in a ragged patch.
	var half: Vector2i = o.daylight.half
	for dz in range(-half.y, half.y + 1):
		for dx in range(-half.x, half.x + 1):
			var x := _shaft.x + dx
			var z := _shaft.y + dz
			var d := Vector2(dx / float(half.x), dz / float(half.y)).length() + (VoxelVolume.value_noise(x / 5.0, z / 5.0, 21) - 0.5) * 0.5
			if d > 1.0:
				continue
			var top := _fy
			while solid(x, top, z) and top < _fy + 6:
				top += 1
			if not solid(x, top - 1, z):
				continue
			put(x, top - 1, z, &"dmoss", 1 + int(VoxelVolume.hash3(x, 1, z) * 2.99))
			var r := VoxelVolume.hash3(x, 7, z)
			if d < 0.7 and r < 0.18:
				for k in 2 + int(r * 30.0):
					put(x, top + k, z, &"tuft")
			elif d < 0.6 and r > 0.985:
				for k in 5:
					put(x, top + k, z, &"fern")


## Mine supports a bay apart: two posts, a cap beam with iron strap plates, knee braces.
## axis 0 = the tunnel runs along x, 2 = along z.
func _tunnel_frames(r: Dictionary, axis: int) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var along_lo := lo.x if axis == 0 else lo.z
	var along_hi := hi.x if axis == 0 else hi.z
	var a0 := lo.z if axis == 0 else lo.x
	var a1 := hi.z if axis == 0 else hi.x
	var top := hi.y
	var n := 0
	for s in range(along_hi - 20, along_lo + 8, -_bay):
		n += 1
		_frame_box(axis, s, s + 5, a0, a0 + 5, _fy, top - 6, &"dtimber")
		_frame_box(axis, s, s + 5, a1 - 5, a1, _fy, top - 6, &"dtimber")
		_frame_box(axis, s - 1, s + 6, a0, a1, top - 7, top, &"dtimber")
		for k in 9:
			_frame_box(axis, s, s + 4, a0 + 5 + k, a0 + 7 + k, top - 17 + k, top - 15 + k, &"dtimber")
			_frame_box(axis, s, s + 4, a1 - 7 - k, a1 - 5 - k, top - 17 + k, top - 15 + k, &"dtimber")
		for e: int in [a0 + 1, a1 - 5]:
			_frame_box(axis, s - 2, s - 1, e, e + 4, top - 6, top - 2, &"iron")
		# A torch on alternate sides between frames.
		var t := s - _bay / 2
		if t > along_lo + 6:
			var wall := a0 if n % 2 == 0 else a1 - 1
			var nrm := 1 if n % 2 == 0 else -1
			var at := Vector3i(t, _fy + 30, wall) if axis == 0 else Vector3i(wall, _fy + 30, t)
			var nv := Vector3i(0, 0, nrm) if axis == 0 else Vector3i(nrm, 0, 0)
			torch(at, nv)


func _frame_box(axis: int, s0: int, s1: int, c0: int, c1: int, y0: int, y1: int, group: StringName) -> void:
	if axis == 0:
		box(Vector3i(s0, y0, c0), Vector3i(s1, y1, c1), group)
	else:
		box(Vector3i(c0, y0, s0), Vector3i(c1, y1, s1), group)


## The entrance: a heavy plank door with iron bands in a timber frame at the tunnel's far end.
## Record: {room (the door stands at its lo.x end, centred in z), half_w, h, style, locked}.
func _door(o: Dictionary) -> void:
	var r := plan.room(o.room)
	var x: int = r.lo.x
	var zc: int = ((r.lo as Vector3i).z + (r.hi as Vector3i).z) / 2
	var w: int = o.half_w
	var h: int = o.h
	box(Vector3i(x, _fy, zc - w - 5), Vector3i(x + 6, _fy + h + 6, zc - w), &"dtimber")
	box(Vector3i(x, _fy, zc + w), Vector3i(x + 6, _fy + h + 6, zc + w + 5), &"dtimber")
	box(Vector3i(x, _fy + h, zc - w - 5), Vector3i(x + 6, _fy + h + 6, zc + w + 5), &"dtimber")
	# The leaf itself swings (a DungeonDoor); this one is locked and only rattles.
	anchors.doors.append({hinge = Vector3(x + 2, _fy, zc - w), along = Vector3i(0, 0, 1), out = Vector3i(1, 0, 0),
			w = w * 2, h = h, style = o.style, locked = o.locked})
	anchors.door = Vector3i(x + 2, _fy + h / 2, zc)


## B2's end turns into a crouch-height crawl south, then east through the rock into the prison's
## escape cell (the cell's side digs the last stretch). Propped every so often.
## Record: {burrow{path, radii, seed}, blobs[], finish[lo, hi], shoring_z[], candle, fungus[]}.
func _crawl(o: Dictionary) -> void:
	# Where B2 ends, its south wall has slumped: a ragged hole low in the stone, a fan of rubble, and
	# beyond it a burrow someone dug from the other side, shored with scavenged boards.
	var path: Array[Vector3] = []
	path.assign(o.burrow.path)
	burrow(path, o.burrow.radii, o.burrow.seed)
	_blobs(o.blobs)
	finish(o.finish[0], o.finish[1])
	# Scavenged shoring: a board wedged across, a post jammed under a sagging lip, every 30 or so.
	for z: int in o.shoring_z:
		var cx := int(path[2].x) if z < 440 else int(path[4].x)
		for x in range(cx - 7, cx + 8):
			if not solid(x, _fy + 14, z):
				put(x, _fy + 14 + (1 if x > cx + 3 else 0), z, &"dtimber", 1)
		for y in range(_fy, _fy + 14):
			if not solid(cx - 6, y, z):
				put(cx - 6, y, z, &"dtimber", 2)
	for k in 9:          # a snapped beam leaning in the mouth
		put(384 + k, _fy + 1 + k, 372 + k / 3, &"dtimber", 1)
		put(385 + k, _fy + 1 + k, 372 + k / 3, &"dtimber", 1)
	# Signs of the digger: scrape marks, a worn-out spoon, the guard's missing key, a dead candle.
	put(390, _fy, 446, &"iron", 1)
	put(391, _fy, 446, &"iron", 1)
	put(392, _fy, 447, &"iron", 0)
	for kk in 4:
		put(396 + kk, _fy, 487, &"brass", 1 if kk < 3 else 2)
	put(399, _fy, 488, &"brass", 2)
	put(397, _fy, 487, &"brass", 2)
	DungeonKit.new(self).candle(o.candle[0], o.candle[1])
	for f: Array in o.fungus:
		fungus(f[0], f[1], f[2], f[3])


## Noisy blobs from records [centre: Vector3, radii: Vector3, group (&"" = air), noise, seed, keep_solid].
func _blobs(list: Array) -> void:
	for b: Array in list:
		var ids := PackedInt32Array([0]) if str(b[2]) == "" else PackedInt32Array(pal.groups[b[2]])
		volume.fill_blob(b[0], b[1], ids, b[3], b[4], b[5])


## Carves a rough burrow along `path`: a chain of overlapping noisy blobs, its floor levelled back to _fy.
func burrow(path: Array[Vector3], radii: Vector3, seed: int) -> void:
	var air := PackedInt32Array([0])
	var lo := Vector3i(path[0])
	var hi := Vector3i(path[0])
	for i in path.size() - 1:
		var a := path[i]
		var c := path[i + 1]
		var n := maxi(1, ceili(a.distance_to(c) / 4.0))
		for s in n + 1:
			var p := a.lerp(c, float(s) / n)
			volume.fill_blob(p, radii, air, 0.3, seed + i * 31 + s, false)
		lo = lo.min(Vector3i(c))
		hi = hi.max(Vector3i(c))
	lo -= Vector3i(radii) + Vector3i(2, 0, 2)
	hi += Vector3i(radii) + Vector3i(2, 0, 2)
	var ground := PackedInt32Array(pal.groups[&"ddirt"])
	for z in range(lo.z, hi.z):
		for x in range(lo.x, hi.x):
			for y in range(_fy - 6, _fy):
				if not solid(x, y, z):
					volume.set_voxel(x, y, z, ground[int(VoxelVolume.hash3(x, y, z) * 3.99)])


## Gives raw rock that a carve left exposed the same treatment as a dressed room: cobble walls with
## mortar and damp moss, trodden dirt floors, stone ceilings. Only touches untouched fill.
func finish(lo: Vector3i, hi: Vector3i) -> void:
	var raw: int = pal.groups[&"drock"][1]
	var r := {lo = lo, hi = hi}
	for y in range(lo.y, hi.y):
		for z in range(lo.z, hi.z):
			for x in range(lo.x, hi.x):
				if volume.get_voxel(x, y, z) != raw:
					continue
				if not solid(x, y + 1, z):
					_floor_voxel(x, y, z, &"dirt", r)
					continue
				if not solid(x, y - 1, z):
					_ceiling_voxel(x, y, z, &"rock", r)
					continue
				for n: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
					if solid(x + n.x, y, z + n.z):
						continue
					var h := 0
					while h < 40 and not solid(x + n.x, y - h - 1, z + n.z):
						h += 1
					_wall_voxel(Vector3i(x, y, z), n, z if n.x != 0 else x, h)
					break


## The gaol's entrance: a round-headed stone arch in the hall's south wall, voussoirs proud of the
## wall, the teeth of a raised portcullis showing under the crown, a torch either side. Behind it the
## approach runs east to the guardroom door.
## Record: {room (the arch is in its south wall), behind (the passage it opens into), x0, x1, spring_h}.
func _gaol_arch(o: Dictionary) -> void:
	var hall := plan.room(o.room)
	var behind := plan.room(o.behind)
	var x0: int = o.x0
	var x1: int = o.x1
	var xc := (x0 + x1) * 0.5
	var spring: int = _fy + int(o.spring_h)
	var r := (x1 - x0) * 0.5
	var face: int = (hall.hi as Vector3i).z - 1          # first air in front of the wall
	for x in range(x0 - 4, x1 + 4):
		var dx := absf(x + 0.5 - xc)
		for y in range(_fy, spring + int(r) + 5):
			var d := Vector2(dx, y - spring).length()
			var inside := x >= x0 and x < x1 and (y < spring or d < r)
			if inside:
				for z in range(hall.hi.z, behind.lo.z):
					volume.set_voxel(x, y, z, 0)
				continue
			var jamb := y < spring and (x < x0 and x >= x0 - 3 or x >= x1 and x < x1 + 3)
			var ring := y >= spring and d < r + 3.5
			if not (jamb or ring):
				continue
			var stone := floori(atan2(y - spring, x + 0.5 - xc) / 0.33) if ring else floori((y - _fy) / 7.0)
			var seam := (ring and absf(fposmod(atan2(y - spring, x + 0.5 - xc), 0.33)) < 0.05) or (jamb and posmod(y - _fy, 7) == 0)
			put(x, y, face, &"dmortar" if seam else &"dcobble", 2 + int(VoxelVolume.hash3(stone, 5, 9) * 2.0))
	for dx in 2:                          # the keystone stands proud
		for dy in 3:
			put(int(xc) - 1 + dx, spring + int(r) + 1 + dy, face - 1, &"dcobble", 4)
	for x in range(x0 + 1, x1 - 1, 3):     # portcullis teeth, raised into the crown
		var top := spring + int(sqrt(maxf(r * r - pow(x + 0.5 - xc, 2.0), 0.0)))
		for y in range(top - 5, top):
			put(x, y, (hall.hi as Vector3i).z + 2, &"iron", 0 if y == top - 5 else 1)
	for x in range(x0, x1):
		var top := spring + int(sqrt(maxf(r * r - pow(x + 0.5 - xc, 2.0), 0.0)))
		put(x, top - 3, (hall.hi as Vector3i).z + 2, &"iron", 1)
	torch(Vector3i(x0 - 7, _fy + 32, face), Vector3i(0, 0, -1))
	torch(Vector3i(x1 + 6, _fy + 32, face), Vector3i(0, 0, -1))
	for x in range(x0, x1):                # worn flags out into the hall
		for z in range(face - 12, face + 1):
			if VoxelVolume.hash3(x / 3, z / 4, 17) < 0.7:
				put(x, _fy - 1, z, &"dflag", 1 + int(VoxelVolume.hash3(x, z, 3) * 2.99))
	# A rusted iron sign on a bracket over the arch: a key, the gaol's mark.
	for y in range(spring + int(r) + 6, spring + int(r) + 14):
		for x in range(int(xc) - 5, int(xc) + 5):
			var edge := y == spring + int(r) + 6 or y == spring + int(r) + 13 or x == int(xc) - 5 or x == int(xc) + 4
			put(x, y, face, &"iron", 1 if edge else 2)
	for x in range(int(xc) - 3, int(xc) + 3):
		put(x, spring + int(r) + 9, face - 1, &"brass", 1)
	for y in range(spring + int(r) + 8, spring + int(r) + 12):
		put(int(xc) - 3, y, face - 1, &"brass", 1)
	put(int(xc) + 1, spring + int(r) + 8, face - 1, &"brass", 2)
	put(int(xc) + 2, spring + int(r) + 8, face - 1, &"brass", 2)


## B2's floor has given way across its whole width: jump it, or drop into the drain below and walk out again up what fell (_fallen_floor).
## Record: {room, fungus[]}.
func _floor_hole(o: Dictionary) -> void:
	var r := plan.room(o.room)
	carve(r.lo, r.hi)
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	for z in range(lo.z, hi.z):
		for side: int in [lo.x - 1, hi.x]:
			for k in 3:
				if VoxelVolume.hash3(side, k, z) < 0.6:
					put(side, _fy - 1 - k, z, &"ddirt", k)
		# Snapped boards poking out over the edge.
		if posmod(z, 7) < 3 and z < HEAP_Z:
			for x in range(lo.x, lo.x + 2 + int(VoxelVolume.hash3(z, 1, 1) * 5.0)):
				put(x, _fy - 1, z, &"dplank", 1)
		if posmod(z + 3, 9) < 3 and z < HEAP_Z:
			for x in range(hi.x - 1 - int(VoxelVolume.hash3(z, 2, 1) * 4.0), hi.x):
				put(x, _fy - 1, z, &"dplank", 2)
	_fallen_floor(lo, hi)
	for f: Array in o.fungus:
		fungus(f[0], f[1], f[2], f[3])


const HEAP_Z := 361               # north of it the drain stays free, a body's width and more


## The fallen floor lies under its hole as it came down: slabs and boards on rubble, in rises of 4 and treads of 5, from the
## drain's walkway south, then west along the wall to B2's edge, which sags toward it. It bears a body all the way, so nobody
## is caught below (test_vault_way_up).
func _fallen_floor(lo: Vector3i, hi: Vector3i) -> void:
	carve(Vector3i(lo.x, 34, 344), Vector3i(hi.x, 40, 376))      # the drain's arch came down with it, whole: a stub would hang at his head
	var under := {}
	for z: int in range(350, 376):
		for x: int in range(lo.x - 11, hi.x + 6):
			var top := _heap_top(x, z, lo, hi)
			if top <= 8 or top >= _fy:
				continue
			for y: int in range(6, top):
				var skin := y == top - 1
				if not skin and solid(x, y, z) and (y < 8 or x < lo.x):
					continue
				under[Vector3i(x, y, z)] = true
				if not skin:
					var c := cobble(float(x + z), float(y), 7.0)
					put(x, y, z, &"ddirt" if c.x < 1.0 else &"dcobble", 0 if c.x < 1.0 else 1 + int(c.y * 3.99))
				elif posmod(floori(float(top + 1) / 4.0), 3) == 0:       # every third piece is boarded floor, its joints still tight
					var seam := posmod(x + z, 6) == 0
					put(x, y, z, &"dark" if seam else &"dplank", 0 if seam else line_shade(x - z, x + z, floori(float(x + z) / 6.0), 3))
				else:
					var f := cobble(float(x), float(z) * 0.75, 11.0)
					put(x, y, z, &"ddirt" if f.x < 0.8 else &"dflag", 1 if f.x < 0.8 else int(f.y * 3.99))
			if x < lo.x:
				carve(Vector3i(x, top, z), Vector3i(x + 1, _fy, z + 1))
	# Snapped joists: ends out of the rubble's north face, stubs in the broken edge, one leaning under the east edge.
	for j: Array in [[325, 26], [330, 20], [327, 14]]:
		box(Vector3i(int(j[0]), int(j[1]), HEAP_Z - 3), Vector3i(int(j[0]) + 3, int(j[1]) + 3, HEAP_Z + 1), &"dtimber")
	for z: int in [342, 352]:
		box(Vector3i(lo.x, 42, z), Vector3i(lo.x + 3, 45, z + 3), &"dtimber")
		if z < 350:                                              # (over the first treads it would hit his head)
			box(Vector3i(hi.x - 3, 42, z), Vector3i(hi.x, 45, z + 3), &"dtimber")
	for y: int in range(8, 40):
		var x := hi.x + 9 - floori(float(y - 8) * 0.22)
		for dz: int in 3:
			for dx: int in 3:
				put(x + dx, y, 370 + dz, &"dtimber", 1 + posmod(y + dx, 2))
	var water: Array = anchors.water
	anchors.water = water.filter(func(c: Vector3i) -> bool: return not under.has(c))


## The first open cell over the fallen floor at (x, z); 8 where nothing fell, B2's own floor where that still stands.
func _heap_top(x0: int, z: int, lo: Vector3i, hi: Vector3i) -> int:
	var x := x0 + int(VoxelVolume.hash3(floori(float(z) / 3.0), 5, 23) * 2.0)            # (broken edges)
	var chip := 1 if VoxelVolume.hash3(floori(float(x0) / 2.0), 7, z) < 0.3 else 0
	if x0 >= hi.x:
		return maxi(8, (22 if z >= 366 else 11) - 3 * (x0 - hi.x) - int(VoxelVolume.hash3(x0, z, 31) * 3.0))
	if x >= 334 and z < 365:                                     # from the walkway south
		if z < 350:
			return 8
		var tread := floori(float(z - 350) / 5.0)
		return 12 + 4 * tread - (chip if z - 350 == tread * 5 else 0)
	if x >= 338:
		return 24
	if z < HEAP_Z:                                               # what rolled off its foot
		return 9 + int(VoxelVolume.hash3(floori(float(x0) / 2.0), z, 37) * 4.0) if x0 >= lo.x and z >= HEAP_Z - 3 and VoxelVolume.hash3(floori(float(x0) / 3.0), z, 41) < 0.6 else (8 if x0 >= lo.x else _fy)
	return mini(_fy, 28 + 4 * floori(float(337 - x) / 5.0))      # west along the wall


## The high way across the hall: from the broken east end of the gallery, stone corbels along the east
## wall, then three timber platforms hung on chains around the daylight beam, then a last corbel into
## the high tunnel, which runs over the shop and down a stair onto the prison's catwalk. Every gap is a
## jump; every hop rises a little.
## Record: {room (the high tunnel), hops[] ([&"corbel", lo, hi] | [&"platform", deck origin, size], in
## build order), torches[[at, n]], mouth[] blobs}; the tunnel's run over the shop and its stair are code.
func _high_route(o: Dictionary) -> void:
	var high := plan.room(o.room)
	for hop: Array in o.hops:
		if str(hop[0]) == "corbel":
			_corbel(hop[1], hop[2])
		else:
			_hung_platform(hop[1], hop[2])
	for t: Array in o.torches:
		torch(t[0], t[1])
	# The high tunnel: east through the wall, south over the shop, then down to the catwalk.
	carve(high.lo, high.hi)
	carve(Vector3i(436, _fy + 96, 264), Vector3i(460, _fy + 128, 340))
	for s in range(1, 9):
		var top := _fy + 96 - s * 6
		var z := 340 + (s - 1) * 7
		carve(Vector3i(436, top, z), Vector3i(460, top + 34, z + 7))
	carve(Vector3i(436, _fy + 48, 389), Vector3i(460, _fy + 82, 400))
	dress({lo = high.lo, hi = high.hi}, &"dirt", &"plank")
	dress({lo = Vector3i(436, _fy + 96, 288), hi = Vector3i(460, _fy + 128, 340)}, &"dirt", &"plank")
	for s in range(1, 9):
		var top := _fy + 96 - s * 6
		var z := 340 + (s - 1) * 7
		box(Vector3i(436, top - 2, z), Vector3i(460, top, z + 7), &"dplank")
	for x in range((high.lo as Vector3i).x + 20, (high.hi as Vector3i).x, 24):
		box(Vector3i(x, (high.lo as Vector3i).y, (high.lo as Vector3i).z), Vector3i(x + 3, (high.hi as Vector3i).y - 3, (high.lo as Vector3i).z + 3), &"dtimber")
		box(Vector3i(x, (high.lo as Vector3i).y, (high.hi as Vector3i).z - 3), Vector3i(x + 3, (high.hi as Vector3i).y - 3, (high.hi as Vector3i).z), &"dtimber")
		box(Vector3i(x, (high.hi as Vector3i).y - 3, (high.lo as Vector3i).z), Vector3i(x + 3, (high.hi as Vector3i).y, (high.hi as Vector3i).z), &"dtimber")
	torch(Vector3i(447, _fy + 120, 288), Vector3i(0, 0, 1))
	fungus(446, 300, _fy + 96, 3)
	# The mouth in the hall wall: not a doorway but a place where the face has broken away, its lip
	# ragged, a few fallen stones lying on the ledge.
	_blobs(o.mouth)
	# Shoring down the stair, a bay every second step, as along the top.
	for s in range(2, 9, 2):
		var top := _fy + 96 - s * 6
		var z := 340 + (s - 1) * 7
		box(Vector3i(436, top, z), Vector3i(439, top + 31, z + 2), &"dtimber")
		box(Vector3i(457, top, z), Vector3i(460, top + 31, z + 2), &"dtimber")
		box(Vector3i(436, top + 31, z), Vector3i(460, top + 34, z + 2), &"dtimber")
	for z in range(300, 340, 20):
		box(Vector3i(436, _fy + 96, z), Vector3i(439, _fy + 125, z + 2), &"dtimber")
		box(Vector3i(457, _fy + 96, z), Vector3i(460, _fy + 125, z + 2), &"dtimber")
		box(Vector3i(436, _fy + 125, z), Vector3i(460, _fy + 128, z + 2), &"dtimber")
	torch(Vector3i(459, _fy + 84, 366), Vector3i(-1, 0, 0))
	finish(Vector3i(396, _fy + 88, 258), Vector3i(406, _fy + 132, 296))
	finish(Vector3i(434, _fy + 46, 286), Vector3i(462, _fy + 132, 402))


## A stone corbel jutting from the wall: a flat top at `lo.y`, stepping back underneath.
func _corbel(lo: Vector3i, hi: Vector3i) -> void:
	var wall_x := hi.x
	for y in range(lo.y - 12, lo.y):
		var reach := hi.x - lo.x - maxi(0, (lo.y - 4 - y)) * 2
		if reach <= 0:
			continue
		for z in range(lo.z, hi.z):
			for x in range(wall_x - reach, wall_x):
				var broken := x == wall_x - reach and VoxelVolume.hash3(x, y, z) < 0.3
				if not broken:
					put(x, y, z, &"dcobble", 1 + int(VoxelVolume.hash3(floori(z / 5.0), y / 4, 3) * 2.99) if y < lo.y - 1 else 3)


## A plank platform hung from the ceiling on four chains, its deck top at `o.y`.
func _hung_platform(o: Vector3i, size: int) -> void:
	for x in range(o.x, o.x + size):
		for z in range(o.z, o.z + size):
			var rim := x == o.x or x == o.x + size - 1 or z == o.z or z == o.z + size - 1
			put(x, o.y - 1, z, &"dtimber" if rim else &"dplank", 1 if rim else line_shade(x, z, floori(z / 5.0), 1))
			put(x, o.y - 2, z, &"dtimber", 2)
	for x: int in [o.x + 4, o.x + size - 5]:
		for z in range(o.z, o.z + size):
			put(x, o.y - 3, z, &"dtimber", 1)
	for c: Vector2i in [Vector2i(o.x, o.z), Vector2i(o.x + size - 1, o.z), Vector2i(o.x, o.z + size - 1), Vector2i(o.x + size - 1, o.z + size - 1)]:
		var top: int = plan.room(&"HALL").hi.y
		var cx := (o.x + size / 2) + (c.x - (o.x + size / 2)) / 3
		var cz := (o.z + size / 2) + (c.y - (o.z + size / 2)) / 3
		for y in range(o.y, top):
			var t := float(y - o.y) / (top - o.y)
			put(int(lerpf(c.x, cx, t)), y, int(lerpf(c.y, cz, t)), &"iron", posmod(y, 2))
		put(c.x, o.y, c.y, &"iron", 0)
	DungeonKit.new(self).lantern(Vector3i(o.x + size / 2, o.y - 3, o.z + size / 2), 2)   # a landmark light under each


## The side tunnel has caved in: a heap of stone and dirt, a snapped frame leaning in it, fungus.
## Record: {room, from_end (the heap's distance from the room's hi.z), heap[] blobs (centres relative to
## the heap centre), burrow{path, radii, seed}, finish[lo, hi], candle, fungus[] (relative to the heap)}.
func _cave_in(o: Dictionary) -> void:
	var r := plan.room(o.room)
	var zc: int = (r.hi as Vector3i).z - int(o.from_end)
	var xc: int = ((r.lo as Vector3i).x + (r.hi as Vector3i).x) / 2
	var c := Vector3(xc, 0, zc)
	for b: Array in o.heap:
		volume.fill_blob(c + (b[0] as Vector3), b[1], PackedInt32Array(pal.groups[b[2]]), b[3], b[4], b[5])
	for k in 40:
		var p := Vector3(xc - 18 + k * 0.9, _fy + 2 + k * 0.85, zc - 20 + k * 0.2)
		box(Vector3i(p), Vector3i(p) + Vector3i(4, 4, 4), &"dtimber")
	for f: Array in o.fungus:
		fungus(xc + int(f[0]), zc + int(f[1]), _fy, f[2])
	# A burrow under the collapse on its east side, into B2: dug through the spoil, its mouth propped
	# with a cocked frame salvaged from the fallen shoring.
	var path: Array[Vector3] = []
	path.assign(o.burrow.path)
	burrow(path, o.burrow.radii, o.burrow.seed)
	finish(o.finish[0], o.finish[1])
	for y in range(_fy, _fy + 17):        # posts lean in towards each other
		var lean := (y - _fy) / 6
		put(285 + lean, y, 316, &"dtimber", 1)
		put(286 + lean, y, 316, &"dtimber", 1)
		put(301 - lean, y, 316, &"dtimber", 1)
		put(300 - lean, y, 316, &"dtimber", 1)
	for x in range(286, 302):
		put(x, _fy + 17 - (1 if x > 296 else 0), 316, &"dtimber", 2)
		put(x, _fy + 17 - (1 if x > 296 else 0), 317, &"dtimber", 2)
	DungeonKit.new(self).candle(o.candle[0], o.candle[1])
