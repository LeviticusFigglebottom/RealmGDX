extends RefCounted
## Draw calls by layer at the frame on screen: hides one group of GeometryInstance3D at a time and reads the
## renderer's counter (so a group's number includes its shadow passes). Used by world_dev_capture.gd (breakdown=1)
## and route_perf.gd (breakdown=1, at the worst frame of each valley path).
## Overworld layers come from node names; everything else is grouped by its ancestor under the valley scene
## ("x:<name>": hero, NPCs, AI props, markers). "world_only" is the sum of the overworld layers.


const _PropBakerT := preload("res://world/prop_baker.gd")


static func _layer_of(n: Node, ow: Node) -> String:
	var nm := String(n.name)
	var parent := String(n.get_parent().name)
	if parent == "VoxelTerrain":
		return "terrain"
	if nm == "MountainHorizonVista2km":
		return "ring"
	if nm == "VoxelWater":
		return "water"
	if nm.begins_with("CraftGlow"):
		return "glow"
	if nm.begins_with("Craft"):
		return "craft"
	if nm.begins_with("Boundary"):
		return "boundary"
	if parent == "VoxelFlora" or n.get_parent().get_parent() == ow and parent.begins_with("Flora"):
		if nm.contains("_far"):
			return "trees_far"
		if nm.begins_with("thicket") or nm.begins_with("rocks") or nm.begins_with("deadfall") or nm.begins_with("under"):
			return "undergrowth"
		if nm.contains("_c") or nm.begins_with("cover"):
			return "cover"
		return "trees_near"
	return "ow_other"


## A node's name with engine counters dropped ("@MultiMeshInstance3D@4088" -> "MultiMeshInstance3D"), so
## auto-named siblings group together.
static func _tidy(n: Node) -> String:
	var nm := String(n.name)
	if nm.begins_with("@"):
		return n.get_class()
	return nm


## Returns {total, world_only, layers: {name: [calls, nodes]}} and a one-line text. `tree`: the SceneTree,
## `lv`: the valley scene root, `world`: its ValleyWorld.
## `depth` > 1 groups non-overworld nodes by their first `depth` ancestors under `lv` ("x:A/B"), for the scenes.
static func measure(tree: SceneTree, lv: Node, world: Node, depth: int = 1) -> Dictionary:
	var ow := world.find_child("VoxelOverworld", true, false)
	var layers := {}
	for n: Node in tree.root.find_children("*", "GeometryInstance3D", true, false):
		if not (n as GeometryInstance3D).is_visible_in_tree():
			continue
		var key := ""
		if ow != null and ow.is_ancestor_of(n):
			key = _layer_of(n, ow)
		else:
			var top: Node = n
			var chain: Array[String] = [_tidy(n)]
			while top.get_parent() != null and top.get_parent() != lv and top.get_parent() != world and top.get_parent() != tree.root:
				top = top.get_parent()
				chain.push_front(_tidy(top))
			key = "x:" + "/".join(chain.slice(0, maxi(1, mini(depth, chain.size() - 1))))
		if not layers.has(key):
			layers[key] = []
		(layers[key] as Array).append(n)
	for _i in 4:
		await tree.process_frame
	var base := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var out := {"total": base, "world_only": 0, "layers": {}}
	var line := "total=%d" % base
	var keys: Array = layers.keys()
	keys.sort()
	for k: String in keys:
		var list: Array = layers[k]
		for n: Node3D in list:
			n.visible = false
		for _i in 3:
			await tree.process_frame
		var cost := base - int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		for n: Node3D in list:
			n.visible = true
		(out["layers"] as Dictionary)[k] = [cost, list.size()]
		if not k.begins_with("x:"):
			out["world_only"] = int(out["world_only"]) + cost
		line += " %s=%d(n=%d)" % [k, cost, list.size()]
	for _i in 3:
		await tree.process_frame
	out["text"] = "world_only=%d %s" % [int(out["world_only"]), line]
	return out


