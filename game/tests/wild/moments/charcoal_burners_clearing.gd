extends RefCounted
## By day there is nothing to sit up for; whoever only sits lets her burn through; whoever goes by the smoke sits till morning.
const END := "other"
const HOUR := 22.0
const FIRST := "sit"


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 12.0)
	await t.do(p, m, "sit")
	t._gate("CB1", m.mode == m.IDLE, "by day the burners do it themselves", str(m.pm.said.slice(-1)))
	await t.to_hour(p, HOUR)
	await t.do(p, m, "sit")
	var on: bool = m.mode == m.WATCH
	var smokes: bool = await t.until(p, func() -> bool: return m.trouble != "", 12.0)
	var has: float = m.left_s
	await t.do(p, m, "pole")
	await t.do(p, m, "hole")
	t._gate("CB2", on and smokes and m.trouble == "yellow" and m.count == 0 and m.left_s < has * 0.55, "the pole is the wrong thing for yellow smoke", "%.0f s of %.0f left; %s" % [m.left_s, has, m.pm.said.slice(-1)])
	var over: bool = await t.until(p, func() -> bool: return m.mode == m.IDLE, 40.0)
	t._gate("CB3", over and m.num("burnt") == 1 and m.num("sat") == 0, "and she burns through", str(m.pm.said.slice(-1)))


static func _sits(t: Variant, p: Variant, m: PlaceMoment) -> int:
	var least := 99.0
	await t.do(p, m, "sit")
	for i in 40:
		if not await t.until(p, func() -> bool: return m.trouble != "" or m.mode != m.WATCH, 12.0) or m.mode != m.WATCH:
			break
		var n: int = m.count
		await t.do(p, m, "turf" if m.trouble == "yellow" else "pole", 10.0)
		await t.do(p, m, "hole", 10.0)
		if m.count > n:
			least = minf(least, m.left_s)
	print("    the least time left: %.0f s" % least)
	return int(least)


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 4:
		await t.to_hour(p, HOUR)
		await _sits(t, p, m)
		if m.mode == m.DAWN:
			break
		print("    burnt through again: %s" % str(m.pm.said.slice(-2)))
	t._gate("CB4", m.num("sat") == 1 and m.ended() == 0, "he has sat till morning by the smoke alone", "it is %.1f o'clock; %d nights went wrong" % [m.hour(), m.num("burnt")])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "dawn")
	await p.press_card("other")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing(["bed", "post", "stool"][m.tale % 3])
