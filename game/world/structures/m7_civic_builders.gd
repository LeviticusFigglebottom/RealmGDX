class_name M7CivicBuilders
extends RefCounted
## Builders for the 9 non-seat M7 structure types:
##   toll_house, moot_hall, courthouse, gaol, barracks, bakery, guildhall, temple, execution_scaffold
## Every builder honors docs/SCALE.md (H1/H4 >= 32, D1 >= 12x32, S1-S7 17-vox stairs), docs/STYLE_RULES.md,
## zero floating voxels, strict lot containment, exact capsule standability on 100% of slots, and
## strict `dark_anchors` gore isolation (off/low/full) on `execution_scaffold`.


# ===================================================================== 1. toll_house

static func build_toll_house(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var bx := 3
	var bz := 3
	var ox := 10
	var oz := 22
	var facade := {
		south = ["brace_l", "door", "window"],
		north = ["brace_l", "window", "brace_r"],
		west = ["brace_l", "plain", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 1.0, facade, {
		plate = 46,
		chimney = {side = &"west", breast_half = 5, breast_depth = 6, stack_half = 3, stack_depth = 4, shoulder = 18, above_apex = 8},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"hood"},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7

	# Cobbled royal highway running N-S on east side of the toll house (lx = 68..112)
	st.paint_path(68, 0, 112, st.lot.z - 1, st.mats.cobble)
	st.paint_path(ox + 16, oz + bz * 16 + 12, 74, st.lot.z - 6)
	# Roadside stone kerb borders
	for lz in range(4, st.lot.z - 4, 2):
		st.put_g(67, 0, lz, st.mats.stone)
		st.put_g(113, 0, lz, st.mats.stone)

	# Counterweighted striped toll barrier raised OPEN across road (H4 >= 35 clear underneath!)
	st.place_op(&"toll_bar", Vector3i(72, 0, 56), {facing = Vector3i(0, 0, 1), span = 34})
	st.place_op(&"notice_board", Vector3i(102, 0, 86), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"heraldic_banner", Vector3i(64, 0, 86), {facing = Vector3i(0, 0, 1), height = 42, banner_color = 0})

	# Cozy toll-keeper interior: west hearth, east toll ledger counter, strongbox & lantern
	M7StructureBuilder.interior_hearth(st, cb.x0 + 2, g_y, cb.z0 + 20, Vector3i(1, 0, 0), 34, 5)
	var desk_o := Vector3i(cb.x1 - 11, g_y, cb.z0 + 10)
	M7StructureBuilder.counter(st, desk_o, 9, 20, 12)
	M7StructureBuilder.open_ledger(st, desk_o + Vector3i(7, 12, 2), Vector3i(0, 0, 1), Vector3i(-1, 0, 0))
	M7StructureBuilder.strongbox(st, Vector3i(cb.x0 + 16, g_y, cb.z0 + 3))
	M7StructureBuilder.rug(st, cb.x0 + 14, g_y, cb.z0 + 16, 18, 16, 0, 2)
	M7StructureBuilder.hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.z0 + cb.z1) / 2, cb.wall_top - 1, 1, false)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"ground", name = &"Toll Lodge", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"counting_room", &"hearth_room"]},
		{id = &"road", name = &"Toll Highway", y = st.origin.y, rect = Rect2i(st.origin.x + 68, st.origin.z + 8, 44, st.lot.z - 16), rooms = [&"yard"]},
	]
	st.add_slot(&"work", &"toll_collector", Vector3i(cb.x0 + 26, g_y, cb.z0 + 22), &"ground", &"counting_room", Vector3i(1, 0, 0))
	st.add_slot(&"guard", &"toll_gate_guard", st.wp(90, 0, 72), &"road", &"yard", Vector3i(0, 0, 1), &"toll_bar")
	st.add_slot(&"sit", &"toll_hearth_bench", Vector3i(cb.x0 + 20, g_y, cb.z0 + 30), &"ground", &"hearth_room", Vector3i(-1, 0, 0))


# ===================================================================== 2. bakery

static func build_bakery(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var bx := 4
	var bz := 3
	var ox := 26
	var oz := 22
	var facade := {
		south = ["window", "door", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "brace_r"],
		west = ["brace_l", "window", "brace_r"],
		east = ["brace_l", "plain", "brace_r"],
	}
	var u_facade := {
		south = ["brace_l", "window", "window", "brace_r"],
		north = ["brace_l", "plain", "window", "brace_r"],
		west = ["brace_l", "window", "brace_r"],
		east = ["brace_l", "plain", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 40,
		jetty_s = 3,
		upper_facade = u_facade,
		chimney = {side = &"east", breast_half = 6, breast_depth = 7, stack_half = 4, stack_depth = 5, shoulder = 22, above_apex = 8},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"hood"},
		dormers = [{bay = 2, h = 14}],
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var u_y := cb._y_up
	st.paint_path(ox + 16, oz + bz * 16 + 12, ox + 42, st.lot.z - 1)

	# Striped bakery awning over east shopfront window (bottom >= y0 + 34 -> strictly >= H4 32!)
	M7StructureBuilder.shop_awning(st, cb.x0 + 34, cb.x1 - 2, cb.z1 + 1, cb.y0 + 40, 7, &"rpaint", &"linen")
	# Standing guild/bakery trade sign on SW yard (plaque bottom at y+33 >= H4!)
	st.place_op(&"guild_sign", Vector3i(12, 0, 74), {facing = Vector3i(0, 0, 1)})

	# 17-vox open-balustrade stair along north wall (going=4 fits 4-bay room cleanly with wide landings!)
	var stair := M7StructureBuilder.build_cottage_stair(st, cb, cb.x0 + 15, cb.z0 + 2, 1, &"ground", &"upper", 4)

	# Signature M7Ops.brick_oven (`st.oven`) built flush against east wall aligned with exterior brick chimney!
	var oven_lx := (cb.x1 - st.origin.x) - 8
	var oven_lz := (cb.z1 - st.origin.z) - 14
	st.place_op(&"brick_oven", Vector3i(oven_lx, g_y - st.origin.y, oven_lz), {facing = Vector3i(-1, 0, 0), flue_top = 34})
	# Signature M7Ops.bread_rack stocked with golden loaves along west wall south of stair foot!
	var rack_lx := (cb.x0 - st.origin.x) + 5
	var rack_lz := (cb.z1 - st.origin.z) - 15
	st.place_op(&"bread_rack", Vector3i(rack_lx, g_y - st.origin.y, rack_lz), {facing = Vector3i(1, 0, 0)})
	M7StructureBuilder.rug(st, cb.x0 + 18, g_y, cb.z1 - 22, 20, 14, 2, 0)
	M7StructureBuilder.hanging_lantern(st, Vector3i((cb.x0 + cb.x1) / 2, u_y - 2, cb.z1 - 14), 1)

	# 2F baker's living quarters: quilt bed in SW, storage chest & flour barrel, lantern beam
	st.kit.bed(Vector3i(cb.x0 + 3, u_y, cb.rz1 - 21), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 14, 19, &"quilt", int(st.plan.seed))
	st.kit.chest(Vector3i(cb.x1 - 18, u_y, cb.rz1 - 11), Vector3i(1, 0, 0), Vector3i(0, 0, -1), false)
	st.kit.barrel(Vector3i(cb.x0 + 23, u_y, cb.rz1 - 7), 4, 10)
	M7StructureBuilder.hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.rz0 + cb.rz1) / 2 + 4, cb.wall_top - 1, 1, true)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"ground", name = &"Bakehouse", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"kitchen", &"shopfront"]},
		{id = &"upper", name = &"Baker's Loft", y = u_y, rect = Rect2i(cb.x0 + 1, cb.rz0 + 1, cb.x1 - cb.x0 - 1, cb.rz1 - cb.rz0 - 1), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"work", &"bakery_oven_station", Vector3i(cb.x1 - 22, g_y, cb.z1 - 14), &"ground", &"kitchen", Vector3i(1, 0, 0), &"brick_oven")
	st.add_slot(&"shop", &"bakery_bread_counter", Vector3i(cb.x0 + 18, g_y, cb.z1 - 22), &"ground", &"shopfront", Vector3i(-1, 0, 0), &"bread_rack")
	st.add_slot(&"sleep", &"bakery_bedchamber", Vector3i(cb.x0 + 34, u_y, cb.rz1 - 16), &"upper", &"bedchamber", Vector3i(-1, 0, 0))
	st.anchors[&"stair"] = stair


