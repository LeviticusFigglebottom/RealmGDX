class_name DungeonPrison
extends RefCounted
## The gaol, south-east of the hall: a warm guardroom (torches, the warden's desk, the key board, a card
## game left mid-hand), then through a barred gate into the cold: a tall cell block lit by pale
## alchemical lamps, eight cells along a central corridor with a drain down its middle, catwalks over
## the cells joined by iron bridges, gibbet cages hanging in the dark above, and a stair down at the
## far end. Beyond it, the interrogation room. Every cell tells a story; one prisoner is still alive.
##
## Ways in: the gate from the approach tunnel (front), the high tunnel onto the catwalk (from the
## hall's ledges), the escape crawl into cell W3 (from behind the cave-in). The drain under the
## corridor carries on below to the undercroft.

const FY := DungeonBuilder.FY
const GUARD := {lo = Vector3i(408, FY, 336), hi = Vector3i(620, FY + 44, 390)}
const UPPER := {lo = Vector3i(408, FY + 48, 396), hi = Vector3i(620, FY + 112, 600)}
const CORR := {lo = Vector3i(488, FY, 396), hi = Vector3i(540, FY + 112, 600)}
const BAY := {lo = Vector3i(408, FY, 584), hi = Vector3i(488, FY + 48, 600)}
const INTERRO := {lo = Vector3i(470, FY, 606), hi = Vector3i(560, FY + 56, 656)}
const CELL_Z: Array[int] = [400, 446, 492, 538]
const CELL_D := 40
const CELL_H := 44
const WEST_X := Vector2i(424, 488)      # cell span; the bars stand at x = 486
const EAST_X := Vector2i(540, 604)      # bars at x = 541
const DRAIN := Vector2i(511, 517)       # the gutter down the corridor
const GRATES_Z: Array[int] = [414, 470, 520, 572]
const X := Vector3i(1, 0, 0)
const Z := Vector3i(0, 0, 1)

var b: DungeonBuilder
var k: BedroomKit


func _init(builder: DungeonBuilder) -> void:
	b = builder
	k = BedroomKit.new(builder)


func build() -> void:
	b.carve(GUARD.lo, GUARD.hi)
	b.dress(GUARD, &"flag", &"plank")
	b.carve(UPPER.lo, UPPER.hi)
	b.dress(UPPER, &"flag", &"rock")
	b.carve(CORR.lo, CORR.hi)
	b.dress(CORR, &"flag", &"rock")
	b.carve(BAY.lo, BAY.hi)
	b.dress(BAY, &"flag", &"rock")
	b.carve(INTERRO.lo, INTERRO.hi)
	b.dress(INTERRO, &"flag", &"plank")
	for i in 4:
		_cell(true, i)
		_cell(false, i)
	_gutter()
	_catwalks()
	_bay_stair()
	_doors()
	_guardroom()
	_lamps()
	_stories()
	_interrogation()
	b.anchors.prisoner = {pos = Vector3(477.5, FY, 558.5), yaw = PI / 2.0}


## Holes from the gutter's grates down into the drain tunnel; called once the drain exists (its
## dressing would otherwise close them).
func open_grates() -> void:
	for z0: int in GRATES_Z:
		for z in range(z0, z0 + 6):
			for x in range(DRAIN.x, DRAIN.y):
				for y in range(40, FY - 3):
					b.volume.set_voxel(x, y, z, 0)
				var bar := posmod(x, 2) == 0 or posmod(z, 2) == 0
				if bar:
					b.put(x, FY - 4, z, &"iron", 0)
				else:
					b.volume.set_voxel(x, FY - 4, z, 0)
	# The interrogation room's floor drain, above the drain tunnel's end.
	for z in range(628, 636):
		for x in range(512, 520):
			for y in range(40, FY):
				b.volume.set_voxel(x, y, z, 0)
			if posmod(x, 2) == 0 or posmod(z, 2) == 0:
				b.put(x, FY - 1, z, &"iron", 1)


# ---------- the block ----------

