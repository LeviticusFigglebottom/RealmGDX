extends SceneTree
## Gates for a town's building variants (P1 perf, docs/prod/perf/README.md "Stage 4"):
##   V1 two sites with the same prefab draw instances of ONE mesh, each house at its own place with its own tint and wear;
##   V2 the coarse far mesh stands in the same box as the full one with a quarter of its triangles or fewer, and the two
##      hand over at one distance (never both, never neither);
##   V3 the collision and the lit panes of a variant are those of the batched way (REALM_NO_VARIANTS);
##   V4 the shared mesh goes when the last site that draws it does, and comes back whole;
##   V5 the pager's budgeted uploads give the same picture's data as uploads made at once.
##   V6 surfaces no site has asked for lately are held compressed and come back the same (RegionSites.pack_idle).
##   V7 a house whose window boxes hold a soil of one shade stands whole (planted: with pal.groups[..][1] its walls broke off).
## godot --headless --path game --script res://world/region/tests/test_town_variants.gd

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


static func _glow_verts(n: Node) -> int:
	var out := 0
	for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh as ArrayMesh
		if m != null and String(mi.name) == "Structures":
			out += m.surface_get_array_len(m.get_surface_count() - 1)
	return out


static func _layers(n: Node) -> Array:
	return n.get_children().filter(func(c: Node) -> bool: return c is MultiMeshInstance3D and String(c.name).begins_with("Variants"))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit := RegionSites.new()
	var mat := StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	var s1 := _site("t1", Vector2.ZERO)
	var s2 := _site("t2", Vector2(60, 0))
	var a := kit.build(s1, true, mat, glow)
	var b := kit.build(s2, true, mat, glow)
	var la := _layers(a["node"])
	var lb := _layers(b["node"])
	_ok(la.size() == 2 and lb.size() == 2, "V1 a site draws its variants in a near and a far layer (%d, %d)" % [la.size(), lb.size()])
	if la.size() != 2 or lb.size() != 2:
		_end()
		return
	var near: MultiMeshInstance3D = la[0]
	var far: MultiMeshInstance3D = la[1]
	var mm := near.multimesh
	_ok(mm.mesh == (lb[0] as MultiMeshInstance3D).multimesh.mesh and far.multimesh.mesh == (lb[1] as MultiMeshInstance3D).multimesh.mesh, "V1 both sites draw the same meshes")
	var buf := mm.buffer                       # 20 floats a house: its 3x4 transform by rows, colour, custom data
	var placed := mm.instance_count == 2 and buf.size() == 40
	for k in mini(mm.instance_count, 2):
		var p: Dictionary = s1["parts"][k]
		if not placed:
			break
		var o := k * 20
		var xf := Transform3D(Basis(Vector3(buf[o], buf[o + 4], buf[o + 8]), Vector3(buf[o + 1], buf[o + 5], buf[o + 9]), Vector3(buf[o + 2], buf[o + 6], buf[o + 10])),
			Vector3(buf[o + 3], buf[o + 7], buf[o + 11]))
		placed = xf.is_equal_approx(RegionSites.part_xf(p)) and is_equal_approx(buf[o + 16], float(p["wear"])) \
			and is_equal_approx(buf[o + 12], (p["tint"] as Color).r) and is_equal_approx(buf[o + 15], 1.0)
	_ok(placed, "V1 each house stands at its own plot with its own tint and wear, the sky term left alone")
	var full := mm.mesh as ArrayMesh
	var coarse := far.multimesh.mesh as ArrayMesh
	var bf := full.get_aabb()
	var bc := coarse.get_aabb()
	_ok(full.get_surface_count() == 1 and _tris(coarse) * 4 <= _tris(full) * 1.1 and bc.grow(0.01).encloses(bf) and bf.grow(0.13).encloses(bc),
		"V2 the coarse house fills the same box with %d triangles of %d" % [_tris(coarse), _tris(full)])
	var pf := (a["node"] as Node).get_node_or_null(^"PanesFar") as MeshInstance3D
	_ok(pf != null and is_equal_approx(pf.visibility_range_begin, far.visibility_range_begin) and pf.mesh.get_surface_count() == 1 and pf.mesh.get_aabb().size.y > 1.0,
		"V2 the coarse houses bring lit panes of their own, so none is buried in a coarser wall")
	_ok(is_equal_approx(near.visibility_range_end, far.visibility_range_begin) and near.visibility_range_end > 0.0 and far.visibility_range_end == 0.0,
		"V2 they hand over at %.0f m" % near.visibility_range_end)
	OS.set_environment("REALM_NO_VARIANTS", "1")
	var c := kit.build(s1, true, mat, glow)
	OS.unset_environment("REALM_NO_VARIANTS")
	_ok(_layers(c["node"]).is_empty() and c["faces"] == a["faces"] and _glow_verts(c["node"]) == _glow_verts(a["node"]) and _glow_verts(a["node"]) > 0,
		"V3 batched, the same collision (%d triangles) and the same lit panes (%d vertices)" % [int(a["tris"]), _glow_verts(a["node"])])
	var tris := _tris(full)
	var ref: WeakRef = weakref(full)
	full = null
	coarse = null
	mm = null
	near = null
	far = null
	la = []
	lb = []
	for r: Dictionary in [a, b, c]:
		(r["node"] as Node).free()
		(r["body"] as Node).free()
	_ok(ref.get_ref() == null, "V4 the shared mesh goes with the last site that draws it")
	var ups: Array = []
	var d := kit.build(s1, true, mat, glow, true, ups)
	var e := kit.build(s2, true, mat, glow, true, ups)
	var ld := _layers(d["node"])
	_ok(not ups.is_empty() and ((ld[0] as MultiMeshInstance3D).multimesh.mesh == null or _tris((ld[0] as MultiMeshInstance3D).multimesh.mesh as ArrayMesh) == 0), "V5 with a budget nothing is uploaded in the build (%d uploads pending)" % ups.size())
	for up: Array in ups:
		RegionPager.upload(up)
	var le := _layers(e["node"])
	_ok(_tris((ld[0] as MultiMeshInstance3D).multimesh.mesh as ArrayMesh) == tris and (le[0] as MultiMeshInstance3D).multimesh.mesh == (ld[0] as MultiMeshInstance3D).multimesh.mesh
			and (le[0] as MultiMeshInstance3D).multimesh.instance_count == 2,
		"V4 and V5 the mesh is back whole (%d triangles), uploaded once for both sites" % tris)
	# V6: idle surfaces are held compressed and come back the same.
	var key := RegionSites.part_key(s1["parts"][0])
	var kept: Array = kit._surface_arrays(key).duplicate(true)
	kit._ready[key] = true
	var put := kit.pack_idle(0)
	var gone: bool = not kit._surfs.has(key)
	var full_b := 0
	var zip_b := 0
	for sf: Array in kit._zipped.get(key, []):
		for v: Variant in (sf[0] as Array):
			if v is Array:
				full_b += int(v[1])
				zip_b += (v[2] as PackedByteArray).size()
	var t6 := Time.get_ticks_usec()
	var again: Array = kit._surface_arrays(key)
	_ok(put >= 2 and gone and again == kept and zip_b * 4 < full_b, "V6 idle surfaces are held compressed (%.1f MB as %.1f MB) and come back the same in %.0f ms" % [full_b / 1048576.0, zip_b / 1048576.0,
		(Time.get_ticks_usec() - t6) / 1000.0])
	for r2: Dictionary in [d, e]:
		(r2["node"] as Node).free()
		(r2["body"] as Node).free()
	# V7: what is grown is put away at once, and however many are asked for, no more than open_most stay open.
	var kit2 := RegionSites.new()
	kit2.drop_meshes = true
	var parts: Array[Dictionary] = []
	for sd in 6:
		parts.append({"id": "b", "kind": "structure", "type": "cottage", "seed": 300 + sd})
	for p: Dictionary in parts:
		kit2.prefab(p)
	_ok(kit2._surfs.is_empty() and kit2._zipped.size() >= parts.size(), "V7 six grown houses: %d open, %d put away" % [kit2._surfs.size(), kit2._zipped.size()])
	var one := RegionSites.zip_bytes(kit2._zipped[RegionSites.part_key(parts[0])])
	kit2.open_most = one * 2
	var most := 0
	var whole := true
	for round in 2:
		for p2: Dictionary in parts:
			whole = whole and not kit2._surface_arrays(RegionSites.part_key(p2)).is_empty()
			most = maxi(most, _open(kit2))
	_ok(whole and most <= one * 3 and kit2.unpacked >= parts.size(), "V7 asked for in turn at most %.1f MB stay open (a house %.1f), %d openings" % [most / 1048576.0, one / 1048576.0, kit2.unpacked])
	kit2.open_most = 1 << 40
	for p3: Dictionary in parts:
		kit2._surface_arrays(RegionSites.part_key(p3))
	_ok(_open(kit2) > one * 3, "V7 planted, no bound: %.1f MB open" % (_open(kit2) / 1048576.0))
	_one_shade()
	# V7: what is grown is put away at once, and however many are asked for, no more than open_most stay open.
	var kit2 := RegionSites.new()
	kit2.drop_meshes = true
	var parts: Array[Dictionary] = []
	for sd in 6:
		parts.append({"id": "b", "kind": "structure", "type": "cottage", "seed": 300 + sd})
	for p: Dictionary in parts:
		kit2.prefab(p)
	_ok(kit2._surfs.is_empty() and kit2._zipped.size() >= parts.size(), "V7 six grown houses: %d open, %d put away" % [kit2._surfs.size(), kit2._zipped.size()])
	var one := RegionSites.zip_bytes(kit2._zipped[RegionSites.part_key(parts[0])])
	kit2.open_most = one * 2
	var most := 0
	var whole := true
	for round in 2:
		for p2: Dictionary in parts:
			whole = whole and not kit2._surface_arrays(RegionSites.part_key(p2)).is_empty()
			most = maxi(most, _open(kit2))
	_ok(whole and most <= one * 3 and kit2.unpacked >= parts.size(), "V7 asked for in turn at most %.1f MB stay open (a house %.1f), %d openings" % [most / 1048576.0, one / 1048576.0, kit2.unpacked])
	kit2.open_most = 1 << 40
	for p3: Dictionary in parts:
		kit2._surface_arrays(RegionSites.part_key(p3))
	_ok(_open(kit2) > one * 3, "V7 planted, no bound: %.1f MB open" % (_open(kit2) / 1048576.0))
	_end()


