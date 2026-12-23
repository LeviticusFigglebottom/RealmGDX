extends SceneTree
## Cloud Y (SPEC_LEDGER G137): RoadQuiet, how often the road's everyday life offers itself to the key. Headless, no world, seconds.
##   RQ1  half an hour's walk past somebody every 25 m: an offer every two and a half minutes or so, none sooner than two
##        (planted: with the rule off, one at every meeting)
##   RQ2  whoever stops by somebody has his words within a tenth of a second, however lately another spoke, and the words of all he stands by
##   RQ3  what is not everyday is never held back, walking or running
##   RQ4  an offer that is up stays the same one until he has left it; a trip across the map is not a walk
##
## Run: godot --headless --path game --script res://tests/wild/test_road_quiet.gd

const DT := 1.0 / 30.0
const WALK := 1.7

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("test_road_quiet: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _c(provider: String, id: String, at: Vector3) -> Dictionary:
	return {"provider": provider, "id": id, "pos": at}


## Walks `minutes` along x past somebody each 25 m: [the seconds at which new words came up].
static func _walk(minutes: float) -> Array[float]:
	var q := RoadQuiet.new()
	var x := 0.0
	var t := 0.0
	var up := ""
	var out: Array[float] = []
	while t < minutes * 60.0:
		t += DT
		x += WALK * DT
		var at := Vector3(x, 0, 0)
		q.tick(at, DT)
		var k := roundi(x / 25.0)
		var cands: Array = []
		if absf(x - 25.0 * k) < 4.0:
			cands.append(_c("roadlife" if k % 2 == 0 else "wayside", "p%d" % k, Vector3(25.0 * k, 0, 1.5)))
		var got := q.filter(cands, at)
		var id := "" if got.is_empty() else String(got[0]["id"])
		if id != "" and id != up:
			out.append(t)
		up = id
	return out


static func _least(ts: Array[float]) -> float:
	var m := INF
	for i in range(1, ts.size()):
		m = minf(m, ts[i] - ts[i - 1])
	return m


func _run() -> void:
	var ts := _walk(30.0)
	RoadQuiet.planted_open = true
	var open := _walk(30.0)
	RoadQuiet.planted_open = false
	_gate("RQ1", ts.size() >= 8 and ts.size() <= 13 and _least(ts) >= 120.0 and open.size() > 100, "half an hour's walk past somebody every 25 m",
		"%d offers, %.0f s apart at the least; with the rule off %d" % [ts.size(), _least(ts), open.size()])

	var q := RoadQuiet.new()
	var two := [_c("roadlife", "a", Vector3(1, 0, 0)), _c("wayside", "b", Vector3(0, 0, 2))]
	var x := 0.0
	for i in 60:                                          # one speaks as he comes by; he walks on out of reach
		x += WALK * DT
		q.tick(Vector3(x, 0, 0), DT)
		q.filter([two[0]], Vector3(x, 0, 0))
	q.filter([], Vector3(x, 0, 0))
	x += WALK * DT
	q.tick(Vector3(x, 0, 0), DT)
	var passing := q.filter(two, Vector3(x, 0, 0)).size()
	var waited := 0.0
	while q.filter(two, Vector3(x, 0, 0)).size() < 2 and waited < 3.0:
		q.tick(Vector3(x, 0, 0), DT)
		waited += DT
	_gate("RQ2", passing == 0 and waited <= 0.1, "he stops: they speak", "in passing %d, after %.2f s of standing both" % [passing, waited])

	var lost := 0
	var run := RoadQuiet.new()
	for i in 600:
		var at := Vector3(5.0 * DT * i, 0, 0)
		run.tick(at, DT)
		var got := run.filter([_c("wild", "e", at), _c("places", "s", at), _c("roadlife", "r%d" % (i / 20), at), _c("villains", "v", at)], at)
		for n: String in ["wild", "places", "villains"]:
			if not got.any(func(c: Dictionary) -> bool: return String(c["provider"]) == n):
				lost += 1
	_gate("RQ3", lost == 0, "encounters, places and villains always have their words", "%d lost of 1800" % lost)

	var one := RoadQuiet.new()
	var names := {}
	for i in 40:                                          # two within reach as he goes by, now one nearer, now the other
		var at := Vector3(WALK * DT * i, 0, 0)
		one.tick(at, DT)
		for c: Dictionary in one.filter([_c("roadlife", "a", Vector3(0.5, 0, 1)), _c("roadlife", "b", Vector3(1.5, 0, 1))], at):
			names[c["id"]] = true
	one.filter([], Vector3.ZERO)
	one.tick(Vector3(400, 0, 0), DT)                      # a trip
	for i in 12:
		one.tick(Vector3(400, 0, 0), DT)
	_gate("RQ4", names.size() == 1 and one.standing(), "one voice at a time; set down by a trip he stands", str(names.keys()))
