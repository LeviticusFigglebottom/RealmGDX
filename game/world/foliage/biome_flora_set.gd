extends RefCounted
## The biome flora variants of the region's pages (data/themes/fantasy/lands/biome_flora.json, docs/cloud/l/FLORA.md),
## grown with BiomeFloraForms and meshed like VoxelFloraBank's own: trees at 1/8 m plus a 1/4 m far mesh, small
## things at 1/16 m. Only the variants the region's biomes name are built, once, when the first page needs them.
##
## Building is shared: every thread that asks (page tasks, quad tasks, the helpers `start` dispatches) takes the next
## unbuilt variant until none is left, then waits for the ones still growing. No thread ever waits on work that no
## thread is doing, so it cannot deadlock the worker pool. After `ensure()` the tables are read-only.
##
## Each variant grows in its own volume with the overworld palette plus only the groups it names, so the palette
## budget (255 ids) holds per variant whatever the whole set adds up to.

const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const Forms := preload("res://world/foliage/biome_flora_forms.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const Fine := preload("res://world/nature/fine_flora.gd")
const NEAR_SUFFIX := "@near"         # every leaf: drawn near a lens, and the one that casts shadows (fine flora only)
const REL := "themes/fantasy/lands/biome_flora.json"
const FAR_SUFFIX := "@far"
const GLOW_SUFFIX := "@glow"         # the glowing voxels' mesh arrays of a variant that has any
const SHADOW_SUFFIX := "@shadow"     # the variant's mesh without its glow surface (shadow sets)
const TREE_VOL := Vector3i(128, 176, 128)
const SMALL_VOL := Vector3i(48, 40, 48)
const GY := 2

var data := {}
var variants := {}                   # id -> spec (from the data)
var arrays := {}                     # id (and id@far) -> mesh arrays
var meshes := {}                     # id (and id@far) -> ArrayMesh
var boxes := {}                      # solid id -> collision boxes (VoxelFloraBank.boxes_of)
var spans := {}                      # solid id, no tree -> boxes over all that is drawn of it (VoxelFloraBank.spans_for)
var voxels := {}                     # 1/16 m understory id -> PackedInt32Array [dx, dy, dz, id, ...]
var info := {}                       # id -> {ms, ids, tris, floating_vox, floating_cells}
var build_ms := 0

var _mutex := Mutex.new()
var _todo: Array = []                # ids not yet taken
var _busy := 0                       # ids taken and not yet stored
var _mat: Material = null
var _glow_mat: Material = null
var _helpers := -1
var _t0 := 0


static var _reading := Mutex.new()      # each of the helpers of a load makes a set: the first reads the table, the others wait for it


## `data` and `variants` are everybody's: read, never changed.
func _init() -> void:
	_reading.lock()
	var raw: Variant = DataRoot.shared_json(REL)
	_reading.unlock()
	if raw is Dictionary:
		data = raw
		variants = data.get("variants", {})


## Nothing more is grown: the helpers stop after the variant in hand and the pool's group is given back. The owner calls
## it on the main thread when its world goes (RegionPager._exit_tree). It cannot be done as the set is freed: the helpers'
## lambda holds the set, so the last of them frees it from inside the pool, whose own lock is held then, and a wait
## there never ends (a world let go while its flora still grew hung the game at quit).
func let_go() -> void:
	_mutex.lock()
	_todo.clear()
	var grp := _helpers
	_helpers = -1
	_mutex.unlock()
	if grp >= 0:
		WorkerThreadPool.wait_for_group_task_completion(grp)


static func is_tree_spec(spec: Dictionary) -> bool:
	return bool(spec.get("tree", false))


func has_variant(v: String) -> bool:
	return variants.has(v)


func is_tree(v: String) -> bool:
	return variants.has(v) and is_tree_spec(variants[v])


func is_solid(v: String) -> bool:
	return variants.has(v) and bool((variants[v] as Dictionary).get("solid", false))


## Queues `names` (those not queued or built) and, from any thread, starts `helpers` pool tasks that build them.
func start(names: Array, mat: Material, helpers := 0, glow_mat: Material = null) -> void:
	_mutex.lock()
	if _t0 == 0:
		_t0 = Time.get_ticks_msec()
	_mat = mat if mat != null else _mat
	_glow_mat = glow_mat if glow_mat != null else _glow_mat
	for v: Variant in names:
		var vs := String(v)
		if variants.has(vs) and not arrays.has(vs) and not _todo.has(vs):
			_todo.append(vs)
	_todo.sort()
	var n := mini(helpers, _todo.size())
	_mutex.unlock()
	if n > 0 and _helpers < 0:
		_helpers = WorkerThreadPool.add_group_task(func(_i: int) -> void: _work(), n, -1, false, "biome flora variants")


## Builds until nothing is left to take, then waits for the variants other threads are growing.
func ensure() -> void:
	_work()
	while true:
		_mutex.lock()
		var left := _busy + _todo.size()
		_mutex.unlock()
		if left == 0:
			break
		OS.delay_msec(2)
	_mutex.lock()
	if _helpers >= 0 and WorkerThreadPool.is_group_task_completed(_helpers):
		WorkerThreadPool.wait_for_group_task_completion(_helpers)
		_helpers = -1
	build_ms = Time.get_ticks_msec() - _t0
	_mutex.unlock()


func _work() -> void:
	while true:
		_mutex.lock()
		if _todo.is_empty():
			_mutex.unlock()
			return
		var v: String = _todo.pop_front()
		_busy += 1
		var mat := _mat
		var gmat := _glow_mat
		_mutex.unlock()
		if Fine.on() and Fine.knows(String((variants[v] as Dictionary).get("form", ""))):
			_store_fine(v, mat, gmat)
			continue
		var res := build_variant(v)
		var m: ArrayMesh = Kit.to_mesh(res["arrays"], mat)
		var sm: ArrayMesh = null
		if res.has("glow"):
			# Glowing voxels (embers, charm beads) as a second surface with the glow material: one more draw call for
			# a block's MultiMesh of this species. The shadow set draws the plain surface only.
			sm = m
			m = Kit.to_mesh(res["arrays"], mat)
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, res["glow"])
			m.surface_set_material(m.get_surface_count() - 1, gmat)
			m.surface_set_name(m.get_surface_count() - 1, "glow")
		var fm: ArrayMesh = Kit.to_mesh(res["far"], mat) if res.has("far") else null
		var bx: Array = Bank.for_shots(v, Bank.boxes_of(res["arrays"], 5) if is_tree(v) or not Fine.on() else Fine.sides(res["arrays"])) if is_solid(v) and not (res["arrays"] as Array).is_empty() else []
		_mutex.lock()
		arrays[v] = res["arrays"]
		meshes[v] = m
		if is_instance_valid(sm):
			meshes[v + SHADOW_SUFFIX] = sm
			arrays[v + GLOW_SUFFIX] = res["glow"]
		if is_instance_valid(fm):
			arrays[v + FAR_SUFFIX] = res["far"]
			meshes[v + FAR_SUFFIX] = fm
		if is_solid(v):
			boxes[v] = bx
			if not is_tree(v):
				spans[v] = Bank.boxes_of(res["arrays"], 5)
		if res.has("voxels"):
			voxels[v] = res["voxels"]
		info[v] = res["info"]
		_busy -= 1
		_mutex.unlock()


