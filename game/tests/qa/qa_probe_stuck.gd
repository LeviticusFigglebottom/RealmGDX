extends SceneTree
## QA probe: where a walker with W held stands still though no ray finds anything in front of him. Each spot: he is set
## 1.5 m before it, walks at the goal by W for 5 s, and what his own shape touches is named (test_move toward the goal,
## and the slide collisions of the last frame). Then he tries what a player tries: a jump, a step left, a step right.
##   godot --headless --path game --script res://tests/qa/qa_probe_stuck.gd
const QP := preload("res://tests/qa/qa_play_lib.gd")
const SPOTS := [[Vector3(40.5, 0, 17.0), Vector3(12, 0, 16)], [Vector3(39.9, 0, 16.4), Vector3(44, 0, 17)], [Vector3(-13.4, 0, -6.1), Vector3(-8, 0, 6)],
	[Vector3(-7.3, 0, -8.9), Vector3(-6, 0, -18)], [Vector3(-13.3, 0, -5.1), Vector3(-22, 0, -14)], [Vector3(12.1, 0, 14.4), Vector3(22, 0, 20)], [Vector3(12.6, 0, 3.4), Vector3(31, 0, 13)]]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func nm(o: Object) -> String:
	if o is Node:
		var n := o as Node
		return "%s/%s [%s]" % [String(n.get_parent().name) if n.get_parent() != null else "", String(n.name), n.get_class()]
	return str(o)


func _run() -> void:
	var p := QP.new(self, "stuck")
	if not await p.boot_clicks(""):
		quit(1)
		return
	var a := p.v.player_actor as CharacterBody3D
	for s: Array in SPOTS:
		var at: Vector3 = s[0]
		var to: Vector3 = s[1]
		var dir := (to - at).normalized()
		await p.teleport(at - dir * 1.5)
		var from := a.global_position
		await p.walk_keys(to, 1.0, 5.0, true)
		var here := a.global_position
		var kc := KinematicCollision3D.new()
		var hit := a.test_move(a.global_transform, dir * 0.4, kc)
		var slides: Array = []
		for i in a.get_slide_collision_count():
			var c := a.get_slide_collision(i)
			slides.append("%s n(%.1f,%.1f,%.1f)" % [nm(c.get_collider()), c.get_normal().x, c.get_normal().y, c.get_normal().z])
		print("[stuck] spot (%.1f,%.1f) -> (%.0f,%.0f): walked %.1f m in 5 s, now (%.1f,%.2f,%.1f); test_move %s %s at h %.2f; slides %s" % [at.x, at.z, to.x, to.z, from.distance_to(here), here.x, here.y, here.z,
			str(hit), nm(kc.get_collider()) if hit else "", (kc.get_position().y - here.y) if hit else 0.0, str(slides)])
		if from.distance_to(here) < 8.0:
			for side: float in [1.0, -1.0]:
				var b0 := a.global_position
				await p.walk_keys(b0 + dir.cross(Vector3.UP) * 2.5 * side, 0.4, 2.0)
				await p.walk_keys(to, 1.0, 3.0, true)
				print("[stuck]    a step %s, then on: %.1f m further on" % ["right" if side > 0 else "left", b0.distance_to(a.global_position)])
	quit(0)
