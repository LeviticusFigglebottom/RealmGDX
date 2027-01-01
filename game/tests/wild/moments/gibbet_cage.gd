extends RefCounted
## He is asked, turned and made fast: wrong and he swings back; right and his share lies where he said.
const END := "paid"
const HOUR := 22.0


static func _turn(t: Variant, p: Variant, m: PlaceMoment, to: int) -> void:
	await t.to_spot(p, m, "turn")
	for i in 8:
		if m.dir() == posmod(to, 8):
			return
		await p.key("E")
		await p.frames(20)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "hear")
	var told: bool = m.num("told") == 1
	var first: int = m.dir()
	var off := 1 if posmod(m.home() + 1, 8) != first else 2
	await _turn(t, p, m, m.home() + off)
	var turned: bool = m.dir() == posmod(m.home() + off, 8)
	await p.frames(120)
	var n: Node3D = m.get_thing("cage")
	var looks: Vector3 = n.global_transform.basis.z
	t._gate("GC1", told and turned and Vector3(looks.x, 0.0, looks.z).normalized().dot(m.way(m.dir())) > 0.98, "he is turned, and is seen to be: the cage hangs the way it was turned")
	await t.do(p, m, "pin")
	await p.frames(6)
	t._gate("GC2", turned and m.num("set") == 0 and m.dir() == first and first != m.home(), "made fast the wrong way he swings back", str(m.pm.said.slice(-2)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _turn(t, p, m, m.home())
	await t.do(p, m, "pin")
	await p.frames(6)
	t._gate("GC3", m.num("set") == 1 and m.ended() == 0, "made fast the right way he says where his share lies", str(m.pm.said.slice(-1)))


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "dig")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("hole") and m.dir() == m.home()
