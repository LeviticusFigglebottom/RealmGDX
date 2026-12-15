extends RefCounted
## 1/16 m voxel craft for the overworld: roadside vignette props, yard dressing and the town's buildings, each built
## into its own small VoxelVolume with the shared palette and meshed by the native mesher (baked corner AO), then
## merged per 64 m cell by VoxelMeshKit.Batch. Buildings come from the existing frame-first builders
## (CottageGrammar, M4StructureBuilder, M5StructureBuilder); nothing here paints ground.
##
## A prefab is {mesh: ArrayMesh, col: PackedVector3Array (collision triangles), size: Vector3 (m), lights: Array,
## hooks: Array}. Its origin is the footprint centre at ground level; +Z is its front.

const S := 1.0 / 16.0
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")

var pal: VoxelPalette
var _cache := {}


func _init() -> void:
	pal = VoxelPalette.new()


# ------------------------------------------------------------------ pen

class Pen:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var size: Vector3i
	var cx: int
	var cz: int
	var gy := 8                 # ground level inside the volume (first air voxel); below it is footing
	var lights: Array = []
	var hooks: Array = []
	var sd := 0

	func _init(p: VoxelPalette, sx: int, sy: int, sz: int, seed_v: int) -> void:
		pal = p
		size = Vector3i(sx, sy + gy, sz)
		vol = VoxelVolume.new()
		vol.create(size)
		pal.apply_to(vol)
		cx = sx / 2
		cz = sz / 2
		sd = seed_v

	func r(k: int) -> float:
		return VoxelVolume.hash3(sd, k * 31 + 7, 913)

	func id(group: StringName, x: int, y: int, z: int) -> int:
		return pal.pick(group, x, y, z)

	## Box in prop coords (x, z from the centre; y from the ground), shade picked per voxel.
	func box(group: StringName, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				for x in range(x0, x1 + 1):
					set_v(group, x, y, z)

	## Box in one shade per `band` voxels of height (planks, courses): reads as built, and meshes lighter.
	func slab(group: StringName, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, band := 2) -> void:
		var ids: Array = pal.groups[group]
		for y in range(y0, y1 + 1):
			var i: int = ids[int(VoxelVolume.hash3(sd + x0, y / band, z0) * 97.0) % ids.size()]
			vol.fill_box(Vector3i(cx + x0, gy + y, cz + z0), Vector3i(cx + x1, gy + y, cz + z1), i)

	func set_v(group: StringName, x: int, y: int, z: int) -> void:
		var vx := cx + x
		var vy := gy + y
		var vz := cz + z
		if vx < 0 or vy < 0 or vz < 0 or vx >= size.x or vy >= size.y or vz >= size.z:
			return
		vol.set_voxel(vx, vy, vz, pal.pick(group, vx, vy, vz))

	func clear(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
		vol.fill_box(Vector3i(cx + x0, gy + y0, cz + z0), Vector3i(cx + x1, gy + y1, cz + z1), 0)

	## Vertical cylinder / disc of radius rad (voxels), with footing below ground when y0 == 0.
	func drum(group: StringName, x: int, z: int, y0: int, y1: int, rad: float, hollow := -1.0) -> void:
		var ri := int(ceil(rad))
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var d := sqrt(float(dx * dx + dz * dz))
				if d <= rad and d > hollow:
					for y in range(y0, y1 + 1):
						set_v(group, x + dx, y, z + dz)

	## Stepped dome (hay rick, skep, mound): radius shrinks with height.
	func dome(group: StringName, x: int, z: int, y0: int, h: int, rad: float, steep := 1.0) -> void:
		for y in h:
			var t := float(y) / float(h)
			var rr := rad * pow(1.0 - t * t, 0.5 * steep)
			drum(group, x, z, y0 + y, y0 + y, maxf(rr, 0.8))

	## Sloped beam between two points.
	func beam(group: StringName, a: Vector3, b: Vector3, thick := 1) -> void:
		var n := int(ceil(a.distance_to(b))) * 2 + 1
		for i in n + 1:
			var p := a.lerp(b, float(i) / float(n))
			for dy in thick:
				for dx in thick:
					for dz in thick:
						set_v(group, int(round(p.x)) + dx, int(round(p.y)) + dy, int(round(p.z)) + dz)

	## Footing: extend whatever stands on the ground plane down into the terrain, so nothing floats on a step.
	func footing() -> void:
		for z in size.z:
			for x in size.x:
				var id0 := vol.get_voxel(x, gy, z)
				if id0 != 0:
					vol.fill_column(x, z, 0, gy - 1, id0)

	func light(x: int, y: int, z: int, col: Color, energy := 1.6, rng := 6.0) -> void:
		lights.append({"pos": Vector3(float(x) + 0.5, float(y) + 0.5, float(z) + 0.5) * (1.0 / 16.0), "color": col, "energy": energy, "range": rng})

	func hook(kind: String, x: int, z: int) -> void:
		hooks.append({"kind": kind, "pos": Vector3(float(x), 0.0, float(z)) * (1.0 / 16.0)})

	## A grass tuft: a connected clump (footprint 3 x 3 or more, 12+ voxels), never loose columns.
	func tuft(x: int, z: int, tall := 4, group: StringName = &"tuft", cap: StringName = &"") -> void:
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if absi(dx) + absi(dz) > 3:
					continue
				var h := 1 + int(float(tall - 1) * VoxelVolume.hash3(x + dx, sd, z + dz) * (1.0 - 0.18 * float(absi(dx) + absi(dz))))
				if dx == 0 and dz == 0:
					h = tall
				for y in h:
					set_v(group, x + dx, y, z + dz)
		if cap != &"":
			set_v(cap, x, tall, z)
			set_v(cap, x, tall + 1, z)


func _finish(p: Pen, with_collision := true) -> Dictionary:
	p.footing()
	var off := Vector3(-float(p.cx) - 0.5, -float(p.gy), -float(p.cz) - 0.5) * S
	var mesh: ArrayMesh = p.vol.build_mesh(Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, off)
	var col := PackedVector3Array()
	if with_collision:
		var faces: Variant = p.vol.build_collision(Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, off)
		if faces is PackedVector3Array:
			col = faces
	return {"mesh": mesh, "col": col, "size": Vector3(p.size) * S, "lights": p.lights, "hooks": p.hooks, "vol": p.vol,
		"gy": p.gy}


# ------------------------------------------------------------------ buildings (existing frame-first builders)

## kind: cottage | farmstead | smithy_house, or any M4 / M5 structure type. Front is +Z.
func structure(kind: String, seed_v: int, ctx: Dictionary = {}) -> Dictionary:
	var key := "s|%s|%d" % [kind, seed_v]
	if not _cache.has(key):
		_cache[key] = build_structure(kind, seed_v, ctx)
	return _cache[key]


## Uncached and safe to call from worker threads (touches nothing shared but the read-only palette).
func build_structure(kind: String, seed_v: int, ctx: Dictionary = {}) -> Dictionary:
	var biome := StringName(String(ctx.get("biome", "temperate_meadow")))
	var culture := StringName(String(ctx.get("culture", "hearthfolk")))
	var out := {}
	var kn := StringName(kind)
	if kn in M4StructureBuilder.ALL_TYPES or kn in M5StructureBuilder.ALL_TYPES:
		var m5 := kn in M5StructureBuilder.ALL_TYPES
		var plan: Dictionary
		if m5:
			plan = M5StructureBuilder.plan_for({type = kn, seed = seed_v, id = 1}, {biome = biome, culture = culture})
		else:
			plan = M4StructureBuilder.plan_for({type = kn, seed = seed_v, id = 1}, {biome = biome, culture = culture})
		var lot: Vector3i = plan.lot_size
		var vol := VoxelVolume.new()
		var gy := 14
		vol.create(Vector3i(lot.x + 4, lot.y + gy + 4, lot.z + 4))
		var res: Dictionary
		if m5:
			res = M5StructureBuilder.build(plan, vol, Vector3i(2, gy, 2))
		else:
			res = M4StructureBuilder.build(plan, vol, Vector3i(2, gy, 2))
		# The builders lay a ground pad under the lot. The overworld terrain is the ground: keep only a thin
		# footing skirt (2 voxels) so the plinth meets the terraces without a coplanar second ground.
		vol.fill_box(Vector3i(0, 0, 0), Vector3i(lot.x + 3, gy - 3, lot.z + 3), 0)
		var off := Vector3(-float(lot.x + 4) * 0.5, -float(gy), -float(lot.z + 4) * 0.5) * S
		var lights: Array = []
		for l: Variant in res.get("lights", []):
			if l is Dictionary and (l as Dictionary).has("pos"):
				var lp: Variant = (l as Dictionary)["pos"]
				var v3 := Vector3(lp) if (lp is Vector3 or lp is Vector3i) else Vector3.ZERO
				lights.append({"pos": v3 * S + off, "color": (l as Dictionary).get("color", Color(1.0, 0.72, 0.4)),
					"energy": 1.5, "range": 6.0})
		out = {"mesh": vol.build_mesh(Vector2i(0, 0), Vector2i(lot.x + 4, lot.z + 4), S, off),
			"col": vol.build_collision(Vector2i(0, 0), Vector2i(lot.x + 4, lot.z + 4), S, off),
			"size": Vector3(lot) * S, "lights": lights, "hooks": []}
	else:
		var plan2 := CottageGrammar.plan_for({type = kind, plan_seed = seed_v}, {culture = String(culture), biome = String(biome)})
		if CottageGrammar.plan_refused(plan2) != "":
			plan2 = CottageGrammar.plan_for({type = "cottage", plan_seed = seed_v}, {culture = String(culture), biome = String(biome)})
		var pf := CottageGrammar.prefab(plan2)
		var sz: Vector3i = pf.size
		var vol2: VoxelVolume = pf.vol
		var lo: Vector3i = pf.lo
		var hi: Vector3i = pf.hi
		var y0 := int(pf.y0)
		var off2 := Vector3(-float(lo.x + hi.x + 1) * 0.5, -float(y0), -float(lo.z + hi.z + 1) * 0.5) * S
		out = {"mesh": vol2.build_mesh(Vector2i(0, 0), Vector2i(sz.x, sz.z), S, off2),
			"col": vol2.build_collision(Vector2i(0, 0), Vector2i(sz.x, sz.z), S, off2),
			"size": Vector3(hi - lo + Vector3i.ONE) * S, "lights": [{"pos": Vector3(0.0, 1.4, 0.0), "color": Color(1.0, 0.70, 0.38), "energy": 1.4, "range": 6.5}],
			"hooks": []}
	return out


# ------------------------------------------------------------------ props and vignettes

func prop(kind: String, seed_v: int = 1) -> Dictionary:
	var key := "p|%s|%d" % [kind, seed_v]
	if not _cache.has(key):
		_cache[key] = build_prop(kind, seed_v)
	return _cache[key]


func build_prop(kind: String, seed_v: int = 1) -> Dictionary:
	var out := {}
	match kind:
		"milestone": out = _milestone(seed_v)
		"junction_signpost": out = _signpost(seed_v)
		"wayside_shrine": out = _shrine(seed_v)
		"roadside_well": out = _well(seed_v)
		"roadside_campfire": out = _campfire(seed_v)
		"cart_rest": out = _cart_rest(seed_v)
		"beehive_garden": out = _beehives(seed_v)
		"field_corner_scarecrow": out = _scarecrow(seed_v)
		"woodcutters_camp": out = _woodcutters(seed_v)
		"fallen_tree_detour": out = _fallen_tree(seed_v)
		"shepherd_fold": out = _fold(seed_v)
		"hay_rick_and_wain": out = _hay_rick(seed_v)
		"hunters_lean_to": out = _lean_to(seed_v)
		"standing_stones_or_fairy_ring": out = _stones(seed_v)
		"market_stall": out = _stall(seed_v)
		"village_well": out = _well(seed_v + 100)
		"training_yard": out = _training_yard(seed_v)
		"lamp_post": out = _lamp_post(seed_v)
		"bench": out = _bench(seed_v)
		"barrels": out = _barrels(seed_v)
		_: out = _campfire(seed_v)
	return out


## Boundary pieces on the 0.5 m lattice (8 x 8 voxels), greedy-meshed: {arrays}. Courses and clumps are whole
## bands of one shade, so a piece is a few dozen quads. kind: wall | wall_cap | hedge | fence_post | fence_rail_x.
func boundary_piece(kind: String, variant: int) -> Array:
	var key := "b|%s|%d" % [kind, variant]
	if _cache.has(key):
		return _cache[key]
	var p := Pen.new(pal, 8, 28, 8, 300 + variant * 17)
	p.cx = 0
	p.cz = 0
	match kind:
		"wall", "wall_cap":
			var y := 0
			var c := 0
			while y < 14:
				var hh := 2 + int(p.r(c + 3) * 2.0)
				var inset := 1 if p.r(c + 11) > 0.72 else 0
				var ids: Array = pal.groups[&"cobble"]
				var idv: int = ids[int(p.r(c + 20) * 97.0) % ids.size()]
				p.vol.fill_box(Vector3i(inset, p.gy + y, inset), Vector3i(7 - inset, p.gy + mini(y + hh - 1, 13), 7 - inset), idv)
				y += hh
				c += 1
			if kind == "wall_cap":
				p.box(&"stone", 2, 14, 2, 5, 16, 5)
			elif variant % 3 == 0:
				p.box(&"moss", 0, 14, 0, 7, 14, 7)
		"hedge":
			var top := 13 + (variant % 3) * 2
			var ids2: Array = pal.groups[&"bush"]
			var ids3: Array = pal.groups[&"fern"]
			p.vol.fill_box(Vector3i(2, p.gy, 2), Vector3i(5, p.gy + 2, 5), pal.groups[&"wood"][0])
			p.vol.fill_box(Vector3i(0, p.gy + 3, 0), Vector3i(7, p.gy + top - 4, 7), ids2[variant % ids2.size()])
			p.vol.fill_box(Vector3i(0, p.gy + top - 3, 0), Vector3i(7, p.gy + top - 2, 7), ids3[variant % ids3.size()])
			p.vol.fill_box(Vector3i(1 + variant % 2, p.gy + top - 1, 1), Vector3i(6, p.gy + top, 6 - variant % 2), ids3[(variant + 1) % ids3.size()])
			if variant == 1:
				p.box(&"flower", 3, top + 1, 3, 4, top + 1, 4)
		"fence_post":
			p.vol.fill_box(Vector3i(2, p.gy, 2), Vector3i(5, p.gy + 17, 5), pal.groups[&"oak"][0])
			p.vol.fill_box(Vector3i(0, p.gy + 7, 3), Vector3i(7, p.gy + 8, 4), pal.groups[&"plank"][0])
			p.vol.fill_box(Vector3i(0, p.gy + 13, 3), Vector3i(7, p.gy + 14, 4), pal.groups[&"plank"][1])
			p.vol.fill_box(Vector3i(3, p.gy + 7, 0), Vector3i(4, p.gy + 8, 7), pal.groups[&"plank"][0])
			p.vol.fill_box(Vector3i(3, p.gy + 13, 0), Vector3i(4, p.gy + 14, 7), pal.groups[&"plank"][1])
		"fence_rail_x":
			p.vol.fill_box(Vector3i(0, p.gy + 7, 3), Vector3i(7, p.gy + 8, 4), pal.groups[&"plank"][variant % 2])
			p.vol.fill_box(Vector3i(0, p.gy + 13, 3), Vector3i(7, p.gy + 14, 4), pal.groups[&"plank"][(variant + 1) % 2])
	p.footing()
	var arr: Array = Kit.greedy(p.vol.get_data(), p.size, pal._entries, 1, Vector3(4.0, float(p.gy), 4.0), false)
	_cache[key] = arr
	return arr


func _milestone(sd: int) -> Dictionary:
	var p := Pen.new(pal, 24, 28, 24, sd)
	p.slab(&"ashlar", -5, 0, -4, 5, 1, 4, 2)
	p.box(&"ashlar", -3, 2, -2, 2, 15, 1)
	p.box(&"ashlar", -2, 16, -2, 1, 17, 1)
	p.box(&"ashlar", -1, 18, -1, 0, 18, 0)
	# Carved face toward the road (+Z): a sunk panel and a league mark in darker stone.
	p.clear(-2, 8, 1, 1, 13, 1)
	p.box(&"mortar", -2, 8, 0, 1, 13, 0)
	p.box(&"dstone", -1, 10, 1, 0, 11, 1)
	for y in range(2, 9):
		if p.r(y) > 0.4:
			p.set_v(&"moss", -4, y, -1 + (y % 3))
			p.set_v(&"moss", -4, y, -2 + (y % 2))
	p.box(&"moss", -5, 2, -3, -4, 3, 0)
	p.tuft(7, 5, 4)
	p.tuft(-8, -6, 5, &"tuft", &"flower")
	p.hook("traveller_rest", 0, 10)
	return _finish(p)


func _signpost(sd: int) -> Dictionary:
	var p := Pen.new(pal, 40, 56, 40, sd)
	p.drum(&"cobble", 0, 0, 0, 2, 5.0)
	p.box(&"oak", -1, 0, -1, 0, 44, 0)
	p.box(&"oak", -1, 45, -1, 0, 46, 0)
	# Three arms at different heights and bearings, each a plank with a pointed end.
	p.slab(&"plank", 1, 36, -1, 15, 40, -1, 5)
	p.box(&"plank", 16, 37, -1, 17, 39, -1)
	p.set_v(&"plank", 18, 38, -1)
	p.slab(&"plank", -16, 29, 0, -2, 33, 0, 5)
	p.box(&"plank", -18, 30, 0, -17, 32, 0)
	p.slab(&"plank", -1, 22, 1, -1, 26, 14, 5)
	p.box(&"plank", -1, 23, 15, -1, 25, 16)
	p.box(&"iron", -2, 34, -2, 1, 35, 1)
	p.tuft(6, 6, 4)
	p.tuft(-7, 4, 5, &"tuft", &"flower")
	p.hook("traveller_pause", 0, 12)
	return _finish(p)


func _shrine(sd: int) -> Dictionary:
	var p := Pen.new(pal, 56, 64, 56, sd)
	p.slab(&"ashlar", -12, 0, -10, 12, 2, 10, 3)
	p.slab(&"ashlar", -9, 3, -7, 9, 5, 7, 3)
	p.slab(&"ashlar", -6, 6, -5, 6, 8, 5, 3)
	# Oak post and a hooded niche facing the road.
	p.box(&"oak", -2, 9, -2, 1, 30, 1)
	p.slab(&"plank", -7, 26, -4, 6, 27, 4, 1)
	p.box(&"oak", -7, 28, -4, -6, 40, -3)
	p.box(&"oak", 5, 28, -4, 6, 40, -3)
	p.slab(&"plast", -5, 28, -4, 4, 40, -3, 6)
	for i in 8:
		p.slab(&"straw", -9 + i, 41 + i, -6, 8 - i, 41 + i, 6, 1)
	p.box(&"ridge", -1, 49, -6, 0, 49, 6)
	# The little saint: a stone figure and a candle that stays lit.
	p.box(&"stone", -2, 28, -2, 1, 35, 0)
	p.box(&"stone", -1, 36, -2, 0, 38, -1)
	p.set_v(&"lamp", 3, 29, 1)
	p.set_v(&"lamp", 3, 30, 1)
	p.light(3, 30 + p.gy, 2, Color(1.0, 0.74, 0.40), 1.2, 4.5)
	p.box(&"moss", -12, 3, -10, -10, 3, -6)
	p.box(&"moss", 8, 6, 3, 9, 6, 7)
	for i in 6:
		var a := float(i) * TAU / 6.0 + 0.4
		p.tuft(int(cos(a) * 17.0), int(sin(a) * 15.0) + 2, 4 + (i % 2), &"tuft", &"flower" if i % 2 == 0 else &"")
	p.hook("pray", 0, 16)
	p.hook("offering_spot", 0, 9)
	return _finish(p)


func _well(sd: int) -> Dictionary:
	var p := Pen.new(pal, 80, 64, 64, sd)
	p.drum(&"cobble", -10, 0, 0, 0, 15.0)
	p.drum(&"ashlar", -10, 0, 1, 12, 10.0, 6.5)
	p.drum(&"dark", -10, 0, 1, 6, 6.5)
	p.box(&"oak", -21, 0, -1, -20, 40, 0)
	p.box(&"oak", 0, 0, -1, 1, 40, 0)
	p.box(&"oak", -21, 30, -1, 1, 31, 0)
	p.box(&"rope", -10, 14, -1, -10, 29, -1)
	p.box(&"plank", -12, 10, -2, -8, 13, 1)
	for i in 9:
		p.slab(&"straw", -24 + i, 38 + i, -9 + i, 4 - i, 38 + i, 9 - i, 1)
	# Trough and a bucket beside it.
	p.slab(&"plank", 10, 0, -8, 30, 6, 2, 3)
	p.clear(12, 3, -6, 28, 6, 0)
	p.box(&"lead", 12, 3, -6, 28, 4, 0)
	p.drum(&"plank", 20, 9, 0, 5, 2.6)
	p.tuft(30, 10, 4)
	p.tuft(-26, -12, 5, &"tuft", &"flower")
	p.tuft(6, -14, 4)
	p.hook("drink", -10, 14)
	p.hook("cart_stop", 20, 12)
	return _finish(p)


func _fire_ring(p: Pen, x: int, z: int) -> void:
	p.drum(&"stone", x, z, 0, 2, 7.0, 4.5)
	p.drum(&"dark", x, z, 0, 0, 4.5)
	p.beam(&"trunk", Vector3(x - 3, 1, z - 2), Vector3(x + 3, 4, z + 2), 2)
	p.beam(&"trunk", Vector3(x + 3, 1, z - 3), Vector3(x - 2, 4, z + 3), 2)
	p.box(&"lamp", x - 1, 2, z - 1, x, 4, z)
	p.light(x + p.cx, 6 + p.gy, z + p.cz, Color(1.0, 0.56, 0.22), 2.2, 8.0)


func _log_seat(p: Pen, x0: int, z0: int, x1: int, z1: int) -> void:
	p.slab(&"trunk", mini(x0, x1), 0, mini(z0, z1), maxi(x0, x1), 4, maxi(z0, z1), 9)
	p.slab(&"plank", mini(x0, x1), 5, mini(z0, z1), maxi(x0, x1), 5, maxi(z0, z1), 9)


func _campfire(sd: int) -> Dictionary:
	var p := Pen.new(pal, 80, 48, 80, sd)
	_fire_ring(p, 0, 0)
	_log_seat(p, -22, -6, -17, 8)
	_log_seat(p, -8, 16, 8, 21)
	_log_seat(p, 16, -10, 21, 4)
	# Iron tripod and pot over the fire.
	p.beam(&"iron", Vector3(-8, 0, -8), Vector3(0, 22, 0))
	p.beam(&"iron", Vector3(8, 0, -8), Vector3(0, 22, 0))
	p.beam(&"iron", Vector3(0, 0, 9), Vector3(0, 22, 0))
	p.box(&"iron", 0, 12, 0, 0, 21, 0)
	p.drum(&"iron", 0, 0, 8, 11, 2.6)
	# A bedroll and a pack against one log.
	p.slab(&"canvas", 12, 0, 12, 26, 2, 18, 1)
	p.drum(&"canvas", 28, 15, 0, 4, 3.0)
	p.box(&"belt", -26, 0, -2, -24, 7, 3)
	p.hook("campfire", 0, 0)
	p.hook("sit", -24, 0)
	p.hook("sit", 0, 24)
	p.hook("sit", 24, -3)
	return _finish(p)


func _wheel(p: Pen, x: int, y: int, z: int, rad: int) -> void:
	for dy in range(-rad, rad + 1):
		for dz in range(-rad, rad + 1):
			var d := sqrt(float(dy * dy + dz * dz))
			if d <= float(rad) + 0.3 and (d >= float(rad) - 1.2 or absi(dy) <= 0 or absi(dz) <= 0 or absi(absi(dy) - absi(dz)) <= 0):
				p.set_v(&"oak" if d >= float(rad) - 1.2 else &"plank", x, y + dy, z + dz)
	p.box(&"iron", x, y - 1, z - 1, x, y + 1, z + 1)


## Covered trade wagon, tether post, trough, brazier, crates: a carter's stop.
func _cart_rest(sd: int) -> Dictionary:
	var p := Pen.new(pal, 160, 72, 128, sd)
	# Wagon: bed 40 x 22, wheels r 8, canvas tilt on hoops.
	var wx := -36
	p.slab(&"plank", wx, 12, -11, wx + 44, 13, 11, 1)
	p.slab(&"plank", wx, 14, -11, wx + 44, 21, -11, 3)
	p.slab(&"plank", wx, 14, 11, wx + 44, 21, 11, 3)
	p.slab(&"plank", wx, 14, -10, wx, 21, 10, 3)
	p.slab(&"plank", wx + 44, 14, -10, wx + 44, 21, 10, 3)
	for wxo: int in [wx + 8, wx + 36]:
		_wheel(p, wxo, 8, -13, 8)
		_wheel(p, wxo, 8, 13, 8)
		p.box(&"oak", wxo, 8, -12, wxo, 8, 12)
	for i in 12:
		var t := float(i) / 11.0
		var hh := int(round(sin(t * PI) * 14.0))
		var zz := int(round(lerpf(-11.0, 11.0, t)))
		p.slab(&"canvas", wx + 2, 22, zz, wx + 42, 22 + hh, zz, 4)
	p.clear(wx + 3, 22, -9, wx + 41, 33, 9)
	p.box(&"canvas", wx + 6, 14, -8, wx + 20, 20, -1)
	p.drum(&"plank", wx + 30, 4, 14, 22, 4.0)
	p.box(&"oak", wx + 45, 11, -2, wx + 66, 12, -1)
	p.box(&"oak", wx + 45, 11, 1, wx + 66, 12, 2)
	p.box(&"oak", wx + 66, 0, -2, wx + 67, 12, 2)
	# Tether post and trough.
	p.box(&"oak", 44, 0, -30, 46, 20, -28)
	p.box(&"oak", 60, 0, -30, 62, 20, -28)
	p.box(&"oak", 44, 16, -30, 62, 18, -29)
	p.slab(&"plank", 44, 0, -44, 64, 6, -36, 3)
	p.clear(46, 3, -42, 62, 6, -38)
	p.box(&"lead", 46, 3, -42, 62, 4, -38)
	# Fire, seats, goods.
	_fire_ring(p, 30, 30)
	_log_seat(p, 12, 26, 17, 40)
	_log_seat(p, 24, 46, 40, 51)
	p.slab(&"plank", -20, 0, 30, -8, 9, 42, 5)
	p.slab(&"plank", -18, 10, 32, -10, 17, 40, 4)
	p.drum(&"plank", -30, 36, 0, 13, 5.0)
	p.drum(&"iron", -30, 36, 4, 4, 5.3, 4.6)
	p.drum(&"iron", -30, 36, 10, 10, 5.3, 4.6)
	p.dome(&"canvas", -2, 48, 0, 7, 5.0)
	p.tuft(-48, -30, 5)
	p.tuft(58, 20, 4, &"tuft", &"flower")
	p.tuft(-52, 40, 4)
	p.hook("campfire", 30, 30)
	p.hook("cart_stop", wx + 22, -24)
	p.hook("traveller_rest", 14, 33)
	p.hook("traveller_rest", 32, 54)
	p.hook("trade_spot", -14, 50)
	return _finish(p)


func _beehives(sd: int) -> Dictionary:
	var p := Pen.new(pal, 112, 48, 96, sd)
	for b in 2:
		var bz := -22 + b * 36
		p.box(&"oak", -34, 0, bz - 1, -32, 7, bz + 1)
		p.box(&"oak", 32, 0, bz - 1, 34, 7, bz + 1)
		p.box(&"oak", -1, 0, bz - 1, 1, 7, bz + 1)
		p.slab(&"plank", -38, 8, bz - 5, 38, 9, bz + 5, 1)
		for k in 3:
			var hx := -26 + k * 26
			p.dome(&"straw", hx, bz, 10, 12, 6.5, 0.8)
			p.box(&"dark", hx - 1, 11, bz + 6, hx, 12, bz + 6)
	# Wattle windbreak behind, lavender in front.
	for x in range(-44, 45):
		var hh := 20 + int(VoxelVolume.hash3(x / 4, sd, 3) * 3.0)
		p.slab(&"wood" if (x / 4) % 2 == 0 else &"plank", x, 0, -40, x, hh, -39, 3)
	for k in 5:
		p.tuft(-40 + k * 20, 34 + (k % 2) * 5, 6, &"tuft", &"flower")
	p.tuft(-46, 4, 4)
	p.tuft(46, -8, 5)
	p.hook("work_station:beekeeper", 0, -4)
	return _finish(p)


func _scarecrow_figure(p: Pen, x: int, z: int) -> void:
	p.box(&"wood", x, 0, z, x + 1, 30, z + 1)
	p.box(&"wood", x - 11, 22, z, x + 12, 23, z + 1)
	p.slab(&"canvas", x - 4, 12, z - 1, x + 5, 25, z + 2, 5)
	p.slab(&"canvas", x - 11, 21, z - 1, x - 6, 25, z + 2, 5)
	p.slab(&"canvas", x + 7, 21, z - 1, x + 12, 25, z + 2, 5)
	p.box(&"canvas", x - 2, 26, z - 2, x + 3, 32, z + 3)
	p.box(&"dark", x - 1, 29, z + 3, x - 1, 30, z + 3)
	p.box(&"dark", x + 2, 29, z + 3, x + 2, 30, z + 3)
	p.box(&"straw", x - 5, 33, z - 5, x + 6, 33, z + 6)
	p.box(&"straw", x - 2, 34, z - 2, x + 3, 37, z + 3)
	p.box(&"straw", x - 13, 20, z, x - 12, 22, z + 1)
	p.box(&"straw", x + 13, 20, z, x + 14, 22, z + 1)


func _wall_run(p: Pen, x0: int, z0: int, x1: int, z1: int, h := 15) -> void:
	var n := maxi(absi(x1 - x0), absi(z1 - z0))
	for i in n + 1:
		var x := x0 + int(round(float(x1 - x0) * float(i) / float(maxi(n, 1))))
		var z := z0 + int(round(float(z1 - z0) * float(i) / float(maxi(n, 1))))
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				if absi(dx) + absi(dz) > 5:
					continue
				var top := h - (1 if (absi(dx) > 2 or absi(dz) > 2) else 0)
				for y in top:
					var vx := p.cx + x + dx
					var vz := p.cz + z + dz
					if vx >= 0 and vz >= 0 and vx < p.size.x and vz < p.size.z:
						p.vol.set_voxel(vx, p.gy + y, vz, Masonry.rubble(p.pal, vx, p.gy + y, vz, &"cobble"))
		if i % 5 < 3:
			p.box(&"stone", x - 1, h, z - 1, x + 1, h + 2, z + 1)


func _scarecrow(sd: int) -> Dictionary:
	var p := Pen.new(pal, 112, 56, 112, sd)
	_wall_run(p, -48, -48, 10, -48)
	_wall_run(p, -48, -48, -48, 20)
	# Field gate in the wall's line.
	p.box(&"oak", 18, 0, -50, 20, 22, -47)
	p.box(&"oak", 44, 0, -50, 46, 22, -47)
	for y: int in [5, 11, 17]:
		p.slab(&"plank", 21, y, -49, 43, y + 1, -48, 2)
	p.beam(&"plank", Vector3(21, 5, -49), Vector3(43, 18, -49))
	_scarecrow_figure(p, 0, 4)
	# A few rows of crop at its feet: ridges, not single stalks.
	for row in 4:
		p.slab(&"soil", -36, 0, -22 + row * 14, 40, 1, -17 + row * 14, 1)
		for k in 6:
			p.tuft(-30 + k * 13, -19 + row * 14, 5 + (k % 2), &"crop")
	p.hook("work_station:farmhand", 12, 20)
	return _finish(p)


func _log_stack(p: Pen, x: int, z: int, len: int, rows: int) -> void:
	for r2 in rows:
		for k in rows - r2:
			var zz := z + k * 6 + r2 * 3
			p.slab(&"trunk", x, r2 * 5, zz, x + len, r2 * 5 + 4, zz + 4, 9)
			p.box(&"plank", x, r2 * 5 + 1, zz + 1, x, r2 * 5 + 3, zz + 3)
			p.box(&"plank", x + len, r2 * 5 + 1, zz + 1, x + len, r2 * 5 + 3, zz + 3)
	p.box(&"oak", x + 4, 0, z - 2, x + 5, rows * 5 + 3, z - 1)
	p.box(&"oak", x + len - 5, 0, z - 2, x + len - 4, rows * 5 + 3, z - 1)


func _woodcutters(sd: int) -> Dictionary:
	var p := Pen.new(pal, 192, 80, 160, sd)
	# Lean-to shelter: posts, a plank roof falling to the back, a cot inside.
	for px: int in [-70, -30]:
		p.box(&"oak", px, 0, -50, px + 2, 34, -48)
		p.box(&"oak", px, 0, -22, px + 2, 22, -20)
	for i in 34:
		var y := 36 - int(float(i) * 0.42)
		p.slab(&"plank", -74, y, -54 + i, -24, y + 1, -54 + i, 1)
	p.slab(&"plank", -66, 0, -46, -36, 5, -34, 3)
	p.slab(&"canvas", -66, 6, -46, -36, 7, -34, 1)
	_log_stack(p, 10, -60, 40, 4)
	_log_stack(p, 30, 30, 32, 3)
	# Sawbuck with a log across it, chopping block with an axe.
	p.beam(&"oak", Vector3(-10, 0, 10), Vector3(-2, 16, 18), 2)
	p.beam(&"oak", Vector3(-2, 0, 10), Vector3(-10, 16, 18), 2)
	p.beam(&"oak", Vector3(-10, 0, 34), Vector3(-2, 16, 42), 2)
	p.beam(&"oak", Vector3(-2, 0, 34), Vector3(-10, 16, 42), 2)
	p.slab(&"trunk", -8, 10, 4, -3, 14, 48, 9)
	p.drum(&"trunk", -40, 20, 0, 8, 6.0)
	p.drum(&"plank", -40, 20, 9, 9, 6.0)
	p.box(&"oak", -40, 10, 20, -40, 22, 20)
	p.box(&"iron", -43, 19, 20, -41, 22, 20)
	_fire_ring(p, -50, 48)
	_log_seat(p, -70, 40, -65, 56)
	_log_seat(p, -58, 62, -42, 67)
	for k in 5:
		p.drum(&"trunk", 60 + (k % 3) * 9, -6 + (k / 3) * 12, 0, 5 + (k % 2) * 2, 4.0)
	p.tuft(70, 50, 5)
	p.tuft(-80, 10, 4)
	p.hook("work_station:woodcutter", -34, 28)
	p.hook("work_station:woodcutter", -14, 26)
	p.hook("campfire", -50, 48)
	p.hook("sit", -72, 48)
	return _finish(p)


func _fallen_tree(sd: int) -> Dictionary:
	var p := Pen.new(pal, 256, 56, 96, sd)
	# The trunk lies across the verge: root plate at one end, sawn rounds where carters cut a way through.
	p.slab(&"trunk", -110, 0, -6, -20, 10, 5, 23)
	p.box(&"plank", -20, 1, -5, -20, 9, 4)
	p.drum(&"dirt", -116, 0, 0, 20, 12.0)
	p.clear(-128, 0, -12, -119, 22, 12)
	p.clear(-110, 0, -12, -104, 22, 12)
	p.slab(&"trunk", -110, 0, -6, -105, 10, 5, 23)
	for k in 4:
		p.beam(&"trunk", Vector3(-116, 10, 0), Vector3(-122, 4 + k * 5, -10 + k * 7), 2)
	for k in 3:
		p.slab(&"trunk", -6 + k * 16, 0, -6 + k * 3, 4 + k * 16, 10, 5 + k * 3, 23)
		p.box(&"plank", -6 + k * 16, 1, -5 + k * 3, -6 + k * 16, 9, 4 + k * 3)
		p.box(&"plank", 4 + k * 16, 1, -5 + k * 3, 4 + k * 16, 9, 4 + k * 3)
	p.slab(&"trunk", 60, 0, 4, 110, 8, 12, 23)
	p.beam(&"trunk", Vector3(-70, 10, 0), Vector3(-58, 26, -16), 2)
	p.beam(&"trunk", Vector3(-50, 10, 2), Vector3(-44, 24, 18), 2)
	p.drum(&"trunk", 30, -30, 0, 7, 7.0)
	p.drum(&"plank", 30, -30, 8, 8, 7.0)
	p.box(&"moss", -90, 11, -4, -60, 11, 3)
	p.box(&"moss", -40, 11, -2, -28, 11, 4)
	p.tuft(-80, 16, 5, &"fern")
	p.tuft(-30, -16, 5, &"fern")
	p.tuft(80, -14, 4)
	p.hook("path_detour", 0, 30)
	p.hook("ambush_point", -90, -24)
	return _finish(p)


func _hut(p: Pen, x: int, z: int, w: int, d: int, h: int) -> void:
	p.slab(&"cobble", x - w, 0, z - d, x + w, 3, z + d, 2)
	p.slab(&"plast", x - w + 1, 4, z - d + 1, x + w - 1, h, z + d - 1, 6)
	p.clear(x - w + 3, 1, z - d + 3, x + w - 3, h, z + d - 3)
	for cxs: int in [x - w, x + w - 1]:
		for czs: int in [z - d, z + d - 1]:
			p.box(&"oak", cxs, 0, czs, cxs + 1, h, czs + 1)
	p.box(&"oak", x - w, h - 1, z - d, x + w, h, z - d)
	p.box(&"oak", x - w, h - 1, z + d, x + w, h, z + d)
	p.clear(x - 4, 1, z + d - 3, x + 3, 28, z + d + 1)
	p.box(&"oak", x - 6, 0, z + d, x - 5, 30, z + d)
	p.box(&"oak", x + 4, 0, z + d, x + 5, 30, z + d)
	p.box(&"oak", x - 6, 29, z + d, x + 5, 30, z + d)
	for i in w + 4:
		p.slab(&"straw", x - w - 3 + i, h + 1 + i, z - d - 3, x - w - 3 + i, h + 2 + i, z + d + 3, 1)
		p.slab(&"straw", x + w + 3 - i, h + 1 + i, z - d - 3, x + w + 3 - i, h + 2 + i, z + d + 3, 1)
		p.slab(&"plast", x - w + i, h + 1, z - d + 1, x + w - i, h + i, z - d + 1, 6)
		p.slab(&"plast", x - w + i, h + 1, z + d - 1, x + w - i, h + i, z + d - 1, 6)
	p.box(&"ridge", x - 1, h + w + 4, z - d - 3, x, h + w + 5, z + d + 3)


## Drystone sheepfold with a hurdle gate and a shepherd's hut.
func _fold(sd: int) -> Dictionary:
	var p := Pen.new(pal, 224, 80, 224, sd)
	var pts := [Vector2i(-90, -80), Vector2i(40, -90), Vector2i(92, -30), Vector2i(86, 60), Vector2i(20, 92), Vector2i(-80, 70)]
	for i in pts.size():
		var a: Vector2i = pts[i]
		var b: Vector2i = pts[(i + 1) % pts.size()]
		if i == 3:
			# Gap with a hurdle gate.
			var m := Vector2i((a.x * 2 + b.x) / 3, (a.y * 2 + b.y) / 3)
			_wall_run(p, a.x, a.y, m.x, m.y, 16)
			var m2 := Vector2i((a.x + b.x * 2) / 3, (a.y + b.y * 2) / 3)
			_wall_run(p, m2.x, m2.y, b.x, b.y, 16)
			p.beam(&"wood", Vector3(m.x, 4, m.y), Vector3(m2.x, 4, m2.y), 2)
			p.beam(&"wood", Vector3(m.x, 11, m.y), Vector3(m2.x, 11, m2.y), 2)
			p.beam(&"wood", Vector3(m.x, 4, m.y), Vector3(m2.x, 12, m2.y))
		else:
			_wall_run(p, a.x, a.y, b.x, b.y, 16)
	_hut(p, -40, -40, 16, 14, 26)
	p.slab(&"plank", 30, 0, -70, 60, 5, -62, 3)
	p.clear(32, 3, -68, 58, 5, -64)
	p.dome(&"hay", 50, 20, 0, 12, 11.0)
	p.box(&"oak", -8, 0, 30, -7, 20, 31)
	for k in 5:
		p.tuft(-60 + k * 30, 40 - (k % 2) * 60, 4 + (k % 2))
	p.hook("work_station:shepherd", -40, -18)
	p.hook("graze_area", 20, 10)
	return _finish(p)


func _hay_rick(sd: int) -> Dictionary:
	var p := Pen.new(pal, 128, 64, 96, sd)
	p.drum(&"wood", -24, 0, 0, 1, 20.0)
	p.dome(&"hay", -24, 0, 2, 34, 19.0, 0.8)
	p.box(&"wood", -24, 36, 0, -24, 42, 0)
	p.slab(&"plank", 14, 10, -10, 50, 11, 10, 1)
	p.slab(&"plank", 14, 12, -10, 50, 17, -10, 3)
	p.slab(&"plank", 14, 12, 10, 50, 17, 10, 3)
	_wheel(p, 24, 8, -12, 8)
	_wheel(p, 24, 8, 12, 8)
	p.box(&"oak", 24, 8, -11, 24, 8, 11)
	p.beam(&"oak", Vector3(50, 10, -4), Vector3(62, 0, -4), 2)
	p.beam(&"oak", Vector3(50, 10, 3), Vector3(62, 0, 3), 2)
	p.dome(&"hay", 34, 0, 12, 8, 9.0)
	p.beam(&"wood", Vector3(-4, 0, 22), Vector3(-10, 30, 12))
	p.hook("work_station:farmhand", 0, 26)
	p.hook("hide_spot", -24, -22)
	return _finish(p)


func _lean_to(sd: int) -> Dictionary:
	var p := Pen.new(pal, 112, 64, 96, sd)
	p.box(&"oak", -30, 0, 10, -28, 32, 12)
	p.box(&"oak", 28, 0, 10, 30, 32, 12)
	p.box(&"oak", -30, 31, 10, 30, 32, 12)
	for i in 36:
		var y := 33 - int(float(i) * 0.9)
		if y < 0:
			break
		p.slab(&"thatch", -34, y, 10 - i, 34, y + 1, 10 - i, 1)
	p.slab(&"canvas", -18, 0, -14, 4, 2, -2, 1)
	p.box(&"oak", 40, 0, -20, 41, 28, -19)
	p.box(&"oak", 40, 0, 0, 41, 28, 1)
	p.box(&"oak", 40, 27, -20, 41, 28, 1)
	p.slab(&"belt", 40, 10, -16, 40, 26, -4, 8)
	_fire_ring(p, 0, 30)
	_log_seat(p, -22, 26, -17, 38)
	p.tuft(-44, 20, 5, &"fern")
	p.hook("work_station:hunter", 14, 22)
	p.hook("sit", -24, 32)
	return _finish(p)


func _stones(sd: int) -> Dictionary:
	var p := Pen.new(pal, 176, 72, 176, sd)
	for i in 7:
		var a := float(i) * TAU / 7.0 + 0.2
		var x := int(cos(a) * 64.0)
		var z := int(sin(a) * 64.0)
		var hh := 30 + int(p.r(i) * 22.0)
		for y in hh:
			var rr := 5.5 - 2.6 * float(y) / float(hh) + 0.8 * sin(float(y) * 0.5 + float(i))
			p.drum(&"stone", x + int(float(y) * 0.06 * float(i % 3 - 1)), z, y, y, rr)
		p.box(&"moss", x - 4, 0, z - 4, x + 4, 2, z + 4)
	p.slab(&"dstone", -9, 0, -6, 9, 6, 6, 3)
	p.slab(&"stone", -11, 7, -7, 11, 8, 7, 2)
	for k in 6:
		var a2 := float(k) * TAU / 6.0
		p.tuft(int(cos(a2) * 30.0), int(sin(a2) * 30.0), 4, &"tuft", &"flower")
	p.hook("pray", 0, 14)
	return _finish(p)


func _stall(sd: int) -> Dictionary:
	var p := Pen.new(pal, 80, 64, 64, sd)
	for px: int in [-28, 26]:
		for pz: int in [-14, 12]:
			p.box(&"oak", px, 0, pz, px + 1, 38 if pz < 0 else 34, pz + 1)
	p.slab(&"plank", -28, 12, -6, 27, 13, 13, 1)
	p.slab(&"plank", -28, 0, 12, 27, 11, 13, 4)
	var cols: Array[StringName] = [&"paint", &"canvas"]
	for i in 30:
		var y := 39 - int(float(i) * 0.16)
		p.slab(cols[(sd + i / 5) % 2], -31, y, -16 + i, 30, y, -16 + i, 1)
	for k in 4:
		p.box(&"plank", -24 + k * 13, 14, 0, -16 + k * 13, 17, 8)
		p.box(&"flower" if k % 2 == 0 else &"hay", -23 + k * 13, 18, 1, -17 + k * 13, 18 + (k % 2), 7)
	p.drum(&"plank", 36, 4, 0, 12, 4.5)
	p.hook("trade_spot", 0, 22)
	return _finish(p)


func _training_yard(sd: int) -> Dictionary:
	var p := Pen.new(pal, 224, 64, 224, sd)
	# Post-and-rail ring with a gap toward the smithy, pells, a weapon rack, a straw target.
	for i in 16:
		if i == 12:
			continue
		var a := float(i) * TAU / 16.0
		var b := float(i + 1) * TAU / 16.0
		var pa := Vector3(cos(a) * 100.0, 0.0, sin(a) * 100.0)
		var pb := Vector3(cos(b) * 100.0, 0.0, sin(b) * 100.0)
		p.box(&"oak", int(pa.x) - 1, 0, int(pa.z) - 1, int(pa.x) + 1, 18, int(pa.z) + 1)
		if i != 11:
			p.beam(&"plank", pa + Vector3(0, 8, 0), pb + Vector3(0, 8, 0), 2)
			p.beam(&"plank", pa + Vector3(0, 14, 0), pb + Vector3(0, 14, 0), 2)
	for k in 3:
		var x := -40 + k * 40
		p.box(&"oak", x, 0, -30, x + 2, 30, -28)
		p.box(&"oak", x - 8, 20, -30, x + 10, 22, -28)
		p.slab(&"straw", x - 2, 10, -32, x + 4, 26, -26, 4)
		p.box(&"canvas", x - 1, 27, -31, x + 3, 31, -27)
	p.box(&"oak", 50, 0, 40, 51, 26, 41)
	p.box(&"oak", 76, 0, 40, 77, 26, 41)
	p.box(&"oak", 50, 22, 40, 77, 23, 41)
	p.box(&"oak", 50, 8, 40, 77, 9, 41)
	for k in 4:
		p.box(&"iron", 55 + k * 6, 4, 42, 55 + k * 6, 30, 42)
	p.drum(&"straw", -60, 40, 0, 20, 9.0)
	p.drum(&"paint", -60, 49, 8, 14, 3.0)
	p.hook("work_station:drill", 0, 0)
	return _finish(p, false)


func _lamp_post(sd: int) -> Dictionary:
	var p := Pen.new(pal, 24, 64, 24, sd)
	p.drum(&"cobble", 0, 0, 0, 1, 3.0)
	p.box(&"oak", -1, 0, -1, 0, 44, 0)
	p.box(&"oak", -1, 43, -1, 0, 44, 6)
	p.box(&"iron", -2, 36, 4, 1, 36, 7)
	p.box(&"lamp", -1, 37, 5, 0, 40, 6)
	p.box(&"iron", -2, 41, 4, 1, 41, 7)
	p.light(p.cx, 39 + p.gy, p.cz + 6, Color(1.0, 0.78, 0.46), 1.8, 7.0)
	return _finish(p, false)


func _bench(sd: int) -> Dictionary:
	var p := Pen.new(pal, 48, 32, 24, sd)
	p.box(&"oak", -14, 0, -3, -12, 7, 3)
	p.box(&"oak", 12, 0, -3, 14, 7, 3)
	p.slab(&"plank", -16, 8, -4, 16, 9, 4, 1)
	p.slab(&"plank", -16, 10, -4, 16, 16, -4, 3)
	p.hook("sit", 0, 6)
	return _finish(p, false)


func _barrels(sd: int) -> Dictionary:
	var p := Pen.new(pal, 64, 40, 48, sd)
	for k in 3:
		var x := -16 + k * 14
		var z := -4 + (k % 2) * 10
		p.drum(&"plank", x, z, 0, 13, 5.0)
		p.drum(&"iron", x, z, 3, 3, 5.3, 4.6)
		p.drum(&"iron", x, z, 10, 10, 5.3, 4.6)
	p.slab(&"plank", 14, 0, -14, 26, 10, -4, 5)
	p.slab(&"canvas", -6, 0, 10, 4, 5, 18, 2)
	p.dome(&"canvas", -1, 14, 6, 4, 5.0)
	return _finish(p, false)
