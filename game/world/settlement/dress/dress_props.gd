extends RefCounted
## The dressing's own small pieces (docs/slice/b1/SETTLEMENTS_DRESS.md), drawn with VoxelCraft's pen and palette so
## they sit beside Belorgard's props as the same hand's work. Kept here, not in voxel_craft.gd: that file's hash keys
## Belorgard's shipped craft cache. Region on only (SettlementDress builds them on a block's worker).
## `build(craft, kind, seed)` -> a prefab as VoxelCraft.build_prop gives it: {mesh, col, size, lights, ...}.

const Craft := preload("res://world/grammar/voxel_craft.gd")

## kind -> half extents of its footprint in metres (x across, z deep), for the planner's room checks.
const HALF := {
	"name_post": Vector2(1.1, 0.5),
	"drying_rack": Vector2(1.7, 0.7),
	"net_poles": Vector2(1.6, 0.6),
	"boat": Vector2(0.9, 1.9),
	"stumps": Vector2(1.6, 1.4),
	"log_pile": Vector2(2.0, 1.2),
	"stooks": Vector2(1.5, 1.2),
	"fish_barrels": Vector2(1.0, 0.8),
	"plank_stack": Vector2(1.5, 0.8),
	"flail_floor": Vector2(1.6, 1.4),
	"mill_stones": Vector2(1.8, 1.4),
	"stall_frame": Vector2(2.0, 1.6), "stall_wares": Vector2(2.0, 1.6), "stall_cover": Vector2(2.0, 1.6),
}
const KINDS: Array[String] = ["name_post", "drying_rack", "net_poles", "boat", "stumps", "log_pile", "stooks", "fish_barrels",
	"plank_stack", "flail_floor", "mill_stones"]


static func has(kind: String) -> bool:
	return HALF.has(kind)


static func build(craft: Craft, kind: String, sd: int) -> Dictionary:
	match kind:
		"name_post": return _name_post(craft, sd)
		"drying_rack": return _drying_rack(craft, sd)
		"net_poles": return _net_poles(craft, sd)
		"boat": return _boat(craft, sd)
		"stumps": return _stumps(craft, sd)
		"log_pile": return _log_pile(craft, sd)
		"stooks": return _stooks(craft, sd)
		"fish_barrels": return _fish_barrels(craft, sd)
		"plank_stack": return _plank_stack(craft, sd)
		"flail_floor": return _flail_floor(craft, sd)
		"mill_stones": return _mill_stones(craft, sd)
		"stall_frame": return _stall_frame(craft, sd)
		"stall_wares": return _stall_wares(craft, sd)
		"stall_cover": return _stall_cover(craft)
	return {}


## The board at the road: two carved oak posts on stone feet, a wide name board under a little shingled cap, and a
## lantern on an iron arm (the settlement's first light for a rider at night). The board's bands are the trade's
## colours: `sd % 3` 0 fish (pale and tarred), 1 grain (straw and plaster), 2 timber (dark wood).
static func _name_post(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 48, 64, 24, sd)
	for px: int in [-14, 12]:
		p.drum(&"cobble", px + 1, 0, 0, 2, 3.0)
		p.box(&"oak", px, 0, -1, px + 2, 46, 1)
		p.fill(p.one(&"plank", 1), px, 30, -1, px + 2, 31, 1)      # a carved band
		p.fill(p.one(&"plank", 1), px, 12, -1, px + 2, 13, 1)
	p.col_mark()
	# The cap: two courses of shingle, overhanging.
	p.slab(&"dark" if sd % 3 == 2 else &"hay", -18, 47, -3, 18, 48, 3, 1)
	p.slab(&"dark" if sd % 3 == 2 else &"hay", -15, 49, -2, 15, 50, 2, 1)
	# The board, framed in oak, banded.
	p.fill(p.one(&"oak", 0), -12, 26, -1, 12, 44, 0)
	var face: StringName = [&"canvas", &"hay", &"plank"][sd % 3]
	p.fill(p.one(face, 1), -11, 28, -2, 11, 42, 1)       # one plain face: the name is painted on it (SettlementDress._board_names)
	p.fill(p.one(&"oak", 1), -11, 28, -2, 11, 28, 1)        # a sill under the lettering
	# The lantern on its arm.
	p.fill(p.one(craft.pal.made_of(&"metal"), 0), 15, 40, 0, 22, 40, 0)
	p.fill(p.one(craft.pal.made_of(&"metal"), 0), 20, 36, 0, 20, 39, 0)
	p.fill(p.one(craft.pal.made_of(&"metal"), 1), 18, 35, -2, 22, 35, 2)
	p.box(&"lamp", 19, 31, -1, 21, 34, 1)
	p.fill(p.one(craft.pal.made_of(&"metal"), 1), 18, 30, -2, 22, 30, 2)
	p.light(p.cx + 20, 33 + p.gy, p.cz, Color(1.0, 0.78, 0.46), 1.8, 8.0)
	return craft._finish(p)


