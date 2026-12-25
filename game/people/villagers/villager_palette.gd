class_name VillagerPalette
extends VoxelPalette
## The people kit plus the ramps the culture dress tables ask for (data/cultures/_shared.json ->
## requested_palette) and a few the assembler needs (eye colours, steel, straw, felt, shell). Every ramp
## is ordered lit -> dark, as VillagerBodyBuilder's shading expects (the reference damask, gold and copper
## ramps run dark -> light; their hexes are reused here in lit -> dark order).
## Built on canonical VoxelPalette (game/world/voxel_palette.gd); this subclass only appends groups.

const KIT := &"villagers"

## name -> [hexes (lit -> dark), surface]
const EXTRA := {
	# skin (requested_palette; "skin" itself is the shared reference ramp)
	skin_fair = [["#f6d8c0", "#e4bc9e", "#c89a7c", "#a07a60"], VoxelPalette.Surface.SKIN],
	skin_olive = [["#dcb088", "#c4946c", "#a47652", "#7e5a3e"], VoxelPalette.Surface.SKIN],
	skin_brown = [["#b88460", "#9a6a48", "#7c5236", "#5c3c28"], VoxelPalette.Surface.SKIN],
	skin_deep = [["#8a5c40", "#6e4630", "#543424", "#3c2418"], VoxelPalette.Surface.SKIN],
	# eyes: [iris, white] like the reference "eye" group (blue-grey iris)
	eye_brown = [["#4a2e1a", "#f2ece0"], VoxelPalette.Surface.GLASS],
	eye_dark = [["#22160e", "#f2ece0"], VoxelPalette.Surface.GLASS],
	eye_green = [["#3c5a30", "#f2ece0"], VoxelPalette.Surface.GLASS],
	eye_hazel = [["#6a5226", "#f2ece0"], VoxelPalette.Surface.GLASS],
	eye_grey = [["#5a6874", "#f2ece0"], VoxelPalette.Surface.GLASS],
	# dyes (requested_palette)
	madder = [["#a8402e", "#8a3224", "#6c261c", "#4e1c14"], VoxelPalette.Surface.CLOTH],
	woad = [["#4a6a9a", "#3a5680", "#2c4466", "#1e324c"], VoxelPalette.Surface.CLOTH],
	saffron = [["#e8b440", "#cc9830", "#a87a24", "#7e5a1a"], VoxelPalette.Surface.CLOTH],
	indigo = [["#34407a", "#283262", "#1e264c", "#141a36"], VoxelPalette.Surface.CLOTH],
	moss_dye = [["#6a7a3e", "#566432", "#424e26", "#30381c"], VoxelPalette.Surface.CLOTH],
	undyed = [["#cfc2a4", "#b5a78a", "#978a70", "#766b56"], VoxelPalette.Surface.CLOTH],
	hibiscus = [["#e0606a", "#c44a56", "#a03844", "#7a2a34"], VoxelPalette.Surface.CLOTH],
	tar = [["#34302a", "#2a2622", "#221e1a", "#1a1714"], VoxelPalette.Surface.WOOD],
	tattoo = [["#2a3a4e", "#22303e"], VoxelPalette.Surface.SKIN],
	# reference ramps from other kits, lit -> dark
	apron = [["#7a5434", "#5e4028", "#46301e", "#32221a"], VoxelPalette.Surface.WOOD],
	rag = [["#5a5446", "#46402f", "#33301f", "#24221a"], VoxelPalette.Surface.CLOTH],
	damask = [["#84402e", "#6c2e36", "#56222a", "#3e161c"], VoxelPalette.Surface.CLOTH],
	gold = [["#f8e08a", "#e0b840", "#b08a22", "#7a5414"], VoxelPalette.Surface.METAL],
	copper = [["#c27840", "#a85e32", "#8a4a26"], VoxelPalette.Surface.METAL],
	rust = [["#5a3e2a", "#4a3426", "#3a2a22"], VoxelPalette.Surface.METAL],
	straw = [["#d4b464", "#c0a45a", "#a08844", "#7e6a34"], VoxelPalette.Surface.CLOTH],
	wax = [["#efe4c6", "#d8caa4"], VoxelPalette.Surface.SKIN],
	# new
	fur = [["#9a8466", "#7e6a50", "#62523e", "#46392a"], VoxelPalette.Surface.CLOTH],
	felt = [["#8a7a62", "#72644e", "#5a4e3c", "#443a2c"], VoxelPalette.Surface.CLOTH],
	feather_cape = [["#c49a3a", "#4a8a6e", "#2e5a48", "#1e3a30"], VoxelPalette.Surface.CLOTH],
	shell = [["#efe6d2", "#d8ccb2", "#b4a88e"], VoxelPalette.Surface.STONE],
	steel = [["#a8acb0", "#8a8e92", "#6c7074", "#4e5256"], VoxelPalette.Surface.METAL],
	lens = [["#bfe8ff", "#8fb8d0"], VoxelPalette.Surface.GLASS],
	cheek = [["#d88a72", "#b8705c"], VoxelPalette.Surface.SKIN],
}


