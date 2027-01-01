class_name ValleySiteDraw
extends Node
## Who draws a valley building while it is a live MatterSim site (ws6b). The valley's town is one merged craft chunk
## per 64 m cell (VoxelOverworld._build_dressing). When a building wakes as a ValleyMatterSite, its MatterView draws
## the simulated building; the town chunk must stop drawing the static one (or a burnt wall shows the old wall through
## it), and draw it again when the site goes. Exactly one drawable owns the building at any time.
##
## Two ways, picked per call:
##   1. ws5b's CraftCellPatch (the town chunk, which VoxelOverworld keeps a `dress` index for): hide_site(ow, id, true,
##      true) leaves the building's triangles out of the chunk and the glow mesh (an index-buffer region made degenerate
##      in place; no re-merge, a short main-thread swap) with its collision kept (MatterSim draws it, the town still
##      collides), and restore_site(ow, id) writes the original indices back.
##   2. A building outside a kept chunk (or a stand-in overworld with no `dress`): a cut of the drawn chunk. The
##      triangles of the chunk (and of the valley-wide glow mesh) whose centre lies inside the building's box are left
##      out of a copy of the mesh, built on a worker thread; the original mesh is kept and put back on restore. The
##      chunk's arrays are read back once per chunk on the main thread (a one-off cost when the first site of that
##      chunk wakes).
## Bound to a ValleySpellCaster: site_added hides, site_removed restores. `poll()` runs each frame (_process).

const MARGIN_M := 0.15

var ow: Node = null                 # VoxelOverworld (or anything with _cell_key(x, z) and Craft_%02d mesh children)
var owner_of := {}                  # site id -> "matter" | "town"
var backend := {}                   # site id -> "craft_cell_patch" | "mesh_cut" | "none"
var log: Array[Dictionary] = []     # {site, op, backend, ms}
var _patches: Array[CraftCellPatch] = []   # in-flight hides and restores (ws5b)
var _cuts := {}                     # site id -> {box (Transform3D world->box unit space), cell, state}
var _orig := {}                     # MeshInstance3D instance id -> {mi, mesh, arrays: [surfaces]} (the town as built)
var _jobs: Array = []               # {task, mi, out, sites}


func bind(p_ow: Node, caster: ValleySpellCaster) -> ValleySiteDraw:
	ow = p_ow
	if caster != null:
		caster.site_added.connect(on_site_added)
		caster.site_removed.connect(on_site_removed)
		for s in caster.sites:
			on_site_added(s)
	return self


func _process(_dt: float) -> void:
	poll()


## The world is left: the cuts in hand are waited for (their workers read this node's lists), and drawn no more.
func _exit_tree() -> void:
	for p in _patches:
		p.cancel()
	_patches.clear()
	for j: Dictionary in _jobs:
		WorkerThreadPool.wait_for_task_completion(int(j.task))
	_jobs.clear()


func on_site_added(site: ValleyMatterSite) -> void:
	set_draw_owner(site.site_id, site.xf, building_box_local(site), true)


func on_site_removed(site: ValleyMatterSite) -> void:
	set_draw_owner(site.site_id, site.xf, building_box_local(site), false)


## The building's box in the site's local frame (metres): the watched footprint, with a small margin.
static func building_box_local(site: ValleyMatterSite) -> AABB:
	var a: Vector3 = site.region.cell_to_world(Vector3(site.footprint.from))
	var b: Vector3 = site.region.cell_to_world(Vector3(site.footprint.to) + Vector3.ONE)
	var box := AABB(a.min(b), (b - a).abs())
	return box.grow(MARGIN_M)


