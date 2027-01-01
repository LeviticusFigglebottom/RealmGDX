extends RefCounted
## The names are read; by day nobody answers; the roll is called, a wrong name named, called again, and the right one.
const END := "tell"
const END_2 := "hush"
const PICK_2 := {"tell": "hush"}
const HOUR := 21.0
const FIRST := "names"
const WAY := [[0.0, 13.0], [0.0, 9.6], [0.0, 6.2]]


static func way(m: PlaceMoment) -> Array[Vector3]:
	return [m.hook_at("way", 0.0, 2.0), m.hall()] as Array[Vector3]


static func _out(p: Variant, m: PlaceMoment) -> void:
	for q: Vector3 in [m.hook_at("way", 0.0, 2.0), m.at(0.0, 6.2), m.at(0.0, 9.8), m.at(0.0, 13.0)]:
		await p.walk_keys(q, 0.7, 15.0)


## From the bank up the ramp and over the boards: straight from the post he would go into the water.
static func _in(p: Variant, m: PlaceMoment) -> void:
	for q: Vector3 in [m.at(0.0, 13.0), m.at(0.0, 9.8), m.at(0.0, 6.2), m.hook_at("way", 0.0, 2.0), m.hall()]:
		var left: float = await p.walk_keys(q, 0.5, 15.0)
		if left > 1.0:
			print("    not up to %s: %.1f m short, he %s in the body's own metres, height %.2f; touches %s" % [m.local(q), left, m.local(m.me()), m.me().y - m.floor_y, _touches(p)])


## What bars his way.
static func _touches(p: Variant) -> Array:
	var a: Variant = p.v.player_actor
	var out: Array = []
	if a is CharacterBody3D:
		for i in (a as CharacterBody3D).get_slide_collision_count():
			var c := (a as CharacterBody3D).get_slide_collision(i)
			out.append("%s at %s, normal %s" % [(c.get_collider() as Node).get_path() if c.get_collider() is Node else "?", c.get_position() - (a as Node3D).global_position, c.get_normal()])
	return out


static func _roll(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	await t.do(p, m, "call", 40.0)
	return await t.until(p, func() -> bool: return m.mode == m.ASKS, 60.0)


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await t.do(p, m, "names")
	await p.press_card("leave")
	await t.to_hour(p, 12.0)
	await _in(p, m)
	await t.do(p, m, "call", 40.0)
	t._gate("SV1", m.num("read") == 1 and m.mode == m.QUIET and m.pm.said.slice(-3).has(m.word("by_day")), "by day nobody answers", str(m.pm.said.slice(-1)))
	await t.to_hour(p, HOUR)
	var done: bool = await _roll(t, p, m)
	await t.do(p, m, "say")
	await p.press_card("n0")
	t._gate("SV2", done and m.num("wrong") == 1 and m.ended() == 0 and m.odd() != 0, "another name is not it, and he may call again", str(m.pm.said.slice(-1)))


static func half(_t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _out(p, m)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var was: int = m.pm.said.size()
	await _in(p, m)
	var done: bool = await _roll(t, p, m)
	var told: String = m.word("odd_answer", {"name": String(m.names()[m.odd()])})
	t._gate("SV3", done and m.pm.said.has(told), "one of the seven is not as the others", "%s (%d lines before)" % [told, was])
	await t.do(p, m, "say")
	await p.press_card("n%d" % m.odd())
	await p.press_card("tell")


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return String(m.end_row().get("id", "")) == END_2 and m.spots().is_empty() and m.num("end_day", -1) >= 0


static func after(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return m.has_thing("eighth")
