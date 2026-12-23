class_name DungeonKit
extends RefCounted
## The shared furnishing kit for dungeon rooms: stock (bottles, jars, books, scrolls, skulls, coins,
## candles, clocks, scales, ledgers, bells), storage (crates, barrels, sacks), arms and armour, things
## hung from beams (lanterns, herbs, garlic, fish, pots, a birdcage), furniture and creatures. Every
## room builds from these so the generator can reuse them. Small items take a local frame:
## o = front-left-bottom, a = along, d = away from the viewer, up = +y.

const SEAT_H := 7            # seats: air begins 7 over the floor (docs SCALE.md, 0.44 m)
const TABLE_H := 12          # tables: 0.75 m
var b: DungeonBuilder


func _init(builder: DungeonBuilder) -> void:
	b = builder


## Wood panelling from the floor up to a dado rail at `top`, on every wall face of a box room.
func wainscot(lo: Vector3i, hi: Vector3i, top: int) -> void:
	for y in range(lo.y, top + 2):
		for z in range(lo.z, hi.z):
			panel(Vector3i(lo.x - 1, y, z), Vector3i(1, 0, 0), z, y, lo.y, top)
			panel(Vector3i(hi.x, y, z), Vector3i(-1, 0, 0), z, y, lo.y, top)
		for x in range(lo.x, hi.x):
			panel(Vector3i(x, y, lo.z - 1), Vector3i(0, 0, 1), x, y, lo.y, top)
			panel(Vector3i(x, y, hi.z), Vector3i(0, 0, -1), x, y, lo.y, top)


func panel(p: Vector3i, inward: Vector3i, u: int, y: int, floor_y: int, top: int) -> void:
	var front := p + inward
	var back := p - inward
	if b.solid(front.x, front.y, front.z) or not b.solid(back.x, back.y, back.z):
		return   # something already stands here, or it's an opening
	if y >= top:
		b.put(p.x, p.y, p.z, &"dtimber", 2)
		if y == top + 1:
			b.put(front.x, front.y, front.z, &"dtimber", 3)   # the rail stands proud
	elif y == floor_y:
		b.put(p.x, p.y, p.z, &"dtimber", 0)
	elif posmod(u, 5) == 0:
		b.put(p.x, p.y, p.z, &"dark")
	else:
		b.put(p.x, p.y, p.z, &"dplank", b.line_shade(y, u, floori(u / 5.0), 0))


## Ceiling beams across a room every `step` voxels along x; returns their x positions.
func beams(lo: Vector3i, hi: Vector3i, step: int, start := 18) -> Array[int]:
	var xs: Array[int] = []
	for x in range(lo.x + start, hi.x - 4, step):
		b.box(Vector3i(x, hi.y - 7, lo.z), Vector3i(x + 5, hi.y, hi.z), &"dtimber")
		xs.append(x)
	return xs


## One voxel of an item in a local frame: o = front-left-bottom corner, a = along the shelf,
## d = into the shelf (away from the viewer), k = up.
func vox(o: Vector3i, a: Vector3i, d: Vector3i, i: int, j: int, k: int, group: StringName, shade := -1) -> void:
	var p := o + a * i + d * j + Vector3i(0, k, 0)
	b.put(p.x, p.y, p.z, group, shade)


func rnd(x: int, y: int, z: int) -> float:
	return VoxelVolume.hash3(x, y, z)


## Coursed stone blocks (hearth, chimney): joints recessed into mortar.
func stone(x: int, y: int, z: int, base_y: int) -> void:
	var course := floori((y - base_y) / 8.0)
	var along := x + z + course * 5
	if posmod(y - base_y, 8) == 0 or posmod(along, 12) == 0:
		b.put(x, y, z, &"dmortar")
	else:
		b.put(x, y, z, &"dcobble", 1 + int(rnd(floori(along / 12.0), course, 7) * 3.99))


# ---------- the room ----------