## A variant as fine shaped meshes (world/nature/fine_flora.gd): near, middle and, for trees, far.
func _store_fine(v: String, mat: Material, gmat: Material) -> void:
	var t0 := Time.get_ticks_usec()
	var lv := fine_levels(v)
	var ms: Array = []
	for lev: Dictionary in lv:
		var m: ArrayMesh = Kit.to_mesh(lev["arrays"], mat)
		if lev.has("glow"):
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lev["glow"])
			m.surface_set_material(m.get_surface_count() - 1, gmat)
			m.surface_set_name(m.get_surface_count() - 1, "glow")
		ms.append(m)
	var bx: Array = []
	var room: Array = []
	if is_solid(v) and is_tree(v) and String((variants[v] as Dictionary)["form"]) != "ice":       # a tower of ice has no trunk: every column of it stands in the way
		bx = Bank.for_shots(v, Fine.boxes(lv[1]["arrays"]), lv[1].get("stout", []))
	elif is_solid(v):
		bx = Bank.for_shots(v, Fine.solids(lv[0]["arrays"], String((variants[v] as Dictionary)["form"])))
		room = Bank.boxes_of(lv[1]["arrays"], 5)
	_mutex.lock()
	arrays[v] = lv[1]["arrays"]
	meshes[v] = ms[1]
	arrays[v + NEAR_SUFFIX] = lv[0]["arrays"]
	meshes[v + NEAR_SUFFIX] = ms[0]
	if (lv[1] as Dictionary).has("glow"):
		arrays[v + GLOW_SUFFIX] = lv[1]["glow"]
	if lv.size() > 2:
		arrays[v + FAR_SUFFIX] = lv[2]["arrays"]
		meshes[v + FAR_SUFFIX] = ms[2]
	if is_solid(v):
		boxes[v] = bx
		if not is_tree(v):
			spans[v] = room
	info[v] = {"ids": 0, "missing": [], "tris": int(float((lv[1]["arrays"][Mesh.ARRAY_INDEX] as PackedInt32Array).size()) / 3.0), "ms": (Time.get_ticks_usec() - t0) / 1000.0}
	_busy -= 1
	_mutex.unlock()


