extends SceneTree
## Headless proxy for the draw-call budget of the hamlet, inn and dungeon scenes (WS9), for when no window may open.
##   godot --headless --path game --script res://tools/visual_audit/scene_census.gd -- scene=hamlet [out=<file.json>] [times=1]
## Loads the scene as perf_probe.gd does, lets it settle, then for a camera at the local player's eye (8 headings)
## estimates the renderer's draw calls from what it is given, using the calibration in
## docs/visual-audit/BASELINE.md section 5: one call per visible mesh surface (MultiMesh and particles: one per
## surface), plus one per directional shadow split a caster falls in, plus one per omni cube face / spot it falls in.
## The depth prepass is not counted (the calibration shows it adds none). It also reports node counts, shadow casters,
## lights, and (times=1) physics and process time with each child group of the scene paused in turn.
## It is an estimate: the windowed counter (route_perf.gd scenes_only=1) is the gate.

const SCENES := {
	"hamlet": "res://scenes/hamlet/hamlet_demo.tscn",
	"inn": "res://scenes/inn/inn_evening.tscn",
	"dungeon": "res://scenes/dungeon/dungeon.tscn",
}
const _BreakdownT := preload("res://tools/visual_audit/draw_breakdown.gd")
const SETTLE_FRAMES := 120

var _scene := "hamlet"
var _out := ""
var _times := false
var _fov := 70.0
var _physexp := false


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("scene="):
			_scene = a.substr(6)
		elif a.begins_with("out="):
			_out = a.substr(4)
		elif a == "times=1":
			_times = true
		elif a == "physexp=1":
			_physexp = true
		elif a.begins_with("fov="):
			_fov = float(a.substr(4))
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1920, 1080)
	var t0 := Time.get_ticks_msec()
	var s: Node = (load(SCENES.get(_scene, _scene)) as PackedScene).instantiate()
	root.add_child(s)
	for i in SETTLE_FRAMES:
		await process_frame
	print("scene_census: %s loaded and settled in %d ms" % [_scene, Time.get_ticks_msec() - t0])
	if _physexp:
		await _physics_experiments(s)
		quit()
		return
	var eye := _eye()
	var cam := Camera3D.new()
	cam.fov = _fov
	cam.far = 4000.0
	root.add_child(cam)
	cam.make_current()
	var views := {}
	var worst := 0
	for k in 8:
		var yaw := float(eye[1]) + TAU * float(k) / 8.0
		cam.global_position = eye[0]
		cam.look_at(cam.global_position + Vector3(sin(yaw), -0.08, cos(yaw)), Vector3.UP)
		var est := estimate(s, cam)
		views["heading_%d" % (k * 45)] = est
		worst = maxi(worst, int(est["total"]))
	var start: Dictionary = views["heading_0"]
	var doc := {"scene": _scene, "eye": [eye[0].x, eye[0].y, eye[0].z, eye[1]], "estimate_start": start["total"],
		"estimate_worst_heading": worst, "start_by_group": start["by_group"], "census": _BreakdownT.census(s),
		"headings": {}}
	for k: String in views:
		(doc["headings"] as Dictionary)[k] = views[k]["total"]
	print("scene_census: %s start view ~%d calls (main %d, sun %d, omni %d, spot %d), worst heading ~%d" % [_scene,
		start["total"], start["main"], start["sun"], start["omni"], start["spot"], worst])
	var groups: Array = (start["by_group"] as Dictionary).keys()
	groups.sort_custom(func(a: String, b: String) -> bool: return int(start["by_group"][a]) > int(start["by_group"][b]))
	for g: String in groups.slice(0, 25):
		print("scene_census:   %6d  %s" % [int(start["by_group"][g]), g])
	print("scene_census: census ", JSON.stringify(doc["census"]))
	if _times:
		var tg: Dictionary = await _BreakdownT.time_groups(self, s, 60)
		doc["times"] = tg
		print("scene_census: times ", JSON.stringify(tg))
		for sub: Node in s.get_children():
			if sub.get_child_count() > 3 and sub is Node3D:
				var tg2: Dictionary = await _BreakdownT.time_groups(self, sub, 30)
				print("scene_census: times under %s %s" % [sub.name, JSON.stringify(tg2)])
	if _out != "":
		var f := FileAccess.open(_out, FileAccess.WRITE)
		f.store_string(JSON.stringify(doc, "  "))
		f.close()
	quit()


