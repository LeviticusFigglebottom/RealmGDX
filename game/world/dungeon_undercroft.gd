class_name DungeonUndercroft
extends RefCounted
## The level beneath the floor, which ties the dungeon into loops:
##   The inn's cellar: down a stair through the floor behind the bar. Keg racks, a wine lattice, hams
##     and cheeses, sacks, rats, cobwebs, and a smuggler's corner: crates stacked to hide a door.
##   The drains: a vaulted channel from under B2's collapsed floor (the one-way drop lands here) east
##     beneath the guardroom, then south under the cell block (its grates let pale light down) to the
##     interrogation room's floor drain. Fungus grows along the walls.
##   The servants' passage: from a secret door in the back of the Gilded Room's wardrobe, a narrow way
##     behind the guest rooms (with a spy-hole into room 3), then a long stair down to the drains and
##     the smuggler's door into the cellar.

const FY := DungeonBuilder.FY
const UY := 8                                                          # undercroft floor
const CELLAR := {lo = Vector3i(280, UY, 400), hi = Vector3i(356, FY - 4, 530)}
const DRAIN_A := {lo = Vector3i(320, UY, 344), hi = Vector3i(532, 40, 376)}   # west-east
const DRAIN_B := {lo = Vector3i(500, UY, 376), hi = Vector3i(532, 40, 650)}   # south under the block
const PASSAGE := {lo = Vector3i(206, FY + 60, 664), hi = Vector3i(380, FY + 94, 680)}   # behind the rooms
const STAIR_X := Vector2i(364, 380)
const SERVICE := {lo = Vector3i(364, UY, 344), hi = Vector3i(380, UY + 34, 566)}  # bottom of the stair, north to the drain
const HATCH := {lo = Vector3i(320, 40, 466), hi = Vector3i(334, FY + 7, 506)}    # the hole behind the bar
const X := Vector3i(1, 0, 0)
const Z := Vector3i(0, 0, 1)

var b: DungeonBuilder
var k: BedroomKit


func _init(builder: DungeonBuilder) -> void:
	b = builder
	k = BedroomKit.new(builder)


func build() -> void:
	b.carve(CELLAR.lo, CELLAR.hi)
	b.dress(CELLAR, &"flag", &"plank")
	for r: Dictionary in [DRAIN_A, DRAIN_B]:
		b.carve(r.lo, r.hi)
		b.dress(r, &"flag", &"rock")
	b.carve(PASSAGE.lo, PASSAGE.hi)
	b.dress(PASSAGE, &"dirt", &"rock")
	b.carve(SERVICE.lo, SERVICE.hi)
	b.dress(SERVICE, &"dirt", &"rock")
	_servant_stair()
	b.finish(Vector3i(362, UY - 2, 520), Vector3i(382, FY + 96, 682))
	_hatch_stair()
	_cellar()
	_drains()
	_passage()


# ---------- the cellar ----------

## The stair down from behind the bar. You come round the bar's south end and step down into a hole
## through the floor (duckboards and all); stone steps with oak treads descend north, so the stair
## lands in the open middle of the cellar rather than against a wall. Rails on both long sides, the
## hatch propped open at the far end.
func _hatch_stair() -> void:
	b.carve(HATCH.lo, HATCH.hi)
	for s in range(1, 11):                 # risers of a quarter of a metre, as everywhere below
		var top := FY - s * 4
		var z0 := HATCH.hi.z - s * 5
		for y in range(UY, top):
			for z in range(z0, z0 + 5):
				for x in range(HATCH.lo.x, HATCH.hi.x):
					if y == top - 1:
						b.put(x, y, z, &"dtimber" if z == z0 else &"dplank", 1 if z == z0 else b.line_shade(x, z, s, 0))
					else:
						var c := b.cobble(x + z, y, 8.0)
						if c.x < 1.0:
							b.put(x, y, z, &"dmortar", 0)
						else:
							b.put(x, y, z, &"dcobble", 1 + int(c.y * 3.99))
	b.finish(Vector3i(HATCH.lo.x - 2, 38, HATCH.lo.z - 14), Vector3i(HATCH.hi.x + 2, FY + 1, HATCH.hi.z + 2))
	var rail_y := FY + 6           # the duckboards' top
	for z in range(HATCH.lo.z - 1, HATCH.hi.z):
		for x: int in [HATCH.lo.x - 1, HATCH.hi.x]:
			b.put(x, rail_y + 14, z, &"dtimber", 3)
			if float(posmod(z, 9)) == 2 or z == HATCH.lo.z - 1:
				for y in range(FY, rail_y + 14):
					b.put(x, y, z, &"dtimber", 1)
	for x in range(HATCH.lo.x - 1, HATCH.hi.x + 1):
		b.put(x, rail_y + 14, HATCH.lo.z - 1, &"dtimber", 3)
	for x in range(HATCH.lo.x, HATCH.hi.x):       # the hatch, propped upright at the far (north) end
		for y in range(rail_y, rail_y + 16):
			b.put(x, y, HATCH.lo.z - 2, &"dark" if posmod(x - HATCH.lo.x, 5) == 0 else &"dplank", 1)
		b.put(x, rail_y + 4, HATCH.lo.z - 3, &"iron", 0)
		b.put(x, rail_y + 12, HATCH.lo.z - 3, &"iron", 0)


