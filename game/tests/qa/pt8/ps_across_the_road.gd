extends SceneTree
## QA AUDIT_8: what stands across the road at one spot, by day and by night? He walks the stretch by keys at each hour, and rays
## say what is there. at=x,z to=x,z hours=14,22.  REALM_REGION=1 in the environment.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var a := Vector2(-508, 45)
	var b := Vector2(-545, 68)
	var hours := [14.0, 22.0, 14.0]
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		if kv[0] == "at":
			a = Vector2(float(kv[1].get_slice(",", 0)), float(kv[1].get_slice(",", 1)))
		elif kv[0] == "to":
			b = Vector2(float(kv[1].get_slice(",", 0)), float(kv[1].get_slice(",", 1)))
	var p := PT.new(self, "across")
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(2.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	var w := p.v.world
	for h: float in hours:
		ValleyOrientation.pass_minutes(p.v, int(fposmod(h - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))
		w.teleport_player(p.v.player_actor, Vector3(a.x, w.ground_y_at(a.x, a.y) + 0.1, a.y))
		await p.idle(4.0)
		while w.is_held(p.v.player_actor):
			await process_frame
		await p.close_all()
		# the road's own points between the two
		var pts: Array = []
		for id: String in w.region.design.road_splines:
			for q: Vector2 in w.region.design.road_splines[id]:
				if q.distance_to((a + b) * 0.5) < a.distance_to(b) * 0.5 + 3.0:
					pts.append([q.distance_to(a), q, id])
		pts.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		print("[across] %s: %d points of the road %s" % [p.clock_str(), pts.size(), str(pts.slice(0, 1) + pts.slice(-1))])
		for i in range(1, pts.size()):
			var f: Vector2 = pts[i - 1][1]
			var t: Vector2 = pts[i][1]
			var sp := p.v.player_actor.get_world_3d().direct_space_state
			for lift: float in [0.5, 1.0, 1.7, 2.4]:
				var q := PhysicsRayQueryParameters3D.create(Vector3(f.x, w.ground_y_at(f.x, f.y) + lift, f.y), Vector3(t.x, w.ground_y_at(t.x, t.y) + lift, t.y))
				q.exclude = [p.v.player_actor.get_rid()]
				var hit := sp.intersect_ray(q)
				if not hit.is_empty():
					var c := hit.collider as Node
					var sh := "?"
					var owner_id: int = (c as CollisionObject3D).shape_find_owner(int(hit.shape))
					var so: Object = (c as CollisionObject3D).shape_owner_get_owner(owner_id)
					if so is CollisionShape3D:
						sh = "%s %s at %s" % [(so as CollisionShape3D).shape.get_class(), str((so as CollisionShape3D).shape.get("size")), str((so as CollisionShape3D).global_position.snappedf(0.1))]
					print("[across]   %.1f m up at %s: %s/%s groups %s meta %s, %s" % [lift, str((hit.position as Vector3).snappedf(0.1)), c.get_parent().name, c.name, str(c.get_groups()), str(c.get_meta_list()), sh])
		var left := await p.walk_keys(Vector3(b.x, 0, b.y), 2.0, 25.0, true)
		print("[across] %s: walked straight by keys, %.1f m left, he stands at %s; %s" % [p.clock_str(), left, str(p.v.player_actor.global_position.snappedf(0.1)), p._what_blocks(Vector3(b.x, 0, b.y)).left(200)])
	print("[across] errors %d %s" % [p.trap.count, str(p.trap.lines).left(500)])
	quit(0)
