class_name CultureForms
extends RefCounted
## Each people's own building forms (docs/CULTURES.md 7.4 "Silhouettes at a glance", docs/STRUCTURES.md): not the
## cottage in other colours, but another plan, another roof and another outline for every culture.
##   steppe_riders  yurt, yurt_great, wagon_tent, khan_tent         felt rounds, a tent on wheels, a peaked pavilion
##   fjordfolk      boat_longhouse, naust, stave_hall               bowed halls with a keel for a ridge, dragon-headed tiers
##   wellfolk       court_house, dome_house, wind_house, dome_temple  flat roofs round a court, domes, wind towers, shade cloths
##   fenfolk        stilt_house, stilt_long, eel_house              reed roofs down to the deck, on piles over the wet
##   canopy_kin     tree_house, saddle_house, spirit_house          a hut in a tree's fork, saddle roofs with horned gables
##   forgefolk      hold_house, vent_house, hold_hall               stone fronts cut in a slope, vents, a pillared hall
##   imperial       villa, insula, podium_temple                    a colonnade and court, a three-storey block of flats, a temple
##   clanfolk       roundhouse, blackhouse, broch                   round stone and roped thatch, a hollow tower
##   hedgefolk      burrow, burrow_long, hat_house                  round doors in turf mounds, a house like a crooked hat
## Hearthfolk keep the cottage grammar: it is theirs.
##
## grow(type, seed, ctx) -> {vol, meta}, the same contract as VoxelCraft.grow_structure's cottage half ("m": 2: the cottage
## palette, cached): front to +Z, a doorway at least 16 x 30 voxels, a floor to walk on, a fire, a bed. Pure: type, seed
## and wealth; shades by position.

const HomeSpots := preload("res://world/grammar/home_spots.gd")
const Y0 := 10                        # voxels of footing under the ground line
## Width, height over the ground, depth in voxels (1/16 m).
const LOT_SIZES := {
	&"yurt": Vector3i(100, 66, 104), &"yurt_great": Vector3i(132, 92, 144), &"wagon_tent": Vector3i(72, 74, 128), &"khan_tent": Vector3i(168, 128, 128),
	&"boat_longhouse": Vector3i(176, 98, 96), &"naust": Vector3i(84, 78, 116), &"stave_hall": Vector3i(132, 176, 144),
	&"court_house": Vector3i(136, 80, 132), &"dome_house": Vector3i(104, 92, 104), &"wind_house": Vector3i(108, 142, 108), &"dome_temple": Vector3i(152, 176, 148),
	&"stilt_house": Vector3i(124, 128, 128), &"stilt_long": Vector3i(148, 112, 124), &"eel_house": Vector3i(128, 184, 136),
	&"tree_house": Vector3i(136, 176, 166), &"saddle_house": Vector3i(116, 146, 160), &"spirit_house": Vector3i(116, 168, 156),
	&"hold_house": Vector3i(124, 76, 116), &"vent_house": Vector3i(128, 118, 120), &"hold_hall": Vector3i(160, 118, 140),
	&"villa": Vector3i(188, 78, 148), &"insula": Vector3i(124, 140, 116), &"podium_temple": Vector3i(136, 118, 160),
	&"roundhouse": Vector3i(136, 100, 136), &"blackhouse": Vector3i(152, 70, 84), &"broch": Vector3i(140, 170, 144),
	&"wynd_house": Vector3i(94, 194, 122), &"land_house": Vector3i(150, 182, 126),      # StreetHouses: theme-lint: ok, ids of forms
	&"chief_blackhouse": Vector3i(224, 82, 112), &"chief_mead_hall": Vector3i(216, 122, 128), &"water_court": Vector3i(184, 108, 172),      # CultureHalls; theme-lint: ok, ids of forms
	&"village_hall": Vector3i(184, 122, 112), &"polder_hall": Vector3i(184, 128, 144), &"council_longhouse": Vector3i(204, 138, 132),      # theme-lint: ok, ids of forms
	&"bank_house": Vector3i(136, 126, 132), &"argentaria": Vector3i(140, 92, 146), &"money_court": Vector3i(144, 84, 132),
	&"general_store": Vector3i(152, 98, 112), &"clan_store": Vector3i(168, 74, 112), &"stilt_store": Vector3i(148, 124, 148),
	&"stable_yard": Vector3i(212, 98, 212), &"clan_stable": Vector3i(208, 72, 200), &"horse_lines": Vector3i(208, 82, 204),      # theme-lint: ok, ids of forms
	&"fjord_store": Vector3i(132, 102, 118), &"taberna": Vector3i(128, 116, 108), &"spice_store": Vector3i(148, 86, 126),
	&"trade_tent": Vector3i(176, 74, 130), &"canopy_store": Vector3i(152, 136, 170), &"burrow_store": Vector3i(168, 72, 120),
	&"hold_store": Vector3i(152, 84, 116), &"basilica": Vector3i(176, 122, 196), &"ziggurat_court": Vector3i(184, 158, 226),
	&"common_oven": Vector3i(100, 78, 88), &"wash_house": Vector3i(128, 62, 104),
	&"manor_farm": Vector3i(272, 124, 264), &"fjord_farm": Vector3i(264, 106, 256), &"villa_farm": Vector3i(272, 106, 264),      # theme-lint: ok, ids of forms
	&"burrow": Vector3i(124, 66, 108), &"burrow_long": Vector3i(164, 62, 108), &"hat_house": Vector3i(96, 140, 96),
}

## What is not lived in and makes a quarter known from its way in: grown like the houses, no room behind a door.
const THING_SIZES := {
	&"jetty": Vector3i(108, 50, 176), &"spoil_heap": Vector3i(188, 94, 144), &"salt_pans": Vector3i(168, 76, 184), &"hide_frames": Vector3i(116, 46, 176),
	&"gate_hearth": Vector3i(76, 92, 48), &"gate_clan": Vector3i(92, 76, 36), &"gate_fjord": Vector3i(116, 98, 36), &"gate_imperial": Vector3i(96, 92, 44),
	&"gate_well": Vector3i(108, 114, 36), &"gate_fen": Vector3i(92, 76, 32), &"gate_steppe": Vector3i(100, 104, 28), &"gate_canopy": Vector3i(112, 104, 40),
	&"gate_hedge": Vector3i(100, 82, 28), &"gate_forge": Vector3i(100, 82, 52),      # theme-lint: ok, ids of forms
	&"saw_pit": Vector3i(112, 104, 100), &"board_shed": Vector3i(132, 64, 76), &"goose_house": Vector3i(100, 38, 104), &"midden": Vector3i(92, 40, 80),
	&"ferry_stage": Vector3i(88, 56, 160), &"smokehouse": Vector3i(88, 88, 100), &"shoeing_frame": Vector3i(92, 72, 92), &"road_bar": Vector3i(128, 86, 48),
	&"sack_hoist": Vector3i(80, 116, 92), &"slag_heap": Vector3i(116, 48, 108), &"dye_vats": Vector3i(148, 60, 88), &"shearing_floor": Vector3i(112, 54, 96),
	&"weigh_house": Vector3i(100, 106, 108), &"great_pens": Vector3i(232, 40, 220), &"fruit_press": Vector3i(108, 92, 96),      # QuarterThings
	&"long_table": Vector3i(100, 48, 96), &"candle_stand": Vector3i(76, 54, 60), &"stockade_gate": Vector3i(136, 88, 64), &"stall_posts": Vector3i(116, 40, 120),
	&"harbour_crane": Vector3i(92, 172, 164), &"net_loft": Vector3i(84, 124, 100), &"first_stone": Vector3i(64, 58, 64), &"yard_gate": Vector3i(120, 62, 40), &"rag_shelter": Vector3i(84, 48, 80), &"bout_ring": Vector3i(152, 60, 152),
	&"lamp_string": Vector3i(136, 100, 34),
	&"village_cross": Vector3i(88, 118, 88), &"well_house": Vector3i(80, 88, 84), &"wash_stage": Vector3i(120, 44, 88), &"stray_pound": Vector3i(120, 44, 124),
	&"village_stocks": Vector3i(72, 54, 66), &"bench_tree": Vector3i(140, 146, 140), &"notice_post": Vector3i(56, 64, 44), &"bier_house": Vector3i(80, 84, 88),
	&"charcoal_clamp": Vector3i(92, 52, 96),
	&"conduit_house": Vector3i(88, 104, 92), &"arcade": Vector3i(160, 78, 64), &"weigh_beam": Vector3i(84, 72, 56), &"guild_boards": Vector3i(124, 76, 44),      # theme-lint: ok, ids of forms
	&"corner_stone": Vector3i(40, 34, 40), &"wall_lamp": Vector3i(20, 76, 32), &"toll_court": Vector3i(172, 68, 104), &"old_steps": Vector3i(84, 66, 124),
	&"terrace_garden": Vector3i(104, 50, 96), &"gutter_mouth": Vector3i(48, 26, 44),      # CommonThings
	&"great_round": Vector3i(88, 300, 88), &"great_round_high": Vector3i(108, 470, 108), &"great_square": Vector3i(88, 300, 88), &"great_square_high": Vector3i(108, 470, 108), &"great_dark": Vector3i(88, 300, 88), &"great_dark_high": Vector3i(108, 470, 108),
	&"great_pale": Vector3i(88, 300, 88), &"great_pale_high": Vector3i(108, 470, 108), &"great_stave": Vector3i(88, 300, 88), &"great_stave_high": Vector3i(108, 470, 108), &"great_slim": Vector3i(88, 300, 88), &"great_slim_high": Vector3i(108, 470, 108),      # theme-lint: ok, ids of forms (GreatTowers)
}

const STREETS := "res://world/structures/street_houses.gd"      # what stands wall to wall in a town: the same strokes again

const HALLS := "res://world/structures/culture_halls.gd"        # the houses a community is known by: more forms on the same strokes

const THINGS := "res://world/structures/quarter_things.gd"      # what is worked at in a quarter: the same strokes again
const TOWERS := "res://world/structures/great_towers.gd"      # the tower of a castle, by people and rank
const COMMONS := "res://world/structures/common_things.gd"      # what stands on a village's and a town's common ground

## Pieces of a people's town wall (SettlementCity wall_part, rules town_cultures "wall_swap"): grown like the houses, not lived in.
const WALL_SIZES := {
	&"wall_ashlar": Vector3i(128, 100, 40), &"gate_ashlar": Vector3i(128, 176, 112), &"tower_square": Vector3i(84, 168, 84),
}

var vol: VoxelVolume
var pal: VoxelPalette
var sd := 1
var wealth := 1
var rooms := 0                       # the journey's rooms (RoomsSwitch): 0 as they were
var sold := false                    # one the player may buy (OwnRoom): as its builder drew it
var own_things: Array = []            # where its people's own things stand (HomeSpots), found before the rest is set out
var set_rows: Array = []            # where HouseFill set its pieces (HouseFill._tell)
var homely := true                   # somebody lives here: false in a house used as something else, which needs its floor (HouseFill)
var turned := false                  # its bed stands right of the fire and its chest left (HouseFill's `turn`)
var cleared := false                 # its rooms bring their own pieces (HouseFill)
var pieces: RoomPieces = null        # which voxels are one piece of furniture (RoomFit, the rooms' audit); null: nobody asks
var w := 0
var h := 0
var d := 0
var cx := 0
var cz := 0
var uses := []                         # [what, [[x, z], ..]]: what the house is for, and where one stands to it (HouseRoom)
var board := []                        # [x, y, z] of its sign over the street
var works := []                        # [what, x, y, z, look x, look z]: who works at it stands there (QuarterThings)
var keeps := []                        # [species, x, z, radius]: beasts kept in it
var shut := false                      # by night: a bar is down
var afloat := false                    # only what stands on the bed goes down with ctx.foot
var door := []                        # [x, y, z, w, h] in the form's own frame (y over the ground)
var hearth := Vector3i(-1, 0, 0)      # the fire on the floor: its smoke leaves by the hole over it
var smoke := Vector3i(-1, 0, 0)       # the first empty voxel over the smoke's way out (x < 0: none, no fire is kept there)


static func has_type(t: StringName) -> bool:
	return LOT_SIZES.has(t) or WALL_SIZES.has(t) or THING_SIZES.has(t)


static func grow(t: StringName, seed_v: int, ctx: Dictionary, told: RoomPieces = null) -> Dictionary:
	var f := CultureForms.new()
	if not f.has_method("_" + String(t)):
		f = (load(HALLS) as GDScript).new() as CultureForms
	if not f.has_method("_" + String(t)):
		f = (load(THINGS) as GDScript).new() as CultureForms
	if not f.has_method("_" + String(t)):
		f = (load(COMMONS) as GDScript).new() as CultureForms
	if not f.has_method("_" + String(t)):
		f = (load(STREETS) as GDScript).new() as CultureForms
	if not f.has_method("_" + String(t)):
		f = (load(TOWERS) as GDScript).new() as CultureForms
	return grow_form(f, t, LOT_SIZES.get(t, WALL_SIZES.get(t, THING_SIZES.get(t, Vector3i.ONE))), seed_v, ctx, told)


