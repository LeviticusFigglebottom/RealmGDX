extends SceneTree
## Who has left Marta's old room is not there for a blade either (lane people, 30 December). Their body is only hidden, and a sweep
## asks the physics space, which does not mind `monitorable`: struck where they had sat they took the blow, "fled" unseen, stood in
## the room for everybody but the matter book, and sat down on their bench out of thin air.
##   GG1  a swing over the bench of one who has left meets nobody, and they stay away
##   GG2  PLANTED: with their body left in the space the same swing hits them, and they are "in the room" again
##   GG3  who comes back can be struck
## Run: "$GODOT" --headless --path game --script res://scenes/inn/tests/test_inn_gone_guest.gd

var b
var me: RigActor
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	fails += int(not good)
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(400)])


func frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _do(op: StringName, args := {}) -> void:
	me.execute(GameCommand.make(0, op, args))


## Three swings by one who stands before `n`'s place. [hurtboxes of theirs in the space there, blows taken]
func _swing_at(n, gone: bool) -> Array:
	var took := [0]
	var count := func(_i: Dictionary) -> void: took[0] += int(n.visible != gone)      # (gone: only what meets a body nobody sees)
	n.hit_taken.connect(count)
	var at: Vector3 = n.global_position
	var in_space := HitSweeper.new().overlap_sphere(me.get_world_3d().direct_space_state, at + Vector3.UP * 0.9, 0.5, []).filter(func(r: Dictionary) -> bool: return (r["hurtbox"] as Hurtbox).actor == n).size()
	for i in 3:
		me.global_position = at + Vector3(0.0, 0.0, 0.9).rotated(Vector3.UP, i * 2.1)
		me.face_yaw = atan2(at.x - me.global_position.x, at.z - me.global_position.z)
		me.velocity = Vector3.ZERO
		me.vitals.stamina = me.vitals.max_stamina
		await frames(4)
		if gone and n.visible:               # the evening's plan has let them in by the door again: out once more, it is the empty bench that is asked
			n.go_away()
			b.mactors.unregister(n.actor_id)
			if int(in_space) > 0:
				for hb in n._hurt_areas():
					hb.collision_layer = HitSweeper.HURT_LAYER
			await frames(2)
		_do(&"look", {"yaw": me.face_yaw, "pitch": -0.3})
		_do(&"attack_press", {"dir": &"right"})
		await frames(2)
		_do(&"attack_release")
		await frames(70)
	n.hit_taken.disconnect(count)
	return [in_space, took[0]]


func _run() -> void:
	var sc: Node = load("res://scenes/inn/inn_evening.tscn").instantiate()
	sc.set("auto_local_player", false)
	root.add_child(sc)
	b = sc.get("bubble")
	var p: Dictionary = b.join_player(0, "Swing", "a grey hood", sc.get("_mat_voxel"), sc.get("_mat_glow"))
	me = p.actor
	await frames(60)
	var n = null
	for id: int in b.npcs:
		if b.npcs[id].mode == &"seat" and not b.npcs[id].guard and b.npcs[id].key != &"marta":
			n = b.npcs[id]
			break
	if n == null:
		ok("GG1", false, "somebody sits in the room")
		quit(1)
		return
	b.people_hold = true
	n.go_away()
	b.mactors.unregister(n.actor_id)
	await frames(4)
	var got := await _swing_at(n, true)
	ok("GG1", got == [0, 0] and (n.visible or not n.is_present()), "%s has left: a swing over their bench meets nobody" % n.key, [got, n.mode])
	for hb in n._hurt_areas():
		hb.collision_layer = HitSweeper.HURT_LAYER
	await frames(4)
	got = await _swing_at(n, true)
	ok("GG2", int(got[0]) > 0 and int(got[1]) > 0 and n.is_present(), "PLANTED: their body left in the space, they are struck where they are not", [got, n.mode])
	n.go_away()
	n.place_at_seat(n.seat_pos, n.seat_yaw, n.seat_action, false)
	await frames(4)
	got = await _swing_at(n, false)
	ok("GG3", int(got[0]) > 0 and int(got[1]) > 0, "come back, they can be struck", [got, n.mode])
	print("GONE GUEST: %d failed" % fails)
	quit(1 if fails > 0 else 0)
