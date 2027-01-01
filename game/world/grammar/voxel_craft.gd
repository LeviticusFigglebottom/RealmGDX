extends RefCounted
## 1/16 m voxel craft for the overworld: roadside vignette props, yard dressing and the town's buildings, each built
## into its own small VoxelVolume with the shared palette and meshed by the native mesher (baked corner AO), then
## merged per 64 m cell by VoxelMeshKit.Batch. Buildings come from the existing frame-first builders
## (CottageGrammar, M4StructureBuilder, M5StructureBuilder); nothing here paints ground.
##
## A prefab is {mesh: ArrayMesh, col: PackedVector3Array (collision triangles), size: Vector3 (m), lights: Array,
## hooks: Array}. Its origin is the footprint centre at ground level; +Z is its front.

const S := 1.0 / 16.0
const HomeDwellers := preload("res://world/grammar/home_dwellers.gd")
const BuilderLooks := preload("res://world/grammar/builder_looks.gd")
const OwnRoom := preload("res://world/grammar/own_room.gd")
## Buildings drawn by a Pen here (not grown by a grammar): CraftJob builds them like props.
const PEN_STRUCTURES: Array[String] = ["tavern_hall"]
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const FlagonLook := preload("res://world/grammar/flagon_look.gd")
const FlagonUpper := preload("res://world/grammar/flagon_upper.gd")
const Fine := preload("res://world/nature/fine_flora.gd")
const FineMesh := preload("res://world/nature/fine_mesh.gd")
const PlantMeshes := preload("res://world/nature/plant_meshes.gd")
const CLOTH_KIND := 7.0               # VoxelPalette.Surface.CLOTH

var pal: VoxelPalette
var _cache := {}


func _init() -> void:
	pal = VoxelPalette.new()
	pal.register_group(&"ember", ["#e8540f", "#c2400e", "#8e2c0a"], 0.0, true)        # coals: the flame over them is the bright part
	# The pen kit (_kit_*): water a voxel under a trough's rim, the sky caught on it, weathered and shadowed boards.
	pal.register_group(&"kitwater", ["#24403f", "#2a4a48", "#335450"], 0.0, false, VoxelPalette.Surface.GLASS)
	pal.register_group(&"kitglint", ["#8fb0b4", "#a9c4c4"], 0.0, false, VoxelPalette.Surface.GLASS)
	pal.register_group(&"kitpale", ["#a08a6a", "#8e7a5e", "#ae9a7c"], 0.0, false, VoxelPalette.Surface.WOOD)
	pal.register_group(&"kitdark", ["#3a2716", "#2e1f12"], 0.0, false, VoxelPalette.Surface.WOOD)
	pal.settle_roles()              # here, before the workers share it


# ------------------------------------------------------------------ pen

class Pen:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var size: Vector3i
	var cx: int
	var cz: int
	var gy := 8                 # ground level inside the volume (first air voxel); below it is footing
	var foot := -1              # how deep the footing goes (-1: all the way down)
	var lights: Array = []
	var poles: Array = []               # [group, from, to, radius, radius]: pole()
	var hung: Array = []                # [group, shade, points, radius]: cord() and cloth()
	var plants: Array = []              # [kind, at, scale, yaw]: plant()
	var flames: Array = []              # {pos, size}: an open fire (VoxelOverworld._build_fires)
	var waters: Array = []              # living water: water() and jet() (BuiltWaters)
	var hooks: Array = []
	var sd := 0
	var shown: VoxelVolume = null       # what is drawn, when it is less than `vol`: the body stays, `fine` is seen in its place
	var fine: RefCounted = null         # FineCraft: joiner's work finer than a voxel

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

	## A straight round pole from `a` to `b` (prop coords, y from the ground), `ra` and `rb` thick at its ends: a shaft, a haft.
	## A sloped beam of voxels is a stair. It is drawn with the prop's own surface (_finish) and stands in its collision.
	func pole(group: StringName, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
		poles.append([group, a, b, ra, rb])

	## A cord hung through `pts` (prop coords), one straight round piece from point to point. Nobody walks into it: no collision.
	func cord(group: StringName, pts: PackedVector3Array, rad: float) -> void:
		for i in range(1, pts.size()):
			hung.append([group, 0, PackedVector3Array([pts[i - 1], pts[i]]), rad])

	## A thin piece of cloth, a triangle or a quad, seen from both sides (prop coords); shade as `one`. No collision.
	func cloth(group: StringName, shade: int, corners: PackedVector3Array) -> void:
		hung.append([group, shade, corners, 0.0])

	## One of the meadow's own plants (PlantMeshes.KINDS), rooted at `at` (prop coords), `k` times its size.
	func plant(kind: String, at: Vector3, k := 1.0, yaw := 0.0) -> void:
		plants.append([kind, at, k, yaw])

	## Footing: extend whatever stands on the ground plane down into the terrain, so nothing floats on a step.
	## With `foot` set (a pen that has its own things below the ground) it goes that deep, and only under what has none.
	func footing() -> void:
		for z in size.z:
			for x in size.x:
				var id0 := vol.get_voxel(x, gy, z)
				if id0 != 0 and (foot < 0 or vol.get_voxel(x, gy - 1, z) == 0):
					vol.fill_column(x, z, 0 if foot < 0 else gy - foot, gy - 1, id0)

	func light(x: int, y: int, z: int, col: Color, energy := 1.6, rng := 6.0) -> void:
		lights.append({"pos": Vector3(float(x) + 0.5, float(y) + 0.5, float(z) + 0.5) * (1.0 / 16.0), "color": col, "energy": energy, "range": rng})

	## An open flame standing on voxel (x, y, z) in prop coords; size 1 = a torch basket's.
	func flame(x: float, y: float, z: float, size_v: float) -> void:
		flames.append({"pos": Vector3(x + cx, y + gy, z + cz) * (1.0 / 16.0), "size": size_v})

	## A round basin's water: its face at height y (voxels, not whole ones only), `r` wide, over a bed whose top is at `bed`.
	func water(x: float, y: float, z: float, r: float, bed: float) -> Dictionary:
		var rec := {"pos": Vector3(x + cx + 0.5, y + gy, z + cz + 0.5) * S, "r": r * S, "bed": (bed + gy) * S, "jets": []}
		waters.append(rec)
		return rec

	## A jet that falls into `rec` from (x, y, z), going out by `way` at `speed` metres a second.
	func jet(rec: Dictionary, x: float, y: float, z: float, way: Vector2, speed: float) -> void:
		(rec["jets"] as Array).append([Vector3(x + cx + 0.5, y + gy, z + cz + 0.5) * S, way, speed, (rec["pos"] as Vector3).y])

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


## P1 perf (round ten): a prefab's mesh through the merged mesher (VoxelVolume.build_mesh_merged: runs of
## same-looking solid faces as one quad, borders only where another face has a corner). The same picture with far
## fewer vertices, which a town pays for once a building in memory and again in every shadow pass. Sway and glow
## faces are emitted voxel by voxel as before. On by default (see merged_on); REALM_NO_MERGED_MESH=1,
## or a native library without the merged mesher, keeps one quad a voxel face.
static var _merged := -1      # op_lint: static ok, a number, the same whoever writes it


static func merged_on() -> bool:
	if _merged < 0:
		# On since round eleven (the town photos A/B: buildings the same; docs/prod/perf/README.md). Off with
		# REALM_NO_MERGED_MESH=1 or REALM_MERGED_CRAFT=0.
		_merged = 1 if ClassDB.class_has_method(&"VoxelVolume", &"build_mesh_merged") and OS.get_environment("REALM_MERGED_CRAFT") != "0" \
			and OS.get_environment("REALM_NO_MERGED_MESH") == "" else 0
	return _merged == 1


## Told of every volume marked, on the thread that marks it (tests/test_one_mark.gd); nobody else sets it.
static var mark_watch := Callable()      # op_lint: static ok, set by a test alone before anything is marked


## Marks what lies under a roof, an awning or an upper floor (VoxelVolume.mark_cover): no snow falls there in the meshes made after it.
## It WRITES the volume: whoever owns the volume calls it once, when it is grown and before anything meshes it. Never from the tasks of a
## group that share it: eleven workers marking the title's village at once broke the heap (30 Dec).
static func mark_cover(vol: VoxelVolume) -> void:
	if mark_watch.is_valid():
		mark_watch.call(vol)
	if vol.has_method(&"mark_cover"):
		vol.call(&"mark_cover")


## Reads the volume only, so any number of threads may mesh one volume. The owner has marked it (mark_cover).
static func mesh_of(vol: VoxelVolume, from: Vector2i, to: Vector2i, scale: float, offset: Vector3) -> ArrayMesh:
	if merged_on():
		return vol.call(&"build_mesh_merged", from, to, scale, offset)
	return vol.build_mesh(from, to, scale, offset)


## Whoever merges the prefab's surfaces with others itself (RegionSites) wants the arrays, not a mesh to read back from the card.
var surfaces_only := false


func _drawn(vol: VoxelVolume, to: Vector2i, offset: Vector3) -> Dictionary:
	mark_cover(vol)
	if surfaces_only and vol.has_method(&"mesh_surfaces"):
		return {"surfaces": vol.call(&"mesh_surfaces", Vector2i.ZERO, to, S, offset, merged_on())}
	return {"mesh": mesh_of(vol, Vector2i.ZERO, to, S, offset)}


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
	var made := _drawn(p.shown if is_instance_valid(p.shown) else p.vol, Vector2i(p.size.x, p.size.z), off / S)
	var col := PackedVector3Array()
	var faces: Variant = p.vol.build_collision(Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, off / S)
	if faces is PackedVector3Array:
		col = faces
	solid_slices(p.vol, off, col)
	if not p.poles.is_empty():
		_add_poles(p, made, col)
	if not (p.hung.is_empty() and p.plants.is_empty()):
		_add_fine(p, made)
	if is_instance_valid(p.fine):
		_add_surface(made, (p.fine.get(&"fm") as FineMesh).result()["arrays"], 0)
		_add_surface(made, (p.fine.get(&"lit") as FineMesh).result()["arrays"], 1)
		made["cast"] = p.fine.call(&"caster")
		made["panes"] = p.fine.get(&"panes")
		made["panes_up"] = p.fine.get(&"panes_up")
	made.merge({"col": col, "size": Vector3(p.size) * S, "lights": _lights_at(p, off), "hooks": p.hooks, "vol": p.vol, "hung": _hung_points(p),
		"gy": p.gy, "flames": p.flames.map(func(f: Dictionary) -> Dictionary: return {"pos": (f["pos"] as Vector3) + off, "size": f["size"], "fine": bool(f.get("fine", false))})})
	if not p.waters.is_empty():
		made["waters"] = p.waters.map(func(w: Dictionary) -> Dictionary:
			var moved := w.duplicate(true)
			moved["pos"] = (w["pos"] as Vector3) + off
			moved["bed"] = float(w["bed"]) + off.y
			for j: Array in moved["jets"]:
				j[0] = (j[0] as Vector3) + off
				j[3] = float(j[3]) + off.y
			return moved)
	return made


## The pen's poles as one more surface of the mesh (whoever merges props merges it with the rest), and as faces of its collision.
func _add_poles(p: Pen, made: Dictionary, col: PackedVector3Array) -> void:
	var fm := FineMesh.new()
	fm.sd = p.sd
	for i in p.poles.size():
		var q: Array = p.poles[i]
		var group: StringName = q[0]
		var cols: Array = []
		for id: int in pal.groups[group]:
			cols.append(pal._entries[id][0])
		fm.set_groups({String(group): cols})
		fm.stream(i)
		var a: Vector3 = q[1]
		var b: Vector3 = q[2]
		var ra: float = q[3]
		var rb: float = q[4]
		var d := (b - a).normalized()
		var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var sides := 6 if ra < 3.5 else 12                 # a shaft; a tree's trunk is rounder
		for s in sides:
			var u0 := side.rotated(d, TAU * (float(s) - 0.5) / float(sides))
			var u1 := side.rotated(d, TAU * (float(s) + 0.5) / float(sides))
			var out := (u0 + u1).normalized()
			var cc := fm.col(String(group), VoxelVolume.hash3(s, i, p.sd + 3))
			var m2 := Vector2(a.x + b.x, a.z + b.z) * 0.5 * S
			fm.tri((a + u0 * ra) * S, (b + u0 * rb) * S, (a + u1 * ra) * S, out, cc, cc, cc, Vector3.ZERO, FineMesh.WOOD, m2)
			fm.tri((a + u1 * ra) * S, (b + u0 * rb) * S, (b + u1 * rb) * S, out, cc, cc, cc, Vector3.ZERO, FineMesh.WOOD, m2)
			fm.tri(a * S, (a + u0 * ra) * S, (a + u1 * ra) * S, -d, cc, cc, cc, Vector3.ZERO, FineMesh.WOOD, m2)
			fm.tri(b * S, (b + u0 * rb) * S, (b + u1 * rb) * S, d, cc, cc, cc, Vector3.ZERO, FineMesh.WOOD, m2)
	var arr: Array = fm.result()["arrays"]
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
		col.append(v[k])
	_add_surface(made, arr)


## One more surface to what _drawn made, a mesh or bare arrays; it glows if `lit` says so, or, not told, if the first one does.
static func _add_surface(made: Dictionary, arr: Array, lit: int = -1) -> void:
	if made.has("surfaces"):
		var surfs: Array = made["surfaces"]
		surfs.append([arr, lit == 1 if lit >= 0 else (not surfs.is_empty() and bool(surfs[0][1]))])
		return
	var mesh: ArrayMesh = made["mesh"]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if lit >= 0:
		mesh.surface_set_name(mesh.get_surface_count() - 1, "glow" if lit == 1 else "")
	elif mesh.get_surface_count() > 1:
		mesh.surface_set_name(mesh.get_surface_count() - 1, mesh.surface_get_name(0))


## Where the pen's cords and cloths hang, in metres from the prop's origin (test_over_the_way reads it).
static func _hung_points(p: Pen) -> PackedVector3Array:
	var out := PackedVector3Array()
	for h: Array in p.hung:
		for q: Vector3 in (h[2] as PackedVector3Array):
			out.append(q * S)
	return out


## The pen's cords, cloths and plants as one more surface of the mesh, without collision.
func _add_fine(p: Pen, made: Dictionary) -> void:
	var fm := FineMesh.new()
	for h: Array in p.hung:
		var ids: Array = pal.groups[h[0]]
		var cc: Color = pal._entries[ids[posmod(int(h[1]), ids.size())]][0]
		cc.a = 1.0
		var pts: PackedVector3Array = h[2]
		if float(h[3]) > 0.0:
			var d := (pts[1] - pts[0]).normalized()
			var side := d.cross(Vector3.UP).normalized()
			for s in 4:
				var u0 := side.rotated(d, TAU * float(s) / 4.0) * float(h[3])
				var u1 := side.rotated(d, TAU * float(s + 1) / 4.0) * float(h[3])
				var out := (u0 + u1).normalized()
				fm.tri((pts[0] + u0) * S, (pts[1] + u0) * S, (pts[0] + u1) * S, out, cc, cc, cc, Vector3.ZERO, CLOTH_KIND, Vector2.ZERO)
				fm.tri((pts[0] + u1) * S, (pts[1] + u0) * S, (pts[1] + u1) * S, out, cc, cc, cc, Vector3.ZERO, CLOTH_KIND, Vector2.ZERO)
			continue
		# Light comes through cloth: its underside is lit from the sky as its top is, and only a little dimmer.
		for k in range(2, pts.size()):
			var nm := (pts[k - 1] - pts[0]).cross(pts[k] - pts[0]).normalized()
			if nm.y < 0.0:
				nm = -nm
			var soft := (nm + Vector3.UP * 0.35).normalized()
			var under := Color(cc.r * 0.72, cc.g * 0.72, cc.b * 0.72, 1.0)
			# Lying cloth is parted straight up, the same for every piece of it: each along its own light, its seams stood open.
			var gap := (Vector3.UP if nm.y > 0.5 else nm) * 0.12
			fm.tri((pts[0] + gap) * S, (pts[k - 1] + gap) * S, (pts[k] + gap) * S, soft, cc, cc, cc, Vector3.ZERO, CLOTH_KIND, Vector2.ZERO)
			var o := fm.v.size()
			fm.tri((pts[0] - gap) * S, (pts[k - 1] - gap) * S, (pts[k] - gap) * S, -nm, under, under, under, Vector3.ZERO, CLOTH_KIND, Vector2.ZERO)
			for q in 3:
				fm.n[o + q] = soft
	_plants_into(p.plants, fm)
	_add_surface(made, fm.result()["arrays"])


## Plants ([kind, at in voxels of the mesh's own space, size, turn]) as one more surface of `mesh`, after what `fm` holds.
func _add_plants(list: Array, mesh: ArrayMesh, fm: FineMesh) -> void:
	_plants_into(list, fm)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fm.result()["arrays"])
	if mesh.get_surface_count() > 1:
		mesh.surface_set_name(mesh.get_surface_count() - 1, mesh.surface_get_name(0))


func _plants_into(list: Array, fm: FineMesh) -> void:
	for pl: Array in list:
		var a: Array = PlantMeshes.build(String(pl[0]))
		var at: Vector3 = pl[1]
		var k2: float = pl[2]
		var turn := Basis(Vector3.UP, float(pl[3]))
		var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var pn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var pc: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var o2 := fm.v.size()
		var turf: Color = pal._entries[pal.groups[&"crop"][0]][0]
		for i in pv.size():
			fm.v.append(at * S + turn * pv[i] * k2)
			fm.n.append(turn * pn[i])
			var q2 := pc[i]
			if q2.a > 0.5:                                       # a multiplier on the ground's own colour: here the tub's green
				q2 = Color(q2.r * turf.r, q2.g * turf.g, q2.b * turf.b) * (1.0 / PlantMeshes.TINT_PACK)
			q2.a = 1.0
			fm.c.append(q2)
			fm.uv.append(Vector2(0.0, FineMesh.EVER))
			fm.uv2.append(Vector2(at.x, at.z) * S)
		for i2: int in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
			fm.ix.append(o2 + i2)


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


## The builder's lawn round a house goes under the eaves and round what stands on it too (a settlement from number 3 on: style `eaves`):
## it lay there as a bright green slab, with air below its edge where the ground falls. What stands on it goes into the ground in its
## own stuff instead. The lawn is what the pad's rim is made of; a floor laid level with it inside is something else and stays.
## All that stands then goes down as deep as the volume does: the footing of two voxels ended in the air at a corner where the ground
## falls a step, and the slab had hidden it.
static func _no_lawn(vol: VoxelVolume, lot: Vector3i, gy: int) -> void:
	var rim := {}
	var n := 0
	for x in range(2, lot.x + 2):
		for z: int in [2, lot.z + 1]:
			var id := vol.get_voxel(x, gy - 1, z)
			rim[id] = int(rim.get(id, 0)) + 1
			n += 1
	for z2 in range(2, lot.z + 2):
		for x2: int in [2, lot.x + 1]:
			var id2 := vol.get_voxel(x2, gy - 1, z2)
			rim[id2] = int(rim.get(id2, 0)) + 1
			n += 1
	var lawn := {}
	for k: int in rim:
		if k != 0 and int(rim[k]) * 16 > n:
			lawn[k] = true
	for z3 in range(0, lot.z + 4):
		for x3 in range(0, lot.x + 4):
			if lawn.has(vol.get_voxel(x3, gy - 1, z3)):
				vol.fill_box(Vector3i(x3, gy - 2, z3), Vector3i(x3, gy - 1, z3), vol.get_voxel(x3, gy, z3))
			var foot := vol.get_voxel(x3, gy - 2, z3)
			if foot != 0:
				vol.fill_column(x3, z3, 0, gy - 3, foot)


## Uncached and safe to call from worker threads (touches nothing shared but the read-only palette).
func build_structure(kind: String, seed_v: int, ctx: Dictionary = {}) -> Dictionary:
	return finish_structure(grow_structure(kind, seed_v, ctx))


## The town and city structures (halls, temples, market halls, keeps; M7 / M8 builders) a settlement's Chronicle plan
## asks for (worldgen v2, docs/prod/worldgen/RECORDS.md section 2): 7 M7, 8 M8 town, 9 M8 city, 10 M9, 11 M12 crafts and commerce, 12 M12 grand, 0 none. The frame-first
## house types (CottageGrammar.TYPES: longhouse, townhouse ...) keep their own grammar.
static func civic_builder(kn: StringName) -> int:
	if String(kn) in CottageGrammar.TYPES or kn in CottageGrammar.TYPES:
		return 0
	if kn in M7StructureBuilder.ALL_TYPES:
		return 7
	if kn in M8TownStructureBuilder.ALL_TYPES:
		return 8
	if kn in M8CityStructureBuilder.ALL_TYPES:
		return 9
	if kn in M9Structures.ALL_TYPES:
		return 10
	if kn in M12CraftCivicBuilder.ALL_TYPES:
		return 11
	if kn in M12GrandSacredBuilder.ALL_TYPES:
		return 12
	return 0


