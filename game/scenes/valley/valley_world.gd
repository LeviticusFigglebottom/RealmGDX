class_name ValleyWorld
extends Node3D
## Live 3D Voxel Realization Host for the Living Valley ("The Village Remembers", Step 2 Proof).
## Built 100% on canonical game/ modules:
##   1. Active Valley Hamlet VoxelVolume (768x224x768 = 48x14x48 m) with M4StructureBuilder
##      (Tavern, Market Cross & live Price Board, Tithe Granary, Watermill, Smithy, + biome signatures)
##      alongside CottageGrammar dwellings, cobbled caravan road, village green, and dungeon threshold.
##   2. Live 3D Granary Arson & Relief Voxel Rebuilds backed by native MatterSim heat/ember reaction.
##   3. VoxelNav + NpcAssembler scheduled villagers anchored on M4 structure room_slots.
##   4. Physical Caravan Wagons + escort rigs moving along the hamlet road synced from ChronicleView.
##   5. VoxelLiquid Swimming Cove + Flooded Reliquary water basins sharing unified SwimController water_query.
##   6. Procedural Small Dungeon (DungeonGrammar + Hero Room + DungeonWalkability) at an isolated sub-zone.
##   7. Surrounding 2x2 km open biome terrain via TerrainStreamer + VoxelWorld + DataRoot.biomes_dir().
##
## Strictly MULTIPLAYER_READY: zero player singletons, zero raw global RNG.

const S := 1.0 / 16.0
const CHUNK := 64
const NX := 768
const NY := 224
const NZ := 768
const GROUND_Y := 36
const KILL_BELOW := 4.0
const DUNGEON_WORLD_OFFSET := Vector3(260.0, 0.0, 0.0)
const SWIM_COVE_RECT := Rect2i(92, 608, 168, 120)
const SWIM_WATER_Y_VOX := 33.5
const SWIM_BED_Y_VOX := 6
const SWIM_HEARTH_VOX := Vector3i(286, GROUND_Y + 1, 664)
const DUNGEON_PORTAL_VOX := Vector3i(612, GROUND_Y + 1, 664)

const _CollisionStreamT := preload("res://actors/player/collision_stream.gd")
const _FallNetT := preload("res://actors/player/fall_net.gd")
const _WaterStyleT := preload("res://rendering/water_style.gd")

const SURFACE_STREAM_BIOMES := [
	"temperate_meadow",
	"mixed_forest",
	"pine_upland",
	"lakeland",
	"deepwood",
]

var session: ValleySession
var biome_id: StringName = &"temperate_meadow"
var culture_id: StringName = &"hearthfolk"
var settlement_id: int = 0
var settlement_name: String = "Draidor"
var build_visuals_enabled := true
var enable_streamer := true
var legacy_no_collision := false     # Negative control: omit collision to prove FallNet/walkability catches drops

var volume: VoxelVolume
var pal: VoxelPalette
var off := Vector3(-NX * 0.5, 0.0, -NZ * 0.5)
var ground := PackedInt32Array()
var kill_y := -4.0

var stream_col: _CollisionStreamT
var fall_net: _FallNetT
var nav: VoxelNav
var water_field: SwimController.WaterField
var dungeon_water_field: RefCounted
var matter_sim: MatterSim
var voxel_world: VoxelWorld
var terrain_streamer: TerrainStreamer
var biome_loader: _StreamBiomeLoader

var structures: Dictionary = {}      # key -> M4StructureBuilder / cottage build dict
var anchors: Dictionary = {}         # spawn_road, green_centre, market_board, tavern_door, granary_yard, smithy_yard, cove_shore, dungeon_portal, caravan_road
var players: Array[RigActor] = []    # All player slots (zero player singletons!)
var villagers: Array[Dictionary] = []
var caravan_nodes: Array[Dictionary] = []
var dungeon_built: Dictionary = {}
var dungeon_walk_report: Dictionary = {}

var granary_voxel_hash: String = ""
var hamlet_voxel_hash: String = ""
var villager_schedule_hash: String = ""
var matter_last_report: Dictionary = {}

var _mat: StandardMaterial3D
var _glow: StandardMaterial3D
var _npc_mat: ShaderMaterial
var _npc_glow: ShaderMaterial
var _water_mat: ShaderMaterial
var _dungeon_water_mat: ShaderMaterial
var _style: RigStyle

var _vis_root: Node3D
var _vis_chunks: Dictionary = {}     # Vector2i(cx, cz) -> MeshInstance3D
var _col_root: Node3D
var _light_root: Node3D
var _env_root: Node3D
var _water_root: Node3D
var _npc_root: Node3D
var _caravan_root: Node3D
var _dungeon_root: Node3D
var _sim_time := 0.0
var _solid_tab := PackedByteArray()

var respawns: int:
	get: return fall_net.respawns if fall_net != null else 0


func _ready() -> void:
	process_physics_priority = 10
	_init_materials()


func _exit_tree() -> void:
	if terrain_streamer != null:
		terrain_streamer.clear()
	if stream_col != null:
		stream_col.finish()


func _init_materials() -> void:
	if _mat != null:
		return
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.94
	_glow = StandardMaterial3D.new()
	_glow.vertex_color_use_as_albedo = true
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_npc_mat = ShaderMaterial.new()
	_npc_mat.shader = load("res://shaders/voxel.gdshader")
	_npc_mat.set_shader_parameter(&"conditions", 0.0)
	_npc_mat.set_shader_parameter(&"sky_occlusion", 0.0)
	_npc_glow = ShaderMaterial.new()
	_npc_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_water_mat = _WaterStyleT.material(&"lake")
	_dungeon_water_mat = _WaterStyleT.material(&"cave")
	_style = load("res://rig/styles/default.tres")


## Builds the complete Living Valley 3D scene for the active hamlet in `p_session`.
func build_valley(p_session: ValleySession, hamlet_idx: int = 0, opts: Dictionary = {}) -> Dictionary:
	_init_materials()
	session = p_session
	build_visuals_enabled = bool(opts.get("build_visuals", DisplayServer.get_name() != "headless"))
	enable_streamer = bool(opts.get("enable_streamer", true))
	legacy_no_collision = bool(opts.get("legacy_no_collision", false))
	var build_dungeon := bool(opts.get("build_dungeon", true))
	var build_collision := bool(opts.get("build_collision", true))
	var build_nav := bool(opts.get("build_nav", true))

	var h: Dictionary = session.valley_map.hamlets[clampi(hamlet_idx, 0, session.valley_map.hamlets.size() - 1)]
	settlement_id = int(h["settlement_id"])
	settlement_name = String(h["name"])
	biome_id = h["biome"]
	culture_id = h["culture"]

	_clear_roots()
	structures.clear()
	villagers.clear()
	caravan_nodes.clear()
	_solid_tab.clear()
	dungeon_water_field = null

	# 1. Create hamlet VoxelVolume & bind canonical biome palette + arson/char/ash/ember materials (< 255).
	var prof := M4BiomeData.profile(biome_id, culture_id, DataRoot.dir())
	volume = VoxelVolume.new()
	volume.create(Vector3i(NX, NY, NZ))
	var bound := M4BiomeData.bind_palette_to_volume(volume, prof)
	pal = bound.palette
	_register_valley_extra_materials(volume, pal)
	volume.set_meta(&"m4_palette", pal)

	# 2. Paint graded terrain base, cobbled caravan road, central green plaza, swimming cove & perimeter flora.
	_build_ground_and_roads(prof, int(session.world_seed) + hamlet_idx * 97)

	# 3. Stamp signature M4 Structures + CottageGrammar villager house for this hamlet's biome!
	_stamp_hamlet_structures(h, hamlet_idx)

	# 4. Stamp Dungeon Barrow Gatehouse on SE trail & campfire by swimming cove.
	_stamp_cove_jetty_and_hearth()
	_stamp_dungeon_portal()
	_dress_perimeter_trees_and_props(prof, int(session.world_seed) + hamlet_idx * 97)

	# 5. Recompute ground height lookup table & hashes.
	_rebuild_ground_table()
	granary_voxel_hash = _compute_granary_hash()
	hamlet_voxel_hash = _compute_hamlet_hash()
	session.voxel_hashes[settlement_id] = hamlet_voxel_hash
	session.last_voxel_state_summary = {
		"settlement_id": settlement_id,
		"biome": String(biome_id),
		"granary_hash": granary_voxel_hash,
		"hamlet_hash": hamlet_voxel_hash,
		"granary_burned": bool(session.get_structure_state(settlement_id).get("granary_burned", false)),
	}

	# 6. Build physics collision & FallNet (or omit collision for negative control!).
	if build_collision:
		_setup_collision_and_fallnet()

	# 7. Build VoxelLiquid swimming cove mesh + unified SwimController water_query.
	_setup_swimming_cove()

	# 8. Build VoxelNav, spawn scheduled villagers, and spawn physical caravan wagons on the road.
	if build_nav:
		_build_nav_and_villagers()
	else:
		_refresh_villager_schedules()
	sync_caravans_from_session()

	# 9. Build visuals, atmosphere, warm lighting, optional TerrainStreamer vista + Flooded Reliquary dungeon.
	_build_environment()
	if build_visuals_enabled:
		_build_all_visual_chunks()
		_build_lighting()
	if enable_streamer:
		_setup_terrain_streamer(int(session.world_seed))
	if build_dungeon:
		_build_embedded_dungeon()

	# Bind unified water query across BOTH Valley Swimming Cove & Flooded Reliquary dungeon basins!
	if session != null:
		session.swim.water_query = query_water_y

	# 10. Initialize native MatterSim material table for live physics-to-deed arson proof.
	_setup_matter_sim()

	return {
		"ok": true,
		"settlement_id": settlement_id,
		"settlement_name": settlement_name,
		"biome": String(biome_id),
		"structures": structures.keys(),
		"granary_hash": granary_voxel_hash,
		"hamlet_hash": hamlet_voxel_hash,
		"villagers": villagers.size(),
		"caravans": caravan_nodes.size(),
		"dungeon_ok": not dungeon_built.is_empty(),
	}


func _clear_roots() -> void:
	for n in [_vis_root, _col_root, _light_root, _env_root, _water_root, _npc_root, _caravan_root, _dungeon_root]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_vis_root = null
	_vis_chunks.clear()
	_col_root = null
	_light_root = null
	_env_root = null
	_water_root = null
	_npc_root = null
	_caravan_root = null
	_dungeon_root = null
	if terrain_streamer != null:
		terrain_streamer.clear()
		terrain_streamer = null
	# Drain any in-flight collision cooking that still references the old VoxelVolume before replacing it.
	if stream_col != null:
		stream_col.finish()
		stream_col = null
	fall_net = null
	var alive: Array[RigActor] = []
	for a in players:
		if is_instance_valid(a) and not a.is_queued_for_deletion():
			alive.append(a)
	players = alive


