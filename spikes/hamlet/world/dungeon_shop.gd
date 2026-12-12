class_name DungeonShop
extends RefCounted
## The dungeon shop: a warm, cluttered haven off the east side of the hall. Customers get a hearth,
## a rug with a sleeping cat, an armchair and candlelight; behind a heavy counter the keeper's hoard
## climbs to the rafters: crammed shelves, a weapon wall, crates, barrels, sacks, a heap of gold.
## Every piece of furniture and stock is a small kit function the generator can reuse.

const FY := DungeonBuilder.FY
const LO := Vector3i(432, FY, 150)
const HI := Vector3i(616, FY + 88, 300)
const PASSAGE_LO := Vector3i(400, FY, 238)
const PASSAGE_HI := Vector3i(432, FY + 48, 270)
const CX0 := 538               # counter: customer face
const CX1 := 550               # counter: keeper side
const CZ0 := 170               # the counter runs from here to the south wall (a lifted flap at the north end)
const TOP := FY + 18           # first voxel above the counter top
const HEARTH_X := 484
const SHELF_X := HI.x - 14     # front of the shelf wall behind the counter

var b: DungeonBuilder
var kit: DungeonKit
var _beams: Array[int] = []


func _init(builder: DungeonBuilder) -> void:
	b = builder
	kit = DungeonKit.new(builder)


func build() -> void:
	b.carve(LO, HI)
	b.carve(PASSAGE_LO, PASSAGE_HI)
	b.dress({lo = LO, hi = HI}, &"plank", &"plank")
	b.dress({lo = PASSAGE_LO, hi = PASSAGE_HI}, &"flag", &"plank")
	kit.wainscot(LO, HI, FY + 20)
	_beams = kit.beams(LO, HI, 30)
	_doorway()
	_sign()
	_hearth()
	_rug()
	_cosy_corner()
	_counter()
	_shelves()
	_weapon_wall()
	_hoard()
	_hanging()
	# The keeper stands on a crate behind the counter, so he can lean on it.
	kit.crate(Vector3i(551, FY, 216), Vector3i(12, 6, 20))
	b.anchors.trader = {pos = Vector3(557.5, FY + 6, 226.0), yaw = -PI / 2.0}


# ---------- helpers ----------

## Timber door frames on both ends of the passage, the door swung open inside, a bell over it.
func _doorway() -> void:
	var z0 := PASSAGE_LO.z
	var z1 := PASSAGE_HI.z
	var h := PASSAGE_HI.y
	for side: int in [LO.x, PASSAGE_LO.x - 4]:
		b.box(Vector3i(side, FY, z0 - 5), Vector3i(side + 4, h + 5, z0), &"dtimber")
		b.box(Vector3i(side, FY, z1), Vector3i(side + 4, h + 5, z1 + 5), &"dtimber")
		b.box(Vector3i(side, h, z0 - 5), Vector3i(side + 4, h + 5, z1 + 5), &"dtimber")
	# The door hangs in the inner frame and stands open, welcoming (a DungeonDoor).
	b.anchors.doors.append({hinge = Vector3(LO.x + 2, FY, z0), along = Vector3i(0, 0, 1), out = Vector3i(1, 0, 0),
			w = z1 - z0, h = h - FY, style = &"plain", open = true})
	# Shop bell on a bracket inside the door.
	b.box(Vector3i(LO.x + 4, h + 1, (z0 + z1) / 2), Vector3i(LO.x + 9, h + 2, (z0 + z1) / 2 + 1), &"iron")
	for k in 3:
		for dz in range(-k, k + 1):
			b.put(LO.x + 8 + 0, h - k, (z0 + z1) / 2 + dz, &"brass", 2 - k)


