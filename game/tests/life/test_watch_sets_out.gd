extends SceneTree
## Cloud X: the watch comes to whoever waits where he was seen, whatever the weather (ValleyWatchPursuit). The rule alone, no valley; the
## walked case is test_town_services_gate (GATE_BOOTS seed 7, Dunewick's lock-up, in fog) and test_life_law_country LC7.
##   WS1  in fog the watchman is 118 m off and has not seen him: he sets out and arrives; planted: he never did
##   WS2  once he has had him in view the fog hides a man who runs, and he goes back; the same crime does not bring him again from afar
##   WS3  who comes near again is taken up again; a new crime brings him from afar again
##   WS4  from beyond the town nobody is sent
##   WS6  lost in the fog, he who stands about is told of again: not within the hour, then he comes; planted: nobody ever did
##   WS5  the town is built anew in the middle of it (a load): he is held again and arrives; planted: nobody held him
##   godot --headless --path game --script res://tests/life/test_watch_sets_out.gd

class Deeds extends RefCounted:
	var cause := 1
	func arrest_goal(_slot: int) -> Dictionary:
		return {"guard_key": "g", "cause": cause}


class Guard extends RefCounted:
	var pos := Vector3.ZERO
	var yaw := 0.0
	var eid := 7
	var phase := 0
	var seated := false
	var pose_kind := &""
	var speed_now := 0.0
	var zone := ""
	var target: Variant = null


class Folk extends RefCounted:
	var external_hold := {}
	var nav: Object = null
	var places: Object = null
	var g := Guard.new()
	func agent(key: String) -> Object:
		return g if key == "g" else null
	func _route(_a: Object, _t: Variant) -> void:
		pass


const FOG := 0.42
var fails := 0


func _ok(id: String, cond: bool, what: String, saw := "") -> void:
	fails += int(not cond)
	print("%s %s %s  [%s]" % ["PASS" if cond else "FAIL", id, what, saw])


func _initialize() -> void:
	_run.call_deferred()


func _walk(p: ValleyWatchPursuit, d: Deeds, f: Folk, at: Vector3, seconds: float, now := 0.0) -> Dictionary:
	var r := {}
	for _i in int(seconds * 10.0):
		r = p.tick(0.1, d, f, at, FOG, now)
	return r


func _run() -> void:
	var view := WeatherActs.loses_at(ValleyWatchPursuit.LEASH_M, FOG, "watch_loses")
	for bad: bool in [true, false]:
		ValleyWatchPursuit.planted_never_sent = bad
		var p := ValleyWatchPursuit.new()
		var f := Folk.new()
		var r := _walk(p, Deeds.new(), f, Vector3(117.8, 0.0, 0.0), 90.0)
		if bad:
			_ok("WS1p", not bool(r["pursuing"]) and f.g.pos.length() < 0.1, "PLANTED: the leash of a hunt keeps him at home", "view %.0f m in fog, %s" % [view, str(r)])
		else:
			_ok("WS1", bool(r["pursuing"]) and p.arrived, "from 118 m in fog he comes to who waits", str(r))
	var p2 := ValleyWatchPursuit.new()
	var f2 := Folk.new()
	var d2 := Deeds.new()
	_walk(p2, d2, f2, Vector3(20.0, 0.0, 0.0), 3.0)
	var had: bool = p2.is_pursuing()
	var far := Vector3(f2.g.pos.x + view + 15.0, 0.0, 0.0)
	var lost := p2.tick(0.1, d2, f2, far, FOG)
	var after := _walk(p2, d2, f2, far, 5.0)
	_ok("WS2", had and bool(lost.get("lost", false)) and not bool(after["pursuing"]), "seen and lost in the fog: he goes back and stays", "%s then %s" % [str(lost), str(after)])
	var near := _walk(p2, d2, f2, f2.g.pos + Vector3(view - 10.0, 0.0, 0.0), 1.0)
	p2.tick(0.1, d2, f2, far + Vector3(20.0, 0.0, 0.0), FOG)
	d2.cause = 2
	var anew := _walk(p2, d2, f2, far, 1.0)
	_ok("WS3", bool(near["pursuing"]) and bool(anew["pursuing"]), "near again, or a new crime: he comes", "%s, %s" % [str(near), str(anew)])
	var out := _walk(ValleyWatchPursuit.new(), Deeds.new(), Folk.new(), Vector3(ValleyWatchPursuit.SENT_M + 5.0, 0.0, 0.0), 1.0)
	_ok("WS4", not bool(out["pursuing"]), "from beyond the town nobody is sent", str(out))
	for bad3: bool in [true, false]:
		ValleyWatchPursuit.planted_never_told = bad3
		var p6 := ValleyWatchPursuit.new()
		var f6 := Folk.new()
		_walk(p6, Deeds.new(), f6, Vector3(20.0, 0.0, 0.0), 3.0, 100.0)
		var there := Vector3(f6.g.pos.x + view + 15.0, 0.0, 0.0)
		_walk(p6, Deeds.new(), f6, there, 1.0, 100.0)
		var within := _walk(p6, Deeds.new(), f6, there, 5.0, 130.0)
		var later := _walk(p6, Deeds.new(), f6, there, 90.0, 161.0)
		_ok("WS6p" if bad3 else "WS6", not bool(within["pursuing"]) and bool(later["pursuing"]) != bad3 and p6.arrived != bad3, "PLANTED: lost once, lost for good" if bad3 else "an hour after he lost him he is told of again, and arrives", "%s then %s" % [str(within), str(later)])
	for bad2: bool in [true, false]:
		ValleyWatchPursuit.planted_let_go = bad2
		var p5 := ValleyWatchPursuit.new()
		var f5 := Folk.new()
		_walk(p5, Deeds.new(), f5, Vector3(30.0, 0.0, 0.0), 2.0)
		f5.g = Guard.new()                       # another body of the same name, in nobody's hand
		f5.external_hold.clear()
		_walk(p5, Deeds.new(), f5, Vector3(30.0, 0.0, 0.0), 1.0)
		_ok("WS5p" if bad2 else "WS5", f5.external_hold.has(7) != bad2, "PLANTED: after a load nobody holds him, and his day calls him back" if bad2 else "after a load he is taken again", str(f5.external_hold))
	print("WATCH SETS OUT: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
