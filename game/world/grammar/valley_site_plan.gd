extends RefCounted
## Where every voxel-craft thing in the valley stands (docs/VOXEL_WORLD_OVERHAUL_SPEC.md 5): the town's buildings,
## landmark craft, the roadside vignettes the WorldGrammar planner picked, lamp posts and field boundaries. Computed
## once in ValleyLandscapeBuilder.prepare(), before the terrain pads are cut, and read by VoxelOverworld.
##
## A site: {id, kind ("structure" | "prop"), type, pos: Vector2, rot (quarter turns; local +Z is the front), seed,
## radius (pad, m), pad_mat (VoxelTerrainField.Mat or -1), vignette: bool, hooks: Array (planner's), lights: bool}

const Grammar := preload("res://world/grammar/world_grammar.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const HomeDwellers := preload("res://world/grammar/home_dwellers.gd")

## Pad radius (m) and pad ground per vignette type.
const VIGNETTE_PAD := {
	"milestone": [1.0, -1], "junction_signpost": [1.5, -1], "wayside_shrine": [2.0, -1],
	"roadside_well": [2.75, F.Mat.DIRT], "roadside_campfire": [2.75, F.Mat.DIRT], "cart_rest": [4.75, F.Mat.DIRT],
	"beehive_garden": [4.0, -1], "field_corner_scarecrow": [4.25, -1], "woodcutters_camp": [6.5, F.Mat.DIRT],
	"fallen_tree_detour": [3.0, -1], "shepherd_fold": [7.75, -1], "hay_rick_and_wain": [4.0, -1],
	"hunters_lean_to": [3.75, F.Mat.DIRT], "standing_stones_or_fairy_ring": [6.0, -1],
}

var sites: Array[Dictionary] = []
var runs: Array[Dictionary] = []        # field boundaries: {type: wall|hedge|fence, pts: PackedVector2Array (1 m steps)}
## The barrow's forecourt lies level with the trail that passes its mouth (its own hill is 1.25 m higher: the mouth
## stood on a bank over the road). The mound is cut into the slope behind.
const BARROW_FLOOR_Y := 10.0
const BARROW_STEPS := 8                 # VoxelCraft.BARROW_STEPS: the stair in its mouth
## No fence stands within this of the mouth: posts and rails crossed the only way in (m).
const BARROW_OPEN_M := 18.0
var slopes := true                       # the ground is made with natural slopes (ValleyLandscapeBuilder.land_rev)
var extra_pads: Array = []              # ground only (forecourt, mill dam, the dry spit at the falls): VoxelTerrainField pads
var decks: Array[Dictionary] = []       # walkable craft above the ground: {rect: Rect2, y} (the jetty)
var smoke: Array[String] = []           # site ids whose chimney smokes
var town_trees: Array[Dictionary] = []  # {pos: Vector2, variant}: trees planted by hand (VoxelOverworld instances them)
var grammar: Grammar

## Where the hero's landmark shots stand (tools/visual_audit: landmark + 14 m toward the crossroads). These spots and
## the banks beside them are kept dry.
const FALLS_SPIT := Vector2(-75.5, -157.5)
const MILL_POS := Vector2(-96.0, 24.5)
## The millrace: led out of the river above the mill between the bank and a stone wall, through a sluice, down the wheel's pit
## and out behind the wall's tail into the pond.
## Points upstream to downstream, half widths beside them.
const RACE: PackedVector2Array = [Vector2(-79.0, 19.6), Vector2(-82.5, 18.6), Vector2(-86.0, 18.1), Vector2(-89.0, 18.5), Vector2(-91.4, 19.4), Vector2(-93.1, 20.6),
	Vector2(-93.875, 22.0), Vector2(-93.875, 24.5), Vector2(-93.875, 28.5), Vector2(-93.2, 31.0), Vector2(-91.2, 33.6), Vector2(-88.4, 36.4)]
const RACE_HALF: PackedFloat32Array = [2.4, 1.9, 1.6, 1.4, 1.2, 1.0, 0.8, 0.75, 0.85, 1.3, 1.9, 2.8]
## The race's outer wall, one whole weir laid in stone from its head in the river to its tail: [point, height over the water up to the
## next]. One level crest, half a metre up; it stands a course higher along the wheel, whose outer bearing it carries.
const MILL_WALL: Array = [[Vector2(-83.0, 21.0), 0.5], [Vector2(-86.2, 20.2), 0.5], [Vector2(-88.6, 20.5), 0.5], [Vector2(-90.2, 21.2), 0.5], [Vector2(-91.6, 22.2), 0.5],
	[Vector2(-92.5, 23.0), 1.0], [Vector2(-92.5, 27.5), 1.0], [Vector2(-92.4, 28.9), 0.5], [Vector2(-91.5, 31.0), 0.5], [Vector2(-90.0, 33.0), 0.5], [Vector2(-88.2, 34.6), 0.5]]
const MILL_LANDING := Vector2(-88.5, 22.25)
const MILL_WALL_R := 0.5            # half its thickness: two half-metre blocks, whole where it runs aslant
## The road above the race stood on a sheer wall 3 m high. Its shoulder is a bank now, down to the water: points along the road's
## edge, the bank falling away from each.
const ROAD_BANK: PackedVector2Array = [Vector2(-78.4, 11.0), Vector2(-81.2, 11.0), Vector2(-84.0, 11.2), Vector2(-86.4, 8.4), Vector2(-86.8, 11.2), Vector2(-88.0, 10.0), Vector2(-89.0, 11.4), Vector2(-90.0, 12.6), Vector2(-91.0, 13.8), Vector2(-91.9, 15.0), Vector2(-92.7, 16.2)]
## The watering place on the river's west bank under the bridge: a trodden path down from the road's bend to damp earth a hand over the
## water, and across the bridge's foot a few washing stones. A swimmer comes ashore on both (he climbs 1.5 m at most, the bank stands 2.6).
## [place, radius (its ground shows to half a metre inside that), ground, metres over the water, apron], from the top down.
const WATERING: Array = [
	[Vector2(-83.6, 8.1), 1.2, F.Mat.DIRT, 3.35, 0.3], [Vector2(-83.0, 8.7), 1.1, F.Mat.DIRT, 3.35, 0.3], [Vector2(-82.3, 9.3), 1.15, F.Mat.DIRT, 3.35, 0.3], [Vector2(-81.4, 9.8), 1.35, F.Mat.DIRT, 3.35, 0.4], [Vector2(-80.4, 10.3), 1.3, F.Mat.DIRT, 3.35, 0.5], [Vector2(-79.3, 10.9), 1.2, F.Mat.DIRT, 2.85, 0.6], [Vector2(-78.2, 11.5), 1.1, F.Mat.DIRT, 2.35, 0.6], [Vector2(-77.4, 11.9), 0.7, F.Mat.DIRT, 1.85, 0.6],
	[Vector2(-76.7, 11.9), 0.7, F.Mat.DIRT, 1.35, 0.7], [Vector2(-76.1, 11.5), 0.8, F.Mat.DIRT, 0.85, 0.7],
	[Vector2(-75.0, 9.5), 0.6, F.Mat.MUD, 0.35, 0.8], [Vector2(-75.3, 12.3), 0.5, F.Mat.GRAVEL, 0.35, 0.7], [Vector2(-74.7, 11.4), 0.8, F.Mat.MUD, 0.35, 0.8],
	[Vector2(-75.3, 10.5), 0.9, F.Mat.MUD, 0.35, 0.8],
	[Vector2(-76.9, 1.9), 0.5, F.Mat.ROCK, 2.35, 0.5], [Vector2(-76.5, 2.1), 0.5, F.Mat.ROCK, 1.85, 0.5], [Vector2(-76.1, 2.3), 0.5, F.Mat.ROCK, 1.35, 0.5],
	# The miller's way down to the head of the race: who swam into it came up against a sheer bank.
	[Vector2(-87.4, 11.6), 0.8, F.Mat.DIRT, 2.85, 0.4], [Vector2(-87.2, 12.3), 0.8, F.Mat.DIRT, 2.35, 0.4], [Vector2(-86.9, 13.0), 0.8, F.Mat.DIRT, 1.85, 0.4], [Vector2(-86.6, 13.7), 0.8, F.Mat.DIRT, 1.35, 0.4],
	[Vector2(-86.3, 14.4), 0.8, F.Mat.DIRT, 0.85, 0.4], [Vector2(-86.0, 15.2), 0.9, F.Mat.MUD, 0.35, 0.5], [Vector2(-85.9, 16.1), 0.7, F.Mat.GRAVEL, -0.4, 0.6],
	[Vector2(-75.1, 1.7), 0.6, F.Mat.GRAVEL, 0.35, 0.7], [Vector2(-75.2, 2.6), 0.8, F.Mat.MUD, 0.35, 0.7]]
## Those of them that came with the natural slopes: an older ground is made without them.
const SINCE_SLOPES: Array[Vector2] = [Vector2(-76.5, 2.1), Vector2(-87.4, 11.6), Vector2(-87.2, 12.3), Vector2(-86.9, 13.0), Vector2(-86.6, 13.7), Vector2(-86.3, 14.4), Vector2(-86.0, 15.2), Vector2(-85.9, 16.1)]
## And what came with F.RACE_REV: from the washing stones on under the arch to the watering place (the bank stood steep below the vault
## there, and who swam in under the bridge had no way up: test_out_of_the_water, (-69.4, 5.9)), and the foot of the miller's way, down to
## the bed the race no longer fills up: in plate he stood under it and got no further (its place 7).
const SINCE_RACE: Array = [
	[Vector2(-74.9, 3.5), 0.4, F.Mat.MUD, 0.35, 0.5], [Vector2(-74.9, 4.3), 0.4, F.Mat.MUD, 0.35, 0.5], [Vector2(-74.9, 5.1), 0.4, F.Mat.MUD, 0.35, 0.5], [Vector2(-74.9, 5.9), 0.4, F.Mat.MUD, 0.35, 0.5], [Vector2(-74.9, 6.7), 0.4, F.Mat.MUD, 0.35, 0.5], [Vector2(-74.9, 7.5), 0.4, F.Mat.MUD, 0.35, 0.5], [Vector2(-74.9, 8.3), 0.4, F.Mat.MUD, 0.35, 0.5], [Vector2(-74.9, 8.9), 0.4, F.Mat.MUD, 0.35, 0.5],
	[Vector2(-85.0, 16.8), 0.7, F.Mat.GRAVEL, -0.9, 0.8], [Vector2(-84.2, 17.5), 0.7, F.Mat.GRAVEL, -1.4, 0.9]]
## With F.HORSE_REV the way to the watering place is one horses and carts have trodden: along under the road and down, 1 m in 3.5, wide
## enough for two. The old path fell 3 m in 5, in steps of half a metre: a horse went down it and could not come up
## (tests/world/test_horse_comes_back.gd). [x, metres over the water, z, half its width], from the road down.
const HORSE_WAY: PackedVector4Array = [Vector4(-84.6, 3.2, 10.4, 1.1), Vector4(-82.4, 2.6, 11.6, 1.15), Vector4(-80.2, 1.95, 12.4, 1.2), Vector4(-78.2, 1.35, 12.7, 1.25), Vector4(-76.4, 0.75, 12.3, 1.4), Vector4(-75.2, 0.35, 11.2, 1.4)]
const HORSE_WAY_M := 1.1             # so wide it runs out into the bank
## The steps of the old path, which it takes the place of.
const TILL_HORSE: Array[Vector2] = [Vector2(-79.3, 10.9), Vector2(-78.2, 11.5), Vector2(-77.4, 11.9), Vector2(-76.7, 11.9), Vector2(-76.1, 11.5)]
## The washing stones an older ground has as steps up the bank south of the bridge: that bank is laid as a slope now, and walked.
const TILL_RACE: Array[Vector2] = [Vector2(-76.9, 1.9), Vector2(-76.5, 2.1), Vector2(-76.1, 2.3)]
## Levelled standing places on the natural slopes for things that must stand near a certain spot (ValleyGroundedProps): the bank is
## too steep there for a level foot. [place, radius or half extents, ground, apron, height over the water
## or none: the ground's own]: the ferry landing beside the jetty's landward end, the Flagon's
## kitchen. Not in `extra_pads`: nothing is kept off them.
const STANDS: Array = [
	[Vector2(-57.25, 28.5), 1.4, F.Mat.GRAVEL, 1.6, 0.6], [Vector2(-14.5, -22.25), Vector2(2.25, 1.5), F.Mat.YARD, 0.75],
]
## What lies and grows round it: [kind, place, scale].
const WATERING_DRESS: Array = [["rocks", Vector2(-76.0, 9.2), 0.45], ["rocks", Vector2(-75.9, 12.9), 0.5], ["rocks", Vector2(-74.1, 10.0), 0.3], ["rocks", Vector2(-77.3, 12.8), 0.35],
	["rocks", Vector2(-78.6, 10.3), 0.3], ["rocks", Vector2(-75.9, 1.1), 0.45], ["rocks", Vector2(-74.4, 3.0), 0.3],
	["reeds", Vector2(-74.6, 13.0), 1.1], ["reeds", Vector2(-75.0, 13.5), 1.25], ["reeds", Vector2(-75.8, 13.9), 0.95], ["reeds", Vector2(-74.2, 12.6), 0.9], ["reeds", Vector2(-74.3, 8.7), 1.15],
	["reeds", Vector2(-74.5, 8.2), 0.9], ["reeds", Vector2(-75.0, 0.7), 1.2], ["reeds", Vector2(-74.6, 0.2), 1.0], ["reeds", Vector2(-75.1, -0.3), 1.1], ["ferns", Vector2(-77.0, 10.4), 0.9], ["ferns", Vector2(-77.6, 13.0), 1.0]]
## The trough beside the road west of the stone bridge, from the parapet along the hedge.
const BRIDGE_VERGE: PackedVector2Array = [Vector2(-85.5, -0.4), Vector2(-89.0, 0.7), Vector2(-92.0, 2.2), Vector2(-95.5, 4.0), Vector2(-98.0, 6.6), Vector2(-99.2, 8.6)]
## Where the road stands straight over the race and the mill's yard: a dressed wall (VoxelCraft.mill_quay), its face toward the
## water on the left hand going along these points.
const MILL_QUAY: PackedVector2Array = [Vector2(-96.6, 21.2), Vector2(-94.6, 19.4), Vector2(-92.6, 18.0), Vector2(-90.6, 17.4)]
const SLUICE := Vector2(-93.875, 21.25)          # the gate at the head of the wheel's pit (VoxelCraft.mill_sluice)
const JETTY_POS := Vector2(-63.25, 30.25)
const SHRINE_POS := Vector2(88.0, -16.0)
const TAVERN_POS := Vector2(-23.0, -23.25)
const TAVERN_FLOOR_Y := 3.0
## The square's floor (m): every pad on the paving takes it.
const SQUARE_Y := 3.25
## P1 declutter (owner playtest 12-16, "a little crowded"): filler on the walking lines from the Flagon's door to the
## fountain and across the square's north half. The stalls, their vendors, the fountain and the other bunting stay.
## They are still planned (so every later seed and clearance is as before) and dropped at the end of compute().
const CLEARED_FOR_WALKING := ["handcart_n", "crates_square", "crates_stall_e", "bunting_64"]


static func quarter(dir: Vector2) -> int:
	# Basis(UP, rot * 90 deg) turns local +Z to (sin, cos): 0 = +Z, 1 = +X, 2 = -Z, 3 = -X.
	if absf(dir.x) > absf(dir.y):
		return 1 if dir.x > 0.0 else 3
	return 0 if dir.y > 0.0 else 2


## Local (x, z) of a site with quarter turn `rot`, in world axes.
static func turn(rot: int, v: Vector2) -> Vector2:
	match rot & 3:
		1: return Vector2(v.y, -v.x)
		2: return Vector2(-v.x, -v.y)
		3: return Vector2(-v.y, v.x)
	return v


func compute(landscape: ValleyLandscapeBuilder, world_seed: int) -> void:
	grammar = Grammar.plan_for(landscape, world_seed)
	var wl := ValleyLandscapeBuilder.WATER_LEVEL
	# ---- Belorgard: a hamlet drawn in round its paved square (VoxelTerrainField.SQUARE_C / SQUARE_R). Seats, stalls
	# and work spots stand where data/ai/belorgard_places.json puts the residents.
	# The Sunken Flagon is a walkable hall (VoxelCraft._tavern_hall): taproom, bar, hearth, stair and loft.
	_structure("tavern", "tavern_hall", TAVERN_POS, 0, 11, Vector2(6.0, 4.5))
	# Lot and forecourt share one level, so the taproom floor runs straight out of the door onto the flags.
	sites[-1]["pad_y"] = TAVERN_FLOOR_Y
	extra_pads.append([Vector2(-22.0, -14.4), 0.0, F.Mat.FLAG, TAVERN_FLOOR_Y, Vector2(5.5, 3.9)])        # the Flagon's forecourt
	_structure("market_cross", "market_cross", Vector2(-6.0, -22.0), 0, 14, Vector2(2.75, 2.75), F.Mat.FLAG)
	_structure("granary", "granary", Vector2(24.25, -19.75), 3, 13, Vector2(3.75, 3.9))
	_structure("smithy", "smithy", Vector2(24.5, 6.75), 2, 12, Vector2(4.0, 3.75))
	_structure("cottage_flagon", "cottage", Vector2(-32.0, -11.5), 1, 22, Vector2(3.1, 3.5))
	_structure("cottage_nw", "cottage", Vector2(-27.0, 11.5), 1, 21, Vector2(3.1, 3.5))
	_structure("cottage_n", "cottage", Vector2(-10.5, -33.0), 0, 22, Vector2(3.5, 3.1))
	_structure("cottage_ne", "cottage", Vector2(10.5, -31.5), 0, 23, Vector2(3.5, 3.1))
	_structure("cottage_e", "cottage", Vector2(32.75, -11.75), 3, 26, Vector2(3.1, 3.5))
	_structure("cottage_s", "cottage", Vector2(-17.0, 21.5), 2, 23, Vector2(3.5, 3.1))
	_structure("cottage_sw", "cottage", Vector2(-4.5, 25.5), 1, 21, Vector2(3.1, 3.5))
	smoke = ["tavern", "smithy", "cottage_flagon", "cottage_nw", "cottage_n", "cottage_ne", "cottage_e", "cottage_s", "cottage_sw", "farmstead_barn"]
	_prop("village_well", "village_well", Vector2(-8.5, 6.5), 0, 41, 2.75, F.Mat.FLAG)
	_prop("forge_yard", "forge_yard", Vector2(21.75, 15.0), 0, 42, 0.0)
	extra_pads.append([Vector2(22.0, 15.0), 0.0, F.Mat.YARD, NAN, Vector2(4.25, 4.75)])
	_prop("training_yard", "training_yard", Vector2(34.75, 16.5), 0, 42, 0.0)
	extra_pads.append([Vector2(34.75, 16.5), 0.0, F.Mat.YARD, NAN, Vector2(5.75, 5.5)])
	# Stalls: vendor behind the counter, customer in front (the market zone's vendor_* and stall_front_* anchors).
	_prop("stall_a", "market_stall", Vector2(-15.25, -5.5), 0, 43, 2.5, F.Mat.FLAG)
	_prop("stall_b", "market_stall", Vector2(18.25, -8.5), 0, 44, 2.5, F.Mat.FLAG)
	_prop("stall_c", "market_stall", Vector2(18.0, 2.5), 3, 45, 2.5, F.Mat.FLAG)
	for k in 3:
		sites[-1 - k]["over_road"] = true          # they stand on the square's paving, at the road's edge
	for b: Array in [[Vector2(0.5, -15.5), 0, 61], [Vector2(10.5, -3.25), 1, 62], [Vector2(-9.5, -1.5), 1, 63]]:
		_prop("bunting_%d" % int(b[2]), "bunting", b[0], int(b[1]), int(b[2]), 0.0)
		sites[-1]["over_road"] = true
	# The market fills the square: two more stalls inside the bunting, a second line of flags, the notice board by
	# the north road, tubs and benches against the walls, a hitching rail at the west entry.
	_prop("stall_d", "market_stall", Vector2(10.5, -16.0), 0, 46, 0.0)
	_prop("stall_e", "market_stall", Vector2(-5.5, -10.0), 0, 47, 0.0)
	for k in 2:
		sites[-1 - k]["over_road"] = true
	for b2: Array in [[Vector2(-9.5, -13.5), 1, 64], [Vector2(1.5, -25.5), 0, 65]]:
		_prop("bunting_%d" % int(b2[2]), "bunting", b2[0], int(b2[1]), int(b2[2]), 0.0)
		sites[-1]["over_road"] = true
	_prop("notice_board", "notice_board", Vector2(6.5, -22.5), 0, 66, 0.0)
	sites[-1]["over_road"] = true
	_prop("hitching_rail", "hitching_rail", Vector2(-21.0, -4.5), 1, 67, 0.0)
	_prop("tubs_tavern", "flower_tubs", Vector2(-19.5, -17.25), 0, 68, 0.0)
	_prop("tubs_granary", "flower_tubs", Vector2(19.0, -22.75), 3, 69, 0.0)
	_prop("tubs_smithy", "flower_tubs", Vector2(19.5, 4.5), 3, 70, 0.0)
	_prop("crates_stall_e", "crates", Vector2(-9.0, -11.5), 2, 52, 0.0)
	_prop("barrels_stall_d", "barrels", Vector2(14.25, -17.25), 0, 47, 0.0)
	for k in 2:
		sites[-1 - k]["over_road"] = true
	_prop("handcart_n", "handcart", Vector2(4.5, -14.5), 3, 56, 0.0)
	sites[-1]["over_road"] = true
	# Three trees on the square's rim, each in a kerbed bed with a seat (flora instances, see town_trees).
	for tr: Array in [["nw", Vector2(-14.5, -19.5), "oak_a", 71], ["ne", Vector2(15.5, -20.0), "oak_b", 72], ["sw", Vector2(-15.5, 8.25), "birch_a", 73]]:
		_prop("tree_ring_" + String(tr[0]), "tree_ring", tr[1], 0, int(tr[3]), 1.5)
		sites[-1]["over_road"] = true
		town_trees.append({"pos": (tr[1] as Vector2).snapped(Vector2(0.25, 0.25)), "variant": String(tr[2])})
	# The middle of the square: a fountain with a lantern, ringed by flagstones (it was 30 m of bare setts).
	_prop("market_fountain", "market_fountain", F.SQUARE_C, 0, 74, 2.75, F.Mat.FLAG)
	sites[-1]["over_road"] = true
	_prop("sign_tavern", "sign", Vector2(-26.75, -18.0), 0, 0, 0.0)
	_prop("sign_smithy", "sign", Vector2(20.25, 9.75), 0, 1, 0.0)
	_prop("barrels_tavern", "barrels", Vector2(-15.25, -19.5), 1, 46, 0.0)
	_prop("crates_granary", "crates", Vector2(21.0, -15.25), 0, 50, 0.0)
	_prop("crates_square", "crates", Vector2(-13.5, -14.5), 1, 51, 0.0)
	# By the last stall, off the straight way from the square to Ser Aldric's yard (it stood on it at (11.5, 7.0)),
	# and west of the guild waystone's approach (the stone stands at (16, 6) and is read from x = 16, z ~ 4: at
	# (15.0, 3.5) the cart's east side at x ~ 15.75 stopped the player 2 m short and kept the stone out of reach).
	_prop("handcart", "handcart", Vector2(13.5, 3.5), 1, 55, 0.0)
	_prop("woodpile_flagon", "woodpile", Vector2(-32.5, -16.75), 0, 81, 0.0)
	_prop("woodpile_nw", "woodpile", Vector2(-27.5, 16.5), 0, 82, 0.0)
	_prop("woodpile_n", "woodpile", Vector2(-15.5, -33.5), 1, 83, 0.0)
	_prop("woodpile_e", "woodpile", Vector2(33.0, -17.0), 0, 84, 0.0)
	_prop("woodpile_s", "woodpile", Vector2(-22.0, 22.0), 1, 85, 0.0)
	for g: Array in [["n", Vector2(-10.0, -39.75), 2], ["ne", Vector2(11.0, -38.25), 2], ["nw", Vector2(-33.75, 11.25), 3],
			["s", Vector2(-17.0, 28.0), 0], ["e", Vector2(39.25, -11.75), 1], ["sw", Vector2(-11.0, 26.0), 3]]:
		var gp: Vector2 = g[1]
		_prop("garden_" + String(g[0]), "garden", gp, int(g[2]), 90 + sites.size(), 0.0)
		var gh := Vector2(3.0, 2.5) if (int(g[2]) & 1) == 0 else Vector2(2.5, 3.0)
		extra_pads.append([gp, 0.0, F.Mat.SOIL, NAN, gh])
	_town_life()
	_lamps()
	# ---- the farm, the tower and the valley's landmarks
	_structure("farmstead_barn", "farmstead", Vector2(118.0, 12.0), 2, 26, Vector2(4.5, 4.5))
	_structure("watchtower", "watchtower", Vector2(-42.0, 172.0), 0, 31, Vector2(4.0, 4.0), F.Mat.ROCK)
	_prop("hay_a", "hay_rick_and_wain", Vector2(97.0, 29.0), 0, 51, 4.0)
	_prop("hay_b", "hay_rick_and_wain", Vector2(134.0, 27.5), 1, 52, 4.0)      # in the stubble; the pens have the yard
	_prop("wayside_shrine", "wayside_shrine", SHRINE_POS, 0, 53, 2.0, -1, true)
	_prop("standing_stones", "standing_stones_or_fairy_ring", Vector2(136.0, 152.0), 0, 54, 6.0, -1, true)
	_prop("waygate", "waygate", Vector2(14.0, 22.0), 0, 57, 2.0)
	_prop("quarry_crane", "quarry_crane", Vector2(3.0, -150.0), 1, 58, 5.5, F.Mat.SCREE)
	_prop("barrow_arch", "barrow_arch", Vector2(-14.0, 136.0), 2, 59, 0.0)
	sites[-1]["y"] = BARROW_FLOOR_Y           # its forecourt's level: at its middle the ground already goes down
	extra_pads.append([Vector2(-14.0, 135.0), 0.0, F.Mat.ROCK, BARROW_FLOOR_Y, Vector2(5.5, 6.5), 1.0])      # its apron ends short of the trail
	# The stair behind its inner door (VoxelCraft._barrow_stair): the ground is cut to its steps, the last out to the foot's wall.
	extra_pads.append_array(barrow_stair_pads())
	# The three-arch bridge and the jetty are placed by height, not by the ground under them.
	_prop("stone_bridge", "stone_bridge", ValleyLandscapeBuilder.BRIDGE_CENTER, 0, 60, 0.0)
	sites[-1]["y"] = 0.02                     # a finger over the paving that reaches under its ends
	sites[-1]["over_road"] = true
	_prop("fishing_jetty", "jetty", JETTY_POS, 0, 64, 0.0)
	sites[-1]["y"] = wl + 0.6
	sites[-1]["over_road"] = true
	decks.append({"rect": Rect2(-69.5, 27.5, 5.25, 5.5), "y": wl + 0.6})
	decks.append({"rect": Rect2(-64.5, 29.375, 8.5, 1.75), "y": wl + 0.6})
	# The bed stays deep until it is clear of the deck's open corner: where it bends up under the boards, who climbs it in plate has them
	# over his head and gets no further (test_out_of_the_water, (-64.4, 31.9)).
	if landscape.land_rev >= F.SLOPES_REV:
		extra_pads.append([Vector2(-64.125, 31.75), 0.0, F.Mat.GRAVEL, wl - 1.9, Vector2(1.125, 1.25), 1.25])
	# The watermill stands on a stone quay at the pond's west shore, its wheel in a race between the quay and the dam.
	var mill_y := snappedf(maxf(landscape.sample_height(MILL_POS.x, MILL_POS.y), wl + 1.0), 0.25)
	_structure("watermill", "watermill", MILL_POS, 0, 15, Vector2.ZERO)
	sites[-1]["y"] = mill_y
	extra_pads.append([MILL_POS + Vector2(-1.15, 0.0), 0.0, F.Mat.FLAG, mill_y, Vector2(4.6, 4.25), 2.0])
	for bp: Vector2 in ROAD_BANK:
		var west := bp.x < -86.0
		extra_pads.append([bp, 1.2, F.Mat.LUSH, wl + (3.25 if west else 2.75), Vector2.ZERO, 4.6])      # the road's own level: 0.1 more left a slab of earth on it
	# The last metres before the stone bridge's west end, where the river's own bank takes the road's bed away: level with the deck.
	extra_pads.append([Vector2(ValleyLandscapeBuilder.BRIDGE_CENTER.x - ValleyLandscapeBuilder.BRIDGE_HALF_LEN - 1.75, 7.0), 0.0, F.Mat.DIRT, ValleyLandscapeBuilder.BRIDGE_END_Y, Vector2(2.25, 3.5), 0.75])      # half a metre under the deck, no more: turf shone through its setts
	extra_pads.append([Vector2(-85.5, 6.75), 0.0, F.Mat.DIRT, ValleyLandscapeBuilder.BRIDGE_END_Y, Vector2(1.0, 2.125), 0.001])      # on to the road's own bed: the apron stood up between them as a slab
	extra_pads.append([Vector2(-81.75, 10.75), 0.0, F.Mat.LUSH, ValleyLandscapeBuilder.BRIDGE_END_Y - 0.25, Vector2(2.25, 0.5), 0.5])      # and its verge down to the bank
	# Beside the road there the ground lay in a trough half a metre deep between two level shoulders: filled, turf from side to side.
	for k in BRIDGE_VERGE.size() - 1:
		for q in 3:
			extra_pads.append([BRIDGE_VERGE[k].lerp(BRIDGE_VERGE[k + 1], float(q) / 3.0), 1.4, -1, ValleyLandscapeBuilder.BRIDGE_END_Y - 0.25, Vector2.ZERO, 0.5])
	for bp: Vector2 in ROAD_BANK:                         # halfway down, turf too
		var down := Vector2(0.75, 0.75) if bp.x < -86.0 else Vector2(0.0, 1.0)
		var at := bp + down * 2.5
		var moved := 0.0
		while landscape._query_road_info(at.x, at.y).x < 1.9 and moved < 2.0:      # beside the road, its apron too: in the bend one dug a pit into the bed
			at += down.normalized() * 0.25
			moved += 0.25
		if moved < 2.0:
			extra_pads.append([at, 0.5, F.Mat.LUSH, wl + 2.1, Vector2.ZERO, 1.3])
	slopes = landscape.land_rev >= F.SLOPES_REV
	var newest := landscape.land_rev >= F.RACE_REV
	if newest:                                             # the river's bank south of the stone bridge falls evenly to the shore: it broke off there in blocks two metres high
		extra_pads.append([Vector2(-78.6, 2.0), 0.3, -1, wl + 2.9, Vector2.ZERO, 5.0, false, 0.75])
	for wp: Array in watering(landscape.land_rev):
		extra_pads.append([wp[0], wp[1], wp[2], wl + float(wp[3]), Vector2.ZERO, wp[4], true])
	if landscape.land_rev >= F.HORSE_REV:
		var way := HORSE_WAY.duplicate()
		var mid := Vector2.ZERO
		for k in way.size():
			way[k].y += wl
			mid += Vector2(way[k].x, way[k].z) / way.size()
		var far := 0.0
		for w4 in way:
			far = maxf(far, mid.distance_to(Vector2(w4.x, w4.z)) + w4.w)
		extra_pads.append([mid, far, -1, wl, Vector2.ZERO, HORSE_WAY_M, true, 0.0, way])
	if newest:                                             # under the arch the path runs along one straight cut in the bank: the round pads bit a saw's edge into it
		extra_pads.append([Vector2(-75.375, 6.0), 0.0, F.Mat.MUD, wl + 0.35, Vector2(0.625, 3.25), 0.001, true])
	for k in RACE.size() - 1:
		# Cut as overlapping scoops, a bank sloping up on each side; the wheel's own stone channel is laid after.
		var len := RACE[k].distance_to(RACE[k + 1])
		for q in int(ceil(len / 1.0)):
			var t := float(q) / ceilf(len)
			var rp := RACE[k].lerp(RACE[k + 1], t)
			if (k > 4 or (newest and not _on_road_bank(rp))) and landscape.sample_height(rp.x, rp.y) < wl - 0.9:
				continue                                  # the pond is deeper here already
			extra_pads.append([rp, maxf(lerpf(RACE_HALF[k], RACE_HALF[k + 1], t) - 0.45, 0.3), -1, wl - 1.0, Vector2.ZERO, 2.8 if k < 5 else 1.7])
	# The road's own bed round the bend, level from verge to verge, or to the quay where that stands nearer: the river's bank, the pads
	# on it and the race's scoops bit into its outer half.
	var way: PackedVector2Array = landscape.road_splines["west_bridge_mill"]
	for k in way.size() - 1:
		for q in 4:
			var bed := way[k].lerp(way[k + 1], float(q) / 4.0)
			if bed.x > -84.0 or bed.x < -96.5:
				continue
			var room := 3.2
			for m in MILL_QUAY.size() - 1:
				room = minf(room, Geometry2D.get_closest_point_to_segment(bed, MILL_QUAY[m], MILL_QUAY[m + 1]).distance_to(bed) - 0.3)
			extra_pads.append([bed, room, -1, ValleyLandscapeBuilder.BRIDGE_END_Y, Vector2.ZERO, 0.5])
	# Outside it the pond is dug down to the wall's foot, so it stands in water and not on a beach.
	for k in range(1, MILL_WALL.size() - 1):
		var we: Vector2 = MILL_WALL[k][0]
		extra_pads.append([we + (Vector2(-83.5, 25.0) - we).normalized() * 1.9, 1.3, -1, wl - 1.25, Vector2.ZERO, 1.6])
		extra_pads.append([we, 0.9, F.Mat.GRAVEL, wl - 1.0, Vector2.ZERO, 0.6])      # no sand of the old bank left leaning on it
		if k < 4:
			extra_pads.append([we.lerp(MILL_WALL[k + 1][0], 0.5), 0.9, F.Mat.GRAVEL, wl - 1.0, Vector2.ZERO, 0.6])
	# The outer wall: a course of square pads a quarter metre apart, sheer on both sides.
	for k in MILL_WALL.size() - 1:
		var wa: Vector2 = MILL_WALL[k][0]
		var wb: Vector2 = MILL_WALL[k + 1][0]
		var wn := int(ceil(wa.distance_to(wb) / 0.3))
		for q in wn:
			var wt := float(q) / float(wn)
			extra_pads.append([wa.lerp(wb, wt), 0.0, F.Mat.FLAG, wl + float(MILL_WALL[k][1]), Vector2(MILL_WALL_R, MILL_WALL_R), 0.001])      # no apron: a rim cell between wall and bed kept the bed's sand, a bite with a yellow block in it
	# The landing on the weir, level with its crest: where a traveller stands to look at the mill (test_landmarks_dry: 14 m before it).
	extra_pads.append([MILL_LANDING, 0.0, F.Mat.FLAG, wl + 0.5, Vector2(1.5, 1.25), 0.001])
	# On to the weir's bend: between the two lay a notch a metre wide with sides too steep to stand on (test_out_of_the_water, (-86.8, 24.5)).
	if landscape.land_rev >= F.RACE_REV:
		extra_pads.append([Vector2(-91.0, 22.75), 0.0, F.Mat.FLAG, wl + 0.5, Vector2(1.0, 0.75), 0.001])
	# Its steps down into the pond, a quarter metre each: a swimmer's feet hang 1.07 m under the water (test_dry_after_water).
	for k in 7:
		extra_pads.append([MILL_LANDING + Vector2(0.5, 1.5 + 0.5 * k), 0.0, F.Mat.FLAG, wl + 0.25 * float(1 - k), Vector2(0.75, 0.25), 0.001])
	extra_pads.append([MILL_POS + Vector2(3.5, 0.0), 0.0, F.Mat.FLAG, mill_y, Vector2(0.625, 2.0), 0.05])      # the wheel's outer bearing
	extra_pads.append([MILL_POS + Vector2(2.125, 0.75), 0.0, F.Mat.GRAVEL, wl - 1.25, Vector2(0.75, 4.35), 0.05])
	_prop("mill_sacks", "crates", MILL_POS + Vector2(-2.5, 4.75), 2, 52, 0.0)
	# A rock spit at the foot of the falls, so the traveller stands dry before them.
	extra_pads.append([FALLS_SPIT, 4.25, F.Mat.ROCK, wl + 0.65, Vector2.ZERO, 2.5])
	extra_pads.append([FALLS_SPIT + Vector2(5.0, 1.5), 3.0, F.Mat.GRAVEL, wl + 0.65, Vector2.ZERO, 2.5])
	# It is a shelf of the cliff's own beds: one layer lies over it, another breaks off lower toward the fall, dark with spray; its
	# east end only wet, no lower: who climbs out there walks on.
	for sh: Array in [[Vector2(-2.6, -0.4), 1.5, F.Mat.ROCK, 0.9], [Vector2(-3.3, 1.2), 1.2, F.Mat.ROCK, 0.9], [Vector2(2.9, 2.1), 1.1, F.Mat.ROCK, 0.9],
			[Vector2(-1.6, -3.4), 2.1, F.Mat.WET, 0.4], [Vector2(0.9, -3.0), 1.9, F.Mat.WET, 0.4], [Vector2(2.9, -2.4), 1.6, F.Mat.WET, 0.65], [Vector2(-0.2, -2.2), 1.2, F.Mat.WET, 0.65]] if slopes else []:
		extra_pads.append([FALLS_SPIT + (sh[0] as Vector2), sh[1], sh[2], wl + float(sh[3]), Vector2.ZERO, 0.4])
	# Roadside vignettes: exactly the planner's placements (yaw snapped to the voxel grid's quarter turns).
	for pl: Dictionary in grammar.placements:
		var t := String(pl["type"])
		var pad: Array = VIGNETTE_PAD.get(t, [3.0, -1])
		var yaw := float(pl["yaw"])
		sites.append({"id": String(pl["id"]), "kind": "prop", "type": t, "pos": pl["pos"] as Vector2,
			"rot": quarter(Vector2(sin(yaw), cos(yaw))), "seed": int(pl.get("number", 1)) + 100, "radius": float(pad[0]),
			"pad_mat": int(pad[1]), "vignette": true, "placement": pl, "half": Vector2.ZERO})
	_boundaries()
	_bridge_verge(landscape)
	sites.assign(sites.filter(func(st: Dictionary) -> bool: return not CLEARED_FOR_WALKING.has(String(st["id"]))))
	var homes := HomeDwellers.all()
	for st: Dictionary in sites:
		if homes.get(String(st["id"])) is Dictionary and String(st["kind"]) == "structure":
			st["home"] = homes[String(st["id"])]          # who its inside is furnished for (the walls stay the seed's)
	ThemeTown.apply(self)      # B5: what stands here under a theme with a town of its own (nothing for the default theme)


## Life at the square's edges and along the four lanes out of town (round three: the hamlet reference is denser):
## washing lines behind the cottages, wains, the smith's stock and brazier, a trough, a hen run, trade signs,
## benches, stacked goods, and on each lane woodpiles, gardens and a cart. All of it is voxel craft merged into the
## town's chunks, so it adds vertices, not draw calls.
func _town_life() -> void:
	var rows: Array = [
		# id, type, pos, rot, seed
		# Its horseshoe board looks to the square, where people come from; north of the way out of the training yard's west gate
		# (at (13.75, 15.5) its bar rack stopped a horse at the gallop).
		["smith_stock", "smith_stock", Vector2(15.25, 11.75), 3, 120],
		["washing_nw", "washing_line", Vector2(-33.5, 18.5), 0, 121],
		["washing_s", "washing_line", Vector2(-10.5, 33.0), 0, 122],
		["washing_ne", "washing_line", Vector2(17.5, -37.5), 1, 123],
		["washing_e", "washing_line", Vector2(42.5, -18.0), 0, 124],
		["washing_n_lane", "washing_line", Vector2(14.0, -52.0), 1, 125],
		["wain_n", "hay_wagon", Vector2(-3.5, -46.0), 2, 126],
		["wain_granary", "hay_wagon", Vector2(32.5, -26.0), 0, 127],
		["trough_rail", "water_trough", Vector2(-24.5, -5.5), 0, 128],
		["coop_s", "chicken_coop", Vector2(-28.0, 27.0), 0, 129],
		["sign_granary", "sign", Vector2(19.75, -16.5), 0, 2],
		["sign_cobbler", "sign", Vector2(5.5, -27.0), 0, 3],
		["sign_baker", "sign", Vector2(-5.5, -28.25), 0, 4],
		["bench_s", "bench", Vector2(-1.5, 12.5), 2, 130],
		["bench_se", "bench", Vector2(13.0, 10.5), 3, 131],
		["crates_notice", "crates", Vector2(12.5, -23.5), 0, 132],
		["barrels_flagon_w", "barrels", Vector2(-27.5, -16.25), 0, 133],
		["crates_cottage_n", "crates", Vector2(-12.0, -27.0), 1, 134],
		["woodpile_lane_e", "woodpile", Vector2(46.0, -11.0), 0, 135],
		["wain_lane_e", "hay_wagon", Vector2(56.0, -12.5), 0, 136],
		["washing_lane_e", "washing_line", Vector2(60.0, 9.5), 0, 137],
		["woodpile_lane_n", "woodpile", Vector2(-4.0, -56.0), 1, 138],
		["barrels_lane_w", "barrels", Vector2(-44.0, -6.0), 0, 139],
		["coop_lane_w", "chicken_coop", Vector2(-48.0, 10.5), 0, 140],
		["bench_lane_w", "bench", Vector2(-40.0, 9.25), 0, 141],
		["woodpile_lane_s", "woodpile", Vector2(-3.0, 45.0), 1, 142],
		["wain_lane_s", "hay_wagon", Vector2(13.5, 46.0), 1, 143],
	]
	for r: Array in rows:
		_prop(String(r[0]), String(r[1]), r[2] as Vector2, int(r[3]), int(r[4]), 0.0)
	for g: Array in [["s_lane", Vector2(14.5, 34.5), 0], ["w_flagon", Vector2(-36.5, -22.0), 3], ["e_lane", Vector2(48.0, 9.5), 0],
			["n_lane", Vector2(14.5, -60.5), 1], ["s_lane2", Vector2(-4.0, 56.0), 0]]:
		var gp: Vector2 = g[1]
		_prop("garden_" + String(g[0]), "garden", gp, int(g[2]), 150 + sites.size(), 0.0)
		var gh := Vector2(3.0, 2.5) if (int(g[2]) & 1) == 0 else Vector2(2.5, 3.0)
		extra_pads.append([gp, 0.0, F.Mat.SOIL, NAN, gh])
	_town_fringe()


## The town's outer ring (round three, test_valley_ground (b)): Belorgard thinned out to meadow 35 m from the
## crossroads, where the hamlet reference keeps going. Four more cottages on back lots facing the town, each with
## its garden and a working corner, an orchard of hand-planted trees, and a fold, a hay rick and bee skeps where the
## lanes run out. Two of the cottages reuse grown volumes already in the craft cache (seeds 22, 23), so the cold
## load grows two new buildings, not four. All of it merges into the town's chunks: vertices, not draw calls.
func _town_fringe() -> void:
	for c: Array in [["cottage_back_nw", Vector2(-27.0, -40.0), 0, 24], ["cottage_back_ne", Vector2(33.0, -37.0), 0, 25],
			["cottage_back_se", Vector2(37.0, 32.0), 2, 23], ["cottage_back_sw", Vector2(-30.0, 38.0), 2, 22]]:
		_structure(String(c[0]), "cottage", c[1], int(c[2]), int(c[3]), Vector2(3.5, 3.1))
		smoke.append(String(c[0]))
	var rows: Array = [
		# id, type, pos, rot, seed: the cottages' gardens and yards, then the fringe
		["garden_back_nw", "garden", Vector2(-19.5, -38.5), 1, 160],
		["woodpile_back_nw", "woodpile", Vector2(-33.5, -36.0), 1, 161],
		["garden_back_ne", "garden", Vector2(40.0, -36.0), 1, 162],
		["washing_back_ne", "washing_line", Vector2(31.0, -44.5), 0, 163],
		["garden_back_se", "garden", Vector2(29.5, 34.0), 1, 164],
		["woodpile_back_se", "woodpile", Vector2(43.5, 30.0), 1, 165],
		["garden_back_sw", "garden", Vector2(-22.5, 36.5), 1, 166],
		["coop_back_sw", "chicken_coop", Vector2(-37.5, 33.5), 1, 167],
		["fold_nw", "shepherd_fold", Vector2(-44.0, -28.0), 0, 168],
		["rick_se", "hay_rick_and_wain", Vector2(28.0, 44.5), 0, 169],
		["skeps_e", "beehive_garden", Vector2(44.0, 21.5), 3, 170],
		["woodpile_ne", "woodpile", Vector2(44.0, -28.0), 0, 171],
		["crates_n", "crates", Vector2(-12.0, -50.0), 0, 172],
		["garden_s", "garden", Vector2(-14.0, 46.5), 0, 173],
	]
	for r: Array in rows:
		_prop(String(r[0]), String(r[1]), r[2] as Vector2, int(r[3]), int(r[4]), 0.0)
		if String(r[1]) == "garden":
			var gh := Vector2(3.0, 2.5) if (int(r[3]) & 1) == 0 else Vector2(2.5, 3.0)
			extra_pads.append([(r[2] as Vector2).snapped(Vector2(0.25, 0.25)), 0.0, F.Mat.SOIL, NAN, gh])
	# The orchard south-west of the Flagon's lane and a few trees between the back lots.
	for t: Array in [[Vector2(-22.0, 45.0), "oak_b"], [Vector2(-28.5, 46.5), "oak_a"], [Vector2(-15.5, 53.0), "birch_a"],
			[Vector2(-20.0, -46.5), "oak_a"], [Vector2(36.5, 39.5), "birch_a"], [Vector2(24.5, -46.0), "oak_b"],
			[Vector2(44.5, 37.0), "oak_a"], [Vector2(-36.5, -42.5), "birch_a"]]:
		town_trees.append({"pos": (t[0] as Vector2).snapped(Vector2(0.25, 0.25)), "variant": String(t[1])})


## Whether the road's bank (ROAD_BANK, and its turf halfway down) lies over `p`: the race is cut through it there, however deep the bare
## land under it is. Without that the wheel stood dry (test_water, 2).
func _on_road_bank(p: Vector2) -> bool:
	for ep: Array in extra_pads:
		if int(ep[2]) == F.Mat.LUSH and ep[4] == Vector2.ZERO and float(ep[5]) >= 1.3 and p.distance_to(ep[0]) < float(ep[1]) + float(ep[5]):
			return true
	return false


## WATERING as a ground of that number has it.
static func watering(land_rev: int) -> Array:
	if land_rev >= F.RACE_REV:
		return WATERING.filter(func(w: Array) -> bool: return not TILL_RACE.has(w[0]) and not (land_rev >= F.HORSE_REV and TILL_HORSE.has(w[0]))) + SINCE_RACE
	return WATERING if land_rev >= F.SLOPES_REV else WATERING.filter(func(w: Array) -> bool: return not SINCE_SLOPES.has(w[0]))


## Where feet and hooves have worn the bank bare, [place, radius]: the pads of `watering`, and the horses' way.
static func worn_places(land_rev: int) -> Array:
	var out := watering(land_rev)
	if land_rev >= F.HORSE_REV:
		for k in HORSE_WAY.size() - 1:
			for q in 3:
				var w4 := HORSE_WAY[k].lerp(HORSE_WAY[k + 1], q / 3.0)
				out.append([Vector2(w4.x, w4.z), w4.w])
	return out


static func on_horse_way(p: Vector2, r: float) -> bool:
	return F._trodden_at(HORSE_WAY, p.x, p.y).y < r


## The ground of the stair in the barrow's mouth, a pad a step. A journey begun before there was a stair gets it too: it is
## the only thing its ground does not keep (test_home_land.gd).
static func barrow_stair_pads() -> Array:
	var out: Array = []
	for k in BARROW_STEPS:
		var deep := 0.25 if k < BARROW_STEPS - 1 else 1.0
		out.append([Vector2(-14.0, 136.25 + 0.5 * k + deep), 0.0, F.Mat.FLAG, BARROW_FLOOR_Y - 0.25 * (k + 1), Vector2(1.5, deep), 0.001])
	return out


## Where the ground is no longer what an earlier journey was played on, by the number (ValleySession.GROUND_REV) it changed with:
## squares of 16 m by their low corner (x, z in m), and why. Whoever changes Belorgard's ground raises that number by one and adds
## his squares under it: a load sets right who stood there (ValleyWorld.settled), looking only at numbers newer than the save's, and
## test_home_land.gd holds the old ground to the last cell everywhere else. Differences in height are new less old.
const MOVED_GROUND: Dictionary[int, Dictionary] = {
	1: {
		Vector2i(-80, 0): "03d50cde6, 247dcdadd: the watering place under the bridge (-2.75 to 1.0 m)",
		Vector2i(-96, 0): "03d50cde6, 247dcdadd: the mill road's level bend, the path down from it (-0.5 to 1.5 m)",
		Vector2i(-96, 16): "03d50cde6: the bank beside the bend, moved off the road's bed (0 to 4.0 m)",
		Vector2i(-32, 112): "03d50cde6: the switchback under the crag, made less steep (-1.5 to 1.0 m)",
		Vector2i(-16, 112): "03d50cde6: the same (-1.5 to 1.5 m)",
		Vector2i(-32, 128): "03d50cde6: the same (-1.25 to 0 m)",
		Vector2i(-16, 128): "03d50cde6: the same, and the stair under the arch (-2.25 to 0 m)",
	},
	2: {},                               # the natural slopes: a journey begun before them keeps its cells (ValleySession.home_land_rev)
	3: {},                               # the mill race no longer cut into the pond's own bed, the bank and the path by the stone bridge: the same
	4: {},                               # how far the falls' spray blackens the rock (heights as they were): the same
}
const BARROW_STAIR_REV := 1            # the number the stair in the barrow's mouth came with


## Has the ground at (x, z) changed since a save that says `since`?
static func ground_moved(x: float, z: float, since: int) -> bool:
	var low := Vector2i(floori(x / 16.0) * 16, floori(z / 16.0) * 16)
	for rev: int in MOVED_GROUND:
		if rev > since and MOVED_GROUND[rev].has(low):
			return true
	return false


## The ground those pads cut (x, z in m): VoxelTerrainField measures a pad on half-metre squares, by their middles.
static func barrow_cut() -> Rect2:
	var pads_v := barrow_stair_pads()
	var first: Array = pads_v[0]
	var box := Rect2((first[0] as Vector2) - (first[4] as Vector2), (first[4] as Vector2) * 2.0)
	for p: Array in pads_v:
		box = box.merge(Rect2((p[0] as Vector2) - (p[4] as Vector2), (p[4] as Vector2) * 2.0))
	var lo := ((box.position - Vector2(0.25, 0.25)) * 2.0).ceil() * 0.5
	var hi := ((box.end + Vector2(0.25, 0.25)) * 2.0).floor() * 0.5
	return Rect2(lo, hi - lo)


## VoxelTerrainField pads: [centre, radius, material or -1, height or NAN, half extents or ZERO, apron (m)].
func pads() -> Array:
	var out: Array = []
	# The square is one level floor out to its flagged rim; lots and stalls on the paving keep that level (a pad at
	# the ground's own height left 0.25 m ledges across the setts), the rest set their own pads after.
	out.append([F.SQUARE_C, 0.0, -1, SQUARE_Y, F.SQUARE_R, 4.0])
	for s: Dictionary in sites:
		var half: Vector2 = s.get("half", Vector2.ZERO)
		var p: Vector2 = s["pos"]
		var hgt := SQUARE_Y if F.square_weight(p.x, p.y) > 0.0 else float(s.get("pad_y", NAN))
		if half != Vector2.ZERO:
			out.append([p, 0.0, int(s["pad_mat"]), hgt, half])
		elif float(s["radius"]) > 0.0:
			out.append([p, float(s["radius"]), int(s["pad_mat"]), hgt, Vector2.ZERO])
	out.append_array(extra_pads)
	if slopes:
		for st: Array in STANDS:
			var y := ValleyLandscapeBuilder.WATER_LEVEL + float(st[4]) if st.size() > 4 else NAN
			out.append([st[0], 0.0, st[2], y, st[1], st[3]] if st[1] is Vector2 else [st[0], st[1], st[2], y, Vector2.ZERO, st[3]])
	return out


## Buildings: `half` is the levelled lot (half extents in world axes, m).
func _structure(id: String, type: String, pos: Vector2, rot: int, sd: int, half: Vector2, mat := int(F.Mat.YARD)) -> void:
	sites.append({"id": id, "kind": "structure", "type": type, "pos": pos.snapped(Vector2(0.25, 0.25)), "rot": rot, "seed": sd,
		"radius": maxf(half.x, half.y), "half": half, "pad_mat": mat, "vignette": false})


func _prop(id: String, type: String, pos: Vector2, rot: int, sd: int, radius: float, mat := -1, vignette := false) -> void:
	sites.append({"id": id, "kind": "prop", "type": type, "pos": pos.snapped(Vector2(0.25, 0.25)), "rot": rot, "seed": sd,
		"radius": radius, "half": Vector2.ZERO, "pad_mat": mat, "vignette": vignette})


func _clear_of_sites(p: Vector2, pad: float) -> bool:
	for s: Dictionary in sites:
		var half: Vector2 = s.get("half", Vector2.ZERO)
		var sp: Vector2 = s["pos"]
		if half != Vector2.ZERO:
			if absf(p.x - sp.x) < half.x + pad and absf(p.y - sp.y) < half.y + pad:
				return false
		elif sp.distance_to(p) < maxf(float(s["radius"]), 0.75) + pad:
			return false
	return true


## Lamp posts on the town's roads: one every ~17 m within 70 m of the crossroads, alternating sides.
func _lamps() -> void:
	var k := 0
	for rid in grammar.road_ids():
		var hw := 3.5 if grammar.road_class(rid) == "arterial" else 1.6
		var total := grammar.length(rid)
		var s := 9.0
		while s < total:
			var smp := grammar.sample(rid, s)
			var p: Vector2 = smp["pos"]
			if p.length() > 70.0:
				break
			var tg: Vector2 = smp["tangent"]
			var nrm := Vector2(-tg.y, tg.x) * (1.0 if (k % 2) == 0 else -1.0)
			var lp := p + nrm * (hw + 1.0)
			if _clear_of_sites(lp, 1.0) and F.square_weight(lp.x, lp.y) < 0.35:
				_prop("lamp_%d" % k, "lamp_post", lp, quarter(-nrm), 70 + k, 0.0)
			k += 1
			s += 17.0


## West of the stone bridge the turf lay a step under the road, with the hedge far behind the step: raised to the road's level as far
## as the hedge, which hides what is left of it.
func _bridge_verge(landscape: ValleyLandscapeBuilder) -> void:
	var foot := ValleyLandscapeBuilder.BRIDGE_CENTER - Vector2(ValleyLandscapeBuilder.BRIDGE_HALF_LEN, 6.0)
	for r: Dictionary in runs:
		var pts: PackedVector2Array = r["pts"]
		if String(r["type"]) != "hedge" or pts[0].distance_to(foot) > 6.0:
			continue
		for k in pts.size() - 1:
			var n := (pts[k + 1] - pts[k]).normalized().orthogonal()
			if landscape._query_road_info(pts[k].x + n.x, pts[k].y + n.y).x > landscape._query_road_info(pts[k].x - n.x, pts[k].y - n.y).x:
				n = -n                                    # toward the road
			for d: float in [1.3, 2.9]:
				extra_pads.append([pts[k] + n * d, 1.1, -1, ValleyLandscapeBuilder.BRIDGE_END_Y, Vector2.ZERO, 0.25])


## Field boundaries along the roads outside the town: drystone walls in farmland, hedges on the lanes, post-and-rail
## by the woods. Runs break for gates every 30 to 45 m and wherever a site or another road is in the way.
func _boundaries() -> void:
	for rid in grammar.road_ids():
		var cls := grammar.road_class(rid)
		var hw := 3.5 if cls == "arterial" else 1.6
		var total := grammar.length(rid)
		for side: int in [-1, 1]:
			var type := "wall" if cls == "arterial" else ("hedge" if cls == "lane" else "fence")
			if cls == "arterial" and side > 0:
				type = "hedge"
			var off := hw + (4.0 if cls == "arterial" else 2.5)
			var cur := PackedVector2Array()
			var s := 0.0
			var gate_at := 34.0 + float((rid.hash() + side * 7) & 7) * 2.0
			var since := 0.0
			while s <= total:
				var smp := grammar.sample(rid, s)
				var p: Vector2 = smp["pos"]
				var tg: Vector2 = smp["tangent"]
				var q := p + Vector2(-tg.y, tg.x) * float(side) * off
				var ok := p.length() > 78.0 and absf(q.x) < 250.0 and absf(q.y) < 250.0 and _clear_of_sites(q, 1.5)
				# Trails only get fences in stretches (every other 60 m), so the woods stay open.
				if cls == "trail" and (int(s / 60.0) + (0 if side > 0 else 1)) % 2 == 0:
					ok = false
				if ok and since > gate_at:
					ok = false
					if since > gate_at + 3.0:
						since = 0.0
				if ok:
					cur.append(q)
				elif cur.size() > 0:
					if cur.size() >= 6:
						runs.append({"type": type, "pts": cur, "road": rid})
					cur = PackedVector2Array()
				since += 1.0
				s += 1.0
			if cur.size() >= 6:
				runs.append({"type": type, "pts": cur, "road": rid})
	# Yard fences between the cottages on the town's outer ring (pieces on a road are left out, so gates open
	# where the roads pass).
	for fr: Array in [[Vector2(-36.5, -7.0), Vector2(-36.5, 8.0)], [Vector2(-5.0, -36.5), Vector2(5.5, -36.5)], [Vector2(37.75, -6.5), Vector2(37.75, 9.5)],
			[Vector2(-27.5, 20.0), Vector2(-22.0, 26.5)], [Vector2(15.5, -34.5), Vector2(27.5, -27.0)]]:
		var fa: Vector2 = fr[0]
		var fb: Vector2 = fr[1]
		var fp := PackedVector2Array()
		var fn := int(ceil(fa.distance_to(fb)))
		for k in fn + 1:
			fp.append(fa.lerp(fb, float(k) / float(fn)))
		runs.append({"type": "fence", "pts": fp, "road": "town"})
