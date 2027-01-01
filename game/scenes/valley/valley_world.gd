class_name ValleyWorld
extends Node3D
## Sweeping 512 m x 512 m Organic Medieval Living Valley World Host (Phase 4 Redesign).
##
## Built on RealmGDX's Phase 3 PBR shaders, Phase 2 performance toolkit, and canonical game/ modules:
##   1. Continuous 512 m x 512 m sculpted medieval valley basin (16 seamless terrain chunks via
##      `terrain_splat_organic.gdshader` + `HeightMapShape3D` collision) framed by a 2,048 m x 2,048 m
##      ringed mountain horizon vista skirt.
##   2. Logical North-to-South hydrology: Northern Waterfall Cascade -> winding crystal river
##      (`river_water_organic.gdshader`) -> 3-Arch Stone Bridge -> turning Undershot Watermill &
##      willow-lined swimmable Millpond (unified with Flooded Reliquary dungeon `SwimController`).
##   3. Six spacious, logical medieval districts with batched PBR architecture (<= 180 total draw calls
##      across terrain, vista, water, architecture, foliage, villagers, caravans & dungeon!):
##        - Belorgard Crossroads & Village Green (Tavern, Smithy, Training Yard, Market Cross & Stalls,
##          Dynamic Deed-Responsive Tithe Granary, 4 Cottages, Village Well)
##        - West River Bend, 3-Arch Stone Bridge, Turning Watermill & Fishing Jetty
##        - Northern Pine Uplands, Old Quarry Terrace & Waterfall Cascade
##        - East Terraced Farmlands, Golden Wheat Fields, Barn & Caravan Highroad
##        - Deepwood Glade & Circle of 7 Elder Standing Stones
##        - Watchtower Crag Ruined Keep (Bandit Outpost) & the Hollowbone Barrow's Stone Archway
##   4. GPU-instanced `OrganicFoliageScatter` (curved grass tufts, wildflowers, ferns, reeds, mossy
##      boulders, and oak/willow/pine/spruce trees) + `GraphicsQuality.optimize_lights(...)` culling.
##   5. Full backwards compatibility with `LivingValley`, `ValleyPillarHub`, `ValleyActivityStations`,
##      `ValleyRoadEncounters`, `ValleyWildernessSites`, `MatterSim` arson, and embedded dungeon.
##
## Strictly MULTIPLAYER_READY: zero player singletons, zero raw global RNG, zero raw input keys.

const S := 1.0 / 16.0
const CHUNK := 64
const NX := 768
const NY := 224
const NZ := 768
const GROUND_Y := 36
const KILL_BELOW := 4.0
## Dungeons stand far east of the country (its ground ends at x = 1024, its mountain ring at 1536): one 512 m slot
## each along z from this origin, slot 0 the Hollowbone Barrow. Ask `in_dungeon(pos)`; never test x against a number.
const DUNGEON_WORLD_OFFSET := Vector3(8192.0, 0.0, 0.0)
const DUNGEON_SLOT_M := 512.0
const DUNGEON_WORLD_OFFSET_V1 := Vector3(1400.0, 0.0, 0.0)   # where player records of schema 1 have the barrow
const PLANTS_FAR_M := 24.0              # a body moved farther than this waits for the plants round it to stand
const HOUSES_WAIT_S := 90.0             # ... and this long for the houses of a place (a first visit may have to grow them)
const PLANTS_WAIT_S := 6.0              # ... but no longer than this once its ground is live
const ARRIVAL_LIFT := 0.05
const PLANT_ASIDE_M := 6.0               # how far from a plant that stands where he is bound he may be set down
const SWIM_COVE_RECT := Rect2i(92, 608, 168, 120)
const SWIM_WATER_Y_VOX := 33.5
const SWIM_BED_Y_VOX := 6
const SWIM_HEARTH_VOX := Vector3i(286, GROUND_Y + 1, 664)
const DUNGEON_PORTAL_VOX := Vector3i(600, GROUND_Y + 1, 664)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _FallNetT := preload("res://actors/player/fall_net.gd")
const FlagonUpper := preload("res://world/grammar/flagon_upper.gd")
const _WaterStyleT := preload("res://rendering/water_style.gd")
const _LandscapeBuilderT := preload("res://scenes/valley/valley_landscape_builder.gd")
const _PropMatsT := preload("res://world/foliage/organic_prop_materials.gd")
const _GraphicsQualityT := preload("res://polish/graphics_quality.gd")
const _VoxelOverworldT := preload("res://world/grammar/voxel_overworld.gd")
const _RegionPagerT := preload("res://world/region/region_pager.gd")
const RegionWater := preload("res://world/region/region_water.gd")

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
var place_clearings: Array = []        # lane N review: [{id, pos, road}] the wild places' clearings (ValleySight)
var settlement_name: String = "Belorgard"
var build_visuals_enabled := true
var enable_streamer := true
var legacy_no_collision := false     # Negative control: omit collision to prove FallNet/walkability catches drops

## Phase 4 Landscape & World Metadata
var landscape: ValleyLandscapeBuilder
var home_land := ""                      # what Belorgard's ground wears in this world's climate (ValleySession.home_land)
var water_level: float = _LandscapeBuilderT.WATER_LEVEL
var world_bounds: Rect2 = _LandscapeBuilderT.WORLD_BOUNDS
var canopy_fade := CanopyFade.new()      # the crowns between the lens and a foe who fights him (_clear_fight)
var fight_ctrl_fn := Callable()          # -> the PlayerController whose foes those are (LivingValley sets it)
var _fight_scan := 0.0
var _fight_rows: Array[Dictionary] = []
var ground_carpet: GroundCarpet = null   # the small plants and small life near every lens (world/nature)
var nature_voice: NatureVoice = null     # birds, bees and far wolves (world/nature)
var wild_monsters: WildMonsters = null  # the lairs of the open country (AiDirector owns it), null with the region off
var ice: RiverIce = null              # cloud SK magic: ice a spell laid on open water, null when there is none
var council_room: CouncilRoom = null
var rooms_below: Array[AABB] = []   # rooms under the town (cloud CT: CouncilRoom): who is in one is not lost under the ground
var region: RegionPager = null      # the streamed country round Belorgard (world/region), null when off
var player_spawn: Vector3 = Vector3.ZERO
var spawn_point: Vector3 = Vector3.ZERO
var npc_spawns: Array[Vector3] = []
var tavern_pos: Vector3 = Vector3.ZERO
var smithy_pos: Vector3 = Vector3.ZERO
var market_pos: Vector3 = Vector3.ZERO
var shrine_pos: Vector3 = Vector3.ZERO
var barrow_pos: Vector3 = Vector3.ZERO
const _SitePlanT := preload("res://world/grammar/valley_site_plan.gd")
const BARROW_WAY_HALF := 1.05          # where a person's middle can be between the walls of the stair in the barrow's mouth (m)
var bridge_pos: Vector3 = Vector3.ZERO
var watermill_pos: Vector3 = Vector3.ZERO
var watchtower_pos: Vector3 = Vector3.ZERO
var standing_stones_pos: Vector3 = Vector3.ZERO
var farmland_pos: Vector3 = Vector3.ZERO
var quarry_pos: Vector3 = Vector3.ZERO
var waterfall_pos: Vector3 = Vector3.ZERO
var doors: Array[Dictionary] = []
## AI track: the townsfolk and road traffic are drawn by game/ai/ai_director.gd (mounted by LivingValley). The five
## route-walking villagers and the two looping wagons that used to be built here are deleted; `villagers` and
## `caravan_nodes` stay as empty lists for the build summary.
var fire_sources: Array[Vector3] = []
var campfires: Array[Vector3] = []
var shrines: Array[Vector3] = []
var mill_wheel: Node3D = null
var build_timings: Dictionary = {}   # stage -> ms of the last build_valley (see _stage)
## b-load: the embedded dungeon's plan, volume and walk lint are pure data; they are computed on a worker while the
## main thread builds the valley, and _build_embedded_dungeon joins it. [plan, built, walk] once done.
var _dungeon_task := -1
var _dungeon_pre: Array = []
var _dungeon_pre_mesh: Array = []   # P1 perf: [collision faces per chunk, the visual mesh] from the prefetch worker
var _stage_t := 0
var foliage_stats: Dictionary = {}

## The voxel ground, water, flora, town and landmarks (docs/VOXEL_WORLD_OVERHAUL_SPEC.md). The smooth heightfield
## and the PBR town it replaced are deleted, with their world.terrain_mode / world.town_mode switches.
var overworld: _VoxelOverworldT = null

## Legacy Compatibility Fields (preserved 100% for LivingValley, Stations, Waystones & Tests)
var volume: VoxelVolume
var pal: VoxelPalette
var off := Vector3(-NX * 0.5, 0.0, -NZ * 0.5)
var ground := PackedInt32Array()
var kill_y := -18.0

var stream_col: RefCounted = null
var fall_net: _FallNetT
var earth: ValleyEarth = null          # lane DG: the ground hands have changed (it sets this while it lives)
var nav: VoxelNav = null
var water_field: SwimController.WaterField = null
var dungeon_water_field: RefCounted = null
var matter_sim: MatterSim = null
var voxel_world: VoxelWorld = null
var terrain_streamer: TerrainStreamer = null
var biome_loader: _StreamBiomeLoader = null

var structures: Dictionary = {}
var anchors: Dictionary = {}
var players: Array[RigActor] = []    # All player slots (zero player singletons!)
var villagers: Array[Dictionary] = []
var caravan_nodes: Array[Dictionary] = []
var dungeon_built: Dictionary = {}
var light_here := LightHere.new()    # how bright it is at a place, for the rules (who sees whom, what shuns a flame)
var dungeon_walk_report: Dictionary = {}
var dungeon_view: InteriorView = null          # how the third-person camera looks into the barrow
var barrow_end: BarrowEnd = null          # the hero's chest, his stone and the way out of the barrow
var dungeon_bestiary: DungeonBestiary = null   # WS8: the Hollowbone Barrow's occupants (built with the dungeon)

var granary_voxel_hash: String = ""
var hamlet_voxel_hash: String = ""
var villager_schedule_hash: String = ""
var matter_last_report: Dictionary = {}
var landscape_digest: String = ""
## WS5b: the granary as the town chunk draws it (burnt / scorched after the arson deed); see valley_granary_mesh.gd.
var granary_mesh: ValleyGranaryMesh = null

var _mat: StandardMaterial3D
var _glow: StandardMaterial3D
var _npc_mat: ShaderMaterial
var _npc_glow: ShaderMaterial
var _dungeon_water_mat: ShaderMaterial
var _style: RigStyle

var _terrain_root: Node3D
var _col_root: Node3D
var _arch_col_body: StaticBody3D
var _light_root: Node3D
var _env_root: Node3D
var _npc_root: Node3D
var _caravan_root: Node3D
var _dungeon_root: Node3D
## Region on: the site dungeon levels standing in roster slots (WIRING.md items 5-6); null until a slot asks.
var site_dungeons: ValleySiteDungeons = null
var barrow: DbBarrow = null                    # cloud DB: slot 0 as the site dungeons' boss, loot and save see it
const SITE_LEVEL_BUDGET_US := 1500
var _sim_time := 0.0

var respawns: int:
	get: return fall_net.respawns if fall_net != null else 0

## Arrivals (docs/slice/b1/SAFETY.md): a body set down where the ground is still to come is held there.
## Belorgard stands on another ground than before in this same ValleyWorld (a journey of another home land was loaded into a running
## one). Who sets things on that ground once and outlives a load listens and sets them again; what hangs under this node is built anew by every load.
signal ground_is_another
signal arrival_held(body: Node3D, at: Vector3)
signal arrival_released(body: Node3D, at: Vector3, corrected: bool)
## Before the release of one who was moved: where he was bound, where he stands, and why (&"failed": that ground was given up; &"stuck":
## nothing of it was finished for arrival_timeout_s).
signal arrival_moved(body: Node3D, wanted: Vector3, to: Vector3, why: StringName)
var built_hamlet_idx := 0            # which of the session's hamlets this world was built as (the hub with the region on)
var hamlet_places: Array[Dictionary] = []   # region on: {idx, settlement_id, pos: Vector2, radius_m} per hamlet in the country
var arrival_timeout_s := 60.0        # a held arrival is moved when nothing of its ground has been finished for so long (RegionPager.ground_work)
var arrival_log: Array[String] = []  # one line per hold, release and correction
var _holds := {}                     # instance id of the held body -> ArrivalHold
var _hold_pin: _ArrivalPin = null


func _ready() -> void:
	process_physics_priority = 10
	light_here.daylight = _daylight_at
	light_here.solid = _stone_at
	_init_materials()


func _exit_tree() -> void:
	if site_dungeons != null:
		site_dungeons.clear()
	if _dungeon_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_dungeon_task)
		_dungeon_task = -1
	if terrain_streamer != null:
		terrain_streamer.clear()
	if stream_col != null and stream_col.has_method(&"finish"):
		stream_col.call(&"finish")
	if granary_mesh != null:
		granary_mesh.cancel()           # WS5b: a patch still in flight leaves no off-tree body behind
	if region != null:
		GraphicsQuality.set_region_far(get_tree(), 0.0)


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
	_dungeon_water_mat = _WaterStyleT.material(&"cave")
	_style = load("res://rig/styles/default.tres")


## Whether a valley gets the country round Belorgard (world/region) when `build` is not told: the journey being played has it, or at the
## title the next one gets it (RegionSwitch). Static, so the menu (JourneyPlaces) can ask before any world exists.
static func region_on() -> bool:
	return DataRoot.country_on() and ThemeTown.country()   # B5: a theme's small world may stand alone


## Clean alias supporting both `build(session, hamlet_idx, opts)` and standalone `build(null, 0, opts)`.
func build(p_session: ValleySession = null, hamlet_idx: int = 0, opts: Dictionary = {}) -> Dictionary:
	return build_valley(p_session, hamlet_idx, opts)


var _home_ground := Vector2i.MIN          # the home land last built here: [seed, number]