func _register_valley_extra_materials(vol: VoxelVolume, p: VoxelPalette) -> void:
	var start_i := p._entries.size()
	p.register_group(&"char", ["#1c1612", "#28201a", "#120e0b"], 0.0, false, VoxelPalette.Surface.WOOD)
	p.register_group(&"ash", ["#6a6660", "#55514b", "#7c7872"], 0.0, false, VoxelPalette.Surface.SOIL)
	p.register_group(&"soot", ["#3c3731", "#2c2824", "#4a443d"], 0.0, false, VoxelPalette.Surface.STONE)
	p.register_group(&"ember", ["#ff6e20", "#c8380c"], 0.0, true, VoxelPalette.Surface.MATTE)
	p.register_group(&"hot", ["#ff9a3c", "#ffd47e"], 0.0, true, VoxelPalette.Surface.MATTE)
	p.register_group(&"sand", ["#b8a272", "#a49062", "#c8b282"], 0.0, false, VoxelPalette.Surface.SOIL)
	for i in range(start_i, p._entries.size()):
		var e: Array = p._entries[i]
		vol.set_palette_entry(i, e[0], e[1], e[2])
		vol.set_palette_surface(i, e[3])


func _build_ground_and_roads(prof: Dictionary, seed_val: int) -> void:
	var mats: Dictionary = prof.materials
	var grass_g: StringName = mats.get("ground", &"grass") if pal.groups.has(mats.get("ground", &"grass")) else &"grass"
	var sub_g: StringName = mats.get("sub", &"dirt") if pal.groups.has(mats.get("sub", &"dirt")) else &"dirt"
	var path_g: StringName = mats.get("path", &"path") if pal.groups.has(mats.get("path", &"path")) else &"dirt"
	var cob_g: StringName = &"cobble" if pal.groups.has(&"cobble") else &"stone"
	var sand_g: StringName = &"sand" if pal.groups.has(&"sand") else sub_g

	var dirt_id := int(pal.groups[sub_g][0])
	var stone_id := int(pal.groups[&"stone"][0]) if pal.groups.has(&"stone") else dirt_id
	volume.fill_box(Vector3i(0, 0, 0), Vector3i(NX - 1, 5, NZ - 1), stone_id)
	volume.fill_box(Vector3i(0, 6, 0), Vector3i(NX - 1, GROUND_Y - 1, NZ - 1), dirt_id)

	# Paint top surface: grass with smooth roads, village green plaza, and stepped swimming cove basin!
	var cove := SWIM_COVE_RECT
	for z in NZ:
		for x in NX:
			# Check swimming cove depression first (stepped bank for smooth walk-in & walk-out!).
			if cove.has_point(Vector2i(x, z)):
				var dx_edge := mini(x - cove.position.x, cove.end.x - 1 - x)
				var dz_edge := mini(z - cove.position.y, cove.end.y - 1 - z)
				var d_edge := mini(dx_edge, dz_edge)
				var depth := clampi(d_edge, 0, GROUND_Y - SWIM_BED_Y_VOX)
				var bed_y := GROUND_Y - depth
				if bed_y < GROUND_Y:
					for y in range(bed_y + 1, GROUND_Y + 1):
						volume.set_voxel(x, y, z, 0)
				volume.set_voxel(x, bed_y, z, pal.pick(sand_g, x, bed_y, z))
				continue

			var on_main_road := z >= 366 and z <= 402
			var on_ns_lane := (x >= 368 and x <= 400 and z >= 282 and z <= 460) or (x >= 468 and x <= 498 and z >= 398 and z <= 676) or (x >= 264 and x <= 294 and z >= 398 and z <= 672)
			var on_green := x >= 272 and x <= 496 and z >= 292 and z <= 446
			var on_north_walk := z >= 282 and z <= 300 and x >= 140 and x <= 610
			var on_south_walk := z >= 444 and z <= 466 and x >= 140 and x <= 610
			var on_cove_path := z >= 646 and z <= 676 and x >= 260 and x <= 302
			var on_dungeon_path := z >= 648 and z <= 680 and x >= 468 and x <= 608

			var top_id: int
			if on_main_road or on_ns_lane:
				var edge := (on_main_road and (z <= 369 or z >= 399)) or (on_ns_lane and (x <= 371 or x >= 397))
				top_id = pal.pick(path_g, x, GROUND_Y, z) if edge else pal.ppick(cob_g, x, GROUND_Y, z, 5.0)
			elif on_green:
				var center_ring := Vector2(float(x - 384), float(z - 368)).length()
				if center_ring < 56.0:
					top_id = pal.ppick(cob_g, x, GROUND_Y, z, 5.0)
				elif on_north_walk or on_south_walk:
					top_id = pal.pick(path_g, x, GROUND_Y, z)
				else:
					top_id = pal.ppick(grass_g, x, GROUND_Y, z, 9.0)
			elif on_north_walk or on_south_walk or on_cove_path or on_dungeon_path:
				top_id = pal.pick(path_g, x, GROUND_Y, z)
			else:
				top_id = pal.ppick(grass_g, x, GROUND_Y, z, 11.0)
			volume.set_voxel(x, GROUND_Y, z, top_id)

			# Subtle roadside flowers & grass tufts strictly outside walkways/lots/cove.
			if not (on_main_road or on_ns_lane or on_green or on_north_walk or on_south_walk or on_cove_path or on_dungeon_path):
				var in_lot_band := (z >= 156 and z <= 294 and x >= 96 and x <= 650) or (z >= 450 and z <= 586 and x >= 80 and x <= 650)
				if not in_lot_band and pal.groups.has(&"tuft"):
					var h_v := VoxelVolume.hash3(x + seed_val, 3, z - seed_val)
					if h_v > 0.965:
						volume.set_voxel(x, GROUND_Y + 1, z, pal.pick(&"tuft", x, GROUND_Y + 1, z))
					elif h_v < 0.008 and pal.groups.has(&"flower"):
						volume.set_voxel(x, GROUND_Y + 1, z, pal.pick(&"flower", x, GROUND_Y + 1, z))

	anchors = {
		"spawn_road": Vector3i(384, GROUND_Y + 1, 384),
		"green_centre": Vector3i(384, GROUND_Y + 1, 344),
		"market_board": Vector3i(384, GROUND_Y + 1, 294),
		"tavern_door": Vector3i(178, GROUND_Y + 1, 294),
		"granary_yard": Vector3i(576, GROUND_Y + 1, 294),
		"watermill_yard": Vector3i(164, GROUND_Y + 1, 452),
		"smithy_yard": Vector3i(384, GROUND_Y + 1, 452),
		"cottage_yard": Vector3i(576, GROUND_Y + 1, 452),
		"cove_shore": Vector3i(280, GROUND_Y + 1, 656),
		"cove_water": Vector3i(176, int(SWIM_WATER_Y_VOX), 664),
		"hearth": SWIM_HEARTH_VOX,
		"dungeon_portal": Vector3i(590, GROUND_Y + 1, 664),
		"caravan_road_y": GROUND_Y + 1,
		"caravan_road_z": 384,
	}


func _stamp_hamlet_structures(hamlet_rec: Dictionary, hamlet_idx: int) -> void:
	var st_state := session.get_structure_state(settlement_id)
	var price_dict := _price_board_dict_for_structure()
	var base_seed := int(session.world_seed) * 101 + hamlet_idx * 313 + 700

	var layout: Array[Dictionary] = []
	match hamlet_idx:
		0:
			layout = [
				{key = "tavern", type = &"tavern", variant = &"standard", origin = Vector3i(112, GROUND_Y + 1, 168), facing = Vector3i(0, 0, 1)},
				{key = "market_cross", type = &"market_cross", variant = &"village_green", origin = Vector3i(328, GROUND_Y + 1, 172), facing = Vector3i(0, 0, 1)},
				{key = "granary", type = &"granary", variant = &"tithe", origin = Vector3i(520, GROUND_Y + 1, 176), facing = Vector3i(0, 0, 1)},
				{key = "watermill", type = &"watermill", variant = &"undershot", origin = Vector3i(92, GROUND_Y + 1, 464), facing = Vector3i(0, 0, -1)},
				{key = "smithy", type = &"smithy", variant = &"standard", origin = Vector3i(326, GROUND_Y + 1, 464), facing = Vector3i(0, 0, -1)},
			]
		1:
			layout = [
				{key = "tavern", type = &"tavern", variant = &"standard", origin = Vector3i(112, GROUND_Y + 1, 168), facing = Vector3i(0, 0, 1)},
				{key = "market_cross", type = &"market_cross", variant = &"village_green", origin = Vector3i(328, GROUND_Y + 1, 172), facing = Vector3i(0, 0, 1)},
				{key = "granary", type = &"granary", variant = &"standard", origin = Vector3i(520, GROUND_Y + 1, 176), facing = Vector3i(0, 0, 1)},
				{key = "sawmill", type = &"sawmill", variant = &"sawpit", origin = Vector3i(92, GROUND_Y + 1, 464), facing = Vector3i(0, 0, -1)},
				{key = "charcoal_camp", type = &"charcoal_camp", variant = &"forest", origin = Vector3i(326, GROUND_Y + 1, 464), facing = Vector3i(0, 0, -1)},
			]
		2:
			layout = [
				{key = "smithy", type = &"smithy", variant = &"standard", origin = Vector3i(112, GROUND_Y + 1, 176), facing = Vector3i(0, 0, 1)},
				{key = "market_cross", type = &"market_cross", variant = &"village_green", origin = Vector3i(328, GROUND_Y + 1, 172), facing = Vector3i(0, 0, 1)},
				{key = "granary", type = &"granary", variant = &"standard", origin = Vector3i(520, GROUND_Y + 1, 176), facing = Vector3i(0, 0, 1)},
				{key = "sawmill", type = &"sawmill", variant = &"water_sawmill", origin = Vector3i(92, GROUND_Y + 1, 464), facing = Vector3i(0, 0, -1)},
				{key = "mine_head", type = &"mine_head", variant = &"shaft_yard", origin = Vector3i(320, GROUND_Y + 1, 464), facing = Vector3i(0, 0, -1)},
			]
		_:
			layout = [
				{key = "tavern", type = &"tavern", variant = &"standard", origin = Vector3i(112, GROUND_Y + 1, 168), facing = Vector3i(0, 0, 1)},
				{key = "market_cross", type = &"market_cross", variant = &"village_green", origin = Vector3i(328, GROUND_Y + 1, 172), facing = Vector3i(0, 0, 1)},
				{key = "trading_post", type = &"trading_post", variant = &"standard", origin = Vector3i(520, GROUND_Y + 1, 176), facing = Vector3i(0, 0, 1)},
				{key = "fishery", type = &"fishery", variant = &"boathouse", origin = Vector3i(104, GROUND_Y + 1, 464), facing = Vector3i(0, 0, -1)},
				{key = "bridge", type = &"bridge", variant = &"lakeland", origin = Vector3i(332, GROUND_Y + 1, 464), facing = Vector3i(0, 0, -1)},
			]

	for i in layout.size():
		var spec: Dictionary = layout[i]
		var cond := 100
		if String(spec.key) == "granary":
			cond = int(st_state.get("granary_condition", 100))
		var ctx := {
			biome = biome_id,
			culture = culture_id,
			prices = price_dict,
			data_dir = DataRoot.dir(),
			seed = base_seed + i * 37,
			condition = cond,
		}
		var b_in := {
			id = i + 1,
			type = spec.type,
			variant = spec.variant,
			seed = base_seed + i * 37,
			facing = spec.facing,
			condition = cond,
		}
		var plan := M4StructureBuilder.plan_for(b_in, ctx)
		var built := M4StructureBuilder.build(plan, volume, spec.origin)
		built["key"] = String(spec.key)
		built["origin"] = spec.origin
		built["facing"] = spec.facing
		built["plan_id"] = i + 1
		built["plan_type"] = spec.type
		built["plan_variant"] = spec.variant
		built["plan_seed"] = base_seed + i * 37
		structures[String(spec.key)] = built
		if String(spec.key) == "granary":
			if bool(st_state.get("granary_burned", false)):
				_apply_burned_granary_ruin(built)
			elif bool(st_state.get("granary_resupplied", false)):
				_apply_resupplied_granary_dressing(built)

	# Stamp a real CottageGrammar villager dwelling in the SE lot (remapped into valley palette!).
	_stamp_cottage_lot(Vector3i(524, GROUND_Y + 1, 464), base_seed + 555, String(hamlet_rec.get("culture", "hearthfolk")))


