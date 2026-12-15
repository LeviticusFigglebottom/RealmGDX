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
signal enemy_attack_resolved(event_info: Dictionary)

const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

const AI_TICK_RADIUS_M := 95.0
const BANDIT_AGGRO_RADIUS_M := 22.0
const WOLF_AGGRO_RADIUS_M := 18.0
const STAG_SPRINT_FLEE_RADIUS_M := 16.0
const STAG_WALK_FLEE_RADIUS_M := 9.0
const SPAR_YIELD_HP_RATIO := 0.15
const HIT_COLLIDER_LAYER := 1 | (1 << 4)
const MAX_ACTIVE_ENEMY_ARROWS := 12

const ARMORY_MATERIAL_TIERS: Array[String] = ["steel", "silvered", "masterwork_gilt"]
const BANDIT_LOOT_TABLE: Array[Dictionary] = [
	{"archetype": "bastard_longsword", "material_tier": "steel", "shield": ""},
	{"archetype": "lucerne_warhammer", "material_tier": "silvered", "shield": ""},
	{"archetype": "halberd", "material_tier": "steel", "shield": ""},
	{"archetype": "flanged_mace", "material_tier": "masterwork_gilt", "shield": "heater_shield"},
	{"archetype": "rondel_dagger", "material_tier": "silvered", "shield": "buckler"},
]

var world_seed: int = 1
var visuals_built: bool = false
var sim_time: float = 0.0

var _world: ValleyWorld = null
var _style: RigStyle = null
var _npc_mat: ShaderMaterial = null
var _npc_glow: ShaderMaterial = null
var _wildlife_mat: ShaderMaterial = null

var _encounters_root: Node3D = null
var _projectiles_root: Node3D = null
var _loot_root: Node3D = null
var _vfx_root: Node3D = null

var _shared_spark_vfx: WeaponTrailVfx = null

## Entity registries (ordered Arrays + O(1) id lookup).
var _dummies: Array[Dictionary] = []
var _fighters: Array[Dictionary] = []   # Ser Aldric + 3 Watchtower Bandits
var _wolves: Array[Dictionary] = []
var _stags: Array[Dictionary] = []
var _loot_drops: Array[Dictionary] = []
var _enemy_arrows: Array[Dictionary] = []
var _targets_by_id: Dictionary = {}

## MultiMesh wildlife articulation batches (6 draw calls total for ALL 6 sculpted wolves & stags!).
var _wolf_bodies_mmi: MultiMeshInstance3D = null
var _wolf_legs_mmi: MultiMeshInstance3D = null
var _wolf_tails_mmi: MultiMeshInstance3D = null
var _stag_bodies_mmi: MultiMeshInstance3D = null
var _stag_heads_mmi: MultiMeshInstance3D = null
var _stag_legs_mmi: MultiMeshInstance3D = null

## Training Yard Smithy Armory Rack state.
var _armory_rack_node: Node3D = null
var _armory_rack_pos: Vector3 = Vector3(30.5, 2.64, 18.6)
var _armory_weapon_idx: int = 0
var _armory_shield_idx: int = 0
var _armory_tier_idx: int = 0

## Combat telemetry & deterministic event counter.
var _hit_seq: int = 0
var _parry_seq: int = 0
var _drop_seq: int = 0
var _spar_victories: int = 0
var _last_hit_target_id: String = ""
var _last_hit_event: Dictionary = {}
var _torn_down: bool = false

## AI track: enemy rules from data/ai/combat_enemies.json (game/ai/combat_brain.gd). `legacy_brains = true` runs the
## old hard-coded fighters and wolves instead.
var legacy_brains := false
var _brain: CombatBrain = null
var _tokens: CombatBrain.TokenPool = null        # the bandits' and Ser Aldric's pool for the local target
var _wolf_tokens: CombatBrain.TokenPool = null   # one lunge at a time for the pack
var _bandit_home := Vector3.ZERO
var _wolf_home := Vector3.ZERO
var _wolf_front_angle := 0.0
## Set by the AiDirector from the player's RigActor each tick: sneak, walk, run or sprint ("" = use the sprint flag).
var player_gait := ""
var _stag_flee_m: Dictionary = {"sneak": 6.0, "walk": 11.0, "run": 14.0, "sprint": 22.0}
## Shortest wind-up any enemy has actually played, and the most enemies seen in wind-up or active at once (tests).
var min_windup_played_s := INF
var peak_simultaneous_swings := 0


func _exit_tree() -> void:
	prepare_for_teardown()


# ==============================================================================
# Build & Zero-Orphan Teardown
# ==============================================================================

func build_encounters(world: ValleyWorld, p_seed: int = 1, build_visuals: bool = true) -> Dictionary:
	prepare_for_teardown()
	_torn_down = false
	_world = world
	world_seed = p_seed
	visuals_built = build_visuals
	sim_time = 0.0
	_hit_seq = 0
	_parry_seq = 0
	_drop_seq = 0
	_armory_weapon_idx = 0
	_armory_shield_idx = 0
	_armory_tier_idx = 0
	_last_hit_target_id = ""
	_last_hit_event.clear()
	_brain = CombatBrain.new(p_seed)
	for an_v: Variant in (AiData.load_doc("wildlife").get("animals", []) as Array):
		if String((an_v as Dictionary).get("id", "")) == "red_deer":
			_stag_flee_m = (an_v as Dictionary)["flee_m"] as Dictionary
	_tokens = _brain.new_token_pool("normal")
	_wolf_tokens = _brain.new_token_pool("normal")
	min_windup_played_s = INF
	peak_simultaneous_swings = 0

	_init_shared_resources()

	_encounters_root = Node3D.new()
	_encounters_root.name = "EncountersRoot"
	add_child(_encounters_root)

	_projectiles_root = Node3D.new()
	_projectiles_root.name = "EnemyProjectiles"
	add_child(_projectiles_root)

	_loot_root = Node3D.new()
	_loot_root.name = "LootDrops"
	add_child(_loot_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "CombatVfx"
	add_child(_vfx_root)

	_shared_spark_vfx = WeaponTrailVfx.new()
	_shared_spark_vfx.name = "SharedClashSparks"
	_vfx_root.add_child(_shared_spark_vfx)
	if _shared_spark_vfx.get_sparks_multimesh() != null:
		_shared_spark_vfx.get_sparks_multimesh().visible = false

	var anchors := _resolve_anchors(world)
	_build_training_yard(anchors["village_training_yard"] as Dictionary)
	_build_bandit_outpost(anchors["watchtower_bandit_camp"] as Dictionary)
	_build_wolf_pack(anchors["deepwood_wolf_pack"] as Dictionary)
	_build_woodland_stags(anchors["woodland_stags"] as Dictionary)

	if visuals_built:
		_sync_wildlife_multimeshes()

	return get_encounter_summary()


func prepare_for_teardown() -> void:
	if _torn_down and _encounters_root == null and _projectiles_root == null and _loot_root == null and _vfx_root == null:
		return
	_torn_down = true

	# Release any active enemy projectiles cleanly (and drop from lodged pool).
	for arr_rec: Dictionary in _enemy_arrows:
		var proj := _live_arrow(arr_rec)
		if proj != null:
			if proj.get_parent() != null:
				proj.get_parent().remove_child(proj)
			proj.free()
	_enemy_arrows.clear()

	for r: Node in [_encounters_root, _projectiles_root, _loot_root, _vfx_root]:
		if r != null and is_instance_valid(r):
			if r.get_parent() != null:
				r.get_parent().remove_child(r)
			r.free()

	_encounters_root = null
	_projectiles_root = null
	_loot_root = null
	_vfx_root = null
	_shared_spark_vfx = null
	_armory_rack_node = null
	_wolf_bodies_mmi = null
	_wolf_legs_mmi = null
	_wolf_tails_mmi = null
	_stag_bodies_mmi = null
	_stag_heads_mmi = null
	_stag_legs_mmi = null

	_dummies.clear()
	_fighters.clear()
	_wolves.clear()
	_stags.clear()
	_loot_drops.clear()
	_targets_by_id.clear()
	_world = null
	_brain = null
	_tokens = null
	_wolf_tokens = null
	_npc_mat = null
	_npc_glow = null
	_wildlife_mat = null
	_style = null


func _init_shared_resources() -> void:
	_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	if _npc_mat == null:
		_npc_mat = ShaderMaterial.new()
		_npc_mat.shader = ResourceLoader.load("res://shaders/voxel.gdshader") as Shader
		_npc_mat.set_shader_parameter(&"conditions", 0.0)
		_npc_mat.set_shader_parameter(&"sky_occlusion", 0.0)
	if _npc_glow == null:
		_npc_glow = ShaderMaterial.new()
		_npc_glow.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader") as Shader
	if _wildlife_mat == null:
		_wildlife_mat = _PropMats.create_vertex_tinted_material(_PropMats.KIND_CLOTH, 0.84, 0.0)


func _ground_y(x: float, z: float, fallback_y: float = 0.0) -> float:
	if _world != null and is_instance_valid(_world):
		return _world.ground_y_at(x, z)
	return fallback_y


func _resolve_anchors(world: ValleyWorld) -> Dictionary:
	var raw: Dictionary = world.get_combat_anchors() if (world != null and is_instance_valid(world)) else {}
	var out: Dictionary = {}

	var ty_c := Vector3(34.0, _ground_y(34.0, 16.0, 2.64), 16.0)
	var ty_raw: Dictionary = raw.get("village_training_yard", {}) as Dictionary
	out["village_training_yard"] = {
		"center": ty_raw.get("center", ty_c) as Vector3,
		"duelist_pos": ty_raw.get("duelist_pos", Vector3(35.5, _ground_y(35.5, 16.0, ty_c.y), 16.0)) as Vector3,
		"radius": float(ty_raw.get("radius", 8.0)),
	}

	var bc_c := Vector3(-42.0, _ground_y(-42.0, 172.0, 20.58), 172.0)
	var bc_raw: Dictionary = raw.get("watchtower_bandit_camp", {}) as Dictionary
	out["watchtower_bandit_camp"] = {
		"center": bc_raw.get("center", bc_c) as Vector3,
		"patrol_points": bc_raw.get("patrol_points", [
			Vector3(-42.0, _ground_y(-42.0, 164.0, bc_c.y), 164.0),
			Vector3(-34.0, _ground_y(-34.0, 172.0, bc_c.y), 172.0),
			Vector3(-48.0, _ground_y(-48.0, 178.0, bc_c.y), 178.0),
		]),
		"radius": float(bc_raw.get("radius", 18.0)),
	}

	var wp_c := Vector3(108.0, _ground_y(108.0, 136.0, 7.21), 136.0)
	var wp_raw: Dictionary = raw.get("deepwood_wolf_pack", {}) as Dictionary
	out["deepwood_wolf_pack"] = {
		"center": wp_raw.get("center", wp_c) as Vector3,
		"patrol_points": wp_raw.get("patrol_points", [
			Vector3(98.0, _ground_y(98.0, 130.0, wp_c.y), 130.0),
			Vector3(114.0, _ground_y(114.0, 142.0, wp_c.y), 142.0),
			Vector3(106.0, _ground_y(106.0, 152.0, wp_c.y), 152.0),
		]),
		"radius": float(wp_raw.get("radius", 24.0)),
	}

	var st_c := Vector3(158.0, _ground_y(158.0, 108.0, 9.28), 108.0)
	var st_raw: Dictionary = raw.get("woodland_stags", {}) as Dictionary
	out["woodland_stags"] = {
		"center": st_raw.get("center", st_c) as Vector3,
		"patrol_points": st_raw.get("patrol_points", [
			Vector3(150.0, _ground_y(150.0, 98.0, st_c.y), 98.0),
			Vector3(168.0, _ground_y(168.0, 114.0, st_c.y), 114.0),
			Vector3(148.0, _ground_y(148.0, 122.0, st_c.y), 122.0),
		]),
		"radius": float(st_raw.get("radius", 28.0)),
	}
	return out


# ==============================================================================
# A. Belorgard Training Yard (3 Dummies + Armory Weapon Rack + Ser Aldric)
# ==============================================================================

func _build_training_yard(anchor: Dictionary) -> void:
	var ty_root := Node3D.new()
	ty_root.name = "VillageTrainingYard"
	_encounters_root.add_child(ty_root)

	var center: Vector3 = anchor["center"] as Vector3
	var dummy_specs: Array[Dictionary] = [
		{
			"id": "dummy_timber",
			"display_name": "Timber Target Post",
			"armor_type": "wood",
			"armor_dr": 0.0,
			"impact_material": "wood",
			"offset": Vector3(-2.6, 0.0, -3.2),
		},
		{
			"id": "dummy_mail",
			"display_name": "Mail-Clad Dummy",
			"armor_type": "mail",
			"armor_dr": 0.25,
			"impact_material": "metal",
			"offset": Vector3(0.0, 0.0, -3.7),
		},
		{
			"id": "dummy_plate",
			"display_name": "Plate-Armored Knight Dummy",
			"armor_type": "plate",
			"armor_dr": 0.45,
			"impact_material": "metal",
			"offset": Vector3(2.6, 0.0, -3.2),
		},
	]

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
	var rx := center.x - 3.6
	var rz := center.z + 2.4
	_armory_rack_pos = Vector3(rx, _ground_y(rx, rz, center.y), rz)
	_armory_rack_node = Node3D.new()
	_armory_rack_node.name = "SmithyArmoryRack"
	_armory_rack_node.position = _armory_rack_pos
	_armory_rack_node.rotation.y = 0.55
	ty_root.add_child(_armory_rack_node)
	if visuals_built:
		var rack_mi := MeshInstance3D.new()
		rack_mi.name = "ArmoryRackMesh"
		rack_mi.mesh = _build_armory_rack_mesh()
		rack_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_armory_rack_node.add_child(rack_mi)

	# Live Sparring Duelist: Ser Aldric of Belorgard
	var dpos: Vector3 = anchor.get("duelist_pos", Vector3(center.x + 1.5, _ground_y(center.x + 1.5, center.z, center.y), center.z)) as Vector3
	dpos.y = _ground_y(dpos.x, dpos.z, dpos.y)
	var duelist := _spawn_humanoid_fighter(ty_root, {
		"id": "duelist_ser_aldric",
		"display_name": "Ser Aldric of Belorgard",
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
		"reach_m": 2.35,
		"guard_break": false,
		"move_speed": 2.8,
		"hostile": false,
		"spar_active": false,
		"pos": dpos,
		"patrol_points": [dpos],
		"person_seed": world_seed * 131 + 701,
		"with_trail": true,
	})
	_fighters.append(duelist)
	_targets_by_id[String(duelist["id"])] = duelist


# ==============================================================================
# B. Watchtower Crag Bandit Outpost (3 Live Hostile Bandits + Loot Drops)
# ==============================================================================

func _build_bandit_outpost(anchor: Dictionary) -> void:
	var camp_root := Node3D.new()
	camp_root.name = "WatchtowerBanditOutpost"
	_encounters_root.add_child(camp_root)

	var center: Vector3 = anchor["center"] as Vector3
	_bandit_home = center
	var pts: Array = anchor.get("patrol_points", []) as Array
	var p0: Vector3 = pts[0] as Vector3 if pts.size() > 0 else Vector3(center.x, _ground_y(center.x, center.z - 8.0, center.y), center.z - 8.0)
	var p1: Vector3 = pts[1] as Vector3 if pts.size() > 1 else Vector3(center.x + 8.0, _ground_y(center.x + 8.0, center.z, center.y), center.z)
	var p2: Vector3 = pts[2] as Vector3 if pts.size() > 2 else Vector3(center.x - 6.0, _ground_y(center.x - 6.0, center.z + 6.0, center.y), center.z + 6.0)
	p0.y = _ground_y(p0.x, p0.z, p0.y)
	p1.y = _ground_y(p1.x, p1.z, p1.y)
	p2.y = _ground_y(p2.x, p2.z, p2.y)

	var bandit_specs: Array[Dictionary] = [
		{
			"id": "bandit_skirmisher",
			"display_name": "Crag Skirmisher",
			"kind": "bandit",
			"faction": "crag_bandits",
			"role": &"guard",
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
			"reach_m": 2.25,
			"guard_break": false,
			"move_speed": 3.25,
			"hostile": true,
			"pos": p0,
			"patrol_points": [p0, p1, center],
			"person_seed": world_seed * 193 + 811,
			"loot_index": 4,
			"with_trail": true,
		},
		{
			"id": "bandit_cleaver",
			"display_name": "Ironhand Cleaver",
			"kind": "bandit",
			"faction": "crag_bandits",
			"role": &"artisan",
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
			"reach_m": 2.75,
			"guard_break": true,
			"move_speed": 2.45,
			"hostile": true,
			"pos": p1,
			"patrol_points": [p1, p2, p0],
			"person_seed": world_seed * 211 + 823,
			"loot_index": 0,
			"with_trail": true,
		},
		{
			"id": "bandit_marksman",
			"display_name": "Watchtower Marksman",
			"kind": "bandit",
			"faction": "crag_bandits",
			"role": &"farmer",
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
			"loot_index": 2,
			"with_trail": false,
		},
	]

	for bspec: Dictionary in bandit_specs:
		var fighter := _spawn_humanoid_fighter(camp_root, bspec)
		_fighters.append(fighter)
		_targets_by_id[String(fighter["id"])] = fighter


func _spawn_humanoid_fighter(parent: Node3D, spec: Dictionary) -> Dictionary:
	var f_root := Node3D.new()
	f_root.name = "Fighter_" + String(spec["id"])
	var pos: Vector3 = spec["pos"] as Vector3
	f_root.position = pos
	parent.add_child(f_root)

	var rig: Node3D = null        # a CrowdRig: one skinned mesh, one draw call (plus one per shadow cascade)
	var anim: RigAnimator = null
	var w_node: Node3D = null
	var s_node: Node3D = null
	var trail: WeaponTrailVfx = null

	var arch := String(spec.get("archetype", "arming_sword"))
	var tier := String(spec.get("material_tier", "steel"))
	var sh_kind := String(spec.get("shield_kind", ""))
	var is_2h := int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1)) >= 2

	if visuals_built:
		var look: NpcLook = NpcAssembler.look_for({
			person_seed = int(spec.get("person_seed", 701)),
			lineage_seed = int(spec.get("person_seed", 701)) / 3,
			culture = &"hearthfolk",
			role = spec.get("role", &"guard"),
			wealth = &"wealthy" if String(spec["kind"]) == "duelist" else &"common",
			sex = &"m",
			age_band = &"adult",
		}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})
		var desc := NpcAssembler.build_rig_desc(look)
		rig = CrowdRig.from_desc(desc, _npc_mat, _npc_glow)
		if rig == null:
			var vr := VoxelRig.new()
			vr.build(desc, _npc_mat, _npc_glow)
			_compact_voxel_rig_meshes(vr)
			rig = vr
		rig.name = "Rig"
		f_root.add_child(rig)

		w_node = WeaponKit.make_archetype(arch, tier)
		if w_node != null:
			rig.call(&"hold", &"weapon_r", w_node)
		if not sh_kind.is_empty():
			s_node = WeaponKit.make_shield(sh_kind, tier)
			if s_node != null:
				rig.call(&"hold", &"weapon_l", s_node)

		if bool(spec.get("with_trail", false)) and w_node != null:
			trail = WeaponTrailVfx.new()
			trail.name = "Trail_" + String(spec["id"])
			_vfx_root.add_child(trail)
			trail.attach_to_weapon(w_node)
			trail.set_trail_preset("steel" if String(spec["kind"]) == "duelist" else "blood_iron")
			if trail.get_sparks_multimesh() != null:
				trail.get_sparks_multimesh().visible = false

		if _style != null:
			anim = RigAnimator.new(_style)
			anim.family = &"heavy" if is_2h else &"blade"
			var mv := WeaponLoadoutController.get_moveset_profile(arch, "", not sh_kind.is_empty(), tier)
			anim.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
			anim.on_floor = true
			rig.call(&"set_pose", anim.evaluate(0.016))

	var body := _create_hit_collider(
		String(spec["id"]),
		String(spec.get("impact_material", "flesh")),
		String(spec.get("armor_type", "leather")),
		0.40,
		1.68,
		Vector3(0.0, 0.84, 0.0)
	)
	f_root.add_child(body)

	var patrol_arr: Array[Vector3] = []
	for p_v: Variant in (spec.get("patrol_points", [pos]) as Array):
		if p_v is Vector3:
			patrol_arr.append(p_v as Vector3)
	if patrol_arr.is_empty():
		patrol_arr.append(pos)

	return {
		"id": String(spec["id"]),
		"display_name": String(spec["display_name"]),
		"kind": String(spec["kind"]),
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
		"windup_sec": float(spec.get("windup_sec", 0.55)),
		"active_sec": float(spec.get("active_sec", 0.16)),
		"recover_sec": float(spec.get("recover_sec", 0.55)),
		"reach_m": float(spec.get("reach_m", 2.35)),
		"ranged": bool(spec.get("ranged", false)),
		"guard_break": bool(spec.get("guard_break", false)),
		"move_speed": float(spec.get("move_speed", 2.8)),
		"hostile": bool(spec.get("hostile", true)),
		"spar_active": bool(spec.get("spar_active", false)),
		"aggro": false,
		"alive": true,
		"state": "idle",        # idle | patrol | chase | windup | active | recover | block | staggered | yielded | defeated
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
		"height": 1.68,
		"head_y": 1.38,
		"loot_index": int(spec.get("loot_index", 0)),
		"loot_dropped": false,
		"node": f_root,
		"rig": rig,
		"anim": anim,
		"weapon_node": w_node,
		"shield_node": s_node,
		"trail": trail,
		"collider": body,
		"hits_taken": 0,
	}


