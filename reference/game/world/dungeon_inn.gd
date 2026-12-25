class_name DungeonInn
extends RefCounted
## The underground inn, the "Sunken Flagon": a two-storey tavern south of the hall. Half-timbered
## plaster walls over panelling; a long bar with a keg rack and back shelves; a great hearth with a boar
## on the spit and antlers above; a wagon-wheel chandelier; tables laid with bread, cheese, meat and
## ale; a bard's stage under the balcony; a notice board; a stair up to numbered guest rooms.

const FY := DungeonBuilder.FY
const LO := Vector3i(120, FY, 392)
const HI := Vector3i(360, FY + 120, 572)
const DECK_Y := FY + 60          # balcony walkway top
const BALC_Z := 540              # balcony front edge (it runs to the south wall)
const BAR_X0 := 296              # bar counter, customer face
const BAR_X1 := 308
const BAR_Z0 := 412
const BAR_Z1 := 506
const BAR_TOP := FY + 18
const HEARTH_Z := 470
const STAIR_X := 214             # west edge of the stair; it climbs south, straight up to the balcony
const STAIR_W := 26
const ROOMS_Z := 576             # guest rooms begin past the south wall
const ROOMS_D := 84
const ENTRY := Vector2i(176, 224)

var b: DungeonBuilder
var kit: DungeonKit


func _init(builder: DungeonBuilder) -> void:
	b = builder
	kit = DungeonKit.new(builder)


func build() -> void:
	b.carve(LO, HI)
	b.dress({lo = LO, hi = HI}, &"plank", &"plank")
	kit.wainscot(LO, HI, FY + 20)
	kit.half_timber(LO, HI, FY + 22, HI.y - 8, FY + 56)
	var beams := kit.beams(LO, HI, 32, 14)
	_entrance()
	_hearth()
	_bar()
	_balcony()
	_stair()
	_stage()
	_tables()
	_patrons()
	_chandelier(Vector3i(232, HI.y, 470))
	_notice_board()
	_lanterns(beams)
	InnRooms.new(b, kit, DECK_Y, HI.z, ROOMS_Z, ROOMS_D).build()
	b.anchors.innkeeper = {pos = Vector3(318.5, FY + 6, 450.5), yaw = -PI / 2.0}   # clear of the cellar hatch


func _rnd(x: int, y: int, z: int) -> float:
	return VoxelVolume.hash3(x, y, z)


## A door frame where the tunnel comes in, a runner rug, and the hanging sign out in the hall.
func _entrance() -> void:
	var z := LO.z
	for x: int in [ENTRY.x - 5, ENTRY.y]:
		b.box(Vector3i(x, FY, z), Vector3i(x + 5, FY + 56, z + 4), &"dtimber")
	b.box(Vector3i(ENTRY.x - 5, FY + 50, z), Vector3i(ENTRY.y + 5, FY + 56, z + 4), &"dtimber")
	for zz in range(z + 6, z + 70):
		for x in range(ENTRY.x + 8, ENTRY.y - 8):
			var e := mini(x - ENTRY.x - 8, ENTRY.y - 9 - x)
			b.put(x, FY, zz, &"rug", 0 if e < 1 else (3 if e == 2 else 1))
	# Sign out in the hall over the tunnel mouth: a tankard painted on a board.
	var hz := DungeonBuilder.HALL.hi.z - 1
	var x0 := ENTRY.y + 4
	var y := FY + 66
	b.box(Vector3i(x0, y, hz - 22), Vector3i(x0 + 1, y + 1, hz + 1), &"iron")
	for k in 6:
		b.put(x0, y - 6 + k, hz - 3 - k, &"iron", 0)
	for zz: int in [hz - 18, hz - 6]:
		for k in range(1, 4):
			b.put(x0, y - k, zz, &"iron", 1)
	var z0 := hz - 21
	var z1 := hz - 3
	for zz in range(z0, z1):
		for yy in range(y - 18, y - 4):
			for dx in 2:
				var edge := zz == z0 or zz == z1 - 1 or yy == y - 18 or yy == y - 5
				b.put(x0 - 1 + dx, yy, zz, &"dtimber" if edge else &"dplank", 0 if edge else 2)
	var cz := (z0 + z1) / 2
	var cy := y - 11
	for dx: int in [-2, 1]:
		for k in range(-4, 4):
			for w in range(-3, 3):
				var foam := k >= 2
				b.put(x0 + dx, cy + k, cz + w, &"ale" if foam else &"dplank", 2 if foam else (0 if w == -3 or w == 2 else 3))
		for k in range(-2, 2):
			b.put(x0 + dx, cy + k, cz + 4, &"dplank", 0)
		b.put(x0 + dx, cy - 2, cz + 3, &"dplank", 0)
		b.put(x0 + dx, cy + 1, cz + 3, &"dplank", 0)
	kit.lantern(Vector3i(x0, y, hz - 22), 4)