func _stamp_cottage_lot(origin: Vector3i, c_seed: int, cult_str: String) -> void:
	var b_desc := {
		slot = 6,
		type = "cottage",
		plan_seed = c_seed,
		facing = "north",
		lot = [origin.x, origin.z, origin.x + 112, origin.z + 108],
		storeys = 1,
		wealth = 1,
		household = 3,
	}
	var ctx := {
		culture = cult_str,
		biome = String(biome_id),
		wealth = 1,
		era = "growth",
		variety = 1.0,
	}
	var plan := CottageGrammar.plan_for(b_desc, ctx)
	if plan == null or CottageGrammar.plan_refused(plan) != "":
		return
	var pf := CottageGrammar.prefab(plan, {ground_id = pal.groups[&"dirt"][0]})
	var c_pal := VoxelPalette.new(&"cottage")
	var remap := HamletPalette.build_remap(c_pal, pal)
	var pvol: VoxelVolume = pf.vol
	var pdata := pvol.get_data()
	for i in pdata.size():
		var v := pdata[i]
		if v != 0:
			pdata[i] = remap[v]
	pvol.set_data(pdata)
	pal.apply_to(pvol)
	var info := CottageGrammar.stamp(plan, pf, volume, origin, {ground_id = pal.groups[&"dirt"][0]})
	info["key"] = "cottage_se"
	info["origin"] = origin
	info["lot_origin"] = origin
	info["lot_size"] = Vector3i(112, 112, 108)
	structures["cottage_se"] = info


func _price_board_dict_for_structure() -> Dictionary:
	var out := {}
	if session == null or session.chronicle == null:
		return out
	var pb := session.price_board(settlement_id)
	for r: Dictionary in pb.get("goods", []):
		out[String(r["theme_id"])] = float(r["price"])
	return out


## Transforms the Tithe Granary lot into an unmistakable blackened, collapsed arson ruin with glowing embers & ash!
func _apply_burned_granary_ruin(built: Dictionary) -> void:
	var orig: Vector3i = built.get("lot_origin", built.get("origin", Vector3i(520, GROUND_Y + 1, 176)))
	var lsz: Vector3i = built.get("lot_size", Vector3i(112, 148, 108))
	var x0 := orig.x
	var z0 := orig.z
	var y0 := orig.y
	var x1 := mini(NX - 1, x0 + lsz.x - 1)
	var z1 := mini(NZ - 1, z0 + lsz.z - 1)
	var y1 := mini(NY - 1, y0 + lsz.y - 1)

	var char_g := &"char"
	var ash_g := &"ash"
	var soot_g := &"soot"
	var ember_g := &"ember"
	var hot_g := &"hot"

	# 1. Collapse roof & upper burnt storey, char remaining beams & walls into dramatic jagged timber ruin.
	var cx := (x0 + x1) / 2
	var cz := (z0 + z1) / 2
	for y in range(y0, y1 + 1):
		var h := y - y0
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var v := volume.get_voxel(x, y, z)
				if v == 0:
					continue
				var corner_dist := mini(mini(x - x0, x1 - x), mini(z - z0, z1 - z))
				var jagged := 26 + int(VoxelVolume.hash3(x / 6, 7, z / 6) * 26.0) + (18 if corner_dist < 18 else 0)
				if h > jagged:
					volume.set_voxel(x, y, z, 0)
					continue
				if h >= 9:
					var n := VoxelVolume.hash3(x, y, z)
					if h > jagged - 5 and n < 0.45:
						volume.set_voxel(x, y, z, 0)
					elif n < 0.62:
						volume.set_voxel(x, y, z, pal.pick(char_g, x, y, z))
					elif n < 0.88:
						volume.set_voxel(x, y, z, pal.pick(soot_g, x, y, z))
					else:
						volume.set_voxel(x, y, z, pal.pick(ash_g, x, y, z))
				elif h >= 2:
					if VoxelVolume.hash3(x, y, z) < 0.72:
						volume.set_voxel(x, y, z, pal.pick(soot_g, x, y, z))

	# 2. Scorch the granary floor, interior rubble, and front yard apron with ash, fallen charred timbers & glowing embers!
	for z in range(z0, mini(NZ - 2, z1 + 16)):
		for x in range(maxi(1, x0 - 8), mini(NX - 2, x1 + 8)):
			var d := Vector2(float(x - cx), float(z - cz)).length()
			if d < 66.0:
				var hval := VoxelVolume.hash3(x, 11, z)
				if hval < 0.55:
					volume.set_voxel(x, y0 - 1, z, pal.pick(ash_g, x, y0 - 1, z))
				elif hval < 0.90:
					volume.set_voxel(x, y0 - 1, z, pal.pick(char_g, x, y0 - 1, z))
				else:
					volume.set_voxel(x, y0 - 1, z, pal.pick(soot_g, x, y0 - 1, z))

	# 3. Heaped interior ash/char debris & glowing smouldering ember pockets inside the ruined shell!
	for z in range(z0 + 20, z1 - 20):
		for x in range(x0 + 20, x1 - 20):
			var d := Vector2(float(x - cx), float(z - cz)).length()
			if d > 30.0:
				continue
			var mound := int(maxf(0.0, (1.0 - d / 30.0) * 10.0) * (0.65 + 0.55 * VoxelVolume.hash3(x / 3, 5, z / 3)))
			for dy in range(0, mound):
				var yy := y0 + 7 + dy
				if yy >= NY - 1:
					break
				var rv := VoxelVolume.hash3(x, yy, z)
				var mat_id := pal.pick(hot_g, x, yy, z) if (dy == mound - 1 and rv > 0.90) else (pal.pick(ember_g, x, yy, z) if (dy == mound - 1 and rv > 0.72) else (pal.pick(char_g, x, yy, z) if rv < 0.45 else pal.pick(ash_g, x, yy, z)))
				volume.set_voxel(x, yy, z, mat_id)

	# Fallen charred roof beams angled cleanly onto the rubble heap (6-connected, grounded).
	for k in range(0, 34):
		var bx := cx - 18 + k
		var by := y0 + 8 + mini(10, k / 3)
		var bz := cz - 4 + (k / 5)
		for dy in 2:
			for dz in 2:
				volume.set_voxel(bx, by + dy, bz + dz, pal.pick(char_g, bx, by + dy, bz + dz))


## Adds golden grain sacks & harvest relief banners outside the granary when grain relief is delivered!
func _apply_resupplied_granary_dressing(built: Dictionary) -> void:
	var orig: Vector3i = built.get("lot_origin", built.get("origin", Vector3i(520, GROUND_Y + 1, 176)))
	var lsz: Vector3i = built.get("lot_size", Vector3i(112, 148, 108))
	var sx0 := orig.x + 18
	var sz0 := orig.z + lsz.z - 14
	var sy0 := orig.y
	var sack_g := &"straw" if pal.groups.has(&"straw") else &"canvas"
	var cloth_g := &"rpaint" if pal.groups.has(&"rpaint") else &"paint"
	for stack_dx: int in [0, 62]:
		for i in 3:
			var cx := sx0 + stack_dx + i * 5
			for dy in 6:
				for dz in 5:
					for dx in 4:
						volume.set_voxel(cx + dx, sy0 + dy, sz0 + dz, pal.pick(sack_g, cx + dx, sy0 + dy, sz0 + dz))
		var px := sx0 + stack_dx + 16
		for dy in 26:
			volume.set_voxel(px, sy0 + dy, sz0 + 2, pal.pick(&"oak" if pal.groups.has(&"oak") else &"wood", px, sy0 + dy, sz0 + 2))
		for dy in range(18, 25):
			for dx in range(1, 7):
				volume.set_voxel(px + dx, sy0 + dy, sz0 + 2, pal.pick(cloth_g, px + dx, sy0 + dy, sz0 + 2))


