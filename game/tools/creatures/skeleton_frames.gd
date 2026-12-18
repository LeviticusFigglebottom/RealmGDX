extends SceneTree
## Lane creatures: the risen skeleton in the game's own dungeon scene (scenes/dungeon/dungeon.tscn), on its floor and
## between its walls, lit by a torch the tool holds beside it and again by a cool light: the three variants near and
## at ten metres, and every clip as a row of moments. Run with --fixed-fps 30.
##   godot --path game --fixed-fps 30 --script res://tools/creatures/skeleton_frames.gd -- out=<dir> [only=variants,rise,...]

const SIZE := Vector2i(960, 540)
const VARIANTS := {"bare": [[], "bare"], "ragged": [["skeleton_rags", "skeleton_sword"], "peat"], "mailed": [["skeleton_mail", "skeleton_axe"], "tomb"]}
## clip rows: [name, variant, clips in order (a wind-up runs into its blow), moments]
const ROWS := [["heap", "bare", ["heap"], 1], ["rise", "bare", ["rise"], 6], ["idle", "ragged", ["stand"], 3], ["walk", "ragged", ["walk"], 6],
	["blow_1h", "ragged", ["rear", "strike"], 6], ["blow_2h", "mailed", ["rear_2h", "strike_2h"], 6], ["hit", "mailed", ["hurt"], 3],
	["fall", "ragged", ["dead"], 6], ["reassemble", "ragged", ["reassemble"], 6],
	["blow_1h_close", "ragged", ["rear", "strike"], 6, true], ["blow_2h_close", "mailed", ["rear_2h", "strike_2h"], 6, true]]
## The lens stands where a player's eyes would be (the dungeon's own EYE, 1.5 m), 3.5 m off; the close rows 1.8 m off.
const EYE_M := 1.5
const FIGHT_M := 3.5
const CLOSE_M := 1.8

var _out := ""
var _only: PackedStringArray = []
var _d: Node3D = null
var _cam: Camera3D = null
var _torch: OmniLight3D = null
var _cool: OmniLight3D = null
var _rigs := {}
var _at := Vector3.ZERO
var _yaw := 0.0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",", false)
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return _d.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b))


## An open piece of floor near `from`: nothing within `clear` metres of it at knee and at head height. Rings start at
## `first` (1.5 m apart), so the altar itself is never the floor.
func _open_floor(from: Vector3, clear: float, first := 0) -> Vector3:
	var best := Vector3.INF
	var best_room := 0.0
	for ring in range(first, 7):
		for k in 16:
			var c := from + Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0)) * (1.5 * ring)
			var down := _ray(c + Vector3(0, 0.6, 0), c + Vector3(0, -1.0, 0))     # the hall's own floor, not the undercroft
			if down.is_empty():
				continue
			var f: Vector3 = down["position"]
			var room := 99.0
			for j in 16:
				var dir := Vector3(sin(TAU * j / 16.0), 0.0, cos(TAU * j / 16.0))
				for h: float in [0.4, 1.6]:
					var hit := _ray(f + Vector3(0, h, 0), f + Vector3(0, h, 0) + dir * 8.0)
					room = minf(room, (hit["position"] as Vector3).distance_to(f + Vector3(0, h, 0)) if not hit.is_empty() else 8.0)
			if room > best_room:
				best_room = room
				best = f
		if best_room >= clear:
			break
	print("floor at %s, %.1f m clear all round" % [best, best_room])
	return best


## Any standing figure within 2.5 m of the spot (the vault's own delver stands by the altar): out of the picture.
## Figure-sized only (1.2 to 2.4 m high, under 1.2 m across), so walls, braziers and the floor stay.
func _clear_figures() -> void:
	for n: Node in _d.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var bb: AABB = g.global_transform * g.get_aabb()
		var c := bb.get_center()
		if Vector2(c.x - _at.x, c.z - _at.z).length() > 2.5 or bb.size.y < 1.2 or bb.size.y > 2.4 or maxf(bb.size.x, bb.size.z) > 1.2:
			continue
		print("hid figure %s at %s" % [g.get_path(), c])
		g.visible = false


## The longest clear line of sight from the floor spot, for the camera.
func _long_view() -> float:
	var best := 0.0
	var yaw := 0.0
	for j in 32:
		var dir := Vector3(sin(TAU * j / 32.0), 0.0, cos(TAU * j / 32.0))
		var hit := _ray(_at + Vector3(0, 1.3, 0), _at + Vector3(0, 1.3, 0) + dir * 14.0)
		var d := (hit["position"] as Vector3).distance_to(_at + Vector3(0, 1.3, 0)) if not hit.is_empty() else 14.0
		if d > best:
			best = d
			yaw = TAU * j / 32.0
	print("longest view %.1f m" % best)
	_yaw = yaw
	return best


func _light(cool: bool) -> void:
	_torch.visible = not cool
	_cool.visible = cool


func _pose(rig: CreatureRig, clip: String, phase: float) -> void:
	rig.play(clip, 0.0, phase, true)
	for _k in 12:
		rig.set_phase(phase)
		rig.advance(0.02, true)
		rig._cur_phase = phase
	rig.advance(0.0, true)


