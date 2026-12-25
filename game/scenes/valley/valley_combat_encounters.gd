class_name ValleyCombatEncounters
extends Node3D
## Phase 6B Live Valley Combat Encounters, Training Yard, Bandit Outpost & Sculpted Wildlife.
##
## Deterministically populates all 4 ground-snapped ValleyWorld combat anchors:
##   1. Belorgard Training Yard (`village_training_yard`):
##      - 3 crafted smooth-mesh Armor Test Dummies (Timber / Mail / Plate) with spring wobble
##      - Smithy Armory Weapon Rack cycling all 12 weapon archetypes, 3 shields & material tiers
##      - Live Sparring Duelist ("Ser Aldric of Belorgard") with telegraphed attacks, blocks,
##        timed-parry stagger sparks, and non-lethal yield at <= 15% HP
##   2. Watchtower Crag Bandit Outpost (`watchtower_bandit_camp`):
##      - Crag Skirmisher (`falchion` + `buckler`), Ironhand Cleaver (`great_dane_axe`),
##        and Watchtower Marksman (`recurve_bow` firing live physical RangedArrowProjectiles)
##      - Defeating bandits drops physical gleaming Lootable Weapon Drops (`[E]` to equip!)
##   3. Deepwood Wolf Pack (`deepwood_wolf_pack`):
##      - 3 sculpted smooth-mesh Timber Wolves with articulated MultiMesh loping legs & tails
##   4. Woodland Red Stags (`woodland_stags`):
##      - 3 sculpted smooth-mesh Antlered Red Stags with grazing neck/antler & bounding gaits
##
## Performance & Hygiene Discipline:
##   - Distance-culled AI ticking (<= 95 m full tick, > 95 m idle sleep).
##   - Shared OrganicPropMaterials + compacted humanoid rigs + MultiMesh wildlife limbs (< 85 DCs).
##   - ZERO player singletons, ZERO raw RNG (RealmRng only), ZERO raw input keys, 0 leaked orphans.

signal combat_hit(hit_info: Dictionary)
signal parry_triggered(parry_info: Dictionary)
signal loot_dropped(drop_info: Dictionary)
signal spar_completed(spar_info: Dictionary)
signal duelist_said(text: String, call_watch: bool)
signal enemy_attack_resolved(event_info: Dictionary)
## Every player arrow or bolt that lands, hit or miss (the valley's wildlife startles at it).
signal projectile_landed(at: Vector3)
## A blow by a war band member (apply_ally_melee_hit) that landed: the hit record, with `credit` (WarBand).
## Not combat_hit: that one is the local player's own blow (his feel, his HUD bar, his Kill deed).
signal ally_hit(hit_info: Dictionary)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

const AI_TICK_RADIUS_M := 95.0
const BANDIT_AGGRO_RADIUS_M := 22.0
const WOLF_AGGRO_RADIUS_M := 18.0
const SPAR_YIELD_HP_RATIO := 0.15
const SPAR_MAX_S := 180.0            # a bout nobody has won by now is over
const SPAR_LEFT_M := 25.0            # so is one the hero has walked away from
const STRAYS_FORGOTTEN_S := 90.0     # cuts at him that nobody asked for are counted this long: the third is the watch's
const PARTED_S := 4.0                # he stands back with his blade down this long, then he is at his post again
## What the hero's arrows and bolts strike: physics layer 5 only (HitSweeper.HURT_LAYER). Bodies that block a walker
## are separate (a fighter is a RigActor on the actor layer; a dummy has its own post).
const HIT_COLLIDER_LAYER := 1 << 4
const MAX_ACTIVE_ENEMY_ARROWS := 12


var world_seed: int = 1
var visuals_built: bool = false
var sim_time: float = 0.0

var _world: ValleyWorld = null
var _style: RigStyle = null

var _encounters_root: Node3D = null
var _projectiles_root: Node3D = null
var _loot_root: Node3D = null
var _vfx_root: Node3D = null

## Entity registries (ordered Arrays + O(1) id lookup).
var _dummies: Array[Dictionary] = []
var _fighters: Array[Dictionary] = []   # Ser Aldric + 3 Watchtower Bandits
var _wolves: Array[Dictionary] = []
var _stags: Array[Dictionary] = []
var _loot_drops: Array[Dictionary] = []
var _enemy_arrows: Array[Dictionary] = []
var _call_out_at := 0.0            # nobody calls into a tent before this
var called_out := 0                # tests
var _targets_by_id: Dictionary = {}

## Wolves and stags are frame-swapped voxel models (data/ai/voxel_props.json): one MultiMesh per pose frame in use.
var _beast_root: BeastDraw = null
## Ser Aldric's recruits (scenery).
var _recruits: Array[Dictionary] = []

## Training Yard Smithy Armory Rack state.
var _armory_rack_node: Node3D = null
var _armory_rack_pos: Vector3 = Vector3(30.5, 2.64, 18.6)

## Combat telemetry & deterministic event counter.
var _hit_seq: int = 0
var _parry_seq: int = 0
var _drop_seq: int = 0
var _spar_victories: int = 0
var _last_hit_target_id: String = ""
var _last_hit_event: Dictionary = {}
var _torn_down: bool = false

## AI track: enemy rules from data/ai/combat_enemies.json (game/ai/combat_brain.gd).
var _brain: CombatBrain = null
var _tokens: CombatBrain.TokenPool = null        # slot 0's pool (kept by name for the tests)
var _tokens_by_slot: Dictionary = {}             # player slot -> TokenPool: attack tokens are per target (spec 5.6)
var _wolf_tokens: CombatBrain.TokenPool = null   # one lunge at a time for the pack
var _bandit_home := Vector3.ZERO
var _wolf_home := Vector3.ZERO
var wolves_lie_low := false
## Cloud Y (the lead, 25 December): by day in a calm world the wood's pack starts on nobody, but he meets it (_wary_wolf).
var wolves_wary := false
var wolf_lure := 0.0             # 0..1: he limps, bleeds, runs or carries raw meat (ValleyPlaces): they come nearer
var _wolf_front_angle := 0.0
var _water: FoeWater = null        # cloud SK magic: rivers, ice and bridges as the foes see them
## Set by the AiDirector from the player's RigActor each tick: sneak, walk, run or sprint ("" = use the sprint flag).
var player_gait := ""
var _stag_flee_m: Dictionary = {"sneak": 6.0, "walk": 11.0, "run": 14.0, "sprint": 22.0}
## Shortest wind-up any enemy has actually played, and the most enemies seen in wind-up or active at once (tests).
var min_windup_played_s := INF
var peak_simultaneous_swings := 0
## Enemy blows that touched a body, by how the body answered: hit, blocked, guard_broken, parry, dodged.
var swept_blows := 0
var swing_results: Dictionary = {}
var _player_targets: Array = []
## P5 war band: () -> Array of target rows for the allied fighters (ValleyWarBand.encounter_rows). Enemies may strike
## them as they strike a player; each row has a member's own `slot` (WarBand.row_slot) and `ally = true`.
var ally_rows_fn: Callable = Callable()
## Lane M instanced battle (game/world/realm/valley_battle.gd): (fighter, rows) -> the rows a battle soldier (a fighter
## with a "side") fights: the other side's soldiers as rows, and the player/war band rows for the side against them.
var battle_rows_fn: Callable = Callable()
## Cloud WE: how much of their sight those who look at a player keep now is on his target row ("eyes" for people,
## "scent" for beasts: the better of eyes and nose; absent = 1.0). When a foe would have noticed him on a clear day and
## does not, it is noted here for the valley to tell him ({kind, id}, taken by WeWeatherLife); {} otherwise.
var weather_hid := {}
var _rows: Array = []
## Play review 7 (lane N fights): places where the crag's own men leave a player be (name -> [Vector3, radius m]): the
## chief's lookout while he parleys there (ValleyVillains). They do not notice a player inside, and a chase that
## reaches one turns for home. A player row's "held" (a card or the talk is open: LivingValley.card_hold) holds every
## brain that would strike that player: no new blow, no noticing, and a blow in the air passes through.
var truce_zones: Dictionary = {}
var _proxy: RigActor = null
var _events: Array = []
var _damage_applied := 0.0
var _proxy_damage := 0.0


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	prepare_for_teardown()


# ==============================================================================
# Build & Zero-Orphan Teardown
# ==============================================================================

