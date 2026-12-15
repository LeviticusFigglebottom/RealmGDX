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

	var col_faces: Variant = null      # collision taken early (col_mark): what is drawn after it has none

	func r(k: int) -> float:
		return VoxelVolume.hash3(sd, k * 31 + 7, 913)

	## One fixed shade of a group (index wraps).
	func one(group: StringName, k: int) -> int:
		var ids: Array = pal.groups[group]
		return ids[posmod(k, ids.size())]

	## Box of one id, in prop coords.
	func fill(id_v: int, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
		if cx + x1 < 0 or gy + y1 < 0 or cz + z1 < 0 or cx + x0 >= size.x or gy + y0 >= size.y or cz + z0 >= size.z:
			return
		vol.fill_box(Vector3i(maxi(cx + x0, 0), maxi(gy + y0, 0), maxi(cz + z0, 0)),
			Vector3i(mini(cx + x1, size.x - 1), mini(gy + y1, size.y - 1), mini(cz + z1, size.z - 1)), id_v)

	## Solid disc layers of one id (row fills: fast for big mounds).
	func disc(id_v: int, x: int, z: int, y0: int, y1: int, rad: float) -> void:
		var ri := int(floor(rad))
		for dz in range(-ri, ri + 1):
			var hw := int(floor(sqrt(maxf(rad * rad - float(dz * dz), 0.0))))
			fill(id_v, x - hw, y0, z + dz, x + hw, y1, z + dz)

	## Round one let cloth, ropes and leaves drawn after this mark go without collision. The camera gate counts a
	## lens inside any drawn solid, so everything a pen draws collides now; the call sites stay as markers.
	func col_mark() -> void:
		pass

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


## VoxelVolume.build_mesh / build_collision take their offset in voxels (it is scaled with the mesh); `off` here
## and in build_structure is the same offset in metres, which lights, doors and chimney tops are written in.
## Collision triangles INSIDE solid masses: one horizontal sheet every half metre wherever two stacked voxels are
## both solid. The surface trimesh alone cannot tell a capsule (or a camera probe) that it sits wholly inside a
## chimney breast, a plinth or a haystack, because it touches no face there; with the sheets it always does.
static func solid_slices(vol: VoxelVolume, off: Vector3, out: PackedVector3Array) -> void:
	var sz := vol.get_size()
	var data := vol.get_data()
	var layer := sz.x * sz.z
	for y in range(3, sz.y - 1, 8):
		var active := {}                    # Vector2i(x0, x1) -> first z of an open rectangle
		for z in sz.z + 1:
			var runs := {}
			if z < sz.z:
				var row := sz.x * z + layer * y
				var x := 0
				while x < sz.x:
					if data[row + x] != 0 and data[row + x + layer] != 0:
						var x0 := x
						while x < sz.x and data[row + x] != 0 and data[row + x + layer] != 0:
							x += 1
						if x - x0 >= 3:
							runs[Vector2i(x0, x)] = true
					else:
						x += 1
			for k: Vector2i in active.keys():
				if not runs.has(k):
					var z0: int = active[k]
					if z - z0 >= 3:
						var yy := float(y + 1) * S + off.y
						var a := Vector3(float(k.x) * S + off.x, yy, float(z0) * S + off.z)
						var b := Vector3(float(k.y) * S + off.x, yy, float(z0) * S + off.z)
						var c := Vector3(float(k.y) * S + off.x, yy, float(z) * S + off.z)
						var d := Vector3(float(k.x) * S + off.x, yy, float(z) * S + off.z)
						out.append(a); out.append(b); out.append(c)
						out.append(a); out.append(c); out.append(d)
					active.erase(k)
			for k2: Vector2i in runs:
				if not active.has(k2):
					active[k2] = z


func _finish(p: Pen, _with_collision := true) -> Dictionary:
	p.footing()
	var off := Vector3(-float(p.cx) - 0.5, -float(p.gy), -float(p.cz) - 0.5) * S
	var mesh: ArrayMesh = p.vol.build_mesh(Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, off / S)
	var col := PackedVector3Array()
	var faces: Variant = p.vol.build_collision(Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, off / S)
	if faces is PackedVector3Array:
		col = faces
	solid_slices(p.vol, off, col)
	return {"mesh": mesh, "col": col, "size": Vector3(p.size) * S, "lights": _lights_at(p, off), "hooks": p.hooks, "vol": p.vol,
		"gy": p.gy}


## Pen lights are written in volume voxels; a prefab's are in metres from its origin.
func _lights_at(p: Pen, off: Vector3) -> Array:
	var out: Array = []
	for l: Dictionary in p.lights:
		var d := l.duplicate()
		d["pos"] = (l["pos"] as Vector3) + off
		out.append(d)
	return out


# ------------------------------------------------------------------ buildings (existing frame-first builders)

## kind: cottage | farmstead | smithy_house, or any M4 / M5 structure type. Front is +Z.
func structure(kind: String, seed_v: int, ctx: Dictionary = {}) -> Dictionary:
	var key := "s|%s|%d" % [kind, seed_v]
	if not _cache.has(key):
		_cache[key] = build_structure(kind, seed_v, ctx)
	return _cache[key]


## Uncached and safe to call from worker threads (touches nothing shared but the read-only palette).
func build_structure(kind: String, seed_v: int, ctx: Dictionary = {}) -> Dictionary:
	return finish_structure(grow_structure(kind, seed_v, ctx))


## The slow half of a building: its grammar fills a volume. Returns {vol, meta}; meta holds only ints, floats,
## strings, arrays and dictionaries of them (it is written as JSON by the craft job's cache).
func grow_structure(kind: String, seed_v: int, ctx: Dictionary = {}) -> Dictionary:
	var biome := StringName(String(ctx.get("biome", "temperate_meadow")))
	var culture := StringName(String(ctx.get("culture", "hearthfolk")))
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
		# Bare pad (lawn, path) goes altogether: where a lot overhangs a terrace it hung in the air as a green slab.
		for pz in lot.z + 4:
			for px in lot.x + 4:
				if vol.get_column_top(px, pz) <= gy + 1:
					vol.fill_box(Vector3i(px, 0, pz), Vector3i(px, gy + 1, pz), 0)
		var meta := {"m": 1, "m5": m5, "lot": [lot.x, lot.y, lot.z], "gy": gy, "lights": []}
		for op: Variant in res.get("ops_placed", []):
			if op is Dictionary and String((op as Dictionary).get("op", "")) == "waterwheel":
				# The wheel turns: it is its own mesh (mill_wheel), so the builder's still one comes out.
				var lo_p := Vector3i((op as Dictionary)["min_p"])
				var hi_p := Vector3i((op as Dictionary)["max_p"])
				vol.fill_box(Vector3i(lo_p.x, 0, lo_p.z), hi_p, 0)
				meta["wheel"] = [lo_p.x, lo_p.y, lo_p.z, hi_p.x, hi_p.y, hi_p.z]
		for l: Variant in res.get("lights", []):
			if l is Dictionary and (l as Dictionary).has("pos"):
				var lp: Variant = (l as Dictionary)["pos"]
				var v3 := Vector3(lp) if (lp is Vector3 or lp is Vector3i) else Vector3.ZERO
				var lc: Color = (l as Dictionary).get("color", Color(1.0, 0.72, 0.4))
				(meta["lights"] as Array).append([v3.x, v3.y, v3.z, lc.r, lc.g, lc.b, lc.a])
		if res.has("door_world_pos"):
			var dw := Vector3i(res["door_world_pos"])
			meta["door"] = [dw.x, dw.y, dw.z]
		return {"vol": vol, "meta": meta}
	var plan2 := CottageGrammar.plan_for({type = kind, plan_seed = seed_v}, {culture = String(culture), biome = String(biome)})
	if CottageGrammar.plan_refused(plan2) != "":
		plan2 = CottageGrammar.plan_for({type = "cottage", plan_seed = seed_v}, {culture = String(culture), biome = String(biome)})
	var pf := CottageGrammar.prefab(plan2)
	var sz: Vector3i = pf.size
	var lo: Vector3i = pf.lo
	var hi: Vector3i = pf.hi
	return {"vol": pf.vol, "meta": {"m": 2, "size": [sz.x, sz.y, sz.z], "lo": [lo.x, lo.y, lo.z], "hi": [hi.x, hi.y, hi.z], "y0": int(pf.y0)}}


static func _v3i(a: Variant) -> Vector3i:
	var arr: Array = a
	return Vector3i(int(arr[0]), int(arr[1]), int(arr[2]))


## The fast half: mesh, collision, lights, door and chimney from a grown volume.
func finish_structure(g: Dictionary) -> Dictionary:
	var vol: VoxelVolume = g["vol"]
	var meta: Dictionary = g["meta"]
	if int(meta["m"]) == 1:
		var lot := _v3i(meta["lot"])
		var gy := int(meta["gy"])
		var off := Vector3(-float(lot.x + 4) * 0.5, -float(gy), -float(lot.z + 4) * 0.5) * S
		var out := {}
		if meta.has("wheel"):
			var w: Array = meta["wheel"]
			var lo_p := Vector3i(int(w[0]), int(w[1]), int(w[2]))
			var hi_p := Vector3i(int(w[3]), int(w[4]), int(w[5]))
			out["wheel"] = {"axle": (Vector3(lo_p + hi_p) * 0.5 + Vector3(0.5, 0.5, 0.5)) * S + off,
				"radius": float(hi_p.y - lo_p.y + 1) * 0.5 * S, "width": float(hi_p.x - lo_p.x + 1) * S}
		var lights: Array = []
		for l: Array in meta["lights"]:
			lights.append({"pos": Vector3(float(l[0]), float(l[1]), float(l[2])) * S + off,
				"color": Color(float(l[3]), float(l[4]), float(l[5]), float(l[6])), "energy": 1.5, "range": 6.0})
		var scol: PackedVector3Array = vol.build_collision(Vector2i(0, 0), Vector2i(lot.x + 4, lot.z + 4), S, off / S)
		solid_slices(vol, off, scol)
		out.merge({"mesh": vol.build_mesh(Vector2i(0, 0), Vector2i(lot.x + 4, lot.z + 4), S, off / S),
			"col": scol,
			"size": Vector3(lot) * S, "lights": lights, "hooks": [], "top": _chimney_top(vol, off)})
		if meta.has("door"):
			out["door"] = Vector3(_v3i(meta["door"])) * S + off
		return out
	var sz := _v3i(meta["size"])
	var lo2 := _v3i(meta["lo"])
	var hi2 := _v3i(meta["hi"])
	var y0 := int(meta["y0"])
	var off2 := Vector3(-float(lo2.x + hi2.x + 1) * 0.5, -float(y0), -float(lo2.z + hi2.z + 1) * 0.5) * S
	var ccol: PackedVector3Array = vol.build_collision(Vector2i(0, 0), Vector2i(sz.x, sz.z), S, off2 / S)
	solid_slices(vol, off2, ccol)
	return {"mesh": vol.build_mesh(Vector2i(0, 0), Vector2i(sz.x, sz.z), S, off2 / S),
		"col": ccol,
		"size": Vector3(hi2 - lo2 + Vector3i.ONE) * S, "lights": [{"pos": Vector3(0.0, 1.4, 0.0), "color": Color(1.0, 0.70, 0.38), "energy": 1.4, "range": 6.5}],
		"hooks": [], "top": _chimney_top(vol, off2)}


## Where smoke leaves a building: the centre of its highest voxels when that is a chimney-sized cap (m, prefab
## space), or Vector3.INF when the highest thing is a roof ridge.
func _chimney_top(vol: VoxelVolume, off: Vector3) -> Vector3:
	var sz := vol.get_size()
	var data := vol.get_data()
	for y in range(sz.y - 1, 0, -1):
		var acc := Vector3.ZERO
		var cnt := 0
		for z in sz.z:
			var row := sz.x * (z + sz.z * y)
			for x in sz.x:
				if data[row + x] != 0:
					acc += Vector3(float(x) + 0.5, float(y) + 1.0, float(z) + 0.5)
					cnt += 1
		if cnt > 0:
			return (acc / float(cnt) * S + off) if cnt <= 120 else Vector3.INF
	return Vector3.INF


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
		"bunting": out = _bunting(seed_v)
		"sign": out = _sign(seed_v)
		"crates": out = _crates(seed_v)
		"woodpile": out = _woodpile(seed_v)
		"garden": out = _garden(seed_v)
		"forge_yard": out = _forge_yard(seed_v)
		"handcart": out = _handcart(seed_v)
		"tree_ring": out = _tree_ring(seed_v)
		"notice_board": out = _notice_board(seed_v)
		"market_fountain": out = _fountain(seed_v)
		"flower_tubs": out = _flower_tubs(seed_v)
		"hitching_rail": out = _hitching_rail(seed_v)
		"waygate": out = _waygate(seed_v)
		"quarry_crane": out = _quarry_crane(seed_v)
		"barrow_arch": out = _barrow_arch(seed_v)
		"jetty": out = _jetty(seed_v)
		"stone_bridge": out = _bridge(seed_v)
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
			# Leaf mass in 2 x 2 x 2 clumps of the bush shades (never one flat colour per piece), a few clumps
			# knocked out of the faces, and a ragged top of fern clumps at three heights.
			for cy in range(3, top - 3, 2):
				for cz in range(0, 8, 2):
					for cx in range(0, 8, 2):
						var hv := VoxelVolume.hash3(cx + variant * 13, cy, cz + 300)
						var shell := cx == 0 or cx == 6 or cz == 0 or cz == 6
						if shell and hv > 0.84:
							continue
						p.vol.fill_box(Vector3i(cx, p.gy + cy, cz), Vector3i(cx + 1, p.gy + mini(cy + 1, top - 4), cz + 1),
							ids2[int(hv * 97.0) % ids2.size()])
			for cz2 in range(0, 8, 2):
				for cx2 in range(0, 8, 2):
					var ht := VoxelVolume.hash3(cx2 + variant * 7, 77, cz2)
					var cap := top - 3 + int(ht * 3.0)
					p.vol.fill_box(Vector3i(cx2, p.gy + top - 4, cz2), Vector3i(cx2 + 1, p.gy + cap, cz2 + 1),
						ids3[int(ht * 89.0) % ids3.size()])
			if variant == 1:
				var fcap := top - 3 + int(VoxelVolume.hash3(2 + variant * 7, 77, 2) * 3.0)
				p.box(&"flower", 2, fcap + 1, 2, 3, fcap + 1, 3)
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


func _crate(p: Pen, x: int, y: int, z: int, n: int, k: int) -> void:
	p.fill(p.one(&"plank", k), x, y, z, x + n - 1, y + n - 1, z + n - 1)
	var d := p.one(&"oak", k)
	for e: Array in [[0, 0], [n - 1, 0], [0, n - 1], [n - 1, n - 1]]:
		p.fill(d, x + int(e[0]), y, z + int(e[1]), x + int(e[0]), y + n - 1, z + int(e[1]))
	p.fill(d, x, y + n - 1, z, x + n - 1, y + n - 1, z)
	p.fill(d, x, y + n - 1, z + n - 1, x + n - 1, y + n - 1, z + n - 1)
	p.fill(d, x, y + n - 1, z, x, y + n - 1, z + n - 1)
	p.fill(d, x + n - 1, y + n - 1, z, x + n - 1, y + n - 1, z + n - 1)


func _sack(p: Pen, x: int, z: int, k: int) -> void:
	var c := p.one(&"canvas", k)
	p.fill(c, x - 3, 0, z - 2, x + 3, 4, z + 2)
	p.fill(c, x - 2, 5, z - 2, x + 2, 6, z + 2)
	p.fill(p.one(&"rope", 0), x - 1, 7, z - 1, x, 8, z)


func _barrel(p: Pen, x: int, z: int, y0 := 0) -> void:
	p.drum(&"plank", x, z, y0, y0 + 13, 4.6)
	p.drum(&"iron", x, z, y0 + 3, y0 + 3, 5.0, 4.2)
	p.drum(&"iron", x, z, y0 + 10, y0 + 10, 5.0, 4.2)
	p.drum(&"dark", x, z, y0 + 13, y0 + 13, 3.4)


## A market stall: the counter is at the origin with the vendor behind it (-Z) and the customer in front (+Z), a
## striped awning over both, goods on the board, crates, sacks and a barrel at the ends. Three trades by seed.
func _stall(sd: int) -> Dictionary:
	var p := Pen.new(pal, 128, 64, 96, sd)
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
	p.col_mark()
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
	# Goods.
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
			p.fill(p.one(&"iron", 0), -8, 30, -24, -3, 35, -24)
			p.fill(p.one(&"iron", 1), 6, 29, -24, 12, 35, -24)
	# Stock at the ends, and a lantern on the front rail.
	_crate(p, 34, 0, -22, 12, sd)
	_crate(p, 36, 12, -20, 9, sd + 1)
	_crate(p, 35, 0, -6, 10, sd + 2)
	_barrel(p, -40, -16)
	_sack(p, -40, 0, 1)
	_sack(p, -44, 9, 2)
	p.fill(p.one(&"iron", 0), 20, 31, 14, 20, 35, 14)
	p.fill(p.one(&"lamp", 0), 19, 27, 13, 21, 30, 15)
	p.fill(p.one(&"iron", 0), 19, 26, 13, 21, 26, 15)
	p.light(p.cx + 20, 29 + p.gy, p.cz + 16, Color(1.0, 0.76, 0.42), 1.5, 6.0)
	p.hook("trade_spot", 0, 18)
	return _finish(p)


## Bunting: a rope between two poles 12 m apart, with two-colour pennants. Only the poles collide.
func _bunting(sd: int) -> Dictionary:
	var p := Pen.new(pal, 200, 72, 16, sd)
	for px: int in [-97, 95]:
		p.drum(&"cobble", px, 0, 0, 1, 3.0)
		p.box(&"oak", px, 0, -1, px + 1, 62, 0)
		p.box(&"iron", px - 1, 60, -2, px + 2, 60, 1)
	p.col_mark()
	var cols: Array[int] = [p.one(&"paint", 0), p.one(&"canvas", 2), p.one(&"paint", 1), p.one(&"hay", 2)]
	var drops: Array[int] = [3, 5, 7, 8, 8, 7, 5, 3]
	var rope := p.one(&"rope", 0)
	for x in range(-95, 95):
		var u := float(x) / 95.0
		var y := 60 - int(round(11.0 * (1.0 - u * u)))
		p.fill(rope, x, y, 0, x, y, 0)
		var k := (x + 95) % 12
		if k < 8 and x > -92 and x < 90:
			var c := cols[posmod((x + 95) / 12 + sd, cols.size())]
			p.fill(c, x, y - drops[k], 0, x, y - 1, 0)
	return _finish(p, false)


## A hanging sign on a post. sd 0: the Sunken Flagon's tankard; 1: the smith's hammer.
func _sign(sd: int) -> Dictionary:
	var p := Pen.new(pal, 48, 64, 24, sd)
	p.drum(&"cobble", -12, 0, 0, 1, 3.0)
	p.box(&"oak", -13, 0, -1, -12, 54, 0)
	p.box(&"oak", -13, 50, -1, 12, 51, 0)
	p.beam(&"oak", Vector3(-12, 40, -1), Vector3(-3, 49, -1), 1)
	p.col_mark()
	p.fill(p.one(&"iron", 0), -5, 45, 0, -5, 49, 0)
	p.fill(p.one(&"iron", 0), 8, 45, 0, 8, 49, 0)
	p.fill(p.one(&"plank", 1), -8, 29, -1, 11, 44, 0)
	p.fill(p.one(&"oak", 0), -8, 44, -1, 11, 44, 0)
	p.fill(p.one(&"oak", 0), -8, 29, -1, 11, 29, 0)
	for face: int in [-2, 1]:
		if sd % 2 == 0:
			p.fill(p.one(&"hay", 2), -2, 32, face, 5, 40, face)
			p.fill(p.one(&"canvas", 2), -2, 40, face, 5, 41, face)
			p.fill(p.one(&"hay", 2), 6, 34, face, 7, 38, face)
		else:
			p.fill(p.one(&"iron", 1), -4, 37, face, 7, 41, face)
			p.fill(p.one(&"plank", 0), 1, 31, face, 2, 36, face)
	return _finish(p, false)


func _crates(sd: int) -> Dictionary:
	var p := Pen.new(pal, 64, 48, 56, sd)
	_crate(p, -20, 0, -14, 13, sd)
	_crate(p, -5, 0, -16, 12, sd + 1)
	_crate(p, -16, 13, -12, 10, sd + 2)
	_crate(p, 9, 0, -12, 9, sd + 3)
	_barrel(p, 16, 6)
	_sack(p, -12, 8, 0)
	_sack(p, -2, 6, 1)
	_sack(p, -7, 14, 2)
	return _finish(p)


## A winter's wood: a stack between posts under a plank lean-to, a chopping block with the axe left in it.
func _woodpile(sd: int) -> Dictionary:
	var p := Pen.new(pal, 80, 48, 48, sd)
	_log_stack(p, -30, -10, 36, 4)
	for px: int in [-32, 8]:
		p.box(&"oak", px, 0, -14, px + 1, 30, -13)
		p.box(&"oak", px, 0, 12, px + 1, 25, 13)
	for z in range(-16, 16):
		p.slab(&"plank", -34, 31 - (z + 16) / 5, z, 10, 31 - (z + 16) / 5, z, 1)
	p.drum(&"trunk", 24, 6, 0, 7, 4.5)
	p.fill(p.one(&"plank", 0), 23, 8, 6, 23, 17, 6)
	p.fill(p.one(&"iron", 0), 22, 8, 4, 24, 10, 8)
	p.slab(&"trunk", 16, 0, -12, 30, 3, -8, 9)
	p.slab(&"trunk", 18, 0, -6, 21, 3, 3, 9)
	return _finish(p)


## A cottage garden, 5.5 x 4.5 m: a rail fence with a gate gap to the front, rows of cabbages, leeks and herbs,
## bean poles, a water butt.
func _garden(sd: int) -> Dictionary:
	var p := Pen.new(pal, 96, 48, 80, sd)
	for x in range(-42, 43, 12):
		for z: int in [-34, 34]:
			if z == 34 and absi(x) < 8:
				continue
			p.box(&"oak", x, 0, z, x + 1, 13, z + 1)
	for z in range(-34, 35, 11):
		for x: int in [-42, 42]:
			p.box(&"oak", x, 0, z, x + 1, 13, z + 1)
	for y: int in [5, 10]:
		p.fill(p.one(&"plank", y), -42, y, -34, 43, y + 1, -34)
		p.fill(p.one(&"plank", y), -42, y, 35, -9, y + 1, 35)
		p.fill(p.one(&"plank", y), 9, y, 35, 43, y + 1, 35)
		p.fill(p.one(&"plank", y + 1), -42, y, -34, -42, y + 1, 35)
		p.fill(p.one(&"plank", y + 1), 43, y, -34, 43, y + 1, 35)
	p.col_mark()
	for row in 5:
		var z := -26 + row * 12
		var kind := (row + sd) % 4
		for k in 9:
			var x := -34 + k * 8
			match kind:
				0:      # cabbages
					p.fill(p.one(&"crop", k), x, 0, z, x + 4, 2, z + 4)
					p.fill(p.one(&"crop", k + 1), x + 1, 3, z + 1, x + 3, 3, z + 3)
				1:      # leeks and onions
					p.fill(p.one(&"crop", k + 2), x + 1, 0, z + 1, x + 2, 5 + (k & 1), z + 2)
					p.fill(p.one(&"crop", k), x, 0, z, x + 3, 1, z + 3)
				2:      # herbs in flower
					p.fill(p.one(&"tuft", k), x, 0, z, x + 3, 2, z + 3)
					if (k & 1) == 0:
						p.fill(p.one(&"flower", k / 2 + sd), x + 1, 3, z + 1, x + 2, 4, z + 2)
				_:      # beans on poles
					if (k % 3) == 1:
						p.beam(&"plank", Vector3(x - 4, 0, z + 2), Vector3(x + 2, 28, z + 2), 1)
						p.beam(&"plank", Vector3(x + 8, 0, z + 2), Vector3(x + 2, 28, z + 2), 1)
						p.fill(p.one(&"crop", k), x - 2, 4, z + 1, x + 6, 9, z + 3)
						p.fill(p.one(&"crop", k + 1), x, 10, z + 1, x + 4, 17, z + 3)
						p.fill(p.one(&"crop", k + 2), x + 1, 18, z + 1, x + 3, 23, z + 3)
	_barrel(p, 36, 28)
	return _finish(p)


## The smith's open forge (the building behind is his shop): a stone hearth and stack under a plank canopy, the
## anvil on its stump, the quench trough, a tool bench and the coal heap. Work spots follow the forge zone.
func _forge_yard(sd: int) -> Dictionary:
	var p := Pen.new(pal, 144, 104, 160, sd)
	# Hearth block with the fire bed, hood and stack (the smith tends it from the west side).
	p.slab(&"stone", 38, 0, -28, 60, 13, -2, 4)
	p.fill(p.one(&"dark", 0), 40, 13, -24, 54, 13, -6)
	p.fill(p.one(&"lamp", 0), 43, 13, -20, 50, 14, -10)
	p.slab(&"stone", 54, 14, -28, 60, 40, -2, 4)
	p.slab(&"stone", 38, 34, -28, 53, 40, -2, 3)
	p.slab(&"stone", 44, 41, -24, 58, 46, -6, 3)
	p.slab(&"stone", 48, 47, -21, 57, 88, -9, 4)
	p.slab(&"dstone", 47, 89, -22, 58, 90, -8, 1)
	p.light(p.cx + 44, 20 + p.gy, p.cz - 15, Color(1.0, 0.54, 0.20), 2.4, 8.5)
	# Bellows.
	p.fill(p.one(&"plank", 0), 42, 8, -40, 54, 9, -30)
	p.fill(p.one(&"dark", 0), 43, 10, -39, 53, 13, -31)
	p.fill(p.one(&"plank", 1), 42, 14, -40, 54, 15, -30)
	p.box(&"oak", 47, 0, -37, 49, 7, -34)
	# Coal heap.
	p.dome(&"dark", 66, 8, 0, 7, 8.0)
	# Anvil on its stump.
	p.drum(&"trunk", -12, 13, 0, 8, 5.0)
	p.fill(p.one(&"iron", 0), -15, 9, 11, -9, 10, 15)
	p.fill(p.one(&"iron", 1), -14, 11, 12, -10, 12, 14)
	p.fill(p.one(&"iron", 0), -18, 13, 11, -7, 15, 15)
	p.fill(p.one(&"iron", 0), -22, 14, 12, -19, 15, 14)
	# Quench trough.
	p.slab(&"plank", -42, 0, 62, -18, 7, 72, 4)
	p.clear(-40, 3, 64, -20, 7, 70)
	p.fill(p.one(&"lead", 0), -40, 3, 64, -20, 5, 70)
	# Tool bench with a vise, and tongs on the rack behind.
	p.slab(&"plank", -54, 12, -74, -24, 13, -64, 1)
	for lx: int in [-53, -26]:
		p.box(&"oak", lx, 0, -73, lx + 1, 11, -65)
	p.fill(p.one(&"iron", 0), -50, 14, -72, -46, 18, -68)
	p.fill(p.one(&"iron", 1), -40, 14, -70, -31, 14, -68)
	p.box(&"oak", -55, 0, -77, -54, 34, -76)
	p.box(&"oak", -24, 0, -77, -23, 34, -76)
	p.fill(p.one(&"plank", 0), -55, 30, -77, -23, 31, -77)
	for k in 5:
		p.fill(p.one(&"iron", k), -50 + k * 6, 20, -76, -50 + k * 6, 29, -76)
	# Canopy over hearth and anvil: four oak posts, tie beams, a plank lean-to roof with the stack through it.
	for px: int in [-26, 34]:
		p.box(&"oak", px, 0, -34, px + 2, 56, -32)
		p.box(&"oak", px, 0, 28, px + 2, 46, 30)
		p.beam(&"oak", Vector3(px, 46, -34), Vector3(px, 56, -24), 2)
	p.box(&"oak", -26, 55, -34, 36, 56, -32)
	p.box(&"oak", -26, 45, 28, 36, 46, 30)
	p.col_mark()
	for z in range(-38, 34):
		var y := 59 - (z + 38) / 6
		p.slab(&"plank", -30, y, z, 40, y, z, 1)
	p.fill(0, 47, 46, -22, 58, 62, -8)
	p.slab(&"stone", 48, 47, -21, 57, 62, -9, 4)
	p.hook("work_station:forge", -26, 13)
	return _finish(p)


## The training yard: a rail fence with its gate to the square, three pells on the drill line, a weapon rack, a
## straw butt and a bench.
func _training_yard(sd: int) -> Dictionary:
	var p := Pen.new(pal, 184, 56, 176, sd)
	for x in range(-86, 87, 14):
		for z: int in [-82, 82]:
			p.box(&"oak", x, 0, z, x + 2, 17, z + 2)
	for z in range(-82, 83, 14):
		for x: int in [-86, 86]:
			if x < 0 and absi(z) < 16:
				continue
			p.box(&"oak", x, 0, z, x + 2, 17, z + 2)
	for y: int in [7, 13]:
		p.fill(p.one(&"plank", y), -86, y, -81, 88, y + 1, -81)
		p.fill(p.one(&"plank", y), -86, y, 83, 88, y + 1, 83)
		p.fill(p.one(&"plank", y + 1), 87, y, -82, 87, y + 1, 84)
		p.fill(p.one(&"plank", y + 1), -85, y, -82, -85, y + 1, -16)
		p.fill(p.one(&"plank", y + 1), -85, y, 16, -85, y + 1, 84)
	for k in 3:
		var x := -55 + k * 42
		p.box(&"oak", x, 0, -52, x + 2, 30, -50)
		p.box(&"oak", x - 8, 20, -52, x + 10, 22, -50)
		p.slab(&"straw", x - 2, 10, -54, x + 4, 26, -48, 4)
		p.box(&"canvas", x - 1, 27, -53, x + 3, 31, -49)
	p.box(&"oak", 50, 0, 70, 51, 26, 71)
	p.box(&"oak", 76, 0, 70, 77, 26, 71)
	p.box(&"oak", 50, 22, 70, 77, 23, 71)
	p.box(&"oak", 50, 8, 70, 77, 9, 71)
	for k in 4:
		p.box(&"iron", 55 + k * 6, 4, 72, 55 + k * 6, 30, 72)
	p.drum(&"straw", 66, -60, 0, 20, 9.0)
	p.drum(&"paint", 66, -51, 8, 14, 3.0)
	p.box(&"oak", -62, 0, 68, -60, 7, 74)
	p.box(&"oak", -36, 0, 68, -34, 7, 74)
	p.slab(&"plank", -64, 8, 67, -32, 9, 75, 1)
	p.hook("work_station:drill", 0, 0)
	return _finish(p)


func _lamp_post(sd: int) -> Dictionary:
	var p := Pen.new(pal, 24, 64, 24, sd)
	p.drum(&"cobble", 0, 0, 0, 1, 3.0)
	p.box(&"oak", -1, 0, -1, 0, 44, 0)
	p.box(&"oak", -1, 43, -1, 0, 44, 6)
	p.box(&"iron", -2, 36, 4, 1, 36, 7)
	p.box(&"lamp", -1, 37, 5, 0, 40, 6)
	p.box(&"iron", -2, 41, 4, 1, 41, 7)
	p.light(p.cx, 39 + p.gy, p.cz + 6, Color(1.0, 0.78, 0.46), 1.8, 7.0)
	return _finish(p)


func _bench(sd: int) -> Dictionary:
	var p := Pen.new(pal, 48, 32, 24, sd)
	p.box(&"oak", -14, 0, -3, -12, 7, 3)
	p.box(&"oak", 12, 0, -3, 14, 7, 3)
	p.slab(&"plank", -16, 8, -4, 16, 9, 4, 1)
	p.slab(&"plank", -16, 10, -4, 16, 16, -4, 3)
	p.hook("sit", 0, 6)
	return _finish(p)


func _barrels(sd: int) -> Dictionary:
	var p := Pen.new(pal, 64, 40, 48, sd)
	for k in 3:
		_barrel(p, -16 + k * 14, -4 + (k % 2) * 10)
	_crate(p, 14, 0, -14, 11, sd)
	_sack(p, -2, 14, 0)
	_sack(p, 6, 16, 1)
	return _finish(p)


func _handcart(sd: int) -> Dictionary:
	var p := Pen.new(pal, 80, 40, 48, sd)
	p.slab(&"plank", -20, 9, -9, 14, 10, 9, 1)
	p.slab(&"plank", -20, 11, -10, 14, 16, -10, 3)
	p.slab(&"plank", -20, 11, 10, 14, 16, 10, 3)
	p.slab(&"plank", -21, 11, -10, -21, 16, 10, 3)
	_wheel(p, -4, 8, -12, 8)
	_wheel(p, -4, 8, 12, 8)
	p.box(&"oak", -4, 8, -11, -4, 8, 11)
	p.beam(&"oak", Vector3(14, 10, -8), Vector3(34, 2, -8), 1)
	p.beam(&"oak", Vector3(14, 10, 8), Vector3(34, 2, 8), 1)
	p.box(&"oak", 12, 0, -1, 13, 8, 0)
	p.fill(p.one(&"canvas", 0), -16, 11, -6, -8, 16, 0)
	p.fill(p.one(&"canvas", 1), -15, 11, 2, -7, 15, 7)
	p.fill(p.one(&"canvas", 2), -6, 11, -5, 2, 15, 3)
	p.fill(p.one(&"hay", 1), 4, 11, -7, 11, 14, 7)
	return _finish(p)


## A town tree's bed: a ring of kerb stones round turned earth, herbs and flowers in it, a plank seat on the south
## side. The tree itself is a flora instance (ValleySitePlan.town_trees) standing in the middle.
func _tree_ring(sd: int) -> Dictionary:
	var p := Pen.new(pal, 64, 24, 64, sd)
	p.drum(&"cobble", 0, 0, 0, 4, 19.0, 15.5)
	p.drum(&"ashlar", 0, 0, 5, 5, 19.0, 15.5)
	p.drum(&"soil", 0, 0, 0, 3, 15.5)
	for k in 7:
		var a := float(k) * 0.9 + p.r(k) * 0.5
		var rr := 9.0 + p.r(k + 20) * 4.0
		p.tuft(int(cos(a) * rr), int(sin(a) * rr), 3 + (k % 3), &"tuft", &"flower" if (k % 3) == 0 else &"")
	# Seat boards on two stone blocks against the kerb.
	p.slab(&"stone", -12, 0, 20, -9, 6, 25, 3)
	p.slab(&"stone", 9, 0, 20, 12, 6, 25, 3)
	p.slab(&"plank", -14, 7, 19, 14, 8, 26, 1)
	p.hook("sit", 0, 28)
	return _finish(p)


## The square's fountain: a stepped ashlar basin 4.4 m across with a coping course, still dark water, a pier with a
## carved bowl that spills four ropes of water, an iron lantern on the finial, moss in the joints and tufts at the
## foot. The water is the tunic group's three teals (the overworld kit has no water group).
func _fountain(sd: int) -> Dictionary:
	var p := Pen.new(pal, 84, 64, 84, sd)
	p.drum(&"cobble", 0, 0, 0, 0, 38.0)
	p.drum(&"ashlar", 0, 0, 1, 2, 36.0, 31.0)
	p.drum(&"ashlar", 0, 0, 1, 10, 33.0, 28.5)
	p.drum(&"stone", 0, 0, 11, 11, 34.0, 27.5)
	p.drum(&"dark", 0, 0, 1, 5, 28.5)
	var deep := p.one(&"tunic", 2)
	var mid := p.one(&"tunic", 1)
	var pale := p.one(&"tunic", 0)
	p.disc(deep, 0, 0, 6, 7, 28.5)
	# Ripples: a few pale rings where the spouts fall.
	for k in 4:
		var a := float(k) * TAU / 4.0 + 0.785
		var rx := int(round(cos(a) * 15.0))
		var rz := int(round(sin(a) * 15.0))
		p.disc(mid, rx, rz, 7, 7, 4.0)
		p.disc(pale, rx, rz, 7, 7, 1.5)
	# The pier, the bowl and its water.
	p.slab(&"ashlar", -5, 1, -5, 5, 26, 5, 4)
	p.drum(&"stone", 0, 0, 27, 28, 8.0)
	p.drum(&"ashlar", 0, 0, 29, 32, 13.0, 9.5)
	p.drum(&"stone", 0, 0, 29, 29, 9.5)
	p.disc(mid, 0, 0, 31, 31, 9.5)
	for k in 4:
		var a2 := float(k) * TAU / 4.0 + 0.785
		var sx := int(round(cos(a2) * 12.0))
		var sz := int(round(sin(a2) * 12.0))
		p.fill(p.one(&"stone", 1), sx - 1, 32, sz - 1, sx + 1, 33, sz + 1)          # carved lip
		for y in range(8, 32):
			var t := float(32 - y) / 24.0
			var ox := int(round(cos(a2) * (12.0 + 3.0 * t)))
			var oz := int(round(sin(a2) * (12.0 + 3.0 * t)))
			p.fill(pale if (y % 5) != 0 else mid, ox, y, oz, ox, y, oz)
	# Finial and lantern.
	p.slab(&"ashlar", -2, 33, -2, 2, 42, 2, 3)
	p.drum(&"stone", 0, 0, 43, 44, 3.5)
	p.fill(p.one(&"iron", 0), -2, 45, -2, 2, 45, 2)
	p.fill(p.one(&"lamp", 0), -1, 46, -1, 1, 49, 1)
	for c: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
		p.fill(p.one(&"iron", 1), c.x, 46, c.y, c.x, 49, c.y)
	p.fill(p.one(&"iron", 0), -2, 50, -2, 2, 50, 2)
	p.fill(p.one(&"iron", 0), 0, 51, 0, 0, 52, 0)
	p.light(p.cx, 48 + p.gy, p.cz, Color(1.0, 0.76, 0.42), 1.4, 7.0)
	# Moss in the coping's joints and tufts at the basin's foot.
	for k in 9:
		var a3 := float(k) * TAU / 9.0 + p.r(k) * 0.4
		p.fill(p.one(&"moss", k), int(cos(a3) * 31.0) - 1, 11, int(sin(a3) * 31.0) - 1, int(cos(a3) * 31.0) + 1, 11, int(sin(a3) * 31.0) + 1)
	for k in 6:
		var a4 := float(k) * TAU / 6.0 + 0.3 + p.r(k + 40) * 0.5
		p.tuft(int(cos(a4) * 37.0), int(sin(a4) * 37.0), 3 + (k % 2), &"tuft", &"flower" if k == 2 else &"")
	p.hook("drink", 0, 36)
	return _finish(p)


## The crossroads notice board: two oak posts, a plank board with pinned papers, a thatch cap and a lantern.
func _notice_board(sd: int) -> Dictionary:
	var p := Pen.new(pal, 56, 56, 24, sd)
	for px: int in [-17, 16]:
		p.drum(&"cobble", px, 0, 0, 1, 3.0)
		p.box(&"oak", px, 0, -1, px + 1, 40, 0)
	p.slab(&"plank", -15, 14, -1, 15, 34, 0, 4)
	p.fill(p.one(&"oak", 0), -15, 34, -1, 15, 35, 0)
	p.fill(p.one(&"oak", 0), -15, 13, -1, 15, 14, 0)
	# Cap: two courses of thatch, wider than the board.
	p.slab(&"thatch", -21, 41, -4, 20, 41, 3, 1)
	p.slab(&"thatch", -19, 42, -2, 18, 42, 1, 1)
	p.fill(p.one(&"oak", 1), -19, 40, -2, 18, 40, 1)
	# Papers (each 4 x 5 voxels or more), one with a wax seal.
	var papers: Array = [[-12, 24, 5, 7], [-5, 19, 6, 9], [3, 25, 5, 6], [9, 17, 5, 8], [-12, 16, 5, 6], [3, 17, 4, 6]]
	for k in papers.size():
		var q: Array = papers[k]
		p.fill(p.one(&"canvas" if (k & 1) == 0 else &"plast", k), int(q[0]), int(q[1]), 1, int(q[0]) + int(q[2]) - 1, int(q[1]) + int(q[3]) - 1, 1)
	p.fill(p.one(&"paint", 0), -3, 20, 2, -2, 21, 2)
	p.fill(p.one(&"iron", 0), 19, 36, 1, 19, 39, 1)
	p.fill(p.one(&"lamp", 0), 18, 32, 0, 20, 35, 2)
	p.fill(p.one(&"iron", 0), 18, 31, 0, 20, 31, 2)
	p.light(p.cx + 19, 33 + p.gy, p.cz + 3, Color(1.0, 0.76, 0.42), 1.3, 5.0)
	p.hook("read", 0, 12)
	return _finish(p)


## Two half-barrel tubs of flowers with a bench between them: stands by a door or against a wall.
func _flower_tubs(sd: int) -> Dictionary:
	var p := Pen.new(pal, 80, 32, 32, sd)
	for side: int in [-1, 1]:
		var x := side * 28
		p.drum(&"plank", x, 0, 0, 7, 5.6)
		p.drum(&"iron", x, 0, 2, 2, 6.0, 5.2)
		p.drum(&"iron", x, 0, 6, 6, 6.0, 5.2)
		p.drum(&"soil", x, 0, 7, 8, 4.6)
		p.fill(p.one(&"crop", sd + side), x - 3, 9, -3, x + 3, 11, 3)
		p.fill(p.one(&"crop", sd), x - 2, 12, -2, x + 2, 13, 2)
		p.fill(p.one(&"flower", sd + (1 if side > 0 else 0)), x - 3, 12, 1, x - 2, 14, 2)
		p.fill(p.one(&"flower", sd + (1 if side > 0 else 0)), x + 1, 13, -3, x + 2, 15, -2)
		p.fill(p.one(&"flower", sd + 2), x, 14, 0, x + 1, 16, 1)
	p.box(&"oak", -14, 0, -3, -12, 7, 3)
	p.box(&"oak", 12, 0, -3, 14, 7, 3)
	p.slab(&"plank", -16, 8, -4, 16, 9, 4, 1)
	p.slab(&"plank", -16, 10, -4, 16, 16, -4, 3)
	p.hook("sit", 0, 6)
	return _finish(p)


## A hitching rail with a water trough, a hay net and a mounting block.
func _hitching_rail(sd: int) -> Dictionary:
	var p := Pen.new(pal, 96, 40, 40, sd)
	for px: int in [-34, -1, 32]:
		p.box(&"oak", px, 0, -1, px + 2, 18, 1)
	p.box(&"oak", -36, 16, -1, 36, 18, 1)
	p.slab(&"plank", -30, 0, 6, -4, 7, 14, 4)
	p.clear(-28, 3, 8, -6, 7, 12)
	p.fill(p.one(&"lead", 0), -28, 3, 8, -6, 5, 12)
	p.slab(&"hay", 8, 0, 5, 22, 8, 14, 3)
	p.fill(p.one(&"rope", 0), 8, 4, 5, 22, 4, 14)
	p.slab(&"stone", 28, 0, 6, 38, 3, 14, 2)
	p.slab(&"stone", 32, 4, 6, 38, 7, 14, 2)
	p.drum(&"plank", -38, 10, 0, 5, 2.6)
	return _finish(p)


## The barrow trailhead: two banded stone pillars and a lintel over the south trail, an iron fire basket on each
## pillar, ivy up one side.
func _waygate(sd: int) -> Dictionary:
	var p := Pen.new(pal, 104, 80, 40, sd)
	for side: int in [-1, 1]:
		var x0 := side * 27 - 8
		p.slab(&"ashlar", x0 - 2, 0, -9, x0 + 17, 3, 8, 2)
		p.slab(&"stone", x0, 4, -7, x0 + 15, 40, 6, 4)
		p.slab(&"ashlar", x0 - 1, 41, -8, x0 + 16, 43, 7, 3)
		# Fire basket on an iron bracket outside the pillar.
		var bx := x0 + (19 if side > 0 else -7)
		p.fill(p.one(&"iron", 0), mini(bx, x0 + 8), 30, -1, maxi(bx + 3, x0 + 8), 30, 0)
		p.fill(p.one(&"iron", 1), bx, 31, -2, bx + 3, 31, 1)
		p.fill(p.one(&"lamp", 0), bx, 32, -2, bx + 3, 34, 1)
		p.light(p.cx + bx + 2, 34 + p.gy, p.cz, Color(1.0, 0.56, 0.20), 2.0, 8.0)
	p.slab(&"ashlar", -40, 44, -7, 39, 51, 6, 4)
	p.slab(&"stone", -6, 44, -8, 5, 53, 7, 5)
	p.slab(&"dstone", -43, 52, -9, 42, 53, 8, 1)
	p.col_mark()
	for y in range(4, 46):
		if p.r(y) > 0.35:
			var w := 2 + int(p.r(y + 50) * 4.0)
			p.fill(p.one(&"moss", y), -36, y, 7, -36 + w, y, 7)
			p.fill(p.one(&"moss", y + 1), -36, y, -8 + (y % 3), -35, y, -8 + (y % 3) + w)
	p.tuft(-44, 12, 5, &"tuft", &"flower")
	p.tuft(42, -12, 4)
	return _finish(p)


## The old quarry's derrick: a braced oak mast and jib with a dressed block on the rope, the windlass at its foot,
## cut blocks stacked for the cart and a heap of spoil.
func _quarry_crane(sd: int) -> Dictionary:
	var p := Pen.new(pal, 176, 168, 176, sd)
	# Sleepers, mast, braces.
	p.box(&"oak", -60, 0, -34, -4, 3, -30)
	p.box(&"oak", -34, 0, -60, -30, 3, -4)
	p.box(&"oak", -35, 0, -35, -30, 150, -30)
	p.beam(&"oak", Vector3(-58, 3, -33), Vector3(-34, 56, -33), 3)
	p.beam(&"oak", Vector3(-8, 3, -33), Vector3(-32, 56, -33), 3)
	p.beam(&"oak", Vector3(-33, 3, -58), Vector3(-33, 56, -34), 3)
	p.beam(&"oak", Vector3(-33, 3, -8), Vector3(-33, 56, -32), 3)
	# Jib and tie.
	p.beam(&"oak", Vector3(-32, 96, -32), Vector3(44, 140, 20), 3)
	p.beam(&"plank", Vector3(-32, 148, -32), Vector3(44, 142, 20), 2)
	p.box(&"iron", -37, 94, -37, -28, 96, -28)
	p.box(&"iron", -37, 146, -37, -28, 148, -28)
	# Rope down to a dressed block in its lewis.
	p.fill(p.one(&"rope", 0), 45, 62, 21, 45, 140, 21)
	p.fill(p.one(&"iron", 0), 43, 58, 19, 47, 61, 23)
	p.slab(&"ashlar", 36, 42, 14, 54, 57, 28, 16)
	# Windlass.
	p.box(&"oak", -52, 0, -22, -50, 22, -20)
	p.box(&"oak", -52, 0, -6, -50, 22, -4)
	p.fill(p.one(&"plank", 0), -53, 15, -19, -49, 19, -7)
	p.fill(p.one(&"rope", 1), -54, 14, -16, -48, 20, -10)
	p.fill(p.one(&"iron", 0), -51, 17, -26, -51, 17, -23)
	p.fill(p.one(&"iron", 0), -51, 12, -27, -51, 17, -27)
	# Cut blocks, three courses, and spoil.
	for c in 3:
		for k in 3 - c:
			var x := 20 + k * 20 + c * 10
			p.slab(&"ashlar", x, c * 12, -62, x + 17, c * 12 + 11, -46, 12)
	p.slab(&"ashlar", -70, 0, 30, -52, 11, 46, 12)
	p.slab(&"ashlar", -48, 0, 36, -30, 9, 52, 10)
	p.dome(&"stone", 20, 60, 0, 12, 20.0)
	p.dome(&"stone", 44, 66, 0, 8, 13.0)
	# A ladder against the mast.
	for y in range(0, 90):
		var lz := -40 - (90 - y) / 6
		p.fill(p.one(&"plank", 0), -28, y, lz, -27, y, lz)
		p.fill(p.one(&"plank", 0), -22, y, lz, -21, y, lz)
		if y % 5 == 2:
			p.fill(p.one(&"plank", 1), -28, y, lz, -21, y, lz)
	return _finish(p)


## The Sunken Barrow's mouth: two leaning megaliths and a capstone set into a turf mound, the passage dark between
## them, kerb stones and two fire bowls before it. The front is +Z.
func _barrow_arch(sd: int) -> Dictionary:
	var p := Pen.new(pal, 192, 120, 208, sd)
	# The mound behind (-Z), turf over stone.
	for y in 64:
		var t := float(y) / 64.0
		var rr := 78.0 * sqrt(1.0 - t * t)
		p.disc(p.one(&"moss", y / 9) if (y % 9) == 4 else p.one(&"tuft", y / 5), 0, -24, y, y, rr)
	# Jambs.
	for side: int in [-1, 1]:
		for y in 88:
			var lean := int(float(y) * 0.05)
			var w := 15 - y / 22
			var xc := side * (42 - lean)
			p.fill(p.one(&"stone", (y / 6) + side), xc - w, y, 12 - y / 30, xc + w, y, 70 - y / 12)
		p.fill(p.one(&"moss", side), side * 42 - 14, 0, 62, side * 42 + 14, 3, 72)
	# Capstone and a smaller stone upon it.
	p.slab(&"stone", -64, 88, 6, 63, 101, 74, 7)
	p.slab(&"dstone", -52, 102, 14, 40, 106, 62, 5)
	p.fill(p.one(&"moss", 3), -64, 102, 6, -53, 102, 40)
	p.fill(p.one(&"moss", 4), 30, 107, 20, 40, 107, 50)
	# The passage: cleared through the mound, dark at the back.
	p.clear(-26, 0, -30, 26, 76, 80)
	p.fill(p.one(&"dark", 0), -27, 0, -36, 27, 80, -31)
	p.slab(&"stone", -30, 77, -30, 29, 87, 11, 6)
	for z in range(-30, 12, 14):
		for side2: int in [-1, 1]:
			p.slab(&"stone", side2 * 34 - 7, 0, z, side2 * 34 + 7, 76, z + 12, 9)
	# Kerb stones and fire bowls.
	for k in 4:
		for side3: int in [-1, 1]:
			var kx := side3 * (62 + k * 9)
			p.drum(&"stone", kx, 84 - k * 4, 0, 10 + (k * 5 + sd) % 9, 5.0)
	for side4: int in [-1, 1]:
		var fx := side4 * 60
		p.drum(&"stone", fx, 96, 0, 12, 4.0)
		p.drum(&"iron", fx, 96, 13, 14, 6.0)
		p.drum(&"lamp", fx, 96, 15, 17, 4.0)
		p.light(p.cx + fx, 20 + p.gy, p.cz + 96, Color(1.0, 0.58, 0.22), 2.4, 9.5)
	return _finish(p)


## The fishing jetty: a plank walk from the east bank (+X) to a broad head over the pond, on oak piles, with mooring
## posts, a lantern, a net rack and a skiff tied alongside. The origin is the deck top.
func _jetty(sd: int) -> Dictionary:
	var p := Pen.new(pal, 208, 104, 120, sd)
	p.gy = 56
	for part: Array in [[-100, -44, -17, 43], [-16, -14, 100, 13]]:
		var x0 := int(part[0])
		var z0 := int(part[1])
		var x1 := int(part[2])
		var z1 := int(part[3])
		for x in range(x0, x1 + 1, 4):
			p.fill(p.one(&"plank", x / 4), x, -2, z0, mini(x + 3, x1), -1, z1)
		p.fill(p.one(&"oak", 0), x0, -4, z0 + 1, x1, -3, z0 + 2)
		p.fill(p.one(&"oak", 0), x0, -4, z1 - 2, x1, -3, z1 - 1)
	for pile: Array in [[-98, -42], [-98, 40], [-60, -42], [-60, 40], [-22, -42], [-22, 40], [-98, 0], [10, -13], [10, 11], [40, -13], [40, 11], [70, -13], [70, 11], [97, -13], [97, 11]]:
		var px := int(pile[0])
		var pz := int(pile[1])
		var top := 10 if (absi(px) + absi(pz)) % 3 == 0 else -1
		p.fill(p.one(&"oak", px), px, -56, pz, px + 2, top, pz + 2)
		if top > 0:
			p.fill(p.one(&"rope", 0), px - 1, 5, pz - 1, px + 3, 6, pz + 3)
	# Lantern post, net rack, fish barrel and baskets.
	p.fill(p.one(&"oak", 1), -98, 0, 20, -97, 40, 21)
	p.fill(p.one(&"oak", 1), -98, 39, 20, -92, 40, 21)
	p.fill(p.one(&"lamp", 0), -94, 33, 19, -92, 37, 22)
	p.fill(p.one(&"iron", 0), -95, 38, 19, -91, 38, 22)
	p.light(p.cx - 93, 35 + p.gy, p.cz + 21, Color(1.0, 0.78, 0.46), 1.8, 7.5)
	p.fill(p.one(&"oak", 0), -40, 0, -42, -39, 26, -41)
	p.fill(p.one(&"oak", 0), -22, 0, -42, -21, 26, -41)
	p.fill(p.one(&"plank", 0), -40, 25, -42, -21, 26, -41)
	p.drum(&"plank", -30, 34, 0, 13, 4.6)
	p.drum(&"iron", -30, 34, 3, 3, 5.0, 4.2)
	p.drum(&"iron", -30, 34, 10, 10, 5.0, 4.2)
	p.fill(p.one(&"hay", 1), -52, 0, 30, -44, 4, 38)
	# Collision without footing(): a jetty's deck must stay open underneath.
	var off := Vector3(-float(p.cx) - 0.5, -float(p.gy), -float(p.cz) - 0.5) * S
	for x in range(-39, -22):
		p.fill(p.one(&"rope", (x & 3)), x, 10 + (x & 1), -42, x, 24, -42)
	# The skiff, afloat at the head's south side.
	var wl := -10
	p.fill(p.one(&"plank", 1), -86, wl - 3, 48, -44, wl + 3, 53)
	p.fill(p.one(&"plank", 0), -90, wl - 1, 49, -87, wl + 3, 52)
	p.fill(p.one(&"plank", 0), -43, wl - 1, 49, -40, wl + 3, 52)
	p.clear(-84, wl - 1, 49, -46, wl + 3, 52)
	p.fill(p.one(&"oak", 0), -72, wl + 1, 49, -70, wl + 1, 52)
	p.fill(p.one(&"oak", 0), -58, wl + 1, 49, -56, wl + 1, 52)
	p.fill(p.one(&"rope", 0), -64, wl + 4, 44, -64, wl + 4, 48)
	var faces: Variant = p.vol.build_collision(Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, off / S)
	var mesh: ArrayMesh = p.vol.build_mesh(Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, off / S)
	var fcol: PackedVector3Array = faces if faces is PackedVector3Array else PackedVector3Array()
	solid_slices(p.vol, off, fcol)
	return {"mesh": mesh, "col": fcol, "size": Vector3(p.size) * S, "lights": _lights_at(p, off), "hooks": p.hooks}


static func _bridge_deck(x: int) -> int:
	var u := clampf(absf(float(x) + 0.5) / 232.0, 0.0, 1.0)
	var a := cos(u * PI * 0.5)
	return int(round(lerpf(ValleyLandscapeBuilder.BRIDGE_END_Y, ValleyLandscapeBuilder.BRIDGE_CROWN_Y, a * a) * 16.0)) - 1


## The three-arch stone bridge over the river, 29 m by 6.2 m: coursed ashlar, voussoir rings, cutwaters on the two
## piers, a cambered sett roadway between coped parapets and four lanterns. Local +X runs along the road; the origin
## is world height 0, and the deck follows ValleyLandscapeBuilder.sample_bridge_deck_y.
func _bridge(sd: int) -> Dictionary:
	const HALF := 232
	var p := Pen.new(pal, 480, 136, 132, sd)
	p.gy = 80
	var ash: Array = pal.groups[&"ashlar"]
	var sto: Array = pal.groups[&"stone"]
	var cob: Array = pal.groups[&"cobble"]
	for x in range(-HALF, HALF):
		var yt := _bridge_deck(x)
		# Arch soffit over this column (or -999 inside a pier or abutment).
		var soffit := -999
		for ac: int in [-150, 0, 150]:
			var dx := float(x - ac) + 0.5
			if absf(dx) < 58.0:
				var crown := _bridge_deck(ac) - 13
				soffit = -22 + int(round(float(crown + 22) * sqrt(1.0 - (dx / 58.0) * (dx / 58.0))))
		var y_lo := -80 if soffit == -999 else soffit
		var y := y_lo
		while y <= yt - 1:
			var band := int(floor(float(y) / 4.0))
			var y1 := mini(band * 4 + 3, yt - 1)
			var blk := (x + (band & 1) * 6 + 400) / 12
			var idv: int = ash[posmod(blk * 7 + band * 3, ash.size())]
			if soffit != -999 and y < soffit + 4:
				idv = sto[posmod(x / 5, sto.size())]          # the voussoir ring
			p.fill(idv, x, y, -50, x, y1, 49)
			y = y1 + 1
		# Roadway setts and the parapets with their coping.
		p.fill(cob[posmod(x / 3 + (x / 7), cob.size())], x, yt, -40, x, yt, 39)
		for zs: Array in [[-50, -41], [40, 49]]:
			var pid: int = ash[posmod((x + 300) / 10, ash.size())]
			p.fill(pid, x, yt, int(zs[0]), x, yt + 13, int(zs[1]))
			p.fill(sto[posmod((x + 300) / 16, sto.size())], x, yt + 14, int(zs[0]) - 1, x, yt + 15, int(zs[1]) + 1)
	# Cutwaters: pointed stone prows on both faces of the two piers, capped below the springing.
	for pc: int in [-75, 75]:
		for d in 14:
			var hw := 16 - d
			p.fill(sto[posmod(d, sto.size())], pc - hw, -80, -51 - d, pc + hw - 1, -8 - d, -51 - d)
			p.fill(sto[posmod(d + 1, sto.size())], pc - hw, -80, 50 + d, pc + hw - 1, -8 - d, 50 + d)
	# Moss and damp at the waterline.
	var moss: Array = pal.groups[&"moss"]
	for k in 60:
		var mx := -HALF + int(p.r(k) * float(HALF * 2 - 12))
		var face := -50 if (k & 1) == 0 else 49
		if p.vol.get_voxel(p.cx + mx, p.gy - 20, p.cz + face) != 0:
			p.fill(moss[k % moss.size()], mx, -26 + int(p.r(k + 90) * 4.0), face, mx + 4 + int(p.r(k + 40) * 6.0), -19 + int(p.r(k + 70) * 5.0), face)
	var off := Vector3(-float(p.cx) - 0.5, -float(p.gy), -float(p.cz) - 0.5) * S
	# Lanterns on iron posts at the quarter points of each parapet.
	for lx: int in [-140, 139]:
		for lz: int in [-46, 45]:
			var ly := _bridge_deck(lx) + 16
			p.fill(p.one(&"iron", 0), lx, ly, lz, lx, ly + 18, lz)
			p.fill(p.one(&"iron", 1), lx - 1, ly + 19, lz - 1, lx + 1, ly + 19, lz + 1)
			p.fill(p.one(&"lamp", 0), lx - 1, ly + 20, lz - 1, lx + 1, ly + 23, lz + 1)
			p.fill(p.one(&"iron", 1), lx - 1, ly + 24, lz - 1, lx + 1, ly + 24, lz + 1)
			if lz < 0:
				p.light(p.cx + lx, ly + 22 + p.gy, p.cz, Color(1.0, 0.80, 0.44), 2.0, 10.0)
	var faces: Variant = p.vol.build_collision(Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, off / S)
	var mesh: ArrayMesh = p.vol.build_mesh(Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, off / S)
	var fcol: PackedVector3Array = faces if faces is PackedVector3Array else PackedVector3Array()
	solid_slices(p.vol, off, fcol)
	return {"mesh": mesh, "col": fcol, "size": Vector3(p.size) * S, "lights": _lights_at(p, off), "hooks": p.hooks}


## The watermill's wheel, turning on its own: rim, spokes and paddles about the X axle at the origin.
## spec: {radius (m), width (m)}.
func mill_wheel(spec: Dictionary) -> ArrayMesh:
	var rad := int(round(float(spec.get("radius", 1.4)) * 16.0))
	var wid := maxi(int(round(float(spec.get("width", 0.9)) * 16.0)), 8)
	var n := rad * 2 + 6
	var p := Pen.new(pal, wid + 4, n, n, 7)
	var c := n / 2
	var oak := p.one(&"oak", 0)
	var plank := p.one(&"plank", 1)
	var iron := p.one(&"iron", 0)
	for dy in range(-rad, rad + 1):
		for dz in range(-rad, rad + 1):
			var d := sqrt(float(dy * dy + dz * dz))
			if d > float(rad):
				continue
			var ang := atan2(float(dy), float(dz))
			var spoke := absf(fposmod(ang + PI / 8.0, PI / 4.0) - PI / 8.0) * d < 1.2
			if d >= float(rad) - 3.0:
				p.vol.fill_box(Vector3i(2, c + dy, c + dz), Vector3i(3, c + dy, c + dz), oak)
				p.vol.fill_box(Vector3i(wid, c + dy, c + dz), Vector3i(wid + 1, c + dy, c + dz), oak)
				if absf(fposmod(ang + PI / 12.0, PI / 6.0) - PI / 12.0) * d < 1.0:
					p.vol.fill_box(Vector3i(2, c + dy, c + dz), Vector3i(wid + 1, c + dy, c + dz), plank)
			elif spoke:
				p.vol.fill_box(Vector3i(2, c + dy, c + dz), Vector3i(3, c + dy, c + dz), oak)
				p.vol.fill_box(Vector3i(wid, c + dy, c + dz), Vector3i(wid + 1, c + dy, c + dz), oak)
			if d <= 3.0:
				p.vol.fill_box(Vector3i(0, c + dy, c + dz), Vector3i(wid + 3, c + dy, c + dz), iron if d > 1.5 else oak)
	var off := Vector3(-float(wid + 4) * 0.5, -float(c) - 0.5, -float(c) - 0.5) * S
	return p.vol.build_mesh(Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, off / S)