func _cell(west: bool, i: int) -> void:
	var z0: int = CELL_Z[i]
	var span := WEST_X if west else EAST_X
	var lo := Vector3i(span.x, FY, z0)
	var hi := Vector3i(span.y, FY + CELL_H, z0 + CELL_D)
	b.carve(lo, hi)
	b.dress({lo = lo, hi = hi}, &"flag" if (i + int(west)) % 2 == 0 else &"dirt", &"rock")
	# Bars across the front, leaving the door's 16-voxel opening (the door itself swings).
	var bx := 486 if west else 541
	for z in range(z0, z0 + CELL_D):
		var in_door := z >= z0 + 12 and z < z0 + 28
		for y in range(FY, FY + CELL_H):
			var post := z < z0 + 2 or z >= z0 + CELL_D - 2 or z == z0 + 11 or z == z0 + 28
			var bar := posmod(z - z0, 3) == 0
			var cross := y == FY + 14 or y == FY + 29 or y >= FY + CELL_H - 2
			if in_door and not (y >= FY + 41):
				continue
			if post or (bar and not in_door) or (cross and not in_door) or y >= FY + 41:
				b.put(bx, y, z, &"iron", 0 if post or cross else 1)
	var story := i if west else i + 4
	b.anchors.doors.append({hinge = Vector3(bx + 0.5, FY, z0 + 12), along = Z, out = X if west else -X,
			w = 16, h = 41, style = &"bars", locked = story != 2 and story != 6, open = story == 2})


func _gutter() -> void:
	for z in range(CORR.lo.z, CORR.hi.z):
		for x in range(DRAIN.x - 1, DRAIN.y + 1):
			var edge := x == DRAIN.x - 1 or x == DRAIN.y
			if edge:
				b.put(x, FY - 1, z, &"dcobble", 0)
				continue
			b.volume.set_voxel(x, FY - 1, z, 0)
			b.volume.set_voxel(x, FY - 2, z, 0)
			b.liquid(x, FY - 3, z)
			b.put(x, FY - 4, z, &"dmoss", 0)


## Catwalks over the cells (the cells' stone roofs, boarded), rails along both corridor edges, and
## two iron bridges across the corridor.
func _catwalks() -> void:
	for span: Vector2i in [Vector2i(408, 488), Vector2i(540, 620)]:
		for z in range(UPPER.lo.z, 584):
			for x in range(span.x, span.y):
				b.put(x, FY + 47, z, &"dplank", b.line_shade(z, x, floori(x / 6.0), 3))
	var bridges: Array[int] = [440, 532]
	for z0: int in bridges:
		for z in range(z0, z0 + 8):
			for x in range(488, 540):
				var rim := z == z0 or z == z0 + 7
				b.put(x, FY + 47, z, &"iron" if rim else &"dplank", 0 if rim else 2)
				b.put(x, FY + 46, z, &"iron", 1)
		for x in range(488, 540, 6):
			for z: int in [z0, z0 + 7]:
				for y in range(FY + 48, FY + 62):
					b.put(x, y, z, &"iron", 1)
		for x in range(488, 540):
			for z: int in [z0, z0 + 7]:
				b.put(x, FY + 62, z, &"iron", 0)
	for rx: int in [486, 541]:
		for z in range(UPPER.lo.z, 584):
			var gap := false
			for z0: int in bridges:
				if z >= z0 and z < z0 + 8:
					gap = true
			if gap:
				continue
			if posmod(z, 10) == 0:
				for y in range(FY + 48, FY + 63):
					b.put(rx, y, z, &"iron", 1)
			b.put(rx, FY + 63, z, &"iron", 0)
			b.put(rx, FY + 54, z, &"iron", 1)


## A stone stair from the corridor floor up to the west catwalk, in the bay at the far end.
func _bay_stair() -> void:
	b.box(Vector3i(408, FY, 578), Vector3i(418, FY + 48, 600), &"dcobble")   # a solid landing, not a ledge
	for s in range(1, 9):
		var x := 418 + (s - 1) * 7
		var top := FY + 48 - s * 6
		for y in range(FY, top):
			for z in range(584, 600):
				for xx in range(x, x + 7):
					b.put(xx, y, z, &"dcobble", 3 if y == top - 1 else 1 + int(VoxelVolume.hash3(xx / 4, y / 3, s) * 1.99))


func _doors() -> void:
	k.door(Vector3i(418, FY, 330), -Z, 20, 40, 6, 0, &"plain")              # from the approach
	k.door(Vector3i(514, FY, 390), -Z, 22, 40, 6, 0, &"bars")               # the gate to the block
	k.door(Vector3i(514, FY, 600), -Z, 22, 40, 6, 0, &"plain")              # interrogation
	for x: int in [404, 432]:
		b.torch(Vector3i(x + (2 if x == 404 else -3), FY + 30, 326), Vector3i(0, 0, -1))