## Compacts distal static bone meshes on combat NPC VoxelRigs (hands -> forearms, off-hand forearm ->
## upper arm, feet -> shins -> thighs, torso -> hips) so each articulated humanoid uses 7 draw calls
## instead of 15 while keeping full right-arm swing elbow bends, head/torso animation, and all sockets!
static func _compact_voxel_rig_meshes(rig: VoxelRig) -> void:
	if rig == null:
		return
	var merge_pairs: Array[Array] = [
		[&"hand_r", &"lower_arm_r"],
		[&"hand_l", &"lower_arm_l"],
		[&"lower_arm_l", &"upper_arm_l"],
		[&"foot_r", &"lower_leg_r"],
		[&"lower_leg_r", &"upper_leg_r"],
		[&"foot_l", &"lower_leg_l"],
		[&"lower_leg_l", &"upper_leg_l"],
		[&"torso", &"hips"],
	]
	for pair: Array in merge_pairs:
		var child_bone: StringName = pair[0]
		var parent_bone: StringName = pair[1]
		if not rig.meshes.has(child_bone) or not rig.meshes.has(parent_bone):
			continue
		var c_mi: MeshInstance3D = rig.meshes[child_bone] as MeshInstance3D
		var p_mi: MeshInstance3D = rig.meshes[parent_bone] as MeshInstance3D
		var c_node: Node3D = rig.bones[child_bone] as Node3D
		if c_mi == null or p_mi == null or c_mi.mesh == null or p_mi.mesh == null or c_node == null:
			continue
		var p_mat := p_mi.get_surface_override_material(0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(p_mi.mesh, 0, Transform3D.IDENTITY)
		var rel_xf := Transform3D(c_node.basis, c_node.position)
		st.append_from(c_mi.mesh, 0, rel_xf)
		var merged := st.commit()
		p_mi.mesh = merged
		if p_mat != null and merged.get_surface_count() > 0:
			p_mi.set_surface_override_material(0, p_mat)
		if c_mi.get_parent() != null:
			c_mi.get_parent().remove_child(c_mi)
		c_mi.free()
		rig.meshes.erase(child_bone)


# ==============================================================================
# C. Deepwood Wolf Pack (3 Sculpted Smooth-Mesh Timber Wolves)
# ==============================================================================

func _build_wolf_pack(anchor: Dictionary) -> void:
	var pack_root := Node3D.new()
	pack_root.name = "DeepwoodWolfPack"
	_encounters_root.add_child(pack_root)

	var center: Vector3 = anchor["center"] as Vector3
	_wolf_home = center
	var pts: Array = anchor.get("patrol_points", []) as Array
	var names: Array[String] = ["Timber Wolf Alpha", "Deepwood Stalker", "Timber Pack-Runner"]
	var ids: Array[String] = ["wolf_alpha", "wolf_stalker", "wolf_runner"]
	var wolf_body_mesh: ArrayMesh = _build_wolf_body_mesh() if visuals_built else null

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
			"reach_m": 2.1,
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
		}
		_wolves.append(rec)
		_targets_by_id[ids[i]] = rec

	if visuals_built:
		var wb_mm := MultiMesh.new()
		wb_mm.transform_format = MultiMesh.TRANSFORM_3D
		wb_mm.mesh = wolf_body_mesh
		wb_mm.instance_count = 3
		_wolf_bodies_mmi = MultiMeshInstance3D.new()
		_wolf_bodies_mmi.name = "WolfBodiesBatch"
		_wolf_bodies_mmi.multimesh = wb_mm
		_wolf_bodies_mmi.material_override = _wildlife_mat
		_wolf_bodies_mmi.extra_cull_margin = 48.0
		pack_root.add_child(_wolf_bodies_mmi)

		var leg_mm := MultiMesh.new()
		leg_mm.transform_format = MultiMesh.TRANSFORM_3D
		leg_mm.mesh = _build_animal_leg_mesh(0.068, 0.042, 0.48, Color(0.32, 0.30, 0.29))
		leg_mm.instance_count = 12
		_wolf_legs_mmi = MultiMeshInstance3D.new()
		_wolf_legs_mmi.name = "WolfLegsBatch"
		_wolf_legs_mmi.multimesh = leg_mm
		_wolf_legs_mmi.material_override = _wildlife_mat
		_wolf_legs_mmi.extra_cull_margin = 48.0
		pack_root.add_child(_wolf_legs_mmi)

		var tail_mm := MultiMesh.new()
		tail_mm.transform_format = MultiMesh.TRANSFORM_3D
		tail_mm.mesh = _build_wolf_tail_mesh()
		tail_mm.instance_count = 3
		_wolf_tails_mmi = MultiMeshInstance3D.new()
		_wolf_tails_mmi.name = "WolfTailsBatch"
		_wolf_tails_mmi.multimesh = tail_mm
		_wolf_tails_mmi.material_override = _wildlife_mat
		_wolf_tails_mmi.extra_cull_margin = 48.0
		pack_root.add_child(_wolf_tails_mmi)


# ==============================================================================
# D. Woodland Red Stags (3 Graceful Sculpted Antlered Stags)
# ==============================================================================

func _build_woodland_stags(anchor: Dictionary) -> void:
	var herd_root := Node3D.new()
	herd_root.name = "WoodlandRedStags"
	_encounters_root.add_child(herd_root)

	var center: Vector3 = anchor["center"] as Vector3
	var pts: Array = anchor.get("patrol_points", []) as Array
	var names: Array[String] = ["Great Red Hart", "Woodland Stag", "Glade Buck"]
	var ids: Array[String] = ["stag_hart", "stag_buck", "stag_yearling"]
	var stag_body_mesh: ArrayMesh = _build_stag_body_mesh() if visuals_built else null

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
		}
		_stags.append(rec)
		_targets_by_id[ids[i]] = rec

	if visuals_built:
		var sb_mm := MultiMesh.new()
		sb_mm.transform_format = MultiMesh.TRANSFORM_3D
		sb_mm.mesh = stag_body_mesh
		sb_mm.instance_count = 3
		_stag_bodies_mmi = MultiMeshInstance3D.new()
		_stag_bodies_mmi.name = "StagBodiesBatch"
		_stag_bodies_mmi.multimesh = sb_mm
		_stag_bodies_mmi.material_override = _wildlife_mat
		_stag_bodies_mmi.extra_cull_margin = 48.0
		herd_root.add_child(_stag_bodies_mmi)

		var head_mm := MultiMesh.new()
		head_mm.transform_format = MultiMesh.TRANSFORM_3D
		head_mm.mesh = _build_stag_neck_antlers_mesh()
		head_mm.instance_count = 3
		_stag_heads_mmi = MultiMeshInstance3D.new()
		_stag_heads_mmi.name = "StagAntlerHeadsBatch"
		_stag_heads_mmi.multimesh = head_mm
		_stag_heads_mmi.material_override = _wildlife_mat
		_stag_heads_mmi.extra_cull_margin = 48.0
		herd_root.add_child(_stag_heads_mmi)

		var leg_mm := MultiMesh.new()
		leg_mm.transform_format = MultiMesh.TRANSFORM_3D
		leg_mm.mesh = _build_animal_leg_mesh(0.058, 0.032, 0.82, Color(0.50, 0.31, 0.19))
		leg_mm.instance_count = 12
		_stag_legs_mmi = MultiMeshInstance3D.new()
		_stag_legs_mmi.name = "StagLegsBatch"
		_stag_legs_mmi.multimesh = leg_mm
		_stag_legs_mmi.material_override = _wildlife_mat
		_stag_legs_mmi.extra_cull_margin = 48.0
		herd_root.add_child(_stag_legs_mmi)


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

## Resolves a player melee sweep against all nearby combat targets (dummies, Ser Aldric, bandits, wolves, stags).
## Computes armor DR vs `armor_pierce`, headshot/crit, stagger, poise break, hit-stop ms, clash sparks,
## and emits `combat_hit` & `loot_dropped` signals cleanly!
func apply_player_melee_hit(
	origin: Vector3,
	forward: Vector3,
	moveset: Dictionary,
	attacker_pos: Vector3
) -> Dictionary:
	var fwd := Vector3(forward.x, 0.0, forward.z)
	fwd = fwd.normalized() if fwd.length_squared() > 1e-6 else Vector3(0.0, 0.0, -1.0)

	var reach := maxf(float(moveset.get("reach_m", 1.0)), 0.55) + 1.15
	var raw_dmg := float(moveset.get("base_damage", 18.0))
	var dmg_mult := float(moveset.get("dmg_mult", 1.0))
	raw_dmg *= dmg_mult
	var ap := clampf(float(moveset.get("armor_pierce", 0.10)), 0.0, 0.90)
	var poise_dmg := float(moveset.get("poise_damage", 1.0)) * 18.0
	var guard_break := bool(moveset.get("guard_break", false))
	var hit_stop_ms := int(moveset.get("hit_stop_ms", 60))
	var cone_cos := 0.32 if reach >= 2.2 else 0.25

	var best_target: Dictionary = {}
	var best_dist := 9999.0

	for tgt_v: Variant in _all_targets():
		var tgt: Dictionary = tgt_v as Dictionary
		if not bool(tgt.get("alive", false)):
			continue
		var tpos: Vector3 = tgt["pos"] as Vector3
		var to := Vector3(tpos.x - attacker_pos.x, 0.0, tpos.z - attacker_pos.z)
		var dist := to.length()
		var eff_reach := reach + float(tgt.get("radius", 0.45))
		if dist > eff_reach:
			continue
		if dist > 0.18:
			var dir := to / dist
			if dir.dot(fwd) < cone_cos:
				continue
		if dist < best_dist:
			best_dist = dist
			best_target = tgt

	if best_target.is_empty():
		return {"hit": false, "target_id": "", "damage": 0.0, "hit_stop_ms": 0}

	var hit_pos := (best_target["pos"] as Vector3) + Vector3(0.0, float(best_target.get("height", 1.4)) * 0.62, 0.0)
	var is_crit := origin.y >= (best_target["pos"] as Vector3).y + float(best_target.get("head_y", 1.35)) * 0.92
	return _apply_damage_to_target(best_target, {
		"raw_damage": raw_dmg,
		"armor_pierce": ap,
		"poise_damage": poise_dmg,
		"guard_break": guard_break,
		"hit_stop_ms": hit_stop_ms,
		"hit_pos": hit_pos,
		"hit_dir": fwd,
		"is_headshot": is_crit,
		"source": "melee",
		"archetype": String(moveset.get("archetype", "arming_sword")),
	})