## [eye position, yaw]: the local player's head, facing where the body faces; else the scene camera; else origin.
func _eye() -> Array:
	for n in get_nodes_in_group(&"rig_actors"):
		if n is RigActor and (n as RigActor).slot == 0:
			var a := n as Node3D
			var fy: float = float(a.get("face_yaw")) if a.get("face_yaw") != null else a.global_rotation.y
			return [a.global_position + Vector3(0, 1.6, 0), fy]
	var c := root.get_viewport().get_camera_3d()
	if c != null:
		var f := -c.global_basis.z
		return [c.global_position, atan2(f.x, f.z)]
	return [Vector3(0, 1.6, 0), 0.0]


static func _key(n: Node, top: Node) -> String:
	var chain: Array[String] = []
	var p := n
	while p != null and p != top:
		chain.push_front(_BreakdownT._tidy(p))
		p = p.get_parent()
	return "/".join(chain.slice(0, mini(3, maxi(1, chain.size() - 1))))


## Estimated draw calls for the view of `cam` over everything under `top`.
static func estimate(top: Node, cam: Camera3D) -> Dictionary:
	var planes := cam.get_frustum()
	var eye := cam.global_position
	var fwd := -cam.global_basis.z
	var suns: Array = []
	var omnis: Array = []
	var spots: Array = []
	for l: Node in top.find_children("*", "Light3D", true, false):
		var li := l as Light3D
		if not li.is_visible_in_tree() or not li.shadow_enabled:
			continue
		if li is DirectionalLight3D:
			suns.append(_sun_spheres(li as DirectionalLight3D, cam))
		elif li is OmniLight3D:
			var o := li as OmniLight3D
			if _sphere_in_frustum(planes, o.global_position, o.omni_range):
				omnis.append([o.global_position, o.omni_range, o.omni_shadow_mode])
		elif li is SpotLight3D:
			var sp := li as SpotLight3D
			spots.append([sp.global_position, sp.spot_range, -sp.global_basis.z, deg_to_rad(sp.spot_angle)])
	var main := 0
	var sun := 0
	var omni := 0
	var spot := 0
	var by_group := {}
	for n: Node in top.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or g is Label3D and false:
			continue
		var surf := _surfaces(g)
		if surf == 0:
			continue
		var box := g.global_transform * g.get_aabb()
		var c := box.get_center()
		var r := box.size.length() * 0.5
		var d := eye.distance_to(c)
		if g.visibility_range_end > 0.0 and d - r > g.visibility_range_end + g.visibility_range_end_margin:
			continue
		var calls := 0
		if _sphere_in_frustum(planes, c, r):
			calls += surf
			main += surf
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			for spheres: Array in suns:
				for sp: Array in spheres:
					if _in_sun_split(c, r, sp):
						calls += surf
						sun += surf
			for o: Array in omnis:
				var dv: Vector3 = c - (o[0] as Vector3)
				if dv.length() - r > float(o[1]):
					continue
				var faces := _cube_faces(dv, r) if int(o[2]) == OmniLight3D.SHADOW_CUBE else 2
				calls += faces * surf
				omni += faces * surf
			for s: Array in spots:
				var dv: Vector3 = c - (s[0] as Vector3)
				if dv.length() - r > float(s[1]):
					continue
				if dv.length() > r and (dv.normalized()).dot(s[2]) < cos(float(s[3]) + asin(clampf(r / dv.length(), 0.0, 1.0))):
					continue
				calls += surf
				spot += surf
		if calls > 0:
			var k := _key(g, top)
			by_group[k] = int(by_group.get(k, 0)) + calls
	return {"total": main + sun + omni + spot, "main": main, "sun": sun, "omni": omni, "spot": spot, "by_group": by_group}


