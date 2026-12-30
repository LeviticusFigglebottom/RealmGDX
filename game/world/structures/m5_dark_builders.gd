class_name M5DarkBuilders
extends RefCounted
## M5 Dark Places & Monster/Outlaw Lair structure builders (7 types):
##   gallows, gibbet, plague_house, hex_hut, cult_lodge, bandit_hideout, boss_hall
## All 7 carry strict `dark_anchors` for gore_level isolation (off / low / full per STYLE_RULES §7.2).


# ===================================================================== 9. GALLOWS

static func build_gallows(st: M5StructureBuilder._BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var cob_g: StringName = st.mats.cobble

	# Cobbled execution square & approach road
	st.paint_path(12, 14, 92, 92, cob_g)
	st.paint_path(42, 93, 62, st.lot.z - 2)

	# Perimeter wooden bollards around square (leaving wide south entry lx=38..66 open!)
	for lx in range(14, 91, 12):
		st.fill_timber_box(Vector3i(lx, -1, 14), Vector3i(lx + 1, 10, 15), true, tim_g)
		if lx < 36 or lx > 68:
			st.fill_timber_box(Vector3i(lx, -1, 90), Vector3i(lx + 1, 10, 91), true, tim_g)
	for lz in range(26, 86, 12):
		st.fill_timber_box(Vector3i(14, -1, lz), Vector3i(15, 10, lz + 1), true, tim_g)
		st.fill_timber_box(Vector3i(89, -1, lz), Vector3i(90, 10, lz + 1), true, tim_g)

	# Centerpiece STYLE §7.3 Gallows op (deck top y=11 -> stand y=12, steps lz=65..74, beam y=50..53!)
	st.place_op(&"gallows", Vector3i(52, 0, 48), {facing = Vector3i(0, 0, 1)})
	# Proclamation notice board on west side of square + executioner's wooden stool & crate
	st.place_op(&"notice_board", Vector3i(24, 0, 78), {facing = Vector3i(0, 0, 1)})
	st.kit.barrel(st.wp(78, 0, 76), 3, 7)

	# Strict dark_anchors: hanging noose drop zone (connected to rope at y=48) & trapdoor deck stain!
	st.register_dark_anchor(&"gallows_noose_drop", &"gallows_drop", Vector3i(48, 21, 45), Vector3i(56, 48, 50), Vector3i(52, 34, 47))
	st.register_dark_anchor(&"gallows_foot_stain", &"floor_stain", Vector3i(45, 11, 41), Vector3i(59, 11, 53), Vector3i(52, 11, 47))

	st.door_world_pos = st.wp(52, 0, 80)
	st.floors = [
		{id = &"ground", name = &"execution_square", y = st.origin.y, rect = Rect2i(st.origin.x + 18, st.origin.z + 68, 68, 24), rooms = [&"crowd_space"]},
		{id = &"platform", name = &"gallows_deck", y = st.origin.y + 12, rect = Rect2i(st.origin.x + 33, st.origin.z + 33, 38, 31), rooms = [&"gallows"]},
	]
	st.add_slot(&"work", &"gallows_executioner_post", st.wp(39, 12, 55), &"platform", &"gallows", Vector3i(0, 0, 1), &"gallows")
	st.add_slot(&"execution", &"gallows_crowd_witness", st.wp(52, 0, 86), &"ground", &"crowd_space", Vector3i(0, 0, -1))
	st.cutaway_y = 64


# ===================================================================== 10. GIBBET

static func build_gibbet(st: M5StructureBuilder._BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var st_g: StringName = st.mats.stone

	# Crossroads tracks (N-S & E-W) meeting cleanly in front of the gibbet
	st.paint_path(36, 4, 58, st.lot.z - 2)
	st.paint_path(4, 54, st.lot.x - 2, 74)

	# Centerpiece Crossroads Gibbet (mast lx=32..35, iron cage lx=49..59, ly=20..40, lz=33..43 over stone cairn!)
	st.place_op(&"gibbet", Vector3i(40, 0, 38), {facing = Vector3i(0, 0, 1)})
	if str(st.plan.variant) == "sluice_gibbet":
		# Lakeland fenfolk shallow sluice channel along north edge!
		for lz in range(8, 20):
			for lx in range(6, st.lot.x - 6):
				st.clear_box(Vector3i(lx, -1, lz), Vector3i(lx, 0, lz))
				st.put_g(lx, -2, lz, st.mats.water, -1)

	# Gnarled dead stump & stone crossroads mile-marker
	for y in range(-1, 18):
		var r := 3 if y < 6 else 2
		st.fill_box_g(Vector3i(16 - r, y, 22 - r), Vector3i(16 + r, y, 22 + r), &"bark", -1)
	st.fill_stone_box(Vector3i(68, -1, 46), Vector3i(73, 14, 51), st_g)
	# Roadside iron lantern post at NE crossroads corner (cleanly frames gibbet mast & cage from both SE & SW views; lamp bottom y=35 >= 32 H4!)
	st.fill_timber_box(Vector3i(78, -1, 26), Vector3i(79, 40, 27), true, tim_g)
	st.fill_box_g(Vector3i(74, 39, 26), Vector3i(79, 39, 27), &"iron", 0)
	st.fill_box_g(Vector3i(73, 35, 25), Vector3i(75, 38, 27), &"iron", 0)
	st.put_g(74, 36, 26, &"coldlamp", 0)
	st.put_g(74, 37, 26, &"coldlamp", 0)
	st.add_light(Vector3(st.wp(74, 36, 26)), &"COLD", 1.3, 6.0)

	# Strict dark_anchors: inside iron gibbet cage (y=21..36) & stone cairn surface directly beneath cage!
	st.register_dark_anchor(&"gibbet_cage_remains", &"gibbet_cage", Vector3i(51, 21, 35), Vector3i(57, 36, 41), Vector3i(54, 21, 38))
	st.register_dark_anchor(&"gibbet_cairn_drip", &"floor_stain", Vector3i(50, 1, 34), Vector3i(58, 1, 42), Vector3i(54, 1, 38))

	st.door_world_pos = st.wp(47, 0, 64)
	st.floors = [
		{id = &"ground", name = &"crossroads", y = st.origin.y, rect = Rect2i(st.origin.x + 12, st.origin.z + 52, 72, 34), rooms = [&"gibbet"]},
	]
	st.add_slot(&"work", &"gibbet_warning_reader", st.wp(34, 0, 56), &"ground", &"gibbet", Vector3i(0, 0, -1), &"gibbet")
	st.add_slot(&"execution", &"gibbet_crossroads_watch", st.wp(50, 0, 70), &"ground", &"gibbet", Vector3i(0, 0, -1))
	st.cutaway_y = 60


# ===================================================================== 11. PLAGUE HOUSE

static func build_plague_house(st: M5StructureBuilder._BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var x0 := 18
	var z0 := 18
	var bp := st.make_cottage_plan(5, 3, 1.0, {
		south = ["window", "plain", "door", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "brace_r"],
		west = ["brace_l", "window", "brace_r"],
		east = ["brace_l", "plain", "brace_r"],
	}, {
		plate = 48,
		chimney = {side = &"east"},
		entrance = {steps = true, steps_depth = 12, lamp = false, lamp_side = 1},
		gable_window = {west = true, east = false, lo = 16, width = 10},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(x0, 0, z0))
	var g_y := 7
	var z1 := z0 + 48  # 66
	var x1 := x0 + 80  # 98
	var door_x := x0 + 2 * 16 + 8  # 58

	st.paint_path(door_x - 8, z1 + 1, door_x + 8, st.lot.z - 2)

	# Quarantine exterior: dark diagonal boards nailed over front lower windows (bay 0 & bay 3)
	for bx0: int in [x0 + 2, x0 + 3 * 16 + 2]:
		for k in range(0, 12):
			st.fill_box_g(Vector3i(bx0 + k, 20 + k, z1 + 1), Vector3i(bx0 + k + 1, 21 + k, z1 + 1), &"doak", 0)
			st.fill_box_g(Vector3i(bx0 + 11 - k, 20 + k, z1 + 1), Vector3i(bx0 + 12 - k, 21 + k, z1 + 1), &"doak", 1)
	# Unmistakable white chalk quarantine cross painted on front bay 1 & door lintel!
	var cx := x0 + 16 + 8  # 42
	st.fill_box_g(Vector3i(cx - 1, 14, z1 + 1), Vector3i(cx + 1, 30, z1 + 1), &"chalk", 0)
	st.fill_box_g(Vector3i(cx - 5, 21, z1 + 1), Vector3i(cx + 5, 23, z1 + 1), &"chalk", 0)
	st.fill_box_g(Vector3i(door_x - 5, 40, z1 + 1), Vector3i(door_x + 5, 41, z1 + 1), &"chalk", 0)
	st.fill_box_g(Vector3i(door_x - 1, 39, z1 + 1), Vector3i(door_x + 1, 44, z1 + 1), &"chalk", 0)

	# Pale COLD warding lantern on stout timber post flanking steps (lamp bottom y=34 >= 32 H4!)
	st.fill_timber_box(Vector3i(door_x + 12, -1, z1 + 10), Vector3i(door_x + 13, 39, z1 + 11), true, tim_g)
	st.fill_box_g(Vector3i(door_x + 11, 38, z1 + 10), Vector3i(door_x + 13, 38, z1 + 11), &"iron", 0)
	st.fill_box_g(Vector3i(door_x + 10, 34, z1 + 9), Vector3i(door_x + 12, 37, z1 + 11), &"iron", 0)
	st.put_g(door_x + 11, 35, z1 + 10, &"coldlamp", 0)
	st.put_g(door_x + 11, 36, z1 + 10, &"coldlamp", 0)
	st.add_light(Vector3(st.wp(door_x + 11, 35, z1 + 10)), &"COLD", 1.3, 5.5)

	# Spilled white lime barrels & chalk heap outside west front
	st.kit.barrel(st.wp(x0 + 6, 0, z1 + 8), 3, 7)
	st.kit.barrel(st.wp(x0 + 13, 0, z1 + 9), 3, 6)
	st.fill_box_g(Vector3i(x0 + 8, 0, z1 + 13), Vector3i(x0 + 16, 0, z1 + 16), &"chalk", 0)

	# Interior sickroom (g_y=7, ceiling y=48): 2 partitioned sickbeds, healer's washstand/medicine table, east hearth!
	M5StructureBuilder.pallet_bed(st, x0 + 4, g_y, z0 + 4, true, true)
	M5StructureBuilder.pallet_bed(st, x1 - 20, g_y, z0 + 4, true, true)
	# Privacy timber screens between sickbeds & central healer's station
	st.fill_timber_box(Vector3i(x0 + 24, g_y, z0 + 3), Vector3i(x0 + 25, g_y + 18, z0 + 14), true, tim_g)
	st.fill_timber_box(Vector3i(x1 - 24, g_y, z0 + 3), Vector3i(x1 - 23, g_y + 18, z0 + 14), true, tim_g)
	# Central healer's medicine counter along north wall (lx=48..68, lz=20..26)
	st.fill_timber_box(Vector3i(48, g_y, 20), Vector3i(68, g_y + 11, 26), false, tim_g)
	st.fill_box_g(Vector3i(51, g_y + 12, 22), Vector3i(52, g_y + 14, 23), &"potion", 0)
	st.fill_box_g(Vector3i(56, g_y + 12, 22), Vector3i(58, g_y + 14, 24), &"herb", 0)
	st.fill_box_g(Vector3i(63, g_y + 12, 22), Vector3i(65, g_y + 13, 24), &"linen", 0)
	# East wall stone hearth & boiling cauldron
	st.fill_stone_box(Vector3i(x1 - 7, g_y, 38), Vector3i(x1 - 2, g_y + 18, 50), st.mats.hearth_stone)
	st.clear_box(Vector3i(x1 - 7, g_y + 1, 41), Vector3i(x1 - 4, g_y + 11, 47))
	st.fill_box_g(Vector3i(x1 - 6, g_y, 42), Vector3i(x1 - 4, g_y + 1, 46), &"ember", 0)
	st.add_light(Vector3(st.wp(x1 - 8, g_y + 8, 44)), &"FIRE", 1.4, 5.5)
	# Exposed interior timber tie-beam at y=47..48 spanning east-west walls so ceiling lantern is 100% grounded!
	st.fill_timber_box(Vector3i(x0 + 1, 47, 41), Vector3i(x1 - 1, 48, 43), false, tim_g)
	M5StructureBuilder.ceiling_lantern(st, door_x, 47, 42, g_y, true)

	# Strict dark_anchors on interior floor drains near sickbeds!
	st.register_dark_anchor(&"plague_sickbed_drain_w", &"floor_stain", Vector3i(x0 + 10, g_y - 1, z0 + 18), Vector3i(x0 + 20, g_y - 1, z0 + 28), Vector3i(x0 + 15, g_y - 1, z0 + 23))
	st.register_dark_anchor(&"plague_sickbed_drain_e", &"floor_stain", Vector3i(x1 - 20, g_y - 1, z0 + 18), Vector3i(x1 - 10, g_y - 1, z0 + 28), Vector3i(x1 - 15, g_y - 1, z0 + 23))

	var _unused_cb := cb
	st.door_world_pos = st.wp(door_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"sickroom", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 44), rooms = [&"sickroom"]},
	]
	st.add_slot(&"work", &"plague_healer_station", st.wp(door_x, g_y, 34), &"ground", &"sickroom", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"plague_sickbed_west", st.wp(x0 + 14, g_y, 44), &"ground", &"sickroom", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"plague_sickbed_east", st.wp(x1 - 16, g_y, 44), &"ground", &"sickroom", Vector3i(0, 0, -1))
	st.cutaway_y = 32


# ===================================================================== 12. HEX HUT (Witch's Hut)

static func build_hex_hut(st: M5StructureBuilder._BuildState) -> void:
	st.fill_ground_pad()
	var x0 := 24
	var z0 := 22
	var rstyle: StringName = &"turf" if str(st.plan.variant) == "witchwood" else st.prof.roof_style
	var bp := st.make_cottage_plan(4, 3, 1.0, {
		south = ["window", "plain", "door", "brace_r"],
		north = ["brace_l", "plain", "window", "brace_r"],
		west = ["brace_l", "plain", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
	}, {
		plate = 46,
		pitch = 1.32,  # steep witch-hat roof silhouette!
		roof_style = rstyle,
		chimney = {side = &"west"},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		gable_window = {west = false, east = true, lo = 16, width = 10},
		materials_override = {timber = &"doak"},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(x0, 0, z0))
	var g_y := 7
	var z1 := z0 + 48  # 70
	var x1 := x0 + 64  # 88
	var door_x := x0 + 2 * 16 + 8  # 64

	st.paint_path(door_x - 8, z1 + 1, door_x + 8, st.lot.z - 2)

	# Encircling bone-and-twig witch's fence (M5Ops.bone_fence) leaving wide south path open!
	st.place_op(&"bone_fence", Vector3i(26, 0, 96), {facing = Vector3i(0, 0, 1), half_w = 16, height = 16})
	st.place_op(&"bone_fence", Vector3i(92, 0, 96), {facing = Vector3i(0, 0, 1), half_w = 12, height = 16})
	st.place_op(&"bone_fence", Vector3i(10, 0, 56), {facing = Vector3i(-1, 0, 0), half_w = 24, height = 16})
	st.place_op(&"bone_fence", Vector3i(102, 0, 56), {facing = Vector3i(1, 0, 0), half_w = 24, height = 16})

	# Glowing amber pumpkin lanterns on mossy stumps flanking the steps!
	for px: int in [door_x - 15, door_x + 14]:
		var pz := z1 + 14
		st.fill_box_g(Vector3i(px - 2, -1, pz - 2), Vector3i(px + 2, 5, pz + 2), &"bark", -1)
		st.fill_box_g(Vector3i(px - 2, 6, pz - 2), Vector3i(px + 2, 10, pz + 2), &"ochre", 0)
		st.put_g(px, 11, pz, &"moss", 0)  # pumpkin stem
		st.put_g(px - 1, 9, pz + 2, &"ember", 0)
		st.put_g(px + 1, 9, pz + 2, &"ember", 0)
		st.fill_box_g(Vector3i(px - 1, 7, pz + 2), Vector3i(px + 1, 7, pz + 2), &"ember", 0)
		st.add_light(Vector3(st.wp(px, 9, pz + 3)), &"FIRE", 1.1, 4.5)

	# Raised wild herb garden patch in SW yard
	st.fill_timber_box(Vector3i(24, 0, 76), Vector3i(42, 2, 86), false, &"bark")
	st.fill_box_g(Vector3i(25, 1, 77), Vector3i(41, 2, 85), &"soil", 0)
	for lx in range(26, 41, 3):
		for lz in range(78, 85, 3):
			st.put_g(lx, 3, lz, &"herb" if (lx + lz) % 2 == 0 else &"flower", 0)

	# Chalk hex-sigil on front south bay 1 plaster wall
	var hx := x0 + 16 + 8  # 48
	st.fill_box_g(Vector3i(hx - 4, 21, z1 + 1), Vector3i(hx + 4, 21, z1 + 1), &"chalk", 0)
	st.fill_box_g(Vector3i(hx, 17, z1 + 1), Vector3i(hx, 25, z1 + 1), &"chalk", 0)
	st.put_g(hx - 3, 18, z1 + 1, &"chalk", 0)
	st.put_g(hx + 3, 18, z1 + 1, &"chalk", 0)
	st.put_g(hx - 3, 24, z1 + 1, &"chalk", 0)
	st.put_g(hx + 3, 24, z1 + 1, &"chalk", 0)

	# Interior hearth_room & laboratory (g_y=7): alchemy_bench (north), west hearth & cauldron, NE bedroll!
	st.place_op(&"alchemy_bench", Vector3i(54, g_y, z0 + 7), {facing = Vector3i(0, 0, 1)})
	# West stone hearth & bubbling iron cauldron
	st.fill_stone_box(Vector3i(x0 + 2, g_y, 38), Vector3i(x0 + 8, g_y + 18, 52), st.mats.hearth_stone)
	st.clear_box(Vector3i(x0 + 4, g_y + 1, 41), Vector3i(x0 + 8, g_y + 11, 49))
	st.fill_box_g(Vector3i(x0 + 4, g_y, 42), Vector3i(x0 + 7, g_y + 1, 48), &"ember", 0)
	st.fill_box_g(Vector3i(x0 + 5, g_y + 2, 43), Vector3i(x0 + 7, g_y + 6, 47), &"iron", 0)
	st.put_g(x0 + 6, g_y + 6, 45, &"fungus", 0)  # glowing brew inside cauldron!
	st.add_light(Vector3(st.wp(x0 + 9, g_y + 8, 45)), &"FIRE", 1.5, 5.5)
	# NE witch's pallet cot & side potion crate
	M5StructureBuilder.pallet_bed(st, x1 - 12, g_y, z0 + 5, false, false)
	st.kit.crate(st.wp(x1 - 10, g_y, z1 - 11), Vector3i(6, 6, 6))

	# Strict dark_anchor: SW hearth-side hex offering circle!
	st.register_dark_anchor(&"hex_ritual_corner", &"ritual_altar", Vector3i(x0 + 6, g_y - 1, z1 - 15), Vector3i(x0 + 18, g_y + 2, z1 - 5), Vector3i(x0 + 12, g_y, z1 - 10))

	var _unused_cb := cb
	st.door_world_pos = st.wp(door_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"laboratory", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 60, 44), rooms = [&"hearth_room", &"laboratory"]},
	]
	st.add_slot(&"work", &"hex_alchemy_station", st.wp(54, g_y, 40), &"ground", &"laboratory", Vector3i(0, 0, -1), &"alchemy_bench")
	st.add_slot(&"sleep", &"hex_witch_cot", st.wp(65, g_y, 48), &"ground", &"hearth_room", Vector3i(1, 0, 0))
	st.add_slot(&"shop", &"hex_remedy_spot", st.wp(46, g_y, 54), &"ground", &"hearth_room", Vector3i(0, 0, 1))
	st.cutaway_y = 32


# ===================================================================== 13. CULT LODGE (2-Storey Hidden Sanctuary)

static func build_cult_lodge(st: M5StructureBuilder._BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var x0 := 22
	var z0 := 14
	# Ordinary-looking 2-storey town shopfront (5x5 bays = 81x81 vox: lx=22..102, lz=14..94, g_y=7, u_y=47!)
	var bp := st.make_cottage_plan(5, 5, 2.0, {
		south = ["window", "window", "door", "window", "brace_r"],
		north = ["brace_l", "plain", "plain", "plain", "brace_r"],
		west = ["brace_l", "plain", "plain", "plain", "brace_r"],
		east = ["brace_l", "plain", "plain", "plain", "brace_r"],
	}, {
		plate = 44,
		upper_h = 40,
		jetty_s = 2,
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		gable_window = {west = true, east = true, lo = 16, width = 10},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(x0, 0, z0))
	var g_y := 7
	var u_y: int = cb._y_up - st.origin.y  # local 47 (rise = 40 -> 10 risers x 4, 9 treads x going 5 = 45 vox!)
	var x1 := x0 + 80    # 102
	var z1 := z0 + 80    # 94
	var door_x := x0 + 2 * 16 + 8  # 62

	st.paint_path(door_x - 8, z1 + 1, door_x + 8, st.lot.z - 2, st.mats.cobble)

	# Respectable exterior shop awning over front bays 0-1 (y=36..40, 2-vox thick 6-connected!) + subtle occult eye on gable!
	for step in 5:
		var ay := 40 - step
		var az := z1 + 1 + step
		for lx in range(x0 + 2, x0 + 34):
			var ag: StringName = &"canvas" if ((lx / 3) % 2 == 0) else &"dpaint"
			st.put_g(lx, ay, az, ag, 0)
			if step > 0:
				st.put_g(lx, ay + 1, az, ag, 0)
	# Subtle hidden cult eye symbol high on south upper wall (bay 2, y = u_y + 24)
	for dx in range(-4, 5):
		st.put_g(door_x + dx, u_y + 26, z1 + 4, &"chalk", 0)
	st.put_g(door_x, u_y + 26, z1 + 4, &"rpaint", 0)

	# Ground-floor interior partition wall along lz=69 dividing front respectable shopfront (70..92) from rear dark sanctuary (34..68)!
	var part_z := 69
	st.fill_timber_box(Vector3i(x0 + 2, g_y, part_z), Vector3i(x1 - 2, u_y - 2, part_z + 1), true, tim_g)
	# Wide 16 x 34 open hidden-bookshelf secret doorway at lx=54..70 (so players walk cleanly from shopfront into cult sanctuary!)
	st.clear_box(Vector3i(54, g_y, part_z - 1), Vector3i(70, g_y + 33, part_z + 2))
	# Pivoted secret bookshelf panel swung open flush against east side of opening (lx=71..72, lz=71..78)
	st.fill_timber_box(Vector3i(71, g_y, part_z + 2), Vector3i(72, g_y + 30, part_z + 9), true, tim_g)
	for sy: int in [g_y + 8, g_y + 18]:
		st.fill_box_g(Vector3i(71, sy, part_z + 3), Vector3i(71, sy + 4, part_z + 8), &"book", 0)

	# Front respectable shopfront furnishings (west side, lz=74..88)
	st.fill_timber_box(Vector3i(x0 + 6, g_y, 76), Vector3i(x0 + 24, g_y + 11, 82), false, tim_g)
	st.kit.crate(st.wp(x0 + 6, g_y, 86), Vector3i(6, 6, 6))
	st.kit.barrel(st.wp(x1 - 10, g_y, 84), 3, 7)

	# Rear dark cult sanctuary (lz=36..68):
	# West wall: M5Ops.altar_stone (facing +X, shifted south to lz=55 so north corridor to stair foot is 10+ vox wide!)
	st.place_op(&"altar_stone", Vector3i(x0 + 9, g_y, 57 if int(st.plan.get("rooms", 0)) >= 1 else 55), {facing = Vector3i(1, 0, 0)})
	M5StructureBuilder.wall_banner(st, x0 + 24, u_y - 4, part_z - 1, 3, 16, &"rug", &"gold")
	M5StructureBuilder.wall_banner(st, x1 - 24, u_y - 4, part_z - 1, 3, 16, &"rug", &"gold")
	# East wall: STYLE C5 interrogation alcove (idle wooden restraint rack, iron chains & brazier!)
	var rx0 := x1 - 14
	st.fill_timber_box(Vector3i(rx0, g_y, 44), Vector3i(rx0 + 10, g_y + 10, 62), false, &"dtimber")
	st.fill_box_g(Vector3i(rx0 + 1, g_y + 10, 46), Vector3i(rx0 + 9, g_y + 10, 60), &"dplank", 1)
	st.fill_box_g(Vector3i(rx0 + 2, g_y + 11, 45), Vector3i(rx0 + 8, g_y + 11, 46), &"rope", 0)
	st.fill_box_g(Vector3i(rx0 + 2, g_y + 11, 60), Vector3i(rx0 + 8, g_y + 11, 61), &"rope", 0)
	M5StructureBuilder.ceiling_lantern(st, 62, u_y - 2, 54, g_y, true)

	# North wall 17-vox wide straight interior stair (lz=16..32, clear of north wall studs at z0+1=15 -> 10/10 UP & DOWN!)
	var sl := M5StructureBuilder.build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 36, st.origin.z + z0 + 2, 17, 1,
			st.origin.x + x0, st.origin.x + x1, st.origin.z + z0 + 1, st.origin.z + z1,
			&"ground", &"upper", M5StructureBuilder.STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Upper 2F cult lodge hall (u_y=47): long cult council table, candles, bunks, crimson banners!
	st.kit.table(st.wp(x0 + 8, u_y, 52), 18, 12, 12)
	st.kit.stool(st.wp(x0 + 12, u_y, 66))
	st.kit.stool(st.wp(x0 + 20, u_y, 66))
	st.kit.candle(st.wp(x0 + 15, u_y + 12, 58), 3)
	M5StructureBuilder.pallet_bed(st, x1 - 20, u_y, 70, true, false)
	M5StructureBuilder.wall_banner(st, 62, u_y + 32, z0 + 1, 4, 16, &"rug", &"gold")
	st.add_light(Vector3(st.wp(62, u_y + 24, 58)), &"FIRE", 1.2, 6.0)

	# Strict dark_anchors: cult altar ritual basin/floor & east interrogation alcove floor!
	st.register_dark_anchor(&"cult_altar_pool", &"ritual_altar", Vector3i(x0 + 7, g_y - 1, 46), Vector3i(x0 + 24, g_y + 16, 62), Vector3i(x0 + 9, g_y + 14, 54))
	st.register_dark_anchor(&"cult_interrogation_floor", &"floor_stain", Vector3i(rx0 - 12, g_y - 1, 46), Vector3i(rx0 - 2, g_y - 1, 60), Vector3i(rx0 - 7, g_y - 1, 53))

	st.door_world_pos = st.wp(door_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"sanctuary", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 76), rooms = [&"shopfront", &"sanctuary", &"interrogation"]},
		{id = &"upper", name = &"lodge_hall", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 76), rooms = [&"secret_room"]},
	]
	st.add_slot(&"shop", &"cult_front_shopkeeper", st.wp(62, g_y, 80), &"ground", &"shopfront", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"cult_high_priest", st.wp(52, g_y, 54), &"ground", &"sanctuary", Vector3i(-1, 0, 0), &"altar_stone")
	st.add_slot(&"sleep", &"cult_initiate_bunk", st.wp(66, u_y, 72), &"upper", &"secret_room", Vector3i(1, 0, 0))
	st.cutaway_y = 32


# ===================================================================== 14. BANDIT HIDEOUT

static func build_bandit_hideout(st: M5StructureBuilder._BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var bark_g: StringName = st.mats.bark
	var plk_g: StringName = st.mats.plank
	var can_g: StringName = &"canvas"

	st.paint_path(52, 26, 72, st.lot.z - 2)
	st.paint_path(24, 52, 100, 72)

	# Encircling sharpened stake palisade perimeter (leaving 24-vox open south camp gate lx=50..74!)
	st.place_op(&"palisade_wall", Vector3i(28, 0, 94), {facing = Vector3i(0, 0, 1), half_w = 20, height = 30, stake_mode = true})
	st.place_op(&"palisade_wall", Vector3i(96, 0, 94), {facing = Vector3i(0, 0, 1), half_w = 20, height = 30, stake_mode = true})
	st.place_op(&"palisade_wall", Vector3i(62, 0, 12), {facing = Vector3i(0, 0, -1), half_w = 50, height = 30, stake_mode = true})
	st.place_op(&"palisade_wall", Vector3i(10, 0, 53), {facing = Vector3i(-1, 0, 0), half_w = 40, height = 30, stake_mode = true})
	st.place_op(&"palisade_wall", Vector3i(114, 0, 53), {facing = Vector3i(1, 0, 0), half_w = 40, height = 30, stake_mode = true})
	# Wanted-poster trophy board outside east camp gate
	st.place_op(&"notice_board", Vector3i(92, 0, 104), {facing = Vector3i(0, 0, 1)})

	# NW corner timber lookout crow's-nest watch pole (lx=20..24, lz=20..24, platform y=38..40!)
	st.fill_timber_box(Vector3i(21, -2, 21), Vector3i(23, 52, 23), true, bark_g)
	for ry in range(4, 38, 5):
		st.fill_box_g(Vector3i(24, ry, 21), Vector3i(24, ry, 23), plk_g, 0)  # ladder rungs
	st.fill_timber_box(Vector3i(16, 38, 16), Vector3i(28, 39, 28), false, plk_g)
	for lx in range(16, 29):
		st.fill_timber_box(Vector3i(lx, 40, 16), Vector3i(lx, 46, 16), true, tim_g)
		st.fill_timber_box(Vector3i(lx, 40, 28), Vector3i(lx, 46, 28), true, tim_g)
	for lz in range(16, 29):
		st.fill_timber_box(Vector3i(16, 40, lz), Vector3i(16, 46, lz), true, tim_g)
		st.fill_timber_box(Vector3i(28, 40, lz), Vector3i(28, 46, lz), true, tim_g)
	M5StructureBuilder.wall_banner(st, 22, 52, 24, 2, 8, &"rpaint", &"dark")

	# Centerpiece roaring camp fire ring + compact log seat (north only, leaving wide 14+ vox aisles on both sides!)
	st.place_op(&"fire_ring", Vector3i(62, 0, 62), {facing = Vector3i(0, 0, 1)})
	st.fill_timber_box(Vector3i(54, 0, 49), Vector3i(70, 5, 52), false, bark_g)

	# West & East tall walkable canvas outlaw tents (open inner front eave y=34 -> >= 34 headroom everywhere!)
	_build_bandit_tent(st, 16, 42, 36, 74, true, can_g, tim_g)
	_build_bandit_tent(st, 88, 42, 108, 74, false, can_g, tim_g)

	# North-center wooden captive pen / gaol_cell (lx=48..76, lz=18..36, roof y=38..39 -> >=33 headroom over pallet!)
	for lx in range(48, 77):
		if posmod(lx - 48, 4) == 0:
			st.fill_timber_box(Vector3i(lx, -1, 18), Vector3i(lx, 39, 19), true, tim_g)
			if lx < 55 or lx > 69:
				st.fill_timber_box(Vector3i(lx, -1, 35), Vector3i(lx, 39, 36), true, tim_g)
	for lz in range(18, 37):
		if posmod(lz - 18, 4) == 0:
			st.fill_timber_box(Vector3i(48, -1, lz), Vector3i(49, 39, lz), true, tim_g)
			st.fill_timber_box(Vector3i(75, -1, lz), Vector3i(76, 39, lz), true, tim_g)
	st.fill_timber_box(Vector3i(48, 38, 18), Vector3i(76, 39, 36), false, bark_g)
	M5StructureBuilder.pallet_bed(st, 50, 0, 20, false, true)

	# NE stolen loot hoard (crates, barrels, iron strongbox & gold pile)
	st.kit.crate(st.wp(86, 0, 20), Vector3i(7, 7, 7))
	st.kit.crate(st.wp(95, 0, 20), Vector3i(6, 6, 6))
	st.kit.barrel(st.wp(103, 0, 24), 3, 7)
	st.fill_box_g(Vector3i(88, 0, 29), Vector3i(96, 6, 34), &"iron", 0)
	st.fill_box_g(Vector3i(90, 7, 30), Vector3i(94, 8, 33), &"gold", 1)

	# Strict dark_anchors: gate trophy warning stake & captive pen floor!
	st.register_dark_anchor(&"bandit_trophy_stake", &"trophy_stake", Vector3i(43, 0, 86), Vector3i(47, 20, 90), Vector3i(45, 0, 88))
	st.register_dark_anchor(&"bandit_captive_floor", &"floor_stain", Vector3i(60, -1, 23), Vector3i(70, -1, 33), Vector3i(65, -1, 28))

	st.door_world_pos = st.wp(62, 0, 94)
	st.floors = [
		{id = &"ground", name = &"camp_hearth", y = st.origin.y, rect = Rect2i(st.origin.x + 22, st.origin.z + 20, 80, 72), rooms = [&"camp_hearth", &"tent_interior", &"gaol_cell"]},
	]
	st.add_slot(&"lair", &"bandit_camp_captain", st.wp(62, 0, 80), &"ground", &"camp_hearth", Vector3i(0, 0, 1), &"fire_ring")
	st.add_slot(&"work", &"bandit_lookout_post", st.wp(36, 0, 32), &"ground", &"camp_hearth", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"bandit_tent_west", st.wp(31, 0, 58), &"ground", &"tent_interior", Vector3i(1, 0, 0))
	st.add_slot(&"sleep", &"bandit_tent_east", st.wp(93, 0, 58), &"ground", &"tent_interior", Vector3i(-1, 0, 0))
	st.add_slot(&"prisoner", &"bandit_captive_slot", st.wp(65, 0, 28), &"ground", &"gaol_cell", Vector3i(0, 0, 1))
	st.cutaway_y = 44


static func _build_bandit_tent(st: M5StructureBuilder._BuildState, x0: int, z0: int, x1: int, z1: int,
		open_east: bool, can_g: StringName, tim_g: StringName) -> void:
	# Grounded corner timber poles rising to y=39 (leaves >= 34 headroom even above 5-vox pallet beds!)
	for px: int in [x0, x1]:
		for pz: int in [z0, z1]:
			st.fill_timber_box(Vector3i(px, -1, pz), Vector3i(px, 39, pz), true, tim_g)
	# Ridge pole running along Z at mid_x (y=48)
	var mid_x := (x0 + x1) / 2
	st.fill_timber_box(Vector3i(mid_x, -1, z0), Vector3i(mid_x, 48, z0), true, tim_g)
	st.fill_timber_box(Vector3i(mid_x, -1, z1), Vector3i(mid_x, 48, z1), true, tim_g)
	st.fill_timber_box(Vector3i(mid_x, 48, z0), Vector3i(mid_x, 48, z1), false, tim_g)
	# Outer closed canvas wall (west for west tent, east for east tent) + back/side curtains
	var back_x := x0 if open_east else x1
	st.fill_box_g(Vector3i(back_x, 0, z0), Vector3i(back_x, 39, z1), can_g, 1)
	st.fill_box_g(Vector3i(x0, 0, z0), Vector3i(x1, 39, z0), can_g, 0)
	st.fill_box_g(Vector3i(x0, 0, z1), Vector3i(x1, 39, z1), can_g, 0)
	# Pitched canvas canopy roof sloping up from eave y=39 to ridge y=48 (6-connected!)
	var half_span := maxi(1, (x1 - x0) / 2)
	for lx in range(x0, x1 + 1):
		var d := absi(lx - mid_x)
		var ry := 48 - (d * 9) / half_span
		for lz in range(z0, z1 + 1):
			st.put_g(lx, ry, lz, can_g, 0 if (lz % 4 == 0) else 1)
			st.put_g(lx, ry + 1, lz, can_g, 0)
	# Grounded pallet bed tucked cleanly against outer back canvas wall
	var bx := x0 + 2 if open_east else x1 - 10
	M5StructureBuilder.pallet_bed(st, bx, 0, z0 + 6, false, true)


# ===================================================================== 15. BOSS HALL (Monster-Tribe Seat Lair)

static func build_boss_hall(st: M5StructureBuilder._BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = &"dcobble" if st.prof.is_underground else st.mats.stone
	var tim_g: StringName = &"doak"
	var plk_g: StringName = &"dplank"
	var x0 := 18
	var x1 := 114
	var z0 := 14
	var z1 := 80
	var g_y := 7
	var wall_top := 48
	var mid_x := (x0 + x1) / 2  # 66

	st.paint_path(mid_x - 10, z1 + 1, mid_x + 10, st.lot.z - 2)

	# Heavy rough rubble foundation plinth & timber-planked warren floor
	st.fill_stone_box(Vector3i(x0 - 2, -6, z0 - 2), Vector3i(x1 + 2, g_y - 1, z1 + 2), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), plk_g, -1)

	# Mismatched ramshackle timber & rubble walls (y=g_y..wall_top) with heavy exterior buttress logs!
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, g_y + 16, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, g_y + 16, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, g_y + 16, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, g_y + 16, z1), st_g)
	# Upper rough timber plank & log walls (y=g_y+17..wall_top)
	st.fill_timber_box(Vector3i(x0, g_y + 17, z0), Vector3i(x1, wall_top, z0 + 2), false, tim_g)
	st.fill_timber_box(Vector3i(x0, g_y + 17, z1 - 2), Vector3i(x1, wall_top, z1), false, tim_g)
	st.fill_timber_box(Vector3i(x0, g_y + 17, z0), Vector3i(x0 + 2, wall_top, z1), false, tim_g)
	st.fill_timber_box(Vector3i(x1 - 2, g_y + 17, z0), Vector3i(x1, wall_top, z1), false, tim_g)
	# Heavy exterior framing ribs every 16 vox
	for px in range(x0, x1 + 1, 16):
		st.fill_timber_box(Vector3i(px - 1, 0, z0 - 1), Vector3i(px + 1, wall_top + 2, z0 + 2), true, &"bark")
		st.fill_timber_box(Vector3i(px - 1, 0, z1 - 2), Vector3i(px + 1, wall_top + 2, z1 + 1), true, &"bark")
	for pz in range(z0, z1 + 1, 16):
		st.fill_timber_box(Vector3i(x0 - 1, 0, pz - 1), Vector3i(x0 + 2, wall_top + 2, pz + 1), true, &"bark")
		st.fill_timber_box(Vector3i(x1 - 2, 0, pz - 1), Vector3i(x1 + 1, wall_top + 2, pz + 1), true, &"bark")

	# Patched asymmetrical gable roof (shingle, dplank, straw & slate scrap patches! flat interior ceiling at wall_top!)
	st.fill_timber_box(Vector3i(x0, wall_top, z0), Vector3i(x1, wall_top + 1, z1), false, tim_g)
	var mid_z := (z0 + z1) / 2
	var patch_mats: Array[StringName] = [&"shingle", &"dplank", &"straw", &"slate"]
	if not bool(st.prof.is_underground):
		for step in 28:
			var ry := wall_top + 2 + step
			var rz0 := z0 - 4 + step
			var rz1 := z1 + 4 - step
			if rz0 > rz1:
				break
			for lx in range(x0 - 4, x1 + 5):
				var pg: StringName = patch_mats[posmod((lx / 14) + (step / 6) + M5StructureBuilder._safe_int(st.plan.get("seed", 101), 101), patch_mats.size())]
				st.put_g(lx, ry, rz0, pg, step % 2)
				st.put_g(lx, ry, rz0 + 1, pg, step % 2)
				st.put_g(lx, ry, rz1, pg, step % 2)
				st.put_g(lx, ry, rz1 - 1, pg, step % 2)
			# Gable plank triangles on ±X ends
			st.fill_timber_box(Vector3i(x0, ry, rz0 + 2), Vector3i(x0 + 2, ry, rz1 - 2), true, tim_g)
			st.fill_timber_box(Vector3i(x1 - 2, ry, rz0 + 2), Vector3i(x1, ry, rz1 - 2), true, tim_g)
		# Crooked crossing roof horn-beams solidly rooted on ridge apex (6-connected, 0 floaters!)
		st.fill_timber_box(Vector3i(x0 - 5, wall_top + 30, mid_z - 1), Vector3i(x1 + 5, wall_top + 32, mid_z + 1), false, &"bark")
		for gx: int in [x0 - 2, x1 + 2]:
			st.fill_box_g(Vector3i(gx, wall_top + 31, mid_z - 3), Vector3i(gx, wall_top + 33, mid_z + 3), &"bone", 0)
			st.fill_box_g(Vector3i(gx, wall_top + 33, mid_z - 4), Vector3i(gx, wall_top + 40, mid_z - 3), &"bone", 1)
			st.fill_box_g(Vector3i(gx, wall_top + 33, mid_z + 3), Vector3i(gx, wall_top + 40, mid_z + 4), &"bone", 1)
	else:
		# Underdeep rugged goblin cavern parapet horn-spikes on flat stone roof!
		for lx in range(x0, x1 + 1, 8):
			st.fill_stone_box(Vector3i(lx, wall_top + 2, z1 - 2), Vector3i(lx + 4, wall_top + 12, z1), st_g)
			st.fill_stone_box(Vector3i(lx, wall_top + 2, z0), Vector3i(lx + 4, wall_top + 12, z0 + 2), st_g)

	# Massive south great_door horned portal (clear 19 x 36!) + broad stone steps
	M5StructureBuilder.carve_stone_arch_door(st, mid_x, g_y, z1 - 2, z1, 9, 36, st_g, false)
	M5StructureBuilder.build_entry_steps(st, mid_x, z1, 11, g_y, st_g)
	# Twin bone horns crowning the great_door lintel!
	st.fill_box_g(Vector3i(mid_x - 3, g_y + 39, z1 + 1), Vector3i(mid_x + 3, g_y + 44, z1 + 3), &"bone", 1)
	st.put_g(mid_x - 1, g_y + 41, z1 + 3, &"dark", 0)
	st.put_g(mid_x + 1, g_y + 41, z1 + 3, &"dark", 0)

	# Exterior warren forecourt: SW junk_totem + SE loot heap & stolen village bell gantry!
	st.place_op(&"junk_totem", Vector3i(30, 0, 98), {facing = Vector3i(0, 0, 1), height = 44})
	# SE stolen loot heap & bronze bell gantry (bell hangs over solid crate stack so nobody stands under it!)
	st.fill_timber_box(Vector3i(92, -1, 94), Vector3i(94, 34, 96), true, &"bark")
	st.fill_timber_box(Vector3i(108, -1, 94), Vector3i(110, 34, 96), true, &"bark")
	st.fill_timber_box(Vector3i(91, 33, 94), Vector3i(111, 35, 96), false, &"bark")
	st.fill_box_g(Vector3i(100, 29, 95), Vector3i(102, 33, 95), &"iron", 0)
	st.fill_box_g(Vector3i(98, 22, 93), Vector3i(104, 28, 97), &"brass", 1)
	st.kit.crate(st.wp(95, 0, 92), Vector3i(7, 7, 7))
	st.kit.crate(st.wp(102, 0, 93), Vector3i(6, 6, 6))
	st.kit.barrel(st.wp(99, 0, 99), 3, 7)
	st.fill_box_g(Vector3i(96, 7, 94), Vector3i(101, 9, 97), &"gold", 1)

	# Interior great_hall (g_y=7, ceiling y=48 -> 41 headroom):
	# North center: Boss Throne on dais (M5Ops.boss_throne) + flanking matte tattered war banners!
	st.place_op(&"boss_throne", Vector3i(mid_x, g_y, 26), {facing = Vector3i(0, 0, 1)})
	M5StructureBuilder.wall_banner(st, mid_x - 20, g_y + 34, z0 + 3, 4, 18, &"rug", &"gold")
	M5StructureBuilder.wall_banner(st, mid_x + 20, g_y + 34, z0 + 3, 4, 18, &"rpaint", &"bone")
	# Center roaring fire ring (lx=66, lz=58)
	st.place_op(&"fire_ring", Vector3i(mid_x, g_y, 58), {facing = Vector3i(0, 0, 1)})

	# West treasury strongbox hoard alcove (lx=22..38, lz=20..44)
	st.kit.crate(st.wp(23, g_y, 22), Vector3i(7, 7, 7))
	st.kit.barrel(st.wp(32, g_y, 22), 3, 7)
	st.fill_box_g(Vector3i(23, g_y, 32), Vector3i(33, g_y + 6, 38), &"iron", 0)
	st.fill_box_g(Vector3i(25, g_y + 7, 33), Vector3i(31, g_y + 8, 37), &"gold", 1)

	# East iron-barred captive pen (gaol_cell: lx=88..111, lz=20..46, open 14 x 34 gate at lz=26..40 on lx=88!)
	for lz in range(20, 47):
		if lz >= 26 and lz <= 40:
			continue  # wide open captive-cell portal!
		if posmod(lz - 20, 4) == 0:
			st.fill_box_g(Vector3i(88, g_y, lz), Vector3i(88, wall_top - 1, lz), &"iron", 0)
	st.fill_box_g(Vector3i(88, g_y + 34, 20), Vector3i(88, g_y + 35, 46), &"iron", 0)
	for lx in range(88, x1 - 2):
		if posmod(lx - 88, 4) == 0:
			st.fill_box_g(Vector3i(lx, g_y, 46), Vector3i(lx, wall_top - 1, 46), &"iron", 0)
	st.fill_box_g(Vector3i(88, g_y + 12, 46), Vector3i(x1 - 3, g_y + 13, 46), &"iron", 0)
	st.fill_box_g(Vector3i(88, g_y + 26, 46), Vector3i(x1 - 3, g_y + 27, 46), &"iron", 0)
	M5StructureBuilder.pallet_bed(st, x1 - 19, g_y, 18, true, true)
	M5StructureBuilder.ceiling_lantern(st, 99, wall_top - 1, 33, g_y, true)
	M5StructureBuilder.ceiling_lantern(st, 42, wall_top - 1, 56, g_y, false)

	# Strict dark_anchors: exterior trophy stake & east captive pen floor!
	st.register_dark_anchor(&"boss_trophy_stake", &"trophy_stake", Vector3i(45, 0, 88), Vector3i(49, 20, 92), Vector3i(47, 0, 90))
	st.register_dark_anchor(&"boss_captive_floor", &"floor_stain", Vector3i(93, g_y - 1, 30), Vector3i(103, g_y - 1, 42), Vector3i(98, g_y - 1, 36))

	st.door_world_pos = st.wp(mid_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"great_hall", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"great_hall", &"treasury_vault", &"gaol_cell"]},
	]
	st.add_slot(&"lair", &"boss_warlord_throne", st.wp(mid_x, g_y, 42), &"ground", &"great_hall", Vector3i(0, 0, 1), &"boss_throne")
	st.add_slot(&"work", &"boss_bodyguard_post", st.wp(46, g_y, 58), &"ground", &"great_hall", Vector3i(0, 0, 1))
	st.add_slot(&"prisoner", &"boss_hall_captive", st.wp(98, g_y, 36), &"ground", &"gaol_cell", Vector3i(-1, 0, 0))
	st.cutaway_y = 32
