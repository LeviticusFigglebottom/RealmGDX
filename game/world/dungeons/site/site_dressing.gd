class_name SiteDressing
extends RefCounted
## What gives each layout style of a site dungeon its own story: the pieces the eye keeps (a chieftain's ship, a wall of
## skulls, a drowned god, a dead beast's ribs), set by SiteDungeonBuilder after the mission's own pieces have their
## places. Every piece asks the builder for free floor (spot / wall_piece: never on a lane, a door, a chest or a plate)
## or hangs over HANG, so the walk lint's floor and headroom are not touched. Pure voxels, worker-safe, the builder's
## own generator for every draw. Styles and palette groups only: no theme names. The pieces are in SiteDressingKit.
##
## `b` is the builder's working object (SiteDungeonBuilder._B), `rm` a room record of it.

const K := preload("res://world/dungeons/site/site_dressing_kit.gd")
const V := preload("res://world/dungeons/site/site_dressing_rooms.gd")
## What lies about on the floors of each style (palette groups).
const LITTER := {"axial": [&"bone", &"dcobble", &"rag"], "lattice": [&"bone", &"bone", &"dcobble"], "organic": [&"drock", &"drock", &"bone"],
	"drift": [&"drock", &"dtimber", &"rust"], "compound": [&"dcobble", &"dplank", &"straw"], "concentric": [&"clay", &"cstone", &"dmoss"],
	"great_halls": [&"cstone", &"sbasalt", &"rust"], "stack": [&"book", &"wax", &"dplaster"], "channel_grid": [&"silt", &"rag", &"bone"],  # theme-lint: ok (VoxelPalette group ids)
	"burrow": [&"bone", &"straw", &"rag"], "terraced": [&"drock", &"silt", &"bone"], "den": [&"bone", &"bone", &"fur"],
	"hollow_stone": [&"sice", &"drock", &"sice"], "rootwork": [&"dtimber", &"bone", &"silt"],
	"stepped_mount": [&"cstone", &"dtimber", &"clay"]}


## The one large piece a room is built round, set before pillars, props and the mission's own things take the floor.
static func first(b: RefCounted) -> void:
	for id: String in b.room_ids:
		var rm: Dictionary = b.rooms[id]
		if bool((rm.r as Dictionary).get("bare", false)):      # laid out by hand, and it says it dresses itself
			continue
		var big := int(rm.hx) * int(rm.hz) >= 1000
		var grand := String(rm.role) == "boss" or (b.set_piece_rooms as Dictionary).has(id)
		var entry := String(rm.role) in ["entrance", "stair_up", "stair_down"]
		if (rm.feats as Dictionary).has("his_altar"):
			V.his_altar(b, rm)                       # (before anything else takes the floor between it and him)
		match String(b.style):
			"axial":
				if grand:
					K.ship(b, rm)
			"concentric":
				if grand or big or String(rm.role) == "hall":
					K.idol(b, rm)
					V.altar(b, rm)
			"great_halls":
				if grand or big:
					K.guardian(b, rm)
					K.guardian(b, rm)
				if big and not entry and b.R.chance(0.5):
					V.shaft(b, rm, "lava" if b.R.chance(0.5) else "crystal")
			"drift":
				if big and not entry and b.R.chance(0.5):
					V.shaft(b, rm, "lamps")
			"den":
				if big or grand:
					K.ribcage(b, rm)
			"terraced":
				if String(b.lkind).contains("lava") and not (rm.feats as Dictionary).has("lava"):
					V.fire_river(b, rm)
			"channel_grid":
				if big and b.R.chance(0.5):
					V.shaft(b, rm, "wglow")
			"organic":
				if big and not entry and b.R.chance(0.35):
					V.shaft(b, rm, "crystal")
			"hollow_stone":                          # the stone is dull at its rind and lit at its heart
				if not entry:
					K.crystal_lining(b, rm, 1.0 if grand else (0.55 if big else 0.3))
			"stepped_mount":
				for i in (4 if grand else (2 if big and not entry else 1)):
					K.stone_cat(b, rm)
			"rootwork":
				if grand:
					K.sick_heart(b, rm)
				K.sick_roots(b, rm, 7 if grand else (4 if big else 2))


static func dress(b: RefCounted) -> void:
	for id: String in b.room_ids:
		var rm: Dictionary = b.rooms[id]
		if bool((rm.r as Dictionary).get("bare", false)):      # laid out by hand, and it says it dresses itself
			continue
		var big := int(rm.hx) * int(rm.hz) >= 1000
		var grand := String(rm.role) == "boss" or (b.set_piece_rooms as Dictionary).has(id)
		match String(b.style):
			"axial": _axial(b, rm, big, grand)
			"lattice": _lattice(b, rm, big, grand)
			"organic": _organic(b, rm, big, grand)
			"drift": _drift(b, rm, big, grand)
			"compound": _compound(b, rm, big, grand)
			"concentric": _concentric(b, rm, big, grand)
			"great_halls": _great_halls(b, rm, big, grand)
			"stack": _stack(b, rm, big, grand)
			"channel_grid": _channels(b, rm, big, grand)
			"burrow": _burrow(b, rm, big, grand)
			"terraced":
				if String(b.lkind).contains("lava"):
					_molten(b, rm, big, grand)
				else:
					_drowned(b, rm, big, grand)
			"den": _den(b, rm, big, grand)
			"hollow_stone":
				if String(rm.role) != "entrance":
					K.crystals(b, rm, 5 if grand else (3 if big else 1))
			"stepped_mount": _mount(b, rm, big, grand)
			"rootwork":
				K.root_pillar(b, rm)
				if b.R.chance(0.5):
					K.shrouded(b, rm)
				K.glow_strands(b, rm, 10 if big else 4)
		if String(b.style) != "stack" and String(rm.role) != "entrance" and b.R.chance(0.28):
			V.collapse(b, rm)
		if not grand and b.R.chance(0.35):
			V.last_camp(b, rm)
		V.litter(b, rm, LITTER.get(String(b.style), [&"dcobble"]))


