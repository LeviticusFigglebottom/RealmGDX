extends RefCounted
## By day it beats once and no more. By night whoever walks as he likes is put back; whoever goes only while it beats is out, and has
## something to say to it.
const END := "stay"
const END_2 := "open"
const PICK_2 := {"stay": "open"}
const HOUR := 22.0
const FIRST := "lie"
const WAY := [[0.0, 14.5], [0.0, 8.0]]


## Out by the beat: he walks while it covers him, and stands while it does not.
static func _creep(t: Variant, p: Variant, m: PlaceMoment, to_z: float) -> void:
	for i in 80:
		if m.mode != m.HELD or m.local(m.me()).y >= to_z:
			break
		await t.until(p, func() -> bool: return m.mode != m.HELD or m.covers() and m.beat_t < 0.25, 8.0)
		await p.walk_keys(m.mouth() + (m.mouth() - m.bed()).normalized() * 2.0, 0.3, m.rule("beat_s") * 0.7)
		await t.until(p, func() -> bool: return not m.covers(), 2.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, 12.0)
	await t.do(p, m, "lie", 40.0)
	t._gate("DS1", m.mode == m.QUIET and m.num("lain") == 0, "by day it beats once, and that is all", str(m.pm.said.slice(-1)))
	await t.to_hour(p, HOUR)
	await t.do(p, m, "lie", 40.0)
	var held: bool = m.mode == m.HELD and m.has_thing("fingers")
	for i in 30:
		if m.num("back") == 0 and m.mode == m.HELD:
			await p.walk_keys(m.mouth(), 0.3, 0.4)
	await p.frames(20)
	t._gate("DS2", held and m.num("back") >= 1 and m.num("out") == 0 and m.flat(m.me(), m.bed()) < 3.0 and m.mode == m.HELD, "whoever walks off as he likes is put back where he lay", "%d times back, %.1f m from the hollow; %s" % [m.num("back"), m.flat(m.me(), m.bed()), m.pm.said.slice(-1)])
	var calm: bool = await t.until(p, func() -> bool: return m.beats >= 2, 14.0)
	await _creep(t, p, m, m.local(m.bed()).y + 3.0)
	t._gate("DS3", calm and m.stir == 0 and m.mode == m.HELD and m.flat(m.me(), m.bed()) > 2.0, "while it beats nobody hears him", "%.1f m from the hollow, stirred %d" % [m.flat(m.me(), m.bed()), m.stir])


static func half(_t: Variant, p: Variant, _m: PlaceMoment) -> void:
	await p.frames(10)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var was: int = m.num("back")
	for tries in 4:
		if m.num("out") != 0:
			break
		if m.mode != m.HELD:
			await t.to_hour(p, HOUR)
			await t.do(p, m, "lie", 40.0)
		await _creep(t, p, m, 99.0)
	t._gate("DS4", m.num("out") == 1 and m.mode == m.QUIET, "going when it beats and standing when it does not he is out", "%d times put back on the way" % (m.num("back") - was))
	await t.do(p, m, "look", 20.0)
	await p.press_card("stay")


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return String(m.end_row().get("id", "")) == END_2 and m.spots().is_empty() and m.num("end_day", -1) >= 0


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("fingers") and m.has_thing("kept") and not m.has_thing("hollow")