# ---------- the guardroom ----------

## Laid out around its walking line: the door in from the approach (north-west) and the gate to the
## block (south, centre) are joined by open floor; everything in the west half sits flat on the walls.
## The east end is the guards' own corner, out of the way: the warden's desk, a cot, a card game.
func _guardroom() -> void:
	var lo: Vector3i = GUARD.lo
	var hi: Vector3i = GUARD.hi
	k.beams(lo, hi, 30, 16)
	# West half, on the walls only: the key board by the door, wanted posters, a rack of arms over a
	# bench where the guards sit to lace their boots.
	var kz := lo.z + 20
	for z in range(kz, kz + 22):
		for y in range(lo.y + 18, lo.y + 32):
			var edge := z == kz or z == kz + 21 or y == lo.y + 18 or y == lo.y + 31
			b.put(lo.x, y, z, &"dtimber" if edge else &"dplank", 1 if edge else 2)
	for i in 6:
		var pz := kz + 3 + i * 3
		var py := lo.y + 28 - (i % 2) * 6
		b.put(lo.x + 1, py, pz, &"dtimber", 0)
		if i == 4:
			continue          # the key that is missing is lying in the escape burrow
		for s2 in 4:
			b.put(lo.x + 1, py - 1 - s2, pz, &"brass", 1 if s2 < 3 else 2)
		b.put(lo.x + 1, py - 5, pz + 1, &"brass", 2)
	for i in 3:
		var px := lo.x + 34 + i * 12
		for x in range(px, px + 8):
			for y in range(lo.y + 20, lo.y + 31):
				b.put(x, y, lo.z, &"canvas", 0 if (x + y) % 9 else 1)
		for x in range(px + 2, px + 6):
			for y in range(lo.y + 24, lo.y + 28):
				b.put(x, y, lo.z + 1, &"skin", 2)
		b.put(px + 3, lo.y + 26, lo.z + 2, &"dark")
		b.put(px + 4, lo.y + 26, lo.z + 2, &"dark")
		b.put(px + 4, lo.y + 30, lo.z + 1, &"brass", 2)
	# One poster has been torn down and screwed up on the floor beneath: the face of the escapee.
	b.put(lo.x + 72, lo.y, lo.z + 3, &"canvas", 1)
	b.put(lo.x + 73, lo.y, lo.z + 3, &"canvas", 0)
	b.put(lo.x + 72, lo.y + 1, lo.z + 3, &"canvas", 0)
	k.bench(Vector3i(lo.x + 26, lo.y, hi.z - 4), 40)
	for i in 4:
		var wx := lo.x + 30 + i * 10
		if i % 2 == 0:
			k.sword(Vector3i(wx, lo.y + 16, hi.z - 1))
		else:
			k.shield(Vector3i(wx, lo.y + 26, hi.z - 2), i)
	for dx in range(-2, 3):           # a helmet left on the bench
		for dz in range(-2, 2):
			for dy in 3:
				if Vector3(dx, dy * 1.4, dz + 0.5).length() < 2.8:
					b.put(lo.x + 50 + dx, lo.y + DungeonKit.SEAT_H + dy, hi.z - 2 + dz, &"iron", 1 if dy < 2 else 0)
	k.boots(Vector3i(lo.x + 40, lo.y, hi.z - 8), X, Z, false)
	b.torch(Vector3i(lo.x + 92, lo.y + 30, lo.z), Z)
	b.torch(Vector3i(lo.x + 4, lo.y + 30, hi.z - 1), -Z)
	# East end, the guards' corner (no one walks through it).
	var e := hi.x
	k.desk(Vector3i(e - 34, lo.y, lo.z + 10), X, -Z)
	k.item(&"books", Vector3i(e - 30, lo.y + 14, lo.z + 2), X, -Z, 7)
	k.candle(Vector3i(e - 14, lo.y + 14, lo.z + 3), 3)
	k.plate(Vector3i(e - 20, lo.y + 14, lo.z + 5), &"bread", 3)
	k.bed(Vector3i(e - 17, lo.y, lo.z + 16), X, Z, 16, 32, &"plain", 4)
	k.chest(Vector3i(e - 34, lo.y, hi.z - 10), X, Z, true)
	k.crate(Vector3i(e - 58, lo.y, lo.z + 1), Vector3i(12, 12, 12))
	k.crate(Vector3i(e - 56, lo.y + 12, lo.z + 2), Vector3i(9, 8, 9))
	k.barrel(Vector3i(e - 72, lo.y, hi.z - 7), 5, 14)
	k.barrel(Vector3i(e - 84, lo.y, hi.z - 6), 4, 11)
	# The card game, mid-hand, with room to walk round it: cards dealt, a pot of coin, mugs, dice.
	var t := Vector3i(e - 66, lo.y, lo.z + 20)
	k.table(t, 24, 14, DungeonKit.TABLE_H)
	var top := lo.y + DungeonKit.TABLE_H
	for c in 4:
		var cx := t.x + 3 + c * 5
		for dz in 2:
			b.put(cx, top, t.z + 3 + dz * 7, &"canvas", 0)
			b.put(cx + 1, top, t.z + 3 + dz * 7, &"canvas", 0)
		b.put(cx, top, t.z + 3, &"rug", 3)
	if k.lay("laid_coins", Vector3(t.x + 12, top, t.z + 7), 0.5):
		k.lay("laid_coins", Vector3(t.x + 13.2, top, t.z + 7.8), 2.0)
		k.lay("laid_coins", Vector3(t.x + 11.2, top, t.z + 8.1), 1.1)
	else:
		for c in 6:
			b.put(t.x + 11 + c % 3, top + c / 3, t.z + 7, &"gold", 2)
	k.mug(Vector3i(t.x + 3, top, t.z + 7))
	k.mug(Vector3i(t.x + 20, top, t.z + 6), false)
	if k.lay("laid_die", Vector3(t.x + 17.5, top, t.z + 10.5), 0.3):
		k.lay("laid_die", Vector3(t.x + 18.3, top, t.z + 11.2), 1.0)
	else:
		b.put(t.x + 17, top, t.z + 10, &"bone", 2)
		b.put(t.x + 18, top, t.z + 11, &"bone", 2)
	k.candle(Vector3i(t.x + 12, top, t.z + 11), 3)
	k.stool(Vector3i(t.x + 6, lo.y, t.z - 4))
	k.stool(Vector3i(t.x + 18, lo.y, t.z + 18))
	for s2 in 8:          # the third stool, knocked over when the alarm went up
		b.put(t.x + 26 + s2, lo.y + 1, t.z + 16, &"dtimber", 1)
		b.put(t.x + 26 + s2, lo.y + 1, t.z + 21, &"dtimber", 1)
	for zz in range(t.z + 15, t.z + 23):
		b.put(t.x + 34, lo.y + 2, zz, &"dplank", 2)
	b.brazier(e - 80, lo.z + 10)
	b.torch(Vector3i(e - 1, lo.y + 30, hi.z - 12), -X)


