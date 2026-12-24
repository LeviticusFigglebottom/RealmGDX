extends RefCounted
## The roadside's voxel props (docs/cloud/l/ROADSIDE.md): milestones, fingerpost posts and arms, wayside graves,
## travellers' cairns and carts, drawn with VoxelCraft's Pen (1/16 m voxels, the shared palette) and meshed by the
## native mesher. A prefab is VoxelCraft's {mesh, col, size, ...}; origin at the footprint centre on the ground, +Z
## toward the road.
##
## Every shape is named by data (data/themes/fantasy/lands/roadside.json: cultures.<id>.shape, mark_kind, cap, and the
## grave forms), so this file knows shapes and palette groups, never a culture. One instance a world: prefabs are
## grown once and shared by the block tasks (a mutex holds the craft while one grows; they are small).

const Craft := preload("res://world/grammar/voxel_craft.gd")

const SHAPES: Array[String] = ["slab", "drum", "obelisk", "rune_stone", "boulder", "post", "stake", "tablet", "pillar", "pole"]
const GRAVE_FORMS: Array[String] = ["headstone", "cairn", "mound", "stele", "post", "stake", "pyre_stone"]
const CAPS: Array[String] = ["ball", "roof", "point", "horn", "none"]
const ARM_LEN := 22                     # voxels from the arm's root to its tip
const ARM_FROM := 2                     # the arm starts this far (voxels) off the post's axis
const POST_TOP := 44                    # the post's height (voxels)
const ARM_TOP := 38                     # the first arm's centre (voxels above the ground)
const ARM_STEP := 5                     # each further arm this much lower

var _craft: Craft = null
var _cache := {}
var _mutex := Mutex.new()


## `palette`: data's extra groups (roadside.json `palette`: group -> shades), registered on this kit's own palette.
func _init(palette: Dictionary = {}) -> void:
	_craft = Craft.new()
	_craft.surfaces_only = true          # merged into its block (RegionRoadside), never drawn by itself: {surfaces: [[arrays, glows]]}
	var ks: Array = palette.keys()
	ks.sort()
	for g: String in ks:
		if palette[g] is Array and not _craft.pal.groups.has(StringName(g)):
			_craft.pal.register_group(StringName(g), palette[g])


## The prefab for `key` ("milestone|<shape>|<stone>|<mark>|<mark_kind>", "post|<post>|<cap>", "arm|<group>",
## "grave|<form>|<stone>|<v>", "cairn|<v>", "cart|broken|<v>", "cart|resting|<v>"), grown on first ask.
## Kept compressed (a tenth), and opened by the worker that sets it into its block (`drawn`).
func prefab(key: String, drawn := true) -> Dictionary:
	_mutex.lock()
	if not _cache.has(key):
		var made := _build(key)
		if made.has("surfaces"):
			made["surfaces"] = RegionSites._zip(made["surfaces"])
		_cache[key] = made
	var out: Dictionary = _cache[key]
	_mutex.unlock()
	if not drawn or out.is_empty():
		return out
	out = out.duplicate()
	out["surfaces"] = RegionSites._unzip(out["surfaces"])
	return out


func keys() -> Array:
	_mutex.lock()
	var out := _cache.keys()
	_mutex.unlock()
	return out


func _build(key: String) -> Dictionary:
	var a := key.split("|")
	match a[0]:
		"milestone": return _milestone(a[1], StringName(a[2]), StringName(a[3]), a[4])
		"post": return _post(StringName(a[1]), a[2])
		"arm": return _arm(StringName(a[1]))
		"grave": return _grave(a[1], StringName(a[2]), int(a[3]))
		"cairn": return _cairn(int(a[1]))
		"cart": return _cart(a[1] == "broken", int(a[2]))
	return {}


func _pen(sx: int, sy: int, sz: int, sd: int) -> Object:
	return Craft.Pen.new(_craft.pal, sx, sy, sz, sd)