## Live voxel update after a deed (re-stamps affected Granary & Market Price Board + remeshes ONLY dirty chunks!).
func apply_deed_voxel_update(deed_kind: String) -> Dictionary:
	var st_state := session.get_structure_state(settlement_id)
	var dirty_rects: Array[Rect2i] = []

	if deed_kind == "burn_granary":
		matter_last_report = run_granary_arson_matter_sim()

	if structures.has("granary"):
		var prev_g: Dictionary = structures["granary"]
		var orig: Vector3i = prev_g["origin"]
		var facing: Vector3i = prev_g["facing"]
		var cond := int(st_state.get("granary_condition", 100))
		var g_seed := int(prev_g.get("plan_seed", int(session.world_seed) * 101 + 700 + 2 * 37))
		var ctx := {
			biome = biome_id,
			culture = culture_id,
			prices = _price_board_dict_for_structure(),
			data_dir = DataRoot.dir(),
			seed = g_seed,
			condition = cond,
		}
		var plan := M4StructureBuilder.plan_for({
			id = int(prev_g.get("plan_id", 3)), type = &"granary", variant = StringName(prev_g.get("plan_variant", &"tithe")),
			seed = g_seed, facing = facing, condition = cond,
		}, ctx)
		var rebuilt := M4StructureBuilder.build(plan, volume, orig)
		rebuilt["key"] = "granary"
		rebuilt["origin"] = orig
		rebuilt["facing"] = facing
		for pk: String in ["plan_id", "plan_type", "plan_variant", "plan_seed"]:
			if prev_g.has(pk):
				rebuilt[pk] = prev_g[pk]
		if bool(st_state.get("granary_burned", false)):
			_apply_burned_granary_ruin(rebuilt)
		elif bool(st_state.get("granary_resupplied", false)):
			_apply_resupplied_granary_dressing(rebuilt)
		structures["granary"] = rebuilt
		var lsz: Vector3i = rebuilt.get("lot_size", Vector3i(112, 148, 108))
		dirty_rects.append(Rect2i(orig.x - 12, orig.z - 12, lsz.x + 24, lsz.z + 32))

	if structures.has("market_cross"):
		var prev_m: Dictionary = structures["market_cross"]
		var orig_m: Vector3i = prev_m["origin"]
		var m_seed := int(prev_m.get("plan_seed", int(session.world_seed) * 101 + 700 + 37))
		var plan_m := M4StructureBuilder.plan_for({
			id = int(prev_m.get("plan_id", 2)), type = &"market_cross", variant = StringName(prev_m.get("plan_variant", &"village_green")),
			seed = m_seed, facing = Vector3i(0, 0, 1),
		}, {
			biome = biome_id, culture = culture_id,
			prices = _price_board_dict_for_structure(),
			data_dir = DataRoot.dir(),
		})
		var rebuilt_m := M4StructureBuilder.build(plan_m, volume, orig_m)
		rebuilt_m["key"] = "market_cross"
		rebuilt_m["origin"] = orig_m
		rebuilt_m["facing"] = Vector3i(0, 0, 1)
		for pk: String in ["plan_id", "plan_type", "plan_variant", "plan_seed"]:
			if prev_m.has(pk):
				rebuilt_m[pk] = prev_m[pk]
		structures["market_cross"] = rebuilt_m
		var lsz_m: Vector3i = rebuilt_m.get("lot_size", Vector3i(112, 92, 112))
		dirty_rects.append(Rect2i(orig_m.x - 4, orig_m.z - 4, lsz_m.x + 8, lsz_m.z + 8))

	if deed_kind == "kill_bandit_captain" or bool(st_state.get("bandits_cleared", false)):
		_stamp_dungeon_cleared_banner()
		dirty_rects.append(Rect2i(DUNGEON_PORTAL_VOX.x - 48, DUNGEON_PORTAL_VOX.z - 48, 96, 96))

	var touched_chunks := {}
	for r in dirty_rects:
		var cx0 := clampi(r.position.x / CHUNK, 0, NX / CHUNK - 1)
		var cz0 := clampi(r.position.y / CHUNK, 0, NZ / CHUNK - 1)
		var cx1 := clampi(r.end.x / CHUNK, 0, NX / CHUNK - 1)
		var cz1 := clampi(r.end.y / CHUNK, 0, NZ / CHUNK - 1)
		for cz in range(cz0, cz1 + 1):
			for cx in range(cx0, cx1 + 1):
				touched_chunks[Vector2i(cx, cz)] = true

	for k: Vector2i in touched_chunks:
		if build_visuals_enabled:
			_rebuild_visual_chunk(k)
		if not legacy_no_collision and stream_col != null:
			var lo := k * CHUNK
			stream_col._set_body(k, volume.build_collision(lo, lo + Vector2i(CHUNK, CHUNK), S, off))

	_rebuild_ground_table()
	granary_voxel_hash = _compute_granary_hash()
	hamlet_voxel_hash = _compute_hamlet_hash()
	session.voxel_hashes[settlement_id] = hamlet_voxel_hash
	session.last_voxel_state_summary = {
		"settlement_id": settlement_id,
		"biome": String(biome_id),
		"granary_hash": granary_voxel_hash,
		"hamlet_hash": hamlet_voxel_hash,
		"granary_burned": bool(st_state.get("granary_burned", false)),
		"granary_resupplied": bool(st_state.get("granary_resupplied", false)),
		"bandits_cleared": bool(st_state.get("bandits_cleared", false)),
	}
	_refresh_villager_schedules()
	sync_caravans_from_session()
	if build_visuals_enabled:
		_build_lighting()

	return {
		"granary_hash": granary_voxel_hash,
		"hamlet_hash": hamlet_voxel_hash,
		"villager_schedule_hash": villager_schedule_hash,
		"chunks_rebuilt": touched_chunks.size(),
		"matter_sim": matter_last_report,
	}


func _stamp_cove_jetty_and_hearth() -> void:
	var oak_g := &"oak" if pal.groups.has(&"oak") else &"wood"
	var plank_g := &"plank" if pal.groups.has(&"plank") else oak_g
	var stone_g := &"cobble" if pal.groups.has(&"cobble") else &"stone"
	for x in range(224, 266):
		for z in range(652, 676):
			volume.set_voxel(x, GROUND_Y, z, pal.pick(plank_g, x, GROUND_Y, z))
			if (x == 226 or x == 244 or x == 262) and (z == 654 or z == 673):
				for y in range(SWIM_BED_Y_VOX, GROUND_Y + 8):
					volume.set_voxel(x, y, z, pal.pick(oak_g, x, y, z))
	var hc := SWIM_HEARTH_VOX
	for dz in range(-7, 8):
		for dx in range(-7, 8):
			var r := Vector2(float(dx), float(dz)).length()
			if r >= 4.5 and r <= 6.8:
				volume.set_voxel(hc.x + dx, hc.y, hc.z + dz, pal.pick(stone_g, hc.x + dx, hc.y, hc.z + dz))
				volume.set_voxel(hc.x + dx, hc.y + 1, hc.z + dz, pal.pick(stone_g, hc.x + dx, hc.y + 1, hc.z + dz))
			elif r < 4.5:
				volume.set_voxel(hc.x + dx, hc.y, hc.z + dz, pal.pick(&"char", hc.x + dx, hc.y, hc.z + dz))
				if r < 2.8:
					volume.set_voxel(hc.x + dx, hc.y + 1, hc.z + dz, pal.pick(&"ember", hc.x + dx, hc.y + 1, hc.z + dz))
				if r < 1.5:
					volume.set_voxel(hc.x + dx, hc.y + 2, hc.z + dz, pal.pick(&"hot", hc.x + dx, hc.y + 2, hc.z + dz))


func _stamp_dungeon_portal() -> void:
	var dc := DUNGEON_PORTAL_VOX
	var st_g := &"cobble" if pal.groups.has(&"cobble") else &"stone"
	var ash_g := &"ashlar" if pal.groups.has(&"ashlar") else st_g
	var oak_g := &"oak" if pal.groups.has(&"oak") else &"wood"
	for dz in range(-18, 19):
		for dx in range(-18, 19):
			for dy in range(0, 44):
				var inside_arch := absi(dz) <= 10 and dy < 34 and (dy < 24 or Vector2(float(dz), float(dy - 24)).length() <= 10.5)
				if dx >= 0 and dx <= 16:
					if inside_arch and dx <= 10:
						volume.set_voxel(dc.x + dx, dc.y + dy, dc.z + dz, 0)
					elif inside_arch and dx > 10:
						volume.set_voxel(dc.x + dx, dc.y + dy, dc.z + dz, pal.groups[&"dark"][0])
					elif absi(dz) <= 15 and dy <= 38:
						var rim := Vector2(float(dz), float(maxi(0, dy - 22))).length()
						if rim <= 16.5:
							volume.set_voxel(dc.x + dx, dc.y + dy, dc.z + dz, pal.pick(ash_g if dx <= 2 else st_g, dc.x + dx, dc.y + dy, dc.z + dz))
	for sz: int in [-16, 16]:
		var bx := dc.x - 4
		var bz := dc.z + sz
		for dy in 12:
			for ddx in range(-2, 3):
				for ddz in range(-2, 3):
					if dy < 10 and absi(ddx) <= 1 and absi(ddz) <= 1:
						volume.set_voxel(bx + ddx, dc.y + dy, bz + ddz, pal.pick(st_g, bx + ddx, dc.y + dy, bz + ddz))
					elif dy >= 10:
						var edge := absi(ddx) == 2 or absi(ddz) == 2
						volume.set_voxel(bx + ddx, dc.y + dy, bz + ddz, pal.groups[&"iron"][0] if edge else pal.pick(&"ember", bx + ddx, dc.y + dy, bz + ddz))
	var px := dc.x - 22
	var pz := dc.z - 16
	for dy in 28:
		volume.set_voxel(px, dc.y + dy, pz, pal.pick(oak_g, px, dc.y + dy, pz))
		volume.set_voxel(px + 1, dc.y + dy, pz, pal.pick(oak_g, px + 1, dc.y + dy, pz))
	for dx in range(-2, 10):
		for dy in range(21, 25):
			volume.set_voxel(px + dx, dc.y + dy, pz - 1, pal.pick(&"plank" if pal.groups.has(&"plank") else oak_g, px + dx, dc.y + dy, pz))


func _stamp_dungeon_cleared_banner() -> void:
	var dc := DUNGEON_PORTAL_VOX
	var px := dc.x - 20
	var pz := dc.z + 18
	var oak_g := &"oak" if pal.groups.has(&"oak") else &"wood"
	var cloth_g := &"tunic" if pal.groups.has(&"tunic") else &"paint"
	for dy in 34:
		volume.set_voxel(px, dc.y + dy, pz, pal.pick(oak_g, px, dc.y + dy, pz))
	for dy in range(22, 33):
		for dz in range(1, 9):
			volume.set_voxel(px, dc.y + dy, pz + dz, pal.pick(cloth_g, px, dc.y + dy, pz + dz))


func _dress_perimeter_trees_and_props(prof: Dictionary, seed_val: int) -> void:
	var mats: Dictionary = prof.materials
	var bark_g: StringName = mats.get("bark", &"bark") if pal.groups.has(mats.get("bark", &"bark")) else &"wood"
	var leaf_g: StringName = mats.get("leaf", &"leaf") if pal.groups.has(mats.get("leaf", &"leaf")) else &"moss"
	var spots: Array[Vector2i] = [
		Vector2i(52, 84), Vector2i(148, 72), Vector2i(286, 68), Vector2i(474, 72), Vector2i(682, 92),
		Vector2i(710, 224), Vector2i(44, 240), Vector2i(48, 520), Vector2i(708, 496),
		Vector2i(324, 688), Vector2i(448, 696), Vector2i(712, 688), Vector2i(62, 724),
	]
	for idx in spots.size():
		var p := spots[idx]
		var h := 44 + int(VoxelVolume.hash3(p.x, seed_val, p.y) * 28.0)
		var rad := 16 + int(VoxelVolume.hash3(p.y, seed_val + idx, p.x) * 10.0)
		for y in range(GROUND_Y + 1, GROUND_Y + h):
			for dx in range(-2, 3):
				for dz in range(-2, 3):
					if dx * dx + dz * dz <= 5:
						var vx := clampi(p.x + dx, 1, NX - 2)
						var vz := clampi(p.y + dz, 1, NZ - 2)
						volume.set_voxel(vx, y, vz, pal.pick(bark_g, vx, y, vz))
		var cy := GROUND_Y + h - 4
		for dy in range(-rad + 4, rad):
			for dz in range(-rad, rad + 1):
				for dx in range(-rad, rad + 1):
					var d := Vector3(float(dx), float(dy) * 1.25, float(dz)).length()
					if d <= float(rad) * (0.82 + 0.25 * VoxelVolume.hash3((p.x + dx) / 3, (cy + dy) / 3, (p.y + dz) / 3)):
						var vx := clampi(p.x + dx, 1, NX - 2)
						var vy := clampi(cy + dy, 1, NY - 2)
						var vz := clampi(p.y + dz, 1, NZ - 2)
						if volume.get_voxel(vx, vy, vz) == 0:
							volume.set_voxel(vx, vy, vz, pal.pick(leaf_g, vx, vy, vz))


