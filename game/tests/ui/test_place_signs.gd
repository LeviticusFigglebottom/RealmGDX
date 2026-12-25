extends SceneTree
## The signs of the wild places (ui/map/place_sign.gd, data/themes/fantasy/lands/place_signs.json).
##   PS1  each of the kinds of place in wild_places.json has a sign of its own, each family (card template) one, and no sign is idle
##   PS2  any two kinds are told apart at 16 px in grey, a pixel's shift allowed; planted: a sign hardly changed is caught
##   PS3  every sign stays on its square and is neither a speck nor a block
##   godot --headless --path game --script res://tests/ui/test_place_signs.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Sign := preload("res://ui/map/place_sign.gd")
const PX := 16
const APART := 0.38                    # of their ink: two signs that share more than this are one to a hurried eye


## The ink of a sign on PX x PX, 0..1.
func _ink(text: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(PX * PX)
	var shapes := Sign.shapes(text)
	for y in PX:
		for x in PX:
			var n := 0
			for k in 9:
				var p := (Vector2(x, y) + Vector2(k % 3 + 0.5, k / 3 + 0.5) / 3.0) / PX - Vector2(0.5, 0.5)
				var on := false
				for s: Array in shapes:
					if _in(s, p):
						on = not (s[0] in ["O", "K"])
				n += int(on)
			out[y * PX + x] = n / 9.0
	return out


func _in(s: Array, p: Vector2) -> bool:
	var pts: PackedVector2Array = s[2]
	match String(s[0]):
		"P":
			return Geometry2D.is_point_in_polygon(p, pts)
		"L", "K":
			for i in pts.size() - 1:
				if Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p) <= float(s[1]) * 0.5:
					return true
			return false
		"R":
			return absf(p.distance_to(pts[0]) - float(s[3])) <= float(s[1]) * 0.5
	return p.distance_to(pts[0]) <= float(s[3])


## How much of two signs' ink differs, at the best of nine positions.
func _apart(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var sum := 0.0
	for v: float in a:
		sum += v
	for v: float in b:
		sum += v
	var best := INF
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var d := 0.0
			for y in PX:
				for x in PX:
					var x2 := x + dx
					var y2 := y + dy
					d += absf(a[y * PX + x] - (b[y2 * PX + x2] if x2 >= 0 and y2 >= 0 and x2 < PX and y2 < PX else 0.0))
				if d >= best:
					break
			best = minf(best, d)
	return best / maxf(1.0, sum * 0.5)


func _initialize() -> void:
	var u: Object = U.new("place_signs")
	var t := ThemeData.table(Sign.TABLE)
	var signs: Dictionary = t["places"]
	var kinds: Dictionary = WildPlaces.load_json(WildPlaces.DATA_REL)["places"]
	var without := kinds.keys().filter(func(k: String) -> bool: return not signs.has(k))
	var idle := signs.keys().filter(func(k: String) -> bool: return not kinds.has(k))
	var tpl := {}
	for k: String in kinds:
		tpl[String(kinds[k]["template"])] = true
	var bare := tpl.keys().filter(func(f: String) -> bool: return not (t["families"] as Dictionary).has(f))
	u.check(without.is_empty() and idle.is_empty() and bare.is_empty() and kinds.size() >= 88, "PS1: %d kinds and %d families, each its sign" % [kinds.size(), tpl.size()], [without, idle, bare])

	var ink := {}
	for k: String in signs:
		ink[k] = _ink(String(signs[k]))
	var ids: Array = signs.keys()
	var close: Array = []
	var nearest := INF
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var d := _apart(ink[ids[i]], ink[ids[j]])
			nearest = minf(nearest, d)
			if d < APART:
				close.append("%s %s %.2f" % [ids[i], ids[j], d])
	u.check(close.is_empty(), "PS2: any two of them apart, the nearest by %.2f" % nearest, close)
	u.check(_apart(ink["windmill"], _ink(String(signs["windmill"]) + "|C 8,15 1")) < APART and _apart(ink["windmill"], ink["ossuary"]) > APART, "PS2 planted: a sign hardly changed is caught, another is not")

	var odd: Array = []
	for k: String in ids:
		var full := 0.0
		for v: float in ink[k]:
			full += v / (PX * PX)
		var out := false
		for s: Array in Sign.shapes(String(signs[k])):
			for p: Vector2 in s[2]:
				out = out or maxf(absf(p.x), absf(p.y)) + (float(s[3]) if s[0] in ["C", "R"] else 0.0) > 0.53
		if out or full < 0.12 or full > 0.72:
			odd.append("%s %.2f%s" % [k, full, " off its square" if out else ""])
	u.check(odd.is_empty(), "PS3: each on its square, no speck and no block", odd)
	quit(u.finish())
