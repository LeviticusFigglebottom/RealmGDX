class_name TownWallBuilder
extends RefCounted
## Worldgen lane: one 8 m run of a settlement's wall ring (docs/prod/worldgen/RECORDS.md section 2, `plan.walls`).
## The M5 / M8 wall pieces are set pieces (a palisade gate, a curtain wall with a sally port through it), so a ring
## built of them had a gate every 8 m. These runs are plain: they join end to end along a side of the ring, with the
## gates (M5 `palisade`, M8 `gatehouse`) and corner towers (M8 `wall_tower`) between them.
##
##   town_wall_palisade: pointed log stakes about 2.6 m high, ledgers and raking props on the inner (-Z) side
##                       (M5Ops.palisade_wall).
##   town_wall_stone:    a coursed stone curtain about 4.5 m high and 1 m thick, merlons on the outer (+Z) face
##                       (three M5Ops.crenel courses).
## The run lies along local X; local +Z faces out of the town. VoxelCraft.grow_structure builds it (civic_builder 10).

const ALL_TYPES: Array[StringName] = [&"town_wall_palisade", &"town_wall_stone"]
const LOT_SIZES := {
	&"town_wall_palisade": Vector3i(128, 56, 32),
	&"town_wall_stone": Vector3i(128, 96, 32),
}


static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var t := StringName(String(spec.get("type", "town_wall_palisade")))
	if not t in ALL_TYPES:
		t = &"town_wall_palisade"
	return {"type": t, "seed": int(spec.get("seed", 1)), "biome": StringName(String(ctx.get("biome", "temperate_meadow"))),
		"culture": StringName(String(ctx.get("culture", ""))), "lot_size": LOT_SIZES[t], "version": 1}


static func build(plan: Dictionary, vol: VoxelVolume, origin: Vector3i) -> Dictionary:
	if vol == null:
		return {}
	var biome: StringName = plan.get("biome", &"temperate_meadow")
	if not biome in M4BiomeData.M4_BIOMES:
		biome = &"temperate_meadow"
	var prof := M5StructureBuilder.m5_profile(biome, plan.get("culture", &""), "")
	var bound := M4BiomeData.bind_palette_to_volume(vol, prof)
	var pal: VoxelPalette = bound.palette
	var mats: Dictionary = bound.materials
	var lot: Vector3i = plan.get("lot_size", LOT_SIZES[&"town_wall_palisade"])
	var sd := int(plan.get("seed", 1))
	var mid := origin + Vector3i(lot.x / 2, 0, lot.z / 2)
	var opts := {"facing": Vector3i(0, 0, 1), "materials": mats, "seed": sd}
	if StringName(plan.get("type", "")) == &"town_wall_stone":
		# Three courses: the outer face with merlons, then two backing courses whose tops make the wall walk.
		for c: Array in [[3, 72, 10], [-2, 70, 2], [-7, 70, 2]]:
			var o := opts.duplicate()
			o["half_w"] = lot.x / 2 - 1
			o["height"] = int(c[1])
			o["merlon_h"] = int(c[2])
			M5Ops.crenel(vol, pal, mid + Vector3i(0, 0, int(c[0])), o)
	else:
		var o2 := opts.duplicate()
		o2["half_w"] = lot.x / 2 - 1
		o2["height"] = 42 + int(VoxelVolume.hash3(sd, 7, 11) * 6.0)
		o2["stake_mode"] = false
		M5Ops.palisade_wall(vol, pal, mid + Vector3i(0, 0, 4), o2)
	return {"ok": true, "lights": [], "ops_placed": []}
