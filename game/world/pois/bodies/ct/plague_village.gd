extends RefCounted
## A village shut from outside: five houses along one lane, red crosses on the doors and boards nailed over them, one door
## that was broken open again; the barricade at its mouth with a sign, the cart in the lane, the pit behind it that was not
## finished, a well with its lid chained. What lies in the lane follows content.gore. Once the dead are laid to rest, the
## crosses have candles under them and the cart is empty. Differs by the houses, which door is open, how much has fallen in.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var laid := B.done(spec, "laid")
	var free := B.done(spec, "mo_open")            # its moment (world/wild/moments/kinds/plague_village.gd): the nails are drawn, every door stands open
	var opened := c.rint(0, 3)
	var fallen := (opened + c.rint(1, 3)) % 5
	# the lane
	for z in range(-128, 140, 5):
		B.box(c, "path", -13 + c.rint(-2, 1), 0, z, 13 + c.rint(-1, 2), 0, z + 4)
	# houses face the lane: their gables to it, doors on their long front
	var side := -1 if c.r01() < 0.5 else 1
	var spots: Array = [[-76, -46], [30, -58], [-82, 24], [34, 16], [-22, -136]]
	var tall := (opened + c.rint(1, 4)) % 5       # the reeve's house, a floor higher; or no better than the rest
	for q in 5:
		var w := c.rint(42, 50)
		var d := c.rint(34, 40)
		var x0 := int(spots[q][0]) + (c.rint(-10, 8) if q != 1 and q != 3 else c.rint(-6, 12))
		var z0 := int(spots[q][1]) + (c.rint(-9, 7) if q < 4 else 0)
		if q == 4:
			x0 = [-22, -80, 34][c.rint(0, 2)]
		var leaf := "none" if q == opened else ("open" if free else "barred")
		var h := B.house(c, x0, z0, x0 + w, z0 + d, 20 if q != tall else c.rint(26, 40), {"walls": ["wall", "log", "stone", "wall", "wall"][(q + c.rint(0, 2)) % 5], "roof": "gable",
			"windows": [["s", x0 + 8, 2], ["s", x0 + w - 8, 2]], "leaf": leaf, "shut_up": leaf == "barred"})
		var dx := x0 + w / 2
		var z1 := z0 + d
		if q != opened:
			for wx: int in [x0 + 8, x0 + w - 8]:      # windows boarded too
				B.box(c, "plank", wx - 4, 9, z1 + 2, wx + 4, 10, z1 + 2)
				B.box(c, "plank", wx - 4, 12, z1 + 2, wx + 4, 13, z1 + 2)
		else:
			B.rod(c, "plank", Vector3(dx - 9, 0, z1 + 4), Vector3(dx + 5, 1, z1 + 9), 2)
			_room(c, x0, z0, w, d, spec)
			B.at(c, "enter", c.cx + dx, c.gy + 1, c.cz + z1)
		if q != opened:
			B.at(c, "door:%d" % q, c.cx + dx, c.gy + 1, c.cz + z1 + 11)      # where one stands to speak through it
			if free:                                     # (no throw of the dice in here: all else is to lie where it lay)
				B.table(c, x0 + w - 15, z0 + d - 16)
				B.stool(c, x0 + w - 21, z0 + d - 15)
				B.bed(c, x0 + 4, z0 + 4, "cloth")
		cross(c, dx + 12, z1 + 1)
		if laid:
			B.candle(c, dx + 10, 0, z1 + 5)
			B.candle(c, dx + 14, 0, z1 + 5)
		c.add_struct(c.cx + x0 - 3, c.cz + z0 - 3, c.cx + x0 + w + 3, c.cz + z1 + 3, c.gy, c.gy + int(h["top"]), 1.0 if q == fallen else 0.5)
		if q == fallen and c.state != "occupied":
			c.vol.fill_blob(Vector3(c.cx + x0 + w / 3, c.gy + int(h["top"]) - 2, c.cz + z0 + d / 2), Vector3(13, 15, 14), PackedInt32Array([0]), 0.4, c.seed_v, false)
			B.lump(c, "roof", Vector3(x0 + w / 3, 2, z0 + d / 2), Vector3(8, 3, 7), 0.4)
	_barricade(c, 126)
	_cart(c, -6 if c.r01() < 0.5 else -3, 70, laid, B.done(spec, "looted"))
	_pit(c, side * 104, -84 if side > 0 else -92, laid)
	# the well, its lid chained
	c.ring("stone", c.cx - 34, c.cz + 92, 7.0, 4.4, c.gy, c.gy + 6)
	c.disc("plank", c.cx - 34, c.cz + 92, 7.0, c.gy + 7, c.gy + 7, 1)
	B.box(c, PoiCanvas.METAL, -34 - 8, 8, 92, -34 + 8, 8, 92)
	B.box(c, PoiCanvas.METAL, -34, 8, 84, -34, 8, 100)
	if c.gore != "off" and not laid and not free:      # (last of the throws)
		for q2 in (3 if c.gore == "low" else 5):
			shrouded(c, c.rint(-9, 9), 8 + q2 * 15, c.gore == "full")
	if laid:
		B.laid_out(c, 4, 1, 36)
	B.weather(c)
	B.at(c, "stand:listen", c.cx, c.gy + 1, c.cz + 48)
	B.at(c, "act:lay", c.cx + 12, c.gy + 1, c.cz + 46)
	B.at(c, "ghost:night", c.cx, c.gy + 1, c.cz - 20)


static func cross(c: PoiCanvas, x: int, z: int) -> void:
	B.box(c, "blood", x - 1, 5, z, x, 15, z)
	B.box(c, "blood", x - 4, 11, z, x + 3, 12, z)


