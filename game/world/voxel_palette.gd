class_name VoxelPalette
extends RefCounted
## Realm's voxel palette: a few hand-picked shades per material, Barony style. A volume holds at most
## 255 colours, so each kit (overworld, dungeon) carries the shared set plus only its own groups.
## Each group is an Array[int] of palette ids. Colours are authored in sRGB and stored linear.

var groups: Dictionary = {}
var _kit := &""
const ROLES_REL := "structures/material_roles.json"
var _roles: Dictionary = {}      # part -> group, as made_of found it
## The cottage-grammar kit (spikes/cottages / hamlet): the town kit without forest-only groups (50 ids),
## so the culture and condition materials below fit in the 255 a volume holds.
const COTTAGE_SKIP := [&"oakleaf", &"birchleaf", &"pine", &"bush", &"birch", &"deadwood", &"litter", &"capred",
		&"capbrown", &"stem", &"wheat", &"crop", &"lily"]
## Decor the matter kit (the Crucible) leaves out, to make room for the simulation's own shades.
const MATTER_SKIP := [&"fish", &"fur", &"cateye", &"hat", &"beard", &"coat", &"apron", &"nose", &"ginger", &"linen",
		&"bread", &"cheese", &"meat", &"ale", &"quilt", &"damask", &"goblin", &"gobeye", &"stained", &"elixir"]
var _entries: Array = [null]  # index 0 = air; entries are [Color linear, sway, glow, surface]

## Surface kinds (UV.y in the mesh). shaders/voxel.gdshader holds the matching table:
## how rough and shiny each is, and how it takes rain (porous things darken, hard things gloss).
enum Surface { MATTE, LEAF, STONE, WOOD, METAL, GLASS, SOIL, CLOTH, SKIN, MUD, GRASS, HANG, SEEP, PANE, WATER }
## Every group called after water is living water (voxel.gdshader, WATER), whatever its builder asked for: painted still, it was the one
## dead thing in a square. Not these: a mark in paper, a stone gutter, a log.
const NOT_WATER: Array[StringName] = [&"watermark_gold", &"water_gutter", &"ice_breakwater_log"]  # theme-lint: ok (a palette group's name)
## And the waters that go by another name.
const ALSO_WATER: Array[StringName] = [&"kitglint", &"baltic_surf", &"bath_foam", &"brine_clear", &"brine_jade", &"brine_rose", &"brine_turquoise", &"deep_river",
	&"deepsea", &"foam", &"harbour_deep", &"river_dark", &"river_deep", &"river_foam", &"river_mid", &"river_night", &"sea_deep", &"sea_foam", &"sluice_foam",
	&"storm_sea", &"stream", &"stream_glint", &"teal_caustic"]