static func _surfaces(g: GeometryInstance3D) -> int:
	if g is MeshInstance3D:
		var m := (g as MeshInstance3D).mesh
		return m.get_surface_count() if m != null else 0
	if g is MultiMeshInstance3D:
		var mm := (g as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null or mm.visible_instance_count == 0 or mm.instance_count == 0:
			return 0
		return mm.mesh.get_surface_count()
	if g is GPUParticles3D:
		return (g as GPUParticles3D).draw_passes
	if g is Label3D or g is SpriteBase3D:
		return 1
	if g is CPUParticles3D:
		return 1
	return 1


static func _sphere_in_frustum(planes: Array[Plane], c: Vector3, r: float) -> bool:
	for p: Plane in planes:
		if p.distance_to(c) > r:
			return false
	return true


## Godot fits a sphere round each split's slice of the view frustum and renders casters within it (seen from the sun).
static func _sun_spheres(l: DirectionalLight3D, cam: Camera3D) -> Array:
	var maxd := minf(l.directional_shadow_max_distance, cam.far)
	var cuts: Array[float] = [cam.near]
	match l.directional_shadow_mode:
		DirectionalLight3D.SHADOW_ORTHOGONAL:
			cuts.append(maxd)
		DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS:
			cuts.append(maxd * l.directional_shadow_split_1)
			cuts.append(maxd)
		_:
			cuts.append(maxd * l.directional_shadow_split_1)
			cuts.append(maxd * l.directional_shadow_split_2)
			cuts.append(maxd * l.directional_shadow_split_3)
			cuts.append(maxd)
	var out: Array = []
	var ld := -l.global_basis.z
	var tan_v := tan(deg_to_rad(cam.fov) * 0.5)
	var tan_h := tan_v * 16.0 / 9.0
	var b := cam.global_basis
	for i in cuts.size() - 1:
		var pts: Array[Vector3] = []
		for dd: float in [cuts[i], cuts[i + 1]]:
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					pts.append(cam.global_position + b * Vector3(sx * tan_h * dd, sy * tan_v * dd, -dd))
		var ctr := Vector3.ZERO
		for p in pts:
			ctr += p
		ctr /= float(pts.size())
		var rad := 0.0
		for p in pts:
			rad = maxf(rad, ctr.distance_to(p))
		out.append([ctr, rad, ld])
	return out


static func _in_sun_split(c: Vector3, r: float, sp: Array) -> bool:
	var ctr: Vector3 = sp[0]
	var rad: float = sp[1]
	var ld: Vector3 = sp[2]
	var dv := c - ctr
	var along := dv.dot(ld)
	if along - r > rad:   # beyond the sphere on the far side from the sun: cannot shadow it
		return false
	var lateral := (dv - ld * along).length()
	return lateral - r <= rad


static func _cube_faces(dv: Vector3, r: float) -> int:
	var n := 0
	for ax in 3:
		for sgn: float in [1.0, -1.0]:
			var a := dv[ax] * sgn + r
			if a <= 0.0:
				continue
			var ok := true
			for o in 3:
				if o != ax and absf(dv[o]) - r > a:
					ok = false
			if ok:
				n += 1
	return n


## Physics step time as parts of the scene are switched off cumulatively (what makes physics slow).
func _physics_experiments(s: Node) -> void:
	var classes := {}
	for n: Node in s.find_children("*", "", true, false):
		if n is CollisionObject3D or n is CollisionShape3D:
			var k := n.get_class()
			classes[k] = int(classes.get(k, 0)) + 1
	print("scene_census: physics nodes ", JSON.stringify(classes))
	var t: Array = await _BreakdownT._mean_times(self, 120)
	print("scene_census: physexp A base: phys %.2f proc %.2f ms" % [t[0], t[1]])
	var bodies: Array = s.find_children("*", "CharacterBody3D", true, false)
	for b: Node in bodies:
		b.process_mode = Node.PROCESS_MODE_DISABLED
	t = await _BreakdownT._mean_times(self, 120)
	print("scene_census: physexp B + %d character bodies paused: phys %.2f proc %.2f ms" % [bodies.size(), t[0], t[1]])
	s.process_mode = Node.PROCESS_MODE_DISABLED
	t = await _BreakdownT._mean_times(self, 120)
	print("scene_census: physexp C + whole scene paused: phys %.2f proc %.2f ms" % [t[0], t[1]])
	var areas := 0
	for n: Node in s.find_children("*", "CollisionShape3D", true, false):
		if n.get_parent() is Area3D:
			(n as CollisionShape3D).disabled = true
			areas += 1
	t = await _BreakdownT._mean_times(self, 120)
	print("scene_census: physexp D + %d area shapes off: phys %.2f ms" % [areas, t[0]])
	var st := 0
	for n: Node in s.find_children("*", "CollisionShape3D", true, false):
		if n.get_parent() is StaticBody3D:
			(n as CollisionShape3D).disabled = true
			st += 1
	t = await _BreakdownT._mean_times(self, 120)
	print("scene_census: physexp E + %d static shapes off: phys %.2f ms" % [st, t[0]])
	var cb := 0
	for n: Node in s.find_children("*", "CollisionShape3D", true, false):
		if n.get_parent() is CharacterBody3D:
			(n as CollisionShape3D).disabled = true
			cb += 1
	t = await _BreakdownT._mean_times(self, 120)
	print("scene_census: physexp F + %d body shapes off: phys %.2f ms" % [cb, t[0]])