## The form `f` draws under the name `t` (its method `_<t>`), in a volume of `lot`.
static func grow_form(f: CultureForms, t: StringName, lot: Vector3i, seed_v: int, ctx: Dictionary, told: RoomPieces = null) -> Dictionary:
	f.shut = bool(ctx.get("shut", false))
	f.sd = seed_v
	f.rooms = int(ctx.get("rooms", 0))
	f.wealth = clampi(int(ctx.get("wealth", 1)), 0, 3)
	f.sold = bool((ctx.get("home", {}) as Dictionary).get("own", false))
	f.cleared = f.rooms >= RoomsSwitch.LIVED_IN and not f.sold and HouseFill.clears(String(t), String(ctx.get("use", "home")))
	f.homely = f.rooms < RoomsSwitch.LIVED_IN or f.sold or not HouseFill.takes(String(t)) or String(ctx.get("use", "home")) == "home"
	f.turned = f.rooms >= RoomsSwitch.LIVED_IN and not f.sold and seed_v % 2 == 1 and bool((HouseFill.rows().get(String(t), {}) as Dictionary).get("turn", false))
	f.w = lot.x
	f.h = lot.y
	f.d = lot.z
	f.cx = lot.x / 2
	f.cz = lot.z / 2
	f.vol = VoxelVolume.new()
	f.vol.create(Vector3i(lot.x, lot.y + Y0 + 2, lot.z))
	f.pal = VoxelPalette.new(&"cottage")
	f.pal.apply_to(f.vol)
	var fit := f.rooms >= 1 and RoomFit.takes(String(t))
	f.pieces = ctx.get("pieces", told)              # `told`: asked for its furniture alone (OwnRoom)
	if fit and not is_instance_valid(f.pieces):
		f.pieces = RoomPieces.new()
	f.call("_" + String(t))
	var set_out := {}
	var fire := _fire_piece(f.pieces)
	if fit and not f.door.is_empty() and LOT_SIZES.has(t):
		var use_at: Array = f.uses.map(func(u: Array) -> Dictionary:
			return {"kind": String(u[0]), "staff": String(u[0]) in RoomAudit.STAFF, "at": (u[1] as Array).map(func(q: Array) -> Vector2i: return Vector2i(int(q[0]), int(q[1])))})
		set_out = RoomFit.settle(f.vol, RoomAudit.solid_of(f.pal), f.pieces, Vector3i(int(f.door[0]), int(f.door[1]) + Y0, int(f.door[2])), Vector2i(0, 1), use_at,
			RoomAudit.is_public(String(t)), RoomFit.MENDS.get(String(t), []))
		var fire_now := _fire_piece(f.pieces)            # (the fitting may have moved the hearth: its smoke goes with it)
		if fire.x > -9999 and fire_now.x > -9999 and f.hearth.x >= 0:
			f.hearth += Vector3i(fire_now.x - fire.x, 0, fire_now.z - fire.z)
	if int(ctx.get("spots", 0)) > 0 and not f.sold and not f.door.is_empty() and HouseFill.one_floor(String(t)):      # its people's own things first, what every house has round them
		var first := {"front_door": [int(f.door[0]), int(f.door[1]) + Y0, int(f.door[2])], "uses": f.uses, "off": HouseFill.ring_of(String(t), f)}
		HomeSpots.mark(f.vol, first, f.pal)
		f.own_things = first.get("spots", [])
	var filled_with: Array = HouseFill.fill(f, String(t), String(ctx.get("use", "home")), f.sold) if f.rooms >= RoomsSwitch.LIVED_IN else []      # a house for sale is bare: its buyer furnishes it
	if f.smoke.x < 0 and f.hearth.x >= 0:
		f._smoke_hole(f.hearth.x, f.hearth.z)
	var cut := 0
	for r: Array in loose_runs(f.vol, Y0):                      # a rope's end, a spoke: what nothing holds is trimmed
		var x := int(r[0]) % lot.x
		var z := int(r[0]) / lot.x
		f.vol.fill_box(Vector3i(x, int(r[1]), z), Vector3i(x, int(r[2]), z), 0)
		cut += int(r[2]) - int(r[1]) + 1
	var dr: Array = f.door
	if dr.is_empty():                                # a gate: one goes through in its middle
		dr = [f.cx, 1, f.d - 1, 40, 50]
	var foot := 0                                    # how far under its first footing it goes down
	if THING_SIZES.has(t) and not f.works.is_empty():
		foot = clampi(int(ctx.get("foot", 0)), 0, 40)
		f.root(foot)
	var gy := Y0 + foot
	var meta := {"m": 2, "smoke": [f.smoke.x, f.smoke.y + gy, f.smoke.z] if f.smoke.x >= 0 else [], "size": [lot.x, lot.y + gy + 2, lot.z], "lo": [0, 0, 0], "hi": [lot.x - 1, lot.y + gy + 1, lot.z - 1], "y0": gy, "pruned": cut,
		"front_door": [int(dr[0]), int(dr[1]) + gy, int(dr[2]), int(dr[3]), int(dr[4])]}
	if not f.works.is_empty():
		meta["works"] = f.works
	if not f.keeps.is_empty():
		meta["keeps"] = f.keeps
	if ctx.has("pieces") and not set_out.is_empty():
		meta["fit"] = set_out
	if not filled_with.is_empty():
		meta["filled"] = filled_with
	if not f.set_rows.is_empty():
		meta["set"] = HouseFill.above(f.set_rows, gy)      # where each piece stands and the way it looks, for who draws it finer (ROOMS)
	if not f.uses.is_empty():
		meta["uses"] = f.uses
	if not f.board.is_empty():
		meta["sign"] = [int(f.board[0]), int(f.board[1]) + gy, int(f.board[2])]
	if int(ctx.get("spots", 0)) > 0 and not f.sold:
		if not f.own_things.is_empty():
			meta["spots"] = f.own_things
		HomeSpots.mark(f.vol, meta, f.pal)
	if int(ctx.get("grain", 0)) > 0:
		WallGrain.work(f.vol, f.pal)
	return {"vol": f.vol, "meta": meta}


## Takes all that stands on the ground down to the bottom of the volume, `more` voxels under where it ended: on a slope nothing is
## left in the air.
func root(more: int) -> void:
	var s := vol.get_size()
	var lay := s.x * s.z
	if more > 0:
		var data := PackedByteArray()
		data.resize(more * lay)
		data.append_array(vol.get_data())
		vol = VoxelVolume.new()
		vol.create(Vector3i(s.x, s.y + more, s.z))
		pal.apply_to(vol)
		vol.set_data(data)
	var all := vol.get_data()
	for c in lay:
		var y := more
		while y <= more + Y0 and all[y * lay + c] == 0:
			y += 1
		if y == 0 or y > more + Y0 or (afloat and y > more):
			continue
		vol.fill_box(Vector3i(c % s.x, 0, c / s.x), Vector3i(c % s.x, y - 1, c / s.x), all[y * lay + c])


## Where somebody works at a thing, as the thing stands: [{what, at: Vector3, look: Vector3}], metres in the prefab's own space
## (VoxelCraft.finish_structure). `at` lies on what he stands on.
static func places(meta: Dictionary) -> Array:
	var off := Vector3(-float(int(meta["size"][0])) * 0.5, -float(int(meta["y0"])), -float(int(meta["size"][2])) * 0.5)
	var out: Array = []
	for r: Array in meta.get("works", []):
		var y := float(int(r[2]) + int(meta["y0"]))
		out.append({"what": r[0], "at": (Vector3(float(r[1]) + 0.5, y, float(r[3]) + 0.5) + off) / 16.0,
			"look": (Vector3(float(r[4]) + 0.5, y, float(r[5]) + 0.5) + off) / 16.0})
	return out


# ------------------------------------------------------------------ strokes

## Voxels no chain of neighbours ties to the footing: the upright runs of every column, joined where runs of neighbouring
## columns overlap, spread from the runs that reach the ground.
static func loose_runs(v: VoxelVolume, y_ground: int) -> Array:
	var s := v.get_size()
	var data := v.get_data()
	var lay := s.x * s.z
	var runs: Array = []                       # [column, y0, y1]
	var of_col: Array = []
	of_col.resize(lay)
	var open := PackedInt32Array()
	var tied := PackedByteArray()
	for c in lay:
		var mine := PackedInt32Array()
		var y := 0
		while y < s.y:
			if data[y * lay + c] == 0:
				y += 1
				continue
			var y0 := y
			while y < s.y and data[y * lay + c] != 0:
				y += 1
			mine.append(runs.size())
			if y0 <= y_ground + 1:
				open.append(runs.size())
				tied.append(1)
			else:
				tied.append(0)
			runs.append([c, y0, y - 1])
		of_col[c] = mine
	while not open.is_empty():
		var r: Array = runs[open[open.size() - 1]]
		open.resize(open.size() - 1)
		var c2 := int(r[0])
		var x := c2 % s.x
		for n: int in [c2 - 1 if x > 0 else -1, c2 + 1 if x < s.x - 1 else -1, c2 - s.x, c2 + s.x]:
			if n < 0 or n >= lay:
				continue
			for q: int in of_col[n]:
				if tied[q] == 0 and int(runs[q][1]) <= int(r[2]) and int(runs[q][2]) >= int(r[1]):
					tied[q] = 1
					open.append(q)
	var loose: Array = []
	for k in runs.size():
		if tied[k] == 0:
			loose.append(runs[k])
	return loose


func rnd(k: int) -> float:
	return RealmRng.draw_f01(sd, 0, 83, k)


func put(x: int, y: int, z: int, g: StringName) -> void:
	_lay(x, y + Y0, z, pal.pick(g, x, y, z))


func _lay(x: int, y: int, z: int, id: int) -> void:
	if is_instance_valid(pieces) and x >= 0 and y >= 0 and z >= 0 and x < w and z < d and y < h + Y0 + 2:
		pieces.note(Vector3i(x, y, z), vol.get_voxel(x, y, z), id)
	vol.set_voxel(x, y, z, id)


## What is drawn until `_done` is one piece of furniture.
func _piece(kind: StringName) -> void:
	if is_instance_valid(pieces):
		pieces.open(kind)


func _done() -> void:
	if is_instance_valid(pieces):
		pieces.close()


func shade(x: int, y: int, z: int, g: StringName, i: int) -> void:
	var ids: Array = pal.groups[g]
	_lay(x, y + Y0, z, int(ids[posmod(i, ids.size())]))


## Cloth on a slope: two thick, so that each step of it holds the next.
func cloth(x: int, y: int, z: int, i: int) -> void:
	shade(x, y, z, &"rug", i)
	shade(x, y - 1, z, &"rug", i)


func gone(x: int, y: int, z: int) -> void:
	_lay(x, y + Y0, z, 0)


func filled(x: int, y: int, z: int) -> bool:
	return vol.get_voxel(x, y + Y0, z) != 0


func box(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, g: StringName) -> void:
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				put(x, y, z, g)


func clear(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	if is_instance_valid(pieces) and not pieces.layers.is_empty():
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				for x in range(x0, x1 + 1):
					gone(x, y, z)
		return
	vol.fill_box(Vector3i(x0, y0 + Y0, z0), Vector3i(x1, y1 + Y0, z1), 0)


## Laid stone: courses `ch` high, blocks `bl` long, joints a shade down.
func stone(x: int, y: int, z: int, g: StringName, along: int, ch := 5, bl := 10) -> void:
	var c := int(floor(float(y) / float(ch)))
	var joint := posmod(y, ch) == 0 or posmod(along + c * (bl / 2), bl) == 0
	if joint:
		shade(x, y, z, g, 1)
	else:
		shade(x, y, z, g, int(VoxelVolume.hash3(c * 7, int(floor(float(along + c * (bl / 2)) / float(bl))) * 3 + sd % 7, 5) * 2.99) * 2)


## An upright cylinder's shell or fill between radii r0 and r1.
func drum(x: float, z: float, y0: int, y1: int, r0: float, r1: float, g: StringName, laid := false) -> void:
	for iz in range(int(floor(z - r1)), int(ceil(z + r1)) + 1):
		for ix in range(int(floor(x - r1)), int(ceil(x + r1)) + 1):
			var dx := float(ix) - x
			var dz := float(iz) - z
			var r := sqrt(dx * dx + dz * dz)
			if r > r1 or r < r0:
				continue
			for y in range(y0, y1 + 1):
				if laid:
					stone(ix, y, iz, g, int((atan2(dz, dx) + PI) * r1))
				else:
					put(ix, y, iz, g)


## A post from the ground (or y0) up.
func post(x: int, y0: int, z: int, y1: int, r: int, g: StringName) -> void:
	for y in range(y0, y1 + 1):
		for iz in range(z - r, z + r + 1):
			for ix in range(x - r, x + r + 1):
				if r < 2 or absi(ix - x) + absi(iz - z) < r * 2:
					put(ix, y, iz, g)


## A thick line between two points.
func rod(a: Vector3, b: Vector3, r: float, g: StringName) -> void:
	var n := int(ceil(a.distance_to(b) * 1.4)) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / float(n))
		for y in range(int(floor(p.y - r)), int(ceil(p.y + r)) + 1):
			for z in range(int(floor(p.z - r)), int(ceil(p.z + r)) + 1):
				for x in range(int(floor(p.x - r)), int(ceil(p.x + r)) + 1):
					if Vector3(x, y, z).distance_to(p) <= r + 0.35 and x >= 0 and z >= 0 and x < w and z < d and y < h:
						put(x, y, z, g)


## A roof (or a dome) over a disc: `f` gives the outer height at distance r; `t` thick; `bands` of shade.
func round_roof(x: float, z: float, r1: float, t: int, g: StringName, f: Callable, band := 5) -> void:
	for iz in range(int(floor(z - r1)), int(ceil(z + r1)) + 1):
		for ix in range(int(floor(x - r1)), int(ceil(x + r1)) + 1):
			var r := Vector2(float(ix) - x, float(iz) - z).length()
			if r > r1:
				continue
			var top := float(f.call(r))
			var nxt := float(f.call(minf(r + 1.0, r1)))
			for y in range(int(floor(minf(top, nxt) - float(t))), int(round(top)) + 1):
				shade(ix, y, iz, g, int(floor(float(y) / float(band))) + int(VoxelVolume.hash3(ix, y, iz) * 1.6))


## A door hole in a wall facing +Z, framed; `arch` rounds its head.
func doorway(x: int, y: int, z0: int, z1: int, ww: int, hh: int, frame: StringName, arch := false) -> void:
	ww = maxi(ww, 20)                                  # a way in no narrower than 1.3 m
	if arch:
		hh = maxi(hh, ww / 2 + 30)                       # ... at the height of a head too
	var hw := ww / 2
	for z in range(z0, z1 + 1):
		for iy in range(y, y + hh + 3):
			for ix in range(x - hw - 2, x + hw + 3):
				var in_x := ix >= x - hw and ix <= x + hw
				var lim := hh
				if arch:
					var q := float(ix - x) / float(hw + 1)
					lim = hh - hw + int(round(sqrt(maxf(1.0 - q * q, 0.0)) * float(hw)))
				if in_x and iy - y < lim:
					gone(ix, iy, z)
				elif z == z1 and (iy - y < hh or arch) and filled(ix, iy, z):
					put(ix, iy, z, frame)
	door = [x, y, z1, ww, hh]


func window(x: int, y: int, z: int, ww: int, hh: int, frame: StringName, axis := 0) -> void:
	for iy in range(y - 1, y + hh + 1):
		for k in range(-ww / 2 - 1, ww / 2 + 2):
			var edge := iy < y or iy >= y + hh or absi(k) > ww / 2
			var g: StringName = frame if edge else (&"doak" if k == 0 or posmod(iy - y, 6) == 5 else &"pane")
			if axis == 0:
				put(x + k, iy, z, g)
			else:
				put(x, iy, z + k, g)


## Where the hearth lies among the pieces of a house that was fitted out; (-9999, 0, 0): none.
static func _fire_piece(led: RoomPieces) -> Vector3i:
	if is_instance_valid(led):
		for p: Dictionary in led.list:
			if String(p["kind"]) == "interior_hearth" and int(p["n"]) > 0:
				return p["lo"]
	return Vector3i(-9999, 0, 0)


## The hole in the roof over a fire at (x, z): a sooty collar on the roof where it is even, as near over the fire as a pole, a
## ridge piece or a flag lets it.
func _smoke_hole(x: int, z: int) -> void:
	var best := INF
	var at := Vector2i(x, z)
	for dx in range(-14, 15, 2):
		for dz in range(-14, 15, 2):
			var lo := 9999
			var hi := -9999
			for v: Vector2i in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2)]:
				var t := roof_top(x + dx + v.x, z + dz + v.y)
				lo = mini(lo, t)
				hi = maxi(hi, t)
			var cost := float(hi - lo) * 3.0 + Vector2(dx, dz).length() * 0.6 - float(hi) * 0.15
			if lo > 20 and cost < best:
				best = cost
				at = Vector2i(x + dx, z + dz)
	if best == INF:
		return
	var top := -9999
	for ix in range(-3, 4):
		for iz in range(-3, 4):
			if ix * ix + iz * iz <= 10:
				top = maxi(top, roof_top(at.x + ix, at.y + iz))
	for ix2 in range(-3, 4):
		for iz2 in range(-3, 4):
			var r2 := ix2 * ix2 + iz2 * iz2
			if r2 > 10:
				continue
			for y in range(roof_top(at.x + ix2, at.y + iz2) - 1, top + (3 if r2 > 4 else 1)):      # a collar, its middle a little lower
				put(at.x + ix2, y, at.y + iz2, &"soot")
	smoke = Vector3i(at.x, top + 1, at.y)


## The highest filled voxel of a column (-9999: none).
func roof_top(x: int, z: int) -> int:
	if x < 0 or z < 0 or x >= w or z >= d:
		return -9999
	for y in range(h, 0, -1):
		if filled(x, y, z):
			return y
	return -9999


