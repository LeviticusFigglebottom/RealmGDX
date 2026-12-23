class_name InnRooms
extends RefCounted
## The Sunken Flagon's three guest rooms behind the balcony doors, each its own story:
##   1  The Pauper's Bunk: cheap and honest. Plaster and timber, a patchwork bed, a washstand, a chamber
##      pot, a cloak on the peg rail, a rag rug, cobwebs and a mouse who lives in the wall.
##   2  The Gilded Room: the best in the house. Damask walls over panelling, a four-poster with a fur
##      throw, a steaming copper bath behind a folding screen, a writing desk with a sealed letter, a
##      wardrobe left ajar, a mirror, a bearskin rug and a tapestry.
##   3  The Company Room: rented by adventurers. Bare rock shored with timber, a bunk with someone
##      snoring in it, a hammock, a table with the map and the dice, a wall map strung with red thread,
##      a target full of knives, laundry over the room, packs, bedrolls, boots and an open loot chest.

const DOOR_X: Array[int] = [166, 240, 314]
const SPANS: Array[Vector2i] = [Vector2i(134, 200), Vector2i(206, 274), Vector2i(280, 350)]
const HEIGHT := 44
const SECRET_X := 209          # the Gilded Room's wardrobe hides a door into the servants' passage

var b: DungeonBuilder
var k: BedroomKit
var y0: int
var z0: int
var z1: int
const X := Vector3i(1, 0, 0)
const Z := Vector3i(0, 0, 1)


func _init(builder: DungeonBuilder, _kit: DungeonKit, deck_y: int, wall_z: int, rooms_z: int, depth: int) -> void:
	b = builder
	k = BedroomKit.new(builder)
	y0 = deck_y
	z0 = rooms_z
	z1 = rooms_z + depth


func build() -> void:
	_paupers(_room(0, &"plank"))
	_gilded(_room(1, &"plank"))
	_company(_room(2, &"flag"))


func _room(i: int, floor_style: StringName) -> Dictionary:
	var lo := Vector3i(SPANS[i].x, y0, z0)
	var hi := Vector3i(SPANS[i].y, y0 + HEIGHT, z1)
	b.carve(lo, hi)
	b.dress({lo = lo, hi = hi}, floor_style, &"plank")
	return {lo = lo, hi = hi}


# ---------- 1: the pauper's bunk ----------

func _paupers(r: Dictionary) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	k.wainscot(lo, hi, y0 + 14)
	k.half_timber(lo, hi, y0 + 16, hi.y - 6, y0 + 30, 28)
	k.beams(lo, hi, 26, 12)
	# Bed in the back-left corner, head to the back wall; the right side is a clear walk from the door.
	var top := k.bed(Vector3i(lo.x + 3, y0, hi.z - 34), X, Z, 18, 32, &"patch", 2)
	b.put(lo.x + 12, y0 + top, hi.z - 20, &"canvas", 1)    # a sock left on the bed
	k.chamber_pot(Vector3i(lo.x + 24, y0, hi.z - 28))
	k.crate(Vector3i(lo.x + 23, y0, hi.z - 11), Vector3i(10, 10, 9))
	k.candle(Vector3i(lo.x + 27, y0 + 10, hi.z - 6), 4)
	k.item(&"books", Vector3i(lo.x + 24, y0 + 10, hi.z - 9), X, Z, 3)
	k.peg_rail(Vector3i(lo.x + 38, y0 + 30, hi.z - 1), X, Z, 24, 0)
	k.washstand(Vector3i(hi.x - 9, y0, lo.z + 40), Z, X)
	k.stool(Vector3i(hi.x - 16, y0, lo.z + 58))
	k.rag_rug(Vector3i(lo.x + 36, y0, lo.z + 48), 8, 11)
	k.mouse_hole(Vector3i(lo.x, y0, lo.z + 34), Z, -X)
	k.cobweb(Vector3i(lo.x, hi.y - 1, hi.z - 1), -Z, X, 12)
	k.cobweb(Vector3i(hi.x - 1, hi.y - 1, hi.z - 1), -Z, -X, 9)
	# A broom and a bucket in the corner left of the door, out of the way.
	for s in 30:
		b.put(lo.x + 3 + s / 10, y0 + s, lo.z + 3, &"dtimber", 1)
	for s in 7:
		for w in range(-2, 3):
			b.put(lo.x + 3 + w, y0 + s / 3, lo.z + 3 + (s % 2), &"straw", s % 3)
	k.barrel(Vector3i(lo.x + 10, y0, lo.z + 7), 4, 7)
	k.lantern(Vector3i(lo.x + 36, hi.y - 1, lo.z + 40), 3)


