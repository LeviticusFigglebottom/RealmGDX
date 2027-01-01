extends RefCounted
## The oars. By day the drum brings nothing; beaten too quickly the oars foul. At nine even beats she goes; whoever looks straight ahead runs into
## the hunters' tent and stands in the snow. Broken off by a load it begins again. Steered past the tent she comes to the open water.
const END := "went"
const END_2 := "home"
const PICK_2 := {"went": "home"}
const HOUR := 14.0
const FIRST := "oar"
const WAY := [[0.0, 8.6], [0.0, 4.5], [0.0, 1.0], [0.0, -1.5]]      # up the drift to the gap in her rail


static func _aboard(p: Variant, m: PlaceMoment) -> void:
	if p.v.player_actor.global_position.y - m.floor_y > 0.6 and m.flat(m.me(), m._ways()) < 6.0:
		return
	for q: Array in WAY:
		await p.walk_keys(m.at(float(q[0]), float(q[1])), 0.4, 25.0)


## So many beats, `gap` seconds from one to the next.
static func _beats(t: Variant, p: Variant, m: PlaceMoment, n: int, gap: float) -> void:
	for i in n:
		if m._last >= 0.0:
			await t.until(p, func() -> bool: return m.time - m._last >= gap, gap + 4.0)
		await p.key("E")
		await p.frames(2)


static func _begin(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await _aboard(p, m)
	if m._seat == null:
		await t.to_spot(p, m, "beat")
	await _beats(t, p, m, 9, 2.2)
	return m._out >= 0.0


## The one word on the way, where the tale has one.
static func _answers(p: Variant) -> void:
	if "mid_a" in p.card_ids():
		await p.press_card("mid_a")


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "oar")
	await t.do(p, m, "drum")
	await t.do(p, m, "beat")
	var day: bool = m.pm.said.has(m.word("by_day")) and m._seat == null
	await t.to_hour(p, 21.0)
	await _aboard(p, m)
	await t.to_spot(p, m, "beat")
	await _beats(t, p, m, 2, 2.2)
	await p.frames(12)
	await p.key("E")
	t._gate("FS1", day and m._seat != null and m._beats == 0 and m.pm.said.has(m.word("foul")), "by day it is only a drum; beaten too quickly the oars foul", "%d beats, %s" % [m._beats, str(m.pm.said.slice(-1))])
	await t.until(p, func() -> bool: return m.time - m._last > 1.5, 5.0)
	m._last = -1.0
	var gone := await _begin(t, p, m)
	var men: Array = m.lies("men")
	var was: Transform3D = men[0] if not men.is_empty() else Transform3D.IDENTITY
	await p.frames(40)
	var strokes: bool = not men.is_empty() and not (m.lies("men")[0] as Transform3D).basis.is_equal_approx(was.basis)
	t._gate("FS2", gone and men.size() == 30 and strokes and m.has_thing("ship") and m.num("up") == 1, "nine even beats, and thirty men pull and she goes", "%d men, course %.0f m" % [men.size(), m._way_m])
	var tent: Vector3 = m._tent_at()
	var from: Vector3 = m._at
	var stood := true
	for i in 400:                                             # straight ahead, whatever stands there
		if m._seat == null or m._there:
			break
		if m.rule("mid_b_wakes") > 0.0 and "mid_b" in p.card_ids():      # the one thing one must not say to them
			await p.press_card("mid_b")
			break
		await _answers(p)
		p.look_at(m.goal())
		await p.frames(12)
		if m._seat != null:
			stood = stood and m.flat(m.me(), m.helm()) < 0.7 and absf(m.me().y - m.helm().y) < 0.4
	var hit: bool = m.pm.said.has(m.word("tent")) or m.pm.said.has(m.word("mid_b_a")) and m.rule("mid_b_wakes") > 0.0
	if tent == Vector3.INF:
		print("    her way is short here (%.0f m): no tent stands in it" % m._way_m)
	t._gate("FS3", stood and (hit and m.num("up") == 0 or tent == Vector3.INF or m._row or m._there), "she bears him; straight ahead stands a tent, and he stands in the snow", "%.0f m from her bed" % m.flat(m.me(), from))
	if m._there:                                              # (she had steered herself, or the way was too short for a tent: he lets her stop)
		await p.close_all()
		m._ashore()
	var p0: Vector3 = m.me()
	await p.frames(60)
	t._gate("FS4", m._seat == null and m.me().y - PlaceMoments.ground(m.lv, m.me()) < 2.2 and m.me().y - PlaceMoments.ground(m.lv, m.me()) > -0.3 and m.flat(p0, m.me()) < 1.0, "he stands on the ground", "%.2f over it" % (m.me().y - PlaceMoments.ground(m.lv, m.me())))
	for k: String in (m.doc["words"] as Dictionary):          # (what a tale changes it changes to something)
		if not k.begins_with("mid_") and m.word(k) == "" or k.begins_with("mid_") and m.word("mid_text") != "" and m.word(k) == "":
			t._gate("FS0", false, "no word " + k)


## Four beats: her men have stirred when he saves.
static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await p.walk_keys(m.bank(), 0.6, 60.0)
	await _aboard(p, m)
	await t.to_spot(p, m, "beat")
	await _beats(t, p, m, 4, 2.2)
	t._gate("FS5", m._beats == 4 and m.num("up") == 1 and m.has_thing("ship"), "at the third beat she is awake", "%d beats" % m._beats)
	m.put("up", 0)                                            # (what a load leaves of it: the test compares the numbers before and after)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	t._gate("FS6", m._seat == null and not m.has_thing("ship") and m.num("up") == 0 and m.num("drum") == 1, "broken off by a load she lies in her bed, and he keeps the drum")
	m.put("up", 1)                                            # saved in the middle of it, the number says that she is out
	m.again()
	t._gate("FS7", m.num("up") == 0, "a save out of the middle does not leave the bed empty")
	if not m.in_hours():
		await t.to_hour(p, 21.0)
	if m.flat(m.me(), m._ways()) > 9.0:
		await p.walk_keys(m.bank(), 0.6, 60.0)
	t._gate("FS8", await _begin(t, p, m), "and goes again")
	var tent: Vector3 = m._tent_at()
	for i in 500:
		if m._seat == null or m._there:
			break
		await _answers(p)
		var aim: Vector3 = m.goal()
		if tent != Vector3.INF and m._along(m._at) < m._along(tent) + 5.0:
			aim = tent + Vector3(cos(m._way), 0.0, -sin(m._way)) * 11.0
		p.look_at(Vector3(aim.x, p.v.player_actor.global_position.y, aim.z))
		await p.frames(12)
	t._gate("FS9", m._there and "went" in p.card_ids(), "steered past the tent she comes to the open water, and they ask him", "%.0f m of %.0f" % [m._along(m._at), m._way_m])
	await p.press_card("went")


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return String(m.end_row().get("id", "")) == END_2 and m.spots().is_empty() and m.num("end_day", -1) >= 0


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.lies("channel").size() == 32 and m.has_thing("lead") and not m.has_thing("ship") and "mo_went" in PlaceMoments.body_marks(m.kind, m.state())