func _group(g: StringName, fallback: StringName) -> StringName:
	return g if _craft.pal.groups.has(g) else fallback


# ------------------------------------------------------------------ milestones

## A milestone of `shape` in `stone`, its mark (`mark_kind`) in `mark` on the face toward the road (+Z).
## The prefab carries "face": the centre of that face (m), where the label goes.
func _milestone(shape: String, stone_g: StringName, mark_g: StringName, mark_kind: String) -> Dictionary:
	var st := _group(stone_g, &"ashlar")
	var mk := _group(mark_g, &"paint")
	var p = _pen(36, 40, 36, 11 + SHAPES.find(shape))
	var face := Vector3i(0, 10, 2)            # front face: x centre, y centre, z of the first voxel in front of it
	match shape:
		"slab":
			p.slab(&"cobble", -6, 0, -4, 6, 1, 4, 2)
			p.slab(st, -5, 2, -2, 5, 13, 1, 3)
			p.slab(st, -4, 14, -2, 4, 15, 1, 3)
			p.slab(st, -3, 16, -2, 3, 16, 1, 3)
			p.box(st, -1, 17, -2, 1, 17, 1)
			face = Vector3i(0, 9, 2)
		"drum":
			p.slab(st, -5, 0, -5, 5, 2, 5, 3)
			p.drum(st, 0, 0, 3, 20, 3.8)
			p.drum(st, 0, 0, 21, 22, 4.4)
			face = Vector3i(0, 11, 4)
		"obelisk":
			p.slab(st, -5, 0, -5, 5, 2, 5, 3)
			for y in range(3, 25):
				var w := 3 - int(float(y - 3) / 9.0)
				p.box(st, -w, y, -w, w, y, w)
			p.box(st, 0, 25, 0, 0, 26, 0)
			face = Vector3i(0, 9, 4)
		"rune_stone":
			for y in range(0, 24):
				var w := 5 - (1 if y > 18 else 0) - (1 if y > 21 else 0)
				var by: float = p.r(y)
				var lean := 1 if (y > 12 and by > 0.6) else 0
				p.box(st, -w + lean, y, -1, w - 1 + lean, y, 1)
			p.box(&"moss", -5, 0, -2, -3, 3, 2)
			face = Vector3i(0, 11, 2)
		"boulder":
			p.dome(st, 0, 0, 0, 11, 6.5, 1.3)
			p.dome(st, 2, -1, 0, 7, 5.0, 1.2)
			p.box(&"moss", -5, 0, -3, -3, 4, 1)
			face = Vector3i(0, 5, 6)
		"post":
			p.drum(&"cobble", 0, 0, 0, 1, 4.0)
			p.box(st, -2, 0, -2, 1, 21, 1)
			p.box(st, -1, 22, -1, 0, 23, 0)
			face = Vector3i(0, 13, 2)
		"stake":
			p.dome(&"mud", 0, 0, 0, 2, 4.5, 1.0)
			p.box(st, -1, 0, -1, 1, 19, 1)
			p.set_v(st, 0, 20, 0)
			face = Vector3i(0, 13, 2)
		"tablet":
			p.slab(&"cobble", -8, 0, -4, 8, 1, 4, 2)
			p.slab(st, -7, 2, -2, 7, 11, 1, 3)
			p.box(st, -6, 12, -2, 6, 12, 1)
			face = Vector3i(0, 6, 2)
		"pillar":
			p.slab(st, -5, 0, -5, 5, 1, 5, 2)
			p.slab(st, -4, 2, -4, 4, 13, 4, 3)
			p.box(st, -5, 14, -5, 5, 15, 5)
			face = Vector3i(0, 7, 5)
		"pole":
			p.drum(&"pebble", 0, 0, 0, 2, 3.5)
			p.box(st, 0, 0, 0, 1, 29, 1)
			p.box(st, -4, 24, 0, 5, 25, 1)
			face = Vector3i(0, 14, 2)
		_:
			return _milestone("slab", stone_g, mark_g, mark_kind)
	_mark(p, mark_kind, mk, face, shape)
	p.tuft(9, 6, 4)
	p.tuft(-9, -5, 5, &"tuft", &"flower")
	p.hook("traveller_rest", 0, 8)
	var out: Dictionary = _craft._finish(p)
	out["face"] = Vector3(float(face.x), float(face.y), float(face.z) + 0.4) / 16.0
	return out


