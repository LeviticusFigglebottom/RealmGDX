class_name M7SeatBuilders
extends RefCounted
## Builders for all 7 M7 Seat-of-Power structure types:
##   manor_house, fortified_manor, motte_and_bailey, stone_keep, hillfort, clan_hall, council_hall
## Every builder honors docs/SCALE.md (H1/H4 >= 32, D1 >= 12x32, S1-S7 17-vox stairs), docs/STYLE_RULES.md,
## zero floating voxels, strict lot containment, and exact capsule standability on 100% of slots.


# ===================================================================== 10. manor_house

const MANOR_HALL := preload("res://world/structures/manor_hall.gd")  # theme-lint: ok (code and slot keys)

static func build_manor_house(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var bx := 6
	var bz := 4
	var ox := 24
	var oz := 14
	var facade := {
		south = ["window", "window", "door", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "plain", "window", "brace_r"],
		east = ["brace_l", "window", "plain", "brace_r"],
	}
	var u_facade := {
		south = ["brace_l", "window", "window", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "plain", "window", "brace_r"],
		east = ["brace_l", "window", "plain", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 40,
		jetty_s = 3,
		upper_facade = u_facade,
		chimney = {side = &"west", breast_half = 6, breast_depth = 7, stack_half = 4, stack_depth = 5, shoulder = 22, above_apex = 8},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"gabled"},
		dormers = [{bay = 1, h = 14}, {bay = 4, h = 14}],
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var u_y := cb._y_up

	# Low stone garden courtyard wall, cobbled drive & noble herb beds in front (lz = 82..118)
	var d0: Dictionary = cb.anchors.doors[0]
	var d_at: Vector3i = d0.at
	var gate_cx: int = d_at.x - st.origin.x
	st.paint_path(gate_cx - 12, oz + bz * 16 + 10, gate_cx + 12, st.lot.z - 1, st.mats.cobble)
	for lx in range(18, 127):
		if lx >= gate_cx - 12 and lx <= gate_cx + 12:
			continue
		var pier := lx == 18 or lx == 126 or lx == gate_cx - 13 or lx == gate_cx + 13
		for y in range(0, 14 if pier else 9):
			st.put_w(st.wp(lx, y, 118), st.stone_id(st.wp(lx, y, 118), st.mats.stone))
	for lz in range(80, 119):
		for lx: int in [18, 126]:
			for y in range(0, 9):
				st.put_w(st.wp(lx, y, lz), st.stone_id(st.wp(lx, y, lz), st.mats.stone))
	# Raised herb & flower garden beds flanking the approach
	for gx0: int in [26, 98]:
		st.fill_stone_box(Vector3i(gx0, 0, 96), Vector3i(gx0 + 18, 3, 110), st.mats.stone)
		for lz in range(97, 110):
			for lx in range(gx0 + 1, gx0 + 18):
				st.put_g(lx, 3, lz, st.mats.soil, 0)
				if (lx + lz) % 3 == 0:
					st.put_g(lx, 4, lz, st.mats.flower if (lx % 2 == 0) else &"herb", 0)
	st.place_op(&"heraldic_banner", Vector3i(gate_cx - 16, 0, 114), {facing = Vector3i(0, 0, 1), height = 44, banner_color = 0})
	st.place_op(&"heraldic_banner", Vector3i(gate_cx + 16, 0, 114), {facing = Vector3i(0, 0, 1), height = 44, banner_color = 0})

	var stair: Dictionary
	if int(st.plan.get("rooms", 0)) >= 1:
		stair = MANOR_HALL.furnish(st, cb, g_y, u_y)  # theme-lint: ok (code and slot keys)
	else:
		stair = _manor_as_before(st, cb, g_y, u_y)  # theme-lint: ok (code and slot keys)
	var solar_x := cb.x0 + 64 if int(st.plan.get("rooms", 0)) >= 1 else cb.x0 + 1

	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"ground", name = &"Manor Great Hall", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"great_hall", &"kitchen"]},
		{id = &"upper", name = &"Noble Solar & Chamber", y = u_y, rect = Rect2i(solar_x, cb.rz0 + 1, cb.x1 - solar_x, cb.rz1 - cb.rz0 - 1), rooms = [&"solar", &"noble_bedchamber"]},
	]
	st.add_slot(&"seat", &"manor_lord_dais", Vector3i(cb.x1 - 24, g_y, cb.z0 + 42), &"ground", &"great_hall", Vector3i(1, 0, 0), &"dais_throne")
	st.add_slot(&"work", &"manor_steward", Vector3i(cb.x0 + 20, g_y, cb.z1 - 12), &"ground", &"great_hall", Vector3i(1, 0, 0))
	if int(st.plan.get("rooms", 0)) >= 1:
		st.add_slot(&"sleep", &"manor_noble_bed", Vector3i(cb.x0 + 67, u_y, cb.rz1 - 21), &"upper", &"noble_bedchamber", Vector3i(1, 0, 0))  # theme-lint: ok (code and slot keys)
		st.add_slot(&"sit", &"manor_solar_desk", Vector3i(cb.x0 + 84, u_y, cb.z0 + 17), &"upper", &"solar", Vector3i(0, 0, -1))  # theme-lint: ok (code and slot keys)
	else:
		st.add_slot(&"sleep", &"manor_noble_bed", Vector3i(cb.x0 + 40, u_y, cb.rz1 - 16), &"upper", &"noble_bedchamber", Vector3i(-1, 0, 0))
		st.add_slot(&"sit", &"manor_solar_desk", Vector3i(cb.x1 - 14, u_y, cb.rz1 - 21), &"upper", &"solar", Vector3i(0, 0, 1))  # theme-lint: ok (code and slot keys)
	st.anchors[&"stair"] = stair


