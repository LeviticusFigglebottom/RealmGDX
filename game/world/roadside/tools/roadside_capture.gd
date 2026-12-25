extends SceneTree
## Side views of the roadside props, one picture a culture (its milestone, its fingerpost with three named arms, a
## grave of each of its burial forms) and one of the cairns and carts, built by RegionRoadside.build_block exactly as
## a page block builds them. Needs a real renderer:
##   REALM_ROADSIDE_SHOTS=<dir> xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##     --script res://world/roadside/tools/roadside_capture.gd

var shots: Array = []
var shot := -1
var wait := 0
var stage: Node3D = null
var out_dir := ""
var cam: Camera3D = null


func _initialize() -> void:
	out_dir = OS.get_environment("REALM_ROADSIDE_SHOTS")
	var raw: Variant = ThemeData.load_json(RegionRoadside.DATA_REL)
	var rules: Dictionary = raw
	var cultures: Array = (rules["cultures"] as Dictionary).keys().filter(func(k: String) -> bool: return k != "doc")
	cultures.sort()
	for c: String in cultures:
		shots.append(["culture", c])
	shots.append(["misc", ""])
	root.size = Vector2i(1280, 720)


func _process(_dt: float) -> bool:
	if wait > 0:
		wait -= 1
		if wait == 0:
			var img := root.get_viewport().get_texture().get_image()
			img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
			var nm := "props_%s.png" % (shots[shot][1] if shots[shot][0] == "culture" else "cairns_carts")
			img.save_png(out_dir.path_join(nm))
			print("saved ", nm)
		return false
	if stage != null:
		stage.queue_free()
		stage = null
	shot += 1
	if shot >= shots.size():
		quit(0)
		return true
	_build(shots[shot])
	wait = 12
	return false


func _build(spec: Array) -> void:
	stage = Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#9cb8d0")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.8)
	e.ambient_light_energy = 0.6
	env.environment = e
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.2
	stage.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#5c7c2c")
	ground.material_override = gm
	stage.add_child(ground)
	var rs := RegionRoadside.new()
	rs.rules = ThemeData.load_json(RegionRoadside.DATA_REL)
	var items: Array = []
	var title := ""
	if spec[0] == "culture":
		var c: String = spec[1]
		var cs := rs.culture_style(c)
		title = "%s: %s milestone, fingerpost, graves" % [c, cs["shape"]]
		items.append({"kind": "milestone", "pos": Vector2(-3.2, 0), "face": Vector2(0, 1), "radius": 0.5, "culture": c,
			"prefab": "milestone|%s|%s|%s|%s" % [cs["shape"], cs["stone"], cs["mark"], cs["mark_kind"]], "text": "Belorgard\n%s" % rs.numeral(3, c)})
		items.append({"kind": "signpost", "pos": Vector2(0, -0.6), "face": Vector2(0, 1), "radius": 0.6, "culture": c,
			"prefab": "post|%s|%s" % [cs["post"], cs["cap"]], "arm_prefab": "arm|%s" % cs["arm"],
			"arms": [{"dir": Vector2(1, 0.25).normalized(), "text": "Thistlecombe " + rs.say_distance(500.0, c)},
				{"dir": Vector2(-1, 0.3).normalized(), "text": "Belorgard " + rs.say_distance(900.0, c)},
				{"dir": Vector2(0.2, -1).normalized(), "text": "The Greyfell Rise"}], "text": ""})
		var forms := {}
		var cul: Dictionary = DataRoot.load_json("cultures/%s.json" % c)
		for b: String in (cul.get("death_customs", {}) as Dictionary).get("burial", {}):
			forms[String(rs.rules["graves"]["burial_forms"].get(b, "headstone"))] = true
		var x := 3.0
		for f: String in forms:
			var stone := String(cs["post"]) if f in ["post", "stake"] else String(cs["stone"])
			items.append({"kind": "grave", "pos": Vector2(x, 0.4), "face": Vector2(0, 1), "radius": 0.7, "prefab": "grave|%s|%s|0" % [f, stone], "text": ""})
			x += 2.0
	else:
		title = "travellers' cairns, resting and broken carts"
		items.append({"kind": "cairn", "pos": Vector2(-5, 0), "face": Vector2(0, 1), "radius": 0.9, "prefab": "cairn|0", "text": ""})
		items.append({"kind": "cairn", "pos": Vector2(-2.6, 0), "face": Vector2(0, 1), "radius": 0.9, "prefab": "cairn|1", "text": ""})
		items.append({"kind": "cart", "pos": Vector2(0.8, 0), "face": Vector2(0, 1), "radius": 1.8, "prefab": "cart|resting|0", "text": ""})
		items.append({"kind": "cart", "pos": Vector2(5.2, 0), "face": Vector2(0, 1), "radius": 1.8, "prefab": "cart|broken|0", "text": ""})
	rs.items = items
	var sm := ShaderMaterial.new()
	sm.shader = ResourceLoader.load("res://shaders/voxel.gdshader") as Shader
	sm.set_shader_parameter(&"conditions", 0.0)
	sm.set_shader_parameter(&"sky_occlusion", 0.0)
	var glow := ShaderMaterial.new()
	glow.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader") as Shader
	var res := rs.build_block(Rect2(-40, -40, 80, 80), func(_x: float, _z: float) -> float: return 0.0, true, sm, glow)
	stage.add_child(res["node"] as Node3D)
	(res["body"] as Node).free()
	var lbl := Label3D.new()
	lbl.text = title
	lbl.pixel_size = 0.006
	lbl.position = Vector3(0, 3.4, -1.5)
	lbl.modulate = Color.BLACK
	lbl.outline_size = 0
	stage.add_child(lbl)
	cam = Camera3D.new()
	cam.fov = 50
	cam.look_at_from_position(Vector3(0.6, 1.9, 8.2), Vector3(0.6, 1.1, 0))
	stage.add_child(cam)
	cam.current = true
