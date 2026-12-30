extends RefCounted
## What one sees in the Flagon's taproom (VoxelCraft._tavern_hall in journeys whose rooms are set out): every board, stone, cask and
## mug of it, drawn with FineCraft over the voxels, which stay in the volume as the body one walks against and the audit measures.
## A captain's house: her ship on the mantel, a drowned flagon on the board over it, oars, a bell, keys on hooks, what is owed on a slate.
## Coordinates are the pen's (x -92..91, z -68..67, the floor at 1, the joists from 52, the boards over them at 56).

const FineCraft := preload("res://world/grammar/fine_craft.gd")
const S := 1.0 / 16.0
const STONE := 2.0
const CLOTH := 7.0
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK              # +z, to the street
const W0 := -92.5
const E0 := 91.5
const N0 := -68.5
const F0 := 67.5
const TOP := 56.0

const ROLES := {
	"floor": ["#6d4a2c", "#785333", "#60402a", "#7f5a38", "#694a34"],  # theme-lint: ok (house stuff)
	"ceil": ["#4e3724", "#573e29", "#46301f"],  # theme-lint: ok (house stuff)
	"beam": ["#46301e", "#3d2a1b", "#503824"],  # theme-lint: ok (house stuff)
	"board": ["#6a4526", "#75502f", "#5d3c22"],  # theme-lint: ok (house stuff)
	"table": ["#80552f", "#8b6038", "#744b2a"],  # theme-lint: ok (house stuff)
	"bar": ["#5a3520", "#64402a", "#512f1c"],  # theme-lint: ok (house stuff)
	"stave": ["#84582f", "#75491f", "#946738", "#6a4526", "#7d5030"],  # theme-lint: ok (house stuff)
	"plaster": ["#b9a07a"],  # theme-lint: ok (house stuff)
	"stone": ["#857a6b", "#766c5e", "#92887a", "#6b6358", "#8a7a64"],  # theme-lint: ok (house stuff)
	"mortar": ["#40382f", "#4a4137"],  # theme-lint: ok (house stuff)
	"dark": ["#120d09"],  # theme-lint: ok (house stuff)
	"wrought": ["#2c2a29", "#383534"],  # theme-lint: ok (house stuff)
	"plate": ["#9a958a", "#868176"],  # theme-lint: ok (house stuff)
	"copper": ["#a4623a", "#8c4f2c"],  # theme-lint: ok (house stuff)
	"bell": ["#b98f40", "#a07a34"],  # theme-lint: ok (house stuff)
	"wax": ["#e6d9b4", "#d8c89c"],  # theme-lint: ok (house stuff)
	"flame": ["#ff9a38"],  # theme-lint: ok (house stuff)
	"coal": ["#ff6a1c", "#d8480e"],  # theme-lint: ok (house stuff)
	"green": ["#2f5a34", "#3c6b3a"],  # theme-lint: ok (house stuff)
	"brown": ["#5a3216", "#6b3d1b"],  # theme-lint: ok (house stuff)
	"blue": ["#2c4a78", "#365a86"],  # theme-lint: ok (house stuff)
	"plum": ["#5c2c52", "#6d3560"],  # theme-lint: ok (house stuff)
	"amber": ["#b06a1e", "#c47c28"],  # theme-lint: ok (house stuff)
	"jar": ["#a08763", "#8c7350"],  # theme-lint: ok (house stuff)
	"cork": ["#b08e60"],  # theme-lint: ok (house stuff)
	"linen": ["#d2c4a2", "#bfb08c"],  # theme-lint: ok (house stuff)
	"madder": ["#7c2a20", "#6b221a"],  # theme-lint: ok (house stuff)
	"woad": ["#2f3f60", "#273552"],  # theme-lint: ok (house stuff)
	"weld": ["#b08a3e"],  # theme-lint: ok (house stuff)
	"moss": ["#4c5a34", "#414e2c"],  # theme-lint: ok (house stuff)
	"russet": ["#7a4a2c", "#6b3f25"],  # theme-lint: ok (house stuff)
	"cord": ["#8c7348"],  # theme-lint: ok (house stuff)
	"herb": ["#56683a", "#66783f", "#495a34"],  # theme-lint: ok (house stuff)
	"lavender": ["#6c5f86", "#5b6a48"],  # theme-lint: ok (house stuff)
	"leather": ["#4a2c1a"],  # theme-lint: ok (house stuff)
	"page": ["#ddd0ac", "#d2c49e"],  # theme-lint: ok (house stuff)
	"ink": ["#3a3028"],  # theme-lint: ok (house stuff)
	"chalk": ["#c9c4b8"],  # theme-lint: ok (house stuff)
	"slate": ["#26282b"],  # theme-lint: ok (house stuff)
	"sea": ["#345a5e", "#3f6a6a"],  # theme-lint: ok (house stuff)
	"sky": ["#a9b3a4"],  # theme-lint: ok (house stuff)
	"scale": ["#5a6844", "#6b7850"],  # theme-lint: ok (house stuff)
	"onion": ["#a86a38", "#b98048"],  # theme-lint: ok (house stuff)
	"ash": ["#6a635b"],  # theme-lint: ok (house stuff)
	"bark": ["#4a3626", "#5a4330"],  # theme-lint: ok (house stuff)
	"cut": ["#b08c5a", "#a37e4e"],  # theme-lint: ok (house stuff)
}
const KINDS := {"plaster": 2.0, "stone": 2.0, "mortar": 2.0, "slate": 2.0, "jar": 2.0, "ash": 2.0, "dark": 2.0,
	"wrought": 4.0, "plate": 4.0, "copper": 4.0, "bell": 4.0, "green": 5.0, "brown": 5.0, "blue": 5.0, "plum": 5.0, "amber": 5.0,  # theme-lint: ok (a stuff to draw in)
	"wax": 8.0, "page": 7.0, "linen": 7.0, "madder": 7.0, "woad": 7.0, "weld": 7.0, "moss": 7.0, "russet": 7.0, "cord": 7.0,
	"herb": 1.0, "lavender": 1.0, "scale": 8.0, "onion": 8.0, "leather": 7.0}
## [centre along the wall] of the windows, 15 wide from 18 to 41 (VoxelCraft._tavern_hall).
const WIN := {"front": [-64.0, -40.0, 28.0, 52.0], "west": [-44.0, 20.0], "east": [-44.0, 20.0], "back": [40.0]}

var k := FineCraft.new()
var tables: Array[Vector3] = []
var at_board := false                   # rooms 2: the benches stand at their tables (VoxelCraft._taproom)
var _day := PackedFloat32Array()        # how much of the sky comes in, in cells of four voxels over the floor (_day_in)


## Draws the room into `p` (a VoxelCraft.Pen whose furniture is laid): p.shown is the volume without what is drawn here, p.fine the rest.
static func dress(p: Object, tables_at: Array[Vector3], near := false) -> void:
	var me := new()
	me.at_board = near
	me.tables = tables_at
	me._go(p)


func _go(p: Object) -> void:
	_stack(p)
	p.call(&"footing")
	var vol: VoxelVolume = p.get(&"vol")
	var shown := VoxelVolume.new()
	shown.create(vol.get_size())
	(p.get(&"pal") as VoxelPalette).apply_to(shown)
	shown.set_data(vol.get_data())
	var c := Vector3i(int(p.get(&"cx")), int(p.get(&"gy")), int(p.get(&"cz")))
	shown.fill_box(c + Vector3i(-92, 0, -68), c + Vector3i(91, 0, 67), 0)
	shown.fill_box(c + Vector3i(-92, 1, -68), c + Vector3i(91, 55, 67), 0)
	shown.fill_box(c + Vector3i(-92, 56, -40), c + Vector3i(-77, 59, 30), 0)
	p.set(&"shown", shown)
	k.set_roles(ROLES, KINDS)
	_day_in()
	_openings()
	k.tint = _grime
	k.uneven = 0.045
	_floor()
	_walls()
	_ceiling()
	_front()
	_back_wall()
	_lamps()
	k.casts(true)                                        # what stands in the room throws its lamps' shadows; its shell and the lamps' own cages do not
	_hearth()
	_stair()
	_bar()
	_casks()
	for t in tables.size():
		_table(tables[t], t)
	_settle()
	_door()
	for t2: Vector3 in tables:
		if t2.z > 0.5:
			_wheel(Vector3(roundf(t2.x * 16.0), 46.0, roundf(t2.y * 16.0)))
	k.casts(false)
	_light(p)
	p.set(&"fine", k)


## The one new thing with a body: split logs stacked in the corner of the chimney breast.
func _stack(p: Object) -> void:
	var pal: VoxelPalette = p.get(&"pal")
	p.call(&"fill", int((pal.groups[&"trunk"] as Array)[0]), 28, 1, -67, 38, 8, -62)


## Smoke over the fire and under the boards, damp and boots at the foot of the walls, feet on the way from door to bar and fire.
func _grime(p: Vector3, c: Color) -> Color:
	var g := lerpf(1.0, 0.44, smoothstep(18.0, 56.0, _lit_from(p)))
	if p.z < -57.05 and p.y > 24.0:                      # the breast over its fire: a tongue of soot, wider as it climbs
		var plume := absf(p.x + 0.5) / (12.0 + 0.45 * (p.y - 24.0)) + 0.12 * _soft(p.x * 0.23, p.y * 0.16)
		g *= lerpf(0.30, 1.0, smoothstep(0.45, 1.5, plume))
	if p.y > 40.0:
		g *= lerpf(1.0, 0.55, smoothstep(42.0, 56.0, p.y))
	elif p.y < 1.8:
		var walk := minf(_from(p, Vector2(0, 66), Vector2(0, 22)), minf(_from(p, Vector2(0, 22), Vector2(42, 10)), minf(_from(p, Vector2(42, 34), Vector2(42, -30)), _from(p, Vector2(-22, 22), Vector2(-22, -46)))))
		g *= lerpf(1.13, 0.86, smoothstep(4.0, 26.0, walk))
		var wall := minf(minf(p.x - W0, E0 - p.x), minf(p.z - N0, F0 - p.z))
		g *= lerpf(0.55, 1.0, smoothstep(0.0, 11.0, wall))
		g *= _under(p)
	elif p.y < 16.0 and (p.x < W0 + 2.0 or p.x > E0 - 2.0 or p.z < N0 + 2.0 or p.z > F0 - 2.0):
		g *= lerpf(0.80, 1.0, smoothstep(1.0, 16.0, p.y))
	var cell := clampi(int((p.z - N0) * 0.25), 0, 33) * 46 + clampi(int((p.x - W0) * 0.25), 0, 45)
	return Color(c.r * g, c.g * g, c.b * g, c.a + _day[cell])


## The windows and the open door, for the day that comes in at them.
func _openings() -> void:
	for w: float in WIN["front"]:
		k.panes.append([Vector3(w, 29.5, F0), -Z, 7.5, 11.5])
	for w2: float in WIN["back"]:
		k.panes.append([Vector3(w2, 29.5, N0), Z, 7.5, 11.5])
	for w3: float in WIN["west"]:
		k.panes.append([Vector3(W0, 29.5, w3), X, 7.5, 11.5])
	for w4: float in WIN["east"]:
		k.panes.append([Vector3(E0, 29.5, w4), -X, 7.5, 11.5])
	k.panes.append([Vector3(-0.5, 26.0, F0), -Z, 11.0, 15.0])


