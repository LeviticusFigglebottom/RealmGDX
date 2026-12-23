extends "res://tools/region/region_ride.gd"
## The walk test of the outlying settlements, in the real game (launcher, New Journey, High, 1920x1080):
##   REALM_REGION=1 godot --path game --script res://world/settlement/tools/settlement_walk.gd -- out=<dir> \
##       --saves-root=<dir> --prefs-dir=<dir> [only=hamlet_3]
## From where New Journey puts the player: walk to the roads, ride the horse along them to the nearest settlement
## (or `only`), go in to its centre, talk to the nearest resident, try the nearest stall and the inn's bed and door,
## and ride back. Nothing is teleported unless the walker stands stuck, and every such nudge is logged as STUCK with
## its place. Prints one "WALK:" line per step and writes walk.json and pictures along the way.

var _only := ""
var _steps: Array = []
var _lv: Node = null
var _world: ValleyWorld = null
var _pc: PlayerController = null
var _stuck_n := 0


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			_only = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	var menu := _menu()
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	var t0 := Time.get_ticks_msec()
	menu.call("launch_new_world")
	while _valley() == null and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	await _seconds(8.0)
	_lv = _valley()
	if _lv == null:
		print("WALK: no valley")
		quit(1)
		return
	_world = _lv.get("world")
	_rg = _world.region
	if _rg == null or _rg.design == null or _rg.design.settlement_recs.is_empty():
		print("WALK: no settlements (set REALM_REGION=1)")
		quit(1)
		return
	_rider = _lv.get("player_actor") as RigActor
	_pc = _lv.get("player_ctrl") as PlayerController
	_pc.set("input_enabled", false)
	var orient := ValleyOrientation.of(_lv)
	if orient != null:
		if ValleyOrientation.is_asking(_lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
		await _seconds(0.5)
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	_lv.call("set_live_weather", "clear")
	var session: Object = _lv.get("session")
	var start := _p2()
	_step("start", true, "at (%.0f, %.0f), place '%s', hamlet index here %d" % [start.x, start.y, str(session.call("settlement_name")),
		_world.hamlet_containing(_rider.global_position)])
	await _save("w00_start")
	# ---- the road graph: every road of the design, cut to 6 m steps, joined where two come within 14 m.
	var pts := PackedVector2Array()
	var adj: Array = []
	var splines: Dictionary = _rg.design.road_splines
	for id: Variant in splines:
		_add_poly(pts, adj, splines[id] as PackedVector2Array)
	var n_roads := pts.size()
	for rec0: Dictionary in _rg.design.settlement_recs:
		for st: Dictionary in rec0["streets"]:
			_add_poly(pts, adj, st["points"] as PackedVector2Array)
	for i in pts.size():
		for j in range(i + 1, pts.size()):
			if not (adj[i] as Array).has(j) and pts[i].distance_to(pts[j]) < 14.0:
				(adj[i] as Array).append(j)
				(adj[j] as Array).append(i)
	var from_i := _nearest(pts, start)
	var tree := _dijkstra(pts, adj, from_i)
	var dist: PackedFloat32Array = tree[0]
	var prev: PackedInt32Array = tree[1]
	var best: Dictionary = {}
	var best_d := INF
	var best_i := -1
	for rec1: Dictionary in _rg.design.settlement_recs:
		var gi := _nearest(pts, rec1["pos"] as Vector2)
		var crow := start.distance_to(rec1["pos"] as Vector2)
		_step("route to " + String(rec1["hamlet_id"]), dist[gi] < 1e8, "'%s' (%s, %s, %s): %.0f m by road, %.0f m straight; the road graph's nearest point is %.0f m from its centre" % [
			String(rec1.get("name", "")), rec1["trade"], rec1["centre"], rec1["pattern"], dist[gi], crow, pts[gi].distance_to(rec1["pos"] as Vector2)])
		if (_only == "" and dist[gi] < best_d) or String(rec1["hamlet_id"]) == _only:
			best = rec1
			best_d = dist[gi]
			best_i = gi
	if best.is_empty() or best_d > 1e8:
		_step("a road to a settlement", false, "no settlement is joined to the player's start by the road graph (%d road points, nearest to start %.0f m away)" % [n_roads, pts[from_i].distance_to(start)])
		_finish()
		return
	var path := PackedVector2Array()
	var k := best_i
	while k >= 0:
		path.append(pts[k])
		k = prev[k]
	path.reverse()
	path.append(best["pos"] as Vector2)
	var hid := String(best["hamlet_id"])
	physics_frame.connect(_drive)
	# ---- on foot to the road, then the horse.
	var ok := await _go(path.slice(0, mini(path.size(), 6)), false, "on foot to the road")
	await _save("w01_on_the_road")
	var vm := ValleyMounts.of(_lv)
	vm.grant_horse(0)
	_horse = vm.body(0)
	var d0 := (path[mini(6, path.size() - 1)] - _p2()).normalized()
	_horse.mode = &"idle"
	_horse.place(Vector3(_p2().x + 1.6, _world.ground_y_at(_p2().x + 1.6, _p2().y), _p2().y), atan2(d0.x, d0.y))
	await _seconds(0.4)
	var mres: Dictionary = vm.mount(0)
	_step("mount the horse", vm.is_mounted(0), str(mres).left(160))
	var t_ride := Time.get_ticks_msec()
	var rest := path.slice(mini(5, path.size() - 1))
	var seg := maxi(1, rest.size() / 4)
	for part in 4:
		var a := part * seg
		var b := rest.size() if part == 3 else (part + 1) * seg + 1
		if a >= rest.size():
			break
		ok = await _go(rest.slice(a, b), true, "ride, part %d of 4" % (part + 1))
		await _save("w0%d_ride_%d" % [part + 2, part + 1])
	var here := _p2()
	_step("arrive at " + hid, here.distance_to(best["pos"] as Vector2) < 20.0, "%.0f s in the saddle for %.0f m; now %.0f m from its centre; hamlet index here %d; place name now '%s'; active settlement id %d (the record's %d)" % [
		(Time.get_ticks_msec() - t_ride) / 1000.0, best_d, here.distance_to(best["pos"] as Vector2), _world.hamlet_containing(_rider.global_position),
		str(session.call("settlement_name")), int(session.get("active_settlement_id")), int(best["settlement_id"])])
	if vm.is_mounted(0):
		vm.dismount(0, true)
	_horse = null
	await _seconds(1.0)
	await _save("w06_arrived")
	# ---- talk to the nearest resident.
	var sc: SettlementCrowd = SettlementTalk.crowd_of(_lv)
	var agents: Array = sc.drawn_agents() if sc != null else []
	_step("people here", not agents.is_empty(), "%d residents drawn; crowd counts %s" % [agents.size(), str(sc.counts) if sc != null else "no crowd"])
	if not agents.is_empty():
		var who: SettlementCrowd.Agent = null
		for ag: SettlementCrowd.Agent in agents:
			if who == null or ag.pos2.distance_to(_p2()) < who.pos2.distance_to(_p2()):
				who = ag
		for _try in 40:
			if who.pos2.distance_to(_p2()) < 1.7:
				break
			await _go(PackedVector2Array([_p2(), who.pos2]), false, "", 1.5, 1.5)
		var dv := who.pos2 - _p2()
		_rider.set("face_yaw", atan2(dv.x, dv.y))
		_pc.set("cam_yaw", atan2(-dv.x, -dv.y))
		await _seconds(0.4)
		_lv.call("action_context_interact")
		await _seconds(1.5)
		var talk := SettlementTalk.of(_lv)
		var resp: Dictionary = talk.last_response
		_step("talk to " + who.name, talk.is_open(), "%.1f m away; panel open %s; says: %s; choices: %s" % [who.pos2.distance_to(_p2()), talk.is_open(),
			str(resp.get("text", resp.get("line", ""))).left(220), str((resp.get("choices", []) as Array).map(func(c: Variant) -> String:
				return String((c as Dictionary).get("id", "")) if c is Dictionary else str(c)))])
		await _save("w07_talk")
		if talk.is_open():
			for ch: String in ["news", "rumour", "ask_news"]:
				for c2: Variant in resp.get("choices", []):
					if c2 is Dictionary and String((c2 as Dictionary).get("id", "")) == ch:
						var r2 := talk.choose(ch)
						_step("ask: " + ch, not r2.is_empty(), str(r2.get("text", r2.get("line", ""))).left(220))
			talk.close()
			await _seconds(0.5)
	# ---- the nearest stall, then the inn's bed.
	var svc := SettlementServices.of(_lv)
	var points: Array = SettlementServices.points_of(_rg.design, SettlementServices.kit_of(_lv))
	for kind: String in ["stall", "bed"]:
		var pt: Dictionary = {}
		for q: Dictionary in points:
			if String(q["kind"]) == kind and String(q["settlement"]) == String(best["id"]):
				if pt.is_empty() or _flat(q["pos"]).distance_to(_p2()) < _flat(pt["pos"]).distance_to(_p2()):
					pt = q
		if pt.is_empty():
			_step("a %s here" % kind, false, "none in this settlement's list")
			continue
		await _go(PackedVector2Array([_p2(), _flat(pt["pos"])]), false, "on foot to the %s" % kind, 1.2)
		var before := _flat(pt["pos"]).distance_to(_p2())
		_lv.call("action_context_interact")
		await _seconds(1.2)
		var shown := not (svc.get("_card_ctx") as Dictionary).is_empty()
		_step("use the %s" % kind, shown, "%.1f m from its point (%.1f, %.1f), seller '%s'; a card is up: %s" % [before, (pt["pos"] as Vector3).x,
			(pt["pos"] as Vector3).z, String(pt.get("seller", "")), shown])
		await _save("w08_%s" % kind)
		if svc.has_method("close_card"):
			svc.call("close_card")
		await _seconds(0.4)
	# ---- in by the inn's door.
	for dr: Dictionary in SettlementDoors.doors_of(_rg.design, best, SettlementServices.kit_of(_lv)):
		if String(dr["kind"]) != "inn":
			continue
		var outp := _flat(dr["outside"])
		var inp := _flat(dr["inside"])
		# 0.8 m past the inside step (about 1.9 m in from the door plane): the coaching inn's first table and bench stand
		# 2.4 m in, straight in line with its door, and a point 2 m past the step lay in them (SETTLEMENTS.md 18).
		var deep := inp + (inp - outp).normalized() * 0.8
		await _go(PackedVector2Array([_p2(), outp]), false, "", 0.8)
		# The walk stops within 0.3 m of the point; it stopped at 0.8 m (its old arrival radius) while the pass wanted
		# 0.6, so a clear way failed (settle round four: rays from where it stopped to the point were clear).
		await _go(PackedVector2Array([_p2(), inp, deep]), false, "", 0.3, 8.0)
		var got := _p2().distance_to(deep) < 0.6
		_step("walk in by the inn's door", got, "door from the %s, walk_in %s; ended %.1f m from a point 0.8 m past the inside step; player at (%.1f, %.1f, %.1f), door sill y %.1f" % [
			String(dr["source"]), str(dr.get("walk_in")), _p2().distance_to(deep), _rider.global_position.x, _rider.global_position.y, _rider.global_position.z, (dr["door"] as Vector3).y])
		if not got:
			# What stops the walker: rays from the player toward the point at knee, hip and chest height.
			var sp3 := _rider.get_world_3d().direct_space_state
			var from_xz := _p2()
			for hh: float in [0.35, 0.7, 1.2]:
				var y0 := _rider.global_position.y + hh
				var q := PhysicsRayQueryParameters3D.create(Vector3(from_xz.x, y0, from_xz.y), Vector3(deep.x, y0, deep.y))
				q.exclude = [_rider.get_rid()] if _rider is CollisionObject3D else []
				var hit := sp3.intersect_ray(q)
				print("WALK: inn way at %.2f m up: %s" % [hh, "clear" if hit.is_empty() else "%s at %.2f m (%s)" % [str(hit["position"]),
					from_xz.distance_to(Vector2(hit["position"].x, hit["position"].z)), str((hit["collider"] as Object).get_meta(&"part", (hit["collider"] as Node).name if hit["collider"] is Node else "?"))]])
			print("WALK: inn door %s, inside step %s, goal %s" % [str(dr["door"]), str(inp), str(deep)])
		await _save("w09_inn_door")
		await _go(PackedVector2Array([_p2(), inp, outp]), false, "", 0.8, 8.0)
		break
	# ---- and back.
	var back := path.duplicate()
	back.reverse()
	await _go(PackedVector2Array([_p2(), back[1]]), false, "on foot back to the road", 3.0)
	_horse = vm.body(0)
	var d1 := (back[mini(4, back.size() - 1)] - _p2()).normalized()
	_horse.mode = &"idle"
	_horse.place(Vector3(_p2().x + 1.6, _world.ground_y_at(_p2().x + 1.6, _p2().y), _p2().y), atan2(d1.x, d1.y))
	await _seconds(0.4)
	vm.mount(0)
	t_ride = Time.get_ticks_msec()
	ok = await _go(back.slice(1), true, "ride back")
	if vm.is_mounted(0):
		vm.dismount(0, true)
	await _seconds(1.0)
	_step("back at the start", _p2().distance_to(start) < 30.0, "%.0f s; %.0f m from where the journey began; place name '%s'; hamlet index here %d" % [
		(Time.get_ticks_msec() - t_ride) / 1000.0, _p2().distance_to(start), str(session.call("settlement_name")), _world.hamlet_containing(_rider.global_position)])
	await _save("w10_back")
	physics_frame.disconnect(_drive)
	_finish()


func _finish() -> void:
	print("WALK: stuck %d times" % _stuck_n)
	_write("walk.json", {"steps": _steps, "stuck": _stuck_n})
	quit()


func _step(what: String, ok: bool, how: String) -> void:
	_steps.append({"step": what, "ok": ok, "how": how})
	print("WALK: [%s] %s - %s" % ["ok" if ok else "FAIL", what, how])


func _p2() -> Vector2:
	return Vector2(_rider.global_position.x, _rider.global_position.z)


func _flat(v: Variant) -> Vector2:
	var p: Vector3 = v
	return Vector2(p.x, p.z)


## Walks or rides `poly`; true when the end is reached within `near` metres. A walker who has not moved 1 m in 5 s is
## STUCK: logged with the place, photographed the first three times, then set down on the next point of the path.
func _go(poly: PackedVector2Array, riding: bool, label: String, near := 6.0, limit_s := 0.0) -> bool:
	if poly.size() < 2:
		return true
	var length := 0.0
	for i in poly.size() - 1:
		length += poly[i].distance_to(poly[i + 1])
	var budget := limit_s if limit_s > 0.0 else length / (4.0 if riding else 2.0) + 20.0
	_path = poly
	_goal = 1
	var t_end := Time.get_ticks_msec() + int(budget * 1000.0)
	var last := _p2()
	var last_ms := Time.get_ticks_msec()
	var end := poly[poly.size() - 1]
	while Time.get_ticks_msec() < t_end and _p2().distance_to(end) > near:
		await process_frame
		if riding and _horse != null:
			var f := _horse.forward()
			_pc.set("cam_yaw", atan2(-f.x, -f.z))
		elif _rider.move_dir.length() > 0.1:
			_pc.set("cam_yaw", atan2(-_rider.move_dir.x, -_rider.move_dir.z))
		if Time.get_ticks_msec() - last_ms > 5000:
			if _p2().distance_to(last) < 1.0 and limit_s <= 0.0:
				_stuck_n += 1
				var gp := poly[mini(_goal, poly.size() - 1)]
				print("WALK: STUCK %s at (%.1f, %.1f, y %.1f), going to (%.1f, %.1f); collision live here %s, at the goal %s" % [label, _p2().x, _p2().y,
					_rider.global_position.y, gp.x, gp.y, _rg.collision_live(_p2().x, _p2().y), _rg.collision_live(gp.x, gp.y)])
				print("WALK: why: %s" % _why_stuck(gp, riding))
				if _stuck_n <= 3:
					await _save("stuck_%d" % _stuck_n)
				await _until(func() -> bool: return _rg.collision_live(gp.x, gp.y), 30.0)
				var to := Vector3(gp.x, _world.ground_y_at(gp.x, gp.y) + 0.4, gp.y)
				if riding and _horse != null:
					_horse.place(to, _horse.rotation.y)
				else:
					_world.teleport_player(_rider, to)
				_goal = mini(_goal + 1, poly.size())
			last = _p2()
			last_ms = Time.get_ticks_msec()
	_path = PackedVector2Array()
	_rider.move_dir = Vector3.ZERO
	_rider.sprint = false
	var ok := _p2().distance_to(end) <= near
	if label != "":
		_step(label, ok, "%.0f m of path, ended %.1f m from its end at (%.1f, %.1f)" % [length, _p2().distance_to(end), _p2().x, _p2().y])
	return ok


## What stands before him: the horse's own refusal with her numbers, and the first solid on a line to the next point, from the shin
## to over the horse's chest (its node, its place and the kind of the plant or site it belongs to when it says so).
func _why_stuck(gp: Vector2, riding: bool) -> String:
	var out := PackedStringArray()
	var at := _rider.global_position if not riding or _horse == null else _horse.global_position
	var d := (gp - Vector2(at.x, at.z)).normalized()
	if riding and _horse != null:
		var f := _horse.forward()
		out.append("the horse refuses '%s' (refusals %s), at (%.2f, %.2f, %.2f) heading (%.2f, %.2f), speed %.2f" % [
			_horse.call("_blocked_along", f, 1.0), str(_horse.refusals), at.x, at.y, at.z, f.x, f.z, _horse.speed])
		d = Vector2(f.x, f.z)
	var gs := PackedStringArray()
	for k in 9:
		gs.append("%.2f" % _world.ground_y_at(at.x + d.x * 0.4 * k, at.z + d.y * 0.4 * k))
	out.append("ground every 0.4 m ahead %s" % " ".join(gs))
	for h: float in [0.3, 0.6, 0.9, 1.2]:
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, h, 0), at + Vector3(d.x * 4.0, h, d.y * 4.0), 0xFFFFFFFF)
		q.exclude = [_rider.get_rid()]
		var hit := root.world_3d.direct_space_state.intersect_ray(q)
		if hit.is_empty():
			out.append("%.1f m up: nothing in 4 m" % h)
		else:
			var c := hit["collider"] as Node
			out.append("%.1f m up: %s at %.2f m, normal %s, layer %d" % [h, str(c.get_path()) if c != null else "a body without a node",
				(hit["position"] as Vector3).distance_to(q.from), str((hit["normal"] as Vector3).snappedf(0.01)), PhysicsServer3D.body_get_collision_layer(hit["rid"])])
	return "; ".join(out)


