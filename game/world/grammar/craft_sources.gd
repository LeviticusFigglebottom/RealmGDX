extends RefCounted
## The scripts that make what the player's cache keeps (user://cache/craft_*: grown houses, finished houses and places, silhouettes).
## Their text is the cache's key (VoxelCraftJob._sources_hash): change one and everything is made anew. It used to be every script under
## res://world with its tests, so a change to a cave's bats threw away every house of the country, and the next ride was a cold one.
## test_craft_sources.gd walks the references from ROOTS and fails when a script is reached that is not named here.

const ROOTS: Array[String] = ["grammar/voxel_craft_job.gd", "pois/setpieces/poi_setpiece_grammar.gd"]

const FILES: Array[String] = [
	"bedroom_kit.gd",
	"cottage_builder.gd",
	"cottage_interior.gd",
	"dungeon_builder.gd",
	"dungeon_chapel.gd",
	"dungeon_inn.gd",
	"dungeon_kit.gd",
	"dungeon_life.gd",
	"dungeon_prison.gd",
	"dungeon_shop.gd",
	"dungeon_undercroft.gd",
	"flora.gd",
	"foliage/biome_flora_forms.gd",
	"foliage/biome_flora_set.gd",
	"foliage/voxel_flora_bank.gd",
	"grammar/builder_looks.gd",
	"grammar/cottage_condition.gd",
	"grammar/cottage_grammar.gd",
	"grammar/craft_sources.gd",
	"grammar/home_dwellers.gd",
	"grammar/voxel_craft.gd",
	"grammar/voxel_craft_job.gd",
	"grammar/voxel_mesh_kit.gd",
	"inn_rooms.gd",
	"interior_host.gd",
	"look_knobs.gd",
	"masonry.gd",
	"nature/fine_flora.gd",
	"nature/fine_mesh.gd",
	"nature/plant_meshes.gd",
	"plans/building_plan.gd",
	"plans/dungeon_plan.gd",
	"plans/npc_look.gd",
	"pois/setpieces/poi_canvas.gd",
	"pois/setpieces/poi_setpiece_grammar.gd",
	"pois/setpieces/poi_style.gd",
	"pois/setpieces/poi_symbols.gd",
	"region/region_sites.gd",
	"structures/culture_forms.gd",
	"structures/culture_props.gd",
	"structures/m12_craft_civic_builder.gd",
	"structures/m12_craft_civic_ops.gd",
	"structures/m12_grand_sacred_builder.gd",
	"structures/m12_grand_sacred_ops.gd",
	"structures/m4_biome_data.gd",
	"structures/m4_ops.gd",
	"structures/m4_structure_builder.gd",
	"structures/m5_dark_builders.gd",
	"structures/m5_ops.gd",
	"structures/m5_structure_builder.gd",
	"structures/m7_biome_data.gd",
	"structures/m7_civic_builders.gd",
	"structures/m7_ops.gd",
	"structures/m7_seat_builders.gd",
	"structures/m7_structure_builder.gd",
	"structures/m8_city_ops.gd",
	"structures/m8_city_structure_builder.gd",
	"structures/m8_town_ops.gd",
	"structures/m8_town_structure_builder.gd",
	"structures/m9_structures.gd",
	"trade_rooms.gd",
	"voxel_palette.gd",
]

## Reached from a builder and yet no part of a house: what is asked of each is told. The walk does not go on from them.
const NOT_BUILDERS := {
	"region/region_design.gd": "a type in the flora bank's signatures: the country itself, no house is made from it",
	"region/region_flora.gd": "the flora bank's choice of what grows where in the country: a house's own plants come from FineFlora",
}


static func paths(ext := ".gd") -> Array[String]:
	var out: Array[String] = []
	for f: String in FILES:
		out.append("res://world/" + f.get_basename() + ext)
	return out
