extends SceneTree
## A settlement's houses from number 3 on bring no lawn of their own (style `eaves`, VoxelCraft._no_lawn): the builders' pad stayed under the
## eaves as a bright green slab, with air below its edge where the ground falls.
##   NL1 no lawn lies open under the eaves of any kind, and the house itself is the same voxel for voxel from its foot up
##   NL2 planted: grown without `eaves`, as the older countries have it, the brewery shows its slab
##   NL3 the key of a prefab tells the two apart, and an older part's key is as it was
##
## Run: godot --headless --path game --script res://world/grammar/tests/test_no_lawn.gd

const Craft := preload("res://world/grammar/voxel_craft.gd")
const Job := preload("res://world/grammar/voxel_craft_job.gd")
const KINDS := ["brewery", "smithy", "bakery", "weaver", "cooperage", "tannery", "pottery", "granary", "market_hall", "guildhall", "chapel", "apothecary", "bowyer", "almshouse"]
const GY := 14

var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if good else "FAIL", id, what])
	_bad += int(not good)


func _grow(kind: String, eaves: int) -> Dictionary:
	var ctx := {"culture": "hearthfolk", "biome": "temperate_meadow", "wealth": 1}
	ctx["pieces"] = RoomPieces.new()               # (with them the palette comes along)
	if eaves > 0:
		ctx["eaves"] = eaves
	return Craft.new().grow_structure(kind, 6, ctx)


## Columns out of doors (reached from the lot's edge over the ground, between posts) that have the pad's stuff lying open on the ground: how many.
func _open_lawn(g: Dictionary, lawn: Dictionary) -> int:
	var vol: VoxelVolume = g["vol"]
	var w := int(g["meta"]["lot"][0]) + 4
	var d := int(g["meta"]["lot"][2]) + 4
	var seen := PackedByteArray()
	seen.resize(w * d)
	var todo: Array[Vector2i] = [Vector2i.ZERO]
	var n := 0
	while not todo.is_empty():
		var p: Vector2i = todo.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= d or seen[p.y * w + p.x] != 0:
			continue
		seen[p.y * w + p.x] = 1
		if vol.get_voxel(p.x, GY, p.y) != 0:
			continue
		n += int(lawn.has(vol.get_voxel(p.x, GY - 1, p.y)))
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			todo.append(p + o)
	return n


## The grasses on the ground about the house, by the look of them: greener than they are red or blue. A paved yard or a hall's flags under its
## arches are a floor and stay.
func _greens(vol: VoxelVolume, pal: Object, w: int, d: int) -> Dictionary:
	var out := {}
	for x in w:
		for z in d:
			var id := vol.get_voxel(x, GY - 1, z)
			if id != 0 and vol.get_voxel(x, GY, z) == 0:
				var c: Color = pal.get("_entries")[id][0]
				if c.g > c.r * 1.04 and c.g > c.b * 1.04:
					out[id] = true
	return out


func _run() -> void:
	for kind: String in KINDS:
		var a := _grow(kind, 0)
		var b := _grow(kind, 1)
		var va: VoxelVolume = a["vol"]
		var vb: VoxelVolume = b["vol"]
		var lot: Array = a["meta"]["lot"]
		var ids := _greens(va, a["meta"]["palette"], int(lot[0]) + 4, int(lot[2]) + 4)
		var was := _open_lawn(a, ids)
		var now := _open_lawn(b, ids)
		var other := 0
		for x in int(lot[0]) + 4:
			for z in int(lot[2]) + 4:
				for y in range(GY, GY + int(lot[1])):
					other += int(va.get_voxel(x, y, z) != vb.get_voxel(x, y, z))
		var short := [0, 0]                    # columns that stand on the ground and do not go down to the volume's floor, with and without
		for x in int(lot[0]) + 4:
			for z in int(lot[2]) + 4:
				short[0] += int(vb.get_voxel(x, GY - 1, z) != 0 and vb.get_voxel(x, 0, z) == 0)
				short[1] += int(va.get_voxel(x, GY - 1, z) != 0 and va.get_voxel(x, 0, z) == 0)
		_ok("NL4", int(short[0]) == 0 and int(short[1]) > 0, "%s: %d columns of its foot end above the volume's floor, %d before (the planted case)" % [kind, short[0], short[1]])
		_ok("NL1", now == 0 and other == 0, "%s: %d columns of lawn under its eaves, %d before; %d voxels of the house changed" % [kind, now, was, other])
		if kind == "brewery":
			_ok("NL2", was > 50, "planted: without `eaves` the brewery lies on its slab: %d columns" % was)
	var st := {"kind": "structure", "type": "brewery", "seed": 6, "style": {"culture": "hearthfolk", "biome": "taiga", "wealth": 1}}
	var old: String = Job.style_tag(st)
	st["style"]["eaves"] = 1
	_ok("NL3", old == "|hearthfolk|taiga|1" and Job.style_tag(st) == "|hearthfolk|taiga|1|e", "keys %s and %s" % [old, Job.style_tag(st)])
	print("NO_LAWN: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(int(_bad > 0))
