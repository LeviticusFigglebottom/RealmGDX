extends SceneTree
## Visual check of MatterView: the M2 door-burn scene (ember_dart at the cottage door), rendered.
## Run (windowed): godot --path game --fixed-fps 30 --script res://matter/tests/capture_fire.gd
## Saves res://matter/tests/results/fire_<t>s.png at a few moments.

const H := preload("res://magic/tests/harness.gd")
var h: RefCounted
var view: MatterView
var frame := 0
var sub: SubViewport
const SHOTS := {45: "cast", 240: "burning", 420: "open", 600: "smoke"}


func _initialize() -> void:
	h = H.new()
	h.setup()
	var fx = h.fx
	get_root().unfocusable = true
	AudioServer.set_bus_mute(0, true)
	# render into an off-screen SubViewport: works even when the window has no presentable surface
	sub = SubViewport.new()
	sub.size = Vector2i(960, 540)
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(sub)
	var root := Node3D.new()
	sub.add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.05, 0.06, 0.1)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.25, 0.27, 0.35)
	env.environment.glow_enabled = true
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 0.25
	root.add_child(sun)
	view = MatterView.new()
	root.add_child(view)
	view.bind(fx.region)
	view.watch_actors(fx.actors)
	view.watch_magic(h.magic)
	var cam := Camera3D.new()
	root.add_child(cam)
	var door: Vector3 = fx.door_centre()
	cam.position = door + Vector3(2.2, 1.6, 5.5)
	cam.look_at(door + Vector3(0.6, 0.2, 0))
	h.body(1, fx.yard(1.5, 4.0), true)
	h.cast(1, "ember_dart", {point = door})


func _process(_d: float) -> bool:
	frame += 1
	h.run(1)
	view.update(Vector3.ZERO, 1.0 / 30.0)
	if SHOTS.has(frame):
		var img := sub.get_texture().get_image()
		img.save_png("res://matter/tests/results/fire_%s.png" % SHOTS[frame])
		print("saved ", SHOTS[frame], " tick ", h.fx.region.tick, " remesh ", view.stats)
	return frame >= 600
