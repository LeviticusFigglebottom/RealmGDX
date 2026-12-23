class_name CultureProps
extends RefCounted
## Each people's street lamps and the things it sets up in its streets, squares and yards (docs/CULTURES.md 7.4): drawn
## with VoxelCraft's pen, beside CultureForms' buildings. VoxelCraft.build_prop asks here for a kind it does not know.
##   lamps   lamp_steppe (a horse-tail standard), lamp_fjord (a fire basket on a carved post), lamp_well (a pierced star on
##           a mud pillar), lamp_fen (a jar on a bent pole), lamp_canopy (a carved totem), lamp_forge (a fire bowl),
##           lamp_imperial (a column), lamp_clan (a cairn), lamp_hedge (a curled crook)
##   others  shade_sail, rune_stone, herm (a marble head on a pillar), felt_rack

const KINDS := ["lamp_steppe", "lamp_fjord", "lamp_well", "lamp_fen", "lamp_canopy", "lamp_forge", "lamp_imperial", "lamp_clan", "lamp_hedge",
	"shade_sail", "rune_stone", "herm", "felt_rack", "wall_post"]


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func build(craft: RefCounted, kind: String, sd: int) -> Dictionary:
	var P: GDScript = (craft.get_script() as GDScript).get_script_constant_map()["Pen"]
	var big := kind in ["shade_sail", "felt_rack"]
	var p: Variant = P.new(craft.get("pal"), 96 if big else 40, 72, 80 if big else 40, sd)
	var fire := Color(1.0, 0.66, 0.34)
	match kind:
		"lamp_steppe":
			p.box(&"oak", -1, 0, -1, 0, 68, 0)
			p.drum(&"iron", 0, 0, 69, 70, 3.0)
			p.drum(&"trunk", 0, 0, 58, 67, 2.6)
			p.box(&"lamp", 3, 49, -1, 5, 53, 1)
			p.box(&"iron", 0, 54, 0, 5, 54, 0)
			p.light(int(p.cx) + 4, 51 + int(p.gy), int(p.cz), fire, 2.0, 8.0)
		"lamp_fjord":
			p.box(&"oak", -2, 0, -2, 2, 34, 2)
			p.box(&"trunk", -3, 12, -3, 3, 14, 3)
			p.box(&"trunk", -3, 24, -3, 3, 26, 3)
			p.drum(&"iron", 0, 0, 35, 40, 4.6)
			p.drum(&"lamp", 0, 0, 38, 43, 2.6)
			p.box(&"oak", -1, 27, 3, 1, 34, 4)
			p.light(int(p.cx), 42 + int(p.gy), int(p.cz), fire, 2.0, 8.0)
		"lamp_well":
			p.box(&"sand", -4, 0, -4, 4, 26, 4)
			p.box(&"sand", -5, 27, -5, 5, 29, 5)
			p.box(&"iron", -3, 30, -3, 3, 30, 3)
			p.box(&"lamp", -2, 31, -2, 2, 35, 2)
			for q: Array in [[-3, -3], [3, -3], [-3, 3], [3, 3]]:
				p.box(&"iron", q[0], 31, q[1], q[0], 36, q[1])
			p.drum(&"sand", 0, 0, 37, 39, 3.2)
			p.drum(&"sand", 0, 0, 40, 41, 1.6)
			p.light(int(p.cx), 33 + int(p.gy), int(p.cz), Color(1.0, 0.8, 0.5), 1.8, 7.0)
		"lamp_fen":
			for y in 66:
				var bend := int(float(y * y) / 400.0)
				p.box(&"trunk", bend - 1, y, 0, bend, y, 1)
			p.box(&"iron", 10, 56, 0, 10, 64, 0)
			p.box(&"lamp", 8, 50, -1, 12, 55, 2)
			p.box(&"iron", 8, 56, -1, 12, 56, 2)
			p.light(int(p.cx) + 10, 52 + int(p.gy), int(p.cz), Color(0.95, 0.9, 0.6), 1.7, 7.0)
		"lamp_canopy":
			p.box(&"trunk", -3, 0, -3, 3, 40, 3)
			for y2: int in [8, 20, 32]:
				p.box(&"plank", -4, y2, 3, 4, y2 + 7, 4)
				p.box(&"iron", -2, y2 + 4, 5, -1, y2 + 5, 5)
				p.box(&"iron", 1, y2 + 4, 5, 2, y2 + 5, 5)
			p.box(&"lamp", -2, 41, -2, 2, 45, 2)
			p.drum(&"hay", 0, 0, 46, 47, 6.0)
			p.drum(&"hay", 0, 0, 48, 50, 3.4)
			p.light(int(p.cx), 43 + int(p.gy), int(p.cz), fire, 1.7, 7.0)
		"lamp_forge":
			p.box(&"stone", -5, 0, -5, 5, 4, 5)
			p.box(&"dstone", -3, 5, -3, 3, 20, 3)
			p.box(&"stone", -5, 21, -5, 5, 22, 5)
			p.drum(&"iron", 0, 0, 23, 26, 6.0)
			p.drum(&"lamp", 0, 0, 27, 29, 4.2)
			p.light(int(p.cx), 30 + int(p.gy), int(p.cz), Color(1.0, 0.55, 0.26), 2.2, 8.0)
		"lamp_imperial":
			p.box(&"ashlar", -5, 0, -5, 5, 3, 5)
			p.drum(&"plast", 0, 0, 4, 32, 2.8)
			p.box(&"ashlar", -4, 33, -4, 4, 35, 4)
			p.drum(&"iron", 0, 0, 36, 37, 3.4)
			p.drum(&"lamp", 0, 0, 38, 40, 2.4)
			p.light(int(p.cx), 40 + int(p.gy), int(p.cz), Color(1.0, 0.84, 0.56), 1.8, 7.5)
		"lamp_clan":
			for y3 in 24:
				p.drum(&"cobble", 0, 0, y3, y3, 7.0 - float(y3) * 0.18 + (0.6 if y3 % 4 < 2 else 0.0))
			p.box(&"lamp", -2, 14, 1, 2, 19, 5)
			p.drum(&"moss", 0, 0, 24, 24, 3.0)
			p.light(int(p.cx), 17 + int(p.gy), int(p.cz) + 7, fire, 1.6, 6.0)
		"lamp_hedge":
			for k in 82:
				var a := float(k) * 0.11
				var yy := k if k < 62 else 62 + int(8.0 * sin(float(k - 62) * 0.16))
				var xx := int(2.0 * sin(a)) if k < 62 else int(8.0 * (1.0 - cos(float(k - 62) * 0.16)))
				p.box(&"trunk", xx - 1, yy, -1, xx, yy, 0)
			p.box(&"iron", 15, 54, 0, 15, 62, 0)
			p.drum(&"lamp", 15, 0, 49, 53, 2.6)
			p.light(int(p.cx) + 15, 51 + int(p.gy), int(p.cz), Color(1.0, 0.82, 0.5), 1.7, 7.0)
		"wall_post":
			# where a palisade turns: a clump of the thickest trunks, bound, taller than the wall it ties
			for c2: Array in [[0, 0], [-7, -3], [7, -3], [-5, 6], [5, 6]]:
				p.drum(&"trunk", c2[0], c2[1], 0, 62 - absi(int(c2[0])), 5.0)
			p.drum(&"iron", 0, 0, 40, 41, 13.0)
		"rune_stone":
			for y4 in 34:
				var hw := 8 - y4 / 9
				p.box(&"stone", -hw, y4, -3, hw, y4, 2)
			for k2 in 9:
				p.box(&"dstone", -4 + (k2 * 5) % 8, 6 + k2 * 3, 3, -3 + (k2 * 5) % 8, 8 + k2 * 3, 3)
		"herm":
			p.box(&"ashlar", -5, 0, -5, 5, 3, 5)
			p.box(&"plast", -4, 4, -3, 4, 26, 3)
			p.box(&"plast", -6, 24, -3, 6, 28, 3)
			p.drum(&"plast", 0, 0, 29, 37, 4.0)
		"felt_rack":
			for x: int in [-30, 0, 30]:
				p.box(&"oak", x - 1, 0, -1, x, 30, 0)
			p.box(&"oak", -31, 30, -1, 31, 31, 0)
			p.box(&"canvas", -28, 8, 1, -4, 32, 1)
			p.box(&"canvas", 4, 10, 1, 27, 32, 1)
		"shade_sail":                  # its belly 3.1 m up: it stands on the well's square, and folk ride through under it
			for c: Array in [[-40, -30], [40, -30], [-40, 30], [40, 30]]:
				p.box(&"oak", c[0], 0, c[1], int(c[0]) + 1, 62 if int(c[1]) < 0 else 54, int(c[1]) + 1)
			# One cloth slung between the four posts, its hems drawn in between them, sewn of strips.
			# A corner is asked for by its number: worked out in two ways it differs in the last bit, and the sky shines through the seam.
			var spot := func(ci: int, cj: int) -> Vector3:
				var u := float(ci) / 8.0 - 1.0
				var v := float(cj) / 6.0 - 1.0
				var y5 := 58.5 - 9.0 * (1.0 - u * u) * (1.0 - v * v) - 4.0 * v
				return Vector3(0.5 + 40.0 * u * (1.0 - 0.07 * (1.0 - v * v)), y5, 0.5 + 30.0 * v * (1.0 - 0.09 * (1.0 - u * u)))
			for i in 16:
				for j in 12:
					p.cloth(&"canvas" if posmod(i / 2, 2) == 0 else &"tunic", 0, PackedVector3Array([spot.call(i, j), spot.call(i + 1, j),
						spot.call(i + 1, j + 1), spot.call(i, j + 1)]))
			for c2: Array in [[0, 0], [16, 0], [0, 12], [16, 12]]:           # tied to its post
				var top: Vector3 = spot.call(c2[0], c2[1])
				p.cord(&"rope", PackedVector3Array([top, Vector3(top.x, 61.0 if int(c2[1]) == 0 else 53.0, top.z)]), 0.5)
	return craft.call("_finish", p)