## Laid out around the stair block in the middle: a walkway all the way round it. Kegs on the west
## wall, the wine lattice on the north, the larder (cheese shelf, hams, flour sacks) along the south,
## and the smugglers' corner on the east, their crates stacked either side of a door.
func _cellar() -> void:
	var lo: Vector3i = CELLAR.lo
	var hi: Vector3i = CELLAR.hi
	k.beams(lo, hi, 26, 10)
	# Keg racks two high down the west wall (they stop short of the south-west corner).
	for z in range(lo.z + 6, hi.z - 26, 16):
		for level in 2:
			k.keg(Vector3i(lo.x + 13, lo.y + 7 + level * 15, z + 7))
		b.box(Vector3i(lo.x + 1, lo.y, z), Vector3i(lo.x + 24, lo.y + 2, z + 2), &"dtimber")
	b.box(Vector3i(lo.x + 22, lo.y, lo.z + 4), Vector3i(lo.x + 24, lo.y + 34, hi.z - 24), &"dtimber")
	# The wine lattice on the north wall: a diamond grid of laths, a bottle in most diamonds.
	for x in range(lo.x + 30, lo.x + 70):
		for y in range(lo.y, lo.y + 30):
			var u := posmod(x + y, 8)
			var v := posmod(x - y, 8)
			if u == 0 or v == 0:
				b.put(x, y, lo.z, &"dtimber", 1)
			elif u == 4 and v == 4 and VoxelVolume.hash3(x, y, 7) < 0.85:
				for d in 3:
					b.put(x, y, lo.z + d, &"potion" if d < 2 else &"dark", int(VoxelVolume.hash3(x, y, 2) * 4.99) if d < 2 else 0)
	# The larder on the south wall: a shelf of cheese wheels, hams hung above it, flour sacks in the
	# south-east corner; a chest of the house's silver in the south-west corner.
	var sz := hi.z - 8
	for x in range(312, 334):
		for z in range(sz, hi.z):
			b.put(x, lo.y + 16, z, &"dplank", 2)
	for x: int in [312, 332]:
		b.box(Vector3i(x, lo.y, sz), Vector3i(x + 2, lo.y + 16, hi.z), &"dtimber")
	for c in 3:
		var cx := 316 + c * 7
		for y in range(lo.y + 17, lo.y + 20):
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					if Vector2(dx, dz).length() < 2.6:
						b.put(cx + dx, y, hi.z - 4 + dz, &"cheese", 2 if y == lo.y + 19 else 1)
	for i in 3:
		var hx := 316 + i * 7
		var hz := hi.z - 3
		k.chain(Vector3i(hx, hi.y - 1, hz), 3)
		for y in range(hi.y - 13, hi.y - 4):
			for dz in range(-2, 3):
				for dx in range(-3, 4):
					var r := Vector3(dx, (y - (hi.y - 8)) * 0.6, dz * 1.3).length()
					if r < 3.2:
						b.put(hx + dx, y, hz + dz, &"meat", 3 if dx < 0 and y > hi.y - 9 else 2)
	for i in 5:
		k.sack(Vector3i(344 + (i % 2) * 6, lo.y, hi.z - 6 - (i / 2) * 7), 4)
	k.chest(Vector3i(lo.x + 6, lo.y, hi.z - 10), X, Z, false)
	# The smugglers' corner on the east wall: crates stacked either side of a door, one shoved
	# aside; their own chest of contraband, lid up, by the door.
	k.door(Vector3i(hi.x, lo.y, 483), -X, 14, 30, STAIR_X.x - hi.x, 0, &"plain")
	for c: Array in [[Vector3i(hi.x - 10, lo.y, 458), Vector3i(10, 14, 12)], [Vector3i(hi.x - 9, lo.y + 14, 460), Vector3i(8, 10, 8)],
			[Vector3i(hi.x - 10, lo.y, 494), Vector3i(10, 14, 12)], [Vector3i(hi.x - 9, lo.y + 14, 496), Vector3i(8, 10, 8)],
			[Vector3i(hi.x - 10, lo.y, 438), Vector3i(10, 10, 10)]]:
		k.crate(c[0], c[1])
	k.chest(Vector3i(hi.x - 9, lo.y, 436), -Z, X, true)
	k.candle(Vector3i(hi.x - 5, lo.y + 24, 464), 2)
	for p: Vector3i in [Vector3i(lo.x + 30, lo.y, lo.z + 30), Vector3i(lo.x + 40, lo.y, hi.z - 14), Vector3i(hi.x - 16, lo.y, lo.z + 14)]:
		k.rat(p, X if p.x < lo.x + 50 else -Z)
	k.cobweb(Vector3i(lo.x, hi.y - 1, lo.z), Z, X, 10)
	k.cobweb(Vector3i(hi.x - 1, hi.y - 1, hi.z - 1), -Z, -X, 10)
	k.lantern(Vector3i(327, hi.y - 1, 430), 1)          # over the open floor at the stair's foot
	k.lantern(Vector3i(hi.x - 6, hi.y - 1, 520), 1)     # in the corner over the sacks


