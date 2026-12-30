extends RefCounted
## Whoever smells of man sees her go. Whoever has rolled is asked four things in the manner of dogs: looked back at, she nips; looked away
## from, she goes on, and lies down, and scratches, and bows, and each has its own answer.
const END := "one"
const HOUR := 10.0


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await p.walk_keys(m.bed - m._back * 4.0, 0.8, 25.0)
	var shy: bool = await t.until(p, func() -> bool: return m.mode == m.SHY, 6.0)
	await p.frames(120)
	t._gate("BP1", shy and not m.has_thing("prize") and m.flat(m.she["pos"], m.bed) > 5.0, "whoever smells of man sees her carry it off", str(m.pm.said.slice(-1)))
	await t.do(p, m, "roll")
	await p.close_all()
	await p.walk_keys(m.bed - m._back * 3.0, 0.6, 20.0)
	for i in 1500:                            # he looks her in the eye until he has it in the calf
		p.look_at(m.she["pos"])
		await p.frames(1)
		if m.num("nipped") > 0:
			break
	t._gate("BP2", m.num("nipped") == 1 and m.num("kin") == 0 and m.ended() == 0, "whoever stares back is nipped", str(m.pm.said.slice(-1)))


## The four answers, as she asks for them.
static func _manners(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await p.walk_keys(m.bed - m._back * 3.0, 0.6, 20.0)
	await t.until(p, func() -> bool: return m.mode == m.TALKS, 15.0)
	var done := -1
	for i in 4000:
		if m.num("kin") != 0 or (done >= 0 and m.mode != m.TALKS):
			break
		if m._wait > 0.0 or m.held < 0.0 or m.sign_n < 0:
			await p.frames(2)
			continue
		done = m.sign_n
		match m.SIGNS[m.sign_n]:
			"stare":
				p.look_at(m.me() * 2.0 - m.she["pos"])
				await p.frames(4)
			"lies":
				await p.frames(4)
			"goes":
				await t.until(p, func() -> bool: return m._there or m.mode != m.TALKS, 10.0)
				await t.do(p, m, "dig", 8.0)
			"bows":
				var way: Vector3 = (m.bed - m.scrape()).normalized()
				await p.walk_keys(m.me() + way * 7.0, 0.8, 4.0, true)


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 6:
		await _manners(t, p, m)
		if m.num("kin") != 0:
			break
	t._gate("BP3", m.num("kin") == 1 and m.ended() == 0, "looked away, stood still, scratched, run: she moves over", "nipped %d times; %s" % [m.num("nipped"), m.pm.said.slice(-1)])


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "hers")
	await p.press_card("one")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("stays") and not m.has_thing("prize") and (m.host_rows("she").is_empty() == (int(m.end_row().get("gone", 0)) != 0))