## `coat`: &"fur" (dark) or &"ginger" (tabby, striped).
func cat(c: Vector3i, coat := &"fur") -> void:
	# A dark cat curled up asleep: loaf body, tucked head, tail round the front, white chest.
	for y in range(0, 5):
		for dz in range(-5, 6):
			for dx in range(-7, 8):
				var n := Vector3(dx / 7.0, (y - 1.0) / 4.0, dz / 5.0)
				if n.length() <= 1.0:
					var lit := n.dot(Vector3(-0.3, 0.8, 0.5)) > 0.35
					b.put(c.x + dx, c.y + y, c.z + dz, coat, (2 if posmod(c.x + dx, 3) == 0 else 1) if coat == &"ginger" and lit else (1 if lit else 2))
	var h := c + Vector3i(-6, 1, 3)
	for y in range(0, 5):
		for dz in range(-3, 3):
			for dx in range(-3, 3):
				if Vector3(dx + 0.5, y - 2.0, dz + 0.5).length() <= 2.9:
					b.put(h.x + dx, h.y + y, h.z + dz, coat, 1 if y > 2 else 2)
	b.put(h.x - 3, h.y + 5, h.z - 2, coat, 2)
	b.put(h.x - 2, h.y + 5, h.z + 1, coat, 2)
	b.put(h.x - 3, h.y + 2, h.z + 1, &"fur", 0)   # white chin
	b.put(h.x - 4, h.y + 3, h.z, &"dark")        # closed eye line
	b.put(h.x - 4, h.y + 3, h.z - 2, &"dark")
	for k in 10:
		var a := float(k) / 9.0 * PI
		b.put(c.x + int(cos(a) * 7.0), c.y, c.z + int(sin(a) * 5.0) + 2, coat, 2 if k < 8 else 0)


## Its back is to -x. Seat SEAT_H up, arms a forearm's height over it.
func armchair(o: Vector3i) -> void:
	var w := 14
	var deep := 12
	for x: int in [0, deep - 2]:
		for z: int in [0, w - 2]:
			b.box(o + Vector3i(x, 0, z), o + Vector3i(x + 2, SEAT_H - 3, z + 2), &"dtimber")
	for y in range(SEAT_H - 3, SEAT_H):
		for z in range(0, w):
			for x in range(0, deep):
				b.put(o.x + x, o.y + y, o.z + z, &"rug", 1 if y < SEAT_H - 1 else 2)
	for y in range(SEAT_H, SEAT_H + 14):
		for z in range(0, w):
			for x in range(0, 3):
				b.put(o.x + x, o.y + y, o.z + z, &"rug", 1 if y < SEAT_H + 12 and z > 1 and z < w - 2 else 0)
	for side: int in [0, w - 3]:
		b.box(o + Vector3i(0, SEAT_H, side), o + Vector3i(deep, SEAT_H + 4, side + 3), &"dtimber")


func sword(base: Vector3i) -> void:
	b.put(base.x, base.y - 4, base.z, &"brass", 2)                        # pommel
	b.box(base + Vector3i(0, -3, 0), base + Vector3i(1, 0, 1), &"dcloth")   # grip
	b.box(base + Vector3i(-2, 0, 0), base + Vector3i(3, 1, 1), &"brass")     # guard
	for k in range(1, 22):
		var w := 2 if k < 19 else 1
		for i in w:
			b.put(base.x + i - (1 if w == 2 else 0) + 1, base.y + k, base.z, &"iron", 1 if i == 0 else 0)


func axe(base: Vector3i) -> void:
	b.box(base, base + Vector3i(1, 28, 1), &"dtimber")
	for k in range(20, 28):
		var reach := 3 + (2 if k > 21 and k < 26 else 0)
		for i in range(1, reach):
			b.put(base.x + i, base.y + k, base.z, &"iron", 1 if i < reach - 1 else 0)


func shield(c: Vector3i, seed: int) -> void:
	for dy in range(-7, 8):
		for dx in range(-7, 8):
			var r := Vector2(dx, dy).length()
			if r > 7.2:
				continue
			var g := &"iron" if r > 6.2 else (&"brass" if r < 1.6 else &"rug")
			var s := 1 if g == &"rug" else (2 if g == &"brass" else 0)
			if g == &"rug":
				s = 1 if (dx > 0) == (seed % 2 == 0) else 3
				if absi(dx) < 1 or absi(dy) < 1:
					s = 0
			b.put(c.x + dx, c.y + dy, c.z, g, s)
			b.put(c.x + dx, c.y + dy, c.z + 1, &"dtimber", 1)


func crate(lo: Vector3i, size: Vector3i) -> void:
	for y in size.y:
		for z in size.z:
			for x in size.x:
				var ex := x == 0 or x == size.x - 1
				var ey := y == 0 or y == size.y - 1
				var ez := z == 0 or z == size.z - 1
				var edges := int(ex) + int(ey) + int(ez)
				if edges == 0:
					continue
				if edges >= 2:
					b.put(lo.x + x, lo.y + y, lo.z + z, &"dtimber", 1)
				elif posmod(y, 4) == 0 and not ey:
					b.put(lo.x + x, lo.y + y, lo.z + z, &"dark")
				else:
					b.put(lo.x + x, lo.y + y, lo.z + z, &"dplank", b.line_shade(x + z, y, floori(y / 4.0), lo.x))