## The slow half of a building: its grammar fills a volume. Returns {vol, meta}; meta holds only ints, floats,
## strings, arrays and dictionaries of them (it is written as JSON by the craft job's cache).
func grow_structure(kind: String, seed_v: int, ctx: Dictionary = {}) -> Dictionary:
	var biome := StringName(String(ctx.get("biome", "temperate_meadow")))
	var culture := StringName(String(ctx.get("culture", "hearthfolk")))
	var kn := StringName(kind)
	if ThemeTown.is_theme_type(kind):
		return ThemeTown.grow(kind, seed_v)            # B5: one of the active theme's own building types
	if CultureForms.has_type(kn):
		return _own_form(kn, seed_v, ctx) if _owned(ctx) else CultureForms.grow(kn, seed_v, ctx)      # a people's own building (docs/CULTURES.md 7.4)
	var civic := civic_builder(kn)
	if kn in M4StructureBuilder.ALL_TYPES or kn in M5StructureBuilder.ALL_TYPES or civic != 0:
		# M5, M7 and M8 builders bind their own palettes: not cached ("m5" in the meta).
		var m5 := kn in M5StructureBuilder.ALL_TYPES or civic != 0
		var plan: Dictionary
		if civic == 7:
			plan = M7StructureBuilder.plan_for({type = kn, seed = seed_v, id = 1}, {biome = biome, culture = culture})
		elif civic == 8:
			plan = M8TownStructureBuilder.plan_for({type = kn, seed = seed_v, id = 1}, {biome = biome, culture = culture})
		elif civic == 9:
			plan = M8CityStructureBuilder.plan_for({type = kn, seed = seed_v, id = 1}, {biome = biome, culture = culture})
		elif civic == 10:
			plan = M9Structures.plan_for({type = kn, seed = seed_v, id = 1}, {biome = biome, culture = culture})
		elif civic == 11:
			plan = M12CraftCivicBuilder.plan_for({type = kn, seed = seed_v, id = 1}, {biome = biome, culture = culture})
		elif civic == 12:
			plan = M12GrandSacredBuilder.plan_for({type = kn, seed = seed_v, id = 1}, {biome = biome, culture = culture})
		elif m5:
			plan = M5StructureBuilder.plan_for({type = kn, seed = seed_v, id = 1}, {biome = biome, culture = culture})
		else:
			plan = M4StructureBuilder.plan_for({type = kn, seed = seed_v, id = 1}, {biome = biome, culture = culture})
		if String(ctx.get("variant", "")) != "":
			plan["variant"] = StringName(String(ctx["variant"]))   # a builder's own variant (a plain run of town wall)
		var worn_m := LookKnobs.condition_of(ctx.get("k", {}), seed_v)
		if worn_m >= 0:
			plan["condition"] = int(float(worn_m) / 255.0 * 75.0)      # content.age_bias: these builders count 0..100, weathered under 60
		if ctx.has("wealth"):
			# A region settlement's building (only they pass wealth): the builders may lay its rooms for walking in
			# (M4StructureBuilder reads `region`: the tavern's first table stands off the door's line).
			plan["region"] = true
		var fit := int(ctx.get("rooms", 0)) >= 1 and RoomFit.takes(kind)
		var pieces: RoomPieces = ctx.get("pieces")          # the rooms' audit: which voxels are one piece
		if (fit or _owned(ctx)) and not is_instance_valid(pieces):
			pieces = RoomPieces.new()
		if fit:
			plan["rooms"] = int(ctx["rooms"])                # what a builder mends itself
		if is_instance_valid(pieces):
			plan["pieces"] = pieces
		var lot: Vector3i = plan.lot_size
		var vol := VoxelVolume.new()
		var gy := 14
		vol.create(Vector3i(lot.x + 4, lot.y + gy + 4, lot.z + 4))
		var res: Dictionary
		if civic == 7:
			res = M7StructureBuilder.build(plan, vol, Vector3i(2, gy, 2))
		elif civic == 8:
			res = M8TownStructureBuilder.build(plan, vol, Vector3i(2, gy, 2))
		elif civic == 9:
			res = M8CityStructureBuilder.build(plan, vol, Vector3i(2, gy, 2))
		elif civic == 10:
			res = M9Structures.build(plan, vol, Vector3i(2, gy, 2))
		elif civic == 11:
			res = M12CraftCivicBuilder.build(plan, vol, Vector3i(2, gy, 2))
		elif civic == 12:
			res = M12GrandSacredBuilder.build(plan, vol, Vector3i(2, gy, 2))
		elif m5:
			res = M5StructureBuilder.build(plan, vol, Vector3i(2, gy, 2))
		else:
			res = M4StructureBuilder.build(plan, vol, Vector3i(2, gy, 2))
		# The builders lay a ground pad under the lot. The overworld terrain is the ground: keep only a thin
		# footing skirt (2 voxels) so the plinth meets the terraces without a coplanar second ground.
		vol.fill_box(Vector3i(0, 0, 0), Vector3i(lot.x + 3, gy - 3, lot.z + 3), 0)
		if int(ctx.get("eaves", 0)) > 0:
			_no_lawn(vol, lot, gy)
		# Bare pad (lawn, path) goes altogether: where a lot overhangs a terrace it hung in the air as a green slab.
		for pz in lot.z + 4:
			for px in lot.x + 4:
				if vol.get_column_top(px, pz) <= gy + 1:
					vol.fill_box(Vector3i(px, 0, pz), Vector3i(px, gy + 1, pz), 0)
				elif String(ctx.get("variant", "")) != "":
					# A town's wall or gate: the builder's turf stays neither under an eave (it lay round the gateposts as a green
					# slab) nor at a post's foot, which goes into the ground in its own stuff. Belorgard's pieces pass no variant.
					var foot := vol.get_voxel(px, gy, pz)
					vol.fill_box(Vector3i(px, gy - 2, pz), Vector3i(px, gy - 1, pz), foot)
		var meta := {"m": 1, "m5": m5, "lot": [lot.x, lot.y, lot.z], "gy": gy, "lights": []}
		if ctx.has("pieces"):
			meta["slots"] = res.get("room_slots", {})
			meta["palette"] = res["palette"]
		if fit and res.has("door_world_pos"):
			var face := Vector3i(res.get("door_facing", Vector3i(0, 0, 1)))
			var set_out := RoomFit.settle(vol, RoomAudit.solid_of(res["palette"]), pieces, Vector3i(res["door_world_pos"]), Vector2i(face.x, face.z),
				RoomAudit.uses_of(res.get("room_slots", {})), RoomAudit.is_public(kind), RoomFit.MENDS.get(kind, []), gy)
			if ctx.has("pieces"):
				meta["fit"] = set_out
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
			if res.has("door_facing"):
				var dn := Vector3i(res["door_facing"])
				meta["door_n"] = [dn.x, dn.y, dn.z]       # the door's outward facing (SettlementDoors); read by nothing else
		if _owned(ctx):
			OwnRoom.fit(vol, meta, res["palette"], pieces)
		elif ctx.has("home"):
			_look_round_forge(vol, res, meta)
		return {"vol": vol, "meta": meta}
	var cctx := {culture = String(culture), biome = String(biome)}
	if ctx.has("wealth"):
		cctx["wealth"] = ctx["wealth"]          # region settlements (SETTLEMENTS.md); Belorgard passes no wealth
	if ctx.get("look") is Dictionary:
		cctx["look"] = ctx["look"]              # a region house's walls and roof (SETTLEMENTS.md 18); Belorgard passes none
	var desc := {type = kind, plan_seed = seed_v}
	var lk: Dictionary = ctx.get("k", {})       # New Journey look rules (LookKnobs); {} on a default journey
	if not lk.is_empty():
		cctx["style_spread"] = LookKnobs.num(lk, "spread")
		cctx["biome_adaptation"] = LookKnobs.num(lk, "adapt")
		cctx["jitter"] = LookKnobs.num(lk, "variety")
		cctx["clutter"] = LookKnobs.num(lk, "clutter")
		cctx["storeys_max"] = minf(LookKnobs.num(lk, "storeys"), 2.0)
		if LookKnobs.num(lk, "storeys") > 2.0:
			desc["storeys"] = 2.0                 # 3 asks every house that can for a full upper floor (no third floor is built)
		var worn := LookKnobs.condition_of(lk, seed_v)
		if worn >= 0:
			desc["condition"] = worn
		cctx["fresh"] = LookKnobs.num(lk, "age") < 0.0 and VoxelVolume.hash3(seed_v, 79, 3) < 0.15 - 0.85 * LookKnobs.num(lk, "age")
	if String(ctx.get("state", "")) == "burnt":
		desc["condition"] = "burned"            # a shell left from a sack (SettlementCity, SETTLEMENTS.md 21)
	var plan2 := CottageGrammar.plan_for(desc, cctx)
	if CottageGrammar.plan_refused(plan2) != "":
		desc["type"] = "cottage"
		plan2 = CottageGrammar.plan_for(desc, cctx)
	var home: Dictionary = ctx.get("home", {})
	HomeDwellers.settle(plan2, home)            # a named house's own people inside; nothing outside reads them
	if ctx.has("pieces"):
		plan2.interior["pieces"] = ctx["pieces"]
	var pf := CottageGrammar.prefab(plan2)
	var sz: Vector3i = pf.size
	var lo: Vector3i = pf.lo
	var hi: Vector3i = pf.hi
	var meta2 := {"m": 2, "size": [sz.x, sz.y, sz.z], "lo": [lo.x, lo.y, lo.z], "hi": [hi.x, hi.y, hi.z], "y0": int(pf.y0)}
	# The front door (CottageBuilder anchors.doors, sill centre on the front wall plane, local +Z out) for the region's
	# door contract (SettlementDoors, SETTLEMENTS.md 16). Its own key: Belorgard reads none of it.
	for d: Dictionary in (pf.c as CottageBuilder).anchors.get(&"doors", []):
		if str(d.get("kind", &"")) == "front":
			var at: Vector3i = d["at"]
			meta2["front_door"] = [at.x, at.y, at.z, int(d.get("w", 12)), int(d.get("h", 32))]
			break
	if not home.is_empty():
		meta2["looks"] = (pf.c as CottageBuilder).anchors.get(&"looks", [])
	if cctx.has("wealth"):
		# What a check of its rooms needs (HouseRoom): where the hearth, the stairs and the beds of the ground floor are used from.
		var uses: Array = []
		for u: Dictionary in (pf.c as CottageBuilder).anchors.get(&"uses", []):
			var on: StringName = u.floor
			var what: StringName = u.kind
			if on == &"g" and (what == &"hearth" or what == &"stair_foot" or String(what).begins_with("bed")):
				uses.append([String(u.kind), (u.at as Array).map(func(q: Vector2i) -> Array: return [q.x, q.y])])
		meta2["uses"] = uses
	if _owned(ctx):
		OwnRoom.fit(pf.vol, meta2, (pf.c as CottageBuilder).pal, null)
	return {"vol": pf.vol, "meta": meta2}


## A house of the country for the player to own (HomeDwellers `own`; Belorgard's three pass no wealth and are the cottage grammar's alone).
static func _owned(ctx: Dictionary) -> bool:
	return ctx.has("wealth") and String(ctx.get("state", "")) != "burnt" and bool((ctx.get("home", {}) as Dictionary).get("own", false))


static func _own_form(kn: StringName, seed_v: int, ctx: Dictionary) -> Dictionary:
	var told := RoomPieces.new()
	var g := CultureForms.grow(kn, seed_v, ctx, told)
	OwnRoom.fit(g["vol"], g["meta"], VoxelPalette.new(&"cottage"), told)
	return g


## The walked town's smithy as ValleyWorld.home_inside tells it: the pieces M4StructureBuilder._build_smithy sets (the
## quench butt stands 15 east and 1 north of the anvil), the doorway as wide as it is open.
static func _look_round_forge(vol: VoxelVolume, res: Dictionary, meta: Dictionary) -> void:
	var at := {}
	for op: Dictionary in res["ops_placed"]:
		var o3 := Vector3i(op["origin"])
		at[String(op["op"])] = Vector2i(o3.x, o3.z)
	if not at.has("forge_hearth"):          # theme-lint: ok (the builder's op)
		return
	var anvil: Vector2i = at["anvil"]          # theme-lint: ok (the builder's op)
	var pieces: Array = [["anvil", anvil], ["forge", at["forge_hearth"]], ["quench", anvil + Vector2i(15, -1)]]      # theme-lint: ok (kinds of look)
	for s: Dictionary in (res["room_slots"] as Dictionary).get(&"shop", []):
		pieces.append(["counter", Vector2i(Vector3i(s["pos"]).x, Vector3i(s["pos"]).z)])
	meta["looks"] = BuilderLooks.of(vol, res, pieces)
	var dw := Vector3i(res["door_world_pos"])
	var wide := 0
	for side: int in [-1, 1]:
		var k := 0 if side < 0 else 1
		while k < 16 and vol.get_voxel(dw.x + side * k, dw.y + 16, dw.z) == 0:
			k += 1
			wide += 1
	var high := 0
	while high < 48 and vol.get_voxel(dw.x, dw.y + high, dw.z) == 0:
		high += 1
	meta["front_door"] = [dw.x, dw.y, dw.z, wide, high]


static func _v3i(a: Variant) -> Vector3i:
	var arr: Array = a
	return Vector3i(int(arr[0]), int(arr[1]), int(arr[2]))


## The flowers of a house's window boxes, which its builder leaves as blocks: taken out of the volume, the meadow's own set in
## their earth instead. Rows of _add_plants, in voxels of the volume. Kept in `meta`: a second finish finds no blocks.
func _window_boxes(vol: VoxelVolume, meta: Dictionary) -> Array:
	if meta.has("boxes"):
		return meta["boxes"]
	var out: Array = []
	var sz := vol.get_size()
	var data := vol.get_data()
	var layer := sz.x * sz.z
	var wood: Array = pal.groups[&"plank"]
	var bed: Array = wood.duplicate()
	for earth: StringName in [&"dirt", &"soil", &"mud", &"sand", &"litter"]:      # each country fills its boxes with its own
		if pal.groups.has(earth):
			bed.append_array(pal.groups[earth] as Array)
	var leaves: Array = pal.groups[&"leaf"]
	var grown: Array = (pal.groups[&"flower"] as Array).duplicate()
	grown.append_array(leaves)
	var at := {}
	for id: int in grown:
		var i := data.find(id)
		while i >= 0:
			if i >= layer * 2 and int(data[i - layer]) in bed and int(data[i - layer * 2]) in wood:
				at[i] = true
			i = data.find(id, i + 1)
	var keys := at.keys()
	keys.sort()
	for i2: int in keys:
		var c := Vector3i(i2 % sz.x, i2 / layer, (i2 % layer) / sz.x)
		vol.set_voxel(c.x, c.y, c.z, 0)
		if c.y + 1 < sz.y and int(data[i2 + layer]) in leaves:
			vol.set_voxel(c.x, c.y + 1, c.z, 0)
		var h := VoxelVolume.hash3(c.x, c.y, c.z)
		var kinds: Array = [["daisy", "violet"], ["buttercup", "violet"], ["marigold", "daisy"]][int(VoxelVolume.hash3(sz.x, c.y / 24, sz.z) * 2.99)]
		match posmod(c.x + c.z, 4):
			0: out.append([kinds[0], Vector3(c.x, c.y, c.z), 0.62 + 0.2 * h, h * TAU])
			2: out.append([kinds[1], Vector3(c.x, c.y, c.z), 0.62 + 0.2 * h, h * TAU])
			_:
				if h > 0.35:
					out.append(["clover", Vector3(c.x, c.y, c.z), 0.75, h * TAU])
	meta["boxes"] = out
	return out


func _plant_boxes(out: Dictionary, boxes: Array, off: Vector3) -> void:
	if boxes.is_empty():
		return
	var list: Array = []
	for b: Array in boxes:
		list.append([b[0], (b[1] as Vector3) + Vector3(0.5, 0.0, 0.5) + off / S, b[2], b[3]])
	var fm := FineMesh.new()
	if out.get("mesh") is ArrayMesh:
		_add_plants(list, out["mesh"], fm)
	elif out.has("surfaces"):                      # a house for the country: bare surfaces, no mesh (surfaces_only)
		_plants_into(list, fm)
		var surfs: Array = out["surfaces"]
		surfs.append([fm.result()["arrays"], false])


## The fast half: mesh, collision, lights, door and chimney from a grown volume.
func finish_structure(g: Dictionary) -> Dictionary:
	var vol: VoxelVolume = g["vol"]
	var meta: Dictionary = g["meta"]
	var boxes := _window_boxes(vol, meta)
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
		out.merge(_drawn(vol, Vector2i(lot.x + 4, lot.z + 4), off / S))
		out.merge({"col": scol,
			"size": Vector3(lot) * S, "lights": lights, "hooks": [], "top": _chimney_top(vol, off)})
		_plant_boxes(out, boxes, off)
		if meta.has("flames"):
			out["flames"] = (meta["flames"] as Array).map(func(f: Array) -> Dictionary:
				return {"pos": Vector3(float(f[0]), float(f[1]), float(f[2])) * S + off, "size": float(f[3])})
		if meta.has("door"):
			out["door"] = Vector3(_v3i(meta["door"])) * S + off
			if meta.has("door_n"):
				out["door_n"] = Vector3(_v3i(meta["door_n"]))
		_inside_of(meta, off, out)
		return out
	var sz := _v3i(meta["size"])
	var lo2 := _v3i(meta["lo"])
	var hi2 := _v3i(meta["hi"])
	var y0 := int(meta["y0"])
	var off2 := Vector3(-float(lo2.x + hi2.x + 1) * 0.5, -float(y0), -float(lo2.z + hi2.z + 1) * 0.5) * S
	var ccol: PackedVector3Array = vol.build_collision(Vector2i(0, 0), Vector2i(sz.x, sz.z), S, off2 / S)
	solid_slices(vol, off2, ccol)
	var out2 := _drawn(vol, Vector2i(sz.x, sz.z), off2 / S)
	out2.merge({"col": ccol,
		"size": Vector3(hi2 - lo2 + Vector3i.ONE) * S, "lights": [{"pos": Vector3(0.0, 1.4, 0.0), "color": Color(1.0, 0.70, 0.38), "energy": 1.4, "range": 6.5}],
		"hooks": [], "top": _smoke_top(vol, meta, off2)})
	_plant_boxes(out2, boxes, off2)
	_inside_of(meta, off2, out2)
	return out2


## The front door and the looks of a house whose meta carries them, in prefab space.
static func _inside_of(meta: Dictionary, off2: Vector3, out2: Dictionary) -> void:
	if meta.has("front_door"):
		var fd: Array = meta["front_door"]
		# Prefab space: the doorway's centre line on the sill, at the outer face of the front wall plane.
		out2["front_door"] = {"at": Vector3(float(fd[0]), float(fd[1]), float(fd[2]) + 1.0) * S + off2,
			"w": float(fd[3]) * S, "h": float(fd[4]) * S}
	if meta.has("uses") and meta.has("front_door"):
		# Prefab space: what a town house is lived in by (hearth, beds, stairs), each at the middle of the cells it is used from, at the
		# door's height (lane N: a house he buys there, CountryRoom).
		var uses: Array = []
		for u: Array in meta["uses"]:
			var mid := Vector2.ZERO
			for q: Array in u[1]:
				mid += Vector2(float(q[0]), float(q[1])) / float((u[1] as Array).size())
			uses.append({"kind": String(u[0]), "pos": Vector3(mid.x + 0.5, float((meta["front_door"] as Array)[1]), mid.y + 0.5) * S + off2})
		out2["uses"] = uses
	if meta.has("looks"):
		# Prefab space: where a body stands to look at each piece of a named house (ValleyWorld.home_inside).
		var looks: Array = []
		for l: Array in meta["looks"]:
			var look := {"kind": String(l[0]), "floor": String(l[1]),
				"pos": Vector3(float(l[2]) + 0.5, float(l[3]), float(l[4]) + 0.5) * S + off2}
			if l.size() > 6:
				look["way"] = Vector3(float(l[5]), 0.0, float(l[6]))      # the keeper's face; in the player's house, toward the piece
			looks.append(look)
		out2["looks"] = looks
	if meta.has("room"):
		# Prefab space: the floor of a house the player may own (OwnRoom), low corner and high.
		var rm: Array = meta["room"]
		out2["room"] = [Vector3(float(rm[0]), float(rm[1]), float(rm[2])) * S + off2, Vector3(float(rm[3]), float(rm[1]), float(rm[4])) * S + off2]


## P1 perf, town scale: a building's coarse mesh for far eyes, from `half`, its volume in voxels twice the size
## (VoxelCraftJob.halved): a quarter of the faces. [solid arrays, lit arrays], either null; [] when `half` is null. In
## the prefab's own space, as finish_structure places it.
func coarse_arrays(g: Dictionary, half: VoxelVolume) -> Array:
	if not is_instance_valid(half):
		return []
	var meta: Dictionary = g["meta"]
	var off := Vector3.ZERO
	if int(meta["m"]) == 1:
		var lot := _v3i(meta["lot"])
		off = Vector3(-float(lot.x + 4) * 0.5, -float(int(meta["gy"])), -float(lot.z + 4) * 0.5) * S
	else:
		var lo2 := _v3i(meta["lo"])
		var hi2 := _v3i(meta["hi"])
		off = Vector3(-float(lo2.x + hi2.x + 1) * 0.5, -float(int(meta["y0"])), -float(lo2.z + hi2.z + 1) * 0.5) * S
	var hs := half.get_size()
	var bt := Kit.Batch.new()
	for hf: Array in half.call(&"mesh_surfaces", Vector2i.ZERO, Vector2i(hs.x, hs.z), S * 2.0, off / (S * 2.0), merged_on()):
		bt.add_arrays(hf[0] as Array, Transform3D.IDENTITY, bool(hf[1]))
	var out: Array = [null, null]
	for sf: Array in RegionPager.batch_surfaces(bt, null, null):
		out[1 if bool(sf[2]) else 0] = sf[0]
	return out


