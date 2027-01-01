extends RefCounted
## The rill of fire: which stones have to be rolled is worked out from where the beds lead, and he rolls them before it is there. Left alone it goes wrong.
const END := "home"
const END_2 := "pond"
const FIRST := "talk"
const HOUR := 16.0


static func _begin(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if m.num("met") == 0:
		await t.do(p, m, "talk")
		await p.close_all()


static func _roll(t: Variant, p: Variant, m: PlaceMoment, ns: Array) -> void:
	for n: int in ns:
		await t.do(p, m, "roll%d" % n, 8.0)
		await p.frames(4)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var lie: Array = m.stones()
	var home: Array = m.plan(lie, m.leaf_of("home"))
	var pond: Array = m.plan(lie, m.leaf_of("pond"))
	t._gate("LA1", home.size() >= 2 and pond.size() >= 2 and not m.what(m.flows(lie)[-1]) in ["home", "pond"], "both good ends can be had, by two stones or more, and neither by doing nothing", "%s %s, left alone: %s" % [home, pond, m.what(m.flows(lie)[-1])])
	t._gate("LA1p", m.plan(lie, 15).is_empty(), "planted: an end that no bed leads to cannot be had")
	var mute: Array[String] = []
	for n in range(1, 6):
		for arm in 2:
			if m.toward(n, arm).length() < 8 or m.toward(n, arm).contains("{"):
				mute.append("%d/%d" % [n, arm])
	t._gate("LA2", mute.is_empty(), "every arm of every fork can be told by its words", str(mute))
	await _begin(t, p, m)
	for n in 2:
		await t.until(p, func() -> bool: return m.num("fails") == n + 1, 60.0)
		t._gate("LA3", m.num("fails") == n + 1 and m.ended() == 0 and m.mode == m.COLD, "left alone it ends where it is a pity, and cools there", str(m.pm.said.slice(-2)).left(150))
		await p.frames(20)
	t._gate("LA4", m.pm.said.any(func(s: String) -> bool: return s.contains(m.word("hint").get_slice("{n}", 0).left(30))), "after the second time he is told where to begin")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _begin(t, p, m)
	await _roll(t, p, m, m.plan(m.stones(), m.leaf_of("home")).slice(0, 1))


static func _lead(t: Variant, p: Variant, m: PlaceMoment, to: String) -> void:
	await _begin(t, p, m)
	for tries in 3:
		await _roll(t, p, m, m.plan(m.stones(), m.leaf_of(to)))
		t._gate("LA5", m.what(m.flows(m.stones())[-1]) == to, "the stones lie as they should", "%s, tried %d" % [m.stones(), tries])
		await t.until(p, func() -> bool: return m.ended() != 0 or m.mode == m.COLD, 70.0)
		if m.ended() != 0:
			return


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _lead(t, p, m, "home")


static func right_2(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _lead(t, p, m, "pond")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.num("way") > 0 and m.spots().is_empty() and m.lies("cold").filter(func(x: Transform3D) -> bool: return x.basis.get_scale().x > 0.5).size() > 30


## For the picture tool.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var b := Basis(Vector3.UP, m.yaw)
	var c: Vector3 = m.mid_
	await t.view(m, "whole", c + b * Vector3(1.5, 7.0, 9.0), c + b * Vector3(0.0, 0.0, 0.2))
	await t.view(m, "eye", c + b * Vector3(-1.5, 1.8, -6.6), c + b * Vector3(0.3, 0.2, 0.0))
	await _begin(t, p, m)
	await _roll(t, p, m, m.plan(m.stones(), m.leaf_of("home")))
	await t.until(p, func() -> bool: return m._head > 6.6, 60.0)
	await t.view(m, "runs", c + b * Vector3(-2.4, 2.3, 3.6), c + b * Vector3(0.6, 0.0, -0.7))
	await t.view(m, "head", m._run[m._shown - 1] + b * Vector3(0.8, 0.9, 1.3), m._run[m._shown - 1])
	for e: String in ["home", "pond"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 18.5)
		m.end(e)
		var at_: Vector3 = m._end_at(m.leaf_of(e))
		await t.view(m, "after_" + e, at_ + b * Vector3(1.6, 2.0, 3.6), at_ + b * Vector3(-0.3, 0.6, -0.8))