## The hanging sign out in the hall: a painted board (a gold coin and a red potion) swinging from an
## iron bracket over the passage, a lantern at the bracket's end.
func _sign() -> void:
	var wall := PASSAGE_LO.x - 4      # face of the hall-side frame
	var z := PASSAGE_LO.z - 8
	var y := FY + 66
	b.box(Vector3i(wall - 22, y, z), Vector3i(wall, y + 1, z + 1), &"iron")
	b.box(Vector3i(wall - 3, y - 6, z), Vector3i(wall, y - 5, z + 1), &"iron")
	for k in 6:
		b.put(wall - 3 - k, y - 6 + k, z, &"iron", 0)       # brace
	for x: int in [wall - 18, wall - 6]:
		for k in range(1, 4):
			b.put(x, y - k, z, &"iron", 1)                  # chains
	var x0 := wall - 21
	var x1 := wall - 3
	var y0 := y - 18
	var y1 := y - 4
	for x in range(x0, x1):
		for yy in range(y0, y1):
			for dz in 2:
				var edge := x == x0 or x == x1 - 1 or yy == y0 or yy == y1 - 1
				b.put(x, yy, z - 1 + dz, &"dtimber" if edge else &"dplank", 0 if edge else 2)
	# Painted on both faces: a gold coin and a potion bottle.
	var cy := (y0 + y1) / 2
	for dz: int in [-2, 1]:
		for dx in range(-4, 5):
			for dy in range(-4, 5):
				var d := Vector2(dx, dy).length()
				if d <= 4.2:
					b.put(x0 + 6 + dx, cy + dy, z + dz, &"gold", 1 if d > 3.2 else (3 if dx + dy < -1 else 2))
		for dy in range(-4, 4):
			var w := 2 if dy < 1 else (1 if dy == 1 else 0)
			for dx in range(-w, w + 1):
				b.put(x1 - 5 + dx, cy + dy, z + dz, &"potion", 0)
		b.put(x1 - 5, cy + 4, z + dz, &"dtimber", 3)
	kit.lantern(Vector3i(wall - 22, y, z), 4)


## Stone hearth on the north wall: a deep firebox with logs and embers, a timber mantel loaded with
## knick-knacks, the chimney breast rising to the ceiling, a hearthstone and a pot on a hook.
func _hearth() -> void:
	var z0 := LO.z
	var hx := HEARTH_X
	b.carve(Vector3i(hx - 13, FY, z0 - 10), Vector3i(hx + 13, FY + 22, z0))
	for y in range(FY, FY + 40):
		for z in range(z0, z0 + 10):
			for x in range(hx - 26, hx + 26):
				var opening := absi(x - hx) < 13 and y < FY + 22 - maxi(0, absi(x - hx) - 9)
				if not opening:
					kit.stone(x, y, z, FY)
	for y in range(FY + 44, HI.y):
		for z in range(z0, z0 + 8):
			for x in range(hx - 18, hx + 18):
				kit.stone(x, y, z, FY)
	# Soot-black firebox, hearthstone, mantel.
	for y in range(FY, FY + 22):
		for z in range(z0 - 11, z0):
			for x in range(hx - 14, hx + 14):
				if b.solid(x, y, z) and not (b.solid(x + 1, y, z) and b.solid(x - 1, y, z) and b.solid(x, y + 1, z) and b.solid(x, y, z + 1)):
					b.put(x, y, z, &"drock", 0)
	b.box(Vector3i(hx - 30, FY, z0 + 10), Vector3i(hx + 30, FY + 1, z0 + 16), &"dflag")
	b.box(Vector3i(hx - 30, FY + 40, z0), Vector3i(hx + 30, FY + 44, z0 + 14), &"dtimber")
	# Logs and coals.
	for i in 3:
		var y := FY + 1 + (2 if i == 2 else 0)
		var x := hx - 8 + i * 6 if i < 2 else hx - 2
		b.box(Vector3i(x - 5, y, z0 - 6), Vector3i(x + 5, y + 2, z0 - 3), &"dtimber")
	for x in range(hx - 10, hx + 10):
		for z in range(z0 - 9, z0):
			if kit.rnd(x, 1, z) < 0.6:
				b.put(x, FY, z, &"ember", int(kit.rnd(x, 2, z) * 2.99))
	b.anchors.hearth.append(Vector3(hx + 0.5, FY + 3, z0 - 4.5))
	# A pot hanging on a hook over the fire.
	for k in range(FY + 13, FY + 21):
		b.put(hx, k, z0 - 5, &"iron", 0)
	for y in range(FY + 9, FY + 13):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if absi(dx) + absi(dz) < 4:
					b.put(hx + dx, y, z0 - 5 + dz, &"iron", 0 if y < FY + 12 else 1)
	# Mantel shelf: candles, jars, a skull, a little brass clock, bottles.
	var o := Vector3i(hx - 28, FY + 44, z0 + 13)
	var a := Vector3i(1, 0, 0)
	var d := Vector3i(0, 0, -1)
	var i := 0
	for item: StringName in [&"candle", &"jar", &"bottle", &"skull", &"clock", &"books", &"bottle", &"jar", &"candle"]:
		i += kit.item(item, o + a * i, a, d, i) + 1


