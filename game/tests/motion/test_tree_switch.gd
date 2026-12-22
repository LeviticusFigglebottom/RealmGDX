extends SceneTree
## Lane prod-motion: the smoothing of bodies between ticks touches nothing but those bodies (12-22: it switched on
## SceneTree.physics_interpolation, and every tree of the valley was drawn on the village square).
##   godot --headless --path game --script res://tests/motion/test_tree_switch.gd
##   godot --path game --script res://tests/motion/test_tree_switch.gd          (with a window: the DRAWN gates too)
##   SWITCH  no script and no setting turns the tree's own interpolation on; nor does a hero or a horse coming in
##   STILL   a smoothed body's nodes stay where the tick put them (hit boxes, sockets), only the picture is between
##   DRAWN   five boxes of a MultiMesh that stood there before the hero came, as the flora does, and of one made after,
##           are drawn where they stand; the planted fault (the tree's switch thrown between the filling of one and the
##           first frame that draws it, as behind the loading card) is caught
##   HIDDEN  a wall and a lamp put up out of sight before he came, moved, and shown after, as a dungeon is, are drawn and
##           light the ground; the planted fault (the switch thrown in the frame they are put up: the lamp is lost) is caught

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, cond: bool, detail: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s -- %s" % ["PASS" if cond else "FAIL", id, detail])


static func _switches(dir: String, out: Array) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and f != "test_tree_switch.gd":
			out.append_array(_lines(FileAccess.get_file_as_string(dir.path_join(f)), dir.path_join(f)))
	for d: String in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			_switches(dir.path_join(d), out)


## Lines that set `physics_interpolation` (not a node's physics_interpolation_mode) to anything but false.
static func _lines(text: String, where: String) -> Array:
	var out: Array = []
	if not text.contains("physics_interpolation"):
		return out
	var re := RegEx.create_from_string("\\bphysics_interpolation\\s*=\\s*(?!=|false\\b)")
	for l: String in text.split("\n"):
		if re.search(l.get_slice("#", 0)) != null:
			out.append("%s: %s" % [where, l.strip_edges()])
	return out


func _run() -> void:
	print("== test_tree_switch ==")
	TickSmooth.on = true
	var hits: Array = []
	_switches("res://", hits)
	_gate("SWITCH scripts", hits.is_empty(), "scripts that turn it on: %s" % str(hits))
	_gate("SWITCH planted", _lines("	tree.physics_interpolation = true\n	n.physics_interpolation_mode = X\n", "x").size() == 1, "a planted line is caught")
	_gate("SWITCH setting", not bool(ProjectSettings.get_setting("physics/common/physics_interpolation", false)), "project setting off")
	var stage := Node3D.new()
	root.add_child(stage)
	var floor_b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(60, 1, 60)
	cs.shape = bs
	cs.position.y = -0.5
	floor_b.add_child(cs)
	stage.add_child(floor_b)
	var windowed := DisplayServer.get_name() != "headless"
	var cam: Camera3D = null
	var early: Array = []
	var room: Node3D = null
	if windowed:
		cam = _stage_camera(stage)
		early = [_boxes(stage, false, 30.0), _boxes(stage, true, 60.0)]      # not drawn yet when he comes in
		room = _hidden_room(stage, 200.0)
	var mat := StandardMaterial3D.new()
	var a: RigActor = RigWorld.spawn_actor(stage, Vector3(0, 0, -14), 0.0, mat, mat, GearLayers.hero_desc(&"soldier"), &"blade")
	var hb := HorseBody.new()
	stage.add_child(hb)
	hb.setup("bramble", HorseTerrain.new(), true)
	hb.mode = &"idle"
	hb.place(Vector3(6, 0, -14), 0.0)
	for _i in 30:
		await process_frame
	_gate("SWITCH bodies", not physics_interpolation and TickSmooth.smooths(a) and TickSmooth.smooths(hb), "a hero and a horse are in, the tree's switch is %s" % ("on" if physics_interpolation else "off"))
	# STILL: walk him; between ticks the picture is behind the node, and no node of his has moved
	Engine.physics_ticks_per_second = 10
	a.command(&"move", {dir = Vector3(0, 0, 1), sprint = false})
	var between := 0
	var moved := 0
	var hand := a.rig.bones[&"hand_r"] as Node3D
	var last_tick := -1
	var last_at := Vector3.ZERO
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2500:
		await process_frame
		if Engine.get_physics_frames() == last_tick and not hand.global_position.is_equal_approx(last_at):
			moved += 1
		last_tick = Engine.get_physics_frames()
		last_at = hand.global_position
		if TickSmooth.at(a).origin.distance_to(a.global_position) > 0.005:
			between += 1
	_gate("STILL", between > 5 and moved == 0, "%d frames drawn between ticks, %d frames in which a node of his moved without a tick" % [between, moved])
	Engine.physics_ticks_per_second = 60
	a.command(&"move", {dir = Vector3.ZERO, sprint = false})
	if not windowed:
		print("  (no window: DRAWN not looked at)")
	else:
		await _drawn(stage, cam, early)
		await _hidden(stage, cam, room)
	print("== test_tree_switch: %d passed, %d failed ==" % [_passed, _failed])
	quit(mini(_failed, 100))


