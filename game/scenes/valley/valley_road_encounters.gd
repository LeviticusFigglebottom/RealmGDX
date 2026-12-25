class_name ValleyRoadEncounters
extends Node3D
## Playable Living Valley Roadside 3D Encounters (Wave 8A).
##
## Mounts 3 distinct, grounded, living 3D roadside encounters along the Belorgard / Draidor
## valley roads (strictly non-overlapping with Wave 5 Waystones, Wave 7 Activity Stations,
## hamlet buildings, perimeter trees, and legacy interact anchors):
##   1. salt_caravan       -> Salt-Merchant Caravan (CaravanRouteSim + ItemLedger + RumourContractEngine)
##   2. road_patrol        -> Hearthguard Road Patrol (WildlifeEcologySim + MercenaryCompanySim,
##                            two watchmen smoothly patrolling grounded terrain via tick_encounters(dt))
##   3. wandering_minstrel -> Wandering Ballad Minstrel (FestivalTourneySim + AdaptiveMusicDirector)
##
## Strictly MULTIPLAYER_READY:
##   - All state keyed by `player_slot: int` via `register_slot(slot_id, ...)`
##   - ZERO player singletons, ZERO raw key/mouse enums, ZERO raw RNG (RealmRng only)
##   - Lossless JSON-safe `$i64` persistence via `export_state_dict() -> Dictionary` and
##     `import_state_dict(state: Dictionary) -> bool` (ZERO var_to_bytes / store_var)
##   - Clean 0-orphan teardown via `prepare_for_teardown()`.

signal encounter_opened(slot_id: int, encounter_id: String)
signal encounter_closed(slot_id: int, encounter_id: String)
signal encounter_action_executed(slot_id: int, encounter_id: String, action_id: String, receipt: Dictionary)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _SkinLib = preload("res://ui/ui_skin.gd")
const _KeyCapKit = preload("res://ui/kit/ui_keycap.gd")
const _JourneyKnobs = preload("res://core/journey_knobs.gd")

const SCHEMA_FORMAT := "realm_valley_road_encounters/1"
const SCHEMA_VERSION := 1
const INTERACT_RADIUS_M := 4.5
const MAX_SLOT_ID := 120

## Strictly positive 64-bit domain tag (> 2^53 - 1) exercising lossless $i64 JSON persistence.
const ENCOUNTER_STATE_TAG := 0x6E00000000000000

const PATROL_START_VOX := Vector3i(483, 37, 516)
const PATROL_END_VOX := Vector3i(483, 37, 604)
const PATROL_CYCLE_MS := 16000

## The salt sold here is the catalogue's own (data/crafting/ingredients.json), the one the kitchens cook with.
const SALT_GOOD := "salt"
const SALT_UNIT_KG := 1.4
const HIDE_MATERIALS: Array[String] = ["mon_fur", "mon_hide"]
## The merchant's roadside price for a common hide, before the day's haggling (the catalogue's value 1.0).
const HIDE_PRICE_CP := 10
const RUMOUR_PRICE_CP := 12
const VERSE_PRICE_CP := 15
## The watch's bounty by the head for a road fight won (WildEncounterLog.bounty_due), for at most this many heads a fight.
const BOUNTY_PER_HEAD_CP := 10
const BOUNTY_HEADS_MAX := 5

const ENCOUNTER_ORDER: Array[String] = [
	"salt_caravan",
	"road_patrol",
	"wandering_minstrel",
]

const BALLAD_SUBJECT_CYCLE: Array[String] = [
	"grand_chronicle",
	"hero",
	"war",
	"monster",
]

const ROAD_TALES: Array[Dictionary] = [
	{
		"id": "tale_redmere_salt_ford",
		"title": "valley.road_encounters.the_lantern_at_redmere_salt",
		"note": "valley.road_encounters.old_carters_hang_amber_glass_on",
		"morale_gain": 8,
	},
	{
		"id": "tale_hearthguard_oath",
		"title": "valley.road_encounters.oath_of_the_twin_spears",
		"note": "valley.road_encounters.since_the_wolf_winter_belorgard",
		"morale_gain": 9,
	},
	{
		"id": "tale_barrow_crossroads",
		"title": "valley.road_encounters.the_milestone_echo_of",
		"note": "valley.road_encounters.wayfarers_who_rest_by_the",
		"morale_gain": 7,
	},
	{
		"id": "tale_harvest_caravan_bell",
		"title": "valley.road_encounters.silver_bells_of_the_autumn_salt",
		"note": "valley.road_encounters.when_the_salt_wagons_chime_past",
		"morale_gain": 10,
	},
]

const ENCOUNTER_SPECS: Array[Dictionary] = [
	{
		"id": "salt_caravan",
		"title": "valley.road_encounters.salt_merchant_caravan",
		"short_label": "valley.road_encounters.salt_caravan",
		"sim_label": "valley.road_encounters.salt_factors_caravan_barter",
		"voxel": Vector3i(652, 37, 354),
		"accent_hex": "#e0a13e",
		"trim_hex": "#7a2c24",
		"motto": "valley.road_encounters.salt_in_barrels_mules_in_a",
		"actions": [
			{
				"id": "buy_salt_provisions",
				"label": "valley.road_encounters.n_1_buy_a_measure_of_salt",
				"hint": "valley.road_encounters.it_keeps_meat_and_fish_through",
				"cue": "ui_coin_clink",
			},
			{
				"id": "trade_valley_pelts",
				"label": "valley.road_encounters.n_2_sell_a_hide_or_a_pelt",
				"hint": "valley.road_encounters.one_from_your_pack_at_a",
				"cue": "ui_coin_clink",
			},
			{
				"id": "purchase_trade_rumour",
				"label": "valley.road_encounters.n_3_pay_for_news",
				"hint": "valley.road_encounters.who_is_short_of_what_and_where",
				"cue": "trader_hum",
			},
			{
				"id": "inspect_caravan_manifest",
				"label": "valley.road_encounters.n_4_look_at_the_tally",
				"hint": "valley.road_encounters.what_they_carry_whose_it_is_and",
				"cue": "page_turn",
			},
		],
	},
	{
		"id": "road_patrol",
		"title": "valley.road_encounters.the_road_patrol",
		"short_label": "valley.road_encounters.hearthguard_patrol",
		"sim_label": "valley.road_encounters.hearthguard_watch_road_safety",
		"voxel": Vector3i(483, 37, 560),
		"accent_hex": "#c9534b",
		"trim_hex": "#3b475a",
		"motto": "valley.road_encounters.watchmen_with_spears_and_wet",
		"actions": [
			{
				"id": "predator_threat_report",
				"label": "valley.road_encounters.n_1_ask_about_the_wolves",
				"hint": "valley.road_encounters.how_many_and_where",
				"cue": "ui_notice_chime",
			},
			{
				"id": "claim_bounty_stipend",
				"label": "valley.road_encounters.n_2_claim_the_bounty",
				"hint": "valley.road_encounters.the_watch_pays_by_the_head_for",
				"cue": "ui_coin_clink",
			},
			{
				"id": "log_poaching_sighting",
				"label": "valley.road_encounters.n_3_report_what_you_saw",
				"hint": "valley.road_encounters.tracks_poachers_men_who_should",
				"cue": "step_stone_1",
			},
			{
				"id": "escort_rally_check",
				"label": "valley.road_encounters.n_4_put_heart_into_them",
				"hint": "valley.road_encounters.a_word_goes_a_long_way_at_the",
				"cue": "clang_metal",
			},
		],
	},
	{
		"id": "wandering_minstrel",
		"title": "valley.road_encounters.the_minstrel",
		"short_label": "valley.road_encounters.wandering_minstrel",
		"sim_label": "valley.road_encounters.travelling_harper_ballads",
		"voxel": Vector3i(266, 37, 548),
		"accent_hex": "#66b576",
		"trim_hex": "#9b6c2c",
		"motto": "valley.road_encounters.a_lute_a_milestone_to_sit_on",
		"actions": [
			{
				"id": "request_ballad",
				"label": "valley.road_encounters.n_1_ask_for_a_song",
				"hint": "valley.road_encounters.something_for_the_season",
				"cue": "cheer",
			},
			{
				"id": "commission_chronicle_verse",
				"label": "valley.road_encounters.n_2_pay_for_a_verse_of_your_own",
				"hint": "valley.road_encounters.your_deeds_improved_a_little",
				"cue": "ui_level_unlock",
			},
			{
				"id": "share_road_tale",
				"label": "valley.road_encounters.n_3_tell_a_tale",
				"hint": "valley.road_encounters.you_give_one_you_get_one",
				"cue": "page_turn",
			},
		],
	},
]

var world_seed: int = 4242
var default_slot: int = 0

## Live canonical simulators (RefCounted, zero singletons, strict per-slot isolation).
var caravan_sim: CaravanRouteSim = null
var rumour_sim: RumourContractEngine = null
var wildlife_sim: WildlifeEcologySim = null
var mercenary_sim: MercenaryCompanySim = null
var festival_sim: FestivalTourneySim = null

## Optional runtime scene bindings (cleared cleanly in prepare_for_teardown()).
var _world: ValleyWorld = null
var _session: ValleySession = null
var _item_ledger: ItemLedger = null
var _sound_bank: SoundBank = null
var _audio_bridge: WorldAudioBridge = null
var _caption_strip: CaptionStrip = null
var _orchestrator: WorldHudOrchestrator = null
var _chronicle_synced: bool = false

## Encounter placement, live patrol kinematics & 3D visual nodes.
var _encounters: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _visual_nodes: Dictionary = {} # encounter_id -> Node3D
var _patrol_root: Node3D = null
var _patrol_guards: Array[Dictionary] = [] # [{node, offset_local, left_leg, right_leg, spear_arm, lantern_arm}]
var _patrol_start_w: Vector3 = Vector3.ZERO
var _patrol_end_w: Vector3 = Vector3.ZERO
var _patrol_elapsed_ms: int = 4000 # Start at midpoint (t = 0.5)
var _patrol_heading_rad: float = 0.0
var _patrol_world_pos: Vector3 = Vector3.ZERO
var auto_tick_enabled: bool = true

## Per-slot isolated state & telemetry (slot_id: int -> Dictionary).
var _slot_states: Dictionary = {}
var _total_actions: int = 0
var _last_action_receipt: Dictionary = {}
var _last_music_transition: Dictionary = {}

## Upright UiSkin Interactive Overlay (CanvasLayer).
## This system's modal is the shared right-side interaction card (res://ui/interaction_card_presenter.gd).
var _presenter: InteractionCardPresenter = null
## The card the modal is shown on, for tools and tests that walk its text (null before the first open).
var _modal_layer: Node = null

var _active_encounter_id: String = ""
var _active_slot_id: int = 0
var _modal_open: bool = false
var _modal_skin_id: String = "hearthfolk"
var _text_scale: float = 1.0
var _vp_connected: bool = false
var _torn_down: bool = false
var _knobbed: Dictionary = {}   # instance id of a simulator that took the journey's rules (_apply_journey_knobs)


func _init(p_seed: int = 4242) -> void:
	var zzt := Time.get_ticks_usec()
	world_seed = p_seed
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _init:255")
	_ensure_simulators()


func _ready() -> void:
	var zzt := Time.get_ticks_usec()
	name = "ValleyRoadEncounters"
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ready:260")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ready:261")
	_ensure_modal_built()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ready:262")
	var vp := get_viewport()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ready:263")
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
		_vp_connected = true


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	prepare_for_teardown()


# ==============================================================================
# Lifecycle, Bindings & Zero-Orphan Teardown
# ==============================================================================

func _ensure_simulators() -> void:
	var zzt := Time.get_ticks_usec()
	if caravan_sim == null:
		caravan_sim = CaravanRouteSim.new(world_seed + 811, 1440)
		_seed_fallback_caravan_graph()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_simulators:280")
	if rumour_sim == null:
		rumour_sim = RumourContractEngine.new(world_seed + 823, 1440)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_simulators:282")
	if wildlife_sim == null:
		wildlife_sim = WildlifeEcologySim.new(world_seed + 839)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_simulators:284")
	if mercenary_sim == null:
		mercenary_sim = MercenaryCompanySim.new(world_seed + 853, 1440)
		_seed_fallback_mercenary_board()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_simulators:287")
	if festival_sim == null:
		festival_sim = FestivalTourneySim.new(world_seed + 863, 1440)


func _seed_fallback_caravan_graph() -> void:
	var zzt := Time.get_ticks_usec()
	if caravan_sim == null or caravan_sim.settlements.size() >= 2:
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _seed_fallback_caravan_graph:294")
	var s_specs := [
		{"id": 1001, "name": ScreenWords.w("valley.wilderness_sites.belorgard"), "x_m": 0, "z_m": 0, "tier": 2, "pop": 240, "owner": 1},
		{"id": 1002, "name": ScreenWords.w("valley.road_encounters.redmere_ford"), "x_m": 420, "z_m": 160, "tier": 2, "pop": 195, "owner": 1},
		{"id": 1003, "name": ScreenWords.w("valley.road_encounters.belorgard_keep"), "x_m": -380, "z_m": 210, "tier": 3, "pop": 310, "owner": 2},
	]
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _seed_fallback_caravan_graph:299")
	for sd: Dictionary in s_specs:
		var sid := int(sd["id"])
		var stock_map := {}
		var bps_map := {}
		for ci in CaravanRouteSim.COMMODITY_ORDER.size():
			var gid: String = CaravanRouteSim.COMMODITY_ORDER[ci]
			stock_map[gid] = 48 + ci * 4
			bps_map[gid] = 10000 + RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_ECO_PRICE, 50 + ci, 0, -450, 550)
		caravan_sim.settlements[sid] = {
			"id": sid,
			"name": String(sd["name"]),
			"x_m": int(sd["x_m"]),
			"z_m": int(sd["z_m"]),
			"tier": int(sd["tier"]),
			"population": int(sd["pop"]),
			"owner_faction": int(sd["owner"]),
			"merchant_wealth_cp": 2400,
			"stock": stock_map,
			"price_bps": bps_map,
			"deliveries_received": 0,
			"caravans_lost_inbound": 0,
		}
		caravan_sim.adjacency[sid] = []
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _seed_fallback_caravan_graph:322")
	caravan_sim._add_road_edge(1001, 1002, false)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _seed_fallback_caravan_graph:323")
	caravan_sim._add_road_edge(1001, 1003, false)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _seed_fallback_caravan_graph:324")
	caravan_sim._add_road_edge(1002, 1003, false)


func _seed_fallback_mercenary_board() -> void:
	var zzt := Time.get_ticks_usec()
	if mercenary_sim == null or not mercenary_sim.contracts.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _seed_fallback_mercenary_board:330")
	if mercenary_sim.realms.is_empty():
		mercenary_sim.realms[1] = {
			"id": 1,
			"name": ScreenWords.w("valley.wilderness_sites.belorgard_march"),
			"leader_name": ScreenWords.w("valley.road_encounters.warden_godwin"),
			"capital": 1001,
			"wars": 1,
			"alive": true,
			"settlement_count": 2,
			"population": 480,
			"culture_id": "hearthfolk",
		}
		mercenary_sim.realms[2] = {
			"id": 2,
			"name": ScreenWords.w("valley.road_encounters.blackfen_raiders"),
			"leader_name": ScreenWords.w("valley.road_encounters.reaver_vorn"),
			"capital": 1003,
			"wars": 1,
			"alive": true,
			"settlement_count": 1,
			"population": 210,
			"culture_id": "clanfolk",
		}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _seed_fallback_mercenary_board:353")
	if mercenary_sim.settlements.is_empty():
		mercenary_sim.settlements[1001] = {
			"id": 1001,
			"name": ScreenWords.w("valley.wilderness_sites.belorgard"),
			"owner_realm": 1,
			"tier": 2,
			"population": 240,
			"besieged": false,
			"x_vox": 0,
			"z_vox": 0,
		}
		mercenary_sim.settlements[1003] = {
			"id": 1003,
			"name": ScreenWords.w("valley.road_encounters.hollowbone_edge"),
			"owner_realm": 2,
			"tier": 1,
			"population": 140,
			"besieged": false,
			"x_vox": 6400,
			"z_vox": 2400,
		}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _seed_fallback_mercenary_board:374")
	mercenary_sim._generate_seasonal_contracts()


