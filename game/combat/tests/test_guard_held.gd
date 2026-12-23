extends SceneTree
## The block button held down: when a blow, a roll or a stagger is over the guard comes up by itself (it stayed down until
## the button was let go and pressed again). Through the player's own controller, frame by frame.
##   GH1  held through a roll, through a stagger, and pressed in the middle of either: the guard is up when he is free again
##   GH2  a guard that came up by itself holds a blow and is no parry; one raised to meet it still is
##   GH3  let go meanwhile, it stays down; let go afterwards, it comes down
##   GH4  after a cut with the button held the guard is up again
##   GF   planted: without the asking again he stands open, the button down
## godot --headless --fixed-fps 60 --path game --script res://combat/tests/test_guard_held.gd

const DT := 1.0 / 60.0
var _p := 0
var _f := 0
var a: RigActor
var pc: PlayerController


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _go(n: int, plant := false) -> void:
	for i in n:
		if plant:
			pc._was_free = true              # nobody notices that he has come free
		pc.poll(DT)
		a.tick(DT)


func _calm() -> void:
	Input.action_release(&"block")
	Input.action_release(&"attack")
	_go(90)
	a.vitals.reset()


func _up() -> bool:
	return a.fsm.state == ActionFSM.State.BLOCK


func _blow() -> StringName:
	var ahead := Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))
	return a.receive_hit({attacker = null, attacker_id = 0, target = a, target_id = a.actor_id, zone = &"torso", bone = &"", point = a.global_position + Vector3.UP,
		local_point = Vector3.UP, zone_gap = 0.0, from = a.global_position + ahead, dir = -ahead, push = -ahead, swing = &"right", heavy = false, family = &"blade",
		kind = &"swing", style = &"simple", stance = &"guard", from_back = false, damage = 10.0, dtype = "cut", knock = 0.0, guard_break = false, poise = 0.0,
		riposte = false, clip_t = 0.0, counter = false, attack_id = "t", attacker_name = "t"})


func _run() -> void:
	PlayerController._ensure_actions()
	var arena := RigArena.new()
	root.add_child(arena)
	for i in 2:
		await process_frame
	pc = RigWorld.spawn_player(arena, arena.ground(60, 100, 0.5), 0.0, arena.mat, arena.glow)
	pc.hosted = true
	a = pc.actor
	for i in 8:
		await physics_frame
	pc.set_physics_process(false)
	a.set_physics_process(false)

	_calm()
	Input.action_press(&"block")
	_go(3)
	var first := _up()
	a.dodge(Vector3.BACK)
	_go(2)
	var rolling := a.fsm.state == ActionFSM.State.DODGE
	_go(90)
	_ok("GH1", first and rolling and _up(), "held through a roll")
	var kept := _blow()
	_ok("GH2", kept == &"blocked", "what came up by itself holds the blow and is no parry: %s" % kept)
	_calm()
	a.fsm.stagger(0.9)
	_go(10)
	var reeling := a.fsm.state == ActionFSM.State.STAGGER
	Input.action_press(&"block")
	_go(10)
	var still := a.fsm.state == ActionFSM.State.STAGGER
	_go(60)
	_ok("GH1", reeling and still and _up(), "pressed in the middle of a stagger")
	Input.action_release(&"block")
	_go(2)
	_ok("GH3", not _up(), "let go it comes down")
	Input.action_press(&"block")
	_go(1)
	var met := _blow()
	_ok("GH2", met == &"parried", "one raised to meet it is still a parry: %s" % met)
	_calm()
	Input.action_press(&"block")
	_go(3)
	a.dodge(Vector3.BACK)
	_go(4)
	Input.action_release(&"block")
	_go(90)
	_ok("GH3", a.fsm.state == ActionFSM.State.IDLE, "let go during the roll it stays down")
	_calm()
	Input.action_press(&"block")
	_go(3)
	Input.action_press(&"attack")
	_go(2)
	Input.action_release(&"attack")
	var struck := false
	for i in 120:
		_go(1)
		struck = struck or a.fsm.state == ActionFSM.State.ACTIVE
	print("  a cut with the button held: struck %s, guard up after it %s" % [struck, _up()])
	_ok("GH4", _up(), "after a cut with the button held the guard is up again")
	_calm()
	Input.action_press(&"block")
	_go(3)
	a.dodge(Vector3.BACK)
	_go(92, true)
	_ok("GF", not _up() and a.fsm.state == ActionFSM.State.IDLE, "planted, nobody asks again: he stands open with the button down")
	_calm()
	print("GUARD_HELD_SUMMARY: passed=%d failed=%d" % [_p, _f])
	arena.queue_free()
	await process_frame
	quit(1 if _f > 0 else 0)