## A form that says where its smoke comes out (CultureForms: a hole over the fire, a pipe, a vent; [] where no fire is kept).
func _smoke_top(vol: VoxelVolume, meta: Dictionary, off: Vector3) -> Vector3:
	if not meta.has("smoke"):
		return _chimney_top(vol, off)
	var a: Array = meta["smoke"]
	return Vector3(float(a[0]) + 0.5, float(a[1]), float(a[2]) + 0.5) * S + off if a.size() == 3 else Vector3.INF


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


## `rooms`: the journey's rooms (RoomsSwitch): 0 as they were before anybody set them out.
func build_prop(kind: String, seed_v: int = 1, rooms: int = 0) -> Dictionary:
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
		"falls_rock": out = _falls_rock(seed_v)
		"barrow_arch": out = _barrow_arch(seed_v)
		"jetty": out = _jetty(seed_v)
		"stone_bridge": out = _bridge(seed_v)
		"tavern_hall": out = _tavern_hall(seed_v, rooms)
		"washing_line": out = _washing_line(seed_v)
		"hay_wagon": out = _hay_wagon(seed_v)
		"smith_stock": out = _smith_stock(seed_v)
		"water_trough": out = _water_trough(seed_v)
		"chicken_coop": out = _chicken_coop(seed_v)
		_: out = CultureProps.build(self, kind, seed_v) if CultureProps.has(kind) else _campfire(seed_v)
	return out


## Boundary pieces on the 0.5 m lattice (8 x 8 voxels), greedy-meshed: {arrays}. Courses and clumps are whole
## bands of one shade, so a piece is a few dozen quads. kind: wall | wall_cap | dry_wall | dry_wall_cap | thorn_hedge | hedge |
## fence_post | fence_rail_x (journeys from before the rails, RegionSwitch.rails),
## and PostRail's own: rail_post, rail_gate (they go half a metre into the ground; the stout one stands at a gate) | rail_bay (two rails, 2 m along x round the middle).
func boundary_piece(kind: String, variant: int) -> Array:
	var key := "b|%s|%d" % [kind, variant]
	if _cache.has(key):
		return _cache[key]
	if (kind == "hedge" or kind == "thorn_hedge") and Fine.on():
		var dry := kind == "thorn_hedge"            # cut thorn heaped along the field, as herders do
		var cols := {}
		for role: String in ["bush", "fern", "bark", "flower"]:
			var cs: Array = []
			for id: int in pal.groups[StringName(role)]:
				cs.append(pal._entries[id][0])
			cols[role] = cs
		if dry:
			for role2: String in ["deadwood", "thatch"]:
				cols[role2] = (pal.groups[StringName(role2)] as Array).map(func(id2: int) -> Color: return pal._entries[id2][0])
			_cache[key] = Fine.hedge(variant * 3 + 2, {"leaf": cols["deadwood"], "new": cols["thatch"], "bark": cols["deadwood"], "berry": cols["thatch"]})
			return _cache[key]
		_cache[key] = Fine.hedge(variant, {"leaf": cols["bush"], "new": cols["fern"], "bark": cols["bark"], "berry": cols["flower"]})
		return _cache[key]
	if kind == "rail_post" or kind == "rail_gate" or kind == "rail_bay":
		_cache[key] = _post_rail(kind, variant)
		return _cache[key]
	var p := Pen.new(pal, 8, 28, 8, 300 + variant * 17)
	p.cx = 0
	p.cz = 0
	match kind:
		"wall", "wall_cap", "dry_wall", "dry_wall_cap":      # dry: laid of the hill's own warm stone, nothing green on it
			var y := 0
			var c := 0
			while y < 14:
				var hh := 2 + int(p.r(c + 3) * 2.0)
				var inset := 1 if p.r(c + 11) > 0.72 else 0
				var ids: Array = pal.groups[&"cobble"]
				if kind.begins_with("dry"):
					ids = (pal.groups[&"strata"] as Array) + (pal.groups[&"found"] as Array)
				var idv: int = ids[int(p.r(c + 20) * 97.0) % ids.size()]
				p.vol.fill_box(Vector3i(inset, p.gy + y, inset), Vector3i(7 - inset, p.gy + mini(y + hh - 1, 13), 7 - inset), idv)
				y += hh
				c += 1
			if kind.ends_with("_cap"):
				p.box(&"strata" if kind == "dry_wall_cap" else &"stone", 2, 14, 2, 5, 16, 5)
			elif variant % 3 == 0 and kind == "wall":
				p.box(&"moss", 0, 14, 0, 7, 14, 7)
		"hedge", "thorn_hedge":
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


func _post_rail(kind: String, variant: int) -> Array:
	var plank: Array = pal.groups[&"plank"]      # one wood for all of it: posts of oak stood black beside the rails
	if kind == "rail_gate":
		var g := Pen.new(pal, 6, 22, 6, 710 + variant)
		g.vol.fill_box(Vector3i(1, 0, 1), Vector3i(4, g.gy + 19, 4), plank[1])
		g.vol.fill_box(Vector3i(0, g.gy + 18, 0), Vector3i(5, g.gy + 18, 5), plank[variant % 2 * 2])      # its cap
		return Kit.greedy(g.vol.get_data(), g.size, pal._entries, 1, Vector3(3.0, float(g.gy), 3.0), false)
	if kind == "rail_post":
		var p := Pen.new(pal, 5, 20, 5, 700 + variant)
		var tall := 16 + (variant + 1) % 2
		p.vol.fill_box(Vector3i(1, 0, 1), Vector3i(3, p.gy + tall, 3), plank[1])
		p.vol.set_voxel(1 + (variant % 2) * 2, p.gy + tall, 1, 0)          # hewn, not sawn: a corner off its head
		return Kit.greedy(p.vol.get_data(), p.size, pal._entries, 1, Vector3(2.5, float(p.gy), 2.5), false)
	var r := Pen.new(pal, 32, 16, 4, 720 + variant)
	for lay in 2:
		var y := r.gy + 7 + lay * 6
		r.vol.fill_box(Vector3i(0, y, 1), Vector3i(31, y + 1, 2), plank[(variant + lay) % plank.size()])
		var knot := 5 + int(r.r(lay + 3) * 20.0)
		r.vol.fill_box(Vector3i(knot, y + (variant + lay) % 2, 2), Vector3i(knot + 1, y + (variant + lay) % 2, 2), plank[(variant + lay + 1) % plank.size()])
	return Kit.greedy(r.vol.get_data(), r.size, pal._entries, 1, Vector3(16.0, float(r.gy), 2.0), false)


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
	p.drum(&"dark", -10, 0, 1, 5, 6.5)
	p.disc(p.one(&"kitwater", 0), -10, 0, 6, 6, 6.5)          # it had a dark floor and no water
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
	p.fill(p.one(&"kitwater", 1), 12, 3, -6, 28, 4, 0)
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
	p.box(&"ember", x - 2, 2, z - 2, x + 1, 2, z + 1)
	p.flame(x, 3.0, z, 1.5)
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


## A spoked wheel that rolls along X, as every cart here is drawn. (They stood across their carts, through the beds.)
func _wheel(p: Pen, x: int, y: int, z: int, rad: int) -> void:
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var d := sqrt(float(dy * dy + dx * dx))
			if d <= float(rad) + 0.3 and (d >= float(rad) - 1.2 or dy == 0 or dx == 0 or absi(dy) == absi(dx)):
				p.set_v(&"oak" if d >= float(rad) - 1.2 else &"plank", x + dx, y + dy, z)
	p.box(&"iron", x - 1, y - 1, z, x + 1, y + 1, z)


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


## A drystone field wall, laid stone by stone: courses of unlike heights, stones of unlike lengths that stand a little
## proud of or behind one another, open joints of the stone's own shade, moss at the foot, flat cap stones, and here and
## there a cap fallen off and lying by the wall.
func _wall_run(p: Pen, x0: int, z0: int, x1: int, z1: int, h := 15) -> void:
	var a := Vector2(x0, z0)
	var run := Vector2(x1 - x0, z1 - z0)
	var n := maxf(run.length(), 1.0)
	var dir := run / n
	var side := Vector2(-dir.y, dir.x)
	var tones: Array = (p.pal.groups[&"cobble"] as Array) + (p.pal.groups[&"stone"] as Array)
	var dark_ones: Array = p.pal.groups[&"dstone"]
	var joint: int = dark_ones[dark_ones.size() - 1]
	var moss: Array = p.pal.groups[&"moss"]
	var sd := p.sd + x0 * 31 + z0 * 17
	# the courses, big stones low: [first voxel, height]
	var courses: Array[Vector2i] = []
	var y := 0
	while y < h:
		var ch := 3 if VoxelVolume.hash3(sd, y, 3) < 0.55 else (4 if y < h / 2 else 2)
		ch = mini(ch, h - y)
		if h - y - ch == 1:
			ch += 1
		courses.append(Vector2i(y, ch))
		y += ch
	# each course's stones: for every voxel along the wall, its stone's number and whether a joint opens there
	var laid: Array = []
	for c in courses.size() + 1:                         # the last one is the caps
		for face in 2:
			var of := PackedInt32Array()
			var open := PackedByteArray()
			of.resize(ceili(n) + 9)
			open.resize(of.size())
			var i := -int(VoxelVolume.hash3(sd + face, c, 11) * 5.0)
			var k := 0
			while i < of.size():
				var len := 4 + int(VoxelVolume.hash3(sd + face * 7, c, k + 40) * (4.0 if c < courses.size() else 5.0))
				for q in range(maxi(i, 0), mini(i + len, of.size())):
					of[q] = k
				if i >= 0 and i < of.size():
					open[i] = 1
				i += len
				k += 1
			laid.append([of, open])
	var lo := Vector2i(mini(x0, x1) - 5, mini(z0, z1) - 5)
	var hi := Vector2i(maxi(x0, x1) + 5, maxi(z0, z1) + 5)
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var rel := Vector2(x, z) - a
			var t := rel.dot(dir)
			var off := rel.dot(side)
			if t < -3.4 or t > n + 3.4 or absf(off) > 4.6:
				continue
			var i := clampi(roundi(t) + 4, 0, ceili(n) + 8)
			var face := 0 if off < 0.0 else 1
			var over := maxf(-t, t - n)                    # past the run's end: its rounded head
			var d := absf(off) if over <= 0.0 else Vector2(off, over).length()
			for c in courses.size():
				var row: Array = laid[c * 2 + face]
				var numbers: PackedInt32Array = row[0]
				var opens: PackedByteArray = row[1]
				var k := numbers[i]
				var tone := VoxelVolume.hash3(sd + face, c * 5, k + 200)
				var proud := 3.5 if VoxelVolume.hash3(sd + face, c * 5 + 1, k + 300) < 0.62 else 2.6
				if c == 0:
					proud += 0.6
				var gap := opens[i] == 1
				for h2 in courses[c].y:
					var yy := courses[c].x + h2
					var bed := h2 == courses[c].y - 1 and VoxelVolume.hash3(sd + face, c * 5 + 2, k + 500) < 0.45
					if d > (2.6 if gap or bed else proud):
						continue
					var id: int = joint if gap or bed else int(tones[int(tone * tones.size())])
					var m := VoxelVolume.hash3(floori((x + 200) / 5.0), sd, floori((z + 200) / 5.0))
					if d > 1.8 and yy >= 1 and float(yy) < m * 6.0 - 2.2 + 1.5 * VoxelVolume.hash3(x, yy, z):      # never the lowest: the footing draws that down the bank
						id = moss[int(VoxelVolume.hash3(x, yy, z) * moss.size())]
					_wall_set(p, x, yy, z, id)
			var cap: Array = laid[courses.size() * 2]
			var cap_no: PackedInt32Array = cap[0]
			var cap_open: PackedByteArray = cap[1]
			var ck := cap_no[i]
			if d <= 3.9 and VoxelVolume.hash3(sd, 77, ck) > 0.09:
				var thick := 2 if VoxelVolume.hash3(sd, 78, ck) < 0.7 else 1
				if cap_open[i] == 0 or d <= 2.6:
					for h2 in thick:
						_wall_set(p, x, h + h2, z, joint if cap_open[i] == 1 else int(tones[int(VoxelVolume.hash3(sd, 79, ck) * tones.size())]))
	# the caps that are gone lie by the foot of the wall
	var cap_of: PackedInt32Array = laid[courses.size() * 2][0]
	var last := -1
	for i in range(8, cap_of.size() - 8):
		if cap_of[i] == last:
			continue
		last = cap_of[i]
		if VoxelVolume.hash3(sd, 77, last) <= 0.09:
			var at := a + dir * float(i) + side * (7.0 if VoxelVolume.hash3(sd, 80, last) < 0.5 else -7.0)
			var g := tones[int(VoxelVolume.hash3(sd, 79, last) * tones.size())] as int
			p.fill(g, int(at.x) - 2, 0, int(at.y) - 2, int(at.x) + 2, 1, int(at.y) + 1)
			p.fill(moss[0], int(at.x) - 1, 1, int(at.y) + 1, int(at.x) + 1, 1, int(at.y) + 1)


func _wall_set(p: Pen, x: int, y: int, z: int, id: int) -> void:
	var v := Vector3i(p.cx + x, p.gy + y, p.cz + z)
	if v.x >= 0 and v.z >= 0 and v.y < p.size.y and v.x < p.size.x and v.z < p.size.z:
		p.vol.set_voxel(v.x, v.y, v.z, id)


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
	# The trunk lies across the verge, round and tapering: root plate at one end, sawn rounds where carters cut a way through.
	p.pole(&"trunk", Vector3(-112, 7.0, 0), Vector3(-66, 6.2, 0.6), 7.6, 6.6)
	p.pole(&"trunk", Vector3(-66, 6.2, 0.6), Vector3(-20, 5.4, -0.4), 6.6, 5.9)
	p.pole(&"plank", Vector3(-20.4, 5.4, -0.4), Vector3(-19.4, 5.4, -0.4), 5.1, 5.1)
	p.drum(&"dirt", -115, 0, 0, 3, 11.0)
	for k in 9:
		var a := float(k) * TAU / 9.0 + p.r(k) * 0.5
		var out := 9.0 + 9.0 * p.r(k + 20)
		p.pole(&"trunk", Vector3(-111, 7, 0), Vector3(-117 - 5.0 * p.r(k + 40), maxf(7.0 + sin(a) * out, 0.5), cos(a) * out), 3.0, 0.9)
	for k in 3:
		var x := -5.0 + float(k) * 16.0 + 3.0 * p.r(k + 60)
		var z := float(k) * 4.0 - 1.0
		var turn := (p.r(k + 64) - 0.5) * 7.0                # each lies as it rolled
		var rr := 5.7 - float(k) * 0.25
		p.pole(&"trunk", Vector3(x, rr - 0.6, z - turn), Vector3(x + 9.5, rr - 0.6, z + turn), rr, rr)
		p.pole(&"plank", Vector3(x - 0.5, rr - 0.6, z - turn * 1.1), Vector3(x + 10.0, rr - 0.6, z + turn * 1.1), rr * 0.86, rr * 0.86)
	p.pole(&"trunk", Vector3(60, 4.4, 8), Vector3(110, 3.0, 10), 5.0, 3.2)
	p.pole(&"plank", Vector3(59.5, 4.4, 8), Vector3(60.5, 4.4, 8), 4.3, 4.3)
	p.pole(&"trunk", Vector3(92, 4, 9), Vector3(104, 15, 20), 1.8, 0.7)
	p.pole(&"trunk", Vector3(-70, 9, 0), Vector3(-57, 27, -16), 2.4, 0.8)
	p.pole(&"trunk", Vector3(-50, 8, 2), Vector3(-43, 25, 18), 2.2, 0.8)
	p.pole(&"trunk", Vector3(30, -2, -30), Vector3(30, 7.4, -30), 8.0, 6.9)
	p.pole(&"plank", Vector3(30, 7.2, -30), Vector3(30, 8.0, -30), 6.1, 6.1)
	for k in 7:
		p.drum(&"moss", -96 + k * 11 + int(5.0 * p.r(k + 80)), int(4.0 * p.r(k + 90)) - 2, 11, 13 - k * 11 / 38, 2.0 + 2.0 * p.r(k + 100))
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
	p.pole(&"oak", Vector3(40, 13.5, -11.7), Vector3(68, 0.9, -8), 1.3, 0.9)
	p.pole(&"oak", Vector3(40, 13.5, 11.7), Vector3(68, 0.9, 8), 1.3, 0.9)
	p.pole(&"oak", Vector3(65, 2.3, -9.8), Vector3(65, 2.3, 9.8), 0.7, 0.7)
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
	# A bed of bracken under a hide, the blanket rolled at its head, a bow's length of cord, a quiver and a hare on the rafter.
	for bx in range(-18, 6, 3):
		for bz in range(-14, 0, 3):
			p.tuft(bx, bz, 2 + int(p.r(bx * 7 + bz + 400) * 2.0), &"fern")
	p.slab(&"belt", -12, 2, -12, 4, 2, -4, 9)
	for rz in range(-13, -2):
		var round_z := 1 if rz in [-13, -3] else 0
		p.fill(p.one(&"canvas", 1 if rz % 5 == 0 else 0), -18, 2 + round_z, rz, -14, 5 - round_z, rz)
	p.pole(&"belt", Vector3(18, 0.5, 2), Vector3(20, 12, -4), 1.6, 1.9)
	for ar in 3:
		p.pole(&"plank", Vector3(19 + ar, 10, -3), Vector3(20.5 + ar, 16, -6), 0.3, 0.3)
	p.cord(&"oak", PackedVector3Array([Vector3(-20, 30, 9), Vector3(-20, 24, 9)]), 0.25)
	p.pole(&"hair", Vector3(-20, 24, 9), Vector3(-20, 15, 9), 0.9, 1.7)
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


func _falls_rock(sd: int) -> Dictionary:
	var p := Pen.new(pal, 64, 52, 56, sd)
	for b: Array in [[-6, 0, 34, 13.0], [8, 3, 25, 11.0], [-17, 5, 17, 8.0], [17, -6, 15, 8.0], [2, 13, 11, 8.0]]:
		for y in int(b[2]):
			var t := float(y) / float(b[2])
			var rr: float = float(b[3]) * pow(1.0 - t * t * t, 0.5) + 0.5 * sin(float(y) * 0.45 + float(b[0]))
			# Dark stone, moss on the crown. (A black foot read as a hollow under the boulder wherever it stood dry.)
			p.drum(&"dstone" if t < 0.85 else &"stone", int(b[0]) + int(t * 2.0), int(b[1]), y, y, maxf(rr, 1.5))
		p.drum(&"moss", int(b[0]) + 2, int(b[1]), int(b[2]) - 1, int(b[2]) - 1, float(b[3]) * 0.45)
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
	var p := Pen.new(pal, 200, 80, 16, sd)         # the flags at the rope's belly hang 3.06 m up: over a rider's head, not in it
	for px: int in [-97, 95]:
		p.drum(&"cobble", px, 0, 0, 1, 3.0)
		p.box(&"oak", px, 0, -1, px + 1, 70, 0)
		p.box(&"iron", px - 1, 68, -2, px + 2, 68, 1)
	p.col_mark()
	var cols: Array = [[&"paint", 0], [&"canvas", 2], [&"paint", 1], [&"hay", 2]]
	# One sag from pole to pole, straight between the flags' corners; each flag a pointed pennant sewn along it.
	var at := func(x: float) -> Vector3: return Vector3(x, 68.5 - 11.0 * (1.0 - (x / 95.0) * (x / 95.0)), 0.0)
	var pts := PackedVector3Array([at.call(-95.0)])
	for i in 16:
		var x0 := -93.5 + 11.9 * float(i)
		var a: Vector3 = at.call(x0)
		var b: Vector3 = at.call(x0 + 8.5)
		pts.append(a)
		pts.append(b)
		var c: Array = cols[posmod(i + sd, cols.size())]
		var tip := (a + b) * 0.5 + Vector3(0.0, -9.0, 0.9 * (p.r(i) - 0.5) * 4.0)      # each hangs a little its own way
		p.cloth(c[0], int(c[1]), PackedVector3Array([a, b, tip]))
	pts.append(at.call(95.0))
	p.cord(&"rope", pts, 0.38)
	return _finish(p, false)


