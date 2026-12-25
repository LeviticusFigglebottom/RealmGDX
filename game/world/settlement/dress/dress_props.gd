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
}
const KINDS: Array[String] = ["name_post", "drying_rack", "net_poles", "boat", "stumps", "log_pile", "stooks", "fish_barrels",
	"plank_stack", "flail_floor"]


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
	p.fill(p.one(&"iron", 0), 15, 40, 0, 22, 40, 0)
	p.fill(p.one(&"iron", 0), 20, 36, 0, 20, 39, 0)
	p.fill(p.one(&"iron", 1), 18, 35, -2, 22, 35, 2)
	p.box(&"lamp", 19, 31, -1, 21, 34, 1)
	p.fill(p.one(&"iron", 1), 18, 30, -2, 22, 30, 2)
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
	p.fill(p.one(&"iron", 0), 15, 10, 6, 15, 11, 8)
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
