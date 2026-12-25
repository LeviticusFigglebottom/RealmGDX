extends "res://rig/tests/test_cloak_falls.gd"
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_cloak_film_foot.gd
## Pictures (a window), from the set-up of cv.gd: strips of frames that follow each other.
## Measuring only, in the living valley by keys: cloak, arming sword and heater, as he starts; what jerks the hem, what goes through it.
var lv: LivingValley
var _high := -INF
var _hem_top := 0.0
var quick := false
var ride := false
var bare := false
var rest := false
var tipped := 0.0
var horse: HorseBody
var out_dir := "user://"
var cam: Camera3D
var lens := Vector3.ZERO
var _exact: Array = []
var _cells := 0.0
var _met := 0


func _run() -> void:
	create_timer(285.0, true, false, true).timeout.connect(func() -> void: quit(2))
	root.size = Vector2i(1280, 720)
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out_dir = s.trim_prefix("out=")
		if s == "old":
			VoxelRig.cloak_by_ankle = true
			VoxelRig.cloak_jerks = true
			VoxelRig.cloak_flies = true
		if s == "short":
			FigureBody.CLOAK_BELOW = 0.0
		quick = quick or s == "quick"
		ride = ride or s == "ride"
		bare = bare or s == "bare"
		rest = rest or s == "rest"
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("cloak_valley")
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	while not lv._ready_done:
		await process_frame
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	var a := lv.player_actor
	var g := lv.valley_gear.gear
	for base: String in (["clo.cloak", "wpn.blade.arming"] if bare else ["clo.cloak", "wpn.blade.arming", "shd.heater"]):
		var it := GearMaker.make(g.ledger.data, base, GearMaker.context(lv.session, 0, "middling", 700))
		print("  ", base, " ", str(g.equip(int(g.ledger.add_item(0, it).get("item_id", 0)))).left(80))
	for i in 1800:
		await process_frame
		if a.rig._full and a.rig._job == null and a.rig._sway.has(VoxelRig.CLOAK_LOW):
			break
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space
	var out := a.global_position
	for i in 160:             # open, level ground
		var p := out + Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * (90.0 + i * 0.8)
		p.y = lv.world.ground_y_at(p.x, p.z)
		var bad := 0.0
		for k in 12:
			for far: float in [6.0, 20.0, 35.0]:
				var q := p + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 12.0) * far
				bad = maxf(bad, absf(lv.world.ground_y_at(q.x, q.z) - p.y) / far)
		if bad < 0.12:
			lv.world.teleport_player(a, p + Vector3.UP * 0.1)
			print("  he stands at %s, grade %.2f" % [p, bad])
			break
	lv.player_ctrl.set_view(&"tp")
	lv.hud.visible = false
	cam = Camera3D.new()
	cam.fov = 40.0
	root.add_child(cam)
	for i in 60:
		await physics_frame
	if ride:
		var vm := ValleyMounts.of(lv)
		vm.grant_horse(0, "bramble", "earned")
		vm.saddle_horse(0)
		horse = vm.body(0)
		horse.place(a.global_position + Vector3(1.5, 0.1, 0.0), lv.player_ctrl.cam_yaw)
		for i in 20:
			await physics_frame
		vm.mount(0)
		for i in 150:
			await physics_frame
	if rest:
		await _rests(a)
		print("FILM CLOAK DONE")
		quit()
		return
	var eyes := [["behind", Vector3(0.0, 0.45, -3.3)], ["side45", Vector3(-2.35, 0.35, -2.35)], ["side", Vector3(-3.3, 0.3, -0.2)], ["front", Vector3(0.6, 0.35, 3.3)]]
	for eye: Array in eyes:
		lens = (eye[1] as Vector3) * (1.35 if ride else 1.0)
		var goes := [["trot", [&"move_forward"], 0.0, 110, false], ["canter", [&"move_forward", &"sprint"], 0.0, 90, false], ["gallop", [&"move_forward", &"sprint"], 0.0, 240, false]] if ride \
			else [["walk", [&"move_forward"], 0.0, 90, false], ["run", [&"move_forward", &"sprint"], 0.0, 90, false], ["turning", [&"move_forward"], 1.6, 60, false], ["about", [&"move_forward"], 0.0, 60, true], ["stop", [&"move_forward", &"sprint"], 0.0, 60, false]]
		for go: Array in goes:
			await _take(a, "%s%s_%s" % ["bare_" if bare else "", go[0], eye[0]], go[1], go[2], go[3], go[4])
	print("FILM CLOAK DONE")
	quit()