## A hanging sign on a post. sd % 5: 0 the Sunken Flagon's tankard, 1 the smith's hammer, 2 the granary's sheaf,
## 3 the cobbler's boot, 4 the baker's loaf.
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
		match sd % 5:
			0:      # the Flagon's tankard
				p.fill(p.one(&"hay", 2), -2, 32, face, 5, 40, face)
				p.fill(p.one(&"canvas", 2), -2, 40, face, 5, 41, face)
				p.fill(p.one(&"hay", 2), 6, 34, face, 7, 38, face)
			1:      # the smith's hammer
				p.fill(p.one(&"iron", 1), -4, 37, face, 7, 41, face)
				p.fill(p.one(&"plank", 0), 1, 31, face, 2, 36, face)
			2:      # the granary's sheaf
				for k in 5:
					p.fill(p.one(&"wheat", k), -3 + k * 2, 31, face, -3 + k * 2, 42 - absi(k - 2), face)
				p.fill(p.one(&"rope", 0), -4, 35, face, 6, 36, face)
			3:      # the cobbler's boot
				p.fill(p.one(&"boot", 0), -2, 33, face, 2, 42, face)
				p.fill(p.one(&"boot", 1), -2, 31, face, 7, 33, face)
			_:      # the baker's loaf and sheaf of wheat
				p.fill(p.one(&"hay", 3), -4, 32, face, 7, 36, face)
				p.fill(p.one(&"hay", 1), -3, 37, face, 6, 38, face)
				p.fill(p.one(&"hay", 0), -1, 34, face, -1, 37, face)
				p.fill(p.one(&"hay", 0), 3, 34, face, 3, 37, face)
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


## A winter's wood: split billets, their pale ends to the front and the back, between posts under a plank lean-to; more or less of it is
## burned, by the seed; a chopping block with the axe left in it, and the next logs to be split.
func _woodpile(sd: int) -> Dictionary:
	var p := Pen.new(pal, 80, 48, 48, sd)
	var left := -30 + int(p.r(1) * 12.0)                       # so much of the lowest rows is left: the rest is burned
	var y := 0
	var row := 0
	var out := 0
	var under := PackedInt32Array()
	under.resize(38)
	while y < 19:
		var x := -30 if y < 9 else left
		var tall := 3 + int(p.r(40 + row) * 2.0)
		var n := 0
		while x < 7:
			var key := row * 29 + n
			var wide := 3 + int(p.r(100 + key) * 3.0)
			out = (out + 1 + int(p.r(300 + key) * 2.0)) % 3              # no two side by side end at one depth
			var bark := p.one(&"trunk", int(p.r(500 + key) * 9.0))
			var e := mini(x + wide - 1, 7)
			var pick := int(p.r(900 + key) * 6.0)
			var pale := 0
			for _t in 6:                                             # nor of one shade with what lies under it
				pale = p.one(&"plank" if pick % 2 == 0 else &"hay", pick / 2)
				if not pale in under.slice(x + 30, e + 31):
					break
				pick = (pick + 1) % 6
			for xu in range(x, e + 1):
				under[xu + 30] = pale
			var short := 1 if p.r(1100 + key) < 0.5 else 0           # a quarter has lost a corner, a round one two
			p.fill(bark, x, y, -10 + out, e, y + tall - 1, 10 - out)
			for z2: int in [-10 + out, 10 - out]:
				p.fill(pale, x, y, z2, e, y + tall - 1, z2)
			p.clear(x, y + tall - 1, -11, x, y + tall - 1, 11)
			if short == 1:
				p.clear(e, y + tall - 1, -11, e, y + tall - 1, 11)
			x = e + 1
			n += 1
		y += tall
		row += 1
	for px: int in [-32, 8]:
		p.box(&"oak", px, 0, -14, px + 1, 30, -13)
		p.box(&"oak", px, 0, 12, px + 1, 25, 13)
	for z in range(-16, 16):
		p.slab(&"plank", -34, 31 - (z + 16) / 5, z, 10, 31 - (z + 16) / 5, z, 1)
	p.drum(&"trunk", 24, 6, 0, 7, 4.5)
	p.drum(&"plank", 24, 6, 7, 7, 3.4)
	p.fill(p.one(&"plank", 0), 23, 8, 6, 23, 17, 6)
	p.fill(p.one(&"iron", 0), 22, 8, 4, 24, 10, 8)
	for lg: Array in [[16, -12, 14, true], [19, -7, 10, false]]:      # the next to be split: round, ringed at the ends
		var x0 := int(lg[0])
		var z0 := int(lg[1])
		var ln := int(lg[2])
		for d in 4:
			var thin := 1 if d == 0 or d == 3 else 0
			if bool(lg[3]):
				p.fill(p.one(&"trunk", d + sd), x0, d, z0 + thin, x0 + ln, d, z0 + 3 - thin)
				for xe: int in [x0, x0 + ln]:
					p.fill(p.one(&"plank", 1 + int(d in [1, 2])), xe, d, z0 + thin, xe, d, z0 + 3 - thin)
			else:
				p.fill(p.one(&"trunk", d + sd + 1), x0 + thin, d, z0, x0 + 3 - thin, d, z0 + ln)
				for ze: int in [z0, z0 + ln]:
					p.fill(p.one(&"plank", 1 + int(d in [1, 2])), x0 + thin, d, ze, x0 + 3 - thin, d, ze)
	for k in 7:                                                     # chips
		p.fill(p.one(&"hay", k), 17 + int(p.r(k + 60) * 15.0), 0, 5 + int(p.r(k + 70) * 10.0), 17 + int(p.r(k + 60) * 15.0) + 1, 0, 5 + int(p.r(k + 70) * 10.0))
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
	p.box(&"ember", 43, 13, -20, 50, 14, -10)
	p.flame(45.5, 15.0, -17.0, 0.9)
	p.flame(48.5, 15.0, -13.0, 0.75)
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
	# Two ways in and out: to the market (4.4 m), and to the lane and Harrow's stable (2.6 m). Whoever walks straight at the drill, or
	# from it, comes through.
	for x in range(-86, 87, 14):
		for z: int in [-82, 82]:
			if z > 0 and (x == -44 or x == -30):
				continue
			p.box(&"oak", x, 0, z, x + 2, 17, z + 2)
	for z in range(-82, 83, 14):
		for x: int in [-86, 86]:
			if x < 0 and z > -40 and z < 30:
				continue
			p.box(&"oak", x, 0, z, x + 2, 17, z + 2)
	for y: int in [7, 13]:
		p.fill(p.one(&"plank", y), -86, y, -81, 88, y + 1, -81)
		p.fill(p.one(&"plank", y), -86, y, 83, -57, y + 1, 83)
		p.fill(p.one(&"plank", y), -16, y, 83, 88, y + 1, 83)
		p.fill(p.one(&"plank", y + 1), 87, y, -82, 87, y + 1, 84)
		p.fill(p.one(&"plank", y + 1), -85, y, -82, -85, y + 1, -39)
		p.fill(p.one(&"plank", y + 1), -85, y, 30, -85, y + 1, 84)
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
	p.box(&"oak", 2, 0, 68, 4, 7, 74)
	p.box(&"oak", 28, 0, 68, 30, 7, 74)
	p.slab(&"plank", 0, 8, 67, 32, 9, 75, 1)
	p.hook("work_station:drill", 0, 0)
	return _finish(p)


func _lamp_post(sd: int) -> Dictionary:
	var p := Pen.new(pal, 24, 64, 24, sd)
	p.drum(&"cobble", 0, 0, 0, 1, 3.0)
	# What hangs from a post by a way hangs over a rider's head: nothing under 3 m (tests/world/test_over_the_way.gd).
	p.box(&"oak", -1, 0, -1, 0, 58, 0)
	p.box(&"oak", -1, 57, -1, 0, 58, 6)
	p.beam(&"oak", Vector3(0, 51, 0), Vector3(0, 57, 4), 1)
	p.box(&"iron", -2, 50, 4, 1, 50, 7)
	p.box(&"lamp", -1, 51, 5, 0, 54, 6)
	p.box(&"iron", -2, 55, 4, 1, 55, 7)
	p.light(p.cx, 53 + p.gy, p.cz + 6, Color(1.0, 0.78, 0.46), 2.1, 8.0)
	return _finish(p)


func _bench(sd: int) -> Dictionary:
	var p := Pen.new(pal, 48, 32, 24, sd)
	p.box(&"oak", -14, 0, -3, -12, 7, 3)
	p.box(&"oak", 12, 0, -3, 14, 7, 3)
	p.slab(&"plank", -16, 8, -4, 16, 9, 4, 1)
	# The back: two rails on three uprights with air between them, so it is a bench from behind too and not a board.
	p.slab(&"plank", -16, 11, -4, 16, 13, -4, 3)
	p.slab(&"plank", -16, 15, -4, 16, 16, -4, 2)
	for ux: int in [-15, -1, 14]:
		p.box(&"oak", ux, 8, -5, ux + 1, 17, -5)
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
	# Two shafts bolted to the bed's sides, resting on the ground, and the bar to pull by.
	p.pole(&"oak", Vector3(7, 12.5, -11.6), Vector3(35, 0.8, -8), 1.2, 0.8)
	p.pole(&"oak", Vector3(7, 12.5, 11.6), Vector3(35, 0.8, 8), 1.2, 0.8)
	p.pole(&"oak", Vector3(32, 2.1, -9.8), Vector3(32, 2.1, 9.8), 0.7, 0.7)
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


## The square's fountain: a stepped ashlar basin 4.4 m across with a coping course, a pier with a carved bowl whose four lips each
## let a rope of water fall, an iron lantern on the finial, moss in the joints and tufts at the foot. The water is living water
## (BuiltWaters): the basin has a real floor of setts and pebbles under 0.38 m of it, the bowl one of stone.
func _fountain(sd: int) -> Dictionary:
	var p := Pen.new(pal, 84, 64, 84, sd)
	p.drum(&"cobble", 0, 0, 0, 0, 38.0)
	p.drum(&"ashlar", 0, 0, 1, 2, 36.0, 31.0)
	p.drum(&"ashlar", 0, 0, 1, 10, 33.0, 28.5)
	p.drum(&"stone", 0, 0, 11, 11, 34.0, 27.5)
	# The floor under the water: setts, two courses of pale stone round the pier, washed pebbles and the odd bronze coin.
	p.drum(&"cobble", 0, 0, 1, 2, 28.5)
	p.drum(&"stone", 0, 0, 2, 2, 12.0, 10.0)
	p.drum(&"stone", 0, 0, 2, 2, 26.0, 24.0)
	for k in 46:
		var pa := p.r(k + 200) * TAU
		var pr := 8.0 + 18.0 * sqrt(p.r(k + 300))
		var px := int(round(cos(pa) * pr))
		var pz := int(round(sin(pa) * pr))
		if k < 7:
			p.fill(p.one(&"wheat", k), px, 3, pz, px, 3, pz)
		elif k < 30:
			p.fill(p.one(&"pebble", k), px, 3, pz, px + (k & 1), 3, pz + ((k >> 1) & 1))
		else:
			p.fill(p.one(&"moss", k), px, 2, pz, px + 1, 2, pz + (k & 1))
	var basin := p.water(0.0, 9.0, 0.0, 28.6, 3.0)
	# The pier, the bowl and its water.
	# The pier in courses of single blocks; wet and dark a hand over the water, lime run down it in pale streaks from under the bowl.
	for y in range(1, 27):
		var course := (y - 1) / 5
		for x in range(-5, 6):
			for z in range(-5, 6):
				if maxi(absi(x), absi(z)) < 5:
					p.fill(p.one(&"stone", 1), x, y, z, x, y, z)
					continue
				var along := (x + 5) if absi(z) == 5 else (z + 18)
				var block := (along + (course & 1) * 3) / 6
				var wet_to := 11 + int(p.r(500 + along) * 4.0)
				var lime := p.r(540 + along * 3 + (7 if x + z > 0 else 0))
				if lime > 0.86 and along % 3 != 0 and maxi(absi(x), absi(z)) != mini(absi(x), absi(z)) and y > 26 - int((lime - 0.82) * 105.0) and p.r(700 + along * 31 + y) > 0.16:
					p.fill(p.one(&"ashlar", 3), x, y, z, x, y, z)
				elif y < wet_to:
					p.fill(p.one(&"moss" if p.r(560 + along * 5 + y) > 0.86 else &"dstone", course), x, y, z, x, y, z)
				elif (y - 1) % 5 == 4:
					p.fill(p.one(&"mortar", 0), x, y, z, x, y, z)
				elif p.r(640 + along) > 0.62 and y > 26 - int(p.r(660 + along) * 22.0):
					p.fill(p.one(&"dstone", along), x, y, z, x, y, z)          # wet runs beside the lime
				else:
					var tone := int(p.r(600 + course * 11 + block * 3) * 3.0) + (1 if p.r(800 + along * 29 + y) > 0.72 else 0)
					p.fill(p.one(&"ashlar" if p.r(1500 + along * 37 + y) > 0.12 else &"stone", tone), x, y, z, x, y, z)
	p.drum(&"stone", 0, 0, 27, 28, 8.0)
	p.drum(&"ashlar", 0, 0, 29, 32, 13.0, 9.5)
	p.drum(&"stone", 0, 0, 29, 29, 9.5)
	p.water(0.0, 31.6, 0.0, 9.6, 30.0)
	for k in 4:
		var a2 := float(k) * TAU / 4.0 + 0.785
		var way := Vector2(cos(a2), sin(a2))
		# A spout of dressed stone: the rim cut down to a channel, its tongue a hand beyond the bowl, a cheek on each side.
		for q in range(36, 64):
			var at := way * (float(q) * 0.25)
			for w in [-2, -1, 0, 1, 2]:
				var sx := int(round(at.x - way.y * float(w)))
				var sz := int(round(at.y + way.x * float(w)))
				if absi(w) == 2:
					p.fill(p.one(&"stone", 1), sx, 30, sz, sx, 32 if q < 58 else 31, sz)
				elif q < 62:
					p.clear(sx, 31, sz, sx, 33, sz)
					p.fill(p.one(&"stone", 0), sx, 30, sz, sx, 30, sz)
		p.jet(basin, way.x * 15.2, 31.5, way.y * 15.2, way, 0.62)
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
		# The meadow's own flowers, set close: a tall kind in the middle, low ones round the rim, leaves between.
		var tall: String = ["cornflower", "poppy", "marigold"][posmod(sd + side, 3)]
		var low: String = ["daisy", "violet", "buttercup"][posmod(sd + maxi(side, 0), 3)]
		p.plant(tall, Vector3(x, 8.6, 0.0), 0.95, p.r(side + 3) * TAU)
		p.plant("clover", Vector3(x, 8.8, 0.0), 1.0, p.r(side + 5) * TAU)
		for q in 4:
			var w := TAU * (float(q) + p.r(q + side * 7)) / 4.0
			p.plant(low if posmod(q, 2) == 0 else "dock", Vector3(float(x) + cos(w) * 2.2, 8.6, sin(w) * 2.2), 0.8 if posmod(q, 2) == 0 else 0.42, w)
	p.box(&"oak", -14, 0, -3, -12, 7, 3)
	p.box(&"oak", 12, 0, -3, 14, 7, 3)
	p.slab(&"plank", -16, 8, -4, 16, 9, 4, 1)
	# The back: two rails on three uprights with air between them, so it is a bench from behind too and not a board.
	p.slab(&"plank", -16, 11, -4, 16, 13, -4, 3)
	p.slab(&"plank", -16, 15, -4, 16, 16, -4, 2)
	for ux: int in [-15, -1, 14]:
		p.box(&"oak", ux, 8, -5, ux + 1, 17, -5)
	p.hook("sit", 0, 6)
	return _finish(p)


## A hitching rail with a water trough, a hay net and a mounting block.
## The inn's pen kit: a hitching rail with a trough, hay and a mounting block, and the lone trough. Three styles:
## 0 rustic (a hollowed log, a haycock or a bale, a sawn round and squared timbers), 1 planked (a boarded trough with
## iron bands, strapped bales, rough fieldstone steps), 2 dressed stone (an ashlar trough with a spout, stacked bales,
## ashlar steps with an iron ring). A seed from KIT_BASE up carries the style its settlement chose from culture and
## wealth (SettlementDress: KIT_BASE + style * 16 + seed); a smaller seed takes the style from itself.
const KIT_BASE := 1000


static func kit_style(sd: int) -> int:
	return clampi((sd - KIT_BASE) >> 4, 0, 2) if sd >= KIT_BASE else posmod(sd, 3)


static func kit_seed(style: int, sd: int) -> int:
	return KIT_BASE + clampi(style, 0, 2) * 16 + (sd & 15)


func _hitching_rail(sd: int) -> Dictionary:
	var p := Pen.new(pal, 96, 40, 40, sd)
	var style := kit_style(sd)
	# Posts with a rounded head, the rail let into them just below; iron tie rings hang from it.
	var post: StringName = &"kitpale" if style == 0 else &"oak"
	for px: int in [-34, -1, 32]:
		if style == 2:
			p.slab(&"ashlar", px - 1, 0, -2, px + 3, 2, 2, 3)          # a stone footing
		p.box(post, px, 0, -1, px + 2, 19, 1)
		for c: Array in [[px, -1], [px + 2, -1], [px, 1], [px + 2, 1]]:
			p.clear(int(c[0]), 19, int(c[1]), int(c[0]), 19, int(c[1]))
	p.slab(post, -36, 15, -1, 36, 17, 1, 2)
	p.fill(p.one(&"kitdark", 0), -36, 15, -1, 36, 15, -1)                      # the rail's shadowed under edge
	for rx: int in [-18, 15]:
		var iron := p.one(&"iron", 1)
		p.fill(iron, rx, 14, 2, rx, 14, 2)
		p.fill(iron, rx - 1, 11, 2, rx - 1, 13, 2)
		p.fill(iron, rx + 1, 11, 2, rx + 1, 13, 2)
		p.fill(iron, rx, 10, 2, rx, 10, 2)
	if style == 0:
		p.fill(p.one(&"bark", 1), -36, 15, -1, -36, 17, 1)
		p.fill(p.one(&"bark", 2), 36, 15, -1, 36, 17, 1)
	_kit_trough(p, -30, -5, 5, 14, style)
	_kit_bucket(p, -38, 9)
	_kit_hay(p, 13, 9, style, sd & 15)
	_kit_block(p, 27, 5, style)
	return _finish(p)


func _water_trough(sd: int) -> Dictionary:
	var p := Pen.new(pal, 64, 24, 32, sd)
	var style := kit_style(sd)
	_kit_trough(p, -23, 22, -6, 5, style)
	_kit_bucket(p, 28, 0)
	return _finish(p)


func _kit_water(p: Pen, x0: int, x1: int, z0: int, z1: int, y: int) -> void:
	p.fill(p.one(&"kitwater", 0), x0, y - 2, z0, x1, y - 1, z1)
	p.box(&"kitwater", x0, y, z0, x1, y, z1)
	for i in 2:                                     # a straw or two afloat; the sky on it is the shader's own (Surface.WATER)
		var gx := x0 + int(p.r(40 + i) * float(x1 - x0 + 1))
		var gz := z0 + int(p.r(60 + i) * float(z1 - z0 + 1))
		p.fill(p.one(&"straw", i), gx, y, gz, mini(gx + (1 if i & 1 else 0), x1), y, gz)