## By day the room is lit from its windows and the door: near them more of the sky counts, never so much that rain or snow would (0.45).
func _day_in() -> void:
	var from: Array[Vector2] = [Vector2(0.0, F0)]
	for w: float in WIN["front"]:
		from.append(Vector2(w, F0))
	for w2: float in WIN["back"]:
		from.append(Vector2(w2, N0))
	for w3: float in WIN["west"]:
		from.append(Vector2(W0, w3))
	for w4: float in WIN["east"]:
		from.append(Vector2(E0, w4))
	_day.resize(34 * 46)
	for iz in 34:
		for ix in 46:
			var at := Vector2(W0 + 4.0 * float(ix) + 2.0, N0 + 4.0 * float(iz) + 2.0)
			var sum := 0.0
			for q: Vector2 in from:
				sum += exp(-at.distance_to(q) / 24.0)
			_day[iz * 46 + ix] = 0.26 * minf(sum, 1.0)


## How far from the nearest flame, along the floor: the lamps over the tables and the bar, and the fire.
func _lit_from(p: Vector3) -> float:
	var d := Vector2(p.x, p.z + 60.0).length() - 14.0
	for t: Vector3 in tables:
		d = minf(d, Vector2(p.x - t.x * 16.0, p.z - t.y * 16.0).length())
	return maxf(minf(d, Vector2(p.x - 64.0, p.z).length()), 0.0)


## The shade that lies under a table, a bench, the settle and before the foot of the bar.
func _under(p: Vector3) -> float:
	var g := 1.0
	for t: Vector3 in tables:
		var q := Vector2(p.x - t.x * 16.0, p.z - t.y * 16.0)
		if t.z > 0.5:
			q = Vector2(q.y, q.x)
		g *= lerpf(0.50, 1.0, smoothstep(-2.0, 3.0, _off(q, 19.0, 6.4)))
		for b: float in [-13.0, 13.0]:
			g *= lerpf(0.60, 1.0, smoothstep(-1.5, 2.0, _off(q - Vector2(0.0, b), 20.0, 2.4)))
	return g * lerpf(0.55, 1.0, smoothstep(-1.0, 4.0, _off(Vector2(p.x - 48.0, p.z + 46.5), 3.0, 10.0)))


## How far `q` is from a rectangle of these half sides round zero (less than nothing inside it).
static func _off(q: Vector2, hx: float, hz: float) -> float:
	var d := Vector2(absf(q.x) - hx, absf(q.y) - hz)
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0)


static func _from(p: Vector3, a: Vector2, b: Vector2) -> float:
	var q := Vector2(p.x, p.z)
	return q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b))


# ------------------------------------------------------------------ the shell

func _floor() -> void:
	k.plain("dark", Vector3(W0, 0.3, N0), Vector3(E0, 0.3, N0), Vector3(E0, 0.3, F0), Vector3(W0, 0.3, F0), U)
	for zone: Array in [[-92.5, -76.5, 2, 49.5, 67.5], [-92.5, -76.5, 2, -68.5, -40.6], [-76.5, -26.5, 8, -68.5, 67.5], [-26.5, 25.5, 8, -49.5, 67.5], [25.5, 91.5, 10, -68.5, 67.5]]:
		var n := int(zone[2])
		var wide := (float(zone[1]) - float(zone[0])) / float(n)
		for i in n:
			var x := float(zone[0]) + wide * (float(i) + 0.5)
			var z := float(zone[3])
			var end := float(zone[4])
			while z < end - 0.1:
				var long := k.between(34.0, 74.0)
				if end - z - long < 16.0:
					long = end - z
				var lift := k.between(-0.06, 0.05)
				k.bar("floor", Vector3(x, 0.6 + lift, z + 0.12), Vector3(x, 0.6 + lift, z + long - 0.12), U, wide * 0.5 - 0.13, 0.4, {"top": true, "segs": maxi(2, roundi(long / 9.0)), "strips": 4, "edge": 0.16})
				for ez: float in [z + 1.3, z + long - 1.3]:
					for ex: float in [-1.6, 1.6]:
						k.turned("wrought", Vector3(x + ex, 0.98 + lift, ez), U, [Vector2(0.24, 0.0), Vector2(0.0, 0.08)], 5)  # theme-lint: ok (a stuff to draw in)
				z += long
	# the hearth's own flags, swept and burnt
	for hx in 5:
		k.block("stone", Vector3(0, 0.45, 0), X, Z, U, -26.5 + 10.4 * float(hx) + 0.15, -57.5, -26.5 + 10.4 * float(hx + 1) - 0.15, -49.65, 0.6, 0.35, k.rnd(), 0.72)
	# a runner from the door to the tables: madder, a woad border, a weld line, its ends unpicked
	_rug(Vector3(0, 1.14, 41), 8.5, 18.0, "madder", "woad")


func _rug(c: Vector3, hw: float, hl: float, field: String, edge: String) -> void:
	var xs: Array[float] = [-hw, -hw + 1.6, -hw + 2.2, 0.0, hw - 2.2, hw - 1.6, hw]
	var n := roundi(hl)
	for i in n:
		var z0 := lerpf(-hl, hl, float(i) / float(n))
		var z1 := lerpf(-hl, hl, float(i + 1) / float(n))
		for j in 6:
			var rim := i == 0 or i == n - 1
			var line := i == 1 or i == n - 2 or j == 1 or j == 4
			var role := edge if rim or j == 0 or j == 5 else ("weld" if line else field)
			var g := k.between(0.92, 1.06)
			k.plain(role, c + Vector3(xs[j], 0, z0), c + Vector3(xs[j + 1], 0, z0), c + Vector3(xs[j + 1], 0, z1), c + Vector3(xs[j], 0, z1), U, 0.0, g)
		if i > 2 and i < n - 3 and posmod(i, 4) == 1:             # a row of lozenges down its middle
			var m := c + Vector3(0, 0.05, z1)
			k.plain("weld", m + Vector3(-2.6, 0, 0), m + Vector3(0, 0, -1.7), m + Vector3(2.6, 0, 0), m + Vector3(0, 0, 1.7), U)
			k.plain("woad", m + Vector3(-1.4, 0.04, 0), m + Vector3(0, 0.04, -0.9), m + Vector3(1.4, 0.04, 0), m + Vector3(0, 0.04, 0.9), U)
	for s: float in [-1.0, 1.0]:
		for f in 17:
			var x := lerpf(-hw + 0.4, hw - 0.4, float(f) / 16.0)
			var tip := s * (hl + k.between(0.9, 1.5))
			k.plain("linen", c + Vector3(x - 0.2, 0, s * hl), c + Vector3(x + 0.2, 0, s * hl), c + Vector3(x + 0.15, -0.05, tip), c + Vector3(x - 0.1, -0.05, tip), U, 0.6, 0.8)


func _walls() -> void:
	_wall(Vector3(0, 0, F0), X, -Z, W0, E0, WIN["front"], [-91.0, -76.0, -52.0, -28.0, -15.0, 14.5, 40.0, 64.0, 80.0, 90.0], Rect2(-12.5, 1.0, 24.0, 41.0), [[-90.0, 1.0]])
	_wall(Vector3(0, 0, N0), X, Z, W0, E0, WIN["back"], [-91.0, -72.0, -50.0, -28.0, 27.5, 52.0, 74.0, 90.0], Rect2(-26.5, 1.0, 52.0, 55.0), [[89.0, -1.0]])
	_wall(Vector3(W0, 0, 0), Z, X, N0, F0, WIN["west"], [-67.0, -56.0, -32.0, -12.0, 8.0, 32.0, 50.0, 66.0], Rect2(), [[65.0, -1.0]])
	_wall(Vector3(E0, 0, 0), Z, -X, N0, F0, WIN["east"], [-67.0, -56.0, -32.0, -8.0, 8.5, 32.0, 65.0], Rect2(), [])