func barrel(base: Vector3i, r: int, h: int) -> void:
	for y in h:
		var bulge := r + (1.0 if y > 2 and y < h - 3 else 0.0)
		for dz in range(-r - 1, r + 2):
			for dx in range(-r - 1, r + 2):
				var d := Vector2(dx, dz).length()
				if d > bulge:
					continue
				var stave := int((atan2(dz, dx) + PI) / TAU * 14.0)
				var hoop := y == 2 or y == h - 3
				if y == h - 1 and d < bulge - 1.2:
					b.put(base.x + dx, base.y + y, base.z + dz, &"dplank", 0)
				elif hoop:
					b.put(base.x + dx, base.y + y, base.z + dz, &"iron", 0)
				else:
					b.put(base.x + dx, base.y + y, base.z + dz, &"dplank", 1 + stave % 3)


func sack(c: Vector3i, r: int) -> void:
	for y in range(0, r * 2):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := Vector3(dx / float(r), (y - r * 0.8) / (r * 1.1), dz / float(r))
				if n.length() <= 1.0 + (rnd(c.x + dx, y, c.z + dz) - 0.5) * 0.15:
					b.put(c.x + dx, c.y + y, c.z + dz, &"canvas", 0 if n.dot(Vector3(-0.3, 0.8, 0.5)) > 0.3 else 2)
	var top := c.y + r * 2
	b.put(c.x, top, c.z, &"rope", 0)
	b.put(c.x, top + 1, c.z, &"canvas", 1)
	b.put(c.x + 1, top + 1, c.z, &"canvas", 1)


func armour(base: Vector3i) -> void:
	b.box(base + Vector3i(-1, 0, -1), base + Vector3i(2, 26, 2), &"dtimber")
	b.box(base + Vector3i(-5, 0, -5), base + Vector3i(6, 1, 6), &"dtimber")
	for y in range(14, 27):
		for dz in range(-3, 4):
			for dx in range(-6, 7):
				var w := 6 if y > 22 else 5
				if absi(dx) <= w and absi(dz) <= 3 - (1 if y < 17 else 0):
					b.put(base.x + dx, base.y + y, base.z + dz, &"iron", 1 if dx < 0 or y > 24 else 0)
	for y in range(27, 33):
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				if Vector3(dx, (y - 29.5) * 1.2, dz).length() <= 3.6:
					b.put(base.x + dx, base.y + y, base.z + dz, &"iron", 1 if y > 30 else 0)
	b.box(base + Vector3i(-4, 29, -2), base + Vector3i(-3, 30, 3), &"dark")      # visor slit (faces -x)
	b.put(base.x, base.y + 33, base.z, &"rug", 1)
	b.put(base.x, base.y + 34, base.z, &"rug", 2)


func lantern(top: Vector3i, chain: int) -> void:
	for k in chain:
		b.put(top.x, top.y - k, top.z, &"iron", k % 2)
	var y0 := top.y - chain - 7
	for y in range(y0, y0 + 7):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var edge_x := absi(dx) == 2
				var edge_z := absi(dz) == 2
				if y == y0 or y == y0 + 6:
					b.put(top.x + dx, y, top.z + dz, &"iron", 0)
				elif edge_x and edge_z:
					b.put(top.x + dx, y, top.z + dz, &"iron", 1)
				elif absi(dx) <= 1 and absi(dz) <= 1 and y > y0 + 1 and y < y0 + 6:
					b.put(top.x + dx, y, top.z + dz, &"lamp")
	b.put(top.x, y0 + 7, top.z, &"iron", 0)
	b.anchors.lamps.append(Vector3(top.x + 0.5, y0 + 3.5, top.z + 0.5))


func herbs(top: Vector3i, seed: int) -> void:
	b.put(top.x, top.y, top.z, &"rope", 0)
	b.put(top.x, top.y - 1, top.z, &"rope", 1)
	var shade := int(rnd(seed, 2, 3) * 2.99)
	for k in range(2, 11):
		var w := mini(k / 3, 2)
		for dz in range(-w, w + 1):
			for dx in range(-w, w + 1):
				if rnd(top.x + dx, k, top.z + dz) < 0.75 - k * 0.03:
					b.put(top.x + dx, top.y - k, top.z + dz, &"herb", clampi(shade + (1 if rnd(dx, k, dz) < 0.3 else 0), 0, 2))


func garlic(top: Vector3i) -> void:
	for k in 10:
		b.put(top.x, top.y - k, top.z, &"rope", 0)
		if k > 1 and k % 2 == 0:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
				b.put(top.x + d.x, top.y - k, top.z + d.y, &"bone", 2)