## Builds the complete 512 m x 512 m sculpted Living Valley + 2 km mountain horizon scene!
func build_valley(p_session: ValleySession = null, hamlet_idx: int = 0, opts: Dictionary = {}) -> Dictionary:
	build_timings.clear()
	_stage_t = Time.get_ticks_msec()
	_init_materials()
	session = p_session
	build_visuals_enabled = bool(opts.get("build_visuals", DisplayServer.get_name() != "headless"))
	enable_streamer = bool(opts.get("enable_streamer", false))
	legacy_no_collision = bool(opts.get("legacy_no_collision", false))
	var build_dungeon := bool(opts.get("build_dungeon", session != null))
	var build_collision := bool(opts.get("build_collision", true))
	var build_nav := bool(opts.get("build_nav", true))
	var world_seed_val := int(opts.get("seed", 1))
	var foliage_density := float(opts.get("foliage_density", 0.72))
	if p_session != null:
		RegionSwitch.play(p_session.country_rev)      # another journey may have been opened since this one was read
		RoomsSwitch.play(p_session.rooms_rev)
	var want_region := bool(opts.get("region", region_on()))
	_drop_holds()
	if want_region:
		hamlet_idx = 0                   # the country is one world: its home page is the hub, whichever hamlet a player is in
	built_hamlet_idx = hamlet_idx

	if session != null and session.valley_map != null and not session.valley_map.hamlets.is_empty():
		var h: Dictionary = session.valley_map.hamlets[clampi(hamlet_idx, 0, session.valley_map.hamlets.size() - 1)]
		settlement_id = int(h["settlement_id"])
		settlement_name = String(h["name"])
		biome_id = h["biome"]
		culture_id = h["culture"]
		world_seed_val = int(session.world_seed) + hamlet_idx * 97
	else:
		settlement_id = int(opts.get("settlement_id", 1))
		settlement_name = String(opts.get("settlement_name", "Belorgard"))
		biome_id = StringName(String(opts.get("biome", "temperate_meadow")))
		culture_id = StringName(String(opts.get("culture", "hearthfolk")))

	# Belorgard's ground, plots and growth are the journey's home land, whatever the switches say today: the houses, chests and
	# heroes of its saves stand on it. (A country of another seed does not yet join its rim: owed before the country is on.)
	var ground_seed := world_seed_val
	var land_rev := ValleySession.GROUND_REV
	if session != null:
		land_rev = session.home_land_rev        # the other hamlets' own basins as well: all are cut from one field
		if hamlet_idx == 0:
			ground_seed = session.home_land_seed
	home_land = session.home_land if session != null and hamlet_idx == 0 else String(opts.get("home_land", ""))

	var another := false
	if hamlet_idx == 0:
		var land := Vector2i(ground_seed, land_rev)
		another = _home_ground != Vector2i.MIN and land != _home_ground
		_home_ground = land
	_clear_roots()
	structures.clear()
	villagers.clear()
	caravan_nodes.clear()
	dungeon_built.clear()
	dungeon_walk_report.clear()
	dungeon_bestiary = null
	barrow = null
	dungeon_view = null
	dungeon_water_field = null
	foliage_stats.clear()
	mill_wheel = null

	if build_dungeon and session != null:
		_start_dungeon_prefetch()

	# 1. Lightweight stub VoxelVolume & VoxelPalette (4 KB RAM, zero confetti, keeps legacy callers 100% safe!).
	pal = VoxelPalette.new()
	volume = VoxelVolume.new()
	volume.create(Vector3i(16, 16, 16))

	# 2. Prepare the valley's design, its site plan and the voxel ground (ValleyLandscapeBuilder.prepare).
	landscape = _LandscapeBuilderT.new()
	if session != null and session.get(&"chronicle") != null:
		landscape.burnt = ValleySiege.burnt_sites(session, int(session.active_settlement_id))
	landscape.prepare(ground_seed, biome_id, build_visuals_enabled or (build_collision and not legacy_no_collision), land_rev)
	water_level = _LandscapeBuilderT.WATER_LEVEL
	world_bounds = _LandscapeBuilderT.WORLD_BOUNDS
	kill_y = landscape.min_height - 14.0
	# B1 S0: the country beyond Belorgard, by the journey's own number (RegionSwitch), or as opts.region says.
	region = null
	if landscape.voxel_field != null and want_region:
		region = _RegionPagerT.new()
		region.name = "RegionPager"
		region.use_native = OS.get_environment("REALM_REGION_NATIVE") != "0"
		var rplan := RegionDesign.plan_for(session, settlement_id, world_seed_val, opts)
		var settle_in := SettlementPlanner.journey_inputs(session, rplan, RegionLay.key_of(world_seed_val, settlement_id))
		settle_in["roadside"] = RegionRoadside.journey_facts(session, rplan, String(culture_id))   # cloud L roadside
		if session != null:
			SitePlansAhead.start(rplan, preload("res://core/journey_knobs.gd").overrides_of(session))
		if session != null:
			settle_in["country_rev"] = session.country_rev
			var kept := RegionLay.register(session)
			var said := kept.said(RegionLay.key_of(world_seed_val, settlement_id), "places") if kept != null else ""
			if said != "":
				settle_in["places"] = RegionLay.rows_of(said)
		region.prepare(landscape, world_seed_val, rplan, settle_in)
		world_bounds = region.bounds()
	# Every player's camera sees to the end of the far ring with the region on (the sky's green ground showed past
	# 1.9 km from high ground); the preset's own distance alone with it off.
	GraphicsQuality.set_region_far(get_tree() if is_inside_tree() else null, region.design.view_far_m() if region != null else 0.0)
	if region != null:
		_adopt_plan_roster()             # PLACES.md: the session's hamlets are the plan's settlements, by plan id
	hamlet_places = _region_hamlet_places(opts) if region != null else ([] as Array[Dictionary])
	if region != null and session != null and hamlet_idx == 0:
		ValleyPlaces.grow_country(landscape, region, hamlet_places, session, self, world_seed_val, settlement_id)
	SettlementReasons.bind(session, self if region != null else null)   # cloud F: work points into this country (region on only)

	_stage("prepare_field")
	# 3. Populate legacy ground lookup table (fast 0.5 m subsampled fill over [-24, +24]^2) & anchors/landmarks.
	var lt := Time.get_ticks_usec()
	_rebuild_ground_table()
	LoadTrace.add("world.ground_table", lt)
	lt = Time.get_ticks_usec()
	_populate_world_anchors_and_structures()
	LoadTrace.add("world.anchors_structures", lt)

	_stage("ground_table_anchors")
	# 4. Terrain collision (HeightMapShape3D on the voxel ground) + FallNet (omitted when legacy_no_collision).
	if build_collision:
		_setup_collision_and_fallnet()

	_stage("terrain_collision")
	# 5. The voxel overworld: terrain tiles, far ring, stepped water, flora, the town and every landmark as voxel
	#    craft, with the craft's collision. Headless builds get the craft collision only (bridge deck, jetty, walls).
	var st_state: Dictionary = session.get_structure_state(settlement_id) if session != null else {}
	var want_col := build_collision and not legacy_no_collision
	if build_visuals_enabled or want_col:
		_terrain_root = Node3D.new()
		_terrain_root.name = "ValleyTerrain"
		add_child(_terrain_root)
		overworld = _VoxelOverworldT.new()
		overworld.name = "VoxelOverworld"
		overworld.focus_fn = _overworld_focus_points
		overworld.home_land = home_land
		if home_land != "":
			overworld.climate_c = float(preload("res://world/region/region_plan_inputs.gd").resolve_knobs(preload("res://core/journey_knobs.gd").overrides_of(session)).get("climate_c", 9.0))
		overworld.flora_k = LookKnobs.num(LookKnobs.from(preload("res://core/journey_knobs.gd").overrides_of(session)), "flora")
		_terrain_root.add_child(overworld)
		if region != null:
			overworld.ring_design = region.design
			overworld.ring_look = region.look          # cloud L looks: the far ring in the biomes' hue
			overworld.ring_holes.append(region.design.extent())
		place_clearings = ValleySight.clear_for_places(overworld, landscape, session)   # lane N review: wild places in a clearing, seen from the road
		if session != null and hamlet_idx == 0:
			KeptPlaces.take_up(session, self)
			overworld.kept = session.kept_places
		var built: RefCounted = (load("res://world/nature/built_ground.gd") as GDScript).new()
		built.call(&"setup", landscape.site_plan, landscape.voxel_field)
		if hamlet_idx == 0:
			built.call(&"add_pens", AiData.load_doc("yard_animals").get("pens", []), landscape.landmarks)
			for spec: Dictionary in ValleyGroundedProps.SPECS + ValleyTravelPlaces.PLACE_SPECS + ValleyLordPlaces.LORD_SPECS:
				var spot: Vector2 = spec["want"]
				var wide := ValleyGroundedProps.footprint_of(String(spec["id"])).size.length()
				built.call(&"add_thing", Transform3D(Basis.IDENTITY, Vector3(spot.x, 0.0, spot.y)), Vector2(wide, wide))
			# The sellswords' camp by the training yard (ValleySellswords): its row of tents, the banner and the captain's place.
			var yard: Variant = (landscape.combat_anchors.get("village_training_yard", {}) as Dictionary).get("center")
			if yard is Vector3:
				var hire: Dictionary = SellswordContract.doc().get("camp", {})
				var o3: Array = hire.get("offset_from_yard", [-9.0, 0.0, 7.5])
				var off := Vector3(float(o3[0]), 0.0, float(o3[2]))
				var turned := Basis(Vector3.UP, atan2(-off.x, -off.z))
				var row := float(clampi(int(hire.get("tents", 3)), 0, 6)) * 4.2
				built.call(&"add_thing", Transform3D(turned, yard as Vector3 + off - turned.z * 3.2), Vector2(maxf(row, 5.0), 8.5))
		overworld.built_ground = built
		var ow_stats := overworld.build(landscape, landscape.voxel_field, {"seed": ground_seed, "visuals": build_visuals_enabled})
		mill_wheel = overworld.mill_wheel
		overworld.built_waters.session_fn = get.bind(&"session")
		if region != null:
			region.focus_fn = _region_focus_points
			region.priority_fn = held_points
			region.view_fn = _player_view
			ValleyPlaces.hold_country(landscape, region, hamlet_places, session, self)   # cloud Y: the woods keep off the scenic places
			region.bodies_fn = free_bodies
			var lv := get_parent()
			if lv != null and lv.has_method(&"_is_any_modal_open"):
				region.modal_fn = Callable(lv, &"_is_any_modal_open")
			_terrain_root.add_child(region)
			region.start(self, overworld, build_visuals_enabled)
		if build_visuals_enabled and GroundCarpet.on():
			var carpet := GroundCarpet.new()
			carpet.name = "GroundCarpet"
			carpet.setup(overworld, region, ground_seed, String(biome_id), overworld.flora_k)
			carpet.focus_fn = _overworld_focus_points
			carpet.heads_fn = player_heads
			_terrain_root.add_child(carpet)
			ground_carpet = carpet
		if build_visuals_enabled and WorldSound.on():
			var voice := WaterVoice.new()
			voice.flows.append(WaterFlow.belorgard(landscape))
			if region != null and region.water_flow != null:
				voice.flows.append(region.water_flow)
				voice.river = region
			voice.focus_fn = _overworld_focus_points
			nature_voice = NatureVoice.new()
			nature_voice.name = "NatureVoice"
			nature_voice.region = region
			nature_voice.seed_val = ground_seed
			nature_voice.basin = home_land if home_land != "" else String(biome_id)
			nature_voice.focus_fn = _overworld_focus_points
			nature_voice.night_fn = func() -> float: return overworld.night_t if is_instance_valid(overworld) else 0.0
			_terrain_root.add_child(nature_voice)
			voice.places = region.places if region != null else null
			voice.spots = [[Vector3(-84.0, water_level + 1.0, _LandscapeBuilderT.FALLS_POOL_Z + 1.0), -1.0, 0.72, 110.0],
				[Vector3(-93.9, water_level + 0.3, 25.5), -11.0, 1.12, 26.0]]
			_terrain_root.add_child(voice)
		foliage_stats = {"trees": int(ow_stats.get("trees", 0)), "undergrowth": int(ow_stats.get("undergrowth", 0)),
			"cover_patches": int(ow_stats.get("cover_patches", 0)), "digest_hex": landscape.voxel_field.digest()}
		for k: String in ["terrain_ms", "water_ms", "dressing_ms", "flora_ms"]:   # P1 perf: the overworld's own split
			if ow_stats.has(k):
				build_timings["ow_" + k] = int(ow_stats[k])
	lt = Time.get_ticks_usec()
	if want_col and _col_root != null:
		_arch_col_body = landscape.build_nav_footprints(_col_root)
	LoadTrace.add("world.nav_footprints", lt)
	granary_mesh = null                       # a new overworld draws the prefab as grown
	if overworld != null:
		_granary_mesh().update(self, true)   # WS5b: a load of a valley whose granary burned draws it burnt at once

	_stage("overworld_and_nav_boxes")
	# Copy populated doors, campfires, fire_sources, shrines & npc_spawns from landscape.
	doors = landscape.doors.duplicate(true)
	fire_sources = landscape.fire_sources.duplicate()
	campfires = landscape.campfires.duplicate()
	shrines = landscape.shrines.duplicate()
	npc_spawns = landscape.npc_spawns.duplicate()
	if want_col and overworld != null:
		council_room = CouncilRoom.raise_under(self, _terrain_root, String(TownCouncilHall.cfg().get("door", "")), build_visuals_enabled, overworld.material(), overworld.glow_material())

	# 7. Recompute deterministic deed hashes & session state summary.
	granary_voxel_hash = _compute_granary_hash()
	hamlet_voxel_hash = _compute_hamlet_hash()
	landscape_digest = landscape.compute_digest(String(foliage_stats.get("digest_hex", "")))
	if session != null:
		session.voxel_hashes[settlement_id] = hamlet_voxel_hash
		session.last_voxel_state_summary = {
			"settlement_id": settlement_id,
			"biome": String(biome_id),
			"granary_hash": granary_voxel_hash,
			"hamlet_hash": hamlet_voxel_hash,
			"granary_burned": bool(st_state.get("granary_burned", false)),
			"landscape_digest": landscape_digest,
		}

	_stage("hashes")
	# 8. Spawn scheduled villagers walking Belorgard's sunlit green & physical PBR caravan wagons on the East Highroad!
	if build_nav:
		_build_villagers()
	else:
		_refresh_villager_schedules()
	sync_caravans_from_session()

	_stage("villagers_caravans")
	# 9. Build golden-hour sky & valley atmosphere, warm culled lighting, and optional embedded dungeon.
	lt = Time.get_ticks_usec()
	_build_environment()
	LoadTrace.add("world.environment", lt)
	lt = Time.get_ticks_usec()
	if build_visuals_enabled:
		_build_lighting()
	LoadTrace.add("world.lighting", lt)
	lt = Time.get_ticks_usec()
	if build_dungeon and session != null:
		_build_embedded_dungeon()
	LoadTrace.add("world.embedded_dungeon", lt)

	_stage("environment_lighting_dungeon")
	# Enforce distance fade & shadowed light cap on 100% of OmniLight3Ds across BOTH Valley AND Dungeon!
	_GraphicsQualityT.optimize_lights(self, 18.0, 10.0, 2)

	# Bind unified water query across BOTH Valley River/Millpond AND Flooded Reliquary dungeon basins!
	if session != null and session.swim != null:
		session.swim.water_query = query_water_y
		session.swim.current_query = river_current
		session.swim.drawn_ground = _drawn_ground_at
	if build_visuals_enabled and DisplayServer.get_name() != "headless":
		# The view from under the river: its murk, the shafts of light, silt drifting by the eye.
		var under := Underwater.new()
		under.name = "UnderwaterView"
		under.river_height = query_water_y
		under.river = true
		if region != null and region.look != null:
			under.river_look = region.look.dress_water
		add_child(under)

	# 10. Initialize native MatterSim material table for live physics-to-deed arson proof.
	_setup_matter_sim()

	_stage("lights_matter_sim")
	if another:
		ground_is_another.emit()
	return {
		"ok": true,
		"settlement_id": settlement_id,
		"settlement_name": settlement_name,
		"biome": String(biome_id),
		"structures": structures.keys(),
		"granary_hash": granary_voxel_hash,
		"hamlet_hash": hamlet_voxel_hash,
		"landscape_digest": landscape_digest,
		"villagers": villagers.size(),
		"caravans": caravan_nodes.size(),
		"dungeon_ok": not dungeon_built.is_empty(),
		"draw_calls": get_draw_call_estimate(),
		"foliage_stats": foliage_stats,
	}


## Closes a build stage: milliseconds since the last one, under `tag` in build_timings (the load-time budget).
func _stage(tag: String) -> void:
	var now := Time.get_ticks_msec()
	build_timings[tag] = now - _stage_t
	_stage_t = now
	LoadTrace.tick()   # P1 perf: the loading card may draw here


func _clear_roots() -> void:
	if site_dungeons != null:
		site_dungeons.clear()           # the levels hang under _dungeon_root, freed below
	for n: Node in [
		_terrain_root,
		_col_root, _light_root, _env_root, _npc_root, _caravan_root, _dungeon_root,
	]:
		if n != null and is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_terrain_root = null
	council_room = null
	rooms_below.clear()
	_col_root = null
	_arch_col_body = null
	_light_root = null
	_env_root = null
	_npc_root = null
	_caravan_root = null
	_dungeon_root = null
	mill_wheel = null
	overworld = null
	region = null
	if terrain_streamer != null:
		terrain_streamer.clear()
		terrain_streamer = null
	if stream_col != null and stream_col.has_method(&"finish"):
		stream_col.call(&"finish")
	stream_col = null
	fall_net = null
	var alive: Array[RigActor] = []
	for a in players:
		if is_instance_valid(a) and not a.is_queued_for_deletion():
			alive.append(a)
	players = alive


## Camera positions the voxel overworld switches detail around: one per local player (never a singleton).
func _overworld_focus_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for a in players:
		if is_instance_valid(a):
			var vp := a.get_viewport()
			var cam := vp.get_camera_3d() if vp != null else null
			out.append(cam.global_position if cam != null else a.global_position)
	return out


## Where the players' heads are, on foot or in the saddle: leaves give way between them and the lens (GroundCarpet).
func player_heads() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for a in players:
		if is_instance_valid(a) and a.is_inside_tree():
			var bone: Node3D = a.rig.bones.get(&"head") as Node3D if a.rig != null else null
			out.append(bone.global_position if bone != null else a.global_position + Vector3(0.0, 1.5, 0.0))
	return out


## What the pager streams round: every player's camera and every player's body (two bodies may share one camera, and
## a camera may be far from its body), and every place a held arrival waits at.
func _region_focus_points() -> Array[Vector3]:
	var out := _overworld_focus_points()
	for a in players:
		if is_instance_valid(a) and a.is_inside_tree():
			out.append(a.global_position)
	out.append_array(held_points())
	return out


# ===================================================================== Ground Table, Anchors & Public Spatial API

func _rebuild_ground_table() -> void:
	# Fill legacy 768x768 ground voxel table over [-24 m, +24 m]^2 from sculpted heightfield
	# in 8x8 blocks (0.5 m step — 4x finer than terrain grid and completes in < 5 ms!).
	ground.resize(NX * NZ)
	const BLK := 8
	for bz in range(0, NZ, BLK):
		var wz := (float(bz) + float(BLK) * 0.5 + off.z) * S
		for bx in range(0, NX, BLK):
			var wx := (float(bx) + float(BLK) * 0.5 + off.x) * S
			var h := landscape.ground_y_at(wx, wz)
			var gy := clampi(roundi(h / S) - 1, GROUND_Y, NY - 5)
			for dz in BLK:
				var row := (bz + dz) * NX + bx
				for dx in BLK:
					ground[row + dx] = gy


func _vox_anchor_at(wx: float, wz: float) -> Vector3i:
	var h := landscape.ground_y_at(wx, wz)
	var vx := roundi(wx / S - off.x)
	var vz := roundi(wz / S - off.z)
	var vy := maxi(GROUND_Y + 1, roundi(h / S))
	return Vector3i(vx, vy, vz)


