extends SceneTree
## Cloud Y, the scenic places' forms (world/wild/places/scenic_forms.gd, scenic_stand.gd). Headless, no world, about a minute.
##   SF1  each form is there: finite, on its feet, within its budget of faces, the same twice from one seed, another from another
##        (planted: a corner that is no number is caught)
##   SF2  no two forms are alike in outline and colour (planted: a copy is caught)
##   SF3  whoever comes along the open side reaches the spot, on foot and in the saddle, and is not walled in
##        (planted: a wall across it is caught)
##   SF4  on sloping ground each form's feet follow it: nothing it stands on hangs or sinks (planted: the form laid flat is caught)
##   SF5  four workers shaping at once give what the main thread gives
##   SF6  the stand: up when he comes near, gone when he leaves, walls without a display, its ground held against the woods
##        (planted: ground not held is caught)
##   SF7  a scenic place turns its open side to the nearest road and takes the most level of the ground it may have; a way too steep for a horse is seen as such
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_scenic_forms.gd

const Forms := preload("res://world/wild/places/scenic_forms.gd")
const CD := preload("res://tests/wild/test_wild_country_data.gd")
const FACES_MAX := 60000
const FACES_MIN := 900

var checks := 0
var fails := 0


class Slope extends RefCounted:
	var k := 0.0
	var laid := true                 # false: only the plan's heights, half a metre off
	func ground_y_at(x: float, z: float) -> float:
		return 40.0 + x * k + z * k * 0.5 - (0.0 if laid else 0.5)


