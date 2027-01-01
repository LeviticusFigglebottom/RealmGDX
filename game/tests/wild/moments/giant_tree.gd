extends RefCounted
## Buried under the old crown it lies among the roots again next day; out in the light it is up by morning, tied, and a tree on the third day.
const END := "keep"
const END_2 := "open"
const PICK_2 := {"keep": "open"}
const HOUR := 10.0


static func _next_day(t: Variant, p: Variant) -> void:
	await t.to_hour(p, 23.0)
	await t.to_hour(p, 10.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "take")
	var has: bool = m.carries
	await p.walk_keys(m.at(2.6, 8.4), 0.6, 15.0)
	await p.key("E")
	var dark: bool = m.num("planted") != 0 and m.in_shade(m.place())
	await _next_day(t, p)
	await p.frames(30)
	t._gate("GT1", has and dark and m.num("planted") == 0 and m.num("dark") == 1 and m.has_thing("gift"), "in the old tree's shade it comes to nothing, and lies among the roots again", str(m.pm.said.slice(-1)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "take")
	for q: Vector2 in [Vector2(3.0, 15.5), Vector2(-3.0, 16.5), Vector2(0.0, 18.0)]:
		await p.walk_keys(m.at(q.x, q.y), 1.0, 15.0)
		if not m.in_shade(m.me()):
			break
	await p.key("E")
	var light: bool = m.num("planted") != 0 and not m.in_shade(m.place())
	await _next_day(t, p)
	await p.frames(30)
	var up: bool = m.grown() == 1
	await t.do(p, m, "tie")
	t._gate("GT2", light and up and m.grown() == 2, "in the light it is up by morning, and wants tying")


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _next_day(t, p)
	await p.frames(30)
	t._gate("GT3", m.grown() == 3 and absf(m.place().y - PlaceMoments.ground(m.lv, m.place())) < 0.05, "the tree is a tree, and one stands at its foot, not on its trunk", "%.2f m over the land" % (m.place().y - PlaceMoments.ground(m.lv, m.place())))
	await t.do(p, m, "tree")
	await p.press_card("keep")


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("young") and m.place().distance_to(m.at(0.0, 0.0)) > m.rule("shade_m") - 0.2