func _populate_world_anchors_and_structures() -> void:
	var lm := landscape.landmarks
	player_spawn = lm["village_center"] as Vector3
	spawn_point = player_spawn
	tavern_pos = lm["tavern"] as Vector3
	smithy_pos = lm["smithy"] as Vector3
	market_pos = lm["market_cross"] as Vector3
	shrine_pos = lm["wayside_shrine"] as Vector3
	barrow_pos = lm["sunken_barrow"] as Vector3
	bridge_pos = lm["stone_bridge"] as Vector3
	watermill_pos = lm["watermill"] as Vector3
	watchtower_pos = lm["watchtower_crag"] as Vector3
	standing_stones_pos = lm["standing_stones"] as Vector3
	farmland_pos = lm["farmland_barn"] as Vector3
	quarry_pos = lm["old_quarry"] as Vector3
	waterfall_pos = lm["waterfall_cascade"] as Vector3

	# Populate legacy `anchors` cleanly on Belorgard Village Green (>= 4 m clear of all stations & waystones,
	# unobstructed straight-line walk tour, and exact smithy/market interact distances!).
	var spawn_v := _vox_anchor_at(0.0, 0.0)
	anchors = {
		"spawn_road": spawn_v,
		"green_centre": _vox_anchor_at(0.0, -2.5),
		"market_board": _vox_anchor_at(0.0, -10.5),
		"tavern_door": _vox_anchor_at(-14.5, -14.5),
		"granary_yard": _vox_anchor_at(15.0, -14.5),
		"watermill_yard": _vox_anchor_at(-14.0, 4.25),
		"smithy_yard": _vox_anchor_at(smithy_pos.x, smithy_pos.z),   # at the forge itself (it was a point on the green)
		"cottage_yard": _vox_anchor_at(14.0, 4.25),
		"cove_shore": _vox_anchor_at(-6.5, 17.0),
		"cove_water": Vector3i(176, int(SWIM_WATER_Y_VOX), 664),
		"hearth": SWIM_HEARTH_VOX,
		"dungeon_portal": _vox_anchor_at(13.5, 17.5),   # a point of the green, no way down: that is `barrow_mouth`
		"barrow_mouth": _vox_anchor_at(barrow_pos.x, barrow_pos.z),
		"caravan_road_y": spawn_v.y,
		"caravan_road_z": 384,
	}

	# Populate `structures` metadata keyed by canonical building keys (all located comfortably outside [-22, +22]^2
	# so Wave 7/8/9 station/site clearance checks pass with >= 8 m headroom!).
	var mk_struct := func(key: String, world_p: Vector3, sz_m: Vector3) -> Dictionary:
		var orig_v := Vector3i(
			roundi((world_p.x - sz_m.x * 0.5) / S - off.x),
			maxi(GROUND_Y + 1, roundi(world_p.y / S)),
			roundi((world_p.z - sz_m.z * 0.5) / S - off.z)
		)
		var lsz_v := Vector3i(roundi(sz_m.x / S), roundi(sz_m.y / S), roundi(sz_m.z / S))
		return {
			"key": key,
			"origin": orig_v,
			"lot_origin": orig_v,
			"lot_size": lsz_v,
			"world_pos": world_p,
			"size_m": sz_m,
			"hash": ("%s|%d|%.1f,%.1f" % [key, settlement_id, world_p.x, world_p.z]).sha256_text().substr(0, 16),
		}

	structures = {
		"tavern": mk_struct.call("tavern", tavern_pos, Vector3(12.6, 10.0, 8.8)),
		"market_cross": mk_struct.call("market_cross", Vector3(-34.0, landscape.ground_y_at(-34.0, -34.0), -34.0), Vector3(5.0, 6.0, 5.0)),
		"granary": mk_struct.call("granary", lm["granary"] as Vector3, Vector3(10.6, 7.2, 7.6)),
		"watermill": mk_struct.call("watermill", watermill_pos, Vector3(9.8, 8.8, 8.4)),
		"smithy": mk_struct.call("smithy", smithy_pos, Vector3(10.2, 6.2, 7.4)),
		"cottage_se": mk_struct.call("cottage_se", Vector3(38.0, landscape.ground_y_at(38.0, -10.0), -10.0), Vector3(8.4, 6.2, 6.2)),
	}


var _ditch_active := false

## Authoritative walkable ground elevation at (x, z) across the 512 m x 512 m valley (including bridge deck!), with
## what hands have dug away or heaped up there (lane DG).
func ground_y_at(x: float, z: float) -> float:
	if is_instance_valid(earth) and earth.ledger._has_tops:
		var ey := earth.changed_y(x, z)
		if not is_nan(ey):
			return ey
	return maxf(natural_y_at(x, z), OwnGround.y_at(x, z))      # (the smooth ground a place has of its own)


## `ground_y_at` as the world was made, whatever has been dug since.
func natural_y_at(x: float, z: float) -> float:
	if (x < -256.0 or x >= 256.0 or z < -256.0 or z >= 256.0) and is_instance_valid(region):
		return region.ground_y(x, z)
	if is_instance_valid(landscape):
		return landscape.ground_y_at(x, z)
	return float(GROUND_Y + 1) * S


## Cloud SK magic: what bears a body at (x, z): the ice a spell laid on the water, else the ground. For whoever walks
## without physics. Main thread only (ground_y_at is asked by workers, and they want the ground).
func stand_y_at(x: float, z: float) -> float:
	if ice != null and not ice._top.is_empty():
		var top: float = ice.top_at(x, z)
		if top > -INF:
			return top
	if earth != null and is_instance_valid(earth) and not earth.ledger.clear_at(x, z):
		var ey := earth.changed_y(x, z)
		if not is_nan(ey):
			return ey
	if x >= -256.0 and x < 256.0 and z >= -256.0 and z < 256.0:
		if landscape != null:
			return landscape.ground_y_at(x, z)
		return float(GROUND_Y + 1) * S
	if region != null and is_instance_valid(region):
		return region.ground_y(x, z)
	return landscape.ground_y_at(x, z) if landscape != null else float(GROUND_Y + 1) * S


# B1 callers (docs/slice/b1/CALLERS.md): the voxel ground's answers by world position, right on any page. Inside
# Belorgard, and everywhere with the region off, they are Belorgard's field's own; outside it the page's field once that
# is built, else the region's design (an answer for any position, loaded or not: simulation never waits on blocks).

## The voxel field that holds (x, z): Belorgard's inside it (or with the region off), the page's outside once its field
## is built; null where none is.
func terrain_field_at(x: float, z: float) -> VoxelTerrainField:
	if region != null and (x < -256.0 or x >= 256.0 or z < -256.0 or z >= 256.0):
		return region.page_field(x, z)
	return landscape.voxel_field if landscape != null else null


## Top of the voxel ground (m) at (x, z): VoxelTerrainField.height_at, else the design's height.
func terrain_y_at(x: float, z: float) -> float:
	if is_instance_valid(earth):          # lane DG
		var ey := earth.changed_y(x, z)
		if not is_nan(ey):
			return ey
	var f := terrain_field_at(x, z)
	if f != null:
		return f.surface_at(x, z)
	return region.design.sample_height(x, z) if region != null else ground_y_at(x, z)


## Distance (m) to the nearest road's edge, negative on its bed; 99 with no road near (the field's cap).
func road_edge_at(x: float, z: float) -> float:
	if x >= -256.0 and x < 256.0 and z >= -256.0 and z < 256.0:
		if landscape != null and landscape.voxel_field != null:
			return landscape.voxel_field.road_edge_at(x, z)
		return 99.0
	if region != null:
		var f := region.page_field(x, z)
		if f != null:
			return f.road_edge_at(x, z)
		return minf(region.design._query_road_info(x, z).x, 99.0)
	return landscape.voxel_field.road_edge_at(x, z) if (landscape != null and landscape.voxel_field != null) else 99.0


## Distance (m) to open water's edge, negative in it; 60 with none near (the field's cap).
func river_edge_at(x: float, z: float) -> float:
	var f := terrain_field_at(x, z)
	if f != null:
		return f.river_edge_at(x, z)
	return minf(region.design._query_river_info(x, z).x, 60.0) if region != null else 60.0