func _rebuild_ground_table() -> void:
	ground.resize(NX * NZ)
	for z in NZ:
		var row := z * NX
		for x in NX:
			var top := GROUND_Y
			if SWIM_COVE_RECT.has_point(Vector2i(x, z)):
				top = SWIM_BED_Y_VOX
				for y in range(GROUND_Y, SWIM_BED_Y_VOX - 1, -1):
					if solid_v(x, y, z):
						top = y
						break
			ground[row + x] = top
	kill_y = (float(SWIM_BED_Y_VOX) + off.y) * S - KILL_BELOW


func _compute_granary_hash() -> String:
	if not structures.has("granary"):
		return "no_granary"
	var g: Dictionary = structures["granary"]
	var orig: Vector3i = g.get("lot_origin", g.get("origin", Vector3i(520, GROUND_Y + 1, 176)))
	var lsz: Vector3i = g.get("lot_size", Vector3i(112, 148, 108))
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	var row_buf := PackedByteArray()
	row_buf.resize(lsz.x)
	for y in range(orig.y - 2, mini(NY, orig.y + lsz.y)):
		for z in range(orig.z, mini(NZ, orig.z + lsz.z)):
			for dx in lsz.x:
				var vx := orig.x + dx
				row_buf[dx] = volume.get_voxel(vx, y, z) if vx < NX else 0
			hc.update(row_buf)
	return hc.finish().hex_encode()


func _compute_hamlet_hash() -> String:
	var parts: PackedStringArray = [granary_voxel_hash]
	for k in ["tavern", "market_cross", "watermill", "smithy", "cottage_se"]:
		if structures.has(k):
			parts.append(k + ":" + str((structures[k] as Dictionary).get("hash", "")))
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	var dc := DUNGEON_PORTAL_VOX
	var buf := PackedByteArray()
	buf.resize(64)
	for dy in range(0, 36):
		for dx in 64:
			buf[dx] = volume.get_voxel(clampi(dc.x - 32 + dx, 0, NX - 1), clampi(dc.y + dy, 0, NY - 1), clampi(dc.z + 18, 0, NZ - 1))
		hc.update(buf)
	parts.append("portal:" + hc.finish().hex_encode().substr(0, 16))
	return "|".join(parts).sha256_text()


# ================================================================== Collision, FallNet & Coordinates

func _setup_collision_and_fallnet() -> void:
	_col_root = Node3D.new()
	_col_root.name = "ValleyCollision"
	add_child(_col_root)
	stream_col = _CollisionStreamT.new().setup(volume, CHUNK, S, off, _col_root)
	fall_net = _FallNetT.new("ValleyWorld")
	fall_net.kill_y = kill_y
	fall_net.bounds = AABB(off * S, Vector3(NX, 0.0, NZ) * S)
	fall_net.probe = out_of_world
	fall_net.spot_ok = spot_ok
	for a in players:
		if is_instance_valid(a):
			fall_net.track(a, a.global_position)

	if legacy_no_collision:
		stream_col.disabled_fence = true
		return

	var keys: Array[Vector2i] = []
	for cz in stream_col.grid.y:
		for cx in stream_col.grid.x:
			keys.append(Vector2i(cx, cz))
	var faces_out: Array = []
	faces_out.resize(keys.size())
	var vol := volume
	var off_v := off
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var k := keys[i]
		var lo := k * CHUNK
		faces_out[i] = vol.build_collision(lo, lo + Vector2i(CHUNK, CHUNK), S, off_v),
		keys.size(), -1, true, "valley collision")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	for i in keys.size():
		stream_col._set_body(keys[i], faces_out[i])
	_build_edge_walls()


func _build_edge_walls() -> void:
	var body := StaticBody3D.new()
	body.name = "ValleyEdgeWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	var x0 := off.x * S
	var x1 := (float(NX) + off.x) * S
	var z0 := off.z * S
	var z1 := (float(NZ) + off.z) * S
	var hy := float(NY) * S + 32.0
	var cy := hy * 0.5 - 12.0
	var wt := 1.0
	for bx: Array in [
		[Vector3(x0 - wt * 0.5, cy, (z0 + z1) * 0.5), Vector3(wt, hy, z1 - z0 + 2.0 * wt)],
		[Vector3(x1 + wt * 0.5, cy, (z0 + z1) * 0.5), Vector3(wt, hy, z1 - z0 + 2.0 * wt)],
		[Vector3((x0 + x1) * 0.5, cy, z0 - wt * 0.5), Vector3(x1 - x0 + 2.0 * wt, hy, wt)],
		[Vector3((x0 + x1) * 0.5, cy, z1 + wt * 0.5), Vector3(x1 - x0 + 2.0 * wt, hy, wt)],
	]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bx[1]
		cs.shape = sh
		cs.position = bx[0]
		body.add_child(cs)
	_col_root.add_child(body)


func add_player_body(a: RigActor) -> void:
	if not players.has(a):
		players.append(a)
	if session != null:
		a.swim_controller = session.swim
	if fall_net != null:
		fall_net.track(a, a.global_position)


func remove_player_body(a: RigActor) -> void:
	players.erase(a)


func teleport_player(a: RigActor, world_p: Vector3) -> void:
	a.global_position = world_p
	a.velocity = Vector3.ZERO
	if fall_net != null:
		fall_net.teleported(a, world_p)


func world_pos(v: Vector3) -> Vector3:
	return (v + off) * S


func vox(w: Vector3) -> Vector3:
	return w / S - off


func cove_water_world() -> Vector3:
	var cw: Vector3i = anchors.get("cove_water", Vector3i(176, int(SWIM_WATER_Y_VOX), 664))
	return world_pos(Vector3(float(cw.x), SWIM_WATER_Y_VOX, float(cw.z)))


func solid_v(x: int, y: int, z: int) -> bool:
	if x < 0 or y < 0 or z < 0 or x >= NX or y >= NY or z >= NZ:
		return false
	var id := volume.get_voxel(x, y, z)
	if id == 0:
		return false
	if _solid_tab.is_empty():
		_solid_tab.resize(256)
		_solid_tab.fill(1)
		var e: Array = pal.get("_entries")
		for i in range(1, mini(256, e.size())):
			_solid_tab[i] = 1 if float(e[i][1]) <= 0.0 else 0
	return _solid_tab[id] == 1


func out_of_world(w: Vector3) -> String:
	if w.x >= DUNGEON_WORLD_OFFSET.x - 20.0:
		if w.y < -4.0:
			return "fell below dungeon floor"
		return ""
	var v := vox(w)
	var x := floori(v.x)
	var z := floori(v.z)
	if x < 0 or z < 0 or x >= NX or z >= NZ:
		return "left valley hamlet"
	var g := (float(ground[z * NX + x] + 1) + off.y) * S
	if w.y < g - 1.2:
		return "%.2f m under ground" % (g - w.y)
	return ""


func spot_ok(w: Vector3) -> bool:
	return out_of_world(w) == ""


func _physics_process(_dt: float) -> void:
	if legacy_no_collision or fall_net == null:
		return
	for a in players:
		if is_instance_valid(a):
			if a.global_position.x < DUNGEON_WORLD_OFFSET.x - 20.0:
				fall_net.check(a)


# ================================================================== Swimming Cove & Unified Water Query

## Unified water surface query across BOTH Valley Swimming Cove AND Flooded Reliquary dungeon basins.
func query_water_y(w_pos: Vector3) -> float:
	if not w_pos.is_finite():
		return -INF
	if w_pos.x >= DUNGEON_WORLD_OFFSET.x - 20.0:
		if dungeon_water_field != null:
			return float(dungeon_water_field.call(&"query_world_y", w_pos - DUNGEON_WORLD_OFFSET))
		return -INF
	if water_field != null:
		return water_field.query_world_y(w_pos)
	return -INF


func _setup_swimming_cove() -> void:
	var r := SWIM_COVE_RECT
	var gw := r.size.x
	var gd := r.size.y
	var field_origin_vox := Vector3(float(r.position.x), 0.0, float(r.position.y)) + off
	water_field = SwimController.WaterField.new(Vector2i(gw, gd), S, field_origin_vox)
	for iz in gd:
		for ix in gw:
			var d_edge := mini(mini(ix, gw - 1 - ix), mini(iz, gd - 1 - iz))
			var bed_v := GROUND_Y - clampi(d_edge, 0, GROUND_Y - SWIM_BED_Y_VOX)
			if float(bed_v) < SWIM_WATER_Y_VOX - 0.1:
				water_field.levels[iz * gw + ix] = SWIM_WATER_Y_VOX

	_water_root = Node3D.new()
	_water_root.name = "SwimmingCoveLiquid"
	add_child(_water_root)
	var mesh := water_field.build_liquid_mesh(8)
	if mesh != null and mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.name = "CoveWaterMesh"
		mi.mesh = mesh
		for si in mesh.get_surface_count():
			mi.set_surface_override_material(si, _water_mat)
		_water_root.add_child(mi)


# ================================================================== VoxelNav, Villagers & Physical Caravans