## The great hearth on the west wall: deep firebox, a boar turning on the spit, a mantel of trophies.
func _hearth() -> void:
	var x0 := LO.x
	var zc := HEARTH_Z
	b.carve(Vector3i(x0 - 12, FY, zc - 18), Vector3i(x0, FY + 28, zc + 18))
	for y in range(FY, FY + 48):
		for x in range(x0, x0 + 12):
			for z in range(zc - 34, zc + 34):
				var opening := absi(z - zc) < 18 and y < FY + 28 - maxi(0, absi(z - zc) - 13)
				if not opening:
					kit.stone(x, y, z, FY)
	for y in range(FY + 52, HI.y):
		for x in range(x0, x0 + 9):
			for z in range(zc - 22, zc + 22):
				kit.stone(x, y, z, FY)
	for y in range(FY, FY + 28):
		for x in range(x0 - 13, x0):
			for z in range(zc - 19, zc + 19):
				if b.solid(x, y, z) and not (b.solid(x, y, z - 1) and b.solid(x, y, z + 1) and b.solid(x, y + 1, z) and b.solid(x + 1, y, z)):
					b.put(x, y, z, &"drock", 0)
	b.box(Vector3i(x0 + 12, FY, zc - 38), Vector3i(x0 + 20, FY + 1, zc + 38), &"dflag")
	b.box(Vector3i(x0, FY + 48, zc - 38), Vector3i(x0 + 16, FY + 52, zc + 38), &"dtimber")
	# Fire bed and logs.
	for z in range(zc - 14, zc + 14):
		for x in range(x0 - 11, x0):
			if _rnd(x, 3, z) < 0.6:
				b.put(x, FY, z, &"ember", int(_rnd(x, 4, z) * 2.99))
	for i in 3:
		b.box(Vector3i(x0 - 9, FY + 1 + (2 if i == 2 else 0), zc - 10 + i * 6), Vector3i(x0 - 2, FY + 3 + (2 if i == 2 else 0), zc - 7 + i * 6), &"dtimber")
	b.anchors.hearth.append(Vector3(x0 - 5.5, FY + 3, zc + 0.5))
	# The spit: iron uprights, a crank, a boar roasting over the flames.
	for z: int in [zc - 16, zc + 15]:
		b.box(Vector3i(x0 - 6, FY, z), Vector3i(x0 - 5, FY + 16, z + 1), &"iron")
	b.box(Vector3i(x0 - 6, FY + 15, zc - 17), Vector3i(x0 - 5, FY + 16, zc + 18), &"iron")
	b.box(Vector3i(x0 - 6, FY + 12, zc + 17), Vector3i(x0 - 5, FY + 16, zc + 18), &"iron")
	for y in range(FY + 10, FY + 21):
		for z in range(zc - 10, zc + 11):
			for x in range(x0 - 11, x0):
				var n := Vector3((x + 0.5 - (x0 - 5.5)) / 4.5, (y + 0.5 - (FY + 15.5)) / 4.5, (z + 0.5 - zc) / 9.5)
				if n.length() <= 1.0:
					b.put(x, y, z, &"meat", 3 if n.y > 0.4 else (2 if n.y > -0.2 else 1))
	for z: int in [zc - 7, zc + 5]:
		for k in 4:
			b.put(x0 - 4, FY + 10 - k + 3, z, &"meat", 1)
			b.put(x0 - 7, FY + 10 - k + 3, z, &"meat", 1)
	for k in 3:
		b.put(x0 - 5, FY + 16 + k / 2, zc + 10 + k, &"meat", 2)      # snout
	b.put(x0 - 5, FY + 15, zc + 13, &"bread", 2)                    # an apple in its mouth
	# Antlers over the mantel, on a wooden plaque.
	var py := FY + 66
	b.box(Vector3i(x0, py - 4, zc - 4), Vector3i(x0 + 2, py + 5, zc + 4), &"dtimber")
	for side: int in [-1, 1]:
		for k in 14:
			var z := zc + side * (3 + k / 2)
			var y := py + 2 + k / 2
			b.put(x0 + 2, y, z, &"bone", 2 if k > 4 else 1)
			if k == 5 or k == 9 or k == 13:
				for t in 3:
					b.put(x0 + 2, y + t, z - side * t / 2, &"bone", 2)
	# Mantel things: candles, mugs, a jar, a skull.
	var o := Vector3i(x0 + 14, FY + 52, zc - 34)
	var a := Vector3i(0, 0, 1)
	var d := Vector3i(-1, 0, 0)
	var i := 0
	for item: StringName in [&"candle", &"jar", &"bottle", &"candle", &"skull", &"books", &"clock", &"candle", &"bottle"]:
		i += kit.item(item, o + a * i, a, d, i + 50) + 3


