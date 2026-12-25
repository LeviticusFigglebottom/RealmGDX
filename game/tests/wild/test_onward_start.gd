extends SceneTree
## Where a thread waits for him (ValleyOnward.nearest), found with
## less asking of the ground: the same answer as before.
##   ON1  1500 draws of spots, roads and blocked ground: the same spot as the old search, which asked the ground of every one nearer
##        than those before it in the list
##   ON2  the ground is asked a few times, not dozens
##   ON1p planted: taking the nearest without asking the ground differs
##
## Run: godot --headless --path game --script res://tests/wild/test_onward_start.gd

var _fails := 0
var _asked := 0
var _shut := {}


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _clear(at: Vector3) -> bool:
	_asked += 1
	return not _shut.has(at)


## The search as it was.
func _old(spots: Array, pos: Vector3, near: Vector2, was: Dictionary) -> Dictionary:
	var best := {}
	var bd := INF
	for r: Dictionary in spots:
		var d := Vector2(r["pos"].x - pos.x, r["pos"].z - pos.z).length()
		if d < near.x:
			continue
		var score := d + (near.y if was.has(String(r["road"])) or d > near.y else 0.0)
		if score < bd and _clear(r["pos"]):
			bd = score
			best = r
	return best


func _run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var apart := 0
	var blind := 0
	var asked := 0
	var asked_old := 0
	var none := 0
	for n in 1500:
		var spots: Array = []
		_shut.clear()
		for i in rng.randi_range(0, 160):
			var p := Vector3(rng.randi_range(-200, 200), 0, rng.randi_range(-200, 200))
			spots.append({"pos": p, "road": "r%d" % rng.randi_range(0, 4)})
			if rng.randf() < [0.05, 0.4, 0.97][n % 3]:
				_shut[p] = true
		var pos := Vector3(rng.randf_range(-600, 600), 0, rng.randf_range(-600, 600)) if n % 2 else Vector3(rng.randf_range(-200, 200), 0, rng.randf_range(-200, 200))
		var was := {"r1": true} if n % 5 else {}
		_asked = 0
		var a := _old(spots, pos, Vector2(22, 75), was)
		asked_old += _asked
		_asked = 0
		var b := ValleyOnward.nearest(spots, pos, Vector2(22, 75), was, _clear)
		asked += _asked
		apart += int(a != b)
		none += int(b.is_empty())
		blind += int(a != ValleyOnward.nearest(spots, pos, Vector2(22, 75), was, func(_p: Vector3) -> bool: return true))
	_ok("ON1", apart == 0 and none > 5 and none < 750, "the same spot as the old search", "%d apart of 1500, %d without any" % [apart, none])
	_ok("ON2", asked < asked_old, "the ground is asked less", "%d times against %d" % [asked, asked_old])
	_ok("ON1p", blind > 100, "planted: the ground unasked, %d differ" % blind)
	print("RESULT onward_start %s" % ("ALL_PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(int(_fails > 0))