func _stage_camera(stage: Node3D) -> Camera3D:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	stage.add_child(env)
	var cam := Camera3D.new()
	stage.add_child(cam)
	return cam


func _drawn(stage: Node3D, cam: Camera3D, early: Array) -> void:
	cam.make_current()
	var got := await _look(cam, early[0])
	_gate("DRAWN standing before he came, by instance", got == "#####", "boxes seen at their places: %s" % got)
	got = await _look(cam, early[1])
	_gate("DRAWN standing before he came, by buffer", got == "#####", "boxes seen at their places: %s" % got)
	for by_buffer: bool in [false, true]:
		got = await _look(cam, _boxes(stage, by_buffer, 90.0 if by_buffer else 120.0))
		_gate("DRAWN made after, %s" % ("by buffer" if by_buffer else "by instance"), got == "#####", "boxes seen at their places: %s" % got)
	var victim := _boxes(stage, false, 150.0)
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set(&"physics_interpolation", true)
	var bad := await _look(cam, victim)
	set(&"physics_interpolation", false)
	_gate("DRAWN planted", bad != "#####", "the tree's switch thrown before the first draw: %s" % bad)


## A wall and a lamp under one hidden node that is moved to its place while hidden, before a grey board that is always
## there: the wall covers the board's left half, the lamp lights its right.
func _hidden_room(stage: Node3D, y: float) -> Node3D:
	var board := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(12, 6)
	board.mesh = q
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.8, 0.8, 0.8)
	board.material_override = grey
	board.position = Vector3(0, y, -2)
	stage.add_child(board)
	var r := Node3D.new()
	r.visible = false
	stage.add_child(r)
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2, 2, 0.5)
	wall.mesh = bm
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wall.material_override = white
	wall.position = Vector3(-3, 0, 0)
	r.add_child(wall)
	var lamp := OmniLight3D.new()
	lamp.omni_range = 5.0
	lamp.light_energy = 4.0
	lamp.position = Vector3(3, 0, 0)
	r.add_child(lamp)
	r.position = Vector3(0, y, 0)
	return r


func _hidden(stage: Node3D, cam: Camera3D, room: Node3D) -> void:
	room.visible = true
	var got := await _room_seen(cam, room)
	_gate("HIDDEN put up before he came, shown after", got == "wall lamp", "seen: %s" % got)
	# The planted fault: the switch thrown. What is lost is a lamp put up in that very frame, hidden or not; a wall is not,
	# nor what has stood for some frames.
	var bad := {}
	for how: String in ["hidden a while", "hidden, new", "in sight, new"]:
		if how != "hidden a while":
			root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var victim := _hidden_room(stage, 230.0 + 20.0 * bad.size())
		victim.visible = how == "in sight, new"
		if how == "hidden a while":
			for _i in 6:
				await process_frame
		root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		set(&"physics_interpolation", true)
		for _i in 6:
			await process_frame
		victim.visible = true
		bad[how] = await _room_seen(cam, victim)
		set(&"physics_interpolation", false)
	_gate("HIDDEN planted", bad["hidden, new"] != "wall lamp", "the tree's switch thrown, seen: %s" % str(bad))


func _room_seen(cam: Camera3D, room: Node3D) -> String:
	var c := room.global_position
	cam.look_at_from_position(c + Vector3(0, 0, 9), c)
	for _i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var k := Vector2(img.get_size()) / root.get_visible_rect().size
	var wall := img.get_pixelv(Vector2i(cam.unproject_position(c + Vector3(-3, 0, 0.25)) * k)).get_luminance() > 0.9
	var lamp := img.get_pixelv(Vector2i(cam.unproject_position(c + Vector3(3, 0, -2)) * k)).get_luminance() > 0.1
	return " ".join(PackedStringArray((["wall"] if wall else []) + (["lamp"] if lamp else [])))


func _boxes(stage: Node3D, by_buffer: bool, y: float) -> Node3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material = white
	mm.mesh = box
	mm.instance_count = 5
	if by_buffer:
		var buf := PackedFloat32Array()
		for i in 5:
			buf.append_array([1, 0, 0, -4.0 + 2.0 * i, 0, 1, 0, 0, 0, 0, 1, 0])
		mm.buffer = buf
	else:
		for i in 5:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(-4.0 + 2.0 * i, 0, 0)))
	var at := Node3D.new()
	at.position = Vector3(0, y, 0)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	at.add_child(n)
	stage.add_child(at)
	return at


func _look(cam: Camera3D, at: Node3D) -> String:
	var c := at.global_position
	cam.look_at_from_position(c + Vector3(0, 0, 9), c)
	for _i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var out := ""
	for i in 5:
		var p := Vector2i(cam.unproject_position(c + Vector3(-4.0 + 2.0 * i, 0, 0)) * Vector2(img.get_size()) / root.get_visible_rect().size)
		out += "#" if img.get_pixelv(p).get_luminance() > 0.5 else "."
	return out
