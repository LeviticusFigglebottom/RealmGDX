extends SceneTree
## Cloud WE: a cart that is met head on (RoadTraffic, data/ai/road_traffic.json `meet`), without a world: a straight road on a
## flat field and somebody who comes the other way down its middle and turns aside for nobody.
##   RM1  he and the cart pass without either stopping, no wheel nearer to him than the clearance; planted: nose to nose
##   RM2  the carter says a word, once
##   RM3  behind him the cart takes its lane again, and never moves by a jump
##   RM4  one who stands in the road stops it; when he has stood long enough it goes round him
##   RM5  water at its right hand: it does not drive into it, it stops
##   RM6  he who rides at the cart's right hand is not driven into: it gives way to the left
##   RM7  the same for a mule train
## Run: godot --headless --path game --script res://ai/tests/test_road_meet.gd

class Field extends RefCounted:
	var wet := Rect2()
	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0
	func natural_y_at(_x: float, _z: float) -> float:
		return 0.0
	func is_walkable(p: Vector3) -> bool:
		return not wet.has_point(Vector2(p.x, p.z))

const ROAD := "north_quarry_road"
const DT := 0.05

var checks := 0
var fails := 0
var field := Field.new()
var tr: RoadTraffic = null


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("  %s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, detail])


func _set_at(g: RoadTraffic.Group, s: float) -> void:
	var r: Dictionary = tr.roads[ROAD]
	var span := float(r["s1"]) - float(r["s0"])
	var base := (float(g.slot) + g.phase * 0.6) / float(tr._slots_on(g)) * span * 2.0 + (span if g.dir == 1 else 0.0)
	g.s_offset = base + g.speed * tr._time_s - (s - float(r["s0"]))
	g.slow = 1.0
	g.aside = 0.0
	g.waited = 0.0
	g.yields = false
	tr._were = []


## He comes from 60 m ahead at `mps` on the line z = `lane`; he stops before what stands before him, and goes round nothing.
func _meet(g: RoadTraffic.Group, lane: float, mps: float, secs: float) -> Dictionary:
	_set_at(g, 90.0)
	tr.tick(DT, [])
	var him := Vector3(g.pos.x + 60.0, 0.0, lane)
	var out := {"near": INF, "still": 0.0, "passed": false, "jump": 0.0, "over": 0.0, "said": 0}
	var was := g.pos
	for _i in int(secs / DT):
		var ahead := him.x - g.pos.x
		var stuck := mps > 0.0 and absf(ahead) < 3.0 and ahead > -5.0 and absf(him.z - g.pos.z) < 1.3
		if not stuck:
			him.x -= mps * DT
		var before := g.spoke
		tr.tick(DT, [him])
		tr.gate.tick(DT)
		tr.tick_barks(him, Vector3(-1, 0, 0))
		out["said"] += int(g.spoke and not before)
		if g.slow < 0.05 or stuck:
			out["still"] += DT
		if ahead < 1.0 and ahead > -5.0:
			out["near"] = minf(out["near"], absf(him.z - g.pos.z))
		out["over"] = maxf(out["over"], absf(g.pos.z)) if g.pos.z != 0.0 else out["over"]
		out["jump"] = maxf(out["jump"], g.pos.distance_to(was))
		was = g.pos
		out["passed"] = out["passed"] or him.x < g.pos.x - 6.0
	return out


func _run() -> void:
	print("== test_road_meet ==")
	HandBars.clear()
	var clock := ValleyClock.new()
	clock.set_minute(11 * 60)
	var gate := AmbientBarkGate.new()
	tr = RoadTraffic.new()
	root.add_child(tr)
	tr.setup(field, clock, gate, {"visuals": false, "road_splines": {ROAD: PackedVector2Array([Vector2(0, 0), Vector2(150, 0), Vector2(300, 0)])}})
	var g: RoadTraffic.Group = null
	for q: RoadTraffic.Group in tr.groups:
		if q.is_cart:
			g = q
	for mps: float in [3.9, 9.6, 1.6]:
		var m := _meet(g, 0.0, mps, 40.0 if mps > 2.0 else 60.0)
		tr.meets = false
		var old := _meet(g, 0.0, mps, 40.0 if mps > 2.0 else 60.0)
		tr.meets = true
		_ok("RM1", bool(m["passed"]) and float(m["still"]) == 0.0 and float(m["near"]) > 1.6 and not (bool(old["passed"]) and float(old["still"]) == 0.0), "at %.1f m/s they pass, neither stops; as it was they stand" % mps, "%s; as it was %s" % [m, old])
		_ok("RM2", int(m["said"]) == 1 and int(old["said"]) == 0, "the carter says his word once", gate.last_record.get("text", ""))
		_ok("RM3", absf(g.pos.z) < 0.7 and float(m["jump"]) < 0.12, "it takes its lane again, never by a jump", "%.2f m off the middle, %.3f m a step" % [absf(g.pos.z), m["jump"]])
	# one who stands there
	_set_at(g, 90.0)
	tr.tick(DT, [])
	var stands := Vector3(g.pos.x + 12.0, 0.0, 0.0)
	var stood := 0.0
	var beside := INF
	for _i in int(60.0 / DT):
		tr.tick(DT, [stands])
		stood += DT if g.slow < 0.05 else 0.0
		if absf(stands.x - g.pos.x) < 1.0:
			beside = minf(beside, absf(g.pos.z - stands.z))
	_ok("RM4", stood > 6.0 and stood < 20.0 and g.pos.x > stands.x + 6.0 and beside > 1.6, "one who stands there stops it a while, then it goes round him", "stood %.1f s, %.1f m beside him, now %.1f m on" % [stood, beside, g.pos.x - stands.x])
	# water at its right hand (it goes +x: its right is +z)
	field.wet = Rect2(0, 1.9, 300, 20)
	var w := _meet(g, 0.0, 3.9, 30.0)
	_ok("RM5", float(w["over"]) < 1.0 and float(w["still"]) > 1.0, "no wheel in the water: it stops", w)
	field.wet = Rect2()
	var right := _meet(g, 1.6, 3.9, 40.0)
	_ok("RM6", bool(right["passed"]) and float(right["near"]) > 1.6 and float(right["still"]) == 0.0, "he keeps to its right hand: it goes over to the left", right)
	g.is_cart = false
	g.mules = 3
	g.lane = 0.9
	var mules := _meet(g, 0.0, 3.9, 40.0)
	_ok("RM7", bool(mules["passed"]) and float(mules["still"]) == 0.0 and float(mules["near"]) > 1.6, "a mule train gives way as well", mules)
	tr.queue_free()
	await process_frame
	print("TEST_ROAD_MEET: %d/%d passed" % [checks - fails, checks])
	quit(fails)
