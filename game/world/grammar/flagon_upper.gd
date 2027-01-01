extends RefCounted
## The Sunken Flagon over its taproom: a landing with a seat in the window, a passage with four doors, and behind each another
## kind of guest: the drovers' room round the warm chimney, Marta's own (a captain's cabin put on land), the cloth merchant's with the
## great bed, and the one that is let to the hero. What has a body stands in the pen (body()); what one sees is worked over it with
## FineCraft (dress()), as FlagonLook does downstairs. Coordinates are the pen's: x -92..91, z -68..73, the boards' top at 60.

const FineCraft := preload("res://world/grammar/fine_craft.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK              # +z, to the street
const W0 := -92.5
const E0 := 91.5
const N0 := -68.5
const F0 := 73.5
const Y0 := 60.0
const TOP := 100.0                   # the rooms' ceiling; the landing is open to the thatch
const DOOR_H := 35                   # the doorways' height over the boards
const SILL := 70.0
const HEAD := 93.0

const ROLES := {
	"straw": ["#a88a4c", "#96793f", "#b69a5c"],  # theme-lint: ok (house stuff)
	"ticking": ["#b9ab8c", "#a99b7d"],  # theme-lint: ok (house stuff)
	"cabin": ["#5f7f7c", "#587672"],  # theme-lint: ok (house stuff)
	"lime": ["#c6b797"],  # theme-lint: ok (house stuff)
	"rose": ["#b08a72"],  # theme-lint: ok (house stuff)
	"thatch": ["#7a6238", "#6b552f", "#87703f"],  # theme-lint: ok (house stuff)
	"fur": ["#6a5442", "#7a6350", "#5a4636"],  # theme-lint: ok (house stuff)
	"cat": ["#3a3532", "#46403c"],  # theme-lint: ok (house stuff)
	"apple": ["#8e2f22", "#7d6a2a"],  # theme-lint: ok (house stuff)
	"drape": ["#5a1d1b", "#64211e"],  # theme-lint: ok (house stuff)
	"walnut": ["#4a2f1f", "#543724"],  # theme-lint: ok (house stuff)
}
const KINDS := {"straw": 7.0, "ticking": 7.0, "cabin": 2.0, "lime": 2.0, "rose": 2.0, "thatch": 7.0, "fur": 7.0, "cat": 7.0, "apple": 8.0}

## The rooms: where each lies [x0, x1, z0, z1], its windows [a point of the pane, the way in].
const ROOMS := {
	"landing": [-92.5, -51.5, -68.5, 73.5], "passage": [-51.5, 66.5, -8.5, 15.5], "drovers": [-48.5, 41.5, -68.5, -11.5],
	"marta": [44.5, 91.5, -68.5, -11.5], "merchant": [-48.5, 27.5, 18.5, 73.5], "guest": [30.5, 91.5, 18.5, 73.5], "alcove": [69.5, 91.5, -8.5, 18.5],
}
const PANES := [["landing", Vector3(-70, 81.5, 73.5), Vector3.FORWARD], ["landing", Vector3(-60, 81.5, -68.5), Vector3.BACK], ["landing", Vector3(-92.5, 81.5, -20), Vector3.RIGHT],
	["merchant", Vector3(-26, 81.5, 73.5), Vector3.FORWARD], ["merchant", Vector3(18, 81.5, 73.5), Vector3.FORWARD], ["guest", Vector3(62, 81.5, 73.5), Vector3.FORWARD],
	["marta", Vector3(72, 81.5, -68.5), Vector3.BACK], ["marta", Vector3(91.5, 81.5, -20), Vector3.LEFT], ["drovers", Vector3(33, 81.5, -68.5), Vector3.BACK]]
## The doorways: [x from, x to, the wall's z on the passage's side, the way into the room, which way its leaf lies along the wall]. 16 wide.
const DOORS := {"drovers": [4, 19, -9, -1, 1], "marta": [48, 63, -9, -1, 1], "merchant": [-8, 7, 16, 1, 1], "guest": [48, 63, 16, 1, -1]}
## Lamps and candles that give light: [place, energy, range].
const LAMPS := [[Vector3(-64, 96, -20), 1.7, 4.2], [Vector3(-20, 91, 13), 1.1, 2.6], [Vector3(38, 91, -6), 1.1, 2.6], [Vector3(-26, 76, -52), 1.7, 3.6],
	[Vector3(84, 77, -60), 1.7, 3.6], [Vector3(20, 78, 62), 1.8, 3.8], [Vector3(66, 78, 64), 1.7, 3.8]]
## Where one stands to use each thing (voxels, x and z); test_flagon_upper walks to them.
const USES := {"landing_top": Vector2i(-84, -52), "window_seat": Vector2i(-72, 54), "linen_press": Vector2i(-68, 46), "passage_end": Vector2i(56, 4),
	"drovers_bunk": Vector2i(-26, -26), "drovers_stool": Vector2i(-17, -40), "drovers_pallet": Vector2i(16, -30), "marta_desk": Vector2i(72, -44), "marta_bed": Vector2i(70, -34),
	"merchant_bed": Vector2i(-20, 30), "merchant_table": Vector2i(8, 46), "guest_bed": Vector2i(72, 26), "guest_table": Vector2i(56, 50), "guest_basin": Vector2i(76, 50)}


## Where one who was saved at `at` (metres, the hall's own) in the bare loft of before stands now: anywhere up there but on the landing's
## open boards, he is set on them. Two that lay apart are set down apart. Any other place is given back as it came.
static func on_the_landing(at: Vector3) -> Vector3:
	var x := at.x * 16.0
	var z := at.z * 16.0
	if at.y < (Y0 - 3.0) / 16.0 or at.y > (Y0 + 60.0) / 16.0 or x < W0 or x > E0 or z < N0 or z > F0:
		return at
	if x < -76.5 and z > -40.5 and z < 30.5:                      # over the stair: it is where it was
		return at
	if x < -57.0 and z > -53.0 and z < 27.0:
		return at
	return Vector3(lerpf(-69.0, -59.0, (x - W0) / (E0 - W0)), Y0 + 0.4, lerpf(-44.0, 24.0, (z - N0) / (F0 - N0))) / 16.0


# ------------------------------------------------------------------ what one walks against

## Lays the walls, the ceiling and the furniture into the pen (a VoxelCraft.Pen), in place of the old loft's.
static func body(p: Object) -> void:
	var fill := func(g: StringName, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void: p.call(&"box", g, x0, y0, z0, x1, y1, z1)
	var none := func(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void: p.call(&"clear", x0, y0, z0, x1, y1, z1)
	var pl := &"plank"
	var oak := &"oak"
	# partitions: the landing's goes up to the thatch, the others to the ceiling
	fill.call(&"plast", -51, 60, -68, -49, 103, 73)
	for z in range(-68, 74):
		var ry := 104 + int((80.5 - absf(float(z) - 2.5)) * 0.8) - 5
		fill.call(&"plast", -51, 104, z, -49, ry, z)
	fill.call(&"plast", -48, 60, -11, 91, 99, -9)
	fill.call(&"plast", -48, 60, 16, 69, 99, 18)
	fill.call(&"plast", 67, 60, -8, 69, 99, 15)
	fill.call(&"plast", 42, 60, -68, 44, 99, -12)
	fill.call(&"plast", 28, 60, 19, 30, 99, 73)
	none.call(-51, 60, -8, -49, 98, 15)                          # the passage's mouth
	for d: String in DOORS:
		var q: Array = DOORS[d]
		var za := int(q[2]) if int(q[3]) > 0 else int(q[2]) - 2
		none.call(int(q[0]), 60, za, int(q[1]), 60 + DOOR_H - 1, za + 2)
		# the leaf stands open, flat to the room's side of the wall
		var lx := int(q[1]) + 1 if int(q[4]) > 0 else int(q[0]) - 16
		var lz := za - 2 if int(q[3]) < 0 else za + 3
		fill.call(pl, lx, 61, lz, lx + 15, 60 + DOOR_H - 2, lz + 1)
	fill.call(pl, -48, 100, -68, 91, 101, 73)
	# the landing: the seat in the window, the linen press, a table by the back window
	fill.call(pl, -86, 60, 62, -54, 67, 73)
	fill.call(oak, -62, 60, 34, -52, 93, 58)
	fill.call(oak, -67, 60, -68, -53, 71, -61)
	p.call(&"drum", &"trunk", -87, -63, 60, 65, 3.4)
	# the drovers: two bunks over two, the pallet, a crate with their dice, two stools
	for b: Array in [[-67, -41], [-39, -13]]:
		fill.call(oak, -48, 60, int(b[0]), -34, 67, int(b[1]))
		fill.call(oak, -48, 82, int(b[0]), -34, 87, int(b[1]))
		for pz: int in b:
			fill.call(oak, -35, 60, pz, -34, 96, pz)
	fill.call(pl, 26, 60, -56, 40, 64, -26)
	fill.call(pl, -13, 60, -60, 12, 65, -57)                      # their boots in a row, the stockings over them
	fill.call(pl, 33, 60, -20, 39, 67, -14)                       # sacks
	fill.call(pl, 28, 60, -18, 33, 65, -13)
	fill.call(pl, -30, 68, -15, -1, 88, -12)                      # what hangs on their pegs
	fill.call(oak, -30, 60, -58, -21, 69, -49)
	for s: Array in [[-25, -43], [-14, -53]]:
		p.call(&"drum", &"trunk", int(s[0]), int(s[1]), 60, 66, 2.6)
	# Marta: her bunk under the back wall's corner, the desk under the window, her chair and sea chest
	fill.call(oak, 45, 60, -68, 59, 69, -37)
	fill.call(oak, 64, 60, -68, 91, 72, -58)
	fill.call(oak, 73, 60, -55, 81, 67, -48)
	fill.call(pl, 82, 60, -36, 91, 68, -20)
	fill.call(pl, 45, 65, -35, 47, 88, -26)                       # her coat
	fill.call(pl, 81, 82, -17, 89, 91, -12)                       # her hat
	fill.call(pl, 84, 71, -52, 91, 86, -38)                       # the ship on its board
	# the merchant: the great bed, a table of cloth, his chair, the travelling chest
	fill.call(oak, -48, 60, 34, -16, 70, 58)
	for bp: Array in [[-48, 34], [-48, 57], [-18, 34], [-18, 57]]:
		fill.call(oak, int(bp[0]), 60, int(bp[1]), int(bp[0]) + 1, 94, int(bp[1]) + 1)
	fill.call(oak, 10, 60, 58, 27, 72, 72)
	fill.call(oak, 0, 60, 60, 7, 67, 67)
	fill.call(pl, 14, 60, 22, 27, 69, 34)
	# the hero's: the bed in its alcove, the chest at the wall, the table in the window, a chair, the washstand
	fill.call(oak, 78, 60, -8, 91, 69, 24)
	fill.call(oak, 52, 60, 62, 74, 71, 73)
	fill.call(oak, 58, 60, 53, 66, 67, 60)
	fill.call(oak, 83, 60, 44, 91, 71, 58)
	fill.call(pl, 31, 60, 40, 39, 68, 56)


static func lights(p: Object) -> void:
	for l: Array in LAMPS:
		var at: Vector3 = l[0]
		p.call(&"light", int(p.get(&"cx")) + int(at.x), int(at.y) + int(p.get(&"gy")), int(p.get(&"cz")) + int(at.z), Color(1.0, 0.76, 0.48), float(l[1]), float(l[2]))      # theme-lint: ok (a flame's own light)
		(p.get(&"lights") as Array)[-1].merge({"casts": true, "shade": 0.6, "up": true})


# ------------------------------------------------------------------ what one sees

var k: FineCraft


static func dress(craft: FineCraft, p: Object, shown: VoxelVolume) -> void:
	var c := Vector3i(int(p.get(&"cx")), int(p.get(&"gy")), int(p.get(&"cz")))
	# what is worked here is left out of the drawn voxels, but the boards' lowest layer (the taproom's ceiling hides it)
	shown.fill_box(c + Vector3i(-92, 60, -68), c + Vector3i(91, 101, 73), 0)
	shown.fill_box(c + Vector3i(-92, 57, -68), c + Vector3i(91, 59, 73), 0)
	for z in range(-68, 74):
		var ry := 104 + int((80.5 - absf(float(z) - 2.5)) * 0.8) - 5
		shown.fill_box(c + Vector3i(-51, 102, z), c + Vector3i(-49, ry, z), 0)
	var me := new()
	me.k = craft
	me._go()


func _go() -> void:
	k.add_roles(ROLES, KINDS)
	k.tint = _worn
	k.open_sky = 0.05
	k.panes_up = PANES.map(func(q: Array) -> Array: return [q[1], q[2], 7.0, 11.5])
	_floor()
	_outer_walls()
	_ceilings()
	k.casts(true)
	_partitions()
	_doors()
	_landing()
	_passage()
	_drovers()
	_marta()
	_merchant()
	_guest()
	k.casts(false)
	_dark_between()


## Feet along the ways, dust in the corners, damp under the thatch, the day by each room's own windows.
func _worn(p: Vector3, c: Color) -> Color:
	var g := 1.0
	var room := ""
	for r: String in ROOMS:
		var q: Array = ROOMS[r]
		if p.x > float(q[0]) - 0.6 and p.x < float(q[1]) + 0.6 and p.z > float(q[2]) - 0.6 and p.z < float(q[3]) + 0.6:
			room = r
			var wall := minf(minf(p.x - float(q[0]), float(q[1]) - p.x), minf(p.z - float(q[2]), float(q[3]) - p.z))
			if p.y < 61.2:
				g *= lerpf(0.58, 1.0, smoothstep(0.0, 9.0, wall))
			elif p.y > 90.0 and p.y < 101.0:
				g *= lerpf(1.0, 0.72, smoothstep(90.0, 100.0, p.y)) * lerpf(0.78, 1.0, smoothstep(0.0, 8.0, wall))
			break
	if p.y < 61.2:
		var walk := minf(_from(p, Vector2(-84, -52), Vector2(-62, -44)), minf(_from(p, Vector2(-62, -44), Vector2(-62, 4)), _from(p, Vector2(-62, 4), Vector2(58, 4))))
		g *= lerpf(1.12, 0.90, smoothstep(3.0, 14.0, walk))
	elif p.y > 101.0:
		g *= lerpf(0.72, 0.42, smoothstep(101.0, 160.0, p.y))
	elif p.y < 74.0:
		g *= lerpf(0.84, 1.0, smoothstep(60.0, 74.0, p.y))
	var day := 0.0
	for w: Array in PANES:
		if w[0] == room or (room == "alcove" and w[0] == "guest") or (room == "passage" and w[0] == "landing"):
			var at: Vector3 = w[1]
			day += exp(-Vector2(p.x - at.x, p.z - at.z).length() / 26.0)
	return Color(c.r * g, c.g * g, c.b * g, c.a + 0.26 * minf(day, 1.0))


static func _from(p: Vector3, a: Vector2, b: Vector2) -> float:
	var q := Vector2(p.x, p.z)
	return q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b))


static func _soft(x: float, y: float) -> float:
	var ix := floori(x)
	var iy := floori(y)
	var fx := smoothstep(0.0, 1.0, x - float(ix))
	var fy := smoothstep(0.0, 1.0, y - float(iy))
	var a := lerpf(VoxelVolume.hash3(ix, iy, 91), VoxelVolume.hash3(ix + 1, iy, 91), fx)
	var b := lerpf(VoxelVolume.hash3(ix, iy + 1, 91), VoxelVolume.hash3(ix + 1, iy + 1, 91), fx)
	return lerpf(a, b, fy) * 2.0 - 1.0


# ------------------------------------------------------------------ the shell

func _boards(x0: float, x1: float, z0: float, z1: float, along_x: bool, role := "floor") -> void:
	var a0 := z0 if along_x else x0
	var a1 := z1 if along_x else x1
	var n := maxi(1, roundi((a1 - a0) / 7.4))
	var wide := (a1 - a0) / float(n)
	for i in n:
		var at := a0 + wide * (float(i) + 0.5)
		var s := x0 if along_x else z0
		var end := x1 if along_x else z1
		while s < end - 0.1:
			var long := k.between(30.0, 64.0)
			if end - s - long < 14.0:
				long = end - s
			var lift := k.between(-0.08, 0.06)
			var a := Vector3(s + 0.12, Y0 - 0.4 + lift, at) if along_x else Vector3(at, Y0 - 0.4 + lift, s + 0.12)
			var b := Vector3(s + long - 0.12, Y0 - 0.4 + lift, at) if along_x else Vector3(at, Y0 - 0.4 + lift, s + long - 0.12)
			k.bar(role, a, b, U, wide * 0.5 - 0.13, 0.4, {"top": true, "segs": maxi(2, roundi(long / 10.0)), "strips": 4, "edge": 0.16})
			s += long


func _floor() -> void:
	for d: Array in [[W0, -76.5, N0, -40.5], [W0, -76.5, 30.5, F0], [-76.5, E0, N0, F0]]:
		k.plain("dark", Vector3(d[0], 59.2, d[2]), Vector3(d[1], 59.2, d[2]), Vector3(d[1], 59.2, d[3]), Vector3(d[0], 59.2, d[3]), U)
	_boards(W0, -76.5, N0, -40.5, false)
	_boards(W0, -76.5, 30.5, F0, false)
	_boards(-76.5, -51.5, N0, F0, false)
	_boards(-51.5, 66.5, -8.5, 15.5, true)
	_boards(-48.5, 41.5, N0, -11.5, false)
	_boards(44.5, E0, N0, -11.5, true)
	_boards(-48.5, 27.5, 18.5, F0, false)
	_boards(30.5, E0, 18.5, F0, false)
	_boards(69.5, E0, -8.5, 18.5, false)
	for t: String in DOORS:                                        # the thresholds, trodden hollow
		var q: Array = DOORS[t]
		var zc := float(int(q[2]) + int(q[3])) 
		k.bar("floor", Vector3(float(q[0]) - 0.4, Y0 + 0.05, zc), Vector3(float(q[1]) + 0.4, Y0 + 0.05, zc), U, 1.5, 0.4, {"segs": 3, "gain": 1.12})


## A length of wall: `o` a point of its face at height 0, `u` along it, `n` into the room; from height `v0` to `v1`. `holes` are left open (u, v).
## `style`: the lime's role, whether boards go up to the hip (`dado`, their role) and how far apart the posts stand.
func _wall(o: Vector3, u: Vector3, n: Vector3, u0: float, u1: float, holes: Array[Rect2], style: Dictionary, v1 := TOP) -> void:
	var lime := String(style.get("lime", "lime"))
	var dado := String(style.get("dado", ""))
	var high := Y0 + float(style.get("high", 14.0))
	_behind(o, u, n, u0, u1, v1 if style.has("boards") else (high if dado != "" else Y0), holes)
	if String(style.get("boards", "")) != "":                      # a wall of upright boards, nothing else
		var x := u0
		while x < u1 - 0.1:
			var w := k.between(5.0, 7.6)
			if u1 - x - w < 3.0:
				w = u1 - x
			for h: Rect2 in holes:                                  # a board is cut at an opening's edge, never left out over it
				for edge: float in [h.position.x, h.end.x]:
					if edge > x + 0.05 and edge < x + w:
						w = edge - x
			for run: Vector2 in _runs(x, x + w, Y0, v1, holes):
				k.block(String(style["boards"]), o, u, U, n, x + 0.08, run.x, x + w - 0.08, run.y, k.between(0.2, 0.42), 0.22, k.rnd(), k.between(0.84, 1.06))
			x += w
		return
	var us: Array[float] = [u0, u1]
	var vs: Array[float] = [Y0, high, high + 6.0, 82.0, 88.0, 95.0, v1]
	var step := u0 + 7.0
	while step < u1 - 3.0:
		us.append(step)
		step += 7.0
	for h: Rect2 in holes:
		us.append_array([clampf(h.position.x, u0, u1), clampf(h.end.x, u0, u1)])
		vs.append_array([clampf(h.position.y, Y0, v1), clampf(h.end.y, Y0, v1)])
	if v1 > TOP + 1.0:
		vs.append(TOP)
	us.sort()
	vs.sort()
	var face := func(a: float, b: float) -> Color:
		var t := _soft(a * 0.11 + o.x * 1.7 + o.z, b * 0.13) * 0.20 + _soft(a * 0.5, b * 0.5 + 40.0) * 0.07
		var c := k.col(lime, 0.0, 0.88 + t)
		var warm := smoothstep(0.1, 0.8, _soft(a * 0.07 + o.z, b * 0.09 + 11.0))
		return Color(c.r, c.g * lerpf(1.0, 0.94, warm), c.b * lerpf(1.0, 0.84, warm), c.a)
	for i in range(1, us.size()):
		if us[i] - us[i - 1] < 0.05:
			continue
		for j in range(1, vs.size()):
			if vs[j] - vs[j - 1] < 0.05 or (dado != "" and vs[j] <= high + 0.01):
				continue
			var mid := Vector2((us[i] + us[i - 1]) * 0.5, (vs[j] + vs[j - 1]) * 0.5)
			if holes.any(func(r: Rect2) -> bool: return r.has_point(mid)):
				continue
			k.quad(o + n * 0.1 + u * us[i - 1] + U * vs[j - 1], o + n * 0.1 + u * us[i] + U * vs[j - 1], o + n * 0.1 + u * us[i] + U * vs[j], o + n * 0.1 + u * us[i - 1] + U * vs[j], n,
				face.call(us[i - 1], vs[j - 1]), face.call(us[i], vs[j - 1]), face.call(us[i], vs[j]), face.call(us[i - 1], vs[j]), FineCraft.STONE)
	var foot := holes.filter(func(r: Rect2) -> bool: return r.position.y <= Y0 + 1.0)
	var lights := holes.filter(func(r: Rect2) -> bool: return r.position.y > Y0 + 1.0 and r.position.y < high + 0.8)
	for run2: Vector2 in _spans(u0, u1, foot):
		if dado != "":
			var cuts: Array[float] = [run2.x, run2.y]              # the panels go lower under a window, its casings come down between
			for w: Rect2 in lights:
				for edge: float in [w.position.x - 0.6, w.end.x + 0.6]:
					if edge > run2.x + 0.3 and edge < run2.y - 0.3:
						cuts.append(edge)
			cuts.sort()
			for i2 in range(1, cuts.size()):
				var mid2 := (cuts[i2] + cuts[i2 - 1]) * 0.5
				var top := high
				for w: Rect2 in lights:
					if mid2 > w.position.x and mid2 < w.end.x:
						top = w.position.y - 1.4
				_panels(dado, o, u, n, cuts[i2 - 1], cuts[i2], top, float(style.get("panel", 5.6)))
				if top == high:
					k.bar(dado, o + u * cuts[i2 - 1] + U * (high + 0.4) + n * 0.6, o + u * cuts[i2] + U * (high + 0.4) + n * 0.6, U, 0.95, 0.5, {"segs": 3})
		else:
			k.bar("beam", o + u * run2.x + U * (Y0 + 1.2) + n * 0.4, o + u * run2.y + U * (Y0 + 1.2) + n * 0.4, n, 1.2, 0.8, {"segs": 4, "wob": 0.1, "no_ends": true})
	for run3: Vector2 in _spans(u0, u1, holes.filter(func(r: Rect2) -> bool: return r.end.y > 96.0)):
		k.bar("beam", o + u * run3.x + U * 98.4 + n * 0.4, o + u * run3.y + U * 98.4 + n * 0.4, n, 1.5, 1.0, {"segs": 4, "wob": 0.12, "no_ends": true})
	for pu: float in style.get("posts", []):
		if pu < u0 + 1.0 or pu > u1 - 1.0 or holes.any(func(r: Rect2) -> bool: return pu > r.position.x - 1.5 and pu < r.end.x + 1.5):
			continue
		k.bar("beam", o + u * pu + U * (high if dado != "" else Y0) + n * 0.4, o + u * pu + U * v1 + n * 0.4, n, 1.6, 1.0, {"segs": 4, "wob": 0.16, "no_ends": true})


## Panels from `a` to `b` along a wall, up to `top`: narrow boards, or framed ones where they are wide.
func _panels(dado: String, o: Vector3, u: Vector3, n: Vector3, a: float, b: float, top: float, wide: float) -> void:
	var x := a
	while x < b - 0.1:
		var w := wide * k.between(0.95, 1.05)
		if b - x - w < 3.0:
			w = b - x
		if wide > 8.0 and w > 5.0:
			k.block(dado, o, u, U, n, x, Y0, x + w, top, 0.5, 0.1, 0.2, 0.86)
			k.block(dado, o + n * 0.5, u, U, n, x + 1.8, Y0 + 2.8, x + w - 1.8, top - 1.8, 0.4, 0.5, k.rnd(), 1.08)
		else:
			k.block(dado, o, u, U, n, x + 0.06, Y0, x + w - 0.06, top, 0.35, 0.18, k.rnd(), k.between(0.88, 1.08))
		x += w


## The dark behind the joints of boards and panels, up to `v1`: without it one looks through them into the next room.
func _behind(o: Vector3, u: Vector3, n: Vector3, u0: float, u1: float, v1: float, holes: Array[Rect2]) -> void:
	if v1 < Y0 + 0.5:
		return
	var at: Array[float] = [u0, u1]
	for h: Rect2 in holes:
		at.append_array([clampf(h.position.x, u0, u1), clampf(h.end.x, u0, u1)])
	at.sort()
	for i in range(1, at.size()):
		if at[i] - at[i - 1] < 0.05:
			continue
		var low := Y0
		var here: Array[Rect2] = holes.filter(func(h: Rect2) -> bool: return h.position.x < at[i] - 0.02 and h.end.x > at[i - 1] + 0.02)
		here.sort_custom(func(p: Rect2, q: Rect2) -> bool: return p.position.y < q.position.y)
		for h: Rect2 in here + [Rect2(0.0, v1, 1.0, 1.0)]:
			var top := minf(h.position.y, v1)
			if top > low + 0.05:
				k.plain("dark", o + n * 0.06 + u * at[i - 1] + U * low, o + n * 0.06 + u * at[i] + U * low, o + n * 0.06 + u * at[i] + U * top, o + n * 0.06 + u * at[i - 1] + U * top, n)
			low = maxf(low, h.end.y)


## The stretches of [a, b] that no hole takes.
static func _spans(a: float, b: float, holes: Array) -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2(a, b)]
	for h: Rect2 in holes:
		var next: Array[Vector2] = []
		for s: Vector2 in out:
			if h.end.x <= s.x or h.position.x >= s.y:
				next.append(s)
				continue
			if h.position.x > s.x:
				next.append(Vector2(s.x, h.position.x))
			if h.end.x < s.y:
				next.append(Vector2(h.end.x, s.y))
		out = next
	return out