const HANG_SWAY := 0.95       # the sway every hanging strand group uses (voxel.gdshader: sway_hang_root)
const SURFACE := {
	&"grass": Surface.GRASS, &"tuft": Surface.GRASS, &"crop": Surface.GRASS, &"fern": Surface.LEAF,
	&"dirt": Surface.SOIL, &"path": Surface.SOIL, &"sand": Surface.SOIL, &"soil": Surface.SOIL, &"litter": Surface.SOIL,
	&"mud": Surface.MUD,
	&"stone": Surface.STONE, &"strata": Surface.STONE, &"dstone": Surface.STONE, &"found": Surface.STONE,
	&"ashlar": Surface.STONE, &"mortar": Surface.STONE, &"pebble": Surface.STONE, &"cobble": Surface.STONE,
	&"wood": Surface.WOOD, &"plank": Surface.WOOD, &"oak": Surface.WOOD, &"trunk": Surface.WOOD, &"bark": Surface.WOOD,
	&"pinebark": Surface.WOOD, &"birch": Surface.WOOD, &"deadwood": Surface.WOOD, &"ligger": Surface.WOOD,
	&"thatch": Surface.CLOTH, &"straw": Surface.CLOTH, &"ridge": Surface.CLOTH, &"hay": Surface.CLOTH, &"wheat": Surface.CLOTH,
	&"canvas": Surface.CLOTH, &"rope": Surface.CLOTH, &"tunic": Surface.CLOTH, &"trous": Surface.CLOTH, &"hair": Surface.CLOTH,
	&"plast": Surface.STONE, &"paint": Surface.WOOD, &"belt": Surface.WOOD, &"boot": Surface.WOOD,
	&"leaf": Surface.LEAF, &"autumn": Surface.LEAF, &"oakleaf": Surface.LEAF, &"birchleaf": Surface.LEAF, &"pine": Surface.LEAF,
	&"bush": Surface.LEAF, &"reed": Surface.LEAF, &"flower": Surface.LEAF, &"lily": Surface.LEAF, &"moss": Surface.GRASS,
	&"capred": Surface.SKIN, &"capbrown": Surface.SKIN, &"stem": Surface.SKIN,
	&"iron": Surface.METAL, &"lead": Surface.METAL,
	&"pane": Surface.PANE, &"glass": Surface.GLASS, &"lamp": Surface.GLASS, &"eye": Surface.GLASS,
	&"skin": Surface.SKIN,
	&"dcobble": Surface.STONE, &"dmortar": Surface.STONE, &"dflag": Surface.STONE, &"drock": Surface.STONE,
	&"dtimber": Surface.WOOD, &"dplank": Surface.WOOD, &"ddirt": Surface.SOIL, &"dmoss": Surface.GRASS,
	&"dcloth": Surface.CLOTH, &"fstem": Surface.SKIN, &"fungus": Surface.SKIN, &"ember": Surface.MATTE,
	&"rust": Surface.METAL, &"rug": Surface.CLOTH, &"gold": Surface.METAL, &"brass": Surface.METAL,
	&"potion": Surface.GLASS, &"elixir": Surface.GLASS, &"book": Surface.CLOTH, &"herb": Surface.LEAF, &"clay": Surface.STONE,
	&"bone": Surface.STONE, &"wax": Surface.SKIN, &"fish": Surface.SKIN, &"fur": Surface.CLOTH, &"cateye": Surface.GLASS,
	&"hat": Surface.CLOTH, &"beard": Surface.CLOTH, &"coat": Surface.CLOTH, &"apron": Surface.WOOD, &"nose": Surface.SKIN,
	&"lens": Surface.GLASS, &"dplaster": Surface.STONE, &"ginger": Surface.CLOTH, &"linen": Surface.CLOTH,
	&"coldlamp": Surface.GLASS, &"dwater": Surface.GLASS, &"rag": Surface.CLOTH, &"chalk": Surface.STONE, &"stain": Surface.STONE, &"gore": Surface.SEEP, &"cstone": Surface.STONE, &"goblin": Surface.SKIN, &"stained": Surface.GLASS,
	&"hmoss": Surface.HANG, &"root": Surface.HANG, &"seep": Surface.SEEP, &"silt": Surface.MUD, &"ash": Surface.SOIL, &"char": Surface.WOOD, &"basalt": Surface.STONE,
	&"slag": Surface.METAL, &"ice": Surface.GLASS, &"mglass": Surface.GLASS, &"gunpowder": Surface.SOIL,
	&"copper": Surface.METAL, &"holy": Surface.STONE, &"corrupt": Surface.STONE, &"vent": Surface.STONE, &"paper": Surface.CLOTH, &"wool": Surface.CLOTH, &"mustard": Surface.CLOTH,
	&"plum": Surface.CLOTH, &"leather": Surface.WOOD, &"grey": Surface.CLOTH, &"black": Surface.CLOTH, &"blond": Surface.CLOTH,
	&"quilt": Surface.CLOTH, &"bathwater": Surface.GLASS, &"damask": Surface.CLOTH,
	&"bread": Surface.SOIL, &"cheese": Surface.SKIN, &"meat": Surface.SKIN, &"ale": Surface.GLASS,
	&"doak": Surface.WOOD, &"goak": Surface.WOOD, &"whitewash": Surface.STONE, &"ochre": Surface.STONE,
	&"rosewash": Surface.STONE, &"bluewash": Surface.STONE, &"brick": Surface.STONE, &"flint": Surface.STONE,
	&"shingle": Surface.WOOD, &"slate": Surface.STONE, &"sridge": Surface.STONE, &"tile": Surface.STONE,
	&"reedthatch": Surface.CLOTH, &"pot": Surface.STONE, &"dpaint": Surface.WOOD, &"rpaint": Surface.WOOD,
	&"soot": Surface.STONE, &"turf": Surface.GRASS, &"drystone": Surface.STONE, &"logwall": Surface.WOOD,
	&"daub": Surface.STONE, &"slab": Surface.STONE, &"freshoak": Surface.WOOD, &"freshthatch": Surface.CLOTH,
	&"rubble": Surface.STONE, &"weed": Surface.GRASS,
}


