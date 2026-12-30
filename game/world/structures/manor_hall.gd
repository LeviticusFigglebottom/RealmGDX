extends RefCounted
## The inside of a manor house in journeys whose rooms are set out (plan "rooms" >= 1): a hall open to the roof, the lord's
## solar over its east end, reached by the stair on the north wall. Shell, windows, door, chimney and roof are the builder's
## (M7SeatBuilders.build_manor_house) and stay as they are; older journeys keep the room drawn there.
## Voxels from the house's inner corner: x 1..96 west to east, z 1..64 north to south, y from the floor (0) up; the upper floor
## at 40, the wall plate at 80, the ridge at 114. The hearth stands where the chimney is: west wall, z 42. The door: x 35..47, z 65.

const SOLAR := 63                 # from here east there is an upper floor
const WELL := 18                  # the stair takes z 1..18
const GILT := &"gold"               # theme-lint: ok (palette key)
const WROUGHT := &"iron"            # theme-lint: ok (palette key)
const PLATED := &"brass"            # theme-lint: ok (palette key)
const TRUSSES: Array[int] = [16, 40]

var st: M7StructureBuilder.BuildState
var cb: CottageBuilder
var o: Vector3i
var up: int
var plate: int


static func furnish(state: M7StructureBuilder.BuildState, shell: CottageBuilder, g_y: int, u_y: int) -> Dictionary:
	var h := new()
	h.st = state
	h.cb = shell
	h.o = Vector3i(shell.x0, g_y, shell.z0)
	h.up = u_y - g_y
	h.plate = shell.wall_top - g_y
	return h._draw()


func _draw() -> Dictionary:
	var lined := _windows()
	_open_hall()
	var stair := M7StructureBuilder.build_cottage_stair(st, cb, cb.x0 + 18, cb.z0 + 2, 1, &"ground", &"upper", 5)
	_clear(1, up, 2, 17, up + 14, WELL)                             # the rail that stood round the old well
	_solar_wall()
	_lining(lined)
	_stair_side()
	_floor()
	_trusses()
	_hearth()
	_high_seat()
	_table()
	_wheel()
	_steward()
	_hounds()
	_lady()
	_sideboard()
	_solar()
	return stair


# ------------------------------------------------------------------------------------------------ small tools

func _w(x: int, y: int, z: int) -> Vector3i:
	return o + Vector3i(x, y, z)


func _at(x: int, y: int, z: int) -> int:
	var p := _w(x, y, z)
	return st.vol.get_voxel(p.x, p.y, p.z)


func _box(group: StringName, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, shade := -1) -> void:
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				st.put_wg(_w(x, y, z), group, shade)