# ---------- light ----------

func _lamps() -> void:
	for z: int in [418, 470, 510, 566]:
		k.cold_lantern(Vector3i(514, FY + 111, z), 44)
	for z: int in [430, 520]:
		k.cold_lantern(Vector3i(450, FY + 111, z), 18)
		k.cold_lantern(Vector3i(580, FY + 111, z + 30), 18)
	_gibbet(Vector3i(470, FY + 111, 470))
	_gibbet(Vector3i(566, FY + 111, 408))
	_gibbet(Vector3i(600, FY + 111, 548))


## A gibbet cage hung high in the dark, something long dead inside.
func _gibbet(top: Vector3i) -> void:
	k.chain(top, 16)
	var y1 := top.y - 16
	var y0 := y1 - 22
	for y in range(y0, y1):
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				var r := Vector2(dx, dz).length()
				var ring := absf(r - 4.5) < 0.6
				var bar := ring and (posmod(dx + dz, 3) == 0 or y == y0 or y == y1 - 1 or y == y0 + 11)
				if bar:
					b.put(top.x + dx, y, top.z + dz, &"iron", 0)
				elif y == y0 and r < 4.5:
					b.put(top.x + dx, y, top.z + dz, &"iron", 1)
	for kk in range(1, 9):
		b.put(top.x, y0 + kk, top.z, &"bone", 1)
	for dx in range(-2, 3):
		b.put(top.x + dx, y0 + 6, top.z, &"bone", 2)
	b.put(top.x - 1, y0 + 1, top.z + 2, &"bone", 2)
	b.put(top.x, y0 + 10, top.z, &"bone", 2)
	b.put(top.x, y0 + 11, top.z, &"bone", 2)