## Twelve frames, each the third, from behind and beside him.
func _take(a: RigActor, what: String, keys: Array, turn: float, from: int, about := false) -> void:
	tipped = 0.0
	for i in 30:
		await physics_frame
	for k: StringName in keys:
		Input.action_press(k)
	var strip := Image.create(12 * 300, 420, false, Image.FORMAT_RGB8)
	for f in from + 36:
		lv.player_ctrl.cam_yaw += turn / 60.0
		if about and f == from:
			lv.player_ctrl.cam_yaw += PI
		if f == from and what.contains("stop"):
			for k: StringName in keys:
				Input.action_release(k)
		await physics_frame
		await process_frame
		var on := a.rig.sockets.get(&"shield_back") as Node3D
		if on != null and on.has_meta(&"lies"):
			tipped = maxf(tipped, rad_to_deg(on.basis.get_rotation_quaternion().angle_to((on.get_meta(&"lies") as Transform3D).basis.get_rotation_quaternion())))
		var b := a.rig.global_transform.basis.orthonormalized() if f < from or not about else cam.get_meta(&"b") as Basis
		cam.set_meta(&"b", b)
		var mid := a.global_position + Vector3.UP * (0.5 if ride else 0.8)
		cam.global_position = mid + b * lens
		cam.look_at(mid)
		cam.make_current()
		if f >= from and (f - from) % 3 == 0:
			if DisplayServer.get_name() == "headless":
				continue
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var h := im.get_height()
			var w := int(h * 300.0 / 420.0)
			im = im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, h))
			im.resize(300, 420, Image.INTERPOLATE_LANCZOS)
			strip.blit_rect(im, Rect2i(0, 0, 300, 420), Vector2i((f - from) / 3 * 300, 0))
	for k: StringName in keys:
		Input.action_release(k)
	print("FILM CLOAK %s: %.1f m/s, %s, stowed %s, the board tipped %.1f degrees at most" % [what, (horse.velocity() if ride else a.velocity).length(), horse.gait if ride else &"on foot", a.rig.stowed, tipped])
	if DisplayServer.get_name() != "headless":
		strip.save_jpg("%s/%s_%s.jpg" % [out_dir, "short" if FigureBody.CLOAK_BELOW < 0.5 else "long", what], 0.92)


## Crouched and still, crouched and going, on his way onto a bench of the inn, and on it: two frames of each, from three sides.
func _rests(a: RigActor) -> void:
	var eyes := {"behind": Vector3(0.0, 0.45, -2.6), "side45": Vector3(-1.85, 0.5, -1.85), "side": Vector3(-2.6, 0.35, -0.2), "front": Vector3(0.5, 0.4, 2.6)}
	var home := a.global_position
	var pick := {}
	var places: BelorgardPlaces = (lv.ai_director as AiDirector).places
	for sid: String in places.seat_order.get("inn_tables", []):
		var s: Dictionary = places.seats[sid]
		if String(s["holder"]) == "" and pick.is_empty():
			pick = s
	for eye: String in eyes:
		lens = eyes[eye]
		var strip := Image.create(8 * 300, 420, false, Image.FORMAT_RGB8)
		lv.world.teleport_player(a, home)
		for i in 60:
			await physics_frame
		Input.action_press(&"crouch")
		for i in 70:
			await physics_frame
		await _still(a, strip, 0, 0.55, 24)
		Input.action_press(&"move_forward")
		for i in 60:
			await physics_frame
		await _still(a, strip, 2, 0.55, 18)
		print("FILM CLOAK crouched %s: %s, %.1f m/s" % [eye, a.crouched, a.velocity.length()])
		Input.action_release(&"move_forward")
		Input.action_release(&"crouch")
		for i in 40:
			await physics_frame
		var at := home
		var yaw := a.face_yaw
		if not pick.is_empty():
			at = Vector3((pick["pos"] as Vector2).x, 0.0, (pick["pos"] as Vector2).y)
			yaw = float(pick["yaw"])
			at.y = lv.world.ground_y_at(at.x, at.z)
		var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
		lv.world.teleport_player(a, at - fwd * 1.5 + Vector3(0, 0.1, 0))
		a.face_yaw = yaw
		for i in 120:
			await process_frame
			await physics_frame
		at.y = a.global_position.y
		print("  the bench: %s, he takes it: %s" % [pick.get("id", "none"), a.take_seat(at, yaw)])
		for i in 90:
			await physics_frame
		await _still(a, strip, 4, 0.6, 30)
		for i in 150:
			await physics_frame
		await _still(a, strip, 6, 0.6, 30)
		print("FILM CLOAK seated %s: %s" % [eye, a.on_seat()])
		a.leave_seat()
		for i in 120:
			await physics_frame
		if DisplayServer.get_name() != "headless":
			strip.save_jpg("%s/%srest_%s.jpg" % [out_dir, "bare_" if bare else "", eye], 0.92)


func _still(a: RigActor, strip: Image, n: int, up: float, apart: int) -> void:
	for k in 2:
		for i in apart:
			await physics_frame
			await process_frame
		var b := a.rig.global_transform.basis.orthonormalized()
		var mid := a.global_position + Vector3.UP * up
		cam.global_position = mid + b * lens
		cam.look_at(mid)
		cam.make_current()
		await process_frame
		if DisplayServer.get_name() == "headless":
			continue
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var h := im.get_height()
		var w := int(h * 300.0 / 420.0)
		im = im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, h))
		im.resize(300, 420, Image.INTERPOLATE_LANCZOS)
		strip.blit_rect(im, Rect2i(0, 0, 300, 420), Vector2i((n + k) * 300, 0))