func fish(top: Vector3i) -> void:
	b.put(top.x, top.y, top.z, &"rope", 0)
	for k in range(1, 9):
		var w := 1 if k > 1 and k < 7 else 0
		for dz in range(-w, w + 1):
			b.put(top.x, top.y - k, top.z + dz, &"fish", 1 if dz <= 0 else 0)
	b.put(top.x, top.y - 9, top.z - 1, &"fish", 0)
	b.put(top.x, top.y - 9, top.z + 1, &"fish", 0)


func pot(top: Vector3i) -> void:
	b.put(top.x, top.y, top.z, &"iron", 0)
	b.put(top.x, top.y - 1, top.z, &"iron", 0)
	for y in range(2, 6):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if absi(dx) + absi(dz) < 4 and (y < 5 or absi(dx) == 2 or absi(dz) == 2):
					b.put(top.x + dx, top.y - y, top.z + dz, &"iron", 1 if y < 4 else 0)


func cage(top: Vector3i) -> void:
	for k in 6:
		b.put(top.x, top.y - k, top.z, &"brass", 0)
	var y0 := top.y - 18
	for y in range(y0, y0 + 12):
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				var r := Vector2(dx, dz).length()
				var dome := y > y0 + 8
				if (y == y0 and r < 4.5) or (absf(r - 4.0) < 0.6 and posmod(dx + dz, 2) == 0 and not dome) or (dome and absf(r - (4.0 - (y - y0 - 8) * 1.2)) < 0.7):
					b.put(top.x + dx, y, top.z + dz, &"brass", 1)
	# A stuffed bird on its perch.
	b.box(Vector3i(top.x - 3, y0 + 4, top.z), Vector3i(top.x + 4, y0 + 5, top.z + 1), &"dtimber")
	for y in range(y0 + 5, y0 + 9):
		for dx in range(-1, 2):
			b.put(top.x + dx, y, top.z, &"hat", 0 if y > y0 + 6 else 1)
	b.put(top.x - 2, y0 + 8, top.z, &"brass", 2)


# ---------- small stock: shelves, counter, mantel ----------

## Places a small item in a local frame and returns its width along `a`.
func item(kind: StringName, o: Vector3i, a: Vector3i, d: Vector3i, seed: int) -> int:
	match kind:
		&"bottle":
			return bottle(o, a, d, 3 + int(rnd(seed, 1, 1) * 3.0), int(rnd(seed, 2, 1) * 4.99))
		&"bottles":
			var n := 2 + int(rnd(seed, 3, 1) * 3.0)
			var w := 0
			for i in n:
				w += bottle(o + a * w, a, d, 3 + int(rnd(seed + i, 1, 1) * 3.0), int(rnd(seed + i, 2, 1) * 4.99))
			return w
		&"jar":
			var h := 4 + int(rnd(seed, 4, 1) * 2.0)
			for k in h:
				for j in 4:
					for i in 4:
						if (i == 0 or i == 3) and (j == 0 or j == 3):
							continue
						vox(o, a, d, i, j, k, &"clay", 0 if k == h - 1 else (2 if i + j < 3 else 1))
			vox(o, a, d, 1, 1, h, &"clay", 0)
			vox(o, a, d, 2, 2, h, &"clay", 0)
			return 4
		&"books":
			var n := 5 + int(rnd(seed, 5, 1) * 7.0)
			for t in n:
				var h := 5 + int(rnd(seed, t, 2) * 4.0)
				var col := int(rnd(t, seed, 3) * 4.99)
				for k in h:
					for j in 5:
						vox(o, a, d, t, j, k, &"book", col)
				if rnd(seed, t, 4) < 0.45:
					vox(o, a, d, t, 0, h - 2, &"gold", 2)
			return n
		&"box":
			for k in 4:
				for j in 4:
					for i in 5:
						var edge := int(i == 0 or i == 4) + int(j == 0 or j == 3) + int(k == 0 or k == 3) >= 2
						vox(o, a, d, i, j, k, &"dtimber" if edge else &"dplank", 1 if edge else 2)
			vox(o, a, d, 2, -1, 2, &"brass", 2)
			return 5
		&"scrolls":
			for s: Vector2i in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(1, 2)]:
				for j in 6:
					for i in 2:
						for k in 2:
							vox(o, a, d, s.x + i, j, s.y + k, &"canvas", 0 if j == 0 else 1)
				vox(o, a, d, s.x, 2, s.y + 1, &"rope", 0)
			return 4
		&"skull", &"skull_candle":
			for k in 5:
				for j in 5:
					for i in 5:
						if k == 0 and (i == 0 or i == 4 or j > 3):
							continue
						if k == 4 and (i == 0 or i == 4 or j == 0 or j == 4):
							continue
						vox(o, a, d, i, j, k, &"bone", 2 if k > 2 else 1)
			vox(o, a, d, 1, 0, 2, &"dark")
			vox(o, a, d, 3, 0, 2, &"dark")
			vox(o, a, d, 2, 0, 1, &"dark")
			vox(o, a, d, 1, 0, 0, &"dark")
			vox(o, a, d, 3, 0, 0, &"dark")
			if kind == &"skull_candle":
				candle(o + a * 2 + d * 2 + Vector3i(0, 5, 0), 3)
			return 5
		&"coins":
			for s in 3:
				var h := 1 + int(rnd(seed, s, 6) * 4.0)
				for k in h:
					vox(o, a, d, s, s % 2, k, &"gold", 1 + (k % 2) * 2)
			return 3
		&"candle":
			candle(o + d, 3 + int(rnd(seed, 7, 1) * 3.0))
			return 2
		&"clock":
			for k in 7:
				for i in 5:
					for j in 3:
						if k == 6 and (i == 0 or i == 4):
							continue
						vox(o, a, d, i, j, k, &"brass", 1 if j > 0 else 0)
			vox(o, a, d, 2, -1, 4, &"bone", 2)
			vox(o, a, d, 2, -1, 3, &"dark")
			return 5
		&"scales":
			vox(o, a, d, 3, 2, 0, &"brass", 0)
			for k in range(1, 7):
				vox(o, a, d, 3, 2, k, &"brass", 1)
			for i in 7:
				vox(o, a, d, i, 2, 7, &"brass", 2)
			for e: int in [0, 6]:
				for j in range(1, 4):
					for i in range(e - 1, e + 2):
						vox(o, a, d, i, j, 3, &"brass", 1)
				vox(o, a, d, e, 2, 4, &"gold", 3)
			return 7
		&"ledger":
			for j in 6:
				for i in 9:
					vox(o, a, d, i, j, 0, &"book", 0)
					if i != 4:
						vox(o, a, d, i, j, 1, &"wax", 1 if posmod(j, 2) == 0 or i == 0 or i == 8 else 0)
			vox(o, a, d, 6, 7, 1, &"bone", 2)        # quill
			vox(o, a, d, 7, 8, 2, &"bone", 2)
			vox(o, a, d, 8, 9, 3, &"bone", 1)
			return 9
		&"bell":
			for k in 3:
				for j in range(-1, 2):
					for i in range(-1, 2):
						if absi(i) + absi(j) <= 2 - k / 2:
							vox(o, a, d, i + 1, j + 2, k, &"brass", 2 if k == 2 else 1)
			vox(o, a, d, 1, 2, 3, &"brass", 0)
			return 3
	return 0