# ---------- the drains ----------

func _drains() -> void:
	# A water channel down the middle with a walkway either side.
	for z in range(DRAIN_A.lo.z, DRAIN_A.hi.z):
		for x in range(DRAIN_A.lo.x, DRAIN_A.hi.x):
			if absi(z - 360) <= 4 and not (x >= DRAIN_B.lo.x and x < DRAIN_B.hi.x):
				_channel(x, z)
	for z in range(DRAIN_A.lo.z, DRAIN_B.hi.z):
		for x in range(512, 520):
			_channel(x, z)
	for z in range(DRAIN_A.lo.z, DRAIN_B.hi.z):
		for x in range(DRAIN_A.lo.x, DRAIN_B.hi.x):
			var in_a := z < DRAIN_A.hi.z
			var in_b := x >= DRAIN_B.lo.x and z >= DRAIN_A.lo.z
			if not (in_a or in_b):
				continue
			for y in range(UY, UY + 10):     # moss creeping up the walls
				for n: Vector3i in [X, -X, Z, -Z]:
					var q := Vector3i(x, y, z) + n
					if b.solid(q.x, q.y, q.z) and not b.solid(x, y, z) and VoxelVolume.value_noise(q.x / 5.0 + q.z / 5.0, y / 3.0, 12) > 0.4 + (y - UY) * 0.05:
						b.put(q.x, q.y, q.z, &"dmoss", int(VoxelVolume.hash3(q.x, y, q.z) * 2.99))
	# Arches across the vault every so often.
	for x in range(DRAIN_A.lo.x + 16, DRAIN_B.lo.x, 32):
		for z in range(DRAIN_A.lo.z, DRAIN_A.hi.z):
			for y in range(34, 40):
				b.put(x, y, z, &"dcobble", 0)
				b.put(x + 1, y, z, &"dcobble", 1)
	for z in range(DRAIN_B.lo.z + 20, DRAIN_B.hi.z, 32):
		for x in range(DRAIN_B.lo.x, DRAIN_B.hi.x):
			for y in range(34, 40):
				b.put(x, y, z, &"dcobble", 0)
				b.put(x, y, z + 1, &"dcobble", 1)
	for p: Vector2i in [Vector2i(360, 348), Vector2i(420, 372), Vector2i(470, 347), Vector2i(504, 420), Vector2i(528, 480), Vector2i(504, 540), Vector2i(528, 610)]:
		b.fungus(p.x, p.y, UY, 4)
	k.rat(Vector3i(440, UY, 349), X)
	k.rat(Vector3i(526, UY, 520), -Z)
	k.skeleton(Vector3i(528, UY, 590), -Z, X)          # someone who didn't find the way out


