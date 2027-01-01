class_name CraftCellPatch
extends RefCounted
## Changes one building of a merged craft chunk of the voxel overworld without a frame hitch (WS5b,
## docs/slice/ws5b/README.md).
## VoxelOverworld._build_dressing merges every site of a 64 m cell (Belorgard is one chunk of its own, TOWN_KEY) into
## one mesh, one glow mesh for the whole valley and one collision shape per chunk. A building that changes later (the
## tithe granary after the arson deed; a cottage handed to a MatterSim site, ws6b) is not re-merged into that mesh:
## the town mesh has millions of vertices and uploading it again stalls the frame for hundreds of milliseconds.
## Instead:
##   - its triangles in the chunk mesh (and in the valley-wide glow mesh) are made degenerate in place, one index
##     buffer region each (RenderingServer.mesh_surface_update_index_region: a few hundred kilobytes);
##   - a replacement is drawn by a MeshInstance3D of its own ("CraftSite_<id>" beside the chunk), built from the
##     site's prefab volume after the caller's `volume_fn` changed it;
##   - the chunk collides one body per building (add_site_bodies, at build): the site's body is rebuilt off the tree
##     on a worker and swapped in on the main thread.
## `restore` writes the original indices back and drops the replacement. `VoxelOverworld.dress` (built by `index()`)
## keeps what that needs for the town chunk.
##
## Stages (no main-thread slice over the 33 ms budget; test_ws5b_granary_mesh measures them):
##   worker 1 : the site's volume (the craft cache on disk, or its grammar), `volume_fn`, its mesh and collision
##              (VoxelCraft.finish_structure);
##   worker 2 : the site's new collision body and shape (off the tree);
##   main     : two index regions written, the site's MeshInstance3D added or removed, the collision body swapped.
##
## One call per change; `poll()` from _process until it returns true (or `finish()` to block, for loads and tests):
##   CraftCellPatch.replace_site(ow, "granary", func(vol: VoxelVolume, meta: Dictionary) -> void: ...)
##   CraftCellPatch.hide_site(ow, "cottage_nw", true)    # ws6b: the building is drawn by its MatterSim site
##   CraftCellPatch.restore_site(ow, "granary")          # back to the prefab the valley was built with
## Patches of the same overworld are applied in the order they were made.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
const HomeDwellers := preload("res://world/grammar/home_dwellers.gd")

## Patches in flight: overworld instance id -> Array[CraftCellPatch].
static var _queue := {}
static var planted_let_go := false      # the planted fault of test_ws5b_granary_mesh

var ow: Node = null
var site_id := ""
var si := -1                        # index into dress.sites
var cell_key := -1
var op := ""                        # replace | hide | restore
var volume_fn := Callable()
var keep_collision := false         # hide: keep the building's collision (something else draws it, nothing else collides)
## replace: the building's own lights (its windows and hearth, from the prefab) at this fraction of their built energy
## when the new mesh is swapped in; 0 puts them out (a burnt shell), < 0 leaves them as they are. restore relights
## them at full energy; hide leaves them (WS5c).
var light_scale := -1.0
var stage := 0                      # 0 queued, 1 site build, 2 collision, 3 swap, 4 done
var timings := {}                   # stage -> ms; "main_max_ms": the longest main-thread slice
var result := {}                    # what changed (tests): voxel_hash, col_tris, col_hash, site_verts
var error := ""
var _task := -1
var _site: Dictionary = {}          # {mesh, col, ...} from finish_structure
var _col: Dictionary = {}           # {faces, body, hash}
var _t0 := 0
var _d: Dictionary = {}             # the overworld's dress index (read on the main thread at the start)


# ------------------------------------------------------------------ the index VoxelOverworld keeps