## The bar: a heavy panelled counter, the keg rack, back shelves of bottles and mugs.
func _bar() -> void:
	for z in range(BAR_Z0, BAR_Z1):
		for y in range(FY, BAR_TOP):
			for x in range(BAR_X0, BAR_X1):
				var m := posmod(z - BAR_Z0, 24)
				var post := m < 3 or z >= BAR_Z1 - 3
				var panel := not post and y > FY + 4 and y < BAR_TOP - 5 and m > 4 and m < 23
				if y >= BAR_TOP - 2:
					b.put(x, y, z, &"dplank", 3 if y == BAR_TOP - 1 else 2)
				elif y < FY + 2:
					b.put(x, y, z, &"dtimber", 0)
				elif panel and x == BAR_X0:
					b.volume.set_voxel(x, y, z, 0)
				elif panel and x == BAR_X0 + 1:
					b.put(x, y, z, &"dplank", b.line_shade(y, z, floori(z / 6.0), 1))
				else:
					b.put(x, y, z, &"dtimber", 2 if post else 1)
	for z in range(BAR_Z0, BAR_Z1):
		b.put(BAR_X0 - 1, BAR_TOP - 1, z, &"dplank", 3)
		b.put(BAR_X0 - 2, BAR_TOP - 1, z, &"dplank", 2)
		b.put(BAR_X0 - 3, FY + 3, z, &"brass", 1)       # brass foot rail
	# Duckboards behind the bar so the keeper stands tall over it.
	for z in range(BAR_Z0, BAR_Z1):
		for x in range(BAR_X1, BAR_X1 + 26):
			for y in range(FY, FY + 6):
				var slat := posmod(z, 4) != 0 or y < FY + 5
				if slat and (y == FY + 5 or posmod(x - BAR_X1, 12) < 2 or x == BAR_X1 + 25):
					b.put(x, y, z, &"dplank" if y == FY + 5 else &"dtimber", 2 if y == FY + 5 else 1)
	# Lanterns over the bar.
	for z: int in [BAR_Z0 + 18, BAR_Z0 + 72]:
		kit.lantern(Vector3i(BAR_X0 + 8, HI.y - 8, z), 26)
	# Bar stools.
	for z in range(BAR_Z0 + 10, BAR_Z1 - 6, 18):
		kit.stool(Vector3i(BAR_X0 - 8, FY, z))
	# On the bar: mugs, a bowl of stew, coins, a candle, a jug.
	var p := BAR_TOP
	kit.mug(Vector3i(BAR_X0 + 3, p, BAR_Z0 + 8))
	kit.mug(Vector3i(BAR_X0 + 4, p, BAR_Z0 + 30), false)
	kit.plate(Vector3i(BAR_X0 + 5, p, BAR_Z0 + 46), &"stew", 1)
	kit.item(&"coins", Vector3i(BAR_X0 + 2, p, BAR_Z0 + 56), Vector3i(0, 0, 1), Vector3i(1, 0, 0), 4)
	kit.item(&"candle", Vector3i(BAR_X0 + 3, p, BAR_Z0 + 66), Vector3i(0, 0, 1), Vector3i(1, 0, 0), 2)
	kit.mug(Vector3i(BAR_X0 + 3, p, BAR_Z0 + 78))
	kit.item(&"jar", Vector3i(BAR_X0 + 3, p, BAR_Z0 + 86), Vector3i(0, 0, 1), Vector3i(1, 0, 0), 6)
	# Keg rack on the east wall: barrels on their sides, two high, taps facing the room.
	for z in range(BAR_Z0 + 2, BAR_Z1 + 18, 16):
		for level in 2:
			kit.keg(Vector3i(HI.x - 12, FY + 4 + level * 15, z + 7))
		b.box(Vector3i(HI.x - 22, FY, z), Vector3i(HI.x - 2, FY + 4, z + 2), &"dtimber")
	b.box(Vector3i(HI.x - 22, FY, BAR_Z0), Vector3i(HI.x - 20, FY + 34, BAR_Z1 + 18), &"dtimber")
	# Back shelves above the kegs: bottles and hanging mugs.
	for y: int in [FY + 40, FY + 52]:
		b.box(Vector3i(HI.x - 12, y - 2, BAR_Z0), Vector3i(HI.x, y, BAR_Z1 + 18), &"dplank")
		var z := BAR_Z0 + 2
		while z < BAR_Z1 + 12:
			z += kit.item(&"bottles" if _rnd(z, y, 1) < 0.7 else &"jar", Vector3i(HI.x - 10, y, z), Vector3i(0, 0, 1), Vector3i(1, 0, 0), z + y) + 1
	for z in range(BAR_Z0 + 4, BAR_Z1 + 10, 6):
		b.put(HI.x - 1, FY + 37, z, &"iron", 0)
		kit.mug(Vector3i(HI.x - 3, FY + 32, z), false)