## Groups that encode semantic pairs (e.g. [iris, white] or [red, blue]) rather than shaded ramps.
const NON_RAMP_GROUPS: Array[StringName] = [
	&"eye", &"eye_brown", &"eye_dark", &"eye_green", &"eye_hazel", &"eye_grey", &"paint",
]


func _init() -> void:
	var zzt := Time.get_ticks_usec()
	super(&"people")
	zzt = LoadTrace.zz(zzt, "villager_palette.gd _init:62")
	_kit = KIT
	zzt = LoadTrace.zz(zzt, "villager_palette.gd _init:63")
	for name: StringName in EXTRA:
		var e: Array = EXTRA[name]
		var ids: Array[int] = []
		for h: String in e[0]:
			_entries.append([Color.html(h).srgb_to_linear(), 0.0, false, e[1]])
			ids.append(_entries.size() - 1)
		groups[name] = ids
	# Normalize every shaded multi-shade ramp in VillagerPalette to strictly lit -> dark by sRGB
	# luminance (without spending any extra palette entry slots). Semantic pairs stay in order.
	zzt = LoadTrace.zz(zzt, "villager_palette.gd _init:72")
	for gname: StringName in groups:
		if gname in NON_RAMP_GROUPS:
			continue
		var src: Array = groups[gname]
		if src.size() <= 1:
			continue
		var pairs: Array = []
		for i in src.size():
			var pid := int(src[i])
			pairs.append([color_of(pid).get_luminance(), i, pid])
		pairs.sort_custom(func(a: Array, b: Array) -> bool:
			if not is_equal_approx(float(a[0]), float(b[0])):
				return float(a[0]) > float(b[0])
			return int(a[1]) < int(b[1]))
		var sorted_ids: Array[int] = []
		for p: Array in pairs:
			sorted_ids.append(int(p[2]))
		groups[gname] = sorted_ids


## Shared instance: palettes are immutable after construction, so one serves every figure.
static var _shared: VillagerPalette
static var _shared_lock := Mutex.new()


static func shared() -> VillagerPalette:
	var zzt := Time.get_ticks_usec()
	_shared_lock.lock()                # a crowd's workers ask for it at once
	zzt = LoadTrace.zz(zzt, "villager_palette.gd shared:99")
	if not is_instance_valid(_shared):
		_shared = VillagerPalette.new()
	zzt = LoadTrace.zz(zzt, "villager_palette.gd shared:101")
	var p := _shared
	zzt = LoadTrace.zz(zzt, "villager_palette.gd shared:102")
	_shared_lock.unlock()
	zzt = LoadTrace.zz(zzt, "villager_palette.gd shared:103")
	return p


## Count of palette entries (the volume holds at most 255).
func size() -> int:
	var zzt := Time.get_ticks_usec()
	return _entries.size()
