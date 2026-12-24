extends SceneTree
## A sheet of places with a body (CtBodies): each kind from its front and from above, by rule from its seed, on flat ground.
## For looking at forms while they are drawn; what it shows under a software driver is NOT GPU-verified.
## Run (needs a display): godot --path game --script res://tools/bodies_sheet.gd -- out=<dir> kinds=a,b seeds=1,2
##   [state=occupied] [gore=low] [culture=hearthfolk] [biome=temperate_meadow] [view=front|top|in|back] [size=640] [night]

var arg := {"out": "", "kinds": "", "seeds": "1,2", "state": "occupied", "gore": "low", "culture": "hearthfolk", "biome": "temperate_meadow", "view": "front,top", "size": "640", "done": ""}
var night := false


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a == "night":
			night = true
		elif a.contains("="):
			arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_run.call_deferred()


func _run() -> void:
	var px := int(arg["size"])
	var kinds: Array = CtBodies.kinds() if arg["kinds"] == "" else Array(String(arg["kinds"]).split(","))
	var seeds: Array = Array(String(arg["seeds"]).split(","))
	var views: Array = Array(String(arg["view"]).split(","))
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px * 3 / 4)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.05, 0.06, 0.1) if night else Color(0.62, 0.70, 0.78)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.3, 0.35, 0.5) if night else Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.35 if night else 0.7
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 38, 0)
	sun.light_energy = 0.08 if night else 1.1
	sun.shadow_enabled = true
	vp.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 160)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.36, 0.45, 0.24)
	ground.material_override = gm
	vp.add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 45
	vp.add_child(cam)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	for kind: String in kinds:
		var sheet := Image.create(px * views.size(), px * 3 / 4 * seeds.size(), false, Image.FORMAT_RGB8)
		for si in seeds.size():
			var spec := {"kind": kind, "seed": int(seeds[si]), "culture": arg["culture"], "biome": arg["biome"], "state": arg["state"], "gore": arg["gore"], "done": Array(String(arg["done"]).split(",", false))}
			var p := CtBodies.prefab(spec)
			var holder := Node3D.new()
			vp.add_child(holder)
			var mi := MeshInstance3D.new()
			mi.mesh = p["mesh"]
			mi.material_override = mat
			holder.add_child(mi)
			for m: Dictionary in p["movers"]:
				var mv := MeshInstance3D.new()
				mv.mesh = m["mesh"]
				mv.material_override = mat
				mv.position = m["pivot"]
				holder.add_child(mv)
			for l: Dictionary in p["lights"]:
				var o := OmniLight3D.new()
				o.position = l["pos"]
				o.light_color = l["color"]
				o.light_energy = l["energy"]
				o.omni_range = l["range"]
				holder.add_child(o)
			var f: Array = CtBodies.FOOT[kind]
			var ext := maxf(maxf(f[0], f[1]), float(f[2]) * 0.62)
			for vi in views.size():
				var look := Vector3(0, float(f[2]) * 0.33, 0)
				match String(views[vi]):
					"front": cam.position = Vector3(ext * 0.75, ext * 0.65 + 1.0, ext * 1.75)
					"back": cam.position = Vector3(-ext * 1.3, ext * 0.8 + 1.0, -ext * 2.0)
					"top":
						cam.position = Vector3(0.0, ext * 2.2, ext * 0.9)
						look = Vector3.ZERO
					"in":
						var e := Vector3(0, 1, 0)
						for hk: Dictionary in p["hooks"]:
							if hk["kind"] == "enter":
								e = hk["pos"]
						cam.position = e + Vector3(0, 1.55, 0.9)
						look = e + Vector3(0.4, 0.9, -3.0)
				cam.look_at(look)
				for _q in 3:
					await process_frame
				await RenderingServer.frame_post_draw
				var img := vp.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(vi * px, si * px * 3 / 4))
			print("%s seed %s: %.0f ms, floaters %d, movers %d, hooks %s" % [kind, seeds[si], p["grow_ms"], p["floaters"], (p["movers"] as Array).size(), str((p["hooks"] as Array).map(func(h: Dictionary) -> String: return h["kind"]))])
			holder.queue_free()
			await process_frame
		sheet.save_png(String(arg["out"]).path_join("%s_%s_%s.png" % [kind, arg["state"], arg["gore"]]))
	quit()
