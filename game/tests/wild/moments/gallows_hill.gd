extends RefCounted
## The reprieve: by day there is nothing to hear; whoever stays standing hears the drop fall; whoever runs is back in time, and reads.
const END := "kind"
const END_2 := "truth"
const PICK_2 := {"kind": "truth"}
const HOUR := 23.0


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 12.0)
	await t.do(p, m, "listen")
	t._gate("GH1", m.mode == m.QUIET, "by day there is nothing to hear", str(m.pm.said.slice(-1)))
	await t.to_hour(p, HOUR)
	await t.do(p, m, "listen")
	var comes: bool = m.mode == m.COMES
	var down: bool = await t.until(p, func() -> bool: return m.mode == m.RUNS, 25.0)
	var late: bool = await t.until(p, func() -> bool: return m.mode == m.QUIET, 60.0)
	t._gate("GH2", comes and down and late and m.num("nights") == 1 and m.ended() == 0, "he stands and listens, and it falls as on every night", "%.0f s, %.0f m" % [m.time_for(), m.flat(m.stand(), m.fell)])


## The run: down to the horse as soon as it is down, and back.
static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for tries in 3:
		await t.do(p, m, "listen")
		await t.until(p, func() -> bool: return m.mode == m.RUNS, 25.0)
		await p.walk_keys(m.fell, 1.4, 20.0, true)
		await t.do(p, m, "paper", 6.0)
		var there: float = m.left_s
		await p.walk_keys(m.stand(), 1.2, 25.0, true)
		if m.mode == m.RUNS and m.has_paper:
			t._gate("GH3", there > 0.0 and m.left_s > 0.0, "a run there and back is in time", "%.1f s left at the horse, %.1f s at the hill" % [there, m.left_s])
			break
	await t.do(p, m, "read", 6.0)
	var holds: bool = m.mode == m.HOLDS
	await p.frames(240)
	t._gate("GH4", holds and m.mode == m.HOLDS and m.ended() == 0, "while he reads, all of it waits")
	await p.press_card("kind")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("sheet")
