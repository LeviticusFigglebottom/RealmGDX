class_name InteriorHost
extends DungeonBuilder
## Lets the dungeon's furnishing kits (DungeonKit, BedroomKit) draw into any volume and palette, so a
## cottage is furnished from the same pieces as the Sunken Flagon's rooms (STRUCTURES.md §5: room kinds
## list their kits from the real reference functions). The kits only call put/box/line_shade/solid and
## append to anchors; this host points those at the given volume, and its palette is the volume's own
## palette plus alias groups (no new ids) for the dungeon names the town/cottage kit lacks.


func _init(target: VoxelVolume, palette: VoxelPalette) -> void:
	super(null)
	volume = target
	pal = palette


## The volume's palette (rebuilt, so its ids match the volume's) plus alias groups mapping every name
## the furnishing kits use onto ids it already has. The town/cottage kit stays <= 255 ids (zero added).
## `culture` tunes wood/textile alias groups so each culture's interior carries its own material identity.
static func aliased(kit: StringName, culture := &"hearthfolk") -> VoxelPalette:
	return aliased_from(VoxelPalette.new(kit), culture)


## Clone an already-built palette (preserving repacked ids such as HamletPalette!) and add alias groups
## plus 11-culture interior wood & textile tuning (re-aliases onto existing kit IDs only; zero new IDs).
static func aliased_from(base: VoxelPalette, culture := &"hearthfolk") -> VoxelPalette:
	var p := VoxelPalette.new(&"empty")
	p._kit = base._kit
	p._entries = base._entries.duplicate()
	p.groups = {}
	for k: StringName in base.groups:
		p.groups[k] = (base.groups[k] as Array).duplicate()
	var g := p.groups
	var pick := func(names: Array) -> Array:
		var out: Array = []
		for n: StringName in names:
			if g.has(n):
				out.append_array(g[n])
		return out
	var alias := {
		dtimber = [&"wood"], dplank = [&"plank"], quilt = [&"rug", &"tunic", &"canvas"], fur = [&"hair"],
		gold = [&"straw"], brass = [&"straw"], damask = [&"rug"], wax = [&"canvas"], clay = [&"brick", &"dirt"],
		bathwater = [&"tunic"], coat = [&"tunic", &"trous"], hat = [&"rug"], apron = [&"belt", &"trous"],
		book = [&"rug", &"tunic", &"belt"], bone = [&"canvas"], potion = [&"tunic"], elixir = [&"tunic"],
		herb = [&"leaf"], fish = [&"stone"], meat = [&"brick"], bread = [&"dirt"], cheese = [&"hay"],
		ale = [&"wood"], ginger = [&"ochre", &"brick"], dcloth = [&"canvas"], coldlamp = [&"lamp"], dplaster = [&"plast"],
		dmortar = [&"mortar"], dcobble = [&"cobble"], linen = [&"canvas"], rug = [&"paint"], ember = [&"lamp"],
		cateye = [&"lamp"], silk = [&"rug"],
	}
	for k: String in alias:
		if not g.has(StringName(k)):
			var ids: Array = pick.call(alias[k])
			if not ids.is_empty():
				g[StringName(k)] = ids
	# Second choices for a kit that lacks the first (the overworld kit has no rug or brick: the village's
	# v2 house is built in the slice's overworld palette). The town/cottage kit never reaches these.
	var second := {hat = [&"paint", &"tunic"], damask = [&"paint"], meat = [&"paint", &"dirt"], rug = [&"paint"],
		clay = [&"dirt"], gold = [&"straw"], brass = [&"straw"]}
	for k: String in second:
		if not g.has(StringName(k)):
			var ids: Array = pick.call(second[k])
			if not ids.is_empty():
				g[StringName(k)] = ids
	# Culture-specific interior wood & textile tuning (re-aliases onto existing kit IDs only; no new IDs).
	if p._kit == &"cottage" or p._kit == &"town":
		var cult_ov := {}
		match culture:
			&"hearthfolk":
				cult_ov = {dtimber = [&"wood"], dplank = [&"plank"], quilt = [&"rpaint", &"dpaint", &"ochre"], rug = [&"rug"], coat = [&"dpaint", &"trous"]}
			&"fjordfolk":
				cult_ov = {dtimber = [&"pinebark"], dplank = [&"logwall"], quilt = [&"rpaint", &"hair", &"canvas"], rug = [&"rpaint", &"trous", &"hair"], damask = [&"rpaint", &"hair"], coat = [&"rpaint", &"hair"]}
			&"clanfolk":
				cult_ov = {dtimber = [&"goak"], dplank = [&"oak"], quilt = [&"dpaint", &"tunic", &"trous"], rug = [&"dpaint", &"moss", &"trous"], damask = [&"dpaint", &"tunic"], coat = [&"moss", &"trous"]}
			&"imperial":
				cult_ov = {dtimber = [&"doak"], dplank = [&"wood"], quilt = [&"rpaint", &"ochre", &"whitewash"], rug = [&"rpaint", &"ochre", &"rpaint"], damask = [&"rpaint", &"ochre"], coat = [&"rpaint", &"whitewash"], gold = [&"ochre"]}
			&"fenfolk":
				cult_ov = {dtimber = [&"oak"], dplank = [&"plank"], quilt = [&"dpaint", &"tunic", &"canvas"], rug = [&"dpaint", &"tunic", &"reedthatch"], damask = [&"dpaint", &"tunic"], coat = [&"dpaint", &"tunic"]}
			&"hedgefolk":
				cult_ov = {dtimber = [&"goak"], dplank = [&"shingle"], quilt = [&"moss", &"rpaint", &"ochre"], rug = [&"moss", &"ochre", &"trous"], damask = [&"moss", &"rpaint"], coat = [&"moss", &"rpaint"]}
			&"forgefolk":
				cult_ov = {dtimber = [&"doak"], dplank = [&"bark"], quilt = [&"rpaint", &"brick", &"soot"], rug = [&"brick", &"soot", &"rpaint"], damask = [&"rpaint", &"brick"], coat = [&"soot", &"rpaint"], clay = [&"soot", &"brick"]}
			&"wellfolk":
				cult_ov = {dtimber = [&"wood"], dplank = [&"freshoak"], quilt = [&"tunic", &"ochre", &"whitewash"], rug = [&"tunic", &"ochre", &"bluewash"], damask = [&"tunic", &"ochre"], coat = [&"tunic", &"whitewash"]}
			&"canopy_kin":
				cult_ov = {dtimber = [&"goak"], dplank = [&"freshoak"], quilt = [&"rpaint", &"tunic", &"reedthatch"], rug = [&"reedthatch", &"rpaint", &"tunic"], damask = [&"rpaint", &"tunic"], coat = [&"rpaint", &"tunic"]}
			&"steppe_riders":
				cult_ov = {dtimber = [&"wood"], dplank = [&"oak"], quilt = [&"rpaint", &"tunic", &"ochre"], rug = [&"rpaint", &"ochre", &"tunic"], damask = [&"rpaint", &"ochre"], coat = [&"tunic", &"hair"]}
			&"goblin_warren":
				cult_ov = {dtimber = [&"goak"], dplank = [&"bark"], quilt = [&"trous", &"daub", &"rpaint"], rug = [&"daub", &"trous", &"moss"], damask = [&"trous", &"rpaint"], coat = [&"trous", &"rpaint"]}
		for k: String in cult_ov:
			var ids: Array = pick.call(cult_ov[k])
			if not ids.is_empty():
				g[StringName(k)] = ids
	return p