# ---------- the cells' stories ----------

func _stories() -> void:
	var w := WEST_X.x       # back wall face (first air) of the west cells
	var e := EAST_X.y - 1   # back wall face of the east cells
	# W1: someone counted the days.
	var z0: int = CELL_Z[0]
	for g in 9:
		var gz := z0 + 6 + (g % 4) * 8
		var gy := FY + 14 + (g / 4) * 10
		for t in 4:
			for y in range(gy, gy + 7):
				b.put(w - 1, y, gz + t * 2 if t < 2 else gz + t * 2 - 1, &"chalk")
		for s2 in 7:                  # the fifth stroke, across the four
			b.put(w - 1, gy + s2, gz - 1 + s2, &"chalk")
	b.volume.fill_blob(Vector3(w + 8, FY, z0 + 30), Vector3(8, 3, 7), PackedInt32Array(b.pal.groups[&"straw"]), 0.5, 3, true)
	k.barrel(Vector3i(w + 26, FY, z0 + 5), 3, 5)
	k.chamber_pot(Vector3i(w + 34, FY, z0 + 34))
	k.rat(Vector3i(w + 18, FY, z0 + 14), X)
	# W2: chained to the wall and left there.
	z0 = CELL_Z[1]
	k.skeleton(Vector3i(w + 6, FY, z0 + 20), -Z, -X)
	for p: Vector3i in [Vector3i(w + 20, FY, z0 + 8), Vector3i(w + 24, FY, z0 + 30), Vector3i(w + 14, FY, z0 + 33)]:
		b.put(p.x, p.y, p.z, &"bone", 2)
		b.put(p.x + 1, p.y, p.z, &"bone", 1)
	k.rat(Vector3i(w + 30, FY, z0 + 24), -Z)
	# W3: the escape. The door hangs open, bars bent; the bed pulled aside; a hole dug in the back wall.
	z0 = CELL_Z[2]
	for y in range(FY + 8, FY + 30):
		b.volume.set_voxel(486, y, z0 + 9, 0)
		b.put(487, y, z0 + 8 + (1 if y > FY + 18 else 0), &"iron", 1)
	k.bed(Vector3i(w + 4, FY, z0 + 24), X, Z, 14, 14, &"plain", 9, 0, false)
	b.volume.fill_blob(Vector3(w + 8, FY, z0 + 4), Vector3(9, 6, 5), PackedInt32Array(b.pal.groups[&"ddirt"]), 0.7, 11, true)
	for s in 6:   # a bent spoon and a broken pick by the hole
		b.put(w + 14 + s, FY, z0 + 18, &"iron", 1 if s < 4 else 0)
	for s in 10:
		b.put(w + 18, FY, z0 + 22 + s, &"dtimber", 1)
	b.put(w + 17, FY + 1, z0 + 31, &"iron", 0)
	b.put(w + 19, FY + 1, z0 + 31, &"iron", 0)
	# A rope of knotted sheets coiled on the floor.
	for a in 24:
		var r := 3.0 + a * 0.12
		var t := a * 0.55
		b.put(w + 28 + int(cos(t) * r), FY, z0 + 30 + int(sin(t) * r), &"linen", 1 if a % 4 else 2)
	b.fungus(w + 4, z0 + 14, FY, 2)
	# W4: the prisoner (the NPC stands at the bars); a candle stub, chalk drawings, a straw bed.
	z0 = CELL_Z[3]
	b.volume.fill_blob(Vector3(w + 8, FY, z0 + 28), Vector3(7, 3, 8), PackedInt32Array(b.pal.groups[&"straw"]), 0.5, 5, true)
	k.candle(Vector3i(w + 6, FY, z0 + 8), 2)
	_drawing(w - 1, z0)
	k.item(&"jar", Vector3i(w + 20, FY, z0 + 34), Z, -X, 3)
	k.rat(Vector3i(w + 26, FY, z0 + 4), Z)
	# E1: the water got in. A cold pool, moss up the walls, a stool rotting in it.
	z0 = CELL_Z[0]
	for z in range(z0, z0 + CELL_D):
		for x in range(EAST_X.x + 4, EAST_X.y):
			var d := Vector2((x - 584) / 18.0, (z - z0 - 20) / 16.0).length()
			if d < 1.0:
				b.volume.set_voxel(x, FY - 1, z, 0)
				b.liquid(x, FY - 2, z)
		for y in range(FY, FY + 18):
			if VoxelVolume.value_noise(z / 4.0, y / 3.0, 9) > 0.45 - (y - FY) * 0.02:
				b.put(e + 1, y, z, &"dmoss", int(VoxelVolume.hash3(y, z, 1) * 2.99))
	k.stool(Vector3i(580, FY - 1, z0 + 16))
	# E2: locked and empty but for the rats.
	z0 = CELL_Z[1]
	k.rat(Vector3i(e - 10, FY, z0 + 10), -X)
	k.rat(Vector3i(e - 18, FY, z0 + 26), Z)
	k.rat(Vector3i(e - 6, FY, z0 + 30), -Z)
	b.put(e - 14, FY, z0 + 18, &"bone", 2)
	b.put(e - 15, FY, z0 + 18, &"bone", 2)
	# E3: whoever was here lost their mind. Spirals scratched over every wall, a chair in pieces.
	z0 = CELL_Z[2]
	for c in 5:
		var cz := z0 + 6 + c * 7
		var cy := FY + 14 + (c % 2) * 12
		for a in 40:
			var r := a * 0.12
			var t := a * 0.5
			b.put(e + 1, cy + int(sin(t) * r), cz + int(cos(t) * r), &"chalk")
	for s in 6:
		b.put(e - 12 + s, FY, z0 + 10 + s, &"dtimber", 1)
		b.put(e - 20, FY, z0 + 24 + s, &"dtimber", 2)
	for p in 7:
		b.put(e - 6 - p * 3, FY, z0 + 4 + (p * 5) % 30, &"canvas", 0)
	# E4: a noble prisoner, kept in comfort: a rug, a chair, a chess game, wine and books.
	z0 = CELL_Z[3]
	for z in range(z0 + 6, z0 + 34):
		for x in range(EAST_X.x + 10, e - 4):
			var edge := z == z0 + 6 or z == z0 + 33 or x == EAST_X.x + 10 or x == e - 5
			b.put(x, FY, z, &"damask", 0 if edge else 2)
	var tz := z0 + 16
	k.round_table(Vector3i(e - 18, FY, tz), 5, 12)
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			b.put(e - 18 + dx, FY + 12, tz + dz, &"bone" if (dx + dz) % 2 == 0 else &"dark", 2)
	for p: Vector3i in [Vector3i(-2, 13, -2), Vector3i(1, 13, 0), Vector3i(2, 13, 2), Vector3i(-1, 13, 2)]:
		b.put(e - 18 + p.x, FY + p.y, tz + p.z, &"gold" if p.x < 0 else &"iron", 2)
	k.chair(Vector3i(e - 14, FY, tz - 4), -X, Z, false)
	k.item(&"books", Vector3i(e - 6, FY, z0 + 26), -Z, X, 4)
	k.item(&"bottle", Vector3i(e - 22, FY + 12, tz + 3), X, Z, 1)
	k.candle(Vector3i(e - 15, FY + 12, tz - 2), 3)