func _init(kit := &"overworld") -> void:
	_kit = kit
	if kit == &"empty":
		return
	# Shared by every kit (people, basic materials).
	_add(&"dirt", ["#6b4a2b", "#5c3f24", "#7a5533", "#4f3720"])
	_add(&"stone", ["#6c6860", "#5c5854", "#807870", "#75706a"])
	_add(&"dstone", ["#4c4844", "#54504a"])
	_add(&"wood", ["#5a3c22", "#4a3018", "#6a4628"])
	_add(&"plank", ["#7a5534", "#6c4a2c", "#86603c"])
	_add(&"tuft", ["#6a8e30", "#7a9c38", "#5a7c2a"], 1.0)
	_add(&"iron", ["#3a3a3c", "#4a4a4c"])
	_add(&"glass", ["#ffd27a"], 0.0, true)
	_add(&"lamp", ["#ffe08a"], 0.0, true)
	_add(&"moss", ["#3c5a22", "#4a6a28", "#567a2e"])
	_add(&"fern", ["#2e5a1e", "#3a6c24", "#4a7e2c"], 1.0)
	_add(&"canvas", ["#c8bc9c", "#b8ac8c", "#d6cbab"])
	_add(&"rope", ["#a08a5c", "#8c7850"])
	_add(&"paint", ["#7a2a22", "#2a4a6a"])
	_add(&"skin", ["#ecc29e", "#d6a47e", "#b88462", "#93644a"])
	_add(&"hair", ["#7a4e2a", "#5e3a1e", "#432914"])
	_add(&"tunic", ["#6a9aa0", "#46797f", "#30585e"])
	_add(&"belt", ["#5a3a1e", "#40281a"])
	_add(&"trous", ["#76603e", "#5e4a30", "#463722"])
	_add(&"boot", ["#4e3622", "#3a2818", "#2a1c10"])
	_add(&"eye", ["#24384e", "#f2ece0"])
	_add(&"dark", ["#1c140c"])
	if kit == &"people":
		# People (the inn's patrons): clothes, hair and what they hold.
		_add(&"wool", ["#5a6a8e", "#46557a", "#344262", "#26304a"])
		_add(&"mustard", ["#b08a3a", "#94722c", "#765a20", "#584216"])
		_add(&"plum", ["#7a4a6e", "#62385a", "#4a2a44", "#341c30"])
		_add(&"leather", ["#7a5236", "#62402a", "#4a301e", "#342014"])
		_add(&"grey", ["#7a7670", "#626058", "#4c4a44", "#363430"])
		_add(&"black", ["#2e2824", "#221e1a", "#171412"])
		_add(&"blond", ["#d8b870", "#b89850", "#987838"])
		_add(&"hat", ["#9a3428", "#7a2a22", "#5e1e1a", "#44160f"])
		_add(&"beard", ["#f2eee6", "#d6d0c4", "#b4ad9e", "#8e8778"])
		_add(&"coat", ["#4e7260", "#3a5a4a", "#2a4438", "#1e3229"])
		_add(&"linen", ["#e2d6ba", "#c8b996", "#a69676", "#827458"])
		_add(&"ginger", ["#d87a34", "#b45e26", "#8a4419", "#62300f"])
		_add(&"nose", ["#e29a7a", "#c47a5e", "#9e5e48"])
		_add(&"brass", ["#6a4c1e", "#9a7632", "#c49c4a"])
		_add(&"ale", ["#5a3008", "#9a5a14", "#efe2bc"])
		_add(&"dplank", ["#4a3019", "#5a3b20", "#6a4628", "#7a5230"])
		_add(&"bone", ["#9c9480", "#c4bca4", "#e2dcc6"])
	if kit == &"critters":
		# Small creatures (actors/critters). Shades run lit -> shadowed, as CharacterKit expects.
		_add(&"ratfur", ["#7c7062", "#695e51", "#554b40", "#41392f"])
		_add(&"ratbelly", ["#b0a290", "#968877", "#7c6f60"])
		_add(&"pink", ["#e2a4a2", "#c8888a", "#a46c70"])
		_add(&"tail", ["#c2a29a", "#a88882", "#8c6e6a"])
		_add(&"beady", ["#140808", "#4a1c1a"])
		_add(&"tooth", ["#e6d48e"])
		_add(&"whisker", ["#d8d0c4"])
		_add(&"shell", ["#3c6452", "#284638", "#1a2e25", "#101c17"])
		_add(&"chitin", ["#2a221c", "#1a1511"])
		_add(&"roach", ["#94532a", "#77411f", "#5b3116", "#40220e"])
		_add(&"rim", ["#c8955c", "#a87a48"])
		_add(&"spider", ["#463a30", "#352b23", "#261f19", "#181310"])
		_add(&"spidermark", ["#a08c64", "#7e6c4c"])
		_add(&"spidereye", ["#d83020", "#801a12"])
		_add(&"moth", ["#c4b494", "#ab9b7b", "#918162", "#74664c"])
		_add(&"mothbody", ["#d6c8a6", "#b8aa88"])
		_add(&"batfur", ["#5a463a", "#47372d", "#352920", "#251c16"])
		_add(&"membrane", ["#4a3434", "#3a2828", "#2c1e1e", "#201616"])
		_add(&"batbone", ["#6e5650", "#5a4440"])
		_add(&"tabby", ["#c08850", "#a4703e", "#86582e", "#684220"])
		_add(&"stripe", ["#5a3618", "#46280e"])
		_add(&"white", ["#ece4d4", "#d2c8b6", "#b4aa98"])
		_add(&"cateye", ["#e8b028", "#c08a18"])
	if kit == &"overworld" or kit == &"town" or kit == &"cottage":
		_add(&"grass", ["#5c7c2c", "#66882f", "#4f6e26", "#739436", "#587a30", "#6e8a34"])
		_add(&"path", ["#8a6a44", "#7d5f3c", "#96774f", "#8c8478"])
		_add(&"sand", ["#c2a86c", "#b39a60", "#cfb57a"])
		_add(&"strata", ["#8c7a64", "#7c6a54", "#94826a"])
		_add(&"found", ["#7c7870", "#6a665e", "#8a857c"])
		_add(&"plast", ["#d8c8a8", "#cdbb98", "#e2d4b6"])
		_add(&"thatch", ["#a08038", "#8c6c2c", "#b4924a", "#967636"])
		_add(&"oak", ["#5e4630", "#4c3826", "#3c2c1e"])           # weathered frame timber
		_add(&"ashlar", ["#9a9286", "#8a8276", "#7a7268", "#a49c8e"])
		_add(&"mortar", ["#5a554e"])
		_add(&"straw", ["#c4a256", "#b08e44", "#9c7c38", "#86682e"])  # thatch courses
		_add(&"ridge", ["#8a7034", "#76602c"])
		_add(&"ligger", ["#cdb68a"])
		_add(&"lead", ["#2e2c2a"])
		_add(&"pane", ["#ffd98c", "#d99a50"], 0.0, true)   # the room's light through glass; the same with a curtain drawn before it
		_add(&"trunk", ["#4c3220", "#5a3c26", "#43301e"])
		_add(&"leaf", ["#3f6a24", "#4a7a2a", "#355c1f", "#568a32", "#6a9c3c"], 0.5)
		_add(&"autumn", ["#b8642c", "#c87a34", "#9a4e22", "#d08a3c"], 0.5)
		_add(&"reed", ["#7a8a3a", "#8a9a44"], 1.0)
		_add(&"flower", ["#d84a4a", "#e8c040", "#9a6ad0", "#f0ece0"], 1.0)
		_add(&"lily", ["#4a7a2a", "#3f6a24"])
		_add(&"oakleaf", ["#2c4a1a", "#365a20", "#426a26", "#4e7a2c", "#5e8c34", "#72a03e"], 0.5)
		_add(&"birchleaf", ["#4a6a1e", "#5a7c24", "#6c8e2c", "#82a236", "#9ab644"], 0.5)
		_add(&"pine", ["#16281a", "#1c3220", "#223c26", "#2a482c", "#345634", "#40663c"], 0.35)
		_add(&"bush", ["#2a4418", "#34521e", "#406226", "#4e722e"], 0.4)
		_add(&"bark", ["#2e2016", "#3a2a1c", "#463222", "#523c28"])
		_add(&"pinebark", ["#3a2418", "#4a2e1e", "#5a3a26"])
		_add(&"birch", ["#2a2624", "#b8b2a6", "#d4cec2", "#e6e2d8", "#d8d2c6"])
		_add(&"deadwood", ["#4a4440", "#5c5650", "#6e6862", "#7e7872"])
		_add(&"litter", ["#3e3a1e", "#4a4422", "#56502a", "#5e4a26", "#4c5a24", "#3c4c1e"])
		_add(&"capred", ["#a8281e", "#c8382a"])
		_add(&"capbrown", ["#7a5a3a", "#8c6a46"])
		_add(&"stem", ["#e8e0cc", "#d4ccb6"])
		_add(&"pebble", ["#7a7670", "#8e8a82", "#a29c92", "#68645e", "#b4ad9f"])
		_add(&"mud", ["#4a4030", "#564a38", "#3e3628"])
		_add(&"soil", ["#4a3420", "#3e2c1a", "#56402a"])
		_add(&"wheat", ["#a88a3a", "#c4a44a", "#d8bc5c"], 1.0)
		_add(&"crop", ["#3e6e22", "#4c8028", "#5c9230"], 0.6)
		_add(&"hay", ["#9c7c34", "#b0903e", "#c4a44c", "#d4b65a"])
		_add(&"cobble", ["#6e6a62", "#7e7a70", "#8e887c", "#5e5a54"])
	if kit == &"town" or kit == &"cottage":
		# Town: the overworld kit (ids unchanged) plus building materials appended for the cottage
		# generator's cultures (BuildingPlan.CULTURES). Covering groups (shingle, slate, tile) and the
		# limewashes list shades mid, darker, lighter, darkest: the roof/plaster ops index them that way.
		_add(&"doak", ["#3e2c1e", "#30221a", "#241a12"])                 # dark (tarred) oak frames
		_add(&"goak", ["#7c6e5e", "#685c4e", "#564c40"])                 # silvered, unpainted oak
		_add(&"whitewash", ["#ece4d2", "#e2d8c4", "#f2ecdf"])
		_add(&"ochre", ["#d9b46e", "#cda660", "#e2c283"])                # ochre limewash
		_add(&"rosewash", ["#d9ac98", "#cd9c88", "#e3bcab"])
		_add(&"bluewash", ["#b9c6c6", "#aab9ba", "#c7d2d1"])
		_add(&"brick", ["#8e4a30", "#7c3f28", "#9c5638", "#6c3622"])
		_add(&"flint", ["#3a3a3c", "#4a4846", "#2c2c2e", "#5a5652"])     # knapped flint nodules
		_add(&"shingle", ["#6e5034", "#5e442c", "#7c5c3c", "#4e3824"])    # riven oak shingles
		_add(&"slate", ["#4e545c", "#434950", "#5a6068", "#383d44"])
		_add(&"sridge", ["#2c3036", "#3a3f45"])                          # slate/lead ridge roll
		_add(&"tile", ["#a4523a", "#924631", "#b0603f", "#7e3c2a"])       # clay peg tiles
		_add(&"reedthatch", ["#8c7648", "#7c6840", "#9c8452", "#6a5838"]) # water-reed thatch, weathered
		_add(&"pot", ["#a05c3a", "#83482c"])                             # chimney pots
		_add(&"dpaint", ["#3e5e5a", "#2e4a46", "#4a6c66"])               # painted door: verdigris green
		_add(&"rpaint", ["#6e2a22", "#58201a", "#7e342a"])               # painted door: ox-blood
		# Furnishing (v2 interiors, cottage_interior.gd): the few colours the town kit lacks. The kit is
		# full after these (254 ids); everything else a furnishing kit names is an alias onto existing
		# ids (CottageInterior.host_palette), so no further entries are spent.
		_add(&"rug", ["#7a2a1e", "#2e3a5a", "#a8803a"])                 # madder, woad, weld wool
		_add(&"linen", ["#e2d6ba", "#c8b996"])
		_add(&"ember", ["#ff7424", "#c2400e"], 0.0, true)               # a banked hearth fire
	if kit == &"cottage":
		# Cottage grammar (spikes/cottages / hamlet): culture/biome walls and roofs and condition states.
		_add(&"char", ["#1c1612", "#2a201a", "#120e0b"])                 # charred timber
		_add(&"ash", ["#6a6660", "#57534e", "#7c7872"])
		_add(&"soot", ["#4a443c", "#3a352f", "#5a534a"])                 # smoke-blackened plaster and stone
		_add(&"turf", ["#5a6a2c", "#4e5e26", "#66783a", "#3e4a20"])      # sod roof: mid, darker, lighter, darkest
		_add(&"drystone", ["#7a756c", "#686258", "#8c867a", "#5c574f"])
		_add(&"logwall", ["#6a4a2c", "#5a3e24", "#7a5634", "#4a321c"])   # squared logs
		_add(&"basalt", ["#2e2a28", "#38342f", "#433e39"])
		_add(&"daub", ["#a08a66", "#8e7a58", "#b09a74"])                 # unlimed wattle and daub
		_add(&"slab", ["#5e5a54", "#524e48", "#6a665e", "#46423c"])      # stone slab roof
		_add(&"freshoak", ["#9a7650", "#86643f", "#aa8660"])             # new timber (a rebuild)
		_add(&"freshthatch", ["#d8b866", "#c8a654", "#b8964a", "#a4843c"])
		_add(&"rubble", ["#7a7468", "#6a645a", "#8a8478", "#5a554c"])
	if kit == &"dungeon" or kit == &"matter":
		_add(&"dcobble", ["#3a3936", "#46443f", "#53504a", "#615d56", "#706b62"])
		_add(&"dmortar", ["#1e1c19", "#25221e"])
		_add(&"dflag", ["#403d39", "#4a4742", "#55514b", "#605b54"])
		_add(&"drock", ["#2e2c2a", "#363431", "#3f3c38", "#484440"])
		_add(&"dtimber", ["#4e2f17", "#603a1e", "#734826", "#86562e"])   # mine supports: Barony's orange-brown
		_add(&"dplank", ["#4a3019", "#5a3b20", "#6a4628", "#7a5230"])
		_add(&"ddirt", ["#2c241c", "#352b21", "#3f3327", "#4a3c2e"])
		_add(&"dmoss", ["#24391a", "#2e4820", "#3a5726", "#47672c"])
		_add(&"dcloth", ["#2e2216", "#3a2a1a"])
		_add(&"rust", ["#3a2a22", "#4a3426", "#5a3e2a"])
		_add(&"fstem", ["#9fb4ac", "#c2d2c8"])
		_add(&"fungus", ["#2ec4a8", "#52e6c6", "#8cf6e0"], 0.0, true)
		_add(&"ember", ["#c2400e", "#ff7424", "#ffb040"], 0.0, true)
		# Shop + furnishings. Character shades light -> dark; others dark -> light.
		_add(&"rug", ["#2e3a5a", "#7a2a1e", "#a0442a", "#c8843a"])
		_add(&"gold", ["#7a5414", "#b08a22", "#e0b840", "#f8e08a"])
		_add(&"brass", ["#6a4c1e", "#9a7632", "#c49c4a"])
		_add(&"potion", ["#8e2620", "#24508e", "#327a2a", "#6a3292", "#a86a18"])
		_add(&"elixir", ["#4a1e6e", "#1e5a4a", "#6a1e22"], 0.0, true)   # the odd bottle that glows
		_add(&"book", ["#5a2420", "#22402e", "#2e2e5a", "#6a4c22", "#42243e"])
		_add(&"herb", ["#3e5622", "#5a6a2c", "#7a6232"])
		_add(&"clay", ["#6a3820", "#8a4e2e", "#a8643a"])
		_add(&"bone", ["#9c9480", "#c4bca4", "#e2dcc6"])
		_add(&"wax", ["#d8caa4", "#efe4c6"])
		_add(&"fish", ["#5a6a70", "#8a9aa0"])
		_add(&"fur", ["#e8dccc", "#3e3834", "#2a2624", "#1c1816"])
		_add(&"cateye", ["#e8d040"], 0.0, true)
		_add(&"hat", ["#9a3428", "#7a2a22", "#5e1e1a", "#44160f"])
		_add(&"beard", ["#f2eee6", "#d6d0c4", "#b4ad9e", "#8e8778"])
		_add(&"coat", ["#4e7260", "#3a5a4a", "#2a4438", "#1e3229"])
		_add(&"apron", ["#7a5434", "#5e4028", "#46301e", "#32221a"])
		_add(&"nose", ["#e29a7a", "#c47a5e", "#9e5e48"])
		_add(&"lens", ["#bfe8ff"], 0.0, true)
		# Inn.
		_add(&"dplaster", ["#7a6a52", "#94826a", "#a8967a", "#bcaa8a"])
		_add(&"ginger", ["#d87a34", "#b45e26", "#8a4419", "#62300f"])
		_add(&"linen", ["#e2d6ba", "#c8b996", "#a69676", "#827458"])
		_add(&"bread", ["#6a3a14", "#985a22", "#c0823a"])
		_add(&"cheese", ["#b8862a", "#dcb04a", "#f0d070"])
		_add(&"meat", ["#4e2214", "#74341e", "#9c4c2a", "#c06a3a"])
		_add(&"ale", ["#5a3008", "#9a5a14", "#efe2bc"])
		# Bedrooms.
		_add(&"quilt", ["#8a3a2a", "#3a5a7a", "#6a7a3a", "#a8803a", "#5a3a6a"])
		_add(&"straw", ["#c0a45a", "#a08844", "#7e6a34"])
		_add(&"bathwater", ["#2e5a68", "#4a8494", "#9ccad0"])
		_add(&"damask", ["#3e161c", "#56222a", "#6c2e36", "#84402e"])
		# Gaol and undercroft.
		_add(&"coldlamp", ["#c8f0dc"], 0.0, true)
		_add(&"dwater", ["#1a2a28", "#24403a", "#3e6458"])
		_add(&"rag", ["#5a5446", "#46402f", "#33301f", "#24221a"])
		_add(&"chalk", ["#d8d4c8"])
		_add(&"stain", ["#3a1410", "#521c14"])
		# The sunken chapel.
		_add(&"cstone", ["#4a453c", "#555046", "#605a4e", "#6b6457", "#3a362f"])
		_add(&"goblin", ["#8aa850", "#76943f", "#627e33", "#4c6428"])
		_add(&"gobeye", ["#e8cc3a", "#b0941e"])
		# Life: moss and roots hanging from damp ceilings, wet streaks under cracks.
		_add(&"hmoss", ["#1f3418", "#28401e", "#182a13", "#324e24"], HANG_SWAY)
		_add(&"root", ["#6a5038", "#57412e", "#7d6246"], HANG_SWAY)
		_add(&"seep", ["#3c3a34", "#45423a", "#34322d"])
		_add(&"silt", ["#1d201c", "#242822", "#2b2e27"])
		_add(&"stained", ["#8a1e2a", "#1e3e8a", "#c89a2a", "#2a6a3a", "#5a2a7a"], 0.0, true)
	if kit == &"matter":
		# What the simulation makes (game/matter/materials.json): heat glow, char and ash, rock from
		# lava, ice, glass, powders, metals for wiring, sacred and corrupt stone.
		_add(&"hot", ["#6e1806", "#b8360c", "#f2701c", "#ffd47e"], 0.0, true)
		_add(&"ash", ["#6a6660", "#57534e", "#7c7872"])
		_add(&"char", ["#1c1612", "#2a201a", "#120e0b"])
		_add(&"basalt", ["#2a2624", "#34302c", "#221e1c"])
		_add(&"slag", ["#4a3a30", "#5a463a"])
		_add(&"ice", ["#9cc8da", "#b8dcea", "#82b2c8"])
		_add(&"mglass", ["#8fb0ac", "#a8c8c2"])
		_add(&"sand", ["#a08a5a", "#b49c68", "#8c7850"])
		_add(&"gunpowder", ["#2a2826", "#3a3632", "#221f1d"])
		_add(&"copper", ["#8a4a26", "#a85e32", "#c27840"])
		_add(&"crystal", ["#5a96f0", "#9cc6ff"], 0.0, true)
		_add(&"holy", ["#d8d0b0", "#e8e0c4", "#c4bc9c"])
		_add(&"corrupt", ["#3a1e3e", "#4a2650", "#2a1430"])
		_add(&"vent", ["#3a1a10", "#4a2214"])
		_add(&"paper", ["#d8ccaa", "#c4b694"])