## A fish rack: two trestles and three poles, split fish hung along them in a row.
static func _drying_rack(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 64, 48, 32, sd)
	for px: int in [-24, 23]:
		p.beam(&"oak", Vector3(px, 0, -8), Vector3(px, 30, 0), 1)
		p.beam(&"oak", Vector3(px, 0, 8), Vector3(px, 30, 0), 1)
		p.fill(p.one(&"oak", 1), px, 14, -4, px, 14, 4)
	p.col_mark()
	for row in 3:
		var y := 30 - row * 8
		var z := 0 if row == 0 else (-2 * row if row == 1 else 4)
		p.fill(p.one(&"plank", row), -26, y, z, 25, y, z)
		for k in 11:
			if VoxelVolume.hash3(sd + k, row, 5) < 0.22:
				continue
			var x := -22 + k * 4
			p.fill(p.one(&"lead", k), x, y - 5, z, x + 1, y - 1, z)
			p.fill(p.one(&"canvas", k + row), x, y - 3, z, x + 1, y - 2, z)
	return craft._finish(p)


## Nets hung to dry between three poles, a cork float line along the top, a coil of rope at the foot. Round four:
## the old net was a close checker 2.1 m high that read as a screen beside a house; now 1.6 m poles, an open diamond
## mesh (one strand in four) that hangs in a deeper belly, and a weighted foot line, so it reads as netting.
static func _net_poles(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 64, 48, 24, sd)
	for px: int in [-22, 0, 22]:
		p.box(&"oak", px, 0, 0, px, 26, 0)
	p.col_mark()
	for x in range(-21, 22):
		if x == 0:
			continue
		var sag := int(round(2.0 * sin(float(absi(x)) / 22.0 * PI)))          # the top line dips between poles
		var belly := int(round(5.0 * sin(float(absi(x)) / 22.0 * PI)))        # the net's foot hangs lower mid-span
		var top := 24 - sag
		var foot := 12 - belly
		for y in range(foot, top):
			if (x + y + sd) % 4 == 0 or (x - y + 64) % 4 == 0:
				p.vol.set_voxel(p.cx + x, p.gy + y, p.cz, p.one(&"rope", x + y))
		p.vol.set_voxel(p.cx + x, p.gy + foot, p.cz, p.one(&"oak", x))           # the weighted foot line
		if x % 5 == 0:
			p.fill(p.one(&"plank", x), x, top, 0, x, top + 1, 0)                 # the corks
	p.drum(&"rope", 14, 6, 0, 2, 3.0, 1.0)
	return craft._finish(p)


## A small boat drawn up and turned over for the tar brush: clinker strakes, a keel, propped on two billets.
static func _boat(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 40, 32, 72, sd)
	for z in range(-28, 29):
		var t := float(z) / 28.0
		var hw := 12.0 * sqrt(maxf(0.0, 1.0 - t * t * 0.92)) * (0.55 if z > 20 else 1.0) + (1.5 if z > 20 else 0.0)
		for x in range(-int(round(hw)), int(round(hw)) + 1):
			var u := float(absi(x)) / maxf(hw, 1.0)
			var h := 3 + int(round(9.0 * sqrt(maxf(0.0, 1.0 - u * u))))
			var strake := (h / 3 + sd) % 2
			p.fill(p.one(&"oak" if strake == 0 else &"plank", h), x, 3, z, x, h, z)
	p.fill(p.one(&"oak", 0), 0, 12, -26, 0, 13, 26)                # the keel
	p.slab(&"trunk", -12, 0, -16, 12, 2, -13, 9)
	p.slab(&"trunk", -12, 0, 13, 12, 2, 16, 9)
	return craft._finish(p)


