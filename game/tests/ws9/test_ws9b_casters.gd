extends SceneTree
## WS9b unit gates (headless): the pieces that cut the hamlet's, inn's and dungeon's draw calls keep what is drawn.
##   godot --headless --path game --script res://tests/ws9/test_ws9b_casters.gd
## - shadow soup: the collision soup of a voxel block covers the same solid as the visual mesh (same bounds, every
##   visual solid face lies on a soup face plane), is position-only, double-sided, shadows-only;
## - sway twin: shares the visual mesh, shadows-only, only the sway surface casts (the model the census uses);
## - per-light caster sets: a pooled light that casts gets its own soup on its own layer and leaves the area soups out;
## - critter skin: a rat folds into one skinned draw whose vertices, posed by the skeleton, sit where the old parts
##   drew them, and every part still moves;
## - flame field: every flame's cubes in one MultiMesh, placed and coloured as the flame itself would draw them;
## - shared-material bake: parts drawn with a script-held material merge into one mesh that keeps that material.

const ShadowProxyT := preload("res://world/shadow_proxy.gd")
const LightCasterSetsT := preload("res://world/light_caster_sets.gd")
const BreakdownT := preload("res://tools/visual_audit/draw_breakdown.gd")
const PropBakerT := preload("res://world/prop_baker.gd")
const FlameFieldT := preload("res://rendering/voxel_flame_field.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(tag: String, cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, msg])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, msg])
		print("  [FAIL][%s] %s" % [tag, msg])


func _run() -> void:
	print("== test_ws9b_casters ==")
	_soup_and_twin()
	_light_sets()
	await _critter_skin()
	await _flame_field()
	_shared_bake()
	print("test_ws9b_casters: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## A small volume: a stone block with a hole, a grass tuft on top, a glowing voxel.
func _volume() -> VoxelVolume:
	var v := VoxelVolume.new()
	v.create(Vector3i(24, 16, 24))
	v.set_palette_entry(1, Color(0.5, 0.5, 0.5), 0.0, 0.0)
	v.set_palette_entry(2, Color(0.2, 0.7, 0.2), 0.6, 0.0)
	v.set_palette_entry(3, Color(1.0, 0.8, 0.3), 0.0, 1.0)
	v.fill_box(Vector3i(4, 0, 4), Vector3i(15, 7, 15), 1)
	v.fill_box(Vector3i(8, 2, 8), Vector3i(10, 7, 10), 0)
	v.fill_box(Vector3i(5, 8, 5), Vector3i(6, 10, 6), 2)
	v.set_voxel(12, 8, 12, 3)
	return v


func _soup_and_twin() -> void:
	var v := _volume()
	var s := 1.0 / 16.0
	var m := v.build_mesh(Vector2i.ZERO, Vector2i(24, 24), s, Vector3.ZERO)
	var faces := v.build_collision(Vector2i.ZERO, Vector2i(24, 24), s, Vector3.ZERO)
	var soup := ShadowProxyT.soup_mesh(faces)
	_ok("soup", soup != null and soup.get_surface_count() == 1, "the solid voxels make a one-surface soup")
	var arr := soup.surface_get_arrays(0)
	_ok("soup_pos_only", arr[Mesh.ARRAY_NORMAL] == null and arr[Mesh.ARRAY_COLOR] == null and arr[Mesh.ARRAY_TEX_UV] == null,
		"the soup is position-only")
	# Same solid: the soup's box is the visual solid+glow box (sway excluded from both).
	var vis_box := AABB()
	var first := true
	var solid_tris := 0
	for i in m.get_surface_count():
		if m.surface_get_name(i) == "sway":
			continue
		var a := m.surface_get_arrays(i)
		solid_tris += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		for p: Vector3 in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if first:
				vis_box = AABB(p, Vector3.ZERO)
				first = false
			else:
				vis_box = vis_box.expand(p)
	var soup_box := soup.get_aabb()
	_ok("soup_box", soup_box.position.is_equal_approx(vis_box.position) and soup_box.size.is_equal_approx(vis_box.size),
		"the soup bounds the same solid as the visual faces (%s vs %s)" % [str(soup_box), str(vis_box)])
	# Every visual solid face (its centre) lies on some soup triangle.
	var tri := faces
	var all_on := true
	var checked := 0
	for i in m.get_surface_count():
		if m.surface_get_name(i) == "sway":
			continue
		var a := m.surface_get_arrays(i)
		var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, ix.size(), 6):
			var c := (vv[ix[t]] + vv[ix[t + 1]] + vv[ix[t + 2]]) / 3.0
			var on := false
			for k in range(0, tri.size(), 3):
				var n := (tri[k + 1] - tri[k]).cross(tri[k + 2] - tri[k])
				if n.length() < 1e-9 or absf(n.normalized().dot(c - tri[k])) > 1e-4:
					continue
				if _in_tri(c, tri[k], tri[k + 1], tri[k + 2]):
					on = true
					break
			checked += 1
			if not on:
				all_on = false
	_ok("soup_covers", all_on and checked > 20, "all %d visual solid quads lie on the soup" % checked)
	_ok("soup_fewer", tri.size() / 3 <= solid_tris, "greedy soup %d triangles vs visual %d" % [tri.size() / 3, solid_tris])
	var smi := ShadowProxyT.soup_instance(soup)
	var ps := BreakdownT.pass_surfaces(smi)
	_ok("soup_passes", ps == Vector2i(0, 1) and (smi.material_override as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED,
		"soup: no camera pass, one shadow surface, double-sided")
	var mat := StandardMaterial3D.new()
	var twin := ShadowProxyT.sway_twin(m, mat)
	_ok("twin", twin != null and twin.mesh == m, "a tile with sway gets a twin sharing its mesh")
	var sway_i := -1
	for i in m.get_surface_count():
		if m.surface_get_name(i) == "sway":
			sway_i = i
	_ok("twin_mats", twin.get_surface_override_material(sway_i) == mat
		and BreakdownT.pass_surfaces(twin) == Vector2i(0, 1), "the twin casts only its sway surface, in shadow passes only")
	var vis := MeshInstance3D.new()
	vis.mesh = m
	ShadowProxyT.visual_only(vis)
	_ok("visual", BreakdownT.pass_surfaces(vis) == Vector2i(m.get_surface_count(), 0), "the visual tile draws every surface, casts none")
	var v2 := VoxelVolume.new()
	v2.create(Vector3i(8, 8, 8))
	v2.set_palette_entry(1, Color.GRAY, 0.0, 0.0)
	v2.fill_box(Vector3i(1, 0, 1), Vector3i(5, 3, 5), 1)
	_ok("no_sway", ShadowProxyT.sway_twin(v2.build_mesh(Vector2i.ZERO, Vector2i(8, 8), s, Vector3.ZERO), mat) == null,
		"no twin without sway")
	for n: Node in [smi, twin, vis]:
		n.free()


static func _in_tri(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> bool:
	var n := (b - a).cross(c - a)
	var e := 1e-6
	return n.dot((b - a).cross(p - a)) >= -e and n.dot((c - b).cross(p - b)) >= -e and n.dot((a - c).cross(p - c)) >= -e


func _light_sets() -> void:
	var pool := LightPool.new()
	pool.pool_size = 3
	pool.shadow_slots = 2
	root.add_child(pool)
	var boxes: Array[AABB] = [AABB(Vector3(0, 0, 0), Vector3(4, 4, 4)), AABB(Vector3(40, 0, 0), Vector3(4, 4, 4))]
	var tri := PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)])
	var tri2 := PackedVector3Array([Vector3(40, 0, 0), Vector3(41, 0, 0), Vector3(40, 0, 1)])
	var sets: Node3D = LightCasterSetsT.new().setup(pool, boxes, [tri, tri2], root)
	root.add_child(sets)
	var lights: Array = pool.get("_lights")
	var a: OmniLight3D = lights[0]
	var b: OmniLight3D = lights[1]
	a.visible = true
	a.shadow_enabled = true
	a.global_position = Vector3(2, 2, 2)
	a.omni_range = 6.0
	b.visible = true
	b.shadow_enabled = false
	sets.call(&"refresh")
	var soup0: MeshInstance3D = sets.get_child(0)
	_ok("set_mask", (a.shadow_caster_mask & LightCasterSetsT.AREA_LAYER) == 0 and (a.shadow_caster_mask & soup0.layers) != 0
		and (a.shadow_caster_mask & 1) != 0, "a shadowed pool light leaves the area soups out, takes its own and layer 1")
	_ok("set_soup", soup0.visible and soup0.mesh != null and soup0.mesh.get_aabb().size.x <= 1.01,
		"its soup holds only the chunks in its range")
	_ok("set_other", (b.shadow_caster_mask & LightCasterSetsT.AREA_LAYER) == 0, "an unshadowed pool light needs no area soup either")
	sets.call(&"set_faces", 0, PackedVector3Array([Vector3(0, 1, 0), Vector3(2, 1, 0), Vector3(0, 1, 2)]))
	sets.call(&"refresh")
	_ok("set_rebuild", is_equal_approx(soup0.mesh.get_aabb().size.x, 2.0), "new faces in its range rebuild its soup")
	sets.queue_free()
	pool.queue_free()