func bottle(o: Vector3i, a: Vector3i, d: Vector3i, h: int, colour: int) -> int:
	var g := &"elixir" if rnd(o.x, o.y, o.z) < 0.14 else &"potion"
	var c := colour % (b.pal.groups[g] as Array).size()
	for k in h:
		for j in 3:
			for i in 3:
				if k == h - 1 and i != 1 and j != 1:
					continue
				vox(o, a, d, i, j, k, g, c)
	vox(o, a, d, 1, 1, h, g, c)
	vox(o, a, d, 1, 1, h + 1, &"dtimber", 3)
	return 3


func candle(p: Vector3i, h: int) -> void:
	for k in h:
		b.put(p.x, p.y + k, p.z, &"wax", 1 if k > 0 else 0)
	b.put(p.x + 1, p.y, p.z, &"wax", 0)
	b.put(p.x, p.y + h, p.z, &"ember", 2)
	b.anchors.candles.append(Vector3(p.x + 0.5, p.y + h + 0.6, p.z + 0.5))



# ---------- inn furnishings ----------

## Half-timbered walls above the dado: posts every `bay`, a rail at `rail`, a brace in every other
## panel, plaster infill (with the odd patch fallen away to show the stone). Timbers stand proud.
func half_timber(lo: Vector3i, hi: Vector3i, from_y: int, to_y: int, rail: int, bay := 36) -> void:
	for y in range(from_y, to_y):
		for z in range(lo.z, hi.z):
			_timber_face(Vector3i(lo.x - 1, y, z), Vector3i(1, 0, 0), z - lo.z, y, from_y, rail, bay)
			_timber_face(Vector3i(hi.x, y, z), Vector3i(-1, 0, 0), z - lo.z, y, from_y, rail, bay)
		for x in range(lo.x, hi.x):
			_timber_face(Vector3i(x, y, lo.z - 1), Vector3i(0, 0, 1), x - lo.x, y, from_y, rail, bay)
			_timber_face(Vector3i(x, y, hi.z), Vector3i(0, 0, -1), x - lo.x, y, from_y, rail, bay)


