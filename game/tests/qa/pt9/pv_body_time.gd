extends "res://tests/qa/pt8/ps_places.gd"
## QA AUDIT_8 section 12: he stands 26 m from a place whose ground has come: how many seconds until its body stands there (its walls
## can be touched)? And how far does he see it come out of nothing? Headless, no picture. kinds=a,b  REALM_REGION=1.


func bodies(at: Vector3) -> Array:
	var out: Array = []
	for n: Node in root.find_children("Walls", "", true, false):
		if n is Node3D and (n as Node3D).is_inside_tree():
			var d := Vector2((n as Node3D).global_position.x - at.x, (n as Node3D).global_position.z - at.z).length()
			if d < 30.0:
				out.append("%s at %.0f m" % [n.get_parent().name, d])
	return out


func _run() -> void:
	var want: PackedStringArray = []
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("kinds="):
			want = s.trim_prefix("kinds=").split(",")
	p = PT.new(self, "body_time")
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	var w := p.v.world
	var pls := ValleyLife.of(p.v).provider("places") as ValleyPlaces
	pls.ensure_plan(p.v)
	for pl: Dictionary in pls.country_list:
		var kind := String(pl.get("poi", pl.get("kind", "?")))
		if not want.has(kind):
			continue
		var at: Vector3 = pl.pos
		var from := at + Vector3(18, 0, 18)
		var t := Time.get_ticks_msec()
		w.teleport_player(p.v.player_actor, Vector3(from.x, w.ground_y_at(from.x, from.z) + 0.1, from.z))
		await p.frames(3)
		while w.is_held(p.v.player_actor) and Time.get_ticks_msec() - t < 90000:
			await process_frame
		var ground := Time.get_ticks_msec() - t
		var there := Vector2(p.v.player_actor.global_position.x - from.x, p.v.player_actor.global_position.z - from.z).length()
		var came := -1
		while Time.get_ticks_msec() - t < ground + 60000:
			if not bodies(at).is_empty():
				came = Time.get_ticks_msec() - t - ground
				break
			await p.idle(0.25)
		print("[body] %s (%s): has a body in the data %s | ground after %d ms (set down %.0f m off) | body after %d ms more | %s" % [kind, pl.id, PoiBody.has_body(kind), ground, there, came, str(bodies(at))])
	print("[body] errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)
