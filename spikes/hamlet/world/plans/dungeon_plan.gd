class_name DungeonPlan
extends RefCounted
## A frozen, serialisable dungeon plan (GAME_PLAN §4.11 `DungeonPlan`, STYLE_RULES §11): named room
## boxes plus an ordered list of operation records the DungeonBuilder executes. Set pieces (chapel, shop,
## inn, prison, undercroft) are vignette templates; their records carry their room boxes as data so a
## layout pass can see and place them (relocating a template by a socket offset is later work).
##
## `from_reference()` is the Sunken Flagon dungeon, byte-for-byte (tools/golden.gd). The builder never
## reads a world seed: every burrow/blob seed it uses is in its operations.
##
## Plan scalars the builder reads: floor_y (every op's floor line), bay (tunnel-frame pitch), gallery_y /
## gallery_d (gallery deck top and depth; pillar collars, stalactite and torch bands follow them), shaft
## (where the daylight lands) and light_dir (its lean; the shaft, its dressing, the stalactites' clear
## zone and the daylight patch follow it). The set-piece templates still read DungeonBuilder.FY and their
## own constants (see `set_piece`).
##
## Record kinds (field `op`):
##   fill          {group, shade}                     solid rock everywhere
##   carve         {room}                              clear a room box
##   dress         {room, floor, ceiling}              wall, floor and ceiling finish
##   pillar        {at: Vector2i}                      a hall pillar with moss skirt
##   frames        {room, axis, clip_hi_x?}            mine supports a bay apart (+ torches)
##   hall_dressing {room, braziers[], torch_y, torch_start, torch_end, torch_step (east-wall torch run),
##                  torches[[at, n]], rubble[[centre, radii, noise, seed]], fungus[[x, z, y, count]],
##                  daylight{half: Vector2i}}
##   feature       {name, ...}                        a hand-made reference operation; its placements,
##                  sizes and seeds are record fields (see each `_feature` op in DungeonBuilder):
##                  shaft{room, step, radii, noise} · dress_shaft{room, reach} ·
##                  stalactites{room, count, margin, clear, length} ·
##                  gallery{room, joist_step, post_step, rail_open, rail_broken, stair_w, stair_steps, sconce_step} ·
##                  door{room, half_w, h, style, locked} · gaol_arch{room, behind, x0, x1, spring_h} ·
##                  cave_in{room, from_end, heap[], burrow{path, radii, seed}, finish, candle, fungus[]} ·
##                  crawl{burrow{path, radii, seed}, blobs[], finish, shoring_z[], candle, fungus[]} ·
##                  high_route{room, hops[], torches[], mouth[]} · floor_hole{room, fungus[]}
##                  blob records: [centre, radii, group (&"" = air), noise, seed, keep_solid]
##   set_piece     {kind, rooms{}, patrons[]?}        a vignette template. `rooms` is descriptive (the
##                  template still carves its own constants); the inn's `patrons` ({name, seat, face |
##                  yaw, deck?}) ARE read: DungeonInn seats exactly that list.
##   prison_grates {}                                  the prison's drain grates (after the undercroft)
##   life          {}                                  moss, seeps, puddles, drips on the finished stone

const VERSION := 1

var seed := 0
var origin_story := &"reference"          # mine | crypt | sewer | cave | ruin_keep | cult_den (later)
var size := Vector3i(640, 256, 700)
var floor_y := 48
var bay := 32
var gallery_y := 48 + 72
var gallery_d := 36
var shaft := Vector2i(318, 236)
var light_dir := Vector3(0.16, -1.0, 0.1)
var rooms := {}                            # name -> {lo, hi, kind, ...}
var ops: Array = []                        # ordered operation records


func room(name: StringName) -> Dictionary:
	return rooms[name]


## Every op record of a kind, in order.
func ops_of(kind: StringName) -> Array:
	return ops.filter(func(o: Dictionary) -> bool: return o.op == kind)


