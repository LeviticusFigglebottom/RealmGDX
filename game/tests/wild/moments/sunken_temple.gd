extends RefCounted
## The current: from two steps or more a lamp goes round and out, and he is told how one looks; from the steps that the walkthrough reckons by the
## flow alone each of the three niches gets its light, and something comes back.
const END := "three"
const END_2 := "back"
const PICK_2 := {"three": "back"}
const FIRST := "look"
const HOUR := 21.0


## Where a lamp goes from each step: the niche, -1 none.
static func _map(m: PlaceMoment, f: PackedFloat32Array) -> Array[int]:
	var out: Array[int] = []
	for i in m.STEPS.size():
		out.append(int(m.sail(i, f, m.rule("burns_s"))[0]))
	return out


## To a place at the rim, round the basin and not through it.
static func _go(p: Variant, m: PlaceMoment, deg: float) -> void:
	for n in 14:
		var w := PoiBody.turn(Vector2(m.me().x - m.mid_.x, m.me().z - m.mid_.z), -m.yaw)
		var left := wrapf(deg - rad_to_deg(atan2(w.x, w.y)), -180.0, 180.0)
		if absf(left) < 12.0:
			break
		await p.walk_keys(m.here(m.rim(deg - left + clampf(left, -28.0, 28.0), m.WIDE + 1.5)), 0.4, 8.0)


static func _send(t: Variant, p: Variant, m: PlaceMoment, i: int) -> void:
	await _go(p, m, m.STEPS[i])
	await t.do(p, m, "step%d" % i)
	await t.until(p, func() -> bool: return m.mode != m.SAILS, 30.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "look")
	await p.close_all()
	var all := _map(m, m._flow)
	var near_by := true
	for i in 3:
		near_by = near_by and all.has(i)
	t._gate("ST1", near_by and all.count(-1) >= 2, "each niche is reached from some step, and two steps or more lead nowhere", str(all))
	var still: PackedFloat32Array = m.flow_of([[0.0, 0.0, 0.0, 1.5]], [0.0, 0.0], 1.0)
	t._gate("ST1p", _map(m, still).count(-1) == 6, "planted: on water that stands still the reckoning says that no lamp gets anywhere")
	for n in 2:
		await _send(t, p, m, all.find(-1, 0 if n == 0 else all.find(-1) + 1))
	t._gate("ST2", m.num("off") == 2 and m.num("lit") == 0 and m.pm.said[-1] == m.word("more"), "from there it goes round and out, and the second time he is told how one looks", str(m.pm.said.slice(-2)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var i := _map(m, m._flow).find(1)
	await _send(t, p, m, i)
	t._gate("ST3", m.num("lit") == 2, "from the step that it reckons the lamp comes to the middle niche, and stays", "step %d; %s" % [i, str(m.pm.said.slice(-1))])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var all := _map(m, m._flow)
	await _send(t, p, m, all.find(0))
	await _send(t, p, m, all.find(2))
	await t.until(p, func() -> bool: return m.mode == m.QUIET, 12.0)
	t._gate("ST4", m.num("won") == 1 and m.num("lit") == 7 and m.pm.said[-1] == m.word("there"), "with the third something comes back over the water")
	await _go(p, m, 0.0)
	await t.do(p, m, "take")
	await p.press_card("three")


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.to_hour(p, 21.0)
	await p.frames(90)
	return m.has_thing("light0") and m.has_thing("light2") and m.spots().is_empty() and not m.folks.has_person("asks") and is_equal_approx(m._flow[2], -float((m.tale_row().get("whirls", m.doc["whirls"]) as Array)[0][2]))


## For the picture tool.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var from: Vector3 = m.here(Vector2(3.2, 9.4)) + Vector3(0.0, 3.6, 0.0)
	var to: Vector3 = m.mid_ + Vector3(0.0, 0.3, 0.0)
	await t.to_hour(p, 15.0)
	await t.view(m, "day", from, to)
	await t.to_hour(p, 21.0)
	await p.frames(60)
	await t.view(m, "night", from, to)
	var n: Vector3 = m.wet(m.rim(-130.0, 4.9))
	await t.view(m, "niche", n.lerp(m.mid_, 0.55) + Vector3(0.0, 1.3, 0.0), n + Vector3(0.0, 0.6, 0.0))
	m.put("met", 1)
	var s := _map(m, m._flow).find(1)
	await _go(p, m, m.STEPS[s])
	await t.do(p, m, "step%d" % s)
	await p.frames(240)
	await t.view(m, "sails", m.here(m.rim(m.STEPS[s], 6.4)) + Vector3(0.0, 1.9, 0.0), m.wet(m.at_))
	m.put("lit", 7)
	m.put("won", 1)
	m.again()
	await p.frames(60)
	await t.view(m, "back", m.here(Vector2(0.6, 7.2)) + Vector3(0.0, 1.9, 0.0), m.wet(Vector2(0.0, 1.0)))
	for e: String in ["three", "back"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, 21.0)
		m.end(e)
		await p.frames(300)
		await t.view(m, "after_" + e, from, to)
