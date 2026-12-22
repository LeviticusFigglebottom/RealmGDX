extends SceneTree
## Lane dungeons: the seven spell forms in the seven schools (magic/fx/spell_form_vfx.gd) on a plain stage at dusk: one
## sheet a form, a column a school, a row a moment. GPU:
##   godot --path game --script res://tools/visual_audit/spell_form_frames.gd -- out=<dir> [forms=bolt,cone] [day]

const SCHOOLS := ["heat", "cold", "charge", "water", "earth", "rot", "sanctity"]
const W := 520
const H := 400
## form -> [the moments (s), hand, point, lens, look]
const STAGE := {
	"touch": [[0.1, 0.22, 0.42], Vector3(-0.7, 1.15, 0), Vector3(0.6, 0.75, 0), Vector3(0.4, 1.3, 3.4), Vector3(0.1, 0.8, 0)],
	"bolt": [[0.12, 0.25, 0.42], Vector3(-3.0, 1.3, 0), Vector3(3.0, 0.5, 0), Vector3(0.4, 1.7, 7.0), Vector3(0.2, 0.9, 0)],
	"cone": [[0.15, 0.32, 0.6], Vector3(-2.0, 1.2, 0), Vector3(2.0, 1.0, 0.6), Vector3(0.3, 1.9, 6.0), Vector3(0.1, 1.0, 0)],
	"wave": [[0.3, 0.6, 0.95], Vector3(-3.4, 0.02, -0.6), Vector3(3.2, 0.02, 1.2), Vector3(1.2, 2.2, 7.2), Vector3(0.0, 0.5, 0)],
	"rune": [[0.5, 3.0, 3.35], Vector3(0, 1.0, 1.2), Vector3(0, 0.02, 0), Vector3(0.6, 2.4, 2.4), Vector3(0, 0.1, 0)],
	"ward": [[0.35, 2.4, 3.2], Vector3(0, 0.02, 2.0), Vector3(0, 0.02, 0), Vector3(1.0, 1.7, 4.2), Vector3(0, 1.0, 0)],
	"aura": [[0.5, 1.6, 3.0], Vector3(0, 0, 0), Vector3(0, 0.02, 0), Vector3(0.6, 1.7, 3.8), Vector3(0, 0.9, 0)],
}

var _out := "."
var _args := {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	_out = String(_args.get("out", "."))
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 985)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#26303e") if not _args.has("day") else Color("#9db8cc")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8090a8")
	env.ambient_light_energy = 0.35 if not _args.has("day") else 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.8, 0.0)
	sun.light_energy = 0.45 if not _args.has("day") else 1.6
	sun.light_color = Color("#c0ccf0") if not _args.has("day") else Color("#fff0d8")
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#5c5848")
	gm.roughness = 1.0
	pm.material = gm
	ground.mesh = pm
	world.add_child(ground)
	var who := MeshInstance3D.new()               # something the height of a man, for the aura to go round
	var bm := BoxMesh.new()
	bm.size = Vector3(0.42, 1.65, 0.26)
	bm.material = gm
	who.mesh = bm
	who.position.y = 0.825
	world.add_child(who)
	var cam := Camera3D.new()
	cam.fov = 50.0
	world.add_child(cam)
	cam.make_current()
	var fx := SpellFormVfx.new()
	world.add_child(fx)
	for i in 20:
		await process_frame
	var forms: Array = Array(String(_args.forms).split(",")) if _args.has("forms") else STAGE.keys()
	for form: String in forms:
		var st: Array = STAGE[form]
		var sheet := Image.create(W * SCHOOLS.size(), H * (st[0] as Array).size(), false, Image.FORMAT_RGB8)
		cam.position = st[3]
		cam.look_at(st[4])
		who.visible = form == "aura"
		for si in SCHOOLS.size():
			fx.clear()
			var id := fx.play(SCHOOLS[si], form, st[1], st[2], {life = 6.0} if form == "aura" else {})
			var t := 0.0
			for mi in (st[0] as Array).size():
				var until: float = st[0][mi]
				while t < until:
					await process_frame
					t += root.get_process_delta_time()
					if form == "rune" and mi == 2 and t >= 3.05:
						fx.spring(id)
					if form == "ward" and mi == 2 and t >= 3.0 and not has_meta(&"turned"):
						set_meta(&"turned", true)
						fx.turn_blow(id, Vector3(0.3, 1.3, 0.0))
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				img.resize(W, H, Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(img, Rect2i(0, 0, W, H), Vector2i(si * W, mi * H))
			if has_meta(&"turned"):
				remove_meta(&"turned")
		sheet.save_jpg("%s/form_%s.jpg" % [_out, form], 0.92)
		print("spell_form_frames: ", form)
	OS.kill(OS.get_process_id())