## One wall: a footing of field stone, a sill beam on it, posts, a rail under the joists, braces, and lime between them, laid by hand and gone
## yellow with smoke. `o` is a point of its face, `u` along it, `n` into the room.
func _wall(o: Vector3, u: Vector3, n: Vector3, u0: float, u1: float, wins: Array, posts: Array, hole: Rect2, braces: Array) -> void:
	var holes: Array[Rect2] = []
	for w: float in wins:
		holes.append(Rect2(w - 7.5, 18.0, 15.0, 23.0))
	if hole.size.x > 0.0:
		holes.append(hole)
	var runs: Array[Vector2] = [Vector2(u0, u1)]
	if hole.size.x > 0.0:
		runs = [Vector2(u0, hole.position.x), Vector2(hole.end.x, u1)]
	for r: Vector2 in runs:
		k.masonry("stone", o, u, U, n, r.x, 1.0, r.y, 11.0, 4.6, 0.86)
		k.bar("beam", o + u * r.x + U * 12.2 + n * 0.5, o + u * r.y + U * 12.2 + n * 0.5, n, 1.3, 1.1, {"segs": 6, "wob": 0.12, "no_ends": true})
		k.bar("beam", o + u * r.x + U * 47.4 + n * 0.4, o + u * r.y + U * 47.4 + n * 0.4, n, 1.4, 1.0, {"segs": 6, "wob": 0.12, "no_ends": true})
	for pu: float in posts:
		k.bar("beam", o + u * pu + U * 13.4 + n * 0.45, o + u * pu + U * TOP + n * 0.45, n, 1.7, 1.15, {"segs": 4, "wob": 0.18, "no_ends": true})
	for b: Array in braces:
		var foot := float(b[0])
		k.bar("beam", o + u * foot + U * 15.0 + n * 0.3, o + u * (foot + float(b[1]) * 13.0) + U * 46.5 + n * 0.3, n, 1.3, 0.8, {"segs": 3, "wob": 0.2, "no_ends": true})
	# the lime: a grid whose lines run along every opening, each corner of it a little lighter or darker
	var us: Array[float] = [u0, u1]
	var vs: Array[float] = [13.0, 18.0, 23.0, 29.0, 35.0, 41.0, 46.0, 51.0, TOP]
	var x := u0 + 6.0
	while x < u1 - 3.0:
		us.append(x)
		x += 6.0
	for h: Rect2 in holes:
		us.append(h.position.x)
		us.append(h.end.x)
	us.sort()
	var away := n * 0.1
	var face := func(a: float, b: float) -> Color:
		var t := _soft(a * 0.11 + o.x + o.z, b * 0.13) * 0.24 + _soft(a * 0.5, b * 0.5 + 40.0) * 0.08
		var c := k.col("plaster", 0.0, 0.84 + t)
		var warm := smoothstep(0.15, 0.7, _soft(a * 0.07 + o.z, b * 0.09 + 11.0))                 # where the smoke has cooked it
		var worn := (1.0 - smoothstep(1.0, 5.0, absf(b - 21.0))) * smoothstep(-0.35, 0.5, _soft(a * 0.16 + 5.0, o.x + o.z))      # shoulders and wet cloaks
		var g := lerpf(1.0, 0.80, worn)
		return Color(c.r * g * lerpf(1.0, 0.97, warm), c.g * g * lerpf(0.97, 1.0, t * 3.0) * lerpf(1.0, 0.89, warm), c.b * g * lerpf(0.88, 1.0, t * 3.0) * lerpf(1.0, 0.72, warm), c.a)
	for i in range(1, us.size()):
		if us[i] - us[i - 1] < 0.05:
			continue
		for j in range(1, vs.size()):
			var mid := Vector2((us[i] + us[i - 1]) * 0.5, (vs[j] + vs[j - 1]) * 0.5)
			var open := false
			for h2: Rect2 in holes:
				open = open or h2.has_point(mid)
			if open:
				continue
			k.quad(o + away + u * us[i - 1] + U * vs[j - 1], o + away + u * us[i] + U * vs[j - 1], o + away + u * us[i] + U * vs[j], o + away + u * us[i - 1] + U * vs[j], n,
				face.call(us[i - 1], vs[j - 1]), face.call(us[i], vs[j - 1]), face.call(us[i], vs[j]), face.call(us[i - 1], vs[j]), STONE)
	for w2: float in wins:                                     # casings, a sill deep enough for a pot
		for s: float in [-1.0, 1.0]:
			k.bar("beam", o + u * (w2 + s * 8.1) + U * 17.0 + n * 0.3, o + u * (w2 + s * 8.1) + U * 42.4 + n * 0.3, n, 0.9, 0.8, {"no_ends": true})
		k.bar("beam", o + u * (w2 - 9.4) + U * 42.0 + n * 0.5, o + u * (w2 + 9.4) + U * 42.0 + n * 0.5, n, 1.1, 1.0)
		k.bar("board", o + u * (w2 - 9.6) + U * 17.2 + n * 0.9, o + u * (w2 + 9.6) + U * 17.2 + n * 0.9, U, 1.7, 0.7)
	for pi in range(1, posts.size()):                            # a crack in every other field that has no window
		var room := float(posts[pi]) - float(posts[pi - 1])
		var cu := lerpf(float(posts[pi - 1]), float(posts[pi]), k.between(0.35, 0.65))
		var free := room > 11.0 and posmod(pi, 2) == 0
		for h4: Rect2 in holes:
			free = free and not h4.grow(5.0).has_point(Vector2(cu, clampf(30.0, h4.position.y, h4.end.y)))
		if not free:
			continue
		var cv := 46.0
		var lean := k.between(-0.4, 0.4)
		for st in 7:
			var nu := cu + lean * 2.4 + k.between(-1.1, 1.1)
			var nv := cv - k.between(1.8, 3.4)
			var thin := 0.17 * (1.0 - float(st) / 8.0)
			k.plain("mortar", o + n * 0.13 + u * (cu - thin) + U * cv, o + n * 0.13 + u * (cu + thin) + U * cv, o + n * 0.13 + u * (nu + thin) + U * nv, o + n * 0.13 + u * (nu - thin) + U * nv, n, 0.0, 1.5)
			cu = nu
			cv = nv
	# where the lime came down, the stones behind it
	for fall in 2:
		var at := Vector2(posts[1 + fall * 3] + 8.0, k.between(26.0, 34.0))
		var clear := true
		for h3: Rect2 in holes:
			clear = clear and not h3.grow(7.0).has_point(at)
		if not clear:
			continue
		for row in 4:
			var span := 5.5 * sqrt(1.0 - pow((float(row) - 1.5) / 2.2, 2.0))
			var bx := -span + k.between(-1.0, 1.0)
			while bx < span:
				var bw := k.between(2.4, 4.4)
				k.block("stone", o + away, u, U, n, at.x + bx, at.y + float(row) * 2.5, at.x + bx + bw - 0.25, at.y + float(row) * 2.5 + 2.25, 0.22, 0.25, k.rnd(), 0.8)
				bx += bw


## Soft noise between -1 and 1.
static func _soft(x: float, y: float) -> float:
	var ix := floori(x)
	var iy := floori(y)
	var fx := smoothstep(0.0, 1.0, x - float(ix))
	var fy := smoothstep(0.0, 1.0, y - float(iy))
	var a := lerpf(VoxelVolume.hash3(ix, iy, 88), VoxelVolume.hash3(ix + 1, iy, 88), fx)
	var b := lerpf(VoxelVolume.hash3(ix, iy + 1, 88), VoxelVolume.hash3(ix + 1, iy + 1, 88), fx)
	return lerpf(a, b, fy) * 2.0 - 1.0


func _ceiling() -> void:
	var down := -U
	var z := N0
	while z < F0 - 0.1:                                          # the loft's boards from below, across the joists
		var wide := minf(k.between(5.6, 7.4), F0 - z)
		if F0 - z - wide < 3.0:
			wide = F0 - z
		var in_well := z + wide > -40.5 and z < 30.5
		var x := -76.5 if in_well else W0
		while x < E0 - 0.1:
			var long := k.between(40.0, 80.0)
			if E0 - x - long < 18.0:
				long = E0 - x
			k.bar("ceil", Vector3(x + 0.08, TOP + 0.3, z + wide * 0.5), Vector3(x + long - 0.08, TOP + 0.3, z + wide * 0.5), down, wide * 0.5 - 0.1, 0.4, {"top": true, "segs": 3, "strips": 3, "edge": 0.18})
			x += long
		z += wide
	for jx in range(-88, 92, 16):
		var at := float(jx) + 1.0
		var parts: Array[Vector2] = [Vector2(N0, F0)]
		if jx == -88:
			parts = [Vector2(N0, -40.5), Vector2(30.5, F0)]
		for part: Vector2 in parts:
			k.bar("beam", Vector3(at, 54.0, part.x), Vector3(at, 54.0, part.y), down, 1.7, 2.0, {"segs": 8, "wob": 0.16, "strips": 4, "edge": 0.45, "no_ends": true})
	# the well's own edge: a trimmer on two sides
	k.bar("beam", Vector3(-76.2, 54.0, -40.5), Vector3(-76.2, 54.0, 30.5), down, 1.0, 2.0, {"segs": 4, "no_ends": true})
	k.bar("beam", Vector3(W0, 54.0, 31.2), Vector3(-76.0, 54.0, 31.2), down, 1.0, 2.0, {"no_ends": true})
	k.bar("beam", Vector3(W0, 54.0, -41.2), Vector3(-76.0, 54.0, -41.2), down, 1.0, 2.0, {"no_ends": true})
	for y: float in [56.0, 57.9]:                                # the floor's edge round the well
		k.plain("ceil", Vector3(-76.6, y, -40.5), Vector3(-76.6, y, 30.5), Vector3(-76.6, y + 1.9, 30.5), Vector3(-76.6, y + 1.9, -40.5), -X, 0.5)
		k.plain("ceil", Vector3(W0, y, 30.6), Vector3(-76.5, y, 30.6), Vector3(-76.5, y + 1.9, 30.6), Vector3(W0, y + 1.9, 30.6), -Z, 0.5)
		k.plain("ceil", Vector3(W0, y, -40.6), Vector3(-76.5, y, -40.6), Vector3(-76.5, y + 1.9, -40.6), Vector3(W0, y + 1.9, -40.6), Z, 0.5)


# ------------------------------------------------------------------ fire

func _hearth() -> void:
	var front := Vector3(0, 0, -57.5)
	k.masonry("stone", front, X, U, Z, -26.5, 1.0, 25.5, TOP, 5.4, 1.0, Rect2(-16.5, 1.0, 32.0, 28.0))
	k.masonry("stone", Vector3(-26.5, 0, 0), Z, U, -X, N0, 1.0, -57.5, TOP, 5.4, 0.9)
	k.masonry("stone", Vector3(25.5, 0, 0), Z, U, X, N0, 1.0, -57.5, TOP, 5.4, 0.9)
	# the firebox, black at the back
	k.masonry("stone", Vector3(-16.5, 0, 0), Z, U, X, -67.5, 1.0, -57.5, 29.0, 5.6, 0.34)
	k.masonry("stone", Vector3(15.5, 0, 0), Z, U, -X, -67.5, 1.0, -57.5, 29.0, 5.6, 0.34)
	k.masonry("stone", Vector3(0, 0, -67.5), X, U, Z, -16.5, 1.0, 15.5, 29.0, 5.6, 0.22)
	k.plain("dark", Vector3(-16.5, 29, -67.5), Vector3(15.5, 29, -67.5), Vector3(15.5, 29, -57.5), Vector3(-16.5, 29, -57.5), -U)
	k.plain("ash", Vector3(-16.5, 1.05, -67.5), Vector3(15.5, 1.05, -67.5), Vector3(15.5, 1.05, -57.5), Vector3(-16.5, 1.05, -57.5), U, 0.0, 0.6)
	k.bar("beam", Vector3(-29, 30.6, -57.0), Vector3(28, 30.6, -57.0), U, 2.4, 1.6, {"segs": 6, "wob": 0.14, "strips": 4, "edge": 0.5})
	k.bar("board", Vector3(-30, 32.7, -56.8), Vector3(29, 32.7, -56.8), U, 3.0, 0.5, {"strips": 3})
	# andirons, logs across them, the coals under
	for ax: float in [-8.0, 7.0]:
		k.rod("wrought", [Vector3(ax, 1, -58.6), Vector3(ax, 7.0, -58.6)], 0.45)  # theme-lint: ok (a stuff to draw in)
		k.rod("wrought", [Vector3(ax, 2.6, -58.6), Vector3(ax, 2.6, -65)], 0.4)  # theme-lint: ok (a stuff to draw in)
		k.turned("wrought", Vector3(ax, 7.0, -58.6), U, [Vector2(0.0, 0.0), Vector2(0.8, 0.6), Vector2(0.8, 1.1), Vector2(0.0, 1.7)], 6)  # theme-lint: ok (a stuff to draw in)
	for l: Array in [[-11.0, 3.6, -62.6, 10.0, 3.5, -63.2, 1.4], [-10.0, 3.6, -60.4, 9.0, 3.8, -60.0, 1.2], [-7.0, 6.0, -61.9, 7.5, 5.6, -61.0, 1.15]]:
		var from := Vector3(float(l[0]), float(l[1]), float(l[2]))
		var to := Vector3(float(l[3]), float(l[4]), float(l[5]))
		_log(from, to, float(l[6]), 0.4)
	for c in 26:
		var p := Vector3(k.between(-10.5, 9.5), 1.0, k.between(-64.5, -59.2))
		var r := k.between(0.45, 0.95)
		k.turned("coal" if c < 19 else "dark", p, U, [Vector2(r, 0.0), Vector2(r * 0.8, r * 0.9), Vector2(0.0, r * 1.2)], 5, 0.2, -1.0, 1.0, c < 19)
	# the kettle on its crane
	k.rod("wrought", [Vector3(-15.8, 25.5, -61.5), Vector3(4.0, 25.5, -61.5)], 0.45)  # theme-lint: ok (a stuff to draw in)
	k.rod("wrought", [Vector3(-15.8, 12.0, -61.5), Vector3(-6.0, 25.2, -61.5)], 0.35)  # theme-lint: ok (a stuff to draw in)
	k.rod("wrought", [Vector3(0, 25.4, -61.5), Vector3(0, 19.5, -61.5)], 0.22)  # theme-lint: ok (a stuff to draw in)
	k.hoop("wrought", Vector3(0, 16.9, -61.5), Z, 3.0, 0.2, 10)  # theme-lint: ok (a stuff to draw in)
	k.turned("wrought", Vector3(0, 11.9, -61.5), U, [Vector2(0.0, 0.0), Vector2(2.4, 0.4), Vector2(3.5, 2.0), Vector2(3.4, 4.0), Vector2(2.9, 4.8), Vector2(3.2, 5.2), Vector2(2.7, 5.2), Vector2(2.6, 4.4), Vector2(0.0, 4.4)], 12)  # theme-lint: ok (a stuff to draw in)
	# the shovel and the poker against the breast
	k.rod("wrought", [Vector3(18.4, 1, -55.6), Vector3(19.4, 17, -57.0)], 0.28)  # theme-lint: ok (a stuff to draw in)
	k.rod("wrought", [Vector3(21.0, 3.2, -55.6), Vector3(21.6, 18, -57.0)], 0.26)  # theme-lint: ok (a stuff to draw in)
	k.block("wrought", Vector3(21.0, 0, -55.5), X, U, Z, -1.3, 1.0, 1.3, 4.0, 0.25, 0.15, 0.6)  # theme-lint: ok (a stuff to draw in)
	_sign()
	_mantel()
	# split logs in the corner, bark down, their faces to the room
	for row in 3:
		for i in 4 - posmod(row, 2):
			var lx := 29.4 + 2.75 * float(i) + (1.4 if posmod(row, 2) == 1 else 0.0)
			_log(Vector3(lx, 2.3 + 2.4 * float(row), -67.6), Vector3(lx + k.between(-0.3, 0.3), 2.3 + 2.4 * float(row), -61.0 + k.between(-0.6, 0.7)), 1.3, 0.85)