func _add(name: StringName, hexes: Array, sway := 0.0, glow := false) -> void:
	if _kit == &"matter" and name in MATTER_SKIP:
		return
	if _kit == &"cottage" and name in COTTAGE_SKIP:
		return
	var ids: Array[int] = []
	for h in hexes:
		if _entries.size() >= 256:
			push_warning("VoxelPalette: 255-id cap reached while adding %s" % name)
			break
		_entries.append([Color.html(h).srgb_to_linear(), sway, glow, Surface.WATER if is_water(name) else SURFACE.get(name, Surface.MATTE)])
		ids.append(_entries.size() - 1)
	if not ids.is_empty():
		groups[name] = ids


## Adds a custom group (for M4/M5 biome and culture palettes, staying within the 255-id volume cap).
static func is_water(name: StringName) -> bool:
	return (String(name).contains("water") or name in ALSO_WATER) and not name in NOT_WATER


func register_group(name: StringName, hexes: Array, sway := 0.0, glow := false, surface := -1) -> Array[int]:
	if name == &"":
		return []
	if groups.has(name):
		var existing: Array[int] = []
		for v in (groups[name] as Array):
			existing.append(int(v))
		return existing
	var surf: int = surface if surface >= 0 else int(SURFACE.get(name, Surface.MATTE))
	if is_water(name) and not glow:
		surf = Surface.WATER
	var ids: Array[int] = []
	for h in hexes:
		if _entries.size() >= 256:
			break
		var hs := String(h).strip_edges()
		if not Color.html_is_valid(hs):
			continue
		_entries.append([Color.html(hs).srgb_to_linear(), sway, glow, surf])
		ids.append(_entries.size() - 1)
	if not ids.is_empty():
		groups[name] = ids
	return ids


