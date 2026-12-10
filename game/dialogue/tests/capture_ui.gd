extends SceneTree
## Screenshot check for the dialogue panel and bark labels in the two camera set-ups (first-person and top-down).
## Not headless:
##   godot --path game --fixed-fps 30 --resolution 1280x720 --script res://dialogue/tests/capture_ui.gd -- <out_dir>
## Writes <out_dir>/dialogue_fp.png and <out_dir>/dialogue_top.png. Stand-in capsules mark the speakers; the
## dialogue text and barks are real DialogueService / BarkDirector output for the Brackenford inn cast.

const Seed := preload("res://people/inn_seed.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const Barks := preload("res://dialogue/bark_director.gd")
const PanelT := preload("res://dialogue/ui/dialogue_panel.gd")
const BarkL := preload("res://dialogue/ui/bark_label.gd")

var out_dir := ""
var frame := 0
var cam: Camera3D
var world: Node3D
var phase := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else OS.get_user_data_dir()
	world = Node3D.new()
	root.add_child.call_deferred(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.09, 0.07, 0.06)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.45, 0.35)
	e.ambient_light_energy = 0.6
	env.environment = e
	world.add_child(env)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.6, 0)
	lamp.light_color = Color(1.0, 0.75, 0.45)
	lamp.light_energy = 2.5
	lamp.omni_range = 9.0
	world.add_child(lamp)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.32, 0.22, 0.14)
	floor.material_override = fm
	world.add_child(floor)
	var table := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.4, 0.08, 1.0)
	table.mesh = bm
	table.position = Vector3(0, 0.75, 0)
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.45, 0.3, 0.18)
	table.material_override = tm
	world.add_child(table)
	var s = Seed.build()
	var player: int = s.player_join(0, "Aaron Wayfarer", {"location": s.venue})
	s.advance_ticks(60)
	var svc = Svc.new(s)
	var cast := {&"mags": Vector3(-0.8, 0, -0.9), &"brannoc": Vector3(0.9, 0, -0.9), &"tobble": Vector3(1.6, 0, 0.6)}
	var colours := [Color(0.55, 0.3, 0.5), Color(0.75, 0.6, 0.2), Color(0.4, 0.45, 0.3)]
	var i := 0
	var heads := {}
	for k: StringName in cast:
		var m := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.25
		cm.height = 1.3
		m.mesh = cm
		m.position = cast[k] + Vector3(0, 0.65, 0)
		var mm := StandardMaterial3D.new()
		mm.albedo_color = colours[i]
		m.material_override = mm
		world.add_child(m)
		heads[s.person_by_key(k)] = cast[k] + Vector3(0, 1.3, 0)
		i += 1
	var barks = Barks.new(s)
	barks.bark.connect(func(sid: int, text: String, pri: int, _kind: String, dur: float) -> void:
		if heads.has(sid):
			BarkL.spawn(world, heads[sid], text, 30.0, pri, sid))
	var hearers := [{"id": player, "pos": Vector3(0, 1.6, 2.2)}]
	for t in 40:
		barks.update(0.5, hearers, heads)
	barks.say(s.person_by_key(&"brannoc"), "bark.tavern", 40, player)
	barks.update(0.5, hearers, heads)
	var panel = PanelT.new()
	panel.player_id = player
	root.add_child.call_deferred(panel)
	var mags: int = s.person_by_key(&"mags")
	svc.response.connect(func(_pid: int, r: Dictionary) -> void: panel.show_response.call_deferred(r))
	svc.choose(player, mags, "open")
	svc.choose(player, mags, "topic:rumours")
	cam = Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(0, 1.6, 2.4)
	cam.look_at_from_position(cam.position, Vector3(0, 1.0, -0.6))
	cam.current = true


func _process(_dt: float) -> bool:
	frame += 1
	if frame == 20 and phase == 0:
		_save("dialogue_fp.png")
		cam.look_at_from_position(Vector3(0, 9.0, 4.5), Vector3(0, 0, -0.2))
		phase = 1
		frame = 0
	elif frame == 10 and phase == 1:
		_save("dialogue_top.png")
		quit(0)
	return false


func _save(name: String) -> void:
	var img := root.get_texture().get_image()
	var p := out_dir.path_join(name)
	img.save_png(p)
	print("saved ", p)
