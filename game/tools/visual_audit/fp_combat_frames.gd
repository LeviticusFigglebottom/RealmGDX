extends SceneTree
## First-person combat frame audit: the bandit-camp fight through the hero's eyes, in bursts of consecutive
## rendered frames, with a log of everything drawn close to the lens.
##
## Run (never headless; hold the render lock):
##   godot --path game --script res://tools/visual_audit/fp_combat_frames.gd -- out=<dir> [bursts=3] [burst_frames=24] [view=fp|tp]
##
## Each burst starts the frame a bandit within reach begins a wind-up and runs for `burst_frames` consecutive
## frames (no frame skipped), so it holds the telegraph, the blow and whatever the blow throws. Odd bursts are
## taken on guard (block spark), even ones with the guard down (hit on the hero). Per frame the log lists:
##   - every MeshInstance3D the camera draws (visible, on a layer in its cull mask) whose bounds come within
##     NEAR_M of the lens, with its node path, unless it belongs to the view model, to the hero's own rig, to
##     the ground or to a fighter (an enemy's body, weapon and shield are meant to be there);
##   - every burst cube (CombatFeedbackVfx.debug_drawn_cubes) that covers more than MAX_CUBE_SCREEN_FRAC of
##     the screen height, and every burst or telegraph box closer than CUBE_NEAR_M.
## A frame is CLEAN when that list is empty. Meshes inside NEAR_M that the camera does not draw (an arrow
## lodged in the hero is on his first-person hide layer) and meshes with no corner of their box on screen are counted on the last lines, not flagged.
## The run ends with one line: `fp_combat: <n> frames, <clean> clean, longest clean run <k>`.
## Nothing is staged: the valley, the camp and the bandits are the game's own.

const NEAR_M := 1.5
const MAX_CUBE_SCREEN_FRAC := 0.065
const CUBE_NEAR_M := 0.83      # CombatFeedbackVfx.NEAR_CULL_M less one voxel of grid snap
const RES := Vector2i(1920, 1080)

var _out := "user://fp_combat"
var _bursts := 3
var _burst_frames := 24
var _view := &"fp"
var _lv: Node
var _log: Array[String] = []
var _frames_total := 0
var _frames_clean := 0
var _run := 0
var _best_run := 0
var _offscreen_near := {}   # path -> frames it sat inside NEAR_M with no corner of its box on screen
var _hidden_near := {}      # path (digits folded) -> frames it sat inside NEAR_M on a layer the camera skips


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("bursts="):
			_bursts = int(a.substr(7))
		elif a.begins_with("burst_frames="):
			_burst_frames = int(a.substr(13))
		elif a.begins_with("view="):
			_view = StringName(a.substr(5))
	call_deferred("_main")


func _note(s: String) -> void:
	print("fp_combat: ", s)
	_log.append(s)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _actor() -> Node3D:
	return _lv.get("player_actor") as Node3D


func _nearest_bandit() -> Dictionary:
	var ce: Variant = _lv.get("combat_encounters")
	var best := {}
	var bd := 1e9
	for t_v: Variant in ce.call("_all_targets"):
		var t := t_v as Dictionary
		if not String(t.get("id", "")).begins_with("bandit"):
			continue
		var d := (t.get("pos", Vector3.ZERO) as Vector3).distance_to(_actor().global_position)
		if d < bd:
			bd = d
			best = t
	return best