## Shallow-clones the palette entries and group map so aliases can be added without mutating the source.
func clone_with_same_ids() -> VoxelPalette:
	var p := VoxelPalette.new(&"empty")
	p._kit = _kit
	p._entries = _entries.duplicate(true)
	p.groups = {}
	for k in groups:
		var arr: Array[int] = []
		for v in (groups[k] as Array):
			arr.append(int(v))
		p.groups[k] = arr
	return p


## Replaces the sRGB hex ramp of an existing group in-place (preserving palette IDs, sway, glow & surface).
func _tint_group(name: StringName, hexes: Array) -> void:
	if not groups.has(name):
		return
	var ids: Array = groups[name]
	for i in mini(ids.size(), hexes.size()):
		var id: int = int(ids[i])
		if id <= 0 or id >= _entries.size():
			continue
		var hs := String(hexes[i]).strip_edges()
		if not Color.html_is_valid(hs):
			continue
		var e: Array = _entries[id]
		_entries[id] = [Color.html(hs).srgb_to_linear(), e[1], e[2], e[3]]


## Applies deterministic canonical-biome stone/moss/timber/fungus colour shifts for M4/M5 dungeons
## matching data/biomes/*.json (temperate_meadow, mixed_forest, pine_upland, lakeland, deepwood, underdeep).
func apply_biome_tint(biome: StringName) -> void:
	if _kit != &"dungeon":
		return
	match biome:
		&"lakeland":
			# Damp blue-slate lakeside masonry, rich teal-green lakegrass moss, deep teal water & bright cyan fungus.
			_tint_group(&"dcobble", ["#344148", "#405058", "#4d6069", "#5c707a", "#6d828c"])
			_tint_group(&"cstone",  ["#435156", "#4e5e64", "#5b6d74", "#687b82", "#344044"])
			_tint_group(&"dflag",   ["#3a484e", "#46555c", "#52636b", "#60727b"])
			_tint_group(&"dmoss",   ["#1f5442", "#286852", "#327c62", "#3d8e72"])
			_tint_group(&"hmoss",   ["#1b4638", "#245846", "#14382c", "#2e6c56"])
			_tint_group(&"dtimber", ["#483624", "#58442e", "#6a5238", "#7c6044"])
		&"deepwood":
			# Ancient cathedral-oak twilight: dark mossy olive-charcoal stone, emerald deepmoss, dark oldbark timber.
			_tint_group(&"dcobble", ["#2d362d", "#374236", "#424f40", "#4f5d4c", "#5d6c58"])
			_tint_group(&"cstone",  ["#3a4438", "#445042", "#505d4d", "#5c6a58", "#2c342a"])
			_tint_group(&"dflag",   ["#323c32", "#3c483b", "#475546", "#536352"])
			_tint_group(&"dmoss",   ["#164c32", "#1e6040", "#287650", "#348c60"])
			_tint_group(&"hmoss",   ["#123c28", "#1a4e34", "#0e2e1e", "#226242"])
			_tint_group(&"dtimber", ["#2c2f24", "#383b2e", "#464938", "#555844"])
			_tint_group(&"dplank",  ["#343226", "#423f30", "#504c3a", "#5f5a44"])
			_tint_group(&"root",    ["#4d402c", "#3e3322", "#5e4e36"])
		&"temperate_meadow", &"meadow":
			# Warm sunlit limestone ashlar & golden-ochre flagstones, crisp warm meadow moss, honey-oak beams.
			_tint_group(&"dcobble", ["#595143", "#675e4e", "#766c5a", "#857a66", "#958974"])
			_tint_group(&"cstone",  ["#685f4e", "#776d5a", "#867b66", "#968a74", "#544c3e"])
			_tint_group(&"dflag",   ["#5e5648", "#6d6454", "#7c7260", "#8b806c"])
			_tint_group(&"dmoss",   ["#3a6424", "#48762c", "#568836", "#669a42"])
			_tint_group(&"dtimber", ["#684220", "#7c5028", "#905e30", "#a46e3a"])
			_tint_group(&"dplank",  ["#6e4824", "#80562c", "#926436", "#a47442"])
			_tint_group(&"dplaster",["#9e8e72", "#b4a284", "#c6b496", "#d8c6a8"])
		&"pine_upland":
			# Cool pale highland granite stonework, dark resinous pinebark timber, sparse cool lichen-moss.
			_tint_group(&"dcobble", ["#50555c", "#5e646c", "#6d747e", "#7c848e", "#8d95a0"])
			_tint_group(&"cstone",  ["#585d64", "#666c74", "#757c84", "#858c96", "#464a50"])
			_tint_group(&"dflag",   ["#525860", "#606670", "#6f7680", "#7e8690"])
			_tint_group(&"dmoss",   ["#244028", "#2d4e32", "#385e3c", "#446e48"])
			_tint_group(&"dtimber", ["#3c2316", "#4c2d1c", "#5c3824", "#6e442c"])
			_tint_group(&"dplank",  ["#462c1c", "#563724", "#66422c", "#784e34"])
			_tint_group(&"dplaster",["#8c8a80", "#a2a096", "#b6b4aa", "#c8c6bc"])
		&"underdeep", &"cave":
			# Subterranean dark charcoal-basalt cavern rock, warm mineral flowstone plaster, glowing cyan-blue cave fungus.
			_tint_group(&"dcobble", ["#25272d", "#2f3239", "#3a3e47", "#464b55", "#545a66"])
			_tint_group(&"drock",   ["#1c1e24", "#24272e", "#2d3038", "#373b44"])
			_tint_group(&"cstone",  ["#2e3138", "#383c44", "#434852", "#4f5560", "#22242a"])
			_tint_group(&"dflag",   ["#282b32", "#32363e", "#3d424c", "#484e5a"])
			_tint_group(&"dtimber", ["#3a2820", "#493328", "#583e32", "#684a3c"])
			_tint_group(&"dplank",  ["#3e2c22", "#4d382c", "#5c4436", "#6c5040"])
			_tint_group(&"dplaster",["#6a5b48", "#7e6d56", "#927f64", "#a49074"])
			_tint_group(&"fungus",  ["#24c4d8", "#54e4f2", "#9cf8ff"])
		_:
			pass  # &"mixed_forest" keeps canonical warm brown-grey fieldstone dungeon ramp