func _log(a: Vector3, b: Vector3, r: float, gain: float) -> void:
	var long := a.distance_to(b)
	k.turned("bark", a, b - a, [Vector2(r * 0.96, 0.0), Vector2(r, long * 0.4), Vector2(r * 0.92, long)], 8, 0.16, -1.0, gain)
	for e: Array in [[a, a - b], [b, b - a]]:
		k.turned("cut", e[0], e[1], [Vector2(r * 0.95, 0.0), Vector2(r * 0.7, 0.05), Vector2(0.0, 0.1)], 8, 0.09, -1.0, gain)


## The house's own board over the mantel: a pewter flagon sunk to its lid in a painted sea.
func _sign() -> void:
	var o := Vector3(0, 0, -57.2)
	k.block("sky", o, X, U, Z, -11.0, 35.5, 10.0, 50.5, 0.5, 0.2, 0.0, 0.9)
	for s: Array in [[-11.6, 35.0, 10.6, 35.0], [-11.6, 51.0, 10.6, 51.0], [-11.4, 35.0, -11.4, 51.0], [10.4, 35.0, 10.4, 51.0]]:
		k.bar("beam", Vector3(float(s[0]), float(s[1]), -56.6), Vector3(float(s[2]), float(s[3]), -56.6), Z, 0.8, 0.8)
	k.turned("plate", Vector3(-1.5, 38.0, -57.2), U, [Vector2(2.4, 0.0), Vector2(2.1, 6.0), Vector2(2.5, 7.2), Vector2(2.2, 7.8), Vector2(0.9, 9.0), Vector2(0.45, 10.4), Vector2(0.0, 10.6)], 12, 0.1, 0.2, 0.85)
	k.rod("plate", [Vector3(0.4, 40.6, -56.4), Vector3(3.2, 41.4, -56.3), Vector3(3.2, 44.0, -56.3), Vector3(0.6, 45.2, -56.4)], 0.42, 5, 0.85)
	for w in 3:
		var y := 34.8 + 1.9 * float(w)
		var z := -54.7 + 0.3 * float(2 - w)
		for i in 10:
			var x0 := lerpf(-10.6, 9.6, float(i) / 10.0)
			var x1 := lerpf(-10.6, 9.6, float(i + 1) / 10.0)
			var h0 := y + 2.2 + (0.9 if posmod(i + w, 2) == 0 else 0.0)
			var h1 := y + 2.2 + (0.9 if posmod(i + 1 + w, 2) == 0 else 0.0)
			k.plain("sea", Vector3(x0, 35.8, z), Vector3(x1, 35.8, z), Vector3(x1, h1, z), Vector3(x0, h0, z), Z, 0.7 if w == 1 else 0.1, 0.8 + 0.16 * float(2 - w))
	# two boar spears, one each side of it
	for sx: float in [-1.0, 1.0]:
		var foot := Vector3(-0.5 + sx * 23.0, 35.0, -56.4)
		var head := Vector3(-0.5 + sx * 13.6, 51.5, -56.4)
		k.rod("board", [foot, head], 0.5, 6)
		var d := (head - foot).normalized()
		k.turned("plate", head - d * 0.4, d, [Vector2(0.55, 0.0), Vector2(1.3, 1.0), Vector2(0.9, 2.6), Vector2(0.0, 4.6)], 4, 0.1)


func _mantel() -> void:
	var y := 33.2
	k.candle(Vector3(-26.0, y, -55.6), 3.4)
	k.candle(Vector3(-22.6, y, -56.6), 2.2)
	k.candle(Vector3(24.6, y, -55.8), 2.8)
	k.mug(Vector3(-18.0, y, -55.6), "plate", 0.6)
	k.bottle(Vector3(-14.2, y, -56.0), "jar", 3, 0.95)
	k.mug(Vector3(19.6, y, -55.6), "stave", 2.6)
	# her ship: a hull of three strakes, two masts, sails gone brown
	var m := Vector3(11.0, y + 1.3, -55.7)
	for s in 3:
		var r := 1.0 + 0.32 * float(s)
		var long := 4.6 + 0.5 * float(s)
		k.bar("bar" if s < 2 else "weld", m + Vector3(-long, 0.55 * float(s) + 0.3, 0), m + Vector3(long, 0.55 * float(s) + 0.3, 0), U, r, 0.3, {"edge": 0.12, "strips": 1})
	k.bar("bar", m + Vector3(4.6, 1.4, 0), m + Vector3(7.6, 2.6, 0), U, 0.2, 0.2)
	for mast: Array in [[-1.4, 9.6, 2.5], [2.4, 7.8, 1.9]]:
		var at := m + Vector3(float(mast[0]), 1.5, 0)
		k.rod("bar", [at, at + U * float(mast[1])], 0.17, 5)
		var w := float(mast[2])
		for sail: Array in [[1.2, 4.6, 1.0], [5.0, 7.4, 0.72]]:
			var lo := at + U * float(sail[0]) * float(mast[1]) / 9.6
			var hi := at + U * float(sail[1]) * float(mast[1]) / 9.6
			var ww := w * float(sail[2])
			for side: Vector3 in [Z, -Z]:
				k.plain("linen", lo + Vector3(-ww, 0, 0.55), lo + Vector3(ww, 0, 0.55), hi + Vector3(ww * 0.8, 0, 0.1), hi + Vector3(-ww * 0.8, 0, 0.1), side, 0.7, 0.85)
	k.bar("beam", m + Vector3(-3, -1.0, 0), m + Vector3(3, -1.0, 0), U, 1.0, 0.35)


# ------------------------------------------------------------------ the stair

func _stair() -> void:
	for i in 15:
		var y := 4.0 * float(i) + 4.0
		var z1 := 49.5 - 6.0 * float(i)
		k.plain("board", Vector3(W0, y - 4.0, z1), Vector3(-76.5, y - 4.0, z1), Vector3(-76.5, y - 0.6, z1), Vector3(W0, y - 0.6, z1), Z, k.rnd(), 0.7)
		k.bar("floor", Vector3(W0, y - 0.45, z1 - 2.7), Vector3(-75.9, y - 0.45, z1 - 2.7), U, 3.4, 0.55, {"strips": 4, "segs": 2})
		# the side: one wide board under each step, a groove between
		if y > 6.0:
			var z0 := z1 - 6.0
			k.plain("dark", Vector3(-76.6, 1, z0), Vector3(-76.6, 1, z1), Vector3(-76.6, y - 1, z1), Vector3(-76.6, y - 1, z0), X)
			var last := 1.0 if not (i in [8, 9, 10]) else 28.0      # the cupboard's place under it
			for h in 2:
				k.block("board", Vector3(-76.55, 0, 0), Z, U, X, z0 + 3.0 * float(h) + 0.1, last, z0 + 3.0 * float(h + 1) - 0.1, minf(y - 1.0, TOP), 0.35, 0.2, k.rnd(), k.between(0.82, 1.0))
	var slope := Vector3(0, 60.0, -86.0) / 90.0
	var foot := Vector3(-75.7, 1.8, 49.0)
	k.bar("beam", foot, foot + slope * 75.0, X, 2.0, 0.7, {"segs": 5, "no_ends": true})
	# the cupboard under it, a cask's bung and a coil of rope kept there
	var c := Vector3(-76.3, 0, 0)
	for b in 3:
		k.block("bar", c, Z, U, X, -16.3 + 6.0 * float(b), 1.6, -16.3 + 6.0 * float(b + 1) - 0.2, 26.8, 0.5, 0.2, k.rnd())
	for y2: float in [6.0, 21.5]:
		k.block("wrought", c + X * 0.5, Z, U, X, -16.0, y2, -4.0, y2 + 1.3, 0.25, 0.1, 0.3)  # theme-lint: ok (a stuff to draw in)
	k.hoop("wrought", c + Vector3(0.95, 14.0, -1.6), X, 0.9, 0.2, 8)  # theme-lint: ok (a stuff to draw in)
	# posts and turned balusters, one rail down to the hand
	k.bar("beam", Vector3(-75.5, 1, 47.0), Vector3(-75.5, 17.4, 47.0), Z, 1.4, 1.4)
	k.turned("beam", Vector3(-75.5, 17.4, 47.0), U, [Vector2(1.7, 0.0), Vector2(1.7, 0.6), Vector2(0.8, 1.0), Vector2(1.5, 2.2), Vector2(1.1, 3.4), Vector2(0.0, 3.8)], 8)
	k.bar("beam", Vector3(-75.5, 1, -39.6), Vector3(-75.5, TOP, -39.6), Z, 1.4, 1.4, {"no_ends": true})
	var r0 := Vector3(-75.6, 15.2, 45.8)
	k.bar("bar", r0, r0 + slope * 66.0, U, 1.0, 0.7, {"segs": 3, "no_ends": true})
	for j in 20:
		var z := 43.5 - 3.0 * float(j)
		var low := 4.2 + (49.0 - z) * 60.0 / 86.0
		var high := 14.7 + (45.8 - z) * 60.0 / 86.0
		if high > TOP + 2.0:
			break
		var h2 := high - low
		k.turned("board", Vector3(-75.6, low - 0.5, z), U, [Vector2(0.55, 0.0), Vector2(0.55, 1.2), Vector2(0.3, 1.7), Vector2(0.62, h2 * 0.38), Vector2(0.3, h2 * 0.75), Vector2(0.5, h2 * 0.85), Vector2(0.5, h2 + 0.6)], 6, 0.08)


# ------------------------------------------------------------------ the bar and what stands behind it

