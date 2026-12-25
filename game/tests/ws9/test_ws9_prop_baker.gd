extends SceneTree
## Headless verification: world/prop_baker.gd (WS9) merges box props into one mesh without changing what is drawn.
##
##   godot --headless --path game --script res://tests/ws9/test_ws9_prop_baker.gd
##
## Checks: the merged mesh keeps every triangle at the same place (vertex positions and the bounding box), every box
## keeps its colour (sRGB vertex colour equals the authored albedo), roughness, metallic, specular and emission; a
## pivot a script turns keeps its own mesh; `keep` and anything that is not plainly bakeable stay as they were;
## shadow settings and render layers split groups; mirrored boxes keep their winding; no orphan nodes. Deterministic.

const PropBakerT := preload("res://world/prop_baker.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _ok(tag: String, cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, msg])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, msg])
		print("  [FAIL][%s] %s" % [tag, msg])


static func _mat(col: Color, rough := 0.88, metal := 0.0, emit_e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_e
	return m


static func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = sz
	mi.mesh = bx
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


## World-space triangles of every MeshInstance3D under `n`, as sorted strings (snapped), for an exact comparison.
static func _triangles(n: Node3D) -> PackedStringArray:
	var out := PackedStringArray()
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := _to_root(n, mi)
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size(), 3):
				var pts: Array[String] = []
				for k in 3:
					var p: Vector3 = (xf * v[ix[t + k]]).snapped(Vector3.ONE * 0.0001)
					pts.append("%.4f,%.4f,%.4f" % [p.x, p.y, p.z])
				pts.sort()
				out.append("|".join(pts))
	out.sort()
	return out


static func _to_root(root: Node3D, n: Node3D) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent()
	while p != null and p != root:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


static func _meshes(n: Node) -> int:
	return n.find_children("*", "MeshInstance3D", true, false).size()


func _run() -> void:
	print("== test_ws9_prop_baker ==")
	var orphans0 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# 1. A static stall: 6 boxes in 3 materials, one nested under a plain Node3D, one rotated, one mirrored.
	var oak := _mat(Color("#6b4a2b"), 0.9)
	var brass := _mat(Color("#b08d3c"), 0.35, 0.8)
	var ember := _mat(Color("#ff8a2a"), 0.4, 0.0, 2.5)
	brass.metallic_specular = 0.7
	var stall := Node3D.new()
	stall.position = Vector3(3, 0, -2)
	stall.rotation_degrees = Vector3(0, 30, 0)
	_box(stall, Vector3(1, 0.1, 1), Vector3(0, 0.5, 0), oak)
	_box(stall, Vector3(0.1, 1, 0.1), Vector3(0.45, 0, 0.45), oak, Vector3(0, 0, 12))
	_box(stall, Vector3(0.2, 0.2, 0.2), Vector3(0, 0.7, 0), brass)
	var sub := Node3D.new()
	sub.position = Vector3(0, 1, 0)
	sub.rotation_degrees = Vector3(10, 0, 0)
	stall.add_child(sub)
	_box(sub, Vector3(0.3, 0.05, 0.3), Vector3(0, 0.1, 0), ember)
	var mirrored := _box(sub, Vector3(0.2, 0.3, 0.1), Vector3(0.2, 0, 0), oak)
	mirrored.scale = Vector3(-1, 1, 1)
	var label := Label3D.new()
	label.text = "Stall"
	stall.add_child(label)
	var light := OmniLight3D.new()
	stall.add_child(light)
	root.add_child(stall)
	var tri_before := _triangles(stall)
	var meshes_before := _meshes(stall)
	var st: Dictionary = PropBakerT.bake(stall, [], true)
	var tri_after := _triangles(stall)
	_ok("flatten", _meshes(stall) == 1 and int(st["merged"]) == 5 and int(st["groups"]) == 1,
		"5 boxes (one nested, one mirrored) -> 1 mesh (was %d, now %d, stats %s)" % [meshes_before, _meshes(stall), str(st)])
	_ok("geometry", tri_before == tri_after, "the same %d triangles at the same places after the bake" % tri_after.size())
	_ok("label_light", is_instance_valid(label) and label.get_parent() == stall and is_instance_valid(light),
		"the Label3D and the light are left as they are")
	var baked := stall.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_ok("one_material", baked.mesh.get_surface_count() == 1 and baked.mesh.surface_get_material(0) == PropBakerT.material(),
		"one surface with the shared baked material")
	var arr := baked.mesh.surface_get_arrays(0)
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var cust: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var seen := {}
	for i in cols.size():
		var key := "%s|%.3f|%.3f|%.3f|%.3f" % [cols[i].to_html(false), uvs[i].x, uvs[i].y, cust[i * 4 + 3], cust[i * 4] + cust[i * 4 + 1] + cust[i * 4 + 2]]
		seen[key] = true
	var e_lin := Color("#ff8a2a").srgb_to_linear()
	var want := {
		"%s|%.3f|%.3f|%.3f|%.3f" % [Color("#6b4a2b").to_html(false), 0.9, 0.0, 0.5, 0.0]: true,
		"%s|%.3f|%.3f|%.3f|%.3f" % [Color("#b08d3c").to_html(false), 0.35, 0.8, 0.7, 0.0]: true,
		"%s|%.3f|%.3f|%.3f|%.3f" % [Color("#ff8a2a").to_html(false), 0.4, 0.0, 0.5, (e_lin.r + e_lin.g + e_lin.b) * 2.5]: true,
	}
	_ok("materials", seen.size() == 3 and want.keys().all(func(k: String) -> bool: return seen.has(k)),
		"every box keeps its authored albedo (sRGB), roughness, metallic, specular and emission: %s" % str(seen.keys()))
	# Winding: every merged triangle's geometric normal agrees with its vertex normals (front faces stay front).
	var mv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var mn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var mi_idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var wrong := 0
	for t in range(0, mi_idx.size(), 3):
		var a := mv[mi_idx[t]]
		var gn := (mv[mi_idx[t + 1]] - a).cross(mv[mi_idx[t + 2]] - a)
		# Godot's front faces wind clockwise seen from the front: the cross product points into the mesh.
		if gn.length() > 1e-9 and gn.dot(mn[mi_idx[t]]) > 0.0:
			wrong += 1
	_ok("winding", wrong == 0, "every triangle (mirrored box included) keeps Godot's clockwise front-face winding (%d wrong)" % wrong)
	root.remove_child(stall)
	stall.free()

	# 2. An actor: a scripted walk cycle turns two leg pivots; each pivot keeps its own mesh and still moves.
	var actor := Node3D.new()
	_box(actor, Vector3(0.4, 0.5, 0.25), Vector3(0, 1.0, 0), oak)
	_box(actor, Vector3(0.25, 0.25, 0.25), Vector3(0, 1.4, 0), brass)
	var legs: Array[Node3D] = []
	for sx: float in [-0.1, 0.1]:
		var leg := Node3D.new()
		leg.position = Vector3(sx, 0.75, 0)
		actor.add_child(leg)
		_box(leg, Vector3(0.1, 0.4, 0.1), Vector3(0, -0.2, 0), oak)
		_box(leg, Vector3(0.12, 0.06, 0.16), Vector3(0, -0.42, 0.03), brass)
		legs.append(leg)
	root.add_child(actor)
	var ast: Dictionary = PropBakerT.bake(actor)
	var leg_ok := true
	for leg in legs:
		leg_ok = leg_ok and is_instance_valid(leg) and leg.get_parent() == actor and _meshes(leg) == 1
	_ok("pivots", leg_ok and _meshes(actor) == 3 and int(ast["groups"]) == 3,
		"body and each leg pivot bake separately (3 meshes from 6 boxes; stats %s)" % str(ast))
	legs[0].rotation.x = 0.4
	var leg_mesh := legs[0].get_child(0) as MeshInstance3D
	var leg_c := leg_mesh.global_transform * leg_mesh.get_aabb().get_center()
	_ok("pivot_moves", absf(leg_c.z) > 0.05, "turning a leg pivot still swings its baked mesh (centre z %.3f)" % leg_c.z)
	root.remove_child(actor)
	actor.free()

	# 3. What must not bake: `keep`, transparent, textured, shadow and layer splits, scripted subtrees.
	var mix := Node3D.new()
	var kept_leaf := _box(mix, Vector3.ONE, Vector3.ZERO, oak)
	_box(mix, Vector3.ONE, Vector3(1, 0, 0), oak)
	_box(mix, Vector3.ONE, Vector3(2, 0, 0), oak)
	var glass := _mat(Color(0.8, 0.9, 1.0, 0.4))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var glass_mi := _box(mix, Vector3.ONE, Vector3(3, 0, 0), glass)
	var unshaded := _mat(Color.RED)
	unshaded.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var unshaded_mi := _box(mix, Vector3.ONE, Vector3(4, 0, 0), unshaded)
	var rim := _mat(Color.GREEN)
	rim.rim_enabled = true
	var rim_mi := _box(mix, Vector3.ONE, Vector3(5, 0, 0), rim)
	var noshadow_a := _box(mix, Vector3.ONE, Vector3(6, 0, 0), oak)
	var noshadow_b := _box(mix, Vector3.ONE, Vector3(7, 0, 0), brass)
	noshadow_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	noshadow_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var layer_mi := _box(mix, Vector3.ONE, Vector3(8, 0, 0), oak)
	layer_mi.layers = 2
	var scripted := Node3D.new()
	var gs := GDScript.new()
	gs.source_code = "extends Node3D\n"
	gs.reload()
	scripted.set_script(gs)
	mix.add_child(scripted)
	var under_script_a := _box(scripted, Vector3.ONE, Vector3(9, 0, 0), oak)
	var under_script_b := _box(scripted, Vector3.ONE, Vector3(10, 0, 0), oak)
	root.add_child(mix)
	var mst: Dictionary = PropBakerT.bake(mix, [kept_leaf], true)
	_ok("keep", is_instance_valid(kept_leaf) and kept_leaf.get_parent() == mix, "a leaf in `keep` stays as it is")
	_ok("not_bakeable", is_instance_valid(glass_mi) and is_instance_valid(unshaded_mi) and is_instance_valid(rim_mi),
		"transparent, unshaded and rim-lit materials are left alone")
	_ok("scripted", is_instance_valid(under_script_a) and is_instance_valid(under_script_b),
		"boxes under a scripted node are its own and are left alone")
	_ok("layer_single", is_instance_valid(layer_mi), "a lone box on another render layer is left as it is (nothing to merge)")
	var shadow_off := 0
	for c: Node in mix.get_children():
		if c is MeshInstance3D and c.has_meta(&"baked_parts") and (c as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadow_off += 1
	_ok("shadow_split", int(mst["groups"]) == 2 and shadow_off == 1,
		"shadow casters and non-casters bake into separate meshes, each keeping its setting (stats %s)" % str(mst))
	root.remove_child(mix)
	mix.free()

	# 4. bake_owned: what the building script holds in its variables stays safe.
	var holder_src := GDScript.new()
	holder_src.source_code = "extends RefCounted\nvar lid: Node3D\nvar flame: MeshInstance3D\nvar parts := {}\n"
	holder_src.reload()
	var holder: RefCounted = holder_src.new()
	var chest := Node3D.new()
	_box(chest, Vector3(1, 0.5, 0.6), Vector3(0, 0.25, 0), oak)
	_box(chest, Vector3(1.02, 0.06, 0.62), Vector3(0, 0.1, 0), brass)
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.5, -0.3)
	chest.add_child(lid)
	_box(lid, Vector3(1, 0.12, 0.6), Vector3(0, 0.06, 0.3), oak)
	_box(lid, Vector3(0.1, 0.1, 0.1), Vector3(0, 0.06, 0.6), brass)
	var flame := _box(chest, Vector3(0.1, 0.2, 0.1), Vector3(0.6, 0.6, 0), ember)
	var glow_mat := _mat(Color("#ffd27a"), 0.3, 0.0, 1.5)
	var glow_a := _box(chest, Vector3(0.1, 0.1, 0.1), Vector3(-0.6, 0.6, 0), glow_mat)
	var glow_b := _box(chest, Vector3(0.1, 0.1, 0.1), Vector3(-0.7, 0.6, 0), glow_mat)
	holder.set("lid", lid)
	holder.set("flame", flame)
	holder.set("parts", {"glow": {"mat": glow_mat}})
	root.add_child(chest)
	var ost: Dictionary = PropBakerT.bake_owned(chest, holder, true)
	_ok("owned_pivot", is_instance_valid(lid) and lid.get_parent() == chest and _meshes(lid) == 1,
		"a held pivot is not flattened away: the lid keeps its own baked mesh and can still open")
	_ok("owned_mesh", is_instance_valid(flame) and flame.get_parent() == chest, "a held mesh is left as it is")
	_ok("owned_material", is_instance_valid(glow_a) and is_instance_valid(glow_b),
		"meshes drawn with a material the script holds (nested in a Dictionary) are left as they are")
	_ok("owned_counts", int(ost["groups"]) == 2 and int(ost["merged"]) == 4,
		"body and lid each bake to one mesh (stats %s)" % str(ost))
	root.remove_child(chest)
	chest.free()

	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphans0
	_ok("orphans", orphans <= 0, "no orphan nodes left (%d)" % orphans)

	print("test_ws9_prop_baker: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
