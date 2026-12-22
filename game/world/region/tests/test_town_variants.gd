extends SceneTree
## Gates for a town's houses drawn for the whole place (RegionTown, HouseShell; docs/prod/perf/README.md "Town scale"):
##   T1 the houses of one prefab in two sites are instances of ONE mesh, each at its own plot with its own tint and wear;
##   T2 a house's shell is its outside voxel for voxel: from far off on every side the same picture (rays), with its rooms
##      gone from the mesh; the far form fills the same box with a fifth of the triangles;
##   T3 a player near a house gets it whole, once its mesh is loaded, and only that house; farther off the shell again;
##   T4 a site past FAR_M is drawn in the far form, one draw a prefab, never both forms, never neither;
##   T9 a site not live stands in its far form as soon as its prefab has grown, and no height field near it;
##   T5 the shadow mesh covers the same box as the houses and is seen by the shadow maps only;
##   T6 the houses' solid is that of the batched way (REALM_NO_VARIANTS), and houses of a prefab refer to the same shapes;
##   T7 with a budget nothing is uploaded in the build, and two sites upload a shared mesh once;
##   T8 surfaces no site has asked for lately are held compressed and come back the same (RegionSites.pack_idle).
## godot --headless --path game --script res://world/region/tests/test_town_variants.gd

const VoxelCraftT := preload("res://world/grammar/voxel_craft.gd")
const JobT := preload("res://world/grammar/voxel_craft_job.gd")

var fails := 0
var checks := 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _site(id: String, at: Vector2) -> Dictionary:
	var parts: Array = []
	for k in 2:
		parts.append({"id": "%s_b%d" % [id, k], "kind": "structure", "type": "cottage", "pos": at + Vector2(14.0 * k, 0.0), "rot": k, "seed": 9254, "y": 1.0,
			"style": {"culture": "hearthfolk", "biome": "lakeland", "wealth": 2, "look": {"walls": "whitewash", "roof": "shingle"}},
			"variant": 0, "tint": Color(0.97 + 0.04 * k, 1.0, 1.01), "wear": 0.25 + 0.5 * k})
	return {"id": id, "kind": "settlement", "pos": at, "half": Vector2(20, 10), "y": 1.0, "seed": 1, "parts": parts,
		"hedge": PackedVector2Array(), "posts": PackedVector2Array(), "dress": {"props": [], "chains": [], "smoke_p": 0.0}}


static func _tris(m: ArrayMesh) -> int:
	var n := 0
	for si in m.get_surface_count():
		n += m.surface_get_array_index_len(si) / 3
	return n


## [triangles, their box] of a site's whole solid: its own and its variants', as the pager stands them up.
static func _solid(kit: RegionSites, r: Dictionary) -> Array:
	var n := (r["faces"] as PackedVector3Array).size() / 3
	var box := AABB()
	var first := true
	for v: Vector3 in (r["faces"] as PackedVector3Array):
		box = AABB(v, Vector3.ZERO) if first else box.expand(v)
		first = false
	var body: StaticBody3D = r["body"]
	if body.get_shape_owners().is_empty():
		for pl: Array in r["places"]:
			while not kit.grow_shape(String(pl[0])):
				pass
			var next := 0
			while next >= 0:
				next = kit.set_down(body, String(pl[0]), pl[1], next)
	for o: int in body.get_shape_owners():
		for k in body.shape_owner_get_shape_count(o):
			for v2: Vector3 in (body.shape_owner_get_shape(o, k) as ConcavePolygonShape3D).get_faces():
				var w := body.shape_owner_get_transform(o) * v2
				box = AABB(w, Vector3.ZERO) if first else box.expand(w)
				first = false
			n += (body.shape_owner_get_shape(o, k) as ConcavePolygonShape3D).get_faces().size() / 3
	return [n, box.position.snappedf(0.01), box.end.snappedf(0.01)]


static func _kids(n: Node, prefix: String) -> Array:
	return n.get_children().filter(func(c: Node) -> bool: return String(c.name).begins_with(prefix) and not c.is_queued_for_deletion())


