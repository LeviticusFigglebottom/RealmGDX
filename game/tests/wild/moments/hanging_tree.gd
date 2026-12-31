extends RefCounted
## The rope that hangs nearest to the shadow is the wrong one, and then the shadows lie otherwise. The
## rope that turns round when the shadow turns round is his.
const END := "one"
const HOUR := 22.0


## What one sees: he looks at the shadow and at the ropes for a while, and which of them goes with it. -1: none so far.
static func _keeps_time(p: Variant, m: PlaceMoment, secs := 9.0) -> int:
	var sums: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var shadow := m.get_thing("shade%d" % m.his)
	if shadow == null:
		return -1
	for i in int(secs * 20.0):
		var a := angle_difference(m.yaw, atan2(shadow.global_transform.basis.z.x, shadow.global_transform.basis.z.z)) / deg_to_rad(m.rule("shade_deg"))
		for k in m.N:
			var down: Vector3 = -m.get_thing("rope%d" % k).global_transform.basis.y
			var b: float = asin(clampf(down.normalized().dot(m.across), -1.0, 1.0)) / deg_to_rad(m.rule("rope_deg"))
			sums[k] += absf(absf(a) - absf(b))
		await p.frames(3)
	var best := 0
	for k in m.N:
		if sums[k] < sums[best]:
			best = k
	return best


static func _nearest(m: PlaceMoment) -> int:
	var best := 0
	for k in m.N:
		if m.flat(m.under(k), m.shade(m.his)) < m.flat(m.under(best), m.shade(m.his)):
			best = k
	return best


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.close_all()
	var shadows := 0
	for i in m.N:
		shadows += 1 if m.has_thing("shade%d" % i) else 0
	t._gate("HT1", shadows == 6 and m.num("here") == 1 and m.folks._people.is_empty(), "six shadows, and nobody", "%d" % shadows)
	for n in 2:
		var near_: int = _nearest(m)
		var was: Array = m.place.duplicate()
		var whose: int = m.his
		await t.do(p, m, "rope%d" % near_)
		t._gate("HT2", near_ != whose and m.num("cut") == 0 and m.num("missed") == n + 1 and m.still > 0.0, "the nearest is not his, and is refused", str(m.pm.said.slice(-1)))
		await t.until(p, func() -> bool: return m.still <= 0.0, 6.0)
		await p.frames(5)
		t._gate("HT3", m.place != was or m.his != whose, "and then they lie otherwise", "%s, his is %d; %s, his is %d" % [was, whose, m.place, m.his])
	await t.do(p, m, "speak")


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(10)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if m.num("cut") == 0:
		var i: int = await _keeps_time(p, m)
		t._gate("HT4", i == m.his, "the one that turns round when the shadow turns round is his", "%d, and it is %d" % [i, m.his])
		await t.do(p, m, "rope%d" % i)
	if not "one" in p.card_ids():
		await t.do(p, m, "last")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	var ropes := 0
	for i in m.N:
		ropes += 1 if m.has_thing("rope%d" % i) else 0
	return ropes == 5 and m.has_thing("grass") and not m.has_thing("shade0")


## For the picture tool: from where he stands, near by, and what stays after each end.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.close_all()
	var up := Vector3(0.0, 1.7, 0.0)
	await t.view(m, "stands", m.mid_ + m.out_ * 7.5 + m.across * 1.0 + up, m.mid_ + m.out_ * 1.2 + Vector3(0.0, 1.5, 0.0))
	await t.view(m, "shadow", m.his_shade() + m.out_ * 2.4 + up, m.his_shade())
	await t.view(m, "rope", m.under(2) + m.out_ * 1.7 + up, m.under(2) + Vector3(0.0, 2.4, 0.0))
	for e: String in ["one", "other"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 11.0 if e == "one" else HOUR)
		m.end(e)
		await t.view(m, "after_" + e, m.under(3) + m.out_ * 5.4 - m.across * 1.4 + up, m.under(3) + m.out_ * 1.2 + Vector3(0.0, 1.0, 0.0))