## What the renderer is given under `root` (WS9's headless census, a proxy for draw calls; the windowed counter in
## route_perf.gd is the gate): visible geometry nodes and their mesh surfaces (one draw each per pass), the surfaces
## of shadow casters (each adds a draw per shadow split or omni face it falls in), distinct materials, MultiMesh
## instances, lights; and for the bake (world/prop_baker.gd): baked meshes, the parts they replaced, and plain box
## leaves that could still merge with a sibling ("unmerged").
static func census(root: Node) -> Dictionary:
	var geo := 0
	var casters := 0
	var surfaces := 0
	var shadow_surfaces := 0
	var mm := 0
	var mm_inst := 0
	var omni := 0
	var omni_shadow := 0
	var spot_shadow := 0
	var dir_shadow := 0
	var baked := 0
	var baked_parts := 0
	var mats := {}
	var bakeable_by_parent := {}
	for n: Node in root.find_children("*", "Node3D", true, false):
		var n3 := n as Node3D
		if not n3.is_visible_in_tree():
			continue
		if n is GeometryInstance3D:
			var g := n as GeometryInstance3D
			var ps := pass_surfaces(g)
			if ps.x == 0 and ps.y == 0:
				continue
			geo += 1
			surfaces += ps.x
			if ps.y > 0:
				casters += 1
				shadow_surfaces += ps.y
			for m: Material in _materials_of(g):
				mats[m] = true
			if n is MultiMeshInstance3D:
				mm += 1
				mm_inst += (n as MultiMeshInstance3D).multimesh.instance_count
			if n.has_meta(&"baked_parts"):
				baked += 1
				baked_parts += int(n.get_meta(&"baked_parts"))
			elif n is MeshInstance3D and _PropBakerT._bakeable(n as MeshInstance3D):
				var par := n.get_parent()
				bakeable_by_parent[par] = int(bakeable_by_parent.get(par, 0)) + 1
		elif n is OmniLight3D:
			omni += 1
			if (n as Light3D).shadow_enabled:
				omni_shadow += 1
		elif n is SpotLight3D and (n as Light3D).shadow_enabled:
			spot_shadow += 1
		elif n is DirectionalLight3D and (n as Light3D).shadow_enabled:
			dir_shadow += 1
	var unmerged := 0
	for par: Node in bakeable_by_parent:
		if int(bakeable_by_parent[par]) >= 2:
			unmerged += int(bakeable_by_parent[par])
	return {"geometry": geo, "shadow_casters": casters, "mesh_surfaces": surfaces, "shadow_surfaces": shadow_surfaces,
		"materials": mats.size(), "multimesh": mm, "multimesh_instances": mm_inst, "omni": omni, "omni_shadowed": omni_shadow,
		"spot_shadowed": spot_shadow, "directional_shadowed": dir_shadow, "baked_meshes": baked, "baked_parts": baked_parts,
		"unmerged_box_leaves": unmerged}


## Surfaces `g` hands the renderer per pass, as Forward+ sorts them: x = the camera's passes (none for a
## SHADOWS_ONLY caster), y = each shadow pass it falls in (none with cast_shadow off; an alpha-blended surface
## never casts, so a shadow-only twin with alpha on some surfaces casts only the others - ws9b's sway casters).
static func pass_surfaces(g: GeometryInstance3D) -> Vector2i:
	var surf := _surface_count(g)
	if surf == 0:
		return Vector2i.ZERO
	var main := 0 if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else surf
	if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		return Vector2i(main, 0)
	var shadow := surf
	if g is MeshInstance3D:
		var mi := g as MeshInstance3D
		for i in surf:
			var m := mi.get_active_material(i)
			if m is BaseMaterial3D and (m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
				shadow -= 1
	return Vector2i(main, shadow)


## Surfaces `g` hands the renderer for one pass (0 = draws nothing).
static func _surface_count(g: GeometryInstance3D) -> int:
	if g is MeshInstance3D:
		var m := (g as MeshInstance3D).mesh
		return m.get_surface_count() if m != null else 0
	if g is MultiMeshInstance3D:
		var mm := (g as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null or mm.instance_count == 0 or mm.visible_instance_count == 0:
			return 0
		return mm.mesh.get_surface_count()
	if g is GPUParticles3D:
		return (g as GPUParticles3D).draw_passes
	return 1   # Label3D, Sprite3D, CPUParticles3D, CSG, ...


static func _materials_of(g: GeometryInstance3D) -> Array[Material]:
	var out: Array[Material] = []
	if g.material_override != null:
		out.append(g.material_override)
		return out
	if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
		var mi := g as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(s)
			if m == null:
				m = mi.mesh.surface_get_material(s)
			if m != null:
				out.append(m)
	return out


## Physics and process time (ms, mean over `frames`) with each group of nodes paused in turn. Groups are the
## children of `root` (tidied names). Returns {base_phys, base_proc, groups: {name: [phys_saved, proc_saved]}}.
static func time_groups(tree: SceneTree, root: Node, frames := 40) -> Dictionary:
	var groups := {}
	for c: Node in root.get_children():
		var k := _tidy(c)
		if not groups.has(k):
			groups[k] = []
		(groups[k] as Array).append(c)
	var base: Array = await _mean_times(tree, frames)
	var out := {"base_phys": base[0], "base_proc": base[1], "groups": {}}
	for k: String in groups:
		var keep := {}
		for c: Node in groups[k]:
			keep[c] = c.process_mode
			c.process_mode = Node.PROCESS_MODE_DISABLED
		var t: Array = await _mean_times(tree, frames)
		for c: Node in groups[k]:
			if is_instance_valid(c):
				c.process_mode = keep[c]
		(out["groups"] as Dictionary)[k] = [snappedf(base[0] - t[0], 0.01), snappedf(base[1] - t[1], 0.01)]
	return out


static func _mean_times(tree: SceneTree, frames: int) -> Array:
	for _i in 5:
		await tree.process_frame
	var ph := 0.0
	var pr := 0.0
	for _i in frames:
		await tree.process_frame
		ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		pr += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	return [snappedf(ph / frames, 0.01), snappedf(pr / frames, 0.01)]
