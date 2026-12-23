extends SceneTree
## Who sees a crime, without a valley (seconds): the rule (CrimeWitness) and the walked town's sight line
## (ValleyDeedsPresenter._los) against boxes of known size. Seeded: people, places and hours are made up here; a real
## RigActor stands as the thief. The faults measured in the market behind test_life_law's "six thefts and nobody saw":
## a low crate between the thief's feet and a man facing them hid the whole theft, and a notice roll that holds for
## the hour could blind the same man to every theft of it.
##   WR1  awake, facing, within 10 m, a clear line: sees it, for every person, hour and distance.
##        PLANTED: the notice roll for everyone (the old rule) lets some of them off, for the hour
##   WR2  within earshot (4 m) it is noticed, whichever way they face
##   WR3  never: a turned back past earshot, a wall, asleep, too far, the thief and the robbed
##   WR4  the far edge (10..18 m) is a chance that falls with distance; asked twice before the deed, one answer
##   WR5  a low crate before the feet hides nobody who stands. PLANTED: the ray to the feet alone says hidden
##   WR6  crouched behind it: hidden; a wall hides who stands
##   WR7  a spell from the hand and a theft at the same spot meet the same eyes. PLANTED: 1.2 m added to the hand looks
##        over the wall
##   WR8  lenient and omniscient are as they were
##   WR9  zero script errors
##   godot --headless --path game --script res://tests/life/test_witness_rule.gd

const _Log := preload("res://ai/tests/ai_test_log.gd")
const R := preload("res://people/people_rng.gd")
const THIEF := 1
const KEEPER := 2
const EYE := 1.55


class Store extends RefCounted:
	var seed := 11
	var tick := 0
	var events := {}
	func knob(_k: String, d: Variant) -> Variant:
		return d


class Host extends Node3D:
	var player_actor: RigActor = null


var checks := 0
var fails := 0
var st := Store.new()


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## Somebody `d` metres north of the origin, turned `deg` away from it.
func _who(id: int, d: float, deg: float, awake := true) -> Dictionary:
	var a := deg_to_rad(deg)
	return {"id": id, "pos": Vector3(0.0, EYE, -d), "facing": Vector3(sin(a), 0.0, cos(a)), "awake": awake}


func _sees(o: Dictionary, los := Callable(), mode := "realistic") -> bool:
	return CrimeWitness.witnesses(st, THIEF, KEEPER, Vector3.ZERO, [o], los, mode).has(int(o.id))


## The rule before the repair, for one who stands within range and in the open: a roll for everyone.
func _old_roll(id: int, d: float) -> bool:
	return R.Cursor.new(st.seed, id, R.PPL_WITNESS, st.tick).chance_pm(clampi(980 - int(d * 30.0), 300, 980))