## Chalk on the wall: a sun, a door, a little figure walking to it, and a crude map with an X.
func _drawing(wx: int, z0: int) -> void:
	var y0 := FY + 16
	for a in 12:
		var t := a * TAU / 12.0
		b.put(wx, y0 + 12 + int(sin(t) * 3.0), z0 + 8 + int(cos(t) * 3.0), &"chalk")
	for r in range(5, 7):
		for a in 8:
			var t := a * TAU / 8.0
			b.put(wx, y0 + 12 + int(sin(t) * r), z0 + 8 + int(cos(t) * r), &"chalk")
	for y in range(y0, y0 + 10):
		b.put(wx, y, z0 + 26, &"chalk")
		b.put(wx, y, z0 + 32, &"chalk")
	for z in range(z0 + 26, z0 + 33):
		b.put(wx, y0 + 10, z, &"chalk")
	b.put(wx, y0 + 5, z0 + 30, &"chalk")
	for p: Vector2i in [Vector2i(0, 4), Vector2i(1, 4), Vector2i(2, 3), Vector2i(3, 3), Vector2i(2, 2), Vector2i(1, 1), Vector2i(3, 1), Vector2i(0, 0), Vector2i(4, 0), Vector2i(2, 5)]:
		b.put(wx, y0 + p.y, z0 + 16 + p.x, &"chalk")