# ===================================================================== 3. execution_scaffold (dark: true)

static func build_execution_scaffold(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	# Cobbled urban justice square
	st.paint_path(6, 6, st.lot.x - 7, st.lot.z - 7, st.mats.cobble)

	# Heavy timber scaffold platform (lx = 22..82, lz = 18..66, solid deck top at y = 11 -> stand_y = y0 + 12)
	var px0 := 22
	var px1 := 82
	var pz0 := 18
	var pz1 := 66
	var deck_y := 12
	# Grounded heavy oak pier posts & cross-braced undercarriage (0 floaters!)
	for px: int in [px0, (px0 + px1) / 2, px1 - 2]:
		for pz: int in [pz0, (pz0 + pz1) / 2, pz1 - 2]:
			st.fill_timber_box(Vector3i(px, -2, pz), Vector3i(px + 2, deck_y - 1, pz + 2), true)
	# Perimeter beam skirt & solid plank deck (y = 9..11)
	st.fill_timber_box(Vector3i(px0, deck_y - 3, pz0), Vector3i(px1, deck_y - 2, pz1), false)
	for lz in range(pz0, pz1 + 1):
		for lx in range(px0, px1 + 1):
			st.put_g(lx, deck_y - 1, lz, st.mats.plank, 0 if posmod(lx, 4) == 0 else 1)

	# Open timber safety balustrade around deck edges (leaving south stair arrival lx = 44..60 open!)
	for lx in range(px0, px1 + 1):
		var post := posmod(lx - px0, 10) == 0 or lx == px0 or lx == px1
		for y in range(deck_y, deck_y + (14 if post else 13)):
			if post or y == deck_y + 6 or y == deck_y + 12:
				st.put_g(lx, y, pz0, st.mats.timber, 0)
				if lx < 43 or lx > 61:
					st.put_g(lx, y, pz1, st.mats.timber, 0)
	for lz in range(pz0, pz1 + 1):
		var post := posmod(lz - pz0, 10) == 0 or lz == pz0 or lz == pz1
		for y in range(deck_y, deck_y + (14 if post else 13)):
			if post or y == deck_y + 6 or y == deck_y + 12:
				st.put_g(px0, y, lz, st.mats.timber, 0)
				st.put_g(px1, y, lz, st.mats.timber, 0)

	# Walkable 17-vox south timber staircase ascending from plaza (y0) up to scaffold deck (y0 + 12)!
	var stair := M7StructureBuilder.build_stair_z(st, st.origin.x + 44, 17, st.origin.z + 76, st.origin.y, st.origin.y + deck_y, -1, &"ground", &"platform", 5)

	# Signature M7Ops.scaffold_block with paint_stain = false so `_apply_gore_dressing` strictly owns
	# `off` (seep only) / `low` (stain only) / `full` (gore + stain) strictly inside declared `dark_anchors`!
	st.place_op(&"scaffold_block", Vector3i(52, deck_y, 34), {facing = Vector3i(0, 0, 1), paint_stain = false})
	st.register_dark_anchor(&"scaffold_floor_stain", &"floor_stain",
			Vector3i(45, deck_y - 1, 27), Vector3i(59, deck_y - 1, 41), Vector3i(52, deck_y - 1, 34))
	st.register_dark_anchor(&"scaffold_block_stain", &"block_stain",
			Vector3i(49, deck_y + 8, 31), Vector3i(55, deck_y + 9, 37), Vector3i(52, deck_y + 9, 34))

	# Proclamation warrant board & dark crimson heraldic standard flanking the approach
	st.place_op(&"notice_board", Vector3i(24, 0, 84), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"heraldic_banner", Vector3i(82, 0, 84), {facing = Vector3i(0, 0, 1), height = 42, banner_color = 0})
	M7StructureBuilder.street_lantern_post(st, 14, 0, 44, Vector3i(1, 0, 0), false)

	st.door_world_pos = st.wp(52, 0, 82)
	st.door_facing = Vector3i(0, 0, 1)
	st.cutaway_y = st.origin.y + 46
	st.floors = [
		{id = &"ground", name = &"Crowd Square", y = st.origin.y, rect = Rect2i(st.origin.x + 10, st.origin.z + 70, st.lot.x - 20, 28), rooms = [&"yard"]},
		{id = &"platform", name = &"Scaffold Deck", y = st.origin.y + deck_y, rect = Rect2i(st.origin.x + px0 + 2, st.origin.z + pz0 + 2, px1 - px0 - 4, pz1 - pz0 - 4), rooms = [&"yard"]},
	]
	st.add_slot(&"work", &"scaffold_executioner", st.wp(52, deck_y, 50), &"platform", &"yard", Vector3i(0, 0, -1), &"scaffold_block")
	st.add_slot(&"guard", &"scaffold_guard", st.wp(48, 0, 92), &"ground", &"yard", Vector3i(0, 0, 1))
	st.anchors[&"stair"] = stair


# ===================================================================== 4. moot_hall

static func build_moot_hall(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var bx := 5
	var bz := 3
	var ox := 26
	var oz := 18
	var facade := {
		south = ["window", "window", "door", "window", "window"],
		north = ["brace_l", "window", "plain", "window", "brace_r"],
		west = ["brace_l", "window", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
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
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		dormers = [{bay = 1, h = 14}, {bay = 3, h = 14}],
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var u_y := cb._y_up

	# Ground-floor open stone arcade loggia across south front (lz = 66..86, arch_top_rel=46 -> H1 >= 34 over steps!)
	M7StructureBuilder.build_stone_arcade(st, ox, ox + bx * 16, oz + bz * 16 + 1, oz + bz * 16 + 20, 0, 46, 3)
	st.paint_path(ox - 4, oz + bz * 16 + 20, ox + bx * 16 + 4, st.lot.z - 1, st.mats.cobble)
	# Re-carve clean doorway passage & steps inside arcade so arcade slab never blocks entry!
	var d0: Dictionary = cb.anchors.doors[0]
	for y in range(g_y, g_y + 34):
		for x in range((d0.at as Vector3i).x - 6, (d0.at as Vector3i).x + 7):
			for z in range(cb.z1 - 1, cb.z1 + 14):
				st.put_w(Vector3i(x, y, z), 0)
	M7StructureBuilder.build_exterior_steps(st, d0.at.x, st.origin.y, g_y, cb.z1, 7)

	# Rooftop civic bell-cote perched cleanly on the central roof ridge!
	var ridge_y := (cb.wall_top - st.origin.y) + roundi(float(bz * 8 + bp.eave) * bp.pitch) - 7
	st.place_op(&"bell_cote", Vector3i(ox + bx * 8, mini(ridge_y, st.lot.y - 38), oz + bz * 8), {facing = Vector3i(0, 0, 1)})
	# Flanking proclamation board & civic banner on front plaza
	st.place_op(&"notice_board", Vector3i(18, 0, 98), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"heraldic_banner", Vector3i(114, 0, 98), {facing = Vector3i(0, 0, 1), height = 44, banner_color = 1})

	# 17-vox stair along north wall climbing eastward
	var stair := M7StructureBuilder.build_cottage_stair(st, cb, cb.x0 + 16, cb.z0 + 2, 1, &"ground", &"upper", 5)

	# 1F civic registry & public assembly bench
	var desk_o := Vector3i(cb.x1 - 24, g_y, cb.z1 - 12)
	M7StructureBuilder.counter(st, desk_o, 22, 9, 12)
	M7StructureBuilder.open_ledger(st, desk_o + Vector3i(2, 12, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	M7StructureBuilder.scales6(st, desk_o + Vector3i(13, 12, 3), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	M7StructureBuilder.pew(st, Vector3i(cb.x0 + 6, g_y, cb.z1 - 14), 22, 5)
	M7StructureBuilder.rug(st, cb.x0 + 28, g_y, cb.z1 - 24, 24, 18, 1, 2)
	M7StructureBuilder.hanging_lantern(st, Vector3i((cb.x0 + cb.x1) / 2, u_y - 2, (cb.z0 + cb.z1) / 2 + 6), 1)

	# 2F moot council chamber with voting urn council_table & civic tapestries!
	st.place_op(&"council_table", Vector3i((cb.x0 - st.origin.x) + 32, u_y - st.origin.y, (cb.rz1 - st.origin.z) - 14), {facing = Vector3i(0, 0, 1)})
	M7StructureBuilder.wall_banner(st, Vector3i(cb.x1 - 2, u_y + 28, (cb.rz0 + cb.rz1) / 2 + 4), Vector3i(-1, 0, 0), 4, 15, 1)
	M7StructureBuilder.hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.rz0 + cb.rz1) / 2 + 4, cb.wall_top - 1, 1, true)

	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"ground", name = &"Moot Registry", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"great_hall", &"counting_room"]},
		{id = &"upper", name = &"Assembly Hall", y = u_y, rect = Rect2i(cb.x0 + 1, cb.rz0 + 1, cb.x1 - cb.x0 - 1, cb.rz1 - cb.rz0 - 1), rooms = [&"council_chamber"]},
	]
	st.add_slot(&"work", &"moot_clerk_desk", desk_o + Vector3i(10, 0, -7), &"ground", &"counting_room", Vector3i(0, 0, 1))
	st.add_slot(&"sit", &"moot_assembly_bench", Vector3i(cb.x0 + 16, g_y, cb.z1 - 22), &"ground", &"great_hall", Vector3i(0, 0, 1))
	st.add_slot(&"council", &"moot_council_table", Vector3i(cb.x0 + 54, u_y, cb.rz1 - 14), &"upper", &"council_chamber", Vector3i(-1, 0, 0), &"council_table")
	st.anchors[&"stair"] = stair


# ===================================================================== 5. courthouse

static func build_courthouse(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var bx := 6
	var bz := 4
	var ox := 22
	var oz := 18
	var facade := {
		south = ["window", "window", "door", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "window", "window", "brace_r"],
		east = ["brace_l", "plain", "plain", "brace_r"],
	}
	var u_facade := {
		south = ["brace_l", "window", "plain", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "window", "plain", "brace_r"],
		east = ["brace_l", "window", "plain", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 40,
		upper_facade = u_facade,
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"gabled"},
		dormers = [{bay = 1, h = 14}, {bay = 4, h = 14}],
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz), &"stone" if st.prof.is_underground else st.prof.wall_mode)
	var g_y := cb.y0 + 7
	var u_y := cb._y_up
	st.paint_path(ox + 16, oz + bz * 16 + 12, ox + bx * 16 - 16, st.lot.z - 1, st.mats.cobble)

	# Exterior civic justice props: wooden stocks on SW plaza + flanking heraldic banners
	st.place_op(&"stocks", Vector3i(32, 0, 102), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"heraldic_banner", Vector3i(20, 0, 96), {facing = Vector3i(0, 0, 1), height = 44, banner_color = 0})
	st.place_op(&"heraldic_banner", Vector3i(120, 0, 96), {facing = Vector3i(0, 0, 1), height = 44, banner_color = 1})

	# 17-vox stair along north wall climbing eastward (z = 19..35)
	var stair := M7StructureBuilder.build_cottage_stair(st, cb, cb.x0 + 18, cb.z0 + 2, 1, &"ground", &"upper", 5)

	# 1F Grand Courtroom: magistrate bench on east dais facing west + centered dock_rail + jury pews!
	var bench_lx := (cb.x1 - st.origin.x) - 10
	var bench_lz := (cb.z0 - st.origin.z) + 41
	st.place_op(&"magistrate_bench", Vector3i(bench_lx, g_y - st.origin.y, bench_lz), {facing = Vector3i(-1, 0, 0)})
	var dock_lx := (cb.x0 - st.origin.x) + 52
	st.place_op(&"dock_rail", Vector3i(dock_lx, g_y - st.origin.y, bench_lz), {facing = Vector3i(1, 0, 0)})
	M7StructureBuilder.pew(st, Vector3i(cb.x0 + 8, g_y, cb.z0 + 34), 22, 0)
	M7StructureBuilder.pew(st, Vector3i(cb.x0 + 8, g_y, cb.z0 + 48), 22, 5)
	M7StructureBuilder.rug(st, cb.x0 + 34, g_y, cb.z0 + 36, 46, 12, 0, 2)
	M7StructureBuilder.wall_banner(st, Vector3i(cb.x1 - 2, g_y + 28, cb.z0 + 41), Vector3i(-1, 0, 0), 4, 14, 0)
	M7StructureBuilder.hanging_lantern(st, Vector3i(cb.x0 + 50, u_y - 2, cb.z0 + 41), 1)
	M7StructureBuilder.hanging_lantern(st, Vector3i(cb.x0 + 78, u_y - 2, cb.z0 + 41), 1)

	# 2F Records & Clerk Chamber: council table, law shelves, strongbox
	st.place_op(&"council_table", Vector3i((cb.x0 - st.origin.x) + 42, u_y - st.origin.y, (cb.rz1 - st.origin.z) - 18), {facing = Vector3i(0, 0, 1)})
	M7StructureBuilder.stocked_shelf(st, Vector3i(cb.x0 + 4, u_y, cb.rz1 - 26), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), 22, 28, int(st.plan.seed), [&"books", &"scroll", &"candle"])
	M7StructureBuilder.strongbox(st, Vector3i(cb.x1 - 18, u_y, cb.rz1 - 12))
	M7StructureBuilder.hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.rz0 + cb.rz1) / 2 + 4, cb.wall_top - 1, 1, true)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"ground", name = &"Courtroom", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"courtroom", &"guardroom"]},
		{id = &"upper", name = &"Chambers & Records", y = u_y, rect = Rect2i(cb.x0 + 1, cb.rz0 + 1, cb.x1 - cb.x0 - 1, cb.rz1 - cb.rz0 - 1), rooms = [&"council_chamber", &"counting_room"]},
	]
	st.add_slot(&"work", &"courthouse_magistrate", Vector3i(cb.x1 - 24, g_y, cb.z0 + 41), &"ground", &"courtroom", Vector3i(1, 0, 0), &"magistrate_bench")
	st.add_slot(&"court", &"courthouse_dock", Vector3i(cb.x0 + 38, g_y, cb.z0 + 41), &"ground", &"courtroom", Vector3i(1, 0, 0), &"dock_rail")
	st.add_slot(&"guard", &"courthouse_bailiff", Vector3i((d0.at as Vector3i).x + 12, g_y, cb.z1 - 12), &"ground", &"guardroom", Vector3i(0, 0, -1))
	st.add_slot(&"work", &"courthouse_clerk_2f", Vector3i(cb.x0 + 64, u_y, cb.rz1 - 18), &"upper", &"counting_room", Vector3i(-1, 0, 0))
	st.anchors[&"stair"] = stair