## Binds live LivingValley services cleanly (zero singletons; strictly slot-aware).
func bind_context(ctx: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_torn_down = false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:380")
	if ctx.has("world_seed") and int(ctx["world_seed"]) > 0:
		var new_seed := int(ctx["world_seed"])
		if new_seed != world_seed and _total_actions == 0 and _slot_states.is_empty():
			world_seed = new_seed
			caravan_sim = null
			rumour_sim = null
			wildlife_sim = null
			mercenary_sim = null
			festival_sim = null
			_chronicle_synced = false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:390")
	_ensure_simulators()

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:392")
	if ctx.has("local_slot"):
		default_slot = clampi(int(ctx["local_slot"]), 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:394")
	if ctx.get("world") is ValleyWorld:
		_world = ctx["world"] as ValleyWorld
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:396")
	if ctx.get("session") is ValleySession:
		_session = ctx["session"] as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:398")
	if ctx.get("item_ledger") is ItemLedger:
		_item_ledger = ctx["item_ledger"] as ItemLedger
	elif _session != null and _session.m9_world != null and _session.m9_world.item_ledger != null:
		_item_ledger = _session.m9_world.item_ledger
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:402")
	if ctx.get("sound_bank") is SoundBank:
		_sound_bank = ctx["sound_bank"] as SoundBank
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:404")
	if ctx.get("audio_bridge") is WorldAudioBridge:
		_audio_bridge = ctx["audio_bridge"] as WorldAudioBridge
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:406")
	if ctx.get("caption_strip") is CaptionStrip:
		_caption_strip = ctx["caption_strip"] as CaptionStrip
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:408")
	if ctx.get("hud_orchestrator") is WorldHudOrchestrator:
		_orchestrator = ctx["hud_orchestrator"] as WorldHudOrchestrator
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:410")
	if ctx.has("skin_id"):
		var sk := String(ctx["skin_id"]).strip_edges().to_lower()
		if sk != "":
			_modal_skin_id = sk

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:415")
	_apply_journey_knobs()

	# Sync simulators against live Chronicle once when first bound.
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:418")
	if not _chronicle_synced and _session != null and _session.chronicle != null:
		_sync_simulators_from_chronicle(_session.chronicle)
		_chronicle_synced = true

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd bind_context:422")
	register_slot(default_slot)


## Cloud T config: the road's own rumour, wildlife and festival simulators take the journey's rules (systems.rumor_delay,
## culture.holiday_density, culture.minor_observances, monsters.migration_rate, content.gore_decay_days...), as the
## session's own simulators do; before, these three ran on the schema defaults whatever New Journey said. Untouched
## journeys hand nothing (apply_knobs is not called), so their state is unchanged.
func _apply_journey_knobs() -> void:
	var zzt := Time.get_ticks_usec()
	var ov := _JourneyKnobs.overrides_of(_session) if _session != null else {}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_journey_knobs:431")
	if ov.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_journey_knobs:433")
	for sim: Object in [rumour_sim, wildlife_sim, festival_sim]:
		if sim != null and not _knobbed.has(sim.get_instance_id()) and sim.has_method(&"apply_knobs"):
			sim.call(&"apply_knobs", ov)
			_knobbed[sim.get_instance_id()] = true


func _sync_simulators_from_chronicle(chronicle: Object) -> void:
	var zzt := Time.get_ticks_usec()
	if chronicle == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _sync_simulators_from_chronicle:442")
	var c_res := caravan_sim.sync_from_chronicle(chronicle)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _sync_simulators_from_chronicle:443")
	if not bool(c_res.get("ok", false)) or caravan_sim.settlements.size() < 2:
		_seed_fallback_caravan_graph()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _sync_simulators_from_chronicle:445")
	rumour_sim.synthesize_from_chronicle(chronicle)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _sync_simulators_from_chronicle:446")
	var m_res := mercenary_sim.sync_from_chronicle(chronicle, DataRoot.dir())
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _sync_simulators_from_chronicle:447")
	if not bool(m_res.get("ok", false)) or mercenary_sim.contracts.is_empty():
		_seed_fallback_mercenary_board()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _sync_simulators_from_chronicle:449")
	festival_sim.ingest_chronicle_lore(chronicle)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _sync_simulators_from_chronicle:450")
	if chronicle.has_method(&"get_tick"):
		var cur_tick := maxi(1440, int(chronicle.call(&"get_tick")))
		var active_sid := _session.active_settlement_id if _session != null else 1001
		var active_name := _session.settlement_name() if _session != null else ScreenWords.w("valley.wilderness_sites.belorgard")
		festival_sim.sync_season_from_tick(cur_tick, active_sid, active_name, chronicle)


func _clear_visual_nodes() -> void:
	var zzt := Time.get_ticks_usec()
	for k: Variant in _visual_nodes.keys():
		var n: Variant = _visual_nodes[k]
		if n is Node3D and is_instance_valid(n):
			var n3 := n as Node3D
			if n3.get_parent() != null:
				n3.get_parent().remove_child(n3)
			n3.free()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _clear_visual_nodes:465")
	_visual_nodes.clear()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _clear_visual_nodes:466")
	_patrol_root = null
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _clear_visual_nodes:467")
	_patrol_guards.clear()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _clear_visual_nodes:468")
	_encounters.clear()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _clear_visual_nodes:469")
	_by_id.clear()


## Full idempotent teardown leaving 0 leaked orphan nodes and 0 dangling connections.
func prepare_for_teardown() -> void:
	var zzt := Time.get_ticks_usec()
	if _torn_down:
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:476")
	_torn_down = true
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:477")
	_modal_open = false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:478")
	_active_encounter_id = ""

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:480")
	if _vp_connected:
		var vp := get_viewport()
		if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
			vp.size_changed.disconnect(_on_viewport_resized)
		_vp_connected = false

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:486")
	_clear_visual_nodes()

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:488")
	if _presenter != null and is_instance_valid(_presenter):
		if _presenter.get_parent() != null:
			_presenter.get_parent().remove_child(_presenter)
		_presenter.free()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:492")
	_presenter = null
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:493")
	_modal_layer = null

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:495")
	for ch in get_children():
		remove_child(ch)
		ch.free()

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:499")
	_world = null
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:500")
	_session = null
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:501")
	_item_ledger = null
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:502")
	_sound_bank = null
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:503")
	_audio_bridge = null
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:504")
	_caption_strip = null
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd prepare_for_teardown:505")
	_orchestrator = null


func clear_encounters() -> void:
	var zzt := Time.get_ticks_usec()
	prepare_for_teardown()


# ==============================================================================
# Terrain Height Grounding & 3D Roadside Encounter Construction
# ==============================================================================

## Ground height at world (x, z): ValleyWorld.ground_y_at, right anywhere in the valley (ValleyGround).
static func sample_terrain_y(world: ValleyWorld, world_x: float, world_z: float) -> float:
	var zzt := Time.get_ticks_usec()
	if world == null:
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd sample_terrain_y:520")
	return ValleyGround.height_at(world, world_x, world_z)


static func _grounded_world_pos_for_voxel(world: ValleyWorld, vox: Vector3i) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyGround.grounded_voxel(world, vox)


## Grounds and mounts all 3 Belorgard Valley roadside encounters on `world`.
func build_encounters(world: ValleyWorld, build_visuals: bool = true) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	_torn_down = false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd build_encounters:530")
	_clear_visual_nodes()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd build_encounters:531")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd build_encounters:532")
	_world = world
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd build_encounters:533")
	if world == null:
		return []

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd build_encounters:536")
	var p_start_g := _grounded_world_pos_for_voxel(world, PATROL_START_VOX)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd build_encounters:537")
	var p_end_g := _grounded_world_pos_for_voxel(world, PATROL_END_VOX)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd build_encounters:538")
	_patrol_start_w = p_start_g["world_pos"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd build_encounters:539")
	_patrol_end_w = p_end_g["world_pos"] as Vector3

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd build_encounters:541")
	for spec: Dictionary in ScreenWords.said(ENCOUNTER_SPECS):
		var enc_id := String(spec["id"])
		var vox: Vector3i = spec["voxel"] as Vector3i
		var g_info := _grounded_world_pos_for_voxel(world, vox)
		var grounded_vox: Vector3i = g_info["voxel"] as Vector3i
		var wpos: Vector3 = g_info["world_pos"] as Vector3

		var rec: Dictionary = {
			"id": enc_id,
			"title": String(spec["title"]),
			"short_label": String(spec["short_label"]),
			"sim_label": String(spec["sim_label"]),
			"voxel": grounded_vox,
			"world_pos": wpos,
			"accent_hex": String(spec["accent_hex"]),
			"trim_hex": String(spec["trim_hex"]),
			"motto": String(spec["motto"]),
			"actions": (spec["actions"] as Array).duplicate(true),
			"grounded": wpos.is_finite(),
		}
		_encounters.append(rec)
		_by_id[enc_id] = rec

		if build_visuals:
			var node_root := _build_encounter_mesh(rec)
			add_child(node_root)
			_visual_nodes[enc_id] = node_root
			if enc_id == "road_patrol":
				_patrol_root = node_root

	# Apply deterministic patrol position for current _patrol_elapsed_ms immediately!
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd build_encounters:572")
	_apply_patrol_kinematics()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd build_encounters:573")
	return list_encounters()


## Deterministically sets patrol elapsed phase (ms) and re-grounds watchmen immediately.
func set_patrol_elapsed_ms(ms: int) -> void:
	var zzt := Time.get_ticks_usec()
	_patrol_elapsed_ms = posmod(ms, PATROL_CYCLE_MS)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd set_patrol_elapsed_ms:579")
	_apply_patrol_kinematics()


## Deterministically advances roadside patrol locomotion and keeps every watchman grounded on terrain.
func tick_encounters(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _torn_down or _world == null or _encounters.is_empty():
		return
	# Politely halt patrol movement while the player is speaking with the patrol watchmen.
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd tick_encounters:587")
	var patrol_conversing := is_modal_open() and _active_encounter_id == "road_patrol"
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd tick_encounters:588")
	if not patrol_conversing and is_finite(dt) and dt > 0.0:
		var step_ms := clampi(roundi(dt * 1000.0), 1, 250)
		_patrol_elapsed_ms = (_patrol_elapsed_ms + step_ms) % PATROL_CYCLE_MS
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd tick_encounters:591")
	_apply_patrol_kinematics()


func _apply_patrol_kinematics() -> void:
	var zzt := Time.get_ticks_usec()
	if _world == null or not _by_id.has("road_patrol"):
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:597")
	var half_cycle := PATROL_CYCLE_MS / 2
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:598")
	var going_forward := _patrol_elapsed_ms < half_cycle
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:599")
	var seg_ms := _patrol_elapsed_ms if going_forward else (PATROL_CYCLE_MS - _patrol_elapsed_ms)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:600")
	var t := clampf(float(seg_ms) / float(maxi(1, half_cycle)), 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:601")
	var pos_xz := _patrol_start_w.lerp(_patrol_end_w, t)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:602")
	var ground_y := sample_terrain_y(_world, pos_xz.x, pos_xz.z)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:603")
	_patrol_world_pos = Vector3(pos_xz.x, ground_y, pos_xz.z)

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:605")
	var dir_vec := (_patrol_end_w - _patrol_start_w) if going_forward else (_patrol_start_w - _patrol_end_w)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:606")
	var flat_dir := Vector2(dir_vec.x, dir_vec.z)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:607")
	if flat_dir.length() > 0.001:
		_patrol_heading_rad = atan2(flat_dir.x, flat_dir.y)

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:610")
	var rec: Dictionary = _by_id["road_patrol"] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:611")
	rec["world_pos"] = _patrol_world_pos
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:612")
	var pv := _world.vox(_patrol_world_pos)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:613")
	rec["voxel"] = Vector3i(floori(pv.x), floori(pv.y), floori(pv.z))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:614")
	rec["grounded"] = _patrol_world_pos.is_finite() and absf(_patrol_world_pos.y - ground_y) <= 0.01

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _apply_patrol_kinematics:616")
	if _patrol_root != null and is_instance_valid(_patrol_root):
		_patrol_root.position = _patrol_world_pos
		_patrol_root.rotation.y = _patrol_heading_rad

		var stride_phase := float(_patrol_elapsed_ms) * 0.0065
		for gi in _patrol_guards.size():
			var g: Dictionary = _patrol_guards[gi] as Dictionary
			var gnode: Node3D = g.get("node") as Node3D
			if gnode == null or not is_instance_valid(gnode):
				continue
			var off_l: Vector3 = g["offset_local"] as Vector3
			# Ground each watchman individually on live terrain height relative to patrol root.
			var world_off := off_l.rotated(Vector3.UP, _patrol_heading_rad)
			var gx := _patrol_world_pos.x + world_off.x
			var gz := _patrol_world_pos.z + world_off.z
			var gy_local := sample_terrain_y(_world, gx, gz) - _patrol_world_pos.y
			gnode.position = Vector3(off_l.x, gy_local, off_l.z)

			var swing := sin(stride_phase + float(gi) * 1.45) * 12.0
			var l_leg: Node3D = g.get("left_leg") as Node3D
			var r_leg: Node3D = g.get("right_leg") as Node3D
			var s_arm: Node3D = g.get("spear_arm") as Node3D
			if l_leg != null and is_instance_valid(l_leg):
				l_leg.rotation_degrees.x = swing
			if r_leg != null and is_instance_valid(r_leg):
				r_leg.rotation_degrees.x = -swing
			if s_arm != null and is_instance_valid(s_arm):
				s_arm.rotation_degrees.x = -swing * 0.35


static func _make_mat(col: Color, rough: float = 0.88, metal: float = 0.0, emit_energy: float = 0.0) -> StandardMaterial3D:
	var zzt := Time.get_ticks_usec()
	var m := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _make_mat:648")
	m.albedo_color = col
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _make_mat:649")
	m.roughness = rough
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _make_mat:650")
	m.metallic = metal
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _make_mat:651")
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_energy
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _make_mat:655")
	return m


static func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var zzt := Time.get_ticks_usec()
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_box:660")
	var bx := BoxMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_box:661")
	bx.size = sz
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_box:662")
	mi.mesh = bx
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_box:663")
	mi.material_override = mat
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_box:664")
	mi.position = pos
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_box:665")
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_box:667")
	parent.add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_box:668")
	return mi


static func _add_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, radial_segs: int = 12) -> MeshInstance3D:
	var zzt := Time.get_ticks_usec()
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_cyl:673")
	var cm := CylinderMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_cyl:674")
	cm.top_radius = radius
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_cyl:675")
	cm.bottom_radius = radius
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_cyl:676")
	cm.height = height
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_cyl:677")
	cm.radial_segments = radial_segs
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_cyl:678")
	mi.mesh = cm
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_cyl:679")
	mi.material_override = mat
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_cyl:680")
	mi.position = pos
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_cyl:681")
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_cyl:683")
	parent.add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _add_cyl:684")
	return mi


func _build_encounter_mesh(rec: Dictionary) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var enc_id := String(rec["id"])
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:689")
	var root_n := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:690")
	root_n.name = "RoadEncounter_%s" % enc_id
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:691")
	root_n.position = rec["world_pos"] as Vector3

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:693")
	var accent := Color.html(String(rec["accent_hex"]))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:694")
	var trim_c := Color.html(String(rec["trim_hex"]))

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:696")
	var mat_oak := _make_mat(Color(0.42, 0.28, 0.16), 0.88)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:697")
	var mat_dark_oak := _make_mat(Color(0.25, 0.16, 0.09), 0.90)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:698")
	var mat_canvas := _make_mat(Color(0.91, 0.86, 0.74), 0.92)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:699")
	var mat_salt := _make_mat(Color(0.93, 0.92, 0.88), 0.95)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:700")
	var mat_iron := _make_mat(Color(0.24, 0.25, 0.29), 0.44, 0.70)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:701")
	var mat_steel := _make_mat(Color(0.74, 0.77, 0.82), 0.28, 0.84)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:702")
	var mat_brass := _make_mat(Color(0.84, 0.65, 0.25), 0.30, 0.76)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:703")
	var mat_stone := _make_mat(Color(0.56, 0.54, 0.49), 0.93)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:704")
	var mat_dark_stone := _make_mat(Color(0.38, 0.36, 0.33), 0.94)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:705")
	var mat_leather := _make_mat(Color(0.32, 0.20, 0.12), 0.84)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:706")
	var mat_skin := _make_mat(Color(0.83, 0.68, 0.56), 0.82)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:707")
	var mat_trim := _make_mat(trim_c, 0.85)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:708")
	var mat_accent := _make_mat(accent, 0.76)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:709")
	var mat_lantern := _make_mat(Color(1.0, 0.82, 0.40), 0.22, 0.0, 2.25)

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:711")
	match enc_id:
		"salt_caravan":
			_build_salt_caravan_meshes(root_n, mat_oak, mat_dark_oak, mat_canvas, mat_salt, mat_iron, mat_brass, mat_leather, mat_skin, mat_trim, mat_accent, mat_lantern)
		"road_patrol":
			_build_road_patrol_meshes(root_n, mat_oak, mat_iron, mat_steel, mat_brass, mat_leather, mat_skin, mat_accent, mat_trim, mat_lantern)
		_:
			_build_minstrel_meshes(root_n, mat_stone, mat_dark_stone, mat_oak, mat_dark_oak, mat_iron, mat_brass, mat_leather, mat_skin, mat_accent, mat_trim, mat_canvas, mat_lantern)

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:719")
	if DisplayServer.get_name() != "headless":
		var lbl := Label3D.new()
		lbl.name = "ProximityBillboard"
		var prompt_txt := ScreenWords.w("valley.road_encounters.parley_trade")
		if enc_id == "road_patrol":
			prompt_txt = ScreenWords.w("valley.road_encounters.hail_watchmen")
		elif enc_id == "wandering_minstrel":
			prompt_txt = ScreenWords.w("valley.road_encounters.hear_ballads")
		InputPrompt.live(lbl, "%s\n[@interact] %s" % [String(rec["title"]), prompt_txt])
		lbl.font_size = 28
		lbl.pixel_size = 0.0042
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.modulate = Color(0.99, 0.95, 0.84)
		lbl.outline_modulate = Color(0.07, 0.05, 0.04, 0.94)
		lbl.outline_size = 6
		lbl.position = Vector3(0.0, 2.85 if enc_id == "salt_caravan" else 2.65, 0.0)
		lbl.visible = false
		root_n.add_child(lbl)

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_encounter_mesh:738")
	return root_n


## Keeps all 3D encounter billboards hidden by default; only reveals one within <= 3.0m when faced.
func update_proximity_labels(player_pos: Vector3, player_forward: Vector3 = Vector3.ZERO, max_dist_m: float = 3.0) -> void:
	var zzt := Time.get_ticks_usec()
	var has_fwd := player_forward.length_squared() > 0.001
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd update_proximity_labels:744")
	var fwd_xz := Vector2(player_forward.x, player_forward.z).normalized() if has_fwd else Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd update_proximity_labels:745")
	for k: Variant in _visual_nodes.keys():
		var n: Variant = _visual_nodes[k]
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		var n3 := n as Node3D
		var lbl := n3.get_node_or_null("ProximityBillboard") as Label3D
		if lbl == null:
			continue
		if not player_pos.is_finite():
			lbl.visible = false
			continue
		var delta := Vector2(n3.position.x - player_pos.x, n3.position.z - player_pos.z)
		var dist := delta.length()
		var facing := true
		if has_fwd and dist > 0.05:
			facing = fwd_xz.dot(delta / dist) >= 0.35
		lbl.visible = (dist <= max_dist_m) and facing


func _build_salt_caravan_meshes(
	root_n: Node3D,
	mat_oak: Material,
	mat_dark_oak: Material,
	mat_canvas: Material,
	mat_salt: Material,
	mat_iron: Material,
	mat_brass: Material,
	mat_leather: Material,
	mat_skin: Material,
	mat_trim: Material,
	mat_accent: Material,
	mat_lantern: Material
) -> void:
	# 1. Grounded 4-wheel medieval covered salt-wagon (wheel radius 0.42m -> bottom flush at y=0.0!)
	for wx: float in [-1.05, 1.05]:
		_add_box(root_n, Vector3(0.14, 0.14, 1.82), Vector3(wx, 0.42, 0.0), mat_dark_oak)
		for wz: float in [-0.88, 0.88]:
			_add_cyl(root_n, 0.42, 0.11, Vector3(wx, 0.42, wz), mat_dark_oak, Vector3(90, 0, 0), 14)
			_add_cyl(root_n, 0.44, 0.07, Vector3(wx, 0.42, wz), mat_iron, Vector3(90, 0, 0), 14)
			_add_cyl(root_n, 0.12, 0.16, Vector3(wx, 0.42, wz), mat_brass, Vector3(90, 0, 0), 10)
			# Crossed wheel spokes
			_add_box(root_n, Vector3(0.74, 0.06, 0.12), Vector3(wx, 0.42, wz), mat_oak)
			_add_box(root_n, Vector3(0.06, 0.74, 0.12), Vector3(wx, 0.42, wz), mat_oak)

	# Wagon bed, slatted timber walls, and rear loading board
	_add_box(root_n, Vector3(2.96, 0.14, 1.56), Vector3(0.0, 0.64, 0.0), mat_oak)
	_add_box(root_n, Vector3(2.96, 0.56, 0.10), Vector3(0.0, 0.99, -0.73), mat_oak)
	_add_box(root_n, Vector3(2.96, 0.56, 0.10), Vector3(0.0, 0.99, 0.73), mat_oak)
	_add_box(root_n, Vector3(0.10, 0.56, 1.46), Vector3(-1.43, 0.99, 0.0), mat_dark_oak)
	_add_box(root_n, Vector3(0.10, 0.36, 1.46), Vector3(1.43, 0.89, 0.0), mat_dark_oak)
	# Driver seat & twin front harness shafts extending toward pack-mule
	_add_box(root_n, Vector3(0.42, 0.12, 1.38), Vector3(-1.32, 1.24, 0.0), mat_dark_oak)
	_add_box(root_n, Vector3(1.68, 0.08, 0.08), Vector3(-2.22, 0.82, -0.34), mat_oak)
	_add_box(root_n, Vector3(1.68, 0.08, 0.08), Vector3(-2.22, 0.82, 0.34), mat_oak)

	# Stacked mine-salt barrels & linen salt sacks inside wagon bed
	for sx: float in [-0.75, 0.05, 0.85]:
		_add_cyl(root_n, 0.24, 0.58, Vector3(sx, 1.00, -0.26), mat_oak, Vector3.ZERO, 10)
		_add_cyl(root_n, 0.25, 0.06, Vector3(sx, 1.18, -0.26), mat_iron, Vector3.ZERO, 10)
		_add_box(root_n, Vector3(0.56, 0.34, 0.44), Vector3(sx, 0.88, 0.32), mat_salt)

	# Arched linen canvas wagon canopy (5-facet vaulted cover + Redmere crimson-gold trim)
	_add_box(root_n, Vector3(2.86, 0.68, 0.08), Vector3(0.0, 1.56, -0.74), mat_canvas)
	_add_box(root_n, Vector3(2.86, 0.68, 0.08), Vector3(0.0, 1.56, 0.74), mat_canvas)
	_add_box(root_n, Vector3(2.86, 0.56, 0.08), Vector3(0.0, 2.04, -0.52), mat_canvas, Vector3(44, 0, 0))
	_add_box(root_n, Vector3(2.86, 0.56, 0.08), Vector3(0.0, 2.04, 0.52), mat_canvas, Vector3(-44, 0, 0))
	_add_box(root_n, Vector3(2.88, 0.12, 0.72), Vector3(0.0, 2.24, 0.0), mat_canvas)
	# Structural hoop ribs + merchant trim stripes
	for hx: float in [-1.36, -0.46, 0.46, 1.36]:
		_add_box(root_n, Vector3(0.08, 0.72, 1.56), Vector3(hx, 1.56, 0.0), mat_dark_oak)
	_add_box(root_n, Vector3(2.90, 0.16, 0.10), Vector3(0.0, 1.46, 0.76), mat_trim)
	_add_box(root_n, Vector3(2.90, 0.16, 0.10), Vector3(0.0, 1.46, -0.76), mat_trim)
	_add_box(root_n, Vector3(1.10, 0.24, 0.12), Vector3(0.0, 1.46, 0.77), mat_accent)

	# Hanging warm amber caravan lantern on front iron crook
	_add_box(root_n, Vector3(0.06, 0.82, 0.06), Vector3(-1.46, 1.68, 0.74), mat_iron)
	_add_box(root_n, Vector3(0.06, 0.06, 0.36), Vector3(-1.46, 2.08, 0.90), mat_iron)
	_add_box(root_n, Vector3(0.22, 0.28, 0.22), Vector3(-1.46, 1.88, 1.04), mat_lantern)
	if DisplayServer.get_name() != "headless":
		var glow := OmniLight3D.new()
		glow.name = "SaltCaravanLanternLight"
		glow.light_color = Color(1.0, 0.78, 0.42)
		glow.light_energy = 1.85
		glow.omni_range = 6.5
		glow.shadow_enabled = false
		glow.position = Vector3(-1.46, 1.92, 1.12)
		root_n.add_child(glow)

	# 2. Grounded Pack-Mule silhouette harnessed ahead of wagon (all 4 hooves strictly at y=0.0!)
	var mat_mule := _make_mat(Color(0.45, 0.35, 0.26), 0.90)
	var mat_hoof := _make_mat(Color(0.16, 0.14, 0.12), 0.75)
	var mule_n := Node3D.new()
	mule_n.name = "PackMule"
	mule_n.position = Vector3(-2.45, 0.0, 0.0)
	root_n.add_child(mule_n)
	for lx: float in [-0.40, 0.40]:
		for lz: float in [-0.17, 0.17]:
			_add_box(mule_n, Vector3(0.13, 0.10, 0.13), Vector3(lx, 0.05, lz), mat_hoof)
			_add_box(mule_n, Vector3(0.12, 0.68, 0.12), Vector3(lx, 0.44, lz), mat_mule)
	_add_box(mule_n, Vector3(1.18, 0.50, 0.48), Vector3(0.0, 0.96, 0.0), mat_mule)
	_add_box(mule_n, Vector3(0.28, 0.48, 0.26), Vector3(-0.62, 1.24, 0.0), mat_mule, Vector3(0, 0, 26))
	_add_box(mule_n, Vector3(0.44, 0.26, 0.24), Vector3(-0.88, 1.38, 0.0), mat_mule, Vector3(0, 0, -14))
	# Iconic long mule ears
	_add_box(mule_n, Vector3(0.07, 0.30, 0.07), Vector3(-0.74, 1.62, -0.09), mat_mule, Vector3(-12, 0, 12))
	_add_box(mule_n, Vector3(0.07, 0.30, 0.07), Vector3(-0.74, 1.62, 0.09), mat_mule, Vector3(12, 0, 12))
	_add_box(mule_n, Vector3(0.08, 0.44, 0.08), Vector3(0.62, 0.86, 0.0), mat_hoof, Vector3(0, 0, -16))
	# Leather saddle + twin salt panniers
	_add_box(mule_n, Vector3(0.60, 0.14, 0.56), Vector3(0.02, 1.22, 0.0), mat_leather)
	_add_box(mule_n, Vector3(0.54, 0.42, 0.24), Vector3(0.02, 1.00, -0.36), mat_salt)
	_add_box(mule_n, Vector3(0.54, 0.42, 0.24), Vector3(0.02, 1.00, 0.36), mat_salt)

	# 3. Grounded Salt-Merchant Factor figure + roadside salt casks (boots/bases at y=0.0!)
	var merch := Node3D.new()
	merch.name = "SaltMerchantFigure"
	merch.position = Vector3(0.55, 0.0, 1.48)
	root_n.add_child(merch)
	_add_box(merch, Vector3(0.16, 0.14, 0.22), Vector3(-0.11, 0.07, 0.0), mat_leather)
	_add_box(merch, Vector3(0.16, 0.14, 0.22), Vector3(0.11, 0.07, 0.0), mat_leather)
	_add_box(merch, Vector3(0.15, 0.62, 0.16), Vector3(-0.11, 0.45, 0.0), mat_dark_oak)
	_add_box(merch, Vector3(0.15, 0.62, 0.16), Vector3(0.11, 0.45, 0.0), mat_dark_oak)
	_add_box(merch, Vector3(0.48, 0.66, 0.30), Vector3(0.0, 1.08, 0.0), mat_trim)
	_add_box(merch, Vector3(0.50, 0.10, 0.32), Vector3(0.0, 0.84, 0.0), mat_leather)
	_add_box(merch, Vector3(0.14, 0.14, 0.10), Vector3(0.24, 0.82, 0.12), mat_brass)
	_add_box(merch, Vector3(0.14, 0.54, 0.14), Vector3(-0.31, 1.08, 0.04), mat_trim, Vector3(-16, 0, 0))
	_add_box(merch, Vector3(0.14, 0.54, 0.14), Vector3(0.31, 1.08, 0.08), mat_trim, Vector3(-28, 0, 0))
	# Tally-board held in merchant's right hand
	_add_box(merch, Vector3(0.26, 0.32, 0.04), Vector3(0.26, 1.02, 0.24), mat_canvas, Vector3(-24, -18, 0))
	_add_box(merch, Vector3(0.28, 0.28, 0.28), Vector3(0.0, 1.56, 0.0), mat_skin)
	_add_box(merch, Vector3(0.42, 0.10, 0.42), Vector3(0.0, 1.72, 0.0), mat_accent)
	_add_box(merch, Vector3(0.28, 0.14, 0.28), Vector3(0.0, 1.80, 0.0), mat_trim)

	# Roadside display barrels & salt sack grounded at y=0.0
	_add_cyl(root_n, 0.25, 0.62, Vector3(1.52, 0.31, 1.24), mat_oak, Vector3.ZERO, 10)
	_add_cyl(root_n, 0.26, 0.06, Vector3(1.52, 0.48, 1.24), mat_iron, Vector3.ZERO, 10)
	_add_box(root_n, Vector3(0.56, 0.36, 0.42), Vector3(1.98, 0.18, 1.02), mat_salt)


func _build_road_patrol_meshes(
	root_n: Node3D,
	mat_oak: Material,
	mat_iron: Material,
	mat_steel: Material,
	mat_brass: Material,
	mat_leather: Material,
	mat_skin: Material,
	mat_accent: Material,
	mat_trim: Material,
	mat_lantern: Material
) -> void:
	_patrol_guards.clear()
	var offsets: Array[Vector3] = [
		Vector3(0.34, 0.0, 0.52),
		Vector3(-0.42, 0.0, -0.52),
	]
	for gi in offsets.size():
		var g_root := Node3D.new()
		g_root.name = "HearthguardWatchman_%d" % gi
		g_root.position = offsets[gi]
		root_n.add_child(g_root)

		# Left & right legs pivoted at hip (y=0.76) with grounded boots touching y=0.0!
		var l_leg := Node3D.new()
		l_leg.position = Vector3(-0.12, 0.76, 0.0)
		g_root.add_child(l_leg)
		_add_box(l_leg, Vector3(0.15, 0.62, 0.16), Vector3(0.0, -0.31, 0.0), mat_trim)
		_add_box(l_leg, Vector3(0.17, 0.14, 0.24), Vector3(0.0, -0.69, 0.03), mat_leather)

		var r_leg := Node3D.new()
		r_leg.position = Vector3(0.12, 0.76, 0.0)
		g_root.add_child(r_leg)
		_add_box(r_leg, Vector3(0.15, 0.62, 0.16), Vector3(0.0, -0.31, 0.0), mat_trim)
		_add_box(r_leg, Vector3(0.17, 0.14, 0.24), Vector3(0.0, -0.69, 0.03), mat_leather)

		# Hearthguard crimson surcoat over mail hauberk + belt
		_add_box(g_root, Vector3(0.48, 0.66, 0.30), Vector3(0.0, 1.09, 0.0), mat_accent)
		_add_box(g_root, Vector3(0.52, 0.14, 0.32), Vector3(0.0, 1.36, 0.0), mat_iron)
		_add_box(g_root, Vector3(0.50, 0.10, 0.32), Vector3(0.0, 0.84, 0.0), mat_leather)
		# Head + wide-brimmed iron kettle helm
		_add_box(g_root, Vector3(0.26, 0.26, 0.26), Vector3(0.0, 1.56, 0.0), mat_skin)
		_add_cyl(g_root, 0.28, 0.07, Vector3(0.0, 1.69, 0.0), mat_steel, Vector3.ZERO, 12)
		_add_cyl(g_root, 0.18, 0.16, Vector3(0.0, 1.78, 0.0), mat_steel, Vector3.ZERO, 12)

		# Right arm + tall 2.35m ash spear with steel leaf blade
		var spear_arm := Node3D.new()
		spear_arm.position = Vector3(0.32, 1.34, 0.0)
		g_root.add_child(spear_arm)
		_add_box(spear_arm, Vector3(0.14, 0.52, 0.14), Vector3(0.0, -0.24, 0.06), mat_trim, Vector3(-18, 0, 0))
		_add_cyl(spear_arm, 0.032, 2.28, Vector3(0.04, -0.10, 0.16), mat_oak, Vector3(4, 0, 0), 8)
		_add_box(spear_arm, Vector3(0.10, 0.34, 0.04), Vector3(0.04, 1.14, 0.24), mat_steel, Vector3(4, 0, 0))
		_add_box(spear_arm, Vector3(0.08, 0.14, 0.08), Vector3(0.04, 0.92, 0.22), mat_brass)

		# Left arm + heraldic round shield + warm road lantern on lead watchman
		var shield_arm := Node3D.new()
		shield_arm.position = Vector3(-0.32, 1.34, 0.0)
		g_root.add_child(shield_arm)
		_add_box(shield_arm, Vector3(0.14, 0.50, 0.14), Vector3(0.0, -0.22, 0.08), mat_trim, Vector3(-24, 0, 0))
		_add_cyl(shield_arm, 0.34, 0.07, Vector3(-0.10, -0.26, 0.16), mat_accent, Vector3(0, 0, 90), 14)
		_add_cyl(shield_arm, 0.36, 0.04, Vector3(-0.11, -0.26, 0.16), mat_iron, Vector3(0, 0, 90), 14)
		_add_cyl(shield_arm, 0.10, 0.11, Vector3(-0.12, -0.26, 0.16), mat_brass, Vector3(0, 0, 90), 10)

		if gi == 0:
			# Lead watchman carries warm iron-caged road lantern
			_add_box(shield_arm, Vector3(0.04, 0.18, 0.22), Vector3(-0.04, -0.34, 0.30), mat_iron)
			_add_box(shield_arm, Vector3(0.18, 0.24, 0.18), Vector3(-0.04, -0.48, 0.38), mat_lantern)
			if DisplayServer.get_name() != "headless":
				var glow := OmniLight3D.new()
				glow.name = "PatrolLanternLight"
				glow.light_color = Color(1.0, 0.80, 0.44)
				glow.light_energy = 1.55
				glow.omni_range = 5.8
				glow.shadow_enabled = false
				glow.position = Vector3(-0.04, -0.44, 0.44)
				shield_arm.add_child(glow)

		_patrol_guards.append({
			"node": g_root,
			"offset_local": offsets[gi],
			"left_leg": l_leg,
			"right_leg": r_leg,
			"spear_arm": spear_arm,
		})


func _build_minstrel_meshes(
	root_n: Node3D,
	mat_stone: Material,
	mat_dark_stone: Material,
	mat_oak: Material,
	mat_dark_oak: Material,
	mat_iron: Material,
	mat_brass: Material,
	mat_leather: Material,
	mat_skin: Material,
	mat_accent: Material,
	mat_trim: Material,
	mat_canvas: Material,
	mat_lantern: Material
) -> void:
	# 1. Carved stone roadside milestone + wrought-iron milestone lantern (flush at y=0.0!)
	var ms := Node3D.new()
	ms.name = "RoadsideMilestone"
	ms.position = Vector3(-0.88, 0.0, -0.42)
	root_n.add_child(ms)
	_add_box(ms, Vector3(0.84, 0.18, 0.84), Vector3(0.0, 0.09, 0.0), mat_dark_stone)
	_add_box(ms, Vector3(0.50, 1.24, 0.38), Vector3(0.0, 0.80, 0.0), mat_stone)
	_add_box(ms, Vector3(0.40, 0.14, 0.30), Vector3(0.0, 1.49, 0.0), mat_stone)
	_add_box(ms, Vector3(0.36, 0.48, 0.05), Vector3(0.0, 0.96, 0.20), mat_canvas)
	# Iron lantern crook atop milestone
	_add_box(ms, Vector3(0.06, 0.86, 0.06), Vector3(0.22, 1.72, 0.0), mat_iron)
	_add_box(ms, Vector3(0.42, 0.06, 0.06), Vector3(0.40, 2.12, 0.0), mat_iron)
	_add_box(ms, Vector3(0.22, 0.28, 0.22), Vector3(0.56, 1.94, 0.0), mat_lantern)
	if DisplayServer.get_name() != "headless":
		var glow := OmniLight3D.new()
		glow.name = "MilestoneLanternLight"
		glow.light_color = Color(1.0, 0.82, 0.46)
		glow.light_energy = 1.65
		glow.omni_range = 6.0
		glow.shadow_enabled = false
		glow.position = Vector3(0.56, 1.96, 0.14)
		ms.add_child(glow)

	# 2. Grounded Wandering Minstrel figure holding wooden lute diagonally across chest
	var bard := Node3D.new()
	bard.name = "WanderingMinstrelFigure"
	bard.position = Vector3(0.24, 0.0, 0.22)
	bard.rotation_degrees.y = 18.0
	root_n.add_child(bard)
	_add_box(bard, Vector3(0.15, 0.14, 0.22), Vector3(-0.11, 0.07, 0.0), mat_leather)
	_add_box(bard, Vector3(0.15, 0.14, 0.22), Vector3(0.11, 0.07, 0.0), mat_leather)
	_add_box(bard, Vector3(0.14, 0.62, 0.15), Vector3(-0.11, 0.45, 0.0), mat_dark_oak)
	_add_box(bard, Vector3(0.14, 0.62, 0.15), Vector3(0.11, 0.45, 0.0), mat_dark_oak)
	_add_box(bard, Vector3(0.44, 0.64, 0.28), Vector3(0.0, 1.08, 0.0), mat_accent)
	# Saffron travelling shoulder cape & sash
	_add_box(bard, Vector3(0.50, 0.22, 0.34), Vector3(0.0, 1.32, -0.02), mat_trim)
	_add_box(bard, Vector3(0.46, 0.56, 0.08), Vector3(0.0, 1.02, -0.18), mat_trim, Vector3(8, 0, 0))
	# Arms strumming lute
	_add_box(bard, Vector3(0.13, 0.48, 0.13), Vector3(-0.27, 1.12, 0.12), mat_accent, Vector3(-42, 0, 14))
	_add_box(bard, Vector3(0.13, 0.48, 0.13), Vector3(0.27, 1.08, 0.14), mat_accent, Vector3(-48, 0, -16))
	# Head + feathered bard's cap
	_add_box(bard, Vector3(0.26, 0.26, 0.26), Vector3(0.0, 1.56, 0.0), mat_skin)
	_add_box(bard, Vector3(0.36, 0.14, 0.34), Vector3(0.0, 1.72, -0.02), mat_accent, Vector3(-6, 0, 8))
	var mat_feather := _make_mat(Color(0.88, 0.28, 0.22), 0.72)
	_add_box(bard, Vector3(0.06, 0.34, 0.08), Vector3(0.18, 1.88, -0.04), mat_feather, Vector3(-12, 0, -24))

	# Wooden medieval lute held across chest (pear soundbox + rosette + fretted neck + pegbox)
	var lute := Node3D.new()
	lute.name = "MinstrelLute"
	lute.position = Vector3(0.02, 1.06, 0.24)
	lute.rotation_degrees = Vector3(8, 10, -34)
	bard.add_child(lute)
	_add_cyl(lute, 0.20, 0.14, Vector3(0.0, -0.04, 0.0), mat_oak, Vector3(90, 0, 0), 12)
	_add_cyl(lute, 0.06, 0.16, Vector3(0.0, -0.04, 0.01), mat_dark_oak, Vector3(90, 0, 0), 10)
	_add_box(lute, Vector3(0.08, 0.48, 0.06), Vector3(0.0, 0.32, 0.0), mat_dark_oak)
	_add_box(lute, Vector3(0.10, 0.14, 0.06), Vector3(0.0, 0.58, -0.04), mat_brass, Vector3(-36, 0, 0))

	# Grounded roadside timber bench + rolled minstrel travel pack & scrolls (y=0.0!)
	_add_box(root_n, Vector3(0.14, 0.44, 0.42), Vector3(0.68, 0.22, -0.52), mat_dark_oak)
	_add_box(root_n, Vector3(0.14, 0.44, 0.42), Vector3(1.52, 0.22, -0.52), mat_dark_oak)
	_add_box(root_n, Vector3(1.16, 0.10, 0.46), Vector3(1.10, 0.48, -0.52), mat_oak)
	_add_cyl(root_n, 0.14, 0.48, Vector3(1.22, 0.66, -0.52), mat_leather, Vector3(0, 12, 90), 10)
	_add_cyl(root_n, 0.06, 0.34, Vector3(0.84, 0.59, -0.46), mat_canvas, Vector3(0, -22, 90), 8)


# ==============================================================================
# Queries & Proximity Resolution
# ==============================================================================

func list_encounters() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd list_encounters:1054")
	for e: Dictionary in _encounters:
		out.append(e.duplicate(true))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd list_encounters:1056")
	return out


func encounter_count() -> int:
	var zzt := Time.get_ticks_usec()
	return _encounters.size()


func get_encounter(encounter_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var key := encounter_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd get_encounter:1065")
	if not _by_id.has(key):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd get_encounter:1067")
	return (_by_id[key] as Dictionary).duplicate(true)


func get_encounter_positions() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd get_encounter_positions:1072")
	for eid: String in ENCOUNTER_ORDER:
		if _by_id.has(eid):
			out[eid] = (_by_id[eid] as Dictionary)["world_pos"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd get_encounter_positions:1075")
	return out


func get_encounter_node(encounter_id: String) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var key := encounter_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd get_encounter_node:1080")
	var n: Variant = _visual_nodes.get(key, null)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd get_encounter_node:1081")
	if n is Node3D and is_instance_valid(n):
		return n as Node3D
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd get_encounter_node:1083")
	return null


func find_nearest_encounter(world_pos: Vector3, max_dist_m: float = INTERACT_RADIUS_M) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not world_pos.is_finite():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd find_nearest_encounter:1089")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd find_nearest_encounter:1090")
	var best_d := max_dist_m
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd find_nearest_encounter:1091")
	for e: Dictionary in _encounters:
		var wp: Vector3 = e["world_pos"] as Vector3
		var d := Vector2(world_pos.x - wp.x, world_pos.z - wp.z).length()
		if d <= best_d:
			best_d = d
			best = e.duplicate(true)
			best["distance_m"] = d
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd find_nearest_encounter:1098")
	return best


func get_last_action_receipt() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _last_action_receipt.duplicate(true)


func get_last_music_transition() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _last_music_transition.duplicate(true)


# ==============================================================================
# Per-Slot Initialization & Strict Multi-Player Isolation
# ==============================================================================

func register_slot(slot_id: int, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1115")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1116")
	if _slot_states.has(sid):
		return (_slot_states[sid] as Dictionary)

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1119")
	var was_muted := AudioServer.is_bus_mute(0)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1120")
	var person_id := int(opts.get("person_id", 2001 + sid))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1121")
	if _session != null and _session.game_session != null and _session.game_session.slots != null:
		if _session.game_session.slots.is_active(sid):
			person_id = int(_session.game_session.slots.person_of(sid))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1124")
	var display_name := String(opts.get("display_name", ScreenWords.w("valley.activity_stations.wayfarer"))).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1125")
	if display_name == "":
		display_name = ScreenWords.w("valley.activity_stations.wayfarer")
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1127")
	var cult := String(opts.get("culture_id", _modal_skin_id)).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1128")
	if cult == "":
		cult = "hearthfolk"

	# 1. CaravanRouteSim: join slot & dispatch dedicated per-slot salt caravan so trades never collide across slots!
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1132")
	if not caravan_sim.is_slot_active(sid):
		caravan_sim.join_slot(sid, person_id, display_name, 360)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1134")
	var c_sids := CaravanRouteSim._sorted_int_keys(caravan_sim.settlements)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1135")
	var caravan_id := 0
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1136")
	if c_sids.size() >= 2:
		var orig_id := c_sids[sid % c_sids.size()]
		var dest_id := c_sids[(sid + 1) % c_sids.size()]
		var disp := caravan_sim.dispatch_caravan(orig_id, dest_id, "covered_trade_wagon", ["salt", "grain", "cloth", "spices"], 14)
		if bool(disp.get("ok", false)):
			caravan_id = int(disp["caravan_id"])

	# 2. RumourContractEngine: join slot independently
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1144")
	if not rumour_sim.is_slot_active(sid):
		rumour_sim.join_slot(sid, person_id, display_name, 250)

	# 3. WildlifeEcologySim: register hunter/warden slot
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1148")
	wildlife_sim.register_hunter_slot(sid, person_id, {"gore_level": "low", "colour_blind_cues": "shapes"})

	# 4. MercenaryCompanySim: join slot, charter dedicated Hearthguard patrol banner & sign open road-watch contract
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1151")
	if not mercenary_sim.is_slot_active(sid):
		mercenary_sim.join_slot(sid, person_id, ScreenWords.w("valley.road_encounters.hearthguard_warden"), 3200)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1153")
	var comp_id := 0
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1154")
	var existing_comps := mercenary_sim.list_companies_for_slot(sid)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1155")
	if not existing_comps.is_empty():
		comp_id = int(existing_comps[0]["company_id"])
	else:
		var c_res := mercenary_sim.charter_company(sid, {
			"company_name": ScreenWords.w("valley.road_encounters.hearthguard_road_watch_s", {"sid": sid}),
			"culture_id": cult,
			"pikemen": 8,
			"crossbowmen": 4,
			"heavy_lancers": 0,
			"sappers": 0,
			"initial_ration_days": 10,
			"motto": ScreenWords.w("valley.road_encounters.lantern_and_spear_keep"),
		})
		if bool(c_res.get("ok", false)):
			comp_id = int(c_res["company_id"])

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1171")
	var merc_contract_id := 0
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1172")
	if comp_id != 0:
		var open_cons := mercenary_sim.list_contracts("open")
		if open_cons.is_empty():
			mercenary_sim._generate_seasonal_contracts()
			open_cons = mercenary_sim.list_contracts("open")
		if not open_cons.is_empty():
			var chosen_cid := int(open_cons[0]["contract_id"])
			for oc: Dictionary in open_cons:
				if String(oc.get("contract_type", "")) == "garrison_duty" or String(oc.get("contract_type", "")) == "caravan_screen":
					chosen_cid = int(oc["contract_id"])
					break
			var s_res := mercenary_sim.sign_contract(sid, comp_id, chosen_cid)
			if bool(s_res.get("ok", false)):
				merc_contract_id = chosen_cid

	# 5. FestivalTourneySim: join slot independently
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1188")
	if not festival_sim.is_slot_active(sid):
		festival_sim.join_slot(sid, person_id, display_name, 500, cult)

	# 6. Optional bound ItemLedger: ensure slot active without altering existing slot state
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1192")
	if _item_ledger != null and not _item_ledger.is_slot_active(sid):
		var sname := _session.settlement_name() if _session != null else ScreenWords.w("valley.wilderness_sites.belorgard")
		_item_ledger.join_player(sid, person_id, display_name, sname, cult, 360)

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1196")
	var slot_rec := {
		"slot_id": sid,
		"person_id": person_id,
		"display_name": display_name,
		"caravan_id": caravan_id,
		"company_id": comp_id,
		"merc_contract_id": merc_contract_id,
		"coin_cp": 360,
		"salt_provisions": 2,
		"valley_pelts": 6,
		"rumour_cursor": 0,
		"rumours_purchased": [],
		"manifest_audits": 0,
		"threat_reports": 0,
		"bounty_stipends_claimed": 0,
		"total_bounty_cp": 0,
		"sightings_logged": 0,
		"rally_checks": 0,
		"morale_points": 60,
		"ballads_heard": 0,
		"verses_commissioned": 0,
		"ballad_cursor": 0,
		"road_tales_shared": 0,
		"journal_notes": [],
		"last_music_mood": "",
		"action_counts": {
			"salt_caravan": 0,
			"road_patrol": 0,
			"wandering_minstrel": 0,
		},
		"last_badge_by_encounter": {},
		"last_summary_by_encounter": {},
		"last_cue_by_encounter": {},
	}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1230")
	_slot_states[sid] = slot_rec
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1231")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd register_slot:1233")
	return slot_rec


func ensure_slot_initialized(slot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return register_slot(slot_id)


# ------------------------------------------------------------------ one purse, one pack (QA audit 4 item 5)

## Whether `sid` is a player of the bound journey. Then money is the real purse (ValleySurfaces, every mirror kept in
## step by ValleyRankVerbs.settle), goods lie in the one ItemLedger, and `coin_cp`, `salt_provisions` and `valley_pelts`
## of the slot's record are only readings of them (_read_real). Without a journey (the bare node in a unit test) the
## record is its own small purse, as before.
func _real(sid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _session != null and _session.surfaces != null and _session.surfaces.has_player(sid) \
		and _item_ledger != null and _item_ledger.is_slot_active(sid)


## The slot's record made to say what the purse and the pack hold now. An old save's own sums are forgotten here.
func _read_real(sid: int, slot_rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not _real(sid):
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _read_real:1255")
	slot_rec["coin_cp"] = maxi(0, _session.surfaces.coin_of(sid))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _read_real:1256")
	slot_rec["salt_provisions"] = _item_ledger.goods_count(sid, SALT_GOOD)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _read_real:1257")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _read_real:1258")
	for row: Dictionary in _hides(sid):
		n += int(row["count"])
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _read_real:1260")
	slot_rec["valley_pelts"] = n
	# The caravan's own books check what it sells against a purse of theirs: it is this one.
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _read_real:1262")
	if caravan_sim.slots.has(sid):
		(caravan_sim.slots[sid] as Dictionary)["coin_cp"] = int(slot_rec["coin_cp"])


## Pays `cp` into the slot's purse (negative: takes it), and the record follows.
func _settle(sid: int, slot_rec: Dictionary, cp: int) -> void:
	var zzt := Time.get_ticks_usec()
	if _real(sid):
		var rv := ValleyRankVerbs.of(_session)
		if rv != null:
			rv.settle(sid, cp)
		_read_real(sid, slot_rec)
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _settle:1274")
	slot_rec["coin_cp"] = maxi(0, int(slot_rec["coin_cp"]) + cp)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _settle:1275")
	if caravan_sim.slots.has(sid):
		var csl: Dictionary = caravan_sim.slots[sid] as Dictionary
		csl["coin_cp"] = maxi(0, int(csl.get("coin_cp", 0)) + cp)


## The honest hides and pelts in the slot's pack: [{id, count, value}], the cheapest first. What counts as one is the
## catalogue's word (data/monsters/loot.json: material mon_fur or mon_hide).
func _hides(sid: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _hides:1284")
	for row: Dictionary in _item_ledger.goods_rows(sid):
		var def: Dictionary = _item_ledger.data.loot_items.get(String(row["id"]), {}) as Dictionary
		if String(def.get("material", "")) in HIDE_MATERIALS and not bool(row.get("stolen", false)):
			out.append({"id": String(row["id"]), "count": int(row["count"]), "value": float(def.get("value", 1.0))})
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _hides:1288")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["value"]) < float(b["value"]))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _hides:1289")
	return out


## What the slot pays for one measure of the caravan's salt (CaravanRouteSim.trade_enroute's own rule), 0 when it has none.
func _salt_price(sid: int, caravan_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var party: Dictionary = caravan_sim.caravans.get(caravan_id, {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _salt_price:1295")
	for row_v: Variant in (party.get("cargo", []) as Array):
		if row_v is Dictionary and String((row_v as Dictionary).get("good_id", "")) == "salt":
			var unit := int((row_v as Dictionary).get("unit_cp", 30))
			return unit if int(party.get("escort_slot", -1)) == sid else maxi(unit + 1, (unit * 110) / 100)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _salt_price:1299")
	return 0


static func _refusal(error: String, words: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"ok": false, "error": error, "reason_text": words}


## Why `sid` may not do `act_id` on the road now, in the words of who refuses it ({ok false, error, reason_text}); {}
## when it may. The one rule for the deed and for the button that offers it (S12). `slot_rec` read with _read_real.
func _action_refusal(sid: int, slot_rec: Dictionary, act_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if ValleyRankVerbs.is_rank_choice(act_id):
		return ValleyRankVerbs.of(_session).refusal(sid, act_id.trim_prefix(ValleyRankVerbs.CHOICE_PREFIX), _seen_minute()) if _session != null else {}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _action_refusal:1311")
	var coin := int(slot_rec["coin_cp"])
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _action_refusal:1312")
	match act_id:
		"buy_salt_provisions":
			_ensure_slot_caravan_salt_stock(int(slot_rec.get("caravan_id", 0)))
			var price := _salt_price(sid, int(slot_rec.get("caravan_id", 0)))
			if coin < price:
				return _refusal("insufficient_coin", ScreenWords.w("valley.road_encounters.a_measure_of_salt_is_and_your", {"money": VoiceWords.money(price), "coin_cp": VoiceWords.money(coin)}))
		"trade_valley_pelts":
			if _real(sid) and _hides(sid).is_empty():
				return _refusal("no_hide", ScreenWords.w("valley.road_encounters.you_have_no_hide_or_pelt_to"))
		"purchase_trade_rumour":
			if coin < RUMOUR_PRICE_CP:
				return _refusal("insufficient_coin_for_rumour", ScreenWords.w("valley.road_encounters.news_is_and_your_purse_holds", {"money": VoiceWords.money(RUMOUR_PRICE_CP), "coin_cp": VoiceWords.money(coin)}))
		"claim_bounty_stipend":
			if _real(sid) and WildEncounterLog.of(_session).bounty_due(sid).is_empty():
				return _refusal("nothing_to_pay", ScreenWords.w("valley.road_encounters.pay_you_for_what_the_watch_pays", {"money": VoiceWords.money(BOUNTY_PER_HEAD_CP)}))
		"commission_chronicle_verse":
			if coin < VERSE_PRICE_CP:
				return _refusal("insufficient_coin", ScreenWords.w("valley.road_encounters.a_verse_is_and_your_purse_holds", {"money": VoiceWords.money(VERSE_PRICE_CP), "coin_cp": VoiceWords.money(coin)}))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _action_refusal:1330")
	return {}


## The hour is the one the player sees: the sky runs up to an hour ahead of the Chronicle's whole steps. -1: no valley.
func _seen_minute() -> int:
	var zzt := Time.get_ticks_usec()
	var valley := get_parent()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _seen_minute:1336")
	return ValleyOrientation.visible_minute(valley) if valley != null and valley.get(&"session") == _session else -1


## A line for the slot's real journal (the hub's Journal page); nothing without a journey.
func _write_journal(sid: int, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	if _session != null and _session.surfaces != null and _session.surfaces.has_player(sid):
		_session.surfaces.submit(sid, &"add_journal", {"kind": &"road", "title": title, "body": body})
		_session.surfaces.flush()


func has_slot(slot_id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _slot_states.has(clampi(slot_id, 0, MAX_SLOT_ID))


func get_slot_summary(slot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd get_slot_summary:1352")
	if not _slot_states.has(sid):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd get_slot_summary:1354")
	_read_real(sid, _slot_states[sid] as Dictionary)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd get_slot_summary:1355")
	return (_slot_states[sid] as Dictionary).duplicate(true)


# ==============================================================================
# Live Interactive Encounter Actions
# ==============================================================================

func perform_encounter_action(encounter_id: String, action_id: String, slot_id: int = -1, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1364")
	var enc_id := encounter_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1365")
	var act_id := action_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1366")
	if not _by_id.has(enc_id):
		return {"ok": false, "error": "unknown_encounter:" + encounter_id}

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1369")
	var was_muted := AudioServer.is_bus_mute(0)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1370")
	var slot_rec := register_slot(sid)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1371")
	_read_real(sid, slot_rec)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1372")
	var result := _action_refusal(sid, slot_rec, act_id)      # the one rule: the button asked it too (_refresh_modal)

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1374")
	match enc_id if result.is_empty() else "refused":
		"refused":
			pass
		"salt_caravan":
			result = _exec_salt_caravan_action(sid, slot_rec, act_id, opts)
		"road_patrol":
			result = _exec_road_patrol_action(sid, slot_rec, act_id, opts)
		"wandering_minstrel":
			result = _exec_minstrel_action(sid, slot_rec, act_id, opts)
		_:
			return {"ok": false, "error": "unsupported_encounter:" + enc_id}

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1386")
	if not bool(result.get("ok", false)):
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
		if String(result.get("reason_text", "")) != "":      # a refusal is spoken on the card, and nothing has changed
			(slot_rec["last_badge_by_encounter"] as Dictionary)[enc_id] = ScreenWords.w("valley.activity_stations.not_now")
			(slot_rec["last_summary_by_encounter"] as Dictionary)[enc_id] = String(result["reason_text"])
			if _modal_open and _active_encounter_id == enc_id and _active_slot_id == sid:
				_refresh_modal()
		return result

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1396")
	var primary_cue := String(result.get("audio_cue", "ui_notice_chime"))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1397")
	var badge_text := String(result.get("badge", enc_id.to_upper()))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1398")
	var detail_text := String(result.get("detail", ""))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1399")
	var notice_line := String(result.get("notice_line", "%s — %s" % [badge_text, detail_text]))

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1401")
	var counts: Dictionary = slot_rec["action_counts"] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1402")
	counts[enc_id] = int(counts.get(enc_id, 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1403")
	_total_actions += 1
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1404")
	(slot_rec["last_badge_by_encounter"] as Dictionary)[enc_id] = badge_text
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1405")
	(slot_rec["last_summary_by_encounter"] as Dictionary)[enc_id] = detail_text
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1406")
	(slot_rec["last_cue_by_encounter"] as Dictionary)[enc_id] = primary_cue

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1408")
	var audio_receipt := _dispatch_encounter_audio(sid, primary_cue, notice_line)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1409")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1412")
	var notice_receipt := _dispatch_encounter_notice(sid, enc_id, notice_line)

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1414")
	var receipt := {
		"ok": true,
		"slot_id": sid,
		"encounter_id": enc_id,
		"action_id": act_id,
		"badge": badge_text,
		"detail": detail_text,
		"notice_line": notice_line,
		"audio_cue": primary_cue,
		"audio_receipt": audio_receipt,
		"notice_receipt": notice_receipt,
		"music_receipt": result.get("music_receipt", {}),
		"sim_result": result.get("sim_result", {}),
		"encounter_action_count": int(counts[enc_id]),
		"total_actions": _total_actions,
	}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1430")
	_last_action_receipt = receipt.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1431")
	encounter_action_executed.emit(sid, enc_id, act_id, receipt)

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1433")
	if _modal_open and _active_encounter_id == enc_id and _active_slot_id == sid:
		_refresh_modal()

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd perform_encounter_action:1436")
	return receipt


func _ensure_slot_caravan_salt_stock(caravan_id: int) -> void:
	var zzt := Time.get_ticks_usec()
	if caravan_sim == null or not caravan_sim.caravans.has(caravan_id):
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_slot_caravan_salt_stock:1442")
	var party: Dictionary = caravan_sim.caravans[caravan_id] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_slot_caravan_salt_stock:1443")
	var cargo: Array = party.get("cargo", []) as Array
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_slot_caravan_salt_stock:1444")
	for row_v: Variant in cargo:
		if row_v is Dictionary and String((row_v as Dictionary).get("good_id", "")) == "salt":
			var rd := row_v as Dictionary
			if int(rd.get("qty", 0)) < 2:
				rd["qty"] = int(rd.get("qty", 0)) + 6
				rd["line_value_cp"] = int(rd["qty"]) * int(rd.get("unit_cp", 30))
			return


func _exec_salt_caravan_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cid := int(slot_rec.get("caravan_id", 0))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _exec_salt_caravan_action:1455")
	match act_id:
		"buy_salt_provisions":
			_ensure_slot_caravan_salt_stock(cid)
			var price := _salt_price(sid, cid)
			if not _real(sid) and caravan_sim.slots.has(sid):
				var c_slot := caravan_sim.slots[sid] as Dictionary
				c_slot["coin_cp"] = maxi(int(c_slot.get("coin_cp", 0)), int(slot_rec["coin_cp"]))
			# In a journey the merchant's books are kept without the pack: the salt goes in below as the catalogue's own good.
			var t_res := caravan_sim.trade_enroute(sid, cid, SALT_GOOD, 1, null if _real(sid) else _item_ledger)
			if not bool(t_res.get("ok", false)):
				return t_res
			var cost_cp := int(t_res.get("total_cost_cp", price))
			if _real(sid):
				_item_ledger.add_goods(sid, SALT_GOOD, 1, {"unit_kg": SALT_UNIT_KG, "src": "road_caravan"})
				_settle(sid, slot_rec, -cost_cp)
			else:
				slot_rec["coin_cp"] = maxi(0, int(slot_rec["coin_cp"]) - cost_cp)
				slot_rec["salt_provisions"] = int(slot_rec["salt_provisions"]) + 1
			return {
				"ok": true,
				"audio_cue": "ui_coin_clink",
				"badge": ScreenWords.w("valley.road_encounters.salt_bought", {"money": VoiceWords.money(cost_cp)}),
				"detail": ScreenWords.w("valley.road_encounters.you_paid_for_a_measure_of_salt", {"money": VoiceWords.money(cost_cp), "salt_provisions": VoiceWords.count(int(slot_rec["salt_provisions"]), "measure"), "coin_cp": VoiceWords.money(int(slot_rec["coin_cp"]))}),
				"notice_line": ScreenWords.w("valley.road_encounters.you_bought_a_measure_of_salt", {"money": VoiceWords.money(cost_cp)}),
				"sim_result": t_res,
			}

		"trade_valley_pelts":
			var pelts_have := int(slot_rec["valley_pelts"])
			var good_name := "pelt"
			var worth := 1.0
			var roll := RealmRng.draw_int_range(world_seed, cid ^ (sid * 919), RealmRng.STREAM_ECO_TRADE,
				int((slot_rec["action_counts"] as Dictionary).get("salt_caravan", 0)) + 1, 0, 24, 34)
			var price_roll := roll
			if _real(sid):
				var hides := _hides(sid)
				var pick: Dictionary = hides[0]
				if _item_ledger.take_goods(sid, String(pick["id"]), 1, "", 0).is_empty():
					return _refusal("no_hide", ScreenWords.w("valley.road_encounters.you_have_no_hide_or_pelt_to_2"))
				good_name = String(pick["id"]).replace("_", " ")
				worth = float(pick["value"])
				price_roll = maxi(1, roundi(worth * HIDE_PRICE_CP * float(roll) / 29.0))      # the day's haggling, a sixth either way
			else:
				if pelts_have <= 0:
					pelts_have = 2      # the bare node's own trap line (no journey is bound)
				slot_rec["valley_pelts"] = pelts_have - 1
			_settle(sid, slot_rec, price_roll)
			if caravan_sim.slots.has(sid):
				var csl: Dictionary = caravan_sim.slots[sid] as Dictionary
				csl["enroute_trades"] = int(csl.get("enroute_trades", 0)) + 1
			var left := int(slot_rec["valley_pelts"])
			return {
				"ok": true,
				"audio_cue": "ui_coin_clink",
				"badge": ScreenWords.w("valley.road_encounters.sold_for", {"money": VoiceWords.money(price_roll)}),
				"detail": ScreenWords.w("valley.road_encounters.the_merchant_took_your_for_you", {"good_name": good_name, "money": VoiceWords.money(price_roll), "count": VoiceWords.count(left, "more", "more") if left > 0 else ScreenWords.w("valley.road_encounters.no_more"), "coin_cp": VoiceWords.money(int(slot_rec["coin_cp"]))}),
				"notice_line": ScreenWords.w("valley.road_encounters.you_sold_your_to_the_salt", {"good_name": good_name, "money": VoiceWords.money(price_roll)}),
				"sim_result": {
					"pelt_payout_cp": price_roll,
					"pelts_remaining": left,
					"coin_cp": int(slot_rec["coin_cp"]),
				},
			}

		"purchase_trade_rumour":
			var fee_cp := RUMOUR_PRICE_CP
			var cursor := int(slot_rec["rumour_cursor"])
			slot_rec["rumour_cursor"] = cursor + 1
			_settle(sid, slot_rec, -fee_cp)

			var contracts := rumour_sim.list_contracts()
			var rumour_headline := ""
			var rumour_archetype := "caravan_relief"
			var rumour_contract_id := 0
			var clue_snippet := ""
			if not contracts.is_empty():
				var picked: Dictionary = contracts[cursor % contracts.size()] as Dictionary
				rumour_contract_id = int(picked.get("contract_id", 0))
				rumour_headline = String(picked.get("title", picked.get("headline", ScreenWords.w("valley.road_encounters.road_rumour"))))
				rumour_archetype = String(picked.get("archetype", "caravan_relief"))
				var ccase := rumour_sim.get_case(rumour_contract_id)
				if ccase != null and not ccase.clues.is_empty():
					var c0: Dictionary = ccase.clues[cursor % ccase.clues.size()] as Dictionary
					clue_snippet = String(c0.get("title", ScreenWords.w("valley.road_encounters.waybill_lead")))
					var cid_str := String(c0.get("clue_id", ""))
					var sl_st := rumour_sim.get_slot_state(sid)
					var acc_ids: Array = sl_st.get("accepted_contract_ids", []) as Array
					if not (rumour_contract_id in acc_ids):
						rumour_sim.accept_contract(sid, rumour_contract_id)
					if cid_str != "":
						rumour_sim.investigate_clue(sid, rumour_contract_id, cid_str)
			else:
				var fallback_leads := [
					ScreenWords.w("valley.road_encounters.redmere_has_raised_its_toll_on"),
					ScreenWords.w("valley.road_encounters.the_timber_carts_are_late_and"),
					ScreenWords.w("valley.road_encounters.somebody_is_buying_up_grain_in"),
				]
				rumour_headline = fallback_leads[cursor % fallback_leads.size()]
				clue_snippet = ""

			var r_rec := {
				"seq": cursor + 1,
				"contract_id": rumour_contract_id,
				"archetype": rumour_archetype,
				"headline": rumour_headline,
				"clue": clue_snippet,
				"fee_cp": fee_cp,
			}
			(slot_rec["rumours_purchased"] as Array).append(r_rec)
			var news := _sentence(rumour_headline)
			if clue_snippet != "":
				news += ScreenWords.w("valley.road_encounters.ask_after_this", {"sentence": _sentence(clue_snippet)})
			_write_journal(sid, ScreenWords.w("valley.road_encounters.news_from_the_salt_road"), news)
			return {
				"ok": true,
				"audio_cue": "trader_hum",
				"badge": ScreenWords.w("valley.road_encounters.news", {"money": VoiceWords.money(fee_cp)}),
				"detail": ScreenWords.w("valley.road_encounters.you_paid_and_wrote_it_in_your", {"news": news, "money": VoiceWords.money(fee_cp)}),
				"notice_line": ScreenWords.w("valley.road_encounters.the_salt_merchants_news", {"news": news}),
				"sim_result": r_rec,
			}

		"inspect_caravan_manifest":
			var car := caravan_sim.get_caravan(cid)
			if car.is_empty():
				return {"ok": false, "error": "missing_slot_caravan"}
			slot_rec["manifest_audits"] = int(slot_rec["manifest_audits"]) + 1
			var cargo_arr: Array = car.get("cargo", []) as Array
			var parts: Array[String] = []
			for row_v: Variant in cargo_arr:
				if row_v is Dictionary:
					var rd := row_v as Dictionary
					parts.append("%d of %s" % [int(rd.get("qty", 0)), String(rd.get("good_id", "")).replace("_", " ")])
			var house := String(car.get("merchant_house", ScreenWords.w("valley.road_encounters.redmere_salt_factors")))
			var escort := int(car.get("escort_strength", 14))
			var route_m := int(car.get("total_distance_m", 420))
			var val_cp := int(car.get("cargo_value_cp", 0))
			var detail := ScreenWords.w("valley.road_encounters.the_carts_belong_to_bound_from", {"house": house, "origin_name": String(car.get("origin_name", ScreenWords.w("valley.road_encounters.belorgard"))), "destination_name": String(car.get("destination_name", ScreenWords.w("valley.road_encounters.redmere"))), "count": VoiceWords.count(escort, "guard"), "join": ", ".join(parts), "money": VoiceWords.money(val_cp)})
			return {
				"ok": true,
				"audio_cue": "page_turn",
				"badge": ScreenWords.w("valley.road_encounters.the_tally_read"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.road_encounters.you_read_the_caravans_tally_of", {"count": VoiceWords.count(cargo_arr.size(), "kind"), "money": VoiceWords.money(val_cp), "count2": VoiceWords.count(escort, "guard")}),
				"sim_result": {
					"caravan_id": cid,
					"merchant_house": house,
					"escort_strength": escort,
					"cargo_value_cp": val_cp,
					"cargo_count": cargo_arr.size(),
					"route_m": route_m,
				},
			}
		_:
			return {"ok": false, "error": "unknown_salt_caravan_action:" + act_id}


func _exec_road_patrol_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if ValleyRankVerbs.is_rank_choice(act_id):   # P5: the watch's rank verbs (volunteer, paid shift)
		return _exec_rank_verb(sid, act_id)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _exec_road_patrol_action:1615")
	var comp_id := int(slot_rec.get("company_id", 0))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _exec_road_patrol_action:1616")
	match act_id:
		"predator_threat_report":
			slot_rec["threat_reports"] = int(slot_rec["threat_reports"]) + 1
			var bstate := wildlife_sim.get_biome_state("temperate_woodland")
			var ambush := wildlife_sim.compute_ambush_profile("temperate_woodland")
			var wolves := int(bstate.get("predator_pop", 0)) / 1000
			var prey := int(bstate.get("herbivore_pop", 0)) / 1000
			var raid_pct := int(bstate.get("road_raid_pressure", 0)) / 1000
			var amb_pct := int(ambush.get("ambush_odds_milli", 0)) / 10
			var risk_band := ScreenWords.w("valley.road_encounters.high") if raid_pct >= 55 else (ScreenWords.w("valley.road_encounters.moderate") if raid_pct >= 25 else "LOW")
			var risk_said := "high" if raid_pct >= 55 else ("middling" if raid_pct >= 25 else "low")
			var detail := ScreenWords.w("valley.road_encounters.the_roads_danger_is_and_of_game", {"risk_said": risk_said, "count": VoiceWords.count(wolves, ScreenWords.w("valley.road_encounters.dire_wolf"), ScreenWords.w("valley.road_encounters.dire_wolves")), "count2": VoiceWords.count(prey, "head", "head"), "raid_pct": raid_pct})
			return {
				"ok": true,
				"audio_cue": "ui_notice_chime",
				"badge": ScreenWords.w("valley.road_encounters.danger", {"risk_said": risk_said}),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.road_encounters.the_road_watch_says_the_danger", {"risk_said": risk_said, "count": VoiceWords.count(wolves, "wolf", "wolves")}),
				"sim_result": {
					"risk_band": risk_band,
					"predator_heads": wolves,
					"herbivore_heads": prey,
					"raid_pressure_pct": raid_pct,
					"ambush_odds_pct": amb_pct,
				},
			}

		"claim_bounty_stipend":
			var stipend_cp := 0
			var heads := 0
			var fights := 0
			var pay_res: Dictionary = {}
			if _real(sid):
				# The bounty is for deeds: the road fights this slot has won since the watch last paid (WildEncounterLog).
				var log := WildEncounterLog.of(_session)
				var due := log.bounty_due(sid)
				fights = due.size()
				for e: Dictionary in due:
					heads += clampi(int(e.get("count", 1)), 1, BOUNTY_HEADS_MAX)
				stipend_cp = heads * BOUNTY_PER_HEAD_CP
				log.bounty_settle(sid)
			elif comp_id != 0 and mercenary_sim.companies.has(comp_id):
				var comp: Dictionary = mercenary_sim.companies[comp_id] as Dictionary
				if int(comp.get("pending_retainer_cp", 0)) <= 0:
					comp["pending_retainer_cp"] = 45
				pay_res = mercenary_sim.pay_and_collect(sid, comp_id, "collect_retainer")
				if bool(pay_res.get("ok", false)):
					stipend_cp = int(pay_res.get("retainer_collected_cp", 45))
			if stipend_cp <= 0:
				stipend_cp = 45
			# Record road-clearance predator den pressure reduction in WildlifeEcologySim (per-slot ledger updated!)
			var cull_res := wildlife_sim.cull_predator_den(sid, "temperate_woodland", 1)
			slot_rec["bounty_stipends_claimed"] = int(slot_rec["bounty_stipends_claimed"]) + 1
			slot_rec["total_bounty_cp"] = int(slot_rec["total_bounty_cp"]) + stipend_cp
			_settle(sid, slot_rec, stipend_cp)
			var detail := ScreenWords.w("valley.road_encounters.the_watch_paid_you_for_clearing", {"money": VoiceWords.money(stipend_cp), "count": " (%s, %s)" % [VoiceWords.count(fights, "fight"), VoiceWords.count(heads, "head")] if fights > 0 else "", "coin_cp": VoiceWords.money(int(slot_rec["coin_cp"]))})
			return {
				"ok": true,
				"audio_cue": "ui_coin_clink",
				"badge": ScreenWords.w("valley.road_encounters.bounty_paid", {"money": VoiceWords.money(stipend_cp)}),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.road_encounters.the_road_watch_paid_you_for", {"money": VoiceWords.money(stipend_cp)}),
				"sim_result": {
					"stipend_cp": stipend_cp,
					"mercenary_pay": pay_res,
					"wildlife_cull": cull_res,
				},
			}

		"log_poaching_sighting":
			var s_idx := int(slot_rec["sightings_logged"]) + 1
			slot_rec["sightings_logged"] = s_idx
			var spoor := wildlife_sim.spawn_spoor_trail(sid, "temperate_woodland", "dire_wolf_pack", "claw_bark", {
				"heading_deg": (110 + s_idx * 41) % 360,
				"freshness_milli": 940,
			})
			# Boost road patrol safety on slot's caravan route edge
			var safety_after := 72
			var cid := int(slot_rec.get("caravan_id", 0))
			if caravan_sim.caravans.has(cid):
				var car: Dictionary = caravan_sim.caravans[cid] as Dictionary
				var edges: Array = car.get("route_edges", []) as Array
				if not edges.is_empty():
					var ek := String(edges[0])
					if caravan_sim.road_edges.has(ek):
						var re: Dictionary = caravan_sim.road_edges[ek] as Dictionary
						safety_after = clampi(int(re.get("patrol_safety", 60)) + 6, 0, 100)
						re["patrol_safety"] = safety_after
			var detail := ScreenWords.w("valley.road_encounters.the_watch_wrote_down_what_you", {"s_idx": s_idx})
			return {
				"ok": true,
				"audio_cue": "step_stone_1",
				"badge": ScreenWords.w("valley.road_encounters.sighting_reported"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.road_encounters.you_told_the_road_watch_what"),
				"sim_result": {
					"sighting_seq": s_idx,
					"spoor": spoor,
					"patrol_safety": safety_after,
				},
			}

		"escort_rally_check":
			slot_rec["rally_checks"] = int(slot_rec["rally_checks"]) + 1
			var morale_bp := 8200
			var headcount := 12
			var rations := 200
			if comp_id != 0 and mercenary_sim.companies.has(comp_id):
				var comp: Dictionary = mercenary_sim.companies[comp_id] as Dictionary
				comp["morale_bp"] = clampi(int(comp.get("morale_bp", 7800)) + 350, 0, MercenaryCompanySim.MAX_MORALE_BP)
				morale_bp = int(comp["morale_bp"])
				headcount = int(comp.get("headcount", 12))
				rations = int(comp.get("rations_units", 200))
			var cid := int(slot_rec.get("caravan_id", 0))
			var escort_after := 16
			if caravan_sim.caravans.has(cid):
				var car: Dictionary = caravan_sim.caravans[cid] as Dictionary
				car["escort_strength"] = int(car.get("escort_strength", 14)) + 2
				escort_after = int(car["escort_strength"])
			var detail := ScreenWords.w("valley.road_encounters.you_had_a_word_with_each_of", {"count": VoiceWords.count(headcount, "watchman", "watchmen")})
			return {
				"ok": true,
				"audio_cue": "clang_metal",
				"badge": ScreenWords.w("valley.road_encounters.spirits_lifted"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.road_encounters.your_word_lifted_the_road"),
				"sim_result": {
					"company_id": comp_id,
					"headcount": headcount,
					"morale_bp": morale_bp,
					"rations_units": rations,
					"escort_strength": escort_after,
				},
			}
		_:
			return {"ok": false, "error": "unknown_road_patrol_action:" + act_id}


## P5: a rank verb chosen on the card (ValleyRankVerbs, data/progression/rank_privileges.json). A refusal shows its
## reason (the rank it needs) on the card.
func _exec_rank_verb(sid: int, act_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rv := ValleyRankVerbs.of(_session) if _session != null else null
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _exec_rank_verb:1758")
	if rv == null:
		return {"ok": false, "error": "no_session"}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _exec_rank_verb:1760")
	return rv.perform(act_id, sid, _seen_minute())      # perform_encounter_action speaks a refusal's reason_text on the card


func _exec_minstrel_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var active_sid := _session.active_settlement_id if _session != null else 1001
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _exec_minstrel_action:1765")
	var active_name := _session.settlement_name() if _session != null else ScreenWords.w("valley.wilderness_sites.belorgard")
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _exec_minstrel_action:1766")
	var cur_tick := 1440
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _exec_minstrel_action:1767")
	if _session != null and _session.chronicle != null and _session.chronicle.has_method(&"get_tick"):
		cur_tick = maxi(1440, int(_session.chronicle.call(&"get_tick")))

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _exec_minstrel_action:1770")
	match act_id:
		"request_ballad":
			var chronicle_obj: Object = _session.chronicle if _session != null else null
			var fest_res := festival_sim.sync_season_from_tick(cur_tick, active_sid, active_name, chronicle_obj)
			var fest: Dictionary = fest_res.get("festival", {}) as Dictionary
			var fest_name := String(fest.get("festival_name", ScreenWords.w("valley.road_encounters.hearthfolk_road_fair")))
			var season_name := String(fest.get("season", festival_sim.current_season))
			slot_rec["ballads_heard"] = int(slot_rec["ballads_heard"]) + 1
			slot_rec["morale_points"] = mini(100, int(slot_rec["morale_points"]) + 6)
			var music_res := _trigger_minstrel_music(sid, AdaptiveMusicDirector.STATE_TAVERN_HEARTH, "road_minstrel_ballad")
			slot_rec["last_music_mood"] = String(music_res.get("mood", String(AdaptiveMusicDirector.STATE_TAVERN_HEARTH)))
			var detail := ScreenWords.w("valley.road_encounters.a_lute_air_for_in_the_the_road", {"fest_name": fest_name, "season_name": season_name.to_lower()})
			return {
				"ok": true,
				"audio_cue": "cheer",
				"badge": ScreenWords.w("valley.road_encounters.a_ballad"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.road_encounters.the_minstrel_played_you_a", {"fest_name": fest_name}),
				"music_receipt": music_res,
				"sim_result": {
					"festival": fest,
					"ballads_heard": int(slot_rec["ballads_heard"]),
					"morale_points": int(slot_rec["morale_points"]),
				},
			}

		"commission_chronicle_verse":
			var cursor := int(slot_rec["ballad_cursor"])
			slot_rec["ballad_cursor"] = cursor + 1
			var subj: String = BALLAD_SUBJECT_CYCLE[cursor % BALLAD_SUBJECT_CYCLE.size()]
			# Sync slot coin into festival_sim so commission never fails on coin drift
			if festival_sim.slots.has(sid):
				var fsl: Dictionary = festival_sim.slots[sid] as Dictionary
				fsl["coin_cp"] = maxi(int(fsl.get("coin_cp", 0)), 100)
			var chronicle_obj: Object = _session.chronicle if _session != null else null
			var b_res := festival_sim.commission_ballad(sid, subj, {
				"settlement_id": active_sid,
				"settlement_name": active_name,
				"fee_cp": VERSE_PRICE_CP,
			}, chronicle_obj)
			if not bool(b_res.get("ok", false)):
				return b_res
			var ballad: Dictionary = b_res.get("ballad", {}) as Dictionary
			var b_title := String(ballad.get("title", ScreenWords.w("valley.road_encounters.ballad_of", {"active_name": active_name})))
			var stanzas: Array = ballad.get("stanzas", []) as Array
			var first_line := ""
			if not stanzas.is_empty() and stanzas[0] is Array and not (stanzas[0] as Array).is_empty():
				first_line = String((stanzas[0] as Array)[0])
			slot_rec["verses_commissioned"] = int(slot_rec["verses_commissioned"]) + 1
			_settle(sid, slot_rec, -VERSE_PRICE_CP)
			_write_journal(sid, b_title, " / ".join(stanzas[0] as Array) if first_line != "" else b_title)
			slot_rec["morale_points"] = mini(100, int(slot_rec["morale_points"]) + 10)
			(slot_rec["journal_notes"] as Array).append(ScreenWords.w("valley.road_encounters.verse", {"b_title": b_title}))
			var music_res := _trigger_minstrel_music(sid, AdaptiveMusicDirector.STATE_VICTORY_FLOURISH, "road_minstrel_verse")
			slot_rec["last_music_mood"] = String(music_res.get("mood", String(AdaptiveMusicDirector.STATE_VICTORY_FLOURISH)))
			var detail := ScreenWords.w("valley.road_encounters.for", {"b_title": b_title, "count": VoiceWords.count(stanzas.size(), "verse"), "money": VoiceWords.money(VERSE_PRICE_CP), "first_line": first_line})
			return {
				"ok": true,
				"audio_cue": "ui_level_unlock",
				"badge": ScreenWords.w("valley.road_encounters.a_verse_of_your_own"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.road_encounters.you_paid_the_minstrel_for_about", {"money": VoiceWords.money(VERSE_PRICE_CP), "b_title": b_title, "count": VoiceWords.count(stanzas.size(), "verse")}),
				"music_receipt": music_res,
				"sim_result": {
					"ballad_id": int(ballad.get("ballad_id", 0)),
					"title": b_title,
					"subject_kind": subj,
					"stanza_count": stanzas.size(),
					"first_line": first_line,
					"chronicle_bound": bool(ballad.get("chronicle_bound", false)),
				},
			}

		"share_road_tale":
			var idx := int(slot_rec["road_tales_shared"])
			slot_rec["road_tales_shared"] = idx + 1
			var tale: Dictionary = ScreenWords.said(ROAD_TALES[idx % ROAD_TALES.size()]) as Dictionary
			var morale_gain := int(tale["morale_gain"])
			slot_rec["morale_points"] = mini(100, int(slot_rec["morale_points"]) + morale_gain)
			var note_line := "%s — %s" % [String(tale["title"]), String(tale["note"])]
			(slot_rec["journal_notes"] as Array).append(note_line)
			_write_journal(sid, String(tale["title"]), String(tale["note"]))
			if festival_sim.slots.has(sid):
				var fsl: Dictionary = festival_sim.slots[sid] as Dictionary
				fsl["renown"] = int(fsl.get("renown", 20)) + 4

			# Safely record a codex discovery entry for this slot when WorldHudOrchestrator is mounted
			var codex_entry_id := ""
			if _orchestrator != null and is_instance_valid(_orchestrator):
				var cm := _orchestrator.ensure_codex_model()
				if cm != null:
					cm.register_slot(sid)
					var almanac_ids := cm.get_chapter_entry_ids("almanac")
					if not almanac_ids.is_empty():
						codex_entry_id = String(almanac_ids[idx % almanac_ids.size()])
						cm.discover_entry(sid, codex_entry_id)

			var detail := ScreenWords.w("valley.road_encounters.you_traded_tales_it_is_in_your", {"title": String(tale["title"])})
			return {
				"ok": true,
				"audio_cue": "page_turn",
				"badge": ScreenWords.w("valley.road_encounters.a_tale_traded"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.road_encounters.you_traded_a_tale_with_the", {"title": String(tale["title"])}),
				"sim_result": {
					"tale_id": String(tale["id"]),
					"title": String(tale["title"]),
					"note": String(tale["note"]),
					"morale_gain": morale_gain,
					"morale_points": int(slot_rec["morale_points"]),
					"codex_entry_id": codex_entry_id,
				},
			}
		_:
			return {"ok": false, "error": "unknown_minstrel_action:" + act_id}


func _trigger_minstrel_music(slot_id: int, mood: StringName, reason: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var was_muted := AudioServer.is_bus_mute(0)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _trigger_minstrel_music:1889")
	var out := {
		"ok": false,
		"mood": String(mood),
		"applied": false,
		"reason": reason,
	}
	# Only apply live AdaptiveMusicDirector mood swell for the local listener slot so Slot 1 never hijacks Slot 0's audio.
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _trigger_minstrel_music:1896")
	if slot_id == default_slot and _orchestrator != null and is_instance_valid(_orchestrator):
		var fade_s := 0.0 if DisplayServer.get_name() == "headless" else 0.8
		var m_res := _orchestrator.set_music_mood(mood, fade_s, reason, false)
		out["ok"] = bool(m_res.get("ok", false))
		out["applied"] = bool(m_res.get("ok", false))
		out["director_result"] = m_res
		out["current_mood"] = String(_orchestrator.current_music_mood())
	else:
		out["ok"] = true
		out["applied"] = false
		out["current_mood"] = String(mood)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _trigger_minstrel_music:1907")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _trigger_minstrel_music:1909")
	_last_music_transition = out.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _trigger_minstrel_music:1910")
	return out


func _dispatch_encounter_audio(slot_id: int, cue_id: String, caption_text: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var was_muted := AudioServer.is_bus_mute(0)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_audio:1915")
	var receipt: Dictionary = {"ok": false, "cue": cue_id, "source": "none"}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_audio:1916")
	if _sound_bank != null and is_instance_valid(_sound_bank):
		receipt = _sound_bank.play_ui(
			StringName(cue_id),
			world_seed + 500 + _total_actions,
			slot_id,
			SoundBank.BUS_SFX,
			0.0,
			1.0,
			caption_text
		)
	elif _audio_bridge != null and is_instance_valid(_audio_bridge):
		receipt = _audio_bridge.on_ui_event(&"notice", slot_id)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_audio:1928")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_audio:1930")
	return receipt


func _dispatch_encounter_notice(slot_id: int, encounter_id: String, notice_line: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _session == null or _session.notice_feed == null:
		return {"ok": false, "reason": "no_notice_feed"}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_notice:1936")
	var nf := _session.notice_feed
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_notice:1937")
	if not nf.has_slot(slot_id):
		nf.register_slot(slot_id)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_notice:1939")
	var cur_tick := 1440
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_notice:1940")
	if _session.chronicle != null and _session.chronicle.has_method(&"get_tick"):
		cur_tick = int(_session.chronicle.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_notice:1942")
	var nf_st := nf._get_slot_state(slot_id)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_notice:1943")
	var last_toast_ms := int(nf_st.get("last_toast_ms", 0))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_notice:1944")
	var notice_ms := maxi(cur_tick * 1000 + _total_actions * 5000 + 4000, last_toast_ms + nf.toast_min_interval_ms + 500)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_notice:1945")
	var res := nf.push_event(slot_id, "TechniqueLearned", {
		"event_id": (16 << 56) | _total_actions,
		"tick": cur_tick,
		"now_ms": notice_ms,
		"settlement_id": _session.active_settlement_id,
		"player_settlement_id": _session.active_settlement_id,
		"in_settlement": true,
		"is_actor": true,
		"toast_when_override": true,
		"encounter_id": encounter_id,
		"text": notice_line,
	})
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_notice:1957")
	if slot_id == default_slot and _orchestrator != null and _orchestrator.notice_toast_bar != null:
		_orchestrator.notice_toast_bar.poll(notice_ms)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _dispatch_encounter_notice:1959")
	return res


# ==============================================================================
# Upright UiSkin Encounter Overlay (CanvasLayer — Strictly Upright & Unclipped)
# ==============================================================================

func is_modal_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _modal_open and _presenter != null and is_instance_valid(_presenter) and _presenter.is_open()


func active_encounter_id() -> String:
	var zzt := Time.get_ticks_usec()
	return _active_encounter_id if is_modal_open() else ""


func active_slot_id() -> int:
	var zzt := Time.get_ticks_usec()
	return _active_slot_id


func open_encounter(encounter_id: String, slot_id: int = -1, skin_override: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var enc_id := encounter_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:1980")
	if not _by_id.has(enc_id):
		return {"ok": false, "error": "unknown_encounter:" + encounter_id}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:1982")
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:1983")
	register_slot(sid)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:1984")
	_ensure_modal_built()

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:1986")
	if skin_override.strip_edges() != "":
		_modal_skin_id = skin_override.strip_edges().to_lower()
	elif _session != null:
		var cult := _session.settlement_culture(_session.active_settlement_id)
		if cult != "":
			_modal_skin_id = cult

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:1993")
	_active_encounter_id = enc_id
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:1994")
	_active_slot_id = sid
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:1995")
	_modal_open = true
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:1996")
	_refresh_modal()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:1997")
	if not is_modal_open():
		_modal_open = false
		_active_encounter_id = ""
		return {"ok": false, "error": "interaction_card_blocked"}

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:2002")
	var open_audio := _dispatch_encounter_audio(sid, "ui_panel_open", "")
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:2003")
	encounter_opened.emit(sid, enc_id)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd open_encounter:2004")
	return {
		"ok": true,
		"encounter_id": enc_id,
		"slot_id": sid,
		"title": String((_by_id[enc_id] as Dictionary)["title"]),
		"audio_receipt": open_audio,
	}


func close_encounter(play_foley: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prev_id := _active_encounter_id
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd close_encounter:2015")
	var prev_slot := _active_slot_id
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd close_encounter:2016")
	if not _modal_open:
		return {"ok": true, "was_open": false}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd close_encounter:2018")
	_modal_open = false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd close_encounter:2019")
	_active_encounter_id = ""
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd close_encounter:2020")
	if _presenter != null and is_instance_valid(_presenter):
		_presenter.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd close_encounter:2022")
	if play_foley:
		_dispatch_encounter_audio(prev_slot, "ui_panel_close", "")
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd close_encounter:2024")
	encounter_closed.emit(prev_slot, prev_id)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd close_encounter:2025")
	return {"ok": true, "was_open": true, "encounter_id": prev_id, "slot_id": prev_slot}


func get_modal_rect() -> Rect2:
	var zzt := Time.get_ticks_usec()
	if _presenter == null or not is_instance_valid(_presenter):
		return Rect2()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd get_modal_rect:2031")
	return _presenter.rect()


func get_action_button(index: int) -> Button:
	var zzt := Time.get_ticks_usec()
	if _presenter == null or not is_instance_valid(_presenter) or not is_modal_open():
		return null
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd get_action_button:2037")
	return _presenter.choice_button_at(index)


func is_modal_upright() -> bool:
	var zzt := Time.get_ticks_usec()
	if _presenter == null or not is_instance_valid(_presenter):
		return true
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd is_modal_upright:2043")
	return _presenter.is_upright()


static func _subtree_upright(node: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _subtree_upright:2049")
	for ch in node.get_children():
		if not _subtree_upright(ch):
			return false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _subtree_upright:2052")
	return true


## Reflows the encounter overlay explicitly for a target viewport size (used on resize & layout tests).
## Where the card sits on a viewport of `vs` pixels, in that viewport's pixels. The card is laid out on the
## 900-du-high UI canvas (docked right, inside the safe margin), so this is its canvas rect at that viewport's scale.
func apply_layout_for_size(vs: Vector2) -> Rect2:
	var zzt := Time.get_ticks_usec()
	_ensure_modal_built()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd apply_layout_for_size:2060")
	var du := get_modal_rect()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd apply_layout_for_size:2061")
	if du.size == Vector2.ZERO or vs.y <= 0.0:
		return du
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd apply_layout_for_size:2063")
	var px_per_du := vs.y / 900.0
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd apply_layout_for_size:2064")
	var canvas_w := vs.x / px_per_du
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd apply_layout_for_size:2065")
	var pos := Vector2(canvas_w - 32.0 - du.size.x, (900.0 - du.size.y) * 0.5)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd apply_layout_for_size:2066")
	return Rect2(pos * px_per_du, du.size * px_per_du)


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if not is_modal_open():
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _unhandled_input:2072")
	var want_close := (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
		or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause")) \
		or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel"))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _unhandled_input:2075")
	if want_close:
		close_encounter(true)
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _ensure_modal_built() -> void:
	var zzt := Time.get_ticks_usec()
	if _presenter != null and is_instance_valid(_presenter):
		_presenter.bind(_orchestrator, _active_slot_id)
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_modal_built:2086")
	_presenter = InteractionCardPresenter.new()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_modal_built:2087")
	_presenter.name = "ModalCardPresenter"
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_modal_built:2088")
	add_child(_presenter)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_modal_built:2089")
	_presenter.bind(_orchestrator, _active_slot_id)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_modal_built:2090")
	_presenter.choice_selected.connect(_on_card_choice)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _ensure_modal_built:2091")
	_presenter.dismissed.connect(func() -> void: close_encounter(true))


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not is_modal_open() or not _by_id.has(_active_encounter_id):
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _on_card_choice:2097")
	perform_encounter_action(_active_encounter_id, choice_id, _active_slot_id)


func _on_viewport_resized() -> void:
	var zzt := Time.get_ticks_usec()
	pass   # the card's window lays itself out for the viewport


## Kept for callers; the shared card takes its look from its realm material.
func _apply_modal_theme(_size_override: Vector2 = Vector2.ZERO) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func _build_telemetry_tiles(encounter_id: String, slot_id: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var slot_rec := register_slot(slot_id)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_telemetry_tiles:2111")
	var counts: Dictionary = slot_rec["action_counts"] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _build_telemetry_tiles:2112")
	match encounter_id:
		"salt_caravan":
			var cid := int(slot_rec.get("caravan_id", 0))
			var car := caravan_sim.get_caravan(cid)
			var salt_left := 0
			for rv: Variant in (car.get("cargo", []) as Array):
				if rv is Dictionary and String((rv as Dictionary).get("good_id", "")) == "salt":
					salt_left = int((rv as Dictionary).get("qty", 0))
			var house := String(car.get("merchant_house", ScreenWords.w("valley.road_encounters.redmere_salt_factors")))
			return [
				{"k": ScreenWords.w("valley.road_encounters.the_house"), "v": ScreenWords.w("valley.road_encounters.with", {"house": house, "escort_strength": VoiceWords.count(int(car.get("escort_strength", 14)), "guard")})},
				{"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": VoiceWords.money(int(slot_rec["coin_cp"]))},
				{"k": ScreenWords.w("valley.road_encounters.you_carry"), "v": ScreenWords.w("valley.road_encounters.of_salt", {"salt_provisions": VoiceWords.count(int(slot_rec["salt_provisions"]), "measure"), "valley_pelts": VoiceWords.count(int(slot_rec["valley_pelts"]), "hide")})},
				{"k": ScreenWords.w("valley.road_encounters.on_the_wagons"), "v": ScreenWords.w("valley.road_encounters.of_salt_the_whole_load_is_worth", {"count": VoiceWords.count(salt_left, "measure"), "cargo_value_cp": VoiceWords.money(int(car.get("cargo_value_cp", 0)))})},
			]

		"road_patrol":
			var bstate := wildlife_sim.get_biome_state("temperate_woodland")
			var comp := mercenary_sim.get_company(int(slot_rec.get("company_id", 0)))
			var wolves := int(bstate.get("predator_pop", 0)) / 1000
			var raid_pct := int(bstate.get("road_raid_pressure", 0)) / 1000
			return [
				{"k": ScreenWords.w("valley.activity_stations.the_road"), "v": ScreenWords.w("valley.road_encounters.about_in_a_hundred_meet_them", {"count": VoiceWords.count(wolves, "wolf", "wolves"), "raid_pct": raid_pct})},
				{"k": ScreenWords.w("valley.road_encounters.the_watch"), "v": ScreenWords.w("valley.road_encounters.on_the_road", {"headcount": int(comp.get("headcount", 12)), "morale_bp": ScreenWords.w("valley.road_encounters.in_good_heart") if int(comp.get("morale_bp", 7800)) >= 6000 else ScreenWords.w("valley.road_encounters.low_in_spirit")})},
				{"k": ScreenWords.w("valley.road_encounters.your_bounty"), "v": _bounty_words(slot_id, slot_rec)},
				{"k": ScreenWords.w("valley.road_encounters.you_told_them"), "v": VoiceWords.count(int(slot_rec["sightings_logged"]), "sighting")},
			]

		_:
			return [
				{"k": ScreenWords.w("valley.road_encounters.the_season"), "v": String(festival_sim.current_season).capitalize()},
				{"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": VoiceWords.money(int(slot_rec["coin_cp"]))},
				{"k": ScreenWords.w("valley.road_encounters.you_heard"), "v": VoiceWords.count(int(slot_rec["ballads_heard"]), "ballad")},
				{"k": ScreenWords.w("valley.road_encounters.about_you"), "v": VoiceWords.count(int(slot_rec["verses_commissioned"]), "verse")},
				{"k": ScreenWords.w("valley.road_encounters.tales"), "v": ScreenWords.w("valley.road_encounters.traded", {"road_tales_shared": int(slot_rec["road_tales_shared"])})},
			]


## What the watch owes the slot now, on its card.
func _bounty_words(sid: int, slot_rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if not _real(sid):
		return ScreenWords.w("valley.road_encounters.so_far", {"total_bounty_cp": VoiceWords.money(int(slot_rec["total_bounty_cp"]))})
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _bounty_words:2154")
	var n := WildEncounterLog.of(_session).bounty_due(sid).size()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _bounty_words:2155")
	return ScreenWords.w("valley.road_encounters.won_on_the_road_not_yet_paid", {"count": VoiceWords.count(n, "fight")}) if n > 0 else ScreenWords.w("valley.road_encounters.nothing_owed")


## What a choice costs now, before its hint; "" when it names no price.
func _price_words(act_id: String, sid: int, slot_rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	match act_id:
		"buy_salt_provisions":
			_ensure_slot_caravan_salt_stock(int(slot_rec.get("caravan_id", 0)))
			return VoiceWords.money(_salt_price(sid, int(slot_rec.get("caravan_id", 0)))) + ". "
		"purchase_trade_rumour":
			return VoiceWords.money(RUMOUR_PRICE_CP) + ". "
		"commission_chronicle_verse":
			return VoiceWords.money(VERSE_PRICE_CP) + ". "
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _price_words:2168")
	return ""


func _refresh_modal() -> void:
	var zzt := Time.get_ticks_usec()
	if not _modal_open or not _by_id.has(_active_encounter_id):
		return
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2174")
	_ensure_modal_built()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2175")
	var spec: Dictionary = _by_id[_active_encounter_id] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2176")
	var slot_rec := register_slot(_active_slot_id)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2177")
	_read_real(_active_slot_id, slot_rec)

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2179")
	var facts: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2180")
	for td: Dictionary in _build_telemetry_tiles(_active_encounter_id, _active_slot_id):
		facts.append({"k": _card_words(String(td["k"])), "v": _card_value(String(td["v"]))})

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2183")
	var choices: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2184")
	for ad_v: Variant in (spec.get("actions", []) as Array):
		var ad: Dictionary = ad_v as Dictionary
		var a_id := String(ad.get("id", ""))
		var no := _action_refusal(_active_slot_id, slot_rec, a_id)
		choices.append({"id": a_id, "text": _choice_words(String(ad.get("label", ""))), "enabled": no.is_empty(),
			"hint": String(no["reason_text"]) if not no.is_empty() else _price_words(a_id, _active_slot_id, slot_rec) + String(ad.get("hint", ""))})
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2190")
	if _session != null:   # P5: rank verbs used here
		choices.append_array(ValleyRankVerbs.of(_session).choices_for("encounter:" + _active_encounter_id, _active_slot_id, _seen_minute()))

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2193")
	var notice: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2194")
	var last_badge := String((slot_rec["last_badge_by_encounter"] as Dictionary).get(_active_encounter_id, ""))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2195")
	if last_badge != "":
		notice = {"title": _card_words(last_badge), "text": String((slot_rec["last_summary_by_encounter"] as Dictionary).get(_active_encounter_id, ""))}

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2198")
	var place := _session.settlement_name() if _session != null else ""
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2199")
	_presenter.present({
		"title": String(spec["title"]),
		"subtitle": (ScreenWords.w("valley.road_encounters.the_valley_road", {"place": place})) if place != "" else String(spec["sim_label"]),
		"body": String(spec["motto"]),
		"facts": facts,
		"notice": notice,
		"choices": choices,
		"show_hints": true,
		"realm_material": "forge_iron",
		"text_scale": _text_scale,
	})
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _refresh_modal:2210")
	_modal_layer = _presenter.card()


## "1. Execute Perfect Parry & Counter" -> "Execute Perfect Parry & Counter": the card has no number keys.
static func _choice_words(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var re := RegEx.create_from_string("^\\s*\\d+[.)]\\s*")
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _choice_words:2216")
	return re.sub(text, "")


## A headline as a sentence: one full stop at its end.
static func _sentence(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := text.strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _sentence:2222")
	return t if t == "" or t.right(1) in [".", "?", "!", "\""] else t + "."


## A value as a player reads it: glyph tokens ("[triangle_up]") and a leading empty bracket dropped.
static func _card_value(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var re := RegEx.create_from_string("\\s*\\[[a-z0-9_]+\\]")
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _card_value:2228")
	var t := re.sub(text, "", true).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _card_value:2229")
	return t.replace(ScreenWords.w("valley.activity_stations.stam"), ScreenWords.w("valley.activity_stations.stamina"))


## "PERFECT PARRIES / RIPOSTES" -> "Perfect parries / ripostes": the card sets its labels in small capitals itself.
static func _card_words(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := text.strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _card_words:2235")
	if t == "" or t != t.to_upper():
		return t
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _card_words:2237")
	t = t.to_lower()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _card_words:2238")
	return t.left(1).to_upper() + t.substr(1)


# ==============================================================================
# Lossless JSON-Safe $i64 Persistence (ZERO var_to_bytes / store_var)
# ==============================================================================

static func _decode_state_tree(v: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	if v == null or v is bool or v is String or v is int:
		return v
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _decode_state_tree:2248")
	if v is StringName:
		return String(v)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _decode_state_tree:2250")
	if v is float:
		var fv := float(v)
		if is_finite(fv) and fv == floor(fv) and absf(fv) <= float(RealmRng.MAX_JSON_SAFE_INT):
			return int(fv)
		return fv
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _decode_state_tree:2255")
	if v is Array:
		var out_a: Array = []
		for item: Variant in (v as Array):
			out_a.append(_decode_state_tree(item))
		return out_a
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _decode_state_tree:2260")
	if v is Dictionary:
		var d: Dictionary = v as Dictionary
		if d.size() == 1 and d.has(RealmRng.I64_TAG) and d[RealmRng.I64_TAG] is String:
			var parsed := RealmRng.from_hex64(String(d[RealmRng.I64_TAG]), true)
			if bool(parsed.get("ok", false)):
				return int(parsed["value"])
		var out_d: Dictionary = {}
		for k: Variant in d.keys():
			out_d[String(k)] = _decode_state_tree(d[k])
		return out_d
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd _decode_state_tree:2270")
	return v


func export_state_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd export_state_dict:2275")
	var slots_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd export_state_dict:2276")
	var sids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd export_state_dict:2277")
	for k: Variant in _slot_states.keys():
		sids.append(int(k))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd export_state_dict:2279")
	sids.sort()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd export_state_dict:2280")
	for sid: int in sids:
		var sr := (_slot_states[sid] as Dictionary).duplicate(true)
		slots_out[str(sid)] = sr

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd export_state_dict:2284")
	var raw_state := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"state_tag_i64": ENCOUNTER_STATE_TAG | _total_actions,
		"total_actions": _total_actions,
		"patrol_elapsed_ms": _patrol_elapsed_ms,
		"chronicle_synced": _chronicle_synced,
		"slots": slots_out,
		"sub_sims": {
			"caravan": caravan_sim.export_state_dict(true),
			"rumour": rumour_sim.export_state_dict(true),
			"wildlife": RealmRng.plain(wildlife_sim.export_state_dict()),
			"mercenary": mercenary_sim.export_state_dict(true),
			"festival": festival_sim.export_state_dict(true),
		},
	}
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd export_state_dict:2301")
	var encoded: Variant = RealmRng.encode_json_safe(raw_state, true)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd export_state_dict:2302")
	if encoded is Dictionary:
		return encoded as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd export_state_dict:2304")
	return {}


func import_state_dict(state: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if not (state is Dictionary) or state.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2310")
	var decoded_v: Variant = _decode_state_tree(state)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2311")
	if not (decoded_v is Dictionary):
		return false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2313")
	var root_d: Dictionary = decoded_v as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2314")
	if String(root_d.get("format", "")) != SCHEMA_FORMAT:
		return false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2316")
	if int(root_d.get("schema_version", -1)) != SCHEMA_VERSION:
		return false

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2319")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2320")
	var subs: Variant = root_d.get("sub_sims", {})
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2321")
	if not (subs is Dictionary):
		return false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2323")
	var smap: Dictionary = subs as Dictionary

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2325")
	if smap.get("caravan") is Dictionary:
		var rc := caravan_sim.import_state_dict(smap["caravan"], true)
		if not bool(rc.get("ok", false)):
			return false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2329")
	if smap.get("rumour") is Dictionary:
		var rr := rumour_sim.import_state_dict(smap["rumour"], true)
		if not bool(rr.get("ok", false)):
			return false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2333")
	if smap.get("wildlife") is Dictionary:
		var wild_enc: Variant = RealmRng.encode_json_safe(smap["wildlife"], true)
		if wild_enc is Dictionary:
			wildlife_sim.import_state_dict(wild_enc as Dictionary)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2337")
	if smap.get("mercenary") is Dictionary:
		var rm := mercenary_sim.import_state_dict(smap["mercenary"], true)
		if not bool(rm.get("ok", false)):
			return false
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2341")
	if smap.get("festival") is Dictionary:
		var rf := festival_sim.import_state_dict(smap["festival"], true)
		if not bool(rf.get("ok", false)):
			return false

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2346")
	world_seed = int(root_d.get("world_seed", world_seed))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2347")
	_total_actions = int(root_d.get("total_actions", 0))
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2348")
	_patrol_elapsed_ms = posmod(int(root_d.get("patrol_elapsed_ms", 4000)), PATROL_CYCLE_MS)
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2349")
	_chronicle_synced = bool(root_d.get("chronicle_synced", false))

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2351")
	_slot_states.clear()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2352")
	var slots_in: Variant = root_d.get("slots", {})
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2353")
	if slots_in is Dictionary:
		for ks: Variant in (slots_in as Dictionary).keys():
			var kstr := String(ks).strip_edges()
			if not kstr.is_valid_int():
				continue
			var sid := kstr.to_int()
			var sv: Variant = (slots_in as Dictionary)[ks]
			if not (sv is Dictionary):
				continue
			var sr := (sv as Dictionary).duplicate(true)
			sr["slot_id"] = sid
			for ik: String in [
				"person_id", "caravan_id", "company_id", "merc_contract_id",
				"coin_cp", "salt_provisions", "valley_pelts", "rumour_cursor",
				"manifest_audits", "threat_reports", "bounty_stipends_claimed",
				"total_bounty_cp", "sightings_logged", "rally_checks",
				"morale_points", "ballads_heard", "verses_commissioned",
				"ballad_cursor", "road_tales_shared",
			]:
				sr[ik] = int(sr.get(ik, 0))
			if sr.get("action_counts") is Dictionary:
				var ac: Dictionary = sr["action_counts"] as Dictionary
				for ak: Variant in ac.keys():
					ac[String(ak)] = int(ac[ak])
			_slot_states[sid] = sr

	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2379")
	_apply_patrol_kinematics()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2380")
	if _modal_open:
		_refresh_modal()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd import_state_dict:2382")
	return true


func state_digest() -> String:
	var zzt := Time.get_ticks_usec()
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_road_encounters.gd state_digest:2387")
	return RealmRng.hash_variant({
		"state": export_state_dict(),
		"sub_digests": {
			"caravan": caravan_sim.state_hash(),
			"rumour": rumour_sim.state_hash(),
			"wildlife": wildlife_sim.state_digest(),
			"mercenary": mercenary_sim.state_hash(),
			"festival": festival_sim.state_hash(),
		},
	})