## The balcony along the south wall: deck on joists, an edge beam on posts with knee braces, a rail
## (open where the stair arrives), numbered guest-room doors and lanterns between them.
func _balcony() -> void:
	for z in range(BALC_Z, HI.z):
		for x in range(LO.x, HI.x):
			for y in range(DECK_Y - 3, DECK_Y):
				var seam := posmod(x - LO.x, 7) == 0 and y == DECK_Y - 1
				b.put(x, y, z, &"dark" if seam else &"dplank", int(_rnd(floori((x - LO.x) / 7.0), 2, floori(z / 40.0)) * 3.99))
	for x in range(LO.x + 6, HI.x, 16):
		b.box(Vector3i(x, DECK_Y - 8, BALC_Z), Vector3i(x + 3, DECK_Y - 3, HI.z), &"dtimber")
	b.box(Vector3i(LO.x, DECK_Y - 9, BALC_Z - 2), Vector3i(HI.x, DECK_Y - 3, BALC_Z + 2), &"dtimber")
	for x: int in [LO.x + 22, LO.x + 76, HI.x - 20]:
		b.box(Vector3i(x, FY, BALC_Z - 2), Vector3i(x + 5, DECK_Y - 9, BALC_Z + 2), &"dtimber")
		for k in 12:
			b.box(Vector3i(x + 5 + k, DECK_Y - 21 + k, BALC_Z - 1), Vector3i(x + 7 + k, DECK_Y - 19 + k, BALC_Z + 2), &"dtimber")
			b.box(Vector3i(x - 2 - k, DECK_Y - 21 + k, BALC_Z - 1), Vector3i(x - k, DECK_Y - 19 + k, BALC_Z + 2), &"dtimber")
		b.box(Vector3i(x, DECK_Y + 2, BALC_Z - 2), Vector3i(x + 4, DECK_Y + 20, BALC_Z + 2), &"dtimber")
	var gap := Vector2i(STAIR_X + 3, STAIR_X + STAIR_W - 3)
	for x in range(LO.x + 2, HI.x - 1, 12):
		if x + 2 > gap.x and x < gap.y:
			continue
		b.box(Vector3i(x, DECK_Y, BALC_Z - 1), Vector3i(x + 2, DECK_Y + 15, BALC_Z + 1), &"dtimber")
	for x in range(LO.x, HI.x):
		if x >= gap.x and x < gap.y:
			continue
		for z in range(BALC_Z - 2, BALC_Z + 1):
			b.put(x, DECK_Y + 15, z, &"dtimber", 3 if z == BALC_Z - 1 else 2)
			b.put(x, DECK_Y + 16, z, &"dtimber", 3)
	# Guest-room doors through the south wall (the rooms are built by InnRooms); the best room stands open.
	var n := 1
	for x: int in InnRooms.DOOR_X:
		kit.door(Vector3i(x, DECK_Y, HI.z), Vector3i(0, 0, -1), 22, 40, ROOMS_Z - HI.z, n, &"guest", false, n == 2)
		n += 1
	for x: int in [LO.x + 83, LO.x + 157]:
		_sconce(Vector3i(x, DECK_Y + 30, HI.z - 1))