## What makes it lived in: a fire on a stone ring, a bed, a chest, a mat.
func furnish(x: int, y: int, z: int, half: int, cloth: StringName) -> void:
	if cleared:
		return
	_piece(&"interior_hearth")
	hearth = Vector3i(x, y, z)
	for a in range(-5, 6):
		for b in range(-5, 6):
			var r2 := a * a + b * b
			if r2 <= 26:
				put(x + a, y, z + b, &"cobble" if r2 > 12 else &"ember")
	put(x, y + 1, z, &"ember")
	rod(Vector3(x - 3, y + 1, z - 2), Vector3(x + 3, y + 2, z + 2), 0.6, &"char")
	_done()
	if not homely:
		return
	# bed against the back, left; a chest, right; a stool: each as far out as the walls let it, so the floor stays open
	var b0 := shove(Vector3i(x + 7 if turned else x - 18, y, z - 14), Vector3i(12, 9, 23), Vector2i(1 if turned else -1, -1))
	_piece(&"bed")
	box(b0.x, y, b0.z, b0.x + 11, y + 4, b0.z + 22, &"plank")
	box(b0.x + 1, y + 5, b0.z + 1, b0.x + 10, y + 6, b0.z + 21, cloth)
	box(b0.x + 1, y + 7, b0.z + 1, b0.x + 10, y + 8, b0.z + 5, &"linen")
	_done()
	var c0 := shove(Vector3i(x - 19 if turned else x + 7, y, z - 8), Vector3i(13, 9, 9), Vector2i(-1 if turned else 1, -1))
	_piece(&"chest")
	box(c0.x, y, c0.z, c0.x + 12, y + 7, c0.z + 7, &"oak")
	box(c0.x, y + 4, c0.z + 8, c0.x + 12, y + 4, c0.z + 8, &"iron")
	_done()
	var s0 := shove(Vector3i(x + 7, y, z + 3), Vector3i(8, 7, 8), Vector2i(1, 0))
	_piece(&"block")
	box(s0.x, y, s0.z, s0.x + 7, y + 5, s0.z + 7, &"plank")
	_done()


## A piece `size` large, set down at `at` inside the room, pushed out along `way` (across, then along the back) until a wall, the
## edge of the floor or another piece stops it. Returns its low corner.
func shove(at: Vector3i, size: Vector3i, way: Vector2i) -> Vector3i:
	var p := at
	if not _stands(p, size):                    # a small room: the nearest spot that takes it
		var best := INF
		for dx in range(-16, 17, 2):
			for dz in range(-16, 17, 2):
				var t := at + Vector3i(dx, 0, dz)
				if absf(dx) + absf(dz) < best and _stands(t, size):
					best = absf(dx) + absf(dz)
					p = t
	for turn in 2:                              # both ways at once where it can, then each to its own wall
		for step: Vector2i in ([way] if turn == 0 else [Vector2i(0, way.y), Vector2i(way.x, 0)]):
			if step == Vector2i.ZERO:
				continue
			for _k in 90:
				var q := p + Vector3i(step.x, 0, step.y)
				if not _stands(q, size):
					break
				p = q
	return p


func _stands(q: Vector3i, size: Vector3i) -> bool:
	for ix in range(q.x, q.x + size.x):
		for iz in range(q.z, q.z + size.z):
			if (ix > q.x and ix < q.x + size.x - 1 and iz > q.z and iz < q.z + size.z - 1) and (ix + iz) % 4 != 0:
				continue                              # the rim, and one in four within
			if not filled(ix, q.y - 1, iz):
				return false
			for iy in range(q.y, q.y + size.y):
				if filled(ix, iy, iz):
					return false
	return true


func rug(x: int, y: int, z: int, a: int, b: int) -> void:
	for iz in range(z - b, z + b + 1):
		for ix in range(x - a, x + a + 1):
			var e := mini(a - absi(ix - x), b - absi(iz - z))
			shade(ix, y, iz, &"rug", 2 if e < 2 else (1 if e < 4 else (2 if posmod(ix + iz, 8) == 0 else 0)))


func steps(x: int, z0: int, y: int, half_w: int, g: StringName) -> void:
	# down from height y at z0 towards +Z, two voxels a step, four deep; three where the lot is too short to come down so
	var yy := y - 2
	var z := z0
	var run := 4 if yy - 2 * ((d - z0) / 4) <= 2 else 3
	while yy >= 0 and z + run - 1 < d:
		box(x - half_w, maxi(yy - 3, 0), z, x + half_w, yy, z + run - 1, g)
		yy -= 2
		z += run


# ------------------------------------------------------------------ steppe riders

func _felt(x: int, z: int, r: float, wall: int, rise: int, bands: int) -> void:
	drum(x, z, -4, -1, 0.0, r + 1.0, &"dirt")
	drum(x, z, 0, 0, 0.0, r - 1.0, &"plank")
	drum(x, z, 0, wall, r - 2.0, r, &"canvas")
	for iz in range(int(z - r) - 1, int(z + r) + 2):
		for ix in range(int(x - r) - 1, int(x + r) + 2):
			var v := Vector2(ix - x, iz - z)
			var rr := v.length()
			if rr > r - 1.2 and rr <= r + 0.9:
				var a := atan2(v.y, v.x)
				for b in bands:
					var y := 6 + b * (wall - 12) / maxi(bands - 1, 1)
					put(ix, y, iz, &"ligger")
				for k in range(wall - 6, wall):                    # the painted band under the eave
					var tri := absi(posmod(int(a * r / 1.0), 12) - 6)
					shade(ix, k, iz, &"rug", 1 if tri > k - wall + 6 else 0)
	# the felt roof: a low cone that rounds off to the crown ring
	round_roof(x, z, r + 3.0, 2, &"canvas", func(q: float) -> float:
		var t := 1.0 - q / (r + 3.0)
		return float(wall) - 1.0 + float(rise) * (1.0 - (1.0 - t) * (1.0 - t) * 0.55 - (1.0 - t) * 0.45), 9)
	for k2 in 12:                                                  # ropes over it
		var dv := Vector2(cos(float(k2) * TAU / 12.0), sin(float(k2) * TAU / 12.0))
		for q2 in range(8, int(r) + 3):
			var t2 := 1.0 - float(q2) / (r + 3.0)
			var yy := int(round(float(wall) - 1.0 + float(rise) * (1.0 - (1.0 - t2) * (1.0 - t2) * 0.55 - (1.0 - t2) * 0.45)))
			put(x + int(round(dv.x * q2)), yy + 1, z + int(round(dv.y * q2)), &"ligger")
	drum(x, z, wall + rise - 3, wall + rise + 1, 5.0, 8.0, &"rpaint")
	drum(x, z, wall + rise - 6, wall + rise + 3, 0.0, 4.6, &"soot")
	smoke = Vector3i(x, wall + rise + 4, z)
	clear(x - 3, 1, z - 3, x + 3, 20, z + 3)


func _yurt_door(x: int, z: int, r: int, hh: int) -> void:
	box(x - 11, 0, z + r - 4, x + 11, hh + 4, z + r + 1, &"rpaint")
	box(x - 9, 0, z + r + 1, x + 9, hh + 2, z + r + 1, &"ochre")
	doorway(x, 1, z + r - 6, z + r + 1, 16, hh, &"rpaint")
	box(x - 8, 0, z + r - 5, x + 8, 0, z + r + 3, &"plank")
	for y in range(8, hh):                                         # the door rug, tied aside
		box(x - 10, y, z + r + 2, x - 8, y, z + r + 2, &"rug")


func _yurt() -> void:
	var r := 42
	_felt(cx, cz - 2, r, 32, 26, 3)
	_yurt_door(cx, cz - 2, r, 30)
	rug(cx, 1, cz + 4, 12, 22)
	furnish(cx, 1, cz - 4, 24, &"rug")
	# saddle on its rail by the door
	post(cx + 30, 0, d - 8, 14, 1, &"wood")
	post(cx + 44, 0, d - 8, 14, 1, &"wood")
	box(cx + 29, 14, d - 9, cx + 45, 15, d - 7, &"wood")
	box(cx + 33, 16, d - 11, cx + 41, 18, d - 5, &"rpaint")


func _yurt_great() -> void:
	var z := cz - 8
	var r := 56
	_felt(cx, z, r, 40, 34, 4)
	_yurt_door(cx, z, r, 32)
	# the porch cloth on two painted poles, horse-tail standards either side
	for x: int in [cx - 22, cx + 22]:
		post(x, 0, z + r + 20, 39, 1, &"rpaint")
		for y in range(40, 46):
			put(x, y, z + r + 20, &"ochre")
	for iz in range(z + r - 2, z + r + 22):
		var sag := int(round(4.0 * sin(float(iz - z - r) / 22.0 * PI)))
		for ix in range(cx - 23, cx + 24):
			cloth(ix, 42 - sag - (iz - z - r) / 6, iz, 1 if posmod(ix, 12) < 6 else 0)
	for x2: int in [cx - 50, cx + 50]:
		post(x2, 0, z + r + 12, 82, 1, &"wood")
		drum(x2, z + r + 12, 74, 82, 0.0, 3.4, &"char")
		drum(x2, z + r + 12, 83, 85, 0.0, 2.0, &"ochre")
		for y2 in range(52, 74):
			box(x2 + 2, y2, z + r + 12, x2 + 2 + (y2 - 50) / 2, y2, z + r + 12, &"rpaint")
	rug(cx, 1, z + 8, 16, 34)
	furnish(cx, 1, z - 6, 32, &"rug")


func _wheel(x: int, y: int, z: int, r: int) -> void:
	for dy in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var q := sqrt(float(dy * dy + dz * dz))
			if q <= r and (q >= r - 2 or absi(dy) <= 0 or absi(dz) <= 0 or absi(absi(dy) - absi(dz)) <= 0) or q < 3.0:
				if y + dy >= 0:
					put(x, y + dy, z + dz, &"oak")
					put(x + 1, y + dy, z + dz, &"wood")


func _wagon_tent() -> void:
	# A felt tent that never comes off its wagon: high wheels, a long pole, a ladder of boards.
	var z0 := 12
	var z1 := 78
	box(14, 16, z0, w - 15, 19, z1, &"plank")
	box(18, 12, z0 - 2, 21, 15, z1 + 4, &"oak")
	box(w - 22, 12, z0 - 2, w - 19, 15, z1 + 4, &"oak")
	for zz: int in [z0 + 12, z1 - 12]:
		box(8, 12, zz - 1, w - 9, 14, zz + 1, &"oak")
		_wheel(8, 13, zz, 13)
		_wheel(w - 10, 13, zz, 13)
	# barrel tilt of felt over hoops
	var half := 23
	for iz in range(z0, z1 + 1):
		for ix in range(cx - half, cx + half + 1):
			var q := float(ix - cx) / float(half)
			var top := 38 + int(round(26.0 * sqrt(maxf(1.0 - q * q, 0.0))))
			var end := iz <= z0 + 1 or iz >= z1 - 1
			for y in range(20, top + 1):
				if end or absi(ix - cx) >= half - 1 or y >= top - 2:
					var g: StringName = &"canvas"
					if posmod(iz - z0, 16) < 2 and not end:
						g = &"ligger"
					if y >= 34 and y < 38 and not end:
						shade(ix, y, iz, &"rug", 1 if posmod(iz, 8) < 4 else 0)
					else:
						put(ix, y, iz, g)
	clear(cx - half + 2, 20, z0 + 2, cx + half - 2, 37, z1 - 2)
	doorway(cx, 20, z1 - 2, z1, 16, 30, &"rpaint", true)
	steps(cx, z1 + 1, 20, 9, &"plank")
	_piece(&"bed")
	box(cx - 20, 20, z0 + 4, cx - 8, 23, z0 + 30, &"plank")
	box(cx - 19, 24, z0 + 5, cx - 9, 25, z0 + 29, &"rug")
	_done()
	_piece(&"chest")
	box(cx + 8, 20, z0 + 4, cx + 19, 28, z0 + 14, &"oak")
	_done()
	drum(cx + 13, z0 + 28, 54, 72, 0.0, 2.6, &"iron")


func _khan_tent() -> void:
	# The khan's pavilion: three peaks of cloth on tall masts, scalloped eaves, guy ropes.
	var peaks: Array = [[34, 78], [cx, 112], [w - 35, 78]]
	for iz in range(8, d - 16):
		for ix in range(6, w - 6):
			var ez := absf(float(iz - (d - 24) / 2 - 8)) / float((d - 24) / 2)
			var best := 30.0
			for p: Array in peaks:
				var q := Vector2(float(ix - int(p[0])) / 1.15, float(iz - (d - 8) / 2) * 0.95).length()
				best = maxf(best, 28.0 + float(int(p[1]) - 28) * exp(-q / 21.0))
			var scallop := 2 if posmod(ix, 12) < 6 else 0
			for y in range(int(best) - 2, int(best) + 1):
				shade(ix, y, iz, &"rug" if posmod(ix, 24) < 12 else &"canvas", 1 if posmod(ix, 24) < 12 else 0)
			if iz == 8 or iz == d - 17 or ix == 6 or ix == w - 7:
				for y2 in range(24 - scallop, 29):
					shade(ix, y2, iz, &"rug", 2)
			if ez > 0.9 or ix <= 8 or ix >= w - 9:
				if iz <= 10 or ix <= 8 or ix >= w - 9 or iz >= d - 19:
					for y3 in range(0, 26):
						put(ix, y3, iz, &"canvas")
	box(8, 0, 10, w - 9, 0, d - 18, &"plank")
	for p2: Array in peaks:
		post(int(p2[0]), 0, (d - 8) / 2, int(p2[1]) + 8, 1, &"rpaint")
		drum(int(p2[0]), (d - 8) / 2, int(p2[1]) + 6, int(p2[1]) + 9, 0.0, 2.6, &"ochre")
		for y4 in range(int(p2[1]) + 1, int(p2[1]) + 6):
			box(int(p2[0]) + 2, y4, (d - 8) / 2, int(p2[0]) + 14 - (y4 % 3), y4, (d - 8) / 2, &"tunic")
	clear(cx - 18, 1, d - 20, cx + 18, 29, d - 14)
	door = [cx, 1, d - 17, 24, 29]
	for x: int in [cx - 20, cx + 20]:
		post(x, 0, d - 12, 30, 1, &"rpaint")
	rug(cx, 1, cz + 14, 14, 34)
	furnish(cx, 1, cz - 8, 36, &"rug")
	box(cx - 10, 1, 14, cx + 10, 8, 26, &"rpaint")
	box(cx - 12, 9, 13, cx + 12, 26, 15, &"ochre")


# ------------------------------------------------------------------ fjordfolk

## A beast head on a rising neck, at a gable's peak, looking out along x (`out` +1 or -1).
func _beast(x: int, y: int, z: int, out: int) -> void:
	rod(Vector3(x, y - 6, z), Vector3(x + out * 7, y + 8, z), 1.6, &"oak")
	rod(Vector3(x + out * 7, y + 8, z), Vector3(x + out * 14, y + 7, z), 1.8, &"oak")
	rod(Vector3(x + out * 9, y + 10, z), Vector3(x + out * 5, y + 14, z), 0.7, &"oak")
	put(clampi(x + out * 11, 0, w - 1), y + 9, z + 2, &"ochre")
	put(clampi(x + out * 11, 0, w - 1), y + 9, z - 2, &"ochre")