## The hall as journeys begun before the rooms were set out have it: never changed again.
static func _manor_as_before(st: M7StructureBuilder.BuildState, cb: CottageBuilder, g_y: int, u_y: int) -> Dictionary:  # theme-lint: ok (code and slot keys)
	# 17-vox stair along north wall climbing eastward
	var stair := M7StructureBuilder.build_cottage_stair(st, cb, cb.x0 + 18, cb.z0 + 2, 1, &"ground", &"upper", 5)

	# 1F Manor Great Hall: west hearth, banquet trestle table, east dais_throne!
	M7StructureBuilder.interior_hearth(st, cb.x0 + 2, g_y, cb.z0 + 42, Vector3i(1, 0, 0), 34, 6)
	st.place_op(&"dais_throne", Vector3i((cb.x1 - st.origin.x) - 10, g_y - st.origin.y, (cb.z0 - st.origin.z) + 42), {facing = Vector3i(-1, 0, 0)})
	M7StructureBuilder.trestle_table(st, Vector3i(cb.x0 + 28, g_y, cb.z0 + 36), 28, 12, true)
	M7StructureBuilder.wall_banner(st, Vector3i(cb.x1 - 2, g_y + 28, cb.z0 + 42), Vector3i(-1, 0, 0), 4, 15, 0)
	M7StructureBuilder.wall_shield(st, Vector3i(cb.x0 + 2, g_y + 24, cb.z1 - 10), Vector3i(1, 0, 0), int(st.plan.seed))
	M7StructureBuilder.rug(st, cb.x0 + 26, g_y, cb.z0 + 34, 48, 16, 0, 2)
	M7StructureBuilder.hanging_lantern(st, Vector3i(cb.x0 + 50, u_y - 2, cb.z0 + 42), 1)
	M7StructureBuilder.hanging_lantern(st, Vector3i(cb.x0 + 70, u_y - 2, cb.z0 + 42), 1)

	# 2F Noble Solar & Four-Poster Bedchamber!
	st.kit.four_poster(Vector3i(cb.x0 + 6, u_y, cb.rz1 - 30), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 24, 28, int(st.plan.seed))
	var sol_o := Vector3i(cb.x1 - 24, u_y, cb.rz1 - 14)
	M7StructureBuilder.counter(st, sol_o, 20, 9, 12)
	M7StructureBuilder.open_ledger(st, sol_o + Vector3i(3, 12, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	M7StructureBuilder.strongbox(st, Vector3i(cb.x1 - 16, u_y, cb.rz0 + 28))
	M7StructureBuilder.rug(st, cb.x0 + 36, u_y, cb.rz1 - 26, 26, 18, 1, 2)
	M7StructureBuilder.hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.rz0 + cb.rz1) / 2 + 4, cb.wall_top - 1, 1, true)
	return stair


# ===================================================================== 11. fortified_manor

static func build_fortified_manor(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var sg: StringName = st.mats.stone
	var wg: StringName = st.mats.water
	var cx := 76

	# Shallow stone-lined defensive moat around perimeter (y=-3..-1, water at y=-2, air at y=-1!)
	for lz in range(4, 134):
		for lx in range(4, 148):
			var in_moat := lx <= 13 or lx >= 139 or lz <= 13 or lz >= 123
			var on_bridge := lx >= cx - 10 and lx <= cx + 10 and lz >= 118
			if in_moat and not on_bridge:
				st.put_g(lx, -3, lz, st.mats.stone, 0)
				st.put_g(lx, -2, lz, wg, 0 if (lx + lz) % 3 != 0 else 1)
				st.put_w(st.wp(lx, -1, lz), 0)
	# Walkable cobbled stone moat bridge causeway on south (lx = 66..86, lz = 118..139, flush y = -1!)
	st.paint_path(cx - 9, 114, cx + 9, st.lot.z - 1, st.mats.cobble)
	for lz in range(122, 135):
		for sx: int in [cx - 10, cx + 10]:
			for y in range(-3, 7):
				st.put_w(st.wp(sx, y, lz), st.stone_id(st.wp(sx, y, lz), sg))

	# Low crenellated courtyard curtain wall (lx = 16..136, lz = 16..120, h = 24 + merlons to 28)
	for lx in range(16, 137):
		var merlon := posmod(lx - 16, 8) < 4
		for y in range(-2, 29 if merlon else 25):
			st.put_w(st.wp(lx, y, 16), st.stone_id(st.wp(lx, y, 16), sg))
			st.put_w(st.wp(lx, y, 17), st.stone_id(st.wp(lx, y, 17), sg))
			if lx < cx - 9 or lx > cx + 9:
				st.put_w(st.wp(lx, y, 119), st.stone_id(st.wp(lx, y, 119), sg))
				st.put_w(st.wp(lx, y, 120), st.stone_id(st.wp(lx, y, 120), sg))
	for lz in range(16, 121):
		var merlon := posmod(lz - 16, 8) < 4
		for y in range(-2, 29 if merlon else 25):
			for lx: int in [16, 17, 135, 136]:
				st.put_w(st.wp(lx, y, lz), st.stone_id(st.wp(lx, y, lz), sg))

	# Twin mini gatehouse towers flanking the south entrance + overhead stone gate arch strictly >= H1 35!
	M7StructureBuilder.build_square_tower(st, cx - 22, cx - 10, 110, 122, 0, 42, {stone = sg, belfry = false, spire = false, crenels = true, thick = 2})
	M7StructureBuilder.build_square_tower(st, cx + 10, cx + 22, 110, 122, 0, 42, {stone = sg, belfry = false, spire = false, crenels = true, thick = 2})
	for y in range(35, 45):
		for lz in range(113, 120):
			for lx in range(cx - 10, cx + 11):
				var merlon := y <= 41 or posmod(lx, 4) < 2 or lz > 114
				if merlon and (y <= 41 or lz == 119 or lz == 113):
					st.put_w(st.wp(lx, y, lz), st.stone_id(st.wp(lx, y, lz), sg))
	# NE corner defensive watch turret!
	M7StructureBuilder.build_square_tower(st, 118, 136, 16, 34, 0, 56, {stone = sg, belfry = false, spire = false, crenels = true, thick = 2})

	# Inner cobbled courtyard & 5x3 2-storey manor hall (ox = 36, oz = 32 -> x = 36..116, z = 32..80; door bay 2 at cx = 76!)
	st.paint_path(22, 80, 130, 116, st.mats.cobble)
	var bx := 5
	var bz := 3
	var ox := 36
	var oz := 32
	var facade := {
		south = ["window", "window", "door", "window", "window"],
		north = ["brace_l", "window", "plain", "window", "brace_r"],
		west = ["brace_l", "window", "brace_r"],
		east = ["brace_l", "plain", "brace_r"],
	}
	var u_facade := {
		south = ["brace_l", "window", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "brace_r"],
		west = ["brace_l", "window", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 40,
		upper_facade = u_facade,
		chimney = {side = &"west", breast_half = 5, breast_depth = 6, stack_half = 3, stack_depth = 4, shoulder = 20, above_apex = 8},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {},
		dormers = [{bay = 2, h = 14}],
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var u_y := cb._y_up

	st.place_op(&"heraldic_banner", Vector3i(cx - 26, 0, 102), {facing = Vector3i(0, 0, 1), height = 42, banner_color = 0})
	st.place_op(&"heraldic_banner", Vector3i(cx + 26, 0, 102), {facing = Vector3i(0, 0, 1), height = 42, banner_color = 0})

	# 17-vox stair along north wall climbing eastward
	var stair := M7StructureBuilder.build_cottage_stair(st, cb, cb.x0 + 16, cb.z0 + 2, 1, &"ground", &"upper", 5)

	# 1F Great Hall & Armoury: dais_throne on east, weapon_rack on SW, rug!
	st.place_op(&"dais_throne", Vector3i((cb.x1 - st.origin.x) - 10, g_y - st.origin.y, (cb.z1 - st.origin.z) - 15), {facing = Vector3i(-1, 0, 0)})
	st.place_op(&"weapon_rack", Vector3i((cb.x0 - st.origin.x) + 6, g_y - st.origin.y, (cb.z1 - st.origin.z) - 14), {facing = Vector3i(1, 0, 0)})
	M7StructureBuilder.rug(st, cb.x0 + 22, g_y, cb.z1 - 24, 34, 16, 0, 2)
	M7StructureBuilder.hanging_lantern(st, Vector3i((cb.x0 + cb.x1) / 2, u_y - 2, cb.z1 - 15), 1)

	# 2F Noble Solar: bed, strongbox!
	st.kit.bed(Vector3i(cb.x0 + 6, u_y, cb.rz1 - 24), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 16, 22, &"quilt", int(st.plan.seed) + 2)
	M7StructureBuilder.strongbox(st, Vector3i(cb.x1 - 18, u_y, cb.rz1 - 12))
	M7StructureBuilder.hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.rz0 + cb.rz1) / 2 + 4, cb.wall_top - 1, 1, true)

	st.door_world_pos = st.wp(cx, 0, 120)
	st.door_facing = Vector3i(0, 0, 1)
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"courtyard", name = &"Defended Courtyard", y = st.origin.y, rect = Rect2i(st.origin.x + 22, st.origin.z + 84, 108, 28), rooms = [&"yard"]},
		{id = &"ground", name = &"Manor Hall", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"great_hall", &"armoury"]},
		{id = &"upper", name = &"Lord's Solar", y = u_y, rect = Rect2i(cb.x0 + 1, cb.rz0 + 1, cb.x1 - cb.x0 - 1, cb.rz1 - cb.rz0 - 1), rooms = [&"solar", &"noble_bedchamber"]},
	]
	st.add_slot(&"guard", &"fort_manor_gate", st.wp(cx, 0, 104), &"courtyard", &"yard", Vector3i(0, 0, 1))
	st.add_slot(&"seat", &"fort_manor_dais", Vector3i(cb.x1 - 24, g_y, cb.z1 - 15), &"ground", &"great_hall", Vector3i(1, 0, 0), &"dais_throne")
	st.add_slot(&"work", &"fort_manor_armoury", Vector3i(cb.x0 + 18, g_y, cb.z1 - 14), &"ground", &"armoury", Vector3i(-1, 0, 0), &"weapon_rack")
	st.add_slot(&"sleep", &"fort_manor_solar", Vector3i(cb.x0 + 36, u_y, cb.rz1 - 14), &"upper", &"noble_bedchamber", Vector3i(-1, 0, 0))
	st.anchors[&"stair"] = stair


