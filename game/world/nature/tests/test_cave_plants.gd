extends SceneTree
## The plants of the caves (cave_plants.gd): every kind grows, the same for a seed and another for another, stands on its foot and
## under a cave's ceiling, shines where it says so, and grows on the workers side by side.
## godot --headless --path game --script res://world/nature/tests/test_cave_plants.gd

const Cave := preload("res://world/nature/cave_plants.gd")

var _fails := 0
var _made: Array = []
var _lock := Mutex.new()


func _ok(good: bool, what: String) -> void:
	_fails += 0 if good else 1
	print("%s %s" % ["ok  " if good else "FAIL", what])


static func _corners(d: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	for side: String in ["arrays", "glow_arrays"]:
		if not (d[side] as Array).is_empty():
			out.append_array(d[side][Mesh.ARRAY_VERTEX])
	return out


## What is wrong with a grown plant, "" for nothing.
static func _wrong(kind: String, d: Dictionary) -> String:
	if d.is_empty():
		return "does not grow"
	var low := INF
	var high := -INF
	for q: Vector3 in _corners(d):
		low = minf(low, q.y)
		high = maxf(high, q.y)
	if low == INF:
		return "has no sides"
	if kind != Cave.WALL and (low > 0.05 or low < -0.6):
		return "does not stand on the ground (%.2f)" % low
	if not kind.begins_with("great_") and high > Cave.CEILING_M:
		return "is %.2f m high" % high
	if absf(high - float(d["height_m"])) > 0.01 and kind != Cave.WALL:
		return "says %.2f m and is %.2f" % [d["height_m"], high]
	if (d["glow_arrays"] as Array).size() > 0 and d["glow"] == Color.BLACK:
		return "shines without a colour"
	return ""


func _initialize() -> void:
	var bad: Array[String] = []
	var same: Array[String] = []
	for kind: String in Cave.kinds():
		for s in 3:
			var d := Cave.grow(kind, s)
			var w := _wrong(kind, d)
			if w != "":
				bad.append("%s/%d %s" % [kind, s, w])
				continue
			if _corners(d) != _corners(Cave.grow(kind, s)):
				same.append("%s differs from itself" % kind)
			if s > 0 and _corners(d) == _corners(Cave.grow(kind, 0)):
				same.append("%s/%d is %s/0 again" % [kind, s, kind])
		var one := Cave.grow(kind, 0)
		if not one.is_empty():
			print("     %s: %.2f m high, foot %.2f m, %d corners, %s" % [kind, one["height_m"], one["foot_radius_m"], _corners(one).size(), "shines" if (one["glow_arrays"] as Array).size() > 0 else "does not shine"])
	_ok(bad.is_empty(), "%d kinds grow, stand and fit: %s" % [Cave.kinds().size(), bad])
	_ok(same.is_empty(), "a seed gives its own plant, every time: %s" % [same])
	var dark: Array[String] = []
	for k2: String in ["giant_cap", "giant_cap_teal", "cap_cluster", "caps_glow"]:
		var g := Cave.grow(k2, 0)
		if g.is_empty() or (g["glow_arrays"] as Array).is_empty():
			dark.append(k2)
	_ok(dark.is_empty(), "the caps shine: %s" % [dark])
	_ok(Cave.grow("no_such_plant", 0).is_empty(), "an unknown kind gives nothing")
	# The planted faults: a cap of the open lands under a cave's ceiling, and a plant hung in the air.
	var up := Cave.grow("caps_brown", 0)
	var lifted: PackedVector3Array = up["arrays"][Mesh.ARRAY_VERTEX]
	for i in lifted.size():
		lifted[i].y += 0.5
	up["arrays"][Mesh.ARRAY_VERTEX] = lifted
	_ok(_wrong("giant_cap", Cave.grow("great_cap", 0)) != "" and _wrong("caps_brown", up) != "", "a cap too tall and a plant in the air are found out")
	var names := Cave.kinds()
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var d := Cave.grow(names[posmod(i, names.size())], 1)
		_lock.lock()
		_made.append([names[posmod(i, names.size())], _corners(d)])
		_lock.unlock(), names.size() * 6)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var off := _made.filter(func(m: Array) -> bool: return m[1] != _corners(Cave.grow(m[0], 1)))
	_ok(_made.size() == names.size() * 6 and off.is_empty(), "%d grown on the workers side by side are the same as alone" % _made.size())
	print("SUMMARY: %s" % ("all green" if _fails == 0 else "%d FAIL" % _fails))
	quit(0 if _fails == 0 else 1)