func _panels(o: Vector3, u: Vector3, n: Vector3, u0: float, u1: float, count: int) -> void:
	k.plain("dark", o + u * u0 + U, o + u * u1 + U, o + u * u1 + U * 17.0, o + u * u0 + U * 17.0, n)
	var wide := (u1 - u0) / float(count)
	for y: float in [2.6, 15.6]:
		k.bar("bar", o + u * u0 + U * y + n * 0.2, o + u * u1 + U * y + n * 0.2, n, 1.5, 0.5, {"no_ends": true, "segs": 2})
	for i in count + 1:
		var x := clampf(u0 + wide * float(i), u0 + 1.0, u1 - 1.0)
		k.bar("bar", o + u * x + U * 1.0 + n * 0.25, o + u * x + U * 17.0 + n * 0.25, n, 1.0, 0.5, {"no_ends": true})
	for j in count:
		for h in 2:
			var a := u0 + wide * float(j) + 1.1 + (wide - 2.2) * 0.5 * float(h)
			k.block("board", o, u, U, n, a, 4.0, a + (wide - 2.2) * 0.5 - 0.1, 14.2, 0.4, 0.45, k.rnd(), 0.82)


func _bar() -> void:
	_panels(Vector3(49.5, 0, 0), Z, -X, -18.5, 34.5, 5)
	_panels(Vector3(0, 0, 34.5), X, Z, 49.5, 91.5, 4)
	_panels(Vector3(0, 0, -18.5), X, -Z, 49.5, 56.5, 1)
	_panels(Vector3(56.5, 0, 0), Z, X, -18.5, 29.5, 4)
	_panels(Vector3(0, 0, 29.5), X, -Z, 56.5, 91.5, 3)
	for i in 2:                                                  # its top: two broad planks, rubbed pale where arms lie
		k.bar("table", Vector3(50.0 + 5.0 * float(i), 18.1, -20.5), Vector3(50.0 + 5.0 * float(i), 18.1, 36.5 if i == 0 else 29.0), U, 2.45, 0.9, {"segs": 7, "strips": 5, "edge": 0.5, "gain": 0.9})
		k.bar("table", Vector3(52.6, 18.1, 31.0 + 4.0 * float(i)) if i == 0 else Vector3(47.6, 18.1, 34.6), Vector3(91.5, 18.1, 31.0 + 3.6 * float(i)), U, 1.95, 0.88, {"segs": 6, "strips": 5, "edge": 0.5, "gain": 0.9})
	k.rod("bell", [Vector3(47.9, 4.6, -18.0), Vector3(47.9, 4.6, 34.0)], 0.42, 7, 0.8)
	for z: float in [-14.0, 0.0, 14.0, 30.0]:
		k.rod("bell", [Vector3(49.6, 3.4, z), Vector3(47.9, 4.4, z)], 0.3, 5, 0.8)
	# on it: three mugs drawn and waiting, a cloth, a candle, a dish of coins
	k.mug(Vector3(50.0, 19.0, 1.0), "plate", 3.4, 0.8)
	k.mug(Vector3(50.4, 19.0, 13.0), "stave", 2.4, 0.8)
	k.mug(Vector3(50.0, 19.0, 25.0), "plate", 4.0, 0.8)
	k.candle(Vector3(54.6, 19.0, 9.0), 3.0)
	k.turned("jar", Vector3(54.4, 19.0, 17.6), U, [Vector2(0.9, 0.0), Vector2(1.7, 0.6), Vector2(1.5, 0.6), Vector2(0.0, 0.25)], 9)
	for c in 5:
		k.turned("copper" if c < 3 else "plate", Vector3(54.4 + k.between(-0.8, 0.8), 19.3 + 0.1 * float(c), 17.6 + k.between(-0.8, 0.8)), U, [Vector2(0.4, 0.0), Vector2(0.4, 0.12), Vector2(0.0, 0.12)], 7)  # theme-lint: ok (a stuff to draw in)
	k.plain("linen", Vector3(47.45, 14.4, 5.2), Vector3(47.45, 14.2, 8.4), Vector3(47.6, 19.1, 8.6), Vector3(47.6, 19.1, 5.0), -X, 0.7, 0.8)
	k.plain("linen", Vector3(47.6, 19.12, 5.0), Vector3(47.6, 19.12, 8.6), Vector3(52.4, 19.12, 8.2), Vector3(52.0, 19.12, 5.4), U, 0.0, 0.85)
	# the mead cask on its cradle, a tap over the edge
	for cz: float in [-16.5, -9.5]:
		k.bar("beam", Vector3(48.6, 19.7, cz), Vector3(56.4, 19.7, cz), U, 0.9, 0.7)
	k.cask(Vector3(52.5, 25.0, -19.4), Z, 13.0, 4.9, 1.05)
	k.rod("bell", [Vector3(48.0, 22.6, -12.5), Vector3(46.2, 22.0, -12.5), Vector3(46.0, 20.9, -12.5)], 0.38, 6)
	k.bar("board", Vector3(46.4, 22.2, -13.4), Vector3(46.4, 22.9, -11.6), U, 0.3, 0.3)
	k.mug(Vector3(49.0, 19.0, -5.0), "stave", 5.0, 0.8)
	# the book of what each owes, a quill beside it
	k.book(Vector3(68.5, 19.1, 32.6), X, 4.2, 2.7)
	k.turned("ink", Vector3(75.2, 19.0, 33.4), U, [Vector2(0.8, 0.0), Vector2(0.8, 1.0), Vector2(0.4, 1.4), Vector2(0.0, 1.4)], 7)
	k.rod("linen", [Vector3(75.2, 20.0, 33.4), Vector3(77.4, 25.0, 32.0)], 0.12, 4)
	for f: float in [-1.0, 1.0]:
		k.plain("linen", Vector3(76.0, 21.8, 32.9), Vector3(76.7, 22.0, 32.5), Vector3(77.9, 25.6, 31.7), Vector3(77.1, 24.6, 32.2), Z * f, 0.2)
	k.candle(Vector3(80.0, 19.0, 33.0), 2.4)
	# the rooms' keys on hooks in a small frame, one hook empty
	for zz: float in [21.6, 30.4]:
		k.bar("bar", Vector3(55.6, 19.0, zz), Vector3(55.6, 32.0, zz), X, 0.6, 0.55)
	k.bar("bar", Vector3(55.6, 31.6, 20.6), Vector3(55.6, 31.6, 31.4), X, 0.9, 0.7)
	k.block("board", Vector3(55.5, 0, 0), Z, U, -X, 22.2, 24.6, 29.8, 30.8, 0.3, 0.2, 0.4)
	k.plain("bar", Vector3(55.6, 24.6, 22.2), Vector3(55.6, 24.6, 29.8), Vector3(55.6, 30.8, 29.8), Vector3(55.6, 30.8, 22.2), X)
	for key in 6:
		var kz := 23.4 + 1.06 * float(key)
		k.rod("wrought", [Vector3(55.2, 30.0, kz), Vector3(54.6, 30.0, kz)], 0.12, 4)  # theme-lint: ok (a stuff to draw in)
		if key == 3:
			continue
		k.hoop("plate", Vector3(54.7, 29.4, kz), X, 0.4, 0.11, 7)
		k.rod("plate", [Vector3(54.7, 29.0, kz), Vector3(54.7, 26.8, kz)], 0.12, 4)
		k.plain("plate", Vector3(54.65, 26.8, kz), Vector3(54.65, 26.8, kz + 0.55), Vector3(54.65, 27.5, kz + 0.55), Vector3(54.65, 27.5, kz), -X)
	# the ship's bell and its cord
	k.bar("wrought", Vector3(53, 48, 33), Vector3(53, 52.4, 33), Z, 0.4, 0.4)  # theme-lint: ok (a stuff to draw in)
	k.turned("bell", Vector3(53, 38.4, 33), U, [Vector2(0.0, 1.2), Vector2(2.3, 0.4), Vector2(2.8, 0.0), Vector2(2.7, 0.7), Vector2(1.9, 2.4), Vector2(1.6, 5.4), Vector2(1.0, 6.6), Vector2(0.4, 7.0), Vector2(0.4, 9.8)], 12, 0.05)
	k.rod("cord", [Vector3(53, 39.8, 33), Vector3(53, 35.0, 33)], 0.2, 5)
	k.turned("cord", Vector3(53, 33.4, 33), U, [Vector2(0.0, 0.0), Vector2(0.55, 0.5), Vector2(0.4, 1.7), Vector2(0.0, 1.9)], 6)


func _casks() -> void:
	# racks against the wall: two rows of casks lying, their heads to the room, a shelf of bottles over them
	for x: float in [78.5, 89.0]:
		k.bar("beam", Vector3(x, 2.0, -62.5), Vector3(x, 2.0, 26.5), U, 1.5, 0.95, {"segs": 4})
		k.bar("beam", Vector3(x, 21.0, -34.5), Vector3(x, 21.0, 10.5), U, 1.5, 0.95, {"segs": 3})
	for z: float in [-34.0, -19.5, -4.5, 10.0]:
		k.bar("beam", Vector3(78.0, 1.0, z), Vector3(78.0, 42.0, z), X, 0.9, 0.8, {"no_ends": true})
		k.bar("beam", Vector3(78.0, 35.0, z), Vector3(87.0, 40.4, z), U, 0.7, 0.7)
	for kz in range(-56, 26, 12):
		k.cask(Vector3(77.6, 8.2, float(kz)), X, 12.6, 5.3, k.between(0.8, 1.02))
		_tap(Vector3(78.1, 5.0, float(kz)), posmod(kz, 24) == 4)
	for kz2: int in [-27, -12, 3]:
		k.cask(Vector3(78.0, 27.0, float(kz2)), X, 12.4, 5.1, k.between(0.9, 1.1))
		_tap(Vector3(78.5, 23.8, float(kz2)), true)
		for m in 3:                                              # how full it is, in chalk
			k.plain("chalk", Vector3(77.95, 28.4, float(kz2) + 0.6 * float(m)), Vector3(77.95, 28.4, float(kz2) + 0.6 * float(m) + 0.18), Vector3(77.95, 30.0, float(kz2) + 0.6 * float(m) + 0.32), Vector3(77.95, 30.0, float(kz2) + 0.6 * float(m) + 0.14), -X)
	for x2: float in [84.0, 88.6]:
		k.bar("board", Vector3(x2 + 0.6, 41.2, -34.5), Vector3(x2 + 0.6, 41.2, 10.5), U, 2.2, 0.6, {"segs": 3})
	var glass: Array[String] = ["green", "brown", "blue", "green", "amber", "plum", "brown", "jar"]
	var z2 := -32.6
	while z2 < 9.4:
		var pick := int(k.rnd() * 7.99)
		var form := 3 if glass[pick] == "jar" else int(k.rnd() * 2.99)
		k.bottle(Vector3(89.0 + k.between(-0.4, 0.4), 41.8, z2), glass[pick], form, k.between(0.92, 1.18))
		if k.rnd() < 0.62:
			var pick2 := int(k.rnd() * 7.99)
			k.bottle(Vector3(85.0 + k.between(-0.4, 0.5), 41.8, z2 + 0.7), glass[pick2], 3 if glass[pick2] == "jar" else 1 + int(k.rnd() * 1.99), k.between(0.75, 0.95))
		z2 += k.between(2.7, 3.5)
	# mugs by their handles under the shelf
	for h in 9:
		var hz := -31.5 + 4.9 * float(h)
		k.rod("wrought", [Vector3(83.0, 40.6, hz), Vector3(83.0, 38.6, hz)], 0.14, 4)  # theme-lint: ok (a stuff to draw in)
		k.mug(Vector3(83.0, 34.9, hz + 0.9), "plate" if posmod(h, 3) == 0 else "stave", -PI * 0.5, 0.95)
	# onions on a cord at the end of the rack, over the head of who serves there
	k.rod("cord", [Vector3(78.0, 40.0, 12.0), Vector3(78.0, 34.0, 12.0)], 0.16, 4)
	for on in 6:
		var a := 2.4 * float(on)
		k.turned("onion", Vector3(78.0 + cos(a) * 1.0, 34.0 + 1.0 * float(on), 12.0 + sin(a) * 1.0), U, [Vector2(0.0, 0.0), Vector2(0.95, 0.5), Vector2(0.85, 1.2), Vector2(0.0, 2.0)], 7)


