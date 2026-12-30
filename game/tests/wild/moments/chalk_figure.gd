extends RefCounted
## The chalk horse: a line cut without looking is cut crooked; three cut right, each seen from the bench; he stirs in the eye, then lies
## still; the hill is green; three people, three parts of a name; one name amiss, the right one, and it comes; a load on the way sends it back
## to its rise; then it is led home as its tale wants it.
const END := "home"
const HOUR := 10.0
const FIRST := "cut"


## To a point over open ground, by keys; where something is in the way, round it.
static func _go(p: Variant, to: Vector3, stop := 1.0, fast := false) -> bool:
	for i in 6:
		if await p.walk_keys(to, stop, 40.0, fast) <= stop + 0.3:
			return true
		var me: Vector3 = p.v.player_actor.global_position
		var d := Vector3(to.x - me.x, 0.0, to.z - me.z).normalized()
		var side := Vector3(-d.z, 0.0, d.x) * (7.0 if i % 2 == 0 else -7.0) * (1.0 + float(i / 2))
		await p.walk_keys(me + side - d * 1.5, 1.0, 8.0, fast)
	return false


static func _line(t: Variant, p: Variant, m: PlaceMoment, which: int) -> void:
	await t.do(p, m, "cut")
	await p.press_card("c%d" % which)
	await p.frames(4)


static func _right_line(m: PlaceMoment) -> int:
	return int((m.tale_row().get("lines", m.doc["lines"]) as Array)[m.cut()])


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _line(t, p, m, (_right_line(m) + 1) % 3)
	t._gate("CF1", m.cut() == 0 and m.ended() == 0, "cut without looking, it is crooked, and he lays the sods back", str(m.pm.said.slice(-1)).left(120))
	if not m.in_hours():
		await t.to_hour(p, 9.0)


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	var clue: String = t.card_words(p)
	await p.close_all()
	for i in 3:
		await _line(t, p, m, _right_line(m))
	var white: bool = m.cut() == 3 and clue.contains(m.word("clue0").left(40))
	await t.do(p, m, "eye")
	var day_no: bool = m.held < 0.0
	await t.to_hour(p, 22.0)
	await t.do(p, m, "eye")
	await p.frames(90)
	var lay: bool = m.held > 0.0
	await p.walk_keys(m.eye() + Vector3(3.0, 0.0, 3.0), 0.4, 6.0)
	await p.frames(4)
	var stirred: bool = m.held < 0.0 and m.num("gone") == 0
	await t.do(p, m, "eye")
	await t.until(p, func() -> bool: return m.num("gone") > 0, 14.0)
	await p.close_all()
	await p.frames(150)                    # the hill grows again, green
	t._gate("CF2", white and day_no and lay and stirred and m.num("gone") > 0 and m.hour() > 5.5 and m.hour() < 8.0 and (m.lies("prints0") as Array).size() > 10,
		"seen from the bench, cut at the hoof; by day the eye is a hollow; he stirs; he lies still, and in the morning there are prints", "%s hour %.1f, %d prints" % [[white, day_no, lay, stirred], m.hour(), (m.lies("prints0") as Array).size()])
	for i in 3:
		await _go(p, m._ways[i] + m._to_hill(m._ways[i]) * 1.1, 1.0)
		await t.do(p, m, "ask")
		await p.close_all()
	var asked: int = m.num("heard")
	await t.to_hour(p, 12.0)
	await p.frames(10)
	var by_noon: bool = m.stands()
	await t.to_hour(p, 5.0)
	await t.until(p, func() -> bool: return m.has_host(), 5.0)
	await _go(p, m.call_at(), 1.0)
	await t.do(p, m, "call")
	await p.press_card("n%d" % ((int(m.rule("name_is")) + 1) % 4))
	await p.frames(4)
	var amiss: bool = m.num("wrong") == 1 and not m.led
	await t.do(p, m, "call")
	await p.press_card("n%d" % int(m.rule("name_is")))
	await p.frames(4)
	var came: bool = m.led
	await p.walk_keys(m.foot_of_hill(), 20.0, 4.0, m.tale_row().get("gait", "") == "run")
	t._gate("CF3", asked == 3 and not by_noon and amiss and came and m.num("named") == 1, "three people, three parts; not at noon; a name amiss, the right one, and it comes along", "%s, it is %.0f m behind" % [[asked, by_noon, amiss, came], m.flat(m.horse_at(), m.me())])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if not m.in_hours("dawn"):
		await t.to_hour(p, 5.0)
	await t.until(p, func() -> bool: return m.has_host(), 5.0)
	t._gate("CF4", not m.led and m.num("named") == 1 and m.flat(m.horse_at(), m.rise()) < 0.5, "after a load on the way it stands on its rise again, and still has its name")
	await _go(p, m.call_at(), 1.0)
	await t.do(p, m, "call")
	var with_him: bool = m.led
	if String(m.tale_row().get("gait", "walk")) != "run":        # once at a run: it turns back
		var top := 0.0
		for i in 12:                       # his breath is given back by code: chilled by a night in the grass he would be out of it
			if not m.led or m.flat(m.me(), m.foot_of_hill()) < 20.0:
				break
			if p.v.get(&"player_ctrl") != null:
				p.v.player_actor.vitals.stamina = p.v.player_actor.vitals.max_stamina
			await p.walk_keys(m.foot_of_hill(), 18.0, 4.0, true)
			top = maxf(top, m.pace())
		await p.frames(4)
		t._gate("CF5", with_him and not m.led, "whoever runs before it goes alone", "with him before: %s; he ran %.1f m/s; run over %.0f m short of the hill" % [with_him, top, m.flat(m.me(), m.foot_of_hill())])
		await _go(p, m.call_at(), 1.0)
		await t.do(p, m, "call")
	var most := 0.0
	for i in 90:
		if not m.led or m.flat(m.me(), m.foot_of_hill()) < 1.5:
			break
		if String(m.tale_row().get("gait", "")) == "halts" and m._halt > 0.0:
			await t.until(p, func() -> bool: return m._halt <= 0.0, 8.0)
		await p.walk_keys(m.foot_of_hill(), 1.2, 1.5, String(m.tale_row().get("gait", "")) == "run")
		most = maxf(most, m.flat(m.horse_at(), m.me()))
	var led: bool = m.led
	await t.until(p, func() -> bool: return m.flat(m.horse_at(), m.foot_of_hill()) < 14.0, 8.0)
	await t.do(p, m, "home")
	t._gate("CF6", led and most < m.rule("loses_m"), "led as it wants to be led, it is behind him all the way", "never more than %.0f m" % most)


static func after(_t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await p.frames(150)
	return "mo_home" in PlaceMoments.body_marks(m.kind, m.state()) and (m.lies("prints0") as Array).is_empty() and not m.has_host()