func _sconce(at: Vector3i) -> void:
	b.box(at + Vector3i(-1, -2, -3), at + Vector3i(2, -1, 1), &"iron")
	kit.lantern(at + Vector3i(0, 6, -3), 1)


## The stair: straight up from the middle of the floor to the balcony's front edge, its top tread flush
## with the deck. Boarded sides run down to the floor (closed stringers), a newel post at the foot and
## handrails both sides, which turn into the balcony rail at the top.
func _stair() -> void:
	var x0 := STAIR_X
	var x1 := STAIR_X + STAIR_W
	var zf := BALC_Z - 70
	for s in range(1, 11):
		var top := FY + s * 6
		var z := zf + (s - 1) * 7
		b.box(Vector3i(x0 + 3, top - 2, z), Vector3i(x1 - 3, top, z + 8), &"dplank")
		b.box(Vector3i(x0 + 3, top - 6, z), Vector3i(x1 - 3, top - 2, z + 1), &"dtimber")     # riser
		for xs: int in [x0, x1 - 3]:
			for zz in range(z, z + 7):
				for y in range(FY, top + 1):
					var panel_seam := posmod(zz - zf, 14) == 0 or y == FY
					b.put(xs, y, zz, &"dtimber" if panel_seam else &"dplank", 1 if panel_seam else b.line_shade(y, zz, floori((zz - zf) / 14.0), 2))
					b.put(xs + 1, y, zz, &"dplank", 2)
					b.put(xs + 2, y, zz, &"dplank", 2)
	# Newel posts at the foot, handrails up both sides on balusters.
	for xs: int in [x0, x1 - 3]:
		b.box(Vector3i(xs, FY, zf - 3), Vector3i(xs + 3, FY + 24, zf), &"dtimber")
		b.box(Vector3i(xs - 1, FY + 24, zf - 4), Vector3i(xs + 4, FY + 26, zf + 1), &"dtimber")
		for zz in range(zf, BALC_Z):
			var y := FY + 20 + int((zz - zf) * 6.0 / 7.0)
			b.put(xs + 1, mini(y, DECK_Y + 16), zz, &"dtimber", 3)
			b.put(xs + 1, mini(y, DECK_Y + 16) - 1, zz, &"dtimber", 2)
		for zz in range(zf + 6, BALC_Z, 10):
			var y := FY + 6 + int((zz - zf) / 7.0) * 6
			for k in range(y, FY + 20 + int((zz - zf) * 6.0 / 7.0)):
				b.put(xs + 1, k, zz, &"dtimber", 1)