## matter = true: the live site draws the building and the town leaves it out; false: the town draws it again.
func set_draw_owner(site_id: String, xf: Transform3D, box_local: AABB, matter: bool) -> void:
	var t0 := Time.get_ticks_usec()
	owner_of[site_id] = "matter" if matter else "town"
	var how := "none"
	if ow != null and is_instance_valid(ow):
		if ow.get(&"dress") is Dictionary and CraftCellPatch.site_index(ow, site_id) >= 0:
			how = "craft_cell_patch"
			# ws5b README "For ws6b": hide keeping the building's collision; restore_site draws the prefab again.
			_patches.append(CraftCellPatch.hide_site(ow, site_id, true, true) if matter else CraftCellPatch.restore_site(ow, site_id))
		else:
			how = "mesh_cut" if _cut(site_id, xf, box_local, matter) else "none"
	backend[site_id] = how
	log.append({site = site_id, op = "hide" if matter else "restore", backend = how, ms = (Time.get_ticks_usec() - t0) / 1000.0})


## Each frame: advances ws5b patches and swaps finished cuts in.
func poll() -> void:
	for i in range(_patches.size() - 1, -1, -1):
		if _patches[i].poll():
			_done(_patches[i])
			_patches.remove_at(i)
	for i in range(_jobs.size() - 1, -1, -1):
		var j: Dictionary = _jobs[i]
		if WorkerThreadPool.is_task_completed(int(j.task)):
			LoadTrace.wait_task(int(j.task))
			_jobs.remove_at(i)
			_apply_job(j)


## Blocks until every hide / restore in flight is drawn (loads, tests).
func finish() -> void:
	for p in _patches:
		p.finish()
		_done(p)
	_patches.clear()
	for j: Dictionary in _jobs:
		LoadTrace.wait_task(int(j.task))
		_apply_job(j)
	_jobs.clear()


## A CraftCellPatch landed: its main-thread cost goes in the log ({site, op "applied", main_max_ms, total_ms, error}).
func _done(p: CraftCellPatch) -> void:
	log.append({site = p.site_id, op = "applied", backend = "craft_cell_patch", ms = float(p.timings.get("main_max_ms", 0.0)),
		main_max_ms = float(p.timings.get("main_max_ms", 0.0)), total_ms = float(p.timings.get("total_ms", 0.0)), error = p.error})


func busy() -> bool:
	return not _patches.is_empty() or not _jobs.is_empty()


# ------------------------------------------------------------------ the mesh cut (no CraftCellPatch)

func _cut(site_id: String, xf: Transform3D, box_local: AABB, matter: bool) -> bool:
	var targets: Array[MeshInstance3D] = []
	var key := int(ow.call(&"_cell_key", xf.origin.x, xf.origin.z)) if ow.has_method(&"_cell_key") else -1
	var chunk := ow.find_child("Craft_%02d" % key, true, false) as MeshInstance3D if key >= 0 else null
	if chunk != null:
		targets.append(chunk)
	var glow := ow.find_child("CraftGlow_all", true, false) as MeshInstance3D
	if glow != null:
		targets.append(glow)
	if targets.is_empty():
		return false
	# box space: a point p (world) is inside when (inv * p) lies in [0, 1]^3
	var to_box := Transform3D(Basis.from_scale(box_local.size), box_local.position).affine_inverse() * xf.affine_inverse()
	if matter:
		_cuts[site_id] = {box = to_box}
	else:
		_cuts.erase(site_id)
	for mi in targets:
		_start_job(mi)
	return true


## Rebuilds `mi`'s mesh from the town as built, minus every live site's box, on a worker thread.
func _start_job(mi: MeshInstance3D) -> void:
	var iid := mi.get_instance_id()
	if not _orig.has(iid):
		var m := mi.mesh as ArrayMesh
		if m == null:
			return
		var surfs: Array = []
		for k in m.get_surface_count():
			surfs.append({arrays = m.surface_get_arrays(k), name = m.surface_get_name(k), mat = m.surface_get_material(k)})
		_orig[iid] = {mi = mi, mesh = m, surfs = surfs}
	var boxes: Array = []
	var mxf := _world_xf(mi)
	for sid: String in _cuts:
		boxes.append((_cuts[sid].box as Transform3D) * mxf)   # mesh space -> box space
	var job := {mi = mi, iid = iid, boxes = boxes, out = {}}
	if boxes.is_empty():
		job["task"] = -1
		_apply_job(job)
		return
	var surfs2: Array = _orig[iid].surfs
	job["task"] = WorkerThreadPool.add_task(func() -> void: job.out = _cut_surfaces(surfs2, boxes), false, "valley site draw cut")
	_jobs.append(job)