## Handles `RangedArrowProjectile.impacted(hit_info)` cleanly for both bow arrows and elemental spell bolts!
func register_projectile_hit(hit_info: Dictionary) -> Dictionary:
	var hit_pos: Vector3 = hit_info.get("position", Vector3.ZERO) as Vector3
	var collider: Variant = hit_info.get("collider", null)
	var target: Dictionary = {}

	if collider is Node and is_instance_valid(collider):
		var col_node := collider as Node
		var cid := String(col_node.get_meta(&"combat_target_id", ""))
		if not cid.is_empty() and _targets_by_id.has(cid):
			target = _targets_by_id[cid] as Dictionary

	# Spatial fallback if projectile hit near a target (useful in deterministic tests & area sweeps).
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

	if target.is_empty():
		return {"hit": false, "target_id": "", "damage": 0.0, "impact_material": String(hit_info.get("impact_material", "stone"))}

	var is_hs := bool(hit_info.get("is_headshot", false)) or hit_pos.y >= (target["pos"] as Vector3).y + float(target.get("head_y", 1.35))
	var variant := String(hit_info.get("variant", "arrow"))
	var hit_dir := -(hit_info.get("normal", Vector3.FORWARD) as Vector3)
	if hit_dir.length_squared() < 1e-6:
		hit_dir = Vector3.FORWARD
	return _apply_damage_to_target(target, {
		"raw_damage": float(hit_info.get("damage", 22.0)),
		"armor_pierce": float(hit_info.get("armor_pierce", 0.25)),
		"poise_damage": 22.0 if variant == "spell_bolt" else 16.0,
		"guard_break": variant == "spell_bolt",
		"hit_stop_ms": 50,
		"hit_pos": hit_pos,
		"hit_dir": hit_dir.normalized(),
		"is_headshot": is_hs,
		"source": variant,
		"archetype": "spell_staff" if variant == "spell_bolt" else "recurve_bow",
	})


func _apply_damage_to_target(target: Dictionary, params: Dictionary) -> Dictionary:
	var tid := String(target["id"])
	var kind := String(target["kind"])
	var raw_dmg := maxf(1.0, float(params.get("raw_damage", 18.0)))
	var ap := clampf(float(params.get("armor_pierce", 0.10)), 0.0, 0.90)
	var armor_dr := clampf(float(target.get("armor_dr", 0.0)), 0.0, 0.85)
	var poise_dmg := float(params.get("poise_damage", 16.0))
	var guard_break := bool(params.get("guard_break", false))
	var is_hs := bool(params.get("is_headshot", false))
	var hit_pos: Vector3 = params.get("hit_pos", (target["pos"] as Vector3) + Vector3(0.0, 1.0, 0.0)) as Vector3
	var hit_dir: Vector3 = params.get("hit_dir", Vector3.FORWARD) as Vector3
	var hit_stop_ms := int(params.get("hit_stop_ms", 60))

	# Friendly duelist auto-enters spar if struck cleanly during practice.
	if kind == "duelist" and not bool(target.get("present", true)):
		return {"hit": false, "target_id": tid, "reason": "away"}
	if kind == "duelist" and not bool(target.get("spar_active", false)):
		target["spar_active"] = true
		target["state"] = "chase"

	# Check enemy shield block
	var blocked := false
	var guard_broken := false
	if bool(target.get("blocking", false)) and String(target.get("state", "")) != "staggered":
		if guard_break or poise_dmg >= 28.0:
			target["blocking"] = false
			target["state"] = "staggered"
			target["stagger_t"] = 1.0
			guard_broken = true
		else:
			blocked = true
			raw_dmg *= 0.28
			poise_dmg *= 0.55

	# Effective damage after armor DR mitigated by weapon armor_pierce
	var eff_dr := clampf(armor_dr * (1.0 - ap), 0.0, 0.85)
	var crit_mult := 1.35 if (is_hs and kind != "dummy") else 1.0
	var final_dmg := snappedf(maxf(1.0, raw_dmg * crit_mult * (1.0 - eff_dr)), 0.1)
	var dmg_ratio := snappedf(final_dmg / maxf(0.1, raw_dmg * crit_mult), 0.001)

	target["hits_taken"] = int(target.get("hits_taken", 0)) + 1
	target["last_damage"] = final_dmg

	# Spawn metallic or elemental sparks on armor / shield / spell impact!
	var spark_pos := hit_pos
	var imp_mat := String(target.get("impact_material", "flesh"))
	var sparks_spawned := 0
	if blocked or guard_broken or imp_mat == "metal" or String(params.get("source", "")) == "spell_bolt":
		var sp_col := Color(1.0, 0.72, 0.24, 1.0) if String(params.get("source", "")) == "spell_bolt" else Color(1.0, 0.88, 0.52, 1.0)
		sparks_spawned = _emit_clash_sparks(spark_pos, -hit_dir, sp_col, 14 if (blocked or guard_broken) else 10)

	# Physical wobble impulse for Training Yard Armor Test Dummies!
	if kind == "dummy":
		var axis := Vector3.UP.cross(Vector3(hit_dir.x, 0.0, hit_dir.z))
		if axis.length_squared() < 1e-5:
			axis = Vector3.RIGHT
		target["wobble_axis"] = axis.normalized()
		target["wobble_vel"] = clampf(float(target.get("wobble_vel", 0.0)) + 3.4 + final_dmg * 0.08, -9.0, 9.0)

	# Apply HP & poise damage to live combatants & wildlife
	var staggered := guard_broken
	var defeated := false
	var spar_yielded := false
	var drop_info: Dictionary = {}

	if kind != "dummy":
		target["hp"] = maxf(0.0, float(target["hp"]) - final_dmg)
		target["poise"] = float(target["poise"]) - poise_dmg
		if bool(target.get("hostile", false)):
			target["aggro"] = true
			if kind == "bandit":
				_alert_bandit_camp()
			elif kind == "wolf":
				_alert_wolf_pack()
		elif kind == "stag":
			target["fleeing"] = true
			target["flee_timer"] = 8.0
			target["flee_dir"] = Vector3(hit_dir.x, 0.0, hit_dir.z).normalized()

		if float(target["poise"]) <= 0.0:
			target["poise"] = float(target["max_poise"])
			target["state"] = "staggered"
			target["stagger_t"] = 0.95 if (legacy_brains or _brain == null) else maxf(0.95, _brain.stagger_min_s())
			target["blocking"] = false
			staggered = true

		# Ser Aldric friendly spar yield at <= 15% HP (NEVER fatal!)
		if kind == "duelist" and float(target["hp"]) <= float(target["max_hp"]) * SPAR_YIELD_HP_RATIO:
			spar_yielded = true
			target["spar_active"] = false
			target["state"] = "yielded"
			target["state_t"] = 0.0
			target["blocking"] = false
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
			var n3: Node3D = target.get("node", null) as Node3D
			if n3 != null and is_instance_valid(n3):
				n3.visible = false
			if kind == "bandit" and not bool(target.get("loot_dropped", false)):
				target["loot_dropped"] = true
				drop_info = _spawn_loot_drop(target)

	_hit_seq += 1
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
	_last_hit_target_id = tid
	_last_hit_event = result.duplicate(true)
	combat_hit.emit(result)
	return result


## Resolves player block or timed parry against an incoming strike (from Ser Aldric, bandits, wolves, or enemy arrows!).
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
		var sparks := _emit_clash_sparks(spark_at, Vector3.UP, Color(1.0, 0.92, 0.56, 1.0), 18)
		if not attacker.is_empty() and bool(attacker.get("alive", false)):
			attacker["state"] = "staggered"
			attacker["stagger_t"] = 1.20
			attacker["blocking"] = false
			attacker["attack_connected"] = true
			if attacker.get("trail") is WeaponTrailVfx:
				(attacker["trail"] as WeaponTrailVfx).end_swing()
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
			"sparks_spawned": sparks,
		}
		parry_triggered.emit(pinfo)
		return pinfo

	# Standard shield / weapon guard block
	var guard_broken := bool(attacker.get("guard_break", false)) and incoming_poise >= 30.0
	var sparks_b := _emit_clash_sparks(spark_at, Vector3.UP, Color(1.0, 0.80, 0.42, 1.0), 10)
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
		"sparks_spawned": sparks_b,
	}


## Deterministic tick for ALL 4 combat encounters with strict 95 m distance culling!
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
	var player_damage_taken := 0.0
	var events: Array[Dictionary] = []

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
		if not bool(f["alive"]):
			continue
		var dist := _flat_dist(f["pos"] as Vector3, player_pos)
		if dist > AI_TICK_RADIUS_M and not _brain_still_busy(f):
			culled_ai_count += 1
			continue
		active_ai_count += 1
		var ev := _tick_humanoid_fighter(f, safe_dt, player_pos, player_blocking, player_parry_window)
		if not ev.is_empty():
			player_damage_taken += float(ev.get("player_damage", 0.0))
			events.append(ev)

	# 3. Step Deepwood Wolves with <= 95 m culling
	var wolves_moved := false
	for w: Dictionary in _wolves:
		if not bool(w["alive"]):
			continue
		var dist := _flat_dist(w["pos"] as Vector3, player_pos)
		if dist > AI_TICK_RADIUS_M and not _brain_still_busy(w):
			culled_ai_count += 1
			continue
		active_ai_count += 1
		wolves_moved = true
		var wev := _tick_wolf(w, safe_dt, player_pos, player_blocking, player_parry_window)
		if not wev.is_empty():
			player_damage_taken += float(wev.get("player_damage", 0.0))
			events.append(wev)

	# 4. Step Woodland Red Stags with <= 95 m culling
	var stags_moved := false
	for s: Dictionary in _stags:
		if not bool(s["alive"]):
			continue
		var dist := _flat_dist(s["pos"] as Vector3, player_pos)
		if dist > AI_TICK_RADIUS_M:
			culled_ai_count += 1
			continue
		active_ai_count += 1
		stags_moved = true
		_tick_stag(s, safe_dt, player_pos, player_sprinting)

	if visuals_built and (wolves_moved or stags_moved):
		_sync_wildlife_multimeshes()

	# 5. Step active enemy arrows fired by Watchtower Marksman
	if not _enemy_arrows.is_empty():
		var keep_arrows: Array[Dictionary] = []
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if (is_inside_tree() and get_world_3d() != null) else null
		for arec: Dictionary in _enemy_arrows:
			var proj := _live_arrow(arec)
			if proj == null or proj.state == RangedArrowProjectile.State.EXPIRED:
				continue
			if proj.is_flying():
				proj.step_ballistic(safe_dt, space)
				var ppos := proj.global_position if proj.is_inside_tree() else proj.position
				var player_chest := player_pos + Vector3(0.0, 1.10, 0.0)
				if ppos.distance_to(player_chest) <= 0.72:
					var ev_a: Dictionary
					if player_blocking or player_parry_window:
						ev_a = try_player_block_or_parry(proj.base_damage, 12.0, player_parry_window, String(arec.get("attacker_id", "bandit_marksman")), ppos)
					else:
						ev_a = {
							"result": "hit",
							"attacker_id": String(arec.get("attacker_id", "bandit_marksman")),
							"player_damage": proj.base_damage,
							"source": "enemy_arrow",
							"hit_pos": ppos,
						}
					player_damage_taken += float(ev_a.get("player_damage", 0.0))
					events.append(ev_a)
					enemy_attack_resolved.emit(ev_a)
					proj.lodge_at(ppos, Vector3.UP, null, "wood", false)
			keep_arrows.append(arec)
		_enemy_arrows = keep_arrows

	# 6. Gently rotate & hover unclaimed Lootable Weapon Drops + step shared clash sparks
	for d_rec: Dictionary in _loot_drops:
		if bool(d_rec.get("picked_up", false)):
			continue
		var ln: Node3D = d_rec.get("node", null) as Node3D
		if ln != null and is_instance_valid(ln):
			var base_p: Vector3 = d_rec["pos"] as Vector3
			ln.position = base_p + Vector3(0.0, 0.36 + sin(sim_time * 2.4 + float(d_rec["drop_id"])) * 0.06, 0.0)
			ln.rotation.y = fmod(sim_time * 1.1 + float(d_rec["drop_id"]), TAU)

	if _shared_spark_vfx != null and is_instance_valid(_shared_spark_vfx):
		_shared_spark_vfx.step_trail(safe_dt)
		var sm := _shared_spark_vfx.get_sparks_multimesh()
		if sm != null:
			sm.visible = _shared_spark_vfx.get_active_spark_count() > 0

	return {
		"active_ai": active_ai_count,
		"culled_ai": culled_ai_count,
		"player_damage": snappedf(player_damage_taken, 0.1),
		"events": events,
		"in_combat": is_player_in_combat(),
	}


# ==============================================================================
# AI track: data-driven brains (data/ai/combat_enemies.json through CombatBrain)
# ==============================================================================

const _ATTACK_DAMAGE_MULT := {
	"light_slash": 1.0, "combo_second": 1.15, "buckler_bash": 0.4, "overhead_chop": 1.0, "sweep": 0.8,
	"bow_loose": 1.0, "kick": 0.4, "strike": 1.0, "lunge": 1.0, "nip": 0.5,
}
const _ATTACK_HALF_ARC_DEG := 55.0
const _ATTACK_WIDE_HALF_ARC_DEG := 85.0


## An enemy that is in a fight, or on its way home from one, is ticked whatever the distance to the player (spec 6.1),
## so a player who leaves by waystone or at a sprint still drops out of combat when the leash runs out.
func _brain_still_busy(f: Dictionary) -> bool:
	if legacy_brains or _brain == null:
		return false
	return bool(f.get("aggro", false)) or String(f["state"]) in ["return", "flee", "howl", "alert", "windup", "active", "recover", "staggered"]


func _brain_init(f: Dictionary) -> void:
	if f.has("brain_ready"):
		return
	f["brain_ready"] = true
	var id := String(f["id"])
	f["eid"] = AiData.key_id(id)
	f["base_damage"] = float(f["attack_damage"])
	f["base_poise"] = float(f["attack_poise"])
	f["attack_id"] = ""
	f["last_attack"] = ""
	f["alert_t"] = 0.0
	f["shots"] = 0
	f["relocate_t"] = 0.0
	f["player_blocks"] = 0
	f["rallied"] = false
	f["far_t"] = 0.0
	f["strafe_t"] = 0.0
	f["hit_arc_deg"] = _ATTACK_HALF_ARC_DEG
	if not f.has("strafe_sign"):
		f["strafe_sign"] = 1.0 if (int(f["eid"]) & 1) == 0 else -1.0
	if not f.has("present"):
		f["present"] = true
	if String(f["kind"]) == "wolf":
		f["role"] = String(_brain.enemy(id).get("pack_role", "runner"))
		f["lunge_dir"] = Vector3.FORWARD
	_brain_select_attack(f, "")