func _critter_skin() -> void:
	var model := CritterModels.new().rat()
	var mat := StandardMaterial3D.new()
	var rig := CritterRig.new().setup(model, mat)
	root.add_child(rig)
	await process_frame
	var visible_meshes := 0
	var skin := rig.skin
	for n: Node in rig.find_children("*", "MeshInstance3D", true, false):
		if n != skin and (n as MeshInstance3D).is_visible_in_tree():
			visible_meshes += 1
	_ok("rat_one_draw", skin != null and skin.is_visible_in_tree() and visible_meshes == 0 and skin.mesh.get_surface_count() <= 2,
		"a rat draws as one skin (%d surfaces), its %d part meshes hidden" % [skin.mesh.get_surface_count() if skin else 0, model.parts.size()])
	# Pose a leg and the tail; check the skeleton bone of that part follows it.
	rig.part(&"leg_fl").rotation.x = 0.7
	rig.part(&"tail3").rotation.y = 0.4
	rig.sync_skin()
	var idx := 0
	var ok := true
	for p: Dictionary in model.parts:
		var node := rig.part(p.name)
		var want := rig.global_transform.affine_inverse() * node.global_transform
		var have: Transform3D = rig.bone_transform(idx)   # what sync_skin hands the skeleton
		if not have.is_equal_approx(want):
			ok = false
		idx += 1
	_ok("rat_bones", ok, "every part's bone follows its node (a posed leg and tail included)")
	# Vertices: the skin's vertices of part i equal the part mesh's vertices.
	var src := 0
	for n: Node in rig.find_children("*", "MeshInstance3D", true, false):
		if n != skin:
			for si in (n as MeshInstance3D).mesh.get_surface_count():
				src += ((n as MeshInstance3D).mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var dst := 0
	for si in skin.mesh.get_surface_count():
		var a := skin.mesh.surface_get_arrays(si)
		dst += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		_ok("rat_skinned_%d" % si, a[Mesh.ARRAY_BONES] != null and (a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).size() == (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 4,
			"skin surface %d carries rigid bone weights" % si)
		_ok("rat_mat_%d" % si, skin.get_active_material(si) == mat, "skin surface %d keeps the critter material" % si)
	_ok("rat_verts", src == dst and src > 0, "the skin holds every part vertex (%d = %d)" % [dst, src])
	rig.queue_free()


func _flame_field() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var field: MultiMeshInstance3D = FlameFieldT.new()
	holder.add_child(field)
	var solo := VoxelFlame.new()
	solo.position = Vector3(1, 0, 2)
	solo.size = 0.6
	holder.add_child(solo)
	var a := VoxelFlame.new()
	a.position = Vector3(1, 0, 2)
	a.size = 0.6
	a.field = field
	holder.add_child(a)
	var b := VoxelFlame.new()
	b.position = Vector3(5, 1, 0)
	b.cubes = 4
	b.field = field
	holder.add_child(b)
	await process_frame
	await process_frame
	_ok("field_count", field.multimesh.instance_count == a.cubes + b.cubes and a.multimesh.visible_instance_count == 0,
		"the field draws both flames' %d cubes; a fielded flame draws none itself" % field.multimesh.instance_count)
	# P1 perf (round six): the field's shader poses a fielded flame's cubes; its instance data (seed, tongue, phase,
	# size) put through the same pose give the lone flame's last cube, place and glow.
	var k := a.cubes - 1
	var el := float(solo.get("_t")) - solo.phase() * 10.0
	var at: Array = FlameFieldT.cube_at(a, k, el)
	var same := a.seeds() == solo.seeds() and is_equal_approx(a.phase(), solo.phase()) \
			and (at[0] as Transform3D).is_equal_approx(solo.last_xform) and (at[1] as Color).is_equal_approx(solo.last_color)
	same = same and FlameFieldT.cube_transform(a, k).origin.is_equal_approx(solo.global_transform.origin) \
			and not a.is_processing()
	_ok("field_same", same, "a fielded flame's cubes sit and glow exactly where the same flame draws them alone")
	b.visible = false
	_ok("field_hidden", FlameFieldT.cube_transform(b, 0).basis.get_scale().length() < 1e-4,
		"a hidden flame shows nothing in the field")
	_ok("field_census", BreakdownT.pass_surfaces(a) == Vector2i.ZERO and BreakdownT.pass_surfaces(field).x == 1,
		"one draw for every flame")
	holder.queue_free()


func _shared_bake() -> void:
	var h := _Holder.new()
	var root_n := Node3D.new()
	root.add_child(root_n)
	h.glow = StandardMaterial3D.new()
	h.glow.albedo_color = Color(0.1, 0.1, 0.1)
	for i in 4:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.1, 0.05, 0.08)
		mi.mesh = bm
		mi.material_override = h.glow
		mi.position = Vector3(i * 0.2, 1.0, 0.0)
		mi.rotation.y = 0.3 * i
		root_n.add_child(mi)
	var plain := MeshInstance3D.new()
	plain.mesh = BoxMesh.new()
	root_n.add_child(plain)
	var before := AABB()
	for c: Node in root_n.get_children():
		var g := c as MeshInstance3D
		before = before.merge(g.transform * g.get_aabb()) if before.size != Vector3.ZERO else g.transform * g.get_aabb()
	var st := PropBakerT.bake_owned(root_n, h, true, true)
	var shared: MeshInstance3D = null
	for c: Node in root_n.get_children():
		if c.name.begins_with("BakedShared"):
			shared = c
	_ok("shared_merged", shared != null and int(st.get("shared_merged", 0)) == 4 and int(shared.get_meta(&"baked_parts")) == 4,
		"four parts drawn with a held material merge into one mesh")
	_ok("shared_mat", shared != null and shared.material_override == h.glow, "the merged mesh keeps the held material object")
	h.glow.emission_enabled = true
	_ok("shared_live", shared != null and (shared.get_active_material(0) as StandardMaterial3D).emission_enabled,
		"lighting the held material lights the merged parts")
	var after := AABB()
	for c: Node in root_n.get_children():
		var g := c as MeshInstance3D
		after = after.merge(g.transform * g.get_aabb()) if after.size != Vector3.ZERO else g.transform * g.get_aabb()
	_ok("shared_box", after.position.is_equal_approx(before.position) and after.size.is_equal_approx(before.size),
		"the parts sit where they were")
	root_n.queue_free()


class _Holder:
	extends RefCounted
	var glow: StandardMaterial3D