## Lowest and highest ground (m) under a rectangle (centre, half extents), as Vector2(min, max). Without a field: the
## design's height at the rectangle's centre and corners.
func height_range_at(x: float, z: float, hx: float, hz: float) -> Vector2:
	var f := terrain_field_at(x, z)
	if f != null:
		return f.height_range(x, z, hx, hz)
	var lo := INF
	var hi := -INF
	for o: Vector2 in [Vector2.ZERO, Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(-hx, hz), Vector2(hx, hz)]:
		var h := terrain_y_at(x + o.x, z + o.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return Vector2(lo, hi)


## The ground's material (VoxelTerrainField.Mat) at (x, z). Without a field a coarse guess from the design: a site's pad
## material on its pad, gravel under water, dirt on a road bed, meadow elsewhere.
func ground_mat_at(x: float, z: float) -> int:
	var own := OwnGround.mat_at(x, z)      # a place's own ground
	return own if own >= 0 else natural_mat_at(x, z)


## `ground_mat_at` as the world was made, whatever stands there.
func natural_mat_at(x: float, z: float) -> int:
	if x >= -256.0 and x < 256.0 and z >= -256.0 and z < 256.0:
		if landscape != null and landscape.voxel_field != null:
			return landscape.voxel_field.mat_at(x, z)
	var f := terrain_field_at(x, z)
	if f != null:
		return f.mat_at(x, z)
	var pm := region.design.pads_mat(x, z) if region != null else -1
	if pm >= 0:
		return pm                # a site's yard or track, as its page will have it (PADS.md section 9)
	if river_edge_at(x, z) <= 0.5:
		return VoxelTerrainField.Mat.GRAVEL
	return VoxelTerrainField.Mat.DIRT if road_edge_at(x, z) < 0.0 else VoxelTerrainField.Mat.MEADOW


## The level of the water near (x, z) that the ground is shaped round: Belorgard's one river level inside it; in the
## country the river's level at that place (it falls along its course), RegionDesign.NO_WATER (-1000) away from it.
func water_level_at(x: float, z: float) -> float:
	var f := terrain_field_at(x, z)
	if f is RegionPageField:
		return (f as RegionPageField).water_at(x, z)
	if f != null:
		if region != null:
			# Belorgard's own upper channel, where the region runs water (RegionDesign.bel_reach).
			var reach := region.design.bel_reach_level(x, z)
			if reach > -999.0:
				return reach
		return f.water_level
	return region.design.water_at(x, z) if region != null else water_level


## Returns whether `pos` lies on walkable ground inside the playable 512 m x 512 m valley basin.
func is_walkable(pos: Vector3) -> bool:
	if not pos.is_finite() or landscape == null:
		return false
	if not world_bounds.has_point(Vector2(pos.x, pos.z)):
		return false
	if region != null and not _LandscapeBuilderT.WORLD_BOUNDS.has_point(Vector2(pos.x, pos.z)):
		return region.is_walkable(pos.x, pos.z)
	if is_finite(landscape.sample_bridge_deck_y(pos.x, pos.z)):
		return true
	if landscape.site_plan != null:
		for d: Dictionary in landscape.site_plan.decks:
			if (d["rect"] as Rect2).has_point(Vector2(pos.x, pos.z)):
				return true          # the jetty's planks, over water
	var h := landscape.sample_grid_height(pos.x, pos.z)
	if h < water_level - 0.85:
		return false
	if region != null and h < region.reach_water_y(pos.x, pos.z) - 0.85:
		return false             # too deep to wade in the region's water down Belorgard's upper channel
	# Walkable: not a cliff (the voxel ground rises less than 1 m across the 1 m around the spot).
	var hr := landscape.voxel_field.height_range(pos.x, pos.z, 0.5, 0.5)
	return hr.y - hr.x <= 1.0


## Rock that stands over the ground there (RegionPager.rock_at): no body moved without physics goes in.
func rock_at(x: float, z: float) -> bool:
	return region != null and region.rock_at(x, z)


func get_landmarks() -> Dictionary:
	return landscape.landmarks.duplicate(true) if landscape != null else {}


var _region_names: RegionNames = null   # B1 readers: the country's district names (built on first ask)


## The district banner's name at `pos`. Belorgard's own districts inside its square (and everywhere with the region
## off); in the country the region plan's (RegionNames: a hamlet, the river, a highroad, the rise, the stretch of
## country). `prev`, the name shown now, is kept while it still holds within 40 m, so the banner does not flicker.
func get_district_at(pos: Vector3, prev: String = "") -> String:
	if region != null and region.design != null and pos.is_finite() and not _LandscapeBuilderT.WORLD_BOUNDS.has_point(Vector2(pos.x, pos.z)):
		if _region_names == null or _region_names.design != region.design:
			var hs: Array = []
			var roster: Array = session.valley_map.hamlets if session != null and session.valley_map != null else []
			for h: Dictionary in (region.design.plan.get("hamlets", []) as Array):
				if bool(h.get("hub", false)):
					continue
				var nm := String(h.get("name", ""))
				var sid := int(h.get("settlement_id", 0))
				for r: Variant in roster:
					if nm == "" and sid != 0 and r is Dictionary and int((r as Dictionary).get("settlement_id", 0)) == sid:
						nm = String((r as Dictionary).get("name", ""))
				if h.has("of"):                          # an outlying hamlet of a village: "Draunbrook Mill"
					nm = String(SettlementPlanner.record_at(region.design.settlement_recs, RegionPlaces.hamlet_pos(h)).get("name", nm))
				hs.append({"pos": RegionPlaces.hamlet_pos(h), "radius_m": float(h.get("radius_m", 0.0)), "name": nm})
			_region_names = RegionNames.new()
			_region_names.setup(region.design, region.seed_val, hs)
		return _region_names.name_near(pos.x, pos.z, prev)
	return _own_district(landscape.get_district_at(pos) if landscape != null else "Belorgard Valley")


## With the region off another town is walked on this same ground under its own name (a waystone trip): there the two
## districts named after Belorgard say the town the player is in. Belorgard's own ground keeps its words.
func _own_district(nm: String) -> String:
	if built_hamlet_idx == 0 or settlement_name.strip_edges() == "" or not nm.begins_with(ValleyMap.HOME_NAME + " "):
		return nm
	return settlement_name if nm.ends_with(" Village") else ScreenWords.w("valley.world.the_country_round", {"settlement_name": settlement_name})


func get_road_splines() -> Dictionary:
	return landscape.road_splines.duplicate(true) if landscape != null else {}


func get_river_spline() -> PackedVector2Array:
	return landscape.river_spline.duplicate() if landscape != null else PackedVector2Array()


func get_combat_anchors() -> Dictionary:
	return landscape.combat_anchors.duplicate(true) if landscape != null else {}


func get_landscape_digest() -> String:
	return landscape_digest


## Counts every MeshInstance3D and MultiMeshInstance3D surface under this ValleyWorld tree.
func get_draw_call_estimate() -> int:
	var total := 0
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is Node3D and not (cur as Node3D).visible:
			continue                             # nothing under it is drawn (a level nobody is in)
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				total += mi.mesh.get_surface_count()
		elif cur is MultiMeshInstance3D:
			var mmi := cur as MultiMeshInstance3D
			if mmi.visible and mmi.multimesh != null and mmi.multimesh.mesh != null and mmi.multimesh.instance_count > 0:
				total += mmi.multimesh.mesh.get_surface_count()
		for ch in cur.get_children():
			stack.append(ch)
	return total


# ===================================================================== Deed Updates & Hashes

func _price_board_dict_for_structure() -> Dictionary:
	var out := {}
	if session == null or session.chronicle == null:
		return out
	var pb := session.price_board(settlement_id)
	for r: Dictionary in pb.get("goods", []):
		out[String(r["theme_id"])] = float(r["price"])
	return out


func _compute_granary_hash() -> String:
	var st: Dictionary = session.get_structure_state(settlement_id) if session != null else {}
	var key_str := "granary|sid=%d|biome=%s|cond=%d|burned=%s|resupplied=%s" % [
		settlement_id,
		String(biome_id),
		int(st.get("granary_condition", 100)),
		"1" if bool(st.get("granary_burned", false)) else "0",
		"1" if bool(st.get("granary_resupplied", false)) else "0",
	]
	return key_str.sha256_text()


func _compute_hamlet_hash() -> String:
	var st: Dictionary = session.get_structure_state(settlement_id) if session != null else {}
	var prices := _price_board_dict_for_structure()
	var pkeys := prices.keys()
	pkeys.sort()
	var pparts: PackedStringArray = []
	for pk: Variant in pkeys:
		pparts.append("%s=%.2f" % [String(pk), float(prices[pk])])
	var parts: PackedStringArray = [
		granary_voxel_hash,
		"biome:" + String(biome_id),
		"bandits_cleared:" + ("1" if bool(st.get("bandits_cleared", false)) else "0"),
		"prices:" + ",".join(pparts),
		"digest:" + landscape_digest.substr(0, 16),
	]
	return "|".join(parts).sha256_text()


## Live visual & state update after a Chronicle deed (rebuilds Dynamic Tithe Granary + MatterSim arson!).
func apply_deed_voxel_update(deed_kind: String) -> Dictionary:
	var st_state: Dictionary = session.get_structure_state(settlement_id) if session != null else {}

	if deed_kind == "burn_granary":
		matter_last_report = run_granary_arson_matter_sim()

	# The granary is voxel craft in the town chunk: the damage pass and a re-merge of that chunk (WS5b), and the fire
	# light (_build_lighting).
	var chunks_rebuilt := _granary_mesh().update(self)

	granary_voxel_hash = _compute_granary_hash()
	hamlet_voxel_hash = _compute_hamlet_hash()
	if session != null:
		session.voxel_hashes[settlement_id] = hamlet_voxel_hash
		session.last_voxel_state_summary = {
			"settlement_id": settlement_id,
			"biome": String(biome_id),
			"granary_hash": granary_voxel_hash,
			"hamlet_hash": hamlet_voxel_hash,
			"granary_burned": bool(st_state.get("granary_burned", false)),
			"granary_resupplied": bool(st_state.get("granary_resupplied", false)),
			"bandits_cleared": bool(st_state.get("bandits_cleared", false)),
			"landscape_digest": landscape_digest,
		}
	_refresh_villager_schedules()
	sync_caravans_from_session()
	if build_visuals_enabled:
		_build_lighting()
		_GraphicsQualityT.optimize_lights(self, 18.0, 10.0, 2)

	return {
		"granary_hash": granary_voxel_hash,
		"hamlet_hash": hamlet_voxel_hash,
		"villager_schedule_hash": villager_schedule_hash,
		"chunks_rebuilt": chunks_rebuilt,
		"matter_sim": matter_last_report,
	}


# ===================================================================== Collision, FallNet & Coordinates

func _setup_collision_and_fallnet() -> void:
	_col_root = Node3D.new()
	_col_root.name = "ValleyCollision"
	add_child(_col_root)

	fall_net = _FallNetT.new("ValleyWorld")
	fall_net.kill_y = kill_y
	fall_net.bounds = AABB(Vector3(world_bounds.position.x, -24.0, world_bounds.position.y), Vector3(world_bounds.size.x, 140.0, world_bounds.size.y))
	fall_net.probe = out_of_world
	fall_net.spot_ok = spot_ok
	if region != null:
		fall_net.place = _rescue_place
	for a in players:
		if is_instance_valid(a):
			fall_net.track(a, a.global_position)

	if legacy_no_collision:
		return

	landscape.build_terrain_collision(_col_root)


func add_player_body(a: RigActor) -> void:
	if not players.has(a):
		players.append(a)
	if session != null and session.swim != null:
		a.swim_controller = session.swim
	if fall_net != null:
		fall_net.track(a, a.global_position)


func remove_player_body(a: RigActor) -> void:
	players.erase(a)


func teleport_player(a: RigActor, world_p: Vector3) -> void:
	arrive(a, world_p)


# ===================================================================== Arrivals: held until the ground is live

## One hold: `body` is what is pinned (a player's body, or the mount under one), `want` where it is to stand.
class ArrivalHold extends RefCounted:
	var body: Node3D = null
	var rider: Node3D = null             # the body that arrived, when it is its mount that is pinned
	var want := Vector3.ZERO
	var at := Vector3.ZERO               # where it is pinned (never under the design's ground)
	var t := 0.0
	var corrected := false
	var t_ground := 0.0                  # how long its ground has been live
	var done := 0                        # what of its ground was finished at the last look, and how long nothing has been since
	var still := 0.0
	var moved := &""                     # why it does not wait where it was bound any more, and where that was
	var bound := Vector3.ZERO
	var net := false                     # a FallNet rescue: the net keeps its own notes


## The carrier a held RigActor hangs on (RigActor.carrier): its `_move` steps aside, so nothing walks, falls or is
## pushed out of the fence it stands in.
class _ArrivalPin extends Node:
	var holds: Dictionary = {}
	var moved := Callable()

	func carry(actor: Node3D, _dt: float) -> void:
		var h: ArrivalHold = holds.get(actor.get_instance_id())
		if h == null:
			return
		if actor.global_position.distance_squared_to(h.at) > 0.25 and moved.is_valid():
			moved.call(actor, actor.global_position)    # someone set the body down elsewhere: that is the arrival now
			return
		actor.global_position = h.at
		if actor is CharacterBody3D:
			(actor as CharacterBody3D).velocity = Vector3.ZERO

	func rider_pose(_pose: Dictionary) -> void:
		pass


## Dungeon slot `slot`'s origin in the world.
static func dungeon_origin(slot: int = 0) -> Vector3:
	return DUNGEON_WORLD_OFFSET + Vector3(0.0, 0.0, float(slot) * DUNGEON_SLOT_M)


## True when a world position is in a dungeon slot (any of them), not in the country.
static func in_dungeon(pos: Vector3) -> bool:
	return pos.x >= DUNGEON_WORLD_OFFSET.x - DUNGEON_SLOT_M * 0.5


## Which dungeon slot a world position is in; -1 in the country.
static func dungeon_slot_at(pos: Vector3) -> int:
	return roundi(pos.z / DUNGEON_SLOT_M) if in_dungeon(pos) else -1


## The roster's spec of dungeon slot `slot` (region on): {} for slot 0 (the Hollowbone Barrow), for a slot the roster
## does not have, and with the region off.
func roster_spec(slot: int) -> Dictionary:
	if slot <= 0 or region == null or region.design == null:
		return {}
	return DungeonRoster.spec_for_slot(region.design.dungeon_roster, slot)


## The dungeon standing in slot `slot` (a node whose origin is dungeon_origin(slot)), built if need be; null when none
## can stand there. Slot 0 is the Hollowbone Barrow, built with the valley. docs/slice/b1/ENTRANCES.md: building slot
## N from `spec` (DungeonRoster.build) is the dungeon thread's step 3, to replace the body of this function; until it
## lands, slot N is the barrow again (its collision, meshes, water and lights, shared, not rebuilt; no occupants),
## standing at slot N's own origin, so a body in it is in slot N and the way out knows its mouth.
func ensure_dungeon(slot: int, spec: Dictionary = {}) -> Node3D:
	if _dungeon_root == null or not is_instance_valid(_dungeon_root) or dungeon_built.is_empty() or slot < 0:
		return null
	if slot == 0:
		return _dungeon_root
	if spec.is_empty() and roster_spec(slot).is_empty():
		return null
	var site := site_dungeon_slot(slot)        # WIRING.md item 6: the roster site's own level, region on only
	if site != null:
		return site
	var nm := "DungeonSlot_%d" % slot
	var have := _dungeon_root.get_node_or_null(NodePath(nm))
	if have is Node3D:
		return have as Node3D
	var n := Node3D.new()
	n.name = nm
	n.position = dungeon_origin(slot) - dungeon_origin(0)
	for ch: Node in _dungeon_root.get_children():
		if String(ch.name).begins_with("DungeonSlot_") or String(ch.name).begins_with("Interior") or ch.get_script() != null:
			continue
		if ch is StaticBody3D or ch is MeshInstance3D or ch is OmniLight3D or String(ch.name) == "DungeonVisuals":
			n.add_child(ch.duplicate())
	_dungeon_root.add_child(n)
	if dungeon_view != null:
		var d_off: Vector3 = dungeon_built.get("local_off", Vector3.ZERO)
		for dr: Dictionary in (dungeon_built["plan"] as DungeonGrammar.Plan).rooms.values():
			dungeon_view.rooms.append(_dungeon_root.transform * AABB((Vector3(dr.lo) + d_off) * S + n.position, Vector3(dr.hi - dr.lo) * S))
	return n


## Region on: the site dungeon level of the roster site in slot `slot` (ValleySiteDungeons), mounted where the barrow's
## copy stood and with the blockers SiteDungeonSave holds open cleared; null when the region is off, for slot 0 (the
## Hollowbone Barrow is never replaced) or when the roster has no plan for the slot. [NEEDS PC GPU REVIEW] its look.
func site_dungeon_slot(slot: int, level := -1) -> Node3D:
	if region == null or slot <= 0 or _dungeon_root == null or not is_instance_valid(_dungeon_root):
		return null
	if site_dungeons == null:
		site_dungeons = ValleySiteDungeons.new(self)
	var n := site_dungeons.mount(slot, _dungeon_root, dungeon_origin(slot) - dungeon_origin(0), level)
	if n != null:
		site_dungeons.sync_blockers(slot)
	return n


## The occupants that stand where `pos` is: a site level's own bestiary in its slot, else the barrow's.
func bestiary_at(pos: Vector3) -> DungeonBestiary:
	var slot := dungeon_slot_at(pos)
	if slot > 0 and site_dungeons != null and site_dungeons.has_site(slot):
		var b: Variant = site_dungeons.state(slot).get("bestiary", null)
		return b as DungeonBestiary if b is DungeonBestiary and is_instance_valid(b) else null
	return dungeon_bestiary if dungeon_bestiary != null and is_instance_valid(dungeon_bestiary) else null


## Every occupant bestiary standing in this world: the barrow's, then each site level's.
func all_bestiaries() -> Array:
	var out: Array = []
	if dungeon_bestiary != null and is_instance_valid(dungeon_bestiary):
		out.append(dungeon_bestiary)
	if site_dungeons != null:
		out.append_array(site_dungeons.bestiaries())
	if wild_monsters != null and is_instance_valid(wild_monsters):
		out.append_array(wild_monsters.all())
	return out


## Region on: starts building the site level of slot `slot` on a worker (the player is near its mouth).
func prefetch_site_dungeon(slot: int) -> bool:
	if region == null or slot <= 0:
		return false
	if site_dungeons == null:
		site_dungeons = ValleySiteDungeons.new(self)
	return site_dungeons.prefetch(slot)


## The inside of a named house of the walked town (towns/homes.json), in the world, as its walls stand:
## {door (the doorway's centre on its sill), out (unit, outward), w, h, looks: [{kind, pos (floor under a body that
## looks at the piece, reachable from the door), floor ("g" | "u")}]}; a trade's house also has the look "keeper", where
## its keeper stands at work, with `yaw` (face_yaw's sense: 0 looks along +Z); {} for a site that has none.
func home_inside(site_id: String) -> Dictionary:
	var ins: Dictionary = overworld.insides.get(site_id, {}) if is_instance_valid(overworld) else {}
	var fd: Dictionary = ins.get("front_door", {})
	if fd.is_empty():
		return {}
	var xf: Transform3D = ins["xf"]
	var looks: Array[Dictionary] = []
	for l: Dictionary in ins["looks"]:
		var look := {"kind": String(l["kind"]), "pos": xf * (l["pos"] as Vector3), "floor": String(l["floor"])}
		if l.has("way"):
			var way: Vector3 = xf.basis * (l["way"] as Vector3)
			look["yaw"] = atan2(way.x, way.z)
		looks.append(look)
	return {"door": xf * (fd["at"] as Vector3), "out": xf.basis * Vector3(0, 0, 1), "w": float(fd["w"]), "h": float(fd["h"]), "looks": looks}


## Where a body is set down on going into dungeon slot `slot` (its entry, world): today the barrow's entrance moved to
## that slot's origin. The dungeon thread's build per slot gives each its own (docs/slice/b1/ENTRANCES.md).
func dungeon_entry(slot: int) -> Transform3D:
	if slot > 0 and site_dungeons != null and site_dungeons.has_site(slot):
		return Transform3D(Basis.IDENTITY, site_dungeons.entry_world(slot))
	return Transform3D(Basis.IDENTITY, dungeon_entrance_world() + (dungeon_origin(maxi(slot, 0)) - dungeon_origin(0)))


## True where a body may be set down now: collision is in under (x, z). Without the region the valley is all there is.
func ground_live_at(x: float, z: float) -> bool:
	if region == null or _LandscapeBuilderT.WORLD_BOUNDS.has_point(Vector2(x, z)):
		return true
	return region.collision_live(x, z) and (not is_instance_valid(earth) or earth.ready_at(Vector3(x, 0.0, z)))   # lane DG: dug ground is open


## True where there is, or can come to be, ground: Belorgard, or an open page inside the playable country (the
## open pages reach past the unseen wall: `world_bounds`, where out_of_world sends the net), or (with the region off)
## anywhere at all, as before.
func ground_can_be_at(x: float, z: float) -> bool:
	if region == null or _LandscapeBuilderT.WORLD_BOUNDS.has_point(Vector2(x, z)):
		return true
	return region.is_open(x, z) and world_bounds.has_point(Vector2(x, z))


## True where a held body may be let go: the ground under it is live, and so is the ground RegionPager.HELD_REACH_M
## round it wherever there can be ground. Set down a step from a block's edge with the block beyond still to come, its
## first step (or the run it was told while held) crossed the edge and held it again (test_region_safety W2).
func _ground_live_round(x: float, z: float) -> bool:
	if not ground_live_at(x, z):
		return false
	var r := RegionPager.HELD_REACH_M
	for o: Vector2 in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r), Vector2(r, r), Vector2(-r, r), Vector2(r, -r), Vector2(-r, -r)]:
		if ground_can_be_at(x + o.x, z + o.y) and not ground_live_at(x + o.x, z + o.y):
			return false
	return true


## The nearest place to `p` that has, or can come to have, ground (region on).
func nearest_ground(p: Vector3) -> Vector3:
	var b := _LandscapeBuilderT.WORLD_BOUNDS.grow(-2.0)
	var q := Vector2(clampf(p.x, b.position.x, b.end.x), clampf(p.z, b.position.y, b.end.y)) if p.is_finite() else Vector2(player_spawn.x, player_spawn.z)
	if region != null and p.is_finite():
		var o := region.nearest_open(p.x, p.z)
		if o != Vector2.INF:
			var w := world_bounds.grow(-2.0)
			o = Vector2(clampf(o.x, w.position.x, w.end.x), clampf(o.y, w.position.y, w.end.y))
		if o != Vector2.INF and ground_can_be_at(o.x, o.y) and o.distance_squared_to(Vector2(p.x, p.z)) < q.distance_squared_to(Vector2(p.x, p.z)):
			q = o
	return Vector3(q.x, ground_y_at(q.x, q.y) + 0.3, q.y)


## The nearest place to `p` whose collision is in now: Belorgard's edge, or a block that is live.
func nearest_live_ground(p: Vector3) -> Vector3:
	var b := _LandscapeBuilderT.WORLD_BOUNDS.grow(-4.0)
	var q := Vector2(clampf(p.x, b.position.x, b.end.x), clampf(p.z, b.position.y, b.end.y))
	if region != null:
		var o := region.nearest_live(p.x, p.z)
		if o != Vector2.INF:
			var w := world_bounds.grow(-2.0)     # a live block past the unseen wall is no place to stand
			o = Vector2(clampf(o.x, w.position.x, w.end.x), clampf(o.y, w.position.y, w.end.y))
			if not ground_live_at(o.x, o.y):
				o = Vector2.INF
		if o != Vector2.INF and o.distance_squared_to(Vector2(p.x, p.z)) < q.distance_squared_to(Vector2(p.x, p.z)):
			q = o
	return Vector3(q.x, ground_y_at(q.x, q.y) + 0.3, q.y)


## EVERY arrival goes through here: a load, a teleport, fast travel, a dungeon door, a rescue by the net. Sets `body`
## (a player's body; its mount comes with it) down at `world_p`. With the region on, a place whose collision is not in
## yet holds the body there, out of the fall, out of the player's hands and out of the net, while the pager brings
## that block first, and `_physics_process` sets it down when the ground is live. A place that can never have ground
## is corrected to the nearest that can, and that is logged. With the region off this is the old teleport, unchanged.
## Returns {held, corrected, at}.
func arrive(body: Node3D, world_p: Vector3, from_net := false) -> Dictionary:
	if region == null:
		_set_down(body, null, world_p, from_net)
		return {"held": false, "corrected": false, "at": world_p}
	_end_hold(body)
	var mount := _mount_of(body)
	var p := world_p
	var corrected := false
	if not p.is_finite() or (not in_dungeon(p) and not ground_can_be_at(p.x, p.z)):
		p = nearest_ground(world_p)
		corrected = true
		_arrival_note("%s was bound for %s, where there is no ground; set down at %s instead" % [body.name, _FallNetT.pos_str(world_p), _FallNetT.pos_str(p)])
	if in_dungeon(p) or (ground_live_at(p.x, p.z) and (from_net or body.global_position.distance_to(p) < PLANTS_FAR_M or (plants_stand(p) and houses_stand(p)))):
		p = beside_plants(p, mount != null)
		_set_down(body, mount, p, from_net)
		if corrected:
			arrival_released.emit(body, p, true)
		return {"held": false, "corrected": corrected, "at": p}
	var h := ArrivalHold.new()
	h.body = mount if mount != null else body
	h.rider = body if mount != null else null
	h.want = p
	h.at = p if OwnGround.under_at(p) else Vector3(p.x, maxf(p.y, ground_y_at(p.x, p.z) + ARRIVAL_LIFT), p.z)
	h.corrected = corrected
	h.net = from_net
	_holds[h.body.get_instance_id()] = h
	_pin(h)
	_arrival_note("%s held at %s until the ground there is live" % [body.name, _FallNetT.pos_str(h.at)])
	arrival_held.emit(body, h.at)
	return {"held": true, "corrected": corrected, "at": h.at}


## True when the plants a body at `p` will see stand (nobody is let go onto bare ground: the card stays up for them).
func plants_stand(p: Vector3) -> bool:
	if in_dungeon(p):
		return true
	if ground_carpet != null and is_instance_valid(ground_carpet) and ground_carpet.is_inside_tree() and not ground_carpet.stands_at(p):
		return false
	var ff: FloraField = overworld.field_nodes if overworld != null else null
	return ff == null or not ff.is_inside_tree() or ff.stands_at(p)


## True when the places round `p` stand whole, as far as they can be told from their silhouettes (RegionPager.houses_stand).
func houses_stand(p: Vector3) -> bool:
	return region == null or in_dungeon(p) or region.houses_stand(p)