# ===================================================================== 6. gaol

static func build_gaol(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var x0 := 20
	var x1 := 108
	var z0 := 18
	var z1 := 82
	var g_y_rel := 4
	var u_y_rel := 44
	var roof_y_rel := 84
	var sg: StringName = st.mats.stone
	var fl_g: StringName = &"dflag" if st.pal.groups.has(&"dflag") else st.mats.cobble

	# Heavy 3-vox dressed stone gaol walls + 2 floor decks + crenellated stone parapet (0 floaters!)
	for y in range(-4, roof_y_rel + 1):
		for lz in range(z0, z1 + 1):
			for lx in range(x0, x1 + 1):
				var wall := lx <= x0 + 2 or lx >= x1 - 2 or lz <= z0 + 2 or lz >= z1 - 2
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

	# Crenellated stone parapet around roof edge (y = roof_y_rel + 1 .. +8) + iron barred arrow slits!
	for lx in range(x0, x1 + 1):
		var merlon := posmod(lx - x0, 8) < 4 or lx <= x0 + 3 or lx >= x1 - 3
		for dy in range(1, 9 if merlon else 5):
			for lz: int in [z0, z0 + 1, z1 - 1, z1]:
				var p := st.wp(lx, roof_y_rel + dy, lz)
				st.put_w(p, st.stone_id(p, sg))
	for lz in range(z0, z1 + 1):
		var merlon := posmod(lz - z0, 8) < 4 or lz <= z0 + 3 or lz >= z1 - 3
		for dy in range(1, 9 if merlon else 5):
			for lx: int in [x0, x0 + 1, x1 - 1, x1]:
				var p := st.wp(lx, roof_y_rel + dy, lz)
				st.put_w(p, st.stone_id(p, sg))
	# Recessed iron-barred slit windows on south, east & west walls
	for slit_y: int in [g_y_rel + 16, u_y_rel + 14]:
		for sx: int in [x0 + 14, x0 + 30, x1 - 30, x1 - 14]:
			for dy in range(0, 12):
				st.put_g(sx, slit_y + dy, z1, &"iron" if dy % 4 == 0 else &"dark", 0)
				st.put_g(sx, slit_y + dy, z1 - 1, &"dark", 0)
		for sz: int in [z0 + 18, z0 + 44]:
			for dy in range(0, 12):
				st.put_g(x0, slit_y + dy, sz, &"iron" if dy % 4 == 0 else &"dark", 0)
				st.put_g(x1, slit_y + dy, sz, &"iron" if dy % 4 == 0 else &"dark", 0)

	# Heavy arched south portal (cx = 54, clear 17x34, flush 1-step rise of 4!)
	var door_cx := 54
	for y in range(g_y_rel, g_y_rel + 37):
		var hw := 8 if y < g_y_rel + 33 else (8 - (y - (g_y_rel + 33)))
		for lx in range(door_cx - hw, door_cx + hw + 1):
			for lz in range(z1 - 3, z1 + 2):
				st.put_w(st.wp(lx, y, lz), 0)
	# Heavy iron-bound open door leaf swung inward against west jamb
	for y in range(g_y_rel, g_y_rel + 32):
		for dz in range(0, 14):
			var strap := y == g_y_rel + 6 or y == g_y_rel + 25 or dz == 13
			st.put_g(door_cx - 8, y, z1 - 3 - dz, &"iron" if strap else st.mats.timber, 0)
	M7StructureBuilder.build_exterior_steps(st, st.origin.x + door_cx, st.origin.y, st.origin.y + g_y_rel, st.origin.z + z1, 9)
	st.paint_path(door_cx - 10, z1 + 6, door_cx + 10, st.lot.z - 1, st.mats.cobble)

	# Exterior cold-lit gaol lantern & notice board
	M7StructureBuilder.street_lantern_post(st, 30, 0, 94, Vector3i(1, 0, 0), true)
	st.place_op(&"notice_board", Vector3i(94, 0, 94), {facing = Vector3i(0, 0, 1)})

	# 17-vox stair along north-west wall ascending eastward (going=4 -> run 36 vox: x = 35..70, top = 75!)
	var g_y := st.origin.y + g_y_rel
	var u_y := st.origin.y + u_y_rel
	var stair := M7StructureBuilder.build_boxed_stair(st,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			g_y, u_y, st.origin.x + x0 + 15, st.origin.z + z0 + 4, 1, &"ground", &"upper", 4)

	# 1F Warm guardroom (west) + COLD-lit barred cell block (east, STYLE_RULES L1!)
	st.place_op(&"weapon_rack", Vector3i(x0 + 7, g_y_rel, z1 - 20), {facing = Vector3i(1, 0, 0)})
	M7StructureBuilder.trestle_table(st, st.wp(x0 + 14, g_y_rel, z1 - 32), 14, 10, false)
	M7StructureBuilder.hanging_lantern(st, st.wp(x0 + 26, u_y_rel - 3, z1 - 20), 1, false)
	# Open-door walkable cell in east block (lx = 76..104, lz = 46..78) fronted by M7Ops.gaol_cell_bars!
	st.fill_stone_box(Vector3i(76, g_y_rel, 46), Vector3i(105, u_y_rel - 3, 47), sg)
	st.place_op(&"gaol_cell_bars", Vector3i(76, g_y_rel, 62), {facing = Vector3i(-1, 0, 0), half_w = 14, height = 36, door_open = true})
	st.kit.bedroll(st.wp(98, g_y_rel, 52), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), int(st.plan.seed))
	st.kit.chamber_pot(st.wp(101, g_y_rel, 74))
	M7StructureBuilder.hanging_lantern(st, st.wp(90, u_y_rel - 3, 62), 1, true)

	# 2F Warden's quarters & strongbox
	var wd_o := st.wp(x0 + 10, u_y_rel, z1 - 18)
	M7StructureBuilder.counter(st, wd_o, 22, 10, 12)
	M7StructureBuilder.open_ledger(st, wd_o + Vector3i(3, 12, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	M7StructureBuilder.strongbox(st, st.wp(x1 - 20, u_y_rel, z1 - 16))
	st.place_op(&"weapon_rack", Vector3i(x1 - 10, u_y_rel, z0 + 38), {facing = Vector3i(-1, 0, 0)})
	M7StructureBuilder.hanging_lantern(st, st.wp((x0 + x1) / 2, roof_y_rel - 2, z1 - 20), 1, false)

	st.door_world_pos = st.wp(door_cx, g_y_rel, z1)
	st.door_facing = Vector3i(0, 0, 1)
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"ground", name = &"Guardroom & Cells", y = g_y, rect = Rect2i(st.origin.x + x0 + 4, st.origin.z + z0 + 4, x1 - x0 - 8, z1 - z0 - 8), rooms = [&"guardroom", &"gaol_cell"]},
		{id = &"upper", name = &"Warden's Gallery", y = u_y, rect = Rect2i(st.origin.x + x0 + 4, st.origin.z + z0 + 4, x1 - x0 - 8, z1 - z0 - 8), rooms = [&"guardroom"]},
	]
	st.add_slot(&"guard", &"gaol_guardroom_post", st.wp(58, g_y_rel, z1 - 12), &"ground", &"guardroom", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"gaol_cell_prisoner", st.wp(88, g_y_rel, 68), &"ground", &"gaol_cell", Vector3i(-1, 0, 0), &"gaol_cell_bars")
	st.add_slot(&"work", &"gaol_warden_desk", wd_o + Vector3i(11, 0, -7), &"upper", &"guardroom", Vector3i(0, 0, 1))
	st.anchors[&"stair"] = stair


