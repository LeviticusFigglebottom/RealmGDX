extends RefCounted
## The brake is pulled half way between two sails, and nobody looks up; pulled just before a sail is at the top she says joy.
const END := "joy"
const END_2 := "mourning"
const HOUR := 10.0


## Pulls so that she comes to stand `deg` past the last upright: the brake bites late, so he pulls before.
static func _stop_at(t: Variant, p: Variant, m: PlaceMoment, deg: float) -> bool:
	if not await t.to_spot(p, m, "pull"):
		return false
	await t.until(p, func() -> bool: return m.speed >= m.rule("sail_rps") * 0.99, 6.0)
	var slides: float = m.rule("sail_rps") * m.rule("sail_rps") / (2.0 * m.rule("bite"))
	var goal := fposmod(deg_to_rad(deg) - slides, PI * 0.5)
	await t.until(p, func() -> bool: return fposmod(m.stands() - goal, PI * 0.5) < 0.12, 20.0)
	await p.key("E")
	return await t.until(p, func() -> bool: return m.mode != m.BITES, 8.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "miller")
	await p.press_card("leave")
	var stood: bool = await _stop_at(t, p, m, 42.0)
	t._gate("WM1", stood and m.num("told") == 1 and m.num("stops") == 1 and m.ended() == 0, "half way between two sails is rest, and nobody looks up", "%.0f degrees; %s" % [rad_to_deg(m.stands()), m.pm.said.slice(-1)])
	var goes: bool = await t.until(p, func() -> bool: return m.mode == m.TURNS and m.speed > 0.2, 12.0)
	var on_time := [m.says(deg_to_rad(80.0)), m.says(deg_to_rad(10.0)), m.says(deg_to_rad(1.0)), m.says(deg_to_rad(45.0))]
	t._gate("WM2", goes and str(on_time) == str(["joy", "mourning", "upright", "rest"]), "she goes on, and each place says its own thing", str(on_time))


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(30)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 4:
		await _stop_at(t, p, m, 77.0)
		if m.ended() != 0:
			break
		await t.until(p, func() -> bool: return m.mode == m.TURNS, 12.0)


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("wreath")


## Just past the top, and the valley takes off its hat.
static func right_2(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 4:
		await _stop_at(t, p, m, 102.0)
		if m.ended() != 0:
			break
		await t.until(p, func() -> bool: return m.mode == m.TURNS, 12.0)