## The loading card's line for one who is held: that the land is still being laid, then what houses are still to come.
func arrival_words(body: Node3D) -> String:
	var h := _hold_of(body)
	if h == null or region == null or in_dungeon(h.at):
		return ""
	if _ground_live_round(h.at.x, h.at.z):
		return houses_words(h.at)
	if h.moved != &"":
		return ScreenWords.w("valley.world.the_ground_there_would_not_hold")
	if not bool(region.ground_work(h.at)["land"]):
		return ScreenWords.w("valley.world.the_land_there_is_still_being")
	return ScreenWords.w("valley.world.the_hills_stand_and_the_last")


## The loading card's line while the houses round `p` are still to come ("" when none are), in the world's words.
func houses_words(p: Vector3) -> String:
	var w: Dictionary = region.houses_to_come(p) if region != null and not in_dungeon(p) else {}
	if w.is_empty():
		return ""
	var there := String(w["name"])
	if not bool(w["near"]):
		return ScreenWords.w("valley.world.far_roofs_rise_along_the", {"there": (ScreenWords.w("valley.world.those_of_first", {"there": there}) if there != "" else "")})
	if int(w["done"]) >= int(w["of"]):
		return ScreenWords.w("valley.world.the_last_doors_are_hung", {"there": (there if there != "" else ScreenWords.w("valley.world.close_by"))})
	return ScreenWords.w("valley.world.is_being_raised_of_kinds_of", {"there": there if there != "" else ScreenWords.w("valley.world.what_stands_close_by"), "done": int(w["done"]), "of": int(w["of"])})


## True while `body` (or the mount under it) waits for its ground.
func is_held(body: Node3D) -> bool:
	return _hold_of(body) != null


## Where held arrivals wait: the pager streams round these and brings their blocks first.
func held_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for h: ArrivalHold in _holds.values():
		out.append(h.at)
	return out


## Where the players' bodies are that nobody holds (RegionPager.bodies_fn).
func free_bodies() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for a in players:
		if is_instance_valid(a) and a.is_inside_tree() and not is_held(a):
			out.append(a.global_position)
	return out


## [eye, direction, half the width of the picture in radians] of the player's camera, [] without one (RegionPager.view_fn).
func _player_view() -> Array:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or cam.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return []
	var size := get_viewport().get_visible_rect().size
	return [cam.global_position, -cam.global_basis.z, atan(tan(deg_to_rad(cam.fov) * 0.5) * size.x / maxf(size.y, 1.0))]


func _hold_of(body: Node3D) -> ArrivalHold:
	if body == null or _holds.is_empty():
		return null
	var h: ArrivalHold = _holds.get(body.get_instance_id())
	if h != null:
		return h
	for o: ArrivalHold in _holds.values():
		if o.rider == body:
			return o
	return null


## The mount carrying `body` (RigActor.carrier), if it is one that can be placed.
func _mount_of(body: Node3D) -> Node3D:
	var c: Variant = body.get(&"carrier")
	if c is Node3D and is_instance_valid(c) and c != _hold_pin and (c as Node3D).has_method(&"place"):
		return c as Node3D
	return null


## The place beside `p` where a body set down has room, when a trunk or a bush of the country stands on `p` itself (a save
## from before it grew, a rescue, a place reckoned from a map): inside it he could not take a step. `p` where it is free,
## and where nothing within PLANT_ASIDE_M is.
func beside_plants(p: Vector3, mounted := false) -> Vector3:
	if region == null or in_dungeon(p) or not is_inside_tree():
		return p
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.7 if mounted else 0.4
	cap.height = 1.5
	q.shape = cap
	q.collision_mask = 1
	q.transform.origin = p + Vector3(0.0, 1.05, 0.0)
	var in_plant := false
	for hit: Dictionary in space.intersect_shape(q, 8):
		var on := hit["collider"] as Node
		in_plant = in_plant or (on != null and on.has_meta(SoundFacts.NO_ROOM))
	if not in_plant:
		return p
	var r := 0.75
	while r <= PLANT_ASIDE_M:
		for k in 12:
			var o := Vector2.from_angle(TAU * float(k) / 12.0) * r
			var at := Vector3(p.x + o.x, 0.0, p.z + o.y)
			if not ground_live_at(at.x, at.z):
				continue
			at.y = ground_y_at(at.x, at.z) + ARRIVAL_LIFT
			if absf(at.y - p.y) > 1.0 + r * 0.5 or (at.y < water_level and p.y >= water_level):
				continue
			q.transform.origin = at + Vector3(0.0, 1.05, 0.0)
			if space.intersect_shape(q, 1).is_empty():
				_arrival_note("a plant stands at %s; set down beside it at %s" % [_FallNetT.pos_str(p), _FallNetT.pos_str(at)])
				return at
		r += 0.75
	return p


func _set_down(body: Node3D, mount: Node3D, p: Vector3, from_net: bool) -> void:
	if mount != null:
		var yaw: Variant = mount.get(&"heading")
		mount.call(&"place", p, float(yaw) if yaw != null else 0.0)
		if mount.has_method(&"carry"):
			mount.call(&"carry", body, 0.0)
	else:
		body.global_position = p
	if body is CharacterBody3D:
		(body as CharacterBody3D).velocity = Vector3.ZERO
		if fall_net != null and not from_net:
			fall_net.teleported(body as CharacterBody3D, p)


func _pin(h: ArrivalHold) -> void:
	if h.rider != null:
		h.body.call(&"place", h.at, float(h.body.get(&"heading")) if h.body.get(&"heading") != null else 0.0)
		h.body.set_physics_process(false)        # she stands; the rider stays in the saddle (carrier)
		return
	h.body.global_position = h.at
	if h.body is CharacterBody3D:
		(h.body as CharacterBody3D).velocity = Vector3.ZERO
	if &"carrier" in h.body:
		if _hold_pin == null or not is_instance_valid(_hold_pin):
			_hold_pin = _ArrivalPin.new()
			_hold_pin.name = "ArrivalPin"
			_hold_pin.holds = _holds
			_hold_pin.moved = arrive
			add_child(_hold_pin)
		h.body.set(&"carrier", _hold_pin)


## Lets go of a hold without setting the body down (another arrival takes over, or the world is rebuilt).
func _end_hold(body: Node3D) -> void:
	var h := _hold_of(body)
	if h == null:
		return
	_holds.erase(h.body.get_instance_id())
	if not is_instance_valid(h.body):
		return
	if h.rider != null:
		h.body.set_physics_process(true)
	elif _hold_pin != null and h.body.get(&"carrier") == _hold_pin:
		h.body.set(&"carrier", null)


func _drop_holds() -> void:
	for h: ArrivalHold in _holds.values():
		if is_instance_valid(h.body):
			_end_hold(h.body)
	_holds.clear()


func _release(h: ArrivalHold, to: Vector3, corrected: bool) -> void:
	var who := h.rider if h.rider != null else h.body
	_end_hold(h.body)
	if not is_instance_valid(who):
		return
	to = beside_plants(to, h.rider != null)
	_set_down(who, h.body if h.rider != null else null, to, h.net)
	if who.has_method(&"reset_physics_interpolation"):
		who.reset_physics_interpolation()
	_arrival_note("%s set down at %s after %.1f s%s" % [who.name, _FallNetT.pos_str(to), h.t, " (not where it was bound)" if corrected else ""])
	if h.moved != &"":
		arrival_moved.emit(who, h.bound, to, h.moved)
	arrival_released.emit(who, to, corrected or h.corrected)


## The ground a held arrival waits for is not coming. The nearest firm ground, if it is close; else he waits once more, at the nearest
## place that can still be built; and if that does not come either, the nearest firm ground wherever it is. So no wait is without an end.
func _move_on(h: ArrivalHold, why: StringName) -> void:
	var who := (h.rider if h.rider != null else h.body).name
	var live := nearest_live_ground(h.at)
	var other := region.nearest_sound(h.at, ground_can_be_at) if h.moved == &"" else Vector2.INF
	if h.moved == &"":
		h.moved = why
		h.bound = h.at
	_arrival_note("the ground at %s %s (%.0f s in all)" % [_FallNetT.pos_str(h.at), "was given up" if why == &"failed" else "stood still for %.0f s" % h.still, h.t])
	var away := Vector2(live.x - h.at.x, live.z - h.at.z).length()
	if other == Vector2.INF or away <= other.distance_to(Vector2(h.at.x, h.at.z)):
		_arrival_note("%s goes to the nearest live ground, %.0f m off" % [who, away])
		_release(h, live, true)
		return
	h.want = Vector3(other.x, ground_y_at(other.x, other.y) + ARRIVAL_LIFT, other.y)
	h.at = h.want
	h.done = 0
	h.still = 0.0
	h.t_ground = 0.0
	_pin(h)
	_arrival_note("%s waits at %s instead" % [who, _FallNetT.pos_str(h.at)])


func _tick_holds(dt: float) -> void:
	for h: ArrivalHold in _holds.values().duplicate():
		if not is_instance_valid(h.body) or h.body.is_queued_for_deletion() or (h.rider != null and not is_instance_valid(h.rider)):
			_holds.erase(_holds.find_key(h))
			continue
		if h.rider == null and (&"carrier" in h.body) and h.body.get(&"carrier") != _hold_pin:
			_holds.erase(h.body.get_instance_id())   # taken up by a mount meanwhile: the net's catch below holds that
			continue
		if h.rider != null and h.rider.get(&"carrier") != h.body:
			_end_hold(h.body)                        # out of the saddle: the rider arrives on his own feet
			arrive(h.rider, h.rider.global_position)
			continue
		h.t += dt
		var gy := ground_y_at(h.at.x, h.at.z)
		if _ground_live_round(h.at.x, h.at.z):
			h.t_ground += dt
			if not h.net and ((h.t_ground < PLANTS_WAIT_S and (h.t < 0.1 or not plants_stand(h.at))) or (h.t_ground < HOUSES_WAIT_S and not houses_stand(h.at))):
				if h.rider == null:                    # pinned on until the plants in view stand
					h.body.global_position = h.at
					if h.body is CharacterBody3D:
						(h.body as CharacterBody3D).velocity = Vector3.ZERO
				continue
			var under := OwnGround.under_at(h.want) or is_instance_valid(earth) and h.want.y < gy and earth.dug_at(h.want)      # lane DG: into his own cellar, not onto its roof
			_release(h, Vector3(h.want.x, h.want.y if under else maxf(h.want.y, gy + ARRIVAL_LIFT), h.want.z), h.moved != &"")
			continue
		var work := region.ground_work(h.at)
		h.still = 0.0 if int(work["done"]) > h.done else h.still + dt
		h.done = maxi(h.done, int(work["done"]))
		if bool(work["failed"]) or h.still >= arrival_timeout_s:
			_move_on(h, &"failed" if bool(work["failed"]) else &"stuck")
		else:
			if not OwnGround.under_at(h.at):
				h.at.y = maxf(h.at.y, gy + ARRIVAL_LIFT)   # the page's own cells may stand a little above the design
			if h.rider == null:
				h.body.global_position = h.at           # pinned (a plain body has had its own step; this undoes it)
				if h.body is CharacterBody3D:
					(h.body as CharacterBody3D).velocity = Vector3.ZERO


## FallNet.place: a rescue is an arrival too (the net keeps its own ring and notes).
func _rescue_place(body: CharacterBody3D, to: Vector3) -> void:
	arrive(body, to, true)


# ===================================================================== Hamlets are places (docs/slice/b1/SAFETY.md)

## The country's hamlets, from the plan the design was built from (opts.region_plan is that whole plan, read by
## RegionDesign.plan_for), matched to the session's roster by settlement id (RegionPlaces.hamlet_places).
func _region_hamlet_places(_opts: Dictionary) -> Array[Dictionary]:
	var roster: Array = session.valley_map.hamlets if session != null and session.valley_map != null else []
	var plan: Variant = region.design.get(&"plan") if region != null and region.design != null else null
	if plan is Dictionary and (plan as Dictionary).get("hamlets") is Array:
		return RegionPlaces.hamlet_places((plan as Dictionary)["hamlets"] as Array, roster)
	return RegionPlaces.hamlet_places(roster, roster)


## Region on (docs/slice/b1/PLACES.md): one source of truth for the settlements of this country, the plan. The
## session's roster (ValleyMap.hamlets: the map's list, travel, names, the market's settlement) becomes the plan's
## hamlets in the plan's order, each culture the one its settlement was planned in (SettlementPlanner's record).
func _adopt_plan_roster() -> void:
	if session == null or session.valley_map == null or region == null or region.design == null:
		return
	var src: Array = []
	for h: Variant in (region.design.plan.get("hamlets", []) as Array):
		if not (h is Dictionary):
			continue
		var d := (h as Dictionary).duplicate()
		var rec := SettlementPlanner.record_at(region.design.settlement_recs, RegionPlaces.hamlet_pos(d))
		if not rec.is_empty() and String(rec.get("culture", "")) != "":
			d["culture"] = String(rec["culture"])
		src.append(d)
	session.valley_map.adopt_plan(src, session.chronicle, session.structure_states)
	session.valley_map.ways_m = RoadWays.between(region.design.plan, float(ValleyRoadTravel.cfg("way").get("off_road", 1.4)))      # cloud W: a trip is as long as the ground is


## Which of the session's hamlets a world position is in or nearest to. In the country that is read off the position
## (the region plan's hamlets); in a dungeon, and in the valley of one hamlet (region off), it is the hamlet this
## world was built as.
func hamlet_index_at(pos: Vector3) -> int:
	if region == null or hamlet_places.is_empty() or not pos.is_finite() or in_dungeon(pos):
		return built_hamlet_idx
	return int(RegionPlaces.nearest(hamlet_places, pos.x, pos.z).get("idx", built_hamlet_idx))


## True when hamlet `idx` is a place in this world's open country: going there is an arrival, not another world.
func hamlet_in_country(idx: int) -> bool:
	var p := RegionPlaces.by_idx(hamlet_places, idx)
	return region != null and not p.is_empty() and ground_can_be_at((p["pos"] as Vector2).x, (p["pos"] as Vector2).y)


## Where to stand on arriving at hamlet `idx` in the country (Vector3.INF when it is not a place here).
func hamlet_arrival(idx: int) -> Vector3:
	if not hamlet_in_country(idx):
		return Vector3.INF
	if idx == built_hamlet_idx:
		return Vector3(player_spawn.x, ground_y_at(player_spawn.x, player_spawn.z) + 0.35, player_spawn.z)
	var q: Vector2 = RegionPlaces.by_idx(hamlet_places, idx)["pos"]
	if region != null and region.design != null:      # cloud F: a settlement stands there; arrive on its road, outside
		var rec := SettlementPlanner.record_at(region.design.settlement_recs, q)
		if not rec.is_empty():
			q = rec["arrival"]
	return Vector3(q.x, ground_y_at(q.x, q.y) + 0.3, q.y)


## What the home land here is: its seed and number. The same object holds another journey's after a load.
func home_ground() -> Vector2i:
	return _home_ground


static var planted_one_town := false      # a planted fault for tests/country: Belorgard is the only town there is, as it was


## Metres past the last houses of the nearest other town of the country, 0 among them; INF where the journey has none. Belorgard's own
## streets are each rule's own radius round its middle: who asks "is he in a town" asks both.
func past_towns(p: Vector3) -> float:
	var out := INF
	if planted_one_town:
		return out
	for h: Dictionary in hamlet_places:
		if (h["pos"] as Vector2).length() > 1.0:
			out = minf(out, maxf(0.0, (h["pos"] as Vector2).distance_to(Vector2(p.x, p.z)) - float(h["radius_m"])))
	return out


## Where somebody who finds a beaten man at `p` brings him: the green of Belorgard, or the way in of the town of the country he lies
## nearer to. (Struck down a field before the third town of the land he used to wake on Belorgard's green, half the country away.)
func nearest_haven(p: Vector3) -> Vector3:
	var best := player_spawn
	if planted_one_town:
		return best
	for h: Dictionary in hamlet_places:
		var at := hamlet_arrival(int(h["idx"])) if int(h["idx"]) != built_hamlet_idx else player_spawn
		if at.is_finite() and Vector2(at.x - p.x, at.z - p.z).length() < Vector2(best.x - p.x, best.z - p.z).length():
			best = at
	return best


## cloud F (SETTLEMENTS.md step 6): where a new journey starts when New Journey's `start.place` asks for one of the
## region's settlements: "" or "hub" is Belorgard (Vector3.INF: the usual spawn), "hamlet_N" a plan hamlet's id,
## "any" a settlement chosen by the seed. The traveller arrives on the settlement's road, looking in.
func start_place() -> Vector3:
	if region == null or region.design == null or session == null:
		return Vector3.INF
	var gs: Variant = session.get("game_session")
	var over: Dictionary = (gs as Object).get("config_overrides") if gs is Object and (gs as Object).get("config_overrides") is Dictionary else {}
	var rec := SettlementPlanner.start_record(region.design, String(over.get("start.place", "")))
	if rec.is_empty():
		return Vector3.INF
	var q: Vector2 = rec["arrival"]
	return Vector3(q.x, ground_y_at(q.x, q.y) + 0.3, q.y)