## The felled edge: stumps of three sizes with pale cut tops, a trunk left lying, chips.
static func _stumps(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 64, 32, 56, sd)
	var spots := [Vector3i(-18, -12, 5), Vector3i(6, -16, 4), Vector3i(18, 4, 6), Vector3i(-10, 12, 4)]
	for i in spots.size():
		var s: Vector3i = spots[i]
		var h := 4 + int(p.r(i) * 6.0)
		p.drum(&"trunk", s.x, s.y, 0, h, float(s.z))
		p.drum(&"plank", s.x, s.y, h + 1, h + 1, float(s.z) - 1.0)
	p.slab(&"trunk", -6, 0, -3, 22, 5, 2, 9)
	p.fill(p.one(&"plank", 0), 23, 1, -2, 23, 4, 1)
	for k in 9:
		var cx2 := -24 + int(p.r(20 + k) * 48.0)
		var cz2 := -20 + int(p.r(40 + k) * 40.0)
		p.fill(p.one(&"plank", k), cx2, 0, cz2, cx2 + 1, 0, cz2)
	return craft._finish(p)


## Trunks stacked for the wain, four high between stakes.
static func _log_pile(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 80, 40, 56, sd)
	craft._log_stack(p, -30, -12, 58, 4 + sd % 2)
	return craft._finish(p)


## Sheaves stood in stooks to dry, five of them, and a rake left against one.
static func _stooks(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 64, 40, 48, sd)
	var at := [Vector2i(-18, -8), Vector2i(-2, -12), Vector2i(14, -6), Vector2i(-10, 10), Vector2i(8, 12)]
	for i in at.size():
		var a: Vector2i = at[i]
		p.dome(&"hay", a.x, a.y, 0, 15 + int(p.r(i) * 4.0), 5.0, 1.6)
		p.fill(p.one(&"rope", 0), a.x - 3, 8, a.y - 3, a.x + 3, 8, a.y + 3)
		p.dome(&"hay", a.x, a.y, 9, 9, 3.4, 0.7)
	p.beam(&"plank", Vector3(20, 0, 2), Vector3(15, 20, -4), 1)
	return craft._finish(p)


## The salter's corner: three barrels, one open and full of salted fish, and a splitting board.
static func _fish_barrels(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 48, 32, 40, sd)
	craft._barrel(p, -10, -4)
	craft._barrel(p, 2, -6)
	craft._barrel(p, -4, 6)
	p.fill(p.one(&"lead", 1), -6, 13, 4, -2, 13, 8)
	p.slab(&"plank", 8, 0, 2, 16, 9, 9, 3)
	p.fill(p.one(&"lead", 0), 9, 10, 4, 14, 10, 5)
	p.fill(p.one(craft.pal.made_of(&"metal"), 0), 15, 10, 6, 15, 11, 8)
	return craft._finish(p)


## Sawn boards stacked to season, stickers between the courses, a saw horse beside.
static func _plank_stack(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 64, 32, 40, sd)
	for c in 5:
		p.slab(&"plank", -22, c * 3, -8, 10, c * 3 + 1, 6, 1)
		for sx: int in [-18, -6, 6]:
			p.fill(p.one(&"oak", 0), sx, c * 3 + 2, -8, sx, c * 3 + 2, 6)
	for hx: int in [16, 24]:
		p.beam(&"oak", Vector3(hx, 0, -6), Vector3(hx, 12, -1), 1)
		p.beam(&"oak", Vector3(hx, 0, 4), Vector3(hx, 12, -1), 1)
	p.fill(p.one(&"oak", 1), 14, 12, -1, 26, 13, -1)
	return craft._finish(p)


## The threshing floor's furniture: a heap of threshed straw, two full sacks, a winnowing basket and a flail.
static func _flail_floor(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 64, 32, 56, sd)
	p.dome(&"hay", -12, -6, 0, 11, 11.0, 0.8)
	craft._sack(p, 12, -10, 0)
	craft._sack(p, 18, -4, 1)
	p.drum(&"rope", 12, 10, 0, 3, 5.0, 3.5)
	p.drum(&"hay", 12, 10, 0, 1, 3.5)
	p.beam(&"plank", Vector3(-2, 0, 14), Vector3(8, 1, 18), 1)
	p.fill(p.one(&"oak", 0), 9, 1, 18, 14, 1, 19)
	return craft._finish(p)