static func _axial(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	if grand:
		K.wisp_bowl(b, rm)
	for i in (3 if big else 1):
		K.standing_stone(b, rm)
	K.mural(b, rm, K.SPIRAL, 2, &"chalk", 12)
	if grand or b.R.chance(0.45):
		K.wisp_bowl(b, rm)
	K.wall_ribs(b, rm, 28, &"cstone", 4)
	if big:
		K.chandelier(b, rm, &"bone")


static func _lattice(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	for i in (3 if grand else 1):
		K.skull_pillar(b, rm)
	K.fresco(b, rm)
	if b.R.chance(0.4):
		K.shrouded(b, rm)
	for i in (4 if grand else 2):
		b._candle_cluster(rm)
	if big or grand:
		K.chandelier(b, rm, &"bone")


static func _organic(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	if int(b.level) == 0 and (String(rm.role) == "entrance" or big or b.R.chance(0.3)):
		K.sky_shaft(b, rm, 9)
	for i in (3 if big else 1):
		K.flowstone_column(b, rm)
	if grand or b.R.chance(0.45):
		K.crystals(b, rm, 3 if grand else 2)


static func _drift(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	if big or grand or b.R.chance(0.3):
		K.windlass(b, rm)
	for i in (2 if big else 1):
		K.lantern(b, rm)
	K.ore_heap(b, rm)
	if b.R.chance(0.6):
		K.tool_rack(b, rm)
	if grand or b.R.chance(0.4):
		K.vein(b, rm, K.GOLD)


static func _compound(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	if big or b.R.chance(0.45):
		K.tent(b, rm)
	if String(rm.role) != "side" and b.R.chance(0.6):
		K.cook_fire(b, rm)
	if b.R.chance(0.45):
		K.cage(b, rm)
	for i in (2 if grand else 1):
		K.banner(b, rm, &"rug", b.R.i(1, 2))
	if b.R.chance(0.5):
		K.tool_rack(b, rm)
	if b.R.chance(0.4):
		K.vines(b, rm, 2)


static func _concentric(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	if grand or b.R.chance(0.5):
		K.flame_bowl(b, rm)
	K.mural(b, rm, K.EYE, 2, &"cstone", 14)
	for i in 2:
		K.urns(b, rm)
	K.vines(b, rm, 4 if big else 2)


static func _great_halls(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	for i in (4 if grand else (2 if big else 1)):
		K.guardian(b, rm)
	for i in (2 if big or grand else 1):
		K.flame_bowl(b, rm)
	K.inlay_band(b, rm)
	if big or grand:
		K.banner(b, rm, &"rug", 0)
		K.banner(b, rm, &"rug", 0)
		K.chandelier(b, rm, K.IRON)


## Terraces under a forest: light down a shaft where there is sky to have, a sun on the wall, offerings, roots through the roof.
static func _mount(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	if int(b.level) == 0 and String(rm.role) != "entrance" and (grand or b.R.chance(0.2)):
		K.sky_shaft(b, rm, 6)
	if grand:
		K.star_floor(b, rm)
	K.mural(b, rm, K.SUNBURST if grand or b.R.chance(0.5) else K.FRET, 2, &"rug", 14)
	if grand or b.R.chance(0.4):
		K.flame_bowl(b, rm)
	K.urns(b, rm)
	if not grand and b.R.chance(0.45):
		K.root_pillar(b, rm)
	K.vines(b, rm, 2 if big else 1)


static func _stack(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	for i in (3 if big or grand else 1):
		K.window(b, rm)
	K.star_floor(b, rm)
	K.hung_lamp(b, rm, &"coldlamp")
	if grand or b.R.chance(0.35):
		K.crystals(b, rm, 1)
	if b.R.chance(0.4):
		K.banner(b, rm, &"damask", 1)


static func _channels(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	for i in (2 if big or grand else 1):
		K.outfall_pipe(b, rm)
	if int(b.level) == 0 and b.R.chance(0.6):
		K.sky_shaft(b, rm, 5)
	if b.R.chance(0.6):
		K.barrels(b, rm)
	if grand:
		K.cage(b, rm)


static func _burrow(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	if String(rm.role) != "side" and b.R.chance(0.7):
		K.cook_fire(b, rm)
	for i in (3 if big else 2):
		K.great_mushroom(b, rm)
	for i in (3 if grand else 1):
		K.trophy_pole(b, rm)
	if b.R.chance(0.35):
		K.cage(b, rm)
	K.root_pillar(b, rm)


static func _drowned(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	if big or b.R.chance(0.3):
		K.boat(b, rm)
	for i in (3 if big else 1):
		K.broken_column(b, rm)
	K.glow_strands(b, rm, 12 if big else 5)
	if grand or b.R.chance(0.35):
		K.crystals(b, rm, 2)
	K.flowstone_column(b, rm)


static func _molten(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	for i in (2 if big or grand else 1):
		K.lava_fall(b, rm)
	for i in (3 if big else 2):
		K.obsidian(b, rm)
	K.fissure(b, rm)


static func _den(b: RefCounted, rm: Dictionary, big: bool, grand: bool) -> void:
	if grand or b.R.chance(0.4):
		K.great_skull(b, rm)
	if int(b.level) == 0 and (String(rm.role) == "entrance" or big):
		K.sky_shaft(b, rm, 11)
	K.claw_marks(b, rm)
	if b.R.chance(0.5):
		K.flowstone_column(b, rm)