# ---------- 2: the gilded room ----------

func _gilded(r: Dictionary) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	k.wainscot(lo, hi, y0 + 16)
	_damask(lo, hi, y0 + 18, hi.y - 2)
	k.beams(lo, hi, 22, 11)
	# Big rug under it all, with a border.
	for z in range(lo.z + 20, hi.z - 4):
		for x in range(lo.x + 14, hi.x - 14):
			var e := mini(mini(x - lo.x - 14, hi.x - 15 - x), mini(z - lo.z - 20, hi.z - 5 - z))
			var diamond := (absi(x - (lo.x + hi.x) / 2) + absi(z - (lo.z + hi.z) / 2 - 8)) % 10 < 2
			b.put(x, y0, z, &"damask" if e > 2 else &"gold", (3 if diamond else 1) if e > 2 else (1 if e == 1 else 0))
	var bx := (lo.x + hi.x) / 2 - 14
	k.bearskin(Vector3i(bx + 3, y0 + 1, lo.z + 10), X, Z)     # its head slides under the bed
	k.four_poster(Vector3i(bx, y0, hi.z - 36), X, Z, 28, 34, 5)
	for side: int in [bx + 31]:              # a bedside table, a candle, a bottle
		for i in 7:
			for j in 7:
				b.put(side + i, y0 + 11, hi.z - 9 + j - 1, &"dplank", 2)
		for kk in 11:
			b.put(side + 3, y0 + kk, hi.z - 6, &"dtimber", 1)
		k.candle(Vector3i(side + 2, y0 + 12, hi.z - 5), 4)
	k.item(&"bottle", Vector3i(bx + 34, y0 + 12, hi.z - 8), X, Z, 2)
	_secret_wardrobe(Vector3i(lo.x + 1, y0, hi.z - 12))
	k.tapestry(Vector3i(bx + 6, y0 + 30, hi.z - 1), X, Z, 16, 10)
	k.bathtub(Vector3i(lo.x + 17, y0, lo.z + 6), Z, -X)
	k.screen(Vector3i(lo.x + 1, y0, lo.z + 35), X, Z, 6)
	k.desk(Vector3i(hi.x - 12, y0, lo.z + 2), Z, X)
	k.candelabra(Vector3i(hi.x - 5, y0 + 14, lo.z + 23))
	k.wardrobe(Vector3i(hi.x - 11, y0, hi.z - 40), Z, X, true, 1)
	k.mirror(Vector3i(hi.x - 7, y0, hi.z - 16), Z, X)
	k.lantern(Vector3i((lo.x + hi.x) / 2, hi.y - 1, lo.z + 34), 6)