func _build_nav_and_villagers() -> void:
	nav = VoxelNav.new()
	nav.setup(Vector3i.ZERO, Vector3i(NX, NY, NZ), {})
	nav.load_volume(volume, Vector3i.ZERO, Vector3i(NX, NY, NZ), Vector3i.ZERO)
	nav.build(4)

	_npc_root = Node3D.new()
	_npc_root.name = "ValleyVillagers"
	add_child(_npc_root)

	var roles: Array[StringName] = [&"merchant", &"baker", &"artisan", &"farmer", &"guard", &"healer", &"woodcutter", &"bard"]
	var stops := [
		anchors.market_board,
		anchors.tavern_door,
		anchors.granary_yard,
		anchors.smithy_yard,
		anchors.watermill_yard,
		anchors.cottage_yard,
		anchors.green_centre,
		anchors.cove_shore,
	]

	for i in roles.size():
		var p_seed := int(session.world_seed) * 7919 + settlement_id * 17 + i * 131
		var look: NpcLook = NpcAssembler.look_for({
			person_seed = p_seed,
			lineage_seed = p_seed / 3,
			culture = culture_id,
			role = roles[i],
			wealth = &"common",
			sex = &"m" if (i % 2 == 0) else &"f",
			age_band = &"adult",
		}, {culture = culture_id, wealth = &"common", variety = 1.0, gore = "low"})
		var start_v: Vector3i = stops[i % stops.size()]
		var goal_v: Vector3i = stops[(i + 2) % stops.size()]
		var sn0 := nav.nearest_stand(Vector3(float(start_v.x) + 0.5, float(start_v.y), float(start_v.z) + 0.5), 14)
		var sn1 := nav.nearest_stand(Vector3(float(goal_v.x) + 0.5, float(goal_v.y), float(goal_v.z) + 0.5), 14)
		var p0 := Vector3(float(sn0.x) + 0.5, float(sn0.y), float(sn0.z) + 0.5) if sn0 != HamletNav.INVALID_STAND else Vector3(start_v)
		var p1 := Vector3(float(sn1.x) + 0.5, float(sn1.y), float(sn1.z) + 0.5) if sn1 != HamletNav.INVALID_STAND else Vector3(goal_v)
		var path_res: Dictionary = nav.find_path(p0, p1, {open_doors = true, climb = true, smooth = true})
		var pts: PackedVector3Array = path_res.points if bool(path_res.get("ok", false)) else PackedVector3Array([p0, p1])

		var parts: Dictionary = NpcAssembler.build_rig_desc(look)
		var rig := VoxelRig.new()
		rig.build(parts, _npc_mat, _npc_glow)
		rig.position = world_pos(pts[0])
		_npc_root.add_child(rig)
		var anim := RigAnimator.new(_style)
		villagers.append({
			"id": i,
			"role": String(roles[i]),
			"rig": rig,
			"anim": anim,
			"pts": pts,
			"phase": float(i) * 0.13,
			"goal_label": "routine",
		})
	_refresh_villager_schedules()


func _refresh_villager_schedules() -> void:
	var burned := bool(session.get_structure_state(settlement_id).get("granary_burned", false))
	var resupplied := bool(session.get_structure_state(settlement_id).get("granary_resupplied", false))
	var parts: PackedStringArray = []
	var target_v: Vector3i = anchors.granary_yard if (burned or resupplied) else anchors.market_board
	var goal_tag := "inspect_arson" if burned else ("unload_grain" if resupplied else "market_routine")
	parts.append("mode:%s:%d,%d" % [goal_tag, target_v.x, target_v.z])
	for i in villagers.size():
		var v: Dictionary = villagers[i]
		v["goal_label"] = goal_tag if i < 4 else "patrol"
		if i < 4 and nav != null:
			var cur_w: Vector3 = (v["rig"] as Node3D).position
			var cur_v := vox(cur_w)
			var sn0 := nav.nearest_stand(cur_v, 14)
			var sn1 := nav.nearest_stand(Vector3(float(target_v.x - 16 + i * 10), float(target_v.y), float(target_v.z + 10)), 16)
			if sn0 != HamletNav.INVALID_STAND and sn1 != HamletNav.INVALID_STAND:
				var pr: Dictionary = nav.find_path(Vector3(sn0), Vector3(sn1), {open_doors = true, climb = true, smooth = true})
				if bool(pr.get("ok", false)) and (pr.points as PackedVector3Array).size() >= 2:
					v["pts"] = pr.points
		parts.append("%d:%s:%s:%d" % [int(v["id"]), String(v["role"]), String(v["goal_label"]), (v["pts"] as PackedVector3Array).size()])
	villager_schedule_hash = "|".join(parts).sha256_text()


## Syncs physical caravan wagons along the main E-W road directly from `session.valley_map.active_road_caravans()`.
func sync_caravans_from_session() -> void:
	if _caravan_root != null and is_instance_valid(_caravan_root):
		_caravan_root.queue_free()
	_caravan_root = Node3D.new()
	_caravan_root.name = "PhysicalCaravans"
	add_child(_caravan_root)
	caravan_nodes.clear()
	if session == null:
		return

	var road_caravans := session.valley_map.active_road_caravans(3)
	for ci in road_caravans.size():
		var c: Dictionary = road_caravans[ci]
		var wagon := _build_caravan_wagon_node(c, ci)
		var prog := clampf(float(c.get("progress", 0.35)), 0.12, 0.88)
		var vx := lerpf(130.0, 620.0, fposmod(prog + float(ci) * 0.24, 0.78) + 0.11)
		var vz := float(anchors.caravan_road_z) + (0.0 if ci % 2 == 0 else -12.0)
		wagon.position = world_pos(Vector3(vx, float(GROUND_Y + 1), vz))
		_caravan_root.add_child(wagon)
		caravan_nodes.append({
			"caravan_id": int(c["id"]),
			"origin_name": String(c["origin_name"]),
			"dest_name": String(c["dest_name"]),
			"cargo_total": float(c["cargo_total"]),
			"guard_strength": float(c["guard_strength"]),
			"status": String(c["status"]),
			"node": wagon,
			"base_vx": vx,
			"vz": vz,
		})


