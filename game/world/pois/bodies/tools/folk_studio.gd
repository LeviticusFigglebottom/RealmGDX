extends "res://world/pois/bodies/tools/body_studio.gd"
## The folk of a place at their hours, set down, dressed and walked by the game's own code (PoiBodyStand, PlaceFolk, StandIns) on a
## flat ground. Needs a display.
##   godot --path game --script res://world/pois/bodies/tools/folk_studio.gd -- at=windmill:taiga:fjordfolk,wayshrine:temperate_meadow:hearthfolk
##     [hours=7,13,20] [day=3] [walk=6.2] [out=<dir>] [size=1280x720]
## Each place and hour: three quarters, and every person from the front; walk=<hour>: eight pictures of him on his way from that hour's
## spot to the next. The day is the first from `day` on that has everybody the kind can have.

class Flat extends Node3D:
	var overworld: VoxelOverworld = null
	var ai_director: Object = null
	var player_actor: Node3D = null
	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0

class Folk0 extends Node:
	var rigs: CrowdRigFactory = null

const PlaceFolk := preload("res://people/place_folk.gd")


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		_a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var out := String(_a.get("out", ProjectSettings.globalize_path("user://folk")))
	DirAccess.make_dir_recursive_absolute(out)
	var sz := String(_a.get("size", "1280x720")).split("x")
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(int(sz[0]), int(sz[1]))
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.6, 0.8, 30.0))
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.0)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("#a8bcd8")
	we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	root.add_child(sun)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	PoiBody.warm()
	for a: String in String(_a.get("at", "windmill:temperate_meadow:hearthfolk")).split(",", false):
		var q := a.split(":")
		var host := Flat.new()
		root.add_child(host)
		host.overworld = VoxelOverworld.new()
		var dir := Folk0.new()
		dir.rigs = CrowdRigFactory.new(true, StringName(q[2]))
		host.add_child(dir)
		host.ai_director = dir
		host.player_actor = cam
		var stand := PoiBodyStand.new()
		host.add_child(stand)
		stand.setup(host, null, 5, DisplayServer.get_name() != "headless")
		var id := "studio:" + q[0]
		var day := int(_a.get("day", "3"))
		var most := (PlaceFolk.doc()["kinds"][q[0]].get("live", []) as Array).size() + (PlaceFolk.doc()["kinds"][q[0]].get("come", []) as Array).size()
		while PlaceFolk.of({"id": id, "kind": q[0], "key": 5, "day": day, "culture": q[2]}).size() < most and day < 400:
			day += 1
		stand.folk_of = func(_id: String) -> Dictionary: return {"day": day}
		stand.set_rows([{"id": id, "poi": q[0], "pos": Vector3(PoiBody.spot_of(q[0]).x, 0, PoiBody.spot_of(q[0]).y), "ground": {"pos": Vector2.ZERO, "y": 0.0, "yaw": 0.0}}],
			func(_x: float, _z: float) -> String: return q[2], func(_x: float, _z: float) -> String: return q[1])
		_ground(host, {"biome": q[1]}, 0.0, Vector2.ONE)
		for hs: String in String(_a.get("hours", "7,13,20")).split(",", false):
			await _hour(stand, id, cam, sun, we.environment, float(hs), out.path_join("%s_%s_%02d" % [q[0], q[2], int(float(hs))]))
		if _a.has("walk"):
			await _way(stand, id, cam, float(_a["walk"]), out.path_join("%s_%s_way" % [q[0], q[2]]))
		dir.rigs.close()
		var ow := host.overworld
		host.queue_free()
		await process_frame
		ow.free()
	quit()


func _until(stand: PoiBodyStand, id: String, eyes: Array[Vector3], hour: float, night: float) -> void:
	for i in 900:
		stand.tend(eyes, hour, night)
		(stand.get_parent().get(&"ai_director").rigs as CrowdRigFactory).begin_frame()
		await process_frame
		if stand.is_up(id) and not stand._busy.has(id) and i > 20 and bool(stand._up[id].get("met", false)) and (DisplayServer.get_name() == "headless" or stand.people_of(id).all(func(p: String) -> bool: return stand._people.rig_of(p) != null)):
			break
	for i in 12:
		await process_frame


func _hour(stand: PoiBodyStand, id: String, cam: Camera3D, sun: DirectionalLight3D, env: Environment, hour: float, path: String) -> void:
	var night := clampf((hour - 18.5) / 2.0, 0.0, 1.0) if hour > 12.0 else clampf((6.5 - hour) / 1.5, 0.0, 1.0)
	RenderingServer.global_shader_parameter_set(&"sky_night", night)
	env.background_color = Color("#a9c4dc").lerp(Color("#0c1220"), night)
	env.ambient_light_energy = lerpf(0.9, 0.25, night)
	sun.light_energy = lerpf(2.2, 0.15, night)
	sun.light_color = Color("#fff0d4").lerp(Color("#8fa8d8"), night)
	sun.rotation_degrees = Vector3(-lerpf(18.0, 55.0, clampf(1.0 - absf(hour - 12.5) / 6.0, 0.0, 1.0)), 40.0, 0)
	var eyes: Array[Vector3] = [Vector3(0, 0, 12)]
	stand._hour = hour + 6.0                         # a leap: they are where the hour has them
	await _until(stand, id, eyes, hour, night)
	var kind := id.get_slice(":", 1)
	var half := PoiBody.half_of(kind)
	print("FOLK %s %.1f h: %s" % [kind, hour, ", ".join(stand.people_of(id).map(func(p: String) -> String: return "%s at %s" % [p.get_slice("/", 1), stand._up[id]["folk"][p]["spot"]]))])
	for p: Dictionary in PlaceFolk.of({"id": id, "kind": kind, "key": 5, "day": int(stand.folk_of.call(id)["day"]), "culture": "hearthfolk"}):
		print("   %s: %s" % [p["slot"], str(PlaceFolk.at_hour(p, hour))])
	if DisplayServer.get_name() == "headless":
		return
	await _shot(cam, 50.0, Vector3(half.x * 0.9, 2.6, half.y + 6.5), Vector3(0, 1.2, half.y * 0.3), path + ".jpg")
	var n := 0
	for p: String in stand.people_of(id):
		var at := stand._people.pos_of(p)
		var yaw := float(stand._people._people[p]["yaw"]) + 0.45
		await _shot(cam, 42.0, at + Vector3(sin(yaw) * 2.6, 1.5, cos(yaw) * 2.6), at + Vector3(0, 0.95, 0), path + "_p%d.jpg" % n)
		n += 1


func _way(stand: PoiBodyStand, id: String, cam: Camera3D, hour: float, path: String) -> void:
	var eyes: Array[Vector3] = [Vector3(0, 0, 12)]
	stand._hour = hour + 6.0
	await _until(stand, id, eyes, hour, 0.0)
	var one: Array = stand.people_of(id)
	if one.is_empty():
		return
	stand.tend(eyes, hour + PlaceFolk.ROUND_H, 0.0)
	print("WAY %s: %s" % [id, stand._people.on_way(one[0])])
	for i in 8:
		var t := 0.0
		while t < 1.4:
			await process_frame
			t += root.get_process_delta_time()
		var at := stand._people.pos_of(one[0])
		print("   %s" % at.snappedf(0.01))
		if DisplayServer.get_name() != "headless":
			await _shot(cam, 50.0, at + Vector3(3.0, 1.9, 2.6), at + Vector3(0, 0.9, 0), path + "_%d.jpg" % i)