# ===================================================================== 7. barracks

static func build_barracks(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var bx := 6
	var bz := 3
	var ox := 24
	var oz := 14
	var facade := {
		south = ["window", "window", "door", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "window", "brace_r"],
		east = ["brace_l", "plain", "brace_r"],
	}
	var u_facade := {
		south = ["brace_l", "window", "window", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "window", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 40,
		upper_facade = u_facade,
		chimney = {side = &"west", breast_half = 6, breast_depth = 7, stack_half = 4, stack_depth = 5, shoulder = 20, above_apex = 8},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"hood"},
		dormers = [{bay = 1, h = 14}, {bay = 4, h = 14}],
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var u_y := cb._y_up

	# Fenced cobbled drill yard in front of barracks (lx = 16..128, lz = 68..120)
	st.paint_path(16, 66, 128, 120, st.mats.cobble)
	st.paint_path(56, 118, 88, st.lot.z - 1, st.mats.path)
	# Low garrison yard perimeter wall & palisade fence with wide 24-vox open south gate (lx = 54..78)!
	for lx in range(16, 129):
		if lx >= 54 and lx <= 78:
			continue
		var post := posmod(lx, 8) == 0 or lx == 53 or lx == 79
		for y in range(0, 15 if post else 12):
			st.put_g(lx, y, 120, st.mats.stone if y <= 4 else st.mats.timber, 0 if post else 1)
	for lz in range(64, 121):
		var post := posmod(lz, 8) == 0
		for y in range(0, 15 if post else 12):
			st.put_g(16, y, lz, st.mats.stone if y <= 4 else st.mats.timber, 0 if post else 1)
			st.put_g(128, y, lz, st.mats.stone if y <= 4 else st.mats.timber, 0 if post else 1)

	# Yard combat training props: 2 practice_dummies, garrison banners & alarm bell_cote!
	st.place_op(&"practice_dummy", Vector3i(36, 0, 96), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"practice_dummy", Vector3i(108, 0, 96), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"heraldic_banner", Vector3i(48, 0, 116), {facing = Vector3i(0, 0, 1), height = 44, banner_color = 0})
	st.place_op(&"heraldic_banner", Vector3i(84, 0, 116), {facing = Vector3i(0, 0, 1), height = 44, banner_color = 0})
	st.place_op(&"bell_cote", Vector3i(114, 0, 74), {facing = Vector3i(0, 0, 1)})

	# 17-vox stair along north wall climbing eastward
	var stair := M7StructureBuilder.build_cottage_stair(st, cb, cb.x0 + 18, cb.z0 + 2, 1, &"ground", &"upper", 5)

	# 1F Armoury & Guardroom: twin weapon racks on east, recruiting table & hearth on west!
	M7StructureBuilder.interior_hearth(st, cb.x0 + 2, g_y, cb.z0 + 30, Vector3i(1, 0, 0), 34, 5)
	st.place_op(&"weapon_rack", Vector3i((cb.x1 - st.origin.x) - 5, g_y - st.origin.y, (cb.z1 - st.origin.z) - 16), {facing = Vector3i(-1, 0, 0)})
	st.place_op(&"weapon_rack", Vector3i((cb.x1 - st.origin.x) - 24, g_y - st.origin.y, (cb.z1 - st.origin.z) - 5), {facing = Vector3i(0, 0, -1)})
	var rec_o := Vector3i(cb.x0 + 18, g_y, cb.z1 - 13)
	M7StructureBuilder.counter(st, rec_o, 18, 9, 12)
	M7StructureBuilder.open_ledger(st, rec_o + Vector3i(3, 12, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	M7StructureBuilder.wall_shield(st, Vector3i(cb.x1 - 2, g_y + 22, cb.z0 + 26), Vector3i(-1, 0, 0), int(st.plan.seed))
	M7StructureBuilder.hanging_lantern(st, Vector3i(cb.x0 + 48, u_y - 2, cb.z1 - 14), 1)

	# 2F Soldier Dormitory: 3 sturdy bunk beds + wide north walkway!
	M7StructureBuilder.bunk_bed(st, Vector3i(cb.x0 + 6, u_y, cb.rz1 - 20), int(st.plan.seed))
	M7StructureBuilder.bunk_bed(st, Vector3i(cb.x0 + 40, u_y, cb.rz1 - 20), int(st.plan.seed) + 1)
	M7StructureBuilder.bunk_bed(st, Vector3i(cb.x0 + 74, u_y, cb.rz1 - 20), int(st.plan.seed) + 2)
	M7StructureBuilder.hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.rz0 + cb.rz1) / 2 + 4, cb.wall_top - 1, 1, true)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"ground", name = &"Armoury & Guardroom", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"armoury", &"guardroom"]},
		{id = &"yard", name = &"Drill Yard", y = st.origin.y, rect = Rect2i(st.origin.x + 20, st.origin.z + 72, 104, 44), rooms = [&"yard"]},
		{id = &"upper", name = &"Barrack Dormitory", y = u_y, rect = Rect2i(cb.x0 + 1, cb.rz0 + 1, cb.x1 - cb.x0 - 1, cb.rz1 - cb.rz0 - 1), rooms = [&"barrack_hall"]},
	]
	st.add_slot(&"work", &"barracks_drill_instructor", st.wp(66, 0, 96), &"yard", &"yard", Vector3i(-1, 0, 0), &"practice_dummy")
	st.add_slot(&"work", &"barracks_recruiter", rec_o + Vector3i(9, 0, -7), &"ground", &"guardroom", Vector3i(0, 0, 1))
	st.add_slot(&"guard", &"barracks_armoury", Vector3i(cb.x1 - 20, g_y, cb.z1 - 18), &"ground", &"armoury", Vector3i(1, 0, 0), &"weapon_rack")
	st.add_slot(&"sleep", &"barracks_bunk_a", Vector3i(cb.x0 + 30, u_y, cb.rz1 - 14), &"upper", &"barrack_hall", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"barracks_bunk_b", Vector3i(cb.x0 + 64, u_y, cb.rz1 - 14), &"upper", &"barrack_hall", Vector3i(1, 0, 0))
	st.anchors[&"stair"] = stair