## Loads the next attack of the enemy's pattern into the fighter record (wind-up with the 0.40 s floor applied).
func _brain_select_attack(f: Dictionary, forced_id: String) -> void:
	var id := String(f["id"])
	var a: Dictionary = _brain.attack(id, forced_id) if forced_id != "" else _brain.next_attack(id, String(f.get("last_attack", "")), int(f.get("player_blocks", 0)))
	if a.is_empty():
		f["windup_sec"] = maxf(float(f["windup_sec"]), _brain.floor_s)
		return
	var aid := String(a["id"])
	f["attack_id"] = aid
	f["windup_sec"] = float(a["windup_s"])
	f["active_sec"] = float(a["active_s"])
	f["recover_sec"] = float(a["recover_s"])
	f["attack_token"] = String(a.get("token", "melee"))
	f["attack_damage"] = snappedf(float(f["base_damage"]) * float(_ATTACK_DAMAGE_MULT.get(aid, 1.0)), 0.1)
	f["attack_poise"] = float(f["base_poise"]) * (2.0 if bool(a.get("poise_damage", false)) else 1.0)
	if String(f["kind"]) != "wolf":
		f["guard_break"] = bool(a.get("guard_break", false))
		f["hit_arc_deg"] = _ATTACK_WIDE_HALF_ARC_DEG if String(a.get("arc", "")) == "wide" else _ATTACK_HALF_ARC_DEG


func _brain_begin_windup(f: Dictionary, pool: CombatBrain.TokenPool) -> bool:
	if not pool.request(String(f["id"]), String(f.get("attack_token", "melee")), sim_time):
		return false
	f["state"] = "windup"
	f["state_t"] = 0.0
	f["blocking"] = false
	f["attack_connected"] = false
	min_windup_played_s = minf(min_windup_played_s, float(f["windup_sec"]))
	peak_simultaneous_swings = maxi(peak_simultaneous_swings, pool.swinging.size())
	return true


func _brain_separate(f: Dictionary, pos: Vector3, others: Array[Dictionary]) -> Vector3:
	var sep := _brain.separation_m()
	for o: Dictionary in others:
		if o == f or not bool(o["alive"]):
			continue
		var op: Vector3 = o["pos"]
		var d := Vector3(pos.x - op.x, 0.0, pos.z - op.z)
		var dist := d.length()
		if dist < sep and dist > 0.001:
			pos += d / dist * (sep - dist) * 0.5
	return pos


## True when the target stands inside the attacker's swing: within reach and inside the arc it is facing. The facing
## is fixed for the active frames, so stepping round the blow avoids it.
func _brain_in_swing(f: Dictionary, pos: Vector3, target: Vector3, reach: float) -> bool:
	var to := Vector3(target.x - pos.x, 0.0, target.z - pos.z)
	var dist := to.length()
	if dist > reach:
		return false
	if dist < 0.35:
		return true
	var yaw := float(f["yaw"])
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	return rad_to_deg(acos(clampf(fwd.dot(to / dist), -1.0, 1.0))) <= float(f.get("hit_arc_deg", _ATTACK_HALF_ARC_DEG))


## Ser Aldric is one man. The AiDirector calls this from his schedule: he stands on the yard post only while he is
## drilling there. A duel in progress is never interrupted. Returns true while this encounter is showing him.
func set_duelist_present(on: bool) -> bool:
	var f: Dictionary = _targets_by_id.get("duelist_ser_aldric", {}) as Dictionary
	if f.is_empty():
		return false
	var want := on or bool(f.get("spar_active", false)) or String(f.get("state", "")) == "yielded"
	if bool(f.get("present", true)) != want:
		f["present"] = want
		var n3: Node3D = f.get("node", null) as Node3D
		if n3 != null and is_instance_valid(n3):
			n3.visible = want
		var col: StaticBody3D = f.get("collider", null) as StaticBody3D
		if col != null and is_instance_valid(col):
			col.collision_layer = HIT_COLLIDER_LAYER if want else 0
		if want:
			f["pos"] = f["home_pos"]
			f["state"] = "idle"
	return want and visuals_built


func _tick_humanoid_fighter(
	f: Dictionary,
	dt: float,
	player_pos: Vector3,
	player_blocking: bool,
	player_parry_window: bool
) -> Dictionary:
	if legacy_brains or _brain == null:
		return _tick_humanoid_fighter_legacy(f, dt, player_pos, player_blocking, player_parry_window)
	_brain_init(f)
	if not bool(f.get("present", true)):
		return {}
	var id := String(f["id"])
	var pos: Vector3 = f["pos"] as Vector3
	var dist := _flat_dist(pos, player_pos)
	var state := String(f["state"])
	var kind := String(f["kind"])
	var event_out: Dictionary = {}
	var is_bandit := kind == "bandit"
	var home: Vector3 = _bandit_home if is_bandit else (f["home_pos"] as Vector3)

	# Bandits notice a player within 22 m; the camp then takes its ALERT beat before anybody attacks.
	if is_bandit and not bool(f["aggro"]) and state != "return" and dist <= BANDIT_AGGRO_RADIUS_M:
		_alert_bandit_camp(id)
		state = String(f["state"])

	var engaged := (kind == "duelist" and bool(f["spar_active"])) or (is_bandit and bool(f["aggro"]))
	var move_speed_actual := 0.0
	f["cooldown_t"] = maxf(0.0, float(f["cooldown_t"]) - dt)
	f["state_t"] = float(f["state_t"]) + dt
	var to_p := Vector3(player_pos.x - pos.x, 0.0, player_pos.z - pos.z)
	var dir_p := to_p.normalized() if to_p.length_squared() > 1e-5 else Vector3(sin(float(f["yaw"])), 0.0, cos(float(f["yaw"])))
	var yaw_to_p := atan2(dir_p.x, dir_p.z)
	var speed := float(f["move_speed"])

	if state == "staggered":
		_tokens.release(id, sim_time)
		f["stagger_t"] = maxf(0.0, float(f["stagger_t"]) - dt)
		f["blocking"] = false
		if float(f["stagger_t"]) <= 0.0:
			f["state"] = "chase" if engaged else "idle"
			f["state_t"] = 0.0
			f["cooldown_t"] = maxf(float(f["cooldown_t"]), 0.5)
	elif state == "yielded":
		_tokens.release(id, sim_time)
		f["blocking"] = false
		if float(f["state_t"]) >= 3.5:
			f["state"] = "idle"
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
			f["blocking"] = false
			f["yaw"] = _lerp_angle_step(float(f["yaw"]), yaw_to_p, _brain.turn_rate("windup", float(f["state_t"]), float(f["windup_sec"])) * dt)
			if float(f["state_t"]) >= float(f["windup_sec"]):
				f["state"] = "active"
				f["state_t"] = 0.0
				f["attack_connected"] = false
				if String(f.get("attack_token", "melee")) == "ranged":
					_fire_marksman_arrow(f, player_pos)
					f["attack_connected"] = true
					f["shots"] = int(f["shots"]) + 1
				elif f.get("trail") is WeaponTrailVfx:
					(f["trail"] as WeaponTrailVfx).begin_swing()
		elif state == "active":
			# The facing is fixed while the blow lands.
			var melee := String(f.get("attack_token", "melee")) != "ranged"
			var swing_reach := (1.6 if String(f["attack_id"]) == "kick" else reach) + 0.45
			if not bool(f["attack_connected"]) and melee and _brain_in_swing(f, pos, player_pos, swing_reach):
				f["attack_connected"] = true
				if player_blocking or player_parry_window:
					event_out = try_player_block_or_parry(
						float(f["attack_damage"]),
						float(f["attack_poise"]),
						player_parry_window,
						id,
						player_pos + Vector3(0.0, 1.25, 0.0)
					)
					f["player_blocks"] = int(f["player_blocks"]) + 1
				else:
					f["player_blocks"] = 0
					event_out = {
						"result": "hit",
						"attacker_id": id,
						"attacker_name": String(f["display_name"]),
						"attack_id": String(f["attack_id"]),
						"player_damage": float(f["attack_damage"]),
						"hit_pos": player_pos + Vector3(0.0, 1.15, 0.0),
					}
				enemy_attack_resolved.emit(event_out)
			if float(f["state_t"]) >= float(f["active_sec"]):
				if String(f["state"]) == "active":
					f["state"] = "recover"
					f["state_t"] = 0.0
				_tokens.swing_ended(id, sim_time)
				if f.get("trail") is WeaponTrailVfx:
					(f["trail"] as WeaponTrailVfx).end_swing()
		elif state == "recover":
			if float(f["state_t"]) >= float(f["recover_sec"]):
				var done := String(f["attack_id"])
				f["last_attack"] = done
				var chained := false
				if _brain.chains_into_next(id, done) and dist <= reach + 1.4:
					# The second blow of a pair follows without the token going back.
					_brain_select_attack(f, "")
					chained = _brain_begin_windup(f, _tokens)
				if not chained:
					_tokens.release(id, sim_time)
					f["state"] = "chase"
					f["state_t"] = 0.0
					f["cooldown_t"] = 0.65 if kind == "duelist" else (1.4 if bool(beh.get("pushes_forward", false)) else 1.1)
					if done == "kick":
						f["relocate_t"] = 1.6      # back off after the kick
					_brain_select_attack(f, "")
		else:
			f["yaw"] = _lerp_angle_step(float(f["yaw"]), yaw_to_p, 8.0 * dt)
			var left := false
			# Leash: the camp does not follow a player across the valley.
			if is_bandit:
				var lz: Dictionary = _brain.leash("bandit")
				f["far_t"] = float(f["far_t"]) + dt if dist > 30.0 else 0.0
				if _flat_dist(player_pos, home) > float(lz.get("leash_target_from_home_m", 40.0)) \
						or float(f["far_t"]) >= float(lz.get("leash_no_sight_no_damage_s", 10.0)):
					_tokens.release(id, sim_time)
					f["state"] = "return"
					f["state_t"] = 0.0
					f["aggro"] = false
					f["far_t"] = 0.0
					left = true
				elif not bool(f["rallied"]) and _brain_morale_broken(f, pos):
					_tokens.release(id, sim_time)
					f["state"] = "flee"
					f["state_t"] = 0.0
					left = true
			if left:
				pass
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
					_brain_select_attack(f, "kick")
					if not _brain_begin_windup(f, _tokens):
						_brain_select_attack(f, "bow_loose")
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
					_brain_begin_windup(f, _tokens)
			else:
				var ring: Array = _brain.ring_wait_m()
				var strafe: Array = beh.get("strafe_m", ring) as Array
				var pushes := bool(beh.get("pushes_forward", false))
				var tangent := Vector3(-dir_p.z, 0.0, dir_p.x) * float(f["strafe_sign"])
				f["strafe_t"] = float(f["strafe_t"]) - dt
				if float(f["strafe_t"]) <= 0.0:
					f["strafe_t"] = RealmRng.draw_float_range(world_seed, int(f["eid"]), RealmRng.STREAM_MON_HUNT, 5, int(sim_time * 10.0) & 0xFFFF, 2.0, 4.0)
					f["strafe_sign"] = -float(f["strafe_sign"])
				var ready := float(f["cooldown_t"]) <= 0.0
				if ready and dist <= reach:
					if not _brain_begin_windup(f, _tokens):
						# No token: hold the ring and wait, never attack.
						f["cooldown_t"] = 0.25
				elif ready:
					pos += dir_p * speed * dt
					move_speed_actual = speed
				elif pushes or kind == "duelist":
					# The cleaver keeps the pressure on: he closes and stands in the player's face.
					if dist > reach * 0.82:
						pos += dir_p * speed * (0.7 if pushes else 1.0) * dt
						move_speed_actual = speed * (0.7 if pushes else 1.0)
					elif not String(f["shield_kind"]).is_empty() and float(f["cooldown_t"]) > 0.25:
						f["blocking"] = true
				else:
					# Between attacks: back to strafing range, circle, shield up.
					var lo := float(strafe[0])
					var hi := float(strafe[1])
					var radial := 0.0
					if dist < lo:
						radial = -0.6
					elif dist > hi:
						radial = 0.9
					pos += (dir_p * radial + tangent * 0.55).normalized() * speed * 0.6 * dt
					move_speed_actual = speed * 0.6
					if not String(f["shield_kind"]).is_empty():
						f["blocking"] = true
		pos = _brain_separate(f, pos, _fighters)
	else:
		# Unengaged patrol for bandits or calm ready posture for Ser Aldric
		_tokens.release(id, sim_time)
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
			if to_p.length() <= 10.0 and to_p.length() > 0.1:
				f["yaw"] = _lerp_angle_step(float(f["yaw"]), yaw_to_p, 4.0 * dt)

	pos.y = _ground_y(pos.x, pos.z, pos.y)
	f["pos"] = pos
	var n3: Node3D = f.get("node", null) as Node3D
	if n3 != null and is_instance_valid(n3):
		n3.position = pos
		n3.rotation.y = float(f["yaw"])

	_animate_humanoid_fighter(f, dt, move_speed_actual)
	return event_out


## Bandit morale (spec 5.4): half the camp down, or badly hurt with nobody near.
func _brain_morale_broken(f: Dictionary, pos: Vector3) -> bool:
	var mr: Dictionary = _brain.morale()
	var total := 0
	var lost := 0
	var ally_near := false
	for o: Dictionary in _fighters:
		if String(o["kind"]) != "bandit":
			continue
		total += 1
		if not bool(o["alive"]):
			lost += 1
		elif o != f and _flat_dist(o["pos"] as Vector3, pos) <= float(mr.get("flee_hp_rule_needs_no_ally_within_m", 10.0)):
			ally_near = true
	if total > 0 and float(lost) / float(total) >= float(mr.get("flee_when_group_lost_frac", 0.5)):
		return true
	return float(f["hp"]) < float(f["max_hp"]) * float(mr.get("flee_when_hp_frac_below", 0.2)) and not ally_near


