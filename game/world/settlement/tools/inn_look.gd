extends SceneTree
## A picture of a country inn's room with people in it (InnRoom, lane N): the grown house with its roof cut away by the lens, everybody where
## TownEvening would put them. For the eye only; with a software renderer it is NOT GPU-verified.
##   godot --path game --rendering-driver opengl3 --script res://world/settlement/tools/inn_look.gd -- out=/abs/dir [seed=1] [place=0]

const Cost := preload("res://world/region/tools/wide_cost.gd")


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
	var dz: RegionDesign = (Cost.lay("old_empire", sv, 0) as Dictionary)["design"]
	var rec: Dictionary = dz.settlement_recs[int(args.get("place", "0"))]
	var b := {}
	for x: Dictionary in rec["buildings"]:
		if b.is_empty() and String(x["role"]) == "inn":
			b = x
	var pf: Dictionary = RegionSites.new().prefab(SettlementDoors.part_of(dz, b))
	var dw := SettlementDoors.doorway_of(pf)
	var rm := InnRoom.measure(pf["col"], dw["at"], dw["n"])
	print("INN %s %s: %d seats, %d stands, floor %.2f, keys %s" % [rec["name"], b["type"], (rm["seats"] as Array).size(), (rm["stands"] as Array).size(), rm["floor"], str(pf.keys())])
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
	for s2: Dictionary in (rm["stands"] as Array).slice(-3):
		all.append([s2, false])
	for i in all.size():
		var at: Vector3 = all[i][0]["at"]
		var f: Vector2 = all[i][0]["face"]
		si2.person("p%d" % i, {"culture": StringName(String(rec["culture"]))}, Vector3(at.x, float(rm["floor"]) + (maxf(0.0, float(all[i][0]["h"]) - InnRoom.POSE_SEAT_M) if all[i][1] else 0.0), at.z), atan2(f.x, f.y), &"sit_drink" if all[i][1] else &"stand_drink", &"tankard")
	var mid := Vector3.ZERO
	for q: Array in all:
		mid += q[0]["at"]
	mid /= maxf(1.0, all.size())
	host.player_actor.position = mid
	for k: Vector3 in [Vector3(1.5, 1.9, 0), Vector3(-1.5, 1.9, 0.5)]:
		var l := OmniLight3D.new()
		l.position = Vector3(mid.x, float(rm["floor"]), mid.z) + k
		l.omni_range = 9.0
		l.light_color = Color(1.0, 0.85, 0.6)
		host.add_child(l)
	var cam := Camera3D.new()
	cam.fov = 70.0
	root.add_child(cam)
	cam.make_current()
	for _i in 40:
		(host.ai_director as Rigs).rigs.begin_frame()
		for key: String in si2._people:
			var w: Dictionary = si2._people[key]
			if w["anim"] != null and all[int(key.substr(1))][1]:
				(w["anim"] as RigAnimator).sit = &"sit"
		await process_frame
	var door: Vector3 = dw["at"]
	var inw := -(dw["n"] as Vector3)
	var fl := float(rm["floor"])
	# from the door at eye height, from the far end, and from straight above with the upper floor cut off
	var shots: Array = [["door", door + inw * 0.9 + Vector3.UP * 1.65, Vector3(mid.x, fl + 0.8, mid.z), 0.05], ["back", Vector3(mid.x * 2.0 - door.x, fl + 1.7, mid.z) - inw * 0.5, Vector3(mid.x, fl + 0.6, mid.z), 0.05],
		["above", Vector3(mid.x, fl + 9.0, mid.z + 0.01), Vector3(mid.x, fl, mid.z), 9.0 - 1.9]]
	for sh: Array in shots:
		cam.position = sh[1]
		cam.near = sh[3]
		cam.look_at(sh[2], Vector3.FORWARD if sh[0] == "above" else Vector3.UP)
		for _k in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(String(args["out"]).path_join("inn_s%d_%d_%s.png" % [sv, int(args.get("place", "0")), sh[0]]))
	quit(0)