func _timber_face(p: Vector3i, inward: Vector3i, u: int, y: int, from_y: int, rail: int, bay: int) -> void:
	var front := p + inward
	var back := p - inward
	if b.solid(front.x, front.y, front.z) or not b.solid(back.x, back.y, back.z):
		return
	var pu := posmod(u, bay)
	var post := pu < 4
	var beam := y >= rail and y < rail + 4
	var panel_i := floori(u / float(bay))
	var low := y < rail
	var span := float(rail - from_y) if low else 40.0
	var pv := float(y - from_y) if low else float(y - rail - 4)
	var t := (pu - 4) / float(bay - 4)
	var brace := posmod(panel_i, 2) == 0 and low and absf(t * span - pv) < 2.2
	if post or beam or brace:
		b.put(p.x, p.y, p.z, &"dtimber", b.line_shade(y if post else u, u if post else y, panel_i, 0))
		if post or beam:
			b.put(front.x, front.y, front.z, &"dtimber", 1 if beam else 2)
		return
	var bare := VoxelVolume.value_noise(u / 7.0 + panel_i * 3.1, y / 6.0, 17) > 0.78
	if bare:
		return   # plaster fallen away: the cobble shows
	var n := VoxelVolume.value_noise(u / 5.0, y / 5.0, 23)
	b.put(p.x, p.y, p.z, &"dplaster", clampi(int(n * 3.5) + (1 if rnd(p.x, p.y, p.z) < 0.1 else 0), 0, 3))


## A doorway through a wall with a timber frame on the face `n` points out of, and a swinging door
## (a DungeonDoor, placed by the scene from anchors.doors). `base` is the centre of the opening's
## bottom on the wall's face; the opening runs `depth` voxels into the wall (against n). The leaf
## hangs on the left post seen from the n side, swings away from that side, sits mid-wall.
func door(base: Vector3i, n: Vector3i, w: int, h: int, depth: int, number := 0, style := &"guest", locked := false, open := false) -> void:
	var side := Vector3i(absi(n.z), 0, absi(n.x))
	if n.x > 0 or n.z < 0:
		side = -side           # keep "left seen from the n side" consistent
	for s in range(-w / 2, w - w / 2):
		for y in h:
			for k in depth:
				var p := base + side * s - n * k + Vector3i(0, y, 0)
				b.volume.set_voxel(p.x, p.y, p.z, 0)
	for s in range(-w / 2 - 3, w - w / 2 + 3):
		for y in range(0, h + 3):
			var frame := s < -w / 2 or s >= w - w / 2 or y >= h
			if not frame:
				continue
			var p := base + side * s + Vector3i(0, y, 0)
			b.put(p.x, p.y, p.z, &"dtimber", 1)
			b.put(p.x + n.x, p.y, p.z + n.z, &"dtimber", 2 if y < h else 3)
	# Hinge: the outer edge of the first opening voxel across, mid-depth through the wall.
	var an := Vector3(absi(n.x), 0, absi(n.z))
	var hinge := Vector3(base + side * (-w / 2)) + an * 0.5 - Vector3(n) * ((depth - 1) * 0.5)
	if side.x + side.z < 0:
		hinge += Vector3(absi(side.x), 0, absi(side.z))
	b.anchors.doors.append({hinge = hinge, along = side, out = -n, w = w, h = h, number = number,
			style = style, locked = locked, open = open})


## Trestle table along `a` (len x width), top at `top_h`, with candle/food laid by the caller.
func table(o: Vector3i, len: int, width: int, top_h: int) -> void:
	for i in len:
		for j in width:
			var edge := i == 0 or i == len - 1 or j == 0 or j == width - 1
			b.put(o.x + i, o.y + top_h - 1, o.z + j, &"dplank", 1 if edge else b.line_shade(i, j, floori(j / 4.0), 0))
			b.put(o.x + i, o.y + top_h - 2, o.z + j, &"dtimber", 1)
	for i: int in [3, len - 5]:
		for k in top_h - 2:
			for j in range(2, width - 2):
				if k < 2 or j == 2 or j == width - 3:
					b.put(o.x + i, o.y + k, o.z + j, &"dtimber", 2)
					b.put(o.x + i + 1, o.y + k, o.z + j, &"dtimber", 1)
	for i in range(3, len - 3):
		b.put(o.x + i, o.y + 4, o.z + width / 2, &"dtimber", 2)   # stretcher


func bench(o: Vector3i, len: int) -> void:
	for i in len:
		for j in 4:
			b.put(o.x + i, o.y + SEAT_H - 1, o.z + j, &"dplank", 2 if j > 0 and j < 3 else 1)
	for i: int in [2, len - 3]:
		for k in SEAT_H - 1:
			b.put(o.x + i, o.y + k, o.z + 1, &"dtimber", 1)
			b.put(o.x + i, o.y + k, o.z + 2, &"dtimber", 2)