static func _runs(a: float, b: float, v0: float, v1: float, holes: Array[Rect2]) -> Array[Vector2]:
	for h: Rect2 in holes:
		if h.position.x < b - 0.4 and h.end.x > a + 0.4:
			var out: Array[Vector2] = []
			if h.position.y > v0 + 0.5:
				out.append(Vector2(v0, h.position.y))
			if h.end.y < v1 - 0.5:
				out.append(Vector2(h.end.y, v1))
			return out
	return [Vector2(v0, v1)]


static func _win(at: float) -> Rect2:
	return Rect2(at - 7.5, SILL, 15.0, HEAD - SILL)


func _style(room: String) -> Dictionary:
	match room:
		"drovers": return {"boards": "board"}
		"marta": return {"lime": "cabin", "dado": "bar", "high": 16.0}
		"merchant": return {"lime": "rose", "dado": "walnut", "high": 19.0, "panel": 12.5}
		"guest": return {"lime": "lime", "posts": [33.0, 46.0, 76.0, 90.0, 20.0, 40.0, 72.0]}
	return {"lime": "lime", "dado": "board", "high": 13.0, "posts": [-66.0, -48.0, -30.0, -8.0, 16.0, 32.0, 60.0, 72.0]}


func _outer_walls() -> void:
	var none: Array[Rect2] = []
	var land := _style("landing")
	land["posts"] = [-66.0, -44.0, -6.0, 18.0, 44.0, 66.0, -90.0, -54.0, -80.0]
	_wall(Vector3(W0, 0, 0), Z, X, N0, F0, [_win(-20.0)], land)
	_wall(Vector3(0, 0, F0), X, -Z, W0, -51.5, [_win(-70.0)], land)
	_wall(Vector3(0, 0, N0), X, Z, W0, -51.5, [_win(-60.0)], land)
	_wall(Vector3(0, 0, N0), X, Z, -48.5, 41.5, [_win(33.0), Rect2(-18.0, Y0, 36.0, 60.0)], _style("drovers"))
	_wall(Vector3(0, 0, N0), X, Z, 44.5, E0, [_win(72.0)], _style("marta"))
	_wall(Vector3(E0, 0, 0), Z, -X, N0, -11.5, [_win(-20.0)], _style("marta"))
	_wall(Vector3(E0, 0, 0), Z, -X, -8.5, F0, none, _style("guest"))
	_wall(Vector3(0, 0, F0), X, -Z, -48.5, 27.5, [_win(-26.0), _win(18.0)], _style("merchant"))
	_wall(Vector3(0, 0, F0), X, -Z, 30.5, E0, [_win(62.0)], _style("guest"))
	for q: Array in PANES:                                         # casings, a sill deep enough for a cup
		var at: Vector3 = q[1]
		var n: Vector3 = q[2]
		var u := X if absf(n.z) > 0.5 else Z
		var o := at - U * at.y
		for s: float in [-1.0, 1.0]:
			k.bar("beam", o + u * s * 8.1 + U * (SILL - 1.0) + n * 0.4, o + u * s * 8.1 + U * (HEAD + 1.2) + n * 0.4, n, 0.9, 0.9, {"no_ends": true})
		k.bar("beam", o - u * 9.4 + U * (HEAD + 1.0) + n * 0.5, o + u * 9.4 + U * (HEAD + 1.0) + n * 0.5, n, 1.1, 1.0)
		k.bar("board", o - u * 9.6 + U * (SILL - 0.8) + n * 0.9, o + u * 9.6 + U * (SILL - 0.8) + n * 0.9, U, 1.8, 0.7)
	# the chimney goes up through the drovers' room and warms it
	k.masonry("stone", Vector3(0, 0, -61.5), X, U, Z, -18.5, Y0, 17.5, TOP, 5.4, 0.9)
	k.masonry("stone", Vector3(-18.5, 0, 0), Z, U, -X, N0, Y0, -61.5, TOP, 5.4, 0.8)
	k.masonry("stone", Vector3(17.5, 0, 0), Z, U, X, N0, Y0, -61.5, TOP, 5.4, 0.8)


