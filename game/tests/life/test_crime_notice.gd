extends SceneTree
## The cause of the thefts nobody saw (docs/cloud/x/law.md, "Six thefts and nobody saw"): cheap, no valley booted.
##   CN1  a bystander who misses one theft may see the next: over many hours no spree of six goes unseen
##   CN2  PLANTED FAULT: with one throw of the notice die an hour, as before, whole sprees go unseen
##   CN3  asking twice before the deed gives the same answer (looking round first is honest)
##   CN4  the thief at a counter is seen over it, and not through a wall
##   CN5  PLANTED FAULT: a sight line to the feet alone stops at the counter, as before
##   godot --headless --path game --script res://tests/life/test_crime_notice.gd

const HOURS := 200
const SPREE := 6

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, detail])


## Six thefts an hour from one keeper, a bystander 6 m off with a clear line, half turned away: the thief is in
## the corner of their eye, where the notice die is thrown (facing him they always see it: test_witness_rule WR1). {unseen sprees, seen thefts,
## answers that changed on asking twice}.
func _sprees(planted: bool) -> Dictionary:
	CrimeWitness.planted_one_die = planted
	var s: Object = ValleyPeople.build(11, 8 * 60)
	var thief: int = s.player_join(0, "Thief", {"location": s.venue, "look_phrase": "a grey cloak"})
	var keeper := int(s.person_by_key(&"maelis_coin"))
	var by := int(s.person_by_key(&"vela_loom"))
	var obs: Array = [{"id": by, "pos": Vector3(0.0, 1.55, 6.0), "facing": Vector3(1.0, 0.0, -0.2).normalized(), "awake": true}]
	var out := {"unseen": 0, "seen": 0, "changed": 0}
	for _h in HOURS:
		var n := 0
		for _k in SPREE:
			var w := CrimeWitness.witnesses(s, thief, keeper, Vector3.ZERO, obs)
			out.changed += int(w != CrimeWitness.witnesses(s, thief, keeper, Vector3.ZERO, obs))
			n += w.size()
			s.submit_deed(CrimeWitness.deed("Theft", thief, [keeper], int(s.venue), 0.6, w, 1, [1, 0], 0, "stall"))
			s.advance_ticks(0)
		out.seen += n
		out.unseen += int(n == 0)
		s.set_tick(int(s.tick) + 60)           # the next hour, the way the valley's store follows the Chronicle
	CrimeWitness.planted_one_die = false
	return out


func _box(size: Vector3, at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	c.shape = sh
	b.add_child(c)
	b.position = at
	root.add_child(b)
	return b


func _run() -> void:
	var now := _sprees(false)
	_gate("CN1", int(now.unseen) == 0 and int(now.seen) > HOURS * SPREE / 2, "no spree of six in the corner of an eye goes unseen",
		"%d of %d sprees unseen, %d of %d thefts seen" % [now.unseen, HOURS, now.seen, HOURS * SPREE])
	var old := _sprees(true)
	_gate("CN2", int(old.unseen) >= HOURS / 20, "PLANTED FAULT: one throw an hour leaves whole sprees unseen", "%d of %d sprees unseen" % [old.unseen, HOURS])
	_gate("CN3", int(now.changed) == 0, "asking twice before the deed gives the same answer", "%d changed" % now.changed)

	var pr := ValleyDeedsPresenter.new()
	pr.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(pr)
	var eye := Vector3(0.0, 1.55, 0.0)
	var feet := Vector3(0.0, 0.0, 2.1)
	var counter := _box(Vector3(2.0, 0.95, 0.5), Vector3(0.0, 0.475, 0.9))
	for _i in 3:
		await physics_frame
	var over := pr._los(eye, feet)
	pr.planted_feet_only = true
	var planted := pr._los(eye, feet)
	pr.planted_feet_only = false
	counter.free()
	var wall := _box(Vector3(6.0, 3.0, 0.2), Vector3(0.0, 1.5, 1.0))
	for _i in 3:
		await physics_frame
	var through := pr._los(eye, feet)
	_gate("CN4", over and not through, "seen over a counter, not through a wall", "counter %s, wall %s" % [over, through])
	_gate("CN5", not planted, "PLANTED FAULT: a line to the feet alone stops at the counter", "seen %s" % planted)
	wall.free()
	pr.free()
	print("CRIME NOTICE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
