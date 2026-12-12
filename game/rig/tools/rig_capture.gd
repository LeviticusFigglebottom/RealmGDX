extends SceneTree
## Rendered captures of the rig, all in an EMPTY YARD (RigArena.empty: a flat floor, nothing else in
## frame; BACKLOG "pose captures must be taken in an empty yard"). Windowed; run with --fixed-fps 30.
##   godot --fixed-fps 30 --path game --script res://rig/tools/rig_capture.gd -- <out_dir> [shot ...]
## Shots (default all):
##   poses    - the key poses (stances, guard, yield, heavy windups, crouch, sit) from a 3/4 camera
##   contact  - blade overhead heavy, axe right heavy, axe overhead heavy: the frame a blow lands, with the
##              body frozen at the contact pose by the hit-stop (BACKLOG: swings must visibly reach contact)
##   figures  - every rigged inn figure at its authored pose, in a row
##   views    - 1st-person (viewmodel) and 3rd-person stills
## Writes <shot>_*.png and sheet_<shot>.png (contact sheets). Prints CAPTURE / CONTACT lines.

const S := 1.0 / 16.0

var out := "user://rig_captures"
var shots: Array = []
var arena: RigArena
var cam: Camera3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	shots = args.slice(1) if args.size() > 1 else ["poses", "contact", "figures", "views"]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_size(Vector2i(960, 600))
	arena = RigArena.new()
	arena.empty = true
	root.add_child(arena)
	cam = Camera3D.new()
	cam.fov = 50.0
	arena.add_child(cam)
	cam.make_current()
	await _frames(5)
	for s: String in shots:
		await call("shot_" + s)
	print("RIG CAPTURE done -> ", out)
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(name: String) -> String:
	await RenderingServer.frame_post_draw
	var path := out.path_join(name + ".png")
	root.get_texture().get_image().save_png(path)
	print("CAPTURE ", path)
	return path


func _sheet(name: String, paths: Array, cols: int, cell := Vector2i(480, 300)) -> void:
	var rows := ceili(paths.size() / float(cols))
	var img := Image.create(cell.x * cols, cell.y * rows, false, Image.FORMAT_RGB8)
	img.fill(Color(0.1, 0.1, 0.1))
	for i in paths.size():
		var im := Image.load_from_file(paths[i])
		if im == null:
			continue
		im.convert(Image.FORMAT_RGB8)
		im.resize(cell.x - 4, cell.y - 4, Image.INTERPOLATE_BILINEAR)
		img.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i((i % cols) * cell.x + 2, (i / cols) * cell.y + 2))
	img.save_png(out.path_join("sheet_" + name + ".png"))
	print("SHEET ", out.path_join("sheet_" + name + ".png"))


func _clear() -> void:
	for c in arena.get_children():
		if c is RigActor or c is VoxelRig:
			c.queue_free()
	await _frames(3)


func _look(from: Vector3, at: Vector3) -> void:
	cam.make_current()
	cam.global_position = from
	cam.look_at(at, Vector3.UP)


# ---------- shots ----------

func shot_poses() -> void:
	assert(arena.empty, "pose-sheet capture must run in an empty yard (arena.empty == true)")
	await _clear()
	var paths := []
	var setups := [
		["idle", {}], ["stance_guard", {stance = &"guard", ready = true}], ["stance_flow", {stance = &"flow", ready = true}],
		["stance_press", {stance = &"press", ready = true}], ["block", {block = true}], ["yield", {kneel = true}],
		["blade_overhead_windup", {windup = [&"blade", &"overhead"]}], ["axe_right_windup", {windup = [&"heavy", &"right"]}],
		["axe_overhead_windup", {windup = [&"heavy", &"overhead"]}], ["crouch", {crouch = true}], ["sit_ground", {sit = &"sit_ground"}],
		["downed", {down = true}],
	]
	for s: Array in setups:
		var o: Dictionary = s[1]
		var at := arena.ground(96, 96, 0.3)
		var a := RigWorld.spawn_actor(arena, at, 0.0, arena.mat, arena.glow, RigParts.villager(), &"blade")
		await _frames(10)
		var live_actors := get_nodes_in_group(&"rig_actors").filter(func(n): return not n.is_queued_for_deletion())
		assert(live_actors.size() == 1 and live_actors[0] == a, "pose capture must have only the posed subject in frame (no village NPCs)")
		a.anim.ready = bool(o.get("ready", false))
		if o.has("stance"):
			a.command(&"stance", {"stance": o.stance})
		if o.get("block", false):
			a.command(&"block", {"on": true, "dir": &""})
		if o.get("kneel", false):
			a.command(&"yield", {"to": 0})
		if o.get("crouch", false):
			a.command(&"crouch", {"on": true})
		if o.has("sit"):
			a.command(&"sit", {"pose": o.sit})
		if o.has("windup"):
			a.set_family(o.windup[0])
			await _frames(3)
			a.command(&"attack_press", {"dir": o.windup[1]})   # held: the heavy windup holds at full draw
			await _frames(9)
			_look(at + Vector3(2.2, 1.25, 2.6), at + Vector3(0, 0.75, 0))
			paths.append(await _save("pose_" + s[0]))
			await _clear()
			continue
		if o.get("down", false):
			a._down(Vector3(0, 0, -1))
		await _frames(36)
		_look(at + Vector3(2.2, 1.25, 2.6), at + Vector3(0, 0.75, 0))
		paths.append(await _save("pose_" + s[0]))
		await _clear()
	_sheet("poses", paths, 4)


