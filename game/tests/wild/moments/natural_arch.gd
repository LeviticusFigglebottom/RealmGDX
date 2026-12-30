extends RefCounted
## The hour of the light: before it the stone only says when; whoever moves while the second shadow grows frightens it; who stands still sees
## where it points. A sky that is not clear is waited for by the day, and that is said.
const END := "took"
const FIRST := "stone"


## The day's hour of the light, on the first day it shines (a clear sky: the stage's always is).
static func _light(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for d in 14:
		await t.to_hour(p, m._best - 0.1)
		await p.frames(40)
		if m.shines():
			break
		await t.to_hour(p, fposmod(m._best + 8.0, 24.0))
	if not m.shines():
		print("    no sun at that hour on fourteen days: the sky is %s" % m.sky()["state"])


static func _stand(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_spot(p, m, "stone")
	await p.walk_keys(m.stone(), 0.4, 4.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.to_hour(p, fposmod(m._best + 7.0, 24.0))
	await t.do(p, m, "stone")
	await _stand(t, p, m)
	await p.frames(300)
	var dull: bool = m._stood == 0.0 and m.num("shown") == 0
	await _light(t, p, m)
	await _stand(t, p, m)
	await t.until(p, func() -> bool: return m._stood > 1.0, 12.0)
	var grew: bool = m._stood > 0.5
	await p.walk_keys(m.at(0.0, m._behind * (m._far + 3.0)), 0.8, 5.0)
	t._gate("NA1", dull and grew and m._stood == 0.0 and m.num("shown") == 0 and m.pm.said.has(m.word("flinch")), "without the light there is one shadow; who moves too soon frightens the second", "the light at %.1f, %.1f m behind the gate" % [m._best, m._far])


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _light(t, p, m)
	await _stand(t, p, m)
	await t.until(p, func() -> bool: return m.num("shown") == 1, 20.0)
	t._gate("NA2", m.num("shown") == 1, "who stands still in the light sees where it points")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "hand")
	await p.press_card("take")


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await _light(t, p, m)
	return m.spots().size() == 1 and String(m.spots()[0]["key"]) == "names" and not m.has_thing("second")
