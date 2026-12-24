extends SceneTree
## Draws any kind's body on any land, by itself, to judge its outline before it is walked to. Needs a display.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##     --script res://world/pois/bodies/tools/body_studio.gd -- kinds=windmill [out=<dir>] [n=3] [lands=temperate_meadow:hearthfolk,taiga:fjordfolk]
##     [state=intact|occupied|abandoned|ruined] [did=help,buy] [marks=tended] [hour=day|dusk|night] [slope=0.08] [prosperity=0.1] [far=1] [size=1280x720]
## Each kind: `n` seeds (each on the next of `lands`) from three quarters, from a man's eyes at its spot, and from 80 m (as the
## player sees it there: what must tell him what it is); far=1 also draws the half-metre body that stands beyond 110 m, near by.
## A picture from Mesa's llvmpipe is NOT GPU-verified: say so where you show it.

var _a := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		_a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var out := String(_a.get("out", ProjectSettings.globalize_path("user://bodies")))
	DirAccess.make_dir_recursive_absolute(out)
	var sz := String(_a.get("size", "1280x720")).split("x")
	root.size = Vector2i(int(sz[0]), int(sz[1]))
	var hour := String(_a.get("hour", "day"))
	var night := 1.0 if hour == "night" else (0.35 if hour == "dusk" else 0.0)
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.6, 0.8, 30.0))
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.0)
	RenderingServer.global_shader_parameter_set(&"sky_night", night)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = {"night": Color("#0c1220"), "dusk": Color("#c98a72")}.get(hour, Color("#a9c4dc"))
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("#a8bcd8")
	we.environment.ambient_light_energy = {"night": 0.12, "dusk": 0.55}.get(hour, 0.9)
	we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-9, 62, 0) if hour == "dusk" else Vector3(-40, 38, 0)
	sun.light_energy = {"night": 0.12, "dusk": 1.7}.get(hour, 2.4)
	sun.light_color = {"night": Color("#8fa8d8"), "dusk": Color("#ff9a58")}.get(hour, Color("#fff0d4"))
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	root.add_child(sun)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	var ow := VoxelOverworld.new()
	ow.night_t = night
	var lands := String(_a.get("lands", "temperate_meadow:hearthfolk,highland_moor:clanfolk,taiga:fjordfolk")).split(",")
	var only := String(_a.get("kinds", "")).split(",", false)
	PoiBody.warm()
	for kind: String in PoiBody.rows():
		if not only.is_empty() and kind not in only:
			continue
		for i in int(_a.get("n", "3")):
			var land := String(lands[i % lands.size()])
			var marks := {"did": {}}
			for d: String in String(_a.get("did", "")).split(",", false):
				marks["did"][d] = 0
			for m: String in String(_a.get("marks", "")).split(",", false):
				marks[m] = true
			var spec := PoiBody.spec_of(kind, 101 + i * 37, land.get_slice(":", 0), land.get_slice(":", 1), {"state": String(_a.get("state", "intact")), "marks": marks, "sky": _sky(), "facts": {"war": false, "famine": false, "prosperity": float(_a.get("prosperity", "1.0")), "years": -1}})
			var slope := float(_a.get("slope", "0.0"))
			var half := PoiBody.half_of(kind)
			spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(x: float, _z: float) -> float: return minf(0.0, (x - half.x) * slope))
			var made := PoiBody.make(spec)
			var u := PoiBodyStand.build(made, true, ow.material(), ow.glow_material(), PoiBody.seen_m(kind))
			var node: Node3D = u["node"]
			root.add_child(node)
			node.position.y = PoiBodyStand.LIFT_M
			_ground(node, spec, slope, half)
			for l: Dictionary in u["lights"]:
				(l["light"] as OmniLight3D).visible = night > 0.0
				(l["light"] as OmniLight3D).light_energy = float(l["energy"]) * (1.0 if night > 0.0 else 0.0)      # by dusk they are lit, as in the valley from half past six
			var tall := PoiBody.tall_m(kind)
			var tris := 0
			for s2 in (made["mesh"] as ArrayMesh).get_surface_count():
				tris += (made["mesh"] as ArrayMesh).surface_get_array_index_len(s2) / 3
			var ftris := 0
			for s3 in (made["far"] as ArrayMesh).get_surface_count():
				ftris += (made["far"] as ArrayMesh).surface_get_array_index_len(s3) / 3
			print("BODY %s %d %s: %.0f ms, %d triangles near, %d far, %d solid, %d parts, hooks %s, %d floated" % [kind, i, land, float(made["ms"]), tris, ftris,
				(made["faces"] as PackedVector3Array).size() / 3, (made["parts"] as Array).size(), ", ".join((made["hooks"] as Array).map(func(h: Dictionary) -> String: return String(h["kind"]))), int(made["floaters"])])
			var spot := PoiBody.spot_of(kind)
			var r := maxf(half.length(), tall * 0.8)
			var mid := Vector3(0, tall * 0.42, 0)
			var tag := "%s_%d%s%s" % [kind, i, "_" + String(_a["state"]) if _a.has("state") else "", "_" + hour if hour != "day" else ""]
			await _shot(cam, 45.0, mid + Vector3(0.75, 0.35, 1.0).normalized() * r * 2.1, mid, out.path_join(tag + ".jpg"))
			await _shot(cam, 70.0, Vector3(spot.x, 1.65, spot.y + 1.5), Vector3(0, clampf(tall * 0.4, 1.0, 4.0), 0), out.path_join(tag + "_eye.jpg"))
			await _shot(cam, 70.0, Vector3(-38.0, 1.65 - (38.0 + half.x) * slope, 70.0), Vector3(0, tall * 0.4, 0), out.path_join(tag + "_80m.jpg"))
			if _a.has("far"):
				for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
					mi.visible = mi.name == "Far" or mi.name == "Floor"
					mi.visibility_range_begin = 0.0
				await _shot(cam, 45.0, mid + Vector3(0.75, 0.35, 1.0).normalized() * r * 2.1, mid, out.path_join(tag + "_far.jpg"))
			node.queue_free()
			await process_frame
	ow.free()
	quit()