## The levels of a variant's fine meshes: [near, mid] and, for a tree, far; [] for a form FineFlora does not shape.
## `v` may also be one of Belorgard's shared variants (VoxelFloraBank.SPECS).
func fine_levels(v: String) -> Array:
	var spec: Dictionary = variants.get(v, {})
	if spec.is_empty():
		spec = Bank.fine_spec(v)
	if not Fine.knows(String(spec.get("form", ""))):
		return []
	var pal := palette_for(spec)
	var groups := {}
	var glows := {}
	for role: String in (spec.get("groups", {}) as Dictionary):
		var gname := StringName(String(spec["groups"][role]))
		if not pal.groups.has(gname):
			continue
		var cs: Array = []
		for id: int in pal.groups[gname]:
			cs.append(pal._entries[id][0])
			if bool(pal._entries[id][2]):
				glows[role] = true
		groups[role] = cs
	if not groups.has("moss"):
		var mc: Array = []
		for id2: int in pal.groups[&"moss"]:
			mc.append(pal._entries[id2][0])
		groups["moss"] = mc
	var p: Dictionary = (spec.get("p", {}) as Dictionary).duplicate()
	p.merge(spec.get("fine", {}), true)
	p["turns"] = (data.get("turns", {}) as Dictionary).has(v)      # whose leaves turn with the year
	var out: Array = []
	for lev in (3 if is_tree_spec(spec) else 2):
		out.append(Fine.build(String(spec["form"]), int(spec.get("seed", 1)), p, groups, glows, lev))
	if out.size() > 2:
		_deepen(out[2]["arrays"])
	return out


## The far ground lies a metre and a half and more under the country it stands for (RegionPager.FAR_SINK): a far tree's trunk goes
## on down into it, or a wood on a far hillside hangs in the air.
const FAR_ROOT_M := 3.0

static func _deepen(arr: Array) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var foot := INF
	for q: Vector3 in v:
		foot = minf(foot, q.y)
	for i in v.size():
		if v[i].y < foot + 0.05:
			v[i].y -= FAR_ROOT_M
	arr[Mesh.ARRAY_VERTEX] = v


## The palette of one variant: the overworld's plus the groups it names (shared or from the data's `palette`).
func palette_for(spec: Dictionary) -> VoxelPalette:
	var pal := VoxelPalette.new()
	var extra: Dictionary = data.get("palette", {})
	for role: String in (spec.get("groups", {}) as Dictionary):
		var gname := String(spec["groups"][role])
		if pal.groups.has(StringName(gname)) or not extra.has(gname):
			continue
		var e: Dictionary = extra[gname]
		var surf := int(VoxelPalette.Surface.get(String(e.get("surface", "MATTE")), 0))
		pal.register_group(StringName(gname), e["hex"], float(e.get("sway", 0.0)), bool(e.get("glow", false)), surf)
	return pal