## The stick: region_ride's on a horse; on foot the same, walking, with a 1.2 m reach on each point.
func _drive() -> void:
	if _path.is_empty():
		return
	if _horse != null:
		super._drive()
		return
	var p := _p2()
	while _goal < _path.size() - 1 and p.distance_to(_path[_goal]) < 2.5:
		_goal += 1
	if _goal >= _path.size():
		_rider.move_dir = Vector3.ZERO
		return
	var d := _path[_goal] - p
	if d.length() < 0.3:
		_rider.move_dir = Vector3.ZERO
		return
	d = d.normalized()
	_rider.move_dir = Vector3(d.x, 0.0, d.y)
	_rider.sprint = true


func _add_poly(pts: PackedVector2Array, adj: Array, poly: PackedVector2Array) -> void:
	var prev_i := -1
	for i in poly.size():
		var steps := 1
		if i > 0:
			steps = maxi(1, int(ceil(poly[i - 1].distance_to(poly[i]) / 6.0)))
		for s in range(1, steps + 1):
			var p := poly[i] if i == 0 else poly[i - 1].lerp(poly[i], float(s) / float(steps))
			pts.append(p)
			adj.append([])
			var me := pts.size() - 1
			if prev_i >= 0:
				(adj[me] as Array).append(prev_i)
				(adj[prev_i] as Array).append(me)
			prev_i = me


func _nearest(pts: PackedVector2Array, p: Vector2) -> int:
	var bi := 0
	for i in pts.size():
		if pts[i].distance_squared_to(p) < pts[bi].distance_squared_to(p):
			bi = i
	return bi


func _dijkstra(pts: PackedVector2Array, adj: Array, from: int) -> Array:
	var n := pts.size()
	var dist := PackedFloat32Array()
	dist.resize(n)
	dist.fill(1e9)
	var prev := PackedInt32Array()
	prev.resize(n)
	prev.fill(-1)
	var done := PackedByteArray()
	done.resize(n)
	dist[from] = 0.0
	for _it in n:
		var u := -1
		var best := 1e9
		for i in n:
			if done[i] == 0 and dist[i] < best:
				best = dist[i]
				u = i
		if u < 0:
			break
		done[u] = 1
		for v: int in adj[u]:
			var nd := dist[u] + pts[u].distance_to(pts[v])
			if nd < dist[v]:
				dist[v] = nd
				prev[v] = u
	return [dist, prev]
