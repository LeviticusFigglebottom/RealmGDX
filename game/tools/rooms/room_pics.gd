extends SceneTree
## Rooms at eye height, from inside the door and from the middle, as older journeys have them (_before) and as new ones do (_after):
## the prefab the country draws, its own lights, a sun through the windows and a hearth-side glow. For the eye, needs a window.
##   godot --path game --script res://tools/rooms/room_pics.gd -- out=/abs/dir kinds=tavern,smithy [seed=1] [only=after] [own=1]
## own=1: the house's own lights alone, by night, and its four corners as well.

const EYE := 1.62


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	root.size = Vector2i(1280, 720)
	var sd := int(args.get("seed", "1"))
	var out := String(args.get("out", "user://rooms"))
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.72, 0.84)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.86, 0.9)
	var own := args.has("own")
	env.ambient_light_energy = 0.12 if own else 0.42
	if own:
		env.background_color = Color(0.05, 0.07, 0.13)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if own:                                       # the game's own curve (rendering/atmosphere.gd)
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.tonemap_exposure = 1.3
		env.tonemap_agx_contrast = 1.6
		env.tonemap_agx_white = 10.0
		env.adjustment_enabled = true
		env.adjustment_saturation = 1.22
		env.adjustment_contrast = 1.04
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, 0.6, 0.0)
	sun.shadow_enabled = true
	sun.light_energy = 0.0 if own else 1.1
	root.add_child(sun)
	var ow := VoxelOverworld.new()
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.near = 0.05
	root.add_child(cam)
	cam.make_current()
	for kind: String in String(args.get("kinds", "tavern")).split(","):
		var at := {}                       # the same places to stand in both
		for rev: int in [0, 1]:
			var word := "after" if rev == 1 else "before"
			var part := {"kind": "prop" if kind == "tavern_hall" else "structure", "type": kind, "seed": 11 if kind == "tavern_hall" else sd}
			if kind != "tavern_hall":
				part["style"] = {"culture": "hearthfolk", "biome": "mixed_forest", "wealth": 1 + sd % 3}
			if rev > 0:
				part["rooms"] = rev
			var pf: Dictionary = RegionSites.new().prefab(part)
			var dw := SettlementDoors.doorway_of(pf)
			if kind == "tavern_hall":            # a prop has no door on record: the front door
				dw = {"at": Vector3(0.0, 0.1, 4.5), "n": Vector3(0.0, 0.0, 1.0)}
			if dw.is_empty() or pf.get("mesh") == null:
				print("NO DOOR ", kind)
				break
			var house := Node3D.new()
			root.add_child(house)
			var mi := MeshInstance3D.new()
			mi.mesh = pf["mesh"]
			for si in mi.mesh.get_surface_count():
				mi.set_surface_override_material(si, ow.glow_material() if (mi.mesh as ArrayMesh).surface_get_name(si) == "glow" else ow.material())
			house.add_child(mi)
			for l: Dictionary in pf.get("lights", []):
				var ol := OmniLight3D.new()
				ol.light_color = l["color"]
				ol.light_energy = float(l["energy"])
				ol.omni_range = float(l["range"])
				ol.position = l["pos"]
				ol.shadow_enabled = own
				house.add_child(ol)
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var con := ConcavePolygonShape3D.new()
			con.backface_collision = true
			con.set_faces(pf["col"])
			cs.shape = con
			body.add_child(cs)
			house.add_child(body)
			for _w in 4:
				await physics_frame
			if at.is_empty():
				at = _places(dw)
			var glow := OmniLight3D.new()
			glow.position = (at["mid"] as Vector3) + Vector3.UP * 0.7
			glow.light_color = Color(1.0, 0.85, 0.65)
			glow.light_energy = 0.9
			glow.omni_range = 9.0
			glow.shadow_enabled = true
			if not own:
				house.add_child(glow)
			var shots: Array = [["door", at["door"], at["mid"]], ["mid_l", at["mid"], at["left"]], ["mid_r", at["mid"], at["right"]]]
			if own:                               # level from the door, and from beside it into the near corners
				var n := (dw["n"] as Vector3).normalized()
				var side := Vector3(-n.z, 0.0, n.x)
				shots[0][2] = (at["door"] as Vector3) - n * 2.0 + Vector3.UP * 0.12
				shots.append(["back_l", (at["mid"] as Vector3) + n * 0.4, (at["mid"] as Vector3) + side * 2.0 - n * 1.5])
				shots.append(["back_r", (at["mid"] as Vector3) + n * 0.4, (at["mid"] as Vector3) - side * 2.0 - n * 1.5])
			for s: Array in shots:
				if String(args.get("only", word)) != word:
					break
				cam.position = s[1]
				cam.look_at((s[2] as Vector3) + Vector3.DOWN * (s[1] as Vector3).distance_to(s[2]) * 0.22)
				for _k in 12:
					await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%s_%s_%s.jpg" % [out, kind, s[0], word], 0.88)
			print("SHOT %s %s mid %s" % [kind, word, at["mid"]])
			house.queue_free()
			await process_frame
	quit(0)


## A metre inside the door, the middle of the room as rays at the eye's height find it, and what to look at from there: the
## corners to the left and right of the door's far side.
func _places(dw: Dictionary) -> Dictionary:
	var n := (dw["n"] as Vector3).normalized()
	var door: Vector3 = (dw["at"] as Vector3) - n * 0.9
	var hit := _ray(door + Vector3.UP * 1.4, door - Vector3.UP * 1.5)
	door.y = hit.y + EYE
	var deep := door.distance_to(_ray(door, door - n * 40.0))
	var mid := door - n * minf(deep * 0.5, 5.0)
	var side := Vector3(-n.z, 0.0, n.x)
	var l := mid.distance_to(_ray(mid, mid + side * 40.0))
	var r := mid.distance_to(_ray(mid, mid - side * 40.0))
	mid += side * clampf((l - r) * 0.25, -2.0, 2.0)
	var fl := _ray(mid, mid + Vector3.DOWN * 3.0)
	if absf(fl.y + EYE - door.y) > 0.3:
		mid -= n * -0.8                    # not on a table
	return {"door": door, "mid": mid, "left": mid + side * 3.0 + n * 0.8, "right": mid - side * 3.0 + n * 0.8}


func _ray(from: Vector3, to: Vector3) -> Vector3:
	var h := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
	return h["position"] if not h.is_empty() else to