func _main() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("fp_combat_frames: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _seconds(6.0)
	var pc: Variant = _lv.get("player_ctrl")
	pc.set("input_enabled", false)
	_lv.call("set_live_weather", "clear")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(RES)
	await _frames(10)
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	var rig: Variant = _lv.get("atmosphere_rig")
	if rig != null:
		rig.call("set_hour", 12.0, true)

	var world: Variant = _lv.get("world")
	var camp: Dictionary = (world.call("get_combat_anchors") as Dictionary).get("watchtower_bandit_camp", {})
	var c: Vector3 = camp.get("center", Vector3(-42, 20.6, 172))
	var a := _actor()
	var px := c.x + 6.0
	var pz := c.z - 6.0
	world.call("teleport_player", a, Vector3(px, float(world.call("ground_y_at", px, pz)) + 0.4, pz))
	_lv.call("action_equip_weapon_in_slot", 1, "arming_sword", "steel", "heater_shield")
	_lv.call("action_select_weapon_slot", 1)
	await _seconds(1.6)
	pc.call("set_view", _view)
	var fsm: Variant = a.get("fsm")
	fsm.call("set_block", true)

	var done := 0
	var end := Time.get_ticks_msec() + 150000
	var was_windup := false
	while done < _bursts and Time.get_ticks_msec() < end:
		await process_frame
		var e := _nearest_bandit()
		if e.is_empty():
			_note("no bandit left alive")
			break
		_face(e, c)
		var d := ((e.get("pos", c) as Vector3) - a.global_position).length()
		var windup := String(e.get("state", "")) == "windup" and d < 4.5
		if windup and not was_windup:
			var guard := done % 2 == 0
			fsm.call("set_block", guard)
			_note("burst %d (%s): %s winding up at %.2f m" % [done, "on guard" if guard else "guard down", e.get("id", "?"), d])
			await _burst(done, c)
			fsm.call("set_block", true)
			done += 1
			# Stay alive for the next burst.
			var vit: Variant = a.get("vitals")
			if vit != null and (vit as Object).has_method("heal"):
				vit.call("heal", 999.0)
		was_windup = windup
	if done < _bursts:
		_note("WARNING only %d of %d bursts taken" % [done, _bursts])
	for k: String in _offscreen_near:
		_note("off screen, inside %.1f m for %d frames: %s" % [NEAR_M, int(_offscreen_near[k]), k])
	for k: String in _hidden_near:
		_note("not drawn (camera skips its layer), inside %.1f m for %d frames: %s" % [NEAR_M, int(_hidden_near[k]), k])
	_note("%d frames, %d clean, longest clean run %d" % [_frames_total, _frames_clean, _best_run])
	var f := FileAccess.open(_out + "/fp_combat_log.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_log) + "\n")
		f.close()
	quit()


func _face(e: Dictionary, c: Vector3) -> void:
	var a := _actor()
	var pc: Variant = _lv.get("player_ctrl")
	var ep: Vector3 = e.get("pos", c)
	var d := Vector2(ep.x - a.global_position.x, ep.z - a.global_position.z)
	if d.length() > 0.05:
		var n := d.normalized()
		a.set("face_yaw", atan2(n.x, n.y))
		pc.set("cam_yaw", atan2(-n.x, -n.y))
		pc.set("cam_pitch", -0.05)


func _burst(index: int, c: Vector3) -> void:
	var images: Array[Image] = []
	var reports: Array[String] = []
	var cleans: Array[bool] = []
	for i in _burst_frames:
		var e := _nearest_bandit()
		if not e.is_empty():
			_face(e, c)
		await process_frame
		await RenderingServer.frame_post_draw
		images.append(root.get_texture().get_image())
		var rep := _near_report()
		reports.append(rep)
		cleans.append(rep == "")
	for i in images.size():
		var img := images[i]
		if img.get_size() != RES:
			img.resize(RES.x, RES.y, Image.INTERPOLATE_LANCZOS)
		img.save_png("%s/%s_b%d_f%02d.png" % [_out, String(_view), index, i])
		_frames_total += 1
		if cleans[i]:
			_frames_clean += 1
			_run += 1
			_best_run = maxi(_best_run, _run)
		else:
			_run = 0
		_note("  b%d f%02d %s" % [index, i, "CLEAN" if cleans[i] else "DIRTY " + reports[i]])


## "" when the frame is clean, else what is too close or too big.
func _near_report() -> String:
	var cam := root.get_camera_3d()
	if cam == null:
		return "no camera"
	var eye := cam.global_position
	var out := PackedStringArray()
	var pc: Variant = _lv.get("player_ctrl")
	var vm := pc.get("vm") as Node
	var own_rig := _actor()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n == vm or n == own_rig:
			continue
		if n is Node3D and not (n as Node3D).visible:
			continue
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var mi := n as MeshInstance3D
			var gx := mi.global_transform
			var ab := mi.get_aabb()
			var local_eye := gx.affine_inverse() * eye
			var q := local_eye.clamp(ab.position, ab.end)
			var dist := (gx * q).distance_to(eye)
			if dist < NEAR_M and (mi.layers & cam.cull_mask) == 0:
				var key := str(mi.get_path())
				_hidden_near[key] = int(_hidden_near.get(key, 0)) + 1
			elif dist < NEAR_M and not _in_view(cam, gx, ab):
				var okey := str(mi.get_path())
				_offscreen_near[okey] = int(_offscreen_near.get(okey, 0)) + 1
			elif dist < NEAR_M and not _is_ground(mi) and not str(mi.get_path()).contains("/Fighter_"):
				out.append("mesh %s at %.2f m (size %s)" % [str(mi.get_path()), dist, (ab.size * gx.basis.get_scale()).snappedf(0.01)])
		stack.append_array(n.get_children())
	var fx: Variant = _lv.get("combat_feedback_vfx")
	if fx != null and (fx as Object).has_method("debug_drawn_cubes"):
		var fov := deg_to_rad(cam.fov)
		for row_v: Variant in fx.call("debug_drawn_cubes"):
			var row: Dictionary = row_v
			var p: Vector3 = row["pos"]
			var dist := maxf(eye.distance_to(p), 0.01)
			var frac := float(row["size"]) / (2.0 * dist * tan(fov * 0.5))
			if (String(row["kind"]) == "burst" and frac > MAX_CUBE_SCREEN_FRAC) or dist < CUBE_NEAR_M:
				out.append("%s cube %.3f m across at %.2f m = %.1f%% of screen height" % [row["kind"], float(row["size"]), dist, frac * 100.0])
	return "; ".join(out)


## Terrain, water and scatter under the feet are within 1.5 m of a lens 1.6 m up; they are the world, not strays.
## True when any corner or the centre of the mesh's box is inside the camera's frustum.
func _in_view(cam: Camera3D, gx: Transform3D, ab: AABB) -> bool:
	if cam.is_position_in_frustum(gx * ab.get_center()):
		return true
	for i in 8:
		if cam.is_position_in_frustum(gx * ab.get_endpoint(i)):
			return true
	return false


func _is_ground(mi: MeshInstance3D) -> bool:
	var p := str(mi.get_path()).to_lower()
	for key: String in ["terrain", "chunk", "ground", "water", "grass", "scatter", "road", "foliage", "flora", "prop", "sky", "cloud", "weather", "precip", "atmos"]:
		if p.contains(key):
			return true
	return false