## One who lay down in the lane: "low" under a sheet, "full" in their own clothes, face down, a cloth over the head.
static func shrouded(c: PoiCanvas, x: int, z: int, clothes: bool) -> void:
	B.box(c, "canvas", x - 2, 1, z, x + 2, 2, z + 2)
	B.box(c, "cloth" if clothes else "canvas", x - 2, 1, z + 3, x + 2, 3, z + 8)
	B.box(c, "hide" if clothes else "canvas", x - 2, 1, z + 9, x + 1, 2, z + 14)


static func _room(c: PoiCanvas, x0: int, z0: int, w: int, d: int, spec: Dictionary) -> void:
	B.bed(c, x0 + 4, z0 + 4, "canvas")
	B.bed(c, x0 + 14, z0 + 4, "canvas")
	B.table(c, x0 + w - 15, z0 + d - 16)
	B.box(c, "plank", x0 + w - 24, 1, z0 + d - 14, x0 + w - 19, 2, z0 + d - 12)      # a stool on its side
	B.shelf(c, x0 + w - 16, x0 + w - 4, 12, z0 + 2, ["door", "leaf", "bone"])
	B.chest(c, x0 + w - 13, z0 + 4, true)
	for q in 5:
		B.box(c, "leaf", x0 + 6 + q * 7, 1, z0 + d - 8 + q % 2, x0 + 7 + q * 7, 1, z0 + d - 8 + q % 2)
	if c.gore != "off" and not B.done(spec, "laid"):
		B.box(c, "canvas", x0 + 5, 6, z0 + 9, x0 + 10, 7, z0 + 18)


## Hurdles, a cart wheel, stakes, and a board with the word on it; a gap at one side where somebody has been through.
static func _barricade(c: PoiCanvas, z: int) -> void:
	for q in 8:
		var x := -44 + q * 8
		B.rod(c, "timber", Vector3(x, 0, z - 4), Vector3(x + 5, 13, z + 4), 2)
		B.rod(c, "timber", Vector3(x + 5, 0, z + 4), Vector3(x, 13, z - 4), 2)
	B.rod(c, "timber", Vector3(-46, 7, z), Vector3(18, 7, z), 2)
	B.wheel(c, "timber", -10, 7, z + 6, 7, "z")
	B.box(c, "timber", 74, 0, z, 75, 22, z + 1)
	B.box(c, "plank", 66, 14, z + 2, 83, 22, z + 2)
	cross(c, 75, z + 3)
	B.at(c, "look:sign", c.cx + 74, c.gy, c.cz + z + 12)


static func _cart(c: PoiCanvas, x: int, z: int, empty: bool, took: bool) -> void:
	B.box(c, "plank", x - 7, 6, z - 12, x + 7, 6, z + 12)
	B.box(c, "timber", x - 8, 7, z - 12, x - 8, 10, z + 12)
	B.box(c, "timber", x + 8, 7, z - 12, x + 8, 10, z + 12)
	for e: int in [-9, 9]:
		B.wheel(c, "timber", x + (9 if e > 0 else -10), 6, z, 6, "x")
		B.box(c, "timber", mini(x, x + e), 6, z, maxi(x, x + e), 6, z)
		B.rod(c, "timber", Vector3(x + e / 2, 6, z + 12), Vector3(x + e / 2, 0, z + 28), 2)
	if not empty:
		B.box(c, "straw", x - 6, 7, z - 11, x + 6, 7, z + 11)
		if c.gore != "off":
			for q in 3:
				B.box(c, "canvas", x - 6 + q * 4, 8, z - 9 + q, x - 4 + q * 4, 10, z + 6 + q)
	if not empty and not took:             # what nobody stayed to carry in
		B.box(c, "door", x - 5, 0, z + 14, x - 1, 3, z + 17)
		B.lump(c, "cloth", Vector3(x + 4, 1, z + 16), Vector3(3, 2, 2), 0.3)
	B.at(c, "act:take", c.cx + x + 14, c.gy + 1, c.cz + z + 16)
	B.at(c, "look:cart", c.cx + x + 16, c.gy, c.cz + z)      # theme-lint: ok (a hook's name)


## The pit that was not finished: a bank of raw earth, a spade; filled in and planted once they are laid to rest.
static func _pit(c: PoiCanvas, x: int, z: int, laid: bool) -> void:
	if laid:
		B.lump(c, "ground", Vector3(x, 0, z), Vector3(18, 4, 12), 0.15)
		for q in 9:
			B.box(c, "accent", x - 14 + q * 3, 4, z - 2 + q % 3 * 3, x - 14 + q * 3, 5, z - 2 + q % 3 * 3)
		B.box(c, "timber", x, 2, z - 9, x, 15, z - 9)
		B.box(c, "timber", x - 3, 11, z - 9, x + 3, 11, z - 9)
		return
	for a in 18:
		if a in [4, 5]:
			continue
		B.lump(c, "soil", Vector3(x + cos(a * TAU / 18.0) * 20.0, 1, z + sin(a * TAU / 18.0) * 13.0), Vector3(4.5, c.rrange(3, 6), 4), 0.3)
	c.disc("dark", c.cx + x, c.cz + z, 9.0, c.gy, c.gy, 1)
	B.box(c, "timber", x + 6, 1, z + 16, x + 6, 11, z + 16)
	B.box(c, PoiCanvas.METAL, x + 5, 0, z + 16, x + 7, 3, z + 16)
	if c.gore != "off":
		for q2 in 4:
			B.box(c, "canvas", x - 6 + q2 * 4, 1, z - 5, x - 4 + q2 * 4, 2, z + 5)