func _partitions() -> void:
	var none: Array[Rect2] = []
	var land := _style("landing")
	_wall(Vector3(-51.5, 0, 0), Z, -X, N0, F0, [Rect2(-8.5, Y0, 24.0, 39.0)], land)
	_gable()
	var hall := {"lime": "lime", "dado": "board", "high": 13.0, "posts": [-46.0, -20.0, 24.0, 44.5]}
	var way := {"n": [] as Array[Rect2], "s": [] as Array[Rect2]}
	for d: String in DOORS:
		var q: Array = DOORS[d]
		(way["n" if int(q[3]) < 0 else "s"] as Array[Rect2]).append(Rect2(float(q[0]) - 0.5, Y0, 16.0, float(DOOR_H)))
	_wall(Vector3(0, 0, -8.5), X, Z, -48.5, 66.5, way["n"], hall)
	_wall(Vector3(0, 0, 15.5), X, -Z, -48.5, 66.5, way["s"], hall)
	_wall(Vector3(66.5, 0, 0), Z, -X, -8.5, 15.5, none, hall)
	_wall(Vector3(0, 0, -11.5), X, -Z, -48.5, 41.5, way["n"], _style("drovers"))
	_wall(Vector3(-48.5, 0, 0), Z, X, N0, -11.5, none, _style("drovers"))
	_wall(Vector3(41.5, 0, 0), Z, -X, N0, -11.5, none, _style("drovers"))
	_wall(Vector3(0, 0, -11.5), X, -Z, 44.5, E0, way["n"], _style("marta"))
	_wall(Vector3(44.5, 0, 0), Z, X, N0, -11.5, none, _style("marta"))
	_wall(Vector3(0, 0, 18.5), X, Z, -48.5, 27.5, way["s"], _style("merchant"))
	_wall(Vector3(-48.5, 0, 0), Z, X, 18.5, F0, none, _style("merchant"))
	_wall(Vector3(27.5, 0, 0), Z, -X, 18.5, F0, none, _style("merchant"))
	_wall(Vector3(0, 0, 18.5), X, Z, 30.5, 69.5, way["s"], _style("guest"))
	_wall(Vector3(30.5, 0, 0), Z, X, 18.5, F0, none, _style("guest"))
	_wall(Vector3(69.5, 0, 0), Z, X, -8.5, 18.5, none, _style("guest"))
	_wall(Vector3(0, 0, -8.5), X, Z, 69.5, E0, none, _style("guest"))
	k.bar("beam", Vector3(69.0, Y0, 19.4), Vector3(69.0, TOP, 19.4), Z, 1.7, 1.3, {"segs": 4, "wob": 0.12, "no_ends": true})
	for z: float in [-8.9, 15.9]:                                 # the passage's mouth
		k.bar("beam", Vector3(-50.0, Y0, z), Vector3(-50.0, 99.0, z), -X, 1.2, 2.2, {"segs": 3, "wob": 0.1, "no_ends": true})
	k.bar("beam", Vector3(-50.0, 98.6, -10.0), Vector3(-50.0, 98.6, 17.0), -X, 1.6, 2.4, {"segs": 2, "no_ends": true})


## The landing's inner wall over the ceiling's height, up to the thatch.
func _gable() -> void:
	var z := N0
	while z < F0 - 0.1:
		var z1 := minf(z + 7.1, F0)
		var a := _roof(z)
		var b := _roof(z1)
		var c := k.col("lime", 0.0, 0.8 + 0.1 * _soft(z * 0.1, 3.0))
		k.quad(Vector3(-51.6, TOP, z), Vector3(-51.6, TOP, z1), Vector3(-51.6, b, z1), Vector3(-51.6, a, z), -X, c, c, c, c, FineCraft.STONE)
		z = z1
	k.bar("beam", Vector3(-51.9, 101.0, N0), Vector3(-51.9, 101.0, F0), -X, 2.0, 1.2, {"segs": 6, "wob": 0.2, "no_ends": true})
	var w := N0
	while w < F0 - 0.1:                                           # the house's own end wall across from it
		var w1 := minf(w + 7.1, F0)
		var c2 := k.col("lime", 0.0, 0.76 + 0.1 * _soft(w * 0.1, 9.0))
		k.quad(Vector3(W0 + 0.3, TOP - 0.4, w), Vector3(W0 + 0.3, TOP - 0.4, w1), Vector3(W0 + 0.3, _roof(w1), w1), Vector3(W0 + 0.3, _roof(w), w), X, c2, c2, c2, c2, FineCraft.STONE)
		w = w1
	k.bar("beam", Vector3(W0 + 0.6, 101.0, N0), Vector3(W0 + 0.6, 101.0, F0), X, 2.0, 1.2, {"segs": 6, "wob": 0.2, "no_ends": true})
	for q: Array in [[N0, 1.0], [F0, -1.0]]:                      # and the low walls under the eaves
		var ez := float(q[0]) + 0.3 * float(q[1])
		var c3 := k.col("lime", 0.0, 0.74)
		k.quad(Vector3(W0, TOP - 0.4, ez), Vector3(-51.5, TOP - 0.4, ez), Vector3(-51.5, _roof(ez) + 0.6, ez), Vector3(W0, _roof(ez) + 0.6, ez), Z * float(q[1]), c3, c3, c3, c3, FineCraft.STONE)
		k.bar("beam", Vector3(W0, 101.0, ez + 0.4 * float(q[1])), Vector3(-51.5, 101.0, ez + 0.4 * float(q[1])), Z * float(q[1]), 2.0, 1.2, {"segs": 3, "wob": 0.2, "no_ends": true})
	for zz: float in [-26.0, 2.5, 31.0]:
		k.bar("beam", Vector3(W0 + 0.6, 102.0, zz), Vector3(W0 + 0.6, _roof(zz), zz), X, 1.6, 1.0, {"segs": 4, "wob": 0.2, "no_ends": true})
		k.bar("beam", Vector3(-51.9, 102.0, zz), Vector3(-51.9, _roof(zz), zz), -X, 1.6, 1.0, {"segs": 4, "wob": 0.2, "no_ends": true})


## The thatch's underside over the landing.
static func _roof(z: float) -> float:
	return 99.5 + (80.5 - absf(z - 2.5)) * 0.8


func _ceilings() -> void:
	for r: Array in [[-51.5, 66.5, -8.5, 15.5], [-48.5, 41.5, N0, -11.5], [44.5, E0, N0, -11.5], [-48.5, 27.5, 18.5, F0], [30.5, E0, 18.5, F0], [69.5, E0, -8.5, 18.5]]:
		var over := TOP + 0.08                                    # just over the boards' faces, and a little into the walls
		k.plain("dark", Vector3(float(r[0]) - 0.4, over, float(r[2]) - 0.4), Vector3(float(r[1]) + 0.4, over, float(r[2]) - 0.4), Vector3(float(r[1]) + 0.4, over, float(r[3]) + 0.4), Vector3(float(r[0]) - 0.4, over, float(r[3]) + 0.4), -U)
		var z := float(r[2])
		while z < float(r[3]) - 0.1:
			var wide := k.between(5.6, 7.4)
			if float(r[3]) - z - wide < 3.0:
				wide = float(r[3]) - z
			k.bar("ceil", Vector3(float(r[0]) + 0.05, TOP + 0.35, z + wide * 0.5), Vector3(float(r[1]) - 0.05, TOP + 0.35, z + wide * 0.5), -U, wide * 0.5 - 0.1, 0.4, {"top": true, "segs": 4, "strips": 3, "edge": 0.18})
			z += wide
		var bx := float(r[0]) + 11.0
		while bx < float(r[1]) - 6.0:                              # the ties that carry it
			k.bar("beam", Vector3(bx, 98.6, float(r[2])), Vector3(bx, 98.6, float(r[3])), -U, 1.6, 1.8, {"segs": 6, "wob": 0.16, "edge": 0.45, "no_ends": true})
			bx += 21.5
	# the landing has none: battens and bundles of reed, rafters, a collar and a purlin to hang a lamp from
	for side: float in [-1.0, 1.0]:
		var at := 0.0
		while at < 71.0:
			var z0 := 2.5 + side * at
			var z1 := 2.5 + side * minf(at + 5.2, 71.0)
			var up := (Vector3(0, -1.0, side * -0.8)).normalized()
			k.bar("thatch", Vector3(W0, _roof((z0 + z1) * 0.5) + 0.2, (z0 + z1) * 0.5), Vector3(-51.5, _roof((z0 + z1) * 0.5) + 0.2, (z0 + z1) * 0.5), up, 3.4, 0.5, {"top": true, "segs": 5, "strips": 6, "edge": 0.3})
			at += 5.2
		for x: float in [-89.0, -76.0, -63.0]:
			k.bar("beam", Vector3(x, _roof(2.5 + side * 70.0) - 1.2, 2.5 + side * 70.0), Vector3(x, _roof(2.5) - 1.6, 2.5), Vector3(0, -1.0, side * -0.8).normalized(), 1.5, 1.6, {"segs": 7, "wob": 0.25, "no_ends": true})
	for x2: float in [-76.0]:
		k.bar("beam", Vector3(x2, 104.0, N0), Vector3(x2, 104.0, F0), -U, 2.0, 2.4, {"segs": 7, "wob": 0.25, "no_ends": true})
	k.bar("beam", Vector3(W0, 107.6, -20.0), Vector3(-51.5, 107.6, -20.0), -U, 1.6, 1.4, {"segs": 3, "wob": 0.2, "no_ends": true})


## Frames, and leaves of ledged boards standing open.
func _doors() -> void:
	for d: String in DOORS:
		var q: Array = DOORS[d]
		var into := float(int(q[3]))
		var zc := float(int(q[2])) + into
		for x: float in [float(q[0]) - 1.2, float(q[1]) + 1.2]:
			k.bar("beam", Vector3(x, Y0, zc), Vector3(x, Y0 + DOOR_H + 0.4, zc), X, 2.3, 0.9, {"segs": 3, "no_ends": true})
		k.bar("beam", Vector3(float(q[0]) - 3.0, Y0 + DOOR_H + 1.0, zc), Vector3(float(q[1]) + 3.0, Y0 + DOOR_H + 1.0, zc), U, 2.4, 1.3)
		var x0 := float(int(q[1]) + 1 if int(q[4]) > 0 else int(q[0]) - 16) - 0.4
		var zl := zc + into * 2.9
		for b in 4:
			k.bar("bar", Vector3(x0 + 2.0 + 4.0 * float(b), Y0 + 1.0, zl), Vector3(x0 + 2.0 + 4.0 * float(b), Y0 + DOOR_H - 1.0, zl), Z * into, 1.92, 0.55, {"segs": 3, "strips": 3, "edge": 0.22})
		for side: float in [-1.0, 1.0]:                            # no day between its boards
			k.plain("dark", Vector3(x0 + 0.3, Y0 + 1.2, zl + side * 0.1), Vector3(x0 + 15.7, Y0 + 1.2, zl + side * 0.1), Vector3(x0 + 15.7, Y0 + DOOR_H - 1.2, zl + side * 0.1), Vector3(x0 + 0.3, Y0 + DOOR_H - 1.2, zl + side * 0.1), Z * side)
		for y: float in [67.0, 87.0]:
			k.bar("wrought", Vector3(x0 + 0.6, y, zl + into * 0.7), Vector3(x0 + 14.0, y, zl + into * 0.7), Z * into, 0.65, 0.18)  # theme-lint: ok (a stuff to draw in)
		var ring := x0 + (13.4 if int(q[4]) > 0 else 2.4)
		k.hoop("wrought", Vector3(ring, 77.0, zl + into * 1.1), Z, 1.0, 0.2, 9)  # theme-lint: ok (a stuff to draw in)