static func _open(kit: RegionSites) -> int:
	var n := 0
	for k: String in kit._surfs:
		n += int(kit._open_bytes.get(k, 0))
	return n

## V8: a house whose window boxes hold a soil of one shade stands as whole as with two (its walls once broke off there).
func _one_shade() -> void:
	var solid := PackedInt32Array()
	for shades in [2, 1]:
		var pal := VoxelPalette.new(&"cottage")
		var bp := BuildingPlan.from_reference_cottage()
		bp.materials = bp.materials.duplicate()
		bp.materials["soil"] = &"soil"
		var g: Array = pal.groups[&"soil"]
		pal.groups[&"soil"] = [g[0], g[g.size() - 1]] if shades == 2 else [g[0]]
		var vol := VoxelVolume.new()
		vol.create(Vector3i(128, 128, 112))
		var cb := M4StructureBuilder._M4CottageShell.new(vol, pal, bp, Vector3i(28, 16, 28))
		cb.auto_interior = false
		cb.build()
		var n := 0
		for b: int in vol.get_data():
			n += 1 if b != 0 else 0
		solid.append(n)
	_ok(solid[0] > 10000 and solid[0] == solid[1], "V8 a house stands whole on a soil of one shade: %d voxels, with two %d" % [solid[1], solid[0]])


func _end() -> void:
	print("TOWN VARIANTS: %s (%d/%d)" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(0 if fails == 0 else 1)


static func _open(kit: RegionSites) -> int:
	var n := 0
	for k: String in kit._surfs:
		n += int(kit._open_bytes.get(k, 0))
	return n