## A trough from x0 to x1 and z0 to z1, the water a voxel under its rim.
func _kit_trough(p: Pen, x0: int, x1: int, z0: int, z1: int, style: int) -> void:
	match style:
		0:      # a hollowed log on two chocks: bark without, pale cut ends with their rings
			var zc := (z0 + z1) * 0.5
			var rad := (z1 - z0) * 0.5 + 0.4
			var yc := rad + 0.5
			for cx2: int in [x0 + 4, x1 - 4]:
				p.fill(p.one(&"kitdark", 1), cx2 - 1, 0, z0 + 1, cx2 + 1, 1, z1 - 1)
			for y in range(1, int(yc) + 1):
				for z in range(z0 - 1, z1 + 2):
					var d := Vector2(float(z) - zc, float(y) - yc).length()
					if d > rad:
						continue
					var inner := d < rad - 1.6 and float(y) > yc - rad + 2.0
					if inner:
						if y < int(yc):
							p.fill(p.one(&"kitwater", 0), x0 + 1, y, z, x1 - 1, y, z)
						for x: int in [x0, x1]:
							p.fill(p.one(&"plank", 2 if d < 1.5 else 0), x, y, z, x, y, z)
					else:
						for x in range(x0, x1 + 1):
							p.set_v(&"bark" if d > rad - 0.9 or p.r(x * 13 + y * 7 + z) < 0.5 else &"wood", x, y, z)
						for x: int in [x0, x1]:
							p.fill(p.one(&"kitpale" if d > rad - 1.0 else &"plank", 0), x, y, z, x, y, z)
			_kit_water(p, x0 + 1, x1 - 1, int(ceil(zc - rad + 1.7)), int(floor(zc + rad - 1.7)), int(yc) - 1)
		2:      # dressed stone: a plinth, chamfered rim, courses with their joints, a lead spout and moss at the foot
			p.slab(&"dstone", x0 - 1, 0, z0 - 1, x1 + 1, 0, z1 + 1, 1)
			p.slab(&"ashlar", x0, 1, z0, x1, 9, z1, 3)
			p.clear(x0 + 2, 3, z0 + 2, x1 - 2, 9, z1 - 2)
			for x in range(x0, x1 + 1):
				for z: int in [z0, z1]:
					p.clear(x, 9, z, x, 9, z)
			for z in range(z0, z1 + 1):
				for x: int in [x0, x1]:
					p.clear(x, 9, z, x, 9, z)
			var mortar := p.one(&"mortar", 0)
			for course in 3:
				var cy := 1 + course * 3
				p.fill(mortar, x0, cy, z0, x1, cy, z0)
				p.fill(mortar, x0, cy, z1, x1, cy, z1)
				var off := 0 if course % 2 == 0 else 5
				for jx in range(x0 + 4 + off, x1, 10):
					p.fill(mortar, jx, cy, z0, jx, cy + 2, z0)
					p.fill(mortar, jx, cy, z1, jx, cy + 2, z1)
			for i in 14:
				var mx := x0 + int(p.r(90 + i) * float(x1 - x0 + 1))
				p.fill(p.one(&"moss", i), mx, 1, z0 if i & 1 else z1, mx + int(p.r(120 + i) * 3.0), 1 + int(p.r(150 + i) * 2.0), z0 if i & 1 else z1)
			p.fill(p.one(&"lead", 0), x0 - 2, 8, (z0 + z1) / 2, x0, 8, (z0 + z1) / 2 + 1)
			p.fill(p.one(&"iron", 0), x1 + 1, 5, (z0 + z1) / 2, x1 + 1, 7, (z0 + z1) / 2)
			_kit_water(p, x0 + 2, x1 - 2, z0 + 2, z1 - 2, 7)
		_:      # boarded: two boards a side with a dark seam under each, upright end boards, iron bands, a pale worn rim
			for lx: int in [x0 + 2, x1 - 3]:
				p.fill(p.one(&"kitdark", 1), lx, 0, z0 + 1, lx + 1, 1, z0 + 2)
				p.fill(p.one(&"kitdark", 1), lx, 0, z1 - 2, lx + 1, 1, z1 - 1)
			p.fill(p.one(&"plank", 1), x0, 2, z0, x1, 2, z1)
			for c in 2:
				var by := 3 + c * 3
				for z: int in [z0, z1]:
					p.fill(p.one(&"plank", [0, 2][c]), x0, by, z, x1, by + 2, z)
					p.fill(p.one(&"kitdark", 0), x0, by, z, x1, by, z)
			p.fill(p.one(&"kitpale", 0), x0, 9, z0, x1, 9, z0)
			p.fill(p.one(&"kitpale", 0), x0, 9, z1, x1, 9, z1)
			for x: int in [x0 - 1, x1 + 1]:
				for z in range(z0, z1 + 1):
					p.fill(p.one(&"plank", z & 1), x, 2, z, x, 9, z)
			for bx: int in [x0 + (x1 - x0) / 4, x1 - (x1 - x0) / 4]:
				p.fill(p.one(&"iron", 0), bx, 3, z0 - 1, bx, 8, z0 - 1)
				p.fill(p.one(&"iron", 0), bx, 3, z1 + 1, bx, 8, z1 + 1)
				p.fill(p.one(&"iron", 1), bx, 2, z0 - 1, bx, 2, z1 + 1)
			_kit_water(p, x0, x1, z0 + 1, z1 - 1, 8)


## A wooden bucket with two iron hoops, water in it and a rope handle.
func _kit_bucket(p: Pen, x: int, z: int) -> void:
	p.drum(&"plank", x, z, 0, 5, 2.6)
	p.drum(&"iron", x, z, 1, 1, 2.75)
	p.drum(&"iron", x, z, 4, 4, 2.75)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			p.clear(x + dx, 3, z + dz, x + dx, 5, z + dz)
			p.fill(p.one(&"kitwater", 0), x + dx, 3, z + dz, x + dx, 3, z + dz)
	p.fill(p.one(&"kitwater", 1), x, 4, z, x, 4, z)
	p.fill(p.one(&"rope", 0), x - 2, 6, z, x - 2, 7, z)
	p.fill(p.one(&"rope", 0), x + 2, 6, z, x + 2, 7, z)
	p.fill(p.one(&"rope", 1), x - 1, 8, z, x + 1, 8, z)


## One bale `l` long along x (or z), `w` across and `h` high, its foot at y: hay with its corners worn round, stalk
## ends paler on the cut faces, twine straps a third in from each end, stalks standing out of its top.
func _kit_bale(p: Pen, x0: int, y0: int, z0: int, l: int, w: int, h: int, along_x: bool, k: int) -> void:
	var sx := l if along_x else w
	var sz := w if along_x else l
	var hay: Array = pal.groups[&"hay"]
	for a in l:                                # pressed flakes across its length, each its own shade
		var base := int(p.r(k * 211 + a) * 3.0) + 1
		for y in range(y0, y0 + h):
			for b in w:
				var sh := base + (1 if p.r(k * 307 + a * 31 + y * 7 + b) < 0.07 else 0) - (1 if p.r(k * 311 + a * 29 + y * 5 + b) < 0.05 else 0)
				var id_v: int = hay[clampi(sh, 0, hay.size() - 1)]
				if along_x:
					p.fill(id_v, x0 + a, y, z0 + b, x0 + a, y, z0 + b)
				else:
					p.fill(id_v, x0 + b, y, z0 + a, x0 + b, y, z0 + a)
	for x in range(x0, x0 + sx):            # worn round on the long top edges
		for z in range(z0, z0 + sz):
			var edge_x := x == x0 or x == x0 + sx - 1
			var edge_z := z == z0 or z == z0 + sz - 1
			if (edge_x and edge_z) or ((edge_x or edge_z) and p.r(k * 97 + x * 7 + z) < 0.2):
				p.clear(x, y0 + h - 1, z, x, y0 + h - 1, z)
	# the cut ends show the stalks' ends: paler straw
	for e: int in ([x0, x0 + sx - 1] if along_x else [z0, z0 + sz - 1]):
		for y in range(y0, y0 + h - 1):
			for q in range(z0 if along_x else x0, (z0 + sz) if along_x else (x0 + sx)):
				if p.r(k * 131 + y * 17 + q) < 0.6:
					if along_x:
						p.set_v(&"straw", e, y, q)
					else:
						p.set_v(&"straw", q, y, e)
	var tw := p.one(&"belt", 0)              # dark twine, so the straps read against the hay
	for f: float in [0.28, 0.72]:
		var s := int(round(float(l - 1) * f))
		for y in range(y0, y0 + h):
			for q: int in [0, w - 1]:
				_kit_on_bale(p, tw, along_x, x0, z0, s, y, q)
		for q in range(1, w - 1):
			_kit_on_bale(p, tw, along_x, x0, z0, s, y0 + h - 1, q)
	for i in 4:                              # a few stalks standing out of the top
		var tx := x0 + int(p.r(k * 53 + i) * float(sx))
		var tz := z0 + int(p.r(k * 59 + i) * float(sz))
		p.set_v(&"straw", tx, y0 + h, tz)


func _kit_on_bale(p: Pen, id_v: int, along_x: bool, x0: int, z0: int, s: int, y: int, q: int) -> void:
	if along_x:
		p.fill(id_v, x0 + s, y, z0 + q, x0 + s, y, z0 + q)
	else:
		p.fill(id_v, x0 + q, y, z0 + s, x0 + q, y, z0 + s)


## Loose straw spilled on the ground round (x, z): one thin ragged layer, thick near the hay and thinning out.
func _kit_straw(p: Pen, x: int, z: int, rad: float, n: int, k: int) -> void:
	var r := int(ceil(rad))
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var d := Vector2(dx, (dz - 2) * 1.3).length() / rad     # spread most toward the front, where it is pulled from
			if d > 1.0 or p.r(k * 71 + (dx + 40) * 97 + dz) > pow(1.0 - d, 0.6) * 0.8 * float(n) / 30.0:
				continue
			p.set_v(&"straw" if p.r(k * 73 + dx * 5 + dz) < 0.6 else &"hay", x + dx, 0, z + dz)


## The hay by the rail, by its inn's seed `v` (0..15): 0 one strapped bale, 1 two bales stacked square on each other,
## 2 a bale opened into a heap with the fork stuck in it (a rustic yard keeps a haycock instead). The seed also turns
## the bale's flakes and stalks and which side the straw spills and the fork stands.
func _kit_hay(p: Pen, x: int, z: int, style: int, v: int) -> void:
	var k := v * 5 + 1
	var sg := 1 if v & 4 else -1                     # which hand the fork and the spill lean to
	match (v + style) % 3:
		0:
			_kit_bale(p, x - 7, 0, z - 4, 14, 8, 7, true, k)
			_kit_straw(p, x + sg * 2, z, 10.0, 26, k)
		1:
			_kit_bale(p, x - 7, 0, z - 4, 14, 8, 7, true, k)
			_kit_bale(p, x - 7 + (1 if v & 2 else 0), 7, z - 4, 13, 8, 6, true, k + 1)
			_kit_straw(p, x, z, 9.0, 18, k + 2)
		_:
			if style == 0:
				p.dome(&"hay", x, z, 0, 12, 7.5, 0.9)
				p.dome(&"straw", x, z, 11, 2, 2.0)
			else:
				_kit_bale(p, x - 7, 0, z - 4, 14, 8, 6, true, k + 3)
				p.dome(&"hay", x + sg * 2, z + 1, 6, 4, 5.0, 1.4)
			_kit_straw(p, x, z, 11.0, 34, k + 4)
			p.beam(&"kitpale", Vector3(x - 2 * sg, 1, z + 1), Vector3(x - 6 * sg, 17, z - 3), 1)      # the fork's haft
			for t in 3:
				p.fill(p.one(&"iron", 0), x - sg + t - 1, 0, z + 2, x - sg + t - 1, 1, z + 2)


## A mounting block 11 x 9 voxels from (x0, z0), its steps rising toward +x: 0 a two-step box of pale planks with dark seams
## and a step; 1 rough fieldstone, two steps; 2 dressed ashlar, three steps, an iron ring set in its side.
func _kit_block(p: Pen, x0: int, z0: int, style: int) -> void:
	var x1 := x0 + 10
	var z1 := z0 + 8
	match style:
		0:      # a plank box of two steps: pale boards laid along it, a dark seam between each, corner posts, worn treads
			for st: Array in [[x0, 0, 3], [x0 + 5, 4, 8]]:
				var sx0 := int(st[0])
				for y in range(int(st[1]), int(st[2]) + 1):
					var row := (y - int(st[1])) / 2
					var board := p.one(&"kitpale" if (row + (1 if sx0 == x0 else 0)) % 2 == 0 else &"plank", row)
					p.fill(board, sx0, y, z0, x1, y, z1)
					if (y - int(st[1])) % 2 == 1 and y < int(st[2]):     # the seam shows on the faces, not through the box
						var dk := p.one(&"kitdark", 0)
						p.fill(dk, sx0, y, z0, x1, y, z0)
						p.fill(dk, sx0, y, z1, x1, y, z1)
						p.fill(dk, sx0, y, z0, sx0, y, z1)
				for c: Array in [[sx0, z0], [sx0, z1], [x1, z0], [x1, z1]]:
					p.fill(p.one(&"plank", 2), int(c[0]), int(st[1]), int(c[1]), int(c[0]), int(st[2]), int(c[1]))
				p.fill(p.one(&"kitpale", 1), sx0 + 1, int(st[2]), z0 + 2, (sx0 + 3) if sx0 == x0 else (x1 - 1), int(st[2]), z1 - 2)   # the tread worn pale
			for nx: int in [x0 + 2, x0 + 7, x1 - 1]:          # nail heads
				var ny := 3 if nx < x0 + 5 else 8
				p.fill(p.one(&"iron", 0), nx, ny, z0, nx, ny, z0)
		1:
			p.box(&"stone", x0, 0, z0, x1, 4, z1)
			p.box(&"stone", x0 + 5, 5, z0, x1, 8, z1)
			for i in 12:                                  # knocked corners: it is fieldstone
				var cx2 := x0 + int(p.r(200 + i) * 11.0)
				var cz2 := [z0, z1][i & 1] as int
				var cy2 := [4, 8][(i >> 1) & 1] as int
				if cy2 == 8 and cx2 < x0 + 5:
					continue
				p.clear(cx2, cy2, cz2, cx2, cy2, cz2)
			var m := p.one(&"dstone", 0)
			p.fill(m, x0, 2, z0, x1, 2, z0)
			p.fill(m, x0, 2, z1, x1, 2, z1)
			for jx: int in [x0 + 3, x0 + 8]:
				p.fill(m, jx, 0, z0, jx, 1, z0)
				p.fill(m, jx, 0, z1, jx, 1, z1)
				p.fill(m, jx - 2, 3, z0, jx - 2, 4, z0)
				p.fill(m, jx - 2, 3, z1, jx - 2, 4, z1)
			for i in 8:
				var mx := x0 + int(p.r(230 + i) * 11.0)
				p.fill(p.one(&"moss", i), mx, 0, z0 if i & 1 else z1, mx + 1, int(p.r(240 + i) * 2.0), z0 if i & 1 else z1)
			p.fill(p.one(&"stone", 2), x0 + 1, 4, z0 + 2, x0 + 3, 4, z1 - 2)        # the tread worn pale
		_:
			var steps := [[x0, 3], [x0 + 4, 6], [x0 + 7, 9]]
			for st: Array in steps:
				p.slab(&"ashlar", int(st[0]), 0, z0, x1, int(st[1]) - 1, z1, 3)
			var mortar := p.one(&"mortar", 0)
			for st2: Array in steps:
				var sy := int(st2[1]) - 1
				p.fill(p.one(&"ashlar", 3), int(st2[0]), sy, z0, int(st2[0]), sy, z1)     # a pale nosing on each step
			for jy: int in [2, 5]:
				p.fill(mortar, x0 + (jy / 2) * 3, jy, z0, x1, jy, z0)
				p.fill(mortar, x0 + (jy / 2) * 3, jy, z1, x1, jy, z1)
			for jx: int in [x0 + 2, x0 + 6, x0 + 9]:
				p.fill(mortar, jx, 0, z0, jx, 1, z0)
				p.fill(mortar, jx, 0, z1, jx, 1, z1)
			p.fill(mortar, x1, 0, z0 + 4, x1, 8, z0 + 4)
			var ir := p.one(&"iron", 1)
			p.fill(ir, x1 + 1, 6, z0 + 3, x1 + 1, 6, z0 + 5)
			p.fill(ir, x1 + 1, 3, z0 + 3, x1 + 1, 3, z0 + 5)
			p.fill(ir, x1 + 1, 4, z0 + 2, x1 + 1, 5, z0 + 2)
			p.fill(ir, x1 + 1, 4, z0 + 6, x1 + 1, 5, z0 + 6)
			for i in 6:
				p.set_v(&"tuft", x0 - 1 + int(p.r(260 + i) * 13.0), 0, z0 - 1 if i & 1 else z1 + 1)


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
		p.box(&"ember", bx, 32, -2, bx + 3, 32, 1)
		p.flame(bx + 2.0, 33.0, 0.0, 1.0)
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


## The stair in the barrow's mouth: BARROW_STEPS steps of 4 voxels down and 8 back, the first edge at z -4.
const BARROW_STEPS := 8
const BARROW_DEEP := 40
const BOWL_LIGHT := Color(1.0, 0.58, 0.22)     # the barrow's fire bowls and its first torch


## A barrow's mouth: a long grassed mound with a stone portal in its end, a slab-lined passage going back to a low
## inner door and a stair down behind it, a torch burning at its foot, uprights stepping down on both sides of a
## forecourt, two fire bowls, candles left along the passage and a dead thorn on the crown. The front is +Z. The stair
## shows where the ground under it is cut to its steps (ValleySitePlan does for Belorgard's); elsewhere it is in the earth.
func _barrow_arch(sd: int) -> Dictionary:
	var p := Pen.new(pal, 192, 150 + BARROW_DEEP, 208, sd)
	p.gy += BARROW_DEEP
	p.foot = 8
	_barrow_mound(p)
	# The passage: cleared through the earth, lined and roofed with slabs.
	p.clear(-32, 0, -3, 32, 87, 80)
	p.fill(p.one(&"dstone", 1), -32, 77, -3, 31, 87, 62)
	_barrow_stair(p)
	for side: int in [-1, 1]:
		_orthostat(p, side * 33, 9, 6, 6, 76, side + 5)
	# The portal: two great uprights, the capstone across them, and a second slab let into the earth above.
	for side: int in [-1, 1]:
		_orthostat(p, side * 40, 38, 13, 27, 87, side + 1)
	p.fill(p.one(&"dstone", 0), -58, 88, 10, 57, 88, 68)
	p.fill(p.one(&"stone", 0), -62, 89, 8, 61, 101, 71)
	p.fill(p.one(&"stone", 1), -60, 102, 8, 58, 103, 68)
	for c: Array in [[-62, 98, 66, -55, 103, 71], [55, 99, 64, 61, 103, 71], [-62, 89, 69, -59, 93, 71], [38, 101, 69, 54, 103, 71]]:
		p.clear(c[0], c[1], c[2], c[3], c[4], c[5])        # weathered corners
	p.fill(p.one(&"stone", 3), -40, 104, 6, 44, 111, 44)
	# Turf creeping over the stones.
	for t: Array in [[-60, 104, 8, -42, 105, 40], [-60, 104, 41, -50, 104, 54], [40, 104, 8, 58, 105, 34], [-34, 112, 6, 30, 113, 28], [4, 112, 29, 22, 112, 38]]:
		p.fill(p.one(&"moss", int(t[0]) & 3), t[0], t[1], t[2], t[3], t[4], t[5])
	# A ring and its spokes, cut into the face of the capstone.
	for a in 40:
		var an := TAU * float(a) / 40.0
		for rr: float in [5.0, 2.0]:
			p.fill(p.one(&"dark", 0), int(round(cos(an) * rr)) - 1, int(round(sin(an) * rr)) + 95, 71, int(round(cos(an) * rr)) - 1, int(round(sin(an) * rr)) + 95, 71)
	for side: int in [-1, 1]:
		for k in 3:
			p.fill(p.one(&"dark", 0), side * (16 + k * 9), 91 + k, 71, side * (16 + k * 9), 99 - k, 71)
	# The forecourt: uprights stepping down and forward on each side, like arms held open.
	for side: int in [-1, 1]:
		_orthostat(p, side * 60, 62, 8, 8, 64 + int(p.r(side + 3) * 8.0), side + 4)
		_orthostat(p, side * 73, 74, 7, 7, 44 + int(p.r(side + 5) * 8.0), side + 5)
		_orthostat(p, side * 85, 76, 6, 6, 24 + int(p.r(side + 7) * 8.0), side + 2)      # clear of the trail
	# Trodden earth and a few flags, flush with the ground.
	for f: Array in [[-24, 58, -3, 74], [0, 56, 22, 70], [-25, 34, 1, 54], [4, 30, 24, 52]]:
		p.fill(p.one(&"cobble", int(f[0]) & 3), f[0], 0, f[1], f[2], 0, f[3])
	# Fire bowls on pillars, and the candles people leave along the passage.
	for side: int in [-1, 1]:
		var fx := side * 48
		_orthostat(p, fx, 92, 4, 4, 14, side + 1)
		p.drum(&"iron", fx, 92, 15, 15, 4.0)
		p.drum(&"iron", fx, 92, 16, 17, 6.0)
		p.drum(&"ember", fx, 92, 18, 18, 4.5)
		p.flame(fx + 0.5, 19.0, 92.5, 2.3)
		p.light(p.cx + fx, 26 + p.gy, p.cz + 92, BOWL_LIGHT, 1.5, 8.5)
		for c: Array in [[23, 30, 5], [20, 33, 3], [23, 19, 4], [22, 10, 6], [19, 8, 3]]:
			var cx2 := side * int(c[0]) + (2 if side < 0 else 0)
			p.fill(p.one(&"straw", 0), cx2, 0, c[1], cx2 + 1, int(c[2]) - 1, int(c[1]) + 1)
			p.flame(cx2 + 1.0, float(c[2]), float(c[1]) + 1.0, 0.36)
	p.light(p.cx, 14 + p.gy, p.cz + 14, Color(1.0, 0.66, 0.34), 0.9, 4.0)
	# A dead thorn on the crown.
	p.beam(&"deadwood", Vector3(-22, 88, -34), Vector3(-17, 116, -30), 4)
	for b: Array in [[-17, 114, -30, -34, 134, -26, 3], [-17, 116, -30, -4, 138, -36, 3], [-28, 127, -28, -46, 132, -20, 2], [-10, 128, -33, 12, 132, -28, 2], [-34, 134, -26, -36, 146, -34, 2],
			[-4, 138, -36, -12, 147, -30, 2], [2, 130, -30, 14, 142, -26, 2], [-40, 130, -22, -52, 142, -18, 2]]:
		p.beam(&"deadwood", Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), b[6])
	return _finish(p)


