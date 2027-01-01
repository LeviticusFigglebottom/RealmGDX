extends RefCounted
## A ball thrown past the hat lands among the cabbages; one that comes back and finds nobody under it is lost, and the row with it; five in a
## row, thrown to the hat and caught where they come down, and the hat has something to say.
const END := "over"
const END_2 := "in"
const PICK_2 := {"over": "in"}
const HOUR := 10.0
const WAY := [[0.0, 13.2]]


## Throws to the hat and runs to where it comes down, until the row is `n` long. Gives how long it was.
static func _rally(t: Variant, p: Variant, m: PlaceMoment, n: int) -> int:
	for tries in 6 * n:
		if m.num("won") != 0 or m.row >= n:
			break
		if m.mode == m.LIES:
			await t.do(p, m, "pick")
			await p.close_all()
		p.look_at(m.hat())
		await p.frames(6)
		await p.key("E")
		await t.until(p, func() -> bool: return m.mode == m.COMES or m.mode == m.LIES, 12.0)
		if m.mode == m.COMES:
			await p.walk_keys(m.ball_at, 0.5, 8.0, true)
			await t.until(p, func() -> bool: return m.mode != m.COMES, 8.0)
	return m.row


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "pick")
	p.look_at(m.me() + (m.me() - m.hat()))
	await p.frames(6)
	await p.key("E")
	await t.until(p, func() -> bool: return m.mode == m.LIES, 8.0)
	t._gate("LC1", m.num("threw") == 1 and m.row == 0 and m.has_thing("ball"), "thrown past the hat it lands in the garden, and the garden answers", str(m.pm.said.slice(-1)))
	await _rally(t, p, m, 1)
	var one: int = m.row
	p.look_at(m.hat())
	await p.frames(6)
	await p.key("E")
	await t.until(p, func() -> bool: return m.mode == m.COMES, 10.0)
	await p.walk_keys(m.me() + (m.me() - m.ball_at).normalized() * 3.0, 0.5, 2.0)
	await t.until(p, func() -> bool: return m.mode == m.LIES, 8.0)
	t._gate("LC2", one == 1 and m.row == 0 and m.num("won") == 0, "nobody under it: it is lost, and the row with it", str(m.pm.said.slice(-1)))
	await p.walk_keys(m.at(0.0, 9.6), 0.8, 12.0)
	await p.walk_keys(m.at(0.0, 5.6), 0.8, 10.0)
	await p.frames(20)
	t._gate("LC3", m._ducked, "inside the gate there is only a hat on the ground", str(m.pm.said.slice(-1)))
	await p.walk_keys(m.at(0.0, 9.6), 0.8, 10.0)


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _rally(t, p, m, 9)
	t._gate("LC4", m.num("won") == 1 and m.ended() == 0, "five in a row, and the hat stops", "%d thrown in all" % m.num("threw"))
	await p.press_card("leave")
	await p.close_all()


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "talk")
	await p.press_card("over")


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return String(m.end_row().get("id", "")) == END_2 and m.spots().is_empty() and m.num("end_day", -1) >= 0


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("chalk") and m.has_thing("ball") and not m.has_thing("hat")