## The frame a blow lands: the body is frozen at the contact pose by the hit-stop. Side camera.
func shot_contact() -> void:
	var paths := []
	for c: Array in [[&"blade", &"overhead", 1.05], [&"heavy", &"right", 1.15], [&"heavy", &"overhead", 1.15], [&"blade", &"right", 1.05]]:
		var at := arena.ground(96, 96, 0.3)
		var p := RigWorld.spawn_actor(arena, at, PI, arena.mat, arena.glow, RigParts.villager(), c[0])
		var d := RigWorld.spawn_dummy(arena, at + Vector3(0, 0, -float(c[2])), 0.0, arena.mat, arena.glow, RigWorld.look(2), 3)
		d.respawn_time = 30.0
		await _frames(15)
		var landed := [false]
		var gap := [9.0]
		p.hit_dealt.connect(func(info: Dictionary) -> void:
			landed[0] = true
			var seg := p.weapon_segment()
			for h in (info.target as RigActor)._hurt_areas():
				if (h as Hurtbox).zone == info.zone and (h as Node).get_meta(&"bone", &"") == info.bone:
					for k in 17:
						gap[0] = minf(gap[0], (h as Hurtbox).signed_distance((seg[0] as Vector3).lerp(seg[1], k / 16.0)))
			print("CONTACT %s %s heavy=%s zone %s result %s clip_t %.3f gap %.3f m" % [c[0], c[1], info.heavy, info.zone, info.result, info.clip_t, gap[0]]))
		var heavy: bool = c[1] != &"right" or c[0] == &"heavy"
		p.command(&"attack_press", {"dir": c[1]})
		if not heavy:
			p.command(&"attack_release")
		var released := false
		var mid := at + Vector3(0, 0, -float(c[2]) * 0.5)
		_look(mid + Vector3(2.6, 0.9, 0.0), mid + Vector3(0, 0.95, 0))
		for i in 90:
			if heavy and not released and p.fsm.charging and p.fsm.hold >= 0.45:
				p.command(&"attack_release")
				released = true
			await process_frame
			if landed[0]:
				break
		print("CONTACT-SHOT player %s dummy %s cam %s landed %s" % [p.global_position, d.global_position, cam.global_position, landed[0]])
		var tag := "%s_%s%s" % ["axe" if c[0] == &"heavy" else "blade", c[1], "_heavy" if heavy else ""]
		paths.append(await _save("contact_" + tag))
		# The same frozen instant from above and in front (the hit-stop holds the pose): the side view
		# alone cannot show depth.
		_look(mid + Vector3(1.4, 2.3, -1.9), mid + Vector3(0, 0.95, 0))
		paths.append(await _save("contact_" + tag + "_above"))
		await _clear()
	_sheet("contact", paths, 2)


func shot_figures() -> void:
	var cases: Array = [[&"villager", &""], [&"innkeeper", &""], [&"trader", &""], [&"priest", &""], [&"prisoner", &""],
		[&"patron", &"storyteller"], [&"patron", &"dice_drover"], [&"skeleton", &"slumped"], [&"skeleton", &"hung"]]
	var x := 0.0
	for c: Array in cases:
		var rd := RigParts.figure(c[0], null, c[1])
		var rig := VoxelRig.new()
		arena.add_child(rig)
		rig.build(rd, arena.mat, arena.glow)
		rig.set_pose(rd.get("authored_pose", {}))
		var w := 1.3
		rig.global_position = arena.ground(18, 96) + Vector3(x, 0, 0)
		x += w
	await _frames(5)
	var mid := arena.ground(18, 96) + Vector3(x * 0.5 - 0.65, 0, 0)
	_look(mid + Vector3(0, 2.0, 12.0), mid + Vector3(0, 0.8, 0))
	var a := await _save("figures_front")
	_look(mid + Vector3(-6.5, 2.6, 8.5), mid + Vector3(-1.0, 0.8, 0))
	var b := await _save("figures_34")
	_sheet("figures", [a, b], 1, Vector2i(960, 600))
	await _clear()


func shot_views() -> void:
	var at := arena.ground(96, 96, 0.3)
	var pc := RigWorld.spawn_player(arena, at, PI, arena.mat, arena.glow)
	var d := RigWorld.spawn_dummy(arena, at + Vector3(0, 0, -1.6), 0.0, arena.mat, arena.glow, RigWorld.look(3), 4)
	await _frames(20)
	pc.cam.make_current()
	var paths := [await _save("view_fp")]
	pc.set_view(&"tp")
	await _frames(10)
	paths.append(await _save("view_tp"))
	_sheet("views", paths, 2)
	d.queue_free()
	await _clear()