func _build_caravan_wagon_node(c: Dictionary, idx: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Caravan_%d" % int(c["id"])
	var wvol := VoxelVolume.new()
	wvol.create(Vector3i(48, 36, 28))
	pal.apply_to(wvol)
	var wood_id := int(pal.groups[&"oak"][0]) if pal.groups.has(&"oak") else int(pal.groups[&"wood"][0])
	var plank_id := int(pal.groups[&"plank"][0]) if pal.groups.has(&"plank") else wood_id
	var iron_id := int(pal.groups[&"iron"][0])
	var canvas_id := int(pal.groups[&"canvas"][0])
	var grain_id := int(pal.groups[&"straw"][0]) if pal.groups.has(&"straw") else canvas_id
	for wx: int in [10, 36]:
		for wz: int in [3, 24]:
			for dy in range(0, 10):
				for dx in range(-4, 5):
					var r := Vector2(float(dx), float(dy - 4)).length()
					if r >= 2.6 and r <= 4.5:
						wvol.set_voxel(wx + dx, dy, wz, iron_id if r > 3.9 else wood_id)
					elif r < 1.5:
						wvol.set_voxel(wx + dx, dy, wz, iron_id)
	for x in range(6, 42):
		for z in range(5, 23):
			wvol.set_voxel(x, 6, z, plank_id)
			wvol.set_voxel(x, 7, z, plank_id)
			if x == 6 or x == 41 or z == 5 or z == 22:
				for y in range(8, 15):
					wvol.set_voxel(x, y, z, wood_id)
	for x in range(10, 36):
		for z in range(8, 20):
			for y in range(8, 13):
				wvol.set_voxel(x, y, z, grain_id if ((x + z) % 3 != 0) else plank_id)
	for x in range(8, 40):
		for ang_i in range(0, 19):
			var ang := float(ang_i) * PI / 18.0
			var cz := 14 + roundi(cos(ang) * 9.0)
			var cy := 15 + roundi(sin(ang) * 11.0)
			wvol.set_voxel(x, cy, clampi(cz, 5, 22), wood_id if (x == 8 or x == 24 or x == 39) else canvas_id)
	var wm := wvol.build_mesh(Vector2i(0, 0), Vector2i(48, 28), S, Vector3(-24.0, 0.0, -14.0))
	if wm != null and wm.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = wm
		for si in wm.get_surface_count():
			mi.set_surface_override_material(si, _glow if wm.surface_get_name(si) == "glow" else _mat)
		root.add_child(mi)
	var m_look: NpcLook = NpcAssembler.look_for({
		person_seed = int(c["id"]) + idx * 19, culture = culture_id,
		role = &"merchant", wealth = &"wealthy", sex = &"m", age_band = &"adult",
	}, {culture = culture_id, wealth = &"wealthy", variety = 1.0, gore = "low"})
	var m_rig := VoxelRig.new()
	m_rig.build(NpcAssembler.build_rig_desc(m_look), _npc_mat, _npc_glow)
	m_rig.position = Vector3(2.2, 0.0, 0.9)
	m_rig.rotation.y = PI * 0.5
	root.add_child(m_rig)
	return root


func _process(dt: float) -> void:
	_sim_time += dt
	for v: Dictionary in villagers:
		var rig: Node3D = v["rig"]
		var anim: RigAnimator = v["anim"]
		var pts: PackedVector3Array = v["pts"]
		if not is_instance_valid(rig) or pts.size() < 2:
			continue
		var t := pingpong(_sim_time * 0.055 + float(v["phase"]), 1.0)
		var seg_f := t * float(pts.size() - 1)
		var idx := mini(pts.size() - 2, int(floor(seg_f)))
		var frac := seg_f - float(idx)
		var p_vox := pts[idx].lerp(pts[idx + 1], frac)
		var next_w := world_pos(p_vox)
		var delta := next_w - rig.position
		rig.position = next_w
		var flat := Vector2(delta.x, delta.z)
		if flat.length() > 0.0005:
			rig.rotation.y = atan2(flat.x, flat.y)
		if anim != null and rig is VoxelRig:
			anim.speed = clampf(flat.length() / maxf(dt, 0.001), 0.0, 1.4)
			anim.on_floor = true
			(rig as VoxelRig).set_pose(anim.evaluate(dt))

	for cn: Dictionary in caravan_nodes:
		var node: Node3D = cn["node"]
		if not is_instance_valid(node):
			continue
		var vx := 140.0 + fposmod(float(cn["base_vx"]) - 140.0 + _sim_time * 7.5, 480.0)
		node.position = world_pos(Vector3(vx, float(GROUND_Y + 1), float(cn["vz"])))


# ================================================================== Native MatterSim Arson Proof (Pillar P1)

func _setup_matter_sim() -> void:
	if not ClassDB.class_exists(&"MatterSim"):
		return
	matter_sim = MatterSim.new()
	matter_sim.create(Vector3i(24, 24, 24), S)
	matter_sim.define_material({name = "timber", phase = 0, flammable = 1, ignite = 180.0, burn_temp = 520.0, fuel = 40.0, thermal = 0.25, residue = "char"})
	matter_sim.define_material({name = "thatch", phase = 0, flammable = 1, ignite = 120.0, burn_temp = 580.0, fuel = 25.0, thermal = 0.35, residue = "ash"})
	matter_sim.define_material({name = "char", phase = 0, flammable = 0, thermal = 0.2})
	matter_sim.define_material({name = "ash", phase = 0, flammable = 0, thermal = 0.1})
	matter_sim.link_materials()


func run_granary_arson_matter_sim() -> Dictionary:
	if matter_sim == null:
		_setup_matter_sim()
	if matter_sim == null:
		return {"ok": false, "error": "MatterSim unavailable"}
	var timber_id := matter_sim.get_material_id("timber")
	var thatch_id := matter_sim.get_material_id("thatch")
	matter_sim.paint_box(Vector3i(4, 2, 4), Vector3i(19, 12, 19), timber_id)
	matter_sim.paint_box(Vector3i(4, 13, 4), Vector3i(19, 17, 19), thatch_id)
	matter_sim.add_heat(Vector3i(12, 6, 12), 8, 950.0)
	for _step in 18:
		matter_sim.step(0.05)
	var sample_center: Dictionary = matter_sim.sample(Vector3i(12, 6, 12), 2)
	return {
		"ok": true,
		"steps": 18,
		"center_temp": float(sample_center.get("temp", matter_sim.get_temperature(Vector3i(12, 6, 12)))),
		"center_mat": int(matter_sim.get_cell(Vector3i(12, 6, 12))),
		"active_cells": int(matter_sim.get_stats().get("active", 0)) if matter_sim.has_method(&"get_stats") else 18,
	}


# ================================================================== TerrainStreamer Surrounding 2x2 km Valley

func _setup_terrain_streamer(seed_val: int) -> void:
	if not (ClassDB.class_exists(&"VoxelWorld") and ClassDB.class_exists(&"TerrainStreamer")):
		return
	voxel_world = VoxelWorld.new()
	biome_loader = _StreamBiomeLoader.new(voxel_world, DataRoot.biomes_dir())
	var bl := []
	for bid: String in SURFACE_STREAM_BIOMES:
		var bd := biome_loader.load_biome(bid)
		if not bd.is_empty():
			bl.append(bd)
	terrain_streamer = TerrainStreamer.new()
	var mv := ShaderMaterial.new()
	mv.shader = load("res://shaders/voxel.gdshader")
	mv.set_shader_parameter(&"conditions", 0.0)
	mv.set_shader_parameter(&"sky_occlusion", 0.45)
	var ml := ShaderMaterial.new()
	ml.shader = mv.shader
	ml.set_shader_parameter(&"conditions", 0.0)
	ml.set_shader_parameter(&"sky_occlusion", 0.45)
	ml.set_shader_parameter(&"sway_scale", 0.0)
	var mg := ShaderMaterial.new()
	mg.shader = load("res://shaders/voxel_glow.gdshader")
	set_meta(&"stream_mats", [mv, ml, mg])
	terrain_streamer.setup(voxel_world, get_world_3d().scenario, get_world_3d().space,
		{voxel = mv.get_rid(), sway = mv.get_rid(), glow = mg.get_rid(), lod = ml.get_rid(), far = ml.get_rid()})
	terrain_streamer.set_map(seed_val, bl, {height = 512, flora_mult = 0.0})
	var max_pad_h := float(terrain_streamer.ground_height(0, 0))
	for gz in range(-384, 385, 96):
		for gx in range(-384, 385, 96):
			var gh := float(terrain_streamer.ground_height(gx, gz))
			if gh > max_pad_h:
				max_pad_h = gh
	# Seat surrounding 2x2 km TerrainStreamer hills strictly beneath our recessed swimming cove bed (SWIM_BED_Y_VOX = 6)
	# so ZERO terrain voxels ever clip through the hamlet pad OR the swimming cove water basin!
	voxel_world.set_mesh_params(S, Vector3(0.0, -(max_pad_h + float(GROUND_Y - SWIM_BED_Y_VOX) + 4.0 - float(GROUND_Y)), 0.0))
	if build_visuals_enabled:
		terrain_streamer.configure(512, {mesh = 6, collision = 0, near_extra = 2, lod_chunks = 10, far_tiles = 8}, 4, 2)
		terrain_streamer.set_option("skirts", true)
		terrain_streamer.set_option("lod", true)
		terrain_streamer.set_option("far", true)
		terrain_streamer.set_focus_points(PackedVector3Array([Vector3(0.0, float(GROUND_Y) * S, 0.0)]))
		terrain_streamer.update(3000)


func pump_streamer(frames := 1, budget_usec := 3000) -> void:
	if terrain_streamer == null:
		return
	for _i in frames:
		terrain_streamer.set_focus_points(PackedVector3Array([Vector3(0.0, float(GROUND_Y) * S, 0.0)]))
		terrain_streamer.update(budget_usec)


# ================================================================== Embedded Flooded Reliquary Dungeon

func _build_embedded_dungeon() -> void:
	var dz := session.valley_map.dungeon_zone()
	var d_seed := int(dz.get("dungeon_seed", 4001))
	var d_theme: StringName = dz.get("dungeon_theme", &"reliquary")
	var plan := DungeonGrammar.generate(d_seed, &"lakeland", d_theme, &"low")
	dungeon_built = DungeonGrammar.build(plan, null, Vector3i.ZERO)
	dungeon_walk_report = DungeonWalkability.lint(dungeon_built)

	_dungeon_root = Node3D.new()
	_dungeon_root.name = "ValleySmallDungeon"
	_dungeon_root.position = DUNGEON_WORLD_OFFSET
	add_child(_dungeon_root)

	var dvol: VoxelVolume = dungeon_built["volume"]
	var dsz := dvol.get_size()
	var d_off := Vector3(-float(dsz.x) * 0.5, 0.0, -float(dsz.z) * 0.5)
	dungeon_built["local_off"] = d_off

	var d_col_body := StaticBody3D.new()
	d_col_body.name = "DungeonCollision"
	d_col_body.collision_layer = 1
	d_col_body.collision_mask = 0
	_dungeon_root.add_child(d_col_body)

	var chunks: Array[Vector2i] = []
	for cz in range(0, dsz.z, CHUNK):
		for cx in range(0, dsz.x, CHUNK):
			chunks.append(Vector2i(cx, cz))
	var col_faces: Array = []
	var vis_meshes: Array = []
	col_faces.resize(chunks.size())
	vis_meshes.resize(chunks.size())
	var want_vis := build_visuals_enabled
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var c := chunks[i]
		var hi := Vector2i(mini(dsz.x, c.x + CHUNK), mini(dsz.z, c.y + CHUNK))
		col_faces[i] = dvol.build_collision(c, hi, S, d_off)
		if want_vis:
			vis_meshes[i] = dvol.build_mesh(c, hi, S, d_off),
		chunks.size(), -1, true, "valley dungeon")
	WorkerThreadPool.wait_for_group_task_completion(grp)

	for i in chunks.size():
		var faces: PackedVector3Array = col_faces[i]
		if not faces.is_empty():
			var cs := CollisionShape3D.new()
			var sh := ConcavePolygonShape3D.new()
			sh.set_faces(faces)
			sh.backface_collision = true
			cs.shape = sh
			d_col_body.add_child(cs)
		if want_vis:
			var m: ArrayMesh = vis_meshes[i]
			if m != null and m.get_surface_count() > 0:
				var mi := MeshInstance3D.new()
				mi.mesh = m
				for si in m.get_surface_count():
					mi.set_surface_override_material(si, _glow if m.surface_get_name(si) == "glow" else _mat)
				_dungeon_root.add_child(mi)

	# ALWAYS build Reliquary WaterField (headless + visual) so SwimController & NeedsSim query dungeon pools!
	var wf := DungeonGrammar.build_water_field(dungeon_built, S)
	if wf != null:
		wf.set(&"offset", d_off)
		dungeon_water_field = wf
		if want_vis:
			var wm: ArrayMesh = wf.call(&"build_liquid_mesh", 8)
			if wm != null and wm.get_surface_count() > 0:
				var wmi := MeshInstance3D.new()
				wmi.name = "ReliquaryWaterMesh"
				wmi.mesh = wm
				for si in wm.get_surface_count():
					wmi.set_surface_override_material(si, _dungeon_water_mat)
				_dungeon_root.add_child(wmi)

	if want_vis:
		var d_anchors: Dictionary = dungeon_built.get("anchors", {})
		for lp: Variant in d_anchors.get("torches", []):
			if lp is Vector3:
				var l := OmniLight3D.new()
				l.position = ((lp as Vector3) + d_off) * S
				l.light_color = Color(1.0, 0.78, 0.45)
				l.light_energy = 2.6
				l.omni_range = 8.5
				_dungeon_root.add_child(l)
		var hero_v: Vector3i = dungeon_built["hero_room_pos"]
		var hl := OmniLight3D.new()
		hl.position = (Vector3(float(hero_v.x), float(hero_v.y + 34), float(hero_v.z)) + d_off) * S
		hl.light_color = Color(1.0, 0.88, 0.62)
		hl.light_energy = 3.2
		hl.omni_range = 12.0
		_dungeon_root.add_child(hl)


func dungeon_world_pos(v: Vector3) -> Vector3:
	var d_off: Vector3 = dungeon_built.get("local_off", Vector3(-160.0, 0.0, -160.0))
	return DUNGEON_WORLD_OFFSET + (v + d_off) * S


func dungeon_entrance_world() -> Vector3:
	if dungeon_built.is_empty():
		return world_pos(Vector3(anchors.dungeon_portal))
	var ep: Vector3i = dungeon_built["entrance_pos"]
	return dungeon_world_pos(Vector3(float(ep.x) + 0.5, float(ep.y) + 0.3, float(ep.z) + 0.5))


func dungeon_hero_world() -> Vector3:
	if dungeon_built.is_empty():
		return world_pos(Vector3(anchors.dungeon_portal))
	var hp: Vector3i = dungeon_built["hero_room_pos"]
	return dungeon_world_pos(Vector3(float(hp.x) + 0.5, float(hp.y) + 0.3, float(hp.z) + 0.5))


## Finds a submerged voxel position inside the Flooded Reliquary water basin for live wade/swim checks.
func dungeon_reliquary_water_world() -> Vector3:
	if dungeon_built.is_empty() or dungeon_water_field == null:
		return dungeon_hero_world()
	var origin: Vector3i = dungeon_built.get("origin", Vector3i.ZERO)
	for p_v in dungeon_built.get("water_pools", []):
		if not (p_v is Dictionary):
			continue
		var p: Dictionary = p_v
		var plo: Vector3i = (p.lo as Vector3i) - origin
		var phi: Vector3i = (p.hi as Vector3i) - origin
		var bed_y := float(int(p.get("bed_y", int(p.get("surface_y", 20)) - 10)) - origin.y) + 1.0
		var local_pool := p.duplicate(true)
		local_pool.cx = int(p.cx) - origin.x
		local_pool.cz = int(p.cz) - origin.z
		var local_exits: Array = []
		for ex_v in p.get("exits", []):
			local_exits.append((ex_v as Vector3i) - origin)
		local_pool.exits = local_exits
		for z in range(plo.z + 4, phi.z - 4, 2):
			for x in range(plo.x + 4, phi.x - 4, 2):
				if not DungeonGrammar.is_reliquary_dry(x, z, local_pool):
					var cand := dungeon_world_pos(Vector3(float(x) + 0.5, bed_y, float(z) + 0.5))
					if is_finite(query_water_y(cand)):
						return cand
	return dungeon_hero_world()


# ================================================================== Visual Chunks, Lighting & Atmosphere

