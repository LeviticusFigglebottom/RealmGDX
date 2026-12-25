extends SceneTree
## Overhaul roadside-vignette probe: builds the valley as the game does and writes its roads and roadside
## vignettes to JSON for tools/overhaul_checks/road_vignettes.py (which otherwise reads the literal road and
## landmark tables in valley_landscape_builder.gd, missing everything placed at run time).
## A vignette is any Node3D in the group "roadside_vignette" (type from meta "vignette_type", else its name),
## plus the landscape's landmarks, combat anchors, campfires and shrines. New overhaul vignettes must join
## that group so the gate can see them.
## Run: godot --headless --path game --script res://tests/overhaul_checks/world_layout_probe.gd -- out=<file.json>

const GROUP := &"roadside_vignette"

var _out := "user://overhaul_checks/world_layout.json"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	call_deferred("_run")


func _run() -> void:
	var s := ValleySession.new()
	s.boot({preset = "old_empire", seed = 1, player_slots = [0]})
	var w := ValleyWorld.new()
	root.add_child(w)
	w.build_valley(s, 0, {build_visuals = true, enable_streamer = false, build_dungeon = false, build_collision = false, build_nav = false})
	await process_frame
	var ls = w.landscape
	var roads: Array = []
	for id in ls.road_splines:
		var pts: Array = []
		for p: Vector2 in ls.road_splines[id]:
			pts.append([p.x, p.y])
		roads.append({id = String(id), points = pts})
	var vig: Array = []
	for k in ls.landmarks:
		var v: Variant = ls.landmarks[k]
		if v is Vector3:
			vig.append({id = String(k), type = String(k), x = v.x, z = v.z, from = "landmarks"})
	for k in ls.combat_anchors:
		var c: Variant = ls.combat_anchors[k]
		if c is Dictionary and c.get("center") is Vector3:
			vig.append({id = String(k), type = String(k), x = c.center.x, z = c.center.z, from = "combat_anchors"})
	var i := 0
	for p: Vector3 in ls.campfires:
		vig.append({id = "campfire_%d" % i, type = "campfire", x = p.x, z = p.z, from = "campfires"})
		i += 1
	i = 0
	for p: Vector3 in ls.shrines:
		vig.append({id = "shrine_%d" % i, type = "shrine", x = p.x, z = p.z, from = "shrines"})
		i += 1
	for n in get_nodes_in_group(GROUP):
		if n is Node3D:
			var g := (n as Node3D).global_position
			var t := String(n.get_meta(&"vignette_type", n.name))
			vig.append({id = String(n.get_path()), type = t, x = g.x, z = g.z, from = "group"})
	var doc := {probe = "world_layout_probe.gd", source = "probe:valley", roads = roads, vignettes = vig}
	DirAccess.make_dir_recursive_absolute(_out.get_base_dir())
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f == null:
		push_error("world_layout_probe: cannot write %s" % _out)
	else:
		f.store_string(JSON.stringify(doc, "  "))
		f.close()
		print("world_layout_probe: %d roads, %d vignettes -> %s" % [roads.size(), vig.size(), _out])
	quit()