## The barrow's inner door and the stair behind it: a low lintel, eight steps between dressed walls under slabs that go
## down with them, and at the foot a way on into the dark with a torch beside it.
func _barrow_stair(p: Pen) -> void:
	var last := BARROW_STEPS - 1
	var foot := -4 * BARROW_STEPS
	var back := -4 - 8 * BARROW_STEPS - 16                                     # the wall at the foot of it
	p.fill(p.one(&"dstone", 0), -40, -8, -12, 39, 86, -4)                      # the mass it is cut in
	for k in 13:
		var i := mini(k, last)
		p.fill(p.one(&"dstone", 0), -40, -4 * i - 8, -11 - 8 * k, 39, 52 - 4 * i, -4 - 8 * k)
	for k in 10:                                                               # the way through, its roof going down with it
		var f := -4 * (mini(k, last) + 1)
		p.clear(-22, f, -11 - 8 * k, 21, f + 45, -4 - 8 * k)
	for side: int in [-1, 1]:                                                  # its walls in courses
		var x := -23 if side < 0 else 22
		for c in 10:
			var y := 36 - c * 8
			for n in 6:
				var z1 := -9 - n * 16 - (c & 1) * 8
				var z0 := maxi(z1 - 14, back + 1)
				if z0 < z1:
					p.fill(p.one(&"stone", c * 3 + n * 5 + side), x, y + 1, z0, x, y + 7, z1)
	for i in BARROW_STEPS:                                                     # the treads
		var f := -4 * (i + 1)
		var z1 := -4 - i * 8
		var z0 := z1 - 7 if i < last else back + 1
		p.fill(p.one(&"stone", i + 1), -22, f, z0, 21, f, z1)
		p.fill(p.one(&"dstone", i), -22, f, z1, 21, f, z1)
		p.fill(p.one(&"moss", i), -22, f, z0, -19 + (i & 1) * 2, f, z0 + 3)
	# The inner door: two uprights and a lintel.
	for side: int in [-1, 1]:
		_orthostat(p, side * 28, -2, 6, 6, 46, side + 2)
	p.fill(p.one(&"stone", 2), -40, 47, -9, 39, 60, 5)
	p.fill(p.one(&"dstone", 2), -36, 61, -7, 37, 76, 3)
	p.fill(p.one(&"moss", 1), -30, 61, 4, -12, 61, 5)
	# The foot: the way on, black, and the first torch.
	p.clear(-11, foot, back - 3, 10, foot + 33, back)
	p.fill(p.one(&"dark", 0), -12, foot, back - 6, 11, foot + 34, back - 4)
	p.fill(p.one(&"stone", 3), -15, foot + 34, back, 14, foot + 39, back + 2)
	p.fill(p.one(&"dark", 1), 16, foot + 20, back + 1, 16, foot + 21, back + 3)
	p.fill(p.one(&"plank", 1), 16, foot + 18, back + 3, 16, foot + 25, back + 3)
	p.flame(16.5, float(foot + 26), float(back) + 3.5, 0.8)
	p.light(p.cx + 14, foot + 27 + p.gy, p.cz + back + 9, BOWL_LIGHT, 2.4, 7.0)


## The barrow's earth: one long grassed back, highest over the chamber, in 2-voxel steps. Its greens are the
## ground's own, in broad patches, so the mound reads as risen out of the hill and not set down on it.
func _barrow_mound(p: Pen) -> void:
	var grass: Array = pal.groups[&"grass"]
	for z in range(-100, 62, 2):
		for x in range(-84, 84, 2):
			var u := absf(float(x) + 0.5) / 84.0
			var v := absf(float(z) + 14.0) / (76.0 if z > -14 else 86.0)
			var q := 1.0 - pow(u, 2.6) - pow(v, 2.6)
			if q <= 0.0:
				continue
			var h := int(100.0 * pow(q, 0.6) + 2.0 * VoxelVolume.hash3(x / 10, p.sd, z / 10)) / 2 * 2
			if h < 2:
				continue
			var patch := VoxelVolume.hash3(int(floor(float(x) / 14.0)), p.sd + 1, int(floor(float(z) / 14.0))) * 3.0 + VoxelVolume.hash3(x, p.sd + 2, z) * 1.4
			p.fill(grass[int(patch) % grass.size()], x, 0, z, x + 1, h - 1, z + 1)


## One upright slab: a single grey, edges broken in long steps, a worn shoulder, damp dark at the foot, moss on top.
func _orthostat(p: Pen, x: int, z: int, hw: int, hd: int, h: int, k: int) -> void:
	var grey := p.one(&"stone", k)
	for y in range(0, h, 4):
		var c := y / 4
		var l := int(VoxelVolume.hash3(p.sd + x, c / 4, z) * 2.4)
		var r2 := int(VoxelVolume.hash3(p.sd + z, c / 5, x) * 2.4)
		var f := int(VoxelVolume.hash3(p.sd + x, c / 3, z + 9) * 2.0)
		if h > 20 and y >= h - 8:
			l += 2 if k & 1 else 0
			r2 += 0 if k & 1 else 2
		p.fill(p.one(&"dstone", k) if y == 0 else grey, x - hw + l, y, z - hd, x + hw - r2, mini(y + 3, h - 1), z + hd - f)
	# Lichen and weathering on the face that is seen.
	for n in (h * hw) / 160:
		var lx := x - hw + 2 + int(VoxelVolume.hash3(p.sd + n, x, z) * float(hw * 2 - 6))
		var ly := 3 + int(VoxelVolume.hash3(p.sd + n, z, x + 7) * float(h - 10))
		var id_v: int = p.one(&"moss", n) if n % 3 == 0 else p.one(&"stone", k + 1 + n % 2)
		for yy in range(ly, ly + 2 + n % 4):
			for xx in range(lx, lx + 3 + (n + yy) % 3):
				for zz in range(z + hd, z + hd - 3, -1):
					if p.vol.get_voxel(p.cx + xx, p.gy + yy, p.cz + zz) != 0:
						p.vol.set_voxel(p.cx + xx, p.gy + yy, p.cz + zz, id_v)
						break
	p.fill(p.one(&"moss", k), x - hw + 3, h, z - hd, x + hw / 3, h, z + hd / 3)


## The fishing jetty: a plank walk from the east bank (+X) to a broad head over the pond, on oak piles, with mooring
## posts, a lantern, a net rack and a skiff tied alongside. The origin is the deck top.
func _jetty(sd: int) -> Dictionary:
	var p := Pen.new(pal, 208, 108, 120, sd)
	p.gy = 60                           # so deep the posts go under the boards: a quarter of a metre and more into the deepest bed (test_post_feet)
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
		p.fill(p.one(&"oak", px), px, -p.gy, pz, px + 2, top, pz + 2)
		if top > 0:
			p.fill(p.one(&"rope", 0), px - 1, 5, pz - 1, px + 3, 6, pz + 3)
	# Fender posts under its edge down to the bed, too close for a man: under the deck a swimmer found no way out, and in plate he
	# walked in along the bed. The corner by the shore stays open: who stands under the deck there wades out (test_out_of_the_water, (-64.4, 31.9)).
	for run: Array in [[-99, -43, -18, -43], [-99, 42, -18, 42], [-99, -43, -99, 42], [-18, -43, -18, -15], [-15, -13, 98, -13], [-15, 12, 98, 12]]:
		var n := maxi(absi(int(run[2]) - int(run[0])), absi(int(run[3]) - int(run[1]))) / 10
		for k in n + 1:
			var fx := int(run[0]) + (int(run[2]) - int(run[0])) * k / n
			var fz := int(run[1]) + (int(run[3]) - int(run[1])) * k / n
			p.fill(p.one(&"oak", (fx * 7 + fz * 3) & 3), fx, -p.gy, fz, fx + 1, -5, fz + 1)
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
	var fcol: PackedVector3Array = faces if faces is PackedVector3Array else PackedVector3Array()
	solid_slices(p.vol, off, fcol)
	# A float line from the head's inner post to the bank, past the one open side: who stands under the deck sees by its corks where the
	# water goes on to the shore. It gives way to a man: it is drawn, and no part of the collision above.
	p.fill(p.one(&"rope", 0), -23, 0, 39, -19, 1, 43)
	var line := func(x: int) -> int: return 43 + int(roundf(float(x + 20) * 0.12 + sin(float(x) * 0.17) * 1.4))
	p.fill(p.one(&"rope", 1), -20, wl, 43, -20, 0, 43)
	for x in range(-20, 40):
		p.fill(p.one(&"rope", (x >> 1) & 1), x, wl, mini(line.call(x), line.call(x + 1)), x, wl, maxi(line.call(x), line.call(x + 1)))
	for x in range(-14, 36, 9):
		var fz: int = line.call(x + 1)
		p.fill(p.one(&"canvas", 1 if (x + 14) % 27 == 0 else 2), x, wl - 1, fz - 1, x + 3, wl + 1, fz + 1)
	var made := _drawn(p.vol, Vector2i(p.size.x, p.size.z), off / S)
	made.merge({"col": fcol, "size": Vector3(p.size) * S, "lights": _lights_at(p, off), "hooks": p.hooks})
	return made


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
		# Laid in courses of blocks half a metre long, each tier under a weathered coping: slices a finger thick stood here, a nest
		# of plates at the waterline.
		for tier: Array in [[0, 8, 14, -7], [8, 15, 7, -13]]:
			for d in range(int(tier[0]), int(tier[1])):
				var hw := int(tier[2])
				var top := int(tier[3])
				for y0 in range(-80, top + 1, 6):
					var row := (y0 + 80) / 6
					var x := -hw
					while x < hw:
						var blk := (x + 48 + (row & 1) * 4) / 8
						var x1 := mini(x + 7 - (x + 48 + (row & 1) * 4) % 8, hw - 1)
						var idv := int(sto[posmod(row, sto.size())]) if y0 + 6 > top else int(ash[posmod(blk * 5 + row * 3 + int(tier[2]), ash.size())])
						p.fill(idv, pc + x, y0, -51 - d, pc + x1, mini(y0 + 5, top), -51 - d)
						p.fill(idv, pc + x, y0, 50 + d, pc + x1, mini(y0 + 5, top), 50 + d)
						x = x1 + 1
	# Moss and damp at the waterline.
	var moss: Array = pal.groups[&"moss"]
	for k in 60:
		var mx := -HALF + int(p.r(k) * float(HALF * 2 - 12))
		var face := -50 if (k & 1) == 0 else 49
		if p.vol.get_voxel(p.cx + mx, p.gy - 20, p.cz + face) != 0:
			for i in 5 + int(p.r(k + 40) * 6.0):                # a ragged beard, not a plate
				if p.vol.get_voxel(p.cx + mx + i, p.gy - 27, p.cz + face) == 0:      # past the pier's edge it hung in the arch's mouth and shut it to a swimmer
					break
				var h := int((1.0 - absf(float(i) - 4.0) / 7.0) * (3.0 + p.r(k + 70) * 5.0) + p.r(k * 13 + i) * 3.0)
				p.fill(moss[(k + i) % moss.size()], mx + i, -27, face, mx + i, -27 + h, face)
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
	var made := _drawn(p.vol, Vector2i(p.size.x, p.size.z), off / S)
	var fcol: PackedVector3Array = faces if faces is PackedVector3Array else PackedVector3Array()
	solid_slices(p.vol, off, fcol)
	made.merge({"col": fcol, "size": Vector3(p.size) * S, "lights": _lights_at(p, off), "hooks": p.hooks})
	return made


## The watermill's wheel, turning on its own about the X axle at the origin: two felloes of oak shod with iron, eight arms a
## side crossed by an inner ring, and broad elm floats that stand out past the rim to take the water.
## spec: {radius (m, to the floats' tips), width (m)}.
func mill_wheel(spec: Dictionary) -> ArrayMesh:
	var tip := int(round(float(spec.get("radius", 1.4)) * 16.0))
	var rad := tip - 4                          # the felloes; the floats reach past them
	var wid := maxi(int(round(float(spec.get("width", 0.9)) * 16.0)), 8)
	var n := tip * 2 + 6
	var p := Pen.new(pal, wid + 6, n, n, 7)
	var c := n / 2
	var oak := p.one(&"oak", 0)
	var oak2 := p.one(&"oak", 2)
	var plank := p.one(&"plank", 1)
	var plank2 := p.one(&"plank", 3)
	var iron := p.one(&"iron", 0)      # theme-lint: ok (palette group id, as the pieces beside it)
	var x0 := 2
	var x1 := wid + 3
	const FLOATS := 16
	for dy in range(-tip, tip + 1):
		for dz in range(-tip, tip + 1):
			var d := sqrt(float(dy * dy + dz * dz))
			if d > float(tip) + 0.3:
				continue
			var ang := atan2(float(dy), float(dz))
			var at := Vector3i(0, c + dy, c + dz)
			var q := fposmod(ang, TAU / FLOATS)
			var fl := minf(q, TAU / FLOATS - q) * d
			if d <= float(rad) and d >= float(rad) - 5.0:
				var id: int = iron if d > float(rad) - 1.0 else (oak if int(floor(ang * 8.0 / TAU + 8.0)) % 2 == 0 else oak2)
				p.vol.fill_box(at + Vector3i(x0, 0, 0), at + Vector3i(x0 + 1, 0, 0), id)
				p.vol.fill_box(at + Vector3i(x1 - 1, 0, 0), at + Vector3i(x1, 0, 0), id)
			elif absf(d - float(rad) * 0.52) < 1.3 and rad > 18:
				p.vol.fill_box(at + Vector3i(x0, 0, 0), at + Vector3i(x0, 0, 0), oak2)
				p.vol.fill_box(at + Vector3i(x1, 0, 0), at + Vector3i(x1, 0, 0), oak2)
			elif d < float(rad) and absf(fposmod(ang + PI / 8.0, PI / 4.0) - PI / 8.0) * d < 1.6:
				p.vol.fill_box(at + Vector3i(x0, 0, 0), at + Vector3i(x0 + 1, 0, 0), oak)
				p.vol.fill_box(at + Vector3i(x1 - 1, 0, 0), at + Vector3i(x1, 0, 0), oak)
			if d >= float(rad) - 7.0 and fl < 1.05:
				p.vol.fill_box(at + Vector3i(x0 + 1, 0, 0), at + Vector3i(x1 - 1, 0, 0), plank if int(d) % 4 != 0 else plank2)
			if d <= 5.0:
				p.vol.fill_box(at + Vector3i(x0 - 1, 0, 0), at + Vector3i(x0 + 2, 0, 0), iron if d > 3.6 else oak)
				p.vol.fill_box(at + Vector3i(x1 - 2, 0, 0), at + Vector3i(x1 + 1, 0, 0), iron if d > 3.6 else oak)
			if d <= 3.2:
				p.vol.fill_box(at, at + Vector3i(wid + 5, 0, 0), oak)
	var off := Vector3(-float(wid + 6) * 0.5, -float(c) - 0.5, -float(c) - 0.5) * S
	mark_cover(p.vol)
	return mesh_of(p.vol, Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, off / S)


## A metre of the dressed wall that holds the road up beside the mill, 3.9 m high from its foot under the water: courses of ashlar
## of uneven length with dark joints, a batter toward the foot, a coping, moss low down and ivy hanging from the top. The run goes
## along X, the face looks to +Z; three to choose from (`v`).
func mill_quay(v: int) -> ArrayMesh:
	const HIGH := 62
	var p := Pen.new(pal, 16, HIGH + 4, 16, 91 + v)
	p.gy = 0
	var joint := p.one(&"dstone", 0) if pal.groups.has(&"dstone") else p.one(&"stone", 0)
	var y := 0
	var row := 0
	while y < HIGH - 4:
		var h := 5 + int(p.r(row * 7 + 1) * 3.0)
		h = mini(h, HIGH - 4 - y)
		var face := 5 - int(float(y) / float(HIGH) * 4.0)          # it leans back as it rises
		p.fill(joint, -8, y, -7, 7, y + h - 1, face - 1)
		var x := -8 - int(p.r(row * 7 + 2) * 6.0)
		var k := 0
		while x < 8:
			var w := 7 + int(p.r(row * 31 + k) * 7.0)
			var proud := 1 if p.r(row * 17 + k * 3) > 0.72 else 0
			var g := &"ashlar" if p.r(row * 13 + k * 5) > 0.25 else &"stone"
			p.fill(p.one(g, int(p.r(row * 11 + k * 7) * 4.0)), maxi(x, -8), y, face - 1, mini(x + w - 2, 7), y + h - 2, face + proud - 1)
			x += w
			k += 1
		y += h
		row += 1
	p.slab(&"ashlar", -8, HIGH - 4, -7, 7, HIGH - 1, 3, 4)          # the coping
	# Moss where the water splashes, ivy down from the top in tongues.
	for x2 in range(-8, 8):
		var f_low := 5
		if p.r(500 + x2 * 3) > 0.35:
			p.box(&"moss", x2, 8, f_low, x2, 9 + int(p.r(520 + x2) * 7.0), f_low)
	if v != 1:
		for t in 2 + v:
			var cx0 := -7 + int(p.r(600 + t) * 13.0)
			var long := 14 + int(p.r(610 + t) * 26.0)
			for d in long:
				var yy := HIGH - 2 - d
				var half := 1 + int(2.6 * sin(float(d) * 0.35 + float(t)) * 0.5 + 1.6 * (1.0 - float(d) / float(long)))
				var zf := 5 - int(float(yy) / float(HIGH) * 4.0) + 1
				for x3 in range(cx0 - half, cx0 + half + 1):
					if p.r(d * 41 + x3 * 13 + t) > 0.28:
						p.box(&"leaf" if pal.groups.has(&"leaf") else &"moss", x3, yy, zf, x3, yy, zf + (1 if p.r(d * 7 + x3) > 0.6 else 0))
	return p.vol.build_mesh(Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, Vector3(-8.0, 0.0, -8.0))


## The millrace's sluice (ValleySitePlan.SLUICE): two oak posts in the walls, a head beam with its windlass, the board drawn
## half up on two iron-strapped stems so the race runs out under it, and a plank to cross by. The origin is the water's
## surface in the middle of the channel; the race runs along +Z.
func mill_sluice() -> ArrayMesh:
	const DOWN := 22                            # voxels of post under the water
	var p := Pen.new(pal, 56, 72, 30, 11)
	p.gy = DOWN
	for sx: int in [-1, 1]:
		var a := 13 if sx > 0 else -16
		p.slab(&"oak", a, -DOWN, -2, a + 3, 40, 1, 7)
		p.slab(&"oak", a + (4 if sx > 0 else -2), 14, -1, a + (5 if sx > 0 else -1), 22, 0, 4)      # its strut into the wall
	p.slab(&"oak", -19, 36, -2, 19, 39, 1, 9)
	p.slab(&"oak", -12, 20, -2, 12, 21, -2, 9)
	for k in 5:                                 # the board
		p.slab(&"plank", -12, 3 + k * 4, 0, 12, 6 + k * 4, 0, 5)
	for sx2: int in [-7, 6]:
		p.fill(p.one(&"iron", 0), sx2, 3, 1, sx2 + 1, 22, 1)      # theme-lint: ok (palette group id, as the pieces beside it)
		p.slab(&"oak", sx2, 23, 0, sx2 + 1, 47, 0, 8)
	p.slab(&"oak", -17, 41, -1, -15, 46, 1, 6)  # the windlass
	p.slab(&"oak", 14, 41, -1, 16, 46, 1, 6)
	p.fill(p.one(&"oak", 1), -18, 43, -1, 21, 45, 1)
	p.fill(p.one(&"rope", 0) if pal.groups.has(&"rope") else p.one(&"plank", 2), -8, 42, -2, -5, 46, 2)
	p.fill(p.one(&"rope", 0) if pal.groups.has(&"rope") else p.one(&"plank", 2), 5, 42, -2, 8, 46, 2)
	p.fill(p.one(&"iron", 0), 20, 38, 0, 20, 50, 0)      # theme-lint: ok (palette group id, as the pieces beside it)
	p.fill(p.one(&"iron", 0), 20, 44, -6, 20, 44, 6)      # theme-lint: ok (palette group id, as the pieces beside it)
	for z in [5, 9]:                            # the crossing planks
		p.slab(&"plank", -22, 13, z, 22, 14, z + 3, 3)
	var off := Vector3(-28.0, -float(DOWN), -15.0)
	return p.vol.build_mesh(Vector2i(0, 0), Vector2i(p.size.x, p.size.z), S, off)


# ------------------------------------------------------------------ the Sunken Flagon (walkable)

## Seats of the taproom (local metres, +Z out of the front door; yaw 0 faces +Z). ValleySitePlan and the AI's
## belorgard_places.json read the same numbers: three trestle tables, two benches each, two places a bench; and a settle by
## the fire. Each table: its middle, and 1.0 where it stands along z. The ways between them (1.5 m from the door to the bar,
## the stair's foot, the fire and an end of every table) are measured by tests/world/test_tavern_interior.gd.
const TAVERN_TABLES: Array[Vector3] = [Vector3(-3.375, -1.25, 0.0), Vector3(-3.375, 1.5, 0.0), Vector3(0.3125, -0.875, 1.0)]
## In journeys begun before that (rooms 0) (belorgard_places.json "before").
const TAVERN_TABLES_BEFORE: Array[Vector2] = [Vector2(-2.75, -1.25), Vector2(-2.75, 1.625), Vector2(0.625, -0.875)]
const TAVERN_HALF := Vector2(6.0, 4.5)


