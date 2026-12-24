extends SceneTree
## The third time running that his guard is beaten down, the blow comes through it and shoves him aside (RigActor
## _pressed_home, vitals.json guard.press_home), so that nobody stands for minutes in a corner behind a broken guard.
##   PH1 twice the guard breaks and he loses no health; the third blow costs health and moves him sideways
##   PH2 after it the count begins anew
##   PH3 a blow blocked, parried or rolled from, one of his own landed, or a long pause between: no third time
##   PH4 a person of the world is not pressed (his guard has rules of its own)
##   PF  planted: with in_row out of reach nothing ever comes through
## godot --headless --path game --script res://combat/tests/test_pressed_home.gd

var _p := 0
var _f := 0
var hero: RigActor


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


## A blow no guard holds (`breaks`), or one that a guard holds, on his raised guard.
func _blow(breaks: bool, parry := false) -> StringName:
	hero.fsm.state = ActionFSM.State.IDLE
	hero.vitals.stamina = hero.vitals.max_stamina
	hero.vitals.winded = 0.0
	hero._set_block(true, &"")
	hero._block_t = 0.0 if parry else 9.0
	hero._pending_knock = Vector3.ZERO
	var push := Vector3(0, 0, -1)
	return hero.receive_hit({attacker = null, attacker_id = 0, target = hero, target_id = hero.actor_id, zone = &"torso", push = push, dir = push, kind = &"swing",
		foe_id = "foe", swing = &"thrust", style = &"simple", family = &"fist", heavy = false, damage = 12.0, knock = 0.9, poise = 0.0, guard_break = breaks,
		point = hero.global_position + Vector3.UP, dtype = "cut"})


func _fresh() -> void:
	hero.vitals.reset()
	hero._guard_broken_row = 0
	hero._guard_broken_at = -INF


func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	hero = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"), &"blade")
	hero.slot = 0
	_fresh()
	var hp := hero.vitals.hp
	var one := _blow(true)
	var two := _blow(true)
	var kept := hero.vitals.hp
	var three := _blow(true)
	var k := hero._pending_knock
	_ok("PH1", one == &"guard_break" and two == &"guard_break" and is_equal_approx(kept, hp) and three == &"hit" and hero.vitals.hp < hp and absf(k.x) > absf(k.z) and k.length() > 1.5,
		"%s, %s, %s; health %.0f, %.0f, %.0f; shoved %s" % [one, two, three, hp, kept, hero.vitals.hp, k])
	var four := _blow(true)
	_ok("PH2", four == &"guard_break" and hero.guard_broken_row() == 1, "the next one: %s" % four)
	var rows: Array[String] = []
	var good := true
	for between: String in ["blocked", "parried", "dodged", "landed", "pause"]:
		_fresh()
		_blow(true)
		_blow(true)
		var got := &""
		match between:
			"blocked": got = _blow(false)
			"parried": got = _blow(false, true)
			"dodged":
				hero.fsm.state = ActionFSM.State.IDLE
				hero.dodge(Vector3.RIGHT)
				got = hero.receive_hit({push = Vector3(0, 0, -1), damage = 12.0})
			"landed": hero.notify_contact(&"hit", Vector3.ZERO)
			"pause": hero._clock += 30.0
		var third := _blow(true)
		good = good and third == &"guard_break" and (got == &"" or String(got) == between)
		rows.append("%s (%s): %s" % [between, got, third])
	_ok("PH3", good, "; ".join(rows))
	_fresh()
	hero.slot = -1
	var npc := [_blow(true), _blow(true), _blow(true), _blow(true)]
	hero.slot = 0
	_ok("PH4", npc.all(func(r: StringName) -> bool: return r == &"guard_break"), str(npc))
	_fresh()
	var ph: Dictionary = (CombatData.vitals().guard as Dictionary).press_home
	var was: Variant = ph.in_row
	ph.in_row = 1 << 20
	var never := [_blow(true), _blow(true), _blow(true), _blow(true)]
	ph.in_row = was
	_ok("PF", not never.has(&"hit"), "planted, never pressed: %s" % str(never))
	print("PRESSED_HOME_SUMMARY: passed=%d failed=%d" % [_p, _f])
	root.remove_child(stage)
	stage.free()
	await process_frame
	quit(1 if _f > 0 else 0)