func _tick_wolf(
	w: Dictionary,
	dt: float,
	player_pos: Vector3,
	player_blocking: bool,
	player_parry_window: bool
) -> Dictionary:
	if legacy_brains or _brain == null:
		return _tick_wolf_legacy(w, dt, player_pos, player_blocking, player_parry_window)
	_brain_init(w)
	var id := String(w["id"])
	var pos: Vector3 = w["pos"] as Vector3
	var dist := _flat_dist(pos, player_pos)
	var event_out: Dictionary = {}
	var pk: Dictionary = _brain.pack("deepwood")
	var role := String(w["role"])
	var state := String(w["state"])

	if not bool(w["aggro"]) and state != "return" and dist <= WOLF_AGGRO_RADIUS_M:
		_alert_wolf_pack(id)
		state = String(w["state"])

	w["cooldown_t"] = maxf(0.0, float(w["cooldown_t"]) - dt)
	w["state_t"] = float(w["state_t"]) + dt
	var move_spd := 0.0
	var to_p := Vector3(player_pos.x - pos.x, 0.0, player_pos.z - pos.z)
	var dir_p := to_p.normalized() if to_p.length_squared() > 1e-5 else Vector3(sin(float(w["yaw"])), 0.0, cos(float(w["yaw"])))
	var yaw_to_p := atan2(dir_p.x, dir_p.z)
	var pitch := 0.0
	var crouch := 0.0

	if state == "staggered":
		_wolf_tokens.release(id, sim_time)
		w["stagger_t"] = maxf(0.0, float(w["stagger_t"]) - dt)
		if float(w["stagger_t"]) <= 0.0:
			w["state"] = "circle" if bool(w["aggro"]) else "patrol"
			w["state_t"] = 0.0
			w["darting"] = ""
	elif state == "howl":
		# The alpha stands and howls; the pack turns to the player. Nobody attacks during the howl.
		w["yaw"] = _lerp_angle_step(float(w["yaw"]), yaw_to_p, 5.0 * dt)
		if role == "alpha" and float(w["state_t"]) <= float(pk.get("howl_s", 1.2)):
			pitch = -0.5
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
			w["yaw"] = _lerp_angle_step(float(w["yaw"]), yaw_to_p, _brain.turn_rate("windup", float(w["state_t"]), wu) * dt)
			var k := _brain.pose_weight(float(w["state_t"]), wu)
			crouch = -0.12 * k
			pitch = -0.2 * k
			if not bool(w.get("committed", false)) and float(w["state_t"]) >= wu * _brain.commit_frac():
				w["committed"] = true
				w["lunge_dir"] = Vector3(sin(float(w["yaw"])), 0.0, cos(float(w["yaw"])))
			if float(w["state_t"]) >= wu:
				if not bool(w.get("committed", false)):
					w["lunge_dir"] = Vector3(sin(float(w["yaw"])), 0.0, cos(float(w["yaw"])))
				w["state"] = "active"
				w["state_t"] = 0.0
				w["attack_connected"] = false
				w["lunge_left"] = float(_brain.attack(id, String(w["attack_id"])).get("fixed_path_m", 0.0))
		elif state == "active":
			var a: Dictionary = _brain.attack(id, String(w["attack_id"]))
			var path := float(a.get("fixed_path_m", 0.0))
			var ldir: Vector3 = w["lunge_dir"] as Vector3
			if path > 0.0:
				# A straight, fixed 2.5 m: no homing. A sidestep after the commit point is a clean dodge.
				move_spd = path / maxf(0.05, float(w["active_sec"]))
				var step_m := minf(move_spd * dt, float(w.get("lunge_left", 0.0)))
				w["lunge_left"] = float(w.get("lunge_left", 0.0)) - step_m
				pos += ldir * step_m
				w["yaw"] = atan2(ldir.x, ldir.z)
			var bite_reach := 1.15 if path > 0.0 else 1.6
			var tp := Vector3(player_pos.x - pos.x, 0.0, player_pos.z - pos.z)
			if not bool(w["attack_connected"]) and tp.length() <= bite_reach and (tp.length() < 0.4 or ldir.dot(tp.normalized()) > 0.35):
				w["attack_connected"] = true
				if player_blocking or player_parry_window:
					event_out = try_player_block_or_parry(
						float(w["attack_damage"]),
						float(w["attack_poise"]),
						player_parry_window,
						id,
						player_pos + Vector3(0.0, 0.9, 0.0)
					)
				else:
					event_out = {
						"result": "hit",
						"attacker_id": id,
						"attacker_name": String(w["display_name"]),
						"attack_id": String(w["attack_id"]),
						"player_damage": float(w["attack_damage"]),
						"hit_pos": player_pos + Vector3(0.0, 0.85, 0.0),
					}
				enemy_attack_resolved.emit(event_out)
			if float(w["state_t"]) >= float(w["active_sec"]):
				if String(w["state"]) == "active":
					w["state"] = "recover"
					w["state_t"] = 0.0
				_wolf_tokens.swing_ended(id, sim_time)
		elif state == "recover":
			if float(w["state_t"]) >= float(w["recover_sec"]):
				_wolf_tokens.release(id, sim_time)
				w["last_attack"] = String(w["attack_id"])
				w["state"] = "circle"
				w["state_t"] = 0.0
				w["committed"] = false
				w["cooldown_t"] = 1.4 if role == "runner" else (3.2 if role == "alpha" else 2.4)
		else:
			# Circling. The alpha holds the player's front, the stalker and the runner take the flanks at 70 degrees.
			var lz: Dictionary = _brain.leash("wolf")
			var wounded := 0
			for o: Dictionary in _wolves:
				if not bool(o["alive"]) or float(o["hp"]) < float(o["max_hp"]) * float(pk.get("break_off_hp_frac", 0.4)):
					wounded += 1
			if _flat_dist(player_pos, _wolf_home) > float(lz.get("leash_target_from_home_m", 35.0)) \
					or wounded >= int(pk.get("break_off_wounded_count", 2)):
				_wolf_pack_break_off()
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
					and (_wolf_tokens.swinging.is_empty() and (String(w.get("darting", "")) != "" or _wolf_darter() == ""))
				if my_turn:
					w["darting"] = "1"
					var want := "nip" if (role == "stalker" and dist <= 1.9) else "lunge"
					if dist > lunge_from and want == "lunge":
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
			pos = _brain_separate(w, pos, _wolves)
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

	pos.y = _ground_y(pos.x, pos.z, pos.y)
	w["pos"] = pos
	w["gait_phase"] = fmod(float(w["gait_phase"]) + dt * (2.2 + move_spd * 2.4), TAU * 16.0)
	var wn: Node3D = w.get("node", null) as Node3D
	if wn != null and is_instance_valid(wn):
		var bob := 0.06 * absf(sin(float(w["gait_phase"]))) if (move_spd > 0.3 and crouch == 0.0) else 0.0
		wn.position = pos + Vector3(0.0, crouch + bob, 0.0)
		wn.rotation = Vector3(pitch, float(w["yaw"]), 0.0)
	return event_out


## The id of the wolf already running in for its lunge ("" when the ring is whole).
func _wolf_darter() -> String:
	for o: Dictionary in _wolves:
		if bool(o["alive"]) and String(o.get("darting", "")) != "" and String(o["state"]) == "circle":
			return String(o["id"])
	return ""


func _wolf_pack_break_off() -> void:
	for o: Dictionary in _wolves:
		if not bool(o["alive"]):
			continue
		_wolf_tokens.release(String(o["id"]), sim_time)
		o["aggro"] = false
		if String(o["state"]) != "staggered":
			o["state"] = "return"
			o["state_t"] = 0.0
		o["committed"] = false
		o["darting"] = ""


## The old hard-coded fighter (kept behind `legacy_brains` until the AI gates pass).
func _tick_humanoid_fighter_legacy(
	f: Dictionary,
	dt: float,
	player_pos: Vector3,
	player_blocking: bool,
	player_parry_window: bool
) -> Dictionary:
	var pos: Vector3 = f["pos"] as Vector3
	var dist := _flat_dist(pos, player_pos)
	var state := String(f["state"])
	var kind := String(f["kind"])
	var event_out: Dictionary = {}

	# Auto-aggro hostile bandits within 22 m
	if kind == "bandit" and not bool(f["aggro"]) and dist <= BANDIT_AGGRO_RADIUS_M:
		f["aggro"] = true
		_alert_bandit_camp()

	var engaged := (kind == "duelist" and bool(f["spar_active"])) or (kind == "bandit" and bool(f["aggro"]))
	var move_speed_actual := 0.0
	f["cooldown_t"] = maxf(0.0, float(f["cooldown_t"]) - dt)
	f["state_t"] = float(f["state_t"]) + dt

	if state == "staggered":
		f["stagger_t"] = maxf(0.0, float(f["stagger_t"]) - dt)
		f["blocking"] = false
		if float(f["stagger_t"]) <= 0.0:
			f["state"] = "chase" if engaged else "idle"
			f["state_t"] = 0.0
	elif state == "yielded":
		f["blocking"] = false
		if float(f["state_t"]) >= 3.5:
			f["state"] = "idle"
			f["state_t"] = 0.0
	elif engaged:
		var to_p := Vector3(player_pos.x - pos.x, 0.0, player_pos.z - pos.z)
		var yaw_to_p := atan2(to_p.x, to_p.z) if to_p.length_squared() > 1e-5 else float(f["yaw"])
		f["yaw"] = _lerp_angle_step(float(f["yaw"]), yaw_to_p, 8.0 * dt)

		var is_ranged := bool(f.get("ranged", false))
		var reach := float(f["reach_m"])

		if state == "windup":
			f["blocking"] = false
			if float(f["state_t"]) >= float(f["windup_sec"]):
				f["state"] = "active"
				f["state_t"] = 0.0
				f["attack_connected"] = false
				if is_ranged:
					_fire_marksman_arrow(f, player_pos)
					f["attack_connected"] = true
				elif f.get("trail") is WeaponTrailVfx:
					(f["trail"] as WeaponTrailVfx).begin_swing()
		elif state == "active":
			if not bool(f["attack_connected"]) and not is_ranged and dist <= reach + 0.45:
				f["attack_connected"] = true
				if player_blocking or player_parry_window:
					event_out = try_player_block_or_parry(
						float(f["attack_damage"]),
						float(f["attack_poise"]),
						player_parry_window,
						String(f["id"]),
						player_pos + Vector3(0.0, 1.25, 0.0)
					)
				else:
					event_out = {
						"result": "hit",
						"attacker_id": String(f["id"]),
						"attacker_name": String(f["display_name"]),
						"player_damage": float(f["attack_damage"]),
						"hit_pos": player_pos + Vector3(0.0, 1.15, 0.0),
					}
				enemy_attack_resolved.emit(event_out)
			if float(f["state_t"]) >= float(f["active_sec"]):
				if String(f["state"]) == "active":
					f["state"] = "recover"
					f["state_t"] = 0.0
				if f.get("trail") is WeaponTrailVfx:
					(f["trail"] as WeaponTrailVfx).end_swing()
		elif state == "recover":
			if float(f["state_t"]) >= float(f["recover_sec"]):
				f["state"] = "chase"
				f["state_t"] = 0.0
				f["cooldown_t"] = 0.65 if kind == "duelist" else 0.85
		else:
			# Chase, flank, block, or initiate telegraphed attack
			if is_ranged:
				if dist < 9.5 and to_p.length_squared() > 1e-4:
					var back := -to_p.normalized()
					pos += back * float(f["move_speed"]) * 0.72 * dt
					move_speed_actual = float(f["move_speed"]) * 0.72
				elif dist > 20.0 and to_p.length_squared() > 1e-4:
					var fwd := to_p.normalized()
					pos += fwd * float(f["move_speed"]) * 0.85 * dt
					move_speed_actual = float(f["move_speed"]) * 0.85
				if dist <= reach and float(f["cooldown_t"]) <= 0.0:
					f["state"] = "windup"
					f["state_t"] = 0.0
			else:
				var desired := reach * 0.82
				if dist > desired and to_p.length_squared() > 1e-4:
					var fwd := to_p.normalized()
					pos += fwd * float(f["move_speed"]) * dt
					move_speed_actual = float(f["move_speed"])
				elif not String(f["shield_kind"]).is_empty() and float(f["cooldown_t"]) > 0.25:
					f["blocking"] = true
				if dist <= reach and float(f["cooldown_t"]) <= 0.0:
					f["blocking"] = false
					f["state"] = "windup"
					f["state_t"] = 0.0
	else:
		# Unengaged patrol for bandits or calm ready posture for Ser Aldric
		f["blocking"] = false
		var ppts: Array = f["patrol_points"] as Array
		if kind == "bandit" and ppts.size() >= 2:
			var pidx := int(f["patrol_idx"]) % ppts.size()
			var tgt_p: Vector3 = ppts[pidx] as Vector3
			var to_wp := Vector3(tgt_p.x - pos.x, 0.0, tgt_p.z - pos.z)
			if to_wp.length() < 0.85:
				f["patrol_idx"] = (pidx + 1) % ppts.size()
			else:
				var d_wp := to_wp.normalized()
				pos += d_wp * (float(f["move_speed"]) * 0.52) * dt
				f["yaw"] = _lerp_angle_step(float(f["yaw"]), atan2(d_wp.x, d_wp.z), 5.5 * dt)
				move_speed_actual = float(f["move_speed"]) * 0.52
		elif kind == "duelist":
			var to_p := Vector3(player_pos.x - pos.x, 0.0, player_pos.z - pos.z)
			if to_p.length() <= 10.0 and to_p.length() > 0.1:
				f["yaw"] = _lerp_angle_step(float(f["yaw"]), atan2(to_p.x, to_p.z), 4.0 * dt)

	pos.y = _ground_y(pos.x, pos.z, pos.y)
	f["pos"] = pos
	var n3: Node3D = f.get("node", null) as Node3D
	if n3 != null and is_instance_valid(n3):
		n3.position = pos
		n3.rotation.y = float(f["yaw"])

	_animate_humanoid_fighter(f, dt, move_speed_actual)
	return event_out