## The Sunken Flagon: a 12 x 9 m two-storey timber hall on a stone plinth, jettied upper floor, steep thatch and a
## stone stack at the back. Inside, a taproom you walk into: an inglenook hearth with a fire and its kettle, the bar along the east
## wall with its kegs, shelves and mead cask, three trestle tables with benches, a settle, the guest book on its chest, lanterns from the joists, and a stair along the
## west wall up to the sleeping loft (two beds, a chest, a rug). Front is +Z; the door is in the middle of it.
func _tavern_hall(sd: int, rooms := 0) -> Dictionary:
	var fitted := rooms >= 1
	var upper := rooms >= RoomsSwitch.UPPER_FLOOR
	var p := Pen.new(pal, 208, 192, 176, sd)
	# Pen z runs -88..87; the hall's ground walls are x -96..95, z -72..71, the upper front wall jetties to 77.
	var pl := p.one(&"plank", 0)
	# ---- plinth and floor
	p.slab(&"ashlar", -96, 0, -72, 95, 10, -69, 3)
	p.slab(&"ashlar", -96, 0, 68, 95, 10, 71, 3)
	p.slab(&"ashlar", -96, 0, -68, -93, 10, 67, 3)
	p.slab(&"ashlar", 92, 0, -68, 95, 10, 67, 3)
	p.slab(&"plank", -92, 0, -68, 91, 0, 67, 1)
	# ---- ground-floor walls: plaster between oak posts, rails and a wall plate
	p.fill(p.one(&"plast", 0), -96, 11, -72, 95, 51, -69)
	p.fill(p.one(&"plast", 1), -96, 11, 68, 95, 51, 71)
	p.fill(p.one(&"plast", 2), -96, 11, -68, -93, 51, 67)
	p.fill(p.one(&"plast", 0), 92, 11, -68, 95, 51, 67)
	_tavern_frame(p, 11, 51)
	# Door (1.25 m x 2.4 m) with a stone threshold, the leaf swung in against the wall.
	p.clear(-10, 1, 68, 9, 38, 71)
	p.box(&"oak", -12, 0, 67, -11, 40, 72)
	p.box(&"oak", 10, 0, 67, 11, 40, 72)
	p.box(&"oak", -12, 39, 67, 11, 41, 72)
	p.slab(&"stone", -12, 0, 72, 11, 0, 76, 1)
	p.slab(&"plank", 12, 1, 50, 13, 37, 66, 2)
	p.fill(p.one(&"iron", 0), 12, 18, 51, 13, 19, 53)
	# Ground windows: two front, two each side, one back (lattice panes, glowing warm).
	for w: Array in [[0, -64], [0, -40], [0, 28], [0, 52], [1, -44], [1, 20], [2, -44], [2, 20], [3, 40]]:
		_tavern_window(p, int(w[0]), int(w[1]), 18, 40)
	# ---- the wall plate under the upper floor, on all four walls: without it the sky stood in a strip over the stair
	for wp: Array in [[-96, -72, 95, -69], [-96, 68, 95, 71], [-96, -68, -93, 67], [92, -68, 95, 67]]:
		p.fill(p.one(&"oak", 1), int(wp[0]), 52, int(wp[1]), int(wp[2]), 55, int(wp[3]))
	# ---- ceiling joists and the upper floor (jettied 6 voxels over the front)
	for x in range(-88, 92, 16):
		p.box(&"oak", x, 52, -68, x + 2, 55, 77)
	p.slab(&"plank", -96, 56, -72, 95, 59, 77, 2)
	# Stairwell through the upper floor along the west wall.
	p.clear(-92, 52, -40, -77, 59, 30)
	# ---- upper walls (front on the jetty), frame, windows
	p.fill(p.one(&"plast", 1), -96, 60, -72, 95, 103, -69)
	p.fill(p.one(&"plast", 2), -96, 60, 74, 95, 103, 77)
	p.fill(p.one(&"plast", 0), -96, 60, -68, -93, 103, 73)
	p.fill(p.one(&"plast", 1), 92, 60, -68, 95, 103, 73)
	_tavern_frame(p, 60, 103, true)
	for w2: Array in [[0, -70], [0, -26], [0, 18], [0, 62], [1, -20], [2, -20], [3, -60], [3, 72]]:
		_tavern_window(p, int(w2[0]), int(w2[1]), 70, 92, true)
	if upper:                                   # the drovers' room has one of its own
		_tavern_window(p, 3, 33, 70, 92, true)
	p.box(&"oak", -96, 104, -72, 95, 107, -69)
	p.box(&"oak", -96, 104, 74, 95, 107, 77)
	for gx0: int in [-96, 92]:                   # and under the gables: the sky stood in a strip over the loft's side walls
		p.box(&"oak", gx0, 104, -68, gx0 + 3, 107, 73)
	# ---- roof: a steep thatch from front eave (z 83) to back eave (z -78), ridge along x, gables plastered
	var rz0 := -78
	var rz1 := 83
	var mid := 0.5 * float(rz0 + rz1)
	var half := 0.5 * float(rz1 - rz0)
	for z in range(rz0, rz1 + 1):
		var ry := 104 + int((half - absf(float(z) - mid)) * 0.8)
		p.slab(&"thatch", -101, ry - 4, z, 100, ry, z, 2)
		if absf(float(z) - mid) < 2.0:
			p.slab(&"ridge", -101, ry + 1, z, 100, ry + 2, z, 1)
	for y in range(108, 104 + int(half * 0.8)):
		var reach := half - float(y - 104) / 0.8 - 6.0
		if reach <= 0.0:
			break
		var za := int(ceil(mid - reach))
		var zb := int(floor(mid + reach))
		p.fill(p.one(&"plast", y), -96, y, za, -93, y, zb)
		p.fill(p.one(&"plast", y + 1), 92, y, za, 95, y, zb)
	for gx: int in [-96, 93]:
		p.box(&"oak", gx, 104, int(mid) - 1, gx + 2, 104 + int(half * 0.8) - 6, int(mid) + 1)
		p.beam(&"oak", Vector3(gx, 108, int(mid) - 50), Vector3(gx, 150, int(mid)), 2)
		p.beam(&"oak", Vector3(gx, 108, int(mid) + 50), Vector3(gx, 150, int(mid)), 2)
	# ---- inglenook hearth on the back wall, the stack through both floors and the roof
	p.slab(&"ashlar", -26, 0, -68, 25, 51, -58, 4)
	p.clear(-16, 1, -68, 15, 28, -58)
	p.fill(p.one(&"dark", 0), -16, 1, -68, 15, 28, -67)
	p.slab(&"stone", -26, 0, -57, 25, 0, -50, 1)
	p.box(&"oak", -28, 29, -59, 27, 31, -56)
	p.slab(&"trunk", -10, 1, -64, 9, 3, -61, 9)
	p.slab(&"trunk", -6, 4, -63, 5, 5, -61, 9)
	for k in 7:
		p.box(&"ember", -9 + k * 3, 3, -63, -8 + k * 3, 3 + int(p.r(k) * 1.6), -62)
	for hf: Array in [[-6.0, 1.15], [0.5, 1.7], [6.5, 1.3]]:
		p.flame(hf[0], 5.0, -61.5, hf[1])
	p.light(p.cx, 8 + p.gy, p.cz - 60, Color(1.0, 0.56, 0.28), 2.6, 11.0)
	p.fill(p.one(&"iron", 0), -4, 20, -63, 3, 21, -62)
	p.fill(p.one(&"iron", 1), -1, 12, -63, 0, 19, -62)
	p.drum(&"iron", 0, -61, 9, 13, 3.0)
	# Over the mantel: a painted shield and a pair of crossed boar spears.
	p.fill(p.one(&"paint", 0), -6, 36, -58, 5, 46, -58)
	p.fill(p.one(&"paint", 1), -2, 36, -58, 1, 46, -58)
	p.fill(p.one(&"iron", 1), -6, 46, -58, 5, 46, -58)
	p.beam(&"oak", Vector3(-22, 34, -57), Vector3(-8, 48, -57), 1)
	p.beam(&"oak", Vector3(21, 34, -57), Vector3(7, 48, -57), 1)
	p.slab(&"ashlar", -18, 56, -72, 17, 103, -62, 4)
	p.slab(&"ashlar", -10, 104, -72, 9, 180, -63, 4)
	p.slab(&"stone", -6, 181, -70, 5, 182, -64, 1)
	# ---- the bar along the east side, open at its back end; kegs on two racks against the east wall
	p.slab(&"plank", 50, 1, -18 if fitted else -30, 56, 16, 34, 3)
	p.slab(&"oak", 48, 17, -20 if fitted else -32, 57, 18, 36, 1)
	p.slab(&"plank", 57, 1, 30, 91, 16, 34, 3)
	p.slab(&"oak", 57, 17, 29, 91, 18, 36, 1)
	for mz: int in ([0, 12, 24] if fitted else [-22, -8, 6, 20]):
		p.fill(p.one(&"ale", 0) if pal.groups.has(&"ale") else p.one(&"dark", 0), 49, 19, mz, 51, 22, mz + 2)
	p.slab(&"plank", 76, 1, -62, 91, 2, 26, 1)
	var up := [-34, 10] if fitted else [-62, 26]            # the upper rack and the shelf: between the windows (z -51 to -37 and 13 to 27)
	p.slab(&"plank", 76, 20, up[0], 91, 21, up[1], 1)
	for kz in range(-56, 26, 12):
		_barrel(p, 84, kz, 3)
		if not fitted:
			_barrel(p, 84, kz, 22)
	if fitted:
		for kz4: int in [-27, -12, 3]:
			_barrel(p, 84, kz4, 22)
	p.slab(&"plank", 86, 40, up[0], 91, 41, up[1], 1)
	for kz2 in range(int(up[0]) + 2, int(up[1]) - 2, 5):
		var kind := posmod(kz2 * 7 + sd, 3)
		if kind == 0:
			p.fill(p.one(&"stone", kz2), 87, 42, kz2, 89, 46, kz2 + 2)
		elif kind == 1:
			p.fill(p.one(&"glass", 0), 88, 42, kz2, 88, 47, kz2)
		else:
			p.fill(p.one(&"plank", kz2), 87, 42, kz2, 89, 44, kz2 + 2)
	if fitted:
		_mead_cask(p)
	else:
		_crate(p, 60, 0, 18, 10, sd)
		_sack(p, 66, 8, 0)
	p.light(p.cx + 70, 40 + p.gy, p.cz + 0, Color(1.0, 0.7, 0.4), 1.2, 6.0)
	_tavern_lantern(p, 70, 0)
	if fitted:
		_taproom(p)
	else:
		_taproom_before(p)
	# ---- the stair along the west wall: 15 steps of 4 up and 6 along, solid underneath, a rail on its open side
	for k3 in 15:
		var z0 := 44 - k3 * 6
		p.slab(&"plank", -92, 0, z0, -77, k3 * 4 + 3, z0 + 5, 4)
	p.box(&"oak", -76, 0, -40, -75, 75, -39)
	p.beam(&"oak", Vector3(-76, 14, 46), Vector3(-76, 74, -40), 1)
	p.box(&"oak", -76, 0, 46, -75, 18, 47)
	# Guard rail round the stairwell upstairs.
	p.box(&"oak", -76, 60, -40, -75, 75, 30)
	p.box(&"oak", -92, 60, 30, -75, 75, 31)
	for rx in range(-90, -76, 4):
		p.box(&"oak", rx, 60, 30, rx, 74, 30)
	# ---- the floor over it: four rooms on a passage (FlagonUpper); in older journeys a loft with two beds, a chest, a rug, a candle
	if upper:
		FlagonUpper.body(p)
		FlagonUpper.lights(p)
	else:
		for bx: int in [24, 58]:
			p.slab(&"oak", bx, 60, -66, bx + 26, 65, -38, 6)
			p.slab(&"canvas", bx + 1, 66, -65, bx + 25, 68, -39, 3)
			p.fill(p.one(&"paint", bx / 24), bx + 1, 69, -52, bx + 25, 69, -39)
			p.fill(p.one(&"canvas", 2), bx + 6, 69, -64, bx + 20, 71, -59)
			p.box(&"oak", bx, 60, -68, bx + 26, 76, -67)
		p.slab(&"plank", -60, 60, -66, -42, 69, -58, 3)
		p.fill(p.one(&"iron", 0), -60, 66, -66, -42, 66, -58)
		p.fill(p.one(&"paint", 1), -24, 60, -10, 20, 60, 30)
		p.fill(p.one(&"paint", 0), -20, 60, -6, 16, 60, 26)
		p.slab(&"plank", 0, 60, -66, 10, 72, -58, 4)
		p.fill(p.one(&"lamp", 0), 4, 73, -63, 5, 75, -62)
		p.light(p.cx + 5, 76 + p.gy, p.cz - 60, Color(1.0, 0.74, 0.44), 1.0, 7.0)
	p.hook("tavern_door", 0, 74)
	if fitted:
		FlagonLook.dress(p, TAVERN_TABLES, upper)
	var out := _finish(p)
	out["top"] = _chimney_top(p.vol, Vector3(-float(p.cx) - 0.5, -float(p.gy), -float(p.cz) - 0.5) * S)
	# The stair is a ramp for the capsule and the camera (its voxel steps are 0.25 m, a wall to a capsule): two
	# triangles from the floor in front of the first step to the loft floor, lying on the step nosings.
	var col: PackedVector3Array = out["col"]
	var ra := Vector3(-92.5, 0.0, 54.5) * S
	var rb := Vector3(-76.5, 0.0, 54.5) * S
	var rc := Vector3(-76.5, 60.0, -35.5) * S
	var rd := Vector3(-92.5, 60.0, -35.5) * S
	col.append(ra); col.append(rb); col.append(rc)
	col.append(ra); col.append(rc); col.append(rd)
	out["col"] = col
	return out


## The mead cask on the bar's end by the fire, its tap over the edge to the room.
func _mead_cask(p: Pen) -> void:
	for cz2: int in [-17, -10]:
		p.box(&"oak", 49, 19, cz2, 56, 20, cz2 + 1)
	for cz3 in range(-19, -6):
		var ring := cz3 == -17 or cz3 == -9
		for cx in range(48, 58):
			for cy in range(20, 30):
				var out_r := Vector2(float(cx) - 52.5, float(cy) - 24.5).length()
				if out_r <= (4.9 if ring else 4.5):
					p.set_v(&"iron" if ring and out_r > 3.9 else &"plank", cx, cy, cz3)      # theme-lint: ok (a colour group of the palette)
	p.fill(p.one(&"iron", 1), 46, 21, -13, 48, 22, -12)      # theme-lint: ok (a colour group of the palette)


