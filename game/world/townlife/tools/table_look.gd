extends SceneTree
## Cloud CT: an inn's table as he sees it who sits there (TableSets): the grown house, its benches taken but one, the lens at a seated man's
## eye. For the eye only; with a software renderer it is NOT GPU-verified.
##   godot --path game --rendering-driver opengl3 --script res://world/townlife/tools/table_look.gd -- out=/abs/dir [people=hearthfolk]
##   [wealth=1] [hour=19] [type=tavern] [seat=0] [bare=1: without people]

class Rigs extends Node:
	var rigs: CrowdRigFactory = null


class Host extends Node3D:
	var ai_director: Node = null
	var player_actor: Node3D = null
	var world: Object = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	root.size = Vector2i(1280, 720)
	var sv := int(args.get("seed", "1"))
	var people := String(args.get("people", "hearthfolk"))
	var wealth := int(args.get("wealth", "1"))
	var hour := float(args.get("hour", "19"))
	var pf: Dictionary = RegionSites.new().prefab({"kind": "structure", "type": String(args.get("type", "tavern")), "seed": 101 + sv, "style": {"culture": people, "biome": "mixed_forest", "wealth": wealth}})
	var dw := SettlementDoors.doorway_of(pf)
	var rm := InnRoom.measure(pf["col"], dw["at"], dw["n"], people)
	print("ROOM %d seats, floor %.2f" % [(rm["seats"] as Array).size(), rm["floor"]])
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.1, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.85, 0.8)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var host := Host.new()
	host.ai_director = Rigs.new()
	(host.ai_director as Rigs).rigs = CrowdRigFactory.new(false)
	host.add_child(host.ai_director)
	host.player_actor = Node3D.new()
	host.add_child(host.player_actor)
	root.add_child(host)
	var ow := VoxelOverworld.new()
	var mi := MeshInstance3D.new()
	mi.mesh = pf["mesh"]
	for si in mi.mesh.get_surface_count():
		mi.set_surface_override_material(si, ow.glow_material() if (mi.mesh as ArrayMesh).surface_get_name(si) == "glow" else ow.material())
	host.add_child(mi)
	var si2 := StandIns.make(host, "InnPeople")
	var all: Array = []
	for s: Dictionary in rm["seats"]:
		all.append([s, true])
	var tops := {}                                    # the drawn tops near the first seat: height -> triangles
	for su in (pf["mesh"] as ArrayMesh).get_surface_count():
		var vs: PackedVector3Array = (pf["mesh"] as ArrayMesh).surface_get_arrays(su)[Mesh.ARRAY_VERTEX]
		var at9: Vector3 = all[0][0]["at"]
		var f9: Vector2 = all[0][0]["face"]
		for v: Vector3 in vs:
			if Vector2(v.x, v.z).distance_to(Vector2(at9.x, at9.z) + f9 * 0.55) < 0.35 and v.y - float(rm["floor"]) > 0.5 and v.y - float(rm["floor"]) < 1.3:
				tops[snappedf(v.y - float(rm["floor"]), 0.01)] = int(tops.get(snappedf(v.y - float(rm["floor"]), 0.01), 0)) + 1
	print("DRAWN ", tops)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var con := ConcavePolygonShape3D.new()
	con.backface_collision = true
	con.set_faces(pf["col"])
	cs.shape = con
	body.add_child(cs)
	host.add_child(body)
	for w in 4:
		await physics_frame
	var fl := float(rm["floor"])
	var feel := TownTables.top_of(host, fl)
	var sitters: Array = []
	for i0 in all.size():
		var at0: Vector3 = all[i0][0]["at"]
		var f0: Vector2 = all[i0][0]["face"]
		sitters.append({"key": "p%d" % i0, "pos": Vector3(at0.x, fl, at0.z), "yaw": atan2(f0.x, f0.y)})
	var at_table: Array = range(sitters.size()).filter(func(i1: int) -> bool:
		var f1 := Vector2(sin(sitters[i1]["yaw"]), cos(sitters[i1]["yaw"]))
		var ty := float(feel.call(Vector2(sitters[i1]["pos"].x, sitters[i1]["pos"].z) + f1 * 0.52))
		return not is_nan(ty) and ty - fl > 0.55)
	if at_table.is_empty():
		at_table = range(sitters.size())
	var things := TableSets.plan(sitters, feel, hour, people, wealth, sv, 0, rm["tables"])
	for th: Dictionary in things:
		print("  THING %s %.3f over the floor" % [th["model"], th["pos"].y - fl])
	var t0 := Time.get_ticks_usec()
	AiVoxelModels.doc()
	print("FILE read in %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	for th2: Dictionary in things:
		var t1 := Time.get_ticks_usec()
		AiVoxelModels.mesh(th2["model"])
		print("  MESH %s %.1f ms" % [th2["model"], (Time.get_ticks_usec() - t1) / 1000.0])
	t0 = Time.get_ticks_usec()
	TownTables.lay(host, things)
	print("TABLE %d at tables %s, %d things, %d kinds, laid in %.1f ms" % [at_table.size(), str(at_table), things.size(), host.get_node(TownTables.NODE).get_child_count(), (Time.get_ticks_usec() - t0) / 1000.0])
	var me: int = at_table[int(args.get("seat", "0")) % maxi(1, at_table.size())] if not at_table.is_empty() else 0
	for i in all.size():
		if i == me or args.has("bare"):
			continue
		var at: Vector3 = all[i][0]["at"]
		var f: Vector2 = all[i][0]["face"]
		si2.person("p%d" % i, {"culture": StringName(people)}, Vector3(at.x, float(rm["floor"]), at.z), atan2(f.x, f.y), &"sit_drink" if all[i][1] else &"stand_drink", &"tankard")
	var eye: Vector3 = sitters[me]["pos"] + Vector3(0.0, 1.22, 0.0)
	var fwd := Vector3(sin(sitters[me]["yaw"]), 0.0, cos(sitters[me]["yaw"]))
	host.player_actor.position = eye
	for i3 in 30:
		await process_frame
		for w2: Dictionary in si2._people.values():
			if w2.get("anim") != null:
				(w2["anim"] as RigAnimator).sit = &"sit"
	var lamp := OmniLight3D.new()
	lamp.position = eye + fwd * 0.6 + Vector3(0.0, 0.9, 0.0)
	lamp.light_color = Color(1.0, 0.82, 0.6)
	lamp.light_energy = 1.6
	lamp.omni_range = 7.0
	host.add_child(lamp)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.03
	host.add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(String(args.get("out", "user://table")))
	for shot: Array in [["seat", eye, eye + fwd * 0.75 + Vector3(0.0, -0.42, 0.0)], ["over", eye + Vector3(0.0, 0.75, 0.0) - fwd * 0.1, eye + fwd * 0.8 + Vector3(0.0, -0.4, 0.0)]]:
		cam.look_at_from_position(shot[1], shot[2])
		for i4 in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var to := "%s/%s_w%d_h%d_%s.png" % [args.get("out", "user://table"), people, wealth, int(hour), shot[0]]
		root.get_texture().get_image().save_png(to)
		print("SHOT ", to)
	quit()