# ===================================================================== 12. motte_and_bailey (tall: true)

static func build_motte_and_bailey(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var cx := 76
	var tg: StringName = st.mats.timber
	var bark_g: StringName = st.mats.bark
	var pg: StringName = st.mats.plank
	var roof_g: StringName = st.mats.roof if str(st.mats.roof) != "drock" else &"shingle"

	# 1. North earthen Motte Mound (lx = 30..122, lz = 6..68, terraced frustum rising to flat crest y = 19 -> stand motte_y = 20!)
	var motte_y := 20
	for y in range(-2, motte_y):
		var inset := int(float(maxi(0, y)) * 0.72)
		var x0 := 30 + inset
		var x1 := 122 - inset
		var z0 := 6 + inset
		var z1 := 68 - inset
		for lz in range(z0, z1 + 1):
			for lx in range(x0, x1 + 1):
				var is_top := y == motte_y - 1 or lx == x0 or lx == x1 or lz == z0 or lz == z1
				st.put_g(lx, y, lz, st.mats.ground if is_top else st.mats.sub)

	# 2. Timber Palisade Ring enclosing south bailey (lx = 10..142, lz = 64..134) + south timber gatehouse!
	st.paint_path(16, 70, 136, 130, st.mats.path)
	st.paint_path(cx - 10, 70, cx + 10, st.lot.z - 1, st.mats.cobble)
	for lx in range(10, 143):
		if lx >= cx - 9 and lx <= cx + 9:
			continue
		var h_p := 20 + posmod(lx, 3)
		for y in range(-1, h_p):
			st.put_g(lx, y, 134, bark_g if y % 2 == 0 else tg, 0)
			if y == 14:
				st.put_g(lx, y, 133, tg, 0)
	for lz in range(52, 135):
		var h_p := 20 + posmod(lz, 3)
		for y in range(-1, h_p):
			st.put_g(10, y, lz, bark_g, 0)
			st.put_g(142, y, lz, bark_g, 0)
	# South timber gatehouse twin bastions & overhead fighting bridge (clear y = 0..35 >= H1 32!)
	for gx0: int in [cx - 17, cx + 10]:
		st.fill_timber_box(Vector3i(gx0, -1, 128), Vector3i(gx0 + 7, 42, 136), true, tg)
	st.fill_timber_box(Vector3i(cx - 14, 36, 129), Vector3i(cx + 14, 42, 135), false, tg)

	# 3. Bailey timber hall on west side (3x2 bays at lx = 16..64, lz = 80..112, door facing south!)
	var bp := st.make_cottage_plan(3, 2, 1.0, {
		south = ["brace_l", "door", "window"],
		north = ["brace_l", "window", "brace_r"],
		west = ["brace_l", "brace_r"],
		east = ["window", "brace_r"],
	}, {plate = 48, entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1}})
	var cb := st.build_cottage_shell(bp, Vector3i(16, 0, 80))
	var bh_y := cb.y0 + 7
	M7StructureBuilder.trestle_table(st, Vector3i(cb.x0 + 8, bh_y, cb.z0 + 8), 22, 10, false)
	st.place_op(&"weapon_rack", Vector3i((cb.x1 - st.origin.x) - 5, bh_y - st.origin.y, (cb.z0 - st.origin.z) + 16), {facing = Vector3i(-1, 0, 0)})
	M7StructureBuilder.hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.z0 + cb.z1) / 2, cb.wall_top - 1, 1, false)
	# East bailey supply yard
	st.place_op(&"practice_dummy", Vector3i(118, 0, 102), {facing = Vector3i(-1, 0, 0)})
	st.kit.barrel(st.wp(126, 0, 86), 4, 11)
	st.kit.crate(st.wp(112, 0, 84), Vector3i(10, 9, 9))

	# 4. Walkable 17-vox timber causeway stair ascending north up the motte mound (y=0 -> y=20, 5 risers x 4, going 5)!
	var stair := M7StructureBuilder.build_stair_z(st, st.origin.x + cx - 8, 17, st.origin.z + 78, st.origin.y, st.origin.y + motte_y, -1, &"bailey", &"motte", 5)

	# 5. Square Timber Keep Tower atop the motte crest (lx = 54..98, lz = 18..52, base y = 20, wall top y = 62 + roof to 94!)
	var tx0 := 54
	var tx1 := 98
	var tz0 := 18
	var tz1 := 52
	var tw_top := motte_y + 42
	for y in range(motte_y - 2, tw_top + 1):
		for lz in range(tz0, tz1 + 1):
			for lx in range(tx0, tx1 + 1):
				var wall := lx <= tx0 + 2 or lx >= tx1 - 2 or lz <= tz0 + 2 or lz >= tz1 - 2
				if y < motte_y:
					st.put_g(lx, y, lz, pg if y == motte_y - 1 else st.mats.found)
				elif wall:
					var post := (lx <= tx0 + 2 or lx >= tx1 - 2) and (lz <= tz0 + 2 or lz >= tz1 - 2)
					st.put_g(lx, y, lz, tg if (post or y >= tw_top - 2 or y <= motte_y + 2) else pg, 0 if post else 1)
	# Wide timber tower south doorway aligned straight with motte stair arrival (lx = 69..83, clear 15x34!)
	for y in range(motte_y, motte_y + 35):
		for lx in range(cx - 7, cx + 8):
			for lz in range(tz1 - 3, tz1 + 2):
				st.put_w(st.wp(lx, y, lz), 0)
	# Overhanging timber fighting gallery & pyramidal roof on motte tower (6-connected!)
	var gal_h := 14
	for y in range(tw_top, tw_top + gal_h):
		for lz in range(tz0 - 2, tz1 + 3):
			for lx in range(tx0 - 2, tx1 + 3):
				var rim := lx <= tx0 - 1 or lx >= tx1 + 1 or lz <= tz0 - 1 or lz >= tz1 + 1
				var slit := y >= tw_top + 5 and y <= tw_top + 9 and (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				if (y == tw_top or rim) and not slit:
					st.put_g(lx, y, lz, tg if y <= tw_top + 1 else pg, 0)
	var roof_b := tw_top + gal_h
	for dy in range(0, 26):
		var inset := dy
		var rx0 := tx0 - 3 + inset
		var rx1 := tx1 + 3 - inset
		var rz0 := tz0 - 3 + inset
		var rz1 := tz1 + 3 - inset
		if rx0 > rx1 or rz0 > rz1:
			break
		for lz in range(rz0, rz1 + 1):
			for lx in range(rx0, rx1 + 1):
				var shell := lx <= rx0 + 1 or lx >= rx1 - 1 or lz <= rz0 + 1 or lz >= rz1 - 1 or dy == 0
				if shell:
					st.put_g(lx, roof_b + dy, lz, roof_g, 0 if dy % 2 == 0 else 1)
	# Motte palisade breastwork flanking tower (grounded on the crest at z=54)
	for lx in range(46, 107):
		if lx < cx - 10 or lx > cx + 10:
			for y in range(motte_y, motte_y + 11):
				st.put_g(lx, y, 54, bark_g, 0)
	# Motte Keep Interior: lord's dais_throne on north wall + banner outside!
	st.place_op(&"dais_throne", Vector3i(cx, motte_y, tz0 + 10), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"heraldic_banner", Vector3i(cx + 22, motte_y, 50), {facing = Vector3i(0, 0, 1), height = 38, banner_color = 0})
	M7StructureBuilder.hanging_lantern(st, st.wp(cx, tw_top - 1, 36), 1)

	st.door_world_pos = st.wp(cx, 0, 134)
	st.door_facing = Vector3i(0, 0, 1)
	st.cutaway_y = st.origin.y + motte_y + 30
	st.floors = [
		{id = &"bailey", name = &"Palisaded Bailey", y = st.origin.y, rect = Rect2i(st.origin.x + 18, st.origin.z + 72, 116, 54), rooms = [&"yard"]},
		{id = &"hall", name = &"Bailey Hall", y = bh_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"great_hall"]},
		{id = &"motte", name = &"Motte Timber Keep", y = st.origin.y + motte_y, rect = Rect2i(st.origin.x + tx0 + 3, st.origin.z + tz0 + 3, tx1 - tx0 - 6, tz1 - tz0 - 6), rooms = [&"tower_level"]},
	]
	st.add_slot(&"guard", &"motte_gatehouse", st.wp(cx, 0, 116), &"bailey", &"yard", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"motte_bailey_hall", Vector3i(cb.x0 + 26, bh_y, cb.z0 + 22), &"hall", &"great_hall", Vector3i(0, 0, -1))
	st.add_slot(&"seat", &"motte_keep_throne", st.wp(cx, motte_y, tz0 + 24), &"motte", &"tower_level", Vector3i(0, 0, -1), &"dais_throne")
	st.anchors[&"stair"] = stair


