extends SceneTree
## QA probe: can a walker get out of the spot by the square's (-13.4, -6.1)? He walks there by W from the arrival spot
## (nothing teleported), then tries eight directions for 2 s each, then the same with a jump.
##   godot --headless --path game --script res://tests/qa/qa_probe_wedge.gd
const QP := preload("res://tests/qa/qa_play_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func near(p: QP, at: Vector3) -> void:
	var space := p.v.player_actor.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.2
	q.shape = sh
	q.transform = Transform3D(Basis(), at + Vector3(0, 0.9, 0))
	q.exclude = [(p.v.player_actor as CollisionObject3D).get_rid()]
	for h: Dictionary in space.intersect_shape(q, 12):
		var c := h.collider as Node3D
		var own := (c as CollisionObject3D).shape_owner_get_owner((c as CollisionObject3D).shape_find_owner(int(h.shape)))
		var s: Shape3D = (own as CollisionShape3D).shape if own is CollisionShape3D else null
		print("[wedge]    touches %s shape %s %s at %s meta %s" % [c.name, own.name if own is Node else str(own), (str((s as BoxShape3D).size) if s is BoxShape3D else (s.get_class() if s != null else "")), str((own as Node3D).global_position) if own is Node3D else "", str(c.get_meta_list())])


func _run() -> void:
	var p := QP.new(self, "wedge")
	if not await p.boot_clicks(""):
		quit(1)
		return
	var a := p.v.player_actor
	for goal: Vector3 in [Vector3(-22, 0, -14.4), Vector3(-8, 0, 6)]:
		if goal.x > -10.0:
			await p.walk_keys(Vector3(-22, 0, -14.4), 2.0, 25.0, true)
		await p.walk_keys(goal, 2.0, 25.0, true)
		var here := a.global_position
		print("[wedge] walked toward (%.0f,%.0f): stands at (%.2f,%.2f,%.2f), %.1f m short" % [goal.x, goal.z, here.x, here.y, here.z, Vector2(goal.x - here.x, goal.z - here.z).length()])
		near(p, here)
		var out := 0
		for jump: bool in [false, true]:
			for k in 8:
				var dir := Vector3(sin(TAU * k / 8.0), 0, cos(TAU * k / 8.0))
				var b := a.global_position
				if jump:
					Input.action_press(&"jump")
				await p.walk_keys(b + dir * 4.0, 0.3, 1.6)
				Input.action_release(&"jump")
				var m := b.distance_to(a.global_position)
				print("[wedge]    %s dir (%.1f,%.1f): %.2f m -> (%.1f,%.1f)" % ["jump" if jump else "walk", dir.x, dir.z, m, a.global_position.x, a.global_position.z])
				if m > 1.0:
					out += 1
					await p.walk_keys(here, 0.3, 3.0)
		print("[wedge] ways out: %d of 16" % out)
	quit(0)