func _channel(x: int, z: int) -> void:
	b.volume.set_voxel(x, UY - 1, z, 0)
	b.liquid(x, UY - 2, z)


# ---------- the servants' passage ----------

## From the end of the passage behind the guest rooms (left flat as a top landing) down to the
## service tunnel: three flights of plank-and-timber steps with two landings between, each landing
## lit by a candle in a niche. Solid stone under every tread.
func _servant_stair() -> void:
	var z := PASSAGE.lo.z
	var top: int = PASSAGE.lo.y
	for s in range(1, 26):
		var rest: int = 8 if s == 10 else (7 if s == 18 else 0)     # the two landings
		if rest > 0:
			_stair_piece(z - rest, z, top, true)
			_candle_niche(top, z - 4)
			z -= rest
		z -= 5
		top -= 4
		_stair_piece(z, z + 5, top, false)
	_candle_niche(PASSAGE.lo.y, PASSAGE.lo.z + 8)


func _stair_piece(z0: int, z1: int, top: int, landing: bool) -> void:
	b.carve(Vector3i(STAIR_X.x, top, z0), Vector3i(STAIR_X.y, top + 34, z1))
	for z in range(z0, z1):
		for x in range(STAIR_X.x, STAIR_X.y):
			for y in range(UY, top - 1):
				b.put(x, y, z, &"dcobble", 1 + int(VoxelVolume.hash3(x / 3, y / 3, z / 3) * 2.99))
			var nose := not landing and z == z0
			b.put(x, top - 1, z, &"dtimber" if nose else &"dplank", 1 if nose else b.line_shade(z, x, floori(x / 5.0), z0))


func _candle_niche(top: int, zc: int) -> void:
	for y in range(top + 10, top + 17):
		for z in range(zc - 2, zc + 3):
			for x in range(STAIR_X.y, STAIR_X.y + 3):
				b.volume.set_voxel(x, y, z, 0)
		b.put(STAIR_X.y + 3, y, zc, &"dcobble", 0)
	for z in range(zc - 2, zc + 3):
		for x in range(STAIR_X.y, STAIR_X.y + 3):
			b.put(x, top + 9, z, &"dcobble", 3)
	k.candle(Vector3i(STAIR_X.y + 1, top + 10, zc), 3)


func _passage() -> void:
	var lo: Vector3i = PASSAGE.lo
	var hi: Vector3i = PASSAGE.hi
	for x in range(lo.x + 4, hi.x - 16, 26):
		b.box(Vector3i(x, lo.y, lo.z), Vector3i(x + 2, hi.y - 2, lo.z + 2), &"dtimber")
		b.box(Vector3i(x, lo.y, hi.z - 2), Vector3i(x + 2, hi.y - 2, hi.z), &"dtimber")
		b.box(Vector3i(x, hi.y - 2, lo.z), Vector3i(x + 2, hi.y, hi.z), &"dtimber")
	# Through the back of the Gilded Room's wardrobe (the room builds the wardrobe and its secret door).
	b.carve(Vector3i(InnRooms.SECRET_X, lo.y, 660), Vector3i(InnRooms.SECRET_X + 14, lo.y + 32, lo.z))
	# A spy-hole into the adventurers' room, and a stool someone sat on to use it.
	b.carve(Vector3i(314, lo.y + 22, 660), Vector3i(316, lo.y + 23, lo.z))
	k.stool(Vector3i(315, lo.y, lo.z + 5))
	k.cobweb(Vector3i(lo.x, hi.y - 1, lo.z), X, Z, 8)
	k.candle(Vector3i(lo.x + 40, lo.y, hi.z - 2), 3)
	k.candle(Vector3i(lo.x + 120, lo.y, hi.z - 2), 3)
	k.rat(Vector3i(lo.x + 80, lo.y, lo.z + 8), X)