func _tap(p: Vector3, drip: bool) -> void:
	k.rod("board", [p, p - X * 1.8], 0.42, 6)
	k.rod("board", [p + Vector3(-1.3, -0.9, 0), p + Vector3(-1.3, 1.5, 0)], 0.3, 5)
	if drip:
		k.turned("stave", p + Vector3(-1.4, -3.9, 0), U, [Vector2(1.2, 0.0), Vector2(1.3, 1.5), Vector2(1.0, 1.5), Vector2(0.0, 0.6)], 8)


# ------------------------------------------------------------------ where one sits

func _table(tc: Vector3, seed_k: int) -> void:
	var c := Vector3(roundf(tc.x * 16.0), 0, roundf(tc.y * 16.0))
	var turned := tc.z > 0.5
	var u := Z if turned else X
	var v := X if turned else Z
	for i in 3:
		var at := c + v * ((4.1 if at_board else 4.34) * float(i - 1)) + U * 13.1
		k.bar("table", at + u * (-20.5 + k.between(-0.2, 0.5)), at + u * (19.5 + k.between(-0.5, 0.2)), U, 2.0 if at_board else 2.1, 0.9, {"segs": 6, "strips": 5, "edge": 0.4, "wob": 0.04})
	for e: float in [-14.6, 13.6]:
		var m := c + u * e
		k.bar("beam", m + v * -5.4 + U * 11.6, m + v * 5.4 + U * 11.6, U, 1.2, 0.7)
		k.bar("beam", m + v * -5.0 + U * 1.8, m + v * 5.0 + U * 1.8, U, 1.3, 0.85, {"edge": 0.4})
		for s: float in [-1.0, 1.0]:                             # legs splayed and pegged
			k.bar("beam", m + v * s * 2.6 + U * 2.4, m + v * s * 1.5 + U * 11.2, u, 1.05, 0.95, {"edge": 0.35})
	k.bar("beam", c + u * -17.0 + U * 5.4, c + u * 16.0 + U * 5.4, U, 0.7, 1.1, {"segs": 2})
	for w: float in [-16.2, 15.2]:
		k.bar("board", c + u * w + v * -1.1 + U * 5.6, c + u * w + v * 1.1 + U * 5.6, U, 0.35, 0.6)
	var half := 0.98 if at_board else 1.2                      # of a bench's two boards
	var foot := 1.75 if at_board else 2.1
	for b: float in [-10.0, 10.0] if at_board else [-13.0, 13.0]:
		var bc := c + v * b
		k.bar("table", bc + u * -20.4 + U * 7.3 - v * (half + 0.05), bc + u * 19.4 + U * 7.3 - v * (half + 0.05), U, half, 0.7, {"segs": 5, "strips": 3, "gain": 0.92})
		k.bar("table", bc + u * -20.4 + U * 7.3 + v * (half + 0.05), bc + u * 19.4 + U * 7.3 + v * (half + 0.05), U, half, 0.7, {"segs": 5, "strips": 3, "gain": 0.92})
		for l: float in [-16.5, 15.5]:
			k.bar("beam", bc + u * l - v * (foot + 0.1) + U * 6.2, bc + u * l + v * (foot + 0.1) + U * 6.2, U, 0.8, 0.5)
			for s2: float in [-1.0, 1.0]:
				k.bar("beam", bc + u * l + v * s2 * foot + U * 1.0, bc + u * l + v * s2 * (foot - 0.8) + U * 6.0, u, 0.75, 0.75)
	# knife marks and the ring a wet mug leaves
	for r in 2:
		var p := c + u * k.between(-15.0, 14.0) + v * k.between(-4.0, 4.0) + U * 14.02
		var ring := 0.85
		for q in 9:
			if posmod(q + seed_k + r, 5) == 0:
				continue
			var a0 := TAU * float(q) / 9.0
			var a1 := TAU * float(q + 1) / 9.0
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			k.plain("beam", p + d0 * ring, p + d1 * ring, p + d1 * (ring - 0.12), p + d0 * (ring - 0.12), U, 0.9, 1.6)


func _settle() -> void:
	var z0 := -56.5
	var z1 := -36.5
	for i in 5:
		var a := z0 + 4.0 * float(i)
		k.block("board", Vector3(49.6, 0, 0), Z, U, -X, a + 0.1, 1.0, a + 3.9, 23.6, 0.3, 0.25, k.rnd())
		k.block("board", Vector3(50.4, 0, 0), Z, U, X, a + 0.1, 1.0, a + 3.9, 23.6, 0.2, 0.25, k.rnd(), 0.8)
	k.bar("beam", Vector3(49.9, 24.3, z0 - 0.4), Vector3(49.9, 24.3, z1 + 0.4), U, 1.1, 0.8, {"segs": 2})
	for z: float in [z0 + 0.3, z1 - 0.3]:
		k.bar("beam", Vector3(49.9, 1.0, z), Vector3(49.9, 24.0, z), X, 0.8, 0.9)
		k.bar("beam", Vector3(45.0, 1.0, z), Vector3(45.0, 5.6, z), X, 0.8, 0.8)
		k.bar("beam", Vector3(44.4, 5.2, z), Vector3(49.6, 5.2, z), U, 0.8, 0.6)
	for s in 2:
		k.bar("table", Vector3(45.7 + 2.5 * float(s), 7.0, z0), Vector3(45.7 + 2.5 * float(s), 7.0, z1), U, 1.2, 0.65, {"segs": 3})
	k.plain("dark", Vector3(45.4, 1.0, z0), Vector3(45.4, 1.0, z1), Vector3(45.4, 6.3, z1), Vector3(45.4, 6.3, z0), -X)
	for p in 4:
		k.block("board", Vector3(45.3, 0, 0), Z, U, -X, z0 + 1.2 + 4.45 * float(p), 1.2, z0 + 5.4 + 4.45 * float(p), 6.0, 0.3, 0.3, k.rnd(), 0.8)
	k.plain("madder", Vector3(49.1, 13.0, -50.0), Vector3(49.1, 13.0, -42.0), Vector3(49.0, 24.8, -42.0), Vector3(49.0, 24.8, -50.0), -X, 0.0, 0.8)      # a blanket over its back
	k.plain("weld", Vector3(49.05, 14.0, -50.0), Vector3(49.05, 14.0, -42.0), Vector3(49.05, 14.7, -42.0), Vector3(49.05, 14.7, -50.0), -X, 0.0, 0.8)
	k.plain("madder", Vector3(48.7, 25.2, -50.0), Vector3(48.7, 25.2, -42.0), Vector3(51.1, 25.2, -42.0), Vector3(51.1, 25.2, -50.0), U)


# ------------------------------------------------------------------ the street side

func _door() -> void:
	# the leaf stands open against the room: four boards, two straps, a ring
	for i in 4:
		var z := 51.7 + 4.25 * float(i)
		k.bar("bar", Vector3(12.5, 1.2, z), Vector3(12.5, 37.8, z), X, 2.05, 0.75, {"segs": 3, "strips": 3, "edge": 0.25})
	for y: float in [7.0, 31.0]:
		for s: float in [-1.0, 1.0]:
			k.bar("wrought", Vector3(12.5 + s * 0.9, y, 51.0), Vector3(12.5 + s * 0.9, y, 66.8), X, 0.7, 0.18)  # theme-lint: ok (a stuff to draw in)
			for n in 5:
				k.turned("wrought", Vector3(12.5 + s * 1.0, y, 53.0 + 3.0 * float(n)), X * s, [Vector2(0.4, 0.0), Vector2(0.0, 0.4)], 6)  # theme-lint: ok (a stuff to draw in)
	for s2: float in [-1.0, 1.0]:
		k.hoop("wrought", Vector3(12.5 + s2 * 1.4, 18.0, 52.4), X, 1.1, 0.22, 9)  # theme-lint: ok (a stuff to draw in)
	for jx: float in [-12.6, 11.6]:
		k.bar("beam", Vector3(jx, 1, 67.0), Vector3(jx, 41.0, 67.0), -Z, 1.5, 1.0, {"segs": 3, "wob": 0.1})
	k.bar("beam", Vector3(-15.0, 41.4, 66.9), Vector3(14.0, 41.4, 66.9), -Z, 1.8, 1.2, {"segs": 2, "wob": 0.1})
	k.bar("board", Vector3(-10.4, 0.7, 69.6), Vector3(9.4, 0.7, 69.6), U, 2.2, 0.5, {"strips": 4, "segs": 3})


func _front() -> void:
	var z := F0 - 0.6
	# cloaks on their pegs
	k.bar("board", Vector3(-32.0, 34.6, z), Vector3(-13.6, 34.6, z), -Z, 1.0, 0.4)
	for c: Array in [[-29.0, "woad", 17.0, 3.3, 1.0], [-23.0, "madder", 15.0, 3.0, 2.3], [-17.2, "moss", 8.0, 2.2, 4.1]]:
		k.rod("board", [Vector3(float(c[0]), 34.4, z), Vector3(float(c[0]), 35.0, z - 1.8)], 0.32, 5)
		k.hung(String(c[1]), Vector3(float(c[0]), 34.2, z - 0.1), -Z, float(c[2]), float(c[3]), 0.2, float(c[4]))
	# boots under them, put off wet
	for b: Array in [[-30.0, 0.2], [-27.4, -0.1]]:
		var p := Vector3(float(b[0]), 1.05, 64.6)
		k.turned("leather", p, U, [Vector2(0.95, 0.0), Vector2(0.9, 1.6), Vector2(1.05, 4.6), Vector2(0.8, 4.6), Vector2(0.0, 3.4)], 8)
		k.bar("leather", p + Vector3(0, 0.6, 0.4), p + Vector3(float(b[1]), 0.5, -2.6), U, 0.85, 0.6)
	# the chest with the guest book on it, a candle beside it
	k.plain("dark", Vector3(19.6, 1, 59.6), Vector3(35.4, 1, 59.6), Vector3(35.4, 10, 59.6), Vector3(19.6, 10, 59.6), -Z)
	for i in 3:
		k.bar("board", Vector3(19.5, 2.7 + 2.9 * float(i), 60.0), Vector3(35.5, 2.7 + 2.9 * float(i), 60.0), -Z, 1.4, 0.5, {"segs": 2})
	for s: float in [19.6, 35.4]:
		var out := -X if s < 27.0 else X
		for i2 in 3:
			k.bar("board", Vector3(s, 2.7 + 2.9 * float(i2), 59.6), Vector3(s, 2.7 + 2.9 * float(i2), 67.4), out, 1.4, 0.4)
	k.bar("board", Vector3(19.0, 11.1, 63.4), Vector3(36.0, 11.1, 63.4), U, 4.2, 0.85, {"strips": 4, "segs": 2, "edge": 0.6})
	for x: float in [23.0, 32.0]:
		k.bar("wrought", Vector3(x, 1.2, 59.35), Vector3(x, 11.6, 59.15), -Z, 0.6, 0.16)  # theme-lint: ok (a stuff to draw in)
		k.bar("wrought", Vector3(x, 12.0, 59.2), Vector3(x, 12.0, 67.0), U, 0.6, 0.12)  # theme-lint: ok (a stuff to draw in)
	k.block("wrought", Vector3(27.5, 0, 59.4), X, U, -Z, -1.2, 6.6, 1.2, 9.6, 0.4, 0.2, 0.7)  # theme-lint: ok (a stuff to draw in)
	k.book(Vector3(27.4, 12.1, 63.0), X, 3.8, 2.6)
	k.candle(Vector3(33.8, 12.0, 65.0), 2.6)
	# on the sills: a pot of thyme, a green bottle with a stub in it, a shell
	for pot: Array in [[-64.0, "herb"], [52.0, "lavender"]]:
		var q := Vector3(float(pot[0]), 17.9, 66.3)
		k.turned("copper", q, U, [Vector2(1.1, 0.0), Vector2(1.5, 2.2), Vector2(1.7, 2.2), Vector2(1.7, 2.8), Vector2(1.3, 2.8), Vector2(0.0, 2.5)], 9, 0.06, 0.2, 0.7)  # theme-lint: ok (a stuff to draw in)
		for l in 16:
			var a := TAU * k.rnd()
			var way := Vector3(cos(a), 0, sin(a)) * k.between(0.5, 2.0)
			k.rod(String(pot[1]), [q + U * 2.5, q + U * k.between(4.4, 7.0) + way], 0.2, 3)
	k.bottle(Vector3(-37.0, 17.9, 66.4), "green", 1)
	k.turned("wax", Vector3(-37.0, 22.2, 66.4), U, [Vector2(0.4, 0.0), Vector2(0.36, 1.6), Vector2(0.0, 1.6)], 6)
	k.burn(Vector3(-37.0, 23.8, 66.4), 0.9)