func build_encounters(world: ValleyWorld, p_seed: int = 1, build_visuals: bool = true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	prepare_for_teardown()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:150")
	_torn_down = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:151")
	_world = world
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:152")
	world_seed = p_seed
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:153")
	visuals_built = build_visuals
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:154")
	sim_time = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:155")
	_hit_seq = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:156")
	_parry_seq = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:157")
	_drop_seq = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:158")
	_last_hit_target_id = ""
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:159")
	_last_hit_event.clear()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:160")
	_brain = CombatBrain.new(p_seed)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:161")
	for an_v: Variant in (AiData.load_doc("wildlife").get("animals", []) as Array):
		if String((an_v as Dictionary).get("id", "")) == "red_deer":
			_stag_flee_m = (an_v as Dictionary)["flee_m"] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:164")
	_tokens_by_slot = {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:165")
	_wolf_tokens = _brain.new_token_pool("normal")
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:166")
	min_windup_played_s = INF
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:167")
	peak_simultaneous_swings = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:168")
	swept_blows = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:169")
	swing_results = {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:170")
	_player_targets = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:171")
	_rows = []

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:173")
	_init_shared_resources()

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:175")
	_encounters_root = Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:176")
	_encounters_root.name = "EncountersRoot"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:177")
	add_child(_encounters_root)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:179")
	_projectiles_root = Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:180")
	_projectiles_root.name = "EnemyProjectiles"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:181")
	add_child(_projectiles_root)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:183")
	_loot_root = Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:184")
	_loot_root.name = "LootDrops"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:185")
	add_child(_loot_root)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:187")
	_vfx_root = Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:188")
	_vfx_root.name = "CombatVfx"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:189")
	add_child(_vfx_root)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:191")
	_beast_root = BeastDraw.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:192")
	_beast_root.name = "Beasts"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:193")
	_beast_root.ground = _ground_y
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:194")
	_encounters_root.add_child(_beast_root)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:195")
	_tokens = _pool_for(0)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:197")
	var anchors := _resolve_anchors(world)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:198")
	if ThemeTown.runs("yard"):
		_build_training_yard(anchors["village_training_yard"] as Dictionary)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:200")
	if ThemeTown.runs("outlaws"):
		_build_bandit_outpost(anchors["watchtower_bandit_camp"] as Dictionary)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:202")
	_build_wolf_pack(anchors["deepwood_wolf_pack"] as Dictionary)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:203")
	_build_woodland_stags(anchors["woodland_stags"] as Dictionary)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:205")
	if visuals_built:
		_sync_wildlife_multimeshes()
		_limit_draw_range()

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd build_encounters:209")
	return get_encounter_summary()


## P1 perf: the camps' meshes (tents, palisade, fighters, their gear) drew from anywhere in the valley: from the
## square the bandit outpost, 170 m off in the haze, cost 67 of 340 draw calls (45 of them in the sun's shadow
## passes). Each mesh now stops drawing past ENCOUNTER_DRAW_M (it is a speck in the haze there); the herds are
## MultiMeshes spread over the valley and keep their own culling.
const ENCOUNTER_DRAW_M := 130.0


func _limit_draw_range() -> void:
	var zzt := Time.get_ticks_usec()
	if _encounters_root == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _limit_draw_range:222")
	for g: Node in _encounters_root.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi is MultiMeshInstance3D or gi.visibility_range_end > 0.0:
			continue
		gi.visibility_range_end = ENCOUNTER_DRAW_M
		gi.visibility_range_end_margin = 10.0
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


func prepare_for_teardown() -> void:
	var zzt := Time.get_ticks_usec()
	if _torn_down and _encounters_root == null and _projectiles_root == null and _loot_root == null and _vfx_root == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:234")
	_torn_down = true

	# Release any active enemy projectiles cleanly (and drop from lodged pool).
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:237")
	for arr_rec: Dictionary in _enemy_arrows:
		var proj := _live_arrow(arr_rec)
		if proj != null:
			if proj.get_parent() != null:
				proj.get_parent().remove_child(proj)
			proj.free()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:243")
	_enemy_arrows.clear()

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:245")
	for r: Node in [_encounters_root, _projectiles_root, _loot_root, _vfx_root]:
		if r != null and is_instance_valid(r):
			if r.get_parent() != null:
				r.get_parent().remove_child(r)
			r.free()

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:251")
	_encounters_root = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:252")
	_projectiles_root = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:253")
	_loot_root = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:254")
	_vfx_root = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:255")
	_armory_rack_node = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:256")
	_beast_root = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:257")
	_proxy = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:258")
	_recruits.clear()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:259")
	_player_targets = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:260")
	_rows = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:261")
	_events = []

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:263")
	_dummies.clear()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:264")
	_fighters.clear()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:265")
	_wolves.clear()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:266")
	_stags.clear()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:267")
	_loot_drops.clear()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:268")
	_targets_by_id.clear()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:269")
	_world = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:270")
	_brain = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:271")
	_tokens = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:272")
	_tokens_by_slot = {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:273")
	_wolf_tokens = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd prepare_for_teardown:274")
	_style = null


func _init_shared_resources() -> void:
	var zzt := Time.get_ticks_usec()
	_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle


func _ground_y(x: float, z: float, fallback_y: float = 0.0) -> float:
	var zzt := Time.get_ticks_usec()
	if _world != null and is_instance_valid(_world):
		return _world.stand_y_at(x, z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ground_y:284")
	return fallback_y


func _resolve_anchors(world: ValleyWorld) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var raw: Dictionary = world.get_combat_anchors() if (world != null and is_instance_valid(world)) else {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:289")
	var out: Dictionary = {}

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:291")
	var ty_c := Vector3(34.0, _ground_y(34.0, 16.0, 2.64), 16.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:292")
	var ty_raw: Dictionary = raw.get("village_training_yard", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:293")
	out["village_training_yard"] = {
		"center": ty_raw.get("center", ty_c) as Vector3,
		"duelist_pos": ty_raw.get("duelist_pos", Vector3(35.5, _ground_y(35.5, 16.0, ty_c.y), 16.0)) as Vector3,
		"radius": float(ty_raw.get("radius", 8.0)),
	}

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:299")
	var bc_c := Vector3(-42.0, _ground_y(-42.0, 172.0, 20.58), 172.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:300")
	var bc_raw: Dictionary = raw.get("watchtower_bandit_camp", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:301")
	out["watchtower_bandit_camp"] = {
		"center": bc_raw.get("center", bc_c) as Vector3,
		"patrol_points": bc_raw.get("patrol_points", [
			Vector3(-42.0, _ground_y(-42.0, 164.0, bc_c.y), 164.0),
			Vector3(-34.0, _ground_y(-34.0, 172.0, bc_c.y), 172.0),
			Vector3(-48.0, _ground_y(-48.0, 178.0, bc_c.y), 178.0),
		]),
		"radius": float(bc_raw.get("radius", 18.0)),
	}

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:311")
	var wp_c := Vector3(108.0, _ground_y(108.0, 136.0, 7.21), 136.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:312")
	var wp_raw: Dictionary = raw.get("deepwood_wolf_pack", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:313")
	out["deepwood_wolf_pack"] = {
		"center": wp_raw.get("center", wp_c) as Vector3,
		"patrol_points": wp_raw.get("patrol_points", [
			Vector3(98.0, _ground_y(98.0, 130.0, wp_c.y), 130.0),
			Vector3(114.0, _ground_y(114.0, 142.0, wp_c.y), 142.0),
			Vector3(106.0, _ground_y(106.0, 152.0, wp_c.y), 152.0),
		]),
		"radius": float(wp_raw.get("radius", 24.0)),
	}

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:323")
	var st_c := Vector3(158.0, _ground_y(158.0, 108.0, 9.28), 108.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:324")
	var st_raw: Dictionary = raw.get("woodland_stags", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:325")
	out["woodland_stags"] = {
		"center": st_raw.get("center", st_c) as Vector3,
		"patrol_points": st_raw.get("patrol_points", [
			Vector3(150.0, _ground_y(150.0, 98.0, st_c.y), 98.0),
			Vector3(168.0, _ground_y(168.0, 114.0, st_c.y), 114.0),
			Vector3(148.0, _ground_y(148.0, 122.0, st_c.y), 122.0),
		]),
		"radius": float(st_raw.get("radius", 28.0)),
	}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _resolve_anchors:334")
	return out


# ==============================================================================
# A. Belorgard Training Yard (3 Dummies + Armory Weapon Rack + Ser Aldric)
# ==============================================================================

func _build_training_yard(anchor: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var ty_root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:343")
	ty_root.name = "VillageTrainingYard"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:344")
	_encounters_root.add_child(ty_root)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:346")
	var center: Vector3 = anchor["center"] as Vector3
	# P3: each post stands on one of the yard prefab's three straw men (VoxelCraft._training_yard: posts at x = -54,
	# -12, 30 and z = -51 voxels from the site at (34.75, 16.5), ValleySitePlan), so the straw man the hero sees is the
	# one he hits. Before, they stood 0.5-1.0 m in front of / behind them and the prefab's world collision hid the post
	# from a swing out of +Z (seed 11: test_dummy_sightline).
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:351")
	var dummy_specs: Array[Dictionary] = [
		{
			"id": "dummy_timber",
			"display_name": ScreenWords.w("valley.combat_encounters.timber_target_post"),
			"armor_type": "wood",
			"armor_dr": 0.0,
			"impact_material": "wood",
			"offset": Vector3(-2.625, 0.0, -2.6875),
		},
		{
			"id": "dummy_mail",
			"display_name": ScreenWords.w("valley.combat_encounters.mail_clad_dummy"),
			"armor_type": "mail",
			"armor_dr": 0.25,
			"impact_material": "metal",
			"offset": Vector3(0.0, 0.0, -2.6875),
		},
		{
			"id": "dummy_plate",
			"display_name": ScreenWords.w("valley.combat_encounters.plate_armored_knight_dummy"),
			"armor_type": "plate",
			"armor_dr": 0.45,
			"impact_material": "metal",
			"offset": Vector3(2.625, 0.0, -2.6875),
		},
	]

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:378")
	for dspec: Dictionary in dummy_specs:
		var dx := center.x + (dspec["offset"] as Vector3).x
		var dz := center.z + (dspec["offset"] as Vector3).z
		var pos := Vector3(dx, _ground_y(dx, dz, center.y), dz)

		var d_node := Node3D.new()
		d_node.name = "Dummy_" + String(dspec["id"])
		d_node.position = pos
		ty_root.add_child(d_node)

		var pivot := Node3D.new()
		pivot.name = "WobblePivot"
		d_node.add_child(pivot)

		if visuals_built:
			var mi := MeshInstance3D.new()
			mi.name = "DummyMesh"
			mi.mesh = _build_armor_dummy_mesh(String(dspec["armor_type"]))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			pivot.add_child(mi)

		var body := _create_hit_collider(
			String(dspec["id"]),
			String(dspec["impact_material"]),
			String(dspec["armor_type"]),
			0.38,
			1.72,
			Vector3(0.0, 0.86, 0.0)
		)
		pivot.add_child(body)
		# The post a walker cannot pass through (actor layer; the hit body above is layer 5 only).
		var post := StaticBody3D.new()
		post.name = "Post_" + String(dspec["id"])
		post.collision_layer = RigActor.ACTOR_LAYER
		post.collision_mask = 0
		var post_cs := CollisionShape3D.new()
		var post_cap := CapsuleShape3D.new()
		post_cap.radius = 0.30
		post_cap.height = 1.72
		post_cs.shape = post_cap
		post_cs.position = Vector3(0.0, 0.86, 0.0)
		post.add_child(post_cs)
		d_node.add_child(post)

		var rec := {
			"id": String(dspec["id"]),
			"kind": "dummy",
			"display_name": String(dspec["display_name"]),
			"faction": "training",
			"armor_type": String(dspec["armor_type"]),
			"armor_dr": float(dspec["armor_dr"]),
			"impact_material": String(dspec["impact_material"]),
			"pos": pos,
			"home_pos": pos,
			"yaw": 0.0,
			"hp": 9999.0,
			"max_hp": 9999.0,
			"poise": 100.0,
			"max_poise": 100.0,
			"alive": true,
			"hostile": false,
			"radius": 0.50,
			"height": 1.72,
			"head_y": 1.38,
			"node": d_node,
			"pivot": pivot,
			"collider": body,
			"wobble_angle": 0.0,
			"wobble_vel": 0.0,
			"wobble_axis": Vector3.RIGHT,
			"hits_taken": 0,
			"last_damage": 0.0,
		}
		_dummies.append(rec)
		_targets_by_id[String(rec["id"])] = rec

	# Smithy Armory Weapon Rack right beside Training Yard
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:455")
	var rx := center.x - 3.6
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:456")
	var rz := center.z + 2.4
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:457")
	_armory_rack_pos = Vector3(rx, _ground_y(rx, rz, center.y), rz)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:458")
	_armory_rack_node = Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:459")
	_armory_rack_node.name = "SmithyArmoryRack"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:460")
	_armory_rack_node.position = _armory_rack_pos
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:461")
	_armory_rack_node.rotation.y = 0.55
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:462")
	ty_root.add_child(_armory_rack_node)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:463")
	if visuals_built:
		var rack_mi := MeshInstance3D.new()
		rack_mi.name = "ArmoryRackMesh"
		rack_mi.mesh = _build_armory_rack_mesh()
		rack_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_armory_rack_node.add_child(rack_mi)

	# Live Sparring Duelist: Ser Aldric of Belorgard
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:471")
	var dpos: Vector3 = anchor.get("duelist_pos", Vector3(center.x + 1.5, _ground_y(center.x + 1.5, center.z, center.y), center.z)) as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:472")
	dpos.y = _ground_y(dpos.x, dpos.z, dpos.y)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:473")
	var duelist := _spawn_humanoid_fighter(ty_root, {
		"id": "duelist_ser_aldric",
		"display_name": ScreenWords.w("valley.combat_encounters.ser_aldric_of_belorgard"),
		"kind": "duelist",
		"faction": "hearthguard_spar",
		"role": &"guard",
		"archetype": "arming_sword",
		"material_tier": "steel",
		"shield_kind": "heater_shield",
		"armor_type": "mail",
		"armor_dr": 0.22,
		"impact_material": "metal",
		"hp": 120.0,
		"poise": 48.0,
		"attack_damage": 14.0,
		"attack_poise": 16.0,
		"windup_sec": 0.55,
		"active_sec": 0.16,
		"recover_sec": 0.52,
		"guard_break": false,
		"move_speed": 2.8,
		"hostile": false,
		"spar_active": false,
		"pos": dpos,
		"patrol_points": [dpos],
		"person_seed": world_seed * 131 + 701,
		"with_trail": true,
	})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:501")
	_fighters.append(duelist)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:502")
	_targets_by_id[String(duelist["id"])] = duelist
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_training_yard:503")
	_build_recruits(ty_root, center, dpos)


# ==============================================================================
# B. Watchtower Crag Bandit Outpost (3 Live Hostile Bandits + Loot Drops)
# ==============================================================================

func _build_bandit_outpost(anchor: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var camp_root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:512")
	camp_root.name = "WatchtowerBanditOutpost"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:513")
	_encounters_root.add_child(camp_root)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:515")
	var center: Vector3 = anchor["center"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:516")
	_bandit_home = center
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:517")
	var pts: Array = anchor.get("patrol_points", []) as Array
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:518")
	var p0: Vector3 = pts[0] as Vector3 if pts.size() > 0 else Vector3(center.x, _ground_y(center.x, center.z - 8.0, center.y), center.z - 8.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:519")
	var p1: Vector3 = pts[1] as Vector3 if pts.size() > 1 else Vector3(center.x + 8.0, _ground_y(center.x + 8.0, center.z, center.y), center.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:520")
	var p2: Vector3 = pts[2] as Vector3 if pts.size() > 2 else Vector3(center.x - 6.0, _ground_y(center.x - 6.0, center.z + 6.0, center.y), center.z + 6.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:521")
	p0.y = _ground_y(p0.x, p0.z, p0.y)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:522")
	p1.y = _ground_y(p1.x, p1.z, p1.y)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:523")
	p2.y = _ground_y(p2.x, p2.z, p2.y)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:525")
	var bandit_specs: Array[Dictionary] = [
		{
			"id": "bandit_skirmisher",
			"display_name": ScreenWords.w("valley.combat_encounters.crag_skirmisher"),
			"kind": "bandit",
			"faction": "crag_bandits",
			"role": &"bandit",
			"gear_kit": &"outlaw",
			"archetype": "falchion",
			"material_tier": "iron",
			"shield_kind": "buckler",
			"armor_type": "leather",
			"armor_dr": 0.14,
			"impact_material": "flesh",
			"hp": 75.0,
			"poise": 30.0,
			"attack_damage": 15.0,
			"attack_poise": 14.0,
			"windup_sec": 0.44,
			"active_sec": 0.15,
			"recover_sec": 0.48,
			"guard_break": false,
			"move_speed": 3.25,
			"hostile": true,
			"pos": p0,
			"patrol_points": [p0, p1, center],
			"person_seed": world_seed * 193 + 811,
			"with_trail": true,
		},
		{
			"id": "bandit_cleaver",
			"display_name": ScreenWords.w("valley.combat_encounters.ironhand_cleaver"),
			"kind": "bandit",
			"faction": "crag_bandits",
			"role": &"bandit",
			"gear_kit": &"outlaw",
			"archetype": "great_dane_axe",
			"material_tier": "iron",
			"shield_kind": "",
			"armor_type": "mail",
			"armor_dr": 0.25,
			"impact_material": "metal",
			"hp": 105.0,
			"poise": 52.0,
			"attack_damage": 26.0,
			"attack_poise": 34.0,
			"windup_sec": 0.72,
			"active_sec": 0.18,
			"recover_sec": 0.95,
			"guard_break": true,
			"move_speed": 2.45,
			"hostile": true,
			"pos": p1,
			"patrol_points": [p1, p2, p0],
			"person_seed": world_seed * 211 + 823,
			"with_trail": true,
		},
		{
			"id": "bandit_marksman",
			"display_name": ScreenWords.w("valley.combat_encounters.watchtower_marksman"),
			"kind": "bandit",
			"faction": "crag_bandits",
			"role": &"bandit",
			"gear_kit": &"outlaw",
			"archetype": "recurve_bow",
			"material_tier": "steel",
			"shield_kind": "",
			"armor_type": "leather",
			"armor_dr": 0.10,
			"impact_material": "flesh",
			"hp": 65.0,
			"poise": 24.0,
			"attack_damage": 16.0,
			"attack_poise": 12.0,
			"windup_sec": 0.95,
			"active_sec": 0.10,
			"recover_sec": 1.15,
			"reach_m": 24.0,
			"ranged": true,
			"guard_break": false,
			"move_speed": 2.75,
			"hostile": true,
			"pos": p2,
			"patrol_points": [p2, center, p1],
			"person_seed": world_seed * 227 + 839,
			"with_trail": false,
		},
	]

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_bandit_outpost:614")
	for bspec: Dictionary in bandit_specs:
		var fighter := _spawn_humanoid_fighter(camp_root, bspec)
		_fighters.append(fighter)
		_targets_by_id[String(fighter["id"])] = fighter


func _spawn_humanoid_fighter(parent: Node3D, p_spec: Dictionary) -> Dictionary:
	# P3: the first fights' numbers come from data/combat/encounter_tuning.json (hp, poise, damage, ...).
	var zzt := Time.get_ticks_usec()
	var spec := EncounterTuning.fighter(p_spec)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:623")
	var pos: Vector3 = spec["pos"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:624")
	var arch := String(spec.get("archetype", "arming_sword"))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:625")
	var tier := String(spec.get("material_tier", "steel"))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:626")
	var sh_kind := String(spec.get("shield_kind", ""))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:627")
	var kind := String(spec["kind"])

	# The body: a RigActor in its kit (bandits in the outlaw kit: hide jack, rag sleeves, one rusted spaulder,
	# kerchief), built headless too, because its weapon segment and hurtboxes are what a blow is resolved with.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:631")
	var look: NpcLook = NpcAssembler.look_for({
		person_seed = int(spec.get("person_seed", 701)),
		lineage_seed = int(spec.get("person_seed", 701)) / 3,
		culture = spec.get("culture", &"hearthfolk"),       # lane M battle: the enemy line in its own realm's dress
		role = spec.get("role", &"guard"),
		gear_kit = spec.get("gear_kit", &""),
		wealth = &"wealthy" if kind == "duelist" else &"common",
		sex = spec.get("sex", &"m"),
		age_band = &"adult",
	}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:641")
	var actor := EncounterActor.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:642")
	actor.name = "Fighter_" + String(spec["id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:643")
	actor.encounter_id = String(spec["id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:644")
	parent.add_child(actor)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:645")
	var foe_no := (RealmRng.hash_string("%s|%d" % [String(spec["id"]), world_seed]) & 0x7FFFFFFFFFFF)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:646")
	var weapon_id := ItemSources.foe_weapon(arch, foe_no, world_seed) if kind == "bandit" else ""
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:647")
	actor.setup_fighter(NpcAssembler.build_rig_desc(look), _style, arch, tier, sh_kind, AiData.key_id(String(spec["id"])), weapon_id)
	# Cloud X (QA audit 1 round 2 #3): who downs the hero decides what he wakes to (defeat.json victor_kinds). The crag's
	# outlaws are bandits (robbed, captured), a war's soldiers soldiers; only the yard's sparring partner is a brawl
	# (EncounterActor's own default), which may end in nothing more than getting up.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:651")
	if kind == "bandit":
		actor.victor_kind = &"bandit"
	elif kind in ["soldier", "chief"]:
		actor.victor_kind = &"soldier"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:655")
	actor.place(pos, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:656")
	actor.vitals.max_hp = float(spec.get("hp", 80.0))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:657")
	actor.vitals.hp = float(spec.get("hp", 80.0))

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:659")
	var trail: WeaponTrailVfx = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:660")
	if visuals_built and bool(spec.get("with_trail", false)) and actor.weapon != null:
		trail = WeaponTrailVfx.new()
		trail.name = "Trail_" + String(spec["id"])
		_vfx_root.add_child(trail)
		trail.attach_to_weapon(actor.weapon)
		trail.set_trail_preset("steel" if kind == "duelist" else "blood_iron")
		if trail.get_sparks_multimesh() != null:
			trail.get_sparks_multimesh().visible = false

	# What the hero's arrows and bolts strike (layer 5 only).
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:670")
	var h := actor.figure_height
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:671")
	var body := _create_hit_collider(
		String(spec["id"]),
		String(spec.get("impact_material", "flesh")),
		String(spec.get("armor_type", "leather")),
		0.36,
		h,
		Vector3(0.0, h * 0.5, 0.0)
	)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:679")
	actor.add_child(body)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:681")
	var patrol_arr: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:682")
	for p_v: Variant in (spec.get("patrol_points", [pos]) as Array):
		if p_v is Vector3:
			patrol_arr.append(p_v as Vector3)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:685")
	if patrol_arr.is_empty():
		patrol_arr.append(pos)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:688")
	var f := {
		"id": String(spec["id"]),
		"display_name": String(spec["display_name"]),
		"kind": kind,
		"faction": String(spec["faction"]),
		"archetype": arch,
		"material_tier": tier,
		"shield_kind": sh_kind,
		"armor_type": String(spec.get("armor_type", "leather")),
		"armor_dr": float(spec.get("armor_dr", 0.10)),
		"impact_material": String(spec.get("impact_material", "flesh")),
		"hp": float(spec.get("hp", 80.0)),
		"max_hp": float(spec.get("hp", 80.0)),
		"poise": float(spec.get("poise", 35.0)),
		"max_poise": float(spec.get("poise", 35.0)),
		"attack_damage": float(spec.get("attack_damage", 15.0)),
		"attack_poise": float(spec.get("attack_poise", 16.0)),
		"windup_sec": maxf(float(spec.get("windup_sec", 0.55)), CombatProfiles.telegraph_min_sec()),
		"active_sec": float(spec.get("active_sec", 0.16)),
		"recover_sec": float(spec.get("recover_sec", 0.55)),
		# Reach is the weapon's own (profiles.json, capsule centre to tip). The swing is swept, so this only says
		# from how far the fighter starts one.
		"reach_m": float(spec.get("reach_m", actor.reach_m())),
		"ranged": bool(spec.get("ranged", false)),
		"guard_break": bool(spec.get("guard_break", false)),
		"move_speed": float(spec.get("move_speed", 2.8)),
		"hostile": bool(spec.get("hostile", true)),
		"spar_active": bool(spec.get("spar_active", false)),
		"aggro": false,
		"alive": true,
		"state": "idle",        # idle | patrol | chase | alert | windup | active | recover | staggered | return | flee | yielded | parted | defeated
		"state_t": 0.0,
		"cooldown_t": 0.65,
		"stagger_t": 0.0,
		"attack_connected": false,
		"blocking": false,
		"pos": pos,
		"home_pos": pos,
		"yaw": 0.0,
		"patrol_points": patrol_arr,
		"patrol_idx": 0,
		"radius": 0.45,
		"height": h,
		"head_y": h * 0.82,
		"foe_no": foe_no,
		"loot_dropped": false,
		"node": actor,
		"actor": actor,
		"rig": actor.rig,
		"anim": actor.anim,
		"weapon_node": actor.weapon,
		"shield_node": actor.shield,
		"trail": trail,
		"collider": body,
		"hits_taken": 0,
		"target_slot": -1,
		"hurt_by_slot": -1,
		"hurt_at": -100.0,
		"corpse_t": -1.0,
		"swings": 0,
	}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:749")
	actor.hit_dealt.connect(_on_fighter_blow.bind(f))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_humanoid_fighter:750")
	return f


## Lane M instanced battle: one soldier through the bandits' own spawn (body, kit, collider) and CombatBrain (its
## `brain_id` row). The record carries `side` ("a" = the player's side, "b" = against him), `friendly` and `hostile`.
func spawn_battle_fighter(p_spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _encounters_root == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_fighter:758")
	var root := _encounters_root.get_node_or_null(^"BattleField") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_fighter:759")
	if root == null:
		root = Node3D.new()
		root.name = "BattleField"
		_encounters_root.add_child(root)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_fighter:763")
	if _brain != null and p_spec.has("brain_id"):
		_brain.aliases[String(p_spec["id"])] = String(p_spec["brain_id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_fighter:765")
	var f := _spawn_humanoid_fighter(root, p_spec)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_fighter:766")
	for k: String in ["side", "friendly", "brain_id", "realm", "person_key"]:
		if p_spec.has(k):
			f[k] = p_spec[k]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_fighter:769")
	_fighters.append(f)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_fighter:770")
	_targets_by_id[String(f["id"])] = f
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_fighter:771")
	return f


## The journey's combat.friendly_fire share of a blow that lands on the hero's own side (CombatRules: off 0.0,
## reduced 0.35 by default, full 1.0).
func friendly_fire_mult() -> float:
	var zzt := Time.get_ticks_usec()
	var ov: Dictionary = preload("res://core/journey_knobs.gd").of_node(self) if is_inside_tree() else {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd friendly_fire_mult:778")
	return CombatRules.friendly_fire_mult(ov)


## He has gone into a tent: they are not shaken off. They come round to its mouth, stand before it in a half ring, one
## of them where his blow reaches in, and call him out.
func _at_the_mouth(f: Dictionary, was: Vector3, door: Vector2, speed: float, dt: float) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var there: Array = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _at_the_mouth:785")
	for o: Dictionary in _fighters:
		if bool(o["alive"]) and bool(o.get("aggro", false)) and _flat_dist(o["pos"] as Vector3, Vector3(door.x, 0.0, door.y)) < 14.0:
			there.append(String(o["id"]))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _at_the_mouth:788")
	there.sort()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _at_the_mouth:789")
	var k := maxi(0, there.find(String(f["id"])))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _at_the_mouth:790")
	var here := Vector2(was.x, was.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _at_the_mouth:791")
	var place := door
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _at_the_mouth:792")
	if k > 0:                                        # the others to both sides, further out by twos
		var out := WalkRound.facing_out(door)
		var turn := deg_to_rad(38.0) * float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0)
		place = door + out.rotated(clampf(turn, -1.35, 1.35)) * (1.5 + 0.35 * float(k / 4))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _at_the_mouth:796")
	var to := place - here
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _at_the_mouth:797")
	var to3 := was
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _at_the_mouth:798")
	if to.length() > 0.12:
		var way := to.normalized() * minf(speed * dt, to.length())
		to3 = WalkRound.of(f).next(was, was + Vector3(way.x, 0.0, way.y), dt, Vector3(place.x, was.y, place.y))
	elif sim_time >= _call_out_at and k <= 1 and f.get("actor") is Node3D:
		_call_out_at = sim_time + 7.0
		var lines: Array = (_brain.doc.get("states", {}) as Dictionary).get("call_out", [])
		if not lines.is_empty():
			var line := String(lines[RealmRng.draw_int_range(world_seed, int(f["eid"]), RealmRng.STREAM_MON_HUNT, 9, int(sim_time) & 0xFFFF, 0, lines.size() - 1)])
			called_out += 1
			BarkLabel.spawn(_encounters_root, was + Vector3(0.0, 1.9, 0.0), line, 3.0, 30, int(f["eid"]))
			WorldSound.utter(self, {"id": int(f["eid"]), "sex": "m"}, line, was + Vector3.UP * 1.55, true)   # cloud AU
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _at_the_mouth:809")
	return to3


## Takes a battle soldier off the field (its body freed; its tokens given back).
func remove_battle_fighter(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var f: Dictionary = _targets_by_id.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_fighter:815")
	if f.is_empty() or not f.has("side"):
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_fighter:817")
	_release_tokens(id)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_fighter:818")
	_fighters.erase(f)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_fighter:819")
	_targets_by_id.erase(id)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_fighter:820")
	if _brain != null:
		_brain.aliases.erase(id)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_fighter:822")
	var trail: Variant = f.get("trail")
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_fighter:823")
	if trail != null and is_instance_valid(trail):
		(trail as Node).queue_free()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_fighter:825")
	var a: Variant = f.get("actor")
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_fighter:826")
	if a != null and is_instance_valid(a):
		(a as Node).queue_free()


## Ser Aldric's recruits: three townsfolk in the watch's kit with wooden wasters, drilling cuts in a line while he is
## in the yard. They are scenery (no hurtboxes, no brain): they stop and watch when a duel starts.
func _build_recruits(parent: Node3D, center: Vector3, face_at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	if not visuals_built:
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_recruits:835")
	var spots: Array[Vector3] = [Vector3(4.6, 0.0, -1.6), Vector3(5.4, 0.0, 0.4), Vector3(4.6, 0.0, 2.4)]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_recruits:836")
	for i in spots.size():
		var p := center + spots[i]
		p.y = _ground_y(p.x, p.z, center.y)
		var look: NpcLook = NpcAssembler.look_for({
			person_seed = world_seed * 389 + 911 + i * 17,
			lineage_seed = world_seed * 7 + 31 + i,
			culture = &"hearthfolk",
			role = &"guard",
			wealth = &"poor",
			sex = &"f" if i == 1 else &"m",
			age_band = &"youth" if i == 2 else &"adult",
		}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
		var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
		rig.name = "Recruit_%d" % i
		parent.add_child(rig)
		rig.position = p
		var yaw := atan2(face_at.x - p.x, face_at.z - p.z)
		rig.rotation.y = yaw
		rig.set_casts_shadow(i == 0)
		rig.hold(&"weapon_r", AiProps.make_prop(&"waster"))
		var anim := RigAnimator.new(_style)
		anim.on_floor = true
		_recruits.append({"rig": rig, "anim": anim, "look": look, "pos": p, "yaw": yaw, "t": float(i) * 0.7, "accum": 0.0})


func _tick_recruits(dt: float, rows: Array) -> void:
	var zzt := Time.get_ticks_usec()
	if _recruits.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_recruits:864")
	var aldric: Dictionary = _targets_by_id.get("duelist_ser_aldric", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_recruits:865")
	var present := bool(aldric.get("present", true))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_recruits:866")
	var duel := bool(aldric.get("spar_active", false))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_recruits:867")
	for r: Dictionary in _recruits:
		var rig := r["rig"] as CrowdRig
		if rig == null or not is_instance_valid(rig):
			continue
		rig.visible = present
		if not present:
			continue
		var rp: Vector3 = r["pos"]
		var near_m := INF
		for row: Dictionary in rows:
			near_m = minf(near_m, _flat_dist(rp, row["pos"] as Vector3))
		# Nobody near: not drawn at all past 90 m, and only the first casts a shadow, only within 25 m (each caster
		# is one more draw per shadow cascade).
		rig.visible = near_m <= 90.0
		rig.set_casts_shadow(rig.name == &"Recruit_0" and near_m <= 25.0)
		if near_m > 70.0:
			continue
		r["t"] = float(r["t"]) + dt
		r["accum"] = float(r["accum"]) + dt
		if near_m > 30.0 and float(r["accum"]) < 0.1:
			continue
		var anim := r["anim"] as RigAnimator
		anim.speed = 0.0
		var pose := anim.evaluate(float(r["accum"]))
		r["accum"] = 0.0
		pose = NpcAssembler.apply_posture(pose, r["look"], false, 7.0)
		ResidentPoses.apply(pose, &"idle_look" if duel else &"drill", float(r["t"]))
		var want_yaw := float(r["yaw"])
		if duel:
			var ap: Vector3 = aldric["pos"]
			want_yaw = atan2(ap.x - rp.x, ap.z - rp.z)
		rig.rotation.y = lerp_angle(rig.rotation.y, want_yaw, clampf(dt * 3.0, 0.0, 1.0))
		rig.set_pose(pose)


# ==============================================================================
# C. Deepwood Wolf Pack (3 Sculpted Smooth-Mesh Timber Wolves)
# ==============================================================================

func _build_wolf_pack(anchor: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var pack_root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_wolf_pack:908")
	pack_root.name = "DeepwoodWolfPack"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_wolf_pack:909")
	_encounters_root.add_child(pack_root)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_wolf_pack:911")
	var center: Vector3 = anchor["center"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_wolf_pack:912")
	_wolf_home = center
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_wolf_pack:913")
	var pts: Array = anchor.get("patrol_points", []) as Array
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_wolf_pack:914")
	var names: Array[String] = [ScreenWords.w("valley.combat_encounters.timber_wolf_alpha"), ScreenWords.w("valley.combat_encounters.deepwood_stalker"), ScreenWords.w("valley.combat_encounters.timber_pack_runner")]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_wolf_pack:915")
	var ids: Array[String] = ["wolf_alpha", "wolf_stalker", "wolf_runner"]

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_wolf_pack:917")
	for i in 3:
		var base_p: Vector3
		if i < pts.size() and pts[i] is Vector3:
			base_p = pts[i] as Vector3
		else:
			var ang := float(i) * (TAU / 3.0)
			base_p = Vector3(center.x + cos(ang) * 7.5, center.y, center.z + sin(ang) * 7.5)
		base_p.y = _ground_y(base_p.x, base_p.z, center.y)

		var w_node := Node3D.new()
		w_node.name = "Wolf_" + ids[i]
		w_node.position = base_p
		pack_root.add_child(w_node)

		var body := _create_hit_collider(ids[i], "flesh", "hide", 0.44, 0.88, Vector3(0.0, 0.48, 0.0))
		w_node.add_child(body)

		var p_next := pts[(i + 1) % maxi(1, pts.size())] as Vector3 if not pts.is_empty() else center
		p_next.y = _ground_y(p_next.x, p_next.z, center.y)

		var rec := {
			"id": ids[i],
			"display_name": names[i],
			"kind": "wolf",
			"faction": "deepwood_wolves",
			"armor_type": "hide",
			"armor_dr": 0.05,
			"impact_material": "flesh",
			"hp": 58.0 if i == 0 else 46.0,
			"max_hp": 58.0 if i == 0 else 46.0,
			"poise": 22.0,
			"max_poise": 22.0,
			"attack_damage": 13.0 if i == 0 else 11.0,
			"attack_poise": 14.0,
			"windup_sec": 0.48,
			"active_sec": 0.16,
			"recover_sec": 0.62,
			"reach_m": 0.92,
			"move_speed": 4.2,
			"hostile": true,
			"aggro": false,
			"alive": true,
			"state": "patrol",
			"state_t": 0.0,
			"cooldown_t": 0.8 + float(i) * 0.25,
			"stagger_t": 0.0,
			"attack_connected": false,
			"pos": base_p,
			"home_pos": base_p,
			"yaw": float(i) * 2.1,
			"gait_phase": float(i) * 1.7,
			"patrol_points": [base_p, p_next, center],
			"patrol_idx": 0,
			"strafe_sign": 1.0 if (i % 2 == 0) else -1.0,
			"radius": 0.52,
			"height": 0.90,
			"head_y": 0.64,
			"node": w_node,
			"collider": body,
			"hits_taken": 0,
			"striker": BeastStriker.new(),
			"frame": "stand",
			"scale": 1.12 if i == 0 else 1.0,
			"target_slot": -1,
			"hurt_by_slot": -1,
			"hurt_at": -100.0,
			"corpse_t": -1.0,
		}
		_wolves.append(rec)
		_targets_by_id[ids[i]] = rec


## Lane DG perils: a wolf of another pack than the wood's (`pack`), for as long as it is wanted: the same record, body and
## brain (the row `as_id` of combat_enemies.json), a home of its own. The wood's pack neither wakes nor breaks off with it,
## nor it with them. Taken away again by remove_battle_beast.
func spawn_battle_beast(id: String, as_id: String, pack: String, at: Vector3, pack_home: Vector3, nm: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var like: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:994")
	for w: Dictionary in _wolves:
		if String(w["id"]) == as_id:
			like = w
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:997")
	if like.is_empty() or _encounters_root == null or _brain == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:999")
	var n := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1000")
	n.name = "Beast_" + id
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1001")
	n.position = at
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1002")
	_encounters_root.add_child(n)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1003")
	var body := _create_hit_collider(id, "flesh", "hide", 0.44, 0.88, Vector3(0.0, 0.48, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1004")
	n.add_child(body)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1005")
	_brain.aliases[id] = as_id
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1006")
	var rec := {"id": id, "display_name": nm, "pack": pack, "pack_home": pack_home, "hp": like["max_hp"], "poise": like["max_poise"], "aggro": false, "alive": true,
		"state": "patrol", "state_t": 0.0, "cooldown_t": 0.9, "stagger_t": 0.0, "attack_connected": false, "pos": at, "home_pos": at, "yaw": 0.0,
		"gait_phase": 0.0, "patrol_points": [at], "patrol_idx": 0, "strafe_sign": 1.0, "node": n, "collider": body, "hits_taken": 0, "striker": BeastStriker.new(),
		"frame": "stand", "target_slot": -1, "hurt_by_slot": -1, "hurt_at": -100.0, "corpse_t": -1.0}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1010")
	for k: String in ["kind", "faction", "armor_type", "armor_dr", "impact_material", "max_hp", "max_poise", "windup_sec", "active_sec", "recover_sec", "reach_m",
			"move_speed", "hostile", "radius", "height", "head_y", "scale"]:
		rec[k] = like[k]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1013")
	rec["attack_damage"] = float(like.get("base_damage", like["attack_damage"]))      # hunger is in it already
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1014")
	rec["attack_poise"] = float(like.get("base_poise", like["attack_poise"]))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1015")
	_wolves.append(rec)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1016")
	_targets_by_id[id] = rec
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spawn_battle_beast:1017")
	return rec


func remove_battle_beast(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = _targets_by_id.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_beast:1022")
	if not w.has("pack"):
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_beast:1024")
	_wolf_tokens.release(id, sim_time)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_beast:1025")
	_wolves.erase(w)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_beast:1026")
	_targets_by_id.erase(id)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_beast:1027")
	_brain.aliases.erase(id)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd remove_battle_beast:1028")
	(w["node"] as Node).queue_free()


## The wolves that hunt with `w`.
func _pack_of(w: Dictionary) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pack_of:1034")
	for o: Dictionary in _wolves:
		if String(o.get("pack", "")) == String(w.get("pack", "")):
			out.append(o)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pack_of:1037")
	return out


# ==============================================================================
# D. Woodland Red Stags (3 Graceful Sculpted Antlered Stags)
# ==============================================================================

func _build_woodland_stags(anchor: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var herd_root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_woodland_stags:1046")
	herd_root.name = "WoodlandRedStags"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_woodland_stags:1047")
	_encounters_root.add_child(herd_root)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_woodland_stags:1049")
	var center: Vector3 = anchor["center"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_woodland_stags:1050")
	var pts: Array = anchor.get("patrol_points", []) as Array
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_woodland_stags:1051")
	var names: Array[String] = [ScreenWords.w("valley.combat_encounters.great_red_hart"), ScreenWords.w("valley.combat_encounters.woodland_stag"), ScreenWords.w("valley.combat_encounters.glade_buck")]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_woodland_stags:1052")
	var ids: Array[String] = ["stag_hart", "stag_buck", "stag_yearling"]

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_woodland_stags:1054")
	for i in 3:
		var base_p: Vector3
		if i < pts.size() and pts[i] is Vector3:
			base_p = pts[i] as Vector3
		else:
			var ang := float(i) * (TAU / 3.0) + 0.5
			base_p = Vector3(center.x + cos(ang) * 9.0, center.y, center.z + sin(ang) * 9.0)
		base_p.y = _ground_y(base_p.x, base_p.z, center.y)

		var s_node := Node3D.new()
		s_node.name = "Stag_" + ids[i]
		s_node.position = base_p
		herd_root.add_child(s_node)

		var body := _create_hit_collider(ids[i], "flesh", "hide", 0.50, 1.35, Vector3(0.0, 0.78, 0.0))
		s_node.add_child(body)

		var rec := {
			"id": ids[i],
			"display_name": names[i],
			"kind": "stag",
			"faction": "woodland_deer",
			"armor_type": "hide",
			"armor_dr": 0.0,
			"impact_material": "flesh",
			"hp": 42.0 if i == 0 else 36.0,
			"max_hp": 42.0 if i == 0 else 36.0,
			"poise": 16.0,
			"max_poise": 16.0,
			"move_speed": 6.4,
			"hostile": false,
			"fleeing": false,
			"flee_timer": 0.0,
			"flee_dir": Vector3.FORWARD,
			"alive": true,
			"state": "grazing",
			"graze_phase": float(i) * 2.1,
			"gait_phase": float(i) * 1.4,
			"pos": base_p,
			"home_pos": base_p,
			"yaw": float(i) * 1.9,
			"radius": 0.58,
			"height": 1.45,
			"head_y": 1.25,
			"node": s_node,
			"collider": body,
			"hits_taken": 0,
			"frame": "stand",
			"scale": 1.0 if i == 0 else (0.94 if i == 1 else 0.86),
			"corpse_t": -1.0,
		}
		_stags.append(rec)
		_targets_by_id[ids[i]] = rec


static func _create_hit_collider(
	target_id: String,
	impact_mat: String,
	armor_type: String,
	radius: float,
	height: float,
	offset: Vector3
) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = "HitBody_" + target_id
	sb.collision_layer = HIT_COLLIDER_LAYER
	sb.collision_mask = 0
	sb.set_meta(&"combat_target_id", target_id)
	sb.set_meta(&"impact_material", impact_mat)
	sb.set_meta(&"armor_type", armor_type)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = maxf(height, radius * 2.1)
	cs.shape = cap
	cs.position = offset
	sb.add_child(cs)
	return sb


# ==============================================================================
# Core Deterministic Combat API
# ==============================================================================

## Resolves one of the hero's melee swings against the encounter targets (dummies, Ser Aldric, bandits, wolves,
## stags). Reach and arc are the weapon's own from data/combat/profiles.json (reach_m capsule centre to tip, arc_deg),
## the same numbers an enemy's swing is started from; the caller may pass what it already resolved:
##   moveset.reach_total_m  reach in metres before the target's radius (lunge and forgiveness included)
##   moveset.arc_deg        full swing arc in degrees
##   moveset.target_id      the target the caller's own reach, arc and wall test chose
## `attacker_slot` is the player slot that swung (the enemy remembers who hurt it).
func apply_player_melee_hit(
	origin: Vector3,
	forward: Vector3,
	moveset: Dictionary,
	attacker_pos: Vector3,
	attacker_slot: int = -1
) -> Dictionary:
	var fwd := Vector3(forward.x, 0.0, forward.z)
	fwd = fwd.normalized() if fwd.length_squared() > 1e-6 else Vector3(0.0, 0.0, -1.0)

	var arch := String(moveset.get("archetype", "arming_sword"))
	var tuned: Dictionary = CombatProfiles.resolve(arch, "tp") if CombatProfiles.has_archetype(arch) else {}
	var reach := float(moveset.get("reach_m", 1.0)) + float(CombatProfiles.doc().get("reach_offset_m", 0.55))
	if tuned.get("reach_m", null) != null:
		reach = float(tuned["reach_m"]) + float(tuned.get("lunge_m", 0.0)) * 0.5
	if moveset.has("reach_total_m"):
		reach = float(moveset["reach_total_m"])
	var arc_deg := float(moveset.get("arc_deg", tuned.get("arc_deg", 120.0)))
	var cone_cos := cos(deg_to_rad(arc_deg * 0.5))
	var raw_dmg := float(moveset.get("base_damage", 18.0))
	var dmg_mult := float(moveset.get("dmg_mult", 1.0))
	raw_dmg *= dmg_mult
	var ap := clampf(float(moveset.get("armor_pierce", 0.10)), 0.0, 0.90)
	var poise_dmg := float(moveset.get("poise_damage", 1.0)) * 18.0
	var guard_break := bool(moveset.get("guard_break", false))
	var hit_stop_ms := int(moveset.get("hit_stop_ms", 60))
	var want_id := String(moveset.get("target_id", ""))
	# cloud SK: the skill tree's keys for the weapon in the hero's hand, "<family>.<what>" for any of the six families
	# (SkWeaponFx resolves the family from the loadout; identity with no book or no perk). Bounded by each key's registry.
	var sk_host: Node = get_parent()
	var sk := {
		"damage_mult": SkWeaponFx.fx(sk_host, attacker_slot, ".damage_mult"),
		"stagger_add_s": SkWeaponFx.fx(sk_host, attacker_slot, ".stagger_add_s"),
		"kill_stamina": SkWeaponFx.fx(sk_host, attacker_slot, ".kill_stamina"),
		"shove_m": SkWeaponFx.fx(sk_host, attacker_slot, ".shove_m"),
		"guard_break": bool(moveset.get("heavy", false)) and SkWeaponFx.fx(sk_host, attacker_slot, ".guard_break") >= 1.0,
		"split": bool(moveset.get("heavy", false)) and SkWeaponFx.fx(sk_host, attacker_slot, ".act_split") >= 1.0,
		"through_guard": bool(moveset.get("riposte", false)) and SkWeaponFx.fx(sk_host, attacker_slot, ".riposte_through_guard") >= 1.0,
	}

	var best_target: Dictionary = {}
	var best_dist := 9999.0
	# Cloud T config: combat.friendly_fire. A soldier of the hero's own side is struck only when the blow meets no
	# foe, and then at the journey's share (off 0 = never, as before; reduced 0.35, the schema default; full 1.0).
	var ff := friendly_fire_mult()
	var best_friend: Dictionary = {}
	var best_friend_dist := 9999.0

	for tgt_v: Variant in _all_targets():
		var tgt: Dictionary = tgt_v as Dictionary
		if not bool(tgt.get("alive", false)) or not bool(tgt.get("present", true)):
			continue
		var friend := bool(tgt.get("friendly", false))
		if friend and ff <= 0.0:
			continue
		var tpos: Vector3 = tgt["pos"] as Vector3
		var to := Vector3(tpos.x - attacker_pos.x, 0.0, tpos.z - attacker_pos.z)
		var dist := to.length()
		if want_id != "":
			# The caller chose: only that one, with a little slack for the frame between its test and this call.
			if String(tgt["id"]) == want_id and dist <= reach + float(tgt.get("radius", 0.45)) + 0.35:
				if friend:
					best_friend = tgt
				else:
					best_target = tgt
				break
			continue
		if dist > reach + float(tgt.get("radius", 0.45)):
			continue
		if dist > 0.25 and (to / dist).dot(fwd) < cone_cos:
			continue
		if friend:
			if dist < best_friend_dist:
				best_friend_dist = dist
				best_friend = tgt
		elif dist < best_dist:
			best_dist = dist
			best_target = tgt

	var ally_struck := false
	if best_target.is_empty() and not best_friend.is_empty():
		best_target = best_friend
		ally_struck = true
		raw_dmg *= ff
		poise_dmg *= ff
	if best_target.is_empty():
		return {"hit": false, "target_id": "", "damage": 0.0, "hit_stop_ms": 0}

	var hit_pos := (best_target["pos"] as Vector3) + Vector3(0.0, float(best_target.get("height", 1.4)) * 0.62, 0.0)
	if moveset.get("contact_point", null) is Vector3:
		hit_pos = moveset["contact_point"]           # P3: where the edge met the body
	var is_crit := origin.y >= (best_target["pos"] as Vector3).y + float(best_target.get("head_y", 1.35)) * 0.92
	if ally_struck:
		sk = {}                                     # cloud SK: no perk on a blow that strays onto a friend
	else:
		raw_dmg *= float(sk["damage_mult"])
		guard_break = guard_break or bool(sk["guard_break"])
	var res := _apply_damage_to_target(best_target, {
		"raw_damage": raw_dmg,
		"armor_pierce": ap,
		"poise_damage": poise_dmg,
		"guard_break": guard_break,
		"hit_stop_ms": hit_stop_ms,
		"hit_pos": hit_pos,
		"heavy": bool(moveset.get("heavy", false)),
		"hit_dir": fwd,
		"is_headshot": is_crit,
		"source": "friendly_fire" if ally_struck else "melee",
		"archetype": arch,
		"attacker_slot": attacker_slot,
		"attacker_pos": attacker_pos,
		"style": String(moveset.get("style", "simple")),
		"swing": String(moveset.get("swing", "")),
		"windup_s": float(moveset.get("windup_s", 1.0)),
		"sk": sk,
	})
	# cloud SK: after the blow, what the tree's keys do with it: a kill gives stamina back, a landed blow drives the
	# foe back (walls and ground still hold him, nudge_target).
	if bool(res.get("hit", false)) and not sk.is_empty():
		if bool(res.get("defeated", false)) and float(sk["kill_stamina"]) > 0.0:
			var who: Variant = sk_host.call(&"fight_actor", SkWeaponFx.slot_of(sk_host, attacker_slot)) if sk_host != null and sk_host.has_method(&"fight_actor") else null
			if who is RigActor and (who as RigActor).vitals != null:
				var vt := (who as RigActor).vitals
				var before := vt.stamina
				vt.stamina = minf(vt.max_stamina, vt.stamina + float(sk["kill_stamina"]))
				res["sk_stamina_given"] = vt.stamina - before
		if not bool(res.get("defeated", false)) and not bool(res.get("blocked", false)) and float(sk["shove_m"]) > 0.0:
			nudge_target(String(res["target_id"]), fwd * float(sk["shove_m"]))
			res["sk_shoved_m"] = float(sk["shove_m"])
	return res


## Handles `RangedArrowProjectile.impacted(hit_info)` cleanly for both bow arrows and elemental spell bolts!
func register_projectile_hit(hit_info: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hit_pos: Vector3 = hit_info.get("position", Vector3.ZERO) as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd register_projectile_hit:1280")
	projectile_landed.emit(hit_pos)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd register_projectile_hit:1281")
	var collider: Variant = hit_info.get("collider", null)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd register_projectile_hit:1282")
	var target: Dictionary = {}

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd register_projectile_hit:1284")
	if collider is Node and is_instance_valid(collider):
		var col_node := collider as Node
		var cid := String(col_node.get_meta(&"combat_target_id", ""))
		if not cid.is_empty() and _targets_by_id.has(cid):
			target = _targets_by_id[cid] as Dictionary

	# Spatial fallback if projectile hit near a target (useful in deterministic tests & area sweeps).
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd register_projectile_hit:1291")
	if target.is_empty():
		var best_d := 1.45
		for tgt_v: Variant in _all_targets():
			var tgt: Dictionary = tgt_v as Dictionary
			if not bool(tgt.get("alive", false)):
				continue
			var tp: Vector3 = tgt["pos"] as Vector3
			var center_p := tp + Vector3(0.0, float(tgt.get("height", 1.3)) * 0.52, 0.0)
			var d := hit_pos.distance_to(center_p)
			if d < best_d:
				best_d = d
				target = tgt

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd register_projectile_hit:1304")
	if target.is_empty():
		return {"hit": false, "target_id": "", "damage": 0.0, "impact_material": String(hit_info.get("impact_material", "stone"))}

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd register_projectile_hit:1307")
	var is_hs := bool(hit_info.get("is_headshot", false)) or hit_pos.y >= (target["pos"] as Vector3).y + float(target.get("head_y", 1.35))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd register_projectile_hit:1308")
	var variant := String(hit_info.get("variant", "arrow"))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd register_projectile_hit:1309")
	var hit_dir := -(hit_info.get("normal", Vector3.FORWARD) as Vector3)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd register_projectile_hit:1310")
	if hit_dir.length_squared() < 1e-6:
		hit_dir = Vector3.FORWARD
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd register_projectile_hit:1312")
	var iron: Dictionary = SpellField.on_iron(SpellField.school_of(String(hit_info.get("element", ""))), String(target.get("armor_type", ""))) if variant == "spell_bolt" else {}   # cloud SK magic
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd register_projectile_hit:1313")
	return _apply_damage_to_target(target, {
		"raw_damage": float(hit_info.get("damage", 22.0)) * float(iron.get("mult", 1.0)),
		"armor_pierce": maxf(float(hit_info.get("armor_pierce", 0.25)), float(iron.get("pierce", 0.0))),
		"poise_damage": float(SpellCraft.known_bolt("poise", 22.0)) if variant == "spell_bolt" else 16.0,   # cloud SK magic
		"guard_break": variant == "spell_bolt" and bool(SpellCraft.known_bolt("breaks_guard", true)),
		"hit_stop_ms": 50,
		"hit_pos": hit_pos,
		"hit_dir": hit_dir.normalized(),
		"is_headshot": is_hs,
		"source": variant,
		"archetype": "spell_staff" if variant == "spell_bolt" else "recurve_bow",
	})


## P5 war band: one blow of an allied fighter (ValleyWarBand) on `target_id`, resolved by the same rules as the
## hero's own (armour and pierce, a raised shield, poise and stagger, the fall, the loot). `p`: {damage,
## armor_pierce, poise_damage, guard_break, heavy, from: Vector3 (the striker's feet), dir, reach_m, row_slot (the
## member's WarBand.row_slot: the struck enemy turns on him), credit: {slot, member, name, ...}}. The result is sent
## on `ally_hit`, never on combat_hit. {hit: false} when the target is gone, out of reach or not in front.
func apply_ally_melee_hit(target_id: String, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var tgt: Dictionary = _targets_by_id.get(target_id, {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd apply_ally_melee_hit:1334")
	if tgt.is_empty() or not bool(tgt.get("alive", false)) or not bool(tgt.get("present", true)):
		return {"hit": false, "target_id": target_id, "reason": "gone"}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd apply_ally_melee_hit:1336")
	var kind := String(tgt.get("kind", ""))
	# A battle soldier is struck by the other side only (the war band is the player's side, "a").
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd apply_ally_melee_hit:1338")
	var foe_soldier := kind == "soldier" and String(tgt.get("side", "")) != String(p.get("side", "a"))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd apply_ally_melee_hit:1339")
	if not (kind in ["bandit", "wolf"]) and not foe_soldier:
		return {"hit": false, "target_id": target_id, "reason": ScreenWords.w("valley.combat_encounters.not_hostile")}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd apply_ally_melee_hit:1341")
	var from: Vector3 = p.get("from", tgt["pos"]) as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd apply_ally_melee_hit:1342")
	var tpos: Vector3 = tgt["pos"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd apply_ally_melee_hit:1343")
	var d := _flat_dist(from, tpos)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd apply_ally_melee_hit:1344")
	if d > float(p.get("reach_m", 1.6)) + float(tgt.get("radius", 0.45)):
		return {"hit": false, "target_id": target_id, "reason": "reach"}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd apply_ally_melee_hit:1346")
	var fwd: Vector3 = p.get("dir", Vector3.ZERO) as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd apply_ally_melee_hit:1347")
	var to := Vector3(tpos.x - from.x, 0.0, tpos.z - from.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd apply_ally_melee_hit:1348")
	if fwd.length_squared() > 1e-6 and d > 0.25 and (to / d).dot(Vector3(fwd.x, 0.0, fwd.z).normalized()) < cos(deg_to_rad(float(p.get("arc_deg", 110.0)) * 0.5)):
		return {"hit": false, "target_id": target_id, "reason": "arc"}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd apply_ally_melee_hit:1350")
	return _apply_damage_to_target(tgt, {
		"raw_damage": float(p.get("damage", 12.0)),
		"armor_pierce": float(p.get("armor_pierce", 0.1)),
		"poise_damage": float(p.get("poise_damage", 14.0)),
		"guard_break": bool(p.get("guard_break", false)),
		"hit_stop_ms": 0,
		"hit_pos": tpos + Vector3(0.0, float(tgt.get("height", 1.4)) * 0.62, 0.0),
		"heavy": bool(p.get("heavy", false)),
		"hit_dir": to.normalized() if d > 0.01 else Vector3.FORWARD,
		"is_headshot": false,
		"source": "ally_melee",
		"attacker_slot": int(p.get("row_slot", -1)),
		"attacker_pos": from,
		"credit": (p.get("credit", {}) as Dictionary).duplicate(),
	})


func _apply_damage_to_target(target: Dictionary, params: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var tid := String(target["id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1369")
	var kind := String(target["kind"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1370")
	var raw_dmg := maxf(1.0, float(params.get("raw_damage", 18.0)))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1371")
	var ap := clampf(float(params.get("armor_pierce", 0.10)), 0.0, 0.90)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1372")
	var armor_dr := clampf(float(target.get("armor_dr", 0.0)) - float(target.get("sf_bare", 0.0)), 0.0, 0.85)   # cloud SK magic: eaten armour
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1373")
	var poise_dmg := float(params.get("poise_damage", 16.0))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1374")
	var guard_break := bool(params.get("guard_break", false))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1375")
	var is_hs := bool(params.get("is_headshot", false))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1376")
	var hit_pos: Vector3 = params.get("hit_pos", (target["pos"] as Vector3) + Vector3(0.0, 1.0, 0.0)) as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1377")
	var hit_dir: Vector3 = params.get("hit_dir", Vector3.FORWARD) as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1378")
	var hit_stop_ms := int(params.get("hit_stop_ms", 60))

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1380")
	if kind == "duelist" and not bool(target.get("present", true)):
		return {"hit": false, "target_id": tid, "reason": "away"}
	# A bout is asked for (start_sparring_duel). A cut at him outside one, a swing still in the air as he yields among
	# them, starts none and hurts nobody.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1384")
	if kind == "duelist" and not bool(target.get("spar_active", false)):
		if String(target["state"]) == "idle":
			var n := int(target.get("strays", 0)) + 1 if sim_time - float(target.get("stray_at", -1000.0)) < STRAYS_FORGOTTEN_S else 1
			target["strays"] = n
			target["stray_at"] = sim_time
			duelist_said.emit(ScreenWords.w("valley.combat_encounters.ser_aldric_turns_the_blow_aside") + (ScreenWords.w("valley.combat_encounters.ask_first_and_i_will_cross") if n == 1
				else ScreenWords.w("valley.combat_encounters.twice_now_put_it_up_or_i_call") if n == 2 else ScreenWords.w("valley.combat_encounters.watch_to_the_yard")), n % 3 == 0)
		return {"hit": false, "target_id": tid, "reason": "no_bout"}

	# Check enemy shield block
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1394")
	var blocked := false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1395")
	var guard_broken := false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1396")
	var body := target.get("actor", null) as EncounterActor
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1397")
	if body != null and not is_instance_valid(body):
		body = null
	# A heavy swing in its active frames is not stopped by a light blow (hyper-armour, as for the hero).
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1400")
	if body != null and body.fsm.hyper_armour():
		poise_dmg *= 0.3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1402")
	var guarded := bool(target.get("blocking", false))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1403")
	var sk_p: Dictionary = params.get("sk", {}) if params.get("sk") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1404")
	var sk_stagger := float(sk_p.get("stagger_add_s", 0.0))   # cloud SK: <family>.stagger_add_s (apply_player_melee_hit)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1405")
	if guarded and bool(sk_p.get("through_guard", false)):
		guarded = false                             # cloud SK: <family>.riposte_through_guard: the riposte goes past the shield
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1407")
	if guarded and String(params.get("style", "simple")) == "directional":
		# He guards the side he reads or guesses; a cut from another side goes past his shield.
		var from_side := StringName(String(params.get("swing", "")))
		guarded = CombatRules.npc_guards(from_side, float(params.get("windup_s", 1.0)), float(target.get("skill", 0.5)),
			StringName(String(target.get("last_cut", ""))), hash([tid, int(target.get("hits_taken", 0))]))
		target["last_cut"] = String(from_side)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1413")
	if guarded and bool(sk_p.get("split", false)) and SkFoeActs.split_shield(target):
		guard_break = true                          # cloud SK act: heavy.act_split: the shield is in two, and gone
		sk_p["shield_split"] = true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1416")
	if guarded and String(target.get("state", "")) != "staggered":
		if guard_break or poise_dmg >= 28.0:
			_stagger_target(target, float(CombatImpactFeel.stagger_rule().get("guard_break_s", 1.0)) + sk_stagger)
			guard_broken = true
		else:
			blocked = true
			raw_dmg *= 0.28
			poise_dmg *= 0.55
			if kind == "duelist" or kind == "bandit":
				# P3: a blow on a raised shield is answered at once: swinging into a guard is punished (Ser Aldric
				# teaches it; the road's bandits enforce it).
				target["cooldown_t"] = minf(float(target.get("cooldown_t", 0.0)), 0.15)

	# Effective damage after armor DR mitigated by weapon armor_pierce
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1430")
	var eff_dr := clampf(armor_dr * (1.0 - ap), 0.0, 0.85)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1431")
	var crit_mult := 1.35 if (is_hs and kind != "dummy") else 1.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1432")
	var final_dmg := snappedf(maxf(1.0, raw_dmg * crit_mult * (1.0 - eff_dr)), 0.1)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1433")
	var dmg_ratio := snappedf(final_dmg / maxf(0.1, raw_dmg * crit_mult), 0.001)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1435")
	target["hits_taken"] = int(target.get("hits_taken", 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1436")
	target["last_damage"] = final_dmg

	# Where the blow landed. The sparks themselves are the shared feedback VFX's (CombatFeedbackVfx, at most 8 cubes
	# an event): whoever listens to combat_hit draws them, so this file throws none of its own.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1440")
	var spark_pos := hit_pos
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1441")
	var imp_mat := String(target.get("impact_material", "flesh"))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1442")
	var sparks_spawned := 0

	# Physical wobble impulse for Training Yard Armor Test Dummies!
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1445")
	if kind == "dummy":
		var axis := Vector3.UP.cross(Vector3(hit_dir.x, 0.0, hit_dir.z))
		if axis.length_squared() < 1e-5:
			axis = Vector3.RIGHT
		target["wobble_axis"] = axis.normalized()
		target["wobble_vel"] = clampf(float(target.get("wobble_vel", 0.0)) + 3.4 + final_dmg * 0.08, -9.0, 9.0)

	# Apply HP & poise damage to live combatants & wildlife
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1453")
	var staggered := guard_broken
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1454")
	var defeated := false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1455")
	var spar_yielded := false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1456")
	var drop_info: Dictionary = {}

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1458")
	if kind != "dummy":
		target["hp"] = maxf(0.0, float(target["hp"]) - final_dmg)
		target["poise"] = float(target["poise"]) - poise_dmg
		# Who did it: the enemy turns on the slot that hurt it (spec 5.2).
		var by_slot := int(params.get("attacker_slot", -1))
		if by_slot < 0 and not _rows.is_empty():
			var from_p: Vector3 = params.get("attacker_pos", hit_pos) as Vector3
			by_slot = int(_nearest_row(from_p, _rows).get("slot", -1))
		target["hurt_by_slot"] = by_slot
		target["hurt_at"] = sim_time
		if body != null and not blocked:
			body.react_hit(Vector3(hit_dir.x, 0.0, hit_dir.z), 0.6 if final_dmg < 20.0 else 1.1)
		if bool(target.get("hostile", false)):
			target["aggro"] = true
			if kind == "bandit":
				_alert_bandit_camp()
			elif kind == "wolf":
				_alert_wolf_pack(tid)
		elif kind == "stag":
			target["fleeing"] = true
			target["flee_timer"] = 8.0
			target["flee_dir"] = Vector3(hit_dir.x, 0.0, hit_dir.z).normalized()

		if float(target["poise"]) <= 0.0:
			target["poise"] = float(target["max_poise"])
			var pb_s := float(CombatImpactFeel.stagger_rule().get("poise_break_s", 0.95))
			_stagger_target(target, (maxf(pb_s, _brain.stagger_min_s()) if _brain != null else pb_s) + sk_stagger)
			staggered = true
		if FoeCaster.hit(target, final_dmg, staggered) and not staggered:   # cloud SK magic: a real blow breaks his spell and opens him
			_stagger_target(target, FoeCaster.of(target).open_s() + sk_stagger)
			staggered = true

		# Ser Aldric friendly spar yield at <= 15% HP (NEVER fatal!)
		if kind == "duelist" and float(target["hp"]) <= float(target["max_hp"]) * SPAR_YIELD_HP_RATIO:
			spar_yielded = true
			target["spar_active"] = false
			_release_tokens(tid)
			target["state"] = "yielded"
			target["state_t"] = 0.0
			target["blocking"] = false
			if body != null:
				body.fsm.revive()
				body.spec = {}
			target["hp"] = float(target["max_hp"])
			target["poise"] = float(target["max_poise"])
			_spar_victories += 1
			if target.get("trail") is WeaponTrailVfx:
				(target["trail"] as WeaponTrailVfx).end_swing()
			spar_completed.emit({
				"duelist_id": tid,
				"display_name": String(target["display_name"]),
				"result": "player_victory",
				"restore_player_vitals": true,
				"victories": _spar_victories,
			})
		elif kind != "duelist" and float(target["hp"]) <= 0.0:
			defeated = true
			target["alive"] = false
			target["state"] = "defeated"
			target["blocking"] = false
			if target.get("trail") is WeaponTrailVfx:
				(target["trail"] as WeaponTrailVfx).end_swing()
			var col: StaticBody3D = target.get("collider", null) as StaticBody3D
			if col != null and is_instance_valid(col):
				col.collision_layer = 0
			_release_tokens(tid)
			if _wolf_tokens != null:
				_wolf_tokens.release(tid, sim_time)
			target["corpse_t"] = _CORPSE_S
			if body != null:
				# The body topples where it stood and lies a while before it is taken off the field.
				# A heavy blow throws him back; so does any blow from arm's reach (he would crumple into the lens).
				var near := params.get("attacker_pos", null) is Vector3 and _flat_dist(params["attacker_pos"], target["pos"]) < 1.7
				if (bool(params.get("heavy", false)) or near) and body.anim != null:
					body.anim.last_hit_strength = maxf(body.anim.last_hit_strength, 1.2)
				body.fall(Vector3(hit_dir.x, 0.0, hit_dir.z))
			if kind == "bandit" and not bool(target.get("loot_dropped", false)):
				target["loot_dropped"] = true
				drop_info = _spawn_loot_drop(target)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1538")
	_hit_seq += 1
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1539")
	var result := {
		"hit": true,
		"hit_seq": _hit_seq,
		"target_id": tid,
		"target_name": String(target["display_name"]),
		"target_kind": kind,
		"armor_type": String(target.get("armor_type", "none")),
		"armor_dr": armor_dr,
		"effective_dr": snappedf(eff_dr, 0.001),
		"damage": final_dmg,
		"raw_damage": snappedf(raw_dmg * crit_mult, 0.1),
		"damage_ratio": dmg_ratio,
		"hp": snappedf(float(target["hp"]), 0.1),
		"max_hp": float(target["max_hp"]),
		"blocked": blocked,
		"guard_broken": guard_broken,
		"staggered": staggered,
		"is_headshot": is_hs,
		"defeated": defeated,
		"spar_yielded": spar_yielded,
		"hit_stop_ms": hit_stop_ms,
		"spark_pos": spark_pos,
		"sparks_spawned": sparks_spawned,
		"impact_material": imp_mat,
		"loot_drop": drop_info,
		"source": String(params.get("source", "melee")),
	}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1566")
	if not sk_p.is_empty():
		result["sk"] = sk_p.duplicate()             # cloud SK: the tree's numbers this blow carried (tests, fight log)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1568")
	if params.has("credit"):
		result["credit"] = params["credit"]          # P5: a war band member's blow (apply_ally_melee_hit)
		ally_hit.emit(result)
		return result
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1572")
	_last_hit_target_id = tid
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1573")
	_last_hit_event = result.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1574")
	combat_hit.emit(result)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _apply_damage_to_target:1575")
	return result


## Resolves player block or timed parry against an incoming strike by rule, without a body (a helper kept for tools
## and old tests; live blows go through RigActor.receive_hit, see _report_blow).
func try_player_block_or_parry(
	incoming_damage: float,
	incoming_poise: float,
	is_timed_parry: bool,
	attacker_id: String,
	hit_pos: Vector3 = Vector3.ZERO
) -> Dictionary:
	var attacker: Dictionary = _targets_by_id.get(attacker_id, {}) as Dictionary
	var spark_at := hit_pos
	if spark_at == Vector3.ZERO and not attacker.is_empty():
		spark_at = (attacker["pos"] as Vector3) + Vector3(0.0, 1.25, 0.0)

	if is_timed_parry:
		_parry_seq += 1
		if not attacker.is_empty() and bool(attacker.get("alive", false)):
			_stagger_target(attacker, 1.20)
			attacker["attack_connected"] = true
		var pinfo := {
			"result": "parry",
			"parry_seq": _parry_seq,
			"attacker_id": attacker_id,
			"attacker_name": String(attacker.get("display_name", attacker_id)),
			"player_damage": 0.0,
			"stamina_cost": 4.0,
			"attacker_staggered": not attacker.is_empty(),
			"hit_stop_ms": 85,
			"spark_pos": spark_at,
			"sparks_spawned": 0,
		}
		parry_triggered.emit(pinfo)
		return pinfo

	var guard_broken := bool(attacker.get("guard_break", false)) and incoming_poise >= 30.0
	var chip_dmg := snappedf(incoming_damage * (0.45 if guard_broken else 0.12), 0.1)
	return {
		"result": "guard_broken" if guard_broken else "blocked",
		"attacker_id": attacker_id,
		"attacker_name": String(attacker.get("display_name", attacker_id)),
		"player_damage": chip_dmg,
		"stamina_cost": 22.0 if guard_broken else maxf(8.0, incoming_poise * 0.6),
		"attacker_staggered": false,
		"guard_broken": guard_broken,
		"hit_stop_ms": 65 if guard_broken else 45,
		"spark_pos": spark_at,
		"sparks_spawned": 0,
	}


# ==============================================================================
# Targets: every local player slot, never a singleton
# ==============================================================================

## Who the enemies may fight: one row per player slot, {slot, actor: RigActor, sprinting, gait, untouchable}. Call it
## before EVERY tick_encounters: the rows are good for that one tick and then dropped, so a caller that stops
## registering (a tool or a test that drives tick_encounters with a position) gets the stand-in body again, never a
## stale actor. `untouchable` marks a body that is getting up: blows pass through.
func set_player_targets(rows: Array) -> void:
	var zzt := Time.get_ticks_usec()
	_player_targets = rows


## This tick's target rows. With no registered actor (tools and tests that drive tick_encounters with a position and
## two booleans) one stand-in body is put at `player_pos`, so there is still exactly one way a blow is resolved.
func _target_rows(player_pos: Vector3, blocking: bool, parry_window: bool, sprinting: bool) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1644")
	for r_v: Variant in _player_targets:
		if not (r_v is Dictionary):
			continue
		var r := r_v as Dictionary
		var a_v: Variant = r.get("actor", null)
		if typeof(a_v) != TYPE_OBJECT or not is_instance_valid(a_v) or not (a_v is RigActor):
			continue
		var a := a_v as RigActor
		if not a.is_inside_tree():
			continue
		out.append({"slot": int(r.get("slot", a.slot)), "actor": a, "pos": a.global_position,
			"sprinting": bool(r.get("sprinting", a.sprint)), "gait": String(r.get("gait", "")),
			"untouchable": bool(r.get("untouchable", false)), "held": bool(r.get("held", false)), "down": a.is_down(), "proxy": false,
			"eyes": float(r.get("eyes", 1.0)), "scent": float(r.get("scent", 1.0))})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1658")
	var allies: Array = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1659")
	if ally_rows_fn.is_valid():
		var a_rows: Variant = ally_rows_fn.call()
		if a_rows is Array:
			allies = a_rows
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1663")
	if not out.is_empty():
		return out + allies
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1665")
	_ensure_proxy()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1666")
	if _proxy == null:
		return out + allies
	# The stand-in faces whoever is nearest and hostile, holds its guard as the booleans say, and never tires.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1669")
	var yaw := _proxy.rotation.y
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1670")
	var best_d := 30.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1671")
	for t_v: Variant in _all_targets():
		var t := t_v as Dictionary
		if not bool(t.get("alive", false)) or not (bool(t.get("aggro", false)) or bool(t.get("spar_active", false))):
			continue
		var tp: Vector3 = t["pos"]
		var d := _flat_dist(tp, player_pos)
		if d < best_d and d > 0.05:
			best_d = d
			yaw = atan2(tp.x - player_pos.x, tp.z - player_pos.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1680")
	if _proxy.is_down():
		_proxy.revive(player_pos, yaw)
		_proxy.collision_layer = 0
		for hb_v: Variant in _proxy._hurt_areas():
			(hb_v as Hurtbox).collision_layer = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1685")
	_proxy.global_position = player_pos
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1686")
	_proxy.rotation.y = yaw
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1687")
	_proxy.face_yaw = yaw
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1688")
	_proxy.vitals.reset()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1689")
	_proxy.fsm.hitstop = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1690")
	_proxy.fsm.revive()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1691")
	if blocking or parry_window:
		_proxy.fsm.set_block(true)
		_proxy._block_t = 0.0 if parry_window else 99.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1694")
	out.append({"slot": 0, "actor": _proxy, "pos": player_pos, "sprinting": sprinting, "gait": "", "untouchable": false, "down": false, "proxy": true})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _target_rows:1695")
	return out + allies


func _ensure_proxy() -> void:
	var zzt := Time.get_ticks_usec()
	if _proxy != null and is_instance_valid(_proxy):
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1701")
	_proxy = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1702")
	if not is_inside_tree() or _encounters_root == null or _style == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1704")
	var look: NpcLook = NpcAssembler.look_for({person_seed = 4242, lineage_seed = 17, culture = &"hearthfolk", role = &"commoner",
		wealth = &"common", sex = &"m", age_band = &"adult"}, {culture = &"hearthfolk", wealth = &"common", variety = 0.0, gore = "off"})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1706")
	var a := RigActor.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1707")
	a.name = "TargetStandIn"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1708")
	a.between_ticks = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1709")
	a.standalone = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1710")
	a.slot = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1711")
	_encounters_root.add_child(a)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1712")
	a.setup(NpcAssembler.build_rig_desc(look), _style, RigBake.material(), null, &"", 990001)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1713")
	a.collision_layer = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1714")
	a.collision_mask = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1715")
	for hb_v: Variant in a._hurt_areas():
		(hb_v as Hurtbox).collision_layer = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1717")
	a.rig.set_pose(a.anim.evaluate(0.016))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1718")
	a.visible = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _ensure_proxy:1719")
	_proxy = a


func _row_actors(rows: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _row_actors:1724")
	for r: Dictionary in rows:
		if r.has("fighter_id"):
			continue                                 # a battle soldier: his blows are resolved by rule (valley_battle.gd)
		out.append(r["actor"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _row_actors:1728")
	return out


func _untouchables(rows: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _untouchables:1733")
	for r: Dictionary in rows:
		if bool(r["untouchable"]) or bool(r.get("held", false)):
			out[r["actor"]] = true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _untouchables:1736")
	return out


## Play review 7: the crag's men leave be a player standing in a truce zone (the chief's parley).
func set_truce(id: String, at: Vector3, radius_m: float) -> void:
	var zzt := Time.get_ticks_usec()
	truce_zones[id] = [at, radius_m]


func clear_truce(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	truce_zones.erase(id)


func in_truce(pos: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	for z_v: Variant in truce_zones.values():
		var z: Array = z_v
		if _flat_dist(pos, z[0] as Vector3) <= float(z[1]):
			return true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd in_truce:1753")
	return false


func _nearest_row(pos: Vector3, rows: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _nearest_row:1758")
	var bd := INF
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _nearest_row:1759")
	for r: Dictionary in rows:
		var d := _flat_dist(pos, r["pos"] as Vector3)
		if d < bd:
			bd = d
			best = r
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _nearest_row:1764")
	return best


## The target of one enemy (spec 5.2): the slot that hurt it in the last few seconds, otherwise the nearest one on its
## feet, with a little stickiness so two players side by side do not make it dither.
func _pick_target(f: Dictionary, rows: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if rows.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pick_target:1772")
	var pos: Vector3 = f["pos"]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pick_target:1773")
	var cur := int(f.get("target_slot", -1))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pick_target:1774")
	var recent := float((_brain.doc.get("states", {}) as Dictionary).get("recent_damage_s", 5.0)) if _brain != null else 5.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pick_target:1775")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pick_target:1776")
	var best_score := INF
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pick_target:1777")
	for r: Dictionary in rows:
		if bool(r.get("ally", false)) and not bool(f.get("hostile", true)):
			continue                                 # Ser Aldric spars with the hero, not with his band
		var score := _flat_dist(pos, r["pos"] as Vector3)
		if bool(r["down"]):
			score += 500.0
		if int(r["slot"]) == cur:
			score -= 2.0
		if int(r["slot"]) == int(f.get("hurt_by_slot", -1)) and sim_time - float(f.get("hurt_at", -100.0)) <= recent:
			score -= 100.0
		if score < best_score:
			best_score = score
			best = r
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pick_target:1790")
	if best.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pick_target:1792")
	if int(best["slot"]) != cur:
		_release_tokens(String(f["id"]))
		f["target_slot"] = int(best["slot"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pick_target:1795")
	return best


## One token pool per target slot (spec 5.6). The journey's combat.max_attackers (when set above 0) is how many foes may
## hold a melee token on one target; at 0 or unset the cap comes from combat.difficulty (combat_enemies.json
## melee_by_difficulty, CombatRules.max_attackers_for); untouched, the "normal" pool as before (cloud T config).
func _pool_for(slot: int) -> CombatBrain.TokenPool:
	var zzt := Time.get_ticks_usec()
	if not _tokens_by_slot.has(slot):
		var ov := preload("res://core/journey_knobs.gd").of_node(self) if is_inside_tree() else {}
		var pool := _brain.new_token_pool("normal")
		if ov.has("combat.max_attackers") or ov.has("combat.difficulty"):
			pool.melee_cap = CombatRules.max_attackers_for(ov)
		_tokens_by_slot[slot] = pool
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pool_for:1808")
	return _tokens_by_slot[slot] as CombatBrain.TokenPool


func _release_tokens(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	for slot: Variant in _tokens_by_slot.keys():
		(_tokens_by_slot[slot] as CombatBrain.TokenPool).release(id, sim_time)


## An enemy blow that touched a body: RigActor.receive_hit has already resolved it (info.result). This reports it.
func _on_fighter_blow(info: Dictionary, f: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_report_blow(info, f, "")


func _report_blow(info: Dictionary, src: Dictionary, source: String) -> void:
	var zzt := Time.get_ticks_usec()
	var result := String(info.get("result", "hit"))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1823")
	if result == "dead":
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1825")
	var target := info.get("target") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1826")
	if target != null and is_instance_valid(target) and target.has_meta(&"warband_member"):
		# A war band member took it: RigActor.receive_hit has resolved it on his body and his band hears it there
		# (hit_taken). It is not the local player's blow to feel, so nothing is sent on.
		src["attack_connected"] = true
		swept_blows += 1
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1832")
	var lost := float(info.get("hp_lost", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1833")
	var is_proxy := _proxy != null and target == _proxy
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1834")
	var res := result
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1835")
	match result:
		"guard_break": res = "guard_broken"
		"parried": res = "parry"
		"downed", "killed": res = "hit"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1839")
	swept_blows += 1
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1840")
	swing_results[res] = int(swing_results.get(res, 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1841")
	if is_proxy:
		_proxy_damage += lost
	else:
		_damage_applied += lost
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1845")
	var at: Vector3 = info.get("point", (src.get("pos", Vector3.ZERO) as Vector3) + Vector3(0.0, 1.2, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1846")
	var ev := {
		"result": res,
		"attacker_id": String(src.get("id", "")),
		"attacker_name": String(src.get("display_name", "")),
		"attack_id": String(info.get("attack_id", "")),
		"player_damage": snappedf(lost, 0.1) if is_proxy else 0.0,      # a registered actor has already lost it
		"damage_applied": lost,
		"target_slot": target.slot if target != null else -1,
		"stamina_cost": 0.0,                                           # receive_hit charged the guard
		"hit_pos": at,
		"spark_pos": at,
		"hit_stop_ms": 65 if res == "guard_broken" else 45,
		"guard_broken": res == "guard_broken",
		"downed": result == "downed" or result == "killed",
		"zone": String(info.get("zone", "")),
		"counter": bool(info.get("counter", false)) and res == "hit",
		"swept": true,
		"sparks_spawned": 0,
	}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1865")
	if source != "":
		ev["source"] = source
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1867")
	if res == "blocked" or res == "guard_broken":
		src["player_blocks"] = int(src.get("player_blocks", 0)) + 1
		src["player_dodges"] = 0
	elif res == "hit":
		src["player_blocks"] = 0
		src["player_dodges"] = 0
	elif res == "dodged":       # b-combat-sys: rolls in a row draw a delayed strike (combat_systems.json ai_reactions)
		src["player_dodges"] = int(src.get("player_dodges", 0)) + 1
		src["player_blocks"] = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1876")
	if res in ["blocked", "parried", "parry", "dodged"] and bool(src.get("spar_active", false)):
		src["met"] = int(src.get("met", 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1878")
	if res == "guard_broken" and bool(src.get("spar_active", false)) and target != null and target.guard_broken_row() == 2 and not bool(src.get("said_press", false)):
		src["said_press"] = true
		duelist_said.emit(ScreenWords.w("valley.combat_encounters.twice_i_have_beaten_that_guard"), false)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1881")
	src["attack_connected"] = true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1882")
	if res == "parry":
		_parry_seq += 1
		if not src.is_empty() and bool(src.get("alive", false)) and source == "":
			var pr_s := float(CombatImpactFeel.stagger_rule().get("parry_s", 1.2))
			_stagger_target(src, maxf(pr_s, _brain.stagger_min_s()) if _brain != null else pr_s)
		ev["parry_seq"] = _parry_seq
		ev["attacker_staggered"] = source == ""
		ev["hit_stop_ms"] = 85
		parry_triggered.emit(ev)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1891")
	_events.append(ev)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _report_blow:1892")
	enemy_attack_resolved.emit(ev)


## Staggers an encounter enemy for `t` seconds: the record's clock, and its FSM so the body shows it and the swing in
## progress ends.
func _stagger_target(target: Dictionary, t: float) -> void:
	var zzt := Time.get_ticks_usec()
	var id := String(target.get("id", ""))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1899")
	_release_tokens(id)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1900")
	if _wolf_tokens != null:
		_wolf_tokens.release(id, sim_time)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1902")
	target["state"] = "staggered"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1903")
	target["stagger_t"] = t
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1904")
	target["blocking"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1905")
	target["swing_done"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1906")
	target["committed"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1907")
	target["darting"] = ""
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1908")
	if target.get("trail") is WeaponTrailVfx:
		(target["trail"] as WeaponTrailVfx).end_swing()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1910")
	var actor := target.get("actor", null) as EncounterActor
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1911")
	if actor != null and is_instance_valid(actor):
		actor.fsm.hitstop = 0.0
		actor.stagger_for(t)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1914")
	var striker := target.get("striker", null) as BeastStriker
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _stagger_target:1915")
	if striker != null:
		striker.fsm.hitstop = 0.0
		striker.stagger(t)


## Candidate rows for the camera's lock-on, the melee reach test and the telegraph marks (camera request 12):
## {id, encounter_id, point, feet, pos, height, valid, kind, name, hp, max_hp, state, windup_frac, windup_sec, heavy,
## node, radius, yaw, hostile, aggro, impact_material, target_slot}. `lockable_only` leaves the deer out (they flee;
## nobody locks on to one). `slot` is the asking player's slot: rows are the same for every slot today.
func get_lock_on_candidates(_slot: int = 0, lockable_only := true) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_lock_on_candidates:1926")
	for t_v: Variant in _all_targets():
		var t := t_v as Dictionary
		var kind := String(t.get("kind", ""))
		var friendly := bool(t.get("friendly", false))     # a battle soldier of the player's side
		if lockable_only and (kind == "stag" or friendly):
			continue
		var present := bool(t.get("present", true))
		var h := float(t.get("height", 1.6))
		var pos: Vector3 = t["pos"]
		var state := String(t.get("state", "idle"))
		var windup := maxf(float(t.get("windup_sec", 0.0)), 0.0001)
		out.append({
			"id": String(t["id"]),
			"encounter_id": String(t["id"]),
			"pos": pos,
			"feet": pos,
			"point": pos + Vector3(0.0, h * 0.68, 0.0),
			"height": h,
			"valid": bool(t.get("alive", false)) and present and state != "yielded",
			"fallen": state == "defeated" and float(t.get("corpse_t", -1.0)) > 0.0,
			"kind": kind,
			"name": String(t.get("display_name", kind.capitalize())),
			"hp": float(t.get("hp", 0.0)),
			"max_hp": maxf(float(t.get("max_hp", 1.0)), 1.0),
			"state": state,
			"windup_frac": clampf(float(t.get("windup_clock", t.get("state_t", 0.0))) / windup, 0.0, 1.0) if state == "windup" else 0.0,
			"windup_sec": windup,
			"heavy": bool(t.get("attack_heavy", false)) or bool(t.get("guard_break", false)),
			"hostile": (bool(t.get("aggro", false)) or bool(t.get("spar_active", false))) and not friendly,
			"friendly": friendly,
			"side": String(t.get("side", "")),
			"aggro": bool(t.get("aggro", false)),
			"node": t.get("node", null),
			"impact_material": String(t.get("impact_material", "flesh")),
			"radius": float(t.get("radius", 0.45)),
			"yaw": float(t.get("yaw", 0.0)),
			"target_slot": int(t.get("target_slot", -1)),
			"stagger_t": float(t.get("stagger_t", 0.0)) if state == "staggered" else 0.0,
			"poise": float(t.get("poise", 0.0)),
			"max_poise": float(t.get("max_poise", 0.0)),
		})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_lock_on_candidates:1967")
	return out


## For the awareness eye: who here could notice, or has noticed, a player at `pos`: [{id, name, dist, notice_m, knows}].
## The same distances and the same exceptions as the outlaws' and the wolves' own ticks (a truce, a held card, a pack that
## lies low, one on its way home); a body that is no foe or has left the fight is not in it.
func awareness_rows(pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd awareness_rows:1975")
	for f: Dictionary in _fighters + _wolves:
		var wolf := String(f["kind"]) == "wolf"
		if not bool(f["alive"]) or not bool(f.get("present", true)) or String(f["state"]) in ["yielded", "defeated", "parted", "return", "flee"] \
				or not (wolf or String(f["kind"]) == "bandit"):
			continue
		var knows := bool(f.get("aggro", false))
		if not knows and (bool(f.get("held", false)) or (wolf and (wolves_lie_low or wolves_wary) and not f.has("pack")) or (not wolf and not f.has("side") and in_truce(pos))):
			continue
		out.append({"id": String(f["id"]), "name": String(f.get("display_name", "")), "dist": _flat_dist(f["pos"] as Vector3, pos),
			"notice_m": WOLF_AGGRO_RADIUS_M if wolf else BANDIT_AGGRO_RADIUS_M, "knows": knows, "wolf": wolf})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd awareness_rows:1985")
	return out


## P3 combat-feel: a knockback slide (CombatFeelHooks), on the record only: the next tick grounds it and places
## the body there. Nothing moves a target that is down or away.
func nudge_target(id: String, delta: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var t: Dictionary = _targets_by_id.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd nudge_target:1992")
	if t.is_empty() or not bool(t.get("alive", false)) or String(t.get("kind", "")) == "dummy":
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd nudge_target:1994")
	var p: Vector3 = t["pos"]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd nudge_target:1995")
	p += Vector3(delta.x, 0.0, delta.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd nudge_target:1996")
	p.y = _ground_y(p.x, p.z, p.y)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd nudge_target:1997")
	t["pos"] = p
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd nudge_target:1998")
	var actor := t.get("actor", null) as EncounterActor
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd nudge_target:1999")
	if actor != null and is_instance_valid(actor):
		actor.global_position = p


## cloud SK magic: a spell stops this body for `seconds` (frozen fast). False when it is not one that can be stopped.
func spell_stagger(id: String, seconds: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var t: Dictionary = _targets_by_id.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spell_stagger:2006")
	if t.is_empty() or not bool(t.get("alive", false)) or String(t.get("kind", "")) in ["dummy", "stag"]:
		return false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spell_stagger:2008")
	_stagger_target(t, seconds)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd spell_stagger:2009")
	return true


## Thrown off his feet by something he cannot stand against (a couched lance at the gallop): down for `secs`, or for good if
## the blow has killed him, and `metres` along `way`, short of a wall. False: he keeps his feet (a beast, a straw man, one
## taller than THROWN_MAX_M): he reels.
const THROWN_MAX_M := 2.2
const THROWN_REEL_S := 1.2
func throw_down(id: String, way: Vector3, metres: float, secs := 2.9) -> bool:
	var zzt := Time.get_ticks_usec()
	var t: Dictionary = _targets_by_id.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd throw_down:2019")
	if t.is_empty() or String(t.get("kind", "")) == "dummy" or String(t.get("state", "")) in ["yielded", "parted"]:
		return false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd throw_down:2021")
	var standing := bool(t.get("alive", false))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd throw_down:2022")
	if t.get("actor", null) == null or float(t.get("height", 1.7)) > THROWN_MAX_M:
		if standing:
			_stagger_target(t, THROWN_REEL_S)
		return false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd throw_down:2026")
	if standing:
		_stagger_target(t, secs)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd throw_down:2028")
	t["thrown_left"] = metres
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd throw_down:2029")
	t["thrown_way"] = Vector3(way.x, 0.0, way.z).normalized()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd throw_down:2030")
	return true


func _tick_thrown(f: Dictionary, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var left := float(f.get("thrown_left", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_thrown:2035")
	if left <= 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_thrown:2037")
	var way: Vector3 = f["thrown_way"]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_thrown:2038")
	var go := minf(left, maxf(left, 0.25) * 8.0 * dt)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_thrown:2039")
	var p: Vector3 = f["pos"]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_thrown:2040")
	var chest := p + Vector3(0.0, 0.8, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_thrown:2041")
	if is_inside_tree() and HitSweeper.world_blocks(get_world_3d().direct_space_state, chest, chest + way * (go + 0.5)):
		f["thrown_left"] = 0.0
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_thrown:2044")
	f["thrown_left"] = left - go
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_thrown:2045")
	p += way * go
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_thrown:2046")
	p.y = _ground_y(p.x, p.z, p.y)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_thrown:2047")
	f["pos"] = p
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_thrown:2048")
	var actor := f.get("actor", null) as EncounterActor
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_thrown:2049")
	if actor != null and is_instance_valid(actor):
		actor.global_position = p


## P3: a riposte ends the opening it punished: the target stops reeling within `left` seconds.
func cut_stagger(id: String, left: float) -> void:
	var zzt := Time.get_ticks_usec()
	var t: Dictionary = _targets_by_id.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd cut_stagger:2056")
	if not t.is_empty() and String(t.get("state", "")) == "staggered":
		t["stagger_t"] = minf(float(t.get("stagger_t", 0.0)), left)
		t["poise"] = float(t.get("max_poise", t.get("poise", 0.0)))


## cloud SK magic: one who is in the water strikes at nobody until he is out (FoeWater).
func keep_reeling(t: Dictionary, left: float) -> void:
	var zzt := Time.get_ticks_usec()
	if String(t.get("state", "")) != "staggered":
		_stagger_target(t, left)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd keep_reeling:2065")
	t["stagger_t"] = maxf(float(t.get("stagger_t", 0.0)), left)


## cloud SK magic: what these foes make of water (null before there is a world to ask).
func water() -> FoeWater:
	var zzt := Time.get_ticks_usec()
	if _water == null and _world != null and is_instance_valid(_world):
		_water = FoeWater.new(_world)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd water:2072")
	return _water


## Deterministic tick for all four encounters with 95 m distance culling. `player_pos` and the two guard booleans
## describe the stand-in target and are ignored when set_player_targets() has given real actors.
func tick_encounters(
	dt: float,
	player_pos: Vector3,
	player_blocking: bool,
	player_parry_window: bool,
	player_sprinting: bool = false
) -> Dictionary:
	var safe_dt := clampf(dt, 0.0, 0.1)
	sim_time += safe_dt

	var active_ai_count := 0
	var culled_ai_count := 0
	_events = []
	_damage_applied = 0.0
	_proxy_damage = 0.0
	var rows := _target_rows(player_pos, player_blocking, player_parry_window, player_sprinting)
	_player_targets = []
	_rows = rows

	# 1. Step Armor Test Dummy spring wobble oscillations
	for d: Dictionary in _dummies:
		var pivot: Node3D = d.get("pivot", null) as Node3D
		var ang := float(d["wobble_angle"])
		var vel := float(d["wobble_vel"])
		if absf(ang) > 0.0005 or absf(vel) > 0.0005:
			var acc := -ang * 64.0 - vel * 7.5
			vel += acc * safe_dt
			ang = clampf(ang + vel * safe_dt, -0.42, 0.42)
			d["wobble_angle"] = ang
			d["wobble_vel"] = vel
			if pivot != null and is_instance_valid(pivot):
				pivot.basis = Basis(d["wobble_axis"] as Vector3, ang)
		elif pivot != null and is_instance_valid(pivot) and pivot.basis != Basis.IDENTITY:
			pivot.basis = Basis.IDENTITY

	# 2. Step Humanoid Fighters (Ser Aldric + 3 Watchtower Bandits) with <= 95 m culling
	for f: Dictionary in _fighters:
		_tick_thrown(f, safe_dt)
		if not bool(f["alive"]):
			_tick_corpse(f, safe_dt)
			continue
		var near := _nearest_row(f["pos"] as Vector3, rows)
		var dist := _flat_dist(f["pos"] as Vector3, near["pos"] as Vector3) if not near.is_empty() else INF
		if dist > AI_TICK_RADIUS_M and not _brain_still_busy(f):
			culled_ai_count += 1
			continue
		active_ai_count += 1
		_tick_humanoid_fighter(f, safe_dt, rows)

	# 3. Step Deepwood Wolves with <= 95 m culling
	var beasts_moved := false
	for w: Dictionary in _wolves:
		if not bool(w["alive"]):
			if float(w.get("corpse_t", -1.0)) > 0.0:
				w["corpse_t"] = float(w["corpse_t"]) - safe_dt
				beasts_moved = true
			continue
		var near := _nearest_row(w["pos"] as Vector3, rows)
		var dist := _flat_dist(w["pos"] as Vector3, near["pos"] as Vector3) if not near.is_empty() else INF
		if dist > AI_TICK_RADIUS_M and not _brain_still_busy(w):
			culled_ai_count += 1
			continue
		active_ai_count += 1
		beasts_moved = true
		_tick_wolf(w, safe_dt, rows)

	# 4. Step Woodland Red Stags with <= 95 m culling
	for s: Dictionary in _stags:
		if not bool(s["alive"]):
			if float(s.get("corpse_t", -1.0)) > 0.0:
				s["corpse_t"] = float(s["corpse_t"]) - safe_dt
				beasts_moved = true
			continue
		var near := _nearest_row(s["pos"] as Vector3, rows)
		var dist := _flat_dist(s["pos"] as Vector3, near["pos"] as Vector3) if not near.is_empty() else INF
		if dist > AI_TICK_RADIUS_M:
			culled_ai_count += 1
			continue
		active_ai_count += 1
		beasts_moved = true
		_tick_stag(s, safe_dt, near)

	_tick_recruits(safe_dt, rows)
	if visuals_built and beasts_moved:
		_sync_wildlife_multimeshes(safe_dt)

	# 5. Step active enemy arrows fired by Watchtower Marksman
	if not _enemy_arrows.is_empty():
		var keep_arrows: Array[Dictionary] = []
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if (is_inside_tree() and get_world_3d() != null) else null
		for arec: Dictionary in _enemy_arrows:
			var proj := _live_arrow(arec)
			if proj == null or proj.state == RangedArrowProjectile.State.EXPIRED:
				continue
			if arec.has("spell"):
				FoeCaster.step_bolt(self, arec, proj, safe_dt, space, rows)   # cloud SK magic: a foe's spell
			elif proj.is_flying():
				proj.step_ballistic(safe_dt, space)
				var ppos := proj.global_position if proj.is_inside_tree() else proj.position
				for row: Dictionary in rows:
					if bool(row["down"]) or ppos.distance_to((row["pos"] as Vector3) + Vector3(0.0, 1.10, 0.0)) > 0.72:
						continue
					if not bool(row["untouchable"]) and not bool(row.get("held", false)):
						_arrow_strikes(arec, proj, row, ppos)
					proj.lodge_at(ppos, Vector3.UP, null, "wood", false)
					break
			keep_arrows.append(arec)
		_enemy_arrows = keep_arrows

	# 6. Gently rotate & hover unclaimed Lootable Weapon Drops
	for d_rec: Dictionary in _loot_drops:
		if bool(d_rec.get("picked_up", false)):
			continue
		var ln: Node3D = d_rec.get("node", null) as Node3D
		if ln != null and is_instance_valid(ln):
			var base_p: Vector3 = d_rec["pos"] as Vector3
			ln.position = base_p + Vector3(0.0, 0.36 + sin(sim_time * 2.4 + float(d_rec["drop_id"])) * 0.06, 0.0)
			ln.rotation.y = fmod(sim_time * 1.1 + float(d_rec["drop_id"]), TAU)

	return {
		"active_ai": active_ai_count,
		"culled_ai": culled_ai_count,
		"player_damage": snappedf(_proxy_damage, 0.1),
		"player_damage_applied": snappedf(_damage_applied, 0.1),
		"events": _events,
		"in_combat": is_player_in_combat(),
	}


## An arrow reached a body: the body answers it (block in the front arc, parry, dodge i-frames) like any blow.
func _arrow_strikes(arec: Dictionary, proj: RangedArrowProjectile, row: Dictionary, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var target := row["actor"] as RigActor
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _arrow_strikes:2209")
	if target == null or not is_instance_valid(target):
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _arrow_strikes:2211")
	var src: Dictionary = _targets_by_id.get(String(arec.get("attacker_id", "bandit_marksman")), {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _arrow_strikes:2212")
	var from: Vector3 = src.get("pos", at - Vector3(0.0, 0.0, 1.0)) as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _arrow_strikes:2213")
	var push := Vector3(target.global_position.x - from.x, 0.0, target.global_position.z - from.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _arrow_strikes:2214")
	var hp_before := target.hp
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _arrow_strikes:2215")
	var shooter := src.get("actor", null) as RigActor
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _arrow_strikes:2216")
	var info := {
		attacker = shooter if (shooter != null and is_instance_valid(shooter) and not shooter.is_down()) else null,
		attacker_id = shooter.actor_id if (shooter != null and is_instance_valid(shooter)) else 0,
		target = target, target_id = target.actor_id, zone = &"torso", bone = &"", point = at,
		local_point = target.global_transform.affine_inverse() * at, zone_gap = 0.0, from = from,
		dir = push.normalized() if push.length() > 0.01 else Vector3.FORWARD, push = push,
		swing = &"thrust", heavy = false, family = &"ranged", kind = &"arrow", style = &"simple", stance = &"guard",
		from_back = false, damage = proj.base_damage, dtype = "pierce", knock = 0.9, guard_break = false, poise = 12.0,
		riposte = false, clip_t = 0.0, attack_id = "bow_loose",
	}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _arrow_strikes:2226")
	var result := target.receive_hit(info)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _arrow_strikes:2227")
	info.result = result
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _arrow_strikes:2228")
	info.hp_lost = maxf(0.0, hp_before - target.hp)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _arrow_strikes:2229")
	_report_blow(info, src, "enemy_arrow")


## A fallen fighter topples, lies a moment, and is taken off the field.
func _tick_corpse(f: Dictionary, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var t := float(f.get("corpse_t", -1.0))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_corpse:2235")
	if t <= 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_corpse:2237")
	t -= dt
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_corpse:2238")
	f["corpse_t"] = t
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_corpse:2239")
	var actor := f.get("actor", null) as EncounterActor
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_corpse:2240")
	if actor == null or not is_instance_valid(actor):
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_corpse:2242")
	actor.targets = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_corpse:2243")
	actor.move_speed_now = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_corpse:2244")
	if t > _CORPSE_S - _CORPSE_STILL_S:
		actor.encounter_tick(dt)
	elif t < _CORPSE_LEAVE_S:
		actor.global_position.y = (f["pos"] as Vector3).y - smoothstep(0.0, 1.0, 1.0 - maxf(t, 0.0) / _CORPSE_LEAVE_S) * 0.6
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_corpse:2248")
	if t <= 0.0:
		actor.visible = false


# ==============================================================================
# AI track: data-driven brains (data/ai/combat_enemies.json through CombatBrain)
# ==============================================================================

const _ATTACK_DAMAGE_MULT := {
	"light_slash": 1.0, "combo_second": 1.15, "buckler_bash": 0.4, "overhead_chop": 1.0, "sweep": 0.8,
	"bow_loose": 1.0, "kick": 0.4, "strike": 1.0, "lunge": 1.0, "nip": 0.5,
}
## A fighter never walks into the body it is fighting: it stops this far from its target's feet.
const _MIN_GAP_M := 1.45
## A nip is a short snap forward from the flank (the lunge's 2.5 m is in combat_enemies.json).
const _NIP_HOP_M := 0.7
const _CORPSE_S := 40.0             # P3: a fallen fighter lies this long (its loot beside it), then fades into the ground
const _CORPSE_STILL_S := 3.0        # after this the fall is over: the body is left as it lies
const _CORPSE_LEAVE_S := 2.5        # the last of it: it sinks away


## An enemy that is in a fight, or on its way home from one, is ticked whatever the distance to the player (spec 6.1),
## so a player who leaves by waystone or at a sprint still drops out of combat when the leash runs out.
func _brain_still_busy(f: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if _brain == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_still_busy:2274")
	return bool(f.get("aggro", false)) or String(f["state"]) in ["return", "flee", "howl", "alert", "windup", "active", "recover", "staggered"]


func _brain_init(f: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if f.has("brain_ready"):
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2280")
	f["brain_ready"] = true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2281")
	var id := String(f["id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2282")
	f["eid"] = AiData.key_id(id)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2283")
	f["base_damage"] = float(f["attack_damage"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2284")
	f["base_poise"] = float(f["attack_poise"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2285")
	f["attack_id"] = ""
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2286")
	f["last_attack"] = ""
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2287")
	f["alert_t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2288")
	f["shots"] = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2289")
	f["relocate_t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2290")
	f["player_blocks"] = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2291")
	f["rallied"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2292")
	f["far_t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2293")
	f["strafe_t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2294")
	if not f.has("strafe_sign"):
		f["strafe_sign"] = 1.0 if (int(f["eid"]) & 1) == 0 else -1.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2296")
	if not f.has("present"):
		f["present"] = true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2298")
	if String(f["kind"]) == "wolf":
		f["role"] = String(_brain.enemy(id).get("pack_role", "runner"))
		f["lunge_dir"] = Vector3.FORWARD
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_init:2301")
	_brain_select_attack(f, "")


## Loads the next attack of the enemy's pattern into the fighter record (wind-up with the 0.40 s floor applied).
func _brain_select_attack(f: Dictionary, forced_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var id := String(f["id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2307")
	if forced_id == "":
		var every: Dictionary = _brain.enemy(id).get("every", {})      # a blow that comes each so-manieth time (Ser Aldric's sweep)
		var ready := int(f.get("met", 0)) >= int(_brain.enemy(id).get("every_after_met", 0))
		for e: String in every:
			if ready and (int(f.get("swings", 0)) + 1) % maxi(1, int(every[e])) == 0:
				forced_id = e
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2313")
	var a: Dictionary = _brain.attack(id, forced_id) if forced_id != "" else _brain.next_attack(id, String(f.get("last_attack", "")), int(f.get("player_blocks", 0)))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2314")
	if a.is_empty():
		f["windup_sec"] = maxf(float(f["windup_sec"]), _brain.floor_s)
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2317")
	var aid := String(a["id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2318")
	f["attack_id"] = aid
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2319")
	f["windup_sec"] = float(a["windup_s"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2320")
	f["active_sec"] = float(a["active_s"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2321")
	f["recover_sec"] = float(a["recover_s"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2322")
	f["attack_token"] = String(a.get("token", "melee"))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2323")
	f["attack_damage"] = snappedf(float(f["base_damage"]) * float(_ATTACK_DAMAGE_MULT.get(aid, 1.0)), 0.1)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2324")
	f["attack_poise"] = float(f["base_poise"]) * (2.0 if bool(a.get("poise_damage", false)) else 1.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2325")
	if String(f["kind"]) != "wolf":
		f["guard_break"] = bool(a.get("guard_break", false))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2327")
	f["attack_heavy"] = bool(a.get("guard_break", false)) or aid == "overhead_chop"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2328")
	if forced_id == "":
		_brain_react(f)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_select_attack:2330")
	SkFoeActs.bare_hands(f)                          # cloud SK acts: a man whose weapon was taken


## b-combat-sys: the answer to what the player keeps doing (data/combat/combat_systems.json ai_reactions). The
## skirmisher's buckler bash stays CombatBrain's; this adds the other enemies' guard-breakers after two blocks and a
## wind-up held delay_f ticks longer after two rolls. Draws: RealmRng STREAM_MON_RESPONSE keyed by the enemy and its
## swing count. The answer is in f["reaction"] ({} = none).
func _brain_react(f: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	f["reaction"] = {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_react:2339")
	var id := String(f["id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_react:2340")
	if not CombatSysData.has_enemy(id) or String(f["attack_id"]) == "buckler_bash":
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_react:2342")
	var c := {"blocks": int(f.get("player_blocks", 0)), "dodges": int(f.get("player_dodges", 0)), "parries": 0}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_react:2343")
	var tk := int(sim_time * float(CombatSysData.tick_hz()))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_react:2344")
	var cds: Dictionary = f.get("reaction_cd", {})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_react:2345")
	var rx := CombatSysReactions.decide_from(id, c, String(f["attack_id"]), {}, world_seed, CombatSysReactions.entity_key(id), int(f.get("swings", 0)) * 1000 + tk % 1000, cds)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_react:2346")
	if String(rx["rule"]) == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_react:2348")
	cds[String(rx["rule"])] = tk + int(rx["cooldown_f"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_react:2349")
	f["reaction_cd"] = cds
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_react:2350")
	f["reaction"] = rx
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_react:2351")
	match String(rx["do"]):
		"guard_break":
			f["player_blocks"] = 0
			if String(rx["attack_id"]) != String(f["attack_id"]) and _brain.has_attack(id, String(rx["attack_id"])):
				_brain_select_attack(f, String(rx["attack_id"]))
			f["guard_break"] = true
			f["attack_heavy"] = true
		"delay":
			f["player_dodges"] = 0
			f["windup_sec"] = float(f["windup_sec"]) + float(rx["delay_f"]) / float(CombatSysData.tick_hz())


## The attack row as the body plays it: which clip direction, which limb strikes, and what the blow carries.
func _attack_spec(f: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var aid := String(f["attack_id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _attack_spec:2366")
	var spec := {
		"id": aid,
		"windup_s": float(f["windup_sec"]), "active_s": float(f["active_sec"]), "recover_s": float(f["recover_sec"]),
		"damage": float(f["attack_damage"]) * float(f.get("sf_deal", 1.0)), "poise": float(f["attack_poise"]),   # sf_deal: cloud SK magic
		"guard_break": bool(f.get("guard_break", false)),
		"dir": "right", "heavy": false, "kind": &"swing", "seg": &"", "ranged": false,
	}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _attack_spec:2373")
	match aid:
		"combo_second":
			spec["dir"] = "left"                    # the backhand
		"strike":
			spec["dir"] = "right" if (int(f.get("swings", 0)) & 1) == 0 else "left"
		"overhead_chop":
			spec["dir"] = "overhead"
			spec["heavy"] = true
		"sweep":
			spec["heavy"] = bool(spec["guard_break"])    # the one no guard holds is drawn back as far as a heavy cut goes
		"buckler_bash":
			spec["dir"] = "thrust"
			spec["seg"] = EncounterActor.SEG_SHIELD
		"kick":
			spec["dir"] = "thrust"
			spec["seg"] = EncounterActor.SEG_FOOT
			spec["kind"] = &"shove"
		"bow_loose":
			spec["ranged"] = true
		"cast":                                      # cloud SK magic: a spell (FoeCaster), no swing of the staff
			spec["ranged"] = true
			spec["dir"] = "thrust"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _attack_spec:2395")
	return spec


## From how far the loaded attack is started: the weapon's own reach (capsule centre to tip) for a cut, an arm's
## length for the shield, a leg's length for the boot.
func _attack_start_m(f: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	match String(f["attack_id"]):
		"buckler_bash":
			return 1.0
		"kick":
			return 1.15
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _attack_start_m:2406")
	return float(f["reach_m"]) + 0.15


func _brain_begin_windup(f: Dictionary, pool: CombatBrain.TokenPool) -> bool:
	var zzt := Time.get_ticks_usec()
	if bool(f.get("held", false)):
		return false                                 # play review 7: its target has a card open
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2412")
	var actor := f.get("actor", null) as EncounterActor
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2413")
	var striker := f.get("striker", null) as BeastStriker
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2414")
	if actor != null and not (actor.fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK]):
		return false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2416")
	if striker != null and striker.fsm.state != ActionFSM.State.IDLE:
		return false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2418")
	if not pool.request(String(f["id"]), String(f.get("attack_token", "melee")), sim_time):
		return false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2420")
	var spec := _attack_spec(f)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2421")
	var began := actor.begin(spec) if actor != null else (striker.begin(spec) if striker != null else false)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2422")
	if not began:
		pool.release(String(f["id"]), sim_time)
		return false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2425")
	f["state"] = "windup"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2426")
	f["state_t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2427")
	f["windup_clock"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2428")
	f["blocking"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2429")
	f["attack_connected"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2430")
	f["swings"] = int(f.get("swings", 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2431")
	if bool(f.get("spar_active", false)) and String(f["attack_id"]) == "sweep" and not bool(f.get("said_sweep", false)):
		f["said_sweep"] = true
		duelist_said.emit(ScreenWords.w("valley.combat_encounters.now_the_wide_one_no_guard_holds"), false)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2434")
	peak_simultaneous_swings = maxi(peak_simultaneous_swings, pool.swinging.size())
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_begin_windup:2435")
	return true


## P3: which way round the player `f` should move to stand clear of the nearest other melee fighter (its sign), and
## how badly (its size, 0..1): 0 when they are at least _APART_RAD apart as the player sees them.
const _APART_RAD := 1.15
const _FLANK_MAX_RAD := 1.5

func _bearing_push(f: Dictionary, pos: Vector3, player_pos: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var mine := atan2(pos.x - player_pos.x, pos.z - player_pos.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _bearing_push:2445")
	var out := 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _bearing_push:2446")
	for o: Dictionary in _fighters:
		if o == f or not bool(o["alive"]) or bool(o.get("ranged", false)) or not (bool(o.get("aggro", false)) or bool(o.get("spar_active", false))):
			continue
		var op: Vector3 = o["pos"]
		if _flat_dist(op, player_pos) > 5.0:
			continue
		var a := wrapf(mine - atan2(op.x - player_pos.x, op.z - player_pos.z), -PI, PI)
		if absf(a) < _APART_RAD:
			var k := 1.0 - absf(a) / _APART_RAD
			if k > absf(out):
				out = k * (1.0 if a > 0.0 or (a == 0.0 and (int(f["eid"]) & 1) == 0) else -1.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _bearing_push:2457")
	return out


func _brain_separate(f: Dictionary, pos: Vector3, others: Array[Dictionary]) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var sep := _brain.separation_m()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_separate:2462")
	for o: Dictionary in others:
		if o == f or not bool(o["alive"]):
			continue
		var op: Vector3 = o["pos"]
		var d := Vector3(pos.x - op.x, 0.0, pos.z - op.z)
		var dist := d.length()
		if dist < sep and dist > 0.001:
			pos += d / dist * (sep - dist) * 0.5
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_separate:2470")
	return pos


## Ser Aldric is one man. The AiDirector calls this from his schedule: he stands on the yard post only while he is
## drilling there. A duel in progress is never interrupted. Returns true while this encounter is showing him.
func set_duelist_present(on: bool) -> bool:
	var zzt := Time.get_ticks_usec()
	var f: Dictionary = _targets_by_id.get("duelist_ser_aldric", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_duelist_present:2477")
	if f.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_duelist_present:2479")
	var want := on or bool(f.get("spar_active", false)) or String(f.get("state", "")) in ["yielded", "parted"]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_duelist_present:2480")
	if bool(f.get("present", true)) != want:
		f["present"] = want
		var actor := f.get("actor", null) as EncounterActor
		if actor != null and is_instance_valid(actor):
			actor.visible = want
			actor.collision_layer = RigActor.ACTOR_LAYER if want else 0
		var col: StaticBody3D = f.get("collider", null) as StaticBody3D
		if col != null and is_instance_valid(col):
			col.collision_layer = HIT_COLLIDER_LAYER if want else 0
		if want:
			f["pos"] = f["home_pos"]
			f["state"] = "idle"
			if actor != null and is_instance_valid(actor):
				actor.place(f["pos"] as Vector3, float(f["yaw"]))
				if not bool(f.get("spar_active", false)):
					actor.at_peace(true, true)           # he comes to the yard with his blade in its scabbard
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_duelist_present:2496")
	return want and visuals_built


func _tick_humanoid_fighter(f: Dictionary, dt: float, rows: Array) -> void:
	var zzt := Time.get_ticks_usec()
	if _brain == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2502")
	_brain_init(f)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2503")
	if not bool(f.get("present", true)):
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2505")
	var actor := f.get("actor", null) as EncounterActor
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2506")
	if actor == null or not is_instance_valid(actor):
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2508")
	if f.has("caster"):
		FoeCaster.of(f).tick(self, f, dt)            # cloud SK magic: his Will, and the light at his hand
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2510")
	if f.has("side") and battle_rows_fn.is_valid():
		rows = battle_rows_fn.call(f, rows)          # a battle soldier: its side's foes (lane M instanced battle)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2512")
	var id := String(f["id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2513")
	var pos: Vector3 = f["pos"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2514")
	if String(f["kind"]) == "duelist" and bool(f["spar_active"]):
		_spar_over(f, rows, dt)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2516")
	var row := _pick_target(f, rows)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2517")
	var has_target := not row.is_empty()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2518")
	var player_pos: Vector3 = (row["pos"] as Vector3) if has_target else pos + Vector3(0.0, 0.0, 4000.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2519")
	var pool := _pool_for(int(row["slot"]) if has_target else 0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2520")
	var dist := _flat_dist(pos, player_pos)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2521")
	var state := String(f["state"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2522")
	var kind := String(f["kind"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2523")
	var is_bandit := kind == "bandit"
	# The crag's own men are leashed to the camp; outlaws met on the road ("side": a road encounter, a battle) to where
	# they stood, or 40 m from the crag they would turn for home, wake, and turn again without ever striking.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2526")
	var home: Vector3 = _bandit_home if is_bandit and not f.has("side") else (f["home_pos"] as Vector3)
	# Play review 7: a player with a card open is held from (f.held: no blow begins, _brain_begin_windup); the crag's
	# own men leave be a player at their chief's parley (truce_zones).
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2529")
	var held := has_target and bool(row.get("held", false))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2530")
	f["held"] = SkFoeActs.tick(f, dt) or held     # cloud SK acts: with dirt in his eyes he begins no blow
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2531")
	var truce := is_bandit and not f.has("side") and has_target and in_truce(player_pos)

	# Bandits notice a player within 22 m; the camp then takes its ALERT beat before anybody attacks.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2534")
	if is_bandit and not held and not truce and not bool(f["aggro"]) and state != "return" and dist <= BANDIT_AGGRO_RADIUS_M:
		if dist <= BANDIT_AGGRO_RADIUS_M * float(row.get("eyes", 1.0)):
			_alert_bandit_camp(id)
			state = String(f["state"])
		elif bool(f["alive"]):
			weather_hid = {"kind": kind, "id": id}

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2541")
	var engaged := (kind == "duelist" and bool(f["spar_active"])) or ((is_bandit or kind in ["soldier", "chief"]) and bool(f["aggro"]))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2542")
	var move_speed_actual := 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2543")
	f["cooldown_t"] = maxf(0.0, float(f["cooldown_t"]) - dt)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2544")
	f["state_t"] = float(f["state_t"]) + dt
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2545")
	var to_p := Vector3(player_pos.x - pos.x, 0.0, player_pos.z - pos.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2546")
	var dir_p := to_p.normalized() if to_p.length_squared() > 1e-5 else Vector3(sin(float(f["yaw"])), 0.0, cos(float(f["yaw"])))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2547")
	var yaw_to_p := atan2(dir_p.x, dir_p.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2548")
	var speed := float(f["move_speed"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2549")
	var closing := false

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2551")
	if state == "staggered":
		_release_tokens(id)
		f["stagger_t"] = maxf(0.0, float(f["stagger_t"]) - dt)
		f["blocking"] = false
		if float(f["stagger_t"]) <= 0.0:
			f["state"] = "chase" if engaged else "idle"
			f["state_t"] = 0.0
			f["cooldown_t"] = maxf(float(f["cooldown_t"]), 0.5)
			if actor.fsm.state in [ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN]:
				actor.fsm.revive()
	elif state == "parted":
		# The bout is over and he has not lost it: two steps back with his face to the hero, the blade down.
		_release_tokens(id)
		f["blocking"] = false
		f["yaw"] = _lerp_angle_step(float(f["yaw"]), yaw_to_p, 5.0 * dt)
		if float(f["state_t"]) < 1.2 and dist < 4.0:
			pos -= dir_p * 1.5 * dt
			move_speed_actual = 1.5
		if float(f["state_t"]) >= PARTED_S:
			f["state"] = _after_bout(f)
			f["state_t"] = 0.0
	elif state == "yielded":
		_release_tokens(id)
		f["blocking"] = false
		if float(f["state_t"]) >= 3.5:
			f["state"] = _after_bout(f)
			f["state_t"] = 0.0
	elif state == "alert":
		# Turn, call out, raise the weapon. No attack can start from here.
		f["blocking"] = false
		f["yaw"] = _lerp_angle_step(float(f["yaw"]), yaw_to_p, 6.0 * dt)
		if float(f["state_t"]) >= float(f["alert_t"]):
			f["state"] = "chase"
			f["state_t"] = 0.0
			f["cooldown_t"] = maxf(float(f["cooldown_t"]), 0.35)
	elif state == "return" or state == "flee":
		# Walking home on the leash, or running for the camp with morale gone. Neither attacks.
		f["blocking"] = false
		var to_h := Vector3((f["home_pos"] as Vector3).x - pos.x, 0.0, (f["home_pos"] as Vector3).z - pos.z)
		var lz_r: Dictionary = _brain.leash("bandit")
		var sp := float(lz_r.get("return_speed_mps", 2.2)) if state == "return" else speed * 1.25
		if to_h.length() <= 1.0:
			if state == "return":
				f["hp"] = float(f["max_hp"])
				f["poise"] = float(f["max_poise"])
				f["state"] = "idle"
				f["rallied"] = false
			else:
				# Regrouped at the camp: stands its ground from here, with its wind back.
				f["rallied"] = true
				f["hp"] = maxf(float(f["hp"]), float(f["max_hp"]) * 0.4)
				f["poise"] = float(f["max_poise"])
				f["state"] = "chase"
				f["cooldown_t"] = 1.0
			f["state_t"] = 0.0
		else:
			var dh := to_h.normalized()
			pos += dh * sp * dt
			move_speed_actual = sp
			f["yaw"] = _lerp_angle_step(float(f["yaw"]), atan2(dh.x, dh.z), 7.0 * dt)
	elif engaged:
		var is_ranged := bool(f.get("ranged", false))
		var reach := float(f["reach_m"])
		var beh: Dictionary = _brain.behaviour(id)

		if state == "windup":
			# The body turns with its target until the commit point, then the line of the blow is fixed. When the
			# wind-up ends is the FSM's business (_sync_fighter).
			f["blocking"] = false
			f["yaw"] = _lerp_angle_step(float(f["yaw"]), yaw_to_p, _brain.turn_rate("windup", actor.windup_clock, float(f["windup_sec"])) * dt)
			if String(f.get("attack_token", "melee")) == "ranged":
				actor.shot_dir = _marksman_way(f, player_pos)
			if String(f.get("attack_token", "melee")) == "ranged" and actor.windup_clock >= float(f["windup_sec"]) - dt * 0.5:
				actor.loose()
		elif state == "active" or state == "recover":
			pass                                     # the facing is fixed while the blow lands and while it is recovered
		else:
			f["yaw"] = _lerp_angle_step(float(f["yaw"]), yaw_to_p, 8.0 * dt)
			var left := false
			# Leash: the camp does not follow a player across the valley.
			if is_bandit:
				var lz: Dictionary = _brain.leash("bandit")
				f["far_t"] = float(f["far_t"]) + dt if dist > WeatherActs.loses_at(30.0, float(row.get("eyes", 1.0)), "foe_loses") else 0.0
				if truce or _flat_dist(player_pos, home) > float(lz.get("leash_target_from_home_m", 40.0)) \
						or float(f["far_t"]) >= float(lz.get("leash_no_sight_no_damage_s", 10.0)):
					_release_tokens(id)
					f["state"] = "return"
					f["state_t"] = 0.0
					f["aggro"] = false
					f["far_t"] = 0.0
					left = true
				elif not bool(f["rallied"]) and _brain_morale_broken(f, pos):
					_release_tokens(id)
					f["state"] = "flee"
					f["state_t"] = 0.0
					left = true
			if left:
				pass
			elif f.has("caster"):
				var went := FoeCaster.of(f).drive(self, f, dt, row, dir_p, dist, pool)   # cloud SK magic
				pos = went[0]
				move_speed_actual = went[1]
				closing = went[2]
			elif is_ranged:
				var keep: Array = beh.get("keep_m", [10.0, 22.0]) as Array
				var kick_m := float(beh.get("kick_within_m", 2.5))
				var tangent_r := Vector3(-dir_p.z, 0.0, dir_p.x) * float(f["strafe_sign"])
				if float(f["relocate_t"]) > 0.0:
					# Two shots loosed (or a kick landed): move to a new place before drawing again.
					f["relocate_t"] = float(f["relocate_t"]) - dt
					var away := -dir_p if dist < float(keep[0]) + 2.0 else Vector3.ZERO
					pos += (tangent_r + away).normalized() * speed * 0.9 * dt
					move_speed_actual = speed * 0.9
					if float(f["relocate_t"]) <= 0.0:
						f["shots"] = 0
						f["strafe_sign"] = -float(f["strafe_sign"])
				elif dist <= kick_m and float(f["cooldown_t"]) <= 0.0 and _brain.has_attack(id, "kick"):
					# Too close to draw: he steps in and boots the player away.
					_brain_select_attack(f, "kick")
					if dist > _attack_start_m(f):
						pos += dir_p * speed * dt
						move_speed_actual = speed
						closing = true
					elif not _brain_begin_windup(f, pool):
						f["cooldown_t"] = 0.25
				elif dist < float(keep[0]):
					pos -= dir_p * speed * 0.72 * dt
					move_speed_actual = speed * 0.72
				elif dist > float(keep[1]):
					pos += dir_p * speed * 0.85 * dt
					move_speed_actual = speed * 0.85
				elif int(f["shots"]) >= int(beh.get("relocate_after_shots", 2)):
					f["relocate_t"] = 2.4
				elif float(f["cooldown_t"]) <= 0.0:
					_brain_select_attack(f, "bow_loose")
					_brain_begin_windup(f, pool)
			else:
				var ring: Array = _brain.ring_wait_m()
				var strafe: Array = beh.get("strafe_m", ring) as Array
				var pushes := bool(beh.get("pushes_forward", false))
				var tangent := Vector3(-dir_p.z, 0.0, dir_p.x) * float(f["strafe_sign"])
				f["strafe_t"] = float(f["strafe_t"]) - dt
				if float(f["strafe_t"]) <= 0.0:
					f["strafe_t"] = RealmRng.draw_float_range(world_seed, int(f["eid"]), RealmRng.STREAM_MON_HUNT, 5, int(sim_time * 10.0) & 0xFFFF, 2.0, 4.0)
					f["strafe_sign"] = -float(f["strafe_sign"])
				# P3: one at a time leaves the ring to strike; whoever waits keeps his distance and his own side of the
				# player, so every fighter is a separate figure and the one stepping in is the one to watch.
				var ready := float(f["cooldown_t"]) <= 0.0 and pool.may_step_in(id, sim_time)
				var apart := _bearing_push(f, pos, player_pos)
				# Nobody waits behind the player's back, where he reads as nothing (or stands in the lens): round to a flank.
				var hero := row.get("actor", null) as RigActor
				if hero != null and is_instance_valid(hero) and absf(apart) < 0.5:
					var off := angle_difference(hero.rotation.y, atan2(pos.x - player_pos.x, pos.z - player_pos.z))
					if absf(off) > _FLANK_MAX_RAD:
						apart = -signf(off) * 0.5
				if ready and dist <= _attack_start_m(f):
					if not _brain_begin_windup(f, pool):
						f["cooldown_t"] = 0.25
				elif ready:
					pos += (dir_p + Vector3(-dir_p.z, 0.0, dir_p.x) * apart * 0.5).normalized() * speed * dt
					move_speed_actual = speed
					closing = true
				else:
					# Between attacks: back to his ring, circle, shield up. The cleaver and the teacher wait closer in.
					var lo := float(strafe[0])
					var hi := float(strafe[1])
					if pushes or kind == "duelist":
						lo = reach + 0.55
						hi = reach + 1.0
					var radial := 0.0
					var pace := 0.45
					if dist < lo:
						radial = -1.6
						pace = 0.9
					elif dist > hi:
						radial = 1.2
						pace = 0.8
					if apart != 0.0:
						f["strafe_sign"] = signf(apart)
						tangent = Vector3(-dir_p.z, 0.0, dir_p.x) * signf(apart)
						pace = maxf(pace, 0.8)
					pos += (dir_p * radial + tangent * 0.55).normalized() * speed * pace * dt
					move_speed_actual = speed * pace
					if not String(f["shield_kind"]).is_empty():
						f["blocking"] = true
		pos = _brain_separate(f, pos, _fighters)
		# Never into the body it is fighting.
		if has_target and (closing or move_speed_actual > 0.0):
			var gap := Vector3(pos.x - player_pos.x, 0.0, pos.z - player_pos.z)
			# (but never farther than his next blow is started from, or a short blade, a bash or a kick is never thrown)
			var gap_min := minf(_MIN_GAP_M, _attack_start_m(f) - 0.05)
			if gap.length() < gap_min and gap.length() > 0.01:
				pos = Vector3(player_pos.x, pos.y, player_pos.z) + gap.normalized() * gap_min
	else:
		# Unengaged patrol for bandits or calm ready posture for Ser Aldric
		_release_tokens(id)
		f["blocking"] = false
		var ppts: Array = f["patrol_points"] as Array
		if is_bandit and ppts.size() >= 2:
			var pidx := int(f["patrol_idx"]) % ppts.size()
			var tgt_p: Vector3 = ppts[pidx] as Vector3
			var to_wp := Vector3(tgt_p.x - pos.x, 0.0, tgt_p.z - pos.z)
			if to_wp.length() < 0.85:
				f["patrol_idx"] = (pidx + 1) % ppts.size()
			else:
				var d_wp := to_wp.normalized()
				pos += d_wp * (speed * 0.52) * dt
				f["yaw"] = _lerp_angle_step(float(f["yaw"]), atan2(d_wp.x, d_wp.z), 5.5 * dt)
				move_speed_actual = speed * 0.52
		elif kind == "duelist":
			if has_target and to_p.length() <= 10.0 and to_p.length() > 0.1:
				f["yaw"] = _lerp_angle_step(float(f["yaw"]), yaw_to_p, 4.0 * dt)

	# Round tents, engines and houses, not through them.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2765")
	var was: Vector3 = f["pos"]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2766")
	var round_it := WalkRound.of(f)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2767")
	var door := WalkRound.door_of(Vector2(player_pos.x, player_pos.z)) if engaged and has_target else Vector2.INF
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2768")
	if door != Vector2.INF and state == "chase":
		pos = _at_the_mouth(f, was, door, speed, dt)
		move_speed_actual = Vector2(pos.x - was.x, pos.z - was.z).length() / maxf(dt, 0.001)
	else:
		pos = round_it.next(was, pos, dt, player_pos if engaged and closing else (f["home_pos"] as Vector3 if state in ["return", "flee"] else Vector3.INF))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2773")
	if round_it.bent and move_speed_actual > 0.3 and (closing or door != Vector2.INF or not engaged or state in ["return", "flee"]):
		f["yaw"] = _lerp_angle_step(float(f["yaw"]), atan2(pos.x - was.x, pos.z - was.z), 12.0 * dt)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2775")
	if SkFoeActs.pinned(f):
		pos = f["pos"]                              # cloud SK acts: an arrow through his foot
	elif SkFoeActs.blind(f):
		pos = (f["pos"] as Vector3).lerp(pos, 0.35)
		f["blocking"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2780")
	if f.has("sf_pace"):
		pos = (f["pos"] as Vector3).lerp(pos, float(f["sf_pace"]))   # cloud SK magic: a slowed body
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2782")
	var fw := water()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2783")
	if fw != null:                                     # cloud SK magic: no deeper than he can wade, over ice, or cut off
		var hunts := engaged and has_target and not (state in ["return", "flee"]) and not (f.has("side") and battle_rows_fn.is_valid())
		var before := pos
		pos = fw.step(self, f, was, pos, player_pos if hunts else Vector3.INF, speed * float(f.get("sf_pace", 1.0)), dt)
		if pos != before:
			move_speed_actual = Vector2(pos.x - was.x, pos.z - was.z).length() / maxf(dt, 0.001)
		if fw.gives_up(f) and String(f["state"]) == "chase":
			_give_up(f)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2791")
	pos.y = HandBars.height(was.y, _ground_y(pos.x, pos.z, pos.y), Vector2(pos.x, pos.z), dt)      # lane DG: up a pit's side, not in one frame
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2792")
	if fw != null:
		pos.y = fw.feet_y(pos, pos.y)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2794")
	f["pos"] = pos

	# The body: placed where the brain says, then one step of its FSM, its pose and its swept blow.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2797")
	actor.place(pos, float(f["yaw"]))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2798")
	actor.targets = _row_actors(rows)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2799")
	actor.untouchable = _untouchables(rows)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2800")
	actor.move_speed_now = move_speed_actual
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2801")
	actor.anim.shield_raised = bool(f.get("blocking", false))
	# The drill master is on his guard only while a bout is on; before and after it blade and shield hang.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2803")
	if kind == "duelist" or bool(f.get("at_ease", false)):
		actor.at_peace(not bool(f["spar_active"]) and not (kind != "duelist" and bool(f["aggro"])))
	else:
		actor.anim.ready = true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2807")
	actor.overlay = _fighter_overlay(f)
	# Lane M battle perf: a soldier not swinging, struck or staggered is posed every other tick (alternating), as the
	# war band's walking members are; the skipped tick's time goes into the next one.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2810")
	var pose_dt := float(f.get("pose_acc", 0.0)) + dt
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2811")
	if kind == "soldier" and not actor.fsm.is_attack() and actor.fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK] \
			and pose_dt < 0.11 and not bool(f.get("pose_flip", false)):
		f["pose_flip"] = true
		f["pose_acc"] = pose_dt
		_sync_fighter(f, actor, pool, dist, engaged)
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2817")
	f["pose_flip"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2818")
	f["pose_acc"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2819")
	var step := actor.encounter_tick(pose_dt)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2820")
	if step != Vector3.ZERO:
		pos = round_it.next(pos, pos + step, 0.0)
		if fw != null:
			pos = fw._hold(f["pos"], pos)
		pos.y = _ground_y(pos.x, pos.z, pos.y)
		if fw != null:
			pos.y = fw.feet_y(pos, pos.y)
		f["pos"] = pos
		actor.global_position = pos
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2829")
	_sync_fighter(f, actor, pool, dist, engaged)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2831")
	var trail: WeaponTrailVfx = f.get("trail", null) as WeaponTrailVfx
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_humanoid_fighter:2832")
	if trail != null and is_instance_valid(trail):
		trail.step_trail(dt)


## cloud SK magic: the river is between them and no way over it: he says so and goes home. A blow wakes him again.
func _give_up(f: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	f.erase("fw_cut")
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _give_up:2839")
	_release_tokens(String(f["id"]))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _give_up:2840")
	f["state"] = "return"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _give_up:2841")
	f["state_t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _give_up:2842")
	f["aggro"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _give_up:2843")
	f["far_t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _give_up:2844")
	var d: Variant = DataPacks.theme_json("magic/walked.json")
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _give_up:2845")
	var lines: Array = ((d as Dictionary).get("ice", {}) as Dictionary).get("cut_off", []) if d is Dictionary else []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _give_up:2846")
	if not lines.is_empty() and sim_time >= _call_out_at:
		_call_out_at = sim_time + 7.0
		BarkLabel.spawn(_encounters_root, (f["pos"] as Vector3) + Vector3(0.0, 1.9, 0.0), String(lines[int(f["eid"]) % lines.size()]), 3.0, 30, int(f["eid"]))


## A bout done, he goes back to his post. (He stood where it had ended: before the smith's forge the key offered another bout.)
func _after_bout(f: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "return" if _flat_dist(f["pos"] as Vector3, f["home_pos"] as Vector3) > 1.0 else "idle"


## Is the bout over without his yielding? The man he fights is down, the time is up, or the hero has gone.
func _spar_over(f: Dictionary, rows: Array, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	f["spar_t"] = float(f.get("spar_t", 0.0)) + dt
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2859")
	var why := "time" if float(f["spar_t"]) >= SPAR_MAX_S else ""
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2860")
	var near := INF
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2861")
	for r: Dictionary in rows:
		if bool(r.get("ally", false)):
			continue
		# From where the bout began, not from him: he comes after a man who walks off, and measured from him nobody ever left (the
		# town offers nothing in a bout, so the smith's and the inn's keys were dead for its three minutes).
		near = minf(near, _flat_dist(f.get("spar_at", f["pos"]) as Vector3, r["pos"] as Vector3))
		if bool(r["down"]) and (int(r["slot"]) == int(f.get("target_slot", -1)) or rows.size() == 1):
			why = "hero_down"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2869")
	f["spar_far_t"] = float(f.get("spar_far_t", 0.0)) + dt if near > SPAR_LEFT_M else 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2870")
	if why == "" and float(f["spar_far_t"]) >= 5.0:
		why = "left"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2872")
	if why == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2874")
	f["spar_active"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2875")
	_release_tokens(String(f["id"]))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2876")
	f["state"] = "parted"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2877")
	f["state_t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2878")
	f["blocking"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2879")
	f["hp"] = float(f["max_hp"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2880")
	f["poise"] = float(f["max_poise"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2881")
	var body := f.get("actor", null) as EncounterActor
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2882")
	if body != null and is_instance_valid(body):
		body.fsm.revive()
		body.spec = {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2885")
	if f.get("trail") is WeaponTrailVfx:
		(f["trail"] as WeaponTrailVfx).end_swing()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spar_over:2887")
	spar_completed.emit({"duelist_id": String(f["id"]), "display_name": String(f["display_name"]), "result": why,
		"restore_player_vitals": why == "hero_down", "victories": _spar_victories})


## The record's attack state follows the body's ActionFSM: wind-up, active and recovery last what the FSM plays
## (the attack row's seconds, the telegraph floor under the wind-up, hit-stop included).
func _sync_fighter(f: Dictionary, actor: EncounterActor, pool: CombatBrain.TokenPool, dist: float, engaged: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var id := String(f["id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _sync_fighter:2895")
	var st := String(f["state"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _sync_fighter:2896")
	var fs := actor.fsm.state
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _sync_fighter:2897")
	var ranged := String(f.get("attack_token", "melee")) == "ranged"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _sync_fighter:2898")
	if st == "windup":
		f["windup_clock"] = actor.windup_clock
		if fs == ActionFSM.State.ACTIVE:
			f["state"] = "active"
			f["state_t"] = 0.0
			min_windup_played_s = minf(min_windup_played_s, actor.last_windup_s)
			if ranged:
				var row := _row_for_slot(int(f.get("target_slot", -1)))
				if f.has("caster"):
					FoeCaster.of(f).loose(self, f, row)      # cloud SK magic
				elif not row.is_empty():
					_fire_marksman_arrow(f, row["pos"] as Vector3)
				f["attack_connected"] = true
				f["shots"] = int(f["shots"]) + 1
			elif f.get("trail") is WeaponTrailVfx:
				(f["trail"] as WeaponTrailVfx).begin_swing()
		elif fs != ActionFSM.State.WINDUP:
			# Knocked out of it before the blow.
			_release_tokens(id)
			f["state"] = "chase" if engaged else "idle"
			f["state_t"] = 0.0
			f["cooldown_t"] = maxf(float(f["cooldown_t"]), 0.5)
	elif st == "active":
		if fs != ActionFSM.State.ACTIVE:
			f["state"] = "recover"
			f["state_t"] = 0.0
			pool.swing_ended(id, sim_time)
			_swing_over(id)
			if f.get("trail") is WeaponTrailVfx:
				(f["trail"] as WeaponTrailVfx).end_swing()
	elif st == "recover":
		if not actor.fsm.is_attack() and (not ranged or float(f["state_t"]) >= float(f["recover_sec"])):
			var done := String(f["attack_id"])
			f["last_attack"] = done
			var chained := false
			if actor.fsm.state == ActionFSM.State.IDLE and _brain.chains_into_next(id, done) and dist <= float(f["reach_m"]) + 0.9:
				# The second blow of a pair follows without the token going back.
				_brain_select_attack(f, "")
				chained = _brain_begin_windup(f, pool)
			if not chained:
				_release_tokens(id)
				f["state"] = "chase" if engaged else "idle"
				f["state_t"] = 0.0
				var beh: Dictionary = _brain.behaviour(id)
				f["cooldown_t"] = float(EncounterTuning.fighter_row(id).get("cooldown_s",
					0.65 if String(f["kind"]) == "duelist" else (1.4 if bool(beh.get("pushes_forward", false)) else 1.6)))
				if done == "kick":
					f["relocate_t"] = 1.6      # back off after the kick
				_brain_select_attack(f, "")


func _swing_over(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	for slot: Variant in _tokens_by_slot.keys():
		(_tokens_by_slot[slot] as CombatBrain.TokenPool).swing_ended(id, sim_time)


func _row_for_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in _rows:
		if int(r["slot"]) == slot:
			return r
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _row_for_slot:2958")
	return _rows[0] as Dictionary if not _rows.is_empty() else {}


## What the record's state adds to the body's pose when no attack clip is playing (the clips are the telegraphs).
func _fighter_overlay(f: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var D := PI / 180.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fighter_overlay:2964")
	match String(f["state"]):
		"alert":
			# Weapon levelled at the intruder, head up: seen, not yet attacking.
			var k := clampf(float(f["state_t"]) / 0.25, 0.0, 1.0)
			return {&"upper_arm_r": Vector3(-78.0 * k, -10.0 * k, 0.0) * D, &"lower_arm_r": Vector3(-12.0 * k, 0.0, 0.0) * D,
				&"head": Vector3(-10.0 * k, 0.0, 0.0) * D}
		"flee":
			return {&"torso": Vector3(18.0, 0.0, 0.0) * D, &"head": Vector3(8.0, 0.0, 0.0) * D}
		"yielded":
			return {&"torso": Vector3(24.0, 0.0, 0.0) * D, &"head": Vector3(18.0, 0.0, 0.0) * D}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fighter_overlay:2974")
	return {}


## Bandit morale (spec 5.4): half the camp down, or badly hurt with nobody near.
func _brain_morale_broken(f: Dictionary, pos: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var mr: Dictionary = _brain.morale()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_morale_broken:2980")
	var total := 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_morale_broken:2981")
	var lost := 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_morale_broken:2982")
	var ally_near := false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_morale_broken:2983")
	for o: Dictionary in _fighters:
		if String(o["kind"]) != "bandit":
			continue
		total += 1
		if not bool(o["alive"]):
			lost += 1
		elif o != f and _flat_dist(o["pos"] as Vector3, pos) <= float(mr.get("flee_hp_rule_needs_no_ally_within_m", 10.0)):
			ally_near = true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_morale_broken:2991")
	if total > 0 and float(lost) / float(total) >= float(mr.get("flee_when_group_lost_frac", 0.5)):
		return true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _brain_morale_broken:2993")
	return float(f["hp"]) < float(f["max_hp"]) * float(mr.get("flee_when_hp_frac_below", 0.2)) and not ally_near


func _tick_wolf(w: Dictionary, dt: float, rows: Array) -> void:
	var zzt := Time.get_ticks_usec()
	if _brain == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:2999")
	_brain_init(w)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3000")
	var striker := w.get("striker", null) as BeastStriker
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3001")
	if striker == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3003")
	var id := String(w["id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3004")
	var pos: Vector3 = w["pos"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3005")
	if w.has("pack") and battle_rows_fn.is_valid():
		rows = battle_rows_fn.call(w, rows)      # lane DG perils: a place's own people stand against its pack too
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3007")
	var row := _pick_target(w, rows)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3008")
	var has_target := not row.is_empty()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3009")
	var player_pos: Vector3 = (row["pos"] as Vector3) if has_target else pos + Vector3(0.0, 0.0, 4000.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3010")
	var dist := _flat_dist(pos, player_pos)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3011")
	var pk: Dictionary = _brain.pack("deepwood")
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3012")
	var role := String(w["role"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3013")
	var state := String(w["state"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3014")
	w["held"] = has_target and bool(row.get("held", false))

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3016")
	if (not (wolves_lie_low or wolves_wary) or w.has("pack")) and not bool(w["held"]) and not bool(w["aggro"]) and state != "return" and dist <= WOLF_AGGRO_RADIUS_M:
		if dist <= WOLF_AGGRO_RADIUS_M * float(row.get("scent", 1.0)):
			_alert_wolf_pack(id)
			state = String(w["state"])
		elif bool(w["alive"]):
			weather_hid = {"kind": "wolf", "id": id}

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3023")
	w["cooldown_t"] = maxf(0.0, float(w["cooldown_t"]) - dt)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3024")
	w["state_t"] = float(w["state_t"]) + dt
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3025")
	var move_spd := 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3026")
	var to_p := Vector3(player_pos.x - pos.x, 0.0, player_pos.z - pos.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3027")
	var dir_p := to_p.normalized() if to_p.length_squared() > 1e-5 else Vector3(sin(float(w["yaw"])), 0.0, cos(float(w["yaw"])))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3028")
	var yaw_to_p := atan2(dir_p.x, dir_p.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3029")
	var frame := "stand"

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3031")
	if state == "staggered":
		_wolf_tokens.release(id, sim_time)
		frame = "crouch"
		w["stagger_t"] = maxf(0.0, float(w["stagger_t"]) - dt)
		if float(w["stagger_t"]) <= 0.0:
			w["state"] = "circle" if bool(w["aggro"]) else "patrol"
			w["state_t"] = 0.0
			w["darting"] = ""
			striker.reset()
	elif state == "howl":
		# The alpha stands and howls; the pack turns to the player. Nobody attacks during the howl.
		w["yaw"] = _lerp_angle_step(float(w["yaw"]), yaw_to_p, 5.0 * dt)
		if role == "alpha" and float(w["state_t"]) <= float(pk.get("howl_s", 1.2)):
			frame = "howl"
		if float(w["state_t"]) >= float(w["alert_t"]):
			w["state"] = "circle"
			w["state_t"] = 0.0
			w["cooldown_t"] = maxf(float(w["cooldown_t"]), 0.6 if role == "runner" else 1.6)
	elif state == "return":
		# Broke off or leashed: trot back to the den, lick wounds, then prowl again.
		var lz_r: Dictionary = _brain.leash("wolf")
		var to_h := Vector3((w["home_pos"] as Vector3).x - pos.x, 0.0, (w["home_pos"] as Vector3).z - pos.z)
		if to_h.length() <= 1.2:
			w["hp"] = float(w["max_hp"])
			w["poise"] = float(w["max_poise"])
			w["state"] = "patrol"
			w["state_t"] = 0.0
		else:
			var dh := to_h.normalized()
			move_spd = float(lz_r.get("return_speed_mps", 3.0))
			pos += dh * move_spd * dt
			w["yaw"] = _lerp_angle_step(float(w["yaw"]), atan2(dh.x, dh.z), 6.0 * dt)
	elif bool(w["aggro"]):
		if state == "windup":
			# Crouch, hackles, snarl. The line of the lunge is fixed at the commit point.
			var wu := float(w["windup_sec"])
			var clock := striker.windup_clock
			frame = "crouch"
			w["yaw"] = _lerp_angle_step(float(w["yaw"]), yaw_to_p, _brain.turn_rate("windup", clock, wu) * dt)
			if not bool(w.get("committed", false)) and clock >= wu * _brain.commit_frac():
				w["committed"] = true
				w["lunge_dir"] = Vector3(sin(float(w["yaw"])), 0.0, cos(float(w["yaw"])))
		elif state == "active":
			# A straight, fixed path: no homing. A sidestep after the commit point is a clean dodge, and the jaw is
			# swept through whatever it crosses, so a raised guard or a roll answers it.
			var ldir: Vector3 = w["lunge_dir"] as Vector3
			frame = "lunge"
			if striker.fsm.hitstop <= 0.0:
				var path := float(w.get("lunge_path", 0.0))
				move_spd = path / maxf(0.05, float(w["active_sec"]))
				var step_m := minf(move_spd * dt, float(w.get("lunge_left", 0.0)))
				w["lunge_left"] = float(w.get("lunge_left", 0.0)) - step_m
				pos += ldir * step_m
				w["yaw"] = atan2(ldir.x, ldir.z)
			var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if (is_inside_tree() and get_world_3d() != null) else null
			for info: Dictionary in striker.sweep(pos, float(w["yaw"]), _row_actors(rows), _untouchables(rows), String(w["display_name"]), space):
				_report_blow(info, w, "")
		elif state == "recover":
			frame = "stand"
		else:
			# Circling. The alpha holds the player's front, the stalker and the runner take the flanks at 70 degrees.
			var lz: Dictionary = _brain.leash("wolf")
			var wounded := 0
			var pack := _pack_of(w)                # lane DG perils
			var pack_home: Vector3 = w.get("pack_home", _wolf_home)
			for o: Dictionary in pack:
				if not bool(o["alive"]) or float(o["hp"]) < float(o["max_hp"]) * float(pk.get("break_off_hp_frac", 0.4)):
					wounded += 1
			if not has_target or _flat_dist(player_pos, pack_home) > float(lz.get("leash_target_from_home_m", 35.0)) * wolf_hunger() \
					or wounded >= int(pk.get("break_off_wounded_count", 2)) + (1 if wolf_hunger() >= 1.5 else 0):
				for o2: Dictionary in pack:                      # lane DG perils: beaten off, not only shaken off
					o2["driven"] = wounded >= int(pk.get("break_off_wounded_count", 2))
				_wolf_pack_break_off(String(w.get("pack", "")))
			else:
				w["yaw"] = _lerp_angle_step(float(w["yaw"]), yaw_to_p, 7.0 * dt)
				var ring: Array = pk.get("circle_ring_m", [4.5, 6.0]) as Array
				var flank := deg_to_rad(float(pk.get("flank_angle_deg", 70.0)))
				var from_player := Vector3(pos.x - player_pos.x, 0.0, pos.z - player_pos.z)
				if role == "alpha":
					_wolf_front_angle = atan2(from_player.x, from_player.z)
				w["strafe_t"] = float(w["strafe_t"]) - dt
				if float(w["strafe_t"]) <= 0.0:
					var sw: Array = pk.get("circle_switch_dir_s", [3.0, 6.0]) as Array
					w["strafe_t"] = RealmRng.draw_float_range(world_seed, int(w["eid"]), RealmRng.STREAM_MON_HUNT, 6, int(sim_time * 10.0) & 0xFFFF, float(sw[0]), float(sw[1]))
					w["strafe_sign"] = -float(w["strafe_sign"])
				var slot_ang := _wolf_front_angle
				var radius := float(ring[0])
				if role == "stalker":
					slot_ang += flank + 0.35 * float(w["strafe_sign"])
					radius = float(ring[1])
				elif role == "runner":
					slot_ang -= flank + 0.35 * float(w["strafe_sign"])
					radius = (float(ring[0]) + float(ring[1])) * 0.5
				else:
					# The alpha paces a little across the player's front so the pack never stands still.
					slot_ang += 0.25 * float(w["strafe_sign"])
				var slot := Vector3(player_pos.x + sin(slot_ang) * radius, pos.y, player_pos.z + cos(slot_ang) * radius)
				var to_slot := Vector3(slot.x - pos.x, 0.0, slot.z - pos.z)
				var far := dist > float(pk.get("chase_beyond_m", 8.0))
				var sp := float(pk.get("chase_speed_mps", 5.4)) if far else float(pk.get("circle_speed_mps", 2.4))
				# One wolf at a time: the pack's single lunge token. The runner asks most often. The wolf whose turn it
				# is darts in from the ring to lunge range (the lunge carries 2.5 m), crouches, then springs.
				var lunge_from := 3.1
				var my_turn := float(w["cooldown_t"]) <= 0.0 and not far \
					and (_wolf_tokens.swinging.is_empty() and (String(w.get("darting", "")) != "" or _wolf_darter(pack) == ""))
				if my_turn:
					w["darting"] = "1"
					var want := "nip" if (role == "stalker" and dist <= 1.9) else "lunge"
					var from_m := 1.5 if want == "nip" else lunge_from
					if dist > from_m:
						pos += dir_p * float(pk.get("chase_speed_mps", 5.4)) * 0.8 * dt
						move_spd = float(pk.get("chase_speed_mps", 5.4)) * 0.8
					elif _brain.has_attack(id, want):
						_brain_select_attack(w, want)
						w["committed"] = false
						w["darting"] = ""
						if not _brain_begin_windup(w, _wolf_tokens):
							w["cooldown_t"] = 0.3
				elif far:
					w["darting"] = ""
					pos += dir_p * sp * dt
					move_spd = sp
				elif to_slot.length() > 0.35:
					pos += to_slot.normalized() * minf(sp * dt, to_slot.length())
					move_spd = sp
			pos = _brain_separate(w, pos, pack)
	elif wolves_wary and not wolves_lie_low and not w.has("pack") and has_target and _wary_wolf(w, role, player_pos, dist, dt):
		_wolf_tokens.release(id, sim_time)
		var step: Vector3 = w["wary_step"]
		frame = String(w["wary_frame"])
		pos += step * dt
		move_spd = step.length()
		w["yaw"] = _lerp_angle_step(float(w["yaw"]), atan2(step.x, step.z) if move_spd > 3.0 else yaw_to_p, 5.0 * dt)
	else:
		_wolf_tokens.release(id, sim_time)
		var ppts: Array = w["patrol_points"] as Array
		if ppts.size() >= 2:
			var pidx := int(w["patrol_idx"]) % ppts.size()
			var tgt_p: Vector3 = ppts[pidx] as Vector3
			var to_wp := Vector3(tgt_p.x - pos.x, 0.0, tgt_p.z - pos.z)
			if to_wp.length() < 1.1:
				w["patrol_idx"] = (pidx + 1) % ppts.size()
			else:
				var d_wp := to_wp.normalized()
				pos += d_wp * 1.95 * dt
				w["yaw"] = _lerp_angle_step(float(w["yaw"]), atan2(d_wp.x, d_wp.z), 5.0 * dt)
				move_spd = 1.95

	# The attack clock is the striker's FSM (the attack row's seconds with the telegraph floor, hit-stop included).
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3180")
	striker.tick(dt)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3181")
	state = String(w["state"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3182")
	var fs := striker.fsm.state
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3183")
	if state == "windup":
		w["windup_clock"] = striker.windup_clock
		if fs == ActionFSM.State.ACTIVE:
			if not bool(w.get("committed", false)):
				w["lunge_dir"] = Vector3(sin(float(w["yaw"])), 0.0, cos(float(w["yaw"])))
			w["state"] = "active"
			w["state_t"] = 0.0
			w["attack_connected"] = false
			var fixed := float(_brain.attack(id, String(w["attack_id"])).get("fixed_path_m", 0.0))
			w["lunge_path"] = fixed if fixed > 0.0 else _NIP_HOP_M
			w["lunge_left"] = float(w["lunge_path"])
			min_windup_played_s = minf(min_windup_played_s, striker.last_windup_s)
		elif fs != ActionFSM.State.WINDUP:
			_wolf_tokens.release(id, sim_time)
			w["state"] = "circle" if bool(w["aggro"]) else "patrol"
			w["state_t"] = 0.0
	elif state == "active":
		if fs != ActionFSM.State.ACTIVE:
			# The spring is over: the last few millimetres of the fixed path, then the landing.
			var ldir2: Vector3 = w["lunge_dir"] as Vector3
			pos += ldir2 * maxf(0.0, float(w.get("lunge_left", 0.0)))
			w["lunge_left"] = 0.0
			w["state"] = "recover"
			w["state_t"] = 0.0
			_wolf_tokens.swing_ended(id, sim_time)
	elif state == "recover":
		if fs == ActionFSM.State.IDLE:
			_wolf_tokens.release(id, sim_time)
			w["last_attack"] = String(w["attack_id"])
			w["state"] = "circle" if bool(w["aggro"]) else "patrol"
			w["state_t"] = 0.0
			w["committed"] = false
			w["cooldown_t"] = 1.4 if role == "runner" else (3.2 if role == "alpha" else 2.4)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3217")
	pos = WalkRound.of(w, false).next(w["pos"], pos, dt)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3218")
	if w.has("sf_pace"):
		pos = (w["pos"] as Vector3).lerp(pos, float(w["sf_pace"]))   # cloud SK magic: a slowed body
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3220")
	var fw := water()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3221")
	if fw != null:                                     # cloud SK magic: as the fighters
		pos = fw.step(self, w, w["pos"], pos, player_pos if bool(w["aggro"]) and has_target and String(w["state"]) != "return" else Vector3.INF, 4.0 * float(w.get("sf_pace", 1.0)), dt)
		if fw.gives_up(w):
			w.erase("fw_cut")
			_wolf_pack_break_off(String(w.get("pack", "")))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3226")
	pos.y = HandBars.height((w["pos"] as Vector3).y, _ground_y(pos.x, pos.z, pos.y), Vector2(pos.x, pos.z), dt)      # lane DG: up a pit's side, not in one frame
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3227")
	if fw != null:
		pos.y = fw.feet_y(pos, pos.y)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3229")
	w["pos"] = pos
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3230")
	w["gait_phase"] = fmod(float(w["gait_phase"]) + dt * (2.2 + move_spd * 2.4), TAU * 16.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3231")
	if frame == "stand" and move_spd > 0.3:
		var a_frame := fmod(float(w["gait_phase"]) / TAU * (1.0 if move_spd > 3.2 else 0.8), 1.0) < 0.5
		frame = ("run_a" if a_frame else "run_b") if move_spd > 3.2 else ("walk_a" if a_frame else "walk_b")
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3234")
	w["frame"] = frame
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3235")
	var wn: Node3D = w.get("node", null) as Node3D
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_wolf:3236")
	if wn != null and is_instance_valid(wn):
		wn.position = pos
		wn.rotation = Vector3(0.0, float(w["yaw"]), 0.0)


const WARY_SEE_M := 34.0         # they stand up at this distance
const WARY_KEEP_M := 17.0        # ... and let him come no nearer than this; half of it when he limps, bleeds, runs or smells of meat
const WARY_LOOK_S := 9.0         # so long they look at one who stands his ground
const WARY_GONE_M := 42.0        # gone off, they lie down again this far from him


## The pack by day in a calm world. It stands up at the wood's edge and looks, its alpha gives voice once; it goes off when he comes on,
## or when he has stood his ground a while; it keeps nearer to one who limps. It never springs. True while it has eyes for him;
## leaves its step (m/s) and look in the record.
func _wary_wolf(w: Dictionary, role: String, from: Vector3, dist: float, dt: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var mood := String(w.get("wary", ""))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _wary_wolf:3252")
	var away: Vector3 = (w["pos"] as Vector3) - from
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _wary_wolf:3253")
	away.y = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _wary_wolf:3254")
	away = away.normalized() if away.length_squared() > 0.0001 else Vector3(0.0, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _wary_wolf:3255")
	w["wary_step"] = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _wary_wolf:3256")
	w["wary_frame"] = "stand"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _wary_wolf:3257")
	if mood == "":
		if dist > WARY_SEE_M:
			return false
		w["wary"] = "look"
		w["wary_t"] = 0.0
		wary_seen += 1 if role == "alpha" else 0
		mood = "look"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _wary_wolf:3264")
	w["wary_t"] = float(w["wary_t"]) + dt
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _wary_wolf:3265")
	var keep := WARY_KEEP_M * (1.0 - 0.5 * clampf(wolf_lure, 0.0, 1.0)) + (0.0 if role == "alpha" else 2.5)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _wary_wolf:3266")
	if mood == "look":
		if role == "alpha" and float(w["wary_t"]) < float(_brain.pack("deepwood").get("howl_s", 1.2)):
			w["wary_frame"] = "howl"
		elif dist < keep - 3.0 or (float(w["wary_t"]) > WARY_LOOK_S and wolf_lure < 0.5):
			for o: Dictionary in _wolves:                   # one goes, all go
				if not o.has("pack") and String(o.get("wary", "")) != "":
					o["wary"] = "off"
		elif dist > keep + 1.0 and wolf_lure >= 0.5:
			w["wary_step"] = -away * 1.9
		elif dist > WARY_SEE_M + 8.0:
			w["wary"] = ""
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _wary_wolf:3277")
	if String(w["wary"]) == "off":
		w["wary_frame"] = "stand"
		if dist >= WARY_GONE_M:                              # they lie down there and let him be until he has been out of their sight a while
			w["wary_t"] = 0.0
			w["wary"] = "rest"
		else:
			w["wary_step"] = away * (4.2 if dist < WARY_KEEP_M else 2.2)
	elif String(w["wary"]) == "rest":
		if dist < WARY_KEEP_M:
			w["wary"] = "off"
		elif dist > WARY_GONE_M + 25.0 or float(w["wary_t"]) > 90.0:
			w["wary"] = ""
			return false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _wary_wolf:3290")
	return true


var wary_seen := 0               # how often a pack stood up so (tests, the overlay)


func set_wolves_wary(on: bool, lure := 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	wolf_lure = lure
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolves_wary:3298")
	if on == wolves_wary:
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolves_wary:3300")
	wolves_wary = on
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolves_wary:3301")
	for w: Dictionary in _wolves:
		w.erase("wary")
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolves_wary:3303")
	if on and _wolf_tokens != null:
		_wolf_pack_break_off()


## The id of the wolf already running in for its lunge ("" when the ring is whole).
func _wolf_darter(pack: Array[Dictionary]) -> String:
	var zzt := Time.get_ticks_usec()
	for o: Dictionary in pack:
		if bool(o["alive"]) and String(o.get("darting", "")) != "" and String(o["state"]) == "circle":
			return String(o["id"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _wolf_darter:3312")
	return ""


## Cloud X (QA audit 1 round 2 #2): the hero they downed has been dealt with (robbed, ransomed, carried off): the
## crag's men and the pack break off and walk home, as their leash would send them. Returns how many stood down.
func stand_down() -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd stand_down:3319")
	for f: Dictionary in _fighters:
		if String(f["kind"]) != "bandit" or not bool(f["alive"]) or not bool(f.get("aggro", false)):
			continue
		_release_tokens(String(f["id"]))
		f["aggro"] = false
		f["far_t"] = 0.0
		if not (String(f["state"]) in ["windup", "active", "recover", "staggered"]):
			f["state"] = "return"
			f["state_t"] = 0.0
		n += 1
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd stand_down:3329")
	for w: Dictionary in _wolves:
		if bool(w["alive"]) and bool(w.get("aggro", false)):
			n += 1
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd stand_down:3332")
	if _wolf_tokens != null:
		_wolf_pack_break_off("", true)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd stand_down:3334")
	return n


## The pack was driven off (Y's wolf den, ValleyPlaces): it breaks off and starts on nobody until told otherwise. A blow
## still wakes it.
func set_wolves_lie_low(on: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if on and not wolves_lie_low and _wolf_tokens != null:
		_wolf_pack_break_off()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolves_lie_low:3342")
	wolves_lie_low = on


var _wolf_den := Vector3.INF      # where the pack is at home; _wolf_home is where it hunts from now


## Where the pack hunts from (ValleyPlaces, by night, when the den is strong in the history): a stretch of road, or its den
## again (Vector3.INF). It trots there; a pack that is fighting stays until it breaks off. True when it goes, or is there.
func set_wolf_prowl(to: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	if _wolves.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolf_prowl:3353")
	if not _wolf_den.is_finite():
		_wolf_den = _wolf_home
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolf_prowl:3355")
	var at := to if to.is_finite() else _wolf_den
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolf_prowl:3356")
	if _flat_dist(at, _wolf_home) < 1.0:
		return true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolf_prowl:3358")
	for w: Dictionary in _wolves:
		if bool(w["alive"]) and bool(w["aggro"]) and not w.has("pack"):
			return false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolf_prowl:3361")
	var by := at - _wolf_home
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolf_prowl:3362")
	_wolf_home = Vector3(at.x, _ground_y(at.x, at.z, at.y), at.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolf_prowl:3363")
	for w: Dictionary in _wolves:
		if w.has("pack"):
			continue
		var h: Vector3 = (w["home_pos"] as Vector3) + by
		w["home_pos"] = Vector3(h.x, _ground_y(h.x, h.z, at.y), h.z)
		w["patrol_points"] = (w["patrol_points"] as Array).map(func(p: Vector3) -> Vector3: return Vector3(p.x + by.x, _ground_y(p.x + by.x, p.z + by.z, at.y), p.z + by.z))
		if bool(w["alive"]) and String(w["state"]) in ["patrol", "idle"]:
			w["state"] = "return"
			w["state_t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd set_wolf_prowl:3372")
	return true


func _wolf_pack_break_off(pack := "", every := false) -> void:
	var zzt := Time.get_ticks_usec()
	for o: Dictionary in _wolves:
		if not bool(o["alive"]) or (not every and String(o.get("pack", "")) != pack):
			continue
		_wolf_tokens.release(String(o["id"]), sim_time)
		o["aggro"] = false
		if not (String(o["state"]) in ["staggered", "windup", "active", "recover"]):
			o["state"] = "return"
			o["state_t"] = 0.0
		o["committed"] = false
		o["darting"] = ""


## The arrow node of an enemy-arrow record, or null when it is gone. An arrow frees itself when
## its lodge lifetime ends, so the record can outlive the node: the Variant has to be checked with
## is_instance_valid BEFORE any cast ("Trying to cast a freed object" otherwise, every tick).
func _live_arrow(rec: Dictionary) -> RangedArrowProjectile:
	var zzt := Time.get_ticks_usec()
	var node_v: Variant = rec.get("node", null)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _live_arrow:3393")
	if typeof(node_v) != TYPE_OBJECT or not is_instance_valid(node_v):
		return null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _live_arrow:3395")
	if not (node_v is RangedArrowProjectile) or (node_v as Node).is_queued_for_deletion():
		return null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _live_arrow:3397")
	return node_v as RangedArrowProjectile


## The velocity a marksman's arrow leaves with to come down on `at`'s breast: he draws along it (RigActor.shot_dir), and it flies so.
func _marksman_way(f: Dictionary, at: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var delta := at + Vector3(0.0, 1.12, 0.0) - (f["pos"] as Vector3) - Vector3(0.0, 1.38, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _marksman_way:3403")
	var flight_t := clampf(Vector2(delta.x, delta.z).length() / 34.0, 0.05, 2.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _marksman_way:3404")
	return Vector3(delta.x / flight_t, (delta.y + 0.5 * RangedArrowProjectile.GRAVITY * flight_t * flight_t) / flight_t, delta.z / flight_t)


func _fire_marksman_arrow(f: Dictionary, player_pos: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	if _projectiles_root == null or not is_instance_valid(_projectiles_root):
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fire_marksman_arrow:3410")
	var origin: Vector3 = (f["pos"] as Vector3) + Vector3(0.0, 1.38, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fire_marksman_arrow:3411")
	var aim_vel := _marksman_way(f, player_pos)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fire_marksman_arrow:3412")
	var proj := RangedArrowProjectile.create_launched(
		origin + aim_vel.normalized() * 0.45,
		aim_vel,
		"arrow",
		"steel",
		float(f.get("attack_damage", 16.0)) * float(f.get("sf_deal", 1.0)),   # cloud SK magic: a weakened arm
		0.15,
		9000 + _fighters.find(f)
	)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fire_marksman_arrow:3421")
	proj.wind = WeatherActs.arrow_push(get_parent())      # cloud WE: the wind takes his shots as it takes the hero's
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fire_marksman_arrow:3422")
	var col: StaticBody3D = f.get("collider", null) as StaticBody3D
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fire_marksman_arrow:3423")
	if col != null and is_instance_valid(col):
		proj.exclude_rids.append(col.get_rid())
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fire_marksman_arrow:3425")
	var actor := f.get("actor", null) as EncounterActor
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fire_marksman_arrow:3426")
	if actor != null and is_instance_valid(actor):
		proj.exclude_rids.append(actor.get_rid())
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fire_marksman_arrow:3428")
	_projectiles_root.add_child(proj)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fire_marksman_arrow:3429")
	_enemy_arrows.append({"node": proj, "attacker_id": String(f["id"])})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _fire_marksman_arrow:3430")
	while _enemy_arrows.size() > MAX_ACTIVE_ENEMY_ARROWS:
		var old: Dictionary = _enemy_arrows.pop_front() as Dictionary
		var op := _live_arrow(old)
		if op != null:
			if op.get_parent() != null:
				op.get_parent().remove_child(op)
			op.free()


## `near` is the nearest target row ({} when nobody is about).
func _tick_stag(s: Dictionary, dt: float, near: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var pos: Vector3 = s["pos"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3442")
	var player_pos: Vector3 = (near["pos"] as Vector3) if not near.is_empty() else pos + Vector3(0.0, 0.0, 4000.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3443")
	var dist := _flat_dist(pos, player_pos)
	# Flee radius by the player's gait (data/ai/wildlife.json red_deer: sneak 6, walk 11, run 14, sprint 22 m).
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3445")
	var gait := String(near.get("gait", ""))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3446")
	if gait == "":
		gait = player_gait if player_gait != "" else "walk"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3448")
	if bool(near.get("sprinting", false)):
		gait = "sprint"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3450")
	var flee_thresh := float(_stag_flee_m.get(gait, _stag_flee_m.get("run", 14.0))) * float(near.get("scent", 1.0))

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3452")
	if dist <= flee_thresh:
		var away := Vector3(pos.x - player_pos.x, 0.0, pos.z - player_pos.z)
		if away.length_squared() < 1e-4:
			away = Vector3.RIGHT
		s["fleeing"] = true
		s["flee_timer"] = 6.5
		s["flee_dir"] = away.normalized()
		s["state"] = "fleeing"

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3461")
	var move_spd := 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3462")
	var walking := bool(s.get("walking", false))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3463")
	if bool(s["fleeing"]):
		walking = false
		s["flee_timer"] = maxf(0.0, float(s["flee_timer"]) - dt)
		var fdir: Vector3 = s["flee_dir"] as Vector3
		var next_p := pos + fdir * float(s["move_speed"]) * dt
		# Keep gracefully inside playable valley basin
		if absf(next_p.x) > 225.0 or absf(next_p.z) > 225.0:
			var to_home := Vector3((s["home_pos"] as Vector3).x - pos.x, 0.0, (s["home_pos"] as Vector3).z - pos.z)
			fdir = to_home.normalized() if to_home.length_squared() > 1e-4 else -fdir
			s["flee_dir"] = fdir
			next_p = pos + fdir * float(s["move_speed"]) * dt
		pos = next_p
		s["yaw"] = _lerp_angle_step(float(s["yaw"]), atan2(fdir.x, fdir.z), 8.0 * dt)
		move_spd = float(s["move_speed"])
		if float(s["flee_timer"]) <= 0.0:
			s["fleeing"] = false
			s["state"] = "grazing"
	else:
		s["state"] = "grazing"
		# Calm again: a stag that bolted walks back to the herd's ground (on its walk frames) before it grazes.
		var home: Vector3 = s["home_pos"] as Vector3
		var back := Vector3(home.x - pos.x, 0.0, home.z - pos.z)
		if back.length() > (2.0 if walking else 7.0) and dist > flee_thresh * 1.6:
			walking = true
			var bdir := back.normalized()
			pos += bdir * 1.15 * dt
			s["yaw"] = _lerp_angle_step(float(s["yaw"]), atan2(bdir.x, bdir.z), 4.0 * dt)
			s["walk_m"] = float(s.get("walk_m", 0.0)) + 1.15 * dt
		else:
			walking = false
			s["graze_phase"] = fmod(float(s["graze_phase"]) + dt * 0.85, TAU * 16.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3494")
	s["walking"] = walking

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3496")
	pos = WalkRound.of(s, false).next(s["pos"], pos, dt)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3497")
	pos.y = HandBars.height((s["pos"] as Vector3).y, _ground_y(pos.x, pos.z, pos.y), Vector2(pos.x, pos.z), dt)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3498")
	s["pos"] = pos
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3499")
	s["gait_phase"] = fmod(float(s["gait_phase"]) + dt * (1.2 + move_spd * 2.1), TAU * 16.0)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3500")
	if move_spd > 0.5:
		s["frame"] = "run_a" if fmod(float(s["gait_phase"]) / TAU, 1.0) < 0.5 else "run_b"
	elif walking:
		s["frame"] = "walk_a" if fmod(float(s["walk_m"]) / 1.1, 1.0) < 0.5 else "walk_b"
	else:
		s["frame"] = "graze" if sin(float(s["graze_phase"]) * 0.5) > 0.1 else "stand"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3506")
	var sn: Node3D = s.get("node", null) as Node3D
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _tick_stag:3507")
	if sn != null and is_instance_valid(sn):
		sn.position = pos
		sn.rotation = Vector3(0.0, float(s["yaw"]), 0.0)


## Wolves and stags are drawn by BeastDraw (game/creatures), one draw call a species.
func _sync_wildlife_multimeshes(dt: float = 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	if not visuals_built or _beast_root == null or not is_instance_valid(_beast_root):
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _sync_wildlife_multimeshes:3516")
	_beast_root.sync("wolf", _wolves, dt)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _sync_wildlife_multimeshes:3517")
	_beast_root.sync("stag", _stags, dt)


# ==============================================================================
# Interactables (Ser Aldric Spar, Armory Weapon Rack, Bandit Loot Drops)
# ==============================================================================

func get_nearest_interactable(player_pos: Vector3, player_fwd: Vector3, max_dist: float = 3.2) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_nearest_interactable:3526")
	var best_score := 9999.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_nearest_interactable:3527")
	var fwd := Vector3(player_fwd.x, 0.0, player_fwd.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_nearest_interactable:3528")
	fwd = fwd.normalized() if fwd.length_squared() > 1e-6 else Vector3(0.0, 0.0, -1.0)

	# 1. Bandit Loot Drops (highest priority when standing right beside loot)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_nearest_interactable:3531")
	for d: Dictionary in _loot_drops:
		if bool(d.get("picked_up", false)):
			continue
		var dp: Vector3 = d["pos"] as Vector3
		var dist := _flat_dist(player_pos, dp)
		if dist <= max_dist:
			var sc := dist - _facing_bonus(player_pos, dp, fwd)
			if sc < best_score:
				best_score = sc
				best = {
					"id": String(d["id"]),
					"kind": "loot_drop",
					"prompt": ScreenWords.raw("valley.combat_encounters.search", {"name": String(d.get("name", ScreenWords.w("valley.combat_encounters.the_fallen")))}),
					"distance_m": snappedf(dist, 0.01),
					"pos": dp,
					"archetype": String(d["archetype"]),
					"material_tier": String(d["material_tier"]),
				}

	# 2. Smithy Armory Weapon Rack
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_nearest_interactable:3551")
	var rack_d := _flat_dist(player_pos, _armory_rack_pos)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_nearest_interactable:3552")
	if rack_d <= max_dist:
		var r_sc := rack_d - _facing_bonus(player_pos, _armory_rack_pos, fwd)
		if r_sc < best_score:
			best_score = r_sc
			best = {
				"id": "armory_weapon_rack",
				"kind": "armory_rack",
				"prompt": ScreenWords.raw("valley.combat_encounters.look_over_the_smiths_rack"),
				"distance_m": snappedf(rack_d, 0.01),
				"pos": _armory_rack_pos,
			}

	# 3. Live Sparring Duelist (Ser Aldric of Belorgard)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_nearest_interactable:3565")
	var duelist: Dictionary = _targets_by_id.get("duelist_ser_aldric", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_nearest_interactable:3566")
	if not duelist.is_empty() and bool(duelist.get("alive", false)) and not bool(duelist.get("spar_active", false)) and String(duelist["state"]) != "parted" \
			and bool(duelist.get("present", true)):
		var dpos: Vector3 = duelist["pos"] as Vector3
		var dd := _flat_dist(player_pos, dpos)
		if dd <= max_dist:
			var d_sc := dd - _facing_bonus(player_pos, dpos, fwd)
			if d_sc < best_score:
				best_score = d_sc
				best = {
					"id": "duelist_ser_aldric",
					"kind": "sparring_duelist",
					"prompt": ScreenWords.raw("valley.combat_encounters.spar_with_ser_aldric_of"),
					"distance_m": snappedf(dd, 0.01),
					"pos": dpos,
				}

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_nearest_interactable:3582")
	return best


func interact_with(interactable_id: String, loadout: WeaponLoadoutController, target_slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if interactable_id == "duelist_ser_aldric":
		return start_sparring_duel()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd interact_with:3588")
	if interactable_id == "armory_weapon_rack":
		return interact_armory_rack(loadout, target_slot)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd interact_with:3590")
	for d: Dictionary in _loot_drops:
		if String(d["id"]) == interactable_id and not bool(d.get("picked_up", false)):
			return pickup_loot_drop(interactable_id, loadout, target_slot)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd interact_with:3593")
	return {"ok": false, "error": "unknown_interactable:%s" % interactable_id}


func start_sparring_duel() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var duelist: Dictionary = _targets_by_id.get("duelist_ser_aldric", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3598")
	if duelist.is_empty():
		return {"ok": false, "error": "duelist_missing"}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3600")
	if not bool(duelist.get("present", true)):
		return {"ok": false, "error": "duelist_away", "notice": ScreenWords.w("valley.combat_encounters.ser_aldric_is_not_in_the_yard")}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3602")
	if String(duelist["state"]) == "parted":
		return {"ok": false, "error": "duelist_resting", "notice": ScreenWords.w("valley.combat_encounters.get_your_breath_first")}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3604")
	duelist["hp"] = float(duelist["max_hp"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3605")
	duelist["poise"] = float(duelist["max_poise"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3606")
	duelist["spar_active"] = true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3607")
	duelist["said_press"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3608")
	duelist["said_sweep"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3609")
	duelist["swings"] = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3610")
	duelist["met"] = 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3611")
	if _brain != null and duelist.has("brain_ready"):
		_brain_select_attack(duelist, "")
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3613")
	duelist["spar_t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3614")
	duelist["spar_far_t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3615")
	duelist["spar_at"] = duelist["pos"]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3616")
	duelist["state"] = "chase"
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3617")
	duelist["state_t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3618")
	duelist["cooldown_t"] = 0.65
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3619")
	duelist["blocking"] = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3620")
	SkFoeActs.mend(duelist)                          # cloud SK acts: a split shield is another one for the next bout
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd start_sparring_duel:3621")
	return {
		"ok": true,
		"kind": "sparring_duelist",
		"duelist_id": "duelist_ser_aldric",
		"notice": ScreenWords.w("valley.combat_encounters.ser_aldric_raises_his_heater"),
	}


## The rack in the smithy is the smith's, and what hangs on it is for sale (ItemTrade "smith"): the scene opens his boards.
func interact_armory_rack(_loadout: WeaponLoadoutController = null, _target_slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"ok": true, "kind": "armory_rack", "keeper": "smith", "notice": ""}


## The loot record `drop_id`, while there is still something to find on it ({} otherwise).
func loot_record(drop_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for d: Dictionary in _loot_drops:
		if String(d["id"]) == drop_id and not bool(d.get("picked_up", false)):
			return d
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd loot_record:3639")
	return {}


## Marks a body as gone through (its things are the player's now, or it was empty): the bundle beside it goes.
## The things themselves are LootBody's and the ledger's.
func pickup_loot_drop(drop_id: String, _loadout: WeaponLoadoutController = null, _target_slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := loot_record(drop_id)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd pickup_loot_drop:3646")
	if d.is_empty():
		return {"ok": false, "error": "loot_not_found:%s" % drop_id}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd pickup_loot_drop:3648")
	d["picked_up"] = true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd pickup_loot_drop:3649")
	var ln: Node3D = d.get("node", null) as Node3D
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd pickup_loot_drop:3650")
	if ln != null and is_instance_valid(ln):
		ln.visible = false
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd pickup_loot_drop:3652")
	return {"ok": true, "kind": "loot_drop", "drop_id": drop_id, "archetype": String(d["archetype"]), "material_tier": String(d["material_tier"]),
		"shield_kind": String(d.get("shield_kind", "")), "notice": ""}


func _spawn_loot_drop(bandit: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_drop_seq += 1
	# He leaves what he fought with (owner, 2026-12-21: loot that makes sense), and what his pack held.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3659")
	var arch := String(bandit.get("archetype", "arming_sword"))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3660")
	var tier := String(bandit.get("material_tier", "iron"))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3661")
	var sh := String(bandit.get("shield_kind", ""))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3662")
	var foe_no := int(bandit.get("foe_no", 0)) + _drop_seq
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3663")
	var pos: Vector3 = bandit["pos"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3664")
	pos.y = _ground_y(pos.x, pos.z, pos.y)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3666")
	var drop_id := "loot_%s_%d" % [arch, _drop_seq]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3667")
	var drop_node: Node3D = null
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3668")
	if visuals_built and _loot_root != null and is_instance_valid(_loot_root):
		drop_node = Node3D.new()
		drop_node.name = "Drop_" + drop_id
		drop_node.position = pos + Vector3(0.0, 0.36, 0.0)
		drop_node.position = pos + Vector3(0.0, 0.02, 0.0)
		drop_node.add_child(ValleyGear.bundle_mesh())      # his pack, beside him; the weapon is still in his hand
		_loot_root.add_child(drop_node)

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3676")
	var rec := {
		"id": drop_id,
		"drop_id": _drop_seq,
		"source_id": String(bandit["id"]),
		"archetype": arch,
		"material_tier": tier,
		"shield_kind": sh,
		"foe_no": foe_no,
		"disarmed": bool(bandit.get("disarmed", false)),       # cloud SK acts: his weapon is no longer on him
		"name": String(bandit.get("display_name", ScreenWords.w("valley.combat_encounters.the_fallen"))),
		"pos": pos,
		"picked_up": false,
		"node": drop_node,
	}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3690")
	_loot_drops.append(rec)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3691")
	var emit_info := {
		"id": drop_id,
		"source_id": String(bandit["id"]),
		"archetype": arch,
		"material_tier": tier,
		"shield_kind": sh,
		"foe_no": foe_no,
		"name": rec["name"],
		"pos": pos,
	}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3701")
	loot_dropped.emit(emit_info)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _spawn_loot_drop:3702")
	return emit_info


# ==============================================================================
# Queries, Draw-Call Audit & Deterministic SHA-256 Digest
# ==============================================================================

## True while an enemy is fighting `slot` (any slot when -1).
func is_player_in_combat(slot: int = -1) -> bool:
	var zzt := Time.get_ticks_usec()
	for f: Dictionary in _fighters:
		if not bool(f["alive"]):
			continue
		if bool(f.get("spar_active", false)) or bool(f.get("aggro", false)):
			if slot < 0 or int(f.get("target_slot", -1)) < 0 or int(f.get("target_slot", -1)) == slot:
				return true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd is_player_in_combat:3717")
	for w: Dictionary in _wolves:
		if bool(w["alive"]) and bool(w.get("aggro", false)):
			if slot < 0 or int(w.get("target_slot", -1)) < 0 or int(w.get("target_slot", -1)) == slot:
				return true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd is_player_in_combat:3721")
	return false


## A bout with a sparring partner is on.
func bout_on() -> bool:
	var zzt := Time.get_ticks_usec()
	for f: Dictionary in _fighters:
		if bool(f.get("spar_active", false)):
			return true
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd bout_on:3729")
	return false


func get_active_combat_target() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _last_hit_target_id.is_empty() and _targets_by_id.has(_last_hit_target_id):
		return get_target_status(_last_hit_target_id)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_active_combat_target:3735")
	return {}


func get_target_status(target_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _targets_by_id.has(target_id):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_target_status:3741")
	var t: Dictionary = _targets_by_id[target_id] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_target_status:3742")
	return {
		"id": String(t["id"]),
		"display_name": String(t["display_name"]),
		"kind": String(t["kind"]),
		"armor_type": String(t.get("armor_type", "none")),
		"armor_dr": float(t.get("armor_dr", 0.0)),
		"hp": snappedf(float(t["hp"]), 0.1),
		"max_hp": float(t["max_hp"]),
		"alive": bool(t["alive"]),
		"state": String(t.get("state", "idle")),
		"pos": t["pos"] as Vector3,
		"hits_taken": int(t.get("hits_taken", 0)),
		"last_damage": float(t.get("last_damage", 0.0)),
		"spar_active": bool(t.get("spar_active", false)),
		"height": float(t.get("height", 1.6)),
		"figure_m": (t["actor"] as EncounterActor).figure_height if is_instance_valid(t.get("actor")) and t["actor"] is EncounterActor else float(t.get("height", 1.6)),      # his body's own height
		"target_slot": int(t.get("target_slot", -1)),
		"present": bool(t.get("present", true)),
	}


func list_loot_drops() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd list_loot_drops:3765")
	for d: Dictionary in _loot_drops:
		out.append({
			"id": String(d["id"]),
			"archetype": String(d["archetype"]),
			"material_tier": String(d["material_tier"]),
			"shield_kind": String(d.get("shield_kind", "")),
			"pos": d["pos"] as Vector3,
			"picked_up": bool(d.get("picked_up", false)),
		})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd list_loot_drops:3774")
	return out


func get_armory_rack_position() -> Vector3:
	var zzt := Time.get_ticks_usec()
	return _armory_rack_pos


func get_encounter_summary() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var bandit_count := 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_encounter_summary:3783")
	var duelist_count := 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_encounter_summary:3784")
	var soldier_count := 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_encounter_summary:3785")
	for f: Dictionary in _fighters:
		if String(f["kind"]) == "duelist":
			duelist_count += 1
		elif String(f["kind"]) == "soldier":
			soldier_count += 1                       # lane M instanced battle
		else:
			bandit_count += 1
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_encounter_summary:3792")
	return {
		"dummies": _dummies.size(),
		"duelists": duelist_count,
		"bandits": bandit_count,
		"soldiers": soldier_count,
		"wolves": _wolves.size(),
		"stags": _stags.size(),
		"armory_rack_pos": _armory_rack_pos,
		"loot_drops": _loot_drops.size(),
		"draw_calls": get_draw_call_estimate(),
		"digest": get_state_digest(),
	}


func get_draw_call_estimate() -> int:
	var zzt := Time.get_ticks_usec()
	var total := 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_draw_call_estimate:3808")
	var stack: Array[Node] = [self]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_draw_call_estimate:3809")
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is Node3D and not (cur as Node3D).visible:
			continue
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				total += mi.mesh.get_surface_count()
		elif cur is MultiMeshInstance3D:
			var mmi := cur as MultiMeshInstance3D
			if mmi.multimesh != null and mmi.multimesh.mesh != null and mmi.multimesh.instance_count > 0:
				total += mmi.multimesh.mesh.get_surface_count()
		for ch in cur.get_children():
			stack.append(ch)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_draw_call_estimate:3823")
	return total


## Deterministic SHA-256 digest capturing every encounter entity's quantized position, HP, state & loot.
func get_state_digest() -> String:
	var zzt := Time.get_ticks_usec()
	var parts: PackedStringArray = [
		"seed=%d|hit_seq=%d|parry_seq=%d|drop_seq=%d|spar=%d" % [
			world_seed, _hit_seq, _parry_seq, _drop_seq, _spar_victories,
		]
	]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_state_digest:3833")
	for t_v: Variant in _all_targets():
		var t: Dictionary = t_v as Dictionary
		var p: Vector3 = t["pos"] as Vector3
		parts.append("%s|a=%s|st=%s|hp=%s|ht=%s|p=%s,%s,%s" % [String(t["id"]), int(1 if bool(t["alive"]) else 0), String(t.get("state", "idle")), "%.1f" % [float(t["hp"])], int(t.get("hits_taken", 0)), "%.2f" % [p.x], "%.2f" % [p.y], "%.2f" % [p.z]])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_state_digest:3837")
	for d: Dictionary in _loot_drops:
		parts.append("loot:%s:%s:%s:%d" % [
			String(d["id"]), String(d["archetype"]), String(d["material_tier"]),
			1 if bool(d.get("picked_up", false)) else 0,
		])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd get_state_digest:3842")
	return "\n".join(parts).sha256_text()


# ==============================================================================
# Internal Helpers
# ==============================================================================

func _all_targets() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _all_targets:3851")
	for d: Dictionary in _dummies:
		out.append(d)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _all_targets:3853")
	for f: Dictionary in _fighters:
		out.append(f)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _all_targets:3855")
	for w: Dictionary in _wolves:
		out.append(w)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _all_targets:3857")
	for s: Dictionary in _stags:
		out.append(s)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _all_targets:3859")
	return out


## The camp wakes: every bandit takes an ALERT beat (0.6 to 1.2 s, turn and call out) before anyone may attack. The
## one who saw the player starts at once, the others 0.2 to 0.8 s later (spec 5.2).
func _alert_bandit_camp(spotter_id: String = "") -> void:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _alert_bandit_camp:3866")
	for f: Dictionary in _fighters:
		if String(f["kind"]) != "bandit" or not bool(f["alive"]):
			continue
		if f.has("side") and String(f["id"]) != spotter_id:
			continue                       # a road fight and the crag camp do not wake each other
		n += 1
		var was := bool(f["aggro"])
		f["aggro"] = true
		if _brain == null:
			continue
		_brain_init(f)
		var st := String(f["state"])
		if st == "return":
			f["state"] = "chase"       # hit on the way home: back into it, no second alert
			f["state_t"] = 0.0
		elif not was and st in ["idle", "patrol", "chase"]:
			f["state"] = "alert"
			f["state_t"] = 0.0
			f["alert_t"] = _brain.alert_time(int(f["eid"]), n) + (0.0 if String(f["id"]) == spotter_id else _brain.wake_delay(int(f["eid"]), n))


## How hungry this world's wolves are (monsters.pressure; cloud PR): 1 where the wild is as usual or less, 1.6 at its worst.
var _wolf_hunger := 0.0


func wolf_hunger() -> float:
	var zzt := Time.get_ticks_usec()
	if _wolf_hunger <= 0.0 and is_inside_tree():
		_wolf_hunger = 1.0 + 0.2 * float(maxi(0, int(TownWorld.levels(preload("res://core/journey_knobs.gd").of_node(self))["wild"]) - 1))
		for w: Dictionary in _wolves:
			if w.has("attack_damage"):                    # a wolf that has not struck yet may not carry one
				w["attack_damage"] = float(w["attack_damage"]) * _wolf_hunger
			if w.has("base_damage"):                      # what each strike is reckoned from (_brain_init)
				w["base_damage"] = float(w["base_damage"]) * _wolf_hunger
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd wolf_hunger:3899")
	return maxf(1.0, _wolf_hunger)


func _alert_wolf_pack(spotter_id: String = "") -> void:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _alert_wolf_pack:3904")
	wolf_hunger()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _alert_wolf_pack:3905")
	var pack := String((_targets_by_id.get(spotter_id, {}) as Dictionary).get("pack", ""))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _alert_wolf_pack:3906")
	for w: Dictionary in _wolves:
		if not bool(w["alive"]) or String(w.get("pack", "")) != pack:
			continue
		n += 1
		var was := bool(w["aggro"])
		w["aggro"] = true
		if _brain == null:
			continue
		_brain_init(w)
		var st := String(w["state"])
		if st == "return":
			w["state"] = "circle"
			w["state_t"] = 0.0
		elif not was and st in ["patrol", "chase", "idle"]:
			var howl := float(_brain.pack("deepwood").get("howl_s", 1.2))
			w["state"] = "howl"
			w["state_t"] = 0.0
			w["alert_t"] = howl + (0.0 if String(w["role"]) == "alpha" else _brain.wake_delay(int(w["eid"]), n))


static func _flat_dist(a: Vector3, b: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _facing_bonus(from_p: Vector3, to_p: Vector3, fwd: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var d := Vector3(to_p.x - from_p.x, 0.0, to_p.z - from_p.z)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _facing_bonus:3932")
	if d.length_squared() < 1e-5:
		return 0.5
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _facing_bonus:3934")
	return clampf(d.normalized().dot(fwd), -1.0, 1.0) * 0.45


static func _lerp_angle_step(cur: float, tgt: float, max_step: float) -> float:
	var zzt := Time.get_ticks_usec()
	var diff := wrapf(tgt - cur, -PI, PI)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _lerp_angle_step:3939")
	return cur + clampf(diff, -max_step, max_step)


static func _pretty_name(tok: String) -> String:
	var zzt := Time.get_ticks_usec()
	var words := tok.replace("_", " ").split(" ", false)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pretty_name:3944")
	var out: PackedStringArray = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pretty_name:3945")
	for w: String in words:
		out.append(w.capitalize())
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _pretty_name:3947")
	return " ".join(out)


# ==============================================================================
# Smooth Procedural PBR Mesh Builders (Zero Boxes / Shared OrganicPropMaterials)
# ==============================================================================

static func _add_loft_rings(st: SurfaceTool, rings: Array, cap_start: bool = true, cap_end: bool = true) -> void:
	var zzt := Time.get_ticks_usec()
	var rcount := rings.size()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _add_loft_rings:3956")
	if rcount < 2:
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _add_loft_rings:3958")
	var segs: int = (rings[0] as Array).size()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _add_loft_rings:3959")
	for r in range(rcount - 1):
		var a_ring: Array = rings[r]
		var b_ring: Array = rings[r + 1]
		var v0 := float(r) / float(rcount - 1)
		var v1 := float(r + 1) / float(rcount - 1)
		for i in segs:
			var j := (i + 1) % segs
			var u0 := float(i) / float(segs)
			var u1 := float(i + 1) / float(segs)
			var p00: Vector3 = a_ring[i]["p"]
			var p10: Vector3 = a_ring[j]["p"]
			var p01: Vector3 = b_ring[i]["p"]
			var p11: Vector3 = b_ring[j]["p"]
			var c00: Color = a_ring[i]["c"]
			var c10: Color = a_ring[j]["c"]
			var c01: Color = b_ring[i]["c"]
			var c11: Color = b_ring[j]["c"]
			st.set_color(c00); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_color(c01); st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
			st.set_color(c11); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_color(c00); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_color(c11); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_color(c10); st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _add_loft_rings:3982")
	if cap_start:
		var r0: Array = rings[0]
		var c_pos := Vector3.ZERO
		for pt: Dictionary in r0:
			c_pos += pt["p"] as Vector3
		c_pos /= float(segs)
		var c_col: Color = r0[0]["c"]
		for i in segs:
			var j := (i + 1) % segs
			st.set_color(c_col); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(c_pos)
			st.set_color(r0[i]["c"]); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(r0[i]["p"])
			st.set_color(r0[j]["c"]); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(r0[j]["p"])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _add_loft_rings:3994")
	if cap_end:
		var rn: Array = rings[rcount - 1]
		var c_pos := Vector3.ZERO
		for pt: Dictionary in rn:
			c_pos += pt["p"] as Vector3
		c_pos /= float(segs)
		var c_col: Color = rn[0]["c"]
		for i in segs:
			var j := (i + 1) % segs
			st.set_color(c_col); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(c_pos)
			st.set_color(rn[j]["c"]); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(rn[j]["p"])
			st.set_color(rn[i]["c"]); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(rn[i]["p"])


static func _make_ring(center: Vector3, ax: Vector3, ay: Vector3, rx: float, ry: float, segs: int, col: Color) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _make_ring:4010")
	for i in segs:
		var a := (float(i) / float(segs)) * TAU
		out.append({"p": center + ax * (cos(a) * rx) + ay * (sin(a) * ry), "c": col})
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _make_ring:4013")
	return out


static func _add_tube(st: SurfaceTool, p0: Vector3, p1: Vector3, r0: float, r1: float, segs: int, c0: Color, c1: Color) -> void:
	var zzt := Time.get_ticks_usec()
	var d := p1 - p0
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _add_tube:4018")
	if d.length_squared() < 1e-8:
		return
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _add_tube:4020")
	var z_ax := d.normalized()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _add_tube:4021")
	var ref := Vector3.UP if absf(z_ax.y) < 0.94 else Vector3.RIGHT
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _add_tube:4022")
	var x_ax := ref.cross(z_ax).normalized()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _add_tube:4023")
	var y_ax := z_ax.cross(x_ax).normalized()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _add_tube:4024")
	var rings := [
		_make_ring(p0, x_ax, y_ax, r0, r0, segs, c0),
		_make_ring(p1, x_ax, y_ax, r1, r1, segs, c1),
	]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _add_tube:4028")
	_add_loft_rings(st, rings, true, true)


static func _commit_surface(mesh: ArrayMesh, st: SurfaceTool, mat: Material, surf_name: String) -> void:
	var zzt := Time.get_ticks_usec()
	st.generate_normals()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _commit_surface:4033")
	st.index()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _commit_surface:4034")
	var idx := mesh.get_surface_count()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _commit_surface:4035")
	st.commit(mesh)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _commit_surface:4036")
	if mesh.get_surface_count() > idx:
		mesh.surface_set_name(idx, surf_name)
		mesh.surface_set_material(idx, mat)


## Builds one of the 3 smooth-profile Armor Test Dummies (`wood` | `mail` | `plate`).
static func _build_armor_dummy_mesh(armor_type: String) -> ArrayMesh:
	var zzt := Time.get_ticks_usec()
	var mesh := ArrayMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armor_dummy_mesh:4044")
	var st_wood := SurfaceTool.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armor_dummy_mesh:4045")
	st_wood.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Turned oak central pell post + heavy base plinth + crossbeam arms
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armor_dummy_mesh:4048")
	var post_rings := [
		_make_ring(Vector3(0, 0.0, 0), Vector3.RIGHT, Vector3.BACK, 0.36, 0.36, 10, Color(0.68, 0.64, 0.58)),
		_make_ring(Vector3(0, 0.14, 0), Vector3.RIGHT, Vector3.BACK, 0.30, 0.30, 10, Color(0.80, 0.76, 0.70)),
		_make_ring(Vector3(0, 0.22, 0), Vector3.RIGHT, Vector3.BACK, 0.11, 0.11, 10, Color(0.82, 0.78, 0.74)),
		_make_ring(Vector3(0, 0.74, 0), Vector3.RIGHT, Vector3.BACK, 0.12, 0.12, 10, Color(0.92, 0.88, 0.84)),
		_make_ring(Vector3(0, 1.18, 0), Vector3.RIGHT, Vector3.BACK, 0.24, 0.18, 10, Color(1.0, 0.96, 0.90)),
		_make_ring(Vector3(0, 1.40, 0), Vector3.RIGHT, Vector3.BACK, 0.11, 0.11, 10, Color(0.92, 0.88, 0.82)),
		_make_ring(Vector3(0, 1.66, 0), Vector3.RIGHT, Vector3.BACK, 0.16, 0.16, 10, Color(1.0, 0.96, 0.90)),
		_make_ring(Vector3(0, 1.74, 0), Vector3.RIGHT, Vector3.BACK, 0.08, 0.08, 10, Color(0.95, 0.92, 0.86)),
	]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armor_dummy_mesh:4058")
	_add_loft_rings(st_wood, post_rings, true, true)
	# Crossbeam arms
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armor_dummy_mesh:4060")
	_add_tube(st_wood, Vector3(-0.56, 1.24, 0.0), Vector3(0.56, 1.24, 0.0), 0.068, 0.068, 8, Color(0.88, 0.84, 0.78), Color(0.88, 0.84, 0.78))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armor_dummy_mesh:4061")
	_commit_surface(mesh, st_wood, _PropMats.get_material("oak_timber"), "oak_timber")

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armor_dummy_mesh:4063")
	if armor_type == "mail":
		var st_mail := SurfaceTool.new()
		st_mail.begin(Mesh.PRIMITIVE_TRIANGLES)
		var mail_rings := [
			_make_ring(Vector3(0, 0.68, 0), Vector3.RIGHT, Vector3.BACK, 0.22, 0.17, 12, Color(0.65, 0.67, 0.70)),
			_make_ring(Vector3(0, 0.96, 0), Vector3.RIGHT, Vector3.BACK, 0.26, 0.20, 12, Color(0.80, 0.82, 0.85)),
			_make_ring(Vector3(0, 1.32, 0), Vector3.RIGHT, Vector3.BACK, 0.28, 0.21, 12, Color(0.88, 0.90, 0.92)),
			_make_ring(Vector3(0, 1.44, 0), Vector3.RIGHT, Vector3.BACK, 0.15, 0.14, 12, Color(0.82, 0.84, 0.88)),
			_make_ring(Vector3(0, 1.62, 0), Vector3.RIGHT, Vector3.BACK, 0.19, 0.19, 12, Color(0.90, 0.92, 0.95)),
			_make_ring(Vector3(0, 1.76, 0), Vector3.RIGHT, Vector3.BACK, 0.06, 0.06, 12, Color(0.85, 0.88, 0.92)),
		]
		_add_loft_rings(st_mail, mail_rings, true, true)
		_commit_surface(mesh, st_mail, _PropMats.get_material("forged_iron"), "forged_iron")
	elif armor_type == "plate":
		var st_steel := SurfaceTool.new()
		st_steel.begin(Mesh.PRIMITIVE_TRIANGLES)
		var cuirass_rings := [
			_make_ring(Vector3(0, 0.72, 0), Vector3.RIGHT, Vector3.BACK, 0.21, 0.16, 12, Color(0.74, 0.77, 0.82)),
			_make_ring(Vector3(0, 0.98, 0), Vector3.RIGHT, Vector3.BACK, 0.25, 0.21, 12, Color(0.90, 0.93, 0.98)),
			_make_ring(Vector3(0, 1.24, 0), Vector3.RIGHT, Vector3.BACK, 0.31, 0.24, 12, Color(1.0, 1.0, 1.0)),
			_make_ring(Vector3(0, 1.38, 0), Vector3.RIGHT, Vector3.BACK, 0.20, 0.17, 12, Color(0.92, 0.94, 0.98)),
		]
		_add_loft_rings(st_steel, cuirass_rings, true, true)
		# Domed sallet helm
		var helm_rings := [
			_make_ring(Vector3(0, 1.46, 0), Vector3.RIGHT, Vector3.BACK, 0.17, 0.19, 12, Color(0.86, 0.90, 0.94)),
			_make_ring(Vector3(0, 1.62, 0), Vector3.RIGHT, Vector3.BACK, 0.20, 0.21, 12, Color(1.0, 1.0, 1.0)),
			_make_ring(Vector3(0, 1.76, 0), Vector3.RIGHT, Vector3.BACK, 0.12, 0.13, 12, Color(0.98, 0.98, 1.0)),
			_make_ring(Vector3(0, 1.82, 0), Vector3.RIGHT, Vector3.BACK, 0.03, 0.03, 12, Color(1.0, 1.0, 1.0)),
		]
		_add_loft_rings(st_steel, helm_rings, true, true)
		_commit_surface(mesh, st_steel, _PropMats.get_material("tempered_steel"), "tempered_steel")

		# Sculpted brass pauldrons & gorget trim
		var st_brass := SurfaceTool.new()
		st_brass.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sx: float in [-0.34, 0.34]:
			_add_tube(st_brass, Vector3(sx * 0.72, 1.34, 0.0), Vector3(sx * 1.15, 1.20, 0.0), 0.13, 0.10, 8, Color(1.0, 0.94, 0.76), Color(0.90, 0.80, 0.56))
		_add_tube(st_brass, Vector3(0.0, 1.38, 0.0), Vector3(0.0, 1.47, 0.0), 0.19, 0.17, 10, Color(0.95, 0.86, 0.62), Color(1.0, 0.94, 0.72))
		_commit_surface(mesh, st_brass, _PropMats.get_material("polished_brass"), "polished_brass")

	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armor_dummy_mesh:4104")
	return mesh


## Builds the Training Yard Smithy Armory Weapon Rack (3 surfaces -> 3 draw calls!).
static func _build_armory_rack_mesh() -> ArrayMesh:
	var zzt := Time.get_ticks_usec()
	var mesh := ArrayMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armory_rack_mesh:4110")
	var st_wood := SurfaceTool.new()
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armory_rack_mesh:4111")
	st_wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armory_rack_mesh:4112")
	for sx: float in [-0.95, 0.95]:
		_add_tube(st_wood, Vector3(sx, 0.0, -0.38), Vector3(sx, 1.48, 0.0), 0.06, 0.05, 8, Color(0.72, 0.68, 0.62), Color(0.96, 0.92, 0.86))
		_add_tube(st_wood, Vector3(sx, 0.0, 0.38), Vector3(sx, 1.48, 0.0), 0.06, 0.05, 8, Color(0.72, 0.68, 0.62), Color(0.96, 0.92, 0.86))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armory_rack_mesh:4115")
	_add_tube(st_wood, Vector3(-1.05, 0.38, 0.0), Vector3(1.05, 0.38, 0.0), 0.06, 0.06, 8, Color(0.84, 0.80, 0.74), Color(0.84, 0.80, 0.74))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armory_rack_mesh:4116")
	_add_tube(st_wood, Vector3(-1.05, 1.18, 0.0), Vector3(1.05, 1.18, 0.0), 0.055, 0.055, 8, Color(0.92, 0.88, 0.82), Color(0.92, 0.88, 0.82))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armory_rack_mesh:4117")
	_commit_surface(mesh, st_wood, _PropMats.get_material("oak_timber"), "oak_timber")

	# On show: real gear from the forge (VoxelGear), points up, leaning on the top rail; one surface for all of it.
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armory_rack_mesh:4120")
	var show: Array = []
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armory_rack_mesh:4121")
	var row := [["arming_sword", "steel"], ["battle_axe", "steel"], ["falchion", "bronze"], ["flanged_mace", "iron"], ["bastard_longsword", "silvered"]]
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armory_rack_mesh:4122")
	for i in row.size():
		# The weapon's length up, its thickness toward the yard, tipped back on to the rail.
		var lean := Basis(Vector3(1, 0, 0), deg_to_rad(-7.0)) * Basis(Vector3.UP, -PI / 2.0)
		show.append([row[i][0], row[i][1], Transform3D(lean, Vector3(-0.72 + float(i) * 0.36, 0.62, 0.15))])
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armory_rack_mesh:4126")
	var gear := VoxelGear.display_mesh(show)
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armory_rack_mesh:4127")
	if gear.get_surface_count() > 0:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, gear.surface_get_arrays(0))
		mesh.surface_set_name(mesh.get_surface_count() - 1, "voxel")
		mesh.surface_set_material(mesh.get_surface_count() - 1, gear.surface_get_material(0))
	zzt = LoadTrace.zz(zzt, "valley_combat_encounters.gd _build_armory_rack_mesh:4131")
	return mesh


## Smooth procedural sculpted Timber Wolf torso, neck, head, snout & pointed ears (1 surface!).