## The first solid voxel along every line of the volume from the six sides: [side, line] -> [depth, voxel].
static func _seen(vol: VoxelVolume) -> Dictionary:
	var sz := vol.get_size()
	var out := {}
	for y in range(0, sz.y, 3):
		for x in range(0, sz.x, 3):
			for back: bool in [false, true]:
				for k in sz.z:
					var id := vol.get_voxel(x, y, sz.z - 1 - k if back else k)
					if id != 0:
						out[[0, back, x, y]] = [k, id]
						break
		for z in range(0, sz.z, 3):
			for back2: bool in [false, true]:
				for k2 in sz.x:
					var id2 := vol.get_voxel(sz.x - 1 - k2 if back2 else k2, y, z)
					if id2 != 0:
						out[[1, back2, z, y]] = [k2, id2]
						break
	for x3 in range(0, sz.x, 3):
		for z3 in range(0, sz.z, 3):
			for k3 in sz.y:
				var id3 := vol.get_voxel(x3, sz.y - 1 - k3, z3)
				if id3 != 0:
					out[[2, false, x3, z3]] = [k3, id3]
					break
	return out


func _job(kit: RegionSites) -> RefCounted:
	var j: RefCounted = JobT.new()
	j.set("_src_hash", kit._src_hash)
	return j