## The bard's corner under the balcony: a raised platform, a banner, a stool, a lute on its stand.
func _stage() -> void:
	var x0 := LO.x + 2
	var x1 := LO.x + 70
	var z0 := BALC_Z + 2
	for x in range(x0, x1):
		for z in range(z0, HI.z):
			for y in range(FY, FY + 4):
				var edge := x == x1 - 1 or z == z0
				b.put(x, y, z, &"dtimber" if edge else &"dplank", 1 if edge else b.line_shade(x, z, floori(z / 6.0), 2))
	for x in range(x0 + 6, x1 - 6):
		for z in range(z0 + 6, HI.z - 4):
			b.put(x, FY + 4, z, &"rug", 0 if (x - x0 - 6) < 2 or (x1 - 7 - x) < 2 else 1)
	# Banner on the wall behind.
	for x in range(x0 + 14, x0 + 50):
		for y in range(FY + 14, DECK_Y - 12):
			var tail := y < FY + 20 and absi(x - (x0 + 32)) < (FY + 20 - y) * 3
			if tail:
				continue
			var e := mini(x - x0 - 14, x0 + 49 - x)
			var s := 0 if e < 2 else (3 if e < 3 else 1)
			if absi(x - (x0 + 32)) < 5 and absi(y - (FY + 32)) < 5:
				s = 3 if absi(x - (x0 + 32)) + absi(y - (FY + 32)) < 6 else 2
			b.put(x, y, HI.z - 1, &"rug", s)
	b.box(Vector3i(x0 + 12, DECK_Y - 13, HI.z - 2), Vector3i(x0 + 52, DECK_Y - 11, HI.z - 1), &"dtimber")
	kit.stool(Vector3i(x0 + 30, FY + 4, z0 + 16))
	# The lute on its stand: a pear-shaped body, a long neck, a pegbox bent back.
	var l := Vector3i(x0 + 44, FY + 4, z0 + 14)
	b.box(l, l + Vector3i(1, 10, 1), &"dtimber")
	for y in range(0, 10):
		for x in range(-4, 5):
			var r := 4.2 - absf(y - 3.5) * 0.45
			if absf(x) <= r:
				b.put(l.x + x, l.y + 8 + y, l.z + 1, &"bread", 2 if x < 0 else 1)
				b.put(l.x + x, l.y + 8 + y, l.z + 2, &"bread", 0)
	b.put(l.x, l.y + 12, l.z, &"dark")
	for k in range(18, 30):
		b.put(l.x, l.y + k, l.z + 1, &"dtimber", 1)
	b.put(l.x, l.y + 30, l.z + 2, &"dtimber", 0)
	b.put(l.x, l.y + 31, l.z + 3, &"dtimber", 0)
	for k in range(9, 28):
		b.put(l.x, l.y + k, l.z, &"bone", 2)   # strings
	kit.item(&"candle", Vector3i(x0 + 8, FY + 4, z0 + 6), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 3)
	kit.item(&"candle", Vector3i(x1 - 10, FY + 4, z0 + 6), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 4)
	# Storage under the east end of the balcony.
	kit.crate(Vector3i(HI.x - 48, FY, HI.z - 18), Vector3i(16, 14, 16))
	kit.crate(Vector3i(HI.x - 46, FY + 14, HI.z - 16), Vector3i(12, 10, 12))
	kit.barrel(Vector3i(HI.x - 60, FY, HI.z - 10), 6, 15)
	kit.sack(Vector3i(HI.x - 24, FY, HI.z - 10), 5)
	kit.sack(Vector3i(HI.x - 72, FY, HI.z - 8), 4)


## Tables laid for supper: trestles with benches, round tables with stools, armchairs at the fire.
func _tables() -> void:
	_trestle(Vector3i(166, FY, 418), 64)
	_trestle(Vector3i(150, FY, 500), 56)
	_round(Vector3i(194, FY, 452), 9, 3)
	_round(Vector3i(262, FY, 430), 8, 7)
	_round(Vector3i(258, FY, 492), 8, 11)
	kit.armchair(Vector3i(LO.x + 26, FY, HEARTH_Z - 34))
	kit.armchair(Vector3i(LO.x + 26, FY, HEARTH_Z + 20))
	kit.cat(Vector3i(LO.x + 30, FY, HEARTH_Z + 2), &"ginger")


func _trestle(o: Vector3i, len: int) -> void:
	kit.table(o, len, 14, 14)
	kit.bench(o + Vector3i(2, 0, -6), len - 4)
	kit.bench(o + Vector3i(2, 0, 16), len - 4)
	var top := o.y + 14
	var foods: Array[StringName] = [&"bread", &"meat", &"cheese", &"stew"]
	var x := o.x + 6
	var i := 0
	while x < o.x + len - 6:
		var z := o.z + (3 if i % 2 == 0 else 10)
		if i % 3 == 1:
			kit.mug(Vector3i(x, top, z))
		elif i % 5 == 4:
			kit.item(&"candle", Vector3i(x, top, o.z + 6), Vector3i(1, 0, 0), Vector3i(0, 0, 1), i)
		else:
			kit.plate(Vector3i(x, top, z), foods[(i + o.x) % foods.size()], i)
		x += 7
		i += 1


func _round(c: Vector3i, r: int, seed: int) -> void:
	kit.round_table(c, r, 14)
	var top := c.y + 14
	kit.item(&"candle", c + Vector3i(0, 14, -1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), seed)
	kit.mug(c + Vector3i(3, 14, 3))
	kit.plate(c + Vector3i(-3, 14, 3), [&"bread", &"cheese", &"meat"][seed % 3], seed)
	# Dice and a few coins.
	b.put(c.x + 3, top, c.z - 3, &"bone", 2)
	b.put(c.x + 4, top, c.z - 2, &"bone", 2)
	b.put(c.x - 3, top, c.z - 3, &"gold", 2)
	for k in 4:
		var a := k * TAU / 4.0 + seed
		kit.stool(c + Vector3i(int(cos(a) * (r + 5)), 0, int(sin(a) * (r + 5))))


