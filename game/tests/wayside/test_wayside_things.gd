extends SceneTree
## The things of the scenes by the road (WaysideThings): what the words name is there, on the ground, out of the way, and its people are at it.
##   WT1  a kind's words name things (WORDS) -> its plan has them, at an open spot (planted fault: a plan without its ring)
##   WT2  every thing is carved: none empty, none over MOST_FACES, a scene within MOST_SCENE, by day and by night
##   WT3  nobody stands or sits in a thing, whatever the cast (planted fault: a man in the clamp)
##   WT4  whoever sits has a seat under him, its top where NpcAssembler puts his hips (planted fault: a seat a metre off)
##   WT5  nothing reaches the road: at open spots all of it is at least CLEAR_M from the road's middle
##   WT6  on a slope of one in three every thing touches the ground and none is buried
## Run: godot --headless --path game --script res://tests/wayside/test_wayside_things.gd

const T := preload("res://world/wayside/wayside_things.gd")
const WORDS := {"fire ring": "ring", "clamp": "clamp", "trunk": "trunk", "stacking the cut": "cordwood", "hurdle": "hurdle", "strips by the road": "ridge", "linen": "line", "stalls": "stall", "bier": "bier",
	"a cart under": "two_wheeler", "mounds": "mound", "split shield": "warpost", "black beams": "beams", "hearth stone": "hearthstone", "burnt stumps": "burnt", "nettles": "weeds",
	"the door hangs": "doorway", "gatepost": "marked", "fences torn": "torn", "bones": "bones", "a wheel": "wheel", "burst crate": "burst", "tide mark": "tidestone"}
const MOST_FACES := 3600
const MOST_SCENE := 24000
const CLEAR_M := 3.0

var checks := 0
var fails := 0


