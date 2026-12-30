extends Node
## Names what the renderer builds a pipeline for at the moment of drawing (Performance.PIPELINE_COMPILATIONS_DRAW: a hitch the first
## time a driver sees it). Before every frame is drawn it asks which instances stand in the picture and which within the shadows'
## reach; a kind (what draws it, its mesh's formats, its materials' makings) is met once. In a frame in which the counter rises it
## prints the kinds met for the first time in that frame or the one before.
## The ground's own chunks have no node (gdx terrain_streamer): nothing named means one of those, or a pass of the renderer itself.

const COUNTS := {"mesh": Performance.PIPELINE_COMPILATIONS_MESH, "surface": Performance.PIPELINE_COMPILATIONS_SURFACE, "draw": Performance.PIPELINE_COMPILATIONS_DRAW,
	"spec": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION, "canvas": Performance.PIPELINE_COMPILATIONS_CANVAS}
## A material's makings that choose its shader or its pipeline.
const MAKINGS := ["transparency", "blend_mode", "cull_mode", "depth_draw_mode", "no_depth_test", "shading_mode", "diffuse_mode", "specular_mode", "vertex_color_use_as_albedo", "vertex_color_is_srgb",
	"emission_enabled", "normal_enabled", "rim_enabled", "clearcoat_enabled", "anisotropy_enabled", "ao_enabled", "heightmap_enabled", "subsurf_scatter_enabled", "backlight_enabled", "refraction_enabled",
	"detail_enabled", "uv1_triplanar", "uv2_triplanar", "texture_filter", "billboard_mode", "grow", "fixed_size", "use_particle_trails", "proximity_fade_enabled", "distance_fade_mode",
	"disable_receive_shadows", "disable_ambient_light", "disable_fog", "stencil_mode", "render_priority"]

var tag := "road"                     # what is being done, set by whoever drives
var _ids: Array[Dictionary] = [{}, {}]        # in the picture, within the shadows: instance ids met
var _kinds: Array[Dictionary] = [{}, {}]
var _new: Array[Array] = [[], []]             # [this frame's, the one before's]
var _was := {}
var _frame := 0
var total := {}


static func put(tree: SceneTree) -> Node:
	var n: Node = (load("res://tools/perf/pipe_namer.gd") as GDScript).new()
	n.name = "PerfPipeNamer"
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(n)
	RenderingServer.frame_pre_draw.connect(Callable(n, &"_before"))
	RenderingServer.frame_post_draw.connect(Callable(n, &"_after"))
	for k: String in COUNTS:
		(n.get(&"_was") as Dictionary)[k] = int(Performance.get_monitor(COUNTS[k]))
	return n


func _before() -> void:
	_frame += 1
	_new[1] = _new[0]
	_new[0] = []
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam == null or not cam.is_inside_tree():
		return
	var scn := cam.get_world_3d().scenario
	_meet(0, RenderingServer.instances_cull_convex(cam.get_frustum(), scn))
	_meet(1, RenderingServer.instances_cull_aabb(AABB(cam.global_position - Vector3.ONE * 160.0, Vector3.ONE * 320.0), scn))


func _meet(which: int, ids: PackedInt64Array) -> void:
	for id: int in ids:
		if _ids[which].has(id):
			continue
		var n := instance_from_id(id) as Node3D
		if n == null or not n.is_visible_in_tree():
			continue
		_ids[which][id] = true
		var k := kind_of(n)
		if _kinds[which].has(k):
			continue
		_kinds[which][k] = true
		_new[0].append("%s %s  <- %s" % ["picture" if which == 0 else "shadow ", k, _where(n)])


static func _where(n: Node) -> String:
	var p := n
	var scr := ""
	while p != null and scr == "":
		if p.get_script() != null:
			scr = (p.get_script() as Script).resource_path.get_file()
		p = p.get_parent()
	return "%s [%s]" % [str(n.get_path()).right(110), scr]