func round_table(c: Vector3i, r: int, top_h: int) -> void:
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var d := Vector2(dx, dz).length()
			if d <= r + 0.3:
				b.put(c.x + dx, c.y + top_h - 1, c.z + dz, &"dplank", 1 if d > r - 1.0 else 2)
	b.box(c + Vector3i(-1, 0, -1), c + Vector3i(1, top_h - 1, 1), &"dtimber")
	for d: Vector2i in [Vector2i(-4, 0), Vector2i(4, 0), Vector2i(0, -4), Vector2i(0, 4)]:
		b.put(c.x + d.x / 2, c.y, c.z + d.y / 2, &"dtimber", 2)
		b.put(c.x + d.x, c.y, c.z + d.y, &"dtimber", 2)


func stool(c: Vector3i, high := SEAT_H) -> void:
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if absi(dx) + absi(dz) < 4:
				b.put(c.x + dx, c.y + high - 1, c.z + dz, &"dplank", 2)
	for d: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		for k in high - 1:
			b.put(c.x + d.x, c.y + k, c.z + d.y, &"dtimber", 1)


## Lists a small thing for the scene to draw at its true size (TableThings), its foot at `at` (voxels). False when the host
## draws none itself (no `anchors.laid`): then it has to be cut from whole voxels, two or three times the size of a real one.
func lay(model: String, at: Vector3, yaw := 0.0) -> bool:
	var anchors: Variant = b.get(&"anchors")
	if not (anchors is Dictionary and (anchors as Dictionary).has("laid")):
		return false
	(anchors["laid"] as Array).append([model, at, yaw])
	return true


## Food as somebody left it there: a loaf whole or cut, a joint or what is left of one.
static func _laid_food(food: StringName, seed: int) -> String:
	match food:
		&"bread":
			return "laid_loaf" if posmod(seed, 3) == 0 else "laid_loaf_cut"
		&"meat":
			return "laid_plate" if posmod(seed, 3) == 0 else "laid_meat"
	return "laid_" + food


## Things laid on a table top at p (first air voxel above it).
func plate(p: Vector3i, food: StringName, seed: int) -> void:
	if lay(_laid_food(food, seed), Vector3(p.x + 0.5, p.y, p.z + 0.5), (float(posmod(p.x * 53 + p.z * 29 + seed * 11, 9)) - 4.0) * 0.12):
		return
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if absi(dx) + absi(dz) < 4:
				b.put(p.x + dx, p.y, p.z + dz, &"bone", 2 if absi(dx) + absi(dz) < 3 else 1)
	match food:
		&"bread":
			for k in 3:
				for dz in range(-1, 2):
					for dx in range(-2, 3):
						if k < 2 or (absi(dx) < 2 and dz == 0):
							b.put(p.x + dx, p.y + 1 + k, p.z + dz, &"bread", 2 if k > 0 else 1)
			b.put(p.x - 1, p.y + 3, p.z, &"bread", 1)
			b.put(p.x + 1, p.y + 3, p.z, &"bread", 1)
		&"cheese":
			for k in 2:
				for dz in range(-2, 3):
					for dx in range(-2, 3):
						if Vector2(dx, dz).length() <= 2.3 and not (dx > 0 and dz > 0):
							b.put(p.x + dx, p.y + 1 + k, p.z + dz, &"cheese", 2 if k == 1 else 1)
		&"meat":
			for dx in range(-2, 2):
				b.put(p.x + dx, p.y + 1, p.z, &"meat", 2)
				b.put(p.x + dx, p.y + 2, p.z, &"meat", 3 if dx < 0 else 2)
			b.put(p.x + 2, p.y + 1, p.z, &"bone", 2)
			b.put(p.x + 3, p.y + 1, p.z, &"bone", 2)
		&"stew":
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					b.put(p.x + dx, p.y + 1, p.z + dz, &"clay", 1)
			b.put(p.x, p.y + 2, p.z, &"meat", 2)
			b.put(p.x + 1, p.y + 2, p.z, &"herb", 1)


## A tankard of ale.
func mug(p: Vector3i, foam := true) -> void:
	if lay("tankard", Vector3(p.x + 0.5, p.y, p.z + 0.5), float(posmod(p.x * 37 + p.z * 101, 63)) * 0.1):
		return
	for k in 4:
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dz == 0 and k > 0:
					b.put(p.x, p.y + k, p.z, &"ale", 2 if foam and k == 3 else 1)
				else:
					b.put(p.x + dx, p.y + k, p.z + dz, &"iron" if k == 1 else &"dplank", 0 if k == 1 else 2)
	if foam:
		b.put(p.x, p.y + 4, p.z, &"ale", 2)
	b.put(p.x + 2, p.y + 2, p.z, &"dplank", 1)
	b.put(p.x + 2, p.y + 1, p.z, &"dplank", 1)