func _boat_longhouse() -> void:
	var x0 := 14
	var x1 := w - 15
	var L := float(x1 - x0) * 0.5
	var roofg: StringName = &"turf" if wealth < 3 else &"shingle"
	var wallg: StringName = &"logwall" if rnd(1) < 0.7 else &"plank"
	for ix in range(x0 - 4, x1 + 5):
		var u := float(ix - cx) / L
		var half := 34.0 - 13.0 * u * u                             # the walls bow like a hull
		var ridge := 62.0 + 18.0 * u * u * u * u + 4.0 * u * u          # and the ridge rises to stem and stern
		var eave := 24.0 + 5.0 * u * u
		var inside := ix >= x0 and ix <= x1
		for iz in range(cz - 47, cz + 47):
			var az := absf(float(iz - cz))
			var over := half + 8.0
			if az > over:
				continue
			# a roof that curves in, steeper at the foot
			var t := az / over
			var top := lerpf(ridge, eave - 6.0, pow(t, 0.86))
			for y in range(int(top) - 3, int(top) + 1):
				shade(ix, y, iz, roofg, int(y / 4) + int(VoxelVolume.hash3(ix, y, iz) * 1.7))
			if inside:
				if az <= half and az > half - 3.0:
					for y2 in range(-6, int(eave) + 6):
						if y2 < 4:
							put(ix, y2, iz, &"drystone")
						else:
							shade(ix, y2, iz, wallg, (y2 / 5) % 3 if posmod(y2, 5) != 0 else 3)
				elif az <= half - 3.0:
					put(ix, 0, iz, &"plank")
					put(ix, -1, iz, &"dirt")
					if ix < x0 + 3 or ix > x1 - 3:
						for y3 in range(1, int(top) - 2):
							shade(ix, y3, iz, wallg, 3 if posmod(iz, 6) == 0 else posmod(iz / 6, 3))
	# leaning props down both sides
	for k in 7:
		var px: int = x0 + 10 + k * (x1 - x0 - 20) / 6
		var u2 := float(px - cx) / L
		var hz := 34.0 - 13.0 * u2 * u2
		for s: float in [1.0, -1.0]:
			if s > 0.0 and absi(px - cx) < 16:
				continue
			rod(Vector3(px, 0, cz + s * (hz + 7.0)), Vector3(px, 22, cz + s * (hz + 1.0)), 1.1, &"oak")
	# crossed gable boards with beast heads
	for s2: int in [-1, 1]:
		var gx: int = x0 - 5 if s2 < 0 else x1 + 5
		rod(Vector3(gx, 30, cz - 26), Vector3(gx, 88, cz + 4), 1.2, &"rpaint")
		rod(Vector3(gx, 30, cz + 26), Vector3(gx, 88, cz - 4), 1.2, &"rpaint")
		_beast(clampi(gx - s2 * 4, 16, w - 17), 86, cz, s2)
	# a low porch at the long side's middle
	for ix2 in range(cx - 15, cx + 16):
		for iz2 in range(cz + 28, cz + 45):
			var top2 := 46 - int(absf(float(ix2 - cx)) * 0.95)
			for y5 in range(top2 - 2, top2 + 1):
				shade(ix2, y5, iz2, roofg, y5 / 4)
	clear(cx - 11, 1, cz + 28, cx + 11, 33, cz + 44)
	box(cx - 11, 0, cz + 28, cx + 11, 0, cz + 44, &"plank")
	for x3: int in [cx - 12, cx + 12]:
		post(x3, 0, cz + 43, 34, 1, &"rpaint")
	doorway(cx, 1, cz + 26, cz + 34, 18, 32, &"rpaint")
	for x4: int in [cx - 42, cx + 42]:
		window(x4, 13, cz + 31 - (3 if absi(x4 - cx) > 40 else 0), 6, 6, &"oak")
	# the smoke hole and a long fire
	for lx in range(cx - 13, cx + 14):
		for lz in range(cz - 9, cz + 10):
			var ly := 74 - int(absf(float(lz - cz)) * 0.8)
			shade(lx, ly, lz, roofg, ly / 3)
			shade(lx, ly - 1, lz, roofg, ly / 3)
	for lx2: int in [cx - 11, cx + 11]:
		for lz2: int in [cz - 6, cz + 6]:
			post(lx2, 54, lz2, 69, 1, &"oak")
	_piece(&"interior_hearth")
	for fx in range(-20, 21):
		for fz in range(-4, 5):
			put(cx + fx, 1, cz + fz, &"cobble" if absi(fz) > 2 or absi(fx) > 18 else &"ember")
	hearth = Vector3i(cx, 1, cz)
	_done()
	for s3: int in [-1, 1]:                                              # sleeping benches
		_piece(&"bed")
		box(cx - 60 if s3 < 0 else cx + 26, 1, cz - 22, cx - 26 if s3 < 0 else cx + 60, 6, cz - 12, &"plank")
		box(cx - 58 if s3 < 0 else cx + 28, 7, cz - 21, cx - 28 if s3 < 0 else cx + 58, 7, cz - 13, &"rug")
		_done()


func _naust() -> void:
	# A boat shed: steep roof to the ground, open front, a hull drawn up inside.
	for iz in range(8, d - 14):
		for ix in range(4, w - 4):
			var t := absf(float(ix - cx)) / float(cx - 4)
			var top := 66.0 - 62.0 * pow(t, 0.8)
			for y in range(maxi(int(top) - 3, 0), int(top) + 1):
				shade(ix, y, iz, &"turf", y / 4)
			if iz < 11:
				for y2 in range(0, int(top) - 2):
					shade(ix, y2, iz, &"logwall", posmod(ix / 5, 3))
			elif iz > d - 18 and int(top) > 40:
				for y3 in range(40, int(top) - 2):
					shade(ix, y3, iz, &"logwall", posmod(ix / 5, 3))
	box(6, -1, 10, w - 7, 0, d - 15, &"cobble")
	rod(Vector3(4, 4, d - 13), Vector3(cx + 4, 74, d - 13), 1.2, &"rpaint")
	rod(Vector3(w - 5, 4, d - 13), Vector3(cx - 4, 74, d - 13), 1.2, &"rpaint")
	door = [cx, 1, d - 15, 24, 34]
	for x: int in [14, w - 15]:
		post(x, 0, d - 20, 24, 1, &"oak")
	if cleared:                                                       # kept as something else: no boat lies in the way
		return
	_piece(&"boat")
	for bz: int in [32, 62]:
		box(cx - 3, 1, bz, cx + 3, 6, bz + 2, &"oak")
	for iz2 in range(16, 78):                                         # the boat
		var u := absf(float(iz2 - 47)) / 31.0
		var hw := 11.0 * (1.0 - u * u)
		var rise := 5.0 + 14.0 * u * u * u
		for ix2 in range(int(-hw) - 1, int(hw) + 2):
			var bottom := int(rise + 5.0 * absf(float(ix2)) / 11.0)
			for y4 in range(bottom, bottom + (10 if absf(float(ix2)) > hw - 1.5 else 2)):
				put(cx + ix2, y4, iz2, &"oak")
	_done()


func _stave_hall() -> void:
	# Three roofs one above another, black with tar, dragons at every gable.
	var z := cz - 6
	var tiers: Array = [[54, 58, 18, 46], [36, 40, 58, 88], [20, 22, 100, 128]]
	box(cx - 46, -6, z - 50, cx + 46, 2, z + 50, &"drystone")
	for t: Array in tiers:
		var hx := int(t[0])
		var hz := int(t[1])
		var y0 := int(t[2])
		var y1 := int(t[3])
		var wy := y0 - 18 if y0 > 18 else 3
		for iz in range(z - hz, z + hz + 1):
			for ix in range(cx - hx, cx + hx + 1):
				var q := absf(float(ix - cx)) / float(hx)
				var top := float(y1) - float(y1 - y0) * pow(q, 0.8)
				for y in range(int(top) - 3, int(top) + 1):
					shade(ix, y, iz, &"shingle", 3 - (y / 3) % 2 if (y / 3) % 2 == 0 else 1)
				var ax := absi(ix - cx)
				var az := absi(iz - z)
				if (ax >= hx - 11 and ax <= hx - 9 and az <= hz - 8) or (az >= hz - 10 and az <= hz - 8 and ax <= hx - 9):
					for y2 in range(wy, int(top) - 2):
						shade(ix, y2, iz, &"doak", 0 if posmod(ix + iz, 6) != 0 else 2)
		for s: int in [-1, 1]:
			var gz: int = z + s * (hz + 1)
			rod(Vector3(cx - hx, y0, gz), Vector3(cx, y1 + 2, gz), 1.3, &"oak")
			rod(Vector3(cx + hx, y0, gz), Vector3(cx, y1 + 2, gz), 1.3, &"oak")
			rod(Vector3(cx, y1, gz), Vector3(cx, y1 + 12, gz + s * 6), 1.3, &"oak")
			rod(Vector3(cx, y1 + 12, gz + s * 6), Vector3(cx, y1 + 10, gz + s * 11), 1.3, &"oak")
	rod(Vector3(cx, 126, z), Vector3(cx, 170, z), 2.2, &"doak")
	round_roof(cx, z, 10.0, 3, &"shingle", func(q: float) -> float: return 166.0 - q * 3.4)
	clear(cx - 41, 3, z - 47, cx + 41, 40, z + 47)
	box(cx - 43, 2, z - 48, cx + 43, 2, z + 53, &"plank")
	for px: int in [cx - 30, cx + 30]:
		for pz: int in [z - 28, z, z + 28]:
			post(px, 3, pz, 60, 2, &"doak")
	doorway(cx, 3, z + 46, z + 52, 20, 36, &"rpaint", true)
	steps(cx, z + 53, 3, 12, &"ashlar")
	box(cx - 9, 3, z - 40, cx + 9, 12, z - 32, &"oak")
	box(cx - 2, 13, z - 38, cx + 2, 34, z - 35, &"ochre")
	for lx: int in [cx - 14, cx + 14]:
		box(lx - 1, 3, z - 36, lx + 1, 16, z - 34, &"iron")
		put(lx, 17, z - 35, &"lamp")


# ------------------------------------------------------------------ wellfolk

func _mud_box(x0: int, z0: int, x1: int, z1: int, y1: int, g: StringName, parapet := true) -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var e := mini(mini(ix - x0, x1 - ix), mini(iz - z0, z1 - iz))
			if e < 4:
				# walls lean in a little as they rise
				for y in range(-6, y1 + 1):
					if e >= int(float(y) / 40.0):
						put(ix, y, iz, g)
			else:
				put(ix, 0, iz, &"sand")
				put(ix, y1 - 4, iz, &"ligger")
				put(ix, y1 - 3, iz, g)
			if parapet and e >= 1 and e < 3:
				var crest := 5 if posmod(ix + iz, 14) < 7 else 3
				for y2 in range(y1 + 1, y1 + crest):
					put(ix, y2, iz, g)
	var x: int = x0 + 8
	while x < x1 - 6:                                               # beam ends
		for z: int in [z0 - 1, z0 - 2, z1 + 1, z1 + 2]:
			if z >= 0 and z < d:
				box(x, y1 - 6, z, x + 1, y1 - 5, z, &"wood")
		x += 11


func _dome(x: int, z: int, y: int, r: float, g: StringName, point := 0.0) -> void:
	round_roof(x, z, r, 3, g, func(q: float) -> float:
		var u := q / r
		return float(y) + sqrt(maxf(1.0 - u * u, 0.0)) * r + point * maxf(1.0 - u * 3.0, 0.0), 6)


func _mud_wall() -> StringName:
	return [&"daub", &"sand", &"whitewash"][int(rnd(2) * 2.99)]


func _keyhole(x: int, y: int, z: int, ww: int, hh: int) -> void:
	for iy in range(0, hh):
		for k in range(-ww / 2, ww / 2 + 1):
			var q := float(k) / float(ww / 2 + 1)
			if iy < hh - ww / 2 + int(sqrt(maxf(1.0 - q * q, 0.0)) * float(ww) / 2.0):
				put(x + k, y + iy, z, &"tunic" if (k + iy) % 3 == 0 else &"doak")


func _court_house() -> void:
	var g := _mud_wall()
	var x0 := 8
	var x1 := w - 9
	var z0 := 8
	var z1 := d - 16
	_mud_box(x0, z0, x1, z1, 46, g)
	# the court: open to the sky, a pool, an orange tree, an arcade round it
	var a0 := cx - 24
	var a1 := cx + 24
	var b0 := cz - 24
	var b1 := cz + 16
	clear(a0, 1, b0, a1, 60, b1)
	for iz in range(b0 - 3, b1 + 4):
		for ix in range(a0 - 3, a1 + 4):
			var edge := ix < a0 or ix > a1 or iz < b0 or iz > b1
			if edge:
				for y in range(1, 43):
					var k := posmod((ix - a0) if (iz < b0 or iz > b1) else (iz - b0), 16)
					var q := (float(k) - 8.0) / 6.0
					if absf(q) < 1.0 and y < 22 + int(sqrt(1.0 - q * q) * 8.0):
						gone(ix, y, iz)
					else:
						put(ix, y, iz, g)
			else:
				put(ix, 0, iz, &"ochre" if posmod(ix + iz, 8) < 4 else &"bluewash")
	box(cx - 9, 0, cz - 12, cx + 9, 3, cz + 4, &"bluewash")
	box(cx - 7, 2, cz - 10, cx + 7, 3, cz + 2, &"tunic")
	post(cx + 17, 1, cz - 16, 30, 1, &"trunk")
	vol.fill_blob(Vector3(cx + 17, Y0 + 38, cz - 16), Vector3(11, 9, 11), PackedInt32Array(pal.groups[&"leaf"]), 0.3, sd)
	# shade cloth over half the court, a dome on the corner room, steps to the roof
	for ix2 in range(a0 - 2, cx + 2):
		var sag := int(round(5.0 * sin(float(ix2 - a0) / 26.0 * PI)))
		for iz2 in range(b0 - 2, b1 + 3):
			cloth(ix2, 44 - sag, iz2, 0 if posmod(iz2, 14) < 7 else 2)
	_dome(x0 + 22, z0 + 22, 46, 18.0, &"bluewash" if wealth >= 2 else g, 4.0)
	for k2 in 15:
		box(x1 - 6 - 2, 0, z1 - 8 - k2 * 5, x1 + 6, 4 + k2 * 3, z1 - 4 - k2 * 5, g)
	doorway(cx, 1, z1 - 4, z1, 18, 34, &"tunic", true)
	for ix3 in range(cx - 14, cx + 15):                                 # tiled surround
		for y3 in range(1, 42):
			if filled(ix3, y3, z1) and (absi(ix3 - cx) > 11 or y3 > 37):
				put(ix3, y3, z1, &"bluewash" if posmod(ix3 + y3, 4) < 2 else &"tunic")
	clear(cx - 9, 1, b1 + 1, cx + 9, 32, z1 - 4)
	for x: int in [x0 + 24, x1 - 24]:
		_keyhole(x, 20, z1, 6, 13)
	_piece(&"bed")
	box(x0 + 8, 1, cz - 10, x0 + 18, 5, cz + 14, &"plank")
	box(x0 + 8, 6, cz - 10, x0 + 18, 7, cz + 14, &"rug")
	_done()


func _dome_house() -> void:
	var g := _mud_wall()
	_mud_box(10, 10, w - 11, d - 18, 40, g, false)
	clear(16, 38, 16, w - 17, 44, d - 24)
	drum(cx, cz - 4, 40, 46, 33.0, 37.0, g)
	_dome(cx, cz - 4, 46, 37.0, &"whitewash" if g != &"whitewash" else &"sand", 5.0)
	for c: Array in [[14, 14], [w - 15, 14], [14, d - 22], [w - 15, d - 22]]:
		drum(c[0], c[1], 40, 47, 0.0, 4.0, g)
		_dome(c[0], c[1], 47, 4.0, g)
	doorway(cx, 1, d - 22, d - 18, 16, 32, &"tunic", true)
	for x: int in [cx - 26, cx + 26]:
		_keyhole(x, 18, d - 18, 6, 13)
	# shade cloth out over the door
	for iz in range(d - 18, d - 3):
		for ix in range(cx - 20, cx + 21):
			cloth(ix, 40 - (iz - d + 18) / 3, iz, 1 if posmod(ix, 10) < 5 else 2)
	for x2: int in [cx - 20, cx + 20]:
		post(x2, 0, d - 4, 36, 1, &"wood")
	rug(cx, 1, cz + 6, 10, 18)
	furnish(cx, 1, cz - 8, 24, &"rug")