func _clear(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	st.clear_world_box(_w(x0, y0, z0), _w(x1, y1, z1))


func _piece(kind: StringName, draw: Callable) -> void:
	st.host.open(kind)
	draw.call()
	st.host.close()


# ------------------------------------------------------------------------------------------------ the shell from inside

## Which wall voxels are glass: the lining keeps off them.
func _windows() -> Dictionary:
	var out := {}
	for g: StringName in [&"pane", &"lead", &"glass", &"lamp"]:
		for id: int in st.pal.groups.get(g, []):
			out[id] = true
	return out


func _open_hall() -> void:
	_clear(1, up - 1, 1, SOLAR - 1, up - 1, 64)
	_box(&"doak", 1, up - 3, 65, SOLAR, up - 1, 67)                 # the jetty's sill along the front, one timber


## Panelled oak to the height of a man's hip, lime above it, a post at each bay up to the wall plate, a painted rail between.
func _lining(glass: Dictionary) -> void:
	for y in range(0, plate):
		for x in range(1, 97):
			_line(x, y, 1, Vector3i(0, 0, -1), x, glass)
			_line(x, y, 64 if y < up else 67, Vector3i(0, 0, 1), x, glass)
		for z in range(1, 65):
			_line(1, y, z, Vector3i(-1, 0, 0), z, glass)
			_line(96, y, z, Vector3i(1, 0, 0), z, glass)


func _line(x: int, y: int, z: int, out: Vector3i, u: int, glass: Dictionary) -> void:
	var behind := _at(x + out.x, y, z + out.z)
	if _at(x, y, z) != 0 or behind == 0 or glass.has(behind):
		return
	var along := Vector3i(absi(out.z), 0, absi(out.x))
	for s: int in [-1, 1]:                                          # a hand's breadth of the window's frame stays bare
		var side := _at(x + out.x + along.x * s, y, z + out.z + along.z * s)
		if side == 0 or glass.has(side):
			return
	var post := posmod(u, 16) <= 1
	if post:
		st.put_wg(_w(x, y, z), &"doak", 0)
	elif (y if y < up else y - up) <= 12:
		var h := y if y < up else y - up
		var frame := h <= 1 or h >= 11 or posmod(u, 8) == 0
		st.put_wg(_w(x, y, z), &"doak" if frame else &"oak", 1 if frame else 0)
	elif y >= plate - 5:
		var k := posmod(u + y, 8)
		st.put_wg(_w(x, y, z), &"rpaint" if k < 4 else &"ochre", 0)
	else:
		st.put_wg(_w(x, y, z), &"plast", 0 if VoxelVolume.hash3(u / 5, y / 4, x + z) < 0.86 else 1)


## Flagstones in the hall, oak boards under the solar, rushes where one comes in.
func _floor() -> void:
	for z in range(1, 65):
		for x in range(1, 97):
			if x >= SOLAR:
				st.put_wg(_w(x, -1, z), &"doak", posmod(z / 4 + x / 23, 2))
				continue
			var row := z / 9
			var sx := x + (5 if row % 2 == 1 else 0)
			if z % 9 == 0 or sx % 13 == 0:
				st.put_wg(_w(x, -1, z), &"dmortar", 0)
			else:
				st.put_wg(_w(x, -1, z), &"dflag" if VoxelVolume.hash3(sx / 13, row, 5) < 0.6 else &"granite", 0)
			var worn := Vector2((x - 41.0) / 15.0, (z - 58.0) / 11.0).length()
			if VoxelVolume.hash3(x / 3, z, 77) > 0.35 + worn * 0.6:
				st.put_wg(_w(x, -1, z), &"straw", posmod(x + z, 3))


## Tie beams with king posts and braces, the rafters seen under the thatch.
func _trusses() -> void:
	for x in range(1, SOLAR):
		var rafter := posmod(x, 8) <= 1
		if not rafter:
			continue
		for z in range(1, 65):
			for y in range(plate, plate + 40):
				if _at(x, y, z) != 0:
					if y > plate and _at(x, y - 1, z) == 0:
						st.put_wg(_w(x, y - 1, z), &"doak", 1)
					break
	for x: int in TRUSSES:
		_box(&"doak", x, plate - 1, 1, x + 2, plate + 2, 67, 0)
		for z in range(3, 66, 9):                                     # painted, as in a house that could pay for it
			_box(&"rpaint", x, plate, z, x + 2, plate + 1, z + 2, 0)
		for y in range(plate + 3, plate + 40):
			if _at(x + 1, y, 33) != 0:
				break
			_box(&"doak", x, y, 32, x + 2, y, 34, 1)
		for k in range(0, 12):
			for s: int in [-1, 1]:
				_box(&"doak", x + 1, plate + 14 - k, 33 + s * (2 + k), x + 1, plate + 15 - k, 33 + s * (2 + k), 0)


## The stair's open side as a panelled wall with a cupboard in it, turned balusters and one straight handrail.
func _stair_side() -> void:
	var z := WELL
	_clear(4, 0, z, SOLAR - 1, plate - 1, z)
	for x in range(18, SOLAR):
		var tread := mini(4 * ((x - 18) / 5 + 1), up - 1)
		for y in range(0, tread):
			var frame := y <= 1 or y >= tread - 2 or posmod(x - 18, 9) == 0 or y == 14
			st.put_wg(_w(x, y, z), &"doak" if frame else &"oak", 0 if frame else 1)
		var rail := mini(4 + (x - 18) * 4 / 5 + 13, up + 14)
		if posmod(x, 3) == 0:
			for y in range(tread, rail):
				st.put_wg(_w(x, y, z), &"oak", 2 if posmod(y - tread, 5) == 2 else 1)
		_box(&"doak", x, rail, z, x, rail + 1, z, 0)
	for n: Array in [[17, 0, 20], [SOLAR - 1, up - 6, up + 17]]:      # newels with a turned head
		_box(&"doak", int(n[0]) - 1, int(n[1]), z - 1, int(n[0]) + 1, int(n[2]), z + 1, 0)
		_box(&"doak", int(n[0]) - 2, int(n[2]) + 1, z - 2, int(n[0]) + 2, int(n[2]) + 1, z + 2, 1)
		_box(&"oak", int(n[0]) - 1, int(n[2]) + 2, z - 1, int(n[0]) + 1, int(n[2]) + 4, z + 1, 1)
		_box(&"oak", int(n[0]), int(n[2]) + 5, z, int(n[0]), int(n[2]) + 5, z, 0)
	_box(&"plank", 48, 2, z, 57, 22, z, 1)                             # the cupboard under it
	for y: int in [5, 19]:
		_box(WROUGHT, 48, y, z, 54, y, z, 0)
	_box(WROUGHT, 56, 11, z, 56, 13, z, 1)


## The solar's front on its great beam: timber and lime up to the roof, a door at the stair's head, and a window from which the
## house is watched.
func _solar_wall() -> void:
	_box(&"doak", SOLAR - 2, up - 4, WELL + 1, SOLAR, up - 1, 67, 0)
	for z in range(WELL + 4, 65, 10):
		_box(&"rpaint", SOLAR - 2, up - 3, z, SOLAR - 2, up - 2, z + 4, 0)
		_box(GILT, SOLAR - 2, up - 3, z + 6, SOLAR - 2, up - 2, z + 7, 0)
	for y in range(up, plate + 40):
		for z in range(1, 68):
			var open := (z >= 4 and z <= 15 and y < up + 34) or (z >= 32 and z <= 52 and y >= up + 13 and y < up + 32)
			if open or _at(SOLAR, y, z) != 0:
				continue
			var h := y - up
			var post := posmod(z, 16) <= 1 or z == 3 or z == 16 or z == 31 or z == 53 or h % 20 <= 1
			st.put_wg(_w(SOLAR, y, z), &"doak" if post else &"plast", 0)
	_box(&"doak", SOLAR - 1, up + 11, 30, SOLAR + 1, up + 12, 54, 1)      # its sill, a cloth hung over it
	_box(&"rug", SOLAR - 2, up + 3, 37, SOLAR - 2, up + 12, 47, 0)
	_box(GILT, SOLAR - 2, up + 2, 37, SOLAR - 2, up + 2, 47, 1)
	_box(GILT, SOLAR - 2, up + 6, 41, SOLAR - 2, up + 10, 43, 0)
	for x in range(SOLAR + 5, 96, 7):                                # joists over the high seat
		_box(&"doak", x, up - 3, 1, x + 1, up - 2, 64, 1)


# ------------------------------------------------------------------------------------------------ what one sees from the door

func _hearth() -> void:
	M7StructureBuilder.interior_hearth(st, cb.x0 + 2, o.y, cb.z0 + 42, Vector3i(1, 0, 0), 34, 11)
	for y in range(34, plate + 40):
		var t := clampf((y - 34) / 60.0, 0.0, 1.0)
		var half := roundi(lerpf(11.0, 6.0, t))
		var deep := roundi(lerpf(8.0, 5.0, t))
		if _at(2, y, 42) != 0 and y > plate:
			break
		for z in range(42 - half, 43 + half):
			for x in range(1, deep + 1):
				var p := _w(x, y, z)
				st.put_w(p, st.stone_id(p, &"ashlar"))
	_box(&"ashlar", 1, 31, 28, 10, 33, 56, 1)                         # the mantel shelf
	_box(&"doak", 9, 28, 29, 10, 30, 55, 0)
	for z: int in [31, 53]:
		st.kit.candle(_w(9, 34, z), 4)
	# the arms of the house over it
	for y in range(0, 23):
		var half := 8 if y > 9 else maxi(0, y - 1)
		for z in range(-half, half + 1):
			var rim := absi(z) == half or y == 22 or z == 0
			var quarter := (z < 0) == (y > 12)
			st.put_wg(_w(10, 46 + y, 42 + z), GILT if rim else (&"rpaint" if quarter else &"dpaint"), 0)
	_box(&"ashlar", 3, 19, 31, 6, 30, 53, 2)                          # the hood straight up to the shelf


func _wheel() -> void:
	var c := Vector2(41, 28)
	var y0 := 54
	for a in 72:
		var v := Vector2.from_angle(TAU * a / 72.0)
		for r: float in [11.0, 12.0]:
			st.put_wg(_w(roundi(c.x + v.x * r), y0, roundi(c.y + v.y * r)), WROUGHT, 0)
			st.put_wg(_w(roundi(c.x + v.x * r), y0 + 1, roundi(c.y + v.y * r)), WROUGHT, 1)
	for k in range(-11, 12):
		st.put_wg(_w(41 + k, y0, 28), &"doak", 0)
		st.put_wg(_w(41, y0, 28 + k), &"doak", 0)
	for a in 8:
		var v := Vector2.from_angle(TAU * a / 8.0)
		st.kit.candle(_w(roundi(c.x + v.x * 11.0), y0 + 2, roundi(c.y + v.y * 11.0)), 4)
	_box(WROUGHT, 41, y0 + 1, 28, 41, plate - 2, 28, 0)
	st.add_light(Vector3(_w(41, y0 + 6, 28)), &"LAMP", 0.8, 8.0)
	# the great tapestry between the north windows, over the stair
	_box(&"doak", 30, 77, 2, 49, 77, 2, 0)
	for y in range(44, 77):
		for x in range(31, 49):
			var edge := x == 31 or x == 48 or y >= 75 or (y >= 46 and y <= 47)
			var tree := Vector2((x - 39.5) / 6.0, (y - 66.0) / 6.5).length() < 1.0 and posmod(x * 2 + y, 5) != 0
			var trunk := (x == 39 or x == 40) and y >= 50 and y < 62 or (y == 50 and absi(x - 39) < 6)
			if y < 46 and posmod(x, 3) == 0:
				continue
			st.put_wg(_w(x, y, 2), &"rug" if edge else (&"oakleaf" if tree else (&"oak" if trunk else &"dpaint")), 2 if edge else 0)


## The long table lengthways, laid for the evening: more places than people, one end still in use.
func _table() -> void:
	M7StructureBuilder.trestle_table(st, _w(27, 0, 24), 34, 9, true)
	var foods: Array[StringName] = [&"stew", &"bread", &"cheese", &"stew"]      # theme-lint: ok (kit key)
	for i in 4:
		st.kit.plate(_w(32 + i * 8, 12, 30), foods[i], i + 2)
		if i != 1:
			st.kit.mug(_w(36 + i * 8, 12, 29), i == 0)
	st.kit.plate(_w(37, 12, 26), &"bread", 9)      # theme-lint: ok (kit key)
	st.kit.candelabra(_w(44, 12, 27))


func _high_seat() -> void:
	st.place_op(&"dais_throne", _w(87, 0, 42) - st.origin, {facing = Vector3i(-1, 0, 0)})      # theme-lint: ok (kit key)
	for z: int in [27, 57]:
		M7StructureBuilder.wall_banner(st, _w(95, 32, z), Vector3i(-1, 0, 0), 4, 22, 0)
	M7StructureBuilder.rug(st, cb.x0 + 60, o.y, cb.z0 + 38, 15, 9, 0, 2)
	for z: int in [28, 56]:                                        # standing candles left and right of it
		_piece(&"candle_stand", func() -> void:
			_box(WROUGHT, 83, 0, z - 2, 87, 0, z + 2, 0)
			_box(WROUGHT, 85, 1, z, 85, 19, z, 0)
			_box(WROUGHT, 83, 20, z, 87, 20, z, 1))
		for x: int in [83, 85, 87]:
			st.kit.candle(_w(x, 21, z), 4)
		st.add_light(Vector3(_w(83, 24, z)), &"LAMP", 0.45, 4.0)


# ------------------------------------------------------------------------------------------------ who lives here

## By the west front window: the steward's table, today's rents half counted, sacks not yet carried to the store.
func _steward() -> void:
	var c := _w(12, 0, 55)
	M7StructureBuilder.counter(st, c, 20, 8, 12)
	M7StructureBuilder.open_ledger(st, c + Vector3i(8, 12, 1), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	st.kit.candle(c + Vector3i(18, 12, 5), 4)
	for i in 5:                                                    # coins in small stacks
		st.put_wg(c + Vector3i(2 + i % 3, 12, 2 + i / 3 * 2), GILT, i % 2)
		if i < 3:
			st.put_wg(c + Vector3i(2 + i % 3, 13, 2 + i / 3 * 2), GILT, 1)
	for i in 2:
		st.kit.sack(_w(5, i * 8, 60), 3)
	_box(&"doak", 14, 27, 63, 30, 27, 63, 0)                         # tallies on their cord
	for i in 6:
		_box(&"plank", 15 + i * 3, 20 - i % 2, 63, 15 + i * 3, 26, 63, i % 3)


## Between fire and stair: the hounds' place, the spears they go out with, a bowl licked clean.
func _hounds() -> void:
	_box(&"straw", 2, 0, 19, 13, 0, 27, 1)
	_piece(&"dog", func() -> void:
		for y in range(1, 6):
			for z in range(19, 28):
				for x in range(2, 14):
					if Vector2((x - 7.5) / 5.5, (z - 23.0) / 3.8).length() < 1.0 - (y - 1) * 0.14:
						st.put_wg(_w(x, y, z), &"fur", 0)
		_box(&"fur", 10, 1, 25, 14, 4, 27, 0)                            # head on the paws, ears down
		_box(&"dark", 14, 2, 26, 14, 2, 26, 0)
		_box(&"fur", 10, 3, 24, 10, 5, 24, 0))
	for z: int in [20, 23, 26]:
		_box(&"oak", 2, 4, z, 2, 33, z, 0)
		_box(WROUGHT, 2, 34, z, 2, 38, z, 1)
	_box(&"doak", 2, 24, 18, 2, 25, 28, 0)


## Under the solar by the front window: a stitched cloth in its frame, and the child's horse left where it was dropped.
func _lady() -> void:
	_piece(&"window_seat", func() -> void:
		_box(&"doak", 66, 0, 60, 94, 6, 63, 1)
		_box(&"rug", 67, 7, 60, 93, 7, 63, 1)
		_box(&"linen", 90, 8, 61, 93, 11, 63, 0))
	_piece(&"stitching", func() -> void:
		for x: int in [68, 79]:
			_box(&"oak", x, 0, 54, x, 17, 54, 0)
			_box(&"oak", x, 0, 52, x, 0, 56, 0)
		_box(&"oak", 68, 6, 54, 79, 6, 54, 1)
		_box(&"oak", 68, 17, 54, 79, 17, 54, 1)
		_box(&"linen", 69, 7, 54, 78, 16, 54, 0)
		for k in 7:                                                   # a tree, its right half not stitched yet
			_box(&"oakleaf", 73 - k / 2, 14 - k, 54, 73, 14 - k, 54, k % 3)
		_box(&"rpaint", 70, 8, 54, 71, 9, 54, 0))
	_piece(&"toy", func() -> void:
		_box(&"plank", 87, 2, 57, 91, 4, 58, 0)
		_box(&"plank", 91, 5, 57, 92, 7, 58, 0)
		_box(&"rpaint", 88, 5, 57, 89, 5, 58, 0)
		for x: int in [87, 91]:
			_box(&"doak", x, 0, 57, x, 1, 58, 0))


## Against the north wall behind the stair's head: the plate that is shown to guests, the wine they get.
func _sideboard() -> void:
	_piece(&"dresser", func() -> void:
		_box(&"doak", 70, 0, 2, 93, 13, 8, 1)
		for x in range(72, 92, 7):
			_box(&"oak", x, 2, 9, x + 5, 11, 9, 0)
			_box(WROUGHT, x + 4, 6, 9, x + 4, 7, 9, 0)
		_box(&"doak", 70, 14, 2, 93, 30, 2, 0)
		_box(&"doak", 70, 22, 3, 93, 22, 5, 1)
		for x in range(73, 92, 6):
			_box(PLATED, x - 1, 23, 3, x + 1, 26, 3, posmod(x, 2)))
	for x: int in [74, 80]:
		st.kit.mug(_w(x, 14, 5), false)
	st.kit.plate(_w(86, 14, 5), &"cheese", 4)


# ------------------------------------------------------------------------------------------------ upstairs

func _solar() -> void:
	st.kit.four_poster(Vector3i(cb.x0 + 71, o.y + up, cb.rz1 - 35), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 24, 28, int(st.plan.seed))
	var desk := _w(76, up, 2)
	M7StructureBuilder.counter(st, desk, 18, 9, 12)
	M7StructureBuilder.open_ledger(st, desk + Vector3i(3, 12, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	st.kit.candle(desk + Vector3i(15, 12, 6), 4)
	M7StructureBuilder.strongbox(st, _w(84, up, 24))
	M7StructureBuilder.rug(st, cb.x0 + 68, o.y + up, cb.z0 + 20, 16, 14, 1, 2)
	st.add_light(Vector3(_w(80, up + 22, 24)), &"LAMP", 1.1, 5.5)

