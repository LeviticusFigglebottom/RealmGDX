extends SceneTree
## Films the hero taking a seat on a bench of the Flagon's hall and getting up again: through his own eyes, by the player's camera, from the side.
##   Godot --path game --fixed-fps 60 --script res://tools/motion/bench_film.gd -- out=<dir> [eyes=own,tp,side] [seat=table_1]
## Writes bench_<eye>_<n>.jpg, a picture every third tick.

const S := 7.2
var _lv: Variant
var _a: RigActor
var _pc: PlayerController
var _out := ""
var _eyes: PackedStringArray = ["own", "tp", "side"]
var _seat := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("eyes="):
			_eyes = a.substr(5).split(",")
		elif a.begins_with("seat="):
			_seat = a.substr(5)
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1280, 720)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	_lv.enable_autosave = false
	root.add_child(_lv)
	for i in 60:
		await physics_frame
	var o := ValleyOrientation.of(_lv)
	if o != null:
		if ValleyOrientation.is_asking(_lv):
			o.call("_on_road_choice", "skip")
		o.choose("skip")
	_a = _lv.player_actor
	_pc = _lv.player_ctrl
	for i in 1200:
		if not _lv.world.is_held(_a):
			break
		await process_frame
	for i in 240:
		await process_frame
	_lv.call("action_equip_weapon_in_slot", 1, "arming_sword", "steel", "heater_shield")
	var hud: Variant = _lv.get("hud")
	if hud is CanvasItem or hud is CanvasLayer:
		hud.visible = false
	var places: BelorgardPlaces = (_lv.ai_director as AiDirector).places
	var pick: Dictionary = {}
	for sid: String in places.seat_order.get("inn_tables", []):
		var s: Dictionary = places.seats[sid]
		if _seat == sid or _seat == "" and String(s["holder"]) == "" and pick.is_empty():
			pick = s
	var at := Vector3((pick["pos"] as Vector2).x, 0.0, (pick["pos"] as Vector2).y)
	at.y = _lv.world.ground_y_at(at.x, at.z)
	_lv.world.teleport_player(_a, at + Vector3(0, 0.1, 0) - Vector3(sin(pick["yaw"]), 0, cos(pick["yaw"])) * 1.5)
	for i in 120:
		await process_frame
	at.y = _a.global_position.y
	print("BENCH: %s at %s, he stands at %s" % [pick["id"], at, _a.global_position])
	for eye in _eyes:
		await _film(eye, at, float(pick["yaw"]))
	quit()


func _film(eye: String, at: Vector3, yaw: float) -> void:
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	_lv.world.teleport_player(_a, at - fwd * 1.5 + Vector3(0, 0.05, 0))
	_a.face_yaw = yaw + 0.5
	_pc.cam_yaw = yaw + PI + 0.5
	_pc.cam_pitch = -0.12
	_pc.set_view(&"fp" if eye == "own" else &"tp")
	var cam: Camera3D = null
	if eye == "side":
		cam = Camera3D.new()
		cam.fov = 50.0
		root.add_child(cam)
		cam.look_at_from_position(at - fwd * 0.2 + fwd.cross(Vector3.UP) * 2.1 + Vector3(0, 0.32, 0), at + Vector3(0, 0.62, 0) - fwd * 0.2)
		var line := MeshInstance3D.new()          # the floor, drawn: a line under him, and one beside each of his feet's ways
		var strip := BoxMesh.new()
		strip.size = Vector3(0.012, 0.004, 2.6)
		line.mesh = strip
		var red := StandardMaterial3D.new()
		red.albedo_color = Color(1.0, 0.1, 0.05)
		red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		line.material_override = red
		root.add_child(line)
		line.global_transform = Transform3D(Basis(Vector3.UP, yaw), at + fwd.cross(Vector3.UP) * 0.16 + Vector3(0, 0.004, 0))
		cam.make_current()
	for i in 60:
		await process_frame
	var n := 0
	for i in int(S * 60.0):
		if i == 12:
			print("  %s takes: %s" % [eye, _a.take_seat(at, yaw)])
		if i == 270:
			_press(&"move_back", true)
		if i == 276:
			_press(&"move_back", false)
		if i % 3 == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/bench_%s_%03d.jpg" % [_out, eye, n], 0.85)
			n += 1
		await process_frame
	print("  %s ends: seat %s, at %s, stands %s" % [eye, _a.bench, _a.global_position - at, _a.is_on_floor()])
	if cam != null:
		cam.queue_free()


func _press(what: StringName, on: bool) -> void:
	if on:
		Input.action_press(what)
	else:
		Input.action_release(what)
