extends RefCounted
## The forest's knot: who lies over whom is reckoned from where the roots cross, and he takes the one that is free. Another one, and the last one off comes back.
const END := "free"
const END_2 := "left"
const FIRST := "look"
const HOUR := 13.0


static func _begin(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if m.num("met") == 0:
		await t.do(p, m, "look")
		await p.close_all()


static func _pull(t: Variant, p: Variant, m: PlaceMoment, i: int) -> void:
	await t.do(p, m, "pull%d" % i, 15.0)
	await p.frames(64)


static func _down_to(t: Variant, p: Variant, m: PlaceMoment, n: int) -> void:
	for tries in 9:
		if m.left_().size() <= n:
			return
		await _pull(t, p, m, int(m.free_()[0]))


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var lie: Array = m.order()
	var steps: Array = m.undone(m.exits(), func(i: int, left: Array, go: Array) -> Array: return m.over_it(i, left, go, lie))
	t._gate("ZI1", steps.size() == 7 and steps.all(func(f: Array) -> bool: return f.size() <= 2), "it can be undone, and never more than two are free at a time", "%s" % [steps])
	var most := 0                                          # ... whichever of them he takes first, and the lowest is always the last
	var todo: Array = [range(7)]
	var seen := {}
	while not todo.is_empty():
		var left: Array = todo.pop_back()
		if left.is_empty() or seen.has(hash(left)):
			continue
		seen[hash(left)] = true
		var free: Array = left.filter(func(i: int) -> bool: return m.over_it(i, left, m.exits(), lie).is_empty())
		most = maxi(most, free.size() if left.size() == 1 or not free.has(int(lie[-1])) else 99)
		for f: int in free:
			todo.append(left.filter(func(i: int) -> bool: return i != f))
	t._gate("ZI1a", most == 2, "however he goes about it there are one or two, and the lowest stays to the end", "%d, %d states" % [most, seen.size()])
	t._gate("ZI1p", m.undone(m.exits(), func(i: int, left: Array, _go: Array) -> Array: return [i] if left.size() > 1 else []).is_empty(), "planted: a knot in which each is held is told to have no way out")
	var clear := true                                      # who lies above is drawn above, by a hand's breadth, wherever two cross
	for i in 7:
		for j in 7:
			var x: Vector2 = m.crosses(i, j, m.exits()) if i != j else Vector2.INF
			if x.is_finite() and m._rank(lie, i) < m._rank(lie, j):
				clear = clear and _out(m, i, x) > _out(m, j, x) + 0.14
	t._gate("ZI2", clear, "wherever two cross, the one above is drawn above")
	await _begin(t, p, m)
	await _down_to(t, p, m, 5)
	t._gate("ZI3", m.taken().size() == 2 and not m.has_thing("root%d" % m.taken()[0]), "two that were free are off", str(m.taken()))
	for n in 2:
		var held: Array = m.left_().filter(func(i: int) -> bool: return not m.free_().has(i))
		var was: int = m.taken().size()
		await _pull(t, p, m, int(held[0]))
		t._gate("ZI4", m.num("fails") == n + 1 and m.taken().size() == was - 1, "a held one, and the last one off comes back", str(m.pm.said.slice(-1)).left(110))
	var say: String = m.pm.said[-1]
	t._gate("ZI5", m.doc["names"].filter(func(s: String) -> bool: return say.contains(s)).size() >= 2, "after the second time he is told which lies over which", say.left(200))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _begin(t, p, m)
	await _down_to(t, p, m, 4)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _begin(t, p, m)
	await _down_to(t, p, m, 1)
	t._gate("ZI6", m.left_().size() == 1 and m.spots().size() == 2 and m.ended() == 0, "one is left, and he may pull it or let it be")
	await _pull(t, p, m, int(m.left_()[0]))


static func right_2(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _begin(t, p, m)
	await _down_to(t, p, m, 1)
	await t.do(p, m, "let")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("face") and m.spots().is_empty() and not range(7).any(func(i: int) -> bool: return m.has_thing("root%d" % i))


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("root%d" % int(m.order()[-1])) and m.spots().is_empty()


## How far out of the stone a root lies at that place of it.
static func _out(m: PlaceMoment, i: int, at: Vector2) -> float:
	var n := Vector3(0.0, sin(m.LEAN), cos(m.LEAN))
	var best := INF
	var out := 0.0
	for q: Vector3 in m._paths[i]:
		var d: Vector3 = q - m._on(at.x, at.y, 0.0)
		var flat := (d - n * d.dot(n)).length()
		if flat < best:
			best = flat
			out = d.dot(n)
	return out


## For the picture tool.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var b := Basis(Vector3.UP, m.yaw)
	var c: Vector3 = m.mid_
	await t.view(m, "whole", c + b * Vector3(4.0, 3.6, 7.0), c + b * Vector3(0.0, 1.2, -1.0))
	await t.view(m, "eye", c + b * Vector3(0.0, 1.75, 3.1), c + b * Vector3(0.0, 1.9, -2.0))
	await _begin(t, p, m)
	await p.walk_keys(m._foot[int(m.free_()[0])], 0.3, 20.0)
	await p.frames(5)
	await t.view(m, "at_it", c + b * Vector3(-1.6, 2.5, 3.6), c + b * Vector3(0.0, 1.5, -1.6))
	await _down_to(t, p, m, 3)
	await p.walk_keys(c + b * Vector3(0.0, 0.0, 6.0), 0.5, 20.0)
	await t.view(m, "three", c + b * Vector3(0.0, 1.75, 2.9), c + b * Vector3(0.0, 1.9, -2.0))
	for e: String in ["free", "left"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 15.0)
		m.end(e)
		await t.view(m, "after_" + e, c + b * Vector3(0.9, 1.9, 2.9), c + b * Vector3(0.0, 1.9, -2.0))
