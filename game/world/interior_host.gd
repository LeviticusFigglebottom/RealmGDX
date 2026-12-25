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
	var p := VoxelPalette.new(kit)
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
		ale = [&"wood"], ginger = [&"autumn"], dcloth = [&"canvas"], coldlamp = [&"lamp"], dplaster = [&"plast"],
		dmortar = [&"mortar"], dcobble = [&"cobble"], linen = [&"canvas"], rug = [&"paint"], ember = [&"lamp"],
		cateye = [&"lamp"], silk = [&"rug"],
	}
	for k: String in alias:
		if not g.has(StringName(k)):
			var ids: Array = pick.call(alias[k])
			if not ids.is_empty():
				g[StringName(k)] = ids
	# Second choices for a kit that lacks the first (the overworld kit has no rug or brick: the village's
	# v2 house is built in the slice's overworld palette). The town kit never reaches these.
	var second := {hat = [&"paint", &"tunic"], damask = [&"paint"], meat = [&"paint", &"dirt"], rug = [&"paint"],
		clay = [&"dirt"], gold = [&"straw"], brass = [&"straw"]}
	for k: String in second:
		if not g.has(StringName(k)):
			var ids: Array = pick.call(second[k])
			if not ids.is_empty():
				g[StringName(k)] = ids
	return p