## No light goes through the floor: the taproom's lamps end under it, the rooms' over it. The stair's well stays open.
func _dark_between() -> void:
	for d: Array in [[-76.5, E0, N0, F0], [W0, -76.5, N0, -40.5], [W0, -76.5, 30.5, F0]]:
		k.shade(Vector3(d[0], 58.4, d[2]), Vector3(d[1], 58.4, d[2]), Vector3(d[1], 58.4, d[3]), Vector3(d[0], 58.4, d[3]))


# ------------------------------------------------------------------ things that come again

## A stuffed or grown shape: a ball drawn out to `r`, squarer the smaller `e` is.
func _lump(role: String, c: Vector3, r: Vector3, e := 0.7, yaw := 0.0, gain := 1.0, rows := 6, cols := 12) -> void:
	var turn := Basis(U, yaw)
	var t := k.rnd()
	var kind := float(k.kinds.get(role, 3.0))
	var at := func(i: int, j: int) -> Vector3:
		var la := lerpf(-PI * 0.5, PI * 0.5, float(i) / float(rows))
		var lo := TAU * float(j) / float(cols)
		var q := Vector3(signf(cos(lo)) * pow(absf(cos(lo)), e) * pow(cos(la), e), signf(sin(la)) * pow(absf(sin(la)), 0.9), signf(sin(lo)) * pow(absf(sin(lo)), e) * pow(cos(la), e))
		return c + turn * (q * r)
	for i in rows:
		for j in cols:
			var a: Vector3 = at.call(i, j)
			var b: Vector3 = at.call(i, j + 1)
			var d: Vector3 = at.call(i + 1, j)
			var f: Vector3 = at.call(i + 1, j + 1)
			var n := (f - a).cross(d - b)
			if n.length() < 0.0001:
				continue
			n = n.normalized()
			if n.dot((a + f) * 0.5 - c) < 0.0:
				n = -n
			var q2 := k.col(role, t, gain * (0.78 + 0.26 * maxf(n.y, 0.0)))
			k.quad(a, b, f, d, n, q2, q2, q2, q2, kind)


## Cloth that lies: a sheet of `nu` by `nv` folds from `o`, along `u` and `v`, `rise` over it, its long edges hanging down by `drop`.
func _spread(role: String, o: Vector3, u: Vector3, v: Vector3, long: float, wide: float, drop: float, seed_k: float, gain := 1.0, stripe := "") -> void:
	var nu := maxi(4, roundi(long / 2.2))
	var sag := func(a: float, b: float) -> Vector3:              # a along 0..1, b across -1..1; past 0.8 it falls over the edge
		var over := smoothstep(0.78, 1.0, absf(b))
		var y := 0.35 * sin(a * long * 0.45 + seed_k + b * 2.0) + 0.3 * _soft(a * 5.0 + seed_k, b * 3.0) - over * drop
		return o + u * a * long + v * (wide * 0.5 + signf(b) * minf(absf(b) / 0.8, 1.0) * (wide * 0.5 + 0.35)) + U * y + v * signf(b) * over * 0.25 * sin(a * long * 0.9 + seed_k)
	var bs: Array[float] = [-1.0, -0.8, -0.4, 0.0, 0.4, 0.8, 1.0]
	for i in nu:
		var a0 := float(i) / float(nu)
		var a1 := float(i + 1) / float(nu)
		var r := stripe if stripe != "" and posmod(i, 5) == 1 else role
		for j in 6:
			var p0: Vector3 = sag.call(a0, bs[j])
			var p1: Vector3 = sag.call(a1, bs[j])
			var p2: Vector3 = sag.call(a1, bs[j + 1])
			var p3: Vector3 = sag.call(a0, bs[j + 1])
			var n := (p2 - p0).cross(p3 - p1).normalized()
			var out := U if j > 0 and j < 5 else v * signf(bs[j] + bs[j + 1])
			if n.dot(out) < 0.0:
				n = -n
			var q := k.col(r, 0.2, gain * (0.80 + 0.22 * absf(n.dot((U + u * 0.5).normalized()))))
			k.quad(p0, p1, p2, p3, n, q, q, q, q, FineCraft.CLOTH)


## A bed of boards: `o` its head's corner on the floor, `u` from head to foot, `v` across.
func _bed(o: Vector3, u: Vector3, v: Vector3, long: float, wide: float, high: float, wood: String, cover: String, stripe: String, head := 6.0, made := true) -> void:
	var c := o + v * wide * 0.5
	for s: float in [0.0, 1.0]:
		var side := o + v * lerpf(0.6, wide - 0.6, s)
		k.bar(wood, side + U * (high - 3.2), side + u * long + U * (high - 3.2), U, 0.6, 1.5, {"segs": 3})
		for e: float in [0.8, long - 0.8]:
			k.bar(wood, side + u * e, side + u * e + U * (high + (head if e < 1.0 else 1.6)), v, 0.85, 0.85, {"segs": 2})
	if head > 0.0:
		k.block(wood, o + u * 0.4, v, U, u, 0.4, high - 4.0, wide - 0.4, high + head - 0.6, 0.5, 0.3, k.rnd())
		k.bar(wood, o + u * 0.8 + U * (high + head), o + u * 0.8 + v * wide + U * (high + head), U, 0.9, 0.6)
	k.block(wood, o + u * long, v, U, u, 0.4, 1.4, wide - 0.4, high - 0.6, 0.3, 0.3, k.rnd(), 0.9)
	_lump("ticking", c + u * long * 0.5 + U * (high - 1.3), Vector3(long * 0.5 - 0.7, 1.9, wide * 0.5 - 0.6) if absf(u.x) > 0.5 else Vector3(wide * 0.5 - 0.6, 1.9, long * 0.5 - 0.7), 0.25, 0.0, 0.95, 5, 20)
	var rest := U * (high + 0.75)
	_lump("linen", c + u * 5.0 + rest + U * 0.6, (Vector3(2.7, 1.2, wide * 0.34) if absf(u.x) > 0.5 else Vector3(wide * 0.34, 1.2, 2.7)), 0.55, k.between(-0.08, 0.08), 1.02)
	if made:
		_spread(cover, o + u * 10.5 + rest + U * 0.65, u, v, long - 11.4, wide, high * 0.42, k.rnd() * 9.0, 1.0, stripe)
		_spread("linen", o + u * 8.6 + rest + U * 0.9, u, v, 3.4, wide, high * 0.3, k.rnd() * 9.0)
	else:                                                        # thrown back as he left it
		_spread(cover, o + u * (long * 0.52) + rest + U * 0.65, u, v, long * 0.44, wide, high * 0.5, k.rnd() * 9.0, 0.95, stripe)
		_lump(cover, c + u * (long * 0.5) + rest + U * 0.7, (Vector3(2.4, 1.6, wide * 0.42) if absf(u.x) > 0.5 else Vector3(wide * 0.42, 1.6, 2.4)), 0.7, 0.16, 0.9)


## A chest: planks, a lid a little round, bands and a lock. `n` is its front.
func _chest(c: Vector3, u: Vector3, n: Vector3, hu: float, hn: float, high: float, wood: String, metal := "wrought", lid := true) -> void:  # theme-lint: ok (a stuff to draw in)
	for s: Array in [[c + n * hn, u, n, hu], [c - n * hn, u, -n, hu], [c + u * hu, n, u, hn], [c - u * hu, n, -u, hn]]:
		for b in 2:
			k.block(wood, (s[0] as Vector3) - (s[2] as Vector3) * 0.3, s[1], U, s[2], -float(s[3]), 0.6 + float(b) * (high - 1.6) * 0.5, float(s[3]), 0.5 + float(b + 1) * (high - 1.6) * 0.5, 0.35, 0.2, k.rnd())
	if lid:
		for t in 4:
			var a := lerpf(-1.0, 1.0, (float(t) + 0.5) / 4.0)
			var tilt := (U + n * a * 0.45).normalized()
			k.bar(wood, c + n * a * hn + U * (high - 0.2 - a * a * 1.0) - u * (hu + 0.4), c + n * a * hn + U * (high - 0.2 - a * a * 1.0) + u * (hu + 0.4), tilt, hn * 0.27, 0.5, {"strips": 3})
		k.block(metal, c + n * (hn + 0.1), u, U, n, -0.9, high - 4.0, 0.9, high - 1.4, 0.3, 0.2, 0.4, 1.1)
	for x: float in [-hu * 0.62, hu * 0.62]:
		k.bar(metal, c + u * x + n * (hn + 0.12) + U * 0.8, c + u * x + n * (hn + 0.12) + U * (high - (0.9 if lid else 1.4)), n, 0.55, 0.14)
		if lid:
			_strap(metal, c + u * x, n, hn, high, -1.0)
	if lid:
		_strap(metal, c, n, hn, high, 0.35)                      # the hasp, from the lid down into the lock
		k.bar(metal, c + n * (hn + 0.62) + U * (high - 0.6), c + n * (hn + 0.62) + U * (high - 2.6), n, 0.4, 0.14)


## An iron over a chest's round lid, from its front edge back to `last` (1 the front, -1 the back), bent as the lid is.
func _strap(metal: String, c: Vector3, n: Vector3, hn: float, high: float, last: float) -> void:
	var on := func(a: float) -> Vector3: return c + n * a * (hn + 0.45) + U * (high + 0.42 - a * a)
	var front: Vector3 = on.call(1.0)
	k.bar(metal, front - U * 1.5 + n * 0.12, front + U * 0.1 + n * 0.12, n, 0.55, 0.14)
	var steps := maxi(2, roundi((1.0 - last) * 4.0))
	for i in steps:
		var a: Vector3 = on.call(lerpf(1.0, last, float(i) / float(steps)))
		var b: Vector3 = on.call(lerpf(1.0, last, float(i + 1) / float(steps)))
		k.bar(metal, a, b, U, 0.55, 0.14)


## A table on four legs, its top's upper face at `top`.
func _desk(c: Vector3, u: Vector3, v: Vector3, hu: float, hv: float, top: float, wood: String) -> void:
	for i in 3:
		k.bar(wood, c + v * hv * 0.667 * float(i - 1) + U * (top - 0.55) - u * hu, c + v * hv * 0.667 * float(i - 1) + U * (top - 0.55) + u * hu, U, hv * 0.33, 0.55, {"segs": 4, "strips": 4, "edge": 0.3})
	for s: float in [-1.0, 1.0]:
		k.bar(wood, c + v * s * (hv - 1.4) + U * (top - 2.2) - u * (hu - 1.4), c + v * s * (hv - 1.4) + U * (top - 2.2) + u * (hu - 1.4), U, 0.4, 1.0)
		for e: float in [-1.0, 1.0]:
			k.turned(wood, c + v * s * (hv - 1.4) + u * e * (hu - 1.4), U, [Vector2(0.7, 0.0), Vector2(0.95, 0.8), Vector2(0.6, 1.8), Vector2(0.95, (top) * 0.45), Vector2(0.6, top * 0.7), Vector2(0.95, top - 3.0), Vector2(0.95, top - 1.1)], 8, 0.05)


func _chair(c: Vector3, back: Vector3, seat: float, wood: String, cushion := "") -> void:
	var v := Vector3(back.z, 0.0, -back.x)
	for s: float in [-1.0, 1.0]:
		k.bar(wood, c + v * s * 2.9 + back * 3.0, c + v * s * 2.9 + back * 3.6 + U * (seat + 9.6), back, 0.55, 0.6, {"segs": 2})
		k.bar(wood, c + v * s * 2.9 - back * 2.9, c + v * s * 2.9 - back * 2.9 + U * (seat - 0.6), back, 0.55, 0.55)
		k.bar(wood, c + v * s * 2.9 - back * 2.9 + U * 2.4, c + v * s * 2.9 + back * 3.0 + U * 2.4, U, 0.35, 0.45)
	k.bar(wood, c - back * 3.6 + U * seat, c + back * 3.4 + U * seat, U, 3.6, 0.5, {"strips": 4})
	for y: float in [seat + 4.0, seat + 7.0, seat + 9.2]:
		k.bar(wood, c - v * 2.9 + back * (3.0 + y * 0.03) + U * y, c + v * 2.9 + back * (3.0 + y * 0.03) + U * y, back, 0.9, 0.35)
	if cushion != "":
		_lump(cushion, c + U * (seat + 1.1), Vector3(3.0, 0.9, 3.0), 0.4)


func _stool(c: Vector3, high: float) -> void:
	k.turned("table", c + U * (high - 1.0), U, [Vector2(0.0, 0.0), Vector2(2.6, 0.0), Vector2(2.8, 0.5), Vector2(2.6, 1.0), Vector2(0.0, 1.0)], 11, 0.08)
	for i in 3:
		var a := TAU * (float(i) + 0.2) / 3.0
		var d := Vector3(cos(a), 0, sin(a))
		k.rod("board", [c + d * 2.5, c + d * 1.4 + U * (high - 0.9)], 0.42, 6)