## The culture's mark on the face whose first voxel in front is `f` (x centre, y centre, z); above the label.
func _mark(p: Object, kind: String, g: StringName, f: Vector3i, shape: String) -> void:
	var z := f.z - 1                          # paint into the face's own outer layer
	match kind:
		"band":
			var w := 5 if shape in ["slab", "tablet", "rune_stone", "pillar"] else 2
			p.box(g, f.x - w, f.y + 4, z, f.x + w, f.y + 5, z)
		"ring":
			if shape == "drum":
				p.drum(g, 0, 0, f.y + 5, f.y + 6, 3.9)
			else:
				p.box(g, f.x - 2, f.y + 4, z - 3, f.x + 1, f.y + 5, z)
		"disc":
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					if dx * dx + dy * dy <= 5:
						p.set_v(g, f.x + dx, f.y + 5 + dy, z)
		"cross":
			p.box(g, f.x - 2, f.y + 5, z, f.x + 2, f.y + 5, z)
			p.box(g, f.x, f.y + 3, z, f.x, f.y + 7, z)
		"notch":
			for k in 3:
				p.clear(f.x - 2, f.y + 3 + k * 2, z, f.x + 2, f.y + 3 + k * 2, z)
			p.box(g, f.x - 3, f.y - 4, z, f.x - 2, f.y - 2, z)
		"rune":
			for k in 7:
				p.set_v(g, f.x - 2 + (k % 2) * 3, f.y + 10 - k, z)
				p.set_v(g, f.x - 1 + (k % 2), f.y + 10 - k, z)
		"star":
			p.box(g, f.x - 2, f.y + 5, z, f.x + 2, f.y + 5, z)
			p.box(g, f.x, f.y + 3, z, f.x, f.y + 7, z)
			p.set_v(g, f.x - 1, f.y + 4, z)
			p.set_v(g, f.x + 1, f.y + 6, z)
			p.set_v(g, f.x + 1, f.y + 4, z)
			p.set_v(g, f.x - 1, f.y + 6, z)


# ------------------------------------------------------------------ fingerposts

## The post of a fingerpost, POST_TOP voxels, on a cobble step; its arms are separate prefabs (`arm|<group>`).
func _post(post_g: StringName, cap: String) -> Dictionary:
	var g := _group(post_g, &"oak")
	var p = _pen(32, POST_TOP + 12, 32, 7 + CAPS.find(cap))
	p.drum(&"cobble", 0, 0, 0, 2, 4.5)
	p.box(g, -1, 0, -1, 1, POST_TOP, 1)
	p.box(&"iron", -2, ARM_TOP + 3, -2, 2, ARM_TOP + 3, 2)
	match cap:
		"ball":
			p.drum(g, 0, 0, POST_TOP + 1, POST_TOP + 3, 2.2)
			p.set_v(g, 0, POST_TOP + 4, 0)
		"roof":
			for i in 3:
				p.slab(&"plank", -4 + i, POST_TOP + 1 + i, -4, 4 - i, POST_TOP + 1 + i, 4, 1)
		"point":
			p.box(g, -1, POST_TOP + 1, -1, 0, POST_TOP + 2, 0)
			p.set_v(g, 0, POST_TOP + 3, 0)
		"horn":
			p.beam(_group(&"bone", &"plast"), Vector3(-1, POST_TOP, 0), Vector3(-4, POST_TOP + 5, 0), 1)
			p.beam(_group(&"bone", &"plast"), Vector3(1, POST_TOP, 0), Vector3(4, POST_TOP + 5, 0), 1)
	p.tuft(6, 5, 4)
	p.tuft(-6, -4, 5, &"tuft", &"flower")
	p.hook("traveller_pause", 0, 10)
	return _craft._finish(p)