func _until_far(town: RegionTown, at: Vector3, n: int) -> void:
	var t0 := Time.get_ticks_msec()
	while int(town.counts.get("far", 0)) < n and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
		town.refresh([at] as Array[Vector3])
	await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit := RegionSites.new()
	kit.shared_shapes = true
	var mat := StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	var s1 := _site("t1", Vector2.ZERO)
	var s2 := _site("t2", Vector2(60, 0))
	var a := kit.build(s1, true, mat, glow)
	var b := kit.build(s2, true, mat, glow)
	var key := RegionSites.part_key(s1["parts"][0])
	var town := RegionTown.new()
	root.add_child(town)
	town.setup(kit, mat, glow)
	town.add_site("t1", a["town"])
	town.add_site("t2", b["town"])
	town.refresh([Vector3(30, 0, 70)] as Array[Vector3])
	var sh := _kids(town, "TownShell")
	_ok(sh.size() == 1 and (sh[0] as MultiMeshInstance3D).multimesh.instance_count == 4 and _kids(town, "TownWhole").is_empty(), "T1 four houses of one prefab in two sites are one draw (%s)" % str(town.counts))
	if sh.is_empty():
		_end()
		return
	var mm := (sh[0] as MultiMeshInstance3D).multimesh
	var buf := mm.buffer                       # 20 floats a house: its 3x4 transform by rows, colour, custom data
	var placed := buf.size() == 80
	for k in 2:
		if not placed:
			break
		var p: Dictionary = s1["parts"][k]
		var o := k * 20
		var xf := Transform3D(Basis(Vector3(buf[o], buf[o + 4], buf[o + 8]), Vector3(buf[o + 1], buf[o + 5], buf[o + 9]), Vector3(buf[o + 2], buf[o + 6], buf[o + 10])),
			Vector3(buf[o + 3], buf[o + 7], buf[o + 11]))
		placed = xf.is_equal_approx(RegionSites.part_xf(p)) and is_equal_approx(buf[o + 16], float(p["wear"])) \
			and is_equal_approx(buf[o + 12], (p["tint"] as Color).r) and is_equal_approx(buf[o + 15], 1.0)
	_ok(placed, "T1 each house stands at its own plot with its own tint and wear, the sky term left alone")

	# T2
	var style: Dictionary = s1["parts"][0]["style"]
	var g: Dictionary = VoxelCraftT.new().grow_structure("cottage", 9254, style)
	var vol: VoxelVolume = g["vol"]
	var closed := HouseShell.closed(vol, func(v: VoxelVolume) -> void: JobT.palette_like(v, g, style))
	var va := _seen(vol)
	var vb := _seen(closed)
	var same := 0
	var dark := 0
	for ray: Array in va:
		if vb.get(ray) == va[ray]:
			same += 1
		elif int(vb[ray][1]) == HouseShell.FILL_ID:
			dark += 1
	var through := 0                           # lines that went clean through, in at one opening and out at another
	var odd := 0
	for ray2: Array in vb:
		if not va.has(ray2):
			through += 1
			odd += 0 if int(vb[ray2][1]) == HouseShell.FILL_ID else 1
	_ok(same + dark == va.size() and odd == 0 and (dark + through) * 20 < va.size(), "T2 from outside every line meets the same voxel (%d of %d), but %d that go in at an opening and end in the dark, and %d that went clean through" % [same, va.size(), dark, through])
	var whole := kit.whole_mesh(key, mat, glow)
	var full_t := _tris(whole)
	var shell_t := _tris(mm.mesh as ArrayMesh)
	var far_m := kit.town_far_mesh(key, mat)
	var far_t := _tris(far_m)
	_ok(shell_t * 10 < full_t * 7 and far_t * 5 < full_t, "T2 whole %d triangles, shell %d, far %d" % [full_t, shell_t, far_t])

	# T3
	var h1 := RegionSites.part_xf(s1["parts"][0]).origin
	var by := [h1 + Vector3(-6.0, 0, 6.0)] as Array[Vector3]
	town.refresh(by)
	var before: Dictionary = town.counts.duplicate()
	var t0 := Time.get_ticks_msec()
	while _kids(town, "TownWhole").is_empty() and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
		town.refresh(by)
	var wh := _kids(town, "TownWhole")
	_ok(int(before["whole"]) == 0 and int(before["shell"]) == 4, "T3 until its mesh is in, the near house is drawn as its shell")
	_ok(wh.size() == 1 and (wh[0] as MultiMeshInstance3D).multimesh.instance_count == int(town.counts["whole"]) and int(town.counts["whole"]) + int(town.counts["shell"]) == 4 and int(town.counts["whole"]) in [1, 2]
			and _tris((wh[0] as MultiMeshInstance3D).multimesh.mesh as ArrayMesh) == full_t, "T3 then it is whole, the others stay shells (%s)" % str(town.counts))
	await process_frame
	town.refresh([Vector3(30, 0, 70)] as Array[Vector3])
	await process_frame
	_ok(int(town.counts["whole"]) == 0 and _kids(town, "TownWhole").is_empty(), "T3 farther off it is a shell again")

	# T4
	var pan := (a["node"] as Node).get_node_or_null(^"Dress") as MeshInstance3D      # with the lamps' glow
	_ok(pan != null and range((pan.mesh as ArrayMesh).get_surface_count()).any(func(i: int) -> bool: return (pan.mesh as ArrayMesh).surface_get_material(i) == glow) and _kids(town, "TownFar").is_empty(), "T4 near: the panes are lit with the site's lamps, no far form held")
	town.refresh([Vector3(-180, 0, 0)] as Array[Vector3])
	_ok(int(town.counts["shell"]) == 4, "T4 past %.0f m, until the far form is in, a live site is still its shells" % RegionTown.FAR_M)
	await _until_far(town, Vector3(-180, 0, 0), 4)
	var fars := _kids(town, "TownFar")
	_ok(int(town.counts["far"]) == 4 and _kids(town, "TownShell").is_empty() and fars.size() == 1 and far_m.get_surface_count() == 1, "T4 then all in the far form, one draw, panes and all (%s)" % str(town.counts))
	town.refresh([Vector3(-100, 0, 0)] as Array[Vector3])
	await process_frame
	_ok(int(town.counts["far"]) == 2 and int(town.counts["shell"]) == 2, "T4 between them each site for itself (%s)" % str(town.counts))
	town.refresh([Vector3(-180, 0, 0), Vector3(30, 0, 70)] as Array[Vector3])
	_ok(int(town.counts["far"]) == 0, "T4 two players: the nearer one decides")
	town._far[key]["used"] = -RegionTown.LET_GO_MS
	town.refresh([Vector3(30, 0, 40)] as Array[Vector3])
	_ok(town._far.is_empty(), "T4 long near again: the far form is let go")

	# T9 a town not live: its houses stand in their far form as soon as their prefab has grown, never a height field near
	var kit2 := RegionSites.new()
	var early := RegionTown.new()
	root.add_child(early)
	early.setup(kit2, mat, glow)
	early.expect("t1", RegionSites.town_items(s1))
	early.refresh([Vector3(-900, 0, 0)] as Array[Vector3])
	_ok(not early.covers("t1") and int(early.counts["wanted"]) == 0, "T9 from 900 m the height field stands for it")
	early.refresh([Vector3(-RegionTown.NO_FIELD_M - 20.0, 0, 0)] as Array[Vector3])
	_ok(not early.covers("t1") and int(early.counts["wanted"]) == 2, "T9 from %.0f m its far forms are asked for, the height field stands until they are in" % (RegionTown.NO_FIELD_M + 20.0))
	early.refresh([Vector3(-200, 0, 0)] as Array[Vector3])
	_ok(not early.stands_round(-20.0, 0.0, 130.0) and early.stands_round(-900.0, 0.0, 130.0), "T9 a traveller bound for it is still held, one bound elsewhere is not")
	_ok(early.covers("t1") and early.cover_changed and _kids(early, "Town").is_empty(), "T9 from 200 m, its prefab still growing: nothing at all, no height field")
	kit2.build(s1, true, mat, glow)                         # grows it, as the pager's grower does
	kit2.mark_key_ready(key)
	early.note_ready()
	await _until_far(early, Vector3(-200, 0, 0), 2)
	_ok(int(early.counts["far"]) == 2 and _kids(early, "TownFar").size() == 1, "T9 grown: both its houses stand there, no block or site live (%s)" % str(early.counts))
	_ok(early.stands_round(-20.0, 0.0, 130.0), "T9 now he may be set down")
	early.refresh([Vector3(-20, 0, 0)] as Array[Vector3])
	_ok(int(early.counts["far"]) == 2, "T9 and at 20 m too, until the site is live")
	early.add_site("t1", kit2.build(s1, true, mat, glow)["town"])
	early.refresh([Vector3(-60, 0, 0)] as Array[Vector3])
	await process_frame
	_ok(int(early.counts["shell"]) == 2 and _kids(early, "TownFar").is_empty() and early.covers("t1"), "T9 live: its shells in the same look, the far form gone")
	early.drop_site("t1")
	early.refresh([Vector3(-60, 0, 0)] as Array[Vector3])
	_ok(early.covers("t1") and int(early.counts["shell"]) == 0 and int(early.counts["far"]) + int(early.counts["wanted"]) == 2, "T9 let go again: back to the far form")
	early.free()

	# T5
	var shn := (a["node"] as Node).get_node(^"ShadowShell") as MeshInstance3D
	var sb := shn.mesh.get_aabb()
	var hb := AABB()
	for it: Array in a["town"]["items"]:
		var one := (it[1] as Transform3D) * far_m.get_aabb()
		hb = hb.merge(one) if hb.has_volume() else one
	_ok(shn.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and hb.grow(0.05).encloses(sb) and sb.grow(0.4).encloses(hb) and (sh.is_empty() or mm.instance_count >= 0),
		"T5 the shadow mesh stands where the houses do, %d triangles for two" % _tris(shn.mesh as ArrayMesh))

	# T6
	OS.set_environment("REALM_NO_VARIANTS", "1")
	var c := kit.build(s1, true, mat, glow)
	OS.unset_environment("REALM_NO_VARIANTS")
	_ok((c["town"] as Dictionary).is_empty() and _solid(kit, c) == _solid(kit, a), "T6 batched, the same collision (%d triangles)" % _solid(kit, a)[0])
	_solid(kit, b)
	var ba: StaticBody3D = a["body"]
	var bb: StaticBody3D = b["body"]
	var in_b: Array = []
	for ob: int in bb.get_shape_owners():
		for kb in bb.shape_owner_get_shape_count(ob):
			in_b.append(bb.shape_owner_get_shape(ob, kb))
	_ok(in_b.has(ba.shape_owner_get_shape(ba.get_shape_owners()[0], 0)), "T6 houses of one prefab refer to the same shapes")

	# T10 a house grown once is read whole the next time: the same surfaces, forms, solid and lights
	kit.mark_key_ready(key)
	kit.pack_idle(0)
	var kit3 := RegionSites.new()
	kit3.shared_shapes = true
	var t10 := Time.get_ticks_usec()
	var pf3 := kit3.prefab(s1["parts"][0])
	var ms3 := (Time.get_ticks_usec() - t10) / 1000.0
	kit3.mark_key_ready(key)
	var alike := true
	for zk: String in [key, key + "|shell", key + "|coarse", key + "|shade"]:
		alike = alike and var_to_bytes(kit3._surfaces(zk)) == var_to_bytes(kit._surfaces(zk)) and not kit3._surfaces(zk).is_empty()
	var d3 := kit3.build(s1, true, mat, glow)
	_ok(alike and pf3.get("col") == (kit._prefabs[key] as Dictionary).get("col") and str(pf3.get("lights")) == str((kit._prefabs[key] as Dictionary).get("lights"))
		and _solid(kit3, d3) == _solid(kit, a) and (d3["node"] as Node).get_child_count() == (a["node"] as Node).get_child_count(), "T10 grown once, read whole the next time (%.0f ms for %.0f)" % [ms3, float(kit.grow_ms[key])])
	var path := kit._town_path(_job(kit), key)
	var file_was := FileAccess.get_file_as_bytes(path)
	var fw := FileAccess.open(path, FileAccess.WRITE)
	fw.store_buffer(file_was.slice(0, file_was.size() / 2))
	fw.close()
	_ok(RegionSites._town_read(path).is_empty() and file_was.size() > 1000, "T10 a file cut short is not read (%d KB whole)" % (file_was.size() / 1024))
	DirAccess.remove_absolute(path)
	(d3["node"] as Node).free()
	(d3["body"] as Node).free()

	town.free()
	mm = null
	sh = []
	wh = []
	for r: Dictionary in [a, b, c]:
		(r["node"] as Node).free()
		(r["body"] as Node).free()
		r.clear()
	await process_frame

	# T7
	var ups: Array = []
	var d := kit.build(s1, true, mat, glow, true, ups)
	var e := kit.build(s2, true, mat, glow, true, ups)
	var m0: ArrayMesh = (d["town"]["shells"] as Array)[0]
	_ok(not ups.is_empty() and m0.get_surface_count() == 0 and m0 == (e["town"]["shells"] as Array)[0], "T7 with a budget nothing is uploaded in the build (%d uploads pending), and both sites wait for one mesh" % ups.size())
	for up: Array in ups:
		RegionPager.upload(up)
	_ok(m0.get_surface_count() == 1 and _tris(m0) == shell_t, "T7 it is filled once, whole")

	# T8
	var kept: Array = kit._surface_arrays(key).duplicate(true)
	kit._ready[key] = true
	var put := kit.pack_idle(0)
	var gone: bool = not kit._surfs.has(key)
	var full_b := 0
	var zip_b := 0
	for sf: Array in kit._zipped.get(key, []):
		for v3: Variant in (sf[0] as Array):
			if v3 is Array:
				full_b += int(v3[1])
				zip_b += (v3[2] as PackedByteArray).size()
	var t6 := Time.get_ticks_usec()
	var again: Array = kit._surface_arrays(key)
	_ok(put >= 4 and gone and again == kept and zip_b * 4 < full_b, "T8 idle surfaces are held compressed (%.1f MB as %.1f MB) and come back the same in %.0f ms" % [full_b / 1048576.0, zip_b / 1048576.0,
		(Time.get_ticks_usec() - t6) / 1000.0])
	for r2: Dictionary in [d, e]:
		(r2["node"] as Node).free()
		(r2["body"] as Node).free()
	_end()


func _end() -> void:
	print("TOWN VARIANTS: %s (%d/%d)" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(0 if fails == 0 else 1)
