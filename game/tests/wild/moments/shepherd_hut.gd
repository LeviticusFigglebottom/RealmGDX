extends RefCounted
## He walks behind them till they are in, holds a sheep that is a sheep, and then the one that is none.
const END := "stay"
const END_2 := "go"
const PICK_2 := {"stay": "go"}
const HOUR := 10.0


## Behind the flock, seen from the hurdle, and then at it.
static func _drive(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for i in 60:
		if m.mode != m.OUT:
			return
		var far := {}
		for r: Dictionary in m.flock:
			if not bool(r["inside"]) and (far.is_empty() or m.flat(r["pos"], m.gate()) > m.flat(far["pos"], m.gate())):
				far = r
		if far.is_empty():
			await p.frames(30)
			continue
		var away: Vector3 = ((far["pos"] as Vector3) - m.gate()) * Vector3(1.0, 0.0, 1.0)
		var behind: Vector3 = (far["pos"] as Vector3) + away.normalized() * 3.4
		if m.flat(m.me(), m.gate()) < m.flat(far["pos"], m.gate()):      # round them, not through them
			await p.walk_keys(behind + away.normalized().cross(Vector3.UP) * 6.0, 1.2, 10.0)
		await p.walk_keys(behind, 0.8, 6.0)
		await p.walk_keys(far["pos"], 2.0, 1.5)
		await p.frames(20)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await _drive(t, p, m)
	t._gate("SH1", m.mode == m.IN and m.num("folded") == 1 and m.flock.size() == int(m.rule("went_out")) + 1, "walked behind they go in, and there is one too many", "%d of %d; %s" % [m.inside(), m.flock.size(), m.pm.said.slice(-1)])
	await t.do(p, m, "count")
	await t.until(p, func() -> bool: return m.now_n >= 0 and m.now_n != m.odd(), 20.0)
	await p.key("E")
	t._gate("SH2", m.num("missed") == 1 and m.mode == m.IN and m.ended() == 0, "a sheep is a sheep", str(m.pm.said.slice(-1)))


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(10)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "count")
	var comes: bool = await t.until(p, func() -> bool: return m.now_n == m.odd(), 40.0)
	await p.key("E")
	t._gate("SH3", comes and m.pm.said.any(func(s: String) -> bool: return s.contains(m.word("odd_one"))), "one of them has something else about it", m.word("odd_one"))
	await p.press_card("stay")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.flock.size() == int(m.rule("went_out")) + 1 and m.inside() == m.flock.size()


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.flock.size() == int(m.rule("went_out")) and m.inside() == m.flock.size()
