extends SceneTree
## A picture of what the hamlets' day has people do (docs/cloud/fc/HAMLET_DAY.md): two on a square's bench, one who eats on the ground by his
## field, one who feeds the beasts. For the eye only; with a software renderer it is NOT GPU-verified.
##   godot --path game --rendering-driver opengl3 --script res://world/settlement/tools/day_look.gd -- out=/abs/dir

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
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.9, 0.95)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	root.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.35, 0.42, 0.25)
	pm.material = fm
	floor_mi.mesh = pm
	root.add_child(floor_mi)
	var host := Host.new()
	host.ai_director = Rigs.new()
	(host.ai_director as Rigs).rigs = CrowdRigFactory.new(false)
	host.add_child(host.ai_director)
	host.player_actor = Node3D.new()
	host.add_child(host.player_actor)
	root.add_child(host)
	var ow := VoxelOverworld.new()
	var pf: Dictionary = RegionSites.new().prefab({"kind": "prop", "type": SettlementCrowd.BENCH, "seed": 3})
	var mi := MeshInstance3D.new()
	mi.mesh = pf["mesh"]
	for si in mi.mesh.get_surface_count():
		mi.set_surface_override_material(si, ow.material())
	host.add_child(mi)
	print("BENCH aabb %s" % str(mi.mesh.get_aabb()))
	var si2 := StandIns.make(host, "DayPeople")
	var who := {"b0": [Vector3(SettlementCrowd.BENCH_X[0], SettlementCrowd.BENCH_UP, SettlementCrowd.BENCH_Z), 0.0, &"", &"sit"], "b1": [Vector3(SettlementCrowd.BENCH_X[1], SettlementCrowd.BENCH_UP, SettlementCrowd.BENCH_Z), 0.0, &"", &"sit"],
		"meal": [Vector3(2.6, SettlementCrowd.GROUND_UP, 0.4), 0.0, &"", &"sit_ground"], "beasts": [Vector3(-2.4, 0, 0.2), 0.6, &"sit_give", &""]}
	for id: String in who:
		si2.person(id, {"culture": &"hearthfolk", "age_band": &"elder" if id.begins_with("b") and id != "beasts" else &"adult"}, who[id][0], who[id][1], who[id][2])
	var cam := Camera3D.new()
	cam.fov = 45.0
	root.add_child(cam)
	cam.make_current()
	for _i in 60:
		(host.ai_director as Rigs).rigs.begin_frame()
		for id: String in si2._people:
			if si2._people[id]["anim"] != null:
				(si2._people[id]["anim"] as RigAnimator).sit = who[id][3]
		await process_frame
	for sh: Array in [["front", Vector3(0.6, 1.5, 6.4), Vector3(0, 0.6, 0)], ["side", Vector3(4.6, 1.0, 1.6), Vector3(0.0, 0.6, 0.0)]]:
		cam.position = sh[1]
		cam.look_at(sh[2])
		for _k in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(String(args["out"]).path_join("day_%s.png" % sh[0]))
	quit(0)