# ---------- interrogation ----------

## A dead end off the block. The door is in the middle of the north wall; a clear way runs from it to
## the floor drain at the centre. The rack stands along the south wall, the chair and the irons on the
## east side, the hanging chains in the west corner, so nothing stands in the way in.
func _interrogation() -> void:
	var lo: Vector3i = INTERRO.lo
	var hi: Vector3i = INTERRO.hi
	k.beams(lo, hi, 22, 10)
	var rx := lo.x + 3
	var rz := hi.z - 16
	for x in range(rx, rx + 40):
		for z in range(rz, rz + 14):
			var rail := z < rz + 2 or z > rz + 11
			b.put(x, lo.y + 10, z, &"dtimber" if rail else &"dplank", 1 if rail else 2)
	for c: Vector2i in [Vector2i(rx, rz), Vector2i(rx + 38, rz), Vector2i(rx, rz + 12), Vector2i(rx + 38, rz + 12)]:
		b.box(Vector3i(c.x, lo.y, c.y), Vector3i(c.x + 2, lo.y + 14, c.y + 2), &"dtimber")
	for end: int in [rx + 2, rx + 36]:
		for z in range(rz, rz + 14):
			for dy in range(-1, 2):
				b.put(end, lo.y + 12 + dy, z, &"dtimber", 0)
		for z in range(rz + 3, rz + 11, 3):
			for s2 in 8:
				b.put(end + (s2 if end < rx + 20 else -s2), lo.y + 12, z, &"rope", 0)
	for a in 16:
		var t := a * TAU / 16.0
		b.put(rx + 36 + int(cos(t) * 5.0), lo.y + 12 + int(sin(t) * 5.0), rz - 1, &"dtimber", 1)
	for z in range(rz - 4, rz + 14):
		for x in range(rx + 4, rx + 36):
			if VoxelVolume.value_noise(x / 5.0, z / 5.0, 21) > 0.66:
				b.put(x, lo.y - 1, z, &"stain", int(VoxelVolume.hash3(x, z, 4) * 1.99))
	# The chair, facing the room, iron cuffs on its arms; the brazier beside it with irons in the coals,
	# and a bench of instruments along the east wall.
	var cx := hi.x - 14
	var cz := lo.z + 12
	k.chair(Vector3i(hi.x - 12, lo.y, cz), Z, X, false)
	for x in range(hi.x - 12, hi.x - 6):
		b.put(x, lo.y + 11, cz, &"iron", 0)
		b.put(x, lo.y + 11, cz + 7, &"iron", 0)
	b.brazier(hi.x - 10, cz + 18)
	for s2 in 12:
		b.put(hi.x - 14 + s2 / 2, lo.y + 10 + s2 / 3, cz + 18, &"iron", 0)
	for z in range(cz + 26, hi.z - 4):
		for x in range(hi.x - 6, hi.x - 1):
			b.put(x, lo.y + 12, z, &"dplank", 2)
	for z: int in [cz + 26, hi.z - 6]:
		b.box(Vector3i(hi.x - 6, lo.y, z), Vector3i(hi.x - 1, lo.y + 12, z + 2), &"dtimber")
	for i in 5:
		var tz := cz + 28 + i * 3
		for s2 in 4:
			b.put(hi.x - 5 + s2 % 3, lo.y + 13, tz, &"iron", 0 if s2 < 2 else 1)
	# Chains and shackles hung in the west corner, a gibbet cage over them, a pail by the drain.
	for p: Vector2i in [Vector2i(lo.x + 6, lo.z + 8), Vector2i(lo.x + 14, lo.z + 5), Vector2i(lo.x + 8, lo.z + 18)]:
		k.chain(Vector3i(p.x, hi.y - 1, p.y), 24 + (p.x % 7), true)
	k.cage(Vector3i(lo.x + 22, hi.y - 1, lo.z + 14))
	k.barrel(Vector3i(522, lo.y, 640), 3, 6)
	k.cold_lantern(Vector3i(514, hi.y - 1, 624), 12)
