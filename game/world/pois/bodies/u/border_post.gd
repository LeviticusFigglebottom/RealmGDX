extends RefCounted
## The border post on the road between two realms (WarPlaces). Front (+Z) is the road: the guard's hut with its ledger under the eave, the
## bar on its post, the two realms' shields side by side, the marking stone between them.
##   facts    war: the bar is down, stakes stand before it, a brazier burns by day; peace: the bar is up and a bench stands out
##   seed     the hut's side, its length, a stack of wood or a cart taken from somebody

const S := preload("res://world/pois/setpieces/poi_setpiece_grammar.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var y := S._symbols()
	var side := 1.0 if c.h(4, 1) < 0.5 else -1.0
	var war := bool((spec["facts"] as Dictionary)["war"])
	y.draw("hut", c, -side * 1.6, -2.0, 0, {"w": 3.8 + 0.5 * floorf(c.h(6, 2) * 3.0), "d": 3.0, "h": 2.2})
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
		c.beam("timber", Vector3(i + s * 7, c.gy + 3, k), Vector3(i - s * 14, c.gy + 36, k), 2)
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
	y.draw("menhir", c, side * 5.6, 2.6, 0, {"h": 1.4})
	if war:
		y.draw("stakes", c, -side * 1.6, 4.5, 0, {"len": 3.4})
		c.ring("iron", c.vi(side * 1.2), c.vk(1.6), 2.6, 1.6, c.gy + 5, c.gy + 8)      # theme-lint: ok (a palette role of PoiStyle)
		c.disc("ember", c.vi(side * 1.2), c.vk(1.6), 1.6, c.gy + 6, c.gy + 7, 1)
		for q2 in 3:
			var a := TAU * q2 / 3.0
			c.beam("iron", Vector3(c.vi(side * 1.2) + int(roundf(cos(a) * 3.0)), c.gy, c.vk(1.6) + int(roundf(sin(a) * 3.0))), Vector3(c.vi(side * 1.2) + int(roundf(cos(a) * 2.0)), c.gy + 5, c.vk(1.6) + int(roundf(sin(a) * 2.0))), 1)      # theme-lint: ok (a palette role of PoiStyle)
		c.light(Vector3(side * 1.2, 1.3, 1.6), Color(String(PoiBody.row("border_post").get("ember", "white"))), 1.7, 8.0)
	else:
		y.draw("bench", c, -side * 3.6, 0.6, 0, {})
		c.light(Vector3(-side * 1.6, 1.9, -0.2), Color(String(PoiBody.row("border_post").get("lamp", "white"))), 1.3, 6.0)
	if c.h(9, 9) < 0.5:
		y.draw("logpile", c, -side * 5.4, -2.0, 1, {})
	else:
		y.draw("cart", c, -side * 5.4, -1.6, 0, {})      # theme-lint: ok (a body's name in Y's symbols)
	c.hook("person:guard", Vector3(side * 0.2, 0.0, 2.2), 0.0)
	c.hook("person:second", Vector3(-side * 0.4, 0.0, 0.4), 0.3)