func _look(target: Vector3, off_yaw: float, dist: float, up: float, fov := 42.0) -> void:
	var y := _yaw + off_yaw
	_cam.fov = fov
	_cam.global_position = target + Vector3(sin(y) * dist, up, cos(y) * dist)
	_cam.look_at(target)
	_cam.make_current()


func _want(n: String) -> bool:
	return _only.is_empty() or n in _only


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(SIZE)
	root.size = SIZE
	DirAccess.make_dir_recursive_absolute(_out)
	_d = (load("res://scenes/dungeon/dungeon.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_d)
	await _frames(90)
	_d.set_process(false)
	_d.set_physics_process(false)
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	# the hero's own body stands by the altar: out of the picture
	var walker: Variant = _d.get(&"_walker")
	if walker is Node3D:
		(walker as Node3D).visible = false
	for k: StringName in [&"vault_hero"]:
		var h: Variant = _d.get(k)
		if h is Node3D:
			(h as Node3D).visible = false
			(h as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
	_cam = Camera3D.new()
	_cam.near = 0.03
	_d.add_child(_cam)
	# The vault hall's stone floor by the altar, where the bones lie in play (VaultFight's heaps are 3 to 7 m from it),
	# not the timber landing the hero starts on.
	var altar: Vector3 = _d.call(&"get_reliquary_altar_position") if _d.has_method(&"get_reliquary_altar_position") else Vector3.ZERO
	if altar == Vector3.ZERO:                       # no reliquary mounted: the altar's cell (dungeon.gd _build_reliquary_bridge)
		altar = _d.call(&"vpos", Vector3(283.5, DungeonBuilder.FY, 196.5))
	print("altar at %s" % altar)
	_at = _open_floor(altar, 4.0, 2)
	var far := _long_view()
	_clear_figures()
	_torch = OmniLight3D.new()
	_torch.light_color = Color(1.0, 0.72, 0.42)
	_torch.light_energy = 2.2
	_torch.omni_range = 7.0
	_torch.shadow_enabled = true
	_d.add_child(_torch)
	_cool = OmniLight3D.new()
	_cool.light_color = Color(0.62, 0.74, 0.95)
	_cool.light_energy = 1.3
	_cool.omni_range = 9.0
	_cool.shadow_enabled = true
	_d.add_child(_cool)
	var side := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	_torch.global_position = _at + side * 1.7 + Vector3(sin(_yaw), 0, cos(_yaw)) * 1.2 + Vector3(0, 1.9, 0)
	_cool.global_position = _at - side * 2.0 + Vector3(sin(_yaw), 0, cos(_yaw)) * 1.5 + Vector3(0, 2.4, 0)
	for v: String in VARIANTS:
		var rig := CreatureRig.new()
		_d.add_child(rig)
		rig.setup("skeleton_risen", VARIANTS[v][0], String(VARIANTS[v][1]))
		rig.visible = false
		_rigs[v] = rig
	# ---- the three together, facing the lens: near, and from as far as the room lets one see (up to ten metres)
	if _want("variants"):
		var i := 0
		for v: String in _rigs:
			var rig: CreatureRig = _rigs[v]
			rig.visible = true
			rig.global_position = _at + side * (float(i) - 1.0) * 1.1
			rig.rotation.y = _yaw
			_pose(rig, "stand", 0.15 + 0.3 * i)
			i += 1
		for cool: bool in [false, true]:
			_light(cool)
			var tag := "cool" if cool else "torch"
			_look(_at + Vector3(0, 0.95, 0), 0.0, FIGHT_M, EYE_M - 0.95)
			await _shot("variants_near_%s" % tag)
			_look(_at + Vector3(0, 0.95, 0), 0.0, minf(far - 0.4, 10.0), 0.6, 38.0)
			await _shot("variants_far_%s" % tag)
			_look(_at + Vector3(0, 0.95, 0), PI, FIGHT_M, EYE_M - 0.95)
			await _shot("variants_back_%s" % tag)
		for v: String in _rigs:
			(_rigs[v] as CreatureRig).visible = false
	# ---- every clip as a row of moments, three quarters on
	for row: Array in ROWS:
		if not _want(String(row[0])):
			continue
		var rig: CreatureRig = _rigs[row[1]]
		rig.visible = true
		rig.global_position = _at
		rig.rotation.y = _yaw + 0.65
		var clips: Array = row[2]
		var n := int(row[3])
		for cool: bool in [false, true]:
			_light(cool)
			for k in n:
				var u := float(k) / float(maxi(1, n - 1)) if n > 1 else 0.0
				var ci := mini(int(u * clips.size()), clips.size() - 1)
				var ph := clampf(u * clips.size() - ci, 0.0, 1.0) if clips.size() > 1 else u
				var c: CreatureMotion.Clip = rig.motion.clips[clips[ci]]
				if c.loop:
					ph = float(k) / float(n)
				rig.speed = c.stride if c.stride > 0.0 else 0.0
				_pose(rig, String(clips[ci]), ph)
				var close: bool = row.size() > 4 and bool(row[4])
				var aim_y: float = 1.1 if close else 0.85
				_look(_at + Vector3(0, aim_y, 0), 0.0, CLOSE_M if close else FIGHT_M, EYE_M - aim_y, 50.0 if close else 42.0)
				await _shot("%s_%s_%d" % [row[0], "cool" if cool else "torch", k])
		rig.visible = false
	print("SKELETON_FRAMES done")
	quit(0)