func _boots(c: Vector3, way: Vector3, role: String, muddy := true) -> void:
	var v := Vector3(way.z, 0.0, -way.x)
	for s: float in [-1.0, 1.0]:
		var at := c + v * s * 1.15 + way * (0.5 if s > 0.0 else 0.0)
		k.turned(role, at + U * 0.3, U, [Vector2(0.8, 0.0), Vector2(0.85, 1.4), Vector2(0.75, 2.6), Vector2(0.98, 5.2), Vector2(0.8, 5.2), Vector2(0.0, 4.0)], 8, 0.08)
		_lump(role, at + way * 1.4 + U * 0.75, Vector3(0.85, 0.7, 1.7) if absf(way.z) > 0.5 else Vector3(1.7, 0.7, 0.85), 0.8, 0.0, 0.9, 4, 8)
		if muddy:
			k.block("brown", at + way * 0.7, v, way, U, -1.1, -1.8, 1.1, 2.7, 0.25, 0.1, 0.4, 0.8)


func _jug(p: Vector3, role: String, s := 1.0) -> void:
	k.turned(role, p, U, [Vector2(1.1 * s, 0.0), Vector2(1.7 * s, 1.4 * s), Vector2(1.5 * s, 2.8 * s), Vector2(0.8 * s, 4.0 * s), Vector2(1.1 * s, 5.2 * s), Vector2(0.9 * s, 5.2 * s), Vector2(0.0, 4.2 * s)], 10, 0.05)
	k.rod(role, [p + Vector3(1.4, 1.6, 0.0) * s, p + Vector3(2.5, 2.8, 0.0) * s, p + Vector3(2.1, 4.4, 0.0) * s, p + Vector3(0.9, 4.8, 0.0) * s], 0.25 * s, 5)


func _basin(p: Vector3, role: String, r := 3.0) -> void:
	k.turned(role, p, U, [Vector2(r * 0.45, 0.0), Vector2(r * 0.85, 0.9), Vector2(r, 1.9), Vector2(r * 0.93, 1.9), Vector2(r * 0.7, 0.9), Vector2(0.0, 0.6)], 14, 0.04)
	k.turned("cabin", p + U * 1.15, U, [Vector2(r * 0.76, 0.0), Vector2(0.0, 0.02)], 14, 0.01, 0.2, 1.3)


## An iron lantern on its chain, a sconce on its wall.
func _hang_lamp(c: Vector3, from: float) -> void:
	k.rod("wrought", [c + U * 6.2, Vector3(c.x, from, c.z)], 0.18, 4)  # theme-lint: ok (a stuff to draw in)
	k.turned("wrought", c + U * 3.4, U, [Vector2(2.3, 0.0), Vector2(2.3, 0.3), Vector2(1.0, 1.7), Vector2(0.9, 2.4), Vector2(0.0, 2.8)], 6)  # theme-lint: ok (a stuff to draw in)
	k.turned("wrought", c - U * 2.2, U, [Vector2(0.0, 0.0), Vector2(2.1, 0.0), Vector2(2.1, 0.7), Vector2(0.0, 0.7)], 6)  # theme-lint: ok (a stuff to draw in)
	for i in 6:
		var d := Vector3(cos(TAU * float(i) / 6.0), 0, sin(TAU * float(i) / 6.0)) * 1.85
		k.rod("wrought", [c + d - U * 1.6, c + d + U * 3.6], 0.15, 4)  # theme-lint: ok (a stuff to draw in)
	k.turned("wax", c - U * 1.5, U, [Vector2(0.7, 0.0), Vector2(0.65, 1.7), Vector2(0.0, 1.7)], 7)
	k.burn(c + U * 0.3, 1.5)


func _sconce(p: Vector3, n: Vector3) -> void:
	k.block("wrought", p + U * 1.0, Vector3(n.z, 0.0, -n.x), U, n, -0.9, -2.4, 0.9, 1.8, 0.25, 0.15, 0.4)  # theme-lint: ok (a stuff to draw in)
	k.rod("wrought", [p, p + n * 1.8 - U * 0.8, p + n * 3.0 + U * 0.3], 0.26, 5)  # theme-lint: ok (a stuff to draw in)
	k.candle(p + n * 3.0 + U * 0.3, 2.4)


## A row of pegs in a rail along a wall.
func _pegs(a: Vector3, b: Vector3, n: Vector3, count: int) -> void:
	k.bar("bar", a + n * 0.5, b + n * 0.5, n, 1.1, 0.5)
	for i in count:
		var p := a.lerp(b, (float(i) + 0.5) / float(count)) + n * 0.8
		k.rod("board", [p, p + n * 1.7 + U * 0.5], 0.32, 6)


func _disc(c: Vector3, n: Vector3, r: float, role: String) -> void:
	k.turned(role, c, n, [Vector2(r, 0.0), Vector2(r, 0.5), Vector2(r - 0.4, 0.8), Vector2(0.0, 0.8)], 16, 0.04)


# ------------------------------------------------------------------ the landing and the passage

func _landing() -> void:
	# the rail round the well
	for z: float in [-39.5, -4.5, 30.5]:
		k.bar("beam", Vector3(-75.5, Y0, z), Vector3(-75.5, 76.4, z), X, 1.2, 1.2)
		k.turned("beam", Vector3(-75.5, 76.4, z), U, [Vector2(1.5, 0.0), Vector2(1.5, 0.5), Vector2(0.7, 0.9), Vector2(1.3, 2.0), Vector2(0.9, 3.0), Vector2(0.0, 3.4)], 8)
	k.bar("bar", Vector3(-75.5, 75.0, -39.0), Vector3(-75.5, 75.0, 30.0), U, 1.1, 0.7, {"segs": 6, "no_ends": true, "gain": 1.1})
	k.bar("bar", Vector3(W0, 75.0, 30.5), Vector3(-75.5, 75.0, 30.5), U, 1.1, 0.7, {"segs": 2, "no_ends": true, "gain": 1.1})
	for i in 20:
		_baluster(Vector3(-75.5, 60.0, -36.5 + 3.4 * float(i)))
	for j in 5:
		_baluster(Vector3(-90.0 + 3.1 * float(j), 60.0, 30.5))
	# the seat in the window: a cushion worn by one place, a cat in it, a book left open
	for b in 4:
		k.block("board", Vector3(0, 0, 61.6), X, U, -Z, -86.3 + 8.25 * float(b), Y0 + 0.6, -78.3 + 8.25 * float(b), 66.4, 0.4, 0.4, k.rnd())
	for s: Array in [[-86.4, -X], [-53.6, X]]:
		k.block("board", Vector3(float(s[0]), 0, 0), Z, U, s[1], 61.6, Y0 + 0.4, F0, 66.8, 0.2, 0.2, 0.3)
	for b2 in 3:
		k.bar("table", Vector3(-87.0, 67.3, 63.2 + 4.0 * float(b2)), Vector3(-53.0, 67.3, 63.2 + 4.0 * float(b2)), U, 1.95, 0.7, {"segs": 4, "strips": 4})
	_lump("madder", Vector3(-78.0, 69.0, 67.6), Vector3(7.6, 1.1, 4.8), 0.3, 0.0, 1.0, 5, 16)
	_lump("woad", Vector3(-62.4, 69.0, 67.6), Vector3(7.2, 1.1, 4.8), 0.3, 0.0, 1.0, 5, 16)
	_lump("cat", Vector3(-79.4, 71.0, 67.4), Vector3(3.3, 1.6, 2.7), 0.95, 0.3)
	_lump("cat", Vector3(-76.8, 71.5, 66.0), Vector3(1.3, 1.1, 1.2), 1.0, 0.3, 1.1, 5, 10)
	for ear: float in [-0.6, 0.6]:
		k.turned("cat", Vector3(-76.7 + ear * 0.4, 72.3, 66.0 + ear), U, [Vector2(0.4, 0.0), Vector2(0.0, 0.9)], 4)
	k.rod("cat", [Vector3(-82.4, 70.6, 66.4), Vector3(-81.6, 70.2, 64.4), Vector3(-79.2, 70.2, 63.9), Vector3(-77.6, 70.3, 64.6)], 0.42, 6)
	k.book(Vector3(-62.0, 70.3, 66.8), X, 2.6, 1.9)
	# the linen press: two doors, one ajar on folded sheets, a lavender bunch on its key
	var f := -62.5
	for y: float in [60.0, 76.0]:
		var h := 15.4 if y < 70.0 else 15.8
		k.block("walnut", Vector3(f, 0, 0), Z, U, -X, 34.3, y + 0.8, 46.0, y + h, 0.5, 0.35, k.rnd())
		k.block("walnut", Vector3(f - 0.5, 0, 0), Z, U, -X, 36.2, y + 2.8, 44.2, y + h - 2.0, 0.4, 0.5, k.rnd(), 1.1)
		if y < 70.0:
			k.block("walnut", Vector3(f, 0, 0), Z, U, -X, 46.4, y + 0.8, 58.2, y + h, 0.5, 0.35, k.rnd())
			k.block("walnut", Vector3(f - 0.5, 0, 0), Z, U, -X, 48.2, y + 2.8, 56.4, y + h - 2.0, 0.4, 0.5, k.rnd(), 1.1)
	k.plain("dark", Vector3(f, 76.8, 46.4), Vector3(f, 76.8, 58.2), Vector3(f, 91.8, 58.2), Vector3(f, 91.8, 46.4), -X)
	for sh in 2:
		k.bar("board", Vector3(f + 0.2, 77.2 + 7.2 * float(sh), 46.4), Vector3(f + 0.2, 77.2 + 7.2 * float(sh), 58.2), -X, 0.4, 0.5)
		for st in 4:
			k.block(["linen", "linen", "madder", "ticking"][posmod(st + sh, 4)], Vector3(f, 0, 0), Z, U, -X, 47.0 + 0.3 * float(posmod(st, 2)), 77.7 + 7.2 * float(sh) + 1.35 * float(st), 57.0 - 0.4 * float(posmod(st * 3, 3)), 78.9 + 7.2 * float(sh) + 1.35 * float(st), 0.35, 0.3, k.rnd())
	var leaf := Vector3(-0.94, 0.0, 0.34)
	k.bar("walnut", Vector3(f, 84.2, 58.4) + leaf * 0.2, Vector3(f, 84.2, 58.4) + leaf * 11.4, Vector3(leaf.z, 0, -leaf.x), 7.6, 0.45, {"strips": 5})
	for s2: Array in [[33.5, -Z], [58.5, Z]]:
		k.block("walnut", Vector3(0, 0, float(s2[0])), X, U, s2[1], f, Y0, -51.6, 93.0, 0.2, 0.2, 0.4, 0.92)
	k.bar("walnut", Vector3(-57.2, 93.9, 32.6), Vector3(-57.2, 93.9, 59.4), U, 6.2, 0.8, {"strips": 5})
	k.herbs(Vector3(f - 0.9, 83.0, 45.4), 5.0, "lavender")
	_lump("ticking", Vector3(-57.6, 95.8, 41.0), Vector3(3.8, 1.5, 5.0), 0.4)
	_lump("russet", Vector3(-57.2, 95.7, 52.0), Vector3(3.6, 1.3, 4.0), 0.4)
	# the little table under the back window: the jug for whoever goes to bed, candles to take along
	_desk(Vector3(-60.0, Y0, -64.6), X, Z, 7.4, 4.0, 12.0, "bar")
	_jug(Vector3(-64.4, 72.0, -65.0), "jar", 1.0)
	for m in 3:
		k.candle(Vector3(-60.0 + 3.6 * float(m), 72.0, -66.4 + 1.2 * float(posmod(m, 2))), 2.6 - 0.7 * float(m))
	k.mug(Vector3(-61.4, 72.0, -62.6), "stave", 0.6, 0.8)
	# in the corner past the stair's head: a pail, a mop, a broom
	k.cask(Vector3(-87.4, Y0, -63.4), U, 6.4, 3.1)
	k.rod("board", [Vector3(-87.0, 63.0, -63.8), Vector3(-90.4, 86.0, -67.4)], 0.38, 6)
	k.rod("board", [Vector3(-82.0, 62.4, -66.6), Vector3(-82.8, 84.0, -67.6)], 0.36, 6)
	k.turned("straw", Vector3(-82.0, 60.1, -66.4), U, [Vector2(1.7, 0.0), Vector2(1.2, 2.2), Vector2(0.5, 3.6)], 7, 0.2)
	# what hung in the captain's ship: her name board and a net with its floats, over the well
	k.block("bar", Vector3(W0 + 0.6, 0, 0), Z, U, X, 2.0, 82.0, 26.0, 88.0, 0.8, 0.5, 0.4)
	var x := 5.0
	for g: int in [3, 1, 2, 1, 3, 2, 1]:                          # carved strokes: letters once, worn past reading
		for st2 in g:
			k.bar("weld", Vector3(W0 + 1.5, 83.6, x + 0.8 * float(st2)), Vector3(W0 + 1.5, 86.6 if posmod(st2, 2) == 0 else 85.0, x + 0.8 * float(st2) + 0.5), X, 0.22, 0.1)
		x += 2.8
	for a in 7:
		k.rod("cord", [Vector3(W0 + 0.7, 95.0 - 0.5 * float(a % 3), -62.0 + 2.6 * float(a)), Vector3(W0 + 0.8, 80.0 + 1.6 * absf(float(a) - 3.0), -60.0 + 2.2 * float(a))], 0.12, 4)
		k.rod("cord", [Vector3(W0 + 0.8, 94.0 - 2.2 * float(a), -61.8 + 0.4 * float(a)), Vector3(W0 + 0.8, 94.0 - 2.2 * float(a), -46.4 - 0.4 * float(a))], 0.12, 4)
	for fl in 4:
		k.turned("cork", Vector3(W0 + 1.2, 79.4 + 1.2 * absf(float(fl) - 1.5), -58.6 + 3.2 * float(fl)), Z, [Vector2(0.0, 0.0), Vector2(0.8, 0.3), Vector2(0.8, 1.2), Vector2(0.0, 1.5)], 7)
	_hang_lamp(Vector3(-64.0, 96.0, -20.0), 106.4)


func _baluster(p: Vector3) -> void:
	k.turned("board", p, U, [Vector2(0.62, 0.0), Vector2(0.62, 1.6), Vector2(0.34, 2.2), Vector2(0.7, 6.0), Vector2(0.34, 10.4), Vector2(0.56, 11.4), Vector2(0.56, 14.6)], 6, 0.08)