## Who is in tonight (PatronBuilder recipes, animated by VoxelNpc). Seats: benches and stools have
## their tops 9 up; a sitter's anchor is the seat under their neck, facing the table.
func _patrons() -> void:
	var fy := float(FY)
	var p: Array = b.anchors.patrons
	var toward := func(seat: Vector2, c: Vector2) -> float:
		return atan2(c.x - seat.x, c.y - seat.y)
	# The dice game at the round table by the bar: a stout bearded drover and a lean hooded fellow.
	p.append({pos = Vector3(271.5, fy, 438.5), yaw = toward.call(Vector2(271.5, 438.5), Vector2(262, 430)), recipe = {
			girth = 1.2, shirt = &"mustard", legs = &"leather", hair = &"ginger", beard = &"full", held = &"dice", action = &"dice"}})
	p.append({pos = Vector3(253.5, fy, 422.5), yaw = toward.call(Vector2(253.5, 422.5), Vector2(262, 430)), recipe = {
			girth = 0.85, shirt = &"grey", legs = &"trous", hair = &"black", hat = &"hood", hat_group = &"coat", beard = &"stubble",
			held = &"mug", action = &"drink", phase = 3.0}})
	# Two old friends talking at the near round table.
	p.append({pos = Vector3(181.5, fy, 453.5), yaw = toward.call(Vector2(181.5, 453.5), Vector2(194, 452)), recipe = {
			shirt = &"wool", hair = &"beard", hair_style = &"bald", beard = &"long", held = &"mug", action = &"talk"}})
	p.append({pos = Vector3(207.5, fy, 451.5), yaw = toward.call(Vector2(207.5, 451.5), Vector2(194, 452)), recipe = {
			girth = 1.1, shirt = &"plum", hair = &"hair", hat = &"cap", hat_group = &"leather", skin = 1, held = &"mug", action = &"drink", phase = 5.0}})
	# A lone drinker at the far round table.
	p.append({pos = Vector3(271.5, fy, 492.5), yaw = toward.call(Vector2(271.5, 492.5), Vector2(258, 492)), recipe = {
			shirt = &"coat", hair = &"blond", hair_style = &"tied", held = &"mug", action = &"drink", phase = 1.5}})
	# Asleep face-down on the long table, arms folded under his head.
	p.append({pos = Vector3(206.5, fy, 414.5), yaw = 0.0, recipe = {
			girth = 1.15, shirt = &"tunic", hair = &"hair", hair_style = &"long", beard = &"stubble", held = &"none",
			action = &"sleep", eyes = &"shut", head_rest = Vector3(1.05, 0.35, 0.1)}})
	# A pair at the other long table, one telling the story.
	p.append({pos = Vector3(172.5, fy, 496.5), yaw = 0.0, recipe = {
			shirt = &"leather", hair = &"black", beard = &"full", held = &"mug", action = &"talk", phase = 2.0}})
	p.append({pos = Vector3(184.5, fy, 518.5), yaw = PI, recipe = {
			girth = 0.9, shirt = &"wool", hair = &"ginger", hair_style = &"long", held = &"mug", action = &"drink", phase = 4.0}})
	# The old man in the armchair with his pipe.
	p.append({pos = Vector3(154.5, fy, 443.5), yaw = PI / 2.0, recipe = {
			girth = 0.95, shirt = &"grey", legs = &"leather", hair = &"beard", hair_style = &"bald", beard = &"full",
			pipe = true, held = &"mug", action = &"drink", phase = 7.0}})
	# The bard by the hearth, playing to the room.
	p.append({pos = Vector3(170.5, fy, 470.5), yaw = PI / 2.0, recipe = {
			pose = &"stand", girth = 0.9, shirt = &"plum", trim = &"mustard", legs = &"wool", hair = &"blond", hair_style = &"long",
			hat = &"brim", hat_group = &"hat", feather = true, held = &"lute", action = &"strum"}})
	# A carter leaning on the bar, between two stools.
	p.append({pos = Vector3(286.5, fy, 449.5), yaw = PI / 2.0, recipe = {
			pose = &"stand", girth = 1.15, shirt = &"canvas", legs = &"trous", hair = &"hair", hat = &"brim", hat_group = &"leather",
			beard = &"stubble", held = &"mug", action = &"drink", phase = 6.0}})
	# A guest at the balcony rail, looking down on it all.
	p.append({pos = Vector3(250.5, float(DECK_Y), 545.5), yaw = PI, recipe = {
			pose = &"stand", shirt = &"coat", hair = &"ginger", hair_style = &"tied", held = &"mug", action = &"drink", phase = 8.0}})