# ------------------------------------------------------------------ the back wall and the east corner

func _back_wall() -> void:
	var z := N0 + 0.4
	# an oar on two hooks
	k.rod("cut", [Vector3(-79.0, 44.4, z + 1.9), Vector3(-46.0, 43.4, z + 1.9)], 0.55, 7, 0.8)
	for bl: Array in [[-47.0, -45.0, 0.9], [-45.0, -42.5, 1.5], [-42.5, -34.0, 1.9]]:      # its blade, a band of paint across it
		k.bar("cut", Vector3(float(bl[0]), 43.4, z + 1.9), Vector3(float(bl[1]), 43.3, z + 1.9), Z, float(bl[2]), 0.28, {"edge": 0.15, "t": 0.2, "gain": 0.85})
	k.bar("woad", Vector3(-39.4, 43.35, z + 1.92), Vector3(-37.6, 43.35, z + 1.92), Z, 1.93, 0.31, {"edge": 0.15})
	for hx: float in [-68.0, -47.0]:
		k.rod("wrought", [Vector3(hx, 45.4, z), Vector3(hx, 42.8, z + 1.0), Vector3(hx, 42.9, z + 2.6), Vector3(hx, 44.0, z + 2.8)], 0.24, 5)  # theme-lint: ok (a stuff to draw in)
	# her last ship, painted by somebody who loved it more than he could draw
	var o := Vector3(-61.0, 0, z)
	k.plain("sky", o + Vector3(-8.6, 28.4, 0.5), o + Vector3(8.6, 28.4, 0.5), o + Vector3(8.6, 37.0, 0.5), o + Vector3(-8.6, 37.0, 0.5), Z, 0.0, 0.8)
	for w in 5:
		var y := 23.0 + 1.1 * float(w)
		for i in 8:
			var x0 := -8.6 + 2.15 * float(i)
			k.plain("sea", o + Vector3(x0, y, 0.52), o + Vector3(x0 + 2.15, y, 0.52), o + Vector3(x0 + 2.15, y + 1.1, 0.52), o + Vector3(x0, y + 1.1, 0.52), Z, k.rnd(), k.between(0.7, 1.0))
	k.plain("bar", o + Vector3(-4.0, 27.4, 0.6), o + Vector3(3.6, 27.4, 0.6), o + Vector3(5.0, 29.6, 0.6), o + Vector3(-5.0, 29.2, 0.6), Z)
	for m: Array in [[-1.8, 6.8, 2.2], [2.0, 5.6, 1.7]]:
		k.plain("bar", o + Vector3(float(m[0]) - 0.12, 29.2, 0.6), o + Vector3(float(m[0]) + 0.12, 29.2, 0.6), o + Vector3(float(m[0]) + 0.12, 29.2 + float(m[1]), 0.6), o + Vector3(float(m[0]) - 0.12, 29.2 + float(m[1]), 0.6), Z)
		k.plain("madder", o + Vector3(float(m[0]) - float(m[2]), 30.4, 0.64), o + Vector3(float(m[0]) + float(m[2]), 30.6, 0.64), o + Vector3(float(m[0]) + float(m[2]) * 0.8, 29.0 + float(m[1]), 0.64), o + Vector3(float(m[0]) - float(m[2]) * 0.8, 29.0 + float(m[1]), 0.64), Z)
	for f: Array in [[-9.4, 22.5, 9.4, 22.5], [-9.4, 37.5, 9.4, 37.5], [-9.0, 22.5, -9.0, 37.5], [9.0, 22.5, 9.0, 37.5]]:
		k.bar("bar", o + Vector3(float(f[0]), float(f[1]), 0.8), o + Vector3(float(f[2]), float(f[3]), 0.8), Z, 0.9, 0.6)
	# what is owed
	var s := Vector3(64.0, 0, z)
	k.plain("slate", s + Vector3(-7.2, 23.0, 0.5), s + Vector3(7.2, 23.0, 0.5), s + Vector3(7.2, 38.0, 0.5), s + Vector3(-7.2, 38.0, 0.5), Z)
	for f2: Array in [[-8.0, 22.4, 8.0, 22.4], [-8.0, 38.6, 8.0, 38.6], [-7.6, 22.4, -7.6, 38.6], [7.6, 22.4, 7.6, 38.6]]:
		k.bar("board", s + Vector3(float(f2[0]), float(f2[1]), 0.7), s + Vector3(float(f2[2]), float(f2[3]), 0.7), Z, 0.8, 0.55)
	for row in 5:
		var yy := 35.0 - 2.7 * float(row)
		k.plain("chalk", s + Vector3(-6.4, yy, 0.55), s + Vector3(-6.4 + k.between(2.2, 4.0), yy, 0.55), s + Vector3(-6.4 + 2.2, yy + 0.35, 0.55), s + Vector3(-6.4, yy + 0.35, 0.55), Z, 0.0, 0.8)
		for n in 2 + posmod(row * 7, 6):
			var tx := -1.4 + 0.85 * float(n) + 0.5 * floorf(float(n) / 4.0)
			k.plain("chalk", s + Vector3(tx, yy - 0.5, 0.55), s + Vector3(tx + 0.2, yy - 0.5, 0.55), s + Vector3(tx + 0.3, yy + 1.1, 0.55), s + Vector3(tx + 0.1, yy + 1.1, 0.55), Z, 0.0, 0.8)
	# the pike that nobody believes
	var e := Vector3(E0 - 0.4, 0, 0)
	k.block("bar", e, Z, U, -X, 39.6, 27.8, 62.8, 35.6, 0.6, 0.7, 0.4)
	k.turned("scale", Vector3(E0 - 1.9, 31.8, 61.6), -Z, [Vector2(0.0, 0.0), Vector2(0.9, 1.2), Vector2(1.5, 4.0), Vector2(2.0, 9.0), Vector2(1.7, 13.5), Vector2(0.7, 17.5), Vector2(0.4, 18.5)], 9, 0.12)
	k.plain("scale", Vector3(E0 - 2.0, 31.8, 43.4), Vector3(E0 - 2.0, 29.2, 40.8), Vector3(E0 - 2.0, 31.6, 41.8), Vector3(E0 - 2.0, 34.6, 40.8), -X, 0.9)
	k.plain("scale", Vector3(E0 - 2.6, 33.4, 50.0), Vector3(E0 - 2.6, 35.4, 47.2), Vector3(E0 - 2.6, 33.0, 46.0), Vector3(E0 - 2.6, 33.0, 48.0), -X, 0.9)
	k.turned("wax", Vector3(E0 - 3.2, 32.4, 59.4), -X, [Vector2(0.4, 0.0), Vector2(0.0, 0.3)], 6)
	k.turned("dark", Vector3(E0 - 3.4, 32.4, 59.4), -X, [Vector2(0.2, 0.0), Vector2(0.0, 0.2)], 5)
	# herbs over the bar's end and by the chimney, where it is warm
	for h: Array in [[66.0, -30.0, 9.0, "herb"], [66.0, -25.0, 8.0, "lavender"], [68.5, -21.0, 7.0, "herb"], [-34.0, -58.0, 8.0, "lavender"], [-38.5, -56.0, 9.5, "herb"], [34.5, -58.0, 8.5, "herb"]]:
		k.herbs(Vector3(float(h[0]), 49.6, float(h[1])), float(h[2]), String(h[3]))
	# the dog's place in the warm corner, and his bowl
	_rug(Vector3(-35.4, 1.16, -60.6), 4.8, 3.2, "russet", "moss")
	k.turned("jar", Vector3(-46.4, 1, -61.5), U, [Vector2(1.7, 0.0), Vector2(2.4, 1.6), Vector2(2.1, 1.6), Vector2(0.0, 0.7)], 10)


# ------------------------------------------------------------------ light

func _lamps() -> void:
	for t in tables.size():
		var c := Vector3(roundf(tables[t].x * 16.0), 0, roundf(tables[t].y * 16.0))
		_lantern(c)
	_lantern(Vector3(70, 0, 0))
	for s: Array in [[-52.0, F0, -1.0], [40.0, F0, -1.0], [-42.0, N0, 1.0], [52.0, N0, 1.0]]:      # a candle on a bracket, each on its post
		var p := Vector3(float(s[0]), 36.0, float(s[1]) + float(s[2]) * 1.5)
		k.rod("wrought", [p, p + Vector3(0, -1.0, float(s[2]) * 1.8), p + Vector3(0, 0.4, float(s[2]) * 3.0)], 0.28, 5)  # theme-lint: ok (a stuff to draw in)
		k.candle(p + Vector3(0, 0.4, float(s[2]) * 3.0), 2.6)


## An iron cage with a flame in it, on a chain from the joist.
func _lantern(c: Vector3) -> void:
	k.rod("wrought", [c + U * 43.6, c + U * 56.0], 0.2, 4)  # theme-lint: ok (a stuff to draw in)
	k.turned("wrought", c + U * 40.6, U, [Vector2(2.6, 0.0), Vector2(2.6, 0.35), Vector2(1.1, 1.9), Vector2(1.0, 2.6), Vector2(0.0, 3.0)], 6)  # theme-lint: ok (a stuff to draw in)
	k.turned("wrought", c + U * 35.0, U, [Vector2(0.0, 0.0), Vector2(2.3, 0.0), Vector2(2.3, 0.8), Vector2(0.0, 0.8)], 6)  # theme-lint: ok (a stuff to draw in)
	for i in 6:
		var a := TAU * float(i) / 6.0
		var d := Vector3(cos(a), 0, sin(a)) * 2.0
		k.rod("wrought", [c + d + U * 35.6, c + d + U * 40.8], 0.17, 4)  # theme-lint: ok (a stuff to draw in)
	k.turned("wax", c + U * 35.8, U, [Vector2(0.8, 0.0), Vector2(0.75, 1.9), Vector2(0.0, 1.9)], 7)
	k.burn(c + U * 37.8, 1.7)