func _animate_humanoid_fighter(f: Dictionary, dt: float, move_spd: float) -> void:
	var rig: Node3D = f.get("rig", null) as Node3D
	var anim: RigAnimator = f.get("anim", null) as RigAnimator
	if rig == null or anim == null or not is_instance_valid(rig):
		return
	anim.speed = move_spd
	anim.on_floor = true
	anim.shield_raised = bool(f.get("blocking", false))
	var st := String(f["state"])
	var st_t := float(f["state_t"])
	var aid := String(f.get("attack_id", ""))
	var ranged_now := bool(f.get("ranged", false)) and aid != "kick"
	if bool(f.get("ranged", false)):
		var draw_w := clampf(st_t / maxf(0.1, float(f["windup_sec"])), 0.0, 1.0) if (st == "windup" and ranged_now) else 0.0
		anim.bow_draw_weight = draw_w
		var wnode: Node3D = f.get("weapon_node", null) as Node3D
		if wnode != null and wnode.has_method(&"set_draw_amount"):
			wnode.call(&"set_draw_amount", draw_w)

	var pose := anim.evaluate(dt)
	var D := PI / 180.0
	# Readable telegraphs: the pose is half way up by 0.2 s (ease-out), then holds until the blow (spec 5.3). Each
	# attack has its own silhouette so the player can tell which one is coming.
	if st == "windup" and not ranged_now:
		var windup := maxf(0.1, float(f["windup_sec"]))
		var u0 := clampf(st_t / windup, 0.0, 1.0)
		var k := u0 * u0 * (3.0 - 2.0 * u0) if (legacy_brains or _brain == null) else _brain.pose_weight(st_t, windup)
		match aid:
			"sweep":
				# Axe drawn far back to the right, body coiled: a wide flat cut is coming.
				pose[&"upper_arm_r"] = Vector3(-70.0 * k, -75.0 * k, -40.0 * k) * D
				pose[&"lower_arm_r"] = Vector3(-30.0 * k, 0.0, 0.0) * D
				pose[&"torso"] = Vector3(6.0 * k, -42.0 * k, 0.0) * D
			"buckler_bash":
				# Shield arm cocked back at the shoulder, body turned behind it.
				pose[&"upper_arm_l"] = Vector3(-50.0 * k, 40.0 * k, 30.0 * k) * D
				pose[&"lower_arm_l"] = Vector3(-95.0 * k, 0.0, 0.0) * D
				pose[&"torso"] = Vector3(-6.0 * k, 28.0 * k, 0.0) * D
			"kick":
				pose[&"upper_leg_r"] = Vector3(-70.0 * k, 0.0, 0.0) * D
				pose[&"lower_leg_r"] = Vector3(95.0 * k, 0.0, 0.0) * D
				pose[&"torso"] = Vector3(-12.0 * k, 0.0, 0.0) * D
			"combo_second":
				# The backhand: sword across the body to the left shoulder.
				pose[&"upper_arm_r"] = Vector3(-95.0 * k, 55.0 * k, 0.0) * D
				pose[&"lower_arm_r"] = Vector3(-80.0 * k, 0.0, 0.0) * D
				pose[&"torso"] = Vector3(0.0, 30.0 * k, 0.0) * D
			"overhead_chop":
				# Both hands high over the head, back arched.
				pose[&"upper_arm_r"] = Vector3(-165.0 * k, 0.0, -8.0 * k) * D
				pose[&"lower_arm_r"] = Vector3(-35.0 * k, 0.0, 0.0) * D
				pose[&"upper_arm_l"] = Vector3(-150.0 * k, 0.0, 12.0 * k) * D
				pose[&"lower_arm_l"] = Vector3(-50.0 * k, 0.0, 0.0) * D
				pose[&"torso"] = Vector3(-16.0 * k, 0.0, 0.0) * D
				pose[&"head"] = Vector3(-8.0 * k, 0.0, 0.0) * D
			_:
				pose[&"upper_arm_r"] = Vector3(-135.0 * k, -22.0 * k, -18.0 * k) * D
				pose[&"lower_arm_r"] = Vector3(-42.0 * k, 0.0, 0.0) * D
				pose[&"torso"] = Vector3(-10.0 * k, -20.0 * k, 0.0) * D
	elif st == "active" and not ranged_now:
		var u := clampf(st_t / maxf(0.05, float(f["active_sec"])), 0.0, 1.0)
		match aid:
			"sweep":
				pose[&"upper_arm_r"] = Vector3(-70.0, lerpf(-75.0, 70.0, u), lerpf(-40.0, 0.0, u)) * D
				pose[&"lower_arm_r"] = Vector3(-14.0, 0.0, 0.0) * D
				pose[&"torso"] = Vector3(8.0, lerpf(-42.0, 40.0, u), 0.0) * D
			"buckler_bash":
				pose[&"upper_arm_l"] = Vector3(lerpf(-50.0, -85.0, u), lerpf(40.0, -10.0, u), 0.0) * D
				pose[&"lower_arm_l"] = Vector3(lerpf(-95.0, -20.0, u), 0.0, 0.0) * D
				pose[&"torso"] = Vector3(10.0 * u, lerpf(28.0, -18.0, u), 0.0) * D
			"kick":
				pose[&"upper_leg_r"] = Vector3(lerpf(-70.0, -88.0, u), 0.0, 0.0) * D
				pose[&"lower_leg_r"] = Vector3(lerpf(95.0, 6.0, u), 0.0, 0.0) * D
				pose[&"torso"] = Vector3(-16.0, 0.0, 0.0) * D
			"combo_second":
				pose[&"upper_arm_r"] = Vector3(lerpf(-95.0, -60.0, u), lerpf(55.0, -50.0, u), 0.0) * D
				pose[&"lower_arm_r"] = Vector3(lerpf(-80.0, -12.0, u), 0.0, 0.0) * D
				pose[&"torso"] = Vector3(8.0 * u, lerpf(30.0, -28.0, u), 0.0) * D
			"overhead_chop":
				pose[&"upper_arm_r"] = Vector3(lerpf(-165.0, -30.0, u), 0.0, 0.0) * D
				pose[&"lower_arm_r"] = Vector3(-14.0, 0.0, 0.0) * D
				pose[&"upper_arm_l"] = Vector3(lerpf(-150.0, -34.0, u), 0.0, 8.0) * D
				pose[&"lower_arm_l"] = Vector3(-30.0, 0.0, 0.0) * D
				pose[&"torso"] = Vector3(lerpf(-16.0, 32.0, u), 0.0, 0.0) * D
			_:
				pose[&"upper_arm_r"] = Vector3(lerpf(-135.0, 35.0, u), lerpf(-22.0, 34.0, u), 0.0) * D
				pose[&"lower_arm_r"] = Vector3(-18.0, 0.0, 0.0) * D
				pose[&"torso"] = Vector3(14.0 * u, lerpf(-20.0, 26.0, u), 0.0) * D
	elif st == "alert":
		# Weapon levelled at the intruder, head up: seen, not yet attacking.
		var k2 := clampf(st_t / 0.25, 0.0, 1.0)
		pose[&"upper_arm_r"] = Vector3(-78.0 * k2, -10.0 * k2, 0.0) * D
		pose[&"lower_arm_r"] = Vector3(-12.0 * k2, 0.0, 0.0) * D
		pose[&"head"] = Vector3(-10.0 * k2, 0.0, 0.0) * D
		pose[&"torso"] = Vector3(-4.0 * k2, 0.0, 0.0) * D
	elif st == "flee":
		pose[&"torso"] = Vector3(18.0, 0.0, 0.0) * D
		pose[&"head"] = Vector3(8.0, 0.0, 0.0) * D
	elif st == "staggered":
		pose[&"torso"] = Vector3(deg_to_rad(-22.0), deg_to_rad(14.0), deg_to_rad(10.0))
		pose[&"head"] = Vector3(deg_to_rad(-16.0), 0.0, 0.0)
		pose[&"upper_arm_r"] = Vector3(deg_to_rad(-15.0), 0.0, deg_to_rad(-45.0))
		pose[&"upper_arm_l"] = Vector3(deg_to_rad(-10.0), 0.0, deg_to_rad(42.0))
	elif st == "yielded":
		pose[&"torso"] = Vector3(deg_to_rad(24.0), 0.0, 0.0)
		pose[&"head"] = Vector3(deg_to_rad(18.0), 0.0, 0.0)
	rig.call(&"set_pose", pose)

	var trail: WeaponTrailVfx = f.get("trail", null) as WeaponTrailVfx
	if trail != null and is_instance_valid(trail):
		trail.step_trail(dt)


## The arrow node of an enemy-arrow record, or null when it is gone. An arrow frees itself when
## its lodge lifetime ends, so the record can outlive the node: the Variant has to be checked with
## is_instance_valid BEFORE any cast ("Trying to cast a freed object" otherwise, every tick).
func _live_arrow(rec: Dictionary) -> RangedArrowProjectile:
	var node_v: Variant = rec.get("node", null)
	if typeof(node_v) != TYPE_OBJECT or not is_instance_valid(node_v):
		return null
	if not (node_v is RangedArrowProjectile) or (node_v as Node).is_queued_for_deletion():
		return null
	return node_v as RangedArrowProjectile


func _fire_marksman_arrow(f: Dictionary, player_pos: Vector3) -> void:
	if _projectiles_root == null or not is_instance_valid(_projectiles_root):
		return
	var origin: Vector3 = (f["pos"] as Vector3) + Vector3(0.0, 1.38, 0.0)
	var target_p := player_pos + Vector3(0.0, 1.12, 0.0)
	var delta := target_p - origin
	var horiz := Vector2(delta.x, delta.z).length()
	var speed := 34.0
	var flight_t := clampf(horiz / speed, 0.05, 2.0)
	var aim_vel := Vector3(
		delta.x / flight_t,
		(delta.y + 0.5 * RangedArrowProjectile.GRAVITY * flight_t * flight_t) / flight_t,
		delta.z / flight_t
	)
	var proj := RangedArrowProjectile.create_launched(
		origin + aim_vel.normalized() * 0.45,
		aim_vel,
		"arrow",
		"steel",
		float(f.get("attack_damage", 16.0)),
		0.15,
		9000 + _fighters.find(f)
	)
	var col: StaticBody3D = f.get("collider", null) as StaticBody3D
	if col != null and is_instance_valid(col):
		proj.exclude_rids.append(col.get_rid())
	_projectiles_root.add_child(proj)
	_enemy_arrows.append({"node": proj, "attacker_id": String(f["id"])})
	while _enemy_arrows.size() > MAX_ACTIVE_ENEMY_ARROWS:
		var old: Dictionary = _enemy_arrows.pop_front() as Dictionary
		var op := _live_arrow(old)
		if op != null:
			if op.get_parent() != null:
				op.get_parent().remove_child(op)
			op.free()


## The old homing wolf (kept behind `legacy_brains` until the AI gates pass).
func _tick_wolf_legacy(
	w: Dictionary,
	dt: float,
	player_pos: Vector3,
	player_blocking: bool,
	player_parry_window: bool
) -> Dictionary:
	var pos: Vector3 = w["pos"] as Vector3
	var dist := _flat_dist(pos, player_pos)
	var event_out: Dictionary = {}

	if not bool(w["aggro"]) and dist <= WOLF_AGGRO_RADIUS_M:
		w["aggro"] = true
		_alert_wolf_pack()

	w["cooldown_t"] = maxf(0.0, float(w["cooldown_t"]) - dt)
	w["state_t"] = float(w["state_t"]) + dt
	var state := String(w["state"])
	var move_spd := 0.0

	if state == "staggered":
		w["stagger_t"] = maxf(0.0, float(w["stagger_t"]) - dt)
		if float(w["stagger_t"]) <= 0.0:
			w["state"] = "chase" if bool(w["aggro"]) else "patrol"
			w["state_t"] = 0.0
	elif bool(w["aggro"]):
		var to_p := Vector3(player_pos.x - pos.x, 0.0, player_pos.z - pos.z)
		var dir_p := to_p.normalized() if to_p.length_squared() > 1e-5 else Vector3.FORWARD
		w["yaw"] = _lerp_angle_step(float(w["yaw"]), atan2(dir_p.x, dir_p.z), 9.0 * dt)

		if state == "windup":
			if float(w["state_t"]) >= float(w["windup_sec"]):
				w["state"] = "active"
				w["state_t"] = 0.0
				w["attack_connected"] = false
		elif state == "active":
			pos += dir_p * (float(w["move_speed"]) * 1.45) * dt
			move_spd = float(w["move_speed"]) * 1.45
			if not bool(w["attack_connected"]) and _flat_dist(pos, player_pos) <= float(w["reach_m"]):
				w["attack_connected"] = true
				if player_blocking or player_parry_window:
					event_out = try_player_block_or_parry(
						float(w["attack_damage"]),
						float(w["attack_poise"]),
						player_parry_window,
						String(w["id"]),
						player_pos + Vector3(0.0, 0.9, 0.0)
					)
				else:
					event_out = {
						"result": "hit",
						"attacker_id": String(w["id"]),
						"attacker_name": String(w["display_name"]),
						"player_damage": float(w["attack_damage"]),
						"hit_pos": player_pos + Vector3(0.0, 0.85, 0.0),
					}
				enemy_attack_resolved.emit(event_out)
			if float(w["state_t"]) >= float(w["active_sec"]):
				if String(w["state"]) == "active":
					w["state"] = "recover"
					w["state_t"] = 0.0
		elif state == "recover":
			if float(w["state_t"]) >= float(w["recover_sec"]):
				w["state"] = "chase"
				w["state_t"] = 0.0
				w["cooldown_t"] = 1.05
		else:
			# Circle & close in for a telegraphed lunge
			var tangent := Vector3(-dir_p.z, 0.0, dir_p.x) * float(w["strafe_sign"])
			if dist > 4.2:
				pos += (dir_p * 0.85 + tangent * 0.25).normalized() * float(w["move_speed"]) * dt
				move_spd = float(w["move_speed"])
			elif float(w["cooldown_t"]) <= 0.0 and dist <= 4.5:
				w["state"] = "windup"
				w["state_t"] = 0.0
			else:
				pos += tangent * (float(w["move_speed"]) * 0.65) * dt
				move_spd = float(w["move_speed"]) * 0.65
	else:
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

	pos.y = _ground_y(pos.x, pos.z, pos.y)
	w["pos"] = pos
	w["gait_phase"] = fmod(float(w["gait_phase"]) + dt * (2.2 + move_spd * 2.4), TAU * 16.0)
	var wn: Node3D = w.get("node", null) as Node3D
	if wn != null and is_instance_valid(wn):
		var crouch_y := -0.09 if String(w["state"]) == "windup" else (0.06 * absf(sin(float(w["gait_phase"]))) if move_spd > 0.3 else 0.0)
		wn.position = pos + Vector3(0.0, crouch_y, 0.0)
		wn.rotation = Vector3(-0.18 if String(w["state"]) == "windup" else 0.0, float(w["yaw"]), 0.0)
	return event_out


func _tick_stag(s: Dictionary, dt: float, player_pos: Vector3, player_sprinting: bool) -> void:
	var pos: Vector3 = s["pos"] as Vector3
	var dist := _flat_dist(pos, player_pos)
	var flee_thresh := STAG_SPRINT_FLEE_RADIUS_M if player_sprinting else STAG_WALK_FLEE_RADIUS_M
	if not legacy_brains:
		# Flee radius by the player's gait (data/ai/wildlife.json red_deer: sneak 6, walk 11, run 14, sprint 22 m).
		var gait := player_gait if player_gait != "" else "walk"
		if player_sprinting:
			gait = "sprint"
		flee_thresh = float(_stag_flee_m.get(gait, _stag_flee_m.get("run", 14.0)))

	if dist <= flee_thresh:
		var away := Vector3(pos.x - player_pos.x, 0.0, pos.z - player_pos.z)
		if away.length_squared() < 1e-4:
			away = Vector3.RIGHT
		s["fleeing"] = true
		s["flee_timer"] = 6.5
		s["flee_dir"] = away.normalized()
		s["state"] = "fleeing"

	var move_spd := 0.0
	if bool(s["fleeing"]):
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
		s["graze_phase"] = fmod(float(s["graze_phase"]) + dt * 0.85, TAU * 16.0)
		s["state"] = "grazing"

	pos.y = _ground_y(pos.x, pos.z, pos.y)
	s["pos"] = pos
	s["gait_phase"] = fmod(float(s["gait_phase"]) + dt * (1.2 + move_spd * 2.1), TAU * 16.0)
	var sn: Node3D = s.get("node", null) as Node3D
	if sn != null and is_instance_valid(sn):
		var bound_y := absf(sin(float(s["gait_phase"]))) * 0.16 if move_spd > 0.5 else 0.0
		sn.position = pos + Vector3(0.0, bound_y, 0.0)
		sn.rotation = Vector3(sin(float(s["gait_phase"])) * 0.09 if move_spd > 0.5 else 0.0, float(s["yaw"]), 0.0)


