extends SceneTree
## WS9 scene census, the base of test_ws9_census_<scene>.gd (not a test itself).
##
## Loads one scene headless, lets it settle, and counts what the renderer would be given (draw_breakdown.census):
## visible geometry, mesh surfaces (one draw each per pass), the surfaces of shadow casters (one more draw per sun
## split or omni face each falls in), distinct materials, baked props and the box leaves that could still merge;
## plus scene_census.estimate() for the start view (a model of Forward+'s count: surfaces in view + shadow passes).
##
## THIS IS A PROXY. Godot --headless has no real renderer, so no draw call is counted here; the numbers lock in the
## reduction against regressions. The gate is the windowed perf_budget (route_perf.gd scenes_only=1 and
## tests/overhaul_checks/perf_probe.gd): <= 350 draw calls and >= 60 FPS 1% low at 1920x1080 High, owed to the PC.
##
## A case sets SCENE_ID / SCENE_PATH and BUDGETS in _case() and may override _prepare(scene) and _focus(scene).
## Budgets are "<=" except keys starting with "min_" (">="). Prints one "WS9_CENSUS {json}" line for the README.

const _BreakdownT := preload("res://tools/visual_audit/draw_breakdown.gd")
const _CensusT := preload("res://tools/visual_audit/scene_census.gd")

var scene_id := ""
var scene_path := ""
var settle_frames := 30
var budgets: Dictionary = {}   # key -> limit; "min_<key>" -> lower bound
var focus_path := ""           # optional: a node (by name) whose own census is reported and budgeted as "<name>.<key>"
var extra_focus: Array[String] = []   # more named nodes reported (and budgetable) like focus_path
var waypost_scene_id := ""     # mount the realm-travel waypost as the launcher does in every world ("" = none)

var _passed := 0
var _failed := 0


func _case() -> void:
	pass


## Called with the scene before it enters the tree (seeds, save folders, ...).
func _prepare(_scene: Node) -> void:
	pass


## Called after settling; may move the player or camera to the view the case measures. Awaitable.
func _focus(_scene: Node) -> void:
	pass


## WS9b: a second, "in play" eye ([position, yaw], or [] for none): the middle of where the scene is played
## (the hamlet's green, the taproom, a dungeon hall), measured like the start view: estimate_in_play (its first
## heading) and estimate_in_play_worst (worst of 8 headings).
func _in_play_eye(_scene: Node) -> Array:
	return []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_case()
	call_deferred(&"_run")


func _ok(tag: String, cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, msg])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, msg])
		print("  [FAIL][%s] %s" % [tag, msg])