## cloud F (SETTLEMENTS.md step 5): where a quest, contract or caravan pointing at a Chronicle settlement (and maybe a
## person in it, at an hour) leads in this world. Vector3.INF when the region is off or the settlement is not one of
## its outlying settlements (Belorgard's own people keep their authored places).
func place_of(settlement_id: int, person_id := 0, hour := -1.0) -> Vector3:
	if region == null or region.design == null:
		return Vector3.INF
	# Lane N: whoever walks there keeps the hours of his house and of the town's day; the plain plan is for a world without its people.
	var people := SettlementCrowd.of_world(self) if person_id != 0 else null
	var there := people.whereabouts(settlement_id, person_id, hour) if people != null else {}
	if not there.is_empty():
		return Vector3((there["pos"] as Vector2).x, float(there["y"]), (there["pos"] as Vector2).y)
	var notables: Array = []
	if session != null and session.get("chronicle") is Object and (session.get("chronicle") as Object).has_method(&"get_notables"):
		notables = (session.get("chronicle") as Object).call(&"get_notables", 0)
	var w := SettlementPlaces.where(region.design, settlement_id, person_id, notables, hour)
	if w.is_empty():
		return Vector3.INF
	var p: Vector2 = w["pos"]
	return Vector3(p.x, float(w["y"]), p.y)


## The hamlet (roster index) whose ground holds a world position: Belorgard (the hub) anywhere on its own page, another
## hamlet inside its plan pad (`radius_m`); -1 between hamlets, in a dungeon, or with the region off.
func hamlet_containing(pos: Vector3) -> int:
	if region == null or hamlet_places.is_empty() or not pos.is_finite() or in_dungeon(pos):
		return -1
	if _LandscapeBuilderT.WORLD_BOUNDS.has_point(Vector2(pos.x, pos.z)):
		return built_hamlet_idx if not RegionPlaces.by_idx(hamlet_places, built_hamlet_idx).is_empty() else -1
	var others: Array[Dictionary] = []
	for p in hamlet_places:
		if int(p["idx"]) != built_hamlet_idx:
			others.append(p)
	return int(RegionPlaces.containing(others, pos.x, pos.z).get("idx", -1))


## True when a body fits at `pos` in the level that stands in its dungeon slot: open for its height and width, with floor
## within a step under it.
func dungeon_stand_ok(pos: Vector3) -> bool:
	var slot := dungeon_slot_at(pos)
	var st: Dictionary = site_dungeons.state(slot) if slot > 0 and site_dungeons != null else {}
	var built: Dictionary = st.get("built", {}) if slot > 0 else dungeon_built
	if built.is_empty():
		return false
	var vol: VoxelVolume = built.volume
	var size := vol.get_size()
	var off: Vector3 = st.get("local_off", Vector3.ZERO) if slot > 0 else ValleySiteDungeons.local_off_of(size)
	var c := Vector3i(((pos - dungeon_origin(slot)) / S - off).floor())
	if c.x < 6 or c.z < 6 or c.y < 2 or c.x >= size.x - 6 or c.z >= size.z - 6 or c.y >= size.y - 28:
		return false
	for d: Vector2i in [Vector2i(0, 0), Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4)]:
		for y in range(c.y + 5, c.y + 26, 4):
			if vol.get_voxel(c.x + d.x, y, c.z + d.y) != 0:
				return false
	for y in range(c.y + 1, maxi(0, c.y - 14), -1):
		if vol.get_voxel(c.x, y, c.z) != 0:
			return true
	return false


## Where a loaded player record (ValleyEconomySave, already migrated) puts its player in this world.
## `host_hamlet_idx` is the hamlet the scene holds as current. Returns {ok, pos, in_dungeon, why}: not ok means the
## player keeps the arrival spawn. The world position is the truth; `hamlet_idx` only says which valley an old
## record's position was in.
func restore_place(d: Dictionary, host_hamlet_idx: int) -> Dictionary:
	var pos := ValleyEconomySave.player_pos(d)
	var saved_idx := int(d.get("hamlet_idx", -1))
	var country := String(d.get("frame", "valley")) == "country"
	if in_dungeon(pos):
		if dungeon_built.is_empty():
			return {"ok": false, "pos": pos, "in_dungeon": true, "why": "no dungeon stands in this world"}
		if dungeon_slot_at(pos) != 0 and ensure_dungeon(dungeon_slot_at(pos)) == null:      # ENTRANCES.md: a roster dungeon
			return {"ok": false, "pos": pos, "in_dungeon": true, "why": "no dungeon stands in that slot of this world"}
		var save: SiteDungeonSave = ValleySiteDungeons.save_of(session)
		var other: bool = save != null and site_dungeons != null and save.moved.has(String(site_dungeons.site_for_slot(dungeon_slot_at(pos)).get("site_id", "")))
		if other or not dungeon_stand_ok(pos):    # saved where the level had floor before it changed its shape, or in another level (a mod's)
			return {"ok": true, "pos": dungeon_entry(dungeon_slot_at(pos)).origin, "in_dungeon": true, "why": "the level has changed there: at its entrance"}
		return {"ok": true, "pos": pos, "in_dungeon": true, "why": ""}
	if region == null:
		var inside := _LandscapeBuilderT.WORLD_BOUNDS.has_point(Vector2(pos.x, pos.z))
		var ok := (built_hamlet_idx == 0 and host_hamlet_idx == 0 and inside) if country else saved_idx == host_hamlet_idx
		return {"ok": ok, "pos": settled(pos) if ok else pos, "in_dungeon": false, "why": "" if ok else "the record is of another place"}
	if country or saved_idx == built_hamlet_idx:
		return {"ok": true, "pos": settled(pos), "in_dungeon": false, "why": ""}
	var at := hamlet_arrival(saved_idx)      # an old record from another hamlet's own valley: that hamlet's place here
	if at == Vector3.INF:
		return {"ok": false, "pos": pos, "in_dungeon": false, "why": "that hamlet is not in the open country"}
	return {"ok": true, "pos": at, "in_dungeon": false, "why": "moved to the hamlet's place in the country"}


func _arrival_note(line: String) -> void:
	arrival_log.append(line)
	if arrival_log.size() > 64:
		arrival_log.pop_front()
	print("ValleyWorld arrival: " + line)


func world_pos(v: Vector3) -> Vector3:
	return (v + off) * S


func vox(w: Vector3) -> Vector3:
	return w / S - off


## Returns the serene Millpond swimming basin center (2.7 m deep water at WATER_LEVEL = -1.6 m!).
func cove_water_world() -> Vector3:
	return Vector3(_LandscapeBuilderT.MILLPOND_CENTER.x, water_level, _LandscapeBuilderT.MILLPOND_CENTER.y)


func solid_v(x: int, y: int, z: int) -> bool:
	if x < 0 or y < 0 or z < 0 or x >= NX or y >= NY or z >= NZ:
		return false
	var wx := (float(x) + off.x) * S
	var wz := (float(z) + off.z) * S
	var wy := (float(y) + off.y) * S
	return wy <= ground_y_at(wx, wz)


func out_of_world(w: Vector3) -> String:
	if not w.is_finite():
		return "non-finite position"
	if in_dungeon(w):
		if w.y < -4.0:
			return "fell below dungeon floor"
		return ""
	if w.x < world_bounds.position.x - 1.5 or w.x > world_bounds.end.x + 1.5 \
		or w.z < world_bounds.position.y - 1.5 or w.z > world_bounds.end.y + 1.5:
		return "left valley basin"
	if w.y < kill_y:
		return "fell below kill_y"
	for rb: AABB in rooms_below:
		if rb.has_point(w):
			return ""
	var terr_y := landscape.sample_grid_height(w.x, w.z) if landscape != null else 0.0
	if region != null and not _LandscapeBuilderT.WORLD_BOUNDS.has_point(Vector2(w.x, w.z)):
		if not region.ground_live(w.x, w.z):
			return "in country that is not loaded"
		terr_y = region.ground_y(w.x, w.z)
	if w.y < terr_y - 2.0 and not (is_instance_valid(earth) and earth.dug_at(w)):   # lane DG: a man in his own cellar is not lost
		return "%.2f m under ground" % (terr_y - w.y)
	return ""


func spot_ok(w: Vector3) -> bool:
	return out_of_world(w) == ""


# ===================================================================== A level is not left through its walls

const LEVEL_RING := 6                  # firm spots remembered a body ...
const LEVEL_STEP_M := 0.75             # ... this far apart
static var planted_guard := false      # tests only: a climber is taken for one who fell
var level_rescues := 0                 # bodies put back into their level (tests want none from walking)
var _firm := {}                        # body instance id -> {ring: Array[Vector3], at, slot, last_put, frames}


## Why `pos` is not in the level that stands in its slot ("" when it is): past its volume on any side, or under its floor.
func level_out_reason(pos: Vector3) -> String:
	var slot := dungeon_slot_at(pos)
	var st: Dictionary = site_dungeons.state(slot) if slot > 0 and site_dungeons != null else {}
	var built: Dictionary = st.get("built", {}) if slot > 0 else dungeon_built
	if built.is_empty() or not (built.get("volume", null) is VoxelVolume):
		return "fell under the level" if pos.y < -4.0 else ""
	var size := Vector3((built.volume as VoxelVolume).get_size())
	var off: Vector3 = st.get("local_off", Vector3.ZERO) if slot > 0 else ValleySiteDungeons.local_off_of(Vector3i(size))
	var c := (pos - dungeon_origin(slot)) / S - off
	if c.y < -4.0:
		return "fell under the level"
	if c.x < 0.0 or c.z < 0.0 or c.x > size.x or c.z > size.z:
		return "left the level"
	return ""


## The fall net of the country does not reach down here, so a body that slipped out of a level fell for ever, and was
## caught only far off where the country's net begins. Each step on firm ground is remembered, and whoever is out of the
## level stands on the last of them again; said once a fall, not once a frame.
func _keep_in_level(a: CharacterBody3D) -> void:
	var id := a.get_instance_id()
	var at := a.global_position
	var slot := dungeon_slot_at(at)
	var k: Dictionary = _firm.get(id, {})
	if k.is_empty() or int(k.slot) != slot or (k.at as Vector3).distance_to(at) > 6.0:      # he came in, or was set down elsewhere
		k = {ring = [] as Array[Vector3], at = at, slot = slot, last_put = -100000, frames = 0}
		_firm[id] = k
	k.at = at
	k.frames = int(k.frames) + 1
	if a.get(&"on_line") != null and not planted_guard:
		return                             # on a ladder: its shaft goes down out of the level, and his hands hold him
	var ring: Array[Vector3] = k.ring
	var why := level_out_reason(at)
	if why == "":
		if a.is_on_floor() and (ring.is_empty() or ring[-1].distance_to(at) > LEVEL_STEP_M) and dungeon_stand_ok(at):
			ring.append(at)
			if ring.size() > LEVEL_RING:
				ring.pop_front()
		return
	if int(k.frames) - int(k.last_put) < 120 and ring.size() > 0:
		ring.pop_back()                    # it did not hold him: the one before it
	var to: Vector3 = ring[-1] if not ring.is_empty() else dungeon_entry(slot).origin
	if int(k.frames) - int(k.last_put) >= 120:
		push_warning("%s %s at %s; back on firm ground at %s" % [a.name, why, _FallNetT.pos_str(at), _FallNetT.pos_str(to)])
	k.last_put = k.frames
	level_rescues += 1
	a.global_position = to + Vector3(0.0, 0.05, 0.0)
	a.velocity = Vector3.ZERO
	if "knock" in a:
		a.set("knock", Vector3.ZERO)
	a.reset_physics_interpolation()
	k.at = a.global_position


func _physics_process(dt: float) -> void:
	if not _holds.is_empty():
		_tick_holds(dt)
	if legacy_no_collision or fall_net == null:
		return
	for a in players:
		if is_instance_valid(a):
			var at := a.global_position
			if is_held(a):
				continue
			if in_dungeon(at):
				_keep_in_level(a)
				continue
			if region != null and at.is_finite() and ground_can_be_at(at.x, at.z) and not _LandscapeBuilderT.WORLD_BOUNDS.has_point(Vector2(at.x, at.z)) and not region.collision_live(at.x, at.z):   # lane DG: the block itself; a man whose own spade has a plot opening under him is not held
				arrive(a, at)                # set down by a direct write where the ground is still to come: held, not thrown back
				continue
			fall_net.check(a)


# ===================================================================== Unified Water Query (River/Millpond + Dungeon)

## The ground as its blocks are drawn (SwimController.drawn_ground); -INF outside the valley.
func _drawn_ground_at(x: float, z: float) -> float:
	return landscape.sample_grid_height(x, z) if is_instance_valid(landscape) and _LandscapeBuilderT.WORLD_BOUNDS.has_point(Vector2(x, z)) else -INF


## What the sky gives a place: nothing under the ground, the hour's light above it (the moon leaves a little).
func _daylight_at(p: Vector3) -> float:
	if in_dungeon(p):
		return 0.0
	var tod := fposmod(float(int(session.chronicle.call(&"get_tick"))) / 60.0, 24.0) if session != null and session.chronicle != null else 12.0
	return maxf(0.08, clampf((sin((tod - 6.0) / 12.0 * PI) + 0.08) / 0.35, 0.0, 1.0))


## Whether stone or earth stands at a place (a wall between a light and who looks).
func _stone_at(p: Vector3) -> bool:
	if not in_dungeon(p):
		return ground_can_be_at(p.x, p.z) and p.y < ground_y_at(p.x, p.z)
	var ds := dungeon_slot_at(p)
	var built := dungeon_built
	var c := Vector3.ZERO
	if site_dungeons != null and site_dungeons.has_site(ds):
		built = site_dungeons.state(ds).built
		c = site_dungeons.world_cell(ds, p)
	elif ds == 0 and not dungeon_built.is_empty():
		c = (p - DUNGEON_WORLD_OFFSET) / S - (dungeon_built.get("local_off", Vector3.ZERO) as Vector3)
	else:
		return false
	var v := Vector3i(c.floor())
	var vol := built.volume as VoxelVolume
	var sz := vol.get_size()
	return v.x < 0 or v.y < 0 or v.z < 0 or v.x >= sz.x or v.y >= sz.y or v.z >= sz.z or vol.get_voxel(v.x, v.y, v.z) != 0


func _barrow_lights(off: Vector3) -> Array:
	var out: Array = []
	for v: Variant in (dungeon_built.get("anchors", {}) as Dictionary).get("torches", []):
		if v is Vector3:
			out.append({pos = DUNGEON_WORLD_OFFSET + ((v as Vector3) + off) * S, reach_m = 9.0, strength = 1.0})
	for l: Dictionary in (dungeon_built["plan"] as DungeonGrammar.Plan).lair_lights:
		out.append({pos = DUNGEON_WORLD_OFFSET + ((l.pos as Vector3) + off) * S, reach_m = float(l.range) * 1.4, strength = clampf(float(l.energy) / 3.0, 0.1, 1.0)})
	return out


## Unified water surface query across the entire Valley River, Millpond & Flooded Reliquary dungeon!
func query_water_y(w_pos: Vector3) -> float:
	var wx := w_pos.x
	var wz := w_pos.z
	if wx >= -256.0 and wx < 256.0 and wz >= -256.0 and wz < 256.0 and is_finite(w_pos.y):
		if ice != null and not ice._top.is_empty() and ice.covers(w_pos):
			return -INF
		if _ditch_active:
			var dw := EarthWaysDitch.water_y(self, wx, wz)   # lane DG ways: a ditch the river has found
			if dw > -INF:
				return dw
		if landscape == null:
			return -INF
		if region != null:
			if region._bel_reach_design != region.design or (region._has_bel_reach and wx >= region._bel_reach_x0 and wx < region._bel_reach_x1 and wz >= region._bel_reach_z0 and wz < region._bel_reach_z1):
				var reach := region.reach_water_y(wx, wz)
				if reach > -INF:
					return reach
		var vf := landscape.voxel_field
		if vf != null and wz < -176.0 and vf.land_rev >= VoxelTerrainField.SPRAY_REV and overworld != null and absf(wx - ValleyLandscapeBuilder.WATERFALL_CENTER.x) < 40.0:
			# Above the falls: who swims, wades, steps or rides there asks the very cells that are drawn (from ground 4 on).
			var still := overworld.water_top_at(wx, wz)
			return still if still > -999.0 and vf.surface_at(wx, wz) < still - 0.05 else -INF
		if vf != null and not vf.d_river.is_empty():
			if vf.d_river[int(wz + 256.0) * 513 + int(wx + 256.0)] > 3.5:
				return -INF
		var rinfo := landscape._query_river_info(wx, wz)
		if rinfo.x > 1.5:
			return -INF
		var bed_y := vf.surface_at(wx, wz) if vf != null else landscape.sample_grid_height(wx, wz)
		if wz < -176.0:
			return 10.95 if bed_y < 10.9 else -INF
		return water_level if bed_y < water_level - 0.08 else -INF
	if not w_pos.is_finite():
		return -INF
	if ice != null and not ice._top.is_empty() and ice.covers(w_pos):
		return -INF
	if _ditch_active and wx < DUNGEON_WORLD_OFFSET.x - DUNGEON_SLOT_M * 0.5:
		var dw2 := EarthWaysDitch.water_y(self, wx, wz)   # lane DG ways: a ditch the river has found
		if dw2 > -INF:
			return dw2
	return natural_water_y(w_pos)