## A node's transform to the world (works outside the tree too: the Node3D parents' transforms composed).
static func _world_xf(n: Node) -> Transform3D:
	if n is Node3D and (n as Node3D).is_inside_tree():
		return (n as Node3D).global_transform
	var x := Transform3D.IDENTITY
	var c: Node = n
	while c != null:
		if c is Node3D:
			x = (c as Node3D).transform * x
		c = c.get_parent()
	return x


static func _inside(boxes: Array, p: Vector3) -> bool:
	for b: Transform3D in boxes:
		var q := b * p
		if q.x >= 0.0 and q.y >= 0.0 and q.z >= 0.0 and q.x <= 1.0 and q.y <= 1.0 and q.z <= 1.0:
			return true
	return false


## Worker: each surface's index list without the triangles whose centre is inside a box (vertices are kept as they
## are; only the index buffer changes). Returns {surfaces: [{arrays, name, mat}], cut: triangles left out}.
static func _cut_surfaces(surfs: Array, boxes: Array) -> Dictionary:
	var out: Array = []
	var cut := 0
	for sf: Dictionary in surfs:
		var a: Array = (sf.arrays as Array).duplicate()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if typeof(a[Mesh.ARRAY_INDEX]) != TYPE_NIL else PackedInt32Array()
		var tri_n := ix.size() / 3 if not ix.is_empty() else v.size() / 3
		var keep := PackedInt32Array()
		for t in tri_n:
			var i0 := ix[t * 3] if not ix.is_empty() else t * 3
			var i1 := ix[t * 3 + 1] if not ix.is_empty() else t * 3 + 1
			var i2 := ix[t * 3 + 2] if not ix.is_empty() else t * 3 + 2
			if _inside(boxes, (v[i0] + v[i1] + v[i2]) / 3.0):
				cut += 1
				continue
			keep.append(i0)
			keep.append(i1)
			keep.append(i2)
		a[Mesh.ARRAY_INDEX] = keep
		out.append({arrays = a, name = sf.name, mat = sf.mat, empty = keep.is_empty()})
	return {surfaces = out, cut = cut}


func _apply_job(j: Dictionary) -> void:
	var mi: MeshInstance3D = j.mi
	if not is_instance_valid(mi) or not _orig.has(int(j.iid)):
		return
	var o: Dictionary = _orig[int(j.iid)]
	if (j.boxes as Array).is_empty():
		mi.mesh = o.mesh
		j["cut"] = 0
		return
	var m := ArrayMesh.new()
	for sf: Dictionary in (j.out as Dictionary).get("surfaces", []):
		if bool(sf.empty):
			continue
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sf.arrays)
		var k := m.get_surface_count() - 1
		m.surface_set_name(k, String(sf.name))
		if sf.mat != null:
			m.surface_set_material(k, sf.mat)
	mi.mesh = m
	j["cut"] = int((j.out as Dictionary).get("cut", 0))


## Triangles of the drawn town chunk (and glow) whose centre is inside `site`'s building box now (tests: 0 while the
## site is live, > 0 once it is restored).
func town_triangles_in(site: ValleyMatterSite) -> int:
	if ow == null:
		return 0
	var box := building_box_local(site)
	var to_box := Transform3D(Basis.from_scale(box.size), box.position).affine_inverse() * site.xf.affine_inverse()
	var n := 0
	var key := int(ow.call(&"_cell_key", site.xf.origin.x, site.xf.origin.z)) if ow.has_method(&"_cell_key") else -1
	for nm: String in ["Craft_%02d" % key, "CraftGlow_all"]:
		var mi := ow.find_child(nm, true, false) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var m := mi.mesh as ArrayMesh
		var bx: Transform3D = to_box * _world_xf(mi)
		for k in m.get_surface_count():
			var a := m.surface_get_arrays(k)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			for t in ix.size() / 3:
				if _inside([bx], (v[ix[t * 3]] + v[ix[t * 3 + 1]] + v[ix[t * 3 + 2]]) / 3.0):
					n += 1
	return n