func _ground(node: Node3D, spec: Dictionary, slope: float, half: Vector2) -> void:
	var bj := PoiStyle.biome_json(String(spec["biome"]))
	var hx := PoiStyle.group_hexes(String(((bj.get("palette", {}) as Dictionary).get("roles", {}) as Dictionary).get("top", "grass")), bj)
	var col := (Color.html(String(hx[0])) if not hx.is_empty() else Color("#6a7a48")).srgb_to_linear() * VoxelOverworld.ALBEDO_GAIN * 0.4
	col.a = 1.0
	var fm := StandardMaterial3D.new()
	fm.albedo_color = col.linear_to_srgb()
	fm.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.name = "Floor"
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	mi.mesh = pm
	mi.material_override = fm
	node.add_child(mi)
	mi.rotation.z = atan(slope)
	mi.position.y = -half.x * slope - PoiBodyStand.LIFT_M


func _shot(cam: Camera3D, fov: float, at: Vector3, to: Vector3, path: String) -> void:
	cam.fov = fov
	cam.look_at_from_position(at, to, Vector3.UP)
	for _f in 3:
		await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_jpg(path, 0.9)


## The weather that lies on it (PoiSky): sky=snow:3,frost:1,wet:2 ("" the mild day of a spec made by hand).
func _sky() -> Dictionary:
	var said := String(_a.get("sky", ""))
	if said == "":
		return PoiSky.MILD
	var out := PoiSky.MILD.duplicate()
	out["live"] = true
	for t: String in said.split(",", false):
		var n := int(t.get_slice(":", 1))
		out[t.get_slice(":", 0)] = n if out[t.get_slice(":", 0)] is int else n > 0
	return out