## Grows variant `v` and meshes it: {arrays, far (trees), voxels (1/16 m understory), info}. With `keep` the final
## volume data, size, down and palette entries come back too (the gates recheck them).
func build_variant(v: String, keep := false) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var spec: Dictionary = variants[v]
	var tree := is_tree_spec(spec)
	var size := TREE_VOL if tree else SMALL_VOL
	if spec.has("vol"):
		var vv: Array = spec["vol"]
		size = Vector3i(int(vv[0]), int(vv[1]), int(vv[2]))
	var down := int(spec.get("down", 2 if tree else 1))
	var pal := palette_for(spec)
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	var f := Forms.new()
	f.vol = vol
	f.size = size
	f.c = size.x / 2
	f.gy = GY
	f.sd = int(spec.get("seed", 1))
	f.p = spec.get("p", {})
	var missing: Array = []
	for role: String in (spec.get("groups", {}) as Dictionary):
		var gname := StringName(String(spec["groups"][role]))
		if pal.groups.has(gname):
			f.g[role] = PackedInt32Array(pal.groups[gname])
		else:
			missing.append(String(gname))
	f.build(String(spec.get("form", "")))
	var d := vol.get_data()
	var entries: Array = pal._entries
	var sway := PackedByteArray()
	sway.resize(256)
	for id in range(1, entries.size()):
		sway[id] = 1 if float(entries[id][1]) > 0.0 else 0
	# Trees keep Flora's head clearance: nothing that sways below it (a body walks under every bough).
	if tree and bool(spec.get("clear", true)):
		var sxz := size.x * size.z
		for i in range(0, mini(GY + 1 + int(Forms.CLEAR), size.y) * sxz):
			if d[i] != 0 and sway[d[i]] != 0:
				d[i] = 0
	var info_d := {"ids": entries.size() - 1, "missing": missing}
	if down == 1:
		vol.set_data(d)
		Bank.new()._drop_specks(vol, size, GY + 1)
		d = vol.get_data()
	info_d["floating_vox"] = grounded(d, size, GY + 1)
	var near_cells := 0
	if down > 1:
		for _pass in 3:
			var nc := ground_cells(d, size, entries, down, GY + 1)
			near_cells += nc
			if nc == 0:
				break
			grounded(d, size, GY + 1)
	info_d["floating_cells"] = near_cells
	var pivot := Vector3(float(size.x / 2) + 0.5, float(GY + 1), float(size.z / 2) + 0.5)
	var out := {}
	var glow := PackedByteArray()
	glow.resize(256)
	var any_glow := false
	for id2 in range(1, entries.size()):
		if bool(entries[id2][2]):
			glow[id2] = 1
	for i2 in d.size():
		if d[i2] != 0 and glow[d[i2]] != 0:
			any_glow = true
			break
	var dm := d
	if any_glow:
		# Plain and glowing voxels meshed apart (the glow material needs its own surface).
		dm = d.duplicate()
		var dg := d.duplicate()
		for i3 in d.size():
			if d[i3] != 0:
				if glow[d[i3]] != 0:
					dm[i3] = 0
				else:
					dg[i3] = 0
		var garr: Array = Kit.greedy(dg, size, entries, down, pivot, false)
		if not garr.is_empty():
			out["glow"] = garr
	var arr: Array = Kit.greedy(dm, size, entries, down, pivot, false)
	if not tree and not arr.is_empty():
		Bank._strip_bottoms(arr, 0.01 if bool(spec.get("solid", false)) else INF)
	out["arrays"] = arr
	if tree:
		var fd := d.duplicate()
		ground_cells(fd, size, entries, 4, GY + 1)
		out["far"] = Kit.greedy(fd, size, entries, 4, pivot, false)
	if down == 1:
		var list := PackedInt32Array()
		var sxz2 := size.x * size.z
		for y in range(GY + 1, size.y):
			for z in size.z:
				var row := size.x * z + sxz2 * y
				for x in size.x:
					var id := d[row + x]
					if id != 0:
						list.append(x - size.x / 2)
						list.append(y - (GY + 1))
						list.append(z - size.z / 2)
						list.append(id)
		out["voxels"] = list
	info_d["tris"] = 0 if arr.is_empty() else (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	info_d["ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	out["info"] = info_d
	if keep:
		out["data"] = d
		out["size"] = size
		out["down"] = down
		out["entries"] = entries
	return out


## Empties every solid voxel of `d` that no 26-connected path joins to the ground (a voxel at or below `ground_y`).
## Returns how many it emptied.
static func grounded(d: PackedByteArray, size: Vector3i, ground_y: int) -> int:
	var seen := PackedByteArray()
	seen.resize(d.size())
	_reach(d, seen, size, ground_y)
	var removed := 0
	for i in d.size():
		if d[i] != 0 and seen[i] == 0:
			d[i] = 0
			removed += 1
	return removed


## Flood from the ground through solid cells; marks `seen`. Returns the count reached.
static func _reach(d: PackedByteArray, seen: PackedByteArray, size: Vector3i, ground_y: int) -> int:
	var sx := size.x
	var sz := size.z
	var sxz := sx * sz
	var q := PackedInt32Array()
	for i in range(0, mini(ground_y + 1, size.y) * sxz):
		if d[i] != 0:
			seen[i] = 1
			q.append(i)
	var head := 0
	while head < q.size():
		var i := q[head]
		head += 1
		var y := i / sxz
		var z := (i / sx) % sz
		var x := i % sx
		for dy in range(-1, 2):
			var yy := y + dy
			if yy < 0 or yy >= size.y:
				continue
			for dz in range(-1, 2):
				var zz := z + dz
				if zz < 0 or zz >= sz:
					continue
				var row := yy * sxz + zz * sx
				for dx in range(-1, 2):
					var xx := x + dx
					if xx < 0 or xx >= sx:
						continue
					var j := row + xx
					if d[j] != 0 and seen[j] == 0:
						seen[j] = 1
						q.append(j)
	return q.size()


## The mesh grid of `d` at `down` voxels a cell, with Kit.greedy's own rule (a cell is solid with a quarter of its
## voxels solid, or half of them swaying or solid).
static func cells_of(d: PackedByteArray, size: Vector3i, entries: Array, down: int) -> PackedByteArray:
	var gx := size.x / down
	var gyn := size.y / down
	var gz := size.z / down
	var sway := PackedByteArray()
	sway.resize(256)
	for id in range(1, entries.size()):
		sway[id] = 1 if float(entries[id][1]) > 0.0 else 0
	var need := maxi(1, (down * down * down) / 2)
	var need_solid := maxi(1, (down * down * down) / 4)
	var sxz := size.x * size.z
	var g := PackedByteArray()
	g.resize(gx * gyn * gz)
	for y in gyn:
		for z in gz:
			for x in gx:
				var cs := 0
				var cw := 0
				for dy in down:
					var by := (y * down + dy) * sxz
					for dz in down:
						var bz := by + (z * down + dz) * size.x + x * down
						for dx in down:
							var id := d[bz + dx]
							if id != 0:
								if sway[id] != 0:
									cs += 1
								else:
									cw += 1
				if cw >= need_solid or cs + cw >= need:
					g[x + gx * (z + gz * y)] = 1
	return g


## Empties the voxels of every mesh cell (at `down`) that is not joined to the ground through other cells. Returns
## how many cells it emptied.
static func ground_cells(d: PackedByteArray, size: Vector3i, entries: Array, down: int, ground_y: int) -> int:
	var g := cells_of(d, size, entries, down)
	var cs := Vector3i(size.x / down, size.y / down, size.z / down)
	var seen := PackedByteArray()
	seen.resize(g.size())
	_reach(g, seen, cs, ground_y / down)
	var n := 0
	var sxz := size.x * size.z
	for ci in g.size():
		if g[ci] == 0 or seen[ci] != 0:
			continue
		n += 1
		var y := ci / (cs.x * cs.z)
		var z := (ci / cs.x) % cs.z
		var x := ci % cs.x
		for dy in down:
			for dz in down:
				var row := (y * down + dy) * sxz + (z * down + dz) * size.x + x * down
				for dx in down:
					d[row + dx] = 0
	return n


## Floating pieces left in `d` (voxels) and in its mesh grid at `down` (cells): both 0 for a well-made variant.
static func floating(d: PackedByteArray, size: Vector3i, entries: Array, down: int) -> Vector2i:
	var seen := PackedByteArray()
	seen.resize(d.size())
	_reach(d, seen, size, GY + 1)
	var fv := 0
	for i in d.size():
		if d[i] != 0 and seen[i] == 0:
			fv += 1
	var fc := 0
	if down > 1:
		var g := cells_of(d, size, entries, down)
		var cs := Vector3i(size.x / down, size.y / down, size.z / down)
		var seen2 := PackedByteArray()
		seen2.resize(g.size())
		_reach(g, seen2, cs, (GY + 1) / down)
		for ci in g.size():
			if g[ci] != 0 and seen2[ci] == 0:
				fc += 1
	return Vector2i(fv, fc)
