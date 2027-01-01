extends RefCounted
## Whoever takes another hand than the one that is looked at is promised already; whoever lets go is waited for, and then not any more. Four
## dances, and a name that is not right: from the beginning. Four dances, and the right one.
const END := "one"
const HOUR := 22.0


## Close by whoever has his hand, to the bell.
static func _go_round(p: Variant, m: PlaceMoment) -> void:
	for i in 900:
		if m.mode != m.DANCES:
			return
		var at: Vector3 = m.pos_[m.now_()]
		if m.flat(m.me(), at) > 1.5:
			await p.walk_keys(at, 1.0, 1.0)
		else:
			await p.frames(3)


static func _dances(t: Variant, p: Variant, m: PlaceMoment, most := 4) -> void:
	for tries in 10:
		if m.num("danced") >= most:
			return
		await t.until(p, func() -> bool: return m.hush <= 0.0, 5.0)
		await t.do(p, m, "hand%d" % m.now_())
		await _go_round(p, m)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "lord")
	await p.close_all()
	await t.do(p, m, "hand%d" % m.now_())
	var took: bool = m.mode == m.DANCES
	await t.until(p, func() -> bool: return m.mode == m.QUIET, 90.0)      # he stands there, and is danced away from
	t._gate("HM1", took and m.mode == m.QUIET and m.num("danced") == 0 and m.patience > 2, "whoever stands still is waited for twice, and then it begins again", str(m.pm.said.slice(-1)))
	await _dances(t, p, m, 1)
	var other := posmod(m.now_() + 1, 4)
	if other == m.partner(0):
		other = posmod(other + 1, 4)
	await t.do(p, m, "hand%d" % other)
	t._gate("HM2", m.num("danced") == 1 and m.mode == m.CHANGES, "whoever is not looked at does not take his hand", str(m.pm.said.slice(-1)))
	await _dances(t, p, m)
	await t.do(p, m, "write")
	var body: String = t.card_words(p)
	var all := true
	for n in 4:
		all = all and body.contains(m.word("told%d" % (n + 1)))
	var not_it := 1 if int(m.rule("answer")) != 1 else 3
	await p.press_card("n%d" % not_it)
	t._gate("HM3", all and m.ended() == 0 and m.num("missed") == 1 and m.num("danced") == 0, "the four things stand on the card; a wrong name, and it begins from the beginning", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _dances(t, p, m, 2)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _dances(t, p, m)
	await t.do(p, m, "write")
	await p.press_card("n%d" % int(m.rule("answer")))


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("stays") and m.folks.has_person("sits0") and not m.folks.has_person("guest0") and not m.folks.has_person("dances0") and "mo_one" in PlaceMoments.body_marks("haunted_manor", m.state())


## For the picture tool: the ball, a hand held out, a dance, and what stays after each end.
static func views(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "lord")
	await p.close_all()
	var up := Vector3(0.0, 1.7, 0.0)
	var out := Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, m.yaw)
	await t.view(m, "ball", m.mid_ + out * 10.0 + up, m.mid_ + up * 0.6)
	await t.do(p, m, "hand%d" % m.now_())
	for i in 90:
		if m.flat(m.me(), m.pos_[m.now_()]) > 1.4:
			await p.walk_keys(m.pos_[m.now_()], 1.1, 0.3)
		await p.frames(3)
	var she: Vector3 = m.pos_[m.now_()]
	await t.view(m, "partner", she + (m.me() - she).normalized() * 2.2 + up, she + up * 0.7)
	for i in 4:
		await t.view(m, "guest%d" % i, m.pos_[i] + (m.mid_ - m.pos_[i]).normalized() * 2.4 + up, m.pos_[i] + up * 0.7)
	for e: String in ["one", "other"]:
		m = await t._set_up(m.kind, m.tale, 101)
		await t.to_hour(p, HOUR)
		m.end(e)
		await t.view(m, "after_" + e, m.mid_ + out * 3.6 + up, m.mid_ + up * 0.45)