## The heart of a mill's quarter (cloud CT, quarters.json `mill_yard`): the weigh beam every sack goes over, a full one on its board and stones on
## the other; two worn millstones laid on each other, where one sits and waits his turn, and the one before them leaned against its stake.
static func _mill_stones(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 72, 56, 56, sd)
	var iron := p.one(craft.pal.made_of(&"metal"), 0)
	for px: int in [-26, 4]:                                   # the frame
		p.slab(&"cobble", px - 2, 0, -15, px + 3, 1, -8, 3)
		p.box(&"oak", px, 0, -13, px + 1, 39, -11)
		p.beam(&"oak", Vector3(px, 28, -12), Vector3(px + (6 if px < 0 else -6), 38, -12), 1)
	p.box(&"oak", -28, 38, -13, 7, 40, -11)
	p.fill(iron, -11, 33, -12, -11, 37, -12)                   # the hook, the beam and its tongue
	p.beam(&"plank", Vector3(-22, 30, -12), Vector3(0, 32, -12), 1)
	p.fill(iron, -11, 29, -13, -11, 33, -11)
	for side: Array in [[-22, 8, 29], [0, 11, 31]]:            # the two boards on their ropes: the sack's hangs lower
		var bx: int = side[0]
		var by: int = side[1]
		for dx: int in [-3, 3]:
			p.fill(p.one(&"rope", dx), bx + dx, by, -12, bx + dx, int(side[2]) - 4, -12)
		p.fill(iron, bx - 3, int(side[2]) - 4, -12, bx + 3, int(side[2]) - 4, -12)      # its yoke, and the ring at the beam's end
		p.fill(iron, bx, int(side[2]) - 4, -12, bx, int(side[2]) + 1, -12)
		p.slab(&"plank", bx - 4, by - 1, -16, bx + 4, by - 1, -8, 4)
	var sack := p.one(&"canvas", 0)
	p.fill(sack, -25, 8, -14, -19, 13, -10)
	p.fill(sack, -24, 14, -13, -20, 15, -11)
	p.fill(p.one(&"rope", 0), -23, 16, -12, -22, 17, -12)
	p.fill(p.one(&"cobble", 1), -2, 11, -14, 1, 13, -11)
	p.fill(p.one(&"cobble", 2), 0, 14, -13, 1, 15, -12)
	for lay: Array in [[0, 4, 11.0, 0], [5, 8, 10.0, 1]]:       # the stones that serve as a seat, the upper with its eye and its furrows
		p.disc(p.one(&"cobble", int(lay[3])), -10, 9, int(lay[0]), int(lay[1]), float(lay[2]))
	for k in 8:
		var a := TAU * float(k) / 8.0 + 0.2
		for q in range(4, 10):
			p.fill(p.one(&"cobble", 2), -10 + roundi(cos(a) * q), 8, 9 + roundi(sin(a) * q), -10 + roundi(cos(a) * q), 8, 9 + roundi(sin(a) * q))
	p.clear(-12, 6, 7, -8, 8, 11)
	for y in range(-10, 11):                                   # the old one, on its edge
		for x in range(-10, 11):
			var r2 := x * x + y * y
			if r2 <= 106 and r2 > 6:
				p.fill(p.one(&"cobble", 1 if r2 > 80 else (0 if (x + y) % 5 != 0 else 2)), 18 + x, 10 + y, -4, 18 + x, 10 + y, -1)
	p.box(&"oak", 17, 0, -7, 18, 17, -5)
	craft._sack(p, 12, 10, 1)
	craft._sack(p, 20, 7, 2)
	return craft._finish(p)


# ------------------------------------------------------------------ wattle (a boundary piece of the dressing's own)

const _Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
static var _wattle := {}
static var _wattle_mutex := Mutex.new()


