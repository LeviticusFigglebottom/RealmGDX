extends SceneTree
## Lane scenes, round seven: the Flagon's E / T follow the one rule (InteractPick), headless in the real InnEvening.
## A patron stands in front of the bounty post (the inn's board): facing the post, interaction() (the prompt and the
## key) is the post; turned to the patron, it is the patron; a small turn holds what was chosen; Marta's strongbox
## still wins when it is in reach and in view. Zero orphans.
##   godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/test_inn_interact_pick.gd

const SCENE_PATH := "res://scenes/inn/inn_evening.tscn"

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func gate(id: String, cond: bool, title: String, detail: Variant = "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
	print("  [%s] %s %s — %s" % ["PASS" if cond else "FAIL", id, title, str(detail)])


func frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _look(sc: Node, a: RigActor, at: Vector3) -> void:
	var eye := a.global_position + Vector3(0.0, 1.55, 0.0)
	var to := at - eye
	sc.pc.cam_yaw = atan2(-to.x, -to.z)
	sc.pc.cam_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.6)


func _place(sc: Node, body: RigActor, pos: Vector3) -> void:
	body.global_position = pos
	body.velocity = Vector3.ZERO
	body.reset_physics_interpolation()
	sc.bubble.teleported(body)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	await frames(3)
	var orphans0 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var sc: Node = load(SCENE_PATH).instantiate()
	sc.local_preset = "sellsword"
	root.add_child(sc)
	await frames(16)
	while not sc.mview.stream.complete():
		await frames(5)
	var a: RigActor = sc.pc.actor
	var post: Vector3 = sc.get_inn_activity_positions()["inn_bounty_post"]
	# The hero 1.9 m off the post, on the room side (towards the inn's middle), looking at it.
	var mid: Vector3 = sc.vpos(Vector3(200.0, float(DungeonBuilder.FY), 450.0))
	var away := Vector3(mid.x - post.x, 0.0, mid.z - post.z).normalized()
	var me := post + away * 1.9
	me.y = post.y + 0.05
	_place(sc, a, me)
	# A patron steps in front of the post, a little off the line.
	var who := -1
	for id: int in sc.bubble.npcs:
		var n: RigActor = sc.bubble.npcs[id]
		if n.is_present() and not n.is_down() and n.sitting == &"":
			who = id
			break
	if who < 0:
		for id: int in sc.bubble.npcs:
			if (sc.bubble.npcs[id] as RigActor).is_present():
				who = id
				break
	gate("P01", who >= 0, "a patron is about to stand in the way", who)
	var npc: RigActor = sc.bubble.npcs[who]
	var side := Vector3(-away.z, 0.0, away.x)
	var stand := post + away * 0.85 + side * 0.4
	stand.y = me.y
	_place(sc, npc, stand)
	_look(sc, a, post + Vector3(0.0, 1.0, 0.0))
	await frames(2)
	_place(sc, npc, stand)
	var t: Dictionary = sc.interaction()
	gate("P02", String(t.get("kind", "")) == "inn_activity" and String(t.get("station_id", "")) == "inn_bounty_post",
		"facing the bounty post with a patron in front of it: E is the post's", t)
	var cands: Array = sc.interaction_candidates()
	gate("P03", cands.any(func(c: Dictionary) -> bool: return String(c.id) == "npc:%d" % who), "the patron is a candidate (in reach), and lost on the rule", cands.size())
	# A small turn toward the patron: the post holds.
	var yaw_post: float = sc.pc.cam_yaw
	var eye := a.global_position + Vector3(0.0, 1.55, 0.0)
	var to_n := npc.global_position + Vector3(0, 1.0, 0) - eye
	var yaw_npc := atan2(-to_n.x, -to_n.z)
	var toward := signf(wrapf(yaw_npc - yaw_post, -PI, PI))
	sc.pc.cam_yaw = yaw_post + deg_to_rad(6.0) * toward
	await frames(1)
	_place(sc, npc, stand)
	t = sc.interaction()
	gate("P04", String(t.get("station_id", "")) == "inn_bounty_post", "a small turn toward the patron keeps the post (no flicker)", t)
	# Turned past the patron, away from the post: E talks to the patron.
	sc.pc.cam_yaw = yaw_npc + deg_to_rad(22.0) * toward
	await frames(1)
	_place(sc, npc, stand)
	t = sc.interaction()
	gate("P05", String(t.get("kind", "")) == "npc" and int(t.get("id", -1)) == who, "turned to the patron: E talks to them", t)
	# The strongbox keeps its hard priority: with it in reach and in view, it wins over a patron straight ahead.
	var box: Dictionary = sc.bubble.props["takings"]
	if not bool(box.taken):
		var bpos: Vector3 = box.pos
		# (Marta's box stands upstairs: the hero goes up to its floor, beside it)
		var space: PhysicsDirectSpaceState3D = a.get_world_3d().direct_space_state
		var bme := bpos + Vector3(1.2, 0.05, 0.0)
		for k in 8:
			var d := Vector3(1.2, 0.0, 0.0).rotated(Vector3.UP, TAU * float(k) / 8.0)
			var c := bpos + d + Vector3(0.0, 1.0, 0.0)
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + Vector3.DOWN * 1.6))
			var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(bpos + Vector3(0.0, 1.0, 0.0), c))
			if not down.is_empty() and wall.is_empty():
				bme = (down.position as Vector3) + Vector3(0.0, 0.05, 0.0)
				break
		_place(sc, a, bme)
		_place(sc, npc, bpos.lerp(bme, 0.45))
		_look(sc, a, bpos + Vector3(0.0, 0.6, 0.0))
		sc.pc.cam_yaw += deg_to_rad(25.0)
		await frames(2)
		_place(sc, npc, bme + (bpos - bme).normalized().rotated(Vector3.UP, deg_to_rad(25.0)) * 0.9)
		t = sc.interaction()
		var sb: Array = (sc.interaction_candidates() as Array).filter(func(c: Dictionary) -> bool: return String(c.id) == "strongbox")
		gate("P06", String(t.get("kind", "")) == "strongbox", "the strongbox in reach and in view still wins over a patron nearer the centre",
			[t, sb, a.global_position, bpos])
	else:
		gate("P06", true, "the strongbox was already taken in this evening (nothing to check)")
	sc.prepare_for_teardown()
	sc.queue_free()
	await frames(6)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphans0
	gate("P07", orphans <= 0, "zero orphan nodes after teardown", orphans)
	print("INN INTERACT PICK: %s (%d/%d)" % ["PASS" if failed == 0 else "FAIL", passed, passed + failed])
	quit(failed)