## One arm: a board along +X from ARM_FROM to ARM_FROM + ARM_LEN, pointed at the tip, its middle at y = 0 (the
## caller lifts it to its height on the post). One voxel thin, so a label sits on each face.
func _arm(arm_g: StringName) -> Dictionary:
	var g := _group(arm_g, &"plank")
	var p = _pen(2 * (ARM_FROM + ARM_LEN + 4), 8, 6, 5)
	# Lifted a voxel off the pen's ground plane: what stands on it would get a footing (Pen.footing) down to the floor.
	p.slab(g, ARM_FROM, 1, 0, ARM_FROM + ARM_LEN - 2, 4, 0, 2)
	p.box(g, ARM_FROM + ARM_LEN - 1, 2, 0, ARM_FROM + ARM_LEN - 1, 3, 0)
	p.box(_group(&"iron", &"dstone"), ARM_FROM, 1, -1, ARM_FROM, 4, 1)
	var out: Dictionary = _craft._finish(p)
	out["mid_y"] = 3.0 / 16.0                 # the board's middle above the prefab origin
	return out


# ------------------------------------------------------------------ graves, cairns, carts

## A wayside grave of `form` (headstone | cairn | mound | stele | post | stake | pyre_stone), its marker in `stone`,
## at the end toward the road (+Z).
func _grave(form: String, stone_g: StringName, v: int) -> Dictionary:
	var st := _group(stone_g, &"stone")
	var p = _pen(40, 32, 40, 31 + v * 7 + GRAVE_FORMS.find(form))
	match form:
		"headstone":
			p.dome(&"dirt", 0, -3, 0, 3, 6.0, 0.8)
			p.box(&"tuft", -4, 0, -8, 3, 1, -5)
			p.slab(st, -3, 0, 3, 3, 10, 4, 3)
			p.box(st, -2, 11, 3, 2, 11, 4)
			p.set_v(&"flower", 3, 2, 1)
		"cairn":
			p.dome(&"pebble", 0, -1, 0, 9, 6.0, 1.4)
			p.dome(&"stone", 1, -1, 7, 4, 3.0, 1.0)
			p.box(st, -1, 10, -1, 0, 13, 0)
		"mound":
			p.dome(&"grass", 0, -3, 0, 6, 11.0, 0.7)
			p.slab(st, -2, 0, 8, 2, 14, 9, 3)
		"stele":
			p.slab(&"cobble", -5, 0, -3, 5, 1, 3, 2)
			p.slab(st, -3, 2, 0, 3, 19, 2, 3)
			p.box(st, -2, 20, 0, 2, 20, 2)
			p.box(st, -1, 21, 0, 1, 21, 2)
			p.box(&"dstone", -1, 12, 3, 1, 15, 3)
		"post":
			p.dome(&"dirt", 0, -3, 0, 2, 5.5, 0.8)
			p.box(st, -1, 0, 2, 1, 17, 3)
			p.box(st, -4, 13, 2, 4, 14, 3)
			p.tuft(-5, -5, 4, &"tuft", &"flower")
		"stake":
			p.dome(&"mud", 0, -2, 0, 2, 5.0, 0.8)
			p.box(st, 0, 0, 2, 1, 14, 3)
			p.box(&"canvas", 2, 9, 2, 3, 12, 2)
		"pyre_stone":
			p.drum(&"stone", 0, -2, 0, 1, 7.0, 5.0)
			p.drum(&"dark", 0, -2, 0, 0, 5.0)
			p.slab(st, -2, 0, 6, 2, 9, 7, 3)
		_:
			return _grave("headstone", stone_g, v)
	p.tuft(9, 7, 4)
	return _craft._finish(p)