func _wind_house() -> void:
	var g := _mud_wall()
	_mud_box(10, 10, w - 11, d - 18, 44, g)
	_mud_box(10, 10, 62, 66, 78, g)
	clear(14, 1, 14, 58, 38, 62)
	# the wind tower: tall, slotted on every side, sticks through it
	var tx := w - 34
	var tz := 32
	for y in range(40, 132):
		for iz in range(tz - 14, tz + 15):
			for ix in range(tx - 14, tx + 15):
				var ax := absi(ix - tx)
				var az := absi(iz - tz)
				if maxi(ax, az) < 11 and y < 126:
					continue
				var slot := y > 92 and y < 124 and (posmod(ix - tx + 14, 7) in [2, 3, 4] if az >= 11 else posmod(iz - tz + 14, 7) in [2, 3, 4])
				if slot and mini(ax, az) < 11:
					continue
				put(ix, y, iz, g)
	for y2: int in [70, 104, 118]:
		box(tx - 18, y2, tz - 6, tx + 18, y2 + 1, tz - 5, &"wood")
		box(tx - 6, y2, tz - 18, tx - 5, y2 + 1, tz + 18, &"wood")
	box(tx - 16, 126, tz - 16, tx + 16, 128, tz + 16, g)
	doorway(cx + 4, 1, d - 22, d - 18, 16, 32, &"tunic", true)
	_keyhole(24, 18, d - 18, 6, 13)
	_keyhole(w - 26, 18, d - 18, 6, 13)
	_keyhole(36, 54, 66, 8, 15)
	for iz2 in range(63, d - 20):                                      # cloth over the roof terrace
		for ix2 in range(12, 60):
			cloth(ix2, 72 - int(4.0 * sin(float(ix2 - 12) / 48.0 * PI)) - (iz2 - 66) / 5, iz2, 1 if posmod(ix2, 16) < 8 else 0)
	for x: int in [13, 59]:
		post(x, 44, d - 21, 70, 1, &"wood")
	rug(cx, 1, cz + 10, 10, 14)
	furnish(cx + 4, 1, cz - 4, 24, &"rug")


func _dome_temple() -> void:
	var g: StringName = &"whitewash"
	_mud_box(12, 12, w - 40, d - 20, 58, g)
	var dx := (12 + w - 40) / 2
	var dz := (12 + d - 20) / 2
	clear(18, 1, 18, w - 46, 53, d - 26)
	clear(dx - 36, 52, dz - 36, dx + 36, 64, dz + 36)
	drum(dx, dz, 56, 76, 38.0, 43.0, g)
	for k in 12:
		var a := float(k) * TAU / 12.0
		box(dx + int(cos(a) * 41.0) - 2, 62, dz + int(sin(a) * 41.0) - 2, dx + int(cos(a) * 41.0) + 2, 71, dz + int(sin(a) * 41.0) + 2, &"pane")
	_dome(dx, dz, 76, 43.0, &"tunic", 14.0)
	drum(dx, dz, 130, 140, 0.0, 1.8, &"ochre")
	# the star tower
	var mx := w - 20
	var mz := 26
	drum(mx, mz, -6, 118, 11.0, 15.0, g)
	drum(mx, mz, 116, 121, 0.0, 19.0, g)
	drum(mx, mz, 122, 126, 17.0, 19.0, &"bluewash")
	drum(mx, mz, 122, 146, 5.0, 8.0, g)
	_dome(mx, mz, 146, 9.0, &"tunic", 8.0)
	for y in range(20, 112, 18):
		for iz in range(mz - 16, mz + 17):
			for ix in range(mx - 16, mx + 17):
				var r := Vector2(ix - mx, iz - mz).length()
				if r > 14.0 and r <= 15.4:
					put(ix, y, iz, &"bluewash")
					put(ix, y + 1, iz, &"tunic")
	# a great pointed portal
	box(dx - 24, 0, d - 24, dx + 24, 74, d - 16, g)
	for y2 in range(1, 60):
		for ix2 in range(-18, 19):
			var lim := 58.0 - pow(absf(float(ix2)) / 18.0, 2.0) * 28.0
			if float(y2) < lim:
				gone(dx + ix2, y2, d - 16)
				gone(dx + ix2, y2, d - 17)
				put(dx + ix2, y2, d - 18, &"bluewash" if posmod(ix2 + y2, 6) < 3 else &"tunic")
	doorway(dx, 1, d - 27, d - 18, 20, 36, &"ochre", true)
	rug(dx, 1, dz, 20, 30)
	box(dx - 8, 1, 20, dx + 8, 12, 28, &"bluewash")
	put(dx, 13, 24, &"lamp")


# ------------------------------------------------------------------ fenfolk

func _stilts(x0: int, z0: int, x1: int, z1: int, y: int) -> void:
	for x in range(x0 + 2, x1, maxi(12, (x1 - x0 - 4) / 5)):
		for z in range(z0 + 2, z1, maxi(12, (z1 - z0 - 4) / 5)):
			post(x, -8, z, y - 1, 1, &"goak")
	for z2: int in [z0 + 2, z1 - 2]:
		rod(Vector3(x0 + 4, 2, z2), Vector3(x0 + 22, y - 2, z2), 0.7, &"goak")
		rod(Vector3(x1 - 4, 2, z2), Vector3(x1 - 22, y - 2, z2), 0.7, &"goak")
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			shade(ix, y, iz, &"plank", posmod(iz / 4, 3))
			put(ix, y - 1, iz, &"goak")


func _rail(x0: int, z0: int, x1: int, z1: int, y: int, gap0: int, gap1: int) -> void:
	for ix in range(x0, x1 + 1):
		for z: int in [z0, z1]:
			if z == z1 and ix > gap0 and ix < gap1:
				continue
			put(ix, y + 12, z, &"goak")
			if posmod(ix - x0, 10) == 0:
				post(ix, y + 1, z, y + 11, 0, &"goak")
	for iz in range(z0, z1 + 1):
		for x: int in [x0, x1]:
			put(x, y + 12, iz, &"goak")
			if posmod(iz - z0, 10) == 0:
				post(x, y + 1, iz, y + 11, 0, &"goak")


## A steep reed roof, hipped, its eaves sweeping low and flaring out.
func _reed(x0: int, z0: int, x1: int, z1: int, eave: int, ridge: int, over: int) -> void:
	var mx := float(x0 + x1) * 0.5
	var mz := float(z0 + z1) * 0.5
	var hx := float(x1 - x0) * 0.5 + float(over)
	var hz := float(z1 - z0) * 0.5 + float(over)
	var m := minf(hx, hz)
	for iz in range(int(mz - hz), int(mz + hz) + 1):
		for ix in range(int(mx - hx), int(mx + hx) + 1):
			var e := minf(hx - absf(float(ix) - mx), hz - absf(float(iz) - mz))
			if e < 0.0:
				continue
			var t := clampf(e / m, 0.0, 1.0)
			var top := float(eave) + float(ridge - eave) * pow(t, 1.25)
			var nxt := float(eave) + float(ridge - eave) * pow(clampf((e - 1.0) / m, 0.0, 1.0), 1.25)
			for y in range(int(minf(top - 5.0, nxt - 1.0)), int(top) + 1):
				if ix >= 0 and iz >= 0 and ix < w and iz < d:
					shade(ix, y, iz, &"reedthatch", (y / 6) % 4 + int(VoxelVolume.hash3(ix, y, iz) * 1.5))
	# the ridge, pegged with crossed sticks
	var along_x := hx >= hz
	var half := absf(hx - hz) + 3.0
	for k in range(-int(half), int(half) + 1):
		for s in range(-2, 3):
			var px: int = int(mx) + (k if along_x else s)
			var pz: int = int(mz) + (s if along_x else k)
			shade(px, ridge + 1 - absi(s) / 2, pz, &"straw", 1)
		if posmod(k, 9) == 0:
			for s2 in range(-5, 6):
				put(int(mx) + (k if along_x else s2), ridge + 6 - absi(s2), int(mz) + (s2 if along_x else k), &"goak")


func _tarred(x0: int, z0: int, x1: int, z1: int, y0: int, y1: int) -> void:
	var g: StringName = &"doak" if rnd(3) < 0.6 else &"goak"
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			if mini(mini(ix - x0, x1 - ix), mini(iz - z0, z1 - iz)) < 3:
				for y in range(y0, y1 + 1):
					shade(ix, y, iz, g, posmod((ix + iz) / 5, 3))


func _stilt_house() -> void:
	var y := 20
	_stilts(8, 8, w - 9, 88, y)
	_tarred(18, 16, w - 19, 74, y + 1, y + 34)
	_reed(18, 16, w - 19, 74, y + 22, 112, 9)
	clear(21, y + 1, 19, w - 22, y + 36, 71)
	doorway(cx, y + 1, 70, 74, 16, 30, &"whitewash")
	_dormer(cx, 74, y + 36, 14)
	for x: int in [cx - 21, cx + 21]:
		window(x, y + 12, 74, 6, 9, &"whitewash")
	_rail(8, 8, w - 9, 88, y, cx - 10, cx + 10)
	steps(cx, 89, y + 1, 8, &"goak")
	# eel baskets and a net on the rail, a lantern
	drum(14, 82, y + 1, y + 9, 2.0, 4.0, &"ligger")
	for iz in range(30, 56):
		for yy in range(y + 3, y + 12):
			if posmod(iz + yy, 3) == 0:
				put(w - 9, yy, iz, &"ligger")
	box(cx + 11, y + 25, 75, cx + 11, y + 25, 77, &"iron")
	box(cx + 11, y + 22, 77, cx + 11, y + 24, 77, &"lamp")
	furnish(cx, y + 1, 42, 22, &"tunic")


## The eave lifted over a door: a small reed gable.
func _dormer(x: int, z: int, y: int, half: int) -> void:
	for iz in range(z - 6, z + 11):
		for ix in range(x - half, x + half + 1):
			var top := y + half - absi(ix - x)
			for yy in range(top - 3, top + 1):
				if iz < d:
					shade(ix, yy, iz, &"reedthatch", yy / 4)
			for y2 in range(y - 24, top - 3):                       # all of the eave before the door: its reeds hung at chest height
				if iz > z:
					gone(ix, y2, iz)


func _stilt_long() -> void:
	var y := 18
	_stilts(6, 8, w - 7, 86, y)
	_tarred(16, 18, w - 17, 72, y + 1, y + 30)
	_reed(16, 18, w - 17, 72, y + 20, 100, 9)
	clear(19, y + 1, 21, w - 20, y + 32, 69)
	doorway(cx, y + 1, 68, 72, 16, 30, &"whitewash")
	_dormer(cx, 72, y + 34, 14)
	for x: int in [cx - 40, cx - 24, cx + 24, cx + 40]:
		window(x, y + 11, 72, 6, 9, &"whitewash")
	_rail(6, 8, w - 7, 86, y, cx - 10, cx + 10)
	steps(cx, 87, y + 1, 8, &"goak")
	for x2 in range(14, 50, 5):                                      # eels drying
		rod(Vector3(x2, y + 14, 85), Vector3(x2, y + 24, 85), 0.6, &"flint")
	box(12, y + 25, 85, 52, y + 25, 85, &"goak")
	for px: int in [12, 52]:
		post(px, y + 1, 85, y + 25, 0, &"goak")
	furnish(cx, y + 1, 44, 22, &"tunic")


func _eel_house() -> void:
	# The dyke chapel: a tall narrow stepped front of tarred boards, a bell, a reed roof behind it.
	var y := 18
	_stilts(8, 8, w - 9, 102, y)
	_tarred(28, 18, w - 29, 90, y + 1, y + 52)
	_reed(28, 18, w - 29, 86, y + 40, 118, 7)
	clear(31, y + 1, 21, w - 32, y + 39, 87)
	for iz in range(88, 94):
		for ix in range(24, w - 24):
			var st := int(absi(ix - cx) / 7) * 9
			for yy in range(y + 1, 126 - st):
				shade(ix, yy, iz, &"brick", posmod(yy / 3 + ix / 6, 3))
			put(ix, 126 - st, iz, &"whitewash")
	clear(cx - 6, 96, 87, cx + 6, 110, 94)
	drum(cx, 90, 98, 105, 0.0, 4.0, &"ochre")
	drum(cx, 90, 106, 111, 0.0, 1.5, &"goak")                        # the bell hangs from the head of its opening
	for sy in range(118, 178):
		var sr := int(12.0 * pow(1.0 - float(sy - 118) / 60.0, 1.15)) + 1
		for sz in range(90 - sr, 90 + sr + 1):
			for sx in range(cx - sr, cx + sr + 1):
				if maxi(absi(sx - cx), absi(sz - 90)) > sr - 4:
					shade(sx, sy, sz, &"doak" if posmod(sy, 6) < 5 else &"goak", (sy / 6) % 3)
	drum(cx, 90, 178, 181, 0.0, 1.8, &"ochre")
	doorway(cx, y + 1, 86, 93, 18, 34, &"whitewash", true)
	for x: int in [cx - 24, cx + 24]:
		window(x, y + 14, 93, 8, 14, &"whitewash")
	window(cx, y + 50, 93, 10, 16, &"whitewash")
	_rail(8, 8, w - 9, 102, y, cx - 11, cx + 11)
	steps(cx, 103, y + 1, 9, &"goak")
	box(cx - 9, y + 1, 26, cx + 9, y + 12, 32, &"oak")
	put(cx, y + 13, 29, &"lamp")
	for z: int in [44, 58, 72]:
		box(32, y + 1, z, 37, y + 7, z + 11, &"plank")
		box(w - 38, y + 1, z, w - 33, y + 7, z + 11, &"plank")


# ------------------------------------------------------------------ canopy kin

func _tree_house() -> void:
	var y := 40
	var tx := cx
	var tz := 52
	# the tree: buttress roots, a trunk through the house, boughs, a crown over all
	vol.fill_taper(Vector3(tx, 0, tz), Vector3(tx - 3, Y0 + 120, tz - 2), 13.0, 7.0, PackedInt32Array(pal.groups[&"trunk"]), sd)
	for k in 6:
		var a := float(k) * TAU / 6.0 + 0.4
		vol.fill_taper(Vector3(tx + cos(a) * 26.0, Y0 - 3, tz + sin(a) * 26.0), Vector3(tx + cos(a) * 6.0, Y0 + 24, tz + sin(a) * 6.0), 3.0, 7.0, PackedInt32Array(pal.groups[&"trunk"]), sd + k)
		var tip := Vector3(tx + cos(a) * 40.0, Y0 + 138 + (k % 2) * 8, tz + sin(a) * 34.0)
		vol.fill_taper(Vector3(tx - 3, Y0 + 104, tz - 2), tip, 5.0, 2.5, PackedInt32Array(pal.groups[&"trunk"]), sd + k)
		vol.fill_blob(tip + Vector3(0, 6, 0), Vector3(24, 14, 22), PackedInt32Array(pal.groups[&"leaf"]), 0.35, sd + k * 5)
	vol.fill_blob(Vector3(tx, Y0 + 158, tz), Vector3(30, 15, 28), PackedInt32Array(pal.groups[&"leaf"]), 0.3, sd + 99)
	# the platform and its braces
	drum(tx, tz, y - 2, y, 0.0, 48.0, &"goak")
	drum(tx, tz, y, y, 0.0, 48.0, &"plank")
	for k2 in 8:
		var a2 := float(k2) * TAU / 8.0
		rod(Vector3(tx + cos(a2) * 10.0, 14, tz + sin(a2) * 10.0), Vector3(tx + cos(a2) * 42.0, y - 3, tz + sin(a2) * 42.0), 1.4, &"trunk")
	# the round hut of woven screens under a palm cone
	drum(tx, tz, y + 1, y + 38, 30.0, 32.5, &"ligger")
	for iz in range(tz - 34, tz + 35):
		for ix in range(tx - 34, tx + 35):
			var v := Vector2(ix - tx, iz - tz)
			if v.length() > 31.0 and v.length() <= 33.4:
				var n := int((atan2(v.y, v.x) + PI) * 32.0)
				for yy in range(y + 1, y + 30):
					if posmod(n, 14) < 2 or yy in [y + 1, y + 15, y + 29]:
						put(ix, yy, iz, &"goak")
					elif posmod(n + yy, 4) < 2:
						put(ix, yy, iz, &"reedthatch")
	round_roof(tx, tz, 42.0, 4, &"straw", func(q: float) -> float: return float(y) + 72.0 - pow(q / 42.0, 0.85) * 39.0, 5)
	vol.fill_taper(Vector3(tx, Y0 + y + 1, tz), Vector3(tx, Y0 + y + 70, tz), 9.5, 8.5, PackedInt32Array(pal.groups[&"trunk"]), sd)
	doorway(tx, y + 1, tz + 28, tz + 33, 16, 30, &"rpaint")
	# rail of rope, a landing before the door and a flight of steps down from it
	for k3 in 40:
		var a3 := float(k3) * TAU / 40.0
		var p := Vector2(tx + cos(a3) * 46.5, tz + sin(a3) * 46.5)
		if absf(p.x - tx) < 11.0 and p.y > tz:
			continue
		post(int(p.x), y + 1, int(p.y), y + 12, 0, &"goak")
		var a4 := float(k3 + 1) * TAU / 40.0
		rod(Vector3(p.x, y + 12, p.y), Vector3(tx + cos(a4) * 46.5, y + 12, tz + sin(a4) * 46.5), 0.4, &"ligger")
	box(tx - 9, y - 1, tz + 44, tx + 9, y, tz + 50, &"plank")
	steps(tx, tz + 51, y + 1, 9, &"plank")
	for x: int in [tx - 11, tx + 11]:
		post(x, 0, tz + 49, y + 12, 1, &"trunk")
		rod(Vector3(x, y + 12, tz + 49), Vector3(x, 14, tz + 106), 0.5, &"ligger")      # a rope down the steps
		post(x, 0, tz + 106, 14, 1, &"trunk")
	for lx: int in [tx - 26, tx + 26]:                                         # hanging lanterns
		rod(Vector3(lx, y + 14, tz + 34), Vector3(lx, y + 24, tz + 34), 0.4, &"ligger")
		box(lx - 1, y + 10, tz + 33, lx + 1, y + 13, tz + 35, &"lamp")
	_piece(&"bed")
	box(tx - 26, y + 1, tz - 16, tx - 14, y + 4, tz + 6, &"plank")
	box(tx - 25, y + 5, tz - 15, tx - 15, y + 6, tz + 5, &"rug")
	_done()
	_piece(&"chest")
	box(tx + 14, y + 1, tz - 12, tx + 24, y + 8, tz - 4, &"oak")
	_done()