class Hill extends WildCountry.CountryTerrain:
	func height(x: float, _z: float) -> float:
		return 10.0 * smoothstep(30.0, 45.0, x)


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _faults(made: Dictionary, id := "") -> String:
	var vs: PackedVector3Array = made["arrays"][Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = made["arrays"][Mesh.ARRAY_INDEX]
	var faces := ix.size() / 3
	if faces < FACES_MIN or faces > FACES_MAX:
		return "%d faces" % faces
	var lo := INF
	var far := 0.0
	var wide := 0.0
	for q in vs:
		if not q.is_finite():
			return "a corner that is no number"
		lo = minf(lo, q.y)
		far = maxf(far, Vector2(q.x, q.z).length())
		wide = maxf(wide, maxf(absf(q.x), absf(q.z)))
	var kit := made.has("kit")
	if lo > 0.05 or lo < (-6.0 if kit else -1.2):
		return "its lowest corner at %.2f" % lo
	var reach := float((ScenicStand.Forms.forms().get(id, {}) as Dictionary).get("reach", 20.0)) if id != "" else 20.0
	if far > maxf(float(made["radius"]) + (18.0 if kit else 3.5), reach):
		return "reaches %.1f m of its %.1f" % [far, float(made["radius"])]
	if wide > reach + 0.5:                 # beyond the ground it was told of it would hang in the air or lie buried on a slope
		return "stands out to %.1f m on ground known to %.1f" % [wide, reach]
	return ""


## Outline and colour in a dozen numbers: height, width, how the faces lie by height, the share of each hue.
static func _look(made: Dictionary) -> PackedFloat32Array:
	var vs: PackedVector3Array = made["arrays"][Mesh.ARRAY_VERTEX]
	var cs: PackedColorArray = made["arrays"][Mesh.ARRAY_COLOR]
	var hi := 0.01
	var wide := 0.01
	for q in vs:
		hi = maxf(hi, q.y)
		wide = maxf(wide, Vector2(q.x, q.z).length())
	var out := PackedFloat32Array()
	out.resize(16)
	out[0] = log(hi) * 0.5
	out[1] = log(wide) * 0.5
	for t in range(0, vs.size() - 2, 3):
		var area := (vs[t + 1] - vs[t]).cross(vs[t + 2] - vs[t]).length()
		var c := cs[t]
		out[2 + clampi(int((vs[t].y / hi) * 5.0), 0, 4)] += area
		out[7 + (8 if c.s < 0.25 else clampi(int(c.h * 8.0), 0, 7))] += area
	var a := 0.0
	var b := 0.0
	for i in range(2, 7):
		a += out[i]
	for i in range(7, 16):
		b += out[i]
	for i in range(2, 16):
		out[i] /= maxf(a if i < 7 else b, 0.0001)
	return out


static func _apart(x: PackedFloat32Array, y: PackedFloat32Array) -> float:
	var s := 0.0
	for i in x.size():
		s += (x[i] - y[i]) * (x[i] - y[i])
	return sqrt(s)


## The first wall within `rad` of the way from outside to the spot (walls lower than a step do not count, nor those over his head).
static func _in_the_way(solids: Array, spot: Vector3, from: Vector3, rad: float, tall: float) -> String:
	for k in 41:
		var p := from.lerp(spot, float(k) / 40.0)
		for s: Array in solids:
			var ce: Vector3 = s[0]
			var sz: Vector3 = s[1]
			if ce.y + sz.y * 0.5 < 0.35 or ce.y - sz.y * 0.5 > tall:
				continue
			var q := (p - ce).rotated(Vector3.UP, -float(s[2]))
			var out := Vector2(maxf(absf(q.x) - sz.x * 0.5, 0.0), maxf(absf(q.z) - sz.z * 0.5, 0.0)).length()
			if out < rad:
				return "a wall %s at %s" % [str(sz), str(ce)]
	return ""


## How far the lowest corners stray from the ground under them: corners within half a metre of the lowest near them.
static func _stray(made: Dictionary, k: float) -> float:
	var vs: PackedVector3Array = made["arrays"][Mesh.ARRAY_VERTEX]
	var low := {}
	for q in vs:
		var c := Vector2i(int(floorf(q.x)), int(floorf(q.z)))
		var up := q.y - (q.x * k + q.z * k * 0.5)
		low[c] = minf(float(low.get(c, INF)), up)
	var n := 0
	var bad := 0
	for c: Vector2i in low:
		n += 1
		if float(low[c]) < -1.0:
			bad += 1
	return float(bad) / maxf(float(n), 1.0)


static func _sig(made: Dictionary) -> int:
	return hash([made["arrays"][Mesh.ARRAY_VERTEX], made["arrays"][Mesh.ARRAY_COLOR], str(made["solids"]), str(made["lights"]), str(made["beasts"])])


func _run() -> void:
	Forms.warm()
	var made := {}
	var bad: Array[String] = []
	var slow := 0.0
	var words := WildPlaces.load_json(WildPlaces.SCENIC_REL)
	for id: String in Forms.forms():
		if not (words["places"] as Dictionary).has("sc:" + id):
			bad.append(id + " has no words")
		var t0 := Time.get_ticks_usec()
		made[id] = Forms.make_form(id, 11)
		slow = maxf(slow, float(Time.get_ticks_usec() - t0) / 1000.0)
		var f := _faults(made[id], id)
		if f != "":
			bad.append("%s: %s" % [id, f])
		if _sig(Forms.make_form(id, 11)) != _sig(made[id]):
			bad.append(id + " differs from itself")
		if _sig(Forms.make_form(id, 12)) == _sig(made[id]):
			bad.append(id + " is the same from another seed")
	var bent: Dictionary = (made["down_moon"] as Dictionary).duplicate(true)
	var bv: PackedVector3Array = bent["arrays"][Mesh.ARRAY_VERTEX]
	bv[5] = Vector3(NAN, 0, 0)
	bent["arrays"][Mesh.ARRAY_VERTEX] = bv
	_gate("SF1", bad.is_empty() and _faults(bent) != "" and _faults(made["red_thread"]) != "", "%d forms, whole, on their feet, each from its own seed" % made.size(), "%s; slowest %.0f ms" % [str(bad), slow])

	var looks := {}
	for id: String in made:
		looks[id] = _look(made[id])
	var near := INF
	var pair := ""
	var ids: Array = made.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var d := _apart(looks[ids[i]], looks[ids[j]])
			if d < near:
				near = d
				pair = "%s and %s" % [ids[i], ids[j]]
	var twin := _apart(looks["one_tree"], _look(Forms.make_form("one_tree", 99)))
	_gate("SF2", near > 0.22 and twin < 0.22, "no two alike in outline and colour", "nearest %s %.2f; one form from two seeds %.2f" % [pair, near, twin])

	bad.clear()
	for id: String in made:
		var m: Dictionary = made[id]
		var spot: Vector3 = m["spot"]
		var out := Vector3(spot.x, 0.0, spot.z).normalized() * (float(m["radius"]) + 4.0) if spot.z > 0.0 else Vector3(0, 0, float(m["radius"]) + 4.0)
		var way := _in_the_way(m["solids"], spot, out, 0.38, 1.9)
		if way != "":
			bad.append("%s on foot: %s" % [id, way])
		var stop := spot + (out - spot).normalized() * 1.2      # a rider stops a step sooner
		way = _in_the_way(m["solids"], stop, out, 0.75, 2.6)
		if way != "":
			bad.append("%s in the saddle: %s" % [id, way])
	var shut: Array = (made["down_moon"]["solids"] as Array).duplicate()
	shut.append([Vector3(0, 1, 3.4), Vector3(4, 2, 0.3), 0.0])
	_gate("SF3", bad.is_empty() and _in_the_way(shut, Forms.forms()["down_moon"]["spot"], Vector3(0, 0, 9), 0.38, 1.9) != "", "the way to each is open, on foot and in the saddle", str(bad))

	bad.clear()
	var g := PackedFloat32Array()
	for j in Forms.GRID:
		for i in Forms.GRID:
			var x := (float(i) / float(Forms.GRID - 1) * 2.0 - 1.0) * Forms.GRID_M
			var z := (float(j) / float(Forms.GRID - 1) * 2.0 - 1.0) * Forms.GRID_M
			g.append(x * 0.12 + z * 0.06)
	for id: String in made:
		var share := _stray(Forms.make_form(id, 11, g), 0.12) - _stray(made[id], 0.0)      # what is sunk on the level is meant to be
		if share > (0.12 if (made[id] as Dictionary).has("kit") else 0.06):      # the second kit has a cliff and an islet whose foot goes into the hill
			bad.append("%s %.0f%% sunk" % [id, share * 100.0])
	var flat := _stray(made["scarecrow_wedding"], 0.35)
	_gate("SF4", bad.is_empty() and flat > 0.06, "on a slope each follows the ground", "%s; laid flat on a steep one %.0f%%" % [str(bad), flat * 100.0])

	bad.clear()
	var outs: Array = []
	var tasks: Array[int] = []
	for id: String in made:
		var o: Array = [{}]
		outs.append(o)
		tasks.append(WorkerThreadPool.add_task(ScenicStand._shape.bind(id, 11, PackedFloat32Array(), o)))
	for i in tasks.size():
		WorkerThreadPool.wait_for_task_completion(tasks[i])
		if _sig((outs[i] as Array)[0]) != _sig(made[ids[i]]):
			bad.append(String(ids[i]))
	_gate("SF5", bad.is_empty(), "workers side by side shape the same", str(bad))

	await _stand_checks()

	var t := CD.MadeCountry.new()
	var roads := t.roads()
	var off: Array[String] = []
	for q: Vector2 in [Vector2(700, 300), Vector2(-500, 620), Vector2(320, -700)]:
		var yaw := WildCountry.road_yaw(roads, q)
		var step := q + Vector2(sin(yaw), cos(yaw)) * 10.0
		if WildCountryNests.road_dist(roads, step) > WildCountryNests.road_dist(roads, q) - 9.5 and WildCountryNests.road_dist(roads, q) > 14.0:
			off.append(str(q))
	var hill := Hill.new()
	if float(WildCountry.look_up(hill, Vector2(0, 0), Vector2(80, 0), 200.0, 2.0)["climb"]) < 0.5 or float(WildCountry.look_up(hill, Vector2(0, 0), Vector2(0, 80), 200.0, 2.0)["climb"]) > 0.05:
		off.append("the steepest of the way is misread")
	if bool(WildCountry.look_up(hill, Vector2(20, 0), Vector2(-60, 0), 200.0, 2.0)["hidden"]) or not bool(WildCountry.look_up(hill, Vector2(20, 0), Vector2(90, 0), 200.0, 2.0)["hidden"]):
		off.append("what the land hides is misread")
	var two: Array = [{"id": "behind", "points": PackedVector2Array([Vector2(90, 0), Vector2(90, 5)])}, {"id": "before", "points": PackedVector2Array([Vector2(-60, 0), Vector2(-60, 5)])}]
	if (WildCountry.way_from(hill, two, Vector2(20, 0), 200.0, 2.0)["road"] as Vector2).x > 0.0:
		off.append("it turns to the road behind the hill, a little nearer, and not to the one that sees it")
	_gate("SF7", off.is_empty(), "its open side to the road; the way up from it is measured", str(off))
	print("test_wild_scenic_forms: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _stand_checks() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var st := ScenicStand.new()
	holder.add_child(st)
	var w := Slope.new()
	w.k = 0.05
	var at := Vector3(100, 0, 50)
	var list: Array = [{"id": "wc:sc:down_moon:1", "poi": "sc:down_moon", "pos": at, "yaw": 0.7, "road": Vector2(at.x + 60.0, at.z)}, {"id": "wc:sc:nobody:1", "poi": "sc:no_such_place", "pos": at, "yaw": 0.0}]
	st.setup(w, list, 11, false)
	var bad: Array[String] = []
	if st.rows.size() != 1:
		bad.append("%d rows" % st.rows.size())
	st.tend([at + Vector3(ScenicStand.DROP_M + 20.0, 0, 0)] as Array[Vector3], 0.0)
	if not st._busy.is_empty():
		bad.append("built for nobody")
	var until := Time.get_ticks_msec() + 30000          # the worker's time is the machine's, not a count of frames
	while Time.get_ticks_msec() < until:
		st.tend([at + Vector3(40, 0, 0)] as Array[Vector3], 0.0)
		if st.is_up("wc:sc:down_moon:1"):
			break
		await process_frame
	var node := st.node_of("wc:sc:down_moon:1")
	if node == null or node.get_node_or_null("Walls") == null or node.get_node("Walls").get_child_count() < 1:
		bad.append("not standing")
	else:
		var mid := ScenicStand.middle(at, 0.7, "down_moon")
		if absf(node.position.y - w.ground_y_at(mid.x, mid.z)) > 0.01 or Vector2(node.position.x - mid.x, node.position.z - mid.z).length() > 0.01:
			bad.append("stands at %s" % str(node.position))
	st.tend([at + Vector3(ScenicStand.DROP_M + 20.0, 0, 0)] as Array[Vector3], 0.0)      # and again, from far off, before the ground is laid
	w.laid = false
	for lay in 2:
		until = Time.get_ticks_msec() + 30000
		while Time.get_ticks_msec() < until:
			st.tend([at + Vector3(150, 0, 0)] as Array[Vector3], 0.0)
			await process_frame
			if st.is_up("wc:sc:down_moon:1") and st._busy.is_empty():
				break
		w.laid = true
		if lay == 0:
			st.tend([at + Vector3(150, 0, 0)] as Array[Vector3], 0.0)
	node = st.node_of("wc:sc:down_moon:1")
	var m2 := ScenicStand.middle(at, 0.7, "down_moon")
	if node == null or absf(node.global_position.y - w.ground_y_at(m2.x, m2.z)) > 0.01:
		bad.append("left where the plan had it when the ground came in")
	st.tend([at + Vector3(ScenicStand.DROP_M + 20.0, 0, 0)] as Array[Vector3], 0.0)
	if st.is_up("wc:sc:down_moon:1"):
		bad.append("never let go")
	var woods := NaturePlaces.new()
	var free := woods._is_held(Vector2(at.x, at.z), 1.0)
	var held := st.ground_held()
	woods.hold(held[0], held[1])
	if free or not woods._is_held(Vector2(at.x, at.z), 1.0) or woods._is_held(Vector2(at.x + 60.0, at.z + 12.0), 1.0):
		bad.append("its ground is not held")
	for k in 58:
		if not woods._is_held(Vector2(at.x + float(k), at.z), 0.0):
			bad.append("the gap from the road is shut at %d m" % k)
			break
	holder.queue_free()
	await process_frame
	_gate("SF6", bad.is_empty(), "up when he comes, walls and all, gone when he leaves; the woods keep off", str(bad))