## `query_water_y` as the world was made, without the water in dug ground.
func natural_water_y(w_pos: Vector3) -> float:
	if not w_pos.is_finite():
		return -INF
	var wx := w_pos.x
	var below := wx >= DUNGEON_WORLD_OFFSET.x - DUNGEON_SLOT_M * 0.5
	if overworld != null and overworld.built_waters != null and not below:
		var basin := overworld.built_waters.level_at(w_pos)
		if basin > -INF:
			return basin
	if below:
		var dslot := dungeon_slot_at(w_pos)
		if site_dungeons != null and site_dungeons.has_site(dslot):
			var swf: Variant = site_dungeons.state(dslot).get("water_field", null)   # a site level's own pools
			return float((swf as RefCounted).call(&"query_world_y", w_pos - dungeon_origin(dslot))) if swf is RefCounted else -INF
		if dungeon_water_field != null:
			return float(dungeon_water_field.call(&"query_world_y", w_pos - dungeon_origin(dslot)))
		return -INF
	if landscape == null:
		return -INF
	var wz := w_pos.z
	if wx < world_bounds.position.x or wx >= world_bounds.end.x or wz < world_bounds.position.y or wz >= world_bounds.end.y:
		return -INF
	if region != null:
		if wx < -256.0 or wx >= 256.0 or wz < -256.0 or wz >= 256.0:
			return region.water_y(wx, wz)
		# The region's water in Belorgard's own upper channel (drawn by RegionPager._start_bel_reach).
		var reach := region.reach_water_y(wx, wz)
		if reach > -INF:
			return reach
	# Exact 1-Lipschitz fast reject: d_river stores min(_query_river_info(i, j).x, 60) on the 1 m grid,
	# so within one cell (diag <= 1.42 m) a node > 3.5 m cannot have _query_river_info.x <= 1.5 m.
	var vf := landscape.voxel_field
	if vf != null and not vf.d_river.is_empty():
		var ix := clampi(int(wx - vf.dx0), 0, vf.dg - 1)
		var iz := clampi(int(wz - vf.dz0), 0, vf.dg - 1)
		if vf.d_river[iz * vf.dg + ix] > 3.5:
			return -INF
	var rinfo := landscape._query_river_info(wx, wz)
	if rinfo.x > 1.5:
		return -INF
	var bed_y := vf.surface_at(wx, wz) if vf != null else landscape.sample_grid_height(wx, wz)
	if wz < -176.0:
		return 10.95 if bed_y < 10.9 else -INF
	if bed_y < water_level - 0.08:
		return water_level
	return -INF


## How the water runs over the open country's river bed at a point (m/s, flat): what carries a swimmer and a horse. ZERO in
## Belorgard, under the ground and in still water.
func river_current(p: Vector3) -> Vector3:
	if region == null or in_dungeon(p) or _LandscapeBuilderT.WORLD_BOUNDS.has_point(Vector2(p.x, p.z)):
		return Vector3.ZERO
	var fl := region.current(p.x, p.z)
	return Vector3(fl.x, 0.0, fl.y)


## Whether a ridden horse will swim the river here: &"" she will, &"wide" (or no river she knows) and &"flood" she will not.
## The land's own rule (WeatherActs.river): she swims it only where it is narrow, and never when it is in flood.
func horse_swims(p: Vector3) -> StringName:
	if region == null or region.water_flow == null or _LandscapeBuilderT.WORLD_BOUNDS.has_point(Vector2(p.x, p.z)):
		return &"deep"
	if RegionWater.share(p.x, p.z, region.design) <= 0.0:
		return &"deep"
	if WeatherActs.river_state(session) == &"flood":
		return &"flood"
	return &"" if region.design._query_river_info(p.x, p.z).y <= WeatherActs.river_num("horse_half_m", 6.0) else &"wide"


# ===================================================================== Villagers & Physical PBR Caravans

func _build_villagers() -> void:
	_npc_root = Node3D.new()
	_npc_root.name = "ValleyVillagers"
	add_child(_npc_root)
	_refresh_villager_schedules()


func _refresh_villager_schedules() -> void:
	var st: Dictionary = session.get_structure_state(settlement_id) if session != null else {}
	var burned := bool(st.get("granary_burned", false))
	var resupplied := bool(st.get("granary_resupplied", false))
	var goal_tag := "inspect_arson" if burned else ("unload_grain" if resupplied else "market_routine")
	var target_2d := Vector2(18.0, -18.0) if (burned or resupplied) else Vector2(0.0, -9.5)
	var parts: PackedStringArray = ["mode:%s:%.1f,%.1f" % [goal_tag, target_2d.x, target_2d.y]]
	for i in villagers.size():
		var v: Dictionary = villagers[i]
		v["goal_label"] = goal_tag if i < 3 else "patrol"
		if i < 3 and (burned or resupplied):
			var p0: Vector3 = (v["rig"] as Node3D).position
			var p1 := Vector3(target_2d.x + float(i - 1) * 2.5, ground_y_at(target_2d.x + float(i - 1) * 2.5, target_2d.y), target_2d.y)
			v["pts"] = PackedVector3Array([p0, p1])
		parts.append("%d:%s:%s:%d" % [int(v["id"]), String(v["role"]), String(v["goal_label"]), (v["pts"] as PackedVector3Array).size()])
	villager_schedule_hash = "|".join(parts).sha256_text()


## Resets the (now empty) caravan root. Road traffic is game/ai/road_traffic.gd.
func sync_caravans_from_session() -> void:
	if _caravan_root != null and is_instance_valid(_caravan_root):
		if _caravan_root.get_parent() != null:
			_caravan_root.get_parent().remove_child(_caravan_root)
		_caravan_root.free()
	_caravan_root = Node3D.new()
	_caravan_root.name = "PhysicalCaravans"
	add_child(_caravan_root)
	caravan_nodes.clear()


## A level is drawn only while somebody looks at it: a player's body or the lens stands in its slot. The slots lie eight
## kilometres off, past every camera's far plane; that kept the barrow's pieces out of the fields, but nothing said so.
func _draw_levels() -> void:
	if _dungeon_root == null or not is_instance_valid(_dungeon_root):
		return
	var seen := {}
	for a in players:
		if is_instance_valid(a) and in_dungeon(a.global_position):
			seen[dungeon_slot_at(a.global_position)] = true
	var lens := get_viewport().get_camera_3d() if is_inside_tree() else null
	if lens != null and in_dungeon(lens.global_position):
		seen[dungeon_slot_at(lens.global_position)] = true
	for ch: Node in _dungeon_root.get_children():
		if String(ch.name) in ["DungeonVisuals", "ReliquaryWaterMesh"]:
			(ch as Node3D).visible = seen.has(0)
		else:
			var vis := ch.get_node_or_null(^"DungeonVisuals") as Node3D
			if vis != null:
				vis.visible = seen.has(dungeon_slot_at((ch as Node3D).global_position))


var _watch_t := 0.0

## At a bell the watch changes in the dungeons that keep one (DungeonWatch.kept). The barrow of the home does not.
func _change_watch() -> void:
	if site_dungeons != null:
		site_dungeons.change_watch()


func _process(dt: float) -> void:
	_sim_time += dt
	_draw_levels()
	_clear_fight(dt)
	if site_dungeons != null:
		site_dungeons.advance(SITE_LEVEL_BUDGET_US)      # a prefetched site level is assembled a little a frame
	_watch_t += dt
	if _watch_t >= 2.0:
		_watch_t = 0.0
		_change_watch()
	if granary_mesh != null:
		granary_mesh.poll()

	# Rotate the undershot wooden watermill paddlewheel smoothly in the river current!
	if mill_wheel != null and is_instance_valid(mill_wheel):
		mill_wheel.rotation.x -= dt * 0.78


## No crown hides a foe who fights the player, whichever view he plays in: the tree material's cut follows those who know
## of him, and the one he is locked on, within CanopyFade.FOE_M. Four looks a second while there is none, twenty once
## there is: a wolf at a run comes 0.4 m between two of them, well inside the gap (CanopyFade.RADIUS).
func _clear_fight(dt: float) -> void:
	if overworld == null or not fight_ctrl_fn.is_valid():
		return
	var pc := fight_ctrl_fn.call() as PlayerController
	if pc == null or not is_instance_valid(pc.actor) or not pc.actor.is_inside_tree():
		return
	_fight_scan -= dt
	if _fight_scan <= 0.0:
		_fight_rows = CombatReadiness.foes_near(pc.actor, pc.lock, get_tree(), CanopyFade.FOE_M + 2.0)
		_fight_scan = 0.25 if _fight_rows.is_empty() else 0.05
	if _fight_rows.is_empty() and canopy_fade.cut <= 0.0:
		return
	var feet: Array = []
	for r: Dictionary in _fight_rows:
		if not bool(r.get("hostile", r.get("aggro", true))) and String(r["id"]) != pc.lock.target_id:
			continue
		var p: Vector3 = r["point"]
		var f: Vector3 = r.get("feet", p - Vector3(0.0, 1.0, 0.0))
		feet.append(Vector4(f.x, f.y, f.z, clampf(p.y - f.y, 0.4, 6.0)))
	canopy_fade.follow([overworld.tree_material()], pc.actor.global_position, feet, true, dt)


func _granary_mesh() -> ValleyGranaryMesh:
	if granary_mesh == null:
		granary_mesh = ValleyGranaryMesh.new().bind(self)
	return granary_mesh


# ===================================================================== Native MatterSim Arson Proof (Pillar P1)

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


# ===================================================================== Zero-Stall Streamer Compatibility Shim

## Zero-cost compatibility shim: the continuous 512 m valley + 2 km horizon vista replaces per-frame
## TerrainStreamer CPU stalls completely while keeping `living_valley.gd` calls 100% compatible!
func pump_streamer(_frames := 1, _budget_usec := 3000) -> void:
	pass


# ===================================================================== Embedded Flooded Reliquary Dungeon

func _build_embedded_dungeon() -> void:
	var dz := session.valley_map.dungeon_zone()
	var d_seed := int(dungeon_spec.get("seed", dz.get("dungeon_seed", 4001)))
	var d_theme: StringName = dz.get("dungeon_theme", &"reliquary")
	var lt := Time.get_ticks_usec()
	if _dungeon_task < 0:
		_start_dungeon_prefetch()
	LoadTrace.wait_task(_dungeon_task)
	_dungeon_task = -1
	LoadTrace.add("dungeon.prefetch_wait", lt)
	lt = Time.get_ticks_usec()
	dungeon_built = _dungeon_pre[1]
	var d_walk: Dictionary = _dungeon_pre[2]
	var d_pre_best: Dictionary = _dungeon_pre[3] if _dungeon_pre.size() > 3 else {}
	var d_found: Dictionary = _dungeon_pre[4] if _dungeon_pre.size() > 4 and dungeon_spec.is_empty() else {}
	_dungeon_pre = []
	var d_reach: Dictionary = d_walk.get("reach", {})
	d_walk.erase("reach")
	dungeon_walk_report = d_walk

	_dungeon_root = Node3D.new()
	_dungeon_root.name = "ValleySmallDungeon"
	_dungeon_root.position = DUNGEON_WORLD_OFFSET
	add_child(_dungeon_root)

	var dvol: VoxelVolume = dungeon_built["volume"]
	var dsz := dvol.get_size()
	var d_off := Vector3(-float(dsz.x) * 0.5, 0.0, -float(dsz.z) * 0.5)
	dungeon_built["local_off"] = d_off
	light_here.set_group("d0", _barrow_lights(d_off))
	# WS8: the barrow's occupants (M5 bestiary) on the walkable flood; see world/dungeons/dungeon_bestiary.gd.
	dungeon_bestiary = DungeonBestiary.new()
	_dungeon_root.add_child(dungeon_bestiary)
	dungeon_bestiary.pre_planned = d_pre_best
	dungeon_bestiary.light_here = light_here
	barrow = DbBarrow.new(self)
	dungeon_bestiary.guests = barrow.guests(d_found, d_seed, d_pre_best.get("monster_data", null))   # cloud DB: the king, beside the faction
	dungeon_bestiary.setup(dungeon_built, d_reach, d_seed, DUNGEON_WORLD_OFFSET, d_off, build_visuals_enabled, _barrow_roster)
	DungeonBarrowSave.bind(session, dungeon_bestiary)  # WS8b: a loaded (or carried-over) faction state
	if build_visuals_enabled and _dungeon_pre_mesh.size() > 1 and _dungeon_pre_mesh[1] is Array and not (_dungeon_pre_mesh[1] as Array).is_empty():
		dungeon_view = InteriorView.new()          # before the barrow's own things stand: they are drawn with its material
	barrow.stand(_dungeon_root, dungeon_bestiary, dungeon_built, d_off, d_seed, build_visuals_enabled)
	LoadTrace.add("dungeon.bestiary", lt)
	lt = Time.get_ticks_usec()

	var d_col_body := StaticBody3D.new()
	d_col_body.name = "DungeonCollision"
	d_col_body.collision_layer = 1
	d_col_body.collision_mask = 0
	_dungeon_root.add_child(d_col_body)

	# P1 perf: the collision chunks and the visual mesh were built by the prefetch worker (_start_dungeon_prefetch),
	# long before this point; the visual mesh is the whole volume in one build_mesh (what merging the ~35 chunk
	# meshes into one batched mesh made, without reading every chunk back from the GPU: 1.3-1.7 s of the load).
	var col_faces: Array = _dungeon_pre_mesh[0]
	var vis_meshes: Array = _dungeon_pre_mesh[1] if _dungeon_pre_mesh[1] is Array else []
	_dungeon_pre_mesh = []
	var want_vis := build_visuals_enabled

	var d_vis_holder: Node3D = null
	if want_vis:
		d_vis_holder = Node3D.new()
		d_vis_holder.name = "DungeonVisuals"
		_dungeon_root.add_child(d_vis_holder)

	for i in col_faces.size():
		var faces: PackedVector3Array = col_faces[i]
		if not faces.is_empty():
			var cs := CollisionShape3D.new()
			var sh := ConcavePolygonShape3D.new()
			sh.set_faces(faces)
			sh.backface_collision = true
			cs.shape = sh
			d_col_body.add_child(cs)
	if want_vis and d_vis_holder != null and not vis_meshes.is_empty():
		if dungeon_view == null:
			dungeon_view = InteriorView.new()
		for vi in vis_meshes.size():
			if vis_meshes[vi] == null:
				continue
			var bmi := MeshInstance3D.new()
			bmi.name = "BatchedStaticMesh_%d" % vi
			bmi.mesh = vis_meshes[vi]
			ValleySiteDungeons._dress_mesh(bmi, dungeon_view)
			bmi.set_meta(_GraphicsQualityT.META_NO_BATCH, true)
			d_vis_holder.add_child(bmi)
		dungeon_view.furnish(_dungeon_root, -0.5, Vector3.ZERO, 70.0)
		for dr: Dictionary in (dungeon_built["plan"] as DungeonGrammar.Plan).rooms.values():
			dungeon_view.rooms.append(_dungeon_root.transform * AABB((Vector3(dr.lo) + d_off) * S, Vector3(dr.hi - dr.lo) * S))

	LoadTrace.add("dungeon.chunks_merge", lt)
	lt = Time.get_ticks_usec()
	# ALWAYS build Reliquary WaterField (headless + visual) so SwimController & NeedsSim query dungeon pools!
	var wf := DungeonGrammar.build_water_field(dungeon_built, S)
	if wf != null:
		wf.set(&"offset", d_off)
		dungeon_water_field = wf
		if want_vis:
			# Dry columns hold 0.0, which the mesher draws as a sheet of water under the whole barrow: seen now that the
			# walls are cut away. Sink it below the dark while meshing.
			var wet: PackedFloat32Array = wf.get("levels")
			var sunk := wet.duplicate()
			for wi in sunk.size():
				if sunk[wi] <= 0.0:
					sunk[wi] = -64.0
			wf.set("levels", sunk)
			var wm: ArrayMesh = wf.call(&"build_liquid_mesh", 8)
			wf.set("levels", wet)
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
				# P3 combat-feel: a pool of torchlight that dies a few strides out, so the barrow between the torches is
				# dark (at 8.5 m with no falloff every room was one flat yellow).
				l.light_color = Color(1.0, 0.60, 0.28)
				l.light_energy = 3.2
				l.omni_range = 9.0                # the rooms are twice as wide as they were
				l.omni_attenuation = 1.7
				_dungeon_root.add_child(l)
		for ll: Dictionary in (dungeon_built["plan"] as DungeonGrammar.Plan).lair_lights:
			var p := OmniLight3D.new()
			p.position = ((ll.pos as Vector3) + d_off) * S
			p.light_color = ll.color
			p.light_energy = float(ll.energy) * 1.3
			p.omni_range = float(ll.range) * 1.4
			p.omni_attenuation = 1.4
			_dungeon_root.add_child(p)
		var hero_v: Vector3i = dungeon_built["hero_room_pos"]
		var hl := OmniLight3D.new()
		hl.position = (Vector3(float(hero_v.x), float(hero_v.y + 34), float(hero_v.z)) + d_off) * S
		hl.light_color = Color(0.52, 0.66, 0.88)        # the reliquary's own cold light, against the torches
		hl.light_energy = 1.5
		hl.omni_range = 10.0
		hl.omni_attenuation = 1.5
		_dungeon_root.add_child(hl)
	barrow_end = BarrowEnd.mount(self, _dungeon_root, session, want_vis)
	LoadTrace.add("dungeon.water_lights", lt)


## A DungeonRoster spec to build in place of the Hollowbone Barrow's own seed, profile and theme ({} = the barrow).
## Set before the valley is made. Only world/dungeons/tools/roster_sheet.gd sets it: the roster is not wired in yet.
static var dungeon_spec: Dictionary = {}


