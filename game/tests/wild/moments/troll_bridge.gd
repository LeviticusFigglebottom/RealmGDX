extends RefCounted
## A word is no answer. The shadow laid beside the stone is none; laid across it, it is. A foot that stirs breaks a silence. Five steps are
## not seven. What is asked for is the tale's.
const END := "one"
const HOUR := 10.0


## His place between the light and the stone: by the sun, when it shines within these days, or by the lantern.
static func _sun(t: Variant, p: Variant, m: PlaceMoment, days := 2) -> void:
	for d in days:
		for h: float in [9.5, 12.0, 14.5]:
			await t.to_hour(p, h)
			await p.frames(40)
			if m.shines():
				await p.walk_keys(_behind(m), 0.3, 14.0)
				if m.shadow_on(m.me()):
					return
	print("    no sun, or no room for it (%s): by the lantern" % m.sky()["state"])
	await _by_lantern(t, p, m)


static func _by_lantern(t: Variant, p: Variant, m: PlaceMoment) -> void:
	if not m._lit:
		await t.to_hour(p, 22.0)
		await t.until(p, func() -> bool: return not m.shines(), 3.0)      # (the sky is asked twice a second)
		for tries in 3:                   # (a key pressed in a frame five seconds long was lost: he presses again)
			if m._lit:
				break
			await t.do(p, m, "light")
	await p.walk_keys(m.stone().lerp(m.lantern(), 0.5), 0.3, 12.0)


static func _behind(m: PlaceMoment) -> Vector3:
	return m.stone() + m.sun_at(m.hour()) * clampf(m.long_m(m.hour()) * 0.8, 0.85, 2.2)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "ask")
	await t.do(p, m, "say")
	t._gate("TB1", m.num("heard") == 1 and m.num("wrong") == 1 and m.num("laid") == 0, "a word is no answer", str(m.pm.said.slice(-1)))
	match m.answer():
		"shadow":
			await _by_lantern(t, p, m)
			await t.until(p, func() -> bool: return m.held > 0.5, 5.0)
			t._gate("TB4", m.held > 0.5 and m.by_lantern(), "by night the lantern gives him one", str(m.pm.said.slice(-1)))
			var sun: Vector3 = (m.lantern() - m.stone()).normalized()
			await p.walk_keys(m.me() + sun * 1.6, 0.4, 5.0)      # (away from it, and round it: the stone is in his way)
			for by: Vector3 in [sun * 0.4, sun * -1.5]:
				var aside: Vector3 = sun.cross(Vector3.UP) * (1.7 if sun.cross(Vector3.UP).dot(m.stand() - m.stone()) > 0.0 else -1.7)
				await p.walk_keys(m.stone() + aside + by, 0.4, 6.0)
			await p.walk_keys(m.stone() - sun * 1.5, 0.5, 6.0)
			await p.frames(200)
			t._gate("TB2", m.num("laid") == 0 and m.held == 0.0, "on the sunny side of him the stone has no shadow on it")
		"silence":
			await p.walk_keys(m.stand(), 0.4, 10.0)
			await t.until(p, func() -> bool: return m.held > 8.0, 14.0)
			var tried: int = m._tried
			await p.walk_keys(m.stand() + (m.stand() - m.stone()).normalized() * 0.9, 0.2, 3.0)
			t._gate("TB2", tried >= 1 and m.held < 1.0 and m.num("laid") == 0, "the voice wants to be spoken to; whoever stirs has broken it", "tried %d times; %s" % [tried, m.pm.said.slice(-1)])
		"steps":
			await _walk(t, p, m, 5)
			t._gate("TB2", m.num("laid") == 0 and m.steps == -1 and not m.has_thing("prints"), "five are not seven", str(m.pm.said.slice(-1)))


## From the stone so many steps up the road, and stop.
static func _walk(t: Variant, p: Variant, m: PlaceMoment, n: int) -> void:
	await p.walk_keys(m.stand(), 0.4, 10.0)
	await p.frames(30)
	var to: Vector3 = m.over(0.0, 0.0, m.local(m.stand()).y + 20.0)
	for i in 400:
		if m._went >= (float(n) + 0.35) * m.rule("pace_m") or m.num("laid") != 0:
			break
		await p.walk_keys(to, m.flat(m.me(), to) - 0.12, 2.0)
	await t.until(p, func() -> bool: return m.steps < 0 or m.num("laid") != 0, 5.0)


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 4:
		match m.answer():
			"shadow":
				await _sun(t, p, m)
			"silence":
				await p.walk_keys(m.stand(), 0.4, 10.0)
			"steps":
				await _walk(t, p, m, 7)
		await t.until(p, func() -> bool: return m.num("laid") != 0, 40.0)
		if m.num("laid") != 0:
			break
	t._gate("TB3", m.num("laid") == 1 and m.ended() == 0, "the thing itself lies on the stone", "%s at %.1f, %.1f m off" % [m.answer(), m.hour(), m.flat(m.me(), m.stone())])
	await p.press_card("leave")
	await p.close_all()


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "last")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing({"shadow": "outline", "silence": "straw", "steps": "big"}[m.answer()])