func _rug() -> void:
	var x0 := HEARTH_X - 27
	var x1 := HEARTH_X + 27
	var z0 := LO.z + 20
	var z1 := LO.z + 62
	var cx := (x0 + x1) / 2
	var cz := (z0 + z1) / 2
	for z in range(z0 - 2, z1 + 2):
		for x in range(x0, x1):
			if z < z0 or z >= z1:
				if posmod(x, 2) == 0:
					b.put(x, FY, z, &"canvas", 1)    # fringe
				continue
			var e := mini(mini(x - x0, x1 - 1 - x), mini(z - z0, z1 - 1 - z))
			var dd := absi(x - cx) + absi(z - cz)
			var s := 1
			if e < 2:
				s = 0
			elif e == 2 or e == 5:
				s = 3
			elif dd < 6:
				s = 3 if dd < 3 else 0
			elif posmod(dd, 7) == 0:
				s = 2
			b.put(x, FY, z, &"rug", s)


## Customer side: a sleeping cat on the rug, an armchair by the fire, a little table with a candle and
## a mug, a barrel of swords for sale, a pot of glowing fungus by the door.
func _cosy_corner() -> void:
	kit.cat(Vector3i(HEARTH_X + 4, FY + 1, LO.z + 34))
	kit.armchair(Vector3i(450, FY, LO.z + 22))
	# Round table + stool.
	var t := Vector3i(458, FY, 284)
	for dz in range(-6, 7):
		for dx in range(-6, 7):
			if dx * dx + dz * dz <= 38:
				b.put(t.x + dx, FY + 12, t.z + dz, &"dplank", 2 if dx * dx + dz * dz < 26 else 1)
	b.box(Vector3i(t.x - 1, FY, t.z - 1), Vector3i(t.x + 1, FY + 12, t.z + 1), &"dtimber")
	b.box(Vector3i(t.x - 4, FY, t.z - 4), Vector3i(t.x + 4, FY + 1, t.z + 4), &"dtimber")
	kit.item(&"candle", Vector3i(t.x - 2, FY + 13, t.z - 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 1)
	# A mug and a few cards.
	for k in 3:
		for dz in range(0, 3):
			for dx in range(0, 3):
				if not (dx == 1 and dz == 1) or k == 0:
					b.put(t.x + 2 + dx, FY + 13 + k, t.z + dz, &"clay", 1)
	b.put(t.x + 5, FY + 14, t.z + 1, &"clay", 0)
	for c in 3:
		b.put(t.x - 3 + c * 2, FY + 13, t.z + 3 + (c % 2), &"bone", 2)
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			if dx * dx + dz * dz <= 10:
				b.put(t.x + 12 + dx, FY + 8, t.z + dz, &"dplank", 2)
	for p: Vector2i in [Vector2i(10, -2), Vector2i(14, -2), Vector2i(12, 2)]:
		b.box(Vector3i(t.x + p.x, FY, t.z + p.y), Vector3i(t.x + p.x + 1, FY + 8, t.z + p.y + 1), &"dtimber")
	kit.barrel(Vector3i(CX0 - 10, FY, HI.z - 10), 6, 14)
	for s in 4:
		var p := Vector3i(CX0 - 12 + (s % 2) * 4, FY + 14, HI.z - 12 + (s / 2) * 4)
		b.box(p, p + Vector3i(1, 4 + s, 1), &"dtimber")
		b.box(p + Vector3i(-2, 4 + s, 0), p + Vector3i(3, 5 + s, 1), &"brass")
		b.put(p.x, p.y + 6 + s, p.z, &"brass", 2)
	# Glowing fungus in a clay pot.
	var pot := Vector3i(LO.x + 10, FY, 222)
	for y in range(FY, FY + 6):
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dz * dz <= 9 + (y - FY):
					b.put(pot.x + dx, y, pot.z + dz, &"clay", 1 if dx + dz < 0 else 0)
	b.fungus(pot.x, pot.z, FY + 6, 4)


## The counter: a framed panel front with an overhanging top, crowded with the keeper's things.
func _counter() -> void:
	for z in range(CZ0, HI.z):
		for y in range(FY, TOP):
			for x in range(CX0, CX1):
				var m := posmod(z - CZ0, 26)
				var post := m < 3 or z >= HI.z - 3
				var panel := not post and y > FY + 4 and y < TOP - 5 and m > 4 and m < 25   # inset panel
				if y >= TOP - 2:
					b.put(x, y, z, &"dplank", 3 if y == TOP - 1 else 2)
				elif y < FY + 2:
					b.put(x, y, z, &"dtimber", 0)
				elif panel and x == CX0:
					b.volume.set_voxel(x, y, z, 0)
				elif panel and x == CX0 + 1:
					b.put(x, y, z, &"dplank", b.line_shade(y, z, floori(z / 6.0), 0))
				else:
					b.put(x, y, z, &"dtimber", 2 if post else 1)
	for z in range(CZ0, HI.z):
		b.put(CX0 - 1, TOP - 1, z, &"dplank", 3)       # overhang
		b.put(CX0 - 2, TOP - 1, z, &"dplank", 2)
	# Lifted flap at the north end.
	b.box(Vector3i(CX0, TOP, CZ0 - 1), Vector3i(CX1, TOP + 14, CZ0), &"dplank")
	# Things on the counter (front edge toward the customer).
	var o := Vector3i(CX0, TOP, CZ0 + 4)
	var a := Vector3i(0, 0, 1)
	var d := Vector3i(1, 0, 0)
	var i := 0
	for item: StringName in [&"candle", &"scales", &"ledger", &"coins", &"bell", &"jar", &"skull_candle", &"coins", &"box", &"bottle", &"bottle", &"candle", &"books"]:
		if item == &"ledger" or item == &"scales":
			i += 3
		i += kit.item(item, o + a * i, a, d, i) + 2
		if i > HI.z - CZ0 - 12:
			break


## Floor-to-ceiling shelves on the east wall behind the counter, crammed.
func _shelves() -> void:
	var levels := [FY + 14, FY + 28, FY + 42, FY + 56, FY + 70]
	var uprights: Array[int] = []
	for z in range(LO.z + 26, HI.z - 2, 38):
		uprights.append(z)
	uprights.append(HI.z - 2)
	for z: int in uprights:
		b.box(Vector3i(SHELF_X, FY, z), Vector3i(HI.x, HI.y - 7, z + 3), &"dtimber")
	for y: int in levels:
		b.box(Vector3i(SHELF_X, y - 2, LO.z + 26), Vector3i(HI.x, y, HI.z - 2), &"dplank")
		b.box(Vector3i(SHELF_X - 1, y - 2, LO.z + 26), Vector3i(SHELF_X, y - 1, HI.z - 2), &"dtimber")
	for bay in uprights.size() - 1:
		var z0: int = uprights[bay] + 3
		var z1: int = uprights[bay + 1]
		for y: int in levels:
			_stock(z0 + 1, z1, y, 12)
		# Under the bottom shelf: big jars and sacks.
		var z := z0 + 1
		while z < z1 - 11:
			if kit.rnd(z, 3, 9) < 0.4:
				kit.sack(Vector3i(SHELF_X + 6, FY, z + 5), 5)
				z += 12
			else:
				z += kit.item(&"jar", Vector3i(SHELF_X + 2, FY, z), Vector3i(0, 0, 1), Vector3i(1, 0, 0), z) + 2


## Fills one shelf run with an unplanned jumble of stock.
func _stock(z0: int, z1: int, y: int, depth: int) -> void:
	var a := Vector3i(0, 0, 1)
	var d := Vector3i(1, 0, 0)
	var z := z0
	while z < z1 - 12:
		var r := kit.rnd(z, y, 77)
		var item: StringName
		if r < 0.26:
			item = &"bottles"
		elif r < 0.42:
			item = &"jar"
		elif r < 0.6:
			item = &"books"
		elif r < 0.7:
			item = &"box"
		elif r < 0.78:
			item = &"scrolls"
		elif r < 0.84:
			item = &"skull"
		elif r < 0.91:
			item = &"coins"
		elif r < 0.95:
			item = &"candle"
		else:
			z += 2
			continue
		var back := int(kit.rnd(z, y, 3) * 3.0)
		z += kit.item(item, Vector3i(SHELF_X + 1 + back, y, z), a, d, z + y) + int(kit.rnd(z, y, 5) * 2.0)


## Swords, axes, a spear and shields hung on the north wall behind the counter.
func _weapon_wall() -> void:
	var z := LO.z
	for y: int in [FY + 22, FY + 50]:
		b.box(Vector3i(CX1 + 8, y, z), Vector3i(SHELF_X - 2, y + 2, z + 2), &"dtimber")
	var x := CX1 + 10
	var n := 0
	while x < SHELF_X - 6:
		match n % 5:
			0, 3:
				kit.sword(Vector3i(x, FY + 26, z + 1))
				x += 6
			1:
				kit.shield(Vector3i(x + 6, FY + 62, z), n)
				x += 14
			2:
				kit.axe(Vector3i(x, FY + 24, z + 1))
				x += 8
			4:
				b.box(Vector3i(x, FY + 2, z + 2), Vector3i(x + 1, HI.y - 10, z + 3), &"dtimber")
				for k in 5:
					for w in range(-2 + k / 2, 3 - k / 2):
						b.put(x + w, HI.y - 10 + k, z + 2, &"iron", 1)
				x += 6
		n += 1


## The hoard: crates stacked to the beams, barrels, bulging sacks, rolled rugs, a suit of armour,
## an open chest overflowing into a heap of gold.
func _hoard() -> void:
	kit.crate(Vector3i(584, FY, 262), Vector3i(16, 14, 16))
	kit.crate(Vector3i(586, FY + 14, 264), Vector3i(14, 12, 14))
	kit.crate(Vector3i(588, FY + 26, 268), Vector3i(12, 10, 12))
	kit.crate(Vector3i(566, FY, 282), Vector3i(14, 12, 14))
	kit.barrel(Vector3i(576, FY, 270), 6, 15)
	kit.barrel(Vector3i(594, FY, 246), 6, 15)
	kit.sack(Vector3i(573, FY + 12, 289), 5)
	kit.sack(Vector3i(560, FY, 272), 5)
	kit.sack(Vector3i(594, FY + 36, 274), 4)
	for i in 3:
		var p := Vector3i(560 + i * 4, FY, 296)
		for k in 26 - i * 3:
			for dx in 3:
				for dz in 3:
					b.put(p.x + dx + k / 9, FY + k, p.z - dz, &"rug", (i + dx + k / 4) % 4)
	kit.armour(Vector3i(590, FY, 226))
	# Chest, lid thrown back, gold spilling out over the floor.
	var c := Vector3i(560, FY, 248)
	b.box(c, c + Vector3i(14, 8, 9), &"dtimber")
	b.box(c + Vector3i(1, 2, 1), c + Vector3i(13, 8, 8), &"dplank")
	for x: int in [c.x, c.x + 13]:
		b.box(Vector3i(x, FY, c.z), Vector3i(x + 1, FY + 8, c.z + 9), &"iron")
	b.box(c + Vector3i(0, 8, 9), c + Vector3i(14, 18, 11), &"dtimber")
	b.box(c + Vector3i(6, 4, -1), c + Vector3i(8, 6, 0), &"brass")
	b.volume.fill_blob(Vector3(c.x + 7, FY + 7, c.z + 4), Vector3(7, 4, 5), PackedInt32Array(b.pal.groups[&"gold"]), 0.5, 3, true)
	b.volume.fill_blob(Vector3(c.x + 7, FY, c.z - 4), Vector3(12, 4, 8), PackedInt32Array(b.pal.groups[&"gold"]), 0.6, 4, true)
	for k in 26:
		var x := c.x - 8 + int(kit.rnd(k, 1, 2) * 30.0)
		var z := c.z - 14 + int(kit.rnd(k, 3, 4) * 12.0)
		if not b.solid(x, FY, z):
			b.put(x, FY, z, &"gold", 2 + int(kit.rnd(k, 5, 6) * 1.99))
	kit.item(&"bottle", Vector3i(c.x + 16, FY, c.z - 6), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 9)
	kit.item(&"skull", Vector3i(c.x - 6, FY, c.z - 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 3)


## From the beams: herb bundles, strings of garlic, dried fish, pots, a birdcage, and the lanterns.
func _hanging() -> void:
	var under := HI.y - 8
	var lamps := {1: [192, 262], 2: [226], 3: [244], 4: [200]}
	for bi in _beams.size():
		var x: int = _beams[bi] + 2
		if x >= SHELF_X - 3:
			continue   # the shelf wall reaches the beams here
		if lamps.has(bi):
			for z: int in lamps[bi]:
				kit.lantern(Vector3i(x, under, z), 14)
		for z in range(LO.z + 8, HI.z - 6, 9):
			if lamps.has(bi) and (lamps[bi] as Array).any(func(lz: int) -> bool: return absi(lz - z) < 8):
				continue
			var r := kit.rnd(x, z, 31)
			if x > HEARTH_X - 30 and x < HEARTH_X + 30 and z < LO.z + 20:
				continue   # keep the chimney breast clear
			if r < 0.38:
				kit.herbs(Vector3i(x, under, z), z)
			elif r < 0.48:
				kit.garlic(Vector3i(x, under, z))
			elif r < 0.55:
				kit.fish(Vector3i(x, under, z))
			elif r < 0.62:
				kit.pot(Vector3i(x, under, z))
	kit.cage(Vector3i(_beams[3] + 2, under, LO.z + 50))