func _box(host: Node3D, at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	b.position = at + Vector3(0.0, size.y * 0.5, 0.0)
	host.add_child(b)
	return b


func _run() -> void:
	var lg := _Log.new()
	OS.add_logger(lg)

	# ---- the rule
	var missed := 0
	var old_missed := 0
	var asked := 0
	var deaf := 0
	var never := 0
	for hour in 60:
		st.tick = hour * 60
		for id in range(10, 30):
			for d: float in [1.5, 3.0, 5.0, 7.0, 9.5]:
				for deg: float in [0.0, 30.0, 55.0]:
					asked += 1
					missed += int(not _sees(_who(id, d, deg)))
					old_missed += int(not _old_roll(id, d))
			deaf += int(not _sees(_who(id, 3.5, 180.0)))
			var wall := func(_a: Vector3, _b: Vector3) -> bool: return false
			never += int(_sees(_who(id, 6.0, 150.0))) + int(_sees(_who(id, 6.0, 0.0), wall)) + int(_sees(_who(id, 3.0, 0.0, false))) + int(_sees(_who(id, 18.5, 0.0)))
	never += int(_sees(_who(THIEF, 2.0, 0.0))) + int(_sees(_who(KEEPER, 2.0, 0.0)))
	_gate("WR1", missed == 0 and old_missed > 0, "awake, facing, close, in the open: sees it whatever the hour; PLANTED: a roll for everyone lets some off",
		"let off %d of %d; under the old roll %d" % [missed, asked, old_missed])
	_gate("WR2", deaf == 0, "within earshot it is noticed with the back turned")
	_gate("WR3", never == 0, "a turned back, a wall, sleep, distance, the thief and the robbed: never")
	var near := 0
	var far := 0
	var held := true
	for hour in 60:
		st.tick = hour * 60
		for id in range(10, 30):
			var a := _sees(_who(id, 11.0, 0.0))
			near += int(a)
			far += int(_sees(_who(id, 17.0, 0.0)))
			held = held and a == _sees(_who(id, 11.0, 0.0))
	_gate("WR4", held and near < 1200 and far > 0 and near > far + 100, "the far edge is a chance that falls with distance", "11 m %d, 17 m %d of 1200" % [near, far])

	# ---- the sight line
	var host := Host.new()
	root.add_child(host)
	var me := RigActor.new()
	me.process_mode = Node.PROCESS_MODE_DISABLED
	host.add_child(me)
	host.player_actor = me
	var pr := ValleyDeedsPresenter.new()
	pr.process_mode = Node.PROCESS_MODE_DISABLED
	host.add_child(pr)
	pr.valley = host
	var crate := _box(host, Vector3(0.0, 0.0, -1.0), Vector3(2.0, 1.2, 0.3))   # a stack chest high, an arm off
	for _i in 3:
		await physics_frame
	st.tick = 600
	var man := _who(10, 7.0, 0.0)
	var eye: Vector3 = man.pos
	var bare := pr._clear(eye, Vector3.ZERO)
	_gate("WR5", _sees(man, pr._los) and not bare, "a low crate before the feet hides nobody who stands; PLANTED: the ray to the feet alone says hidden", "feet %s" % bare)
	me.crouched = true
	var low := _sees(man, pr._los)
	me.crouched = false
	var hand := CrimeWitness.witnesses(st, THIEF, 0, Vector3(0.0, 1.3, -0.3), [man], pr._los) == CrimeWitness.witnesses(st, THIEF, 0, Vector3.ZERO, [man], pr._los)
	crate.free()
	var wall_b := _box(host, Vector3(0.0, 0.0, -2.0), Vector3(4.0, 2.2, 0.3))   # over a head, under a hand raised by a body's height
	for _i in 3:
		await physics_frame
	var walled := _sees(man, pr._los)
	hand = hand and CrimeWitness.witnesses(st, THIEF, 0, Vector3(0.0, 1.3, -0.3), [man], pr._los).is_empty()
	var over := pr._clear(eye, Vector3(0.0, 1.3 + ValleyDeedsPresenter.BODY_M, -0.3))
	wall_b.free()
	_gate("WR6", not low and not walled, "crouched behind the crate: hidden; behind a wall: hidden", "crouched %s walled %s" % [low, walled])
	_gate("WR7", hand and over, "a spell from the hand meets the eyes a theft there meets; PLANTED: a body's height above the hand looks over the wall", "same %s over %s" % [hand, over])
	var len_ok := _sees(_who(10, 9.0, 0.0), Callable(), "lenient") and not _sees(_who(10, 11.0, 0.0), Callable(), "lenient") and not _sees(_who(10, 3.0, 90.0), Callable(), "lenient")
	_gate("WR8", len_ok and _sees(_who(10, 90.0, 180.0, false), Callable(), "omniscient"), "lenient and omniscient keep their rules")
	host.free()
	_gate("WR9", int(lg.error_count()) == 0, "zero script errors", str(lg.errors.slice(0, 3)))
	OS.remove_logger(lg)
	print("WITNESS RULE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