static func from_reference() -> DungeonPlan:
	var p := DungeonPlan.new()
	var fy: int = DungeonBuilder.FY
	p.size = Vector3i(DungeonBuilder.NX, DungeonBuilder.NY, DungeonBuilder.NZ)
	p.floor_y = fy
	p.bay = DungeonBuilder.BAY
	p.gallery_y = DungeonBuilder.GALLERY_Y
	p.gallery_d = DungeonBuilder.GALLERY_D
	p.shaft = DungeonBuilder.SHAFT
	p.light_dir = DungeonBuilder.LIGHT_DIR
	var r := func(name: StringName, box: Dictionary, kind: StringName, extra := {}) -> void:
		var d := {lo = box.lo, hi = box.hi, kind = kind}
		d.merge(extra)
		p.rooms[name] = d
	r.call(&"HALL", DungeonBuilder.HALL, &"hall")
	r.call(&"TUNNEL_A", DungeonBuilder.TUNNEL_A, &"tunnel", {note = "entrance, runs along x"})
	r.call(&"TUNNEL_B", DungeonBuilder.TUNNEL_B, &"tunnel", {note = "caved in, runs along z"})
	r.call(&"TUNNEL_C", DungeonBuilder.TUNNEL_C, &"tunnel", {note = "down to the inn, along z"})
	r.call(&"TUNNEL_B2", DungeonBuilder.TUNNEL_B2, &"tunnel", {note = "past the cave-in, east; its floor has fallen in"})
	r.call(&"APPROACH", DungeonBuilder.APPROACH, &"passage", {note = "behind the gaol arch, east to the guardroom door"})
	r.call(&"CRAWL", DungeonBuilder.CRAWL, &"crawl", {carved_by = &"crawl"})
	r.call(&"FLOOR_HOLE", DungeonBuilder.FLOOR_HOLE, &"collapse", {carved_by = &"floor_hole"})
	r.call(&"HIGH", DungeonBuilder.HIGH, &"tunnel", {carved_by = &"high_route"})

	var o := p.ops
	o.append({op = &"fill", group = &"drock", shade = 1})
	for n: StringName in [&"HALL", &"TUNNEL_A", &"TUNNEL_B", &"TUNNEL_C", &"TUNNEL_B2", &"APPROACH"]:
		o.append({op = &"carve", room = n})
	o.append({op = &"feature", name = &"shaft", room = &"HALL", step = 3, radii = Vector3(21.0, 6.0, 16.0), noise = 0.35})
	o.append({op = &"dress", room = &"HALL", floor = &"flag", ceiling = &"rock"})
	for n: StringName in [&"TUNNEL_A", &"TUNNEL_B", &"TUNNEL_C", &"TUNNEL_B2"]:
		o.append({op = &"dress", room = n, floor = &"dirt", ceiling = &"plank"})
	o.append({op = &"dress", room = &"APPROACH", floor = &"flag", ceiling = &"rock"})
	o.append({op = &"feature", name = &"dress_shaft", room = &"HALL", reach = Vector2i(34, 28)})
	o.append({op = &"feature", name = &"stalactites", room = &"HALL", count = 26, margin = 10, clear = 40.0,
			length = Vector2(10.0, 26.0)})
	o.append({op = &"pillar", at = Vector2i(236, 196)})
	o.append({op = &"pillar", at = Vector2i(330, 196)})
	o.append({op = &"frames", room = &"TUNNEL_A", axis = 0})
	o.append({op = &"frames", room = &"TUNNEL_B", axis = 2})
	o.append({op = &"frames", room = &"TUNNEL_C", axis = 2})
	o.append({op = &"frames", room = &"TUNNEL_B2", axis = 1})
	o.append({op = &"frames", room = &"APPROACH", axis = 0, clip_hi_x = 404})   # clear of the guardroom door
	o.append({op = &"feature", name = &"gallery", room = &"HALL", joist_step = 16, post_step = 48, rail_open = 30,
			rail_broken = 22, stair_w = 26, stair_steps = 12, sconce_step = 64})
	o.append({op = &"feature", name = &"door", room = &"TUNNEL_A", half_w = 14, h = 40, style = &"plain", locked = true})
	o.append({op = &"feature", name = &"cave_in", room = &"TUNNEL_B", from_end = 18,
			heap = [[Vector3(0, fy, 0), Vector3(30, 40, 26), &"dcobble", 0.6, 31, true],
					[Vector3(-6, fy, -14), Vector3(20, 14, 16), &"ddirt", 0.5, 37, true]],
			fungus = [[12, -30, 7], [-14, -26, 5]],
			burrow = {path = [Vector3(293, fy + 7, 312), Vector3(294, fy + 7, 330), Vector3(298, fy + 7, 346),
					Vector3(305, fy + 7, 358), Vector3(318, fy + 7, 360)], radii = Vector3(8, 9, 8), seed = 29},
			finish = [Vector3i(280, fy - 4, 300), Vector3i(330, fy + 24, 372)], candle = [Vector3i(283, fy, 314), 3]})
	o.append({op = &"hall_dressing", room = &"HALL",
			braziers = [Vector2i(262, 238), Vector2i(356, 238)],
			torch_y = 42, torch_start = 30, torch_end = 10, torch_step = 56,          # east wall, from past the gallery
			torches = [[Vector3i(240, fy + 42, DungeonBuilder.HALL.hi.z - 1), Vector3i(0, 0, -1)]],  # south wall
			rubble = [[Vector3(DungeonBuilder.HALL.hi.x - 8, fy, DungeonBuilder.HALL.hi.z - 14), Vector3(14, 9, 12), 0.6, 3],
					[Vector3(DungeonBuilder.HALL.lo.x + 6, fy, DungeonBuilder.HALL.hi.z - 8), Vector3(9, 6, 8), 0.6, 5],
					[Vector3(300, fy + 3, 272), Vector3(7, 6, 6), 0.3, 9]],
			fungus = [[DungeonBuilder.HALL.hi.x - 24, DungeonBuilder.HALL.hi.z - 30, fy, 9], [DungeonBuilder.HALL.hi.x - 12, DungeonBuilder.HALL.lo.z + DungeonBuilder.GALLERY_D + 40, fy, 6]],
			daylight = {half = Vector2i(26, 22)}})
	o.append({op = &"feature", name = &"gaol_arch", room = &"HALL", behind = &"APPROACH", x0 = 356, x1 = 374, spring_h = 28})
	o.append({op = &"feature", name = &"crawl",
			burrow = {path = [Vector3(391, fy + 7, 366), Vector3(392, fy + 7, 392), Vector3(388, fy + 7, 420),
					Vector3(393, fy + 7, 448), Vector3(389, fy + 7, 474), Vector3(397, fy + 7, 496), Vector3(412, fy + 7, 505),
					Vector3(427, fy + 7, 506)], radii = Vector3(8, 9, 8), seed = 41},
			blobs = [[Vector3(391, fy + 12, 377), Vector3(11, 12, 4), &"", 0.6, 43, false],
					[Vector3(390, fy - 1, 368), Vector3(10, 4, 6), &"dcobble", 0.6, 47, true],
					[Vector3(394, fy - 1, 382), Vector3(6, 3, 5), &"ddirt", 0.6, 49, true]],
			finish = [Vector3i(376, fy - 4, 360), Vector3i(432, fy + 26, 516)], shoring_z = [400, 432, 462],
			candle = [Vector3i(386, fy, 470), 1], fungus = [[391, 418, fy, 3], [410, 502, fy, 2]]})
	o.append({op = &"feature", name = &"high_route", room = &"HIGH",
			hops = [[&"corbel", Vector3i(384, fy + 74, 146), Vector3i(400, fy + 74, 160)],
					[&"corbel", Vector3i(384, fy + 80, 176), Vector3i(400, fy + 80, 190)],
					[&"platform", Vector3i(324, fy + 84, 212), 16], [&"platform", Vector3i(290, fy + 88, 238), 16],
					[&"platform", Vector3i(324, fy + 92, 266), 16],
					[&"corbel", Vector3i(380, fy + 96, 262), Vector3i(400, fy + 96, 290)]],
			torches = [[Vector3i(399, fy + 98, 153), Vector3i(-1, 0, 0)], [Vector3i(399, fy + 98, 183), Vector3i(-1, 0, 0)]],
			mouth = [[Vector3(402, fy + 115, 276), Vector3(7, 18, 17), &"", 0.55, 61, false],
					[Vector3(394, fy + 96, 270), Vector3(3, 2, 3), &"dcobble", 0.5, 63, true],
					[Vector3(388, fy + 96, 284), Vector3(2, 2, 2), &"dcobble", 0.5, 65, true]]})
	o.append({op = &"set_piece", kind = &"chapel", rooms = {NAVE = DungeonChapel.NAVE, CRYPT = DungeonChapel.CRYPT,
			CELL = DungeonChapel.CELL, CHANNEL_N = DungeonChapel.CHANNEL_N, CHANNEL_W = DungeonChapel.CHANNEL_W,
			STAIRWELL = DungeonChapel.STAIRWELL, COLLAPSE = DungeonChapel.COLLAPSE, POOL = DungeonChapel.POOL}})
	o.append({op = &"set_piece", kind = &"shop", rooms = {SHOP = {lo = DungeonShop.LO, hi = DungeonShop.HI},
			PASSAGE = {lo = DungeonShop.PASSAGE_LO, hi = DungeonShop.PASSAGE_HI}}})
	o.append({op = &"set_piece", kind = &"inn", rooms = {INN = {lo = DungeonInn.LO, hi = DungeonInn.HI}},
			patrons = inn_patrons_reference()})
	o.append({op = &"set_piece", kind = &"prison", rooms = {GUARD = DungeonPrison.GUARD, UPPER = DungeonPrison.UPPER,
			CORR = DungeonPrison.CORR, BAY = DungeonPrison.BAY, INTERRO = DungeonPrison.INTERRO}})
	o.append({op = &"set_piece", kind = &"undercroft", rooms = {CELLAR = DungeonUndercroft.CELLAR,
			DRAIN_A = DungeonUndercroft.DRAIN_A, DRAIN_B = DungeonUndercroft.DRAIN_B, PASSAGE = DungeonUndercroft.PASSAGE,
			SERVICE = DungeonUndercroft.SERVICE, HATCH = DungeonUndercroft.HATCH}})
	o.append({op = &"prison_grates"})          # these break through the drain's ceiling, so they come last
	o.append({op = &"feature", name = &"floor_hole", room = &"FLOOR_HOLE", fungus = [[336, 358, 8, 6]]})
	o.append({op = &"life"})
	return p