func _sync_wildlife_multimeshes() -> void:
	var hidden_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)

	if _wolf_bodies_mmi != null and _wolf_bodies_mmi.multimesh != null:
		var wb_mm := _wolf_bodies_mmi.multimesh
		for wi in _wolves.size():
			var w: Dictionary = _wolves[wi]
			if not bool(w["alive"]):
				wb_mm.set_instance_transform(wi, hidden_xf)
				continue
			var wn: Node3D = w.get("node", null) as Node3D
			var w_pos: Vector3 = wn.position if (wn != null and is_instance_valid(wn)) else (w["pos"] as Vector3)
			var w_rot: Vector3 = wn.rotation if (wn != null and is_instance_valid(wn)) else Vector3(0.0, float(w["yaw"]), 0.0)
			wb_mm.set_instance_transform(wi, Transform3D(Basis.from_euler(w_rot), w_pos))

	if _wolf_legs_mmi != null and _wolf_legs_mmi.multimesh != null:
		var mm := _wolf_legs_mmi.multimesh
		var leg_offsets: Array[Vector3] = [
			Vector3(-0.15, 0.44, 0.34),
			Vector3(0.15, 0.44, 0.34),
			Vector3(-0.16, 0.44, -0.34),
			Vector3(0.16, 0.44, -0.34),
		]
		for wi in _wolves.size():
			var w: Dictionary = _wolves[wi]
			var alive := bool(w["alive"])
			var pos: Vector3 = w["pos"] as Vector3
			var bas := Basis(Vector3.UP, float(w["yaw"]))
			var gp := float(w["gait_phase"])
			for li in 4:
				var idx := wi * 4 + li
				if not alive:
					mm.set_instance_transform(idx, hidden_xf)
					continue
				var swing := sin(gp + (0.0 if (li == 0 or li == 3) else PI)) * 0.48
				var l_bas := bas * Basis(Vector3.RIGHT, swing)
				mm.set_instance_transform(idx, Transform3D(l_bas, pos + bas * leg_offsets[li]))

	if _wolf_tails_mmi != null and _wolf_tails_mmi.multimesh != null:
		var tmm := _wolf_tails_mmi.multimesh
		for wi in _wolves.size():
			var w: Dictionary = _wolves[wi]
			if not bool(w["alive"]):
				tmm.set_instance_transform(wi, hidden_xf)
				continue
			var pos: Vector3 = w["pos"] as Vector3
			var bas := Basis(Vector3.UP, float(w["yaw"]))
			var wag := sin(float(w["gait_phase"]) * 1.3 + float(wi)) * 0.25
			var t_bas := bas * Basis.from_euler(Vector3(0.28, wag, 0.0))
			tmm.set_instance_transform(wi, Transform3D(t_bas, pos + bas * Vector3(0.0, 0.54, -0.48)))

	if _stag_bodies_mmi != null and _stag_bodies_mmi.multimesh != null:
		var sb_mm := _stag_bodies_mmi.multimesh
		for si in _stags.size():
			var s: Dictionary = _stags[si]
			if not bool(s["alive"]):
				sb_mm.set_instance_transform(si, hidden_xf)
				continue
			var sn: Node3D = s.get("node", null) as Node3D
			var s_pos: Vector3 = sn.position if (sn != null and is_instance_valid(sn)) else (s["pos"] as Vector3)
			var s_rot: Vector3 = sn.rotation if (sn != null and is_instance_valid(sn)) else Vector3(0.0, float(s["yaw"]), 0.0)
			sb_mm.set_instance_transform(si, Transform3D(Basis.from_euler(s_rot), s_pos))

	if _stag_heads_mmi != null and _stag_heads_mmi.multimesh != null:
		var hmm := _stag_heads_mmi.multimesh
		for si in _stags.size():
			var s: Dictionary = _stags[si]
			if not bool(s["alive"]):
				hmm.set_instance_transform(si, hidden_xf)
				continue
			var pos: Vector3 = s["pos"] as Vector3
			var bas := Basis(Vector3.UP, float(s["yaw"]))
			var grazing := String(s["state"]) == "grazing"
			var graze_dip := (0.5 + 0.5 * sin(float(s["graze_phase"]))) * 0.68 if grazing else -0.10
			var h_bas := bas * Basis(Vector3.RIGHT, graze_dip)
			hmm.set_instance_transform(si, Transform3D(h_bas, pos + bas * Vector3(0.0, 1.02, 0.44)))

	if _stag_legs_mmi != null and _stag_legs_mmi.multimesh != null:
		var lmm := _stag_legs_mmi.multimesh
		var stag_leg_offsets: Array[Vector3] = [
			Vector3(-0.18, 0.78, 0.42),
			Vector3(0.18, 0.78, 0.42),
			Vector3(-0.19, 0.78, -0.44),
			Vector3(0.19, 0.78, -0.44),
		]
		for si in _stags.size():
			var s: Dictionary = _stags[si]
			var alive := bool(s["alive"])
			var pos: Vector3 = s["pos"] as Vector3
			var bas := Basis(Vector3.UP, float(s["yaw"]))
			var gp := float(s["gait_phase"])
			var fleeing := bool(s["fleeing"])
			for li in 4:
				var idx := si * 4 + li
				if not alive:
					lmm.set_instance_transform(idx, hidden_xf)
					continue
				var amp := 0.62 if fleeing else 0.05
				var phase_off := 0.0 if li < 2 else PI * 0.85
				var swing := sin(gp + phase_off) * amp
				var l_bas := bas * Basis(Vector3.RIGHT, swing)
				lmm.set_instance_transform(idx, Transform3D(l_bas, pos + bas * stag_leg_offsets[li]))


# ==============================================================================
# Interactables (Ser Aldric Spar, Armory Weapon Rack, Bandit Loot Drops)
# ==============================================================================

func get_nearest_interactable(player_pos: Vector3, player_fwd: Vector3, max_dist: float = 3.2) -> Dictionary:
	var best: Dictionary = {}
	var best_score := 9999.0
	var fwd := Vector3(player_fwd.x, 0.0, player_fwd.z)
	fwd = fwd.normalized() if fwd.length_squared() > 1e-6 else Vector3(0.0, 0.0, -1.0)

	# 1. Bandit Loot Drops (highest priority when standing right beside loot)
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
					"prompt": "[E] Equip %s (%s)" % [
						_pretty_name(String(d["archetype"])),
						_pretty_name(String(d["material_tier"])),
					],
					"distance_m": snappedf(dist, 0.01),
					"pos": dp,
					"archetype": String(d["archetype"]),
					"material_tier": String(d["material_tier"]),
				}

	# 2. Smithy Armory Weapon Rack
	var rack_d := _flat_dist(player_pos, _armory_rack_pos)
	if rack_d <= max_dist:
		var r_sc := rack_d - _facing_bonus(player_pos, _armory_rack_pos, fwd)
		if r_sc < best_score:
			best_score = r_sc
			var next_arch := WeaponMeshFactory.ARCHETYPES[_armory_weapon_idx % WeaponMeshFactory.ARCHETYPES.size()]
			best = {
				"id": "armory_weapon_rack",
				"kind": "armory_rack",
				"prompt": "[E] Armory Rack: Equip %s" % _pretty_name(next_arch),
				"distance_m": snappedf(rack_d, 0.01),
				"pos": _armory_rack_pos,
			}

	# 3. Live Sparring Duelist (Ser Aldric of Belorgard)
	var duelist: Dictionary = _targets_by_id.get("duelist_ser_aldric", {}) as Dictionary
	if not duelist.is_empty() and bool(duelist.get("alive", false)) and not bool(duelist.get("spar_active", false)) \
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
					"prompt": "[E] Spar with Ser Aldric of Belorgard",
					"distance_m": snappedf(dd, 0.01),
					"pos": dpos,
				}

	return best


func interact_with(interactable_id: String, loadout: WeaponLoadoutController, target_slot: int = -1) -> Dictionary:
	if interactable_id == "duelist_ser_aldric":
		return start_sparring_duel()
	if interactable_id == "armory_weapon_rack":
		return interact_armory_rack(loadout, target_slot, "weapon")
	for d: Dictionary in _loot_drops:
		if String(d["id"]) == interactable_id and not bool(d.get("picked_up", false)):
			return pickup_loot_drop(interactable_id, loadout, target_slot)
	return {"ok": false, "error": "unknown_interactable:%s" % interactable_id}


func start_sparring_duel() -> Dictionary:
	var duelist: Dictionary = _targets_by_id.get("duelist_ser_aldric", {}) as Dictionary
	if duelist.is_empty():
		return {"ok": false, "error": "duelist_missing"}
	if not bool(duelist.get("present", true)):
		return {"ok": false, "error": "duelist_away", "notice": "Ser Aldric is not in the yard at this hour."}
	duelist["hp"] = float(duelist["max_hp"])
	duelist["poise"] = float(duelist["max_poise"])
	duelist["spar_active"] = true
	duelist["state"] = "chase"
	duelist["state_t"] = 0.0
	duelist["cooldown_t"] = 0.65
	duelist["blocking"] = false
	return {
		"ok": true,
		"kind": "sparring_duelist",
		"duelist_id": "duelist_ser_aldric",
		"notice": "Ser Aldric raises his heater shield: 'Show me your guard!'",
	}


func interact_armory_rack(loadout: WeaponLoadoutController, target_slot: int = -1, cycle_mode: String = "weapon") -> Dictionary:
	if loadout == null:
		return {"ok": false, "error": "loadout_missing"}
	var slot_num := loadout.get_active_slot() if target_slot < 1 else clampi(target_slot, 1, WeaponLoadoutController.SLOT_COUNT)
	if cycle_mode == "tier":
		_armory_tier_idx = (_armory_tier_idx + 1) % ARMORY_MATERIAL_TIERS.size()
		var cur := loadout.get_slot(slot_num)
		var tier := ARMORY_MATERIAL_TIERS[_armory_tier_idx]
		var st := loadout.equip_slot(slot_num, String(cur.get("archetype", "arming_sword")), tier, String(cur.get("shield_kind", "")))
		return {"ok": true, "kind": "armory_rack", "mode": "tier", "slot": slot_num, "loadout_slot": st, "notice": "Reforged Slot %d in %s finish" % [slot_num, _pretty_name(tier)]}

	if cycle_mode == "shield":
		var sh_list: Array[String] = ["buckler", "heater_shield", "kite_shield", ""]
		_armory_shield_idx = (_armory_shield_idx + 1) % sh_list.size()
		var sh := sh_list[_armory_shield_idx]
		var ok := loadout.equip_shield(slot_num, sh)
		return {"ok": ok, "kind": "armory_rack", "mode": "shield", "slot": slot_num, "shield": sh, "notice": "Off-hand shield: %s" % (_pretty_name(sh) if not sh.is_empty() else "None")}

	var arch := WeaponMeshFactory.ARCHETYPES[_armory_weapon_idx % WeaponMeshFactory.ARCHETYPES.size()]
	var tier := ARMORY_MATERIAL_TIERS[_armory_tier_idx % ARMORY_MATERIAL_TIERS.size()]
	var hands := int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1))
	var sh_kind := WeaponMeshFactory.SHIELD_KINDS[_armory_shield_idx % WeaponMeshFactory.SHIELD_KINDS.size()] if hands == 1 else ""
	var equipped := loadout.equip_slot(slot_num, arch, tier, sh_kind)
	_armory_weapon_idx += 1
	if _armory_weapon_idx % WeaponMeshFactory.ARCHETYPES.size() == 0:
		_armory_tier_idx = (_armory_tier_idx + 1) % ARMORY_MATERIAL_TIERS.size()
		_armory_shield_idx = (_armory_shield_idx + 1) % WeaponMeshFactory.SHIELD_KINDS.size()
	return {
		"ok": true,
		"kind": "armory_rack",
		"mode": "weapon",
		"slot": slot_num,
		"archetype": arch,
		"material_tier": tier,
		"shield_kind": sh_kind,
		"loadout_slot": equipped,
		"notice": "Equipped %s (%s)%s in Slot %d" % [
			_pretty_name(arch),
			_pretty_name(tier),
			(" + " + _pretty_name(sh_kind)) if not sh_kind.is_empty() else "",
			slot_num,
		],
	}


func pickup_loot_drop(drop_id: String, loadout: WeaponLoadoutController, target_slot: int = -1) -> Dictionary:
	if loadout == null:
		return {"ok": false, "error": "loadout_missing"}
	for d: Dictionary in _loot_drops:
		if String(d["id"]) != drop_id or bool(d.get("picked_up", false)):
			continue
		d["picked_up"] = true
		var ln: Node3D = d.get("node", null) as Node3D
		if ln != null and is_instance_valid(ln):
			ln.visible = false
		var slot_num := loadout.get_active_slot() if target_slot < 1 else clampi(target_slot, 1, WeaponLoadoutController.SLOT_COUNT)
		var arch := String(d["archetype"])
		var tier := String(d["material_tier"])
		var sh := String(d.get("shield_kind", ""))
		var st := loadout.equip_slot(slot_num, arch, tier, sh)
		return {
			"ok": true,
			"kind": "loot_drop",
			"drop_id": drop_id,
			"slot": slot_num,
			"archetype": arch,
			"material_tier": tier,
			"shield_kind": sh,
			"loadout_slot": st,
			"notice": "Claimed %s (%s) into Slot %d" % [_pretty_name(arch), _pretty_name(tier), slot_num],
		}
	return {"ok": false, "error": "loot_not_found:%s" % drop_id}


func _spawn_loot_drop(bandit: Dictionary) -> Dictionary:
	_drop_seq += 1
	var entry_idx := (int(bandit.get("loot_index", 0)) + _drop_seq - 1) % BANDIT_LOOT_TABLE.size()
	var spec: Dictionary = BANDIT_LOOT_TABLE[entry_idx]
	var arch := String(spec["archetype"])
	var tier := String(spec["material_tier"])
	var sh := String(spec.get("shield", ""))
	var pos: Vector3 = bandit["pos"] as Vector3
	pos.y = _ground_y(pos.x, pos.z, pos.y)

	var drop_id := "loot_%s_%d" % [arch, _drop_seq]
	var drop_node: Node3D = null
	if visuals_built and _loot_root != null and is_instance_valid(_loot_root):
		drop_node = Node3D.new()
		drop_node.name = "Drop_" + drop_id
		drop_node.position = pos + Vector3(0.0, 0.36, 0.0)
		var w_mesh := WeaponKit.make_archetype(arch, tier)
		if w_mesh != null:
			w_mesh.rotation = Vector3(0.45, 0.0, 0.35)
			drop_node.add_child(w_mesh)
		_loot_root.add_child(drop_node)

	var rec := {
		"id": drop_id,
		"drop_id": _drop_seq,
		"source_id": String(bandit["id"]),
		"archetype": arch,
		"material_tier": tier,
		"shield_kind": sh,
		"pos": pos,
		"picked_up": false,
		"node": drop_node,
	}
	_loot_drops.append(rec)
	var emit_info := {
		"id": drop_id,
		"source_id": String(bandit["id"]),
		"archetype": arch,
		"material_tier": tier,
		"shield_kind": sh,
		"pos": pos,
	}
	loot_dropped.emit(emit_info)
	return emit_info


# ==============================================================================
# Queries, Draw-Call Audit & Deterministic SHA-256 Digest
# ==============================================================================

func is_player_in_combat() -> bool:
	for f: Dictionary in _fighters:
		if not bool(f["alive"]):
			continue
		if bool(f.get("spar_active", false)) or bool(f.get("aggro", false)):
			return true
	for w: Dictionary in _wolves:
		if bool(w["alive"]) and bool(w.get("aggro", false)):
			return true
	return false


func get_active_combat_target() -> Dictionary:
	if not _last_hit_target_id.is_empty() and _targets_by_id.has(_last_hit_target_id):
		return get_target_status(_last_hit_target_id)
	return {}


func get_target_status(target_id: String) -> Dictionary:
	if not _targets_by_id.has(target_id):
		return {}
	var t: Dictionary = _targets_by_id[target_id] as Dictionary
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
	}


func list_loot_drops() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in _loot_drops:
		out.append({
			"id": String(d["id"]),
			"archetype": String(d["archetype"]),
			"material_tier": String(d["material_tier"]),
			"shield_kind": String(d.get("shield_kind", "")),
			"pos": d["pos"] as Vector3,
			"picked_up": bool(d.get("picked_up", false)),
		})
	return out


func get_armory_rack_position() -> Vector3:
	return _armory_rack_pos


func get_encounter_summary() -> Dictionary:
	var bandit_count := 0
	var duelist_count := 0
	for f: Dictionary in _fighters:
		if String(f["kind"]) == "duelist":
			duelist_count += 1
		else:
			bandit_count += 1
	return {
		"dummies": _dummies.size(),
		"duelists": duelist_count,
		"bandits": bandit_count,
		"wolves": _wolves.size(),
		"stags": _stags.size(),
		"armory_rack_pos": _armory_rack_pos,
		"loot_drops": _loot_drops.size(),
		"draw_calls": get_draw_call_estimate(),
		"digest": get_state_digest(),
	}


func get_draw_call_estimate() -> int:
	var total := 0
	var stack: Array[Node] = [self]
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
	return total


## Deterministic SHA-256 digest capturing every encounter entity's quantized position, HP, state & loot.
func get_state_digest() -> String:
	var parts: PackedStringArray = [
		"seed=%d|hit_seq=%d|parry_seq=%d|drop_seq=%d|spar=%d|rack=%d,%d,%d" % [
			world_seed, _hit_seq, _parry_seq, _drop_seq, _spar_victories,
			_armory_weapon_idx, _armory_shield_idx, _armory_tier_idx,
		]
	]
	for t_v: Variant in _all_targets():
		var t: Dictionary = t_v as Dictionary
		var p: Vector3 = t["pos"] as Vector3
		parts.append("%s|a=%d|st=%s|hp=%.1f|ht=%d|p=%.2f,%.2f,%.2f" % [
			String(t["id"]),
			1 if bool(t["alive"]) else 0,
			String(t.get("state", "idle")),
			float(t["hp"]),
			int(t.get("hits_taken", 0)),
			p.x, p.y, p.z,
		])
	for d: Dictionary in _loot_drops:
		parts.append("loot:%s:%s:%s:%d" % [
			String(d["id"]), String(d["archetype"]), String(d["material_tier"]),
			1 if bool(d.get("picked_up", false)) else 0,
		])
	return "\n".join(parts).sha256_text()


