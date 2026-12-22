extends SceneTree
## Locked on and circling, where rooms are tight: a goblin, a spider and a skeleton of the Hollowbone Barrow and the risen
## bones of the Sunken Vault. The hero walks three quarters of a circle at 2.5 m and at 4 m; at every sample it is asked
## whether the lock holds, whether he and the foe are both in the frame, and whether the lens has a clear line to him (it
## stands in the room and not past a wall). Occupants are held still, a lurking spider set down first.
##   godot --path game --fixed-fps 60 --script res://tools/combat_anim/lock_orbit.gd -- out=<dir> [where=barrow,vault] [kinds=goblin,spider,skeleton]
## Headless it judges the lock alone (no pictures). Exit = kinds whose lock did not take or did not hold.

const RES := Vector2i(1280, 720)
var _out := ""
var _where: PackedStringArray = ["barrow", "vault"]
var _kinds: PackedStringArray = ["goblin", "spider", "skeleton"]
var _bad := 0
var _pc: PlayerController
var _a: RigActor


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("kinds="):
			_kinds = a.substr(6).split(",")
		elif a.begins_with("where="):
			_where = a.substr(6).split(",")
	_main.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _main() -> void:
	AudioServer.set_bus_mute(0, true)
	if _out != "":
		DirAccess.make_dir_recursive_absolute(_out)
	if "barrow" in _where:
		await _barrow()
	if "vault" in _where:
		await _vault()
	quit(_bad)


func _window() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(RES)
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)


func _barrow() -> void:
	var tmp := OS.get_user_data_dir().path_join("lock_orbit_%d" % Time.get_ticks_msec())
	var lv: Node = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	lv.set("valley_seed", 42)
	lv.set("autosave_root", tmp.path_join("saves"))
	lv.set("prefs_dir", tmp.path_join("prefs"))
	lv.set("enable_autosave", false)
	root.add_child(lv)
	while lv.get("player_actor") == null or not bool(lv.get("_ready_done")):
		await process_frame
	await _wait(30)
	_pc = lv.get("player_ctrl")
	_a = lv.get("player_actor")
	_pc.input_enabled = false
	_window()
	lv.call("action_toggle_dungeon")
	await _wait(20)
	var world: ValleyWorld = lv.get("world")
	var best: DungeonBestiary = world.dungeon_bestiary
	best.hold_still = true
	for rec: Dictionary in best.occupants:
		rec.lurk = false
	await _wait(10)
	var teleport := func(p: Vector3) -> void: world.teleport_player(_a, p)
	for kind: String in _kinds:
		# The one of its kind with the most room round it: the fight is judged where it is fought, not in a doorway.
		var pick: Dictionary = {}
		var most := 5
		for r: Dictionary in best.get_lock_on_candidates():
			if not String(r.kind).contains(kind) or not bool(r.valid):
				continue
			var n := _free(r.point, r.feet, 2.5).count(true) + _free(r.point, r.feet, 4.0).count(true)
			if n > most:
				most = n
				pick = r
		if pick.is_empty():
			print("LOCK_ORBIT barrow %s: none with room to circle" % kind)
			_bad += 1
			continue
		await _circle("barrow_" + kind, pick, teleport)
	root.remove_child(lv)
	lv.queue_free()
	await _wait(5)


func _vault() -> void:
	var d: Node = (load("res://scenes/dungeon/dungeon.tscn") as PackedScene).instantiate()
	d.set("player_session_override", 1)
	root.add_child(d)
	await _wait(90)
	_window()
	d.call("mount_vault_fight", true)
	await _wait(10)
	_a = d.get("vault_hero")
	_pc = d.get("vault_hero_pc")
	var vf: Node = d.get("vault_fight")
	if _a == null or _pc == null or vf == null:
		print("LOCK_ORBIT vault: no hero, controller or fight")
		_bad += 1
		return
	_pc.input_enabled = false
	var best: DungeonBestiary = vf.get("bestiary")
	best.wake_dormant(0.0)
	await _wait(200)
	best.hold_still = true
	await _wait(5)
	var pick: Dictionary = {}
	for r: Dictionary in best.get_lock_on_candidates():
		if bool(r.valid) and (pick.is_empty() or (r.pos as Vector3).distance_to(_a.global_position) < (pick.pos as Vector3).distance_to(_a.global_position)):
			pick = r
	if pick.is_empty():
		print("LOCK_ORBIT vault: no bones stand")
		_bad += 1
		return
	await _circle("vault_skeleton", pick, func(p: Vector3) -> void:
		_a.global_position = p
		d.call("notify_body_teleported", _a, p))


func _floor(p: Vector3) -> Vector3:
	var hit := _a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p - Vector3(0, 2.5, 0), 1, [_a.get_rid()]))
	return hit.position + Vector3(0, 0.03, 0) if not hit.is_empty() else p