# ===================================================================== 8. guildhall

static func build_guildhall(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var bx := 6
	var bz := 4
	var ox := 22
	var oz := 18
	var facade := {
		south = ["window", "window", "door", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "window", "window", "brace_r"],
		east = ["brace_l", "window", "window", "brace_r"],
	}
	var u_facade := {
		south = ["brace_l", "window", "window", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "window", "plain", "brace_r"],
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
	st.paint_path(ox + 10, oz + bz * 16 + 12, ox + bx * 16 - 10, st.lot.z - 1, st.mats.cobble)

	# Rooftop civic bell-cote perched on central roof ridge!
	var ridge_y := (cb.wall_top - st.origin.y) + roundi(float(bz * 8 + bp.eave) * bp.pitch) - 9
	st.place_op(&"bell_cote", Vector3i(ox + bx * 8, mini(ridge_y, st.lot.y - 38), oz + bz * 8), {facing = Vector3i(0, 0, 1)})
	# Guild trade signpost, contract notice board & twin heraldic banners on front plaza
	st.place_op(&"guild_sign", Vector3i(16, 0, 100), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"notice_board", Vector3i(116, 0, 100), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"heraldic_banner", Vector3i(42, 0, 100), {facing = Vector3i(0, 0, 1), height = 44, banner_color = 2})
	st.place_op(&"heraldic_banner", Vector3i(94, 0, 100), {facing = Vector3i(0, 0, 1), height = 44, banner_color = 1})

	# 17-vox stair along north wall climbing eastward
	var stair := M7StructureBuilder.build_cottage_stair(st, cb, cb.x0 + 18, cb.z0 + 2, 1, &"ground", &"upper", 5)

	# 1F Guild Great Hall & Counting Room: hearth, banquet table, steward counter, treasury strongbox!
	M7StructureBuilder.interior_hearth(st, cb.x0 + 2, g_y, cb.z0 + 44, Vector3i(1, 0, 0), 34, 6)
	var cnt_o := Vector3i(cb.x1 - 28, g_y, cb.z1 - 14)
	M7StructureBuilder.counter(st, cnt_o, 24, 10, 12)
	M7StructureBuilder.open_ledger(st, cnt_o + Vector3i(2, 12, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	M7StructureBuilder.scales6(st, cnt_o + Vector3i(14, 12, 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	M7StructureBuilder.strongbox(st, Vector3i(cb.x1 - 16, g_y, cb.z0 + 24))
	M7StructureBuilder.trestle_table(st, Vector3i(cb.x0 + 22, g_y, cb.z0 + 36), 26, 12, true)
	M7StructureBuilder.wall_shield(st, Vector3i(cb.x1 - 2, g_y + 24, cb.z0 + 42), Vector3i(-1, 0, 0), int(st.plan.seed) + 3)
	M7StructureBuilder.rug(st, cb.x0 + 20, g_y, cb.z0 + 34, 34, 18, 2, 0)
	M7StructureBuilder.hanging_lantern(st, Vector3i(cb.x0 + 48, u_y - 2, cb.z0 + 42), 1)

	# 2F Guild Council Chamber: council_table + voting urn, chartered bookshelves & wall banners!
	st.place_op(&"council_table", Vector3i((cb.x0 - st.origin.x) + 46, u_y - st.origin.y, (cb.rz1 - st.origin.z) - 18), {facing = Vector3i(0, 0, 1)})
	M7StructureBuilder.stocked_shelf(st, Vector3i(cb.x0 + 4, u_y, cb.rz1 - 26), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), 22, 28, int(st.plan.seed) + 5, [&"books", &"scroll", &"goblet"])
	M7StructureBuilder.wall_banner(st, Vector3i(cb.x1 - 2, u_y + 28, cb.rz0 + 36), Vector3i(-1, 0, 0), 4, 15, 2)
	M7StructureBuilder.hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.rz0 + cb.rz1) / 2 + 4, cb.wall_top - 1, 1, true)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"ground", name = &"Guild Hall", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"great_hall", &"counting_room", &"treasury_vault"]},
		{id = &"upper", name = &"Guild Council Chamber", y = u_y, rect = Rect2i(cb.x0 + 1, cb.rz0 + 1, cb.x1 - cb.x0 - 1, cb.rz1 - cb.rz0 - 1), rooms = [&"council_chamber"]},
	]
	st.add_slot(&"work", &"guildhall_steward", cnt_o + Vector3i(12, 0, -7), &"ground", &"counting_room", Vector3i(0, 0, 1))
	st.add_slot(&"store", &"guildhall_treasury", Vector3i(cb.x1 - 24, g_y, cb.z0 + 28), &"ground", &"treasury_vault", Vector3i(1, 0, 0))
	st.add_slot(&"council", &"guildhall_council_table", Vector3i(cb.x0 + 68, u_y, cb.rz1 - 18), &"upper", &"council_chamber", Vector3i(-1, 0, 0), &"council_table")
	st.add_slot(&"work", &"guildhall_master", Vector3i(cb.x0 + 26, u_y, cb.rz1 - 18), &"upper", &"council_chamber", Vector3i(1, 0, 0))
	st.anchors[&"stair"] = stair


