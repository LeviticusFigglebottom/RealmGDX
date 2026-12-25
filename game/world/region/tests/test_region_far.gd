extends SceneTree
## The far country of the paged valley (docs/slice/b1/PLAN_WORLD.md section 6): the far ground of every open page and
## the far trees per 256 m quad.
##   the far ground is a pure function of the design and the page: twice the same, and the same from GDScript as from
##     the native design kernel;
##   it lies under the ground the pages draw, cell for cell (so it may be drawn with live blocks), by how much;
##   pages meet: a page's edge cells are what its neighbour takes them for;
##   every open page gets its far ground in the tree, each in one step, with no error;
##   a quad's far trees are its blocks' trees, tree for tree, and the visibility ranges leave no tree undrawn and
##     none drawn as two different meshes at any distance.
## godot --headless --path game --script res://world/region/tests/test_region_far.gd

const D := preload("res://world/region/region_design.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const DC := preload("res://tools/perf/draw_call_count.gd")

var fails := 0
var passes := 0


class ErrCount extends Logger:
	var n := 0
	var first := ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		n += 1
		if first == "":
			first = "%s:%d %s %s %s" % [file, line, function, code, rationale]


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


static func _sha(arrays: Array) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		c.update(var_to_bytes(arrays[k]))
	return c.finish().hex_encode().substr(0, 16)


## Each far cell of a page, from its arrays: Vector2i (cell) -> its corners' heights, round from the first. Every quad is a cell.
static func _tops(arrays: Array, p: Vector2i) -> Dictionary:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var r := RegionGrid.page_rect(p)
	var out := {}
	for k in range(0, v.size(), 4):
		out[Vector2i(int(round((v[k].x - r.position.x) / RegionPager.FAR_CELL)), int(round((v[k].z - r.position.y) / RegionPager.FAR_CELL)))] = Vector4(v[k].y, v[k + 1].y, v[k + 2].y, v[k + 3].y)
	return out


## The highest a far cell stands over a square of it (u, w: its low corner, s: its side, all in shares of the cell): the
## quad is two triangles, parted from its first corner to its third.
static func _top_over(q: Vector4, u: float, w: float, s: float) -> float:
	var hi := -INF
	for c: Vector2 in [Vector2(u, w), Vector2(u + s, w), Vector2(u, w + s), Vector2(u + s, w + s)]:
		hi = maxf(hi, q.x + (q.y - q.x) * c.x + (q.z - q.y) * c.y if c.x >= c.y else q.x + (q.z - q.w) * c.x + (q.w - q.x) * c.y)
	return hi


## A page's far corners along one side: metres along it -> y; NAN where two of the page's own cells disagree.
static func _border(arrays: Array, p: Vector2i, side: Vector2i) -> Dictionary:
	var r := RegionGrid.page_rect(p)
	var out := {}
	for q: Vector3 in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		var off := q.x - (r.end.x if side.x > 0 else r.position.x) if side.x != 0 else q.z - (r.end.y if side.y > 0 else r.position.y)
		if absf(off) > 0.01:
			continue
		var at := int(round(q.z if side.x != 0 else q.x))
		out[at] = q.y if not out.has(at) or is_equal_approx(float(out[at]), q.y) else NAN
	return out


## World box of a MultiMesh written as one buffer (what the renderer culls and measures visibility ranges by).
static func _mm_box(mmi: MultiMeshInstance3D) -> AABB:
	var mm := mmi.multimesh
	var mb := mm.mesh.get_aabb()
	var buf := mm.buffer
	var box := AABB()
	for i in mm.instance_count:
		var o := i * 12
		var xf := Transform3D(Basis(Vector3(buf[o], buf[o + 4], buf[o + 8]), Vector3(buf[o + 1], buf[o + 5], buf[o + 9]), Vector3(buf[o + 2], buf[o + 6], buf[o + 10])), Vector3(buf[o + 3], buf[o + 7], buf[o + 11]))
		var w := mmi.global_transform * (xf * mb)
		box = w if i == 0 else box.merge(w)
	return box


## Surfaces of the MeshInstance3Ds under a site's node: its draw calls in the colour pass.
## Far trees against the far ground under their feet, as it lies under shown blocks and as it rises past them.
func _feet(rg: RegionPager, design: RegionDesign, where: String) -> void:
	var lk := RegionBiomeLook.new()                          # only its presence counts here: the ground is told, not coloured
	var pages := {}
	var low := PackedFloat32Array()
	var high := PackedFloat32Array()
	var K := int(RegionGrid.PAGE_M / RegionPager.FAR_CELL)
	for q: RegionPager.Quad in rg._quads:
		if q.state != RegionPager.LIVE:
			continue
		var p := q.page.id
		if not pages.has(p):
			pages[p] = RegionPager.far_ground_arrays(design, p, rg._ring_cols, lk)
		var v: PackedVector3Array = pages[p][Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = pages[p][Mesh.ARRAY_TEX_UV]
		var at := {}                                         # square of 2 m -> the first vertex of the quad it lies in
		for i in range(0, v.size(), 4):
			var o2 := Vector2i(int(round(v[i].x / 2.0)), int(round(v[i].z / 2.0)))
			var per := int(round((v[i + 1].x - v[i].x) / 2.0))
			for n2 in per * per:
				at[o2 + Vector2i(n2 % per, n2 / per)] = i
		for sp: String in q.far:
			var f: PackedFloat32Array = q.far[sp]
			for o in range(0, f.size(), FloraField.STRIDE * 7):          # one tree in seven
				var t := Vector3(f[o + 3], f[o + 7], f[o + 11])
				var c := Vector2i(int(floor(t.x / 2.0)), int(floor(t.z / 2.0)))
				if not at.has(c):
					continue
				var b: int = at[c]
				var side := v[b + 1].x - v[b].x
				var fx := (t.x - v[b].x) / side
				var fz := (t.z - v[b].z) / side
				var sunk := lerpf(lerpf(v[b].y, v[b + 1].y, fx), lerpf(v[b + 3].y, v[b + 2].y, fx), fz)
				var rise := lerpf(lerpf(uv[b].y, uv[b + 1].y, fx), lerpf(uv[b + 3].y, uv[b + 2].y, fx), fz) - RegionPager.FAR_KIND
				low.append(t.y - sunk)
				high.append(t.y - sunk - rise)
	low.sort()
	high.sort()
	var n := low.size()
	if n == 0:
		_ok(false, "%s: no far tree to measure" % where)
		return
	print("     %s: %d trunks on %d pages. Foot over the far ground, median / 95 in 100 / worst: under shown blocks %.2f / %.2f / %.2f m, past them %.2f / %.2f / %.2f m" % [
		where, n, pages.size(), low[n / 2], low[n * 95 / 100], low[n - 1], high[n / 2], high[n * 95 / 100], high[n - 1]])
	_ok(n >= 40 and high[n / 2] < 0.3 and high[n * 95 / 100] < 0.6 and high[n * 5 / 100] > -0.8, "%s: past the shown blocks the trees stand on the far ground (5 in 100 more than %.2f m deep)" % [where, -high[n * 5 / 100]])


## The farmstead's views (PADS.md section 8, and two from afar), counted: [name, eye, looking at, far plane].
static func _views(rg: RegionPager, st: Dictionary) -> Array:
	var y := float(st["y"])
	var c: Vector2 = st["pos"]
	var door: Vector2 = st["door"]
	var d := rg.design
	return [["1 the way in", Vector3(695.5, y - 0.5 + 1.7, 186.5), Vector3(695.5, y + 2.0, 218.0), 400.0],
		["2 the yard", Vector3(695.5, y + 1.7, 208.5), Vector3(door.x, y + 1.5, door.y), 400.0],
		["4 from 60 m", Vector3(740.0, d.design_height(740.0, 170.0) + 1.7, 170.0), Vector3(c.x, y + 2.0, c.y), 400.0],
		["far 450 m", Vector3(250.0, d.design_height(250.0, 150.0) + 1.7, 150.0), Vector3(c.x, y + 2.0, c.y), 2000.0],
		["far 1.2 km", Vector3(-500.0, d.design_height(-500.0, 218.0) + 1.7, 218.0), Vector3(c.x, y + 2.0, c.y), 2000.0]]


func _count_views(root_n: Node, views: Array, only: Array) -> Dictionary:
	var dc := DC.new()
	dc.collect(root_n)
	var out := {}
	for v: Array in views:
		if not String(v[0]) in only:
			continue
		var eye: Vector3 = v[1]
		var dir: Vector3 = (v[2] as Vector3) - eye
		var yaw := atan2(-dir.x, -dir.z)
		var pitch := atan2(dir.y, Vector2(dir.x, dir.z).length())
		var r := dc.count(DC.camera_heading(eye, yaw, pitch, 52.0, 16.0 / 9.0, 0.05, float(v[3])))
		out[v[0]] = [int(r["total"]), r["sites"], int(r.get("shadow_total", 0))]
	return out


static func _site_draws(n: Node) -> int:
	var d := 0
	for ch in n.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh != null:
			d += (ch as MeshInstance3D).mesh.get_surface_count()
	return d


func _sites(rg: RegionPager, at: Array) -> void:
	var design := rg.design
	if design.sites.is_empty():
		_ok(false, "the design holds a site")
		return
	var t0 := Time.get_ticks_msec()
	while not rg.far_sites_ready() and Time.get_ticks_msec() - t0 < 300000:
		await process_frame
	var st: Dictionary = design.sites[0]
	var c: Vector2 = st["pos"]
	var y := float(st["y"])
	var owner := rg.block_at(c.x, c.y)
	var run: RegionPager.SiteRun = owner.runs[0]
	var folded := func(m: ShaderMaterial) -> bool:
		var lm: PackedInt32Array = m.get_shader_parameter(&"live_mask")
		return lm.size() == 4 and (lm[run.slot >> 5] >> (run.slot & 31)) & 1 != 0
	var fs: MeshInstance3D = rg.far_sites.get(owner.page.id)
	var fmat: ShaderMaterial = fs.mesh.surface_get_material(0) if fs != null else null
	var fv := (fs.mesh as ArrayMesh).surface_get_array_len(0) if fs != null else 0
	var box := fs.get_aabb() if fs != null else AABB()
	var reads: Array = rg.stats.get("site_read_us", [])
	var read_max := 0
	var read_sum := 0
	for u: int in reads:
		read_max = maxi(read_max, u)
		read_sum += u
	_ok(fs != null and fs.visible and fs.is_inside_tree() and owner.state == RegionPager.IDLE and not folded.call(fmat),
		"the farmstead's stand-in %s is in the tree %d ms after the far ground, before its block is live (block %s; %d vertices, box %s to %s, %.0f ms on a worker; prefab surfaces read back in %d main-thread steps, %d us at most, %d us in all)" % [
		fs.name if fs != null else "-", Time.get_ticks_msec() - t0, owner.state, fv, box.position, box.end, float(rg.far_stats.get("site_ms", 0.0)), reads.size(), read_max, read_sum])
	# Massing: the stand-in rises over the yard to the buildings' roofs and its top at the yard is the yard's level.
	var hi_house := -INF
	var at_yard := 0
	var va: PackedVector3Array = (fs.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] if fs != null else PackedVector3Array()
	var na: PackedVector3Array = (fs.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_NORMAL] if fs != null else PackedVector3Array()
	var hp: Vector2 = (st["parts"] as Array)[0]["pos"]
	for k in va.size():
		if na[k].y > 0.3 and Vector2(va[k].x, va[k].z).distance_to(hp) < 3.0:
			hi_house = maxf(hi_house, va[k].y)
		if na[k].y > 0.99 and absf(va[k].y - (y - RegionSites.FAR_YARD_SINK)) < 0.001:
			at_yard += 1
	_ok(hi_house > y + 3.0 and at_yard > 0, "the stand-in stands up to %.2f m over the house (%.2f m over the yard) and lies %.2f m under the yard's level (%.2f m) over the yard (%d vertices)" % [hi_house, hi_house - y, RegionSites.FAR_YARD_SINK, y, at_yard])
	var bits := PackedInt32Array([run.slot])
	var a1 := rg.sites_kit.far_arrays([st], bits)
	var a2 := rg.sites_kit.far_arrays([st], bits)
	# The page's other sites (the region's set pieces: standing stones, a watchtower ... on the farmstead's page) share
	# its stand-in mesh: alone, the farmstead's arrays are the whole mesh; with company, a part of it.
	var others := 0
	for s2: Dictionary in design.sites:
		var b2 := rg.block_at((s2["pos"] as Vector2).x, (s2["pos"] as Vector2).y)
		if b2 != null and b2.page.id == owner.page.id and String(s2["id"]) != String(st["id"]):
			others += 1
	var own_v := (a1[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	_ok(_sha(a1) == _sha(a2) and (own_v == fv if others == 0 else (own_v > 0 and own_v < fv)),
		"the stand-in is the same made twice (%s; %d of the page's %d vertices, %d other site(s) on the page)" % [_sha(a1), own_v, fv, others])
	var views := _views(rg, st)
	var far_views := _count_views(rg.get_parent(), views, ["far 450 m", "far 1.2 km"])
	print("     counted, block not live (total, sites {live, far, smoke}, shadow passes): %s" % str(far_views))
	# Cloud F's settlements stand on other pages, each page's stand-ins one call more: the farmstead's page draws one.
	var other_pages := 0
	for pp: Vector2i in rg.far_sites:
		if pp != owner.page.id and (rg.far_sites[pp] as Node3D).visible:
			other_pages += 1
	_ok(int(far_views["far 450 m"][1]["far"]) >= 1 and int(far_views["far 1.2 km"][1]["far"]) >= 1 and int(far_views["far 1.2 km"][1]["far"]) <= 1 + other_pages and fs.visible,
		"from 450 m and 1.2 km the farmstead is its stand-in: 1 draw call for its page (the stand-ins in view: %d and %d calls, one a page; %d other page(s) with settlements)" % [int(far_views["far 450 m"][1]["far"]), int(far_views["far 1.2 km"][1]["far"]), other_pages])
	var smoke: MultiMeshInstance3D = rg.site_smoke.get(owner.page.id)
	print("     chimney smoke of page %s: %s" % [owner.page.id, ("%d puffs, 1 MultiMesh" % smoke.multimesh.instance_count) if smoke != null else "none (no chimney cap on its buildings)"])
	# Before and after: the same site built with each part its own mesh (as before) and merged per material.
	# Its houses were let go once the stand-in had them: a focus 490 m off asks for them again, as a rider's coming does.
	at[0] = Vector3(c.x + 490.0, y + 2.0, c.y)
	t0 = Time.get_ticks_msec()
	while not rg.sites_kit.site_ready(st) and Time.get_ticks_msec() - t0 < 300000:
		await process_frame
	var ow := rg.overworld
	var old := rg.sites_kit.build(st, true, ow.material(), ow.glow_material(), false)
	var new := rg.sites_kit.build(st, true, ow.material(), ow.glow_material(), true)
	var d_old := _site_draws(old["node"])
	var d_new := _site_draws(new["node"])
	var shadow_old := 0
	for ch in (old["node"] as Node).get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadow_old += (ch as MeshInstance3D).mesh.get_surface_count()
	var shadow_new := 0
	for ch2 in (new["node"] as Node).get_children():
		if ch2 is MeshInstance3D and (ch2 as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadow_new += (ch2 as MeshInstance3D).mesh.get_surface_count()
	_ok((not rg.merge_sites or (bool(new["merged"]) and d_new <= 2 and d_new < d_old)) and (new["body"] as StaticBody3D) != null,
		"the farmstead live (merge_sites %s): %d draw calls if merged per material (%d meshes; %d of them cast shadows, a draw per cascade each), %d each part its own mesh (%d meshes, %d casting); built in %.1f ms on the worker merged, %.1f ms per part" % [
		rg.merge_sites, d_new, (new["node"] as Node).get_child_count(), shadow_new, d_old, (old["node"] as Node).get_child_count(), shadow_old, float(new["ms"]), float(old["ms"])])
	for r: Dictionary in [old, new]:
		(r["node"] as Node).free()
		(r["body"] as Node).free()
	# Live: the site is merged, its stand-in folded away in the step that commits it; let go: the stand-in is back.
	at[0] = Vector3(c.x, y + 2.0, c.y)
	t0 = Time.get_ticks_msec()
	var both := 0                            # frames with the site drawn live and its stand-in unfolded
	var none := 0                            # frames with neither
	var sname := NodePath("Site_%s" % String(st["id"]))
	while Time.get_ticks_msec() - t0 < 600000 and run.state != RegionPager.LIVE:
		await process_frame
		# Drawn, not merely in the tree: its node stands there hidden while its parts are placed (_step_site_place).
		var node := owner.root.get_node_or_null(sname) as Node3D if owner.root != null else null
		var live := node != null and node.visible
		var shown: bool = fs.visible and not folded.call(fmat)
		both += 1 if live and shown else 0
		none += 1 if not live and not shown else 0
	var t_site := Time.get_ticks_msec() - t0
	var sn := owner.root.get_node_or_null(sname) if owner.root != null else null
	var sd: Array = rg.stats.get("site_draws", [])
	var steps: Array = rg.stats.get("site_step_us", [])
	var masks: Array = rg.stats.get("site_mask_us", [])
	var want_draws := 2 if rg.merge_sites else d_old
	_ok(owner.state == RegionPager.LIVE and sn != null and _site_draws(sn) <= want_draws and not sd.is_empty() and (int(sd[-1]) > 0) == rg.merge_sites,
		"the live farmstead (live %d ms after it was asked for) draws %d call(s) (%s; per site task %s, negative: not merged)" % [t_site, _site_draws(sn) if sn != null else -1, str((sn.get_children() if sn != null else []).map(func(n: Node) -> String: return String(n.name))), str(sd)])
	_ok(both == 0 and none == 0 and folded.call(fmat) and (not fs.visible or others > 0),
		"while it is live its stand-in is folded away (hidden too when it is the only site of its page; %d other(s)): %d frames showed both, %d neither; site steps %s us (adding its node, its body: %s), stand-in steps %s us" % [others, both, none, str(steps), str(rg.stats.get("site_step_parts_us", [])), str(masks)])
	if sn == null:
		return
	# The views close by, counted with the site merged and again with it as before (each part its own mesh).
	var near := ["1 the way in", "2 the yard", "4 from 60 m"]
	var after := _count_views(rg.get_parent(), views, near)
	var old2 := rg.sites_kit.build(st, true, rg.overworld.material(), rg.overworld.glow_material(), not rg.merge_sites)
	sn.visible = false
	owner.root.add_child(old2["node"] as Node)
	(old2["node"] as Node).name = "Site_other"
	var before := _count_views(rg.get_parent(), views, near)
	(old2["node"] as Node).free()
	(old2["body"] as Node).free()
	sn.visible = true
	print("     counted, the farmstead live (total, sites {live, far, smoke}, shadow passes): as built (%s) %s; %s %s" % ["merged" if rg.merge_sites else "each part its own mesh, the prefabs' shared", str(after), "each part its own mesh" if rg.merge_sites else "merged per material (merge_sites)", str(before)])
	var worst_step := 0
	var shapes: Array = rg.stats.get("site_shape_us", [])
	var shape_sum := 0
	for u2: int in steps + masks + shapes:
		worst_step = maxi(worst_step, u2)
	for u3: int in shapes:
		shape_sum += u3
	var all_steps: Array = steps + masks + shapes
	all_steps.sort()
	var p95: int = all_steps[int(all_steps.size() * 0.95)] if not all_steps.is_empty() else 0
	_ok(p95 < 1000 and int(steps.max()) < 1000, "the site's main-thread steps stay under a millisecond: its commit %s us, 95 %% of all its steps under %d us (worst %d us on this shared box; its collision in %d steps of %d triangles, %d us in all)" % [str(steps), p95, worst_step, shapes.size(), RegionSites.SHAPE_TRIS, shape_sum])
	at[0] = Vector3(1.0e6, 5, 0)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and (rg._all_blocks.any(func(b: RegionPager.Block) -> bool: return b.state != RegionPager.IDLE) or not rg._commit.is_empty()):
		await process_frame
	_ok(owner.state == RegionPager.IDLE and fs.visible and not folded.call(fmat), "let go: the stand-in is back (visible %s, mask %s)" % [fs.visible, str(fmat.get_shader_parameter(&"live_mask"))])


## Fine flora (world/nature/flora_field.gd): a tree changes level by its own distance, in the shader. No tree undrawn: the
## near set reaches past where the middle mesh folds away, the middle set past where the far one does, each by more than
## a lens goes between refills. And every tree of a live block is in its quad's far MultiMesh and in the field's cells.
func _fine_trees(rg: RegionPager, at: Vector3) -> void:
	_ok(FloraField.NEAR_M - FloraField.REFRESH_M > FloraField.NEAR_HIDE and FloraField.MID_M - FloraField.REFRESH_M > FloraField.FAR_HIDE,
		"levels overlap by more than a refill: near to %.0f m (middle from %.0f), middle to %.0f m (far from %.0f), a refill each %.0f m" % [FloraField.NEAR_M, FloraField.NEAR_HIDE, FloraField.MID_M, FloraField.FAR_HIDE, FloraField.REFRESH_M])
	var field_n := 0
	var hash_n := 0
	var missing := 0
	var ff := rg.overworld.field_nodes
	for b: RegionPager.Block in rg._all_blocks:
		if b.state != RegionPager.LIVE:
			continue
		for v: String in b.packs:
			if not rg.overworld.bank.is_tree(v):
				continue
			for ck: Vector2i in b.packs[v]:
				field_n += (b.packs[v][ck] as PackedFloat32Array).size() / FloraField.STRIDE
				if not ((ff._cells.get(v, {}) as Dictionary).get(ck, []) as Array).has(b.packs[v][ck]):
					missing += 1
		for v2: String in b.trees:
			for ck2: Vector2i in b.trees[v2]:
				hash_n += (b.trees[v2][ck2] as Array).size()
	_ok(field_n > 0 and field_n == hash_n and missing == 0, "every tree of the live blocks stands in the field (%d, the blocks' own count %d, %d cells missing)" % [field_n, hash_n, missing])
	var quads := 0
	var far_n := 0
	for q: RegionPager.Quad in rg._quads:
		if q.state != RegionPager.LIVE:
			continue
		quads += 1
		for sp: String in q.far:
			far_n += (q.far[sp] as PackedFloat32Array).size() / FloraField.STRIDE
	var t := Time.get_ticks_msec()
	while not (ff._far_dirty.is_empty() and ff._far_out.is_empty() and ff._far_task < 0) and Time.get_ticks_msec() - t < 20000:
		await process_frame
	var drawn := 0
	var bad := 0
	for sp2: String in ff._far:                          # Belorgard's own trees are in the same sets, under the key (0, 0)
		far_n += ((ff._far[sp2] as Dictionary).get(Vector2i.ZERO, PackedFloat32Array()) as PackedFloat32Array).size() / FloraField.STRIDE
	for id: Array in ff._far_nodes:
		var mi: MultiMeshInstance3D = ff._far_nodes[id]
		drawn += mi.multimesh.instance_count
		if mi.get_instance_shader_parameter(&"lod_hide") != Vector2(FloraField.FAR_HIDE, 0.0):
			bad += 1
	_ok(quads > 0 and bad == 0 and far_n >= field_n and drawn == far_n, "round (%.0f, %.0f): %d quads hold %d far trees, drawn as %d in %d MultiMeshes (one an outline and square of 512 m), each tree folding away inside %.0f m (%d do not)" % [
		at.x, at.z, quads, far_n, drawn, ff._far_nodes.size(), FloraField.FAR_HIDE, bad])
	# Another quality in the middle of play: every square's trees fold away at the new reach (its loop once stopped at the first).
	var was := GraphicsQuality.current_preset
	var eyes := ff.focus_fn
	ff.focus_fn = func() -> Array[Vector3]: return [at] as Array[Vector3]        # nobody plays in this test: the field waits for a lens
	for pr: int in [0, was]:
		GraphicsQuality.current_preset = pr
		var rk: float = FloraField.REACH[clampi(pr, 0, 3)]
		for i in 2000:                       # a refill under way is waited for first
			ff._process(0.0)
			if ff.reach_k == rk:
				break
			OS.delay_msec(2)
		var want := Vector2(FloraField.FAR_HIDE * rk, 0.0)
		var off := 0
		for id2: Array in ff._far_nodes:
			off += int((ff._far_nodes[id2] as GeometryInstance3D).get_instance_shader_parameter(&"lod_hide") != want)
		_ok(off == 0, "quality %d: the far trees of every square fold away inside %.0f m (%d do not)" % [pr, want.x, off])
	ff.focus_fn = eyes


class FirstLook extends Node:
	var world: ValleyWorld
	var player_actor: Node3D


## The launcher's own wait behind the card, and nothing else of it: no menu, no music.
class CardWait extends "res://scenes/launcher.gd":
	func _ready() -> void:
		set_process(false)
		set_process_input(false)
		set_process_unhandled_input(false)


## In how many of 256 directions from `eye` the ground breaks off before the ring of mountains begins.
func _open_sky(rg: RegionPager, eye: Vector2) -> int:
	var ext := rg.design.extent()
	var home := RegionGrid.page_at(0.0, 0.0)
	var n := 0
	for k in 256:
		var d := Vector2.from_angle(TAU * k / 256.0)
		var p := eye
		while ext.has_point(p):
			var pg := RegionGrid.page_at(p.x, p.y)
			if pg != home and not rg.far_ground.has(pg):
				n += 1
				break
			p += d * 16.0
	return n


func _run() -> void:
	var counter := ErrCount.new()
	OS.add_logger(counter)
	var t0 := Time.get_ticks_msec()
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	_ok(rg != null and vw.overworld != null, "valley built with the region and visuals on in %d ms" % (Time.get_ticks_msec() - t0))
	if rg == null:
		quit(1)
		return
	var design := rg.design
	var at := [Vector3(1.0e6, 5, 0)]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]]

	# ---- every page's far ground arrives, a page a frame
	t0 = Time.get_ticks_msec()
	var most := 0
	# The first look from a high place (the bandits' crag by Belorgard): the card stays up while the ring of mountains hangs over open
	# sky. The launcher's own wait, for one who stands where no plant and no house is still to come.
	var eye := Vector2(-52.6, 174.7)
	var stub := FirstLook.new()
	stub.world = vw
	stub.player_actor = Node3D.new()
	root.add_child(stub)
	root.add_child(stub.player_actor)
	var by := Vector3(-1.0e6, 5, 0)        # not to the east: there he would stand in a dungeon
	stub.player_actor.global_position = by
	var launcher := CardWait.new()
	root.add_child(launcher)
	launcher.active_world = stub
	var open0 := _open_sky(rg, eye)
	var seen := [-1]                       # the directions with sky under the mountains in the frame he is let go
	(func() -> void:
		await launcher.call("_ground_grown")
		seen[0] = _open_sky(rg, eye)).call()
	_ok(open0 > 0 and seen[0] < 0, "right after the build sky stands under the mountains in %d of 256 directions, and the card stays" % open0)
	var too_soon := 0                      # frames in which plants and houses stood and that land did not: the card used to lift then
	while not rg.far_ready() and Time.get_ticks_msec() - t0 < 300000:
		var before := rg.far_ground.size()
		await process_frame
		most = maxi(most, rg.far_ground.size() - before)
		too_soon += int((vw.plants_stand(by) or Time.get_ticks_msec() - t0 > int(ValleyWorld.PLANTS_WAIT_S * 1000.0)) and vw.houses_stand(by) and _open_sky(rg, eye) > 0)
	for k in 600:
		if seen[0] >= 0:
			break
		await process_frame
	_ok(seen[0] == 0, "in the frame the card lifts there is land up to the mountains in all 256 directions (open: %d)" % seen[0])
	_ok(too_soon > 0, "planted: by plants and houses alone the card would have lifted under open sky (%d frames)" % too_soon)
	launcher.free()
	stub.player_actor.free()
	stub.free()
	var kept: MeshInstance3D = rg.far_ground[rg.open_pages[0]]
	rg.far_ground.erase(rg.open_pages[0])
	_ok(_open_sky(rg, Vector2.ZERO) > 0, "planted: one page's far ground gone, the gap is seen")
	rg.far_ground[rg.open_pages[0]] = kept
	var verts := int(rg.far_stats["verts"])
	_ok(rg.far_ready() and rg.far_ground.size() == rg.open_pages.size(), "the far ground of all %d open pages is in the tree %d ms after the build: %d vertices in all (%.1f MB of vertex and index data), %.0f ms of worker time a page; at most %d page(s) entered in one frame" % [
		rg.open_pages.size(), Time.get_ticks_msec() - t0, verts, float(verts) * (48.0 + 6.0) / 1048576.0, float(rg.far_stats["ms"]) / maxf(float(rg.far_stats["pages"]), 1.0), most])
	_ok(most <= 1, "no frame takes in more than one page of far ground")
	var ring := vw.overworld.get_node_or_null(^"MountainHorizonVista2km") as MeshInstance3D
	var ext := design.extent()
	var rb := ring.get_aabb() if ring != null else AABB()
	_ok(ring != null and absf(rb.position.x + ext.end.x + 768.0) < 0.01 and absf(rb.end.x - ext.end.x - 768.0) < 0.01, "the far ring runs from the open pages' edge (%.0f m) to %.0f m and stands up to %.0f m high" % [ext.end.x, rb.end.x, rb.end.y])
	# The closing rim over every eye inside the unseen wall (PLAN_WORLD.md section 5f): the ring's ground in its full
	# rim, as drawn, stands over the highest ground a player can stand on plus a rider's eye.
	var rim_lo := INF
	for back: float in [D.RIM_FULL_M + 4.0, 766.0]:
		var e := ext.end.x + back
		var t := -e
		while t < e:
			for xz: Vector2 in [Vector2(t, -e), Vector2(e, t), Vector2(-t, e), Vector2(-e, -t)]:
				rim_lo = minf(rim_lo, design.sample_vista_height(xz.x, xz.y))
			t += 8.0
	_ok(rim_lo >= design.top_y + 2.6, "the ring's full rim stands %.1f m at the lowest, over the highest ground inside the unseen wall (%.1f m) and a rider's eye: no sight line from where a player stands passes under the horizon past the ring's end" % [rim_lo, design.top_y])

	# ---- the sites: a stand-in from afar, few draw calls when live (PADS.md section 9)
	await _sites(rg, at)

	# ---- pure, and the same from both paths
	var pages: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, -1), Vector2i(2, 2), Vector2i(-1, 1)]
	var arrays := {}
	var same := true
	var t_native := 0.0
	for p in pages:
		var t := Time.get_ticks_usec()
		arrays[p] = RegionPager.far_ground_arrays(design, p, rg._ring_cols)
		t_native += (Time.get_ticks_usec() - t) / 1000.0
		same = same and _sha(arrays[p]) == _sha(RegionPager.far_ground_arrays(design, p, rg._ring_cols))
	_ok(same, "a page's far ground is the same made twice (%d pages, %.0f ms each)" % [pages.size(), t_native / float(pages.size())])
	# Belorgard's own, told to the ground shader as the pages' is: its river lies where the field has it.
	if rg.look != null and rg.home_far != null:
		var ha: Array = (rg.home_far.mesh as ArrayMesh).surface_get_arrays(0)
		var hv: PackedVector3Array = ha[Mesh.ARRAY_VERTEX]
		var hu: PackedVector2Array = ha[Mesh.ARRAY_TEX_UV]
		var hw: PackedVector2Array = ha[Mesh.ARRAY_TEX_UV2] if ha[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		var wet := 0
		var astray := 0
		for q0 in hw.size():
			if hw[q0].x > 0.0:
				wet += 1
				astray += 0 if rg.bel.voxel_field.river_edge_at(hv[q0].x, hv[q0].z) < 0.01 else 1
			astray += 0 if hu[q0].y > 19.5 else 1
		_ok(hw.size() == hv.size() and wet > 100 and astray == 0, "Belorgard's far ground is laid by the ground shader: %d of its %d corners stand in the river, %d astray" % [wet, hv.size(), astray])
	if design.native != null:
		var keep := design.native
		design.native = null
		var t2 := Time.get_ticks_usec()
		var gd := RegionPager.far_ground_arrays(design, pages[0], rg._ring_cols)
		var gd_ms := (Time.get_ticks_usec() - t2) / 1000.0
		design.native = keep
		_ok(_sha(gd) == _sha(arrays[pages[0]]), "page %s from the GDScript design equals the native kernel's, byte for byte (GDScript %.0f ms)" % [pages[0], gd_ms])
	else:
		print("     (no native design kernel here: the GDScript path is the only one, nothing to compare)")

	# ---- pages meet
	var K := int(RegionGrid.PAGE_M / RegionPager.FAR_CELL)
	var cells_ok := true
	var seam := 0
	var seam_bad := 0
	for pair: Array in [[Vector2i(1, 0), Vector2i(2, 0)], [Vector2i(0, -1), Vector2i(0, -2)], [Vector2i(-1, 1), Vector2i(-2, 1)], [Vector2i(2, 2), Vector2i(2, 1)]]:
		for way in 2:
			var pa: Vector2i = pair[way]
			var pb: Vector2i = pair[1 - way]
			if not arrays.has(pa):
				arrays[pa] = RegionPager.far_ground_arrays(design, pa, rg._ring_cols)
			if not arrays.has(pb):
				arrays[pb] = RegionPager.far_ground_arrays(design, pb, rg._ring_cols)
			cells_ok = cells_ok and _tops(arrays[pa], pa).size() == K * K
			var ea := _border(arrays[pa], pa, pb - pa)
			var eb := _border(arrays[pb], pb, pa - pb)
			seam += ea.size()
			for at2: int in ea:
				if not eb.has(at2) or not absf(float(ea[at2]) - float(eb[at2])) < 0.001:
					seam_bad += 1
	_ok(cells_ok and seam_bad == 0 and seam == 8 * (K + 1), "pages have all %d cells, and the %d corners along four page borders stand at one height from both sides (%d do not)" % [K * K, seam, seam_bad])

	# ---- under the live ground, cell for cell (four pages; `-- all=1` checks every open page, some three minutes more)
	var under_pages := pages.duplicate()
	if "all=1" in OS.get_cmdline_user_args():
		under_pages = rg.open_pages.duplicate()
	var worst_all := INF
	while rg.pages.values().any(func(q: RegionPager.Page) -> bool: return q.task >= 0):      # the pager's own work on a page first
		await process_frame
	for p in under_pages:
		if not arrays.has(p):
			arrays[p] = RegionPager.far_ground_arrays(design, p, rg._ring_cols)
		var pg: RegionPager.Page = rg.pages[p]
		var f := RegionPageField.new()
		f.setup_page(design, p, rg.seed_val, rg.use_native)
		pg.field = f
		rg._page_task(pg)
		var tops := _tops(arrays[p], p)
		var worst := INF
		var worst_at := Vector2.ZERO
		var sum := 0.0
		var per := int(RegionPager.FAR_CELL * F.INV_CELL)
		for cell: Vector2i in tops:
			var gap := INF
			for j in per:
				for i in per:
					gap = minf(gap, float(f.cell_h(cell.x * per + i, cell.y * per + j)) * F.CELL - _top_over(tops[cell], float(i) / float(per), float(j) / float(per), 1.0 / float(per)))
			if gap < worst:
				worst_at = Vector2(RegionGrid.page_rect(p).position) + (Vector2(cell) + Vector2(0.5, 0.5)) * RegionPager.FAR_CELL
			worst = minf(worst, gap)
			sum += gap
		pg.field = null
		pg.ready = false                     # or the pager would hand out the field it makes next while it is half made
		worst_all = minf(worst_all, worst)
		var info := Vector2(design._query_road_info(worst_at.x, worst_at.y).x, design._query_river_info(worst_at.x, worst_at.y).x)
		_ok(worst >= 0.0, "page %s: every far cell lies under each of the %d field cells it covers (the nearest comes within %.2f m, at (%.0f, %.0f), %.0f m from a road and %.0f m from the river; %.2f m under on average)" % [p, per * per, worst, worst_at.x, worst_at.y, info.x, info.y, sum / float(tops.size())])

	print("     over %d pages the nearest a far cell comes to the live ground above it is %.2f m" % [under_pages.size(), worst_all])

	# ---- far trees per quad
	at[0] = Vector3(300.0, 5.0, 0.0)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 420000:
		await process_frame
		var done := rg.far_trees_settled([at[0]] as Array[Vector3])
		for b: RegionPager.Block in rg._all_blocks:
			if RegionGrid.rect_distance(b.rect, at[0].x, at[0].z) < rg.load_m and b.state != RegionPager.LIVE:
				done = false
		if done:
			break
	if VoxelOverworld.Bank.Fine.on():
		await _fine_trees(rg, at[0])
	var quads := 0
	var trees_q := 0
	var trees_b := 0
	var range_bad := 0
	var checked := 0
	var block_far := 0
	var cams_checked := 0
	var cam_bad := 0
	var both := 0                        # middle and quad MultiMesh both drawn (the same mesh twice: no harm, two calls)
	for q: RegionPager.Quad in rg._quads:
		if q.state != RegionPager.LIVE:
			continue
		quads += 1
		var whole := {}                  # species -> the quad's MultiMesh
		var mids := {}                   # species -> [block MultiMeshes]
		for c in q.root.get_children():
			var mmi := c as MultiMeshInstance3D
			var nm := String(mmi.name)
			var sp := nm.substr(0, nm.find("_far"))
			if nm.ends_with("_far"):
				whole[sp] = mmi
			else:
				if not mids.has(sp):
					mids[sp] = []
				(mids[sp] as Array).append(mmi)
		for sp2: String in mids:
			var sum_mid := 0
			for m: MultiMeshInstance3D in mids[sp2]:
				sum_mid += m.multimesh.instance_count
			trees_q += sum_mid
			if whole.has(sp2):
				var w: MultiMeshInstance3D = whole[sp2]
				checked += 1
				if w.multimesh.instance_count != sum_mid:
					range_bad += 1
				var wc := _mm_box(w).get_center()
				var mcs: Array[Vector3] = []
				for m2: MultiMeshInstance3D in mids[sp2]:
					var mc := _mm_box(m2).get_center()
					mcs.append(mc)
					var d := mc.distance_to(wc)
					# No tree undrawn: the block's far trees end no nearer than the quad's begin, seen from anywhere.
					# None as two meshes: the quad's begin no nearer than a block's near trees end.
					if m2.visibility_range_end < w.visibility_range_begin + d or w.visibility_range_begin < VoxelOverworld.TREE_NEAR_M + d or m2.visibility_range_begin != VoxelOverworld.TREE_NEAR_M:
						range_bad += 1
					# far_tree_parent: the block's middle trees name the quad's MultiMesh as their visibility parent.
					if rg.far_tree_parent and m2.get_node_or_null(m2.visibility_parent) != w:
						range_bad += 1
				# The engine's rule from cameras all round (24 m apart, out to 720 m): a block's trees are drawn by exactly
				# one of its near MultiMesh (to TREE_NEAR_M of the block), its middle one (its own range, and with a
				# visibility parent only while the camera is nearer the quad's centre than the quad's begin) and the quad's.
				var qb := w.visibility_range_begin
				for gx in range(-30, 31):
					for gz in range(-30, 31):
						var cam := Vector3(wc.x + gx * 24.0, wc.y + 2.0, wc.z + gz * 24.0)
						var dq := cam.distance_to(wc)
						var far_on := dq >= qb
						for k in mcs.size():
							var m4: MultiMeshInstance3D = mids[sp2][k]
							var dm := cam.distance_to(mcs[k])
							var near_on := dm < VoxelOverworld.TREE_NEAR_M
							var mid_on := dm >= m4.visibility_range_begin and dm <= m4.visibility_range_end and (m4.visibility_parent.is_empty() or dq < qb)
							var on := int(near_on) + int(mid_on) + int(far_on)
							cams_checked += 1
							if on != 1 and not (mid_on and far_on and not rg.far_tree_parent):
								cam_bad += 1
							if mid_on and far_on:
								both += 1
			else:
				for m3: MultiMeshInstance3D in mids[sp2]:
					if (mids[sp2] as Array).size() != 1 or m3.visibility_range_end != 0.0:
						range_bad += 1
	for b2: RegionPager.Block in rg._all_blocks:
		if b2.state != RegionPager.LIVE or b2.root == null:
			continue
		var in_live_quad := false
		for q2: RegionPager.Quad in rg._quads:
			if q2.state == RegionPager.LIVE and q2.rect.encloses(b2.rect):
				in_live_quad = true
		for c2 in b2.root.get_children():
			if c2 is MultiMeshInstance3D and rg.overworld.bank.is_tree(String(c2.name)) and in_live_quad:
				trees_b += (c2 as MultiMeshInstance3D).multimesh.instance_count
			if c2 is MultiMeshInstance3D and String(c2.name).ends_with("_far"):
				block_far += 1
	# Quads reach as far as blocks or further, so the quads' trees are at least the live blocks' trees; the blocks of
	# live quads that are themselves live must be among them tree for tree. Count the quads' trees over live blocks.
	var trees_q_live := 0
	for q3: RegionPager.Quad in rg._quads:
		if q3.state != RegionPager.LIVE:
			continue
		for c3 in q3.root.get_children():
			var nm3 := String(c3.name)
			if nm3.ends_with("_far"):
				continue
			var bc := (c3 as Node3D).position
			var blk := rg.block_at(bc.x, bc.z)
			if blk != null and blk.state == RegionPager.LIVE:
				trees_q_live += (c3 as MultiMeshInstance3D).multimesh.instance_count
	if not VoxelOverworld.Bank.Fine.on():              # the voxel plants (REALM_FINE_FLORA=0): levels by block and quad
		_ok(quads > 0 and trees_q_live == trees_b and trees_b > 0, "round (300, 0): %d quads of far trees in %d ms (slowest job %.0f ms); over the live blocks they hold %d trees, the blocks' near MultiMeshes %d" % [
			quads, Time.get_ticks_msec() - t0, float(rg.far_stats.get("quad_ms_max", 0.0)), trees_q_live, trees_b])
		_ok(range_bad == 0 and checked > 0 and block_far == 0, "%d species-quads checked: the quad's MultiMesh holds its blocks' trees, begins after every block's near trees end and before any block's far trees end%s; no block keeps a far MultiMesh of its own (%d)" % [checked, ", and is their visibility parent" if rg.far_tree_parent else "", block_far])
		_ok(cam_bad == 0 and cams_checked > 0 and (both == 0 or not rg.far_tree_parent), "from %d camera-block-species cases round the live quads every tree is drawn as exactly one mesh (%d not); the middle and the quad's both drawn in %d (far_tree_parent %s)" % [cams_checked, cam_bad, both, rg.far_tree_parent])

	if VoxelOverworld.Bank.Fine.on():
		_feet(rg, design, "round (300, 0)")
		at[0] = Vector3(-600.0, 5.0, -315.0)               # the blighted land of seed 1: a wood seen over bare ground
		t0 = Time.get_ticks_msec()
		while not rg.far_trees_settled([at[0]] as Array[Vector3]) and Time.get_ticks_msec() - t0 < 180000:
			await process_frame
		_feet(rg, design, "round (-600, -315)")

	at[0] = Vector3(1.0e6, 5, 0)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000:
		await process_frame
		var left := rg._quads.filter(func(q4: RegionPager.Quad) -> bool: return q4.state != RegionPager.IDLE).size()
		if left == 0 and int(rg.stats["blocks_live"]) == 0 and rg._commit.is_empty():
			break
	_ok(rg._quads.filter(func(q5: RegionPager.Quad) -> bool: return q5.state != RegionPager.IDLE).is_empty(), "with nobody near, every quad is let go")
	vw.queue_free()
	await process_frame
	await process_frame
	OS.remove_logger(counter)
	_ok(counter.n == 0, "no error was printed (%d; first: %s)" % [counter.n, counter.first])
	print("REGION FAR: %s (%d checks)" % ["PASS" if fails == 0 else "%d FAILED" % fails, passes + fails])
	quit(0 if fails == 0 else 1)