## Writes every entry into a volume's palette.
## The colour of a palette id as authored (sRGB), for swatches and UI.
func color_of(id: int) -> Color:
	return (_entries[id][0] as Color).linear_to_srgb() if id > 0 and id < _entries.size() else Color.BLACK


## The surface kind of a palette id (air and unknown ids are MATTE).
func surface_of(id: int) -> int:
	return _entries[id][3] if id > 0 and id < _entries.size() else Surface.MATTE


func apply_to(volume: VoxelVolume) -> void:
	for i in range(1, _entries.size()):
		var e: Array = _entries[i]
		volume.set_palette_entry(i, e[0], e[1], e[2])
		volume.set_palette_surface(i, e[3])


## The group a part is made of in the active theme (structures/material_roles.json: "metal" for bands, hinges and
## lantern caps), and what stands in where this palette has no such group. No planner names a metal of its own.
## It only reads: many workers build with one palette, and two of them first at once would both have filled its dictionary.
func made_of(part: StringName) -> StringName:
	return _roles[part] if _roles.has(part) else _role(part)


## Looks every part up once. Whoever hands the palette to many tasks calls this first (VoxelCraft, HamletStamper); without it
## made_of looks its part up each time.
func settle_roles() -> void:
	var made := {}
	for part: Variant in ThemeData.table(ROLES_REL).get("roles", {}):
		made[StringName(String(part))] = _role(StringName(String(part)))
	_roles = made


