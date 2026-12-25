extends "res://scenes/valley/tests/test_near_miss.gd"
## Who draws a bow in third person sees what he aims at, and sees his arrow come to it. In the living valley, with his own attack
## button; what he aims at is a place under his crosshair, 5 to 60 m off, uphill and down. Nothing of him (his drawn triangles, and
## the weapon in his hands) is on the line from the lens to it, nor within RING degrees of that line.
##   AC1 at full draw
##   AC2 from the release until the shot has come to it, or down before it, and a tenth of a second more
##   AC3 then the lens goes home
##   AC5 he draws again at once: the lens stays where it is; he turns away or runs off: it goes home while the arrow still flies
##   AC6 held at full draw the view draws in by a tenth to a seventh, slowly, in third person and by his own eyes, and is out again
##        after the shot; with motion reduced it does not
##   AC4 planted: a lens straight behind him, and one that goes home as he lets go, have him before it
##   godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_aim_clear.gd

const FAR: Array[float] = [5.0, 15.0, 24.0, 40.0, 60.0]
const SLOPES: Array[float] = [-20.0, 0.0, 15.0]      # degrees
const RING := 1.0
const ON_IT := 1.5             # degrees the crosshair may be off what he aims at, or the row says nothing

var _skin: Array = []          # [bones, weights, corners] of each piece


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("aim_clear_test")
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	while not lv._ready_done:
		await process_frame
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
	a = lv.player_actor
	for i in 30:
		await physics_frame
	lv.set_live_weather("clear")
	if await _find():
		lv.world.teleport_player(a, stand + Vector3.UP * 0.2)
	else:
		_ok("AC0", false, "no open place")
	lv.player_ctrl.set_view(&"tp")
	for i in 1800:
		await process_frame
		if a.rig._full and a.rig._job == null:
			break
	_ok("AC0", a.rig._full, "his near body is there")
	for arm: String in ["wpn.ranged.longbow", "wpn.thrown.javelin"]:
		await _hold(arm)
		for slope: float in SLOPES:
			for far: float in FAR:
				if arm.ends_with("javelin") and far != 15.0:
					continue
				var r := await _shot(far, slope)
				var who := "%s, %.0f m off, %.0f degrees up" % [arm.get_extension(), far, slope]
				_ok("AC1", r.off < ON_IT and r.drawn == "", "%s, at full draw: %s before it; the crosshair is %.1f degrees off it" % [who, r.drawn if r.drawn != "" else "nothing of him is", r.off])
				_ok("AC2", r.looks > 3 and r.after == "", "%s, until the shot is there: %s before it, in %d of %d looks" % [who, r.after if r.after != "" else "nothing of him is", r.hidden, r.looks])
				if slope == 0.0 and far == 24.0:
					_ok("AC3", r.home < 0.05, "%s: afterwards the lens is %.2f m to his side again" % [who, r.home])
					_ok("AC4", r.behind != "", "planted, a lens straight behind him: %s before it" % (r.behind if r.behind != "" else "nothing of him is"))
					PlayerController.watches_shots = false
					var p := await _shot(far, slope)
					PlayerController.watches_shots = true
					_ok("AC4", p.hidden > 0, "planted, the lens goes home as he lets go: %s before it, in %d of %d looks" % [p.after if p.after != "" else "nothing of him is", p.hidden, p.looks])
	await _hold("wpn.ranged.longbow")
	for what: String in ["draws again", "turns away", "runs off"]:
		var r := await _after(what)
		if what == "draws again":
			_ok("AC5", r.least > 0.7, "he %s: the lens stays %.2f m to his side at least" % [what, r.least])
		else:
			_ok("AC5", r.flew and r.end < 0.1, "he %s: the lens is %.2f m to his side 0.6 s later; the arrow still flies: %s" % [what, r.end, r.flew])
	for view: StringName in [&"tp", &"fp"]:
		lv.player_ctrl.set_view(view)
		for calm: bool in [false, true]:
			lv.player_ctrl.motion_reduction = calm
			var r := await _closer()
			if calm:
				_ok("AC6", absf(r.held - 1.0) < 0.002, "%s, motion reduced: held at full draw what he sees is %.3f times as large" % [view, r.held])
			else:
				_ok("AC6", r.held >= 1.10 and r.held <= 1.15, "%s: held at full draw what he sees is %.3f times as large as when he got there" % [view, r.held])
				_ok("AC6", r.most < 0.35, "%s: the view goes in and out by %.2f degrees in a frame at most" % [view, r.most])
				_ok("AC6", absf(r.after - 1.0) < 0.002, "%s: after the shot it is %.3f times what it was before he drew" % [view, r.after])
		lv.player_ctrl.motion_reduction = false
	print("AIM CLEAR: %d of %d" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## Draws, holds the crosshair on a place `far` off, lets go, and looks at every third frame (each, to begin with) whether he is before that place.
func _shot(far: float, slope: float) -> Dictionary:
	var r := {off = 99.0, drawn = "", behind = "", after = "", looks = 0, hidden = 0, home = 0.0}
	var up := deg_to_rad(slope)
	var at := a.global_position + Vector3.UP * 1.3 + (ahead * cos(up) + Vector3.UP * sin(up)) * far
	a.vitals.reset()
	lv.last_projectile_fired = {}
	Input.action_press(&"attack")
	for i in 110:
		_look(at)
		await physics_frame
		await process_frame
	var ray := lv._player_aim_ray()
	r.off = rad_to_deg((ray["forward"] as Vector3).angle_to(at - (ray["origin"] as Vector3)))
	var lens := lv.player_ctrl.cam.global_transform
	r.drawn = _before(lens.origin, at)
	r.behind = _before(lens.origin - lens.basis.x.normalized() * lv.player_ctrl._tp_shoulder_cur, at)
	Input.action_release(&"attack")
	var down := 0
	for i in 150:
		_look(at)
		await physics_frame
		await process_frame
		var p: Variant = lv.last_projectile_fired.get("projectile")
		if lv.last_projectile_fired.is_empty():
			if i > 90:
				break
		elif not is_instance_valid(p) or not (p as RangedArrowProjectile).is_flying() \
				or (p as Node3D).global_position.distance_to(a.global_position + Vector3.UP * 1.3) >= far:
			down += 1
		if down > 6:
			break
		if i % 3 == 0 or i < 15:
			r.looks += 1
			var it := _before(lv.player_ctrl.cam.global_position, at)
			if it != "":
				r.hidden += 1
				r.after = it
	for i in 130:
		await physics_frame
		await process_frame
	r.home = absf(lv.player_ctrl._tp_shoulder_cur)
	return r


## Holds at full draw for two and a half seconds and lets go. {held: how much larger things are then than as he got there, after: ...
## three seconds after the shot than before he drew, most: the fastest the view narrows or widens while he holds (degrees in a frame)}
func _closer() -> Dictionary:
	var r := {held = 0.0, after = 0.0, most = 0.0}
	var pc := lv.player_ctrl
	var wide := func() -> float: return tan(deg_to_rad(pc.cam.fov) * 0.5)
	pc.cam_pitch = 0.1
	a.vitals.reset()
	for i in 60:
		await physics_frame
		await process_frame
	var before: float = wide.call()
	Input.action_press(&"attack")
	for i in 200:
		await physics_frame
		await process_frame
		if pc.ranged_draw >= 0.98:
			break
	for i in 14:                     # (the lens is still on its way over his shoulder)
		await physics_frame
		await process_frame
	var full: float = wide.call()
	var was := pc.cam.fov
	for i in 150:
		await physics_frame
		await process_frame
		r.most = maxf(r.most, absf(pc.cam.fov - was))
		was = pc.cam.fov
	r.held = full / float(wide.call())
	Input.action_release(&"attack")
	for i in 330:
		await physics_frame
		await process_frame
	r.after = before / float(wide.call())
	return r


## Shoots high and far, and does something else at once. {least, end: how far the lens is to his side, flew: the arrow still does}
func _after(what: String) -> Dictionary:
	var r := {least = INF, end = 0.0, flew = false}
	var at := a.global_position + Vector3.UP * 1.3 + (ahead * cos(0.5) + Vector3.UP * sin(0.5)) * 60.0
	a.vitals.reset()
	lv.last_projectile_fired = {}
	Input.action_press(&"attack")
	for i in 110:
		_look(at)
		await physics_frame
		await process_frame
	Input.action_release(&"attack")
	for i in 60:
		if not lv.last_projectile_fired.is_empty():
			break
		_look(at)
		await physics_frame
		await process_frame
	if what == "draws again":
		for i in 90:
			if i == 12:
				Input.action_press(&"attack")
			await physics_frame
			await process_frame
			r.least = minf(r.least, lv.player_ctrl._tp_shoulder_cur)
		Input.action_release(&"attack")
	else:
		if what == "runs off":
			Input.action_press(&"move_forward")
			Input.action_press(&"sprint")
		for i in 36 if what == "turns away" else 66:      # (he needs half a second to be running)
			if what == "turns away" and i < 6:
				lv.player_ctrl.cam_yaw += deg_to_rad(8.0)
			await physics_frame
			await process_frame
		var p: Variant = lv.last_projectile_fired.get("projectile")
		r.flew = is_instance_valid(p) and (p as RangedArrowProjectile).is_flying()
		r.end = absf(lv.player_ctrl._tp_shoulder_cur)
		Input.action_release(&"move_forward")
		Input.action_release(&"sprint")
	for i in 130:
		await physics_frame
	return r


## What of him is on the line from `lens` to `at`, or within RING degrees of it: "his body", "what he holds", "".
func _before(lens: Vector3, at: Vector3) -> String:
	var way := (at - lens).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var over := side.cross(way)
	var rays: Array[Vector3] = [way]
	for k in 8:
		rays.append((way + (side * cos(TAU * k / 8.0) + over * sin(TAU * k / 8.0)) * tan(deg_to_rad(RING))).normalized())
	var out := ""
	for of: Array in [["his body", _body()], ["what he holds", _held()]]:
		if (of[1] as PackedVector3Array).is_empty():
			continue
		var mesh := TriangleMesh.new()
		mesh.create_from_faces(of[1])
		for w in rays:
			var hit := mesh.intersect_ray(lens, w)
			if not hit.is_empty() and lens.distance_to(hit["position"]) < lens.distance_to(at):
				out += (" and " if out != "" else "") + String(of[0])
				break
	return out


func _held() -> PackedVector3Array:
	var out := PackedVector3Array()
	if a.weapon != null and is_instance_valid(a.weapon):
		for m: Node in [a.weapon] + a.weapon.find_children("*", "MeshInstance3D", true, false):
			if m is MeshInstance3D and (m as MeshInstance3D).mesh != null and (m as MeshInstance3D).is_visible_in_tree():
				out.append_array((m as MeshInstance3D).global_transform * (m as MeshInstance3D).mesh.get_faces())
	return out


## His body as it is drawn: the skins' corners on their bones.
func _body() -> PackedVector3Array:
	if _skin.is_empty():
		for sk in a.rig.skins:
			for si in sk.mesh.get_surface_count():
				var ar: Array = sk.mesh.surface_get_arrays(si)
				if ar[Mesh.ARRAY_BONES] == null:
					continue
				_skin.append([ar[Mesh.ARRAY_VERTEX], ar[Mesh.ARRAY_BONES], ar[Mesh.ARRAY_WEIGHTS], ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range((ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))])
	var xf: Array[Transform3D] = []
	for i in FigureOps.bone_count():
		xf.append(a.rig.global_transform * a.rig.drawn_bone(i))
	var out := PackedVector3Array()
	for s: Array in _skin:
		var v: PackedVector3Array = s[0]
		var bo: PackedInt32Array = s[1]
		var we: PackedFloat32Array = s[2]
		var per := bo.size() / maxi(v.size(), 1)
		var at := PackedVector3Array()
		at.resize(v.size())
		for i in v.size():
			var p := Vector3.ZERO
			for q in per:
				var w := we[i * per + q]
				if w > 0.0 and bo[i * per + q] < xf.size():
					p += xf[bo[i * per + q]] * v[i] * w
			at[i] = p
		for i: int in s[3]:
			out.append(at[i])
	return out