func _init() -> void:
	_run()
	print("wayside_things: %d/%d checks pass" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, got: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s: %s  [%s]" % ["ok" if ok else "FAIL", id, what, str(got).left(400)])


func _scene(kind: String, n: int, night := false, site := 0) -> Dictionary:
	var d := WaysideModel.doc()
	var st := {"id": "o:test:%d" % site, "road": "r", "s": 50.0, "pos": Vector2(0, 7), "vtype": "", "kinds": [kind], "near_water": true, "near_town": true, "junction": true}
	if kind.begins_with("trace:"):
		return WaysideModel._trace_scene(d, st, kind.substr(6), {}, 1.0)
	var sc := WaysideModel._scene(d, st, kind, 11 + site, 3, "summer", night, 1.0, {})
	while (sc["cast"] as Array).size() > n:
		(sc["cast"] as Array).pop_back()
	return sc


func _run() -> void:
	var d := WaysideModel.doc()
	var out := Vector2(0, 1)
	var bad: Array = []
	var all_kinds: Array = T.NAMES.keys() + T.Traces.NAMES.keys()
	for tk: String in ((d["traces"] as Dictionary)["kinds"] as Dictionary):      # none of what is told about a road is told of nothing
		if T.names_of("trace:" + tk).is_empty():
			bad.append(["trace:" + tk, "nothing"])
	for kind: String in all_kinds:
		var told: Dictionary = d["kinds"][kind] if not kind.begins_with("trace:") else d["traces"]["kinds"][kind.substr(6)]
		var words := JSON.stringify(told).to_lower()
		var need: Array = T.names_of(kind).duplicate()
		for w: String in WORDS:
			if words.contains(w) and not need.has(WORDS[w]):
				need.append(WORDS[w])
		for site in 6:
			var there := {}
			for th: Dictionary in T.plan(_scene(kind, 9, false, site), out, 1):
				there[th["what"]] = true
			for one: String in need:
				if not there.has(one):
					bad.append([kind, one])
	_gate("WT1", bad.is_empty(), "what a scene's words name is there", bad)
	_gate("WT1 planted", not _names({"what": "log"}, "ring"), "a plan without its fire ring is seen")

	var style := PoiStyle.make("hearthfolk", "temperate_meadow")
	bad.clear()
	var said: Array = []
	var standing: Array = []
	var unseated: Array = []
	var in_way: Array = []
	var hang: Array = []
	for kind: String in all_kinds:
		for site in 4:
			var sc := _scene(kind, 9, site % 2 == 1, site)
			var plan: Array = T.plan(sc, out, 1)
			var slope := func(x: float, z: float) -> float: return 0.33 * x if site < 2 else -0.28 * z + 0.1 * x
			var places := T.set_on(plan, slope)
			var all := 0
			for i in plan.size():
				var one := T.make(style, [plan[i]], [places[i]] as Array[Transform3D], 5, true)
				var m: ArrayMesh = one["mesh"]
				var v := (m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array) if m != null else PackedVector3Array()
				all += v.size() / 3
				if v.is_empty() or v.size() / 3 > MOST_FACES:
					bad.append([kind, plan[i]["what"], v.size() / 3])
				var least := INF
				var most := -INF
				var near_road := INF
				for p: Vector3 in v:
					var over := p.y - float(slope.call(p.x, p.z))
					least = minf(least, over)
					most = maxf(most, over)
					near_road = minf(near_road, 7.0 + p.z)
				if least > 0.03 or most < 0.012:
					hang.append([kind, plan[i]["what"], snappedf(least, 0.01), snappedf(most, 0.01)])
				if near_road < CLEAR_M:
					in_way.append([kind, plan[i]["what"], snappedf(near_road, 0.1)])
			said.append("%s %d" % [kind, all])
			if all > MOST_SCENE:
				bad.append([kind, "scene", all])
			var spots: Array = T.spots(sc, out, 1)
			for i in spots.size():
				var hit := _inside(plan, spots[i]["off"], i)
				if hit != "":
					standing.append([kind, i, hit])
				if String(sc["cast"][i]["pose"]).begins_with("sit") and _seat_off(plan, spots[i], i) > 0.2:
					unseated.append([kind, i])
	_gate("WT2", bad.is_empty(), "every thing is carved, within its faces", bad if not bad.is_empty() else said)
	_gate("WT3", standing.is_empty(), "nobody stands in a thing", standing)
	_gate("WT3 planted", _inside(T.plan(_scene("charcoal", 2), out, 1), Vector2(0.3, 0.2), 0) == "clamp", "a man in the clamp is seen")
	_gate("WT4", unseated.is_empty(), "who sits has a seat", unseated)
	var camp := _scene("camp", 3)
	_gate("WT4 planted", _seat_off(T.plan(camp, out, 1), {"off": Vector2(3, 3), "yaw": 0.0}, 0) > 0.2, "a seat elsewhere is seen")
	_gate("WT5", in_way.is_empty(), "nothing in the way", in_way)
	var lost: Array = []
	for site2 in 8:                                               # a fold has its flock, and no sheep stands in a hurdle, a trough or the shepherd
		var sc2 := _scene("shepherd", 2, false, site2)
		var sheep: Array = T.flock(sc2, out, 1)
		for q: Dictionary in sheep:
			var hit2 := _inside(T.plan(sc2, out, 1), q["off"], 99)
			if hit2 != "" or T.spots(sc2, out, 1).any(func(m: Dictionary) -> bool: return (m["off"] as Vector2).distance_to(q["off"]) < 0.9):
				lost.append([site2, q["off"], hit2])
		if sheep.size() < 4:
			lost.append([site2, sheep.size()])
	_gate("WT7", lost.is_empty() and T.flock(_scene("camp", 2), out, 1).is_empty(), "a fold has its sheep, each on free ground", lost)
	_gate("WT6", hang.is_empty(), "each stands on its slope", hang)


func _names(th: Dictionary, what: String) -> bool:
	return String(th["what"]) == what


func _inside(plan: Array, p: Vector2, who: int) -> String:
	for th: Dictionary in plan:
		if int(th.get("seat", -1)) == who:
			continue
		for one: Array in T.stops(String(th["what"]), th["more"]):
			var mid: Vector3 = one[0]
			var size: Vector3 = one[1]
			var q := Basis(Vector3.UP, float(th["yaw"])).inverse() * Vector3(p.x - (th["at"] as Vector2).x, 0, p.y - (th["at"] as Vector2).y) - mid
			if absf(q.x) < size.x * 0.5 + 0.18 and absf(q.z) < size.z * 0.5 + 0.18:
				return String(th["what"])
	return ""


func _seat_off(plan: Array, spot: Dictionary, who: int) -> float:
	for th: Dictionary in plan:
		if int(th.get("seat", -1)) == who:
			var yaw := float(spot["yaw"])
			return ((spot["off"] as Vector2) - Vector2(sin(yaw), cos(yaw)) * 0.15).distance_to(th["at"])
	return INF