func _passage() -> void:
	# a runner worn down its middle
	for i in 27:
		var x := -47.0 + 4.0 * float(i)
		for j in 5:
			var z := -3.0 + 2.6 * float(j)
			var rim := j == 0 or j == 4
			var role := "woad" if not rim else "madder"
			var g := (0.92 if rim else 1.18 - 0.12 * absf(float(j) - 2.0)) * k.between(0.93, 1.05)
			k.plain(role, Vector3(x, 60.16, z), Vector3(x + 4.0, 60.16, z), Vector3(x + 4.0, 60.16, z + 2.6), Vector3(x, 60.16, z + 2.6), U, 0.2, g)
		if posmod(i, 3) == 1:
			k.plain("weld", Vector3(x, 60.2, 3.5), Vector3(x + 2.0, 60.2, 2.0), Vector3(x + 4.0, 60.2, 3.5), Vector3(x + 2.0, 60.2, 5.0), U, 0.2, 0.9)
	# who cannot read finds his door by its sign: a horse's shoe, an anchor, a bale's knot, the flagon itself
	for d: String in DOORS:
		var q: Array = DOORS[d]
		var n := Z if int(q[3]) < 0 else -Z
		var face := -8.5 if int(q[3]) < 0 else 15.5
		var c := Vector3(float(q[0]) - 7.0, 86.0, face) + n * 0.4
		_disc(c, n, 3.6, "bar")
		var o := c + n * 1.1
		match d:
			"drovers":
				var pts: Array[Vector3] = []
				for a in 9:
					var t := lerpf(-0.7, PI + 0.7, float(a) / 8.0)
					pts.append(o + X * cos(t) * 1.7 + U * (sin(t) * 1.9 + 0.1))
				k.rod("plate", pts, 0.36, 5)
			"marta":
				k.rod("plate", [o + U * 2.2, o - U * 2.0], 0.3, 5)
				k.rod("plate", [o + U * 1.2 - X * 1.2, o + U * 1.2 + X * 1.2], 0.25, 5)
				k.rod("plate", [o - X * 2.0 - U * 0.6, o - X * 1.2 - U * 1.8, o - U * 2.2, o + X * 1.2 - U * 1.8, o + X * 2.0 - U * 0.6], 0.3, 5)
				k.hoop("plate", o + U * 2.4, n, 0.5, 0.16, 8)
			"merchant":
				k.block("madder", o - n * 0.3, X, U, n, -1.9, -1.5, 1.9, 1.5, 0.5, 0.35, 0.2)
				k.rod("weld", [o - X * 1.9 + n * 0.3, o + X * 1.9 + n * 0.3], 0.17, 4)
				k.rod("weld", [o - U * 1.5 + n * 0.3, o + U * 1.5 + n * 0.3], 0.17, 4)
			_:
				k.turned("bell", o - U * 2.0 - n * 0.1, U, [Vector2(0.9, 0.0), Vector2(1.5, 1.2), Vector2(0.6, 2.6), Vector2(0.5, 3.6), Vector2(0.8, 3.8), Vector2(0.0, 3.8)], 8)
	_sconce(Vector3(-20.0, 89.0, 15.4), -Z)
	_sconce(Vector3(38.0, 89.0, -8.4), Z)
	# boots put out to be cleaned; the drovers' are not
	_boots(Vector3(11.0, Y0, 13.7), X, "leather", false)          # along the wall: nobody falls over them
	_boots(Vector3(-2.0, Y0, -6.7), -X, "brown", false)
	# at the end: a chest with a cloth and a bowl of dried petals, over it a picture of the harbour
	k.block("bar", Vector3(66.4, 0, 0), Z, U, -X, -2.0, 80.0, 9.0, 90.0, 0.6, 0.6, 0.3)
	k.plain("sky", Vector3(65.7, 85.0, -0.8), Vector3(65.7, 85.0, 7.8), Vector3(65.7, 88.8, 7.8), Vector3(65.7, 88.8, -0.8), -X)
	k.plain("sea", Vector3(65.7, 81.2, -0.8), Vector3(65.7, 81.2, 7.8), Vector3(65.7, 85.0, 7.8), Vector3(65.7, 85.0, -0.8), -X)
	k.plain("stone", Vector3(65.6, 84.4, 4.4), Vector3(65.6, 84.4, 7.8), Vector3(65.6, 86.6, 7.8), Vector3(65.6, 85.4, 4.4), -X, 0.3)
	k.plain("linen", Vector3(65.6, 85.0, 0.8), Vector3(65.6, 85.0, 2.8), Vector3(65.6, 87.8, 1.6), Vector3(65.6, 86.2, 0.8), -X)


# ------------------------------------------------------------------ the four rooms

## Six drovers' worth of beds for four: straw, rough blankets, everything they own on a peg, their stockings on a line before the warm stones.
func _drovers() -> void:
	var covers := ["russet", "moss", "woad", "russet"]
	for b in 2:
		var z0 := -67.4 if b == 0 else -39.4
		for lev in 2:
			var h := 8.0 if lev == 0 else 28.0
			var o := Vector3(-48.2, Y0, z0)
			for s: float in [0.7, 13.8]:
				k.bar("board", o + X * s + U * (h - 2.4), o + X * s + Z * 27.0 + U * (h - 2.4), U, 0.5, 1.7, {"segs": 3})
			_lump("straw", o + Vector3(7.2, h - 1.0, 13.5), Vector3(6.4, 1.5, 12.6), 0.3, 0.0, 0.9, 5, 18)
			k.bar("board", o + Vector3(0.4, h - 3.6, 13.5), o + Vector3(14.2, h - 3.6, 13.5), U, 13.0, 0.3, {"strips": 8})
			_lump("ticking", o + Vector3(7.2, h + 0.8, 4.0), Vector3(4.4, 1.0, 2.6), 0.6, 0.1)
			var cov: String = covers[b * 2 + lev]
			if (b + lev) % 2 == 0:
				_spread(cov, o + Vector3(1.0, h + 1.3, 9.0), Z, X, 17.4, 12.6, 3.0, float(b * 3 + lev), 0.95, "linen" if lev == 1 else "")
			else:                                                 # kicked to the foot
				_lump(cov, o + Vector3(7.0, h + 1.3, 21.0), Vector3(5.8, 2.0, 4.2), 0.8, 0.2, 0.9)
				_lump(cov, o + Vector3(8.6, h + 0.8, 15.4), Vector3(3.4, 1.1, 3.0), 0.9, 0.6, 0.85)
		for pz: float in [z0 + 0.4, z0 + 26.6]:
			k.bar("beam", Vector3(-34.5, Y0, pz), Vector3(-34.5, 96.6, pz), X, 1.0, 1.0, {"segs": 3, "wob": 0.1})
	for r in 5:                                                   # the ladder between them
		k.rod("board", [Vector3(-33.4, 64.0 + 5.0 * float(r), -41.2), Vector3(-33.4, 64.0 + 5.0 * float(r), -38.0)], 0.4, 6)
	# their crate: dice, a cup, a candle in its own wax, a heel of bread
	_crate(Vector3(-25.5, Y0, -53.5), 5.0, 9.8)
	k.candle(Vector3(-28.0, 70.0, -56.0), 1.8, false)
	k.turned("wax", Vector3(-28.0, 70.0, -56.0), U, [Vector2(1.3, 0.0), Vector2(0.8, 0.4), Vector2(0.0, 0.4)], 8, 0.1)
	for die: Vector2 in [Vector2(-24.4, -52.0), Vector2(-23.3, -53.4)]:
		k.block("linen", Vector3(die.x, 70.0, die.y), X, Z, U, -0.4, -0.4, 0.4, 0.4, 0.8, 0.1, 0.0)
	k.turned("leather", Vector3(-26.0, 70.0, -50.8), U, [Vector2(0.9, 0.0), Vector2(1.1, 2.4), Vector2(0.9, 2.4), Vector2(0.0, 0.4)], 9)
	_lump("table", Vector3(-22.9, 70.8, -56.6), Vector3(1.6, 1.0, 1.2), 0.9, 0.5)
	_stool(Vector3(-24.5, Y0, -42.5), 7.0)
	_stool(Vector3(-13.5, Y0, -52.5), 7.0)
	# the line across the chimney's breast, and what steams on it
	var line: Array[Vector3] = []
	for i in 9:
		line.append(Vector3(-19.0 + 4.7 * float(i), 91.0 - 1.6 * sin(PI * float(i) / 8.0), -59.6))
	k.rod("cord", line, 0.14, 4)
	for h2: Array in [[-13.0, "linen", 9.0, 1.3], [-9.6, "linen", 9.4, 1.3], [-3.0, "russet", 14.0, 3.6], [5.6, "woad", 7.0, 1.2], [8.6, "woad", 6.6, 1.2], [13.4, "linen", 12.0, 3.0]]:
		k.hung(String(h2[1]), Vector3(float(h2[0]), 89.6, -59.9), Z, float(h2[2]), float(h2[3]), k.rnd(), k.rnd() * 6.0)
	_boots(Vector3(-10.0, Y0, -58.4), Z, "leather")
	_boots(Vector3(-3.6, Y0, -58.0), Z, "brown")
	_boots(Vector3(9.0, Y0, -58.8), Z, "leather")
	# the pallet of the boy who goes with them, his bundle for a pillow, a wooden horse he cut himself
	_lump("straw", Vector3(33.0, 62.6, -41.0), Vector3(7.4, 2.6, 15.2), 0.3, 0.0, 0.95, 5, 20)
	_spread("moss", Vector3(26.4, 65.9, -45.0), Z, X, 18.0, 13.2, 2.6, 4.2, 1.0)
	_lump("madder", Vector3(33.4, 66.2, -52.0), Vector3(4.0, 1.7, 2.6), 0.8, 0.2)
	k.rod("cord", [Vector3(33.4, 67.9, -54.4), Vector3(33.4, 68.0, -52.0), Vector3(33.4, 67.9, -49.6)], 0.2, 5)
	_horse(Vector3(29.0, 70.0, -66.4), 1.0)
	# a rail of pegs by the door, whips, a hat, a cow's bell, a horn
	_pegs(Vector3(-28.0, 88.0, -11.6), Vector3(0.0, 88.0, -11.6), -Z, 6)
	k.hung("russet", Vector3(-25.6, 88.2, -13.4), -Z, 19.0, 3.6, 0.2, 1.0)
	k.hung("moss", Vector3(-16.4, 88.2, -13.4), -Z, 16.0, 3.2, 0.6, 2.6)
	k.turned("leather", Vector3(-11.6, 86.6, -14.6), Vector3(0, 0.3, -1).normalized(), [Vector2(3.6, 0.0), Vector2(3.5, 0.3), Vector2(1.9, 0.5), Vector2(1.7, 2.2), Vector2(0.0, 2.7)], 12)
	k.turned("bell", Vector3(-7.0, 82.6, -13.4), U, [Vector2(1.6, 0.0), Vector2(1.3, 2.8), Vector2(0.4, 3.2), Vector2(0.0, 3.2)], 6)
	k.rod("leather", [Vector3(-7.0, 85.8, -13.4), Vector3(-7.0, 88.2, -13.0)], 0.3, 4)
	k.hoop("leather", Vector3(-2.4, 84.0, -12.8), Z, 2.6, 0.3, 14)
	k.hoop("leather", Vector3(-2.4, 84.2, -13.2), Z, 2.0, 0.26, 12)
	# sacks and a yoke in the corner by the door
	_lump("ticking", Vector3(36.0, 63.4, -17.0), Vector3(3.6, 3.6, 3.2), 0.7)
	_lump("ticking", Vector3(30.8, 62.8, -15.2), Vector3(3.0, 2.8, 2.6), 0.7, 0.4)
	k.bar("board", Vector3(40.6, 62.0, -22.0), Vector3(40.6, 84.0, -26.0), X, 1.5, 0.7, {"segs": 5, "wob": 0.1})


func _crate(c: Vector3, h: float, high: float) -> void:
	for n: Vector3 in [X, -X, Z, -Z]:
		var u := Vector3(n.z, 0, -n.x)
		for b in 3:
			k.block("board", c + n * (h - 0.3), u, U, n, -h, 0.1 + high / 3.0 * float(b), h, high / 3.0 * float(b + 1) - 0.15, 0.4, 0.2, k.rnd())
	for i in 4:
		k.bar("table", c + Vector3(-h, high - 0.3, -h * 0.75 + h * 0.5 * float(i)), c + Vector3(h, high - 0.3, -h * 0.75 + h * 0.5 * float(i)), U, h * 0.24, 0.4)


## A toy horse, cut with a knife.
func _horse(p: Vector3, s: float) -> void:
	_lump("board", p + U * 2.4 * s, Vector3(1.9, 0.9, 0.7) * s, 0.8, 0.0, 1.1, 5, 8)
	for l: Vector2 in [Vector2(-1.3, -0.4), Vector2(-1.3, 0.4), Vector2(1.2, -0.4), Vector2(1.2, 0.4)]:
		k.rod("board", [p + Vector3(l.x, 0, l.y) * s, p + Vector3(l.x, 2.2, l.y) * s], 0.24 * s, 5)
	k.rod("board", [p + Vector3(1.5, 2.8, 0) * s, p + Vector3(2.4, 4.4, 0) * s, p + Vector3(3.4, 4.0, 0) * s], 0.42 * s, 6)
	k.rod("cord", [p + Vector3(-1.9, 2.8, 0) * s, p + Vector3(-2.6, 1.4, 0) * s], 0.2 * s, 4)