## What VoxelOverworld keeps of its dressing build for `keep_cells`: sites, transforms, cell members, the prefabs of
## those cells (mesh surfaces and collision), and where each of their sites sits in the chunk's index buffer and in
## the valley-wide glow mesh's. Other prefabs are not kept, so the meshes of the open valley are freed as before.
## Offsets follow the merge order of _build_dressing: cells in order of first site, sites in order, a prefab's
## surfaces in order, non-glow surfaces into the chunk, glow surfaces into the one glow mesh.
static func index(root: Node3D, sites: Array, xf_of: Array, by_cell: Dictionary, prefab_of: Dictionary, keep_cells: Array) -> Dictionary:
	var cells := {}
	var keep_pf := {}
	for key: int in keep_cells:
		if not by_cell.has(key):
			continue
		cells[key] = (by_cell[key] as Array).duplicate()
		for si0: int in by_cell[key]:
			keep_pf[_pkey(sites[si0])] = true
	var prefabs := {}
	for k: String in keep_pf:
		var pf: Dictionary = prefab_of.get(k, {})
		if not pf.is_empty():
			prefabs[k] = {"surfaces": pf.get("surfaces", []), "col": pf.get("col", PackedVector3Array())}
	var cell_of := {}
	for key2: int in by_cell:
		for si1: int in by_cell[key2]:
			cell_of[si1] = key2
	# Index and vertex ranges: {site: [i0, n_idx, v0]} in the chunk mesh; [g0, n_gidx, gv0] in the glow mesh.
	var ranges := {}
	var granges := {}
	var gi := 0
	var gv := 0
	for key3: int in by_cell:
		var ii := 0
		var vv := 0
		for s3: int in by_cell[key3]:
			var pf3: Dictionary = prefab_of.get(_pkey(sites[s3]), {})
			var i0 := ii
			var v0 := vv
			var g0 := gi
			var gv0 := gv
			for sf: Array in pf3.get("surfaces", []):
				var a: Array = sf[0]
				var nv := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if a[Mesh.ARRAY_VERTEX] != null else 0
				if nv == 0:
					continue
				var ni := (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
				if bool(sf[1]):
					gi += ni
					gv += nv
				else:
					ii += ni
					vv += nv
			if cells.has(key3):
				ranges[s3] = [i0, ii - i0, v0]
				if gi > g0:
					granges[s3] = [g0, gi - g0, gv0]
	return {"root": root, "sites": sites, "xf": xf_of, "cells": cells, "cell_of": cell_of, "prefabs": prefabs,
		"ranges": ranges, "granges": granges, "overrides": {}, "lights": _site_lights_of(root, cells, cell_of)}


## The prefab lights of the kept cells' sites, by site: {site: [[Light3D, built energy], ...]}. VoxelOverworld tags
## each prefab light with the site it belongs to (meta "craft_site"); one pass over the dressing root at build.
static func _site_lights_of(root: Node3D, cells: Dictionary, cell_of: Dictionary) -> Dictionary:
	var out := {}
	if root == null:
		return out
	for ch: Node in root.get_children():
		if not (ch is Light3D) or not ch.has_meta(&"craft_site"):
			continue
		var s := int(ch.get_meta(&"craft_site"))
		if not cells.has(int(cell_of.get(s, -1))):
			continue
		if not out.has(s):
			out[s] = []
		(out[s] as Array).append([ch, (ch as Light3D).light_energy])
	return out


## The lights of site `p_site_id` (its windows and hearth), in a kept cell; [] when it has none or is not kept.
static func site_lights(p_ow: Node, p_site_id: String) -> Array:
	var i := site_index(p_ow, p_site_id)
	if i < 0:
		return []
	var out: Array = []
	for e: Array in ((p_ow.get(&"dress") as Dictionary).get("lights", {}) as Dictionary).get(i, []):
		if is_instance_valid(e[0]):
			out.append(e[0])
	return out


## Sets site `si`'s lights to `scale` of their built energy (0 = out: not drawn, not lit). Main thread.
static func set_lights(d: Dictionary, p_si: int, scale: float) -> int:
	var n := 0
	for e: Array in (d.get("lights", {}) as Dictionary).get(p_si, []):
		if not is_instance_valid(e[0]):
			continue
		var l := e[0] as Light3D
		l.light_energy = float(e[1]) * maxf(scale, 0.0)
		l.visible = scale > 0.0
		n += 1
	return n


static func _pkey(st: Dictionary) -> String:
	return CraftJob.key_of(st)


## VoxelOverworld._build_dressing, for each chunk's collision: a kept chunk (the town) collides one body per
## building instead of one body for the chunk, so a patch rebuilds one small shape. (A concave shape's BVH is built
## on the main thread when its body enters the tree: about 700 ms for the whole town, a few ms for one building.)
## Returns false for a chunk that is not kept (it gets its one body as before).
static func add_site_bodies(d: Dictionary, key: int) -> bool:
	if d.is_empty() or not (d["cells"] as Dictionary).has(key):
		return false
	var root: Node3D = d["root"]
	for s: int in (d["cells"] as Dictionary)[key]:
		var col: PackedVector3Array = ((d["prefabs"] as Dictionary).get(_pkey((d["sites"] as Array)[s]), {}) as Dictionary).get("col", PackedVector3Array())
		if col.is_empty():
			continue
		var b := site_body((d["xf"] as Array)[s] * col)
		b.name = body_name(key, s)
		root.add_child(b)
	return true


static func body_name(key: int, s: int) -> String:
	return "CraftCollision_%02d_%d" % [key, s]


## A static body with one concave shape of `faces` (world space), not in the tree.
static func site_body(faces: PackedVector3Array) -> StaticBody3D:
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = sh
	body.add_child(cs)
	return body


## Index of the site with `site_id` (the site plan's id, e.g. "granary", "cottage_nw") in the overworld's dressing,
## or -1 (not built, or not in a kept cell).
static func site_index(p_ow: Node, p_site_id: String) -> int:
	if p_ow == null or not is_instance_valid(p_ow):
		return -1
	var d: Dictionary = p_ow.get(&"dress")
	if d == null or d.is_empty():
		return -1
	var sites: Array = d["sites"]
	for i in sites.size():
		if String((sites[i] as Dictionary).get("id", "")) == p_site_id:
			return i if (d["cell_of"] as Dictionary).has(i) and (d["cells"] as Dictionary).has(int(d["cell_of"][i])) else -1
	return -1


## "prefab" (as built), "replaced", "hidden", or "absent".
static func site_state(p_ow: Node, p_site_id: String) -> String:
	var i := site_index(p_ow, p_site_id)
	if i < 0:
		return "absent"
	var ov: Dictionary = (p_ow.get(&"dress") as Dictionary)["overrides"]
	if not ov.has(i):
		return "prefab"
	return "hidden" if bool((ov[i] as Dictionary).get("hidden", false)) else "replaced"


# ------------------------------------------------------------------ the three calls

## Draws site `p_site_id` from its own prefab volume after `fn(vol, meta)` changed it (on a worker thread).
static func replace_site(p_ow: Node, p_site_id: String, fn: Callable) -> CraftCellPatch:
	var p := CraftCellPatch.new()
	p.op = "replace"
	p.volume_fn = fn
	return p._begin(p_ow, p_site_id)


## Stops drawing site `p_site_id` (hide = true) or draws its prefab again (false). With keep_collision the building
## still collides while hidden.
static func hide_site(p_ow: Node, p_site_id: String, hide: bool = true, p_keep_collision: bool = false) -> CraftCellPatch:
	var p := CraftCellPatch.new()
	p.op = "hide" if hide else "restore"
	p.keep_collision = p_keep_collision
	return p._begin(p_ow, p_site_id)


## Draws site `p_site_id` from the prefab the valley was built with again.
static func restore_site(p_ow: Node, p_site_id: String) -> CraftCellPatch:
	return hide_site(p_ow, p_site_id, false)


func _begin(p_ow: Node, p_site_id: String) -> CraftCellPatch:
	ow = p_ow
	site_id = p_site_id
	_t0 = Time.get_ticks_msec()
	si = site_index(ow, site_id)
	if si < 0:
		error = "no site %s in a kept craft chunk" % site_id
		stage = 4
		return self
	_d = ow.get(&"dress") as Dictionary
	cell_key = int((_d["cell_of"] as Dictionary)[si])
	var qk := ow.get_instance_id()
	if not _queue.has(qk):
		_queue[qk] = []
	(_queue[qk] as Array).append(self)
	return self


func is_done() -> bool:
	return stage >= 4


## Advances the patch; true once it is applied (or failed: see `error`). Call from the main thread each frame.
func poll() -> bool:
	if stage >= 4:
		return true
	if ow == null or not is_instance_valid(ow):
		error = "the overworld is gone"
		_wait_task()
		_drop()
		_finish_stage()
		return true
	var q: Array = _queue.get(ow.get_instance_id(), [])
	if not q.is_empty() and q[0] != self:
		(q[0] as CraftCellPatch).poll()
		return false
	var t := Time.get_ticks_usec()
	match stage:
		0:
			if op == "replace":
				_task = WorkerThreadPool.add_task(_build_site, false, "craft cell patch: site")
				stage = 1
			else:
				_start_collision()
		1:
			if WorkerThreadPool.is_task_completed(_task):
				_wait_task()
				if _site.is_empty():
					error = "the site's volume could not be built"
					_finish_stage()
				else:
					_start_collision()
		2:
			if WorkerThreadPool.is_task_completed(_task):
				_wait_task()
				stage = 3
		3:
			_swap()
			_finish_stage()
	var ms := float(Time.get_ticks_usec() - t) / 1000.0
	timings["main_max_ms"] = maxf(float(timings.get("main_max_ms", 0.0)), ms)
	return stage >= 4


## Blocks until the patch is applied (a load, a test). Earlier patches of the same overworld finish first.
func finish() -> CraftCellPatch:
	var guard := 0
	while not poll() and guard < 200000:
		guard += 1
		OS.delay_usec(200)
	return self


## Abandons the patch (its overworld is going away): waits for its worker, frees what it built, applies nothing.
func cancel() -> void:
	if stage >= 4:
		return
	error = "cancelled"
	_wait_task()
	_drop()
	_finish_stage()


## The overworld is going away (its own PREDELETE): every patch still waiting or in flight on it is abandoned, whoever
## started it. Without this a siege's or a raid's patch whose holder went first left its body behind, off the tree.
static func cancel_all(p_ow: Object) -> int:
	if p_ow == null or planted_let_go:
		return 0
	var q: Array = (_queue.get(p_ow.get_instance_id(), []) as Array).duplicate()
	for p: CraftCellPatch in q:
		p.cancel()
	return q.size()


func _wait_task() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _finish_stage() -> void:
	stage = 4
	timings["total_ms"] = Time.get_ticks_msec() - _t0
	if ow != null:
		var q: Array = _queue.get(ow.get_instance_id(), [])
		q.erase(self)
		if q.is_empty():
			_queue.erase(ow.get_instance_id())


# ------------------------------------------------------------------ worker 1: the building

func _build_site() -> void:
	var t := Time.get_ticks_msec()
	var st: Dictionary = (_d["sites"] as Array)[si]
	var g := grow_site(st)
	if g.is_empty():
		return
	timings["grow_ms"] = Time.get_ticks_msec() - t
	var vol: VoxelVolume = g["vol"]
	if volume_fn.is_valid():
		volume_fn.call(vol, g["meta"])
	result["voxel_hash"] = FireDamagePass.voxel_hash(vol)
	_site = Craft.new().finish_structure(g)
	timings["site_ms"] = Time.get_ticks_msec() - t


## The site's grown volume {vol, meta}: from the craft cache on disk when it is there (the same bytes the valley was
## built from), else from its grammar (seconds: worker threads only). Structures only; {} otherwise.
static func grow_site(st: Dictionary) -> Dictionary:
	if String(st.get("kind", "")) != "structure":
		return {}
	var kind := String(st["type"])
	var sd := int(st["seed"])
	var job := CraftJob.new()
	job._src_hash = CraftJob._sources_hash()
	var path := job._cache_path(kind, sd, HomeDwellers.tag(st) + RoomsSwitch.tag(st))
	var g: Dictionary = job._cache_read(path, kind) if path != "" else {}
	if g.is_empty():
		var ctx := {"home": st["home"]} if st.has("home") else {}
		if RoomsSwitch.tag(st) != "":
			ctx["rooms"] = int(st.get("rooms", 0))
			ctx["fine"] = int(st.get("fine", 0))
			ctx["use"] = String(st.get("use", "home"))
		g = Craft.new().grow_structure(kind, sd, ctx)
	return g


# ------------------------------------------------------------------ worker 2: the chunk's collision

func _start_collision() -> void:
	var ov: Dictionary = _d["overrides"]
	match op:
		"replace":
			ov[si] = {"col": _site.get("col", PackedVector3Array())}
		"hide":
			ov[si] = {"hidden": true, "keep_collision": keep_collision}
		_:
			ov.erase(si)
	# The override table is written only here, on the main thread; the task reads a copy.
	_task = WorkerThreadPool.add_task(_collision.bind(ov.duplicate()), false, "craft cell patch: collision")
	stage = 2


func _collision(ov: Dictionary) -> void:
	var t := Time.get_ticks_msec()
	var o: Dictionary = ov.get(si, {})
	var col: PackedVector3Array = o.get("col", ((_d["prefabs"] as Dictionary).get(_pkey((_d["sites"] as Array)[si]), {}) as Dictionary).get("col", PackedVector3Array()))
	if bool(o.get("hidden", false)) and not bool(o.get("keep_collision", false)):
		col = PackedVector3Array()
	var faces: PackedVector3Array = ((_d["xf"] as Array)[si] as Transform3D) * col
	# Built off the tree here; the shape's BVH is built when the body enters the tree (one building: a few ms).
	_col = {"faces": faces.size() / 3, "body": site_body(faces) if not faces.is_empty() else null}
	timings["collision_ms"] = Time.get_ticks_msec() - t


# ------------------------------------------------------------------ main: the swap

func _swap() -> void:
	var root: Node3D = _d["root"]
	if root == null or not is_instance_valid(root):
		error = "the dressing is gone"
		_drop()
		return
	var t := Time.get_ticks_usec()
	var drawn := op == "restore"
	if bool(ow.get(&"visuals")):
		var mi := root.get_node_or_null("Craft_%02d" % cell_key) as MeshInstance3D
		var r: Array = (_d["ranges"] as Dictionary).get(si, [])
		if mi != null and mi.mesh != null and not r.is_empty():
			_write_indices(mi.mesh, r, false, drawn)
		var gmi := root.get_node_or_null("CraftGlow_all") as MeshInstance3D
		var gr: Array = (_d["granges"] as Dictionary).get(si, [])
		if gmi != null and gmi.mesh != null and not gr.is_empty():
			_write_indices(gmi.mesh, gr, true, drawn)
		var nm := "CraftSite_%s" % site_id
		var old := root.get_node_or_null(nm)
		if old != null:
			root.remove_child(old)
			old.queue_free()
		if op == "replace" and _site.get("mesh") != null:
			var smi := MeshInstance3D.new()
			smi.name = nm
			var m: ArrayMesh = _site["mesh"]
			for k in m.get_surface_count():
				m.surface_set_material(k, ow.call(&"glow_material") if m.surface_get_name(k) == "glow" else ow.call(&"material"))
			smi.mesh = m
			smi.transform = (_d["xf"] as Array)[si]
			smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(smi)
			result["site_verts"] = _verts(m)
	timings["swap_mesh_us"] = Time.get_ticks_usec() - t
	var t2 := Time.get_ticks_usec()
	var bn := body_name(cell_key, si)
	var old_body := root.get_node_or_null(bn)
	if old_body != null:
		root.remove_child(old_body)
		old_body.queue_free()
	var nb: Variant = _col.get("body")
	if nb is StaticBody3D:
		(nb as StaticBody3D).name = bn
		root.add_child(nb)
	timings["swap_col_us"] = Time.get_ticks_usec() - t2
	if op == "replace" and light_scale >= 0.0:
		result["lights"] = set_lights(_d, si, light_scale)
	elif op == "restore":
		result["lights"] = set_lights(_d, si, 1.0)
	result["col_tris"] = int(_col["faces"])
	_col = {}
	_site = {}


## Writes the site's index range of surface 0 of `mesh`: degenerate (every index the range's first vertex), or the
## original indices again (`drawn`). Recorded in dress.index_writes so tests can see what the renderer was sent.
func _write_indices(mesh: Mesh, r: Array, glow: bool, drawn: bool) -> void:
	var i0 := int(r[0])
	var ni := int(r[1])
	var v0 := int(r[2])
	if ni <= 0:
		return
	var idx := PackedInt32Array()
	if drawn:
		idx = original_indices(_d, si, glow)
	else:
		idx.resize(ni)
		idx.fill(v0)
	var fmt: int = mesh.surface_get_format(0)
	var nv := _verts(mesh)
	var stride := RenderingServer.mesh_surface_get_format_index_stride(fmt, nv)
	var bytes := PackedByteArray()
	if stride == 2:
		bytes.resize(ni * 2)
		for k in ni:
			bytes.encode_u16(k * 2, idx[k])
	else:
		bytes = idx.to_byte_array()
	RenderingServer.mesh_surface_update_index_region(mesh.get_rid(), 0, i0 * stride, bytes)
	var w: Dictionary = _d.get_or_add("index_writes", {})
	var key := "%s|%d" % ["glow" if glow else "chunk", si]
	if drawn:
		w.erase(key)
	else:
		w[key] = [i0, idx]


static func _verts(mesh: Mesh) -> int:
	var am := mesh as ArrayMesh
	return am.surface_get_array_len(0) if am != null and am.get_surface_count() > 0 else 0


## The site's indices as _build_dressing merged them (its prefab's surfaces in order, offset by its first vertex).
static func original_indices(d: Dictionary, p_si: int, glow: bool) -> PackedInt32Array:
	var r: Array = (d["granges"] if glow else d["ranges"] as Dictionary).get(p_si, [])
	var out := PackedInt32Array()
	if r.is_empty():
		return out
	var base := int(r[2])
	var pf: Dictionary = (d["prefabs"] as Dictionary).get(_pkey((d["sites"] as Array)[p_si]), {})
	for sf: Array in pf.get("surfaces", []):
		if bool(sf[1]) != glow:
			continue
		var a: Array = sf[0]
		var av: Variant = a[Mesh.ARRAY_VERTEX]
		if av == null or (av as PackedVector3Array).is_empty():
			continue
		for x: int in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
			out.append(x + base)
		base += (av as PackedVector3Array).size()
	return out


## Frees the off-tree collision body a task built when it will not be swapped in (no orphan nodes).
func _drop() -> void:
	var b: Variant = _col.get("body")
	if b is Node and is_instance_valid(b) and not (b as Node).is_inside_tree():
		(b as Node).free()
	_col = {}
	_site = {}


static func faces_hash(f: PackedVector3Array) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(f.to_byte_array())
	return hc.finish().hex_encode()


# ------------------------------------------------------------------ what is drawn (tests, captures)

## The chunk's collision faces as they stand now (every building's body, in site order): SHA-256 and triangles.
static func cell_collision(p_ow: Node, key: int) -> Dictionary:
	var d: Dictionary = p_ow.get(&"dress")
	var root: Node3D = d.get("root")
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	var tris := 0
	for s: int in (d["cells"] as Dictionary).get(key, []):
		var body := root.get_node_or_null(body_name(key, s)) as StaticBody3D
		if body == null or body.get_child_count() == 0:
			continue
		var sh := (body.get_child(0) as CollisionShape3D).shape as ConcavePolygonShape3D
		var f := sh.get_faces() if sh != null else PackedVector3Array()
		tris += f.size() / 3
		hc.update(f.to_byte_array())
	return {"tris": tris, "hash": hc.finish().hex_encode() if tris > 0 else ""}


## SHA-256 of what the chunk draws: its mesh's vertices, colours and indices (with the index regions this class wrote
## applied: a headless renderer keeps the arrays it was given, a real one reads back the written buffer, and
## applying the writes again changes nothing), plus every replacement site mesh in the chunk. Slow (reads the chunk
## back): tests and captures only.
static func cell_digest(p_ow: Node, key: int) -> Dictionary:
	var d: Dictionary = p_ow.get(&"dress")
	var root: Node3D = d.get("root")
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	var mi := root.get_node_or_null("Craft_%02d" % key) as MeshInstance3D if root != null else null
	if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return {"hash": "", "degenerate": 0, "sites": 0}
	var a := mi.mesh.surface_get_arrays(0)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var w: Dictionary = d.get("index_writes", {})
	var degenerate := 0
	for k: String in w:
		if not k.begins_with("chunk|") or int((d["cell_of"] as Dictionary).get(int(k.get_slice("|", 1)), -1)) != key:
			continue
		var i0 := int(w[k][0])
		var wi: PackedInt32Array = w[k][1]
		for j in wi.size():
			ix[i0 + j] = wi[j]
		degenerate += wi.size()
	hc.update((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array())
	hc.update((a[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())
	hc.update(ix.to_byte_array())
	var n_sites := 0
	for s: int in (d["cells"] as Dictionary).get(key, []):
		var smi := root.get_node_or_null("CraftSite_%s" % String(((d["sites"] as Array)[s] as Dictionary).get("id", ""))) as MeshInstance3D
		if smi == null or smi.mesh == null:
			continue
		n_sites += 1
		hc.update(str(smi.transform).to_utf8_buffer())
		for k2 in smi.mesh.get_surface_count():
			var sa := smi.mesh.surface_get_arrays(k2)
			hc.update((sa[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array())
			hc.update((sa[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())
	return {"hash": hc.finish().hex_encode(), "degenerate": degenerate, "sites": n_sites}