## Who is in the Sunken Flagon tonight, in seating order: the patron's NpcLook recipe name, the seat
## (x, z) under their neck, and either the point they face (`face`, a table centre) or a fixed `yaw`.
## `deck = true` seats them on the balcony walkway (DungeonInn.DECK_Y) instead of the floor.
static func inn_patrons_reference() -> Array:
	return [
		{name = &"dice_drover", seat = Vector2(271.5, 438.5), face = Vector2(262, 430)},     # the dice game by the bar
		{name = &"hooded_drinker", seat = Vector2(253.5, 422.5), face = Vector2(262, 430)},
		{name = &"old_friend_bald", seat = Vector2(181.5, 453.5), face = Vector2(194, 452)}, # two old friends talking
		{name = &"old_friend_cap", seat = Vector2(207.5, 451.5), face = Vector2(194, 452)},
		{name = &"lone_drinker", seat = Vector2(271.5, 492.5), face = Vector2(258, 492)},    # the far round table
		{name = &"sleeper", seat = Vector2(206.5, 414.5), yaw = 0.0},                       # face-down on the long table
		{name = &"storyteller", seat = Vector2(172.5, 496.5), yaw = 0.0},                   # a pair at the other long table
		{name = &"listener", seat = Vector2(184.5, 518.5), yaw = PI},
		{name = &"pipe_elder", seat = Vector2(154.5, 443.5), yaw = PI / 2.0},               # the armchair
		{name = &"bard", seat = Vector2(170.5, 470.5), yaw = PI / 2.0},                     # by the hearth
		{name = &"carter", seat = Vector2(286.5, 449.5), yaw = PI / 2.0},                   # leaning on the bar
		{name = &"balcony_guest", seat = Vector2(250.5, 545.5), yaw = PI, deck = true},     # at the balcony rail
	]


func to_dict() -> Dictionary:
	return {version = VERSION, seed = seed, origin_story = origin_story, size = size, floor_y = floor_y, bay = bay,
			gallery_y = gallery_y, gallery_d = gallery_d, shaft = shaft, light_dir = light_dir,
			rooms = rooms.duplicate(true), ops = ops.duplicate(true)}


static func from_dict(d: Dictionary) -> DungeonPlan:
	var p := DungeonPlan.new()
	for k: String in d:
		if k != "version" and k in p:
			p.set(k, d[k])
	return p