## A roof whose ridge sags in the middle and sweeps up to horns at both ends.
func _saddle(z0: int, z1: int, half: int, eave: int, low: int, lift: int, g: StringName) -> void:
	var mz := float(z0 + z1) * 0.5
	var L := float(z1 - z0) * 0.5
	for iz in range(z0, z1 + 1):
		var u := (float(iz) - mz) / L
		var ridge := float(low) + float(lift) * u * u
		var wide := float(half) * (0.86 + 0.14 * absf(u))
		for ix in range(int(cx - wide), int(cx + wide) + 1):
			var t := absf(float(ix - cx)) / wide
			var top := lerpf(ridge, float(eave) + 7.0 * u * u, pow(t, 0.8))
			for y in range(int(top) - 4, int(top) + 1):
				shade(ix, y, iz, g, (y / 5) % 4 + int(VoxelVolume.hash3(ix, y, iz) * 1.4))


func _saddle_house() -> void:
	var y := 30
	var zf := 116
	for x: int in [cx - 26, cx, cx + 26]:
		for z: int in [22, 50, 78, 106]:
			post(x, -6, z, y - 1, 2, &"trunk")
	box(cx - 34, y - 2, 14, cx + 34, y, zf - 7, &"plank")                          # the roof's horns reach out over the head of the steps
	for iz in range(20, 101):
		for ix in range(cx - 28, cx + 29):
			if mini(mini(ix - cx + 28, cx + 28 - ix), mini(iz - 20, 100 - iz)) < 3:
				for yy in range(y + 1, y + 36):
					shade(ix, yy, iz, &"rug" if yy in [y + 4, y + 5, y + 31, y + 32] else &"goak", posmod((ix + iz) / 4, 2))
	_saddle(4, zf + 2, 42, y + 32, 98, 40, &"reedthatch")
	for s: int in [4, zf + 2]:                                                   # carved horns and painted gable
		var sg: int = -1 if s == 4 else 1
		rod(Vector3(cx, 134, s), Vector3(cx - 8, 144, clampi(s + sg * 6, 1, d - 2)), 1.4, &"whitewash")
		rod(Vector3(cx, 134, s), Vector3(cx + 8, 144, clampi(s + sg * 6, 1, d - 2)), 1.4, &"whitewash")
	for ix2 in range(cx - 27, cx + 28):
		for yy2 in range(y + 36, y + 36 + int((28 - absi(ix2 - cx)) * 2.1)):
			for z2: int in [20, 21, 99, 100]:
				shade(ix2, yy2, z2, &"rug", [0, 2, 1][posmod(absi(ix2 - cx) + yy2, 9) / 3])
	clear(cx - 25, y + 1, 23, cx + 25, y + 34, 97)
	doorway(cx, y + 1, 96, 101, 16, 30, &"rpaint")
	steps(cx, zf - 6, y + 1, 8, &"trunk")
	furnish(cx, y + 1, 58, 22, &"rug")


func _spirit_house() -> void:
	# A shrine in a banyan: three small saddle roofs one above another, prayer ribbons, masks.
	var y := 34
	for a in 8:
		var an := float(a) * TAU / 8.0
		vol.fill_taper(Vector3(cx + cos(an) * 36.0, Y0 - 3, 52 + sin(an) * 34.0), Vector3(cx + cos(an) * 12.0, Y0 + y, 52 + sin(an) * 12.0), 4.0, 5.0, PackedInt32Array(pal.groups[&"trunk"]), sd + a)
	drum(cx, 52, y - 2, y, 0.0, 46.0, &"plank")
	for t: Array in [[26, y, 28], [18, y + 46, 20], [11, y + 84, 14]]:
		var hf := int(t[0])
		var by := int(t[1])
		var hh := int(t[2])
		for iz in range(52 - hf, 52 + hf + 1):
			for ix in range(cx - hf, cx + hf + 1):
				if maxi(absi(ix - cx), absi(iz - 52)) > hf - 3:
					for yy in range(by + 1, by + hh + 4):
						shade(ix, yy, iz, &"rug", 0 if yy < by + 4 else (2 if posmod(ix + iz, 9) < 2 else 1))
		_saddle(52 - hf - 12, 52 + hf + 12, hf + 10, by + hh, by + hh + 20, 16, &"straw")
	clear(cx - 22, y + 1, 30, cx + 22, y + 29, 74)
	doorway(cx, y + 1, 72, 79, 16, 30, &"ochre")
	box(cx - 9, y - 1, 96, cx + 9, y, 100, &"plank")
	steps(cx, 101, y + 1, 9, &"trunk")
	box(cx - 7, y + 1, 32, cx + 7, y + 10, 38, &"ochre")
	put(cx, y + 11, 35, &"lamp")
	for px: int in [cx - 40, cx + 40]:
		post(px, 0, 98, y + 46, 1, &"trunk")
	for k in 9:
		var p := Vector3(cx - 40 + k * 10, y + 42 + absi(k - 4), 98)      # the ribbons end over the heads of those who climb
		if k < 8:
			rod(p, Vector3(cx - 30 + k * 10, y + 42 + absi(k - 3), 98), 0.5, &"ligger")
		rod(p, p - Vector3(0, 9, 0), 0.5, [&"rpaint", &"ochre", &"tunic"][k % 3])


# ------------------------------------------------------------------ forgefolk

## A crag: a stepped mass of rock rising to the back, turfed on its ledges.
func _crag(x0: int, z0: int, x1: int, z1: int, y_front: int, y_back: int) -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var t := 1.0 - float(iz - z0) / float(z1 - z0)
			var side := minf(float(ix - x0), float(x1 - ix)) / 16.0
			var n := VoxelVolume.fbm(float(ix) * 0.06, float(iz) * 0.06, sd, 3)
			var top := lerpf(float(y_front), float(y_back), t) * clampf(0.35 + side * 0.65, 0.0, 1.0) + (n - 0.5) * 16.0
			top = floor(top / 7.0) * 7.0 + floor(n * 3.0)
			if iz < z0 + 8:
				top *= clampf(float(iz - z0 + 2) / 9.0, 0.0, 1.0)
			for y in range(-8, int(top) + 1):
				if y > int(top) - 2 and n > 0.52:
					put(ix, y, iz, &"moss")
				else:
					shade(ix, y, iz, &"basalt" if posmod(y, 7) < 5 else &"flint", int(VoxelVolume.hash3(ix / 5, y / 7, iz / 5) * 2.99))


## A cut stone front with a trapezoid door between leaning piers.
func _hold_front(z: int, half: int, top: int, dw: int, dh: int) -> void:
	for ix in range(cx - half, cx + half + 1):
		for y in range(-6, top + 1):
			var lean := int(float(y) / 9.0)
			if absi(ix - cx) > half - lean:
				continue
			for dz in range(-6, 1):
				stone(ix, y, z + dz, &"ashlar", ix, 9, 18)
	for s: int in [-1, 1]:
		for y2 in range(-6, top + 5):
			var px: int = cx + s * (dw / 2 + 9 - y2 / 12)
			box(px - 4, y2, z, px + 4, y2, z + 4, &"basalt")
	box(cx - dw / 2 - 16, top + 1, z - 6, cx + dw / 2 + 16, top + 6, z + 6, &"basalt")
	for y3 in range(1, dh + 1):                                       # narrower at its head
		var hw := dw / 2 + 2 - y3 * 3 / dh
		for ix2 in range(cx - hw, cx + hw + 1):
			for dz2 in range(-8, 5):
				gone(ix2, y3, z + dz2)
	door = [cx, 1, z, dw, dh]
	for x: int in [cx - dw / 2 - 20, cx + dw / 2 + 20]:                     # fire bowls
		drum(x, z + 7, 0, 9, 0.0, 2.6, &"basalt")
		drum(x, z + 7, 10, 13, 0.0, 5.0, &"iron")
		drum(x, z + 7, 13, 15, 0.0, 3.4, &"ember")


func _vent(x: int, z: int, y0: int, y1: int, r: int) -> void:
	for y in range(y0, y1 + 1):
		var rr := r - (y - y0) * 3 / maxi(y1 - y0, 1)
		for iz in range(z - rr, z + rr + 1):
			for ix in range(x - rr, x + rr + 1):
				if maxi(absi(ix - x), absi(iz - z)) > rr - 4:
					stone(ix, y, iz, &"basalt", ix + iz, 8, 12)
				elif y > y1 - 4:
					put(ix, y, iz, &"ember")
	box(x - r + 1, y1 - 2, z - r + 1, x + r - 1, y1 - 1, z - r + 1, &"dpaint")
	if smoke.x < 0 or y1 + 1 > smoke.y:                  # the highest vent
		smoke = Vector3i(x, y1 + 1, z)


func _hold_room(z0: int, z1: int, half: int, top: int) -> void:
	clear(cx - half, 1, z0, cx + half, top, z1)
	box(cx - half, 0, z0, cx + half, 0, z1, &"slab")
	for y in range(top - 8, top + 1):                                   # a corbelled ceiling
		for s: int in [-1, 1]:
			var x: int = cx + s * (half - (y - top + 8))
			box(mini(x, cx + s * half), y, z0, maxi(x, cx + s * half), y, z1, &"found")


func _hold_house() -> void:
	_crag(2, 2, w - 3, 92, 38, 66)
	_hold_front(94, 38, 48, 18, 32)
	_hold_room(24, 90, 26, 36)
	if rooms >= 1:                                                      # the crag was too low before the hall: one saw the sky over the entry
		for iz in range(24, 95):
			for ix in range(cx - 28, cx + 29):
				for y in range(37, 41):
					if not filled(ix, y, iz):
						put(ix, y, iz, &"basalt")
	clear(cx - 8, 1, 84, cx + 8, 32, 96)
	_vent(cx + 30, 34, 40, 74, 8)
	for x: int in [cx - 27, cx + 27]:
		window(x, 18, 95, 4, 14, &"basalt")
	furnish(cx, 1, 52, 24, &"rpaint")


func _vent_house() -> void:
	# A squat battered tower with its forge vent, half in the rock.
	_crag(2, 2, w - 3, 70, 24, 52)
	for y in range(-6, 72):
		var lean := y / 7
		for iz in range(20 + lean / 2, 97 - lean):
			for ix in range(cx - 46 + lean, cx + 47 - lean):
				var e := mini(mini(ix - (cx - 46 + lean), (cx + 46 - lean) - ix), mini(iz - (20 + lean / 2), (96 - lean) - iz))
				if e < 6 or y > 66:
					stone(ix, y, iz, &"found" if y < 46 else &"basalt", ix + iz, 9, 16)
				elif y == 0:
					put(ix, y, iz, &"slab")
				elif y < 46 or true:
					gone(ix, y, iz)
	box(cx - 40, 72, 24, cx + 40, 75, 90, &"slab")
	_vent(cx - 18, 46, 74, 114, 12)
	_vent(cx + 20, 40, 74, 100, 9)
	_hold_front(98, 24, 44, 18, 32)
	clear(cx - 8, 1, 86, cx + 8, 32, 100)
	for x: int in [cx - 30, cx + 30]:
		window(x, 36, 92, 4, 14, &"basalt")
	furnish(cx, 1, 52, 26, &"rpaint")
	box(cx + 18, 1, 60, cx + 32, 14, 74, &"found")
	box(cx + 20, 14, 62, cx + 30, 15, 72, &"ember")


func _hold_hall() -> void:
	# The hall of ancestors: a mountain's face carved with giants.
	_crag(2, 2, w - 3, 100, 74, 108)
	_hold_front(106, 66, 82, 26, 44)
	_hold_room(20, 98, 48, 48)
	clear(cx - 12, 1, 94, cx + 12, 44, 110)
	for s: int in [-1, 1]:
		for k in 2:                                                    # standing kings, hands on hammers
			var x: int = cx + s * (30 + k * 24)
			box(x - 8, 0, 107, x + 8, 7, 118, &"basalt")
			box(x - 6, 8, 108, x + 6, 40, 115, &"ashlar")
			box(x - 8, 34, 107, x + 8, 48, 116, &"ashlar")
			drum(x, 111, 49, 60, 0.0, 5.0, &"ashlar")
			box(x - 4, 44, 116, x + 4, 52, 118, &"slab")
			box(x - 1, 8, 117, x + 1, 34, 119, &"iron")
			box(x - 4, 8, 116, x + 4, 14, 120, &"iron")
			box(x - 5, 61, 107, x + 5, 63, 115, &"ochre")
	box(cx - 40, 88, 100, cx + 40, 92, 110, &"ochre")
	for px: int in [cx - 26, cx + 26]:
		for pz: int in [36, 58, 80]:
			box(px - 4, 1, pz - 4, px + 4, 48, pz + 4, &"basalt")
			box(px - 5, 26, pz - 5, px + 5, 28, pz + 5, &"ember")
	box(cx - 10, 1, 26, cx + 10, 12, 36, &"basalt")
	box(cx - 6, 13, 28, cx + 6, 14, 34, &"ember")


# ------------------------------------------------------------------ imperial

## A low tile roof sloping one way: from y at `hi` side down to the other.
func _tiles(x0: int, z0: int, x1: int, z1: int, f: Callable) -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var top := int(round(float(f.call(ix, iz))))
			for y in range(top - 2, top + 1):
				shade(ix, y, iz, &"tile", 2 if posmod(ix, 5) < 2 else (3 if posmod(iz + y, 6) == 0 else 0))


