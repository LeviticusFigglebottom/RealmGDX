extends SceneTree
## Gates for a town's building variants (P1 perf, docs/prod/perf/README.md "Stage 4"):
##   V1 two sites with the same prefab draw instances of ONE mesh, each house at its own place with its own tint and wear;
##   V2 the coarse far mesh stands in the same box as the full one with a quarter of its triangles or fewer, and the two
##      hand over at one distance (never both, never neither);
##   V3 the collision and the lit panes of a variant are those of the batched way (REALM_NO_VARIANTS);
##   V4 the shared mesh goes when the last site that draws it does, and comes back whole;
##   V5 the pager's budgeted uploads give the same picture's data as uploads made at once.
##   V6 surfaces no site has asked for lately are held compressed and come back the same (RegionSites.pack_idle).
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
		for sc: Array in r["shared"]:
			var own := -1
			for i in kit.shared_steps(sc[0]):
				own = kit.add_shared(body, sc[0], sc[1], i, own)
	for o: int in body.get_shape_owners():
		for k in body.shape_owner_get_shape_count(o):
			for v2: Vector3 in (body.shape_owner_get_shape(o, k) as ConcavePolygonShape3D).get_faces():
				var w := body.shape_owner_get_transform(o) * v2
				box = AABB(w, Vector3.ZERO) if first else box.expand(w)
				first = false
			n += (body.shape_owner_get_shape(o, k) as ConcavePolygonShape3D).get_faces().size() / 3
	return [n, box.position.snappedf(0.01), box.end.snappedf(0.01)]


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
	_ok(is_equal_approx(near.visibility_range_end, far.visibility_range_begin) and near.visibility_range_end > 0.0 and far.visibility_range_end == 0.0,
		"V2 they hand over at %.0f m" % near.visibility_range_end)
	OS.set_environment("REALM_NO_VARIANTS", "1")
	var c := kit.build(s1, true, mat, glow)
	OS.unset_environment("REALM_NO_VARIANTS")
	_solid(kit, a)
	_solid(kit, b)
	var sa: StaticBody3D = a["body"]
	var sb: StaticBody3D = b["body"]
	_ok(sa.shape_owner_get_shape(sa.get_shape_owners()[0], 0) == sb.shape_owner_get_shape(sb.get_shape_owners()[1], 0), "V3 houses of one prefab refer to the same shapes")
	_ok(_layers(c["node"]).is_empty() and _solid(kit, c) == _solid(kit, a) and _glow_verts(c["node"]) == _glow_verts(a["node"]) and _glow_verts(a["node"]) > 0,
		"V3 batched, the same collision (%d triangles) and the same lit panes (%d vertices)" % [_solid(kit, a)[0], _glow_verts(a["node"])])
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
	_end()


func _end() -> void:
	print("TOWN VARIANTS: %s (%d/%d)" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(0 if fails == 0 else 1)