func _run() -> void:
	print("== test_ws9_census_%s (headless proxy; the windowed perf_budget is the gate) ==" % scene_id)
	root.size = Vector2i(1920, 1080)
	var t0 := Time.get_ticks_msec()
	var ps := load(scene_path) as PackedScene
	_ok("load", ps != null, "%s loads" % scene_path)
	if ps == null:
		_finish()
		return
	var s: Node = ps.instantiate()
	_prepare(s)
	root.add_child(s)
	for _i in settle_frames:
		await process_frame
	if waypost_scene_id != "":
		_mount_waypost(s)
	await _focus(s)
	await process_frame
	_flush_async()
	var c: Dictionary = _BreakdownT.census(s)
	var eye := _eye()
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 4000.0
	root.add_child(cam)
	cam.global_position = eye[0]
	var yaw: float = eye[1]
	cam.look_at(cam.global_position + Vector3(sin(yaw), -0.08, cos(yaw)), Vector3.UP)
	var est: Dictionary = _CensusT.estimate(s, cam)
	c["estimate_start_view"] = int(est["total"])
	var bg: Dictionary = est["by_group"]
	var groups: Array = bg.keys()
	groups.sort_custom(func(a: String, b: String) -> bool: return int(bg[a]) > int(bg[b]))
	var bp: Dictionary = est["by_pass"]
	print("WS9_PASSES %s main %d sun %d omni %d spot %d" % [scene_id, est["main"], est["sun"], est["omni"], est["spot"]])
	for g: String in groups.slice(0, 15):
		print("WS9_GROUP %s %6d  %s  (main/sun/omni/spot %s)" % [scene_id, int(bg[g]), g, str(bp.get(g, []))])
	var by_main: Array = bp.keys()
	by_main.sort_custom(func(a: String, b: String) -> bool: return int(bp[a][0]) > int(bp[b][0]))
	for g: String in by_main.slice(0, 10):
		print("WS9_MAIN %s %4d  %s" % [scene_id, int(bp[g][0]), g])
	var worst := 0
	for k in 8:
		var y := yaw + TAU * float(k) / 8.0
		cam.look_at(cam.global_position + Vector3(sin(y), -0.08, cos(y)), Vector3.UP)
		worst = maxi(worst, int((_CensusT.estimate(s, cam) as Dictionary)["total"]))
	c["estimate_worst_heading"] = worst
	var ip := _in_play_eye(s)
	if ip.size() == 2:
		cam.global_position = ip[0]
		var ipw := 0
		for k in 8:
			var y := float(ip[1]) + TAU * float(k) / 8.0
			cam.look_at(cam.global_position + Vector3(sin(y), -0.08, cos(y)), Vector3.UP)
			var e: Dictionary = _CensusT.estimate(s, cam)
			if k == 0:
				c["estimate_in_play"] = int(e["total"])
				print("WS9_PASSES %s in play main %d sun %d omni %d spot %d at %s" % [scene_id, e["main"], e["sun"], e["omni"], e["spot"], str(ip[0])])
				var ibg: Dictionary = e["by_group"]
				var ig: Array = ibg.keys()
				ig.sort_custom(func(a: String, b: String) -> bool: return int(ibg[a]) > int(ibg[b]))
				for g: String in ig.slice(0, 8):
					print("WS9_GROUP_IN_PLAY %s %6d  %s  %s" % [scene_id, int(ibg[g]), g, str((e["by_pass"] as Dictionary).get(g, []))])
			ipw = maxi(ipw, int(e["total"]))
		c["estimate_in_play_worst"] = ipw
	cam.queue_free()
	var foci: Array[String] = []
	if focus_path != "":
		foci.append(focus_path)
	foci.append_array(extra_focus)
	for fp: String in foci:
		var f := s.find_child(fp, true, false)
		_ok("focus " + fp, f != null, "%s is in the scene" % fp)
		if f != null:
			var fc: Dictionary = _BreakdownT.census(f)
			for k: String in fc:
				c["%s.%s" % [fp, k]] = fc[k]
	print("WS9_CENSUS ", JSON.stringify({"scene": scene_id, "load_ms": Time.get_ticks_msec() - t0, "census": c}))
	var keys: Array = budgets.keys()
	keys.sort()
	for k: String in keys:
		var lo := k.begins_with("min_")
		var key := k.substr(4) if lo else k
		var have: int = int(c.get(key, -1))
		var lim: int = int(budgets[k])
		if lo:
			_ok(k, have >= lim, "%s = %d (at least %d)" % [key, have, lim])
		else:
			_ok(k, have >= 0 and have <= lim, "%s = %d (budget %d)" % [key, have, lim])
	if s.has_method(&"prepare_for_teardown"):
		s.call(&"prepare_for_teardown")
	root.remove_child(s)
	s.queue_free()
	for _i in 3:
		await process_frame
	_finish()


## Shadow casters built on workers (world/light_caster_sets.gd) finish before the census measures, so it counts
## the steady state rather than a frame where a light still falls back to the area casters.
func _flush_async() -> void:
	for n: Node in get_nodes_in_group(&"ws9b_async_casters"):
		n.call(&"flush_pending")


## The launcher's _mount_realm_travel_for_world: the route_perf rows travel through the launcher, so they draw it.
func _mount_waypost(s: Node) -> void:
	var placement := RealmTravelWaypost3D.compute_grounded_placement(waypost_scene_id, s)
	_ok("waypost", bool(placement.get("ok", false)), "the realm-travel waypost has a grounded place in %s" % waypost_scene_id)
	if not bool(placement.get("ok", false)):
		return
	var wp := RealmTravelWaypost3D.new()
	s.add_child(wp)
	wp.build_waypost(waypost_scene_id, placement.get("position", Vector3.ZERO) as Vector3, float(placement.get("yaw_deg", 0.0)), true)


func _finish() -> void:
	print("test_ws9_census_%s: %d passed, %d failed" % [scene_id, _passed, _failed])
	quit(0 if _failed == 0 else 1)


## [eye position, yaw]: the local player's head facing where the body faces; else the scene camera; else origin.
func _eye() -> Array:
	for n in get_nodes_in_group(&"rig_actors"):
		if n is Node3D and n.get("slot") == 0:
			var a := n as Node3D
			var fy: float = float(a.get("face_yaw")) if a.get("face_yaw") != null else a.global_rotation.y
			return [a.global_position + Vector3(0, 1.6, 0), fy]
	var c := root.get_viewport().get_camera_3d()
	if c != null:
		var f := -c.global_basis.z
		return [c.global_position, atan2(f.x, f.z)]
	return [Vector3(0, 1.6, 0), 0.0]