func _column(x: int, z: int, y0: int, y1: int, r := 3) -> void:
	box(x - r - 1, y0, z - r - 1, x + r + 1, y0 + 1, z + r + 1, &"ashlar")
	drum(x, z, y0 + 2, y1 - 4, 0.0, float(r) + 0.2, &"whitewash")
	box(x - r - 1, y1 - 3, z - r - 1, x + r + 1, y1 - 2, z + r + 1, &"whitewash")
	box(x - r - 2, y1 - 1, z - r - 2, x + r + 2, y1, z + r + 2, &"ashlar")


func _villa() -> void:
	var wall: StringName = [&"whitewash", &"ochre", &"whitewash"][int(rnd(4) * 2.99)]
	var x0 := 8
	var x1 := w - 9
	var z0 := 8
	var z1 := d - 34
	box(x0 - 4, -6, z0 - 4, x1 + 4, 3, d - 14, &"ashlar")
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var e := mini(mini(ix - x0, x1 - ix), mini(iz - z0, z1 - iz))
			var court := absi(ix - cx) <= 20 and iz >= 36 and iz <= 84
			var rim := absi(ix - cx) <= 23 and iz >= 33 and iz <= 87 and not court
			if e < 4 or rim:
				for y in range(4, 48):
					put(ix, y, iz, &"rpaint" if y < 14 else wall)
			else:
				put(ix, 3, iz, &"ochre" if court and posmod(ix / 4 + iz / 4, 2) == 0 else (&"slab" if court else &"whitewash"))
	# roofs falling to the court and to the street
	_tiles(x0 - 5, z0 - 5, x1 + 5, z1 + 5, func(ix: int, iz: int) -> float:
		var out := mini(mini(ix - x0 + 5, x1 + 5 - ix), mini(iz - z0 + 5, z1 + 5 - iz))
		var into := maxf(absf(float(ix - cx)) - 20.0, maxf(36.0 - float(iz), float(iz) - 84.0))
		return 46.0 + minf(float(out), maxf(into, 0.0)) * 0.46)
	clear(cx - 20, 4, 36, cx + 20, 70, 84)
	for s: int in [-1, 1]:                                                      # the court's own columns, its walls opened
		for z: int in [40, 54, 68, 80]:
			box(cx + s * 23 - 1, 4, z - 6, cx + s * 23 + 1, 40, z + 6, wall)
			clear(cx + (20 if s > 0 else -23), 4, z - 5, cx + (23 if s > 0 else -20), 36, z + 5)
			_column(cx + s * 18, z + 7 if z < 80 else z, 4, 44, 2)
	clear(cx - 9, 4, 84, cx + 9, 36, 88)
	clear(cx - 9, 4, 32, cx + 9, 36, 36)
	box(cx - 9, 3, 50, cx + 9, 5, 70, &"bluewash")
	box(cx - 7, 5, 52, cx + 7, 5, 68, &"tunic")
	# the portico: a colonnade the width of the house
	for k in 8:
		_column(x0 + 6 + k * (x1 - x0 - 12) / 7, z1 + 17, 4, 40)
	box(x0 - 2, 41, z1 + 12, x1 + 2, 45, z1 + 21, &"whitewash")
	_tiles(x0 - 5, z1 + 1, x1 + 5, z1 + 23, func(_ix: int, iz2: int) -> float: return 56.0 - float(iz2 - z1) * 0.42)
	doorway(cx, 4, z1 - 5, z1, 18, 36, &"ashlar")
	for x: int in [cx - 48, cx - 30, cx + 30, cx + 48]:
		window(x, 20, z1, 6, 12, &"ashlar")
	steps(cx, d - 13, 4, 20, &"ashlar")
	if cleared:
		return
	_piece(&"bed")
	box(x0 + 4, 4, 40, x0 + 14, 8, 64, &"plank")
	box(x0 + 4, 9, 40, x0 + 14, 10, 64, &"rpaint")
	_done()
	_piece(&"chest")
	box(x1 - 14, 4, 44, x1 - 4, 12, 60, &"oak")
	_done()


func _insula() -> void:
	# A block of flats: arches of shops below, two floors of balconies over them, washing out to dry.
	var x0 := 8
	var x1 := w - 9
	var z0 := 8
	var z1 := d - 22
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var e := mini(mini(ix - x0, x1 - ix), mini(iz - z0, z1 - iz))
			for y in range(-6, 116):
				var floorline := y in [0, 44, 80, 115]
				if e < 4:
					if y < 42:
						stone(ix, y, iz, &"brick", ix + iz, 4, 9)
					else:
						put(ix, y, iz, &"ochre" if rnd(5) < 0.5 else &"whitewash")
					if y in [42, 43, 78, 79]:
						put(ix, y, iz, &"ashlar")
				elif floorline:
					put(ix, y, iz, &"plank")
				elif y < 0:
					put(ix, y, iz, &"found")
	_tiles(x0 - 6, z0 - 6, x1 + 6, z1 + 6, func(ix: int, iz: int) -> float:
		return 115.0 + float(mini(mini(ix - x0 + 6, x1 + 6 - ix), mini(iz - z0 + 6, z1 + 6 - iz))) * 0.44)
	for x: int in [cx - 34, cx + 34]:                                          # shop arches with counters and awnings
		for ix2 in range(x - 11, x + 12):
			var q := float(ix2 - x) / 12.0
			for y2 in range(1, 24 + int(sqrt(1.0 - q * q) * 11.0)):
				for z in range(z1 - 3, z1 + 1):
					gone(ix2, y2, z)
			box(ix2, 1, z1 - 2, ix2, 13, z1 - 1, &"ashlar")
			for iz2 in range(z1 + 1, z1 + 12):
				cloth(ix2, 40 - (iz2 - z1) / 2, iz2, 0 if posmod(ix2, 8) < 4 else 2)
	doorway(cx, 1, z1 - 4, z1, 18, 34, &"ashlar", true)
	for fy: int in [44, 80]:
		for x2: int in [cx - 36, cx - 12, cx + 12, cx + 36]:
			window(x2, fy + 10, z1, 8, 18, &"ashlar")
			for sgn: int in [-1, 1]:
				box(x2 + sgn * 7 - 1, fy + 10, z1 + 1, x2 + sgn * 7 + 1, fy + 27, z1 + 1, &"dpaint")
		for z3: int in [30, 56]:
			window(x0, fy + 10, z3, 8, 16, &"ashlar", 1)
			window(x1, fy + 10, z3, 8, 16, &"ashlar", 1)
	box(cx - 44, 43, z1 + 1, cx + 44, 44, z1 + 9, &"plank")                    # a gallery
	for k in range(-44, 45, 8):
		post(cx + k, 45, z1 + 9, 55, 0, &"doak")
		if k % 16 == 0:
			rod(Vector3(cx + k, 32, z1 + 1), Vector3(cx + k, 42, z1 + 8), 1.0, &"doak")
	box(cx - 44, 56, z1 + 9, cx + 44, 56, z1 + 9, &"doak")
	furnish(cx, 1, 40, 26, &"rug")


func _podium_temple() -> void:
	var x0 := 10
	var x1 := w - 11
	var z0 := 10
	var z1 := 122
	box(x0, -6, z0, x1, 15, z1, &"ashlar")
	box(x0 - 2, 13, z0 - 2, x1 + 2, 15, z1 + 2, &"whitewash")
	for k in 6:
		var x: int = x0 + 7 + k * (x1 - x0 - 14) / 5
		_column(x, z1 - 7, 16, 68, 4)
		_column(x, z0 + 7, 16, 68, 4)
	for k2 in range(1, 7):
		var z := z0 + 7 + k2 * (z1 - z0 - 14) / 7
		_column(x0 + 7, z, 16, 68, 4)
		_column(x1 - 7, z, 16, 68, 4)
	box(x0, 69, z0, x1, 76, z1, &"whitewash")
	for iz in range(z0 - 3, z1 + 4):
		for ix in range(x0 - 3, x1 + 4):
			var top := 77.0 + (float(cx - x0 + 3) - absf(float(ix - cx))) * 0.5
			for y in range(int(top) - 2, int(top) + 1):
				shade(ix, y, iz, &"tile", 2 if posmod(iz, 5) < 2 else 0)
			if iz in [z0, z0 + 1, z1 - 1, z1]:
				for y2 in range(77, int(top) - 2):
					put(ix, y2, iz, &"tunic" if iz < z1 and iz > z0 + 1 else &"whitewash")
	box(cx - 7, 84, z1, cx + 7, 96, z1 + 2, &"ochre")
	for s: Array in [[x0 - 2, 78], [cx, 104], [x1 + 2, 78]]:
		box(int(s[0]) - 2, int(s[1]), z1 - 2, int(s[0]) + 2, int(s[1]) + 7, z1 + 2, &"ochre")
	# the cella
	for iz2 in range(30, 101):
		for ix2 in range(cx - 38, cx + 39):
			if mini(mini(ix2 - cx + 38, cx + 38 - ix2), mini(iz2 - 30, 100 - iz2)) < 4:
				for y3 in range(16, 69):
					stone(ix2, y3, iz2, &"whitewash", ix2 + iz2, 10, 18)
			else:
				put(ix2, 15, iz2, &"slab")
	doorway(cx, 16, 96, 100, 20, 38, &"ochre")
	steps(cx, z1 + 3, 16, 30, &"ashlar")
	if cleared:                                                       # a court of law: no altar, its judge sits here
		return
	box(cx - 10, 16, 34, cx + 10, 24, 43, &"ashlar")
	box(cx - 4, 25, 35, cx + 4, 52, 41, &"ochre")
	drum(cx, 38, 53, 60, 0.0, 4.0, &"ochre")
	for x2: int in [cx - 20, cx + 20]:
		drum(x2, 38, 16, 26, 0.0, 2.0, &"iron")
		drum(x2, 38, 27, 29, 0.0, 4.0, &"ember")


# ------------------------------------------------------------------ clanfolk

func _roundhouse() -> void:
	var r := 56.0 + rnd(6) * 4.0
	var z := cz - 4
	drum(cx, z, -6, -1, 0.0, r + 2.0, &"dirt")
	drum(cx, z, 0, 0, 0.0, r - 6.0, &"path")
	drum(cx, z, -4, 26, r - 8.0, r, &"drystone", true)
	var g: StringName = &"straw" if rnd(7) < 0.6 else &"turf"
	round_roof(cx, z, r + 6.0, 5, g, func(q: float) -> float: return 90.0 - pow(q / (r + 6.0), 0.92) * 70.0, 5)
	# nets of rope weighted with stones round the eave
	for k in 16:
		var a := float(k) * TAU / 16.0 + 0.2
		for q2 in range(3, int(r) + 6):
			var y := int(90.0 - pow(float(q2) / (r + 6.0), 0.92) * 70.0) + 1
			put(cx + int(round(cos(a) * q2)), y, z + int(round(sin(a) * q2)), &"ligger")
		var ex := cx + int(round(cos(a) * (r + 5.5)))
		var ez := z + int(round(sin(a) * (r + 5.5)))
		if absi(ex - cx) > 12 or ez < z:
			box(clampi(ex - 1, 0, w - 3), 12, clampi(ez - 1, 0, d - 3), clampi(ex + 1, 2, w - 1), 15, clampi(ez + 1, 2, d - 1), &"drystone")
	for k2 in 3:
		var yq := 40 + k2 * 14
		for a2 in 200:
			var q3 := pow((90.0 - float(yq)) / 70.0, 1.0 / 0.92) * (r + 6.0)
			put(cx + int(round(cos(float(a2) / 200.0 * TAU) * q3)), yq + 1, z + int(round(sin(float(a2) / 200.0 * TAU) * q3)), &"ligger")
	# a low stone passage for a door
	var zf := z + int(r)
	box(cx - 15, -3, zf - 10, cx + 15, 34, zf + 8, &"drystone")
	for ix in range(cx - 17, cx + 18):
		for iz in range(zf - 14, zf + 11):
			shade(ix, 38 - absi(ix - cx) / 4, iz, &"turf", iz / 4)
			shade(ix, 37 - absi(ix - cx) / 4, iz, &"turf", iz / 4)
	doorway(cx, 1, zf - 14, zf + 8, 16, 30, &"oak")
	furnish(cx, 1, z, 24, &"rpaint")


func _blackhouse() -> void:
	# Thick round-ended walls, the roof set in behind the wall head, roped and stone-hung, no gables at all.
	var half := 36.0
	var L := float(cx) - half - 4.0
	var g: StringName = &"straw" if rnd(8) < 0.5 else &"turf"
	for iz in range(0, d):
		for ix in range(0, w):
			var px := maxf(absf(float(ix - cx)) - L, 0.0)
			var r := Vector2(px, float(iz - cz + 2)).length()
			if r > half:
				continue
			if r > half - 11.0:
				for y in range(-4, 25 - int((half - r) * 0.1)):
					stone(ix, y, iz, &"drystone", ix + iz, 5, 9)
				put(ix, 25, iz, &"turf")
			else:
				put(ix, 0, iz, &"path")
			if r <= half - 5.0:
				var top := 22.0 + 42.0 * pow(1.0 - r / (half - 5.0), 0.62)
				for y2 in range(int(top) - 5, int(top) + 1):
					if y2 > 24 or r > half - 11.0:
						shade(ix, y2, iz, g, (y2 / 4) % 3 + int(VoxelVolume.hash3(ix, y2, iz) * 1.6))
				if posmod(ix, 16) == 0 and px == 0.0 and top > 24.0:
					put(ix, int(top) + 1, iz, &"ligger")
	for x in range(cx - int(L), cx + int(L) + 1, 16):
		for z: int in [cz - 2 - 26, cz - 2 + 27]:
			box(x - 1, 26, z - 1, x + 1, 29, z + 1, &"drystone")
	doorway(cx, 1, cz + 20, cz + 34, 16, 30, &"oak")
	for x2: int in [cx - 34, cx + 34]:
		window(x2, 12, cz + 33, 4, 6, &"oak")
	furnish(cx, 1, cz - 4, 20, &"rpaint")
	drum(cx + 26, cz - 2, 60, 66, 0.0, 3.0, &"soot")
	smoke = Vector3i(cx + 26, 67, cz - 2)


func _broch() -> void:
	# A hollow tower of dry stone, waisted like a bell, a turf roof on its wall head.
	var z := cz - 4
	for y in range(-6, 132):
		var t := float(maxi(y, 0)) / 132.0
		var r := 62.0 - 26.0 * pow(t, 0.7) + 4.0 * t * t
		for iz in range(int(z - r) - 1, int(z + r) + 2):
			for ix in range(int(cx - r) - 1, int(cx + r) + 2):
				var v := Vector2(ix - cx, iz - z)
				var q := v.length()
				if q > r or q < r - 9.0:
					if y == 0 and q < r:
						put(ix, y, iz, &"path")
					continue
				var a := atan2(v.y, v.x)
				if y > 122:
					continue
				stone(ix, y, iz, &"drystone", int((a + PI) * r), 5, 10)
	for y2: int in [40, 78]:
		drum(cx, z, y2, y2 + 1, 0.0, 44.0, &"plank")
		clear(cx + 10, y2, z - 8, cx + 24, y2 + 1, z + 8)
	round_roof(cx, z, 42.0, 5, &"turf", func(q3: float) -> float: return 150.0 - q3 * 0.72, 4)
	box(cx - 15, -3, z + 52, cx + 15, 42, z + 64, &"drystone")
	doorway(cx, 1, z + 38, z + 64, 16, 32, &"oak")
	box(cx - 13, 35, z + 65, cx + 13, 39, z + 66, &"ashlar")
	rod(Vector3(cx, 146, z), Vector3(cx, 167, z), 0.8, &"oak")
	for yb in range(157, 166):
		box(cx + 1, yb, z, cx + 12 - (yb % 2), yb, z, &"tunic")
	furnish(cx, 1, z, 24, &"rpaint")


# ------------------------------------------------------------------ hedgefolk