## A tall wardrobe in the corner, both doors standing open on an empty rail and a coat pushed to each
## side; its back is a door (a DungeonDoor of plain boards) into the servants' passage behind the wall.
func _secret_wardrobe(o: Vector3i) -> void:
	var w := 18
	var dep := 12
	var h := 38
	for i in w:
		for j in dep:
			for kk in h:
				var shell := i < 1 or i > w - 2 or kk < 2 or kk > h - 3
				var back := j == dep - 1
				if back and i >= 2 and i < 16 and kk >= 2 and kk < 34:
					continue          # the secret door fills this
				if shell or back:
					k.vox(o, X, Z, i, j, kk, &"dtimber", 1 if kk > h - 3 else 2)
	for i in range(-1, w + 1):
		for j in range(-1, dep):
			k.vox(o, X, Z, i, j, h, &"dtimber", 0)
	for side: int in [0, w - 1]:      # both doors swung wide
		var dir := -1 if side == 0 else 1
		for jj in range(1, 10):
			for kk in range(3, h - 3):
				k.vox(o, X, Z, side + dir * 0, -jj, kk, &"dtimber", 1 if jj == 9 or kk < 5 or kk > h - 6 else 2)
		k.vox(o, X, Z, side, -8, 18, &"brass", 1)
	for i in range(2, w - 2):
		k.vox(o, X, Z, i, 6, h - 6, &"iron", 0)
	for i: int in [2, w - 3]:
		for kk in range(h - 22, h - 6):
			for j in range(3, 9):
				k.vox(o, X, Z, i, j, kk, &"coat" if i < 5 else &"hat", 1 + (kk + j) % 2)
	b.anchors.doors.append({hinge = Vector3(SECRET_X, y0, 661.5), along = X, out = Z, w = 14, h = 32,
			style = &"secret"})


## Damask on the walls between the dado and a gilt picture rail: a repeating diamond-and-dot motif.
func _damask(lo: Vector3i, hi: Vector3i, from_y: int, to_y: int) -> void:
	for y in range(from_y, to_y):
		for z in range(lo.z, hi.z):
			_damask_voxel(Vector3i(lo.x - 1, y, z), X, z, y, from_y, to_y)
			_damask_voxel(Vector3i(hi.x, y, z), -X, z, y, from_y, to_y)
		for x in range(lo.x, hi.x):
			_damask_voxel(Vector3i(x, y, lo.z - 1), Z, x, y, from_y, to_y)
			_damask_voxel(Vector3i(x, y, hi.z), -Z, x, y, from_y, to_y)


func _damask_voxel(p: Vector3i, inward: Vector3i, u: int, y: int, from_y: int, to_y: int) -> void:
	var front := p + inward
	if b.solid(front.x, front.y, front.z) or not b.solid(p.x - inward.x, p.y, p.z - inward.z):
		return
	if y >= to_y - 3:
		b.put(p.x, p.y, p.z, &"gold" if y == to_y - 2 else &"dtimber", 1)
		if y == to_y - 2:
			b.put(front.x, front.y, front.z, &"gold", 2)
		return
	var mu := posmod(u, 8) - 4
	var mv := posmod(y - from_y, 10) - 5
	var motif := absi(mu) + absi(mv)
	var shade := 2 if motif == 3 else (3 if motif == 0 else 1)
	b.put(p.x, p.y, p.z, &"damask", shade)


# ---------- 3: the company room ----------