## The taproom's furniture as journeys have it since the rooms were set out (rooms 1): TAVERN_TABLES, a settle, the guest book.
func _taproom(p: Pen) -> void:
	# three trestle tables with a bench each side
	for t in TAVERN_TABLES.size():
		var tc := TAVERN_TABLES[t]
		var tx := roundi(tc.x * 16.0)
		var tz := roundi(tc.y * 16.0)
		var turned := tc.z > 0.5
		# One table's own frame: u along it, v across. `at` lays a box of that frame into the room.
		var at := func(lay: Callable, group: StringName, u0: int, y0: int, v0: int, u1: int, y1: int, v1: int) -> void:
			if turned:
				lay.call(group, tx + v0, y0, tz + u0, tx + v1, y1, tz + u1)
			else:
				lay.call(group, tx + u0, y0, tz + v0, tx + u1, y1, tz + v1)
		var board := func(g: StringName, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void: p.slab(g, x0, y0, z0, x1, y1, z1, 1)
		var post := func(g: StringName, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void: p.box(g, x0, y0, z0, x1, y1, z1)
		at.call(board, &"plank", -20, 12, -6, 19, 13, 6)
		for lx: int in [-16, 14]:
			at.call(post, &"oak", lx, 0, -4, lx + 2, 11, 4)
		at.call(post, &"oak", -15, 4, -1, 15, 5, 1)
		for bz: int in [-13, 13]:
			at.call(board, &"plank", -20, 6, bz - 2, 19, 7, bz + 2)
			for blx: int in [-18, 16]:
				at.call(post, &"oak", blx, 0, bz - 2, blx + 2, 5, bz + 2)
		# The boards are bare: what stands on them comes with who sits there (TableSets).
		_tavern_lantern(p, tx, tz)
		p.light(p.cx + tx, 38 + p.gy, p.cz + tz, Color(1.0, 0.72, 0.42), 1.1, 6.0)      # theme-lint: ok (the fire's light, as the old hall has it)
		for su: int in [-10, 10]:
			for sv: int in [-13, 13]:
				p.hook("sit", tx + (sv if turned else su), tz + (su if turned else sv))
	# A settle on the east side of the fire, turned to it, its back to the bar's end. Its arms are of the seat's height.
	p.slab(&"plank", 45, 6, -56, 49, 7, -37, 1)
	p.slab(&"plank", 50, 0, -56, 50, 24, -37, 3)
	for sl: int in [-56, -38]:
		p.box(&"oak", 45, 0, sl, 49, 5, sl + 1)
	for sz: int in [-51, -42]:
		p.hook("sit", 47, sz)
	# The guest book on its chest, under the window east of the door.
	p.slab(&"plank", 20, 0, 60, 35, 9, 67, 3)
	p.box(&"oak", 20, 10, 60, 35, 11, 67)
	for ix: int in [23, 32]:
		p.fill(p.one(&"iron", 0), ix, 0, 60, ix, 11, 60)      # theme-lint: ok (a colour group of the palette)
	p.fill(p.one(&"canvas", 0), 24, 12, 61, 31, 12, 66)
	p.fill(p.one(&"dark", 0), 27, 12, 61, 28, 12, 66)
	_taproom_walls(p)


## What is Marta's in it: her bell and her ledger on the bar, an oar and the picture of a ship, the cloaks of those who are in,
## the slate with what is owed, a pike on a board, herbs over the hearth's end, a mat and a bowl for the dog.
func _taproom_walls(p: Pen) -> void:
	# the ship's bell from the joist over the bar's corner, its cord down to the hand
	p.fill(p.one(&"iron", 0), 53, 44, 33, 53, 51, 33)      # theme-lint: ok (a colour group of the palette)
	p.drum(&"iron", 53, 33, 40, 43, 1.6)      # theme-lint: ok (a colour group of the palette)
	p.drum(&"iron", 53, 33, 38, 39, 2.6)      # theme-lint: ok (a colour group of the palette)
	p.fill(p.one(&"canvas", 0), 53, 33, 33, 53, 37, 33)
	# the ledger, open, on the keeper's side of the bar
	p.fill(p.one(&"dark", 0), 64, 19, 30, 73, 19, 35)
	p.fill(p.one(&"canvas", 0), 65, 20, 30, 68, 20, 35)
	p.fill(p.one(&"canvas", 1), 69, 20, 30, 72, 20, 35)
	# the rooms' keys on their board, at the bar's end by the door, where one asks for a bed
	p.box(&"oak", 55, 19, 21, 56, 31, 31)
	p.box(&"plank", 54, 21, 22, 54, 29, 30)
	for kx in 6:
		if kx == 3:
			p.fill(p.one(&"iron", 0), 53, 24, 23, 53, 24, 23)       # somebody has that one  # theme-lint: ok (a colour group of the palette)
			continue
		var kz5 := 23 + (kx % 3) * 3
		var ky := 28 if kx < 3 else 24
		p.fill(p.one(&"iron", 1), 53, ky - 2, kz5, 53, ky, kz5)      # theme-lint: ok (a colour group of the palette)
		p.fill(p.one(&"canvas", kx), 52, ky - 3, kz5, 52, ky - 2, kz5)
	# an oar along the back wall, west of the fire, and under it the ship in its frame
	p.box(&"oak", -76, 43, -67, -38, 44, -67)
	p.box(&"plank", -37, 41, -67, -30, 46, -67)
	for ix: int in [-68, -46]:
		p.fill(p.one(&"iron", 0), ix, 42, -68, ix, 45, -66)      # theme-lint: ok (a colour group of the palette)
	p.box(&"oak", -66, 22, -68, -46, 38, -68)
	p.fill(p.one(&"canvas", 0), -64, 28, -67, -48, 36, -67)
	p.fill(p.one(&"tunic", 0), -64, 24, -67, -48, 27, -67)
	p.fill(p.one(&"dark", 0), -61, 27, -67, -52, 28, -67)
	p.fill(p.one(&"dark", 0), -57, 29, -67, -57, 35, -67)
	p.fill(p.one(&"paint", 0), -56, 30, -67, -53, 34, -67)
	# pegs by the door with two cloaks and a hood
	p.box(&"oak", -31, 34, 67, -14, 35, 67)
	for c: Array in [[-29, &"tunic", 0, 15], [-23, &"paint", 1, 17], [-17, &"canvas", 1, 27]]:
		var cx := int(c[0])
		p.fill(p.one(&"iron", 0), cx, 33, 66, cx, 33, 66)      # theme-lint: ok (a colour group of the palette)
		p.fill(p.one(c[1], int(c[2])), cx - 1, 29, 65, cx + 1, 32, 66)
		p.fill(p.one(c[1], int(c[2])), cx - 2, int(c[3]), 65, cx + 2, 28, 67)
	# the slate east of the back window
	p.box(&"oak", 56, 22, -68, 72, 38, -68)
	p.fill(p.one(&"dark", 0), 57, 23, -67, 71, 37, -67)
	for row in 4:
		for n in 3 + posmod(row * 7, 5):
			p.fill(p.one(&"canvas", 0), 59 + n * 2, 25 + row * 3, -66, 59 + n * 2, 26 + row * 3, -66)
	# a pike on its board, over the dice
	p.box(&"oak", 91, 28, 40, 91, 35, 62)
	p.fill(p.one(&"stone", 0), 90, 30, 43, 90, 33, 56)
	p.fill(p.one(&"stone", 1), 90, 31, 57, 90, 32, 60)
	p.fill(p.one(&"stone", 0), 90, 29, 41, 90, 34, 42)
	p.fill(p.one(&"dark", 0), 89, 32, 56, 89, 32, 56)
	# herbs drying from the joist at the end of the bar
	for hz: int in [-30, -25]:
		p.fill(p.one(&"canvas", 0), 66, 47, hz, 66, 51, hz)
		p.fill(p.one(&"leaf", 0), 65, 42, hz - 1, 67, 46, hz + 1)
	# the dog's mat and bowl in the corner by the warm stone
	p.fill(p.one(&"canvas", 1), -44, 1, -67, -30, 1, -57)
	p.fill(p.one(&"paint", 1), -42, 1, -65, -32, 1, -59)
	p.drum(&"stone", -48, -64, 1, 2, 2.4)
	p.fill(p.one(&"dark", 0), -49, 2, -65, -47, 2, -63)



## The same as it stood in journeys begun before: never changed again.
func _taproom_before(p: Pen) -> void:
	for t in TAVERN_TABLES_BEFORE.size():
		var tc := TAVERN_TABLES_BEFORE[t] * 16.0
		var tx := int(tc.x)
		var tz := int(tc.y)
		p.slab(&"plank", tx - 20, 12, tz - 6, tx + 19, 13, tz + 6, 1)
		for lx: int in [tx - 16, tx + 14]:
			p.slab(&"oak", lx, 0, tz - 4, lx + 2, 11, tz + 4, 4)
		p.box(&"oak", tx - 15, 4, tz - 1, tx + 15, 5, tz + 1)
		for bz: int in [tz - 13, tz + 13]:
			p.slab(&"plank", tx - 20, 7, bz - 2, tx + 19, 8, bz + 2, 1)
			for blx: int in [tx - 18, tx + 16]:
				p.box(&"oak", blx, 0, bz - 2, blx + 2, 6, bz + 2)
		# The boards are bare: what stands on them comes with who sits there (TableSets).
		_tavern_lantern(p, tx, tz)
		p.light(p.cx + tx, 38 + p.gy, p.cz + tz, Color(1.0, 0.72, 0.42), 1.1, 6.0)
		for sx: int in [-10, 10]:
			p.hook("sit", tx + sx, tz - 13)
			p.hook("sit", tx + sx, tz + 13)
	# A settle and two stools by the fire.
	p.slab(&"plank", -50, 7, -52, -34, 8, -48, 1)
	p.slab(&"plank", -50, 9, -53, -34, 24, -53, 3)
	for sl: int in [-50, -36]:
		p.box(&"oak", sl, 0, -52, sl + 1, 6, -48)
	for st2: Array in [[30, -48], [38, -40]]:
		p.drum(&"trunk", int(st2[0]), int(st2[1]), 0, 7, 3.0)


## Oak posts every 24 voxels, a sill and a mid rail, and a brace in every other panel, on all four walls between
## heights y0 and y1. `upper` puts the front wall on the jetty (z 74..77).
func _tavern_frame(p: Pen, y0: int, y1: int, upper := false) -> void:
	var fz1 := 77 if upper else 71
	var fz0 := 74 if upper else 68
	var side_z1 := 73 if upper else 67
	for x in range(-96, 96, 24):
		p.box(&"oak", x, y0, -72, x + 2, y1, -72)
		p.box(&"oak", x, y0, fz1, x + 2, y1, fz1)
	p.box(&"oak", 93, y0, -72, 95, y1, -72)
	p.box(&"oak", 93, y0, fz1, 95, y1, fz1)
	for z in range(-72, side_z1 + 1, 24):
		p.box(&"oak", -96, y0, z, -96, y1, z + 2)
		p.box(&"oak", 95, y0, z, 95, y1, z + 2)
	var mid := (y0 + y1) / 2
	for ry: int in [y0, mid]:
		p.box(&"oak", -96, ry, -72, 95, ry + 1, -72)
		p.box(&"oak", -96, ry, fz1, 95, ry + 1, fz1)
		p.box(&"oak", -96, ry, -72, -96, ry + 1, fz1)
		p.box(&"oak", 95, ry, -72, 95, ry + 1, fz1)
	# The front is braced in its two corner bays: in the others the braces ran across the door's head and over the windows.
	for sg: int in [-1, 1]:
		p.beam(&"oak", Vector3(93 * sg, mid + 2, fz1), Vector3(75 * sg, y1, fz1), 2)
	for x2 in range(-96, 72, 48):
		p.beam(&"oak", Vector3(x2 + 3, mid + 2, -72), Vector3(x2 + 22, y1, -72), 2)
	if upper:
		# Jetty: joist ends and a bressumer under the overhang.
		p.box(&"oak", -96, 56, 72, 95, 59, 77)
	p.vol.fill_box(Vector3i(p.cx - 96, p.gy + y1, p.cz + fz0), Vector3i(p.cx + 95, p.gy + y1, p.cz + fz1), p.one(&"oak", 1))


## A lattice window in wall `side` (0 front, 1 west, 2 east, 3 back), centred at `at` along it, sill y0 to head y1.
func _tavern_window(p: Pen, side: int, at: int, y0: int, y1: int, upper := false) -> void:
	var fz0 := 74 if upper else 68
	var fz1 := 77 if upper else 71
	var a0 := at - 7
	var a1 := at + 7
	match side:
		0:
			p.clear(a0, y0, fz0, a1, y1, fz1)
			p.fill(p.one(&"pane", 0), a0, y0, fz0 + 1, a1, y1, fz0 + 2)
			p.box(&"oak", a0 - 1, y0 - 1, fz0, a1 + 1, y0 - 1, fz1 + 1)
			p.box(&"oak", a0 - 1, y1 + 1, fz0, a1 + 1, y1 + 1, fz1)
			p.box(&"oak", at, y0, fz0 + 1, at, y1, fz0 + 2)
			p.box(&"oak", a0, (y0 + y1) / 2, fz0 + 1, a1, (y0 + y1) / 2, fz0 + 2)
		3:
			p.clear(a0, y0, -72, a1, y1, -69)
			p.fill(p.one(&"pane", 1), a0, y0, -71, a1, y1, -70)
			p.box(&"oak", a0 - 1, y0 - 1, -73, a1 + 1, y0 - 1, -69)
			p.box(&"oak", at, y0, -71, at, y1, -70)
		_:
			var x0 := -96 if side == 1 else 92
			p.clear(x0, y0, a0, x0 + 3, y1, a1)
			p.fill(p.one(&"pane", 0), x0 + 1, y0, a0, x0 + 2, y1, a1)
			p.box(&"oak", x0 - (1 if side == 1 else 0), y0 - 1, a0 - 1, x0 + 3 + (1 if side == 2 else 0), y0 - 1, a1 + 1)
			p.box(&"oak", x0 + 1, y0, at, x0 + 2, y1, at)
			p.box(&"oak", x0 + 1, (y0 + y1) / 2, a0, x0 + 2, (y0 + y1) / 2, a1)


## An iron lantern hung on a chain from the joists over (x, z).
func _tavern_lantern(p: Pen, x: int, z: int) -> void:
	p.fill(p.one(&"iron", 0), x, 42, z, x, 51, z)
	p.fill(p.one(&"iron", 1), x - 2, 41, z - 2, x + 2, 41, z + 2)
	p.fill(p.one(&"lamp", 0), x - 1, 36, z - 1, x + 1, 40, z + 1)
	p.fill(p.one(&"iron", 0), x - 2, 35, z - 2, x + 2, 35, z + 2)


# ------------------------------------------------------------------ town life (round three)

## A washing line between two forked props: shirts, a sheet, breeches and a shift pegged out, a basket below.
func _washing_line(sd: int) -> Dictionary:
	var p := Pen.new(pal, 112, 48, 24, sd)
	for px: int in [-50, 49]:
		p.box(&"oak", px, 0, 0, px + 1, 30, 1)
		p.fill(p.one(&"oak", 1), px - 2, 31, 0, px + 3, 31, 1)
		p.fill(p.one(&"oak", 1), px - 2, 32, 0, px - 2, 33, 1)
		p.fill(p.one(&"oak", 1), px + 3, 32, 0, px + 3, 33, 1)
	var rope := p.one(&"rope", 0)
	var sag := func(x: int) -> int:
		var u := float(x) / 50.0
		return 31 - int(round(4.0 * (1.0 - u * u)))
	for x in range(-49, 49):
		p.fill(rope, x, sag.call(x), 0, x, sag.call(x), 0)
	# [x0, width, drop, group, shade, shape]: 0 sheet, 1 shirt (sleeves), 2 breeches (two legs)
	var things: Array = [[-44, 14, 16, &"canvas", 0, 0], [-27, 9, 10, &"paint", 1, 1], [-15, 7, 11, &"trous", 0, 2],
		[-5, 9, 10, &"tunic", sd % 3, 1], [7, 16, 18, &"canvas", 2, 0], [26, 8, 13, &"canvas", 1, 1], [37, 7, 11, &"paint", 0, 2]]
	for t: Array in things:
		var x0 := int(t[0])
		var w := int(t[1])
		var dr := int(t[2])
		var c := p.one(t[3], int(t[4]))
		for x in range(x0, x0 + w):
			var top: int = int(sag.call(x)) - 1
			match int(t[5]):
				0:
					p.fill(c, x, top - dr + ((x * 7 + sd) % 2), 0, x, top, 0)
				1:
					var sleeve := x < x0 + 2 or x >= x0 + w - 2
					p.fill(c, x, top - (4 if sleeve else dr), 0, x, top, 0)
				_:
					var gap := x == x0 + w / 2
					p.fill(c, x, top - (3 if gap else dr), 0, x, top, 0)
			if x == x0 or x == x0 + w - 1:
				p.fill(p.one(&"plank", 0), x, top + 1, 0, x, top + 2, 0)
	p.drum(&"hay", 20, 8, 0, 5, 5.0, 3.6)
	p.fill(p.one(&"canvas", 0), 17, 4, 6, 23, 6, 10)
	return _finish(p)


## A hay wain: a four-wheeled farm cart heaped with hay, shafts down, a fork stuck in the load.
func _hay_wagon(sd: int) -> Dictionary:
	var p := Pen.new(pal, 112, 64, 64, sd)
	var wx := -30
	p.slab(&"plank", wx, 12, -14, wx + 52, 13, 14, 1)
	for z: int in [-14, 14]:
		for x in range(wx, wx + 53, 6):
			p.box(&"oak", x, 14, z, x, 24, z)
		p.box(&"oak", wx, 24, z, wx + 52, 25, z)
	for wxo: int in [wx + 9, wx + 43]:
		_wheel(p, wxo, 9, -16, 9)
		_wheel(p, wxo, 9, 16, 9)
		p.box(&"oak", wxo, 9, -15, wxo, 9, 15)
	for k in 7:
		var r := 14.0 - float(k) * 1.6
		var y := 14 + k * 4
		for x in range(wx + 2 + k * 2, wx + 51 - k * 2):
			var zr := int(r + p.r(x + k * 61) * 2.0)
			p.fill(p.one(&"hay", (x / 3 + k) % 4), x, y, -mini(zr, 13), x, y + 3, mini(zr, 13))
	p.pole(&"oak", Vector3(wx + 46, 11.2, -6), Vector3(wx + 77, 0.9, -5), 1.3, 0.9)
	p.pole(&"oak", Vector3(wx + 46, 11.2, 6), Vector3(wx + 77, 0.9, 5), 1.3, 0.9)
	# The fork, left standing in the load: tines down in the hay, only the shaft and its grip to be seen.
	p.beam(&"oak", Vector3(wx + 20, 38, 2), Vector3(wx + 16, 54, 3), 2)
	return _finish(p)


## The smith's stock outside his yard: a grindstone in its frame, a rack of iron bars, a board of horseshoes on a
## post, a brazier of glowing coals and a water butt.
func _smith_stock(sd: int) -> Dictionary:
	var p := Pen.new(pal, 96, 64, 64, sd)
	# Grindstone: a stone wheel on an axle between two posts, a treadle and a drip trough.
	for zz: int in [-22, -12]:
		p.box(&"oak", -30, 0, zz, -28, 16, zz + 1)
	for dy in range(-7, 8):
		for dx in range(-7, 8):
			if dx * dx + dy * dy <= 49:
				p.fill(p.one(&"stone", (dx + dy) & 1), -29 + dx, 15 + dy, -20, -29 + dx, 15 + dy, -14)
	p.box(&"iron", -29, 15, -23, -29, 15, -11)
	p.slab(&"plank", -36, 0, -21, -22, 4, -13, 2)
	p.box(&"lead", -35, 3, -20, -23, 4, -14)
	# Bar rack.
	for px: int in [-6, 12]:
		p.box(&"oak", px, 0, -24, px + 1, 26, -23)
	p.box(&"oak", -6, 12, -24, 13, 13, -23)
	p.box(&"oak", -6, 24, -24, 13, 25, -23)
	for k in 8:
		p.fill(p.one(&"iron", k), -4 + k * 2, 1, -22, -4 + k * 2, 30, -22)
	# Horseshoe board.
	p.box(&"oak", 26, 0, -24, 27, 34, -23)
	p.slab(&"plank", 20, 18, -22, 34, 32, -22, 5)
	for jy: int in [22, 27]:                              # three boards, held by battens behind
		p.fill(p.one(&"oak", 0), 20, jy, -22, 34, jy, -22)
	for bx: int in [21, 32]:
		p.box(&"oak", bx, 17, -23, bx + 1, 33, -23)
	for k2 in 6:
		var hx := 22 + (k2 % 3) * 4
		var hy := 20 + (k2 / 3) * 6
		p.fill(p.one(&"iron", 0), hx, hy, -21, hx + 2, hy, -21)
		p.fill(p.one(&"iron", 0), hx, hy + 1, -21, hx, hy + 3, -21)
		p.fill(p.one(&"iron", 0), hx + 2, hy + 1, -21, hx + 2, hy + 3, -21)
	# Brazier: an iron bowl on three legs, coals glowing in it.
	for lg: Array in [[-1, -1], [1, -1], [0, 1]]:
		p.box(&"iron", 2 + int(lg[0]) * 4, 0, 12 + int(lg[1]) * 4, 2 + int(lg[0]) * 4, 9, 12 + int(lg[1]) * 4)
	p.drum(&"iron", 2, 12, 10, 13, 6.0, 4.8)
	p.drum(&"iron", 2, 12, 10, 10, 5.0)
	p.drum(&"ember", 2, 12, 11, 12, 4.6)
	p.flame(2.5, 13.0, 12.5, 1.15)
	p.fill(p.one(&"dark", 0), -1, 13, 10, 0, 13, 12)
	p.fill(p.one(&"dark", 0), 3, 13, 13, 4, 13, 14)
	p.light(p.cx + 2, 16 + p.gy, p.cz + 12, Color(1.0, 0.5, 0.2), 1.4, 5.0)
	_barrel(p, 30, 14)
	_barrel(p, 38, 4)
	return _finish(p)


## A stone water trough by the hitching rail, a bucket beside it.
## A hen house on legs with a ramp, a run fenced with wattle, five hens.
func _chicken_coop(sd: int) -> Dictionary:
	var p := Pen.new(pal, 96, 48, 80, sd)
	for lg: Array in [[-20, -16], [4, -16], [-20, -2], [4, -2]]:
		p.box(&"oak", int(lg[0]), 0, int(lg[1]), int(lg[0]) + 1, 8, int(lg[1]) + 1)
	# Walls of boards on end, no two alike, gables up to the ridge, a slatted window, nests in a box at the side.
	var old := -1
	for side in 4:
		var along := side < 2
		var at := 0
		var to := 27 if along else 16
		while at <= to:
			var key := side * 40 + at
			var e := mini(at + 2 + int(p.r(200 + key) * 2.0), to)
			var q := int(p.r(300 + key) * 7.0) % 3
			if q == old:
				q = (q + 1) % 3
			old = q
			for w in range(at, e + 1):
				if along:
					var z0 := -17 if side == 0 else -1
					p.fill(p.one(&"plank", q), -21 + w, 9, z0, -21 + w, 24, z0)
				else:
					var x0 := -21 if side == 2 else 6
					p.fill(p.one(&"plank", q), x0, 9, -17 + w, x0, 24 + mini(w, 16 - w) / 2, -17 + w)
			at = e + 1
	p.slab(&"plank", -20, 9, -16, 5, 9, -2, 1)
	p.slab(&"hay", -20, 10, -16, 5, 10, -2, 1)
	for cx2: int in [-21, 6]:
		for cz2: int in [-17, -1]:
			p.box(&"oak", cx2, 9, cz2, cx2, 24, cz2)
	var turn := sd % 2                                                    # by the seed: on which side the nests are, where the door
	var nx := 7 if turn == 0 else -26
	p.slab(&"plank", nx, 11, -14, nx + 4, 17, -4, 2)
	p.fill(p.one(&"oak", 1), nx - (1 - turn), 18, -15, nx + 4 + turn, 18, -3)
	for z in range(-20, 3):                                               # two slopes from the ridge, laid from the eaves up
		var y := 24 + mini(z + 20, 2 - z) / 2
		p.slab(&"thatch", -24, y, z, 9, y + 1, z, 1)
	p.fill(p.one(&"oak", 0), -25, 31, -9, 10, 31, -9)
	p.clear(-6, 10, -1, -2, 17, -1)                                       # the door, its slide drawn up on a cord
	p.fill(p.one(&"oak", 2), -7, 9, 0, -1, 9, 0)
	p.fill(p.one(&"oak", 2), -7, 10, 0, -7, 23, 0)
	p.fill(p.one(&"oak", 2), -1, 10, 0, -1, 23, 0)
	p.fill(p.one(&"plank", 2), -6, 18, 0, -2, 22, 0)
	p.clear(-17, 14, -1, -10, 20, -1)
	for x3 in range(-17, -9, 2):
		p.fill(p.one(&"oak", x3), x3, 14, -1, x3, 20, -1)
	for st in 4:                                                          # laths on the ladder, a pan, corn
		p.fill(p.one(&"oak", st), -5, 7 - st * 2, 2 + st * 3, -2, 7 - st * 2, 2 + st * 3)
	p.drum(&"stone", 14, 4, 0, 1, 3.4)
	p.drum(&"kitwater", 14, 4, 1, 1, 2.3)
	for k2 in 9:
		p.fill(p.one(&"hay", k2), -2 + int(p.r(k2 + 20) * 24.0), 0, 8 + int(p.r(k2 + 30) * 16.0), -2 + int(p.r(k2 + 20) * 24.0), 0, 8 + int(p.r(k2 + 30) * 16.0))
	p.beam(&"plank", Vector3(-4, 9, 0), Vector3(-4, 0, 12), 2)
	# Wattle run.
	for x in range(-36, 37, 8):
		for z2: int in [-30, 30]:
			p.box(&"oak", x, 0, z2, x, 10, z2)
	for z3 in range(-30, 31, 8):
		for x2: int in [-36, 36]:
			p.box(&"oak", x2, 0, z3, x2, 10, z3)
	for y2: int in [3, 7]:
		p.fill(p.one(&"plank", y2), -36, y2, -30, 36, y2, -30)
		p.fill(p.one(&"plank", y2), -36, y2, 30, 36, y2, 30)
		p.fill(p.one(&"plank", y2 + 1), -36, y2, -30, -36, y2, 30)
		p.fill(p.one(&"plank", y2 + 1), 36, y2, -30, 36, y2, 10)
	for k in 5:
		var hx := -24 + k * 11 + int(p.r(k) * 4.0)
		var hz := 8 + int(p.r(k + 9) * 16.0)
		var c := p.one(&"canvas", k) if (k % 3) != 1 else p.one(&"hair", 0)
		for leg in 2:                                                     # (they hung a finger over the ground)
			p.fill(p.one(&"hay", 3), hx + 1 + leg, 0, hz + leg * 2, hx + 1 + leg, 0, hz + leg * 2)
		p.fill(c, hx, 1, hz, hx + 3, 3, hz + 2)
		p.fill(c, hx + 3, 3, hz, hx + 4, 5, hz + 1)
		p.fill(p.one(&"paint", 0), hx + 4, 6, hz, hx + 4, 6, hz + 1)
		p.fill(p.one(&"hay", 3), hx + 5, 4, hz, hx + 5, 4, hz)
	return _finish(p)