func _role(part: StringName) -> StringName:
	for g: Variant in ThemeData.table(ROLES_REL).get("roles", {}).get(String(part), []):
		if groups.has(StringName(String(g))):
			return StringName(String(g))
	return groups.keys()[0] if not groups.is_empty() else &""


## A group's second colour, or its only one: a biome's ground may have a single shade (asking for the second ended a wall half built).
func second(group: StringName) -> int:
	var g: Array = groups[group]
	return g[mini(1, g.size() - 1)]


## Random shade (stable per position).
func pick(group: StringName, x: int, y: int, z: int) -> int:
	var g: Array = groups[group]
	# hash3 is a float in [0, 1]: it can round up to exactly 1.0, so clamp the index (as ppick does).
	return g[mini(g.size() - 1, int(VoxelVolume.hash3(x * 7 + 3, y * 13 + 1, z * 5 + 9) * g.size()))]


## Painterly shade: follows soft patches with a little per-voxel jitter.
func ppick(group: StringName, x: int, y: int, z: int, sc := 7.0) -> int:
	var g: Array = groups[group]
	var v := VoxelVolume.value_noise(x / sc + y * 0.13, z / sc, 41) * 0.8 + VoxelVolume.hash3(x, y, z) * 0.35
	return g[mini(g.size() - 1, int(v * g.size()))]