## A wattle hurdle on the 0.5 m lattice (8 x 8 voxels, like VoxelCraft.boundary_piece), about 1.1 m high: two oak
## stakes and horizontal withies two voxels thick woven round them (each course passes in front of one stake and
## behind the next, the next course the other way), the courses in the planks' warm browns so they read as bands, a
## few withy ends standing above the top course. Along local X. `variant` 0..2 shifts the weave. {arrays}, cached.
static func wattle(craft: Craft, variant: int) -> Array:
	var key := "wattle4|%d" % variant
	_wattle_mutex.lock()
	var hit: Variant = _wattle.get(key)
	_wattle_mutex.unlock()
	if hit is Array:
		return hit
	var pal: VoxelPalette = craft.pal
	var p := Craft.Pen.new(pal, 8, 28, 8, 900 + variant * 31)
	p.cx = 0
	p.cz = 0
	var planks: Array = pal.groups[&"plank"]
	var oaks: Array = pal.groups[&"oak"]
	const TOP := 16                                         # stakes 18 voxels (1.1 m), as tall as a rail fence post
	for sx: int in [1, 5]:                                  # the stakes, a little proud of the weave
		p.vol.fill_box(Vector3i(sx, p.gy, 3), Vector3i(sx, p.gy + TOP + 1, 4), oaks[0])
	p.vol.fill_box(Vector3i(0, 1, 3), Vector3i(7, p.gy, 4), planks[0])      # on into the ground: where it falls between two stakes no daylight shows
	for k in range(0, TOP / 2):
		var y0 := 1 + k * 2
		var shade: int = planks[(k + variant) % 2]
		var front := (k + variant) % 2 == 0                 # in front of the first stake, behind the second; then the other way
		for x in 8:
			var z := 3
			if x == 1 or x == 5:
				z = 2 if (front == (x == 1)) else 5
			p.vol.fill_box(Vector3i(x, p.gy + y0, z), Vector3i(x, p.gy + y0 + 1, z if (x == 1 or x == 5) else 4), shade)
	for xx: int in [0, 3, 6]:                                    # withy ends above the top course
		if VoxelVolume.hash3(xx + variant * 5, 41, 7) > 0.45:
			p.vol.fill_box(Vector3i(xx, p.gy + TOP + 1, 3), Vector3i(xx, p.gy + TOP + 1, 3), planks[1])
	p.footing()
	var arr: Array = _Kit.greedy(p.vol.get_data(), p.size, pal._entries, 1, Vector3(4.0, float(p.gy), 4.0), false)
	_wattle_mutex.lock()
	_wattle[key] = arr
	_wattle_mutex.unlock()
	return arr


## A market stall in three parts (SettlementStall): what stands there day and night, what its keeper lays out with the lantern he
## lights, and the cloth over the board when he is away. `sd` 0 the green-grocer's, 1 the cloth merchant's, 2 the potter's: drawn as
## VoxelCraft._stall draws them, whose collision it keeps.
static func _stall_frame(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 128, 64, 96, sd)
	var trade := sd % 3
	for px: int in [-29, 28]:
		p.box(&"oak", px, 0, -25, px + 1, 46, -24)
		p.box(&"oak", px, 0, 12, px + 1, 37, 13)
	p.box(&"oak", -29, 45, -25, 29, 46, -24)
	p.box(&"oak", -29, 36, 12, 29, 37, 13)
	# Counter: a board on trestles with a plank skirt to the front.
	p.slab(&"plank", -27, 13, -5, 27, 14, 4, 1)
	p.slab(&"plank", -26, 0, 3, 26, 12, 4, 4)
	for lx: int in [-25, 24]:
		p.box(&"oak", lx, 0, -4, lx + 1, 12, 2)
	# Awning: stripes six voxels wide run front to back; the cloth falls from the back posts to the front rail and
	# ends in a scalloped valance.
	var cloth_a := p.one(&"paint", trade)
	var cloth_b := p.one(&"canvas", 2)
	for z in range(-28, 19):
		var y := 47 - int(float(z + 28) * 9.0 / 46.0)
		for band in 11:
			var x0 := -33 + band * 6
			p.fill(cloth_a if (band & 1) == 0 else cloth_b, x0, y, z, x0 + 5, y, z)
	for band in 11:
		var x0b := -33 + band * 6
		var c := cloth_a if (band & 1) == 0 else cloth_b
		p.fill(c, x0b, 35 - (2 if (band & 1) == 0 else 0), 19, x0b + 5, 38, 19)
	craft._crate(p, 34, 0, -22, 12, sd)
	craft._crate(p, 36, 12, -20, 9, sd + 1)
	craft._crate(p, 35, 0, -6, 10, sd + 2)
	craft._barrel(p, -40, -16)
	craft._sack(p, -40, 0, 1)
	craft._sack(p, -44, 9, 2)
	p.fill(p.one(&"iron", 0), 20, 31, 14, 20, 35, 14)      # theme-lint: ok (a material group of the palette)
	p.fill(p.one(&"iron", 0), 19, 26, 13, 21, 26, 15)      # theme-lint: ok (a material group of the palette)
	return craft._finish(p)