## A travellers' cairn: a heap of stones each passer-by has added to, taller than a grave's, with no marker.
func _cairn(v: int) -> Dictionary:
	var p = _pen(40, 32, 40, 71 + v * 13)
	p.dome(&"pebble", 0, 0, 0, 12, 7.5 + float(v % 2), 1.5)
	p.dome(&"cobble", 1, 1, 6, 7, 4.0, 1.2)
	p.dome(&"stone", 0, 0, 12, 4, 2.2, 1.0)
	p.box(&"moss", -6, 0, -3, -4, 2, 1)
	p.tuft(9, 6, 4)
	p.tuft(-8, 7, 4, &"tuft", &"flower")
	p.hook("traveller_rest", 0, 10)
	return _craft._finish(p)


## A two-wheeled cart along X: resting (level, shafts down, sacks aboard) or broken (a wheel off and lying by it, the
## bed tipped onto that side, its load spilt on the verge).
func _cart(broken: bool, v: int) -> Dictionary:
	var p = _pen(64, 32, 48, 91 + v * 17 + (5 if broken else 0))
	var r := 7.0
	for side: int in [-1, 1]:
		if broken and side == 1:
			continue
		_wheel(p, 0, int(r), 9 * side, r)
	if broken:
		_wheel_flat(p, 10, 16, r)
	for x in range(-14, 13):
		for z in range(-8, 9):
			var y := 8
			if broken:
				y = 8 - ((z + 8) * 6) / 16
			p.set_v(&"plank", x, y, z)
			if absi(z) == 8 or x == -14 or x == 12:
				p.set_v(_group(&"dplank", &"wood"), x, y + 1, z)
				p.set_v(_group(&"dplank", &"wood"), x, y + 2, z)
	for z2: float in [-9.6, 9.6]:         # shafts bolted to the bed's sides, their ends on the ground
		p.pole(&"oak", Vector3(9, 9.8 if not broken else 5.8 - z2 * 0.31, z2), Vector3(29, 0.8, z2 * 0.7), 1.1, 0.8)
	if not broken:
		p.dome(&"canvas", -6, -2, 9, 5, 4.0, 1.0)
		p.dome(&"canvas", 2, 3, 9, 4, 3.5, 1.0)
	else:
		p.dome(&"canvas", -4, 15, 0, 4, 4.0, 1.0)
		p.dome(&"canvas", -12, 13, 0, 3, 3.5, 1.0)
		p.drum(&"plank", 3, 19, 0, 3, 2.6)
		p.box(&"wheat", -10, 0, 10, -2, 0, 12)
	p.tuft(-20, -12, 4)
	p.hook("cart_stop", 0, 14)
	return _craft._finish(p)


func _wheel(p: Object, cx: int, cy: int, z: int, r: float) -> void:
	var ri := int(ceil(r))
	for dy in range(-ri, ri + 1):
		for dx in range(-ri, ri + 1):
			var d := sqrt(float(dx * dx + dy * dy))
			if d <= r and (d >= r - 1.3 or dx == 0 or dy == 0 or absi(dx) == absi(dy)):
				p.set_v(_group(&"dplank", &"wood"), cx + dx, cy + dy, z)
	p.set_v(&"iron", cx, cy, z)


func _wheel_flat(p: Object, cx: int, cz: int, r: float) -> void:
	var ri := int(ceil(r))
	for dz in range(-ri, ri + 1):
		for dx in range(-ri, ri + 1):
			var d := sqrt(float(dx * dx + dz * dz))
			if d <= r and (d >= r - 1.3 or dx == 0 or dz == 0):
				p.set_v(_group(&"dplank", &"wood"), cx + dx, 0, cz + dz)
