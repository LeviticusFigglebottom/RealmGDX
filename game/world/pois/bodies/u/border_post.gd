extends RefCounted
## The border post on the road between two realms (WarPlaces). Front (+Z) is the road: the guard's hut with its ledger under the eave, the
## bar on its post, the two realms' shields side by side, the marking stone between them.
##   facts    war: the bar is down, stakes stand before it, a brazier burns by day; peace: the bar is up and a bench stands out
##   seed     the hut's side, size and height, how high the bar goes, how old the stone is, and the yard: wood, a cart taken from somebody,
##            crates, barrels, a shelter, each where there was room

const S := preload("res://world/pois/setpieces/poi_setpiece_grammar.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var y := S._symbols()
	var side := 1.0 if c.h(4, 1) < 0.5 else -1.0
	var war := bool((spec["facts"] as Dictionary)["war"])
	var hz := -2.6 + 0.9 * c.h(6, 3)
	y.draw("hut", c, -side * (1.2 + 0.9 * c.h(6, 5)), hz, 0, {"w": 3.2 + 0.4 * floorf(c.h(6, 2) * 5.0), "d": 2.6 + 0.4 * floorf(c.h(6, 4) * 3.0), "h": 2.0 + 0.25 * floorf(c.h(6, 6) * 5.0)})
	# The bar: its post, the butt weighted with a stone, the pole down across the way or up.
	var i := c.vi(side * 2.6)
	var k := c.vk(3.2)
	c.fill("timber", i - 1, c.gy, k - 1, i + 1, c.gy + 8, k + 1)
	var s := int(side)
	if war:
		c.beam("timber", Vector3(i + s * 8, c.gy + 8, k), Vector3(i - s * 34, c.gy + 8, k), 2)
		c.fill("timber", i - s * 34, c.gy, k, i - s * 34, c.gy + 7, k + 1)
		for q in 5:                                        # a cloth on it, seen from afar
			c.fill("cloth", i - s * (6 + q * 6), c.gy + 4, k, i - s * (7 + q * 6), c.gy + 7, k)
	else:
		c.beam("timber", Vector3(i + s * 7, c.gy + 3, k), Vector3(i - s * (8 + int(14.0 * c.h(7, 1))), c.gy + 24 + int(18.0 * c.h(7, 2)), k), 2)
	c.blob("stone", Vector3(i + s * 9, c.gy + (7 if war else 2), k), Vector3(2.4, 2.4, 2.4), 0.2)
	# Two shields on one board, and the stone that was there before both.
	var b := c.vi(side * 4.4)
	var bk := c.vk(0.6)
	c.post("timber", b - 8, bk, c.gy + 17, 2)
	c.post("timber", b + 8, bk, c.gy + 17, 2)
	c.bands("plank", b - 9, c.gy + 9, bk + 2, b + 10, c.gy + 16, bk + 2, 3)
	for e: int in [-5, 5]:
		for t in 7:
			var w := 3 if t > 2 else t
			c.fill("cloth" if e < 0 else "door", b + e - w, c.gy + 9 + t, bk + 3, b + e + w, c.gy + 9 + t, bk + 3)
	y.draw("menhir", c, side * (5.2 + 0.8 * c.h(7, 3)), 1.8 + 1.4 * c.h(7, 4), 0, {"h": 1.0 + 1.2 * c.h(7, 5)})
	if war:
		y.draw("stakes", c, -side * 1.6, 4.5, 0, {"len": 3.4})
		c.ring("iron", c.vi(side * 1.2), c.vk(1.6), 2.6, 1.6, c.gy + 5, c.gy + 8)      # theme-lint: ok (a palette role of PoiStyle)
		c.disc("ember", c.vi(side * 1.2), c.vk(1.6), 1.6, c.gy + 6, c.gy + 7, 1)
		for q2 in 3:
			var a := TAU * q2 / 3.0
			c.beam("iron", Vector3(c.vi(side * 1.2) + int(roundf(cos(a) * 3.0)), c.gy, c.vk(1.6) + int(roundf(sin(a) * 3.0))), Vector3(c.vi(side * 1.2) + int(roundf(cos(a) * 2.0)), c.gy + 5, c.vk(1.6) + int(roundf(sin(a) * 2.0))), 1)      # theme-lint: ok (a palette role of PoiStyle)
		c.light(Vector3(side * 1.2, 1.3, 1.6), Color(String((PoiStyle._json(S.DIR + "_u_lights.json").get("lights", {}) as Dictionary).get("brazier", "white"))), 1.7, 8.0)
	else:
		y.draw("bench", c, -side * 3.6, 0.6, 0, {})
		c.light(Vector3(-side * 1.6, 1.9, -0.2), Color(String((PoiStyle._json(S.DIR + "_u_lights.json").get("lights", {}) as Dictionary).get("lamp", "white"))), 1.3, 6.0)
	# The yard: two or three things, each at a spot of its own beside or behind the hut.
	var spots := [Vector2(-side * 5.6, -2.2), Vector2(side * 4.6, -3.4), Vector2(-side * 5.4, 1.6), Vector2(side * 2.2, -4.4)]
	var things := ["logpile", "cart", "crates", "barrels", "lean_to"]      # theme-lint: ok (names in Y's symbols)
	for q in 2 + int(c.h(9, 1) * 2.0):
		var at: Vector2 = spots.pop_at(int(c.h(9, 2 + q) * 0.999 * spots.size()))
		var thing: String = things.pop_at(int(c.h(9, 6 + q) * 0.999 * things.size()))
		at += Vector2(c.h(9, 10 + q) - 0.5, c.h(9, 14 + q) - 0.5) * 0.9
		y.draw(thing, c, at.x, at.y, 1 if thing == "logpile" else 0, {"n": 2 + int(c.h(9, 18 + q) * 2.0)} if thing in ["crates", "barrels"] else ({"w": 2.4, "d": 1.8, "h": 1.6} if thing == "lean_to" else {}))
	c.hook("person:guard", Vector3(side * 0.2, 0.0, 2.2), 0.0)
	c.hook("person:second", Vector3(-side * 0.4, 0.0, 0.4), 0.3)
