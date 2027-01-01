extends SceneTree
## Cloud CT: a people's house from within, as HouseFill leaves it: from the door at eye height, and from above with the roof cut off by the
## lens. For the eye only; with a software renderer it is NOT GPU-verified.
##   godot --path game --rendering-driver opengl3 --script res://world/settlement/tools/house_look.gd -- out=/abs/dir kinds=villa,yurt:inn [rooms=4] [wealth=2]
##   [things=hw_baker+ho_cagedloaf+hk_pair: a home's own things on their spots, in the order of HouseRecipe.SLOTS]
##   [walk=1: from the middle to every side] [up=2.75: a floor so much higher, from above alone]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	root.size = Vector2i(960, 600)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.52, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.87, 0.82)
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 75.0
	root.add_child(cam)
	cam.make_current()
	var ow := VoxelOverworld.new()
	var rooms := int(args.get("rooms", "4"))
	for kind: String in String(args.get("kinds", "villa")).split(","):
		var use := kind.get_slice(":", 1) if kind.contains(":") else "home"
		kind = kind.get_slice(":", 0)
		var pf: Dictionary = RegionSites.new().prefab({"kind": "structure", "type": kind, "use": use, "seed": int(args.get("seed", "101")), "rooms": rooms, "style": {"culture": "hearthfolk", "biome": "mixed_forest", "wealth": int(args.get("wealth", "2"))}.merged({"spots": 1} if args.has("things") else {})})
		var dw := SettlementDoors.doorway_of(pf)
		var mi := MeshInstance3D.new()
		mi.mesh = pf["mesh"]
		for si in mi.mesh.get_surface_count():
			mi.set_surface_override_material(si, ow.glow_material() if (mi.mesh as ArrayMesh).surface_get_name(si) == "glow" else ow.material())
		root.add_child(mi)
		var of_it := String(args.get("things", "")).split("+", false)      # what its people have there (HomeThings)
		for i in mini(of_it.size(), (pf.get("spots", []) as Array).size()):
			for sp: Dictionary in pf["spots"]:
				if String(sp["slot"]) == HouseRecipe.SLOTS[i]:
					var th := AiVoxelModels.make(of_it[i])
					th.transform = Transform3D(Basis(Vector3.UP, atan2((sp["way"] as Vector3).x, (sp["way"] as Vector3).z)), sp["pos"])
					mi.add_child(th)
		var door: Vector3 = dw["at"]
		var inw := -(dw["n"] as Vector3)
		var mid := mi.mesh.get_aabb().get_center()
		mid.y = door.y + float(args.get("up", "0"))
		var lamps: Array = []
		for k: Vector3 in [Vector3(1.5, 1.8, 0.0), Vector3(-1.8, 1.8, -1.0)]:
			var l := OmniLight3D.new()
			l.position = mid + k
			l.omni_range = 9.0
			l.light_color = Color(1.0, 0.88, 0.68)
			root.add_child(l)
			lamps.append(l)
		var shots: Array = [["door", door + inw * 0.8 + Vector3.UP * 1.65, mid + inw * 0.8 + Vector3.UP * 0.7, 0.05], ["above", mid + Vector3(0, 9.5, 0.01), mid, 9.5 - 1.95]]
		if args.has("walk"):                          # what one sees from the middle of the house, to the left, to the right and back to the door
			shots = []
			for q: Array in [["left", Vector3(-1, 0, 0)], ["right", Vector3(1, 0, 0)], ["back", inw]]:
				var eye := mid + Vector3.UP * 1.6 + (q[1] as Vector3) * 1.6 * float(q[0] != "back")
				shots.append([q[0], eye, eye + (q[1] as Vector3) * 3.0 + Vector3.DOWN * 0.9, 0.05])
			shots.append(["above", mid + Vector3(0, 9.5, 0.01), mid, 9.5 - 1.95])
		if args.has("up"):
			shots = [["up", mid + Vector3(0, 9.5, 0.01), mid, 9.5 - 1.95], ["upstairs", mid + Vector3(1.8, 1.65, 1.6), mid + Vector3(-1.5, 0.6, -1.0), 0.05]]
		for sh: Array in shots:
			cam.position = sh[1]
			cam.near = sh[3]
			cam.look_at(sh[2], Vector3.FORWARD if sh[0] == "above" else Vector3.UP)
			for _k in 5:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(String(args["out"]).path_join("%s_%s_r%d_%s.png" % [kind, use, rooms, sh[0]]))
		mi.queue_free()
		for l2: Node in lamps:
			l2.queue_free()
		await process_frame
	quit(0)
