extends SceneTree
## Cloud Y (SPEC_LEDGER G137): RoadQuiet, how often the road's everyday life offers itself to the key. Headless, no world, seconds.
##   RQ1  half an hour's walk past somebody every 25 m: an offer every two and a half minutes or so, none sooner than two
##        (planted: with the rule off, one at every meeting)
##   RQ2  whoever stops by somebody has his words within a tenth of a second, however lately another spoke, and the words of all he stands by
##   RQ3  what is not everyday is never held back, walking or running
##   RQ4  an offer that is up stays the same one until he has left it; a trip across the map is not a walk
##   RQ5  after anybody's words (a townsman's, a toll's) the everyday is silent for two minutes, and so it is with a town just ahead;
##        going away from the town, or stopping, it speaks (planted: without the two rules it speaks at once in both)
##   RQ6  the caravan on its way and a farmstead count as everyday; their words come with the next filter once, not twice
##   RQ7  the wait for something worth acting on runs through the everyday's words and a road post's, and ends with anybody else's
##        (planted: with the post not named in `passing` it ends the wait)
##   RQ8  walking past the words of a place does not end that wait, using the place does; greeting a traveller does not
##        (planted: with the places not named in `by_use` their words alone end it)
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


static func _rules(change: Dictionary) -> Dictionary:
	var d: Dictionary = (DataRoot.load_json(RoadQuiet.REL) as Dictionary).duplicate(true)
	d.merge(change, true)
	return d


## A townsman's words go; he walks on past somebody every step: seconds until one of them speaks.
static func _after_words(change: Dictionary) -> float:
	var q := RoadQuiet.new(_rules(change))
	var t := 0.0
	for i in 9000:
		var at := Vector3(WALK * DT * i, 0, 0)
		q.tick(at, DT)
		if i < 30:
			q.heard()
			continue
		t += DT
		if not q.filter([_c("roadlife", "a%d" % i, at)], at).is_empty():
			return t
	return INF


## Somebody stands by the road 150 m from a town; he comes by, walking to it (-1) or away (1).
static func _at_town(way: float, change: Dictionary) -> int:
	var q := RoadQuiet.new(_rules(change))
	var n := 0
	for i in 60:
		var at := Vector3(150.0 + way * WALK * DT * i, 0, 0)
		q.tick(at, DT)
		q.ahead(PackedFloat32Array([at.x, 90.0 - way * at.x]))      # the other town, nearer, falls behind
		if i > 10:
			n = maxi(n, q.filter([_c("roadlife", "a", at)], at).size())
	return n


## Twenty seconds along road posts: [the wait since a deed, how many of a post's words show in passing].
static func _post(change: Dictionary, who := "rumours") -> Array:
	var q := RoadQuiet.new(_rules(change))
	var n := 0
	for i in 600:
		var at := Vector3(WALK * DT * i, 0, 0)
		q.tick(at, DT)
		n = q.filter([_c(who, "post", at)], at).size()
		q.heard(not q.offered.is_empty())
	return [roundi(q.since_deed()), n]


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
	var r5 := [_after_words({}), _after_words({"after_any_s": 0.0}), _at_town(-1.0, {}), _at_town(1.0, {}), _at_town(-1.0, {"ahead_m": 0.0})]
	_gate("RQ5", float(r5[0]) >= 119.0 and float(r5[0]) <= 125.0 and float(r5[1]) < 1.0 and int(r5[2]) == 0 and int(r5[3]) == 1 and int(r5[4]) == 1,
		"after a townsman's words, and with a town ahead, the road keeps quiet", str(r5))

	var car := RoadQuiet.new()
	car.tick(Vector3.ZERO, DT)
	car.tick(Vector3(WALK * DT, 0, 0), DT)
	car.also({"id": "caravan:1", "kind": "caravan", "pos": Vector3(2, 0, 0)})
	var c1 := car.filter([{"provider": "places", "id": "farm", "everyday": true, "pos": Vector3(9, 0, 0)}, _c("wild", "e", Vector3.ZERO)], Vector3.ZERO)
	var c2 := car.filter([_c("wild", "e", Vector3.ZERO)], Vector3.ZERO)
	_gate("RQ6", c1.size() == 2 and String(c1[1]["id"]) == "caravan:1" and c2.size() == 1, "one everyday voice of two, the nearer; asked once", "%d, then %d" % [c1.size(), c2.size()])
	var wait := RoadQuiet.new()
	var wx := 0.0
	var seen: Array = []
	for who: Array in [["roadlife", 200], ["wild", 3], ["", 3]]:         # 200 s past travellers; an encounter; a townsman, not ValleyLife's
		for i in int(who[1]) * 30:
			wx += WALK * DT
			wait.tick(Vector3(wx, 0, 0), DT)
			wait.filter([_c(String(who[0]), "w", Vector3(wx, 0, 0))] if String(who[0]) != "" else [], Vector3(wx, 0, 0))
			wait.heard(not wait.offered.is_empty())
		seen.append(roundi(wait.since_deed()))
		if String(who[0]) == "wild":
			for i in 300:
				wait.tick(Vector3(wx, 0, 0), DT)
			seen.append(roundi(wait.since_deed()))
	var posts: Array = [_post({}), _post({"passing": []})]
	_gate("RQ7", seen == [200, 0, 10, 0] and posts == [[20, 1], [0, 1]], "greeting travellers and reading a post are not something worth acting on; an encounter or a townsman is",
		"%s; a post %s" % [str(seen), str(posts)])
	var place: Array = [_post({}, "places"), _post({"by_use": []}, "places")]
	var use := RoadQuiet.new()
	var after: Array = []
	for who: String in ["roadlife", "rumours", "places"]:
		for i in 300:
			use.tick(Vector3(WALK * DT * i, 0, 0), DT)
		use.used(who)
		after.append(roundi(use.since_deed()))
	_gate("RQ8", place == [[20, 1], [0, 1]] and after == [10, 20, 0], "a place he walks past is no deed, one he goes up to is", "%s; used %s" % [str(place), str(after)])
	_gate("RQ4", names.size() == 1 and one.standing(), "one voice at a time; set down by a trip he stands", str(names.keys()))
