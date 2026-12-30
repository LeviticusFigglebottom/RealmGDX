extends RefCounted
## The first who knocks is answered; his word is said at a wrong door, fetched again, and carried from one to the next by ear; then the nails.
const END := "open"
const HOUR := 10.0
const FIRST := "a"


## Every door looks toward the way in, so there is a house between one and the next: out into the lane, along it, and in again. The cart
## stands across from the foremost house on the left, and the well before it: to that door and from it one goes round by the barricade.
static func _to(p: Variant, m: PlaceMoment, at: Vector3) -> void:
	var from: Vector2 = m.local(m.me())
	var to: Vector2 = m.local(at)
	if from.distance_to(to) < 2.0:
		return
	var by: Array[Vector2] = []
	if from.x < -2.5 and from.y > 5.0:
		by.append_array([Vector2(-7.0, 13.6), Vector2(2.4, 13.6)])
	elif from.y < 14.0:
		by.append(Vector2(2.4, from.y))
	if to.x < -2.5 and to.y > 5.0:
		by.append_array([Vector2(2.4, 13.6), Vector2(-7.0, 13.6)])
	else:
		by.append(Vector2(2.4, to.y))
	for q: Vector2 in by:
		await p.walk_keys(m.at(q.x, q.y), 0.8, 20.0)


## At a door for the first time he hears only what goes on in there; the second time he says his word.
static func _say(t: Variant, p: Variant, m: PlaceMoment, l: String) -> void:
	var was: int = m.num("step")
	for tries in 2:
		if m.num("step") == was and m.num("lost") == 0:
			await _to(p, m, m.door_of(l))
			await t.do(p, m, l, 40.0)
			await p.close_all()


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "a", 40.0)
	var asked: bool = t.card_words(p).contains(m.word("speaks_a"))
	await p.close_all()
	var no: String = String(m.order()[2])
	await _to(p, m, m.door_of(no))
	await t.do(p, m, no, 40.0)
	t._gate("PV1", asked and m.num("step") == 1 and m.num("lost") == 0 and m.pm.said.has(m.word("hear_" + no)), "with an ear to the boards he hears what is done in there", str(m.pm.said.slice(-1)))
	await _say(t, p, m, no)
	t._gate("PV2", m.num("lost") == 1 and m.num("step") == 1 and m.ended() == 0, "said at the wrong door the word is muddled", str(m.pm.said.slice(-1)))
	await _to(p, m, m.door_of(String(m.order()[1])))
	await t.do(p, m, String(m.order()[1]), 40.0)
	t._gate("PV3", m.num("step") == 1, "and cannot be said at the right one", "")


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _to(p, m, m.doors[0])
	await t.do(p, m, "a", 40.0)
	await p.close_all()
	await _say(t, p, m, String(m.order()[1]))


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	for i: int in [2, 3]:
		await _say(t, p, m, String(m.order()[i]))
	t._gate("PV4", m.num("step") == 4 and m.spots().size() == 2, "all four have spoken; he may draw the nails or go")
	await _to(p, m, m.doors[0])
	await t.do(p, m, "open", 60.0)


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("heap")