## Marta Quillfeather's: a captain's cabin that has stopped moving.
func _marta() -> void:
	# her bunk, a lee board on it from habit
	_bed(Vector3(44.8, Y0, -68.0), Z, X, 31.0, 14.6, 9.6, "bar", "woad", "weld", 9.0)
	k.bar("bar", Vector3(60.2, 68.0, -57.0), Vector3(60.2, 68.0, -46.0), U, 0.4, 3.9)
	k.bar("bar", Vector3(45.2, 88.4, -62.0), Vector3(45.2, 88.4, -44.0), X, 2.4, 0.4)      # her shelf over it, a rail along it
	k.bar("board", Vector3(47.0, 86.0, -62.0), Vector3(47.0, 86.0, -44.0), U, 2.2, 0.5)
	k.rod("bell", [Vector3(49.0, 87.8, -62.0), Vector3(49.0, 87.8, -44.0)], 0.2, 5)
	for b in 6:
		var bw := k.between(0.9, 1.5)
		k.block(["madder", "leather", "green", "leather", "woad", "plum"][b], Vector3(48.6, 0, 0), Z, U, X, -61.0 + 1.7 * float(b), 86.5, -61.0 + 1.7 * float(b) + bw, 86.5 + k.between(4.2, 5.6), 0.3, 0.2, 0.3)
	k.turned("page", Vector3(47.2, 86.5, -47.0), U, [Vector2(0.8, 0.0), Vector2(1.6, 0.8), Vector2(1.2, 1.7), Vector2(0.0, 2.4)], 7, 0.12)      # a shell
	# the desk under the window: the chart held down by a compass and a mug, the glass she watches the road with
	_desk(Vector3(77.5, Y0, -63.2), X, Z, 13.6, 5.2, 13.0, "bar")
	k.block("bar", Vector3(0, 0, -58.6), X, U, Z, 65.0, 66.0, 73.0, 71.4, 0.5, 0.4, 0.4)
	k.hoop("bell", Vector3(69.0, 68.4, -57.8), Z, 0.6, 0.18, 8)
	k.plain("page", Vector3(68.0, 73.1, -67.0), Vector3(82.0, 73.1, -67.4), Vector3(82.6, 73.1, -59.6), Vector3(68.4, 73.1, -59.2), U)
	for c in 6:                                                   # a coast, soundings, a course pricked along it
		k.plain("sea", Vector3(70.0 + 2.0 * float(c), 73.14, -66.0 + 0.9 * sin(float(c) * 1.7)), Vector3(72.0 + 2.0 * float(c), 73.14, -66.0 + 0.9 * sin(float(c + 1) * 1.7)), Vector3(72.0 + 2.0 * float(c), 73.14, -64.8 + 1.1 * sin(float(c + 1) * 1.7)), Vector3(70.0 + 2.0 * float(c), 73.14, -64.8 + 1.1 * sin(float(c) * 1.7)), U, 0.4, 1.4)
		k.plain("ink", Vector3(70.4 + 1.9 * float(c), 73.15, -62.0 - 0.2 * float(c)), Vector3(71.4 + 1.9 * float(c), 73.15, -62.1 - 0.2 * float(c)), Vector3(71.4 + 1.9 * float(c), 73.15, -61.9 - 0.2 * float(c)), Vector3(70.4 + 1.9 * float(c), 73.15, -61.8 - 0.2 * float(c)), U)
	k.turned("bell", Vector3(80.0, 73.1, -61.4), U, [Vector2(1.5, 0.0), Vector2(1.6, 0.9), Vector2(1.3, 1.0), Vector2(0.0, 0.8)], 14, 0.03)
	k.rod("wrought", [Vector3(79.2, 74.0, -61.8), Vector3(80.8, 74.0, -61.0)], 0.12, 4)  # theme-lint: ok (a stuff to draw in)
	k.turned("bell", Vector3(66.2, 74.0, -65.8), Vector3(0.96, 0, 0.28), [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 3.4), Vector2(0.8, 3.5), Vector2(0.8, 6.6), Vector2(0.62, 6.7), Vector2(0.62, 9.4), Vector2(0.0, 9.4)], 10, 0.04)
	k.mug(Vector3(68.8, 73.1, -60.6), "plate", 2.0, 0.8)
	k.turned("bell", Vector3(86.0, 73.0, -62.0), U, [Vector2(1.7, 0.0), Vector2(1.7, 0.5), Vector2(0.6, 0.9), Vector2(0.6, 1.8), Vector2(1.4, 2.2), Vector2(0.0, 2.2)], 10)
	k.turned("wax", Vector3(86.0, 75.0, -62.0), U, [Vector2(0.6, 0.0), Vector2(0.55, 2.4), Vector2(0.0, 2.4)], 7)
	k.burn(Vector3(86.0, 77.5, -62.0), 1.2)
	_chair(Vector3(77.0, Y0, -51.5), Z, 7.6, "bar", "madder")
	# the sea chest under the side window, two small shoes on it that no foot has grown out of
	_chest(Vector3(86.8, Y0, -28.0), Z, -X, 8.2, 4.6, 9.2, "walnut", "bell")
	for sh: float in [-26.6, -24.8]:
		_lump("leather", Vector3(86.4, 70.3, sh), Vector3(1.3, 0.5, 0.55), 0.9, 0.1, 1.2, 4, 8)
		k.turned("leather", Vector3(87.1, 70.2, sh), U, [Vector2(0.5, 0.0), Vector2(0.55, 0.9), Vector2(0.4, 0.9), Vector2(0.0, 0.3)], 7, 0.05, 0.3, 1.2)
	# her coat and hat on the pegs, a sword she has no use for over the door's side
	_pegs(Vector3(45.0, 88.0, -36.0), Vector3(45.0, 88.0, -24.0), X, 3)
	k.hung("woad", Vector3(46.6, 88.2, -30.0), X, 23.0, 4.2, 0.1, 3.1)
	for bt in 4:
		k.turned("bell", Vector3(49.2, 82.0 - 3.0 * float(bt), -29.4), X, [Vector2(0.35, 0.0), Vector2(0.0, 0.3)], 6)
	_pegs(Vector3(82.0, 86.6, -11.6), Vector3(88.0, 86.6, -11.6), -Z, 1)
	k.turned("cat", Vector3(85.0, 86.4, -13.4), Vector3(0, 0.5, -1).normalized(), [Vector2(3.4, 0.0), Vector2(3.6, 0.6), Vector2(1.9, 0.7), Vector2(1.7, 2.4), Vector2(0.0, 2.8)], 12)
	# the ship herself, small, in a cradle by the east window's head
	_ship(Vector3(86.6, 73.2, -45.0))
	k.bar("board", Vector3(89.4, 72.4, -52.0), Vector3(89.4, 72.4, -38.0), U, 2.0, 0.5)
	for br: float in [-49.0, -41.0]:
		k.bar("beam", Vector3(91.0, 67.6, br), Vector3(88.4, 71.8, br), Z, 0.5, 0.5)
	# a rug of rag, round
	for r in 5:
		var roles := ["madder", "weld", "woad", "linen", "moss"]
		k.turned(roles[r], Vector3(68.0, 60.08 + 0.03 * float(r), -31.0), U, [Vector2(10.5 - 2.1 * float(r), 0.0), Vector2(10.3 - 2.1 * float(r), 0.12), Vector2(0.0, 0.14)], 22, 0.12)


func _ship(c: Vector3) -> void:
	var rows := 8
	for i in rows:
		var a0 := float(i) / float(rows)
		var a1 := float(i + 1) / float(rows)
		var w := func(t: float) -> float: return 1.9 * pow(sin(PI * clampf(t * 0.92 + 0.08, 0.0, 1.0)), 0.6)
		var y := func(t: float) -> float: return 2.6 + 1.6 * pow(absf(t - 0.45) * 2.0, 2.0)
		for s: float in [-1.0, 1.0]:
			var p0 := c + Vector3(s * float(w.call(a0)), float(y.call(a0)), -6.0 + 12.0 * a0)
			var p1 := c + Vector3(s * float(w.call(a1)), float(y.call(a1)), -6.0 + 12.0 * a1)
			var k0 := c + Vector3(0, 0.6, -5.0 + 10.0 * a0)
			var k1 := c + Vector3(0, 0.6, -5.0 + 10.0 * a1)
			k.plain("bar", k0, k1, p1, p0, Vector3(s, -0.5, 0).normalized(), k.rnd(), 1.2)
		k.plain("table", c + Vector3(-float(w.call(a0)), 2.9, -6.0 + 12.0 * a0), c + Vector3(float(w.call(a0)), 2.9, -6.0 + 12.0 * a0), c + Vector3(float(w.call(a1)), 2.9, -6.0 + 12.0 * a1), c + Vector3(-float(w.call(a1)), 2.9, -6.0 + 12.0 * a1), U, 0.5)
	for m: Array in [[-2.6, 11.0], [2.0, 12.6]]:
		var z := float(m[0])
		k.rod("board", [c + Vector3(0, 2.6, z), c + Vector3(0, float(m[1]), z)], 0.18, 5)
		for q in 2:
			var yy := lerpf(4.4, float(m[1]) - 3.4, float(q))
			k.rod("board", [c + Vector3(-2.6, yy + 2.6, z), c + Vector3(2.6, yy + 2.6, z)], 0.12, 4)
			for f: float in [-1.0, 1.0]:
				k.plain("linen", c + Vector3(-2.3, yy, z + 0.5), c + Vector3(2.3, yy, z + 0.5), c + Vector3(2.5, yy + 2.5, z + 0.05), c + Vector3(-2.5, yy + 2.5, z + 0.05), Z * f, 0.1)
		k.rod("cord", [c + Vector3(0, float(m[1]), z), c + Vector3(0, 4.0, z - 3.4)], 0.07, 3)
		k.rod("cord", [c + Vector3(0, float(m[1]), z), c + Vector3(0, 4.0, z + 3.6)], 0.07, 3)
	for cr: float in [-3.0, 3.0]:
		k.bar("bar", c + Vector3(-1.6, 0.5, cr), c + Vector3(1.6, 0.5, cr), U, 0.4, 0.5)