## Can a man stand at `p` (a capsule's room) with the foe in plain sight?
func _stands(p: Vector3, foe: Vector3) -> bool:
	var space := _a.get_world_3d().direct_space_state
	var sh := CapsuleShape3D.new()
	sh.radius = 0.3
	sh.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.95, 0))
	q.collision_mask = 1
	q.exclude = [_a.get_rid()]
	if not space.intersect_shape(q, 1).is_empty():
		return false
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.4, 0), foe, 1, [_a.get_rid()])).is_empty()


## Which of 72 places on the ring round a foe a man can stand at.
func _free(at: Vector3, ground: Vector3, rad: float) -> Array[bool]:
	var out: Array[bool] = []
	for i in 72:
		out.append(_stands(_floor(ground + Vector3(sin(TAU * i / 72.0), 0, cos(TAU * i / 72.0)) * rad), at))
	return out


func _circle(tag: String, foe: Dictionary, teleport: Callable) -> void:
	var at: Vector3 = foe.point
	var ground: Vector3 = foe.feet
	var samples := 0
	var held := 0
	var both := 0
	var clear := 0
	var shots := 0
	for rad: float in [2.5, 4.0]:
		# The arc a man can walk round it: the longest run of places with room to stand.
		var free := _free(at, ground, rad)
		var run := 0
		var start := 0
		for i in 72:
			var n := 0
			while n < 54 and free[(i + n) % 72]:
				n += 1
			if n > run:
				run = n
				start = i
		if run < 6:
			print("LOCK_ORBIT %s at %.1f m: no room to circle" % [tag, rad])
			continue
		var p0 := _floor(ground + Vector3(sin(TAU * start / 72.0), 0, cos(TAU * start / 72.0)) * rad)
		if _pc.is_locked():
			_pc.press_lock_on()
		teleport.call(p0)
		_pc.set_view(&"tp")
		var yaw := atan2(at.x - p0.x, at.z - p0.z)
		_a.face_yaw = yaw
		_a.rotation.y = yaw
		_pc.cam_yaw = yaw + PI
		_pc.cam_pitch = -0.15
		await _wait(45)
		_pc.press_lock_on()
		if not _pc.is_locked():
			_bad += 1
			print("LOCK_ORBIT %s at %.1f m: THE LOCK DOES NOT TAKE (hero %s, foe %s)" % [tag, rad, str(p0.snappedf(0.01)), str(at.snappedf(0.01))])
			continue
		await _wait(40)
		var ticks := int(TAU * float(run) / 72.0 * rad / (1.6 / 60.0))
		for i in ticks:
			var ang := TAU * (float(start) + float(run - 1) * float(i) / float(ticks)) / 72.0
			var p := _floor(ground + Vector3(sin(ang), 0, cos(ang)) * rad)
			_a.global_position = p
			_a.velocity = Vector3.ZERO
			_a.face_yaw = atan2(at.x - p.x, at.z - p.z)
			await process_frame
			if i % 12 != 0:
				continue
			samples += 1
			held += 1 if _pc.is_locked() else 0
			var cam := _pc.cam
			if cam == null:                      # headless the vault's hero has no lens: only the lock is judged
				both += 1
				clear += 1
				continue
			var vp := Vector2(RES)
			var seen := func(q: Vector3) -> bool:
				if cam.is_position_behind(q):
					return false
				var l := cam.global_transform.affine_inverse() * q
				var k := tan(deg_to_rad(cam.fov) * 0.5)
				return absf(l.y / -l.z) < k * 0.96 and absf(l.x / -l.z) < k * vp.x / vp.y * 0.96
			var chest := p + Vector3(0, 1.15, 0)
			# In his own view (a wall at his back) there is no hero to see: the foe alone counts.
			var see_foe: bool = seen.call(at)
			var in_both: bool = see_foe and (_pc.own_view_t > 0.5 or bool(seen.call(chest)))
			both += 1 if in_both else 0
			var wall := _a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(chest, cam.global_position, 1, [_a.get_rid()]))
			clear += 1 if wall.is_empty() else 0
			if not in_both or not wall.is_empty() or not _pc.is_locked():
				print("LOCK_ORBIT   %s r %.1f sample %d: locked %s, both in frame %s, foe in frame %s, lens clear %s, boom %.2f, own view %.2f" % [tag, rad, samples, str(_pc.is_locked()), str(in_both), str(see_foe), str(wall.is_empty()),
					cam.global_position.distance_to(chest), _pc.own_view_t])
			if _out != "" and DisplayServer.get_name() != "headless" and i % 48 == 0:
				await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				im.save_jpg("%s/%s_%02d.jpg" % [_out, tag, shots], 0.88)
				shots += 1
	if held < samples:
		_bad += 1
	print("LOCK_ORBIT %s (%s): locked %d, both in frame %d, lens clear %d of %d samples" % [tag, String(foe.name), held, both, clear, samples])