# ---------- gaol and cellar ----------

## A hanging chain from `top` down `length` voxels, links alternating; ends in a shackle if asked.
func chain(top: Vector3i, length: int, shackle := false) -> void:
	for k in length:
		var off := 1 if posmod(k, 4) == 2 else 0
		b.put(top.x + off, top.y - k, top.z, &"iron", k % 2)
	if shackle:
		var y := top.y - length
		for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(0, -2)]:
			b.put(top.x + d.x, y + d.y, top.z, &"iron", 0)


## A lantern of pale alchemical light (the gaol's lamps), hung on a chain.
func cold_lantern(top: Vector3i, chain_len: int) -> void:
	chain(top, chain_len)
	var y0 := top.y - chain_len - 7
	for y in range(y0, y0 + 7):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var edge := absi(dx) == 2 and absi(dz) == 2
				if y == y0 or y == y0 + 6:
					if absi(dx) + absi(dz) < 4:
						b.put(top.x + dx, y, top.z + dz, &"iron", 0)
				elif edge:
					b.put(top.x + dx, y, top.z + dz, &"iron", 1)
				elif absi(dx) <= 1 and absi(dz) <= 1 and y > y0 + 1 and y < y0 + 6:
					b.put(top.x + dx, y, top.z + dz, &"coldlamp")
	b.put(top.x, y0 - 1, top.z, &"iron", 0)
	b.anchors.cold.append(Vector3(top.x + 0.5, y0 + 3.5, top.z + 0.5))


## A rat: no voxels, a live one (actors/critters) starts here and roams the room from it.
func rat(p: Vector3i, facing: Vector3i) -> void:
	b.anchors.rats.append({pos = Vector3(p) + Vector3(0.5, 0.0, 0.5), facing = Vector3(facing)})


## A barrel on its side in a rack, iron hoops, a brass tap facing -x.
func keg(c: Vector3i) -> void:
	for x in range(-10, 11):
		var bulge := 7.0 if absi(x) < 7 else 6.0
		for dy in range(-7, 8):
			for dz in range(-7, 8):
				var d := Vector2(dy, dz).length()
				if d > bulge:
					continue
				var hoop := absi(x) == 8 or absi(x) == 3
				var face := x == -10 and d < bulge - 1.0
				var stave := int((atan2(dz, dy) + PI) / TAU * 16.0)
				b.put(c.x + x, c.y + dy, c.z + dz, &"iron" if hoop else &"dplank", 0 if hoop else (0 if face else 1 + stave % 3))
	b.put(c.x - 11, c.y - 3, c.z, &"brass", 1)
	b.put(c.x - 12, c.y - 3, c.z, &"brass", 2)
	b.put(c.x - 12, c.y - 4, c.z, &"brass", 1)


## A skeleton slumped against a wall, wrists chained above its head. Frame: o = between its feet
## on the floor, d = into the wall it sits against, a = its left.
func skeleton(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	# Skull (tilted), ribcage, spine, pelvis on the floor, legs out in front.
	for i in range(-2, 3):
		for k in range(16, 21):
			for j in range(-2, 2):
				if Vector3(i, (k - 18) * 1.1, j + 0.5).length() <= 2.6:
					vox(o, a, d, i, j + 4, k, &"bone", 2 if k > 17 else 1)
	vox(o, a, d, -1, 2, 18, &"dark")
	vox(o, a, d, 1, 2, 18, &"dark")
	vox(o, a, d, 0, 2, 17, &"dark")
	for k in range(8, 15):
		vox(o, a, d, 0, 5, k, &"bone", 1)
		if k > 9 and k % 2 == 0:
			for i in range(-3, 4):
				vox(o, a, d, i, 4 + (1 if absi(i) == 3 else 0), k, &"bone", 2)
	for i in range(-3, 4):
		vox(o, a, d, i, 4, 7, &"bone", 1)
	for side: int in [-2, 2]:
		for j in range(-6, 4):
			vox(o, a, d, side, j, 1 if j > -2 else 0, &"bone", 2)
		vox(o, a, d, side, -7, 0, &"bone", 1)
		# Arms up to the shackles on the wall.
		for k in range(14, 26):
			vox(o, a, d, side * 2 + (side if k > 20 else 0), 6, k, &"bone", 2)
		chain(o + a * (side * 3) + d * 6 + Vector3i(0, 30, 0), 4, true)
	vox(o, a, d, 0, 6, 27, &"iron", 0)
	b.anchors.flies.append(Vector3(o + d * 4) + Vector3(0.5, 12.0, 0.5))