## The room with the two windows on the square, let by the week to whoever sells cloth: the great bed, bolts and patterns over everything.
func _merchant() -> void:
	var o := Vector3(-48.2, Y0, 33.8)
	_bed(o, X, Z, 32.0, 24.4, 11.0, "walnut", "madder", "weld", 12.0)
	_lump("linen", o + Vector3(5.0, 12.6, 6.6), Vector3(2.8, 1.3, 4.6), 0.55, 0.1)
	for bp: Vector2 in [Vector2(-47.0, 34.6), Vector2(-47.0, 57.4), Vector2(-17.0, 34.6), Vector2(-17.0, 57.4)]:
		k.turned("walnut", Vector3(bp.x, Y0, bp.y), U, [Vector2(1.2, 0.0), Vector2(1.2, 9.0), Vector2(0.7, 10.0), Vector2(1.1, 14.0), Vector2(0.65, 22.0), Vector2(0.95, 30.0), Vector2(1.2, 34.0)], 9)
	for r: Array in [[Vector3(-48.0, 94.6, 34.6), Vector3(-16.0, 94.6, 34.6)], [Vector3(-48.0, 94.6, 57.4), Vector3(-16.0, 94.6, 57.4)], [Vector3(-17.0, 94.6, 33.6), Vector3(-17.0, 94.6, 58.4)]]:
		k.bar("walnut", r[0], r[1], U, 1.0, 0.8)
	for i in 6:                                                   # its heaven, and a short fringe round it
		k.plain("madder", Vector3(-48.0, 95.0, 34.6 + 3.8 * float(i)), Vector3(-17.0, 95.0, 34.6 + 3.8 * float(i)), Vector3(-17.0, 95.0, 34.6 + 3.8 * float(i + 1)), Vector3(-48.0, 95.0, 34.6 + 3.8 * float(i + 1)), -U, 0.2, 0.62 + 0.06 * float(posmod(i, 2)))
	for e: Array in [[Vector3(-46.0, 94.0, 33.6), X, -Z, 29.0], [Vector3(-46.0, 94.0, 58.4), X, Z, 29.0], [Vector3(-16.0, 94.0, 35.4), Z, X, 21.6]]:
		var n := roundi(float(e[3]) / 2.4)
		for j in n:
			var a := (e[0] as Vector3) + (e[1] as Vector3) * (float(e[3]) / float(n) * float(j))
			var b := a + (e[1] as Vector3) * (float(e[3]) / float(n))
			var low := (a + b) * 0.5 - U * 5.0
			for side: float in [1.0, -1.0]:
				k.plain("weld" if posmod(j, 2) == 0 else "madder", a, b, b - U * 3.4, a - U * 3.4, (e[2] as Vector3) * side, 0.1, 0.9)
				k.fm.tri((a - U * 3.4) * FineCraft.S, (b - U * 3.4) * FineCraft.S, low * FineCraft.S, (e[2] as Vector3) * side, k.col("weld", 0.1, 0.8), k.col("weld", 0.1, 0.8), k.col("weld", 0.1, 0.8), Vector3.ZERO, FineCraft.CLOTH, Vector2.ZERO)
	for cu: Array in [[Vector3(-44.6, 94.0, 58.0), Z, 3.2], [Vector3(-19.8, 94.0, 58.0), Z, 2.8], [Vector3(-44.6, 94.0, 34.0), -Z, 3.2], [Vector3(-19.8, 94.0, 34.0), -Z, 2.8]]:
		for way: float in [1.0, -1.0]:                             # heavy cloth: it has an inside, and no light comes through
			k.hung("drape", (cu[0] as Vector3) - (cu[1] as Vector3) * (0.0 if way > 0.0 else 0.2), (cu[1] as Vector3) * way, 24.0, float(cu[2]), 0.3, k.rnd() * 7.0)
	# the table by the window: bolts, a pair of scales, shears, his book of who took what
	_desk(Vector3(18.5, Y0, 65.0), X, Z, 8.8, 6.8, 13.0, "walnut")
	var bolts := ["woad", "madder", "weld", "moss", "plum", "linen"]
	for t in 5:
		_bolt(Vector3(11.4 + 3.4 * float(t % 4), 74.6 + (2.8 if t == 4 else 0.0), 68.6) if t < 4 else Vector3(13.1, 77.4, 68.6), Z, bolts[t], 5.6, 1.6)
	k.book(Vector3(20.6, 73.1, 61.6), X, 3.0, 2.2)
	k.candle(Vector3(25.4, 73.0, 60.8), 3.6)
	k.candle(Vector3(25.6, 73.0, 63.4), 2.4)
	var sc := Vector3(12.6, 73.0, 61.0)
	k.turned("bell", sc, U, [Vector2(1.4, 0.0), Vector2(1.4, 0.4), Vector2(0.3, 0.8), Vector2(0.3, 7.0), Vector2(0.5, 7.4), Vector2(0.0, 7.8)], 8)
	k.rod("bell", [sc + Vector3(-2.8, 6.6, 0), sc + Vector3(0, 7.0, 0), sc + Vector3(2.8, 7.4, 0)], 0.17, 5)
	for sd: Array in [[-2.8, 6.6], [2.8, 7.4]]:
		var pan := sc + Vector3(float(sd[0]), float(sd[1]) - 4.8, 0)
		k.turned("bell", pan, U, [Vector2(0.4, 0.0), Vector2(1.3, 0.5), Vector2(1.2, 0.5), Vector2(0.0, 0.2)], 9)
		for a2 in 3:
			var d := Vector3(cos(TAU * float(a2) / 3.0), 0, sin(TAU * float(a2) / 3.0)) * 1.2
			k.rod("cord", [pan + d + U * 0.5, pan + U * 4.8], 0.06, 3)
	_chair(Vector3(4.0, Y0, 63.6), -X, 7.4, "walnut", "woad")
	k.hung("plum", Vector3(0.6, 77.4, 63.6), -X, 9.0, 2.6, 0.2, 2.0)
	# the travelling chest stands open: more cloth
	_chest(Vector3(20.5, Y0, 28.2), X, Z, 6.6, 6.0, 9.4, "board", "wrought", false)  # theme-lint: ok (a stuff to draw in)
	k.bar("board", Vector3(13.9, 74.0, 21.6), Vector3(27.1, 74.0, 21.6), Vector3(0, 0.25, 1).normalized(), 5.4, 0.5, {"strips": 4})
	for v in 4:
		_bolt(Vector3(16.0 + 3.1 * float(v), 68.6 + 0.5 * float(posmod(v, 2)), 23.4), Z, bolts[posmod(v + 2, 6)], 9.6, 1.55)
	k.hung("weld", Vector3(17.6, 69.8, 34.0), Z, 7.0, 2.4, 0.1, 5.0)
	# patterns pinned along the wall over the panels, each a strip of what he has
	for w in 7:
		var z := 38.0 + 4.6 * float(w)
		k.plain(bolts[posmod(w * 5 + 1, 6)], Vector3(27.2, 83.0 + 0.8 * float(posmod(w, 2)), z), Vector3(27.2, 83.0 + 0.8 * float(posmod(w, 2)), z + 3.6), Vector3(27.2, 91.0, z + 3.6), Vector3(27.2, 91.0, z), -X, 0.3, k.between(0.8, 1.05))
		k.turned("bell", Vector3(27.1, 90.6, z + 1.8), -X, [Vector2(0.3, 0.0), Vector2(0.0, 0.3)], 5)
	# a skin by the bed, slippers on it, a warming pan on its nail
	_lump("fur", Vector3(-24.0, 60.15, 28.0), Vector3(9.0, 0.35, 5.2), 0.9, 0.1, 1.0, 4, 16)
	for sl: float in [-26.0, -23.8]:
		_lump("plum", Vector3(sl, 60.9, 28.4), Vector3(0.8, 0.6, 1.8), 0.8, 0.12, 1.0, 4, 8)
	k.rod("board", [Vector3(-14.0, 72.0, 19.4), Vector3(-14.0, 86.0, 19.4)], 0.35, 6)
	k.turned("copper", Vector3(-14.0, 70.0, 19.0), Z, [Vector2(0.0, 0.0), Vector2(2.6, 0.0), Vector2(2.8, 0.6), Vector2(2.2, 1.3), Vector2(0.0, 1.5)], 14, 0.03)  # theme-lint: ok (a thing on the table)
	# a tall glass of bronze by the door, to see how a colour sits
	k.block("walnut", Vector3(0, 0, 18.6), X, U, Z, -34.0, 72.0, -24.0, 92.0, 0.7, 0.4, 0.3)
	k.block("plate", Vector3(0, 0, 19.3), X, U, Z, -33.0, 73.0, -25.0, 91.0, 0.12, 0.1, 0.1, 1.15)
	for gl: Array in [[74.5, 2.6, 1.55], [79.0, 1.0, 1.45]]:      # the light along it
		k.plain("plate", Vector3(-32.8, float(gl[0]), 19.45), Vector3(-25.2, float(gl[0]) + 9.0, 19.45), Vector3(-25.2, float(gl[0]) + 9.0 + float(gl[1]), 19.45), Vector3(-32.8, float(gl[0]) + float(gl[1]), 19.45), Z, 0.1, float(gl[2]))


## A roll of cloth lying along `u`, its end showing how it is wound.
func _bolt(c: Vector3, u: Vector3, role: String, long: float, r: float) -> void:
	k.turned(role, c - u * long * 0.5, u, [Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, long), Vector2(0.0, long)], 11, 0.07)
	for e: float in [-0.5, 0.5]:
		k.turned("board", c + u * (long * e - (0.0 if e > 0.0 else 0.5)), u, [Vector2(0.45, 0.0), Vector2(0.45, 0.5), Vector2(0.0, 0.5)], 6)
		var pts: Array[Vector3] = []
		var v := Vector3(u.z, 0.0, -u.x)
		for a in 12:
			var t := float(a) * 0.95
			pts.append(c + u * (long * e + signf(e) * 0.06) + (v * cos(t) + U * sin(t)) * lerpf(0.6, r * 0.9, float(a) / 11.0))
		k.rod(role, pts, 0.09, 3, 0.6)


## What is let to the hero: nothing in it is anybody's, and all of it is clean. The bed has a wall on three sides.
func _guest() -> void:
	_bed(Vector3(77.8, Y0, -8.0), Z, X, 32.4, 13.4, 10.0, "board", "moss", "linen", 7.0)
	_spread("fur", Vector3(78.6, 72.4, 13.0), Z, X, 9.0, 12.0, 3.6, 2.2, 1.0)
	for c: Array in [[Vector3(72.4, 95.4, 18.8), 2.6], [Vector3(90.0, 95.4, 18.8), 1.4]]:      # the alcove's curtain, drawn aside
		k.hung("woad", c[0], Z, 32.0, float(c[1]), 0.3, k.rnd() * 5.0)
	k.rod("wrought", [Vector3(69.0, 95.6, 19.2), Vector3(91.0, 95.6, 19.2)], 0.3, 6)  # theme-lint: ok (a stuff to draw in)
	k.bar("board", Vector3(72.0, 82.0, -7.2), Vector3(91.0, 82.0, -7.2), U, 1.8, 0.5)      # a shelf at his head
	k.candle(Vector3(75.0, 82.6, -7.0), 2.0)
	k.turned("jar", Vector3(84.0, 82.6, -7.0), U, [Vector2(1.0, 0.0), Vector2(1.3, 1.6), Vector2(0.8, 3.0), Vector2(1.0, 3.3), Vector2(0.0, 3.0)], 9)
	k.herbs(Vector3(73.0, 92.0, -6.8), 6.0, "lavender")
	# the table in the window: a candle, paper and ink, bread under a cloth, two apples
	_desk(Vector3(63.0, Y0, 67.6), X, Z, 11.4, 5.4, 12.0, "table")
	k.candle(Vector3(66.0, 72.0, 64.6), 3.4)
	for pg in 3:
		k.plain("page", Vector3(58.0 + 0.4 * float(pg), 72.08 + 0.05 * float(pg), 64.0), Vector3(62.0 + 0.4 * float(pg), 72.08 + 0.05 * float(pg), 64.2), Vector3(61.8 + 0.4 * float(pg), 72.08 + 0.05 * float(pg), 69.0), Vector3(57.8 + 0.4 * float(pg), 72.08 + 0.05 * float(pg), 68.8), U, 0.3 * float(pg))
	k.turned("ink", Vector3(56.0, 72.0, 66.6), U, [Vector2(0.8, 0.0), Vector2(0.8, 1.0), Vector2(0.4, 1.4), Vector2(0.0, 1.4)], 7)
	k.rod("linen", [Vector3(56.0, 73.0, 66.6), Vector3(54.6, 77.6, 67.6)], 0.12, 4)
	k.turned("board", Vector3(70.0, 72.0, 67.6), U, [Vector2(2.6, 0.0), Vector2(2.8, 0.5), Vector2(0.0, 0.5)], 14)
	_lump("table", Vector3(70.0, 73.6, 67.8), Vector3(1.9, 1.2, 1.5), 0.9, 0.4, 1.1)
	for ap: Array in [[Vector3(67.2, 73.0, 69.8), 0.0], [Vector3(72.8, 73.0, 65.2), 0.9]]:
		k.turned("apple", (ap[0] as Vector3) - U * 1.0, U, [Vector2(0.0, 0.1), Vector2(0.8, 0.3), Vector2(1.05, 1.0), Vector2(0.75, 1.8), Vector2(0.0, 1.6)], 9, 0.05, float(ap[1]))
	_chair(Vector3(62.0, Y0, 56.8), -Z, 7.4, "table")
	# the washstand, a towel on its rail, a small glass over it
	_desk(Vector3(87.4, Y0, 51.0), Z, X, 6.8, 4.2, 12.0, "board")
	_basin(Vector3(87.2, 72.0, 48.6), "jar", 3.0)
	_jug(Vector3(87.6, 72.0, 55.2), "jar", 0.95)
	k.hung("linen", Vector3(83.4, 70.8, 46.0), -X, 7.4, 1.8, 0.1, 1.4)
	k.block("bar", Vector3(E0 - 0.2, 0, 0), Z, U, -X, 51.0, 80.0, 57.6, 89.0, 0.6, 0.4, 0.4)
	k.block("linen", Vector3(E0 - 0.8, 0, 0), Z, U, -X, 51.9, 80.9, 56.7, 88.1, 0.12, 0.1, 0.1, 0.95)
	var sew := E0 - 1.0                                           # a needlework: three flowers in a jar, a border of crosses
	k.plain("woad", Vector3(sew, 81.9, 53.5), Vector3(sew, 81.9, 55.1), Vector3(sew, 83.3, 55.4), Vector3(sew, 83.3, 53.2), -X, 0.2)
	for fl: Array in [[53.2, 85.6, "madder"], [54.3, 86.6, "weld"], [55.4, 85.4, "madder"]]:
		k.rod("moss", [Vector3(sew, 83.3, 54.3), Vector3(sew, float(fl[1]), float(fl[0]))], 0.13, 4)
		k.turned(String(fl[2]), Vector3(sew, float(fl[1]), float(fl[0])), -X, [Vector2(0.62, 0.0), Vector2(0.62, 0.08), Vector2(0.0, 0.1)], 6)
		k.turned("weld" if fl[2] == "madder" else "russet", Vector3(sew - 0.1, float(fl[1]), float(fl[0])), -X, [Vector2(0.24, 0.0), Vector2(0.0, 0.06)], 5)
	for st in 8:
		for ey: float in [81.3, 87.6]:
			k.plain("madder", Vector3(sew, ey, 52.2 + 0.55 * float(st)), Vector3(sew, ey, 52.5 + 0.55 * float(st)), Vector3(sew, ey + 0.3, 52.5 + 0.55 * float(st)), Vector3(sew, ey + 0.3, 52.2 + 0.55 * float(st)), -X, 0.2)
	# an empty chest with its key in it, pegs with nothing on them, a rack where a blade can lean
	_chest(Vector3(35.0, Y0, 48.0), Z, X, 8.2, 4.2, 8.6, "table")
	k.rod("plate", [Vector3(39.8, 65.6, 48.0), Vector3(41.4, 65.6, 48.0)], 0.18, 5)
	k.hoop("plate", Vector3(41.9, 65.6, 48.0), Z, 0.55, 0.14, 8)
	_pegs(Vector3(30.7, 87.0, 38.0), Vector3(30.7, 87.0, 58.0), X, 5)
	k.bar("bar", Vector3(31.6, 74.0, 63.0), Vector3(31.6, 74.0, 72.0), U, 1.6, 0.5)
	k.bar("bar", Vector3(32.4, 61.0, 63.0), Vector3(32.4, 61.0, 72.0), U, 2.4, 0.6)
	# a rug between bed and table, and on the wall what every such room has: a saint nobody has dusted
	for i in 12:
		for j in 4:
			var x := 44.0 + 2.6 * float(i)
			var z := 30.0 + 4.2 * float(j)
			var edge := i == 0 or i == 11 or j == 0 or j == 3
			k.plain("madder" if edge else ("weld" if posmod(i + j, 2) == 0 else "moss"), Vector3(x, 60.14, z), Vector3(x + 2.6, 60.14, z), Vector3(x + 2.6, 60.14, z + 4.2), Vector3(x, 60.14, z + 4.2), U, 0.2, k.between(0.86, 1.02))
	k.block("bar", Vector3(0, 0, 18.7), X, U, Z, 35.0, 80.0, 43.0, 91.0, 0.6, 0.5, 0.3)
	k.block("woad", Vector3(0, 0, 19.3), X, U, Z, 36.0, 81.0, 42.0, 90.0, 0.1, 0.1, 0.2)
	k.plain("weld", Vector3(37.4, 81.4, 19.5), Vector3(40.6, 81.4, 19.5), Vector3(39.8, 86.0, 19.5), Vector3(38.2, 86.0, 19.5), Z, 0.1)
	k.turned("bell", Vector3(39.0, 87.2, 19.4), Z, [Vector2(1.5, 0.0), Vector2(1.5, 0.08), Vector2(0.0, 0.08)], 12)
	k.turned("lime", Vector3(39.0, 87.2, 19.5), Z, [Vector2(0.8, 0.0), Vector2(0.8, 0.1), Vector2(0.0, 0.1)], 10)
