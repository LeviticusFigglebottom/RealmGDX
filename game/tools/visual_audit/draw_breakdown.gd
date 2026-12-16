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


## Returns {total, world_only, layers: {name: [calls, nodes]}} and a one-line text. `tree`: the SceneTree,
## `lv`: the valley scene root, `world`: its ValleyWorld.
static func measure(tree: SceneTree, lv: Node, world: Node) -> Dictionary:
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
			while top.get_parent() != null and top.get_parent() != lv and top.get_parent() != world and top.get_parent() != tree.root:
				top = top.get_parent()
			key = "x:" + String(top.name)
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