## A cartwheel hung level, a candle on each of its spokes: the light over the table before the fire.
func _wheel(c: Vector3) -> void:
	var n := 16
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		var p0 := c + Vector3(cos(a0), 0, sin(a0)) * 11.0
		var p1 := c + Vector3(cos(a1), 0, sin(a1)) * 11.0
		k.bar("beam", p0, p1, U, 0.85, 0.8, {"no_ends": true, "strips": 2})
	k.hoop("wrought", c, U, 11.9, 0.22, 16)  # theme-lint: ok (a stuff to draw in)
	k.turned("beam", c - U * 1.2, U, [Vector2(0.0, 0.0), Vector2(1.6, 0.0), Vector2(2.0, 1.2), Vector2(1.6, 2.4), Vector2(0.0, 2.4)], 8)
	for s in 8:
		var a := TAU * (float(s) + 0.5) / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		k.bar("board", c + d * 1.4, c + d * 10.4, U, 0.5, 0.45)
		k.candle(c + d * 11.0 + U * 0.8, 2.3)
		if posmod(s, 2) == 0:
			k.rod("wrought", [c + d * 10.4 + U * 0.6, c + U * 9.6], 0.15, 4)  # theme-lint: ok (a stuff to draw in)


## The room's lights as pools: the fire the strongest, each lamp only its own table, and dusk in the corners between them.
func _light(p: Object) -> void:
	for f: Dictionary in p.get(&"flames"):                     # lower ones under the kettle, not in it
		f["fine"] = true
		f["size"] = float(f["size"]) * (0.70 if absf((f["pos"] as Vector3).x / S - float(int(p.get(&"cx")))) < 2.0 else 0.95)
	for l: Dictionary in p.get(&"lights"):
		var y := float((l["pos"] as Vector3).y) / S
		if y > 60.0:                                             # the loft keeps its candle
			continue
		if float(l["energy"]) > 2.0:
			l["energy"] = 4.2
			l["range"] = 6.2
			l["casts"] = true
			l["color"] = Color(1.0, 0.60, 0.32)  # theme-lint: ok (a flame's own light)
		else:
			if (l["pos"] as Vector3).x / S - float(int(p.get(&"cx"))) > 60.0:      # the bar's: before her face, not behind it
				l["pos"] = (l["pos"] as Vector3) + Vector3(-9.0, -6.0, 6.0) * S
			l["energy"] = 2.0
			l["shade"] = 0.55
			l["range"] = 3.0
			l["casts"] = true
			l["color"] = Color(1.0, 0.76, 0.48)  # theme-lint: ok (a flame's own light)
	var c := Vector3(float(int(p.get(&"cx"))), float(int(p.get(&"gy"))), float(int(p.get(&"cz"))))
	(p.get(&"lights") as Array).append({"pos": (c + Vector3(52.5, 38.0, N0 + 6.0)) * S, "color": Color(1.0, 0.72, 0.42), "energy": 1.3, "range": 1.7})      # theme-lint: ok (the candle by the slate: what is owed can be read)


# ------------------------------------------------------------------ things of their own in the room

static func _of_its_own() -> RefCounted:
	var me := new()
	me.k.open_sky = 1.0
	me.k.set_roles(ROLES, KINDS)
	return me


## The dice table and its two stools, in the size and place of the stand-in they are drawn over (ValleyFamily): its origin on the floor.
static func dice_corner() -> ArrayMesh:
	var c: FineCraft = _of_its_own().get(&"k")
	c.cask(Vector3(0, 0.0, 0), U, 10.4, 5.6, 0.95)
	for i in 5:                                                  # the lid of a hogshead, boards cut round
		var x := -7.0 + 3.5 * float(i)
		var half := sqrt(maxf(81.0 - x * x, 0.0)) - 0.4
		c.bar("table", Vector3(x, 11.3, -half), Vector3(x, 11.3, half), U, 1.7, 0.7, {"segs": 3, "strips": 3, "edge": 0.25})
	c.hoop("wrought", Vector3(0, 11.2, 0), U, 9.0, 0.35, 18)  # theme-lint: ok (a stuff to draw in)
	c.turned("leather", Vector3(-3.0, 12.0, -2.0), U, [Vector2(1.3, 0.0), Vector2(1.15, 2.6), Vector2(1.3, 2.8), Vector2(1.0, 2.8), Vector2(0.9, 0.6), Vector2(0.0, 0.6)], 9, 0.06)
	for d: Array in [[1.2, 1.6, 0.4], [2.7, 0.2, 1.1], [0.4, 3.4, 0.2]]:
		var at := Vector3(float(d[0]), 12.0, float(d[1]))
		var u := Vector3(cos(float(d[2])), 0, sin(float(d[2])))
		c.bar("page", at + U * 0.35 - u * 0.35, at + U * 0.35 + u * 0.35, U, 0.35, 0.35, {"edge": 0.08, "strips": 1})
		c.turned("ink", at + U * 0.71, U, [Vector2(0.1, 0.0), Vector2(0.0, 0.01)], 5)
	c.mug(Vector3(4.4, 12.0, -3.4), "stave", 0.8, 0.8)
	for n in 6:
		c.turned("copper", Vector3(-3.6 + 0.9 * float(posmod(n, 3)), 12.0, 3.4 + 0.8 * (0.0 if n < 3 else 1.0)), U, [Vector2(0.4, 0.0), Vector2(0.4, 0.15), Vector2(0.0, 0.15)], 7)  # theme-lint: ok (a stuff to draw in)
	for st: Vector3 in [Vector3(-15.2, 0, 1.6), Vector3(15.2, 0, -2.4)]:
		c.turned("table", st + U * 5.8, U, [Vector2(0.0, 0.0), Vector2(2.9, 0.0), Vector2(3.1, 0.4), Vector2(3.0, 1.1), Vector2(0.0, 1.2)], 10, 0.05)
		for l in 3:
			var a := TAU * float(l) / 3.0 + 0.4
			var way := Vector3(cos(a), 0, sin(a))
			c.rod("beam", [st + way * 2.9, st + way * 1.6 + U * 6.0], 0.42, 6)
	return c.mesh()


## The barrel the singer stands on.
static func song_barrel() -> ArrayMesh:
	var c: FineCraft = _of_its_own().get(&"k")
	c.cask(Vector3.ZERO, U, 13.0, 5.6, 0.95)
	return c.mesh()


## The singer's lute in its open case, in the size and place of the voxel one: a long low box, its lid off, lined with madder.
static func lute_case() -> ArrayMesh:
	var c: FineCraft = _of_its_own().get(&"k")
	c.uneven = 0.045
	var x0 := -7.6
	var x1 := 4.6
	var z0 := -9.6
	var z1 := 10.4
	c.plain("madder", Vector3(x0, 1.2, z0), Vector3(x1, 1.2, z0), Vector3(x1, 1.2, z1), Vector3(x0, 1.2, z1), U, 0.0, 0.75)
	for x: float in [x0, x1]:
		c.bar("leather", Vector3(x, 1.5, z0), Vector3(x, 1.5, z1), U, 0.4, 1.5, {"segs": 4, "strips": 1, "wob": 0.05})
	for z: float in [z0, z1]:
		c.bar("leather", Vector3(x0, 1.5, z), Vector3(x1, 1.5, z), U, 0.4, 1.5, {"segs": 2, "strips": 1})
	for e: Vector3 in [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]:
		c.bar("bell", e + U * 0.4, e + U * 3.1, X, 0.55, 0.55)
	var o := Vector3(-1.5, 1.7, 4.2)                              # the belly of the lute: a pear, cut in eleven sides
	var rim: Array[Vector3] = []
	for i in 14:
		var a := TAU * float(i) / 14.0
		var r := 4.3 * (1.0 if cos(a) > 0.0 else 1.0 + 0.55 * cos(a) * cos(a))
		rim.append(o + Vector3(sin(a) * 4.0 * (1.0 if cos(a) > -0.4 else 0.9 + 0.5 * (cos(a) + 0.4)), 0, cos(a) * r))
	for j in 14:
		var p := rim[j]
		var q := rim[posmod(j + 1, 14)]
		var out := (p + q - o * 2.0).normalized()
		c.plain("stave", p - U * 0.5, q - U * 0.5, q + U * 1.2, p + U * 1.2, out, 0.6)
		c.plain("cut", o + U * 1.3, p + U * 1.2, q + U * 1.2, o + U * 1.3, U, 0.0 if posmod(j, 3) > 0 else 0.9)
	c.turned("dark", o + Vector3(0, 1.31, -1.2), U, [Vector2(1.05, 0.0), Vector2(0.0, 0.03)], 8)
	c.hoop("bar", o + Vector3(0, 1.33, -1.2), U, 1.2, 0.12, 9)
	c.bar("bar", o + Vector3(-1.5, 1.5, 2.4), o + Vector3(1.5, 1.5, 2.4), U, 0.3, 0.25)
	c.bar("bar", o + Vector3(0, 1.5, -2.6), o + Vector3(0, 1.5, -10.6), U, 0.75, 0.35, {"segs": 2})
	c.bar("bar", o + Vector3(0, 1.4, -10.6), o + Vector3(0, 0.7, -13.0), U, 0.8, 0.35)
	for s in 5:
		var sx := -0.5 + 0.25 * float(s)
		c.rod("linen", [o + Vector3(sx * 1.8, 1.75, 2.4), o + Vector3(sx, 1.95, -10.6)], 0.05, 3)
		c.rod("beam", [o + Vector3(-1.6 if posmod(s, 2) == 0 else 1.6, 1.1, -11.2 - 0.35 * float(s)), o + Vector3(0, 1.1, -11.2 - 0.35 * float(s))], 0.16, 4)
	return c.mesh()


## His hat, put down crown up for what one gives, a feather in its band.
static func minstrel_hat() -> ArrayMesh:
	var c: FineCraft = _of_its_own().get(&"k")
	c.uneven = 0.06
	c.turned("moss", Vector3.ZERO, U, [Vector2(0.0, 0.15), Vector2(4.6, 0.1), Vector2(4.9, 0.6), Vector2(2.9, 0.9), Vector2(2.6, 2.6), Vector2(2.0, 3.4), Vector2(0.0, 3.2)], 11, 0.08, 0.2, 0.7)
	c.turned("madder", U * 0.9, U, [Vector2(2.95, 0.0), Vector2(2.85, 0.8), Vector2(2.6, 0.8)], 11, 0.04)
	for f: float in [-1.0, 1.0]:
		c.plain("linen", Vector3(2.6, 1.2, 0.6), Vector3(3.3, 2.2, -1.0), Vector3(2.8, 4.4, -4.0), Vector3(2.4, 2.8, -1.6), Vector3(f, 0.2, 0).normalized(), 0.3)
	return c.mesh()