static func kind_of(n: Node3D) -> String:
	if n is Light3D:
		var l := n as Light3D
		return "%s shadow %s projector %s size %s" % [n.get_class(), l.shadow_enabled, l.light_projector != null, l.light_size > 0.0]
	if not n is GeometryInstance3D:
		return n.get_class()
	var g := n as GeometryInstance3D
	var out := "%s cast %d fade %s%s" % [n.get_class(), g.cast_shadow, g.transparency > 0.0, "/%d" % g.visibility_range_fade_mode if g.visibility_range_fade_mode != 0 else ""]
	var mesh: Mesh = null
	if n is MeshInstance3D:
		mesh = (n as MeshInstance3D).mesh
		if (n as MeshInstance3D).skin != null:
			out += " skinned"
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var mm := (n as MultiMeshInstance3D).multimesh
		mesh = mm.mesh
		out += " colours %s custom %s" % [mm.use_colors, mm.use_custom_data]
	elif n is GPUParticles3D:
		mesh = (n as GPUParticles3D).draw_pass_1
	elif n is CPUParticles3D:
		mesh = (n as CPUParticles3D).mesh
	if g.material_overlay != null:
		out += " OVERLAY " + made(g.material_overlay)
	if mesh == null:
		return out + (" OVER " + made(g.material_override) if g.material_override != null else "")
	for i in mesh.get_surface_count():
		var fmt := (mesh as ArrayMesh).surface_get_format(i) if mesh is ArrayMesh else -1
		var prim := (mesh as ArrayMesh).surface_get_primitive_type(i) if mesh is ArrayMesh else -1
		var m := mesh.surface_get_material(i)
		var by := "mesh"
		if n is MeshInstance3D and (n as MeshInstance3D).get_surface_override_material(i) != null:
			m = (n as MeshInstance3D).get_surface_override_material(i)
			by = "SURFACE OVERRIDE"
		if g.material_override != null:
			m = g.material_override
			by = "OVERRIDE"
		out += " | %s fmt %x prim %d %s %s" % [mesh.get_class(), fmt, prim, by, made(m)]
	return out


static func made(m: Material) -> String:
	if m == null:
		return "no material"
	var out := ""
	if m is ShaderMaterial:
		var sh := (m as ShaderMaterial).shader
		out = "shader " + (sh.resource_path.get_file() if sh != null and sh.resource_path != "" else "in code %x" % (hash(sh.code) if sh != null else 0))
	elif m is BaseMaterial3D:
		var on := PackedStringArray()
		var plain := ClassDB.instantiate(m.get_class()) as Material
		for k: String in MAKINGS:
			var x: Variant = m.get(k)
			if x != null and x != plain.get(k):
				on.append("%s=%s" % [k, x])
		for t: String in ["albedo_texture", "normal_texture", "roughness_texture", "metallic_texture", "emission_texture", "ao_texture"]:
			if m.get(t) != null:
				on.append(t)
		out = m.get_class().trim_suffix("Material3D") + "(" + ",".join(on) + ")"
	else:
		out = m.get_class()
	return out + (" NEXT " + made(m.next_pass) if m.next_pass != null else "")


func _after() -> void:
	var d := {}
	for k: String in COUNTS:
		var n := int(Performance.get_monitor(COUNTS[k]))
		if n != _was[k]:
			d[k] = n - int(_was[k])
			total["%s %s" % [tag, k]] = int(total.get("%s %s" % [tag, k], 0)) + n - int(_was[k])
		_was[k] = n
	if not (d.has("draw") or d.has("surface")):
		return
	var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	print("PIPES %s frame %d t %.1f %s at %s, first met: %d and %d the frame before" % [tag, _frame, Time.get_ticks_msec() / 1000.0, d, cam.global_position.round() if cam != null else "no camera", _new[0].size(), _new[1].size()])
	for f in 2:
		for s: String in _new[f]:
			print("PIPE%s   %s" % ["" if f == 0 else "-1", s])


func say() -> void:
	print("PIPES IN ALL %s" % [total])


## How many were built while a frame was drawn since put(): the picture stood for each.
func built() -> int:
	var n := 0
	for k: String in total:
		n += int(total[k]) if k.ends_with(" draw") else 0
	print("GUARD %s %d pipelines built while a frame was drawn" % ["PASS" if n == 0 else "FAIL", n])
	return n