# ==============================================================================
# Internal Helpers
# ==============================================================================

func _all_targets() -> Array:
	var out: Array = []
	for d: Dictionary in _dummies:
		out.append(d)
	for f: Dictionary in _fighters:
		out.append(f)
	for w: Dictionary in _wolves:
		out.append(w)
	for s: Dictionary in _stags:
		out.append(s)
	return out


## The camp wakes: every bandit takes an ALERT beat (0.6 to 1.2 s, turn and call out) before anyone may attack. The
## one who saw the player starts at once, the others 0.2 to 0.8 s later (spec 5.2).
func _alert_bandit_camp(spotter_id: String = "") -> void:
	var n := 0
	for f: Dictionary in _fighters:
		if String(f["kind"]) != "bandit" or not bool(f["alive"]):
			continue
		n += 1
		var was := bool(f["aggro"])
		f["aggro"] = true
		if legacy_brains or _brain == null:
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


func _alert_wolf_pack(spotter_id: String = "") -> void:
	var n := 0
	for w: Dictionary in _wolves:
		if not bool(w["alive"]):
			continue
		n += 1
		var was := bool(w["aggro"])
		w["aggro"] = true
		if legacy_brains or _brain == null:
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


func _emit_clash_sparks(world_pos: Vector3, normal: Vector3, col: Color, count: int) -> int:
	if _shared_spark_vfx == null or not is_instance_valid(_shared_spark_vfx):
		return 0
	var sm := _shared_spark_vfx.get_sparks_multimesh()
	if sm != null:
		sm.visible = true
	return _shared_spark_vfx.spawn_clash_sparks(world_pos, normal, col, count, world_seed + _hit_seq * 17 + _parry_seq * 31)


static func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _facing_bonus(from_p: Vector3, to_p: Vector3, fwd: Vector3) -> float:
	var d := Vector3(to_p.x - from_p.x, 0.0, to_p.z - from_p.z)
	if d.length_squared() < 1e-5:
		return 0.5
	return clampf(d.normalized().dot(fwd), -1.0, 1.0) * 0.45


static func _lerp_angle_step(cur: float, tgt: float, max_step: float) -> float:
	var diff := wrapf(tgt - cur, -PI, PI)
	return cur + clampf(diff, -max_step, max_step)


static func _pretty_name(tok: String) -> String:
	var words := tok.replace("_", " ").split(" ", false)
	var out: PackedStringArray = []
	for w: String in words:
		out.append(w.capitalize())
	return " ".join(out)


# ==============================================================================
# Smooth Procedural PBR Mesh Builders (Zero Boxes / Shared OrganicPropMaterials)
# ==============================================================================

static func _add_loft_rings(st: SurfaceTool, rings: Array, cap_start: bool = true, cap_end: bool = true) -> void:
	var rcount := rings.size()
	if rcount < 2:
		return
	var segs: int = (rings[0] as Array).size()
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
	var out: Array = []
	for i in segs:
		var a := (float(i) / float(segs)) * TAU
		out.append({"p": center + ax * (cos(a) * rx) + ay * (sin(a) * ry), "c": col})
	return out


static func _add_tube(st: SurfaceTool, p0: Vector3, p1: Vector3, r0: float, r1: float, segs: int, c0: Color, c1: Color) -> void:
	var d := p1 - p0
	if d.length_squared() < 1e-8:
		return
	var z_ax := d.normalized()
	var ref := Vector3.UP if absf(z_ax.y) < 0.94 else Vector3.RIGHT
	var x_ax := ref.cross(z_ax).normalized()
	var y_ax := z_ax.cross(x_ax).normalized()
	var rings := [
		_make_ring(p0, x_ax, y_ax, r0, r0, segs, c0),
		_make_ring(p1, x_ax, y_ax, r1, r1, segs, c1),
	]
	_add_loft_rings(st, rings, true, true)


static func _commit_surface(mesh: ArrayMesh, st: SurfaceTool, mat: Material, surf_name: String) -> void:
	st.generate_normals()
	st.index()
	var idx := mesh.get_surface_count()
	st.commit(mesh)
	if mesh.get_surface_count() > idx:
		mesh.surface_set_name(idx, surf_name)
		mesh.surface_set_material(idx, mat)


## Builds one of the 3 smooth-profile Armor Test Dummies (`wood` | `mail` | `plate`).
static func _build_armor_dummy_mesh(armor_type: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var st_wood := SurfaceTool.new()
	st_wood.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Turned oak central pell post + heavy base plinth + crossbeam arms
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
	_add_loft_rings(st_wood, post_rings, true, true)
	# Crossbeam arms
	_add_tube(st_wood, Vector3(-0.56, 1.24, 0.0), Vector3(0.56, 1.24, 0.0), 0.068, 0.068, 8, Color(0.88, 0.84, 0.78), Color(0.88, 0.84, 0.78))
	_commit_surface(mesh, st_wood, _PropMats.get_material("oak_timber"), "oak_timber")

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

	return mesh


## Builds the Training Yard Smithy Armory Weapon Rack (3 surfaces -> 3 draw calls!).
static func _build_armory_rack_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var st_wood := SurfaceTool.new()
	st_wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx: float in [-0.95, 0.95]:
		_add_tube(st_wood, Vector3(sx, 0.0, -0.38), Vector3(sx, 1.48, 0.0), 0.06, 0.05, 8, Color(0.72, 0.68, 0.62), Color(0.96, 0.92, 0.86))
		_add_tube(st_wood, Vector3(sx, 0.0, 0.38), Vector3(sx, 1.48, 0.0), 0.06, 0.05, 8, Color(0.72, 0.68, 0.62), Color(0.96, 0.92, 0.86))
	_add_tube(st_wood, Vector3(-1.05, 0.38, 0.0), Vector3(1.05, 0.38, 0.0), 0.06, 0.06, 8, Color(0.84, 0.80, 0.74), Color(0.84, 0.80, 0.74))
	_add_tube(st_wood, Vector3(-1.05, 1.18, 0.0), Vector3(1.05, 1.18, 0.0), 0.055, 0.055, 8, Color(0.92, 0.88, 0.82), Color(0.92, 0.88, 0.82))
	_commit_surface(mesh, st_wood, _PropMats.get_material("oak_timber"), "oak_timber")

	# Displayed gleaming swords & polearm resting cleanly on the rack
	var st_steel := SurfaceTool.new()
	st_steel.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var bx := -0.66 + float(i) * 0.44
		_add_tube(st_steel, Vector3(bx, 0.42, 0.14), Vector3(bx, 1.56, 0.02), 0.032, 0.008, 6, Color(0.92, 0.95, 1.0), Color(1.0, 1.0, 1.0))
	_commit_surface(mesh, st_steel, _PropMats.get_material("tempered_steel"), "tempered_steel")

	var st_brass := SurfaceTool.new()
	st_brass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var bx := -0.66 + float(i) * 0.44
		_add_tube(st_brass, Vector3(bx - 0.10, 0.64, 0.12), Vector3(bx + 0.10, 0.64, 0.12), 0.018, 0.018, 6, Color(1.0, 0.92, 0.68), Color(1.0, 0.92, 0.68))
	_commit_surface(mesh, st_brass, _PropMats.get_material("polished_brass"), "polished_brass")
	return mesh


## Smooth procedural sculpted Timber Wolf torso, neck, head, snout & pointed ears (1 surface!).
static func _build_wolf_body_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coat_dark := Color(0.30, 0.29, 0.28)
	var coat_mid := Color(0.42, 0.40, 0.37)
	var coat_ruff := Color(0.56, 0.53, 0.48)
	var snout_col := Color(0.24, 0.22, 0.21)

	# Continuous lofted wolf spine from rump -> lean waist -> deep chest -> ruffed neck -> skull -> tapered snout
	var body_rings := [
		_make_ring(Vector3(0.0, 0.50, -0.52), Vector3.RIGHT, Vector3.UP, 0.08, 0.08, 10, coat_dark),
		_make_ring(Vector3(0.0, 0.54, -0.34), Vector3.RIGHT, Vector3.UP, 0.19, 0.17, 10, coat_mid),
		_make_ring(Vector3(0.0, 0.51, -0.05), Vector3.RIGHT, Vector3.UP, 0.16, 0.15, 10, coat_mid),
		_make_ring(Vector3(0.0, 0.56, 0.28), Vector3.RIGHT, Vector3.UP, 0.22, 0.21, 10, coat_ruff),
		_make_ring(Vector3(0.0, 0.65, 0.48), Vector3.RIGHT, Vector3.UP, 0.16, 0.15, 10, coat_ruff),
		_make_ring(Vector3(0.0, 0.70, 0.64), Vector3.RIGHT, Vector3.UP, 0.13, 0.12, 10, coat_mid),
		_make_ring(Vector3(0.0, 0.66, 0.80), Vector3.RIGHT, Vector3.UP, 0.068, 0.062, 10, snout_col),
		_make_ring(Vector3(0.0, 0.64, 0.90), Vector3.RIGHT, Vector3.UP, 0.025, 0.022, 10, snout_col),
	]
	_add_loft_rings(st, body_rings, true, true)

	# Two pointed wolf ears
	for sx: float in [-0.085, 0.085]:
		_add_tube(st, Vector3(sx, 0.78, 0.58), Vector3(sx * 1.25, 0.93, 0.60), 0.042, 0.008, 6, coat_dark, coat_ruff)

	st.generate_normals()
	st.index()
	return st.commit()


static func _build_wolf_tail_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [
		_make_ring(Vector3(0, 0, 0.0), Vector3.RIGHT, Vector3.UP, 0.052, 0.052, 8, Color(0.36, 0.34, 0.32)),
		_make_ring(Vector3(0, -0.04, -0.22), Vector3.RIGHT, Vector3.UP, 0.075, 0.075, 8, Color(0.46, 0.43, 0.39)),
		_make_ring(Vector3(0, -0.10, -0.46), Vector3.RIGHT, Vector3.UP, 0.055, 0.055, 8, Color(0.28, 0.27, 0.26)),
		_make_ring(Vector3(0, -0.14, -0.56), Vector3.RIGHT, Vector3.UP, 0.014, 0.014, 8, Color(0.22, 0.21, 0.20)),
	]
	_add_loft_rings(st, rings, true, true)
	st.generate_normals()
	st.index()
	return st.commit()


## Smooth procedural sculpted Red Stag body (1 surface, paired with articulated antlered head + legs MultiMeshes!).
static func _build_stag_body_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var russet := Color(0.58, 0.35, 0.20)
	var russet_hi := Color(0.68, 0.43, 0.25)
	var rump_cream := Color(0.84, 0.78, 0.66)

	var rings := [
		_make_ring(Vector3(0.0, 0.92, -0.68), Vector3.RIGHT, Vector3.UP, 0.11, 0.12, 10, rump_cream),
		_make_ring(Vector3(0.0, 0.96, -0.44), Vector3.RIGHT, Vector3.UP, 0.24, 0.25, 10, russet),
		_make_ring(Vector3(0.0, 0.93, 0.0), Vector3.RIGHT, Vector3.UP, 0.22, 0.24, 10, russet_hi),
		_make_ring(Vector3(0.0, 0.99, 0.40), Vector3.RIGHT, Vector3.UP, 0.25, 0.27, 10, russet),
		_make_ring(Vector3(0.0, 1.02, 0.56), Vector3.RIGHT, Vector3.UP, 0.14, 0.16, 10, russet),
	]
	_add_loft_rings(st, rings, true, true)
	# Short cream tail tuft
	_add_tube(st, Vector3(0.0, 0.96, -0.64), Vector3(0.0, 0.84, -0.78), 0.048, 0.022, 6, rump_cream, rump_cream)
	st.generate_normals()
	st.index()
	return st.commit()


## Sculpted arched Red Stag neck, refined head, ears & branched multi-tined antlers!
static func _build_stag_neck_antlers_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var neck_col := Color(0.55, 0.34, 0.20)
	var head_col := Color(0.62, 0.39, 0.23)
	var antler_base := Color(0.76, 0.70, 0.58)
	var antler_tip := Color(0.92, 0.88, 0.78)

	# Arched neck rising cleanly from local origin -> sculpted head -> muzzle
	var neck_rings := [
		_make_ring(Vector3(0.0, 0.0, 0.0), Vector3.RIGHT, Vector3.BACK, 0.15, 0.17, 10, neck_col),
		_make_ring(Vector3(0.0, 0.28, 0.12), Vector3.RIGHT, Vector3.BACK, 0.12, 0.14, 10, neck_col),
		_make_ring(Vector3(0.0, 0.52, 0.20), Vector3.RIGHT, Vector3.BACK, 0.10, 0.11, 10, head_col),
	]
	_add_loft_rings(st, neck_rings, true, true)

	var head_rings := [
		_make_ring(Vector3(0.0, 0.54, 0.16), Vector3.RIGHT, Vector3.UP, 0.095, 0.095, 8, head_col),
		_make_ring(Vector3(0.0, 0.56, 0.30), Vector3.RIGHT, Vector3.UP, 0.075, 0.070, 8, head_col),
		_make_ring(Vector3(0.0, 0.50, 0.48), Vector3.RIGHT, Vector3.UP, 0.036, 0.036, 8, Color(0.32, 0.24, 0.18)),
	]
	_add_loft_rings(st, head_rings, true, true)

	# Alert stag ears + sweeping branched antlers (main beam + brow tine + trez tine + crown fork)
	for sx: float in [-1.0, 1.0]:
		_add_tube(st, Vector3(sx * 0.08, 0.60, 0.17), Vector3(sx * 0.19, 0.69, 0.13), 0.030, 0.008, 6, neck_col, head_col)
		var b0 := Vector3(sx * 0.06, 0.63, 0.22)
		var b1 := Vector3(sx * 0.20, 0.84, 0.16)
		var b2 := Vector3(sx * 0.34, 1.08, 0.10)
		var b3 := Vector3(sx * 0.40, 1.28, 0.16)
		_add_tube(st, b0, b1, 0.022, 0.017, 6, antler_base, antler_base)
		_add_tube(st, b1, b2, 0.017, 0.013, 6, antler_base, antler_tip)
		_add_tube(st, b2, b3, 0.013, 0.005, 6, antler_tip, antler_tip)
		# Brow tine forward
		_add_tube(st, b1, b1 + Vector3(sx * 0.04, 0.10, 0.16), 0.012, 0.004, 5, antler_base, antler_tip)
		# Upper crown tine inward/upward
		_add_tube(st, b2, b2 + Vector3(-sx * 0.05, 0.18, 0.12), 0.011, 0.004, 5, antler_tip, antler_tip)

	st.generate_normals()
	st.index()
	return st.commit()


static func _build_animal_leg_mesh(r_top: float, r_bot: float, length: float, col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hoof_col := col * 0.55
	var rings := [
		_make_ring(Vector3(0, 0.0, 0), Vector3.RIGHT, Vector3.BACK, r_top, r_top, 7, col),
		_make_ring(Vector3(0, -length * 0.52, -0.02), Vector3.RIGHT, Vector3.BACK, lerpf(r_top, r_bot, 0.55), lerpf(r_top, r_bot, 0.55), 7, col * 0.92),
		_make_ring(Vector3(0, -length * 0.90, 0.0), Vector3.RIGHT, Vector3.BACK, r_bot, r_bot, 7, hoof_col),
		_make_ring(Vector3(0, -length, 0.02), Vector3.RIGHT, Vector3.BACK, r_bot * 1.05, r_bot * 1.15, 7, hoof_col),
	]
	_add_loft_rings(st, rings, true, true)
	st.generate_normals()
	st.index()
	return st.commit()