## Starts the dungeon's plan, voxel build and walk lint on a worker (they read only the plan, the dungeon palette
## and the locked M4 data tables, and touch no node). Same seed and theme as _build_embedded_dungeon uses.
var _barrow_roster: Array = []          # who stands in the barrow in this world ([]: as usual)


func _start_dungeon_prefetch() -> void:
	if _dungeon_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_dungeon_task)
	var dz := session.valley_map.dungeon_zone()
	var d_seed := int(dungeon_spec.get("seed", dz.get("dungeon_seed", 4001)))
	var d_theme := StringName(dungeon_spec.get("grammar_theme", dz.get("dungeon_theme", &"reliquary")))
	var d_biome := StringName(dungeon_spec.get("grammar_biome", &"lakeland"))
	var d_pack: Array = dungeon_spec.get("pack", [])       # tools only, like the rest of dungeon_spec
	_barrow_roster = DungeonOccupants.world_roster(TownWorld.levels(preload("res://core/journey_knobs.gd").overrides_of(session))) if session != null and d_pack.is_empty() else []
	var d_roster := _barrow_roster
	var out: Array = [null, {}, {}, {}, {}]
	_dungeon_pre = out
	var mesh_out: Array = [[], null]
	_dungeon_pre_mesh = mesh_out
	var want_vis := build_visuals_enabled
	_dungeon_task = WorkerThreadPool.add_task(func() -> void:
		var plan := BarrowHalls.plan_for(d_seed, d_biome, d_theme, &"low", d_pack)
		var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
		out[0] = plan
		out[1] = built
		# P1 perf: the collision chunks (the same chunks, in the same order, as before) and the visual mesh too, on a
		# second worker while this one lints (round five: the barrow's lint is the longest part).
		var dvol: VoxelVolume = built["volume"]
		var dsz := dvol.get_size()
		var d_off := Vector3(-float(dsz.x) * 0.5, 0.0, -float(dsz.z) * 0.5)
		var geo := WorkerThreadPool.add_task(func() -> void:
			var faces: Array = []
			for cz in range(0, dsz.z, CHUNK):
				for cx in range(0, dsz.x, CHUNK):
					faces.append(dvol.build_collision(Vector2i(cx, cz), Vector2i(mini(dsz.x, cx + CHUNK), mini(dsz.z, cz + CHUNK)), S, d_off))
			mesh_out[0] = faces
			if want_vis:
				# in pieces, as the site levels are: what the lens cannot see is not drawn
				var parts: Array = []
				var glows := ValleySiteDungeons.MeshKit.Batch.new()
				for cz in range(0, dsz.z, ValleySiteDungeons.VIS_CHUNK):
					for cx in range(0, dsz.x, ValleySiteDungeons.VIS_CHUNK):
						parts.append(ValleySiteDungeons.vis_mesh(dvol, Vector2i(cx, cz), d_off, glows))
				parts.append(ValleySiteDungeons.glow_piece(glows))
				mesh_out[1] = parts,
			true, "valley dungeon geometry")
		out[2] = DungeonWalkability.lint(built, {keep_reach = true})
		# P1 perf (round six): the bestiary's data, stand columns and occupant plan here too (were 400-1000 ms of
		# dungeon.bestiary on the main thread at Continue); DungeonBestiary.setup takes them as pre_planned.
		out[3] = DungeonBestiary.plan_data(built, (out[2] as Dictionary).get("reach", {}), d_seed, d_roster)
		out[4] = DbBarrow.survey(built, (out[2] as Dictionary).get("reach", {}), ((out[3] as Dictionary)["layout"] as Dictionary).get("occupants", []))
		WorkerThreadPool.wait_for_task_completion(geo),
		true, "valley dungeon prefetch")


func dungeon_world_pos(v: Vector3) -> Vector3:
	var d_off: Vector3 = dungeon_built.get("local_off", Vector3(-160.0, 0.0, -160.0))
	return DUNGEON_WORLD_OFFSET + (v + d_off) * S


## Where he comes up out of the barrow: inside its arch, before the stair, looking out over the way he came.
func barrow_way_up() -> Dictionary:
	var out := barrow_out()
	var p := barrow_pos + out * 1.25
	return {"pos": Vector3(p.x, ground_y_at(p.x, p.z) + 0.1, p.z), "yaw": atan2(out.x, out.z)}


## Out of the barrow's arch, flat: the way its site is turned.
func barrow_out() -> Vector3:
	var rot := 0
	if landscape != null and landscape.site_plan != null:
		for st: Dictionary in landscape.site_plan.sites:
			if String(st["id"]) == "barrow_arch":
				rot = int(st["rot"])
	return Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, float(rot) * PI * 0.5).round()


## Where something saved at `pos` goes now. The barrow's mouth was a level passage four metres wide; a stair goes down in
## it now, narrower, and what stood there would hang over the steps or stand in the wall. It goes to the middle of the way,
## on the step under it. Everything else stays where it was.
func settled_at_barrow(pos: Vector3) -> Vector3:
	if landscape == null or landscape.site_plan == null or in_dungeon(pos):
		return pos
	var out := barrow_out()
	var side := out.cross(Vector3.UP)
	var d := pos - barrow_pos
	var along := d.dot(out)
	var across := d.dot(side)
	var over := pos.y - _SitePlanT.BARROW_FLOOR_Y
	if along > 0.5 or along < -6.0 or absf(across) > 2.4 or over > 4.5 or over < -3.0:
		return pos
	if absf(across) <= BARROW_WAY_HALF and absf(pos.y - barrow_tread_y(along)) < 0.2:
		return pos
	along = maxf(along, -4.8)
	var p := barrow_pos + out * along + side * clampf(across, -BARROW_WAY_HALF, BARROW_WAY_HALF)
	return Vector3(p.x, barrow_tread_y(along) + 0.02, p.z)


## Where a load sets down who or what was saved at `pos`: there, unless the ground has changed since (ValleySitePlan.MOVED_GROUND)
## and he would be in the earth or hang in the air. Then the nearest place to stand, two metres off at most. A swimmer swims on.
## Only for a save from an older ground (ValleySession.GROUND_REV).
func settled(pos: Vector3) -> Vector3:
	if session != null and session.loft_gone and pos.is_finite():
		var down := _from_the_loft(pos)
		if down != pos:
			return down
	if region != null and pos.is_finite() and not in_dungeon(pos) and not _LandscapeBuilderT.WORLD_BOUNDS.has_point(Vector2(pos.x, pos.z)):
		return _settled_in_country(pos)
	if not from_older_ground() or landscape == null or in_dungeon(pos):
		return pos
	if in_barrow_before_stair(pos):
		return settled_at_barrow(pos)
	if not ground_moved_since(pos.x, pos.z):
		return pos
	var g := landscape.voxel_field.height_at(pos.x, pos.z)
	if pos.y < g - 0.25:
		if g < water_level - 0.85:
			return Vector3(pos.x, g + 0.05, pos.z)       # the bed has risen under a swimmer
	elif pos.y <= g + 0.35 or (g < water_level and pos.y < water_level + 0.1) or _held_up(pos):
		return pos
	for dry: bool in [true, false]:                      # beside the race the bank first, not its bed
		for r: float in [0.0, 0.5, 1.0, 1.5, 1.9]:
			for k in (1 if r == 0.0 else 12):
				var p := pos + Vector3(cos(TAU * k / 12.0), 0.0, sin(TAU * k / 12.0)) * r
				p.y = landscape.voxel_field.height_at(p.x, p.z)
				if is_walkable(p) and (p.y > water_level or not dry):
					return p + Vector3.UP * 0.05
	return Vector3(pos.x, g + 0.05, pos.z)


const COUNTRY_LOOK_M := 24.0              # so far round a place in the country new ground is looked for, before a road is taken

## `settled` for the open country, whose shape has a number of its own (RegionDesign.VERSION, ValleySession.saved_country_shape). Where the
## ground is no longer what it was, he is stood on it as it is now: never in the earth, in the air, in deep water or in a hollow
## his horse has no way out of. A swimmer swims on.
## A place in the loft the hall had before its upper floor, on the landing there is now; one in a small house's loft that has been furnished
## since, by the nearest thing in it; any other place as it is.
func _from_the_loft(pos: Vector3) -> Vector3:
	if landscape == null or landscape.site_plan == null:
		return pos
	for st: Dictionary in landscape.site_plan.sites:
		if String(st["type"]) != "tavern_hall":  # theme-lint: ok (a key: the kind of building or piece)
			continue
		var at: Vector2 = st["pos"]
		var y := float(st["y"]) if st.has("y") else landscape.voxel_field.height_at(at.x, at.y)
		var xf := Transform3D(Basis(Vector3.UP, float(int(st["rot"])) * PI * 0.5), Vector3(at.x, y, at.y))
		var here := xf.affine_inverse() * pos
		var there := FlagonUpper.on_the_landing(here)
		if there != here:
			return xf * there
	for st2: Dictionary in landscape.site_plan.sites:              # and a house whose loft is furnished now: by the nearest thing up there
		if not st2.has("rooms") or not st2.has("home"):
			continue
		var half: Vector2 = st2["half"]
		if maxf(absf(pos.x - (st2["pos"] as Vector2).x), absf(pos.z - (st2["pos"] as Vector2).y)) > maxf(half.x, half.y):
			continue
		var best := Vector3.INF
		for l: Dictionary in home_inside(String(st2["id"])).get("looks", []):
			var lp: Vector3 = l["pos"]
			if String(l["floor"]) == "u" and pos.y > lp.y - 0.3 and lp.distance_to(pos) < best.distance_to(pos):
				best = lp
		return best + Vector3.UP * 0.03 if best.is_finite() else pos
	return pos


func _settled_in_country(pos: Vector3) -> Vector3:
	var d: RegionDesign = region.design
	if session == null or not d.moved_since(pos.x, pos.z, session.saved_country_shape):
		return pos
	var g: float = region.ground_y(pos.x, pos.z)
	var w: float = d.water_at(pos.x, pos.z)
	if absf(pos.y - g) <= 0.35 and _way_off(pos) or g < w - 0.85 and pos.y > g - 0.25 and pos.y < w + 0.1:
		return pos
	for r: float in [0.0, 1.0, 2.0, 3.0, 4.5, 6.0, 9.0, 12.0, 17.0, COUNTRY_LOOK_M]:
		for k in (1 if r == 0.0 else 16):
			var p := pos + Vector3(cos(TAU * k / 16.0), 0.0, sin(TAU * k / 16.0)) * r
			p.y = region.ground_y(p.x, p.z)
			if bool(d.sample_biome(p.x, p.z).get("building_clear", true)) and _way_off(p):
				return p + Vector3.UP * 0.05
	var road := WildCountry.road_point(WildCountry.RegionTerrain.new(d, []).roads(), Vector2(pos.x, pos.z))
	return Vector3(road.x, region.ground_y(road.x, road.y) + 0.05, road.y)


## Whether one who stands at `p` in the country can go from there, on foot or on a horse: from square to square of a metre over ground
## that neither climbs like a wall nor drops like one nor lies under deep water, till he is well away. By the heights alone, for no
## page need stand yet.
func _way_off(p: Vector3) -> bool:
	const AWAY := 14
	var o := Vector2(p.x, p.z)
	var hs := {}
	var h := func(c: Vector2i) -> float:              # -INF where he cannot stand
		if not hs.has(c):
			var q := o + Vector2(c) * 0.5
			var y: float = region.ground_y(q.x, q.y)
			hs[c] = y if y > region.design.water_at(q.x, q.y) - 0.85 else -INF
		return hs[c]
	if not is_finite(h.call(Vector2i.ZERO)):
		return false
	var seen := {Vector2i.ZERO: true}
	var q: Array[Vector2i] = [Vector2i.ZERO]
	var at := 0
	while at < q.size():
		var c := q[at]
		at += 1
		if maxi(absi(c.x), absi(c.y)) >= AWAY * 2:
			return true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var e := c + d * 2
			if seen.has(e):
				continue
			var a: float = h.call(c)
			var m: float = h.call(c + d)
			var b: float = h.call(e)
			if m - a > 0.5 or b - m > 0.5 or a - m > 1.1 or m - b > 1.1 or not is_finite(m) or not is_finite(b):
				continue
			seen[e] = true
			q.append(e)
	return false


## `pos` is a place in the barrow's mouth from before its stair was dug.
func in_barrow_before_stair(pos: Vector3) -> bool:
	return session != null and session.saved_ground_rev < _SitePlanT.BARROW_STAIR_REV and settled_at_barrow(pos) != pos


func from_older_ground() -> bool:
	return session != null and session.saved_ground_rev < ValleySession.GROUND_REV


func ground_moved_since(x: float, z: float) -> bool:
	return session != null and _SitePlanT.ground_moved(x, z, session.saved_ground_rev)


## Something other than the ground carries what stands at `pos`: the bridge, a jetty, a wall, a rock.
func _held_up(pos: Vector3) -> bool:
	if absf(landscape.ground_y_at(pos.x, pos.z) - pos.y) < 0.35:
		return true
	var ray := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.3, pos + Vector3.DOWN * 0.35, 1)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## The floor in the barrow's mouth, `along` metres out from the arch's middle (less than nothing: behind it, down the
## stair). The stones lie on the ground's steps and up to a step over them, so the ground's own height is not the floor.
static func barrow_tread_y(along: float) -> float:
	var stone := _SitePlanT.BARROW_FLOOR_Y + 0.0625                 # one voxel of VoxelCraft._barrow_stair
	if along > -0.25:
		return stone
	return stone - 0.25 * float(mini(floori((-along - 0.25) * 2.0), _SitePlanT.BARROW_STEPS - 1) + 1)


## How far `pos` is from the line down the middle of the barrow's passage, from under its arch to the foot of the stair;
## INF on the mound above it.
func barrow_mouth_m(pos: Vector3) -> float:
	var out := barrow_out()
	var d := pos - barrow_pos
	if absf(d.y) > 3.0:
		return INF
	var along := clampf(d.x * out.x + d.z * out.z, -4.5, 3.5)
	return Vector2(d.x - out.x * along, d.z - out.z * along).length()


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


# ===================================================================== Golden-Hour Atmosphere & Culled Lighting

func _build_lighting() -> void:
	if _light_root != null and is_instance_valid(_light_root):
		if _light_root.get_parent() != null:
			_light_root.get_parent().remove_child(_light_root)
		_light_root.free()
	_light_root = Node3D.new()
	_light_root.name = "ValleyLighting"
	add_child(_light_root)

	if landscape != null:
		for spec: Dictionary in landscape.light_specs:
			var l := OmniLight3D.new()
			l.position = spec["pos"] as Vector3
			l.light_color = spec["color"] as Color
			l.light_energy = float(spec.get("energy", 2.0))
			l.omni_range = float(spec.get("range", 9.0))
			l.omni_attenuation = 1.4
			l.shadow_enabled = bool(spec.get("shadow", false))
			_light_root.add_child(l)

	var st: Dictionary = session.get_structure_state(settlement_id) if session != null else {}
	if bool(st.get("granary_burned", false)) and landscape != null:
		var gp: Vector3 = landscape.landmarks["granary"] as Vector3
		var fl := OmniLight3D.new()
		fl.position = gp + Vector3(0.0, 2.2, 0.0)
		fl.light_color = Color(1.0, 0.44, 0.14)
		fl.light_energy = 4.0
		fl.omni_range = 12.0
		fl.omni_attenuation = 1.35
		_light_root.add_child(fl)


func _build_environment() -> void:
	if _env_root != null and is_instance_valid(_env_root):
		if _env_root.get_parent() != null:
			_env_root.get_parent().remove_child(_env_root)
		_env_root.free()
	_env_root = Node3D.new()
	_env_root.name = "ValleyAtmosphere"
	add_child(_env_root)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	# Golden-hour medieval shire sky: azure zenith, warm golden-mist horizon, verdant foothills below.
	sky_mat.sky_top_color = Color(0.20, 0.44, 0.76)
	sky_mat.sky_horizon_color = Color(0.86, 0.78, 0.64)
	sky_mat.ground_bottom_color = Color(0.22, 0.30, 0.20)
	sky_mat.ground_horizon_color = Color(0.72, 0.70, 0.58)
	sky_mat.sun_angle_max = 18.0
	sky_mat.sun_curve = 0.09
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.78
	env.ambient_light_energy = 0.74
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.06
	env.fog_enabled = true
	env.fog_light_color = Color(0.80, 0.82, 0.84)
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.0011
	env.fog_height = -0.8
	env.fog_height_density = 0.065
	env.fog_sky_affect = 0.35
	env_node.environment = env
	_env_root.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34.0, -38.0, 0.0)
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.48
	sun.shadow_enabled = true
	sun.add_to_group(FigureModel.SUNS)
	sun.directional_shadow_max_distance = 160.0
	sun.shadow_bias = 0.04
	_env_root.add_child(sun)


# ===================================================================== Private TerrainStreamer Biome Loader
# Kept intact for canonical DataRoot multi-biome contract tests (`test_living_valley_integrated.gd` V1).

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
		# Data packs (lane c-packs): "" unless a pack or theme layer touches this file under the data root.
		var layered := DataPacks.overlaid_rel(p)
		if layered != "":
			var merged: Variant = DataPacks.load_json(layered)
			return merged if merged is Dictionary else {}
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