## A turf mound over a rounded rectangle, its front cut back to a plastered face.
func _mound(half_x: float, half_z: float, z: int, top: int, zf: int) -> void:
	for iz in range(2, zf + 7):
		for ix in range(1, w - 1):
			var u := absf(float(ix - cx)) / half_x
			var v := absf(float(iz - z)) / half_z
			var q := pow(u, 2.6) + pow(v, 2.6)
			if q >= 1.0:
				continue
			var y1 := int(float(top) * pow(1.0 - q, 0.42) + VoxelVolume.fbm(float(ix) * 0.08, float(iz) * 0.08, sd, 2) * 4.0)
			if iz > zf:                                               # a brow of turf over the face
				for y in range(maxi(y1 - 5, 34), y1 + 1):
					shade(ix, y, iz, &"turf", (y + ix / 3) % 4)
				continue
			for y2 in range(-4, y1 + 1):
				if y2 > y1 - 3:
					shade(ix, y2, iz, &"turf", int(VoxelVolume.hash3(ix / 2, y2, iz / 2) * 3.99))
				else:
					put(ix, y2, iz, &"dirt")
			if VoxelVolume.hash3(ix * 3, 7, iz * 5) > 0.988 and y1 > 20:
				put(ix, y1 + 1, iz, &"tuft")
				put(ix, y1 + 2, iz, &"flower")


## A round window or door hole: `r` radius, a painted ring round it.
func _round(x: int, y: int, z: int, r: int, ring: StringName, glazed: bool) -> void:
	for iy in range(-r - 2, r + 3):
		for ix in range(-r - 2, r + 3):
			var q := sqrt(float(ix * ix + iy * iy))
			if q > float(r) + 2.4 or y + iy < 0:
				continue
			if q > float(r) + 0.3:
				put(x + ix, y + iy, z, ring)
				put(x + ix, y + iy, z + 1, ring)
			elif glazed:
				put(x + ix, y + iy, z, &"doak" if ix == 0 or iy == 0 else &"pane")


func _burrow_front(z: int, half: int, top: int, wall: StringName) -> void:
	for ix in range(cx - half, cx + half + 1):
		for y in range(-3, top + 1):
			for dz in range(-3, 1):
				if filled(ix, y, z + dz):
					put(ix, y, z + dz, &"cobble" if y < 6 else wall)


func _burrow_room(z0: int, z1: int, half: int, lift := 0) -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(cx - half, cx + half + 1):
			var q := float(ix - cx) / float(half + 1)
			var top := 14 + lift + int(sqrt(1.0 - q * q) * 24.0)
			for y in range(1, top + 1):
				gone(ix, y, iz)
			put(ix, top + 1, iz, &"plank" if posmod(iz, 12) < 2 else &"plast")
			put(ix, 0, iz, &"plank")


func _pipe(x: int, z: int, y0: int, y1: int) -> void:
	# a crooked chimney
	for y in range(y0, y1):
		var off := int(round(3.0 * sin(float(y - y0) * 0.18 + rnd(11) * 6.0)))
		box(x + off - 3, y, z - 3, x + off + 3, y, z + 3, &"brick")
	drum(x, z, y1, y1 + 4, 0.0, 2.6, &"pot")
	if smoke.x < 0 or y1 + 5 > smoke.y:
		smoke = Vector3i(x, y1 + 5, z)


func _hobbit_door(x: int, z: int) -> void:
	# round, two metres across, its painted leaf stood open against the wall
	var paint: StringName = [&"dpaint", &"rpaint", &"ochre"][int(rnd(12) * 2.99)]
	_round(x, 16, z, 17, paint, false)
	for iy in range(1, 34):
		for ix in range(-17, 18):
			if ix * ix + (iy - 16) * (iy - 16) <= 17 * 17 or (iy < 12 and absi(ix) <= 11):
				for dz in range(-14, 2):
					gone(x + ix, iy, z + dz)
	for iy2 in range(-16, 17):
		for iz2 in range(-32, 1):
			var q := iz2 + 16
			if q * q + iy2 * iy2 <= 256 and iy2 + 16 >= 1:
				put(x + 16, 16 + iy2, z - 2 + iz2, paint if posmod(iz2, 8) != 0 else &"doak")
				put(x + 17, 16 + iy2, z - 2 + iz2, paint)
	for hy: int in [8, 24]:
		box(x + 15, hy, z - 6, x + 17, hy + 1, z - 1, &"iron")
	put(x + 15, 16, z - 28, &"ochre")
	box(x - 12, 0, z - 14, x + 12, 0, z + 5, &"cobble")
	door = [x, 1, z, 20, 30]


func _burrow() -> void:
	var wall: StringName = [&"rosewash", &"plast", &"ochre"][int(rnd(13) * 2.99)]
	_mound(60.0, 52.0, 48, 56, 90)
	_burrow_room(26, 88, 30)
	_burrow_front(90, 46, 42, wall)
	_hobbit_door(cx - 8, 90)
	_round(cx - 40, 20, 90, 8, &"plank", true)
	_pipe(cx + 26, 36, 40, 60)
	_garden(98)
	furnish(cx, 1, 50, 26, &"rug")


func _burrow_long() -> void:
	var wall: StringName = [&"rosewash", &"plast", &"ochre"][int(rnd(13) * 2.99)]
	_mound(80.0, 50.0, 48, 52, 90)
	_burrow_room(28, 88, 48)
	_burrow_front(90, 66, 40, wall)
	_hobbit_door(cx - 14, 90)
	_round(cx - 48, 20, 90, 9, &"plank", true)
	_round(cx + 50, 20, 90, 9, &"plank", true)
	_pipe(cx + 40, 34, 38, 57)
	_pipe(cx - 44, 40, 38, 54)
	_garden(98)
	furnish(cx, 1, 50, 30, &"rug")


func _garden(z: int) -> void:
	for x in range(6, w - 6):
		if absi(x - cx + 10) < 18:
			continue
		if posmod(x, 9) == 0:
			post(x, 0, z + 7, 9, 0, &"plank")
		put(x, 6, z + 7, &"plank")
		for iz in range(z, z + 5):
			put(x, 0, iz, &"soil")
			if VoxelVolume.hash3(x, 3, iz) > 0.6:
				put(x, 1, iz, &"fern")
				put(x, 2, iz, &"fern")
				if VoxelVolume.hash3(x, 9, iz) > 0.5:
					put(x, 3, iz, &"flower")


func _hat_house() -> void:
	# A round house in a hat too big for it, the point bent over by some old wind.
	var wall: StringName = [&"rosewash", &"plast", &"ochre"][int(rnd(13) * 2.99)]
	var z := cz - 6
	drum(cx, z, -4, 0, 0.0, 34.0, &"cobble")
	for y in range(1, 44):
		drum(cx + float(y) * 0.05, z, y, y, 28.0 + float(y) * 0.12, 31.0 + float(y) * 0.12, &"goak" if y in [1, 2, 22, 23, 42, 43] else wall)
	for k in 10:
		var a := float(k) * TAU / 10.0
		rod(Vector3(cx + cos(a) * 31.5, 1, z + sin(a) * 31.5), Vector3(cx + 2 + cos(a) * 36.0, 43, z + sin(a) * 36.0), 1.0, &"goak")
	drum(cx, z, 0, 0, 0.0, 29.0, &"plank")
	var bend := 1.0 if rnd(14) < 0.5 else -1.0
	for y2 in range(36, 132):
		var t := float(y2 - 36) / 96.0
		var r := 46.0 * pow(1.0 - t, 1.25) + 1.6
		var off := bend * 26.0 * t * t * t
		for iz in range(int(z - r) - 1, int(z + r) + 2):
			for ix in range(int(cx + off - r) - 1, int(cx + off + r) + 2):
				var q := Vector2(float(ix) - cx - off, float(iz - z)).length()
				if q <= r and q > r - 6.0 and ix >= 0 and ix < w and iz >= 0 and iz < d:
					shade(ix, y2, iz, &"shingle", (y2 / 4) % 2 + int(VoxelVolume.hash3(ix / 4, y2 / 4, iz / 4) * 2.0))
	doorway(cx, 1, z + 26, z + 34, 16, 32, &"dpaint", true)
	for x: int in [cx - 20, cx + 20]:
		_round(x, 18, z + 25, 5, &"goak", true)
	box(cx - 11, 0, z + 28, cx + 11, 0, z + 42, &"cobble")
	put(cx + 12, 30, z + 34, &"lamp")
	furnish(cx, 1, z, 19, &"rug")


# ------------------------------------------------------------------ the imperial wall: dressed stone in long courses, three courses of
# brick through it every man's height, broad merlons; square towers and a gate of one great arch under a storey of windows

## Dressed stone with its brick bands, over y0..y1.
func _ashlar_face(x0: int, z0: int, x1: int, z1: int, y0: int, y1: int, thick := 99) -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var rim := mini(mini(ix - x0, x1 - ix), mini(iz - z0, z1 - iz))
			if rim >= thick:
				continue
			for y in range(y0, y1 + 1):
				if rim > 2 and y < y1 - 2:
					put(ix, y, iz, &"found")
				elif y > 10 and posmod(y - 11, 30) < 6:
					stone(ix, y, iz, &"brick", ix + iz, 2, 7)
				else:
					stone(ix, y, iz, &"ashlar", ix + iz, 8, 22)


func _merlons(x0: int, z0: int, x1: int, z1: int, y: int) -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var on_x := iz <= z0 + 3 or iz >= z1 - 3
			var on_z := ix <= x0 + 3 or ix >= x1 - 3
			if not (on_x or on_z):
				continue
			var a := ix - x0 if on_x else iz - z0
			var tall := posmod(a, 20) < 13
			for yy in range(y, y + (15 if tall else 6)):
				stone(ix, yy, iz, &"ashlar", ix + iz, 8, 13)
			put(ix, y + (15 if tall else 6), iz, &"whitewash")


## Eight metres of wall, end to end, so that runs meet; its outer face to +z.
func _wall_ashlar() -> void:
	_ashlar_face(0, 9, w - 1, 30, -8, 74)
	for iz in range(6, 33):                                    # the plinth, battered
		var up := 12 - 4 * maxi(maxi(9 - iz, iz - 30), 0)
		for ix in w:
			for y in range(-8, up):
				if iz < 9 or iz > 30:
					stone(ix, y, iz, &"ashlar", ix, 6, 26)
	box(0, 72, 8, w - 1, 74, 32, &"whitewash")                  # a string course under the walk
	for ix2 in w:                                               # merlons outward, a low wall in
		var tall := posmod(ix2, 16) < 10
		for y2 in range(75, 90 if tall else 81):
			for iz2 in range(27, 32):
				stone(ix2, y2, iz2, &"ashlar", ix2, 8, 10)
		for iz3 in range(27, 32):
			put(ix2, 90 if tall else 81, iz3, &"whitewash")
		for y3 in range(75, 80):
			for iz4 in range(8, 10):
				stone(ix2, y3, iz4, &"ashlar", ix2, 8, 16)
	for sx: int in [32, 96]:                                     # loops, splayed
		clear(sx - 1, 34, 24, sx + 1, 50, 30)
		clear(sx - 3, 40, 29, sx + 3, 43, 30)
	door = [cx, 1, 30, 12, 30]


func _tower_square() -> void:
	_ashlar_face(10, 10, w - 11, d - 11, -8, 120)
	for k in 3:
		box(8 + k, -8, 8 + k, w - 9 - k, 9 + k * 3, d - 9 - k, &"ashlar")
	for q: Vector2i in [Vector2i(10, 10), Vector2i(w - 17, 10), Vector2i(10, d - 17), Vector2i(w - 17, d - 17)]:
		for y in range(10, 121):                                 # quoins, proud and pale
			var long := posmod(y / 8, 2) == 0
			box(q.x - (1 if q.x < cx else 0), y, q.y - (1 if q.y < cz else 0), q.x + (7 if q.x < cx or long else 7), y, q.y + 7, &"whitewash" if posmod(y, 8) != 0 else &"ashlar")
	box(7, 118, 7, w - 8, 121, d - 8, &"whitewash")
	_merlons(8, 8, w - 9, d - 9, 122)
	for iz in range(14, d - 14):                                 # a low tiled roof within the merlons
		for ix in range(14, w - 14):
			var up := mini(mini(ix - 14, w - 15 - ix), mini(iz - 14, d - 15 - iz)) / 2
			for y2 in range(122, 124 + up):
				shade(ix, y2, iz, &"tile", 2 if posmod(ix + iz, 5) < 2 else 0)
	for y4: int in [56, 92]:
		for s: int in [-14, 14]:
			for face: int in [d - 13, 10]:
				clear(cx + s - 3, y4, face, cx + s + 3, y4 + 13, face + 2)
				box(cx + s - 3, y4, face + (0 if face > cz else 2), cx + s + 3, y4 + 13, face + (0 if face > cz else 2), &"char")
				box(cx + s - 4, y4 - 2, face, cx + s + 4, y4 - 1, face + 3, &"whitewash")
	box(cx - 5, 62, d - 10, cx + 5, 86, d - 9, &"rpaint")        # a standard, hung straight
	box(cx - 6, 86, d - 10, cx + 6, 87, d - 8, &"ochre")
	door = [cx, 1, d - 11, 12, 30]


func _gate_ashlar() -> void:
	# two square towers, between them one arch 3.2 m wide, a storey of little arched windows over it
	_ashlar_face(4, 26, 40, 84, -8, 112)
	_ashlar_face(w - 41, 26, w - 5, 84, -8, 112)
	_ashlar_face(38, 32, w - 39, 78, -8, 98)
	for iz in range(26, 85):
		for ix in range(cx - 26, cx + 26):
			var q := (float(ix - cx) + 0.5) / 26.0
			var crown := 40 + int(round(sqrt(maxf(1.0 - q * q, 0.0)) * 25.0))
			for y in range(-8, crown):                           # its footing too: the street lies there
				gone(ix, y, iz)
			if iz in [32, 33, 77, 78, 79]:                         # the arch's own ring of long stones
				for y2 in range(crown, crown + 7):
					shade(ix, y2, iz, &"whitewash", posmod(int((atan2(float(y2 - 40), float(ix - cx)) + PI) * 9.0), 2))
	for z0: int in [80, 30]:                                      # a cornice under the storey, and one over it
		box(38, 70, z0, w - 39, 73, z0 + 1, &"whitewash")
		box(38, 96, z0, w - 39, 99, z0 + 1, &"whitewash")
	for k in 5:
		var wx := 46 + k * 9
		for face: int in [77, 32]:
			clear(wx - 2, 78, face, wx + 2, 90, face + 1)
			clear(wx - 1, 91, face, wx + 1, 91, face + 1)
			box(wx - 2, 78, face + (0 if face > cz else 1), wx + 2, 90, face + (0 if face > cz else 1), &"char")
	_merlons(38, 32, w - 39, 78, 100)
	for x0: int in [4, w - 41]:
		box(x0 - 2, 110, 24, x0 + 38, 113, 86, &"whitewash")
		_merlons(x0 - 1, 25, x0 + 37, 85, 114)
		for iz2 in range(31, 80):
			for ix2 in range(x0 + 5, x0 + 32):
				var up := mini(mini(ix2 - x0 - 5, x0 + 31 - ix2), mini(iz2 - 31, 79 - iz2)) / 2
				for y3 in range(114, 117 + up):
					shade(ix2, y3, iz2, &"tile", 2 if posmod(ix2 + iz2, 5) < 2 else 0)
		var mid := x0 + 18
		box(mid - 6, 58, 85, mid + 6, 92, 86, &"rpaint")
		box(mid - 7, 92, 85, mid + 7, 93, 87, &"ochre")
		box(mid - 6, 58, 86, mid + 6, 60, 86, &"ochre")
		clear(mid - 2, 28, 80, mid + 2, 42, 84)
	# The street itself runs through it (RegionSites._gate_ways).
	door = [cx, 1, 84, 40, 60]
