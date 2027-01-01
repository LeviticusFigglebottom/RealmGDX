extends RefCounted
## A stranger's hand is cold; the one he met by the first door is warm, four times; then a ladder comes down, and he climbs it.
const END := "down"
const END_2 := "up"
const PICK_2 := {"down": "up"}
const FIRST := "h0_0"


## By the body's own way up: along the front, up the stair, into the room on the roofs.
static func way(m: PlaceMoment) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var hs: Array = m.pm.pl.bodies.hooks_of(m.id, "way")
	var n: int = m.num("found")
	var high: bool = m.me().y > m.base_y + 1.6
	var upto := 3 if n < 2 else hs.size()                     # the terrace, or the roofs
	if n >= m.PLACES and m.foot_at.y < m.base_y + 1.6:
		upto = 3
	for i in upto:
		if high and i < 5 and upto > 3:
			continue
		out.append(hs[i]["pos"])
	return out


static func _down(p: Variant, m: PlaceMoment) -> void:            # off the roofs again, the way he came
	var hs: Array = m.pm.pl.bodies.hooks_of(m.id, "way")
	for i in range(hs.size() - 1, 1, -1):
		await p.walk_keys(hs[i]["pos"], 0.6, 12.0)


static func _lay(t: Variant, p: Variant, m: PlaceMoment, n: int) -> bool:
	for tries in 3:
		if m.num("found") == n and await t.do(p, m, "h%d_%d" % [n, m.right_one(n)], 40.0):
			if m.num("found") > n:
				return true
	return m.num("found") > n


static func wrong(t: Variant, p: Variant, m: PlaceMoment) -> void:
	var up: bool = m.has_thing("ladder_up") and not m.has_thing("ladder")
	var one: bool = await _lay(t, p, m, 0)
	await t.do(p, m, "h1_%d" % ((m.right_one(1) + 1) % m.walls[1].size()), 40.0)
	t._gate("CD1", up and one and m.num("wrong") == 1 and m.num("found") == 1, "the first is warm, a stranger's is cold and leads nowhere", str(m.pm.said.slice(-2)))


static func half(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _lay(t, p, m, 1)


static func right(t: Variant, p: Variant, m: PlaceMoment) -> void:
	await _lay(t, p, m, 2)
	await _lay(t, p, m, 3)
	var down: bool = m.has_thing("ladder") and is_instance_valid(m.line) and not m.has_thing("ladder_up")
	t._gate("CD2", m.num("found") == 4 and down, "four times the same hand, and the ladder comes down", "%d found, %d strangers" % [m.num("found"), m.num("wrong")])
	if p.v.player_actor is CharacterBody3D:                    # a real ladder: he goes up it by the key for going on
		for tries in 3:
			if m.foot_at.y < m.base_y + 1.6 and m.me().y > m.base_y + 1.6:
				await _down(p, m)
			elif m.foot_at.y > m.base_y + 1.6:
				var hs: Array = m.pm.pl.bodies.hooks_of(m.id, "way")
				await p.walk_keys(hs[-1]["pos"], 0.4, 12.0)
			await p.walk_keys(m.foot_at + m.out * 1.2, 0.3, 15.0)
			await p.walk_keys(m.head_at - m.out * 0.7, 0.35, 16.0)
			if m.me().y > m.head_at.y - 0.3:
				break
			print("    not up the ladder: he %s, on it %s, it stands at %s so badly %.1f, over the edge %s" % [m.local(m.me()), p.v.player_actor.on_line != null, m.local(m.foot_at), m.bad_, SwimController.edge_over(p.v.player_actor, -m.out, -INF, RigActor.RADIUS)])
		await p.frames(20)
		t._gate("CD3", m.me().y > m.head_at.y - 0.3, "he goes up it on his own hands and feet", "%.2f m over its foot, the edge is at %.2f" % [m.me().y - m.foot_at.y, m.head_at.y - m.foot_at.y])
	await t.do(p, m, "last", 12.0)
	await p.press_card("down")


static func after_2(_t: Variant, _p: Variant, m: PlaceMoment) -> bool:
	return String(m.end_row().get("id", "")) == END_2 and m.spots().is_empty() and m.num("end_day", -1) >= 0


static func after(t: Variant, p: Variant, m: PlaceMoment) -> bool:
	if p.v.player_actor is CharacterBody3D:                    # and down it again, and off the roofs
		for tries in 4:                                          # (on a ladder one comes no nearer, and the walking hand lets go after four seconds)
			if m.me().y > m.foot_at.y + 0.4:
				await p.walk_keys(m.foot_at + m.out * 1.3, 0.4, 16.0)
		await p.frames(20)
		t._gate("CD4", m.me().y < m.foot_at.y + 0.5, "and down it again", "%.2f m over its foot" % (m.me().y - m.foot_at.y))
		if m.foot_at.y > m.base_y + 1.6:
			await _down(p, m)
	return m.has_thing("ladder") and m.has_thing("rim_more") and is_instance_valid(m.line)