# ===================================================================== 9. temple (tall: true)

static func build_temple(st: M7StructureBuilder.BuildState) -> void:
	st.fill_ground_pad()
	var nx0 := 44
	var nx1 := 134
	var nz0 := 22
	var nz1 := 86
	var g_y_rel := 4
	var wall_top_rel := 54
	var sg: StringName = st.mats.stone
	var roof_g: StringName = st.mats.roof if str(st.mats.roof) != "drock" else &"slate"
	var fl_g: StringName = &"marble" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"marble")) else st.mats.cobble

	# Monumental stone temple nave walls & floor (lx = 44..134, lz = 22..86, wall height 50 -> H1 >= 44!)
	for y in range(-4, wall_top_rel + 1):
		for lz in range(nz0, nz1 + 1):
			for lx in range(nx0, nx1 + 1):
				var wall := lx <= nx0 + 2 or lx >= nx1 - 2 or lz <= nz0 + 2 or lz >= nz1 - 2
				var floor_b := y < g_y_rel
				if wall:
					var p := st.wp(lx, y, lz)
					st.put_w(p, st.stone_id(p, sg))
				elif floor_b:
					st.put_g(lx, y, lz, fl_g if y == g_y_rel - 1 else st.mats.found)

	# Stepped stone exterior buttresses along north & south nave walls every 18 vox
	for bx in range(nx0 + 8, nx1 - 4, 18):
		for dy in range(0, wall_top_rel - 4):
			var proj := 4 if dy < 16 else (3 if dy < 34 else 2)
			for dx in range(0, 4):
				for dp in range(1, proj + 1):
					st.put_w(st.wp(bx + dx, dy, nz0 - dp), st.stone_id(st.wp(bx + dx, dy, nz0 - dp), sg))
					st.put_w(st.wp(bx + dx, dy, nz1 + dp), st.stone_id(st.wp(bx + dx, dy, nz1 + dp), sg))

	# Arched stained-glass lancets (matte non-glowing quarry glass!) along south, north & east apse
	for wx: int in [nx0 + 18, nx0 + 54, nx0 + 72]:
		for lz_w: int in [nz0 + 1, nz1 - 1]:
			for dy in range(0, 24):
				var hw := 3 if dy < 19 else maxi(0, 3 - (dy - 19))
				for dx in range(-hw, hw + 1):
					var wy := g_y_rel + 12 + dy
					var is_lead := dx == 0 or posmod(dy, 5) == 0
					var c_idx := posmod(wx + dy / 5 + dx, 4)
					st.put_g(wx + dx, wy, lz_w, &"lead" if is_lead else &"stained", 0 if is_lead else c_idx)
					st.put_w(st.wp(wx + dx, wy, lz_w + (1 if lz_w == nz1 - 1 else -1)), 0)
					st.put_w(st.wp(wx + dx, wy, lz_w + (-1 if lz_w == nz1 - 1 else 1)), 0)
	# Rose stained window on east sanctuary wall (centered at z = 54)
	for dy in range(-7, 8):
		for dz in range(-7, 8):
			var d := Vector2(dy, dz).length()
			if d <= 7.2:
				var ring := d > 5.8 or absi(dy) <= 0 or absi(dz) <= 0
				st.put_g(nx1 - 1, g_y_rel + 28 + dy, 54 + dz, &"lead" if ring else &"stained", 0 if ring else posmod(int(d) + dy + dz, 4))
				st.put_w(st.wp(nx1, g_y_rel + 28 + dy, 54 + dz), 0)
				st.put_w(st.wp(nx1 - 2, g_y_rel + 28 + dy, 54 + dz), 0)

	# Pitched nave gable roof (6-connected solid 2-vox shell) & east stone gable end!
	var cz_nave := (nz0 + nz1) / 2
	var half_d := (nz1 - nz0) / 2 + 4
	for dz in range(-half_d, half_d + 1):
		var lift := maxi(0, half_d - absi(dz))
		var ry := wall_top_rel + lift
		for lx in range(nx0 - 2, nx1 + 3):
			st.put_g(lx, ry, cz_nave + dz, roof_g, 0 if posmod(lx, 4) != 0 else 1)
			st.put_g(lx, ry - 1, cz_nave + dz, roof_g, 1)
			if lx <= nx0 + 1 or lx >= nx1 - 1:
				if absi(dz) <= (nz1 - nz0) / 2:
					for gy in range(wall_top_rel, ry):
						st.put_w(st.wp(lx, gy, cz_nave + dz), st.stone_id(st.wp(lx, gy, cz_nave + dz), sg))
	# Stone ridge crest cross at east apex
	var east_apex := wall_top_rel + half_d
	for dy in range(1, 10):
		st.put_g(nx1, east_apex + dy, cz_nave, sg, 0)
	for dz in range(-3, 4):
		st.put_g(nx1, east_apex + 6, cz_nave + dz, sg, 0)

	# Soaring attached West Square Bell Tower with belfry arches, bronze bell & pitched spire + golden cross!
	M7StructureBuilder.build_square_tower(st, 16, 46, 38, 70, 0, 114, {
		stone = sg, roof = roof_g, belfry = true, spire = true, spire_h = 42, cross_finial = true, finial_group = &"gold",
	})

	# Grand arched south temple portal (cx = 80, clear 16x36, flush stone steps!)
	var door_cx := 80
	for y in range(g_y_rel, g_y_rel + 37):
		var hw := 8 if y < g_y_rel + 32 else (8 - (y - (g_y_rel + 32)))
		for lx in range(door_cx - hw, door_cx + hw + 1):
			for lz in range(nz1 - 3, nz1 + 3):
				st.put_w(st.wp(lx, y, lz), 0)
	# Moulded stone portal surround
	for y in range(g_y_rel, g_y_rel + 38):
		st.put_w(st.wp(door_cx - 9, y, nz1 + 1), st.stone_id(st.wp(door_cx - 9, y, nz1 + 1), sg))
		st.put_w(st.wp(door_cx + 9, y, nz1 + 1), st.stone_id(st.wp(door_cx + 9, y, nz1 + 1), sg))
	M7StructureBuilder.build_exterior_steps(st, st.origin.x + door_cx, st.origin.y, st.origin.y + g_y_rel, st.origin.z + nz1, 10)
	st.paint_path(door_cx - 12, nz1 + 6, door_cx + 12, st.lot.z - 1, st.mats.cobble)

	# Exterior sanctuary banners
	st.place_op(&"heraldic_banner", Vector3i(54, 0, 104), {facing = Vector3i(0, 0, 1), height = 46, banner_color = 2})
	st.place_op(&"heraldic_banner", Vector3i(106, 0, 104), {facing = Vector3i(0, 0, 1), height = 46, banner_color = 2})

	# Interior Sacred Nave: crimson-gold processional runner, 4 symmetric pews, baptismal font, raised east reliquary_altar!
	var g_y := st.origin.y + g_y_rel
	M7StructureBuilder.rug(st, st.origin.x + nx0 + 8, g_y, st.origin.z + cz_nave - 5, 58, 11, 0, 2)
	for px: int in [nx0 + 14, nx0 + 36]:
		M7StructureBuilder.pew(st, st.wp(px, g_y_rel, nz0 + 10), 16, 0)
		M7StructureBuilder.pew(st, st.wp(px, g_y_rel, nz1 - 18), 16, 5)
	# Carved marble baptismal font in SW corner
	st.fill_stone_box(Vector3i(nx0 + 10, g_y_rel, nz1 - 14), Vector3i(nx0 + 16, g_y_rel + 8, nz1 - 8), &"marble")
	st.fill_box_g(Vector3i(nx0 + 11, g_y_rel + 8, nz1 - 13), Vector3i(nx0 + 15, g_y_rel + 8, nz1 - 9), st.mats.water, 0)
	# Signature M7Ops.reliquary_altar centered in east sanctuary apse facing west!
	st.place_op(&"reliquary_altar", Vector3i(nx1 - 13, g_y_rel, cz_nave), {facing = Vector3i(-1, 0, 0)})
	# Timber hammerbeam trusses & H4-compliant hanging sanctuary lanterns (y = g_y + 42!)
	for tx: int in [nx0 + 24, nx0 + 52, nx0 + 74]:
		st.fill_timber_box(Vector3i(tx, wall_top_rel - 4, nz0 + 2), Vector3i(tx + 2, wall_top_rel - 2, nz1 - 2), false)
		M7StructureBuilder.hanging_lantern(st, st.wp(tx + 1, wall_top_rel - 5, cz_nave), 1, false)

	st.door_world_pos = st.wp(door_cx, g_y_rel, nz1)
	st.door_facing = Vector3i(0, 0, 1)
	st.cutaway_y = g_y + 38
	st.floors = [
		{id = &"ground", name = &"Temple Nave & Sanctuary", y = g_y, rect = Rect2i(st.origin.x + nx0 + 4, st.origin.z + nz0 + 4, nx1 - nx0 - 8, nz1 - nz0 - 8), rooms = [&"nave", &"sanctuary"]},
	]
	st.add_slot(&"work", &"temple_high_priest", st.wp(nx1 - 27, g_y_rel, cz_nave), &"ground", &"sanctuary", Vector3i(1, 0, 0), &"reliquary_altar")
	st.add_slot(&"shrine", &"temple_altar_kneel", st.wp(nx1 - 36, g_y_rel, cz_nave), &"ground", &"sanctuary", Vector3i(1, 0, 0), &"reliquary_altar")
	st.add_slot(&"shrine", &"temple_font", st.wp(nx0 + 22, g_y_rel, cz_nave + 10), &"ground", &"nave", Vector3i(-1, 0, 0))
	st.add_slot(&"sit", &"temple_nave_pew", st.wp(nx0 + 44, g_y_rel, cz_nave - 8), &"ground", &"nave", Vector3i(1, 0, 0))