## A wagon wheel hung on chains, candles round its rim.
func _chandelier(top: Vector3i) -> void:
	var y := top.y - 46
	for dz in range(-15, 16):
		for dx in range(-15, 16):
			var d := Vector2(dx, dz).length()
			var spoke := d < 14.0 and (absi(dx) <= 0 or absi(dz) <= 0 or absi(absi(dx) - absi(dz)) <= 0)
			if absf(d - 14.0) < 1.2:
				b.put(top.x + dx, y, top.z + dz, &"iron", 0)
				b.put(top.x + dx, y + 1, top.z + dz, &"dtimber", 1)
			elif spoke or d < 2.5:
				b.put(top.x + dx, y, top.z + dz, &"dtimber", 2)
	for k in 8:
		var a := k * TAU / 8.0 + 0.39
		var p := Vector3i(top.x + int(cos(a) * 14.0), y + 2, top.z + int(sin(a) * 14.0))
		kit.candle(p, 3)
	for k in 4:
		var a := k * TAU / 4.0 + 0.78
		var foot := Vector3(top.x + cos(a) * 13.0, y + 1, top.z + sin(a) * 13.0)
		var steps := top.y - y
		for s in steps:
			var t := float(s) / steps
			var p := foot.lerp(Vector3(top.x, top.y, top.z), t)
			b.put(int(p.x), int(p.y), int(p.z), &"iron", s % 2)
	b.anchors.lamps.append(Vector3(top.x + 0.5, y + 6, top.z + 0.5))


## A notice board by the door: notes, a wanted poster with a face on it, brass pins.
func _notice_board() -> void:
	var z := LO.z
	var x0 := LO.x + 14
	var x1 := LO.x + 48
	var y0 := FY + 22
	var y1 := FY + 44
	for x in range(x0, x1):
		for y in range(y0, y1):
			var edge := x == x0 or x == x1 - 1 or y == y0 or y == y1 - 1
			b.put(x, y, z, &"dtimber" if edge else &"dplank", 1 if edge else 0)
	var notes := [Vector4i(2, 3, 6, 7), Vector4i(10, 2, 7, 9), Vector4i(19, 4, 5, 6), Vector4i(26, 2, 6, 8), Vector4i(3, 12, 7, 6), Vector4i(18, 12, 6, 7)]
	for i in notes.size():
		var nt: Vector4i = notes[i]
		for x in range(nt.x, nt.x + nt.z):
			for y in range(nt.y, nt.y + nt.w):
				var px := x0 + x
				var py := y0 + y
				var line := posmod(y - nt.y, 2) == 1 and x > nt.x and x < nt.x + nt.z - 1 and _rnd(px, py, i) < 0.8
				b.put(px, py, z + 1, &"dark" if line else (&"wax" if i % 2 == 0 else &"canvas"), 1 if i % 3 else 0)
		b.put(x0 + nt.x + nt.z / 2, y0 + nt.y + nt.w - 1, z + 2, &"brass", 2)
	# The wanted poster: a scowling face.
	var wx := x0 + 10
	var wy := y0 + 2
	for dx in range(2, 5):
		for dy in range(3, 7):
			b.put(wx + dx, wy + dy, z + 2, &"skin", 2)
	b.put(wx + 2, wy + 5, z + 3, &"dark")
	b.put(wx + 4, wy + 5, z + 3, &"dark")
	b.put(wx + 3, wy + 3, z + 3, &"dark")
	for dx in range(2, 5):
		b.put(wx + dx, wy + 7, z + 2, &"hair", 2)
	kit.lantern(Vector3i((x0 + x1) / 2, y1 + 10, z + 3), 1)


func _lanterns(beams: Array[int]) -> void:
	var under := HI.y - 8
	for i in beams.size():
		var x: int = beams[i] + 2
		if i % 2 == 1 and x < BAR_X0 - 10:
			kit.lantern(Vector3i(x, under, 440), 22)
		for z in range(LO.z + 10, BALC_Z - 10, 13):
			if absi(x - 232) < 20 and absi(z - 470) < 20:
				continue
			if _rnd(x, z, 5) < 0.3:
				kit.herbs(Vector3i(x, under, z), z)
			elif _rnd(x, z, 6) < 0.15:
				kit.garlic(Vector3i(x, under, z))
