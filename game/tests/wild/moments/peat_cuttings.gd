extends RefCounted
## What the bog kept: eight pushes along the edge and the iron is taken from him till tomorrow; then by what each push says, to the knock.
const END := "back"
const HOUR := 9.0


static func _push(p: Variant, m: PlaceMoment, n: int) -> int:
	var was: int = m.pushes()
	await p.walk_keys(m._cell_at(n), 0.25, 8.0)
	var on: int = m.cell_of(m.me())
	await p.key("E")
	await p.frames(6)
	return on if m.pushes() > was else -1


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "iron")
	var far: Array = range(m.N * m.N).filter(func(n: int) -> bool: return m.apart(n, m.kept()) >= 2)
	far = far.slice(0, 9)
	var went := 0
	for n: int in far:
		if await _push(p, m, n) >= 0:
			went += 1
	t._gate("PC1", went == 8 and m.pushes() == 8 and m.num("found") == 0, "eight pushes that find nothing, and the ninth is not given him", "%d; %s" % [went, m.pm.said.slice(-1)])


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 8.0)                                    # the next morning
	var may: Array = range(m.N * m.N)
	for i in 8:
		var n: int = may[may.size() / 2]
		for c: int in may:                                     # the push that leaves the fewest whatever it says
			if _worst(m, c, may) < _worst(m, n, may):
				n = c
		var on := await _push(p, m, n)
		if m.num("found") == 1 or on < 0:
			break
		var d: int = mini(m.apart(on, m.kept()), 4)            # (what the line says, no more)
		may = may.filter(func(c: int) -> bool: return mini(m.apart(on, c), 4) == d)
	t._gate("PC2", m.num("found") == 1 and m.pushes() <= 8, "by what the pushes say it is found within the day's eight", "%d pushes" % m.pushes())


static func _worst(m: PlaceMoment, c: int, may: Array) -> int:
	var by := [0, 0, 0, 0, 0]
	for q: int in may:
		by[mini(m.apart(c, q), 4)] += 1
	return by.max()


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "dig")
	await p.frames(10)
	await p.press_card("touch")
	await p.frames(10)
	var ids: PackedStringArray = p.card_ids()
	t._gate("PC3", m.has_thing("find") and m.num("out") == 1 and m.ended() == 0 and "back" in ids and "carry" in ids, "it is out, he may touch it, and has still to choose", str(ids))
	await p.press_card("back")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("closed") and not m.has_thing("find")