# ===================================================================== 13. stone_keep (tall: true)

static func build_stone_keep(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var x0 := 24
	var x1 := 112
	var z0 := 18
	var z1 := 98
	var cx := (x0 + x1) / 2
	var g_y_rel := 8
	var u_y_rel := 48
	var roof_y_rel := 96
	var sg: StringName = st.mats.stone
	var fl_g: StringName = &"dflag" if st.pal.groups.has(&"dflag") else st.mats.cobble

	# Massive Norman Keep 4-vox ashlar walls + battered stone plinth + 2 full interior storeys + roof deck!
	for y in range(-4, roof_y_rel + 1):
		var plinth := y <= 10
		var pad := 2 if y <= 4 else (1 if plinth else 0)
		for lz in range(z0 - pad, z1 + pad + 1):
			for lx in range(x0 - pad, x1 + pad + 1):
				var wall := lx <= x0 + 3 or lx >= x1 - 3 or lz <= z0 + 3 or lz >= z1 - 3
				var floor1 := y < g_y_rel
				var floor2 := y == u_y_rel - 1 or y == u_y_rel - 2
				var roof := y == roof_y_rel or y == roof_y_rel - 1
				if wall:
					var p := st.wp(lx, y, lz)
					st.put_w(p, st.stone_id(p, sg))
				elif floor1:
					st.put_g(lx, y, lz, fl_g if y == g_y_rel - 1 else st.mats.found)
				elif floor2 or roof:
					var p := st.wp(lx, y, lz)
					st.put_w(p, st.stone_id(p, sg) if roof else st.pal.pick(st.mats.plank, p.x, p.y, p.z))

	# Mid-wall vertical pilaster buttresses on all 4 facades + tall arrow slits & upper windows!
	for px: int in [x0 + 20, x1 - 24]:
		for y in range(0, roof_y_rel):
			for dx in range(0, 5):
				st.put_w(st.wp(px + dx, y, z0 - 1), st.stone_id(st.wp(px + dx, y, z0 - 1), sg))
				st.put_w(st.wp(px + dx, y, z1 + 1), st.stone_id(st.wp(px + dx, y, z1 + 1), sg))
	for pz: int in [z0 + 22, z1 - 26]:
		for y in range(0, roof_y_rel):
			for dz in range(0, 5):
				st.put_w(st.wp(x0 - 1, y, pz + dz), st.stone_id(st.wp(x0 - 1, y, pz + dz), sg))
				st.put_w(st.wp(x1 + 1, y, pz + dz), st.stone_id(st.wp(x1 + 1, y, pz + dz), sg))
	for slit_x: int in [x0 + 12, x1 - 12]:
		for dy in range(0, 14):
			st.put_g(slit_x, g_y_rel + 14 + dy, z1, &"dark", 0)
			st.put_g(slit_x, g_y_rel + 14 + dy, z1 - 1, &"dark", 0)
			st.put_g(slit_x, u_y_rel + 14 + dy, z1, &"pane" if not bool(st.prof.is_underground) else &"dark", 0)
			st.put_g(slit_x + 1, u_y_rel + 14 + dy, z1, &"pane" if not bool(st.prof.is_underground) else &"dark", 0)

	# Crenellated main battlement parapet (y = 97..106) + 4 dramatic square crenellated corner turrets (to y = 132)!
	for lx in range(x0, x1 + 1):
		var merlon := posmod(lx - x0, 8) < 4
		for dy in range(1, 10 if merlon else 6):
			for lz: int in [z0, z0 + 1, z1 - 1, z1]:
				st.put_w(st.wp(lx, roof_y_rel + dy, lz), st.stone_id(st.wp(lx, roof_y_rel + dy, lz), sg))
	for lz in range(z0, z1 + 1):
		var merlon := posmod(lz - z0, 8) < 4
		for dy in range(1, 10 if merlon else 6):
			for lx: int in [x0, x0 + 1, x1 - 1, x1]:
				st.put_w(st.wp(lx, roof_y_rel + dy, lz), st.stone_id(st.wp(lx, roof_y_rel + dy, lz), sg))
	for tx0: int in [x0 - 2, x1 - 14]:
		for tz0: int in [z0 - 2, z1 - 14]:
			M7StructureBuilder.build_square_tower(st, tx0, tx0 + 16, tz0, tz0 + 16, roof_y_rel - 2, 30, {
				stone = sg, belfry = false, spire = false, crenels = true, thick = 2,
			})
	# Matte heraldic rooftop standard atop SW turret + banners flanking forebuilding!
	st.place_op(&"heraldic_banner", Vector3i(x0 + 6, roof_y_rel + 28, z1 - 6), {facing = Vector3i(0, 0, 1), height = 34, banner_color = 0})
	st.place_op(&"heraldic_banner", Vector3i(x0 + 14, 0, z1 + 16), {facing = Vector3i(0, 0, 1), height = 46, banner_color = 0})
	st.place_op(&"heraldic_banner", Vector3i(x1 - 14, 0, z1 + 16), {facing = Vector3i(0, 0, 1), height = 46, banner_color = 1})

	# Grand arched Norman south portal (cx = 68, clear 16x36) + forebuilding stone entrance stairs (rise 8 = 2 steps of 4!)
	for y in range(g_y_rel, g_y_rel + 37):
		var hw := 8 if y < g_y_rel + 32 else (8 - (y - (g_y_rel + 32)))
		for lx in range(cx - hw, cx + hw + 1):
			for lz in range(z1 - 4, z1 + 4):
				st.put_w(st.wp(lx, y, lz), 0)
	M7StructureBuilder.build_exterior_steps(st, st.origin.x + cx, st.origin.y, st.origin.y + g_y_rel, st.origin.z + z1, 10)
	st.paint_path(cx - 12, z1 + 12, cx + 12, st.lot.z - 1, st.mats.cobble)

	# 17-vox stair along north wall ascending eastward (going = 4 -> run 36, fits 81-wide hall with wide landings!)
	var g_y := st.origin.y + g_y_rel
	var u_y := st.origin.y + u_y_rel
	var stair := M7StructureBuilder.build_boxed_stair(st,
			st.origin.x + x0 + 3, st.origin.x + x1 - 3, st.origin.z + z0 + 3, st.origin.z + z1 - 3,
			st.origin.z + z0 + 3, st.origin.z + z1 - 3,
			g_y, u_y, st.origin.x + x0 + 18, st.origin.z + z0 + 5, 1, &"ground", &"upper", 4)

	# 1F Keep Guardroom, Armoury & Vault
	st.place_op(&"weapon_rack", Vector3i(x1 - 8, g_y_rel, z1 - 24), {facing = Vector3i(-1, 0, 0)})
	M7StructureBuilder.interior_hearth(st, st.origin.x + x0 + 4, g_y, st.origin.z + z1 - 26, Vector3i(1, 0, 0), 34, 6)
	M7StructureBuilder.strongbox(st, st.wp(x1 - 22, g_y_rel, z0 + 26))
	M7StructureBuilder.trestle_table(st, st.wp(x0 + 24, g_y_rel, z1 - 32), 20, 10, false)
	M7StructureBuilder.hanging_lantern(st, st.wp(cx, u_y_rel - 3, z1 - 24), 1)

	# 2F Keep Great Hall: dais_throne on east wall, noble four-poster bed in SW, rug & banners!
	st.place_op(&"dais_throne", Vector3i(x1 - 12, u_y_rel, z1 - 26), {facing = Vector3i(-1, 0, 0)})
	st.kit.four_poster(st.wp(x0 + 6, u_y_rel, z1 - 32), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 22, 26, int(st.plan.seed) + 7)
	M7StructureBuilder.rug(st, st.origin.x + x0 + 32, u_y, st.origin.z + z1 - 32, 34, 14, 0, 2)
	M7StructureBuilder.wall_banner(st, st.wp(x1 - 4, u_y_rel + 30, z1 - 26), Vector3i(-1, 0, 0), 4, 16, 0)
	M7StructureBuilder.wall_shield(st, st.wp(x0 + 4, u_y_rel + 24, z0 + 32), Vector3i(1, 0, 0), int(st.plan.seed) + 1)
	M7StructureBuilder.hanging_lantern(st, st.wp(cx, roof_y_rel - 2, z1 - 26), 1)

	st.door_world_pos = st.wp(cx, g_y_rel, z1)
	st.door_facing = Vector3i(0, 0, 1)
	st.cutaway_y = u_y + 30
	st.floors = [
		{id = &"ground", name = &"Keep Guardroom & Vault", y = g_y, rect = Rect2i(st.origin.x + x0 + 5, st.origin.z + z0 + 5, x1 - x0 - 10, z1 - z0 - 10), rooms = [&"guardroom", &"armoury"]},
		{id = &"upper", name = &"Keep Great Hall", y = u_y, rect = Rect2i(st.origin.x + x0 + 5, st.origin.z + z0 + 5, x1 - x0 - 10, z1 - z0 - 10), rooms = [&"great_hall", &"solar", &"noble_bedchamber"]},
	]
	st.add_slot(&"guard", &"keep_1f_guardroom", st.wp(cx, g_y_rel, z1 - 16), &"ground", &"guardroom", Vector3i(0, 0, 1))
	st.add_slot(&"store", &"keep_1f_vault", st.wp(x1 - 26, g_y_rel, z0 + 38), &"ground", &"armoury", Vector3i(1, 0, 0), &"weapon_rack")
	st.add_slot(&"seat", &"keep_2f_throne", st.wp(x1 - 26, u_y_rel, z1 - 26), &"upper", &"great_hall", Vector3i(1, 0, 0), &"dais_throne")
	st.add_slot(&"sleep", &"keep_2f_lord_bed", st.wp(x0 + 36, u_y_rel, z1 - 18), &"upper", &"noble_bedchamber", Vector3i(-1, 0, 0))
	st.anchors[&"stair"] = stair


# ===================================================================== 14. hillfort

static func build_hillfort(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var cx := 74
	var cz := 70
	var bark_g: StringName = st.mats.bark
	var tg: StringName = st.mats.timber
	var roof_g: StringName = st.mats.roof if str(st.mats.roof) != "drock" else &"straw"

	# 1. Circular earthwork rampart bank (r = 53..66, height 13) + crowned pointed log palisade (r = 58..60, h = 28)!
	for lz in range(4, 138):
		for lx in range(6, 142):
			var d := Vector2(lx - cx, lz - cz).length()
			var in_gate := lx >= cx - 10 and lx <= cx + 10 and lz >= cz + 44
			if in_gate:
				continue
			if d >= 53.0 and d <= 66.0:
				var rh := roundi((1.0 - absf(d - 59.5) / 6.8) * 13.0)
				for y in range(0, maxi(1, rh)):
					st.put_g(lx, y, lz, st.mats.ground if y >= rh - 2 else st.mats.sub)
				if d >= 58.2 and d <= 60.4:
					var ph := 25 + posmod(lx + lz, 4)
					for y in range(maxi(0, rh - 2), ph):
						st.put_g(lx, y, lz, bark_g if y % 2 == 0 else tg, 0)

	# 2. Timber-framed south hillfort gate passage (lx = cx-10..cx+10, lz = 114..136, overhead watch bridge >= H1 35!)
	st.paint_path(cx - 10, cz + 26, cx + 10, st.lot.z - 1, st.mats.path)
	for sx: int in [cx - 13, cx + 11]:
		st.fill_timber_box(Vector3i(sx, -1, 118), Vector3i(sx + 2, 41, 134), true, bark_g)
	st.fill_timber_box(Vector3i(cx - 13, 35, 120), Vector3i(cx + 13, 40, 132), false, tg)

	# 3. Central Chieftain's Roundhouse (centered at rc = (64, 62), wall r = 25.6..28.2, wall h = 40 -> H1 >= 34!)
	var rcx := 64
	var rcz := 62
	var rw_h := 40
	for lz in range(rcz - 30, rcz + 31):
		for lx in range(rcx - 30, rcx + 31):
			var d := Vector2(lx - rcx, lz - rcz).length()
			if d <= 26.5:
				st.put_g(lx, -1, lz, st.mats.path if d < 24.0 else st.mats.cobble)
			if d >= 25.6 and d <= 28.2:
				var in_door := lx >= rcx - 8 and lx <= rcx + 8 and lz >= rcz + 20
				for y in range(-2, rw_h + 1):
					if in_door and y >= 0 and y <= 33:
						continue
					var is_plinth := y <= 6
					var is_post := posmod(roundi(atan2(lz - rcz, lx - rcx) * 12.0), 3) == 0
					if is_plinth:
						st.put_w(st.wp(lx, y, lz), st.stone_id(st.wp(lx, y, lz), st.mats.stone))
					else:
						st.put_g(lx, y, lz, tg if (is_post or y >= rw_h - 2) else st.mats.plaster, 0)
	# Carved timber roundhouse doorway jambs
	for sx: int in [rcx - 9, rcx + 9]:
		st.fill_timber_box(Vector3i(sx, 0, rcz + 23), Vector3i(sx, 35, rcz + 29), true, tg)
	# Tall conical thatched/turf roundhouse roof (y = 39..72, 6-connected 2-vox thick shell!)
	for dy in range(0, 34):
		var r_out := maxf(1.5, 33.0 - float(dy) * 0.96)
		var r_in := maxf(0.0, r_out - 2.6)
		if dy <= 1:
			r_in = 25.6
		var ri := ceili(r_out)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var d := Vector2(dx, dz).length()
				if d <= r_out and (d >= r_in or dy >= 31):
					st.put_g(rcx + dx, rw_h - 1 + dy, rcz + dz, roof_g, 0 if dy % 4 != 0 else 1)

	# Roundhouse interior: central_hearth firepit, chieftain's dais_throne & grounded tie-beam lantern!
	# in the middle of the house where it is laid out for use: nearer the door it left 0.5 m to go round
	st.place_op(&"central_hearth", Vector3i(rcx, 0, rcz + (4 if int(st.plan.get("rooms", 0)) >= 1 else 9)), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"dais_throne", Vector3i(rcx, 0, rcz - 16), {facing = Vector3i(0, 0, 1)})
	st.fill_timber_box(Vector3i(rcx - 23, rw_h - 1, rcz + 14), Vector3i(rcx + 23, rw_h, rcz + 16), false, tg)
	M7StructureBuilder.hanging_lantern(st, st.wp(rcx - 19, rw_h - 2, rcz + 15), 0)

	# Flanking east yard storage props & clan banner
	st.place_op(&"heraldic_banner", Vector3i(104, 0, 96), {facing = Vector3i(0, 0, 1), height = 44, banner_color = 1})
	st.place_op(&"weapon_rack", Vector3i(106, 0, 62), {facing = Vector3i(-1, 0, 0)})
	st.kit.barrel(st.wp(108, 0, 46), 4, 11)
	st.kit.crate(st.wp(98, 0, 44), Vector3i(10, 9, 9))

	st.door_world_pos = st.wp(cx, 0, 126)
	st.door_facing = Vector3i(0, 0, 1)
	st.cutaway_y = st.origin.y + 30
	st.floors = [
		{id = &"ground", name = &"Ringwork Compound", y = st.origin.y, rect = Rect2i(st.origin.x + 26, st.origin.z + 26, 94, 88), rooms = [&"great_hall", &"yard"]},
	]
	st.add_slot(&"seat", &"hillfort_chieftain", st.wp(rcx, 0, rcz - 3), &"ground", &"great_hall", Vector3i(0, 0, -1), &"dais_throne")
	st.add_slot(&"work", &"hillfort_hearth", st.wp(rcx - 18, 0, rcz + 7), &"ground", &"great_hall", Vector3i(1, 0, 0), &"central_hearth")
	st.add_slot(&"guard", &"hillfort_gate_guard", st.wp(cx, 0, 112), &"ground", &"yard", Vector3i(0, 0, 1))


# ===================================================================== 15. clan_hall

static func build_clan_hall(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var bx := 7
	var bz := 3
	var ox := 20
	var oz := 24
	var facade := {
		south = ["brace_l", "plain", "window", "door", "window", "plain", "brace_r"],
		north = ["brace_l", "plain", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "plain", "brace_r"],
		east = ["brace_l", "plain", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 1.0, facade, {
		plate = 50,
		pitch = 1.22,
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"gabled"},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var d0: Dictionary = cb.anchors.doors[0]
	var d_at: Vector3i = d0.at
	st.paint_path(d_at.x - st.origin.x - 10, oz + bz * 16 + 10, d_at.x - st.origin.x + 10, st.lot.z - 1)

	# Iconic crossed timber beast-head gable finials rising solidly from BOTH west & east roof peaks!
	var apex_y := (cb.wall_top - st.origin.y) + roundi(float(bz * 8 + bp.eave) * bp.pitch) - 2
	var cz_hall := oz + bz * 8
	for gx: int in [ox - 4, ox + bx * 16 + 4]:
		for k in range(0, 13):
			var fy := mini(apex_y + k, st.lot.y - 3)
			st.put_g(gx, fy, cz_hall - k / 2, st.mats.timber, 0)
			st.put_g(gx, fy, cz_hall - k / 2 - 1, st.mats.timber, 1)
			st.put_g(gx, fy, cz_hall + k / 2, st.mats.timber, 0)
			st.put_g(gx, fy, cz_hall + k / 2 + 1, st.mats.timber, 1)
			if k == 12:
				st.put_g(gx, fy + 1, cz_hall - 6, &"gold", 1)
				st.put_g(gx, fy + 1, cz_hall + 6, &"gold", 1)

	# Flanking clan banners outside grand entrance porch
	st.place_op(&"heraldic_banner", Vector3i(ox + 34, 0, oz + bz * 16 + 18), {facing = Vector3i(0, 0, 1), height = 44, banner_color = 0})
	st.place_op(&"heraldic_banner", Vector3i(ox + 78, 0, oz + bz * 16 + 18), {facing = Vector3i(0, 0, 1), height = 44, banner_color = 2})

	# Interior Great Mead Hall: central_hearth firepit, chieftain's dais_throne at east end, feast tables & guest alcove!
	var h_cz := (cb.z0 + cb.z1) / 2
	st.place_op(&"central_hearth", Vector3i((cb.x0 + cb.x1) / 2 - st.origin.x, g_y - st.origin.y, h_cz - st.origin.z), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"dais_throne", Vector3i((cb.x1 - st.origin.x) - 10, g_y - st.origin.y, h_cz - st.origin.z), {facing = Vector3i(-1, 0, 0)})
	M7StructureBuilder.trestle_table(st, Vector3i(cb.x0 + 18, g_y, h_cz - 6), 24, 12, true)
	st.kit.bed(Vector3i(cb.x0 + 4, g_y, cb.z0 + 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 16, 18, &"quilt", int(st.plan.seed))
	st.kit.barrel(Vector3i(cb.x0 + 8, g_y, cb.z1 - 10), 4, 11)
	st.kit.barrel(Vector3i(cb.x0 + 16, g_y, cb.z1 - 10), 4, 11)
	# Trophy shields & clan banners lining hall walls!
	for sx: int in [cb.x0 + 28, cb.x0 + 56, cb.x0 + 84]:
		M7StructureBuilder.wall_shield(st, Vector3i(sx, g_y + 24, cb.z0 + 2), Vector3i(0, 0, 1), int(st.plan.seed) + sx)
	M7StructureBuilder.wall_banner(st, Vector3i(cb.x1 - 2, g_y + 30, h_cz), Vector3i(-1, 0, 0), 4, 16, 0)
	M7StructureBuilder.hanging_lantern_beam(st, cb, cb.x0 + 36, h_cz, cb.wall_top - 1, 1, false)
	M7StructureBuilder.hanging_lantern_beam(st, cb, cb.x0 + 86, h_cz, cb.wall_top - 1, 1, false)

	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 32
	st.floors = [
		{id = &"ground", name = &"Great Mead Hall", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"great_hall", &"bedchamber"]},
	]
	st.add_slot(&"seat", &"clanhall_chieftain", Vector3i(cb.x1 - 24, g_y, h_cz), &"ground", &"great_hall", Vector3i(1, 0, 0), &"dais_throne")
	st.add_slot(&"work", &"clanhall_hearth", Vector3i((cb.x0 + cb.x1) / 2, g_y, h_cz + 14), &"ground", &"great_hall", Vector3i(0, 0, -1), &"central_hearth")
	st.add_slot(&"sit", &"clanhall_feast_bench", Vector3i(cb.x0 + 30, g_y, h_cz + 14), &"ground", &"great_hall", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"clanhall_guest_bed", Vector3i(cb.x0 + 26, g_y, cb.z0 + 8), &"ground", &"bedchamber", Vector3i(-1, 0, 0))


# ===================================================================== 16. council_hall (tall: true)

static func build_council_hall(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var bx := 6
	var bz := 4
	var ox := 44
	var oz := 18
	var facade := {
		south = ["window", "window", "door", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "plain", "plain", "brace_r"],
		east = ["brace_l", "window", "window", "brace_r"],
	}
	var u_facade := {
		south = ["brace_l", "window", "window", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "plain", "plain", "brace_r"],
		east = ["brace_l", "window", "window", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 40,
		upper_facade = u_facade,
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		dormers = [{bay = 1, h = 14}, {bay = 4, h = 14}],
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var u_y := cb._y_up

	# Grand Pillared South Stone Arcade Loggia (lz = 82..102, arch_top_rel=46 -> H1 >= 34 over entry steps!)
	M7StructureBuilder.build_stone_arcade(st, ox, ox + bx * 16, oz + bz * 16 + 1, oz + bz * 16 + 20, 0, 46, 4)
	var d0: Dictionary = cb.anchors.doors[0]
	var d_at: Vector3i = d0.at
	for y in range(g_y, g_y + 34):
		for x in range(d_at.x - 6, d_at.x + 7):
			for z in range(cb.z1 - 1, cb.z1 + 14):
				st.put_w(Vector3i(x, y, z), 0)
	M7StructureBuilder.build_exterior_steps(st, d_at.x, st.origin.y, g_y, cb.z1, 7)
	st.paint_path(ox - 6, oz + bz * 16 + 20, ox + bx * 16 + 4, st.lot.z - 1, st.mats.cobble)

	# Soaring Attached West Civic Bell Tower with belfry arches, bronze bell & pitched spire!
	var roof_g: StringName = st.mats.roof if str(st.mats.roof) != "drock" else &"slate"
	M7StructureBuilder.build_square_tower(st, 14, 44, 34, 64, 0, 112, {
		stone = st.mats.stone, roof = roof_g, belfry = true, spire = true, spire_h = 40, cross_finial = false, finial_group = &"gold",
	})

	# Election candidate banners along arcade + civic proclamation board on plaza (STRUCTURES.md M7 council votes!)
	st.place_op(&"notice_board", Vector3i(26, 0, 114), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"heraldic_banner", Vector3i(62, 0, 114), {facing = Vector3i(0, 0, 1), height = 46, banner_color = 0})
	st.place_op(&"heraldic_banner", Vector3i(92, 0, 114), {facing = Vector3i(0, 0, 1), height = 46, banner_color = 1})
	st.place_op(&"heraldic_banner", Vector3i(124, 0, 114), {facing = Vector3i(0, 0, 1), height = 46, banner_color = 2})

	# 17-vox stair along north wall ascending eastward
	var stair := M7StructureBuilder.build_cottage_stair(st, cb, cb.x0 + 18, cb.z0 + 2, 1, &"ground", &"upper", 5)

	# 1F Civic Registry, Treasury & Petition Hall
	var cnt_o := Vector3i(cb.x1 - 28, g_y, cb.z1 - 14)
	M7StructureBuilder.counter(st, cnt_o, 24, 10, 12)
	M7StructureBuilder.open_ledger(st, cnt_o + Vector3i(2, 12, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	M7StructureBuilder.scales6(st, cnt_o + Vector3i(14, 12, 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	M7StructureBuilder.strongbox(st, Vector3i(cb.x1 - 16, g_y, cb.z0 + 24))
	M7StructureBuilder.pew(st, Vector3i(cb.x0 + 8, g_y, cb.z1 - 16), 24, 5)
	M7StructureBuilder.rug(st, cb.x0 + 28, g_y, cb.z0 + 34, 38, 18, 1, 2)
	M7StructureBuilder.hanging_lantern(st, Vector3i(cb.x0 + 48, u_y - 2, cb.z0 + 42), 1)

	# 2F Grand Council Chamber: voting urn council_table, speaker's high seat, law shelves & banners!
	st.place_op(&"council_table", Vector3i((cb.x0 - st.origin.x) + 46, u_y - st.origin.y, (cb.rz1 - st.origin.z) - 20), {facing = Vector3i(0, 0, 1)})
	M7StructureBuilder.stocked_shelf(st, Vector3i(cb.x0 + 4, u_y, cb.rz1 - 28), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), 22, 28, int(st.plan.seed) + 11, [&"books", &"scroll", &"candle"])
	M7StructureBuilder.wall_banner(st, Vector3i(cb.x1 - 2, u_y + 28, cb.rz0 + 40), Vector3i(-1, 0, 0), 4, 15, 1)
	M7StructureBuilder.hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.rz0 + cb.rz1) / 2 + 4, cb.wall_top - 1, 1, true)

	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = u_y + 30
	st.floors = [
		{id = &"ground", name = &"Civic Hall & Treasury", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"great_hall", &"counting_room", &"treasury_vault"]},
		{id = &"upper", name = &"Grand Council Chamber", y = u_y, rect = Rect2i(cb.x0 + 1, cb.rz0 + 1, cb.x1 - cb.x0 - 1, cb.rz1 - cb.rz0 - 1), rooms = [&"council_chamber", &"library"]},
	]
	st.add_slot(&"work", &"council_treasurer", cnt_o + Vector3i(12, 0, -7), &"ground", &"counting_room", Vector3i(0, 0, 1))
	st.add_slot(&"guard", &"council_arcade_guard", st.wp(ox + 16, 0, oz + bz * 16 + 10), &"ground", &"guardroom", Vector3i(0, 0, 1))
	st.add_slot(&"council", &"council_voting_table", Vector3i(cb.x0 + 68, u_y, cb.rz1 - 20), &"upper", &"council_chamber", Vector3i(-1, 0, 0), &"council_table")
	st.add_slot(&"seat", &"council_speaker_seat", Vector3i(cb.x0 + 26, u_y, cb.rz1 - 20), &"upper", &"council_chamber", Vector3i(1, 0, 0))
	st.anchors[&"stair"] = stair
