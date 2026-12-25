class_name InteriorHost
extends DungeonBuilder
## Lets the dungeon's furnishing kits (DungeonKit, BedroomKit) draw into any volume and palette, so a
## cottage is furnished from the same pieces as the Sunken Flagon's rooms (STRUCTURES.md §5: room kinds
## list their kits from the real reference functions). The kits only call put/box/line_shade/solid and
## append to anchors; this host points those at the given volume, and its palette is the volume's own
## palette plus alias groups (no new ids) for the dungeon names the town kit lacks.


func _init(target: VoxelVolume, palette: VoxelPalette) -> void:
	super(null)
	volume = target
	pal = palette


## The volume's palette (rebuilt, so its ids match the volume's) plus alias groups mapping every name
## the furnishing kits use onto ids it already has. The town kit has 1 free id, so nothing is added.
static func aliased(kit: StringName) -> VoxelPalette:
	return aliased_from(VoxelPalette.new(kit))


## Clones an existing palette keeping its exact voxel IDs, and adds alias groups for any DungeonKit /
## BedroomKit names the palette lacks.
static func aliased_from(base_pal: VoxelPalette) -> VoxelPalette:
	var p := base_pal.clone_with_same_ids()
	var g := p.groups
	var pick := func(names: Array) -> Array:
		var out: Array = []
		for n: StringName in names:
			if g.has(n):
				out.append_array(g[n])
		return out
	var alias := {
		dtimber = [&"wood", &"oak"], dplank = [&"plank", &"wood"], quilt = [&"rug", &"tunic", &"canvas"], fur = [&"hair", &"bark"],
		gold = [&"straw", &"ochre"], brass = [&"straw", &"ochre"], damask = [&"rug", &"rpaint"], wax = [&"canvas", &"linen"],
		clay = [&"brick", &"dirt"], bathwater = [&"dwater", &"tunic"], coat = [&"tunic", &"trous", &"dpaint"],
		hat = [&"rug", &"rpaint"], apron = [&"belt", &"trous", &"wood"], book = [&"rug", &"tunic", &"belt", &"rpaint"],
		bone = [&"linen", &"canvas"], potion = [&"rpaint", &"dpaint", &"tunic"], elixir = [&"fungus", &"lamp"],
		herb = [&"leaf", &"moss", &"oakleaf"], fish = [&"slate", &"stone"], meat = [&"brick", &"rpaint", &"dirt"],
		bread = [&"ochre", &"dirt", &"straw"], cheese = [&"straw", &"ochre"], ale = [&"wood", &"oak"],
		ginger = [&"autumn", &"brick", &"ochre"], dcloth = [&"canvas", &"wood"], coldlamp = [&"lamp"],
		dplaster = [&"plast", &"whitewash"], dmortar = [&"mortar", &"dark"], dcobble = [&"cobble", &"stone"],
		dflag = [&"ashlar", &"stone"], drock = [&"dstone", &"stone"], ddirt = [&"dirt"], dmoss = [&"moss"],
		linen = [&"canvas", &"whitewash"], rug = [&"rpaint", &"paint", &"brick"], ember = [&"lamp"],
		cateye = [&"lamp"], silk = [&"rug", &"rosewash"], chalk = [&"whitewash", &"linen", &"canvas"],
		stained = [&"pane", &"lamp"], char = [&"dark", &"dstone"], ash = [&"stone", &"ashlar"],
		dwater = [&"bluewash", &"tunic", &"slate"], fungus = [&"lamp"], hot = [&"ember", &"lamp"],
		rag = [&"canvas", &"linen"], stain = [&"rpaint", &"dark"], gore = [&"stain", &"rpaint"],
		cstone = [&"ashlar", &"dstone"], seep = [&"ddirt", &"dark"],
		belt = [&"doak", &"oak", &"wood"], boot = [&"doak", &"oak"], tunic = [&"dpaint", &"rug"],
		trous = [&"oak", &"wood"], hair = [&"bark", &"oak"], skin = [&"plast", &"linen"],
	}
	for k: String in alias:
		if not g.has(StringName(k)):
			var ids: Array = pick.call(alias[k])
			if not ids.is_empty():
				g[StringName(k)] = ids
	var second := {hat = [&"paint", &"tunic"], damask = [&"paint", &"brick"], meat = [&"paint", &"dirt"],
		rug = [&"paint", &"brick"], clay = [&"dirt", &"wood"], gold = [&"straw", &"sand"],
		brass = [&"straw", &"sand"], potion = [&"paint", &"bluewash"]}
	for k: String in second:
		if not g.has(StringName(k)):
			var ids: Array = pick.call(second[k])
			if not ids.is_empty():
				g[StringName(k)] = ids
	return p
