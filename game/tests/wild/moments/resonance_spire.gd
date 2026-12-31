extends RefCounted
## The sand. Four marks draw rings and flowers; each of the two right ones draws its half of a picture, whoever stands on it. With the stone on
## the one and himself on the other the whole of it lies there.
const END := "one"
const HOUR := 10.0


## Round the outside to a mark, and stands there until the sand has run.
static func _stand(t: Variant, p: Variant, m: PlaceMoment, k: int) -> void:
	await p.walk_keys(m.mark(k), 0.3, 25.0)
	await t.until(p, func() -> bool: return m._on == k and m._on_s > m.rule("hum_s"), 6.0)
	await t.until(p, func() -> bool: return m._moves <= 0.0, 6.0)


static func _pretty(m: PlaceMoment) -> Array[int]:
	var out: Array[int] = []
	for k in m.MARKS:
		if not k in m.pair():
			out.append(k)
	return out


## How far the grains of one half lie from the strokes they ought to lie on, the mean, in metres.
static func _off(m: PlaceMoment, h: int) -> float:
	var per: int = m.GRAINS / 2
	var pts: PackedVector2Array = m._along(m.strokes(h), per)
	var out := 0.0
	for i in per:
		out += (m._where[h * per + i] as Vector2).distance_to(pts[i] * 2.5)
	return out / float(per)


static func _roll_to(t: Variant, p: Variant, m: PlaceMoment, k: int) -> void:
	for tries in 4:
		if m.stone_on() == k and not m.rolling:
			return
		if not m.rolling:
			await t.do(p, m, "roll")
		await p.walk_keys(m.mark(k), 0.4, 25.0)
		await t.do(p, m, "lay", 6.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var first: Vector3 = m.spots()[0]["at"]
	t._gate("RS0", m.flat(first, m.spot()) >= 3.5, "the place's own card can be opened: the first thing to do lies aside from its spot", "%.1f m" % m.flat(first, m.spot()))
	await t.do(p, m, "look")
	await p.close_all()
	var bad := _pretty(m)
	await _stand(t, p, m, bad[1])
	await _stand(t, p, m, bad[2])
	t._gate("RS1", m.right_now() == 0 and _off(m, 0) > 0.3 and _off(m, 1) > 0.3 and m.num("whole") == 0 and m.pm.said.has(m.word("more")), "the pretty marks draw nothing, and after the second he is told more", str(m.pm.said.slice(-1)))
	await _stand(t, p, m, m.pair()[0])
	t._gate("RS2", m.right_now() == 1 and _off(m, 0) < 0.1 and _off(m, 1) > 0.3 and m.pm.said.has(m.word("half")), "a right mark draws its own half and not the other", "%.2f and %.2f m off" % [_off(m, 0), _off(m, 1)])


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _roll_to(t, p, m, m.pair()[0])
	await _stand(t, p, m, _pretty(m)[1])
	t._gate("RS3", m.stone_on() == m.pair()[0] and m.right_now() == 1 and _off(m, 0) < 0.1 and m.num("whole") == 0, "the stone does it in his place, and one of the two is not enough")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	t._gate("RS4", m.stone_on() == m.pair()[0], "after a load the stone lies where he left it")
	await _stand(t, p, m, m.pair()[1])
	t._gate("RS5", m.right_now() == 2 and _off(m, 0) < 0.1 and _off(m, 1) < 0.1, "the stone on the one, he on the other: the whole picture", "%.2f and %.2f m off" % [_off(m, 0), _off(m, 1)])
	await t.until(p, func() -> bool: return m.num("whole") == 1, 8.0)
	await p.close_all()
	await p.frames(4)
	await t.do(p, m, "answer")
	await p.press_card("one")


static func after(_t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await p.frames(10)
	return m.lies("grains").size() == m.GRAINS and _off(m, 0) < 0.15 and _off(m, 1) < 0.15


## What it looks like while it goes on (tools/moment_shots.gd, play=1).
static func pictures(t: Variant, p: Variant, m: PlaceMoment, name: String) -> void:
	m.put("met", 1)
	await _stand(t, p, m, _pretty(m)[1])
	p.look_at(m.mid_)
	await t.snap(m, name + "_flower")
	await _stand(t, p, m, m.pair()[0])
	p.look_at(m.mid_)
	await t.snap(m, name + "_half")
	m.put("stone", int(m.pair()[0]) + 1)
	m._stone_at = m.mark(m.pair()[0])
	m._lay_stone()
	await _stand(t, p, m, m.pair()[1])
	p.look_at(m.mid_)
	await t.snap(m, name + "_whole")
	var s: Vector3 = m._slate_at()
	var d: Vector3 = (m.mid_ - s).normalized()
	await t.snap(m, name + "_slate", s - d * 1.7 + Vector3(0.0, 1.75, 0.0), s + d * 1.5 + Vector3(0.0, 0.3, 0.0))


## Where what stays is to be seen (tools/moment_shots.gd, ends=).
static func lasting(m: PlaceMoment) -> Vector3:
	return m.mid_