func _company(r: Dictionary) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	# Shoring: posts and caps along the walls like a mine gallery.
	for x in range(lo.x, hi.x - 2, 24):
		for z: int in [lo.z, hi.z - 3]:
			b.box(Vector3i(x, y0, z), Vector3i(x + 3, hi.y - 4, z + 3), &"dtimber")
	for z in range(lo.z, hi.z, 22):
		for x: int in [lo.x, hi.x - 3]:
			b.box(Vector3i(x, y0, z), Vector3i(x + 3, hi.y - 4, z + 3), &"dtimber")
	b.box(Vector3i(lo.x, hi.y - 4, lo.z), Vector3i(hi.x, hi.y, lo.z + 3), &"dtimber")
	b.box(Vector3i(lo.x, hi.y - 4, hi.z - 3), Vector3i(hi.x, hi.y, hi.z), &"dtimber")
	k.beams(lo, hi, 24, 12)
	var upper := k.bunk(Vector3i(lo.x + 4, y0, hi.z - 35), X, Z, 16, 32, 3)
	k.sleeper(Vector3i(lo.x + 4, y0, hi.z - 35), X, Z, 16, 32, 8, &"hair")
	k.backpack(Vector3i(lo.x + 7, y0 + upper + 2, hi.z - 20), X, Z)
	k.boots(Vector3i(lo.x + 4, y0, lo.z + 4), X, Z, true)
	k.chest(Vector3i(lo.x + 5, y0, hi.z - 50), X, Z, true)
	# Hammock between two posts.
	var hx := hi.x - 12
	for z: int in [lo.z + 18, hi.z - 10]:
		b.box(Vector3i(hx - 1, y0, z), Vector3i(hx + 2, y0 + 30, z + 3), &"dtimber")
	var za := lo.z + 21
	var zb := hi.z - 10
	for z in range(za, zb):
		var t := float(z - za) / (zb - za)
		var sag := int(sin(t * PI) * 10.0)
		for dx in range(-4, 5):
			var curl := 1 if absi(dx) == 4 else 0
			b.put(hx + dx, y0 + 24 - sag + curl, z, &"canvas", 1 if absi(dx) < 3 else 2)
	k.bedroll(Vector3i(hx - 6, y0 + 15, (za + zb) / 2 - 4), Z, X, 2)
	# The table: map spread out, a dagger stuck in it, dice, mugs, a gnawed bone, the candle.
	var tx := lo.x + 26
	var tz := lo.z + 30
	k.table(Vector3i(tx, y0, tz), 26, 14, DungeonKit.TABLE_H)
	var top := y0 + DungeonKit.TABLE_H
	for x in range(tx + 4, tx + 18):
		for z in range(tz + 2, tz + 11):
			var ink := absf(VoxelVolume.value_noise(x / 4.0, z / 4.0, 9) - 0.5) < 0.06
			b.put(x, top, z, &"dark" if ink else &"canvas", 0 if (x + z) % 7 else 1)
	for s in 5:
		b.put(tx + 10, top + s, tz + 6, &"iron" if s < 3 else &"belt", 0)
	b.put(tx + 9, top + 3, tz + 6, &"brass", 1)
	b.put(tx + 11, top + 3, tz + 6, &"brass", 1)
	k.mug(Vector3i(tx + 21, top, tz + 4))
	k.mug(Vector3i(tx + 2, top, tz + 10), false)
	if k.lay("laid_die", Vector3(tx + 20.5, top, tz + 10.5), 0.4):
		k.lay("laid_die", Vector3(tx + 21.4, top, tz + 11.1), 1.2)
	else:
		b.put(tx + 20, top, tz + 10, &"bone", 2)
		b.put(tx + 21, top, tz + 11, &"bone", 2)
	b.put(tx + 15, top, tz + 12, &"bone", 2)
	k.candle(Vector3i(tx + 22, top, tz + 9), 3)
	for kk in range(0, 3):
		k.stool(Vector3i(tx + 5 + kk * 8, y0, tz - 5))
	k.stool(Vector3i(tx + 13, y0, tz + 19))
	# On the walls.
	k.wall_map(Vector3i(lo.x + 34, y0 + 18, hi.z - 1), X, Z, 26, 18, 4)
	k.target(Vector3i(hi.x - 1, y0 + 26, lo.z + 33), Z * -1, X)
	k.peg_rail(Vector3i(lo.x + 4, y0 + 32, lo.z), X, -Z, 16, 2)
	k.laundry(Vector3i(lo.x + 23, y0 + 35, lo.z + 6), Vector3i(lo.x + 23, y0 + 35, hi.z - 6), 1)
	k.lantern(Vector3i(lo.x + 12, hi.y - 1, hi.z - 48), 4)
	# Floor clutter: a pack, a bedroll, empty bottles, a shield and sword against the wall.
	k.backpack(Vector3i(lo.x + 24, y0, lo.z + 18), X, Z)
	k.bedroll(Vector3i(lo.x + 44, y0, lo.z + 46), X, Z, 4)
	for i in 3:
		b.put(lo.x + 40 + i * 3, y0, hi.z - 6 + i, &"potion", i)
		b.put(lo.x + 40 + i * 3, y0 + 1, hi.z - 6 + i, &"potion", i)
	k.shield(Vector3i(lo.x + 26, y0 + 24, hi.z - 2), 3)
	k.sword(Vector3i(hi.x - 6, y0 + 8, hi.z - 1))
	k.lantern(Vector3i(tx + 13, hi.y - 1, tz + 7), 6)