static func _stall_wares(craft: Craft, sd: int) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 128, 64, 96, sd)
	var trade := sd % 3
	match trade:
		0:      # the green-grocer: baskets of cabbages, apples, onions, a sheaf
			var fills: Array[StringName] = [&"crop", &"flower", &"hay", &"crop"]
			for k in 4:
				var bx := -24 + k * 13
				p.fill(p.one(&"hay", 1), bx, 15, -3, bx + 8, 17, 2)
				p.fill(p.one(fills[k], k), bx + 1, 18, -2, bx + 7, 18 + (k & 1), 1)
				p.fill(p.one(fills[k], k + 1), bx + 2, 19 + (k & 1), -1, bx + 5, 19 + (k & 1), 0)
			p.slab(&"wheat", 30, 0, -20, 33, 20, -17, 5)
		1:      # the cloth merchant: bolts on the board, lengths hung from the back rail
			var bolts: Array[StringName] = [&"paint", &"canvas", &"hay", &"paint", &"canvas"]
			for k in 5:
				var bx2 := -25 + k * 10
				p.fill(p.one(bolts[k], k), bx2, 15, -3, bx2 + 6, 18, 2)
				p.fill(p.one(bolts[k], k + 1), bx2 + 1, 19, -3, bx2 + 5, 20, 2)
			for k in 4:
				var hx := -24 + k * 13
				p.fill(p.one(bolts[k + 1], k + 2), hx, 28, -24, hx + 8, 44, -24)
		_:      # the potter and tinker: jars, bowls, pans
			for k in 5:
				var bx3 := -23 + k * 10
				var tall := 3 + (k * 7 + sd) % 4
				p.drum(&"hay" if (k & 1) == 0 else &"plast", bx3, -1, 15, 15 + tall, 2.4)
				p.drum(&"dark", bx3, -1, 15 + tall, 15 + tall, 1.2)
			p.fill(p.one(&"iron", 0), -8, 30, -24, -3, 35, -24)      # theme-lint: ok (a material group of the palette, as in VoxelCraft._stall)
			p.fill(p.one(&"iron", 1), 6, 29, -24, 12, 35, -24)      # theme-lint: ok (a material group of the palette, as in VoxelCraft._stall)
	p.fill(p.one(&"lamp", 0), 19, 27, 13, 21, 30, 15)
	p.light(p.cx + 20, 29 + p.gy, p.cz + 16, Color(1.0, 0.76, 0.42), 1.5, 6.0)      # theme-lint: ok (the lantern of VoxelCraft._stall)
	return craft._finish(p)


## The board bare but for a sheet of canvas tied down over it, hanging to the front and the ends.
static func _stall_cover(craft: Craft) -> Dictionary:
	var p := Craft.Pen.new(craft.pal, 128, 64, 96, 0)
	var sheet := p.one(&"canvas", 1)
	var fold := p.one(&"canvas", 0)
	p.fill(sheet, -28, 15, -6, 28, 15, 5)
	for x in range(-28, 29):
		var low := 7 + int(3.0 * VoxelVolume.hash3(x / 5, 3, 11))
		p.fill(fold if posmod(x, 9) == 0 else sheet, x, low, 5, x, 14, 5)
	for k in 3:                                # what is left on the board under it, for a stall is never quite empty
		p.fill(sheet, -20 + k * 15, 16, -3, -13 + k * 15, 17 + k % 2, 2)
	for bx: int in [-17, 1, 18]:               # the cords
		p.fill(p.one(&"dark", 0), bx, 9, 6, bx, 15, 6)
		p.fill(p.one(&"dark", 0), bx, 16, -6, bx, 16, 5)
	return craft._finish(p)
