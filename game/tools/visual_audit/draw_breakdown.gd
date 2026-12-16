extends RefCounted
## Draw calls by layer at the frame on screen: hides one group of GeometryInstance3D at a time and reads the
## renderer's counter (so a group's number includes its shadow passes). Used by world_dev_capture.gd (breakdown=1)
## and route_perf.gd (breakdown=1, at the worst frame of each valley path).
## Overworld layers come from node names; everything else is grouped by its ancestor under the valley scene
## ("x:<name>": hero, NPCs, AI props, markers). "world_only" is the sum of the overworld layers.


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


## What the renderer is given under `root`: visible geometry nodes, shadow casters, MultiMesh instances, lights.
static func census(root: Node) -> Dictionary:
	var geo := 0
	var casters := 0
	var mm := 0
	var mm_inst := 0
	var surfaces := 0
	var omni := 0
	var omni_shadow := 0
	var spot_shadow := 0
	var dir_shadow := 0
	for n: Node in root.find_children("*", "Node3D", true, false):
		var n3 := n as Node3D
		if not n3.is_visible_in_tree():
			continue
		if n is GeometryInstance3D:
			geo += 1
			if (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				casters += 1
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				surfaces += (n as MeshInstance3D).mesh.get_surface_count()
			if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
				mm += 1
				mm_inst += (n as MultiMeshInstance3D).multimesh.instance_count
		elif n is OmniLight3D:
			omni += 1
			if (n as Light3D).shadow_enabled:
				omni_shadow += 1
		elif n is SpotLight3D and (n as Light3D).shadow_enabled:
			spot_shadow += 1
		elif n is DirectionalLight3D and (n as Light3D).shadow_enabled:
			dir_shadow += 1
	return {"geometry": geo, "shadow_casters": casters, "mesh_surfaces": surfaces, "multimesh": mm, "multimesh_instances": mm_inst,
		"omni": omni, "omni_shadowed": omni_shadow, "spot_shadowed": spot_shadow, "directional_shadowed": dir_shadow}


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