func _build_all_visual_chunks() -> void:
	if _vis_root != null:
		_vis_root.queue_free()
	_vis_root = Node3D.new()
	_vis_root.name = "ValleyVisuals"
	add_child(_vis_root)
	_vis_chunks.clear()

	var keys: Array[Vector2i] = []
	for cz in NZ / CHUNK:
		for cx in NX / CHUNK:
			keys.append(Vector2i(cx, cz))
	var meshes: Array = []
	meshes.resize(keys.size())
	var vol := volume
	var off_v := off
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var k := keys[i]
		var lo := k * CHUNK
		meshes[i] = vol.build_mesh(lo, lo + Vector2i(CHUNK, CHUNK), S, off_v),
		keys.size(), -1, true, "valley visuals")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	for i in keys.size():
		var m: ArrayMesh = meshes[i]
		if m == null or m.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Chunk_%d_%d" % [keys[i].x, keys[i].y]
		mi.mesh = m
		for si in m.get_surface_count():
			mi.set_surface_override_material(si, _glow if m.surface_get_name(si) == "glow" else _mat)
		_vis_root.add_child(mi)
		_vis_chunks[keys[i]] = mi


func _rebuild_visual_chunk(k: Vector2i) -> void:
	if _vis_root == null:
		return
	if _vis_chunks.has(k):
		var old_mi: Node = _vis_chunks[k]
		if is_instance_valid(old_mi):
			old_mi.queue_free()
		_vis_chunks.erase(k)
	var lo := k * CHUNK
	var m := volume.build_mesh(lo, lo + Vector2i(CHUNK, CHUNK), S, off)
	if m == null or m.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Chunk_%d_%d" % [k.x, k.y]
	mi.mesh = m
	for si in m.get_surface_count():
		mi.set_surface_override_material(si, _glow if m.surface_get_name(si) == "glow" else _mat)
	_vis_root.add_child(mi)
	_vis_chunks[k] = mi


func _build_lighting() -> void:
	if _light_root != null:
		_light_root.queue_free()
	_light_root = Node3D.new()
	_light_root.name = "ValleyLighting"
	add_child(_light_root)

	var add_omni := func(vp: Vector3, col: Color, energy: float, rng_m: float) -> void:
		var l := OmniLight3D.new()
		l.position = world_pos(vp)
		l.light_color = col
		l.light_energy = energy
		l.omni_range = rng_m
		l.omni_attenuation = 1.4
		_light_root.add_child(l)

	for k in structures:
		var b: Dictionary = structures[k]
		for ld: Variant in b.get("lights", []):
			if ld is Dictionary and (ld as Dictionary).has("pos"):
				var lp: Vector3 = (ld as Dictionary)["pos"]
				add_omni.call(lp, Color(1.0, 0.80, 0.48), float((ld as Dictionary).get("energy", 1.8)), float((ld as Dictionary).get("range", 6.5)))
	add_omni.call(Vector3(SWIM_HEARTH_VOX) + Vector3(0, 6, 0), Color(1.0, 0.68, 0.30), 2.8, 7.5)
	add_omni.call(Vector3(DUNGEON_PORTAL_VOX) + Vector3(-4, 15, -16), Color(1.0, 0.72, 0.35), 2.2, 6.5)
	add_omni.call(Vector3(DUNGEON_PORTAL_VOX) + Vector3(-4, 15, 16), Color(1.0, 0.72, 0.35), 2.2, 6.5)
	if bool(session.get_structure_state(settlement_id).get("granary_burned", false)) and structures.has("granary"):
		var orig: Vector3i = structures["granary"]["origin"]
		add_omni.call(Vector3(float(orig.x + 56), float(orig.y + 18), float(orig.z + 54)), Color(1.0, 0.42, 0.14), 4.2, 11.0)


func _build_environment() -> void:
	if _env_root != null:
		_env_root.queue_free()
	_env_root = Node3D.new()
	_env_root.name = "ValleyAtmosphere"
	add_child(_env_root)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.48, 0.78)
	sky_mat.sky_horizon_color = Color(0.74, 0.83, 0.90)
	sky_mat.ground_bottom_color = Color(0.26, 0.34, 0.22)
	sky_mat.ground_horizon_color = Color(0.62, 0.70, 0.62)
	sky_mat.sun_angle_max = 16.0
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.75
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.74, 0.82, 0.89)
	env.fog_density = 0.0014
	env.fog_sky_affect = 0.38
	env_node.environment = env
	_env_root.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.38
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	sun.shadow_bias = 0.04
	_env_root.add_child(sun)


# ================================================================== Private TerrainStreamer Biome Loader
# Reads canonical data/biomes/*.json via DataRoot.biomes_dir() without creating files outside scenes/valley/.

class _StreamBiomeLoader extends RefCounted:
	const OPS := {
		"oak": "oak", "birch": "birch", "pine": "pine", "bush": "bush",
		"fern": "fern", "boulder": "boulder", "stump": "stump", "dead": "stump",
	}
	const TRUNK := {
		"oak": "bark", "birch": "birch", "pine": "pinebark", "bush": "bush",
		"fern": "fern", "stump": "bark", "dead": "deadwood", "boulder": "stone",
	}
	const LEAF := {
		"oak": "oakleaf", "birch": "birchleaf", "pine": "pine", "bush": "bush",
		"fern": "fern", "stump": "bark", "dead": "deadwood", "boulder": "stone",
	}
	const COVER_OK := ["flat", "north_faces", "canopy_gaps", "gullies"]

	var groups := {}
	var next_id := 1
	var skipped: Array[String] = []
	var world: VoxelWorld
	var data_dir := ""
	var _shared := {}
	var colors := {}

	func _init(w: VoxelWorld, dir: String) -> void:
		world = w
		data_dir = dir
		var pal_ref := VoxelPalette.new()
		for i in range(1, pal_ref._entries.size()):
			var e: Array = pal_ref._entries[i]
			world.set_material(i, e[0], e[1], e[2], e[3])
			colors[i] = e[0]
		next_id = pal_ref._entries.size()
		for g in pal_ref.groups:
			var ids: Array = pal_ref.groups[g]
			groups[String(g)] = [ids[0], ids.size()]
		var sp: Dictionary = _json("_shared_palette.json")
		_shared = sp.get("groups", {})

	func _json(file_name: String) -> Dictionary:
		var p := data_dir.path_join(file_name)
		if not FileAccess.file_exists(p):
			return {}
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		return d if d is Dictionary else {}

	func _register(name: String, g: Dictionary) -> Array:
		var surf := VoxelPalette.Surface.MATTE
		var sname := String(g.get("surface", "MATTE"))
		if VoxelPalette.Surface.has(sname):
			surf = VoxelPalette.Surface[sname]
		var hexes: Array = g.get("hex", [])
		var first := next_id
		for h in hexes:
			var lin := Color.html(String(h)).srgb_to_linear()
			world.set_material(next_id, lin, float(g.get("sway", 0.0)), bool(g.get("glow", false)), float(surf))
			colors[next_id] = lin
			next_id += 1
		groups[name] = [first, hexes.size()]
		return groups[name]

	func resolve(biome: Dictionary, name: String) -> Array:
		var local: Dictionary = biome.get("palette", {}).get("groups", {})
		var bid := String(biome.get("id", ""))
		if local.has(name):
			var key := bid + "." + name
			return groups[key] if groups.has(key) else _register(key, local[name])
		if groups.has(name):
			return groups[name]
		if _shared.has(name):
			return _register(name, _shared[name])
		skipped.append("%s: group %s not found" % [bid, name])
		return groups.get("stone", [1, 1])

	func load_biome(id: String) -> Dictionary:
		var d := _json(id + ".json")
		if d.is_empty():
			return {}
		var pl: Dictionary = d.placement
		var te: Dictionary = d.terrain
		var roles: Dictionary = d.palette.roles
		var strata: Array = te.get("strata", [])
		var top := resolve(d, String(roles.top))
		var sub := resolve(d, String(roles.sub))
		var deep := resolve(d, String(roles.get("deep", "strata")))
		var cliff := resolve(d, String(roles.get("cliff", "stone")))
		var stone := resolve(d, String(strata[-1].group) if strata.size() > 0 else "stone")
		var d0: float = float(strata[0].depth_m) if strata.size() > 0 else 0.5
		var d1: float = float(strata[1].depth_m) if strata.size() > 1 else 1.0
		var d2: float = float(strata[2].depth_m) if strata.size() > 2 else 4.0
		var sub_depth := maxi(2, roundi((d0 + d1) * 16.0))
		var out := {
			id = id, weight = float(d.get("default_weight", 1.0)),
			temp = pl.temperature_c, rain = pl.rainfall, elev = pl.elevation_m,
			base_m = float(te.base_height_m), relief_m = float(te.relief_m), roughness = float(te.roughness),
			octaves = int(te.octaves), warp = float(te.get("domain_warp", 0.0)), ridge = float(te.get("ridge", 0.0)),
			top = top[0], top_n = top[1], sub = sub[0], sub_n = sub[1], deep = deep[0], deep_n = deep[1],
			cliff = cliff[0], cliff_n = cliff[1], stone = stone[0],
			sub_depth = sub_depth, deep_depth = sub_depth + maxi(4, roundi(d2 * 16.0)),
			cover = [], flora = [],
		}
		var c0 := Color(0, 0, 0)
		for k in int(top[1]):
			c0 += colors.get(int(top[0]) + k, Color(0.3, 0.45, 0.2)) / float(top[1])
		out.far_rgb = c0 * 0.92
		for c: Dictionary in d.get("ground_cover", []):
			var where := String(c.get("where", "flat"))
			if not (where in COVER_OK) or float(c.get("density", 0.0)) <= 0.0:
				skipped.append("%s: ground_cover %s (where=%s)" % [id, String(c.group), where])
				continue
			var g := resolve(d, String(c.group))
			var tall := String(c.group) in ["tuft", "fern", "reed", "wheat"]
			out.cover.append({
				mat = g[0], n = g[1], density = float(c.density),
				max_h = 3 if tall else (2 if String(c.group) in ["flower", "buttercup", "clover", "bluebell"] else 1),
			})
		for f: Dictionary in d.get("flora", []):
			var op := String(f.op)
			if not OPS.has(op):
				skipped.append("%s: flora %s (op %s)" % [id, String(f.species), op])
				continue
			var over: Dictionary = f.get("palette", {})
			var tg := String(over.get(TRUNK[op], TRUNK[op]))
			var lg := String(over.get(LEAF[op], LEAF[op]))
			if op == "boulder":
				tg = String(roles.get("cliff", "stone"))
				lg = tg
			var tr := resolve(d, tg)
			var lf := resolve(d, lg)
			out.flora.append({
				op = OPS[op], density = float(f.density_per_ha), slope_max = float(f.slope[1]), scale = f.scale,
				trunk = tr[0], trunk_n = tr[1], leaf = lf[0], leaf_n = lf[1],
			})
		return out
